@_spi(Simulator) import AudioToolbox
import Foundation
internal import SimSound

// The audio engine: nodes that ask each other for sound, from the output back to the players. The mixer's thread (SimSound) drives it.

// MARK: Sound between nodes

/// Some frames of sound, with an array for each channel.
final class Block {
  private(set) var channels: [UnsafeMutablePointer<Float>] = [], frames = 0
  private var room = 0
  deinit { channels.forEach { $0.deallocate() } }
  /// What was in it before is gone.
  func size(_ count: Int, _ frames: Int) {
    if count != channels.count || frames > room {
      channels.forEach { $0.deallocate() }; room = max(frames, room, 512); channels = (0..<count).map { _ in .allocate(capacity: room) }
    }
    self.frames = frames
  }
  func clear() { for channel in channels { channel.update(repeating: 0, count: frames) } }
  /// Takes over the sound of another one, whatever its channels: mono goes everywhere, and into mono goes the average.
  func copy(_ from: Block) {
    guard from.frames >= frames, from.channels.count == channels.count || from.channels.count == 1 else { clear(); add(from, [1, 1], [1, 1]); return }
    for c in channels.indices { channels[c].update(from: from.channels[from.channels.count == 1 ? 0 : c], count: frames) }
  }
  /// Adds the sound of another one. Loudness on the left and the right goes from one value to the other, so that nothing clicks.
  func add(_ from: Block, _ old: [Float], _ new: [Float]) {
    let count = min(frames, from.frames), have = from.channels.count; guard have > 0, count > 0 else { return }
    func add(_ source: UnsafeMutablePointer<Float>, _ to: UnsafeMutablePointer<Float>, _ a: Float, _ b: Float) {
      if a == b { if b == 1 { for i in 0..<count { to[i] += source[i] } } else if b != 0 { for i in 0..<count { to[i] += source[i] * b } }; return }
      let step = (b - a) / Float(count); for i in 0..<count { to[i] += source[i] * (a + step * Float(i + 1)) }
    }
    if channels.count == 1 { let part = 1 / Float(have); for c in 0..<have { add(from.channels[c], channels[0], old[c % 2] * part, new[c % 2] * part) } }
    else if have == 1 { for c in channels.indices.prefix(2) { add(from.channels[0], channels[c], old[c], new[c]) } }
    else { for c in 0..<have { let to = c < channels.count ? c : c % 2; add(from.channels[c], channels[to], old[c % 2], new[c % 2]) } }
  }
  func scale(_ old: Float, _ new: Float) {
    guard old != 1 || new != 1 else { return }
    let step = (new - old) / Float(max(frames, 1)); for channel in channels { for i in 0..<frames { channel[i] *= old + step * Float(i + 1) } }
  }
  /// For C: pointers to read and to write, and the number of channels.
  var inputs: [UnsafePointer<Float>?] { channels.map { UnsafePointer($0) } }
  var outputs: [UnsafeMutablePointer<Float>?] { channels }
}
/// Samples of any uncompressed kind as numbers from -1 to 1.
func unpack(_ from: UnsafeRawPointer, _ kind: AVAudioCommonFormat, _ stride: Int, _ count: Int, _ to: UnsafeMutablePointer<Float>, _ scale: Float = 1, adding: Bool = false) {
  if !adding {
    if kind == .pcmFormatFloat32 { let p = from.assumingMemoryBound(to: Float.self); for i in 0..<count { to[i] = p[i * stride] * scale }; return }
    to.update(repeating: 0, count: count)
  }
  switch kind {
  case .pcmFormatInt16: let p = from.assumingMemoryBound(to: Int16.self); for i in 0..<count { to[i] += Float(p[i * stride]) * (scale / 32768) }
  case .pcmFormatInt32: let p = from.assumingMemoryBound(to: Int32.self); for i in 0..<count { to[i] += Float(p[i * stride]) * (scale / 2_147_483_648) }
  case .pcmFormatFloat64: let p = from.assumingMemoryBound(to: Double.self); for i in 0..<count { to[i] += Float(p[i * stride]) * scale }
  default: let p = from.assumingMemoryBound(to: Float.self); for i in 0..<count { to[i] += p[i * stride] * scale }
  }
}
/// The same for frames of several channels, into a block of any others. `base` gives a channel's first sample.
func unpack(_ base: (Int) -> UnsafeRawPointer, _ format: AVAudioFormat, _ stride: Int, _ count: Int, into block: Block, at: Int) {
  let have = Int(format.channelCount)
  if block.channels.count == 1, have > 1 { for c in 0..<have { unpack(base(c), format.commonFormat, stride, count, block.channels[0] + at, 1 / Float(have), adding: true) } }
  else { for (c, to) in block.channels.enumerated() where c < have || have == 1 { unpack(base(min(c, have - 1)), format.commonFormat, stride, count, to + at) } }
}

/// Another rate for blocks.
final class Rate {
  private var state: OpaquePointer?, channels = 0
  private let made = Block()
  deinit { simsound_rate_close(state) }
  /// Asks once for the frames that it needs.
  func run(_ step: Double, _ frames: Int, _ count: Int, from: (Int) -> Block) -> Block {
    if channels != count { simsound_rate_close(state); state = simsound_rate_open(UInt32(count)); channels = count }
    let given = from(Int(simsound_rate_needs(state, step, UInt32(frames)))); made.size(count, frames)
    given.inputs.withUnsafeBufferPointer { a in made.outputs.withUnsafeBufferPointer { b in simsound_rate_run(state, step, a.baseAddress, UInt32(given.frames), b.baseAddress, UInt32(frames)) } }
    return made
  }
  func reset() { if state != nil { simsound_rate_reset(state) } }
}

