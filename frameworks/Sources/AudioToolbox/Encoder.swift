import CoreAudioTypes
import Foundation
import Glibc

/// Turns samples into packets with the libavcodec that comes with ffmpeg 5.1 or newer.
public final class _SoundEncoder {
  private typealias Pointer = UnsafeMutableRawPointer
  /// What encoding needs besides the functions for decoding
  private struct More: @unchecked Sendable {
    let find: @convention(c) (UnsafePointer<CChar>) -> Pointer?, send: @convention(c) (Pointer, Pointer?) -> Int32, receive: @convention(c) (Pointer, Pointer) -> Int32, facts: @convention(c) (Pointer, Pointer) -> Int32
    let text: @convention(c) (Pointer, UnsafePointer<CChar>, UnsafePointer<CChar>, Int32) -> Int32, number: @convention(c) (Pointer, UnsafePointer<CChar>, Int64, Int32) -> Int32
    let layout: @convention(c) (Pointer, Int32) -> Void, room: @convention(c) (Pointer, Int32) -> Int32, clear: @convention(c) (Pointer) -> Void
    /// Where a frame keeps its channels, which differs between versions
    let place: Int

    static let shared: More? = {
      guard let library = SoundLibrary.shared else { return nil }
      func get<T>(_ from: Pointer, _ name: String, _ type: T.Type) -> T? { dlsym(from, name).map { unsafeBitCast($0, to: type) } }
      guard let find = get(library.codecs, "avcodec_find_encoder_by_name", (@convention(c) (UnsafePointer<CChar>) -> Pointer?).self), let send = get(library.codecs, "avcodec_send_frame", (@convention(c) (Pointer, Pointer?) -> Int32).self),
        let receive = get(library.codecs, "avcodec_receive_packet", (@convention(c) (Pointer, Pointer) -> Int32).self), let facts = get(library.codecs, "avcodec_parameters_from_context", (@convention(c) (Pointer, Pointer) -> Int32).self),
        let text = get(library.util, "av_opt_set", (@convention(c) (Pointer, UnsafePointer<CChar>, UnsafePointer<CChar>, Int32) -> Int32).self), let number = get(library.util, "av_opt_set_int", (@convention(c) (Pointer, UnsafePointer<CChar>, Int64, Int32) -> Int32).self),
        let layout = get(library.util, "av_channel_layout_default", (@convention(c) (Pointer, Int32) -> Void).self), let room = get(library.util, "av_frame_get_buffer", (@convention(c) (Pointer, Int32) -> Int32).self),
        let clear = get(library.util, "av_frame_unref", (@convention(c) (Pointer) -> Void).self) else { return nil }
      // Two frames of plain stereo sound are decoded, to see where their channels are written: a kind of 1, 2 channels, left and right.
      guard let plain = library.find("pcm_s16le"), let context = library.context(plain), let packet = library.packet(), let frame = library.frame() else { return nil }
      var a: Pointer? = context, b: Pointer? = packet, c: Pointer? = frame; defer { library.close(&a); library.freePacket(&b); library.freeFrame(&c) }
      guard number(context, "ar", 48000, 0) >= 0, text(context, "ch_layout", "stereo", 0) >= 0, library.open(context, plain, nil) >= 0, library.grow(packet, 8) >= 0, library.send(context, packet) >= 0, library.receive(context, frame) >= 0 else { return nil }
      guard let measure = dlsym(nil, "malloc_usable_size") else { return nil }; let size = unsafeBitCast(measure, to: (@convention(c) (Pointer) -> Int).self)(frame)
      guard let place = stride(from: 120, through: size - 24, by: 8).first(where: { frame.load(fromByteOffset: $0, as: Int32.self) == 1 && frame.load(fromByteOffset: $0 + 4, as: Int32.self) == 2 && frame.load(fromByteOffset: $0 + 8, as: UInt64.self) == 3 }) else { return nil }
      return More(find: find, send: send, receive: receive, facts: facts, text: text, number: number, layout: layout, room: room, clear: clear, place: place)
    }()
  }
  /// The encoder's name, its kind of samples (6 and 8: a plane of whole or of real numbers for each channel, 3: real numbers in turns) and the frames in a packet
  private static func kind(_ format: AudioFormatID) -> (name: String, samples: Int32, length: Int)? {
    switch format {
    case kAudioFormatMPEG4AAC: ("aac", 8, 1024)
    case kAudioFormatAppleLossless: ("alac", 6, 4096)
    case kAudioFormatOpus: ("libopus", 3, 960)
    default: nil
    }
  }
  public static func knows(_ format: AudioFormatID) -> Bool { kind(format).map { More.shared?.find($0.name) != nil } ?? false }

  private let library: SoundLibrary, more: More, samples: Int32, channels: Int
  private var context: Pointer?, packet: Pointer?, frame: Pointer?
  /// Frames in each packet
  public let length: Int
  /// What a decoder has to know besides the packets, in the form that Apple's encoder gives it
  public private(set) var cookie: Data?

