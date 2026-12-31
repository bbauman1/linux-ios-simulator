// Media Toolbox: audio taps, with which an app changes or listens to what a player plays (AVMutableAudioMixInputParameters.audioTapProcessor).
@_exported import Foundation
import CoreAudioTypes
import CoreFoundation
import CoreMedia

public typealias MTAudioProcessingTapCreationFlags = UInt32
public typealias MTAudioProcessingTapFlags = UInt32
public typealias MTAudioProcessingTapInitCallback = (MTAudioProcessingTap, UnsafeMutableRawPointer?, UnsafeMutablePointer<UnsafeMutableRawPointer?>) -> Void
public typealias MTAudioProcessingTapPrepareCallback = (MTAudioProcessingTap, CMItemCount, UnsafePointer<AudioStreamBasicDescription>) -> Void
public typealias MTAudioProcessingTapProcessCallback = (MTAudioProcessingTap, CMItemCount, MTAudioProcessingTapFlags, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<CMItemCount>, UnsafeMutablePointer<MTAudioProcessingTapFlags>) -> Void
public typealias MTAudioProcessingTapUnprepareCallback = (MTAudioProcessingTap) -> Void
public typealias MTAudioProcessingTapFinalizeCallback = (MTAudioProcessingTap) -> Void
public struct MTAudioProcessingTapCallbacks: @unchecked Sendable {
  public var version: Int32, clientInfo: UnsafeMutableRawPointer?, `init`: MTAudioProcessingTapInitCallback?, finalize: MTAudioProcessingTapFinalizeCallback?
  public var prepare: MTAudioProcessingTapPrepareCallback?, unprepare: MTAudioProcessingTapUnprepareCallback?, process: MTAudioProcessingTapProcessCallback
  public init(version: Int32, clientInfo: UnsafeMutableRawPointer?, `init` start: MTAudioProcessingTapInitCallback?, finalize: MTAudioProcessingTapFinalizeCallback?, prepare: MTAudioProcessingTapPrepareCallback?, unprepare: MTAudioProcessingTapUnprepareCallback?, process: @escaping MTAudioProcessingTapProcessCallback) {
    (self.version, self.clientInfo, self.`init`, self.finalize, self.prepare, self.unprepare, self.process) = (version, clientInfo, start, finalize, prepare, unprepare, process)
  }
}
public let kMTAudioProcessingTapCallbacksVersion_0: Int32 = 0
public let kMTAudioProcessingTapCreationFlag_PreEffects: MTAudioProcessingTapCreationFlags = 1, kMTAudioProcessingTapCreationFlag_PostEffects: MTAudioProcessingTapCreationFlags = 2
public let kMTAudioProcessingTapFlag_StartOfStream: MTAudioProcessingTapFlags = 0x100, kMTAudioProcessingTapFlag_EndOfStream: MTAudioProcessingTapFlags = 0x200

public final class MTAudioProcessingTap: Hashable, @unchecked Sendable {
  private let calls: MTAudioProcessingTapCallbacks
  fileprivate var storage: UnsafeMutableRawPointer?
  /// The samples of the block that is being processed, two channels side by side
  private var source: UnsafeMutablePointer<Float>?, frames = 0, prepared = false, begins = true
  fileprivate init(_ c: MTAudioProcessingTapCallbacks) { calls = c; c.`init`?(self, c.clientInfo, &storage) }
  /// `finalize` gets the tap itself, which can't be kept while it goes away. So a stand-in with the same storage is handed over.
  private init(last storage: UnsafeMutableRawPointer?) { calls = MTAudioProcessingTapCallbacks(version: 0, clientInfo: nil, init: nil, finalize: nil, prepare: nil, unprepare: nil) { _, _, _, _, _, _ in }; self.storage = storage }
  deinit { if let end = calls.finalize { end(MTAudioProcessingTap(last: storage)) } }
  public static func == (a: MTAudioProcessingTap, b: MTAudioProcessingTap) -> Bool { a === b }
  public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

