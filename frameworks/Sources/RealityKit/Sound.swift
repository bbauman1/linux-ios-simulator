import AVFoundation
import Foundation
internal import SimSound
import simd

// Sounds that come from entities. How loud each is, and on which side, follows from where the entity and the camera are.
// Reverb and mix groups keep their values; groups change loudness, speed and silence. Echoes of a room aren't computed.

public enum Audio: Sendable {
  public typealias Decibel = Double
  public typealias GeneratorRenderHandler = AVAudioSourceNodeRenderBlock
  @discardableResult public static func playAudio(_ all: [(AudioResource, Entity)]) throws -> AudioPlaybackGroupController { let g = try prepareAudio(all); g.play(); return g }
  @discardableResult public static func playAudio(_ all: [(AudioResource, Entity)], at time: AVAudioTime) throws -> AudioPlaybackGroupController { let g = try prepareAudio(all); try g.play(at: time); return g }
  public static func prepareAudio(_ all: [(AudioResource, Entity)]) throws -> AudioPlaybackGroupController { AudioPlaybackGroupController(all) }
  public enum Directivity: Hashable, Sendable {
    /// 0 sounds the same to all sides, 1 only to the front, which is the way of the entity's negative z axis
    case beam(focus: Double)
  }
  public enum DistanceAttenuation: Hashable, Sendable {
    case rolloff(factor: Double)
    public static let `default` = Self.rolloff(factor: 1)
  }
  /// How much of a sound a wall keeps or spreads, for each frequency
  public struct Absorption: Hashable, Sendable, ExpressibleByDictionaryLiteral {
    var parts: [Float: Float]
    public init(dictionaryLiteral all: (Float, Float)...) { parts = Dictionary(all) { $1 } }
    private init(_ parts: [Float: Float]) { self.parts = parts }
    public static let `default` = uniform(0.1)
    public static func uniform(_ value: Float) -> Self { Self(Dictionary(uniqueKeysWithValues: octaves.map { ($0, value) })) }
    public func scaled(by change: (Float) -> Float) -> Self { Self(parts.mapValues(change)) }
  }
  public struct Scattering: Hashable, Sendable, ExpressibleByDictionaryLiteral {
    var parts: [Float: Float]
    public init(dictionaryLiteral all: (Float, Float)...) { parts = Dictionary(all) { $1 } }
    private init(_ parts: [Float: Float]) { self.parts = parts }
    public static let `default` = uniform(0.1)
    public static func uniform(_ value: Float) -> Self { Self(Dictionary(uniqueKeysWithValues: octaves.map { ($0, value) })) }
    public func scaled(by change: (Float) -> Float) -> Self { Self(parts.mapValues(change)) }
  }
  private static let octaves: [Float] = [125, 250, 500, 1000, 2000, 4000]
  /// What walls are made of. These have names, but not Apple's measured values, as no echo is computed.
  public struct Material: Hashable, Sendable {
    public var name: String?
    var kept: Absorption, spread: Scattering
    public init(name: String? = nil, absorption: Absorption, scattering: Scattering) { self.name = name; kept = absorption; spread = scattering }
    public static let `default` = Self(name: nil, absorption: .default, scattering: .default)
    private static func named(_ name: String) -> Self { Self(name: name, absorption: .default, scattering: .default) }
    public static let concrete = named("concrete")
    public static let brick = named("brick")
    public static let glass = named("glass")
    public static let metal = named("metal")
    public static let tile = named("tile")
    public static let marble = named("marble")
    public static let wood = named("wood")
    public static let parquet = named("parquet")
    public static let dryWall = named("dryWall")
    public static let plaster = named("plaster")
    public static let carpet = named("carpet")
    public static let curtain = named("curtain")
    public static let mattress = named("mattress")
    public static let seatingUpholstered = named("seatingUpholstered")
    public static let seatingHard = named("seatingHard")
    public static let water = named("water")
    public static let ice = named("ice")
    public static let snow = named("snow")
    public static let sand = named("sand")
    public static let soil = named("soil")
    public static let gravel = named("gravel")
    public static let trees = named("trees")
    public func absorption(_ new: Absorption) -> Self { Self(name: name, absorption: new, scattering: spread) }
    public func scattering(_ new: Scattering) -> Self { Self(name: name, absorption: kept, scattering: new) }
    public func scalingAbsorption(by change: (Float) -> Float) -> Self { absorption(kept.scaled(by: change)) }
    public func scalingScattering(by change: (Float) -> Float) -> Self { scattering(spread.scaled(by: change)) }
  }
}

