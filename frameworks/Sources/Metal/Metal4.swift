import Dispatch
import Foundation
@_implementationOnly import CMetal

// Metal 4, on the queue and the encoders of Commands.swift. Addresses are real ones here, so an argument table can hold them as they are.
// Everything runs in the order of its commits, so there is nothing for barriers, fences and residency sets to do.

public typealias MTL4CommitFeedbackHandler = @Sendable (any MTL4CommitFeedback) -> Void
public protocol MTL4CommitFeedback: NSObjectProtocol { var error: (any Error)? { get }; var gpuStartTime: Double { get }; var gpuEndTime: Double { get } }
open class MTL4CommitOptions: NSObject {
  var handlers: [MTL4CommitFeedbackHandler] = []
  open func addFeedbackHandler(_ block: @escaping MTL4CommitFeedbackHandler) { handlers.append(block) }
}
public protocol MTL4CommandAllocator: NSObjectProtocol { var device: any MTLDevice { get }; var label: String? { get }; func allocatedSize() -> UInt64; func reset() }
public protocol MTL4ArgumentTable: NSObjectProtocol {
  var device: any MTLDevice { get }
  var label: String? { get }
  func setAddress(_ gpuAddress: MTLGPUAddress, index bindingIndex: Int)
  func setAddress(_ gpuAddress: MTLGPUAddress, attributeStride stride: Int, index bindingIndex: Int)
  func setResource(_ resourceID: MTLResourceID, bufferIndex bindingIndex: Int)
  func setTexture(_ resourceID: MTLResourceID, index bindingIndex: Int)
  func setSamplerState(_ resourceID: MTLResourceID, index bindingIndex: Int)
}
public protocol MTL4CounterHeap: NSObjectProtocol { var label: String? { get set }; var count: Int { get }; var type: MTL4CounterHeapType { get }; func resolveCounterRange(_ range: Range<Int>) throws -> Data?; func invalidateCounterRange(_ range: Range<Int>) }
public protocol MTL4CommandQueue: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get }
  func commit(_ commandBuffers: [any MTL4CommandBuffer], options: MTL4CommitOptions?)
  func signalEvent(_ event: any MTLEvent, value: UInt64)
  func waitForEvent(_ event: any MTLEvent, value: UInt64)
  func signalDrawable(_ drawable: any MTLDrawable)
  func waitForDrawable(_ drawable: any MTLDrawable)
  func addResidencySet(_ residencySet: any MTLResidencySet)
  func addResidencySets(_ residencySets: [any MTLResidencySet])
  func removeResidencySet(_ residencySet: any MTLResidencySet)
  func removeResidencySets(_ residencySets: [any MTLResidencySet])
  func updateMappings(texture: any MTLTexture, heap: (any MTLHeap)?, operations: [MTL4UpdateSparseTextureMappingOperation])
  func updateMappings(buffer: any MTLBuffer, heap: (any MTLHeap)?, operations: [MTL4UpdateSparseBufferMappingOperation])
  func copyMappings(sourceTexture: any MTLTexture, destinationTexture: any MTLTexture, operations: [MTL4CopySparseTextureMappingOperation])
  func copyMappings(sourceBuffer: any MTLBuffer, destinationBuffer: any MTLBuffer, operations: [MTL4CopySparseBufferMappingOperation])
}
extension MTL4CommandQueue { public func commit(_ commandBuffers: [any MTL4CommandBuffer]) { commit(commandBuffers, options: nil) } }
public protocol MTL4CommandBuffer: NSObjectProtocol {
  var device: any MTLDevice { get }
  var label: String? { get set }
  func beginCommandBuffer(allocator: any MTL4CommandAllocator)
  func beginCommandBuffer(allocator: any MTL4CommandAllocator, options: MTL4CommandBufferOptions)
  func endCommandBuffer()
  func makeRenderCommandEncoder(descriptor: MTL4RenderPassDescriptor, options: MTL4RenderEncoderOptions) -> (any MTL4RenderCommandEncoder)?
  func makeComputeCommandEncoder() -> (any MTL4ComputeCommandEncoder)?
  func makeMachineLearningCommandEncoder() -> (any MTL4MachineLearningCommandEncoder)?
  func useResidencySet(_ residencySet: any MTLResidencySet)
  func useResidencySets(_ residencySets: [any MTLResidencySet])
  func pushDebugGroup(_ string: String)
  func popDebugGroup()
  func writeTimestamp(counterHeap: any MTL4CounterHeap, index: Int)
  func resolveCounterHeap(_ counterHeap: any MTL4CounterHeap, range: Range<Int>, buffer: MTL4BufferRange, fenceToWait: (any MTLFence)?, fenceToUpdate: (any MTLFence)?)
}
extension MTL4CommandBuffer {
  public func makeRenderCommandEncoder(descriptor: MTL4RenderPassDescriptor) -> (any MTL4RenderCommandEncoder)? { makeRenderCommandEncoder(descriptor: descriptor, options: []) }
  public func resolveCounterHeap(_ counterHeap: any MTL4CounterHeap, range: Range<Int>, buffer: MTL4BufferRange) { resolveCounterHeap(counterHeap, range: range, buffer: buffer, fenceToWait: nil, fenceToUpdate: nil) }
}
public protocol MTL4CommandEncoder: NSObjectProtocol {
  var label: String? { get set }
  var commandBuffer: (any MTL4CommandBuffer)? { get }
  func barrier(afterQueueStages: MTLStages, beforeStages: MTLStages, visibilityOptions: MTL4VisibilityOptions)
  func barrier(afterStages: MTLStages, beforeQueueStages: MTLStages, visibilityOptions: MTL4VisibilityOptions)
  func barrier(afterEncoderStages: MTLStages, beforeEncoderStages: MTLStages, visibilityOptions: MTL4VisibilityOptions)
  func updateFence(_ fence: any MTLFence, afterEncoderStages: MTLStages)
  func waitForFence(_ fence: any MTLFence, beforeEncoderStages: MTLStages)
  func insertDebugSignpost(_ string: String)
  func pushDebugGroup(_ string: String)
  func popDebugGroup()
  func endEncoding()
}
extension MTL4CommandEncoder {
  public func barrier(afterQueueStages: MTLStages, beforeStages: MTLStages) { barrier(afterQueueStages: afterQueueStages, beforeStages: beforeStages, visibilityOptions: .device) }
  public func barrier(afterStages: MTLStages, beforeQueueStages: MTLStages) { barrier(afterStages: afterStages, beforeQueueStages: beforeQueueStages, visibilityOptions: .device) }
  public func barrier(afterEncoderStages: MTLStages, beforeEncoderStages: MTLStages) { barrier(afterEncoderStages: afterEncoderStages, beforeEncoderStages: beforeEncoderStages, visibilityOptions: .device) }
}
public protocol MTL4RenderCommandEncoder: MTL4CommandEncoder {
  var tileWidth: Int { get }
  var tileHeight: Int { get }
  func setRenderPipelineState(_ pipelineState: any MTLRenderPipelineState)
  func setArgumentTable(_ argumentTable: (any MTL4ArgumentTable)?, stages: MTLRenderStages)
  func setViewport(_ viewport: MTLViewport)
  func setViewports(_ viewports: [MTLViewport])
  func setVertexAmplificationCount(_ count: Int)
  func setCullMode(_ cullMode: MTLCullMode)
  func setDepthClipMode(_ depthClipMode: MTLDepthClipMode)
  func setDepthBias(_ depthBias: Float, slopeScale: Float, clamp: Float)
  func setDepthTestBounds(_ bounds: ClosedRange<Float>)
  func setScissorRect(_ rect: MTLScissorRect)
  func setScissorRects(_ scissorRects: [MTLScissorRect])
  func setTriangleFillMode(_ fillMode: MTLTriangleFillMode)
  func setBlendColor(red: Float, green: Float, blue: Float, alpha: Float)
  func setDepthStencilState(_ depthStencilState: (any MTLDepthStencilState)?)
  func setStencilReferenceValue(_ referenceValue: UInt32)
  func setStencilReferenceValue(front: UInt32, back: UInt32)
  func setVisibilityResultMode(_ mode: MTLVisibilityResultMode, offset: Int)
  func setColorStoreAction(_ storeAction: MTLStoreAction, index: Int)
  func setDepthStoreAction(_ storeAction: MTLStoreAction)
  func setStencilStoreAction(_ storeAction: MTLStoreAction)
  func setColorAttachmentMap(_ mapping: MTLLogicalToPhysicalColorAttachmentMap?)
  func setFrontFacing(_ frontFacingWinding: MTLWinding)
  func setThreadgroupMemoryLength(_ length: Int, offset: Int, index: Int)
  func setObjectThreadgroupMemoryLength(_ length: Int, index: Int)
  func drawPrimitives(primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int)
  func drawPrimitives(primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int)
  func drawPrimitives(primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int)
  func drawPrimitives(primitiveType: MTLPrimitiveType, indirectBuffer: MTLGPUAddress)
  func drawIndexedPrimitives(primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int)
  func drawIndexedPrimitives(primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, instanceCount: Int)
  func drawIndexedPrimitives(primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int)
  func drawIndexedPrimitives(primitiveType: MTLPrimitiveType, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, indirectBuffer: MTLGPUAddress)
  func executeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func executeCommands(buffer: any MTLIndirectCommandBuffer, indirectBuffer: MTLGPUAddress)
  func drawMeshThreadgroups(threadgroupsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize)
  func drawMeshThreads(threadsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize)
  func drawMeshThreadgroups(indirectBuffer: MTLGPUAddress, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize)
  func dispatchThreadsPerTile(_ threadsPerTile: MTLSize)
  func writeTimestamp(granularity: MTL4TimestampGranularity, after stage: MTLRenderStages, counterHeap: any MTL4CounterHeap, index: Int)
}
public protocol MTL4ComputeCommandEncoder: MTL4CommandEncoder {
  func stages() -> MTLStages
  func setComputePipelineState(_ state: any MTLComputePipelineState)
  func setArgumentTable(_ argumentTable: (any MTL4ArgumentTable)?)
  func setThreadgroupMemoryLength(_ length: Int, index: Int)
  func setImageblockSize(width: Int, height: Int)
  func dispatchThreads(threadsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func dispatchThreadgroups(threadgroupsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func dispatchThreadgroups(indirectBuffer: MTLGPUAddress, threadsPerThreadgroup: MTLSize)
  func dispatchThreads(indirectBuffer: MTLGPUAddress)
  func executeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func executeCommands(buffer: any MTLIndirectCommandBuffer, indirectBuffer: MTLGPUAddress)
  func copy(sourceTexture: any MTLTexture, destinationTexture: any MTLTexture)
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, sliceCount: Int, levelCount: Int)
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin)
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationBuffer: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int, options: MTLBlitOption)
  func copy(sourceBuffer: any MTLBuffer, sourceOffset: Int, destinationBuffer: any MTLBuffer, destinationOffset: Int, size: Int)
  func copy(sourceBuffer: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin, options: MTLBlitOption)
  func generateMipmaps(texture: any MTLTexture)
  func fill(buffer: any MTLBuffer, range: Range<Int>, value: UInt8)
  func optimizeContents(forGPUAccess texture: any MTLTexture)
  func optimizeContents(forGPUAccess texture: any MTLTexture, slice: Int, level: Int)
  func optimizeContents(forCPUAccess texture: any MTLTexture)
  func optimizeContents(forCPUAccess texture: any MTLTexture, slice: Int, level: Int)
  func resetCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func copyCommands(sourceBuffer: any MTLIndirectCommandBuffer, sourceRange: Range<Int>, destinationBuffer: any MTLIndirectCommandBuffer, destinationIndex: Int)
  func optimizeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func writeTimestamp(granularity: MTL4TimestampGranularity, counterHeap: any MTL4CounterHeap, index: Int)
}
extension MTL4ComputeCommandEncoder {
  public func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationBuffer: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int) {
    copy(sourceTexture: sourceTexture, sourceSlice: sourceSlice, sourceLevel: sourceLevel, sourceOrigin: sourceOrigin, sourceSize: sourceSize, destinationBuffer: destinationBuffer, destinationOffset: destinationOffset, destinationBytesPerRow: destinationBytesPerRow, destinationBytesPerImage: destinationBytesPerImage, options: [])
  }
  public func copy(sourceBuffer: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin) {
    copy(sourceBuffer: sourceBuffer, sourceOffset: sourceOffset, sourceBytesPerRow: sourceBytesPerRow, sourceBytesPerImage: sourceBytesPerImage, sourceSize: sourceSize, destinationTexture: destinationTexture, destinationSlice: destinationSlice, destinationLevel: destinationLevel, destinationOrigin: destinationOrigin, options: [])
  }
}
public protocol MTL4BinaryFunction: NSObjectProtocol, Sendable { var name: String? { get }; var functionType: MTLFunctionType { get } }
public protocol MTL4Archive: NSObjectProtocol, Sendable { var label: String? { get set } }
public protocol MTL4PipelineDataSetSerializer: NSObjectProtocol { func serializeAsPipelinesScript() throws -> Data; func serializeAsArchiveAndFlush(url: URL) throws }
/// What a network wants, for its buffers
public final class MTL4MachineLearningPipelineReflection: NSObject, @unchecked Sendable { public var bindings: [any MTLBinding] { [] } }
public protocol MTL4MachineLearningPipelineState: MTLAllocation, Sendable { var reflection: MTL4MachineLearningPipelineReflection? { get }; var label: String? { get }; var device: any MTLDevice { get }; var intermediatesHeapSize: Int { get } }
public protocol MTL4MachineLearningCommandEncoder: MTL4CommandEncoder { func setPipelineState(_ pipelineState: any MTL4MachineLearningPipelineState); func setArgumentTable(_ argumentTable: any MTL4ArgumentTable); func dispatchNetwork(intermediatesHeap: any MTLHeap) }
public protocol MTL4Compiler: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get }
  var pipelineDataSetSerializer: (any MTL4PipelineDataSetSerializer)? { get }
  func makeLibrary(descriptor: MTL4LibraryDescriptor) throws -> any MTLLibrary
  func _simPipeline(_ d: MTL4PipelineDescriptor) throws -> any MTLRenderPipelineState
  func _simPipeline(_ d: MTL4ComputePipelineDescriptor) throws -> any MTLComputePipelineState
}
extension MTL4Compiler {
  public nonisolated(nonsending) func makeLibrary(descriptor: MTL4LibraryDescriptor) async throws -> any MTLLibrary { let l = try device.makeLibrary(source: descriptor.source ?? "", options: descriptor.options); l.label = descriptor.name; return l }
  public func makeRenderPipelineState(descriptor: MTL4PipelineDescriptor, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) throws -> any MTLRenderPipelineState { try _simPipeline(descriptor) }
  public func makeRenderPipelineState(descriptor: MTL4PipelineDescriptor, dynamicLinkingDescriptor: MTL4RenderPipelineDynamicLinkingDescriptor?, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) throws -> any MTLRenderPipelineState { try _simPipeline(descriptor) }
  public nonisolated(nonsending) func makeRenderPipelineState(descriptor: MTL4PipelineDescriptor, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) async throws -> any MTLRenderPipelineState { try _simPipeline(descriptor) }
  public nonisolated(nonsending) func makeRenderPipelineState(descriptor: MTL4PipelineDescriptor, dynamicLinkingDescriptor: MTL4RenderPipelineDynamicLinkingDescriptor?, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) async throws -> any MTLRenderPipelineState { try _simPipeline(descriptor) }
  public func makeComputePipelineState(descriptor: MTL4ComputePipelineDescriptor, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) throws -> any MTLComputePipelineState { try _simPipeline(descriptor) }
  public func makeComputePipelineState(descriptor: MTL4ComputePipelineDescriptor, dynamicLinkingDescriptor: MTL4PipelineStageDynamicLinkingDescriptor?, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) throws -> any MTLComputePipelineState { try _simPipeline(descriptor) }
  public nonisolated(nonsending) func makeComputePipelineState(descriptor: MTL4ComputePipelineDescriptor, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) async throws -> any MTLComputePipelineState { try _simPipeline(descriptor) }
  public nonisolated(nonsending) func makeComputePipelineState(descriptor: MTL4ComputePipelineDescriptor, dynamicLinkingDescriptor: MTL4PipelineStageDynamicLinkingDescriptor?, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) async throws -> any MTLComputePipelineState { try _simPipeline(descriptor) }
  /// The functions of a pipeline with other colors, blending and masks
  public func makeRenderPipelineStateBySpecialization(descriptor: MTL4PipelineDescriptor, pipeline: any MTLRenderPipelineState) throws -> any MTLRenderPipelineState {
    guard let new = descriptor as? MTL4RenderPipelineDescriptor, let old = (pipeline as? RenderPipeline)?.made else { throw MTLLibraryError(.unsupported, "Only a pipeline of a Metal 4 compiler can be specialized.") }
    let d = old.copy() as! MTL4RenderPipelineDescriptor; d.label = new.label ?? d.label
    for (i, a) in new.colorAttachments.all { d.colorAttachments[i] = a }
    return try _simPipeline(d)
  }
  public func makeBinaryFunction(descriptor: MTL4BinaryFunctionDescriptor, compilerTaskOptions: MTL4CompilerTaskOptions? = nil) throws -> any MTL4BinaryFunction { throw MTLLibraryError(.unsupported, "This device has no function pointers: supportsFunctionPointers is false.") }
  public func makeDynamicLibrary(library: any MTLLibrary) throws -> any MTLDynamicLibrary { try device.makeDynamicLibrary(library: library) }
  public func makeDynamicLibrary(url: URL) throws -> any MTLDynamicLibrary { try device.makeDynamicLibrary(url: url) }
  public func makeMachineLearningPipelineState(descriptor: MTL4MachineLearningPipelineDescriptor) throws -> any MTL4MachineLearningPipelineState { throw MTLLibraryError(.unsupported, "This device doesn't run networks in a command encoder.") }
}
open class MTL4RenderPipelineDynamicLinkingDescriptor: NSObject, NSCopying {
  public private(set) var vertexLinkingDescriptor = MTL4PipelineStageDynamicLinkingDescriptor(), fragmentLinkingDescriptor = MTL4PipelineStageDynamicLinkingDescriptor(), tileLinkingDescriptor = MTL4PipelineStageDynamicLinkingDescriptor(), objectLinkingDescriptor = MTL4PipelineStageDynamicLinkingDescriptor(), meshLinkingDescriptor = MTL4PipelineStageDynamicLinkingDescriptor()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); vertexLinkingDescriptor.fill(c.vertexLinkingDescriptor); fragmentLinkingDescriptor.fill(c.fragmentLinkingDescriptor); return c }
}

