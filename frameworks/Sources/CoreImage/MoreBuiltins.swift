import Foundation

// Made by a script from the recipes and Apple's names, as Builtins.swift was.

public protocol CITransitionFilter: CIFilterProtocol { var inputImage: CIImage? { get set }; var targetImage: CIImage? { get set }; var time: Float { get set } }
public protocol CIFourCoordinateGeometryFilter: CIFilterProtocol { var bottomLeft: CGPoint { get set }; var bottomRight: CGPoint { get set }; var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set } }
public protocol CIAreaReductionFilter: CIFilterProtocol { var extent: CGRect { get set }; var inputImage: CIImage? { get set } }
public protocol CIAccordionFoldTransition: CITransitionFilter { var bottomHeight: Float { get set }; var foldShadowAmount: Float { get set }; var numberOfFolds: Float { get set } }
public protocol CIAffineTile: CIFilterProtocol { var inputImage: CIImage? { get set }; var transform: CGAffineTransform { get set } }
public protocol CIAreaHistogram: CIAreaReductionFilter { var count: Int { get set }; var scale: Float { get set } }
public protocol CIAreaAverage: CIAreaReductionFilter {}
public protocol CIAreaAverageMaximumRed: CIAreaReductionFilter {}
public protocol CIAreaLogarithmicHistogram: CIAreaReductionFilter { var count: Int { get set }; var maximumStop: Float { get set }; var minimumStop: Float { get set }; var scale: Float { get set } }
public protocol CIAreaMaximum: CIAreaReductionFilter {}
public protocol CIAreaMaximumAlpha: CIAreaReductionFilter {}
public protocol CIAreaMinMax: CIAreaReductionFilter {}
public protocol CIAreaMinMaxRed: CIAreaReductionFilter {}
public protocol CIAreaMinimum: CIAreaReductionFilter {}
public protocol CIAreaMinimumAlpha: CIAreaReductionFilter {}
public protocol CIBarsSwipeTransition: CITransitionFilter { var angle: Float { get set }; var barOffset: Float { get set }; var width: Float { get set } }
public protocol CIBicubicScaleTransform: CIFilterProtocol { var aspectRatio: Float { get set }; var inputImage: CIImage? { get set }; var parameterB: Float { get set }; var parameterC: Float { get set }; var scale: Float { get set } }
public protocol CIBloom: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set }; var radius: Float { get set } }
public protocol CIBlurredRectangleGenerator: CIFilterProtocol { var color: CIColor { get set }; var extent: CGRect { get set }; var sigma: Float { get set } }
public protocol CIBlurredRoundedRectangleGenerator: CIFilterProtocol { var color: CIColor { get set }; var extent: CGRect { get set }; var radius: Float { get set }; var sigma: Float { get set }; var smoothness: Float { get set } }
public protocol CIBokehBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set }; var ringAmount: Float { get set }; var ringSize: Float { get set }; var softness: Float { get set } }
public protocol CIBumpDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var scale: Float { get set } }
public protocol CIBumpDistortionLinear: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var scale: Float { get set } }
public protocol CICannyEdgeDetector: CIFilterProtocol { var gaussianSigma: Float { get set }; var hysteresisPasses: Int { get set }; var inputImage: CIImage? { get set }; var perceptual: Bool { get set }; var thresholdHigh: Float { get set }; var thresholdLow: Float { get set } }
public protocol CICircleSplashDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CICircularScreen: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var width: Float { get set } }
public protocol CICircularWrap: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CICMYKHalftone: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var grayComponentReplacement: Float { get set }; var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var underColorRemoval: Float { get set }; var width: Float { get set } }
public protocol CICode128BarcodeGenerator: CIFilterProtocol { var barcodeHeight: Float { get set }; var message: Data { get set }; var quietSpace: Float { get set } }
public protocol CIColorAbsoluteDifference: CIFilterProtocol { var inputImage: CIImage? { get set }; var inputImage2: CIImage? { get set } }
public protocol CIColorCrossPolynomial: CIFilterProtocol { var blueCoefficients: CIVector { get set }; var greenCoefficients: CIVector { get set }; var inputImage: CIImage? { get set }; var redCoefficients: CIVector { get set } }
public protocol CIColorCube: CIFilterProtocol { var cubeData: Data { get set }; var cubeDimension: Float { get set }; var inputImage: CIImage? { get set }; var extrapolate: Bool { get set } }
public protocol CIColorCubeWithColorSpace: CIFilterProtocol { var colorSpace: CGColorSpace? { get set }; var cubeData: Data { get set }; var cubeDimension: Float { get set }; var inputImage: CIImage? { get set }; var extrapolate: Bool { get set } }
public protocol CIColorCubesMixedWithMask: CIFilterProtocol { var colorSpace: CGColorSpace? { get set }; var cube0Data: Data { get set }; var cube1Data: Data { get set }; var cubeDimension: Float { get set }; var inputImage: CIImage? { get set }; var maskImage: CIImage? { get set }; var extrapolate: Bool { get set } }
public protocol CIColorCurves: CIFilterProtocol { var colorSpace: CGColorSpace? { get set }; var curvesData: Data { get set }; var curvesDomain: CIVector { get set }; var inputImage: CIImage? { get set } }
public protocol CIColorMap: CIFilterProtocol { var gradientImage: CIImage? { get set }; var inputImage: CIImage? { get set } }
public protocol CIColorPolynomial: CIFilterProtocol { var alphaCoefficients: CIVector { get set }; var blueCoefficients: CIVector { get set }; var greenCoefficients: CIVector { get set }; var inputImage: CIImage? { get set }; var redCoefficients: CIVector { get set } }
public protocol CIColorThresholdOtsu: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIColumnAverage: CIAreaReductionFilter {}
public protocol CIComicEffect: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIConvertLab: CIFilterProtocol { var inputImage: CIImage? { get set }; var normalize: Bool { get set } }
public protocol CIConvolution: CIFilterProtocol { var bias: Float { get set }; var inputImage: CIImage? { get set }; var weights: CIVector { get set } }
public protocol CICopyMachineTransition: CITransitionFilter { var angle: Float { get set }; var color: CIColor { get set }; var extent: CGRect { get set }; var opacity: Float { get set }; var width: Float { get set } }
public protocol CIDepthOfField: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var radius: Float { get set }; var saturation: Float { get set }; var unsharpMaskIntensity: Float { get set }; var unsharpMaskRadius: Float { get set } }
public protocol CIDiscBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIDisintegrateWithMaskTransition: CITransitionFilter { var maskImage: CIImage? { get set }; var shadowDensity: Float { get set }; var shadowOffset: CGPoint { get set }; var shadowRadius: Float { get set } }
public protocol CIDisplacementDistortion: CIFilterProtocol { var displacementImage: CIImage? { get set }; var inputImage: CIImage? { get set }; var scale: Float { get set } }
public protocol CIDither: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set } }
public protocol CIDocumentEnhancer: CIFilterProtocol { var amount: Float { get set }; var inputImage: CIImage? { get set } }
public protocol CIDotScreen: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var width: Float { get set } }
public protocol CIEdgePreserveUpsample: CIFilterProtocol { var inputImage: CIImage? { get set }; var lumaSigma: Float { get set }; var smallImage: CIImage? { get set }; var spatialSigma: Float { get set } }
public protocol CIEdgeWork: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIEightfoldReflectedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIFlashTransition: CITransitionFilter { var center: CGPoint { get set }; var color: CIColor { get set }; var extent: CGRect { get set }; var fadeThreshold: Float { get set }; var maxStriationRadius: Float { get set }; var striationContrast: Float { get set }; var striationStrength: Float { get set } }
public protocol CIFourfoldReflectedTile: CIFilterProtocol { var acuteAngle: Float { get set }; var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIFourfoldRotatedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIFourfoldTranslatedTile: CIFilterProtocol { var acuteAngle: Float { get set }; var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIGaborGradients: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIGaussianGradient: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var radius: Float { get set } }
public protocol CIGlassDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var scale: Float { get set }; var textureImage: CIImage? { get set } }
public protocol CIGlassLozenge: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var radius: Float { get set }; var refraction: Float { get set } }
public protocol CIGlideReflectedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIGloom: CIFilterProtocol { var inputImage: CIImage? { get set }; var intensity: Float { get set }; var radius: Float { get set } }
public protocol CIHatchedScreen: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var width: Float { get set } }
public protocol CIHeightFieldFromMask: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIHexagonalPixellate: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var scale: Float { get set } }
public protocol CIHighlightShadowAdjust: CIFilterProtocol { var highlightAmount: Float { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var shadowAmount: Float { get set } }
public protocol CIHistogramDisplay: CIFilterProtocol { var height: Float { get set }; var highLimit: Float { get set }; var inputImage: CIImage? { get set }; var lowLimit: Float { get set } }
public protocol CIHoleDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIHueSaturationValueGradient: CIFilterProtocol { var colorSpace: CGColorSpace? { get set }; var dither: Float { get set }; var radius: Float { get set }; var softness: Float { get set }; var value: Float { get set } }
public protocol CIKMeans: CIAreaReductionFilter { var count: Int { get set }; var inputMeans: CIImage? { get set }; var passes: Float { get set }; var perceptual: Bool { get set } }
public protocol CIKaleidoscope: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var count: Int { get set }; var inputImage: CIImage? { get set } }
public protocol CILabDeltaE: CIFilterProtocol { var image2: CIImage? { get set }; var inputImage: CIImage? { get set } }
public protocol CILenticularHaloGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var haloOverlap: Float { get set }; var haloRadius: Float { get set }; var haloWidth: Float { get set }; var striationContrast: Float { get set }; var striationStrength: Float { get set }; var time: Float { get set } }
public protocol CILightTunnel: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var rotation: Float { get set } }
public protocol CILineOverlay: CIFilterProtocol { var nrNoiseLevel: Float { get set }; var nrSharpness: Float { get set }; var contrast: Float { get set }; var edgeIntensity: Float { get set }; var inputImage: CIImage? { get set }; var threshold: Float { get set } }
public protocol CILineScreen: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var sharpness: Float { get set }; var width: Float { get set } }
public protocol CIMaskedVariableBlur: CIFilterProtocol { var inputImage: CIImage? { get set }; var mask: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMedian: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIMix: CIFilterProtocol { var amount: Float { get set }; var backgroundImage: CIImage? { get set }; var inputImage: CIImage? { get set } }
public protocol CIModTransition: CITransitionFilter { var angle: Float { get set }; var center: CGPoint { get set }; var compression: Float { get set }; var radius: Float { get set } }
public protocol CIMorphologyGradient: CIFilterProtocol { var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIMorphologyRectangleMaximum: CIFilterProtocol { var height: Float { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIMorphologyRectangleMinimum: CIFilterProtocol { var height: Float { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIMotionBlur: CIFilterProtocol { var angle: Float { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CINinePartStretched: CIFilterProtocol { var breakpoint0: CGPoint { get set }; var breakpoint1: CGPoint { get set }; var growAmount: CGPoint { get set }; var inputImage: CIImage? { get set } }
public protocol CINinePartTiled: CIFilterProtocol { var breakpoint0: CGPoint { get set }; var breakpoint1: CGPoint { get set }; var flipYTiles: Bool { get set }; var growAmount: CGPoint { get set }; var inputImage: CIImage? { get set } }
public protocol CINoiseReduction: CIFilterProtocol { var inputImage: CIImage? { get set }; var noiseLevel: Float { get set }; var sharpness: Float { get set } }
public protocol CIOpTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var scale: Float { get set }; var width: Float { get set } }
public protocol CIPageCurlTransition: CITransitionFilter { var angle: Float { get set }; var backsideImage: CIImage? { get set }; var extent: CGRect { get set }; var radius: Float { get set }; var shadingImage: CIImage? { get set } }
public protocol CIPageCurlWithShadowTransition: CITransitionFilter { var angle: Float { get set }; var backsideImage: CIImage? { get set }; var extent: CGRect { get set }; var radius: Float { get set }; var shadowAmount: Float { get set }; var shadowExtent: CGRect { get set }; var shadowSize: Float { get set } }
public protocol CIPaletteCentroid: CIFilterProtocol { var inputImage: CIImage? { get set }; var paletteImage: CIImage? { get set }; var perceptual: Bool { get set } }
public protocol CIPalettize: CIFilterProtocol { var inputImage: CIImage? { get set }; var paletteImage: CIImage? { get set }; var perceptual: Bool { get set } }
public protocol CIParallelogramTile: CIFilterProtocol { var acuteAngle: Float { get set }; var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIPerspectiveCorrection: CIFourCoordinateGeometryFilter { var crop: Bool { get set } }
public protocol CIPerspectiveTile: CIFilterProtocol { var bottomLeft: CGPoint { get set }; var bottomRight: CGPoint { get set }; var inputImage: CIImage? { get set }; var topLeft: CGPoint { get set }; var topRight: CGPoint { get set } }
public protocol CIPerspectiveTransform: CIFourCoordinateGeometryFilter {}
public protocol CIPerspectiveTransformWithExtent: CIFourCoordinateGeometryFilter { var extent: CGRect { get set } }
public protocol CIPinchDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var scale: Float { get set } }
public protocol CIPointillize: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIRandomGenerator: CIFilterProtocol {}
public protocol CIRippleTransition: CITransitionFilter { var center: CGPoint { get set }; var extent: CGRect { get set }; var scale: Float { get set }; var shadingImage: CIImage? { get set }; var width: Float { get set } }
public protocol CIRoundedRectangleGenerator: CIFilterProtocol { var color: CIColor { get set }; var extent: CGRect { get set }; var radius: Float { get set }; var smoothness: Float { get set } }
public protocol CIRoundedRectangleStrokeGenerator: CIFilterProtocol { var color: CIColor { get set }; var extent: CGRect { get set }; var radius: Float { get set }; var width: Float { get set }; var smoothness: Float { get set } }
public protocol CIRowAverage: CIAreaReductionFilter {}
public protocol CIShadedMaterial: CIFilterProtocol { var inputImage: CIImage? { get set }; var scale: Float { get set }; var shadingImage: CIImage? { get set } }
public protocol CISixfoldReflectedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CISixfoldRotatedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CISmoothLinearGradient: CIFilterProtocol { var color0: CIColor { get set }; var color1: CIColor { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set } }
public protocol CISobelGradients: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CISpotColor: CIFilterProtocol { var centerColor1: CIColor { get set }; var centerColor2: CIColor { get set }; var centerColor3: CIColor { get set }; var closeness1: Float { get set }; var closeness2: Float { get set }; var closeness3: Float { get set }; var contrast1: Float { get set }; var contrast2: Float { get set }; var contrast3: Float { get set }; var inputImage: CIImage? { get set }; var replacementColor1: CIColor { get set }; var replacementColor2: CIColor { get set }; var replacementColor3: CIColor { get set } }
public protocol CISpotLight: CIFilterProtocol { var brightness: Float { get set }; var color: CIColor { get set }; var concentration: Float { get set }; var inputImage: CIImage? { get set }; var lightPointsAt: CIVector { get set }; var lightPosition: CIVector { get set } }
public protocol CIStarShineGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var crossAngle: Float { get set }; var crossOpacity: Float { get set }; var crossScale: Float { get set }; var crossWidth: Float { get set }; var epsilon: Float { get set }; var radius: Float { get set } }
public protocol CIStraighten: CIFilterProtocol { var angle: Float { get set }; var inputImage: CIImage? { get set } }
public protocol CIStretchCrop: CIFilterProtocol { var centerStretchAmount: Float { get set }; var cropAmount: Float { get set }; var inputImage: CIImage? { get set }; var size: CGPoint { get set } }
public protocol CIStripesGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color0: CIColor { get set }; var color1: CIColor { get set }; var sharpness: Float { get set }; var width: Float { get set } }
public protocol CISunbeamsGenerator: CIFilterProtocol { var center: CGPoint { get set }; var color: CIColor { get set }; var maxStriationRadius: Float { get set }; var striationContrast: Float { get set }; var striationStrength: Float { get set }; var sunRadius: Float { get set }; var time: Float { get set } }
public protocol CISwipeTransition: CITransitionFilter { var angle: Float { get set }; var color: CIColor { get set }; var extent: CGRect { get set }; var opacity: Float { get set }; var width: Float { get set } }
public protocol CITemperatureAndTint: CIFilterProtocol { var inputImage: CIImage? { get set }; var neutral: CIVector { get set }; var targetNeutral: CIVector { get set } }
public protocol CIThermal: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIToneCurve: CIFilterProtocol { var inputImage: CIImage? { get set }; var point0: CGPoint { get set }; var point1: CGPoint { get set }; var point2: CGPoint { get set }; var point3: CGPoint { get set }; var point4: CGPoint { get set }; var extrapolate: Bool { get set } }
public protocol CITorusLensDistortion: CIFilterProtocol { var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set }; var refraction: Float { get set }; var width: Float { get set } }
public protocol CITriangleKaleidoscope: CIFilterProtocol { var decay: Float { get set }; var inputImage: CIImage? { get set }; var point: CGPoint { get set }; var rotation: Float { get set }; var size: Float { get set } }
public protocol CITriangleTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CITwelvefoldReflectedTile: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var width: Float { get set } }
public protocol CITwirlDistortion: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIVignetteEffect: CIFilterProtocol { var center: CGPoint { get set }; var falloff: Float { get set }; var inputImage: CIImage? { get set }; var intensity: Float { get set }; var radius: Float { get set } }
public protocol CIVortexDistortion: CIFilterProtocol { var angle: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set }; var radius: Float { get set } }
public protocol CIWhitePointAdjust: CIFilterProtocol { var color: CIColor { get set }; var inputImage: CIImage? { get set } }
public protocol CIXRay: CIFilterProtocol { var inputImage: CIImage? { get set } }
public protocol CIZoomBlur: CIFilterProtocol { var amount: Float { get set }; var center: CGPoint { get set }; var inputImage: CIImage? { get set } }

extension CITypedFilter: CITransitionFilter, CIFourCoordinateGeometryFilter, CIAreaReductionFilter, CIAccordionFoldTransition, CIAffineTile, CIAreaHistogram, CIAreaAverage, CIAreaAverageMaximumRed, CIAreaLogarithmicHistogram, CIAreaMaximum, CIAreaMaximumAlpha, CIAreaMinMax, CIAreaMinMaxRed, CIAreaMinimum, CIAreaMinimumAlpha, CIBarsSwipeTransition, CIBicubicScaleTransform, CIBloom, CIBlurredRectangleGenerator, CIBlurredRoundedRectangleGenerator, CIBokehBlur, CIBumpDistortion, CIBumpDistortionLinear, CICannyEdgeDetector, CICircleSplashDistortion, CICircularScreen, CICircularWrap, CICMYKHalftone, CICode128BarcodeGenerator, CIColorAbsoluteDifference, CIColorCrossPolynomial, CIColorCube, CIColorCubeWithColorSpace, CIColorCubesMixedWithMask, CIColorCurves, CIColorMap, CIColorPolynomial, CIColorThresholdOtsu, CIColumnAverage, CIComicEffect, CIConvertLab, CIConvolution, CICopyMachineTransition, CIDepthOfField, CIDiscBlur, CIDisintegrateWithMaskTransition, CIDisplacementDistortion, CIDither, CIDocumentEnhancer, CIDotScreen, CIEdgePreserveUpsample, CIEdgeWork, CIEightfoldReflectedTile, CIFlashTransition, CIFourfoldReflectedTile, CIFourfoldRotatedTile, CIFourfoldTranslatedTile, CIGaborGradients, CIGaussianGradient, CIGlassDistortion, CIGlassLozenge, CIGlideReflectedTile, CIGloom, CIHatchedScreen, CIHeightFieldFromMask, CIHexagonalPixellate, CIHighlightShadowAdjust, CIHistogramDisplay, CIHoleDistortion, CIHueSaturationValueGradient, CIKMeans, CIKaleidoscope, CILabDeltaE, CILenticularHaloGenerator, CILightTunnel, CILineOverlay, CILineScreen, CIMaskedVariableBlur, CIMedian, CIMix, CIModTransition, CIMorphologyGradient, CIMorphologyRectangleMaximum, CIMorphologyRectangleMinimum, CIMotionBlur, CINinePartStretched, CINinePartTiled, CINoiseReduction, CIOpTile, CIPageCurlTransition, CIPageCurlWithShadowTransition, CIPaletteCentroid, CIPalettize, CIParallelogramTile, CIPerspectiveCorrection, CIPerspectiveTile, CIPerspectiveTransform, CIPerspectiveTransformWithExtent, CIPinchDistortion, CIPointillize, CIRandomGenerator, CIRippleTransition, CIRoundedRectangleGenerator, CIRoundedRectangleStrokeGenerator, CIRowAverage, CIShadedMaterial, CISixfoldReflectedTile, CISixfoldRotatedTile, CISmoothLinearGradient, CISobelGradients, CISpotColor, CISpotLight, CIStarShineGenerator, CIStraighten, CIStretchCrop, CIStripesGenerator, CISunbeamsGenerator, CISwipeTransition, CITemperatureAndTint, CIThermal, CIToneCurve, CITorusLensDistortion, CITriangleKaleidoscope, CITriangleTile, CITwelvefoldReflectedTile, CITwirlDistortion, CIVignetteEffect, CIVortexDistortion, CIWhitePointAdjust, CIXRay, CIZoomBlur {
  public var acuteAngle: Float { get { number("inputAcuteAngle") } set { set(newValue, "inputAcuteAngle") } }
  public var alphaCoefficients: CIVector { get { vector("inputAlphaCoefficients") } set { set(newValue, "inputAlphaCoefficients") } }
  public var backsideImage: CIImage? { get { image("inputBacksideImage") } set { set(newValue, "inputBacksideImage") } }
  public var barOffset: Float { get { number("inputBarOffset") } set { set(newValue, "inputBarOffset") } }
  public var barcodeHeight: Float { get { number("inputBarcodeHeight") } set { set(newValue, "inputBarcodeHeight") } }
  public var bias: Float { get { number("inputBias") } set { set(newValue, "inputBias") } }
  public var blueCoefficients: CIVector { get { vector("inputBlueCoefficients") } set { set(newValue, "inputBlueCoefficients") } }
  public var bottomHeight: Float { get { number("inputBottomHeight") } set { set(newValue, "inputBottomHeight") } }
  public var bottomLeft: CGPoint { get { point("inputBottomLeft") } set { set(CIVector(cgPoint: newValue), "inputBottomLeft") } }
  public var bottomRight: CGPoint { get { point("inputBottomRight") } set { set(CIVector(cgPoint: newValue), "inputBottomRight") } }
  public var breakpoint0: CGPoint { get { point("inputBreakpoint0") } set { set(CIVector(cgPoint: newValue), "inputBreakpoint0") } }
  public var breakpoint1: CGPoint { get { point("inputBreakpoint1") } set { set(CIVector(cgPoint: newValue), "inputBreakpoint1") } }
  public var centerColor1: CIColor { get { color("inputCenterColor1") } set { set(newValue, "inputCenterColor1") } }
  public var centerColor2: CIColor { get { color("inputCenterColor2") } set { set(newValue, "inputCenterColor2") } }
  public var centerColor3: CIColor { get { color("inputCenterColor3") } set { set(newValue, "inputCenterColor3") } }
  public var centerStretchAmount: Float { get { number("inputCenterStretchAmount") } set { set(newValue, "inputCenterStretchAmount") } }
  public var closeness1: Float { get { number("inputCloseness1") } set { set(newValue, "inputCloseness1") } }
  public var closeness2: Float { get { number("inputCloseness2") } set { set(newValue, "inputCloseness2") } }
  public var closeness3: Float { get { number("inputCloseness3") } set { set(newValue, "inputCloseness3") } }
  public var colorSpace: CGColorSpace? { get { value(forKey: "inputColorSpace") as! CGColorSpace? } set { set(newValue, "inputColorSpace") } }
  public var compression: Float { get { number("inputCompression") } set { set(newValue, "inputCompression") } }
  public var concentration: Float { get { number("inputConcentration") } set { set(newValue, "inputConcentration") } }
  public var contrast1: Float { get { number("inputContrast1") } set { set(newValue, "inputContrast1") } }
  public var contrast2: Float { get { number("inputContrast2") } set { set(newValue, "inputContrast2") } }
  public var contrast3: Float { get { number("inputContrast3") } set { set(newValue, "inputContrast3") } }
  public var count: Int { get { Int(number("inputCount")) } set { set(newValue, "inputCount") } }
  public var crop: Bool { get { number("inputCrop") != 0 } set { set(newValue, "inputCrop") } }
  public var cropAmount: Float { get { number("inputCropAmount") } set { set(newValue, "inputCropAmount") } }
  public var crossAngle: Float { get { number("inputCrossAngle") } set { set(newValue, "inputCrossAngle") } }
  public var crossOpacity: Float { get { number("inputCrossOpacity") } set { set(newValue, "inputCrossOpacity") } }
  public var crossScale: Float { get { number("inputCrossScale") } set { set(newValue, "inputCrossScale") } }
  public var crossWidth: Float { get { number("inputCrossWidth") } set { set(newValue, "inputCrossWidth") } }
  public var cube0Data: Data { get { value(forKey: "inputCube0Data") as? Data ?? Data() } set { set(newValue, "inputCube0Data") } }
  public var cube1Data: Data { get { value(forKey: "inputCube1Data") as? Data ?? Data() } set { set(newValue, "inputCube1Data") } }
  public var cubeData: Data { get { value(forKey: "inputCubeData") as? Data ?? Data() } set { set(newValue, "inputCubeData") } }
  public var cubeDimension: Float { get { number("inputCubeDimension") } set { set(newValue, "inputCubeDimension") } }
  public var curvesData: Data { get { value(forKey: "inputCurvesData") as? Data ?? Data() } set { set(newValue, "inputCurvesData") } }
  public var curvesDomain: CIVector { get { vector("inputCurvesDomain") } set { set(newValue, "inputCurvesDomain") } }
  public var decay: Float { get { number("inputDecay") } set { set(newValue, "inputDecay") } }
  public var displacementImage: CIImage? { get { image("inputDisplacementImage") } set { set(newValue, "inputDisplacementImage") } }
  public var dither: Float { get { number("inputDither") } set { set(newValue, "inputDither") } }
  public var edgeIntensity: Float { get { number("inputEdgeIntensity") } set { set(newValue, "inputEdgeIntensity") } }
  public var epsilon: Float { get { number("inputEpsilon") } set { set(newValue, "inputEpsilon") } }
  public var extent: CGRect { get { rect("inputExtent") } set { set(CIVector(cgRect: newValue), "inputExtent") } }
  public var extrapolate: Bool { get { number("inputExtrapolate") != 0 } set { set(newValue, "inputExtrapolate") } }
  public var fadeThreshold: Float { get { number("inputFadeThreshold") } set { set(newValue, "inputFadeThreshold") } }
  public var falloff: Float { get { number("inputFalloff") } set { set(newValue, "inputFalloff") } }
  public var flipYTiles: Bool { get { number("inputFlipYTiles") != 0 } set { set(newValue, "inputFlipYTiles") } }
  public var foldShadowAmount: Float { get { number("inputFoldShadowAmount") } set { set(newValue, "inputFoldShadowAmount") } }
  public var gaussianSigma: Float { get { number("inputGaussianSigma") } set { set(newValue, "inputGaussianSigma") } }
  public var gradientImage: CIImage? { get { image("inputGradientImage") } set { set(newValue, "inputGradientImage") } }
  public var grayComponentReplacement: Float { get { number("inputGCR") } set { set(newValue, "inputGCR") } }
  public var greenCoefficients: CIVector { get { vector("inputGreenCoefficients") } set { set(newValue, "inputGreenCoefficients") } }
  public var growAmount: CGPoint { get { point("inputGrowAmount") } set { set(CIVector(cgPoint: newValue), "inputGrowAmount") } }
  public var haloOverlap: Float { get { number("inputHaloOverlap") } set { set(newValue, "inputHaloOverlap") } }
  public var haloRadius: Float { get { number("inputHaloRadius") } set { set(newValue, "inputHaloRadius") } }
  public var haloWidth: Float { get { number("inputHaloWidth") } set { set(newValue, "inputHaloWidth") } }
  public var height: Float { get { number("inputHeight") } set { set(newValue, "inputHeight") } }
  public var highLimit: Float { get { number("inputHighLimit") } set { set(newValue, "inputHighLimit") } }
  public var highlightAmount: Float { get { number("inputHighlightAmount") } set { set(newValue, "inputHighlightAmount") } }
  public var hysteresisPasses: Int { get { Int(number("inputHysteresisPasses")) } set { set(newValue, "inputHysteresisPasses") } }
  public var image2: CIImage? { get { image("inputImage2") } set { set(newValue, "inputImage2") } }
  public var inputImage2: CIImage? { get { image("inputImage2") } set { set(newValue, "inputImage2") } }
  public var inputMeans: CIImage? { get { image("inputMeans") } set { set(newValue, "inputMeans") } }
  public var lightPointsAt: CIVector { get { vector("inputLightPointsAt") } set { set(newValue, "inputLightPointsAt") } }
  public var lightPosition: CIVector { get { vector("inputLightPosition") } set { set(newValue, "inputLightPosition") } }
  public var lowLimit: Float { get { number("inputLowLimit") } set { set(newValue, "inputLowLimit") } }
  public var lumaSigma: Float { get { number("inputLumaSigma") } set { set(newValue, "inputLumaSigma") } }
  public var mask: CIImage? { get { image("inputMask") } set { set(newValue, "inputMask") } }
  public var maxStriationRadius: Float { get { number("inputMaxStriationRadius") } set { set(newValue, "inputMaxStriationRadius") } }
  public var maximumStop: Float { get { number("inputMaximumStop") } set { set(newValue, "inputMaximumStop") } }
  public var minimumStop: Float { get { number("inputMinimumStop") } set { set(newValue, "inputMinimumStop") } }
  public var neutral: CIVector { get { vector("inputNeutral") } set { set(newValue, "inputNeutral") } }
  public var noiseLevel: Float { get { number("inputNoiseLevel") } set { set(newValue, "inputNoiseLevel") } }
  public var normalize: Bool { get { number("inputNormalize") != 0 } set { set(newValue, "inputNormalize") } }
  public var nrNoiseLevel: Float { get { number("inputNRNoiseLevel") } set { set(newValue, "inputNRNoiseLevel") } }
  public var nrSharpness: Float { get { number("inputNRSharpness") } set { set(newValue, "inputNRSharpness") } }
  public var numberOfFolds: Float { get { number("inputNumberOfFolds") } set { set(newValue, "inputNumberOfFolds") } }
  public var opacity: Float { get { number("inputOpacity") } set { set(newValue, "inputOpacity") } }
  public var paletteImage: CIImage? { get { image("inputPaletteImage") } set { set(newValue, "inputPaletteImage") } }
  public var parameterB: Float { get { number("inputB") } set { set(newValue, "inputB") } }
  public var parameterC: Float { get { number("inputC") } set { set(newValue, "inputC") } }
  public var passes: Float { get { number("inputPasses") } set { set(newValue, "inputPasses") } }
  public var perceptual: Bool { get { number("inputPerceptual") != 0 } set { set(newValue, "inputPerceptual") } }
  public var point: CGPoint { get { point("inputPoint") } set { set(CIVector(cgPoint: newValue), "inputPoint") } }
  public var point2: CGPoint { get { point("inputPoint2") } set { set(CIVector(cgPoint: newValue), "inputPoint2") } }
  public var point3: CGPoint { get { point("inputPoint3") } set { set(CIVector(cgPoint: newValue), "inputPoint3") } }
  public var point4: CGPoint { get { point("inputPoint4") } set { set(CIVector(cgPoint: newValue), "inputPoint4") } }
  public var quietSpace: Float { get { number("inputQuietSpace") } set { set(newValue, "inputQuietSpace") } }
  public var redCoefficients: CIVector { get { vector("inputRedCoefficients") } set { set(newValue, "inputRedCoefficients") } }
  public var refraction: Float { get { number("inputRefraction") } set { set(newValue, "inputRefraction") } }
  public var replacementColor1: CIColor { get { color("inputReplacementColor1") } set { set(newValue, "inputReplacementColor1") } }
  public var replacementColor2: CIColor { get { color("inputReplacementColor2") } set { set(newValue, "inputReplacementColor2") } }
  public var replacementColor3: CIColor { get { color("inputReplacementColor3") } set { set(newValue, "inputReplacementColor3") } }
  public var ringAmount: Float { get { number("inputRingAmount") } set { set(newValue, "inputRingAmount") } }
  public var ringSize: Float { get { number("inputRingSize") } set { set(newValue, "inputRingSize") } }
  public var rotation: Float { get { number("inputRotation") } set { set(newValue, "inputRotation") } }
  public var shadingImage: CIImage? { get { image("inputShadingImage") } set { set(newValue, "inputShadingImage") } }
  public var shadowAmount: Float { get { number("inputShadowAmount") } set { set(newValue, "inputShadowAmount") } }
  public var shadowDensity: Float { get { number("inputShadowDensity") } set { set(newValue, "inputShadowDensity") } }
  public var shadowExtent: CGRect { get { rect("inputShadowExtent") } set { set(CIVector(cgRect: newValue), "inputShadowExtent") } }
  public var shadowOffset: CGPoint { get { point("inputShadowOffset") } set { set(CIVector(cgPoint: newValue), "inputShadowOffset") } }
  public var shadowRadius: Float { get { number("inputShadowRadius") } set { set(newValue, "inputShadowRadius") } }
  public var shadowSize: Float { get { number("inputShadowSize") } set { set(newValue, "inputShadowSize") } }
  public var sigma: Float { get { number("inputSigma") } set { set(newValue, "inputSigma") } }
  public var size: Float { get { number("inputSize") } set { set(newValue, "inputSize") } }
  public var smallImage: CIImage? { get { image("inputSmallImage") } set { set(newValue, "inputSmallImage") } }
  public var smoothness: Float { get { number("inputSmoothness") } set { set(newValue, "inputSmoothness") } }
  public var softness: Float { get { number("inputSoftness") } set { set(newValue, "inputSoftness") } }
  public var spatialSigma: Float { get { number("inputSpatialSigma") } set { set(newValue, "inputSpatialSigma") } }
  public var striationContrast: Float { get { number("inputStriationContrast") } set { set(newValue, "inputStriationContrast") } }
  public var striationStrength: Float { get { number("inputStriationStrength") } set { set(newValue, "inputStriationStrength") } }
  public var sunRadius: Float { get { number("inputSunRadius") } set { set(newValue, "inputSunRadius") } }
  public var targetNeutral: CIVector { get { vector("inputTargetNeutral") } set { set(newValue, "inputTargetNeutral") } }
  public var textureImage: CIImage? { get { image("inputTexture") } set { set(newValue, "inputTexture") } }
  public var thresholdHigh: Float { get { number("inputThresholdHigh") } set { set(newValue, "inputThresholdHigh") } }
  public var thresholdLow: Float { get { number("inputThresholdLow") } set { set(newValue, "inputThresholdLow") } }
  public var topLeft: CGPoint { get { point("inputTopLeft") } set { set(CIVector(cgPoint: newValue), "inputTopLeft") } }
  public var topRight: CGPoint { get { point("inputTopRight") } set { set(CIVector(cgPoint: newValue), "inputTopRight") } }
  public var underColorRemoval: Float { get { number("inputUCR") } set { set(newValue, "inputUCR") } }
  public var unsharpMaskIntensity: Float { get { number("inputUnsharpMaskIntensity") } set { set(newValue, "inputUnsharpMaskIntensity") } }
  public var unsharpMaskRadius: Float { get { number("inputUnsharpMaskRadius") } set { set(newValue, "inputUnsharpMaskRadius") } }
  public var value: Float { get { number("inputValue") } set { set(newValue, "inputValue") } }
  public var weights: CIVector { get { vector("inputWeights") } set { set(newValue, "inputWeights") } }
  @_implements(CIStretchCrop, size) public var _stretchSize: CGPoint { get { point("inputSize") } set { set(CIVector(cgPoint: newValue), "inputSize") } }
}
extension CIFilter {
  public class func accordionFoldTransition() -> any CIFilter & CIAccordionFoldTransition { typed("CIAccordionFoldTransition") }
  public class func affineTile() -> any CIFilter & CIAffineTile { typed("CIAffineTile") }
  public class func areaAlphaWeightedHistogram() -> any CIFilter & CIAreaHistogram { typed("CIAreaAlphaWeightedHistogram") }
  public class func areaAverage() -> any CIFilter & CIAreaAverage { typed("CIAreaAverage") }
  public class func areaAverageMaximumRed() -> any CIFilter & CIAreaAverageMaximumRed { typed("CIAreaAverageMaximumRed") }
  public class func areaHistogram() -> any CIFilter & CIAreaHistogram { typed("CIAreaHistogram") }
  public class func areaLogarithmicHistogram() -> any CIFilter & CIAreaLogarithmicHistogram { typed("CIAreaLogarithmicHistogram") }
  public class func areaMaximum() -> any CIFilter & CIAreaMaximum { typed("CIAreaMaximum") }
  public class func areaMaximumAlpha() -> any CIFilter & CIAreaMaximumAlpha { typed("CIAreaMaximumAlpha") }
  public class func areaMinMax() -> any CIFilter & CIAreaMinMax { typed("CIAreaMinMax") }
  public class func areaMinMaxRed() -> any CIFilter & CIAreaMinMaxRed { typed("CIAreaMinMaxRed") }
  public class func areaMinimum() -> any CIFilter & CIAreaMinimum { typed("CIAreaMinimum") }
  public class func areaMinimumAlpha() -> any CIFilter & CIAreaMinimumAlpha { typed("CIAreaMinimumAlpha") }
  public class func barsSwipeTransition() -> any CIFilter & CIBarsSwipeTransition { typed("CIBarsSwipeTransition") }
  public class func bicubicScaleTransform() -> any CIFilter & CIBicubicScaleTransform { typed("CIBicubicScaleTransform") }
  public class func blendWithBlueMask() -> any CIFilter & CIBlendWithMask { typed("CIBlendWithBlueMask") }
  public class func blendWithRedMask() -> any CIFilter & CIBlendWithMask { typed("CIBlendWithRedMask") }
  public class func bloom() -> any CIFilter & CIBloom { typed("CIBloom") }
  public class func blurredRectangleGenerator() -> any CIFilter & CIBlurredRectangleGenerator { typed("CIBlurredRectangleGenerator") }
  public class func blurredRoundedRectangleGenerator() -> any CIFilter & CIBlurredRoundedRectangleGenerator { typed("CIBlurredRoundedRectangleGenerator") }
  public class func bokehBlur() -> any CIFilter & CIBokehBlur { typed("CIBokehBlur") }
  public class func bumpDistortion() -> any CIFilter & CIBumpDistortion { typed("CIBumpDistortion") }
  public class func bumpDistortionLinear() -> any CIFilter & CIBumpDistortionLinear { typed("CIBumpDistortionLinear") }
  public class func cannyEdgeDetector() -> any CIFilter & CICannyEdgeDetector { typed("CICannyEdgeDetector") }
  public class func circleSplashDistortion() -> any CIFilter & CICircleSplashDistortion { typed("CICircleSplashDistortion") }
  public class func circularScreen() -> any CIFilter & CICircularScreen { typed("CICircularScreen") }
  public class func circularWrap() -> any CIFilter & CICircularWrap { typed("CICircularWrap") }
  public class func cmykHalftone() -> any CIFilter & CICMYKHalftone { typed("CICMYKHalftone") }
  public class func code128BarcodeGenerator() -> any CIFilter & CICode128BarcodeGenerator { typed("CICode128BarcodeGenerator") }
  public class func colorAbsoluteDifference() -> any CIFilter & CIColorAbsoluteDifference { typed("CIColorAbsoluteDifference") }
  public class func colorBlendMode() -> any CIFilter & CICompositeOperation { typed("CIColorBlendMode") }
  public class func colorCrossPolynomial() -> any CIFilter & CIColorCrossPolynomial { typed("CIColorCrossPolynomial") }
  public class func colorCube() -> any CIFilter & CIColorCube { typed("CIColorCube") }
  public class func colorCubeWithColorSpace() -> any CIFilter & CIColorCubeWithColorSpace { typed("CIColorCubeWithColorSpace") }
  public class func colorCubesMixedWithMask() -> any CIFilter & CIColorCubesMixedWithMask { typed("CIColorCubesMixedWithMask") }
  public class func colorCurves() -> any CIFilter & CIColorCurves { typed("CIColorCurves") }
  public class func colorMap() -> any CIFilter & CIColorMap { typed("CIColorMap") }
  public class func colorPolynomial() -> any CIFilter & CIColorPolynomial { typed("CIColorPolynomial") }
  public class func colorThresholdOtsu() -> any CIFilter & CIColorThresholdOtsu { typed("CIColorThresholdOtsu") }
  public class func columnAverage() -> any CIFilter & CIColumnAverage { typed("CIColumnAverage") }
  public class func comicEffect() -> any CIFilter & CIComicEffect { typed("CIComicEffect") }
  public class func convertLabToRGB() -> any CIFilter & CIConvertLab { typed("CIConvertLabToRGB") }
  public class func convertRGBtoLab() -> any CIFilter & CIConvertLab { typed("CIConvertRGBtoLab") }
  public class func convolution3X3() -> any CIFilter & CIConvolution { typed("CIConvolution3X3") }
  public class func convolution5X5() -> any CIFilter & CIConvolution { typed("CIConvolution5X5") }
  public class func convolution7X7() -> any CIFilter & CIConvolution { typed("CIConvolution7X7") }
  public class func convolution9Horizontal() -> any CIFilter & CIConvolution { typed("CIConvolution9Horizontal") }
  public class func convolution9Vertical() -> any CIFilter & CIConvolution { typed("CIConvolution9Vertical") }
  public class func convolutionRGB3X3() -> any CIFilter & CIConvolution { typed("CIConvolutionRGB3X3") }
  public class func convolutionRGB5X5() -> any CIFilter & CIConvolution { typed("CIConvolutionRGB5X5") }
  public class func convolutionRGB7X7() -> any CIFilter & CIConvolution { typed("CIConvolutionRGB7X7") }
  public class func convolutionRGB9Horizontal() -> any CIFilter & CIConvolution { typed("CIConvolutionRGB9Horizontal") }
  public class func convolutionRGB9Vertical() -> any CIFilter & CIConvolution { typed("CIConvolutionRGB9Vertical") }
  public class func copyMachineTransition() -> any CIFilter & CICopyMachineTransition { typed("CICopyMachineTransition") }
  public class func depthOfField() -> any CIFilter & CIDepthOfField { typed("CIDepthOfField") }
  public class func discBlur() -> any CIFilter & CIDiscBlur { typed("CIDiscBlur") }
  public class func disintegrateWithMaskTransition() -> any CIFilter & CIDisintegrateWithMaskTransition { typed("CIDisintegrateWithMaskTransition") }
  public class func displacementDistortion() -> any CIFilter & CIDisplacementDistortion { typed("CIDisplacementDistortion") }
  public class func dither() -> any CIFilter & CIDither { typed("CIDither") }
  public class func divideBlendMode() -> any CIFilter & CICompositeOperation { typed("CIDivideBlendMode") }
  public class func documentEnhancer() -> any CIFilter & CIDocumentEnhancer { typed("CIDocumentEnhancer") }
  public class func dotScreen() -> any CIFilter & CIDotScreen { typed("CIDotScreen") }
  public class func edgePreserveUpsample() -> any CIFilter & CIEdgePreserveUpsample { typed("CIEdgePreserveUpsampleFilter") }
  public class func edgeWork() -> any CIFilter & CIEdgeWork { typed("CIEdgeWork") }
  public class func eightfoldReflectedTile() -> any CIFilter & CIEightfoldReflectedTile { typed("CIEightfoldReflectedTile") }
  public class func flashTransition() -> any CIFilter & CIFlashTransition { typed("CIFlashTransition") }
  public class func fourfoldReflectedTile() -> any CIFilter & CIFourfoldReflectedTile { typed("CIFourfoldReflectedTile") }
  public class func fourfoldRotatedTile() -> any CIFilter & CIFourfoldRotatedTile { typed("CIFourfoldRotatedTile") }
  public class func fourfoldTranslatedTile() -> any CIFilter & CIFourfoldTranslatedTile { typed("CIFourfoldTranslatedTile") }
  public class func gaborGradients() -> any CIFilter & CIGaborGradients { typed("CIGaborGradients") }
  public class func gaussianGradient() -> any CIFilter & CIGaussianGradient { typed("CIGaussianGradient") }
  public class func glassDistortion() -> any CIFilter & CIGlassDistortion { typed("CIGlassDistortion") }
  public class func glassLozenge() -> any CIFilter & CIGlassLozenge { typed("CIGlassLozenge") }
  public class func glideReflectedTile() -> any CIFilter & CIGlideReflectedTile { typed("CIGlideReflectedTile") }
  public class func gloom() -> any CIFilter & CIGloom { typed("CIGloom") }
  public class func hatchedScreen() -> any CIFilter & CIHatchedScreen { typed("CIHatchedScreen") }
  public class func heightFieldFromMask() -> any CIFilter & CIHeightFieldFromMask { typed("CIHeightFieldFromMask") }
  public class func hexagonalPixellate() -> any CIFilter & CIHexagonalPixellate { typed("CIHexagonalPixellate") }
  public class func highlightShadowAdjust() -> any CIFilter & CIHighlightShadowAdjust { typed("CIHighlightShadowAdjust") }
  public class func histogramDisplay() -> any CIFilter & CIHistogramDisplay { typed("CIHistogramDisplayFilter") }
  public class func holeDistortion() -> any CIFilter & CIHoleDistortion { typed("CIHoleDistortion") }
  public class func hueBlendMode() -> any CIFilter & CICompositeOperation { typed("CIHueBlendMode") }
  public class func hueSaturationValueGradient() -> any CIFilter & CIHueSaturationValueGradient { typed("CIHueSaturationValueGradient") }
  public class func kMeans() -> any CIFilter & CIKMeans { typed("CIKMeans") }
  public class func kaleidoscope() -> any CIFilter & CIKaleidoscope { typed("CIKaleidoscope") }
  public class func labDeltaE() -> any CIFilter & CILabDeltaE { typed("CILabDeltaE") }
  public class func lenticularHaloGenerator() -> any CIFilter & CILenticularHaloGenerator { typed("CILenticularHaloGenerator") }
  public class func lightTunnel() -> any CIFilter & CILightTunnel { typed("CILightTunnel") }
  public class func lineOverlay() -> any CIFilter & CILineOverlay { typed("CILineOverlay") }
  public class func lineScreen() -> any CIFilter & CILineScreen { typed("CILineScreen") }
  public class func linearBurnBlendMode() -> any CIFilter & CICompositeOperation { typed("CILinearBurnBlendMode") }
  public class func linearDodgeBlendMode() -> any CIFilter & CICompositeOperation { typed("CILinearDodgeBlendMode") }
  public class func linearLightBlendMode() -> any CIFilter & CICompositeOperation { typed("CILinearLightBlendMode") }
  public class func luminosityBlendMode() -> any CIFilter & CICompositeOperation { typed("CILuminosityBlendMode") }
  public class func maskedVariableBlur() -> any CIFilter & CIMaskedVariableBlur { typed("CIMaskedVariableBlur") }
  public class func median() -> any CIFilter & CIMedian { typed("CIMedianFilter") }
  public class func mix() -> any CIFilter & CIMix { typed("CIMix") }
  public class func modTransition() -> any CIFilter & CIModTransition { typed("CIModTransition") }
  public class func morphologyGradient() -> any CIFilter & CIMorphologyGradient { typed("CIMorphologyGradient") }
  public class func morphologyRectangleMaximum() -> any CIFilter & CIMorphologyRectangleMaximum { typed("CIMorphologyRectangleMaximum") }
  public class func morphologyRectangleMinimum() -> any CIFilter & CIMorphologyRectangleMinimum { typed("CIMorphologyRectangleMinimum") }
  public class func motionBlur() -> any CIFilter & CIMotionBlur { typed("CIMotionBlur") }
  public class func ninePartStretched() -> any CIFilter & CINinePartStretched { typed("CINinePartStretched") }
  public class func ninePartTiled() -> any CIFilter & CINinePartTiled { typed("CINinePartTiled") }
  public class func noiseReduction() -> any CIFilter & CINoiseReduction { typed("CINoiseReduction") }
  public class func opTile() -> any CIFilter & CIOpTile { typed("CIOpTile") }
  public class func pageCurlTransition() -> any CIFilter & CIPageCurlTransition { typed("CIPageCurlTransition") }
  public class func pageCurlWithShadowTransition() -> any CIFilter & CIPageCurlWithShadowTransition { typed("CIPageCurlWithShadowTransition") }
  public class func paletteCentroid() -> any CIFilter & CIPaletteCentroid { typed("CIPaletteCentroid") }
  public class func palettize() -> any CIFilter & CIPalettize { typed("CIPalettize") }
  public class func parallelogramTile() -> any CIFilter & CIParallelogramTile { typed("CIParallelogramTile") }
  public class func perspectiveCorrection() -> any CIFilter & CIPerspectiveCorrection { typed("CIPerspectiveCorrection") }
  public class func perspectiveTile() -> any CIFilter & CIPerspectiveTile { typed("CIPerspectiveTile") }
  public class func perspectiveTransform() -> any CIFilter & CIPerspectiveTransform { typed("CIPerspectiveTransform") }
  public class func perspectiveTransformWithExtent() -> any CIFilter & CIPerspectiveTransformWithExtent { typed("CIPerspectiveTransformWithExtent") }
  public class func pinLightBlendMode() -> any CIFilter & CICompositeOperation { typed("CIPinLightBlendMode") }
  public class func pinchDistortion() -> any CIFilter & CIPinchDistortion { typed("CIPinchDistortion") }
  public class func pointillize() -> any CIFilter & CIPointillize { typed("CIPointillize") }
  public class func randomGenerator() -> any CIFilter & CIRandomGenerator { typed("CIRandomGenerator") }
  public class func rippleTransition() -> any CIFilter & CIRippleTransition { typed("CIRippleTransition") }
  public class func roundedRectangleGenerator() -> any CIFilter & CIRoundedRectangleGenerator { typed("CIRoundedRectangleGenerator") }
  public class func roundedRectangleStrokeGenerator() -> any CIFilter & CIRoundedRectangleStrokeGenerator { typed("CIRoundedRectangleStrokeGenerator") }
  public class func rowAverage() -> any CIFilter & CIRowAverage { typed("CIRowAverage") }
  public class func saturationBlendMode() -> any CIFilter & CICompositeOperation { typed("CISaturationBlendMode") }
  public class func shadedMaterial() -> any CIFilter & CIShadedMaterial { typed("CIShadedMaterial") }
  public class func sixfoldReflectedTile() -> any CIFilter & CISixfoldReflectedTile { typed("CISixfoldReflectedTile") }
  public class func sixfoldRotatedTile() -> any CIFilter & CISixfoldRotatedTile { typed("CISixfoldRotatedTile") }
  public class func smoothLinearGradient() -> any CIFilter & CISmoothLinearGradient { typed("CISmoothLinearGradient") }
  public class func sobelGradients() -> any CIFilter & CISobelGradients { typed("CISobelGradients") }
  public class func spotColor() -> any CIFilter & CISpotColor { typed("CISpotColor") }
  public class func spotLight() -> any CIFilter & CISpotLight { typed("CISpotLight") }
  public class func starShineGenerator() -> any CIFilter & CIStarShineGenerator { typed("CIStarShineGenerator") }
  public class func straighten() -> any CIFilter & CIStraighten { typed("CIStraightenFilter") }
  public class func stretchCrop() -> any CIFilter & CIStretchCrop { typed("CIStretchCrop") }
  public class func stripesGenerator() -> any CIFilter & CIStripesGenerator { typed("CIStripesGenerator") }
  public class func subtractBlendMode() -> any CIFilter & CICompositeOperation { typed("CISubtractBlendMode") }
  public class func sunbeamsGenerator() -> any CIFilter & CISunbeamsGenerator { typed("CISunbeamsGenerator") }
  public class func swipeTransition() -> any CIFilter & CISwipeTransition { typed("CISwipeTransition") }
  public class func temperatureAndTint() -> any CIFilter & CITemperatureAndTint { typed("CITemperatureAndTint") }
  public class func thermal() -> any CIFilter & CIThermal { typed("CIThermal") }
  public class func toneCurve() -> any CIFilter & CIToneCurve { typed("CIToneCurve") }
  public class func torusLensDistortion() -> any CIFilter & CITorusLensDistortion { typed("CITorusLensDistortion") }
  public class func triangleKaleidoscope() -> any CIFilter & CITriangleKaleidoscope { typed("CITriangleKaleidoscope") }
  public class func triangleTile() -> any CIFilter & CITriangleTile { typed("CITriangleTile") }
  public class func twelvefoldReflectedTile() -> any CIFilter & CITwelvefoldReflectedTile { typed("CITwelvefoldReflectedTile") }
  public class func twirlDistortion() -> any CIFilter & CITwirlDistortion { typed("CITwirlDistortion") }
  public class func vignetteEffect() -> any CIFilter & CIVignetteEffect { typed("CIVignetteEffect") }
  public class func vividLightBlendMode() -> any CIFilter & CICompositeOperation { typed("CIVividLightBlendMode") }
  public class func vortexDistortion() -> any CIFilter & CIVortexDistortion { typed("CIVortexDistortion") }
  public class func whitePointAdjust() -> any CIFilter & CIWhitePointAdjust { typed("CIWhitePointAdjust") }
  public class func xRay() -> any CIFilter & CIXRay { typed("CIXRay") }
  public class func zoomBlur() -> any CIFilter & CIZoomBlur { typed("CIZoomBlur") }
}
