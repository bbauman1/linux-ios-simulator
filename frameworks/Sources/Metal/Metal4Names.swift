import Dispatch
import Foundation

// What apps describe for Metal 4. Metal4.swift does the work.

public enum MTL4BlendState: Int, Sendable { case disabled = 0, enabled, unspecialized }
public enum MTL4AlphaToOneState: Int, Sendable { case disabled = 0, enabled }
public enum MTL4AlphaToCoverageState: Int, Sendable { case disabled = 0, enabled }
public enum MTL4IndirectCommandBufferSupportState: Int, Sendable { case disabled = 0, enabled }
public enum MTL4LogicalToPhysicalColorAttachmentMappingState: Int, Sendable { case identity = 0, inherited }
public enum MTL4CompilerTaskStatus: Int, Sendable { case none = 0, scheduled, compiling, finished }
public enum MTL4CounterHeapType: Int, Sendable { case invalid = 0, timestamp }
public enum MTL4TimestampGranularity: Int, Sendable { case relaxed = 0, precise }
public enum MTLForwardProgressUsage: Int, Sendable { case automatic = 0, weak, simdGroupParallel }
public enum MTLContentionRelief: Int, Sendable { case none = 0, automatic }
public struct MTL4BinaryFunctionOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let pipelineIndependent = Self(rawValue: 2) }
public struct MTL4ShaderReflection: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let bindingInfo = Self(rawValue: 1), bufferTypeInfo = Self(rawValue: 2) }
public struct MTL4PipelineDataSetSerializerConfiguration: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let captureDescriptors = Self(rawValue: 1), captureBinaries = Self(rawValue: 2) }
public struct MTL4RenderEncoderOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let suspending = Self(rawValue: 1), resuming = Self(rawValue: 2) }
public struct MTL4VisibilityOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let device = Self(rawValue: 1), resourceAlias = Self(rawValue: 2) }
public struct MTL4BufferRange: Sendable { public var bufferAddress: MTLGPUAddress = 0, length: UInt64 = 0; public init() {}; public init(bufferAddress: MTLGPUAddress, length: UInt64) { self.bufferAddress = bufferAddress; self.length = length } }
public func MTL4BufferRangeMake(_ bufferAddress: MTLGPUAddress, _ length: UInt64) -> MTL4BufferRange { MTL4BufferRange(bufferAddress: bufferAddress, length: length) }
public struct MTL4TimestampHeapEntry: Sendable { public var timestamp: UInt64 = 0; public init() {}; public init(timestamp: UInt64) { self.timestamp = timestamp } }
public struct MTL4UpdateSparseTextureMappingOperation: Sendable { public var mode = MTLSparseTextureMappingMode.map, textureRegion = MTLRegion(), textureLevel = 0, textureSlice = 0, heapOffset = 0; public init() {}; public init(mode: MTLSparseTextureMappingMode, textureRegion: MTLRegion, textureLevel: Int, textureSlice: Int, heapOffset: Int) { self.mode = mode; self.textureRegion = textureRegion; self.textureLevel = textureLevel; self.textureSlice = textureSlice; self.heapOffset = heapOffset } }
public struct MTL4UpdateSparseBufferMappingOperation: Sendable { public var mode = MTLSparseTextureMappingMode.map, bufferRange = NSRange(), heapOffset = 0; public init() {}; public init(mode: MTLSparseTextureMappingMode, bufferRange: NSRange, heapOffset: Int) { self.mode = mode; self.bufferRange = bufferRange; self.heapOffset = heapOffset } }
public struct MTL4CopySparseTextureMappingOperation: Sendable { public var sourceRegion = MTLRegion(), sourceLevel = 0, sourceSlice = 0, destinationOrigin = MTLOrigin(), destinationLevel = 0, destinationSlice = 0; public init() {}; public init(sourceRegion: MTLRegion, sourceLevel: Int, sourceSlice: Int, destinationOrigin: MTLOrigin, destinationLevel: Int, destinationSlice: Int) { self.sourceRegion = sourceRegion; self.sourceLevel = sourceLevel; self.sourceSlice = sourceSlice; self.destinationOrigin = destinationOrigin; self.destinationLevel = destinationLevel; self.destinationSlice = destinationSlice } }
public struct MTL4CopySparseBufferMappingOperation: Sendable { public var sourceRange = NSRange(), destinationOffset = 0; public init() {}; public init(sourceRange: NSRange, destinationOffset: Int) { self.sourceRange = sourceRange; self.destinationOffset = destinationOffset } }
public let MTL4CommandQueueErrorDomain = "MTL4CommandQueueErrorDomain", MTLTensorDomain = "MTLTensorDomain"
public struct MTL4CommandQueueError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case none = 0, timeout, notPermitted, outOfMemory, accessRevoked, `internal` }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static let none = Code.none, timeout = Code.timeout, notPermitted = Code.notPermitted, outOfMemory = Code.outOfMemory, accessRevoked = Code.accessRevoked, `internal` = Code.internal
  public static var errorDomain: String { MTL4CommandQueueErrorDomain }
  public var errorCode: Int { code.rawValue }
}

