#import "LGMetalGlass.h"
#import "LGSharedDefs.h"
#import "LGSharedUI.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>

// LiquidGlassKit is prebuilt (see vendor/LiquidGlassKit) because a Swift dylib for iOS needs an
// Apple toolchain. It lands in the preference bundle, which the package installs anyway.
static NSString *LGMetalGlassDirectory(void) {
    return jbroot(@"/Library/PreferenceBundles/LiquidAssPrefs.bundle/LGK");
}

static BOOL sLGMetalGlassReady;
static BOOL sLGMetalGlassChecked;

BOOL LGMetalGlassAvailable(void) {
    if (sLGMetalGlassChecked) return sLGMetalGlassReady;
    sLGMetalGlassChecked = YES;

    @try {
        id preference = LGGlassPreferenceValue(@"MetalGlass");
        if ([preference isKindOfClass:NSNumber.class] && ![preference boolValue]) {
            LGLog(@"[LGSB] metal glass disabled by preference");
            return NO;
        }

        NSString *directory = LGMetalGlassDirectory();
        NSString *dylib = [directory stringByAppendingPathComponent:@"LGKCore.dylib"];
        if (![NSFileManager.defaultManager fileExistsAtPath:dylib]) {
            LGLog(@"[LGSB] metal glass: LGKCore.dylib not installed");
            return NO;
        }

        void *handle = dlopen(dylib.fileSystemRepresentation, RTLD_NOW);
        if (!handle) {
            // most likely an iOS 12.0/12.1 device without the Swift runtime the dylib needs
            const char *error = dlerror();
            LGLog(@"[LGSB] metal glass: dlopen failed: %s", error ?: "unknown");
            return NO;
        }

        Class core = NSClassFromString(@"LGKCore");
        if (!core || !NSClassFromString(@"LGKGlassPanel")) {
            LGLog(@"[LGSB] metal glass: classes missing after load");
            return NO;
        }

        ((void (*)(Class, SEL, NSString *))objc_msgSend)(
            core, NSSelectorFromString(@"configureWithResourceDirectory:"), directory);
        BOOL available = ((BOOL (*)(Class, SEL))objc_msgSend)(
            core, NSSelectorFromString(@"isAvailable"));
        LGLog(@"[LGSB] metal glass available=%d", available);
        sLGMetalGlassReady = available;
    } @catch (NSException *exception) {
        LGLog(@"[LGSB] metal glass exception: %@", exception.reason);
        sLGMetalGlassReady = NO;
    }
    return sLGMetalGlassReady;
}

// An A8 cannot afford a Metal panel behind every icon and banner, so only a handful may draw at
// once. Anything beyond the cap keeps the blur renderer, which is cheaper and still looks fine.
static const NSUInteger kLGMetalGlassMaxLive = 6;
static NSHashTable<UIView *> *sLGMetalGlassLive;

static NSUInteger LGMetalGlassLiveCount(void) {
    if (!sLGMetalGlassLive) sLGMetalGlassLive = [NSHashTable weakObjectsHashTable];
    NSUInteger count = 0;
    for (UIView *view in sLGMetalGlassLive.allObjects)
        if (view.superview) count++;
    return count;
}

UIView *LGMetalGlassCreateView(CGFloat cornerRadius, BOOL darkTint) {
    if (!LGMetalGlassAvailable()) return nil;
    if (LGMetalGlassLiveCount() >= kLGMetalGlassMaxLive) return nil;

    Class panelClass = NSClassFromString(@"LGKGlassPanel");
    if (!panelClass) return nil;

    UIView *panel = nil;
    @try {
        panel = [[panelClass alloc] initWithFrame:CGRectZero];
        if (![panel isKindOfClass:UIView.class]) return nil;

        panel.userInteractionEnabled = NO;
        panel.backgroundColor = UIColor.clearColor;
        panel.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;

        // the panel redraws behind mostly static content; 30 fps is plenty
        SEL fpsSelector = NSSelectorFromString(@"setFramesPerSecond:");
        if ([panel respondsToSelector:fpsSelector])
            ((void (*)(id, SEL, NSInteger))objc_msgSend)(panel, fpsSelector, 30);

        LGMetalGlassSetCornerRadius(panel, cornerRadius);

        if (darkTint) {
            // dark hosts keep light text, so they need dark glass rather than the light default
            SEL tintSelector = NSSelectorFromString(@"setTintWhite:alpha:");
            if ([panel respondsToSelector:tintSelector])
                ((void (*)(id, SEL, double, double))objc_msgSend)(panel, tintSelector, 0.10, 0.80);
        }

        if (!sLGMetalGlassLive) sLGMetalGlassLive = [NSHashTable weakObjectsHashTable];
        [sLGMetalGlassLive addObject:panel];
    } @catch (NSException *exception) {
        LGLog(@"[LGSB] metal glass panel exception: %@", exception.reason);
        return nil;
    }
    return panel;
}

void LGMetalGlassSetCornerRadius(UIView *view, CGFloat cornerRadius) {
    if (!view) return;
    SEL selector = NSSelectorFromString(@"setGlassCornerRadius:");
    @try {
        if ([view respondsToSelector:selector])
            ((void (*)(id, SEL, CGFloat))objc_msgSend)(view, selector, cornerRadius);
    } @catch (NSException *exception) {}
}
