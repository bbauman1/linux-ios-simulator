@_spi(Simulator) import AudioToolbox
import CoreFoundation
import Foundation

// AVAudioSequencer plays a sequence of AudioToolbox into the instruments of an engine, or to MIDI devices.

public typealias AVMusicTimeStamp = Double
public let AVMusicTimeStampEndOfTrack = Double.greatestFiniteMagnitude
public struct AVBeatRange: Hashable, Sendable {
  public var start: AVMusicTimeStamp, length: AVMusicTimeStamp
  public init() { start = 0; length = 0 }
  public init(start: AVMusicTimeStamp, length: AVMusicTimeStamp) { self.start = start; self.length = length }
  fileprivate var end: Double { length >= AVMusicTimeStampEndOfTrack - max(0, start) ? AVMusicTimeStampEndOfTrack : start + length }
}
public func AVMakeBeatRange(_ start: AVMusicTimeStamp, _ length: AVMusicTimeStamp) -> AVBeatRange { AVBeatRange(start: start, length: length) }
public struct AVMusicSequenceLoadOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let smf_ChannelsToTracks = Self(rawValue: 1) }
public enum AVMusicTrackLoopCount: Int, Sendable { case forever = -1 }
public typealias AVAudioSequencerUserCallback = (AVMusicTrack, Data, AVMusicTimeStamp) -> Void
public typealias AVMusicEventEnumerationBlock = (AVMusicEvent, UnsafeMutablePointer<AVMusicTimeStamp>, UnsafeMutablePointer<ObjCBool>) -> Void

private func check(_ status: OSStatus) throws { if status != noErr { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) } }

// MARK: Events

