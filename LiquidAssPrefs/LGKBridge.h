#pragma once
#import <UIKit/UIKit.h>

// Shape of the Swift LGKSwitch / LGKSlider classes (LiquidGlassKit by Alexey Demin).
// Adapted for LiquidAss from the Liquid (Gl)ass 12 preference bundle.
@protocol LGKSwitchLike <NSObject>
- (BOOL)isOn;
- (void)setOn:(BOOL)on animated:(BOOL)animated;
@end

@protocol LGKSliderLike <NSObject>
- (float)value;
- (void)setValue:(float)value;
- (float)minimumValue;
- (void)setMinimumValue:(float)value;
- (float)maximumValue;
- (void)setMaximumValue:(float)value;
@end

// YES only if LGKCore.dylib loaded, Metal works and the shaders compile on this device.
BOOL LGKAvailable(void);

// nil when LiquidGlassKit is unavailable (callers fall back to the Objective-C glass controls).
UIControl<LGKSwitchLike> *LGKMakeSwitch(void);
UIControl<LGKSliderLike> *LGKMakeSlider(void);
