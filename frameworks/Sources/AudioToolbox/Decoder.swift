import CoreAudioTypes
import Foundation
import Glibc

// Compressed sound, decoded by the libavcodec that comes with ffmpeg. Without it such formats can't be converted, as before.

/// The few functions of libavcodec that are needed. Of its structures only the beginnings are used, which have been the same since version 58.
struct SoundLibrary: @unchecked Sendable {
  typealias Pointer = UnsafeMutableRawPointer
  let find: @convention(c) (UnsafePointer<CChar>) -> Pointer?, context: @convention(c) (Pointer?) -> Pointer?, open: @convention(c) (Pointer, Pointer?, Pointer?) -> Int32
  let close: @convention(c) (UnsafeMutablePointer<Pointer?>) -> Void, flush: @convention(c) (Pointer) -> Void
  let send: @convention(c) (Pointer, Pointer?) -> Int32, receive: @convention(c) (Pointer, Pointer) -> Int32
  let packet: @convention(c) () -> Pointer?, grow: @convention(c) (Pointer, Int32) -> Int32, drop: @convention(c) (Pointer) -> Void, freePacket: @convention(c) (UnsafeMutablePointer<Pointer?>) -> Void
  let facts: @convention(c) () -> Pointer?, use: @convention(c) (Pointer, Pointer) -> Int32, freeFacts: @convention(c) (UnsafeMutablePointer<Pointer?>) -> Void
  let frame: @convention(c) () -> Pointer?, freeFrame: @convention(c) (UnsafeMutablePointer<Pointer?>) -> Void, zeros: @convention(c) (Int) -> Pointer?, quiet: @convention(c) (Int32) -> Void

  let codecs: Pointer, util: Pointer

  static let shared: SoundLibrary? = {
    for version in [60, 61, 62, 59, 58] {
      guard let codec = dlopen("libavcodec.so.\(version)", RTLD_NOW | RTLD_LOCAL), let util = dlopen("libavutil.so.\(version - 2)", RTLD_NOW | RTLD_LOCAL) else { continue }
      func get<T>(_ from: Pointer, _ name: String, _ type: T.Type) -> T? { dlsym(from, name).map { unsafeBitCast($0, to: type) } }
      guard let find = get(codec, "avcodec_find_decoder_by_name", (@convention(c) (UnsafePointer<CChar>) -> Pointer?).self), let context = get(codec, "avcodec_alloc_context3", (@convention(c) (Pointer?) -> Pointer?).self),
        let open = get(codec, "avcodec_open2", (@convention(c) (Pointer, Pointer?, Pointer?) -> Int32).self), let close = get(codec, "avcodec_free_context", (@convention(c) (UnsafeMutablePointer<Pointer?>) -> Void).self),
        let flush = get(codec, "avcodec_flush_buffers", (@convention(c) (Pointer) -> Void).self), let send = get(codec, "avcodec_send_packet", (@convention(c) (Pointer, Pointer?) -> Int32).self),
        let receive = get(codec, "avcodec_receive_frame", (@convention(c) (Pointer, Pointer) -> Int32).self), let packet = get(codec, "av_packet_alloc", (@convention(c) () -> Pointer?).self),
        let grow = get(codec, "av_new_packet", (@convention(c) (Pointer, Int32) -> Int32).self), let drop = get(codec, "av_packet_unref", (@convention(c) (Pointer) -> Void).self),
        let freePacket = get(codec, "av_packet_free", (@convention(c) (UnsafeMutablePointer<Pointer?>) -> Void).self), let facts = get(codec, "avcodec_parameters_alloc", (@convention(c) () -> Pointer?).self),
        let use = get(codec, "avcodec_parameters_to_context", (@convention(c) (Pointer, Pointer) -> Int32).self), let freeFacts = get(codec, "avcodec_parameters_free", (@convention(c) (UnsafeMutablePointer<Pointer?>) -> Void).self),
        let frame = get(util, "av_frame_alloc", (@convention(c) () -> Pointer?).self), let freeFrame = get(util, "av_frame_free", (@convention(c) (UnsafeMutablePointer<Pointer?>) -> Void).self),
        let zeros = get(util, "av_mallocz", (@convention(c) (Int) -> Pointer?).self), let quiet = get(util, "av_log_set_level", (@convention(c) (Int32) -> Void).self) else { continue }
      quiet(-8)
      return SoundLibrary(find: find, context: context, open: open, close: close, flush: flush, send: send, receive: receive, packet: packet, grow: grow, drop: drop, freePacket: freePacket, facts: facts, use: use, freeFacts: freeFacts, frame: frame, freeFrame: freeFrame, zeros: zeros, quiet: quiet, codecs: codec, util: util)
    }
    return nil
  }()
}

