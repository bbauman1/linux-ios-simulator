import Foundation

// Walking through a text by words, sentences, lines, paragraphs or characters. Foundation on Linux has only lines and paragraphs.
extension NSString.EnumerationOptions {
  public static var byWords: Self { Self(rawValue: 3) }
  public static var bySentences: Self { Self(rawValue: 4) }
  public static var byCaretPositions: Self { Self(rawValue: 5) }
  public static var byDeletionClusters: Self { Self(rawValue: 6) }
}
/// The parts of a text inside `range`, each with the white space or line end that belongs to it
private func parts(_ text: Substring, _ options: NSString.EnumerationOptions) -> [(part: Range<String.Index>, whole: Range<String.Index>)] {
  var out: [(part: Range<String.Index>, whole: Range<String.Index>)] = []
  switch options.rawValue & 0xFF {
  case 0, 1:
    let ends: Set<Character> = options.rawValue & 0xFF == 0 ? ["\n", "\r", "\r\n", "\u{85}", "\u{2028}", "\u{2029}"] : ["\n", "\r", "\r\n", "\u{2029}"]
    var at = text.startIndex; while at < text.endIndex { let end = text[at...].firstIndex { ends.contains($0) } ?? text.endIndex, next = end < text.endIndex ? text.index(after: end) : end; out.append((at..<end, at..<next)); at = next }
  case 3:
    for (range, kind) in _textBreaks(text, words: true) { if kind == .between { if let last = out.indices.last { out[last].whole = out[last].whole.lowerBound..<range.upperBound } else { out.append((range.lowerBound..<range.lowerBound, range)) } } else if out.count == 1, out[0].part.isEmpty { out[0] = (range, out[0].whole.lowerBound..<range.upperBound) } else { out.append((range, range)) } }
    out.removeAll { $0.part.isEmpty }
  case 4: for (range, _) in _textBreaks(text, words: false) { out.append((range, range)) }
  default: var at = text.startIndex; while at < text.endIndex { let next = text.index(after: at); out.append((at..<next, at..<next)); at = next }
  }
  return options.contains(.reverse) ? out.reversed() : out
}
private func walk(_ text: Substring, _ options: NSString.EnumerationOptions, _ body: (String?, Range<String.Index>, Range<String.Index>, inout Bool) -> Void) {
  var stop = false; for (part, whole) in parts(text, options) { body(options.contains(.substringNotRequired) ? nil : String(text[part]), part, whole, &stop); if stop { return } }
}
extension String {
  public func enumerateSubstrings<R: RangeExpression>(in range: R, options: NSString.EnumerationOptions = [], _ body: @escaping (String?, Range<String.Index>, Range<String.Index>, inout Bool) -> Void) where R.Bound == String.Index { walk(self[range.relative(to: self)], options, body) }
}
extension Substring {
  public func enumerateSubstrings<R: RangeExpression>(in range: R, options: NSString.EnumerationOptions = [], _ body: @escaping (String?, Range<String.Index>, Range<String.Index>, inout Bool) -> Void) where R.Bound == String.Index { walk(self[range.relative(to: self)], options, body) }
}
extension NSString {
  @_silgen_name("tapsim_string_enumerate") public func _enumerate(_ range: NSRange, _ options: EnumerationOptions, _ block: (String?, NSRange, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    let text = String._unconditionallyBridgeFromObjectiveC(self); guard let range = Range(range, in: text) else { return }
    walk(text[range], options) { part, a, b, stop in var end = ObjCBool(false); block(part, NSRange(a, in: text), NSRange(b, in: text), &end); stop = end.boolValue }
  }
}

// MARK: Which encoding is it?
public struct StringEncodingDetectionOptionsKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let suggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionSuggestedEncodingsKey"), disallowedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionDisallowedEncodingsKey")
  public static let useOnlySuggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionUseOnlySuggestedEncodingsKey"), allowLossyKey = Self(rawValue: "NSStringEncodingDetectionAllowLossyKey")
  public static let fromWindowsKey = Self(rawValue: "NSStringEncodingDetectionFromWindowsKey"), lossySubstitutionKey = Self(rawValue: "NSStringEncodingDetectionLossySubstitutionKey"), likelyLanguageKey = Self(rawValue: "NSStringEncodingDetectionLikelyLanguageKey")
}
extension NSString {
  /// The first encoding that fits: by its byte order mark, the ones that the app suggests, UTF-8, UTF-16 without a mark, and then one that always does.
  /// Apple weighs up what the text looks like, also by language. Here that decides nothing.
  public class func stringEncoding(for data: Data, encodingOptions: [StringEncodingDetectionOptionsKey: Any]? = nil, convertedString: UnsafeMutablePointer<NSString?>?, usedLossyConversion: UnsafeMutablePointer<ObjCBool>?) -> UInt {
    let o = encodingOptions ?? [:]
    func list(_ k: StringEncodingDetectionOptionsKey) -> [String.Encoding] { ((o[k] as? [UInt]) ?? (o[k] as? [NSNumber])?.map(\.uintValue) ?? []).map(String.Encoding.init(rawValue:)) }
    func flag(_ k: StringEncodingDetectionOptionsKey) -> Bool { (o[k] as? Bool) ?? (o[k] as? NSNumber)?.boolValue ?? false }
    let start = [UInt8](data.prefix(4)), never = list(.disallowedEncodingsKey); var tries: [String.Encoding] = []
    if start.starts(with: [0xEF, 0xBB, 0xBF]) { tries.append(.utf8) } else if start.starts(with: [0xFF, 0xFE, 0, 0]) || start.starts(with: [0, 0, 0xFE, 0xFF]) { tries.append(.utf32) } else if start.starts(with: [0xFF, 0xFE]) || start.starts(with: [0xFE, 0xFF]) { tries.append(.utf16) }
    tries += list(.suggestedEncodingsKey)
    if !flag(.useOnlySuggestedEncodingsKey) {
      if start.count > 1, start[1] == 0, start[0] != 0 { tries.append(.utf16LittleEndian) } else if start.count > 1, start[0] == 0, start[1] != 0 { tries.append(.utf16BigEndian) }
      tries += [.utf8, .windowsCP1252, .isoLatin1]
    }
    usedLossyConversion?.pointee = false
    for e in tries where !never.contains(e) { if let text = String(data: data, encoding: e) { convertedString?.pointee = (text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text) as NSString; return e.rawValue } }
    guard (o[.allowLossyKey] as? Bool) ?? (o[.allowLossyKey] as? NSNumber)?.boolValue ?? true, !never.contains(.utf8) else { convertedString?.pointee = nil; return 0 }
    var text = String(decoding: data, as: UTF8.self); if let other = o[.lossySubstitutionKey] as? String { text = text.replacingOccurrences(of: "\u{FFFD}", with: other) }
    convertedString?.pointee = text as NSString; usedLossyConversion?.pointee = true; return String.Encoding.utf8.rawValue
  }
}
// Apple's take an NSString as well
extension NSString { public convenience init(string: NSString) { self.init(string: string as String) } }
extension NSMutableString { public convenience init(string: NSString, _simMutable: Void = ()) { self.init(string: string as String) } }