open class AVMusicEvent: NSObject, @unchecked Sendable { func add(to track: MusicTrack, at time: Double) -> OSStatus { noErr } }
open class AVMIDINoteEvent: AVMusicEvent, @unchecked Sendable {
  open var channel: UInt32, key: UInt32, velocity: UInt32, duration: AVMusicTimeStamp
  public init(channel: UInt32, key keyNum: UInt32, velocity: UInt32, duration: AVMusicTimeStamp) { self.channel = channel; key = keyNum; self.velocity = velocity; self.duration = duration }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { var m = MIDINoteMessage(channel: UInt8(clamping: channel), note: UInt8(clamping: key), velocity: UInt8(clamping: velocity), releaseVelocity: 0, duration: Float32(duration)); return MusicTrackNewMIDINoteEvent(track, time, &m) }
}
open class AVMIDIChannelEvent: AVMusicEvent, @unchecked Sendable {
  open var channel: UInt32
  init(on channel: UInt32) { self.channel = channel }
  var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (0, 0, 0) }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { let b = bytes; var m = MIDIChannelMessage(status: b.kind << 4 | UInt8(channel & 15), data1: UInt8(b.one & 127), data2: UInt8(b.two & 127), reserved: 0); return MusicTrackNewMIDIChannelEvent(track, time, &m) }
}
open class AVMIDIControlChangeEvent: AVMIDIChannelEvent, @unchecked Sendable {
  public enum MessageType: Int, Sendable {
    case bankSelect = 0, modWheel, breath, foot = 4, portamentoTime, dataEntry, volume, balance, pan = 10, expression, sustain = 64, portamento, sostenuto, soft, legatoPedal, hold2Pedal, filterResonance = 71, releaseTime, attackTime, brightness, decayTime, vibratoRate, vibratoDepth, vibratoDelay
    case reverbLevel = 91, chorusLevel = 93, RPN_LSB = 100, RPN_MSB, allSoundOff = 120, resetAllControllers, allNotesOff = 123, omniModeOff, omniModeOn, monoModeOn, monoModeOff
  }
  private let number: UInt8
  open private(set) var value: UInt32
  open var messageType: MessageType { MessageType(rawValue: Int(number)) ?? .bankSelect }
  public init(channel: UInt32, messageType: MessageType, value: UInt32) { number = UInt8(messageType.rawValue); self.value = value; super.init(on: channel) }
  init(channel: UInt32, number: UInt8, value: UInt32) { self.number = number; self.value = value; super.init(on: channel) }
  override var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (11, UInt32(number), value) }
}
open class AVMIDIPolyPressureEvent: AVMIDIChannelEvent, @unchecked Sendable {
  open var key: UInt32, pressure: UInt32
  public init(channel: UInt32, key: UInt32, pressure: UInt32) { self.key = key; self.pressure = pressure; super.init(on: channel) }
  override var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (10, key, pressure) }
}
open class AVMIDIProgramChangeEvent: AVMIDIChannelEvent, @unchecked Sendable {
  open var programNumber: UInt32
  public init(channel: UInt32, programNumber: UInt32) { self.programNumber = programNumber; super.init(on: channel) }
  override var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (12, programNumber, 0) }
}
open class AVMIDIChannelPressureEvent: AVMIDIChannelEvent, @unchecked Sendable {
  open var pressure: UInt32
  public init(channel: UInt32, pressure: UInt32) { self.pressure = pressure; super.init(on: channel) }
  override var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (13, pressure, 0) }
}
open class AVMIDIPitchBendEvent: AVMIDIChannelEvent, @unchecked Sendable {
  open var value: UInt32
  public init(channel: UInt32, value: UInt32) { self.value = value; super.init(on: channel) }
  override var bytes: (kind: UInt8, one: UInt32, two: UInt32) { (14, value & 127, value >> 7) }
}
open class AVMIDISysexEvent: AVMusicEvent, @unchecked Sendable {
  let data: Data; open var sizeInBytes: UInt32 { UInt32(data.count) }
  public init(data: Data) { self.data = data }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { sized(data) { MusicTrackNewMIDIRawDataEvent(track, time, $0.assumingMemoryBound(to: MIDIRawData.self)) } }
}
open class AVMusicUserEvent: AVMusicEvent, @unchecked Sendable {
  let data: Data; open var sizeInBytes: UInt32 { UInt32(data.count) }
  public init(data: Data) { self.data = data }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { sized(data) { MusicTrackNewUserEvent(track, time, $0.assumingMemoryBound(to: MusicEventUserData.self)) } }
}
/// The bytes with their number in front
private func sized(_ data: Data, _ head: [UInt8] = [], _ body: (UnsafeRawPointer) -> OSStatus) -> OSStatus { let all = head + withUnsafeBytes(of: UInt32(data.count)) { Array($0) } + data + [0, 0, 0, 0]; return all.withUnsafeBytes { body($0.baseAddress!) } }
open class AVMIDIMetaEvent: AVMusicEvent, @unchecked Sendable {
  public enum EventType: Int, Sendable { case sequenceNumber = 0, text, copyright, trackName, instrument, lyric, marker, cuePoint, midiChannel = 0x20, midiPort, endOfTrack = 0x2F, tempo = 0x51, smpteOffset = 0x54, timeSignature = 0x58, keySignature, proprietaryEvent = 0x7F }
  public let type: EventType; let data: Data
  public init(type: EventType, data: Data) { self.type = type; self.data = data }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { sized(data, [UInt8(type.rawValue), 0, 0, 0]) { MusicTrackNewMetaEvent(track, time, $0.assumingMemoryBound(to: MIDIMetaEvent.self)) } }
}
open class AVExtendedNoteOnEvent: AVMusicEvent, @unchecked Sendable {
  public static let defaultInstrument: UInt32 = 0xFFFF_FFFF
  open var midiNote: Float, velocity: Float, instrumentID: UInt32, groupID: UInt32, duration: AVMusicTimeStamp
  public convenience init(midiNote: Float, velocity: Float, groupID: UInt32, duration: AVMusicTimeStamp) { self.init(midiNote: midiNote, velocity: velocity, instrumentID: Self.defaultInstrument, groupID: groupID, duration: duration) }
  public init(midiNote: Float, velocity: Float, instrumentID: UInt32, groupID: UInt32, duration: AVMusicTimeStamp) { self.midiNote = midiNote; self.velocity = velocity; self.instrumentID = instrumentID; self.groupID = groupID; self.duration = duration }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { var e = ExtendedNoteOnEvent(instrumentID: instrumentID, groupID: groupID, duration: Float32(duration), extendedParams: MusicDeviceNoteParams(argCount: 2, mPitch: midiNote, mVelocity: velocity, mControls: NoteParamsControlValue())); return MusicTrackNewExtendedNoteEvent(track, time, &e) }
}
open class AVParameterEvent: AVMusicEvent, @unchecked Sendable {
  open var parameterID: UInt32, scope: UInt32, element: UInt32, value: Float
  public init(parameterID: UInt32, scope: UInt32, element: UInt32, value: Float) { self.parameterID = parameterID; self.scope = scope; self.element = element; self.value = value }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { var e = ParameterEvent(parameterID: parameterID, scope: scope, element: element, value: value); return MusicTrackNewParameterEvent(track, time, &e) }
}
open class AVAUPresetEvent: AVMusicEvent, @unchecked Sendable {
  open var scope: UInt32, element: UInt32; public let presetDictionary: [AnyHashable: Any]
  public init(scope: UInt32, element: UInt32, dictionary presetDictionary: [AnyHashable: Any]) { self.scope = scope; self.element = element; self.presetDictionary = presetDictionary }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { let kept = presetDictionary as NSDictionary; var e = AUPresetEvent(scope: scope, element: element, preset: .passUnretained(kept)); return withExtendedLifetime(kept) { MusicTrackNewAUPresetEvent(track, time, &e) } }
}
open class AVExtendedTempoEvent: AVMusicEvent, @unchecked Sendable {
  open var tempo: Double
  public init(tempo: Double) { self.tempo = tempo }
  override func add(to track: MusicTrack, at time: Double) -> OSStatus { MusicTrackNewExtendedTempoEvent(track, time, tempo) }
}
private func event(_ type: MusicEventType, _ data: UnsafeRawPointer) -> AVMusicEvent {
  func bytes(_ at: Int = 0) -> Data { Data(bytes: data + at + 4, count: Int(data.loadUnaligned(fromByteOffset: at, as: UInt32.self))) }
  switch type {
  case kMusicEventType_MIDINoteMessage: let m = data.load(as: MIDINoteMessage.self); return AVMIDINoteEvent(channel: UInt32(m.channel), key: UInt32(m.note), velocity: UInt32(m.velocity), duration: Double(m.duration))
  case kMusicEventType_MIDIChannelMessage:
    let m = data.load(as: MIDIChannelMessage.self), channel = UInt32(m.status & 15), one = UInt32(m.data1), two = UInt32(m.data2)
    return switch m.status >> 4 { case 10: AVMIDIPolyPressureEvent(channel: channel, key: one, pressure: two); case 11: AVMIDIControlChangeEvent(channel: channel, number: m.data1, value: two); case 12: AVMIDIProgramChangeEvent(channel: channel, programNumber: one); case 13: AVMIDIChannelPressureEvent(channel: channel, pressure: one); default: AVMIDIPitchBendEvent(channel: channel, value: two << 7 | one) }
  case kMusicEventType_MIDIRawData: return AVMIDISysexEvent(data: bytes())
  case kMusicEventType_User: return AVMusicUserEvent(data: bytes())
  case kMusicEventType_Meta: return AVMIDIMetaEvent(type: .init(rawValue: Int(data.load(as: UInt8.self))) ?? .proprietaryEvent, data: bytes(4))
  case kMusicEventType_ExtendedTempo: return AVExtendedTempoEvent(tempo: data.load(as: Double.self))
  case kMusicEventType_ExtendedNote: let e = data.load(as: ExtendedNoteOnEvent.self); return AVExtendedNoteOnEvent(midiNote: e.extendedParams.mPitch, velocity: e.extendedParams.mVelocity, instrumentID: e.instrumentID, groupID: e.groupID, duration: Double(e.duration))
  case kMusicEventType_Parameter: let e = data.load(as: ParameterEvent.self); return AVParameterEvent(parameterID: e.parameterID, scope: e.scope, element: e.element, value: e.value)
  case kMusicEventType_AUPreset: let e = data.load(as: AUPresetEvent.self); return AVAUPresetEvent(scope: e.scope, element: e.element, dictionary: e.preset.takeUnretainedValue() as? [AnyHashable: Any] ?? [:])
  default: return AVMusicEvent()
  }
}

