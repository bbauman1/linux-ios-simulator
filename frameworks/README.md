# frameworks

Clean-room versions of the Apple modules that are not about the screen, for building iOS apps on Linux. They are written
from Apple's public documentation. Nothing here comes from an SDK.

```sh
export SIMRENDER_DIR=...       # include/ and lib/ of the renderer, needed for CoreGraphics and ImageIO
scripts/build.sh out          # all modules, into one folder
scripts/test.sh out           # all tests, or name some: scripts/test.sh out SecurityTests
```

Needs Ubuntu 24.04, Swift 6.3.3, clang, `zlib1g-dev` and `libsqlite3-dev`. The first build downloads swift-crypto and compiles
BoringSSL. To use the result, pass `-I out -L out` and an rpath; importing a module links its library. `simbuild` takes the folder
as `moduleSearchPaths` and `librarySearchPaths`. A `.swiftmodule` works only with the compiler that built it, so build again
for another compiler.

| Module | What works | What does not |
| --- | --- | --- |
| CommonCrypto | MD5, SHA-1, SHA-2, HMAC, PBKDF2, random; AES, DES, 3DES (ECB, CBC, CTR, OFB) and RC4 | CAST, RC2, Blowfish, CFB, and XTS return `kCCUnimplemented`. No MD2 or MD4 |
| CryptoKit | Everything in swift-crypto 5.4.0 | `SecureEnclave.isAvailable` is false and its keys are not declared |
| Security | Keychain items, certificates, trust, RSA and EC keys, PKCS #12, random | Identities in the keychain, Secure Enclave keys, revocation, encryption with EC keys |
| Network | `NWPathMonitor`, `NWPath`, endpoints and addresses | `NWConnection`, `NWListener` |
| SystemConfiguration | `SCNetworkReachability` | Everything else |
| UniformTypeIdentifiers | `UTType`, about 120 system types, types declared in Info.plist | Localized names |
| Compression | The C API with `COMPRESSION_ZLIB` | Other algorithms return an error; `InputFilter` and `OutputFilter` |
| CoreGraphics | Geometry, colors, gradients, paths, images, bitmap contexts in 8-bit gray and RGB | PDF, patterns, clipping to a mask, fonts, 16-bit and float pixels |
| ImageIO | Reading PNG, JPEG, WebP and icon files with PNG frames, thumbnails, orientation; writing PNG and JPEG | GIF, HEIC, animation, metadata other than size and orientation |
| Darwin | Glibc, plus Mach time and memory use, `sysctl`, `os_unfair_lock`, extended attributes, `OSAtomic` | `kqueue`, `copyfile`, Mach messages, details of other threads, `F_FULLFSYNC` |
| FoundationAdditions | What Linux Foundation lacks, see below | Dates and addresses in `NSDataDetector`, Markdown blocks, iCloud |
| CoreFoundation | Type names, a few constants and functions | Most functions |
| SQLite3, zlib | The system's libraries under Apple's module names | |

## Worth knowing

- **Foundation.** These modules use the Foundation that comes with Swift for Linux, which hides its CoreFoundation types. So
  `CFString` is another name for `NSString` here, `CFDictionary` for `NSDictionary`, and so on. `query as CFDictionary` works in
  files that import CoreFoundation, Security or another module that re-exports it. On Apple's systems, Foundation alone is enough.
- **Keychain.** Items are in `Library/Keychains/simulator-keychain.plist` in the app's home folder. The file is not encrypted.
  Access groups and accessibility are stored and matched, but never cause a refusal.
- **Trust.** The authorities are the ones in this machine's `/etc/ssl/certs`, or in the file that `SSL_CERT_FILE` names.
- **Network state.** `SIM_NETWORK=none`, `wifi`, `cellular` or `ethernet` makes an app see that kind of connection. It does not
  block traffic.
- **Dynamic types.** The identifier of a type for an unknown extension looks different from the one an iPhone makes.
- **FoundationAdditions** is not a module of Apple's. It holds what Apple's Foundation has and Linux Foundation lacks: formatters for
  durations, relative dates, lists, units and names; `UndoManager`; `String(localized:)` with plurals; Markdown in `AttributedString`;
  `NSDataDetector`; `NSItemProvider`; `NSUserActivity`; `NSFileCoordinator`; shared app folders; weak collections; associated objects;
  memory pressure and more. Import it in every file with `-Xfrontend -import-module -Xfrontend FoundationAdditions`, so that code that only
  says `import Foundation` compiles. It uses public Foundation API and ICU only. `NSLocalizedString` still goes to Linux Foundation, which
  crashes on keys in a `.stringsdict`.
- **Settings for FoundationAdditions.** `SIM_THERMAL_STATE=fair|serious|critical`, `SIM_LOW_POWER_MODE=1`, and
  `SIMULATOR_SHARED_CONTAINERS`, a folder for app groups that several apps share. Posting `SimulatorMemoryPressure` to the default
  notification center, with 1, 2 or 4 under "event", sets off memory pressure sources.
- **Darwin** is not in `out/` itself but in `out/darwin/include`. Packages that also support Linux ask `canImport(Darwin)` and would
  take the code meant for Apple. Add `-I out/darwin/include` only for a target that imports Darwin. It also needs the `os` module of
  `xcode-build/runtime/os`; if you have no copy, use the one in `out/darwin/os`.
- **sysctl.** `hw.machine` is this computer's own processor, as in Apple's simulator. The version comes from
  `SIMULATOR_RUNTIME_VERSION` and `SIMULATOR_RUNTIME_BUILD_VERSION`, or else is 18.0.
- **Swift Testing** imports `_Testing_CoreGraphics` by itself in files that import both Testing and CoreGraphics. It is empty here.
- **CoreGraphics.** This one is for packages built with stock Swift. Apps that use `uikit/` get the CoreGraphics in there instead.
  Never load both into one process: an image of one is not an image of the other.

## Third-party code

[swift-crypto](https://github.com/apple/swift-crypto) 5.4.0 (Apache 2.0), which contains BoringSSL (Apache 2.0 and others, see its
LICENSE) and XKCP. `scripts/crypto.sh` fetches it at a pinned commit. CryptoKit is swift-crypto's own source, compiled under
that name. CommonCrypto and Security link BoringSSL for ciphers, certificates and keys, with its symbols hidden.
