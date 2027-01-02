import Foundation

/// What a data detector found.
private final class Found: NSTextCheckingResult, @unchecked Sendable {
  let place: NSRange, kind: CheckingType, link: URL?, phone: String?
  init(_ place: NSRange, _ kind: CheckingType, link: URL? = nil, phone: String? = nil) { self.place = place; self.kind = kind; self.link = link; self.phone = phone; super.init() }
  #if SIM_OBJC_RUNTIME
  override var url: URL? { link }
  override var phoneNumber: String? { phone }
  #else
  required init?(coder: NSCoder) { nil }
  override func range(withName name: String) -> NSRange { NSRange(location: NSNotFound, length: 0) }
  override func copy(with zone: NSZone? = nil) -> Any { self }
  #endif
  override var resultType: CheckingType { kind }
  override var range: NSRange { place }
  override var numberOfRanges: Int { 1 }
  override func range(at index: Int) -> NSRange { index == 0 ? place : NSRange(location: NSNotFound, length: 0) }
}
extension NSTextCheckingResult {
  #if !SIM_OBJC_RUNTIME
  public var url: URL? { (self as? Found)?.link }
  public var phoneNumber: String? { (self as? Found)?.phone }
  public var date: Date? { nil }
  public var addressComponents: [NSTextCheckingKey: String]? { nil }
  public var components: [NSTextCheckingKey: String]? { nil }
  #endif
  public class func linkCheckingResult(range: NSRange, url: URL) -> NSTextCheckingResult { Found(range, .link, link: url) }
  public class func phoneNumberCheckingResult(range: NSRange, phoneNumber: String) -> NSTextCheckingResult { Found(range, .phoneNumber, phone: phoneNumber) }
}

#if !SIM_OBJC_RUNTIME
/// What addresses and flights consist of. Linux's Foundation has these, for itself only.
extension NSTextCheckingKey {
  public static let name = Self(rawValue: "Name"), jobTitle = Self(rawValue: "JobTitle"), organization = Self(rawValue: "Organization")
  public static let street = Self(rawValue: "Street"), city = Self(rawValue: "City"), state = Self(rawValue: "State"), zip = Self(rawValue: "ZIP")
  public static let country = Self(rawValue: "Country"), phone = Self(rawValue: "Phone"), airline = Self(rawValue: "Airline"), flight = Self(rawValue: "Flight")
}
#endif

/// Finds links, email addresses and phone numbers. Dates, addresses and flights are accepted as types but never found.
/// Unlike Apple's it is not a subclass of NSRegularExpression, which can't be subclassed outside Foundation on Linux.
open class NSDataDetector: NSObject, @unchecked Sendable {
  public typealias MatchingOptions = NSRegularExpression.MatchingOptions
  public let checkingTypes: NSTextCheckingResult.CheckingType.RawValue
  public init(types: NSTextCheckingResult.CheckingType.RawValue) throws {
    guard types != 0 else { throw CocoaError(.formatting) }
    checkingTypes = types
  }

