import Foundation
import Testing
@testable import SimBuildCore

/// Apps made in Swift Playgrounds: a package whose manifest describes the app itself.
@Suite struct PlaygroundAppTests {
    private func load(_ product: String, tools: String = "5.6", files: [String: String] = [:]) throws -> (BuildGraph, String) {
        let folder = NSTemporaryDirectory() + "playground-\(UUID().uuidString)/Sketch Pad.swiftpm"
        let manifest = """
        // swift-tools-version: \(tools)
        import PackageDescription
        import AppleProductTypes

        let package = Package(name: "Sketch Pad", platforms: [.iOS("16.0")], products: [
            .iOSApplication(\(product))
        ], targets: [.executableTarget(name: "AppModule", path: ".", resources: [.process("Resources")])])
        """
        for (name, text) in files.merging(["Package.swift": manifest, "MyApp.swift": "import SwiftUI", "Resources/notes.txt": "one"], uniquingKeysWith: { a, _ in a }) {
            try Files.writeIfChanged(text, to: folder + "/" + name)
        }
        var options = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder.deletingLastPathComponent + "/out"))
        options.tool = Bundle.main.bundlePath + "/simbuild"
        return (try Workspace.load(folder, options: options), folder.deletingLastPathComponent)
    }

    @Test func manifestDescribesTheApp() throws {
        let (graph, folder) = try load("""
            name: "Sketch Pad", targets: ["AppModule"], bundleIdentifier: "com.example.sketch", teamIdentifier: "ABC", displayVersion: "1.2", bundleVersion: "7",
            appIcon: .placeholder(icon: .pencil), accentColor: .presetColor(.mint), supportedDeviceFamilies: [.pad, .phone],
            supportedInterfaceOrientations: [.portrait, .landscapeLeft, .portraitUpsideDown(.when(deviceFamilies: [.pad]))],
            capabilities: [.camera(purposeString: "Takes your \\"best\\" picture", .when(deviceFamilies: [.phone])), .outgoingNetworkConnections(),
                           .fileAccess(.userSelectedFiles, mode: .readWrite), .appTransportSecurity(configuration: .init(exceptionDomains: [.init(domainName: "example.com")]))],
            appCategory: .graphicsDesign
            """)
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let app = try #require(graph.startingApps.first), settings = app.settings
        #expect(graph.startingApps.count == 1 && app.name == "AppModule" && app.moduleName == "AppModule" && app.package == nil)
        #expect(settings.string("WRAPPER_NAME") == "Sketch Pad.app" && settings.string("PRODUCT_BUNDLE_IDENTIFIER") == "com.example.sketch")
        #expect(settings.string("MARKETING_VERSION") == "1.2" && settings.string("CURRENT_PROJECT_VERSION") == "7" && settings.string("IPHONEOS_DEPLOYMENT_TARGET") == "16.0")
        #expect(settings.string("INFOPLIST_KEY_NSCameraUsageDescription") == "Takes your \"best\" picture")
        #expect(settings.list("INFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone") == ["UIInterfaceOrientationPortrait", "UIInterfaceOrientationLandscapeLeft"])
        #expect(settings.list("INFOPLIST_KEY_UISupportedInterfaceOrientations_iPad").count == 3 && settings.string("TARGETED_DEVICE_FAMILY") == "2,1")
        #expect(app.sources.map(\.path.lastPathComponent) == ["MyApp.swift"])
        #expect(app.resources.map(\.path.lastPathComponent).sorted() == ["Playgrounds.xcassets", "notes.txt"])
    }

    @Test func olderFormWithNamedAssets() throws {
        let (graph, folder) = try load("""
            name: "Sketch: Pad", targets: ["AppModule"], iconAssetName: "Icon", accentColorAssetName: "Tint", supportedDeviceFamilies: [.phone],
            supportedInterfaceOrientations: [.portrait], additionalInfoPlistContentFilePath: "More.plist"
            """, tools: "5.5")
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let settings = try #require(graph.startingApps.first).settings
        #expect(settings.string("ASSETCATALOG_COMPILER_APPICON_NAME") == "Icon" && settings.string("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME") == "Tint")
        #expect(settings.string("INFOPLIST_FILE") == "More.plist" && settings.string("PRODUCT_NAME") == "Sketch- Pad")
        #expect(settings.string("PRODUCT_BUNDLE_IDENTIFIER") == "swift-playgrounds.Sketch--Pad")
    }

    @Test func onlyThatModuleIsReplaced() throws {
        #expect(PlaygroundApp.withDeclarations("import PackageDescription\n// import AppleProductTypes") == nil)
        let demo = try #require(PlaygroundApp.withDeclarations("#if canImport(AppleProductTypes) // why\nimport AppleProductTypes\n#endif\n#if !canImport( AppleProductTypes )"))
        #expect(demo.hasPrefix("#if true // why\n\n#endif\n#if !true\n"))
        #expect(PlaygroundApp(productName: "Tool") == nil)
    }
}
