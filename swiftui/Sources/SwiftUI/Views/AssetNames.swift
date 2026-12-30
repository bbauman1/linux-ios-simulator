import Foundation

/// Names in asset catalogs. One from another bundle than the app's own has that bundle's path in front of it.
@_spi(Host) public enum AssetName {
    private static let separator: Character = "\u{1F}"
    static func join(_ name: String, _ bundle: Bundle?) -> String {
        guard let path = bundle?.bundlePath, path != Bundle.main.bundlePath else { return name }
        return path + String(separator) + name
    }
    /// `bundle` is nil for the app's own.
    public static func split(_ name: String) -> (bundle: String?, name: String) {
        guard let i = name.firstIndex(of: separator) else { return (nil, name) }
        return (String(name[..<i]), String(name[name.index(after: i)...]))
    }
    /// What accessibility calls an image: a symbol of the app's own is drawn from a file, but goes by its name.
    static func label(_ name: String) -> String {
        name.hasPrefix("/") && name.contains("/Assets.simassets/symbols/")
            ? name.split(separator: "/").last!.replacingOccurrences(of: ":", with: "/") : split(name).name
    }

    nonisolated(unsafe) private static var symbols: [String: String?] = [:]
    private static let lock = NSLock()
    /// The drawing of a symbol that the app or a package brings itself, for a name in its catalog.
    static func symbol(_ name: String) -> String? {
        lock.withLock {
            if let known = symbols[name] { return known }
            let (bundle, plain) = split(name)
            let path = (bundle ?? Bundle.main.bundlePath) + "/Assets.simassets/symbols/" + plain.replacingOccurrences(of: "/", with: ":")
            let found = !plain.isEmpty && FileManager.default.fileExists(atPath: path) ? path : nil
            symbols[name] = .some(found)
            return found
        }
    }
}
