// Names of CoreVideo that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics
import Metal
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreVideo: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreVideo: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CVAttachmentModePreference {
  public static var preferredMode: CVAttachmentMode { .shouldNotPropagate }
}
extension CVAttachmentValueRepresentable {
  public static func makeFromRawAttachmentValue(_ a: CVAttachmentRawValue) -> Self? { nil }
}
extension CVBuffer { public struct Attributes: @unchecked Sendable {
  public var pixelFormatTypes: [CVPixelFormatType]? = nil
  public var rawAttributes: [String : any Sendable] = [:]
  public init(_ a: CVBuffer.CreationAttributes) {  }
  public init?(merging: [CVBuffer.Attributes]) {  }
  public init(pixelFormatTypes: [CVPixelFormatType]? = nil, size: CVImageSize? = nil, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatTypes = pixelFormatTypes }
  public init(rawAttributes: [String : any Sendable]) { self.rawAttributes = rawAttributes }
  init() {}
} }
extension CVBuffer { public struct CreationAttributes: @unchecked Sendable {
  public var backing: CVBuffer.CreationAttributes.Backing = .ioSurface
  public var bytesPerRowAlignment: Int? = nil
  private var _compatibility: CVPixelFormatDescription.Compatibility?; public var compatibility: CVPixelFormatDescription.Compatibility { get { _compatibility ?? CVPixelFormatDescription.Compatibility() } set { _compatibility = newValue } }
  public var extendedPixels: CVPixelBufferPadding? = nil
  private var _pixelFormatType: CVPixelFormatType?; public var pixelFormatType: CVPixelFormatType { get { _pixelFormatType ?? CVPixelFormatType() } set { _pixelFormatType = newValue } }
  public var planeAlignment: Int? = nil
  private var _size: CVImageSize?; public var size: CVImageSize { get { _size ?? CVImageSize() } set { _size = newValue } }
  public init?(_ a: CVBuffer.Attributes) {  }
  public init(pixelFormatType: CVPixelFormatType, size: CVImageSize, compatibility: CVPixelFormatDescription.Compatibility, bytesPerRowAlignment: Int? = nil, planeAlignment: Int? = nil, extendedPixels: CVPixelBufferPadding? = nil) { self.pixelFormatType = pixelFormatType; self.size = size; self.compatibility = compatibility; self.bytesPerRowAlignment = bytesPerRowAlignment; self.planeAlignment = planeAlignment; self.extendedPixels = extendedPixels }
  init() {}
} }
extension CVBuffer.CreationAttributes { public enum Backing: Sendable {
  case ioSurface
  case ioSurfaceWithProperties([String : any Sendable])
  case memory
} }
extension CVImageBufferRepresentable {
  public var cleanRect: CGRect { .zero }
  public var colorSpace: CGColorSpace? { nil }
  public var displaySize: CGSize { .zero }
  public var encodedSize: CGSize { .zero }
  public var originPosition: CVImageBufferOriginPosition { .bottomLeft }
}
extension CVImageStereoDisplayMaskRectangle { public struct EdgePoint: @unchecked Sendable {
  public var x: UInt16 = 0
  public var y: UInt16 = 0
  public init(x: UInt16, y: UInt16) { self.x = x; self.y = y }
  init() {}
} }
extension CVImageChromaField { public enum ChromaSubsampling: Sendable {
} }
extension CVImageChromaField { public enum FieldLocation: Sendable {
  case interlaced(top: CVImageChromaField.SampleLocation, bottom: CVImageChromaField.SampleLocation)
  case progressive(CVImageChromaField.SampleLocation)
} }
extension CVImageChromaField { public enum SampleLocation: Sendable {
  case bottom
  case bottomLeft
  case center
  case dv420
  case left
  case top
  case topLeft
} }
extension CVPixelBufferRepresentable {
  public var isPlanar: Bool { false }
  public var planeCount: Int { 0 }
  public var planeProperties: [CVPixelBufferPlaneProperties] { [] }
  public func isCompatibleWith(_ a: CVPixelBufferAttributes) -> Bool { false }
  public func isCompatibleWith(_ a: CVPixelBufferCreationAttributes) -> Bool { false }
}
extension CVMutablePixelBuffer { open class Pool: NSObject, @unchecked Sendable {
  private var _pixelBufferAttributes: CVPixelBufferCreationAttributes?; open var pixelBufferAttributes: CVPixelBufferCreationAttributes { get { if let it = _pixelBufferAttributes { return it }; let it: CVPixelBufferCreationAttributes = CVPixelBufferCreationAttributes(); _pixelBufferAttributes = it; return it } set { _pixelBufferAttributes = newValue } }
  public convenience init(pixelBufferAttributes: CVPixelBufferCreationAttributes, configuration: CVMutablePixelBuffer.Pool.Configuration) throws { self.init(); self.pixelBufferAttributes = pixelBufferAttributes }
  public convenience init(unsafePool: CVPixelBufferPool) { self.init() }
  open func flush(agedOutOnly: Bool) { _idle() }
  open func makeMutablePixelBuffer(_ a: CVMutablePixelBuffer.Pool.AllocationAttributes) throws -> CVMutablePixelBuffer { throw _unavailable() }
} }
extension CVMutablePixelBuffer.Pool { public struct AllocationAttributes: @unchecked Sendable {
  public var allocationThreshold: Int? = nil
  public init(allocationThreshold: Int? = nil) { self.allocationThreshold = allocationThreshold }
  init() {}
} }
extension CVMutablePixelBuffer.Pool { public struct Configuration: @unchecked Sendable {
  public var ageOutDuration: TimeInterval = 0
  public var minimumBufferCount: Int = 0
  public init(ageOutDuration: TimeInterval, minimumBufferCount: Int) { self.ageOutDuration = ageOutDuration; self.minimumBufferCount = minimumBufferCount }
  init() {}
} }
extension CVPixelBufferCreationAttributes { public enum Backing: Sendable {
  case ioSurface
  case ioSurfaceWithProperties([String : any Sendable])
  case memory
} }
extension CVProResRawMetadata { public struct RecommendedCrop: @unchecked Sendable {
  private var _which = ""
  private var _pixelsToDiscardAtEndOfEachRow: Float32?; public var pixelsToDiscardAtEndOfEachRow: Float32 { get { _pixelsToDiscardAtEndOfEachRow ?? _missing() } set { _pixelsToDiscardAtEndOfEachRow = newValue } }
  private var _pixelsToDiscardAtStartOfEachRow: Float32?; public var pixelsToDiscardAtStartOfEachRow: Float32 { get { _pixelsToDiscardAtStartOfEachRow ?? _missing() } set { _pixelsToDiscardAtStartOfEachRow = newValue } }
  private var _rowsOfPixelsToDiscardAtBottom: Float32?; public var rowsOfPixelsToDiscardAtBottom: Float32 { get { _rowsOfPixelsToDiscardAtBottom ?? _missing() } set { _rowsOfPixelsToDiscardAtBottom = newValue } }
  private var _rowsOfPixelsToDiscardAtTop: Float32?; public var rowsOfPixelsToDiscardAtTop: Float32 { get { _rowsOfPixelsToDiscardAtTop ?? _missing() } set { _rowsOfPixelsToDiscardAtTop = newValue } }
  public static var zero: CVProResRawMetadata.RecommendedCrop { var it = RecommendedCrop(); it._which = "zero"; return it }
  public init(pixelsToDiscardAtStartOfEachRow: Float32, pixelsToDiscardAtEndOfEachRow: Float32, rowsOfPixelsToDiscardAtTop: Float32, rowsOfPixelsToDiscardAtBottom: Float32) { self.pixelsToDiscardAtStartOfEachRow = pixelsToDiscardAtStartOfEachRow; self.pixelsToDiscardAtEndOfEachRow = pixelsToDiscardAtEndOfEachRow; self.rowsOfPixelsToDiscardAtTop = rowsOfPixelsToDiscardAtTop; self.rowsOfPixelsToDiscardAtBottom = rowsOfPixelsToDiscardAtBottom }
  init() {}
} }
extension CVPixelFormatDescription { open class Registry: NSObject, @unchecked Sendable {
  open var formatDescriptions: [CVPixelFormatDescription] = []
  public static let shared: CVPixelFormatDescription.Registry = Registry()
  open func register(_ a: CVPixelFormatDescription) { _idle() }
} }
extension CVPixelFormatDescription { public struct Compatibility: @unchecked Sendable {
  private var _which = ""
  public static var cgBitmapContext: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "cgBitmapContext"; return it }
  public static var cgImage: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "cgImage"; return it }
  public static var ioSurfaceCoreAnimation: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "ioSurfaceCoreAnimation"; return it }
  public static var metalTexture: CVPixelFormatDescription.Compatibility { var it = Compatibility(); it._which = "metalTexture"; return it }
  init() {}
} }
extension CVPixelFormatDescription { public struct Components: @unchecked Sendable {
  private var _which = ""
  public static var alpha: CVPixelFormatDescription.Components { var it = Components(); it._which = "alpha"; return it }
  public static var grayscale: CVPixelFormatDescription.Components { var it = Components(); it._which = "grayscale"; return it }
  public static var rgb: CVPixelFormatDescription.Components { var it = Components(); it._which = "rgb"; return it }
  public static var senselArray: CVPixelFormatDescription.Components { var it = Components(); it._which = "senselArray"; return it }
  public static var yCbCr: CVPixelFormatDescription.Components { var it = Components(); it._which = "yCbCr"; return it }
  init() {}
} }
extension CVPixelFormatDescription { public struct Dimensions: @unchecked Sendable {
  public var horizontal: Int = 0
  public var vertical: Int = 0
  public init(horizontal: Int, vertical: Int) { self.horizontal = horizontal; self.vertical = vertical }
  init() {}
} }
extension CVPixelFormatDescription { public struct PixelLayout: @unchecked Sendable {
  public var bitsPerBlock: Int = 0
  public var bitsPerComponent: Int? = nil
  public var blackBlock: Data? = nil
  private var _blockAlignment: CVPixelFormatDescription.Dimensions?; public var blockAlignment: CVPixelFormatDescription.Dimensions { get { _blockAlignment ?? CVPixelFormatDescription.Dimensions() } set { _blockAlignment = newValue } }
  private var _blockSize: CVImageSize?; public var blockSize: CVImageSize { get { _blockSize ?? CVImageSize() } set { _blockSize = newValue } }
  public var cgBitmapInfo: CGBitmapInfo? = nil
  public var fillExtendedPixels: ((inout CVMutablePixelBuffer) -> Void)? = nil
  private var _subsampling: CVPixelFormatDescription.Dimensions?; public var subsampling: CVPixelFormatDescription.Dimensions { get { _subsampling ?? CVPixelFormatDescription.Dimensions() } set { _subsampling = newValue } }
  public init(blockSize: CVImageSize, bitsPerBlock: Int, bitsPerComponent: Int? = nil, blockAlignment: CVPixelFormatDescription.Dimensions, subsampling: CVPixelFormatDescription.Dimensions, blackBlock: Data? = nil, fillExtendedPixels: ((inout CVMutablePixelBuffer) -> Void)? = nil, cgBitmapInfo: CGBitmapInfo? = nil) { self.blockSize = blockSize; self.bitsPerBlock = bitsPerBlock; self.bitsPerComponent = bitsPerComponent; self.blockAlignment = blockAlignment; self.subsampling = subsampling; self.blackBlock = blackBlock; self.fillExtendedPixels = fillExtendedPixels; self.cgBitmapInfo = cgBitmapInfo }
  init() {}
} }
extension CVPixelFormatDescription { public enum ComponentRange: Sendable {
  case full
  case video
  case wide
} }
extension CVPixelFormatDescription { public enum PlaneConfiguration: Sendable {
  case nonPlanar(CVPixelFormatDescription.PixelLayout)
  case planar([CVPixelFormatDescription.PixelLayout])
} }
extension CVSenselSitingOffsets { public struct Offset: @unchecked Sendable {
  private var _which = ""
  private var _horizontal: Float32?; public var horizontal: Float32 { get { _horizontal ?? _missing() } set { _horizontal = newValue } }
  private var _vertical: Float32?; public var vertical: Float32 { get { _vertical ?? _missing() } set { _vertical = newValue } }
  public static var zero: CVSenselSitingOffsets.Offset { var it = Offset(); it._which = "zero"; return it }
  public init(horizontal: Float32, vertical: Float32) { self.horizontal = horizontal; self.vertical = vertical }
  init() {}
} }
open class CVDisplayLink: NSObject, @unchecked Sendable {
}
open class CVOpenGLTextureCache: NSObject, @unchecked Sendable {
}
open class CVOpenGLBufferPool: NSObject, @unchecked Sendable {
}
open class CVOpenGLESTextureCache: NSObject, @unchecked Sendable {
}
nonisolated(unsafe) public let kCVImageBufferPostDecodeProcessingFrameMetadataKey: CFString = "kCVImageBufferPostDecodeProcessingFrameMetadataKey"
nonisolated(unsafe) public let kCVImageBufferPostDecodeProcessingSequenceMetadataKey: CFString = "kCVImageBufferPostDecodeProcessingSequenceMetadataKey"
nonisolated(unsafe) public let kCVImageBufferYCbCrMatrix_P3_D65: CFString = "kCVImageBufferYCbCrMatrix_P3_D65"
nonisolated(unsafe) public let kCVImageBufferYCbCrMatrix_DCI_P3: CFString = "kCVImageBufferYCbCrMatrix_DCI_P3"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLFBOCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLFBOCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey: CFString = "kCVPixelBufferIOSurfaceOpenGLTextureCompatibilityKey"
nonisolated(unsafe) public let kCVPixelBufferOpenGLTextureCacheCompatibilityKey: CFString = "kCVPixelBufferOpenGLTextureCacheCompatibilityKey"
// let kCVPixelFormatType_1Monochrome: OSType
// let kCVPixelFormatType_2Indexed: OSType
// let kCVPixelFormatType_4Indexed: OSType
// let kCVPixelFormatType_8Indexed: OSType
// let kCVPixelFormatType_1IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_2IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_4IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_8IndexedGray_WhiteIsZero: OSType
// let kCVPixelFormatType_16BE555: OSType
// let kCVPixelFormatType_16LE555: OSType
// let kCVPixelFormatType_16LE5551: OSType
// let kCVPixelFormatType_16BE565: OSType
// let kCVPixelFormatType_16LE565: OSType
// let kCVPixelFormatType_24RGB: OSType
// let kCVPixelFormatType_24BGR: OSType
// let kCVPixelFormatType_32ARGB: OSType
// let kCVPixelFormatType_32BGRA: OSType
// let kCVPixelFormatType_32ABGR: OSType
// let kCVPixelFormatType_32RGBA: OSType
// let kCVPixelFormatType_64ARGB: OSType
// let kCVPixelFormatType_48RGB: OSType
// let kCVPixelFormatType_32AlphaGray: OSType
// let kCVPixelFormatType_16Gray: OSType
// let kCVPixelFormatType_30RGB: OSType
// let kCVPixelFormatType_422YpCbCr8: OSType
// let kCVPixelFormatType_4444YpCbCrA8: OSType
// let kCVPixelFormatType_4444YpCbCrA8R: OSType
// let kCVPixelFormatType_4444AYpCbCr8: OSType
// let kCVPixelFormatType_4444AYpCbCr16: OSType
// let kCVPixelFormatType_444YpCbCr8: OSType
// let kCVPixelFormatType_422YpCbCr16: OSType
// let kCVPixelFormatType_422YpCbCr10: OSType
// let kCVPixelFormatType_444YpCbCr10: OSType
// let kCVPixelFormatType_420YpCbCr8Planar: OSType
// let kCVPixelFormatType_420YpCbCr8PlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr_4A_8BiPlanar: OSType
// let kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr8_yuvs: OSType
// let kCVPixelFormatType_422YpCbCr8FullRange: OSType
// let kCVPixelFormatType_OneComponent8: OSType
// let kCVPixelFormatType_TwoComponent8: OSType
// let kCVPixelFormatType_OneComponent16Half: OSType
// let kCVPixelFormatType_OneComponent32Float: OSType
// let kCVPixelFormatType_TwoComponent16Half: OSType
// let kCVPixelFormatType_TwoComponent32Float: OSType
// let kCVPixelFormatType_64RGBAHalf: OSType
// let kCVPixelFormatType_128RGBAFloat: OSType
// let kCVPixelFormatType_14Bayer_BGGR: OSType
// let kCVPixelFormatType_14Bayer_GBRG: OSType
// let kCVPixelFormatType_14Bayer_GRBG: OSType
// let kCVPixelFormatType_14Bayer_RGGB: OSType
// let kCVPixelFormatType_30RGBLEPackedWideGamut: OSType
// let kCVPixelFormatType_ARGB2101010LEPacked: OSType
// let kCVPixelFormatType_420YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_420YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_422YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_444YpCbCr10BiPlanarFullRange: OSType
// let kCVPixelFormatType_444YpCbCr10BiPlanarVideoRange: OSType
// let kCVPixelFormatType_DepthFloat16: OSType
// let kCVPixelFormatType_DepthFloat32: OSType
// let kCVPixelFormatType_DisparityFloat16: OSType
// let kCVPixelFormatType_DisparityFloat32: OSType
// let kCVPixelFormatType_16VersatileBayer: OSType
// let kCVPixelFormatType_40ARGBLEWideGamut: OSType
// let kCVPixelFormatType_40ARGBLEWideGamutPremultiplied: OSType
// let kCVPixelFormatType_420YpCbCr8VideoRange_8A_TriPlanar: OSType
// let kCVPixelFormatType_422YpCbCr16BiPlanarVideoRange: OSType
// let kCVPixelFormatType_422YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_422YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_4444AYpCbCrFloat: OSType
// let kCVPixelFormatType_444YpCbCr16BiPlanarVideoRange: OSType
// let kCVPixelFormatType_444YpCbCr16VideoRange_16A_TriPlanar: OSType
// let kCVPixelFormatType_444YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_444YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_64RGBALE: OSType
// let kCVPixelFormatType_64RGBA_DownscaledProResRAW: OSType
// let kCVPixelFormatType_OneComponent10: OSType
// let kCVPixelFormatType_OneComponent12: OSType
// let kCVPixelFormatType_OneComponent16: OSType
// let kCVPixelFormatType_TwoComponent16: OSType
// let kCVPixelFormatType_30RGBLE_8A_BiPlanar: OSType
// let kCVPixelFormatType_30RGB_r210: OSType
// let kCVPixelFormatType_96VersatileBayerPacked12: OSType
// let kCVPixelFormatType_Lossless_30RGBLEPackedWideGamut: OSType
// let kCVPixelFormatType_Lossless_30RGBLE_8A_BiPlanar: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossless_64RGBAHalf: OSType
// let kCVZeroTime: CVTime
// let kCVIndefiniteTime: CVTime
public func CVDisplayLinkGetTypeID() -> CFTypeID { _missing("CVDisplayLinkGetTypeID") }
nonisolated(unsafe) public let kCVMetalBufferCacheMaximumBufferAgeKey: CFString = "kCVMetalBufferCacheMaximumBufferAgeKey"
public func CVOpenGLTextureCacheGetTypeID() -> CFTypeID { _missing("CVOpenGLTextureCacheGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeKey: CFString = "kCVOpenGLTextureCacheChromaSamplingModeKey"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeAutomatic: CFString = "kCVOpenGLTextureCacheChromaSamplingModeAutomatic"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeHighestQuality: CFString = "kCVOpenGLTextureCacheChromaSamplingModeHighestQuality"
nonisolated(unsafe) public let kCVOpenGLTextureCacheChromaSamplingModeBestPerformance: CFString = "kCVOpenGLTextureCacheChromaSamplingModeBestPerformance"
public func CVOpenGLTextureGetTypeID() -> CFTypeID { _missing("CVOpenGLTextureGetTypeID") }
public func CVOpenGLBufferGetTypeID() -> CFTypeID { _missing("CVOpenGLBufferGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLBufferHeight: CFString = "kCVOpenGLBufferHeight"
nonisolated(unsafe) public let kCVOpenGLBufferInternalFormat: CFString = "kCVOpenGLBufferInternalFormat"
nonisolated(unsafe) public let kCVOpenGLBufferMaximumMipmapLevel: CFString = "kCVOpenGLBufferMaximumMipmapLevel"
nonisolated(unsafe) public let kCVOpenGLBufferTarget: CFString = "kCVOpenGLBufferTarget"
nonisolated(unsafe) public let kCVOpenGLBufferWidth: CFString = "kCVOpenGLBufferWidth"
public func CVOpenGLBufferPoolGetAttributes(_ a: CVOpenGLBufferPool) -> Unmanaged<CFDictionary>? { _idle(); return nil }
public func CVOpenGLBufferPoolGetOpenGLBufferAttributes(_ a: CVOpenGLBufferPool) -> Unmanaged<CFDictionary>? { _idle(); return nil }
public func CVOpenGLBufferPoolGetTypeID() -> CFTypeID { _missing("CVOpenGLBufferPoolGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLBufferPoolMaximumBufferAgeKey: CFString = "kCVOpenGLBufferPoolMaximumBufferAgeKey"
nonisolated(unsafe) public let kCVOpenGLBufferPoolMinimumBufferCountKey: CFString = "kCVOpenGLBufferPoolMinimumBufferCountKey"
public func CVOpenGLESTextureCacheGetTypeID() -> CFTypeID { _missing("CVOpenGLESTextureCacheGetTypeID") }
nonisolated(unsafe) public let kCVOpenGLESTextureCacheMaximumTextureAgeKey: CFString = "kCVOpenGLESTextureCacheMaximumTextureAgeKey"
public func CVOpenGLESTextureGetTypeID() -> CFTypeID { _missing("CVOpenGLESTextureGetTypeID") }
// let kCVReturnAllocationFailed: CVReturn
// let kCVReturnError: CVReturn
// let kCVReturnInvalidArgument: CVReturn
// let kCVReturnSuccess: CVReturn
// let kCVReturnUnsupported: CVReturn
// let kCVReturnLast: CVReturn
// let kCVReturnFirst: CVReturn
// let kCVReturnInvalidPixelBufferAttributes: CVReturn
// let kCVReturnInvalidPixelFormat: CVReturn
// let kCVReturnInvalidSize: CVReturn
// let kCVReturnPixelBufferNotMetalCompatible: CVReturn
// let kCVReturnPixelBufferNotOpenGLCompatible: CVReturn
// let kCVReturnRetry: CVReturn
// let kCVReturnInvalidPoolAttributes: CVReturn
// let kCVReturnPoolAllocationFailed: CVReturn
// let kCVReturnWouldExceedAllocationThreshold: CVReturn
// let kCVReturnInvalidDisplay: CVReturn
// let kCVReturnDisplayLinkAlreadyRunning: CVReturn
// let kCVReturnDisplayLinkNotRunning: CVReturn
// let kCVReturnDisplayLinkCallbacksNotSet: CVReturn
public let kCVVersatileBayer_BayerPattern_BGGR: Int = 3
public let kCVVersatileBayer_BayerPattern_GBRG: Int = 2
public let kCVVersatileBayer_BayerPattern_GRBG: Int = 1
// let kCVPixelFormatType_Lossless_32BGRA: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossless_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossless_422YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_32BGRA: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr10PackedBiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarFullRange: OSType
// let kCVPixelFormatType_Lossy_420YpCbCr8BiPlanarVideoRange: OSType
// let kCVPixelFormatType_Lossy_422YpCbCr10PackedBiPlanarVideoRange: OSType
