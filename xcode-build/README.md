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
.build/debug/simbuild run MyApp -t MyApp -o out        # builds, then starts the app
```

The app is written to `out/Products/<Configuration>-iphonesimulator/<Name>.app`.

`list`, `describe` and `settings` accept `--no-packages`, which only reads files. Without it, package manifests
are run and packages may be downloaded.

## Running

`simbuild run` builds an app and starts it. What follows `--` goes to the app. The app replaces the `simbuild` process, so
signals and the exit code are the app's own, and other tools can start it like any program:

```sh
viewer/bin/simview run -- xcode-build/.build/debug/simbuild run MyApp --toolchain toolchain.json
```

Each app gets its own home folder, `out/Data/<bundle identifier>`, with `Documents`, `Library` and `tmp`. It is kept between
runs. `--reset` empties it, and `--data` uses another folder. Two keys of the toolchain file apply here: `runtimeLibraryPaths`,
for libraries that the simulator's own libraries load, and `environment`. Variables that are already set win over `environment`.

A scheme gives the app its arguments, environment variables and `.storekit` file, as in Xcode. It is the one that `--scheme` names,
or else the target's own, which has the same name. Variables that are already set win, and arguments after `--` come last.
A scheme that `--scheme` names is also built in its own configuration, unless `--configuration` names another.
`simbuild same-build` tells which target and configuration that is. `tapsim` uses it to give schemes that build the same thing
one folder, so that the second one compiles nothing again and finds the app's data.
In releases up to January 2027 each scheme had a folder of its own. `tapsim run` moves the app's data from there to the shared folder.
If both have some, the data used last counts, and the other stays beside it as `Data.other-scheme`.

Projects can keep large files in Git LFS. If those weren't downloaded, the plan names how many there are and where to run `git lfs pull`.

The entitlements file of a target goes into the app as `archived-expanded-entitlements.xcent`, with its settings filled in. Nothing is
checked against it: CloudKit and SwiftData look up the app's iCloud containers and app groups there.

Fonts that `UIAppFonts` in Info.plist lists are loaded before the app starts. Other fonts in the app are not, as on iOS.

This is not a sandbox. The app can still read and write anything that you can.

## Running tests

`./tapsim build` and `run` also take a folder that only has a `project.yml`. They write the project with
[XcodeGen](https://github.com/yonaskolb/XcodeGen), which is built once when it is first needed.

`simbuild test` builds the unit test targets and runs them, both XCTest and Swift Testing. `-t` chooses a target and `--filter`
takes part of a name, such as `CartTests/testTotal`. It fails if a test fails or if nothing matches.
The program has the variables that Xcode sets, such as `XCTestConfigurationFilePath`, and its Swift names can be looked up with `dlsym`, as
in Apple's test bundles.

The app's code and the tests go into one program, so `@testable import` works. `Bundle.main` shows the app's files, plus the tests'
own. Each run starts with an empty home folder.

As in Xcode, tests with a `TEST_HOST` run inside their app: it starts, and once it is on screen the tests run on its main thread. That
needs a simulator, which `./tapsim test <project>` provides. An app that doesn't start is reported, and its tests then run without it.
With `simbuild test` alone, all unit tests run without the app, so there is no running `UIApplication`.

XCTest methods are found by reading the source, because Linux has no Objective-C runtime to ask. Tests written in Objective-C are
not run.

Builds in one output folder wait for each other. Tests are best given a folder of their own, as `./tapsim test` does: the app in them
is built with another main function, so switching between the two would compile it again each time.

UI tests (XCUITest) start the app, so they need a simulator. `./tapsim test <project>` gives them one and runs unit tests too. It is
short for `simview uitest -- simbuild test <project> ...`. The app is the one that `TEST_TARGET_NAME` names. Its home folder is empty
at the start and is kept from one test to the next, as on a device. After a failure, a screenshot and the elements of the screen are
in the folder that the last line names, beside the attachments that the tests add themselves.

## Packages

SwiftPM fetches packages and reads their manifests. Manifests are compiled as if on macOS, where Xcode runs them, because some
refuse to work on Linux or describe other targets there. One that only compiles as Linux is read that way.

An app made in Swift Playgrounds, a folder `Name.swiftpm` whose manifest has an `.iOSApplication`, is built like the app of a project:
the manifest gives its Info.plist, icon, accent color, orientations and permissions, and its resources are in the app itself, so both
`Bundle.main` and `Bundle.module` find them. An icon chosen from those that Playgrounds draws is left out.

Build tool plugins of package targets run as they do with SwiftPM: the plugin is compiled for this machine and asked for its
commands while the build is planned, and the programs that it uses are built first. Like macros, they are the package's own
code, and nothing keeps them inside a sandbox. Prebuild commands run before every build.
Plugins that an Xcode project names for the app itself run too; they see it as a package's target in the project's folder. Some
packages only give out the plugin's program compiled, in an `.artifactbundle`. If it has none for Linux and comes from a release on
GitHub, simbuild compiles the same version from its source, once, into `~/.cache/tapsim/build-tools`. Style checkers such as SwiftLint
are left out with a warning.

Some packages, pods and projects come with a library that is already compiled (an `.xcframework`). simbuild converts the part for
Intel simulators to Linux's format during the build, on your machine, if it is a static library written in C or Rust. The machine
code stays the same. Functions of Apple's system that take other values than Linux's go through
`runtime/compiled-libraries/support.c`; `same-on-linux.txt` lists those that are called directly. If the library calls a system
function that is in neither, the app stops and says which. Still missing, with a warning that says why: dynamic libraries,
libraries with Objective-C or Swift in them, C++ that needs Apple's standard library, networking, and ARM processors. If such a
library brings a Swift interface, simbuild writes a stand-in with the same names that does nothing, so that the app builds without it.

If such a library can't be downloaded or converted, but its source is public, build it for Linux yourself and set `SIM_LIBRARIES` to a
folder with one item for each binary target: `<target>/` with the static library (`.a`) and, if the download has headers, `include/`
with them and a `module.modulemap`. An `<target>.xcframework` there works too. For a Bazel workspace, a folder named after a rule that
simbuild can't run may hold the source files that the rule makes.

## Bazel

A folder with a `MODULE.bazel` or `WORKSPACE` and no Xcode project is read as a Bazel workspace. Bazel itself isn't used:
`scripts/read-bazel.py` runs the BUILD files, and simbuild builds the `ios_application` with its libraries, resource bundles and
commands.

```sh
./tapsim build path/to/workspace
simbuild build path/to/workspace --target //App:App --set //App:someFlag=True
```

- `select` gets the values of a debug build for the simulator. Flags of the workspace are set with `--set`.
- A `genrule` runs as written, in a folder that shows the workspace the way Bazel would. `TARGET_CPU` is `k8`, Linux, if the command
  knows it, and `ios_sim_arm64` otherwise.
- Commands written for a Mac find stand-ins for `xcrun`, `libtool`, `lipo` and others, made by `scripts/mac-tools.sh`, which pass the work
  to the computer's own tools. Programs that a command needs, such as CMake, Meson, NASM or gperf, have to be installed.
- `http_file` downloads are fetched and checked against their sum. Tools for the Mac aren't: the computer's own are used.
- Git submodules have to be there: `git submodule update --init`.
- Rules that the workspace writes itself run too. The reader works out the commands that they ask for, and simbuild runs those, several
  at a time and only the ones with something new.
- Reading a workspace can already run its commands: repository rules, and those that make pieces of Info.plist.
- `http_archive` and the workspace's repository rules are made in `~/.cache/tapsim/bazel` when something needs them. An archive with a
  tool for the Mac is replaced by the one for Linux if it has the same address apart from that word; its sum can't be checked then.
- `rust_static_library` and programs in Rust are built by `cargo`, which has to be installed (https://rustup.rs). Crates get the versions
  that MODULE.bazel names.
- On Intel and AMD, a library whose rule only describes ARM loses the flags and files for that, and gets the Intel files next to them.
- A copy of libuv with only Apple's parts gets the ones for Linux from libuv's repository, in the same version.
- Left out, with a warning: app extensions, and rules that it doesn't know.

## CocoaPods

Run `pod install`, then build the `.xcworkspace` as usual. CocoaPods works on Linux; it needs Ruby, git and rsync.

```sh
gem install cocoapods
LANG=C.UTF-8 pod install      # add --allow-root when running as root
simbuild run App.xcworkspace
```

Pods can be static libraries or frameworks (`use_frameworks!`). CocoaPods copies frameworks and resources into the app with
scripts that need a Mac, so simbuild does that itself from the lists that belong to those scripts. Pods that come as
`.xcframework` files are converted as described above, or left out with a warning. Two parts of Firebase come that way: Firestore, for which simbuild asks Firebase's manifest for
the source instead (it sets `FIREBASE_SOURCE_FIRESTORE`), and Analytics, for which the compiler for Objective-C has a stand-in that sends
nothing. Pods written in Objective-C need a toolchain with UIKit and Foundation headers.
Masonry works once our UIKit has the few names that it lacks.
Swift that uses Objective-C pods, or the other way round, also needs a compiler with interop, see below.

If the CocoaPods CDN cannot be reached, name the pod's repository in the Podfile with `:git` and `:tag`.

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
- `simulatesIOSVersion`: the compiler has the option `-simulate-ios-version` and gets each target's lowest iOS version, so that names
  which are obsolete there are gone, as in Xcode. `scripts/get-objc-compiler.sh` sets it if the compiler has the option.
- `nativePlatformConditions`: the compiler itself treats `#if os(iOS)` as true. The stock Linux compiler does not, so by
  default it reads copies of those files with the conditions already answered. Line and column numbers are unchanged.
  In the same copies, `import UIKit.UIImage` becomes `import UIKit`, because only C modules can be imported in parts.
  The copies also make `#available(iOS 26, *)` follow `SIM_IOS`, because on Linux it is always true. This is only for versions after 18.0.
