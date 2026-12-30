// swift-tools-version:6.0
// Written by simbuild to resolve every package together.
import PackageDescription
let package = Package(name: "SimBuildDependencies", platforms: [.macOS(.v15), .iOS(.v18)], dependencies: [
    .package(url: "https://github.com/Quick/Quick.git", from: "7.0.0"),
    .package(url: "https://github.com/Quick/Nimble.git", from: "14.0.0")
])
