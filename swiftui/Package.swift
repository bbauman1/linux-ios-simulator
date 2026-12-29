// swift-tools-version: 6.0
import Foundation
import PackageDescription

let settings: [SwiftSetting] = [.swiftLanguageMode(.v5)]

var targets: [Target] = [
    .target(name: "Combine", swiftSettings: settings),
    .target(name: "SwiftUI", dependencies: ["Combine"], swiftSettings: settings),
    // App code that imports only SwiftUI, so the same files also compile in Xcode.
    .target(name: "ExampleApps", dependencies: ["SwiftUI"], path: "Examples/ExampleApps", swiftSettings: settings),
    .testTarget(name: "SwiftUITests", dependencies: ["SwiftUI", "ExampleApps"], swiftSettings: settings),
]

// The core builds and is tested without a renderer. With SIMRENDER_DIR set to a folder that has
// the engine's include/ and lib/, there is also a host that draws. scripts/run-app.sh copies app
// sources into .apps, and each folder there becomes an executable using that host.
if let engine = ProcessInfo.processInfo.environment["SIMRENDER_DIR"] {
    targets += [
        .target(name: "SimRenderHost", dependencies: ["SwiftUI"], swiftSettings: settings + [.unsafeFlags(["-I", engine + "/include"])],
                linkerSettings: [.unsafeFlags(["-L", engine + "/lib", "-Xlinker", "-rpath", "-Xlinker", engine + "/lib"]), .linkedLibrary("simrender")]),
        .target(name: "HostAutostart", dependencies: ["SimRenderHost"]),
    ]
    let apps = Context.packageDirectory + "/.apps"
    for name in (try? FileManager.default.contentsOfDirectory(atPath: apps)) ?? [] {
        targets.append(.executableTarget(name: name, dependencies: ["SwiftUI", "SimRenderHost", "HostAutostart"], path: ".apps/" + name, swiftSettings: settings))
    }
}

let package = Package(
    name: "linux-swiftui",
    products: [
        .library(name: "SwiftUI", targets: ["SwiftUI"]),
        .library(name: "Combine", targets: ["Combine"]),
    ],
    targets: targets
)
