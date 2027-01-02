import AVFoundation
import Foundation

/// One time that a tree of nodes plays.
open class PHASESoundEvent: NSObject, @unchecked Sendable {
  private weak var engine: PHASEEngine?
  private let root: PHASESoundEventNodeDefinition
  private var ready = PrepareState.prepareNotStarted, done: ((StartHandlerReason) -> Void)?, isInvalid = false
  private(set) var state = RenderingState.stopped, voices: [Voice] = []
  private var walked = false, begins: Int64?
  public let mixers: [String: PHASEMixer], metaParameters: [String: PHASEMetaParameter], pushStreamNodes: [String: PHASEPushStreamNode], pullStreamNodes: [String: PHASEPullStreamNode]
  /// It doesn't end by itself: something in it repeats, or waits for more sound.
  public let isIndefinite: Bool
  open var prepareState: PrepareState { guarded.withLock { ready } }
  open var renderingState: RenderingState { guarded.withLock { state } }

  public convenience init(engine: PHASEEngine, assetIdentifier: String) throws { try self.init(engine: engine, assetIdentifier: assetIdentifier, mixerParameters: PHASEMixerParameters()) }
  public init(engine: PHASEEngine, assetIdentifier: String, mixerParameters: PHASEMixerParameters) throws {
    guard let asset = engine.assetRegistry.asset(forIdentifier: assetIdentifier) as? PHASESoundEventNodeAsset else { throw PHASESoundEventError(.notFound, userInfo: [NSLocalizedDescriptionKey: "There is no sound event asset with the identifier \(assetIdentifier)"]) }
    self.engine = engine; root = asset.root
    var mixers: [String: PHASEMixer] = [:], parameters: [String: PHASEMetaParameter] = [:], push: [String: PHASEPushStreamNode] = [:], pull: [String: PHASEPullStreamNode] = [:], endless = false
    func parameter(_ definition: PHASEMetaParameterDefinition) -> PHASEMetaParameter {
      if let mapped = definition as? PHASEMappedMetaParameterDefinition { _ = parameter(mapped.inputMetaParameterDefinition) }
      let made = engine.assetRegistry.parameter(definition) { parameters[$0] }; parameters[definition.identifier] = made; return made
    }
    func number(_ definition: PHASENumberMetaParameterDefinition?) -> PHASENumberMetaParameter? { definition.flatMap { parameter($0) as? PHASENumberMetaParameter } }
    func mixer(_ definition: PHASEMixerDefinition) -> PHASEMixer {
      if let known = mixers[definition.identifier] { return known }
      let place = mixerParameters.places[definition.identifier], new = PHASEMixer(definition, place?.source, place?.listener, number(definition.gainMetaParameterDefinition))
      if let spatial = definition as? PHASESpatialMixerDefinition { for (name, entry) in spatial.spatialPipeline.entries { new.sends[name] = (entry.sendLevel, number(entry.sendLevelMetaParameterDefinition)) } }
      mixers[definition.identifier] = new; return new
    }
    func look(_ node: PHASESoundEventNodeDefinition) {
      switch node {
      case let node as PHASESwitchNodeDefinition: _ = parameter(node.switchMetaParameterDefinition)
      case let node as PHASEBlendNodeDefinition: _ = number(node.blendParameterDefinition); _ = node.spatialMixerDefinitionForDistance.map(mixer)
      case let node as PHASEGeneratorNodeDefinition:
        let mixer = mixer(node.mixerDefinition), gain = number(node.gainMetaParameterDefinition), rate = number(node.rateMetaParameterDefinition)
        if let node = node as? PHASEPushStreamNodeDefinition { push[node.identifier] = PHASEPushStreamNode(node.format, node.normalize, mixer, gain, rate, engine); endless = true }
        else if let node = node as? PHASEPullStreamNodeDefinition { pull[node.identifier] = PHASEPullStreamNode(node.format, node.normalize, mixer, gain, rate, engine); endless = true }
        else if let node = node as? PHASESamplerNodeDefinition, node.playbackMode == .looping { endless = true }
      default: break
      }
      node.children.forEach(look)
    }
    let tree = asset.root; guarded.withLock { look(tree) }
    self.mixers = mixers; metaParameters = parameters; pushStreamNodes = push; pullStreamNodes = pull; isIndefinite = endless
  }