public protocol MTLResourceViewPool: NSObjectProtocol { var baseResourceID: MTLResourceID { get }; var resourceViewCount: Int { get }; var device: any MTLDevice { get }; var label: String? { get }; func copyResourceViews(sourcePool: any MTLResourceViewPool, sourceRange: Range<Int>, destinationIndex: Int) -> MTLResourceID }
public protocol MTLTextureViewPool: MTLResourceViewPool {
  func setTextureView(texture: any MTLTexture, index: Int) -> MTLResourceID
  func setTextureView(texture: any MTLTexture, descriptor: MTLTextureViewDescriptor, index: Int) -> MTLResourceID
  func setTextureView(buffer: any MTLBuffer, descriptor: MTLTextureDescriptor, offset: Int, bytesPerRow: Int, index: Int) -> MTLResourceID
}

// MARK: The device

extension MTLDevice {
  public func makeMTL4CommandQueue() -> (any MTL4CommandQueue)? { Queue4(MTL4CommandQueueDescriptor()) }
  public func makeMTL4CommandQueue(descriptor: MTL4CommandQueueDescriptor) throws -> any MTL4CommandQueue { Queue4(descriptor) }
  public func makeCommandAllocator() -> (any MTL4CommandAllocator)? { Allocator4(nil) }
  public func makeCommandAllocator(descriptor: MTL4CommandAllocatorDescriptor) throws -> any MTL4CommandAllocator { Allocator4(descriptor.label) }
  public func makeCommandBuffer() -> (any MTL4CommandBuffer)? { Buffer4() }
  public func makeArgumentTable(descriptor: MTL4ArgumentTableDescriptor) throws -> any MTL4ArgumentTable { Table4(descriptor) }
  public func makeCompiler(descriptor: MTL4CompilerDescriptor) throws -> any MTL4Compiler { Compiler4(descriptor) }
  public func makeCounterHeap(descriptor: MTL4CounterHeapDescriptor) throws -> any MTL4CounterHeap { Heap4(descriptor) }
  public func size(ofCounterHeapEntry type: MTL4CounterHeapType) -> Int { MemoryLayout<MTL4TimestampHeapEntry>.size }
  public func makePipelineDataSetSerializer(descriptor: MTL4PipelineDataSetSerializerDescriptor) -> any MTL4PipelineDataSetSerializer { Serializer4() }
  public func makeArchive(url: URL) throws -> any MTL4Archive { throw MTLLibraryError(.unsupported, "Archives of compiled pipelines belong to Apple's processors. Compile the pipeline instead.") }
  public func makeTextureViewPool(descriptor: MTLResourceViewPoolDescriptor) throws -> any MTLTextureViewPool { ViewPool(descriptor) }
}
final class Allocator4: NSObject, MTL4CommandAllocator {
  let label: String?
  init(_ l: String?) { label = l }
  var device: any MTLDevice { Device.shared }
  func allocatedSize() -> UInt64 { 0 }
  func reset() {}
}
final class ViewPool: NSObject, MTLTextureViewPool {
  // IDs are addresses of the views, so they don't follow each other as Apple's do.
  let label: String?, resourceViewCount: Int
  private var views: [Int: any MTLTexture] = [:]
  init(_ d: MTLResourceViewPoolDescriptor) { label = d.label; resourceViewCount = d.resourceViewCount }
  var device: any MTLDevice { Device.shared }
  var baseResourceID: MTLResourceID { views[0]?.gpuResourceID ?? MTLResourceID() }
  private func put(_ t: (any MTLTexture)?, _ i: Int) -> MTLResourceID { views[i] = t; return t?.gpuResourceID ?? MTLResourceID() }
  func setTextureView(texture: any MTLTexture, index: Int) -> MTLResourceID { put(texture, index) }
  func setTextureView(texture: any MTLTexture, descriptor: MTLTextureViewDescriptor, index: Int) -> MTLResourceID { put(texture.newTextureView(with: descriptor), index) }
  func setTextureView(buffer: any MTLBuffer, descriptor: MTLTextureDescriptor, offset: Int, bytesPerRow: Int, index: Int) -> MTLResourceID { put(buffer.makeTexture(descriptor: descriptor, offset: offset, bytesPerRow: bytesPerRow), index) }
  func copyResourceViews(sourcePool: any MTLResourceViewPool, sourceRange: Range<Int>, destinationIndex: Int) -> MTLResourceID {
    guard let from = sourcePool as? ViewPool else { return MTLResourceID() }
    for (k, i) in sourceRange.enumerated() { views[destinationIndex + k] = from.views[i] }; return views[destinationIndex]?.gpuResourceID ?? MTLResourceID()
  }
}
final class Heap4: NSObject, MTL4CounterHeap, @unchecked Sendable {
  var label: String?
  let count: Int, type: MTL4CounterHeapType
  private let lock = NSLock()
  private var times: [UInt64]
  init(_ d: MTL4CounterHeapDescriptor) { count = d.count; type = d.type; times = Array(repeating: 0, count: d.count) }
  func write(_ i: Int) { lock.withLock { if times.indices.contains(i) { times[i] = DispatchTime.now().uptimeNanoseconds } } }
  func resolveCounterRange(_ range: Range<Int>) throws -> Data? { lock.withLock { range.upperBound <= count ? times[range].withUnsafeBytes { Data($0) } : nil } }
  func invalidateCounterRange(_ range: Range<Int>) { lock.withLock { for i in range.clamped(to: 0..<count) { times[i] = 0 } } }
}
final class Serializer4: NSObject, MTL4PipelineDataSetSerializer {
  func serializeAsPipelinesScript() throws -> Data { throw MTLLibraryError(.unsupported, "Pipelines are not written down here.") }
  func serializeAsArchiveAndFlush(url: URL) throws { throw MTLLibraryError(.unsupported, "Pipelines are not written down here.") }
}

