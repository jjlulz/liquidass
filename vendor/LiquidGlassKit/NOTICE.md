# LiquidGlassKit (Metal glass) — vendored

`LGKCore.dylib` is the Swift/Metal renderer used by the iOS 12 port to draw real glass
refraction, dispersion and glare. It is prebuilt because a Swift dylib targeting iOS can
only be produced by an Apple toolchain, and this port builds on Linux runners.

- Upstream project: LiquidGlassKit by Alexey Demin, https://github.com/DnV1eX/LiquidGlassKit
- iOS 12 port and the build script that produces this binary:
  https://github.com/jjlulz/LiquidAhh (`liquidass12prefs/LGK`, `scripts/build-lgk.sh`)
- Built with `swiftc -target arm64-apple-ios12.2` against the iOS SDK, then code signed.
- License: follow the upstream LiquidGlassKit license; the wrapper work is CC BY-NC 4.0.

The two `.metal` files are the shader sources. They are shipped as resources and compiled on
the device at load time, so they must sit next to the dylib in the bundle.

Minimum iOS 12.2: the binary links against the Swift runtime that ships from 12.2 onwards.
On 12.0/12.1 the loader fails cleanly and the tweak keeps its blur renderer.
