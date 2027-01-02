import CoreAudioTypes
import Foundation

// A sound file that arrives bit by bit, as in internet radio. Hands out its format, then its packets as soon as they are whole.
// WAVE, AIFF, AIFF-C and Core Audio Format with packets of one size, MP3, ADTS, and MPEG-4 whose table comes before the sound.

public typealias AudioFileStreamID = OpaquePointer
public typealias AudioFileStreamPropertyID = UInt32
public typealias AudioFileStream_PropertyListenerProc = @Sendable (UnsafeMutableRawPointer, AudioFileStreamID, AudioFileStreamPropertyID, UnsafeMutablePointer<AudioFileStreamPropertyFlags>) -> Void
public typealias AudioFileStream_PacketsProc = @Sendable (UnsafeMutableRawPointer, UInt32, UInt32, UnsafeRawPointer, UnsafeMutablePointer<AudioStreamPacketDescription>?) -> Void

public let kAudioFileStreamProperty_ReadyToProducePackets: AudioFileStreamPropertyID = 0x72656479  // 'redy'
public let kAudioFileStreamProperty_FileFormat = kAudioFilePropertyFileFormat, kAudioFileStreamProperty_DataFormat = kAudioFilePropertyDataFormat, kAudioFileStreamProperty_FormatList = kAudioFilePropertyFormatList
public let kAudioFileStreamProperty_MagicCookieData = kAudioFilePropertyMagicCookieData, kAudioFileStreamProperty_AudioDataByteCount = kAudioFilePropertyAudioDataByteCount
public let kAudioFileStreamProperty_AudioDataPacketCount = kAudioFilePropertyAudioDataPacketCount, kAudioFileStreamProperty_MaximumPacketSize = kAudioFilePropertyMaximumPacketSize
public let kAudioFileStreamProperty_DataOffset = kAudioFilePropertyDataOffset, kAudioFileStreamProperty_ChannelLayout = kAudioFilePropertyChannelLayout, kAudioFileStreamProperty_PacketTableInfo = kAudioFilePropertyPacketTableInfo
public let kAudioFileStreamProperty_PacketToFrame = kAudioFilePropertyPacketToFrame, kAudioFileStreamProperty_FrameToPacket = kAudioFilePropertyFrameToPacket
public let kAudioFileStreamProperty_PacketToByte = kAudioFilePropertyPacketToByte, kAudioFileStreamProperty_ByteToPacket = kAudioFilePropertyByteToPacket
public let kAudioFileStreamProperty_PacketSizeUpperBound = kAudioFilePropertyPacketSizeUpperBound, kAudioFileStreamProperty_BitRate = kAudioFilePropertyBitRate
public let kAudioFileStreamProperty_InfoDictionary = kAudioFilePropertyInfoDictionary, kAudioFileStreamProperty_RestrictsRandomAccess = kAudioFilePropertyRestrictsRandomAccess
public let kAudioFileStreamProperty_AverageBytesPerPacket: AudioFileStreamPropertyID = 0x61627070  // 'abpp'
public let kAudioFileStreamProperty_PacketToRollDistance: AudioFileStreamPropertyID = 0x706B726C  // 'pkrl'
public let kAudioFileStreamProperty_PreviousIndependentPacket: AudioFileStreamPropertyID = 0x70696E64  // 'pind'
public let kAudioFileStreamProperty_NextIndependentPacket: AudioFileStreamPropertyID = 0x6E696E64  // 'nind'
public let kAudioFileStreamProperty_PacketToDependencyInfo: AudioFileStreamPropertyID = 0x706B6470  // 'pkdp'