// MARK: Tracks

open class AVMusicTrack: NSObject, @unchecked Sendable {
  let ref: MusicTrack
  private unowned let sequencer: AVAudioSequencer
  init(_ ref: MusicTrack, _ sequencer: AVAudioSequencer) { self.ref = ref; self.sequencer = sequencer; super.init(); connect() }

  open weak var destinationAudioUnit: AVAudioUnit? { didSet { connect() } }
  open var destinationMIDIEndpoint: MIDIEndpointRef = 0 { didSet { connect() } }
  /// Without a destination of its own, a track plays on the engine's first instrument.
  private func connect() {
    _ = MusicTrackSetDestMIDIEndpoint(ref, destinationMIDIEndpoint)
    _simTrack(ref).sink = destinationMIDIEndpoint != 0 ? nil : { [weak self] status, one, two in
      guard let self, let unit = (destinationAudioUnit ?? sequencer.instrument) as? AVAudioUnitMIDIInstrument else { return }
      let channel = status & 15
      switch status >> 4 {
      case 8: unit.stopNote(one, onChannel: channel)
      case 9: unit.startNote(one, withVelocity: two, onChannel: channel)
      case 10: unit.sendPressure(forKey: one, withValue: two, onChannel: channel)
      case 11: unit.sendController(one, withValue: two, onChannel: channel)
      case 12: unit.sendProgramChange(one, onChannel: channel)
      case 13: unit.sendPressure(one, onChannel: channel)
      default: unit.sendPitchBend(UInt16(two) << 7 | UInt16(one), onChannel: channel)
      }
    }
  }
  private func get<T>(_ property: UInt32, _ start: T) -> T { var value = start, size = UInt32(MemoryLayout<T>.size); _ = withUnsafeMutablePointer(to: &value) { MusicTrackGetProperty(ref, property, $0, &size) }; return value }
  private func set<T>(_ property: UInt32, _ value: T) { var value = value; _ = withUnsafeMutablePointer(to: &value) { MusicTrackSetProperty(ref, property, $0, UInt32(MemoryLayout<T>.size)) } }
  open var isMuted: Bool { get { get(kSequenceTrackProperty_MuteStatus, false) } set { set(kSequenceTrackProperty_MuteStatus, newValue) } }
  open var isSoloed: Bool { get { get(kSequenceTrackProperty_SoloStatus, false) } set { set(kSequenceTrackProperty_SoloStatus, newValue) } }
  open var offsetTime: AVMusicTimeStamp { get { get(kSequenceTrackProperty_OffsetTime, 0.0) } set { set(kSequenceTrackProperty_OffsetTime, newValue) } }
  open var usesAutomatedParameters: Bool { get { get(kSequenceTrackProperty_AutomatedParameters, UInt32(0)) != 0 } set { set(kSequenceTrackProperty_AutomatedParameters, UInt32(newValue ? 1 : 0)) } }
  open var lengthInBeats: AVMusicTimeStamp { get { get(kSequenceTrackProperty_TrackLength, 0.0) } set { set(kSequenceTrackProperty_TrackLength, newValue) } }
  open var lengthInSeconds: TimeInterval { get { sequencer.seconds(forBeats: lengthInBeats) } set { lengthInBeats = sequencer.beats(forSeconds: newValue) } }
  open var timeResolution: Int { Int(sequencer.tempoTrack.get(kSequenceTrackProperty_TimeResolution, Int16(480))) }
  // AudioToolbox repeats the end of a track, so the part to repeat also says where the track ends.
  private var beforeLoop: Double?
  open var isLoopingEnabled = false { didSet { if isLoopingEnabled != oldValue { loop() } } }
  open var loopRange: AVBeatRange { get { chosen ?? AVBeatRange(start: 0, length: beforeLoop ?? lengthInBeats) } set { chosen = newValue; loop() } }
  private var chosen: AVBeatRange?
  open var numberOfLoops = AVMusicTrackLoopCount.forever.rawValue { didSet { loop() } }
  private func loop() {
    if isLoopingEnabled {
      let range = loopRange; if beforeLoop == nil { beforeLoop = lengthInBeats }
      lengthInBeats = min(range.end, max(beforeLoop!, range.start)); set(kSequenceTrackProperty_LoopInfo, MusicTrackLoopInfo(loopDuration: lengthInBeats - range.start, numberOfLoops: Int32(max(0, numberOfLoops))))
    } else if let before = beforeLoop { lengthInBeats = before; beforeLoop = nil; set(kSequenceTrackProperty_LoopInfo, MusicTrackLoopInfo(loopDuration: 0, numberOfLoops: 1)) }
  }