// MARK: Pipelines

final class Compiler4: NSObject, MTL4Compiler, @unchecked Sendable {
  let label: String?, pipelineDataSetSerializer: (any MTL4PipelineDataSetSerializer)?
  init(_ d: MTL4CompilerDescriptor) { label = d.label; pipelineDataSetSerializer = d.pipelineDataSetSerializer }
  var device: any MTLDevice { Device.shared }
  func makeLibrary(descriptor d: MTL4LibraryDescriptor) throws -> any MTLLibrary { let l = try device.makeLibrary(source: d.source ?? "", options: d.options); l.label = d.name; return l }
  private func function(_ d: MTL4FunctionDescriptor?) throws -> (any MTLFunction)? {
    switch d {
    case nil: return nil
    case let d as MTL4LibraryFunctionDescriptor:
      guard let f = d.library?.makeFunction(name: d.name ?? "") else { throw MTLLibraryError(.functionNotFound, "The library has no function \(d.name ?? "without a name").") }
      return f
    case let d as MTL4SpecializedFunctionDescriptor:
      guard let of = d.functionDescriptor as? MTL4LibraryFunctionDescriptor, let library = of.library, let name = of.name else { throw MTLLibraryError(.functionNotFound, "A specialized function needs one of a library.") }
      return try library.makeFunction(name: name, constantValues: d.constantValues ?? MTLFunctionConstantValues())
    default: throw MTLLibraryError(.unsupported, "This device can't stitch functions together.")
    }
  }
  func _simPipeline(_ d: MTL4PipelineDescriptor) throws -> any MTLRenderPipelineState {
    guard let d = d as? MTL4RenderPipelineDescriptor else { throw MTLLibraryError(.unsupported, "This device has no tile or mesh shaders.") }
    let o = MTLRenderPipelineDescriptor()
    o.label = d.label; o.vertexFunction = try function(d.vertexFunctionDescriptor); o.fragmentFunction = try function(d.fragmentFunctionDescriptor); o.vertexDescriptor = d.vertexDescriptor
    o.rasterSampleCount = d.rasterSampleCount; o.isAlphaToCoverageEnabled = d.alphaToCoverageState == .enabled; o.isAlphaToOneEnabled = d.alphaToOneState == .enabled; o.isRasterizationEnabled = d.isRasterizationEnabled; o.inputPrimitiveTopology = d.inputPrimitiveTopology
    o.supportIndirectCommandBuffers = d.supportIndirectCommandBuffers == .enabled
    for (i, a) in d.colorAttachments.all {
      let c = o.colorAttachments[i]!; // A pipeline that leaves things open is only a start for others, so any choice will do.
      c.pixelFormat = a.pixelFormat == .unspecialized ? .bgra8Unorm : a.pixelFormat; c.writeMask = a.writeMask == .unspecialized ? .all : a.writeMask; c.isBlendingEnabled = a.blendingState == .enabled
      (c.sourceRGBBlendFactor, c.destinationRGBBlendFactor, c.rgbBlendOperation) = (a.sourceRGBBlendFactor, a.destinationRGBBlendFactor, a.rgbBlendOperation)
      (c.sourceAlphaBlendFactor, c.destinationAlphaBlendFactor, c.alphaBlendOperation) = (a.sourceAlphaBlendFactor, a.destinationAlphaBlendFactor, a.alphaBlendOperation)
    }
    let p = try device.makeRenderPipelineState(descriptor: o); (p as? RenderPipeline)?.made = d.copy() as? MTL4RenderPipelineDescriptor; return p
  }
  func _simPipeline(_ d: MTL4ComputePipelineDescriptor) throws -> any MTLComputePipelineState {
    let o = MTLComputePipelineDescriptor()
    o.label = d.label; o.computeFunction = try function(d.computeFunctionDescriptor); o.maxTotalThreadsPerThreadgroup = d.maxTotalThreadsPerThreadgroup; o.requiredThreadsPerThreadgroup = d.requiredThreadsPerThreadgroup
    o.threadGroupSizeIsMultipleOfThreadExecutionWidth = d.threadGroupSizeIsMultipleOfThreadExecutionWidth; o.supportIndirectCommandBuffers = d.supportIndirectCommandBuffers == .enabled
    return try device.makeComputePipelineState(descriptor: o, options: [], reflection: nil as UnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?)
  }
}