struct Graph { var inputs: [ObjectIdentifier: [Int: Link]] = [:], nodes: [AVAudioNode] = [] }
/// One round, in which each node makes its next frames.
struct Round { let graph: Graph, number: UInt64, host: UInt64 }
/// A connection. The node before it works at the connection's rate.
final class Link {
  let from: AVAudioNode, bus: Int, format: AVAudioFormat, asked: Bool
  var gains: [Float]?
  lazy var speed = Rate()
  private let rate = Rate()
  init(_ from: AVAudioNode, _ bus: Int, _ format: AVAudioFormat, asked: Bool) { self.from = from; self.bus = bus; self.format = format; self.asked = asked }
  func pull(_ frames: Int, _ wanted: Double, _ round: Round) -> Block {
    if format.sampleRate == wanted { return from.output(bus, frames, round) }
    return rate.run(format.sampleRate / wanted, frames, from.width(bus)) { from.output(bus, $0, round) }
  }
}

final class Tap {
  let size: Int, format: AVAudioFormat, call: AVAudioNodeTapBlock
  private let rate = Rate(), lock = NSLock()
  private var waiting: [(AVAudioPCMBuffer, AVAudioTime)] = [], buffer: AVAudioPCMBuffer?, have = 0, first: Int64 = 0, host: UInt64 = 0
  init(_ size: AVAudioFrameCount, _ format: AVAudioFormat, _ call: @escaping AVAudioNodeTapBlock) {
    // From a tenth of a second to 0.4 s, as on iOS.
    self.size = max(1, Int(max(format.sampleRate * 0.1, min(format.sampleRate * 0.4, Double(size))))); self.format = format; self.call = call
  }
  /// What was heard before is still told, right away, as on iOS.
  func stop() { while tell() {} }
  @discardableResult private func tell() -> Bool { guard let (buffer, time) = lock.withLock({ waiting.isEmpty ? nil : waiting.removeFirst() }) else { return false }; call(buffer, time); return true }
  func hear(_ block: Block, _ from: Double, _ time: UInt64, _ queue: DispatchQueue) {
    var block = block
    if from != format.sampleRate {
      let given = block, step = from / format.sampleRate, frames = Int((Double(given.frames) / step + rest).rounded(.down)); rest += Double(given.frames) / step - Double(frames)
      block = rate.run(step, frames, given.channels.count) { needed in extra.size(given.channels.count, needed); extra.clear(); for c in given.channels.indices { extra.channels[c].update(from: given.channels[c], count: min(needed, given.frames)) }; return extra }
    }
    var at = 0
    while at < block.frames {
      let buffer = self.buffer ?? AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(size))!; if self.buffer == nil { self.buffer = buffer; have = 0; host = time + UInt64(Double(at) / format.sampleRate * 1e9) }
      let count = min(size - have, block.frames - at), many = Int(format.channelCount), given = block.channels
      if format.commonFormat == .pcmFormatFloat32, let to = buffer.floatChannelData {
        for c in 0..<many { let from = given[given.count == 1 ? 0 : c % given.count] + at, to = to[c] + have * buffer.stride, step = buffer.stride; for i in 0..<count { to[i * step] = from[i] } }
      } else { for c in 0..<many { for i in 0..<count { buffer.set(c, have + i, Double(given[c % given.count][at + i])) } } }
      have += count; at += count
      if have == size {
        buffer.frameLength = UInt32(size); let time = AVAudioTime(hostTime: host, sampleTime: first, atRate: format.sampleRate); first += Int64(size); self.buffer = nil
        lock.withLock { waiting.append((buffer, time)) }; queue.async { self.tell() }
      }
    }
  }
  private var rest = 0.0
  private let extra = Block()
}

// MARK: Nodes

open class AVAudioNode: NSObject, @unchecked Sendable {
  open internal(set) weak var engine: AVAudioEngine?
  static let standard = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
  fileprivate(set) var formats: [Int: AVAudioFormat] = [:]
  private var taps: [Int: Tap] = [:], blocks: [Int: Block] = [:], numbers: [Int: UInt64] = [:], busy = false
  fileprivate let guarded = NSLock()
  fileprivate private(set) var clock: Int64 = 0, moment: (host: UInt64, sample: Int64) = (0, 0)
  open var numberOfInputs: Int { 1 }
  open var numberOfOutputs: Int { 1 }
  private lazy var stand = Host(stands)
  /// The unit that Apple's node of this kind is made of.
  var stands: AudioComponentDescription { Self.about(kAudioUnitType_Generator, kAudioUnitSubType_ScheduledSoundPlayer) }
  var unit: AudioUnit { stand!.unit }
  /// An app's own unit, which this node only holds.
  var hosted: AUAudioUnit? { nil }
  private var asked: AUAudioUnit?
  /// Its name in Objective-C, for apps that ask by name.
  @objc(AUAudioUnit) func _auAudioUnit() -> Any? { auAudioUnit }
  open var auAudioUnit: AUAudioUnit { if let hosted { return hosted }; if let asked = guarded.withLock({ asked }) { return asked }; let new = AUAudioUnit._wrap(unit); return guarded.withLock { if asked == nil { asked = new }; return asked! } }
  open var latency: TimeInterval { 0 }
  open var outputPresentationLatency: TimeInterval { 0 }
  open var lastRenderTime: AVAudioTime? {
    guard let engine, engine.isRunning else { return nil }
    let (now, next) = guarded.withLock { (moment, clock) }
    // Rendered by hand, the time goes on with what was asked for.
    return AVAudioTime(hostTime: now.host == 0 ? engine.core.began : now.host, sampleTime: engine.isInManualRenderingMode ? next : now.sample, atRate: outputFormat(forBus: 0).sampleRate)
  }
  open func inputFormat(forBus bus: AVAudioNodeBus) -> AVAudioFormat { engine?.core.link(self, bus)?.format ?? Self.standard }
  open func outputFormat(forBus bus: AVAudioNodeBus) -> AVAudioFormat { guarded.withLock { formats[bus] } ?? Self.standard }
  open func name(forInputBus bus: AVAudioNodeBus) -> String? { nil }
  open func name(forOutputBus bus: AVAudioNodeBus) -> String? { nil }
  open func reset() {}
  open func installTap(onBus bus: AVAudioNodeBus, bufferSize: AVAudioFrameCount, format: AVAudioFormat?, block tapBlock: @escaping AVAudioNodeTapBlock) {
    let tap = Tap(bufferSize, format ?? outputFormat(forBus: bus), tapBlock); guarded.withLock { taps.updateValue(tap, forKey: bus) }?.stop()
  }
  /// The name behind iOS 27's `installTap` that throws. An app calls it so that its deployment target can be older.
  public func __installTap(onBus bus: AVAudioNodeBus, bufferSize: AVAudioFrameCount, format: AVAudioFormat?, error: (), block: @escaping AVAudioNodeTapBlock) throws {
    installTap(onBus: bus, bufferSize: bufferSize, format: format, block: block)
  }
  open func removeTap(onBus bus: AVAudioNodeBus) { guarded.withLock { taps.removeValue(forKey: bus) }?.stop() }

