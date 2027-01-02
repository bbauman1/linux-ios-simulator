import Foundation

/// The compiled form of a target's asset catalogs: `Assets.simassets/index.json` with the files it
/// names beside it. `contracts/compiled-assets.md` describes the format.
public struct CompiledAssets: Codable, Equatable {
    public struct Traits: Codable, Equatable {
        public var idiom: String?
        /// `dark`, or absent for any.
        public var luminosity: String?
        public var highContrast: Bool?
        public var gamut: String?
        public var widthClass: String?
        public var heightClass: String?
        public var direction: String?
        public var locale: String?
        public var subtype: String?
    }

    public struct Rendition: Codable, Equatable {
        public var file: String
        public var scale: Double?
        /// Points, for app icons.
        public var size: [Double]?
        public var traits: Traits
        /// Stretchable area, copied from the catalog.
        public var capInsets: [String: Double]?
        public var centerMode: String?
        public var role: String?
        /// The PDF or SVG file that `file` was made from, when the catalog says to keep it.
        public var vector: String?
        /// A symbol's drawing, prepared for the symbol library.
        public var outline: String?
    }

    public struct Image: Codable, Equatable {
        /// `original`, `template` or absent for automatic.
        public var rendering: String?
        public var preservesVector: Bool
        public var renditions: [Rendition]
    }

    public struct ColorVariant: Codable, Equatable {
        public var space: String?
        /// Red, green, blue, alpha from 0 to 1.
        public var components: [Double]?
        /// A system colour such as `systemBlueColor`, instead of components.
        public var system: String?
        public var traits: Traits
    }

    public struct DataItem: Codable, Equatable {
        public var file: String
        public var type: String?
        public var traits: Traits
    }

    /// One picture of a texture: the whole of a flat one, or a side of a cube, with its smaller copies.
    public struct Texture: Codable, Equatable {
        public struct Level: Codable, Equatable {
            public var file: String
            /// 0 for the full size, 1 for half of it, and so on.
            public var level: Int
        }
        public var levels: [Level]
        /// `all` (the default), `fixed` or `none`: which smaller copies are made from the full size.
        public var mipmaps: String?
        /// `x+`, `x-`, `y+`, `y-`, `z+` or `z-`, for the side of a cube.
        public var face: String?
        public var format: String?
        /// `colors` (the default) or `data`.
        public var interpretation: String?
        public var origin: String?
        public var scale: Double?
        public var traits: Traits
    }

    public var version = 1
    public var images: [String: Image] = [:]
    public var symbols: [String: Image] = [:]
    public var colors: [String: [ColorVariant]] = [:]
    public var data: [String: [DataItem]] = [:]
    public var textures: [String: [Texture]] = [:]
    /// The names of the images in each sprite atlas. They are in `images` too.
    public var atlases: [String: [String]] = [:]
    public var appIcons: [String: Image] = [:]
    /// Names from the build settings.
    public var appIcon: String?
    public var accentColor: String?
}

struct AssetSpec: Codable {
    var catalogs: [String]
    var appIcon: String?
    var accentColor: String?
}

final class AssetCatalogCompiler {
    var assets = CompiledAssets()
    /// Destination file to source file.
    private(set) var files: [String: String] = [:]
    private(set) var warnings: [Diagnostic] = []

    /// Icon Composer files by name.
    private(set) var composedIcons: [String: String] = [:]

    func add(_ catalog: String) {
        if catalog.pathExtension == "icon" { composedIcons[catalog.lastPathComponent.deletingPathExtension] = catalog }
        else { visit(catalog, namespace: "") }
    }

    private func warn(_ message: String, _ path: String) {
        warnings.append(Diagnostic(severity: .warning, message: message, path: path, line: nil))
    }

