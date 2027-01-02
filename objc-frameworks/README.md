# Apple frameworks for Objective-C apps

UIKit for Objective-C is in `uikit/`. This folder has what larger Objective-C apps use beside it.

| Framework | State |
| --- | --- |
| Core Foundation | Strings, arrays, dictionaries, data, numbers, allocators, run loops and their observers, text transforms. Every CF object is the Foundation object itself, so casting between them is free |
| OpenGL ES 2 and 3, EAGL, GLKit's `GLKView` | Work, drawn on the CPU by Mesa |
| Core Text | Fonts, descriptors, lines, runs, run delegates, typesetters, truncated and justified lines, frames and paragraph styles. A `CTFont` is a `UIFont`. Frames fill the bounding box of their path; fonts can be made from files through `CGFont`; vertical text is missing |
| ImageIO | Reads PNG (also animated), JPEG, WebP, GIF, HEIC, AVIF, TIFF, BMP and icons, the first four also while they load, with thumbnails, orientation and animation delays. Writes PNG (also animated), JPEG, GIF, TIFF, HEIC and AVIF |
| Metal, MetalKit, MetalPerformanceShaders, IOSurface | Runs on the CPU: textures, buffers, copies, vertex, fragment and compute shaders, depth, stencil, blending, multisampling, mipmaps, `CAMetalLayer`, `MTKView`, `MTKTextureLoader`. Shaders need compiling first, see below. Swift apps have Metal modules of their own in [`frameworks/`](../frameworks), over the same engine. Missing here: array, cube and 3D textures in shaders, tessellation, argument buffers, indirect drawing. Of MetalPerformanceShaders: histograms, Gaussian blur, convolution, bilinear and Lanczos scaling |
| Core Media | Times, time ranges, and samples that hold pictures, sound or encoded data |
| CFNetwork, sockets on run loops | Host names and `CFSocket`'s read callback work. `CFStream` pairs can't be made, so TLS through `CFStream` or Secure Transport fails with an error |
| CommonCrypto | The code of `frameworks/`, on the system's OpenSSL |
| Security | Random bytes. The keychain and `SecKey` answer `errSecUnimplemented` |
| System Configuration | `SCNetworkReachability`: reachable when any interface but loopback has an address |
| XCTest | Test cases and assertions in Objective-C. No expectations yet. The library has the main function, which takes `Class` or `Class/testMethod` |
| Core Video | Pixel buffers with their attachments, pools, and Metal textures that share a buffer's memory. OpenGL texture caches can't be made |
| Core Image | Loads, crops, turns, layers and draws pictures. Filters by name leave the picture as it is and say so in the log; detectors find nothing |
| Accelerate | vImage for 8-bit, 4-channel pictures: scaling, box blur, color matrix, channel order, alpha, conversion from and to `CGImage` and 4:2:0 video planes |
| AVFoundation, AVKit | A device without camera, microphone or codecs: access is denied, files have no tracks, players don't play, and exports fail with an error. `AVSampleBufferDisplayLayer` shows pictures |
| Photos, PhotosUI, AssetsLibrary | A library of the pictures in the folder `SIM_PHOTOS` names, or of eight drawn landscapes. Folders are albums. Pictures can be saved and deleted, albums can't be changed, and films are left out. `SIM_PHOTOS_ACCESS` = `allow`, `deny` or `limited` |
| UniformTypeIdentifiers | 25 common types |
| VideoToolbox | Decoding of H.264, HEVC, MPEG-4, AV1, VP9 and JPEG, also for `AVSampleBufferDisplayLayer`. It needs the system's libavcodec, libavutil and libswscale (FFmpeg) when it's built, and finds no decoder without them. No encoding |
| Core Motion, Core Telephony, Vision, MediaPlayer, QuickLook | The names apps use most. No sensors, nothing found, empty views |
| WebKit | Settings, scripts, cookies and delegates. There is no web engine: loading a page asks the delegate as usual and then reports an error, and so does running a script |
| CloudKit | Containers, databases and records. Every request reports that no iCloud account is signed in |
| LinkPresentation | A link view with title and host. Nothing is fetched: a request for a page's details ends with an error |

Build and test, after `./tapsim setup` and `apt-get install libssl-dev libicu-dev libegl-dev libgles-dev libegl-mesa0 libgl1-mesa-dri libgbm1`:

    cmake -G Ninja -B build -S objc-frameworks -DCMAKE_C_COMPILER=clang -DCMAKE_OBJC_COMPILER=clang -DCMAKE_CXX_COMPILER=clang++ \
      -DGNUSTEP_PREFIX=$PWD/.sim/gnustep -DSIMRENDER_LIBRARY=$PWD/.sim/render/lib/libsimrender.so
    ninja -C build && build/objc_frameworks_tests && build/xctest_tests && build/coretext_tests && build/imageio_tests && build/media_tests && build/metal_tests && build/metal_shader_tests

The rows from Core Media and Core Video down to LinkPresentation, except ImageIO, are in one library, `MediaFrameworks`.

Compile an app with `-include SIMFoundation.h` and `-I build/include` first, which has GNUstep's dictionary headers with Apple's key types. It brings what Apple's `<Foundation/Foundation.h>` brings and GNUstep's
doesn't. Nothing in `setup` builds this folder yet.

## Metal shaders

`metal/metalc` compiles an app's shaders. It needs Python 3 and clang. Give it all of a target's files at once:

    metal/metalc Shaders.metal Blur.metal -o MyApp.app/default.metallib

The result is a shared library for this machine's processor, which `newDefaultLibrary` loads. `newLibraryWithSource:` runs `metalc` while the app runs; `TAPSIM_METALC` says where it is if the source folder has moved. Apple's own `.metallib` files can't be loaded. Without compiled shaders the app still runs, and what they would draw stays blank.

SwiftUI's `colorEffect`, `distortionEffect`, `layerEffect` and shaders used as fills run too. Their `[[ stitchable ]]` functions go in the same library, and the renderer (`rendering/src/shader.cpp`) calls them.

Effects, fragment functions and compute functions run on eight pixels at once: `metalc` compiles each a second time with the types of `metal/include/tapsim_metal_wide.h`, where every number holds eight pixels. Where the eight part ways, in an `if` or a loop, each keeps its own values through masks. A fragment function that needs its neighbors, for `dfdx` or for a texture's smaller levels, gets blocks of four by two pixels. Function constants are alike for all eight, so an `if` made only of them is a real branch. What can't be written that way runs one pixel at a time, such as functions with threadgroup memory or atomic numbers. `metalc --verbose` says which, and why. Tests compare both ways (`metal_shader_tests`). `metalc --verbose` says which functions run one pixel at a time, and why. With `TAPSIM_METAL_ONE=1` all of them do, to compare the results.

How it works: Metal's language is close to C++, so `metalc` rewrites the rest and adds a wrapper for each shader. `src/MetalDraw.cpp` works out which pixels each triangle covers and calls the wrappers, on all cores. `half` is kept as a 32-bit `float`, so colours can differ from a device in the last digit.
