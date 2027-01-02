import CoreAudioTypes
import Foundation

// Converts between uncompressed formats, µ-law and A-law: sample types, rates and channels. MP3, AAC, AC-3 and Apple Lossless can be decoded. Rates change by straight lines between the samples.

public typealias AudioConverterRef = OpaquePointer
public typealias AudioConverterInputDataProc = @Sendable (AudioConverterRef, UnsafeMutablePointer<UInt32>, UnsafeMutablePointer<UnsafeMutableRawPointer>, UnsafeMutableRawPointer?) -> OSStatus
public typealias AudioConverterComplexInputDataProc = @Sendable (AudioConverterRef, UnsafeMutablePointer<UInt32>, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<UnsafeMutablePointer<AudioStreamPacketDescription>?>?, UnsafeMutableRawPointer?) -> OSStatus
/// The same inside, where it may hold on to what is around it
typealias Feed = (AudioConverterRef, UnsafeMutablePointer<UInt32>, UnsafeMutablePointer<AudioBufferList>, UnsafeMutablePointer<UnsafeMutablePointer<AudioStreamPacketDescription>?>?, UnsafeMutableRawPointer?) -> OSStatus
public typealias AudioConverterComplexInputDataProcRealtimeSafe = AudioConverterComplexInputDataProc
public struct AudioConverterPrimeInfo: Sendable { public var leadingFrames: UInt32 = 0, trailingFrames: UInt32 = 0; public init() {}; public init(leadingFrames: UInt32, trailingFrames: UInt32) { self.leadingFrames = leadingFrames; self.trailingFrames = trailingFrames } }
public struct AudioConverterOptions: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let unbuffered = Self(rawValue: 1 << 16) }