  // MARK: What an app asks for

  @preconcurrency open func prepare(completion handler: (@Sendable (PrepareHandlerReason) -> Void)? = nil) {
    guard let engine else { handler?(.failure); return }
    guarded.withLock { if ready == .prepareNotStarted { ready = .prepareInProgress } }
    engine.perform { [self] in
      guard !isInvalid else { if let handler { engine.tell { handler(.terminated) } }; return }
      walk(); ready = .prepared; if let handler { engine.tell { handler(.prepared) } }
    }
  }
  @preconcurrency open func start(completion handler: (@Sendable (StartHandlerReason) -> Void)? = nil) { start(at: nil, completion: handler) }
  /// The handler is called when it is over.
  @preconcurrency open func start(at when: AVAudioTime?, completion handler: (@Sendable (StartHandlerReason) -> Void)? = nil) {
    guard let engine else { handler?(.failure); return }
    engine.perform { [self] in
      guard !isInvalid, state != .started else { if let handler { engine.tell { handler(.failure) } }; return }
      if let handler { done = handler }; go(when)
    }
  }
  open func pause() { engine?.perform { [self] in if state == .started { state = .paused } } }
  open func resume() { resume(at: nil) }
  open func resume(at time: AVAudioTime?) { engine?.perform { [self] in if state != .started, !isInvalid { go(time) } } }
  /// Ends it for good.
  open func stopAndInvalidate() { engine?.perform { [self] in end(.terminated); isInvalid = true } }
  /// Moves every sound in it to a time, which the engine's `unitsPerSecond` scales.
  @preconcurrency open func seek(to time: Double, completion handler: (@Sendable (SeekHandlerReason) -> Void)? = nil) { move(time, nil, handler) }
  @preconcurrency open func seek(to time: Double, resumeAt engineTime: AVAudioTime, completion handler: (@Sendable (SeekHandlerReason) -> Void)? = nil) { move(time, engineTime, handler) }
  private func move(_ time: Double, _ resume: AVAudioTime?, _ handler: ((SeekHandlerReason) -> Void)?) {
    guard let engine else { handler?(.failure); return }
    engine.perform { [self] in
      guard !isInvalid, time >= 0 else { if let handler { engine.tell { handler(.failure) } }; return }
      walk(); voices.forEach { $0.seek(time / engine.unitsPerSecond) }; if let resume { go(resume) }
      if let handler { engine.tell { handler(.seekSuccessful) } }
    }
  }
  open func prepare() async -> PrepareHandlerReason { await withCheckedContinuation { done in prepare { done.resume(returning: $0) } } }
  open func start() async -> StartHandlerReason { await withCheckedContinuation { done in start { done.resume(returning: $0) } } }
  open func start(at when: AVAudioTime?) async -> StartHandlerReason { await withCheckedContinuation { done in start(at: when) { done.resume(returning: $0) } } }
  open func seek(to time: Double) async -> SeekHandlerReason { await withCheckedContinuation { done in seek(to: time) { done.resume(returning: $0) } } }
  open func seek(to time: Double, resumeAt engineTime: AVAudioTime) async -> SeekHandlerReason { await withCheckedContinuation { done in seek(to: time, resumeAt: engineTime) { done.resume(returning: $0) } } }

  // MARK: Playing