// MARK: Commands

final class Table4: NSObject, MTL4ArgumentTable {
  let label: String?
  fileprivate var buffers: [Int: (UInt64, Int?)] = [:], textures: [Int: UInt64] = [:], samplers: [Int: UInt64] = [:], version = 0
  init(_ d: MTL4ArgumentTableDescriptor) { label = d.label }
  var device: any MTLDevice { Device.shared }
  func setAddress(_ a: MTLGPUAddress, index: Int) { buffers[index] = (a, nil); version += 1 }
  func setAddress(_ a: MTLGPUAddress, attributeStride: Int, index: Int) { buffers[index] = (a, attributeStride); version += 1 }
  func setResource(_ r: MTLResourceID, bufferIndex: Int) { buffers[bufferIndex] = (r._impl, nil); version += 1 }
  func setTexture(_ r: MTLResourceID, index: Int) { textures[index] = r._impl; version += 1 }
  func setSamplerState(_ r: MTLResourceID, index: Int) { samplers[index] = r._impl; version += 1 }
}
private func memory(_ a: UInt64) -> UnsafeMutableRawPointer? { UnsafeMutableRawPointer(bitPattern: UInt(a)) }
/// A table that an encoder uses. A draw takes what the table holds at that moment.
struct Binding {
  var table: Table4?
  private var version = -1
  init(_ t: Table4? = nil) { table = t }
  mutating func apply(_ s: inout Stage, _ keep: Keeper) {
    guard let t = table, t.version != version else { return }
    version = t.version
    let a = s.change()
    for (i, (p, stride)) in t.buffers where Arguments.fits(i, TMBuffers) { a.buffer(memory(p), 0, i); if let stride { s.stride(stride, i) } }
    for (i, p) in t.textures where Arguments.fits(i, TMTextures) { cm_texture(a.shared, UInt32(i), memory(p).map { UnsafePointer($0.assumingMemoryBound(to: TMTexture.self)) }) }
    for (i, v) in t.samplers where Arguments.fits(i, TMSamplers) { cm_sampler(a.shared, UInt32(i), withUnsafeBytes(of: v) { UnsafePointer(keep.copy($0.baseAddress!, 8).assumingMemoryBound(to: TMSampler.self)) }) }
  }
}
final class Feedback4: NSObject, MTL4CommitFeedback { let error: (any Error)? = nil, gpuStartTime: Double, gpuEndTime: Double; init(_ a: Double, _ b: Double) { gpuStartTime = a; gpuEndTime = b } }
final class Queue4: NSObject, MTL4CommandQueue, @unchecked Sendable {
  let label: String?
  private let queue = Queue(), feedback: DispatchQueue
  init(_ d: MTL4CommandQueueDescriptor) { label = d.label; feedback = d.feedbackQueue ?? DispatchQueue(label: "Metal 4 feedback") }
  var device: any MTLDevice { Device.shared }
  private func one(_ body: (CommandBuffer) -> Void) { let b = CommandBuffer(queue); body(b); b.commit() }
  func commit(_ all: [any MTL4CommandBuffer], options: MTL4CommitOptions?) {
    let work = all.compactMap { ($0 as? Buffer4)?.take() }, tell = options?.handlers ?? [], feedback = feedback
    for b in work { b.queue = queue; b.commit() }
    guard !tell.isEmpty else { return }
    nonisolated(unsafe) let first = work.first
    one { $0.addCompletedHandler { last in let f = Unchecked(Feedback4(first?.gpuStartTime ?? last.gpuStartTime, last.gpuEndTime)); feedback.async { for t in tell { t(f.value) } } } }
  }
  func signalEvent(_ event: any MTLEvent, value: UInt64) { one { $0.encodeSignalEvent(event, value: value) } }
  func waitForEvent(_ event: any MTLEvent, value: UInt64) { one { $0.encodeWaitForEvent(event, value: value) } }
  func signalDrawable(_ drawable: any MTLDrawable) {}
  func waitForDrawable(_ drawable: any MTLDrawable) {}
  func addResidencySet(_ s: any MTLResidencySet) {}
  func addResidencySets(_ s: [any MTLResidencySet]) {}
  func removeResidencySet(_ s: any MTLResidencySet) {}
  func removeResidencySets(_ s: [any MTLResidencySet]) {}
  func updateMappings(texture: any MTLTexture, heap: (any MTLHeap)?, operations: [MTL4UpdateSparseTextureMappingOperation]) {}
  func updateMappings(buffer: any MTLBuffer, heap: (any MTLHeap)?, operations: [MTL4UpdateSparseBufferMappingOperation]) {}
  func copyMappings(sourceTexture: any MTLTexture, destinationTexture: any MTLTexture, operations: [MTL4CopySparseTextureMappingOperation]) {}
  func copyMappings(sourceBuffer: any MTLBuffer, destinationBuffer: any MTLBuffer, operations: [MTL4CopySparseBufferMappingOperation]) {}
}
final class Buffer4: NSObject, MTL4CommandBuffer {
  var label: String?
  fileprivate var work: CommandBuffer?
  private var ended = false
  private static let nowhere = Queue()
  var device: any MTLDevice { Device.shared }
  func beginCommandBuffer(allocator: any MTL4CommandAllocator) { work = CommandBuffer(Buffer4.nowhere); work?.label = label; ended = false }
  func beginCommandBuffer(allocator: any MTL4CommandAllocator, options: MTL4CommandBufferOptions) { beginCommandBuffer(allocator: allocator) }
  func endCommandBuffer() { ended = true }
  func take() -> CommandBuffer? {
    guard ended, let b = work else { NSLog("tapsim: a Metal 4 command buffer was committed without endCommandBuffer(), or twice"); return nil }
    work = nil; return b
  }
  func makeRenderCommandEncoder(descriptor: MTL4RenderPassDescriptor, options: MTL4RenderEncoderOptions) -> (any MTL4RenderCommandEncoder)? { work.map { RenderEncoder4(self, RenderEncoder($0, Pass(descriptor.d, $0))) } }
  func makeComputeCommandEncoder() -> (any MTL4ComputeCommandEncoder)? { work.map { ComputeEncoder4(self, $0) } }
  func makeMachineLearningCommandEncoder() -> (any MTL4MachineLearningCommandEncoder)? { nil }
  func useResidencySet(_ s: any MTLResidencySet) {}
  func useResidencySets(_ s: [any MTLResidencySet]) {}
  func pushDebugGroup(_ string: String) {}
  func popDebugGroup() {}
  func writeTimestamp(counterHeap: any MTL4CounterHeap, index: Int) { let h = counterHeap as? Heap4; work?.add { h?.write(index) } }
  func resolveCounterHeap(_ heap: any MTL4CounterHeap, range: Range<Int>, buffer: MTL4BufferRange, fenceToWait: (any MTLFence)?, fenceToUpdate: (any MTLFence)?) {
    let h = heap as? Heap4
    work?.add { if let d = try? h?.resolveCounterRange(range), let to = memory(buffer.bufferAddress) { d.prefix(Int(min(buffer.length, UInt64(d.count)))).withUnsafeBytes { if $0.count > 0 { memcpy(to, $0.baseAddress!, $0.count) } } } }
  }
}
class Encoder4: NSObject {
  private let owner: Buffer4
  var label: String?
  init(_ b: Buffer4) { owner = b }
  var commandBuffer: (any MTL4CommandBuffer)? { owner }
  func barrier(afterQueueStages: MTLStages, beforeStages: MTLStages, visibilityOptions: MTL4VisibilityOptions) {}
  func barrier(afterStages: MTLStages, beforeQueueStages: MTLStages, visibilityOptions: MTL4VisibilityOptions) {}
  func barrier(afterEncoderStages: MTLStages, beforeEncoderStages: MTLStages, visibilityOptions: MTL4VisibilityOptions) {}
  func updateFence(_ fence: any MTLFence, afterEncoderStages: MTLStages) {}
  func waitForFence(_ fence: any MTLFence, beforeEncoderStages: MTLStages) {}
  func insertDebugSignpost(_ string: String) {}
  func pushDebugGroup(_ string: String) {}
  func popDebugGroup() {}
}
final class RenderEncoder4: Encoder4, MTL4RenderCommandEncoder {
  private let e: RenderEncoder
  private var first = Binding(), second = Binding()
  init(_ b: Buffer4, _ e: RenderEncoder) { self.e = e; super.init(b) }
  /// The encoder below, with what the tables hold now
  private var ready: RenderEncoder { first.apply(&e.first, e.keep); second.apply(&e.second, e.keep); return e }
  let tileWidth = 32, tileHeight = 32
  func endEncoding() { e.endEncoding() }
  func setArgumentTable(_ t: (any MTL4ArgumentTable)?, stages: MTLRenderStages) {
    if stages.contains(.vertex) { first = Binding(t as? Table4) }
    if stages.contains(.fragment) { second = Binding(t as? Table4) }
  }
  func setRenderPipelineState(_ p: any MTLRenderPipelineState) { e.setRenderPipelineState(p) }
  func setViewport(_ v: MTLViewport) { e.setViewport(v) }
  func setViewports(_ v: [MTLViewport]) { e.setViewports(v) }
  func setVertexAmplificationCount(_ count: Int) {}
  func setCullMode(_ m: MTLCullMode) { e.setCullMode(m) }
  func setDepthClipMode(_ m: MTLDepthClipMode) { e.setDepthClipMode(m) }
  func setDepthBias(_ b: Float, slopeScale: Float, clamp: Float) { e.setDepthBias(b, slopeScale: slopeScale, clamp: clamp) }
  func setDepthTestBounds(_ bounds: ClosedRange<Float>) {}
  func setScissorRect(_ r: MTLScissorRect) { e.setScissorRect(r) }
  func setScissorRects(_ r: [MTLScissorRect]) { e.setScissorRects(r) }
  func setTriangleFillMode(_ m: MTLTriangleFillMode) { e.setTriangleFillMode(m) }
  func setBlendColor(red: Float, green: Float, blue: Float, alpha: Float) { e.setBlendColor(red: red, green: green, blue: blue, alpha: alpha) }
  func setDepthStencilState(_ s: (any MTLDepthStencilState)?) { e.setDepthStencilState(s) }
  func setStencilReferenceValue(_ v: UInt32) { e.setStencilReferenceValue(v) }
  func setStencilReferenceValue(front: UInt32, back: UInt32) { e.setStencilReferenceValues(front: front, back: back) }
  func setVisibilityResultMode(_ m: MTLVisibilityResultMode, offset: Int) { e.setVisibilityResultMode(m, offset: offset) }
  func setColorStoreAction(_ a: MTLStoreAction, index: Int) { e.setColorStoreAction(a, index: index) }
  func setDepthStoreAction(_ a: MTLStoreAction) { e.setDepthStoreAction(a) }
  func setStencilStoreAction(_ a: MTLStoreAction) { e.setStencilStoreAction(a) }
  func setColorAttachmentMap(_ mapping: MTLLogicalToPhysicalColorAttachmentMap?) {}
  func setFrontFacing(_ w: MTLWinding) { e.setFrontFacing(w) }
  func setThreadgroupMemoryLength(_ length: Int, offset: Int, index: Int) {}
  func setObjectThreadgroupMemoryLength(_ length: Int, index: Int) {}
  func drawPrimitives(primitiveType t: MTLPrimitiveType, vertexStart: Int, vertexCount: Int) { ready.add(Draw(type: t, start: vertexStart, count: vertexCount)) }
  func drawPrimitives(primitiveType t: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int) { ready.add(Draw(type: t, start: vertexStart, count: vertexCount, instances: instanceCount)) }
  func drawPrimitives(primitiveType t: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int) { ready.add(Draw(type: t, start: vertexStart, count: vertexCount, instances: instanceCount, baseInstance: baseInstance)) }
  func drawPrimitives(primitiveType t: MTLPrimitiveType, indirectBuffer: MTLGPUAddress) { if let p = memory(indirectBuffer) { ready.add(Draw(type: t, indirect: UnsafeRawPointer(p))) } }
  private func indexed(_ t: MTLPrimitiveType, _ count: Int, _ it: MTLIndexType, _ at: MTLGPUAddress, _ length: Int, _ instances: Int = 1, _ vertex: Int = 0, _ instance: Int = 0, _ indirect: UnsafeRawPointer? = nil) {
    guard let p = memory(at) else { return }
    ready.add(Draw(type: t, count: count, instances: instances, baseVertex: vertex, baseInstance: instance, indices: UnsafeRawPointer(p), small: it == .uint16, available: length / (it == .uint16 ? 2 : 4), indirect: indirect))
  }
  func drawIndexedPrimitives(primitiveType t: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int) { indexed(t, indexCount, indexType, indexBuffer, indexBufferLength) }
  func drawIndexedPrimitives(primitiveType t: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, instanceCount: Int) { indexed(t, indexCount, indexType, indexBuffer, indexBufferLength, instanceCount) }
  func drawIndexedPrimitives(primitiveType t: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int) { indexed(t, indexCount, indexType, indexBuffer, indexBufferLength, instanceCount, baseVertex, baseInstance) }
  func drawIndexedPrimitives(primitiveType t: MTLPrimitiveType, indexType: MTLIndexType, indexBuffer: MTLGPUAddress, indexBufferLength: Int, indirectBuffer: MTLGPUAddress) { if let p = memory(indirectBuffer) { indexed(t, 0, indexType, indexBuffer, indexBufferLength, 0, 0, 0, UnsafeRawPointer(p)) } }
  func executeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>) { ready.execute(buffer) { range } }
  func executeCommands(buffer: any MTLIndirectCommandBuffer, indirectBuffer: MTLGPUAddress) { if let p = memory(indirectBuffer) { ready.execute(buffer) { IndirectBuffer.range(p) } } }
  private func noMeshes() { NSLog("tapsim: this device has no mesh or tile shaders, so a Metal 4 draw with them shows nothing") }
  func drawMeshThreadgroups(threadgroupsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { noMeshes() }
  func drawMeshThreads(threadsPerGrid: MTLSize, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { noMeshes() }
  func drawMeshThreadgroups(indirectBuffer: MTLGPUAddress, threadsPerObjectThreadgroup: MTLSize, threadsPerMeshThreadgroup: MTLSize) { noMeshes() }
  func dispatchThreadsPerTile(_ threadsPerTile: MTLSize) { noMeshes() }
  func writeTimestamp(granularity: MTL4TimestampGranularity, after stage: MTLRenderStages, counterHeap: any MTL4CounterHeap, index: Int) { let h = counterHeap as? Heap4; e.work.append { _ in h?.write(index) } }
}
/// Metal 4 has one encoder for computing and copying.
final class ComputeEncoder4: Encoder4, MTL4ComputeCommandEncoder {
  private let e: ComputeEncoder, blit: BlitEncoder, work: CommandBuffer
  private var table = Binding(), used: MTLStages = []
  init(_ b: Buffer4, _ c: CommandBuffer) { work = c; e = ComputeEncoder(c, .serial); blit = BlitEncoder(c); super.init(b) }
  private var ready: ComputeEncoder { table.apply(&e.first, e.keep); used.insert(.dispatch); return e }
  private var copying: BlitEncoder { used.insert(.blit); return blit }
  func endEncoding() { e.endEncoding(); blit.endEncoding() }
  func add(_ body: @escaping @Sendable () -> Void) { copying.buffer.add(body) }
  func stages() -> MTLStages { used }
  func setComputePipelineState(_ s: any MTLComputePipelineState) { e.setComputePipelineState(s) }
  func setArgumentTable(_ t: (any MTL4ArgumentTable)?) { table = Binding(t as? Table4) }
  func setThreadgroupMemoryLength(_ length: Int, index: Int) { e.setThreadgroupMemoryLength(length, index: index) }
  func setImageblockSize(width: Int, height: Int) {}
  func dispatchThreads(threadsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize) { ready.dispatchThreads(threadsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup) }
  func dispatchThreadgroups(threadgroupsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize) { ready.dispatchThreadgroups(threadgroupsPerGrid, threadsPerThreadgroup: threadsPerThreadgroup) }
  func dispatchThreadgroups(indirectBuffer: MTLGPUAddress, threadsPerThreadgroup s: MTLSize) {
    guard let p = memory(indirectBuffer) else { return }
    ready.add(s, { let n = p.loadUnaligned(as: MTLDispatchThreadgroupsIndirectArguments.self).threadgroupsPerGrid; return MTLSize(width: Int(n.0), height: Int(n.1), depth: Int(n.2)) }, nil)
  }
  func dispatchThreads(indirectBuffer: MTLGPUAddress) {
    guard let p = memory(indirectBuffer) else { return }
    // Six numbers: threads of the grid, then of a group
    ready.addThreads { let n = (0..<6).map { Int(p.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) }; return (MTLSize(width: n[0], height: n[1], depth: n[2]), MTLSize(width: n[3], height: n[4], depth: n[5])) }
  }
  func executeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>) { ready.executeCommandsInBuffer(buffer, range: range) }
  func executeCommands(buffer: any MTLIndirectCommandBuffer, indirectBuffer: MTLGPUAddress) { if let p = memory(indirectBuffer) { ready.execute(buffer) { IndirectBuffer.range(p) } } }
  func copy(sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) { copying.copy(from: sourceTexture, to: destinationTexture) }
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, sliceCount: Int, levelCount: Int) { copying.copy(from: sourceTexture, sourceSlice: sourceSlice, sourceLevel: sourceLevel, to: destinationTexture, destinationSlice: destinationSlice, destinationLevel: destinationLevel, sliceCount: sliceCount, levelCount: levelCount) }
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin) { copying.copy(from: sourceTexture, sourceSlice: sourceSlice, sourceLevel: sourceLevel, sourceOrigin: sourceOrigin, sourceSize: sourceSize, to: destinationTexture, destinationSlice: destinationSlice, destinationLevel: destinationLevel, destinationOrigin: destinationOrigin) }
  func copy(sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, destinationBuffer: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int, options: MTLBlitOption) { copying.copy(from: sourceTexture, sourceSlice: sourceSlice, sourceLevel: sourceLevel, sourceOrigin: sourceOrigin, sourceSize: sourceSize, to: destinationBuffer, destinationOffset: destinationOffset, destinationBytesPerRow: destinationBytesPerRow, destinationBytesPerImage: destinationBytesPerImage, options: options) }
  func copy(sourceBuffer: any MTLBuffer, sourceOffset: Int, destinationBuffer: any MTLBuffer, destinationOffset: Int, size: Int) { copying.copy(from: sourceBuffer, sourceOffset: sourceOffset, to: destinationBuffer, destinationOffset: destinationOffset, size: size) }
  func copy(sourceBuffer: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize: MTLSize, destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin, options: MTLBlitOption) { copying.copy(from: sourceBuffer, sourceOffset: sourceOffset, sourceBytesPerRow: sourceBytesPerRow, sourceBytesPerImage: sourceBytesPerImage, sourceSize: sourceSize, to: destinationTexture, destinationSlice: destinationSlice, destinationLevel: destinationLevel, destinationOrigin: destinationOrigin, options: options) }
  func generateMipmaps(texture: any MTLTexture) { copying.generateMipmaps(for: texture) }
  func fill(buffer: any MTLBuffer, range: Range<Int>, value: UInt8) { copying.fill(buffer: buffer, range: range, value: value) }
  func optimizeContents(forGPUAccess texture: any MTLTexture) {}
  func optimizeContents(forGPUAccess texture: any MTLTexture, slice: Int, level: Int) {}
  func optimizeContents(forCPUAccess texture: any MTLTexture) {}
  func optimizeContents(forCPUAccess texture: any MTLTexture, slice: Int, level: Int) {}
  func resetCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>) { copying.resetCommandsInBuffer(buffer, range: range) }
  func copyCommands(sourceBuffer: any MTLIndirectCommandBuffer, sourceRange: Range<Int>, destinationBuffer: any MTLIndirectCommandBuffer, destinationIndex: Int) { copying.copyIndirectCommandBuffer(sourceBuffer, sourceRange: sourceRange, destination: destinationBuffer, destinationIndex: destinationIndex) }
  func optimizeCommands(buffer: any MTLIndirectCommandBuffer, range: Range<Int>) {}
  func writeTimestamp(granularity: MTL4TimestampGranularity, counterHeap: any MTL4CounterHeap, index: Int) { let h = counterHeap as? Heap4; work.add { h?.write(index) } }
}