// MARK: Components
/// Sound from the place of the entity. Entities without any of these three components sound like this too.
public struct SpatialAudioComponent: Component, Hashable, Sendable {
  public var gain: Audio.Decibel, directLevel: Audio.Decibel, reverbLevel: Audio.Decibel, directivity: Audio.Directivity, distanceAttenuation: Audio.DistanceAttenuation
  public init(gain: Audio.Decibel = .zero, directLevel: Audio.Decibel = .zero, reverbLevel: Audio.Decibel = .zero, directivity: Audio.Directivity = .beam(focus: .zero), distanceAttenuation: Audio.DistanceAttenuation = .default) {
    self.gain = gain; self.directLevel = directLevel; self.reverbLevel = reverbLevel; self.directivity = directivity; self.distanceAttenuation = distanceAttenuation
  }
}
/// Sound from a direction, equally loud at every distance
public struct AmbientAudioComponent: Component, Hashable, Sendable { public var gain: Audio.Decibel; public init(gain: Audio.Decibel = .zero) { self.gain = gain } }
/// Sound as it is in the file
public struct ChannelAudioComponent: Component, Hashable, Sendable { public var gain: Audio.Decibel; public init(gain: Audio.Decibel = .zero) { self.gain = gain } }
public struct AudioLibraryComponent: Component, @unchecked Sendable { public var resources: [String: AudioResource]; public init(resources: [String: AudioResource] = [:]) { self.resources = resources } }
public struct Reverb: Hashable, @unchecked Sendable {
  private let name: String
  public struct Preset: Hashable, Sendable {
    let name: String
    public static let concertHall = Self(name: "concertHall")
    public static let largeRoom = Self(name: "largeRoom")
    public static let largeRoomTreated = Self(name: "largeRoomTreated")
    public static let mediumRoomDry = Self(name: "mediumRoomDry")
    public static let mediumRoomTreated = Self(name: "mediumRoomTreated")
    public static let outside = Self(name: "outside")
    public static let smallRoom = Self(name: "smallRoom")
    public static let smallRoomBright = Self(name: "smallRoomBright")
    public static let veryLargeRoom = Self(name: "veryLargeRoom")
    public static let verySmallRoomBright = Self(name: "verySmallRoomBright")
  }
  public static let anechoic = Reverb(name: "")
  public static func preset(_ one: Preset) -> Reverb { Reverb(name: one.name) }
  public static func simulated(mesh: ReverbMeshResource, materials: [Audio.Material]) -> Reverb { Reverb(name: "simulated") }
}
public struct ReverbComponent: Component, Sendable { public var reverb: Reverb; public init(reverb: Reverb) { self.reverb = reverb } }

public struct AudioMixGroup: Sendable {
  public let name: String
  public var gain: Audio.Decibel = 0 { didSet { change = nil } }
  public var isMuted = false, speed = 1.0
  var change: (from: Double, start: TimeInterval, duration: Double)?
  public init(name: String) { self.name = name }
  public mutating func fade(to gain: Audio.Decibel, duration: TimeInterval) { let now = level; self.gain = gain; if duration > 0 { change = (now, clockTime(), duration) } }
  var level: Double { faded(change, gain) }
}
public struct AudioMixGroupsComponent: Component, Sendable {
  private var groups: [String: AudioMixGroup]
  public init(mixGroups: [AudioMixGroup] = []) { groups = Dictionary(mixGroups.map { ($0.name, $0) }) { $1 } }
  public func mixGroup(named name: String) -> AudioMixGroup? { groups[name] }
  public mutating func set(_ group: AudioMixGroup) { groups[group.name] = group }
  public mutating func remove(named name: String) { groups[name] = nil }
}

