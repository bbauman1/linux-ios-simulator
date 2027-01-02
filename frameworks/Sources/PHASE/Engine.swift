import AVFoundation
import Foundation
import simd

/// Apple's engine for sound in a room. This one mixes all its sounds into one node of an AVAudioEngine, and a second node feeds the room's echo.
open class PHASEEngine: NSObject, @unchecked Sendable {
  let isManual: Bool
  /// Frames that were made since it started, at 48,000 a second
  private(set) var clock: Int64 = 0
  static let rate = 48000.0
  var seconds: Double { Double(clock) / Self.rate }
  private var commands: [() -> Void] = [], calls: [() -> Void] = [], host: UInt64 = 0
  private static let queue = DispatchQueue(label: "simulator.phase")

  open private(set) lazy var assetRegistry = PHASEAssetRegistry(self)
  open private(set) lazy var rootObject = PHASEObject(root: self)
  open lazy var defaultMedium = PHASEMedium(engine: self, preset: .air)
  open var outputSpatializationMode = PHASESpatializationMode.automatic
  open var defaultReverbPreset = PHASEReverbPreset.none { didSet { setRoom() } }
  private var state = PHASESoundEvent.RenderingState.stopped, perMeter = 1.0, perSecond = 1.0
  open var renderingState: PHASESoundEvent.RenderingState { guarded.withLock { state } }
  /// How many of the app's units are a meter, and a second.
  open var unitsPerMeter: Double { get { perMeter } set { if newValue > 0 { perMeter = newValue } } }
  open var unitsPerSecond: Double { get { perSecond } set { if newValue > 0 { perSecond = newValue } } }
  open var lastRenderTime: AVAudioTime? { guarded.withLock { state == .started ? AVAudioTime(hostTime: host == 0 ? DispatchTime.now().uptimeNanoseconds : host, sampleTime: clock, atRate: Self.rate) : nil } }

  var events: [PHASESoundEvent] = []
  /// The sound events that were started and aren't over.
  open var soundEvents: [PHASESoundEvent] { guarded.withLock { events } }
  var named: [String: PHASEGroup] = [:], ducks: [PHASEDucker] = []
  open var groups: [String: PHASEGroup] { guarded.withLock { named } }
  open var duckers: [PHASEDucker] { guarded.withLock { ducks } }
  open internal(set) weak var activeGroupPreset: PHASEGroupPreset?

  // The sound
  private let engine = AVAudioEngine(), room = AVAudioUnitReverb()
  private var isBuilt = false, byHand = false
  private let mix = Mix()

  public init(updateMode: UpdateMode) { isManual = updateMode == .manual }
  public init(updateMode: UpdateMode, renderingMode: RenderingMode) { isManual = updateMode == .manual }
  deinit { engine.stop() }

  private func setRoom() {
    let preset: AVAudioUnitReverbPreset? = switch defaultReverbPreset {
    case .none: nil
    case .smallRoom: .smallRoom; case .mediumRoom: .mediumRoom; case .largeRoom: .largeRoom; case .largeRoom2: .largeRoom2
    case .mediumHall: .mediumHall; case .mediumHall2: .mediumHall2; case .mediumHall3: .mediumHall3; case .largeHall: .largeHall; case .largeHall2: .largeHall2
    case .mediumChamber: .mediumChamber; case .largeChamber: .largeChamber; case .cathedral: .cathedral
    }
    if let preset { room.loadFactoryPreset(preset) }; guarded.withLock { mix.echoes = preset != nil }
  }
  private func build() {
    guard !isBuilt else { return }; isBuilt = true
    let format = AVAudioFormat(standardFormatWithSampleRate: Self.rate, channels: 2)!
    let sound = AVAudioSourceNode(format: format) { [weak self] silent, time, frames, list in self?.render(time.pointee.mHostTime, Int(frames), UnsafeMutableAudioBufferListPointer(list)); return 0 }
    let echo = AVAudioSourceNode(format: format) { [weak self] silent, _, frames, list in
      let list = UnsafeMutableAudioBufferListPointer(list); guard let self, list.count == 2, let left = list[0].mData?.assumingMemoryBound(to: Float.self), let right = list[1].mData?.assumingMemoryBound(to: Float.self) else { return 0 }
      guarded.withLock { self.mix.takeEcho(Int(frames), left, right) }; return 0
    }
    room.wetDryMix = 100
    for node in [sound, echo, room] { engine.attach(node) }
    // The sound first: what it sends into the room has to be there when the echo asks.
    engine.connect(sound, to: engine.mainMixerNode, format: format); engine.connect(echo, to: room, format: format); engine.connect(room, to: engine.mainMixerNode, format: format)
  }

