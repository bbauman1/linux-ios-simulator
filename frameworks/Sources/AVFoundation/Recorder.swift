import Foundation
import Glibc
internal import SimSound

public protocol AVAudioRecorderDelegate: NSObjectProtocol {
  func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool)
  func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?)
}
extension AVAudioRecorderDelegate {
  public func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {}
  public func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: (any Error)?) {}
}

/// Records what the microphone hears: the file that SIM_MICROPHONE names, or silence. ffmpeg writes it in the format that the app asks for.
open class AVAudioRecorder: NSObject, @unchecked Sendable {
  public let url: URL, settings: [String: Any], format: AVAudioFormat
  open weak var delegate: (any AVAudioRecorderDelegate)?
  open var isMeteringEnabled = false, channelAssignments: [NSNumber]?
  private let codec: [String]
  private var tape: Tape?, levels: (average: Float, peak: Float) = (-160, -160)

  public init(url: URL, settings: [String: Any]) throws {
    guard url.isFileURL, let codec = Self.codec(url, settings) else { throw NSError(domain: NSOSStatusErrorDomain, code: 0x666D_743F) }  // 'fmt?'
    let rate = Self.number(settings[AVSampleRateKey]) ?? 44100, channels = Self.number(settings[AVNumberOfChannelsKey]) ?? 1
    guard rate >= 8000, rate <= 192_000, (1...8).contains(channels), let format = AVAudioFormat(standardFormatWithSampleRate: rate, channels: UInt32(channels)) else { throw NSError(domain: NSOSStatusErrorDomain, code: 0x666D_743F) }
    self.url = url; self.settings = settings; self.format = format; self.codec = codec
  }
  public convenience init(url: URL, format: AVAudioFormat) throws { try self.init(url: url, settings: format.settings) }
  deinit { tape?.end() }

  private static func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue ?? (value as? Int).map(Double.init) ?? value as? Double ?? (value as? UInt32).map(Double.init) }
  /// What ffmpeg needs to write this kind of sound into this kind of file, or nil if iOS can't.
  private static func codec(_ url: URL, _ settings: [String: Any]) -> [String]? {
    let kind = url.pathExtension.lowercased(), file: String
    switch kind {
    case "m4a", "mp4", "m4b", "m4r": file = "ipod"
    case "aac": file = "adts"
    case "wav", "wave": file = "wav"
    case "aif", "aiff", "aifc": file = "aiff"
    default: file = "caf"
    }
    let raw = file == "ipod" || file == "adts" ? kAudioFormatMPEG4AAC : kAudioFormatLinearPCM
    var arguments: [String]
    switch number(settings[AVFormatIDKey]).map(UInt32.init) ?? raw {
    case kAudioFormatLinearPCM:
      guard file != "ipod", file != "adts" else { return nil }
      let bits = Int(number(settings[AVLinearPCMBitDepthKey]) ?? 16), float = settings[AVLinearPCMIsFloatKey] as? Bool ?? false
      let big = file == "aiff" || file == "caf" && settings[AVLinearPCMIsBigEndianKey] as? Bool ?? false
      guard float ? bits == 32 || bits == 64 : [8, 16, 24, 32].contains(bits) else { return nil }
      arguments = ["-c:a", bits == 8 ? file == "wav" ? "pcm_u8" : "pcm_s8" : "pcm_\(float ? "f" : "s")\(bits)\(big ? "be" : "le")"]
    case kAudioFormatMPEG4AAC, kAudioFormatMPEG4AAC_HE, kAudioFormatMPEG4AAC_LD, kAudioFormatMPEG4AAC_ELD: guard file != "aiff" else { return nil }; arguments = ["-c:a", "aac"]
    case kAudioFormatAppleLossless: guard file == "ipod" || file == "caf" else { return nil }; arguments = ["-c:a", "alac"]
    case kAudioFormatULaw: arguments = ["-c:a", "pcm_mulaw"]
    case kAudioFormatALaw: arguments = ["-c:a", "pcm_alaw"]
    case kAudioFormatOpus: guard file == "caf" else { return nil }; arguments = ["-c:a", "libopus"]
    default: return nil
    }
    if arguments[1] == "aac", let bits = number(settings[AVEncoderBitRateKey]), bits > 0 { arguments += ["-b:a", String(Int(bits))] }
    return arguments + ["-f", file]
  }

  open var isRecording: Bool { tape?.isRunning ?? false }
  open var currentTime: TimeInterval { tape?.seconds ?? 0 }
  open var deviceCurrentTime: TimeInterval { Double(DispatchTime.now().uptimeNanoseconds) / 1e9 }
  /// Makes the file, and replaces one that is there.
  @discardableResult open func prepareToRecord() -> Bool {
    if tape != nil { return true }
    guard let new = Tape(url, codec, format) else { return false }
    new.isOver = { [weak self, weak new] in if let self, let new, self.tape === new { self.stop() } }
    tape = new; simsound_microphone_prepare(format.sampleRate); return true
  }
  @discardableResult open func record() -> Bool { start(0, nil) }
  @discardableResult open func record(atTime time: TimeInterval) -> Bool { start(time, nil) }
  @discardableResult open func record(forDuration duration: TimeInterval) -> Bool { start(0, duration) }
  @discardableResult open func record(atTime time: TimeInterval, forDuration duration: TimeInterval) -> Bool { start(time, duration) }
  private func start(_ time: TimeInterval, _ duration: TimeInterval?) -> Bool {
    guard prepareToRecord(), let tape else { return false }
    AVCaptureDevice.listens(); tape.run(time > 0 ? max(0, time - deviceCurrentTime) : 0, duration); return true
  }
  open func pause() { tape?.rest() }
  open func stop() {
    guard let old = tape else { return }
    tape = nil; let whole = old.end()
    DispatchQueue.main.async { self.delegate?.audioRecorderDidFinishRecording(self, successfully: whole) }
  }
  /// Only once it has stopped.
  @discardableResult open func deleteRecording() -> Bool { tape == nil && (try? FileManager.default.removeItem(at: url)) != nil }
  open func updateMeters() {
    let now = isMeteringEnabled ? tape?.levels ?? (0, 0) : (0, 0)
    func decibels(_ level: Float) -> Float { level > 0 ? max(-160, 20 * log10(level)) : -160 }
    levels = (decibels(now.0), decibels(now.1))
  }
  open func averagePower(forChannel channel: Int) -> Float { levels.average }
  open func peakPower(forChannel channel: Int) -> Float { levels.peak }
}

