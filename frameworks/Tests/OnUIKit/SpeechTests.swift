import AVFAudio
import Speech

final class Heard: @unchecked Sendable { let lock = NSLock(); var texts: [String] = [], frames = 0, ends = 0, code = 0; func change(_ body: (Heard) -> Void) { lock.withLock { body(self) } } }
final class Talk: NSObject, AVSpeechSynthesizerDelegate {
  let said = Heard()
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) { said.change { $0.texts.append("start " + utterance.speechString) } }
  func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) { said.change { $0.texts.append("end " + utterance.speechString) } }
}
@main struct SpeechTests {
  static func until(_ test: () -> Bool) async { for _ in 0..<200 where !test() { try? await Task.sleep(for: .milliseconds(25)) } }
  static func main() async throws {
    let float = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!, int = AVAudioFormat(commonFormat: .pcmFormatInt16, sampleRate: 16000, channels: 1, interleaved: true)!
    same(float.streamDescription.pointee.mBytesPerFrame, 4, "one channel at a time"); check(AVAudioFormat(streamDescription: int.streamDescription) == int && AVAudioFormat(settings: float.settings) == float, "there and back")
    let tone = AVAudioPCMBuffer(pcmFormat: float, frameCapacity: 4800)!; tone.frameLength = 4800
    for i in 0..<4800 { tone.floatChannelData![0][i] = Float(sin(Double(i) * 0.05)); tone.floatChannelData![1][i] = tone.floatChannelData![0][i] }
    same(tone.audioBufferList.pointee.mNumberBuffers, 2, "buffers"); same(tone.audioBufferList.pointee.mBuffers.mDataByteSize, 19200, "bytes")
    let converter = AVAudioConverter(from: float, to: int)!, out = AVAudioPCMBuffer(pcmFormat: int, frameCapacity: 1600)!; var given = false, problem: NSError?
    let status = converter.convert(to: out, error: &problem) { _, status in if given { status.pointee = .endOfStream; return nil }; given = true; status.pointee = .haveData; return tone }
    check(status == .haveData && problem == nil && out.frameLength == 1600, "a third as many"); check((0..<1600).allSatisfy { abs(Double(out.int16ChannelData![0][$0]) / 32768 - sin(Double($0 * 3) * 0.05)) < 0.001 }, "the same tone")

    let url = URL(fileURLWithPath: NSTemporaryDirectory()).appendingPathComponent("tone-\(UUID()).wav"); let file = try AVAudioFile(forWriting: url, settings: float.settings); try file.write(from: tone)
    let back = try AVAudioFile(forReading: url), again = AVAudioPCMBuffer(pcmFormat: back.processingFormat, frameCapacity: 9000)!; try back.read(into: again); same(try AVAudioFile(forReading: URL(string: url.path)!).length, 4800, "a path as a URL"); same(again.frameLength, 4800, "length"); same(again.floatChannelData![1][777], tone.floatChannelData![1][777], "samples")
    check((try? AVAudioFile(forReading: URL(fileURLWithPath: "/proc/self/exe"))) == nil, "not sound"); try FileManager.default.removeItem(at: url)

    let engine = AVAudioEngine(), player = AVAudioPlayerNode(), heard = Heard(); engine.attach(player); engine.connect(player, to: engine.mainMixerNode, format: float)
    engine.inputNode.installTap(onBus: 0, bufferSize: 4096, format: nil) { buffer, _ in heard.change { $0.frames += Int(buffer.frameLength) } }
    engine.prepare(); try engine.start(); let begin = Date(); player.scheduleBuffer(tone) { heard.change { $0.ends += 1 } }; player.scheduleBuffer(tone) { heard.change { $0.ends += 1 } }; player.play()
    await until { heard.lock.withLock { heard.ends } == 2 }; let took = Date().timeIntervalSince(begin); check(took > 0.18 && took < 0.6, "two tenths of a second, was \(took)"); check(player.isPlaying, "still on")
    await until { heard.lock.withLock { heard.frames } >= 9600 }; check(heard.frames >= 9600, "silence from the microphone"); engine.inputNode.removeTap(onBus: 0); player.scheduleBuffer(tone, at: nil, options: .loops) { heard.change { $0.ends += 1 } }; player.stop(); same(heard.ends, 3, "stopped"); engine.stop(); check(!engine.isRunning, "off")

    let synth = AVAudioEngine(), made = Heard()  // sound that the app computes, and sound that it is handed
    let source = AVAudioSourceNode(format: float) { silent, time, count, buffers in
      let list = UnsafeMutableAudioBufferListPointer(buffers), right = list.count == 2 && count <= 512 && list.allSatisfy { $0.mDataByteSize == count * 4 }
      for one in list { one.mData?.assumingMemoryBound(to: Float.self).update(repeating: 0.5, count: Int(count)) }
      let start = Int(time.pointee.mSampleTime); made.change { if right && start == $0.frames { $0.frames += Int(count) } else { $0.code += 1 } }; return 0
    }
    let sink = AVAudioSinkNode { _, count, _ in made.change { $0.ends += Int(count) }; return 0 }
    synth.attach(source); synth.attach(sink); synth.connect(source, to: synth.mainMixerNode, format: float); synth.connect(synth.inputNode, to: sink, format: nil)
    try await Task.sleep(for: .milliseconds(150)); same(made.frames, 0, "asked for nothing before the start"); try synth.start()
    await until { made.lock.withLock { made.frames >= 9600 && made.ends >= 9600 } }; synth.stop(); try await Task.sleep(for: .milliseconds(150))
    let asked = made.lock.withLock { made.frames }; check(asked >= 9600 && asked < 48000 && made.code == 0, "computed in order, was \(asked)"); check(made.ends >= 9600, "handed on")
    try await Task.sleep(for: .milliseconds(200)); same(made.lock.withLock { made.frames }, asked, "quiet once stopped")

    let spoken = Heard(), words = AVSpeechUtterance(string: "one two three")
    AVSpeechSynthesizer().write(words) { buffer in let count = Int((buffer as! AVAudioPCMBuffer).frameLength); spoken.change { $0.frames += count; if count == 0 { $0.ends += 1 } } }
    await until { spoken.lock.withLock { spoken.ends } > 0 }; check(spoken.ends == 1 && spoken.frames > 2205, "speech as sound, was \(spoken.frames)")
    let writer = AVSpeechSynthesizer(), told = Talk(); writer.delegate = told; writer.write(AVSpeechUtterance(string: "four")) { _ in }
    await until { told.said.lock.withLock { told.said.texts.last } == "end four" }; same(told.said.lock.withLock { told.said.texts }, ["start four", "end four"], "the delegate of written speech")

    // Paused between two sentences
    let speaker = AVSpeechSynthesizer(), talk = Talk(), first = AVSpeechUtterance(string: "one"), second = AVSpeechUtterance(string: "two"); speaker.delegate = talk; first.postUtteranceDelay = 0.5
    await MainActor.run { speaker.speak(first); speaker.speak(second) }; await until { talk.said.lock.withLock { talk.said.texts.last } == "end one" }
    await MainActor.run { check(speaker.pauseSpeaking(at: .immediate), "pauses"); check(speaker.continueSpeaking(), "goes on") }; await until { talk.said.lock.withLock { talk.said.texts.last } == "end two" }
    same(talk.said.lock.withLock { talk.said.texts }, ["start one", "end one", "start two", "end two"], "both are said")

    unsetenv("SIM_SPEECH"); check(!SFSpeechRecognizer()!.isAvailable && !SpeechTranscriber.isAvailable, "nothing to hear")
    let deaf = SFSpeechRecognizer()!; deaf.queue = OperationQueue(); _ = deaf.recognitionTask(with: SFSpeechAudioBufferRecognitionRequest()) { _, error in heard.change { $0.code = (error as NSError?)?.code ?? 0 } }; await until { heard.lock.withLock { heard.code } != 0 }; same(heard.code, 201, "says so")
    setenv("SIM_SPEECH", "open the garden door", 1); same(SFSpeechRecognizer.authorizationStatus(), .notDetermined, "not asked"); let answer = await withCheckedContinuation { done in SFSpeechRecognizer.requestAuthorization { done.resume(returning: $0) } }; same(answer, .authorized, "allowed")
    let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))!, request = SFSpeechAudioBufferRecognitionRequest(); recognizer.queue = OperationQueue(); recognizer.queue.maxConcurrentOperationCount = 1
    let task = recognizer.recognitionTask(with: request) { result, _ in if let result { heard.change { $0.texts.append(result.bestTranscription.formattedString + (result.isFinal ? "." : "")) } } }
    try await Task.sleep(for: .milliseconds(100)); same(heard.lock.withLock { heard.texts }, [], "waits for sound"); request.append(tone); await until { heard.lock.withLock { heard.texts.count } == 4 }; request.endAudio(); await until { task.state == .completed }
    same(heard.texts, ["open", "open the", "open the garden", "open the garden door", "open the garden door."], "word by word")
    let gone = recognizer.recognitionTask(with: SFSpeechAudioBufferRecognitionRequest()) { _, error in heard.change { $0.code = (error as NSError?)?.code ?? 0 } }; gone.cancel(); await until { heard.lock.withLock { heard.code } == 301 }; same(heard.code, 301, "cancelled")

    let transcriber = SpeechTranscriber(locale: Locale(identifier: "en-US"), preset: .progressiveTranscription), analyzer = SpeechAnalyzer(modules: [transcriber]), (stream, input) = AsyncStream<AnalyzerInput>.makeStream()
    try await analyzer.start(inputSequence: stream); for _ in 0..<3 { input.yield(AnalyzerInput(buffer: out)) }; input.finish(); try await analyzer.finalizeAndFinishThroughEndOfInput()
    var texts: [String] = []; for try await result in transcriber.results { texts.append(String(result.text.characters) + (result.isFinal ? "." : "")) }; same(texts, ["open", "open the", "open the garden", "open the garden door."], "transcriber")
    // Words with the times at which they were said
    do {
      let timed = SpeechTranscriber(locale: Locale(identifier: "en-US"), preset: .timeIndexedProgressiveTranscription), listening = SpeechAnalyzer(modules: [timed]), (input, feed) = AsyncStream<AnalyzerInput>.makeStream()
      try await listening.start(inputSequence: input); let whole = Double(out.frameLength) / out.format.sampleRate * 2
      for _ in 0..<2 { feed.yield(AnalyzerInput(buffer: out)) }; feed.finish(); try await listening.finalizeAndFinishThroughEndOfInput()
      var last: SpeechTranscriber.Result?; for try await one in timed.results where one.isFinal { last = one }
      let ranges = last?.text.runs.compactMap { $0[AttributeScopes.SpeechAttributes.TimeRangeAttribute.self] } ?? []
      same(ranges.count, 4, "a time for each word"); same(last.map { String($0.text.characters) }, "open the garden door", "same text")
      check(abs((ranges.last?.end.seconds ?? 0) - whole) < 0.01, "to the end"); check(abs((last?.range.duration.seconds ?? 0) - whole) < 0.01, "range"); check(zip(ranges, ranges.dropFirst()).allSatisfy { abs($0.end.seconds - $1.start.seconds) < 0.002 }, "one after the other")
    }
    // Dictation and the detector hear the same sound.
    do {
      let words = DictationTranscriber(locale: Locale(identifier: "en-US"), preset: .progressiveLongDictation), detector = SpeechDetector(detectionOptions: .init(sensitivityLevel: .high), reportResults: true), all: [any SpeechModule] = [words, detector]
      let listening = SpeechAnalyzer(modules: all); same(all.count, 2, "both are modules"); same(words.selectedLocales.first?.identifier, "en-US", "its language")
      let format = AVAudioFormat(standardFormatWithSampleRate: 16000, channels: 1)!, (input, feed) = AsyncStream<AnalyzerInput>.makeStream(); try await listening.start(inputSequence: input)
      for _ in 0..<3 { let one = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 100)!; one.frameLength = 100; feed.yield(AnalyzerInput(buffer: one)) }; feed.finish(); try await listening.finalizeAndFinishThroughEndOfInput()
      var last: DictationTranscriber.Result?, finals = 0, heard = 0; for try await one in words.results { last = one; finals += one.isFinal ? 1 : 0 }; for try await one in detector.results where one.speechDetected { heard += 1 }
      same(finals, 1, "one result at the end"); check(last?.text.characters.isEmpty == false && last?.isFinal == true, "words"); same(heard, 3, "speech in each piece")
    } catch { check(false, "dictation: \(error)") }
    let wrapped = AVError(_nsError: NSError(domain: AVFoundationErrorDomain, code: AVError.Code.diskFull.rawValue, userInfo: [AVErrorFileSizeKey: Int64(9)])); same(wrapped.code, .diskFull, "code"); same(wrapped.fileSize, 9, "what came with it")
    finish("Speech and the audio engine")
  }
}
