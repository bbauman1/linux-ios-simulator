import CoreGraphics
import Foundation
#if canImport(FoundationXML)
import FoundationXML
#endif

nonisolated(unsafe) public let kCGImageMetadataNamespaceExif: CFString = "http://ns.adobe.com/exif/1.0/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceExifAux: CFString = "http://ns.adobe.com/exif/1.0/aux/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceExifEX: CFString = "http://cipa.jp/exif/1.0/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceDublinCore: CFString = "http://purl.org/dc/elements/1.1/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceIPTCCore: CFString = "http://iptc.org/std/Iptc4xmpCore/1.0/xmlns/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceIPTCExtension: CFString = "http://iptc.org/std/Iptc4xmpExt/2008-02-29/"
nonisolated(unsafe) public let kCGImageMetadataNamespacePhotoshop: CFString = "http://ns.adobe.com/photoshop/1.0/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceTIFF: CFString = "http://ns.adobe.com/tiff/1.0/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceXMPBasic: CFString = "http://ns.adobe.com/xap/1.0/"
nonisolated(unsafe) public let kCGImageMetadataNamespaceXMPRights: CFString = "http://ns.adobe.com/xap/1.0/rights/"
nonisolated(unsafe) public let kCGImageMetadataPrefixExif: CFString = "exif"
nonisolated(unsafe) public let kCGImageMetadataPrefixExifAux: CFString = "aux"
nonisolated(unsafe) public let kCGImageMetadataPrefixExifEX: CFString = "exifEX"
nonisolated(unsafe) public let kCGImageMetadataPrefixDublinCore: CFString = "dc"
nonisolated(unsafe) public let kCGImageMetadataPrefixIPTCCore: CFString = "Iptc4xmpCore"
nonisolated(unsafe) public let kCGImageMetadataPrefixIPTCExtension: CFString = "Iptc4xmpExt"
nonisolated(unsafe) public let kCGImageMetadataPrefixPhotoshop: CFString = "photoshop"
nonisolated(unsafe) public let kCGImageMetadataPrefixTIFF: CFString = "tiff"
nonisolated(unsafe) public let kCGImageMetadataPrefixXMPBasic: CFString = "xmp"
nonisolated(unsafe) public let kCGImageMetadataPrefixXMPRights: CFString = "xmpRights"

private let rdf = "http://www.w3.org/1999/02/22-rdf-syntax-ns#", xmlSpace = "http://www.w3.org/XML/1998/namespace"
/// Prefixes that work without registering them first.
private let knownSpaces: [String: String] = [
    "exif": kCGImageMetadataNamespaceExif as String, "aux": kCGImageMetadataNamespaceExifAux as String, "exifEX": kCGImageMetadataNamespaceExifEX as String, "dc": kCGImageMetadataNamespaceDublinCore as String,
    "Iptc4xmpCore": kCGImageMetadataNamespaceIPTCCore as String, "Iptc4xmpExt": kCGImageMetadataNamespaceIPTCExtension as String, "photoshop": kCGImageMetadataNamespacePhotoshop as String,
    "tiff": kCGImageMetadataNamespaceTIFF as String, "xmp": kCGImageMetadataNamespaceXMPBasic as String, "xmpRights": kCGImageMetadataNamespaceXMPRights as String, "xml": xmlSpace, "rdf": rdf]

/// One tag: words, a list of tags, or a structure with named tags.
public final class CGImageMetadataTag: NSObject, @unchecked Sendable {
    enum Content { case words(String), list([CGImageMetadataTag]), parts([CGImageMetadataTag]) }
    fileprivate(set) var space: String, prefix: String, name: String, type: CGImageMetadataType, content: Content, qualifiers: [CGImageMetadataTag] = []
    init(_ space: String, _ prefix: String, _ name: String, _ type: CGImageMetadataType, _ content: Content) { self.space = space; self.prefix = prefix; self.name = name; self.type = type; self.content = content }
    fileprivate var copied: CGImageMetadataTag {
        let content: Content
        switch self.content {
        case .words: content = self.content
        case .list(let tags): content = .list(tags.map(\.copied))
        case .parts(let tags): content = .parts(tags.map(\.copied))
        }
        let out = CGImageMetadataTag(space, prefix, name, type, content); out.qualifiers = qualifiers.map(\.copied); return out
    }
    fileprivate var children: [CGImageMetadataTag] {
        get { switch content { case .words: []; case .list(let tags), .parts(let tags): tags } }
        set { if case .parts = content { content = .parts(newValue) } else { content = .list(newValue) } }
    }
    fileprivate var language: String? { qualifiers.first { $0.prefix == "xml" && $0.name == "lang" }?.words }
    /// The words of the tag. Of words in several languages, the default ones.
    fileprivate var words: String? {
        switch content {
        case .words(let words): words
        case .list(let tags) where type == .alternateText: (tags.first { $0.language == "x-default" } ?? tags.first)?.words
        default: nil
        }
    }
    fileprivate var value: CFTypeRef {
        switch content {
        case .words(let words): words as NSString
        case .list(let tags): tags as NSArray
        case .parts(let tags): NSDictionary(dictionary: Dictionary(tags.map { ("\($0.prefix):\($0.name)", $0) }, uniquingKeysWith: { $1 }))
        }
    }
    /// Plain values, for the dictionaries of a picture's properties.
    fileprivate var plain: Any {
        switch content {
        case .words(let words): words
        case .list(let tags): words ?? tags.map(\.plain) as NSArray
        case .parts(let tags): Dictionary(tags.map { ($0.name, $0.plain) }) { $1 }
        }
    }
    public override var description: String { "\(prefix):\(name) = \(plain)" }
    public override func isEqual(_ other: Any?) -> Bool { (other as? CGImageMetadataTag).map { space == $0.space && name == $0.name && type == $0.type && "\(plain)" == "\($0.plain)" } ?? false }
    public override var hash: Int { name.hashValue }

