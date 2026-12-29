// swift-tools-version:5.9
import PackageDescription

let package = Package(
    name: "Greeter",
    platforms: [.iOS(.v17)],
    products: [.library(name: "Greeter", targets: ["Greeter"])],
    targets: [
        .target(
            name: "Greeter",
            dependencies: ["CGreeter"],
            resources: [.process("Resources")],
            swiftSettings: [
                .define("ON_IOS", .when(platforms: [.iOS])),
                .define("ON_LINUX", .when(platforms: [.linux])),
            ]
        ),
        .target(name: "CGreeter"),
        .testTarget(name: "GreeterTests", dependencies: ["Greeter"]),
    ]
)
