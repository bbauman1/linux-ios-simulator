@_spi(Simulator) import AudioToolbox
import Foundation
internal import SimSound

// The audio engine's effects. They follow the usual textbook methods, so they sound like Apple's in kind, not to the sample.

open class AVAudioUnit: AVAudioNode, @unchecked Sendable {
  /// Set for a unit that renders itself, and nil for our own nodes.
  let given: AudioComponentDescription?
  public override init() { given = nil }
  init(_ about: AudioComponentDescription) { given = about }
  /// The unit that a node of ours stands for.
  var kind: AudioComponentDescription { Self.about(kAudioUnitType_Effect, 0) }
  private(set) lazy var host: Host = {
    if let given, given.componentManufacturer != kAudioUnitManufacturer_Apple, let own = try? AUAudioUnit._make(given) { return Host(given, own) }
    guard let new = Host(given ?? kind) else { fatalError("AVAudioUnit: there is no such audio unit") }
    simLink(new.unit, get: { [weak self] in self?.parameter($0) }, set: { [weak self] in self?.set($1, parameter: $0) }, midi: { [weak self] in (self as? AVAudioUnitMIDIInstrument)?.sendMIDIEvent($0, data1: $1, data2: $2) }); prepare(new); return new
  }()
  func prepare(_ host: Host) {}
  /// The unit's parameters by number, where the node has them. `simBypass` is whether sound passes unchanged.
  func parameter(_ id: UInt32) -> Float? { nil }
  func set(_ value: Float, parameter id: UInt32) {}
  open var audioUnit: AudioUnit { host.unit }
  override var unit: AudioUnit { host.unit }
  override var hosted: AUAudioUnit? { host.own }
  open var audioComponentDescription: AudioComponentDescription { host.about }
  private var component: AVAudioUnitComponent? { var about = host.about; return AudioComponentFindNext(nil, &about).map { .init($0) } }
  open var name: String { component?.name ?? "" }
  open var manufacturerName: String { component?.manufacturerName ?? "" }
  open var version: Int { component?.version ?? 0 }
  open func loadPreset(at url: URL) throws { _ = try Data(contentsOf: url) }
  open override var numberOfInputs: Int { given == nil ? super.numberOfInputs : host.count(kAudioUnitScope_Input) }
  open override var numberOfOutputs: Int { given == nil ? super.numberOfOutputs : host.count(kAudioUnitScope_Output) }
  override var passes: Bool { given?.componentType != kAudioUnitType_Mixer }
  open override func reset() { if given != nil { host.reset() } }
  override func render(_ bus: Int, _ block: Block, _ round: Round) { if given != nil { host.render(self, bus, block, round) } else { super.render(bus, block, round) } }
}
open class AVAudioUnitEffect: AVAudioUnit, @unchecked Sendable {
  open var bypass = false { didSet { if let own = given == nil ? nil : host.own, own.shouldBypassEffect != bypass { own.shouldBypassEffect = bypass } } }
  override init() { super.init() }
  public init(audioComponentDescription: AudioComponentDescription) { super.init(audioComponentDescription) }
  override func parameter(_ id: UInt32) -> Float? { id == simBypass ? (bypass ? 1 : 0) : nil }
  override func set(_ value: Float, parameter id: UInt32) { if id == simBypass { bypass = value != 0 } }
  override func render(_ bus: Int, _ block: Block, _ round: Round) { super.render(bus, block, round); if given == nil, !bypass { change(block, outputFormat(forBus: bus).sampleRate) } }
  func change(_ block: Block, _ rate: Double) {}
}

// MARK: Speed and pitch

