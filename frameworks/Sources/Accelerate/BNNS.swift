import Foundation

// BNNS: arrays of up to eight dimensions and what is computed with them directly. Everything runs on one core.
// What needs more than one number at a time goes through `Double`, which holds every type BNNS computes with, up to 32 bits, exactly.

/// A C enumeration of BNNS.
public protocol _BNNSConstant: RawRepresentable, Hashable, Sendable where RawValue == UInt32 { init(rawValue: UInt32) }
extension _BNNSConstant { public init(_ rawValue: UInt32) { self.init(rawValue: rawValue) } }

public struct BNNSDataType: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static var float: BNNSDataType { BNNSDataTypeFloat32 }
  public static var float16: BNNSDataType { BNNSDataTypeFloat16 }
  public static var indexed8: BNNSDataType { BNNSDataTypeIndexed8 }
  public static var int8: BNNSDataType { BNNSDataTypeInt8 }
  public static var int16: BNNSDataType { BNNSDataTypeInt16 }
  public static var int32: BNNSDataType { BNNSDataTypeInt32 }
  public static var uint8: BNNSDataType { BNNSDataTypeUInt8 }
  public static var uint16: BNNSDataType { BNNSDataTypeUInt16 }
  public static var uint32: BNNSDataType { BNNSDataTypeUInt32 }
}
public var BNNSDataTypeFloat16: BNNSDataType { .init(rawValue: 0x10010) }
public var BNNSDataTypeFloat32: BNNSDataType { .init(rawValue: 0x10020) }
public var BNNSDataTypeBFloat16: BNNSDataType { .init(rawValue: 0x18010) }
public var BNNSDataTypeInt1: BNNSDataType { .init(rawValue: 0x20001) }
public var BNNSDataTypeInt2: BNNSDataType { .init(rawValue: 0x20002) }
public var BNNSDataTypeInt4: BNNSDataType { .init(rawValue: 0x20004) }
public var BNNSDataTypeInt8: BNNSDataType { .init(rawValue: 0x20008) }
public var BNNSDataTypeInt16: BNNSDataType { .init(rawValue: 0x20010) }
public var BNNSDataTypeInt32: BNNSDataType { .init(rawValue: 0x20020) }
public var BNNSDataTypeInt64: BNNSDataType { .init(rawValue: 0x20040) }
public var BNNSDataTypeUInt1: BNNSDataType { .init(rawValue: 0x40001) }
public var BNNSDataTypeUInt2: BNNSDataType { .init(rawValue: 0x40002) }
public var BNNSDataTypeUInt3: BNNSDataType { .init(rawValue: 0x40003) }
public var BNNSDataTypeUInt4: BNNSDataType { .init(rawValue: 0x40004) }
public var BNNSDataTypeUInt6: BNNSDataType { .init(rawValue: 0x40006) }
public var BNNSDataTypeUInt8: BNNSDataType { .init(rawValue: 0x40008) }
public var BNNSDataTypeUInt16: BNNSDataType { .init(rawValue: 0x40010) }
public var BNNSDataTypeUInt32: BNNSDataType { .init(rawValue: 0x40020) }
public var BNNSDataTypeUInt64: BNNSDataType { .init(rawValue: 0x40040) }
public var BNNSDataTypeIndexed1: BNNSDataType { .init(rawValue: 0x80001) }
public var BNNSDataTypeIndexed2: BNNSDataType { .init(rawValue: 0x80002) }
public var BNNSDataTypeIndexed4: BNNSDataType { .init(rawValue: 0x80004) }
public var BNNSDataTypeIndexed8: BNNSDataType { .init(rawValue: 0x80008) }
public var BNNSDataTypeBoolean: BNNSDataType { .init(rawValue: 0x100008) }
public var BNNSDataTypeFloatBit: BNNSDataType { .init(rawValue: 0x10000) }
public var BNNSDataTypeIntBit: BNNSDataType { .init(rawValue: 0x20000) }
public var BNNSDataTypeUIntBit: BNNSDataType { .init(rawValue: 0x40000) }
public var BNNSDataTypeIndexedBit: BNNSDataType { .init(rawValue: 0x80000) }
public var BNNSDataTypeMiscellaneousBit: BNNSDataType { .init(rawValue: 0x100000) }

