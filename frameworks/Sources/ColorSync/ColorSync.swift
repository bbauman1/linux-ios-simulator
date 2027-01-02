// The names of Apple's ColorSync, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ColorSync: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ColorSyncTransform: NSObject, @unchecked Sendable {
}
public struct ColorSyncAlphaInfo: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public struct ColorSyncDataDepth: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public typealias ColorSyncDataLayout = UInt32
open class ColorSyncMutableProfile: ColorSyncProfile, @unchecked Sendable {
}
open class ColorSyncProfile: NSObject, @unchecked Sendable {
  open var headroomAdaptiveGainCurve: ColorSyncProfile.HeadroomAdaptiveGainCurve? = nil
  open var headroomAdaptiveGainCurveMetadata: Data? = nil
  open func adding(headroomAdaptiveGainCurve: ColorSyncProfile.HeadroomAdaptiveGainCurve) -> ColorSyncProfile? { nil }
  open func adding(headroomAdaptiveGainCurveMetadata: Data, options: ColorSyncProfile.HeadroomAdaptiveGainCurveOptions) -> ColorSyncProfile? { nil }
}
extension ColorSyncProfile { public struct HeadroomAdaptiveGainCurve: @unchecked Sendable {
  public var applicationVersion: UInt8 = 0
  public var colorVolumeTransform: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform? = nil
  public init(applicationVersion: UInt8, colorVolumeTransform: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform? = nil) throws { self.applicationVersion = applicationVersion; self.colorVolumeTransform = colorVolumeTransform }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve { public struct ColorVolumeTransform: @unchecked Sendable {
  public var adaptiveToneMapping: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping? = nil
  public var customHDRReferenceWhite: Float? = nil
  public init(customHDRReferenceWhite: Float? = nil, adaptiveToneMapping: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping? = nil) throws { self.customHDRReferenceWhite = customHDRReferenceWhite; self.adaptiveToneMapping = adaptiveToneMapping }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform { public struct ToneMapping: @unchecked Sendable {
  public var baselineHeadroomStops: Float = 0
  public var method: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method = .referenceWhiteBased
  public init(baselineHeadroomStops: Float, method: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method) throws { self.baselineHeadroomStops = baselineHeadroomStops; self.method = method }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping { public enum Method: Sendable {
  case adaptiveGainCurveMapping(ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AdaptiveGainCurve)
  case referenceWhiteBased
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method { public struct AdaptiveGainCurve: @unchecked Sendable {
  public var alternateCurves: [ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve] = []
  public var chromaticities: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.Chromaticities = .bt2020
  public init(chromaticities: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.Chromaticities, alternateCurves: [ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve]) throws { self.chromaticities = chromaticities; self.alternateCurves = alternateCurves }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method { public struct AlternateCurve: @unchecked Sendable {
  public var componentMix: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ComponentMix = .lumaA
  private var _controlPoints: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints?; public var controlPoints: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints { get { _controlPoints ?? ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints() } set { _controlPoints = newValue } }
  public var headroomStops: Float = 0
  public init(headroomStops: Float, componentMix: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ComponentMix, controlPoints: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints) throws { self.headroomStops = headroomStops; self.componentMix = componentMix; self.controlPoints = controlPoints }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve { public struct ControlPoints: @unchecked Sendable {
  public var slopes: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints.Slopes = .interpolate
  public var x: [Float] = []
  public var y: [Float] = []
  public init(x: [Float], y: [Float], slopes: ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints.Slopes) throws { self.x = x; self.y = y; self.slopes = slopes }
  init() {}
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve.ControlPoints { public enum Slopes: Sendable {
  case interpolate
  case tangent([Float])
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method.AlternateCurve { public enum ComponentMix: Sendable {
  case freeStyle(red: Float, green: Float, blue: Float, maxRGB: Float, minRGB: Float, component: Float)
  case lumaA
  case maxRGB
  case perComponent
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve.ColorVolumeTransform.ToneMapping.Method { public enum Chromaticities: Sendable {
  case bt2020
  case bt709
  case custom(red: [2 of Float], green: [2 of Float], blue: [2 of Float], white: [2 of Float])
  case displayP3
} }
extension ColorSyncProfile.HeadroomAdaptiveGainCurve { public enum Error: Swift.Error, Sendable {
  case invalidCustomChromaticities
  case invalidHDRReferenceWhite(Float)
  case mismatchedControlPointArrays(x: Int, y: Int)
  case mismatchedTangentCount(got: Int, expected: Int)
  case negativeBaselineHeadroom(Float)
  case negativeHeadroomStops(Float)
  case tooManyAlternateCurves(count: Int, limit: Int)
  case tooManyControlPoints(count: Int, limit: Int)
  case unsupportedApplicationVersion(UInt8)
  case zeroFreeStyleWeights
} }
extension ColorSyncProfile { public struct HeadroomAdaptiveGainCurveOptions: @unchecked Sendable {
  public init() {  }
} }
public typealias ColorSyncProfileIterateCallback = (ColorSyncProfile, UnsafeMutableRawPointer?) -> Bool
public struct ColorSyncMD5: @unchecked Sendable {
  private var _digest: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)?; public var digest: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8) { get { _digest ?? _missing() } set { _digest = newValue } }
  public init() {  }
  public init(digest: (UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8, UInt8)) { self.digest = digest }
}
public typealias ColorSyncDeviceProfileIterateCallback = (CFDictionary, UnsafeMutableRawPointer?) -> Bool
open class ColorSyncCMM: NSObject, @unchecked Sendable {
}
// typealias ColorSyncCMMIterateCallback
// typealias CMMApplyTransformProc
// typealias CMMCreateTransformPropertyProc
// typealias CMMInitializeLinkProfileProc
// typealias CMMInitializeTransformProc
public func ColorSyncTransformCreate(_ a: CFArray?, _ b: CFDictionary?) -> Unmanaged<ColorSyncTransform>? { nil }
public func ColorSyncTransformConvert(_ a: ColorSyncTransform!, _ b: Int, _ c: Int, _ d: UnsafeMutableRawPointer!, _ e: ColorSyncDataDepth, _ f: ColorSyncDataLayout, _ g: Int, _ h: UnsafeRawPointer!, _ i: ColorSyncDataDepth, _ j: ColorSyncDataLayout, _ k: Int, _ l: CFDictionary?) -> Bool { false }
public func ColorSyncTransformGetProfileSequence(_ a: ColorSyncTransform!) -> Unmanaged<CFArray>? { nil }
public func ColorSyncTransformCopyProperty(_ a: ColorSyncTransform!, _ b: CFTypeRef!, _ c: CFDictionary?) -> Unmanaged<CFTypeRef>? { nil }
public func ColorSyncTransformSetProperty(_ a: ColorSyncTransform!, _ b: CFTypeRef!, _ c: CFTypeRef?) {  }
public func ColorSyncTransformGetTypeID() -> CFTypeID { _cfTypeID(of: ColorSyncTransform.self) }
public let kColorSyncRenderingIntent: Unmanaged<CFString>! = nil
public let kColorSyncRenderingIntentPerceptual: Unmanaged<CFString>! = nil
public let kColorSyncRenderingIntentRelative: Unmanaged<CFString>! = nil
public let kColorSyncRenderingIntentSaturation: Unmanaged<CFString>! = nil
public let kColorSyncRenderingIntentAbsolute: Unmanaged<CFString>! = nil
public let kColorSyncRenderingIntentUseProfileHeader: Unmanaged<CFString>! = nil
public func ColorSyncProfileCreateLink(_ a: CFArray!, _ b: CFDictionary?) -> Unmanaged<ColorSyncProfile>? { nil }
public let kColorSyncTransformDeviceToDevice: Unmanaged<CFString>! = nil
public let kColorSyncTransformGamutCheck: Unmanaged<CFString>! = nil
public let kColorSyncProfile: Unmanaged<CFString>! = nil
public let kColorSyncTransformCreator: Unmanaged<CFString>! = nil
public let kColorSyncTransformDeviceToPCS: Unmanaged<CFString>! = nil
public let kColorSyncTransformDstSpace: Unmanaged<CFString>! = nil
public let kColorSyncTransformInfo: Unmanaged<CFString>! = nil
public let kColorSyncTransformPCSToDevice: Unmanaged<CFString>! = nil
public let kColorSyncTransformPCSToPCS: Unmanaged<CFString>! = nil
public let kColorSyncTransformProfileSequnce: Unmanaged<CFString>! = nil
public let kColorSyncTransformSrcSpace: Unmanaged<CFString>! = nil
public let kColorSyncTransformTag: Unmanaged<CFString>! = nil
public func ColorSyncCreateCodeFragment(_ a: CFArray!, _ b: CFDictionary!) -> Unmanaged<CFTypeRef>! { nil }
public let kColorSyncTransformCodeFragmentType: Unmanaged<CFString>! = nil
public let kColorSyncTransformCodeFragmentMD5: Unmanaged<CFString>! = nil
public let kColorSyncTransformFullConversionData: Unmanaged<CFString>! = nil
public let kColorSyncTransformParametricConversionData: Unmanaged<CFString>! = nil
public let kColorSyncTransformSimplifiedConversionData: Unmanaged<CFString>! = nil
public let kColorSyncConversionBPC: Unmanaged<CFString>! = nil
public let kColorSyncFixedPointRange: Unmanaged<CFString>! = nil
public let kColorSyncConversionParamCurve0: Unmanaged<CFString>! = nil
public let kColorSyncConversionParamCurve1: Unmanaged<CFString>! = nil
public let kColorSyncConversionParamCurve2: Unmanaged<CFString>! = nil
public let kColorSyncConversionParamCurve3: Unmanaged<CFString>! = nil
public let kColorSyncConversionParamCurve4: Unmanaged<CFString>! = nil
public let kColorSyncConversionMatrix: Unmanaged<CFString>! = nil
public let kColorSyncConversion1DLut: Unmanaged<CFString>! = nil
public let kColorSyncConversion3DLut: Unmanaged<CFString>! = nil
public let kColorSyncConversionNDLut: Unmanaged<CFString>! = nil
public let kColorSyncConversionGridPoints: Unmanaged<CFString>! = nil
public let kColorSyncConversionChannelID: Unmanaged<CFString>! = nil
public let kColorSyncConversionInpChan: Unmanaged<CFString>! = nil
public let kColorSyncConversionOutChan: Unmanaged<CFString>! = nil
public let kColorSyncBestQuality: Unmanaged<CFString>! = nil
public let kColorSyncBlackPointCompensation: Unmanaged<CFString>! = nil
public let kColorSyncConvertQuality: Unmanaged<CFString>! = nil
public let kColorSyncDraftQuality: Unmanaged<CFString>! = nil
public let kColorSyncNormalQuality: Unmanaged<CFString>! = nil
public let kColorSyncExtendedRange: Unmanaged<CFString>! = nil
public let kColorSyncConvertUseExtendedRange: Unmanaged<CFString>! = nil
public let kColorSyncTransformUseITU709OETF: Unmanaged<CFString>! = nil
public let kColorSyncHDRDerivative: Unmanaged<CFString>! = nil
public let kColorSyncPQDerivative: Unmanaged<CFString>! = nil
public let kColorSyncHLGDerivative: Unmanaged<CFString>! = nil
public let kColorSyncPreferredCMM: Unmanaged<CFString>! = nil
// let kColorSyncAlphaFirst: ColorSyncAlphaInfo
public let kColorSyncAlphaInfoMask: Int = 31
// let kColorSyncAlphaLast: ColorSyncAlphaInfo
// let kColorSyncAlphaNone: ColorSyncAlphaInfo
// let kColorSyncAlphaNoneSkipFirst: ColorSyncAlphaInfo
// let kColorSyncAlphaNoneSkipLast: ColorSyncAlphaInfo
// let kColorSyncAlphaPremultipliedFirst: ColorSyncAlphaInfo
// let kColorSyncAlphaPremultipliedLast: ColorSyncAlphaInfo
public let kColorSyncByteOrder16Big: Int = 12288
public let kColorSyncByteOrder16Little: Int = 4096
public let kColorSyncByteOrder32Big: Int = 16384
public let kColorSyncByteOrder32Little: Int = 8192
public let kColorSyncByteOrderDefault: Int = 0
public let kColorSyncByteOrderMask: Int = 28672
// let kColorSync10BitInteger: ColorSyncDataDepth
// let kColorSync16BitFloat: ColorSyncDataDepth
// let kColorSync16BitInteger: ColorSyncDataDepth
// let kColorSync1BitGamut: ColorSyncDataDepth
// let kColorSync32BitFloat: ColorSyncDataDepth
// let kColorSync32BitInteger: ColorSyncDataDepth
// let kColorSync32BitNamedColorIndex: ColorSyncDataDepth
// let kColorSync8BitInteger: ColorSyncDataDepth
public func ColorSyncProfileCreateWithName(_ a: CFString!) -> Unmanaged<ColorSyncProfile>? { nil }
public func ColorSyncProfileCreateWithURL(_ a: CFURL!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<ColorSyncProfile>? { nil }
public func ColorSyncProfileCreateWithURLAndOptions(_ a: CFURL!, _ b: CFDictionary?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<ColorSyncProfile>? { nil }
public func ColorSyncProfileCreateMutable() -> Unmanaged<ColorSyncMutableProfile>? { nil }
public func ColorSyncProfileCreateMutableCopy(_ a: ColorSyncProfile!) -> Unmanaged<ColorSyncMutableProfile>? { nil }
public func ColorSyncProfileCopyData(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFData>! { nil }
public func ColorSyncProfileCreate(_ a: CFData!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<ColorSyncProfile>? { nil }
public let kColorSyncSRGBProfile: Unmanaged<CFString>! = nil
public let kColorSyncAdobeRGB1998Profile: Unmanaged<CFString>! = nil
public let kColorSyncDisplayP3Profile: Unmanaged<CFString>! = nil
public let kColorSyncDCIP3Profile: Unmanaged<CFString>! = nil
public let kColorSyncITUR709Profile: Unmanaged<CFString>! = nil
public let kColorSyncITUR2020Profile: Unmanaged<CFString>! = nil
public let kColorSyncROMMRGBProfile: Unmanaged<CFString>! = nil
public let kColorSyncACESCGLinearProfile: Unmanaged<CFString>! = nil
public let kColorSyncGenericRGBProfile: Unmanaged<CFString>! = nil
public let kColorSyncGenericGrayProfile: Unmanaged<CFString>! = nil
public let kColorSyncGenericGrayGamma22Profile: Unmanaged<CFString>! = nil
public let kColorSyncGenericCMYKProfile: Unmanaged<CFString>! = nil
public let kColorSyncGenericLabProfile: Unmanaged<CFString>! = nil
public let kColorSyncGenericXYZProfile: Unmanaged<CFString>! = nil
public let kColorSyncWebSafeColorsProfile: Unmanaged<CFString>! = nil
public func ColorSyncProfileCopyDescriptionString(_ a: ColorSyncProfile!) -> Unmanaged<CFString>? { nil }
public func ColorSyncProfileCopyHeader(_ a: ColorSyncProfile!) -> Unmanaged<CFData>! { nil }
public func ColorSyncProfileGetURL(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFURL>! { nil }
public func ColorSyncProfileGetTypeID() -> CFTypeID { _cfTypeID(of: ColorSyncProfile.self) }
public func ColorSyncProfileContainsTag(_ a: ColorSyncProfile!, _ b: CFString!) -> Bool { false }
public func ColorSyncProfileCopyTag(_ a: ColorSyncProfile!, _ b: CFString!) -> Unmanaged<CFData>? { nil }
public func ColorSyncProfileCopyTagSignatures(_ a: ColorSyncProfile!) -> Unmanaged<CFArray>? { nil }
public func ColorSyncProfileRemoveTag(_ a: ColorSyncMutableProfile!, _ b: CFString!) {  }
public func ColorSyncProfileSetHeader(_ a: ColorSyncMutableProfile!, _ b: CFData!) {  }
public func ColorSyncProfileSetTag(_ a: ColorSyncMutableProfile!, _ b: CFString!, _ c: CFData!) {  }
public func ColorSyncProfileIsWideGamut(_ a: ColorSyncProfile!) -> Bool { false }
public func ColorSyncProfileIsPQBased(_ a: ColorSyncProfile!) -> Bool { false }
public func ColorSyncProfileIsHLGBased(_ a: ColorSyncProfile!) -> Bool { false }
public func ColorSyncProfileIsMatrixBased(_ a: ColorSyncProfile!) -> Bool { false }
public func ColorSyncProfileEstimateGamma(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Float { 0 }
public func ColorSyncProfileVerify(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { false }
public func ColorSyncIterateInstalledProfiles(_ a: ColorSyncProfileIterateCallback?, _ b: UnsafeMutablePointer<UInt32>?, _ c: UnsafeMutableRawPointer?, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) {  }
public func ColorSyncProfileInstall(_ a: ColorSyncProfile!, _ b: CFString!, _ c: CFString!, _ d: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { false }
public func ColorSyncProfileUninstall(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Bool { false }
public func ColorSyncIterateInstalledProfilesWithOptions(_ a: ColorSyncProfileIterateCallback?, _ b: UnsafeMutablePointer<UInt32>?, _ c: UnsafeMutableRawPointer?, _ d: CFDictionary?, _ e: UnsafeMutablePointer<Unmanaged<CFError>?>?) {  }
public let COLORSYNC_PROFILE_INSTALL_ENTITLEMENT: String = "COLORSYNC_PROFILE_INSTALL_ENTITLEMENT"
public let kColorSyncProfileComputerDomain: Unmanaged<CFString>! = nil
public let kColorSyncProfileUserDomain: Unmanaged<CFString>! = nil
public let kColorSyncProfileClass: Unmanaged<CFString>! = nil
public let kColorSyncProfileColorSpace: Unmanaged<CFString>! = nil
public let kColorSyncProfileDescription: Unmanaged<CFString>! = nil
public let kColorSyncProfileHeader: Unmanaged<CFString>! = nil
public let kColorSyncProfileIsValid: Unmanaged<CFString>! = nil
public let kColorSyncProfilePCS: Unmanaged<CFString>! = nil
public let kColorSyncProfileURL: Unmanaged<CFString>! = nil
public func ColorSyncProfileGetMD5(_ a: ColorSyncProfile!) -> ColorSyncMD5 { ColorSyncMD5() }
public let COLORSYNC_MD5_LENGTH: Int32 = 16
public let kColorSyncProfileMD5Digest: Unmanaged<CFString>! = nil
public let kColorSyncProfileRepositoryChangeNotification: Unmanaged<CFString>! = nil
public let kColorSyncProfileCacheSeed: Unmanaged<CFString>! = nil
public let kColorSyncWaitForCacheReply: Unmanaged<CFString>! = nil
public func ColorSyncProfileContainsHeadroomAdaptiveGainCurve(_ a: ColorSyncProfile) -> Bool { false }
// let kColorSyncAlternateCurveCount: Unmanaged<CFString>
// let kColorSyncAlternateGainCurveInfo: Unmanaged<CFString>
// let kColorSyncBaselineHeadroomStops: Unmanaged<CFString>
// let kColorSyncCustomHDRReferenceWhite: Unmanaged<CFString>
// let kColorSyncHeadroomAdaptiveGainCurveApplicationVersion: Unmanaged<CFString>
// let kColorSyncHeadroomAdaptiveGainCurveColorVolumeTransform: Unmanaged<CFString>
// let kColorSyncHeadroomAdaptiveGainCurveInfo: Unmanaged<CFString>
// let kColorSyncHeadroomAdaptiveToneMappingInfo: Unmanaged<CFString>
// let kColorSyncAlternateCurveHeadroomStops: Unmanaged<CFString>
// let kColorSyncCommonComponentMixing: Unmanaged<CFString>
// let kColorSyncCommonCurveParameters: Unmanaged<CFString>
// let kColorSyncComponentMix: Unmanaged<CFString>
// let kColorSyncControlPointSlopes: Unmanaged<CFString>
// let kColorSyncControlPointsX: Unmanaged<CFString>
// let kColorSyncControlPointsY: Unmanaged<CFString>
// let kColorSyncGainCurveChromaticities: Unmanaged<CFString>
// let kColorSyncInterpolateSlopes: Unmanaged<CFString>
// let kColorSyncMaxControlPointIndex: Unmanaged<CFString>
// let kColorSyncCoefficientBlue: Unmanaged<CFString>
// let kColorSyncCoefficientComponent: Unmanaged<CFString>
// let kColorSyncCoefficientGreen: Unmanaged<CFString>
// let kColorSyncCoefficientMaxRGB: Unmanaged<CFString>
// let kColorSyncCoefficientMinRGB: Unmanaged<CFString>
// let kColorSyncCoefficientRed: Unmanaged<CFString>
// let kColorSyncComponentCoefficients: Unmanaged<CFString>
public func ColorSyncDeviceCopyDeviceInfo(_ a: CFString!, _ b: CFUUID!) -> Unmanaged<CFDictionary>? { nil }
public func ColorSyncDeviceSetCustomProfiles(_ a: CFString!, _ b: CFUUID!, _ c: CFDictionary!) -> Bool { false }
public func ColorSyncIterateDeviceProfiles(_ a: ColorSyncDeviceProfileIterateCallback!, _ b: UnsafeMutableRawPointer?) {  }
public func ColorSyncProfileCreateDeviceProfile(_ a: CFString!, _ b: CFUUID!, _ c: CFTypeRef!) -> Unmanaged<ColorSyncProfile>? { nil }
public func ColorSyncRegisterDevice(_ a: CFString!, _ b: CFUUID!, _ c: CFDictionary!) -> Bool { false }
public func ColorSyncUnregisterDevice(_ a: CFString!, _ b: CFUUID!) -> Bool { false }
public let kColorSyncCameraDeviceClass: Unmanaged<CFString>! = nil
public let kColorSyncDeviceClass: Unmanaged<CFString>! = nil
public let kColorSyncDisplayDeviceClass: Unmanaged<CFString>! = nil
public let kColorSyncPrinterDeviceClass: Unmanaged<CFString>! = nil
public let kColorSyncScannerDeviceClass: Unmanaged<CFString>! = nil
public let kColorSyncDeviceID: Unmanaged<CFString>! = nil
public let kColorSyncDeviceDescription: Unmanaged<CFString>! = nil
public let kColorSyncDeviceDescriptions: Unmanaged<CFString>! = nil
public let kColorSyncDeviceModeDescription: Unmanaged<CFString>! = nil
public let kColorSyncDeviceModeDescriptions: Unmanaged<CFString>! = nil
public let kColorSyncDeviceHostScope: Unmanaged<CFString>! = nil
public let kColorSyncDeviceUserScope: Unmanaged<CFString>! = nil
public let kColorSyncDeviceDefaultProfileID: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfileID: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfileURL: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfileIsCurrent: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfileIsDefault: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfileIsFactory: Unmanaged<CFString>! = nil
public let kColorSyncProfileHostScope: Unmanaged<CFString>! = nil
public let kColorSyncProfileUserScope: Unmanaged<CFString>! = nil
public let kColorSyncCustomProfiles: Unmanaged<CFString>! = nil
public let kColorSyncFactoryProfiles: Unmanaged<CFString>! = nil
public let kColorSyncDoNotSubstituteProfiles: Unmanaged<CFString>! = nil
public let kColorSyncDeviceProfilesNotification: Unmanaged<CFString>! = nil
public let kColorSyncDeviceRegisteredNotification: Unmanaged<CFString>! = nil
public let kColorSyncDeviceUnregisteredNotification: Unmanaged<CFString>! = nil
public let kColorSyncDisplayDeviceProfilesNotification: Unmanaged<CFString>! = nil
public let kColorSyncRegistrationUpdateWindowServer: Unmanaged<CFString>! = nil
public func ColorSyncProfileCreateWithDisplayID(_ a: UInt32) -> Unmanaged<ColorSyncProfile>? { nil }
public func ColorSyncProfileEstimateGammaWithDisplayID(_ a: Int32, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Float { 0 }
public func ColorSyncProfileGetDisplayTransferFormulaFromVCGT(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Float>!, _ c: UnsafeMutablePointer<Float>!, _ d: UnsafeMutablePointer<Float>!, _ e: UnsafeMutablePointer<Float>!, _ f: UnsafeMutablePointer<Float>!, _ g: UnsafeMutablePointer<Float>!, _ h: UnsafeMutablePointer<Float>!, _ i: UnsafeMutablePointer<Float>!, _ j: UnsafeMutablePointer<Float>!) -> Bool { false }
public func ColorSyncProfileCreateDisplayTransferTablesFromVCGT(_ a: ColorSyncProfile!, _ b: UnsafeMutablePointer<Int>!) -> Unmanaged<CFData>? { nil }
public func CGDisplayCreateUUIDFromDisplayID(_ a: UInt32) -> Unmanaged<CFUUID>! { nil }
public func CGDisplayGetDisplayIDFromUUID(_ a: CFUUID!) -> UInt32 { 0 }
public func ColorSyncCMMCopyCMMIdentifier(_ a: ColorSyncCMM!) -> Unmanaged<CFString>? { nil }
public func ColorSyncCMMCopyLocalizedName(_ a: ColorSyncCMM!) -> Unmanaged<CFString>? { nil }
public func ColorSyncCMMGetTypeID() -> CFTypeID { _cfTypeID(of: ColorSyncCMM.self) }
public let kCMMApplyTransformProcName: Unmanaged<CFString>! = nil
public let kCMMCreateTransformPropertyProcName: Unmanaged<CFString>! = nil
public let kCMMInitializeLinkProfileProcName: Unmanaged<CFString>! = nil
public let kCMMInitializeTransformProcName: Unmanaged<CFString>! = nil
public let kColorSyncSigAbstractClass: Unmanaged<CFString>! = nil
public let kColorSyncSigColorSpaceClass: Unmanaged<CFString>! = nil
public let kColorSyncSigDisplayClass: Unmanaged<CFString>! = nil
public let kColorSyncSigInputClass: Unmanaged<CFString>! = nil
public let kColorSyncSigLinkClass: Unmanaged<CFString>! = nil
public let kColorSyncSigNamedColorClass: Unmanaged<CFString>! = nil
public let kColorSyncSigOutputClass: Unmanaged<CFString>! = nil
public let kColorSyncSigCmykData: Unmanaged<CFString>! = nil
public let kColorSyncSigGrayData: Unmanaged<CFString>! = nil
public let kColorSyncSigLabData: Unmanaged<CFString>! = nil
public let kColorSyncSigRgbData: Unmanaged<CFString>! = nil
public let kColorSyncSigXYZData: Unmanaged<CFString>! = nil
public let kColorSyncSigAToB0Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigAToB1Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigAToB2Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigBToA0Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigBToA1Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigBToA2Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigRedColorantTag: Unmanaged<CFString>! = nil
public let kColorSyncSigGreenColorantTag: Unmanaged<CFString>! = nil
public let kColorSyncSigBlueColorantTag: Unmanaged<CFString>! = nil
public let kColorSyncSigRedTRCTag: Unmanaged<CFString>! = nil
public let kColorSyncSigGreenTRCTag: Unmanaged<CFString>! = nil
public let kColorSyncSigBlueTRCTag: Unmanaged<CFString>! = nil
public let kColorSyncSigGrayTRCTag: Unmanaged<CFString>! = nil
public let kColorSyncSigMediaBlackPointTag: Unmanaged<CFString>! = nil
public let kColorSyncSigMediaWhitePointTag: Unmanaged<CFString>! = nil
public let kColorSyncSigPreview0Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigPreview1Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigPreview2Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigCopyrightTag: Unmanaged<CFString>! = nil
public let kColorSyncSigDeviceMfgDescTag: Unmanaged<CFString>! = nil
public let kColorSyncSigDeviceModelDescTag: Unmanaged<CFString>! = nil
public let kColorSyncSigGamutTag: Unmanaged<CFString>! = nil
public let kColorSyncSigNamedColor2Tag: Unmanaged<CFString>! = nil
public let kColorSyncSigProfileDescriptionTag: Unmanaged<CFString>! = nil
public let kColorSyncSigProfileSequenceDescTag: Unmanaged<CFString>! = nil
public let kColorSyncSigTechnologyTag: Unmanaged<CFString>! = nil
public let kColorSyncSigViewingCondDescTag: Unmanaged<CFString>! = nil
public let kColorSyncSigViewingConditionsTag: Unmanaged<CFString>! = nil
public let COLORSYNC_API_VERSION: Int = 452984832
public func ColorSyncAPIVersion() -> UInt32 { 0 }
public let icVersion4Number: Int = 67108864
public let icVersion4Point4Number: Int = 71303168
