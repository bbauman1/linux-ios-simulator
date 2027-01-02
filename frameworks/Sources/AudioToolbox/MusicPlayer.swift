import CoreFoundation
import CoreMIDI
import Dispatch
import Foundation

public typealias MusicPlayer = OpaquePointer

/// Sends a sequence's events when their time has come. Like Apple's player it goes on in silence after the last one, until it is stopped.
private final class Player: @unchecked Sendable {
  let lock = NSRecursiveLock()
  var sequence: Sequence?, rate = 1.0, beat = 0.0, sent = 0.0, started: UInt64?
  /// Notes that sound, and when they end
  private var sounding: [(end: Double, track: _SimTrack, channel: UInt8, key: UInt8, release: UInt8)] = [], run = 0
  private static let port: MIDIPortRef = { var client = MIDIClientRef(), port = MIDIPortRef(); _ = MIDIClientCreateWithBlock("Music Player" as NSString, &client, nil); _ = MIDIOutputPortCreate(client, "Music Player" as NSString, &port); return port }()
  var ref: MusicPlayer { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  static func of(_ ref: MusicPlayer) -> Player { Unmanaged<Player>.fromOpaque(UnsafeRawPointer(ref)).takeUnretainedValue() }

  func seconds(_ beats: Double) -> Double { sequence.map { s in s.lock.withLock { s.seconds(beats) } } ?? beats / 2 }
  func beats(_ seconds: Double) -> Double { sequence.map { s in s.lock.withLock { s.beats(seconds) } } ?? seconds * 2 }
  func beats(at host: UInt64) -> Double { guard let started else { return beat }; return beats(seconds(beat) + Double(Int64(bitPattern: host &- started)) / 1e9 * rate) }
  func host(at beats: Double) -> UInt64? { started.map { $0 &+ UInt64(bitPattern: Int64((seconds(beats) - seconds(beat)) / rate * 1e9)) } }
  static var now: UInt64 { DispatchTime.now().uptimeNanoseconds }

  func start() {
    guard started == nil else { return }
    sequence?.players += 1; started = Self.now; sent = beat; run += 1; let mine = run
    let thread = Thread { [weak self] in while let self, self.step(mine) { usleep(4000) } }; thread.qualityOfService = .userInteractive; thread.start()
  }
  func stop() { guard started != nil else { return }; sequence?.players -= 1; beat = beats(at: Self.now); started = nil; run += 1; silence() }
  func jump(to new: Double) { silence(); beat = new; sent = new; if started != nil { started = Self.now } }
  private func silence() { for note in sounding { send(note.track, 0x80 | note.channel, note.key, note.release) }; sounding = [] }
  private func step(_ mine: Int) -> Bool {
    lock.lock(); defer { lock.unlock() }; guard run == mine, let sequence else { return false }
    let now = beats(at: Self.now), from = sent; guard now > from else { return true }; sent = now
    sequence.lock.lock(); defer { sequence.lock.unlock() }
    let solo = sequence.tracks.contains(where: \.isSolo)
    var due: [(time: Double, end: Bool, act: () -> Void)] = []
    for track in sequence.tracks where !track.isMuted && (!solo || track.isSolo) {
      for event in track.events { for time in track.times(event, from, now) { due.append((time, false, { [self] in play(event, track, time) })) } }
    }
    for note in sounding where note.end <= now { due.append((note.end, true, { [self] in send(note.track, 0x80 | note.channel, note.key, note.release) })) }
    sounding.removeAll { $0.end <= now }
    for one in due.enumerated().sorted(by: { ($0.element.time, $0.element.end ? 0 : 1, $0.offset) < ($1.element.time, $1.element.end ? 0 : 1, $1.offset) }) { one.element.act() }
    return true
  }
  private func play(_ event: MusicEvent, _ track: _SimTrack, _ time: Double) {
    func note(_ channel: UInt8, _ key: UInt8, _ velocity: UInt8, _ release: UInt8) { send(track, 0x90 | channel & 15, key, velocity); sounding.append((time + event.length, track, channel & 15, key, release)) }
    switch event.type {
    case kMusicEventType_MIDINoteMessage: let m = event.load(MIDINoteMessage.self); note(m.channel, m.note, m.velocity, m.releaseVelocity)
    case kMusicEventType_ExtendedNote: let m = event.load(ExtendedNoteOnEvent.self); note(UInt8(m.groupID & 15), UInt8(max(0, min(127, m.extendedParams.mPitch))), UInt8(max(0, min(127, m.extendedParams.mVelocity))), 0)
    case kMusicEventType_MIDIChannelMessage: let m = event.load(MIDIChannelMessage.self); send(track, m.status, m.data1, m.data2)
    case kMusicEventType_MIDIRawData: deliver(track, event.tail)
    case kMusicEventType_User: let s = track.sequence; s.callback?(s.callbackInfo, s.ref, track.ref, time, event.bytes.assumingMemoryBound(to: MusicEventUserData.self), time, sent)
    default: break
    }
  }
  private func send(_ track: _SimTrack, _ status: UInt8, _ one: UInt8, _ two: UInt8) { if let sink = track.sink { sink(status, one, two) } else if track.endpoint == 0, let unit = track.sequence.instrument(track.node) { MusicDeviceMIDIEvent(unit, UInt32(status), UInt32(one), UInt32(two), 0) } else { deliver(track, [12, 13].contains(status >> 4) ? [status, one] : [status, one, two]) } }
  private func deliver(_ track: _SimTrack, _ bytes: [UInt8]) {
    let target = track.endpoint != 0 ? track.endpoint : track.sequence.endpoint; guard target != 0, !bytes.isEmpty else { return }
    let size = bytes.count + 64, memory = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 8), list = memory.bindMemory(to: MIDIPacketList.self, capacity: 1); defer { memory.deallocate() }
    _ = MIDIPacketListAdd(list, size, MIDIPacketListInit(list), 0, bytes.count, bytes); _ = MIDISend(Self.port, target, list)
  }
}
private func with(_ ref: MusicPlayer, _ body: (Player) -> OSStatus) -> OSStatus { let p = Player.of(ref); return p.lock.withLock { body(p) } }