open class AVAudioUnitTimeEffect: AVAudioUnit, @unchecked Sendable {
  open var bypass = false
  override init() { super.init() }
  public init(audioComponentDescription: AudioComponentDescription) { super.init(audioComponentDescription) }
  override func parameter(_ id: UInt32) -> Float? { id == simBypass ? (bypass ? 1 : 0) : nil }
  override func set(_ value: Float, parameter id: UInt32) { if id == simBypass { bypass = value != 0 } }
}
open class AVAudioUnitVarispeed: AVAudioUnitTimeEffect, @unchecked Sendable {
  open var rate: Float = 1
  private let state = Rate()
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_FormatConverter, kAudioUnitSubType_Varispeed) }
  override func parameter(_ id: UInt32) -> Float? { id == 0 ? rate : id == 1 ? log2f(rate) * 1200 : super.parameter(id) }
  override func set(_ value: Float, parameter id: UInt32) { if id == 0 { rate = value } else if id == 1 { rate = powf(2, value / 1200) } else { super.set(value, parameter: id) } }
  public override init() { super.init() }
  open override func reset() { state.reset() }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    guard !bypass, let link = link(0, round) else { return super.render(bus, block, round) }
    let own = outputFormat(forBus: bus).sampleRate
    block.copy(state.run(Double(max(0.25, min(4, rate))), block.frames, link.from.width(link.bus)) { link.pull($0, own, round) })
  }
}
open class AVAudioUnitTimePitch: AVAudioUnitTimeEffect, @unchecked Sendable {
  /// `pitch` is in hundredths of a semitone.
  open var rate: Float = 1, pitch: Float = 0, overlap: Float = 8
  private let tune = Rate(), made = Block()
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_FormatConverter, kAudioUnitSubType_NewTimePitch) }
  override func parameter(_ id: UInt32) -> Float? { switch id { case 0: rate; case 1: pitch; case 4: overlap; default: super.parameter(id) } }
  override func set(_ value: Float, parameter id: UInt32) { switch id { case 0: rate = value; case 1: pitch = value; case 4: overlap = value; default: super.set(value, parameter: id) } }
  private var stretch: OpaquePointer?, about = (0, 0.0)
  public override init() { super.init() }
  deinit { simsound_stretch_close(stretch) }
  open override func reset() { tune.reset(); if stretch != nil { simsound_stretch_reset(stretch) } }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    guard !bypass, let link = link(0, round) else { return super.render(bus, block, round) }
    let own = outputFormat(forBus: bus).sampleRate, channels = link.from.width(link.bus), step = pow(2, Double(max(-2400, min(2400, pitch))) / 1200), speed = Double(max(1 / 32, min(32, rate))) / step
    if stretch == nil || about != (channels, own) { simsound_stretch_close(stretch); stretch = simsound_stretch_open(UInt32(channels), own); about = (channels, own) }
    block.copy(tune.run(step, block.frames, channels) { frames in
      let given = link.pull(Int(simsound_stretch_needs(stretch, speed, UInt32(frames))), own, round); made.size(channels, frames)
      given.inputs.withUnsafeBufferPointer { a in made.outputs.withUnsafeBufferPointer { b in simsound_stretch_run(stretch, speed, a.baseAddress, UInt32(given.frames), b.baseAddress, UInt32(frames)) } }
      return made
    })
  }
}

// MARK: Filters

public enum AVAudioUnitEQFilterType: Int, Sendable { case parametric, lowPass, highPass, resonantLowPass, resonantHighPass, bandPass, bandStop, lowShelf, highShelf, resonantLowShelf, resonantHighShelf }
/// `bandwidth` is in octaves and `gain` in decibels.
open class AVAudioUnitEQFilterParameters: NSObject, @unchecked Sendable { open var filterType = AVAudioUnitEQFilterType.parametric, frequency: Float = 1000, bandwidth: Float = 1, gain: Float = 0, bypass = true }
/// A filter with two poles and two zeros, after Robert Bristow-Johnson's cookbook.
fileprivate struct Filter {
  private var b0: Float = 1, b1: Float = 0, b2: Float = 0, a1: Float = 0, a2: Float = 0, kept: [(Float, Float)] = []
  private var made: [Double] = []
  mutating func set(_ type: AVAudioUnitEQFilterType, _ frequency: Double, _ octaves: Double, _ gain: Double, _ rate: Double) {
    let wanted = [Double(type.rawValue), frequency, octaves, gain, rate]; guard wanted != made else { return }; made = wanted
    let w = 2 * .pi * max(10, min(frequency, rate * 0.49)) / rate, c = cos(w), s = sin(w), a = pow(10, gain / 40), wide = s * sinh(log(2) / 2 * max(0.05, min(octaves, 5)) * w / s), plain = s * 0.5.squareRoot(), root = 2 * a.squareRoot()
    var b: (Double, Double, Double), d: (Double, Double, Double)
    switch type {
    case .parametric: b = (1 + wide * a, -2 * c, 1 - wide * a); d = (1 + wide / a, -2 * c, 1 - wide / a)
    case .lowPass, .resonantLowPass: let q = type == .lowPass ? plain : wide; b = ((1 - c) / 2, 1 - c, (1 - c) / 2); d = (1 + q, -2 * c, 1 - q)
    case .highPass, .resonantHighPass: let q = type == .highPass ? plain : wide; b = ((1 + c) / 2, -1 - c, (1 + c) / 2); d = (1 + q, -2 * c, 1 - q)
    case .bandPass: b = (wide, 0, -wide); d = (1 + wide, -2 * c, 1 - wide)
    case .bandStop: b = (1, -2 * c, 1); d = (1 + wide, -2 * c, 1 - wide)
    case .lowShelf, .resonantLowShelf:
      let q = root * (type == .lowShelf ? plain : wide); b = (a * (a + 1 - (a - 1) * c + q), 2 * a * (a - 1 - (a + 1) * c), a * (a + 1 - (a - 1) * c - q)); d = (a + 1 + (a - 1) * c + q, -2 * (a - 1 + (a + 1) * c), a + 1 + (a - 1) * c - q)
    case .highShelf, .resonantHighShelf:
      let q = root * (type == .highShelf ? plain : wide); b = (a * (a + 1 + (a - 1) * c + q), -2 * a * (a - 1 + (a + 1) * c), a * (a + 1 + (a - 1) * c - q)); d = (a + 1 - (a - 1) * c + q, 2 * (a - 1 - (a + 1) * c), a + 1 - (a - 1) * c - q)
    }
    b0 = Float(b.0 / d.0); b1 = Float(b.1 / d.0); b2 = Float(b.2 / d.0); a1 = Float(d.1 / d.0); a2 = Float(d.2 / d.0)
  }
  mutating func run(_ block: Block) {
    if kept.count != block.channels.count { kept = block.channels.map { _ in (0, 0) } }
    for (c, samples) in block.channels.enumerated() {
      var (x, y) = kept[c]
      for i in 0..<block.frames { let now = samples[i], out = b0 * now + x; x = b1 * now - a1 * out + y; y = b2 * now - a2 * out; samples[i] = out }
      kept[c] = abs(x) + abs(y) < 1e-20 ? (0, 0) : (x, y)
    }
  }
}
open class AVAudioUnitEQ: AVAudioUnitEffect, @unchecked Sendable {
  public let bands: [AVAudioUnitEQFilterParameters]
  open var globalGain: Float = 0
  private var filters: [Filter]
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_Effect, kAudioUnitSubType_NBandEQ) }
  override func prepare(_ host: Host) { host.put(kAUNBandEQProperty_NumberOfBands, kAudioUnitScope_Global, 0, UInt32(max(1, bands.count))) }
  private func place(_ id: UInt32) -> (what: UInt32, band: AVAudioUnitEQFilterParameters)? { let band = Int(id % 1000); return id >= 1000 && id < 6000 && band < bands.count ? (id / 1000, bands[band]) : nil }
  override func parameter(_ id: UInt32) -> Float? {
    if id == 0 { return globalGain }; guard let (what, band) = place(id) else { return super.parameter(id) }
    return switch what { case 1: band.bypass ? 1 : 0; case 2: Float(band.filterType.rawValue); case 3: band.frequency; case 4: band.gain; default: band.bandwidth }
  }
  override func set(_ value: Float, parameter id: UInt32) {
    if id == 0 { globalGain = value; return }; guard let (what, band) = place(id) else { return super.set(value, parameter: id) }
    switch what { case 1: band.bypass = value != 0; case 2: band.filterType = .init(rawValue: Int(value)) ?? .parametric; case 3: band.frequency = value; case 4: band.gain = value; default: band.bandwidth = value }
  }
  public init(numberOfBands: Int) { bands = (0..<numberOfBands).map { _ in AVAudioUnitEQFilterParameters() }; filters = .init(repeating: Filter(), count: numberOfBands); super.init() }
  public override convenience init() { self.init(numberOfBands: 1) }
  override func change(_ block: Block, _ rate: Double) {
    for (i, band) in bands.enumerated() where !band.bypass { filters[i].set(band.filterType, Double(band.frequency), Double(band.bandwidth), Double(max(-96, min(24, band.gain))), rate); filters[i].run(block) }
    let loud = pow(10, max(-96, min(24, globalGain)) / 20); block.scale(loud, loud)
  }
}

