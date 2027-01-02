// swift-tools-version: 5.9
import AppleProductTypes
import PackageDescription

// Packages that many apps use, at versions that stay the same. What tapsim adds to Foundation and Swift must not get in their way.
let package = Package(
    name: "Packages",
    platforms: [.iOS("17.0")],
    products: [
        .iOSApplication(name: "Packages", targets: ["App"], bundleIdentifier: "org.tapsim.packages", displayVersion: "1.0", bundleVersion: "1",
                        supportedDeviceFamilies: [.pad, .phone], supportedInterfaceOrientations: [.portrait])
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-http-types", exact: "1.8.0"),
        .package(url: "https://github.com/apple/swift-collections", exact: "1.1.4"),
        .package(url: "https://github.com/apple/swift-algorithms", exact: "1.2.0"),
        .package(url: "https://github.com/apple/swift-async-algorithms", exact: "1.0.3"),
        .package(url: "https://github.com/apple/swift-log", exact: "1.6.1"),
    ],
    targets: [
        .executableTarget(name: "App", dependencies: [
            .product(name: "HTTPTypes", package: "swift-http-types"),
            .product(name: "HTTPTypesFoundation", package: "swift-http-types"),
            .product(name: "OrderedCollections", package: "swift-collections"),
            .product(name: "DequeModule", package: "swift-collections"),
            .product(name: "Algorithms", package: "swift-algorithms"),
            .product(name: "AsyncAlgorithms", package: "swift-async-algorithms"),
            .product(name: "Logging", package: "swift-log"),
        ], path: ".", exclude: ["Package.swift"])
    ]
)
