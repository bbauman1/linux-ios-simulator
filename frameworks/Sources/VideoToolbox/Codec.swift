import CoreMedia
import CoreVideo
import Foundation
import Glibc

// Compressed video, by the libavcodec and libswscale that come with ffmpeg. Without them only JPEG works.

/// The few functions that are needed. Of the structures only the beginnings are used, which are the same in all these versions or differ as noted.
struct VideoLibrary: @unchecked Sendable {
  typealias Pointer = UnsafeMutableRawPointer
  typealias Freer = @convention(c) (UnsafeMutablePointer<Pointer?>) -> Void
  let decoder: @convention(c) (UnsafePointer<CChar>) -> Pointer?, encoder: @convention(c) (UnsafePointer<CChar>) -> Pointer?
  let context: @convention(c) (Pointer?) -> Pointer?, open: @convention(c) (Pointer, Pointer?, Pointer?) -> Int32, close: Freer, flush: @convention(c) (Pointer) -> Void
  let sendPacket: @convention(c) (Pointer, Pointer?) -> Int32, receivePacket: @convention(c) (Pointer, Pointer) -> Int32
  let sendFrame: @convention(c) (Pointer, Pointer?) -> Int32, receiveFrame: @convention(c) (Pointer, Pointer) -> Int32
  let packet: @convention(c) () -> Pointer?, grow: @convention(c) (Pointer, Int32) -> Int32, drop: @convention(c) (Pointer) -> Void, freePacket: Freer
  let facts: @convention(c) () -> Pointer?, use: @convention(c) (Pointer, Pointer) -> Int32, read: @convention(c) (Pointer, Pointer) -> Int32, freeFacts: Freer
  let frame: @convention(c) () -> Pointer?, fill: @convention(c) (Pointer, Int32) -> Int32, writable: @convention(c) (Pointer) -> Int32, freeFrame: Freer
  let zeros: @convention(c) (Int) -> Pointer?, pixels: @convention(c) (UnsafePointer<CChar>) -> Int32, formatName: @convention(c) (Int32) -> UnsafePointer<CChar>?
  let set: @convention(c) (Pointer, UnsafePointer<CChar>, UnsafePointer<CChar>, Int32) -> Int32, get: @convention(c) (Pointer, UnsafePointer<CChar>, Int32, UnsafeMutablePointer<Int64>) -> Int32
  typealias Planes = UnsafePointer<UnsafeMutablePointer<UInt8>?>
  let scaler: @convention(c) () -> Pointer?, prepare: @convention(c) (Pointer, Pointer?, Pointer?) -> Int32, freeScaler: @convention(c) (Pointer?) -> Void
  let scale: @convention(c) (Pointer, Planes, UnsafePointer<Int32>, Int32, Int32, Planes, UnsafePointer<Int32>) -> Int32
  let table: @convention(c) (Int32) -> Pointer?, colors: @convention(c) (Pointer, Pointer?, Int32, Pointer?, Int32, Int32, Int32, Int32) -> Int32
  let version: Int32

