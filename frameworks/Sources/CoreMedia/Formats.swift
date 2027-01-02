import Foundation

public typealias FourCharCode = UInt32
public typealias CMMediaType = FourCharCode
public typealias CMVideoCodecType = FourCharCode
public typealias CMPixelFormatType = FourCharCode
private func code(_ s: String) -> FourCharCode { s.utf8.reduce(0) { $0 << 8 | FourCharCode($1) } }
public let kCMMediaType_Video = code("vide"), kCMMediaType_Audio = code("soun"), kCMMediaType_Muxed = code("muxx"), kCMMediaType_Text = code("text"), kCMMediaType_ClosedCaption = code("clcp"), kCMMediaType_Subtitle = code("sbtl"), kCMMediaType_TimeCode = code("tmcd"), kCMMediaType_Metadata = code("meta"), kCMMediaType_TaggedBufferGroup = code("tbgr")
public let kCMVideoCodecType_H264 = code("avc1"), kCMVideoCodecType_HEVC = code("hvc1"), kCMVideoCodecType_HEVCWithAlpha = code("muxa"), kCMVideoCodecType_JPEG = code("jpeg"), kCMVideoCodecType_MPEG4Video = code("mp4v"), kCMVideoCodecType_MPEG2Video = code("mp2v"), kCMVideoCodecType_H263 = code("h263"), kCMVideoCodecType_VP9 = code("vp09"), kCMVideoCodecType_AV1 = code("av01"), kCMVideoCodecType_DolbyVisionHEVC = code("dvh1"), kCMVideoCodecType_Animation = code("rle ")
public let kCMVideoCodecType_AppleProRes4444 = code("ap4h"), kCMVideoCodecType_AppleProRes4444XQ = code("ap4x"), kCMVideoCodecType_AppleProRes422 = code("apcn"), kCMVideoCodecType_AppleProRes422HQ = code("apch"), kCMVideoCodecType_AppleProRes422LT = code("apcs"), kCMVideoCodecType_AppleProRes422Proxy = code("apco"), kCMVideoCodecType_JPEG_OpenDML = code("dmb1"), kCMVideoCodecType_JPEG_XL = code("jxlc")
public let kCMPixelFormat_32ARGB: CMPixelFormatType = 32, kCMPixelFormat_32BGRA = code("BGRA"), kCMPixelFormat_24RGB: CMPixelFormatType = 24, kCMPixelFormat_16BE555: CMPixelFormatType = 16, kCMPixelFormat_16BE565 = code("B565"), kCMPixelFormat_16LE555 = code("L555"), kCMPixelFormat_16LE565 = code("L565"), kCMPixelFormat_422YpCbCr8 = code("2vuy"), kCMPixelFormat_8IndexedGray_WhiteIsZero: CMPixelFormatType = 40

public let kCMFormatDescriptionError_InvalidParameter: OSStatus = -12710, kCMFormatDescriptionError_AllocationFailed: OSStatus = -12711, kCMFormatDescriptionError_ValueNotAvailable: OSStatus = -12718
nonisolated(unsafe) public let kCMFormatDescriptionExtension_FormatName: CFString = "FormatName", kCMFormatDescriptionExtension_Depth: CFString = "Depth", kCMFormatDescriptionExtension_CleanAperture: CFString = "CVCleanAperture", kCMFormatDescriptionExtension_PixelAspectRatio: CFString = "CVPixelAspectRatio", kCMFormatDescriptionExtension_ColorPrimaries: CFString = "CVImageBufferColorPrimaries", kCMFormatDescriptionExtension_TransferFunction: CFString = "CVImageBufferTransferFunction", kCMFormatDescriptionExtension_YCbCrMatrix: CFString = "CVImageBufferYCbCrMatrix", kCMFormatDescriptionExtension_FullRangeVideo: CFString = "FullRangeVideo", kCMFormatDescriptionExtension_SampleDescriptionExtensionAtoms: CFString = "SampleDescriptionExtensionAtoms", kCMFormatDescriptionExtension_BytesPerRow: CFString = "CVBytesPerRow", kCMFormatDescriptionExtension_VerbatimSampleDescription: CFString = "VerbatimSampleDescription"

