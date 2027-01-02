import Dispatch
import Foundation

// Mesh shaders, tessellation, stitched and dynamic libraries: apps can describe them, and making a pipeline or library of them fails with an error, as on devices without them.

/// Says once what an app drew that doesn't show here.
private let told = NSLock(); nonisolated(unsafe) private var tellings: Set<String> = []
private func missing(_ what: String) { if told.withLock({ tellings.insert(what).inserted }) { FileHandle.standardError.write(Data("Metal: \(what) can't be drawn on this device.\n".utf8)) } }

open class MTLMeshRenderPipelineDescriptor: NSObject, NSCopying {
  open var binaryArchives: [any MTLBinaryArchive]?
  open var depthAttachmentPixelFormat: MTLPixelFormat = .invalid
  open var fragmentFunction: (any MTLFunction)?
  open var fragmentLinkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var isAlphaToCoverageEnabled: Bool = false
  open var isAlphaToOneEnabled: Bool = false
  open var isRasterizationEnabled: Bool = true
  open var label: String?
  open var maxTotalThreadgroupsPerMeshGrid: Int = 0
  open var maxTotalThreadsPerMeshThreadgroup: Int = 0
  open var maxTotalThreadsPerObjectThreadgroup: Int = 0
  open var maxVertexAmplificationCount: Int = 1
  open var meshFunction: (any MTLFunction)?
  open var meshLinkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var meshThreadgroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var objectFunction: (any MTLFunction)?
  open var objectLinkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var objectThreadgroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var payloadMemoryLength: Int = 0
  open var rasterSampleCount: Int = 1
  open var requiredThreadsPerMeshThreadgroup: MTLSize = MTLSize(width: 0, height: 0, depth: 0)
  open var requiredThreadsPerObjectThreadgroup: MTLSize = MTLSize(width: 0, height: 0, depth: 0)
  open var shaderValidation: MTLShaderValidation = .default
  open var stencilAttachmentPixelFormat: MTLPixelFormat = .invalid
  open var supportIndirectCommandBuffers: Bool = false
  public private(set) var colorAttachments = MTLRenderPipelineColorAttachmentDescriptorArray()
  public private(set) var fragmentBuffers = MTLPipelineBufferDescriptorArray()
  public private(set) var meshBuffers = MTLPipelineBufferDescriptorArray()
  public private(set) var objectBuffers = MTLPipelineBufferDescriptorArray()
  open func reset() { MTLMeshRenderPipelineDescriptor().fill(self) }
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLMeshRenderPipelineDescriptor) { let c = o; c.objectBuffers = objectBuffers.copied(); c.meshBuffers = meshBuffers.copied(); c.fragmentBuffers = fragmentBuffers.copied(); c.colorAttachments = colorAttachments.copied(); c.binaryArchives = binaryArchives; c.depthAttachmentPixelFormat = depthAttachmentPixelFormat; c.fragmentFunction = fragmentFunction; c.fragmentLinkedFunctions = fragmentLinkedFunctions; c.isAlphaToCoverageEnabled = isAlphaToCoverageEnabled; c.isAlphaToOneEnabled = isAlphaToOneEnabled; c.isRasterizationEnabled = isRasterizationEnabled; c.label = label; c.maxTotalThreadgroupsPerMeshGrid = maxTotalThreadgroupsPerMeshGrid; c.maxTotalThreadsPerMeshThreadgroup = maxTotalThreadsPerMeshThreadgroup; c.maxTotalThreadsPerObjectThreadgroup = maxTotalThreadsPerObjectThreadgroup; c.maxVertexAmplificationCount = maxVertexAmplificationCount; c.meshFunction = meshFunction; c.meshLinkedFunctions = meshLinkedFunctions; c.meshThreadgroupSizeIsMultipleOfThreadExecutionWidth = meshThreadgroupSizeIsMultipleOfThreadExecutionWidth; c.objectFunction = objectFunction; c.objectLinkedFunctions = objectLinkedFunctions; c.objectThreadgroupSizeIsMultipleOfThreadExecutionWidth = objectThreadgroupSizeIsMultipleOfThreadExecutionWidth; c.payloadMemoryLength = payloadMemoryLength; c.rasterSampleCount = rasterSampleCount; c.requiredThreadsPerMeshThreadgroup = requiredThreadsPerMeshThreadgroup; c.requiredThreadsPerObjectThreadgroup = requiredThreadsPerObjectThreadgroup; c.shaderValidation = shaderValidation; c.stencilAttachmentPixelFormat = stencilAttachmentPixelFormat; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers }
}
private let noMeshes = MTLLibraryError(.unsupported, "This device has no mesh shaders.")
extension MTLDevice {
  public func makeRenderPipelineState(descriptor: MTLMeshRenderPipelineDescriptor, options: MTLPipelineOption) throws -> (any MTLRenderPipelineState, MTLRenderPipelineReflection?) { throw noMeshes }
  public func makeRenderPipelineState(descriptor: MTLMeshRenderPipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewRenderPipelineStateWithReflectionCompletionHandler) { DispatchQueue.global().async { completionHandler(nil, nil, noMeshes) } }
}
public protocol MTLObjectPayloadBinding: MTLBinding { var objectPayloadAlignment: Int { get }; var objectPayloadDataSize: Int { get } }
extension MTLRenderPipelineState {
  public var maxTotalThreadgroupsPerMeshGrid: Int { 0 }
  public var maxTotalThreadsPerMeshThreadgroup: Int { 0 }
  public var maxTotalThreadsPerObjectThreadgroup: Int { 0 }
  public var meshThreadExecutionWidth: Int { 0 }
  public var objectThreadExecutionWidth: Int { 0 }
  public var requiredThreadsPerMeshThreadgroup: MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public var requiredThreadsPerObjectThreadgroup: MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public var requiredThreadsPerTileThreadgroup: MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public func imageblockMemoryLength(forDimensions imageblockDimensions: MTLSize) -> Int { 0 }
}
extension MTLComputePipelineState {
  public var requiredThreadsPerThreadgroup: MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public func imageblockMemoryLength(forDimensions imageblockDimensions: MTLSize) -> Int { 0 }
}
/// No pipeline takes these, so there is nothing they could reach.
extension MTLRenderCommandEncoder {
  public func drawMeshThreadgroups(_ threadgroupsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { missing("mesh shaders") }
  public func drawMeshThreadgroups(indirectBuffer: any MTLBuffer, indirectBufferOffset: Int, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { missing("mesh shaders") }
  public func drawMeshThreads(_ threadsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { missing("mesh shaders") }
  public func setMeshBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int) {}
  public func setMeshBufferOffset(_ offset: Int, index: Int) {}
  public func setMeshBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) {}
  public func setMeshBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int) {}
  public func setMeshSamplerState(_ sampler: (any MTLSamplerState)?, index: Int) {}
  public func setMeshSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) {}
  public func setMeshSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) {}
  public func setMeshSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>) {}
  public func setMeshTexture(_ texture: (any MTLTexture)?, index: Int) {}
  public func setMeshTextures(_ textures: [(any MTLTexture)?], range: Range<Int>) {}
  public func setObjectBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int) {}
  public func setObjectBufferOffset(_ offset: Int, index: Int) {}
  public func setObjectBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) {}
  public func setObjectBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int) {}
  public func setObjectSamplerState(_ sampler: (any MTLSamplerState)?, index: Int) {}
  public func setObjectSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) {}
  public func setObjectSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) {}
  public func setObjectSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>) {}
  public func setObjectTexture(_ texture: (any MTLTexture)?, index: Int) {}
  public func setObjectTextures(_ textures: [(any MTLTexture)?], range: Range<Int>) {}
  public func setObjectThreadgroupMemoryLength(_ length: Int, index: Int) {}
  public func drawIndexedPatches(numberOfPatchControlPoints: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, controlPointIndexBuffer: any MTLBuffer, controlPointIndexBufferOffset: Int, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int) { missing("tessellated patches") }
  public func drawIndexedPatches(numberOfPatchControlPoints: Int, patchStart: Int, patchCount: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, controlPointIndexBuffer: any MTLBuffer, controlPointIndexBufferOffset: Int, instanceCount: Int, baseInstance: Int) { missing("tessellated patches") }
  public func drawPatches(numberOfPatchControlPoints: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int) { missing("tessellated patches") }
  public func drawPatches(numberOfPatchControlPoints: Int, patchStart: Int, patchCount: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, instanceCount: Int, baseInstance: Int) { missing("tessellated patches") }
  public func setTessellationFactorBuffer(_ buffer: (any MTLBuffer)?, offset: Int, instanceStride: Int) {}
  public func setTessellationFactorScale(_ scale: Float) {}
  public func setVertexBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], attributeStrides: [Int], range: Range<Int>) { for (k, i) in range.enumerated() { setVertexBuffer(buffers[k], offset: offsets[k], attributeStride: attributeStrides[k], index: i) } }
  public func sampleCounters(sampleBuffer: any MTLCounterSampleBuffer, sampleIndex: Int, barrier: Bool) {}
}
extension MTLIndirectRenderCommand {
  public func drawIndexedPatches(_ numberOfPatchControlPoints: Int, patchStart: Int, patchCount: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, controlPointIndexBuffer: any MTLBuffer, controlPointIndexBufferOffset: Int, instanceCount: Int, baseInstance: Int, tessellationFactorBuffer buffer: any MTLBuffer, tessellationFactorBufferOffset offset: Int, tessellationFactorBufferInstanceStride instanceStride: Int) { missing("tessellated patches") }
  public func drawMeshThreadgroups(_ threadgroupsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { missing("mesh shaders") }
  public func drawMeshThreads(_ threadsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { missing("mesh shaders") }
  public func drawPatches(_ numberOfPatchControlPoints: Int, patchStart: Int, patchCount: Int, patchIndexBuffer: (any MTLBuffer)?, patchIndexBufferOffset: Int, instanceCount: Int, baseInstance: Int, tessellationFactorBuffer buffer: any MTLBuffer, tessellationFactorBufferOffset offset: Int, tessellationFactorBufferInstanceStride instanceStride: Int) { missing("tessellated patches") }
  public func setMeshBuffer(_ buffer: any MTLBuffer, offset: Int, at index: Int) {}
  public func setObjectBuffer(_ buffer: any MTLBuffer, offset: Int, at index: Int) {}
  public func setObjectThreadgroupMemoryLength(_ length: Int, index: Int) {}
  public func setVertexBuffer(_ buffer: any MTLBuffer, offset: Int, attributeStride stride: Int, at index: Int) { setVertexBuffer(buffer, offset: offset, at: index) }
}
extension MTLComputeCommandEncoder {
  // Strides only matter to stage-in data, which compute functions don't get here.
  public func setBuffer(_ buffer: any MTLBuffer, offset: Int, attributeStride stride: Int, index: Int) { setBuffer(buffer, offset: offset, index: index) }
  public func setBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], attributeStrides: [Int], range: Range<Int>) { setBuffers(buffers, offsets: offsets, range: range) }
  public func setBufferOffset(offset: Int, attributeStride stride: Int, index: Int) { setBufferOffset(offset, index: index) }
  public func setBytes(_ bytes: UnsafeRawPointer, length: Int, attributeStride stride: Int, index: Int) { setBytes(bytes, length: length, index: index) }
  public func sampleCounters(sampleBuffer: any MTLCounterSampleBuffer, sampleIndex: Int, barrier: Bool) {}
}
extension MTLBlitCommandEncoder {
  public func sampleCounters(sampleBuffer: any MTLCounterSampleBuffer, sampleIndex: Int, barrier: Bool) {}
  public func resolveCounters(_ sampleBuffer: any MTLCounterSampleBuffer, range: Range<Int>, destinationBuffer: any MTLBuffer, destinationOffset: Int) {}
}