    fileprivate static func text(_ value: Any) -> String? {
        if let words = value as? String { return words }
        if let flag = value as? Bool, !(value is NSNumber) { return flag ? "True" : "False" }
        return (value as? NSNumber)?.stringValue ?? (value as? Int).map(String.init) ?? (value as? Double).map { NSNumber(value: $0).stringValue }
    }
    /// A tag out of a string, number, list, dictionary or other tag.
    fileprivate static func made(_ space: String, _ prefix: String, _ name: String, _ type: CGImageMetadataType, _ value: Any) -> CGImageMetadataTag? {
        if let tag = value as? CGImageMetadataTag { let out = tag.copied; out.space = space; out.prefix = prefix; out.name = name; return out }
        let type = type != .default ? type : kinds["\(prefix):\(name)"] ?? (value is NSArray || value is [Any] ? .arrayOrdered : value is NSDictionary || value is [String: Any] ? .structure : .string)
        func item(_ value: Any) -> CGImageMetadataTag? { made(rdf, "rdf", "li", value is NSArray || value is [Any] || value is NSDictionary || value is [String: Any] ? .default : .string, value) }
        switch type {
        case .invalid, .default: return nil
        case .string: return text(value).map { .init(space, prefix, name, .string, .words($0)) }
        case .arrayUnordered, .arrayOrdered, .alternateArray:
            let values = (value as? NSArray).map { $0.map { $0 } } ?? value as? [Any] ?? [value], tags = values.compactMap { ($0 as? CGImageMetadataTag)?.copied ?? item($0) }
            return tags.count == values.count ? .init(space, prefix, name, type, .list(tags)) : nil
        case .alternateText:
            let named: [(String, Any)]
            if let all = value as? NSDictionary { named = all.compactMap { key, value in (key as? String).map { ($0, value) } }.sorted { $0.0 == "x-default" || $1.0 != "x-default" && $0.0 < $1.0 } } else { named = [("x-default", (value as? NSArray)?.firstObject ?? value)] }
            let tags = named.compactMap { language, words in text(words).map { spoken($0, language) } }
            return tags.count == named.count ? .init(space, prefix, name, type, .list(tags)) : nil
        case .structure:
            guard let all = value as? NSDictionary else { return nil }
            let tags = all.compactMap { key, value -> CGImageMetadataTag? in
                guard let key = key as? String else { return nil }
                let parts = key.split(separator: ":", maxSplits: 1).map(String.init), mine = parts.count == 2 ? parts[0] : prefix
                return made(parts.count == 2 ? knownSpaces[mine] ?? space : space, mine, parts.last!, .default, value)
            }
            return tags.count == all.count ? .init(space, prefix, name, type, .parts(tags.sorted { $0.name < $1.name })) : nil
        }
    }
    fileprivate static func spoken(_ words: String, _ language: String) -> CGImageMetadataTag {
        let out = CGImageMetadataTag(rdf, "rdf", "li", .string, .words(words)); out.qualifiers = [CGImageMetadataTag(xmlSpace, "xml", "lang", .string, .words(language))]; return out
    }
}
/// What kind of value the well-known tags hold that aren't plain words.
private let kinds: [String: CGImageMetadataType] = [
    "dc:title": .alternateText, "dc:description": .alternateText, "dc:rights": .alternateText, "xmpRights:UsageTerms": .alternateText, "exif:UserComment": .alternateText,
    "dc:creator": .arrayOrdered, "dc:date": .arrayOrdered, "dc:subject": .arrayUnordered, "dc:contributor": .arrayUnordered, "dc:publisher": .arrayUnordered, "dc:language": .arrayUnordered, "dc:relation": .arrayUnordered, "dc:type": .arrayUnordered,
    "photoshop:SupplementalCategories": .arrayUnordered, "xmpRights:Owner": .arrayUnordered, "xmp:Identifier": .arrayUnordered, "Iptc4xmpCore:Scene": .arrayUnordered, "Iptc4xmpCore:SubjectCode": .arrayUnordered,
    "exif:ISOSpeedRatings": .arrayOrdered, "exif:ComponentsConfiguration": .arrayOrdered, "exif:SubjectArea": .arrayOrdered, "exif:SubjectLocation": .arrayOrdered, "tiff:BitsPerSample": .arrayOrdered, "tiff:WhitePoint": .arrayOrdered,
    "tiff:PrimaryChromaticities": .arrayOrdered, "exifEX:LensSpecification": .arrayOrdered, "exifEX:PhotographicSensitivity": .string]