/// What a track or a buffer holds: its kind, codec, size or sound layout, and further facts by name.
public final class CMFormatDescription: Hashable, @unchecked Sendable {
  public struct MediaType: RawRepresentable, Hashable, Sendable, CustomStringConvertible { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(string: String) { self.init(rawValue: code(string)) }
    public var description: String { letters(rawValue) }
    public static let video = Self(rawValue: kCMMediaType_Video), audio = Self(rawValue: kCMMediaType_Audio), muxed = Self(rawValue: kCMMediaType_Muxed), text = Self(rawValue: kCMMediaType_Text), closedCaption = Self(rawValue: kCMMediaType_ClosedCaption), subtitle = Self(rawValue: kCMMediaType_Subtitle), timeCode = Self(rawValue: kCMMediaType_TimeCode), metadata = Self(rawValue: kCMMediaType_Metadata) }
  public struct MediaSubType: RawRepresentable, Hashable, Sendable, CustomStringConvertible { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(string: String) { self.init(rawValue: code(string)) }
    public var description: String { letters(rawValue) }
    public static let h264 = Self(rawValue: kCMVideoCodecType_H264), hevc = Self(rawValue: kCMVideoCodecType_HEVC), hevcWithAlpha = Self(rawValue: kCMVideoCodecType_HEVCWithAlpha), jpeg = Self(rawValue: kCMVideoCodecType_JPEG), mpeg4Video = Self(rawValue: kCMVideoCodecType_MPEG4Video), mpeg2Video = Self(rawValue: kCMVideoCodecType_MPEG2Video), av1 = Self(rawValue: kCMVideoCodecType_AV1), vp9 = Self(rawValue: kCMVideoCodecType_VP9), h263 = Self(rawValue: kCMVideoCodecType_H263)
    public static let proRes4444 = Self(rawValue: kCMVideoCodecType_AppleProRes4444), proRes422 = Self(rawValue: kCMVideoCodecType_AppleProRes422), proRes422HQ = Self(rawValue: kCMVideoCodecType_AppleProRes422HQ), proRes422LT = Self(rawValue: kCMVideoCodecType_AppleProRes422LT), proRes422Proxy = Self(rawValue: kCMVideoCodecType_AppleProRes422Proxy)
    public static let mpeg4AAC = Self(string: "aac "), linearPCM = Self(string: "lpcm"), appleLossless = Self(string: "alac"), opus = Self(string: "opus"), flac = Self(string: "flac"), ac3 = Self(string: "ac-3"), enhancedAC3 = Self(string: "ec-3"), mpegLayer3 = Self(string: ".mp3"), mpeg4AAC_HE = Self(string: "aach"), uLaw = Self(string: "ulaw"), aLaw = Self(string: "alaw"), webVTT = Self(string: "wvtt"), mobile3GPPText = Self(string: "tx3g")
    public static let pixelFormat_32ARGB = Self(rawValue: 32), pixelFormat_32BGRA = Self(string: "BGRA"), pixelFormat_24RGB = Self(rawValue: 24), pixelFormat_422YpCbCr8 = Self(string: "2vuy") }
  public let mediaType: MediaType, mediaSubType: MediaSubType, dimensions: CMVideoDimensions
  let sound: UnsafeMutablePointer<AudioStreamBasicDescription>?, cookie: Data?, facts: [String: AnyObject], sets: [Data], lengthSize: Int32, kept: [UnsafePointer<UInt8>]
  public init(_mediaType: MediaType, subType: MediaSubType, dimensions: CMVideoDimensions = CMVideoDimensions(), sound: AudioStreamBasicDescription? = nil, cookie: Data? = nil, facts: [String: AnyObject] = [:], parameterSets: [Data] = [], lengthSize: Int32 = 4) {
    mediaType = _mediaType; mediaSubType = subType; self.dimensions = dimensions; self.cookie = cookie; self.facts = facts; sets = parameterSets; self.lengthSize = lengthSize
    kept = (parameterSets + (cookie.map { [$0] } ?? [])).map { d in let p = UnsafeMutablePointer<UInt8>.allocate(capacity: max(1, d.count)); d.copyBytes(to: p, count: d.count); return UnsafePointer(p) }
    self.sound = sound.map { // The sound is the first part of a list of one format, which is what codecs with several (HE-AAC) have on iOS.
      let list = UnsafeMutablePointer<AudioFormatListItem>.allocate(capacity: 1); list.initialize(to: AudioFormatListItem(mASBD: $0, mChannelLayoutTag: 0))
      return UnsafeMutableRawPointer(list).assumingMemoryBound(to: AudioStreamBasicDescription.self)
    }
  }
  deinit { sound?.deallocate(); kept.forEach { $0.deallocate() } }
  public convenience init(mediaType: MediaType, mediaSubType: MediaSubType) throws { self.init(_mediaType: mediaType, subType: mediaSubType) }
  public convenience init(videoCodecType: MediaSubType, width: Int, height: Int) throws { self.init(_mediaType: .video, subType: videoCodecType, dimensions: .init(width: Int32(width), height: Int32(height))) }
  public convenience init(imageBuffer b: CVImageBuffer) throws { self.init(b) }
  public convenience init(audioStreamBasicDescription d: AudioStreamBasicDescription) throws { self.init(_mediaType: .audio, subType: .init(rawValue: d.mFormatID), sound: d) }
  public convenience init(h264ParameterSets sets: [Data], nalUnitHeaderLength: Int = 4) throws {
    guard let size = sets.first(where: { ($0.first ?? 0) & 31 == 7 }).flatMap({ ParameterSet.h264($0) }) else { throw NSError(domain: NSOSStatusErrorDomain, code: Int(kCMFormatDescriptionError_InvalidParameter)) }
    self.init(_mediaType: .video, subType: .h264, dimensions: size, parameterSets: sets, lengthSize: Int32(nalUnitHeaderLength))
  }
  convenience init(_ b: CVImageBuffer) {
    var facts: [String: AnyObject] = [:]
    for (k, v) in CVBufferCopyAttachments(b, .shouldPropagate) ?? [:] { if let k = k as? String { facts[k] = v as AnyObject } }
    facts[kCMFormatDescriptionExtension_BytesPerRow as String] = NSNumber(value: CVPixelBufferGetBytesPerRow(b))
    self.init(_mediaType: .video, subType: .init(rawValue: CVPixelBufferGetPixelFormatType(b)), dimensions: .init(width: Int32(CVPixelBufferGetWidth(b)), height: Int32(CVPixelBufferGetHeight(b))), facts: facts)
  }
  public var audioStreamBasicDescription: AudioStreamBasicDescription? { sound?.pointee }
  public var magicCookie: Data? { cookie }
  public func presentationDimensions(usePixelAspectRatio: Bool = true, useCleanAperture: Bool = true) -> CGSize { CMVideoFormatDescriptionGetPresentationDimensions(self, usePixelAspectRatio: usePixelAspectRatio, useCleanAperture: useCleanAperture) }
  public func matchesImageBuffer(_ b: CVImageBuffer) -> Bool { CMVideoFormatDescriptionMatchesImageBuffer(self, imageBuffer: b) }
  public static func == (a: CMFormatDescription, b: CMFormatDescription) -> Bool {
    a === b || (a.mediaType == b.mediaType && a.mediaSubType == b.mediaSubType && a.dimensions == b.dimensions && a.sound?.pointee == b.sound?.pointee && a.cookie == b.cookie && a.sets == b.sets && (a.facts as NSDictionary).isEqual(b.facts as NSDictionary))
  }
  public func hash(into h: inout Hasher) { h.combine(mediaType); h.combine(mediaSubType); h.combine(dimensions.width); h.combine(dimensions.height) }
}
private func letters(_ v: UInt32) -> String { "'" + String(decoding: [UInt8(v >> 24), UInt8(v >> 16 & 255), UInt8(v >> 8 & 255), UInt8(v & 255)], as: UTF8.self) + "'" }
public typealias CMVideoFormatDescription = CMFormatDescription
public typealias CMAudioFormatDescription = CMFormatDescription
public typealias CMTextFormatDescription = CMFormatDescription
public typealias CMMetadataFormatDescription = CMFormatDescription