    private func contents(_ folder: String) -> [String: Any] {
        let path = folder.appending(path: "Contents.json")
        guard let data = FileManager.default.contents(atPath: path) else { return [:] }
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            warn("cannot read asset description", path)
            return [:]
        }
        return json
    }

    private func visit(_ folder: String, namespace: String) {
        for name in ((try? FileManager.default.contentsOfDirectory(atPath: folder)) ?? []).sorted() {
            let path = folder.appending(path: name)
            guard Files.isDirectory(path) else { continue }
            let key = namespace + name.deletingPathExtension
            switch name.pathExtension {
            case "imageset": store(image(path, list: "images"), key, in: \.images, path)
            case "symbolset": store(image(path, list: "symbols"), key, in: \.symbols, path)
            case "appiconset": store(image(path, list: "images"), key, in: \.appIcons, path)
            case "colorset": store(colors(path), key, in: \.colors, path)
            case "dataset": store(data(path), key, in: \.data, path)
            case "textureset", "cubetextureset": store(textures(path), key, in: \.textures, path)
            case "", "spriteatlas":
                let properties = contents(path)["properties"] as? [String: Any], before = Set(assets.images.keys)
                visit(path, namespace: properties?["provides-namespace"] as? Bool == true ? key + "/" : namespace)
                if name.pathExtension == "spriteatlas" { assets.atlases[name.deletingPathExtension] = assets.images.keys.filter { !before.contains($0) }.sorted() }
            default: 
                if Self.known.contains(name.pathExtension) { warn(".\(name.pathExtension) assets are not compiled yet", path) }
                // Any other extension is part of a folder's name.
                else { visit(path, namespace: namespace) }
            }
        }
    }

    private static let known: Set<String> = ["launchimage", "stickerpack", "sticker", "stickersequence",
        "stickersiconset", "iconset", "imagestack", "brandassets", "complicationset",
        "arresourcegroup", "arreferenceimage", "gcdashboardimage", "watchface"]

    private func store<T>(_ value: T, _ name: String, in table: WritableKeyPath<CompiledAssets, [String: T]>, _ path: String) {
        if assets[keyPath: table][name] == nil { assets[keyPath: table][name] = value }
        else { warn("another asset is already named '\(name)'", path) }
    }

    private func traits(_ item: [String: Any]) -> CompiledAssets.Traits {
        var result = CompiledAssets.Traits()
        let idiom = item["idiom"] as? String
        result.idiom = idiom == "universal" ? nil : idiom
        for appearance in item["appearances"] as? [[String: Any]] ?? [] {
            switch (appearance["appearance"] as? String, appearance["value"] as? String) {
            case ("luminosity", let value?): result.luminosity = value
            case ("contrast", "high"): result.highContrast = true
            default: break
            }
        }
        result.gamut = item["display-gamut"] as? String
        result.widthClass = item["width-class"] as? String
        result.heightClass = item["height-class"] as? String
        result.direction = item["language-direction"] as? String
        result.locale = item["locale"] as? String
        result.subtype = item["subtype"] as? String
        return result
    }

    private func file(_ name: String?, in folder: String) -> String? {
        guard let name, !name.isEmpty else { return nil }
        // Git stores é as one character where Xcode writes two, and a Mac's disk takes them for the same name.
        let source = Files.onDisk(folder.appending(path: name))
        guard Files.exists(source) else {
            warn("file named in the catalog is missing: \(name)", folder)
            return nil
        }
        let destination = "files/\(stableHash(Data(source.utf8)))-\(name)"
        files[destination] = source
        return destination
    }

    private func number(_ value: Any?) -> Double? {
        (value as? NSNumber)?.doubleValue ?? (value as? String).flatMap(Double.init)
    }

    private func image(_ folder: String, list: String) -> CompiledAssets.Image {
        let json = contents(folder)
        let properties = json["properties"] as? [String: Any] ?? [:]
        let renditions = (json[list] as? [[String: Any]] ?? []).compactMap { item -> CompiledAssets.Rendition? in
            guard let file = file(item["filename"] as? String, in: folder) else { return nil }
            let scale = (item["scale"] as? String).flatMap { Double($0.replacingOccurrences(of: "x", with: "")) }
            let size = (item["size"] as? String)?.split(separator: "x").compactMap { Double($0) }
            let resizing = item["resizing"] as? [String: Any]
            let insets = (resizing?["cap-insets"] as? [String: Any])?.compactMapValues(number)
            return CompiledAssets.Rendition(file: file, scale: scale, size: size, traits: traits(item), capInsets: insets,
                                            centerMode: (resizing?["center"] as? [String: Any])?["mode"] as? String,
                                            role: item["role"] as? String)
        }
        return CompiledAssets.Image(rendering: properties["template-rendering-intent"] as? String,
                                    preservesVector: properties["preserves-vector-representation"] as? Bool ?? false,
                                    renditions: renditions)
    }

    private func textures(_ folder: String) -> [CompiledAssets.Texture] {
        let json = contents(folder), properties = json["properties"] as? [String: Any] ?? [:]
        return (json["textures"] as? [[String: Any]] ?? []).compactMap { item in
            guard let name = item["filename"] as? String, !name.isEmpty else { return nil }
            let mipmaps = folder.appending(path: name), set = contents(mipmaps)
            let levels = (set["levels"] as? [[String: Any]] ?? []).compactMap { level -> CompiledAssets.Texture.Level? in
                guard let file = file(level["filename"] as? String, in: mipmaps) else { return nil }
                let place = level["mipmap-level"] as? String ?? "base"
                return .init(file: file, level: place == "base" ? 0 : place.split(separator: "-").last.flatMap { Int($0) } ?? 0)
            }
            guard !levels.isEmpty else { return nil }
            return CompiledAssets.Texture(
                levels: levels.sorted { $0.level < $1.level }, mipmaps: (set["properties"] as? [String: Any])?["level-mode"] as? String,
                face: item["cube-face"] as? String, format: item["pixel-format"] as? String,
                interpretation: properties["interpretation"] as? String, origin: properties["origin"] as? String,
                scale: (item["scale"] as? String).flatMap { Double($0.replacingOccurrences(of: "x", with: "")) }, traits: traits(item))
        }
    }

    private func data(_ folder: String) -> [CompiledAssets.DataItem] {
        (contents(folder)["data"] as? [[String: Any]] ?? []).compactMap { item in
            file(item["filename"] as? String, in: folder).map {
                CompiledAssets.DataItem(file: $0, type: item["universal-type-identifier"] as? String, traits: traits(item))
            }
        }
    }

    private func colors(_ folder: String) -> [CompiledAssets.ColorVariant] {
        (contents(folder)["colors"] as? [[String: Any]] ?? []).compactMap { item in
            guard let color = item["color"] as? [String: Any] else { return nil }
            var result = CompiledAssets.ColorVariant(space: color["color-space"] as? String, traits: traits(item))
            if let reference = color["reference"] as? String {
                result.system = reference
                return result
            }
            let raw = color["components"] as? [String: Any] ?? [:]
            func component(_ name: String) -> Double? { Self.component(raw[name]) }
            if let white = component("white") {
                result.components = [white, white, white, component("alpha") ?? 1]
            } else if let red = component("red"), let green = component("green"), let blue = component("blue") {
                result.components = [red, green, blue, component("alpha") ?? 1]
            } else {
                warn("cannot read color components", folder)
                return nil
            }
            return result
        }
    }

    /// Components are written as `0.5`, `0x80` or `128`.
    static func component(_ value: Any?) -> Double? {
        if let number = value as? NSNumber { return number.doubleValue }
        guard let text = value as? String else { return nil }
        if text.lowercased().hasPrefix("0x") { return Int(text.dropFirst(2), radix: 16).map { Double($0) / 255 } }
        if text.contains(".") { return Double(text) }
        return Int(text).map { Double($0) / 255 }
    }

    static func compile(spec: AssetSpec) -> AssetCatalogCompiler {
        let compiler = AssetCatalogCompiler()
        spec.catalogs.forEach(compiler.add)
        compiler.assets.appIcon = spec.appIcon
        compiler.assets.accentColor = spec.accentColor.flatMap { compiler.assets.colors[$0] == nil ? nil : $0 }
        return compiler
    }
}