func clockTime() -> TimeInterval { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }
private func faded(_ change: (from: Double, start: TimeInterval, duration: Double)?, _ to: Double) -> Double {
  guard let change else { return to }
  let part = min(1, (clockTime() - change.start) / change.duration), low = -80.0
  // Silence is minus infinity, from which there is no even way up.
  return part >= 1 ? to : max(change.from, low) + (max(to, low) - max(change.from, low)) * part
}

// MARK: Resources
@preconcurrency @MainActor open class AudioResource: NSObject, @unchecked Sendable {
  @available(*, deprecated) public enum InputMode: Hashable, Sendable { case nonSpatial, spatial, ambient }
  public struct Calibration: Hashable, Sendable {
    let level: Double, isAbsolute: Bool
    public static func absolute(dBSPL: Audio.Decibel) -> Self { Self(level: dBSPL, isAbsolute: true) }
    public static func relative(dBSPL: Audio.Decibel) -> Self { Self(level: dBSPL, isAbsolute: false) }
  }
  public struct Normalization: Hashable, Sendable { private let name: String; public static let dynamic = Self(name: "dynamic") }
  /// Older apps say here what the components say now.
  open var inputMode = InputMode.spatial
  public func _pick() -> AudioResource { self }
  var location: String { "" }
  var loops: Bool { false }
  var startsAnywhere: Bool { false }
  var trim: Double { 0 }
  var group: String? { nil }
  private(set) lazy var seconds = simsound_length(location)
  public var duration: Duration { .seconds(seconds) }
}
@preconcurrency @MainActor open class AudioFileResource: AudioResource, @unchecked Sendable {
  public enum LoadingStrategy: Hashable, Sendable { case preload, stream }
  public struct Configuration: Sendable {
    public var loadingStrategy: LoadingStrategy, shouldLoop: Bool, shouldRandomizeStartTime: Bool, normalization: Normalization?, calibration: Calibration?, mixGroupName: String?
    public init(loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false, shouldRandomizeStartTime: Bool = false, normalization: Normalization? = nil, calibration: Calibration? = nil, mixGroupName: String? = nil) {
      self.loadingStrategy = loadingStrategy; self.shouldLoop = shouldLoop; self.shouldRandomizeStartTime = shouldRandomizeStartTime; self.normalization = normalization; self.calibration = calibration; self.mixGroupName = mixGroupName
    }
  }
  public let configuration: Configuration, name: String
  open var loadingStrategy: LoadingStrategy, shouldLoop: Bool
  private let path: String, bytes: MemoryFile?
  private init(_ path: String, _ name: String, _ c: Configuration, bytes: MemoryFile? = nil) { self.path = path; self.name = name; configuration = c; loadingStrategy = c.loadingStrategy; shouldLoop = c.shouldLoop; self.bytes = bytes }
  private static func file(_ url: URL) throws -> String {
    guard FileManager.default.fileExists(atPath: url.path) else { throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: url.path]) }
    return url.path
  }
  private static func file(_ name: String, _ bundle: Bundle?) throws -> String {
    let bundle = bundle ?? .main
    for kind in ["", "wav", "mp3", "m4a", "caf", "aif", "aiff", "aac"] { if let url = bundle.url(forResource: name, withExtension: kind.isEmpty ? nil : kind) { return url.path } }
    throw CocoaError(.fileNoSuchFile, userInfo: [NSFilePathErrorKey: name])
  }
  public convenience init(named name: String, in bundle: Bundle? = nil, configuration: Configuration = .init()) async throws { self.init(try Self.file(name, bundle), name, configuration) }
  public convenience init(contentsOf url: URL, withName name: String? = nil, configuration: Configuration = .init()) async throws { self.init(try Self.file(url), name ?? url.lastPathComponent, configuration) }
  public convenience init(from data: Data, configuration: Configuration = .init()) async throws {
    guard let bytes = MemoryFile(data) else { throw CocoaError(.fileReadCorruptFile) }; self.init(bytes.path, "", configuration, bytes: bytes)
  }
  /// Files of Reality Composer Pro can't be read.
  public convenience init(named name: String, from scene: String, in bundle: Bundle? = nil) async throws { throw _unavailable() }
  public static func load(named name: String, from scene: String, in bundle: Bundle? = nil) throws -> AudioFileResource { throw _unavailable() }
  public static func load(named name: String, in bundle: Bundle? = nil, configuration: Configuration = .init()) throws -> AudioFileResource { .init(try file(name, bundle), name, configuration) }
  public static func load(contentsOf url: URL, withName name: String? = nil, configuration: Configuration = .init()) throws -> AudioFileResource { .init(try file(url), name ?? url.lastPathComponent, configuration) }
  @_disfavoredOverload public static func load(named name: String, in bundle: Bundle? = nil, inputMode: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false) throws -> AudioFileResource {
    let one = try load(named: name, in: bundle, configuration: .init(loadingStrategy: loadingStrategy, shouldLoop: shouldLoop)); one.inputMode = inputMode; return one
  }
  @_disfavoredOverload public static func load(contentsOf url: URL, withName name: String? = nil, inputMode: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false) throws -> AudioFileResource {
    let one = try load(contentsOf: url, withName: name, configuration: .init(loadingStrategy: loadingStrategy, shouldLoop: shouldLoop)); one.inputMode = inputMode; return one
  }
  public static func loadAsync(named name: String, in bundle: Bundle? = nil, inputMode: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false) -> LoadRequest<AudioFileResource> {
    .init { try load(named: name, in: bundle, inputMode: inputMode, loadingStrategy: loadingStrategy, shouldLoop: shouldLoop) }
  }
  public static func loadAsync(contentsOf url: URL, withName name: String? = nil, inputMode: InputMode = .spatial, loadingStrategy: LoadingStrategy = .preload, shouldLoop: Bool = false) -> LoadRequest<AudioFileResource> {
    .init { try load(contentsOf: url, withName: name, inputMode: inputMode, loadingStrategy: loadingStrategy, shouldLoop: shouldLoop) }
  }
  override var location: String { path }
  override var loops: Bool { shouldLoop }
  override var startsAnywhere: Bool { configuration.shouldRandomizeStartTime }
  override var trim: Double { configuration.calibration.map { $0.isAbsolute ? 0 : $0.level } ?? 0 }
  override var group: String? { configuration.mixGroupName }
}
/// Plays another one of its files each time
@preconcurrency @MainActor open class AudioFileGroupResource: AudioResource, @unchecked Sendable {
  public let resources: [AudioFileResource]
  private var last: Int?
  public init(_ resources: [AudioFileResource]) throws { guard !resources.isEmpty else { throw CocoaError(.featureUnsupported) }; self.resources = resources }
  public convenience init(named name: String, from scene: String, in bundle: Bundle) async throws { throw _unavailable() }
  public static func load(named name: String, from scene: String, in bundle: Bundle? = nil) throws -> AudioFileGroupResource { throw _unavailable() }
  public override func _pick() -> AudioResource {
    let next = resources.indices.filter { $0 != last || resources.count == 1 }.randomElement()!; last = next; return resources[next]
  }
}
@preconcurrency @MainActor open class AudioBufferResource: AudioResource, @unchecked Sendable {
  public struct Configuration: Sendable {
    public var shouldLoop: Bool, shouldRandomizeStartTime: Bool, normalization: Normalization?, calibration: Calibration?, mixGroupName: String?
    public init(shouldLoop: Bool = false, shouldRandomizeStartTime: Bool = false, normalization: Normalization? = nil, calibration: Calibration? = nil, mixGroupName: String? = nil) {
      self.shouldLoop = shouldLoop; self.shouldRandomizeStartTime = shouldRandomizeStartTime; self.normalization = normalization; self.calibration = calibration; self.mixGroupName = mixGroupName
    }
  }
  public let configuration: Configuration
  public var shouldLoop: Bool { configuration.shouldLoop }
  private let bytes: MemoryFile
  public init(buffer: AVAudioBuffer, configuration: Configuration = .init()) throws {
    guard let buffer = buffer as? AVAudioPCMBuffer, let bytes = MemoryFile(wave(buffer)) else { throw CocoaError(.featureUnsupported) }
    self.configuration = configuration; self.bytes = bytes
  }
  @_disfavoredOverload public convenience init(buffer: AVAudioBuffer, inputMode: InputMode = .spatial, shouldLoop: Bool = false) throws { try self.init(buffer: buffer, configuration: .init(shouldLoop: shouldLoop)); self.inputMode = inputMode }
  override var location: String { bytes.path }
  override var loops: Bool { shouldLoop }
  override var startsAnywhere: Bool { configuration.shouldRandomizeStartTime }
  override var trim: Double { configuration.calibration.map { $0.isAbsolute ? 0 : $0.level } ?? 0 }
  override var group: String? { configuration.mixGroupName }
}
/// Sound that isn't in a file, under a path that the player can open
private final class MemoryFile: @unchecked Sendable {
  private let file: Int32
  var path: String { "/proc/\(getpid())/fd/\(file)" }
  init?(_ data: Data) { guard !data.isEmpty else { return nil }; file = data.withUnsafeBytes { simsound_memory_file($0.baseAddress, $0.count) }; if file < 0 { return nil } }
  deinit { close(file) }
}
/// A buffer as a WAV file of 32 bit numbers
private func wave(_ buffer: AVAudioPCMBuffer) -> Data {
  let channels = Int(buffer.format.channelCount), frames = Int(buffer.frameLength), count = channels * frames
  var samples = [Float](repeating: 0, count: count)
  let step = buffer.stride
  for c in 0..<channels {
    if let from = buffer.floatChannelData?[c] { for i in 0..<frames { samples[i * channels + c] = from[i * step] } }
    else if let from = buffer.int16ChannelData?[c] { for i in 0..<frames { samples[i * channels + c] = Float(from[i * step]) / 32768 } }
    else if let from = buffer.int32ChannelData?[c] { for i in 0..<frames { samples[i * channels + c] = Float(from[i * step]) / 2147483648 } }
  }
  var data = Data(); let rate = UInt32(buffer.format.sampleRate)
  func add<T: FixedWidthInteger>(_ value: T) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
  data += Data("RIFF".utf8); add(UInt32(36 + count * 4)); data += Data("WAVEfmt ".utf8); add(UInt32(16)); add(UInt16(3)); add(UInt16(channels)); add(rate); add(rate * UInt32(channels * 4)); add(UInt16(channels * 4)); add(UInt16(32))
  data += Data("data".utf8); add(UInt32(count * 4)); samples.withUnsafeBytes { data.append(contentsOf: $0) }
  return data
}

