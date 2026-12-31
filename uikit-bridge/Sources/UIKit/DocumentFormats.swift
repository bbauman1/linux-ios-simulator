import Foundation
import SimObjC
// Attributed strings from HTML, RTF and plain text, and back. The strings are Swift's own, so the generator can't add these to them.

extension NSAttributedString {
    public struct DocumentType: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let plain = DocumentType("NSPlainText"), rtf = DocumentType("NSRTF"), rtfd = DocumentType("NSRTFD"), html = DocumentType("NSHTML")
    }
    public struct DocumentAttributeKey: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let documentType = Self("DocumentType"), characterEncoding = Self("CharacterEncoding"), defaultAttributes = Self("DefaultAttributes"), paperSize = Self("PaperSize"),
            paperMargin = Self("PaperMargin"), viewSize = Self("ViewSize"), viewZoom = Self("ViewZoom"), viewMode = Self("ViewMode"), readOnly = Self("ReadOnly"),
            backgroundColor = Self("BackgroundColor"), hyphenationFactor = Self("HyphenationFactor"), defaultTabInterval = Self("DefaultTabInterval")
    }
    public struct DocumentReadingOptionKey: RawRepresentable, Hashable, Sendable {
        public let rawValue: String
        public init(rawValue: String) { self.rawValue = rawValue }
        public init(_ rawValue: String) { self.rawValue = rawValue }
        public static let documentType = Self("DocumentType"), defaultAttributes = Self("DefaultAttributes"), characterEncoding = Self("CharacterEncoding")
    }
    public convenience init(data: Data, options: [DocumentReadingOptionKey: Any] = [:], documentAttributes: UnsafeMutablePointer<NSDictionary?>? = nil) throws {
        self.init(attributedString: try _readDocument("readFromData:options:documentAttributes:error:", _ns(data), options, documentAttributes))
    }
    public convenience init(url: URL, options: [DocumentReadingOptionKey: Any] = [:], documentAttributes: UnsafeMutablePointer<NSDictionary?>? = nil) throws {
        let source = url.isFileURL ? nil : try Data(contentsOf: url)
        self.init(attributedString: try source.map { try _readDocument("readFromData:options:documentAttributes:error:", _ns($0), options, documentAttributes) }
            ?? _readDocument("readFromURL:options:documentAttributes:error:", _ns(url), options, documentAttributes))
    }
    public func data(from range: NSRange, documentAttributes: [DocumentAttributeKey: Any] = [:]) throws -> Data {
        let o = _ns(self), sel = so_sel("dataFromRange:documentAttributes:error:")
        var e: _P?
        let d = unsafeBitCast(so_lookup(o, nil, sel), to: (@convention(c) (_P, _P, SORange, _P, UnsafeMutablePointer<_P?>) -> _P?).self)(o, sel, SORange(a: range.location, b: range.length), _documentOptions(documentAttributes.map { ($0.rawValue, $1) }), &e)
        guard let d else { throw e.map(_error) ?? NSError(domain: NSCocoaErrorDomain, code: 66062) }
        return _data(d)
    }
}
extension NSMutableAttributedString {
    /// Fonts are chosen while the text is drawn, and attributes stay as the app set them.
    public func fixAttributes(in range: NSRange) {}
    public func read(from data: Data, options: [NSAttributedString.DocumentReadingOptionKey: Any] = [:], documentAttributes: UnsafeMutablePointer<NSDictionary?>? = nil) throws {
        setAttributedString(try NSAttributedString(data: data, options: options, documentAttributes: documentAttributes))
    }
    public func read(from url: URL, options: [NSAttributedString.DocumentReadingOptionKey: Any] = [:], documentAttributes: UnsafeMutablePointer<NSDictionary?>? = nil) throws {
        setAttributedString(try NSAttributedString(url: url, options: options, documentAttributes: documentAttributes))
    }
}
private func _documentOptions(_ list: [(String, Any)]) -> _P {
    let values = Dictionary(uniqueKeysWithValues: list.map { k, v -> (String, Any) in
        switch v {
        case let t as NSAttributedString.DocumentType: return (k, t.rawValue)
        case let e as String.Encoding: return (k, Int(e.rawValue))
        case let n as UInt: return (k, Int(n))
        default: return (k, v)
        }
    })
    return _dict(values, { _ns($0) }, { v in
        if let a = v as? [NSAttributedString.Key: Any] { return _dict(a, { _ns($0.rawValue) }, { _any($0) ?? so_null() }) }
        return _any(v) ?? so_null()
    })
}
private func _readDocument(_ name: String, _ source: _P, _ options: [NSAttributedString.DocumentReadingOptionKey: Any], _ found: UnsafeMutablePointer<NSDictionary?>?) throws -> NSAttributedString {
    let out = so_attributed(_ns("")), sel = so_sel(name)
    var e: _P?, a: _P?
    let ok = unsafeBitCast(so_lookup(out, nil, sel), to: (@convention(c) (_P, _P, _P, _P, UnsafeMutablePointer<_P?>, UnsafeMutablePointer<_P?>) -> UInt8).self)(out, sel, source, _documentOptions(options.map { ($0.rawValue, $1) }), &a, &e)
    guard ok != 0 else { throw e.map(_error) ?? NSError(domain: NSCocoaErrorDomain, code: 259) }
    if let found, let a {
        let d = NSMutableDictionary()
        for (k, v) in _dictFrom(a, { _string($0!) }, { _fromAny($0) ?? NSNull() }) { d[k] = k == "DocumentType" ? NSAttributedString.DocumentType(v as? String ?? "") : v }
        found.pointee = d
    }
    return _attributed(out)
}