  open func start() throws {
    build()
    do { try engine.start() } catch { throw PHASEError(.initializeFailed, userInfo: [NSLocalizedDescriptionKey: error.localizedDescription]) }
    guarded.withLock { state = .started }
  }
  open func pause() { guard renderingState == .started else { return }; engine.pause(); guarded.withLock { state = .paused } }
  /// Ends everything that plays.
  open func stop() { engine.stop(); guarded.withLock { state = .stopped; events.forEach { $0.end(.terminated) } } }
  /// Carries out what the app asked for since the last time, if it chose to say when.
  open func update() {
    guard isManual else { return }
    let calls = guarded.withLock { () -> [() -> Void] in
      let now = commands; commands = []; now.forEach { $0() }; advance(); defer { self.calls = [] }; return self.calls
    }
    calls.forEach { $0() }
  }
  /// Now, or at the next update
  func perform(_ work: @escaping () -> Void) { guarded.withLock { if isManual { commands.append(work) } else { work() } } }
  /// Calls a handler of the app.
  func tell(_ call: @escaping () -> Void) { if isManual { guarded.withLock { calls.append(call) } } else { let call = Call(make: call); Self.queue.async { call.make() } } }
  private struct Call: @unchecked Sendable { let make: () -> Void }

  // MARK: Each round

  private func render(_ time: UInt64, _ frames: Int, _ list: UnsafeMutableAudioBufferListPointer) {
    guard list.count == 2, let left = list[0].mData?.assumingMemoryBound(to: Float.self), let right = list[1].mData?.assumingMemoryBound(to: Float.self) else { return }
    guarded.withLock {
      host = time; var at = 0
      while at < frames {
        let count = min(frames - at, 512); if !isManual { advance() }
        mix.begin(count); for event in events where event.state == .started { event.sound(mix, count, clock) }
        mix.finish(left + at, right + at); clock += Int64(count); at += count
      }
    }
  }
  /// Works out how loud everything is now.
  private func advance() {
    let now = seconds; var busy: Set<ObjectIdentifier> = []
    for event in events where event.state == .started { for voice in event.voices where !voice.isOver && !voice.isCulled { if let group = voice.node.group { busy.insert(ObjectIdentifier(group)) } } }
    for duck in ducks { duck.hear(busy, now) }
    for (name, one) in presets where one.returns && one.gain.isOver(now) && one.rate.isOver(now) { presets[name] = nil }
    let solo = named.values.contains { $0.isSoloed }
    var walls: [PHASEOccluder] = []; rootObject.visit { if let wall = $0 as? PHASEOccluder { walls.append(wall) } }
    let scene = Scene(now: now, solo: solo, walls: walls, perMeter: perMeter, binaural: outputSpatializationMode == .alwaysUseBinaural)
    for event in events { event.place(scene) }
    for event in events where event.isFinished { event.end(.finishedPlaying) }
  }

  // MARK: Presets of groups

  struct Setting { var gain: Fade, rate: Fade, returns: Bool }
  var presets: [String: Setting] = [:]
  func loudness(_ group: PHASEGroup, _ now: Double) -> (gain: Double, rate: Double) {
    guard let one = presets[group.identifier], named[group.identifier] === group else { return (group.gain, group.rate) }
    guard one.returns else { return (one.gain(now), one.rate(now)) }
    return (one.gain.from + (group.gain - one.gain.from) * one.gain.done(now), one.rate.from + (group.rate - one.rate.from) * one.rate.done(now))
  }
  func set(_ preset: PHASEGroupPreset?, _ time: Double) {
    let now = seconds, length = time / perSecond
    for (name, group) in named {
      let from = loudness(group, now)
      if let new = preset?.settings[name] { presets[name] = Setting(gain: Fade(from.gain, new.gain, now, length, new.gainCurveType), rate: Fade(from.rate, new.rate, now, length, new.rateCurveType), returns: false) }
      else if let old = presets[name], !old.returns { presets[name] = length <= 0 ? nil : Setting(gain: Fade(from.gain, group.gain, now, length, old.gain.curve), rate: Fade(from.rate, group.rate, now, length, old.rate.curve), returns: true) }
    }
    activeGroupPreset = preset
  }

  /// For tests: starts without a speaker, and hands out what would be heard.
  public func _startByHand() throws {
    try engine.enableManualRenderingMode(.offline, format: AVAudioFormat(standardFormatWithSampleRate: Self.rate, channels: 2)!, maximumFrameCount: 4800); byHand = true; try start()
  }
  public func _hear(_ frames: Int) -> [[Float]] {
    let buffer = AVAudioPCMBuffer(pcmFormat: engine.manualRenderingFormat, frameCapacity: 4800)!; var heard: [[Float]] = [[], []]
    while heard[0].count < frames {
      let count = min(4800, frames - heard[0].count); guard (try? engine.renderOffline(UInt32(count), to: buffer)) == .success else { break }
      for c in 0..<2 { heard[c] += UnsafeBufferPointer(start: buffer.floatChannelData![c], count: count) }
    }
    return heard
  }
}

// MARK: Groups

