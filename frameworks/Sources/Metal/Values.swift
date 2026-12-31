import Foundation

// Metal's enums and option sets. The numbers are part of Metal's documented interface: shaders' libraries and the engine use them too.

public enum MTLPixelFormat: UInt, Sendable {
  case unspecialized = 263
  case invalid = 0, a8Unorm = 1, r8Unorm = 10, r8Unorm_srgb = 11, r8Snorm = 12, r8Uint = 13, r8Sint = 14, r16Unorm = 20, r16Snorm = 22, r16Uint = 23
  case r16Sint = 24, r16Float = 25, rg8Unorm = 30, rg8Unorm_srgb = 31, rg8Snorm = 32, rg8Uint = 33, rg8Sint = 34, b5g6r5Unorm = 40, a1bgr5Unorm = 41
  case abgr4Unorm = 42, bgr5A1Unorm = 43, r32Uint = 53, r32Sint = 54, r32Float = 55, rg16Unorm = 60, rg16Snorm = 62, rg16Uint = 63, rg16Sint = 64
  case rg16Float = 65, rgba8Unorm = 70, rgba8Unorm_srgb = 71, rgba8Snorm = 72, rgba8Uint = 73, rgba8Sint = 74, bgra8Unorm = 80, bgra8Unorm_srgb = 81
  case rgb10a2Unorm = 90, rgb10a2Uint = 91, rg11b10Float = 92, rgb9e5Float = 93, bgr10a2Unorm = 94, rg32Uint = 103, rg32Sint = 104, rg32Float = 105
  case rgba16Unorm = 110, rgba16Snorm = 112, rgba16Uint = 113, rgba16Sint = 114, rgba16Float = 115, rgba32Uint = 123, rgba32Sint = 124
  case rgba32Float = 125, bc1_rgba = 130, bc1_rgba_srgb = 131, bc2_rgba = 132, bc2_rgba_srgb = 133, bc3_rgba = 134, bc3_rgba_srgb = 135
  case bc4_rUnorm = 140, bc4_rSnorm = 141, bc5_rgUnorm = 142, bc5_rgSnorm = 143, bc6H_rgbFloat = 150, bc6H_rgbuFloat = 151, bc7_rgbaUnorm = 152
  case bc7_rgbaUnorm_srgb = 153, pvrtc_rgb_2bpp = 160, pvrtc_rgb_2bpp_srgb = 161, pvrtc_rgb_4bpp = 162, pvrtc_rgb_4bpp_srgb = 163
  case pvrtc_rgba_2bpp = 164, pvrtc_rgba_2bpp_srgb = 165, pvrtc_rgba_4bpp = 166, pvrtc_rgba_4bpp_srgb = 167, eac_r11Unorm = 170, eac_r11Snorm = 172
  case eac_rg11Unorm = 174, eac_rg11Snorm = 176, eac_rgba8 = 178, eac_rgba8_srgb = 179, etc2_rgb8 = 180, etc2_rgb8_srgb = 181, etc2_rgb8a1 = 182
  case etc2_rgb8a1_srgb = 183, astc_4x4_srgb = 186, astc_5x4_srgb = 187, astc_5x5_srgb = 188, astc_6x5_srgb = 189, astc_6x6_srgb = 190
  case astc_8x5_srgb = 192, astc_8x6_srgb = 193, astc_8x8_srgb = 194, astc_10x5_srgb = 195, astc_10x6_srgb = 196, astc_10x8_srgb = 197
  case astc_10x10_srgb = 198, astc_12x10_srgb = 199, astc_12x12_srgb = 200, astc_4x4_ldr = 204, astc_5x4_ldr = 205, astc_5x5_ldr = 206
  case astc_6x5_ldr = 207, astc_6x6_ldr = 208, astc_8x5_ldr = 210, astc_8x6_ldr = 211, astc_8x8_ldr = 212, astc_10x5_ldr = 213, astc_10x6_ldr = 214
  case astc_10x8_ldr = 215, astc_10x10_ldr = 216, astc_12x10_ldr = 217, astc_12x12_ldr = 218, astc_4x4_hdr = 222, astc_5x4_hdr = 223
  case astc_5x5_hdr = 224, astc_6x5_hdr = 225, astc_6x6_hdr = 226, astc_8x5_hdr = 228, astc_8x6_hdr = 229, astc_8x8_hdr = 230, astc_10x5_hdr = 231
  case astc_10x6_hdr = 232, astc_10x8_hdr = 233, astc_10x10_hdr = 234, astc_12x10_hdr = 235, astc_12x12_hdr = 236, gbgr422 = 240, bgrg422 = 241
  case depth16Unorm = 250, depth32Float = 252, stencil8 = 253, depth24Unorm_stencil8 = 255, depth32Float_stencil8 = 260, x32_stencil8 = 261
  case x24_stencil8 = 262, bgra10_xr = 552, bgra10_xr_srgb = 553, bgr10_xr = 554, bgr10_xr_srgb = 555
}
public enum MTLVertexFormat: UInt, Sendable {
  case invalid = 0, uchar2 = 1, uchar3 = 2, uchar4 = 3, char2 = 4, char3 = 5, char4 = 6, uchar2Normalized = 7, uchar3Normalized = 8
  case uchar4Normalized = 9, char2Normalized = 10, char3Normalized = 11, char4Normalized = 12, ushort2 = 13, ushort3 = 14, ushort4 = 15, short2 = 16
  case short3 = 17, short4 = 18, ushort2Normalized = 19, ushort3Normalized = 20, ushort4Normalized = 21, short2Normalized = 22
  case short3Normalized = 23, short4Normalized = 24, half2 = 25, half3 = 26, half4 = 27, float = 28, float2 = 29, float3 = 30, float4 = 31, int = 32
  case int2 = 33, int3 = 34, int4 = 35, uint = 36, uint2 = 37, uint3 = 38, uint4 = 39, int1010102Normalized = 40, uint1010102Normalized = 41
  case uchar4Normalized_bgra = 42, uchar = 45, char = 46, ucharNormalized = 47, charNormalized = 48, ushort = 49, short = 50, ushortNormalized = 51
  case shortNormalized = 52, half = 53, floatRG11B10 = 54, floatRGB9E5 = 55
}
public enum MTLAttributeFormat: UInt, Sendable {
  case invalid = 0, uchar2 = 1, uchar3 = 2, uchar4 = 3, char2 = 4, char3 = 5, char4 = 6, uchar2Normalized = 7, uchar3Normalized = 8
  case uchar4Normalized = 9, char2Normalized = 10, char3Normalized = 11, char4Normalized = 12, ushort2 = 13, ushort3 = 14, ushort4 = 15, short2 = 16
  case short3 = 17, short4 = 18, ushort2Normalized = 19, ushort3Normalized = 20, ushort4Normalized = 21, short2Normalized = 22
  case short3Normalized = 23, short4Normalized = 24, half2 = 25, half3 = 26, half4 = 27, float = 28, float2 = 29, float3 = 30, float4 = 31, int = 32
  case int2 = 33, int3 = 34, int4 = 35, uint = 36, uint2 = 37, uint3 = 38, uint4 = 39, int1010102Normalized = 40, uint1010102Normalized = 41
  case uchar4Normalized_bgra = 42, uchar = 45, char = 46, ucharNormalized = 47, charNormalized = 48, ushort = 49, short = 50, ushortNormalized = 51
  case shortNormalized = 52, half = 53, floatRG11B10 = 54, floatRGB9E5 = 55
}
public enum MTLDataType: UInt, Sendable {
  case none = 0, `struct` = 1, array = 2, float = 3, float2 = 4, float3 = 5, float4 = 6, float2x2 = 7, float2x3 = 8, float2x4 = 9, float3x2 = 10
  case float3x3 = 11, float3x4 = 12, float4x2 = 13, float4x3 = 14, float4x4 = 15, half = 16, half2 = 17, half3 = 18, half4 = 19, half2x2 = 20
  case half2x3 = 21, half2x4 = 22, half3x2 = 23, half3x3 = 24, half3x4 = 25, half4x2 = 26, half4x3 = 27, half4x4 = 28, int = 29, int2 = 30
  case int3 = 31, int4 = 32, uint = 33, uint2 = 34, uint3 = 35, uint4 = 36, short = 37, short2 = 38, short3 = 39, short4 = 40, ushort = 41
  case ushort2 = 42, ushort3 = 43, ushort4 = 44, char = 45, char2 = 46, char3 = 47, char4 = 48, uchar = 49, uchar2 = 50, uchar3 = 51, uchar4 = 52
  case bool = 53, bool2 = 54, bool3 = 55, bool4 = 56, texture = 58, sampler = 59, pointer = 60, r8Unorm = 62, r8Snorm = 63, r16Unorm = 64
  case r16Snorm = 65, rg8Unorm = 66, rg8Snorm = 67, rg16Unorm = 68, rg16Snorm = 69, rgba8Unorm = 70, rgba8Unorm_srgb = 71, rgba8Snorm = 72
  case rgba16Unorm = 73, rgba16Snorm = 74, rgb10a2Unorm = 75, rg11b10Float = 76, rgb9e5Float = 77, renderPipeline = 78, computePipeline = 79
  case indirectCommandBuffer = 80, long = 81, long2 = 82, long3 = 83, long4 = 84, ulong = 85, ulong2 = 86, ulong3 = 87, ulong4 = 88
  case visibleFunctionTable = 115, intersectionFunctionTable = 116, primitiveAccelerationStructure = 117, instanceAccelerationStructure = 118
  case bfloat = 121, bfloat2 = 122, bfloat3 = 123, bfloat4 = 124, depthStencilState = 139, tensor = 140
}
public enum MTLTextureType: UInt, Sendable {
  case type1D = 0, type1DArray = 1, type2D = 2, type2DArray = 3, type2DMultisample = 4, typeCube = 5, typeCubeArray = 6, type3D = 7
  case type2DMultisampleArray = 8, typeTextureBuffer = 9
}
public enum MTLTextureCompressionType: Int, Sendable { case lossless = 0, lossy = 1 }
public enum MTLTextureSwizzle: UInt8, Sendable { case zero = 0, one = 1, red = 2, green = 3, blue = 4, alpha = 5 }
public enum MTLStorageMode: UInt, Sendable { case shared = 0, managed = 1, `private` = 2, memoryless = 3 }
public enum MTLCPUCacheMode: UInt, Sendable { case defaultCache = 0, writeCombined = 1 }
public enum MTLHazardTrackingMode: UInt, Sendable { case `default` = 0, untracked = 1, tracked = 2 }
public enum MTLPurgeableState: UInt, Sendable { case keepCurrent = 1, nonVolatile = 2, volatile = 3, empty = 4 }
public enum MTLLoadAction: UInt, Sendable { case dontCare = 0, load = 1, clear = 2 }
public enum MTLStoreAction: UInt, Sendable {
  case dontCare = 0, store = 1, multisampleResolve = 2, storeAndMultisampleResolve = 3, unknown = 4, customSampleDepthStore = 5
}
public enum MTLMultisampleDepthResolveFilter: UInt, Sendable { case sample0 = 0, min = 1, max = 2 }
public enum MTLMultisampleStencilResolveFilter: UInt, Sendable { case sample0 = 0, depthResolvedSample = 1 }
public enum MTLBlendFactor: UInt, Sendable {
  case unspecialized = 19
  case zero = 0, one = 1, sourceColor = 2, oneMinusSourceColor = 3, sourceAlpha = 4, oneMinusSourceAlpha = 5, destinationColor = 6
  case oneMinusDestinationColor = 7, destinationAlpha = 8, oneMinusDestinationAlpha = 9, sourceAlphaSaturated = 10, blendColor = 11
  case oneMinusBlendColor = 12, blendAlpha = 13, oneMinusBlendAlpha = 14, source1Color = 15, oneMinusSource1Color = 16, source1Alpha = 17
  case oneMinusSource1Alpha = 18
}
public enum MTLBlendOperation: UInt, Sendable { case add = 0, subtract = 1, reverseSubtract = 2, min = 3, max = 4, unspecialized = 5 }
public enum MTLPrimitiveType: UInt, Sendable { case point = 0, line = 1, lineStrip = 2, triangle = 3, triangleStrip = 4 }
public enum MTLPrimitiveTopologyClass: UInt, Sendable { case unspecified = 0, point = 1, line = 2, triangle = 3 }
public enum MTLIndexType: UInt, Sendable { case uint16 = 0, uint32 = 1 }
public enum MTLCullMode: UInt, Sendable { case none = 0, front = 1, back = 2 }
public enum MTLWinding: UInt, Sendable { case clockwise = 0, counterClockwise = 1 }
public enum MTLTriangleFillMode: UInt, Sendable { case fill = 0, lines = 1 }
public enum MTLDepthClipMode: UInt, Sendable { case clip = 0, clamp = 1 }
public enum MTLVisibilityResultMode: UInt, Sendable { case disabled = 0, boolean = 1, counting = 2 }
public enum MTLVisibilityResultType: Int, Sendable { case reset = 0, accumulate = 1 }
public enum MTLCompareFunction: UInt, Sendable { case never = 0, less = 1, equal = 2, lessEqual = 3, greater = 4, notEqual = 5, greaterEqual = 6, always = 7 }
public enum MTLStencilOperation: UInt, Sendable {
  case keep = 0, zero = 1, replace = 2, incrementClamp = 3, decrementClamp = 4, invert = 5, incrementWrap = 6, decrementWrap = 7
}
public enum MTLSamplerMinMagFilter: UInt, Sendable { case nearest = 0, linear = 1 }
public enum MTLSamplerMipFilter: UInt, Sendable { case notMipmapped = 0, nearest = 1, linear = 2 }
public enum MTLSamplerAddressMode: UInt, Sendable {
  case clampToEdge = 0, mirrorClampToEdge = 1, `repeat` = 2, mirrorRepeat = 3, clampToZero = 4, clampToBorderColor = 5
}
public enum MTLSamplerBorderColor: UInt, Sendable { case transparentBlack = 0, opaqueBlack = 1, opaqueWhite = 2 }
public enum MTLSamplerReductionMode: UInt, Sendable { case weightedAverage = 0, minimum = 1, maximum = 2 }
public enum MTLVertexStepFunction: UInt, Sendable { case constant = 0, perVertex = 1, perInstance = 2, perPatch = 3, perPatchControlPoint = 4 }
public enum MTLStepFunction: UInt, Sendable {
  case constant = 0, perVertex = 1, perInstance = 2, perPatch = 3, perPatchControlPoint = 4, threadPositionInGridX = 5, threadPositionInGridY = 6
  case threadPositionInGridXIndexed = 7, threadPositionInGridYIndexed = 8
}
public enum MTLTessellationFactorFormat: UInt, Sendable { case half = 0 }
public enum MTLTessellationControlPointIndexType: UInt, Sendable { case none = 0, uint16 = 1, uint32 = 2 }
public enum MTLTessellationFactorStepFunction: UInt, Sendable { case constant = 0, perPatch = 1, perInstance = 2, perPatchAndPerInstance = 3 }
public enum MTLTessellationPartitionMode: UInt, Sendable { case pow2 = 0, integer = 1, fractionalOdd = 2, fractionalEven = 3 }
public enum MTLPatchType: UInt, Sendable { case none = 0, triangle = 1, quad = 2 }
public enum MTLCommandBufferStatus: UInt, Sendable { case notEnqueued = 0, enqueued = 1, committed = 2, scheduled = 3, completed = 4, error = 5 }
public enum MTLCommandEncoderErrorState: Int, Sendable { case unknown = 0, completed = 1, affected = 2, pending = 3, faulted = 4 }
public enum MTLDispatchType: UInt, Sendable { case serial = 0, concurrent = 1 }
public enum MTLMutability: UInt, Sendable { case `default` = 0, mutable = 1, immutable = 2 }
public enum MTLShaderValidation: Int, Sendable { case `default` = 0, enabled = 1, disabled = 2 }
public enum MTLGPUFamily: Int, Sendable {
  case apple1 = 1001, apple2 = 1002, apple3 = 1003, apple4 = 1004, apple5 = 1005, apple6 = 1006, apple7 = 1007, apple8 = 1008, apple9 = 1009
  case apple10 = 1010, apple11 = 1011, mac1 = 2001, mac2 = 2002, common1 = 3001, common2 = 3002, common3 = 3003, macCatalyst1 = 4001
  case macCatalyst2 = 4002, metal3 = 5001, metal4 = 5002
}
public enum MTLFeatureSet: UInt, Sendable {
  case iOS_GPUFamily1_v1 = 0, iOS_GPUFamily2_v1 = 1, iOS_GPUFamily1_v2 = 2, iOS_GPUFamily2_v2 = 3, iOS_GPUFamily3_v1 = 4, iOS_GPUFamily1_v3 = 5
  case iOS_GPUFamily2_v3 = 6, iOS_GPUFamily3_v2 = 7, iOS_GPUFamily1_v4 = 8, iOS_GPUFamily2_v4 = 9, iOS_GPUFamily3_v3 = 10, iOS_GPUFamily4_v1 = 11
  case iOS_GPUFamily1_v5 = 12, iOS_GPUFamily2_v5 = 13, iOS_GPUFamily3_v4 = 14, iOS_GPUFamily4_v2 = 15, iOS_GPUFamily5_v1 = 16
}
public enum MTLArgumentBuffersTier: UInt, Sendable { case tier1 = 0, tier2 = 1 }
public enum MTLReadWriteTextureTier: UInt, Sendable { case tierNone = 0, tier1 = 1, tier2 = 2 }
public enum MTLDeviceLocation: UInt, Sendable { case builtIn = 0, slot = 1, external = 2, unspecified = 18446744073709551615 }
public enum MTLCounterSamplingPoint: UInt, Sendable {
  case atStageBoundary = 0, atDrawBoundary = 1, atDispatchBoundary = 2, atTileDispatchBoundary = 3, atBlitBoundary = 4
}
public enum MTLSparsePageSize: Int, Sendable { case size16 = 101, size64 = 102, size256 = 103 }
public enum MTLFunctionType: UInt, Sendable { case vertex = 1, fragment = 2, kernel = 3, visible = 5, intersection = 6, mesh = 7, object = 8 }
public enum MTLLibraryType: Int, Sendable { case executable = 0, dynamic = 1 }
public enum MTLLibraryOptimizationLevel: Int, Sendable { case `default` = 0, size = 1 }
public enum MTLMathMode: Int, Sendable { case safe = 0, relaxed = 1, fast = 2 }
public enum MTLMathFloatingPointFunctions: Int, Sendable { case fast = 0, precise = 1 }
public enum MTLCompileSymbolVisibility: Int, Sendable { case `default` = 0, hidden = 1 }
public enum MTLLanguageVersion: UInt, Sendable {
  case version1_0 = 65536, version1_1 = 65537, version1_2 = 65538, version2_0 = 131072, version2_1 = 131073, version2_2 = 131074
  case version2_3 = 131075, version2_4 = 131076, version3_0 = 196608, version3_1 = 196609, version3_2 = 196610, version4_0 = 262144
  case version4_1 = 262145
}
public enum MTLHeapType: Int, Sendable { case automatic = 0, placement = 1, sparse = 2 }
public enum MTLBindingType: Int, Sendable {
  case buffer = 0, threadgroupMemory = 1, texture = 2, sampler = 3, imageblockData = 16, imageblock = 17, visibleFunctionTable = 24
  case primitiveAccelerationStructure = 25, instanceAccelerationStructure = 26, intersectionFunctionTable = 27, objectPayload = 34, tensor = 37
}
public enum MTLArgumentType: UInt, Sendable {
  case buffer = 0, threadgroupMemory = 1, texture = 2, sampler = 3, imageblockData = 16, imageblock = 17, visibleFunctionTable = 24
  case primitiveAccelerationStructure = 25, instanceAccelerationStructure = 26, intersectionFunctionTable = 27
}
public enum MTLBindingAccess: UInt, Sendable { case readOnly = 0, readWrite = 1, writeOnly = 2 }
public enum MTLLogLevel: Int, Sendable { case undefined = 0, debug = 1, info = 2, notice = 3, error = 4, fault = 5 }
public enum MTLCaptureDestination: Int, Sendable { case developerTools = 1, gpuTraceDocument = 2 }
public struct MTLTextureUsage: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let unknown: Self = [], shaderRead = Self(rawValue: 1), shaderWrite = Self(rawValue: 2), renderTarget = Self(rawValue: 4)
  public static let pixelFormatView = Self(rawValue: 16), shaderAtomic = Self(rawValue: 32)
}
public struct MTLResourceOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let cpuCacheModeDefaultCache: Self = [], storageModeShared: Self = [], cpuCacheModeWriteCombined = Self(rawValue: 1)
  public static let storageModeManaged = Self(rawValue: 16), storageModePrivate = Self(rawValue: 32), storageModeMemoryless = Self(rawValue: 48)
  public static let hazardTrackingModeUntracked = Self(rawValue: 256), hazardTrackingModeTracked = Self(rawValue: 512)
}
public struct MTLColorWriteMask: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let alpha = Self(rawValue: 1), blue = Self(rawValue: 2), green = Self(rawValue: 4), red = Self(rawValue: 8), all = Self(rawValue: 15), unspecialized = Self(rawValue: 16)
}
public struct MTLStoreActionOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let customSamplePositions = Self(rawValue: 1)
}
public struct MTLPipelineOption: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let argumentInfo = Self(rawValue: 1), bindingInfo = Self(rawValue: 1), bufferTypeInfo = Self(rawValue: 2)
  public static let failOnBinaryArchiveMiss = Self(rawValue: 4)
}
public struct MTLRenderStages: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let vertex = Self(rawValue: 1), fragment = Self(rawValue: 2), tile = Self(rawValue: 4), object = Self(rawValue: 8), mesh = Self(rawValue: 16)
}
public struct MTLResourceUsage: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let read = Self(rawValue: 1), write = Self(rawValue: 2), sample = Self(rawValue: 4)
}
public struct MTLBarrierScope: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let buffers = Self(rawValue: 1), textures = Self(rawValue: 2), renderTargets = Self(rawValue: 4)
}
public struct MTLBlitOption: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let depthFromDepthStencil = Self(rawValue: 1), stencilFromDepthStencil = Self(rawValue: 2), rowLinearPVRTC = Self(rawValue: 4)
}
public struct MTLIndirectCommandType: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let draw = Self(rawValue: 1), drawIndexed = Self(rawValue: 2), drawPatches = Self(rawValue: 4), drawIndexedPatches = Self(rawValue: 8)
  public static let concurrentDispatch = Self(rawValue: 32), concurrentDispatchThreads = Self(rawValue: 64), drawMeshThreadgroups = Self(rawValue: 128)
  public static let drawMeshThreads = Self(rawValue: 256)
}
public struct MTLFunctionOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let compileToBinary = Self(rawValue: 1), storeFunctionInMetalPipelinesScript = Self(rawValue: 2), failOnBinaryArchiveMiss = Self(rawValue: 4)
  public static let pipelineIndependent = Self(rawValue: 8)
}
public struct MTLCommandBufferErrorOption: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let encoderExecutionStatus = Self(rawValue: 1)
}
public typealias MTLArgumentAccess = MTLBindingAccess

