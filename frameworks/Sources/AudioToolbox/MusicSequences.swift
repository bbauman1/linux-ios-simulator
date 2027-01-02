@_exported import CoreMIDI
import CoreFoundation
import Foundation

// Sequences of notes and other events, as in Standard MIDI Files. Playing them is in MusicPlayer.swift.

public typealias MusicSequence = OpaquePointer
public typealias MusicTrack = OpaquePointer
public typealias MusicEventIterator = OpaquePointer
public typealias MusicTimeStamp = Float64
public typealias MusicEventType = UInt32
public typealias MusicSequenceUserCallback = @Sendable (UnsafeMutableRawPointer?, MusicSequence, MusicTrack, MusicTimeStamp, UnsafePointer<MusicEventUserData>, MusicTimeStamp, MusicTimeStamp) -> Void

// The structures lie in memory as in C, because apps read them through pointers. The last field of some goes on behind the structure.
public struct MIDINoteMessage: Sendable {
  public var channel: UInt8 = 0, note: UInt8 = 0, velocity: UInt8 = 0, releaseVelocity: UInt8 = 0, duration: Float32 = 0
  public init() {}
  public init(channel: UInt8, note: UInt8, velocity: UInt8, releaseVelocity: UInt8, duration: Float32) { self.channel = channel; self.note = note; self.velocity = velocity; self.releaseVelocity = releaseVelocity; self.duration = duration }
}
public struct MIDIChannelMessage: Sendable {
  public var status: UInt8 = 0, data1: UInt8 = 0, data2: UInt8 = 0, reserved: UInt8 = 0
  public init() {}
  public init(status: UInt8, data1: UInt8, data2: UInt8, reserved: UInt8) { self.status = status; self.data1 = data1; self.data2 = data2; self.reserved = reserved }
}
public struct MIDIRawData: Sendable { public var length: UInt32 = 0, data: UInt8 = 0; public init() {}; public init(length: UInt32, data: UInt8) { self.length = length; self.data = data } }
public struct MusicEventUserData: Sendable { public var length: UInt32 = 0, data: UInt8 = 0; public init() {}; public init(length: UInt32, data: UInt8) { self.length = length; self.data = data } }
public struct MIDIMetaEvent: Sendable {
  public var metaEventType: UInt8 = 0, unused1: UInt8 = 0, unused2: UInt8 = 0, unused3: UInt8 = 0, dataLength: UInt32 = 0, data: UInt8 = 0
  public init() {}
  public init(metaEventType: UInt8, unused1: UInt8, unused2: UInt8, unused3: UInt8, dataLength: UInt32, data: UInt8) { self.metaEventType = metaEventType; self.dataLength = dataLength; self.data = data }
}
public struct NoteParamsControlValue: Sendable { public var mID: AudioUnitParameterID = 0, mValue: AudioUnitParameterValue = 0; public init() {}; public init(mID: AudioUnitParameterID, mValue: AudioUnitParameterValue) { self.mID = mID; self.mValue = mValue } }
public struct MusicDeviceNoteParams: Sendable {
  public var argCount: UInt32 = 0, mPitch: Float32 = 0, mVelocity: Float32 = 0, mControls = NoteParamsControlValue()
  public init() {}
  public init(argCount: UInt32, mPitch: Float32, mVelocity: Float32, mControls: NoteParamsControlValue) { self.argCount = argCount; self.mPitch = mPitch; self.mVelocity = mVelocity; self.mControls = mControls }
}
public struct ExtendedNoteOnEvent: Sendable {
  public var instrumentID: UInt32 = 0, groupID: UInt32 = 0, duration: Float32 = 0, extendedParams = MusicDeviceNoteParams()
  public init() {}
  public init(instrumentID: UInt32, groupID: UInt32, duration: Float32, extendedParams: MusicDeviceNoteParams) { self.instrumentID = instrumentID; self.groupID = groupID; self.duration = duration; self.extendedParams = extendedParams }
}
public struct ParameterEvent: Sendable {
  public var parameterID: AudioUnitParameterID = 0, scope: AudioUnitScope = 0, element: AudioUnitElement = 0, value: AudioUnitParameterValue = 0
  public init() {}
  public init(parameterID: AudioUnitParameterID, scope: AudioUnitScope, element: AudioUnitElement, value: AudioUnitParameterValue) { self.parameterID = parameterID; self.scope = scope; self.element = element; self.value = value }
}
public struct ExtendedTempoEvent: Sendable { public var bpm: Float64 = 0; public init() {}; public init(bpm: Float64) { self.bpm = bpm } }
public struct AUPresetEvent: @unchecked Sendable {
  public var scope: AudioUnitScope, element: AudioUnitElement, preset: Unmanaged<CFPropertyList>
  public init(scope: AudioUnitScope, element: AudioUnitElement, preset: Unmanaged<CFPropertyList>) { self.scope = scope; self.element = element; self.preset = preset }
}
public struct MusicTrackLoopInfo: Sendable { public var loopDuration: MusicTimeStamp = 0, numberOfLoops: Int32 = 0; public init() {}; public init(loopDuration: MusicTimeStamp, numberOfLoops: Int32) { self.loopDuration = loopDuration; self.numberOfLoops = numberOfLoops } }
public struct CABarBeatTime: Sendable {
  public var bar: Int32 = 0, beat: UInt16 = 0, subbeat: UInt16 = 0, subbeatDivisor: UInt16 = 0, reserved: UInt16 = 0
  public init() {}
  public init(bar: Int32, beat: UInt16, subbeat: UInt16, subbeatDivisor: UInt16, reserved: UInt16) { self.bar = bar; self.beat = beat; self.subbeat = subbeat; self.subbeatDivisor = subbeatDivisor; self.reserved = reserved }
}

