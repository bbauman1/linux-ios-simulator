import CoreAudioTypes
import CoreFoundation
import Foundation

// Sound files: WAVE, AIFF, AIFF-C and Core Audio Format are read and written. MP3 and ADTS files give their packets, which a converter decodes.

public typealias AudioFileID = OpaquePointer
public enum AudioFilePermissions: Int8, Sendable { case readPermission = 1, writePermission, readWritePermission }
public struct AudioFileFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let eraseFile = Self(rawValue: 1), dontPageAlignAudioData = Self(rawValue: 2) }
public typealias AudioFile_ReadProc = @Sendable (UnsafeMutableRawPointer, Int64, UInt32, UnsafeMutableRawPointer, UnsafeMutablePointer<UInt32>) -> OSStatus
public typealias AudioFile_WriteProc = @Sendable (UnsafeMutableRawPointer, Int64, UInt32, UnsafeRawPointer, UnsafeMutablePointer<UInt32>) -> OSStatus
public typealias AudioFile_GetSizeProc = @Sendable (UnsafeMutableRawPointer) -> Int64
public typealias AudioFile_SetSizeProc = @Sendable (UnsafeMutableRawPointer, Int64) -> OSStatus
public struct AudioFramePacketTranslation: Sendable { public var mFrame: Int64 = 0, mPacket: Int64 = 0, mFrameOffsetInPacket: UInt32 = 0; public init() {}; public init(mFrame: Int64, mPacket: Int64, mFrameOffsetInPacket: UInt32) { self.mFrame = mFrame; self.mPacket = mPacket; self.mFrameOffsetInPacket = mFrameOffsetInPacket } }
public struct AudioBytePacketTranslation: Sendable { public var mByte: Int64 = 0, mPacket: Int64 = 0, mByteOffsetInPacket: UInt32 = 0, mFlags: AudioBytePacketTranslationFlags = []; public init() {}; public init(mByte: Int64, mPacket: Int64, mByteOffsetInPacket: UInt32, mFlags: AudioBytePacketTranslationFlags) { self.mByte = mByte; self.mPacket = mPacket; self.mByteOffsetInPacket = mByteOffsetInPacket; self.mFlags = mFlags } }
public struct AudioBytePacketTranslationFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let bytePacketTranslationFlag_IsEstimate = Self(rawValue: 1) }
public struct AudioFilePacketTableInfo: Sendable { public var mNumberValidFrames: Int64 = 0, mPrimingFrames: Int32 = 0, mRemainderFrames: Int32 = 0; public init() {}; public init(mNumberValidFrames: Int64, mPrimingFrames: Int32, mRemainderFrames: Int32) { self.mNumberValidFrames = mNumberValidFrames; self.mPrimingFrames = mPrimingFrames; self.mRemainderFrames = mRemainderFrames } }

