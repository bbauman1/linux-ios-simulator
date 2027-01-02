// The functions of Core Media that take structures of C functions. CoreMedia.more.h has the structures, whose fields are 8 bytes apart here.
import CoreFoundation
import Foundation

private typealias Object = UnsafeMutableRawPointer
private func object<T: AnyObject>(_ p: UnsafeRawPointer, _: T.Type = T.self) -> T { Unmanaged<T>.fromOpaque(p).takeUnretainedValue() }
private func raw(_ o: AnyObject) -> Object { Unmanaged.passUnretained(o).toOpaque() }
private func field<T>(_ p: UnsafeRawPointer, _ i: Int, _: T.Type = T.self) -> T { p.load(fromByteOffset: i * 8, as: T.self) }
/// Hands an object to a caller who releases it.
private func give(_ o: AnyObject?, _ out: UnsafeMutableRawPointer?) { out?.storeBytes(of: o.map { Unmanaged.passRetained($0).toOpaque() }, as: Object?.self) }

private func source(_ p: UnsafeRawPointer?) -> CMBlockBufferCustomBlockSource? {
  guard let p else { return nil }
  typealias Make = @convention(c) (Object?, Int) -> Object?; typealias Free = @convention(c) (Object?, Object, Int) -> Void
  var s = CMBlockBufferCustomBlockSource(); s.refCon = field(p, 3, Object?.self)
  if let f = field(p, 1, Make?.self) { s.AllocateBlock = { f($0, $1) } }; if let f = field(p, 2, Free?.self) { s.FreeBlock = { f($0, $1, $2) } }
  return s
}
@_cdecl("CMBlockBufferAppendMemoryBlock") public func _c_CMBlockBufferAppendMemoryBlock(_ b: UnsafeRawPointer?, _ memory: UnsafeMutableRawPointer?, _ length: Int, _ allocator: UnsafeRawPointer?, _ custom: UnsafeRawPointer?, _ offset: Int, _ count: Int, _ flags: UInt32) -> Int32 {
  guard let b else { return -12731 }; let a = allocator.map { object($0, CFAllocator.self) }, block: CMBlockBuffer = object(b)
  guard var s = source(custom) else { return CMBlockBufferAppendMemoryBlock(block, memoryBlock: memory, length: length, blockAllocator: a, customBlockSource: nil, offsetToData: offset, dataLength: count, flags: flags) }
  return CMBlockBufferAppendMemoryBlock(block, memoryBlock: memory, length: length, blockAllocator: a, customBlockSource: &s, offsetToData: offset, dataLength: count, flags: flags)
}
@_cdecl("CMBlockBufferCreateWithMemoryBlock") public func _c_CMBlockBufferCreateWithMemoryBlock(_: UnsafeRawPointer?, _ memory: UnsafeMutableRawPointer?, _ length: Int, _ allocator: UnsafeRawPointer?, _ custom: UnsafeRawPointer?, _ offset: Int, _ count: Int, _ flags: UInt32, _ out: UnsafeMutableRawPointer?) -> Int32 {
  var b: CMBlockBuffer?; _ = CMBlockBufferCreateEmpty(allocator: nil, capacity: 1, flags: flags, blockBufferOut: &b)
  let r = _c_CMBlockBufferAppendMemoryBlock(raw(b!), memory, length, allocator, custom, offset, count, flags); if r == 0 { give(b, out) }; return r
}
@_cdecl("CMBlockBufferCreateContiguous") public func _c_CMBlockBufferCreateContiguous(_: UnsafeRawPointer?, _ from: UnsafeRawPointer?, _: UnsafeRawPointer?, _: UnsafeRawPointer?, _ offset: Int, _ count: Int, _ flags: UInt32, _ out: UnsafeMutableRawPointer?) -> Int32 {
  guard let from else { return -12731 }; var b: CMBlockBuffer?
  let r = CMBlockBufferCreateContiguous(allocator: nil, sourceBuffer: object(from), blockAllocator: nil, customBlockSource: nil, offsetToData: offset, dataLength: count, flags: flags, blockBufferOut: &b); if r == 0 { give(b, out) }; return r
}

