@_exported import CoreFoundation
@_exported import Foundation
internal import Synchronization

/// What is known about one type. App types come from the exported and imported declarations in Info.plist.
struct Declaration: Sendable {
    var parents: [String] = []
    var tags: [String: [String]] = [:]
    var summary: String?
    var referenceURL: URL?
    var version: Int?
}

struct Registry: Sendable {
    var types: [String: Declaration] = [:]
    /// Identifiers in order of declaration, for each "class=tag" key. The first one is preferred.
    var byTag: [String: [String]] = [:]

    static let shared = Mutex(Registry(infoDictionary: Bundle.main.infoDictionary ?? [:]))

    init(infoDictionary: [String: Any]) {
        for (identifier, parents, extensions, mimes, summary) in systemTypes {
            func words(_ s: String) -> [String] { s.split(separator: " ").map(String.init) }
            add(identifier, Declaration(
                parents: words(parents),
                tags: ["public.filename-extension": words(extensions), "public.mime-type": words(mimes)].filter { !$1.isEmpty },
                summary: summary.isEmpty ? nil : summary))
        }
        for key in ["UTExportedTypeDeclarations", "UTImportedTypeDeclarations"] {
            for entry in infoDictionary[key] as? [[String: Any]] ?? [] {
                guard let identifier = entry["UTTypeIdentifier"] as? String, types[identifier.lowercased()] == nil else { continue }
                // Each of these may be written as one string or as an array.
                func list(_ value: Any?) -> [String] { value as? [String] ?? (value as? String).map { [$0] } ?? [] }
                let tags = entry["UTTypeTagSpecification"] as? [String: Any] ?? [:]
                add(identifier, Declaration(
                    parents: list(entry["UTTypeConformsTo"]), tags: tags.mapValues(list),
                    summary: entry["UTTypeDescription"] as? String,
                    referenceURL: (entry["UTTypeReferenceURL"] as? String).flatMap(URL.init(string:))))
            }
        }
    }

    mutating func add(_ identifier: String, _ declaration: Declaration) {
        types[identifier.lowercased()] = declaration
        for (tagClass, tags) in declaration.tags {
            for tag in tags { byTag["\(tagClass)=\(tag.lowercased())", default: []].append(identifier) }
        }
    }

    func supertypes(of identifier: String) -> Set<String> {
        var found: Set<String> = [], queue = types[identifier.lowercased()]?.parents ?? []
        while let next = queue.popLast() {
            if found.insert(next).inserted { queue += types[next.lowercased()]?.parents ?? [] }
        }
        return found
    }
}

public struct UTTagClass: RawRepresentable, Hashable, Sendable, Codable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let filenameExtension = UTTagClass(rawValue: "public.filename-extension")
    public static let mimeType = UTTagClass(rawValue: "public.mime-type")
}

/// A type of data, such as PNG images. Follows Apple's public documentation of `UTType`.
public struct UTType: Sendable {
    public let identifier: String

    init(known identifier: String) { self.identifier = identifier }

    /// Fails if nothing has declared the type.
    public init?(_ identifier: String) {
        let isKnown = Registry.shared.withLock { $0.types[identifier.lowercased()] != nil }
        guard isKnown || (Self.isDynamic(identifier) && Self.dynamicTags(identifier) != nil) else { return nil }
        self.identifier = identifier
    }

    public init?(filenameExtension: String, conformingTo supertype: UTType = .data) {
        self.init(tag: filenameExtension, tagClass: .filenameExtension, conformingTo: supertype)
    }

    public init?(mimeType: String, conformingTo supertype: UTType = .data) {
        self.init(tag: mimeType, tagClass: .mimeType, conformingTo: supertype)
    }

    /// The preferred declared type with this tag, or else a dynamic type that remembers the tag.
    public init?(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) {
        if let found = Self.declared(tag: tag, tagClass: tagClass, conformingTo: supertype).first {
            self = found
        } else {
            guard !tag.isEmpty else { return nil }
            self.identifier = Self.dynamicIdentifier(tag: tag, tagClass: tagClass, supertype: supertype)
        }
    }