/// One event, with its structure in memory of its own, so that pointers to it stay good while it is in a track.
final class MusicEvent: @unchecked Sendable {
  var time: Double, type: MusicEventType, bytes: UnsafeMutableRawPointer, size: Int
  private var preset: CFPropertyList?
  init(_ time: Double, _ type: MusicEventType, _ data: UnsafeRawPointer, _ size: Int) {
    self.time = time; self.type = type; self.size = size; bytes = .allocate(byteCount: max(size, 16), alignment: 8); bytes.copyMemory(from: data, byteCount: size)
    if type == kMusicEventType_AUPreset { preset = data.load(as: AUPresetEvent.self).preset.takeUnretainedValue() }
  }
  deinit { bytes.deallocate() }
  convenience init<T>(_ time: Double, _ type: MusicEventType, _ value: T) { var value = value; self.init(time, type, &value, MemoryLayout<T>.size) }
  static func meta(_ time: Double, _ type: UInt8, _ data: [UInt8]) -> MusicEvent { MusicEvent(time, kMusicEventType_Meta, [type, 0, 0, 0] + word(data.count) + data, 8 + data.count) }
  static func raw(_ time: Double, _ data: [UInt8]) -> MusicEvent { MusicEvent(time, kMusicEventType_MIDIRawData, word(data.count) + data, 4 + data.count) }
  private static func word(_ n: Int) -> [UInt8] { withUnsafeBytes(of: UInt32(n)) { Array($0) } }
  func moved(_ by: Double) -> MusicEvent { MusicEvent(time + by, type, bytes, size) }
  func load<T>(_ type: T.Type) -> T { bytes.loadUnaligned(as: type) }
  /// The bytes behind a structure that begins with its length
  var tail: [UInt8] { let from = type == kMusicEventType_Meta ? 8 : 4; return Array(UnsafeRawBufferPointer(start: bytes + from, count: size - from)) }
  var metaType: UInt8? { type == kMusicEventType_Meta ? bytes.load(as: UInt8.self) : nil }
  var length: Double { type == kMusicEventType_MIDINoteMessage ? Double(load(MIDINoteMessage.self).duration) : type == kMusicEventType_ExtendedNote ? Double(load(ExtendedNoteOnEvent.self).duration) : 0 }
  static func size(_ type: MusicEventType, _ data: UnsafeRawPointer) -> Int? {
    switch type {
    case kMusicEventType_ExtendedNote: let count = Int(data.load(fromByteOffset: 12, as: UInt32.self)); return 24 + max(0, count - 2) * 8 + (count <= 2 ? 8 : 0)
    case kMusicEventType_ExtendedTempo: return 8
    case kMusicEventType_User, kMusicEventType_MIDIRawData: return 4 + Int(data.load(as: UInt32.self))
    case kMusicEventType_Meta: return 8 + Int(data.load(fromByteOffset: 4, as: UInt32.self))
    case kMusicEventType_MIDINoteMessage: return 8
    case kMusicEventType_MIDIChannelMessage: return 4
    case kMusicEventType_Parameter, kMusicEventType_AUPreset: return 16
    default: return nil
    }
  }
}

