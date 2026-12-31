import AVFoundation
import MediaToolbox
import UIKit

func near(_ a: Double, _ b: Double, _ room: Double, _ what: String) { check(abs(a - b) <= room, "\(what): \(a), not \(b)") }
// An app's own code on the sound of a player (audio taps), and the player's timebase
final class Notes: @unchecked Sendable { var log: [String] = [], frames = 0, peaks: [Float] = [0, 0] }
@main struct AudioTapTests {
  @MainActor static func main() {
    // Without a screen the clock of animations and display links stands still until somebody moves it.
    typealias Advance = @convention(c) (Double) -> Void
    let advance = dlsym(UnsafeMutableRawPointer(bitPattern: 0), "SIMHostAdvance").map { unsafeBitCast($0, to: Advance.self) }
    let file = FileManager.default.temporaryDirectory.appendingPathComponent("tap-\(getpid()).wav"); defer { try? FileManager.default.removeItem(at: file) }
    let make = Process(); make.executableURL = URL(fileURLWithPath: "/usr/bin/env"); make.arguments = ["ffmpeg", "-v", "error", "-y", "-f", "lavfi", "-i", "sine=frequency=800:duration=6:sample_rate=48000,volume=4", "-ac", "2", file.path]
    try! make.run(); make.waitUntilExit()
    let began = Date(); var ticks = 0.0
    func wait(_ s: Double, until done: () -> Bool = { false }) { let end = Date().addingTimeInterval(s); while Date() < end, !done() { while ticks / 60 < Date().timeIntervalSince(began) { advance?(1.0 / 60); ticks += 1 }; RunLoop.main.run(until: Date().addingTimeInterval(0.01)) } }
    let notes = Notes()
    func tap() -> MTAudioProcessingTap? {
      var calls = MTAudioProcessingTapCallbacks(version: kMTAudioProcessingTapCallbacksVersion_0, clientInfo: Unmanaged.passRetained(notes).toOpaque(),
        init: { _, info, storage in storage.pointee = info },
        finalize: { let it = Unmanaged<Notes>.fromOpaque(MTAudioProcessingTapGetStorage($0)); it.takeUnretainedValue().log.append("finalize"); it.release() },
        prepare: { tap, _, format in Unmanaged<Notes>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue().log.append("prepare \(Int(format.pointee.mSampleRate)) \(format.pointee.mChannelsPerFrame)") },
        unprepare: { Unmanaged<Notes>.fromOpaque(MTAudioProcessingTapGetStorage($0)).takeUnretainedValue().log.append("unprepare") },
        process: { tap, count, _, list, countOut, flagsOut in
          guard MTAudioProcessingTapGetSourceAudio(tap, count, list, flagsOut, nil, countOut) == 0 else { return }
          let notes = Unmanaged<Notes>.fromOpaque(MTAudioProcessingTapGetStorage(tap)).takeUnretainedValue(); notes.frames += countOut.pointee
          for (i, buffer) in UnsafeMutableAudioBufferListPointer(list).enumerated() { let x = buffer.mData!.assumingMemoryBound(to: Float.self); for k in 0..<countOut.pointee { notes.peaks[i] = max(notes.peaks[i], abs(x[k])); x[k] *= i == 0 ? 0.5 : 0 } }
        })
      var out: MTAudioProcessingTap?; same(MTAudioProcessingTapCreate(nil, &calls, kMTAudioProcessingTapCreationFlag_PreEffects, &out), 0, "made"); return out
    }
    // The samples as the mixer gets them
    do {
      let it = tap()!; it._prepare(rate: 48000, longest: 4096); var samples: [Float] = [1, 1, -0.5, 0.25]; it._process(&samples, 2); it._unprepare()
      same(samples, [0.5, 0, -0.25, 0], "changed left and right"); same(MTAudioProcessingTapGetSourceAudio(it, 1, AudioBufferList.allocate(maximumBuffers: 1).unsafeMutablePointer, nil, nil, nil) != 0, true, "only inside the callback")
    }
    same(notes.log, ["prepare 48000 2", "unprepare", "finalize"], "in order"); notes.log = []; notes.frames = 0; notes.peaks = [0, 0]

    let item = AVPlayerItem(url: file), player = AVPlayer(playerItem: item)
    check(item.timebase == nil, "no timebase before it is ready"); wait(5) { item.status == .readyToPlay }
    let part = AVMutableAudioMixInputParameters(track: item.asset.tracks(withMediaType: .audio).first), mix = AVMutableAudioMix(); part.audioTapProcessor = tap(); mix.inputParameters = [part]
    check((mix.copy() as! AVAudioMix).inputParameters.first?.audioTapProcessor != nil, "copied"); item.audioMix = mix
    player.play(); wait(4) { notes.frames > 12000 }
    check(notes.frames > 12000, "a player calls it: \(notes.frames)"); check(notes.peaks[0] > 0.3 && notes.peaks[1] > 0.3, "with sound in both channels: \(notes.peaks)")
    let base = item.timebase; near(base?.time.seconds ?? -1, item.currentTime().seconds, 0.05, "timebase"); same(base?.rate, 1, "its rate")
    player.pause(); wait(0.2); let still = base?.time.seconds ?? -1; wait(0.2); same(base?.rate, 0, "paused"); near(base?.time.seconds ?? -2, still, 0.001, "stands still")
    player.play(); wait(0.3); item.audioMix = nil; wait(0.3); let frames = notes.frames; wait(0.3); same(notes.frames, frames, "taken away"); player.pause()
    same(notes.log, ["prepare 48000 2", "unprepare"], "told before and after")
    finish("Audio taps")
  }
}
