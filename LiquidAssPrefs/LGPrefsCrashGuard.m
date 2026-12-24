// Keeps a short breadcrumb trail of the preference pane's start-up and turns a construction
// failure into something readable on screen instead of a crash of the whole Settings app.
#import "LGPrefs.h"

static NSString *const kLGStepLogPath = @"/var/mobile/liquidass-prefs-steps.txt";
static NSString *const kLGErrorLogPath = @"/var/mobile/liquidass-prefs-error.txt";

void LGStepMark(NSString *step) {
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        [@"" writeToFile:kLGStepLogPath atomically:NO encoding:NSUTF8StringEncoding error:nil];
    });
    NSString *line = [NSString stringWithFormat:@"%.3f %@\n", [NSDate date].timeIntervalSince1970, step];
    NSFileHandle *handle = [NSFileHandle fileHandleForWritingAtPath:kLGStepLogPath];
    if (!handle) return;
    @try {
        [handle seekToEndOfFile];
        [handle writeData:[line dataUsingEncoding:NSUTF8StringEncoding]];
    } @catch (__unused NSException *exception) {
    }
    [handle closeFile];
}

void LGPrefsShowFailure(UIViewController *controller, NSException *exception) {
    NSString *message = [NSString stringWithFormat:@"%@: %@", exception.name ?: @"exception", exception.reason ?: @"no reason"];
    LGStepMark([@"FAILURE " stringByAppendingString:message]);
    [message writeToFile:kLGErrorLogPath atomically:YES encoding:NSUTF8StringEncoding error:nil];

    if (!controller.isViewLoaded) return;
    UILabel *label = [UILabel new];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.numberOfLines = 0;
    label.font = [UIFont systemFontOfSize:13.0];
    label.textColor = UIColor.redColor;
    label.text = [NSString stringWithFormat:@"LiquidAss could not draw this pane on iOS %@.\n\n%@\n\nThis message is also saved at %@",
                  [UIDevice currentDevice].systemVersion, message, kLGErrorLogPath];
    label.backgroundColor = UIColor.whiteColor;
    [controller.view addSubview:label];
    [NSLayoutConstraint activateConstraints:@[
        [label.leadingAnchor constraintEqualToAnchor:controller.view.leadingAnchor constant:16.0],
        [label.trailingAnchor constraintEqualToAnchor:controller.view.trailingAnchor constant:-16.0],
        [label.topAnchor constraintEqualToAnchor:controller.view.topAnchor constant:80.0],
    ]];
}