// Tensors. Tensors.swift does the work

public enum MTLTensorDataType: Int, Sendable { case none = 0, float32 = 3, float16 = 16, bfloat16 = 121, int8 = 45, uint8 = 49, int16 = 37, uint16 = 41, int32 = 29, uint32 = 33, int4 = 143, uint4 = 144, int2 = 145, uint2 = 146, metalFloat8e4m3 = 147, metalFloat8e5m2 = 148, metalFloat4e2m1 = 149, metalFloat8ue8m0 = 150 }
public struct MTLTensorUsage: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let compute = Self(rawValue: 1), render = Self(rawValue: 2), machineLearning = Self(rawValue: 4) }
public struct MTLTensorError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case none = 0, internalError, invalidDescriptor }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static let none = Code.none, internalError = Code.internalError, invalidDescriptor = Code.invalidDescriptor
  public static var errorDomain: String { MTLTensorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: "The tensor's descriptor doesn't fit."] }
}
open class MTLTensorExtents: NSObject, NSCopying, @unchecked Sendable {
  public let extents: [Int]
  open var rank: Int { extents.count }
  public override init() { extents = []; super.init() }
  public init?(_ values: [Int]) { guard values.count <= 16 else { return nil }; extents = values; super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ o: Any?) -> Bool { (o as? MTLTensorExtents)?.extents == extents }
  open override var hash: Int { extents.hashValue }
}

// Descriptions

