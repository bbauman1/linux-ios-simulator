import CoreGraphics
import CoreFoundation
import Foundation

// Names of Core Video that no buffer here needs by itself: rare formats, keys for what is attached to a picture, and time stamps.

// MARK: Rare formats

func code(_ s: String) -> OSType { s.utf8.reduce(0) { $0 << 8 | OSType($1) } }
public let kCVPixelFormatType_2Indexed: OSType = 2, kCVPixelFormatType_4Indexed: OSType = 4, kCVPixelFormatType_1IndexedGray_WhiteIsZero: OSType = 33, kCVPixelFormatType_2IndexedGray_WhiteIsZero: OSType = 34, kCVPixelFormatType_4IndexedGray_WhiteIsZero: OSType = 36, kCVPixelFormatType_8IndexedGray_WhiteIsZero: OSType = 40
public let kCVPixelFormatType_14Bayer_GRBG = code("grb4"), kCVPixelFormatType_14Bayer_RGGB = code("rgg4"), kCVPixelFormatType_14Bayer_BGGR = code("bgg4"), kCVPixelFormatType_14Bayer_GBRG = code("gbr4"), kCVPixelFormatType_16VersatileBayer = code("bp16")
public let kCVPixelFormatType_96VersatileBayerPacked12 = code("btp2"), kCVPixelFormatType_64RGBA_DownscaledProResRAW = code("bp64"), kCVPixelFormatType_30RGB_r210 = code("r210"), kCVPixelFormatType_30RGBLE_8A_BiPlanar = code("b3a8"), kCVPixelFormatType_30RGBLEPackedWideGamut = code("w30r")
public let kCVPixelFormatType_40ARGBLEWideGamut = code("w40a"), kCVPixelFormatType_40ARGBLEWideGamutPremultiplied = code("w40m"), kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar = code("v0a8"), kCVPixelFormatType_422YpCbCr10 = code("v210"), kCVPixelFormatType_422YpCbCr16 = code("v216")
public let kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange = code("sv22"), kCVPixelFormatType_422YpCbCr_4A_8BiPlanar = code("a2vy"), kCVPixelFormatType_4444AYpCbCr16 = code("y416"), kCVPixelFormatType_4444AYpCbCrFloat = code("r4fl"), kCVPixelFormatType_4444YpCbCrA8R = code("r408")
public let kCVPixelFormatType_444YpCbCr10 = code("v410"), kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange = code("sv44"), kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar = code("s4as"), kCVPixelFormatType_OneComponent12 = code("L012"), kCVPixelFormatType_Lossless_32BGRA = code("&BGA")
public let kCVPixelFormatType_Lossless_64RGBAHalf = code("&RhA"), kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarVideoRange = code("&8v0"), kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarFullRange = code("&8f0"), kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarVideoRange = code("&xv0"), kCVPixelFormatType_Lossless_422YpCbCr10PackedBiPlanarVideoRange = code("&xv2")
public let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarFullRange = code("&xf0"), kCVPixelFormatType_Lossless_30RGBLEPackedWideGamut = code("&w3r"), kCVPixelFormatType_Lossless_30RGBLE_8A_BiPlanar = code("&b38"), kCVPixelFormatType_Lossy_32BGRA = code("-BGA"), kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarVideoRange = code("-8v0")
public let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarFullRange = code("-8f0"), kCVPixelFormatType_Lossy_420YpCbCr10PackedBiPlanarVideoRange = code("-xv0"), kCVPixelFormatType_Lossy_422YpCbCr10PackedBiPlanarVideoRange = code("-xv2")
extension Layout {
  /// The formats that few apps use. The compressed ones are missing: their memory is only for Apple's own hardware.
  static func more(_ format: OSType) -> [Layout]? {
    func one(_ bytes: Int, _ block: Int = 1) -> [Layout] { [Layout(across: 1, down: 1, bytes: bytes, block: block)] }
    func full(_ bytes: Int...) -> [Layout] { bytes.map { Layout(across: 1, down: 1, bytes: $0) } }
    switch format {
    case kCVPixelFormatType_1Monochrome, kCVPixelFormatType_1IndexedGray_WhiteIsZero: return one(1, 8)
    case kCVPixelFormatType_2Indexed, kCVPixelFormatType_2IndexedGray_WhiteIsZero: return one(1, 4)
    case kCVPixelFormatType_4Indexed, kCVPixelFormatType_4IndexedGray_WhiteIsZero: return one(1, 2)
    case kCVPixelFormatType_8IndexedGray_WhiteIsZero: return one(1)
    case kCVPixelFormatType_14Bayer_GRBG, kCVPixelFormatType_14Bayer_RGGB, kCVPixelFormatType_14Bayer_BGGR, kCVPixelFormatType_14Bayer_GBRG, kCVPixelFormatType_16VersatileBayer, kCVPixelFormatType_OneComponent12: return one(2)
    case kCVPixelFormatType_96VersatileBayerPacked12: return one(12, 8)
    case kCVPixelFormatType_30RGB_r210, kCVPixelFormatType_30RGBLEPackedWideGamut, kCVPixelFormatType_4444YpCbCrA8R, kCVPixelFormatType_444YpCbCr10: return one(4)
    case kCVPixelFormatType_64RGBA_DownscaledProResRAW, kCVPixelFormatType_40ARGBLEWideGamut, kCVPixelFormatType_40ARGBLEWideGamutPremultiplied, kCVPixelFormatType_4444AYpCbCr16: return one(8)
    case kCVPixelFormatType_4444AYpCbCrFloat: return one(16)
    case kCVPixelFormatType_422YpCbCr16: return one(8, 2)
    case kCVPixelFormatType_422YpCbCr10: return one(16, 6)
    case kCVPixelFormatType_30RGBLE_8A_BiPlanar: return full(4, 1)
    case kCVPixelFormatType_422YpCbCr_4A_8BiPlanar: return full(2, 1)
    case kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange: return full(2, 4)
    case kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar: return full(2, 4, 2)
    case kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange: return [Layout(across: 1, down: 1, bytes: 2), Layout(across: 2, down: 1, bytes: 4)]
    case kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar: return [Layout(across: 1, down: 1, bytes: 1), Layout(across: 2, down: 2, bytes: 2), Layout(across: 1, down: 1, bytes: 1)]
    default: return CVPixelFormatDescription.Registry.shared.own(format)
    }
  }
}
public func CVIsCompressedPixelFormatAvailable(_ pixelFormatType: OSType) -> Bool { false }
public func CVPixelFormatTypeCopyFourCharCodeString(_ pixelFormat: OSType) -> CFString {
  let bytes = [24, 16, 8, 0].map { UInt8(truncatingIfNeeded: pixelFormat >> $0) }
  return (bytes.allSatisfy { $0 >= 32 && $0 < 127 } ? String(decoding: bytes, as: UTF8.self) : "\(pixelFormat)") as CFString
}

