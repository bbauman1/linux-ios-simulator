# linux-ios-simulator

Runs iOS apps on Linux, from source, without a Mac. An app is built from its own Xcode project into a native Linux program,
against clean-room versions of Apple's frameworks. You use it in the browser, and coding agents use it through MCP, HTTP or the
command line.

It is early. [STATUS.md](STATUS.md) lists what works.

## Start

On Ubuntu 24.04 (x86_64) with Node.js 22.18 or later:

```sh
./sim setup                                # once, about 10 minutes on 4 cores
./sim run test-apps/03-contacts-swiftui    # prints a link to open in the browser
```

Then, in another terminal, or from a coding agent:

```sh
./sim tree                                 # what is on the screen
./sim tap label="Bea Barnes"
./sim screenshot out=screen.png
./sim help                                 # everything else
```

If the simulator is on another machine, forward its port: `./sim run <app> --port 8765` there, and
`ssh -L 8765:127.0.0.1:8765 <machine>` on yours. Then open the printed link.

`./sim setup` installs Ubuntu packages, using `sudo` if needed, and builds everything else into `.sim/`. It needs about 9 GB of
disk space, and access to Docker Hub (for Swift), GitHub and npm. Run it again after pulling; it rebuilds only what changed.

## Test

`./sim test` builds every test app, plays its script with real touches, and compares the screens with Apple's simulator.

## Folders

| Folder | Contents |
| --- | --- |
| [`xcode-build/`](xcode-build) | `simbuild`: reads Xcode projects and packages and builds them |
| [`rendering/`](rendering) | Drawing, text, layers and animation, on Skia |
| [`swiftui/`](swiftui) | SwiftUI |
| [`uikit/`](uikit) | UIKit, in Objective-C |
| [`compiler/`](compiler) | Swift with Objective-C interoperability for Linux |
| [`frameworks/`](frameworks) | Apple's modules that are not about the screen |
| [`symbols/`](symbols) | Open icons that stand in for SF Symbols |
| [`viewer/`](viewer) | The browser viewer and the agent API |
| [`test-apps/`](test-apps) | Our own test apps, with reference output from Apple's simulator |
| [`contracts/`](contracts), [`docs/`](docs) | Shared formats, and the plan |
