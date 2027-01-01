import AudioToolbox
import Foundation
import Glibc
internal import SimSound

/// Reads how long a file sounds from its header, for the kinds that games and players mostly use. Starting ffprobe for that would hold up the app for a tenth of a second.
/// Whatever is unusual gives nil, and ffprobe looks at it.
enum SoundHeader {
  static func read(_ url: URL) -> Probe? {
    guard let all = try? Data(contentsOf: url, options: .alwaysMapped), all.count > 64 else { return nil }
    let found: (seconds: Double, channels: Int, rate: Double, codec: String)?
    switch String(decoding: all[..<4], as: UTF8.self) {
    case "RIFF", "FORM", "caff": found = plain(url)
    default: found = all.withUnsafeBytes { let b = Bytes(all: $0); return b.name(4) == "ftyp" ? movie(b) : mp3(b) }
    }
    guard let f = found, f.seconds > 0, f.seconds.isFinite, f.channels > 0, f.rate > 0 else { return nil }
    return Probe(duration: f.seconds, tracks: [.init(id: 1, kind: .audio, codec: f.codec, size: .zero, turned: 0, rate: 0, bits: Double(all.count) * 8 / f.seconds, duration: f.seconds, language: nil, channels: f.channels, sampleRate: f.rate)])
  }
  /// Big endian numbers. Beyond the end there are only zeros.
  private struct Bytes {
    let all: UnsafeRawBufferPointer
    subscript(_ at: Int) -> Int { at >= 0 && at < all.count ? Int(all[at]) : 0 }
    func number(_ at: Int, _ count: Int = 4) -> Int { (0..<count).reduce(0) { $0 &<< 8 | self[at + $1] } }
    func name(_ at: Int) -> String { String(decoding: (0..<4).map { UInt8(self[at + $0]) }, as: UTF8.self) }
    /// The boxes of an MPEG-4 file between two places
    func boxes(_ range: Range<Int>) -> [(name: String, inside: Range<Int>)] {
      var r: [(String, Range<Int>)] = [], at = range.lowerBound
      while at + 8 <= range.upperBound {
        var size = number(at), head = 8
        if size == 1 { size = number(at + 8, 8); head = 16 } else if size == 0 { size = range.upperBound - at }
        guard size >= head, size <= range.upperBound - at else { break }
        r.append((name(at + 4), at + head..<at + size)); at += size
      }
      return r
    }
    func box(_ path: String..., in range: Range<Int>) -> Range<Int>? { path.reduce(range) { r, name in r.flatMap { boxes($0).first { $0.name == name }?.inside } } }
  }
  private static func plain(_ url: URL) -> (Double, Int, Double, String)? {
    var file: AudioFileID?; guard AudioFileOpenURL(url as CFURL, .readPermission, 0, &file) == noErr, let file else { return nil }; defer { AudioFileClose(file) }
    var one = AudioStreamBasicDescription(), size = UInt32(MemoryLayout<AudioStreamBasicDescription>.size), seconds = 0.0, eight: UInt32 = 8
    guard AudioFileGetProperty(file, kAudioFilePropertyDataFormat, &size, &one) == noErr, one.mFormatID == kAudioFormatLinearPCM, AudioFileGetProperty(file, kAudioFilePropertyEstimatedDuration, &eight, &seconds) == noErr else { return nil }
    return (seconds, Int(one.mChannelsPerFrame), one.mSampleRate, "pcm")
  }
  /// An MPEG-4 file with one track of plain AAC
  private static func movie(_ b: Bytes) -> (Double, Int, Double, String)? {
    guard let movie = b.box("moov", in: 0..<b.all.count), b.box("mvex", in: movie) == nil, let head = b.box("mvhd", in: movie) else { return nil }
    let tracks = b.boxes(movie).filter { $0.name == "trak" }; guard tracks.count == 1, let track = tracks.first?.inside else { return nil }
    guard let kind = b.box("mdia", "hdlr", in: track), b.name(kind.lowerBound + 8) == "soun", let times = b.box("mdia", "mdhd", in: track), let table = b.box("mdia", "minf", "stbl", "stsd", in: track) else { return nil }
    guard b.number(table.lowerBound + 4) == 1, let entry = b.boxes(table.lowerBound + 8..<table.upperBound).first, entry.name == "mp4a", b.number(entry.inside.lowerBound + 8, 2) == 0,
          entry.inside.count > 28, let about = b.box("esds", in: entry.inside.lowerBound + 28..<entry.inside.upperBound) else { return nil }
    /// Ticks in a second, and how many there are
    func length(_ r: Range<Int>) -> (Int, Int) { let at = r.lowerBound; return b[at] == 1 ? (b.number(at + 20), b.number(at + 24, 8)) : (b.number(at + 12), b.number(at + 16)) }
    var (ticks, count) = length(times)
    // An edit leaves out what the encoder put before the sound and after it.
    if let edits = b.box("edts", "elst", in: track) {
      guard b.number(edits.lowerBound + 4) == 1 else { return nil }
      let long = b[edits.lowerBound] == 1; ticks = length(head).0; count = b.number(edits.lowerBound + 8, long ? 8 : 4)
      guard b.number(edits.lowerBound + (long ? 16 : 12), long ? 8 : 4) != (long ? -1 : 0xffffffff) else { return nil }
    }
    guard ticks > 0, count > 0 else { return nil }
    // Descriptors: a tag, a length in groups of seven bits, and what's inside
    var at = about.lowerBound + 4
    func enter(_ tag: Int) -> Bool { guard at < about.upperBound, b[at] == tag else { return false }; at += 1; while b[at] & 0x80 != 0, at < about.upperBound { at += 1 }; at += 1; return true }
    guard enter(3), b[at + 2] == 0 else { return nil }; at += 3
    guard enter(4), b[at] == 0x40 else { return nil }; at += 13
    guard enter(5) else { return nil }
    let bits = b.number(at, 2), rates = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350], rate = bits >> 7 & 15, channels = bits >> 3 & 15
    // Slow ones may hold more than they say here (HE-AAC).
    guard bits >> 11 == 2, rate < 6, (1...6).contains(channels) else { return nil }
    return (Double(count) / Double(ticks), channels, Double(rates[rate]), "aac")
  }
  private static func mp3(_ b: Bytes) -> (Double, Int, Double, String)? {
    var start = 0
    while b.number(start, 3) == 0x494433 {  // "ID3", with seven bits in each byte of its length
      start += 10 + (b[start + 6] << 21 | b[start + 7] << 14 | b[start + 8] << 7 | b[start + 9]) + (b[start + 5] & 0x10 != 0 ? 10 : 0)
    }
    struct Frame { let bytes: Int, samples: Int, rate: Int, bits: Int, channels: Int, info: Int }
    func frame(_ at: Int) -> Frame? {
      let h = b.number(at), version = h >> 19 & 3, bits = h >> 12 & 15, rate = h >> 10 & 3
      guard h >> 21 == 0x7ff, version != 1, h >> 17 & 3 == 1, bits != 0, bits != 15, rate != 3 else { return nil }
      let new = version == 3, mono = h >> 6 & 3 == 3
      let kilo = (new ? [0, 32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320] : [0, 8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160])[bits]
      let hertz = [44100, 48000, 32000][rate] / (new ? 1 : version == 2 ? 2 : 4), samples = new ? 1152 : 576
      return Frame(bytes: samples / 8 * kilo * 1000 / hertz + (h >> 9 & 1), samples: samples, rate: hertz, bits: kilo * 1000, channels: mono ? 1 : 2, info: at + 4 + (new ? mono ? 17 : 32 : mono ? 9 : 17))
    }
    guard let one = frame(start), let next = frame(start + one.bytes), next.rate == one.rate else { return nil }
    var seconds: Double
    if ["Xing", "Info"].contains(b.name(one.info)) {
      guard b[one.info + 7] & 1 == 1 else { return nil }
      seconds = Double(b.number(one.info + 8)) * Double(one.samples) / Double(one.rate)
    } else {
      // Without a count, the size tells, if all frames are alike. Some are looked at.
      var at = start; for _ in 0..<50 { guard at < b.all.count - 200 else { break }; guard let f = frame(at), f.bits == one.bits else { return nil }; at += f.bytes }
      let end = b.all.count - (b.number(b.all.count - 128, 3) == 0x544147 ? 128 : 0); seconds = Double(end - start) * 8 / Double(one.bits)
    }
    return (seconds, one.channels, Double(one.rate), "mp3")
  }
}

