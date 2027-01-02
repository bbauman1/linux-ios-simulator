import CoreAudioTypes
import CoreFoundation
import Dispatch
import Foundation
internal import SimSound

// Audio queues. Recording gives silence at the right pace, since there is no microphone. Compressed sound is decoded when its buffer is handed in. Kinds that can't be decoded are silent for as long as they last.

public typealias AudioQueueRef = OpaquePointer
public typealias AudioQueueTimelineRef = OpaquePointer
public typealias AudioQueueBufferRef = UnsafeMutablePointer<AudioQueueBuffer>
public typealias AudioQueueOutputCallback = @Sendable (UnsafeMutableRawPointer?, AudioQueueRef, AudioQueueBufferRef) -> Void
public typealias AudioQueueInputCallback = @Sendable (UnsafeMutableRawPointer?, AudioQueueRef, AudioQueueBufferRef, UnsafePointer<AudioTimeStamp>, UInt32, UnsafePointer<AudioStreamPacketDescription>?) -> Void
public typealias AudioQueuePropertyListenerProc = @Sendable (UnsafeMutableRawPointer?, AudioQueueRef, AudioQueuePropertyID) -> Void
public typealias AudioQueueOutputCallbackBlock = (AudioQueueRef, AudioQueueBufferRef) -> Void
public typealias AudioQueueInputCallbackBlock = (AudioQueueRef, AudioQueueBufferRef, UnsafePointer<AudioTimeStamp>, UInt32, UnsafePointer<AudioStreamPacketDescription>?) -> Void
public struct AudioQueueBuffer {
  public let mAudioDataBytesCapacity: UInt32; public let mAudioData: UnsafeMutableRawPointer; public var mAudioDataByteSize: UInt32; public var mUserData: UnsafeMutableRawPointer?
  public let mPacketDescriptionCapacity: UInt32; public let mPacketDescriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?; public var mPacketDescriptionCount: UInt32
}
public struct AudioQueueParameterEvent: Sendable { public var mID: AudioQueueParameterID = 0, mValue: AudioQueueParameterValue = 0; public init() {}; public init(mID: AudioQueueParameterID, mValue: AudioQueueParameterValue) { self.mID = mID; self.mValue = mValue } }
public struct AudioQueueLevelMeterState: Sendable { public var mAveragePower: Float32 = 0, mPeakPower: Float32 = 0; public init() {}; public init(mAveragePower: Float32, mPeakPower: Float32) { self.mAveragePower = mAveragePower; self.mPeakPower = mPeakPower } }