  open func addEvent(_ event: AVMusicEvent, at beat: AVMusicTimeStamp) { _ = event.add(to: ref, at: beat) }
  open func moveEvents(in range: AVBeatRange, by beatAmount: AVMusicTimeStamp) { _ = MusicTrackMoveEvents(ref, range.start, range.end, beatAmount) }
  open func clearEvents(in range: AVBeatRange) { _ = MusicTrackClear(ref, range.start, range.end) }
  open func cutEvents(in range: AVBeatRange) { _ = MusicTrackCut(ref, range.start, range.end) }
  open func copyEvents(in range: AVBeatRange, from sourceTrack: AVMusicTrack, insertAt insertStartBeat: AVMusicTimeStamp) { _ = MusicTrackCopyInsert(sourceTrack.ref, range.start, range.end, ref, insertStartBeat) }
  open func copyAndMergeEvents(in range: AVBeatRange, from sourceTrack: AVMusicTrack, mergeAt mergeStartBeat: AVMusicTimeStamp) { _ = MusicTrackMerge(sourceTrack.ref, range.start, range.end, ref, mergeStartBeat) }
  /// The block can move an event by changing its time.
  open func enumerateEvents(in range: AVBeatRange, using block: AVMusicEventEnumerationBlock) {
    var made: MusicEventIterator?; _ = NewMusicEventIterator(ref, &made); guard let iterator = made else { return }; defer { _ = DisposeMusicEventIterator(iterator) }
    _ = MusicEventIteratorSeek(iterator, range.start); var moves: [(Int, Double)] = [], index = 0, stop = ObjCBool(false)
    var time = 0.0, type: MusicEventType = 0, data: UnsafeRawPointer?, size: UInt32 = 0
    while !stop.boolValue, MusicEventIteratorGetEventInfo(iterator, &time, &type, &data, &size) == noErr, time < range.end, let data {
      let before = time; block(event(type, data), &time, &stop); if time != before { moves.append((index, time)) }
      index += 1; _ = MusicEventIteratorNextEvent(iterator)
    }
    // Afterwards, so that no event comes twice.
    let all = Array(_simEvents(ref, from: range.start)); for (place, to) in moves where all.indices.contains(place) { _simMove(ref, all[place], to) }
  }
}

