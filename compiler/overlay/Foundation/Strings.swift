// NSString methods that GNUstep doesn't have. String's own versions, in corelibs/NSStringAPI.swift, use them.
extension NSString { public typealias CompareOptions = String.CompareOptions }

extension NSString {
  private var everything: NSRange { NSRange(location: 0, length: Int(length)) }
  public func localizedStandardCompare(_ other: String) -> ComparisonResult {
    compare(other, options: [.caseInsensitive, .numeric, .widthInsensitive], range: everything, locale: Locale.current as NSLocale)
  }
  public func localizedStandardRange(of other: String) -> NSRange {
    range(of: other, options: [.caseInsensitive, .diacriticInsensitive], range: everything, locale: Locale.current)
  }
  public func localizedStandardContains(_ other: String) -> Bool { localizedStandardRange(of: other).length > 0 }
  public func localizedCaseInsensitiveContains(_ other: String) -> Bool {
    range(of: other, options: .caseInsensitive, range: everything, locale: Locale.current).length > 0
  }
  /// Drops the differences that `options` ignore: case, accents and full width letters.
  public func folding(options: NSString.CompareOptions = [], locale: Locale?) -> String {
    var s = self as String
    if options.contains(.widthInsensitive) { s = (s as NSString).precomposedStringWithCompatibilityMapping }
    if options.contains(.diacriticInsensitive) {
      var kept = String.UnicodeScalarView()
      for c in (s as NSString).decomposedStringWithCanonicalMapping.unicodeScalars where c.properties.generalCategory != .nonspacingMark { kept.append(c) }
      s = (String(kept) as NSString).precomposedStringWithCanonicalMapping
    }
    return options.contains(.caseInsensitive) ? s.lowercased() : s
  }
}