  var isTapped: Bool { guarded.withLock { !taps.isEmpty } }
  func isTapped(_ bus: AVAudioNodeBus) -> Bool { guarded.withLock { taps[bus] != nil } }
  func set(_ format: AVAudioFormat, _ bus: Int) { guarded.withLock { formats[bus] = format } }
  /// How loud the next mixer makes it, and where between left and right.
  fileprivate(set) var level: (volume: Float, pan: Float) { get { (1, 0) } set {} }
  /// The sound comes from another node, whose loudness counts.
  var passes: Bool { false }
  func width(_ bus: Int) -> Int { min(8, max(1, Int(outputFormat(forBus: bus).channelCount))) }
  func link(_ bus: Int, _ round: Round) -> Link? { round.graph.inputs[ObjectIdentifier(self)]?[bus] }
  /// Before the next frames: parameters on their way to another value go on.
  func glide(_ frames: Int) {}
  func begin() { guarded.withLock { clock = 0; moment = (0, 0) }; numbers = [:] }
  /// The next frames. If several nodes ask in one round, they get the same.
  final func output(_ bus: Int, _ frames: Int, _ round: Round) -> Block {
    let block = blocks[bus] ?? { let new = Block(); blocks[bus] = new; return new }()
    if numbers[bus] == round.number, block.frames >= frames { return block }
    block.size(width(bus), frames); numbers[bus] = round.number
    guard !busy else { block.clear(); return block }  // connected in a circle
    busy = true; if bus == 0 { guarded.withLock { moment = (round.host, clock) } }
    if bus == 0, let asked = guarded.withLock({ asked }) { asked.hand(clock, frames, round.host) }
    glide(frames)
    render(bus, block, round); busy = false
    let (tap, rate) = guarded.withLock { if bus == 0 { clock += Int64(frames) }; return (taps[bus], formats[bus]?.sampleRate) }
    tap?.hear(block, rate ?? outputFormat(forBus: bus).sampleRate, round.host, AVAudioEngine.calls); return block
  }
  /// Fills the block, which holds anything before.
  func render(_ bus: Int, _ block: Block, _ round: Round) { if let link = link(0, round) { block.copy(link.pull(block.frames, outputFormat(forBus: bus).sampleRate, round)) } else { block.clear() } }
  /// Nodes that something listens to run even if they aren't connected to the output.
  fileprivate func finish(_ round: Round, _ seconds: Double) {
    for bus in guarded.withLock({ Array(taps.keys) }) where numbers[bus] != round.number {
      let frames = Int(((seconds * outputFormat(forBus: bus).sampleRate) + 1e-6).rounded(.down)) - Int(guarded.withLock { clock }); if frames > 0 { _ = output(bus, min(frames, 4800), round) }
    }
  }
}
open class AVAudioIONode: AVAudioNode, @unchecked Sendable {
  open private(set) var isVoiceProcessingEnabled = false
  open var presentationLatency: TimeInterval { 0 }
  override var stands: AudioComponentDescription { Self.about(kAudioUnitType_Output, kAudioUnitSubType_RemoteIO) }
  open var audioUnit: AudioUnit? { unit }
  open func setVoiceProcessingEnabled(_ enabled: Bool) throws { isVoiceProcessingEnabled = enabled }
}
public typealias AVAudioSourceNodeRenderBlock = (UnsafeMutablePointer<ObjCBool>, UnsafePointer<AudioTimeStamp>, AVAudioFrameCount, UnsafeMutablePointer<AudioBufferList>) -> OSStatus
public typealias AVAudioSinkNodeReceiverBlock = (UnsafePointer<AudioTimeStamp>, AVAudioFrameCount, UnsafePointer<AudioBufferList>) -> OSStatus
public typealias AVAudioIONodeInputBlock = (AVAudioFrameCount) -> UnsafePointer<AudioBufferList>?
private func stamp(_ frame: Int64, _ host: UInt64) -> AudioTimeStamp { var time = AudioTimeStamp(); time.mSampleTime = Double(frame); time.mHostTime = host; time.mFlags = [.sampleTimeValid, .hostTimeValid]; return time }
/// Sound that the app computes. It is asked for on the mixer's thread, right before it is heard.
open class AVAudioSourceNode: AVAudioNode, AVAudioMixing, @unchecked Sendable {
  private let call: AVAudioSourceNodeRenderBlock, own: AVAudioFormat?
  private var buffer: AVAudioPCMBuffer?
  open var volume: Float = 1, pan: Float = 0
  public let simPlace = AVAudio3DPlace()
  public init(renderBlock block: @escaping AVAudioSourceNodeRenderBlock) { call = block; own = nil }
  public init(format: AVAudioFormat, renderBlock block: @escaping AVAudioSourceNodeRenderBlock) { call = block; own = format }
  open override var numberOfInputs: Int { 0 }
  open override func outputFormat(forBus bus: AVAudioNodeBus) -> AVAudioFormat { own ?? super.outputFormat(forBus: bus) }
  override var level: (volume: Float, pan: Float) { get { (volume, pan) } set {} }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    let format = outputFormat(forBus: bus); block.clear()
    if buffer == nil || !buffer!.format.isEqual(format) || Int(buffer!.frameCapacity) < block.frames { buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(max(block.frames, 1024))) }
    guard let buffer else { return }
    buffer.frameLength = UInt32(block.frames); let memory = buffer.list.map(\.mData)
    for part in buffer.list { memset(part.mData!, 0, Int(part.mDataByteSize)) }
    var silent = ObjCBool(false), time = stamp(clock, round.host)
    let result = call(&silent, &time, UInt32(block.frames), buffer.mutableAudioBufferList)
    if result == 0, !silent.boolValue {
      // The app may have put in other memory.
      unpack({ c in UnsafeRawPointer(buffer.list[format.isInterleaved ? 0 : c].mData ?? memory[format.isInterleaved ? 0 : c]!) + (format.isInterleaved ? c * format.width : 0) }, format, buffer.stride, block.frames, into: block, at: 0)
    }
    for i in memory.indices { buffer.list[i].mData = memory[i] }
  }
}
/// Hands the app the sound that reaches it.
open class AVAudioSinkNode: AVAudioNode, @unchecked Sendable {
  private let call: AVAudioSinkNodeReceiverBlock
  private var frame: Int64 = 0
  public init(receiverBlock block: @escaping AVAudioSinkNodeReceiverBlock) { call = block }
  open override var numberOfOutputs: Int { 0 }
  override func begin() { super.begin(); frame = 0 }
  fileprivate override func finish(_ round: Round, _ seconds: Double) {
    guard let link = link(0, round) else { return }
    let rate = link.format.sampleRate, count = Int((seconds * rate + 1e-6).rounded(.down)) - Int(frame); guard count > 0 else { return }
    let heard = link.pull(count, rate, round), list = AudioBufferList.allocate(maximumBuffers: heard.channels.count); defer { UnsafeMutableRawPointer(list.unsafeMutablePointer).deallocate() }
    for (c, samples) in heard.channels.enumerated() { list[c] = AudioBuffer(mNumberChannels: 1, mDataByteSize: UInt32(count * 4), mData: samples) }
    var time = stamp(frame, round.host); _ = call(&time, UInt32(count), list.unsafePointer); frame += Int64(count)
  }
}
/// The microphone, which hears silence.
open class AVAudioInputNode: AVAudioIONode, AVAudioMixing, @unchecked Sendable {
  private static let microphone = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 1)!
  open var isVoiceProcessingBypassed = false, isVoiceProcessingAGCEnabled = true, isVoiceProcessingInputMuted = false
  open var volume: Float = 1, pan: Float = 0
  public let simPlace = AVAudio3DPlace()
  private var given: (format: AVAudioFormat, call: AVAudioIONodeInputBlock)?
  open override func inputFormat(forBus bus: AVAudioNodeBus) -> AVAudioFormat { given?.format ?? byHand ?? Self.microphone }
  open override func outputFormat(forBus bus: AVAudioNodeBus) -> AVAudioFormat { given?.format ?? byHand ?? Self.microphone }
  /// An engine that renders by hand has its own format on both sides.
  private var byHand: AVAudioFormat? { engine.flatMap { $0.isInManualRenderingMode ? $0.manualRenderingFormat : nil } }
  /// Sound for an engine that renders by hand.
  open func setManualRenderingInputPCMFormat(_ format: AVAudioFormat, inputBlock block: @escaping AVAudioIONodeInputBlock) -> Bool { given = (format, block); return true }
  override var level: (volume: Float, pan: Float) { get { (volume, pan) } set {} }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    block.clear()
    guard let given else {
      if engine?.isInManualRenderingMode != true { simsound_microphone_read(block.channels[0], UInt32(block.frames), clock, Self.microphone.sampleRate) }
      return
    }
    // Something that changes the speed reads ahead, but the app is never asked for more than the engine's longest round.
    let most = max(1, engine.map { $0.isInManualRenderingMode ? Int($0.manualRenderingMaximumFrameCount) : block.frames } ?? block.frames)
    var at = 0
    while at < block.frames {
      let wanted = min(block.frames - at, most)
      guard let list = given.call(UInt32(wanted)) else { return }
      let buffers = UnsafeMutableAudioBufferListPointer(UnsafeMutablePointer(mutating: list)), format = given.format, stride = format.isInterleaved ? Int(format.channelCount) : 1
      guard let first = buffers.first, first.mData != nil else { return }
      let count = min(wanted, Int(first.mDataByteSize) / (format.width * stride))
      unpack({ UnsafeRawPointer(buffers[format.isInterleaved ? 0 : $0].mData!) + (format.isInterleaved ? $0 * format.width : 0) }, format, stride, count, into: block, at: at)
      guard count == wanted else { return }
      at += count
    }
  }
}
open class AVAudioOutputNode: AVAudioIONode, @unchecked Sendable {}
open class AVAudioMixerNode: AVAudioNode, AVAudioMixing, @unchecked Sendable {
  open var outputVolume: Float = 1, volume: Float = 1, pan: Float = 0
  public let simPlace = AVAudio3DPlace()
  private var last: Float?
  override var stands: AudioComponentDescription { Self.about(kAudioUnitType_Mixer, kAudioUnitSubType_MultiChannelMixer) }
  public override init() {}
  open override var numberOfInputs: Int { max(1, nextAvailableInputBus) }
  open var nextAvailableInputBus: AVAudioNodeBus { engine?.core.free(self) ?? 0 }
  override var level: (volume: Float, pan: Float) { get { (volume, pan) } set {} }
  override func begin() { super.begin(); last = nil }
  // For an environment: before the first source, after each, and after the last
  func begin(_ frames: Int, _ channels: Int) {}
  var changesSpeed: Bool { false }
  func heard(_ source: AVAudioNode, _ block: Block, _ old: [Float], _ new: [Float]) {}
  func finish(_ block: Block, _ rate: Double) {}
  /// How loud a source is on the left and on the right.
  func gains(_ source: AVAudioNode) -> [Float] { let (volume, pan) = source.level; return [max(0, volume) * min(1, 1 - pan), max(0, volume) * min(1, 1 + pan)] }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    block.clear(); let rate = outputFormat(forBus: bus).sampleRate; begin(block.frames, block.channels.count); var isFirst = true
    // In order, because sums of the same numbers differ a little with it
    for (_, link) in (round.graph.inputs[ObjectIdentifier(self)] ?? [:]).sorted(by: { $0.key < $1.key }) {
      var source = link.from; while source.passes, let before = source.link(0, round) { source = before.from }
      let fast = Double((changesSpeed ? source as? any AVAudio3DMixing : nil).map { max(0.5, min(2, $0.simPlace.rate)) } ?? 1)
      let heard = fast == 1 ? link.pull(block.frames, rate, round) : link.speed.run(fast, block.frames, link.from.width(link.bus)) { link.pull($0, rate, round) }
      let new = gains(source); let old = link.gains ?? new
      if isFirst, old == [1, 1], new == [1, 1] { block.copy(heard) } else { block.add(heard, old, new) }; isFirst = false; self.heard(source, heard, link.gains ?? new, new); link.gains = new
    }
    finish(block, rate)
    let loud = max(0, outputVolume); block.scale(last ?? loud, loud); last = loud
  }
}

