# Third-party software

Almost nothing from other projects is stored in this repository. `./tapsim setup` downloads the rest from its own source, or
installs it from Ubuntu, and builds it on your machine. Anyone who hands out built copies also has to pass on the licenses below.

## Stored in this repository

| What | Where | License |
| --- | --- | --- |
| [Phosphor Icons](https://github.com/phosphor-icons/core) 2.1.1, converted to outlines | `symbols/data/symbols.bin` | MIT, [text](symbols/licenses/phosphor-icons-MIT.txt) |
| Lines of the [Swift](https://github.com/swiftlang/swift) compiler and runtime, inside a patch that changes them | `compiler/patches/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| Lines of [libobjc2](https://github.com/gnustep/libobjc2), inside a patch that changes them | `compiler/patches/` | MIT, [text](compiler/patches/LICENSE-libobjc2.txt) |
| `CGFloat.swift` from [swift-corelibs-foundation](https://github.com/swiftlang/swift-corelibs-foundation) | `compiler/overlay/CoreFoundation/` | Apache 2.0 with Runtime Library Exception, [text](compiler/patches/LICENSE-swift.txt) |
| Files that [CocoaPods](https://github.com/CocoaPods/CocoaPods) generates in a project, as a test fixture | `xcode-build/Tests/SimBuildCoreTests/Fixtures/Pods/` | MIT |

## Downloaded by `./tapsim setup`

libobjc2, GNUstep and libdispatch come from the copies kept by [OpenSwiftProject](https://github.com/OpenSwiftProject).

| What | Used for | License |
| --- | --- | --- |
| [Swift](https://swift.org) 6.3.3 toolchain | Compiler, standard library, Foundation, SwiftSyntax | Apache 2.0 with Runtime Library Exception |
| [Skia](https://github.com/google/skia), with one line removed by `rendering/scripts/build-skia.sh` | Drawing | BSD-3-Clause |
| [libobjc2](https://github.com/gnustep/libobjc2) 2.3 | Objective-C runtime under UIKit | MIT |
| [GNUstep Base](https://github.com/gnustep/libs-base) 1.31.1 | Foundation under UIKit, as a separate shared library | LGPL-2.1 |
| [GNUstep Make](https://github.com/gnustep/tools-make) 2.9.3 | Builds GNUstep Base | GPL-3.0; a build tool, not part of the result |
| [swift-corelibs-libdispatch](https://github.com/swiftlang/swift-corelibs-libdispatch) | Queues under GNUstep | Apache 2.0 with Runtime Library Exception |
| [swift-crypto](https://github.com/apple/swift-crypto) 5.4.0, with BoringSSL and XKCP inside | CryptoKit, CommonCrypto, Security | Apache 2.0; its LICENSE and NOTICE list the parts |
| [swift-argument-parser](https://github.com/apple/swift-argument-parser) | `simbuild`'s command line | Apache 2.0 with Runtime Library Exception |
| [Noto Sans CJK](https://github.com/notofonts/noto-cjk) | Chinese, Japanese and Korean text | SIL Open Font License 1.1 |
| The viewer's npm packages, listed in `viewer/package-lock.json` | Viewer and agent API | MIT, ISC, BSD and Apache 2.0 |

## Installed from Ubuntu

HarfBuzz, FreeType, ICU, libpng, libjpeg-turbo, libwebp, zlib, Expat, libxml2, SQLite, curl and FFmpeg, and the fonts Inter,
JetBrains Mono, Liberation, DejaVu, Noto and Noto Color Emoji. Each package has its license in `/usr/share/doc/<package>/copyright`.
The English hyphenation patterns (`hyphen-en-us`) are read from their own file while an app runs.