public final class _SimTrack: @unchecked Sendable {
  unowned let sequence: Sequence
  var events: [MusicEvent] = [], ownLength: Double?, loop = MusicTrackLoopInfo(loopDuration: 0, numberOfLoops: 1), offset = 0.0, isMuted = false, isSolo = false, automated: UInt32 = 0, resolution: Int16 = 480
  var endpoint: MIDIEndpointRef = 0, node: AUNode = 0
  /// Takes the bytes of each message in place of a MIDI endpoint, for AVAudioSequencer.
  public var sink: ((UInt8, UInt8, UInt8) -> Void)?
  init(_ sequence: Sequence) { self.sequence = sequence }
  var ref: MusicTrack { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  var length: Double { ownLength ?? events.reduce(0) { max($0, $1.time + $1.length) } }
  /// A length that the app set grows with an event that ends later.
  func add(_ event: MusicEvent) { if let own = ownLength { ownLength = max(own, event.time + event.length) }; events.insert(event, at: events.lastIndex { $0.time <= event.time }.map { $0 + 1 } ?? 0) }
  /// The first event at or after a moment, without looking at all of them. Events lie in the order of their times.
  private func index(_ time: Double) -> Int { var low = 0, high = events.count; while low < high { let middle = (low + high) / 2; if events[middle].time < time { low = middle + 1 } else { high = middle } }; return low }
  /// What is heard between two moments, and when, with the loops at the end of the track.
  func due(_ from: Double, _ to: Double) -> [(event: MusicEvent, time: Double)] {
    var all: [(event: MusicEvent, time: Double)] = []
    for event in events[index(from - offset - 1e-6)...] { let time = event.time + offset; if time >= to || event.time >= ownLength ?? .infinity { break }; if time >= from { all.append((event, time)) } }
    let every = loop.loopDuration; guard every > 0 else { return all }; let end = length
    for event in events[index(end - every)...] {
      if event.time >= end { break }; let first = event.time + offset; var k = max(1, ((from - first) / every).rounded(.up))
      while first + k * every < to, loop.numberOfLoops == 0 || k < Double(loop.numberOfLoops) { all.append((event, first + k * every)); k += 1 }
    }
    return all
  }
}
public func _simTrack(_ ref: MusicTrack) -> _SimTrack { Unmanaged<_SimTrack>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }
private func track(_ ref: MusicTrack) -> _SimTrack { _simTrack(ref) }

final class Sequence: @unchecked Sendable {
  let lock = NSRecursiveLock()
  var tracks: [_SimTrack] = [], type = MusicSequenceType.beats, callback: MusicSequenceUserCallback?, callbackInfo: UnsafeMutableRawPointer?, endpoint: MIDIEndpointRef = 0, graph: AUGraph?
  /// How many players run it
  var players = 0
  private(set) lazy var tempo = _SimTrack(self)
  var ref: MusicSequence { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func of(_ ref: MusicSequence) -> Sequence { Unmanaged<Sequence>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }

  private var changes: [(beat: Double, bpm: Double)] { tempo.events.filter { $0.type == kMusicEventType_ExtendedTempo }.map { ($0.time, $0.load(Double.self)) }.filter { $0.1 > 0 } }
  func seconds(_ beats: Double) -> Double {
    var at = 0.0, sum = 0.0, bpm = 120.0
    for change in changes { if change.beat >= beats { break }; sum += (change.beat - at) * 60 / bpm; (at, bpm) = (change.beat, change.bpm) }
    return sum + (beats - at) * 60 / bpm
  }
  func beats(_ seconds: Double) -> Double {
    var at = 0.0, sum = 0.0, bpm = 120.0
    for change in changes { let next = sum + (change.beat - at) * 60 / bpm; if next >= seconds { break }; (sum, at, bpm) = (next, change.beat, change.bpm) }
    return at + (seconds - sum) * bpm / 60
  }
  /// The bars that begin at each change of the time signature: beat, bar, and how many of which note.
  private var meters: [(beat: Double, bar: Int, count: Int, unit: Double)] {
    var all = [(beat: 0.0, bar: 1, count: 4, unit: 1.0)]
    for event in tempo.events where event.metaType == 0x58 && event.tail.count >= 2 {
      let data = event.tail, last = all.last!, bars = ((event.time - last.beat) / (Double(last.count) * last.unit)).rounded(.up), new = (event.time, last.bar + Int(bars), max(1, Int(data[0])), 4 / Double(1 << Int(min(data[1], 6))))
      if event.time == last.beat { all.removeLast() }; all.append(new)
    }
    return all
  }
  func bar(_ beats: Double, _ divisor: UInt32) -> CABarBeatTime {
    let m = meters.last { $0.beat <= beats } ?? meters[0], units = (beats - m.beat) / m.unit, whole = (units + 1e-9).rounded(.down), bars = (whole / Double(m.count)).rounded(.down)
    return CABarBeatTime(bar: Int32(m.bar + Int(bars)), beat: UInt16(whole - bars * Double(m.count)) + 1, subbeat: UInt16(max(0, (units - whole) * Double(divisor)).rounded()), subbeatDivisor: UInt16(clamping: divisor), reserved: 0)
  }
  func beats(_ time: CABarBeatTime) -> Double {
    let m = meters.last { $0.bar <= Int(time.bar) } ?? meters[0]
    return m.beat + (Double((Int(time.bar) - m.bar) * m.count + Int(time.beat) - 1) + (time.subbeatDivisor > 0 ? Double(time.subbeat) / Double(time.subbeatDivisor) : 0)) * m.unit
  }
  var length: Double { tracks.reduce(0) { max($0, $1.length + $1.offset) } }
}
private func locked<T>(_ s: Sequence, _ body: () -> T) -> T { s.lock.lock(); defer { s.lock.unlock() }; return body() }
private func change(_ ref: MusicTrack, _ body: (_SimTrack) -> Void) -> OSStatus { let t = track(ref); locked(t.sequence) { body(t) }; return noErr }

// MARK: Sequences

public func NewMusicSequence(_ out: UnsafeMutablePointer<MusicSequence?>) -> OSStatus { out.pointee = OpaquePointer(Unmanaged.passRetained(Sequence()).toOpaque()); return noErr }
public func DisposeMusicSequence(_ sequence: MusicSequence) -> OSStatus { Unmanaged<Sequence>.fromOpaque(UnsafeRawPointer(sequence)).release(); return noErr }
public func MusicSequenceNewTrack(_ sequence: MusicSequence, _ out: UnsafeMutablePointer<MusicTrack?>) -> OSStatus { let s = Sequence.of(sequence); return locked(s) { let t = _SimTrack(s); s.tracks.append(t); out.pointee = t.ref; return noErr } }
public func MusicSequenceDisposeTrack(_ sequence: MusicSequence, _ track: MusicTrack) -> OSStatus {
  let s = Sequence.of(sequence); return locked(s) { guard let i = s.tracks.firstIndex(where: { $0.ref == track }) else { return kAudioToolboxErr_TrackNotFound }; s.tracks.remove(at: i); return noErr }
}
public func MusicSequenceGetTrackCount(_ sequence: MusicSequence, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus { out.pointee = UInt32(Sequence.of(sequence).tracks.count); return noErr }
public func MusicSequenceGetIndTrack(_ sequence: MusicSequence, _ index: UInt32, _ out: UnsafeMutablePointer<MusicTrack?>) -> OSStatus { let all = Sequence.of(sequence).tracks; guard index < all.count else { return kAudioToolboxErr_TrackIndexError }; out.pointee = all[Int(index)].ref; return noErr }
public func MusicSequenceGetTrackIndex(_ sequence: MusicSequence, _ track: MusicTrack, _ out: UnsafeMutablePointer<UInt32>) -> OSStatus { guard let i = Sequence.of(sequence).tracks.firstIndex(where: { $0.ref == track }) else { return kAudioToolboxErr_TrackNotFound }; out.pointee = UInt32(i); return noErr }
public func MusicSequenceGetTempoTrack(_ sequence: MusicSequence, _ out: UnsafeMutablePointer<MusicTrack?>) -> OSStatus { out.pointee = Sequence.of(sequence).tempo.ref; return noErr }
extension Sequence {
  /// The instrument of the sequence's graph that a track plays: the node it names, or the first one.
  func instrument(_ node: AUNode) -> AudioUnit? { endpoint == 0 ? graph.flatMap { simInstrument($0, node) } : nil }
}
public func MusicSequenceSetAUGraph(_ sequence: MusicSequence, _ graph: AUGraph?) -> OSStatus { Sequence.of(sequence).graph = graph; return noErr }
public func MusicSequenceGetAUGraph(_ sequence: MusicSequence, _ out: UnsafeMutablePointer<AUGraph?>) -> OSStatus { out.pointee = Sequence.of(sequence).graph; return noErr }
public func MusicSequenceSetMIDIEndpoint(_ sequence: MusicSequence, _ endpoint: MIDIEndpointRef) -> OSStatus { let s = Sequence.of(sequence); return locked(s) { s.endpoint = endpoint; for t in s.tracks { t.endpoint = endpoint }; return noErr } }
public func MusicSequenceSetSequenceType(_ sequence: MusicSequence, _ type: MusicSequenceType) -> OSStatus { Sequence.of(sequence).type = type; return noErr }
public func MusicSequenceGetSequenceType(_ sequence: MusicSequence, _ out: UnsafeMutablePointer<MusicSequenceType>) -> OSStatus { out.pointee = Sequence.of(sequence).type; return noErr }
public func MusicSequenceSetUserCallback(_ sequence: MusicSequence, _ callback: MusicSequenceUserCallback?, _ info: UnsafeMutableRawPointer?) -> OSStatus { let s = Sequence.of(sequence); return locked(s) { s.callback = callback; s.callbackInfo = info; return noErr } }
public func MusicSequenceGetSecondsForBeats(_ sequence: MusicSequence, _ beats: MusicTimeStamp, _ out: UnsafeMutablePointer<Float64>) -> OSStatus { let s = Sequence.of(sequence); out.pointee = locked(s) { s.seconds(beats) }; return noErr }
public func MusicSequenceGetBeatsForSeconds(_ sequence: MusicSequence, _ seconds: Float64, _ out: UnsafeMutablePointer<MusicTimeStamp>) -> OSStatus { let s = Sequence.of(sequence); out.pointee = locked(s) { s.beats(seconds) }; return noErr }
public func MusicSequenceBeatsToBarBeatTime(_ sequence: MusicSequence, _ beats: MusicTimeStamp, _ divisor: UInt32, _ out: UnsafeMutablePointer<CABarBeatTime>) -> OSStatus { let s = Sequence.of(sequence); out.pointee = locked(s) { s.bar(beats, divisor) }; return noErr }
public func MusicSequenceBarBeatTimeToBeats(_ sequence: MusicSequence, _ time: UnsafePointer<CABarBeatTime>, _ out: UnsafeMutablePointer<MusicTimeStamp>) -> OSStatus { let s = Sequence.of(sequence); out.pointee = locked(s) { s.beats(time.pointee) }; return noErr }
public func MusicSequenceReverse(_ sequence: MusicSequence) -> OSStatus {
  let s = Sequence.of(sequence); return locked(s) {
    let end = s.length
    for t in s.tracks { t.events = t.events.reversed().map { $0.moved(max(0, end - $0.time - $0.length) - $0.time) }.sorted { $0.time < $1.time } }
    // Each speed holds until the next one, so it now begins where that was.
    var bpm = 120.0, new: [MusicEvent] = [], last = 0.0
    for event in s.tempo.events where event.type == kMusicEventType_ExtendedTempo { if event.time > last { new.insert(MusicEvent(max(0, end - event.time), kMusicEventType_ExtendedTempo, bpm), at: 0) }; (bpm, last) = (event.load(Double.self), event.time) }
    if !new.isEmpty || bpm != 120 { new.insert(MusicEvent(0, kMusicEventType_ExtendedTempo, bpm), at: 0) }
    s.tempo.events = new + s.tempo.events.filter { $0.type != kMusicEventType_ExtendedTempo }; s.tempo.events.sort { $0.time < $1.time }
    return noErr
  }
}
/// Negative frames each second in the high byte and ticks each frame in the low one, as in a file.
public func MusicSequenceSetSMPTEResolution(_ fps: Int8, _ ticks: UInt8) -> Int16 { Int16(bitPattern: UInt16(UInt8(bitPattern: fps > 0 ? -fps : fps)) << 8 | UInt16(ticks)) }
public func MusicSequenceGetSMPTEResolution(_ resolution: Int16, _ fps: UnsafeMutablePointer<Int8>, _ ticks: UnsafeMutablePointer<UInt8>) { let bits = UInt16(bitPattern: resolution); fps.pointee = Int8(bitPattern: UInt8(bits >> 8)); ticks.pointee = UInt8(bits & 255) }
public func MusicSequenceGetInfoDictionary(_ sequence: MusicSequence) -> CFDictionary {
  let s = Sequence.of(sequence); return locked(s) {
    var info: [String: Any] = ["approximate duration in seconds": s.seconds(s.length)]
    if let first = s.tempo.events.first(where: { $0.type == kMusicEventType_ExtendedTempo }) { info["tempo"] = first.load(Double.self) }
    let metas = (s.tempo.events + s.tracks.flatMap(\.events)).filter { $0.type == kMusicEventType_Meta }
    if let m = metas.first(where: { $0.metaType == 0x58 })?.tail, m.count >= 2 { info["time signature"] = "\(m[0])/\(1 << Int(min(m[1], 6)))" }
    if let m = metas.first(where: { $0.metaType == 0x59 })?.tail, m.count >= 2 {
      let place = Int(Int8(bitPattern: m[0])) + (m[1] == 1 ? 3 : 0), names = ["Cb", "Gb", "Db", "Ab", "Eb", "Bb", "F", "C", "G", "D", "A", "E", "B", "F#", "C#", "G#", "D#", "A#"]
      if names.indices.contains(place + 7) { info["key signature"] = names[place + 7] + (m[1] == 1 ? "m" : "") }
    }
    for (type, name) in [(UInt8(3), "title"), (2, "copyright")] { if let m = metas.first(where: { $0.metaType == type }) { info[name] = String(decoding: m.tail, as: UTF8.self) } }
    return info as NSDictionary
  }
}

// MARK: Tracks

private func add(_ ref: MusicTrack, _ time: Double, _ type: MusicEventType, _ data: UnsafeRawPointer) -> OSStatus {
  guard time >= 0, let size = MusicEvent.size(type, data) else { return kAudio_ParamError }; return change(ref) { $0.add(MusicEvent(time, type, data, size)) }
}
public func MusicTrackNewMIDINoteEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ message: UnsafePointer<MIDINoteMessage>) -> OSStatus { add(track, time, kMusicEventType_MIDINoteMessage, message) }
public func MusicTrackNewMIDIChannelEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ message: UnsafePointer<MIDIChannelMessage>) -> OSStatus { add(track, time, kMusicEventType_MIDIChannelMessage, message) }
public func MusicTrackNewMIDIRawDataEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ data: UnsafePointer<MIDIRawData>) -> OSStatus { add(track, time, kMusicEventType_MIDIRawData, data) }
public func MusicTrackNewExtendedNoteEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ event: UnsafePointer<ExtendedNoteOnEvent>) -> OSStatus { add(track, time, kMusicEventType_ExtendedNote, event) }
public func MusicTrackNewParameterEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ event: UnsafePointer<ParameterEvent>) -> OSStatus { add(track, time, kMusicEventType_Parameter, event) }
public func MusicTrackNewExtendedTempoEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ bpm: Float64) -> OSStatus {
  let t = _simTrack(track); guard t === t.sequence.tempo else { return kAudioToolboxErr_InvalidEventType }; var bpm = bpm; return add(track, time, kMusicEventType_ExtendedTempo, &bpm)
}
public func MusicTrackNewMetaEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ event: UnsafePointer<MIDIMetaEvent>) -> OSStatus { add(track, time, kMusicEventType_Meta, event) }
public func MusicTrackNewUserEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ data: UnsafePointer<MusicEventUserData>) -> OSStatus { add(track, time, kMusicEventType_User, data) }
public func MusicTrackNewAUPresetEvent(_ track: MusicTrack, _ time: MusicTimeStamp, _ event: UnsafePointer<AUPresetEvent>) -> OSStatus { add(track, time, kMusicEventType_AUPreset, event) }
public func MusicTrackGetSequence(_ track: MusicTrack, _ out: UnsafeMutablePointer<MusicSequence?>) -> OSStatus { out.pointee = _simTrack(track).sequence.ref; return noErr }
public func MusicTrackSetDestNode(_ track: MusicTrack, _ node: AUNode) -> OSStatus { change(track) { $0.node = node; $0.endpoint = 0 } }
public func MusicTrackGetDestNode(_ track: MusicTrack, _ out: UnsafeMutablePointer<AUNode>) -> OSStatus { let t = _simTrack(track); guard t.endpoint == 0 else { return kAudioToolboxErr_IllegalTrackDestination }; out.pointee = t.node; return noErr }
public func MusicTrackSetDestMIDIEndpoint(_ track: MusicTrack, _ endpoint: MIDIEndpointRef) -> OSStatus { _simTrack(track).sequence.players > 0 ? kAudioToolboxErr_InvalidPlayerState : change(track) { $0.endpoint = endpoint; $0.node = 0 } }
public func MusicTrackGetDestMIDIEndpoint(_ track: MusicTrack, _ out: UnsafeMutablePointer<MIDIEndpointRef>) -> OSStatus { let t = _simTrack(track); guard t.node == 0 else { return kAudioToolboxErr_IllegalTrackDestination }; out.pointee = t.endpoint; return noErr }

