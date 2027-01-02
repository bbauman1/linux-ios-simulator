@_exported import CoreMedia
@_exported import CoreVideo
import Foundation
import ImageIO

// Changing pictures between formats and sizes works. H.264 and JPEG can be made, and H.264, HEVC, MPEG-4, AV1, VP9 and JPEG read: Codec.swift. Others report that there is no encoder or decoder, as Apple's do on a device without one.

public typealias VTSession = AnyObject
public let kVTPropertyNotSupportedErr: OSStatus = -12900, kVTPropertyReadOnlyErr: OSStatus = -12901, kVTParameterErr: OSStatus = -12902, kVTInvalidSessionErr: OSStatus = -12903, kVTAllocationFailedErr: OSStatus = -12904, kVTPixelTransferNotSupportedErr: OSStatus = -12905, kVTCouldNotFindVideoDecoderErr: OSStatus = -12906, kVTCouldNotCreateInstanceErr: OSStatus = -12907, kVTCouldNotFindVideoEncoderErr: OSStatus = -12908, kVTVideoDecoderBadDataErr: OSStatus = -12909, kVTVideoDecoderUnsupportedDataFormatErr: OSStatus = -12910, kVTVideoDecoderMalfunctionErr: OSStatus = -12911, kVTVideoEncoderMalfunctionErr: OSStatus = -12912, kVTVideoDecoderNotAvailableNowErr: OSStatus = -12913, kVTPixelRotationNotSupportedErr: OSStatus = -12914, kVTVideoEncoderNotAvailableNowErr: OSStatus = -12915, kVTFormatDescriptionChangeNotSupportedErr: OSStatus = -12916, kVTInsufficientSourceColorDataErr: OSStatus = -12917
public struct VTEncodeInfoFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let asynchronous = Self(rawValue: 1), frameDropped = Self(rawValue: 2) }
public struct VTDecodeInfoFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let asynchronous = Self(rawValue: 1), frameDropped = Self(rawValue: 2), imageBufferModifiable = Self(rawValue: 4) }
public struct VTDecodeFrameFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let _EnableAsynchronousDecompression = Self(rawValue: 1), _DoNotOutputFrame = Self(rawValue: 2), _1xRealTimePlayback = Self(rawValue: 4), _EnableTemporalProcessing = Self(rawValue: 8) }

/// What is set on a session by name.
public class _Session: @unchecked Sendable { let lock = NSLock(); var set: [String: AnyObject] = [:], valid = true }
@discardableResult public func VTSessionSetProperty(_ s: VTSession, key: CFString, value: CFTypeRef?) -> OSStatus { guard let s = s as? _Session, s.valid else { return kVTInvalidSessionErr }; s.lock.withLock { s.set[key as String] = value }; return 0 }
@discardableResult public func VTSessionSetProperties(_ s: VTSession, propertyDictionary d: CFDictionary) -> OSStatus { for (k, v) in d { if let k = k as? NSString { let r = VTSessionSetProperty(s, key: k, value: v as AnyObject); if r != 0 { return r } } }; return 0 }
public func VTSessionCopyProperty(_ s: VTSession, key: CFString, allocator: CFAllocator?, valueOut: UnsafeMutableRawPointer?) -> OSStatus {
  guard let s = s as? _Session, s.valid else { return kVTInvalidSessionErr }; guard let v = s.lock.withLock({ s.set[key as String] }) else { return kVTPropertyNotSupportedErr }
  valueOut?.assumingMemoryBound(to: CFTypeRef?.self).pointee = v; return 0
}

// MARK: Pictures