public struct BNNSDataLayout: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSDataLayoutVector: BNNSDataLayout { .init(rawValue: 0x10000) }
public var BNNSDataLayout1DLastMajor: BNNSDataLayout { .init(rawValue: 0x18000) }
public var BNNSDataLayout1DFirstMajor: BNNSDataLayout { .init(rawValue: 0x18001) }
public var BNNSDataLayoutRowMajorMatrix: BNNSDataLayout { .init(rawValue: 0x20000) }
public var BNNSDataLayoutColumnMajorMatrix: BNNSDataLayout { .init(rawValue: 0x20001) }
public var BNNSDataLayout2DLastMajor: BNNSDataLayout { .init(rawValue: 0x28000) }
public var BNNSDataLayout2DFirstMajor: BNNSDataLayout { .init(rawValue: 0x28001) }
public var BNNSDataLayoutFullyConnectedSparse: BNNSDataLayout { .init(rawValue: 0x21001) }
public var BNNSDataLayoutImageCHW: BNNSDataLayout { .init(rawValue: 0x30000) }
public var BNNSDataLayoutSNE: BNNSDataLayout { .init(rawValue: 0x30001) }
public var BNNSDataLayoutNSE: BNNSDataLayout { .init(rawValue: 0x30002) }
public var BNNSDataLayoutMHA_DHK: BNNSDataLayout { .init(rawValue: 0x30003) }
public var BNNSDataLayout3DLastMajor: BNNSDataLayout { .init(rawValue: 0x38000) }
public var BNNSDataLayout3DFirstMajor: BNNSDataLayout { .init(rawValue: 0x38001) }
public var BNNSDataLayoutConvolutionWeightsOIHW: BNNSDataLayout { .init(rawValue: 0x40000) }
public var BNNSDataLayoutConvolutionWeightsOIHrWr: BNNSDataLayout { .init(rawValue: 0x40001) }
public var BNNSDataLayoutConvolutionWeightsIOHrWr: BNNSDataLayout { .init(rawValue: 0x40002) }
public var BNNSDataLayoutConvolutionWeightsOIHW_Pack32: BNNSDataLayout { .init(rawValue: 0x40010) }
public var BNNSDataLayout4DLastMajor: BNNSDataLayout { .init(rawValue: 0x48000) }
public var BNNSDataLayout4DFirstMajor: BNNSDataLayout { .init(rawValue: 0x48001) }
public var BNNSDataLayout5DLastMajor: BNNSDataLayout { .init(rawValue: 0x58000) }
public var BNNSDataLayout5DFirstMajor: BNNSDataLayout { .init(rawValue: 0x58001) }
public var BNNSDataLayout6DLastMajor: BNNSDataLayout { .init(rawValue: 0x68000) }
public var BNNSDataLayout6DFirstMajor: BNNSDataLayout { .init(rawValue: 0x68001) }
public var BNNSDataLayout7DLastMajor: BNNSDataLayout { .init(rawValue: 0x78000) }
public var BNNSDataLayout7DFirstMajor: BNNSDataLayout { .init(rawValue: 0x78001) }
public var BNNSDataLayout8DLastMajor: BNNSDataLayout { .init(rawValue: 0x88000) }
public var BNNSDataLayout8DFirstMajor: BNNSDataLayout { .init(rawValue: 0x88001) }

public struct BNNSActivationFunction: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static var abs: BNNSActivationFunction { BNNSActivationFunctionAbs }
  public static var clamp: BNNSActivationFunction { BNNSActivationFunctionClamp }
  public static var identity: BNNSActivationFunction { BNNSActivationFunctionIdentity }
  public static var integerLinearSaturate: BNNSActivationFunction { BNNSActivationFunctionIntegerLinearSaturate }
  public static var integerLinearSaturatePerChannel: BNNSActivationFunction { BNNSActivationFunctionIntegerLinearSaturatePerChannel }
  public static var leakyRectifiedLinear: BNNSActivationFunction { BNNSActivationFunctionLeakyRectifiedLinear }
  public static var linear: BNNSActivationFunction { BNNSActivationFunctionLinear }
  public static var rectifiedLinear: BNNSActivationFunction { BNNSActivationFunctionRectifiedLinear }
  public static var scaledTanh: BNNSActivationFunction { BNNSActivationFunctionScaledTanh }
  public static var sigmoid: BNNSActivationFunction { BNNSActivationFunctionSigmoid }
  public static var softmax: BNNSActivationFunction { BNNSActivationFunctionSoftmax }
  public static var tanh: BNNSActivationFunction { BNNSActivationFunctionTanh }
}
public var BNNSActivationFunctionIdentity: BNNSActivationFunction { .init(rawValue: 0) }
public var BNNSActivationFunctionRectifiedLinear: BNNSActivationFunction { .init(rawValue: 1) }
public var BNNSActivationFunctionLeakyRectifiedLinear: BNNSActivationFunction { .init(rawValue: 2) }
public var BNNSActivationFunctionSigmoid: BNNSActivationFunction { .init(rawValue: 3) }
public var BNNSActivationFunctionTanh: BNNSActivationFunction { .init(rawValue: 4) }
public var BNNSActivationFunctionScaledTanh: BNNSActivationFunction { .init(rawValue: 5) }
public var BNNSActivationFunctionAbs: BNNSActivationFunction { .init(rawValue: 6) }
public var BNNSActivationFunctionLinear: BNNSActivationFunction { .init(rawValue: 7) }
public var BNNSActivationFunctionClamp: BNNSActivationFunction { .init(rawValue: 8) }
public var BNNSActivationFunctionIntegerLinearSaturate: BNNSActivationFunction { .init(rawValue: 9) }
public var BNNSActivationFunctionIntegerLinearSaturatePerChannel: BNNSActivationFunction { .init(rawValue: 10) }
public var BNNSActivationFunctionSoftmax: BNNSActivationFunction { .init(rawValue: 11) }
public var BNNSActivationFunctionGELUApproximation: BNNSActivationFunction { .init(rawValue: 12) }
public var BNNSActivationFunctionGumbel: BNNSActivationFunction { .init(rawValue: 13) }
public var BNNSActivationFunctionGumbelMax: BNNSActivationFunction { .init(rawValue: 14) }
public var BNNSActivationFunctionHardSigmoid: BNNSActivationFunction { .init(rawValue: 15) }
public var BNNSActivationFunctionSoftplus: BNNSActivationFunction { .init(rawValue: 16) }
public var BNNSActivationFunctionSoftsign: BNNSActivationFunction { .init(rawValue: 17) }
public var BNNSActivationFunctionELU: BNNSActivationFunction { .init(rawValue: 18) }
public var BNNSActivationFunctionClampedLeakyRectifiedLinear: BNNSActivationFunction { .init(rawValue: 19) }
public var BNNSActivationFunctionLinearWithBias: BNNSActivationFunction { .init(rawValue: 20) }
public var BNNSActivationFunctionLogSoftmax: BNNSActivationFunction { .init(rawValue: 21) }
public var BNNSActivationFunctionLogSigmoid: BNNSActivationFunction { .init(rawValue: 22) }
public var BNNSActivationFunctionSELU: BNNSActivationFunction { .init(rawValue: 23) }
public var BNNSActivationFunctionCELU: BNNSActivationFunction { .init(rawValue: 24) }
public var BNNSActivationFunctionHardShrink: BNNSActivationFunction { .init(rawValue: 25) }
public var BNNSActivationFunctionSoftShrink: BNNSActivationFunction { .init(rawValue: 26) }
public var BNNSActivationFunctionTanhShrink: BNNSActivationFunction { .init(rawValue: 27) }
public var BNNSActivationFunctionThreshold: BNNSActivationFunction { .init(rawValue: 28) }
public var BNNSActivationFunctionPReLUPerChannel: BNNSActivationFunction { .init(rawValue: 29) }
public var BNNSActivationFunctionGELUApproximation2: BNNSActivationFunction { .init(rawValue: 30) }
public var BNNSActivationFunctionSiLU: BNNSActivationFunction { .init(rawValue: 31) }
public var BNNSActivationFunctionReLU6: BNNSActivationFunction { .init(rawValue: 32) }
public var BNNSActivationFunctionErf: BNNSActivationFunction { .init(rawValue: 33) }
public var BNNSActivationFunctionGELU: BNNSActivationFunction { .init(rawValue: 34) }
public var BNNSActivationFunctionGELUApproximationSigmoid: BNNSActivationFunction { .init(rawValue: 35) }
public var BNNSActivationFunctionHardSwish: BNNSActivationFunction { .init(rawValue: 36) }

