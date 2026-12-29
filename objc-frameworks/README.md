# Apple frameworks for Objective-C apps

UIKit for Objective-C is in `uikit/`. This folder has what larger Objective-C apps use beside it.

| Framework | State |
| --- | --- |
| Core Foundation | Strings, arrays, dictionaries, data, numbers, allocators, run loops and their observers. Every CF object is the Foundation object itself, so casting between them is free |
| OpenGL ES 2 and 3, EAGL, GLKit's `GLKView` | Work, drawn on the CPU by Mesa |
| Core Text | Fonts, descriptors, lines, runs, run delegates, typesetters, truncated and justified lines, frames and paragraph styles. A `CTFont` is a `UIFont`. Frames fill the bounding box of their path; vertical text and fonts made from a `CGFont` are missing |
| ImageIO | Reads PNG, JPEG, WebP and GIF, also while they load, with thumbnails, orientation and animation delays. Writes PNG, JPEG and GIF. HEIC, TIFF and animated PNG are missing |
| Core Media | Times and time ranges work. The rest is type names |
| AVFoundation, Core Video, Photos, WebKit | Type names only, so that code which mentions them compiles. Code that uses them doesn't link |

Build and test, after `./tapsim setup` and `apt-get install libegl-dev libgles-dev libegl-mesa0 libgl1-mesa-dri libgbm1`:

    cmake -G Ninja -B build -S objc-frameworks -DCMAKE_C_COMPILER=clang -DCMAKE_OBJC_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
      -DGNUSTEP_PREFIX=$PWD/.sim/gnustep -DSIMRENDER_LIBRARY=$PWD/.sim/render/lib/libsimrender.so
    ninja -C build && build/objc_frameworks_tests && build/coretext_tests && build/imageio_tests

Compile an app with `-include SIMFoundation.h`. It brings what Apple's `<Foundation/Foundation.h>` brings and GNUstep's
doesn't. Nothing in `setup` builds this folder yet.