final class SoundFile {
  var type: AudioFileTypeID, about: AudioStreamBasicDescription, sound: Data, offset = 0, packets: [AudioStreamPacketDescription]?, info: [String: String] = [:]
  var url: URL?, writes = false, changed = false, layout: Data?, cookie: Data?
  init(type: AudioFileTypeID, about: AudioStreamBasicDescription, sound: Data) { self.type = type; self.about = about; self.sound = sound }
  var packetSize: Int { Int(about.mBytesPerPacket) }
  var packetCount: Int { packets?.count ?? (packetSize > 0 ? sound.count / packetSize : 0) }
  var frames: Int { packetCount * Int(max(about.mFramesPerPacket, 1)) }
  var seconds: Double { about.mSampleRate > 0 ? Double(frames) / about.mSampleRate : 0 }
  static func of(_ id: AudioFileID) -> SoundFile { Unmanaged<SoundFile>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  var id: AudioFileID { OpaquePointer(Unmanaged.passRetained(self).toOpaque()) }

  // MARK: Reading

  static func read(_ all: Data) throws -> SoundFile {
    let all = Data(all), file: SoundFile?
    func tag(_ at: Int) -> String { at + 4 <= all.count ? String(decoding: all[at..<at + 4], as: UTF8.self) : "" }
    switch (tag(0), tag(8)) {
    case ("RIFF", "WAVE"), ("RF64", "WAVE"), ("BW64", "WAVE"): file = wave(all)
    case ("FORM", "AIFF"), ("FORM", "AIFC"): file = aiff(all, compressed: tag(8) == "AIFC")
    case ("caff", _): file = caf(all)
    case (_, _) where tag(4) == "ftyp": return try SoundTrack.read(all)
    default: file = frames(all)
    }
    guard let file else { throw Failure(status: kAudioFileUnsupportedFileTypeError) }
    return file
  }
  struct Failure: Error { let status: OSStatus }
  static func linear(_ rate: Double, _ channels: Int, _ bits: Int, float: Bool = false, big: Bool = false, signed: Bool = true) -> AudioStreamBasicDescription {
    let bytes = (bits + 7) / 8, frame = UInt32(bytes * channels)
    let flags = (float ? kAudioFormatFlagIsFloat : signed ? kAudioFormatFlagIsSignedInteger : 0) | (big ? kAudioFormatFlagIsBigEndian : 0) | (bits % 8 == 0 ? kAudioFormatFlagIsPacked : kAudioFormatFlagIsAlignedHigh)
    return .init(mSampleRate: rate, mFormatID: kAudioFormatLinearPCM, mFormatFlags: flags, mBytesPerPacket: frame, mFramesPerPacket: 1, mBytesPerFrame: frame, mChannelsPerFrame: UInt32(channels), mBitsPerChannel: UInt32(bits), mReserved: 0)
  }
  static func law(_ rate: Double, _ channels: Int, _ format: AudioFormatID) -> AudioStreamBasicDescription {
    .init(mSampleRate: rate, mFormatID: format, mFormatFlags: 0, mBytesPerPacket: UInt32(channels), mFramesPerPacket: 1, mBytesPerFrame: UInt32(channels), mChannelsPerFrame: UInt32(channels), mBitsPerChannel: 8, mReserved: 0)
  }
  private static func number(_ data: Data, _ at: Int, _ bytes: Int, big: Bool) -> Int {
    guard at + bytes <= data.count else { return 0 }
    return (0..<bytes).reduce(0) { $0 | Int(data[at + $1]) << (8 * (big ? bytes - 1 - $1 : $1)) }
  }
  private static let names = ["INAM": "title", "IART": "artist", "IPRD": "album", "ICMT": "comments", "ICRD": "year", "IGNR": "genre", "ITRK": "track number", "ICOP": "copyright", "ISFT": "encoding application"]
  private static func wave(_ all: Data) -> SoundFile? {
    var at = 12, about: AudioStreamBasicDescription?, info: [String: String] = [:], long: Int?
    while at + 8 <= all.count {
      let name = String(decoding: all[at..<at + 4], as: UTF8.self); var size = number(all, at + 4, 4, big: false); let body = at + 8
      if name == "ds64" { long = number(all, body + 8, 8, big: false) }
      if name == "data", size == 0xFFFF_FFFF, let long { size = long }
      size = min(size, all.count - body)
      if name == "fmt ", size >= 16 {
        var kind = number(all, body, 2, big: false); let channels = number(all, body + 2, 2, big: false), rate = Double(number(all, body + 4, 4, big: false)), bits = number(all, body + 14, 2, big: false)
        if kind == 0xFFFE, size >= 26 { kind = number(all, body + 24, 2, big: false) }
        guard channels > 0 else { return nil }
        switch kind { case 1: about = linear(rate, channels, bits, signed: bits > 8); case 3: about = linear(rate, channels, bits, float: true); case 6: about = law(rate, channels, kAudioFormatALaw); case 7: about = law(rate, channels, kAudioFormatULaw); default: return nil }
      }
      if name == "LIST", size > 4, String(decoding: all[body..<body + 4], as: UTF8.self) == "INFO" {
        var part = body + 4
        while part + 8 <= body + size { let long = min(number(all, part + 4, 4, big: false), body + size - part - 8); if let key = names[String(decoding: all[part..<part + 4], as: UTF8.self)] { info[key] = String(decoding: all[part + 8..<part + 8 + long].prefix { $0 != 0 }, as: UTF8.self) }; part += 8 + long + long % 2 }
      }
      if name == "data", let about { let file = SoundFile(type: all[0] == 0x52 && all[1] == 0x49 ? kAudioFileWAVEType : kAudioFileRF64Type, about: about, sound: Data(all[body..<body + size])); file.offset = body; file.info = info; return file }
      at = body + size + size % 2
    }
    return nil
  }
  private static func aiff(_ all: Data, compressed: Bool) -> SoundFile? {
    var at = 12, about: AudioStreamBasicDescription?, found: (Int, Int)?, info: [String: String] = [:]
    while at + 8 <= all.count {
      let name = String(decoding: all[at..<at + 4], as: UTF8.self), body = at + 8, size = min(number(all, at + 4, 4, big: true), all.count - body)
      if name == "COMM", size >= 18 {
        let channels = number(all, body, 2, big: true), bits = number(all, body + 6, 2, big: true), power = number(all, body + 8, 2, big: true), rate = Double(UInt64(bitPattern: Int64(number(all, body + 10, 8, big: true)))) * pow(2, Double(power & 0x7FFF) - 16383 - 63)
        switch compressed && size >= 22 ? String(decoding: all[body + 18..<body + 22], as: UTF8.self) : "NONE" {
        case "NONE", "twos": about = linear(rate, channels, bits, big: true)
        case "sowt": about = linear(rate, channels, bits)
        case "fl32", "FL32": about = linear(rate, channels, 32, float: true, big: true)
        case "fl64", "FL64": about = linear(rate, channels, 64, float: true, big: true)
        case "ulaw", "ULAW": about = law(rate, channels, kAudioFormatULaw)
        case "alaw", "ALAW": about = law(rate, channels, kAudioFormatALaw)
        default: return nil
        }
      }
      if name == "NAME" { info["title"] = String(decoding: all[body..<body + size], as: UTF8.self) }; if name == "AUTH" { info["artist"] = String(decoding: all[body..<body + size], as: UTF8.self) }
      if name == "SSND", size >= 8 { found = (body + 8 + number(all, body, 4, big: true), size - 8) }
      at = body + size + size % 2
    }
    guard let about, let (start, size) = found, start <= all.count else { return nil }
    let file = SoundFile(type: compressed ? kAudioFileAIFCType : kAudioFileAIFFType, about: about, sound: Data(all[start..<min(start + size, all.count)])); file.offset = start; file.info = info; return file
  }
  private static func caf(_ all: Data) -> SoundFile? {
    var at = 8, file: SoundFile?, about: AudioStreamBasicDescription?, info: [String: String] = [:], layout: Data?, cookie: Data?, table: (Int, Int)?
    while at + 12 <= all.count {
      let name = String(decoding: all[at..<at + 4], as: UTF8.self), body = at + 12; var size = number(all, at + 4, 8, big: true)
      if size < 0 || size > all.count - body { size = all.count - body }
      switch name {
      case "desc" where size >= 32:
        var one = AudioStreamBasicDescription(); one.mSampleRate = Double(bitPattern: UInt64(bitPattern: Int64(number(all, body, 8, big: true)))); one.mFormatID = UInt32(number(all, body + 8, 4, big: true)); let flags = number(all, body + 12, 4, big: true)
        one.mBytesPerPacket = UInt32(number(all, body + 16, 4, big: true)); one.mFramesPerPacket = UInt32(number(all, body + 20, 4, big: true)); one.mChannelsPerFrame = UInt32(number(all, body + 24, 4, big: true)); one.mBitsPerChannel = UInt32(number(all, body + 28, 4, big: true))
        if one.mFormatID == kAudioFormatLinearPCM { one = linear(one.mSampleRate, Int(one.mChannelsPerFrame), Int(one.mBitsPerChannel), float: flags & 1 != 0, big: flags & 2 == 0) } else { one.mFormatFlags = UInt32(flags); if one.mFramesPerPacket == 1 { one.mBytesPerFrame = one.mBytesPerPacket } }
        about = one
      case "data" where size >= 4: if let about { file = SoundFile(type: kAudioFileCAFType, about: about, sound: Data(all[body + 4..<body + size])); file?.offset = body + 4 }
      case "info" where size >= 4:
        let texts = all[body + 4..<body + size].split(separator: 0, omittingEmptySubsequences: false).map { String(decoding: $0, as: UTF8.self) }
        for i in 0..<min(number(all, body, 4, big: true), texts.count / 2) { info[texts[2 * i]] = texts[2 * i + 1] }
      case "chan": layout = CafLayout.native(Data(all[body..<body + size]))
      case "kuki": cookie = Data(all[body..<body + size])
      case "pakt" where size >= 24: table = (body, size)
      default: break
      }
      at = body + size
    }
    guard let file else { return nil }
    file.info = info; file.layout = layout; file.cookie = cookie
    if let (body, size) = table, file.about.mBytesPerPacket == 0 || file.about.mFramesPerPacket == 0 {
      var next = body + 24, start: Int64 = 0, packets: [AudioStreamPacketDescription] = []
      func varying() -> Int { var value = 0; while next < body + size { let byte = Int(all[next]); next += 1; value = value << 7 | byte & 127; if byte & 128 == 0 { break } }; return value }
      for _ in 0..<number(all, body, 8, big: true) where next < body + size {
        let bytes = file.about.mBytesPerPacket == 0 ? varying() : Int(file.about.mBytesPerPacket), frames = file.about.mFramesPerPacket == 0 ? varying() : 0
        packets.append(.init(mStartOffset: start, mVariableFramesInPacket: UInt32(frames), mDataByteSize: UInt32(bytes))); start += Int64(bytes)
      }
      file.packets = packets
    }
    return file
  }
  /// MP3 and ADTS files are frames with a header each, after any ID3 tag.
  private static func frames(_ all: Data) -> SoundFile? {
    var at = 0, packets: [AudioStreamPacketDescription] = [], about: AudioStreamBasicDescription?, type = kAudioFileMP3Type
    if all.count > 10, all.prefix(3) == Data("ID3".utf8) { at = 10 + (Int(all[6]) << 21 | Int(all[7]) << 14 | Int(all[8]) << 7 | Int(all[9])) }
    let start = at
    while at + 7 <= all.count, let (size, one, kind) = frame(all, at), at + size <= all.count {
      if about == nil { about = one; type = kind; if kind == kAudioFileMP3Type, skips(all, at, size) { at += size; continue } }
      packets.append(.init(mStartOffset: Int64(at - start), mVariableFramesInPacket: 0, mDataByteSize: UInt32(size))); at += size
    }
    guard let about, !packets.isEmpty else { return nil }
    let file = SoundFile(type: type, about: about, sound: Data(all[start..<at])); file.offset = start; file.packets = packets; return file
  }
  /// The first frame of many MP3 files only tells how long the file is.
  static func skips(_ all: Data, _ at: Int, _ size: Int) -> Bool { let head = all[at..<at + min(size, 60)]; return head.range(of: Data("Xing".utf8)) != nil || head.range(of: Data("Info".utf8)) != nil || head.range(of: Data("VBRI".utf8)) != nil }
  static func frame(_ all: Data, _ at: Int) -> (Int, AudioStreamBasicDescription, AudioFileTypeID)? {
    guard all[at] == 0xFF, all[at + 1] & 0xE0 == 0xE0 else { return nil }
    let second = Int(all[at + 1]), third = Int(all[at + 2]), fourth = Int(all[at + 3])
    var about = AudioStreamBasicDescription()
    if second & 0xF6 == 0xF0 {
      let rates = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350]; guard rates.indices.contains(third >> 2 & 15) else { return nil }
      about.mSampleRate = Double(rates[third >> 2 & 15]); about.mFormatID = kAudioFormatMPEG4AAC; about.mFormatFlags = UInt32(third >> 6 + 1); about.mFramesPerPacket = 1024; about.mChannelsPerFrame = UInt32((third & 1) << 2 | fourth >> 6)
      let size = (fourth & 3) << 11 | Int(all[at + 4]) << 3 | Int(all[at + 5]) >> 5; return size >= 7 ? (size, about, kAudioFileAAC_ADTSType) : nil
    }
    let version = second >> 3 & 3, layer = second >> 1 & 3, rateIndex = third >> 2 & 3, bitIndex = third >> 4
    guard version != 1, layer == 1, rateIndex < 3, (1...14).contains(bitIndex) else { return nil }
    let first = version == 3, rate = [44100, 48000, 32000][rateIndex] / (first ? 1 : version == 2 ? 2 : 4)
    let bits = (first ? [32, 40, 48, 56, 64, 80, 96, 112, 128, 160, 192, 224, 256, 320] : [8, 16, 24, 32, 40, 48, 56, 64, 80, 96, 112, 128, 144, 160])[bitIndex - 1] * 1000
    about.mSampleRate = Double(rate); about.mFormatID = kAudioFormatMPEGLayer3; about.mFramesPerPacket = first ? 1152 : 576; about.mChannelsPerFrame = fourth >> 6 == 3 ? 1 : 2
    return ((first ? 144 : 72) * bits / rate + third >> 1 & 1, about, kAudioFileMP3Type)
  }