public struct BNNSReduceFunction: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSReduceFunctionMax: BNNSReduceFunction { .init(rawValue: 0) }
public var BNNSReduceFunctionMin: BNNSReduceFunction { .init(rawValue: 1) }
public var BNNSReduceFunctionArgMax: BNNSReduceFunction { .init(rawValue: 2) }
public var BNNSReduceFunctionArgMin: BNNSReduceFunction { .init(rawValue: 3) }
public var BNNSReduceFunctionSum: BNNSReduceFunction { .init(rawValue: 4) }
public var BNNSReduceFunctionMean: BNNSReduceFunction { .init(rawValue: 5) }
public var BNNSReduceFunctionMeanNonZero: BNNSReduceFunction { .init(rawValue: 6) }
public var BNNSReduceFunctionSumSquare: BNNSReduceFunction { .init(rawValue: 7) }
public var BNNSReduceFunctionSumLog: BNNSReduceFunction { .init(rawValue: 8) }
public var BNNSReduceFunctionL2Norm: BNNSReduceFunction { .init(rawValue: 9) }
public var BNNSReduceFunctionLogSumExp: BNNSReduceFunction { .init(rawValue: 10) }
public var BNNSReduceFunctionProduct: BNNSReduceFunction { .init(rawValue: 11) }
public var BNNSReduceFunctionNone: BNNSReduceFunction { .init(rawValue: 12) }
public var BNNSReduceFunctionLogicalOr: BNNSReduceFunction { .init(rawValue: 13) }
public var BNNSReduceFunctionLogicalAnd: BNNSReduceFunction { .init(rawValue: 14) }
public var BNNSReduceFunctionL1Norm: BNNSReduceFunction { .init(rawValue: 15) }
public var BNNSReduceFunctionLogSum: BNNSReduceFunction { .init(rawValue: 16) }
public var BNNSReduceFunctionAny: BNNSReduceFunction { .init(rawValue: 13) }
public var BNNSReduceFunctionAll: BNNSReduceFunction { .init(rawValue: 14) }

public struct BNNSRelationalOperator: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSRelationalOperatorEqual: BNNSRelationalOperator { .init(rawValue: 0) }
public var BNNSRelationalOperatorLess: BNNSRelationalOperator { .init(rawValue: 1) }
public var BNNSRelationalOperatorLessEqual: BNNSRelationalOperator { .init(rawValue: 2) }
public var BNNSRelationalOperatorGreater: BNNSRelationalOperator { .init(rawValue: 3) }
public var BNNSRelationalOperatorGreaterEqual: BNNSRelationalOperator { .init(rawValue: 4) }
public var BNNSRelationalOperatorNotEqual: BNNSRelationalOperator { .init(rawValue: 5) }
public var BNNSRelationalOperatorLogicalAND: BNNSRelationalOperator { .init(rawValue: 6) }
public var BNNSRelationalOperatorLogicalOR: BNNSRelationalOperator { .init(rawValue: 7) }
public var BNNSRelationalOperatorLogicalNOT: BNNSRelationalOperator { .init(rawValue: 8) }
public var BNNSRelationalOperatorLogicalNAND: BNNSRelationalOperator { .init(rawValue: 9) }
public var BNNSRelationalOperatorLogicalNOR: BNNSRelationalOperator { .init(rawValue: 10) }
public var BNNSRelationalOperatorLogicalXOR: BNNSRelationalOperator { .init(rawValue: 11) }

public struct BNNSNDArrayFlags: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSNDArrayFlagBackpropSet: BNNSNDArrayFlags { .init(rawValue: 0) }
public var BNNSNDArrayFlagBackpropAccumulate: BNNSNDArrayFlags { .init(rawValue: 1) }