// MARK: Keys

nonisolated(unsafe) public let kCVImageBufferChromaLocationTopFieldKey: CFString = "CVImageBufferChromaLocationTopField", kCVImageBufferChromaLocationBottomFieldKey: CFString = "CVImageBufferChromaLocationBottomField", kCVImageBufferChromaLocation_Left: CFString = "Left", kCVImageBufferChromaLocation_Center: CFString = "Center"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_TopLeft: CFString = "TopLeft", kCVImageBufferChromaLocation_Top: CFString = "Top", kCVImageBufferChromaLocation_BottomLeft: CFString = "BottomLeft", kCVImageBufferChromaLocation_Bottom: CFString = "Bottom"
nonisolated(unsafe) public let kCVImageBufferChromaLocation_DV420: CFString = "DV 4:2:0", kCVImageBufferChromaSubsamplingKey: CFString = "CVImageBufferChromaSubsampling", kCVImageBufferChromaSubsampling_420: CFString = "4:2:0", kCVImageBufferChromaSubsampling_422: CFString = "4:2:2"
nonisolated(unsafe) public let kCVImageBufferChromaSubsampling_411: CFString = "4:1:1", kCVImageBufferFieldCountKey: CFString = "CVFieldCount", kCVImageBufferFieldDetailKey: CFString = "CVFieldDetail", kCVImageBufferFieldDetailTemporalTopFirst: CFString = "TemporalTopFirst"
nonisolated(unsafe) public let kCVImageBufferFieldDetailTemporalBottomFirst: CFString = "TemporalBottomFirst", kCVImageBufferFieldDetailSpatialFirstLineEarly: CFString = "SpatialFirstLineEarly", kCVImageBufferFieldDetailSpatialFirstLineLate: CFString = "SpatialFirstLineLate", kCVImageBufferPreferredCleanApertureKey: CFString = "CVPreferredCleanAperture"
nonisolated(unsafe) public let kCVImageBufferAlphaChannelIsOpaque: CFString = "AlphaChannelIsOpaque", kCVImageBufferAlphaChannelModeKey: CFString = "AlphaChannelMode", kCVImageBufferAlphaChannelMode_StraightAlpha: CFString = "StraightAlpha", kCVImageBufferAlphaChannelMode_PremultipliedAlpha: CFString = "PremultipliedAlpha"
nonisolated(unsafe) public let kCVImageBufferMasteringDisplayColorVolumeKey: CFString = "MasteringDisplayColorVolume", kCVImageBufferContentLightLevelInfoKey: CFString = "ContentLightLevelInfo", kCVImageBufferAmbientViewingEnvironmentKey: CFString = "AmbientViewingEnvironment", kCVImageBufferSceneIlluminationKey: CFString = "SceneIllumination"
nonisolated(unsafe) public let kCVImageBufferRegionOfInterestKey: CFString = "RegionOfInterest", kCVImageBufferLogTransferFunctionKey: CFString = "LogTransferFunction", kCVImageBufferLogTransferFunction_AppleLog: CFString = "AppleLog", kCVImageBufferLogTransferFunction_AppleLog2: CFString = "AppleLog2"
nonisolated(unsafe) public let kCVImageBufferHorizontalDisparityAdjustmentKey: CFString = "HorizontalDisparityAdjustment", kCVImageBufferDisplayMaskRectangleKey: CFString = "DisplayMaskRectangle", kCVImageBufferDisplayMaskRectangleStereoLeftKey: CFString = "DisplayMaskRectangleStereoLeft", kCVImageBufferDisplayMaskRectangleStereoRightKey: CFString = "DisplayMaskRectangleStereoRight"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_ReferenceRasterWidthKey: CFString = "ReferenceRasterWidth", kCVImageBufferDisplayMaskRectangle_ReferenceRasterHeightKey: CFString = "ReferenceRasterHeight", kCVImageBufferDisplayMaskRectangle_RectangleLeftKey: CFString = "RectangleLeft", kCVImageBufferDisplayMaskRectangle_RectangleWidthKey: CFString = "RectangleWidth"
nonisolated(unsafe) public let kCVImageBufferDisplayMaskRectangle_RectangleTopKey: CFString = "RectangleTop", kCVImageBufferDisplayMaskRectangle_RectangleHeightKey: CFString = "RectangleHeight", kCVImageBufferDisplayMaskRectangle_LeftEdgePointsKey: CFString = "LeftEdgePoints", kCVImageBufferDisplayMaskRectangle_RightEdgePointsKey: CFString = "RightEdgePoints"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceCoreAnimationCompatibilityKey: CFString = "IOSurfaceCoreAnimationCompatibility", kCVPixelBufferIOSurfaceOpenGLESFBOCompatibilityKey: CFString = "IOSurfaceOpenGLESFBOCompatibility", kCVPixelBufferIOSurfaceOpenGLESTextureCompatibilityKey: CFString = "IOSurfaceOpenGLESTextureCompatibility", kCVPixelBufferIOSurfacePurgeableKey: CFString = "IOSurfacePurgeable"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_BlackLevel: CFString = "BlackLevel", kCVPixelBufferProResRAWKey_WhiteLevel: CFString = "WhiteLevel", kCVPixelBufferProResRAWKey_WhiteBalanceCCT: CFString = "WhiteBalanceCCT", kCVPixelBufferProResRAWKey_WhiteBalanceRedFactor: CFString = "WhiteBalanceRedFactor"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_WhiteBalanceBlueFactor: CFString = "WhiteBalanceBlueFactor", kCVPixelBufferProResRAWKey_ColorMatrix: CFString = "ColorMatrix", kCVPixelBufferProResRAWKey_GainFactor: CFString = "GainFactor", kCVPixelBufferProResRAWKey_RecommendedCrop: CFString = "RecommendedCrop"
nonisolated(unsafe) public let kCVPixelBufferProResRAWKey_SenselSitingOffsets: CFString = "SenselSitingOffsets", kCVPixelBufferProResRAWKey_MetadataExtension: CFString = "MetadataExtension", kCVPixelBufferVersatileBayerKey_BayerPattern: CFString = "BayerPattern", kCVPixelBufferPoolFreeBufferNotification: CFString = "CVPixelBufferPoolFreeBuffer"
nonisolated(unsafe) public let kCVPixelFormatName: CFString = "Name", kCVPixelFormatCodecType: CFString = "CodecType", kCVPixelFormatFourCC: CFString = "FourCC", kCVPixelFormatContainsAlpha: CFString = "ContainsAlpha"
nonisolated(unsafe) public let kCVPixelFormatContainsYCbCr: CFString = "ContainsYCbCr", kCVPixelFormatContainsRGB: CFString = "ContainsRGB", kCVPixelFormatContainsGrayscale: CFString = "ContainsGrayscale", kCVPixelFormatContainsSenselArray: CFString = "ContainsSenselArray"
nonisolated(unsafe) public let kCVPixelFormatComponentRange: CFString = "ComponentRange", kCVPixelFormatPlanes: CFString = "Planes", kCVPixelFormatBlockWidth: CFString = "BlockWidth", kCVPixelFormatBlockHeight: CFString = "BlockHeight"
nonisolated(unsafe) public let kCVPixelFormatBitsPerBlock: CFString = "BitsPerBlock", kCVPixelFormatBitsPerComponent: CFString = "BitsPerComponent", kCVPixelFormatBlockHorizontalAlignment: CFString = "BlockHorizontalAlignment", kCVPixelFormatBlockVerticalAlignment: CFString = "BlockVerticalAlignment"
nonisolated(unsafe) public let kCVPixelFormatBlackBlock: CFString = "BlackBlock", kCVPixelFormatHorizontalSubsampling: CFString = "HorizontalSubsampling", kCVPixelFormatVerticalSubsampling: CFString = "VerticalSubsampling", kCVPixelFormatOpenGLFormat: CFString = "OpenGLFormat"
nonisolated(unsafe) public let kCVPixelFormatOpenGLType: CFString = "OpenGLType", kCVPixelFormatOpenGLInternalFormat: CFString = "OpenGLInternalFormat", kCVPixelFormatCGBitmapInfo: CFString = "CGBitmapInfo", kCVPixelFormatQDCompatibility: CFString = "QDCompatibility"
nonisolated(unsafe) public let kCVPixelFormatCGBitmapContextCompatibility: CFString = "CGBitmapContextCompatibility", kCVPixelFormatCGImageCompatibility: CFString = "CGImageCompatibility", kCVPixelFormatOpenGLCompatibility: CFString = "OpenGLCompatibility", kCVPixelFormatOpenGLESCompatibility: CFString = "OpenGLESCompatibility"
nonisolated(unsafe) public let kCVPixelFormatFillExtendedPixelsCallback: CFString = "FillExtendedPixelsCallback", kCVPixelFormatConstant: CFString = "PixelFormat", kCVPixelFormatComponentRange_VideoRange: CFString = "VideoRange", kCVPixelFormatComponentRange_FullRange: CFString = "FullRange"
nonisolated(unsafe) public let kCVPixelFormatComponentRange_WideRange: CFString = "WideRange"
public let kCVVersatileBayer_BayerPattern_RGGB = 0, kCVVersatileBayer_BayerPattern_GRBG = 1, kCVVersatileBayer_BayerPattern_GBRG = 2, kCVVersatileBayer_BayerPattern_BGGR = 3
public let kCVReturnInvalidDisplay: CVReturn = -6670, kCVReturnDisplayLinkAlreadyRunning: CVReturn = -6671, kCVReturnDisplayLinkNotRunning: CVReturn = -6672, kCVReturnDisplayLinkCallbacksNotSet: CVReturn = -6673
public var COREVIDEO_TRUE: Bool { true }
public var COREVIDEO_FALSE: Bool { false }
public var COREVIDEO_DECLARE_NULLABILITY: Bool { true }
public var COREVIDEO_SUPPORTS_COLORSPACE: Bool { true }
public var COREVIDEO_SUPPORTS_DIRECT3D: Bool { false }
public var COREVIDEO_SUPPORTS_DISPLAYLINK: Bool { false }
public var COREVIDEO_SUPPORTS_GLES_TEX_IMAGE_IOSURFACE: Bool { false }
public var COREVIDEO_SUPPORTS_IOSURFACE: Bool { true }
public var COREVIDEO_SUPPORTS_IOSURFACE_PREFETCH: Bool { false }
public var COREVIDEO_SUPPORTS_METAL: Bool { true }
public var COREVIDEO_SUPPORTS_OPENGL: Bool { false }
public var COREVIDEO_SUPPORTS_OPENGLES: Bool { false }
public var COREVIDEO_SUPPORTS_PERMANENT_ALLOCATOR: Bool { false }
public var COREVIDEO_SUPPORTS_PREFETCH: Bool { false }
public var COREVIDEO_USE_DERIVED_ENUMS_FOR_CONSTANTS: Bool { true }
public var COREVIDEO_USE_EAGLCONTEXT_CLASS_IN_API: Int32 { 0 }