  static let shared: VideoLibrary? = {
    for version: Int32 in [60, 61, 62, 59, 58] {
      guard let codec = dlopen("libavcodec.so.\(version)", RTLD_NOW | RTLD_LOCAL), let util = dlopen("libavutil.so.\(version - 2)", RTLD_NOW | RTLD_LOCAL),
        let sws = dlopen("libswscale.so.\(version - 53)", RTLD_NOW | RTLD_LOCAL) else { continue }
      var whole = true
      func get<T>(_ from: Pointer, _ name: String) -> T {
        if let p = dlsym(from, name) { return unsafeBitCast(p, to: T.self) }
        whole = false; return unsafeBitCast(dlsym(util, "av_malloc")!, to: T.self)
      }
      let all = VideoLibrary(
        decoder: get(codec, "avcodec_find_decoder_by_name"), encoder: get(codec, "avcodec_find_encoder_by_name"), context: get(codec, "avcodec_alloc_context3"), open: get(codec, "avcodec_open2"),
        close: get(codec, "avcodec_free_context"), flush: get(codec, "avcodec_flush_buffers"), sendPacket: get(codec, "avcodec_send_packet"), receivePacket: get(codec, "avcodec_receive_packet"),
        sendFrame: get(codec, "avcodec_send_frame"), receiveFrame: get(codec, "avcodec_receive_frame"), packet: get(codec, "av_packet_alloc"), grow: get(codec, "av_new_packet"), drop: get(codec, "av_packet_unref"),
        freePacket: get(codec, "av_packet_free"), facts: get(codec, "avcodec_parameters_alloc"), use: get(codec, "avcodec_parameters_to_context"), read: get(codec, "avcodec_parameters_from_context"),
        freeFacts: get(codec, "avcodec_parameters_free"), frame: get(util, "av_frame_alloc"), fill: get(util, "av_frame_get_buffer"), writable: get(util, "av_frame_make_writable"), freeFrame: get(util, "av_frame_free"),
        zeros: get(util, "av_mallocz"), pixels: get(util, "av_get_pix_fmt"), formatName: get(util, "av_get_pix_fmt_name"), set: get(util, "av_opt_set"), get: get(util, "av_opt_get_int"),
        scaler: get(sws, "sws_alloc_context"), prepare: get(sws, "sws_init_context"), freeScaler: get(sws, "sws_freeContext"), scale: get(sws, "sws_scale"), table: get(sws, "sws_getCoefficients"), colors: get(sws, "sws_setColorspaceDetails"), version: version)
      guard whole else { continue }
      let quiet: @convention(c) (Int32) -> Void = get(util, "av_log_set_level"); quiet(-8)
      return all
    }
    return nil
  }()

  /// Numbers of ffmpeg for the ways to turn red, green and blue into brightness and color
  static let bt709: Int32 = 1, bt601: Int32 = 5, bt2020: Int32 = 9
}

/// Where a picture's rows are, as ffmpeg wants it
private struct Rows {
  var planes: [UnsafeMutablePointer<UInt8>?], lengths: [Int32]
  /// Of a pixel buffer that is locked
  init(_ b: CVPixelBuffer) {
    let n = CVPixelBufferIsPlanar(b) ? CVPixelBufferGetPlaneCount(b) : 1
    planes = (0..<4).map { $0 < n ? (CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBaseAddressOfPlane(b, $0) : CVPixelBufferGetBaseAddress(b))?.assumingMemoryBound(to: UInt8.self) : nil }
    lengths = (0..<4).map { $0 < n ? Int32(CVPixelBufferIsPlanar(b) ? CVPixelBufferGetBytesPerRowOfPlane(b, $0) : CVPixelBufferGetBytesPerRow(b)) : 0 }
  }
  /// Of an AVFrame, which begins with them
  init(frame: UnsafeMutableRawPointer) {
    planes = (0..<4).map { frame.load(fromByteOffset: $0 * 8, as: UnsafeMutablePointer<UInt8>?.self) }
    lengths = (0..<4).map { frame.load(fromByteOffset: 64 + $0 * 4, as: Int32.self) }
  }
  init(_ start: UnsafeMutablePointer<UInt8>, _ length: Int) { planes = [start, nil, nil, nil]; lengths = [Int32(length), 0, 0, 0] }
}

/// ffmpeg's name for a format of pixel buffers, and whether its numbers use the full range
private func known(_ format: OSType) -> (name: String, full: Bool)? {
  switch format {
  case kCVPixelFormatType_32BGRA: ("bgra", true)
  case kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: ("nv12", false)
  case kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: ("nv12", true)
  case kCVPixelFormatType_420YpCbCr8Planar: ("yuv420p", false)
  case kCVPixelFormatType_420YpCbCr8PlanarFullRange: ("yuv420p", true)
  default: nil
  }
}

