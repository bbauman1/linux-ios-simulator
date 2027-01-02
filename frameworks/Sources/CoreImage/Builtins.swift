import Foundation

// The typed filters of CIFilterBuiltins. Made by a script from the list in Filters.swift; change both together. MoreBuiltins.swift has the others.

public protocol CIFilterProtocol: AnyObject { var outputImage: CIImage? { get } }
extension CIFilter: CIFilterProtocol {}
/// Values of every filter, by name. The protocols below choose which ones a filter shows.
public final class CITypedFilter: CIFilter, @unchecked Sendable {
  public var inputImage: CIImage? { get { image("inputImage") } set { set(newValue, "inputImage") } }
  public var radius: Float { get { number("inputRadius") } set { set(newValue, "inputRadius") } }
  public var intensity: Float { get { number("inputIntensity") } set { set(newValue, "inputIntensity") } }
  public var sharpness: Float { get { number("inputSharpness") } set { set(newValue, "inputSharpness") } }
  public var saturation: Float { get { number("inputSaturation") } set { set(newValue, "inputSaturation") } }
  public var brightness: Float { get { number("inputBrightness") } set { set(newValue, "inputBrightness") } }
  public var contrast: Float { get { number("inputContrast") } set { set(newValue, "inputContrast") } }
  public var ev: Float { get { number("inputEV") } set { set(newValue, "inputEV") } }
  public var power: Float { get { number("inputPower") } set { set(newValue, "inputPower") } }
  public var amount: Float { get { number("inputAmount") } set { set(newValue, "inputAmount") } }
  public var angle: Float { get { number("inputAngle") } set { set(newValue, "inputAngle") } }
  public var rVector: CIVector { get { vector("inputRVector") } set { set(newValue, "inputRVector") } }
  public var gVector: CIVector { get { vector("inputGVector") } set { set(newValue, "inputGVector") } }
  public var bVector: CIVector { get { vector("inputBVector") } set { set(newValue, "inputBVector") } }
  public var aVector: CIVector { get { vector("inputAVector") } set { set(newValue, "inputAVector") } }
  public var biasVector: CIVector { get { vector("inputBiasVector") } set { set(newValue, "inputBiasVector") } }
  public var minComponents: CIVector { get { vector("inputMinComponents") } set { set(newValue, "inputMinComponents") } }
  public var maxComponents: CIVector { get { vector("inputMaxComponents") } set { set(newValue, "inputMaxComponents") } }
  public var color: CIColor { get { color("inputColor") } set { set(newValue, "inputColor") } }
  public var color0: CIColor { get { color("inputColor0") } set { set(newValue, "inputColor0") } }
  public var color1: CIColor { get { color("inputColor1") } set { set(newValue, "inputColor1") } }
  public var levels: Float { get { number("inputLevels") } set { set(newValue, "inputLevels") } }
  public var threshold: Float { get { number("inputThreshold") } set { set(newValue, "inputThreshold") } }
  public var backgroundImage: CIImage? { get { image("inputBackgroundImage") } set { set(newValue, "inputBackgroundImage") } }
  public var maskImage: CIImage? { get { image("inputMaskImage") } set { set(newValue, "inputMaskImage") } }
  public var targetImage: CIImage? { get { image("inputTargetImage") } set { set(newValue, "inputTargetImage") } }
  public var time: Float { get { number("inputTime") } set { set(newValue, "inputTime") } }
  public var transform: CGAffineTransform { get { value(forKey: "inputTransform") as? CGAffineTransform ?? .identity } set { set(newValue, "inputTransform") } }
  public var scale: Float { get { number("inputScale") } set { set(newValue, "inputScale") } }
  public var aspectRatio: Float { get { number("inputAspectRatio") } set { set(newValue, "inputAspectRatio") } }
  public var center: CGPoint { get { point("inputCenter") } set { set(CIVector(cgPoint: newValue), "inputCenter") } }
  public var point0: CGPoint { get { point("inputPoint0") } set { set(CIVector(cgPoint: newValue), "inputPoint0") } }
  public var point1: CGPoint { get { point("inputPoint1") } set { set(CIVector(cgPoint: newValue), "inputPoint1") } }
  public var radius0: Float { get { number("inputRadius0") } set { set(newValue, "inputRadius0") } }
  public var radius1: Float { get { number("inputRadius1") } set { set(newValue, "inputRadius1") } }
  public var width: Float { get { number("inputWidth") } set { set(newValue, "inputWidth") } }
  public var message: Data { get { value(forKey: "inputMessage") as? Data ?? Data() } set { set(newValue, "inputMessage") } }
  public var correctionLevel: String { get { value(forKey: "inputCorrectionLevel") as? String ?? "" } set { set(newValue, "inputCorrectionLevel") } }
  public override func copy(with zone: NSZone? = nil) -> Any { let other = CITypedFilter(name: name, recipe: recipes[name]!); for key in inputKeys { other.setValue(value(forKey: key), forKey: key) }; return other }
}
func typed(_ name: String) -> CITypedFilter { CITypedFilter(name: name, recipe: recipes[name]!) }

