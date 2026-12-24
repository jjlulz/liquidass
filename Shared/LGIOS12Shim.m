// iOS 12 port: small stand-ins for helpers and UIKit conveniences that only exist on newer
// systems. Compiled only for LG_PLATFORM=ios12 (see Makefile); the upstream sources define
// these themselves there.

#if defined(LG_IOS12_PORT)

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import "LGSharedDefs.h"

// clang lowers every @available check to a call into Apple's compiler-rt helper. A Linux host
// has no Apple runtime library to link against, so that symbol comes up undefined and the
// dylib never links. A weak definition fills the gap when nothing better is available and is
// silently ignored on a host that does provide the real one.
__attribute__((weak, visibility("default")))
int __isPlatformVersionAtLeast(uint32_t platform, uint32_t major, uint32_t minor, uint32_t patch) {
    // 2 is iOS, 7 is the iOS simulator. Nothing in this tweak asks about another platform.
    if (platform != 2 && platform != 7) return 0;

    NSOperatingSystemVersion running = [[NSProcessInfo processInfo] operatingSystemVersion];
    if ((uint32_t)running.majorVersion != major) return (uint32_t)running.majorVersion > major;
    if ((uint32_t)running.minorVersion != minor) return (uint32_t)running.minorVersion > minor;
    return (uint32_t)running.patchVersion >= patch;
}

// Mirrors Hooks/Clock/LiteEditor.inc. The safe-mode bulletin and the export menu in Tweak.x
// ask for localized strings, and that definition lives in a file the port does not build.
// The preferences bundle carries its own richer version, so it opts out of this one.
#if !defined(LG_IOS12_SHIM_SKIP_LOCALIZED)
NSString *LGLocalized(NSString *key) {
    static NSBundle *base;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        base = [NSBundle bundleWithPath:jbroot(@"/Library/PreferenceBundles/LiquidAssPrefs.bundle")];
    });
    if (!key.length) return @"";

    id code = CFBridgingRelease(CFPreferencesCopyAppValue(CFSTR("LGPrefsLanguage"), CFSTR("com.apple.Preferences")));
    if (![code isKindOfClass:NSString.class] || ![code length]) {
        code = @"en";
        for (NSString *language in NSLocale.preferredLanguages)
            if ([language hasPrefix:@"he"] || [language hasPrefix:@"iw"]) { code = @"he"; break; }
    }
    if ([code isEqualToString:@"iw"]) code = @"he";

    NSString *localized = nil;
    if (![code isEqualToString:@"en"]) {
        NSString *path = [base pathForResource:code ofType:@"lproj"];
        if (!path && [code isEqualToString:@"he"]) path = [base pathForResource:@"iw" ofType:@"lproj"];
        localized = [[NSBundle bundleWithPath:path] localizedStringForKey:key value:nil table:nil];
    }
    if (!localized.length || [localized isEqualToString:key])
        localized = [base localizedStringForKey:key value:key table:nil];
    return localized ?: key;
}
#endif

#pragma mark - UIKit compatibility

// iOS 13 added the dynamic label colours and the per-view appearance override. The tweak uses
// both without availability checks, which is fine on 13+ but means an unrecognized selector on
// 12. Rather than editing every call site, the missing methods are added to the real classes at
// load time; they only ever install on iOS 12 and never override an existing implementation.

static UIColor *LGIOS12BlackColor(id self, SEL _cmd) {
    return [UIColor blackColor];
}

static UIColor *LGIOS12SecondaryLabelColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.235 alpha:0.6];
}

static UIColor *LGIOS12TertiaryLabelColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.235 alpha:0.3];
}

static UIColor *LGIOS12SystemBackgroundColor(id self, SEL _cmd) {
    return [UIColor whiteColor];
}

// CALayer gained cornerCurve on iOS 13; the glass code sets it on every layer it builds
static void LGIOS12SetCornerCurve(id self, SEL _cmd, id curve) {
}

static id LGIOS12CornerCurve(id self, SEL _cmd) {
    return nil;
}