// MARK: Players

public struct AVAudioPlayerNodeBufferOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let loops = Self(rawValue: 1), interrupts = Self(rawValue: 2), interruptsAtLoop = Self(rawValue: 4) }
public enum AVAudioPlayerNodeCompletionCallbackType: Int, Sendable { case dataConsumed, dataRendered, dataPlayedBack }
open class AVAudioPlayerNode: AVAudioNode, AVAudioMixing, @unchecked Sendable {
  private struct Piece {
    let format: AVAudioFormat, frames: Int, when: AVAudioTime?, done: () -> Void, read: (_ from: Int, _ count: Int, _ into: Block, _ at: Int) -> Void
    var loops: Bool, place = 0
  }
  private let lock = NSLock()
  private var pieces: [Piece] = [], playing = false, start: AVAudioTime?, played: Int64 = 0, before: Int64 = 0, isFresh = true
  open var volume: Float = 1, pan: Float = 0
  public let simPlace = AVAudio3DPlace()
  public override init() {}
  open override var numberOfInputs: Int { 0 }
  open var isPlaying: Bool { lock.withLock { playing } }
  /// The format of what is played next.
  var first: AVAudioFormat? { lock.withLock { pieces.first?.format } }
  override var level: (volume: Float, pan: Float) { get { (volume, pan) } set {} }

