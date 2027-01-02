# Third-party software

Little from other projects is stored in this repository. `./tapsim setup` downloads the rest from its own source, or
installs it from Ubuntu, and builds it on your machine. Anyone who hands out built copies also has to pass on the licenses below.

## Stored in this repository

| What | Where | License |
| --- | --- | --- |
| [Phosphor Icons](https://github.com/phosphor-icons/core) 2.1.1, converted to outlines | `symbols/data/symbols.bin` | MIT, [text](symbols/licenses/phosphor-icons-MIT.txt) |
| Lines of the [Swift](https://github.com/swiftlang/swift) compiler and runtime, inside a patch that changes them | `compiler/patches/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| Lines of [libobjc2](https://github.com/gnustep/libobjc2), inside a patch that changes them | `compiler/patches/` | MIT, [text](compiler/patches/LICENSE-libobjc2.txt) |
| Lines of [swift-foundation](https://github.com/swiftlang/swift-foundation), inside a patch that changes them | `compiler/patches/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| Lines of [swift-corelibs-libdispatch](https://github.com/swiftlang/swift-corelibs-libdispatch), inside a patch that changes them | `compiler/patches/libdispatch-objc-objects.patch` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| The Swift side of Dispatch, from [Swift 5.3](https://github.com/swiftlang/swift/tree/release/5.3/stdlib/public/Darwin/Dispatch) and swift-corelibs-libdispatch, changed for Linux | `compiler/overlay/Dispatch/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| Lines of [GNUstep Base](https://github.com/gnustep/libs-base), inside a patch that changes them | `compiler/patches/gnustep-base-home-and-run-loop.patch` | LGPL-2.1, unlike the rest of this repository, [text](compiler/patches/LICENSE-gnustep-base.txt) |
| `CGFloat.swift` and the files in `corelibs/`, some shortened, from [swift-corelibs-foundation](https://github.com/swiftlang/swift-corelibs-foundation) | `compiler/overlay/CoreFoundation/`, `compiler/overlay/Foundation/corelibs/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| [OpenCombine](https://github.com/OpenCombine/OpenCombine), as one module | `swiftui/Sources/Combine/` | MIT, [text](swiftui/Sources/Combine/LICENSE-OpenCombine) |
| Lines of [swift-foundation](https://github.com/swiftlang/swift-foundation), inside a patch that changes them | `frameworks/patches/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| The table of PDF417 bars, and the way through Aztec and PDF417 codes, from [ZXing](https://github.com/zxing/zxing), rewritten in Swift | `frameworks/Sources/CoreImage/Barcodes.swift`, `BarcodeTable.swift` | Apache 2.0, [text](licenses/zxing.txt) |
| Files that [CocoaPods](https://github.com/CocoaPods/CocoaPods) generates in a project, as a test fixture | `xcode-build/Tests/SimBuildCoreTests/Fixtures/Pods/` | MIT |
| Coastlines, countries, states, lakes, rivers and main roads of [Natural Earth](https://www.naturalearthdata.com), simplified by `frameworks/scripts/make-world.py`, and its airports | `world.bin` and `places.bin` in `frameworks/Sources/_MapData` | Public domain |
| Names, places and populations of cities from [GeoNames](https://www.geonames.org), by way of [geonamescache](https://github.com/yaph/geonamescache) | `frameworks/Sources/_MapData/places.bin` | [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/), data of GeoNames shortened and converted |
| [bcdec](https://github.com/iOrange/bcdec) and [etcdec](https://github.com/iOrange/etcdec) by Sergii Kudlai, unchanged | `objc-frameworks/src/third_party/` | MIT or public domain, [text](licenses/bcdec-etcdec.txt) |
| [libfacedetection](https://github.com/ShiqiYu/libfacedetection) at 6e55db2, unchanged | `frameworks/Sources/CoreImage/faces/libfacedetection/` | BSD 3-Clause, [text](licenses/libfacedetection.txt) |
| [LZFSE](https://github.com/lzfse/lzfse) at e634ca5, unchanged | `frameworks/Sources/Compression/lzfse/` | BSD 3-Clause, [text](licenses/lzfse.txt) |

## Downloaded while an app shows a map

MapKit draws streets and satellite pictures from these when the machine is online, and shows their credit on the map. Nothing of them is stored in this repository.

| What | License |
| --- | --- |
| Map data by [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors | ODbL 1.0 |
| Its tiles by [OpenFreeMap](https://openfreemap.org), in the layout of [OpenMapTiles](https://openmaptiles.org) | Data ODbL 1.0, layout CC BY 4.0 |
| Aerial pictures of the United States: map services and data available from U.S. Geological Survey, National Geospatial Program ([terms](https://www.usgs.gov/faqs/what-are-terms-uselicensing-map-services-and-data-national-map)) | Public domain |
| Satellite pictures (Blue Marble): we acknowledge the use of imagery provided by services from NASA's [Global Imagery Browse Services](https://nasa-gibs.github.io/gibs-api-docs/) (GIBS), part of NASA's Earth Science Data and Information System (ESDIS) | Open data |
| Tiles of the [Overture Maps Foundation](https://docs.overturemaps.org/attribution/) | ODbL 1.0; places CDLA Permissive 2.0 and Apache 2.0 |

## Downloaded by `./tapsim setup`

libobjc2, GNUstep and libdispatch come from the copies kept by [OpenSwiftProject](https://github.com/OpenSwiftProject).

| What | Used for | License |
| --- | --- | --- |
| [Swift](https://swift.org) 6.3.3 toolchain | Compiler, standard library, Foundation, SwiftSyntax | Apache 2.0 with Runtime Library Exception |
| [swift-foundation](https://github.com/swiftlang/swift-foundation) 6.3.3, changed by `frameworks/patches/` | One of Foundation's libraries | Apache 2.0 with Runtime Library Exception |
| [Skia](https://github.com/google/skia), with one line removed by `rendering/scripts/build-skia.sh` | Drawing | BSD-3-Clause |
| [libobjc2](https://github.com/gnustep/libobjc2) 2.3 | Objective-C runtime under UIKit | MIT |
| [GNUstep Base](https://github.com/gnustep/libs-base) 1.31.1 | Foundation under UIKit, as a separate shared library | LGPL-2.1 |
| [GNUstep Make](https://github.com/gnustep/tools-make) 2.9.3 | Builds GNUstep Base | GPL-3.0; a build tool, not part of the result |
| [swift-corelibs-libdispatch](https://github.com/swiftlang/swift-corelibs-libdispatch) | Queues under GNUstep | Apache 2.0 with Runtime Library Exception |
| [swift-crypto](https://github.com/apple/swift-crypto) 5.4.0, with BoringSSL and XKCP inside | CryptoKit, CommonCrypto, Security | Apache 2.0; its LICENSE and NOTICE list the parts |
| [PDFium](https://pdfium.googlesource.com/pdfium/) 8244, as built by [pdfium-binaries](https://github.com/bblanchon/pdfium-binaries) | PDF in Core Graphics and PDFKit | BSD-3-Clause and Apache 2.0; its libraries (FreeType, libjpeg-turbo, OpenJPEG, Little CMS and others) have licenses of their own |
| [QuickJS](https://github.com/quickjs-ng/quickjs) 0.19.0 (quickjs-ng) | JavaScriptCore | MIT |
| [swift-system](https://github.com/apple/swift-system) 1.9.1 | System | Apache 2.0 with Runtime Library Exception |
| [SQLite](https://sqlite.org) 3.54.0, from [swift-toolchain-sqlite](https://github.com/swiftlang/swift-toolchain-sqlite), built with the options that Apple's has | Databases of apps, Core Data, SwiftData | Public domain |
| [Box2D](https://github.com/erincatto/box2d) 3.1.1 | SpriteKit's physics | MIT |
| [Bullet](https://github.com/bulletphysics/bullet3) 3.25 | SceneKit's physics | zlib |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | `simbuild`'s command line | Apache 2.0 with Runtime Library Exception |
| [Inter](https://github.com/rsms/inter) 4.0, changed: `rendering/fonts/` holds it with rounded stroke ends, made by `rendering/scripts/make-rounded-fonts.py` | Text in the rounded system font | SIL Open Font License 1.1, in `rendering/fonts/OFL.txt` |
| [Noto Sans CJK](https://github.com/notofonts/noto-cjk) | Chinese, Japanese and Korean text | SIL Open Font License 1.1 |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.49.1 with the packages it is built from, only when an app needs it | Writing the project of apps that come with a `project.yml` | MIT, BSD and Apache 2.0, [texts](licenses/xcodegen.txt) |
| The viewer's npm packages, listed in `viewer/package-lock.json` | Viewer and agent API | MIT, ISC, BSD and Apache 2.0 |

## Downloaded when an app needs it

| What | Used for | License |
| --- | --- | --- |
| [XcodeGen](https://github.com/yonaskolb/XcodeGen) 2.49.1 and the packages it uses | Makes the Xcode project of apps that only have a `project.yml` | MIT; its `Package.resolved` lists the packages |
| Parts for Linux of [libuv](https://github.com/libuv/libuv), in the version that an app has a copy of | Apps that build libuv from a copy with only the parts for Apple's systems | MIT |

## Installed from Ubuntu

HarfBuzz, FreeType, ICU, libpng, libjpeg-turbo, libwebp, zlib, Expat, libxml2, SQLite, curl, FFmpeg, Poppler, librsvg, and the fonts Inter,
JetBrains Mono, Liberation, DejaVu, Noto and Noto Color Emoji. Each package has its license in `/usr/share/doc/<package>/copyright`.
`objc-frameworks/` draws OpenGL ES with [Mesa](https://www.mesa3d.org) (MIT) and links [OpenSSL](https://www.openssl.org) 3 (Apache 2.0) for
its CommonCrypto. `setup` does not install Mesa yet.
HEIC and AVIF pictures are read by [libheif](https://github.com/strukturag/libheif) and [libde265](https://github.com/strukturag/libde265) (LGPL-3.0)
and libaom (BSD), if those packages are installed. The renderer loads libheif while an app runs. HEIC pictures are written with
[x265](https://www.x265.org) (GPL-2.0), which Ubuntu's FFmpeg brings along and libheif loads as a plugin. Without it apps can't write them, and the rest works.
`frameworks/` loads the system's OpenSSL 3 for connections with TLS in Network, Brotli (MIT) and liblzma (public domain) in Compression, and [Tesseract](https://github.com/tesseract-ocr/tesseract) (Apache 2.0) in Vision, if they are installed.
The English hyphenation patterns (`hyphen-en-us`) are read from their own file while an app runs.

## In a ready-made package

A package with built files has to carry the license texts. [`licenses/`](licenses) holds them; copy the whole folder and this file.

| Part of the package | Texts in `licenses/` |
| --- | --- |
| `libsimrender` (Skia is built in) | `skia.txt`, `skia-skcms.txt` |
| `libsimsymbols` | `phosphor-icons.txt` |
| `Combine` | `opencombine.txt` |
| The changed `libFoundationEssentials` | `swift-toolchain.txt` |
| Noto Sans CJK font | `noto-cjk-OFL-1.1.txt` |
| Tapsim Rounded, Compressed, Condensed and Expanded fonts (changed Inter) | `inter-OFL-1.1.txt` |
| `libobjc`, `libgnustep-base`, `libdispatch` | `libobjc2.txt`, `gnustep-base-LGPL-2.1.txt`, `libdispatch-and-swift-argument-parser.txt` |
| CryptoKit, CommonCrypto, Security | `swift-crypto.txt`, `swift-crypto-NOTICE.txt`, `boringssl.txt`, `xkcp.txt` |
| `xcodegen` | `xcodegen.txt` |
| `libpdfium` | `pdfium.txt`, and `pdfium-rust.html.gz`, which `scripts/package.sh` adds |
| JavaScriptCore (QuickJS is built in) | `quickjs.txt` |
| SpriteKit (Box2D is built in) | `box2d.txt` |
| SceneKit (Bullet is built in) | `bullet.txt` |
| Swift's compiler and libraries | `swift-toolchain.txt`, `llvm.txt`, `swift-foundation-icu.txt`, `icu.txt` |
| System | `swift-toolchain.txt` |
| `simbuild` | `libdispatch-and-swift-argument-parser.txt` |

- **GNUstep Base is LGPL.** Keep `libgnustep-base.so` a separate file that users can replace, and publish the exact source it was
  built from (OpenSwiftProject/libs-base at `base-1_31_1`) as an archive next to the package. Leave out GNUstep's
  command line tools and GNUstep Make, which are GPL.
- **npm packages:** keep the license file inside each folder of `node_modules`. All 99 packages used at run time have one.
- **Ubuntu packages:** let the installer install them with apt. A library, font or program copied into the package needs its
  `/usr/share/doc/<package>/copyright` too, and copyleft ones, such as FFmpeg and GnuTLS, need their source.