  private func go(_ when: AVAudioTime?) {
    guard let engine else { return }
    walk(); ready = .prepared; state = .started; begins = when.flatMap { engine.frame(of: $0) }
    if !engine.events.contains(where: { $0 === self }) { engine.events.append(self) }
  }
  var isFinished: Bool { state == .started && voices.allSatisfy { $0.isOver } && (begins ?? 0) <= (engine?.clock ?? 0) }
  func end(_ reason: StartHandlerReason) {
    guard state != .stopped || done != nil else { return }
    state = .stopped; voices = []; walked = false; begins = nil; engine?.events.removeAll { $0 === self }
    pushStreamNodes.values.forEach { $0.drop() }; if let done { self.done = nil; engine?.tell { done(reason) } }
  }
  /// Chooses what plays now.
  private func walk() {
    guard !walked, let engine else { return }; walked = true
    func go(_ node: PHASESoundEventNodeDefinition, _ blends: [() -> Double]) {
      switch node {
      case let node as PHASEContainerNodeDefinition: node.children.forEach { go($0, blends) }
      case let node as PHASERandomNodeDefinition: if let one = node.choose() { go(one, blends) }
      case let node as PHASESwitchNodeDefinition:
        if let value = metaParameters[node.switchMetaParameterDefinition.identifier]?.value as? String, let one = node.ways[value] { go(one, blends) }
      case let node as PHASEBlendNodeDefinition:
        let input: () -> Double
        if let number = node.blendParameterDefinition.flatMap({ metaParameters[$0.identifier] as? PHASENumberMetaParameter }) { input = { number.number } }
        else if let mixer = node.spatialMixerDefinitionForDistance.flatMap({ mixers[$0.identifier] }) { input = { Double(mixer.distance) } } else { return }
        for (child, envelope) in zip(node.children, node.envelopes) { go(child, blends + [{ envelope.evaluate(x: input()) }]) }
      case let node as PHASEGeneratorNodeDefinition:
        guard let mixer = mixers[node.mixerDefinition.identifier] else { return }
        let source: (any Feed)? = switch node {
        case let node as PHASESamplerNodeDefinition: (engine.assetRegistry.asset(forIdentifier: node.assetIdentifier) as? PHASESoundAsset).map { Sampler($0, node.playbackMode == .looping) }
        case is PHASEPushStreamNodeDefinition: pushStreamNodes[node.identifier]
        default: pullStreamNodes[node.identifier]
        }
        if let source { voices.append(Voice(node, source, mixer, node.gainMetaParameterDefinition.flatMap { metaParameters[$0.identifier] as? PHASENumberMetaParameter }, node.rateMetaParameterDefinition.flatMap { metaParameters[$0.identifier] as? PHASENumberMetaParameter }, blends)) }
      default: break
      }
    }
    go(root, [])
  }
  func place(_ scene: Scene) { guard state == .started, let engine else { return }; for voice in voices where !voice.isOver { voice.place(scene, engine) } }
  func sound(_ mix: Mix, _ frames: Int, _ clock: Int64) {
    var from = 0; if let begins { from = max(0, Int(begins - clock)); guard from < frames else { return }; self.begins = nil }
    for voice in voices where !voice.isOver { voice.sound(mix, from, frames) }
  }
}
extension PHASEEngine {
  /// A time of the app as a number of the engine's frames
  func frame(of time: AVAudioTime) -> Int64? {
    if time.isSampleTimeValid { return Int64(Double(time.sampleTime) * Self.rate / max(time.sampleRate, 1)) }
    guard time.isHostTimeValid, let last = lastRenderTime else { return nil }; return last.sampleTime + Int64((Double(time.hostTime) - Double(last.hostTime)) / 1e9 * Self.rate)
  }
}

open class PHASEMixer: NSObject, @unchecked Sendable {
  public let identifier: String, gain: Double, gainMetaParameter: PHASEMetaParameter?
  let definition: PHASEMixerDefinition, source: PHASESource?, listener: PHASEListener?
  var sends: [PHASESpatialCategory: (level: Double, parameter: PHASENumberMetaParameter?)] = [:]
  init(_ definition: PHASEMixerDefinition, _ source: PHASESource?, _ listener: PHASEListener?, _ parameter: PHASENumberMetaParameter?) { identifier = definition.identifier; gain = definition.gain; self.definition = definition; self.source = source; self.listener = listener; gainMetaParameter = parameter }
  /// With the parameter, which takes the place of the fixed value.
  var loudness: Double { max(0, min(1, (gainMetaParameter as? PHASENumberMetaParameter)?.number ?? gain)) }
  func send(_ name: PHASESpatialCategory) -> Double { sends[name].map { max(0, min(1, $0.parameter?.number ?? $0.level)) } ?? 0 }
  /// Between the source and the listener, in the app's units
  var distance: Float { guard let source, let listener else { return 0 }; return simd_distance(source.worldTransform.place, listener.worldTransform.place) }
}