/// Turns packets of one format into samples.
public final class _SoundDecoder {
  private let library: SoundLibrary, codec: UnsafeMutableRawPointer, about: AudioStreamBasicDescription
  private var context: UnsafeMutableRawPointer?, packet: UnsafeMutableRawPointer?, frame: UnsafeMutableRawPointer?
  /// What the format says about itself apart from the packets
  public var cookie: Data?
  /// Frames in each packet
  public let length: Int

  private static func name(_ format: AudioFormatID) -> String? {
    switch format {
    case kAudioFormatMPEGLayer3: "mp3float"
    case kAudioFormatMPEGLayer2: "mp2float"
    case kAudioFormatMPEGLayer1: "mp1float"
    case kAudioFormatMPEG4AAC, kAudioFormatMPEG4AAC_HE, kAudioFormatMPEG4AAC_HE_V2, kAudioFormatMPEG4AAC_LD, kAudioFormatMPEG4AAC_ELD: "aac"
    case kAudioFormatAC3: "ac3"
    case kAudioFormatEnhancedAC3: "eac3"
    case kAudioFormatAppleLossless: "alac"
    case kAudioFormatOpus: "opus"
    case kAudioFormatFLAC: "flac"
    default: nil
    }
  }
  public static func knows(_ format: AudioFormatID) -> Bool { name(format).map { SoundLibrary.shared?.find($0) != nil } ?? false }

  public init?(_ about: AudioStreamBasicDescription) {
    guard let library = SoundLibrary.shared, let name = Self.name(about.mFormatID), let codec = library.find(name), about.mSampleRate > 0 else { return nil }
    self.library = library; self.codec = codec; self.about = about
    let usual: UInt32 = about.mFormatID == kAudioFormatMPEGLayer3 ? (about.mSampleRate < 32000 ? 576 : 1152) : about.mFormatID == kAudioFormatMPEGLayer2 ? 1152 : about.mFormatID == kAudioFormatMPEGLayer1 ? 384 : name == "aac" ? 1024 : name == "alac" || name == "flac" ? 4096 : name == "opus" ? 960 : 1536
    length = Int(about.mFramesPerPacket > 0 ? about.mFramesPerPacket : usual)
  }
  deinit { library.close(&context); library.freePacket(&packet); library.freeFrame(&frame) }
  public func reset() { if let context { library.flush(context) } }

