// Names of CoreImage that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreGraphics
import CoreVideo
import Metal
import CoreFoundation
import ImageIO

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreImage: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreImage: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CIContext {
  public convenience init(mtlDevice: any MTLDevice) { self.init() }
  public convenience init(mtlCommandQueue: any MTLCommandQueue) { self.init() }
  public convenience init?(forOfflineGPUAtIndex: UInt32) { self.init() }
  public convenience init(CGContext: CGContext, options: [CIContextOption : Any]? = nil) { self.init() }
  public convenience init(MTLCommandQueue: any MTLCommandQueue) { self.init() }
  public convenience init(MTLCommandQueue: any MTLCommandQueue, options: [CIContextOption : Any]? = nil) { self.init() }
  public convenience init(MTLDevice: any MTLDevice) { self.init() }
  public convenience init(MTLDevice: any MTLDevice, options: [CIContextOption : Any]? = nil) { self.init() }
  public convenience init?(forOfflineGPUAt: UInt32) { self.init() }
  public func createCGImage(_ a: CIImage, from: CGRect, format: CIFormat, colorSpace: CGColorSpace? = nil, deferred: Bool) -> CGImage? { _idle(); return nil }
  public func inputImageMaximumSize() -> CGSize { _idle(); return .zero }
  public func outputImageMaximumSize() -> CGSize { _idle(); return .zero }
  public func reclaimResources() { _idle() }
  public static func offlineGPUCount() -> UInt32 { _idle(); return 0 }
  public func tiffRepresentation(of: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) -> Data? { _idle(); return nil }
  public func heifRepresentation(of: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) -> Data? { _idle(); return nil }
  public func heif10Representation(of: CIImage, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws -> Data { throw _unavailable() }
  public func openEXRRepresentation(of: CIImage, options: [CIImageRepresentationOption : Any] = [:]) throws -> Data { throw _unavailable() }
  public func writeTIFFRepresentation(of: CIImage, to: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func writeJPEGRepresentation(of: CIImage, to: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func writePNGRepresentation(of: CIImage, to: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func writeHEIFRepresentation(of: CIImage, to: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func writeHEIF10Representation(of: CIImage, to: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func writeOpenEXRRepresentation(of: CIImage, to: URL, options: [CIImageRepresentationOption : Any] = [:]) throws { throw _unavailable() }
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, hairSemanticSegmentation: CIImage? = nil, glassesMatte: CIImage? = nil, gainMap: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, hairSemanticSegmentation: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(forImageData: Data, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(forImageURL: URL, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func createCGLayer(with: CGSize, info: CFDictionary? = nil) -> CGLayer? { _idle(); return nil }
  public func draw(_ a: CIImage, at: CGPoint, from: CGRect) { _idle() }
  public func calculateHDRStats(for a: CGImage) -> CGImage { _missing("calculateHDRStats") }
  public func calculateHDRStats(for a: CVPixelBuffer) { _idle() }
  public func calculateHDRStats(for a: CIImage) -> CIImage? { _idle(); return nil }
  public func createCGImage(_ a: CIImage, from: CGRect, format: CIFormat, colorSpace: CGColorSpace? = nil, deferred: Bool, calculateHDRStats: Bool) -> CGImage? { _idle(); return nil }
}
extension CIImage {
  public func matchedToWorkingSpace(from: CGColorSpace) -> CIImage? { _idle(); return nil }
  public func matchedFromWorkingSpace(to: CGColorSpace) -> CIImage? { _idle(); return nil }
}
public struct CIImageAutoAdjustmentOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let enhance = CIImageAutoAdjustmentOption(rawValue: "kCIImageAutoAdjustEnhance")
  public static let redEye = CIImageAutoAdjustmentOption(rawValue: "kCIImageAutoAdjustRedEye")
  public static let features = CIImageAutoAdjustmentOption(rawValue: "kCIImageAutoAdjustFeatures")
  public static let crop = CIImageAutoAdjustmentOption(rawValue: "kCIImageAutoAdjustCrop")
  public static let level = CIImageAutoAdjustmentOption(rawValue: "kCIImageAutoAdjustLevel")
}
extension CIFilter {
  public convenience init!(CVPixelBuffer: CVPixelBuffer!, properties: [AnyHashable : Any]!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(imageData: Data!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(imageURL: URL!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(cvPixelBuffer: CVPixelBuffer!, properties: [AnyHashable : Any]!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public static func depthToDisparity() -> any CIFilter & CIDepthToDisparity { _missing("depthToDisparity") }
  public static func disparityToDepth() -> any CIFilter & CIDisparityToDepth { _missing("disparityToDepth") }
  public static func droste() -> any CIFilter & CIDroste { _missing("droste") }
  public static func attributedTextImageGenerator() -> any CIFilter & CIAttributedTextImageGenerator { _missing("attributedTextImageGenerator") }
  public static func aztecCodeGenerator() -> any CIFilter & CIAztecCodeGenerator { _missing("aztecCodeGenerator") }
  public static func barcodeGenerator() -> any CIFilter & CIBarcodeGenerator { _missing("barcodeGenerator") }
  public static func meshGenerator() -> any CIFilter & CIMeshGenerator { _missing("meshGenerator") }
  public static func pdf417BarcodeGenerator() -> any CIFilter & CIPDF417BarcodeGenerator { _missing("pdf417BarcodeGenerator") }
  public static func textImageGenerator() -> any CIFilter & CITextImageGenerator { _missing("textImageGenerator") }
  public static func keystoneCorrectionCombined() -> any CIFilter & CIKeystoneCorrectionCombined { _missing("keystoneCorrectionCombined") }
  public static func keystoneCorrectionHorizontal() -> any CIFilter & CIKeystoneCorrectionHorizontal { _missing("keystoneCorrectionHorizontal") }
  public static func keystoneCorrectionVertical() -> any CIFilter & CIKeystoneCorrectionVertical { _missing("keystoneCorrectionVertical") }
  public static func perspectiveRotate() -> any CIFilter & CIPerspectiveRotate { _missing("perspectiveRotate") }
  public static func coreMLModel() -> any CIFilter & CICoreMLModel { _missing("coreMLModel") }
  public static func personSegmentation() -> any CIFilter & CIPersonSegmentation { _missing("personSegmentation") }
  public static func saliencyMap() -> any CIFilter & CISaliencyMap { _missing("saliencyMap") }
  public static func registerName(_ a: String, constructor: any CIFilterConstructor, classAttributes: [String : Any]) { _idle() }
  public func apply(_ a: CIKernel, arguments: [Any]? = nil, options: [String : Any]? = nil) -> CIImage? { _idle(); return nil }
  public static func localizedName(forFilterName: String) -> String? { _idle(); return nil }
  public static func localizedName(forCategory: String) -> String { _idle(); return "" }
  public static func localizedReferenceDocumentation(forFilterName: String) -> URL? { _idle(); return nil }
  public static func serializedXMP(from: [CIFilter], inputImageExtent: CGRect) -> Data? { _idle(); return nil }
  public static func filterArray(fromSerializedXMP: Data, inputImageExtent: CGRect, error: UnsafeMutablePointer<NSError?>? = nil) -> [CIFilter] { _idle(); return [] }
  public static func supportedRawCameraModels() -> [String]! { _idle(); return nil }
  public static func areaBoundsRed() -> any CIFilter & CIAreaBoundsRed { _missing("areaBoundsRed") }
  public static func maximumScaleTransform() -> any CIFilter & CIMaximumScaleTransform { _missing("maximumScaleTransform") }
  public static func toneMapHeadroom() -> any CIFilter & CIToneMapHeadroom { _missing("toneMapHeadroom") }
  public static func distanceGradientFromRedMask() -> any CIFilter & CIDistanceGradientFromRedMask { _missing("distanceGradientFromRedMask") }
  public static func roundedQRCodeGenerator() -> any CIFilter & CIRoundedQRCodeGenerator { _missing("roundedQRCodeGenerator") }
  public static func signedDistanceGradientFromRedMask() -> any CIFilter & CISignedDistanceGradientFromRedMask { _missing("signedDistanceGradientFromRedMask") }
  public static func systemToneMap() -> any CIFilter & CISystemToneMap { _missing("systemToneMap") }
}
extension CIFilterProtocol {
  public static func customAttributes() -> [String : Any]? { nil }
}
public protocol CIDepthToDisparity {
  var inputImage: CIImage? { get }
}
extension CIDepthToDisparity {
  public var inputImage: CIImage? { nil }
}
public protocol CIDisparityToDepth {
  var inputImage: CIImage? { get }
}
extension CIDisparityToDepth {
  public var inputImage: CIImage? { nil }
}
public protocol CISystemToneMap {
  var displayHeadroom: Float { get }
  var inputImage: CIImage? { get }
  var preferredDynamicRange: CIDynamicRangeOption? { get }
}
extension CISystemToneMap {
  public var displayHeadroom: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var preferredDynamicRange: CIDynamicRangeOption? { nil }
}
extension CIPhotoEffect {
  public var extrapolate: Bool { false }
}
public protocol CIDroste {
  var inputImage: CIImage? { get }
  var insetPoint0: CGPoint { get }
  var insetPoint1: CGPoint { get }
  var periodicity: Float { get }
  var rotation: Float { get }
  var strands: Float { get }
  var zoom: Float { get }
}
extension CIDroste {
  public var inputImage: CIImage? { nil }
  public var insetPoint0: CGPoint { .zero }
  public var insetPoint1: CGPoint { .zero }
  public var periodicity: Float { 0 }
  public var rotation: Float { 0 }
  public var strands: Float { 0 }
  public var zoom: Float { 0 }
}
public protocol CIAttributedTextImageGenerator {
  var scaleFactor: Float { get }
  var text: NSAttributedString { get }
  var padding: Float { get }
}
extension CIAttributedTextImageGenerator {
  public var scaleFactor: Float { 0 }
  public var text: NSAttributedString { NSAttributedString(string: "") }
  public var padding: Float { 0 }
}
public protocol CIAztecCodeGenerator {
  var compactStyle: Float { get }
  var correctionLevel: Float { get }
  var layers: Float { get }
  var message: Data { get }
}
extension CIAztecCodeGenerator {
  public var compactStyle: Float { 0 }
  public var correctionLevel: Float { 0 }
  public var layers: Float { 0 }
  public var message: Data { Data() }
}
public protocol CIBarcodeGenerator {
  var barcodeDescriptor: CIBarcodeDescriptor { get }
}
public protocol CIMeshGenerator {
  var color: CIColor { get }
  var mesh: [Any] { get }
  var width: Float { get }
}
extension CIMeshGenerator {
  public var mesh: [Any] { [] }
  public var width: Float { 0 }
}
public protocol CIPDF417BarcodeGenerator {
  var alwaysSpecifyCompaction: Float { get }
  var compactStyle: Float { get }
  var compactionMode: Float { get }
  var correctionLevel: Float { get }
  var dataColumns: Float { get }
  var maxHeight: Float { get }
  var maxWidth: Float { get }
  var message: Data { get }
  var minHeight: Float { get }
  var minWidth: Float { get }
  var preferredAspectRatio: Float { get }
  var rows: Float { get }
}
extension CIPDF417BarcodeGenerator {
  public var alwaysSpecifyCompaction: Float { 0 }
  public var compactStyle: Float { 0 }
  public var compactionMode: Float { 0 }
  public var correctionLevel: Float { 0 }
  public var dataColumns: Float { 0 }
  public var maxHeight: Float { 0 }
  public var maxWidth: Float { 0 }
  public var message: Data { Data() }
  public var minHeight: Float { 0 }
  public var minWidth: Float { 0 }
  public var preferredAspectRatio: Float { 0 }
  public var rows: Float { 0 }
}
public protocol CITextImageGenerator {
  var fontName: String { get }
  var fontSize: Float { get }
  var scaleFactor: Float { get }
  var text: String { get }
  var padding: Float { get }
}
extension CITextImageGenerator {
  public var fontName: String { "" }
  public var fontSize: Float { 0 }
  public var scaleFactor: Float { 0 }
  public var text: String { "" }
  public var padding: Float { 0 }
}
public protocol CIKeystoneCorrectionCombined {
  var focalLength: Float { get }
}
extension CIKeystoneCorrectionCombined {
  public var focalLength: Float { 0 }
}
public protocol CIKeystoneCorrectionHorizontal {
  var focalLength: Float { get }
}
extension CIKeystoneCorrectionHorizontal {
  public var focalLength: Float { 0 }
}
public protocol CIKeystoneCorrectionVertical {
  var focalLength: Float { get }
}
extension CIKeystoneCorrectionVertical {
  public var focalLength: Float { 0 }
}
public protocol CIPerspectiveRotate {
  var focalLength: Float { get }
  var inputImage: CIImage? { get }
  var pitch: Float { get }
  var roll: Float { get }
  var yaw: Float { get }
}
extension CIPerspectiveRotate {
  public var focalLength: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var pitch: Float { 0 }
  public var roll: Float { 0 }
  public var yaw: Float { 0 }
}
public protocol CICoreMLModel {
  var headIndex: Float { get }
  var inputImage: CIImage? { get }
  var softmaxNormalization: Bool { get }
}
extension CICoreMLModel {
  public var headIndex: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var softmaxNormalization: Bool { false }
}
public protocol CIPersonSegmentation {
  var inputImage: CIImage? { get }
  var qualityLevel: Int { get }
}
extension CIPersonSegmentation {
  public var inputImage: CIImage? { nil }
  public var qualityLevel: Int { 0 }
}
public protocol CISaliencyMap {
  var inputImage: CIImage? { get }
}
extension CISaliencyMap {
  public var inputImage: CIImage? { nil }
}
public struct CIDynamicRangeOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let standard = CIDynamicRangeOption(rawValue: "kCIDynamicRangeStandard")
  public static let constrainedHigh = CIDynamicRangeOption(rawValue: "kCIDynamicRangeConstrainedHigh")
  public static let high = CIDynamicRangeOption(rawValue: "kCIDynamicRangeHigh")
}
public struct CIRAWFilterOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let baselineExposure = CIRAWFilterOption(rawValue: "inputBaselineExposure")
  public static let disableGamutMap = CIRAWFilterOption(rawValue: "inputDisableGamutMap")
  public static let moireAmount = CIRAWFilterOption(rawValue: "inputMoireAmount")
  public static let decoderVersion = CIRAWFilterOption(rawValue: "inputDecoderVersion")
  public static let supportedDecoderVersions = CIRAWFilterOption(rawValue: "supportedDecoderVersions")
  public static let boostAmount = CIRAWFilterOption(rawValue: "inputBoost")
  public static let neutralChromaticityX = CIRAWFilterOption(rawValue: "inputNeutralChromaticityX")
  public static let neutralChromaticityY = CIRAWFilterOption(rawValue: "inputNeutralChromaticityY")
  public static let neutralTemperature = CIRAWFilterOption(rawValue: "inputNeutralTemperature")
  public static let neutralTint = CIRAWFilterOption(rawValue: "inputNeutralTint")
  public static let neutralLocation = CIRAWFilterOption(rawValue: "inputNeutralLocation")
  public static let scaleFactor = CIRAWFilterOption(rawValue: "inputScaleFactor")
  public static let allowDraftMode = CIRAWFilterOption(rawValue: "inputDraftMode")
  public static let ignoreImageOrientation = CIRAWFilterOption(rawValue: "inputIgnoreOrientation")
  public static let imageOrientation = CIRAWFilterOption(rawValue: "inputImageOrientation")
  public static let enableSharpening = CIRAWFilterOption(rawValue: "inputEnableSharpening")
  public static let enableChromaticNoiseTracking = CIRAWFilterOption(rawValue: "inputEnableNoiseTracking")
  public static let noiseReductionAmount = CIRAWFilterOption(rawValue: "inputNoiseReductionAmount")
  public static let enableVendorLensCorrection = CIRAWFilterOption(rawValue: "inputEnableVendorLensCorrection")
  public static let luminanceNoiseReductionAmount = CIRAWFilterOption(rawValue: "inputLuminanceNoiseReductionAmount")
  public static let colorNoiseReductionAmount = CIRAWFilterOption(rawValue: "inputColorNoiseReductionAmount")
  public static let noiseReductionSharpnessAmount = CIRAWFilterOption(rawValue: "inputNoiseReductionSharpnessAmount")
  public static let noiseReductionContrastAmount = CIRAWFilterOption(rawValue: "inputNoiseReductionContrastAmount")
  public static let noiseReductionDetailAmount = CIRAWFilterOption(rawValue: "inputNoiseReductionDetailAmount")
  public static let boostShadowAmount = CIRAWFilterOption(rawValue: "inputBoostShadowAmount")
  public static let linearSpaceFilter = CIRAWFilterOption(rawValue: "inputLinearSpaceFilter")
  public static let outputNativeSize = CIRAWFilterOption(rawValue: "outputNativeSize")
  public static let activeKeys = CIRAWFilterOption(rawValue: "activeKeys")
  public static let ciInputEnableEDRModeKey = CIRAWFilterOption(rawValue: "inputEnableEDRMode")
  public static let ciInputLocalToneMapAmountKey = CIRAWFilterOption(rawValue: "inputLocalToneMapAmount")
  public static let propertiesKey = CIRAWFilterOption(rawValue: "properties")
}
open class CIRAWFilter: NSObject, @unchecked Sendable {
  public static var supportedCameraModels: [String] { [] }
  open var supportedDecoderVersions: [CIRAWDecoderVersion] = []
  open var isColorNoiseReductionSupported: Bool = false
  open var isContrastSupported: Bool = false
  open var isDetailSupported: Bool = false
  open var isLensCorrectionSupported: Bool = false
  open var isLocalToneMapSupported: Bool = false
  open var isLuminanceNoiseReductionSupported: Bool = false
  open var isMoireReductionSupported: Bool = false
  open var isSharpnessSupported: Bool = false
  open var nativeSize: CGSize = .zero
  open var baselineExposure: Float = 0
  open var boostAmount: Float = 0
  open var boostShadowAmount: Float = 0
  open var colorNoiseReductionAmount: Float = 0
  open var contrastAmount: Float = 0
  private var _decoderVersion: CIRAWDecoderVersion?; open var decoderVersion: CIRAWDecoderVersion { get { _decoderVersion ?? _missing() } set { _decoderVersion = newValue } }
  open var detailAmount: Float = 0
  open var exposure: Float = 0
  open var extendedDynamicRangeAmount: Float = 0
  open var isDraftModeEnabled: Bool = false
  open var isGamutMappingEnabled: Bool = false
  open var isLensCorrectionEnabled: Bool = false
  open var linearSpaceFilter: CIFilter? = nil
  open var localToneMapAmount: Float = 0
  open var luminanceNoiseReductionAmount: Float = 0
  open var moireReductionAmount: Float = 0
  open var neutralChromaticity: CGPoint = .zero
  open var neutralLocation: CGPoint = .zero
  open var neutralTemperature: Float = 0
  open var neutralTint: Float = 0
  private var _orientation: CGImagePropertyOrientation?; open var orientation: CGImagePropertyOrientation { get { _orientation ?? _missing() } set { _orientation = newValue } }
  open var portraitEffectsMatte: CIImage? = nil
  open var previewImage: CIImage? = nil
  open var properties: [AnyHashable : Any] = [:]
  open var scaleFactor: Float = 0
  open var semanticSegmentationGlassesMatte: CIImage? = nil
  open var semanticSegmentationHairMatte: CIImage? = nil
  open var semanticSegmentationSkinMatte: CIImage? = nil
  open var semanticSegmentationSkyMatte: CIImage? = nil
  open var semanticSegmentationTeethMatte: CIImage? = nil
  open var shadowBias: Float = 0
  open var sharpnessAmount: Float = 0
  open var despeckleAmount: Float = 0
  open var isDespeckleSupported: Bool = false
  open var isHighlightRecoveryEnabled: Bool = false
  open var isHighlightRecoverySupported: Bool = false
  public convenience init?(cvPixelBuffer: CVPixelBuffer, properties: [AnyHashable : Any]) { self.init(); self.properties = properties }
  public convenience init?(imageData: Data, identifierHint: String? = nil) { self.init() }
  public convenience init?(imageURL: URL) { self.init() }
  public convenience init?(CVPixelBuffer: CVPixelBuffer, properties: [AnyHashable : Any]) { self.init(); self.properties = properties }
  public static func supportedCameraModels(with: CIRAWDecoderVersion) -> [String] { _idle(); return [] }
}
public struct CIRAWDecoderVersion: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let none = CIRAWDecoderVersion(rawValue: "None")
  public static let version6 = CIRAWDecoderVersion(rawValue: "6")
  public static let version6DNG = CIRAWDecoderVersion(rawValue: "6.dng")
  public static let version7 = CIRAWDecoderVersion(rawValue: "7")
  public static let version7DNG = CIRAWDecoderVersion(rawValue: "7.dng")
  public static let version8 = CIRAWDecoderVersion(rawValue: "8")
  public static let version8DNG = CIRAWDecoderVersion(rawValue: "8.dng")
  public static let version9 = CIRAWDecoderVersion(rawValue: "9")
  public static let version9DNG = CIRAWDecoderVersion(rawValue: "9.dng")
}
open class CIKernel: NSObject, @unchecked Sendable {
  open var name: String = ""
  public convenience init(functionName: String, fromMetalLibraryData: Data) throws { self.init() }
  public convenience init(functionName: String, fromMetalLibraryData: Data, outputPixelFormat: CIFormat) throws { self.init() }
  public convenience init?(source: String) { self.init() }
  public convenience init?(string: String) { self.init() }
  public static func kernelNames(fromMetalLibraryData: Data) -> [String] { _idle(); return [] }
  public static func kernels(withMetalString: String) throws -> [CIKernel] { throw _unavailable() }
  public static func makeKernels(source: String) -> [CIKernel]? { _idle(); return nil }
}
open class CIColorKernel: NSObject, @unchecked Sendable {
  public convenience init?(source: String) { self.init() }
  open func apply(extent: CGRect, arguments: [Any]) -> CIImage? { _idle(); return nil }
}
open class CIWarpKernel: NSObject, @unchecked Sendable {
  public convenience init?(source: String) { self.init() }
}
open class CIBlendKernel: NSObject, @unchecked Sendable {
  public static let clear: CIBlendKernel = CIBlendKernel()
  public static let color: CIBlendKernel = CIBlendKernel()
  public static let colorBurn: CIBlendKernel = CIBlendKernel()
  public static let colorDodge: CIBlendKernel = CIBlendKernel()
  public static let componentAdd: CIBlendKernel = CIBlendKernel()
  public static let componentMax: CIBlendKernel = CIBlendKernel()
  public static let componentMin: CIBlendKernel = CIBlendKernel()
  public static let componentMultiply: CIBlendKernel = CIBlendKernel()
  public static let darken: CIBlendKernel = CIBlendKernel()
  public static let darkerColor: CIBlendKernel = CIBlendKernel()
  public static let destination: CIBlendKernel = CIBlendKernel()
  public static let destinationAtop: CIBlendKernel = CIBlendKernel()
  public static let destinationIn: CIBlendKernel = CIBlendKernel()
  public static let destinationOut: CIBlendKernel = CIBlendKernel()
  public static let destinationOver: CIBlendKernel = CIBlendKernel()
  public static let difference: CIBlendKernel = CIBlendKernel()
  public static let divide: CIBlendKernel = CIBlendKernel()
  public static let exclusion: CIBlendKernel = CIBlendKernel()
  public static let exclusiveOr: CIBlendKernel = CIBlendKernel()
  public static let hardLight: CIBlendKernel = CIBlendKernel()
  public static let hardMix: CIBlendKernel = CIBlendKernel()
  public static let hue: CIBlendKernel = CIBlendKernel()
  public static let lighten: CIBlendKernel = CIBlendKernel()
  public static let lighterColor: CIBlendKernel = CIBlendKernel()
  public static let linearBurn: CIBlendKernel = CIBlendKernel()
  public static let linearDodge: CIBlendKernel = CIBlendKernel()
  public static let linearLight: CIBlendKernel = CIBlendKernel()
  public static let luminosity: CIBlendKernel = CIBlendKernel()
  public static let multiply: CIBlendKernel = CIBlendKernel()
  public static let overlay: CIBlendKernel = CIBlendKernel()
  public static let pinLight: CIBlendKernel = CIBlendKernel()
  public static let saturation: CIBlendKernel = CIBlendKernel()
  public static let screen: CIBlendKernel = CIBlendKernel()
  public static let softLight: CIBlendKernel = CIBlendKernel()
  public static let source: CIBlendKernel = CIBlendKernel()
  public static let sourceAtop: CIBlendKernel = CIBlendKernel()
  public static let sourceIn: CIBlendKernel = CIBlendKernel()
  public static let sourceOut: CIBlendKernel = CIBlendKernel()
  public static let sourceOver: CIBlendKernel = CIBlendKernel()
  public static let subtract: CIBlendKernel = CIBlendKernel()
  public static let vividLight: CIBlendKernel = CIBlendKernel()
  public convenience init?(source: String) { self.init() }
  open func apply(foreground: CIImage, background: CIImage) -> CIImage? { _idle(); return nil }
  open func apply(foreground: CIImage, background: CIImage, colorSpace: CGColorSpace) -> CIImage? { _idle(); return nil }
}
open class CISampler: NSObject, @unchecked Sendable {
  private var _definition: CIFilterShape?; open var definition: CIFilterShape { get { if let it = _definition { return it }; let it: CIFilterShape = CIFilterShape(); _definition = it; return it } set { _definition = newValue } }
  open var extent: CGRect = .zero
  public convenience init(image: CIImage) { self.init() }
  public convenience init(image: CIImage, options: [AnyHashable : Any]? = nil) { self.init() }
}
open class CIFilterShape: NSObject, @unchecked Sendable {
  open var extent: CGRect = .zero
  public convenience init(rect: CGRect) { self.init() }
  open func insetBy(x: Int32, y: Int32) -> CIFilterShape { _idle(); return CIFilterShape() }
  open func intersect(with: CIFilterShape) -> CIFilterShape { _idle(); return CIFilterShape() }
  open func intersect(with: CGRect) -> CIFilterShape { _idle(); return CIFilterShape() }
  open func transform(by: CGAffineTransform, interior: Bool) -> CIFilterShape { _idle(); return CIFilterShape() }
  open func union(with: CIFilterShape) -> CIFilterShape { _idle(); return CIFilterShape() }
  open func union(with: CGRect) -> CIFilterShape { _idle(); return CIFilterShape() }
}
extension CIImageProcessorKernel {
  public static func roiTileArray(forInput: Int32, arguments: [String : Any]? = nil, outputRect: CGRect) -> [CIVector] { _idle(); return [] }
  public static func apply(tiledExtent: [CIVector], inputs: [CIImage]? = nil, arguments: [String : Any]? = nil) throws -> CIImage { throw _unavailable() }
  public static func apply(withExtents: [CIVector], inputs: [CIImage]? = nil, arguments: [String : Any]? = nil) throws -> [CIImage] { throw _unavailable() }
  public static func process(with: [any CIImageProcessorInput]? = nil, arguments: [String : Any]? = nil, outputs: [any CIImageProcessorOutput]) throws { throw _unavailable() }
}
extension CIImageProcessorInput {
  public var pixelBuffer: CVPixelBuffer? { nil }
  public var digest: UInt64 { 0 }
  public var roiTileCount: Int { 0 }
  public var roiTileIndex: Int { 0 }
}
extension CIImageProcessorOutput {
  public var pixelBuffer: CVPixelBuffer? { nil }
  public var digest: UInt64 { 0 }
  public func temporaryPixelBuffer(identifier: String, format: OSType, width: Int, height: Int, attributes: [AnyHashable : Any]?) -> CVPixelBuffer? { nil }
}
open class CIImageAccumulator: NSObject, @unchecked Sendable {
  open var extent: CGRect = .zero
  open func setImage(_ a: CIImage) { _idle() }
  open func setImage(_ a: CIImage, dirtyRect: CGRect) { _idle() }
  open func clear() { _idle() }
}
open class CIBarcodeDescriptor: NSObject, @unchecked Sendable {
}
open class CIQRCodeDescriptor: NSObject, @unchecked Sendable {
  open var errorCorrectedPayload: Data = Data()
  open var symbolVersion: Int = 0
  open var maskPattern: UInt8 = 0
  open var errorCorrectionLevel: CIQRCodeDescriptor.ErrorCorrectionLevel = .levelH
  public convenience init?(payload: Data, symbolVersion: Int, maskPattern: UInt8, errorCorrectionLevel: CIQRCodeDescriptor.ErrorCorrectionLevel) { self.init(); self.symbolVersion = symbolVersion; self.maskPattern = maskPattern; self.errorCorrectionLevel = errorCorrectionLevel }
}
extension CIQRCodeDescriptor { public enum ErrorCorrectionLevel: Int, Sendable {
  case levelH
  case levelL
  case levelM
  case levelQ
} }
open class CIAztecCodeDescriptor: NSObject, @unchecked Sendable {
  open var errorCorrectedPayload: Data = Data()
  open var isCompact: Bool = false
  open var layerCount: Int = 0
  open var dataCodewordCount: Int = 0
  public convenience init?(payload: Data, isCompact: Bool, layerCount: Int, dataCodewordCount: Int) { self.init(); self.isCompact = isCompact; self.layerCount = layerCount; self.dataCodewordCount = dataCodewordCount }
}
open class CIPDF417CodeDescriptor: NSObject, @unchecked Sendable {
  open var errorCorrectedPayload: Data = Data()
  open var isCompact: Bool = false
  open var rowCount: Int = 0
  open var columnCount: Int = 0
  public convenience init?(payload: Data, isCompact: Bool, rowCount: Int, columnCount: Int) { self.init(); self.isCompact = isCompact; self.rowCount = rowCount; self.columnCount = columnCount }
}
open class CIDataMatrixCodeDescriptor: NSObject, @unchecked Sendable {
  open var errorCorrectedPayload: Data = Data()
  open var rowCount: Int = 0
  open var columnCount: Int = 0
  open var eccVersion: CIDataMatrixCodeDescriptor.ECCVersion = .v000
  public convenience init?(payload: Data, rowCount: Int, columnCount: Int, eccVersion: CIDataMatrixCodeDescriptor.ECCVersion) { self.init(); self.rowCount = rowCount; self.columnCount = columnCount; self.eccVersion = eccVersion }
}
extension CIDataMatrixCodeDescriptor { public enum ECCVersion: Int, Sendable {
  case v000
  case v050
  case v080
  case v100
  case v140
  case v200
} }
open class CIPlugIn: NSObject, @unchecked Sendable {
  public static func loadNonExecutablePlugIns() { _idle() }
  public static func loadNonExecutablePlugIn(_ a: URL!) { _idle() }
  public static func loadAllPlugIns() { _idle() }
  public static func load(_ a: URL!, allowExecutableCode: Bool) { _idle() }
}
open class CIFilterGenerator: NSObject, @unchecked Sendable {
  open var exportedKeys: [AnyHashable : Any] = [:]
  open var classAttributes: [AnyHashable : Any] = [:]
  public convenience init?(contentsOf: URL) { self.init() }
  public convenience init?(contentsOfURL: URL) { self.init() }
  open func exportKey(_ a: String, from: Any, withName: String? = nil) { _idle() }
  open func removeExportedKey(_ a: String) { _idle() }
  open func setAttributes(_ a: [AnyHashable : Any], forExportedKey: String) { _idle() }
  open func write(to: URL, atomically: Bool) -> Bool { _idle(); return false }
  open func registerFilterName(_ a: String) { _idle() }
  open func filter() -> CIFilter { _idle(); return CIFilter() }
}
public protocol CIPlugInRegistration {
  func load(_ a: UnsafeMutableRawPointer!) -> Bool
}
extension CIPlugInRegistration {
  public func load(_ a: UnsafeMutableRawPointer!) -> Bool { false }
}
public protocol CIFilterConstructor {
  func filter(withName: String) -> CIFilter?
}
public protocol CIAreaBoundsRed {
}
public protocol CIMaximumScaleTransform {
  var aspectRatio: Float { get }
  var inputImage: CIImage? { get }
  var scale: Float { get }
}
extension CIMaximumScaleTransform {
  public var aspectRatio: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
}
public protocol CIToneMapHeadroom {
  var inputImage: CIImage? { get }
  var sourceHeadroom: Float { get }
  var targetHeadroom: Float { get }
}
extension CIToneMapHeadroom {
  public var inputImage: CIImage? { nil }
  public var sourceHeadroom: Float { 0 }
  public var targetHeadroom: Float { 0 }
}
public protocol CIDistanceGradientFromRedMask {
  var inputImage: CIImage? { get }
  var maximumDistance: Float { get }
}
extension CIDistanceGradientFromRedMask {
  public var inputImage: CIImage? { nil }
  public var maximumDistance: Float { 0 }
}
public protocol CIRoundedQRCodeGenerator {
  var centerSpaceSize: Float { get }
  var color0: CIColor { get }
  var color1: CIColor { get }
  var correctionLevel: String { get }
  var message: Data { get }
  var roundedData: Bool { get }
  var roundedMarkers: Int { get }
  var scale: Float { get }
}
extension CIRoundedQRCodeGenerator {
  public var centerSpaceSize: Float { 0 }
  public var correctionLevel: String { "" }
  public var message: Data { Data() }
  public var roundedData: Bool { false }
  public var roundedMarkers: Int { 0 }
  public var scale: Float { 0 }
}
public protocol CISignedDistanceGradientFromRedMask {
  var inputImage: CIImage? { get }
  var maximumDistance: Float { get }
}
extension CISignedDistanceGradientFromRedMask {
  public var inputImage: CIImage? { nil }
  public var maximumDistance: Float { 0 }
}
public let kCIAttributeDescription: String = "CIAttributeDescription"
public let kCIAttributeFilterAvailable_Mac: String = "CIAttributeFilterAvailable_Mac"
public let kCIAttributeFilterAvailable_iOS: String = "CIAttributeFilterAvailable_iOS"
public let kCIAttributeReferenceDocumentation: String = "CIAttributeReferenceDocumentation"
public let kCIAttributeFilterCategories: String = "CIAttributeFilterCategories"
public let kCIAttributeClass: String = "CIAttributeClass"
public let kCIAttributeType: String = "CIAttributeType"
public let kCIAttributeMin: String = "CIAttributeMin"
public let kCIAttributeMax: String = "CIAttributeMax"
public let kCIAttributeSliderMin: String = "CIAttributeSliderMin"
public let kCIAttributeSliderMax: String = "CIAttributeSliderMax"
public let kCIAttributeDefault: String = "CIAttributeDefault"
public let kCIAttributeIdentity: String = "CIAttributeIdentity"
public let kCIAttributeName: String = "CIAttributeName"
public let kCIAttributeDisplayName: String = "CIAttributeDisplayName"
public let kCIAttributeTypeTime: String = "CIAttributeTypeTime"
public let kCIAttributeTypeScalar: String = "CIAttributeTypeScalar"
public let kCIAttributeTypeDistance: String = "CIAttributeTypeDistance"
public let kCIAttributeTypeAngle: String = "CIAttributeTypeAngle"
public let kCIAttributeTypeBoolean: String = "CIAttributeTypeBoolean"
public let kCIAttributeTypeInteger: String = "CIAttributeTypeInteger"
public let kCIAttributeTypeCount: String = "CIAttributeTypeCount"
public let kCIAttributeTypePosition: String = "CIAttributeTypePosition"
public let kCIAttributeTypeOffset: String = "CIAttributeTypeOffset"
public let kCIAttributeTypePosition3: String = "CIAttributeTypePosition3"
public let kCIAttributeTypeRectangle: String = "CIAttributeTypeRectangle"
public let kCIAttributeTypeOpaqueColor: String = "CIAttributeTypeOpaqueColor"
public let kCIAttributeTypeGradient: String = "CIAttributeTypeGradient"
public let kCIAttributeTypeColor: String = "CIAttributeTypeColor"
public let kCIAttributeTypeImage: String = "CIAttributeTypeImage"
public let kCIAttributeTypeTransform: String = "CIAttributeTypeTransform"
public let kCICategoryDistortionEffect: String = "CICategoryDistortionEffect"
public let kCICategoryGeometryAdjustment: String = "CICategoryGeometryAdjustment"
public let kCICategoryHalftoneEffect: String = "CICategoryHalftoneEffect"
public let kCICategoryTransition: String = "CICategoryTransition"
public let kCICategoryTileEffect: String = "CICategoryTileEffect"
public let kCICategoryReduction: String = "CICategoryReduction"
public let kCICategoryGradient: String = "CICategoryGradient"
public let kCICategoryStylize: String = "CICategoryStylize"
public let kCICategorySharpen: String = "CICategorySharpen"
public let kCICategoryVideo: String = "CICategoryVideo"
public let kCICategoryStillImage: String = "CICategoryStillImage"
public let kCICategoryInterlaced: String = "CICategoryInterlaced"
public let kCICategoryNonSquarePixels: String = "CICategoryNonSquarePixels"
public let kCICategoryHighDynamicRange: String = "CICategoryHighDynamicRange"
public let kCICategoryFilterGenerator: String = "CICategoryFilterGenerator"
public let kCIApplyOptionExtent: String = "kCIApplyOptionExtent"
public let kCIApplyOptionDefinition: String = "kCIApplyOptionDefinition"
public let kCIApplyOptionUserInfo: String = "kCIApplyOptionUserInfo"
public let kCIApplyOptionColorSpace: String = "kCIApplyOptionColorSpace"
public let kCIUIParameterSet: String = "CIUIParameterSet"
public let kCIUISetBasic: String = "CIUISetBasic"
public let kCIUISetIntermediate: String = "CIUISetIntermediate"
public let kCIUISetAdvanced: String = "CIUISetAdvanced"
public let kCIUISetDevelopment: String = "CIUISetDevelopment"
public let kCIInputAmountKey: String = "inputAmount"
public let kCIInputBacksideImageKey: String = "inputBacksideImage"
public let kCIInputBiasVectorKey: String = "inputBiasVector"
public let kCIInputColor0Key: String = "inputColor0"
public let kCIInputColor1Key: String = "inputColor1"
public let kCIInputColorSpaceKey: String = "inputColorSpace"
public let kCIInputCountKey: String = "inputCount"
public let kCIInputDepthImageKey: String = "inputDepthImage"
public let kCIInputDisparityImageKey: String = "inputDisparityImage"
public let kCIInputExtrapolateKey: String = "inputExtrapolate"
public let kCIInputGradientImageKey: String = "inputGradientImage"
public let kCIInputMatteImageKey: String = "inputMatteImage"
public let kCIInputPaletteImageKey: String = "inputPaletteImage"
public let kCIInputPerceptualKey: String = "inputPerceptual"
public let kCIInputPoint0Key: String = "inputPoint0"
public let kCIInputPoint1Key: String = "inputPoint1"
public let kCIInputRadius0Key: String = "inputRadius0"
public let kCIInputRadius1Key: String = "inputRadius1"
public let kCIInputRefractionKey: String = "inputRefraction"
public let kCIInputShadingImageKey: String = "inputShadingImage"
public let kCIInputThresholdKey: String = "inputThreshold"
public let kCIInputVersionKey: String = "__inputVersion"
public let kCIInputWeightsKey: String = "inputWeights"
public let kCIInputBiasKey: String = "inputBias"
public let kCISamplerAffineMatrix: String = "affine_matrix"
public let kCISamplerWrapMode: String = "wrap_mode"
public let kCISamplerFilterMode: String = "filter_mode"
public let kCISamplerColorSpace: String = "color_space"
public let kCISamplerWrapBlack: String = "black"
public let kCISamplerWrapClamp: String = "clamp"
public let kCISamplerFilterNearest: String = "nearest"
public let kCISamplerFilterLinear: String = "linear"
public let kCIFilterGeneratorExportedKeyName: String = "kCIFilterGeneratorExportedKeyName"
public let kCIFilterGeneratorExportedKey: String = "kCIFilterGeneratorExportedKey"
public let kCIFilterGeneratorExportedKeyTargetObject: String = "kCIFilterGeneratorExportedKeyTargetObject"
public let COREIMAGE_SUPPORTS_IOSURFACE: Int32 = 1
public let COREIMAGE_SUPPORTS_OPENGLES: Int32 = 1
public let UNIFIED_CORE_IMAGE: Int32 = 1