public struct BNNSShuffleType: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSShuffleTypePixelShuffleNCHW: BNNSShuffleType { .init(rawValue: 0) }
public var BNNSShuffleTypePixelUnshuffleNCHW: BNNSShuffleType { .init(rawValue: 1) }
public var BNNSShuffleTypeDepthToSpaceNCHW: BNNSShuffleType { .init(rawValue: 2) }
public var BNNSShuffleTypeSpaceToDepthNCHW: BNNSShuffleType { .init(rawValue: 3) }

public struct BNNSRandomGeneratorMethod: _BNNSConstant { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }
}
public var BNNSRandomGeneratorMethodAES_CTR: BNNSRandomGeneratorMethod { .init(rawValue: 0) }

public struct BNNSFlags: OptionSet, Hashable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue }
  public static var useClientPointer: BNNSFlags { .init(rawValue: 1) }
}
public var BNNSFlagsUseClientPtr: BNNSFlags { .useClientPointer }

public typealias BNNSAlloc = @convention(c) (UnsafeMutablePointer<UnsafeMutableRawPointer?>?, Int, Int) -> Int32
public typealias BNNSFree = @convention(c) (UnsafeMutableRawPointer?) -> Void
/// How a filter runs. Nothing of it changes a result, and here nothing at all.
public struct BNNSFilterParameters {
  public var flags: UInt32 = 0, n_threads = 0, alloc_memory: BNNSAlloc?, free_memory: BNNSFree?
  public init() {}
  public init(flags: UInt32, n_threads: Int, alloc_memory: BNNSAlloc?, free_memory: BNNSFree?) { self.flags = flags; self.n_threads = n_threads; self.alloc_memory = alloc_memory; self.free_memory = free_memory }
  public init(options: BNNSFlags = [], threadCount: Int, allocator: BNNSAlloc? = nil, deallocator: BNNSFree? = nil) { self.init(flags: options.rawValue, n_threads: threadCount, alloc_memory: allocator, free_memory: deallocator) }
  public var options: BNNSFlags { get { .init(rawValue: flags) } set { flags = newValue.rawValue } }
  public var threadCount: Int { get { n_threads } set { n_threads = newValue } }
  public var allocator: BNNSAlloc? { get { alloc_memory } set { alloc_memory = newValue } }
  public var deallocator: BNNSFree? { get { free_memory } set { free_memory = newValue } }
}

public struct BNNSActivation {
  public var function = BNNSActivationFunctionIdentity, alpha: Float = 0, beta: Float = 0, iscale: Int32 = 1, ioffset: Int32 = 0, ishift: Int32 = 0
  public var iscale_per_channel: UnsafePointer<Int32>?, ioffset_per_channel: UnsafePointer<Int32>?, ishift_per_channel: UnsafePointer<Int32>?
  public init() {}
  public init(function: BNNSActivationFunction, alpha: Float = .nan, beta: Float = .nan) { self.function = function; self.alpha = alpha; self.beta = beta }
  public init(function: BNNSActivationFunction, alpha: Float, beta: Float, iscale: Int32, ioffset: Int32, ishift: Int32, iscale_per_channel: UnsafePointer<Int32>?, ioffset_per_channel: UnsafePointer<Int32>?, ishift_per_channel: UnsafePointer<Int32>?) {
    self.init(function: function, alpha: alpha, beta: beta); self.iscale = iscale; self.ioffset = ioffset; self.ishift = ishift
    self.iscale_per_channel = iscale_per_channel; self.ioffset_per_channel = ioffset_per_channel; self.ishift_per_channel = ishift_per_channel
  }
  public static var identity: BNNSActivation { .init(function: .identity) }
  public static func integerLinearSaturate(scale: Int32 = 1, offset: Int32 = 0, shift: Int32 = 0) -> BNNSActivation { .init(function: .integerLinearSaturate, alpha: 0, beta: 0, iscale: scale, ioffset: offset, ishift: shift, iscale_per_channel: nil, ioffset_per_channel: nil, ishift_per_channel: nil) }
  public static func integerLinearSaturatePerChannel(scale: UnsafePointer<Int32>, offset: UnsafePointer<Int32>, shift: UnsafePointer<Int32>) -> BNNSActivation { .init(function: .integerLinearSaturatePerChannel, alpha: 0, beta: 0, iscale: 1, ioffset: 0, ishift: 0, iscale_per_channel: scale, ioffset_per_channel: offset, ishift_per_channel: shift) }
}

public protocol BNNSScalar { static var bnnsDataType: BNNSDataType { get } }
extension Float: BNNSScalar { public static var bnnsDataType: BNNSDataType { .float } }
extension Int8: BNNSScalar { public static var bnnsDataType: BNNSDataType { .int8 } }
extension Int16: BNNSScalar { public static var bnnsDataType: BNNSDataType { .int16 } }
extension Int32: BNNSScalar { public static var bnnsDataType: BNNSDataType { .int32 } }
extension UInt8: BNNSScalar { public static var bnnsDataType: BNNSDataType { .uint8 } }
extension UInt16: BNNSScalar { public static var bnnsDataType: BNNSDataType { .uint16 } }
extension UInt32: BNNSScalar { public static var bnnsDataType: BNNSDataType { .uint32 } }