// MARK: Functions put together from others, and libraries that load others

public protocol MTLFunctionStitchingAttribute: NSObjectProtocol {}
public final class MTLFunctionStitchingAttributeAlwaysInline: NSObject, MTLFunctionStitchingAttribute {}
public protocol MTLFunctionStitchingNode: NSObjectProtocol, NSCopying {}
public final class MTLFunctionStitchingInputNode: NSObject, MTLFunctionStitchingNode {
  public var argumentIndex: Int
  public init(argumentIndex argument: Int) { argumentIndex = argument }
  public func copy(with zone: NSZone? = nil) -> Any { MTLFunctionStitchingInputNode(argumentIndex: argumentIndex) }
}
public final class MTLFunctionStitchingFunctionNode: NSObject, MTLFunctionStitchingNode {
  public var name: String, arguments: [any MTLFunctionStitchingNode], controlDependencies: [MTLFunctionStitchingFunctionNode]
  public init(name: String, arguments: [any MTLFunctionStitchingNode], controlDependencies: [MTLFunctionStitchingFunctionNode]) { self.name = name; self.arguments = arguments; self.controlDependencies = controlDependencies }
  public func copy(with zone: NSZone? = nil) -> Any { MTLFunctionStitchingFunctionNode(name: name, arguments: arguments, controlDependencies: controlDependencies) }
}
public final class MTLFunctionStitchingGraph: NSObject, NSCopying {
  public var functionName: String, nodes: [MTLFunctionStitchingFunctionNode], outputNode: MTLFunctionStitchingFunctionNode?, attributes: [any MTLFunctionStitchingAttribute]
  public init(functionName: String, nodes: [MTLFunctionStitchingFunctionNode], outputNode: MTLFunctionStitchingFunctionNode?, attributes: [any MTLFunctionStitchingAttribute]) { self.functionName = functionName; self.nodes = nodes; self.outputNode = outputNode; self.attributes = attributes }
  public func copy(with zone: NSZone? = nil) -> Any { MTLFunctionStitchingGraph(functionName: functionName, nodes: nodes, outputNode: outputNode, attributes: attributes) }
}
public struct MTLStitchedLibraryOptions: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let failOnBinaryArchiveMiss = Self(rawValue: 1), storeLibraryInMetalPipelinesScript = Self(rawValue: 2)
}
open class MTLStitchedLibraryDescriptor: NSObject, NSCopying {
  open var functionGraphs: [MTLFunctionStitchingGraph] = [], functions: [any MTLFunction] = [], binaryArchives: [any MTLBinaryArchive] = [], options: MTLStitchedLibraryOptions = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.functionGraphs = functionGraphs; c.functions = functions; c.binaryArchives = binaryArchives; c.options = options; return c }
}
public typealias MTLNewDynamicLibraryCompletionHandler = ((any MTLDynamicLibrary)?, (any Error)?) -> Void
private let noStitching = MTLLibraryError(.unsupported, "This device can't stitch functions together."), noDynamic = MTLDynamicLibraryError(.unsupported, "This device has no dynamic libraries: supportsDynamicLibraries is false.")
extension MTLDevice {
  public func makeLibrary(stitchedDescriptor descriptor: MTLStitchedLibraryDescriptor) throws -> any MTLLibrary { throw noStitching }
  @preconcurrency public func makeLibrary(stitchedDescriptor descriptor: MTLStitchedLibraryDescriptor, completionHandler: @escaping @Sendable ((any MTLLibrary)?, (any Error)?) -> Void) { DispatchQueue.global().async { completionHandler(nil, noStitching) } }
  public func makeDynamicLibrary(library: any MTLLibrary) throws -> any MTLDynamicLibrary { throw noDynamic }
  public func makeDynamicLibrary(url: URL) throws -> any MTLDynamicLibrary { throw noDynamic }
}
extension MTLBinaryArchive {
  public func addLibrary(descriptor: MTLStitchedLibraryDescriptor) throws { throw noStitching }
  public func addMeshRenderPipelineFunctions(descriptor: MTLMeshRenderPipelineDescriptor) throws { throw noMeshes }
  public func addTileRenderPipelineFunctions(descriptor: MTLTileRenderPipelineDescriptor) throws { throw MTLLibraryError(.unsupported, "This device has no tile shaders.") }
}

