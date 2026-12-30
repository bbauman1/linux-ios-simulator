import Foundation
import Metal
import MetalPerformanceShaders

// The choices and the lists of settings

public enum MPSGraphOptions: UInt64, Sendable { case none = 0, synchronizeResults = 1, verbose = 2; public static var `default`: MPSGraphOptions { .synchronizeResults } }
public enum MPSGraphOptimization: UInt64, Sendable { case level0 = 0, level1 }
public enum MPSGraphOptimizationProfile: UInt64, Sendable { case performance = 0, powerEfficiency }
public enum MPSGraphExecutionStage: UInt64, Sendable { case completed = 0 }
public enum MPSGraphDeploymentPlatform: UInt64, Sendable { case macOS = 0, iOS, tvOS, visionOS }
public enum MPSGraphDeviceType: UInt32, Sendable { case metal = 0 }
public enum MPSGraphTensorNamedDataLayout: UInt, Sendable { case NCHW = 0, NHWC, OIHW, HWIO, CHW, HWC, HW, NCDHW, NDHWC, OIDHW, DHWIO }
public enum MPSGraphPaddingStyle: UInt, Sendable { case explicit = 0, TF_VALID, TF_SAME, explicitOffset, ONNX_SAME_LOWER }
public enum MPSGraphPaddingMode: Int, Sendable { case constant = 0, reflect, symmetric, clampToEdge, zero, periodic, antiPeriodic }
public enum MPSGraphReductionMode: UInt, Sendable { case min = 0, max, sum, product, argumentMin, argumentMax }
public enum MPSGraphResizeMode: UInt, Sendable { case nearest = 0, bilinear }
public enum MPSGraphResizeNearestRoundingMode: UInt, Sendable { case roundPreferCeil = 0, roundPreferFloor, ceil, floor, roundToEven, roundToOdd }
public enum MPSGraphScatterMode: Int, Sendable { case add = 0, sub, mul, div, min, max, set }
public enum MPSGraphLossReductionType: UInt64, Sendable { case none = 0, sum, mean; public static var axis: MPSGraphLossReductionType { .none } }
public enum MPSGraphSparseStorageType: UInt64, Sendable { case COO = 0, CSC, CSR }
public enum MPSGraphRNNActivation: UInt, Sendable { case none = 0, relu, tanh, sigmoid, hardSigmoid }
public enum MPSGraphRandomDistribution: UInt64, Sendable { case uniform = 0, normal, truncatedNormal }
public enum MPSGraphRandomNormalSamplingMethod: UInt64, Sendable { case invCDF = 0, boxMuller }
public enum MPSGraphPoolingReturnIndicesMode: UInt, Sendable { case none = 0, globalFlatten1D, globalFlatten2D, globalFlatten3D, globalFlatten4D, localFlatten1D, localFlatten2D, localFlatten3D, localFlatten4D }
public enum MPSGraphNonMaximumSuppressionCoordinateMode: UInt, Sendable { case explicit = 0, cornersWidthFirst, centersHeightFirst, centersWidthFirst; public static var cornersHeightFirst: Self { .explicit } }
public enum MPSGraphFFTScalingMode: UInt, Sendable { case none = 0, size, unitary }
public struct MPSGraphReducedPrecisionFastMath: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static var none: Self { [] }
  public static let allowFP16Conv2DWinogradTransformIntermediate = Self(rawValue: 2), allowFP16Intermediates: Self = [.allowFP16Conv2DWinogradTransformIntermediate], allowConvertingOperandsFromFP32ToFP19 = Self(rawValue: 4)
}