// MARK: Echo

/// What was heard before, for one channel.
private struct Line {
  private var kept: [Float] = [0], at = 0
  mutating func size(_ count: Int) { if kept.count != count { kept = .init(repeating: 0, count: max(1, count)); at = 0 } }
  var last: Float { kept[at] }
  mutating func put(_ value: Float) { kept[at] = abs(value) < 1e-15 ? 0 : value; at += 1; if at == kept.count { at = 0 } }
}
open class AVAudioUnitDelay: AVAudioUnitEffect, @unchecked Sendable {
  open var delayTime: TimeInterval = 1, feedback: Float = 50, lowPassCutoff: Float = 15000, wetDryMix: Float = 100
  private var lines: [Line] = [], soft: [Float] = []
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_Effect, kAudioUnitSubType_Delay) }
  override func parameter(_ id: UInt32) -> Float? { switch id { case 0: wetDryMix; case 1: Float(delayTime); case 2: feedback; case 3: lowPassCutoff; default: super.parameter(id) } }
  override func set(_ value: Float, parameter id: UInt32) { switch id { case 0: wetDryMix = value; case 1: delayTime = Double(value); case 2: feedback = value; case 3: lowPassCutoff = value; default: super.set(value, parameter: id) } }
  public override init() { super.init() }
  open override func reset() { lines = [] }
  override func change(_ block: Block, _ rate: Double) {
    if lines.count != block.channels.count { lines = block.channels.map { _ in Line() }; soft = lines.map { _ in 0 } }
    let wet = max(0, min(100, wetDryMix)) / 100, back = max(-100, min(100, feedback)) / 100, keep = Float(exp(-2 * .pi * Double(max(10, lowPassCutoff)) / rate)), count = Int(max(0, min(2, delayTime)) * rate)
    for (c, samples) in block.channels.enumerated() {
      lines[c].size(count)
      for i in 0..<block.frames { soft[c] = lines[c].last * (1 - keep) + soft[c] * keep; let now = samples[i]; lines[c].put(now + soft[c] * back); samples[i] = now * (1 - wet) + soft[c] * wet }
    }
  }
}
public enum AVAudioUnitReverbPreset: Int, Sendable { case smallRoom, mediumRoom, largeRoom, mediumHall, largeHall, plate, mediumChamber, largeChamber, cathedral, largeRoom2, mediumHall2, mediumHall3, largeHall2 }
/// Eight echoes that feed each other.
open class AVAudioUnitReverb: AVAudioUnitEffect, @unchecked Sendable {
  open var wetDryMix: Float = 0
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_Effect, kAudioUnitSubType_Reverb2) }
  override func parameter(_ id: UInt32) -> Float? { id == 0 ? wetDryMix : super.parameter(id) }
  override func set(_ value: Float, parameter id: UInt32) { if id == 0 { wetDryMix = value } else { super.set(value, parameter: id) } }
  private var preset = AVAudioUnitReverbPreset.mediumHall, lines = [Line](repeating: Line(), count: 8), soft = [Float](repeating: 0, count: 8)
  public override init() { super.init() }
  open func loadFactoryPreset(_ preset: AVAudioUnitReverbPreset) { self.preset = preset }
  open override func reset() { lines = .init(repeating: Line(), count: 8) }
  /// How long it takes to fade away, how far the walls are apart, and how much they swallow of the high tones.
  private var room: (seconds: Double, size: Double, dull: Float) {
    switch preset {
    case .smallRoom: (0.5, 0.35, 0.35); case .mediumRoom: (0.8, 0.5, 0.35); case .largeRoom: (1.2, 0.7, 0.35); case .largeRoom2: (1.4, 0.75, 0.25)
    case .mediumHall: (1.8, 1, 0.3); case .mediumHall2: (2, 1.05, 0.25); case .mediumHall3: (2.2, 1.1, 0.4); case .largeHall: (2.6, 1.4, 0.3); case .largeHall2: (3, 1.5, 0.25)
    case .plate: (1.6, 0.45, 0.1); case .mediumChamber: (1, 0.6, 0.25); case .largeChamber: (1.6, 0.85, 0.25); case .cathedral: (5, 1.8, 0.35)
    }
  }
  override func change(_ block: Block, _ rate: Double) {
    let wet = max(0, min(100, wetDryMix)) / 100; guard wet > 0 else { return }
    let room = room, two = block.channels.count > 1; var fade = [Float](repeating: 0, count: 8), out = fade
    for (i, prime) in [1031, 1327, 1523, 1871, 2053, 2311, 2677, 3001].enumerated() { let count = Int(Double(prime) * room.size * rate / 48000); lines[i].size(count); fade[i] = Float(pow(10, -3 * Double(count) / (room.seconds * rate))) }
    for i in 0..<block.frames {
      let left = block.channels[0][i], right = two ? block.channels[1][i] : left; var sum: Float = 0
      for k in 0..<8 { soft[k] = lines[k].last * (1 - room.dull) + soft[k] * room.dull; out[k] = soft[k] * fade[k]; sum += out[k] }
      sum /= 4; for k in 0..<8 { lines[k].put((k & 1 == 0 ? left : right) * 0.5 + out[k] - sum) }
      let a = (out[0] - out[2] + out[4] - out[6]) * 0.7, b = (out[1] - out[3] + out[5] - out[7]) * 0.7
      block.channels[0][i] = left * (1 - wet) + (two ? a : (a + b) / 2) * wet; if two { block.channels[1][i] = right * (1 - wet) + b * wet }
    }
  }
}
public enum AVAudioUnitDistortionPreset: Int, Sendable {
  case drumsBitBrush, drumsBufferBeats, drumsLoFi, multiBrokenSpeaker, multiCellphoneConcert, multiDecimated1, multiDecimated2, multiDecimated3, multiDecimated4, multiDistortedFunk, multiDistortedCubed, multiDistortedSquared
  case multiEcho1, multiEcho2, multiEchoTight1, multiEchoTight2, multiEverythingIsBroken, speechAlienChatter, speechCosmicInterference, speechGoldenPi, speechRadioTower, speechWaves
}
/// The presets differ in how hard they are and how coarse the steps get.
open class AVAudioUnitDistortion: AVAudioUnitEffect, @unchecked Sendable {
  open var preGain: Float = -6, wetDryMix: Float = 50
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_Effect, kAudioUnitSubType_Distortion) }
  override func parameter(_ id: UInt32) -> Float? { id == kDistortionParam_SoftClipGain ? preGain : id == kDistortionParam_FinalMix ? wetDryMix : super.parameter(id) }
  override func set(_ value: Float, parameter id: UInt32) { if id == kDistortionParam_SoftClipGain { preGain = value } else if id == kDistortionParam_FinalMix { wetDryMix = value } else { super.set(value, parameter: id) } }
  private var preset = AVAudioUnitDistortionPreset.drumsBitBrush, held: [Float] = [], count = 0
  public override init() { super.init() }
  open func loadFactoryPreset(_ preset: AVAudioUnitDistortionPreset) { self.preset = preset }
  override func change(_ block: Block, _ rate: Double) {
    let wet = max(0, min(100, wetDryMix)) / 100, hard = pow(10, max(-80, min(20, preGain)) / 20) * (preset.rawValue < 9 ? 6 : 12)
    let steps = switch preset { case .drumsBitBrush, .drumsLoFi, .multiDecimated1: 3; case .multiDecimated2: 5; case .multiDecimated3: 8; case .multiDecimated4, .speechAlienChatter, .multiEverythingIsBroken: 12; default: 1 }
    if held.count != block.channels.count { held = block.channels.map { _ in 0 } }
    for (c, samples) in block.channels.enumerated() { for i in 0..<block.frames { if (count + i) % steps == 0 { held[c] = tanhf(samples[i] * hard) }; samples[i] = samples[i] * (1 - wet) + held[c] * wet * 0.7 } }
    count += block.frames
  }
}

