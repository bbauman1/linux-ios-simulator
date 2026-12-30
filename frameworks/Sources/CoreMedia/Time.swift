@_exported import CoreAudioTypes
@_exported import CoreFoundation
@_exported import CoreGraphics
import Foundation

// Time as a fraction, so that frames and samples land exactly.

public typealias CMTimeValue = Int64
public typealias CMTimeScale = Int32
public typealias CMTimeEpoch = Int64
public typealias CMItemCount = Int
public typealias CMPersistentTrackID = Int32
public let kCMPersistentTrackID_Invalid: CMPersistentTrackID = 0
public let kCMTimeMaxTimescale: Int32 = 0x7fff_ffff

public struct CMTimeFlags: OptionSet, Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let valid = Self(rawValue: 1), hasBeenRounded = Self(rawValue: 2), positiveInfinity = Self(rawValue: 4), negativeInfinity = Self(rawValue: 8), indefinite = Self(rawValue: 16)
  public static let impliedValueFlagsMask = Self(rawValue: 28)
}
public enum CMTimeRoundingMethod: UInt32, Sendable {
  case roundHalfAwayFromZero = 1, roundTowardZero, roundAwayFromZero, quickTime, roundTowardPositiveInfinity, roundTowardNegativeInfinity
  public static let `default` = Self.roundHalfAwayFromZero
}

public struct CMTime: Sendable {
  public var value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags, epoch: CMTimeEpoch
  public init(value: CMTimeValue, timescale: CMTimeScale, flags: CMTimeFlags, epoch: CMTimeEpoch) { self.value = value; self.timescale = timescale; self.flags = flags; self.epoch = epoch }
  public init() { self.init(value: 0, timescale: 0, flags: [], epoch: 0) }
  public init(value: CMTimeValue, timescale: CMTimeScale) { self.init(value: value, timescale: timescale, flags: timescale > 0 ? .valid : [], epoch: 0) }
  public init(seconds: Double, preferredTimescale: CMTimeScale) {
    guard !seconds.isNaN, preferredTimescale > 0 else { self = .invalid; return }
    guard seconds.isFinite else { self = seconds > 0 ? .positiveInfinity : .negativeInfinity; return }
    // A time too long for this timescale gets a coarser one
    var scale = preferredTimescale
    while abs(seconds) * Double(scale) >= 9.2e18, scale > 1 { scale /= 2 }
    guard abs(seconds) * Double(scale) < 9.2e18 else { self = seconds > 0 ? .positiveInfinity : .negativeInfinity; return }
    let exact = seconds * Double(scale), v = exact.rounded()
    self.init(value: Int64(v), timescale: scale, flags: v == exact ? .valid : [.valid, .hasBeenRounded], epoch: 0)
  }
  public static let zero = CMTime(value: 0, timescale: 1), invalid = CMTime()
  public static let positiveInfinity = CMTime(value: 0, timescale: 0, flags: [.valid, .positiveInfinity], epoch: 0)
  public static let negativeInfinity = CMTime(value: 0, timescale: 0, flags: [.valid, .negativeInfinity], epoch: 0)
  public static let indefinite = CMTime(value: 0, timescale: 0, flags: [.valid, .indefinite], epoch: 0)