// MARK: Sparse textures

public enum MTLSparseTextureMappingMode: UInt, Sendable { case map = 0, unmap }
public enum MTLSparseTextureRegionAlignmentMode: UInt, Sendable { case outward = 0, inward }
public enum MTLTextureSparseTier: Int, Sendable { case tierNone = 0, tier1, tier2 }
public enum MTLBufferSparseTier: Int, Sendable { case tierNone = 0, tier1 }
extension MTLTexture { public var sparseTextureTier: MTLTextureSparseTier { .tierNone } }
extension MTLBuffer { public var sparseBufferTier: MTLBufferSparseTier { .tierNone } }
public struct MTLMapIndirectArguments: Sendable {
  public var regionOriginX: UInt32 = 0, regionOriginY: UInt32 = 0, regionOriginZ: UInt32 = 0, regionSizeWidth: UInt32 = 0, regionSizeHeight: UInt32 = 0, regionSizeDepth: UInt32 = 0, mipMapLevel: UInt32 = 0, sliceId: UInt32 = 0
  public init() {}
  public init(regionOriginX: UInt32, regionOriginY: UInt32, regionOriginZ: UInt32, regionSizeWidth: UInt32, regionSizeHeight: UInt32, regionSizeDepth: UInt32, mipMapLevel: UInt32, sliceId: UInt32) {
    (self.regionOriginX, self.regionOriginY, self.regionOriginZ, self.regionSizeWidth, self.regionSizeHeight, self.regionSizeDepth, self.mipMapLevel, self.sliceId) = (regionOriginX, regionOriginY, regionOriginZ, regionSizeWidth, regionSizeHeight, regionSizeDepth, mipMapLevel, sliceId)
  }
}
open class MTLResourceStatePassSampleBufferAttachmentDescriptor: NSObject, NSCopying {
  open var endOfEncoderSampleIndex: Int = 0
  open var sampleBuffer: (any MTLCounterSampleBuffer)?
  open var startOfEncoderSampleIndex: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ o: MTLResourceStatePassSampleBufferAttachmentDescriptor) { let c = o; c.endOfEncoderSampleIndex = endOfEncoderSampleIndex; c.sampleBuffer = sampleBuffer; c.startOfEncoderSampleIndex = startOfEncoderSampleIndex }
}
open class MTLResourceStatePassSampleBufferAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLResourceStatePassSampleBufferAttachmentDescriptor] = [:]
  open subscript(attachmentIndex: Int) -> MTLResourceStatePassSampleBufferAttachmentDescriptor! {
    get { if let d = all[attachmentIndex] { return d }; precondition((0..<4).contains(attachmentIndex), "MTLResourceStatePassSampleBufferAttachmentDescriptorArray has 4 places"); let d = MTLResourceStatePassSampleBufferAttachmentDescriptor(); all[attachmentIndex] = d; return d }
    set { all[attachmentIndex] = newValue?.copy() as? MTLResourceStatePassSampleBufferAttachmentDescriptor }
  }
}
open class MTLResourceStatePassDescriptor: NSObject, NSCopying {
  public let sampleBufferAttachments = MTLResourceStatePassSampleBufferAttachmentDescriptorArray()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.sampleBufferAttachments.all = sampleBufferAttachments.all.mapValues { $0.copy() as! MTLResourceStatePassSampleBufferAttachmentDescriptor }; return c }
}
public protocol MTLResourceStateCommandEncoder: MTLCommandEncoder {
  func updateTextureMapping(_ texture: any MTLTexture, mode: MTLSparseTextureMappingMode, region: MTLRegion, mipLevel: Int, slice: Int)
  func updateTextureMapping(_ texture: any MTLTexture, mode: MTLSparseTextureMappingMode, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int)
  func updateTextureMappings(_ texture: any MTLTexture, mode: MTLSparseTextureMappingMode, regions: UnsafePointer<MTLRegion>, mipLevels: UnsafePointer<Int>, slices: UnsafePointer<Int>, numRegions: Int)
  func moveTextureMappings(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin)
  func update(_ fence: any MTLFence)
  func wait(for fence: any MTLFence)
}
extension MTLCommandBuffer {
  public func makeResourceStateCommandEncoder() -> (any MTLResourceStateCommandEncoder)? { nil }
  public func resourceStateCommandEncoder(with resourceStatePassDescriptor: MTLResourceStatePassDescriptor) -> (any MTLResourceStateCommandEncoder)? { nil }
}
extension MTLDevice {
  public func sparseTileSize(textureType: MTLTextureType, pixelFormat: MTLPixelFormat, sampleCount: Int, sparsePageSize: MTLSparsePageSize) -> MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public func sparseTileSizeInBytes(sparsePageSize: MTLSparsePageSize) -> Int { 0 }
  public func convertSparsePixelRegions(_ pixelRegions: UnsafePointer<MTLRegion>, toTileRegions tileRegions: UnsafeMutablePointer<MTLRegion>, withTileSize t: MTLSize, alignmentMode mode: MTLSparseTextureRegionAlignmentMode, numRegions: Int) {
    func fit(_ at: Int, _ n: Int, _ tile: Int) -> (Int, Int) {
      let tile = max(1, tile), first = mode == .outward ? at / tile : (at + tile - 1) / tile, last = mode == .outward ? (at + n + tile - 1) / tile : (at + n) / tile; return (first, max(0, last - first))
    }
    for i in 0..<numRegions {
      let r = pixelRegions[i], x = fit(r.origin.x, r.size.width, t.width), y = fit(r.origin.y, r.size.height, t.height), z = fit(r.origin.z, r.size.depth, t.depth)
      tileRegions[i] = MTLRegion(origin: MTLOrigin(x: x.0, y: y.0, z: z.0), size: MTLSize(width: x.1, height: y.1, depth: z.1))
    }
  }
  public func convertSparseTileRegions(_ tileRegions: UnsafePointer<MTLRegion>, toPixelRegions pixelRegions: UnsafeMutablePointer<MTLRegion>, withTileSize t: MTLSize, numRegions: Int) {
    for i in 0..<numRegions { let r = tileRegions[i]; pixelRegions[i] = MTLRegion(origin: MTLOrigin(x: r.origin.x * t.width, y: r.origin.y * t.height, z: r.origin.z * t.depth), size: MTLSize(width: r.size.width * t.width, height: r.size.height * t.height, depth: r.size.depth * t.depth)) }
  }
}