/// Which attachment a shader's color output goes to
open class MTLLogicalToPhysicalColorAttachmentMap: NSObject, NSCopying {
  var places: [Int: Int] = [:]
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.places = places; return c }
  open subscript(logicalIndex: Int) -> Int { get { places[logicalIndex] ?? logicalIndex } set { places[logicalIndex] = newValue } }
  open func reset() { places = [:] }
}
open class MTL4RenderPipelineColorAttachmentDescriptorArray: NSObject {
  var all: [Int: MTL4RenderPipelineColorAttachmentDescriptor] = [:]
  open subscript(index: Int) -> MTL4RenderPipelineColorAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition((0..<8).contains(index), "MTL4RenderPipelineColorAttachmentDescriptorArray has 8 places"); let d = MTL4RenderPipelineColorAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = newValue?.copy() as? MTL4RenderPipelineColorAttachmentDescriptor }
  }
  open func reset() { all = [:] }
}
/// Like Metal 3's, without places for samples
open class MTL4RenderPassDescriptor: NSObject, NSCopying {
  var d = MTLRenderPassDescriptor()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.d = d.copy() as! MTLRenderPassDescriptor; c.samplePositions = samplePositions; c.supportColorAttachmentMapping = supportColorAttachmentMapping; return c }
  open var colorAttachments: MTLRenderPassColorAttachmentDescriptorArray { d.colorAttachments }
  open var supportColorAttachmentMapping = false, samplePositions: [MTLSamplePosition] = []
  open var depthAttachment: MTLRenderPassDepthAttachmentDescriptor! { get { d.depthAttachment } set { d.depthAttachment = newValue } }
  open var stencilAttachment: MTLRenderPassStencilAttachmentDescriptor! { get { d.stencilAttachment } set { d.stencilAttachment = newValue } }
  open var visibilityResultBuffer: (any MTLBuffer)? { get { d.visibilityResultBuffer } set { d.visibilityResultBuffer = newValue } }
  open var visibilityResultType: MTLVisibilityResultType { get { d.visibilityResultType } set { d.visibilityResultType = newValue } }
  open var rasterizationRateMap: (any MTLRasterizationRateMap)? { get { d.rasterizationRateMap } set { d.rasterizationRateMap = newValue } }
  open var renderTargetArrayLength: Int { get { d.renderTargetArrayLength } set { d.renderTargetArrayLength = newValue } }
  open var renderTargetWidth: Int { get { d.renderTargetWidth } set { d.renderTargetWidth = newValue } }
  open var renderTargetHeight: Int { get { d.renderTargetHeight } set { d.renderTargetHeight = newValue } }
  open var imageblockSampleLength: Int { get { d.imageblockSampleLength } set { d.imageblockSampleLength = newValue } }
  open var threadgroupMemoryLength: Int { get { d.threadgroupMemoryLength } set { d.threadgroupMemoryLength = newValue } }
  open var tileWidth: Int { get { d.tileWidth } set { d.tileWidth = newValue } }
  open var tileHeight: Int { get { d.tileHeight } set { d.tileHeight = newValue } }
  open var defaultRasterSampleCount: Int { get { d.defaultRasterSampleCount } set { d.defaultRasterSampleCount = newValue } }
}
open class MTL4CommandQueueDescriptor: NSObject, NSCopying {
  open var label: String?
  open var feedbackQueue: DispatchQueue?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CommandQueueDescriptor) { let c = o; c.label = label; c.feedbackQueue = feedbackQueue }
}
open class MTL4CommandAllocatorDescriptor: NSObject, NSCopying {
  open var label: String?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CommandAllocatorDescriptor) { let c = o; c.label = label }
}
open class MTL4CommandBufferOptions: NSObject, NSCopying {
  open var logState: (any MTLLogState)?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CommandBufferOptions) { let c = o; c.logState = logState }
}
open class MTL4ArgumentTableDescriptor: NSObject, NSCopying {
  open var maxBufferBindCount: Int = 0
  open var maxTextureBindCount: Int = 0
  open var maxSamplerStateBindCount: Int = 0
  open var initializeBindings: Bool = false
  open var supportAttributeStrides: Bool = false
  open var label: String?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4ArgumentTableDescriptor) { let c = o; c.maxBufferBindCount = maxBufferBindCount; c.maxTextureBindCount = maxTextureBindCount; c.maxSamplerStateBindCount = maxSamplerStateBindCount; c.initializeBindings = initializeBindings; c.supportAttributeStrides = supportAttributeStrides; c.label = label }
}
open class MTL4CompilerDescriptor: NSObject, NSCopying {
  open var label: String?
  open var pipelineDataSetSerializer: (any MTL4PipelineDataSetSerializer)?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CompilerDescriptor) { let c = o; c.label = label; c.pipelineDataSetSerializer = pipelineDataSetSerializer }
}
open class MTL4CompilerTaskOptions: NSObject, NSCopying {
  open var lookupArchives: [any MTL4Archive]?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CompilerTaskOptions) { let c = o; c.lookupArchives = lookupArchives }
}
open class MTL4LibraryDescriptor: NSObject, NSCopying {
  open var source: String?
  open var options: MTLCompileOptions?
  open var name: String?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4LibraryDescriptor) { let c = o; c.source = source; c.options = options; c.name = name }
}
open class MTL4FunctionDescriptor: NSObject, NSCopying {
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4FunctionDescriptor) {  }
}
open class MTL4LibraryFunctionDescriptor: MTL4FunctionDescriptor {
  open var name: String?
  open var library: (any MTLLibrary)?
  override func fill(_ o: MTL4FunctionDescriptor) { super.fill(o); guard let c = o as? MTL4LibraryFunctionDescriptor else { return }; c.name = name; c.library = library }
}
open class MTL4SpecializedFunctionDescriptor: MTL4FunctionDescriptor {
  open var functionDescriptor: MTL4FunctionDescriptor?
  open var specializedName: String?
  open var constantValues: MTLFunctionConstantValues?
  override func fill(_ o: MTL4FunctionDescriptor) { super.fill(o); guard let c = o as? MTL4SpecializedFunctionDescriptor else { return }; c.functionDescriptor = functionDescriptor; c.specializedName = specializedName; c.constantValues = constantValues }
}
open class MTL4StitchedFunctionDescriptor: MTL4FunctionDescriptor {
  open var functionGraph: MTLFunctionStitchingGraph?
  open var functionDescriptors: [MTL4FunctionDescriptor]?
  override func fill(_ o: MTL4FunctionDescriptor) { super.fill(o); guard let c = o as? MTL4StitchedFunctionDescriptor else { return }; c.functionGraph = functionGraph; c.functionDescriptors = functionDescriptors }
}
open class MTL4StaticLinkingDescriptor: NSObject, NSCopying {
  open var functionDescriptors: [MTL4FunctionDescriptor]?
  open var privateFunctionDescriptors: [MTL4FunctionDescriptor]?
  open var groups: [String: [MTL4FunctionDescriptor]]?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4StaticLinkingDescriptor) { let c = o; c.functionDescriptors = functionDescriptors; c.privateFunctionDescriptors = privateFunctionDescriptors; c.groups = groups }
}
open class MTL4PipelineStageDynamicLinkingDescriptor: NSObject, NSCopying {
  open var maxCallStackDepth: Int = 1
  open var binaryLinkedFunctions: [any MTL4BinaryFunction]?
  open var preloadedLibraries: [any MTLDynamicLibrary] = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4PipelineStageDynamicLinkingDescriptor) { let c = o; c.maxCallStackDepth = maxCallStackDepth; c.binaryLinkedFunctions = binaryLinkedFunctions; c.preloadedLibraries = preloadedLibraries }
}
open class MTL4BinaryFunctionDescriptor: NSObject, NSCopying {
  open var name: String = ""
  open var functionDescriptor: MTL4FunctionDescriptor = MTL4FunctionDescriptor()
  open var options: MTL4BinaryFunctionOptions = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4BinaryFunctionDescriptor) { let c = o; c.name = name; c.functionDescriptor = functionDescriptor; c.options = options }
}
open class MTL4PipelineOptions: NSObject, NSCopying {
  open var shaderValidation: MTLShaderValidation = .default
  open var shaderReflection: MTL4ShaderReflection = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4PipelineOptions) { let c = o; c.shaderValidation = shaderValidation; c.shaderReflection = shaderReflection }
}
open class MTL4PipelineDescriptor: NSObject, NSCopying {
  open var label: String?
  open var options: MTL4PipelineOptions?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4PipelineDescriptor) { let c = o; c.label = label; c.options = options }
}
open class MTL4ComputePipelineDescriptor: MTL4PipelineDescriptor {
  open var computeFunctionDescriptor: MTL4FunctionDescriptor?
  open var threadGroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var maxTotalThreadsPerThreadgroup: Int = 0
  open var requiredThreadsPerThreadgroup: MTLSize = MTLSize()
  open var supportBinaryLinking: Bool = false
  open var staticLinkingDescriptor: MTL4StaticLinkingDescriptor?
  open var supportIndirectCommandBuffers: MTL4IndirectCommandBufferSupportState = .disabled
  open var forwardProgressUsage: MTLForwardProgressUsage = .automatic
  open var contentionRelief: MTLContentionRelief = .none
  open var optimizeForPersistentKernel: Bool = false
  override func fill(_ o: MTL4PipelineDescriptor) { super.fill(o); guard let c = o as? MTL4ComputePipelineDescriptor else { return }; c.computeFunctionDescriptor = computeFunctionDescriptor; c.threadGroupSizeIsMultipleOfThreadExecutionWidth = threadGroupSizeIsMultipleOfThreadExecutionWidth; c.maxTotalThreadsPerThreadgroup = maxTotalThreadsPerThreadgroup; c.requiredThreadsPerThreadgroup = requiredThreadsPerThreadgroup; c.supportBinaryLinking = supportBinaryLinking; c.staticLinkingDescriptor = staticLinkingDescriptor; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers; c.forwardProgressUsage = forwardProgressUsage; c.contentionRelief = contentionRelief; c.optimizeForPersistentKernel = optimizeForPersistentKernel }
  open func reset() { MTL4ComputePipelineDescriptor().fill(self) }
}
open class MTL4RenderPipelineColorAttachmentDescriptor: NSObject, NSCopying {
  open var pixelFormat: MTLPixelFormat = .invalid
  open var blendingState: MTL4BlendState = .disabled
  open var sourceRGBBlendFactor: MTLBlendFactor = .one
  open var destinationRGBBlendFactor: MTLBlendFactor = .zero
  open var rgbBlendOperation: MTLBlendOperation = .add
  open var sourceAlphaBlendFactor: MTLBlendFactor = .one
  open var destinationAlphaBlendFactor: MTLBlendFactor = .zero
  open var alphaBlendOperation: MTLBlendOperation = .add
  open var writeMask: MTLColorWriteMask = .all
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4RenderPipelineColorAttachmentDescriptor) { let c = o; c.pixelFormat = pixelFormat; c.blendingState = blendingState; c.sourceRGBBlendFactor = sourceRGBBlendFactor; c.destinationRGBBlendFactor = destinationRGBBlendFactor; c.rgbBlendOperation = rgbBlendOperation; c.sourceAlphaBlendFactor = sourceAlphaBlendFactor; c.destinationAlphaBlendFactor = destinationAlphaBlendFactor; c.alphaBlendOperation = alphaBlendOperation; c.writeMask = writeMask }
  open func reset() { MTL4RenderPipelineColorAttachmentDescriptor().fill(self) }
}
open class MTL4RenderPipelineDescriptor: MTL4PipelineDescriptor {
  open var vertexFunctionDescriptor: MTL4FunctionDescriptor?
  open var fragmentFunctionDescriptor: MTL4FunctionDescriptor?
  open var vertexDescriptor: MTLVertexDescriptor?
  open var rasterSampleCount: Int = 1
  open var alphaToCoverageState: MTL4AlphaToCoverageState = .disabled
  open var alphaToOneState: MTL4AlphaToOneState = .disabled
  open var isRasterizationEnabled: Bool = true
  open var maxVertexAmplificationCount: Int = 1
  open var inputPrimitiveTopology: MTLPrimitiveTopologyClass = .unspecified
  open var vertexStaticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var fragmentStaticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var supportVertexBinaryLinking: Bool = false
  open var supportFragmentBinaryLinking: Bool = false
  open var colorAttachmentMappingState: MTL4LogicalToPhysicalColorAttachmentMappingState = .identity
  open var supportIndirectCommandBuffers: MTL4IndirectCommandBufferSupportState = .disabled
  public let colorAttachments = MTL4RenderPipelineColorAttachmentDescriptorArray()
  override func fill(_ o: MTL4PipelineDescriptor) { super.fill(o); guard let c = o as? MTL4RenderPipelineDescriptor else { return }; c.vertexFunctionDescriptor = vertexFunctionDescriptor; c.fragmentFunctionDescriptor = fragmentFunctionDescriptor; c.vertexDescriptor = vertexDescriptor; c.rasterSampleCount = rasterSampleCount; c.alphaToCoverageState = alphaToCoverageState; c.alphaToOneState = alphaToOneState; c.isRasterizationEnabled = isRasterizationEnabled; c.maxVertexAmplificationCount = maxVertexAmplificationCount; c.inputPrimitiveTopology = inputPrimitiveTopology; c.vertexStaticLinkingDescriptor = vertexStaticLinkingDescriptor; c.fragmentStaticLinkingDescriptor = fragmentStaticLinkingDescriptor; c.supportVertexBinaryLinking = supportVertexBinaryLinking; c.supportFragmentBinaryLinking = supportFragmentBinaryLinking; c.colorAttachmentMappingState = colorAttachmentMappingState; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers; c.colorAttachments.all = colorAttachments.all.mapValues { $0.copy() as! MTL4RenderPipelineColorAttachmentDescriptor } }
  open func reset() { MTL4RenderPipelineDescriptor().fill(self) }
}
open class MTL4TileRenderPipelineDescriptor: MTL4PipelineDescriptor {
  open var tileFunctionDescriptor: MTL4FunctionDescriptor?
  open var rasterSampleCount: Int = 1
  open var threadgroupSizeMatchesTileSize: Bool = false
  open var maxTotalThreadsPerThreadgroup: Int = 0
  open var requiredThreadsPerThreadgroup: MTLSize = MTLSize()
  open var staticLinkingDescriptor: MTL4StaticLinkingDescriptor! = MTL4StaticLinkingDescriptor()
  open var supportBinaryLinking: Bool = false
  public let colorAttachments = MTLTileRenderPipelineColorAttachmentDescriptorArray()
  override func fill(_ o: MTL4PipelineDescriptor) { super.fill(o); guard let c = o as? MTL4TileRenderPipelineDescriptor else { return }; c.tileFunctionDescriptor = tileFunctionDescriptor; c.rasterSampleCount = rasterSampleCount; c.threadgroupSizeMatchesTileSize = threadgroupSizeMatchesTileSize; c.maxTotalThreadsPerThreadgroup = maxTotalThreadsPerThreadgroup; c.requiredThreadsPerThreadgroup = requiredThreadsPerThreadgroup; c.staticLinkingDescriptor = staticLinkingDescriptor; c.supportBinaryLinking = supportBinaryLinking }
  open func reset() { MTL4TileRenderPipelineDescriptor().fill(self) }
}
open class MTL4CounterHeapDescriptor: NSObject, NSCopying {
  open var type: MTL4CounterHeapType = .timestamp
  open var count: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4CounterHeapDescriptor) { let c = o; c.type = type; c.count = count }
}
open class MTL4PipelineDataSetSerializerDescriptor: NSObject, NSCopying {
  open var configuration: MTL4PipelineDataSetSerializerConfiguration = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4PipelineDataSetSerializerDescriptor) { let c = o; c.configuration = configuration }
}
open class MTL4MachineLearningPipelineDescriptor: MTL4PipelineDescriptor {
  private var sizes: [Int: MTLTensorExtents] = [:]
  open func setInputDimensions(_ dimensions: MTLTensorExtents?, bufferIndex: Int) { sizes[bufferIndex] = dimensions }
  open func setInputDimensions(_ dimensions: [MTLTensorExtents], range: Range<Int>) { for (d, i) in zip(dimensions, range) { sizes[i] = d } }
  open func inputDimensions(bufferIndex: Int) -> MTLTensorExtents? { sizes[bufferIndex] }
  open var machineLearningFunctionDescriptor: MTL4FunctionDescriptor?
  override func fill(_ o: MTL4PipelineDescriptor) { super.fill(o); guard let c = o as? MTL4MachineLearningPipelineDescriptor else { return }; c.sizes = sizes; c.machineLearningFunctionDescriptor = machineLearningFunctionDescriptor }
  open func reset() { MTL4MachineLearningPipelineDescriptor().fill(self) }
}
open class MTL4RenderPipelineBinaryFunctionsDescriptor: NSObject, NSCopying {
  open var vertexAdditionalBinaryFunctions: [any MTL4BinaryFunction]?
  open var fragmentAdditionalBinaryFunctions: [any MTL4BinaryFunction]?
  open var tileAdditionalBinaryFunctions: [any MTL4BinaryFunction]?
  open var objectAdditionalBinaryFunctions: [any MTL4BinaryFunction]?
  open var meshAdditionalBinaryFunctions: [any MTL4BinaryFunction]?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTL4RenderPipelineBinaryFunctionsDescriptor) { let c = o; c.vertexAdditionalBinaryFunctions = vertexAdditionalBinaryFunctions; c.fragmentAdditionalBinaryFunctions = fragmentAdditionalBinaryFunctions; c.tileAdditionalBinaryFunctions = tileAdditionalBinaryFunctions; c.objectAdditionalBinaryFunctions = objectAdditionalBinaryFunctions; c.meshAdditionalBinaryFunctions = meshAdditionalBinaryFunctions }
  open func reset() { MTL4RenderPipelineBinaryFunctionsDescriptor().fill(self) }
}
open class MTLResourceViewPoolDescriptor: NSObject, NSCopying {
  open var resourceViewCount: Int = 0
  open var label: String?
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLResourceViewPoolDescriptor) { let c = o; c.resourceViewCount = resourceViewCount; c.label = label }
}
open class MTLTensorDescriptor: NSObject, NSCopying {
  open var dimensions: MTLTensorExtents = MTLTensorExtents()
  open var strides: MTLTensorExtents?
  open var auxiliaryPlanes: MTLTensorAuxiliaryPlaneDescriptorMap?
  open var dataType: MTLTensorDataType = .float32
  open var usage: MTLTensorUsage = [.render, .compute]
  open var resourceOptions: MTLResourceOptions = []
  open var cpuCacheMode: MTLCPUCacheMode = .defaultCache
  open var storageMode: MTLStorageMode = .shared
  open var hazardTrackingMode: MTLHazardTrackingMode = .default
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLTensorDescriptor) { let c = o; c.dimensions = dimensions; c.strides = strides; c.auxiliaryPlanes = auxiliaryPlanes; c.dataType = dataType; c.usage = usage; c.resourceOptions = resourceOptions; c.cpuCacheMode = cpuCacheMode; c.storageMode = storageMode; c.hazardTrackingMode = hazardTrackingMode }
}
