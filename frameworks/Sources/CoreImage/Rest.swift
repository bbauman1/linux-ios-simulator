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
  public func prepareRender(_ a: CIImage, from: CGRect, to: CIRenderDestination, at: CGPoint) throws { throw _unavailable() }
  public func startTask(toClear: CIRenderDestination) throws -> CIRenderTask { throw _unavailable() }
  public func startTask(toRender: CIImage, from: CGRect, to: CIRenderDestination, at: CGPoint) throws -> CIRenderTask { throw _unavailable() }
  public func startTask(toRender: CIImage, to: CIRenderDestination) throws -> CIRenderTask { throw _unavailable() }
  public func createCGLayer(with: CGSize, info: CFDictionary? = nil) -> CGLayer? { _idle(); return nil }
  public func draw(_ a: CIImage, at: CGPoint, from: CGRect) { _idle() }
  public func calculateHDRStats(for a: CGImage) -> CGImage { _missing("calculateHDRStats") }
  public func calculateHDRStats(for a: CVPixelBuffer) { _idle() }
  public func calculateHDRStats(for a: CIImage) -> CIImage? { _idle(); return nil }
  public func createCGImage(_ a: CIImage, from: CGRect, format: CIFormat, colorSpace: CGColorSpace? = nil, deferred: Bool, calculateHDRStats: Bool) -> CGImage? { _idle(); return nil }
  public func estimateRender(_ a: CIImage, from: CGRect, to: CIRenderDestination, at: CGPoint) throws -> CIRenderTask { throw _unavailable() }
}
extension CIImageRepresentationOption {
}
extension CIContextOption {
}
extension CIImage {
  public func matchedToWorkingSpace(from: CGColorSpace) -> CIImage? { _idle(); return nil }
  public func matchedFromWorkingSpace(to: CGColorSpace) -> CIImage? { _idle(); return nil }
  public func orientationTransform(forExifOrientation: Int32) -> CGAffineTransform { _idle(); return .identity }
  public func autoAdjustmentFilters() -> [CIFilter] { _idle(); return [] }
  public func autoAdjustmentFilters(options: [CIImageAutoAdjustmentOption : Any]? = nil) -> [CIFilter] { _idle(); return [] }
  public func regionOfInterest(for a: CIImage, in b: CGRect) -> CGRect { _idle(); return .zero }
}
extension CIImageOption {
}
public struct CIImageAutoAdjustmentOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let enhance = CIImageAutoAdjustmentOption(rawValue: "enhance")
  public static let redEye = CIImageAutoAdjustmentOption(rawValue: "redEye")
  public static let features = CIImageAutoAdjustmentOption(rawValue: "features")
  public static let crop = CIImageAutoAdjustmentOption(rawValue: "crop")
  public static let level = CIImageAutoAdjustmentOption(rawValue: "level")
}
extension CIFilter {
  public convenience init!(CVPixelBuffer: CVPixelBuffer!, properties: [AnyHashable : Any]!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(imageData: Data!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(imageURL: URL!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public convenience init!(cvPixelBuffer: CVPixelBuffer!, properties: [AnyHashable : Any]!, options: [CIRAWFilterOption : Any]!) { self.init() }
  public static func bokehBlur() -> any CIFilter & CIBokehBlur { _missing("bokehBlur") }
  public static func discBlur() -> any CIFilter & CIDiscBlur { _missing("discBlur") }
  public static func maskedVariableBlur() -> any CIFilter & CIMaskedVariableBlur { _missing("maskedVariableBlur") }
  public static func median() -> any CIFilter & CIMedian { _missing("median") }
  public static func morphologyGradient() -> any CIFilter & CIMorphologyGradient { _missing("morphologyGradient") }
  public static func morphologyRectangleMaximum() -> any CIFilter & CIMorphologyRectangleMaximum { _missing("morphologyRectangleMaximum") }
  public static func morphologyRectangleMinimum() -> any CIFilter & CIMorphologyRectangleMinimum { _missing("morphologyRectangleMinimum") }
  public static func motionBlur() -> any CIFilter & CIMotionBlur { _missing("motionBlur") }
  public static func noiseReduction() -> any CIFilter & CINoiseReduction { _missing("noiseReduction") }
  public static func zoomBlur() -> any CIFilter & CIZoomBlur { _missing("zoomBlur") }
  public static func colorAbsoluteDifference() -> any CIFilter & CIColorAbsoluteDifference { _missing("colorAbsoluteDifference") }
  public static func colorPolynomial() -> any CIFilter & CIColorPolynomial { _missing("colorPolynomial") }
  public static func colorThresholdOtsu() -> any CIFilter & CIColorThresholdOtsu { _missing("colorThresholdOtsu") }
  public static func depthToDisparity() -> any CIFilter & CIDepthToDisparity { _missing("depthToDisparity") }
  public static func disparityToDepth() -> any CIFilter & CIDisparityToDepth { _missing("disparityToDepth") }
  public static func temperatureAndTint() -> any CIFilter & CITemperatureAndTint { _missing("temperatureAndTint") }
  public static func toneCurve() -> any CIFilter & CIToneCurve { _missing("toneCurve") }
  public static func whitePointAdjust() -> any CIFilter & CIWhitePointAdjust { _missing("whitePointAdjust") }
  public static func colorCrossPolynomial() -> any CIFilter & CIColorCrossPolynomial { _missing("colorCrossPolynomial") }
  public static func colorCube() -> any CIFilter & CIColorCube { _missing("colorCube") }
  public static func colorCubeWithColorSpace() -> any CIFilter & CIColorCubeWithColorSpace { _missing("colorCubeWithColorSpace") }
  public static func colorCubesMixedWithMask() -> any CIFilter & CIColorCubesMixedWithMask { _missing("colorCubesMixedWithMask") }
  public static func colorCurves() -> any CIFilter & CIColorCurves { _missing("colorCurves") }
  public static func colorMap() -> any CIFilter & CIColorMap { _missing("colorMap") }
  public static func convertLabToRGB() -> any CIFilter & CIConvertLab { _missing("convertLabToRGB") }
  public static func convertRGBtoLab() -> any CIFilter & CIConvertLab { _missing("convertRGBtoLab") }
  public static func dither() -> any CIFilter & CIDither { _missing("dither") }
  public static func documentEnhancer() -> any CIFilter & CIDocumentEnhancer { _missing("documentEnhancer") }
  public static func labDeltaE() -> any CIFilter & CILabDeltaE { _missing("labDeltaE") }
  public static func paletteCentroid() -> any CIFilter & CIPaletteCentroid { _missing("paletteCentroid") }
  public static func palettize() -> any CIFilter & CIPalettize { _missing("palettize") }
  public static func thermal() -> any CIFilter & CIThermal { _missing("thermal") }
  public static func vignetteEffect() -> any CIFilter & CIVignetteEffect { _missing("vignetteEffect") }
  public static func xRay() -> any CIFilter & CIXRay { _missing("xRay") }
  public static func colorBlendMode() -> any CIFilter & CICompositeOperation { _missing("colorBlendMode") }
  public static func divideBlendMode() -> any CIFilter & CICompositeOperation { _missing("divideBlendMode") }
  public static func hueBlendMode() -> any CIFilter & CICompositeOperation { _missing("hueBlendMode") }
  public static func linearBurnBlendMode() -> any CIFilter & CICompositeOperation { _missing("linearBurnBlendMode") }
  public static func linearDodgeBlendMode() -> any CIFilter & CICompositeOperation { _missing("linearDodgeBlendMode") }
  public static func linearLightBlendMode() -> any CIFilter & CICompositeOperation { _missing("linearLightBlendMode") }
  public static func luminosityBlendMode() -> any CIFilter & CICompositeOperation { _missing("luminosityBlendMode") }
  public static func pinLightBlendMode() -> any CIFilter & CICompositeOperation { _missing("pinLightBlendMode") }
  public static func saturationBlendMode() -> any CIFilter & CICompositeOperation { _missing("saturationBlendMode") }
  public static func subtractBlendMode() -> any CIFilter & CICompositeOperation { _missing("subtractBlendMode") }
  public static func vividLightBlendMode() -> any CIFilter & CICompositeOperation { _missing("vividLightBlendMode") }
  public static func convolution3X3() -> any CIFilter & CIConvolution { _missing("convolution3X3") }
  public static func convolution5X5() -> any CIFilter & CIConvolution { _missing("convolution5X5") }
  public static func convolution7X7() -> any CIFilter & CIConvolution { _missing("convolution7X7") }
  public static func convolution9Horizontal() -> any CIFilter & CIConvolution { _missing("convolution9Horizontal") }
  public static func convolution9Vertical() -> any CIFilter & CIConvolution { _missing("convolution9Vertical") }
  public static func convolutionRGB3X3() -> any CIFilter & CIConvolution { _missing("convolutionRGB3X3") }
  public static func convolutionRGB5X5() -> any CIFilter & CIConvolution { _missing("convolutionRGB5X5") }
  public static func convolutionRGB7X7() -> any CIFilter & CIConvolution { _missing("convolutionRGB7X7") }
  public static func convolutionRGB9Horizontal() -> any CIFilter & CIConvolution { _missing("convolutionRGB9Horizontal") }
  public static func convolutionRGB9Vertical() -> any CIFilter & CIConvolution { _missing("convolutionRGB9Vertical") }
  public static func bumpDistortion() -> any CIFilter & CIBumpDistortion { _missing("bumpDistortion") }
  public static func bumpDistortionLinear() -> any CIFilter & CIBumpDistortionLinear { _missing("bumpDistortionLinear") }
  public static func circleSplashDistortion() -> any CIFilter & CICircleSplashDistortion { _missing("circleSplashDistortion") }
  public static func circularWrap() -> any CIFilter & CICircularWrap { _missing("circularWrap") }
  public static func displacementDistortion() -> any CIFilter & CIDisplacementDistortion { _missing("displacementDistortion") }
  public static func droste() -> any CIFilter & CIDroste { _missing("droste") }
  public static func glassDistortion() -> any CIFilter & CIGlassDistortion { _missing("glassDistortion") }
  public static func glassLozenge() -> any CIFilter & CIGlassLozenge { _missing("glassLozenge") }
  public static func holeDistortion() -> any CIFilter & CIHoleDistortion { _missing("holeDistortion") }
  public static func lightTunnel() -> any CIFilter & CILightTunnel { _missing("lightTunnel") }
  public static func ninePartStretched() -> any CIFilter & CINinePartStretched { _missing("ninePartStretched") }
  public static func ninePartTiled() -> any CIFilter & CINinePartTiled { _missing("ninePartTiled") }
  public static func pinchDistortion() -> any CIFilter & CIPinchDistortion { _missing("pinchDistortion") }
  public static func stretchCrop() -> any CIFilter & CIStretchCrop { _missing("stretchCrop") }
  public static func torusLensDistortion() -> any CIFilter & CITorusLensDistortion { _missing("torusLensDistortion") }
  public static func twirlDistortion() -> any CIFilter & CITwirlDistortion { _missing("twirlDistortion") }
  public static func vortexDistortion() -> any CIFilter & CIVortexDistortion { _missing("vortexDistortion") }
  public static func attributedTextImageGenerator() -> any CIFilter & CIAttributedTextImageGenerator { _missing("attributedTextImageGenerator") }
  public static func aztecCodeGenerator() -> any CIFilter & CIAztecCodeGenerator { _missing("aztecCodeGenerator") }
  public static func barcodeGenerator() -> any CIFilter & CIBarcodeGenerator { _missing("barcodeGenerator") }
  public static func blurredRectangleGenerator() -> any CIFilter & CIBlurredRectangleGenerator { _missing("blurredRectangleGenerator") }
  public static func code128BarcodeGenerator() -> any CIFilter & CICode128BarcodeGenerator { _missing("code128BarcodeGenerator") }
  public static func lenticularHaloGenerator() -> any CIFilter & CILenticularHaloGenerator { _missing("lenticularHaloGenerator") }
  public static func meshGenerator() -> any CIFilter & CIMeshGenerator { _missing("meshGenerator") }
  public static func pdf417BarcodeGenerator() -> any CIFilter & CIPDF417BarcodeGenerator { _missing("pdf417BarcodeGenerator") }
  public static func randomGenerator() -> any CIFilter & CIRandomGenerator { _missing("randomGenerator") }
  public static func roundedRectangleGenerator() -> any CIFilter & CIRoundedRectangleGenerator { _missing("roundedRectangleGenerator") }
  public static func roundedRectangleStrokeGenerator() -> any CIFilter & CIRoundedRectangleStrokeGenerator { _missing("roundedRectangleStrokeGenerator") }
  public static func starShineGenerator() -> any CIFilter & CIStarShineGenerator { _missing("starShineGenerator") }
  public static func stripesGenerator() -> any CIFilter & CIStripesGenerator { _missing("stripesGenerator") }
  public static func sunbeamsGenerator() -> any CIFilter & CISunbeamsGenerator { _missing("sunbeamsGenerator") }
  public static func textImageGenerator() -> any CIFilter & CITextImageGenerator { _missing("textImageGenerator") }
  public static func bicubicScaleTransform() -> any CIFilter & CIBicubicScaleTransform { _missing("bicubicScaleTransform") }
  public static func edgePreserveUpsample() -> any CIFilter & CIEdgePreserveUpsample { _missing("edgePreserveUpsample") }
  public static func keystoneCorrectionCombined() -> any CIFilter & CIKeystoneCorrectionCombined { _missing("keystoneCorrectionCombined") }
  public static func keystoneCorrectionHorizontal() -> any CIFilter & CIKeystoneCorrectionHorizontal { _missing("keystoneCorrectionHorizontal") }
  public static func keystoneCorrectionVertical() -> any CIFilter & CIKeystoneCorrectionVertical { _missing("keystoneCorrectionVertical") }
  public static func perspectiveCorrection() -> any CIFilter & CIPerspectiveCorrection { _missing("perspectiveCorrection") }
  public static func perspectiveRotate() -> any CIFilter & CIPerspectiveRotate { _missing("perspectiveRotate") }
  public static func perspectiveTransform() -> any CIFilter & CIPerspectiveTransform { _missing("perspectiveTransform") }
  public static func perspectiveTransformWithExtent() -> any CIFilter & CIPerspectiveTransformWithExtent { _missing("perspectiveTransformWithExtent") }
  public static func straighten() -> any CIFilter & CIStraighten { _missing("straighten") }
  public static func gaussianGradient() -> any CIFilter & CIGaussianGradient { _missing("gaussianGradient") }
  public static func hueSaturationValueGradient() -> any CIFilter & CIHueSaturationValueGradient { _missing("hueSaturationValueGradient") }
  public static func smoothLinearGradient() -> any CIFilter & CISmoothLinearGradient { _missing("smoothLinearGradient") }
  public static func circularScreen() -> any CIFilter & CICircularScreen { _missing("circularScreen") }
  public static func cmykHalftone() -> any CIFilter & CICMYKHalftone { _missing("cmykHalftone") }
  public static func dotScreen() -> any CIFilter & CIDotScreen { _missing("dotScreen") }
  public static func hatchedScreen() -> any CIFilter & CIHatchedScreen { _missing("hatchedScreen") }
  public static func lineScreen() -> any CIFilter & CILineScreen { _missing("lineScreen") }
  public static func areaAverage() -> any CIFilter & CIAreaAverage { _missing("areaAverage") }
  public static func areaHistogram() -> any CIFilter & CIAreaHistogram { _missing("areaHistogram") }
  public static func areaLogarithmicHistogram() -> any CIFilter & CIAreaLogarithmicHistogram { _missing("areaLogarithmicHistogram") }
  public static func areaMaximum() -> any CIFilter & CIAreaMaximum { _missing("areaMaximum") }
  public static func areaMaximumAlpha() -> any CIFilter & CIAreaMaximumAlpha { _missing("areaMaximumAlpha") }
  public static func areaMinimum() -> any CIFilter & CIAreaMinimum { _missing("areaMinimum") }
  public static func areaMinimumAlpha() -> any CIFilter & CIAreaMinimumAlpha { _missing("areaMinimumAlpha") }
  public static func areaMinMax() -> any CIFilter & CIAreaMinMax { _missing("areaMinMax") }
  public static func areaMinMaxRed() -> any CIFilter & CIAreaMinMaxRed { _missing("areaMinMaxRed") }
  public static func columnAverage() -> any CIFilter & CIColumnAverage { _missing("columnAverage") }
  public static func histogramDisplay() -> any CIFilter & CIHistogramDisplay { _missing("histogramDisplay") }
  public static func kMeans() -> any CIFilter & CIKMeans { _missing("kMeans") }
  public static func rowAverage() -> any CIFilter & CIRowAverage { _missing("rowAverage") }
  public static func blendWithBlueMask() -> any CIFilter & CIBlendWithMask { _missing("blendWithBlueMask") }
  public static func blendWithRedMask() -> any CIFilter & CIBlendWithMask { _missing("blendWithRedMask") }
  public static func bloom() -> any CIFilter & CIBloom { _missing("bloom") }
  public static func cannyEdgeDetector() -> any CIFilter & CICannyEdgeDetector { _missing("cannyEdgeDetector") }
  public static func comicEffect() -> any CIFilter & CIComicEffect { _missing("comicEffect") }
  public static func coreMLModel() -> any CIFilter & CICoreMLModel { _missing("coreMLModel") }
  public static func depthOfField() -> any CIFilter & CIDepthOfField { _missing("depthOfField") }
  public static func edgeWork() -> any CIFilter & CIEdgeWork { _missing("edgeWork") }
  public static func gaborGradients() -> any CIFilter & CIGaborGradients { _missing("gaborGradients") }
  public static func gloom() -> any CIFilter & CIGloom { _missing("gloom") }
  public static func heightFieldFromMask() -> any CIFilter & CIHeightFieldFromMask { _missing("heightFieldFromMask") }
  public static func hexagonalPixellate() -> any CIFilter & CIHexagonalPixellate { _missing("hexagonalPixellate") }
  public static func highlightShadowAdjust() -> any CIFilter & CIHighlightShadowAdjust { _missing("highlightShadowAdjust") }
  public static func lineOverlay() -> any CIFilter & CILineOverlay { _missing("lineOverlay") }
  public static func mix() -> any CIFilter & CIMix { _missing("mix") }
  public static func personSegmentation() -> any CIFilter & CIPersonSegmentation { _missing("personSegmentation") }
  public static func pointillize() -> any CIFilter & CIPointillize { _missing("pointillize") }
  public static func saliencyMap() -> any CIFilter & CISaliencyMap { _missing("saliencyMap") }
  public static func shadedMaterial() -> any CIFilter & CIShadedMaterial { _missing("shadedMaterial") }
  public static func sobelGradients() -> any CIFilter & CISobelGradients { _missing("sobelGradients") }
  public static func spotColor() -> any CIFilter & CISpotColor { _missing("spotColor") }
  public static func spotLight() -> any CIFilter & CISpotLight { _missing("spotLight") }
  public static func affineTile() -> any CIFilter & CIAffineTile { _missing("affineTile") }
  public static func eightfoldReflectedTile() -> any CIFilter & CIEightfoldReflectedTile { _missing("eightfoldReflectedTile") }
  public static func fourfoldReflectedTile() -> any CIFilter & CIFourfoldReflectedTile { _missing("fourfoldReflectedTile") }
  public static func fourfoldRotatedTile() -> any CIFilter & CIFourfoldRotatedTile { _missing("fourfoldRotatedTile") }
  public static func fourfoldTranslatedTile() -> any CIFilter & CIFourfoldTranslatedTile { _missing("fourfoldTranslatedTile") }
  public static func glideReflectedTile() -> any CIFilter & CIGlideReflectedTile { _missing("glideReflectedTile") }
  public static func kaleidoscope() -> any CIFilter & CIKaleidoscope { _missing("kaleidoscope") }
  public static func opTile() -> any CIFilter & CIOpTile { _missing("opTile") }
  public static func parallelogramTile() -> any CIFilter & CIParallelogramTile { _missing("parallelogramTile") }
  public static func perspectiveTile() -> any CIFilter & CIPerspectiveTile { _missing("perspectiveTile") }
  public static func sixfoldReflectedTile() -> any CIFilter & CISixfoldReflectedTile { _missing("sixfoldReflectedTile") }
  public static func sixfoldRotatedTile() -> any CIFilter & CISixfoldRotatedTile { _missing("sixfoldRotatedTile") }
  public static func triangleKaleidoscope() -> any CIFilter & CITriangleKaleidoscope { _missing("triangleKaleidoscope") }
  public static func triangleTile() -> any CIFilter & CITriangleTile { _missing("triangleTile") }
  public static func twelvefoldReflectedTile() -> any CIFilter & CITwelvefoldReflectedTile { _missing("twelvefoldReflectedTile") }
  public static func accordionFoldTransition() -> any CIFilter & CIAccordionFoldTransition { _missing("accordionFoldTransition") }
  public static func barsSwipeTransition() -> any CIFilter & CIBarsSwipeTransition { _missing("barsSwipeTransition") }
  public static func copyMachineTransition() -> any CIFilter & CICopyMachineTransition { _missing("copyMachineTransition") }
  public static func disintegrateWithMaskTransition() -> any CIFilter & CIDisintegrateWithMaskTransition { _missing("disintegrateWithMaskTransition") }
  public static func flashTransition() -> any CIFilter & CIFlashTransition { _missing("flashTransition") }
  public static func modTransition() -> any CIFilter & CIModTransition { _missing("modTransition") }
  public static func pageCurlTransition() -> any CIFilter & CIPageCurlTransition { _missing("pageCurlTransition") }
  public static func pageCurlWithShadowTransition() -> any CIFilter & CIPageCurlWithShadowTransition { _missing("pageCurlWithShadowTransition") }
  public static func rippleTransition() -> any CIFilter & CIRippleTransition { _missing("rippleTransition") }
  public static func swipeTransition() -> any CIFilter & CISwipeTransition { _missing("swipeTransition") }
  public static func registerName(_ a: String, constructor: any CIFilterConstructor, classAttributes: [String : Any]) { _idle() }
  public func apply(_ a: CIKernel, arguments: [Any]? = nil, options: [String : Any]? = nil) -> CIImage? { _idle(); return nil }
  public static func localizedName(forFilterName: String) -> String? { _idle(); return nil }
  public static func localizedName(forCategory: String) -> String { _idle(); return "" }
  public static func localizedDescription(forFilterName: String) -> String? { _idle(); return nil }
  public static func localizedReferenceDocumentation(forFilterName: String) -> URL? { _idle(); return nil }
  public static func serializedXMP(from: [CIFilter], inputImageExtent: CGRect) -> Data? { _idle(); return nil }
  public static func filterArray(fromSerializedXMP: Data, inputImageExtent: CGRect, error: UnsafeMutablePointer<NSError?>? = nil) -> [CIFilter] { _idle(); return [] }
  public static func supportedRawCameraModels() -> [String]! { _idle(); return nil }
  public static func areaAlphaWeightedHistogram() -> any CIFilter & CIAreaHistogram { _missing("areaAlphaWeightedHistogram") }
  public static func areaBoundsRed() -> any CIFilter & CIAreaBoundsRed { _missing("areaBoundsRed") }
  public static func maximumScaleTransform() -> any CIFilter & CIMaximumScaleTransform { _missing("maximumScaleTransform") }
  public static func toneMapHeadroom() -> any CIFilter & CIToneMapHeadroom { _missing("toneMapHeadroom") }
  public static func areaAverageMaximumRed() -> any CIFilter & CIAreaAverageMaximumRed { _missing("areaAverageMaximumRed") }
  public static func blurredRoundedRectangleGenerator() -> any CIFilter & CIBlurredRoundedRectangleGenerator { _missing("blurredRoundedRectangleGenerator") }
  public static func distanceGradientFromRedMask() -> any CIFilter & CIDistanceGradientFromRedMask { _missing("distanceGradientFromRedMask") }
  public static func roundedQRCodeGenerator() -> any CIFilter & CIRoundedQRCodeGenerator { _missing("roundedQRCodeGenerator") }
  public static func signedDistanceGradientFromRedMask() -> any CIFilter & CISignedDistanceGradientFromRedMask { _missing("signedDistanceGradientFromRedMask") }
  public static func systemToneMap() -> any CIFilter & CISystemToneMap { _missing("systemToneMap") }
}
extension CIFilterProtocol {
  public var outputImage: CIImage? { nil }
  public static func customAttributes() -> [String : Any]? { nil }
}
public protocol CIBokehBlur {
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var ringAmount: Float { get }
  var ringSize: Float { get }
  var softness: Float { get }
}
extension CIBokehBlur {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var ringAmount: Float { 0 }
  public var ringSize: Float { 0 }
  public var softness: Float { 0 }
}
extension CIBoxBlur {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIDiscBlur {
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIDiscBlur {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
extension CIGaussianBlur {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIMaskedVariableBlur {
  var inputImage: CIImage? { get }
  var mask: CIImage? { get }
  var radius: Float { get }
}
extension CIMaskedVariableBlur {
  public var inputImage: CIImage? { nil }
  public var mask: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIMedian {
  var inputImage: CIImage? { get }
}
extension CIMedian {
  public var inputImage: CIImage? { nil }
}
public protocol CIMorphologyGradient {
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIMorphologyGradient {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
extension CIMorphologyMaximum {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
extension CIMorphologyMinimum {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIMorphologyRectangleMaximum {
  var height: Float { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIMorphologyRectangleMaximum {
  public var height: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIMorphologyRectangleMinimum {
  var height: Float { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIMorphologyRectangleMinimum {
  public var height: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIMotionBlur {
  var angle: Float { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIMotionBlur {
  public var angle: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CINoiseReduction {
  var inputImage: CIImage? { get }
  var noiseLevel: Float { get }
  var sharpness: Float { get }
}
extension CINoiseReduction {
  public var inputImage: CIImage? { nil }
  public var noiseLevel: Float { 0 }
  public var sharpness: Float { 0 }
}
public protocol CIZoomBlur {
  var amount: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
}
extension CIZoomBlur {
  public var amount: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
}
public protocol CIColorAbsoluteDifference {
  var inputImage: CIImage? { get }
  var inputImage2: CIImage? { get }
}
extension CIColorAbsoluteDifference {
  public var inputImage: CIImage? { nil }
  public var inputImage2: CIImage? { nil }
}
extension CIColorClamp {
  public var inputImage: CIImage? { nil }
}
extension CIColorControls {
  public var brightness: Float { 0 }
  public var contrast: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var saturation: Float { 0 }
}
extension CIColorMatrix {
  public var inputImage: CIImage? { nil }
}
public protocol CIColorPolynomial {
  var alphaCoefficients: CIVector { get }
  var blueCoefficients: CIVector { get }
  var greenCoefficients: CIVector { get }
  var inputImage: CIImage? { get }
  var redCoefficients: CIVector { get }
}
extension CIColorPolynomial {
  public var inputImage: CIImage? { nil }
}
extension CIColorThreshold {
  public var inputImage: CIImage? { nil }
  public var threshold: Float { 0 }
}
public protocol CIColorThresholdOtsu {
  var inputImage: CIImage? { get }
}
extension CIColorThresholdOtsu {
  public var inputImage: CIImage? { nil }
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
extension CIExposureAdjust {
  public var ev: Float { 0 }
  public var inputImage: CIImage? { nil }
}
extension CIGammaAdjust {
  public var inputImage: CIImage? { nil }
  public var power: Float { 0 }
}
extension CIHueAdjust {
  public var angle: Float { 0 }
  public var inputImage: CIImage? { nil }
}
extension CILinearToSRGBToneCurve {
  public var inputImage: CIImage? { nil }
}
extension CISRGBToneCurveToLinear {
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
public protocol CITemperatureAndTint {
  var inputImage: CIImage? { get }
  var neutral: CIVector { get }
  var targetNeutral: CIVector { get }
}
extension CITemperatureAndTint {
  public var inputImage: CIImage? { nil }
}
public protocol CIToneCurve {
  var inputImage: CIImage? { get }
  var point0: CGPoint { get }
  var point1: CGPoint { get }
  var point2: CGPoint { get }
  var point3: CGPoint { get }
  var point4: CGPoint { get }
  var extrapolate: Bool { get }
}
extension CIToneCurve {
  public var inputImage: CIImage? { nil }
  public var point0: CGPoint { .zero }
  public var point1: CGPoint { .zero }
  public var point2: CGPoint { .zero }
  public var point3: CGPoint { .zero }
  public var point4: CGPoint { .zero }
  public var extrapolate: Bool { false }
}
extension CIVibrance {
  public var amount: Float { 0 }
  public var inputImage: CIImage? { nil }
}
public protocol CIWhitePointAdjust {
  var color: CIColor { get }
  var inputImage: CIImage? { get }
}
extension CIWhitePointAdjust {
  public var inputImage: CIImage? { nil }
}
public protocol CIColorCrossPolynomial {
  var blueCoefficients: CIVector { get }
  var greenCoefficients: CIVector { get }
  var inputImage: CIImage? { get }
  var redCoefficients: CIVector { get }
}
extension CIColorCrossPolynomial {
  public var inputImage: CIImage? { nil }
}
public protocol CIColorCube {
  var cubeData: Data { get }
  var cubeDimension: Float { get }
  var inputImage: CIImage? { get }
  var extrapolate: Bool { get }
}
extension CIColorCube {
  public var cubeData: Data { Data() }
  public var cubeDimension: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var extrapolate: Bool { false }
}
public protocol CIColorCubeWithColorSpace {
  var colorSpace: CGColorSpace? { get }
  var cubeData: Data { get }
  var cubeDimension: Float { get }
  var inputImage: CIImage? { get }
  var extrapolate: Bool { get }
}
extension CIColorCubeWithColorSpace {
  public var colorSpace: CGColorSpace? { nil }
  public var cubeData: Data { Data() }
  public var cubeDimension: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var extrapolate: Bool { false }
}
public protocol CIColorCubesMixedWithMask {
  var colorSpace: CGColorSpace? { get }
  var cube0Data: Data { get }
  var cube1Data: Data { get }
  var cubeDimension: Float { get }
  var inputImage: CIImage? { get }
  var maskImage: CIImage? { get }
  var extrapolate: Bool { get }
}
extension CIColorCubesMixedWithMask {
  public var colorSpace: CGColorSpace? { nil }
  public var cube0Data: Data { Data() }
  public var cube1Data: Data { Data() }
  public var cubeDimension: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var maskImage: CIImage? { nil }
  public var extrapolate: Bool { false }
}
public protocol CIColorCurves {
  var colorSpace: CGColorSpace? { get }
  var curvesData: Data { get }
  var curvesDomain: CIVector { get }
  var inputImage: CIImage? { get }
}
extension CIColorCurves {
  public var colorSpace: CGColorSpace? { nil }
  public var curvesData: Data { Data() }
  public var inputImage: CIImage? { nil }
}
extension CIColorInvert {
  public var inputImage: CIImage? { nil }
}
public protocol CIColorMap {
  var gradientImage: CIImage? { get }
  var inputImage: CIImage? { get }
}
extension CIColorMap {
  public var gradientImage: CIImage? { nil }
  public var inputImage: CIImage? { nil }
}
extension CIColorMonochrome {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
}
public protocol CIConvertLab {
  var inputImage: CIImage? { get }
  var normalize: Bool { get }
}
extension CIConvertLab {
  public var inputImage: CIImage? { nil }
  public var normalize: Bool { false }
}
public protocol CIDither {
  var inputImage: CIImage? { get }
  var intensity: Float { get }
}
extension CIDither {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
}
extension CIColorPosterize {
  public var inputImage: CIImage? { nil }
  public var levels: Float { 0 }
}
public protocol CIDocumentEnhancer {
  var amount: Float { get }
  var inputImage: CIImage? { get }
}
extension CIDocumentEnhancer {
  public var amount: Float { 0 }
  public var inputImage: CIImage? { nil }
}
extension CIFalseColor {
  public var inputImage: CIImage? { nil }
}
public protocol CILabDeltaE {
  var image2: CIImage? { get }
  var inputImage: CIImage? { get }
}
extension CILabDeltaE {
  public var image2: CIImage? { nil }
  public var inputImage: CIImage? { nil }
}
extension CIMaskToAlpha {
  public var inputImage: CIImage? { nil }
}
extension CIMaximumComponent {
  public var inputImage: CIImage? { nil }
}
extension CIMinimumComponent {
  public var inputImage: CIImage? { nil }
}
public protocol CIPaletteCentroid {
  var inputImage: CIImage? { get }
  var paletteImage: CIImage? { get }
  var perceptual: Bool { get }
}
extension CIPaletteCentroid {
  public var inputImage: CIImage? { nil }
  public var paletteImage: CIImage? { nil }
  public var perceptual: Bool { false }
}
public protocol CIPalettize {
  var inputImage: CIImage? { get }
  var paletteImage: CIImage? { get }
  var perceptual: Bool { get }
}
extension CIPalettize {
  public var inputImage: CIImage? { nil }
  public var paletteImage: CIImage? { nil }
  public var perceptual: Bool { false }
}
extension CIPhotoEffect {
  public var inputImage: CIImage? { nil }
  public var extrapolate: Bool { false }
}
extension CISepiaTone {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
}
public protocol CIThermal {
  var inputImage: CIImage? { get }
}
extension CIThermal {
  public var inputImage: CIImage? { nil }
}
extension CIVignette {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CIVignetteEffect {
  var center: CGPoint { get }
  var falloff: Float { get }
  var inputImage: CIImage? { get }
  var intensity: Float { get }
  var radius: Float { get }
}
extension CIVignetteEffect {
  public var center: CGPoint { .zero }
  public var falloff: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CIXRay {
  var inputImage: CIImage? { get }
}
extension CIXRay {
  public var inputImage: CIImage? { nil }
}
extension CICompositeOperation {
  public var backgroundImage: CIImage? { nil }
  public var inputImage: CIImage? { nil }
}
public protocol CIConvolution {
  var bias: Float { get }
  var inputImage: CIImage? { get }
  var weights: CIVector { get }
}
extension CIConvolution {
  public var bias: Float { 0 }
  public var inputImage: CIImage? { nil }
}
public protocol CIBumpDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var scale: Float { get }
}
extension CIBumpDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var scale: Float { 0 }
}
public protocol CIBumpDistortionLinear {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var scale: Float { get }
}
extension CIBumpDistortionLinear {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var scale: Float { 0 }
}
public protocol CICircleSplashDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CICircleSplashDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CICircularWrap {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CICircularWrap {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIDisplacementDistortion {
  var displacementImage: CIImage? { get }
  var inputImage: CIImage? { get }
  var scale: Float { get }
}
extension CIDisplacementDistortion {
  public var displacementImage: CIImage? { nil }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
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
public protocol CIGlassDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var scale: Float { get }
  var textureImage: CIImage? { get }
}
extension CIGlassDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
  public var textureImage: CIImage? { nil }
}
public protocol CIGlassLozenge {
  var inputImage: CIImage? { get }
  var point0: CGPoint { get }
  var point1: CGPoint { get }
  var radius: Float { get }
  var refraction: Float { get }
}
extension CIGlassLozenge {
  public var inputImage: CIImage? { nil }
  public var point0: CGPoint { .zero }
  public var point1: CGPoint { .zero }
  public var radius: Float { 0 }
  public var refraction: Float { 0 }
}
public protocol CIHoleDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIHoleDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CILightTunnel {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var rotation: Float { get }
}
extension CILightTunnel {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var rotation: Float { 0 }
}
public protocol CINinePartStretched {
  var breakpoint0: CGPoint { get }
  var breakpoint1: CGPoint { get }
  var growAmount: CGPoint { get }
  var inputImage: CIImage? { get }
}
extension CINinePartStretched {
  public var breakpoint0: CGPoint { .zero }
  public var breakpoint1: CGPoint { .zero }
  public var growAmount: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
}
public protocol CINinePartTiled {
  var breakpoint0: CGPoint { get }
  var breakpoint1: CGPoint { get }
  var flipYTiles: Bool { get }
  var growAmount: CGPoint { get }
  var inputImage: CIImage? { get }
}
extension CINinePartTiled {
  public var breakpoint0: CGPoint { .zero }
  public var breakpoint1: CGPoint { .zero }
  public var flipYTiles: Bool { false }
  public var growAmount: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
}
public protocol CIPinchDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var scale: Float { get }
}
extension CIPinchDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var scale: Float { 0 }
}
public protocol CIStretchCrop {
  var centerStretchAmount: Float { get }
  var cropAmount: Float { get }
  var inputImage: CIImage? { get }
  var size: CGPoint { get }
}
extension CIStretchCrop {
  public var centerStretchAmount: Float { 0 }
  public var cropAmount: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var size: CGPoint { .zero }
}
public protocol CITorusLensDistortion {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var refraction: Float { get }
  var width: Float { get }
}
extension CITorusLensDistortion {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var refraction: Float { 0 }
  public var width: Float { 0 }
}
public protocol CITwirlDistortion {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CITwirlDistortion {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIVortexDistortion {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIVortexDistortion {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CICode128BarcodeGenerator {
  var barcodeHeight: Float { get }
  var message: Data { get }
  var quietSpace: Float { get }
}
extension CICode128BarcodeGenerator {
  public var barcodeHeight: Float { 0 }
  public var message: Data { Data() }
  public var quietSpace: Float { 0 }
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
public protocol CIBlurredRectangleGenerator {
  var color: CIColor { get }
  var extent: CGRect { get }
  var sigma: Float { get }
}
extension CIBlurredRectangleGenerator {
  public var extent: CGRect { .zero }
  public var sigma: Float { 0 }
}
public protocol CIRoundedRectangleStrokeGenerator {
  var color: CIColor { get }
  var extent: CGRect { get }
  var radius: Float { get }
  var width: Float { get }
  var smoothness: Float { get }
}
extension CIRoundedRectangleStrokeGenerator {
  public var extent: CGRect { .zero }
  public var radius: Float { 0 }
  public var width: Float { 0 }
  public var smoothness: Float { 0 }
}
extension CICheckerboardGenerator {
  public var center: CGPoint { .zero }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CILenticularHaloGenerator {
  var center: CGPoint { get }
  var color: CIColor { get }
  var haloOverlap: Float { get }
  var haloRadius: Float { get }
  var haloWidth: Float { get }
  var striationContrast: Float { get }
  var striationStrength: Float { get }
  var time: Float { get }
}
extension CILenticularHaloGenerator {
  public var center: CGPoint { .zero }
  public var haloOverlap: Float { 0 }
  public var haloRadius: Float { 0 }
  public var haloWidth: Float { 0 }
  public var striationContrast: Float { 0 }
  public var striationStrength: Float { 0 }
  public var time: Float { 0 }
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
extension CIQRCodeGenerator {
  public var correctionLevel: String { "" }
  public var message: Data { Data() }
}
public protocol CIRandomGenerator {
}
public protocol CIRoundedRectangleGenerator {
  var color: CIColor { get }
  var extent: CGRect { get }
  var radius: Float { get }
  var smoothness: Float { get }
}
extension CIRoundedRectangleGenerator {
  public var extent: CGRect { .zero }
  public var radius: Float { 0 }
  public var smoothness: Float { 0 }
}
public protocol CIStarShineGenerator {
  var center: CGPoint { get }
  var color: CIColor { get }
  var crossAngle: Float { get }
  var crossOpacity: Float { get }
  var crossScale: Float { get }
  var crossWidth: Float { get }
  var epsilon: Float { get }
  var radius: Float { get }
}
extension CIStarShineGenerator {
  public var center: CGPoint { .zero }
  public var crossAngle: Float { 0 }
  public var crossOpacity: Float { 0 }
  public var crossScale: Float { 0 }
  public var crossWidth: Float { 0 }
  public var epsilon: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CIStripesGenerator {
  var center: CGPoint { get }
  var color0: CIColor { get }
  var color1: CIColor { get }
  var sharpness: Float { get }
  var width: Float { get }
}
extension CIStripesGenerator {
  public var center: CGPoint { .zero }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CISunbeamsGenerator {
  var center: CGPoint { get }
  var color: CIColor { get }
  var maxStriationRadius: Float { get }
  var striationContrast: Float { get }
  var striationStrength: Float { get }
  var sunRadius: Float { get }
  var time: Float { get }
}
extension CISunbeamsGenerator {
  public var center: CGPoint { .zero }
  public var maxStriationRadius: Float { 0 }
  public var striationContrast: Float { 0 }
  public var striationStrength: Float { 0 }
  public var sunRadius: Float { 0 }
  public var time: Float { 0 }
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
public protocol CIBicubicScaleTransform {
  var aspectRatio: Float { get }
  var inputImage: CIImage? { get }
  var parameterB: Float { get }
  var parameterC: Float { get }
  var scale: Float { get }
}
extension CIBicubicScaleTransform {
  public var aspectRatio: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var parameterB: Float { 0 }
  public var parameterC: Float { 0 }
  public var scale: Float { 0 }
}
public protocol CIEdgePreserveUpsample {
  var inputImage: CIImage? { get }
  var lumaSigma: Float { get }
  var smallImage: CIImage? { get }
  var spatialSigma: Float { get }
}
extension CIEdgePreserveUpsample {
  public var inputImage: CIImage? { nil }
  public var lumaSigma: Float { 0 }
  public var smallImage: CIImage? { nil }
  public var spatialSigma: Float { 0 }
}
public protocol CIFourCoordinateGeometryFilter {
  var bottomLeft: CGPoint { get }
  var bottomRight: CGPoint { get }
  var inputImage: CIImage? { get }
  var topLeft: CGPoint { get }
  var topRight: CGPoint { get }
}
extension CIFourCoordinateGeometryFilter {
  public var bottomLeft: CGPoint { .zero }
  public var bottomRight: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var topLeft: CGPoint { .zero }
  public var topRight: CGPoint { .zero }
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
extension CILanczosScaleTransform {
  public var aspectRatio: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
}
public protocol CIPerspectiveCorrection {
  var crop: Bool { get }
}
extension CIPerspectiveCorrection {
  public var crop: Bool { false }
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
public protocol CIPerspectiveTransform {
}
public protocol CIPerspectiveTransformWithExtent {
  var extent: CGRect { get }
}
extension CIPerspectiveTransformWithExtent {
  public var extent: CGRect { .zero }
}
public protocol CIStraighten {
  var angle: Float { get }
  var inputImage: CIImage? { get }
}
extension CIStraighten {
  public var angle: Float { 0 }
  public var inputImage: CIImage? { nil }
}
public protocol CIGaussianGradient {
  var center: CGPoint { get }
  var color0: CIColor { get }
  var color1: CIColor { get }
  var radius: Float { get }
}
extension CIGaussianGradient {
  public var center: CGPoint { .zero }
  public var radius: Float { 0 }
}
public protocol CIHueSaturationValueGradient {
  var colorSpace: CGColorSpace? { get }
  var dither: Float { get }
  var radius: Float { get }
  var softness: Float { get }
  var value: Float { get }
}
extension CIHueSaturationValueGradient {
  public var colorSpace: CGColorSpace? { nil }
  public var dither: Float { 0 }
  public var radius: Float { 0 }
  public var softness: Float { 0 }
  public var value: Float { 0 }
}
extension CILinearGradient {
  public var point0: CGPoint { .zero }
  public var point1: CGPoint { .zero }
}
extension CIRadialGradient {
  public var center: CGPoint { .zero }
  public var radius0: Float { 0 }
  public var radius1: Float { 0 }
}
public protocol CISmoothLinearGradient {
  var color0: CIColor { get }
  var color1: CIColor { get }
  var point0: CGPoint { get }
  var point1: CGPoint { get }
}
extension CISmoothLinearGradient {
  public var point0: CGPoint { .zero }
  public var point1: CGPoint { .zero }
}
public protocol CICircularScreen {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var sharpness: Float { get }
  var width: Float { get }
}
extension CICircularScreen {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CICMYKHalftone {
  var angle: Float { get }
  var center: CGPoint { get }
  var grayComponentReplacement: Float { get }
  var inputImage: CIImage? { get }
  var sharpness: Float { get }
  var underColorRemoval: Float { get }
  var width: Float { get }
}
extension CICMYKHalftone {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var grayComponentReplacement: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var sharpness: Float { 0 }
  public var underColorRemoval: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIDotScreen {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var sharpness: Float { get }
  var width: Float { get }
}
extension CIDotScreen {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIHatchedScreen {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var sharpness: Float { get }
  var width: Float { get }
}
extension CIHatchedScreen {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CILineScreen {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var sharpness: Float { get }
  var width: Float { get }
}
extension CILineScreen {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var sharpness: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIAreaAverage {
}
public protocol CIAreaHistogram {
  var count: Int { get }
  var scale: Float { get }
}
extension CIAreaHistogram {
  public var count: Int { 0 }
  public var scale: Float { 0 }
}
public protocol CIAreaLogarithmicHistogram {
  var count: Int { get }
  var maximumStop: Float { get }
  var minimumStop: Float { get }
  var scale: Float { get }
}
extension CIAreaLogarithmicHistogram {
  public var count: Int { 0 }
  public var maximumStop: Float { 0 }
  public var minimumStop: Float { 0 }
  public var scale: Float { 0 }
}
public protocol CIAreaMaximum {
}
public protocol CIAreaMaximumAlpha {
}
public protocol CIAreaMinMax {
}
public protocol CIAreaMinMaxRed {
}
public protocol CIAreaMinimum {
}
public protocol CIAreaMinimumAlpha {
}
public protocol CIAreaReductionFilter {
  var extent: CGRect { get }
  var inputImage: CIImage? { get }
}
extension CIAreaReductionFilter {
  public var extent: CGRect { .zero }
  public var inputImage: CIImage? { nil }
}
public protocol CIColumnAverage {
}
public protocol CIHistogramDisplay {
  var height: Float { get }
  var highLimit: Float { get }
  var inputImage: CIImage? { get }
  var lowLimit: Float { get }
}
extension CIHistogramDisplay {
  public var height: Float { 0 }
  public var highLimit: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var lowLimit: Float { 0 }
}
public protocol CIKMeans {
  var count: Int { get }
  var inputMeans: CIImage? { get }
  var passes: Float { get }
  var perceptual: Bool { get }
}
extension CIKMeans {
  public var count: Int { 0 }
  public var inputMeans: CIImage? { nil }
  public var passes: Float { 0 }
  public var perceptual: Bool { false }
}
public protocol CIRowAverage {
}
extension CISharpenLuminance {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var sharpness: Float { 0 }
}
extension CIUnsharpMask {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
  public var radius: Float { 0 }
}
extension CIBlendWithMask {
  public var backgroundImage: CIImage? { nil }
  public var inputImage: CIImage? { nil }
  public var maskImage: CIImage? { nil }
}
public protocol CIBloom {
  var inputImage: CIImage? { get }
  var intensity: Float { get }
  var radius: Float { get }
}
extension CIBloom {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CICannyEdgeDetector {
  var gaussianSigma: Float { get }
  var hysteresisPasses: Int { get }
  var inputImage: CIImage? { get }
  var perceptual: Bool { get }
  var thresholdHigh: Float { get }
  var thresholdLow: Float { get }
}
extension CICannyEdgeDetector {
  public var gaussianSigma: Float { 0 }
  public var hysteresisPasses: Int { 0 }
  public var inputImage: CIImage? { nil }
  public var perceptual: Bool { false }
  public var thresholdHigh: Float { 0 }
  public var thresholdLow: Float { 0 }
}
public protocol CIComicEffect {
  var inputImage: CIImage? { get }
}
extension CIComicEffect {
  public var inputImage: CIImage? { nil }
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
extension CICrystallize {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIDepthOfField {
  var inputImage: CIImage? { get }
  var point0: CGPoint { get }
  var point1: CGPoint { get }
  var radius: Float { get }
  var saturation: Float { get }
  var unsharpMaskIntensity: Float { get }
  var unsharpMaskRadius: Float { get }
}
extension CIDepthOfField {
  public var inputImage: CIImage? { nil }
  public var point0: CGPoint { .zero }
  public var point1: CGPoint { .zero }
  public var radius: Float { 0 }
  public var saturation: Float { 0 }
  public var unsharpMaskIntensity: Float { 0 }
  public var unsharpMaskRadius: Float { 0 }
}
public protocol CIEdgeWork {
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIEdgeWork {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
extension CIEdges {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
}
public protocol CIGaborGradients {
  var inputImage: CIImage? { get }
}
extension CIGaborGradients {
  public var inputImage: CIImage? { nil }
}
public protocol CIGloom {
  var inputImage: CIImage? { get }
  var intensity: Float { get }
  var radius: Float { get }
}
extension CIGloom {
  public var inputImage: CIImage? { nil }
  public var intensity: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CIHeightFieldFromMask {
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIHeightFieldFromMask {
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CIHexagonalPixellate {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var scale: Float { get }
}
extension CIHexagonalPixellate {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
}
public protocol CIHighlightShadowAdjust {
  var highlightAmount: Float { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
  var shadowAmount: Float { get }
}
extension CIHighlightShadowAdjust {
  public var highlightAmount: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
  public var shadowAmount: Float { 0 }
}
public protocol CILineOverlay {
  var nrNoiseLevel: Float { get }
  var nrSharpness: Float { get }
  var contrast: Float { get }
  var edgeIntensity: Float { get }
  var inputImage: CIImage? { get }
  var threshold: Float { get }
}
extension CILineOverlay {
  public var nrNoiseLevel: Float { 0 }
  public var nrSharpness: Float { 0 }
  public var contrast: Float { 0 }
  public var edgeIntensity: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var threshold: Float { 0 }
}
public protocol CIMix {
  var amount: Float { get }
  var backgroundImage: CIImage? { get }
  var inputImage: CIImage? { get }
}
extension CIMix {
  public var amount: Float { 0 }
  public var backgroundImage: CIImage? { nil }
  public var inputImage: CIImage? { nil }
}
public protocol CIPersonSegmentation {
  var inputImage: CIImage? { get }
  var qualityLevel: Int { get }
}
extension CIPersonSegmentation {
  public var inputImage: CIImage? { nil }
  public var qualityLevel: Int { 0 }
}
extension CIPixellate {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
}
public protocol CIPointillize {
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var radius: Float { get }
}
extension CIPointillize {
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var radius: Float { 0 }
}
public protocol CISaliencyMap {
  var inputImage: CIImage? { get }
}
extension CISaliencyMap {
  public var inputImage: CIImage? { nil }
}
public protocol CIShadedMaterial {
  var inputImage: CIImage? { get }
  var scale: Float { get }
  var shadingImage: CIImage? { get }
}
extension CIShadedMaterial {
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
  public var shadingImage: CIImage? { nil }
}
public protocol CISobelGradients {
  var inputImage: CIImage? { get }
}
extension CISobelGradients {
  public var inputImage: CIImage? { nil }
}
public protocol CISpotColor {
  var centerColor1: CIColor { get }
  var centerColor2: CIColor { get }
  var centerColor3: CIColor { get }
  var closeness1: Float { get }
  var closeness2: Float { get }
  var closeness3: Float { get }
  var contrast1: Float { get }
  var contrast2: Float { get }
  var contrast3: Float { get }
  var inputImage: CIImage? { get }
  var replacementColor1: CIColor { get }
  var replacementColor2: CIColor { get }
  var replacementColor3: CIColor { get }
}
extension CISpotColor {
  public var closeness1: Float { 0 }
  public var closeness2: Float { 0 }
  public var closeness3: Float { 0 }
  public var contrast1: Float { 0 }
  public var contrast2: Float { 0 }
  public var contrast3: Float { 0 }
  public var inputImage: CIImage? { nil }
}
public protocol CISpotLight {
  var brightness: Float { get }
  var color: CIColor { get }
  var concentration: Float { get }
  var inputImage: CIImage? { get }
  var lightPointsAt: CIVector { get }
  var lightPosition: CIVector { get }
}
extension CISpotLight {
  public var brightness: Float { 0 }
  public var concentration: Float { 0 }
  public var inputImage: CIImage? { nil }
}
extension CIAffineClamp {
  public var inputImage: CIImage? { nil }
  public var transform: CGAffineTransform { .identity }
}
public protocol CIAffineTile {
  var inputImage: CIImage? { get }
  var transform: CGAffineTransform { get }
}
extension CIAffineTile {
  public var inputImage: CIImage? { nil }
  public var transform: CGAffineTransform { .identity }
}
public protocol CIEightfoldReflectedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIEightfoldReflectedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIFourfoldReflectedTile {
  var acuteAngle: Float { get }
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIFourfoldReflectedTile {
  public var acuteAngle: Float { 0 }
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIFourfoldRotatedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIFourfoldRotatedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIFourfoldTranslatedTile {
  var acuteAngle: Float { get }
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIFourfoldTranslatedTile {
  public var acuteAngle: Float { 0 }
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIGlideReflectedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIGlideReflectedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIKaleidoscope {
  var angle: Float { get }
  var center: CGPoint { get }
  var count: Int { get }
  var inputImage: CIImage? { get }
}
extension CIKaleidoscope {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var count: Int { 0 }
  public var inputImage: CIImage? { nil }
}
public protocol CIOpTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var scale: Float { get }
  var width: Float { get }
}
extension CIOpTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var scale: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIParallelogramTile {
  var acuteAngle: Float { get }
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CIParallelogramTile {
  public var acuteAngle: Float { 0 }
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CIPerspectiveTile {
  var bottomLeft: CGPoint { get }
  var bottomRight: CGPoint { get }
  var inputImage: CIImage? { get }
  var topLeft: CGPoint { get }
  var topRight: CGPoint { get }
}
extension CIPerspectiveTile {
  public var bottomLeft: CGPoint { .zero }
  public var bottomRight: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var topLeft: CGPoint { .zero }
  public var topRight: CGPoint { .zero }
}
public protocol CISixfoldReflectedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CISixfoldReflectedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CISixfoldRotatedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CISixfoldRotatedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CITriangleKaleidoscope {
  var decay: Float { get }
  var inputImage: CIImage? { get }
  var point: CGPoint { get }
  var rotation: Float { get }
  var size: Float { get }
}
extension CITriangleKaleidoscope {
  public var decay: Float { 0 }
  public var inputImage: CIImage? { nil }
  public var point: CGPoint { .zero }
  public var rotation: Float { 0 }
  public var size: Float { 0 }
}
public protocol CITriangleTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CITriangleTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CITwelvefoldReflectedTile {
  var angle: Float { get }
  var center: CGPoint { get }
  var inputImage: CIImage? { get }
  var width: Float { get }
}
extension CITwelvefoldReflectedTile {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var inputImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CITransitionFilter {
  var inputImage: CIImage? { get }
  var targetImage: CIImage? { get }
  var time: Float { get }
}
extension CITransitionFilter {
  public var inputImage: CIImage? { nil }
  public var targetImage: CIImage? { nil }
  public var time: Float { 0 }
}
public protocol CIBarsSwipeTransition {
  var angle: Float { get }
  var barOffset: Float { get }
  var width: Float { get }
}
extension CIBarsSwipeTransition {
  public var angle: Float { 0 }
  public var barOffset: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIAccordionFoldTransition {
  var bottomHeight: Float { get }
  var foldShadowAmount: Float { get }
  var numberOfFolds: Float { get }
}
extension CIAccordionFoldTransition {
  public var bottomHeight: Float { 0 }
  public var foldShadowAmount: Float { 0 }
  public var numberOfFolds: Float { 0 }
}
public protocol CICopyMachineTransition {
  var angle: Float { get }
  var color: CIColor { get }
  var extent: CGRect { get }
  var opacity: Float { get }
  var width: Float { get }
}
extension CICopyMachineTransition {
  public var angle: Float { 0 }
  public var extent: CGRect { .zero }
  public var opacity: Float { 0 }
  public var width: Float { 0 }
}
public protocol CIDisintegrateWithMaskTransition {
  var maskImage: CIImage? { get }
  var shadowDensity: Float { get }
  var shadowOffset: CGPoint { get }
  var shadowRadius: Float { get }
}
extension CIDisintegrateWithMaskTransition {
  public var maskImage: CIImage? { nil }
  public var shadowDensity: Float { 0 }
  public var shadowOffset: CGPoint { .zero }
  public var shadowRadius: Float { 0 }
}
public protocol CIFlashTransition {
  var center: CGPoint { get }
  var color: CIColor { get }
  var extent: CGRect { get }
  var fadeThreshold: Float { get }
  var maxStriationRadius: Float { get }
  var striationContrast: Float { get }
  var striationStrength: Float { get }
}
extension CIFlashTransition {
  public var center: CGPoint { .zero }
  public var extent: CGRect { .zero }
  public var fadeThreshold: Float { 0 }
  public var maxStriationRadius: Float { 0 }
  public var striationContrast: Float { 0 }
  public var striationStrength: Float { 0 }
}
public protocol CIModTransition {
  var angle: Float { get }
  var center: CGPoint { get }
  var compression: Float { get }
  var radius: Float { get }
}
extension CIModTransition {
  public var angle: Float { 0 }
  public var center: CGPoint { .zero }
  public var compression: Float { 0 }
  public var radius: Float { 0 }
}
public protocol CIPageCurlTransition {
  var angle: Float { get }
  var backsideImage: CIImage? { get }
  var extent: CGRect { get }
  var radius: Float { get }
  var shadingImage: CIImage? { get }
}
extension CIPageCurlTransition {
  public var angle: Float { 0 }
  public var backsideImage: CIImage? { nil }
  public var extent: CGRect { .zero }
  public var radius: Float { 0 }
  public var shadingImage: CIImage? { nil }
}
public protocol CIPageCurlWithShadowTransition {
  var angle: Float { get }
  var backsideImage: CIImage? { get }
  var extent: CGRect { get }
  var radius: Float { get }
  var shadowAmount: Float { get }
  var shadowExtent: CGRect { get }
  var shadowSize: Float { get }
}
extension CIPageCurlWithShadowTransition {
  public var angle: Float { 0 }
  public var backsideImage: CIImage? { nil }
  public var extent: CGRect { .zero }
  public var radius: Float { 0 }
  public var shadowAmount: Float { 0 }
  public var shadowExtent: CGRect { .zero }
  public var shadowSize: Float { 0 }
}
public protocol CIRippleTransition {
  var center: CGPoint { get }
  var extent: CGRect { get }
  var scale: Float { get }
  var shadingImage: CIImage? { get }
  var width: Float { get }
}
extension CIRippleTransition {
  public var center: CGPoint { .zero }
  public var extent: CGRect { .zero }
  public var scale: Float { 0 }
  public var shadingImage: CIImage? { nil }
  public var width: Float { 0 }
}
public protocol CISwipeTransition {
  var angle: Float { get }
  var color: CIColor { get }
  var extent: CGRect { get }
  var opacity: Float { get }
  var width: Float { get }
}
extension CISwipeTransition {
  public var angle: Float { 0 }
  public var extent: CGRect { .zero }
  public var opacity: Float { 0 }
  public var width: Float { 0 }
}
public struct CIDynamicRangeOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let standard = CIDynamicRangeOption(rawValue: "standard")
  public static let constrainedHigh = CIDynamicRangeOption(rawValue: "constrainedHigh")
  public static let high = CIDynamicRangeOption(rawValue: "high")
}
public struct CIRAWFilterOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let baselineExposure = CIRAWFilterOption(rawValue: "baselineExposure")
  public static let disableGamutMap = CIRAWFilterOption(rawValue: "disableGamutMap")
  public static let moireAmount = CIRAWFilterOption(rawValue: "moireAmount")
  public static let decoderVersion = CIRAWFilterOption(rawValue: "decoderVersion")
  public static let supportedDecoderVersions = CIRAWFilterOption(rawValue: "supportedDecoderVersions")
  public static let boostAmount = CIRAWFilterOption(rawValue: "boostAmount")
  public static let neutralChromaticityX = CIRAWFilterOption(rawValue: "neutralChromaticityX")
  public static let neutralChromaticityY = CIRAWFilterOption(rawValue: "neutralChromaticityY")
  public static let neutralTemperature = CIRAWFilterOption(rawValue: "neutralTemperature")
  public static let neutralTint = CIRAWFilterOption(rawValue: "neutralTint")
  public static let neutralLocation = CIRAWFilterOption(rawValue: "neutralLocation")
  public static let scaleFactor = CIRAWFilterOption(rawValue: "scaleFactor")
  public static let allowDraftMode = CIRAWFilterOption(rawValue: "allowDraftMode")
  public static let ignoreImageOrientation = CIRAWFilterOption(rawValue: "ignoreImageOrientation")
  public static let imageOrientation = CIRAWFilterOption(rawValue: "imageOrientation")
  public static let enableSharpening = CIRAWFilterOption(rawValue: "enableSharpening")
  public static let enableChromaticNoiseTracking = CIRAWFilterOption(rawValue: "enableChromaticNoiseTracking")
  public static let noiseReductionAmount = CIRAWFilterOption(rawValue: "noiseReductionAmount")
  public static let enableVendorLensCorrection = CIRAWFilterOption(rawValue: "enableVendorLensCorrection")
  public static let luminanceNoiseReductionAmount = CIRAWFilterOption(rawValue: "luminanceNoiseReductionAmount")
  public static let colorNoiseReductionAmount = CIRAWFilterOption(rawValue: "colorNoiseReductionAmount")
  public static let noiseReductionSharpnessAmount = CIRAWFilterOption(rawValue: "noiseReductionSharpnessAmount")
  public static let noiseReductionContrastAmount = CIRAWFilterOption(rawValue: "noiseReductionContrastAmount")
  public static let noiseReductionDetailAmount = CIRAWFilterOption(rawValue: "noiseReductionDetailAmount")
  public static let boostShadowAmount = CIRAWFilterOption(rawValue: "boostShadowAmount")
  public static let linearSpaceFilter = CIRAWFilterOption(rawValue: "linearSpaceFilter")
  public static let outputNativeSize = CIRAWFilterOption(rawValue: "outputNativeSize")
  public static let activeKeys = CIRAWFilterOption(rawValue: "activeKeys")
  public static let ciInputEnableEDRModeKey = CIRAWFilterOption(rawValue: "ciInputEnableEDRModeKey")
  public static let ciInputLocalToneMapAmountKey = CIRAWFilterOption(rawValue: "ciInputLocalToneMapAmountKey")
  public static let propertiesKey = CIRAWFilterOption(rawValue: "propertiesKey")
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
  public static let none = CIRAWDecoderVersion(rawValue: "none")
  public static let version6 = CIRAWDecoderVersion(rawValue: "version6")
  public static let version6DNG = CIRAWDecoderVersion(rawValue: "version6DNG")
  public static let version7 = CIRAWDecoderVersion(rawValue: "version7")
  public static let version7DNG = CIRAWDecoderVersion(rawValue: "version7DNG")
  public static let version8 = CIRAWDecoderVersion(rawValue: "version8")
  public static let version8DNG = CIRAWDecoderVersion(rawValue: "version8DNG")
  public static let version9 = CIRAWDecoderVersion(rawValue: "version9")
  public static let version9DNG = CIRAWDecoderVersion(rawValue: "version9DNG")
}
extension CIColor {
}
extension CIVector {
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
extension CIFormat {
}
extension CIImageProcessorKernel {
  public static func roiTileArray(forInput: Int32, arguments: [String : Any]? = nil, outputRect: CGRect) -> [CIVector] { _idle(); return [] }
  public static func apply(tiledExtent: [CIVector], inputs: [CIImage]? = nil, arguments: [String : Any]? = nil) throws -> CIImage { throw _unavailable() }
  public static func apply(withExtents: [CIVector], inputs: [CIImage]? = nil, arguments: [String : Any]? = nil) throws -> [CIImage] { throw _unavailable() }
  public static func process(with: [any CIImageProcessorInput]? = nil, arguments: [String : Any]? = nil, outputs: [any CIImageProcessorOutput]) throws { throw _unavailable() }
}
extension CIImageProcessorInput {
  public var metalTexture: (any MTLTexture)? { nil }
  public var pixelBuffer: CVPixelBuffer? { nil }
  public var region: CGRect { .zero }
  public var bytesPerRow: Int { 0 }
  public var digest: UInt64 { 0 }
  public var roiTileCount: Int { 0 }
  public var roiTileIndex: Int { 0 }
}
extension CIImageProcessorOutput {
  public var metalTexture: (any MTLTexture)? { nil }
  public var pixelBuffer: CVPixelBuffer? { nil }
  public var region: CGRect { .zero }
  public var metalCommandBuffer: (any MTLCommandBuffer)? { nil }
  public var bytesPerRow: Int { 0 }
  public var digest: UInt64 { 0 }
  public func temporaryPixelBuffer(identifier: String, format: OSType, width: Int, height: Int, attributes: [AnyHashable : Any]?) -> CVPixelBuffer? { nil }
}
open class CIRenderDestination: NSObject, @unchecked Sendable {
  open var alphaMode: CIRenderDestinationAlphaMode = .none
  open var blendKernel: CIBlendKernel? = nil
  open var blendsInDestinationColorSpace: Bool = false
  open var colorSpace: CGColorSpace? = nil
  open var width: Int = 0
  open var height: Int = 0
  open var isClamped: Bool = false
  open var isDithered: Bool = false
  open var isFlipped: Bool = false
  open var captureTraceURL: URL? = nil
  public convenience init(pixelBuffer: CVPixelBuffer) { self.init() }
  public convenience init(mtlTexture: any MTLTexture, commandBuffer: (any MTLCommandBuffer)? = nil) { self.init() }
  public convenience init(width: Int, height: Int, pixelFormat: MTLPixelFormat, commandBuffer: (any MTLCommandBuffer)? = nil, mtlTextureProvider: (() -> any MTLTexture)? = nil) { self.init(); self.width = width; self.height = height }
  public convenience init(glTexture: UInt32, target: UInt32, width: Int, height: Int) { self.init(); self.width = width; self.height = height }
  public convenience init(bitmapData: UnsafeMutableRawPointer, width: Int, height: Int, bytesPerRow: Int, format: CIFormat) { self.init(); self.width = width; self.height = height }
  public convenience init(GLTexture: UInt32, target: UInt32, width: Int, height: Int) { self.init(); self.width = width; self.height = height }
  public convenience init(MTLTexture: any MTLTexture, commandBuffer: (any MTLCommandBuffer)? = nil) { self.init() }
}
public enum CIRenderDestinationAlphaMode: UInt, Sendable {
  case none
  case premultiplied
  case unpremultiplied
}
open class CIRenderInfo: NSObject, @unchecked Sendable {
  open var kernelExecutionTime: TimeInterval = 0
  open var passCount: Int = 0
  open var pixelsProcessed: Int = 0
  open var kernelCompileTime: TimeInterval = 0
}
open class CIRenderTask: NSObject, @unchecked Sendable {
  open var plannedPassCount: Int = 0
  open var plannedPeakMemory: Int = 0
  open var plannedPixelsOverdrawn: Int = 0
  open var plannedPixelsProcessed: Int = 0
  open func waitUntilCompleted() throws -> CIRenderInfo { throw _unavailable() }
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
extension CIDetector {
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
extension CIFilterConstructor {
  public func filter(withName: String) -> CIFilter? { nil }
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
public protocol CIAreaAverageMaximumRed {
}
public protocol CIBlurredRoundedRectangleGenerator {
  var color: CIColor { get }
  var extent: CGRect { get }
  var radius: Float { get }
  var sigma: Float { get }
  var smoothness: Float { get }
}
extension CIBlurredRoundedRectangleGenerator {
  public var extent: CGRect { .zero }
  public var radius: Float { 0 }
  public var sigma: Float { 0 }
  public var smoothness: Float { 0 }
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
public let kCIAttributeDescription: String = "kCIAttributeDescription"
public let kCIAttributeFilterAvailable_Mac: String = "kCIAttributeFilterAvailable_Mac"
public let kCIAttributeFilterAvailable_iOS: String = "kCIAttributeFilterAvailable_iOS"
public let kCIAttributeReferenceDocumentation: String = "kCIAttributeReferenceDocumentation"
public let kCIAttributeFilterCategories: String = "kCIAttributeFilterCategories"
public let kCIAttributeClass: String = "kCIAttributeClass"
public let kCIAttributeType: String = "kCIAttributeType"
public let kCIAttributeMin: String = "kCIAttributeMin"
public let kCIAttributeMax: String = "kCIAttributeMax"
public let kCIAttributeSliderMin: String = "kCIAttributeSliderMin"
public let kCIAttributeSliderMax: String = "kCIAttributeSliderMax"
public let kCIAttributeDefault: String = "kCIAttributeDefault"
public let kCIAttributeIdentity: String = "kCIAttributeIdentity"
public let kCIAttributeName: String = "kCIAttributeName"
public let kCIAttributeDisplayName: String = "kCIAttributeDisplayName"
public let kCIAttributeTypeTime: String = "kCIAttributeTypeTime"
public let kCIAttributeTypeScalar: String = "kCIAttributeTypeScalar"
public let kCIAttributeTypeDistance: String = "kCIAttributeTypeDistance"
public let kCIAttributeTypeAngle: String = "kCIAttributeTypeAngle"
public let kCIAttributeTypeBoolean: String = "kCIAttributeTypeBoolean"
public let kCIAttributeTypeInteger: String = "kCIAttributeTypeInteger"
public let kCIAttributeTypeCount: String = "kCIAttributeTypeCount"
public let kCIAttributeTypePosition: String = "kCIAttributeTypePosition"
public let kCIAttributeTypeOffset: String = "kCIAttributeTypeOffset"
public let kCIAttributeTypePosition3: String = "kCIAttributeTypePosition3"
public let kCIAttributeTypeRectangle: String = "kCIAttributeTypeRectangle"
public let kCIAttributeTypeOpaqueColor: String = "kCIAttributeTypeOpaqueColor"
public let kCIAttributeTypeGradient: String = "kCIAttributeTypeGradient"
public let kCIAttributeTypeColor: String = "kCIAttributeTypeColor"
public let kCIAttributeTypeImage: String = "kCIAttributeTypeImage"
public let kCIAttributeTypeTransform: String = "kCIAttributeTypeTransform"
public let kCICategoryDistortionEffect: String = "kCICategoryDistortionEffect"
public let kCICategoryGeometryAdjustment: String = "kCICategoryGeometryAdjustment"
public let kCICategoryHalftoneEffect: String = "kCICategoryHalftoneEffect"
public let kCICategoryTransition: String = "kCICategoryTransition"
public let kCICategoryTileEffect: String = "kCICategoryTileEffect"
public let kCICategoryReduction: String = "kCICategoryReduction"
public let kCICategoryGradient: String = "kCICategoryGradient"
public let kCICategoryStylize: String = "kCICategoryStylize"
public let kCICategorySharpen: String = "kCICategorySharpen"
public let kCICategoryVideo: String = "kCICategoryVideo"
public let kCICategoryStillImage: String = "kCICategoryStillImage"
public let kCICategoryInterlaced: String = "kCICategoryInterlaced"
public let kCICategoryNonSquarePixels: String = "kCICategoryNonSquarePixels"
public let kCICategoryHighDynamicRange: String = "kCICategoryHighDynamicRange"
public let kCICategoryFilterGenerator: String = "kCICategoryFilterGenerator"
public let kCIApplyOptionExtent: String = "kCIApplyOptionExtent"
public let kCIApplyOptionDefinition: String = "kCIApplyOptionDefinition"
public let kCIApplyOptionUserInfo: String = "kCIApplyOptionUserInfo"
public let kCIApplyOptionColorSpace: String = "kCIApplyOptionColorSpace"
public let kCIUIParameterSet: String = "kCIUIParameterSet"
public let kCIUISetBasic: String = "kCIUISetBasic"
public let kCIUISetIntermediate: String = "kCIUISetIntermediate"
public let kCIUISetAdvanced: String = "kCIUISetAdvanced"
public let kCIUISetDevelopment: String = "kCIUISetDevelopment"
public let kCIInputAmountKey: String = "kCIInputAmountKey"
public let kCIInputBacksideImageKey: String = "kCIInputBacksideImageKey"
public let kCIInputBiasVectorKey: String = "kCIInputBiasVectorKey"
public let kCIInputColor0Key: String = "kCIInputColor0Key"
public let kCIInputColor1Key: String = "kCIInputColor1Key"
public let kCIInputColorSpaceKey: String = "kCIInputColorSpaceKey"
public let kCIInputCountKey: String = "kCIInputCountKey"
public let kCIInputDepthImageKey: String = "kCIInputDepthImageKey"
public let kCIInputDisparityImageKey: String = "kCIInputDisparityImageKey"
public let kCIInputExtrapolateKey: String = "kCIInputExtrapolateKey"
public let kCIInputGradientImageKey: String = "kCIInputGradientImageKey"
public let kCIInputMatteImageKey: String = "kCIInputMatteImageKey"
public let kCIInputPaletteImageKey: String = "kCIInputPaletteImageKey"
public let kCIInputPerceptualKey: String = "kCIInputPerceptualKey"
public let kCIInputPoint0Key: String = "kCIInputPoint0Key"
public let kCIInputPoint1Key: String = "kCIInputPoint1Key"
public let kCIInputRadius0Key: String = "kCIInputRadius0Key"
public let kCIInputRadius1Key: String = "kCIInputRadius1Key"
public let kCIInputRefractionKey: String = "kCIInputRefractionKey"
public let kCIInputShadingImageKey: String = "kCIInputShadingImageKey"
public let kCIInputThresholdKey: String = "kCIInputThresholdKey"
public let kCIInputVersionKey: String = "kCIInputVersionKey"
public let kCIInputWeightsKey: String = "kCIInputWeightsKey"
public let kCIInputBiasKey: String = "kCIInputBiasKey"
public let kCISamplerAffineMatrix: String = "kCISamplerAffineMatrix"
public let kCISamplerWrapMode: String = "kCISamplerWrapMode"
public let kCISamplerFilterMode: String = "kCISamplerFilterMode"
public let kCISamplerColorSpace: String = "kCISamplerColorSpace"
public let kCISamplerWrapBlack: String = "kCISamplerWrapBlack"
public let kCISamplerWrapClamp: String = "kCISamplerWrapClamp"
public let kCISamplerFilterNearest: String = "kCISamplerFilterNearest"
public let kCISamplerFilterLinear: String = "kCISamplerFilterLinear"
public let kCIFilterGeneratorExportedKeyName: String = "kCIFilterGeneratorExportedKeyName"
public let kCIFilterGeneratorExportedKey: String = "kCIFilterGeneratorExportedKey"
public let kCIFilterGeneratorExportedKeyTargetObject: String = "kCIFilterGeneratorExportedKeyTargetObject"
public let COREIMAGE_SUPPORTS_IOSURFACE: Int32 = 0
public let COREIMAGE_SUPPORTS_OPENGLES: Int32 = 0
public let UNIFIED_CORE_IMAGE: Int32 = 0
