import AVFoundation
import Foundation

private final class Player: AVAudioUnitSampler, @unchecked Sendable {
  var heard: [String] = []; let guarded = NSLock()
  override func startNote(_ note: UInt8, withVelocity velocity: UInt8, onChannel channel: UInt8) { guarded.withLock { heard.append("on \(note)/\(velocity) \(channel)") } }
  override func stopNote(_ note: UInt8, onChannel channel: UInt8) { guarded.withLock { heard.append("off \(note)") } }
  override func sendController(_ controller: UInt8, withValue value: UInt8, onChannel channel: UInt8) { guarded.withLock { heard.append("cc \(controller) \(value)") } }
  var count: Int { guarded.withLock { heard.count } }
}

@main struct SequencerTests {
  static func main() throws {
    let engine = AVAudioEngine(), unit = Player(); engine.attach(unit); engine.connect(unit, to: engine.mainMixerNode, format: nil)
    let s = AVAudioSequencer(audioEngine: engine); same(s.tracks.count, 0, "empty"); s.tempoTrack.addEvent(AVExtendedTempoEvent(tempo: 240), at: 0)
    let track = s.createAndAppendTrack(); track.addEvent(AVMIDIControlChangeEvent(channel: 1, messageType: .volume, value: 90), at: 0); track.addEvent(AVMIDINoteEvent(channel: 1, key: 60, velocity: 80, duration: 0.5), at: 0.1); track.addEvent(AVMIDINoteEvent(channel: 1, key: 67, velocity: 70, duration: 0.5), at: 1)
    track.addEvent(AVMIDIMetaEvent(type: .trackName, data: Data("Bass".utf8)), at: 0); track.addEvent(AVMusicUserEvent(data: Data([1, 2, 3])), at: 1.2)
    same(track.lengthInBeats, 1.5, "beats"); same(track.lengthInSeconds, 0.375, "seconds"); same(s.beats(forSeconds: 1), 4, "beats in a second"); check(s.tracks.first === track, "the same object")
    var seen: [String] = []; track.enumerateEvents(in: AVMakeBeatRange(0, AVMusicTimeStampEndOfTrack)) { event, time, _ in
      switch event { case let n as AVMIDINoteEvent: seen.append("note \(n.key)"); if n.key == 60 { time.pointee = 0 }; case let c as AVMIDIControlChangeEvent: seen.append("cc \(c.messageType)"); case let m as AVMIDIMetaEvent: seen.append("meta \(m.type)"); case let u as AVMusicUserEvent: seen.append("user \(u.sizeInBytes)"); default: seen.append("?") }
    }
    same(seen, ["cc volume", "meta trackName", "note 60", "note 67", "user 3"], "events"); var times: [Double] = []; track.enumerateEvents(in: AVMakeBeatRange(0, 2)) { event, time, stop in times.append(time.pointee); stop.pointee = ObjCBool(times.count == 4) }; same(times, [0, 0, 0, 1], "one moved, then stopped")

    nonisolated(unsafe) var said: [Int] = []; s.setUserCallback { _, data, _ in unit.guarded.withLock { said.append(data.count) } }
    s.prepareToPlay(); try s.start(); check(s.isPlaying, "playing"); let end = Date() + 5; while unit.count < 5, Date() < end { usleep(5000) }
    s.stop(); check(!s.isPlaying, "stopped"); same(unit.heard, ["cc 7 90", "on 60/80 1", "off 60", "on 67/70 1", "off 67"], "played"); same(said, [3], "told of the user event")
    unit.heard = []; track.loopRange = AVMakeBeatRange(0, 1); track.isLoopingEnabled = true; s.currentPositionInBeats = 0; try s.start(); let later = Date() + 5; while unit.count < 9, Date() < later { usleep(5000) }; s.stop()
    same(unit.heard.filter { $0 == "on 60/80 1" }.count, 3, "loops"); check(!unit.heard.contains("on 67/70 1"), "only the range"); track.isLoopingEnabled = false; same(track.lengthInBeats, 1.5, "its own length again")

    let url = URL(fileURLWithPath: NSTemporaryDirectory() + "/sequencer-\(getpid()).mid"); try s.write(to: url, smpteResolution: 0, replaceExisting: true)
    let copy = AVAudioSequencer(); try copy.load(from: url); check(copy.tracks.contains { abs($0.lengthInBeats - 1.5) < 0.01 }, "a copy: \(copy.tracks.map(\.lengthInBeats))"); same(copy.seconds(forBeats: 4), 1, "its tempo"); check((try? copy.load(from: Data([1, 2]))) == nil, "nonsense"); check(!copy.tracks.isEmpty, "the old one stays")
    let player = try AVMIDIPlayer(contentsOf: url, soundBankURL: nil); check(abs(player.duration - 0.375) < 0.01, "duration \(player.duration)"); nonisolated(unsafe) var done = false; player.play { done = true }; check(player.isPlaying, "MIDI player"); let last = Date() + 5; while !done, Date() < last { RunLoop.main.run(until: Date() + 0.02) }; check(done && !player.isPlaying, "came to its end")
    try? FileManager.default.removeItem(at: url); finish("Sequencer")
  }
}
