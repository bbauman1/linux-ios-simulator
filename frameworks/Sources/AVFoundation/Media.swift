import AudioToolbox
import Foundation
import Glibc

// Reads media files with ffmpeg, which the setup installs. Without it, assets fail to load as unreadable files do.

struct Probe: Sendable {
  struct Track: Sendable { let id: Int32, kind: AVMediaType, codec: String, size: CGSize, turned: Int, rate: Double, bits: Double, duration: Double, language: String?, channels: Int, sampleRate: Double; var start = 0.0, noted = VideoColors()
    /// What the numbers stand for, with what the file leaves out
    var colors: VideoColors { noted.filled(size, codec) }
  }
  var duration = 0.0, tracks: [Track] = [], isLive = false, tags: [String: String] = [:]
  var video: Track? { tracks.first { $0.kind == .video } }
  /// The size as shown, with the camera's turn applied
  var shown: CGSize { video.map { $0.turned % 180 == 0 ? $0.size : CGSize(width: $0.size.height, height: $0.size.width) } ?? .zero }
}
enum Media {
  static func tool(_ name: String) -> String? {
    (ProcessInfo.processInfo.environment["PATH"] ?? "").split(separator: ":").map(String.init).appending(["/usr/local/bin", "/usr/bin", "/opt/homebrew/bin"])
      .map { $0 + "/" + name }.first { FileManager.default.isExecutableFile(atPath: $0) }
  }
  /// Only files and the web, whatever a playlist in a downloaded file names. Certificates are checked, which ffmpeg leaves out by default.
  static func source(_ url: URL) -> [String] {
    let certificates = ProcessInfo.processInfo.environment["SSL_CERT_FILE"] ?? "/etc/ssl/certs/ca-certificates.crt"
    if url.isFileURL { return ["-protocol_whitelist", "file", "-i", "file:" + url.path] }
    guard ["http", "https"].contains(url.scheme?.lowercased()) else { return ["-i", "/dev/null"] }
    return ["-protocol_whitelist", "http,https,tcp,tls,crypto,httpproxy"] + (url.scheme?.lowercased() == "https" ? ["-tls_verify", "1", "-ca_file", certificates] : []) + ["-i", url.absoluteString]
  }
  static func start(_ name: String, _ arguments: [String], errors: Pipe? = nil, folder: URL? = nil, input: FileHandle = .nullDevice) -> (Process, FileHandle)? {
    guard let path = tool(name) else { return nil }
    let p = Process(), out = Pipe()
    p.executableURL = URL(fileURLWithPath: path); p.arguments = arguments; if let folder { p.currentDirectoryURL = folder }
    p.standardInput = input; p.standardError = errors ?? FileHandle.nullDevice; p.standardOutput = out
    do { try p.run() } catch { return nil }
    return (p, out.fileHandleForReading)
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [String: (size: Int, changed: timespec, probe: Probe)] = [:]
  /// A file that didn't change isn't looked at again: starting ffprobe takes a tenth of a second.
  static func probe(_ url: URL) -> Probe? { remembered(url) { look(url) } }
  /// The same for a file that should hold sound. The headers of uncompressed files are read right here.
  static func sound(_ url: URL) -> Probe? { remembered(url) { plain(url) ?? look(url) } }
  private static func remembered(_ url: URL, _ look: () -> Probe?) -> Probe? {
    var about = stat(); guard url.isFileURL, stat(url.path, &about) == 0 else { return look() }
    let size = Int(about.st_size), changed = about.st_mtim
    if let old = lock.withLock({ known[url.path] }), old.size == size, old.changed.tv_sec == changed.tv_sec, old.changed.tv_nsec == changed.tv_nsec { return old.probe }
    guard let new = look() else { return nil }
    lock.withLock { if known.count > 500 { known = [:] }; known[url.path] = (size, changed, new) }; return new
  }
  private static func plain(_ url: URL) -> Probe? {
    guard let handle = try? FileHandle(forReadingFrom: url), let head = try? handle.read(upToCount: 4) else { return nil }; try? handle.close()
    guard ["RIFF", "FORM", "caff"].contains(String(decoding: head, as: UTF8.self)) else { return nil }
    var file: AudioFileID?; guard AudioFileOpenURL(url as CFURL, .readPermission, 0, &file) == noErr, let file else { return nil }; defer { AudioFileClose(file) }
    var one = AudioStreamBasicDescription(), size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size), seconds = 0.0, eight: UInt32 = 8
    guard AudioFileGetProperty(file, kAudioFilePropertyDataFormat, &size, &one) == noErr, one.mFormatID == kAudioFormatLinearPCM, AudioFileGetProperty(file, kAudioFilePropertyEstimatedDuration, &eight, &seconds) == noErr, seconds > 0 else { return nil }
    return Probe(duration: seconds, tracks: [.init(id: 1, kind: .audio, codec: "pcm", size: .zero, turned: 0, rate: 0, bits: one.mSampleRate * Double(one.mBytesPerFrame) * 8, duration: seconds, language: nil, channels: Int(one.mChannelsPerFrame), sampleRate: one.mSampleRate)])
  }
  private static func look(_ url: URL) -> Probe? {
    guard let (p, out) = start("ffprobe", ["-v", "error", "-of", "json", "-show_format", "-show_streams"] + source(url)) else { return nil }
    let data = out.readDataToEndOfFile(); p.finish()
    guard p.terminationStatus == 0, let all = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let streams = all["streams"] as? [[String: Any]] else { return nil }
    func number(_ v: Any?) -> Double { (v as? String).flatMap(Double.init) ?? (v as? NSNumber)?.doubleValue ?? 0 }
    var r = Probe()
    let format = all["format"] as? [String: Any]
    r.duration = number(format?["duration"]); r.isLive = r.duration == 0
    r.tags = (format?["tags"] as? [String: String]) ?? [:]
    r.tracks = streams.compactMap { s in
      let kind: AVMediaType
      switch s["codec_type"] as? String { case "video": kind = .video; case "audio": kind = .audio; case "subtitle": kind = .text; default: return nil }
      if (s["disposition"] as? [String: Any]).map({ number($0["attached_pic"]) == 1 }) == true { return nil }  // an album cover
      let turn = (s["side_data_list"] as? [[String: Any]])?.lazy.compactMap { $0["rotation"] }.first.map { Int(number($0)) } ?? 0
      let rate = (s["avg_frame_rate"] as? String)?.split(separator: "/").compactMap { Double($0) } ?? []
      return Probe.Track(id: Int32(number(s["index"])) + 1, kind: kind, codec: s["codec_name"] as? String ?? "", size: CGSize(width: number(s["width"]), height: number(s["height"])),
        turned: ((-turn % 360) + 360) % 360, rate: rate.count == 2 && rate[1] > 0 ? rate[0] / rate[1] : 0, bits: number(s["bit_rate"]),
        duration: number(s["duration"]) > 0 ? number(s["duration"]) : r.duration, language: (s["tags"] as? [String: String])?["language"], channels: Int(number(s["channels"])), sampleRate: number(s["sample_rate"]), start: number(s["start_time"]), noted: VideoColors(s))
    }
    return r.tracks.isEmpty ? nil : r
  }
  /// The size to decode at: no more pixels than fit in `limit`, and even numbers.
  static func fit(_ size: CGSize, _ limit: CGSize) -> (Int, Int) {
    var k = 1.0
    if limit.width > 0, size.width > 0 { k = min(k, limit.width / size.width) }
    if limit.height > 0, size.height > 0 { k = min(k, limit.height / size.height) }
    return (max(2, Int((size.width * k / 2).rounded()) * 2), max(2, Int((size.height * k / 2).rounded()) * 2))
  }
  static func read(_ file: FileHandle, _ count: Int) -> Data? {
    guard count > 0, let b = malloc(count) else { return nil }
    var at = 0
    while at < count { let n = Glibc.read(file.fileDescriptor, b + at, count - at); if n > 0 { at += n } else if n == 0 || errno != EINTR { free(b); return nil } }
    return Data(bytesNoCopy: b, count: count, deallocator: .free)
  }
  static func image(_ data: Data, _ w: Int, _ h: Int) -> CGImage? {
    guard data.count == w * h * 4, let provider = CGDataProvider(data: data as NSData) else { return nil }
    return CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpaceCreateDeviceRGB(),
      bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  }
  /// One frame as a picture in sRGB
  static func frame(_ url: URL, at seconds: Double, _ w: Int, _ h: Int, _ colors: VideoColors) -> CGImage? {
    guard let (p, out) = start("ffmpeg", ["-v", "error", "-ss", String(max(0, seconds))] + source(url) + ["-frames:v", "1", "-an", "-vf", "scale=\(w):\(h)" + colors.scale(), "-pix_fmt", "rgba", "-f", "rawvideo", "pipe:1"]) else { return nil }
    var data = out.readDataToEndOfFile(); p.finish()
    guard data.count == w * h * 4 else { return nil }
    data.withUnsafeMutableBytes { colors.toSRGB($0.baseAddress!.assumingMemoryBound(to: UInt8.self), count: w * h, red: 0, blue: 2) }
    return image(data, w, h)
  }
}
extension Array { fileprivate func appending(_ more: [Element]) -> [Element] { self + more } }