    public init(exportedAs identifier: String, conformingTo parentType: UTType? = nil) {
        self.init(declaring: identifier, parentType)
    }
    public init(importedAs identifier: String, conformingTo parentType: UTType? = nil) {
        self.init(declaring: identifier, parentType)
    }
    private init(declaring identifier: String, _ parent: UTType?) {
        Registry.shared.withLock {
            if $0.types[identifier.lowercased()] == nil {
                $0.add(identifier, Declaration(parents: [parent?.identifier ?? "public.data"]))
            }
        }
        self.identifier = identifier
    }

    public static func types(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
        let found = declared(tag: tag, tagClass: tagClass, conformingTo: supertype)
        return found.isEmpty ? UTType(tag: tag, tagClass: tagClass, conformingTo: supertype).map { [$0] } ?? [] : found
    }

    private static func declared(tag: String, tagClass: UTTagClass, conformingTo supertype: UTType?) -> [UTType] {
        let ids = Registry.shared.withLock { $0.byTag["\(tagClass.rawValue)=\(tag.lowercased())"] ?? [] }
        return ids.map(UTType.init(known:)).filter { type in supertype.map(type.conforms(to:)) ?? true }
    }

    private var declaration: Declaration {
        if let known = Registry.shared.withLock({ $0.types[identifier.lowercased()] }) { return known }
        guard let (tagClass, tag, parent) = Self.dynamicTags(identifier) else { return Declaration() }
        return Declaration(parents: parent.map { [$0] } ?? [], tags: [tagClass: [tag]])
    }

    public var tags: [UTTagClass: [String]] {
        Dictionary(uniqueKeysWithValues: declaration.tags.map { (UTTagClass(rawValue: $0), $1) })
    }
    public var preferredFilenameExtension: String? { declaration.tags["public.filename-extension"]?.first }
    public var preferredMIMEType: String? { declaration.tags["public.mime-type"]?.first }
    public var localizedDescription: String? { declaration.summary }
    public var referenceURL: URL? { declaration.referenceURL }
    public var version: Int? { declaration.version }

    public var isDynamic: Bool { Self.isDynamic(identifier) }
    public var isDeclared: Bool { !isDynamic && Registry.shared.withLock { $0.types[identifier.lowercased()] != nil } }
    public var isPublic: Bool { identifier.lowercased().hasPrefix("public.") }

    public var supertypes: Set<UTType> {
        var found = Set(declaration.parents)
        Registry.shared.withLock { for parent in declaration(in: $0) { found.formUnion($0.supertypes(of: parent)) } }
        return Set(found.map(UTType.init(known:)))
    }
    private func declaration(in registry: borrowing Registry) -> [String] {
        registry.types[identifier.lowercased()]?.parents ?? Self.dynamicTags(identifier).flatMap { $0.2.map { [$0] } } ?? []
    }

    /// A type conforms to itself. A type is not its own supertype or subtype.
    public func conforms(to type: UTType) -> Bool { self == type || isSubtype(of: type) }
    public func isSubtype(of type: UTType) -> Bool { supertypes.contains(type) }
    public func isSupertype(of type: UTType) -> Bool { type.isSubtype(of: self) }

    // Dynamic identifiers hold their tag in hex. Apple's use a private encoding, so the text differs from what
    // an iPhone produces, but it round-trips the same way.
    private static let dynamicPrefix = "dyn.sim."
    private static func isDynamic(_ identifier: String) -> Bool { identifier.lowercased().hasPrefix("dyn.") }
    private static func dynamicIdentifier(tag: String, tagClass: UTTagClass, supertype: UTType?) -> String {
        let text = [tagClass.rawValue, tag, supertype?.identifier ?? ""].joined(separator: "\n")
        return dynamicPrefix + text.utf8.map { String($0 >> 4, radix: 16) + String($0 & 15, radix: 16) }.joined()
    }
    private static func dynamicTags(_ identifier: String) -> (String, String, String?)? {
        guard identifier.hasPrefix(dynamicPrefix) else { return nil }
        let digits = identifier.dropFirst(dynamicPrefix.count).compactMap(\.hexDigitValue)
        let bytes = stride(from: 0, to: digits.count - 1, by: 2).map { UInt8(digits[$0] << 4 | digits[$0 + 1]) }
        let parts = String(decoding: bytes, as: UTF8.self).components(separatedBy: "\n")
        return parts.count == 3 ? (parts[0], parts[1], parts[2].isEmpty ? nil : parts[2]) : nil
    }
}

