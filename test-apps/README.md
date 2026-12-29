# Test apps

Small iOS apps in UIKit and SwiftUI pairs. Each pair shows the same content, so the two can be compared.
Every app folder holds the source, a real `.xcodeproj`, a `flow.json` interaction script, and `reference/` output from
Apple's iOS Simulator.

| Level | Apps | What they exercise |
| --- | --- | --- |
| 1 | `01-hello-uikit`, `01-hello-swiftui` | One screen: shape, text, button, state. Closures and frames only; no `@objc`, `#selector`, Auto Layout or SF Symbols |

## Reference output

`<app>/reference/<device>/<shot>-<light|dark>.png` is the screenshot. The `.json` beside it is the accessibility tree:
`role`, `label`, `identifier`, `value`, `frame` ([x, y, w, h] in points), `children`, plus `enabled: false` when disabled.
`device.json` records the device, iOS build, Xcode build and fixed settings.

Two devices, because iOS 26 and later draw system controls in a different style:

- `iphone17-ios27.2`: 402 x 874 points at 3x
- `iphone16-ios18.0`: 393 x 852 points at 3x

Comparing against Linux output:

- Ignore the status bar and the home indicator. The system draws them, not the app.
- Text uses Apple's system font, which cannot be shipped on Linux, so compare frames strictly and glyphs loosely.
- Roles are the names the AXe tool reports, such as `StaticText`, `Button` and `GenericElement`.

## flow.json

`scenarios` each start from a fresh install, with optional launch `args`. Steps run in order:
`tap` (accessibility identifier), `tapLabel`, `tapAt` [x, y], `type`, `swipe` [x0, y0, x1, y1], `wait` (seconds), `shot` (name).

## Building and capturing on a Mac

Needs Xcode 27.2, [XcodeGen](https://github.com/yonaskolb/XcodeGen) and [AXe](https://github.com/cameroncooke/AXe).

```sh
xcrun simctl create "SimRef iPhone 17 iOS 27.2" com.apple.CoreSimulator.SimDeviceType.iPhone-17 com.apple.CoreSimulator.SimRuntime.iOS-27-2
xcrun simctl create "SimRef iPhone 16 iOS 18.0" com.apple.CoreSimulator.SimDeviceType.iPhone-16 com.apple.CoreSimulator.SimRuntime.iOS-18-0
scripts/capture.py --app 01-hello
```

`project.yml` is the XcodeGen source for each `.xcodeproj`; `scripts/new_app.sh` writes it. Linux only needs the `.xcodeproj`.
