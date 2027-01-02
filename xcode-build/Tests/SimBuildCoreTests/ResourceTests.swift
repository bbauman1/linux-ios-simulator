import Foundation
import Testing
@testable import SimBuildCore

@Suite struct ResourceTests {
    /// Asset, its name in Swift, and the name of a folder that is called so: from Xcode's own tool
    static let names = [
        ("HWS", "HWS", "HWS"), ("LOGO", "LOGO", "LOGO"), ("X", "X", "X"), ("x", "x", "X"), ("IMG_7587", "IMG_7587", "IMG_7587"),
        ("IMG-7587", "IMG_7587", "IMG_7587"), ("IMG 7587", "IMG_7587", "IMG_7587"), ("IMG_7587_2", "IMG_7587_2", "IMG_7587_2"), ("IMG7587", "IMG_7587", "IMG_7587"), ("A1", "A_1", "A_1"),
        ("a1", "a1", "A1"), ("ICON_HOME", "ICON_HOME", "ICON_HOME"), ("ICON-HOME", "ICON_HOME", "ICON_HOME"), ("ICON HOME", "ICON_HOME", "ICON_HOME"), ("_ICON", "ICON", "ICON"),
        ("__icon", "icon", "Icon"), ("_Icon", "icon", "Icon"), ("HOMEIcon", "homeIcon", "HOMEIcon"), ("HOME_icon", "homeIcon", "HOMEIcon"), ("HOME_Icon", "homeIcon", "HOMEIcon"),
        ("HOME-icon", "homeIcon", "HOMEIcon"), ("iconHOME", "iconHOME", "IconHOME"), ("icon_HOME", "iconHOME", "IconHOME"), ("icon-HOME", "iconHOME", "IconHOME"), ("URLIcon", "urlIcon", "URLIcon"),
        ("URL_2x", "url2X", "URL2X"), ("URL2Icon", "url2Icon", "URL2Icon"), ("Url2icon", "url2Icon", "Url2Icon"), ("2FA", "_2_FA", "_2_FA"), ("2fa", "_2Fa", "_2Fa"),
        ("3D", "_3_D", "_3_D"), ("3d_ICON", "_3DICON", "_3DICON"), ("iOSLogo", "iOSLogo", "IOSLogo"), ("iOS_LOGO", "iOSLOGO", "IOSLOGO"), ("snake_case_name", "snakeCaseName", "SnakeCaseName"),
        ("Snake_Case_Name", "snakeCaseName", "SnakeCaseName"), ("kebab-case-name", "kebabCaseName", "KebabCaseName"), ("with space", "withSpace", "WithSpace"), ("With Space", "withSpace", "WithSpace"), ("dot.name", "dotName", "DotName"),
        ("DOT.NAME", "DOT_NAME", "DOT_NAME"), ("ios14.2", "ios142", "Ios142"), ("Color", "color", "Color"), ("color", "color", "Color"), ("LogoColor", "logo", "Logo"),
        ("LOGOCOLOR", "LOGOCOLOR", "LOGOCOLOR"), ("LOGO_COLOR", "LOGO", "LOGO"), ("ACCENT_Color", "ACCENT", "ACCENT"), ("Image", "image", "Image"), ("LogoImage", "logo", "Logo"),
        ("logo_image", "logo", "Logo"), ("LOGO_IMAGE", "LOGO", "LOGO"), ("default", "`default`", "Default"), ("DEFAULT", "DEFAULT", "DEFAULT"), ("Default", "`default`", "Default"),
        ("self", "`self`", "`Self`"), ("Self", "`self`", "`Self`"), ("Type", "type", "`Type`"), ("init", "`init`", "Init"), ("INIT", "INIT", "INIT"),
        ("café", "café", "Café"), ("CAFÉ", "CAFÉ", "CAFÉ"), ("图", "图", "图"), ("a+b", "aB", "AB"), ("A+B", "A_B", "A_B"),
        ("(1)", "_1", "_1"), ("IMG(1)", "IMG_1", "IMG_1"), ("IMG_1 (1)", "IMG_1_1", "IMG_1_1"), ("img_1 (1)", "img11", "Img11"), ("a__b", "aB", "AB"),
        ("A__B", "A_B", "A_B"), ("a-_b", "aB", "AB"), ("trailing_", "trailing", "Trailing"), ("TRAILING_", "TRAILING", "TRAILING"), ("1234", "_1234", "_1234"),
        ("12_34", "_12_34", "_12_34"), ("12-34", "_12_34", "_12_34"), ("Mixed_CASE_Name", "mixedCASEName", "MixedCASEName"), ("mixed_CASE_2X", "mixedCASE2X", "MixedCASE2X"), ("I", "I", "I"),
        ("ID", "ID", "ID"), ("IDCard", "idCard", "IDCard"), ("idCard", "idCard", "IdCard"), ("ID_card", "idCard", "IDCard"), ("eBay", "eBay", "EBay"),
        ("E", "E", "E"), ("E1", "E_1", "E_1"), ("E_1", "E_1", "E_1"), ("EAsset", "eAsset", "EAsset")
    ]
    @Test func assetIdentifiers() {
        for (asset, name, folder) in Self.names {
            #expect(AssetSymbols.identifier(asset, upper: false) == name, "\(asset)")
            #expect(AssetSymbols.identifier(asset, upper: true) == folder, "\(asset) as a folder")
        }
        #expect(AssetSymbols.identifier("---", upper: false) == "")
    }