// MARK: Numbers for colors, as ITU-T H.273 gives them to files and streams

private func pairs(_ v: [(Int32, CFString)]) -> [(Int32, String)] { v.map { ($0, $1 as String) } }
private let primaries = pairs([(1, kCVImageBufferColorPrimaries_ITU_R_709_2), (5, kCVImageBufferColorPrimaries_EBU_3213), (6, kCVImageBufferColorPrimaries_SMPTE_C), (9, kCVImageBufferColorPrimaries_ITU_R_2020), (11, kCVImageBufferColorPrimaries_DCI_P3), (12, kCVImageBufferColorPrimaries_P3_D65), (22, kCVImageBufferColorPrimaries_P22)])
private let transfers = pairs([(1, kCVImageBufferTransferFunction_ITU_R_709_2), (7, kCVImageBufferTransferFunction_SMPTE_240M_1995), (8, kCVImageBufferTransferFunction_Linear), (13, kCVImageBufferTransferFunction_sRGB), (14, kCVImageBufferTransferFunction_ITU_R_2020), (16, kCVImageBufferTransferFunction_SMPTE_ST_2084_PQ), (17, kCVImageBufferTransferFunction_SMPTE_ST_428_1), (18, kCVImageBufferTransferFunction_ITU_R_2100_HLG)])
private let matrices = pairs([(1, kCVImageBufferYCbCrMatrix_ITU_R_709_2), (6, kCVImageBufferYCbCrMatrix_ITU_R_601_4), (7, kCVImageBufferYCbCrMatrix_SMPTE_240M_1995), (9, kCVImageBufferYCbCrMatrix_ITU_R_2020)])
private func number(_ s: CFString?, _ all: [(Int32, String)]) -> Int32 { let s = s.map { $0 as String }; return all.first { $0.1 == s }?.0 ?? 2 }
private func name(_ n: Int32, _ all: [(Int32, String)]) -> Unmanaged<CFString>? { all.first { $0.0 == n }.map { found in
  given.withLock { g in if let s = g[found.1] { return .passUnretained(s) }; let s = found.1 as CFString; g[found.1] = s; return .passUnretained(s) }
} }
/// Names that were handed out stay, because nobody has to release them.
private let given = Given()
private final class Given: @unchecked Sendable { private let lock = NSLock(); private var all: [String: CFString] = [:]; func withLock<R>(_ f: (inout [String: CFString]) -> R) -> R { lock.withLock { f(&all) } } }
/// 2 means unknown.
public func CVColorPrimariesGetIntegerCodePointForString(_ colorPrimariesString: CFString?) -> Int32 { number(colorPrimariesString, primaries) }
public func CVColorPrimariesGetStringForIntegerCodePoint(_ colorPrimariesCodePoint: Int32) -> Unmanaged<CFString>? { name(colorPrimariesCodePoint, primaries) }
public func CVTransferFunctionGetIntegerCodePointForString(_ transferFunctionString: CFString?) -> Int32 { number(transferFunctionString, transfers) }
public func CVTransferFunctionGetStringForIntegerCodePoint(_ transferFunctionCodePoint: Int32) -> Unmanaged<CFString>? { name([6, 15].contains(transferFunctionCodePoint) ? 1 : transferFunctionCodePoint, transfers) }
public func CVYCbCrMatrixGetIntegerCodePointForString(_ yCbCrMatrixString: CFString?) -> Int32 { number(yCbCrMatrixString, matrices) }
public func CVYCbCrMatrixGetStringForIntegerCodePoint(_ yCbCrMatrixCodePoint: Int32) -> Unmanaged<CFString>? { name(yCbCrMatrixCodePoint == 5 ? 6 : yCbCrMatrixCodePoint, matrices) }
/// Only for the pairs of primaries and transfer function that have a color space of their own here.
public func CVImageBufferCreateColorSpaceFromAttachments(_ attachments: CFDictionary) -> Unmanaged<CGColorSpace>? {
  func text(_ k: CFString) -> String? { (attachments.object(forKey: k) as? NSString).map { $0 as String } }
  #if SIM_OBJC_RUNTIME   // `as?` would take any object.
  if let own = attachments.object(forKey: kCVImageBufferCGColorSpaceKey), CFGetTypeID(own as AnyObject) == CGColorSpace.typeID {
    return .passRetained(unsafeDowncast(own as AnyObject, to: CGColorSpace.self))
  }
  #else
  if let own = attachments.object(forKey: kCVImageBufferCGColorSpaceKey) as? CGColorSpace { return .passRetained(own) }
  #endif
  guard let p = text(kCVImageBufferColorPrimariesKey), let t = text(kCVImageBufferTransferFunctionKey) else { return nil }
  let linear = t == kCVImageBufferTransferFunction_Linear as String, name: CFString
  switch p as CFString {
  case kCVImageBufferColorPrimaries_ITU_R_709_2, kCVImageBufferColorPrimaries_SMPTE_C, kCVImageBufferColorPrimaries_EBU_3213: name = linear ? CGColorSpace.linearSRGB : CGColorSpace.sRGB
  case kCVImageBufferColorPrimaries_P3_D65, kCVImageBufferColorPrimaries_DCI_P3: name = CGColorSpace.displayP3
  default: return nil
  }
  return CGColorSpace(name: name).map { .passRetained($0) }
}

