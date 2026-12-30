// NSAttributedString methods that GNUstep doesn't have.
extension NSAttributedString {
  public struct EnumerationOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let reverse = EnumerationOptions(rawValue: 2), longestEffectiveRangeNotRequired = EnumerationOptions(rawValue: 1 << 20)
  }
  private func runs(_ range: NSRange, _ options: EnumerationOptions, _ longest: (Int, NSRangePointer) -> Void, _ body: (NSRange, inout Bool) -> Void) {
    var found: [NSRange] = [], at = range.location
    let end = range.location + range.length
    while at < end {
      var r = NSRange()
      longest(at, &r)
      let stop = Swift.min(r.location + r.length, end)
      found.append(NSRange(location: at, length: stop - at))
      at = stop
    }
    var done = false
    for r in options.contains(.reverse) ? found.reversed() : found where !done { body(r, &done) }
  }
  public func enumerateAttributes(in range: NSRange, options: EnumerationOptions = [],
                                  using block: ([NSAttributedString.Key: Any], NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    runs(range, options, { _ = attributes(at: $0, longestEffectiveRange: $1, in: range) }) { r, done in
      var stop = ObjCBool(false)
      var whole = NSRange()
      block(attributes(at: r.location, effectiveRange: &whole), r, &stop)
      done = stop.boolValue
    }
  }
  public func enumerateAttribute(_ name: NSAttributedString.Key, in range: NSRange, options: EnumerationOptions = [],
                                 using block: (Any?, NSRange, UnsafeMutablePointer<ObjCBool>) -> Void) {
    runs(range, options, { _ = attribute(name, at: $0, longestEffectiveRange: $1, in: range) }) { r, done in
      var stop = ObjCBool(false)
      var whole = NSRange()
      block(attribute(name, at: r.location, effectiveRange: &whole), r, &stop)
      done = stop.boolValue
    }
  }
}
