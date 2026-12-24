// iOS 12 port: small stand-ins for helpers that normally come from the iOS 16 clock stack.
// Compiled only for LG_PLATFORM=ios12 (see Makefile); the clock sources define these there.

#if defined(LG_IOS12_PORT)

#import <Foundation/Foundation.h>
#import "LGSharedDefs.h"

// Mirrors Hooks/Clock/LiteEditor.inc. The safe-mode bulletin and the export menu in Tweak.x
// ask for localized strings, and that definition lives in a file the port does not build.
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
