// Loads the vendored LiquidGlassKit renderer so its Swift glass controls can be used here.
// Adapted for LiquidAss from the Liquid (Gl)ass 12 preference bundle (CC BY-NC 4.0).
#import "LGKBridge.h"
#import <dlfcn.h>
#import <objc/message.h>
#import <objc/runtime.h>

#if defined(LG_IOS12_PORT)

static NSString *const kNoLGK   = @"/var/mobile/liquidass-lgk-disabled";   // create to force fallback controls
static NSString *const kMarker  = @"/var/mobile/liquidass-lgk-loading";    // present = last attempt did not survive
static NSString *const kLogPath = @"/var/mobile/liquidass-lgk-debug.txt";

static void LGKLog(NSString *message) {
    NSString *line = [message stringByAppendingString:@"\n"];
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:kLogPath];
    if (!handle) {
        [line writeToFile:kLogPath atomically:NO encoding:NSUTF8StringEncoding error:nil];
        return;
    }
    if (handle.seekToEndOfFile < 50 * 1024) [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    [handle closeFile];
}

BOOL LGKAvailable(void) {
    static BOOL available;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        @try {
            NSFileManager *fm = NSFileManager.defaultManager;
            if ([fm fileExistsAtPath:kNoLGK]) { LGKLog(@"disabled flag present; using fallback controls"); return; }

            NSString *bundleID = NSBundle.mainBundle.bundleIdentifier;
            BOOL trackCrash = [bundleID isEqualToString:@"com.apple.Preferences"] ||
                              [bundleID isEqualToString:@"com.apple.springboard"];

            if (trackCrash && [fm fileExistsAtPath:kMarker]) {
                // the previous attempt never reached the "survived" mark, so it probably crashed
                [@"previous attempt crashed\n" writeToFile:kNoLGK atomically:YES encoding:NSUTF8StringEncoding error:nil];
                [fm removeItemAtPath:kMarker error:nil];
                LGKLog(@"previous LGK attempt crashed; wrote disable flag, using fallback controls");
                return;
            }

            NSString *dir = @"/Library/PreferenceBundles/LiquidAssPrefs.bundle/LGK";
            NSString *dylib = [dir stringByAppendingPathComponent:@"LGKCore.dylib"];
            if (![fm fileExistsAtPath:dylib]) { LGKLog(@"LGKCore.dylib not staged; using fallback controls"); return; }

            if (trackCrash) [@"loading\n" writeToFile:kMarker atomically:YES encoding:NSUTF8StringEncoding error:nil];

            void *handle = dlopen(dylib.fileSystemRepresentation, RTLD_NOW);
            if (!handle) {
                LGKLog([NSString stringWithFormat:@"dlopen failed: %s", dlerror()]);
                if (trackCrash) [fm removeItemAtPath:kMarker error:nil];
                return;
            }
            Class core = NSClassFromString(@"LGKCore");
            if (!core || !NSClassFromString(@"LGKSwitch")) {
                LGKLog(@"LGK classes missing after dlopen");
                if (trackCrash) [fm removeItemAtPath:kMarker error:nil];
                return;
            }
            ((void (*)(Class, SEL, NSString *))objc_msgSend)(core, NSSelectorFromString(@"configureWithResourceDirectory:"), dir);
            BOOL ok = ((BOOL (*)(Class, SEL))objc_msgSend)(core, NSSelectorFromString(@"isAvailable"));
            LGKLog([NSString stringWithFormat:@"LGK available=%d", ok]);
            if (!ok) {
                if (trackCrash) [fm removeItemAtPath:kMarker error:nil];
                return;
            }
            available = YES;

            if (trackCrash) {
                // still alive two seconds after the glass controls started? then this attempt is safe
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 2 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
                    [NSFileManager.defaultManager removeItemAtPath:kMarker error:nil];
                });
            }
        } @catch (NSException *exception) {
            LGKLog([NSString stringWithFormat:@"exception: %@ %@", exception.name, exception.reason]);
            [NSFileManager.defaultManager removeItemAtPath:kMarker error:nil];
        }
    });
    return available;
}

UIControl<LGKSwitchLike> *LGKMakeSwitch(void) {
    if (!LGKAvailable()) return nil;
    Class cls = NSClassFromString(@"LGKSwitch");
    return cls ? (UIControl<LGKSwitchLike> *)[[cls alloc] initWithFrame:CGRectZero] : nil;
}

UIControl<LGKSliderLike> *LGKMakeSlider(void) {
    if (!LGKAvailable()) return nil;
    Class cls = NSClassFromString(@"LGKSlider");
    return cls ? (UIControl<LGKSliderLike> *)[[cls alloc] initWithFrame:CGRectZero] : nil;
}

#else

BOOL LGKAvailable(void) { return NO; }
UIControl<LGKSwitchLike> *LGKMakeSwitch(void) { return nil; }
UIControl<LGKSliderLike> *LGKMakeSlider(void) { return nil; }

#endif
