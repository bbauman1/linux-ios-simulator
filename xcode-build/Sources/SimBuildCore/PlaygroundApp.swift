import Foundation

/// An app made in Swift Playgrounds, or as an "App Playground" in Xcode: a folder `Name.swiftpm` with a package manifest that describes
/// the app itself, through a module that only Apple's tools have. `declarations` takes the place of that module. It puts what the
/// manifest says into the name of the product, which is the one thing that reaches SwiftPM's description of the package unchanged.
struct PlaygroundApp {
    var name: String
    /// Build settings, as a project would have them
    var settings: [String: String] = [:]
    /// One of the colors that Playgrounds offers, such as "blue", for an app without a color of its own
    var presetColor: String?

    private static let start = "\u{1E}", field = "\u{1F}", value = "\u{1D}"

    /// Nil for the name of an ordinary product.
    init?(productName: String) {
        let parts = productName.components(separatedBy: Self.start)
        guard parts.count == 2 else { return nil }
        name = parts[0]
        for entry in parts[1].components(separatedBy: Self.field) {
            let pair = entry.components(separatedBy: Self.value)
            guard pair.count == 2 else { continue }
            if pair[0] == "preset" { presetColor = pair[1] } else { settings[pair[0]] = pair[1] }
        }
        // A colon is allowed in a name, but the app's folder is called after it.
        settings["PRODUCT_NAME"] = name.replacingOccurrences(of: "/", with: "-").replacingOccurrences(of: ":", with: "-")
        settings["GENERATE_INFOPLIST_FILE"] = "YES"
        settings["INFOPLIST_KEY_UIApplicationSceneManifest_Generation"] = "YES"
        settings["INFOPLIST_KEY_UILaunchScreen_Generation"] = "YES"
        settings["INFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents"] = "YES"
        if settings["PRODUCT_BUNDLE_IDENTIFIER"] == nil { settings["PRODUCT_BUNDLE_IDENTIFIER"] = "swift-playgrounds." + bundleIdentifierPart(name) }
    }

    /// A catalog with the chosen color, for an app that has none of its own.
    func writeCatalog(in folder: String) throws -> String? {
        guard let presetColor else { return nil }
        let catalog = folder.appending(path: "Playgrounds.xcassets")
        try Files.writeIfChanged("""
        {"colors": [{"idiom": "universal", "color": {"platform": "ios", "reference": "system\(presetColor.prefix(1).uppercased() + presetColor.dropFirst())Color"}}], "info": {"author": "simbuild", "version": 1}}

        """, to: catalog.appending(path: "AccentColor.colorset/Contents.json"))
        return catalog
    }