static UIUserInterfaceStyle LGIOS12StyleGetter(id self, SEL _cmd) {
    return UIUserInterfaceStyleUnspecified;
}

static void LGIOS12StyleSetter(id self, SEL _cmd, UIUserInterfaceStyle style) {
    // iOS 12 has a single appearance; nothing to override
}

// The rest of the dynamic system colours. iOS 12 has no appearance-aware colours, so each one
// is flattened to the light-mode value it would have had.
static UIColor *LGIOS12WhiteColor(id self, SEL _cmd) {
    return [UIColor whiteColor];
}

static UIColor *LGIOS12GroupedBackgroundColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.949 alpha:1.0];
}

static UIColor *LGIOS12SeparatorColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.235 alpha:0.29];
}

static UIColor *LGIOS12PlaceholderColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.235 alpha:0.3];
}

static UIColor *LGIOS12FillColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.471 alpha:0.2];
}

static UIColor *LGIOS12SecondaryFillColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.471 alpha:0.16];
}

static UIColor *LGIOS12TertiaryFillColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.471 alpha:0.12];
}

static UIColor *LGIOS12QuaternaryFillColor(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.471 alpha:0.08];
}

static UIColor *LGIOS12SystemIndigoColor(id self, SEL _cmd) {
    return [UIColor colorWithRed:0.345 green:0.337 blue:0.839 alpha:1.0];
}

static UIColor *LGIOS12SystemGray2Color(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.682 alpha:1.0];
}

static UIColor *LGIOS12SystemGray3Color(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.780 alpha:1.0];
}

static UIColor *LGIOS12SystemGray4Color(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.820 alpha:1.0];
}

static UIColor *LGIOS12SystemGray5Color(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.898 alpha:1.0];
}

static UIColor *LGIOS12SystemGray6Color(id self, SEL _cmd) {
    return [UIColor colorWithWhite:0.949 alpha:1.0];
}

// iOS 13 let a colour vary with the appearance. Without that, resolve the provider once against
// the default appearance so the caller still gets a usable colour rather than a crash.
static UIColor *LGIOS12DynamicProviderColor(id self, SEL _cmd, UIColor *(^provider)(UITraitCollection *)) {
    if (!provider) return nil;
    return provider(nil);
}

// SF Symbols arrived in iOS 13, so the pane's glyph helpers get nothing to draw. Nil is the
// honest answer here: an empty image view lays out to nothing instead of killing Settings.
static UIImage *LGIOS12NoSymbolImage(id self, SEL _cmd, NSString *name) {
    return nil;
}

static UIImage *LGIOS12NoSymbolImageWithConfiguration(id self, SEL _cmd, NSString *name, id configuration) {
    return nil;
}

// The pane asks for iOS 13 material blur styles, whose numbers mean nothing on 12. Left alone
// UIBlurEffect builds a view it cannot render, so fold anything unknown onto regular.
static IMP sLGIOS12OriginalEffectWithStyle;

static UIBlurEffect *LGIOS12EffectWithStyle(id self, SEL _cmd, NSInteger style) {
    if (style > 100) style = 4;
    return ((UIBlurEffect *(*)(id, SEL, NSInteger))sLGIOS12OriginalEffectWithStyle)(self, _cmd, style);
}

// Navigation appearance objects only exist from iOS 13, so the pane hands nil to the navigation
// item. Assigning it there would be an unrecognized selector; swallowing the assignment keeps
// the stock navigation bar instead.
static void LGIOS12IgnoreObject(id self, SEL _cmd, id value) {
}

// iOS 13 added a monospaced system font. Menlo is the closest thing on 12 and every iOS 12
// device ships it, with the system font as a last resort.
static UIFont *LGIOS12MonospacedFont(id self, SEL _cmd, CGFloat size, CGFloat weight) {
    UIFont *font = [UIFont fontWithName:@"Menlo-Regular" size:size];
    return font ?: [UIFont systemFontOfSize:size weight:weight];
}

