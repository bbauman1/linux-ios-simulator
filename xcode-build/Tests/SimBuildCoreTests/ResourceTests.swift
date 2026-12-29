import Foundation
import Testing
@testable import SimBuildCore

@Suite struct ResourceTests {
    @Test(arguments: [("logo", "logo"), ("Logo", "logo"), ("URLIcon", "urlIcon"), ("arrow-left_2", "arrowLeft2"),
                      ("2fa", "_2fa"), ("default", "`default`"), ("---", "")])
    func assetIdentifiers(asset: String, expected: String) {
        #expect(AssetSymbols.identifier(asset, upper: false) == expected)
    }

    @Test func assetNamesThatClashAreLeftOut() {
        let names = AssetSymbols.names(["AccentColor", "Accent", "Icons/star", "BrandColor"], dropping: "Color")
        #expect(names.map { $0.path.joined(separator: ".") } == ["brand", "Icons.star"])
    }

    /// The generated names have to compile against frameworks shaped like Apple's.
    @Test func generatedAssetNamesCompile() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("symbols-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged("""
        import Foundation
        public struct ColorResource { public init(name: String, bundle: Bundle) {} }
        public struct ImageResource { public init(name: String, bundle: Bundle) {} }
        """, to: folder + "/DeveloperToolsSupport.swift")
        try Files.writeIfChanged("""
        import DeveloperToolsSupport
        public class UIColor { public init(resource: ColorResource) {} }
        public class UIImage { public init(resource: ImageResource) {} }
        """, to: folder + "/UIKit.swift")
        try Files.writeIfChanged("""
        import DeveloperToolsSupport
        public protocol ShapeStyle {}
        public struct Color: ShapeStyle { public init(_ resource: ColorResource) {} }
        """, to: folder + "/SwiftUI.swift")
        var assets = CompiledAssets()
        let image = CompiledAssets.Image(preservesVector: false, renditions: [])
        assets.images = ["logo": image, "Icons/star": image, "Icons/Small/moon": image]
        assets.colors = ["AccentColor": [], "default": []]
        try Files.writeIfChanged(AssetSymbols.swiftSource(assets, extensions: true, isPackage: false), to: folder + "/Symbols.swift")
        try Files.writeIfChanged("""
        import DeveloperToolsSupport
        import SwiftUI
        import UIKit
        let resources: [ImageResource] = [.logo, .Icons.star, .Icons.Small.moon]
        let color: SwiftUI.Color = .accent
        let uiColor: UIColor = .default
        func style<S: ShapeStyle>(_ style: S) {}
        func use() { style(.accent) }
        """, to: folder + "/Use.swift")
        for module in ["DeveloperToolsSupport", "UIKit", "SwiftUI"] {
            let result = try runProcess(["swiftc", "-emit-module", "-parse-as-library", "-module-name", module, "-I", folder,
                                         "-o", "\(folder)/\(module).swiftmodule", "\(folder)/\(module).swift"])
            try #require(result.status == 0, "\(result.errors)")
        }
        let result = try runProcess(["swiftc", "-typecheck", "-I", folder, folder + "/Symbols.swift", folder + "/Use.swift"])
        #expect(result.status == 0, "\(result.errors)")
    }

    @Test func importsAreRecognised() {
        #expect(ImportReport.swiftImport("@testable import UIKit.UIApplication // x") == "UIKit")
        #expect(ImportReport.swiftImport("public import struct Foundation.URL") == "Foundation")
        #expect(ImportReport.swiftImport("let import = 1") == nil)
        #expect(ImportReport.clangImport("#import <UIKit/UIKit.h>") == "UIKit")
        #expect(ImportReport.clangImport("#include <sys/types.h>") == nil)
    }

    @Test func stringCatalogSubstitutions() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).xcstrings").path
        defer { try? FileManager.default.removeItem(atPath: path) }
        try Files.writeIfChanged("""
        {"sourceLanguage": "en", "strings": {"k": {"localizations": {"en": {
          "stringUnit": {"value": "%#@birds@ by %2$@"},
          "substitutions": {"birds": {"argNum": 1, "formatSpecifier": "lld", "variations": {"plural": {
            "one": {"stringUnit": {"value": "%arg bird"}}, "other": {"stringUnit": {"value": "%arg birds"}}}}}}}}}}}
        """, to: path)
        let files = try StringCatalog.compile(path)
        let (name, data) = try #require(files.first)
        #expect(files.count == 1 && name.hasPrefix("en.lproj/") && name.hasSuffix(".stringsdict"))
        let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: [String: Any]]
        #expect(plist?["k"]?["NSStringLocalizedFormatKey"] as? String == "%1$#@birds@ by %2$@")
        #expect((plist?["k"]?["birds"] as? [String: String])?["one"] == "%1$lld bird")

        let flat = try StringCatalog.compile(path, plurals: false)
        let strings = try PropertyListSerialization.propertyList(from: #require(flat[String(name.dropLast(4))]), format: nil) as? [String: String]
        #expect(flat[String(name.dropLast(11)) + "plurals"] == data)
        #expect(flat.count == 2 && strings == ["k": "%1$lld birds by %2$@"])
    }

    @Test func requiredModules() {
        func requires(_ text: String) -> Bool { ImportReport.requires("Darwin", text) }
        #expect(requires("import Foundation\nimport Darwin.C\n"))
        #expect(requires("#if os(iOS) || os(macOS)\nimport Darwin\n#else\nimport Glibc\n#endif"))
        #expect(requires("#if DEBUG\nlet a = 1\n#endif\nimport Darwin"))
        #expect(!requires("#if canImport(Darwin)\nimport Darwin\n#endif"))
        #expect(!requires("#if canImport(Glibc)\nimport Glibc\n#else\nimport Darwin\n#endif"))
        #expect(!requires("#if !os(iOS)\nimport Darwin\n#endif"))
        #expect(requires("#if !os(watchOS) && canImport(UIKit) // phones\nimport Darwin\n#endif"))
        #expect(!requires("#if !os(watchOS) && DEBUG\nimport Darwin\n#endif"))
        #expect(!requires("#if (os(iOS) && DEBUG) || TEST\nimport Darwin\n#endif"))
        #expect(!requires("// import Darwin\nlet Darwin = 1"))
    }
}