  // MARK: Writing

  static func canWrite(_ type: AudioFileTypeID, _ about: AudioStreamBasicDescription) -> OSStatus {
    guard [kAudioFileWAVEType, kAudioFileAIFFType, kAudioFileAIFCType, kAudioFileCAFType, kAudioFileRF64Type].contains(type) else { return kAudioFileUnsupportedFileTypeError }
    let big = about.mFormatFlags & kAudioFormatFlagIsBigEndian != 0, float = about.mFormatFlags & kAudioFormatFlagIsFloat != 0
    if about.mFormatID == kAudioFormatLinearPCM {
      if SampleFormat(about) == nil || about.separate { return kAudioFileUnsupportedDataFormatError }
      if type == kAudioFileAIFFType, !big || float { return kAudioFileUnsupportedDataFormatError }
      if type == kAudioFileAIFCType, !big, about.mBitsPerChannel != 16 { return kAudioFileUnsupportedDataFormatError }
      if type == kAudioFileWAVEType || type == kAudioFileRF64Type, big { return kAudioFileUnsupportedDataFormatError }
      return noErr
    }
    if about.mFormatID == kAudioFormatULaw || about.mFormatID == kAudioFormatALaw { return type == kAudioFileAIFFType ? kAudioFileUnsupportedDataFormatError : noErr }
    return type == kAudioFileCAFType ? noErr : kAudioFileUnsupportedDataFormatError
  }
  private func bytes(_ value: Int, _ count: Int, big: Bool) -> Data { Data((0..<count).map { UInt8(truncatingIfNeeded: value >> (8 * (big ? count - 1 - $0 : $0))) }) }
  func encoded() -> Data {
    let channels = Int(about.mChannelsPerFrame), bits = Int(about.mBitsPerChannel), float = about.mFormatFlags & kAudioFormatFlagIsFloat != 0, linear = about.mFormatID == kAudioFormatLinearPCM
    var out = Data()
    func chunk(_ name: String, _ body: Data, big: Bool) { out += Data(name.utf8) + bytes(body.count, 4, big: big) + body; if body.count % 2 == 1 { out.append(0) } }
    switch type {
    case kAudioFileWAVEType, kAudioFileRF64Type:
      let kind = linear ? (float ? 3 : 1) : about.mFormatID == kAudioFormatALaw ? 6 : 7, many = channels > 2
      var format = bytes(many ? 0xFFFE : kind, 2, big: false) + bytes(channels, 2, big: false) + bytes(Int(about.mSampleRate), 4, big: false) + bytes(Int(about.mSampleRate) * packetSize, 4, big: false) + bytes(packetSize, 2, big: false) + bytes(packetSize / max(channels, 1) * 8, 2, big: false)
      if many { format += bytes(22, 2, big: false) + bytes(bits, 2, big: false) + bytes(0, 4, big: false) + bytes(kind, 2, big: false) + Data([0, 0, 0, 0, 0x10, 0, 0x80, 0, 0, 0xAA, 0, 0x38, 0x9B, 0x71]) }
      chunk("fmt ", format, big: false)
      if !info.isEmpty { var list = Data("INFO".utf8); for (short, long) in Self.names.sorted(by: { $0.key < $1.key }) { if let text = info[long] { let body = Data(text.utf8) + [0]; list += Data(short.utf8) + bytes(body.count, 4, big: false) + body; if body.count % 2 == 1 { list.append(0) } } }; chunk("LIST", list, big: false) }
      offset = out.count + 20; chunk("data", sound, big: false); return Data("RIFF".utf8) + bytes(out.count + 4, 4, big: false) + Data("WAVE".utf8) + out
    case kAudioFileAIFFType, kAudioFileAIFCType:
      var common = bytes(channels, 2, big: true) + bytes(frames, 4, big: true) + bytes(bits, 2, big: true)
      let rate = max(about.mSampleRate, 1), power = Int(rate.exponent); common += bytes(power + 16383, 2, big: true) + bytes(Int(bitPattern: UInt(rate.significand * pow(2, 63))), 8, big: true)
      if type == kAudioFileAIFCType { chunk("FVER", bytes(0xA280_5140, 4, big: true), big: true); common += Data((!linear ? (about.mFormatID == kAudioFormatALaw ? "alaw" : "ulaw") : float ? (bits == 64 ? "fl64" : "fl32") : about.mFormatFlags & kAudioFormatFlagIsBigEndian != 0 ? "NONE" : "sowt").utf8) + [0, 0] }
      chunk("COMM", common, big: true); if let title = info["title"] { chunk("NAME", Data(title.utf8), big: true) }; if let artist = info["artist"] { chunk("AUTH", Data(artist.utf8), big: true) }
      offset = out.count + 28; chunk("SSND", bytes(0, 8, big: true) + sound, big: true); return Data("FORM".utf8) + bytes(out.count + 4, 4, big: true) + Data((type == kAudioFileAIFCType ? "AIFC" : "AIFF").utf8) + out
    default:
      func long(_ name: String, _ body: Data) { out += Data(name.utf8) + bytes(body.count, 8, big: true) + body }
      let flags = linear ? (float ? 1 : 0) | (about.mFormatFlags & kAudioFormatFlagIsBigEndian == 0 ? 2 : 0) : Int(about.mFormatFlags)
      var body = bytes(Int(bitPattern: UInt(about.mSampleRate.bitPattern)), 8, big: true) + bytes(Int(about.mFormatID), 4, big: true) + bytes(flags, 4, big: true)
      for number in [about.mBytesPerPacket, about.mFramesPerPacket, about.mChannelsPerFrame, about.mBitsPerChannel] { body += bytes(Int(number), 4, big: true) }
      long("desc", body)
      if let layout { long("chan", CafLayout.file(layout)) }; if let cookie { long("kuki", cookie) }
      if !info.isEmpty { var text = bytes(info.count, 4, big: true); for (key, value) in info.sorted(by: { $0.key < $1.key }) { text += Data(key.utf8) + [0] + Data(value.utf8) + [0] }; long("info", text) }
      if let packets {
        var table = bytes(packets.count, 8, big: true) + bytes(frames, 8, big: true) + bytes(0, 8, big: true)
        func varying(_ value: Int) { var groups = [UInt8(value & 127)], rest = value >> 7; while rest > 0 { groups.append(UInt8(rest & 127 | 128)); rest >>= 7 }; table += Data(groups.reversed()) }
        for one in packets { if about.mBytesPerPacket == 0 { varying(Int(one.mDataByteSize)) }; if about.mFramesPerPacket == 0 { varying(Int(one.mVariableFramesInPacket)) } }
        long("pakt", table)
      }
      offset = out.count + 24; long("data", bytes(0, 4, big: true) + sound); return Data("caff".utf8) + [0, 1, 0, 0] + out
    }
  }
  func save() -> OSStatus {
    guard writes, changed, let url else { return noErr }
    do { try encoded().write(to: url); changed = false; return noErr } catch { return kAudioFilePermissionsError }
  }
}
/// A channel layout is stored with the highest byte first.
private enum CafLayout {
  private static func swapped(_ data: Data) -> Data { var out = data; for i in stride(from: 0, to: data.count - 3, by: 4) { for j in 0..<4 { out[i + j] = data[data.startIndex + i + 3 - j] } }; return out }
  static func native(_ data: Data) -> Data { swapped(data) }
  static func file(_ data: Data) -> Data { swapped(data) }
}

