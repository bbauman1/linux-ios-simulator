// The names of Apple's MLCompute, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Metal
import CoreML

func _missing<T>(_ what: String = #function) -> T { fatalError("MLCompute: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MLCTensor: NSObject, @unchecked Sendable {
  open var tensorID: Int = 0
  private var _descriptor: MLCTensorDescriptor?; open var descriptor: MLCTensorDescriptor { get { if let it = _descriptor { return it }; let it: MLCTensorDescriptor = MLCTensorDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var data: Data? = nil
  open var label: String = ""
  open var device: MLCDevice? = nil
  open var optimizerData: [MLCTensorData] = []
  open var optimizerDeviceData: [MLCTensorOptimizerDeviceData] = []
  open var hasValidNumerics: Bool = false
  public convenience init(descriptor: MLCTensorDescriptor) { self.init(); self.descriptor = descriptor }
  public convenience init(descriptor: MLCTensorDescriptor, data: MLCTensorData) { self.init(); self.descriptor = descriptor }
  public convenience init(descriptor: MLCTensorDescriptor, fillWithData: NSNumber) { self.init(); self.descriptor = descriptor }
  public convenience init(descriptor: MLCTensorDescriptor, randomInitializerType: MLCRandomInitializerType) { self.init(); self.descriptor = descriptor }
  public convenience init(shape: [Int]) { self.init() }
  public convenience init(shape: [Int], dataType: MLCDataType) { self.init() }
  public convenience init(shape: [Int], data: MLCTensorData, dataType: MLCDataType) { self.init() }
  public convenience init(shape: [Int], fillWithData: NSNumber, dataType: MLCDataType) { self.init() }
  public convenience init(shape: [Int], randomInitializerType: MLCRandomInitializerType) { self.init() }
  public convenience init(width: Int, height: Int, featureChannelCount: Int, batchSize: Int) { self.init() }
  public convenience init(width: Int, height: Int, featureChannelCount: Int, batchSize: Int, data: MLCTensorData) { self.init() }
  public convenience init(width: Int, height: Int, featureChannelCount: Int, batchSize: Int, data: MLCTensorData, dataType: MLCDataType) { self.init() }
  public convenience init(width: Int, height: Int, featureChannelCount: Int, batchSize: Int, fillWithData: Float, dataType: MLCDataType) { self.init() }
  public convenience init(width: Int, height: Int, featureChannelCount: Int, batchSize: Int, randomInitializerType: MLCRandomInitializerType) { self.init() }
  public convenience init(sequenceLength: Int, featureChannelCount: Int, batchSize: Int) { self.init() }
  public convenience init(sequenceLength: Int, featureChannelCount: Int, batchSize: Int, data: MLCTensorData? = nil) { self.init() }
  public convenience init?(sequenceLengths: [Int], sortedSequences: Bool, featureChannelCount: Int, batchSize: Int, data: MLCTensorData? = nil) { self.init() }
  public convenience init(sequenceLength: Int, featureChannelCount: Int, batchSize: Int, randomInitializerType: MLCRandomInitializerType) { self.init() }
  public convenience init?(sequenceLengths: [Int], sortedSequences: Bool, featureChannelCount: Int, batchSize: Int, randomInitializerType: MLCRandomInitializerType) { self.init() }
  open func quantized(to: MLCDataType, scale: Float, bias: Int) -> MLCTensor? { nil }
  open func quantized(to: MLCDataType, scale: MLCTensor, bias: MLCTensor, axis: Int) -> MLCTensor? { nil }
  open func dequantized(to: MLCDataType, scale: MLCTensor, zeroPoint: MLCTensor) -> MLCTensor? { nil }
  open func dequantized(to: MLCDataType, scale: MLCTensor, bias: MLCTensor, axis: Int) -> MLCTensor? { nil }
  open func synchronizeData() -> Bool { false }
  open func synchronizeOptimizerData() -> Bool { false }
  open func copyDataFromDeviceMemory(toBytes: UnsafeMutableRawPointer, length: Int, synchronizeWithDevice: Bool) -> Bool { false }
  open func bindAndWriteData(_ a: MLCTensorData, to: MLCDevice) -> Bool { false }
  open func bindOptimizerData(_ a: [MLCTensorData], deviceData: [MLCTensorOptimizerDeviceData]? = nil) -> Bool { false }
}
open class MLCTensorDescriptor: NSObject, @unchecked Sendable {
  public static var maxTensorDimensions: Int { 0 }
  open var dataType: MLCDataType = .float16
  open var dimensionCount: Int = 0
  open var shape: [Int] = []
  open var stride: [Int] = []
  open var tensorAllocationSizeInBytes: Int = 0
  open var sequenceLengths: [Int]? = nil
  open var sortedSequences: Bool = false
  open var batchSizePerSequenceStep: [Int]? = nil
  public convenience init?(shape: [Int], dataType: MLCDataType) { self.init(); self.shape = shape; self.dataType = dataType }
  public convenience init?(shape: [Int], sequenceLengths: [Int], sortedSequences: Bool, dataType: MLCDataType) { self.init(); self.shape = shape; self.sequenceLengths = sequenceLengths; self.sortedSequences = sortedSequences; self.dataType = dataType }
  public convenience init?(width: Int, height: Int, featureChannelCount: Int, batchSize: Int) { self.init() }
  public convenience init?(width: Int, height: Int, featureChannelCount: Int, batchSize: Int, dataType: MLCDataType) { self.init(); self.dataType = dataType }
  public convenience init?(convolutionWeightsWithInputFeatureChannelCount: Int, outputFeatureChannelCount: Int, dataType: MLCDataType) { self.init(); self.dataType = dataType }
  public convenience init?(convolutionWeightsWithWidth: Int, height: Int, inputFeatureChannelCount: Int, outputFeatureChannelCount: Int, dataType: MLCDataType) { self.init(); self.dataType = dataType }
  public convenience init?(convolutionBiasesWithFeatureChannelCount: Int, dataType: MLCDataType) { self.init(); self.dataType = dataType }
}
public enum MLCDataType: Int32, Sendable {
  case float16
  case float32
  case boolean
  case int8
  case int32
  case int64
  case uint8
}
open class MLCTensorData: NSObject, @unchecked Sendable {
  private var _bytes: UnsafeMutableRawPointer?; open var bytes: UnsafeMutableRawPointer { get { _bytes ?? _missing() } set { _bytes = newValue } }
  open var length: Int = 0
  public convenience init(bytesNoCopy: UnsafeMutableRawPointer, length: Int) { self.init(); self.length = length }
  public convenience init(bytesNoCopy: UnsafeMutableRawPointer, length: Int, deallocator: @escaping (UnsafeMutableRawPointer, Int) -> Void) { self.init(); self.length = length }
  public convenience init(immutableBytesNoCopy: UnsafeRawPointer, length: Int) { self.init(); self.length = length }
}
public enum MLCRandomInitializerType: Int32, Sendable {
  case uniform
  case glorotUniform
  case xavier
}
open class MLCTensorOptimizerDeviceData: NSObject, @unchecked Sendable {
}
open class MLCPlatform: NSObject, @unchecked Sendable {
  public static func getRNGseed() -> NSNumber? { nil }
  public static func setRNGSeedTo(_ a: NSNumber) {  }
}
open class MLCActivationLayer: MLCLayer, @unchecked Sendable {
  public static let absolute: MLCActivationLayer = MLCActivationLayer()
  public static let celu: MLCActivationLayer = MLCActivationLayer()
  public static let elu: MLCActivationLayer = MLCActivationLayer()
  public static let gelu: MLCActivationLayer = MLCActivationLayer()
  public static let hardShrink: MLCActivationLayer = MLCActivationLayer()
  public static let hardSigmoid: MLCActivationLayer = MLCActivationLayer()
  public static let hardSwish: MLCActivationLayer = MLCActivationLayer()
  public static let leakyReLU: MLCActivationLayer = MLCActivationLayer()
  public static let logSigmoid: MLCActivationLayer = MLCActivationLayer()
  public static let relu: MLCActivationLayer = MLCActivationLayer()
  public static let relu6: MLCActivationLayer = MLCActivationLayer()
  public static let selu: MLCActivationLayer = MLCActivationLayer()
  public static let sigmoid: MLCActivationLayer = MLCActivationLayer()
  public static let softPlus: MLCActivationLayer = MLCActivationLayer()
  public static let softShrink: MLCActivationLayer = MLCActivationLayer()
  public static let softSign: MLCActivationLayer = MLCActivationLayer()
  public static let tanh: MLCActivationLayer = MLCActivationLayer()
  public static let tanhShrink: MLCActivationLayer = MLCActivationLayer()
  private var _descriptor: MLCActivationDescriptor?; open var descriptor: MLCActivationDescriptor { get { if let it = _descriptor { return it }; let it: MLCActivationDescriptor = MLCActivationDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  public convenience init(descriptor: MLCActivationDescriptor) { self.init(); self.descriptor = descriptor }
  public static func celu(a: Float) -> Self { _missing("celu") }
  public static func clamp(min: Float, max: Float) -> Self { _missing("clamp") }
  public static func elu(a: Float) -> Self { _missing("elu") }
  public static func hardShrink(a: Float) -> Self { _missing("hardShrink") }
  public static func leakyReLU(negativeSlope: Float) -> Self { _missing("leakyReLU") }
  public static func linear(scale: Float, bias: Float) -> Self { _missing("linear") }
  public static func relun(a: Float, b: Float) -> Self { _missing("relun") }
  public static func softPlus(beta: Float) -> Self { _missing("softPlus") }
  public static func softShrink(a: Float) -> Self { _missing("softShrink") }
  public static func threshold(_ a: Float, replacement: Float) -> Self { _missing("threshold") }
}
open class MLCActivationDescriptor: NSObject, @unchecked Sendable {
  open var activationType: MLCActivationType = .none
  open var a: Float = 0
  open var b: Float = 0
  open var c: Float = 0
  public convenience init?(type: MLCActivationType) { self.init() }
  public convenience init?(type: MLCActivationType, a: Float) { self.init(); self.a = a }
  public convenience init?(type: MLCActivationType, a: Float, b: Float) { self.init(); self.a = a; self.b = b }
  public convenience init?(type: MLCActivationType, a: Float, b: Float, c: Float) { self.init(); self.a = a; self.b = b; self.c = c }
}
public enum MLCActivationType: Int32, Sendable {
  case absolute
  case celu
  case clamp
  case elu
  case gelu
  case hardShrink
  case hardSigmoid
  case hardSwish
  case linear
  case logSigmoid
  case none
  case relu
  case relun
  case selu
  case sigmoid
  case softPlus
  case softShrink
  case softSign
  case tanh
  case tanhShrink
  case threshold
}
open class MLCMultiheadAttentionLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCMultiheadAttentionDescriptor?; open var descriptor: MLCMultiheadAttentionDescriptor { get { if let it = _descriptor { return it }; let it: MLCMultiheadAttentionDescriptor = MLCMultiheadAttentionDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var weights: [MLCTensor] = []
  open var biases: [MLCTensor]? = nil
  open var attentionBiases: [MLCTensor]? = nil
  open var weightsParameters: [MLCTensorParameter] = []
  open var biasesParameters: [MLCTensorParameter]? = nil
  public convenience init?(descriptor: MLCMultiheadAttentionDescriptor, weights: [MLCTensor], biases: [MLCTensor]? = nil, attentionBiases: [MLCTensor]? = nil) { self.init(); self.descriptor = descriptor; self.weights = weights; self.biases = biases; self.attentionBiases = attentionBiases }
}
open class MLCMultiheadAttentionDescriptor: NSObject, @unchecked Sendable {
  open var modelDimension: Int = 0
  open var keyDimension: Int = 0
  open var valueDimension: Int = 0
  open var headCount: Int = 0
  open var dropout: Float = 0
  open var hasBiases: Bool = false
  open var hasAttentionBiases: Bool = false
  open var addsZeroAttention: Bool = false
  public convenience init(modelDimension: Int, headCount: Int) { self.init(); self.modelDimension = modelDimension; self.headCount = headCount }
  public convenience init?(modelDimension: Int, keyDimension: Int, valueDimension: Int, headCount: Int, dropout: Float, hasBiases: Bool, hasAttentionBiases: Bool, addsZeroAttention: Bool) { self.init(); self.modelDimension = modelDimension; self.keyDimension = keyDimension; self.valueDimension = valueDimension; self.headCount = headCount; self.dropout = dropout; self.hasBiases = hasBiases; self.hasAttentionBiases = hasAttentionBiases; self.addsZeroAttention = addsZeroAttention }
}
open class MLCSoftmaxLayer: MLCLayer, @unchecked Sendable {
  open var operation: MLCSoftmaxOperation = .softmax
  open var dimension: Int = 0
  public convenience init(operation: MLCSoftmaxOperation) { self.init(); self.operation = operation }
  public convenience init(operation: MLCSoftmaxOperation, dimension: Int) { self.init(); self.operation = operation; self.dimension = dimension }
}
public enum MLCSoftmaxOperation: Int32, Sendable {
  case softmax
  case logSoftmax
}
open class MLCArithmeticLayer: MLCLayer, @unchecked Sendable {
  open var operation: MLCArithmeticOperation = .add
  public convenience init(operation: MLCArithmeticOperation) { self.init(); self.operation = operation }
}
public enum MLCArithmeticOperation: Int32, Sendable {
  case add
  case subtract
  case multiply
  case multiplyNoNaN
  case divide
  case divideNoNaN
  case min
  case max
  case floor
  case round
  case ceil
  case sin
  case cos
  case tan
  case asin
  case acos
  case atan
  case sinh
  case cosh
  case tanh
  case asinh
  case acosh
  case atanh
  case sqrt
  case rsqrt
  case pow
  case exp
  case exp2
  case log
  case log2
}
open class MLCReductionLayer: MLCLayer, @unchecked Sendable {
  open var reductionType: MLCReductionType = .none
  open var dimension: Int = 0
  open var dimensions: [Int] = []
  public convenience init?(reductionType: MLCReductionType, dimension: Int) { self.init(); self.reductionType = reductionType; self.dimension = dimension }
  public convenience init?(reductionType: MLCReductionType, dimensions: [Int]) { self.init(); self.reductionType = reductionType; self.dimensions = dimensions }
}
public enum MLCReductionType: Int32, Sendable {
  case all
  case `any`
  case argMax
  case argMin
  case max
  case mean
  case min
  case none
  case sum
  case l1Norm
}
open class MLCMatMulLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCMatMulDescriptor?; open var descriptor: MLCMatMulDescriptor { get { if let it = _descriptor { return it }; let it: MLCMatMulDescriptor = MLCMatMulDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  public convenience init?(descriptor: MLCMatMulDescriptor) { self.init(); self.descriptor = descriptor }
}
open class MLCMatMulDescriptor: NSObject, @unchecked Sendable {
  open var alpha: Float = 0
  open var transposesX: Bool = false
  open var transposesY: Bool = false
  public convenience init?(alpha: Float, transposesX: Bool, transposesY: Bool) { self.init(); self.alpha = alpha; self.transposesX = transposesX; self.transposesY = transposesY }
}
open class MLCFullyConnectedLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCConvolutionDescriptor?; open var descriptor: MLCConvolutionDescriptor { get { if let it = _descriptor { return it }; let it: MLCConvolutionDescriptor = MLCConvolutionDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  private var _weights: MLCTensor?; open var weights: MLCTensor { get { if let it = _weights { return it }; let it: MLCTensor = MLCTensor(); _weights = it; return it } set { _weights = newValue } }
  open var biases: MLCTensor? = nil
  open var biasesParameter: MLCTensorParameter? = nil
  private var _weightsParameter: MLCTensorParameter?; open var weightsParameter: MLCTensorParameter { get { if let it = _weightsParameter { return it }; let it: MLCTensorParameter = MLCTensorParameter(); _weightsParameter = it; return it } set { _weightsParameter = newValue } }
  public convenience init?(weights: MLCTensor, biases: MLCTensor? = nil, descriptor: MLCConvolutionDescriptor) { self.init(); self.weights = weights; self.biases = biases; self.descriptor = descriptor }
}
open class MLCConvolutionDescriptor: NSObject, @unchecked Sendable {
  open var convolutionType: MLCConvolutionType = .standard
  private var _kernelSizes: (height: Int, width: Int)?; open var kernelSizes: (height: Int, width: Int) { get { _kernelSizes ?? _missing() } set { _kernelSizes = newValue } }
  open var inputFeatureChannelCount: Int = 0
  open var outputFeatureChannelCount: Int = 0
  private var _strides: (y: Int, x: Int)?; open var strides: (y: Int, x: Int) { get { _strides ?? _missing() } set { _strides = newValue } }
  private var _dilationRates: (y: Int, x: Int)?; open var dilationRates: (y: Int, x: Int) { get { _dilationRates ?? _missing() } set { _dilationRates = newValue } }
  open var groupCount: Int = 0
  open var paddingPolicy: MLCPaddingPolicy = .same
  open var isConvolutionTranspose: Bool = false
  open var usesDepthwiseConvolution: Bool = false
  public convenience init(type: MLCConvolutionType, kernelSizes: (height: Int, width: Int), inputFeatureChannelCount: Int, outputFeatureChannelCount: Int, groupCount: Int, strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int), paddingPolicy: MLCPaddingPolicy) { self.init(); self.kernelSizes = kernelSizes; self.inputFeatureChannelCount = inputFeatureChannelCount; self.outputFeatureChannelCount = outputFeatureChannelCount; self.groupCount = groupCount; self.strides = strides; self.dilationRates = dilationRates; self.paddingPolicy = paddingPolicy }
  public convenience init(transposeWithKernelWidth: Int, kernelHeight: Int, inputFeatureChannelCount: Int, outputFeatureChannelCount: Int) { self.init(); self.inputFeatureChannelCount = inputFeatureChannelCount; self.outputFeatureChannelCount = outputFeatureChannelCount }
  public convenience init(depthwiseWithKernelWidth: Int, kernelHeight: Int, inputFeatureChannelCount: Int, channelMultiplier: Int) { self.init(); self.inputFeatureChannelCount = inputFeatureChannelCount }
}
public enum MLCConvolutionType: Int32, Sendable {
  case standard
  case depthwise
  case transposed
}
open class MLCGramMatrixLayer: MLCLayer, @unchecked Sendable {
  open var scale: Float = 0
  public convenience init(scale: Float) { self.init(); self.scale = scale }
}
open class MLCComparisonLayer: MLCLayer, @unchecked Sendable {
  open var operation: MLCComparisonOperation = .equal
  public convenience init(operation: MLCComparisonOperation) { self.init(); self.operation = operation }
}
public enum MLCComparisonOperation: Int32, Sendable {
  case equal
  case greater
  case greaterOrEqual
  case less
  case lessOrEqual
  case logicalAND
  case logicalNAND
  case logicalNOR
  case logicalNOT
  case logicalOR
  case logicalXOR
  case notEqual
}
open class MLCTransposeLayer: MLCLayer, @unchecked Sendable {
  open var dimensions: [Int] = []
  public convenience init?(dimensions: [Int]) { self.init(); self.dimensions = dimensions }
}
open class MLCConcatenationLayer: MLCLayer, @unchecked Sendable {
  open var dimension: Int = 0
  public convenience init(dimension: Int) { self.init(); self.dimension = dimension }
}
open class MLCReshapeLayer: MLCLayer, @unchecked Sendable {
  open var shape: [Int] = []
  public convenience init?(shape: [Int]) { self.init(); self.shape = shape }
}
open class MLCSliceLayer: MLCLayer, @unchecked Sendable {
  open var start: [Int] = []
  open var end: [Int] = []
  open var stride: [Int]? = nil
  public convenience init?(start: [Int], end: [Int], stride: [Int]? = nil) { self.init(); self.start = start; self.end = end; self.stride = stride }
}
open class MLCSplitLayer: MLCLayer, @unchecked Sendable {
  open var dimension: Int = 0
  open var splitCount: Int = 0
  open var splitSectionLengths: [Int]? = nil
  public convenience init(splitCount: Int, dimension: Int) { self.init(); self.splitCount = splitCount; self.dimension = dimension }
  public convenience init(splitSectionLengths: [Int], dimension: Int) { self.init(); self.splitSectionLengths = splitSectionLengths; self.dimension = dimension }
}
open class MLCPaddingLayer: MLCLayer, @unchecked Sendable {
  open var paddingType: MLCPaddingType = .zero
  open var paddingLeft: Int = 0
  open var paddingRight: Int = 0
  open var paddingTop: Int = 0
  open var paddingBottom: Int = 0
  open var constantValue: Float = 0
  public convenience init(reflectionPadding: [Int]) { self.init() }
  public convenience init(symmetricPadding: [Int]) { self.init() }
  public convenience init(zeroPadding: [Int]) { self.init() }
  public convenience init(constantPadding: [Int], constantValue: Float) { self.init(); self.constantValue = constantValue }
}
open class MLCScatterLayer: MLCLayer, @unchecked Sendable {
  open var dimension: Int = 0
  open var reductionType: MLCReductionType = .none
  public convenience init?(dimension: Int, reductionType: MLCReductionType) { self.init(); self.dimension = dimension; self.reductionType = reductionType }
}
open class MLCSelectionLayer: MLCLayer, @unchecked Sendable {
}
open class MLCGatherLayer: MLCLayer, @unchecked Sendable {
  open var dimension: Int = 0
  public convenience init(dimension: Int) { self.init(); self.dimension = dimension }
}
open class MLCLayerNormalizationLayer: MLCLayer, @unchecked Sendable {
  open var normalizedShape: [Int] = []
  open var beta: MLCTensor? = nil
  open var gamma: MLCTensor? = nil
  open var varianceEpsilon: Float = 0
  open var betaParameter: MLCTensorParameter? = nil
  open var gammaParameter: MLCTensorParameter? = nil
  public convenience init?(normalizedShape: [Int], beta: MLCTensor, gamma: MLCTensor, varianceEpsilon: Float) { self.init(); self.normalizedShape = normalizedShape; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon }
  public convenience init?(normalizedShape: [Int], beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float) { self.init(); self.normalizedShape = normalizedShape; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon }
}
open class MLCBatchNormalizationLayer: MLCLayer, @unchecked Sendable {
  open var featureChannelCount: Int = 0
  private var _mean: MLCTensor?; open var mean: MLCTensor { get { if let it = _mean { return it }; let it: MLCTensor = MLCTensor(); _mean = it; return it } set { _mean = newValue } }
  private var _variance: MLCTensor?; open var variance: MLCTensor { get { if let it = _variance { return it }; let it: MLCTensor = MLCTensor(); _variance = it; return it } set { _variance = newValue } }
  open var beta: MLCTensor? = nil
  open var gamma: MLCTensor? = nil
  open var varianceEpsilon: Float = 0
  open var momentum: Float = 0
  open var betaParameter: MLCTensorParameter? = nil
  open var gammaParameter: MLCTensorParameter? = nil
  public convenience init?(featureChannelCount: Int, mean: MLCTensor, variance: MLCTensor, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.mean = mean; self.variance = variance; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon }
  public convenience init?(featureChannelCount: Int, mean: MLCTensor, variance: MLCTensor, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float, momentum: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.mean = mean; self.variance = variance; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon; self.momentum = momentum }
}
open class MLCGroupNormalizationLayer: MLCLayer, @unchecked Sendable {
  open var featureChannelCount: Int = 0
  open var groupCount: Int = 0
  open var beta: MLCTensor? = nil
  open var gamma: MLCTensor? = nil
  open var varianceEpsilon: Float = 0
  open var betaParameter: MLCTensorParameter? = nil
  open var gammaParameter: MLCTensorParameter? = nil
  public convenience init?(featureChannelCount: Int, groupCount: Int, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.groupCount = groupCount; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon }
}
open class MLCInstanceNormalizationLayer: MLCLayer, @unchecked Sendable {
  open var beta: MLCTensor? = nil
  open var betaParameter: MLCTensorParameter? = nil
  open var featureChannelCount: Int = 0
  open var gamma: MLCTensor? = nil
  open var gammaParameter: MLCTensorParameter? = nil
  open var mean: MLCTensor? = nil
  open var momentum: Float = 0
  open var variance: MLCTensor? = nil
  open var varianceEpsilon: Float = 0
  public convenience init?(featureChannelCount: Int, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon }
  public convenience init?(featureChannelCount: Int, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float, momentum: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon; self.momentum = momentum }
  public convenience init?(featureChannelCount: Int, mean: MLCTensor, variance: MLCTensor, beta: MLCTensor? = nil, gamma: MLCTensor? = nil, varianceEpsilon: Float, momentum: Float) { self.init(); self.featureChannelCount = featureChannelCount; self.mean = mean; self.variance = variance; self.beta = beta; self.gamma = gamma; self.varianceEpsilon = varianceEpsilon; self.momentum = momentum }
}
open class MLCDropoutLayer: MLCLayer, @unchecked Sendable {
  open var rate: Float = 0
  open var seed: Int = 0
  public convenience init(rate: Float, seed: Int) { self.init(); self.rate = rate; self.seed = seed }
}
open class MLCConvolutionLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCConvolutionDescriptor?; open var descriptor: MLCConvolutionDescriptor { get { if let it = _descriptor { return it }; let it: MLCConvolutionDescriptor = MLCConvolutionDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  private var _weights: MLCTensor?; open var weights: MLCTensor { get { if let it = _weights { return it }; let it: MLCTensor = MLCTensor(); _weights = it; return it } set { _weights = newValue } }
  open var biases: MLCTensor? = nil
  private var _weightsParameter: MLCTensorParameter?; open var weightsParameter: MLCTensorParameter { get { if let it = _weightsParameter { return it }; let it: MLCTensorParameter = MLCTensorParameter(); _weightsParameter = it; return it } set { _weightsParameter = newValue } }
  open var biasesParameter: MLCTensorParameter? = nil
  public convenience init?(weights: MLCTensor, biases: MLCTensor? = nil, descriptor: MLCConvolutionDescriptor) { self.init(); self.weights = weights; self.biases = biases; self.descriptor = descriptor }
}
open class MLCLSTMLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCLSTMDescriptor?; open var descriptor: MLCLSTMDescriptor { get { if let it = _descriptor { return it }; let it: MLCLSTMDescriptor = MLCLSTMDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var gateActivations: [MLCActivationDescriptor] = []
  private var _outputResultActivation: MLCActivationDescriptor?; open var outputResultActivation: MLCActivationDescriptor { get { if let it = _outputResultActivation { return it }; let it: MLCActivationDescriptor = MLCActivationDescriptor(); _outputResultActivation = it; return it } set { _outputResultActivation = newValue } }
  open var inputWeights: [MLCTensor] = []
  open var hiddenWeights: [MLCTensor] = []
  open var peepholeWeights: [MLCTensor]? = nil
  open var biases: [MLCTensor]? = nil
  open var inputWeightsParameters: [MLCTensorParameter] = []
  open var hiddenWeightsParameters: [MLCTensorParameter] = []
  open var peepholeWeightsParameters: [MLCTensorParameter]? = nil
  open var biasesParameters: [MLCTensorParameter]? = nil
  public convenience init?(descriptor: MLCLSTMDescriptor, inputWeights: [MLCTensor], hiddenWeights: [MLCTensor], biases: [MLCTensor]? = nil) { self.init(); self.descriptor = descriptor; self.inputWeights = inputWeights; self.hiddenWeights = hiddenWeights; self.biases = biases }
  public convenience init?(descriptor: MLCLSTMDescriptor, inputWeights: [MLCTensor], hiddenWeights: [MLCTensor], peepholeWeights: [MLCTensor]? = nil, biases: [MLCTensor]? = nil) { self.init(); self.descriptor = descriptor; self.inputWeights = inputWeights; self.hiddenWeights = hiddenWeights; self.peepholeWeights = peepholeWeights; self.biases = biases }
  public convenience init?(descriptor: MLCLSTMDescriptor, inputWeights: [MLCTensor], hiddenWeights: [MLCTensor], peepholeWeights: [MLCTensor]? = nil, biases: [MLCTensor]? = nil, gateActivations: [MLCActivationDescriptor], outputResultActivation: MLCActivationDescriptor) { self.init(); self.descriptor = descriptor; self.inputWeights = inputWeights; self.hiddenWeights = hiddenWeights; self.peepholeWeights = peepholeWeights; self.biases = biases; self.gateActivations = gateActivations; self.outputResultActivation = outputResultActivation }
}
open class MLCLSTMDescriptor: NSObject, @unchecked Sendable {
  open var batchFirst: Bool = false
  open var dropout: Float = 0
  open var hiddenSize: Int = 0
  open var inputSize: Int = 0
  open var isBidirectional: Bool = false
  open var layerCount: Int = 0
  open var resultMode: MLCLSTMResultMode = .output
  open var returnsSequences: Bool = false
  open var usesBiases: Bool = false
  public convenience init(inputSize: Int, hiddenSize: Int, layerCount: Int) { self.init(); self.inputSize = inputSize; self.hiddenSize = hiddenSize; self.layerCount = layerCount }
  public convenience init(inputSize: Int, hiddenSize: Int, layerCount: Int, usesBiases: Bool, isBidirectional: Bool, dropout: Float) { self.init(); self.inputSize = inputSize; self.hiddenSize = hiddenSize; self.layerCount = layerCount; self.usesBiases = usesBiases; self.isBidirectional = isBidirectional; self.dropout = dropout }
  public convenience init(inputSize: Int, hiddenSize: Int, layerCount: Int, usesBiases: Bool, batchFirst: Bool, isBidirectional: Bool, dropout: Float) { self.init(); self.inputSize = inputSize; self.hiddenSize = hiddenSize; self.layerCount = layerCount; self.usesBiases = usesBiases; self.batchFirst = batchFirst; self.isBidirectional = isBidirectional; self.dropout = dropout }
  public convenience init(inputSize: Int, hiddenSize: Int, layerCount: Int, usesBiases: Bool, batchFirst: Bool, isBidirectional: Bool, returnsSequences: Bool, dropout: Float) { self.init(); self.inputSize = inputSize; self.hiddenSize = hiddenSize; self.layerCount = layerCount; self.usesBiases = usesBiases; self.batchFirst = batchFirst; self.isBidirectional = isBidirectional; self.returnsSequences = returnsSequences; self.dropout = dropout }
  public convenience init(inputSize: Int, hiddenSize: Int, layerCount: Int, usesBiases: Bool, batchFirst: Bool, isBidirectional: Bool, returnsSequences: Bool, dropout: Float, resultMode: MLCLSTMResultMode) { self.init(); self.inputSize = inputSize; self.hiddenSize = hiddenSize; self.layerCount = layerCount; self.usesBiases = usesBiases; self.batchFirst = batchFirst; self.isBidirectional = isBidirectional; self.returnsSequences = returnsSequences; self.dropout = dropout; self.resultMode = resultMode }
}
public enum MLCLSTMResultMode: UInt64, Sendable {
  case output
  case outputAndStates
}
open class MLCPoolingLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCPoolingDescriptor?; open var descriptor: MLCPoolingDescriptor { get { if let it = _descriptor { return it }; let it: MLCPoolingDescriptor = MLCPoolingDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  public convenience init(descriptor: MLCPoolingDescriptor) { self.init(); self.descriptor = descriptor }
}
open class MLCPoolingDescriptor: NSObject, @unchecked Sendable {
  open var poolingType: MLCPoolingType = .max
  private var _kernelSizes: (height: Int, width: Int)?; open var kernelSizes: (height: Int, width: Int) { get { _kernelSizes ?? _missing() } set { _kernelSizes = newValue } }
  private var _strides: (y: Int, x: Int)?; open var strides: (y: Int, x: Int) { get { _strides ?? _missing() } set { _strides = newValue } }
  private var _dilationRates: (y: Int, x: Int)?; open var dilationRates: (y: Int, x: Int) { get { _dilationRates ?? _missing() } set { _dilationRates = newValue } }
  open var paddingPolicy: MLCPaddingPolicy = .same
  public convenience init(type: MLCPoolingType, kernelSizes: (height: Int, width: Int), strides: (y: Int, x: Int), dilationRates: (y: Int, x: Int), paddingPolicy: MLCPaddingPolicy) { self.init(); self.kernelSizes = kernelSizes; self.strides = strides; self.dilationRates = dilationRates; self.paddingPolicy = paddingPolicy }
}
public enum MLCPoolingType: Sendable {
  case max
  case average(countIncludesPadding: Bool)
  case l2Norm
}
open class MLCUpsampleLayer: MLCLayer, @unchecked Sendable {
  open var shape: [Int] = []
  open var sampleMode: MLCSampleMode = .nearest
  open var alignsCorners: Bool = false
  public convenience init?(shape: [Int]) { self.init(); self.shape = shape }
  public convenience init?(shape: [Int], sampleMode: MLCSampleMode, alignsCorners: Bool) { self.init(); self.shape = shape; self.sampleMode = sampleMode; self.alignsCorners = alignsCorners }
}
public enum MLCSampleMode: Int32, Sendable {
  case nearest
  case linear
}
open class MLCEmbeddingLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCEmbeddingDescriptor?; open var descriptor: MLCEmbeddingDescriptor { get { if let it = _descriptor { return it }; let it: MLCEmbeddingDescriptor = MLCEmbeddingDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  private var _weights: MLCTensor?; open var weights: MLCTensor { get { if let it = _weights { return it }; let it: MLCTensor = MLCTensor(); _weights = it; return it } set { _weights = newValue } }
  private var _weightsParameter: MLCTensorParameter?; open var weightsParameter: MLCTensorParameter { get { if let it = _weightsParameter { return it }; let it: MLCTensorParameter = MLCTensorParameter(); _weightsParameter = it; return it } set { _weightsParameter = newValue } }
  public convenience init(descriptor: MLCEmbeddingDescriptor, weights: MLCTensor) { self.init(); self.descriptor = descriptor; self.weights = weights }
}
open class MLCEmbeddingDescriptor: NSObject, @unchecked Sendable {
  open var embeddingCount: Int = 0
  open var embeddingDimension: Int = 0
  open var paddingIndex: Int? = nil
  open var maximumNorm: Float? = nil
  open var pNorm: Float? = nil
  open var scalesGradientByFrequency: Bool = false
  public convenience init?(embeddingCount: Int, embeddingDimension: Int) { self.init(); self.embeddingCount = embeddingCount; self.embeddingDimension = embeddingDimension }
  public convenience init?(embeddingCount: Int, embeddingDimension: Int, paddingIndex: Int? = nil, maximumNorm: Float? = nil, pNorm: Float? = nil, scalesGradientByFrequency: Bool) { self.init(); self.embeddingCount = embeddingCount; self.embeddingDimension = embeddingDimension; self.paddingIndex = paddingIndex; self.maximumNorm = maximumNorm; self.pNorm = pNorm; self.scalesGradientByFrequency = scalesGradientByFrequency }
}
open class MLCLossLayer: MLCLayer, @unchecked Sendable {
  private var _descriptor: MLCLossDescriptor?; open var descriptor: MLCLossDescriptor { get { if let it = _descriptor { return it }; let it: MLCLossDescriptor = MLCLossDescriptor(); _descriptor = it; return it } set { _descriptor = newValue } }
  open var weights: MLCTensor? = nil
  public convenience init(descriptor: MLCLossDescriptor) { self.init(); self.descriptor = descriptor }
  public convenience init(descriptor: MLCLossDescriptor, weights: MLCTensor) { self.init(); self.descriptor = descriptor; self.weights = weights }
  public static func softmaxCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, classCount: Int, weight: Float) -> Self { _missing("softmaxCrossEntropy") }
  public static func categoricalCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, classCount: Int, weight: Float) -> Self { _missing("categoricalCrossEntropy") }
  public static func sigmoidCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, weight: Float) -> Self { _missing("sigmoidCrossEntropy") }
  public static func log(reductionType: MLCReductionType, epsilon: Float, weight: Float) -> Self { _missing("log") }
  public static func huberLoss(reductionType: MLCReductionType, delta: Float, weight: Float) -> Self { _missing("huberLoss") }
  public static func meanAbsoluteError(reductionType: MLCReductionType, weight: Float) -> Self { _missing("meanAbsoluteError") }
  public static func meanSquaredError(reductionType: MLCReductionType, weight: Float) -> Self { _missing("meanSquaredError") }
  public static func hingeLoss(reductionType: MLCReductionType, weight: Float) -> Self { _missing("hingeLoss") }
  public static func cosineDistance(reductionType: MLCReductionType, weight: Float) -> Self { _missing("cosineDistance") }
  public static func softmaxCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, classCount: Int, weights: MLCTensor? = nil) -> Self { _missing("softmaxCrossEntropy") }
  public static func categoricalCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, classCount: Int, weights: MLCTensor? = nil) -> Self { _missing("categoricalCrossEntropy") }
  public static func sigmoidCrossEntropy(reductionType: MLCReductionType, labelSmoothing: Float, weights: MLCTensor? = nil) -> Self { _missing("sigmoidCrossEntropy") }
  public static func log(reductionType: MLCReductionType, epsilon: Float, weights: MLCTensor? = nil) -> Self { _missing("log") }
  public static func huberLoss(reductionType: MLCReductionType, delta: Float, weights: MLCTensor? = nil) -> Self { _missing("huberLoss") }
  public static func meanAbsoluteError(reductionType: MLCReductionType, weights: MLCTensor? = nil) -> Self { _missing("meanAbsoluteError") }
  public static func meanSquaredError(reductionType: MLCReductionType, weights: MLCTensor? = nil) -> Self { _missing("meanSquaredError") }
  public static func hingeLoss(reductionType: MLCReductionType, weights: MLCTensor? = nil) -> Self { _missing("hingeLoss") }
  public static func cosineDistance(reductionType: MLCReductionType, weights: MLCTensor? = nil) -> Self { _missing("cosineDistance") }
}
open class MLCLossDescriptor: NSObject, @unchecked Sendable {
  open var lossType: MLCLossType = .categoricalCrossEntropy
  open var reductionType: MLCReductionType = .none
  open var weight: Float = 0
  open var labelSmoothing: Float = 0
  open var classCount: Int = 0
  open var epsilon: Float = 0
  open var delta: Float = 0
  public convenience init(type: MLCLossType, reductionType: MLCReductionType) { self.init(); self.reductionType = reductionType }
  public convenience init(type: MLCLossType, reductionType: MLCReductionType, weight: Float) { self.init(); self.reductionType = reductionType; self.weight = weight }
  public convenience init(type: MLCLossType, reductionType: MLCReductionType, weight: Float, labelSmoothing: Float, classCount: Int) { self.init(); self.reductionType = reductionType; self.weight = weight; self.labelSmoothing = labelSmoothing; self.classCount = classCount }
  public convenience init(type: MLCLossType, reductionType: MLCReductionType, weight: Float, labelSmoothing: Float, classCount: Int, epsilon: Float, delta: Float) { self.init(); self.reductionType = reductionType; self.weight = weight; self.labelSmoothing = labelSmoothing; self.classCount = classCount; self.epsilon = epsilon; self.delta = delta }
}
public enum MLCLossType: Int32, Sendable {
  case categoricalCrossEntropy
  case cosineDistance
  case hinge
  case huber
  case log
  case meanAbsoluteError
  case meanSquaredError
  case sigmoidCrossEntropy
  case softmaxCrossEntropy
}
open class MLCYOLOLossLayer: MLCLossLayer, @unchecked Sendable {
  private var _yoloLossDescriptor: MLCYOLOLossDescriptor?; open var yoloLossDescriptor: MLCYOLOLossDescriptor { get { if let it = _yoloLossDescriptor { return it }; let it: MLCYOLOLossDescriptor = MLCYOLOLossDescriptor(); _yoloLossDescriptor = it; return it } set { _yoloLossDescriptor = newValue } }
  public convenience init(descriptor: MLCYOLOLossDescriptor) { self.init() }
}
open class MLCYOLOLossDescriptor: NSObject, @unchecked Sendable {
  open var anchorBoxCount: Int = 0
  open var anchorBoxes: Data = Data()
  open var maximumIOUForObjectAbsence: Float = 0
  open var minimumIOUForObjectPresence: Float = 0
  open var scaleClassLoss: Float = 0
  open var scaleObjectConfidenceLoss: Float = 0
  open var scaleNoObjectConfidenceLoss: Float = 0
  open var scaleSpatialPositionLoss: Float = 0
  open var scaleSpatialSizeLoss: Float = 0
  open var shouldRescore: Bool = false
  public convenience init(anchorBoxes: Data, anchorBoxCount: Int) { self.init(); self.anchorBoxes = anchorBoxes; self.anchorBoxCount = anchorBoxCount }
}
open class MLCLayer: NSObject, @unchecked Sendable {
  open var layerID: Int = 0
  open var label: String = ""
  open var isDebuggingEnabled: Bool = false
  open var deviceType: MLCDeviceType = .`any`
  public static func supportsDataType(_ a: MLCDataType, on: MLCDevice) -> Bool { false }
}
public enum MLCPaddingPolicy: Sendable {
  case same
  case valid
  case sized(y: Int, x: Int)
}
public enum MLCPaddingType: Int32, Sendable {
  case zero
  case reflect
  case symmetric
  case constant
}
open class MLCDevice: NSObject, @unchecked Sendable {
  open var type: MLCDeviceType = .`any`
  open var actualDeviceType: MLCDeviceType = .`any`
  open var gpuDevices: [any MTLDevice] = []
  public convenience init?(type: MLCDeviceType) { self.init(); self.type = type }
  public convenience init?(type: MLCDeviceType, selectsMultipleComputeDevices: Bool) { self.init(); self.type = type }
  public convenience init?(gpuDevices: [any MTLDevice]) { self.init(); self.gpuDevices = gpuDevices }
  public convenience init?(GPUDevices: [any MTLDevice]) { self.init() }
  public static func cpu() -> Self { _missing("cpu") }
  public static func gpu() -> Self? { nil }
  public static func ane() -> Self? { nil }
}
public enum MLCDeviceType: Int32, Sendable {
  case `any`
  case cpu
  case gpu
  case ane
}
open class MLCGraph: NSObject, @unchecked Sendable {
  open var device: MLCDevice? = nil
  open var layers: [MLCLayer] = []
  open var summarizedDOTDescription: String = ""
  open func node(with: MLCLayer, source: MLCTensor) -> MLCTensor? { nil }
  open func node(with: MLCLayer, sources: [MLCTensor]) -> MLCTensor? { nil }
  open func node(with: MLCLayer, sources: [MLCTensor], disableUpdate: Bool) -> MLCTensor? { nil }
  open func node(with: MLCLayer, sources: [MLCTensor], lossLabels: [MLCTensor]) -> MLCTensor? { nil }
  open func split(source: MLCTensor, splitCount: Int, dimension: Int) -> [MLCTensor]? { nil }
  open func split(source: MLCTensor, splitSectionLengths: [Int], dimension: Int) -> [MLCTensor]? { nil }
  open func concatenate(sources: [MLCTensor], dimension: Int) -> MLCTensor? { nil }
  open func reshape(shape: [Int], source: MLCTensor) -> MLCTensor? { nil }
  open func gather(withDimension: Int, source: MLCTensor, indices: MLCTensor) -> MLCTensor? { nil }
  open func scatter(withDimension: Int, source: MLCTensor, indices: MLCTensor, copyFrom: MLCTensor, reductionType: MLCReductionType) -> MLCTensor? { nil }
  open func transpose(dimensions: [Int], source: MLCTensor) -> MLCTensor? { nil }
  open func bindAndWriteData(_ a: [String : MLCTensorData], forInputs: [String : MLCTensor], to: MLCDevice, batchSize: Int, synchronous: Bool) -> Bool { false }
  open func bindAndWriteData(_ a: [String : MLCTensorData], forInputs: [String : MLCTensor], to: MLCDevice, synchronous: Bool) -> Bool { false }
  open func sourceTensors(for a: MLCLayer) -> [MLCTensor] { [] }
  open func resultTensors(for a: MLCLayer) -> [MLCTensor] { [] }
}
open class MLCTrainingGraph: MLCGraph, @unchecked Sendable {
  open var optimizer: MLCOptimizer? = nil
  open var deviceMemorySize: Int = 0
  public convenience init(graphObjects: [MLCGraph], lossLayer: MLCLayer? = nil, optimizer: MLCOptimizer? = nil) { self.init(); self.optimizer = optimizer }
  open func addInputs(_ a: [String : MLCTensor], lossLabels: [String : MLCTensor]? = nil) -> Bool { false }
  open func addInputs(_ a: [String : MLCTensor], lossLabels: [String : MLCTensor]? = nil, lossLabelWeights: [String : MLCTensor]? = nil) -> Bool { false }
  open func addOutputs(_ a: [String : MLCTensor]) -> Bool { false }
  open func stopGradient(for a: [MLCTensor]) -> Bool { false }
  open func compileOptimizer(_ a: MLCOptimizer) -> Bool { false }
  open func compile(options: MLCGraphCompilationOptions = [], device: MLCDevice) -> Bool { false }
  open func compile(options: MLCGraphCompilationOptions = [], device: MLCDevice, inputTensors: [String : MLCTensor]? = nil, inputTensorsData: [String : MLCTensorData]? = nil) -> Bool { false }
  open func link(with: [MLCTrainingGraph]) -> Bool { false }
  open func allocateUserGradient(for a: MLCTensor) -> MLCTensor? { nil }
  open func execute(inputsData: [String : MLCTensorData], lossLabelsData: [String : MLCTensorData]? = nil, lossLabelWeightsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], lossLabelsData: [String : MLCTensorData]? = nil, lossLabelWeightsData: [String : MLCTensorData]? = nil, outputsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func synchronizeUpdates() {  }
  open func setTrainingTensorParameters(_ a: [MLCTensorParameter]) -> Bool { false }
  open func executeForward(batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func executeForward(batchSize: Int, options: MLCExecutionOptions = [], outputsData: [String : MLCTensorData]? = nil, completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func executeForward(batchSize: Int, options: MLCExecutionOptions = [], outputsData: [String : MLCTensorData]? = nil) async throws -> (result: MLCTensor?, executionTime: TimeInterval) { throw _unavailable() }
  open func executeGradient(batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func executeGradient(batchSize: Int, options: MLCExecutionOptions = [], outputsData: [String : MLCTensorData]? = nil, completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func executeGradient(batchSize: Int, options: MLCExecutionOptions = [], outputsData: [String : MLCTensorData]? = nil) async throws -> TimeInterval { throw _unavailable() }
  open func executeOptimizerUpdate(options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func executeOptimizerUpdate(options: MLCExecutionOptions = []) async throws -> TimeInterval { throw _unavailable() }
  open func bindOptimizerData(_ a: [MLCTensorData], deviceData: [MLCTensorOptimizerDeviceData]? = nil, with: MLCTensor) -> Bool { false }
  open func gradientTensor(forInput: MLCTensor) -> MLCTensor? { nil }
  open func sourceGradientTensors(for a: MLCLayer) -> [MLCTensor] { [] }
  open func resultGradientTensors(for a: MLCLayer) -> [MLCTensor] { [] }
  open func gradientData(forParameter: MLCTensor, layer: MLCLayer) -> Data? { nil }
}
open class MLCSGDOptimizer: MLCOptimizer, @unchecked Sendable {
  open var momentumScale: Float = 0
  open var usesNesterovMomentum: Bool = false
  public convenience init(descriptor: MLCOptimizerDescriptor) { self.init() }
  public convenience init(descriptor: MLCOptimizerDescriptor, momentumScale: Float, usesNesterovMomentum: Bool) { self.init(); self.momentumScale = momentumScale; self.usesNesterovMomentum = usesNesterovMomentum }
}
open class MLCRMSPropOptimizer: MLCOptimizer, @unchecked Sendable {
  open var momentumScale: Float = 0
  open var alpha: Float = 0
  open var epsilon: Float = 0
  open var isCentered: Bool = false
  public convenience init(descriptor: MLCOptimizerDescriptor) { self.init() }
  public convenience init(descriptor: MLCOptimizerDescriptor, momentumScale: Float, alpha: Float, epsilon: Float, isCentered: Bool) { self.init(); self.momentumScale = momentumScale; self.alpha = alpha; self.epsilon = epsilon; self.isCentered = isCentered }
}
open class MLCAdamOptimizer: MLCOptimizer, @unchecked Sendable {
  open var beta1: Float = 0
  open var beta2: Float = 0
  open var epsilon: Float = 0
  open var timeStep: Int = 0
  open var usesAMSGrad: Bool = false
  public convenience init(descriptor: MLCOptimizerDescriptor) { self.init() }
  public convenience init(descriptor: MLCOptimizerDescriptor, beta1: Float, beta2: Float, epsilon: Float, timeStep: Int) { self.init(); self.beta1 = beta1; self.beta2 = beta2; self.epsilon = epsilon; self.timeStep = timeStep }
  public convenience init(descriptor: MLCOptimizerDescriptor, beta1: Float, beta2: Float, epsilon: Float, usesAMSGrad: Bool, timeStep: Int) { self.init(); self.beta1 = beta1; self.beta2 = beta2; self.epsilon = epsilon; self.usesAMSGrad = usesAMSGrad; self.timeStep = timeStep }
}
open class MLCAdamWOptimizer: MLCOptimizer, @unchecked Sendable {
  open var beta1: Float = 0
  open var beta2: Float = 0
  open var epsilon: Float = 0
  open var timeStep: Int = 0
  open var usesAMSGrad: Bool = false
  public convenience init(descriptor: MLCOptimizerDescriptor) { self.init() }
  public convenience init(descriptor: MLCOptimizerDescriptor, beta1: Float, beta2: Float, epsilon: Float, usesAMSGrad: Bool, timeStep: Int) { self.init(); self.beta1 = beta1; self.beta2 = beta2; self.epsilon = epsilon; self.usesAMSGrad = usesAMSGrad; self.timeStep = timeStep }
}
open class MLCOptimizer: NSObject, @unchecked Sendable {
  open var learningRate: Float = 0
  open var gradientRescale: Float = 0
  open var appliesGradientClipping: Bool = false
  open var gradientClipMax: Float = 0
  open var gradientClipMin: Float = 0
  open var regularizationScale: Float = 0
  open var regularizationType: MLCRegularizationType = .none
  open var gradientClippingType: MLCGradientClippingType = .byValue
  open var maximumClippingNorm: Float = 0
  open var customGlobalNorm: Float = 0
}
public enum MLCGradientClippingType: Int32, Sendable {
  case byValue
  case byNorm
  case byGlobalNorm
}
open class MLCOptimizerDescriptor: NSObject, @unchecked Sendable {
  open var learningRate: Float = 0
  open var gradientRescale: Float = 0
  open var appliesGradientClipping: Bool = false
  open var gradientClipMax: Float = 0
  open var gradientClipMin: Float = 0
  open var regularizationScale: Float = 0
  open var regularizationType: MLCRegularizationType = .none
  open var gradientClippingType: MLCGradientClippingType = .byValue
  open var maximumClippingNorm: Float = 0
  open var customGlobalNorm: Float = 0
  public convenience init(learningRate: Float, gradientRescale: Float, regularizationType: MLCRegularizationType, regularizationScale: Float) { self.init(); self.learningRate = learningRate; self.gradientRescale = gradientRescale; self.regularizationType = regularizationType; self.regularizationScale = regularizationScale }
  public convenience init(learningRate: Float, gradientRescale: Float, appliesGradientClipping: Bool, gradientClipMax: Float, gradientClipMin: Float, regularizationType: MLCRegularizationType, regularizationScale: Float) { self.init(); self.learningRate = learningRate; self.gradientRescale = gradientRescale; self.appliesGradientClipping = appliesGradientClipping; self.gradientClipMax = gradientClipMax; self.gradientClipMin = gradientClipMin; self.regularizationType = regularizationType; self.regularizationScale = regularizationScale }
  public convenience init(learningRate: Float, gradientRescale: Float, appliesGradientClipping: Bool, gradientClippingType: MLCGradientClippingType, gradientClipMax: Float, gradientClipMin: Float, maximumClippingNorm: Float, customGlobalNorm: Float, regularizationType: MLCRegularizationType, regularizationScale: Float) { self.init(); self.learningRate = learningRate; self.gradientRescale = gradientRescale; self.appliesGradientClipping = appliesGradientClipping; self.gradientClippingType = gradientClippingType; self.gradientClipMax = gradientClipMax; self.gradientClipMin = gradientClipMin; self.maximumClippingNorm = maximumClippingNorm; self.customGlobalNorm = customGlobalNorm; self.regularizationType = regularizationType; self.regularizationScale = regularizationScale }
}
public enum MLCRegularizationType: Int32, Sendable {
  case none
  case l1
  case l2
}
open class MLCTensorParameter: NSObject, @unchecked Sendable {
  private var _tensor: MLCTensor?; open var tensor: MLCTensor { get { if let it = _tensor { return it }; let it: MLCTensor = MLCTensor(); _tensor = it; return it } set { _tensor = newValue } }
  open var isUpdatable: Bool = false
  public convenience init(tensor: MLCTensor) { self.init(); self.tensor = tensor }
  public convenience init(tensor: MLCTensor, optimizerData: [MLCTensorData]? = nil) { self.init(); self.tensor = tensor }
}
public struct MLCGraphCompilationOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let debugLayers = MLCGraphCompilationOptions(rawValue: 1 << 0)
  public static let disableLayerFusion = MLCGraphCompilationOptions(rawValue: 1 << 1)
  public static let linkGraphs = MLCGraphCompilationOptions(rawValue: 1 << 2)
  public static let computeAllGradients = MLCGraphCompilationOptions(rawValue: 1 << 3)
}
public struct MLCExecutionOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt64
  public init(rawValue: UInt64) { self.rawValue = rawValue }
  public static let skipWritingInputDataToDevice = MLCExecutionOptions(rawValue: 1 << 0)
  public static let synchronous = MLCExecutionOptions(rawValue: 1 << 1)
  public static let profiling = MLCExecutionOptions(rawValue: 1 << 2)
  public static let perLayerProfiling = MLCExecutionOptions(rawValue: 1 << 3)
  public static let forwardForInference = MLCExecutionOptions(rawValue: 1 << 4)
}
public typealias MLCGraphCompletionHandler = (MLCTensor?, (any Error)?, TimeInterval) -> Void
open class MLCInferenceGraph: MLCGraph, @unchecked Sendable {
  open var deviceMemorySize: Int = 0
  public convenience init(graphObjects: [MLCGraph]) { self.init() }
  open func addInputs(_ a: [String : MLCTensor]) -> Bool { false }
  open func addInputs(_ a: [String : MLCTensor], lossLabels: [String : MLCTensor]? = nil, lossLabelWeights: [String : MLCTensor]? = nil) -> Bool { false }
  open func addOutputs(_ a: [String : MLCTensor]) -> Bool { false }
  open func compile(options: MLCGraphCompilationOptions = [], device: MLCDevice) -> Bool { false }
  open func compile(options: MLCGraphCompilationOptions = [], device: MLCDevice, inputTensors: [String : MLCTensor]? = nil, inputTensorsData: [String : MLCTensorData]? = nil) -> Bool { false }
  open func link(with: [MLCInferenceGraph]) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], outputsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], lossLabelsData: [String : MLCTensorData]? = nil, lossLabelWeightsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], lossLabelsData: [String : MLCTensorData]? = nil, lossLabelWeightsData: [String : MLCTensorData]? = nil, outputsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = [], completionHandler: MLCGraphCompletionHandler? = nil) -> Bool { false }
  open func execute(inputsData: [String : MLCTensorData], lossLabelsData: [String : MLCTensorData]? = nil, lossLabelWeightsData: [String : MLCTensorData]? = nil, outputsData: [String : MLCTensorData]? = nil, batchSize: Int, options: MLCExecutionOptions = []) async throws -> (result: MLCTensor?, executionTime: TimeInterval) { throw _unavailable() }
}
