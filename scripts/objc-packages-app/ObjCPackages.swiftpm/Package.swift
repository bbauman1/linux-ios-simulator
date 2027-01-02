// swift-tools-version: 5.9
import AppleProductTypes
import PackageDescription

// Packages in Objective-C that many apps use, at versions that stay the same.
let package = Package(
    name: "ObjCPackages",
    platforms: [.iOS("17.0")],
    products: [
        .iOSApplication(name: "ObjCPackages", targets: ["App"], bundleIdentifier: "org.tapsim.objc-packages", displayVersion: "1.0", bundleVersion: "1",
                        supportedDeviceFamilies: [.pad, .phone], supportedInterfaceOrientations: [.portrait])
    ],
    dependencies: [.package(url: "https://github.com/SDWebImage/SDWebImage", exact: "5.21.0")],
    targets: [
        .executableTarget(name: "App", dependencies: [.product(name: "SDWebImage", package: "SDWebImage")], path: ".", exclude: ["Package.swift"])
    ]
)