// MARK: Streams

open class PHASEStreamNode: NSObject, @unchecked Sendable {
  public let format: AVAudioFormat, mixer: PHASEMixer, gainMetaParameter: PHASENumberMetaParameter?, rateMetaParameter: PHASENumberMetaParameter?
  weak var engine: PHASEEngine?
  let normalizes: Bool
  private var power = 0.0, frames = 0.0
  init(_ format: AVAudioFormat, _ normalizes: Bool, _ mixer: PHASEMixer, _ gain: PHASENumberMetaParameter?, _ rate: PHASENumberMetaParameter?, _ engine: PHASEEngine) { self.format = format; self.normalizes = normalizes; self.mixer = mixer; gainMetaParameter = gain; rateMetaParameter = rate; self.engine = engine }
  /// The gain that brings what came so far to -20 dB on average, without cutting this piece off.
  func level(_ channels: UnsafePointer<UnsafeMutablePointer<Float>>, _ many: Int, _ count: Int) -> Float {
    guard normalizes, count > 0 else { return 1 }; var peak: Float = 0, sum = 0.0
    for c in 0..<many { for i in 0..<count { let v = channels[c][i]; peak = max(peak, abs(v)); sum += Double(v * v) } }
    if sum / Double(count * many) > 1e-7 { power += sum / Double(many); frames += Double(count) }; guard power > 0, peak > 0 else { return 1 }
    return min(Float(0.1 / (power / frames).squareRoot()), 1 / peak)
  }
}
open class PHASEPushStreamNode: PHASEStreamNode, Feed, @unchecked Sendable {
  private struct Piece { let buffer: AVAudioPCMBuffer, gain: Float, when: AVAudioTime?, done: (() -> Void)?; var loops: Bool }
  private var pieces: [Piece] = [], at = 0
  @preconcurrency open func scheduleBuffer(buffer: AVAudioPCMBuffer) { add(buffer, nil, [], nil) }
  open func scheduleBuffer(buffer: AVAudioPCMBuffer, time when: AVAudioTime?, options: PHASEPushStreamBufferOptions = []) { add(buffer, when, options, nil) }
  @preconcurrency open func scheduleBuffer(buffer: AVAudioPCMBuffer, time when: AVAudioTime?, options: PHASEPushStreamBufferOptions = [], completionCallbackType: PHASEPushStreamCompletionCallbackCondition, completionHandler: @escaping @Sendable (PHASEPushStreamCompletionCallbackCondition) -> Void) { add(buffer, when, options) { completionHandler(completionCallbackType) } }
  @preconcurrency open func scheduleBuffer(buffer: AVAudioPCMBuffer, completionCallbackType: PHASEPushStreamCompletionCallbackCondition, completionHandler: @escaping @Sendable (PHASEPushStreamCompletionCallbackCondition) -> Void) { add(buffer, nil, []) { completionHandler(completionCallbackType) } }
  @discardableResult open func scheduleBuffer(buffer: AVAudioPCMBuffer, time when: AVAudioTime?, options: PHASEPushStreamBufferOptions = [], completionCallbackType: PHASEPushStreamCompletionCallbackCondition) async -> PHASEPushStreamCompletionCallbackCondition {
    await withCheckedContinuation { done in scheduleBuffer(buffer: buffer, time: when, options: options, completionCallbackType: completionCallbackType) { done.resume(returning: $0) } }
  }
  @discardableResult open func scheduleBuffer(buffer: AVAudioPCMBuffer, completionCallbackType: PHASEPushStreamCompletionCallbackCondition) async -> PHASEPushStreamCompletionCallbackCondition { await scheduleBuffer(buffer: buffer, time: nil, completionCallbackType: completionCallbackType) }
  private func add(_ buffer: AVAudioPCMBuffer, _ when: AVAudioTime?, _ options: PHASEPushStreamBufferOptions, _ done: (() -> Void)?) {
    guard buffer.floatChannelData != nil, !buffer.format.isInterleaved || buffer.format.channelCount == 1, buffer.format.channelCount == format.channelCount, buffer.format.sampleRate == format.sampleRate else {
      fatalError("PHASE: the buffer's format \(buffer.format) isn't the stream's \(format)")
    }
    engine?.perform { [self] in
      if options.contains(.interrupts) { drop() } else if options.contains(.interruptsAtLoop), !pieces.isEmpty { let gone = pieces.dropFirst(); pieces = [pieces[0]]; pieces[0].loops = false; gone.forEach(tell) }
      pieces.append(Piece(buffer: buffer, gain: level(buffer.floatChannelData!, Int(format.channelCount), Int(buffer.frameLength)), when: when, done: done, loops: options.contains(.loops)))
    }
  }
  private func tell(_ piece: Piece) { if let done = piece.done { engine?.tell(done) } }
  func drop() { let gone = pieces; pieces = []; at = 0; gone.forEach(tell) }
  // A feed
  var rate: Double { format.sampleRate }
  var channels: Int { Int(format.channelCount) }
  var layout: AVAudioChannelLayout? { format.channelLayout }
  var isOver: Bool { false }
  func seek(_ seconds: Double) {}
  func skip(_ frames: Int) {}
  func read(_ count: Int, _ to: [UnsafeMutablePointer<Float>]) {
    var have = 0
    while have < count, let piece = pieces.first {
      if at == 0, let when = piece.when, let engine, let frame = engine.frame(of: when) {
        let wait = Int(Double(frame - engine.clock) * rate / PHASEEngine.rate) - have
        if wait > 0 { let quiet = min(wait, count - have); for c in to { (c + have).update(repeating: 0, count: quiet) }; have += quiet; continue }
      }
      let length = Int(piece.buffer.frameLength), now = min(length - at, count - have), from = piece.buffer.floatChannelData!
      for (c, to) in to.enumerated() { for i in 0..<max(0, now) { to[have + i] = from[c][at + i] * piece.gain } }
      have += max(0, now); at += max(0, now)
      if at >= length { at = 0; if !piece.loops || length == 0 { pieces.removeFirst(); tell(piece) } }
    }
    for c in to { (c + have).update(repeating: 0, count: count - have) }
  }
}
public typealias PHASEPullStreamRenderHandler = (UnsafeMutablePointer<ObjCBool>, UnsafePointer<AudioTimeStamp>, AVAudioFrameCount, UnsafeMutablePointer<AudioBufferList>) -> OSStatus
/// Asks the app for its sound right before it is heard, on the mixer's thread.
open class PHASEPullStreamNode: PHASEStreamNode, Feed, @unchecked Sendable {
  open var renderHandler: PHASEPullStreamRenderHandler = { silent, _, _, _ in silent.pointee = true; return 0 }
  private var buffer: AVAudioPCMBuffer?, at: Int64 = 0
  var rate: Double { format.sampleRate }
  var channels: Int { Int(format.channelCount) }
  var layout: AVAudioChannelLayout? { format.channelLayout }
  var isOver: Bool { false }
  func seek(_ seconds: Double) {}
  func skip(_ frames: Int) {}
  func read(_ count: Int, _ to: [UnsafeMutablePointer<Float>]) {
    for c in to { c.update(repeating: 0, count: count) }; guard count > 0 else { return }
    if buffer == nil || Int(buffer!.frameCapacity) < count { buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: UInt32(max(count, 1024))) }
    guard let buffer, let from = buffer.floatChannelData else { return }
    buffer.frameLength = UInt32(count); for c in 0..<channels { from[c].update(repeating: 0, count: count) }
    var silent = ObjCBool(false), time = AudioTimeStamp(); time.mSampleTime = Double(at); time.mHostTime = engine?.lastRenderTime?.hostTime ?? 0; time.mFlags = [.sampleTimeValid, .hostTimeValid]; at += Int64(count)
    guard renderHandler(&silent, &time, UInt32(count), buffer.mutableAudioBufferList) == 0, !silent.boolValue else { return }
    let gain = level(from, channels, count); for (c, to) in to.enumerated() { for i in 0..<count { to[i] = from[c][i] * gain } }
  }
}