open class MPSGraphObject: NSObject, @unchecked Sendable { public override init() { super.init() } }
open class MPSGraphType: MPSGraphObject, NSCopying, @unchecked Sendable { open func copy(with zone: NSZone? = nil) -> Any { self } }
public final class MPSGraphShapedType: MPSGraphType, @unchecked Sendable {
  public var shape: [NSNumber]?, dataType: MPSDataType
  public init(shape: [NSNumber]?, dataType: MPSDataType) { self.shape = shape; self.dataType = dataType }
  public override func copy(with zone: NSZone? = nil) -> Any { MPSGraphShapedType(shape: shape, dataType: dataType) }
  public func isEqual(to object: MPSGraphShapedType?) -> Bool { object?.shape == shape && object?.dataType == dataType }
  public override func isEqual(_ object: Any?) -> Bool { isEqual(to: object as? MPSGraphShapedType) }
  public override var hash: Int { shape.hashValue ^ dataType.hashValue }
}
public final class MPSGraphDevice: MPSGraphObject, @unchecked Sendable {
  public let metalDevice: (any MTLDevice)?
  public var type: MPSGraphDeviceType { .metal }
  public convenience init(MTLDevice d: any MTLDevice) { self.init(d) }
  public convenience init(mtlDevice d: any MTLDevice) { self.init(d) }
  init(_ d: any MTLDevice) { metalDevice = d }
}

public final class MPSGraphCompilationDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var callables: [String: MPSGraphExecutable]?, compilationCompletionHandler: MPSGraphCompilationCompletionHandler = { _, _ in }, dispatchQueue = DispatchQueue.global()
  public var optimizationLevel = MPSGraphOptimization.level1, optimizationProfile = MPSGraphOptimizationProfile.performance, reducedPrecisionFastMath = MPSGraphReducedPrecisionFastMath.none, waitForCompilationCompletion = false
  public func disableTypeInference() {}
  public func convertLayoutToNHWC() {}
  public func disableAutoLayoutConversion() {}
  public func copy(with zone: NSZone? = nil) -> Any {
    let c = MPSGraphCompilationDescriptor(); c.callables = callables; c.compilationCompletionHandler = compilationCompletionHandler; c.dispatchQueue = dispatchQueue; c.optimizationLevel = optimizationLevel
    c.optimizationProfile = optimizationProfile; c.reducedPrecisionFastMath = reducedPrecisionFastMath; c.waitForCompilationCompletion = waitForCompilationCompletion; return c
  }
}
/// What a run waits for and tells
struct Signals { var waits: [(any MTLSharedEvent, UInt64)] = [], sends: [(any MTLSharedEvent, UInt64)] = [] }
public final class MPSGraphExecutionDescriptor: MPSGraphObject, @unchecked Sendable {
  public var waitUntilCompleted = false, scheduledHandler: MPSGraphScheduledHandler = { _, _ in }, completionHandler: MPSGraphCompletionHandler = { _, _ in }
  public var compilationDescriptor: MPSGraphCompilationDescriptor?
  var signals = Signals()
  public func wait(for event: any MTLSharedEvent, value: UInt64) { signals.waits.append((event, value)) }
  public func signal(_ event: any MTLSharedEvent, atExecutionEvent executionStage: MPSGraphExecutionStage, value: UInt64) { signals.sends.append((event, value)) }
}
public final class MPSGraphExecutableExecutionDescriptor: MPSGraphObject, @unchecked Sendable {
  public var waitUntilCompleted = false, scheduledHandler: MPSGraphExecutableScheduledHandler = { _, _ in }, completionHandler: MPSGraphExecutableCompletionHandler = { _, _ in }
  var signals = Signals()
  public func wait(for event: any MTLSharedEvent, value: UInt64) { signals.waits.append((event, value)) }
  public func signal(_ event: any MTLSharedEvent, atExecutionEvent executionStage: MPSGraphExecutionStage, value: UInt64) { signals.sends.append((event, value)) }
}
public final class MPSGraphExecutableSerializationDescriptor: MPSGraphObject, @unchecked Sendable { public var append = false, deploymentPlatform = MPSGraphDeploymentPlatform.iOS, minimumDeploymentTarget = "" }