extension UTType: Hashable {
    public static func == (a: UTType, b: UTType) -> Bool { a.identifier.lowercased() == b.identifier.lowercased() }
    public func hash(into hasher: inout Hasher) { hasher.combine(identifier.lowercased()) }
}

extension UTType: CustomStringConvertible, CustomDebugStringConvertible {
    public var description: String { identifier }
    public var debugDescription: String {
        "<\(identifier) (\(isDynamic ? "dynamic" : isDeclared ? "declared" : "not declared"))>"
    }
}

extension UTType: Codable {
    public init(from decoder: any Decoder) throws {
        identifier = try decoder.singleValueContainer().decode(String.self)
    }
    public func encode(to encoder: any Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(identifier)
    }
}

extension String {
    /// Adds the type's preferred extension, unless the name already has one that fits.
    public func appendingPathExtension(for type: UTType) -> String {
        guard let wanted = extensionToAdd(for: type, current: (self as NSString).pathExtension) else { return self }
        return (self as NSString).appendingPathExtension(wanted) ?? self
    }
}

extension URL {
    public func appendingPathExtension(for type: UTType) -> URL {
        extensionToAdd(for: type, current: pathExtension).map(appendingPathExtension) ?? self
    }
    public mutating func appendPathExtension(for type: UTType) { self = appendingPathExtension(for: type) }
    public func appendingPathComponent(_ partialName: String, conformingTo type: UTType) -> URL {
        appendingPathComponent(partialName.appendingPathExtension(for: type))
    }
    public mutating func appendPathComponent(_ partialName: String, conformingTo type: UTType) {
        self = appendingPathComponent(partialName, conformingTo: type)
    }
}

private func extensionToAdd(for type: UTType, current: String) -> String? {
    if type.tags[.filenameExtension]?.contains(current.lowercased()) == true { return nil }
    return type.preferredFilenameExtension
}

extension UTType {
  /// A folder, a package, or what the name's ending says
  static func ofFile(_ name: String, isFolder: Bool) -> UTType {
    let ending = (name as NSString).pathExtension
    if isFolder { return ending.isEmpty ? .folder : UTType(filenameExtension: ending, conformingTo: .directory).flatMap { $0.isDynamic ? nil : $0 } ?? .folder }
    return ending.isEmpty ? .data : UTType(filenameExtension: ending) ?? .data
  }
}
/// For UIKit's file picker: whether a file with this ending is of a type. A plain folder never is, only one that counts as a file.
@_cdecl("tapsim_file_conforms") public func _tapsimFileConforms(_ ending: UnsafePointer<CChar>, _ isFolder: Bool, _ type: UnsafePointer<CChar>) -> Bool {
  guard let wanted = UTType(String(cString: type)) else { return false }
  let ending = String(cString: ending), own = UTType.ofFile(ending.isEmpty ? "file" : "file." + ending, isFolder: isFolder)
  return !(isFolder && own == .folder) && own.conforms(to: wanted)
}
#if !SIM_OBJC_RUNTIME
extension URLResourceKey {
  /// The value is a UTType.
  public static let contentTypeKey = URLResourceKey(rawValue: "NSURLContentTypeKey")
}
extension URLResourceValues {
  public var contentType: UTType? { name.map { .ofFile($0, isFolder: isDirectory == true) } }
}
#endif