public enum BNNS {
  public enum Error: Swift.Error, Hashable { case arrayDescriptorInvalidData, layerApplyFail, optimizerStepFail, unableToCreateLayer }
  public enum DataLayout: Hashable, Sendable, CaseIterable { case vector, matrixColumnMajor, matrixRowMajor, matrixFirstMajor, matrixLastMajor, imageCHW, tensor3DFirstMajor, tensor3DLastMajor, tensor3DNSE, tensor3DSNE, convolutionWeightsOIHW, tensor4DFirstMajor, tensor4DLastMajor, tensor5DFirstMajor, tensor5DLastMajor, tensor6DFirstMajor, tensor6DLastMajor, tensor7DFirstMajor, tensor7DLastMajor, tensor8DFirstMajor, tensor8DLastMajor
    public var rank: Int { Int(_layout.rawValue >> 16) }
    var _layout: BNNSDataLayout { switch self {
      case .vector: BNNSDataLayoutVector
      case .matrixColumnMajor: BNNSDataLayoutColumnMajorMatrix
      case .matrixRowMajor: BNNSDataLayoutRowMajorMatrix
      case .matrixFirstMajor: BNNSDataLayout2DFirstMajor
      case .matrixLastMajor: BNNSDataLayout2DLastMajor
      case .imageCHW: BNNSDataLayoutImageCHW
      case .tensor3DFirstMajor: BNNSDataLayout3DFirstMajor
      case .tensor3DLastMajor: BNNSDataLayout3DLastMajor
      case .tensor3DNSE: BNNSDataLayoutNSE
      case .tensor3DSNE: BNNSDataLayoutSNE
      case .convolutionWeightsOIHW: BNNSDataLayoutConvolutionWeightsOIHW
      case .tensor4DFirstMajor: BNNSDataLayout4DFirstMajor
      case .tensor4DLastMajor: BNNSDataLayout4DLastMajor
      case .tensor5DFirstMajor: BNNSDataLayout5DFirstMajor
      case .tensor5DLastMajor: BNNSDataLayout5DLastMajor
      case .tensor6DFirstMajor: BNNSDataLayout6DFirstMajor
      case .tensor6DLastMajor: BNNSDataLayout6DLastMajor
      case .tensor7DFirstMajor: BNNSDataLayout7DFirstMajor
      case .tensor7DLastMajor: BNNSDataLayout7DLastMajor
      case .tensor8DFirstMajor: BNNSDataLayout8DFirstMajor
      case .tensor8DLastMajor: BNNSDataLayout8DLastMajor
    } }
  }
  /// How many numbers an array has in each direction, and how far apart they are. 0 for a distance means without gaps.
  public enum Shape: ExpressibleByArrayLiteral {
    case vector(Int, stride: Int = 0)
    case matrixColumnMajor(Int, Int, stride: (Int, Int) = (0, 0))
    case matrixRowMajor(Int, Int, stride: (Int, Int) = (0, 0))
    case matrixFirstMajor(Int, Int, stride: (Int, Int) = (0, 0))
    case matrixLastMajor(Int, Int, stride: (Int, Int) = (0, 0))
    case imageCHW(Int, Int, Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DFirstMajor(Int, Int, Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DLastMajor(Int, Int, Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DNSE(Int, Int, Int, stride: (Int, Int, Int) = (0, 0, 0))
    case tensor3DSNE(Int, Int, Int, stride: (Int, Int, Int) = (0, 0, 0))
    case convolutionWeightsOIHW(Int, Int, Int, Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor4DFirstMajor(Int, Int, Int, Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor4DLastMajor(Int, Int, Int, Int, stride: (Int, Int, Int, Int) = (0, 0, 0, 0))
    case tensor5DFirstMajor(Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0))
    case tensor5DLastMajor(Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0))
    case tensor6DFirstMajor(Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0))
    case tensor6DLastMajor(Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0))
    case tensor7DFirstMajor(Int, Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0))
    case tensor7DLastMajor(Int, Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0))
    case tensor8DFirstMajor(Int, Int, Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0))
    case tensor8DLastMajor(Int, Int, Int, Int, Int, Int, Int, Int, stride: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0))
    public init(arrayLiteral elements: Int...) { self.init(elements) }
    public init(_ size: [Int], dataLayout: DataLayout? = nil, stride: [Int]? = nil) {
      let layout = dataLayout ?? [.vector, .matrixFirstMajor, .tensor3DFirstMajor, .tensor4DFirstMajor, .tensor5DFirstMajor, .tensor6DFirstMajor, .tensor7DFirstMajor, .tensor8DFirstMajor][max(1, min(8, size.count)) - 1]
      precondition(size.count == layout.rank && (stride ?? size).count == layout.rank, "The size and the stride need one number for each dimension of the layout")
      let s = size, d = stride ?? Array(repeating: 0, count: size.count)
      switch layout {
      case .vector: self = .vector(s[0], stride: d[0])
      case .matrixColumnMajor: self = .matrixColumnMajor(s[0], s[1], stride: (d[0], d[1]))
      case .matrixRowMajor: self = .matrixRowMajor(s[0], s[1], stride: (d[0], d[1]))
      case .matrixFirstMajor: self = .matrixFirstMajor(s[0], s[1], stride: (d[0], d[1]))
      case .matrixLastMajor: self = .matrixLastMajor(s[0], s[1], stride: (d[0], d[1]))
      case .imageCHW: self = .imageCHW(s[0], s[1], s[2], stride: (d[0], d[1], d[2]))
      case .tensor3DFirstMajor: self = .tensor3DFirstMajor(s[0], s[1], s[2], stride: (d[0], d[1], d[2]))
      case .tensor3DLastMajor: self = .tensor3DLastMajor(s[0], s[1], s[2], stride: (d[0], d[1], d[2]))
      case .tensor3DNSE: self = .tensor3DNSE(s[0], s[1], s[2], stride: (d[0], d[1], d[2]))
      case .tensor3DSNE: self = .tensor3DSNE(s[0], s[1], s[2], stride: (d[0], d[1], d[2]))
      case .convolutionWeightsOIHW: self = .convolutionWeightsOIHW(s[0], s[1], s[2], s[3], stride: (d[0], d[1], d[2], d[3]))
      case .tensor4DFirstMajor: self = .tensor4DFirstMajor(s[0], s[1], s[2], s[3], stride: (d[0], d[1], d[2], d[3]))
      case .tensor4DLastMajor: self = .tensor4DLastMajor(s[0], s[1], s[2], s[3], stride: (d[0], d[1], d[2], d[3]))
      case .tensor5DFirstMajor: self = .tensor5DFirstMajor(s[0], s[1], s[2], s[3], s[4], stride: (d[0], d[1], d[2], d[3], d[4]))
      case .tensor5DLastMajor: self = .tensor5DLastMajor(s[0], s[1], s[2], s[3], s[4], stride: (d[0], d[1], d[2], d[3], d[4]))
      case .tensor6DFirstMajor: self = .tensor6DFirstMajor(s[0], s[1], s[2], s[3], s[4], s[5], stride: (d[0], d[1], d[2], d[3], d[4], d[5]))
      case .tensor6DLastMajor: self = .tensor6DLastMajor(s[0], s[1], s[2], s[3], s[4], s[5], stride: (d[0], d[1], d[2], d[3], d[4], d[5]))
      case .tensor7DFirstMajor: self = .tensor7DFirstMajor(s[0], s[1], s[2], s[3], s[4], s[5], s[6], stride: (d[0], d[1], d[2], d[3], d[4], d[5], d[6]))
      case .tensor7DLastMajor: self = .tensor7DLastMajor(s[0], s[1], s[2], s[3], s[4], s[5], s[6], stride: (d[0], d[1], d[2], d[3], d[4], d[5], d[6]))
      case .tensor8DFirstMajor: self = .tensor8DFirstMajor(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7], stride: (d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7]))
      case .tensor8DLastMajor: self = .tensor8DLastMajor(s[0], s[1], s[2], s[3], s[4], s[5], s[6], s[7], stride: (d[0], d[1], d[2], d[3], d[4], d[5], d[6], d[7]))
      }
    }
    var parts: (layout: BNNSDataLayout, size: [Int], stride: [Int]) {
      switch self {
      case let .vector(a0, d): (BNNSDataLayoutVector, [a0], [d])
      case let .matrixColumnMajor(a0, a1, d): (BNNSDataLayoutColumnMajorMatrix, [a0, a1], [d.0, d.1])
      case let .matrixRowMajor(a0, a1, d): (BNNSDataLayoutRowMajorMatrix, [a0, a1], [d.0, d.1])
      case let .matrixFirstMajor(a0, a1, d): (BNNSDataLayout2DFirstMajor, [a0, a1], [d.0, d.1])
      case let .matrixLastMajor(a0, a1, d): (BNNSDataLayout2DLastMajor, [a0, a1], [d.0, d.1])
      case let .imageCHW(a0, a1, a2, d): (BNNSDataLayoutImageCHW, [a0, a1, a2], [d.0, d.1, d.2])
      case let .tensor3DFirstMajor(a0, a1, a2, d): (BNNSDataLayout3DFirstMajor, [a0, a1, a2], [d.0, d.1, d.2])
      case let .tensor3DLastMajor(a0, a1, a2, d): (BNNSDataLayout3DLastMajor, [a0, a1, a2], [d.0, d.1, d.2])
      case let .tensor3DNSE(a0, a1, a2, d): (BNNSDataLayoutNSE, [a0, a1, a2], [d.0, d.1, d.2])
      case let .tensor3DSNE(a0, a1, a2, d): (BNNSDataLayoutSNE, [a0, a1, a2], [d.0, d.1, d.2])
      case let .convolutionWeightsOIHW(a0, a1, a2, a3, d): (BNNSDataLayoutConvolutionWeightsOIHW, [a0, a1, a2, a3], [d.0, d.1, d.2, d.3])
      case let .tensor4DFirstMajor(a0, a1, a2, a3, d): (BNNSDataLayout4DFirstMajor, [a0, a1, a2, a3], [d.0, d.1, d.2, d.3])
      case let .tensor4DLastMajor(a0, a1, a2, a3, d): (BNNSDataLayout4DLastMajor, [a0, a1, a2, a3], [d.0, d.1, d.2, d.3])
      case let .tensor5DFirstMajor(a0, a1, a2, a3, a4, d): (BNNSDataLayout5DFirstMajor, [a0, a1, a2, a3, a4], [d.0, d.1, d.2, d.3, d.4])
      case let .tensor5DLastMajor(a0, a1, a2, a3, a4, d): (BNNSDataLayout5DLastMajor, [a0, a1, a2, a3, a4], [d.0, d.1, d.2, d.3, d.4])
      case let .tensor6DFirstMajor(a0, a1, a2, a3, a4, a5, d): (BNNSDataLayout6DFirstMajor, [a0, a1, a2, a3, a4, a5], [d.0, d.1, d.2, d.3, d.4, d.5])
      case let .tensor6DLastMajor(a0, a1, a2, a3, a4, a5, d): (BNNSDataLayout6DLastMajor, [a0, a1, a2, a3, a4, a5], [d.0, d.1, d.2, d.3, d.4, d.5])
      case let .tensor7DFirstMajor(a0, a1, a2, a3, a4, a5, a6, d): (BNNSDataLayout7DFirstMajor, [a0, a1, a2, a3, a4, a5, a6], [d.0, d.1, d.2, d.3, d.4, d.5, d.6])
      case let .tensor7DLastMajor(a0, a1, a2, a3, a4, a5, a6, d): (BNNSDataLayout7DLastMajor, [a0, a1, a2, a3, a4, a5, a6], [d.0, d.1, d.2, d.3, d.4, d.5, d.6])
      case let .tensor8DFirstMajor(a0, a1, a2, a3, a4, a5, a6, a7, d): (BNNSDataLayout8DFirstMajor, [a0, a1, a2, a3, a4, a5, a6, a7], [d.0, d.1, d.2, d.3, d.4, d.5, d.6, d.7])
      case let .tensor8DLastMajor(a0, a1, a2, a3, a4, a5, a6, a7, d): (BNNSDataLayout8DLastMajor, [a0, a1, a2, a3, a4, a5, a6, a7], [d.0, d.1, d.2, d.3, d.4, d.5, d.6, d.7])
      }
    }
    init?(layout: BNNSDataLayout, size: [Int], stride: [Int]) {
      let all: [DataLayout] = [.vector, .matrixColumnMajor, .matrixRowMajor, .matrixFirstMajor, .matrixLastMajor, .imageCHW, .tensor3DFirstMajor, .tensor3DLastMajor, .tensor3DNSE, .tensor3DSNE, .convolutionWeightsOIHW, .tensor4DFirstMajor, .tensor4DLastMajor, .tensor5DFirstMajor, .tensor5DLastMajor, .tensor6DFirstMajor, .tensor6DLastMajor, .tensor7DFirstMajor, .tensor7DLastMajor, .tensor8DFirstMajor, .tensor8DLastMajor]
      guard let found = all.first(where: { $0._layout == layout }) ?? (layout.rawValue >> 16 == 1 ? .vector : nil) else { return nil }
      self.init(size, dataLayout: found, stride: stride)
    }
    public var rank: Int { parts.size.count }
    public var layout: BNNSDataLayout { parts.layout }
    public var size: (Int, Int, Int, Int, Int, Int, Int, Int) { _eight(parts.size) }
    public var stride: (Int, Int, Int, Int, Int, Int, Int, Int) { _eight(parts.stride) }
    /// How many numbers there are from one batch to the next.
    public var batchStride: Int { let p = parts; return _BNNSGrid(layout: p.layout, size: p.size, stride: p.stride).extent }
  }
}