// MARK: Counters, logs and stages

public struct MTLCommonCounter: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let timestamp = Self(rawValue: "Timestamp"), tessellationInputPatches = Self(rawValue: "TessellationInputPatches"), vertexInvocations = Self(rawValue: "VertexInvocations"), postTessellationVertexInvocations = Self(rawValue: "PostTessellationVertexInvocations"), clipperInvocations = Self(rawValue: "ClipperInvocations"), clipperPrimitivesOut = Self(rawValue: "ClipperPrimitivesOut"), fragmentInvocations = Self(rawValue: "FragmentInvocations"), fragmentsPassed = Self(rawValue: "FragmentsPassed"), computeKernelInvocations = Self(rawValue: "ComputeKernelInvocations"), totalCycles = Self(rawValue: "TotalCycles"), vertexCycles = Self(rawValue: "VertexCycles"), tessellationCycles = Self(rawValue: "TessellationCycles"), postTessellationVertexCycles = Self(rawValue: "PostTessellationVertexCycles"), fragmentCycles = Self(rawValue: "FragmentCycles"), renderTargetWriteCycles = Self(rawValue: "RenderTargetWriteCycles")
}
public struct MTLCommonCounterSet: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let timestamp = Self(rawValue: "timestamp"), stageUtilization = Self(rawValue: "stageutilization"), statistic = Self(rawValue: "statistic")
}
public struct MTLCounterResultTimestamp: Sendable {
  public var timestamp: UInt64
  public init(timestamp: UInt64) { self.timestamp = timestamp }
  public init() { self.init(timestamp: 0) }
}
public struct MTLCounterResultStageUtilization: Sendable {
  public var totalCycles: UInt64, vertexCycles: UInt64, tessellationCycles: UInt64, postTessellationVertexCycles: UInt64, fragmentCycles: UInt64, renderTargetCycles: UInt64
  public init(totalCycles: UInt64, vertexCycles: UInt64, tessellationCycles: UInt64, postTessellationVertexCycles: UInt64, fragmentCycles: UInt64, renderTargetCycles: UInt64) { self.totalCycles = totalCycles; self.vertexCycles = vertexCycles; self.tessellationCycles = tessellationCycles; self.postTessellationVertexCycles = postTessellationVertexCycles; self.fragmentCycles = fragmentCycles; self.renderTargetCycles = renderTargetCycles }
  public init() { self.init(totalCycles: 0, vertexCycles: 0, tessellationCycles: 0, postTessellationVertexCycles: 0, fragmentCycles: 0, renderTargetCycles: 0) }
}
public struct MTLCounterResultStatistic: Sendable {
  public var tessellationInputPatches: UInt64, vertexInvocations: UInt64, postTessellationVertexInvocations: UInt64, clipperInvocations: UInt64, clipperPrimitivesOut: UInt64, fragmentInvocations: UInt64, fragmentsPassed: UInt64, computeKernelInvocations: UInt64
  public init(tessellationInputPatches: UInt64, vertexInvocations: UInt64, postTessellationVertexInvocations: UInt64, clipperInvocations: UInt64, clipperPrimitivesOut: UInt64, fragmentInvocations: UInt64, fragmentsPassed: UInt64, computeKernelInvocations: UInt64) { self.tessellationInputPatches = tessellationInputPatches; self.vertexInvocations = vertexInvocations; self.postTessellationVertexInvocations = postTessellationVertexInvocations; self.clipperInvocations = clipperInvocations; self.clipperPrimitivesOut = clipperPrimitivesOut; self.fragmentInvocations = fragmentInvocations; self.fragmentsPassed = fragmentsPassed; self.computeKernelInvocations = computeKernelInvocations }
  public init() { self.init(tessellationInputPatches: 0, vertexInvocations: 0, postTessellationVertexInvocations: 0, clipperInvocations: 0, clipperPrimitivesOut: 0, fragmentInvocations: 0, fragmentsPassed: 0, computeKernelInvocations: 0) }
}
public let MTLCounterErrorDomain = "MTLCounterErrorDomain", MTLCaptureErrorDomain = "MTLCaptureError", MTLLogStateErrorDomain = "MTLLogStateErrorDomain", MTLDeviceErrorDomain = "MTLDeviceErrorDomain"
public struct MTLCounterSampleBufferError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case outOfMemory = 0, invalid = 1, `internal` = 2 }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { MTLCounterErrorDomain }
  public var errorCode: Int { Int(code.rawValue) }
  public static var outOfMemory: Code { .outOfMemory }
  public static var invalid: Code { .invalid }
  public static var `internal`: Code { .internal }
}
public struct MTLDeviceError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case none = 0, notSupported = 1 }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { MTLDeviceErrorDomain }
  public var errorCode: Int { Int(code.rawValue) }
  public static var none: Code { .none }
  public static var notSupported: Code { .notSupported }
}
public enum MTLLogStateError: UInt, Error, Sendable { case invalidSize = 1, invalid }
public enum MTLFloatingPointConversionRoundingMode: Int, Sendable { case toNearestEven = 0, towardZero }
public enum MTLFunctionLogType: UInt, Sendable { case validation = 0 }
public protocol MTLFunctionLogDebugLocation: NSObjectProtocol { var functionName: String? { get }; var url: URL? { get }; var line: Int { get }; var column: Int { get } }
public protocol MTLCommandBufferEncoderInfo: NSObjectProtocol { var label: String { get }; var debugSignposts: [String] { get }; var errorState: MTLCommandEncoderErrorState { get } }
/// What a shader logs isn't read here, so handlers wait in vain.
extension MTLLogState { public func addLogHandler(_ block: @escaping @Sendable (String?, String?, MTLLogLevel, String) -> Void) {} }
final class LogState: NSObject, MTLLogState, @unchecked Sendable {}
extension MTLDevice {
  public func makeLogState(descriptor: MTLLogStateDescriptor) throws -> any MTLLogState { LogState() }
  public func queryTimestampFrequency() -> UInt64 { 1_000_000_000 }
}
public struct MTLStages: OptionSet, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let vertex = Self(rawValue: 1), fragment = Self(rawValue: 2), tile = Self(rawValue: 4), object = Self(rawValue: 8), mesh = Self(rawValue: 16)
  public static let resourceState = Self(rawValue: 1 << 26), dispatch = Self(rawValue: 1 << 27), blit = Self(rawValue: 1 << 28), accelerationStructure = Self(rawValue: 1 << 29), machineLearning = Self(rawValue: 1 << 30), all = Self(rawValue: UInt(Int.max))
}
/// Encoders run one after the other, so there is nothing to wait for.
extension MTLCommandEncoder { public func barrier(afterQueueStages: MTLStages, beforeStages: MTLStages) {} }
public var MTLResourceCPUCacheModeShift: Int32 { 0 }
public var MTLResourceCPUCacheModeMask: UInt { 15 }
public var MTLResourceStorageModeShift: Int32 { 4 }
public var MTLResourceStorageModeMask: UInt { 15 << 4 }
public var MTLResourceHazardTrackingModeShift: Int32 { 8 }
public var MTLResourceHazardTrackingModeMask: UInt { 3 << 8 }