/// Changes pictures between sizes and formats. One for each session, because it is costly to make.
private final class Scaler {
  let library: VideoLibrary; var context: UnsafeMutableRawPointer?, made: [Int32] = []
  init(_ l: VideoLibrary) { library = l }
  deinit { library.freeScaler(context) }
  func change(_ from: Rows, _ size: (Int32, Int32), _ format: Int32, full: Bool, _ to: Rows, _ newSize: (Int32, Int32), _ newFormat: Int32, full newFull: Bool, from space: Int32, to newSpace: Int32) -> Bool {
    let wanted = [size.0, size.1, format, full ? 1 : 0, newSize.0, newSize.1, newFormat, newFull ? 1 : 0]
    if wanted != made {   // The ranges have to be known from the start, or it may choose a shortcut that leaves the numbers as they are.
      library.freeScaler(context); context = library.scaler(); made = wanted; guard let context else { return false }
      for (k, v) in zip(["srcw", "srch", "src_format", "src_range", "dstw", "dsth", "dst_format", "dst_range", "sws_flags"], wanted + [2 | 0x40000]) { _ = library.set(context, k, "\(v)", 0) }   // smooth, and exact in its rounding
      if library.prepare(context, nil, nil) < 0 { library.freeScaler(context); self.context = nil }
    }
    guard let context else { made = []; return false }
    _ = library.colors(context, library.table(space), full ? 1 : 0, library.table(newSpace), newFull ? 1 : 0, 0, 1 << 16, 1 << 16)
    return library.scale(context, from.planes, from.lengths, 0, size.1, to.planes, to.lengths) > 0
  }
}

final class VideoDecoder {
  private let library: VideoLibrary, scaler: Scaler, wanted: OSType, attributes: CFDictionary?
  private var context: UnsafeMutableRawPointer?, packet: UnsafeMutableRawPointer?, frame: UnsafeMutableRawPointer?
  /// Set when the stream's settings came as parameter sets: pictures then get markers in place of lengths, which have this many bytes.
  private var lengths: Int?

  static func knows(_ kind: CMFormatDescription.MediaSubType) -> Bool { name(kind) != nil }
  private static func name(_ kind: CMFormatDescription.MediaSubType) -> (codec: UnsafeMutableRawPointer, box: String)? {
    let (names, box): ([String], String) = switch kind {
    case .h264: (["h264"], "avcC")
    case .hevc, .hevcWithAlpha: (["hevc"], "hvcC")
    case .mpeg4Video: (["mpeg4"], "esds")
    case .init(rawValue: kCMVideoCodecType_AV1): (["libdav1d", "libaom-av1", "av1"], "av1C")
    case .init(rawValue: kCMVideoCodecType_VP9): (["vp9"], "vpcC")
    default: ([], "")
    }
    guard let l = VideoLibrary.shared else { return nil }
    return names.lazy.compactMap { l.decoder($0) }.first.map { ($0, box) }
  }
  /// MPEG-4's settings sit inside a chain of tagged records; the one with tag 5 holds them.
  private static func settings(inRecords d: Data) -> Data {
    let b = [UInt8](d); var i = b.count > 4 && b[0] == 0 && b[1] == 0 ? 4 : 0   // version and flags
    while i + 2 < b.count {
      let tag = b[i]; i += 1; var n = 0
      while i < b.count { let c = b[i]; i += 1; n = n << 7 | Int(c & 127); if c & 128 == 0 { break } }
      switch tag { case 3: i += 3; case 4: i += 13; case 5: return i + n <= b.count ? Data(b[i..<i + n]) : d; default: i += n }
    }
    return d
  }

  init?(_ format: CMFormatDescription, _ wanted: OSType, _ attributes: CFDictionary?) {
    guard let (codec, box) = Self.name(format.mediaSubType), let library = VideoLibrary.shared, known(wanted) != nil, let context = library.context(codec) else { return nil }
    self.library = library; self.context = context; self.wanted = wanted; self.attributes = attributes; scaler = Scaler(library)
    packet = library.packet(); frame = library.frame()
    let atoms = CMFormatDescriptionGetExtension(format, extensionKey: kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms) as? NSDictionary, found = atoms?.object(forKey: box as NSString)
    var settings = (found as? NSData ?? (found as? NSArray)?.firstObject as? NSData).map { $0 as Data }
    if settings == nil, !format.parameterSets.isEmpty {
      settings = format.parameterSets.reduce(into: Data()) { $0 += [0, 0, 0, 1]; $0 += $1 }
      var n: Int32 = 4; CMVideoFormatDescriptionGetH264ParameterSetAtIndex(format, parameterSetIndex: 0, parameterSetPointerOut: nil, parameterSetSizeOut: nil, parameterSetCountOut: nil, nalUnitHeaderLengthOut: &n)
      lengths = Int(n)
    }
    if format.mediaSubType == .mpeg4Video { settings = settings.map(Self.settings(inRecords:)) }
    if let settings, box != "vpcC", !settings.isEmpty, let facts = library.facts() {
      _ = library.read(facts, context)
      let own = library.zeros(settings.count + 64)!; settings.withUnsafeBytes { own.copyMemory(from: $0.baseAddress!, byteCount: $0.count) }
      facts.storeBytes(of: own, toByteOffset: 16, as: UnsafeMutableRawPointer?.self); facts.storeBytes(of: Int32(settings.count), toByteOffset: 24, as: Int32.self)
      let r = library.use(context, facts); var gone: UnsafeMutableRawPointer? = facts; library.freeFacts(&gone); guard r >= 0 else { return nil }
    }
    _ = library.set(context, "threads", "2", 0); _ = library.set(context, "thread_type", "slice", 0)   // threads for whole pictures would hand them out later
    guard library.open(context, codec, nil) >= 0 else { return nil }
  }
  deinit { library.close(&context); library.freePacket(&packet); library.freeFrame(&frame) }