// MARK: The sequencer

open class AVAudioSequencer: NSObject, @unchecked Sendable {
  public struct InfoDictionaryKey: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let album = Self(rawValue: "album"), approximateDurationInSeconds = Self(rawValue: "approximate duration in seconds"), artist = Self(rawValue: "artist"), channelLayout = Self(rawValue: "channel layout"), comments = Self(rawValue: "comments"), composer = Self(rawValue: "composer"), copyright = Self(rawValue: "copyright")
    public static let encodingApplication = Self(rawValue: "encoding application"), genre = Self(rawValue: "genre"), ISRC = Self(rawValue: "ISRC"), keySignature = Self(rawValue: "key signature"), lyricist = Self(rawValue: "lyricist"), nominalBitRate = Self(rawValue: "nominal bit rate"), recordedDate = Self(rawValue: "recorded date")
    public static let sourceBitDepth = Self(rawValue: "source bit depth"), sourceEncoder = Self(rawValue: "source encoder"), subTitle = Self(rawValue: "subtitle"), tempo = Self(rawValue: "tempo"), timeSignature = Self(rawValue: "time signature"), title = Self(rawValue: "title"), trackNumber = Self(rawValue: "track number"), year = Self(rawValue: "year")
  }
  private weak var engine: AVAudioEngine?
  private var sequence: MusicSequence, player: MusicPlayer
  private var known: [AVMusicTrack] = [], callback: AVAudioSequencerUserCallback?
  open private(set) lazy var tempoTrack: AVMusicTrack = { var t: MusicTrack?; _ = MusicSequenceGetTempoTrack(sequence, &t); return AVMusicTrack(t!, self) }()
  var instrument: AVAudioUnit? { engine?.attachedNodes.lazy.compactMap { $0 as? AVAudioUnitMIDIInstrument }.first }

  public override init() { (sequence, player) = Self.make(); super.init(); _ = MusicPlayerSetSequence(player, sequence) }
  public init(audioEngine engine: AVAudioEngine) { (sequence, player) = Self.make(); self.engine = engine; super.init(); _ = MusicPlayerSetSequence(player, sequence) }
  private static func make() -> (MusicSequence, MusicPlayer) { var s: MusicSequence?, p: MusicPlayer?; _ = NewMusicSequence(&s); _ = NewMusicPlayer(&p); return (s!, p!) }
  deinit { _ = DisposeMusicPlayer(player); _ = DisposeMusicSequence(sequence) }

  open var tracks: [AVMusicTrack] {
    var count: UInt32 = 0; _ = MusicSequenceGetTrackCount(sequence, &count)
    let refs = (0..<count).compactMap { var t: MusicTrack?; _ = MusicSequenceGetIndTrack(sequence, $0, &t); return t }
    known = refs.map { ref in known.first { $0.ref == ref } ?? AVMusicTrack(ref, self) }; return known
  }
  open func load(from fileURL: URL, options: AVMusicSequenceLoadOptions = []) throws { try load(from: Data(contentsOf: fileURL), options: options) }
  open func load(from data: Data, options: AVMusicSequenceLoadOptions = []) throws {
    stop(); var new: MusicSequence?; _ = NewMusicSequence(&new)
    do { try check(MusicSequenceFileLoadData(new!, data as NSData, .midiType, MusicSequenceLoadFlags(rawValue: UInt32(options.rawValue)))) } catch { _ = DisposeMusicSequence(new!); throw error }
    _ = MusicPlayerSetSequence(player, new); _ = DisposeMusicSequence(sequence); sequence = new!; known = []; currentPositionInBeats = 0
    var t: MusicTrack?; _ = MusicSequenceGetTempoTrack(sequence, &t); tempoTrack = AVMusicTrack(t!, self); listen(); _ = tracks
  }
  open func write(to fileURL: URL, smpteResolution resolution: Int, replaceExisting replace: Bool) throws { try check(MusicSequenceFileCreate(sequence, fileURL as NSURL, .midiType, replace ? .eraseFile : [], Int16(clamping: resolution))) }
  open func data(withSMPTEResolution SMPTEResolution: Int, error outError: NSErrorPointer) -> Data {
    var data: Unmanaged<CFData>?, status = MusicSequenceFileCreateData(sequence, .midiType, [], Int16(clamping: SMPTEResolution), &data); if data == nil, status == noErr { status = -1 }
    if status != noErr { outError?.pointee = NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }; return data?.takeRetainedValue() as Data? ?? Data()
  }
  open func createAndAppendTrack() -> AVMusicTrack { var t: MusicTrack?; _ = MusicSequenceNewTrack(sequence, &t); return tracks.last! }
  open func removeTrack(_ track: AVMusicTrack) -> Bool { let done = MusicSequenceDisposeTrack(sequence, track.ref) == noErr; _ = tracks; return done }
  open func reverseEvents() { _ = MusicSequenceReverse(sequence) }
  open func setUserCallback(_ userCallback: AVAudioSequencerUserCallback?) { callback = userCallback; listen() }
  private func listen() {
    guard callback != nil else { _ = MusicSequenceSetUserCallback(sequence, nil, nil); return }
    _ = MusicSequenceSetUserCallback(sequence, { [weak self] _, _, ref, time, data, _, _ in
      guard let self, let track = known.first(where: { $0.ref == ref }) else { return }; callback?(track, Data(bytes: UnsafeRawPointer(data) + 4, count: Int(data.pointee.length)), time)
    }, nil)
  }
  open var userInfo: [String: Any] { MusicSequenceGetInfoDictionary(sequence) as? [String: Any] ?? [:] }

  open func seconds(forBeats beats: AVMusicTimeStamp) -> TimeInterval { var s = 0.0; _ = MusicSequenceGetSecondsForBeats(sequence, beats, &s); return s }
  open func beats(forSeconds seconds: TimeInterval) -> AVMusicTimeStamp { var b = 0.0; _ = MusicSequenceGetBeatsForSeconds(sequence, seconds, &b); return b }
  open func hostTime(forBeats inBeats: AVMusicTimeStamp, error outError: NSErrorPointer) -> UInt64 { var h: UInt64 = 0; let status = MusicPlayerGetHostTimeForBeats(player, inBeats, &h); if status != noErr { outError?.pointee = NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }; return h }
  open func beats(forHostTime inHostTime: UInt64, error outError: NSErrorPointer) -> AVMusicTimeStamp { var b = 0.0; let status = MusicPlayerGetBeatsForHostTime(player, inHostTime, &b); if status != noErr { outError?.pointee = NSError(domain: NSOSStatusErrorDomain, code: Int(status)) }; return b }
  open var currentPositionInBeats: TimeInterval { get { var b = 0.0; _ = MusicPlayerGetTime(player, &b); return b } set { _ = MusicPlayerSetTime(player, newValue) } }
  open var currentPositionInSeconds: TimeInterval { get { seconds(forBeats: currentPositionInBeats) } set { currentPositionInBeats = beats(forSeconds: newValue) } }
  open var isPlaying: Bool { var on = DarwinBoolean(false); _ = MusicPlayerIsPlaying(player, &on); return on.boolValue }
  open var rate: Float { get { var r = 1.0; _ = MusicPlayerGetPlayRateScalar(player, &r); return Float(r) } set { _ = MusicPlayerSetPlayRateScalar(player, Double(newValue)) } }
  open func prepareToPlay() { _ = MusicPlayerPreroll(player) }
  open func start() throws { try check(MusicPlayerStart(player)) }
  open func stop() { _ = MusicPlayerStop(player) }
}

