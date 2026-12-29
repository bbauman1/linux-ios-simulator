# Apple frameworks for Objective-C apps

UIKit for Objective-C is in `uikit/`. This folder has what larger Objective-C apps use beside it.

| Framework | State |
| --- | --- |
| Core Foundation | Strings, arrays, dictionaries, data, numbers, allocators, run loops and their observers. Every CF object is the Foundation object itself, so casting between them is free |
| OpenGL ES 2 and 3, EAGL, GLKit's `GLKView` | Work, drawn on the CPU by Mesa |
| Core Text | Fonts, descriptors, lines, runs, run delegates, typesetters, truncated and justified lines, frames and paragraph styles. A `CTFont` is a `UIFont`. Frames fill the bounding box of their path; vertical text and fonts made from a `CGFont` are missing |
| ImageIO | Reads PNG, JPEG, WebP and GIF, also while they load, with thumbnails, orientation and animation delays. Writes PNG, JPEG and GIF. HEIC, TIFF and animated PNG are missing |
| Metal, MetalKit, MetalPerformanceShaders, IOSurface | A stand-in on the CPU, so that apps which need a Metal device start: textures, buffers, copies, clearing, `CAMetalLayer`, `MTKView`, `MTKTextureLoader`. Shaders don't run, so what they draw stays blank, and the log says so once. Filters copy the picture unchanged, histograms stay empty, and mipmaps aren't generated |
| Core Media | Times and time ranges work. The rest is type names |
| CFNetwork, sockets on run loops | Host names and `CFSocket`'s read callback work. `CFStream` pairs can't be made, so TLS through `CFStream` or Secure Transport fails with an error |
| CommonCrypto | The code of `frameworks/`, on the system's OpenSSL |
| Security | Random bytes. The keychain and `SecKey` answer `errSecUnimplemented` |
| System Configuration | `SCNetworkReachability`: reachable when any interface but loopback has an address |
| XCTest | Test cases and assertions in Objective-C. No expectations yet. The library has the main function, which takes `Class` or `Class/testMethod` |
| AVFoundation, Core Video, Photos, WebKit | Type names only, so that code which mentions them compiles. Code that uses them doesn't link |

Build and test, after `./tapsim setup` and `apt-get install libssl-dev libegl-dev libgles-dev libegl-mesa0 libgl1-mesa-dri libgbm1`:

    cmake -G Ninja -B build -S objc-frameworks -DCMAKE_C_COMPILER=clang -DCMAKE_OBJC_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
      -DGNUSTEP_PREFIX=$PWD/.sim/gnustep -DSIMRENDER_LIBRARY=$PWD/.sim/render/lib/libsimrender.so
    ninja -C build && build/objc_frameworks_tests && build/xctest_tests && build/coretext_tests && build/imageio_tests && build/metal_tests

Compile an app with `-include SIMFoundation.h` and `-I build/include` first, which has GNUstep's dictionary headers with Apple's key types. It brings what Apple's `<Foundation/Foundation.h>` brings and GNUstep's
doesn't. Nothing in `setup` builds this folder yet.