/// Clears a part. Returns what was in it.
@discardableResult private func take(_ t: _SimTrack, _ from: Double, _ to: Double) -> [MusicEvent] { let part = t.events.filter { $0.time >= from && $0.time < to }; t.events.removeAll { $0.time >= from && $0.time < to }; return part }
private func shift(_ t: _SimTrack, from: Double, by: Double) { for event in t.events where event.time >= from { event.time += by } }
public func MusicTrackMoveEvents(_ track: MusicTrack, _ from: MusicTimeStamp, _ to: MusicTimeStamp, _ by: MusicTimeStamp) -> OSStatus { change(track) { t in for event in take(t, from, to) { event.time = max(0, event.time + by); t.add(event) } } }
public func MusicTrackClear(_ track: MusicTrack, _ from: MusicTimeStamp, _ to: MusicTimeStamp) -> OSStatus { change(track) { take($0, from, to) } }
public func MusicTrackCut(_ track: MusicTrack, _ from: MusicTimeStamp, _ to: MusicTimeStamp) -> OSStatus { change(track) { take($0, from, to); if to < kMusicTimeStamp_EndOfTrack { shift($0, from: to, by: from - to) } } }
private func copy(_ source: MusicTrack, _ from: Double, _ to: Double) -> [MusicEvent] { let t = track(source); return locked(t.sequence) { t.events.filter { $0.time >= from && $0.time < to }.map { $0.moved(-from) } } }
public func MusicTrackCopyInsert(_ source: MusicTrack, _ from: MusicTimeStamp, _ to: MusicTimeStamp, _ destination: MusicTrack, _ at: MusicTimeStamp) -> OSStatus {
  let part = copy(source, from, to), long = min(to, max(from, track(source).length)) - from
  return change(destination) { t in shift(t, from: at, by: long); for event in part { event.time += at; t.add(event) } }
}
public func MusicTrackMerge(_ source: MusicTrack, _ from: MusicTimeStamp, _ to: MusicTimeStamp, _ destination: MusicTrack, _ at: MusicTimeStamp) -> OSStatus { let part = copy(source, from, to); return change(destination) { t in for event in part { event.time += at; t.add(event) } } }