/// One recording under way. The mixer's thread listens every 10 ms, and a queue hands it to ffmpeg.
private final class Tape: @unchecked Sendable {
  private let lock = NSLock(), writes = DispatchQueue(label: "simulator.recorder"), process = Process(), rate: Double, slice: UInt32
  private var voice: OpaquePointer?, pipe: Int32, frames = 0, wait = 0, most = Int.max, heard: [Float], level: (average: Float, peak: Float) = (0, 0), broken = false
  var isOver: () -> Void = {}
  var isRunning: Bool { lock.withLock { voice != nil } }
  var seconds: TimeInterval { lock.withLock { Double(frames) / rate } }
  var levels: (Float, Float) { lock.withLock { level } }

  init?(_ url: URL, _ codec: [String], _ format: AVAudioFormat) {
    rate = format.sampleRate; slice = UInt32(rate / 100); heard = Array(repeating: 0, count: Int(slice)); pipe = -1
    guard let tool = Media.tool("ffmpeg"), FileManager.default.createFile(atPath: url.path, contents: nil) else { return nil }
    // A socket instead of a pipe: writing to one that ffmpeg closed gives an error, not a signal that ends the app.
    var ends: [Int32] = [0, 0]
    guard socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue) | Int32(SOCK_CLOEXEC.rawValue), 0, &ends) == 0 else { return nil }
    defer { close(ends[1]) }
    process.executableURL = URL(fileURLWithPath: tool)
    process.arguments = ["-v", "error", "-f", "f32le", "-ar", String(Int(rate)), "-ac", "1", "-i", "pipe:0", "-ac", String(format.channelCount)] + codec + ["-y", "file:" + url.path]
    process.standardInput = FileHandle(fileDescriptor: ends[1], closeOnDealloc: false); process.standardOutput = FileHandle.nullDevice; process.standardError = FileHandle.standardError
    do { try process.run() } catch { close(ends[0]); return nil }
    pipe = ends[0]
  }
  func run(_ delay: TimeInterval, _ duration: TimeInterval?) {
    let wanted = lock.withLock { () -> Bool in
      most = duration.map { frames + Int($0 * rate) } ?? .max; guard voice == nil else { return false }
      wait = Int(delay * rate); return true
    }
    guard wanted else { return }
    // The mixer keeps this until the voice stops.
    let new = simsound_voice_start_with_rate({ context, _, _, _ in Unmanaged<Tape>.fromOpaque(context!).takeUnretainedValue().listen() }, Unmanaged.passRetained(self).toOpaque(), rate, slice)
    lock.withLock { voice = new }
  }
  private func listen() {
    var over = false
    let data: Data? = lock.withLock {
      if wait > 0 { wait -= Int(slice); return nil }
      let many = min(Int(slice), most - frames); guard many > 0 else { return nil }
      simsound_microphone_read(&heard, UInt32(many), Int64(frames), rate); frames += many; over = frames >= most
      var sum: Float = 0, peak: Float = 0; for i in 0..<many { sum += heard[i] * heard[i]; peak = max(peak, abs(heard[i])) }
      level = (level.average + ((sum / Float(many)).squareRoot() - level.average) * 0.2, max(peak, level.peak * 0.95))
      return heard.withUnsafeBytes { Data($0.prefix(many * 4)) }
    }
    if let data { writes.async { self.write(data) } }
    if over { DispatchQueue.main.async { self.isOver() } }
  }
  private func write(_ data: Data) {
    data.withUnsafeBytes { all in
      var at = 0
      while at < all.count, !broken { let n = send(pipe, all.baseAddress! + at, all.count - at, Int32(MSG_NOSIGNAL)); if n > 0 { at += n } else if errno != EINTR { broken = true } }
    }
  }
  func rest() {
    guard let old = lock.withLock({ defer { voice = nil; level = (0, 0) }; return voice }) else { return }
    simsound_voice_stop(old); Unmanaged.passUnretained(self).release()
  }
  /// Waits until the file is complete, and says whether it is.
  @discardableResult func end() -> Bool {
    rest(); writes.sync { close(pipe); pipe = -1 }; process.waitUntilExit()
    return !broken && process.terminationStatus == 0
  }
}