@discardableResult public func VTCreateCGImageFromCVPixelBuffer(_ b: CVPixelBuffer, options: CFDictionary?, imageOut out: UnsafeMutablePointer<CGImage?>) -> OSStatus {
  guard let bytes = b._simRGBA() else { return kVTPixelTransferNotSupportedErr }; let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
  guard let from = CGDataProvider(data: Data(bytes) as NSData) else { return kVTAllocationFailedErr }
  out.pointee = CGImage(width: w, height: h, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: from, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
  return out.pointee == nil ? kVTAllocationFailedErr : 0
}
nonisolated(unsafe) public let kVTPixelTransferPropertyKey_ScalingMode: CFString = "ScalingMode", kVTScalingMode_Normal: CFString = "Normal", kVTScalingMode_CropSourceToCleanAperture: CFString = "CropSourceToCleanAperture", kVTScalingMode_Letterbox: CFString = "Letterbox", kVTScalingMode_Trim: CFString = "Trim", kVTPixelTransferPropertyKey_RealTime: CFString = "RealTime", kVTPixelTransferPropertyKey_DownsamplingMode: CFString = "DownsamplingMode"
public final class VTPixelTransferSession: _Session, @unchecked Sendable {}
@discardableResult public func VTPixelTransferSessionCreate(allocator: CFAllocator?, pixelTransferSessionOut out: UnsafeMutablePointer<VTPixelTransferSession?>) -> OSStatus { out.pointee = VTPixelTransferSession(); return 0 }
public func VTPixelTransferSessionInvalidate(_ s: VTPixelTransferSession) { s.valid = false }
@discardableResult public func VTPixelTransferSessionTransferImage(_ s: VTPixelTransferSession, from: CVPixelBuffer, to: CVPixelBuffer) -> OSStatus {
  guard s.valid else { return kVTInvalidSessionErr }; var picture: CGImage?; let r = VTCreateCGImageFromCVPixelBuffer(from, options: nil, imageOut: &picture); guard r == 0, let picture else { return r }
  let mode = s.lock.withLock { s.set["ScalingMode"] as? NSString }, w = CGFloat(CVPixelBufferGetWidth(to)), h = CGFloat(CVPixelBufferGetHeight(to)); var place = CGRect(x: 0, y: 0, width: w, height: h)
  if mode == kVTScalingMode_Letterbox || mode == kVTScalingMode_Trim { let a = w / CGFloat(picture.width), b = h / CGFloat(picture.height), k = mode == kVTScalingMode_Trim ? max(a, b) : min(a, b), s = CGSize(width: k * CGFloat(picture.width), height: k * CGFloat(picture.height)); place = CGRect(x: (w - s.width) / 2, y: (h - s.height) / 2, width: s.width, height: s.height) }
  return paint(picture, place, .up, to)
}
private func paint(_ picture: CGImage, _ place: CGRect, _ turn: Turn, _ to: CVPixelBuffer) -> OSStatus {
  let w = CVPixelBufferGetWidth(to), h = CVPixelBufferGetHeight(to); var bytes = [UInt8](repeating: 0, count: w * h * 4)
  bytes.withUnsafeMutableBytes { p in
    guard let c = CGContext(data: p.baseAddress, width: w, height: h, bitsPerComponent: 8, bytesPerRow: w * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return }
    c.interpolationQuality = .high; c.translateBy(x: place.midX, y: place.midY); c.rotate(by: -CGFloat(turn.rawValue) * .pi / 2); let flat = turn.rawValue % 2 == 0, s = flat ? place.size : CGSize(width: place.height, height: place.width)
    c.draw(picture, in: CGRect(x: -s.width / 2, y: -s.height / 2, width: s.width, height: s.height))
  }
  return to._simFill(rgba: bytes, rowBytes: w * 4) ? 0 : kVTPixelTransferNotSupportedErr
}
private enum Turn: Int { case up, right, down, left }
nonisolated(unsafe) public let kVTPixelRotationPropertyKey_Rotation: CFString = "Rotation", kVTRotation_0: CFString = "0", kVTRotation_CW90: CFString = "CW90", kVTRotation_180: CFString = "180", kVTRotation_CCW90: CFString = "CCW90"
public final class VTPixelRotationSession: _Session, @unchecked Sendable {}
@discardableResult public func VTPixelRotationSessionCreate(_ allocator: CFAllocator?, _ out: UnsafeMutablePointer<VTPixelRotationSession?>) -> OSStatus { out.pointee = VTPixelRotationSession(); return 0 }
public func VTPixelRotationSessionInvalidate(_ s: VTPixelRotationSession) { s.valid = false }
@discardableResult public func VTPixelRotationSessionRotateImage(_ s: VTPixelRotationSession, _ from: CVPixelBuffer, _ to: CVPixelBuffer) -> OSStatus {
  guard s.valid else { return kVTInvalidSessionErr }; var picture: CGImage?; let r = VTCreateCGImageFromCVPixelBuffer(from, options: nil, imageOut: &picture); guard r == 0, let picture else { return r }
  let turn: Turn = switch s.lock.withLock({ (s.set["Rotation"] as? NSString)?.description }) { case "CW90": .right; case "180": .down; case "CCW90": .left; default: .up }
  return paint(picture, CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(to), height: CVPixelBufferGetHeight(to)), turn, to)
}