// MARK: Playing
public enum AudioEvents: Sendable {
  public struct PlaybackCompleted: Event, @unchecked Sendable { public var playbackController: AudioPlaybackController }
  public struct PlaybackGroupCompleted: Event, @unchecked Sendable { public var playbackController: AudioPlaybackGroupController }
}

/// How loud an entity is heard, and from where: -1 is left
struct Heard: Equatable { var volume: Float = 1, pan: Float = 0, speed = 1.0 }
extension Entity {
  func heard(gain: Double, group: String?, mode: AudioResource.InputMode) -> Heard {
    var level = gain, speed = 1.0, factor: Double?, focus = 0.0, isPlaced = true
    if let c = components[ChannelAudioComponent.self] { level += c.gain; isPlaced = false }
    else if let c = components[AmbientAudioComponent.self] { level += c.gain }
    else if let c = components[SpatialAudioComponent.self] {
      level += c.gain + c.directLevel; if case .rolloff(let f) = c.distanceAttenuation { factor = f }; if case .beam(let f) = c.directivity { focus = min(max(f, 0), 1) }
    } else { switch mode { case .nonSpatial: isPlaced = false; case .ambient: break; case .spatial: factor = 1 } }
    if let group {
      var one: Entity? = self
      while let e = one { if let g = e.components[AudioMixGroupsComponent.self]?.mixGroup(named: group) { level += g.isMuted ? -.infinity : g.level; speed *= g.speed }; one = e.parent }
    }
    var volume = pow(10, level / 20), pan: Float = 0
    if isPlaced, let ear = scene?.ear() {
      let here = transformMatrix(relativeTo: nil), way = here.place - ear.place, distance = simd_length(way)
      if let factor { volume *= 1 / (1 + factor * Double(max(distance, 1) - 1)) }
      if distance > 1e-4 {
        pan = simd_dot(way / distance, simd_normalize(ear.direction([1, 0, 0]))) * 0.8
        if factor != nil, focus > 0 { let front = Double(simd_dot(-way / distance, simd_normalize(here.direction([0, 0, -1])))); volume *= 1 - focus + focus * max(0, front) }
      }
    }
    return Heard(volume: Float(min(max(volume, 0), 1)), pan: min(max(pan, -1), 1), speed: speed)
  }
}