// Structs of C: no Equatable, as many apps add that themselves.
public struct MTLOrigin: Sendable { public var x, y, z: Int; public init(x: Int, y: Int, z: Int) { self.x = x; self.y = y; self.z = z }; public init() { self.init(x: 0, y: 0, z: 0) } }
public struct MTLSize: Sendable { public var width, height, depth: Int; public init(width: Int, height: Int, depth: Int) { self.width = width; self.height = height; self.depth = depth }; public init() { self.init(width: 0, height: 0, depth: 0) } }
public struct MTLRegion: Sendable { public var origin: MTLOrigin, size: MTLSize; public init(origin: MTLOrigin, size: MTLSize) { self.origin = origin; self.size = size }; public init() { self.init(origin: .init(), size: .init()) } }
public func MTLOriginMake(_ x: Int, _ y: Int, _ z: Int) -> MTLOrigin { .init(x: x, y: y, z: z) }
public func MTLSizeMake(_ width: Int, _ height: Int, _ depth: Int) -> MTLSize { .init(width: width, height: height, depth: depth) }
public func MTLRegionMake1D(_ x: Int, _ width: Int) -> MTLRegion { .init(origin: .init(x: x, y: 0, z: 0), size: .init(width: width, height: 1, depth: 1)) }
public func MTLRegionMake2D(_ x: Int, _ y: Int, _ width: Int, _ height: Int) -> MTLRegion { .init(origin: .init(x: x, y: y, z: 0), size: .init(width: width, height: height, depth: 1)) }
public func MTLRegionMake3D(_ x: Int, _ y: Int, _ z: Int, _ width: Int, _ height: Int, _ depth: Int) -> MTLRegion { .init(origin: .init(x: x, y: y, z: z), size: .init(width: width, height: height, depth: depth)) }
public struct MTLClearColor: Sendable {
  public var red: Double; public var green: Double; public var blue: Double; public var alpha: Double
  public init(red: Double, green: Double, blue: Double, alpha: Double) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha }
  public init() { self.init(red: 0, green: 0, blue: 0, alpha: 0) }
}
public struct MTLViewport: Sendable {
  public var originX: Double; public var originY: Double; public var width: Double; public var height: Double; public var znear: Double; public var zfar: Double
  public init(originX: Double, originY: Double, width: Double, height: Double, znear: Double, zfar: Double) { self.originX = originX; self.originY = originY; self.width = width; self.height = height; self.znear = znear; self.zfar = zfar }
  public init() { self.init(originX: 0, originY: 0, width: 0, height: 0, znear: 0, zfar: 0) }
}
public struct MTLScissorRect: Sendable {
  public var x: Int; public var y: Int; public var width: Int; public var height: Int
  public init(x: Int, y: Int, width: Int, height: Int) { self.x = x; self.y = y; self.width = width; self.height = height }
  public init() { self.init(x: 0, y: 0, width: 0, height: 0) }
}
public struct MTLSamplePosition: Sendable {
  public var x: Float; public var y: Float
  public init(x: Float, y: Float) { self.x = x; self.y = y }
  public init() { self.init(x: 0, y: 0) }
}
public struct MTLSizeAndAlign: Sendable {
  public var size: Int; public var align: Int
  public init(size: Int, align: Int) { self.size = size; self.align = align }
  public init() { self.init(size: 0, align: 0) }
}
public struct MTLVertexAmplificationViewMapping: Sendable {
  public var viewportArrayIndexOffset: UInt32; public var renderTargetArrayIndexOffset: UInt32
  public init(viewportArrayIndexOffset: UInt32, renderTargetArrayIndexOffset: UInt32) { self.viewportArrayIndexOffset = viewportArrayIndexOffset; self.renderTargetArrayIndexOffset = renderTargetArrayIndexOffset }
  public init() { self.init(viewportArrayIndexOffset: 0, renderTargetArrayIndexOffset: 0) }
}
public struct MTLDrawPrimitivesIndirectArguments: Sendable {
  public var vertexCount: UInt32; public var instanceCount: UInt32; public var vertexStart: UInt32; public var baseInstance: UInt32
  public init(vertexCount: UInt32, instanceCount: UInt32, vertexStart: UInt32, baseInstance: UInt32) { self.vertexCount = vertexCount; self.instanceCount = instanceCount; self.vertexStart = vertexStart; self.baseInstance = baseInstance }
  public init() { self.init(vertexCount: 0, instanceCount: 0, vertexStart: 0, baseInstance: 0) }
}
public struct MTLDrawIndexedPrimitivesIndirectArguments: Sendable {
  public var indexCount: UInt32; public var instanceCount: UInt32; public var indexStart: UInt32; public var baseVertex: Int32; public var baseInstance: UInt32
  public init(indexCount: UInt32, instanceCount: UInt32, indexStart: UInt32, baseVertex: Int32, baseInstance: UInt32) { self.indexCount = indexCount; self.instanceCount = instanceCount; self.indexStart = indexStart; self.baseVertex = baseVertex; self.baseInstance = baseInstance }
  public init() { self.init(indexCount: 0, instanceCount: 0, indexStart: 0, baseVertex: 0, baseInstance: 0) }
}
public struct MTLDrawPatchIndirectArguments: Sendable {
  public var patchCount: UInt32; public var instanceCount: UInt32; public var patchStart: UInt32; public var baseInstance: UInt32
  public init(patchCount: UInt32, instanceCount: UInt32, patchStart: UInt32, baseInstance: UInt32) { self.patchCount = patchCount; self.instanceCount = instanceCount; self.patchStart = patchStart; self.baseInstance = baseInstance }
  public init() { self.init(patchCount: 0, instanceCount: 0, patchStart: 0, baseInstance: 0) }
}
public struct MTLDispatchThreadgroupsIndirectArguments: Sendable {
  public var threadgroupsPerGrid: (UInt32, UInt32, UInt32)
  public init(threadgroupsPerGrid: (UInt32, UInt32, UInt32)) { self.threadgroupsPerGrid = threadgroupsPerGrid }
  public init() { self.init(threadgroupsPerGrid: (0, 0, 0)) }
}
public struct MTLDispatchThreadsIndirectArguments: Sendable {
  public var threadsPerGrid: (UInt32, UInt32, UInt32); public var threadsPerThreadgroup: (UInt32, UInt32, UInt32)
  public init(threadsPerGrid: (UInt32, UInt32, UInt32), threadsPerThreadgroup: (UInt32, UInt32, UInt32)) { self.threadsPerGrid = threadsPerGrid; self.threadsPerThreadgroup = threadsPerThreadgroup }
  public init() { self.init(threadsPerGrid: (0, 0, 0), threadsPerThreadgroup: (0, 0, 0)) }
}
public struct MTLStageInRegionIndirectArguments: Sendable {
  public var stageInOrigin: (UInt32, UInt32, UInt32); public var stageInSize: (UInt32, UInt32, UInt32)
  public init(stageInOrigin: (UInt32, UInt32, UInt32), stageInSize: (UInt32, UInt32, UInt32)) { self.stageInOrigin = stageInOrigin; self.stageInSize = stageInSize }
  public init() { self.init(stageInOrigin: (0, 0, 0), stageInSize: (0, 0, 0)) }
}
public struct MTLIndirectCommandBufferExecutionRange: Sendable {
  public var location: UInt32; public var length: UInt32
  public init(location: UInt32, length: UInt32) { self.location = location; self.length = length }
  public init() { self.init(location: 0, length: 0) }
}
public struct MTLQuadTessellationFactorsHalf: Sendable {
  public var edgeTessellationFactor: (UInt16, UInt16, UInt16, UInt16); public var insideTessellationFactor: (UInt16, UInt16)
  public init(edgeTessellationFactor: (UInt16, UInt16, UInt16, UInt16), insideTessellationFactor: (UInt16, UInt16)) { self.edgeTessellationFactor = edgeTessellationFactor; self.insideTessellationFactor = insideTessellationFactor }
  public init() { self.init(edgeTessellationFactor: (0, 0, 0, 0), insideTessellationFactor: (0, 0)) }
}
public struct MTLPackedFloatQuaternion: Sendable {
  public var x: Float; public var y: Float; public var z: Float; public var w: Float
  public init(x: Float, y: Float, z: Float, w: Float) { self.x = x; self.y = y; self.z = z; self.w = w }
  public init() { self.init(x: 0, y: 0, z: 0, w: 0) }
}
public struct MTLTriangleTessellationFactorsHalf: Sendable {
  public var edgeTessellationFactor: (UInt16, UInt16, UInt16); public var insideTessellationFactor: UInt16
  public init(edgeTessellationFactor: (UInt16, UInt16, UInt16), insideTessellationFactor: UInt16) { self.edgeTessellationFactor = edgeTessellationFactor; self.insideTessellationFactor = insideTessellationFactor }
  public init() { self.init(edgeTessellationFactor: (0, 0, 0), insideTessellationFactor: 0) }
}
public struct MTLTextureSwizzleChannels: Sendable {
  public var red, green, blue, alpha: MTLTextureSwizzle
  public init(red: MTLTextureSwizzle, green: MTLTextureSwizzle, blue: MTLTextureSwizzle, alpha: MTLTextureSwizzle) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha }
  public init() { self.init(red: .zero, green: .zero, blue: .zero, alpha: .zero) }
  var plain: Bool { red == .red && green == .green && blue == .blue && alpha == .alpha }
}
public struct _MTLPackedFloat3: Sendable {
  public var x, y, z: Float
  public var elements: (Float, Float, Float) { get { (x, y, z) } set { (x, y, z) = newValue } }
  public init(_ x: Float, _ y: Float, _ z: Float) { self.x = x; self.y = y; self.z = z }
  public init() { self.init(0, 0, 0) }
  @_disfavoredOverload public subscript(i: Int) -> Float { get { i == 0 ? x : i == 1 ? y : z } set { if i == 0 { x = newValue } else if i == 1 { y = newValue } else { z = newValue } } }
}
public struct _MTLPackedFloat4x3: Sendable {
  public var columns: (MTLPackedFloat3, MTLPackedFloat3, MTLPackedFloat3, MTLPackedFloat3)
  public init(columns: (MTLPackedFloat3, MTLPackedFloat3, MTLPackedFloat3, MTLPackedFloat3)) { self.columns = columns }
  public init() { columns = (.init(), .init(), .init(), .init()) }
}
public typealias MTLPackedFloat3 = _MTLPackedFloat3
public typealias MTLPackedFloat4x3 = _MTLPackedFloat4x3
public typealias MTLCoordinate2D = MTLSamplePosition
public typealias MTLGPUAddress = UInt64
public typealias MTLTimestamp = UInt64
/// What an argument buffer holds for a texture, sampler or other object.
public struct MTLResourceID: Sendable { public var _impl: UInt64; public init() { _impl = 0 }; public init(_impl: UInt64) { self._impl = _impl } }