// MARK: Playing a file

/// Plays a MIDI file with the instruments of a sound bank, or with a sound of our own if none is given.
open class AVMIDIPlayer: NSObject, @unchecked Sendable {
  public typealias AVMIDIPlayerCompletionHandler = () -> Void
  private let engine = AVAudioEngine(), sampler = AVAudioUnitMIDIInstrument(), sequencer: AVAudioSequencer
  private var run = 0
  public convenience init(contentsOf inURL: URL, soundBankURL bankURL: URL?) throws { try self.init(data: Data(contentsOf: inURL), soundBankURL: bankURL) }
  public init(data: Data, soundBankURL bankURL: URL?) throws { engine.attach(sampler); engine.connect(sampler, to: engine.mainMixerNode, format: nil); sequencer = AVAudioSequencer(audioEngine: engine); super.init(); try sequencer.load(from: data)
    if let bankURL { let status = sampler.synth.use(bank: bankURL); guard status == noErr else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(status)) } }
  }
  open func prepareToPlay() { engine.prepare(); sequencer.prepareToPlay() }
  open func play(_ completionHandler: AVMIDIPlayerCompletionHandler? = nil) {
    guard !isPlaying else { return }; if currentPosition >= duration { currentPosition = 0 }
    try? engine.start(); try? sequencer.start(); run += 1; let mine = run; nonisolated(unsafe) let done = completionHandler
    func wait() {
      DispatchQueue.main.asyncAfter(deadline: .now() + max(0.01, (duration - currentPosition) / Double(max(rate, 0.01)))) { [weak self] in
        guard let self, run == mine, isPlaying else { return }; if currentPosition < duration { return wait() }; stop(); done?()
      }
    }
    wait()
  }
  open func stop() { run += 1; sequencer.stop(); engine.stop() }
  open var isPlaying: Bool { sequencer.isPlaying }
  open var rate: Float { get { sequencer.rate } set { sequencer.rate = newValue } }
  open var currentPosition: TimeInterval { get { sequencer.currentPositionInSeconds } set { sequencer.currentPositionInSeconds = newValue } }
  open var duration: TimeInterval { sequencer.tracks.map(\.lengthInSeconds).max() ?? 0 }
}