@preconcurrency @MainActor open class AudioPlaybackController: NSObject, @unchecked Sendable {
  public typealias Decibel = Double
  public let resource: AudioResource
  public private(set) weak var entity: Entity?
  open var completionHandler: (() -> Void)?
  /// Decibels: 0 is as in the file, and `-.infinity` silence
  open var gain: Decibel = 0 { didSet { change = nil; adjust() } }
  open var speed = 1.0 { didSet { if speed != oldValue, isPlaying { let now = _place; begin(now) } } }
  /// Kept, but there is no reverb
  open var reverbSendLevel: Decibel = 0
  public private(set) var isPlaying = false
  var finished: () -> Void = {}
  private var sound: AudioResource, player: OpaquePointer?, change: (from: Double, start: TimeInterval, duration: Double)?
  private var from = 0.0, since = 0.0, wasInScene = false, turn = 0, last: Heard?
  private let end = End()
  private final class End: @unchecked Sendable { weak var controller: AudioPlaybackController? }
  nonisolated(unsafe) static var playing: [AudioPlaybackController] = [], ticker: DispatchSourceTimer?

  init(_ resource: AudioResource, _ entity: Entity) {
    self.resource = resource; self.entity = entity; sound = resource._pick(); super.init(); end.controller = self; open()
  }
  deinit { if let player { simsound_player_close(player) } }
  private func open() {
    if let player { simsound_player_close(player) }
    player = simsound_player_open(sound.location); from = sound.startsAnywhere ? Double.random(in: 0..<max(sound.seconds, 0.001)) : 0; last = nil
    simsound_player_prepare(player, from)
    simsound_player_on_end(player, { context in
      let end = Unmanaged<End>.fromOpaque(context!).takeUnretainedValue()
      DispatchQueue.main.async { end.controller?.ended() }
    }, Unmanaged.passUnretained(end).toOpaque())
  }
  private var heard: Heard { entity?.heard(gain: faded(change, gain) + sound.trim, group: sound.group, mode: resource.inputMode) ?? Heard() }
  private var rate: Double { max(0.03, speed * (last?.speed ?? 1)) }
  /// Where in the sound it is now
  public var _place: Double {
    guard isPlaying else { return from }
    let at = from + (clockTime() - since) * rate, all = sound.seconds
    return all <= 0 ? at : sound.loops ? at.truncatingRemainder(dividingBy: all) : min(at, all)
  }
  private func begin(_ seconds: Double) {
    let now = heard; last = now; from = seconds; since = clockTime()
    simsound_player_set_volume(player, now.volume, now.pan, 0); simsound_player_play(player, seconds, rate, sound.loops ? -1 : 0)
  }
  func adjust(_ fade: Double = 0.02) {
    guard isPlaying, let entity else { if isPlaying { stop() }; return }
    let now = heard; if entity.scene != nil { wasInScene = true } else if wasInScene { stop(); return }  // its entity left the scene
    if let last, last.speed != now.speed { let at = _place; begin(at) } else if now != last { last = now; simsound_player_set_volume(player, now.volume, now.pan, fade) }
  }
  open func play() {
    guard !isPlaying else { return }; turn += 1
    if player == nil { sound = resource._pick(); open() }
    isPlaying = true; wasInScene = entity?.scene != nil; begin(from); Self.playing.append(self); Self.tick()
  }
  /// At a time of the device's clock
  open func play(at time: AVAudioTime) throws {
    guard time.isHostTimeValid else { throw CocoaError(.featureUnsupported) }
    let wait = AVAudioTime.seconds(forHostTime: time.hostTime) - AVAudioTime.seconds(forHostTime: mach_absolute_time())
    guard wait > 0 else { play(); return }; turn += 1; let mine = turn
    DispatchQueue.main.asyncAfter(deadline: .now() + wait) { if self.turn == mine { self.play() } }
  }
  open func pause() { turn += 1; guard isPlaying else { return }; from = _place; simsound_player_pause(player); rest() }
  open func stop() { turn += 1; guard player != nil else { return }; simsound_player_close(player); player = nil; from = 0; rest() }
  open func seek(to time: Duration) {
    let seconds = max(0, time / .seconds(1)); if isPlaying { begin(seconds) } else { from = seconds; if player != nil { simsound_player_prepare(player, seconds) } }
  }
  open func fade(to new: Decibel, duration: TimeInterval) { let now = faded(change, gain); gain = new; if duration > 0 { change = (now, clockTime(), duration) } }
  private func rest() { isPlaying = false; Self.playing.removeAll { $0 === self }; Self.tick() }
  private func ended() {
    guard isPlaying else { return }; stop(); completionHandler?(); finished()
    if let entity { entity.scene?.send(AudioEvents.PlaybackCompleted(playbackController: self), entity) }
  }
  /// Sounds follow their entities while there are any.
  private static func tick() {
    if playing.isEmpty { ticker?.cancel(); ticker = nil } else if ticker == nil {
      let t = DispatchSource.makeTimerSource(queue: .main); t.schedule(deadline: .now(), repeating: .milliseconds(50)); t.setEventHandler { for one in playing { one.adjust(0.05) } }; t.resume(); ticker = t
    }
  }
}