public func MTLPackedFloat3Make(_ x: Float, _ y: Float, _ z: Float) -> MTLPackedFloat3 { .init(x, y, z) }
public func MTLSamplePositionMake(_ x: Float, _ y: Float) -> MTLSamplePosition { .init(x: x, y: y) }
public func MTLCoordinate2DMake(_ x: Float, _ y: Float) -> MTLCoordinate2D { .init(x: x, y: y) }
public func MTLClearColorMake(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double) -> MTLClearColor { .init(red: red, green: green, blue: blue, alpha: alpha) }
public func MTLIndirectCommandBufferExecutionRangeMake(_ location: UInt32, _ length: UInt32) -> MTLIndirectCommandBufferExecutionRange { .init(location: location, length: length) }
public var MTLBufferLayoutStrideDynamic: Int { .max }
public var MTLAttributeStrideStatic: Int { .max }

public struct MTLLibraryError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: UInt, Sendable { case unsupported = 1, `internal` = 2, compileFailure = 3, compileWarning = 4, functionNotFound = 5, fileNotFound = 6 }
  public let code: Code, text: String
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; text = userInfo[NSLocalizedDescriptionKey] as? String ?? "" }
  init(_ code: Code, _ text: String) { self.code = code; self.text = text }
  public static var errorDomain: String { "MTLLibraryErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
  public var localizedDescription: String { text }
  public static var unsupported: Code { .unsupported }
  public static var `internal`: Code { .`internal` }
  public static var compileFailure: Code { .compileFailure }
  public static var compileWarning: Code { .compileWarning }
  public static var functionNotFound: Code { .functionNotFound }
  public static var fileNotFound: Code { .fileNotFound }
}
public struct MTLCommandBufferError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: UInt, Sendable { case none = 0, `internal` = 1, timeout = 2, pageFault = 3, accessRevoked = 4, notPermitted = 7, outOfMemory = 8, invalidResource = 9, memoryless = 10, deviceRemoved = 11, stackOverflow = 12 }
  public let code: Code, text: String
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; text = userInfo[NSLocalizedDescriptionKey] as? String ?? "" }
  init(_ code: Code, _ text: String) { self.code = code; self.text = text }
  public static var errorDomain: String { "MTLCommandBufferErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
  public var localizedDescription: String { text }
  public static var none: Code { .none }
  public static var `internal`: Code { .`internal` }
  public static var timeout: Code { .timeout }
  public static var pageFault: Code { .pageFault }
  public static var accessRevoked: Code { .accessRevoked }
  public static var notPermitted: Code { .notPermitted }
  public static var outOfMemory: Code { .outOfMemory }
  public static var invalidResource: Code { .invalidResource }
  public static var memoryless: Code { .memoryless }
  public static var deviceRemoved: Code { .deviceRemoved }
  public static var stackOverflow: Code { .stackOverflow }
}
public struct MTLBinaryArchiveError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: UInt, Sendable { case none = 0, invalidFile = 1, unexpectedElement = 2, compilationFailure = 3, internalError = 4 }
  public let code: Code, text: String
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; text = userInfo[NSLocalizedDescriptionKey] as? String ?? "" }
  init(_ code: Code, _ text: String) { self.code = code; self.text = text }
  public static var errorDomain: String { "MTLBinaryArchiveDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
  public var localizedDescription: String { text }
  public static var none: Code { .none }
  public static var invalidFile: Code { .invalidFile }
  public static var unexpectedElement: Code { .unexpectedElement }
  public static var compilationFailure: Code { .compilationFailure }
  public static var internalError: Code { .internalError }
}
public struct MTLDynamicLibraryError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: UInt, Sendable { case none = 0, invalidFile = 1, compilationFailure = 2, unresolvedInstallName = 3, dependencyLoadFailure = 4, unsupported = 5 }
  public let code: Code, text: String
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; text = userInfo[NSLocalizedDescriptionKey] as? String ?? "" }
  init(_ code: Code, _ text: String) { self.code = code; self.text = text }
  public static var errorDomain: String { "MTLDynamicLibraryDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
  public var localizedDescription: String { text }
  public static var none: Code { .none }
  public static var invalidFile: Code { .invalidFile }
  public static var compilationFailure: Code { .compilationFailure }
  public static var unresolvedInstallName: Code { .unresolvedInstallName }
  public static var dependencyLoadFailure: Code { .dependencyLoadFailure }
  public static var unsupported: Code { .unsupported }
}
public let MTLLibraryErrorDomain = "MTLLibraryErrorDomain"
public let MTLCommandBufferErrorDomain = "MTLCommandBufferErrorDomain"
public let MTLBinaryArchiveDomain = "MTLBinaryArchiveDomain"
public let MTLDynamicLibraryDomain = "MTLDynamicLibraryDomain"
public let MTLCommandBufferEncoderInfoErrorKey = "MTLCommandBufferEncoderInfoErrorKey"
public enum MTLCaptureError: Int, Error, Sendable { case notSupported = 1, alreadyCapturing, invalidDescriptor }
