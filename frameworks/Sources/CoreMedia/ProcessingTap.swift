import CoreAudioTypes
import CoreFoundation
import Foundation

// MediaToolbox's audio processing taps: an app's own code in the way of a film's sound. They live here because AVFoundation comes before MediaToolbox, which passes them on.

public typealias MTAudioProcessingTapCreationFlags = UInt32
public typealias MTAudioProcessingTapFlags = UInt32
public typealias MTAudioProcessingTapInitCallback = @Sendable (MTAudioProcessingTap, UnsafeMutableRawPointer?, UnsafeMutablePointer<UnsafeMutableRawPointer?>) -> Void
public typealias MTAudioProcessingTapPrepareCallback = @Sendable (MTAudioProcessingTap, CMItemCount, UnsafePointer<AudioStreamBasicDescription>) -> Void
public typealias MTAudioProcessingTapProcessCallback = @Sendable (MTAudioProcessingTap, CMItemCount, MTAudioProcessingTapFlags, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<CMItemCount>, UnsafeMutablePointer<MTAudioProcessingTapFlags>) -> Void
public typealias MTAudioProcessingTapUnprepareCallback = @Sendable (MTAudioProcessingTap) -> Void
public typealias MTAudioProcessingTapFinalizeCallback = @Sendable (MTAudioProcessingTap) -> Void
public let kMTAudioProcessingTapCreationFlag_PreEffects: MTAudioProcessingTapCreationFlags = 1, kMTAudioProcessingTapCreationFlag_PostEffects: MTAudioProcessingTapCreationFlags = 2
public let kMTAudioProcessingTapFlag_StartOfStream: MTAudioProcessingTapFlags = 0x100, kMTAudioProcessingTapFlag_EndOfStream: MTAudioProcessingTapFlags = 0x200
public let kMTAudioProcessingTapCallbacksVersion_0: Int32 = 0

public struct MTAudioProcessingTapCallbacks: @unchecked Sendable {
  public var version: Int32
  public var clientInfo: UnsafeMutableRawPointer?
  public var `init`: MTAudioProcessingTapInitCallback?
  public var finalize: MTAudioProcessingTapFinalizeCallback?
  public var prepare: MTAudioProcessingTapPrepareCallback?
  public var unprepare: MTAudioProcessingTapUnprepareCallback?
  public var process: MTAudioProcessingTapProcessCallback
  public init(version: Int32, clientInfo: UnsafeMutableRawPointer? = nil, `init` begin: MTAudioProcessingTapInitCallback? = nil, finalize: MTAudioProcessingTapFinalizeCallback? = nil, prepare: MTAudioProcessingTapPrepareCallback? = nil, unprepare: MTAudioProcessingTapUnprepareCallback? = nil, process: @escaping MTAudioProcessingTapProcessCallback) {
    self.version = version; self.clientInfo = clientInfo; self.`init` = begin; self.finalize = finalize; self.prepare = prepare; self.unprepare = unprepare; self.process = process
  }
}

/// Left and right are buffers of their own, with 32-bit floats at 48,000 a second.
public final class MTAudioProcessingTap: NSObject, @unchecked Sendable {
  private let callbacks: MTAudioProcessingTapCallbacks
  fileprivate var storage: UnsafeMutableRawPointer?
  /// What is processed right now, for MTAudioProcessingTapGetSourceAudio
  private var source: [UnsafeMutablePointer<Float>] = [], room = 0, given = 0, flags: MTAudioProcessingTapFlags = 0, start = 0.0
  private let list = AudioBufferList.allocate(maximumBuffers: 2)

  fileprivate init(_ callbacks: MTAudioProcessingTapCallbacks) {
    self.callbacks = callbacks; super.init(); callbacks.`init`?(self, callbacks.clientInfo, &storage)
  }
  deinit { callbacks.finalize?(self); _free(); Foundation.free(list.unsafeMutablePointer) }
  private func _free() { source.forEach { $0.deallocate() }; source = []; room = 0 }