@preconcurrency @MainActor open class AudioPlaybackGroupController: NSObject, @unchecked Sendable {
  public let resourcesAndEntities: [(AudioResource, Entity)]
  private let all: [AudioPlaybackController]
  private var left = 0
  init(_ all: [(AudioResource, Entity)]) {
    resourcesAndEntities = all; self.all = all.map { AudioPlaybackController($0.0, $0.1) }; super.init()
    for one in self.all { one.finished = { [weak self] in
      guard let self else { return }; left -= 1
      if left == 0 { self.all.first?.entity.map { $0.scene?.send(AudioEvents.PlaybackGroupCompleted(playbackController: self), $0) } }
    } }
  }
  open var gain: Audio.Decibel = 0 { didSet { for one in all { one.gain = gain } } }
  open var speed = 1.0 { didSet { for one in all { one.speed = speed } } }
  public var isPlaying: Bool { all.contains(where: \.isPlaying) }
  open func play() { left = all.count; for one in all { one.play() } }
  open func play(at time: AVAudioTime) throws { left = all.count; for one in all { try one.play(at: time) } }
  open func pause() { for one in all { one.pause() } }
  open func stop() { for one in all { one.stop() } }
  open func seek(to time: Duration) { for one in all { one.seek(to: time) } }
  open func fade(to new: Audio.Decibel, duration: TimeInterval) { for one in all { one.fade(to: new, duration: duration) } }
}

