import CoreAudioTypes
import Foundation

/// The sound in an MPEG-4 file: where its packets are, from the table in `moov`. AAC and Apple Lossless.
struct SoundTrack {
  var about = AudioStreamBasicDescription(), cookie: Data?, packets: [(offset: Int, size: Int)] = []
  private static let wrong = SoundFile.Failure(status: kAudioFileInvalidFileError)

  /// The boxes in a range of a file: a length, four letters and what's inside. The last one may not be whole yet.
  static func boxes(_ b: Data, _ range: Range<Int>) -> [(name: String, head: Int, range: Range<Int>)] {
    var at = range.lowerBound, all: [(String, Int, Range<Int>)] = []
    while at + 8 <= range.upperBound {
      var size = number(b, at), head = 8
      if size == 1 { guard at + 16 <= range.upperBound else { break }; size = number(b, at + 8, 8); head = 16 } else if size == 0 { size = range.upperBound - at }
      guard size >= head, size < Int.max / 2 else { break }; all.append((String(decoding: b[at + 4..<at + 8], as: UTF8.self), at + head, at..<at + size)); at += size
    }
    return all
  }
  private static func number(_ b: Data, _ at: Int, _ count: Int = 4) -> Int { (0..<count).reduce(0) { $0 &<< 8 | Int(b[at + $1]) } }
  /// What's inside the box that a path leads to
  private static func box(_ b: Data, _ path: [String], in range: Range<Int>) -> Range<Int>? {
    path.reduce(range) { r, name in r.flatMap { r in boxes(b, r).first { $0.name == name && $0.range.upperBound <= r.upperBound } }.map { $0.head..<$0.range.upperBound } }
  }

  static func kind(_ b: Data) -> AudioFileTypeID? {
    guard b.count >= 12, b[4..<8] == Data("ftyp".utf8) else { return nil }
    return switch String(decoding: b[8..<12], as: UTF8.self) { case "M4A ": kAudioFileM4AType; case "M4B ": kAudioFileM4BType; case "3gp4", "3gp5", "3gp6": kAudioFile3GPType; default: kAudioFileMPEG4Type }
  }