    @Test func copiedHeadersWorkInPlainC() throws {
        let folder = FileManager.default.temporaryDirectory.path + "/headers-\(UUID().uuidString)"
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(atPath: folder) }
        try "// Zip\n@import Foundation;\nextern int zip;\n".write(toFile: folder + "/Zip.h", atomically: true, encoding: .utf8)
        try "extern int plain;\n".write(toFile: folder + "/Plain.h", atomically: true, encoding: .utf8)
        for name in ["Zip", "Plain"] { try ToolSteps.copy("\(folder)/\(name).h", to: "\(folder)/out/\(name).h", stamp: "\(folder)/\(name).stamp") }
        #expect(try String(contentsOfFile: folder + "/out/Zip.h", encoding: .utf8) == "// Zip\n#ifdef __OBJC__\n@import Foundation;\n#endif\nextern int zip;\n")
        #expect(try String(contentsOfFile: folder + "/out/Plain.h", encoding: .utf8) == "extern int plain;\n")
    }

    @Test func theFirstOfClashingAssetsKeepsItsName() {
        let names = AssetSymbols.names(["AccentColor", "Accent", "Icons/star", "BrandColor"])
        #expect(names.map { $0.path.joined(separator: ".") + " " + $0.asset } == ["accent Accent", "brand BrandColor", "Icons.star Icons/star"])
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
        import Foundation
        public class UITraitCollection {}
        public class UIColor { public init() {}; public init?(named: String, in: Bundle?, compatibleWith: UITraitCollection?) {} }
        public class UIImage { public init() {}; public init?(named: String, in: Bundle?, compatibleWith: UITraitCollection?) {} }
        """, to: folder + "/UIKit.swift")
        try Files.writeIfChanged("""
        import DeveloperToolsSupport
        public protocol ShapeStyle {}
        public struct Color: ShapeStyle { public init(_ resource: ColorResource) {} }
        """, to: folder + "/SwiftUI.swift")
        var assets = CompiledAssets()
        let image = CompiledAssets.Image(preservesVector: false, renditions: [])
        assets.images = ["logo": image, "Icons/star": image, "Icons/Small/moon": image]
        assets.colors = ["AccentColor": [], "default": [], "Skin/Dark/text": []]
        try Files.writeIfChanged(AssetSymbols.swiftSource(assets, extensions: true, isPackage: false), to: folder + "/Symbols.swift")
        try Files.writeIfChanged("""
        import DeveloperToolsSupport
        import SwiftUI
        import UIKit
        let resources: [ImageResource] = [.logo, .Icons.star, .Icons.Small.moon]
        let color: SwiftUI.Color = .accent, text: SwiftUI.Color = .Skin.Dark.text, image: UIImage = .Icons.star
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

    /// SVG and PDF images become PNG files at three pixels per point.
    @Test func vectorImagesAreDrawn() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("vector-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        for (name, file, vector) in [("dot", "dot.svg", true), ("broken", "broken.svg", false)] {
            try Files.writeIfChanged("""
            {"images": [{"idiom": "universal", "filename": "\(file)"}], "properties": {"preserves-vector-representation": \(vector)}}
            """, to: "\(folder)/A.xcassets/\(name).imageset/Contents.json")
        }
        try Files.writeIfChanged(#"<svg xmlns="http://www.w3.org/2000/svg" width="10" height="20"><rect width="10" height="20"/></svg>"#,
                                 to: folder + "/A.xcassets/dot.imageset/dot.svg")
        try Files.writeIfChanged("not a picture", to: folder + "/A.xcassets/broken.imageset/broken.svg")
        let spec = AssetSpec(catalogs: [folder + "/A.xcassets"])
        try Files.writeIfChanged(jsonText(spec), to: folder + "/spec.json")
        for _ in 1...2 {
            try ToolSteps.assets(spec: folder + "/spec.json", output: folder + "/out")
            let index = try #require(FileManager.default.contents(atPath: folder + "/out/index.json"))
            let images = try JSONDecoder().decode(CompiledAssets.self, from: index).images
            let dot = try #require(images["dot"]?.renditions.first)
            #expect(dot.scale == 3 && dot.file.hasSuffix(".svg.png") && dot.vector?.hasSuffix("dot.svg") == true)
            let png = try #require(FileManager.default.contents(atPath: folder + "/out/" + dot.file))
            #expect([png[19], png[23]] == [30, 60])  // width and height
            // What can't be drawn stays as it was.
            #expect(images["broken"]?.renditions.first?.file.hasSuffix("broken.svg") == true)
            #expect(try FileManager.default.contentsOfDirectory(atPath: folder + "/out/files").count == 3)
        }
    }

    @Test func spriteAtlasesKnowTheirImages() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("atlases-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let birds = folder + "/A.xcassets/All/Bird Right.spriteatlas", gems = folder + "/A.xcassets/Gems.spriteatlas"
        try Files.writeIfChanged(#"{"properties": {"provides-namespace": true}}"#, to: gems + "/Contents.json")
        for image in [birds + "/r_1", birds + "/r_2", gems + "/red", folder + "/A.xcassets/alone"] {
            try Files.writeIfChanged(#"{"images": [{"idiom": "universal", "filename": "a.png", "scale": "2x"}]}"#, to: image + ".imageset/Contents.json")
            try Files.writeIfChanged("x", to: image + ".imageset/a.png")
        }
        let assets = AssetCatalogCompiler.compile(spec: AssetSpec(catalogs: [folder + "/A.xcassets"])).assets
        #expect(assets.atlases == ["Bird Right": ["r_1", "r_2"], "Gems": ["Gems/red"]] && assets.images.keys.sorted() == ["Gems/red", "alone", "r_1", "r_2"])
    }

    /// Xcode writes an accent as a character of its own, git puts the two together. Both name one file on a Mac.
    @Test func catalogsFindNamesWithAccents() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("accents-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let set = folder + "/A.xcassets/tea.imageset"
        try Files.writeIfChanged("{\"images\": [{\"idiom\": \"universal\", \"filename\": \"the\u{301} 1.png\"}]}", to: set + "/Contents.json")
        try Files.writeIfChanged("x", to: set + "/th\u{E9} 1.png")
        let compiler = AssetCatalogCompiler.compile(spec: AssetSpec(catalogs: [folder + "/A.xcassets"]))
        let file = try #require(compiler.assets.images["tea"]?.renditions.first?.file)
        #expect(compiler.warnings.isEmpty && compiler.files[file].map { FileManager.default.contents(atPath: $0) } == Data("x".utf8))
    }

    @Test func textureSetsKeepTheirLevelsAndSides() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("textures-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        let brush = folder + "/A.xcassets/pens/brush.textureset", sky = folder + "/A.xcassets/sky.cubetextureset"
        try Files.writeIfChanged(#"{"properties": {"interpretation": "data", "origin": "bottom-left"}, "textures": [{"idiom": "universal", "filename": "U.mipmapset", "pixel-format": "r-8-unorm"}, {"idiom": "ipad"}]}"#, to: brush + "/Contents.json")
        try Files.writeIfChanged(#"{"properties": {"level-mode": "fixed"}, "levels": [{"filename": "b.png", "mipmap-level": "mipmap-level-2"}, {"filename": "a 1.png", "mipmap-level": "base"}]}"#, to: brush + "/U.mipmapset/Contents.json")
        for name in ["a 1.png", "b.png"] { try Files.writeIfChanged(name, to: brush + "/U.mipmapset/" + name) }
        try Files.writeIfChanged(#"{"textures": [{"cube-face": "x+", "filename": "R.mipmapset"}, {"cube-face": "x-", "filename": "none.mipmapset"}]}"#, to: sky + "/Contents.json")
        try Files.writeIfChanged(#"{"levels": [{"filename": "r.png", "mipmap-level": "base"}]}"#, to: sky + "/R.mipmapset/Contents.json")
        try Files.writeIfChanged("r", to: sky + "/R.mipmapset/r.png")
        let compiler = AssetCatalogCompiler.compile(spec: AssetSpec(catalogs: [folder + "/A.xcassets"]))
        let pen = try #require(compiler.assets.textures["brush"])
        #expect(pen.count == 1 && pen[0].levels.map(\.level) == [0, 2] && pen[0].levels.allSatisfy { compiler.files[$0.file] != nil })
        #expect(pen[0].mipmaps == "fixed" && pen[0].format == "r-8-unorm" && pen[0].interpretation == "data" && pen[0].origin == "bottom-left")
        #expect(compiler.assets.textures["sky"]?.map(\.face) == ["x+"] && compiler.warnings.isEmpty)
    }

    /// An app finds its own icon through Info.plist, also when it was made in Icon Composer.
    @Test func appIconsAreListedAndDrawn() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("icon-\(UUID().uuidString)").path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try Files.writeIfChanged(#"{"images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024", "filename": "a.png"}]}"#,
                                 to: folder + "/A.xcassets/Blue.appiconset/Contents.json")
        try Files.writeIfChanged("", to: folder + "/A.xcassets/Blue.appiconset/a.png")
        try Files.writeIfChanged(#"{"images": [{"idiom": "universal", "platform": "ios", "size": "1024x1024"}]}"#,
                                 to: folder + "/A.xcassets/Empty.appiconset/Contents.json")
        try Files.writeIfChanged(#"{"fill": {"solid": "srgb:1.0,0.0,0.0,1.0"}, "groups": [{"layers": [{"image-name": "dot.svg"}]}]}"#,
                                 to: folder + "/App.icon/icon.json")
        try Files.writeIfChanged(#"<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 10 20"><rect width="10" height="20"/></svg>"#,
                                 to: folder + "/App.icon/Assets/dot.svg")
        let catalogs = [folder + "/A.xcassets", folder + "/App.icon"]
        func icons(_ main: String, _ others: [String]?) throws -> [String: Any] {
            try #require(InfoPlistSpec.iconKeys(in: catalogs, main: main, others: others)["CFBundleIcons"]?.plist as? [String: Any])
        }
        let entry = try #require(icons("App", [])["CFBundlePrimaryIcon"] as? [String: Any])
        #expect(entry["CFBundleIconFiles"] as? [String] == ["App60x60"] && entry["CFBundleIconName"] as? String == "App")
        #expect(try (icons("App", nil)["CFBundleAlternateIcons"] as? [String: Any])?.keys.sorted() == ["Blue"])
        #expect(InfoPlistSpec.iconKeys(in: catalogs, main: "Empty", others: []).isEmpty)

        try Files.writeIfChanged(jsonText(AssetSpec(catalogs: catalogs)), to: folder + "/spec.json")
        try ToolSteps.assets(spec: folder + "/spec.json", output: folder + "/out")
        let index = try #require(FileManager.default.contents(atPath: folder + "/out/index.json"))
        let icon = try #require(JSONDecoder().decode(CompiledAssets.self, from: index).appIcons["App"]?.renditions.first)
        let png = try #require(FileManager.default.contents(atPath: folder + "/out/" + icon.file))
        #expect(png[16...23].elementsEqual([0, 0, 4, 0, 0, 0, 4, 0]))  // width and height
    }

    @Test func entitlementsComeWithTheirSettings() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appendingPathComponent("Notes/Notes.entitlements"), project = folder.appendingPathComponent("Notes.xcodeproj/project.xcproj")
        for file in [file, project] { try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true) }
        try PropertyListSerialization.data(fromPropertyList: ["com.apple.developer.icloud-container-identifiers": ["iCloud.$(PRODUCT_BUNDLE_IDENTIFIER)"]], format: .xml, options: 0).write(to: file)
        func write(_ setting: String) throws -> InfoPlistSpec? {
            try Data(#"""
            { "configurations": ["Debug"], "targets": [{ "name": "Notes", "product-type": "application", "build-phases": ["compile-sources"],
              "build-settings": { "PRODUCT_NAME": "Notes", "PRODUCT_BUNDLE_IDENTIFIER": "com.example.notes", "CODE_SIGN_ENTITLEMENTS": "\#(setting)" } }] }
            """#.utf8).write(to: project)
            let options = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder.appendingPathComponent("out").path))
            return InfoPlistSpec(entitlementsOf: try Workspace.load(folder.path, options: options).target(named: "Notes"))
        }
        let output = folder.appendingPathComponent("out.xcent")
        try #require(try write("Notes/Notes.entitlements")).write(to: output.path)
        #expect(NSDictionary(contentsOf: output) as? [String: [String]] == ["com.apple.developer.icloud-container-identifiers": ["iCloud.com.example.notes"]])
        #expect(try write("") == nil && write("Notes/Missing.entitlements") == nil)
    }

    /// Developers sometimes keep Info.plist out of Git.
    @Test func aMissingInfoPlistIsMade() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }
        let project = folder.appendingPathComponent("Notes.xcodeproj/project.xcproj")
        try FileManager.default.createDirectory(at: project.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data(#"""
        { "configurations": ["Debug"], "targets": [{ "name": "Notes", "product-type": "application", "build-phases": ["compile-sources"],
          "build-settings": { "PRODUCT_NAME": "Notes", "PRODUCT_BUNDLE_IDENTIFIER": "com.example.notes", "INFOPLIST_FILE": "Notes/Info.plist" } }] }
        """#.utf8).write(to: project)
        let options = LoadOptions(context: SettingsContext(configuration: "Debug"), locations: BuildLocations(root: folder.appendingPathComponent("out").path))
        let spec = InfoPlistSpec(target: try Workspace.load(folder.path, options: options).target(named: "Notes")), output = folder.appendingPathComponent("Info.plist")
        #expect(spec.source == nil && spec.missing?.hasSuffix("Notes/Info.plist") == true)
        try spec.write(to: output.path)
        #expect(NSDictionary(contentsOf: output)?["CFBundleIdentifier"] as? String == "com.example.notes")
    }

    @Test func importsAreRecognised() {
        #expect(ImportReport.swiftImport("@testable import UIKit.UIApplication // x") == "UIKit")
        #expect(ImportReport.swiftImport("public import struct Foundation.URL") == "Foundation")
        #expect(ImportReport.swiftImport("let import = 1") == nil)
        #expect(ImportReport.clangImport("#import <UIKit/UIKit.h>") == "UIKit")
        #expect(ImportReport.clangImport("#include <sys/types.h>") == nil)
    }

    @Test func anEmptyStringCatalogStillMakesItsBundle() throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path
        defer { try? FileManager.default.removeItem(atPath: folder) }
        try FileManager.default.createDirectory(atPath: folder, withIntermediateDirectories: true)
        try #"{ "sourceLanguage" : "en", "strings" : {}, "version" : "1.0" }"#.write(toFile: folder + "/Localizable.xcstrings", atomically: true, encoding: .utf8)
        try ToolSteps.strings(folder + "/Localizable.xcstrings", output: folder + "/Kit_Kit.bundle", stamp: folder + "/stamp")
        #expect(FileManager.default.fileExists(atPath: folder + "/Kit_Kit.bundle"))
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

    @Test func namesForStrings() throws {
        for (key, name) in ["Alert.PhotoAccess": "alertPhotoAccess", "TITLE": "title", "greeting_hello": "greetingHello", "Batch.NItemsSelected %lld": "batchNitemsSelected",
                            "ISOSpeedRatings": "isospeedRatings", "FocalLenIn35mmFilm": "focalLenIn35MmFilm", "Program.Shutter speed priority AE": "programShutterSpeedPriorityAe",
                            "Error.iCloud": "errorICloud", "Flash.Auto, Red-eye reduction": "flashAutoRedEyeReduction", "%lld": "", "2 of 3": "_2Of3", "You've copied %lld times": "youveCopiedTimes"] {
            #expect(StringSymbols.symbol(key) == name)
        }
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let file = folder.appending(path: "Discover.xcstrings")
        try Data(#"""
        {"sourceLanguage": "en", "version": "1.1", "strings": {
          "SUBTITLE": {"extractionState": "manual", "localizations": {"en": {"stringUnit": {"state": "translated", "value": "%2$(friends)lld of 100%% by %1$(name)@"}}}},
          "default": {"extractionState": "manual"}, "from code": {}, "same key": {"extractionState": "manual"}, "same.key": {"extractionState": "manual"},
          "birds": {"extractionState": "manual", "localizations": {"en": {"variations": {"plural": {"one": {"stringUnit": {"value": "a bird"}}, "other": {"stringUnit": {"value": "%lld birds"}}}}}}}
        }}
        """#.utf8).write(to: file)
        let source = try StringSymbols.swiftSource([file.path], isPackage: false)
        #expect(source.contains("enum Discover {"))
        #expect(source.contains(#"static func subtitle(name arg1: String, friends arg2: Int) -> LocalizedStringResource { LocalizedStringResource("SUBTITLE", defaultValue: "\(arg1) \(arg2)", table: "Discover""#))
        #expect(source.contains(#"static var `default`: LocalizedStringResource { LocalizedStringResource("default", defaultValue: "default""#))
        #expect(source.contains("static func birds(_ arg1: Int)") && !source.contains("sameKey") && !source.contains("fromCode"))
        let texts = try StringCatalog.compile(file.path)["en.lproj/Discover.strings"].map { try PropertyListSerialization.propertyList(from: $0, format: nil) as? [String: String] }
        #expect(texts??["SUBTITLE"] == "%2$lld of 100%% by %1$@")
        // Keys of Info.plist aren't texts
        let info = folder.appending(path: "InfoPlist.xcstrings")
        try Data(#"{"sourceLanguage": "en", "strings": {"CFBundleName": {"localizations": {"fr": {"stringUnit": {"value": "Trajet"}}}}}}"#.utf8).write(to: info)
        #expect(try StringCatalog.compile(info.path).keys.sorted() == ["fr.lproj/InfoPlist.strings"])
    }

    @Test func requiredModules() {
        func requires(_ text: String) -> Bool { ImportReport.requires("Darwin", text) }
        #expect(ImportReport.requires("Darwin", "#if !LAB_PAD\nimport Darwin\n#endif", conditions: ["DEBUG"]) && !ImportReport.requires("Darwin", "#if LAB_PAD && DEBUG\nimport Darwin\n#endif", conditions: ["DEBUG"]))
        #expect(ImportReport.requires("Darwin", "#if MAC\nimport AppKit\n#else\nimport Darwin\n#endif", conditions: []) && !requires("#if !LAB_PAD\nimport Darwin\n#endif"))
        #expect(requires("import Foundation\nimport Darwin.C\n"))
        #expect(requires("#if os(iOS) || os(macOS)\nimport Darwin\n#else\nimport Glibc\n#endif"))
        #expect(requires("#if os(Linux)\nimport Glibc\n#else\nimport Darwin\n#endif"))
        #expect(!requires("#if canImport(Glibc)\nimport Glibc\n#else\nimport Darwin\n#endif") && !requires("#if !os(Linux)\n#else\nimport Darwin\n#endif"))
        #expect(requires("#if DEBUG\nlet a = 1\n#endif\nimport Darwin"))
        #expect(!requires("#if canImport(Darwin)\nimport Darwin\n#endif"))
        #expect(!requires("#if canImport(Glibc)\nimport Glibc\n#else\nimport Darwin\n#endif"))
        #expect(!requires("#if !os(iOS)\nimport Darwin\n#endif"))
        #expect(requires("#if !os(watchOS) && canImport(UIKit) // phones\nimport Darwin\n#endif"))
        #expect(requires("#if !os(watchOS) && DEBUG\nimport Darwin\n#endif"))
        #expect(!requires("#if (os(iOS) && DEBUG) || TEST\nimport Darwin\n#endif"))
        #expect(requires("import Foundation\nvar info = mach_task_basic_info()"))  // Apple's Foundation has these names
        #expect(!requires("// import Darwin\nlet Darwin = 1"))
        #expect(requires("#if canImport(Network)\nimport Darwin\n#endif"))
        // As in swift-crypto, which leaves its own library out for iOS
        #expect(requires("#if !canImport(Darwin)\n@_implementationOnly import CCryptoBoringSSL\n#endif"))
        #expect(!requires("#if !canImport(Darwin)\nimport FoundationNetworking\n#endif"))
    }
}
