// Glass switches for the preference pane, ported from the Liquid (Gl)ass 12 tweak (CC BY-NC 4.0).
// LGPrefsGlassSwitch keeps a real UISwitch as the model so existing handlers and preference
// writes keep working; only the drawing is replaced by LiquidGlassKit's glass switch.
#import "LGPrefs.h"
#import "LGKBridge.h"
#import <QuartzCore/QuartzCore.h>
#import <objc/message.h>

#if defined(LG_IOS12_PORT)

#pragma mark - fallback toggle

// Used when LiquidGlassKit cannot load (no Metal, or iOS 12.0/12.1 without the Swift runtime).
@interface LGPrefsGlassToggle : UIControl <LGKSwitchLike>
@end

@implementation LGPrefsGlassToggle {
    UIView *_track;
    CAGradientLayer *_gloss;
    UIView *_thumb;
    BOOL _on;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:CGRectMake(0, 0, 51, 31)];
    if (!self) return nil;

    _track = [[UIView alloc] initWithFrame:self.bounds];
    _track.userInteractionEnabled = NO;
    _track.layer.cornerRadius = 15.5;
    _track.layer.borderWidth = 1.0;
    _track.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.65].CGColor;
    _track.clipsToBounds = YES;
    [self addSubview:_track];

    _gloss = [CAGradientLayer layer];
    _gloss.frame = CGRectMake(0, 0, 51, 16);
    _gloss.colors = @[ (id)[UIColor colorWithWhite:1 alpha:0.45].CGColor,
                       (id)[UIColor colorWithWhite:1 alpha:0.0].CGColor ];
    [_track.layer addSublayer:_gloss];

    _thumb = [[UIView alloc] initWithFrame:CGRectMake(2, 2, 27, 27)];
    _thumb.userInteractionEnabled = NO;
    _thumb.layer.cornerRadius = 13.5;
    _thumb.layer.shadowColor = UIColor.blackColor.CGColor;
    _thumb.layer.shadowOpacity = 0.28;
    _thumb.layer.shadowRadius = 3.0;
    _thumb.layer.shadowOffset = CGSizeMake(0, 2);

    UIVisualEffectView *frost = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleExtraLight]];
    frost.frame = _thumb.bounds;
    frost.layer.cornerRadius = 13.5;
    frost.clipsToBounds = YES;
    frost.layer.borderWidth = 1.0;
    frost.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.95].CGColor;
    frost.contentView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.45];
    [_thumb addSubview:frost];
    [self addSubview:_thumb];

    [self addTarget:self action:@selector(lg_tapped) forControlEvents:UIControlEventTouchUpInside];
    [self lg_applyOn:NO];
    return self;
}

- (CGSize)intrinsicContentSize { return CGSizeMake(51, 31); }
- (CGSize)sizeThatFits:(CGSize)size { return CGSizeMake(51, 31); }
- (BOOL)isOn { return _on; }

- (void)lg_applyOn:(BOOL)on {
    _track.backgroundColor = on ? [UIColor colorWithRed:0.20 green:0.78 blue:0.35 alpha:0.88]
                                : [UIColor colorWithWhite:0.72 alpha:0.50];
    _thumb.frame = CGRectMake(on ? 22 : 2, 2, 27, 27);
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    if (on == _on) return;
    _on = on;
    if (!animated) { [self lg_applyOn:on]; return; }
    [UIView animateWithDuration:0.28 delay:0
         usingSpringWithDamping:0.8 initialSpringVelocity:0.4
                        options:UIViewAnimationOptionBeginFromCurrentState
                     animations:^{ [self lg_applyOn:on]; } completion:nil];
}

- (void)lg_tapped {
    [self setOn:!_on animated:YES];
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end

#pragma mark - UISwitch host

@implementation LGPrefsGlassSwitch {
    UIControl<LGKSwitchLike> *_glass;
    BOOL _syncing;
}

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:CGRectMake(0, 0, 51, 31)];
    if (!self) return nil;

    _glass = LGKMakeSwitch() ?: (UIControl<LGKSwitchLike> *)[[LGPrefsGlassToggle alloc] initWithFrame:CGRectZero];
    _glass.userInteractionEnabled = YES;
    [self addSubview:_glass];
    [_glass addTarget:self action:@selector(lg_glassChanged) forControlEvents:UIControlEventValueChanged];

    [self lg_syncGlass];
    return self;
}

- (CGSize)intrinsicContentSize { return CGSizeMake(51, 31); }

// the stock switch keeps the value but must not draw underneath the glass control
- (void)lg_hideStockRendering {
    for (UIView *subview in self.subviews) {
        if (subview == _glass) continue;
        subview.alpha = 0.0;
        subview.userInteractionEnabled = NO;
    }
    self.backgroundColor = UIColor.clearColor;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self lg_hideStockRendering];
    _glass.center = CGPointMake(CGRectGetMidX(self.bounds), CGRectGetMidY(self.bounds));
}

- (void)lg_syncGlass {
    if (!_glass) return;
    BOOL on = self.isOn;
    if ([_glass isOn] == on) return;
    _syncing = YES;
    [_glass setOn:on animated:NO];
    _syncing = NO;
}

- (void)setOn:(BOOL)on animated:(BOOL)animated {
    [super setOn:on animated:animated];
    if (_syncing || !_glass) return;
    _syncing = YES;
    [_glass setOn:on animated:animated];
    _syncing = NO;
}

- (void)setOnTintColor:(UIColor *)color {
    [super setOnTintColor:color];
    if ([_glass respondsToSelector:@selector(setOnTintColor:)])
        ((void (*)(id, SEL, id))objc_msgSend)(_glass, @selector(setOnTintColor:), color);
}

- (void)lg_glassChanged {
    if (_syncing || !_glass) return;
    _syncing = YES;
    [super setOn:[_glass isOn] animated:NO];
    _syncing = NO;
    [self sendActionsForControlEvents:UIControlEventValueChanged];
}

@end

BOOL LGPrefsGlassSwitchAvailable(void) { return YES; }

#else

BOOL LGPrefsGlassSwitchAvailable(void) { return NO; }

#endif