final class Converter {
  let from: AudioStreamBasicDescription, to: AudioStreamBasicDescription, step: Double
  /// `skip` frames that come out of the decoder next aren't wanted.
  var waiting: [[Double]], place = 0.0, skip = 0, map: [Int32]?, settings: [UInt32: Data] = [:]
  let decoder: _SoundDecoder?
  init?(_ from: AudioStreamBasicDescription, _ to: AudioStreamBasicDescription) {
    decoder = SampleFormat(from) == nil ? _SoundDecoder(from) : nil
    guard SampleFormat(from) != nil || decoder != nil, SampleFormat(to) != nil, from.mSampleRate > 0, to.mSampleRate > 0, from.mChannelsPerFrame > 0, to.mChannelsPerFrame > 0 else { return nil }
    self.from = from; self.to = to; step = from.mSampleRate / to.mSampleRate; waiting = Array(repeating: [], count: Int(to.mChannelsPerFrame))
  }
  static func of(_ id: AudioConverterRef) -> Converter { Unmanaged<Converter>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  func reset() { for i in waiting.indices { waiting[i] = [] }; place = 0; skip = 0; decoder?.reset() }
  /// Takes frames in, already with the channels of the output.
  func take(_ input: Channels, _ frames: Int) { take(input.starts.count, frames) { input.read($0, $1) } }
  private func take(_ many: Int, _ frames: Int, _ read: (Int, Int) -> Double) {
    let wanted = waiting.count
    for channel in 0..<wanted {
      let source: Int = map.map { channel < $0.count ? Int($0[channel]) : -1 } ?? (many == 1 ? 0 : channel < many ? channel : -1)
      if map == nil, wanted == 1, many == 2 { waiting[0].append(contentsOf: (0..<frames).map { (read(0, $0) + read(1, $0)) / 2 }) }
      else if source < 0 || source >= many { waiting[channel].append(contentsOf: repeatElement(0, count: frames)) }
      else { waiting[channel].append(contentsOf: (0..<frames).map { read(source, $0) }) }
    }
  }
  /// Decodes packets that lie in one piece of memory.
  func take(_ data: UnsafeRawBufferPointer, _ packets: Int, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?) -> Bool {
    guard let decoder, packets > 0 else { return false }
    decoder.cookie = settings[kAudioConverterDecompressionMagicCookie]
    for i in 0..<packets {
      let start = descriptions.map { Int($0[i].mStartOffset) } ?? i * (data.count / packets), size = descriptions.map { Int($0[i].mDataByteSize) } ?? data.count / packets
      guard start >= 0, size >= 0, start + size <= data.count else { return false }
      let sound = decoder.decode(UnsafeRawBufferPointer(rebasing: data[start..<start + size])); take(sound.count, sound[0].count) { Double(sound[$0][$1]) }
      if skip > 0 { let gone = min(skip, waiting[0].count); for channel in waiting.indices { waiting[channel].removeFirst(gone) }; skip -= gone }
    }
    return true
  }
  /// How many frames can come out now. Between two samples the later one has to be there, unless this is the end.
  func ready(ended: Bool) -> Int {
    let count = Double(waiting[0].count); if step == 1 { return Int(count - place) }
    let last = ended ? count : count - 1; return last <= place ? 0 : Int(((last - place) / step).rounded(.up))
  }
  func put(_ output: Channels, _ start: Int, _ frames: Int) {
    for channel in waiting.indices where channel < output.starts.count {
      let have = waiting[channel]
      if step == 1 { let at = Int(place); for i in 0..<frames { output.write(have[at + i], channel, start + i) } } else {
        for i in 0..<frames { let at = place + Double(i) * step, low = Int(at), part = at - Double(low), first = have[low]; output.write(part == 0 ? first : first + (have[min(low + 1, have.count - 1)] - first) * part, channel, start + i) }
      }
    }
    place += Double(frames) * step
    let gone = min(Int(place), waiting[0].count); if gone > 0 { for i in waiting.indices { waiting[i].removeFirst(gone) }; place -= Double(gone) }
  }
}

public func AudioConverterNew(_ from: UnsafePointer<AudioStreamBasicDescription>, _ to: UnsafePointer<AudioStreamBasicDescription>, _ out: UnsafeMutablePointer<AudioConverterRef?>) -> OSStatus {
  guard let made = Converter(from.pointee, to.pointee) else { return kAudioConverterErr_FormatNotSupported }
  out.pointee = OpaquePointer(Unmanaged.passRetained(made).toOpaque()); return noErr
}
public func AudioConverterNewSpecific(_ from: UnsafePointer<AudioStreamBasicDescription>, _ to: UnsafePointer<AudioStreamBasicDescription>, _ count: UInt32, _ classes: UnsafePointer<AudioClassDescription>, _ out: UnsafeMutablePointer<AudioConverterRef?>) -> OSStatus { AudioConverterNew(from, to, out) }
public func AudioConverterNewWithOptions(_ from: UnsafePointer<AudioStreamBasicDescription>, _ to: UnsafePointer<AudioStreamBasicDescription>, _ options: AudioConverterOptions, _ out: UnsafeMutablePointer<AudioConverterRef?>) -> OSStatus { AudioConverterNew(from, to, out) }
@discardableResult public func AudioConverterDispose(_ converter: AudioConverterRef) -> OSStatus { Unmanaged<Converter>.fromOpaque(UnsafeRawPointer(converter)).release(); return noErr }
@discardableResult public func AudioConverterReset(_ converter: AudioConverterRef) -> OSStatus { Converter.of(converter).reset(); return noErr }

public func AudioConverterFillComplexBuffer(_ id: AudioConverterRef, _ input: AudioConverterComplexInputDataProc, _ user: UnsafeMutableRawPointer?, _ packets: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutablePointer<AudioBufferList>, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?) -> OSStatus { fill(id, input, user, packets, out, descriptions) }
func fill(_ id: AudioConverterRef, _ input: Feed, _ user: UnsafeMutableRawPointer?, _ packets: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutablePointer<AudioBufferList>, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?) -> OSStatus {
  let converter = Converter.of(id); guard let output = Channels(converter.to, .init(out)) else { return kAudioConverterErr_InvalidOutputSize }
  let wanted = min(Int(packets.pointee), output.frames); var done = 0, ended = false, status = noErr
  let buffers = converter.from.separate ? Int(converter.from.mChannelsPerFrame) : 1, list = AudioBufferList.allocate(maximumBuffers: buffers); defer { free(list.unsafeMutablePointer) }
  while done < wanted {
    let ready = min(converter.ready(ended: ended), wanted - done)
    if ready > 0 { converter.put(output, done, ready); done += ready; continue }
    if ended { break }
    if let decoder = converter.decoder {
      var count = UInt32(max(1, (Double(wanted - done) * converter.step / Double(decoder.length)).rounded(.up))), about: UnsafeMutablePointer<AudioStreamPacketDescription>?
      list[0] = AudioBuffer(mNumberChannels: converter.from.mChannelsPerFrame, mDataByteSize: 0, mData: nil); status = input(id, &count, list.unsafeMutablePointer, &about, user)
      if status != noErr { break }; if count == 0 { ended = true; continue }
      guard converter.take(UnsafeRawBufferPointer(start: list[0].mData, count: Int(list[0].mDataByteSize)), Int(count), about) else { status = kAudioConverterErr_InvalidInputSize; break }
      continue
    }
    var count = UInt32((Double(wanted - done) * converter.step).rounded(.up)) + (converter.step == 1 ? 0 : 1)
    for i in 0..<buffers { list[i] = AudioBuffer(mNumberChannels: converter.from.separate ? 1 : converter.from.mChannelsPerFrame, mDataByteSize: count * converter.from.mBytesPerFrame, mData: nil) }
    status = input(id, &count, list.unsafeMutablePointer, nil, user)
    if status != noErr { break }
    if count == 0 { ended = true; continue }
    guard let frames = Channels(converter.from, list), frames.frames >= Int(count) else { status = kAudioConverterErr_InvalidInputSize; break }
    converter.take(frames, Int(count))
  }
  packets.pointee = UInt32(done); let list2 = UnsafeMutableAudioBufferListPointer(out)
  for i in list2.indices { list2[i].mDataByteSize = UInt32(done * Int(max(list2[i].mNumberChannels, 1)) * output.format.bytes) }
  if let descriptions { for i in 0..<done { descriptions[i] = .init(mStartOffset: Int64(i) * Int64(converter.to.mBytesPerPacket), mVariableFramesInPacket: 0, mDataByteSize: converter.to.mBytesPerPacket) } }
  return status
}
public func AudioConverterFillComplexBufferRealtimeSafe(_ id: AudioConverterRef, _ input: AudioConverterComplexInputDataProcRealtimeSafe, _ user: UnsafeMutableRawPointer?, _ packets: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutablePointer<AudioBufferList>, _ descriptions: UnsafeMutablePointer<AudioStreamPacketDescription>?) -> OSStatus { AudioConverterFillComplexBuffer(id, input, user, packets, out, descriptions) }
/// For whole buffers and the same rate on both sides
public func AudioConverterConvertComplexBuffer(_ id: AudioConverterRef, _ frames: UInt32, _ input: UnsafePointer<AudioBufferList>, _ out: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
  let converter = Converter.of(id); guard converter.step == 1, converter.decoder == nil else { return kAudioConverterErr_OperationNotSupported }
  guard let from = Channels(converter.from, .init(UnsafeMutablePointer(mutating: input))), from.frames >= Int(frames) else { return kAudioConverterErr_InvalidInputSize }
  guard let to = Channels(converter.to, .init(out)), to.frames >= Int(frames) else { return kAudioConverterErr_InvalidOutputSize }
  converter.reset(); converter.take(from, Int(frames)); converter.put(to, 0, Int(frames)); return noErr
}
public func AudioConverterConvertBuffer(_ id: AudioConverterRef, _ inSize: UInt32, _ input: UnsafeRawPointer, _ outSize: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let converter = Converter.of(id); guard !converter.from.separate, !converter.to.separate else { return kAudioConverterErr_OperationNotSupported }
  let list = AudioBufferList(mNumberBuffers: 1, mBuffers: .init(mNumberChannels: converter.from.mChannelsPerFrame, mDataByteSize: inSize, mData: UnsafeMutableRawPointer(mutating: input))); var to = AudioBufferList(mNumberBuffers: 1, mBuffers: .init(mNumberChannels: converter.to.mChannelsPerFrame, mDataByteSize: outSize.pointee, mData: out))
  var given = false; let frames = inSize / max(converter.from.mBytesPerFrame, 1); var packets = outSize.pointee / max(converter.to.mBytesPerFrame, 1)
  let status = fill(id, { _, count, data, _, _ in if given { count.pointee = 0 } else { data.pointee = list; count.pointee = frames; given = true }; return noErr }, nil, &packets, &to, nil)
  outSize.pointee = packets * converter.to.mBytesPerFrame; return status
}
public func AudioConverterGetPropertyInfo(_ id: AudioConverterRef, _ property: AudioConverterPropertyID, _ size: UnsafeMutablePointer<UInt32>?, _ writable: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus {
  let converter = Converter.of(id); writable?.pointee = false
  switch property {
  case kAudioConverterCurrentInputStreamDescription, kAudioConverterCurrentOutputStreamDescription: size?.pointee = 40
  case kAudioConverterPropertyMaximumInputPacketSize, kAudioConverterPropertyMaximumOutputPacketSize, kAudioConverterPropertyMinimumInputBufferSize, kAudioConverterPropertyMinimumOutputBufferSize, kAudioConverterPropertyCalculateInputBufferSize, kAudioConverterPropertyCalculateOutputBufferSize: size?.pointee = 4
  case kAudioConverterPrimeInfo: size?.pointee = 8; writable?.pointee = true
  case kAudioConverterChannelMap: size?.pointee = converter.to.mChannelsPerFrame * 4; writable?.pointee = true
  default: guard let known = converter.settings[property] else { return kAudioConverterErr_PropertyNotSupported }; size?.pointee = UInt32(known.count); writable?.pointee = true
  }
  return noErr
}
public func AudioConverterGetProperty(_ id: AudioConverterRef, _ property: AudioConverterPropertyID, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let converter = Converter.of(id), bad = kAudioConverterErr_BadPropertySizeError
  switch property {
  case kAudioConverterCurrentInputStreamDescription: return give(converter.from, size, out, bad)
  case kAudioConverterCurrentOutputStreamDescription: return give(converter.to, size, out, bad)
  case kAudioConverterPropertyMaximumInputPacketSize, kAudioConverterPropertyMinimumInputBufferSize: return give(converter.from.mBytesPerPacket > 0 ? converter.from.mBytesPerPacket : 2048 * max(1, converter.from.mChannelsPerFrame), size, out, bad)
  case kAudioConverterPropertyMaximumOutputPacketSize, kAudioConverterPropertyMinimumOutputBufferSize: return give(converter.to.mBytesPerPacket, size, out, bad)
  case kAudioConverterPropertyCalculateInputBufferSize, kAudioConverterPropertyCalculateOutputBufferSize where converter.decoder != nil: return kAudioConverterErr_PropertyNotSupported
  case kAudioConverterPropertyCalculateInputBufferSize: let frames = Double(out.load(as: UInt32.self) / converter.to.mBytesPerFrame) * converter.step; return give(UInt32(frames.rounded(.up)) * converter.from.mBytesPerFrame, size, out, bad)
  case kAudioConverterPropertyCalculateOutputBufferSize: let frames = Double(out.load(as: UInt32.self) / converter.from.mBytesPerFrame) / converter.step; return give(UInt32(frames.rounded(.up)) * converter.to.mBytesPerFrame, size, out, bad)
  case kAudioConverterChannelMap: let map = converter.map ?? (0..<Int32(converter.to.mChannelsPerFrame)).map { $0 < converter.from.mChannelsPerFrame ? $0 : -1 }; return give(map.withUnsafeBytes { Data($0) }, size, out, bad)
  case kAudioConverterPrimeInfo where converter.settings[property] == nil: return give(AudioConverterPrimeInfo(), size, out, bad)
  default: return converter.settings[property].map { give($0, size, out, bad) } ?? kAudioConverterErr_PropertyNotSupported
  }
}
public func AudioConverterSetProperty(_ id: AudioConverterRef, _ property: AudioConverterPropertyID, _ size: UInt32, _ data: UnsafeRawPointer) -> OSStatus {
  let converter = Converter.of(id)
  switch property {
  case kAudioConverterChannelMap: converter.map = Array(UnsafeRawBufferPointer(start: data, count: Int(size)).bindMemory(to: Int32.self))
  case kAudioConverterDecompressionMagicCookie, kAudioConverterSampleRateConverterComplexity, kAudioConverterSampleRateConverterQuality, kAudioConverterPrimeMethod, kAudioConverterPrimeInfo, kAudioConverterCodecQuality, kAudioConverterPropertyDithering, kAudioConverterPropertyDitherBitDepth, kAudioConverterInputChannelLayout, kAudioConverterOutputChannelLayout, kAudioConverterSampleRateConverterInitialPhase, kAudioConverterPropertyBitDepthHint:
    converter.settings[property] = Data(bytes: data, count: Int(size))
  default: return kAudioConverterErr_PropertyNotSupported
  }
  return noErr
}

// MARK: Files with conversion

public typealias ExtAudioFileRef = OpaquePointer
private final class Extended {
  let file: AudioFileID, sound: SoundFile, closes: Bool; var client: AudioStreamBasicDescription, position = 0, converter: AudioConverterRef?
  private(set) lazy var samples: UnsafeMutableRawBufferPointer = { let copy = UnsafeMutableRawBufferPointer.allocate(byteCount: max(sound.sound.count, 1), alignment: 16); sound.sound.copyBytes(to: copy); copied = true; return copy }()
  private var copied = false
  /// Compressed sound goes to the converter in packets. `position` counts frames, `next` packets.
  private(set) lazy var packets: UnsafeMutableBufferPointer<AudioStreamPacketDescription>? = sound.packets.map { let copy = UnsafeMutableBufferPointer<AudioStreamPacketDescription>.allocate(capacity: $0.count); _ = copy.initialize(from: $0); described = copy; return copy }
  private var described: UnsafeMutableBufferPointer<AudioStreamPacketDescription>?
  var next = 0
  var compressed: Bool { SampleFormat(sound.about) == nil }
  var length: Int { Int(max(sound.about.mFramesPerPacket, 1)) }
  /// A packet can need the ones before it, so decoding starts a little earlier.
  func seek(_ frame: Int) {
    position = frame; if let converter { AudioConverterReset(converter) }; guard compressed else { return }
    next = max(0, frame / length - (sound.about.mFormatID == kAudioFormatMPEGLayer3 ? 10 : 2)); converter.map { Converter.of($0).skip = frame - next * length }
  }
  init(_ file: AudioFileID, closes: Bool) { self.file = file; sound = .of(file); self.closes = closes; client = sound.about }
  static func of(_ id: ExtAudioFileRef) -> Extended { Unmanaged<Extended>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  /// Frames of the client's rate go through the converter only if something differs.
  func ready() -> OSStatus {
    guard converter == nil else { return noErr }
    if sound.writes { return AudioConverterNew(&client, &sound.about, &converter) }
    let status = AudioConverterNew(&sound.about, &client, &converter)
    if status == noErr, compressed, let converter { Converter.of(converter).settings[kAudioConverterDecompressionMagicCookie] = sound.cookie; seek(position) }
    return status
  }
  deinit { if copied { samples.deallocate() }; described?.deallocate(); if let converter { AudioConverterDispose(converter) }; if closes { AudioFileClose(file) } }
}
private func extended(_ file: AudioFileID, closes: Bool, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) { out.pointee = OpaquePointer(Unmanaged.passRetained(Extended(file, closes: closes)).toOpaque()) }
public func ExtAudioFileOpenURL(_ url: CFURL, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus { var file: AudioFileID?; let status = AudioFileOpenURL(url, .readPermission, 0, &file); if let file { extended(file, closes: true, out) }; return status }
public func ExtAudioFileWrapAudioFileID(_ file: AudioFileID, _ writing: Bool, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus { extended(file, closes: false, out); return noErr }
public func ExtAudioFileCreateWithURL(_ url: CFURL, _ type: AudioFileTypeID, _ format: UnsafePointer<AudioStreamBasicDescription>, _ layout: UnsafePointer<AudioChannelLayout>?, _ flags: UInt32, _ out: UnsafeMutablePointer<ExtAudioFileRef?>) -> OSStatus {
  guard SampleFormat(format.pointee) != nil else { return kExtAudioFileError_InvalidDataFormat }
  var file: AudioFileID?; let status = AudioFileCreateWithURL(url, type, format, AudioFileFlags(rawValue: flags), &file); if let file { if let layout { SoundFile.of(file).layout = Data(bytes: layout, count: AudioChannelLayout.sizeInBytes(maximumDescriptions: Int(layout.pointee.mNumberChannelDescriptions))) }; extended(file, closes: true, out) }; return status
}
@discardableResult public func ExtAudioFileDispose(_ id: ExtAudioFileRef) -> OSStatus { Unmanaged<Extended>.fromOpaque(UnsafeRawPointer(id)).release(); return noErr }
public func ExtAudioFileRead(_ id: ExtAudioFileRef, _ frames: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutablePointer<AudioBufferList>) -> OSStatus {
  let one = Extended.of(id), status = one.ready(); guard status == noErr, let converter = one.converter else { return status == noErr ? kExtAudioFileError_InvalidOperationOrder : status }
  if one.compressed {
    let status = fill(converter, { _, count, list, about, _ in
      let many = max(0, min(Int(count.pointee), one.sound.packetCount - one.next)), size = one.sound.packetSize; count.pointee = UInt32(many); guard many > 0 else { return noErr }
      if let packets = one.packets { list.pointee.mBuffers.mData = one.samples.baseAddress!; list.pointee.mBuffers.mDataByteSize = UInt32(one.samples.count); about?.pointee = packets.baseAddress! + one.next }
      else { list.pointee.mBuffers.mData = one.samples.baseAddress! + one.next * size; list.pointee.mBuffers.mDataByteSize = UInt32(many * size) }
      one.next += many; return noErr
    }, nil, frames, out, nil)
    one.position = min(one.position + Int((Double(frames.pointee) * Converter.of(converter).step).rounded()), one.sound.frames); return status
  }
  return fill(converter, { _, count, list, _, _ in
    let size = one.sound.packetSize, many = max(0, min(Int(count.pointee), one.sound.packetCount - one.position)), at = one.position * size
    list.pointee.mBuffers.mData = one.samples.baseAddress! + at
    list.pointee.mBuffers.mDataByteSize = UInt32(many * size); count.pointee = UInt32(many); one.position += many; return noErr
  }, nil, frames, out, nil)
}
public func ExtAudioFileWrite(_ id: ExtAudioFileRef, _ frames: UInt32, _ data: UnsafePointer<AudioBufferList>) -> OSStatus {
  let one = Extended.of(id); guard one.sound.writes else { return kExtAudioFileError_InvalidOperationOrder }
  let status = one.ready(); guard status == noErr, let id = one.converter else { return status }
  let converter = Converter.of(id); guard let input = Channels(one.client, .init(UnsafeMutablePointer(mutating: data))), input.frames >= Int(frames) else { return kAudioConverterErr_InvalidInputSize }
  converter.take(input, Int(frames)); let ready = converter.ready(ended: converter.step == 1), size = one.sound.packetSize; guard ready > 0 else { return noErr }
  var bytes = Data(count: ready * size)
  let ok = bytes.withUnsafeMutableBytes { raw in let list = AudioBufferList.allocate(maximumBuffers: 1); defer { free(list.unsafeMutablePointer) }; list[0] = .init(mNumberChannels: one.sound.about.mChannelsPerFrame, mDataByteSize: UInt32(raw.count), mData: raw.baseAddress); return Channels(one.sound.about, list).map { converter.put($0, 0, ready); return true } ?? false }
  guard ok else { return kAudioConverterErr_InvalidOutputSize }
  let end = (one.position + ready) * size; if one.sound.sound.count < end { one.sound.sound.count = end }
  one.sound.sound.replaceSubrange(one.position * size..<end, with: bytes); one.position += ready; one.sound.changed = true; return noErr
}
public func ExtAudioFileWriteAsync(_ id: ExtAudioFileRef, _ frames: UInt32, _ data: UnsafePointer<AudioBufferList>?) -> OSStatus { data.map { ExtAudioFileWrite(id, frames, $0) } ?? noErr }
public func ExtAudioFileSeek(_ id: ExtAudioFileRef, _ frame: Int64) -> OSStatus { let one = Extended.of(id); guard frame >= 0, one.sound.writes || frame <= Int64(one.sound.frames) else { return kExtAudioFileError_InvalidSeek }; one.seek(Int(frame)); return noErr }
public func ExtAudioFileTell(_ id: ExtAudioFileRef, _ out: UnsafeMutablePointer<Int64>) -> OSStatus { out.pointee = Int64(Extended.of(id).position); return noErr }
public func ExtAudioFileGetPropertyInfo(_ id: ExtAudioFileRef, _ property: ExtAudioFilePropertyID, _ size: UnsafeMutablePointer<UInt32>?, _ writable: UnsafeMutablePointer<DarwinBoolean>?) -> OSStatus {
  switch property {
  case kExtAudioFileProperty_FileDataFormat: size?.pointee = 40; writable?.pointee = false
  case kExtAudioFileProperty_ClientDataFormat: size?.pointee = 40; writable?.pointee = true
  case kExtAudioFileProperty_FileLengthFrames, kExtAudioFileProperty_AudioFile, kExtAudioFileProperty_AudioConverter: size?.pointee = 8; writable?.pointee = false
  case kExtAudioFileProperty_FileMaxPacketSize, kExtAudioFileProperty_ClientMaxPacketSize: size?.pointee = 4; writable?.pointee = false
  case kExtAudioFileProperty_FileChannelLayout: guard let layout = Extended.of(id).sound.layout else { return kExtAudioFileError_InvalidProperty }; size?.pointee = UInt32(layout.count); writable?.pointee = true
  default: return kExtAudioFileError_InvalidProperty
  }
  return noErr
}
public func ExtAudioFileGetProperty(_ id: ExtAudioFileRef, _ property: ExtAudioFilePropertyID, _ size: UnsafeMutablePointer<UInt32>, _ out: UnsafeMutableRawPointer) -> OSStatus {
  let one = Extended.of(id), bad = kExtAudioFileError_InvalidPropertySize
  switch property {
  case kExtAudioFileProperty_FileDataFormat: return give(one.sound.about, size, out, bad)
  case kExtAudioFileProperty_ClientDataFormat: return give(one.client, size, out, bad)
  case kExtAudioFileProperty_FileLengthFrames: return give(Int64(one.sound.frames), size, out, bad)
  case kExtAudioFileProperty_AudioFile: return give(one.file, size, out, bad)
  case kExtAudioFileProperty_AudioConverter: _ = one.ready(); return give(one.converter, size, out, bad)
  case kExtAudioFileProperty_FileMaxPacketSize: return give(one.sound.packets?.map(\.mDataByteSize).max() ?? one.sound.about.mBytesPerPacket, size, out, bad)
  case kExtAudioFileProperty_ClientMaxPacketSize: return give(one.client.mBytesPerPacket, size, out, bad)
  case kExtAudioFileProperty_FileChannelLayout: return one.sound.layout.map { give($0, size, out, bad) } ?? kExtAudioFileError_InvalidProperty
  default: return kExtAudioFileError_InvalidProperty
  }
}
public func ExtAudioFileSetProperty(_ id: ExtAudioFileRef, _ property: ExtAudioFilePropertyID, _ size: UInt32, _ data: UnsafeRawPointer) -> OSStatus {
  let one = Extended.of(id)
  switch property {
  case kExtAudioFileProperty_ClientDataFormat:
    let new = data.load(as: AudioStreamBasicDescription.self); guard SampleFormat(new) != nil, new.mFormatID == kAudioFormatLinearPCM else { return kExtAudioFileError_NonPCMClientFormat }
    one.client = new; if let old = one.converter { AudioConverterDispose(old) }; one.converter = nil; return one.ready()
  case kExtAudioFileProperty_FileChannelLayout: one.sound.layout = Data(bytes: data, count: Int(size))
  case kExtAudioFileProperty_ClientChannelLayout, kExtAudioFileProperty_CodecManufacturer, kExtAudioFileProperty_IOBufferSizeBytes, kExtAudioFileProperty_ConverterConfig: break
  default: return kExtAudioFileError_InvalidProperty
  }
  return noErr
}