// MARK: Instruments

open class AVAudioUnitGenerator: AVAudioUnit, AVAudioMixing, @unchecked Sendable {
  open var bypass = false, volume: Float = 1, pan: Float = 0
  public let simPlace = AVAudio3DPlace()
  override init() { super.init() }
  public init(audioComponentDescription: AudioComponentDescription) { super.init(audioComponentDescription) }
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_Generator, kAudioUnitSubType_AudioFilePlayer) }
  open override var numberOfInputs: Int { 0 }
  override func parameter(_ id: UInt32) -> Float? { id == simBypass ? (bypass ? 1 : 0) : nil }
  override func set(_ value: Float, parameter id: UInt32) { if id == simBypass { bypass = value != 0 } }
  override var passes: Bool { false }
  override var level: (volume: Float, pan: Float) { get { (volume, pan) } set {} }
}
/// Notes with a sound of our own, or with the app's sound files. Sound banks (.sf2, .dls, .aupreset) are not read.
open class AVAudioUnitMIDIInstrument: AVAudioUnitGenerator, @unchecked Sendable {
  fileprivate struct Note { var number: UInt8, channel: UInt8, loud: Float, place = 0.0, end: Double?, file: AVAudioFile?, root = 60 }
  fileprivate let lock = NSLock()
  fileprivate var notes: [Note] = [], files: [(file: AVAudioFile, root: Int)] = [], bend = [UInt8: Double]()
  fileprivate var gain: Float { 1 }
  fileprivate var cents: Float { 0 }
  private let one = Block()
  public override init() { super.init() }
  public override init(audioComponentDescription: AudioComponentDescription) { super.init(audioComponentDescription: audioComponentDescription) }
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_MusicDevice, kAudioUnitSubType_MIDISynth) }
  open func startNote(_ note: UInt8, withVelocity velocity: UInt8, onChannel channel: UInt8) {
    guard velocity > 0 else { return stopNote(note, onChannel: channel) }
    lock.withLock {
      let near = files.min { abs($0.root - Int(note)) < abs($1.root - Int(note)) }
      if notes.count > 63 { notes.removeFirst() }; notes.append(Note(number: note, channel: channel, loud: Float(velocity) / 127, end: nil, file: near?.file, root: near?.root ?? 60))
    }
  }
  open func stopNote(_ note: UInt8, onChannel channel: UInt8) { lock.withLock { for i in notes.indices where notes[i].number == note && notes[i].channel == channel && notes[i].end == nil { notes[i].end = notes[i].place } } }
  open func sendController(_ controller: UInt8, withValue value: UInt8, onChannel channel: UInt8) { if controller == 120 || controller == 123 { lock.withLock { for i in notes.indices where notes[i].channel == channel && notes[i].end == nil { notes[i].end = notes[i].place } } } }
  /// From 0 to 16383, two semitones each way.
  open func sendPitchBend(_ pitchbend: UInt16, onChannel channel: UInt8) { lock.withLock { bend[channel] = (Double(pitchbend) - 8192) / 8192 * 200 } }
  open func sendPressure(_ pressure: UInt8, onChannel channel: UInt8) {}
  open func sendPressure(forKey key: UInt8, withValue value: UInt8, onChannel channel: UInt8) {}
  open func sendProgramChange(_ program: UInt8, onChannel channel: UInt8) {}
  open func sendProgramChange(_ program: UInt8, bankMSB: UInt8, bankLSB: UInt8, onChannel channel: UInt8) {}
  open func sendMIDIEvent(_ midiStatus: UInt8, data1: UInt8, data2: UInt8) {
    let channel = midiStatus & 15
    switch midiStatus >> 4 { case 9: startNote(data1, withVelocity: data2, onChannel: channel); case 8: stopNote(data1, onChannel: channel); case 11: sendController(data1, withValue: data2, onChannel: channel); case 14: sendPitchBend(UInt16(data2) << 7 | UInt16(data1), onChannel: channel); default: break }
  }
  open func sendMIDIEvent(_ midiStatus: UInt8, data1: UInt8) { sendMIDIEvent(midiStatus, data1: data1, data2: 0) }
  open override func reset() { lock.withLock { notes = [] } }
  override func render(_ bus: Int, _ block: Block, _ round: Round) {
    if given != nil { return super.render(bus, block, round) }
    block.clear(); guard !bypass else { return }
    let rate = outputFormat(forBus: bus).sampleRate; lock.lock(); defer { lock.unlock() }
    one.size(block.channels.count, block.frames)
    for n in notes.indices {
      var note = notes[n]; one.clear(); let up = (bend[note.channel] ?? 0) + Double(cents)
      /// Lets go within a fifth of a second.
      func loud(_ t: Double) -> Float { note.loud * (note.end.map { Float(exp(-(t - $0) * 25)) } ?? 1) }
      if let file = note.file {
        let step = pow(2, (Double(Int(note.number) - note.root) + up / 100) / 12) * file.processingFormat.sampleRate / rate, first = note.place * rate * step, raw = Block(); let count = Int(Double(block.frames) * step) + 2
        raw.size(block.channels.count, count); raw.clear(); let start = Int(first), there = min(count, Int(file.length) - start); if there > 0 { file.unpack(start, there, into: raw, at: 0) } else { notes[n].loud = 0 }
        for c in one.channels.indices { for i in 0..<block.frames { let at = Double(i) * step + first - Double(start), k = Int(at), part = Float(at - Double(k)); one.channels[c][i] = (raw.channels[c][k] * (1 - part) + raw.channels[c][min(k + 1, count - 1)] * part) * loud(note.place + Double(i) / rate) } }
      } else {
        // A struck string: overtones that fade faster the higher they are.
        let hertz = 440 * pow(2, (Double(note.number) - 69 + up / 100) / 12), begin = note.place
        for tone in 1...4 where hertz * Double(tone) < rate / 2 {
          let part = 0.25 / Float(tone * tone), fade = 1.2 * Double(tone) * max(0.5, hertz / 440)
          for i in 0..<block.frames { let t = begin + Double(i) / rate; one.channels[0][i] += part * sinf(Float((t * hertz * Double(tone)).truncatingRemainder(dividingBy: 1) * 2 * .pi)) * Float(exp(-t * fade)) * loud(t) * Float(min(1, t * 400)) }
          if begin * fade > 12, tone == 1 { notes[n].loud = 0 }
        }
        for c in one.channels.indices.dropFirst() { one.channels[c].update(from: one.channels[0], count: block.frames) }
      }
      block.add(one, [gain, gain], [gain, gain]); note.place += Double(block.frames) / rate; notes[n].place = note.place
    }
    notes.removeAll { $0.loud == 0 || $0.end.map { [t = $0.place] in t - $0 > 0.4 } ?? false }
  }
}
open class AVAudioUnitSampler: AVAudioUnitMIDIInstrument, @unchecked Sendable {
  override var kind: AudioComponentDescription { Self.about(kAudioUnitType_MusicDevice, kAudioUnitSubType_Sampler) }
  open var stereoPan: Float { get { pan * 100 } set { pan = newValue / 100 } }
  /// In decibels, and in hundredths of a semitone.
  open var overallGain: Float = 0, globalTuning: Float = 0
  open var masterGain: Float { get { overallGain } set { overallGain = newValue } }
  fileprivate override var gain: Float { pow(10, max(-90, min(12, overallGain)) / 20) }
  fileprivate override var cents: Float { globalTuning }
  private func there(_ url: URL) throws { guard FileManager.default.fileExists(atPath: url.path) else { throw NSError(domain: NSOSStatusErrorDomain, code: -43) } }
  open func loadSoundBankInstrument(at bankURL: URL, program: UInt8, bankMSB: UInt8, bankLSB: UInt8) throws { try there(bankURL); lock.withLock { files = [] } }
  open func loadInstrument(at instrumentURL: URL) throws { try there(instrumentURL); if ["wav", "aif", "aiff", "caf", "m4a", "mp3"].contains(instrumentURL.pathExtension.lowercased()) { try loadAudioFiles(at: [instrumentURL]) } else { lock.withLock { files = [] } } }
  /// A file whose name ends with a note, such as "piano-C4", gives that note. Others give middle C.
  open func loadAudioFiles(at audioFiles: [URL]) throws {
    let new = try audioFiles.map { url -> (file: AVAudioFile, root: Int) in
      let name = url.deletingPathExtension().lastPathComponent; var root = 60
      if let found = name.range(of: "[A-Ga-g][#b]?-?[0-9]$", options: .regularExpression) {
        let note = name[found].uppercased(), number = Int(note.drop { !$0.isNumber && $0 != "-" }) ?? 4
        root = 12 * (number + 1) + ["C": 0, "D": 2, "E": 4, "F": 5, "G": 7, "A": 9, "B": 11][String(note.first!)]! + (note.contains("#") ? 1 : note.dropFirst().first == "B" ? -1 : 0)
      }
      return (try AVAudioFile(forReading: url), root)
    }
    lock.withLock { files = new }
  }
}

