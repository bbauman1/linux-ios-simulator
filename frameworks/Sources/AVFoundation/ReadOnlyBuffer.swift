import AudioToolbox
import Foundation

/// Sound that nobody changes any more, so that every thread may read it. New in iOS 27.
public struct AVReadOnlyAudioPCMBuffer: @unchecked Sendable {
  private let buffer: AVAudioPCMBuffer
  /// For this module, which only reads it
  var _buffer: AVAudioPCMBuffer { buffer }
  public init(unsafeRetaining buffer: sending AVAudioPCMBuffer) { self.buffer = buffer }
  public init(copying buffer: AVAudioPCMBuffer) {
    let copy = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: buffer.frameCapacity)!; copy.frameLength = buffer.frameLength
    for (to, from) in zip(UnsafeMutableAudioBufferListPointer(copy.mutableAudioBufferList), UnsafeMutableAudioBufferListPointer(buffer.mutableAudioBufferList)) { if let to = to.mData, let from = from.mData { to.copyMemory(from: from, byteCount: Int(buffer.frameLength) * buffer.format.width * buffer.stride) } }
    self.buffer = copy
  }
  /// The closure fills the list, and may make its byte sizes smaller.
  public init(format: AVAudioFormat, frameCapacity: Int, initializingWith: (UnsafeMutablePointer<AudioBufferList>) throws -> Void) throws {
    guard let size = UInt32(exactly: frameCapacity), let new = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: size) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudio_ParamError)) }
    new.frameLength = size; try initializingWith(new.mutableAudioBufferList)
    if let first = UnsafeMutableAudioBufferListPointer(new.mutableAudioBufferList).first { new.frameLength = min(size, first.mDataByteSize / UInt32(format.width * new.stride)) }
    buffer = new
  }
  public var format: AVAudioFormat { buffer.format }
  public var frameCapacity: Int { Int(buffer.frameCapacity) }
  public var frameLength: Int { Int(buffer.frameLength) }
  public var stride: Int { buffer.stride }
  /// One channel's samples, or, if the channels take turns, everything from its first sample on.
  public enum ChannelData: ~Escapable { case float(Span<Float>), int16(Span<Int16>), int32(Span<Int32>) }
  @_lifetime(borrow self) public func channelData(_ index: Int) -> ChannelData {
    precondition(index >= 0 && index < Int(format.channelCount), "no such channel"); let count = frameLength == 0 ? 0 : frameLength * stride - (format.isInterleaved ? index : 0)
    if let all = buffer.floatChannelData { let span = Span(_unsafeStart: UnsafePointer(all[index]), count: count); return .float(_overrideLifetime(span, borrowing: self)) }
    if let all = buffer.int16ChannelData { let span = Span(_unsafeStart: UnsafePointer(all[index]), count: count); return .int16(_overrideLifetime(span, borrowing: self)) }
    guard let all = buffer.int32ChannelData else { preconditionFailure("not a format of samples") }
    let span = Span(_unsafeStart: UnsafePointer(all[index]), count: count); return .int32(_overrideLifetime(span, borrowing: self))
  }
  public func withUnsafeAudioBufferList<R>(_ body: (UnsafePointer<AudioBufferList>) throws -> R) rethrows -> R { try withExtendedLifetime(buffer) { try body(buffer.audioBufferList) } }
}
extension AVAudioPCMBuffer {
  /// A buffer of the app's own with the same sound
  public convenience init(copying buffer: AVReadOnlyAudioPCMBuffer) {
    self.init(pcmFormat: buffer.format, frameCapacity: AVAudioFrameCount(buffer.frameCapacity))!; frameLength = AVAudioFrameCount(buffer.frameLength)
    buffer.withUnsafeAudioBufferList { list in
      for (to, from) in zip(UnsafeMutableAudioBufferListPointer(mutableAudioBufferList), UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: list))) { if let to = to.mData, let data = from.mData { to.copyMemory(from: data, byteCount: Int(from.mDataByteSize)) } }
    }
  }
}
extension AVAudioFile {
  public func write(from buffer: AVReadOnlyAudioPCMBuffer) throws { try write(from: buffer._buffer) }
  /// At most that many frames from framePosition on
  public func read(frameCount: AVAudioFrameCount) throws -> AVReadOnlyAudioPCMBuffer {
    guard let new = AVAudioPCMBuffer(pcmFormat: processingFormat, frameCapacity: frameCount) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudio_ParamError)) }
    try read(into: new, frameCount: frameCount); nonisolated(unsafe) let filled = new; return AVReadOnlyAudioPCMBuffer(unsafeRetaining: filled)
  }
}
extension AVAudioPlayerNode {
  public func scheduleBuffer(_ buffer: AVReadOnlyAudioPCMBuffer, atTime when: AVAudioTime? = nil, options: AVAudioPlayerNodeBufferOptions = [], completionCallbackType: AVAudioPlayerNodeCompletionCallbackType = .dataConsumed, completionHandler: (@Sendable () -> Void)? = nil) {
    scheduleBuffer(buffer._buffer, at: when, options: options, completionCallbackType: completionCallbackType) { _ in completionHandler?() }
  }
}
extension AVAudioNode {
  public func installAudioTap(onBus bus: AVAudioNodeBus, bufferSize: AVAudioFrameCount, format: AVAudioFormat?, tapProvider: @escaping @Sendable (AVReadOnlyAudioPCMBuffer, AVAudioTime) -> Void) throws {
    guard bus >= 0, bus < numberOfOutputs else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kAudioUnitErr_InvalidElement)) }
    guard !isTapped(bus) else { throw NSError(domain: "com.apple.coreaudio.avfaudio", code: Int(kAudioUnitErr_PropertyNotWritable)) }
    installTap(onBus: bus, bufferSize: bufferSize, format: format) { buffer, time in nonisolated(unsafe) let buffer = buffer; tapProvider(AVReadOnlyAudioPCMBuffer(unsafeRetaining: buffer), time) }
  }
}