// MARK: Opening and closing

private func opened(_ file: SoundFile, _ url: URL, _ permissions: AudioFilePermissions, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus { file.url = url; file.writes = permissions != .readPermission; out.pointee = file.id; return noErr }
public func AudioFileOpenURL(_ url: CFURL, _ permissions: AudioFilePermissions, _ hint: AudioFileTypeID, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus {
  let url = url as URL; guard FileManager.default.fileExists(atPath: url.path) else { return kAudioFileFileNotFoundError }
  guard let data = try? Data(contentsOf: url, options: .alwaysMapped) else { return kAudioFilePermissionsError }
  do { return opened(try SoundFile.read(data), url, permissions, out) } catch { return (error as? SoundFile.Failure)?.status ?? kAudioFileUnspecifiedError }
}
public func AudioFileCreateWithURL(_ url: CFURL, _ type: AudioFileTypeID, _ format: UnsafePointer<AudioStreamBasicDescription>, _ flags: AudioFileFlags, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus {
  let url = url as URL, wrong = SoundFile.canWrite(type, format.pointee); guard wrong == noErr else { return wrong }
  if FileManager.default.fileExists(atPath: url.path), !flags.contains(.eraseFile) { return kAudioFilePermissionsError }
  let file = SoundFile(type: type, about: format.pointee, sound: Data()); if format.pointee.mBytesPerPacket == 0 { file.packets = [] }
  file.url = url; file.writes = true; file.changed = true; let status = file.save(); guard status == noErr else { return status }
  out.pointee = file.id; return noErr
}
public func AudioFileOpenWithCallbacks(_ client: UnsafeMutableRawPointer, _ read: AudioFile_ReadProc, _ write: AudioFile_WriteProc?, _ size: AudioFile_GetSizeProc, _ setSize: AudioFile_SetSizeProc?, _ hint: AudioFileTypeID, _ out: UnsafeMutablePointer<AudioFileID?>) -> OSStatus {
  let count = Int(size(client)); var data = Data(count: count), got: UInt32 = 0
  let status = data.withUnsafeMutableBytes { $0.baseAddress.map { read(client, 0, UInt32(count), $0, &got) } ?? noErr }; guard status == noErr else { return status }
  do { out.pointee = try SoundFile.read(data.prefix(Int(got))).id; return noErr } catch { return (error as? SoundFile.Failure)?.status ?? kAudioFileUnspecifiedError }
}
@discardableResult public func AudioFileClose(_ file: AudioFileID) -> OSStatus { let status = SoundFile.of(file).save(); Unmanaged<SoundFile>.fromOpaque(UnsafeRawPointer(file)).release(); return status }
@discardableResult public func AudioFileOptimize(_ file: AudioFileID) -> OSStatus { SoundFile.of(file).save() }

// MARK: Sound

public func AudioFileReadBytes(_ file: AudioFileID, _ cache: Bool, _ start: Int64, _ count: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let sound = SoundFile.of(file).sound; guard start >= 0 else { return kAudioFilePositionError }
  let many = max(0, min(Int(count.pointee), sound.count - Int(start))), short = many < Int(count.pointee); count.pointee = UInt32(many)
  if many > 0 { sound.withUnsafeBytes { out.copyMemory(from: $0.baseAddress! + Int(start), byteCount: many) } }
  return short ? kAudioFileEndOfFileError : noErr
}
public func AudioFileWriteBytes(_ file: AudioFileID, _ cache: Bool, _ start: Int64, _ count: UnsafeMutablePointer<UInt32>, _ from: UnsafeRawPointer) -> OSStatus {
  let file = SoundFile.of(file), start = Int(start), end = start + Int(count.pointee); guard file.writes else { return kAudioFilePermissionsError }; guard start >= 0 else { return kAudioFilePositionError }
  if file.sound.count < end { file.sound.count = end }
  file.sound.withUnsafeMutableBytes { if let to = $0.baseAddress { (to + start).copyMemory(from: from, byteCount: end - start) } }; file.changed = true; return noErr
}
public func AudioFileReadPacketData(_ file: AudioFileID, _ cache: Bool, _ bytes: UnsafeMutablePointer<UInt32>, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?, _ start: Int64, _ packets: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer?) -> OSStatus {
  let sound = SoundFile.of(file), start = Int(start); guard start >= 0 else { return kAudioFileInvalidPacketOffsetError }
  var many = max(0, min(Int(packets.pointee), sound.packetCount - start)), from = 0, size = 0
  if let table = sound.packets {
    from = many > 0 ? Int(table[start].mStartOffset) : 0; var taken = 0
    while taken < many { let one = table[start + taken]; if size + Int(one.mDataByteSize) > Int(bytes.pointee) { break }; descriptions?[taken] = .init(mStartOffset: Int64(size), mVariableFramesInPacket: one.mVariableFramesInPacket, mDataByteSize: one.mDataByteSize); size += Int(one.mDataByteSize); taken += 1 }
    many = taken
  } else {
    guard sound.packetSize > 0 else { return kAudioFileInvalidFileError }
    many = min(many, Int(bytes.pointee) / sound.packetSize); from = start * sound.packetSize; size = many * sound.packetSize
    if let descriptions { for i in 0..<many { descriptions[i] = .init(mStartOffset: Int64(i * sound.packetSize), mVariableFramesInPacket: 0, mDataByteSize: UInt32(sound.packetSize)) } }
  }
  if size > 0, let out { sound.sound.withUnsafeBytes { out.copyMemory(from: $0.baseAddress! + from, byteCount: size) } }
  let ended = start + many >= sound.packetCount && many < Int(packets.pointee); bytes.pointee = UInt32(size); packets.pointee = UInt32(many)
  return ended ? kAudioFileEndOfFileError : noErr
}
/// The old function takes no limit for the bytes. It trusts the caller to have room for the packets.
public func AudioFileReadPackets(_ file: AudioFileID, _ cache: Bool, _ bytes: UnsafeMutablePointer<UInt32>, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?, _ start: Int64, _ packets: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer?) -> OSStatus {
  bytes.pointee = .max; return AudioFileReadPacketData(file, cache, bytes, descriptions, start, packets, out)
}
public func AudioFileWritePackets(_ file: AudioFileID, _ cache: Bool, _ bytes: UInt32, _ descriptions: UnsafePointer<AudioStreamPacketDescription>?, _ start: Int64, _ packets: UnsafeMutablePointer<UInt32>, _ from: UnsafeRawPointer) -> OSStatus {
  let sound = SoundFile.of(file); guard sound.writes else { return kAudioFilePermissionsError }
  if sound.packets == nil { var bytes = min(bytes, packets.pointee * UInt32(sound.packetSize)); return AudioFileWriteBytes(file, cache, start * Int64(sound.packetSize), &bytes, from) }
  guard let descriptions else { return kAudioFileUnspecifiedError }; guard Int(start) == sound.packetCount else { return kAudioFileInvalidPacketOffsetError }
  for i in 0..<Int(packets.pointee) {
    let one = descriptions[i]; sound.packets!.append(.init(mStartOffset: Int64(sound.sound.count), mVariableFramesInPacket: one.mVariableFramesInPacket, mDataByteSize: one.mDataByteSize))
    sound.sound.append(from.assumingMemoryBound(to: UInt8.self) + Int(one.mStartOffset), count: Int(one.mDataByteSize))
  }
  sound.changed = true; return noErr
}

// MARK: Properties

public func AudioFileGetPropertyInfo(_ file: AudioFileID, _ id: AudioFilePropertyID, _ size: UnsafeMutablePointer<UInt32>?, _ writable: UnsafeMutablePointer<UInt32>?) -> OSStatus {
  let sound = SoundFile.of(file); let bytes: Int
  switch id {
  case kAudioFilePropertyDataFormat: bytes = 40
  case kAudioFilePropertyFormatList: bytes = MemoryLayout<AudioFormatListItem>.stride
  case kAudioFilePropertyAudioDataByteCount, kAudioFilePropertyAudioDataPacketCount, kAudioFilePropertyDataOffset, kAudioFilePropertyEstimatedDuration, kAudioFilePropertyReserveDuration, kAudioFilePropertyInfoDictionary: bytes = 8
  case kAudioFilePropertyFileFormat, kAudioFilePropertyIsOptimized, kAudioFilePropertyMaximumPacketSize, kAudioFilePropertyPacketSizeUpperBound, kAudioFilePropertyBitRate, kAudioFilePropertyDeferSizeUpdates, kAudioFilePropertyRestrictsRandomAccess, kAudioFilePropertySourceBitDepth: bytes = 4
  case kAudioFilePropertyChannelLayout where sound.layout != nil: bytes = sound.layout!.count
  case kAudioFilePropertyMagicCookieData where sound.cookie != nil: bytes = sound.cookie!.count
  case kAudioFilePropertyPacketTableInfo where sound.packets != nil: bytes = MemoryLayout<AudioFilePacketTableInfo>.size
  case kAudioFilePropertyPacketToFrame, kAudioFilePropertyFrameToPacket, kAudioFilePropertyPacketToByte, kAudioFilePropertyByteToPacket: bytes = 24
  default: size?.pointee = 0; writable?.pointee = 0; return kAudioFileUnsupportedPropertyError
  }
  size?.pointee = UInt32(bytes); writable?.pointee = sound.writes && [kAudioFilePropertyChannelLayout, kAudioFilePropertyMagicCookieData, kAudioFilePropertyInfoDictionary, kAudioFilePropertyReserveDuration, kAudioFilePropertyDeferSizeUpdates, kAudioFilePropertyDataFormat].contains(id) ? 1 : 0; return noErr
}
public func AudioFileGetProperty(_ file: AudioFileID, _ id: AudioFilePropertyID, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let sound = SoundFile.of(file), bad = kAudioFileBadPropertySizeError, frames = Int64(max(sound.about.mFramesPerPacket, 1))
  switch id {
  case kAudioFilePropertyFileFormat: return give(sound.type, size, out, bad)
  case kAudioFilePropertyDataFormat: return give(sound.about, size, out, bad)
  case kAudioFilePropertyFormatList: return give(AudioFormatListItem(mASBD: sound.about, mChannelLayoutTag: sound.about.mChannelsPerFrame == 1 ? kAudioChannelLayoutTag_Mono : sound.about.mChannelsPerFrame == 2 ? kAudioChannelLayoutTag_Stereo : 0), size, out, bad)
  case kAudioFilePropertyAudioDataByteCount: return give(UInt64(sound.sound.count), size, out, bad)
  case kAudioFilePropertyAudioDataPacketCount: return give(UInt64(sound.packetCount), size, out, bad)
  case kAudioFilePropertyMaximumPacketSize, kAudioFilePropertyPacketSizeUpperBound: return give(sound.packets.map { $0.map(\.mDataByteSize).max() ?? 0 } ?? sound.about.mBytesPerPacket, size, out, bad)
  case kAudioFilePropertyDataOffset: return give(Int64(sound.offset), size, out, bad)
  case kAudioFilePropertyEstimatedDuration: return give(sound.seconds, size, out, bad)
  case kAudioFilePropertyBitRate: return give(UInt32(sound.seconds > 0 ? (Double(sound.sound.count) * 8 / sound.seconds).rounded() : 0), size, out, bad)
  case kAudioFilePropertyIsOptimized: return give(UInt32(1), size, out, bad)
  case kAudioFilePropertyDeferSizeUpdates, kAudioFilePropertyRestrictsRandomAccess: return give(UInt32(0), size, out, bad)
  case kAudioFilePropertySourceBitDepth: return give(Int32(sound.about.mBitsPerChannel), size, out, bad)
  case kAudioFilePropertyReserveDuration: return give(0.0, size, out, bad)
  case kAudioFilePropertyChannelLayout: return sound.layout.map { give($0, size, out, bad) } ?? kAudioFileUnsupportedPropertyError
  case kAudioFilePropertyMagicCookieData: return sound.cookie.map { give($0, size, out, bad) } ?? kAudioFileUnsupportedPropertyError
  case kAudioFilePropertyInfoDictionary:
    var all = sound.info; if all["approximate duration in seconds"] == nil { all["approximate duration in seconds"] = String((sound.seconds * 1000).rounded() / 1000) }
    let made = NSMutableDictionary(); for (key, value) in all { made.setObject(value as NSString, forKey: key as NSString) }
    return give(Unmanaged<CFDictionary>.passRetained(made), size, out, bad)
  case kAudioFilePropertyPacketTableInfo: return sound.packets == nil ? kAudioFileUnsupportedPropertyError : give(AudioFilePacketTableInfo(mNumberValidFrames: Int64(sound.frames), mPrimingFrames: 0, mRemainderFrames: 0), size, out, bad)
  case kAudioFilePropertyPacketToFrame, kAudioFilePropertyFrameToPacket:
    var one = out.load(as: AudioFramePacketTranslation.self)
    if id == kAudioFilePropertyPacketToFrame { one.mFrame = one.mPacket * frames } else { one.mPacket = one.mFrame / frames; one.mFrameOffsetInPacket = UInt32(one.mFrame % frames) }
    return give(one, size, out, bad)
  case kAudioFilePropertyPacketToByte, kAudioFilePropertyByteToPacket:
    var one = out.load(as: AudioBytePacketTranslation.self); let forward = id == kAudioFilePropertyPacketToByte
    if let table = sound.packets {
      if forward { guard table.indices.contains(Int(one.mPacket)) else { return kAudioFileInvalidPacketOffsetError }; one.mByte = table[Int(one.mPacket)].mStartOffset }
      else { let at = max(0, (table.firstIndex { $0.mStartOffset > one.mByte } ?? table.count) - 1); one.mPacket = Int64(at); one.mByteOffsetInPacket = table.isEmpty ? 0 : UInt32(one.mByte - table[at].mStartOffset) }
    } else if forward { one.mByte = one.mPacket * Int64(sound.packetSize) } else { one.mPacket = one.mByte / Int64(max(sound.packetSize, 1)); one.mByteOffsetInPacket = UInt32(one.mByte % Int64(max(sound.packetSize, 1))) }
    one.mFlags = []; return give(one, size, out, bad)
  default: return kAudioFileUnsupportedPropertyError
  }
}
public func AudioFileSetProperty(_ file: AudioFileID, _ id: AudioFilePropertyID, _ size: UInt32, _ data: UnsafeRawPointer) -> OSStatus {
  let sound = SoundFile.of(file); guard sound.writes else { return kAudioFilePermissionsError }
  switch id {
  case kAudioFilePropertyChannelLayout: sound.layout = Data(bytes: data, count: Int(size))
  case kAudioFilePropertyMagicCookieData: sound.cookie = Data(bytes: data, count: Int(size))
  case kAudioFilePropertyInfoDictionary:
    let all = Unmanaged<AnyObject>.fromOpaque(data.load(as: UnsafeRawPointer.self)).takeUnretainedValue() as? NSDictionary
    sound.info = [:]; all?.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { sound.info[key] = value as? String ?? "\(value)" } }
  case kAudioFilePropertyDataFormat: guard sound.sound.isEmpty else { return kAudioFileOperationNotSupportedError }; let new = data.load(as: AudioStreamBasicDescription.self), wrong = SoundFile.canWrite(sound.type, new); guard wrong == noErr else { return wrong }; sound.about = new
  case kAudioFilePropertyReserveDuration, kAudioFilePropertyDeferSizeUpdates: return noErr
  default: return kAudioFileUnsupportedPropertyError
  }
  sound.changed = true; return noErr
}
