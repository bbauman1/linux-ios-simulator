// Conversions between Swift's value types (Data, Date, URL...) and Foundation's classes. All of them copy.
@_exported import FoundationEssentials

/// A value type that can be made from its Foundation class.
public protocol _FoundationValue: _ObjectiveCBridgeable {
  init?(_bridging source: _ObjectiveCType)
  /// What an unexpected nil from Objective-C becomes.
  static func _fromNil() -> Self
}
extension _FoundationValue {
  public static func _fromNil() -> Self { fatalError("Objective-C returned nil where a \(Self.self) was promised") }
  public static func _forceBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) {
    result = Self(_bridging: source)
    if result == nil { fatalError("Could not convert \(source) to \(Self.self)") }
  }
  public static func _conditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType, result: inout Self?) -> Bool {
    result = Self(_bridging: source)
    return result != nil
  }
  @_effects(readonly)
  public static func _unconditionallyBridgeFromObjectiveC(_ source: _ObjectiveCType?) -> Self {
    guard let source else { return _fromNil() }
    guard let value = Self(_bridging: source) else { fatalError("Could not convert \(source) to \(Self.self)") }
    return value
  }
}

extension Data: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSData
  public func _bridgeToObjectiveC() -> NSData {
    withUnsafeBytes { NSData(bytes: $0.baseAddress ?? UnsafeRawPointer(bitPattern: 1)!, length: .init($0.count)) }
  }
  public init?(_bridging source: NSData) {
    let n = Int(source.length)
    if n == 0 { self.init() } else { self.init(bytes: source.bytes, count: n) }
  }
  public init(referencing source: NSData) { self.init(_bridging: source)! }
  public static func _fromNil() -> Data { Data() }
}

extension Date: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDate
  public func _bridgeToObjectiveC() -> NSDate { NSDate(timeIntervalSinceReferenceDate: timeIntervalSinceReferenceDate) }
  public init?(_bridging source: NSDate) { self.init(timeIntervalSinceReferenceDate: source.timeIntervalSinceReferenceDate) }
}

extension URL: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSURL
  public func _bridgeToObjectiveC() -> NSURL {
    let made = baseURL.map { NSURL(string: relativeString, relativeTo: $0) } ?? NSURL(string: relativeString)
    guard let url = made else { fatalError("NSURL can't hold \(relativeString)") }
    return url
  }
  public init?(_bridging source: NSURL) {
    if let base = source.baseURL { self.init(string: source.relativeString, relativeTo: base) }
    else { self.init(string: source.absoluteString ?? "") }
  }
}

extension UUID: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSUUID
  public func _bridgeToObjectiveC() -> NSUUID { NSUUID(uuidString: uuidString)! }
  public init?(_bridging source: NSUUID) { self.init(uuidString: source.uuidString) }
}

extension IndexPath: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSIndexPath
  public func _bridgeToObjectiveC() -> NSIndexPath {
    let all = Array(self)
    // The spare element gives an empty path an address to point at.
    return (all + [0]).withUnsafeBufferPointer { NSIndexPath(indexes: .init(mutating: $0.baseAddress!), length: .init(all.count)) }
  }
  public init?(_bridging source: NSIndexPath) {
    self.init(indexes: (0..<Int(source.length)).map { Int(source.index(atPosition: .init($0))) })
  }
}

extension Locale: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSLocale
  public func _bridgeToObjectiveC() -> NSLocale { NSLocale(localeIdentifier: identifier) }
  public init?(_bridging source: NSLocale) { self.init(identifier: source.localeIdentifier) }
}

extension TimeZone: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSTimeZone
  public func _bridgeToObjectiveC() -> NSTimeZone {
    NSTimeZone(name: identifier) ?? NSTimeZone(forSecondsFromGMT: .init(secondsFromGMT()))
  }
  public init?(_bridging source: NSTimeZone) {
    if let zone = TimeZone(identifier: source.name) { self = zone; return }
    guard let fixed = TimeZone(secondsFromGMT: Int(source.secondsFromGMT)) else { return nil }
    self = fixed
  }
}

extension DateComponents: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDateComponents
  public func _bridgeToObjectiveC() -> NSDateComponents {
    let c = NSDateComponents()
    c.calendar = calendar; c.timeZone = timeZone
    if let v = era { c.era = .init(v) }; if let v = year { c.year = .init(v) }; if let v = month { c.month = .init(v) }
    if let v = day { c.day = .init(v) }; if let v = hour { c.hour = .init(v) }; if let v = minute { c.minute = .init(v) }
    if let v = second { c.second = .init(v) }; if let v = nanosecond { c.nanosecond = .init(v) }
    if let v = weekday { c.weekday = .init(v) }; if let v = weekdayOrdinal { c.weekdayOrdinal = .init(v) }
    if let v = quarter { c.quarter = .init(v) }; if let v = weekOfMonth { c.weekOfMonth = .init(v) }
    if let v = weekOfYear { c.weekOfYear = .init(v) }; if let v = yearForWeekOfYear { c.yearForWeekOfYear = .init(v) }
    if let v = isLeapMonth { c.leapMonth = v }
    return c
  }
  public init?(_bridging s: NSDateComponents) {
    func v(_ x: Int) -> Int? { x == Int.max ? nil : x }  // NSDateComponentUndefined
    self.init(calendar: s.calendar, timeZone: s.timeZone, era: v(s.era), year: v(s.year), month: v(s.month), day: v(s.day),
              hour: v(s.hour), minute: v(s.minute), second: v(s.second), nanosecond: v(s.nanosecond), weekday: v(s.weekday),
              weekdayOrdinal: v(s.weekdayOrdinal), quarter: v(s.quarter), weekOfMonth: v(s.weekOfMonth),
              weekOfYear: v(s.weekOfYear), yearForWeekOfYear: v(s.yearForWeekOfYear))
  }
}