/// `Image(.logo)` and `Color(.accent)`: the Swift names that Xcode generates for assets.
enum AssetSymbols {
    static func swiftSource(_ assets: CompiledAssets, extensions: Bool, isPackage: Bool) -> String {
        let colors = names(Array(assets.colors.keys))
        let images = names(Array(Set(assets.images.keys).union(assets.symbols.keys)))
        let bundle = isPackage ? "Foundation.Bundle.module" : "Foundation.Bundle(for: ResourceBundleClass.self)"
        var text = """
        // Generated by simbuild from the target's asset catalogs.
        #if canImport(DeveloperToolsSupport)
        import Foundation
        import DeveloperToolsSupport
        #if canImport(SwiftUI)
        import SwiftUI
        #endif
        #if canImport(UIKit)
        import UIKit
        #endif

        private final class ResourceBundleClass {}
        private let resourceBundle = \(bundle)


        """
        text += declare("DeveloperToolsSupport.ColorResource", colors) {
            "static let \($0) = DeveloperToolsSupport.ColorResource(name: \(swiftLiteral($1)), bundle: resourceBundle)"
        }
        text += declare("DeveloperToolsSupport.ImageResource", images) {
            "static let \($0) = DeveloperToolsSupport.ImageResource(name: \(swiftLiteral($1)), bundle: resourceBundle)"
        }
        if extensions {
            text += "#if canImport(UIKit)\n"
            text += declare("UIKit.UIColor", colors) { name, asset in "static var \(name): UIKit.UIColor { .init(named: \(swiftLiteral(asset)), in: resourceBundle, compatibleWith: nil) ?? .init() }" }
            text += declare("UIKit.UIImage", images) { name, asset in "static var \(name): UIKit.UIImage { .init(named: \(swiftLiteral(asset)), in: resourceBundle, compatibleWith: nil) ?? .init() }" }
            text += "#endif\n#if canImport(SwiftUI)\n"
            text += declare("SwiftUI.Color", colors) { name, asset in "static var \(name): SwiftUI.Color { .init(DeveloperToolsSupport.ColorResource(name: \(swiftLiteral(asset)), bundle: resourceBundle)) }" }
            text += declare("SwiftUI.ShapeStyle where Self == SwiftUI.Color", colors) { name, _ in
                "static var \(name): SwiftUI.Color { .init(DeveloperToolsSupport.ColorResource.\(name)) }"
            }
            text += "#endif\n"
        }
        return text + "#endif\n"
    }

