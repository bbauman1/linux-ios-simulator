import AudioToolbox
import CoreMIDI
import Foundation

nonisolated(unsafe) private var heard: [(Double, [UInt8])] = []
private let lock = NSLock()

@main struct MusicSequenceTests {
  static func main() { files(); bars(); editing(); player(); parameters(); finish("Music sequences") }
  static func new() -> MusicSequence { var s: MusicSequence?; same(NewMusicSequence(&s), 0, "sequence"); return s! }
  static func track(_ s: MusicSequence) -> MusicTrack { var t: MusicTrack?; same(MusicSequenceNewTrack(s, &t), 0, "track"); return t! }
  static func notes(_ t: MusicTrack) -> [String] {
    var i: MusicEventIterator?; _ = NewMusicEventIterator(t, &i); defer { _ = DisposeMusicEventIterator(i!) }; var all: [String] = []
    var time = 0.0, type: MusicEventType = 0, data: UnsafeRawPointer?, size: UInt32 = 0, more = DarwinBoolean(false)
    while MusicEventIteratorHasCurrentEvent(i!, &more) == 0, more.boolValue {
      same(MusicEventIteratorGetEventInfo(i!, &time, &type, &data, &size), 0, "info")
      if type == kMusicEventType_MIDINoteMessage { let n = data!.load(as: MIDINoteMessage.self); all.append("\(time):\(n.note)/\(n.velocity)x\(n.duration)") } else { all.append("\(time):type\(type)") }
      _ = MusicEventIteratorNextEvent(i!)
    }
    return all
  }
  static func note(_ t: MusicTrack, _ time: Double, _ key: UInt8, _ long: Float = 1) { var n = MIDINoteMessage(channel: 2, note: key, velocity: 90, releaseVelocity: 0, duration: long); same(MusicTrackNewMIDINoteEvent(t, time, &n), 0, "note") }

