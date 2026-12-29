# xcode-build

`simbuild` reads Xcode projects, workspaces and Swift packages on Linux, works out what to compile, and builds
it into an iOS app bundle whose code is a native Linux program.

## Use

Needs Ubuntu 24.04, Swift 6.3, clang, lld and ninja. Swift comes from the `swift:6.3.3-noble` Docker image or
swift.org.

```sh
swift build
.build/debug/simbuild list MyApp.xcodeproj             # targets and schemes
.build/debug/simbuild settings MyApp -t MyApp          # resolved build settings
.build/debug/simbuild describe MyApp -t MyApp          # sources, resources, dependencies, as JSON
.build/debug/simbuild imports MyApp -t MyApp           # Apple modules the app and its packages need
.build/debug/simbuild plan MyApp -t MyApp -o out       # writes out/plan.json and out/build.ninja
.build/debug/simbuild build MyApp -t MyApp -o out      # and runs it
```

The app is written to `out/Products/<Configuration>-iphonesimulator/<Name>.app`.

`list`, `describe` and `settings` accept `--no-packages`, which only reads files. Without it, package manifests
are run and packages may be downloaded.

## Compilers

`--toolchain file.json` says which compilers to use and where the simulator's frameworks are. Every key is optional,
and relative paths are relative to the file. `Sources/SimBuildCore/Toolchain.swift` lists the defaults.

```json
{
  "swiftc": "/opt/swift-objc/usr/bin/swiftc",
  "objcInterop": true,
  "nativePlatformConditions": false,
  "moduleSearchPaths": ["sdk/modules"],
  "headerSearchPaths": ["sdk/include"],
  "librarySearchPaths": ["sdk/lib"],
  "hostSwift": "swift",
  "hostSwiftc": "swiftc"
}
```

- `objcInterop`: the compiler accepts `@objc` and can write `App-Swift.h`. Turns on generated headers and mixed
  Swift and Objective-C modules.
- `nativePlatformConditions`: the compiler itself treats `#if os(iOS)` as true. The stock Linux compiler does not, so by
  default it reads copies of those files with the conditions already answered. Line and column numbers are unchanged.
- `hostSwift`, `hostSwiftc`: stock compilers for package manifests and macros, which run on the build machine.

`examples/uikit-objc-toolchain.json` builds Objective-C apps against `uikit/` from this repo and GNUstep:

```sh
simbuild build Tests/SimBuildCoreTests/Fixtures/HelloObjC --toolchain examples/uikit-objc-toolchain.json -o out
```

It expects UIKit in `uikit/build` and the runtime that `uikit/scripts/setup-runtime.sh` installs. Swift apps need the
Swift compiler from `compiler/` and Swift modules for the frameworks.

What the frameworks need to provide: a Swift module or clang module for each framework an app imports, built with
`-module-link-name` so that the library is linked by importing it, and a `Darwin` module, because code that falls through
`#if os(Linux)` imports it.

## Tests

```sh
swift build && swift test
```

`Tests/SimBuildCoreTests/Fixtures/Sampler` is an app with a framework, C code, a local package with resources, a script
phase, xcconfig files and an Xcode 16 synchronized folder. The tests build it in Debug and Release and check what it prints.

## Resources

- Asset catalogs become `Assets.simassets`, described in [`contracts/compiled-assets.md`](../contracts/compiled-assets.md).
  The Swift names for assets, such as `Image(.logo)`, are generated when the frameworks include `DeveloperToolsSupport`.
- String catalogs become `.strings` and `.stringsdict` files. The Foundation that comes with Swift 6.3.3 on Linux
  crashes when it looks up a plural from a `.stringsdict`, so the simulator's Foundation has to handle those.

## Not done yet

These are reported as warnings when a project uses them: storyboards and XIBs (copied as XML), Core Data models, Metal,
custom build rules, build tool plugins, `.embedInCode` resources and binary-only frameworks. Test bundles compile but
have no runner. CocoaPods has not been tried.

Script phases run only if they name their outputs and use nothing that is specific to macOS. `--scripts all` runs every
script and `--scripts none` runs none.

## Design notes

- `project.pbxproj` is read directly rather than through a typed library, because XcodeProj 9.9.0 drops fields that
  matter, such as an xcconfig file inside a synchronized folder.
- Apple's open source [swift-build](https://github.com/swiftlang/swift-build) was the reference for how settings combine
  and which compiler flags they produce. It is not used as the engine: its Apple platform support produces Mach-O through
  Apple's own tools.
- SwiftPM resolves package versions and reads manifests. The targets are laid out here, since SwiftPM would build them for
  Linux and drop everything conditional on iOS.