// MARK: Time stamps of video

public struct CVSMPTETimeFlags: OptionSet, Sendable { public let rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public static let valid = Self(rawValue: 1), running = Self(rawValue: 2) }
public enum CVSMPTETimeType: UInt32, Sendable { case type24 = 0, type25, type30Drop, type30, type2997, type2997Drop, type60, type5994 }
public struct CVSMPTETime: Sendable {
  public var subframes: Int16 = 0, subframeDivisor: Int16 = 0, counter: UInt32 = 0, type: UInt32 = 0, flags: UInt32 = 0, hours: Int16 = 0, minutes: Int16 = 0, seconds: Int16 = 0, frames: Int16 = 0
  public init() {}
  public init(subframes: Int16, subframeDivisor: Int16, counter: UInt32, type: UInt32, flags: UInt32, hours: Int16, minutes: Int16, seconds: Int16, frames: Int16) { (self.subframes, self.subframeDivisor, self.counter, self.type, self.flags, self.hours, self.minutes, self.seconds, self.frames) = (subframes, subframeDivisor, counter, type, flags, hours, minutes, seconds, frames) }
  public var flagOptions: CVSMPTETimeFlags { get { .init(rawValue: flags) } set { flags = newValue.rawValue } }
  public var typeOptions: CVSMPTETimeType { get { .init(rawValue: type) ?? .type24 } set { type = newValue.rawValue } }
}
public struct CVTimeStampFlags: OptionSet, Sendable {
  public let rawValue: UInt64; public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let videoTimeValid = Self(rawValue: 1), hostTimeValid = Self(rawValue: 2), smpteTimeValid = Self(rawValue: 4), videoRefreshPeriodValid = Self(rawValue: 8), rateScalarValid = Self(rawValue: 16), topField = Self(rawValue: 1 << 16), bottomField = Self(rawValue: 1 << 17)
  public static let videoHostTimeValid: Self = [.videoTimeValid, .hostTimeValid], isInterlaced: Self = [.topField, .bottomField]
}
public struct CVTimeStamp: Sendable {
  public var version: UInt32 = 0, videoTimeScale: Int32 = 0, videoTime: Int64 = 0, hostTime: UInt64 = 0, rateScalar = 0.0, videoRefreshPeriod: Int64 = 0, smpteTime = CVSMPTETime(), flags: UInt64 = 0, reserved: UInt64 = 0
  public init() {}
  public init(version: UInt32, videoTimeScale: Int32, videoTime: Int64, hostTime: UInt64, rateScalar: Double, videoRefreshPeriod: Int64, smpteTime: CVSMPTETime, flags: UInt64, reserved: UInt64) { (self.version, self.videoTimeScale, self.videoTime, self.hostTime, self.rateScalar, self.videoRefreshPeriod, self.smpteTime, self.flags, self.reserved) = (version, videoTimeScale, videoTime, hostTime, rateScalar, videoRefreshPeriod, smpteTime, flags, reserved) }
  /// Only what is given counts as valid.
  public init(videoTime: CVTime? = nil, hostTime: UInt64? = nil, rateScaler: Double? = nil, videoRefreshPeriod: Int64? = nil, smpteTime: CVSMPTETime? = nil, topField: Bool = false, bottomField: Bool = false) {
    var f = CVTimeStampFlags()
    if let videoTime { self.videoTime = videoTime.timeValue; videoTimeScale = videoTime.timeScale; f.insert(.videoTimeValid) }
    if let hostTime { self.hostTime = hostTime; f.insert(.hostTimeValid) }
    if let rateScaler { rateScalar = rateScaler; f.insert(.rateScalarValid) }
    if let videoRefreshPeriod { self.videoRefreshPeriod = videoRefreshPeriod; f.insert(.videoRefreshPeriodValid) }
    if let smpteTime { self.smpteTime = smpteTime; f.insert(.smpteTimeValid) }
    if topField { f.insert(.topField) }; if bottomField { f.insert(.bottomField) }; flags = f.rawValue
  }
  public var flagOptions: CVTimeStampFlags { get { .init(rawValue: flags) } set { flags = newValue.rawValue } }
}
extension CVTime {
  public init() { self.init(timeValue: 0) }
  public init(timeValue: Int64, timeScale: Int32) { self.init(timeValue: timeValue, timeScale: timeScale, flags: 0) }
  public static var zero: CVTime { kCVZeroTime }
  public static var indefinite: CVTime { kCVIndefiniteTime }
  public var flagOptions: CVTimeFlags { get { .init(rawValue: flags) } set { flags = newValue.rawValue } }
}