// MARK: Compressing

nonisolated(unsafe) public let kVTCompressionPropertyKey_RealTime: CFString = "RealTime", kVTCompressionPropertyKey_ProfileLevel: CFString = "ProfileLevel", kVTCompressionPropertyKey_AverageBitRate: CFString = "AverageBitRate", kVTCompressionPropertyKey_DataRateLimits: CFString = "DataRateLimits", kVTCompressionPropertyKey_MaxKeyFrameInterval: CFString = "MaxKeyFrameInterval", kVTCompressionPropertyKey_MaxKeyFrameIntervalDuration: CFString = "MaxKeyFrameIntervalDuration", kVTCompressionPropertyKey_AllowFrameReordering: CFString = "AllowFrameReordering", kVTCompressionPropertyKey_AllowTemporalCompression: CFString = "AllowTemporalCompression", kVTCompressionPropertyKey_ExpectedFrameRate: CFString = "ExpectedFrameRate", kVTCompressionPropertyKey_Quality: CFString = "Quality", kVTCompressionPropertyKey_H264EntropyMode: CFString = "H264EntropyMode", kVTCompressionPropertyKey_ConstantBitRate: CFString = "ConstantBitRate", kVTCompressionPropertyKey_MaxFrameDelayCount: CFString = "MaxFrameDelayCount", kVTCompressionPropertyKey_ColorPrimaries: CFString = "ColorPrimaries", kVTCompressionPropertyKey_TransferFunction: CFString = "TransferFunction", kVTCompressionPropertyKey_YCbCrMatrix: CFString = "YCbCrMatrix"
nonisolated(unsafe) public let kVTProfileLevel_H264_Baseline_AutoLevel: CFString = "H264_Baseline_AutoLevel", kVTProfileLevel_H264_Main_AutoLevel: CFString = "H264_Main_AutoLevel", kVTProfileLevel_H264_High_AutoLevel: CFString = "H264_High_AutoLevel", kVTProfileLevel_H264_Baseline_3_1: CFString = "H264_Baseline_3_1", kVTProfileLevel_H264_Main_4_0: CFString = "H264_Main_4_0", kVTProfileLevel_H264_High_4_1: CFString = "H264_High_4_1", kVTProfileLevel_HEVC_Main_AutoLevel: CFString = "HEVC_Main_AutoLevel", kVTProfileLevel_HEVC_Main10_AutoLevel: CFString = "HEVC_Main10_AutoLevel", kVTH264EntropyMode_CAVLC: CFString = "CAVLC", kVTH264EntropyMode_CABAC: CFString = "CABAC", kVTEncodeFrameOptionKey_ForceKeyFrame: CFString = "ForceKeyFrame"
public typealias VTCompressionOutputCallback = @Sendable (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, OSStatus, VTEncodeInfoFlags, CMSampleBuffer?) -> Void
public typealias VTCompressionOutputHandler = (OSStatus, VTEncodeInfoFlags, CMSampleBuffer?) -> Void
public final class VTCompressionSession: _Session, @unchecked Sendable {
  let width: Int32, height: Int32, done: VTCompressionOutputCallback?, context: UnsafeMutableRawPointer?, kind: CMVideoCodecType, attributes: CFDictionary?
  /// Made for the first picture, when all settings are known. One thread at a time uses it.
  var encoder: VideoEncoder?; let work = NSRecursiveLock()
  lazy var pool: CVPixelBufferPool? = {
    let a = NSMutableDictionary(dictionary: (attributes as? [AnyHashable: Any]) ?? [:]); a[kCVPixelBufferWidthKey] = NSNumber(value: width); a[kCVPixelBufferHeightKey] = NSNumber(value: height)
    a[kCVPixelBufferPixelFormatTypeKey] = (a[kCVPixelBufferPixelFormatTypeKey] as? NSArray)?.firstObject ?? a[kCVPixelBufferPixelFormatTypeKey] ?? NSNumber(value: kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)
    var p: CVPixelBufferPool?; CVPixelBufferPoolCreate(nil, nil, a, &p); return p
  }()
  init(_ w: Int32, _ h: Int32, _ d: VTCompressionOutputCallback?, _ c: UnsafeMutableRawPointer?, _ k: CMVideoCodecType, _ a: CFDictionary?) { width = w; height = h; done = d; context = c; kind = k; attributes = a }
  func number(_ k: String) -> Double? { lock.withLock { (set[k] as? NSNumber)?.doubleValue } }
  var bits: Int? { (number("AverageBitRate") ?? number("ConstantBitRate") ?? number("kVTCompressionPropertyKey_VariableBitRate")).flatMap { $0 > 0 ? Int($0) : nil } }
  /// With the lock `work`
  func prepared() -> VideoEncoder? {
    if let encoder { return encoder }
    let rate = max(1, min(240, Int((number("ExpectedFrameRate") ?? 30).rounded()))), words = (lock.withLock { set["ProfileLevel"] as? NSString }.map { $0 as String } ?? "").components(separatedBy: "_")
    let each = number("MaxKeyFrameInterval").flatMap { $0 > 0 ? Int($0) : nil } ?? 250, seconds = number("MaxKeyFrameIntervalDuration").flatMap { $0 > 0 ? max(1, Int($0 * Double(rate))) : nil } ?? each
    let alone = lock.withLock { set["AllowTemporalCompression"] as? NSNumber }?.boolValue == false, level = words.count > 1 ? words.suffix(2) : []
    encoder = VideoEncoder(width, height, .init(bits: bits, interval: alone ? 1 : min(each, seconds), rate: rate, profile: words.contains { $0.hasSuffix("Baseline") } ? "baseline" : words.contains("Main") ? "main" : words.contains { $0.hasSuffix("High") } ? "high" : nil,
      level: level.allSatisfy { Int($0) != nil } && !level.isEmpty ? level.joined(separator: ".") : nil, quality: number("Quality"), plainEntropy: lock.withLock { set["H264EntropyMode"] as? NSString } == kVTH264EntropyMode_CAVLC))
    return encoder
  }
}
@discardableResult public func VTCompressionSessionCreate(allocator: CFAllocator?, width: Int32, height: Int32, codecType: CMVideoCodecType, encoderSpecification: CFDictionary?, imageBufferAttributes: CFDictionary?, compressedDataAllocator: CFAllocator?, outputCallback: VTCompressionOutputCallback?, refcon: UnsafeMutableRawPointer?, compressionSessionOut out: UnsafeMutablePointer<VTCompressionSession?>) -> OSStatus {
  guard width > 0, height > 0 else { return kVTParameterErr }; guard codecType == kCMVideoCodecType_JPEG || VideoEncoder.knows(codecType) else { return kVTCouldNotFindVideoEncoderErr }
  out.pointee = VTCompressionSession(width, height, outputCallback, refcon, codecType, imageBufferAttributes); return 0
}
@discardableResult public func VTCompressionSessionPrepareToEncodeFrames(_ s: VTCompressionSession) -> OSStatus { s.valid ? 0 : kVTInvalidSessionErr }
/// Pictures of the kind that was asked for when the session was made, in its size
public func VTCompressionSessionGetPixelBufferPool(_ s: VTCompressionSession) -> CVPixelBufferPool? { s.work.withLock { s.valid ? s.pool : nil } }
@discardableResult public func VTCopySupportedPropertyDictionaryForEncoder(width: Int32, height: Int32, codecType: CMVideoCodecType, encoderSpecification: CFDictionary? = nil, encoderIDOut: UnsafeMutablePointer<CFString?>? = nil, supportedPropertiesOut: UnsafeMutablePointer<CFDictionary?>? = nil) -> OSStatus {
  guard codecType == kCMVideoCodecType_JPEG || VideoEncoder.knows(codecType) else { return kVTCouldNotFindVideoEncoderErr }
  let names = codecType == kCMVideoCodecType_JPEG ? ["Quality"] : ["RealTime", "ProfileLevel", "AverageBitRate", "ConstantBitRate", "MaxKeyFrameInterval", "MaxKeyFrameIntervalDuration", "AllowTemporalCompression", "ExpectedFrameRate", "Quality", "H264EntropyMode"]
  encoderIDOut?.pointee = codecType == kCMVideoCodecType_JPEG ? "tapsim.jpeg" : "tapsim.h264"
  supportedPropertiesOut?.pointee = Dictionary(uniqueKeysWithValues: names.map { ($0, ["PropertyType": "Number", "ReadWriteStatus": "ReadWrite"]) }) as NSDictionary; return 0
}
@discardableResult public func VTCompressionSessionCompleteFrames(_ s: VTCompressionSession, untilPresentationTimeStamp: CMTime) -> OSStatus { s.valid ? 0 : kVTInvalidSessionErr }
public func VTCompressionSessionInvalidate(_ s: VTCompressionSession) { s.valid = false }
@discardableResult public func VTCompressionSessionEncodeFrame(_ s: VTCompressionSession, imageBuffer: CVImageBuffer, presentationTimeStamp: CMTime, duration: CMTime, frameProperties: CFDictionary?, sourceFrameRefcon: UnsafeMutableRawPointer?, infoFlagsOut: UnsafeMutablePointer<VTEncodeInfoFlags>?) -> OSStatus {
  VTCompressionSessionEncodeFrame(s, imageBuffer: imageBuffer, presentationTimeStamp: presentationTimeStamp, duration: duration, frameProperties: frameProperties, infoFlagsOut: infoFlagsOut) { s.done?(s.context, sourceFrameRefcon, $0, $1, $2) }
}
@discardableResult public func VTCompressionSessionEncodeFrame(_ s: VTCompressionSession, imageBuffer: CVImageBuffer, presentationTimeStamp: CMTime, duration: CMTime, frameProperties: CFDictionary?, infoFlagsOut: UnsafeMutablePointer<VTEncodeInfoFlags>?, outputHandler: @escaping VTCompressionOutputHandler) -> OSStatus {
  guard s.valid else { return kVTInvalidSessionErr }; infoFlagsOut?.pointee = []
  if s.kind != kCMVideoCodecType_JPEG {
    s.work.lock(); let encoder = s.prepared(), made = encoder?.encode(imageBuffer, whole: (frameProperties?.object(forKey: kVTEncodeFrameOptionKey_ForceKeyFrame) as? NSNumber)?.boolValue ?? false, bits: s.bits); s.work.unlock()
    guard let encoder, let (data, whole) = made else { return kVTVideoEncoderMalfunctionErr }
    let sample = try? CMSampleBuffer(dataBuffer: CMBlockBuffer(copying: data), formatDescription: encoder.format, numSamples: 1, sampleTimings: [.init(duration: duration, presentationTimeStamp: presentationTimeStamp, decodeTimeStamp: .invalid)], sampleSizes: [data.count])
    if let notes = sample?.sampleAttachments.first { notes[.dependsOnOthers] = !whole; if !whole { notes[.notSync] = true } }
    outputHandler(0, [], sample); return 0
  }
  var picture: CGImage?; let r = VTCreateCGImageFromCVPixelBuffer(imageBuffer, options: nil, imageOut: &picture); guard r == 0, let picture else { return r }
  let data = NSMutableData(), quality = s.lock.withLock { s.set["Quality"] as? NSNumber } ?? 0.7
  guard let w = CGImageDestinationCreateWithData(data, "public.jpeg", 1, nil) else { return kVTVideoEncoderMalfunctionErr }; CGImageDestinationAddImage(w, picture, ["kCGImageDestinationLossyCompressionQuality": quality] as NSDictionary); guard CGImageDestinationFinalize(w) else { return kVTVideoEncoderMalfunctionErr }
  let block = CMBlockBuffer(copying: data as Data), format = CMFormatDescription(_mediaType: .video, subType: .jpeg, dimensions: .init(width: s.width, height: s.height))
  outputHandler(0, [], try? CMSampleBuffer(dataBuffer: block, formatDescription: format, numSamples: 1, sampleTimings: [.init(duration: duration, presentationTimeStamp: presentationTimeStamp, decodeTimeStamp: .invalid)], sampleSizes: [data.length])); return 0
}
@discardableResult public func VTCopyVideoEncoderList(_ options: CFDictionary?, _ out: UnsafeMutablePointer<CFArray?>) -> OSStatus { 
  let all = [("JPEG", kCMVideoCodecType_JPEG)] + (VideoEncoder.knows(kCMVideoCodecType_H264) ? [("H.264", kCMVideoCodecType_H264)] : [])
  out.pointee = all.map { ["CodecName": $0.0, "CodecType": NSNumber(value: $0.1), "EncoderName": $0.0, "DisplayName": $0.0] as NSDictionary } as NSArray; return 0
}

