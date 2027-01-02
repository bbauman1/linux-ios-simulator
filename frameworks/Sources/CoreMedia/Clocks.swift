import Foundation

// Clocks, and timebases that run from them at a rate of their own.

public typealias CMClockOrTimebase = CFTypeRef
public let kCMSyncError_MissingRequiredParameter: OSStatus = -12752, kCMSyncError_InvalidParameter: OSStatus = -12753, kCMSyncError_AllocationFailed: OSStatus = -12754, kCMSyncError_RateMustBeNonZero: OSStatus = -12755
public let kCMTimebaseError_MissingRequiredParameter: OSStatus = -12748, kCMTimebaseError_InvalidParameter: OSStatus = -12749, kCMTimebaseError_AllocationFailed: OSStatus = -12750

public protocol CMSyncProtocol {
  var time: CMTime { get }
  /// How fast this runs compared with real time
  var _simRate: Double { get }
}
extension CMSyncProtocol {
  public func rate(relativeTo other: any CMSyncProtocol) -> Float64 { other._simRate == 0 ? 0 : _simRate / other._simRate }
  public func convertTime(_ t: CMTime, to other: any CMSyncProtocol) -> CMTime {
    guard _simRate != 0 else { return .invalid }
    return CMTimeAdd(other.time, CMTimeMultiplyByFloat64(CMTimeSubtract(t, time), multiplier: other._simRate / _simRate))
  }
  public func mightDrift(relativeTo other: any CMSyncProtocol) -> Bool { false }
}