// MARK: Headers in front of planar pictures

public struct CVPlanarComponentInfo: Sendable { public var offset: Int32 = 0, rowBytes: UInt32 = 0; public init() {}; public init(offset: Int32, rowBytes: UInt32) { self.offset = offset; self.rowBytes = rowBytes } }
public struct CVPlanarPixelBufferInfo: Sendable { public var componentInfo = CVPlanarComponentInfo(); public init() {}; public init(componentInfo: CVPlanarComponentInfo) { self.componentInfo = componentInfo } }
public struct CVPlanarPixelBufferInfo_YCbCrPlanar: Sendable {
  public var componentInfoY = CVPlanarComponentInfo(), componentInfoCb = CVPlanarComponentInfo(), componentInfoCr = CVPlanarComponentInfo(); public init() {}
  public init(componentInfoY: CVPlanarComponentInfo, componentInfoCb: CVPlanarComponentInfo, componentInfoCr: CVPlanarComponentInfo) { self.componentInfoY = componentInfoY; self.componentInfoCb = componentInfoCb; self.componentInfoCr = componentInfoCr }
}
public struct CVPlanarPixelBufferInfo_YCbCrBiPlanar: Sendable {
  public var componentInfoY = CVPlanarComponentInfo(), componentInfoCbCr = CVPlanarComponentInfo(); public init() {}
  public init(componentInfoY: CVPlanarComponentInfo, componentInfoCbCr: CVPlanarComponentInfo) { self.componentInfoY = componentInfoY; self.componentInfoCbCr = componentInfoCbCr }
}
public typealias CVFillExtendedPixelsCallBack = (CVPixelBuffer, UnsafeMutableRawPointer?) -> DarwinBoolean
public struct CVFillExtendedPixelsCallBackData {
  public var version: CFIndex = 0, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?; public init() {}
  public init(version: CFIndex, fillCallBack: CVFillExtendedPixelsCallBack?, refCon: UnsafeMutableRawPointer?) { self.version = version; self.fillCallBack = fillCallBack; self.refCon = refCon }
}
public func CVPixelBufferPoolGetTypeID() -> CFTypeID { 0x4356_5042 }
