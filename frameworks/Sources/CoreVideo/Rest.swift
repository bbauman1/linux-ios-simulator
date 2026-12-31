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
}
extension CVAttachmentAccess {
}
extension CVAttachmentContainer {
}
extension CVAttachmentRawValue {
}
extension CVAttachmentKeyDefinition {
}
extension CVAttachmentCompositeKeyDefinition {
}
extension CVBuffer.Attributes {
}
extension CVBuffer.CreationAttributes {
}
extension CVImageBufferRepresentable {
}
extension CVImageSize {
}
extension CVImageCleanAperture {
}
extension CVImagePixelAspectRatio {
}
extension CVImageDisplayMaskRectangle {
}
extension CVImageStereoDisplayMaskRectangle {
}
extension CVImageStereoDisplayMaskRectangle.EdgePoint {
}
extension CVPixelBufferRepresentable {
}
extension CVReadOnlyPixelBuffer {
}
extension CVMutablePixelBuffer {
}
extension CVMutablePixelBuffer.Pool {
}
extension CVMutablePixelBuffer.Pool.AllocationAttributes {
}
extension CVMutablePixelBuffer.Pool.Configuration {
}
extension CVPixelBufferAttributes {
}
extension CVPixelBufferCreationAttributes {
}
extension CVPixelBufferPadding {
}
extension CVPixelBufferPlaneProperties {
}
extension CVProResRawMetadata {
}
extension CVProResRawMetadata.RecommendedCrop {
}
extension CVPlanarComponentInfo {
}
extension CVPlanarPixelBufferInfo {
}
extension CVPlanarPixelBufferInfo_YCbCrPlanar {
}
extension CVPlanarPixelBufferInfo_YCbCrBiPlanar {
}
extension CVPixelFormatDescription {
}
extension CVPixelFormatDescription.Registry {
}
extension CVPixelFormatDescription.Compatibility {
}
extension CVPixelFormatDescription.Components {
}
extension CVPixelFormatDescription.Dimensions {
}
extension CVPixelFormatDescription.PixelLayout {
}
extension CVFillExtendedPixelsCallBackData {
}
extension CVSenselSitingOffsets {
}
extension CVSenselSitingOffsets.Offset {
}
extension CVTime {
}
extension CVTimeStamp {
}
extension CVSMPTETime {
}
extension CVSMPTETimeFlags {
}
extension CVTimeFlags {
}
extension CVTimeStampFlags {
}
open class CVDisplayLink: NSObject, @unchecked Sendable {
}
open class CVOpenGLTextureCache: NSObject, @unchecked Sendable {
}
open class CVOpenGLBufferPool: NSObject, @unchecked Sendable {
}
open class CVOpenGLESTextureCache: NSObject, @unchecked Sendable {
}
extension CVError {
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