/// What all sliding windows share
protocol Sliding: AnyObject {
  var strideInX: Int { get set }; var strideInY: Int { get set }; var dilationRateInX: Int { get set }; var dilationRateInY: Int { get set }
  var paddingLeft: Int { get set }; var paddingRight: Int { get set }; var paddingTop: Int { get set }; var paddingBottom: Int { get set }
}
extension Sliding {
  func set(_ s: (Int, Int), _ d: (Int, Int), _ p: (Int, Int, Int, Int) = (0, 0, 0, 0)) { (strideInX, strideInY) = s; (dilationRateInX, dilationRateInY) = d; (paddingLeft, paddingRight, paddingTop, paddingBottom) = p }
}
public final class MPSGraphConvolution2DOpDescriptor: MPSGraphObject, NSCopying, Sliding, @unchecked Sendable {
  public var strideInX = 1, strideInY = 1, dilationRateInX = 1, dilationRateInY = 1, groups = 1, paddingLeft = 0, paddingRight = 0, paddingTop = 0, paddingBottom = 0
  public var paddingStyle = MPSGraphPaddingStyle.explicit, dataLayout = MPSGraphTensorNamedDataLayout.NCHW, weightsLayout = MPSGraphTensorNamedDataLayout.OIHW
  public convenience init?(strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, groups: Int, paddingLeft l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) {
    self.init(); set((x, y), (dx, dy), (l, r, t, b)); self.groups = groups; self.paddingStyle = paddingStyle; self.dataLayout = dataLayout; self.weightsLayout = weightsLayout
  }
  public convenience init?(strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, groups: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) {
    self.init(strideInX: x, strideInY: y, dilationRateInX: dx, dilationRateInY: dy, groups: groups, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0, paddingStyle: paddingStyle, dataLayout: dataLayout, weightsLayout: weightsLayout)
  }
  public func setExplicitPaddingWithPaddingLeft(_ l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int) { (paddingLeft, paddingRight, paddingTop, paddingBottom) = (l, r, t, b) }
  public func copy(with zone: NSZone? = nil) -> Any { MPSGraphConvolution2DOpDescriptor(strideInX: strideInX, strideInY: strideInY, dilationRateInX: dilationRateInX, dilationRateInY: dilationRateInY, groups: groups, paddingLeft: paddingLeft, paddingRight: paddingRight, paddingTop: paddingTop, paddingBottom: paddingBottom, paddingStyle: paddingStyle, dataLayout: dataLayout, weightsLayout: weightsLayout)! }
}
public final class MPSGraphConvolution3DOpDescriptor: MPSGraphObject, NSCopying, Sliding, @unchecked Sendable {
  public var strideInX = 1, strideInY = 1, strideInZ = 1, dilationRateInX = 1, dilationRateInY = 1, dilationRateInZ = 1, groups = 1, paddingLeft = 0, paddingRight = 0, paddingTop = 0, paddingBottom = 0, paddingFront = 0, paddingBack = 0
  public var paddingStyle = MPSGraphPaddingStyle.explicit, dataLayout = MPSGraphTensorNamedDataLayout.NCDHW, weightsLayout = MPSGraphTensorNamedDataLayout.OIDHW
  public convenience init?(strideInX x: Int, strideInY y: Int, strideInZ z: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, dilationRateInZ dz: Int, groups: Int, paddingLeft l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, paddingFront f: Int, paddingBack k: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) {
    self.init(); set((x, y), (dx, dy), (l, r, t, b)); strideInZ = z; dilationRateInZ = dz; paddingFront = f; paddingBack = k; self.groups = groups; self.paddingStyle = paddingStyle; self.dataLayout = dataLayout; self.weightsLayout = weightsLayout
  }
  public convenience init?(strideInX x: Int, strideInY y: Int, strideInZ z: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, dilationRateInZ dz: Int, groups: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) {
    self.init(strideInX: x, strideInY: y, strideInZ: z, dilationRateInX: dx, dilationRateInY: dy, dilationRateInZ: dz, groups: groups, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0, paddingFront: 0, paddingBack: 0, paddingStyle: paddingStyle, dataLayout: dataLayout, weightsLayout: weightsLayout)
  }
  public func setExplicitPaddingWithPaddingLeft(_ l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, paddingFront f: Int, paddingBack k: Int) { (paddingLeft, paddingRight, paddingTop, paddingBottom, paddingFront, paddingBack) = (l, r, t, b, f, k) }
  public func copy(with zone: NSZone? = nil) -> Any { MPSGraphConvolution3DOpDescriptor(strideInX: strideInX, strideInY: strideInY, strideInZ: strideInZ, dilationRateInX: dilationRateInX, dilationRateInY: dilationRateInY, dilationRateInZ: dilationRateInZ, groups: groups, paddingLeft: paddingLeft, paddingRight: paddingRight, paddingTop: paddingTop, paddingBottom: paddingBottom, paddingFront: paddingFront, paddingBack: paddingBack, paddingStyle: paddingStyle, dataLayout: dataLayout, weightsLayout: weightsLayout)! }
}
public final class MPSGraphDepthwiseConvolution2DOpDescriptor: MPSGraphObject, NSCopying, Sliding, @unchecked Sendable {
  public var strideInX = 1, strideInY = 1, dilationRateInX = 1, dilationRateInY = 1, paddingLeft = 0, paddingRight = 0, paddingTop = 0, paddingBottom = 0
  public var paddingStyle = MPSGraphPaddingStyle.explicit, dataLayout = MPSGraphTensorNamedDataLayout.NCHW, weightsLayout = MPSGraphTensorNamedDataLayout.OIHW
  public convenience init?(strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, paddingLeft l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) {
    self.init(dataLayout: dataLayout, weightsLayout: weightsLayout); set((x, y), (dx, dy), (l, r, t, b)); self.paddingStyle = paddingStyle
  }
  public convenience init?(dataLayout: MPSGraphTensorNamedDataLayout, weightsLayout: MPSGraphTensorNamedDataLayout) { self.init(); self.dataLayout = dataLayout; self.weightsLayout = weightsLayout }
  public func setExplicitPaddingWithPaddingLeft(_ l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int) { (paddingLeft, paddingRight, paddingTop, paddingBottom) = (l, r, t, b) }
  public func copy(with zone: NSZone? = nil) -> Any { MPSGraphDepthwiseConvolution2DOpDescriptor(strideInX: strideInX, strideInY: strideInY, dilationRateInX: dilationRateInX, dilationRateInY: dilationRateInY, paddingLeft: paddingLeft, paddingRight: paddingRight, paddingTop: paddingTop, paddingBottom: paddingBottom, paddingStyle: paddingStyle, dataLayout: dataLayout, weightsLayout: weightsLayout)! }
}
public final class MPSGraphDepthwiseConvolution3DOpDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var strides: [NSNumber] = [1, 1, 1], dilationRates: [NSNumber] = [1, 1, 1], paddingValues: [NSNumber] = [0, 0, 0, 0, 0, 0], paddingStyle = MPSGraphPaddingStyle.explicit, channelDimensionIndex = -4
  public convenience init?(strides: [NSNumber], dilationRates: [NSNumber], paddingValues: [NSNumber], paddingStyle: MPSGraphPaddingStyle) { self.init(); self.strides = strides; self.dilationRates = dilationRates; self.paddingValues = paddingValues; self.paddingStyle = paddingStyle }
  public convenience init?(paddingStyle: MPSGraphPaddingStyle) { self.init(); self.paddingStyle = paddingStyle }
  public func copy(with zone: NSZone? = nil) -> Any { let c = MPSGraphDepthwiseConvolution3DOpDescriptor(strides: strides, dilationRates: dilationRates, paddingValues: paddingValues, paddingStyle: paddingStyle)!; c.channelDimensionIndex = channelDimensionIndex; return c }
}
public final class MPSGraphPooling2DOpDescriptor: MPSGraphObject, NSCopying, Sliding, @unchecked Sendable {
  public var kernelWidth = 1, kernelHeight = 1, strideInX = 1, strideInY = 1, dilationRateInX = 1, dilationRateInY = 1, paddingLeft = 0, paddingRight = 0, paddingTop = 0, paddingBottom = 0
  public var paddingStyle = MPSGraphPaddingStyle.explicit, dataLayout = MPSGraphTensorNamedDataLayout.NCHW, returnIndicesMode = MPSGraphPoolingReturnIndicesMode.none, returnIndicesDataType = MPSDataType.int32, ceilMode = false, includeZeroPadToAverage = false
  public convenience init?(kernelWidth w: Int, kernelHeight h: Int, strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, paddingLeft l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout) {
    self.init(); kernelWidth = w; kernelHeight = h; set((x, y), (dx, dy), (l, r, t, b)); self.paddingStyle = paddingStyle; self.dataLayout = dataLayout
  }
  public convenience init?(kernelWidth w: Int, kernelHeight h: Int, strideInX x: Int, strideInY y: Int, paddingStyle: MPSGraphPaddingStyle, dataLayout: MPSGraphTensorNamedDataLayout) {
    self.init(kernelWidth: w, kernelHeight: h, strideInX: x, strideInY: y, dilationRateInX: 1, dilationRateInY: 1, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0, paddingStyle: paddingStyle, dataLayout: dataLayout)
  }
  public func setExplicitPaddingWithPaddingLeft(_ l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int) { (paddingLeft, paddingRight, paddingTop, paddingBottom) = (l, r, t, b) }
  public func copy(with zone: NSZone? = nil) -> Any {
    let c = MPSGraphPooling2DOpDescriptor(kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInX: strideInX, strideInY: strideInY, dilationRateInX: dilationRateInX, dilationRateInY: dilationRateInY, paddingLeft: paddingLeft, paddingRight: paddingRight, paddingTop: paddingTop, paddingBottom: paddingBottom, paddingStyle: paddingStyle, dataLayout: dataLayout)!
    c.returnIndicesMode = returnIndicesMode; c.returnIndicesDataType = returnIndicesDataType; c.ceilMode = ceilMode; c.includeZeroPadToAverage = includeZeroPadToAverage; return c
  }
}
public final class MPSGraphPooling4DOpDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var kernelSizes: [NSNumber] = [1, 1, 1, 1], strides: [NSNumber] = [1, 1, 1, 1], dilationRates: [NSNumber] = [1, 1, 1, 1], paddingValues: [NSNumber] = .init(repeating: 0, count: 8)
  public var paddingStyle = MPSGraphPaddingStyle.explicit, ceilMode = false, includeZeroPadToAverage = false, returnIndicesMode = MPSGraphPoolingReturnIndicesMode.none, returnIndicesDataType = MPSDataType.int32
  public convenience init?(kernelSizes: [NSNumber], strides: [NSNumber], dilationRates: [NSNumber], paddingValues: [NSNumber], paddingStyle: MPSGraphPaddingStyle) { self.init(); self.kernelSizes = kernelSizes; self.strides = strides; self.dilationRates = dilationRates; self.paddingValues = paddingValues; self.paddingStyle = paddingStyle }
  public convenience init?(kernelSizes: [NSNumber], paddingStyle: MPSGraphPaddingStyle) { self.init(); self.kernelSizes = kernelSizes; self.paddingStyle = paddingStyle }
  public func copy(with zone: NSZone? = nil) -> Any {
    let c = MPSGraphPooling4DOpDescriptor(kernelSizes: kernelSizes, strides: strides, dilationRates: dilationRates, paddingValues: paddingValues, paddingStyle: paddingStyle)!; c.ceilMode = ceilMode; c.includeZeroPadToAverage = includeZeroPadToAverage; c.returnIndicesMode = returnIndicesMode; c.returnIndicesDataType = returnIndicesDataType; return c
  }
}
public final class MPSGraphImToColOpDescriptor: MPSGraphObject, NSCopying, Sliding, @unchecked Sendable {
  public var kernelWidth = 1, kernelHeight = 1, strideInX = 1, strideInY = 1, dilationRateInX = 1, dilationRateInY = 1, paddingLeft = 0, paddingRight = 0, paddingTop = 0, paddingBottom = 0, dataLayout = MPSGraphTensorNamedDataLayout.NCHW
  public convenience init?(kernelWidth w: Int, kernelHeight h: Int, strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, paddingLeft l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int, dataLayout: MPSGraphTensorNamedDataLayout) {
    self.init(); kernelWidth = w; kernelHeight = h; set((x, y), (dx, dy), (l, r, t, b)); self.dataLayout = dataLayout
  }
  public convenience init?(kernelWidth w: Int, kernelHeight h: Int, strideInX x: Int, strideInY y: Int, dilationRateInX dx: Int, dilationRateInY dy: Int, dataLayout: MPSGraphTensorNamedDataLayout) { self.init(kernelWidth: w, kernelHeight: h, strideInX: x, strideInY: y, dilationRateInX: dx, dilationRateInY: dy, paddingLeft: 0, paddingRight: 0, paddingTop: 0, paddingBottom: 0, dataLayout: dataLayout) }
  public func setExplicitPaddingWithPaddingLeft(_ l: Int, paddingRight r: Int, paddingTop t: Int, paddingBottom b: Int) { (paddingLeft, paddingRight, paddingTop, paddingBottom) = (l, r, t, b) }
  public func copy(with zone: NSZone? = nil) -> Any { MPSGraphImToColOpDescriptor(kernelWidth: kernelWidth, kernelHeight: kernelHeight, strideInX: strideInX, strideInY: strideInY, dilationRateInX: dilationRateInX, dilationRateInY: dilationRateInY, paddingLeft: paddingLeft, paddingRight: paddingRight, paddingTop: paddingTop, paddingBottom: paddingBottom, dataLayout: dataLayout)! }
}
public final class MPSGraphStencilOpDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var reductionMode = MPSGraphReductionMode.sum, offsets: [NSNumber] = [0, 0, 0, 0], strides: [NSNumber] = [1, 1, 1, 1], dilationRates: [NSNumber] = [1, 1, 1, 1], explicitPadding: [NSNumber] = .init(repeating: 0, count: 8)
  public var boundaryMode = MPSGraphPaddingMode.zero, paddingStyle = MPSGraphPaddingStyle.explicit, paddingConstant: Float = 0
  public convenience init?(reductionMode: MPSGraphReductionMode, offsets: [NSNumber], strides: [NSNumber], dilationRates: [NSNumber], explicitPadding: [NSNumber], boundaryMode: MPSGraphPaddingMode, paddingStyle: MPSGraphPaddingStyle, paddingConstant: Float) {
    self.init(); self.reductionMode = reductionMode; self.offsets = offsets; self.strides = strides; self.dilationRates = dilationRates; self.explicitPadding = explicitPadding; self.boundaryMode = boundaryMode; self.paddingStyle = paddingStyle; self.paddingConstant = paddingConstant
  }
  public convenience init?(paddingStyle: MPSGraphPaddingStyle) { self.init(); self.paddingStyle = paddingStyle }
  public convenience init?(explicitPadding: [NSNumber]) { self.init(); self.explicitPadding = explicitPadding }
  public convenience init?(offsets: [NSNumber], explicitPadding: [NSNumber]) { self.init(); self.offsets = offsets; self.explicitPadding = explicitPadding }
  public func copy(with zone: NSZone? = nil) -> Any { MPSGraphStencilOpDescriptor(reductionMode: reductionMode, offsets: offsets, strides: strides, dilationRates: dilationRates, explicitPadding: explicitPadding, boundaryMode: boundaryMode, paddingStyle: paddingStyle, paddingConstant: paddingConstant)! }
}
public final class MPSGraphRandomOpDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var distribution = MPSGraphRandomDistribution.uniform, dataType = MPSDataType.float32, min: Float = 0, max: Float = 1, minInteger = 0, maxInteger = Int(Int32.max), mean: Float = 0, standardDeviation: Float = 1, samplingMethod = MPSGraphRandomNormalSamplingMethod.invCDF
  public convenience init?(distribution: MPSGraphRandomDistribution, dataType: MPSDataType) { self.init(); self.distribution = distribution; self.dataType = dataType }
  public func copy(with zone: NSZone? = nil) -> Any { let c = MPSGraphRandomOpDescriptor(distribution: distribution, dataType: dataType)!; c.min = min; c.max = max; c.minInteger = minInteger; c.maxInteger = maxInteger; c.mean = mean; c.standardDeviation = standardDeviation; c.samplingMethod = samplingMethod; return c }
}
public final class MPSGraphFFTDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var inverse = false, scalingMode = MPSGraphFFTScalingMode.none, roundToOddHermitean = false
  public func copy(with zone: NSZone? = nil) -> Any { let c = MPSGraphFFTDescriptor(); c.inverse = inverse; c.scalingMode = scalingMode; c.roundToOddHermitean = roundToOddHermitean; return c }
}
// Apple documents sigmoid, tanh and relu, but on iOS 18.0 a new descriptor applies nothing until an app says what.
public final class MPSGraphSingleGateRNNDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var reverse = false, bidirectional = false, training = false, activation = MPSGraphRNNActivation.none
  public func copy(with zone: NSZone? = nil) -> Any { let c = MPSGraphSingleGateRNNDescriptor(); c.reverse = reverse; c.bidirectional = bidirectional; c.training = training; c.activation = activation; return c }
}
public final class MPSGraphLSTMDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var reverse = false, bidirectional = false, produceCell = false, training = false, forgetGateLast = false
  public var inputGateActivation = MPSGraphRNNActivation.none, forgetGateActivation = MPSGraphRNNActivation.none, cellGateActivation = MPSGraphRNNActivation.none, outputGateActivation = MPSGraphRNNActivation.none, activation = MPSGraphRNNActivation.none
  public func copy(with zone: NSZone? = nil) -> Any {
    let c = MPSGraphLSTMDescriptor(); c.reverse = reverse; c.bidirectional = bidirectional; c.produceCell = produceCell; c.training = training; c.forgetGateLast = forgetGateLast; c.inputGateActivation = inputGateActivation; c.forgetGateActivation = forgetGateActivation; c.cellGateActivation = cellGateActivation; c.outputGateActivation = outputGateActivation; c.activation = activation; return c
  }
}
public final class MPSGraphGRUDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var reverse = false, bidirectional = false, training = false, resetGateFirst = false, resetAfter = false, flipZ = false
  public var updateGateActivation = MPSGraphRNNActivation.none, resetGateActivation = MPSGraphRNNActivation.none, outputGateActivation = MPSGraphRNNActivation.none
  public func copy(with zone: NSZone? = nil) -> Any {
    let c = MPSGraphGRUDescriptor(); c.reverse = reverse; c.bidirectional = bidirectional; c.training = training; c.resetGateFirst = resetGateFirst; c.resetAfter = resetAfter; c.flipZ = flipZ; c.updateGateActivation = updateGateActivation; c.resetGateActivation = resetGateActivation; c.outputGateActivation = outputGateActivation; return c
  }
}
public final class MPSGraphCreateSparseOpDescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var sparseStorageType = MPSGraphSparseStorageType.COO, dataType = MPSDataType.float32
  public class func sparseDescriptor(descriptorWithStorageType t: MPSGraphSparseStorageType, dataType: MPSDataType) -> MPSGraphCreateSparseOpDescriptor? { let d = MPSGraphCreateSparseOpDescriptor(); d.sparseStorageType = t; d.dataType = dataType; return d }
  public func copy(with zone: NSZone? = nil) -> Any { Self.sparseDescriptor(descriptorWithStorageType: sparseStorageType, dataType: dataType)! }
}
public final class MPSGraphSDPADescriptor: MPSGraphObject, NSCopying, @unchecked Sendable {
  public var scale: Float, isCausal = false, maskTensor: MPSGraphTensor?, sinksTensor: MPSGraphTensor?
  public init(scale: Float) { self.scale = scale }
  public func copy(with zone: NSZone? = nil) -> Any { let c = MPSGraphSDPADescriptor(scale: scale); c.isCausal = isCausal; c.maskTensor = maskTensor; c.sinksTensor = sinksTensor; return c }
}