  static func files() {
    // A file put together by hand: format 1, 96 ticks, 90 beats a minute, 3/4, one track with running status.
    let tempo: [UInt8] = [0, 0xFF, 0x51, 3, 0x0A, 0x2C, 0x2A, 0, 0xFF, 0x58, 4, 3, 2, 24, 8, 0, 0xFF, 0x2F, 0]
    let part: [UInt8] = [0, 0xFF, 3, 4] + Array("Lead".utf8) + [0, 0x90, 60, 100, 48, 64, 80, 48, 60, 0, 48, 64, 0, 0, 0xB0, 7, 99, 0, 0xFF, 0x2F, 0]
    func chunk(_ name: String, _ body: [UInt8]) -> [UInt8] { Array(name.utf8) + [0, 0, 0, UInt8(body.count)] + body }
    let file = Data(chunk("MThd", [0, 1, 0, 2, 0, 96]) + chunk("MTrk", tempo) + chunk("MTrk", part)), s = new()
    same(MusicSequenceFileLoadData(s, file as NSData, .midiType, []), 0, "load"); var seconds = 0.0; _ = MusicSequenceGetSecondsForBeats(s, 3, &seconds); check(abs(seconds - 2) < 0.0001, "90 a minute: \(seconds)")
    var beats = 0.0; _ = MusicSequenceGetBeatsForSeconds(s, 2, &beats); check(abs(beats - 3) < 0.0001, "back: \(beats)")
    var count: UInt32 = 0; _ = MusicSequenceGetTrackCount(s, &count); var lead: MusicTrack?; _ = MusicSequenceGetIndTrack(s, count - 1, &lead)
    let found = notes(lead!).filter { $0.contains("/") }; same(found, ["0.0:60/100x1.0", "0.5:64/80x1.0"], "notes with running status")
    var out: Unmanaged<CFData>?; same(MusicSequenceFileCreateData(s, .midiType, [], 480, &out), 0, "write"); let again = new()
    same(MusicSequenceFileLoadData(again, out!.takeRetainedValue(), .midiType, []), 0, "read back"); _ = MusicSequenceGetTrackCount(again, &count); _ = MusicSequenceGetIndTrack(again, count - 1, &lead)
    same(notes(lead!).filter { $0.contains("/") }, found, "round trip"); _ = MusicSequenceGetSecondsForBeats(again, 3, &seconds); check(abs(seconds - 2) < 0.0001, "tempo kept")
    check(MusicSequenceFileLoadData(new(), Data("no music".utf8) as NSData, .midiType, []) != 0, "nonsense refused"); check(MusicSequenceFileLoadData(new(), file.prefix(50) as NSData, .midiType, []) != 1, "a cut file doesn't crash")
  }
  static func bars() {
    let s = new(); var tempo: MusicTrack?; _ = MusicSequenceGetTempoTrack(s, &tempo)
    same(MusicTrackNewExtendedTempoEvent(tempo!, 0, 60), 0, "tempo"); _ = MusicTrackNewExtendedTempoEvent(tempo!, 4, 120); var t = 0.0; _ = MusicSequenceGetSecondsForBeats(s, 8, &t); same(t, 6, "two tempos")
    var bar = CABarBeatTime(); same(MusicSequenceBeatsToBarBeatTime(s, 9.5, 480, &bar), 0, "bars"); same([Int(bar.bar), Int(bar.beat), Int(bar.subbeat)], [3, 2, 240], "bar 3, beat 2"); var back = 0.0; _ = MusicSequenceBarBeatTimeToBeats(s, &bar, &back); same(back, 9.5, "and back")
  }
  static func editing() {
    let s = new(), a = track(s), b = track(s); for i in 0..<4 { note(a, Double(i), UInt8(60 + i)) }
    same(MusicTrackMoveEvents(a, 0, 1, 0.25), 0, "move"); same(notes(a).first, "0.25:60/90x1.0", "moved"); _ = MusicTrackCopyInsert(a, 1, 3, b, 0); same(notes(b), ["0.0:61/90x1.0", "1.0:62/90x1.0"], "copied")
    _ = MusicTrackMerge(a, 3, 4, b, 0.5); same(notes(b), ["0.0:61/90x1.0", "0.5:63/90x1.0", "1.0:62/90x1.0"], "merged"); _ = MusicTrackClear(a, 1, 2); same(notes(a).count, 3, "cleared"); _ = MusicTrackCut(a, 0, 2); same(notes(a), ["0.0:62/90x1.0", "1.0:63/90x1.0"], "cut closes the gap")
    var length = 0.0, size: UInt32 = 8; same(MusicTrackGetProperty(a, kSequenceTrackProperty_TrackLength, &length, &size), 0, "length"); same(length, 2, "two beats")
    let own = track(new()); var four = 4.0, none: UInt32 = 0; same(MusicTrackSetProperty(own, kSequenceTrackProperty_TrackLength, &four, 0), 0, "a size of 0 will do"); note(own, 3, 60, 0.5); _ = MusicTrackGetProperty(own, kSequenceTrackProperty_TrackLength, &length, &none); same(length, 4, "its own length")
    note(own, 3, 61, 4); size = 8; _ = MusicTrackGetProperty(own, kSequenceTrackProperty_TrackLength, &length, &size); same(length, 7, "grows")
    var two = 2.0; same(MusicTrackSetProperty(own, kSequenceTrackProperty_TrackLength, &two, 8), 0, "shorter"); var walk: MusicEventIterator?, more: DarwinBoolean = true
    _ = NewMusicEventIterator(own, &walk); _ = MusicEventIteratorHasCurrentEvent(walk!, &more); same(more.boolValue, false, "what lay behind the end is gone"); _ = DisposeMusicEventIterator(walk!)
    var count: UInt32 = 0; _ = MusicSequenceDisposeTrack(s, b); _ = MusicSequenceGetTrackCount(s, &count); same(count, 1, "one left"); same(DisposeMusicSequence(s), 0, "disposed")
  }
  static func player() {
    var client = MIDIClientRef(), destination = MIDIEndpointRef(); same(MIDIClientCreateWithBlock("t" as NSString, &client, nil), 0, "client")
    same(MIDIDestinationCreateWithBlock(client, "d" as NSString, &destination, { @Sendable list, _ in
      let now = ProcessInfo.processInfo.systemUptime; var packet = list.pointer(to: \.packet)!
      for _ in 0..<list.pointee.numPackets { let p = packet.pointee; lock.withLock { heard.append((now, withUnsafeBytes(of: p.data) { Array($0.prefix(Int(p.length))) })) }; packet = UnsafePointer(MIDIPacketNext(packet)) }
    }), 0, "destination")
    let s = new(), t = track(s); note(t, 0, 60, 0.25); note(t, 0.5, 64, 0.25); same(MusicTrackSetDestMIDIEndpoint(t, destination), 0, "to the endpoint")
    var p: MusicPlayer?; _ = NewMusicPlayer(&p); check(MusicPlayerStart(p!) != 0, "nothing to play"); _ = MusicPlayerSetSequence(p!, s); let began = ProcessInfo.processInfo.systemUptime; same(MusicPlayerStart(p!), 0, "start"); same(MusicTrackSetDestMIDIEndpoint(track(s), 7), kAudioToolboxErr_InvalidPlayerState, "not while it plays")
    while lock.withLock({ heard.count }) < 4, ProcessInfo.processInfo.systemUptime < began + 5 { usleep(5000) }
    var on = DarwinBoolean(false); _ = MusicPlayerIsPlaying(p!, &on); check(on.boolValue, "still playing"); _ = MusicPlayerStop(p!); _ = MusicPlayerIsPlaying(p!, &on); check(!on.boolValue, "stopped")
    let all = lock.withLock { heard }; same(all.map { [$0.1.first! & 0xF0, $0.1[1]] }, [[0x90, 60], [0x80, 60], [0x90, 64], [0x80, 64]], "on and off in turn"); if all.count == 4 { let gap = all[2].0 - all[0].0; check(gap > 0.2 && gap < 0.6, "a quarter of a second: \(gap)") }
    _ = DisposeMusicPlayer(p!)
    // The end of a track repeats: a beat, twice more
    lock.withLock { heard = [] }; let round = new(), u = track(round); note(u, 0, 50, 0.1); note(u, 0.5, 51, 0.1); var length = 1.0, loop = MusicTrackLoopInfo(loopDuration: 0.5, numberOfLoops: 3); same(MusicTrackSetDestMIDIEndpoint(u, destination), 0, "its endpoint")
    same(MusicTrackSetProperty(u, kSequenceTrackProperty_TrackLength, &length, 8), 0, "its length"); same(MusicTrackSetProperty(u, kSequenceTrackProperty_LoopInfo, &loop, UInt32(MemoryLayout<MusicTrackLoopInfo>.size)), 0, "its loop")
    var q: MusicPlayer?; _ = NewMusicPlayer(&q); _ = MusicPlayerSetSequence(q!, round); same(MusicPlayerStart(q!), 0, "starts"); usleep(1_300_000); _ = MusicPlayerStop(q!); same(lock.withLock { heard.filter { $0.1[0] & 0xF0 == 0x90 }.map { $0.1[1] } }, [50, 51, 51, 51], "its last half beat is heard three times"); _ = DisposeMusicPlayer(q!)
    // Eight tracks of 4000 notes cost next to nothing between their notes.
    let long = new(); for _ in 0..<8 { let one = track(long); for i in 0..<4000 { note(one, Double(i) + 2, 60, 0.5) } }
    _ = NewMusicPlayer(&q); _ = MusicPlayerSetSequence(q!, long); _ = MusicPlayerStart(q!); let before = clock(); usleep(500_000); let cost = Double(clock() - before) / Double(CLOCKS_PER_SEC); _ = MusicPlayerStop(q!); check(cost < 0.25, "half a second of long music took \(cost) s"); _ = DisposeMusicPlayer(q!)
  }
  static func parameters() {
    let cutoff = AUParameterTree.createParameter(withIdentifier: "cutoff", name: "Cutoff", address: 7, min: 10, max: 1000, unit: .hertz, unitName: nil, flags: [.flag_IsReadable, .flag_IsWritable], valueStrings: nil, dependentParameters: nil)
    let group = AUParameterTree.createGroup(withIdentifier: "filter", name: "Filter", children: [cutoff]), tree = AUParameterTree.createTree(withChildren: [group])
    same(cutoff.keyPath, "filter.cutoff", "path"); check(tree.parameter(withAddress: 7) === cutoff, "by address"); nonisolated(unsafe) var seen: [Float] = []
    tree.implementorValueObserver = { parameter, value in same(parameter.address, 7, "observer"); seen.append(value) }; cutoff.value = 440; same(cutoff.value, 440, "kept"); same(seen, [440], "told"); cutoff.value = 5000; same(cutoff.value, 1000, "within its range")
  }
}
