// NSRange in Swift, and what else apps expect on Foundation's small types.

extension NSRange: @retroactive Equatable, @retroactive Hashable {
  public static func == (a: NSRange, b: NSRange) -> Bool { a.location == b.location && a.length == b.length }
  public func hash(into hasher: inout Hasher) { hasher.combine(location); hasher.combine(length) }
}
extension NSRange: @retroactive CustomStringConvertible, @retroactive CustomDebugStringConvertible {
  public var description: String { "{\(location), \(length)}" }
  public var debugDescription: String { location == NSNotFound ? "{NSNotFound, \(length)}" : description }
}
extension NSRange: @retroactive Codable {  // As Apple's: the two numbers in a list
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(location: try list.decode(Int.self), length: try list.decode(Int.self))
  }
  public func encode(to encoder: any Encoder) throws {
    var list = encoder.unkeyedContainer()
    try list.encode(location); try list.encode(length)
  }
}
extension NSRange {
  public var lowerBound: Int { location }
  public var upperBound: Int { location + length }
  public func contains(_ index: Int) -> Bool { index >= location && index < upperBound }
  public func union(_ other: NSRange) -> NSRange { NSUnionRange(self, other) }
  public func intersection(_ other: NSRange) -> NSRange? {
    let lower = Swift.max(location, other.location), upper = Swift.min(upperBound, other.upperBound)
    return lower <= upper && !(lower == upper && length > 0 && other.length > 0) ? NSRange(location: lower, length: upper - lower) : nil
  }
  public mutating func formUnion(_ other: NSRange) { self = union(other) }
  public init<R: RangeExpression>(_ region: R) where R.Bound: FixedWidthInteger {
    let r = region.relative(to: 0..<R.Bound.max)
    self.init(location: Int(r.lowerBound), length: Int(r.upperBound - r.lowerBound))
  }
  public init<R: RangeExpression, S: StringProtocol>(_ region: R, in target: S) where R.Bound == S.Index {
    let r = region.relative(to: target), units = target.utf16
    let start = units.distance(from: units.startIndex, to: r.lowerBound)
    self.init(location: start, length: units.distance(from: r.lowerBound, to: r.upperBound))
  }
}
extension Range where Bound: BinaryInteger {
  public init?(_ range: NSRange) {
    guard range.location != NSNotFound else { return nil }
    self.init(uncheckedBounds: (Bound(range.lowerBound), Bound(range.upperBound)))
  }
}
/// So that `Range(range)` needs no type
extension Range where Bound == Int {
  public init?(_ range: NSRange) {
    guard range.location != NSNotFound else { return nil }
    self.init(uncheckedBounds: (range.lowerBound, range.upperBound))
  }
}
extension Range where Bound == String.Index {
  /// Nil when the range isn't inside the string, or cuts a character's UTF-16 pair in half.
  public init?(_ range: NSRange, in string: __shared String) { self.init(range, in: string, checked: ()) }
  public init?<S: StringProtocol>(_ range: NSRange, in string: __shared S) { self.init(range, in: string, checked: ()) }
  private init?<S: StringProtocol>(_ range: NSRange, in string: S, checked: Void) {
    let u = string.utf16
    guard range.location != NSNotFound, range.location >= 0, let start = u.index(u.startIndex, offsetBy: range.location, limitedBy: u.endIndex),
          let end = u.index(start, offsetBy: range.length, limitedBy: u.endIndex),
          ![start, end].contains(where: { $0 != u.endIndex && UTF16.isTrailSurrogate(u[$0]) }) else { return nil }
    self = start..<end
  }
}

// On Apple's systems every value that has an Objective-C class can stand for %@. The object is kept, because nobody knows when
// the formatting is over.
private func passed(_ object: AnyObject) -> [Int] { [Int(bitPattern: Unmanaged.passRetained(object).toOpaque())] }
extension Array: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSArray) } }
extension Dictionary: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSDictionary) } }
extension Set: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSSet) } }
extension Date: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSDate) } }
extension Data: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSData) } }
extension URL: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSURL) } }
extension UUID: @retroactive CVarArg { public var _cVarArgEncoding: [Int] { passed(self as NSUUID) } }

/// Passes to `%@` as an NSString.
extension String: @retroactive CVarArg {
  public var _cVarArgEncoding: [Int] { (self as NSString)._cVarArgEncoding }
}
extension NSFileManager {
  public var temporaryDirectory: URL { URL(fileURLWithPath: NSTemporaryDirectory(), isDirectory: true) }
}
extension HTTPURLResponse {
  /// Header names don't depend on case.
  public func value(forHTTPHeaderField field: String) -> String? {
    allHeaderFields.first { ($0.key as? String)?.caseInsensitiveCompare(field) == .orderedSame }?.value as? String
  }
}