// MARK: Decompressing

public typealias VTDecompressionOutputHandler = (OSStatus, VTDecodeInfoFlags, CVImageBuffer?, CMTime, CMTime) -> Void
public typealias VTDecompressionOutputCallback = @Sendable (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?, OSStatus, VTDecodeInfoFlags, CVImageBuffer?, CMTime, CMTime) -> Void
public struct VTDecompressionOutputCallbackRecord { public var decompressionOutputCallback: VTDecompressionOutputCallback?, decompressionOutputRefCon: UnsafeMutableRawPointer?; public init(decompressionOutputCallback: VTDecompressionOutputCallback? = nil, decompressionOutputRefCon: UnsafeMutableRawPointer? = nil) { (self.decompressionOutputCallback, self.decompressionOutputRefCon) = (decompressionOutputCallback, decompressionOutputRefCon) } }
public final class VTDecompressionSession: _Session, @unchecked Sendable {
  let format: OSType, done: VTDecompressionOutputCallbackRecord?, about: CMFormatDescription, decoder: VideoDecoder?   // none for JPEG
  typealias Waiting = (at: CMTime, length: CMTime, hidden: Bool, tell: VTDecompressionOutputHandler)
  private var waiting: [Int64: Waiting] = [:], next: Int64 = 0; private let work = NSLock()
  init(_ f: OSType, _ d: VTDecompressionOutputCallbackRecord?, _ a: CMFormatDescription, _ c: VideoDecoder?) { format = f; done = d; about = a; decoder = c }
  func decode(_ b: CMSampleBuffer, _ hidden: Bool, _ tell: @escaping VTDecompressionOutputHandler) -> OSStatus {
    guard let data = try? b.dataBuffer?.dataBytes() else { return kVTParameterErr }
    let ready: [(Waiting?, CVPixelBuffer?)]? = work.withLock {
      // The decoder sorts by these numbers, so they have to follow the times.
      let at = b.presentationTimeStamp; var n = at.isNumeric ? CMTimeConvertScale(at, timescale: 1_000_000, method: .default).value : next
      while waiting[n] != nil { n += 1 }
      next = n + 1; waiting[n] = (at, b.duration, hidden, tell)
      guard let out = decoder?.decode(data, n) else { waiting[n] = nil; return nil }
      return out.map { (waiting.removeValue(forKey: $0.0), $0.1) }
    }
    guard let ready else { tell(kVTVideoDecoderBadDataErr, [], nil, b.presentationTimeStamp, b.duration); return kVTVideoDecoderBadDataErr }
    hand(ready); return 0
  }
  func finish() { hand(work.withLock { let all = (decoder?.finish() ?? []).map { (waiting.removeValue(forKey: $0.0), $0.1) }; waiting = [:]; return all }) }
  private func hand(_ all: [(Waiting?, CVPixelBuffer?)]) { for case (let w?, let b) in all where !w.hidden { w.tell(b == nil ? kVTVideoDecoderMalfunctionErr : 0, [], b, w.at, w.length) } }
}
public func VTIsHardwareDecodeSupported(_ codec: CMVideoCodecType) -> Bool { false }
@discardableResult public func VTDecompressionSessionCreate(allocator: CFAllocator?, formatDescription: CMVideoFormatDescription, decoderSpecification: CFDictionary?, imageBufferAttributes: CFDictionary?, outputCallback: UnsafePointer<VTDecompressionOutputCallbackRecord>?, decompressionSessionOut out: UnsafeMutablePointer<VTDecompressionSession?>) -> OSStatus {
  let jpeg = formatDescription.mediaSubType == .jpeg; guard jpeg || VideoDecoder.knows(formatDescription.mediaSubType) else { return kVTCouldNotFindVideoDecoderErr }
  let asked = imageBufferAttributes?.object(forKey: kCVPixelBufferPixelFormatTypeKey), format = (asked as? NSNumber ?? (asked as? NSArray)?.firstObject as? NSNumber)?.uint32Value ?? (jpeg ? kCVPixelFormatType_32BGRA : kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange)
  let decoder = jpeg ? nil : VideoDecoder(formatDescription, format, imageBufferAttributes); guard jpeg || decoder != nil else { return kVTVideoDecoderBadDataErr }
  out.pointee = VTDecompressionSession(format, outputCallback?.pointee, formatDescription, decoder); return 0
}
public func VTDecompressionSessionCanAcceptFormatDescription(_ s: VTDecompressionSession, formatDescription: CMFormatDescription) -> Bool { s.decoder == nil ? formatDescription.mediaSubType == .jpeg : formatDescription == s.about }
public func VTDecompressionSessionInvalidate(_ s: VTDecompressionSession) { s.valid = false }
@discardableResult public func VTDecompressionSessionWaitForAsynchronousFrames(_ s: VTDecompressionSession) -> OSStatus { 0 }
@discardableResult public func VTDecompressionSessionFinishDelayedFrames(_ s: VTDecompressionSession) -> OSStatus { guard s.valid else { return kVTInvalidSessionErr }; s.finish(); return 0 }
@discardableResult public func VTDecompressionSessionDecodeFrame(_ s: VTDecompressionSession, sampleBuffer: CMSampleBuffer, flags: VTDecodeFrameFlags, frameRefcon: UnsafeMutableRawPointer?, infoFlagsOut: UnsafeMutablePointer<VTDecodeInfoFlags>?) -> OSStatus {
  VTDecompressionSessionDecodeFrame(s, sampleBuffer: sampleBuffer, flags: flags, infoFlagsOut: infoFlagsOut) { s.done?.decompressionOutputCallback?(s.done?.decompressionOutputRefCon, frameRefcon, $0, $1, $2, $3, $4) }
}
@discardableResult public func VTDecompressionSessionDecodeFrame(_ s: VTDecompressionSession, sampleBuffer b: CMSampleBuffer, flags: VTDecodeFrameFlags, infoFlagsOut: UnsafeMutablePointer<VTDecodeInfoFlags>?, outputHandler: @escaping VTDecompressionOutputHandler) -> OSStatus {
  guard s.valid else { return kVTInvalidSessionErr }; infoFlagsOut?.pointee = []
  if s.decoder != nil { return s.decode(b, flags.contains(._DoNotOutputFrame), outputHandler) }
  guard let data = try? b.dataBuffer?.dataBytes(), let source = CGImageSourceCreateWithData(data as NSData, nil), let picture = CGImageSourceCreateImageAtIndex(source, 0, nil) else { outputHandler(kVTVideoDecoderBadDataErr, [], nil, b.presentationTimeStamp, b.duration); return kVTVideoDecoderBadDataErr }
  var out: CVPixelBuffer?; guard CVPixelBufferCreate(nil, picture.width, picture.height, s.format, nil, &out) == 0, let out else { return kVTPixelTransferNotSupportedErr }
  let r = paint(picture, CGRect(x: 0, y: 0, width: picture.width, height: picture.height), .up, out); outputHandler(r, [], r == 0 ? out : nil, b.presentationTimeStamp, b.duration); return r
}