  public var isValid: Bool { flags.contains(.valid) }
  public var isNumeric: Bool { isValid && flags.isDisjoint(with: .impliedValueFlagsMask) }
  public var isIndefinite: Bool { isValid && flags.contains(.indefinite) }
  public var isPositiveInfinity: Bool { isValid && flags.contains(.positiveInfinity) }
  public var isNegativeInfinity: Bool { isValid && flags.contains(.negativeInfinity) }
  public var hasBeenRounded: Bool { flags.contains(.hasBeenRounded) }
  public var seconds: Double {
    if isPositiveInfinity { return .infinity }
    if isNegativeInfinity { return -.infinity }
    return isNumeric ? Double(value) / Double(timescale) : .nan
  }
  public func convertScale(_ scale: Int32, method: CMTimeRoundingMethod) -> CMTime {
    guard isNumeric, scale > 0 else { return isNumeric ? .invalid : self }
    guard scale != timescale else { return self }
    let (v, rounded) = Self.divide(value.multipliedFullWidth(by: Int64(scale)), Int64(timescale), method, finer: scale > timescale)
    guard let v else { return value > 0 ? .positiveInfinity : .negativeInfinity }
    return CMTime(value: v, timescale: scale, flags: rounded ? flags.union(.hasBeenRounded) : flags, epoch: epoch)
  }
  private static func divide(_ n: (high: Int64, low: UInt64), _ d: Int64, _ method: CMTimeRoundingMethod, finer: Bool) -> (Int64?, Bool) {
    let whole = Int128(n.high) << 64 | Int128(n.low), by = Int128(d), q = whole / by, r = whole % by
    guard r != 0 else { return (Int64(exactly: q), false) }
    let away: Int128 = whole > 0 ? 1 : -1, up: Bool
    switch method {
    case .roundHalfAwayFromZero: up = r.magnitude * 2 >= by.magnitude
    case .roundTowardZero: up = false
    case .roundAwayFromZero: up = true
    case .quickTime: up = !finer && r.magnitude * 2 >= by.magnitude
    case .roundTowardPositiveInfinity: up = away > 0
    case .roundTowardNegativeInfinity: up = away < 0
    }
    return (Int64(exactly: up ? q + away : q), true)
  }

  fileprivate func adding(_ o: CMTime, _ sign: Int64) -> CMTime {
    guard isValid, o.isValid else { return .invalid }
    if isIndefinite || o.isIndefinite { return .indefinite }
    let other: CMTime = sign > 0 || o.isNumeric ? o : o.isPositiveInfinity ? .negativeInfinity : .positiveInfinity
    if !isNumeric { return other.isNumeric || other.flags == flags ? self : .invalid }
    if !other.isNumeric { return other }
    var a = self, b = other
    if a.timescale != b.timescale {
      func gcd(_ x: Int64, _ y: Int64) -> Int64 { y == 0 ? x : gcd(y, x % y) }
      let l = Int64(a.timescale) / gcd(Int64(a.timescale), Int64(b.timescale)) * Int64(b.timescale), scale = Int32(clamping: l)
      a = a.convertScale(scale, method: .default); b = b.convertScale(scale, method: .default)
    }
    let (v, over) = sign > 0 ? a.value.addingReportingOverflow(b.value) : a.value.subtractingReportingOverflow(b.value)
    guard !over else { return a.value > 0 ? .positiveInfinity : .negativeInfinity }
    return CMTime(value: v, timescale: a.timescale, flags: a.flags.union(b.flags), epoch: epoch == o.epoch ? sign > 0 ? epoch : 0 : epoch)
  }
}
extension CMTime: Comparable, Hashable {
  // The order documented for CMTimeCompare: minus infinity, numbers, indefinite, infinity, invalid
  private var rank: Int { !isValid ? 5 : isNegativeInfinity ? 0 : isNumeric ? 1 : isPositiveInfinity ? 4 : 3 }
  public static func compare(_ a: CMTime, _ b: CMTime) -> Int32 {
    if a.rank != b.rank { return a.rank < b.rank ? -1 : 1 }
    guard a.isNumeric else { return 0 }
    if a.epoch != b.epoch { return a.epoch < b.epoch ? -1 : 1 }
    let l = Int128(a.value) * Int128(b.timescale), r = Int128(b.value) * Int128(a.timescale)
    return l == r ? 0 : l < r ? -1 : 1
  }
  public static func == (a: CMTime, b: CMTime) -> Bool { compare(a, b) == 0 }
  public static func < (a: CMTime, b: CMTime) -> Bool { compare(a, b) < 0 }
  public func hash(into h: inout Hasher) { h.combine(rank); if isNumeric { h.combine(seconds) } }
}
extension CMTime {
  public static func + (a: CMTime, b: CMTime) -> CMTime { a.adding(b, 1) }
  public static func - (a: CMTime, b: CMTime) -> CMTime { a.adding(b, -1) }
}
extension CMTime: Codable {
  private enum CodingKeys: String, CodingKey { case value, timescale, flags, epoch }
  public init(from d: any Decoder) throws {
    let c = try d.container(keyedBy: CodingKeys.self)
    self.init(value: try c.decode(Int64.self, forKey: .value), timescale: try c.decode(Int32.self, forKey: .timescale), flags: CMTimeFlags(rawValue: try c.decode(UInt32.self, forKey: .flags)), epoch: try c.decode(Int64.self, forKey: .epoch))
  }
  public func encode(to e: any Encoder) throws {
    var c = e.container(keyedBy: CodingKeys.self)
    try c.encode(value, forKey: .value); try c.encode(timescale, forKey: .timescale); try c.encode(flags.rawValue, forKey: .flags); try c.encode(epoch, forKey: .epoch)
  }
}
public func CMTimeMake(value: Int64, timescale: Int32) -> CMTime { CMTime(value: value, timescale: timescale) }
public func CMTimeMakeWithSeconds(_ seconds: Double, preferredTimescale: Int32) -> CMTime { CMTime(seconds: seconds, preferredTimescale: preferredTimescale) }
public func CMTimeGetSeconds(_ t: CMTime) -> Double { t.seconds }
public func CMTimeAdd(_ a: CMTime, _ b: CMTime) -> CMTime { a + b }
public func CMTimeSubtract(_ a: CMTime, _ b: CMTime) -> CMTime { a - b }
public func CMTimeCompare(_ a: CMTime, _ b: CMTime) -> Int32 { CMTime.compare(a, b) }
public func CMTimeMinimum(_ a: CMTime, _ b: CMTime) -> CMTime { min(a, b) }
public func CMTimeMaximum(_ a: CMTime, _ b: CMTime) -> CMTime { max(a, b) }
public func CMTimeAbsoluteValue(_ t: CMTime) -> CMTime { t.isNegativeInfinity ? .positiveInfinity : CMTime(value: abs(t.value), timescale: t.timescale, flags: t.flags, epoch: t.epoch) }
public func CMTimeConvertScale(_ t: CMTime, timescale: Int32, method: CMTimeRoundingMethod) -> CMTime { t.convertScale(timescale, method: method) }
public func CMTimeMultiply(_ t: CMTime, multiplier: Int32) -> CMTime { CMTimeMultiplyByRatio(t, multiplier: multiplier, divisor: 1) }
public func CMTimeMultiplyByFloat64(_ t: CMTime, multiplier: Double) -> CMTime { t.isNumeric ? CMTime(seconds: t.seconds * multiplier, preferredTimescale: max(t.timescale, 65536)) : t }
public func CMTimeMultiplyByRatio(_ t: CMTime, multiplier: Int32, divisor: Int32) -> CMTime {
  guard t.isNumeric, divisor != 0 else { return t.isNumeric ? .invalid : t }
  let v = Int128(t.value) * Int128(multiplier)
  if v % Int128(divisor) == 0, let exact = Int64(exactly: v / Int128(divisor)) { return CMTime(value: exact, timescale: t.timescale, flags: t.flags, epoch: t.epoch) }
  return CMTime(seconds: t.seconds * Double(multiplier) / Double(divisor), preferredTimescale: max(t.timescale, 65536))
}

