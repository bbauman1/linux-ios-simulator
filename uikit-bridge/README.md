# UIKit for Swift apps, with stock Swift

Runs Swift UIKit apps on Linux with the Swift 6.3.3 toolchain that swift.org ships. That compiler has no Objective-C interop on
Linux, so this folder supplies a Swift `UIKit` module that calls the Objective-C one in [`uikit/`](../uikit), and a tool that rewrites
`@objc`, `#selector` and the like in copies of an app's sources. The app's own files stay as they are.

It is the second route to Swift UIKit apps. The first is the custom compiler in [`compiler/`](../compiler).

## Build and test (Ubuntu 24.04)

```sh
sudo apt install clang lld cmake ninja-build python3 libicu-dev libxml2-dev    # and Swift 6.3.3
uikit/scripts/setup-runtime.sh                       # the GNUstep runtime, once
export SWIFT_USR=/opt/swift/usr GNUSTEP=/opt/openswift/gnustep
export RENDERING=… SYMBOLS=… FRAMEWORKS=…            # built rendering/ and symbols/ (include/ and lib/), built frameworks/
uikit-bridge/scripts/build.sh out                    # → out/lib, out/simrewrite, out/selectors.json, out/toolchain.json
uikit-bridge/scripts/run-app.sh out test-apps/03-contacts-uikit out/contacts iphone16
swiftui/scripts/compare.py out/contacts test-apps/03-contacts-uikit/reference/iphone16-ios18.0
```

`UIKIT_OPT=-Onone` builds the module faster. To build an Xcode project, give simbuild `--toolchain out/toolchain.json`.

## Status

These test apps build from unmodified sources and play their `flow.json` to the end. Pixels that differ visibly from Apple's
iOS 18.0 screenshots, light and dark:

| App | Differs |
| --- | --- |
| 01 hello | 0.4% |
| 02 canvas | under 0.1% on the shape, path, gradient and transform pages, 3.7% on text. The images page needs simbuild, which compiles the asset catalog |
| 03 contacts | 0.5 to 1%, scrolled 3.7% |
| 04 settings | 1.2 to 1.6%. Large accessibility text is not in `uikit/` yet |

## How it works

1. **Names.** `scripts/generate.py` asks the toolchain's own SourceKit how it would import our Objective-C headers. It answers even
   though it can't compile such code here, so every method gets the name that Apple's SDK would give it. `scripts/make-apinotes.py`
   adds the names that Apple sets by hand, such as `UIView.ContentMode`.
2. **Calls.** For each declaration the generator writes a Swift one that looks up the Objective-C method and calls it through a C
   function pointer. `Values.swift` converts strings, arrays, dates and so on, because Swift's Foundation and GNUstep's are separate.
3. **Overrides.** An app's class gets an Objective-C class of its own, made at run time. It has the methods that the app
   implements and nothing else, so UIKit's `respondsToSelector:` checks give the right answer. An override that calls `super`
   reaches the framework's method.
4. **Memory.** A Swift object and its Objective-C half share one reference count, the Swift one. Weak references work on both sides.
5. **Rewriting.** `simrewrite` parses the sources with SwiftSyntax, removes `@objc` and `@IBOutlet`, turns `#selector(tap(_:))` into
   `Selector("tap:")`, and adds a table of each class's methods after the last line. Lines and columns don't move.

`Conveniences.swift`, `Overlay.swift` and `Actions.swift` hold what Apple adds by hand for Swift, such as default arguments,
`NotificationCenter.addObserver(_:selector:name:object:)` and `perform(_:with:)`.

`out/generated/skipped.txt` lists declarations that the generator left out.

## Limits

These need the custom compiler:

- Apps and packages that mix Swift with Objective-C, including categories on Swift classes.
- `@NSManaged` and Core Data's generated classes.
- Key-value observing of a Swift property (`observe(\.name)`), and swizzling.
- Prebuilt binary frameworks: every module has to be built from source.

These could be added here:

- `@objc` methods of generic classes, and `@objc optional` requirements in an app's own protocols.
- Types that Apple turns into Swift structs: list and background configurations and cell registrations are still classes or missing.
- `async` versions of methods with a completion handler.