private final class Arriving {
  let user: UnsafeMutableRawPointer, told: AudioFileStream_PropertyListenerProc, give: AudioFileStream_PacketsProc
  /// What came and wasn't handed out yet
  var rest = Data(), broken: OSStatus?
  /// The format, once the beginning of the file is there. It holds no sound.
  var file: SoundFile?
  /// Bytes and packets of the whole file, if it says so
  var bytes: Int?, packets: Int?
  /// Where each packet begins that was seen, as far as they came without a gap, and which packet comes next
  var starts: [Int64] = [0], next: Int64 = 0, largest: UInt32 = 0, isLost = false
  /// An MPEG-4 file says where its packets are, and other things may lie between them. `place` is where `rest` begins in the file.
  var table: [(offset: Int, size: Int)]?, place = 0
  init(_ user: UnsafeMutableRawPointer, _ told: @escaping AudioFileStream_PropertyListenerProc, _ give: @escaping AudioFileStream_PacketsProc) { self.user = user; self.told = told; self.give = give }
  static func of(_ id: AudioFileStreamID) -> Arriving { Unmanaged<Arriving>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  var id: AudioFileStreamID { OpaquePointer(Unmanaged.passUnretained(self).toOpaque()) }
  var size: Int { file?.packetSize ?? 0 }
  var average: Double { size > 0 ? Double(size) : starts.count > 1 ? Double(starts.last!) / Double(starts.count - 1) : 0 }

  private func number(_ at: Int, _ count: Int, big: Bool) -> Int { (0..<count).reduce(0) { $0 | Int(rest[at + $1]) << (8 * (big ? count - 1 - $1 : $1)) } }
  /// Where the sound begins and how long it is. Nil when more has to come first.
  private func beginning() throws -> (Int, Int?)? {
    guard rest.count >= 12 else { return nil }
    let tag = { (at: Int) in String(decoding: self.rest[at..<at + 4], as: UTF8.self) }
    let wanted: String, big: Bool; var at = 12, long: Int?
    switch tag(0) {
    case "RIFF", "RF64", "BW64": (wanted, big) = ("data", false)
    case "FORM": (wanted, big) = ("SSND", true)
    case "caff":
      at = 8
      while at + 12 <= rest.count {
        let size = number(at + 4, 8, big: true); if tag(at) == "data" { return at + 16 <= rest.count ? (at + 16, size < 4 ? nil : size - 4) : nil }
        guard size >= 0 else { throw SoundFile.Failure(status: kAudioFileStreamError_InvalidFile) }; at += 12 + size
      }
      return nil
    default: return try frames()
    }
    while at + 8 <= rest.count {
      let size = number(at + 4, 4, big: big)
      if tag(at) == "ds64", at + 24 <= rest.count { long = number(at + 16, 8, big: false) }
      if tag(at) == wanted {
        if wanted == "data" { return (at + 8, size == 0xFFFF_FFFF || size == 0 ? long : size) }
        guard at + 16 <= rest.count else { return nil }; let skip = number(at + 8, 4, big: true); return at + 16 + skip <= rest.count ? (at + 16 + skip, size - 8 - skip) : nil
      }
      at += 8 + size + size % 2
    }
    return nil
  }
  private func frames() throws -> (Int, Int?)? {
    var at = 0
    if rest.prefix(3) == Data("ID3".utf8) { at = 10 + (Int(rest[6]) << 21 | Int(rest[7]) << 14 | Int(rest[8]) << 7 | Int(rest[9])) }
    guard at < rest.count, let found = try sync(at) else { return nil }
    guard let (size, _, kind) = SoundFile.frame(rest, found), found + size + 7 <= rest.count else { return nil }
    guard kind == kAudioFileMP3Type, SoundFile.skips(rest, found, size) else { return (found, nil) }
    // The first frame of many MP3 files says how many follow.
    if let mark = rest[found..<found + min(size, 60)].range(of: Data("Xing".utf8)) ?? rest[found..<found + min(size, 60)].range(of: Data("Info".utf8)), mark.upperBound + 12 <= rest.count {
      let has = number(mark.upperBound, 4, big: true); var at = mark.upperBound + 4
      if has & 1 != 0 { packets = number(at, 4, big: true); at += 4 }; if has & 2 != 0 { bytes = number(at, 4, big: true) - size }
    }
    return (found + size, bytes)
  }
  /// The next place where one frame follows another. Nil when more has to come first.
  private func sync(_ from: Int) throws -> Int? {
    var at = from
    while at + 7 <= rest.count {
      if let (size, _, kind) = SoundFile.frame(rest, at) {
        if at + size + 7 > rest.count { return nil }
        if SoundFile.frame(rest, at + size)?.2 == kind { return at }
      }
      at += 1
      if at - from > 1 << 17 { throw SoundFile.Failure(status: file == nil ? kAudioFileStreamError_UnsupportedFileType : kAudioFileStreamError_InvalidFile) }
    }
    return nil
  }

  private func movie(_ kind: AudioFileTypeID) throws -> (SoundFile, Int, Int?)? {
    for box in SoundTrack.boxes(rest, 0..<rest.count) {
      if box.name == "mdat" { throw SoundFile.Failure(status: kAudioFileStreamError_NotOptimized) }
      guard box.range.upperBound <= rest.count else { return nil }; guard box.name == "moov" else { continue }
      let track = try SoundTrack(rest, movie: box.head..<box.range.upperBound); guard let first = track.packets.first, !track.about.mSampleRate.isZero else { throw SoundFile.Failure(status: kAudioFileStreamError_InvalidFile) }
      let found = SoundFile(type: kind, about: track.about, sound: Data()); found.packets = []; found.cookie = track.cookie
      guard first.offset >= box.range.upperBound else { throw SoundFile.Failure(status: kAudioFileStreamError_NotOptimized) }
      guard first.offset <= rest.count else { return nil }
      table = track.packets; packets = track.packets.count; largest = UInt32(track.packets.map(\.size).max()!); place = first.offset
      starts = track.packets.map { Int64($0.offset - first.offset) } + [Int64(track.packets.last!.offset + track.packets.last!.size - first.offset)]
      return (found, first.offset, track.packets.reduce(0) { $0 + $1.size })
    }
    return nil
  }
  private func tell(_ property: AudioFileStreamPropertyID) { var flags = AudioFileStreamPropertyFlags(rawValue: 0); told(user, id, property, &flags) }
  private func open() throws -> Bool {
    let found: SoundFile, start: Int, length: Int?
    if let kind = SoundTrack.kind(rest) {
      guard let all = try movie(kind) else { return false }; (found, start, length) = all
    } else if let all = try beginning() { (start, length) = all; if ["RIFF", "RF64", "BW64", "FORM", "caff"].contains(String(decoding: rest[0..<4], as: UTF8.self)) {
      guard let read = try? SoundFile.read(Data(rest[0..<start])) else { throw SoundFile.Failure(status: kAudioFileStreamError_UnsupportedDataFormat) }
      found = read; found.sound = Data()
    } else if let (_, about, kind) = SoundFile.frame(rest, start) { found = SoundFile(type: kind, about: about, sound: Data()); found.packets = [] }
    else { throw SoundFile.Failure(status: kAudioFileStreamError_InvalidFile) } } else { return false }
    guard found.packets != nil || found.packetSize > 0 else { throw SoundFile.Failure(status: kAudioFileStreamError_NotOptimized) }   // sizes of packets that stand behind them
    found.offset = start; file = found; bytes = length; if found.packetSize > 0, let length { packets = length / found.packetSize }
    rest = Data(rest[start...])
    for one in [kAudioFileStreamProperty_FileFormat, kAudioFileStreamProperty_DataFormat, kAudioFileStreamProperty_FormatList, kAudioFileStreamProperty_DataOffset] { tell(one) }
    if bytes != nil { tell(kAudioFileStreamProperty_AudioDataByteCount) }; if packets != nil { tell(kAudioFileStreamProperty_AudioDataPacketCount) }
    if found.cookie != nil { tell(kAudioFileStreamProperty_MagicCookieData) }; if found.layout != nil { tell(kAudioFileStreamProperty_ChannelLayout) }
    tell(kAudioFileStreamProperty_ReadyToProducePackets); return true
  }

  func take(_ data: UnsafeRawBufferPointer, _ flags: AudioFileStreamParseFlags) -> OSStatus {
    if let broken { return broken }
    if flags.contains(.discontinuity), file != nil { rest = Data(); isLost = size == 0 }
    rest.append(contentsOf: data)
    do {
      if file == nil, try !open() { return noErr }
      if size > 0 {
        let left = packets.map { max(0, $0 - Int(next)) } ?? .max, count = min(rest.count / size, left); guard count > 0 else { if left == 0 { rest = Data() }; return noErr }
        let part = Data(rest.prefix(count * size)); rest = Data(rest[(count * size)...]); next += Int64(count)
        part.withUnsafeBytes { give(user, UInt32(part.count), UInt32(count), $0.baseAddress!, nil) }; return noErr
      }
      if let table {
        var part = Data(), whole: [AudioStreamPacketDescription] = [], used = 0
        while next < table.count, case let one = table[Int(next)], one.offset + one.size <= place + rest.count {
          guard one.offset >= place else { next += 1; continue }
          whole.append(.init(mStartOffset: Int64(part.count), mVariableFramesInPacket: 0, mDataByteSize: UInt32(one.size))); part.append(rest[one.offset - place..<one.offset - place + one.size]); used = one.offset - place + one.size; next += 1
        }
        if next >= table.count { used = rest.count }
        rest = Data(rest[used...]); place += used; guard !whole.isEmpty else { return noErr }
        part.withUnsafeBytes { bytes in whole.withUnsafeMutableBufferPointer { give(user, UInt32(part.count), UInt32($0.count), bytes.baseAddress!, $0.baseAddress) } }; return noErr
      }
      var at = 0, whole: [AudioStreamPacketDescription] = [], from = 0
      while true {
        if isLost { guard let found = try sync(at) else { break }; if whole.isEmpty { from = found }; at = found; isLost = false }
        guard at + 7 <= rest.count else { break }
        guard let (size, _, kind) = SoundFile.frame(rest, at), kind == file!.type else {
          if at + 128 <= rest.count || rest[at] != 0x54 { isLost = true; if !whole.isEmpty { break }; continue }   // not the TAG at the end of old files
          break
        }
        guard at + size <= rest.count else { break }
        whole.append(.init(mStartOffset: Int64(at - from), mVariableFramesInPacket: 0, mDataByteSize: UInt32(size))); at += size
        largest = max(largest, UInt32(size)); if Int(next) == starts.count - 1 { starts.append(starts.last! + Int64(size)) }; next += 1
      }
      guard !whole.isEmpty else { return noErr }
      let part = Data(rest[from..<at]); rest = Data(rest[at...])
      part.withUnsafeBytes { bytes in whole.withUnsafeMutableBufferPointer { give(user, UInt32(part.count), UInt32($0.count), bytes.baseAddress!, $0.baseAddress) } }
      return isLost ? take(UnsafeRawBufferPointer(start: nil, count: 0), []) : noErr
    } catch { broken = (error as? SoundFile.Failure)?.status ?? kAudioFileStreamError_UnspecifiedError; return broken! }
  }
  /// The next bytes will be those of another packet. Returns where they are, and whether that is a guess.
  func seek(_ packet: Int64) -> (Int64, Bool) {
    rest = Data(); next = packet; if let table, packet < table.count { place = table[Int(packet)].offset }; if size > 0 { return (packet * Int64(size), false) }
    if packet < starts.count { return (starts[Int(packet)], false) }
    isLost = true
    let each = bytes.flatMap { all in packets.map { $0 > 0 ? Double(all) / Double($0) : average } } ?? average; return (Int64(Double(packet) * each), true)
  }
}

public func AudioFileStreamOpen(_ user: UnsafeMutableRawPointer?, _ told: @escaping AudioFileStream_PropertyListenerProc, _ packets: @escaping AudioFileStream_PacketsProc, _ hint: AudioFileTypeID, _ out: UnsafeMutablePointer<AudioFileStreamID?>) -> OSStatus {
  // Apple's gives a null pointer on to callbacks that say they can't get one. Callbacks that take no data don't look at it.
  out.pointee = OpaquePointer(Unmanaged.passRetained(Arriving(user ?? UnsafeMutableRawPointer(bitPattern: 8)!, told, packets)).toOpaque()); return noErr
}
@discardableResult public func AudioFileStreamClose(_ stream: AudioFileStreamID) -> OSStatus { Unmanaged<Arriving>.fromOpaque(UnsafeRawPointer(stream)).release(); return noErr }
@discardableResult public func AudioFileStreamParseBytes(_ stream: AudioFileStreamID, _ size: UInt32, _ data: UnsafeRawPointer?, _ flags: AudioFileStreamParseFlags) -> OSStatus {
  let arriving = Arriving.of(stream); return withExtendedLifetime(arriving) { arriving.take(UnsafeRawBufferPointer(start: data, count: data == nil ? 0 : Int(size)), flags) }
}
public func AudioFileStreamSeek(_ stream: AudioFileStreamID, _ packet: Int64, _ offset: UnsafeMutablePointer<Int64>, _ flags: UnsafeMutablePointer<AudioFileStreamSeekFlags>) -> OSStatus {
  let arriving = Arriving.of(stream); guard arriving.file != nil else { return kAudioFileStreamError_IllegalOperation }
  guard packet >= 0, arriving.packets.map({ packet <= $0 }) ?? true else { return kAudioFileStreamError_InvalidPacketOffset }
  let (at, isGuess) = arriving.seek(packet); offset.pointee = at; flags.pointee = isGuess ? .offsetIsEstimated : []; return noErr
}
public func AudioFileStreamGetPropertyInfo(_ stream: AudioFileStreamID, _ id: AudioFileStreamPropertyID, _ size: UnsafeMutablePointer<UInt32>?, _ writable: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus {
  writable?.pointee = false
  switch id {
  case kAudioFileStreamProperty_ReadyToProducePackets: size?.pointee = 4; return noErr
  case kAudioFileStreamProperty_AverageBytesPerPacket: size?.pointee = 8; return noErr
  default: guard let file = Arriving.of(stream).file else { return kAudioFileStreamError_DataUnavailable }; return AudioFileGetPropertyInfo(OpaquePointer(Unmanaged.passUnretained(file).toOpaque()), id, size, nil)
  }
}
@discardableResult public func AudioFileStreamGetProperty(_ stream: AudioFileStreamID, _ id: AudioFileStreamPropertyID, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let arriving = Arriving.of(stream), bad = kAudioFileStreamError_BadPropertySize
  if id == kAudioFileStreamProperty_ReadyToProducePackets { return give(UInt32(arriving.file == nil ? 0 : 1), size, out, bad) }
  guard let file = arriving.file else { return kAudioFileStreamError_DataUnavailable }
  let isEven = arriving.size > 0, seen = arriving.starts
  switch id {
  case kAudioFileStreamProperty_AudioDataByteCount: return arriving.bytes.map { give(UInt64($0), size, out, bad) } ?? kAudioFileStreamError_ValueUnknown
  case kAudioFileStreamProperty_AudioDataPacketCount: return arriving.packets.map { give(UInt64($0), size, out, bad) } ?? kAudioFileStreamError_ValueUnknown
  case kAudioFileStreamProperty_AverageBytesPerPacket: return arriving.average > 0 ? give(arriving.average, size, out, bad) : kAudioFileStreamError_DataUnavailable
  case kAudioFileStreamProperty_MaximumPacketSize where !isEven: return arriving.largest > 0 ? give(arriving.largest, size, out, bad) : kAudioFileStreamError_ValueUnknown
  case kAudioFileStreamProperty_PacketSizeUpperBound where !isEven: return give(UInt32(file.type == kAudioFileMP3Type ? 1441 : 8191), size, out, bad)   // what a header can say at most
  case kAudioFileStreamProperty_BitRate:
    let frames = Double(max(file.about.mFramesPerPacket, 1)); return arriving.average > 0 ? give(UInt32((arriving.average * 8 * file.about.mSampleRate / frames).rounded()), size, out, bad) : kAudioFileStreamError_DataUnavailable
  case kAudioFileStreamProperty_PacketTableInfo:
    return arriving.packets.map { isEven ? kAudioFileStreamError_UnsupportedProperty : give(AudioFilePacketTableInfo(mNumberValidFrames: Int64($0) * Int64(file.about.mFramesPerPacket), mPrimingFrames: 0, mRemainderFrames: 0), size, out, bad) } ?? kAudioFileStreamError_ValueUnknown
  case kAudioFileStreamProperty_PacketToByte where !isEven, kAudioFileStreamProperty_ByteToPacket where !isEven:
    var one = out.load(as: AudioBytePacketTranslation.self); guard arriving.average > 0 else { return kAudioFileStreamError_DataUnavailable }
    if id == kAudioFileStreamProperty_PacketToByte {
      let isKnown = one.mPacket < seen.count; one.mByte = isKnown ? seen[Int(max(0, one.mPacket))] : Int64(Double(one.mPacket) * arriving.average); one.mFlags = isKnown ? [] : .bytePacketTranslationFlag_IsEstimate
    } else if one.mByte < seen.last! { let at = max(0, (seen.firstIndex { $0 > one.mByte } ?? 1) - 1); one.mPacket = Int64(at); one.mByteOffsetInPacket = UInt32(max(0, one.mByte - seen[at])); one.mFlags = [] }
    else { one.mPacket = Int64(Double(one.mByte) / arriving.average); one.mByteOffsetInPacket = 0; one.mFlags = .bytePacketTranslationFlag_IsEstimate }
    return give(one, size, out, bad)
  default: return AudioFileGetProperty(OpaquePointer(Unmanaged.passUnretained(file).toOpaque()), id, size, out)
  }
}