- `implicitImports`: modules that every Swift file sees without importing them. Apple's Foundation includes `URLSession`,
  Core Foundation and the unfair locks, and app code relies on it. On Linux these are in `FoundationNetworking`,
  `CoreFoundation` and `os_lock`. Targets that import neither Foundation nor one of Apple's frameworks do not get them.
  Unit tests also see UIKit, which Apple's XCTest brings along, and a target that uses SwiftUI and Core Data sees what the two
  offer together (`managedObjectContext`) in every file.
- `foundationSources`: Swift files to compile into every module that uses Foundation. What a module declares itself wins over
  what it imports, so these can replace functions that do not work on Linux.
- `modulePathsWhenImported`: more module folders, by module name, as in `{ "Darwin": ["sdk/darwin"] }`. Only targets that
  import the module get them, along with the targets that depend on those. Packages that support Linux ask
  `canImport(Darwin)`, and would take their Apple branch if every target could find it.
- `linuxPackages`: packages to build the way they are built for Linux, by name in lowercase. They get Linux's answers to `#if`
  and none of the simulator's modules or headers. Use it for packages that support Linux and rely on parts of Apple's systems that the
  simulator lacks, such as `swift-numerics`. One that depends on `swift-crypto`, such as `vapor`, still finds the simulator's modules,
  because that package takes CryptoKit there.