    private static func declare(_ type: String, _ names: [(path: [String], asset: String)],
                                _ line: (String, String) -> String) -> String {
        // A protocol can't have types inside.
        let canNest = !type.contains(" where ")
        var lines: [String] = []
        for (path, asset) in names where path.count == 1 { lines.append("    " + line(path[0], asset)) }
        if canNest {
            lines += nested(names.filter { $0.path.count > 1 }.map { ($0.path[...], $0.asset) }, line)
        }
        return lines.isEmpty ? "" : "extension \(type) {\n" + lines.joined(separator: "\n") + "\n}\n\n"
    }

    /// Folders become enums inside each other.
    private static func nested(_ names: [(path: ArraySlice<String>, asset: String)], _ line: (String, String) -> String) -> [String] {
        Dictionary(grouping: names) { $0.path.first ?? "" }.sorted { $0.key < $1.key }.flatMap { folder, members -> [String] in
            let inner = members.map { ($0.path.dropFirst(), $0.asset) }
            let own = inner.filter { $0.0.count == 1 }.map { "    " + line($0.0.first ?? "", $0.1) }
            return ["    enum \(folder) {"] + own + nested(inner.filter { $0.0.count > 1 }, line) + ["    }"]
        }
    }

    /// Unique Swift names. When two assets would get the same one, the first gets it, and Xcode warns about the other.
    static func names(_ assets: [String]) -> [(path: [String], asset: String)] {
        var result: [(path: [String], asset: String)] = []
        var taken: Set<String> = []
        for asset in assets.sorted() {
            let parts = asset.split(separator: "/").map(String.init)
            guard let last = parts.last else { continue }
            let folders = parts.dropLast().map { identifier($0, upper: true) }
            let path = folders + [identifier(last, upper: false)]
            if !path.contains(""), taken.insert(path.joined(separator: ".")).inserted { result.append((path, asset)) }
        }
        return result
    }

    private static let reserved: Set<String> = ["default", "class", "func", "import", "in", "is", "as", "for", "if", "else",
        "return", "switch", "case", "self", "init", "static", "public", "private", "internal", "extension", "protocol",
        "repeat", "while", "where", "true", "false", "nil", "let", "var", "enum", "struct", "break", "continue", "do", "try",
        "throw", "guard", "defer", "operator", "subscript", "super", "any", "Type", "Self"]

    /// The Swift name that Xcode gives to an asset, or with `upper` to a folder. Measured with Xcode's own tool.
    static func identifier(_ name: String, upper: Bool) -> String {
        // "HOMEIcon2" is "HOME", "Icon" and "2".
        var words: [[Character]] = [], last = 0
        let all = Array(name)
        func kind(_ c: Character) -> Int { c.isNumber ? 1 : !c.isLetter ? 0 : c.isUppercase ? 2 : 3 }
        for (i, c) in all.enumerated() {
            let now = kind(c)
            let joins = now == last && !(now == 2 && i + 1 < all.count && kind(all[i + 1]) == 3) || last == 2 && now == 3
            if now != 0 { if joins { words[words.count - 1].append(c) } else { words.append([c]) } }
            last = now
        }
        if words.count > 1, let end = words.last, ["color", "image"].contains(String(end).lowercased()) { words.removeLast() }
        guard !words.isEmpty else { return "" }
        var result: String
        if words.joined().contains(where: \.isLowercase) {
            for i in words.indices where i > 0 || upper { words[i] = Array(words[i][0].uppercased()) + words[i].dropFirst() }
            if !upper { words[0] = Array(String(words[0]).lowercased()) }
            result = words.map { String($0) }.joined()
        } else {
            // Without small letters: "IMG7587" becomes "IMG_7587".
            result = words.map { String($0) }.joined(separator: "_")
        }
        if result.first?.isNumber == true { result = "_" + result }
        return quoted(result)
    }
    static func quoted(_ name: String) -> String { reserved.contains(name) ? "`\(name)`" : name }
}