    /// The manifest with `declarations` in place of the module, or nil if it doesn't use that.
    static func withDeclarations(_ manifest: String) -> String? {
        let changed = manifest.replacing(#/(?m)^[ \t]*(@\w+(\(\w+\))?[ \t]+)?import[ \t]+AppleProductTypes\b/#, with: "")
        // A library with a demo app describes that only where the module is there.
        return changed == manifest ? nil : changed.replacing(#/\bcanImport[ \t]*\([ \t]*AppleProductTypes[ \t]*\)/#, with: "true") + "\n" + declarations
    }

    /// The names are those of Swift's package manager (Sources/AppleProductTypes and PackageDescription/Product.swift).
    private static let declarations: String = {
        let colors = ["blue", "brown", "cyan", "green", "indigo", "mint", "orange", "pink", "purple", "red", "teal", "yellow"]
        let icons = """
            bandage barChart beachball bicycle binoculars bird boat bowl box bunny butterfly calculator calendar camera car carrot cat chatMessage \
            checkmark clock cloud coffee coins dog earth flower gamepad gift heart images leaf lightningBolt location magicWand map mic moon movieReel \
            note openBook palette paper pencil plane rocket running sandwich smiley sparkle star sun tv twoPeople weights
            """.split(separator: " ")
        let categories = ["books", "business", "developerTools", "education", "entertainment", "finance", "foodAndDrink", "graphicsDesign", "healthcareFitness",
                          "lifestyle", "magazinesAndNewspapers", "medical", "music", "navigation", "news", "photography", "productivity", "reference", "shopping",
                          "socialNetworking", "sports", "travel", "utilities", "video", "weather", "games", "actionGames", "adventureGames", "boardGames",
                          "cardGames", "casinoGames", "diceGames", "educationalGames", "familyGames", "kidsGames", "musicGames", "puzzleGames", "racingGames",
                          "rolePlayingGames", "simulationGames", "sportsGames", "strategyGames", "triviaGames", "wordGames"]
        // What each capability asks the person for
        let purposes = ["bluetoothAlways": "NSBluetoothAlways", "calendars": "NSCalendars", "camera": "NSCamera", "contacts": "NSContacts", "faceID": "NSFaceID",
                        "locationAlwaysAndWhenInUse": "NSLocationAlwaysAndWhenInUse", "locationWhenInUse": "NSLocationWhenInUse", "mediaLibrary": "NSAppleMusic",
                        "microphone": "NSMicrophone", "motion": "NSMotion", "nearbyInteractionAllowOnce": "NSNearbyInteractionAllowOnce",
                        "photoLibrary": "NSPhotoLibrary", "photoLibraryAdd": "NSPhotoLibraryAdd", "reminders": "NSReminders",
                        "speechRecognition": "NSSpeechRecognition", "userTracking": "NSUserTracking"].sorted { $0.key < $1.key }
        func constants(_ names: [String]) -> String { names.map { "    public static var \($0): Self { .init(rawValue: \"\($0)\") }" }.joined(separator: "\n") }
        return """
        public enum ProductSetting {}
        extension ProductSetting { public enum IOSAppInfo {} }
        extension ProductSetting.IOSAppInfo {
            public enum AccentColor { case presetColor(PresetColor), asset(String) }
            public struct PresetColor { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
            public enum AppIcon { case placeholder(icon: PlaceholderIcon), asset(String) }
            public struct PlaceholderIcon { public var rawValue: String; public init(rawValue: String) { self.rawValue = rawValue } }
            public enum DeviceFamily: String { case phone, pad, mac }
            public struct DeviceFamilyCondition {
                public var deviceFamilies: [DeviceFamily]
                public static func when(deviceFamilies: [DeviceFamily]) -> Self { .init(deviceFamilies: deviceFamilies) }
            }
            public struct InterfaceOrientation {
                var name: String, families: [DeviceFamily]?
                public static var portrait: Self { portrait(nil) }
                public static var portraitUpsideDown: Self { portraitUpsideDown(nil) }
                public static var landscapeRight: Self { landscapeRight(nil) }
                public static var landscapeLeft: Self { landscapeLeft(nil) }
                public static func portrait(_ c: DeviceFamilyCondition?) -> Self { .init(name: "Portrait", families: c?.deviceFamilies) }
                public static func portraitUpsideDown(_ c: DeviceFamilyCondition?) -> Self { .init(name: "PortraitUpsideDown", families: c?.deviceFamilies) }
                public static func landscapeRight(_ c: DeviceFamilyCondition?) -> Self { .init(name: "LandscapeRight", families: c?.deviceFamilies) }
                public static func landscapeLeft(_ c: DeviceFamilyCondition?) -> Self { .init(name: "LandscapeLeft", families: c?.deviceFamilies) }
            }
            public struct Capability {
                var key = "", text = ""
        \(purposes.map { "        public static func \($0.key)(purposeString: String, _ c: DeviceFamilyCondition? = nil) -> Self { .init(key: \"\($0.value)\", text: purposeString) }" }.joined(separator: "\n"))
                public static func localNetwork(purposeString: String, bonjourServiceTypes: [String]? = nil, _ c: DeviceFamilyCondition? = nil) -> Self { .init(key: "NSLocalNetwork", text: purposeString) }
                public static func appTransportSecurity(configuration: AppTransportSecurityConfiguration, _ c: DeviceFamilyCondition? = nil) -> Self { .init() }
                public static func fileAccess(_ location: FileAccessLocation, mode: FileAccessMode, _ c: DeviceFamilyCondition? = nil) -> Self { .init() }
                public static func incomingNetworkConnections(_ c: DeviceFamilyCondition? = nil) -> Self { .init() }
                public static func outgoingNetworkConnections(_ c: DeviceFamilyCondition? = nil) -> Self { .init() }
            }
            public enum FileAccessLocation { case userSelectedFiles, downloadsFolder, pictureFolder, musicFolder, moviesFolder }
            public enum FileAccessMode { case readOnly, readWrite }
            public struct AppTransportSecurityConfiguration {
                public struct ExceptionDomain {
                    public init(domainName: String, includesSubdomains: Bool? = nil, exceptionAllowsInsecureHTTPLoads: Bool? = nil, exceptionMinimumTLSVersion: String? = nil,
                                exceptionRequiresForwardSecrecy: Bool? = nil, requiresCertificateTransparency: Bool? = nil) {}
                }
                public struct PinnedDomain {
                    public init(domainName: String, includesSubdomains: Bool? = nil, pinnedCAIdentities: [[String: String]]? = nil, pinnedLeafIdentities: [[String: String]]? = nil) {}
                }
                public init(allowsArbitraryLoadsInWebContent: Bool? = nil, allowsArbitraryLoadsForMedia: Bool? = nil, allowsLocalNetworking: Bool? = nil,
                            exceptionDomains: [ExceptionDomain]? = nil, pinnedDomains: [PinnedDomain]? = nil) {}
            }
            public struct AppCategory: ExpressibleByStringLiteral {
                public var rawValue: String
                public init(rawValue: String) { self.rawValue = rawValue }
                public init(stringLiteral value: String) { rawValue = value }
            }
        }
        extension ProductSetting.IOSAppInfo.PresetColor {
        \(constants(colors))
        }
        extension ProductSetting.IOSAppInfo.PlaceholderIcon {
        \(constants(icons.map(String.init)))
        }
        extension ProductSetting.IOSAppInfo.AppCategory {
        \(constants(categories))
        }
        extension Product {
            public static func iOSApplication(
                name: String, targets: [String], bundleIdentifier: String? = nil, teamIdentifier: String? = nil, displayVersion: String? = nil, bundleVersion: String? = nil,
                iconAssetName: String? = nil, accentColorAssetName: String? = nil,
                appIcon: ProductSetting.IOSAppInfo.AppIcon? = nil, accentColor: ProductSetting.IOSAppInfo.AccentColor? = nil,
                supportedDeviceFamilies: [ProductSetting.IOSAppInfo.DeviceFamily], supportedInterfaceOrientations: [ProductSetting.IOSAppInfo.InterfaceOrientation],
                capabilities: [ProductSetting.IOSAppInfo.Capability] = [], appCategory: ProductSetting.IOSAppInfo.AppCategory? = nil,
                additionalInfoPlistContentFilePath: String? = nil
            ) -> Product {
                var fields: [String] = []
                func add(_ key: String, _ text: String?) { if let text { fields.append(key + "\\u{1D}" + text) } }
                add("PRODUCT_BUNDLE_IDENTIFIER", bundleIdentifier); add("MARKETING_VERSION", displayVersion ?? "1.0"); add("CURRENT_PROJECT_VERSION", bundleVersion ?? "1")
                add("ASSETCATALOG_COMPILER_APPICON_NAME", iconAssetName); add("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME", accentColorAssetName)
                if case .asset(let icon)? = appIcon { add("ASSETCATALOG_COMPILER_APPICON_NAME", icon) }
                switch accentColor {
                case .asset(let color)?: add("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME", color)
                case .presetColor(let color)?: add("ASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME", "AccentColor"); add("preset", color.rawValue)
                case nil: break
                }
                add("TARGETED_DEVICE_FAMILY", supportedDeviceFamilies.compactMap { $0 == .phone ? "1" : $0 == .pad ? "2" : nil }.joined(separator: ","))
                for (family, suffix) in [(ProductSetting.IOSAppInfo.DeviceFamily.phone, "iPhone"), (.pad, "iPad")] {
                    let turns = supportedInterfaceOrientations.filter { $0.families?.contains(family) ?? true }.map { "UIInterfaceOrientation" + $0.name }
                    if !turns.isEmpty { add("INFOPLIST_KEY_UISupportedInterfaceOrientations_" + suffix, turns.joined(separator: " ")) }
                }
                for one in capabilities where !one.key.isEmpty { add("INFOPLIST_KEY_" + one.key + "UsageDescription", one.text) }
                add("INFOPLIST_FILE", additionalInfoPlistContentFilePath)
                return .executable(name: name + "\\u{1E}" + fields.joined(separator: "\\u{1F}"), targets: targets)
            }
        }

        """
    }()
}

private func bundleIdentifierPart(_ name: String) -> String {
    String(name.map { $0.isASCII && ($0.isLetter || $0.isNumber) ? $0 : "-" })
}
