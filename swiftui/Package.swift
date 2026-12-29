// swift-tools-version: 6.0
import PackageDescription

let settings: [SwiftSetting] = [.swiftLanguageMode(.v5)]

let package = Package(
    name: "linux-swiftui",
    products: [
        .library(name: "SwiftUI", targets: ["SwiftUI"]),
        .library(name: "Combine", targets: ["Combine"]),
    ],
    targets: [
        .target(name: "Combine", swiftSettings: settings),
        .target(name: "SwiftUI", dependencies: ["Combine"], swiftSettings: settings),
        // App code that imports only SwiftUI, so the same files also compile in Xcode.
        .target(name: "ExampleApps", dependencies: ["SwiftUI"], path: "Examples/ExampleApps", swiftSettings: settings),
        .testTarget(name: "SwiftUITests", dependencies: ["SwiftUI", "ExampleApps"], swiftSettings: settings),
    ]
)