  /// The pictures that are ready after this one went in, each with the number it came with. They come in the order in which they are shown. nil if the data is broken.
  func decode(_ data: Data, _ number: Int64) -> [(Int64, CVPixelBuffer?)]? {
    guard let context, let packet, library.grow(packet, Int32(data.count)) >= 0, let to = packet.load(fromByteOffset: 24, as: UnsafeMutablePointer<UInt8>?.self) else { return nil }
    defer { library.drop(packet) }
    data.copyBytes(to: to, count: data.count)
    if let n = lengths {
      if n == 4 { var i = 0; while i + 4 <= data.count { let size = (0..<4).reduce(0) { $0 << 8 | Int(to[i + $1]) }; (to[i], to[i + 1], to[i + 2], to[i + 3]) = (0, 0, 0, 1); i += 4 + size } } else {
        var out = Data(), i = 0; let all = [UInt8](data)
        while i + n <= all.count { let size = (0..<n).reduce(0) { $0 << 8 | Int(all[i + $1]) }; i += n; out += [0, 0, 0, 1]; out += all[i..<min(all.count, i + size)]; i += size }
        library.drop(packet); guard library.grow(packet, Int32(out.count)) >= 0, let to = packet.load(fromByteOffset: 24, as: UnsafeMutablePointer<UInt8>?.self) else { return nil }; out.copyBytes(to: to, count: out.count)
      }
    }
    packet.storeBytes(of: number, toByteOffset: 8, as: Int64.self)
    guard library.sendPacket(context, packet) >= 0 else { return nil }
    return ready()
  }
  /// The pictures that were still held back
  func finish() -> [(Int64, CVPixelBuffer?)] {
    guard let context else { return [] }
    _ = library.sendPacket(context, nil); let all = ready(); library.flush(context); return all
  }
  private func ready() -> [(Int64, CVPixelBuffer?)] {
    var all: [(Int64, CVPixelBuffer?)] = []
    while let context, let frame, library.receiveFrame(context, frame) >= 0 { all.append((frame.load(fromByteOffset: 136, as: Int64.self), picture(frame))) }
    return all
  }
  private func picture(_ frame: UnsafeMutableRawPointer) -> CVPixelBuffer? {
    let w = frame.load(fromByteOffset: 104, as: Int32.self), h = frame.load(fromByteOffset: 108, as: Int32.self); var format = frame.load(fromByteOffset: 116, as: Int32.self)
    var b: CVPixelBuffer?; guard CVPixelBufferCreate(nil, Int(w), Int(h), wanted, attributes, &b) == 0, let b, let (name, full) = known(wanted) else { return nil }
    var space: Int64 = 2, range: Int64 = 0; _ = library.get(context!, "colorspace", 0, &space); _ = library.get(context!, "color_range", 0, &range)
    // The names with a J mean full range, and the scaler warns about them.
    if let n = library.formatName(format).map({ String(cString: $0) }), n.hasPrefix("yuvj") { format = library.pixels("yuv" + n.dropFirst(4)); range = 2 }
    // Unmarked pictures: large ones are BT.709 and small ones BT.601
    let colors = space == 1 || (space == 2 && h >= 720) ? VideoLibrary.bt709 : space == 9 ? VideoLibrary.bt2020 : VideoLibrary.bt601
    CVPixelBufferLockBaseAddress(b, []); defer { CVPixelBufferUnlockBaseAddress(b, []) }
    guard scaler.change(Rows(frame: frame), (w, h), format, full: range == 2, Rows(b), (w, h), library.pixels(name), full: full, from: colors, to: colors) else { return nil }
    if name != "bgra" { CVBufferSetAttachment(b, kCVImageBufferYCbCrMatrixKey, colors == VideoLibrary.bt709 ? kCVImageBufferYCbCrMatrix_ITU_R_709_2 : colors == VideoLibrary.bt2020 ? kCVImageBufferYCbCrMatrix_ITU_R_2020 : kCVImageBufferYCbCrMatrix_ITU_R_601_4, .shouldPropagate) }
    return b
  }
}