open class PHASEGroup: NSObject, @unchecked Sendable {
  public let identifier: String
  private weak var engine: PHASEEngine?
  private var loud = Fade(1), speed = Fade(1)
  open private(set) var isMuted = false, isSoloed = false
  public init(identifier: String) { self.identifier = identifier }
  open func register(engine: PHASEEngine) {
    guarded.withLock {
      if let old = engine.named[identifier], old !== self { fatalError("PHASE: there is already a group with the identifier \(identifier)") }
      engine.named[identifier] = self; self.engine = engine
    }
  }
  open func unregisterFromEngine() { guarded.withLock { engine?.named[identifier] = nil; engine?.presets[identifier] = nil; engine = nil } }
  private var now: Double { engine?.seconds ?? .infinity }
  open var gain: Double { get { guarded.withLock { loud(now) } } set { guarded.withLock { loud = Fade(max(0, min(1, newValue))) } } }
  open var rate: Double { get { guarded.withLock { speed(now) } } set { guarded.withLock { speed = Fade(max(0.25, min(4, newValue))) } } }
  open func fadeGain(gain: Double, duration: Double, curveType: PHASECurveType) {
    guarded.withLock { loud = engine.map { Fade(loud($0.seconds), max(0, min(1, gain)), $0.seconds, duration / $0.unitsPerSecond, curveType) } ?? Fade(max(0, min(1, gain))) }
  }
  open func fadeRate(rate: Double, duration: Double, curveType: PHASECurveType) {
    guarded.withLock { speed = engine.map { Fade(speed($0.seconds), max(0.25, min(4, rate)), $0.seconds, duration / $0.unitsPerSecond, curveType) } ?? Fade(max(0.25, min(4, rate))) }
  }
  open func mute() { guarded.withLock { isMuted = true } }
  open func unmute() { guarded.withLock { isMuted = false } }
  open func solo() { guarded.withLock { isSoloed = true } }
  open func unsolo() { guarded.withLock { isSoloed = false } }
}
open class PHASEGroupPresetSetting: NSObject, @unchecked Sendable {
  public let gain: Double, rate: Double, gainCurveType: PHASECurveType, rateCurveType: PHASECurveType
  public init(gain: Double, rate: Double, gainCurveType: PHASECurveType, rateCurveType: PHASECurveType) {
    self.gain = max(0, min(1, gain)); self.rate = max(0.25, min(4, rate)); self.gainCurveType = gainCurveType; self.rateCurveType = rateCurveType
  }
}
open class PHASEGroupPreset: NSObject, @unchecked Sendable {
  public let settings: [String: PHASEGroupPresetSetting], timeToTarget: Double, timeToReset: Double
  private weak var engine: PHASEEngine?
  public init(engine: PHASEEngine, settings: [String: PHASEGroupPresetSetting], timeToTarget: Double, timeToReset: Double) { self.engine = engine; self.settings = settings; self.timeToTarget = timeToTarget; self.timeToReset = timeToReset }
  open func activate() { activate(timeToTargetOverride: timeToTarget) }
  open func activate(timeToTargetOverride: Double) { engine?.perform { [self, weak engine] in engine?.set(self, timeToTargetOverride) } }
  open func deactivate() { deactivate(timeToResetOverride: timeToReset) }
  open func deactivate(timeToResetOverride: Double) { engine?.perform { [self, weak engine] in if engine?.activeGroupPreset === self { engine?.set(nil, timeToResetOverride) } } }
}
/// Makes some groups quieter while others play.
open class PHASEDucker: NSObject, @unchecked Sendable {
  public let identifier = UUID().uuidString, sourceGroups: Set<PHASEGroup>, targetGroups: Set<PHASEGroup>
  public let gain: Double, attackTime: Double, releaseTime: Double, attackCurve: PHASECurveType, releaseCurve: PHASECurveType
  open private(set) var isActive = false
  private weak var engine: PHASEEngine?
  private var fade = Fade(1)
  public init(engine: PHASEEngine, sourceGroups: Set<PHASEGroup>, targetGroups: Set<PHASEGroup>, gain: Double, attackTime: Double, releaseTime: Double, attackCurve: PHASECurveType, releaseCurve: PHASECurveType) {
    self.engine = engine; self.sourceGroups = sourceGroups; self.targetGroups = targetGroups; self.gain = max(0, min(1, gain)); self.attackTime = attackTime; self.releaseTime = releaseTime; self.attackCurve = attackCurve; self.releaseCurve = releaseCurve
  }
  open func activate() { guarded.withLock { if !isActive { isActive = true; engine?.ducks.append(self) } } }
  open func deactivate() { guarded.withLock { if isActive { isActive = false; fade = Fade(1); engine?.ducks.removeAll { $0 === self } } } }
  func hear(_ busy: Set<ObjectIdentifier>, _ now: Double) {
    let wanted = sourceGroups.contains { busy.contains(ObjectIdentifier($0)) } ? gain : 1; guard wanted != fade.to else { return }
    let per = engine?.unitsPerSecond ?? 1; fade = wanted == 1 ? Fade(fade(now), 1, now, releaseTime / per, releaseCurve) : Fade(fade(now), wanted, now, attackTime / per, attackCurve)
  }
  func gain(of group: PHASEGroup, _ now: Double) -> Double { targetGroups.contains(group) ? fade(now) : 1 }
}
