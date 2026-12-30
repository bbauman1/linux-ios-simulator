import Foundation

// Walking through a text by words, sentences, lines, paragraphs or characters. Foundation on Linux has only lines and paragraphs.
extension NSString.EnumerationOptions {
  public static var byWords: Self { Self(rawValue: 3) }
  public static var bySentences: Self { Self(rawValue: 4) }
  public static var byCaretPositions: Self { Self(rawValue: 5) }
  public static var byDeletionClusters: Self { Self(rawValue: 6) }
  public static var localized: Self { Self(rawValue: 1 << 10) }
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

// How much room there is. An app may use all of it here, since nothing can be purged.
extension URLResourceKey {
  public static let volumeAvailableCapacityForImportantUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForImportantUsageKey"), volumeAvailableCapacityForOpportunisticUsageKey = Self(rawValue: "NSURLVolumeAvailableCapacityForOpportunisticUsageKey")
}
private func room() -> Int64? { ((try? FileManager.default.attributesOfFileSystem(forPath: NSHomeDirectory()))?[.systemFreeSize] as? NSNumber)?.int64Value }
extension URLResourceValues {
  /// The app's files are all on one volume, so the values don't need the address.
  public var volumeAvailableCapacityForImportantUsage: Int64? { room() }
  public var volumeAvailableCapacityForOpportunisticUsage: Int64? { room() }
}
extension StringProtocol {
  /// Linux has this for String only.
  public func applyingTransform(_ transform: StringTransform, reverse: Bool) -> String? { NSString(string: String(self)).applyingTransform(transform, reverse: reverse) }
}