public class CGImageMetadata: NSObject, @unchecked Sendable {
    fileprivate(set) var tags: [CGImageMetadataTag]
    fileprivate(set) var spaces = knownSpaces
    init(_ tags: [CGImageMetadataTag] = []) { self.tags = tags; super.init(); for tag in tags { note(tag) } }
    /// Remembers the prefixes that a tag uses.
    fileprivate func note(_ tag: CGImageMetadataTag) { if spaces[tag.prefix] == nil { spaces[tag.prefix] = tag.space }; for child in tag.children + tag.qualifiers { note(child) } }
    public override var description: String { tags.map(\.description).joined(separator: "\n") }

    /// A path such as `dc:creator[0]`, `dc:title["en-US"]`, `exif:Flash.exif:Fired` or `dc:title[0]?xml:lang`.
    fileprivate enum Step { case name(String?, String), index(Int), language(String), qualifier(String, String) }
    fileprivate static func steps(_ path: String) -> [Step]? {
        var out: [Step] = [], rest = Substring(path), isQualifier = false
        while let c = rest.first {
            if c == "[" {
                guard let end = rest.firstIndex(of: "]") else { return nil }
                let inside = rest[rest.index(after: rest.startIndex)..<end].trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
                guard !inside.isEmpty else { return nil }
                out.append(Int(inside).map { .index($0) } ?? .language(inside)); rest = rest[rest.index(after: end)...]
                continue
            }
            if c == "." || c == "?" { isQualifier = c == "?"; rest = rest.dropFirst() }
            let word = rest.prefix { !"[.?".contains($0) }, parts = word.split(separator: ":", omittingEmptySubsequences: false).map(String.init)
            guard !word.isEmpty, parts.count <= 2, parts.allSatisfy({ !$0.isEmpty }) else { return nil }
            if isQualifier { guard parts.count == 2 else { return nil }; out.append(.qualifier(parts[0], parts[1])) } else { out.append(.name(parts.count == 2 ? parts[0] : nil, parts.last!)) }
            isQualifier = false; rest = rest.dropFirst(word.count)
        }
        return out.isEmpty ? nil : out
    }
    fileprivate static func child(_ tags: [CGImageMetadataTag], _ step: Step) -> Int? {
        switch step {
        case .name(let prefix, let name): tags.firstIndex { $0.name == name && (prefix == nil || $0.prefix == prefix) }
        case .index(let i): tags.indices.contains(i) ? i : nil
        case .language(let language): tags.firstIndex { $0.language?.lowercased() == language.lowercased() }
        case .qualifier(let prefix, let name): tags.firstIndex { $0.name == name && $0.prefix == prefix }
        }
    }
    fileprivate func tag(_ parent: CGImageMetadataTag?, _ path: String) -> CGImageMetadataTag? {
        guard let steps = Self.steps(path) else { return nil }
        var here = parent
        for step in steps {
            let tags: [CGImageMetadataTag]
            if case .qualifier = step { tags = here?.qualifiers ?? [] } else { tags = here.map(\.children) ?? self.tags }
            if here == nil { guard case .name(.some, _) = step else { return nil } }
            guard let i = Self.child(tags, step) else { return nil }
            here = tags[i]
        }
        return here
    }
    /// Puts `make`'s tag at a path, or takes away what is there if `make` is nil. Lists and structures on the way are made.
    fileprivate func put(_ parent: CGImageMetadataTag?, _ path: String, _ make: ((_ space: String, _ prefix: String, _ name: String) -> CGImageMetadataTag?)?) -> Bool {
        guard let steps = Self.steps(path) else { return false }
        func change(_ tags: inout [CGImageMetadataTag], _ at: Int, _ owner: CGImageMetadataTag?) -> Bool {
            let step = steps[at], found = Self.child(tags, step), isLast = at == steps.count - 1
            var space = rdf, prefix = "rdf", name = "li"
            switch step {
            case .name(let given, let word), .qualifier(let given as String?, let word):
                guard let mine = given ?? owner?.prefix, let known = spaces[mine] else { return false }
                (space, prefix, name) = (known, mine, word)
            case .index(let i): guard found != nil || i == tags.count && make != nil else { return false }
            case .language: break
            }
            if isLast {
                guard let make else { if let found { tags.remove(at: found) }; return found != nil }
                guard let new = make(space, prefix, name) else { return false }
                if case .language(let language) = step { new.qualifiers = CGImageMetadataTag.spoken("", language).qualifiers }
                if let found { tags[found] = new } else { tags.append(new) }
                return true
            }
            let next = steps[at + 1]
            let tag: CGImageMetadataTag
            if let found { tag = tags[found] } else {
                guard make != nil else { return false }
                switch next {
                case .index: tag = CGImageMetadataTag(space, prefix, name, kinds["\(prefix):\(name)"] ?? .arrayOrdered, .list([]))
                case .language: tag = CGImageMetadataTag(space, prefix, name, .alternateText, .list([]))
                case .name: tag = CGImageMetadataTag(space, prefix, name, .structure, .parts([]))
                case .qualifier: return false
                }
            }
            if case .qualifier = next { return change(&tag.qualifiers, at + 1, tag) }
            if case .words = tag.content { return false }
            guard change(&tag.children, at + 1, tag) else { return false }
            if found == nil { tags.append(tag) }
            return true
        }
        if let parent {
            if case .qualifier = steps[0] { return change(&parent.qualifiers, 0, parent) }
            if case .words = parent.content { return false }
            return change(&parent.children, 0, parent)
        }
        guard case .name(.some, _) = steps[0] else { return false }
        return change(&tags, 0, nil)
    }
}
public final class CGMutableImageMetadata: CGImageMetadata, @unchecked Sendable {
    /// Paths that were set to nothing: merging this into a picture takes those tags away.
    fileprivate(set) var removed: Set<String> = []
}