- `linuxPackageModulePaths`: module folders for single packages of `linuxPackages`, by package name, as in
  `{ "grdb.swift": ["modules/combine"] }`. GRDB offers publishers when it can import Combine, and is otherwise built for Linux.
- `pluralStrings`: set to false when Foundation cannot read `.stringsdict` files. String catalogs are then built with only
  the "other" form of each plural. The rules, and a project's own `.stringsdict` files, go into files that end in `.plurals`
  instead. They have the same contents, and `String(localized:)` from `frameworks/` can read them.
  A key that is only in a project's `.stringsdict` is not found by `NSLocalizedString`, which then returns the key.
- `hostSwift`, `hostSwiftc`: stock compilers for package manifests and macros, which run on the build machine.

`examples/uikit-objc-toolchain.json` builds Objective-C apps against `uikit/` from this repo and GNUstep:

```sh
simbuild build Tests/SimBuildCoreTests/Fixtures/HelloObjC --toolchain examples/uikit-objc-toolchain.json -o out
```

`examples/swiftui-toolchain.json` builds SwiftUI apps with the stock compiler and the modules from `swiftui/`.

The first one expects UIKit in `uikit/build` and the runtime that `uikit/scripts/setup-runtime.sh` installs.

Swift apps that use UIKit build with the stock compiler too. `uikit-bridge/scripts/build.sh out` makes the UIKit module, the
program that rewrites `@objc` and `#selector`, and a toolchain file for simbuild:

```sh
simbuild run ../test-apps/03-contacts-uikit --toolchain out/toolchain.json -o build
```

In the SwiftUI example, `headerSearchPaths` holds stand-ins for the Foundation and UIKit headers, in `runtime/umbrella-headers`. Xcode's template
for a framework includes one of them, and there is no Objective-C Foundation with this compiler.

`action == @selector(copy:)` in `.m` and `.mm` files is compiled as `sel_isEqual(action, @selector(copy:))`, because Linux's runtime can
hold several records for one name (`SelectorComparison.swift`). Comparisons of two variables, and those in headers, are left as they are.

Stock Swift knows no Objective-C. When something that goes into the app has `.m` files with Objective-C in them, simbuild takes the
toolchain that `objcToolchain` names instead, and says which file made it do so. `fetchObjcToolchain` is a command that makes that
file; it runs before each such build and should be quick when there is nothing to do. `./tapsim setup` points both at
`scripts/get-objc-compiler.sh`. `--keep-toolchain` stays with the first toolchain, for apps that can do without that code.

Packages that ask for newer Swift tools than the installed ones are read as if they asked for the installed ones. Those from the internet
get a copy of their repository for that, in the build folder.

A folder with a `project.yml` and no Xcode project is for XcodeGen. `xcodeGen` is a command that prints where that program is, and builds
it the first time (`scripts/get-xcodegen.sh`). simbuild then runs `xcodegen generate` in the folder, as its developer would.

`examples/interop-toolchain.json` uses the Swift compiler from `compiler/`, which has Objective-C interop, for targets that mix
Swift and Objective-C. It expects the packaged compiler in `/opt/sim-swift`. `Fixtures/Mixed` is an example. That compiler's
Foundation still misses common names, such as `NSLocalizedString`, `URLRequest` and `String(format:)`, so few apps build with it.

What the frameworks need to provide: a Swift module or clang module for each framework an app imports, built with
`-module-link-name` so that the library is linked by importing it, and a `Darwin` module, because code that falls through
`#if os(Linux)` imports it.

Apps that import `os` or `OSLog` need the modules in [runtime/os](runtime/os/README.md).

## Tests

```sh
swift build && swift test
```

`Tests/SimBuildCoreTests/Fixtures/Sampler` is an app with a framework, C code, a local package with resources, a script
phase, xcconfig files and an Xcode 16 synchronized folder. `Fixtures/Pods` has two apps that use a pod. The tests build it in Debug and Release and check what it prints.

## Source rewriter

`sourceRewriter` in the toolchain file names a program that changes Swift code before it is compiled, as in
`"sourceRewriter": ["../tools/rewrite", "--names", "$(TOOLCHAIN_FILE_DIR)/names.json"]`. It exists for code that stock Swift cannot compile on Linux, such as `@objc`
and `#selector`. simbuild runs it once for each Swift module that mentions UIKit, `@objc`, `#selector`, `#keyPath`, `@IB…` or
`@NSManaged`, and adds these arguments:

| Argument | Meaning |
| --- | --- |
| `--module <name>` | The module's name |
| `--sources <file>` | A text file with one source path on each line. Their platform conditions are already answered |
| `--output <folder>` | Where to write changed files |
| `--map <file>` | JSON to write: an object from each changed source path to its new copy |

The compiler reads the copies under the original names, so a rewriter should keep the line numbers. A status other than 0 stops
the build. These modules are compiled whole after a change, because one file's rewriting can depend on another file.

## Resources

- Asset catalogs become `Assets.simassets`, described in [`contracts/compiled-assets.md`](../contracts/compiled-assets.md). Symbols of the app's own are taken from Apple's SVG template, and weights that it leaves out are drawn between the others.
  App icons get the Info.plist keys that Xcode writes, so an app can show its own icon. Icon Composer files are drawn flat,
  without glass edges and shadows, which needs `rsvg-convert`.
  The Swift names for assets, such as `Image(.logo)`, are generated when the frameworks include `DeveloperToolsSupport`.