  private static let host = #"(?:[\p{L}\p{N}](?:[\p{L}\p{N}-]{0,61}[\p{L}\p{N}])?\.)+"#
  // Without a scheme, only a common ending makes a name a link, so that "file.txt" is not one.
  private static let endings = "com|org|net|edu|gov|mil|int|info|biz|io|co|me|tv|app|dev|ai|xyz|news|blog|shop|online|site|store|tech|cloud|social|page|link|live|world|design|art|museum|travel|jobs|mobi|name|pro|[a-z]{2}(?<!\\.(?:md|sh|py|rs|js|ts|cs|vb|pl|gz|cc|hs|ps))"
  private static let rest = #"(?::\d{1,5})?(?:[/?#][^\s<>"“”«»]*)?"#
  private static let links = try! NSRegularExpression(pattern:
    #"(?<![\p{L}\p{N}@._%+-])(?:"# + #"((?:https?|ftp|file|rtsp|feed|webcal|ssh|sftp)://[^\s<>"“”«»]+|(?:mailto|tel|sms|facetime):[^\s<>"“”«»]+|[a-z][a-z0-9+.-]*://[^\s<>"“”«»]+)"#
    + #"|([\p{L}\p{N}._%+-]+@"# + host + #"\p{L}{2,63})(?![\p{L}\p{N}])"# + "|(" + host + "(?:" + endings + #")(?![\p{L}\p{N}-]|\.[\p{L}\p{N}])"# + rest + "))", options: .caseInsensitive)
  private static let phones = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{N}+./-])(?:\+\d{1,3}[ .-]?)?(?:\(\d{1,4}\)[ .-]?)?\d{2,4}(?:[ .-]?\d{2,4}){1,4}(?![\p{L}\p{N}]|[./-]\d)"#)

  open func matches(in string: String, options: MatchingOptions = [], range: NSRange) -> [NSTextCheckingResult] {
    let source = string as NSString
    var found: [Found] = []
    let types = NSTextCheckingResult.CheckingType(rawValue: checkingTypes)
    // The link patterns are always run, so that digits inside a link are not taken for a phone number.
    for match in Self.links.matches(in: string, options: options, range: range) {
      var place = match.range
      place.length = Self.trimmed(source.substring(with: place) as NSString)
      let text = source.substring(with: place)
      let address = match.range(at: 1).location != NSNotFound ? text : match.range(at: 2).location != NSNotFound ? "mailto:" + text : "https://" + text
      guard place.length > 0, let url = URL(string: address), !address.hasSuffix("://") else { continue }
      found.append(Found(place, .link, link: url))
    }
    if types.contains(.phoneNumber) {
      for match in Self.phones.matches(in: string, options: options, range: range) where !found.contains(where: { NSIntersectionRange($0.place, match.range).length > 0 }) {
        let text = source.substring(with: match.range), digits = text.filter(\.isNumber).count
        let separated = text.contains { !$0.isNumber }
        // A date such as 2024-01-02 has eight digits in groups of 4, 2 and 2.
        guard (7...15).contains(digits), separated || digits >= 10, text.wholeMatch(of: /\d{4}-\d{2}-\d{2}/) == nil else { continue }
        found.append(Found(match.range, .phoneNumber, phone: text))
      }
    }
    return found.filter { types.contains($0.kind) }.sorted { $0.place.location < $1.place.location }
  }
  /// The length of a link without the punctuation that ends the sentence around it.
  private static func trimmed(_ text: NSString) -> Int {
    var text = text as String
    while let last = text.last {
      if ".,;:!?'\"’*_".contains(last) { text.removeLast() }
      else if let open = [")": "(", "]": "[", "}": "{"][String(last)]?.first, text.count(where: { $0 == last }) > text.count(where: { $0 == open }) { text.removeLast() }
      else { break }
    }
    return text.utf16.count
  }

  open func firstMatch(in string: String, options: MatchingOptions = [], range: NSRange) -> NSTextCheckingResult? { matches(in: string, options: options, range: range).first }
  open func numberOfMatches(in string: String, options: MatchingOptions = [], range: NSRange) -> Int { matches(in: string, options: options, range: range).count }
  open func rangeOfFirstMatch(in string: String, options: MatchingOptions = [], range: NSRange) -> NSRange {
    firstMatch(in: string, options: options, range: range)?.range ?? NSRange(location: NSNotFound, length: 0)
  }
  open func enumerateMatches(in string: String, options: MatchingOptions = [], range: NSRange,
                             using block: (NSTextCheckingResult?, NSRegularExpression.MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false)
    for match in matches(in: string, options: options, range: range) { block(match, [], &stop); if stop.boolValue { return } }
  }
  /// What simbuild calls in place of NSRegularExpression's method of that name, without knowing which of the two it is
  public func _simEnumerateMatches(in string: String, options: MatchingOptions = [], range: NSRange, using block: (NSTextCheckingResult?, NSRegularExpression.MatchingFlags, UnsafeMutablePointer<ObjCBool>) -> Void) {
    enumerateMatches(in: string, options: options, range: range, using: block)
  }
}