  // What a player calls
  public func _prepare(rate: Double, longest: Int) {
    guard !prepared else { return }; prepared = true; begins = true
    var format = AudioStreamBasicDescription()
    format.mSampleRate = rate; format.mFormatID = kAudioFormatLinearPCM
    format.mFormatFlags = kAudioFormatFlagIsFloat | kAudioFormatFlagIsPacked | kAudioFormatFlagIsNonInterleaved
    format.mBytesPerPacket = 4; format.mFramesPerPacket = 1; format.mBytesPerFrame = 4; format.mChannelsPerFrame = 2; format.mBitsPerChannel = 32
    calls.prepare?(self, longest, &format)
  }
  public func _unprepare() { guard prepared else { return }; prepared = false; calls.unprepare?(self) }
  public func _process(_ samples: UnsafeMutablePointer<Float>, _ count: Int) {
    guard count > 0 else { return }
    source = samples; frames = count; defer { source = nil }
    let room = UnsafeMutablePointer<Float>.allocate(capacity: count * 2); room.initialize(repeating: 0, count: count * 2); defer { room.deallocate() }
    let list = AudioBufferList.allocate(maximumBuffers: 2); defer { free(list.unsafeMutablePointer) }
    for c in 0..<2 { list[c] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(count * 4), mData: UnsafeMutableRawPointer(room + c * count)) }
    var done = 0, flags: MTAudioProcessingTapFlags = 0
    calls.process(self, count, begins ? kMTAudioProcessingTapFlag_StartOfStream : 0, list.unsafeMutablePointer, &done, &flags)
    begins = false
    for c in 0..<2 {
      let from = list[c].mData?.assumingMemoryBound(to: Float.self), have = min(done, count, Int(list[c].mDataByteSize) / 4)
      for i in 0..<count { samples[i * 2 + c] = i < have ? from?[i] ?? 0 : 0 }
    }
  }
  fileprivate func fetch(_ wanted: Int, _ list: UnsafeMutableAudioBufferListPointer) -> Int? {
    guard let source else { return nil }
    let count = min(wanted, frames)
    for c in 0..<min(2, list.count) {
      // Without room of its own, the list gets ours, as on Apple's side.
      guard let to = list[c].mData?.assumingMemoryBound(to: Float.self) else { return nil }
      for i in 0..<count { to[i] = source[i * 2 + c] }
      list[c].mDataByteSize = UInt32(count * 4)
    }
    return count
  }
}
@discardableResult public func MTAudioProcessingTapCreate(_ allocator: CFAllocator?, _ callbacks: UnsafePointer<MTAudioProcessingTapCallbacks>, _ flags: MTAudioProcessingTapCreationFlags, _ tapOut: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus {
  guard flags == 1 || flags == 2 else { return -12780 }
  tapOut.pointee = MTAudioProcessingTap(callbacks.pointee); return 0
}
@discardableResult public func MTAudioProcessingTapCreateWithPreferredFormat(_ allocator: CFAllocator?, _ callbacks: UnsafePointer<MTAudioProcessingTapCallbacks>, _ flags: MTAudioProcessingTapCreationFlags, _ preferredFormat: CMAudioFormatDescription?, _ tapOut: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus {
  MTAudioProcessingTapCreate(allocator, callbacks, flags, tapOut)
}
/// Only works inside the process callback, as on Apple's side.
@discardableResult public func MTAudioProcessingTapGetSourceAudio(_ tap: MTAudioProcessingTap, _ numberFrames: CMItemCount, _ bufferListInOut: UnsafeMutablePointer<AudioBufferList>, _ flagsOut: UnsafeMutablePointer<MTAudioProcessingTapFlags>?, _ timeRangeOut: UnsafeMutablePointer<CMTimeRange>?, _ numberFramesOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus {
  guard let n = tap.fetch(numberFrames, UnsafeMutableAudioBufferListPointer(bufferListInOut)) else { return -12780 }
  flagsOut?.pointee = 0; numberFramesOut?.pointee = n; return 0
}
public func MTAudioProcessingTapGetStorage(_ tap: MTAudioProcessingTap) -> UnsafeMutableRawPointer { tap.storage ?? UnsafeMutableRawPointer(bitPattern: 8)! }

public func MTRegisterProfessionalVideoWorkflowFormatReaders() {}
public func MTCopyLocalizedNameForMediaType(_ type: CMMediaType) -> CFString? { nil }
public func MTCopyLocalizedNameForMediaSubType(_ type: CMMediaType, _ subType: FourCharCode) -> CFString? { nil }