  /// Before the first sound, and after the last. For AVFoundation.
  public func _prepare(_ most: Int) {
    _free(); room = most; source = (0..<4).map { _ in let new = UnsafeMutablePointer<Float>.allocate(capacity: most); new.initialize(repeating: 0, count: most); return new }
    var format = AudioStreamBasicDescription(mSampleRate: 48000, mFormatID: 0x6C70_636D, mFormatFlags: 41, mBytesPerPacket: 4, mFramesPerPacket: 1, mBytesPerFrame: 4, mChannelsPerFrame: 2, mBitsPerChannel: 32, mReserved: 0)
    callbacks.prepare?(self, most, &format)
  }
  public func _unprepare() { callbacks.unprepare?(self) }
  /// Changes samples in place: left and right in turn.
  public func _process(_ samples: UnsafeMutablePointer<Float>, _ frames: Int, at seconds: Double, begins: Bool, ends: Bool) {
    guard frames <= room else { return }
    for i in 0..<frames { source[0][i] = samples[i * 2]; source[1][i] = samples[i * 2 + 1] }
    start = seconds; given = frames; flags = (begins ? kMTAudioProcessingTapFlag_StartOfStream : 0) | (ends ? kMTAudioProcessingTapFlag_EndOfStream : 0)
    for c in 0..<2 { list[c] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(frames * 4), mData: source[2 + c]); source[2 + c].update(repeating: 0, count: frames) }
    var made = 0, out: MTAudioProcessingTapFlags = 0
    callbacks.process(self, frames, flags, list.unsafeMutablePointer, &made, &out); made = max(0, min(made, frames))
    // The app may have put in buffers of its own.
    for c in 0..<2 { let from = list[min(c, list.count - 1)].mData?.assumingMemoryBound(to: Float.self); for i in 0..<frames { samples[i * 2 + c] = i < made ? from?[i] ?? 0 : 0 } }
    given = 0
  }
  fileprivate func read(_ frames: Int, _ to: UnsafeMutablePointer<AudioBufferList>, _ flags: UnsafeMutablePointer<MTAudioProcessingTapFlags>?, _ range: UnsafeMutablePointer<CMTimeRange>?, _ out: UnsafeMutablePointer<CMItemCount>?) -> OSStatus {
    guard room > 0, frames >= 0 else { return -12780 }  // only while it processes
    let count = min(frames, given), buffers = UnsafeMutableAudioBufferListPointer(to)
    for c in 0..<min(2, buffers.count) {
      if let data = buffers[c].mData { data.copyMemory(from: source[c], byteCount: count * 4) } else { buffers[c].mData = UnsafeMutableRawPointer(source[c]) }
      buffers[c].mNumberChannels = 1; buffers[c].mDataByteSize = UInt32(count * 4)
    }
    flags?.pointee = self.flags; out?.pointee = count
    range?.pointee = CMTimeRange(start: CMTime(seconds: start, preferredTimescale: 48000), duration: CMTime(value: Int64(count), timescale: 48000)); return 0
  }
}

public func MTAudioProcessingTapCreate(_ allocator: CFAllocator?, _ callbacks: UnsafePointer<MTAudioProcessingTapCallbacks>, _ flags: MTAudioProcessingTapCreationFlags, _ tapOut: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus {
  tapOut.pointee = MTAudioProcessingTap(callbacks.pointee); return 0
}
/// As Xcode 15 and older had it
public func MTAudioProcessingTapCreate(_ allocator: CFAllocator?, _ callbacks: UnsafePointer<MTAudioProcessingTapCallbacks>, _ flags: MTAudioProcessingTapCreationFlags, _ tapOut: UnsafeMutablePointer<Unmanaged<MTAudioProcessingTap>?>) -> OSStatus {
  tapOut.pointee = .passRetained(MTAudioProcessingTap(callbacks.pointee)); return 0
}
public func MTAudioProcessingTapCreateWithPreferredFormat(_ allocator: CFAllocator?, _ callbacks: UnsafePointer<MTAudioProcessingTapCallbacks>, _ flags: MTAudioProcessingTapCreationFlags, _ preferredFormat: CMAudioFormatDescription?, _ tapOut: UnsafeMutablePointer<MTAudioProcessingTap?>) -> OSStatus {
  MTAudioProcessingTapCreate(allocator, callbacks, flags, tapOut)
}
public func MTAudioProcessingTapGetSourceAudio(_ tap: MTAudioProcessingTap, _ numberFrames: CMItemCount, _ bufferListInOut: UnsafeMutablePointer<AudioBufferList>, _ flagsOut: UnsafeMutablePointer<MTAudioProcessingTapFlags>?, _ timeRangeOut: UnsafeMutablePointer<CMTimeRange>?, _ numberFramesOut: UnsafeMutablePointer<CMItemCount>?) -> OSStatus {
  tap.read(numberFrames, bufferListInOut, flagsOut, timeRangeOut, numberFramesOut)
}
/// What the app's init callback gave
public func MTAudioProcessingTapGetStorage(_ tap: MTAudioProcessingTap) -> UnsafeMutableRawPointer { tap.storage! }
public func MTAudioProcessingTapGetTypeID() -> CFTypeID { 0x4D54_4150 }