/// Decodes a video from some time on, a few frames ahead of what is shown. ffmpeg waits while nobody takes frames.
/// `make` turns the bytes of a frame into the picture, on the decoding thread. A frame without a picture is left out.
final class Frames<Picture>: @unchecked Sendable {
  private let lock = NSCondition()
  private var process: Process?, ready: [(at: Double, picture: Picture)] = [], stopped = false
  private(set) var ended = false, shown = false
  /// The frame that was taken last
  private(set) var last: (at: Double, picture: Picture)?
  /// `turned` applies the camera's turn. `kind` says how pixels lie in memory.
  convenience init(_ url: URL, from start: Double, _ w: Int, _ h: Int, rate: Double, _ kind: PixelKind, _ colors: VideoColors, turned: Bool, _ make: @escaping (Data, Double) -> Picture?) {
    self.init(["-v", "error"] + (turned ? [] : ["-noautorotate"]) + ["-ss", String(max(0, start))] + Media.source(url) + ["-an", "-vf", "fps=\(rate),scale=\(w):\(h):out_range=\(kind.full ? "full" : "limited")" + colors.scale(), "-pix_fmt", kind.name, "-f", "rawvideo", "pipe:1"], bytes: kind.bytes(w, h), from: start, rate: rate, make)
  }
  /// `arguments` make ffmpeg write frames of so many bytes.
  init(_ arguments: [String], bytes: Int, from start: Double, rate: Double, _ make: @escaping (Data, Double) -> Picture?) {
    let make = _Sent(make)
    Thread.detachNewThread { [weak self] in
      guard let (p, out) = Media.start("ffmpeg", arguments) else { self?.end(); return }
      guard self?.began(p) == true else { p.terminate(); return }
      var n = 0
      while let data = Media.read(out, bytes) {
        let t = start + Double(n) / rate
        n += 1
        if let picture = make.value(data, t) { guard self?.add(t, picture) == true else { break } } else if self == nil { break }
      }
      p.terminate(); self?.end()
    }
  }
  deinit { stop() }
  private func began(_ p: Process) -> Bool { lock.lock(); defer { lock.unlock() }; process = p; return !stopped }
  private func end() { lock.lock(); ended = true; lock.unlock() }
  private func add(_ t: Double, _ picture: Picture) -> Bool {
    lock.lock(); defer { lock.unlock() }
    while ready.count >= 8, !stopped { lock.wait() }
    ready.append((t, picture))
    return !stopped
  }
  func stop() { lock.lock(); stopped = true; process?.terminate(); lock.broadcast(); lock.unlock() }
  /// The newest frame due at a time, or nil if the last one still stands.
  func take(_ t: Double) -> Picture? {
    lock.lock(); defer { lock.unlock() }
    var new = false
    while let f = ready.first, f.at <= t + 0.001 { last = f; new = true; ready.removeFirst() }
    if new { shown = true; lock.signal() }
    return new ? last!.picture : nil
  }
  /// A frame that nobody took is due at a time.
  func hasNew(_ t: Double) -> Bool { lock.lock(); defer { lock.unlock() }; return ready.first.map { $0.at <= t + 0.001 } ?? false }
  var hasAny: Bool { lock.lock(); defer { lock.unlock() }; return !ready.isEmpty || ended }
}

/// Hands things from one thread to another, in order, and holds up the first one while `most` of them wait.
final class Belt<T>: @unchecked Sendable {
  private let lock = NSCondition(), most: Int
  private var waiting: [T] = [], over = false, off = false
  init(_ most: Int) { self.most = most }
  var stopped: Bool { lock.withLock { off } }
  /// False once nobody takes anything any more
  func put(_ x: T) -> Bool {
    lock.lock(); defer { lock.unlock() }
    while waiting.count >= most, !off { lock.wait() }
    guard !off else { return false }
    waiting.append(x); lock.broadcast(); return true
  }
  /// Waits for the next one; nil after the last
  func take() -> T? {
    lock.lock(); defer { lock.unlock() }
    while waiting.isEmpty, !over, !off { lock.wait() }
    guard !off, !waiting.isEmpty else { return nil }
    let x = waiting.removeFirst(); lock.broadcast(); return x
  }
  func end() { lock.withLock { over = true; lock.broadcast() } }
  func stop() { lock.withLock { off = true; waiting = []; lock.broadcast() } }
}
