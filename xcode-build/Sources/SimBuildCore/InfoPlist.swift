import Foundation

/// What the Info.plist step needs, worked out while planning.
public struct InfoPlistSpec: Codable {
    var source: String?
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

    init(target: BuildTarget) {
        let scope = target.settings
        let file = scope.string("INFOPLIST_FILE")
        source = file.isEmpty ? nil : Files.onDisk(absolute(file, relativeTo: scope.string("SRCROOT")))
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

        settings = [:]
        if let source, let text = readText(source) {
            for name in Self.references(in: text) { settings[name] = scope.expand("$(\(name))") }
        }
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
            } else { result[key] = value.plist }
        }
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