  /// `movie` is the inside of `moov`.
  init(_ b: Data, movie: Range<Int>) throws {
    typealias T = SoundTrack
    for track in T.boxes(b, movie) where track.name == "trak" && track.range.upperBound <= movie.upperBound {
      let inside = track.head..<track.range.upperBound
      guard let kind = T.box(b, ["mdia", "hdlr"], in: inside), kind.count >= 12, b[kind.lowerBound + 8..<kind.lowerBound + 12] == Data("soun".utf8), let table = T.box(b, ["mdia", "minf", "stbl"], in: inside) else { continue }
      func list(_ name: String, _ width: Int, head: Int = 8) throws -> (at: Int, count: Int)? {
        guard let box = T.box(b, [name], in: table) else { return nil }; guard box.count >= head else { throw T.wrong }
        let count = T.number(b, box.lowerBound + head - 4); guard count <= (box.count - head) / max(width, 1) || width == 0 else { throw T.wrong }; return (box.lowerBound + head, count)
      }
      guard let entries = T.box(b, ["stsd"], in: table), entries.count > 8, let entry = T.boxes(b, entries.lowerBound + 8..<entries.upperBound).first, entry.range.upperBound <= entries.upperBound, entry.range.count >= 36 else { throw T.wrong }
      let e = entry.head; about.mChannelsPerFrame = UInt32(T.number(b, e + 16, 2)); about.mSampleRate = Double(T.number(b, e + 24, 2))
      // QuickTime's newer entries are longer.
      let more = e + 28 + [0, 16, 36][min(2, T.number(b, e + 8, 2))]; guard more <= entry.range.upperBound else { throw T.wrong }
      switch entry.name {
      case "mp4a":
        guard let box = T.box(b, ["esds"], in: more..<entry.range.upperBound) ?? T.box(b, ["wave", "esds"], in: more..<entry.range.upperBound), box.count > 4 else { throw T.wrong }
        about.mFormatID = kAudioFormatMPEG4AAC; about.mFramesPerPacket = 1024; cookie = Data(b[box.lowerBound + 4..<box.upperBound])
        if let (rate, channels) = T.config(cookie!) { about.mSampleRate = rate; if channels > 0 { about.mChannelsPerFrame = channels } }
      case "alac":
        guard let box = T.box(b, ["alac"], in: more..<entry.range.upperBound), box.count >= 28 else { throw T.wrong }
        let c = Data(b[box.lowerBound + 4..<box.upperBound]); cookie = c; about.mFormatID = kAudioFormatAppleLossless
        about.mFramesPerPacket = UInt32(T.number(c, 0)); about.mChannelsPerFrame = UInt32(c[9]); about.mSampleRate = Double(T.number(c, 20)); about.mFormatFlags = .init([16: 1, 20: 2, 24: 3, 32: 4][Int(c[5])] ?? 0)
      default: throw SoundFile.Failure(status: kAudioFileUnsupportedDataFormatError)
      }
      guard let sizes = try list("stsz", 0, head: 12), let groups = try list("stsc", 12) else { throw T.wrong }
      let same = T.number(b, sizes.at - 8), wide = try list("co64", 8); guard let chunks = try wide ?? list("stco", 4) else { throw T.wrong }
      guard let whole = T.box(b, ["stsz"], in: table), same > 0 ? sizes.count < 1 << 28 : sizes.count <= (whole.count - 12) / 4 else { throw T.wrong }
      packets.reserveCapacity(sizes.count); var group = 0, one = 0
      for chunk in 0..<chunks.count {
        while group + 1 < groups.count, T.number(b, groups.at + 12 * (group + 1)) <= chunk + 1 { group += 1 }
        guard group < groups.count else { break }
        var at = wide != nil ? T.number(b, chunks.at + 8 * chunk, 8) : T.number(b, chunks.at + 4 * chunk)
        for _ in 0..<T.number(b, groups.at + 12 * group + 4) where one < sizes.count {
          let size = same > 0 ? same : T.number(b, sizes.at + 4 * one); guard at >= 0, at < 1 << 48 else { throw T.wrong }
          packets.append((at, size)); at += size; one += 1
        }
      }
      return
    }
    throw SoundFile.Failure(status: kAudioFileUnsupportedFileTypeError)
  }

  /// Rate and channels from the description in an MPEG-4 cookie
  private static func config(_ c: Data) -> (Double, UInt32)? {
    var at = 0
    func enter(_ tag: UInt8) -> Bool { guard at < c.count, c[at] == tag else { return false }; at += 1; while at < c.count, c[at] & 0x80 != 0 { at += 1 }; at += 1; return true }
    guard enter(3), at + 3 <= c.count else { return nil }; let flags = c[at + 2]; at += 3; if flags & 0x80 != 0 { at += 2 }; if flags & 0x40 != 0, at < c.count { at += 1 + Int(c[at]) }; if flags & 0x20 != 0 { at += 2 }
    guard enter(4) else { return nil }; at += 13; guard enter(5), at + 2 <= c.count else { return nil }
    let bits = number(c, at, 2), rates = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350], rate = bits >> 7 & 15, channels = bits >> 3 & 15
    guard bits >> 11 != 31, rate < rates.count else { return nil }; return (Double(rates[rate]), channels == 7 ? 8 : UInt32(channels))
  }

  /// A whole file
  static func read(_ all: Data) throws -> SoundFile {
    guard let movie = boxes(all, 0..<all.count).first(where: { $0.name == "moov" && $0.range.upperBound <= all.count }) else { throw wrong }
    let track = try SoundTrack(all, movie: movie.head..<movie.range.upperBound); var sound = Data(), packets: [AudioStreamPacketDescription] = []
    for one in track.packets {
      guard one.offset + one.size <= all.count else { break }
      packets.append(.init(mStartOffset: Int64(sound.count), mVariableFramesInPacket: 0, mDataByteSize: UInt32(one.size))); sound.append(all[one.offset..<one.offset + one.size])
    }
    let file = SoundFile(type: kind(all) ?? kAudioFileMPEG4Type, about: track.about, sound: sound); file.packets = packets; file.cookie = track.cookie; file.offset = track.packets.first?.offset ?? 0; return file
  }
}
