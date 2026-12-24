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
