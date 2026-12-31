import AVFoundation
import AudioToolbox

final class Told: NSObject, AVAudioRecorderDelegate { var whole: [Bool] = []; func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) { whole.append(flag) } }
@main struct MicrophoneTests {
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  static func heard(_ url: URL) throws -> (Ear.Heard, Double) {
    let file = try AVAudioFile(forReading: url), all = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: UInt32(max(1, file.length)))!; try file.read(into: all)
    let one = Array(UnsafeBufferPointer(start: all.floatChannelData![0], count: Int(all.frameLength))); return (Ear.Heard(left: one, right: one), file.processingFormat.sampleRate)
  }
  static func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }

  @MainActor static func main() async throws {
    let ear = Ear(), spoken = Ear.file("spoken.wav", 1000, 3, rate: 48000), folder = URL(fileURLWithPath: NSTemporaryDirectory())
    setenv("SIM_MICROPHONE", spoken.path, 1)
    let session = AVAudioSession.sharedInstance(); same(session.recordPermission, .undetermined, "not asked yet"); same(session.currentRoute.inputs.count, 0, "nothing listens")
    nonisolated(unsafe) var seen: [String] = []; let watches = [session.observe(\.category, options: [.new, .old]) { _, c in seen.append("\(c.oldValue!.rawValue) \(c.newValue!.rawValue)") }, session.observe(\.outputVolume, options: [.initial, .new]) { _, c in seen.append("volume \(c.newValue!)") }, session.observe(\.currentRoute) { s, _ in seen.append("inputs \(s.currentRoute.inputs.count)") }]
    try session.setCategory(.playback); try session.setCategory(.playback, mode: .moviePlayback); try session.setCategory(.record); for w in watches { w.invalidate() }; try session.setCategory(.soloAmbient)
    same(seen, ["volume 0.5", "AVAudioSessionCategorySoloAmbient AVAudioSessionCategoryPlayback", "AVAudioSessionCategoryPlayback AVAudioSessionCategoryRecord", "inputs 1"], "what watchers of the session hear"); same(AVSpeechSynthesisVoice(language: "en-US")?.gender, .female, "the voice's gender")
    try session.setCategory(.playAndRecord); same(session.currentRoute.inputs.first?.portType, .builtInMic, "the microphone"); check(session.isInputAvailable && session.inputNumberOfChannels == 1, "there is one")
    same(await AVAudioApplication.requestRecordPermission(), true, "allowed"); same(session.recordPermission, .granted, "kept"); same(AVAudioApplication.shared.recordPermission, .granted, "for both")

    // Files in the formats that apps ask for
    for (name, settings, rate) in [("a.m4a", [AVFormatIDKey: Int(kAudioFormatMPEG4AAC), AVSampleRateKey: 44100, AVNumberOfChannelsKey: 2, AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue], 44100.0), ("b.wav", [AVFormatIDKey: kAudioFormatLinearPCM, AVSampleRateKey: 16000.0, AVNumberOfChannelsKey: 1, AVLinearPCMBitDepthKey: 16], 16000), ("c.caf", [:], 44100), ("d.caf", [AVFormatIDKey: kAudioFormatAppleLossless, AVSampleRateKey: 48000.0], 48000)] as [(String, [String: Any], Double)] {
      let url = folder.appendingPathComponent(name), recorder = try AVAudioRecorder(url: url, settings: settings), told = Told(); recorder.delegate = told; recorder.isMeteringEnabled = true
      check(recorder.prepareToRecord() && !recorder.isRecording, "ready"); check(FileManager.default.fileExists(atPath: url.path), "makes the file"); check(recorder.record() && recorder.isRecording, "records"); await wait(0.4)
      near(recorder.currentTime, 0.4, 0.1, "time"); recorder.updateMeters(); near(Double(recorder.averagePower(forChannel: 0)), -9, 1.5, "loudness"); near(Double(recorder.peakPower(forChannel: 0)), -6, 1, "peak")
      recorder.pause(); check(!recorder.isRecording, "rests"); let at = recorder.currentTime; await wait(0.2); same(recorder.currentTime, at, "as long as it rests"); recorder.record(); await wait(0.2); let long = recorder.currentTime; recorder.stop()
      let (sound, own) = try heard(url); same(own, rate, "\(name): rate"); near(Double(sound.left.count) / rate, long, 0.08, "\(name): length")
      let middle = Array(sound.left[Int(rate * 0.1)..<Int(rate * 0.3)]), turns = zip(middle, middle.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count; near(Double(turns) / 0.2, 1000, 10, "\(name): pitch")
      same(recorder.currentTime, 0, "over"); await wait(0.05); same(told.whole, [true], "told"); check(recorder.deleteRecording() && !FileManager.default.fileExists(atPath: url.path), "gone")
    }
    check((try? AVAudioRecorder(url: folder.appendingPathComponent("e.m4a"), settings: [AVFormatIDKey: kAudioFormatMPEGLayer3])) == nil, "iOS writes no MP3")
    let short = try AVAudioRecorder(url: folder.appendingPathComponent("f.wav"), settings: [:]), told = Told(); short.delegate = told; short.record(forDuration: 0.3); await wait(0.6)
    same(told.whole, [true], "stops by itself"); check(!short.isRecording, "stopped"); near(Double(try heard(short.url).0.left.count) / 44100, 0.3, 0.001, "exactly as long")

    // Replacing one that still records waits for its file, but must not run the app's timers inside the assignment
    final class Owner { var recorder: AVAudioRecorder?, fired = 0 }
    let owner = Owner(), left = folder.appendingPathComponent("h.m4a"); owner.recorder = try AVAudioRecorder(url: left, settings: [:]); owner.recorder?.record(); await wait(0.3)
    let next = try AVAudioRecorder(url: folder.appendingPathComponent("i.m4a"), settings: [:]), timer = Timer(timeInterval: 0.001, repeats: true) { _ in MainActor.assumeIsolated { if owner.recorder != nil { owner.fired += 1 } } }
    RunLoop.main.add(timer, forMode: .common); owner.recorder = next; same(owner.fired, 0, "no timer ran meanwhile"); await wait(0.1); check(owner.fired > 0, "it runs afterwards"); timer.invalidate()
    check(try heard(left).0.left.count > 4000, "the first file is whole")

    // The engine: a tap, and what it hears played on
    let engine = AVAudioEngine(), lock = NSLock(); nonisolated(unsafe) var tapped: [Float] = []
    engine.inputNode.installTap(onBus: 0, bufferSize: 1024, format: nil) { buffer, _ in lock.withLock { tapped += UnsafeBufferPointer(start: buffer.floatChannelData![0], count: Int(buffer.frameLength)) } }
    engine.connect(engine.inputNode, to: engine.mainMixerNode, format: nil); let begin = Ear.now; try engine.start(); await wait(0.5); engine.stop(); let end = Ear.now; await wait(0.05)
    let all = lock.withLock { tapped }; check(all.count > 16000, "tapped"); near(Ear.Heard(left: all, right: all).tone(1000, from: 0.05, to: 0.3), 0.5, 0.02, "the file"); near(ear.heard(begin, end).tone(1000, from: 0.1, to: 0.3), 0.5, 0.05, "played on")

    // Audio queues
    var about = AudioStreamBasicDescription(mSampleRate: 16000, mFormatID: kAudioFormatLinearPCM, mFormatFlags: kAudioFormatFlagIsSignedInteger | kAudioFormatFlagIsPacked, mBytesPerPacket: 2, mFramesPerPacket: 1, mBytesPerFrame: 2, mChannelsPerFrame: 1, mBitsPerChannel: 16, mReserved: 0)
    nonisolated(unsafe) var queue: AudioQueueRef?, got: [Int16] = []
    same(AudioQueueNewInputWithDispatchQueue(&queue, &about, 0, .global()) { queue, buffer, _, count, _ in
      lock.withLock { got += UnsafeBufferPointer(start: buffer.pointee.mAudioData.assumingMemoryBound(to: Int16.self), count: Int(count)) }; AudioQueueEnqueueBuffer(queue, buffer, 0, nil)
    }, noErr, "an input queue")
    for _ in 0..<3 { var buffer: AudioQueueBufferRef?; _ = AudioQueueAllocateBuffer(queue!, 1600, &buffer); AudioQueueEnqueueBuffer(queue!, buffer!, 0, nil) }
    AudioQueueStart(queue!, nil); await wait(0.5); AudioQueueStop(queue!, true); AudioQueueDispose(queue!, true)
    let some = lock.withLock { got }.prefix(4800), turns = zip(some, some.dropFirst()).filter { $0 < 0 && $1 >= 0 }.count; same(some.count, 4800, "enough"); near(Double(turns), 300, 2, "the same tone at another rate"); near(Double(some.max() ?? 0), 16384, 700, "as loud")

    // Without a file there is silence, and a refusal
    setenv("SIM_MICROPHONE", "allow", 1); let quiet = try AVAudioRecorder(url: folder.appendingPathComponent("g.wav"), settings: [:]); quiet.isMeteringEnabled = true; quiet.record(); await wait(0.2); quiet.updateMeters(); same(quiet.averagePower(forChannel: 0), -160, "silent"); quiet.stop()
    let nothing = try heard(quiet.url).0.left; check(nothing.count > 4000 && nothing.allSatisfy { $0 == 0 }, "a silent file")
    finish("Microphone")
  }
}