public func NewMusicPlayer(_ out: UnsafeMutablePointer<MusicPlayer?>) -> OSStatus { out.pointee = OpaquePointer(Unmanaged.passRetained(Player()).toOpaque()); return noErr }
public func DisposeMusicPlayer(_ player: MusicPlayer) -> OSStatus { _ = with(player) { $0.stop(); return noErr }; Unmanaged<Player>.fromOpaque(UnsafeRawPointer(player)).release(); return noErr }
public func MusicPlayerSetSequence(_ player: MusicPlayer, _ sequence: MusicSequence?) -> OSStatus { with(player) { guard $0.started == nil else { return kAudioToolboxErr_InvalidPlayerState }; $0.sequence = sequence.map(Sequence.of); return noErr } }
public func MusicPlayerGetSequence(_ player: MusicPlayer, _ out: UnsafeMutablePointer<MusicSequence?>) -> OSStatus { with(player) { guard let s = $0.sequence else { return kAudioToolboxErr_NoSequence }; out.pointee = s.ref; return noErr } }
public func MusicPlayerSetTime(_ player: MusicPlayer, _ time: MusicTimeStamp) -> OSStatus { with(player) { $0.jump(to: time); return noErr } }
public func MusicPlayerGetTime(_ player: MusicPlayer, _ out: UnsafeMutablePointer<MusicTimeStamp>) -> OSStatus { with(player) { out.pointee = $0.beats(at: Player.now); return noErr } }
public func MusicPlayerGetHostTimeForBeats(_ player: MusicPlayer, _ beats: MusicTimeStamp, _ out: UnsafeMutablePointer<UInt64>) -> OSStatus { with(player) { guard $0.sequence != nil else { return kAudioToolboxErr_NoSequence }; guard let host = $0.host(at: beats) else { return kAudioToolboxErr_InvalidPlayerState }; out.pointee = host; return noErr } }
public func MusicPlayerGetBeatsForHostTime(_ player: MusicPlayer, _ host: UInt64, _ out: UnsafeMutablePointer<MusicTimeStamp>) -> OSStatus { with(player) { guard $0.sequence != nil else { return kAudioToolboxErr_NoSequence }; guard $0.started != nil else { return kAudioToolboxErr_InvalidPlayerState }; out.pointee = $0.beats(at: host); return noErr } }
public func MusicPlayerPreroll(_ player: MusicPlayer) -> OSStatus { with(player) { $0.sequence == nil ? kAudioToolboxErr_NoSequence : noErr } }
public func MusicPlayerStart(_ player: MusicPlayer) -> OSStatus { with(player) { guard $0.sequence != nil else { return kAudioToolboxErr_NoSequence }; $0.start(); return noErr } }
public func MusicPlayerStop(_ player: MusicPlayer) -> OSStatus { with(player) { $0.stop(); return noErr } }
public func MusicPlayerIsPlaying(_ player: MusicPlayer, _ out: UnsafeMutablePointer<DarwinBoolean>) -> OSStatus { with(player) { out.pointee = DarwinBoolean($0.started != nil); return noErr } }
public func MusicPlayerSetPlayRateScalar(_ player: MusicPlayer, _ rate: Float64) -> OSStatus { with(player) { guard rate > 0 else { return kAudio_ParamError }; if $0.started != nil { let now = Player.now; $0.beat = $0.beats(at: now); $0.started = now }; $0.rate = rate; return noErr } }
public func MusicPlayerGetPlayRateScalar(_ player: MusicPlayer, _ out: UnsafeMutablePointer<Float64>) -> OSStatus { with(player) { out.pointee = $0.rate; return noErr } }