public struct CMTimeRange: Hashable, Codable, Sendable {
  public var start: CMTime, duration: CMTime
  public init(start: CMTime, duration: CMTime) { self.start = start; self.duration = duration }
  public init(start: CMTime, end: CMTime) { self.init(start: start, duration: end - start) }
  public init() { self.init(start: .invalid, duration: .invalid) }
  public static let zero = CMTimeRange(start: .zero, duration: .zero), invalid = CMTimeRange()
  public var end: CMTime { start + duration }
  public var isValid: Bool { start.isValid && duration.isValid && duration >= .zero }
  public var isIndefinite: Bool { isValid && (start.isIndefinite || duration.isIndefinite) }
  public var isEmpty: Bool { isValid && duration == .zero }
  public func containsTime(_ t: CMTime) -> Bool { isValid && t >= start && t < end }
  public func containsTimeRange(_ r: CMTimeRange) -> Bool { isValid && r.isValid && r.start >= start && r.end <= end }
  public func intersection(_ r: CMTimeRange) -> CMTimeRange {
    let from = max(start, r.start), to = min(end, r.end)
    return isValid && r.isValid ? to > from ? CMTimeRange(start: from, end: to) : .zero : .invalid
  }
  public func union(_ r: CMTimeRange) -> CMTimeRange { isValid && r.isValid ? CMTimeRange(start: min(start, r.start), end: max(end, r.end)) : .invalid }
}
public func CMTimeRangeMake(start: CMTime, duration: CMTime) -> CMTimeRange { CMTimeRange(start: start, duration: duration) }
public func CMTimeRangeFromTimeToTime(start: CMTime, end: CMTime) -> CMTimeRange { CMTimeRange(start: start, end: end) }
public func CMTimeRangeGetEnd(_ r: CMTimeRange) -> CMTime { r.end }
public func CMTimeRangeContainsTime(_ r: CMTimeRange, time: CMTime) -> Bool { r.containsTime(time) }
public func CMTimeRangeEqual(_ a: CMTimeRange, _ b: CMTimeRange) -> Bool { a == b }
public struct CMTimeMapping: Sendable { public var source: CMTimeRange, target: CMTimeRange; public init(source: CMTimeRange, target: CMTimeRange) { self.source = source; self.target = target } }