final class VideoEncoder {
  struct Settings { var bits: Int?, interval: Int, rate: Int, profile: String?, level: String?, quality: Double?, plainEntropy: Bool }
  private let library: VideoLibrary, scaler: Scaler, width: Int32, height: Int32
  private var context: UnsafeMutableRawPointer?, packet: UnsafeMutableRawPointer?, frame: UnsafeMutableRawPointer?, number: Int64 = 0
  private(set) var format = CMFormatDescription(_mediaType: .video, subType: .h264)

  /// Only H.264
  static func knows(_ kind: CMVideoCodecType) -> Bool { kind == kCMVideoCodecType_H264 && VideoLibrary.shared?.encoder("libx264") != nil }

  init?(_ width: Int32, _ height: Int32, _ s: Settings) {
    guard let library = VideoLibrary.shared, let codec = library.encoder("libx264"), let context = library.context(codec), let facts = library.facts() else { return nil }
    self.library = library; self.context = context; self.width = width; self.height = height; scaler = Scaler(library); packet = library.packet(); frame = library.frame()
    func set(_ name: String, _ value: String) { _ = library.set(context, name, value, 1) }
    _ = library.read(facts, context); let pixels = library.pixels("yuv420p"), newer = library.version > 60   // which put two more fields in front
    for (at, v) in [(newer ? 44 : 28, pixels), (newer ? 72 : 56, width), (newer ? 76 : 60, height)] { facts.storeBytes(of: v, toByteOffset: at, as: Int32.self) }
    _ = library.use(context, facts)
    set("time_base", "1/\(s.rate)"); set("x264-params", "fps=\(s.rate)"); set("g", "\(s.interval)"); set("bf", "0"); set("flags", "+global_header"); set("forced-idr", "1")
    set("preset", "veryfast"); set("tune", "zerolatency")   // each picture comes out at once
    for (k, v) in [("colorspace", "bt709"), ("color_primaries", "bt709"), ("color_trc", "bt709"), ("color_range", "tv")] { set(k, v) }
    if let p = s.profile { set("profile", p) }; if let l = s.level { set("level", l) }
    if s.plainEntropy { set("coder", "0") }
    if let b = s.bits { set("b", "\(b)") } else { set("crf", "\(s.quality.map { 40 - 25 * max(0, min(1, $0)) } ?? 23)") }
    var settings: [Data] = []
    if library.open(context, codec, nil) >= 0, library.read(facts, context) >= 0, let p = facts.load(fromByteOffset: 16, as: UnsafePointer<UInt8>?.self) {
      settings = Self.units(UnsafeBufferPointer(start: p, count: Int(facts.load(fromByteOffset: 24, as: Int32.self)))).map { Data($0) }.filter { [7, 8].contains($0[0] & 31) }
    }
    var gone: UnsafeMutableRawPointer? = facts; library.freeFacts(&gone)
    let first = settings.filter { $0[0] & 31 == 7 }, second = settings.filter { $0[0] & 31 == 8 }
    guard let one = first.first, one.count > 3, let frame else { return nil }
    func sized(_ d: Data) -> Data { Data([UInt8(d.count >> 8), UInt8(d.count & 255)]) + d }
    let box = Data([1, one[1], one[2], one[3], 0xff, 0xe0 | UInt8(first.count)]) + first.reduce(Data()) { $0 + sized($1) } + [UInt8(second.count)] + second.reduce(Data()) { $0 + sized($1) }
    format = CMFormatDescription(_mediaType: .video, subType: .h264, dimensions: .init(width: width, height: height), facts: [
      kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms as String: ["avcC": box as NSData] as NSDictionary, kCVImageBufferYCbCrMatrixKey as String: kCVImageBufferYCbCrMatrix_ITU_R_709_2,
      kCVImageBufferColorPrimariesKey as String: kCVImageBufferColorPrimaries_ITU_R_709_2, kCVImageBufferTransferFunctionKey as String: kCVImageBufferTransferFunction_ITU_R_709_2], parameterSets: first + second)
    for (at, v) in [(104, width), (108, height), (116, pixels)] { frame.storeBytes(of: v, toByteOffset: at, as: Int32.self) }
    guard library.fill(frame, 0) >= 0 else { return nil }
  }
  deinit { library.close(&context); library.freePacket(&packet); library.freeFrame(&frame) }