static UIFont *LGIOS12MonospacedDigitFont(id self, SEL _cmd, CGFloat size, CGFloat weight) {
    UIFont *font = [UIFont fontWithName:@"Menlo-Regular" size:size];
    return font ?: [UIFont systemFontOfSize:size weight:weight];
}

// iOS 13 lets a color or trait collection report whether light/dark changed. Nothing on 12
// switches appearance at runtime, so the honest answer is always no.
static BOOL LGIOS12NoDifferentAppearance(id self, SEL _cmd, id other) {
    return NO;
}

static UITextField *LGIOS12FirstTextFieldIn(UIView *view) {
    for (UIView *subview in view.subviews) {
        if ([subview isKindOfClass:[UITextField class]]) return (UITextField *)subview;
        UITextField *found = LGIOS12FirstTextFieldIn(subview);
        if (found) return found;
    }
    return nil;
}

// UISearchBar only grew a public searchTextField in iOS 13; on 12 the same field is buried in
// its subviews, so hand back whatever text field it actually has.
static UITextField *LGIOS12SearchTextField(id self, SEL _cmd) {
    return LGIOS12FirstTextFieldIn((UIView *)self);
}

static void LGIOS12AddClassMethod(Class cls, SEL selector, IMP implementation) {
    if (!cls || !selector || !implementation) return;
    if ([cls instancesRespondToSelector:selector]) return;
    class_addMethod(object_getClass(cls), selector, implementation, "@@:");
}

static void LGIOS12AddInstanceMethod(Class cls, SEL selector, IMP implementation, const char *types) {
    if (!cls || !selector || !implementation) return;
    if ([cls instancesRespondToSelector:selector]) return;
    class_addMethod(cls, selector, implementation, types);
}

