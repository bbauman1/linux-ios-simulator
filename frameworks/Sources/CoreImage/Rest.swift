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
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, hairSemanticSegmentation: CIImage? = nil, glassesMatte: CIImage? = nil, gainMap: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, hairSemanticSegmentation: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(for a: CIImage, disparityImage: CIImage, portraitEffectsMatte: CIImage? = nil, orientation: CGImagePropertyOrientation, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(forImageData: Data, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
  public func depthBlurEffectFilter(forImageURL: URL, options: [AnyHashable : Any]? = nil) -> CIFilter? { _idle(); return nil }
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
  public static func localizedReferenceDocumentation(forFilterName: String) -> URL? { _idle(); return nil }
  public static func serializedXMP(from: [CIFilter], inputImageExtent: CGRect) -> Data? { _idle(); return nil }
  public static func filterArray(fromSerializedXMP: Data, inputImageExtent: CGRect, error: UnsafeMutablePointer<NSError?>? = nil) -> [CIFilter] { _idle(); return [] }
  public static func supportedRawCameraModels() -> [String]! { _idle(); return nil }
}
extension CIFilterProtocol {
  public static func customAttributes() -> [String : Any]? { nil }
}
extension CIPhotoEffect {
  public var extrapolate: Bool { false }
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
open class CIRAWFilter: CIFilter, @unchecked Sendable {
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