@discardableResult public func CMFormatDescriptionCreate(allocator: CFAllocator?, mediaType: CMMediaType, mediaSubType: FourCharCode, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus { out.pointee = CMFormatDescription(_mediaType: .init(rawValue: mediaType), subType: .init(rawValue: mediaSubType), facts: named(extensions)); return 0 }
private func named(_ d: CFDictionary?) -> [String: AnyObject] { var r: [String: AnyObject] = [:]; for (k, v) in d ?? [:] { if let k = k as? String { r[k] = v as AnyObject } }; return r }
@discardableResult public func CMVideoFormatDescriptionCreate(allocator: CFAllocator?, codecType: CMVideoCodecType, width: Int32, height: Int32, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus {
  out.pointee = CMFormatDescription(_mediaType: .video, subType: .init(rawValue: codecType), dimensions: .init(width: width, height: height), facts: named(extensions)); return 0
}
@discardableResult public func CMVideoFormatDescriptionCreateForImageBuffer(allocator: CFAllocator?, imageBuffer: CVImageBuffer, formatDescriptionOut out: UnsafeMutablePointer<CMVideoFormatDescription?>) -> OSStatus { out.pointee = CMFormatDescription(imageBuffer); return 0 }
public func CMAudioFormatDescriptionCreate(allocator: CFAllocator?, asbd: UnsafePointer<AudioStreamBasicDescription>, layoutSize: Int, layout: UnsafeRawPointer?, magicCookieSize: Int, magicCookie: UnsafeRawPointer?, extensions: CFDictionary?, formatDescriptionOut out: UnsafeMutablePointer<CMAudioFormatDescription?>) -> OSStatus {
  out.pointee = CMFormatDescription(_mediaType: .audio, subType: .init(rawValue: asbd.pointee.mFormatID), sound: asbd.pointee, cookie: magicCookie.map { Data(bytes: $0, count: magicCookieSize) }, facts: named(extensions),
    parameterSets: layout.map { layoutSize > 0 ? [Data(bytes: $0, count: layoutSize)] : [] } ?? []); return 0
}
public func CMAudioFormatDescriptionGetMagicCookie(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafeRawPointer? { sizeOut?.pointee = d.cookie?.count ?? 0; return d.cookie == nil ? nil : d.kept.last.map { UnsafeRawPointer($0) } }
private func sets(_ count: Int, _ p: UnsafePointer<UnsafePointer<UInt8>>, _ sizes: UnsafePointer<Int>) -> [Data] { (0..<count).map { Data(bytes: p[$0], count: sizes[$0]) } }
@discardableResult public func CMVideoFormatDescriptionCreateFromH264ParameterSets(allocator: CFAllocator?, parameterSetCount: Int, parameterSetPointers: UnsafePointer<UnsafePointer<UInt8>>, parameterSetSizes: UnsafePointer<Int>, nalUnitHeaderLength: Int32, formatDescriptionOut out: UnsafeMutablePointer<CMFormatDescription?>) -> OSStatus {
  guard let d = try? CMFormatDescription(h264ParameterSets: sets(parameterSetCount, parameterSetPointers, parameterSetSizes), nalUnitHeaderLength: Int(nalUnitHeaderLength)) else { return kCMFormatDescriptionError_InvalidParameter }
  out.pointee = d; return 0
}
@discardableResult public func CMVideoFormatDescriptionGetH264ParameterSetAtIndex(_ d: CMFormatDescription, parameterSetIndex i: Int, parameterSetPointerOut: UnsafeMutablePointer<UnsafePointer<UInt8>?>?, parameterSetSizeOut: UnsafeMutablePointer<Int>?, parameterSetCountOut: UnsafeMutablePointer<Int>?, nalUnitHeaderLengthOut: UnsafeMutablePointer<Int32>?) -> OSStatus {
  guard d.mediaSubType == .h264, !d.sets.isEmpty else { return kCMFormatDescriptionError_InvalidParameter }
  parameterSetCountOut?.pointee = d.sets.count; nalUnitHeaderLengthOut?.pointee = d.lengthSize
  guard d.sets.indices.contains(i) else { return parameterSetPointerOut == nil && parameterSetSizeOut == nil ? 0 : kCMFormatDescriptionError_InvalidParameter }
  // The bytes have to live as long as the description
  parameterSetPointerOut?.pointee = d.kept[i]; parameterSetSizeOut?.pointee = d.sets[i].count; return 0
}
public func CMFormatDescriptionGetMediaType(_ d: CMFormatDescription) -> CMMediaType { d.mediaType.rawValue }
public func CMFormatDescriptionGetMediaSubType(_ d: CMFormatDescription) -> FourCharCode { d.mediaSubType.rawValue }
public func CMFormatDescriptionGetExtensions(_ d: CMFormatDescription) -> CFDictionary? { d.facts.isEmpty ? nil : d.facts as NSDictionary }
public func CMFormatDescriptionGetExtension(_ d: CMFormatDescription, extensionKey: CFString) -> CFTypeRef? { d.facts[extensionKey as String] }
public func CMFormatDescriptionEqual(_ a: CMFormatDescription?, otherFormatDescription b: CMFormatDescription?) -> Bool { a == b }
public func CMFormatDescriptionGetTypeID() -> CFTypeID { 0x434D46 }
public func CMVideoFormatDescriptionGetDimensions(_ d: CMVideoFormatDescription) -> CMVideoDimensions { d.dimensions }
public func CMVideoFormatDescriptionGetPresentationDimensions(_ d: CMVideoFormatDescription, usePixelAspectRatio: Bool, useCleanAperture: Bool) -> CGSize {
  var s = CGSize(width: Int(d.dimensions.width), height: Int(d.dimensions.height))
  func n(_ v: AnyObject?, _ k: String) -> Double? { ((v as? NSDictionary)?.object(forKey: k as NSString) as? NSNumber)?.doubleValue }
  let clean = d.facts[kCMFormatDescriptionExtension_CleanAperture as String], shape = d.facts[kCMFormatDescriptionExtension_PixelAspectRatio as String]
  if useCleanAperture, let w = n(clean, "Width"), let h = n(clean, "Height") { s = CGSize(width: w, height: h) }
  if usePixelAspectRatio, let h = n(shape, "HorizontalSpacing"), let v = n(shape, "VerticalSpacing"), v > 0 { s.width *= CGFloat(h / v) }
  return s
}
public func CMVideoFormatDescriptionGetCleanAperture(_ d: CMVideoFormatDescription, originIsAtTopLeft: Bool) -> CGRect {
  let s = CMVideoFormatDescriptionGetPresentationDimensions(d, usePixelAspectRatio: false, useCleanAperture: true); return CGRect(x: (CGFloat(d.dimensions.width) - s.width) / 2, y: (CGFloat(d.dimensions.height) - s.height) / 2, width: s.width, height: s.height)
}
public func CMVideoFormatDescriptionMatchesImageBuffer(_ d: CMVideoFormatDescription, imageBuffer b: CVImageBuffer) -> Bool { d.mediaSubType.rawValue == CVPixelBufferGetPixelFormatType(b) && Int(d.dimensions.width) == CVPixelBufferGetWidth(b) && Int(d.dimensions.height) == CVPixelBufferGetHeight(b) }
public func CMAudioFormatDescriptionGetStreamBasicDescription(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioStreamBasicDescription>? { d.sound.map { UnsafePointer($0) } }
public func CMAudioFormatDescriptionGetFormatList(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafePointer<AudioFormatListItem>? {
  sizeOut?.pointee = d.sound == nil ? 0 : MemoryLayout<AudioFormatListItem>.size
  guard let sound = d.sound else { return nil }
  let list = UnsafeMutableRawPointer(sound).assumingMemoryBound(to: AudioFormatListItem.self), channels = sound.pointee.mChannelsPerFrame
  list.pointee.mChannelLayoutTag = CMAudioFormatDescriptionGetChannelLayout(d, sizeOut: nil)?.pointee.mChannelLayoutTag
    ?? (channels == 1 ? kAudioChannelLayoutTag_Mono : channels == 2 ? kAudioChannelLayoutTag_Stereo : kAudioChannelLayoutTag_Unknown | channels)
  return UnsafePointer(list)
}
public func CMAudioFormatDescriptionGetRichestDecodableFormat(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioFormatListItem>? { CMAudioFormatDescriptionGetFormatList(d, sizeOut: nil) }
public func CMAudioFormatDescriptionGetMostCompatibleFormat(_ d: CMAudioFormatDescription) -> UnsafePointer<AudioFormatListItem>? { CMAudioFormatDescriptionGetFormatList(d, sizeOut: nil) }
public func CMAudioFormatDescriptionEqual(_ a: CMAudioFormatDescription, otherFormatDescription b: CMAudioFormatDescription, equalityMask: UInt32, equalityMaskOut: UnsafeMutablePointer<UInt32>?) -> Bool { a == b }

/// The picture size written in the first facts of an H.264 stream.
enum ParameterSet {
  static func h264(_ data: Data) -> CMVideoDimensions? {
    var bytes: [UInt8] = [], zeros = 0
    for b in data { if zeros >= 2 && b == 3 { zeros = 0; continue }; zeros = b == 0 ? zeros + 1 : 0; bytes.append(b) }
    guard bytes.count > 4 else { return nil }
    var at = 32, broken = false; let profile = bytes[1]
    func bit() -> Int { guard at / 8 < bytes.count else { broken = true; return 1 }; defer { at += 1 }; return Int(bytes[at / 8] >> (7 - at % 8)) & 1 }
    func number() -> Int { var n = 0; while bit() == 0 && !broken && n < 32 { n += 1 }; var v = 0; for _ in 0..<n { v = v << 1 | bit() }; return (1 << n) - 1 + v }
    func signed() -> Int { let v = number(); return v & 1 == 1 ? (v + 1) / 2 : -(v / 2) }
    _ = number(); var chroma = 1
    if [100, 110, 122, 244, 44, 83, 86, 118, 128, 138, 139, 134, 135].contains(profile) {
      chroma = number(); if chroma == 3 { _ = bit() }; _ = number(); _ = number(); _ = bit()
      if bit() == 1 { for i in 0..<(chroma == 3 ? 12 : 8) where bit() == 1 { var last = 8, next = 8; for _ in 0..<(i < 6 ? 16 : 64) { if next != 0 { next = (last + signed() + 256) % 256 }; last = next == 0 ? last : next } } }
    }
    _ = number(); let order = number()
    if order == 0 { _ = number() } else if order == 1 { _ = bit(); _ = signed(); _ = signed(); for _ in 0..<min(255, number()) { _ = signed() } }
    _ = number(); _ = bit()
    var w = (number() + 1) * 16, h = (number() + 1); let whole = bit(); h *= 16 * (2 - whole); if whole == 0 { _ = bit() }; _ = bit()
    if bit() == 1 { let l = number(), r = number(), t = number(), b = number(), x = chroma == 1 || chroma == 2 ? 2 : 1, y = (chroma == 1 ? 2 : 1) * (2 - whole); w -= (l + r) * x; h -= (t + b) * y }
    return broken || w <= 0 || h <= 0 ? nil : CMVideoDimensions(width: Int32(w), height: Int32(h))
  }
}
/// The arrangement of a sound's channels, or nil when the description was made without one. A sound keeps it where a video keeps its parameter sets.
public func CMAudioFormatDescriptionGetChannelLayout(_ d: CMAudioFormatDescription, sizeOut: UnsafeMutablePointer<Int>?) -> UnsafePointer<AudioChannelLayout>? {
  let kept = d.mediaType == .audio ? d.sets.first : nil
  sizeOut?.pointee = kept?.count ?? 0
  return kept == nil ? nil : UnsafeRawPointer(d.kept[0]).assumingMemoryBound(to: AudioChannelLayout.self)
}