public func MusicTrackSetProperty(_ track: MusicTrack, _ property: UInt32, _ data: UnsafeMutableRawPointer, _ size: UInt32) -> OSStatus {
  let sizes: [UInt32: Int] = [kSequenceTrackProperty_LoopInfo: 12, kSequenceTrackProperty_OffsetTime: 8, kSequenceTrackProperty_MuteStatus: 1, kSequenceTrackProperty_SoloStatus: 1, kSequenceTrackProperty_AutomatedParameters: 4, kSequenceTrackProperty_TrackLength: 8]
  guard let least = sizes[property] else { return property == kSequenceTrackProperty_TimeResolution ? kAudioUnitErr_PropertyNotWritable : kAudioUnitErr_InvalidProperty }
  guard size == 0 || Int(size) >= least else { return kAudioUnitErr_InvalidPropertyValue }  // AudioKit gives 0, and that works on iOS
  return change(track) { t in
    switch property {
    case kSequenceTrackProperty_LoopInfo: t.loop = MusicTrackLoopInfo(loopDuration: data.loadUnaligned(as: Double.self), numberOfLoops: data.loadUnaligned(fromByteOffset: 8, as: Int32.self))
    case kSequenceTrackProperty_OffsetTime: t.offset = data.loadUnaligned(as: Double.self)
    case kSequenceTrackProperty_MuteStatus: t.isMuted = data.load(as: UInt8.self) != 0
    case kSequenceTrackProperty_SoloStatus: t.isSolo = data.load(as: UInt8.self) != 0
    case kSequenceTrackProperty_AutomatedParameters: t.automated = data.loadUnaligned(as: UInt32.self)
    default:   // What lies behind the new end is gone, except changes of tempo and time signature, as AudioKit's tests show.
      let end = data.loadUnaligned(as: Double.self); t.ownLength = end; if t !== t.sequence.tempo { t.events.removeAll { $0.time >= end } }
    }
  }
}
public func MusicTrackGetProperty(_ track: MusicTrack, _ property: UInt32, _ out: UnsafeMutableRawPointer, _ size: UnsafeMutablePointer<UInt32>) -> OSStatus {
  let t = _simTrack(track)
  func give<T>(_ value: T) -> OSStatus { let need = MemoryLayout<T>.size; guard size.pointee == 0 || Int(size.pointee) >= need else { return kAudioUnitErr_InvalidPropertyValue }; withUnsafeBytes(of: value) { out.copyMemory(from: $0.baseAddress!, byteCount: need) }; size.pointee = UInt32(need); return noErr }
  return locked(t.sequence) {
    switch property {
    case kSequenceTrackProperty_LoopInfo: give(t.loop)
    case kSequenceTrackProperty_OffsetTime: give(t.offset)
    case kSequenceTrackProperty_MuteStatus: give(t.isMuted)
    case kSequenceTrackProperty_SoloStatus: give(t.isSolo)
    case kSequenceTrackProperty_AutomatedParameters: give(t.automated)
    case kSequenceTrackProperty_TrackLength: give(t.length)
    case kSequenceTrackProperty_TimeResolution: t === t.sequence.tempo ? give(t.resolution) : kAudioUnitErr_InvalidProperty
    default: kAudioUnitErr_InvalidProperty
    }
  }
}