  public init?(_ about: AudioStreamBasicDescription, bitRate: Int = 0) {
    guard let library = SoundLibrary.shared, let more = More.shared, let kind = Self.kind(about.mFormatID), let codec = more.find(kind.name), about.mSampleRate > 0, (1...8).contains(about.mChannelsPerFrame), let context = library.context(codec), let facts = library.facts() else { return nil }
    self.library = library; self.more = more; samples = kind.samples; length = kind.length; channels = Int(about.mChannelsPerFrame); self.context = context; packet = library.packet(); frame = library.frame()
    var gone: Pointer? = facts; defer { library.freeFacts(&gone) }
    // The kind of samples has no option. In new parameters it is the first number that is -1.
    guard packet != nil, frame != nil, let place = stride(from: 28, to: 64, by: 4).first(where: { facts.load(fromByteOffset: $0, as: Int32.self) == -1 }) else { return nil }
    facts.storeBytes(of: 1, as: Int32.self); facts.storeBytes(of: codec.load(fromByteOffset: 20, as: Int32.self), toByteOffset: 4, as: Int32.self); facts.storeBytes(of: samples, toByteOffset: place, as: Int32.self)
    let names = ["mono", "stereo", "3.0", "4.0", "5.0", "5.1", "6.1", "7.1"]
    guard library.use(context, facts) >= 0, more.number(context, "ar", Int64(about.mSampleRate), 0) >= 0, more.text(context, "ch_layout", names[channels - 1], 0) >= 0 else { return nil }
    if bitRate > 0 { _ = more.number(context, "b", Int64(bitRate), 0) }
    guard library.open(context, codec, nil) >= 0, more.facts(facts, context) >= 0 else { return nil }
    if let from = facts.load(fromByteOffset: 16, as: UnsafeRawPointer?.self), case let count = Int(facts.load(fromByteOffset: 24, as: Int32.self)), count > 0 {
      let own = Data(bytes: from, count: count); cookie = about.mFormatID == kAudioFormatMPEG4AAC && count < 80 ? Self.described(own, bitRate) : own
    }
  }
  deinit { library.close(&context); library.freePacket(&packet); library.freeFrame(&frame) }
  /// The settings of AAC inside the chain of descriptions of MPEG-4
  private static func described(_ own: Data, _ rate: Int) -> Data {
    func part(_ tag: UInt8, _ body: Data) -> Data { Data([tag, 0x80, 0x80, 0x80, UInt8(body.count)]) + body }
    let speed = (0..<4).reversed().map { UInt8(truncatingIfNeeded: rate >> ($0 * 8)) }
    return part(3, Data([0, 0, 0]) + part(4, Data([0x40, 0x15, 0, 0x18, 0] + speed + speed) + part(5, own)) + part(6, Data([2])))
  }

  /// Takes `length` frames, or fewer at the end, and gives the packets that are finished. The first come later than their sound.
  public func encode(_ sound: [[Float]]) -> [Data] {
    guard let context, let frame, sound.count == channels, let count = sound.first?.count, count > 0 else { return [] }
    frame.storeBytes(of: Int32(count), toByteOffset: 112, as: Int32.self); frame.storeBytes(of: samples, toByteOffset: 116, as: Int32.self); more.layout(frame + more.place, Int32(channels)); defer { more.clear(frame) }
    guard more.room(frame, 0) >= 0 else { return [] }
    func plane(_ index: Int) -> Pointer { frame.load(fromByteOffset: index * 8, as: Pointer.self) }
    for channel in 0..<channels {
      switch samples {
      case 6: let to = plane(channel).assumingMemoryBound(to: Int16.self); for i in 0..<count { to[i] = Int16(max(-32768, min(32767, (sound[channel][i] * 32768).rounded()))) }
      case 8: let to = plane(channel).assumingMemoryBound(to: Float.self); for i in 0..<count { to[i] = sound[channel][i] }
      default: let to = plane(0).assumingMemoryBound(to: Float.self); for i in 0..<count { to[i * channels + channel] = sound[channel][i] }
      }
    }
    return more.send(context, frame) >= 0 ? taken() : []
  }
  /// The packets that are left. Nothing can be encoded afterwards.
  public func finish() -> [Data] { guard let context, more.send(context, nil) >= 0 else { return [] }; return taken() }
  private func taken() -> [Data] {
    var all: [Data] = []; guard let context, let packet else { return all }
    while more.receive(context, packet) >= 0 {
      if let from = packet.load(fromByteOffset: 24, as: UnsafeRawPointer?.self) { all.append(Data(bytes: from, count: Int(packet.load(fromByteOffset: 32, as: Int32.self)))) }
      library.drop(packet)
    }
    return all
  }
}