func _eight(_ a: [Int]) -> (Int, Int, Int, Int, Int, Int, Int, Int) { func at(_ i: Int) -> Int { i < a.count ? a[i] : 0 }; return (at(0), at(1), at(2), at(3), at(4), at(5), at(6), at(7)) }
func _list(_ t: (Int, Int, Int, Int, Int, Int, Int, Int), _ n: Int) -> [Int] { Array([t.0, t.1, t.2, t.3, t.4, t.5, t.6, t.7][..<max(0, min(8, n))]) }
public func BNNSDataLayoutGetRank(_ layout: BNNSDataLayout) -> Int { Int(layout.rawValue >> 16) }

/// Where each number of an array lies.
struct _BNNSGrid {
  var size: [Int], stride: [Int], extent: Int
  /// The dimension whose neighbours lie next to each other.
  let innermost: Int
  init(layout: BNNSDataLayout, size: [Int], stride given: [Int]) {
    // The first distance always belongs to the numbers closest together. In the layouts that say "first major" those are the last dimension's.
    let backwards = layout.rawValue & 0x8001 == 0x8001, order = backwards ? Array(size.indices.reversed()) : Array(size.indices)
    self.size = size; stride = size; extent = 1; innermost = order.first ?? 0
    for (k, axis) in order.enumerated() {
      let s = k < given.count && given[k] != 0 ? given[k] : extent
      stride[axis] = s; extent = max(extent, s * size[axis])
    }
  }
  var count: Int { size.reduce(1, *) }
  /// The places of all numbers, the last dimension running fastest.
  var places: [Int] {
    var all = [0]
    for (n, s) in zip(size, stride) { var next: [Int] = []; next.reserveCapacity(all.count * n); for a in all { for i in 0..<n { next.append(a + i * s) } }; all = next }
    return all
  }
}