/// Every clock here is the machine's, in nanoseconds since it started.
public final class CMClock: Hashable, CMSyncProtocol, @unchecked Sendable {
  public static let hostTimeClock = CMClock()
  public var time: CMTime { CMTime(value: CMTimeValue(DispatchTime.now().uptimeNanoseconds), timescale: 1_000_000_000) }
  public var _simRate: Double { 1 }
  public static func convertHostTimeToSystemUnits(_ t: CMTime) -> UInt64 { UInt64(max(0, CMTimeConvertScale(t, timescale: 1_000_000_000, method: .default).value)) }
  public static func == (a: CMClock, b: CMClock) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

/// Starts at zero and standing still.
public final class CMTimebase: Hashable, CMSyncProtocol, @unchecked Sendable {
  private let lock = NSLock(), clock: CMClock?, parent: CMTimebase?
  private var anchor = CMTime.zero, from: CMTime, speed = 0.0
  public init(sourceClock: CMClock) throws { (clock, parent, from) = (sourceClock, nil, sourceClock.time) }
  public init(sourceTimebase: CMTimebase) throws { (clock, parent, from) = (nil, sourceTimebase, sourceTimebase.time) }
  private var now: CMTime { parent?.time ?? clock!.time }
  private func at(_ t: CMTime) -> CMTime { speed == 0 ? anchor : CMTimeAdd(anchor, CMTimeMultiplyByFloat64(CMTimeSubtract(t, from), multiplier: speed)) }
  public var sourceClock: CMClock? { clock }
  public var sourceTimebase: CMTimebase? { parent }
  public var ultimateSourceClock: CMClock { clock ?? parent!.ultimateSourceClock }
  public var time: CMTime { let n = now; return lock.withLock { at(n) } }
  public var rate: Float64 { lock.withLock { speed } }
  public var effectiveRate: Float64 { rate * (parent?.effectiveRate ?? 1) }
  public var _simRate: Double { effectiveRate }
  public func setTime(_ t: CMTime) throws { let n = now; lock.withLock { (anchor, from) = (t, n) } }
  public func setRate(_ r: Float64) throws { let n = now; lock.withLock { (anchor, from, speed) = (at(n), n, r) } }
  public func setAnchorTime(_ t: CMTime, immediateSourceTime s: CMTime) throws { lock.withLock { (anchor, from) = (t, s) } }
  public func setRate(_ r: Float64, anchorTime t: CMTime, immediateSourceTime s: CMTime) throws { lock.withLock { (anchor, from, speed) = (t, s, r) } }
  public static func == (a: CMTimebase, b: CMTimebase) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
}

public func CMClockGetHostTimeClock() -> CMClock { .hostTimeClock }
public func CMClockGetTime(_ c: CMClock) -> CMTime { c.time }
public func CMClockMightDrift(_ c: CMClock, otherClock: CMClock) -> Bool { false }
public func CMClockInvalidate(_ c: CMClock) {}
public func CMClockConvertHostTimeToSystemUnits(_ t: CMTime) -> UInt64 { CMClock.convertHostTimeToSystemUnits(t) }
public func CMClockMakeHostTimeFromSystemUnits(_ t: UInt64) -> CMTime { CMTime(value: CMTimeValue(t), timescale: 1_000_000_000) }
@discardableResult public func CMTimebaseCreateWithSourceClock(allocator: CFAllocator?, sourceClock: CMClock, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { out.pointee = try? CMTimebase(sourceClock: sourceClock); return 0 }
@discardableResult public func CMTimebaseCreateWithMasterClock(allocator: CFAllocator?, masterClock: CMClock, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { CMTimebaseCreateWithSourceClock(allocator: allocator, sourceClock: masterClock, timebaseOut: out) }
@discardableResult public func CMTimebaseCreateWithSourceTimebase(allocator: CFAllocator?, sourceTimebase: CMTimebase, timebaseOut out: UnsafeMutablePointer<CMTimebase?>) -> OSStatus { out.pointee = try? CMTimebase(sourceTimebase: sourceTimebase); return 0 }
/// The clock or the timebase that it follows
public func CMTimebaseCopySource(_ t: CMTimebase) -> CMClockOrTimebase { t.sourceTimebase.map { $0 as CMClockOrTimebase } ?? t.ultimateSourceClock }
public func CMTimebaseCopySourceClock(_ t: CMTimebase) -> CMClock? { t.sourceClock }
public func CMTimebaseCopySourceTimebase(_ t: CMTimebase) -> CMTimebase? { t.sourceTimebase }
public func CMTimebaseCopyUltimateSourceClock(_ t: CMTimebase) -> CMClock { t.ultimateSourceClock }
public func CMTimebaseGetTime(_ t: CMTimebase) -> CMTime { t.time }
public func CMTimebaseGetRate(_ t: CMTimebase) -> Float64 { t.rate }
public func CMTimebaseGetEffectiveRate(_ t: CMTimebase) -> Float64 { t.effectiveRate }
@discardableResult public func CMTimebaseSetTime(_ t: CMTimebase, time: CMTime) -> OSStatus { try? t.setTime(time); return 0 }
@discardableResult public func CMTimebaseSetRate(_ t: CMTimebase, rate: Float64) -> OSStatus { try? t.setRate(rate); return 0 }
@discardableResult public func CMTimebaseSetAnchorTime(_ t: CMTimebase, timebaseTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { try? t.setAnchorTime(timebaseTime, immediateSourceTime: immediateSourceTime); return 0 }
@discardableResult public func CMTimebaseSetRateAndAnchorTime(_ t: CMTimebase, rate: Float64, anchorTime: CMTime, immediateSourceTime: CMTime) -> OSStatus { try? t.setRate(rate, anchorTime: anchorTime, immediateSourceTime: immediateSourceTime); return 0 }
public func CMSyncGetTime(_ c: CMClockOrTimebase) -> CMTime { ((c as Any) as? any CMSyncProtocol)?.time ?? .invalid }
public func CMSyncGetRelativeRate(_ c: CMClockOrTimebase, relativeTo other: CMClockOrTimebase) -> Float64 {
  guard let a = (c as Any) as? any CMSyncProtocol, let b = (other as Any) as? any CMSyncProtocol else { return 0 }
  return a.rate(relativeTo: b)
}
public func CMSyncConvertTime(_ t: CMTime, from: CMClockOrTimebase, to: CMClockOrTimebase) -> CMTime {
  guard let a = (from as Any) as? any CMSyncProtocol, let b = (to as Any) as? any CMSyncProtocol else { return .invalid }
  return a.convertTime(t, to: b)
}

// MARK: Less common


extension CMClock {
  /// For other clocks than the machine's, which there are none of here
  public func invalidate() {}
  public static func convertSystemUnitsToHostTime(_ units: UInt64) -> CMTime { CMTime(value: CMTimeValue(units), timescale: 1_000_000_000) }
}
extension CMSyncProtocol {
  /// A moment in both, and how fast this runs compared with the other
  public func rateAndAnchorTime(relativeTo other: any CMSyncProtocol) throws -> (rate: Float64, anchorTime: CMTime, referenceTime: CMTime) { (rate(relativeTo: other), time, other.time) }
}
extension CMTimebase {
  public var source: any CMSyncProtocol { sourceTimebase ?? sourceClock! }
  public var timeAndRate: (time: CMTime, rate: Float64) { (time, rate) }
  public var masterClock: CMClock? { sourceClock }
  public var masterTimebase: CMTimebase? { sourceTimebase }
  public var ultimateMasterClock: CMClock { ultimateSourceClock }
  public func setAnchorTime(_ t: CMTime, referenceTime: CMTime) throws { try setAnchorTime(t, immediateSourceTime: referenceTime) }
  public func setRateAndAnchorTime(rate: Float64, anchorTime: CMTime, referenceTime: CMTime) throws { try setRate(rate, anchorTime: anchorTime, immediateSourceTime: referenceTime) }
  public func notificationBarrier() throws {}
}