public struct CMVideoDimensions: Equatable, Sendable { public var width: Int32, height: Int32; public init(width: Int32, height: Int32) { self.width = width; self.height = height }; public init() { self.init(width: 0, height: 0) } }
public typealias CMMediaType = UInt32
public typealias CMVideoCodecType = UInt32
public let kCMMediaType_Video: CMMediaType = 0x7669_6465, kCMMediaType_Audio: CMMediaType = 0x736f_756e
public let kCMVideoCodecType_H264: CMVideoCodecType = 0x6176_6331, kCMVideoCodecType_HEVC: CMVideoCodecType = 0x6876_6331, kCMVideoCodecType_JPEG: CMVideoCodecType = 0x6a70_6567
/// What a track holds. Only the kind, codec and size are known here.
public final class CMFormatDescription: Sendable {
  public struct MediaType: RawRepresentable, Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let video = Self(rawValue: kCMMediaType_Video), audio = Self(rawValue: kCMMediaType_Audio) }
  public struct MediaSubType: RawRepresentable, Hashable, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let h264 = Self(rawValue: kCMVideoCodecType_H264), hevc = Self(rawValue: kCMVideoCodecType_HEVC), jpeg = Self(rawValue: kCMVideoCodecType_JPEG), mpeg4AAC = Self(rawValue: 0x6161_6320), linearPCM = Self(rawValue: 0x6c70_636d) }
  public let mediaType: MediaType, mediaSubType: MediaSubType, dimensions: CMVideoDimensions
  public init(_mediaType: MediaType, subType: MediaSubType, dimensions: CMVideoDimensions) { mediaType = _mediaType; mediaSubType = subType; self.dimensions = dimensions }
}
public typealias CMVideoFormatDescription = CMFormatDescription
public typealias CMAudioFormatDescription = CMFormatDescription
public func CMFormatDescriptionGetMediaType(_ d: CMFormatDescription) -> CMMediaType { d.mediaType.rawValue }
public func CMFormatDescriptionGetMediaSubType(_ d: CMFormatDescription) -> UInt32 { d.mediaSubType.rawValue }
public func CMVideoFormatDescriptionGetDimensions(_ d: CMVideoFormatDescription) -> CMVideoDimensions { d.dimensions }

/// Only its name for now: nothing here captures or decodes into sample buffers.
public final class CMSampleBuffer: @unchecked Sendable {
  public let presentationTimeStamp: CMTime, duration: CMTime, formatDescription: CMFormatDescription?
  init(time: CMTime) { presentationTimeStamp = time; duration = .invalid; formatDescription = nil }
}
public func CMSampleBufferGetPresentationTimeStamp(_ b: CMSampleBuffer) -> CMTime { b.presentationTimeStamp }

// Linux Foundation's NSValue holds only a few types. A rectangle has room for the bits of a time.
extension NSValue {
  public convenience init(time t: CMTime) { self.init(rect: NSRect(x: Double(bitPattern: UInt64(bitPattern: t.value)), y: Double(t.timescale), width: Double(t.flags.rawValue), height: Double(t.epoch))) }
  public var timeValue: CMTime { let r = rectValue; return CMTime(value: Int64(bitPattern: Double(r.origin.x).bitPattern), timescale: Int32(r.origin.y), flags: CMTimeFlags(rawValue: UInt32(r.size.width)), epoch: Int64(r.size.height)) }
}
