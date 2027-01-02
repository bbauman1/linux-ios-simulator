import Foundation

/// What the Info.plist step needs, worked out while planning.
public struct InfoPlistSpec: Codable {
    var source: String?
    /// The file that the project names, if it isn't there. Developers sometimes keep it out of Git. The generated keys are enough to run most apps.
    var missing: String?
    /// Settings that the file refers to, already resolved.
    var settings: [String: String]
    /// Values from `INFOPLIST_KEY_` settings and the usual generated keys. The file wins over these.
    var generated: [String: InfoValue]
    /// Values that describe this build. These win over the file.
    var build: [String: InfoValue]

    enum InfoValue: Codable {
        case string(String), bool(Bool), int(Int), strings([String]), dictionary([String: InfoValue])

        var plist: Any {
            switch self {
            case .string(let value): return value
            case .bool(let value): return value
            case .int(let value): return value
            case .strings(let value): return value
            case .dictionary(let value): return value.mapValues(\.plist)
            }
        }
    }

    private static let lists: Set<String> = ["UISupportedInterfaceOrientations", "UISupportedInterfaceOrientations~iphone",
                                             "UISupportedInterfaceOrientations~ipad", "UIRequiredDeviceCapabilities"]

    /// Whether an extension brings widgets, Live Activities or controls.
    var isForWidgets: Bool { extensionPoint == "com.apple.widgetkit-extension" }
    /// Whether an extension is for the share sheet: something to share with, or an action.
    var isForSharing: Bool { ["com.apple.share-services", "com.apple.ui-services", "com.apple.services"].contains(extensionPoint) }
    private var extensionPoint: String? {
        guard let source, let data = FileManager.default.contents(atPath: source), let info = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any] else { return nil }
        return (info["NSExtension"] as? [String: Any])?["NSExtensionPointIdentifier"] as? String
    }

    init(target: BuildTarget, catalogs: [String] = []) {
        let scope = target.settings
        let file = scope.string("INFOPLIST_FILE")
        let named = file.isEmpty ? nil : Files.onDisk(absolute(file, relativeTo: scope.string("SRCROOT")))
        let found = named.map(Files.exists) ?? false
        source = found ? named : nil
        missing = found ? nil : named
        generated = [:]
        if scope.bool("GENERATE_INFOPLIST_FILE") || source == nil {
            for (key, setting) in ["CFBundleName": "PRODUCT_NAME", "CFBundleExecutable": "EXECUTABLE_NAME",
                                   "CFBundleVersion": "CURRENT_PROJECT_VERSION", "CFBundleDevelopmentRegion": "DEVELOPMENT_LANGUAGE",
                                   "CFBundleIdentifier": "PRODUCT_BUNDLE_IDENTIFIER",
                                   "CFBundlePackageType": "PRODUCT_BUNDLE_PACKAGE_TYPE",
                                   "CFBundleShortVersionString": "MARKETING_VERSION"] {
                let value = scope.string(setting)
                if !value.isEmpty { generated[key] = .string(value) }
            }
            generated["CFBundleInfoDictionaryVersion"] = .string("6.0")
            for name in scope.names where name.hasPrefix("INFOPLIST_KEY_") {
                let key = String(name.dropFirst("INFOPLIST_KEY_".count))
                    .replacingOccurrences(of: "_iPhone", with: "~iphone").replacingOccurrences(of: "_iPad", with: "~ipad")
                let value = scope.string(name)
                switch key {
                case "UIApplicationSceneManifest_Generation":
                    if scope.bool(name) {
                        generated["UIApplicationSceneManifest"] = .dictionary([
                            "UIApplicationSupportsMultipleScenes": .bool(true), "UISceneConfigurations": .dictionary([:])])
                    }
                case "UILaunchScreen_Generation":
                    if scope.bool(name) { generated["UILaunchScreen"] = .dictionary([:]) }
                case _ where Self.lists.contains(key): generated[key] = .strings(scope.list(name))
                default: generated[key] = value == "YES" ? .bool(true) : value == "NO" ? .bool(false) : .string(value)
                }
            }
        }
        build = ["DTPlatformName": .string("iphonesimulator"),
                 "MinimumOSVersion": .string(scope.string("IPHONEOS_DEPLOYMENT_TARGET"))]
        if target.kind == .application {
            // CFBundleSupportedPlatforms is what tells a bundle for the simulator from one for a device.
            build["CFBundleSupportedPlatforms"] = .strings(["iPhoneSimulator"])
            let families = scope.string("TARGETED_DEVICE_FAMILY").split(whereSeparator: { ", ".contains($0) }).compactMap { Int($0) }
            build["UIDeviceFamily"] = .dictionary(Dictionary(uniqueKeysWithValues: families.map { (String($0), .int($0)) }))
        }
        if target.kind == .application {
            build.merge(Self.iconKeys(in: catalogs, main: scope.string("ASSETCATALOG_COMPILER_APPICON_NAME"),
                                      others: scope.bool("ASSETCATALOG_COMPILER_INCLUDE_ALL_APPICON_ASSETS") ? nil
                                          : scope.list("ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES"))) { $1 }
        }

        settings = Self.settings(for: source, scope)
    }

    /// An app's entitlements, if it has any. Nothing checks them here, but frameworks look up the iCloud containers and app groups in them.
    init?(entitlementsOf target: BuildTarget) {
        let scope = target.settings, file = scope.string("CODE_SIGN_ENTITLEMENTS")
        guard !file.isEmpty else { return nil }
        let path = Files.onDisk(absolute(file, relativeTo: scope.string("SRCROOT")))
        guard Files.exists(path) else { return nil }
        source = path; generated = [:]; build = [:]; settings = Self.settings(for: path, scope)
    }

    /// The settings that a file refers to.
    private static func settings(for file: String?, _ scope: SettingsScope) -> [String: String] {
        guard let file, let text = readText(file) else { return [:] }
        return Dictionary(uniqueKeysWithValues: references(in: text).map { ($0, scope.expand("$(\($0))")) })
    }

    /// What Xcode's asset compiler adds to Info.plist. `others` names the icons an app can change to, or is nil for all.
    static func iconKeys(in catalogs: [String], main: String, others: [String]?) -> [String: InfoValue] {
        let icons = icons(in: catalogs), others = others.map(icons.intersection) ?? icons.subtracting([main])
        var result: [String: InfoValue] = [:]
        for (key, sizes) in [("CFBundleIcons", ["60x60"]), ("CFBundleIcons~ipad", ["60x60", "76x76"])] {
            func entry(_ icon: String) -> InfoValue {
                .dictionary(["CFBundleIconName": .string(icon), "CFBundleIconFiles": .strings(sizes.map { icon + $0 })])
            }
            var value: [String: InfoValue] = [:]
            if icons.contains(main) { value["CFBundlePrimaryIcon"] = entry(main) }
            if !others.isEmpty { value["CFBundleAlternateIcons"] = .dictionary(Dictionary(uniqueKeysWithValues: others.map { ($0, entry($0)) })) }
            if !value.isEmpty { result[key] = .dictionary(value) }
        }
        return result
    }

    /// The names of the app icons that have a picture.
    private static func icons(in catalogs: [String]) -> Set<String> {
        var result: Set<String> = []
        for file in catalogs.flatMap(Files.allFiles) {
            let folder = file.deletingLastPathComponent
            if folder.pathExtension == "appiconset", file.lastPathComponent != "Contents.json" {
                result.insert(folder.lastPathComponent.deletingPathExtension)
            }
        }
        for path in catalogs where path.pathExtension == "icon" { result.insert(path.lastPathComponent.deletingPathExtension) }
        return result
    }

    /// Every `X` in `$(X)` and `${X}`.
    static func references(in text: String) -> Set<String> {
        var result: Set<String> = []
        for (open, close) in [("$(", ")"), ("${", "}")] {
            var rest = text[...]
            while let start = rest.range(of: open) {
                rest = rest[start.upperBound...]
                guard let end = rest.range(of: close) else { break }
                result.insert(String(rest[..<end.lowerBound]))
                rest = rest[end.upperBound...]
            }
        }
        return result
    }

    func write(to path: String) throws {
        var result: [String: Any] = generated.mapValues(\.plist)
        if let source {
            guard let data = FileManager.default.contents(atPath: source),
                  let plist = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any]
            else { throw SimBuildError("\(source) is not a property list") }
            for (key, value) in plist { result[key] = expand(value) }
        }
        for (key, value) in build {
            if key == "UIDeviceFamily", case .dictionary(let families) = value {
                result[key] = families.keys.compactMap { Int($0) }.sorted()
            } else if key.hasPrefix("CFBundleIcons"), let new = value.plist as? [String: Any], let old = result[key] as? [String: Any] {
                result[key] = old.merging(new) { $1 }
            } else { result[key] = value.plist }
        }
        // Foundation for Linux finds no translations at all when this is written zh_Hans and the folder is zh-Hans.lproj.
        if let language = result["CFBundleDevelopmentRegion"] as? String { result["CFBundleDevelopmentRegion"] = language.replacingOccurrences(of: "_", with: "-") }
        try Files.writeIfChanged(try PropertyListSerialization.data(fromPropertyList: result, format: .xml, options: 0), to: path)
    }

    private func expand(_ value: Any) -> Any {
        if let text = value as? String {
            guard text.contains("$") else { return text }
            var result = text
            for (name, value) in settings {
                result = result.replacingOccurrences(of: "$(\(name))", with: value).replacingOccurrences(of: "${\(name)}", with: value)
            }
            return result
        }
        if let array = value as? [Any] { return array.map(expand) }
        if let dictionary = value as? [String: Any] {
            var result: [String: Any] = [:]
            for (key, value) in dictionary { result[expand(key) as? String ?? key] = expand(value) }
            return result
        }
        return value
    }
}

extension BuildTarget {
    /// Whether this brings an app's widgets, Live Activities or controls.
    public var isForWidgets: Bool { kind == .appExtension && InfoPlistSpec(target: self).isForWidgets }
}