/// Sound that an app has in memory, as a file that ffmpeg can read. It lies in memory too, so nothing stays behind in the app's folder, however the app ends.
final class SoundInMemory: @unchecked Sendable {
  let url: URL
  private let file: Int32, count: Int, bytes: UnsafeMutableRawPointer
  private static let lock = NSLock()
  /// The newest first. Games make many players of one sound, often one for each time that it's heard.
  nonisolated(unsafe) private static var kept: [SoundInMemory] = []

  static func of(_ data: Data) -> SoundInMemory? {
    lock.withLock {
      var one: SoundInMemory
      if let i = kept.firstIndex(where: { $0.holds(data) }) { one = kept.remove(at: i) } else { guard let new = SoundInMemory(data) else { return nil }; one = new }
      kept.insert(one, at: 0); var room = 32 << 20, many = 0
      // Those that go here stay as long as a player needs them.
      kept = Array(kept.prefix { room -= $0.count; many += 1; return many <= 64 && room >= 0 }); return one
    }
  }
  private init?(_ data: Data) {
    guard !data.isEmpty else { return nil }
    let file = data.withUnsafeBytes { simsound_memory_file($0.baseAddress, $0.count) }; guard file >= 0 else { return nil }
    guard let bytes = mmap(nil, data.count, PROT_READ, MAP_SHARED, file, 0), bytes != MAP_FAILED else { close(file); return nil }
    self.file = file; count = data.count; self.bytes = bytes; url = URL(fileURLWithPath: "/proc/\(getpid())/fd/\(file)")
  }
  deinit { munmap(bytes, count); close(file) }
  private func holds(_ data: Data) -> Bool { data.count == count && data.withUnsafeBytes { memcmp($0.baseAddress!, bytes, count) == 0 } }
}