  /// AAC inside a film has its settings in a chain of descriptions, of which the one with the number 5 counts.
  private var settings: Data {
    if var rest = cookie.map({ Data($0) }), !rest.isEmpty {
      guard about.mFormatID != kAudioFormatAppleLossless else {   // the decoder wants the whole atom
        if rest.count >= 12, rest[4..<8] == Data("frma".utf8) { rest = Data(rest[12...]) }
        if rest.count >= 12, rest[4..<8] == Data("alac".utf8) { return rest }
        return Data([0, 0, 0, UInt8(truncatingIfNeeded: rest.count + 12)]) + Data("alac".utf8) + Data(count: 4) + rest
      }
      var at = 0
      while at + 2 <= rest.count {
        let tag = rest[at]; at += 1; var size = 0
        while at < rest.count { let byte = rest[at]; at += 1; size = size << 7 | Int(byte & 127); if byte & 128 == 0 { break } }
        switch tag {
        case 3: at += 3
        case 4: at += 13
        case 5 where size > 0 && at + size <= rest.count: return Data(rest[at..<at + size])
        default: return Data(rest)
        }
      }
      return Data(rest)
    }
    guard Self.name(about.mFormatID) == "aac" else { return Data() }
    let rates: [Double] = [96000, 88200, 64000, 48000, 44100, 32000, 24000, 22050, 16000, 12000, 11025, 8000, 7350], rate = UInt16(rates.firstIndex(of: about.mSampleRate) ?? 4), channels = about.mChannelsPerFrame == 8 ? 7 : UInt16(about.mChannelsPerFrame)
    let bits = 2 << 11 | rate << 7 | channels << 3; return Data([UInt8(bits >> 8), UInt8(bits & 255)])
  }
  private func start(_ first: UnsafeRawBufferPointer) -> Bool {
    guard let made = library.context(codec) else { return false }
    context = made; packet = library.packet(); frame = library.frame()
    let framed = about.mFormatID != kAudioFormatAppleLossless && first.count > 2 && first[0] == 0xFF && first[1] & 0xF0 == 0xF0, settings = framed ? Data() : settings
    if !settings.isEmpty, let facts = library.facts() {
      facts.storeBytes(of: 1, as: Int32.self); facts.storeBytes(of: codec.load(fromByteOffset: 20, as: Int32.self), toByteOffset: 4, as: Int32.self)
      if let copy = library.zeros(settings.count + 64) {
        settings.withUnsafeBytes { copy.copyMemory(from: $0.baseAddress!, byteCount: settings.count) }
        facts.storeBytes(of: copy, toByteOffset: 16, as: UnsafeMutableRawPointer.self); facts.storeBytes(of: Int32(settings.count), toByteOffset: 24, as: Int32.self)
      }
      _ = library.use(made, facts); var gone: UnsafeMutableRawPointer? = facts; library.freeFacts(&gone)
    }
    return packet != nil && frame != nil && library.open(made, codec, nil) >= 0
  }

  /// The samples of a packet, for each channel. A packet that can't be read is silent, so that the time stays right.
  public func decode(_ bytes: UnsafeRawBufferPointer) -> [[Float]] {
    let silence = Array(repeating: [Float](repeating: 0, count: length), count: Int(max(about.mChannelsPerFrame, 1)))
    guard let from = bytes.baseAddress, !bytes.isEmpty else { return silence }
    if context == nil, !start(bytes) { return silence }
    guard let context, let packet, let frame, library.grow(packet, Int32(bytes.count)) >= 0, let to = packet.load(fromByteOffset: 24, as: UnsafeMutableRawPointer?.self) else { return silence }
    to.copyMemory(from: from, byteCount: bytes.count); defer { library.drop(packet) }
    guard library.send(context, packet) >= 0 else { return silence }
    var all: [[Float]] = []
    while library.receive(context, frame) >= 0 {
      let count = Int(frame.load(fromByteOffset: 112, as: Int32.self)), format = frame.load(fromByteOffset: 116, as: Int32.self)
      let planes = (0..<8).prefix { frame.load(fromByteOffset: $0 * 8, as: UnsafeRawPointer?.self) != nil }.map { frame.load(fromByteOffset: $0 * 8, as: UnsafeRawPointer.self) }
      let part: [[Float]]
      switch format {   // the kinds that have a plane for each channel, and one channel alone
      case 6, 1: part = planes.map { plane in (0..<count).map { Float(plane.load(fromByteOffset: $0 * 2, as: Int16.self)) / 32768 } }
      case 7, 2: part = planes.map { plane in (0..<count).map { Float(plane.load(fromByteOffset: $0 * 4, as: Int32.self)) / 2147483648 } }
      case 8, 3: part = planes.map { Array(UnsafeBufferPointer(start: $0.assumingMemoryBound(to: Float.self), count: count)) }
      default: return silence
      }
      all = all.isEmpty ? part : zip(all, part).map { $0 + $1 }
    }
    guard let have = all.first?.count, have > 0 else { return silence }
    // Some AAC files carry high tones apart, and come out with twice the rate that the app was told.
    return have == 2 * length && Self.name(about.mFormatID) == "aac" ? all.map { channel in (0..<length).map { (channel[2 * $0] + channel[2 * $0 + 1]) / 2 } } : all
  }
}

/// Uncompressed sound of any kind as numbers from -1 to 1, one list for each channel
public func _simSamples(_ about: AudioStreamBasicDescription, _ list: UnsafeMutableAudioBufferListPointer) -> [[Float]]? {
  guard let all = Channels(about, list) else { return nil }
  return all.starts.indices.map { channel in (0..<all.frames).map { Float(all.read(channel, $0)) } }
}