public struct BNNSNDArrayDescriptor {
  public var flags = BNNSNDArrayFlagBackpropSet, layout = BNNSDataLayoutVector, size: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0), stride: (Int, Int, Int, Int, Int, Int, Int, Int) = (0, 0, 0, 0, 0, 0, 0, 0)
  public var data: UnsafeMutableRawPointer?, data_type = BNNSDataType.float, table_data: UnsafeMutableRawPointer?, table_data_type = BNNSDataType.float, data_scale: Float = 1, data_bias: Float = 0
  public init() {}
  public init(flags: BNNSNDArrayFlags, layout: BNNSDataLayout, size: (Int, Int, Int, Int, Int, Int, Int, Int), stride: (Int, Int, Int, Int, Int, Int, Int, Int), data: UnsafeMutableRawPointer?, data_type: BNNSDataType, table_data: UnsafeMutableRawPointer?, table_data_type: BNNSDataType, data_scale: Float, data_bias: Float) {
    self.flags = flags; self.layout = layout; self.size = size; self.stride = stride; self.data = data; self.data_type = data_type; self.table_data = table_data; self.table_data_type = table_data_type; self.data_scale = data_scale; self.data_bias = data_bias
  }

  public init(dataType: BNNSDataType, shape: BNNS.Shape) { layout = shape.layout; size = shape.size; stride = shape.stride; data_type = dataType }
  public init?(data: UnsafeMutableRawBufferPointer, scalarType: any BNNSScalar.Type, shape: BNNS.Shape) { self.init(data: data, scalarType: scalarType, shape: shape, batchSize: 1) }
  /// Nothing if the memory is too small for the shape.
  public init?(data: UnsafeMutableRawBufferPointer, scalarType: any BNNSScalar.Type, shape: BNNS.Shape, batchSize: Int) {
    self.init(dataType: scalarType.bnnsDataType, shape: shape)
    guard data.count >= dataSize * batchSize else { return nil }
    self.data = data.baseAddress
  }
  public init?<T: BNNSScalar>(data: UnsafeMutableBufferPointer<T>, shape: BNNS.Shape) { self.init(data: UnsafeMutableRawBufferPointer(data), scalarType: T.self, shape: shape, batchSize: 1) }
  public init?<T: BNNSScalar>(data: UnsafeMutableBufferPointer<T>, shape: BNNS.Shape, batchSize: Int) { self.init(data: UnsafeMutableRawBufferPointer(data), scalarType: T.self, shape: shape, batchSize: batchSize) }

  var rank: Int { BNNSDataLayoutGetRank(layout) }
  var grid: _BNNSGrid { .init(layout: layout, size: _list(size, rank), stride: _list(stride, rank)) }
  public var shape: BNNS.Shape { BNNS.Shape(layout: layout, size: _list(size, rank), stride: _list(stride, rank)) ?? .vector(grid.extent) }
  /// The bytes of one batch.
  public var dataSize: Int { (grid.extent * Int(data_type.rawValue & 0x7fff) + 7) / 8 }

  public static func allocateUninitialized(scalarType: any BNNSScalar.Type, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor {
    var it = BNNSNDArrayDescriptor(dataType: scalarType.bnnsDataType, shape: shape)
    it.data = .allocate(byteCount: max(1, it.dataSize * batchSize), alignment: 64); return it
  }
  public static func allocate<T: BNNSScalar>(repeating repeatedValue: T, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor {
    let it = allocateUninitialized(scalarType: T.self, shape: shape, batchSize: batchSize)
    it.data!.initializeMemory(as: T.self, repeating: repeatedValue, count: shape.batchStride * batchSize); return it
  }
  public static func allocate<C: Collection>(initializingFrom source: C, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor where C.Element: BNNSScalar {
    let it = allocateUninitialized(scalarType: C.Element.self, shape: shape, batchSize: batchSize), room = shape.batchStride * batchSize
    precondition(source.count <= room, "More numbers than the shape has room for")
    _ = UnsafeMutableBufferPointer(start: it.data!.bindMemory(to: C.Element.self, capacity: room), count: room).initialize(from: source); return it
  }
  static func filled<T: BNNSScalar>(_ shape: BNNS.Shape, _ batchSize: Int, _ next: () -> T) -> BNNSNDArrayDescriptor { allocate(initializingFrom: (0..<shape.batchStride * batchSize).map { _ in next() }, shape: shape, batchSize: batchSize) }
  public static func allocate<Scalar: BNNSScalar & BinaryFloatingPoint>(randomIn range: ClosedRange<Scalar>, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor where Scalar.RawSignificand: FixedWidthInteger { filled(shape, batchSize) { Scalar.random(in: range) } }
  public static func allocate<Scalar: BNNSScalar & FixedWidthInteger>(randomIn range: ClosedRange<Scalar>, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor { filled(shape, batchSize) { Scalar.random(in: range) } }
  public static func allocate<Scalar: BNNSScalar & BinaryFloatingPoint, Generator: RandomNumberGenerator>(randomIn range: ClosedRange<Scalar>, using generator: inout Generator, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor where Scalar.RawSignificand: FixedWidthInteger { filled(shape, batchSize) { Scalar.random(in: range, using: &generator) } }
  public static func allocate<Scalar: BNNSScalar & FixedWidthInteger, Generator: RandomNumberGenerator>(randomIn range: ClosedRange<Scalar>, using generator: inout Generator, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor { filled(shape, batchSize) { Scalar.random(in: range, using: &generator) } }
  public static func allocate<Scalar: BNNSScalar & BinaryFloatingPoint>(randomUniformUsing generator: BNNS.RandomGenerator, range: ClosedRange<Scalar>, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor? { filled(shape, batchSize) { min(range.upperBound, range.lowerBound + Scalar(generator.unit()) * (range.upperBound - range.lowerBound)) } }
  public static func allocate<Scalar: BNNSScalar & FixedWidthInteger>(randomUniformUsing generator: BNNS.RandomGenerator, range: ClosedRange<Scalar>, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor? { filled(shape, batchSize) { generator.with { Scalar.random(in: range, using: &$0) } } }
  public static func allocate<Scalar: BNNSScalar & BinaryFloatingPoint>(randomNormalUsing generator: BNNS.RandomGenerator, mean: Scalar, standardDeviation: Scalar, shape: BNNS.Shape, batchSize: Int = 1) -> BNNSNDArrayDescriptor? { filled(shape, batchSize) { mean + standardDeviation * Scalar(generator.normal()) } }
  public func deallocate() { data?.deallocate() }
  /// The memory as it lies there, gaps included. Nothing if it holds another type.
  public func makeArray<T: BNNSScalar>(of scalarType: T.Type, batchSize: Int = 1) -> [T]? {
    guard let data, T.bnnsDataType == data_type else { return nil }
    let n = grid.extent * batchSize
    return Array(UnsafeBufferPointer(start: UnsafePointer(data.assumingMemoryBound(to: T.self)), count: n))
  }
}
public func BNNSNDArrayGetDataSize(_ array: UnsafePointer<BNNSNDArrayDescriptor>) -> Int { array.pointee.dataSize }
