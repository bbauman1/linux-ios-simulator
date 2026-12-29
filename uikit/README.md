# UIKit

A clean-room UIKit in Objective-C, for Swift and Objective-C apps. Names and signatures come from Apple's public
documentation; no SDK header was read or copied.

- `include/UIKit`, `include/QuartzCore`, `include/CoreGraphics`: public headers, with a module map for Swift
- `include/SIMHost.h`: the simulator's side. Launch an app headlessly, send touches, step time, take a screenshot, read
  the accessibility tree
- `src/`: `CALayer` sits on the renderer's layer tree (`simrender.h`, owned by the rendering track); everything else sits on `CALayer`
- `tests/main.m`: runs headlessly with a simulated clock, so results are repeatable

## Build and test (Ubuntu 24.04)

```sh
sudo scripts/setup-runtime.sh   # once: libobjc2, libdispatch and GNUstep Foundation in /opt/openswift/gnustep
cmake -G Ninja -S . -B build -DCMAKE_C_COMPILER=/usr/bin/clang -DCMAKE_OBJC_COMPILER=/usr/bin/clang \
  -DSIMRENDER_INCLUDE=<folder with simrender.h> -DSIMRENDER_LIBRARY=<built renderer library>
ninja -C build && ctest --test-dir build --output-on-failure
```

## What works

Views, layers, windows, scenes, view controllers and their appearance callbacks, responder chain, hit testing, safe area,
autoresizing masks, `UIView` animations (curves and springs), tap, pan and long press recognizers, `UIControl`, `UILabel`,
`UIButton` and `UIScrollView` (drag, momentum, bounce, paging, indicators).

## Not yet

Auto Layout, `UIStackView`, table and collection views, navigation, text input, images, dark mode and trait collections,
multitouch gestures beyond pan, implicit animations on bare layers, `UIButton.Configuration`.

## Licences of what it links

libobjc2 is MIT, libdispatch is Apache 2.0, GNUstep Base (Foundation) is LGPL 2.1 and is linked as a separate shared library.
