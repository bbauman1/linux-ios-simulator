// What Swift has on top of Core Media: operators, constants and initializers of times and ranges.
import CoreMedia

extension CMTime {
  public init(value: CMTimeValue, timescale: CMTimeScale) { self.init(value: value, timescale: timescale, flags: .valid, epoch: 0) }
  public init(seconds: Double, preferredTimescale: CMTimeScale) { self = CMTimeMakeWithSeconds(seconds, preferredTimescale: preferredTimescale) }
  public static var zero: CMTime { CMTime(value: 0, timescale: 1) }
  public static var invalid: CMTime { CMTime(value: 0, timescale: 0, flags: [], epoch: 0) }
  public static var indefinite: CMTime { CMTime(value: 0, timescale: 0, flags: [.valid, .indefinite], epoch: 0) }
  public static var positiveInfinity: CMTime { CMTime(value: 0, timescale: 0, flags: [.valid, .positiveInfinity], epoch: 0) }
  public static var negativeInfinity: CMTime { CMTime(value: 0, timescale: 0, flags: [.valid, .negativeInfinity], epoch: 0) }
  public var seconds: Double { CMTimeGetSeconds(self) }
  public var isValid: Bool { flags.contains(.valid) }
  public var isPositiveInfinity: Bool { isValid && flags.contains(.positiveInfinity) }
  public var isNegativeInfinity: Bool { isValid && flags.contains(.negativeInfinity) }
  public var isIndefinite: Bool { isValid && flags.contains(.indefinite) }
  public var isNumeric: Bool { isValid && flags.isDisjoint(with: [.positiveInfinity, .negativeInfinity, .indefinite]) }
  public var hasBeenRounded: Bool { isNumeric && flags.contains(.hasBeenRounded) }
  public func convertScale(_ scale: Int32, method: CMTimeRoundingMethod) -> CMTime { CMTimeConvertScale(self, timescale: scale, method: method) }
  public static func + (a: CMTime, b: CMTime) -> CMTime { CMTimeAdd(a, b) }
  public static func - (a: CMTime, b: CMTime) -> CMTime { CMTimeSubtract(a, b) }
}
extension CMTime: @retroactive Comparable, @retroactive Hashable {
  /// Where a time sorts that isn't a number: before everything, after everything, or among the numbers.
  private var place: Int { !isValid ? -2 : isNegativeInfinity ? -1 : isPositiveInfinity ? 1 : isIndefinite ? 2 : 0 }
  public static func == (a: CMTime, b: CMTime) -> Bool {
    guard a.isNumeric, b.isNumeric else { return a.place == b.place }
    return a.value.multipliedFullWidth(by: Int64(b.timescale)) == b.value.multipliedFullWidth(by: Int64(a.timescale))
  }
  public static func < (a: CMTime, b: CMTime) -> Bool {
    guard a.isNumeric, b.isNumeric else { return a.place < b.place }
    return a.value.multipliedFullWidth(by: Int64(b.timescale)) < b.value.multipliedFullWidth(by: Int64(a.timescale))
  }
  public func hash(into h: inout Hasher) {
    guard isNumeric, timescale != 0 else { h.combine(place); return }
    var (a, b) = (value.magnitude, UInt64(timescale.magnitude))
    while b != 0 { (a, b) = (b, a % b) }
    h.combine(value / Int64(max(a, 1))); h.combine(value == 0 ? 1 : Int64(timescale) / Int64(max(a, 1)))
  }
}
extension CMTimeRange {
  public init(start: CMTime, end: CMTime) { self.init(start: start, duration: end - start) }
  public static var zero: CMTimeRange { CMTimeRange(start: .zero, duration: .zero) }
  public static var invalid: CMTimeRange { CMTimeRange(start: .invalid, duration: .invalid) }
  public var end: CMTime { CMTimeRangeGetEnd(self) }
  public var isValid: Bool { start.isValid && duration.isValid }
  public var isIndefinite: Bool { isValid && (start.isIndefinite || duration.isIndefinite) }
  public var isEmpty: Bool { isValid && duration == .zero }
  public func containsTime(_ t: CMTime) -> Bool { t >= start && t < end }
  public func containsTimeRange(_ r: CMTimeRange) -> Bool { r.start >= start && r.end <= end }
  public func intersection(_ r: CMTimeRange) -> CMTimeRange { let a = max(start, r.start), b = min(end, r.end); return a < b ? CMTimeRange(start: a, end: b) : .zero }
  public func union(_ r: CMTimeRange) -> CMTimeRange { CMTimeRange(start: min(start, r.start), end: max(end, r.end)) }
}
extension CMTimeRange: @retroactive Hashable {
  public static func == (a: CMTimeRange, b: CMTimeRange) -> Bool { a.start == b.start && a.duration == b.duration }
  public func hash(into h: inout Hasher) { h.combine(start); h.combine(duration) }
}
