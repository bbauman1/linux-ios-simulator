import Foundation
import Synchronization
internal import SimSound

/// Speaks with the English voice of Flite, which ffmpeg brings along on Debian and Ubuntu. Text in other scripts, and any text where
/// ffmpeg has no voice, takes as long as speaking it would and makes no sound.
open class AVSpeechSynthesizer: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVSpeechSynthesizerDelegate)?
  open var usesApplicationAudioSession = true, mixToTelephonyUplink = false
  private var queue: [AVSpeechUtterance] = [], words: [(range: NSRange, seconds: Double)] = [], run = 0
  private var sound: OpaquePointer?, file: URL?, place = 0.0, since: Date?, started = false
  open private(set) var isSpeaking = false
  open private(set) var isPaused = false
  deinit { quiet() }
  open func speak(_ u: AVSpeechUtterance) { queue.append(u); if !isSpeaking { isSpeaking = true; begin() } }
  public typealias BufferCallback = @Sendable (AVAudioBuffer) -> Void
  /// What is being written, until it is done or stopped
  private let writing = Mutex<[ObjectIdentifier: AVSpeechUtterance]>([:])
  /// An empty buffer comes last. The delegate hears of the start and the end, as when it is spoken.
  open func write(_ u: AVSpeechUtterance, toBufferCallback callback: @escaping BufferCallback) {
    let key = ObjectIdentifier(u); writing.withLock { $0[key] = u }
    DispatchQueue.main.async { self.delegate?.speechSynthesizer(self, didStart: u) }
    DispatchQueue.global().async {
      let format = AVAudioFormat(standardFormatWithSampleRate: 22050, channels: 1)!, file = Self.voice(u, speed: Self.speed(u)), spoken = file.flatMap { try? AVAudioFile(forReading: $0) }
      if let file { try? FileManager.default.removeItem(at: file) }
      let before = Int(u.preUtteranceDelay * 22050), length = spoken.map { Int($0.length) } ?? Int(Self.split(u).reduce(0) { $0 + $1.seconds } * 22050), all = before + length + Int(u.postUtteranceDelay * 22050); var at = 0
      while true {
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: 4096)!, count = min(all - at, 4096); buffer.frameLength = UInt32(count)
        let first = max(0, before - at), many = min(count, before + length - at) - first
        if let spoken, many > 0 { let part = Block(); part.size(1, many); part.clear(); spoken.unpack(at + first - before, many, into: part, at: 0); (buffer.floatChannelData![0] + first).update(from: part.channels[0], count: many) }
        guard self.writing.withLock({ $0[key] != nil }) else { return }
        callback(buffer); at += count; if count == 0 { break }
      }
      DispatchQueue.main.async { if self.writing.withLock({ $0.removeValue(forKey: key) }) != nil { self.delegate?.speechSynthesizer(self, didFinish: u) } }
    }
  }

  private static func speed(_ u: AVSpeechUtterance) -> Double { Double(max(u.rate, 0.1)) / 0.5 }
  /// How long each word takes.
  private static func split(_ u: AVSpeechUtterance) -> [(range: NSRange, seconds: Double)] {
    let s = u.speechString; return s.split(whereSeparator: \.isWhitespace).map { (NSRange($0.startIndex..<$0.endIndex, in: s), (0.1 + 0.05 * Double($0.utf16.count)) / speed(u)) }
  }
  /// A file with the words, or nil if there is no voice for them.
  private static func voice(_ u: AVSpeechUtterance, speed: Double) -> URL? {
    let text = u.speechString.folding(options: .diacriticInsensitive, locale: nil).replacingOccurrences(of: "\u{2019}", with: "'").filter { $0.isASCII || $0.isLetter }
    guard text.contains(where: \.isASCIILetterOrDigit), !text.contains(where: { $0.isLetter && !$0.isASCII }) else { return nil }
    let name = FileManager.default.temporaryDirectory.appendingPathComponent("speech-" + UUID().uuidString), words = name.appendingPathExtension("txt"), file = name.appendingPathExtension("wav")
    defer { try? FileManager.default.removeItem(at: words) }
    guard (try? Data(text.utf8).write(to: words)) != nil else { return nil }
    // Another pitch is another rate, which atempo then takes back.
    let pitch = Double(max(0.5, min(2, u.pitchMultiplier))); var filters = pitch == 1 ? [] : ["asetrate=\(Int(16000 * pitch))"], tempo = speed / pitch
    while tempo < 0.5 { filters.append("atempo=0.5"); tempo *= 2 }
    if tempo != 1 { filters.append("atempo=\(tempo)") }
    guard let (process, out) = Media.start("ffmpeg", ["-v", "error", "-nostdin", "-f", "lavfi", "-i", "flite=voice=slt:textfile=" + words.lastPathComponent, "-af", (filters + ["aresample=22050"]).joined(separator: ","), "-f", "wav", "-y", file.path], folder: words.deletingLastPathComponent()) else { return nil }
    _ = out.readDataToEndOfFile(); process.finish()
    guard process.terminationStatus == 0 else { try? FileManager.default.removeItem(at: file); return nil }
    return file
  }

  private func quiet() { simsound_player_close(sound); sound = nil; since = nil; if let file { try? FileManager.default.removeItem(at: file) }; file = nil }
  private func begin() {
    guard let u = queue.first else { isSpeaking = false; return }
    run += 1; started = false; let mine = run
    DispatchQueue.global().asyncAfter(deadline: .now() + max(0, u.preUtteranceDelay)) { [weak self] in
      let file = Self.voice(u, speed: Self.speed(u)), length = file.map { simsound_length($0.path) } ?? 0
      DispatchQueue.main.async {
        guard let self, self.run == mine else { if let file { try? FileManager.default.removeItem(at: file) }; return }
        self.words = Self.split(u); self.file = file; self.place = 0; self.started = true
        if let file, length > 0 {
          let all = self.words.reduce(0) { $0 + $1.seconds }; for i in self.words.indices { self.words[i].seconds *= length / all }
          self.sound = simsound_player_open(file.path); simsound_player_set_volume(self.sound, u.volume, 0, 0); simsound_player_prepare(self.sound, 0)
        }
        self.delegate?.speechSynthesizer(self, didStart: u); self.go(mine)
      }
    }
  }
  private func go(_ mine: Int) {
    guard run == mine, !isPaused else { return }
    if sound != nil { simsound_player_play(sound, place, 1, 0); since = Date() }
    word(mine)
  }
  private func word(_ mine: Int) {
    guard run == mine, !isPaused, let u = queue.first else { return }
    guard !words.isEmpty else {
      quiet(); started = false; queue.removeFirst(); if queue.isEmpty { isSpeaking = false }
      delegate?.speechSynthesizer(self, didFinish: u); if run == mine, isSpeaking { DispatchQueue.main.asyncAfter(deadline: .now() + max(0, u.postUtteranceDelay)) { if self.run == mine { self.begin() } } }; return
    }
    let next = words.removeFirst(); delegate?.speechSynthesizer(self, willSpeakRangeOfSpeechString: next.range, utterance: u)
    DispatchQueue.main.asyncAfter(deadline: .now() + next.seconds) { self.word(mine) }
  }
  @discardableResult open func stopSpeaking(at b: AVSpeechBoundary) -> Bool {
    let written = writing.withLock { all in defer { all = [:] }; return Array(all.values) }
    for x in written { delegate?.speechSynthesizer(self, didCancel: x) }
    guard isSpeaking else { return !written.isEmpty }
    let u = queue; queue = []; run += 1; isSpeaking = false; isPaused = false; quiet()
    for x in u { delegate?.speechSynthesizer(self, didCancel: x) }
    return true
  }
  @discardableResult open func pauseSpeaking(at b: AVSpeechBoundary) -> Bool {
    guard isSpeaking, !isPaused, let u = queue.first else { return false }
    isPaused = true; run += 1; if let since { place -= since.timeIntervalSinceNow }; since = nil; simsound_player_pause(sound); delegate?.speechSynthesizer(self, didPause: u); return true
  }
  @discardableResult open func continueSpeaking() -> Bool { guard isPaused, let u = queue.first else { return false }; isPaused = false; delegate?.speechSynthesizer(self, didContinue: u); if started { run += 1; go(run) } else { begin() }; return true }
}
extension Character { fileprivate var isASCIILetterOrDigit: Bool { isASCII && (isLetter || isNumber) } }