  open func scheduleBuffer(_ buffer: AVAudioPCMBuffer, at when: AVAudioTime? = nil, options: AVAudioPlayerNodeBufferOptions = [], completionHandler: AVAudioNodeCompletionHandler? = nil) { add(buffer, when, options) { completionHandler?() } }
  @preconcurrency open func scheduleBuffer(_ buffer: AVAudioPCMBuffer, at when: AVAudioTime? = nil, options: AVAudioPlayerNodeBufferOptions = [], completionCallbackType callbackType: AVAudioPlayerNodeCompletionCallbackType, completionHandler: (@Sendable (AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {
    add(buffer, when, options) { completionHandler?(callbackType) }
  }
  open func scheduleBuffer(_ buffer: AVAudioPCMBuffer, at when: AVAudioTime? = nil, options: AVAudioPlayerNodeBufferOptions = []) async { await withCheckedContinuation { done in scheduleBuffer(buffer, at: when, options: options, completionHandler: { done.resume() }) } }
  open func scheduleFile(_ file: AVAudioFile, at when: AVAudioTime?, completionHandler: AVAudioNodeCompletionHandler? = nil) { add(file, 0, Int(file.length), when) { completionHandler?() } }
  @preconcurrency open func scheduleFile(_ file: AVAudioFile, at when: AVAudioTime?, completionCallbackType callbackType: AVAudioPlayerNodeCompletionCallbackType, completionHandler: (@Sendable (AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) { add(file, 0, Int(file.length), when) { completionHandler?(callbackType) } }
  open func scheduleFile(_ file: AVAudioFile, at when: AVAudioTime?) async { await withCheckedContinuation { done in scheduleFile(file, at: when, completionHandler: { done.resume() }) } }
  open func scheduleSegment(_ file: AVAudioFile, startingFrame startFrame: AVAudioFramePosition, frameCount numberFrames: AVAudioFrameCount, at when: AVAudioTime?, completionHandler: AVAudioNodeCompletionHandler? = nil) { add(file, Int(startFrame), Int(numberFrames), when) { completionHandler?() } }
  @preconcurrency open func scheduleSegment(_ file: AVAudioFile, startingFrame startFrame: AVAudioFramePosition, frameCount numberFrames: AVAudioFrameCount, at when: AVAudioTime?, completionCallbackType callbackType: AVAudioPlayerNodeCompletionCallbackType, completionHandler: (@Sendable (AVAudioPlayerNodeCompletionCallbackType) -> Void)? = nil) {
    add(file, Int(startFrame), Int(numberFrames), when) { completionHandler?(callbackType) }
  }
  private func add(_ buffer: AVAudioPCMBuffer, _ when: AVAudioTime?, _ options: AVAudioPlayerNodeBufferOptions, _ done: @escaping () -> Void) {
    add(Piece(format: buffer.format, frames: Int(buffer.frameLength), when: when, done: done, read: { from, count, block, at in unpack({ buffer.channel($0, from) }, buffer.format, buffer.stride, count, into: block, at: at) }, loops: options.contains(.loops)), options)
  }
  private func add(_ file: AVAudioFile, _ first: Int, _ count: Int, _ when: AVAudioTime?, _ done: @escaping () -> Void) {
    let first = max(0, min(first, Int(file.length)))
    add(Piece(format: file.processingFormat, frames: min(count, Int(file.length) - first), when: when, done: done, read: { from, count, block, at in file.unpack(first + from, count, into: block, at: at) }, loops: false), [])
  }
  private func add(_ piece: Piece, _ options: AVAudioPlayerNodeBufferOptions) {
    engine?.core.learn(self, piece.format)
    let dropped = lock.withLock { () -> [Piece] in
      var gone: [Piece] = []
      if options.contains(.interrupts) { gone = pieces; pieces = [] } else if options.contains(.interruptsAtLoop), !pieces.isEmpty { gone = Array(pieces.dropFirst()); pieces = [pieces[0]]; pieces[0].loops = false }
      pieces.append(piece); return gone
    }
    if !dropped.isEmpty { AVAudioEngine.calls.async { dropped.forEach { $0.done() } } }
  }
  open func prepare(withFrameCount frameCount: AVAudioFrameCount) {}
  open func play() { play(at: nil) }
  open func play(at when: AVAudioTime?) { lock.withLock { if !playing || when != nil { start = when }; playing = true } }
  open func pause() { lock.withLock { playing = false } }
  open func stop() {
    let dropped = lock.withLock { () -> [Piece] in defer { pieces = []; playing = false; start = nil; played = 0; before = 0; isFresh = true }; return pieces }
    dropped.forEach { $0.done() }
  }
  open override func reset() { stop() }
  /// The node's time when the player was at `before`: its last round, or the next one if it didn't play yet.
  private var origin: Int64 { let fresh = lock.withLock { isFresh }; return guarded.withLock { fresh ? clock : moment.sample } }
  open func playerTime(forNodeTime nodeTime: AVAudioTime) -> AVAudioTime? {
    guard nodeTime.isSampleTimeValid, engine?.isRunning == true else { return nil }
    let rate = outputFormat(forBus: 0).sampleRate, now = origin
    return lock.withLock { playing && start == nil ? AVAudioTime(hostTime: nodeTime.hostTime, sampleTime: max(0, before + Int64(Double(nodeTime.sampleTime) * rate / max(nodeTime.sampleRate, 1)) - now), atRate: rate) : nil }
  }
  open func nodeTime(forPlayerTime playerTime: AVAudioTime) -> AVAudioTime? {
    guard playerTime.isSampleTimeValid, isPlaying else { return nil }
    let now = origin; return AVAudioTime(sampleTime: playerTime.sampleTime - lock.withLock { before } + now, atRate: outputFormat(forBus: 0).sampleRate)
  }
  /// How far into this block a time is. The numbers of frames are the player's own, or those since the engine started.
  /// Rendered by hand, times of the real clock mean nothing, and the sound starts at once.
  private func offset(_ time: AVAudioTime, _ now: Int64, _ host: UInt64, _ rate: Double, _ byHand: Bool) -> Int {
    if !time.isSampleTimeValid, byHand { return 0 }; return
    time.isSampleTimeValid ? Int(Double(time.sampleTime) * rate / max(time.sampleRate, 1) - Double(now)) : Int((Double(time.hostTime) - Double(host)) / 1e9 * rate)
  }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    block.clear(); let rate = outputFormat(forBus: bus).sampleRate, now = guarded.withLock { clock }, byHand = engine?.isInManualRenderingMode == true
    lock.lock(); var over: [(Int, () -> Void)] = []; before = played; isFresh = false
    if playing {
      var at = 0
      if let first = start { at = max(0, offset(first, now, round.host, rate, byHand)); if at < block.frames { start = nil } }
      let begin = at
      while at < block.frames, let piece = pieces.first {
        if piece.place == 0, let when = piece.when {
          let wait = when.isSampleTimeValid ? offset(when, played, 0, rate, byHand) + begin : offset(when, 0, round.host, rate, byHand); if wait >= block.frames { break }; at = max(at, wait)
        }
        let count = min(block.frames - at, piece.frames - piece.place); if count > 0 { piece.read(piece.place, count, block, at) }
        at += max(count, 0); pieces[0].place += count
        if pieces[0].place >= piece.frames { if piece.loops, piece.frames > 0 { pieces[0].place = 0 } else { pieces.removeFirst(); over.append((at, piece.done)) } }
      }
      if begin < block.frames { played += Int64(block.frames - begin) }
    }
    lock.unlock()
    for (at, done) in over { AVAudioEngine.calls.asyncAfter(deadline: DispatchTime(uptimeNanoseconds: round.host + UInt64(Double(at) / rate * 1e9))) { done() } }
  }
}
extension AVAudioPCMBuffer { func channel(_ c: Int, _ frame: Int) -> UnsafeRawPointer { UnsafeRawPointer(list[format.isInterleaved ? 0 : c].mData!) + (frame * stride + (format.isInterleaved ? c : 0)) * format.width } }

// MARK: Engine

public enum AVAudioEngineManualRenderingMode: Int, Sendable { case offline, realtime }
public enum AVAudioEngineManualRenderingStatus: Int, Sendable { case error = -1, success, insufficientDataFromInputNode, cannotDoInCurrentContext }
public typealias AVAudioEngineManualRenderingBlock = (AVAudioFrameCount, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<OSStatus>?) -> AVAudioEngineManualRenderingStatus
open class AVAudioConnectionPoint: NSObject, @unchecked Sendable {
  open private(set) weak var node: AVAudioNode?
  public let bus: AVAudioNodeBus
  public init(node: AVAudioNode, bus: AVAudioNodeBus) { self.node = node; self.bus = bus }
}
extension Notification.Name { public static let AVAudioEngineConfigurationChange = Notification.Name("AVAudioEngineConfigurationChangeNotification") }

/// What the mixer's thread works with. The engine itself may go while a round is under way.
final class Core: @unchecked Sendable {
  private let lock = NSLock()
  private var graph = Graph(), voice: OpaquePointer?, number: UInt64 = 0, rounds = 0.0
  private(set) var began: UInt64 = 0
  let input = AVAudioInputNode(), output = AVAudioOutputNode(), mixer = AVAudioMixerNode()
  init() { graph.nodes = [input, output, mixer]; graph.inputs[ObjectIdentifier(output)] = [0: Link(mixer, 0, AVAudioNode.standard, asked: false)] }
  var nodes: [AVAudioNode] { lock.withLock { graph.nodes } }
  func link(_ node: AVAudioNode, _ bus: Int) -> Link? { lock.withLock { graph.inputs[ObjectIdentifier(node)]?[bus] } }
  /// Whether something listens to a node.
  func uses(_ node: AVAudioNode) -> Bool { node.isTapped || lock.withLock { graph.inputs.values.contains { $0.values.contains { $0.from === node } } } }
  func free(_ node: AVAudioNode) -> Int { lock.withLock { let used = graph.inputs[ObjectIdentifier(node)] ?? [:]; return (0...used.count).first { used[$0] == nil } ?? 0 } }
  func attach(_ node: AVAudioNode) { lock.withLock { if !graph.nodes.contains(where: { $0 === node }) { graph.nodes.append(node) } }; node.begin() }
  func detach(_ node: AVAudioNode) { lock.withLock { graph.nodes.removeAll { $0 === node }; graph.inputs[ObjectIdentifier(node)] = nil }; cut(node, nil) }
  func cut(input node: AVAudioNode, _ bus: Int?) { lock.withLock { if let bus { graph.inputs[ObjectIdentifier(node)]?[bus] = nil } else { graph.inputs[ObjectIdentifier(node)] = nil } } }
  /// Takes away the connections that start at a node.
  func cut(_ node: AVAudioNode, _ bus: Int?) { lock.withLock { for (to, links) in graph.inputs { graph.inputs[to] = links.filter { $0.value.from !== node || bus != nil && $0.value.bus != bus } } } }
  func ends(_ node: AVAudioNode, _ bus: Int) -> [AVAudioConnectionPoint] {
    lock.withLock { graph.nodes.flatMap { to in (graph.inputs[ObjectIdentifier(to)] ?? [:]).filter { $0.value.from === node && $0.value.bus == bus }.map { AVAudioConnectionPoint(node: to, bus: $0.key) } } }
  }
  func connect(_ node: AVAudioNode, _ bus: Int, _ points: [(AVAudioNode, Int)], _ format: AVAudioFormat?) {
    cut(node, bus)
    // Without a format an effect goes on with what it gets.
    let new = format ?? (node.passes ? link(node, 0)?.format : nil) ?? (node.formats[bus] ?? node.outputFormat(forBus: bus)); node.set(new, bus)
    let own = node.outputFormat(forBus: bus)
    lock.withLock { for (to, at) in points { graph.inputs[ObjectIdentifier(to), default: [:]][at] = Link(node, bus, own, asked: format != nil) } }
    if format == nil, let first = (node as? AVAudioPlayerNode)?.first { learn(node, first) }
  }
  /// A player that was connected without a format takes that of its first sound, whichever comes first.
  func learn(_ node: AVAudioNode, _ format: AVAudioFormat) {
    lock.withLock {
      let open = graph.inputs.flatMap { to, links in links.filter { $0.value.from === node && !$0.value.asked }.map { (to, $0.key) } }
      guard !open.isEmpty else { return }; let new = AVAudioFormat(plain: format.sampleRate, Int(format.channelCount))
      node.set(new, 0); for (to, bus) in open { graph.inputs[to]![bus] = Link(node, 0, new, asked: true) }
    }
  }

  func start() {
    nodes.forEach { $0.begin() }; rounds = 0; began = DispatchTime.now().uptimeNanoseconds
    voice = simsound_voice_start({ context, samples, frames, time in
      let me = Unmanaged<Core>.fromOpaque(context!).takeUnretainedValue(), heard = me.round(Int(frames), AVAudioNode.standard, UInt64(max(0, time)))
      let left = heard.channels[0], right = heard.channels[heard.channels.count > 1 ? 1 : 0]
      for i in 0..<Int(frames) { samples![2 * i] = left[i]; samples![2 * i + 1] = right[i] }
    }, Unmanaged.passUnretained(self).toOpaque())
  }
  func voiceToStop() -> OpaquePointer? { defer { voice = nil }; return voice }
  func restart() { nodes.forEach { $0.begin() }; rounds = 0; began = 0 }
  private let last = Block()
  func round(_ frames: Int, _ format: AVAudioFormat, _ host: UInt64) -> Block {
    let now = lock.withLock { number += 1; return Round(graph: graph, number: number, host: host) }
    output.set(format, 0); last.size(Int(min(8, format.channelCount)), frames); last.copy(output.output(0, frames, now)); rounds += Double(frames) / format.sampleRate
    for node in now.graph.nodes { node.finish(now, rounds) }
    return last
  }
}

open class AVAudioEngine: NSObject, @unchecked Sendable {
  /// Calls for the app: taps, and sounds that are over.
  static let calls = DispatchQueue(label: "simulator.audio-engine")
  let core = Core()
  private let lock = NSRecursiveLock()
  private var running = false
  open var isRunning: Bool { lock.withLock { running } }
  open var isAutoShutdownEnabled = false
  open var inputNode: AVAudioInputNode { core.input }
  open var outputNode: AVAudioOutputNode { core.output }
  open var mainMixerNode: AVAudioMixerNode { core.mixer }
  open var attachedNodes: Set<AVAudioNode> { Set(core.nodes) }
  public override init() { super.init(); for node in core.nodes { node.engine = self } }
  deinit { simsound_voice_stop(core.voiceToStop()) }
  open func attach(_ node: AVAudioNode) { node.engine = self; core.attach(node) }
  open func detach(_ node: AVAudioNode) { core.detach(node); node.engine = nil }
  /// The next free input of a mixer, or else the first.
  private func free(_ node: AVAudioNode) -> Int { (node as? AVAudioMixerNode)?.nextAvailableInputBus ?? 0 }
  open func connect(_ node1: AVAudioNode, to node2: AVAudioNode, format: AVAudioFormat?) { core.cut(node1, 0); connect(node1, to: node2, fromBus: 0, toBus: free(node2), format: format) }
  open func connect(_ node1: AVAudioNode, to node2: AVAudioNode, fromBus bus1: AVAudioNodeBus, toBus bus2: AVAudioNodeBus, format: AVAudioFormat?) { core.connect(node1, bus1, [(node2, bus2)], format) }
  /// The same sound for several nodes.
  open func connect(_ sourceNode: AVAudioNode, to destNodes: [AVAudioConnectionPoint], fromBus sourceBus: AVAudioNodeBus, format: AVAudioFormat?) { core.connect(sourceNode, sourceBus, destNodes.compactMap { point in point.node.map { ($0, point.bus) } }, format) }
  /// Unlike `connect`, these say what is wrong instead of ending the app.
  open func connectNode(_ node1: AVAudioNode, to node2: AVAudioNode, format: AVAudioFormat?) throws { try check(node1, node2); connect(node1, to: node2, format: format) }
  open func connectNode(_ node1: AVAudioNode, to node2: AVAudioNode, fromBus bus1: AVAudioNodeBus, toBus bus2: AVAudioNodeBus, format: AVAudioFormat?) throws { try check(node1, node2); connect(node1, to: node2, fromBus: bus1, toBus: bus2, format: format) }
  private func check(_ nodes: AVAudioNode...) throws { for node in nodes where node.engine !== self { throw Self.error(-10875, "The node isn't attached to this engine") } }
  private static func error(_ code: Int, _ why: String) -> NSError { NSError(domain: "com.apple.coreaudio.avfaudio", code: code, userInfo: [NSLocalizedDescriptionKey: why]) }
  open func inputConnectionPoint(for node: AVAudioNode, inputBus bus: AVAudioNodeBus) -> AVAudioConnectionPoint? { core.link(node, bus).map { AVAudioConnectionPoint(node: $0.from, bus: $0.bus) } }
  open func outputConnectionPoints(for node: AVAudioNode, outputBus bus: AVAudioNodeBus) -> [AVAudioConnectionPoint] { core.ends(node, bus) }
  open func disconnectNodeInput(_ node: AVAudioNode) { core.cut(input: node, nil) }
  open func disconnectNodeInput(_ node: AVAudioNode, bus: AVAudioNodeBus) { core.cut(input: node, bus) }
  open func disconnectNodeOutput(_ node: AVAudioNode) { core.cut(node, nil) }
  open func disconnectNodeOutput(_ node: AVAudioNode, bus: AVAudioNodeBus) { core.cut(node, bus) }
  open func prepare() {}
  open func start() throws {
    if !isInManualRenderingMode { if SoundEvents.onCall { throw SoundEvents.busy }; SoundEvents.join(self) }
    let listens = !isInManualRenderingMode && !isRunning && core.uses(core.input)
    if listens { AVCaptureDevice.listens(); simsound_microphone_prepare(48000) }
    lock.withLock { guard !running else { return }; running = true; if !isInManualRenderingMode { core.start() } }
  }
  open func pause() { stop() }
  open func reset() { for node in core.nodes { node.reset() } }
  /// Waits for a round that is under way, but without the lock: what is called there may ask whether the engine runs.
  open func stop() { let voice = lock.withLock { running = false; return core.voiceToStop() }; simsound_voice_stop(voice) }

  // Rendering by hand
  open private(set) var isInManualRenderingMode = false, manualRenderingMode = AVAudioEngineManualRenderingMode.offline
  open private(set) var manualRenderingFormat = AVAudioNode.standard, manualRenderingMaximumFrameCount: AVAudioFrameCount = 0, manualRenderingSampleTime: AVAudioFramePosition = 0
  open func enableManualRenderingMode(_ mode: AVAudioEngineManualRenderingMode, format pcmFormat: AVAudioFormat, maximumFrameCount: AVAudioFrameCount) throws {
    guard !isRunning else { throw Self.error(-80802, "The engine is running") }
    guard maximumFrameCount > 0 else { throw Self.error(-50, "maximumFrameCount is zero") }
    isInManualRenderingMode = true; manualRenderingMode = mode; manualRenderingFormat = pcmFormat; manualRenderingMaximumFrameCount = maximumFrameCount; manualRenderingSampleTime = 0; core.restart()
  }
  open func disableManualRenderingMode() { stop(); isInManualRenderingMode = false }
  @discardableResult open func renderOffline(_ numberOfFrames: AVAudioFrameCount, to buffer: AVAudioPCMBuffer) throws -> AVAudioEngineManualRenderingStatus {
    guard isInManualRenderingMode, manualRenderingMode == .offline else { throw Self.error(-80801, "The engine doesn't render by hand") }
    guard isRunning else { throw Self.error(-80803, "The engine isn't running") }
    guard numberOfFrames <= buffer.frameCapacity, numberOfFrames <= manualRenderingMaximumFrameCount, buffer.format.channelCount == manualRenderingFormat.channelCount else { throw Self.error(-50, "The buffer doesn't fit") }
    fill(buffer, numberOfFrames); return .success
  }
  private func fill(_ buffer: AVAudioPCMBuffer, _ frames: AVAudioFrameCount) {
    let heard = core.round(Int(frames), manualRenderingFormat, DispatchTime.now().uptimeNanoseconds); buffer.frameLength = frames; manualRenderingSampleTime += Int64(frames)
    for c in heard.channels.indices { for i in 0..<Int(frames) { buffer.set(c, i, Double(heard.channels[c][i])) } }
  }
  open var manualRenderingBlock: AVAudioEngineManualRenderingBlock {
    { [unowned self] frames, list, status in
      guard isInManualRenderingMode, isRunning, let buffer = AVAudioPCMBuffer(pcmFormat: manualRenderingFormat, frameCapacity: frames) else { status?.pointee = -80801; return .cannotDoInCurrentContext }
      // The app's input may use this very list and change it meanwhile.
      let list = UnsafeMutableAudioBufferListPointer(list), places = list.map { ($0.mData, $0.mDataByteSize) }
      fill(buffer, frames); status?.pointee = 0
      for (i, (to, from)) in zip(places, buffer.list).enumerated() {
        guard let place = to.0 else { continue }
        let size = min(to.1, from.mDataByteSize); memcpy(place, from.mData!, Int(size)); list[i].mData = place; list[i].mDataByteSize = size
      }
      return .success
    }
  }
}
