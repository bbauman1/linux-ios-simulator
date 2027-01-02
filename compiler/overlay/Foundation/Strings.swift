@_spi(SwiftCorelibsFoundation) import FoundationEssentials

// NSString methods that GNUstep doesn't have. String's own versions, in corelibs/NSStringAPI.swift, use them.
extension NSString { public typealias CompareOptions = String.CompareOptions }

extension NSString {
  private var everything: NSRange { NSRange(location: 0, length: Int(length)) }
  @objc(localizedStandardCompare:) public func localizedStandardCompare(_ other: String) -> ComparisonResult {
    compare(other, options: [.caseInsensitive, .numeric, .widthInsensitive], range: everything, locale: Locale.current as NSLocale)
  }
  @objc(localizedStandardRangeOfString:) public func localizedStandardRange(of other: String) -> NSRange {
    foldedRange(of: other, options: [.caseInsensitive, .diacriticInsensitive], range: everything)
  }
  @objc(localizedStandardContainsString:) public func localizedStandardContains(_ other: String) -> Bool { localizedStandardRange(of: other).length > 0 }
  @objc(localizedCaseInsensitiveContainsString:) public func localizedCaseInsensitiveContains(_ other: String) -> Bool {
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

extension String.CompareOptions {
  /// Differences that GNUstep's own search and comparison don't know how to ignore.
  var needsFolding: Bool { !isDisjoint(with: [.diacriticInsensitive, .widthInsensitive]) && !contains(.regularExpression) }
}
extension NSString {
  /// Searches character by character in folded text, and answers with the place in the original.
  func foldedRange(of other: String, options: NSString.CompareOptions, range: NSRange) -> NSRange {
    let wanted = Array((other as NSString).folding(options: options, locale: nil).utf16)
    var text: [UInt16] = [], starts: [Int] = [], ends: [Int] = [], at = range.location
    for c in substring(with: range) {
      let length = c.utf16.count
      for unit in (String(c) as NSString).folding(options: options, locale: nil).utf16 { text.append(unit); starts.append(at); ends.append(at + length) }
      at += length
    }
    guard !wanted.isEmpty, text.count >= wanted.count else { return NSRange(location: NSNotFound, length: 0) }
    let last = text.count - wanted.count, backwards = options.contains(.backwards)
    let places = options.contains(.anchored) ? (backwards ? last...last : 0...0) : 0...last
    func fits(_ i: Int) -> Bool { text[i..<(i + wanted.count)].elementsEqual(wanted) }
    guard let i = backwards ? places.last(where: fits) : places.first(where: fits) else { return NSRange(location: NSNotFound, length: 0) }
    return NSRange(location: starts[i], length: ends[i + wanted.count - 1] - starts[i])
  }
  func foldedCompare(_ other: String, options: NSString.CompareOptions, range: NSRange, locale: Locale?) -> ComparisonResult {
    let ours = substring(with: range).folding(options: options, locale: nil) as NSString, rest = options.subtracting([.diacriticInsensitive, .widthInsensitive])
    let whole = NSRange(location: 0, length: Int(ours.length)), theirs = other.folding(options: options, locale: nil)
    return locale == nil ? ours.compare(theirs, options: rest, range: whole) : ours.compare(theirs, options: rest, range: whole, locale: locale! as NSLocale)
  }
}
extension NSMutableString {
  public func appendFormat(_ format: NSString, _ values: any CVarArg...) { append(String(format: format as String, arguments: values)) }
}

// Swift doesn't see Objective-C methods that take any number of arguments.
extension NSString {
  public convenience init(format: NSString, _ arguments: any CVarArg...) { self.init(string: withVaList(arguments) { NSString(format: format as String, arguments: $0) as String }) }
  public convenience init(format: NSString, locale: Locale?, _ arguments: any CVarArg...) {
    self.init(string: withVaList(arguments) { NSString(format: format as String, locale: locale, arguments: $0) as String })
  }
  public func appendingFormat(_ format: NSString, _ arguments: any CVarArg...) -> NSString { appending(withVaList(arguments) { NSString(format: format as String, arguments: $0) as String }) as NSString }
  public class func localizedStringWithFormat(_ format: NSString, _ arguments: any CVarArg...) -> Self { self.init(string: withVaList(arguments) { NSString(format: format as String, locale: Locale.current, arguments: $0) as String }) }
  public var localizedUppercase: String { (self as String).uppercased(with: .current) }
  public var localizedLowercase: String { (self as String).lowercased(with: .current) }
  @objc(uppercaseStringWithLocale:) public func uppercased(with locale: Locale?) -> String { (self as String).uppercased(with: locale) }
  @objc(lowercaseStringWithLocale:) public func lowercased(with locale: Locale?) -> String { (self as String).lowercased(with: locale) }
  @objc(capitalizedStringWithLocale:) public func capitalized(with locale: Locale?) -> String { (self as String).capitalized(with: locale) }
}

// MARK: Older encodings

// FoundationEssentials converts Unicode, Latin 1 and Mac Roman itself and asks here about the others, such as the DOS encoding of names in zip files.
@_dynamicReplacement(for: _cfMakeStringFromBytes(_:encoding:))
private func makeString(_ bytes: UnsafeBufferPointer<UInt8>, encoding: UInt) -> String? {
  guard let start = bytes.baseAddress else { return "" }
  return NSString(bytes: start, length: bytes.count, encoding: encoding) as String?
}
@_dynamicReplacement(for: _cfStringEncodingConvert(string:using:allowLossyConversion:))
private func convert(string: String, using encoding: UInt, allowLossyConversion: Bool) -> Data? {
  (string as NSString).data(using: encoding, allowLossyConversion: allowLossyConversion)
}
