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
export RENDERING=… SYMBOLS=…                         # built rendering/ and symbols/, each with include/ and lib/
export FRAMEWORKS=… SWIFTUI=…                        # built frameworks/, and swiftui/ built against it (SIMFRAMEWORKS_DIR)
uikit-bridge/scripts/build.sh out                    # → out/lib, out/simrewrite, out/selectors.json, out/toolchain.json
(cd xcode-build && swift build)                      # simbuild, which builds the apps
uikit-bridge/scripts/run-app.sh out test-apps/03-contacts-uikit out/contacts iphone16
swiftui/scripts/compare.py out/contacts test-apps/03-contacts-uikit/reference/iphone16-ios18.0
```

Without `SWIFTUI` you get UIKit alone. `scripts/build-hosting.sh out` adds the part that joins the two later.

`uikit-bridge/scripts/test.sh out` checks values that pass between Swift, SwiftUI and UIKit.

`UIKIT_OPT=-Onone` builds the module faster. To build any Xcode project, give simbuild `--toolchain out/toolchain.json`.

## Status

These test apps build from their Xcode projects and unmodified sources, and play their `flow.json` to the end. Pixels that differ
visibly from Apple's iOS 18.0 screenshots:

| App | Differs |
| --- | --- |
| 01 hello | 0.4% |
| 02 canvas | under 0.1%, and 3.7% on the text page |
| 03 contacts | 0.5 to 1%, scrolled 3.7% |
| 04 settings | 1.2 to 2%, also with large accessibility text |
| 05 tasks | 0.2 to 0.6%. Saves its data and reads it back after a relaunch |
| 06 store | 0.3 to 1.1% |
| 07 mixed | 0.4%, with either one outside |
| 08 motion | 0.3% on still frames. The clips are not compared |
| 09 menus | 0.3 to 0.7%, submenu 1.5% |
| 10 calendar | 0.5 to 2% |
| 11 sheets | 0.1 to 0.6% |

Three open source games also build from their own Xcode projects and play with swipes: T2iles (jVirus/swiftui-2048) and SwiftUI-2048
(unixzii), both SwiftUI, and swift-2048 (austinzheng), which is UIKit with a storyboard and Swift 4 names. There are no pictures from
Apple to compare them with.

Objects are freed: 400 view controllers with tables, buttons and closures leave none behind. UIKit keeps the views that it last
showed until something else replaces them.

## How it works

1. **Names.** `scripts/generate.py` asks the toolchain's own SourceKit how it would import our Objective-C headers. It answers even
   though it can't compile such code here, so every method gets the name that Apple's SDK would give it. `scripts/make-apinotes.py`
   adds the names that Apple sets by hand, such as `UIView.ContentMode`.
2. **Calls.** For each declaration the generator writes a Swift one that looks up the Objective-C method and calls it through a C
   function pointer. `Values.swift` converts strings, arrays, dates and so on, because Swift's Foundation and GNUstep's are separate.
3. **Overrides.** An app's class gets an Objective-C class of its own, made at run time. It has the methods that the app
   implements and nothing else, so UIKit's `respondsToSelector:` checks give the right answer. An override that calls `super`
   reaches the framework's method.
4. **Memory.** A Swift object and its Objective-C half share one reference count, the Swift one. Weak references work on both sides. UIKit's own objects have the same arrangement: when Swift first holds a plain `UILabel`, `so_share` moves it to a hidden subclass that counts on its Swift object, so a `weak` outlet stays set for as long as the label is on screen.
5. **Rewriting.** `simrewrite` parses the sources with SwiftSyntax, removes `@objc` and `@IBOutlet`, turns `#selector(tap(_:))` into
   `Selector("tap:")`, and adds a table of each class's methods after the last line. Lines and columns don't move. A file that imports
   SwiftUI and uses UIKit names gets `import UIKit` there too, because Apple's SwiftUI brings UIKit along.
6. **Notifications.** What UIKit posts goes on to the `NotificationCenter` of Swift's Foundation, which is a separate one.

`Lists.swift` holds what Apple made generic or a struct for Swift: diffable data sources, section snapshots, cell registrations and accessories, on top of
generated classes with an underscore. `STRUCT_CLASSES` in `generate.py` lists the classes that become structs by themselves, such as
`UIButton.Configuration`. They copy their object before a change when someone else may see it too.

**SwiftUI.** `Sources/SwiftUIHosting` is a module named `_SwiftUI_UIKit`. The compiler brings it in by itself where a file imports both
SwiftUI and UIKit (`-enable-cross-import-overlays`, set in `out/toolchain.json`). `UIHostingController` runs a SwiftUI `ViewHost` in a UIView and
draws with SwiftUI's own drawing code. `UIViewRepresentable` leaves room in SwiftUI's picture and puts the real view there. 
A `UIGestureRecognizerRepresentable` sits on an invisible view, which UIKit finds when a finger comes down on the SwiftUI view (`Recognizers.swift`).
A SwiftUI app
that imports UIKit runs inside a UIKit app as a whole, as on iOS.

**Older apps.** `OldNames.swift` has the names from before Swift 4.2, which the compiler offers only to targets that build as Swift 4.
Storyboards find the app's classes by name, because all of them get their Objective-C class at launch.

`Conveniences.swift`, `Overlay.swift` and `Actions.swift` hold what Apple adds by hand for Swift, such as default arguments,
`NotificationCenter.addObserver(_:selector:name:object:)` and `perform(_:with:)`.

`out/generated/skipped.txt` lists declarations that the generator left out.

## Limits

These need the custom compiler:

- Apps and packages that mix Swift with Objective-C, including categories on Swift classes.
- Key-value observing of a property that isn't `dynamic`, or that a class of Linux Foundation has. Stored `dynamic` properties of the app's own classes can be watched, with `observe`, `addObserver` and `publisher(for:)`: simrewrite gives them a `didSet` (`frameworks/Sources/FoundationAdditions/PropertyWatching.swift`). A computed one tells when the app calls `willChangeValue` and `didChangeValue`; `keyPathsForValuesAffecting…` counts only for operations. Swift's `value(forKey:)` and `setValue(_:forKey:)` know stored `@objc` properties of the app's classes.
- Swapping methods while the app runs (`method_exchangeImplementations`). The functions exist but find no methods, and one line says so. The compiler that knows Objective-C can do it.
- Prebuilt binary frameworks: every module has to be built from source.

These could be added here:

- `@objc` methods of a generic class whose parent is a generic class of another module, or that stand in an extension inside `#if`. Other generic classes, and classes inside generic types, work. `@objc optional` members of an app's own protocols work with calls such as `delegate?.done?(self)`,
  but `if let done = delegate.done` always finds one, because the default counts.
- An override in an extension works for methods and properties, not for initializers. A class's own `@objc init()` is what `NSClassFromString`, storyboards and `UIApplicationMain` get, also when Swift sees nothing to override; its subclasses need their own. Extensions of UIKit's own classes can override too, for every object of that class. What an extension adds with `@objc` can be overridden in the app's classes.
- `async` versions of methods with a completion handler.