  /// The parts of a stream that has markers between them
  private static func units(_ b: UnsafeBufferPointer<UInt8>) -> [Slice<UnsafeBufferPointer<UInt8>>] {
    var starts: [(mark: Int, body: Int)] = [], i = 0
    while i + 2 < b.count { if b[i + 2] > 1 { i += 3 } else if b[i] == 0 && b[i + 1] == 0 && b[i + 2] == 1 { starts.append((i > 0 && b[i - 1] == 0 ? i - 1 : i, i + 3)); i += 3 } else { i += 1 } }
    return starts.indices.map { b[starts[$0].body..<($0 + 1 < starts.count ? starts[$0 + 1].mark : b.count)] }.filter { !$0.isEmpty }
  }

  /// One picture's data, each part with its length in front, and whether it stands on its own. nil if it failed.
  func encode(_ b: CVPixelBuffer, whole: Bool, bits: Int?) -> (Data, Bool)? {
    guard let context, let frame, let packet, library.writable(frame) >= 0 else { return nil }
    let size = (Int32(CVPixelBufferGetWidth(b)), Int32(CVPixelBufferGetHeight(b))), to = Rows(frame: frame), yuv = library.pixels("yuv420p"); var done = false
    CVPixelBufferLockBaseAddress(b, .readOnly); defer { CVPixelBufferUnlockBaseAddress(b, .readOnly) }
    if let (name, full) = known(CVPixelBufferGetPixelFormatType(b)) {
      let matrix = name == "bgra" ? nil : CVBufferCopyAttachment(b, kCVImageBufferYCbCrMatrixKey, nil) as? NSString
      let space = matrix == kCVImageBufferYCbCrMatrix_ITU_R_601_4 ? VideoLibrary.bt601 : matrix == kCVImageBufferYCbCrMatrix_ITU_R_2020 ? VideoLibrary.bt2020 : VideoLibrary.bt709
      done = scaler.change(Rows(b), size, library.pixels(name), full: full, to, (width, height), yuv, full: false, from: space, to: VideoLibrary.bt709)
    } else if var bytes = b._simRGBA() {
      done = bytes.withUnsafeMutableBufferPointer { scaler.change(Rows($0.baseAddress!, Int(size.0) * 4), size, library.pixels("rgba"), full: true, to, (width, height), yuv, full: false, from: VideoLibrary.bt709, to: VideoLibrary.bt709) }
    }
    guard done else { return nil }
    if let bits { _ = library.set(context, "b", "\(bits)", 0) }   // may change on the way
    frame.storeBytes(of: number, toByteOffset: 136, as: Int64.self); number += 1
    frame.storeBytes(of: whole ? 1 : 0, toByteOffset: library.version < 62 ? 124 : 120, as: Int32.self)
    guard library.sendFrame(context, frame) >= 0, library.receivePacket(context, packet) >= 0 else { return nil }
    defer { library.drop(packet) }
    guard let p = packet.load(fromByteOffset: 24, as: UnsafePointer<UInt8>?.self) else { return nil }
    var data = Data()
    for u in Self.units(UnsafeBufferPointer(start: p, count: Int(packet.load(fromByteOffset: 32, as: Int32.self)))) where ![7, 8, 9].contains(u.first! & 31) {
      withUnsafeBytes(of: UInt32(u.count).bigEndian) { data.append(contentsOf: $0) }; data.append(contentsOf: u)
    }
    return (data, packet.load(fromByteOffset: 40, as: Int32.self) & 1 == 1)
  }
}