public func CGImageMetadataCreateMutable() -> CGMutableImageMetadata { CGMutableImageMetadata() }
public func CGImageMetadataCreateMutableCopy(_ metadata: CGImageMetadata) -> CGMutableImageMetadata? {
    let out = CGMutableImageMetadata(metadata.tags.map(\.copied)); out.spaces = metadata.spaces; out.removed = (metadata as? CGMutableImageMetadata)?.removed ?? []; return out
}
public func CGImageMetadataCreateFromXMPData(_ data: CFData) -> CGImageMetadata? { XMP.parse(data as Data).map(CGImageMetadata.init) }
public func CGImageMetadataCreateXMPData(_ metadata: CGImageMetadata, _ options: CFDictionary?) -> CFData? { XMP.write(metadata.tags) as NSData }
public func CGImageMetadataCopyTags(_ metadata: CGImageMetadata) -> CFArray? { metadata.tags.isEmpty ? nil : metadata.tags as NSArray }
public func CGImageMetadataCopyTagWithPath(_ metadata: CGImageMetadata, _ parent: CGImageMetadataTag?, _ path: CFString) -> CGImageMetadataTag? { metadata.tag(parent, path as String) }
public func CGImageMetadataCopyStringValueWithPath(_ metadata: CGImageMetadata, _ parent: CGImageMetadataTag?, _ path: CFString) -> CFString? { metadata.tag(parent, path as String)?.words.map { $0 as NSString } }
@discardableResult public func CGImageMetadataRegisterNamespaceForPrefix(_ metadata: CGMutableImageMetadata, _ space: CFString, _ prefix: CFString, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool {
    let space = space as String, prefix = prefix as String
    guard !space.isEmpty, !prefix.isEmpty else { return false }
    // One prefix stands for one namespace, and the other way around.
    if let known = metadata.spaces[prefix] { return known == space }
    guard !metadata.spaces.values.contains(space) else { return false }
    metadata.spaces[prefix] = space; return true
}
@discardableResult public func CGImageMetadataSetValueWithPath(_ metadata: CGMutableImageMetadata, _ parent: CGImageMetadataTag?, _ path: CFString, _ value: CFTypeRef) -> Bool {
    let path = path as String
    if value is NSNull {
        guard CGImageMetadata.steps(path) != nil else { return false }
        _ = metadata.put(parent, path, nil); if parent == nil { metadata.removed.insert(path) }
        return true
    }
    return metadata.put(parent, path) { CGImageMetadataTag.made($0, $1, $2, .default, value) }
}
@discardableResult public func CGImageMetadataSetTagWithPath(_ metadata: CGMutableImageMetadata, _ parent: CGImageMetadataTag?, _ path: CFString, _ tag: CGImageMetadataTag) -> Bool {
    if metadata.spaces[tag.prefix] == nil { metadata.note(tag) }
    return metadata.put(parent, path as String) { _, _, _ in tag.copied }
}
@discardableResult public func CGImageMetadataRemoveTagWithPath(_ metadata: CGMutableImageMetadata, _ parent: CGImageMetadataTag?, _ path: CFString) -> Bool { metadata.put(parent, path as String, nil) }
/// Calls `block` with every tag and its path until it returns false. Without a root path, these are the tags at the top.
public func CGImageMetadataEnumerateTagsUsingBlock(_ metadata: CGImageMetadata, _ root: CFString?, _ options: CFDictionary?, _ block: (CFString, CGImageMetadataTag) -> Bool) {
    let isDeep = (options?.object(forKey: kCGImageMetadataEnumerateRecursively) as? NSNumber)?.boolValue ?? (options?.object(forKey: kCGImageMetadataEnumerateRecursively) as? Bool) ?? false
    func each(_ tags: [CGImageMetadataTag], _ path: String, _ owner: CGImageMetadataTag?) -> Bool {
        for (i, tag) in tags.enumerated() {
            let name = "\(tag.prefix):\(tag.name)", mine: String
            if case .list? = owner?.content { mine = path + (owner?.type == .alternateText ? "[\(tag.language ?? "x-default")]" : "[\(i)]") } else { mine = owner == nil ? name : path + "." + name }
            guard block(mine as NSString, tag), !isDeep || each(tag.children, mine, tag) else { return false }
        }
        return true
    }
    guard let root = root as String?, !root.isEmpty else { _ = each(metadata.tags, "", nil); return }
    if let tag = metadata.tag(nil, root) { _ = each(tag.children, root, tag) }
}

public func CGImageMetadataTagCreate(_ space: CFString, _ prefix: CFString?, _ name: CFString, _ type: CGImageMetadataType, _ value: CFTypeRef) -> CGImageMetadataTag? {
    let prefix = prefix as String? ?? knownSpaces.first { $0.value == space as String }?.key
    return prefix.flatMap { .made(space as String, $0, name as String, type, value) }
}
public func CGImageMetadataTagCopyNamespace(_ tag: CGImageMetadataTag) -> CFString? { tag.space as NSString }
public func CGImageMetadataTagCopyPrefix(_ tag: CGImageMetadataTag) -> CFString? { tag.prefix as NSString }
public func CGImageMetadataTagCopyName(_ tag: CGImageMetadataTag) -> CFString? { tag.name as NSString }
public func CGImageMetadataTagCopyValue(_ tag: CGImageMetadataTag) -> CFTypeRef? { tag.value }
public func CGImageMetadataTagGetType(_ tag: CGImageMetadataTag) -> CGImageMetadataType { tag.type }
public func CGImageMetadataTagCopyQualifiers(_ tag: CGImageMetadataTag) -> CFArray? { tag.qualifiers.isEmpty ? nil : tag.qualifiers as NSArray }

// MARK: - Properties and tags

/// The same facts in both worlds: "{GPS}" "Latitude" is `exif:GPSLatitude`.
enum Match {
    private static let press: [String: String] = ["ObjectName": "dc:title", "Keywords": "dc:subject", "Byline": "dc:creator", "Caption/Abstract": "dc:description", "CopyrightNotice": "dc:rights", "BylineTitle": "photoshop:AuthorsPosition",
        "City": "photoshop:City", "Province/State": "photoshop:State", "Country/PrimaryLocationName": "photoshop:Country", "Country/PrimaryLocationCode": "Iptc4xmpCore:CountryCode", "SubLocation": "Iptc4xmpCore:Location",
        "Headline": "photoshop:Headline", "Credit": "photoshop:Credit", "Source": "photoshop:Source", "SpecialInstructions": "photoshop:Instructions", "Category": "photoshop:Category", "SupplementalCategory": "photoshop:SupplementalCategories",
        "Urgency": "photoshop:Urgency", "Writer/Editor": "photoshop:CaptionWriter", "OriginalTransmissionReference": "photoshop:TransmissionReference", "StarRating": "xmp:Rating", "Scene": "Iptc4xmpCore:Scene",
        "SubjectReference": "Iptc4xmpCore:SubjectCode", "RightsUsageTerms": "xmpRights:UsageTerms", "CreatorContactInfo": "Iptc4xmpCore:CreatorContactInfo", "ImageOrientation": "Iptc4xmpCore:ImageOrientation"]
    private static let pressBack = Dictionary(press.map { ($1, $0) }) { a, _ in a }
    private static let newer: Set<String> = ["CameraOwnerName", "BodySerialNumber", "LensSpecification", "LensMake", "LensModel", "LensSerialNumber", "SensitivityType", "StandardOutputSensitivity", "RecommendedExposureIndex", "ISOSpeed",
        "ISOSpeedLatitudeyyy", "ISOSpeedLatitudezzz", "Gamma", "CompositeImage", "OffsetTime", "OffsetTimeOriginal", "OffsetTimeDigitized"]
    private static let sides: Set<String> = ["LatitudeRef", "LongitudeRef", "DestLatitudeRef", "DestLongitudeRef"]

    static func path(_ group: String, _ key: String) -> String? {
        switch group {
        case "{TIFF}": "tiff:\(key)"
        case "{Exif}": newer.contains(key) ? "exifEX:\(key)" : "exif:\(key)"
        case "{ExifAux}": "aux:\(key)"
        case "{GPS}": key == "GPSVersion" ? "exif:GPSVersionID" : sides.contains(key) ? nil : "exif:GPS\(key)"
        case "{IPTC}": press[key]
        case "": key == "Orientation" ? "tiff:Orientation" : nil
        default: nil
        }
    }
    static func isLocation(_ tag: CGImageMetadataTag) -> Bool { tag.prefix == "exif" && tag.name.hasPrefix("GPS") }

    /// Tags for the dictionaries of properties.
    static func tags(_ groups: [String: [String: Any]]) -> [CGImageMetadataTag] {
        ["{TIFF}", "{Exif}", "{ExifAux}", "{GPS}", "{IPTC}"].flatMap { group -> [CGImageMetadataTag] in
            let values = groups[group] ?? [:]
            return values.sorted { $0.key < $1.key }.compactMap { key, value in path(group, key).flatMap { tag($0, group, key, value, values) } }
        }
    }
    static func tag(_ path: String, _ group: String, _ key: String, _ value: Any, _ around: [String: Any] = [:]) -> CGImageMetadataTag? {
        let parts = path.split(separator: ":").map(String.init)
        guard parts.count == 2, let space = knownSpaces[parts[0]] else { return nil }
        let kind = (group == "{GPS}" ? Exif.gps : group == "{TIFF}" ? Exif.tiff : Exif.exif).values.first { $0.0 == key }?.1
        func ratio(_ value: Any) -> Any { Exif.double(value).map { let (a, b) = Exif.fraction($0); return "\(a)/\(b)" } ?? value }
        var out = value
        switch kind {
        case .fraction?, .signedFraction?: out = (value as? NSArray)?.map(ratio) ?? ratio(value)
        case .angle?:
            guard let degrees = Exif.double(value).map(abs) else { break }
            let side = around[key + "Ref"] as? String ?? (key.hasSuffix("Latitude") ? "N" : "E"), minutes = (degrees - degrees.rounded(.down)) * 60
            out = "\(Int(degrees)),\(String(format: "%.6f", minutes).replacingOccurrences(of: "0+$", with: "", options: .regularExpression).replacingOccurrences(of: "\\.$", with: ".0", options: .regularExpression))\(side)"
        case .version?: out = (value as? NSArray)?.map { "\($0)" }.joined(separator: ".") ?? value
        default: break
        }
        return .made(space, parts[0], parts[1], .default, out)
    }
    /// Puts a tag into the dictionaries. Returns false if they have no place for it.
    static func add(_ tag: CGImageMetadataTag, to groups: inout [String: [String: Any]]) -> Bool {
        func value(_ kind: Exif.Kind) -> Any? {
            func number(_ words: String) -> Any? {
                let parts = words.split(separator: "/").compactMap { Double($0) }
                if parts.count == 2 { return parts[1] == 0 ? nil : parts[0] / parts[1] }
                return Int(words) ?? Double(words)
            }
            switch kind {
            case .text, .comment, .version, .time: return tag.words
            case .angle: return nil
            default: return (tag.plain as? NSArray)?.compactMap { ($0 as? String).flatMap(number) } as NSArray? ?? tag.words.flatMap(number)
            }
        }
        if tag.prefix == "tiff", let kind = Exif.tiff.values.first(where: { $0.0 == tag.name })?.1, let value = value(kind) { groups["{TIFF}", default: [:]][tag.name] = value; return true }
        if isLocation(tag) {
            let name = tag.name == "GPSVersionID" ? "GPSVersion" : String(tag.name.dropFirst(3))
            if sides.contains(name) { groups["{GPS}", default: [:]][name] = tag.words; return true }
            guard let kind = Exif.gps.values.first(where: { $0.0 == name })?.1 else { return false }
            if case .angle = kind {
                // "51,30.0N" or "51,30,0N"
                guard let words = tag.words, let side = words.last, "NSEW".contains(side.uppercased()) else { return false }
                let parts = words.dropLast().split(separator: ",").compactMap { Double($0) }
                guard !parts.isEmpty else { return false }
                groups["{GPS}", default: [:]][name] = parts.enumerated().reduce(0) { $0 + $1.element / [1, 60, 3600][min($1.offset, 2)] }
                groups["{GPS}", default: [:]][name + "Ref"] = side.uppercased(); return true
            }
            guard let value = value(kind) else { return false }
            groups["{GPS}", default: [:]][name] = value; return true
        }
        if tag.prefix == "exif" || tag.prefix == "exifEX", let kind = Exif.exif.values.first(where: { $0.0 == tag.name })?.1, let value = value(kind) { groups["{Exif}", default: [:]][tag.name] = value; return true }
        if tag.prefix == "aux" { groups["{ExifAux}", default: [:]][tag.name] = tag.plain; return true }
        if let key = pressBack["\(tag.prefix):\(tag.name)"] { groups["{IPTC}", default: [:]][key] = tag.words.flatMap { key == "StarRating" ? Int($0) : nil } ?? tag.plain }
        return false
    }
}
public func CGImageMetadataCopyTagMatchingImageProperty(_ metadata: CGImageMetadata, _ group: CFString, _ key: CFString) -> CGImageMetadataTag? { Match.path(group as String, key as String).flatMap { metadata.tag(nil, $0) } }
@discardableResult public func CGImageMetadataSetValueMatchingImageProperty(_ metadata: CGMutableImageMetadata, _ group: CFString, _ key: CFString, _ value: CFTypeRef) -> Bool {
    guard let path = Match.path(group as String, key as String) else { return false }
    if value is NSNull { return CGImageMetadataSetValueWithPath(metadata, nil, path as NSString, value) }
    return metadata.put(nil, path) { _, _, _ in Match.tag(path, group as String, key as String, value) }
}

extension Facts {
    /// The tags of a file: those of its XMP, and those that say what its Exif block says.
    var metadata: CGImageMetadata {
        let own = Match.tags(groups), names = Set(own.map { "\($0.prefix):\($0.name)" })
        return CGImageMetadata(own + tags.filter { !names.contains("\($0.prefix):\($0.name)") }.map(\.copied))
    }
    /// The dictionaries of a file, with what only its XMP says.
    var properties: [String: [String: Any]] {
        var out: [String: [String: Any]] = [:]
        for tag in tags { _ = Match.add(tag, to: &out) }
        return out.merging(groups) { $0.merging($1) { $1 } }
    }
    /// Facts to write. Every tag is written once: in the Exif block if that has a place for it, or else as XMP.
    init(properties: [String: [String: Any]], metadata: [CGImageMetadataTag]) {
        self.init(); groups = properties
        var later: [String: [String: Any]] = [:]
        tags = metadata.filter { !Match.add($0, to: &later) }.map(\.copied)
        groups.merge(later) { $0.merging($1) { mine, _ in mine } }
        for (key, value) in properties["{IPTC}"] ?? [:] {
            guard let path = Match.path("{IPTC}", key), let tag = Match.tag(path, "{IPTC}", key, value) else { continue }
            tags.removeAll { "\($0.prefix):\($0.name)" == path }; tags.append(tag)
        }
        for (key, value) in properties["{ExifAux}"] ?? [:] { if let tag = Match.tag("aux:\(key)", "{ExifAux}", key, value) { tags.append(tag) } }
    }
    mutating func remove(_ path: String) {
        let name = path.split(whereSeparator: { "[.?".contains($0) }).first.map(String.init) ?? path
        if name == path { tags.removeAll { "\($0.prefix):\($0.name)" == path } } else { let all = CGImageMetadata(tags); _ = all.put(nil, path, nil); tags = all.tags }
        for (group, values) in groups { for key in values.keys where Match.path(group, key) == path { groups[group]?[key] = nil; if group == "{GPS}" { groups[group]?[key + "Ref"] = nil } } }
        groups = groups.filter { !$0.value.isEmpty }
    }
    mutating func removeLocation() { groups["{GPS}"] = nil; tags.removeAll(where: Match.isLocation) }
}

// MARK: - XMP

enum XMP {
    private final class Element {
        let name: String, attributes: [String: String]; var children: [Element] = [], words = ""
        init(_ name: String, _ attributes: [String: String]) { self.name = name; self.attributes = attributes }
    }
    private final class Reader: NSObject, XMLParserDelegate {
        var stack: [Element] = [], root: Element?, spaces = knownSpaces
        func parser(_ parser: XMLParser, didStartElement name: String, namespaceURI: String?, qualifiedName: String?, attributes: [String: String]) {
            let element = Element(name, attributes)
            for (key, value) in attributes where key.hasPrefix("xmlns:") { spaces[String(key.dropFirst(6))] = value }
            stack.last?.children.append(element); if root == nil { root = element }
            stack.append(element)
        }
        func parser(_ parser: XMLParser, foundCharacters words: String) { stack.last?.words += words }
        func parser(_ parser: XMLParser, didEndElement: String, namespaceURI: String?, qualifiedName: String?) { stack.removeLast() }
    }
    static func read(_ data: Data) -> [CGImageMetadataTag] { parse(data) ?? [] }
    static func parse(_ data: Data) -> [CGImageMetadataTag]? {
        // Packets are padded with spaces, and some end in zeros.
        let reader = Reader(), parser = XMLParser(data: Data(data.prefix { $0 != 0 }))
        parser.delegate = reader
        guard parser.parse(), let root = reader.root else { return nil }
        func names(_ name: String) -> (String, String, String)? {
            let parts = name.split(separator: ":", maxSplits: 1).map(String.init)
            return parts.count == 2 ? reader.spaces[parts[0]].map { ($0, parts[0], parts[1]) } : nil
        }
        func isRDF(_ element: Element, _ name: String) -> Bool { names(element.name).map { $0.0 == rdf && $0.2 == name } ?? false }
        /// Attributes that are tags in short form.
        func short(_ element: Element) -> [CGImageMetadataTag] {
            element.attributes.sorted { $0.key < $1.key }.compactMap { key, value in
                guard !key.hasPrefix("xmlns"), let (space, prefix, name) = names(key), space != rdf, space != xmlSpace else { return nil }
                return CGImageMetadataTag(space, prefix, name, .string, .words(value))
            }
        }
        func tag(_ element: Element) -> CGImageMetadataTag? {
            guard let (space, prefix, name) = names(element.name) else { return nil }
            let out = CGImageMetadataTag(space, prefix, name, .string, .words(""))
            if let language = element.attributes["xml:lang"] { out.qualifiers.append(CGImageMetadataTag(xmlSpace, "xml", "lang", .string, .words(language))) }
            let inner = element.children.first.flatMap { isRDF($0, "Description") ? $0 : nil }, parts = short(inner ?? element) + (inner ?? element).children.compactMap(tag)
            if let list = element.children.first, isRDF(list, "Bag") || isRDF(list, "Seq") || isRDF(list, "Alt") {
                let tags = list.children.compactMap(tag)
                out.type = isRDF(list, "Bag") ? .arrayUnordered : isRDF(list, "Seq") ? .arrayOrdered : !tags.isEmpty && tags.allSatisfy { $0.language != nil } ? .alternateText : .alternateArray
                out.content = .list(tags)
            } else if let value = (inner ?? element).children.first(where: { isRDF($0, "value") }).flatMap(tag) {
                // A value with remarks about it.
                out.type = value.type; out.content = value.content; out.qualifiers += parts.filter { $0.space != rdf }
            } else if inner != nil || !parts.isEmpty || element.attributes["rdf:parseType"] == "Resource" {
                out.type = .structure; out.content = .parts(parts)
            } else { out.content = .words(element.attributes["rdf:resource"] ?? element.words) }
            return out
        }
        var tags: [CGImageMetadataTag] = [], isFound = false
        func search(_ element: Element) {
            if isRDF(element, "RDF") { isFound = true; for d in element.children where isRDF(d, "Description") { tags += short(d) + d.children.compactMap(tag) }; return }
            element.children.forEach(search)
        }
        search(root)
        return isFound ? tags : nil
    }

    static func write(_ tags: [CGImageMetadataTag]) -> Data {
        func safe(_ words: String) -> String { words.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;").replacingOccurrences(of: ">", with: "&gt;").replacingOccurrences(of: "\"", with: "&quot;") }
        var spaces: [String: String] = [:]
        func note(_ tag: CGImageMetadataTag) { if tag.prefix != "xml", tag.prefix != "rdf" { spaces[tag.prefix] = tag.space }; for child in tag.children + tag.qualifiers { note(child) } }
        tags.forEach(note)
        func text(_ tag: CGImageMetadataTag, _ indent: String) -> String {
            let name = "\(tag.prefix):\(tag.name)", language = tag.language.map { " xml:lang=\"\(safe($0))\"" } ?? "", deeper = indent + "   "
            let remarks = tag.qualifiers.filter { $0.prefix != "xml" }
            func body(_ name: String, _ language: String, _ indent: String) -> String {
                let deeper = indent + "   "
                switch tag.content {
                case .words(let words): return "\(indent)<\(name)\(language)>\(safe(words))</\(name)>\n"
                case .parts(let parts): return "\(indent)<\(name)\(language) rdf:parseType=\"Resource\">\n" + parts.map { text($0, deeper) }.joined() + "\(indent)</\(name)>\n"
                case .list(let items):
                    let kind = tag.type == .arrayUnordered ? "Bag" : tag.type == .arrayOrdered ? "Seq" : "Alt"
                    return "\(indent)<\(name)\(language)>\n\(deeper)<rdf:\(kind)>\n" + items.map { item -> String in let item = item.copied; item.prefix = "rdf"; item.name = "li"; return text(item, deeper + "   ") }.joined() + "\(deeper)</rdf:\(kind)>\n\(indent)</\(name)>\n"
                }
            }
            if remarks.isEmpty { return body(name, language, indent) }
            return "\(indent)<\(name)\(language) rdf:parseType=\"Resource\">\n" + body("rdf:value", "", deeper) + remarks.map { text($0, deeper) }.joined() + "\(indent)</\(name)>\n"
        }
        let names = spaces.sorted { $0.key < $1.key }.map { "\n            xmlns:\($0.key)=\"\(safe($0.value))\"" }.joined()
        return Data(("<?xpacket begin=\"\u{feff}\" id=\"W5M0MpCehiHzreSzNTczkc9d\"?>\n<x:xmpmeta xmlns:x=\"adobe:ns:meta/\">\n   <rdf:RDF xmlns:rdf=\"\(rdf)\">\n      <rdf:Description rdf:about=\"\"\(names)>\n"
            + tags.map { text($0, "         ") }.joined() + "      </rdf:Description>\n   </rdf:RDF>\n</x:xmpmeta>\n<?xpacket end=\"w\"?>").utf8)
    }
}

extension CGImageMetadata: _CFTyped { public static var _cfTypeID: CFTypeID { 311 } }
extension CGImageMetadataTag: _CFTyped { public static var _cfTypeID: CFTypeID { 312 } }
public func CGImageMetadataGetTypeID() -> CFTypeID { 311 }
public func CGImageMetadataTagGetTypeID() -> CFTypeID { 312 }