public protocol CIGaussianBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIBoxBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIUnsharpMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var intensity: Float { get set } }
public protocol CISharpenLuminance: CIFilterProtocol { var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var radius: Float { get set } }
public protocol CIMorphologyMaximum: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMorphologyMinimum: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIColorControls: CIFilterProtocol { var inputImage: CIImage? { get set }; var saturation: Float { get set }; var brightness: Float { get set }; var contrast: Float { get set } }
public protocol CIExposureAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var ev: Float { get set } }
public protocol CIGammaAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var power: Float { get set } }
public protocol CIVibrance: CIFilterProtocol { var inputImage: CIImage? { get set }; var amount: Float { get set } }
public protocol CIHueAdjust: CIFilterProtocol { var inputImage: CIImage? { get set }; var angle: Float { get set } }
public protocol CIColorInvert: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIColorMatrix: CIFilterProtocol { var inputImage: CIImage? { get set }; var rVector: CIVector { get set }; var gVector: CIVector { get set }; var bVector: CIVector { get set }; var aVector: CIVector { get set }; var biasVector: CIVector { get set } }
public protocol CIColorClamp: CIFilterProtocol { var inputImage: CIImage? { get set }; var minComponents: CIVector { get set }; var maxComponents: CIVector { get set } }
public protocol CIColorMonochrome: CIFilterProtocol { var inputImage: CIImage? { get set }; var color: CIColor { get set }; var intensity: Float { get set } }
public protocol CIFalseColor: CIFilterProtocol { var inputImage: CIImage? { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CISepiaTone: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CIColorPosterize: CIFilterProtocol { var inputImage: CIImage? { get set }; var levels: Float { get set } }
public protocol CIColorThreshold: CIFilterProtocol { var inputImage: CIImage? { get set }; var threshold: Float { get set } }
public protocol CIMaskToAlpha: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMaximumComponent: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMinimumComponent: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CILinearToSRGBToneCurve: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CISRGBToneCurveToLinear: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIVignette: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var intensity: Float { get set } }
public protocol CIPhotoEffect: CIFilterProtocol { var inputImage: CIImage? { get set }; var extrapolate: Bool { get set } }
public protocol CICompositeOperation: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set } }
public protocol CIBlendWithMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var backgroundImage: CIImage? { get set }; var maskImage: CIImage? { get set } }
public protocol CIDissolveTransition: CIFilterProtocol { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var time: Float { get set } }
public protocol CIAffineClamp: CIFilterProtocol { var inputImage: CIImage? { get set }; var transform: CGAffineTransform { get set } }
public protocol CILanczosScaleTransform: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var aspectRatio: Float { get set } }
public protocol CIEdges: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CICrystallize: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var center: CGPoint { get set } }
public protocol CIPixellate: CIFilterProtocol { var inputImage: CIImage? { get set }; var center: CGPoint { get set }; var scale: Float { get set } }
public protocol CILinearGradient: CIFilterProtocol { var point0: CGPoint { get set }; var point1: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CIRadialGradient: CIFilterProtocol { var center: CGPoint { get set }; var radius0: Float { get set }; var radius1: Float { get set }; var color0: CIColor { get set }; var color1: CIColor { get set } }
public protocol CICheckerboardGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var width: Float { get set }; var sharpness: Float { get set } }
public protocol CIQRCodeGenerator: CIFilterProtocol { var message: Data { get set }; var correctionLevel: String { get set } }
extension CITypedFilter: CIGaussianBlur, CIBoxBlur, CIUnsharpMask, CISharpenLuminance, CIMorphologyMaximum, CIMorphologyMinimum, CIColorControls, CIExposureAdjust, CIGammaAdjust, CIVibrance, CIHueAdjust, CIColorInvert, CIColorMatrix, CIColorClamp, CIColorMonochrome, CIFalseColor, CISepiaTone, CIColorPosterize, CIColorThreshold, CIMaskToAlpha, CIMaximumComponent, CIMinimumComponent, CILinearToSRGBToneCurve, CISRGBToneCurveToLinear, CIVignette, CIPhotoEffect, CICompositeOperation, CIBlendWithMask, CIDissolveTransition, CIAffineClamp, CILanczosScaleTransform, CIPixellate, CICrystallize, CIEdges, CILinearGradient, CIRadialGradient, CICheckerboardGenerator, CIQRCodeGenerator {}