@_cdecl("MTAudioProcessingTapCreate") public func _c_MTAudioProcessingTapCreate(_: UnsafeRawPointer?, _ p: UnsafeRawPointer?, _ flags: UInt32, _ out: UnsafeMutableRawPointer?) -> Int32 {
  typealias Begin = @convention(c) (Object, Object?, UnsafeMutablePointer<Object?>) -> Void; typealias End = @convention(c) (Object) -> Void
  typealias Prepare = @convention(c) (Object, Int, UnsafePointer<AudioStreamBasicDescription>) -> Void
  typealias Process = @convention(c) (Object, Int, UInt32, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<Int>, UnsafeMutablePointer<UInt32>) -> Void
  guard let p, let process = field(p, 6, Process?.self) else { return -12780 }
  var c = MTAudioProcessingTapCallbacks(version: p.load(as: Int32.self), clientInfo: field(p, 1, Object?.self), process: { process(raw($0), $1, $2, $3, $4, $5) })
  if let f = field(p, 2, Begin?.self) { c.`init` = { f(raw($0), $1, $2) } }; if let f = field(p, 3, End?.self) { c.finalize = { f(raw($0)) } }
  if let f = field(p, 4, Prepare?.self) { c.prepare = { f(raw($0), $1, $2) } }; if let f = field(p, 5, End?.self) { c.unprepare = { f(raw($0)) } }
  var tap: MTAudioProcessingTap?; let r = MTAudioProcessingTapCreate(nil, &c, flags, &tap); if r == 0 { give(tap, out) }; return r
}

private typealias Time = @convention(c) (Object, Object?) -> CMTime
private typealias Ready = @convention(c) (Object, Object?) -> Bool
private typealias Size = @convention(c) (Object, Object?) -> Int
private typealias Compare = @convention(c) (Object, Object, Object?) -> Int
@_cdecl("CMBufferQueueCreate") public func _c_CMBufferQueueCreate(_: UnsafeRawPointer?, _ capacity: Int, _ p: UnsafeRawPointer?, _ out: UnsafeMutableRawPointer?) -> Int32 {
  guard let p, let length = field(p, 4, Time?.self) else { return -12761 }
  func time(_ i: Int) -> CMBufferGetTimeCallback? { field(p, i, Time?.self).map { f in { f(raw($0 as AnyObject), $1) } } }
  let note = field(p, 7, UnsafeRawPointer?.self).map { Unmanaged<CFString>.fromOpaque($0) }
  var c = CMBufferCallbacks(version: p.load(as: UInt32.self), refcon: field(p, 1, Object?.self), getDecodeTimeStamp: time(2), getPresentationTimeStamp: time(3), getDuration: { length(raw($0 as AnyObject), $1) },
    isDataReady: field(p, 5, Ready?.self).map { f in { f(raw($0 as AnyObject), $1) } }, compare: field(p, 6, Compare?.self).map { f in { CFComparisonResult(rawValue: f(raw($0 as AnyObject), raw($1 as AnyObject), $2)) ?? .compareEqualTo } },
    dataBecameReadyNotification: note, getSize: p.load(as: UInt32.self) > 0 ? field(p, 8, Size?.self).map { f in { f(raw($0 as AnyObject), $1) } } : nil)
  var q: CMBufferQueue?; let r = CMBufferQueueCreate(allocator: nil, capacity: capacity, callbacks: &c, queueOut: &q); if r == 0 { give(q, out) }; return r
}
private func table(sorted: Bool) -> UnsafeRawPointer {
  let p = UnsafeMutableRawPointer.allocate(byteCount: 72, alignment: 8); p.initializeMemory(as: UInt8.self, repeating: 0, count: 72); p.storeBytes(of: 1, as: UInt32.self)
  let decode: Time = { a, _ in object(a, CMSampleBuffer.self).decodeTimeStamp }, shown: Time = { a, _ in object(a, CMSampleBuffer.self).presentationTimeStamp }, length: Time = { a, _ in object(a, CMSampleBuffer.self).duration }
  let ready: Ready = { a, _ in object(a, CMSampleBuffer.self).isReady }, size: Size = { a, _ in object(a, CMSampleBuffer.self).totalSampleSize }
  let order: Compare = { a, b, _ in Int(CMTimeCompare(object(a, CMSampleBuffer.self).outputPresentationTimeStamp, object(b, CMSampleBuffer.self).outputPresentationTimeStamp)) }
  p.storeBytes(of: decode, toByteOffset: 16, as: Time.self); p.storeBytes(of: shown, toByteOffset: 24, as: Time.self); p.storeBytes(of: length, toByteOffset: 32, as: Time.self); p.storeBytes(of: ready, toByteOffset: 40, as: Ready.self)
  if sorted { p.storeBytes(of: order, toByteOffset: 48, as: Compare.self) }; p.storeBytes(of: size, toByteOffset: 64, as: Size.self); return UnsafeRawPointer(p)
}
private nonisolated(unsafe) let plain = table(sorted: false), inOrder = table(sorted: true)
@_cdecl("CMBufferQueueGetCallbacksForUnsortedSampleBuffers") public func _c_CMBufferQueueGetCallbacksForUnsortedSampleBuffers() -> UnsafeRawPointer { plain }
@_cdecl("CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS") public func _c_CMBufferQueueGetCallbacksForSampleBuffersSortedByOutputPTS() -> UnsafeRawPointer { inOrder }
