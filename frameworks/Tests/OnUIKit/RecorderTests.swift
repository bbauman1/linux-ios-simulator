import AVFoundation

// Not in MicrophoneTests, because the main run loop is gone once an async main() has waited.
@main struct RecorderTests {
  /// Replacing a recorder that still records waits for its file, but must not run the app's timers inside the assignment.
  @MainActor static func main() throws {
    final class Owner { var recorder: AVAudioRecorder?, fired = 0 }
    let folder = URL(fileURLWithPath: NSTemporaryDirectory()), left = folder.appendingPathComponent("h.m4a"), owner = Owner(); setenv("SIM_MICROPHONE", "allow", 1)
    owner.recorder = try AVAudioRecorder(url: left, settings: [:]); owner.recorder?.record(); usleep(300_000)
    let next = try AVAudioRecorder(url: folder.appendingPathComponent("i.m4a"), settings: [:]), timer = Timer.scheduledTimer(withTimeInterval: 0.001, repeats: true) { _ in MainActor.assumeIsolated { owner.fired += 1 } }
    owner.recorder = next; same(owner.fired, 0, "no timer ran meanwhile"); RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.05)); check(owner.fired > 0, "it runs afterwards"); timer.invalidate()
    check(try AVAudioFile(forReading: left).length > 4000, "the first file is whole"); finish("Recorder")
  }
}
