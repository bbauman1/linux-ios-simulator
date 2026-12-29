// swift-tools-version:6.0
import PackageDescription

let package = Package(
    name: "xcode-build",
    products: [
        .executable(name: "simbuild", targets: ["simbuild"]),
        .library(name: "SimBuildCore", targets: ["SimBuildCore"]),
    ],
    dependencies: [
        .package(url: "https://github.com/apple/swift-argument-parser.git", from: "1.5.0"),
    ],
    targets: [
        .target(name: "SimBuildCore"),
        .executableTarget(
            name: "simbuild",
            dependencies: [
                "SimBuildCore",
                .product(name: "ArgumentParser", package: "swift-argument-parser"),
            ]
        ),
        .testTarget(
            name: "SimBuildCoreTests",
            dependencies: ["SimBuildCore"],
            exclude: ["Fixtures"]
        ),
    ],
    swiftLanguageModes: [.v5]
)
