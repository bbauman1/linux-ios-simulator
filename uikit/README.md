# UIKit

A clean-room UIKit in Objective-C, for Swift and Objective-C apps. Names and signatures come from Apple's public
documentation; no SDK header was read or copied.

- `include/UIKit`, `include/QuartzCore`, `include/CoreGraphics`: public headers, with a module map for Swift
- `include/SIMHost.h`: the simulator's side. Launch an app headlessly, send touches, step time, take a screenshot, read
  the accessibility tree
- `src/`: `CALayer` sits on the renderer's layer tree (`simrender.h`, owned by the rendering track); everything else sits on `CALayer`
- `examples/hello.m`: `test-apps/01-hello-uikit` in Objective-C, as an ordinary app
- `tests/main.m`: runs headlessly with a simulated clock, so results are repeatable

## Build and test (Ubuntu 24.04)

```sh
sudo scripts/setup-runtime.sh   # once: libobjc2, libdispatch and GNUstep Foundation in /opt/openswift/gnustep
cmake -G Ninja -S . -B build -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_OBJC_COMPILER=/usr/bin/clang \
  -DSIMRENDER_INCLUDE=<folder with simrender.h> -DSIMRENDER_LIBRARY=<built renderer library>
ninja -C build && ctest --test-dir build --output-on-failure
```

The renderer comes from `rendering/`. Add `-DSIMLINK_DIR=<viewer/link>` to connect apps to the viewer, then run one with
`simview run -- build/hello_uikit`.

Swift and `@import UIKit` need the module maps for Foundation in `compiler/overlay/include`.

## What works

Each of these has a test in `tests/main.m`:

- Views, layers, windows, scenes, view controllers and appearance callbacks, hit testing, safe area, autoresizing masks
- Auto Layout: anchors, priorities, intrinsic sizes, wrapping labels, baselines, layout guides, scroll view content,
  `systemLayoutSizeFitting`, and `UIStackView` (fill and fill equally are tested; the other distributions are not)
- `UIView` animations with curves and springs, and animated constraint changes
- Tap, double tap, long press and pan recognizers, and `UIControl` target-action and `UIAction`
- `UILabel`, `UIButton` (title only) and `UIScrollView` (drag, momentum, bounce, paging, indicators)

On `01-hello-uikit`, the accessibility tree equals Apple's for iPhone 17 on iOS 27.2 in all three light-mode shots,
frames included. Scroll physics follow published constants and have not been measured against Apple's simulator.

## Not yet

Table and collection views, navigation, text input, images, `UIButton.Configuration`, dark mode and trait collections, visual format
constraints, right-to-left layout, pinch and rotation, implicit animations on bare layers. No Swift app has been
compiled against it yet.

## Licences of what it links

libobjc2 is MIT, libdispatch is Apache 2.0, GNUstep Base (Foundation) is LGPL 2.1 and is linked as a separate shared library.