- Storyboards and XIBs become JSON, described in [`contracts/compiled-nibs.md`](../contracts/compiled-nibs.md). XIBs in the format from before Xcode 5 are turned into today's first (`OldXib.swift`).
  UIKit loads them. All 148 iOS files in the seven open source apps used for testing compile. What they use that is
  not supported: bar appearances, title text attributes of navigation bars, and web view configurations.
- Core Data models become `.momd` folders with JSON in them, described in
  [`contracts/compiled-data-models.md`](../contracts/compiled-data-models.md). The Swift classes that Xcode would generate are
  generated and compiled too. They use `@objc` and `@NSManaged`, so they need a `CoreData` module and a Swift compiler with
  Objective-C interop. All 32 model versions in the test apps compile.
- Core ML models (`.mlmodel`, `.mlpackage`) go into the app as `<name>.mlmodelc`, and the Swift class that Xcode writes for them is
  generated, unless `COREML_CODEGEN_LANGUAGE` is `None`. Inputs and outputs that are pictures have the type `Any`, because there is no `CVPixelBuffer`.
- Intent definitions (`.intentdefinition`) become the Swift classes, handling protocols, enumerations and resolution results that Xcode
  writes for them, unless `INTENTS_CODEGEN_LANGUAGE` is `None` or `Objective-C`, or the target says "No Generated Classes".
- Metal shaders become one `default.metallib` for each target, made by the toolchain file's `metalCompiler`, which `./tapsim setup`
  sets to [`objc-frameworks/metal/metalc`](../objc-frameworks/metal). For packages it goes into the resource bundle.
- Strings that were typed into a catalog get Swift names, as in Xcode 26 (`STRING_CATALOG_GENERATE_SYMBOLS`): `String(localized: .itemsCount(3))`.
- String catalogs become `.strings` and `.stringsdict` files. The Foundation that comes with Swift 6.3.3 on Linux
  crashes when it looks up a plural from a `.stringsdict`, so the simulator's Foundation has to handle those. Until then, use `pluralStrings`.

## Not done yet

These are reported as warnings when a project uses them: generated Objective-C classes for Core Data
and binary-only frameworks.

A target's own build rules run for the files that match them, and what a script makes is compiled, copied or given to the next
rule. `xcrun metal` and `xcrun metallib` work in scripts, as Apple's guide for Core Image kernels uses them. Rules that choose
another compiler instead of a script are left out with a warning.

Script phases run only if they name their outputs and use nothing that is specific to macOS. `--scripts all` runs every
script and `--scripts none` runs none.

An app is built without its widgets, other extensions and watch app, because the simulator can't start those.
`--extensions` builds the extensions too, and `--target <name>` builds one by itself.
`simbuild run --target <name>` with an extension that brings widgets opens a page that shows them, with the app's home folder. See Widgets in
[frameworks/README.md](../frameworks/README.md#widgets).
With an extension for the share sheet, or an action with a screen of its own, it opens a small app that shares something with it. What follows
after `--` is shared: web addresses, files, or text. `tapsim run --target <name> --background -- https://example.com` does the same.

## Comparing with Xcode

`scripts/compare-settings.py` compares build settings with the ones that Xcode reports, which are in
`test-apps/reference-data/build-settings`. For the 14 test apps, the settings that both have differ only in folders, the machine's
architecture, the SDK path, spacing, the order of `SUPPORTED_PLATFORMS`, and code signing.

## Design notes

- `project.pbxproj` is read directly rather than through a typed library, because XcodeProj 9.9.0 drops fields that
  matter, such as an xcconfig file inside a synchronized folder.
- `project.xcproj`, the JSON form that Xcode writes since 27.2, is turned into the same objects as `project.pbxproj`, so
  everything after reading works the same for both. The test compares the two forms of one project.
- Apple's open source [swift-build](https://github.com/swiftlang/swift-build) was the reference for how settings combine
  and which compiler flags they produce. It is not used as the engine: its Apple platform support produces Mach-O through
  Apple's own tools.
- SwiftPM resolves package versions and reads manifests. The targets are laid out here, since SwiftPM would build them for
  Linux and drop everything conditional on iOS.