private final class Queue: @unchecked Sendable {
  let about: AudioStreamBasicDescription, records: Bool, lock = NSCondition()
  var id: AudioQueueRef { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  var played: AudioQueueOutputCallbackBlock?, recorded: AudioQueueInputCallbackBlock?
  var calls: (@escaping () -> Void) -> Void = { $0() }
  var buffers: [AudioQueueBufferRef] = [], waiting: [AudioQueueBufferRef] = [], parameters: [AudioQueueParameterID: Float32] = [kAudioQueueParam_Volume: 1, kAudioQueueParam_PlayRate: 1], listeners: [(AudioQueuePropertyID, AudioQueuePropertyListenerProc, UnsafeMutableRawPointer?)] = []
  enum State { case stopped, running, paused, stopping }
  var state = State.stopped, frames = 0.0, thread = false, disposed = false, metering: UInt32 = 0, levels: [AudioQueueLevelMeterState]
  init(_ about: AudioStreamBasicDescription, records: Bool) { self.about = about; self.records = records; levels = Array(repeating: .init(), count: Int(about.mChannelsPerFrame)) }
  static func of(_ id: AudioQueueRef) -> Queue { Unmanaged<Queue>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }

  /// The samples of the waiting buffers whose packets are compressed
  private var decoded: [AudioQueueBufferRef: [[Float]]] = [:]
  lazy var decoder: _SoundDecoder? = records || SampleFormat(about) != nil ? nil : _SoundDecoder(about)
  func decode(_ buffer: AudioQueueBufferRef, _ packets: Int, _ descriptions: UnsafePointer<AudioStreamPacketDescription>?) {
    guard let decoder, let descriptions else { return }
    let bytes = UnsafeRawBufferPointer(start: buffer.pointee.mAudioData, count: Int(buffer.pointee.mAudioDataByteSize)); var all: [[Float]] = []
    for i in 0..<packets {
      let start = Int(descriptions[i].mStartOffset), end = start + Int(descriptions[i].mDataByteSize); guard start >= 0, start <= end, end <= bytes.count else { break }
      let part = decoder.decode(UnsafeRawBufferPointer(rebasing: bytes[start..<end])); if all.isEmpty { all = part } else { for c in all.indices where c < part.count { all[c] += part[c] } }
    }
    decoded[buffer] = all
  }
  func length(_ buffer: AudioQueueBufferRef) -> Double {
    if let sound = decoded[buffer] { return Double(sound.map(\.count).min() ?? 0) }
    let one = buffer.pointee
    if about.mBytesPerFrame > 0 { return Double(one.mAudioDataByteSize / about.mBytesPerFrame) }
    if about.mBytesPerPacket > 0 { return Double(one.mAudioDataByteSize / about.mBytesPerPacket * max(about.mFramesPerPacket, 1)) }
    return (0..<Int(one.mPacketDescriptionCount)).reduce(0) { $0 + Double(about.mFramesPerPacket > 0 ? about.mFramesPerPacket : one.mPacketDescriptions![$1].mVariableFramesInPacket) }
  }
  /// Sound that is played goes to the mixer, which asks for it. `used` is how far the first buffer has been heard.
  private var voice: OpaquePointer?, used = 0.0
  private var speed: Double { about.mSampleRate * Double(max(parameters[kAudioQueueParam_PlayRate] ?? 1, 0.1)) }
  func setSpeed() { if let voice { simsound_voice_set_rate(voice, speed) } }
  private func give(_ out: UnsafeMutablePointer<Float>, _ wanted: Int) {
    lock.lock(); defer { lock.unlock() }
    let volume = max(0, parameters[kAudioQueueParam_Volume] ?? 1), pan = min(max(parameters[kAudioQueueParam_Pan] ?? 0, -1), 1), sides = [volume * min(1, 1 - pan), volume * min(1, 1 + pan)]
    var made = 0
    while made < wanted, state == .running || state == .stopping {
      guard let buffer = waiting.first else { if state == .stopping { state = .stopped; changed(kAudioQueueProperty_IsRunning) }; break }
      let all = Int(length(buffer)), from = Int(used), many = min(wanted - made, all - from), list = AudioBufferList.allocate(maximumBuffers: 1); defer { free(list.unsafeMutablePointer) }
      if from == 0, metering != 0 { measure(buffer) }
      list[0] = .init(mNumberChannels: about.mChannelsPerFrame, mDataByteSize: buffer.pointee.mAudioDataByteSize, mData: buffer.pointee.mAudioData)
      if many > 0, let sound = decoded[buffer] {
        let left = sound[0], right = sound.count > 1 ? sound[1] : left
        for i in 0..<many { out[(made + i) * 2] = left[from + i] * sides[0]; out[(made + i) * 2 + 1] = right[from + i] * sides[1] }
      } else if many > 0, let sound = Channels(about, list) {
        let right = sound.starts.count > 1 ? 1 : 0
        for i in 0..<min(many, sound.frames - from) { out[(made + i) * 2] = Float(sound.read(0, from + i)) * sides[0]; out[(made + i) * 2 + 1] = Float(sound.read(right, from + i)) * sides[1] }
      }
      made += max(many, 0); used += Double(max(many, 0)); frames += Double(max(many, 0))
      if Int(used) >= all { waiting.removeFirst(); decoded[buffer] = nil; used = 0; calls { [self] in played?(id, buffer) } }
    }
  }
  /// Called with the lock held. The mixer keeps the queue until it is stopped.
  private func play() {
    guard voice == nil else { return }
    let me = Unmanaged.passRetained(self)
    voice = simsound_voice_start_with_rate({ context, out, frames, _ in Unmanaged<Queue>.fromOpaque(context!).takeUnretainedValue().give(out!, Int(frames)) }, me.toOpaque(), speed, UInt32(max(64, min(about.mSampleRate / 100, 4096))))
  }
  /// Ends the mixer's use of a queue that has stopped. Called without the lock.
  func rest() {
    let old = lock.withLock { () -> OpaquePointer? in guard state == .stopped || disposed else { return nil }; defer { voice = nil }; return voice }
    guard let old else { return }
    simsound_voice_stop(old); Unmanaged.passUnretained(self).release()
  }
  /// The queue lives on while its thread does.
  func run() {
    if !records { return play() }
    guard !thread else { lock.broadcast(); return }
    thread = true; Thread.detachNewThread { [self] in work() }
  }
  private func work() {
    var due = DispatchTime.now()
    lock.lock(); defer { thread = false; lock.unlock() }
    while !disposed {
      if state == .paused || (state == .running && waiting.isEmpty) { lock.wait(); due = max(due, .now()); continue }
      if state == .stopping && waiting.isEmpty { state = .stopped; changed(kAudioQueueProperty_IsRunning) }
      if state == .stopped { return }
      let buffer = waiting.removeFirst(), many = records ? Double(buffer.pointee.mAudioDataBytesCapacity / max(about.mBytesPerFrame, 1)) : length(buffer)
      if !records, metering != 0 { measure(buffer) }
      due = due + .nanoseconds(Int(many / max(about.mSampleRate, 1) / Double(max(parameters[kAudioQueueParam_PlayRate] ?? 1, 0.1)) * 1e9))
      while state != .stopped, !disposed, DispatchTime.now() < due { let left = Double(due.uptimeNanoseconds &- DispatchTime.now().uptimeNanoseconds) / 1e9; if left > 1e6 { break }; _ = lock.wait(until: Date(timeIntervalSinceNow: left)); if state == .paused { due = .now() + left; while state == .paused, !disposed { lock.wait(); due = .now() + left } } }
      if disposed { return }
      let start = frames; frames += many
      if records {
        guard state != .stopped else { calls { [self] in give(buffer, 0, start) }; continue }
        listen(buffer, Int(many), Int64(start)); if metering != 0 { measure(buffer) }; calls { [self] in give(buffer, UInt32(many), start) }
      } else { lock.unlock(); calls { [self] in played?(id, buffer) }; lock.lock() }
    }
  }
  /// Fills a buffer from the microphone.
  private func listen(_ buffer: AudioQueueBufferRef, _ frames: Int, _ start: Int64) {
    buffer.pointee.mAudioDataByteSize = UInt32(frames) * about.mBytesPerFrame; let list = AudioBufferList.allocate(maximumBuffers: 1); defer { free(list.unsafeMutablePointer) }
    list[0] = .init(mNumberChannels: about.mChannelsPerFrame, mDataByteSize: buffer.pointee.mAudioDataByteSize, mData: buffer.pointee.mAudioData)
    var heard = [Float](repeating: 0, count: frames); simsound_microphone_read(&heard, UInt32(frames), start, about.mSampleRate)
    if let out = Channels(about, list) { for channel in out.starts.indices { for i in 0..<min(frames, out.frames) { out.write(Double(heard[i]), channel, i) } } }
  }
  private func give(_ buffer: AudioQueueBufferRef, _ frames: UInt32, _ start: Double) {
    buffer.pointee.mAudioDataByteSize = frames * about.mBytesPerFrame; var at = AudioTimeStamp(); at.mSampleTime = start; at.mHostTime = DispatchTime.now().uptimeNanoseconds; at.mFlags = [.sampleTimeValid, .hostTimeValid]
    recorded?(id, buffer, &at, frames, nil)
  }
  private func measure(_ buffer: AudioQueueBufferRef) {
    let list = AudioBufferList.allocate(maximumBuffers: 1); defer { free(list.unsafeMutablePointer) }
    list[0] = .init(mNumberChannels: about.mChannelsPerFrame, mDataByteSize: buffer.pointee.mAudioDataByteSize, mData: buffer.pointee.mAudioData); guard let all = Channels(about, list), all.frames > 0 else { return }
    for channel in levels.indices { var sum = 0.0, peak = 0.0; for i in 0..<all.frames { let one = abs(all.read(channel, i)); sum += one * one; peak = max(peak, one) }; levels[channel] = .init(mAveragePower: Float((sum / Double(all.frames)).squareRoot()), mPeakPower: Float(peak)) }
  }
  func changed(_ property: AudioQueuePropertyID) { for (wanted, call, user) in listeners where wanted == property { calls { [self] in call(user, id, property) } } }
  /// Gives back what is still waiting. Called with the lock held.
  func empty() { let all = waiting; waiting = []; decoded = [:]; decoder?.reset(); used = 0; for buffer in all { calls { [self] in if records { give(buffer, 0, frames) } else { played?(id, buffer) } } } }
  deinit { for buffer in buffers { destroy(buffer) } }
  func destroy(_ buffer: AudioQueueBufferRef) { buffer.pointee.mAudioData.deallocate(); buffer.pointee.mPacketDescriptions?.deallocate(); buffer.deallocate() }
}
/// Callbacks come on the run loop that the caller names, or on a thread of the queue.
private func on(_ loop: CFRunLoop?, _ mode: CFString?) -> (@escaping () -> Void) -> Void {
  guard let loop else { let own = DispatchQueue(label: "AudioQueue"); return { block in nonisolated(unsafe) let block = block; own.async { block() } } }
  let mode = mode ?? CFRunLoopMode.commonModes.rawValue
  return { block in CFRunLoopPerformBlock(loop, mode, block); CFRunLoopWakeUp(loop) }
}
private func new(_ format: UnsafePointer<AudioStreamBasicDescription>, records: Bool, _ out: UnsafeMutablePointer<AudioQueueRef?>, _ set: (Queue) -> Void) -> OSStatus {
  guard format.pointee.mSampleRate > 0, format.pointee.mChannelsPerFrame > 0 else { return kAudioFormatUnsupportedDataFormatError }
  if records, SampleFormat(format.pointee) == nil { return kAudioFormatUnsupportedDataFormatError }
  let queue = Queue(format.pointee, records: records); set(queue); out.pointee = OpaquePointer(Unmanaged.passRetained(queue).toOpaque()); return noErr
}
public func AudioQueueNewOutput(_ format: UnsafePointer<AudioStreamBasicDescription>, _ callback: @escaping AudioQueueOutputCallback, _ user: UnsafeMutableRawPointer?, _ loop: CFRunLoop?, _ mode: CFString?, _ flags: UInt32, _ out: UnsafeMutablePointer<AudioQueueRef?>) -> OSStatus {
  new(format, records: false, out) { $0.played = { callback(user, $0, $1) }; $0.calls = on(loop, mode) }
}
public func AudioQueueNewInput(_ format: UnsafePointer<AudioStreamBasicDescription>, _ callback: @escaping AudioQueueInputCallback, _ user: UnsafeMutableRawPointer?, _ loop: CFRunLoop?, _ mode: CFString?, _ flags: UInt32, _ out: UnsafeMutablePointer<AudioQueueRef?>) -> OSStatus {
  new(format, records: true, out) { $0.recorded = { callback(user, $0, $1, $2, $3, $4) }; $0.calls = on(loop, mode) }
}
public func AudioQueueNewOutputWithDispatchQueue(_ out: UnsafeMutablePointer<AudioQueueRef?>, _ format: UnsafePointer<AudioStreamBasicDescription>, _ flags: UInt32, _ queue: DispatchQueue, _ block: @escaping AudioQueueOutputCallbackBlock) -> OSStatus {
  new(format, records: false, out) { $0.played = block; $0.calls = { block in nonisolated(unsafe) let block = block; queue.async { block() } } }
}
public func AudioQueueNewInputWithDispatchQueue(_ out: UnsafeMutablePointer<AudioQueueRef?>, _ format: UnsafePointer<AudioStreamBasicDescription>, _ flags: UInt32, _ queue: DispatchQueue, _ block: @escaping AudioQueueInputCallbackBlock) -> OSStatus {
  new(format, records: true, out) { $0.recorded = block; $0.calls = { block in nonisolated(unsafe) let block = block; queue.async { block() } } }
}
@discardableResult public func AudioQueueDispose(_ id: AudioQueueRef, _ immediately: Bool) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); if queue.state != .stopped { queue.state = .stopped; queue.changed(kAudioQueueProperty_IsRunning) }; queue.disposed = true; queue.waiting = []; queue.lock.broadcast(); queue.lock.unlock(); queue.rest()
  Unmanaged<Queue>.fromOpaque(UnsafeRawPointer(id)).release(); return noErr
}
public func AudioQueueAllocateBuffer(_ id: AudioQueueRef, _ size: UInt32, _ out: UnsafeMutablePointer<AudioQueueBufferRef?>) -> OSStatus { AudioQueueAllocateBufferWithPacketDescriptions(id, size, 0, out) }
public func AudioQueueAllocateBufferWithPacketDescriptions(_ id: AudioQueueRef, _ size: UInt32, _ packets: UInt32, _ out: UnsafeMutablePointer<AudioQueueBufferRef?>) -> OSStatus {
  let made = AudioQueueBufferRef.allocate(capacity: 1), queue = Queue.of(id)
  made.initialize(to: .init(mAudioDataBytesCapacity: size, mAudioData: .allocate(byteCount: max(Int(size), 1), alignment: 16), mAudioDataByteSize: 0, mUserData: nil, mPacketDescriptionCapacity: packets, mPacketDescriptions: packets > 0 ? .allocate(capacity: Int(packets)) : nil, mPacketDescriptionCount: 0))
  queue.lock.withLock { queue.buffers.append(made) }; out.pointee = made; return noErr
}
@discardableResult public func AudioQueueFreeBuffer(_ id: AudioQueueRef, _ buffer: AudioQueueBufferRef) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock() }
  guard let at = queue.buffers.firstIndex(of: buffer) else { return kAudioQueueErr_InvalidBuffer }; if queue.waiting.contains(buffer) { return kAudioQueueErr_BufferInQueue }
  queue.buffers.remove(at: at); queue.destroy(buffer); return noErr
}
@discardableResult public func AudioQueueEnqueueBuffer(_ id: AudioQueueRef, _ buffer: AudioQueueBufferRef, _ packets: UInt32, _ descriptions: UnsafePointer<AudioStreamPacketDescription>?) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock() }
  guard !queue.disposed else { return kAudioQueueErr_DisposalPending }; guard queue.buffers.contains(buffer) else { return kAudioQueueErr_InvalidBuffer }
  if queue.waiting.contains(buffer) { return kAudioQueueErr_BufferEnqueuedTwice }; if !queue.records, buffer.pointee.mAudioDataByteSize == 0 { return kAudioQueueErr_BufferEmpty }
  if packets > 0, let descriptions, let own = buffer.pointee.mPacketDescriptions, UnsafePointer(own) != descriptions { let many = min(packets, buffer.pointee.mPacketDescriptionCapacity); own.update(from: descriptions, count: Int(many)); buffer.pointee.mPacketDescriptionCount = many }
  if !queue.records, packets > 0 || buffer.pointee.mPacketDescriptionCount > 0 { queue.decode(buffer, Int(packets > 0 ? packets : buffer.pointee.mPacketDescriptionCount), descriptions ?? buffer.pointee.mPacketDescriptions.map { UnsafePointer($0) }) }
  queue.waiting.append(buffer); queue.lock.broadcast(); return noErr
}
@discardableResult public func AudioQueueEnqueueBufferWithParameters(_ id: AudioQueueRef, _ buffer: AudioQueueBufferRef, _ packets: UInt32, _ descriptions: UnsafePointer<AudioStreamPacketDescription>?, _ trimStart: UInt32, _ trimEnd: UInt32, _ count: UInt32, _ values: UnsafePointer<AudioQueueParameterEvent>?, _ start: UnsafePointer<AudioTimeStamp>?, _ actual: UnsafeMutablePointer<AudioTimeStamp>?) -> OSStatus {
  if let values { for i in 0..<Int(count) { AudioQueueSetParameter(id, values[i].mID, values[i].mValue) } }; return AudioQueueEnqueueBuffer(id, buffer, packets, descriptions)
}
@discardableResult public func AudioQueueStart(_ id: AudioQueueRef, _ start: UnsafePointer<AudioTimeStamp>?) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock() }; let was = queue.state; if was == .stopped { queue.frames = 0 }
  queue.state = .running; if was == .stopped { queue.changed(kAudioQueueProperty_IsRunning) }; queue.run(); return noErr
}
@discardableResult public func AudioQueuePrime(_ id: AudioQueueRef, _ frames: UInt32, _ out: UnsafeMutablePointer<UInt32>?) -> OSStatus { let queue = Queue.of(id); out?.pointee = queue.lock.withLock { UInt32(queue.waiting.reduce(0) { $0 + queue.length($1) }) }; return noErr }
@discardableResult public func AudioQueueStop(_ id: AudioQueueRef, _ immediately: Bool) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock(); queue.rest() }; guard queue.state != .stopped else { return noErr }
  if immediately || queue.records { queue.state = .stopped; queue.empty(); queue.changed(kAudioQueueProperty_IsRunning) } else { queue.state = .stopping }
  queue.lock.broadcast(); return noErr
}
@discardableResult public func AudioQueuePause(_ id: AudioQueueRef) -> OSStatus { let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock() }; if queue.state == .running { queue.state = .paused; queue.lock.broadcast() }; return noErr }
@discardableResult public func AudioQueueFlush(_ id: AudioQueueRef) -> OSStatus { noErr }
@discardableResult public func AudioQueueReset(_ id: AudioQueueRef) -> OSStatus { let queue = Queue.of(id); queue.lock.lock(); queue.empty(); queue.lock.unlock(); return noErr }
@discardableResult public func AudioQueueSetParameter(_ id: AudioQueueRef, _ parameter: AudioQueueParameterID, _ value: AudioQueueParameterValue) -> OSStatus {
  guard [kAudioQueueParam_Volume, kAudioQueueParam_PlayRate, kAudioQueueParam_Pitch, kAudioQueueParam_VolumeRampTime, kAudioQueueParam_Pan].contains(parameter) else { return kAudioQueueErr_InvalidParameter }
  let queue = Queue.of(id); queue.lock.withLock { queue.parameters[parameter] = value; if parameter == kAudioQueueParam_PlayRate { queue.setSpeed() } }; return noErr
}
public func AudioQueueGetParameter(_ id: AudioQueueRef, _ parameter: AudioQueueParameterID, _ out: UnsafeMutablePointer<AudioQueueParameterValue>) -> OSStatus { let queue = Queue.of(id); out.pointee = queue.lock.withLock { queue.parameters[parameter] ?? 0 }; return noErr }
public func AudioQueueGetPropertySize(_ id: AudioQueueRef, _ property: AudioQueuePropertyID, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus {
  switch property {
  case kAudioQueueProperty_IsRunning, kAudioQueueProperty_EnableLevelMetering, kAudioQueueProperty_DeviceNumberChannels, kAudioQueueProperty_MaximumOutputPacketSize: out.pointee = 4
  case kAudioQueueProperty_DeviceSampleRate: out.pointee = 8
  case kAudioQueueProperty_StreamDescription: out.pointee = 40
  case kAudioQueueProperty_CurrentLevelMeter, kAudioQueueProperty_CurrentLevelMeterDB: out.pointee = Queue.of(id).about.mChannelsPerFrame * 8
  default: return kAudioQueueErr_InvalidProperty
  }
  return noErr
}
public func AudioQueueGetProperty(_ id: AudioQueueRef, _ property: AudioQueuePropertyID, _ out: UnsafeMutableRawPointer, _ size: UnsafeMutablePointer<UInt32>) -> OSStatus {
  let queue = Queue.of(id), bad = kAudioQueueErr_InvalidPropertySize; queue.lock.lock(); defer { queue.lock.unlock() }
  switch property {
  case kAudioQueueProperty_IsRunning: return give(UInt32(queue.state == .stopped ? 0 : 1), size, out, bad)
  case kAudioQueueProperty_EnableLevelMetering: return give(queue.metering, size, out, bad)
  case kAudioQueueProperty_DeviceNumberChannels: return give(UInt32(2), size, out, bad)
  case kAudioQueueProperty_DeviceSampleRate: return give(48000.0, size, out, bad)
  case kAudioQueueProperty_MaximumOutputPacketSize: return give(queue.about.mBytesPerPacket, size, out, bad)
  case kAudioQueueProperty_StreamDescription: return give(queue.about, size, out, bad)
  case kAudioQueueProperty_CurrentLevelMeter, kAudioQueueProperty_CurrentLevelMeterDB:
    guard queue.metering != 0 else { return kAudioQueueErr_InvalidPropertyValue }
    func decibels(_ level: Float) -> Float { level > 0 ? max(20 * log10(level), -120) : -120 }
    let all = property == kAudioQueueProperty_CurrentLevelMeter ? queue.levels : queue.levels.map { .init(mAveragePower: decibels($0.mAveragePower), mPeakPower: decibels($0.mPeakPower)) }
    return give(all.withUnsafeBytes { Data($0) }, size, out, bad)
  default: return kAudioQueueErr_InvalidProperty
  }
}
@discardableResult public func AudioQueueSetProperty(_ id: AudioQueueRef, _ property: AudioQueuePropertyID, _ data: UnsafeRawPointer, _ size: UInt32) -> OSStatus {
  let queue = Queue.of(id)
  switch property {
  case kAudioQueueProperty_EnableLevelMetering: queue.lock.withLock { queue.metering = data.load(as: UInt32.self) }; return noErr
  case kAudioQueueProperty_MagicCookie: queue.lock.withLock { queue.decoder?.cookie = Data(bytes: data, count: Int(size)) }; return noErr
  case kAudioQueueProperty_ChannelLayout, kAudioQueueProperty_CurrentDevice, kAudioQueueProperty_DecodeBufferSizeFrames, kAudioQueueProperty_EnableTimePitch, kAudioQueueProperty_TimePitchAlgorithm, kAudioQueueProperty_TimePitchBypass: return noErr
  default: return kAudioQueueErr_InvalidProperty
  }
}
@discardableResult public func AudioQueueAddPropertyListener(_ id: AudioQueueRef, _ property: AudioQueuePropertyID, _ call: @escaping AudioQueuePropertyListenerProc, _ user: UnsafeMutableRawPointer?) -> OSStatus { let queue = Queue.of(id); queue.lock.withLock { queue.listeners.append((property, call, user)) }; return noErr }
/// Swift can't tell functions apart, so the context names the listener.
@discardableResult public func AudioQueueRemovePropertyListener(_ id: AudioQueueRef, _ property: AudioQueuePropertyID, _ call: @escaping AudioQueuePropertyListenerProc, _ user: UnsafeMutableRawPointer?) -> OSStatus { let queue = Queue.of(id); queue.lock.withLock { queue.listeners.removeAll { $0.0 == property && $0.2 == user } }; return noErr }
public func AudioQueueCreateTimeline(_ id: AudioQueueRef, _ out: UnsafeMutablePointer<AudioQueueTimelineRef?>) -> OSStatus { out.pointee = id; return noErr }
@discardableResult public func AudioQueueDisposeTimeline(_ id: AudioQueueRef, _ timeline: AudioQueueTimelineRef) -> OSStatus { noErr }
public func AudioQueueGetCurrentTime(_ id: AudioQueueRef, _ timeline: AudioQueueTimelineRef?, _ out: UnsafeMutablePointer<AudioTimeStamp>?, _ discontinuity: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus {
  let queue = Queue.of(id); queue.lock.lock(); defer { queue.lock.unlock() }; guard queue.state != .stopped else { return kAudioQueueErr_InvalidRunState }
  var at = AudioTimeStamp(); at.mSampleTime = queue.frames; at.mHostTime = DispatchTime.now().uptimeNanoseconds; at.mFlags = [.sampleTimeValid, .hostTimeValid]; out?.pointee = at; discontinuity?.pointee = false; return noErr
}
public func AudioQueueDeviceGetCurrentTime(_ id: AudioQueueRef, _ out: UnsafeMutablePointer<AudioTimeStamp>) -> OSStatus { AudioQueueGetCurrentTime(id, nil, out, nil) }

// MARK: What formats are

private func name(_ about: AudioStreamBasicDescription) -> String {
  switch about.mFormatID {
  case kAudioFormatLinearPCM:
    let float = about.mFormatFlags & kAudioFormatFlagIsFloat != 0
    return "Linear PCM, \(about.mBitsPerChannel) bit \(about.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 ? "big" : "little")-endian \(float ? "floating point" : about.mFormatFlags & kAudioFormatFlagIsSignedInteger != 0 ? "signed integer" : "unsigned integer")" + (about.mChannelsPerFrame > 0 ? ", \(about.mChannelsPerFrame) channel\(about.mChannelsPerFrame == 1 ? "" : "s"), \(Int(about.mSampleRate)) Hz" : "")
  case kAudioFormatMPEG4AAC: return "MPEG-4 AAC"; case kAudioFormatMPEGLayer3: return "MPEG Layer 3"; case kAudioFormatAppleLossless: return "Apple Lossless"; case kAudioFormatFLAC: return "FLAC"; case kAudioFormatOpus: return "Opus"; case kAudioFormatULaw: return "µ-Law 2:1"; case kAudioFormatALaw: return "A-Law 2:1"
  default: return ""
  }
}
public func AudioFormatGetPropertyInfo(_ property: AudioFormatPropertyID, _ specifierSize: UInt32, _ specifier: UnsafeRawPointer?, _ size: UnsafeMutablePointer<UInt32>) -> OSStatus {
  switch property {
  case kAudioFormatProperty_FormatInfo: size.pointee = 40; case kAudioFormatProperty_FormatName: size.pointee = 8
  case kAudioFormatProperty_FormatIsVBR, kAudioFormatProperty_FormatIsExternallyFramed, kAudioFormatProperty_NumberOfChannelsForLayout: size.pointee = 4
  case kAudioFormatProperty_EncodeFormatIDs, kAudioFormatProperty_DecodeFormatIDs: size.pointee = 12
  default: return kAudioFormatUnsupportedPropertyError
  }
  return noErr
}
public func AudioFormatGetProperty(_ property: AudioFormatPropertyID, _ specifierSize: UInt32, _ specifier: UnsafeRawPointer?, _ size: UnsafeMutablePointer<UInt32>?, _ out: UnsafeMutableRawPointer?) -> OSStatus {
  guard let size, let out else { return kAudioFormatBadPropertySizeError }
  let bad = kAudioFormatBadPropertySizeError
  switch property {
  case kAudioFormatProperty_FormatInfo:
    var about = out.load(as: AudioStreamBasicDescription.self)
    switch about.mFormatID { case kAudioFormatMPEG4AAC: about.mFramesPerPacket = 1024; case kAudioFormatMPEGLayer3: about.mFramesPerPacket = 1152; case kAudioFormatAppleLossless, kAudioFormatFLAC: about.mFramesPerPacket = 4096
    case kAudioFormatULaw, kAudioFormatALaw: about.mBitsPerChannel = 8; about.mFramesPerPacket = 1; about.mBytesPerFrame = about.mChannelsPerFrame; about.mBytesPerPacket = about.mChannelsPerFrame
    case kAudioFormatLinearPCM: break; default: return kAudioFormatUnknownFormatError }
    return give(about, size, out, bad)
  case kAudioFormatProperty_FormatName: guard let specifier, specifierSize >= 40 else { return kAudioFormatBadSpecifierSizeError }; return give(Unmanaged<CFString>.passRetained(name(specifier.load(as: AudioStreamBasicDescription.self)) as NSString), size, out, bad)
  case kAudioFormatProperty_FormatIsVBR, kAudioFormatProperty_FormatIsExternallyFramed: guard let specifier, specifierSize >= 40 else { return kAudioFormatBadSpecifierSizeError }; return give(UInt32([kAudioFormatLinearPCM, kAudioFormatULaw, kAudioFormatALaw].contains(specifier.load(as: AudioStreamBasicDescription.self).mFormatID) ? 0 : 1), size, out, bad)
  case kAudioFormatProperty_NumberOfChannelsForLayout: guard let specifier, specifierSize >= 12 else { return kAudioFormatBadSpecifierSizeError }; let tag = specifier.load(as: UInt32.self); return give(tag == 0 ? specifier.load(fromByteOffset: 8, as: UInt32.self) : AudioChannelLayoutTag_GetNumberOfChannels(tag), size, out, bad)
  case kAudioFormatProperty_EncodeFormatIDs, kAudioFormatProperty_DecodeFormatIDs: return give([kAudioFormatLinearPCM, kAudioFormatULaw, kAudioFormatALaw].withUnsafeBytes { Data($0) }, size, out, bad)
  default: return kAudioFormatUnsupportedPropertyError
  }
}