// MARK: Iterators

private final class Place { let track: _SimTrack, owner: Sequence; var index = 0; init(_ t: _SimTrack) { track = t; owner = t.sequence } }
private func place(_ ref: MusicEventIterator) -> Place { Unmanaged<Place>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }
private func at(_ ref: MusicEventIterator, _ body: (Place) -> OSStatus) -> OSStatus { let p = place(ref); return locked(p.owner) { body(p) } }
private func here(_ ref: MusicEventIterator, _ body: (Place, MusicEvent) -> OSStatus) -> OSStatus { at(ref) { $0.track.events.indices.contains($0.index) ? body($0, $0.track.events[$0.index]) : kAudioToolboxErr_EndOfTrack } }
public func NewMusicEventIterator(_ track: MusicTrack, _ out: UnsafeMutablePointer<MusicEventIterator?>) -> OSStatus { out.pointee = OpaquePointer(Unmanaged.passRetained(Place(_simTrack(track))).toOpaque()); return noErr }
public func DisposeMusicEventIterator(_ iterator: MusicEventIterator) -> OSStatus { Unmanaged<Place>.fromOpaque(UnsafeRawPointer(iterator)).release(); return noErr }
public func MusicEventIteratorSeek(_ iterator: MusicEventIterator, _ time: MusicTimeStamp) -> OSStatus { at(iterator) { p in p.index = p.track.events.firstIndex { $0.time >= time } ?? p.track.events.count; return noErr } }
public func MusicEventIteratorNextEvent(_ iterator: MusicEventIterator) -> OSStatus { at(iterator) { p in guard p.index < p.track.events.count else { return kAudioToolboxErr_EndOfTrack }; p.index += 1; return noErr } }
public func MusicEventIteratorPreviousEvent(_ iterator: MusicEventIterator) -> OSStatus { at(iterator) { p in guard p.index > 0 else { return kAudioToolboxErr_StartOfTrack }; p.index -= 1; return noErr } }
public func MusicEventIteratorHasCurrentEvent(_ iterator: MusicEventIterator, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { at(iterator) { p in out.pointee = DarwinBoolean(p.index < p.track.events.count); return noErr } }
public func MusicEventIteratorHasNextEvent(_ iterator: MusicEventIterator, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { at(iterator) { p in out.pointee = DarwinBoolean(p.index + 1 < p.track.events.count); return noErr } }
public func MusicEventIteratorHasPreviousEvent(_ iterator: MusicEventIterator, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { at(iterator) { p in out.pointee = DarwinBoolean(p.index > 0 && !p.track.events.isEmpty); return noErr } }
public func MusicEventIteratorGetEventInfo(_ iterator: MusicEventIterator, _ time: UnsafeMutablePointer<MusicTimeStamp>, _ type: UnsafeMutablePointer<MusicEventType>, _ data: UnsafeMutablePointer<UnsafeRawPointer?>, _ size: UnsafeMutablePointer<UInt32>) -> OSStatus {
  here(iterator) { _, event in time.pointee = event.time; type.pointee = event.type; data.pointee = UnsafeRawPointer(event.bytes); size.pointee = UInt32(event.size); return noErr }
}
public func MusicEventIteratorSetEventInfo(_ iterator: MusicEventIterator, _ type: MusicEventType, _ data: UnsafeRawPointer) -> OSStatus { here(iterator) { p, event in guard let size = MusicEvent.size(type, data) else { return kAudioToolboxErr_InvalidEventType }; p.track.events[p.index] = MusicEvent(event.time, type, data, size); return noErr } }
public func MusicEventIteratorSetEventTime(_ iterator: MusicEventIterator, _ time: MusicTimeStamp) -> OSStatus { here(iterator) { p, event in p.track.events.remove(at: p.index); event.time = time; p.track.add(event); p.index = p.track.events.firstIndex { $0 === event }!; return noErr } }
public func MusicEventIteratorDeleteEvent(_ iterator: MusicEventIterator) -> OSStatus { here(iterator) { p, _ in p.track.events.remove(at: p.index); return noErr } }

// MARK: Standard MIDI Files

private struct Reader {
  var data: ArraySlice<UInt8>
  mutating func byte() -> UInt8? { data.popFirst() }
  mutating func take(_ n: Int) -> [UInt8]? { guard n >= 0, n <= data.count else { return nil }; defer { data = data.dropFirst(n) }; return Array(data.prefix(n)) }
  mutating func number(_ n: Int) -> Int? { take(n)?.reduce(0) { $0 << 8 | Int($1) } }
  /// Seven bits in each byte
  mutating func variable() -> Int? { var v = 0; for _ in 0..<4 { guard let b = byte() else { return nil }; v = v << 7 | Int(b & 127); if b < 128 { return v } }; return nil }
}
private func parse(_ bytes: [UInt8], into s: Sequence, byChannel: Bool) -> Bool {
  var file = Reader(data: bytes[...])
  if bytes.starts(with: Array("RIFF".utf8)), let at = (0..<max(0, bytes.count - 8)).first(where: { bytes[$0...].starts(with: Array("data".utf8)) }) { file.data = bytes[(at + 8)...] }
  guard file.take(4) == Array("MThd".utf8), let head = file.number(4), head >= 6, let format = file.number(2), file.number(2) != nil, let rawDivision = file.number(2), file.take(head - 6) != nil, rawDivision != 0 else { return false }
  // Ticks for a beat, or for a part of a second, which are two beats at the usual speed
  let perBeat = rawDivision & 0x8000 == 0 ? Double(rawDivision) : Double(256 - rawDivision >> 8) * Double(rawDivision & 255) / 2
  if rawDivision & 0x8000 == 0 { s.tempo.resolution = Int16(rawDivision) }
  var number = 0, channels: [Int: _SimTrack] = [:]
  while let name = file.take(4), let size = file.number(4) {
    var chunk = Reader(data: file.data.prefix(size)); file.data = file.data.dropFirst(size); guard name == Array("MTrk".utf8) else { continue }
    let whole = _SimTrack(s); var tick = 0, status: UInt8 = 0, open: [Int: [(time: Double, velocity: UInt8)]] = [:], found: [(channel: Int?, event: MusicEvent)] = [], end: Double?
    while let delta = chunk.variable(), let first = chunk.byte() {
      tick += delta; let time = Double(tick) / perBeat; var data1 = first
      if first == 0xFF {
        guard let type = chunk.byte(), let n = chunk.variable(), let data = chunk.take(n) else { break }
        switch type {
        case 0x2F: end = time
        case 0x51 where n == 3: let micro = data.reduce(0) { $0 << 8 | Int($1) }; if micro > 0 { s.tempo.add(MusicEvent(time, kMusicEventType_ExtendedTempo, 60_000_000 / Double(micro))) }
        case 0x54, 0x58, 0x59: s.tempo.add(.meta(time, type, data))
        default: found.append((nil, .meta(time, type, data)))
        }
        if type == 0x2F { break }; continue
      }
      if first == 0xF0 || first == 0xF7 { guard let n = chunk.variable(), let data = chunk.take(n) else { break }; found.append((nil, .raw(time, (first == 0xF0 ? [0xF0] : []) + data))); continue }
      if first >= 0x80 { status = first; guard let next = chunk.byte() else { break }; data1 = next }  // or the same kind as before
      guard status >= 0x80, status < 0xF0 else { break }
      let kind = status >> 4, channel = Int(status & 15); var data2: UInt8 = 0
      if kind != 12 && kind != 13 { guard let next = chunk.byte() else { break }; data2 = next }
      let key = channel << 8 | Int(data1)
      if kind == 9 && data2 > 0 { open[key, default: []].append((time, data2)) }
      else if kind == 8 || kind == 9 {
        guard var waiting = open[key], !waiting.isEmpty else { continue }; let on = waiting.removeFirst(); open[key] = waiting
        found.append((channel, MusicEvent(on.time, kMusicEventType_MIDINoteMessage, MIDINoteMessage(channel: UInt8(channel), note: data1, velocity: on.velocity, releaseVelocity: kind == 8 ? data2 : 0, duration: Float32(time - on.time)))))
      } else { found.append((channel, MusicEvent(time, kMusicEventType_MIDIChannelMessage, MIDIChannelMessage(status: status, data1: data1, data2: data2, reserved: 0)))) }
    }
    for (key, waiting) in open { for on in waiting { found.append((key >> 8, MusicEvent(on.time, kMusicEventType_MIDINoteMessage, MIDINoteMessage(channel: UInt8(key >> 8), note: UInt8(key & 255), velocity: on.velocity, releaseVelocity: 0, duration: Float32(max(0, (end ?? Double(tick) / perBeat) - on.time)))))) } }
    found.sort { $0.event.time < $1.event.time }
    if byChannel { for (channel, event) in found { let t = channels[channel ?? 16] ?? _SimTrack(s); channels[channel ?? 16] = t; t.add(event) } }
    else if !(number == 0 && format == 1 && found.isEmpty) { whole.events = found.map(\.event); whole.ownLength = end; s.tracks.append(whole) }
    number += 1
  }
  s.tracks += channels.sorted { $0.key < $1.key }.map(\.value)
  return number > 0
}
public func MusicSequenceFileLoadData(_ sequence: MusicSequence, _ data: CFData, _ type: MusicSequenceFileTypeID, _ flags: MusicSequenceLoadFlags) -> OSStatus {
  let s = Sequence.of(sequence); return locked(s) { parse(Array(data as Data), into: s, byChannel: flags.contains(.smf_ChannelsToTracks)) ? noErr : kAudioFileInvalidFileError }
}
public func MusicSequenceFileLoad(_ sequence: MusicSequence, _ url: CFURL, _ type: MusicSequenceFileTypeID, _ flags: MusicSequenceLoadFlags) -> OSStatus {
  guard let data = try? Data(contentsOf: url as URL) else { return -43 }; return MusicSequenceFileLoadData(sequence, data as NSData, type, flags)
}
private func write(_ s: Sequence, _ given: Int16) -> Data {
  let resolution = given == 0 ? 480 : given, bits = UInt16(bitPattern: resolution)
  let perBeat = resolution > 0 ? Double(resolution) : Double(256 - Int(bits >> 8)) * Double(bits & 255) / 2
  func big(_ n: Int, _ count: Int) -> [UInt8] { (0..<count).reversed().map { UInt8(truncatingIfNeeded: n >> ($0 * 8)) } }
  func variable(_ n: Int) -> [UInt8] { var out = [UInt8(n & 127)], n = n >> 7; while n > 0 { out.insert(UInt8(n & 127) | 128, at: 0); n >>= 7 }; return out }
  func chunk(_ t: _SimTrack) -> [UInt8] {
    var all: [(tick: Int, order: Int, bytes: [UInt8])] = []
    for event in t.events {
      let tick = Int((event.time * perBeat).rounded())
      func note(_ channel: UInt8, _ key: UInt8, _ velocity: UInt8, _ release: UInt8) { all.append((tick, 1, [0x90 | channel & 15, key & 127, max(1, velocity & 127)])); all.append((max(tick + 1, Int(((event.time + event.length) * perBeat).rounded())), 0, [0x80 | channel & 15, key & 127, release & 127])) }
      switch event.type {
      case kMusicEventType_MIDINoteMessage: let m = event.load(MIDINoteMessage.self); note(m.channel, m.note, m.velocity, m.releaseVelocity)
      case kMusicEventType_ExtendedNote: let m = event.load(ExtendedNoteOnEvent.self); note(UInt8(m.groupID & 15), UInt8(max(0, min(127, m.extendedParams.mPitch))), UInt8(max(0, min(127, m.extendedParams.mVelocity))), 0)
      case kMusicEventType_MIDIChannelMessage: let m = event.load(MIDIChannelMessage.self); all.append((tick, 1, [12, 13].contains(m.status >> 4) ? [m.status, m.data1] : [m.status, m.data1, m.data2]))
      case kMusicEventType_MIDIRawData: let d = event.tail; all.append((tick, 1, d.first == 0xF0 ? [0xF0] + variable(d.count - 1) + d.dropFirst() : [0xF7] + variable(d.count) + d))
      case kMusicEventType_Meta: let d = event.tail; all.append((tick, 1, [0xFF, event.metaType!] + variable(d.count) + d))
      case kMusicEventType_ExtendedTempo: all.append((tick, 1, [0xFF, 0x51, 3] + big(Int((60_000_000 / event.load(Double.self)).rounded()), 3)))
      default: break  // The others have no place in a file.
      }
    }
    var out: [UInt8] = [], at = 0
    for (_, one) in all.enumerated().sorted(by: { ($0.element.tick, $0.element.order, $0.offset) < ($1.element.tick, $1.element.order, $1.offset) }) { out += variable(one.tick - at) + one.bytes; at = one.tick }
    out += variable(max(0, Int((t.length * perBeat).rounded()) - at)) + [0xFF, 0x2F, 0]
    return Array("MTrk".utf8) + big(out.count, 4) + out
  }
  return Data(Array("MThd".utf8) + big(6, 4) + big(1, 2) + big(s.tracks.count + 1, 2) + big(Int(bits), 2) + chunk(s.tempo) + s.tracks.flatMap(chunk))
}
public func MusicSequenceFileCreateData(_ sequence: MusicSequence, _ type: MusicSequenceFileTypeID, _ flags: MusicSequenceFileFlags, _ resolution: Int16, _ out: UnsafeMutablePointer<Unmanaged<CFData>?>) -> OSStatus {
  guard type != .iMelodyType else { return kAudioFileUnsupportedFileTypeError }; let s = Sequence.of(sequence); out.pointee = .passRetained(locked(s) { write(s, resolution) } as NSData); return noErr
}
public func MusicSequenceFileCreate(_ sequence: MusicSequence, _ url: CFURL, _ type: MusicSequenceFileTypeID, _ flags: MusicSequenceFileFlags, _ resolution: Int16) -> OSStatus {
  guard type != .iMelodyType else { return kAudioFileUnsupportedFileTypeError }; let url = url as URL, s = Sequence.of(sequence)
  if !flags.contains(.eraseFile), FileManager.default.fileExists(atPath: url.path) { return -48 }
  return (try? locked(s) { write(s, resolution) }.write(to: url)) == nil ? kAudioFilePermissionsError : noErr
}

// For AVMusicTrack, which moves events while it goes through them.
public func _simEvents(_ ref: MusicTrack, from: MusicTimeStamp) -> [AnyObject] { let t = track(ref); return locked(t.sequence) { t.events.filter { $0.time >= from } } }
public func _simMove(_ ref: MusicTrack, _ event: AnyObject, _ time: MusicTimeStamp) { _ = change(ref) { t in guard let event = event as? MusicEvent, let i = t.events.firstIndex(where: { $0 === event }) else { return }; t.events.remove(at: i); event.time = time; t.add(event) } }