extension DateInterval: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDateInterval
  public func _bridgeToObjectiveC() -> NSDateInterval { NSDateInterval(start: start, duration: duration) }
  public init?(_bridging source: NSDateInterval) { self.init(start: source.startDate, duration: source.duration) }
}

extension URLComponents: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSURLComponents
  public func _bridgeToObjectiveC() -> NSURLComponents { string.flatMap { NSURLComponents(string: $0) } ?? NSURLComponents() }
  public init?(_bridging source: NSURLComponents) {
    guard let s = source.string else { self.init(); return }
    self.init(string: s)
  }
}

extension URLQueryItem: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSURLQueryItem
  public func _bridgeToObjectiveC() -> NSURLQueryItem { NSURLQueryItem(name: name, value: value)! }
  public init?(_bridging source: NSURLQueryItem) { self.init(name: source.name, value: source.value) }
}

extension Calendar: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSCalendar
  private static let names: [(Calendar.Identifier, String)] = [
    (.gregorian, NSCalendarIdentifierGregorian), (.buddhist, NSCalendarIdentifierBuddhist), (.chinese, NSCalendarIdentifierChinese),
    (.coptic, NSCalendarIdentifierCoptic), (.ethiopicAmeteMihret, NSCalendarIdentifierEthiopicAmeteMihret),
    (.ethiopicAmeteAlem, NSCalendarIdentifierEthiopicAmeteAlem), (.hebrew, NSCalendarIdentifierHebrew),
    (.iso8601, NSCalendarIdentifierISO8601), (.indian, NSCalendarIdentifierIndian), (.islamic, NSCalendarIdentifierIslamic),
    (.islamicCivil, NSCalendarIdentifierIslamicCivil), (.japanese, NSCalendarIdentifierJapanese),
    (.persian, NSCalendarIdentifierPersian), (.republicOfChina, NSCalendarIdentifierRepublicOfChina),
    (.islamicTabular, NSCalendarIdentifierIslamicTabular), (.islamicUmmAlQura, NSCalendarIdentifierIslamicUmmAlQura)]
  public func _bridgeToObjectiveC() -> NSCalendar {
    let name = Self.names.first { $0.0 == identifier }?.1 ?? NSCalendarIdentifierGregorian
    guard let c = NSCalendar(calendarIdentifier: name) else { fatalError("No calendar named \(name)") }
    c.locale = locale; c.timeZone = timeZone
    c.firstWeekday = .init(firstWeekday); c.minimumDaysInFirstWeek = .init(minimumDaysInFirstWeek)
    return c
  }
  public init?(_bridging s: NSCalendar) {
    let name = s.__calendarIdentifier
    self.init(identifier: Self.names.first { $0.1 == name }?.0 ?? .gregorian)
    locale = s.locale
    timeZone = s.timeZone
    firstWeekday = Int(s.firstWeekday); minimumDaysInFirstWeek = Int(s.minimumDaysInFirstWeek)
  }
}

extension Data {
  /// Where `other` is, first or last in the given part.
  public func range(of other: Data, options: Data.SearchOptions = [], in range: Range<Index>? = nil) -> Range<Index>? {
    let part = range ?? startIndex..<endIndex
    let found = _bridgeToObjectiveC().range(of: other, options: .init(rawValue: .init(options.rawValue)), range: NSRange(location: part.lowerBound - startIndex, length: part.count))
    return found.location == NSNotFound ? nil : startIndex + found.location ..< startIndex + found.location + found.length
  }
}

extension NSData: @retroactive DataProtocol {
  public var startIndex: Int { 0 }
  public var endIndex: Int { length }
  public subscript(i: Int) -> UInt8 { precondition(i >= 0 && i < length, "NSData index out of range"); return bytes.load(fromByteOffset: i, as: UInt8.self) }
  public var regions: CollectionOfOne<Data> { CollectionOfOne(self as Data) }
}

// NSData's calls with options, whose types are those of Data
extension NSData {
  public typealias ReadingOptions = Data.ReadingOptions
  public typealias WritingOptions = Data.WritingOptions
  public convenience init(contentsOfFile path: String, options: Data.ReadingOptions = []) throws { self.init(data: try Data(contentsOf: URL(fileURLWithPath: path), options: options)) }
  public convenience init(contentsOf url: URL, options: Data.ReadingOptions = []) throws { self.init(data: try Data(contentsOf: url, options: options)) }
  public func write(toFile path: String, options: Data.WritingOptions = []) throws { try (self as Data).write(to: URL(fileURLWithPath: path), options: options) }
  public func write(to url: URL, options: Data.WritingOptions = []) throws { try (self as Data).write(to: url, options: options) }
}
