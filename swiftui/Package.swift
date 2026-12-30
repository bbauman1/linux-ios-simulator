// swift-tools-version: 6.0
import Foundation
import PackageDescription

// The shared Core Graphics types, as frameworks/scripts/build.sh makes them. Without SIMFRAMEWORKS_DIR the
// core builds without them.
let frameworks = Context.environment["SIMFRAMEWORKS_DIR"]
let settings: [SwiftSetting] = [.swiftLanguageMode(.v5)] + (frameworks.map { [.unsafeFlags(["-I", $0])] } ?? [])
let links: [LinkerSetting] = frameworks.map { [.unsafeFlags(["-L", $0, "-Xlinker", "-rpath", "-Xlinker", $0])] } ?? []

var targets: [Target] = [
    .target(name: "Combine", exclude: ["LICENSE-OpenCombine"], swiftSettings: settings),
    .target(name: "DeveloperToolsSupport", swiftSettings: settings),
    .target(name: "SwiftUI", dependencies: ["Combine", "DeveloperToolsSupport"], swiftSettings: settings, linkerSettings: links),
    // App code that imports only SwiftUI, so the same files also compile in Xcode.
    .target(name: "ExampleApps", dependencies: ["SwiftUI"], path: "Examples/ExampleApps", swiftSettings: settings),
    .testTarget(name: "SwiftUITests", dependencies: ["SwiftUI", "ExampleApps"], swiftSettings: settings),
]

// The core builds and is tested without a renderer. With SIMRENDER_DIR and SIMSYMBOLS_DIR set to
// folders that have the engine's and the icon library's include/ and lib/, there is also a host that draws. scripts/run-app.sh copies app
// sources into .apps, and each folder there becomes an executable using that host.
if let engine = Context.environment["SIMRENDER_DIR"], let symbols = Context.environment["SIMSYMBOLS_DIR"] {
    let libraries = [engine, symbols].flatMap { ["-L", $0 + "/lib", "-Xlinker", "-rpath", "-Xlinker", $0 + "/lib"] }
    targets += [
        // A link to viewer/link: the connection to the viewer.
        .target(name: "SimLink", publicHeadersPath: "."),
        .systemLibrary(name: "SimStatusBar"),
        .target(name: "SimRenderHost", dependencies: ["SwiftUI", "SimLink", "SimStatusBar"], swiftSettings: settings + [.unsafeFlags(["-I", engine + "/include", "-I", symbols + "/include"])],
                linkerSettings: [.unsafeFlags(libraries), .linkedLibrary("simrender"), .linkedLibrary("simsymbols")]),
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
        .library(name: "DeveloperToolsSupport", targets: ["DeveloperToolsSupport"]),
    ],
    targets: targets
)