extension CIFilter {
  public class func gaussianBlur() -> any CIFilter & CIGaussianBlur { typed("CIGaussianBlur") }
  public class func boxBlur() -> any CIFilter & CIBoxBlur { typed("CIBoxBlur") }
  public class func unsharpMask() -> any CIFilter & CIUnsharpMask { typed("CIUnsharpMask") }
  public class func sharpenLuminance() -> any CIFilter & CISharpenLuminance { typed("CISharpenLuminance") }
  public class func morphologyMaximum() -> any CIFilter & CIMorphologyMaximum { typed("CIMorphologyMaximum") }
  public class func morphologyMinimum() -> any CIFilter & CIMorphologyMinimum { typed("CIMorphologyMinimum") }
  public class func colorControls() -> any CIFilter & CIColorControls { typed("CIColorControls") }
  public class func exposureAdjust() -> any CIFilter & CIExposureAdjust { typed("CIExposureAdjust") }
  public class func gammaAdjust() -> any CIFilter & CIGammaAdjust { typed("CIGammaAdjust") }
  public class func vibrance() -> any CIFilter & CIVibrance { typed("CIVibrance") }
  public class func hueAdjust() -> any CIFilter & CIHueAdjust { typed("CIHueAdjust") }
  public class func colorInvert() -> any CIFilter & CIColorInvert { typed("CIColorInvert") }
  public class func colorMatrix() -> any CIFilter & CIColorMatrix { typed("CIColorMatrix") }
  public class func colorClamp() -> any CIFilter & CIColorClamp { typed("CIColorClamp") }
  public class func colorMonochrome() -> any CIFilter & CIColorMonochrome { typed("CIColorMonochrome") }
  public class func falseColor() -> any CIFilter & CIFalseColor { typed("CIFalseColor") }
  public class func sepiaTone() -> any CIFilter & CISepiaTone { typed("CISepiaTone") }
  public class func colorPosterize() -> any CIFilter & CIColorPosterize { typed("CIColorPosterize") }
  public class func colorThreshold() -> any CIFilter & CIColorThreshold { typed("CIColorThreshold") }
  public class func maskToAlpha() -> any CIFilter & CIMaskToAlpha { typed("CIMaskToAlpha") }
  public class func maximumComponent() -> any CIFilter & CIMaximumComponent { typed("CIMaximumComponent") }
  public class func minimumComponent() -> any CIFilter & CIMinimumComponent { typed("CIMinimumComponent") }
  public class func linearToSRGBToneCurve() -> any CIFilter & CILinearToSRGBToneCurve { typed("CILinearToSRGBToneCurve") }
  public class func sRGBToneCurveToLinear() -> any CIFilter & CISRGBToneCurveToLinear { typed("CISRGBToneCurveToLinear") }
  public class func vignette() -> any CIFilter & CIVignette { typed("CIVignette") }
  public class func photoEffectMono() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectMono") }
  public class func photoEffectTonal() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectTonal") }
  public class func photoEffectNoir() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectNoir") }
  public class func photoEffectFade() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectFade") }
  public class func photoEffectChrome() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectChrome") }
  public class func photoEffectProcess() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectProcess") }
  public class func photoEffectTransfer() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectTransfer") }
  public class func photoEffectInstant() -> any CIFilter & CIPhotoEffect { typed("CIPhotoEffectInstant") }
  public class func sourceOverCompositing() -> any CIFilter & CICompositeOperation { typed("CISourceOverCompositing") }
  public class func sourceInCompositing() -> any CIFilter & CICompositeOperation { typed("CISourceInCompositing") }
  public class func sourceOutCompositing() -> any CIFilter & CICompositeOperation { typed("CISourceOutCompositing") }
  public class func sourceAtopCompositing() -> any CIFilter & CICompositeOperation { typed("CISourceAtopCompositing") }
  public class func additionCompositing() -> any CIFilter & CICompositeOperation { typed("CIAdditionCompositing") }
  public class func multiplyCompositing() -> any CIFilter & CICompositeOperation { typed("CIMultiplyCompositing") }
  public class func maximumCompositing() -> any CIFilter & CICompositeOperation { typed("CIMaximumCompositing") }
  public class func minimumCompositing() -> any CIFilter & CICompositeOperation { typed("CIMinimumCompositing") }
  public class func multiplyBlendMode() -> any CIFilter & CICompositeOperation { typed("CIMultiplyBlendMode") }
  public class func screenBlendMode() -> any CIFilter & CICompositeOperation { typed("CIScreenBlendMode") }
  public class func overlayBlendMode() -> any CIFilter & CICompositeOperation { typed("CIOverlayBlendMode") }
  public class func hardLightBlendMode() -> any CIFilter & CICompositeOperation { typed("CIHardLightBlendMode") }
  public class func softLightBlendMode() -> any CIFilter & CICompositeOperation { typed("CISoftLightBlendMode") }
  public class func darkenBlendMode() -> any CIFilter & CICompositeOperation { typed("CIDarkenBlendMode") }
  public class func lightenBlendMode() -> any CIFilter & CICompositeOperation { typed("CILightenBlendMode") }
  public class func differenceBlendMode() -> any CIFilter & CICompositeOperation { typed("CIDifferenceBlendMode") }
  public class func exclusionBlendMode() -> any CIFilter & CICompositeOperation { typed("CIExclusionBlendMode") }
  public class func colorDodgeBlendMode() -> any CIFilter & CICompositeOperation { typed("CIColorDodgeBlendMode") }
  public class func colorBurnBlendMode() -> any CIFilter & CICompositeOperation { typed("CIColorBurnBlendMode") }
  public class func blendWithMask() -> any CIFilter & CIBlendWithMask { typed("CIBlendWithMask") }
  public class func blendWithAlphaMask() -> any CIFilter & CIBlendWithMask { typed("CIBlendWithAlphaMask") }
  public class func dissolveTransition() -> any CIFilter & CIDissolveTransition { typed("CIDissolveTransition") }
  public class func affineClamp() -> any CIFilter & CIAffineClamp { typed("CIAffineClamp") }
  public class func lanczosScaleTransform() -> any CIFilter & CILanczosScaleTransform { typed("CILanczosScaleTransform") }
  public class func edges() -> any CIFilter & CIEdges { typed("CIEdges") }
  public class func crystallize() -> any CIFilter & CICrystallize { typed("CICrystallize") }
  public class func pixellate() -> any CIFilter & CIPixellate { typed("CIPixellate") }
  public class func linearGradient() -> any CIFilter & CILinearGradient { typed("CILinearGradient") }
  public class func radialGradient() -> any CIFilter & CIRadialGradient { typed("CIRadialGradient") }
  public class func checkerboardGenerator() -> any CIFilter & CICheckerboardGenerator { typed("CICheckerboardGenerator") }
  public class func qrCodeGenerator() -> any CIFilter & CIQRCodeGenerator { typed("CIQRCodeGenerator") }
}