__attribute__((constructor)) static void LGIOS12InstallUIKitCompatibility(void) {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 12) return;
        Class color = NSClassFromString(@"UIColor");
        LGIOS12AddClassMethod(color, @selector(labelColor), (IMP)LGIOS12BlackColor);
        LGIOS12AddClassMethod(color, @selector(secondaryLabelColor), (IMP)LGIOS12SecondaryLabelColor);
        LGIOS12AddClassMethod(color, @selector(tertiaryLabelColor), (IMP)LGIOS12TertiaryLabelColor);
        LGIOS12AddClassMethod(color, @selector(quaternaryLabelColor), (IMP)LGIOS12TertiaryLabelColor);
        LGIOS12AddClassMethod(color, @selector(systemBackgroundColor), (IMP)LGIOS12SystemBackgroundColor);

        LGIOS12AddClassMethod(color, @selector(whiteColor), (IMP)LGIOS12WhiteColor);
        LGIOS12AddClassMethod(color, @selector(systemGroupedBackgroundColor), (IMP)LGIOS12GroupedBackgroundColor);
        LGIOS12AddClassMethod(color, @selector(secondarySystemGroupedBackgroundColor), (IMP)LGIOS12WhiteColor);
        LGIOS12AddClassMethod(color, @selector(tertiarySystemBackgroundColor), (IMP)LGIOS12WhiteColor);
        LGIOS12AddClassMethod(color, @selector(secondarySystemBackgroundColor), (IMP)LGIOS12GroupedBackgroundColor);
        LGIOS12AddClassMethod(color, @selector(separatorColor), (IMP)LGIOS12SeparatorColor);
        LGIOS12AddClassMethod(color, @selector(opaqueSeparatorColor), (IMP)LGIOS12SeparatorColor);
        LGIOS12AddClassMethod(color, @selector(placeholderTextColor), (IMP)LGIOS12PlaceholderColor);
        LGIOS12AddClassMethod(color, @selector(systemFillColor), (IMP)LGIOS12FillColor);
        LGIOS12AddClassMethod(color, @selector(secondarySystemFillColor), (IMP)LGIOS12SecondaryFillColor);
        LGIOS12AddClassMethod(color, @selector(tertiarySystemFillColor), (IMP)LGIOS12TertiaryFillColor);
        LGIOS12AddClassMethod(color, @selector(quaternarySystemFillColor), (IMP)LGIOS12QuaternaryFillColor);
        LGIOS12AddClassMethod(color, @selector(systemIndigoColor), (IMP)LGIOS12SystemIndigoColor);
        LGIOS12AddClassMethod(color, @selector(systemGray2Color), (IMP)LGIOS12SystemGray2Color);
        LGIOS12AddClassMethod(color, @selector(systemGray3Color), (IMP)LGIOS12SystemGray3Color);
        LGIOS12AddClassMethod(color, @selector(systemGray4Color), (IMP)LGIOS12SystemGray4Color);
        LGIOS12AddClassMethod(color, @selector(systemGray5Color), (IMP)LGIOS12SystemGray5Color);
        LGIOS12AddClassMethod(color, @selector(systemGray6Color), (IMP)LGIOS12SystemGray6Color);
        LGIOS12AddClassMethod(color, @selector(colorWithDynamicProvider:), (IMP)LGIOS12DynamicProviderColor);

        Class image = NSClassFromString(@"UIImage");
        LGIOS12AddClassMethod(image, @selector(systemImageNamed:), (IMP)LGIOS12NoSymbolImage);
        LGIOS12AddClassMethod(image, @selector(systemImageNamed:withConfiguration:), (IMP)LGIOS12NoSymbolImageWithConfiguration);

        Class blurEffect = NSClassFromString(@"UIBlurEffect");
        Method effectMethod = class_getClassMethod(blurEffect, @selector(effectWithStyle:));
        if (effectMethod && !sLGIOS12OriginalEffectWithStyle) {
            sLGIOS12OriginalEffectWithStyle = method_setImplementation(effectMethod, (IMP)LGIOS12EffectWithStyle);
        }

        Class font = NSClassFromString(@"UIFont");
        LGIOS12AddClassMethod(font, @selector(monospacedSystemFontOfSize:weight:), (IMP)LGIOS12MonospacedFont);
        LGIOS12AddClassMethod(font, @selector(monospacedDigitSystemFontOfSize:weight:), (IMP)LGIOS12MonospacedDigitFont);

        for (NSString *name in @[ @"UITraitCollection", @"UIColor" ]) {
            LGIOS12AddInstanceMethod(NSClassFromString(name),
                                     @selector(hasDifferentColorAppearanceComparedToTraitCollection:),
                                     (IMP)LGIOS12NoDifferentAppearance, "B@:@");
        }
        LGIOS12AddInstanceMethod(NSClassFromString(@"UISearchBar"), @selector(searchTextField),
                                 (IMP)LGIOS12SearchTextField, "@@:");

        Class navigationItem = NSClassFromString(@"UINavigationItem");
        for (NSString *name in @[ @"setStandardAppearance:", @"setScrollEdgeAppearance:",
                                  @"setCompactAppearance:", @"setCompactScrollEdgeAppearance:" ]) {
            LGIOS12AddInstanceMethod(navigationItem, NSSelectorFromString(name), (IMP)LGIOS12IgnoreObject, "v@:@");
        }

        Class layer = NSClassFromString(@"CALayer");
        LGIOS12AddInstanceMethod(layer, @selector(setCornerCurve:), (IMP)LGIOS12SetCornerCurve, "v@:@");
        LGIOS12AddInstanceMethod(layer, @selector(cornerCurve), (IMP)LGIOS12CornerCurve, "@@:");

        SEL getter = @selector(overrideUserInterfaceStyle);
        SEL setter = @selector(setOverrideUserInterfaceStyle:);
        for (NSString *name in @[ @"UIView", @"UIViewController", @"UIVisualEffectView", @"UIWindow" ]) {
            Class cls = NSClassFromString(name);
            LGIOS12AddInstanceMethod(cls, getter, (IMP)LGIOS12StyleGetter, "q@:");
            LGIOS12AddInstanceMethod(cls, setter, (IMP)LGIOS12StyleSetter, "v@:q");
        }
    }
}

#endif
