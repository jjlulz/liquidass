#import <UIKit/UIKit.h>

// Real glass refraction on iOS 12, drawn with Metal by LiquidGlassKit. The renderer is a
// prebuilt Swift dylib installed next to the preference bundle; every entry point here fails
// closed so a missing dylib, an old iOS build without the Swift runtime, or a shader that will
// not compile simply leaves the caller on its blur renderer.
BOOL LGMetalGlassAvailable(void);

// A view that draws the glass body. Returns nil when Metal glass cannot be used. The caller
// owns the view and is expected to size it; `darkTint` picks the dark-surface tint that hosts
// such as the keypad and open folders need.
UIView *LGMetalGlassCreateView(CGFloat cornerRadius, BOOL darkTint);

// Applies a new corner radius to a view returned above.
void LGMetalGlassSetCornerRadius(UIView *view, CGFloat cornerRadius);