// MARK: Places

public struct AVAudio3DPoint: Sendable, Equatable { public var x: Float, y: Float, z: Float; public init(x: Float, y: Float, z: Float) { self.x = x; self.y = y; self.z = z }; public init() { self.init(x: 0, y: 0, z: 0) } }
public typealias AVAudio3DVector = AVAudio3DPoint
public struct AVAudio3DAngularOrientation: Sendable, Equatable { public var yaw: Float, pitch: Float, roll: Float; public init(yaw: Float, pitch: Float, roll: Float) { self.yaw = yaw; self.pitch = pitch; self.roll = roll }; public init() { self.init(yaw: 0, pitch: 0, roll: 0) } }
public struct AVAudio3DVectorOrientation: Sendable, Equatable { public var forward: AVAudio3DVector, up: AVAudio3DVector; public init(forward: AVAudio3DVector, up: AVAudio3DVector) { self.forward = forward; self.up = up } }
public func AVAudioMake3DPoint(_ x: Float, _ y: Float, _ z: Float) -> AVAudio3DPoint { .init(x: x, y: y, z: z) }
public func AVAudioMake3DVector(_ x: Float, _ y: Float, _ z: Float) -> AVAudio3DVector { .init(x: x, y: y, z: z) }
public func AVAudioMake3DAngularOrientation(_ yaw: Float, _ pitch: Float, _ roll: Float) -> AVAudio3DAngularOrientation { .init(yaw: yaw, pitch: pitch, roll: roll) }
public enum AVAudio3DMixingRenderingAlgorithm: Int, Sendable { case equalPowerPanning = 0, sphericalHead = 1, HRTF = 2, soundField = 3, stereoPassThrough = 5, HRTFHQ = 6, auto = 7 }
/// What happens to a source of sound: only mono sound gets a place, unless the source says otherwise.
public enum AVAudio3DMixingSourceMode: Int, Sendable { case spatializeIfMono = 0, bypass, pointSource, ambienceBed }
public enum AVAudio3DMixingPointSourceInHeadMode: Int, Sendable { case mono = 0, bypass }
public enum AVAudioEnvironmentOutputType: Int, Sendable { case auto = 0, headphones, builtInSpeakers, externalSpeakers }
/// Where a source is, for an environment.
public final class AVAudio3DPlace: @unchecked Sendable { var position = AVAudio3DPoint(), algorithm = AVAudio3DMixingRenderingAlgorithm.equalPowerPanning, obstruction: Float = 0, occlusion: Float = 0, blend: Float = 0, rate: Float = 1, source = AVAudio3DMixingSourceMode.spatializeIfMono, inHead = AVAudio3DMixingPointSourceInHeadMode.mono; init() {} }
public protocol AVAudioStereoMixing: NSObjectProtocol { var pan: Float { get set } }
public protocol AVAudio3DMixing: NSObjectProtocol { var simPlace: AVAudio3DPlace { get } }
extension AVAudio3DMixing {
  public var position: AVAudio3DPoint { get { simPlace.position } set { simPlace.position = newValue } }
  public var renderingAlgorithm: AVAudio3DMixingRenderingAlgorithm { get { simPlace.algorithm } set { simPlace.algorithm = newValue } }
  public var obstruction: Float { get { simPlace.obstruction } set { simPlace.obstruction = newValue } }
  public var occlusion: Float { get { simPlace.occlusion } set { simPlace.occlusion = newValue } }
  /// How fast the source plays, from 0.5 to 2, with the pitch that comes with it.
  public var rate: Float { get { simPlace.rate } set { simPlace.rate = newValue } }
  public var sourceMode: AVAudio3DMixingSourceMode { get { simPlace.source } set { simPlace.source = newValue } }
  public var pointSourceInHeadMode: AVAudio3DMixingPointSourceInHeadMode { get { simPlace.inHead } set { simPlace.inHead = newValue } }
  public var reverbBlend: Float { get { simPlace.blend } set { simPlace.blend = newValue } }
}
public protocol AVAudioMixing: AVAudioStereoMixing, AVAudio3DMixing { var volume: Float { get set } }
/// A source's settings for one mixer. Here they are the source's own.
open class AVAudioMixingDestination: NSObject, AVAudioMixing, @unchecked Sendable {
  public let connectionPoint: AVAudioConnectionPoint
  private let source: any AVAudioMixing
  public var simPlace: AVAudio3DPlace { source.simPlace }
  open var volume: Float { get { source.volume } set { source.volume = newValue } }
  open var pan: Float { get { source.pan } set { source.pan = newValue } }
  init(_ source: any AVAudioMixing, _ point: AVAudioConnectionPoint) { self.source = source; connectionPoint = point }
}
extension AVAudioMixing {
  public func destination(forMixer mixer: AVAudioNode, bus: AVAudioNodeBus) -> AVAudioMixingDestination? {
    guard let node = self as? AVAudioNode, let point = node.engine?.outputConnectionPoints(for: node, outputBus: 0).first(where: { $0.node === mixer && $0.bus == bus }) else { return nil }; return .init(self, point)
  }
}
/// The room of an environment. Sources go into it as far as their `reverbBlend` says.
open class AVAudioEnvironmentReverbParameters: NSObject, @unchecked Sendable {
  open var enable = false
  /// In decibels, from -40 to 40
  open var level: Float = 0
  open private(set) lazy var filterParameters = { let new = AVAudioUnitEQFilterParameters(); new.filterType = .parametric; return new }()
  fileprivate let room = AVAudioUnitReverb()
  fileprivate var filter = Filter()
  open func loadFactoryReverbPreset(_ preset: AVAudioUnitReverbPreset) { room.loadFactoryPreset(preset) }
}
public enum AVAudioEnvironmentDistanceAttenuationModel: Int, Sendable { case exponential = 1, inverse, linear }
open class AVAudioEnvironmentDistanceAttenuationParameters: NSObject, @unchecked Sendable { open var distanceAttenuationModel = AVAudioEnvironmentDistanceAttenuationModel.inverse, referenceDistance: Float = 1, maximumDistance: Float = 100_000, rolloffFactor: Float = 1 }
/// Mixes sources by where they are: further away is quieter, and the side is heard. Without the shape of the head.
open class AVAudioEnvironmentNode: AVAudioMixerNode, @unchecked Sendable {
  open var listenerPosition = AVAudio3DPoint(), listenerAngularOrientation = AVAudio3DAngularOrientation()
  public let distanceAttenuationParameters = AVAudioEnvironmentDistanceAttenuationParameters()
  open var listenerVectorOrientation: AVAudio3DVectorOrientation {
    get { let yaw = listenerAngularOrientation.yaw * .pi / 180; return .init(forward: .init(x: sin(yaw), y: 0, z: -cos(yaw)), up: .init(x: 0, y: 1, z: 0)) }
    set { listenerAngularOrientation.yaw = atan2f(newValue.forward.x, -newValue.forward.z) * 180 / .pi }
  }
  open var applicableRenderingAlgorithms: [NSNumber] { [0] }
  override var changesSpeed: Bool { true }
  open var outputType = AVAudioEnvironmentOutputType.auto, isListenerHeadTrackingEnabled = false
  public let reverbParameters = AVAudioEnvironmentReverbParameters()
  private let sent = Block()
  public override init() { super.init() }
  override func begin(_ frames: Int, _ channels: Int) { if reverbParameters.enable { sent.size(channels, frames); sent.clear() } }
  override func heard(_ source: AVAudioNode, _ block: Block, _ old: [Float], _ new: [Float]) {
    guard reverbParameters.enable, let blend = (source as? any AVAudio3DMixing)?.simPlace.blend, blend > 0 else { return }; sent.add(block, old.map { $0 * blend }, new.map { $0 * blend })
  }
  override func finish(_ block: Block, _ rate: Double) {
    let about = reverbParameters; guard about.enable, sent.frames == block.frames else { return }
    about.room.wetDryMix = 100; about.room.change(sent, rate); let filter = about.filterParameters
    if !filter.bypass { about.filter.set(filter.filterType, Double(filter.frequency), Double(filter.bandwidth), Double(filter.gain), rate); about.filter.run(sent) }
    let loud = pow(10, max(-40, min(40, about.level)) / 20); block.add(sent, [loud, loud], [loud, loud])
  }
  override func gains(_ source: AVAudioNode) -> [Float] {
    guard let place = (source as? any AVAudio3DMixing)?.simPlace, place.algorithm != .stereoPassThrough, place.source != .bypass, place.source != .ambienceBed else { return super.gains(source) }
    if place.source == .spatializeIfMono, source.outputFormat(forBus: 0).channelCount > 1 { return super.gains(source) }
    let at = place.position, x = at.x - listenerPosition.x, y = at.y - listenerPosition.y, z = at.z - listenerPosition.z, far = (x * x + y * y + z * z).squareRoot(), yaw = listenerAngularOrientation.yaw * .pi / 180
    let about = distanceAttenuationParameters, near = max(about.referenceDistance, 0.001), d = max(near, min(far, about.maximumDistance))
    let quiet = switch about.distanceAttenuationModel { case .inverse: near / (near + about.rolloffFactor * (d - near)); case .exponential: pow(d / near, -about.rolloffFactor); case .linear: max(0, 1 - about.rolloffFactor * (d - near) / max(about.maximumDistance - near, 0.001)) }
    let side = far < 0.001 ? 0 : (x * cos(yaw) + z * sin(yaw)) / far, angle = (side + 1) * .pi / 4, loud = max(0, source.level.volume) * quiet * pow(10, (place.obstruction + place.occlusion) / 20) * Float(2).squareRoot()
    return [loud * cos(angle), loud * sin(angle)]
  }
}
public func AVAudioMake3DVectorOrientation(_ forward: AVAudio3DVector, _ up: AVAudio3DVector) -> AVAudio3DVectorOrientation { AVAudio3DVectorOrientation(forward: forward, up: up) }