public struct AudioGeneratorConfiguration: Sendable {
  public var layoutTag: AudioChannelLayoutTag, mixGroupName: String?
  public init(layoutTag: AudioChannelLayoutTag = kAudioChannelLayoutTag_Mono, mixGroupName: String? = nil) { self.layoutTag = layoutTag; self.mixGroupName = mixGroupName }
}
/// Sound that the app computes
@MainActor open class AudioGeneratorController: NSObject, @unchecked Sendable {
  public let configuration: AudioGeneratorConfiguration
  public private(set) weak var entity: Entity?
  open var gain: Audio.Decibel = 0 { didSet { adjust() } }
  public private(set) var isPlaying = false
  private let engine = AVAudioEngine(), node: AVAudioSourceNode
  private var ticker: DispatchSourceTimer?
  init(_ configuration: AudioGeneratorConfiguration, _ entity: Entity, _ handler: @escaping Audio.GeneratorRenderHandler) throws {
    // The low half of the tag is the number of channels.
    guard let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: max(1, configuration.layoutTag & 0xFFFF)) else { throw CocoaError(.featureUnsupported) }
    self.configuration = configuration; self.entity = entity; node = AVAudioSourceNode(format: format, renderBlock: handler); super.init()
    engine.attach(node); engine.connect(node, to: engine.mainMixerNode, format: format); engine.prepare()
  }
  private func adjust() {
    guard let entity else { stop(); return }
    let now = entity.heard(gain: gain, group: configuration.mixGroupName, mode: .spatial); node.volume = now.volume; node.pan = now.pan
  }
  open func play() {
    guard !isPlaying, (try? engine.start()) != nil else { return }; isPlaying = true; adjust()
    let t = DispatchSource.makeTimerSource(queue: .main); t.schedule(deadline: .now(), repeating: .milliseconds(50)); t.setEventHandler { self.adjust() }; t.resume(); ticker = t
  }
  open func stop() { guard isPlaying else { return }; isPlaying = false; ticker?.cancel(); ticker = nil; engine.stop() }
}
extension Entity {
  public func prepareAudio(_ resource: AudioResource) -> AudioPlaybackController { let one = AudioPlaybackController(resource, self); sounds.removeAll { $0.value == nil }; sounds.append(WeakSound(value: one)); return one }
  @discardableResult public func playAudio(_ resource: AudioResource) -> AudioPlaybackController { let one = prepareAudio(resource); one.play(); return one }
  @discardableResult public func playAudio(_ resource: AudioResource, at time: AVAudioTime) throws -> AudioPlaybackController { let one = prepareAudio(resource); try one.play(at: time); return one }
  public func prepareAudio(configuration: AudioGeneratorConfiguration = .init(), _ handler: @escaping Audio.GeneratorRenderHandler) throws -> AudioGeneratorController { try AudioGeneratorController(configuration, self, handler) }
  @discardableResult public func playAudio(configuration: AudioGeneratorConfiguration = .init(), _ handler: @escaping Audio.GeneratorRenderHandler) throws -> AudioGeneratorController { let one = try prepareAudio(configuration: configuration, handler); one.play(); return one }
  /// Also those of the entities below it
  public func stopAllAudio() { walk { for one in $0.sounds { one.value?.stop() } } }
}
struct WeakSound { weak var value: AudioPlaybackController? }
