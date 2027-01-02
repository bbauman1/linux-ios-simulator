// What C code asks of times and ranges: checks, descriptions, dictionaries, and moving times from one range to another.
import CoreFoundation
import Foundation

public func CMTIME_IS_VALID(_ t: CMTime) -> Bool { t.isValid }
public func CMTIME_IS_INVALID(_ t: CMTime) -> Bool { !t.isValid }
public func CMTIME_IS_POSITIVEINFINITY(_ t: CMTime) -> Bool { t.isPositiveInfinity }
public func CMTIME_IS_NEGATIVEINFINITY(_ t: CMTime) -> Bool { t.isNegativeInfinity }
public func CMTIME_IS_INDEFINITE(_ t: CMTime) -> Bool { t.isIndefinite }
public func CMTIME_IS_NUMERIC(_ t: CMTime) -> Bool { t.isNumeric }
public func CMTIME_HAS_BEEN_ROUNDED(_ t: CMTime) -> Bool { t.isNumeric && t.flags.contains(.hasBeenRounded) }
public func CMTIMERANGE_IS_VALID(_ r: CMTimeRange) -> Bool { r.isValid }
public func CMTIMERANGE_IS_INVALID(_ r: CMTimeRange) -> Bool { !r.isValid }
public func CMTIMERANGE_IS_INDEFINITE(_ r: CMTimeRange) -> Bool { r.isIndefinite }
public func CMTIMERANGE_IS_EMPTY(_ r: CMTimeRange) -> Bool { r.isEmpty }

public func CMTimeRangeContainsTimeRange(_ r: CMTimeRange, otherRange: CMTimeRange) -> Bool { r.containsTimeRange(otherRange) }
public func CMTimeRangeGetIntersection(_ r: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { r.intersection(otherRange) }
public func CMTimeRangeGetUnion(_ r: CMTimeRange, otherRange: CMTimeRange) -> CMTimeRange { r.union(otherRange) }
public func CMTimeClampToRange(_ t: CMTime, range r: CMTimeRange) -> CMTime { t.isValid && r.isValid && !r.isEmpty ? min(max(t, r.start), r.end) : .invalid }
public func CMTimeMapDurationFromRangeToRange(_ d: CMTime, fromRange a: CMTimeRange, toRange b: CMTimeRange) -> CMTime {
  guard d.isNumeric, a.isValid, b.isValid, a.duration.isNumeric, b.duration.isNumeric, a.duration.value != 0 else { return .invalid }
  // Exact where the fraction fits
  func gcd(_ x: Int128, _ y: Int128) -> Int128 { y == 0 ? x : gcd(y, x % y) }
  let (up, over) = (Int128(d.value) * Int128(b.duration.value)).multipliedReportingOverflow(by: Int128(a.duration.timescale))
  let (down, under) = (Int128(d.timescale) * Int128(b.duration.timescale)).multipliedReportingOverflow(by: Int128(a.duration.value))
  if !over, !under {
    let g = max(1, gcd(Int128(up.magnitude), Int128(down.magnitude)))
    if let value = Int64(exactly: up / g), let scale = Int32(exactly: down / g) { return CMTime(value: value, timescale: scale) }
  }
  return CMTime(seconds: d.seconds * b.duration.seconds / a.duration.seconds, preferredTimescale: max(d.timescale, b.duration.timescale, 65536))
}
public func CMTimeMapTimeFromRangeToRange(_ t: CMTime, fromRange a: CMTimeRange, toRange b: CMTimeRange) -> CMTime {
  guard t.isNumeric else { return t }
  let moved = CMTimeMapDurationFromRangeToRange(t - a.start, fromRange: a, toRange: b)
  return moved.isValid ? b.start + moved : .invalid
}

nonisolated(unsafe) public let kCMTimeValueKey: CFString = "value", kCMTimeScaleKey: CFString = "timescale", kCMTimeEpochKey: CFString = "epoch", kCMTimeFlagsKey: CFString = "flags"
nonisolated(unsafe) public let kCMTimeRangeStartKey: CFString = "start", kCMTimeRangeDurationKey: CFString = "duration"
nonisolated(unsafe) public let kCMTimeMappingSourceKey: CFString = "source", kCMTimeMappingTargetKey: CFString = "target"
private func entries(_ t: CMTime) -> NSDictionary {
  ["value": NSNumber(value: t.value), "timescale": NSNumber(value: t.timescale), "epoch": NSNumber(value: t.epoch), "flags": NSNumber(value: t.flags.rawValue)] as NSDictionary
}
private func entries(_ r: CMTimeRange) -> NSDictionary { ["start": entries(r.start), "duration": entries(r.duration)] as NSDictionary }
private func time(_ d: NSDictionary?) -> CMTime {
  guard let d, let v = d["value"] as? NSNumber, let s = d["timescale"] as? NSNumber, let f = d["flags"] as? NSNumber else { return .invalid }
  return CMTime(value: v.int64Value, timescale: s.int32Value, flags: CMTimeFlags(rawValue: f.uint32Value), epoch: (d["epoch"] as? NSNumber)?.int64Value ?? 0)
}
public func CMTimeCopyAsDictionary(_ t: CMTime, allocator: CFAllocator? = nil) -> CFDictionary? { entries(t) }
public func CMTimeMakeFromDictionary(_ d: CFDictionary?) -> CMTime { time(d.map { $0 as NSDictionary }) }
public func CMTimeRangeCopyAsDictionary(_ r: CMTimeRange, allocator: CFAllocator? = nil) -> CFDictionary? { entries(r) }
public func CMTimeRangeMakeFromDictionary(_ d: CFDictionary) -> CMTimeRange {
  let d = d as NSDictionary; return CMTimeRange(start: time(d["start"] as? NSDictionary), duration: time(d["duration"] as? NSDictionary))
}
public func CMTimeMappingCopyAsDictionary(_ m: CMTimeMapping, allocator: CFAllocator? = nil) -> CFDictionary? { ["source": entries(m.source), "target": entries(m.target)] as NSDictionary }

private func words(_ t: CMTime) -> String {
  if !t.isValid { return "{INVALID}" }; if t.isPositiveInfinity { return "{+INFINITY}" }; if t.isNegativeInfinity { return "{-INFINITY}" }; if t.isIndefinite { return "{INDEFINITE}" }
  return "{\(t.value)/\(t.timescale) = \(String(format: "%.3f", t.seconds))\(t.flags.contains(.hasBeenRounded) ? ", rounded" : "")}"
}
private func words(_ r: CMTimeRange) -> String { "{\(words(r.start)), \(words(r.duration))}" }
private func words(_ m: CMTimeMapping) -> String { "{\(words(m.source)), \(words(m.target))}" }
private func show(_ s: String) { FileHandle.standardError.write(Data((s + "\n").utf8)) }
public func CMTimeCopyDescription(allocator: CFAllocator? = nil, time: CMTime) -> CFString? { words(time) as NSString as CFString }
public func CMTimeRangeCopyDescription(allocator: CFAllocator? = nil, range: CMTimeRange) -> CFString? { words(range) as NSString as CFString }
public func CMTimeMappingCopyDescription(allocator: CFAllocator? = nil, mapping: CMTimeMapping) -> CFString? { words(mapping) as NSString as CFString }
public func CMTimeShow(_ t: CMTime) { show(words(t)) }
public func CMTimeRangeShow(_ r: CMTimeRange) { show(words(r)) }
public func CMTimeMappingShow(_ m: CMTimeMapping) { show(words(m)) }
