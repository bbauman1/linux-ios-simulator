import Dispatch
import Foundation
@_exported import IOSurface
@_exported import simd  // as at Apple, through the ray tracing headers

// Metal's protocols. What only newer hardware has (ray tracing, mesh shaders) is left out, and supportsFamily(_:) says so. Tile shaders, rate maps and sparse textures can be asked for, and the device declines them.

public typealias MTLNewLibraryCompletionHandler = @Sendable ((any MTLLibrary)?, (any Error)?) -> Void
public typealias MTLNewRenderPipelineStateCompletionHandler = @Sendable ((any MTLRenderPipelineState)?, (any Error)?) -> Void
public typealias MTLNewRenderPipelineStateWithReflectionCompletionHandler = @Sendable ((any MTLRenderPipelineState)?, MTLRenderPipelineReflection?, (any Error)?) -> Void
public typealias MTLNewComputePipelineStateCompletionHandler = @Sendable ((any MTLComputePipelineState)?, (any Error)?) -> Void
public typealias MTLNewComputePipelineStateWithReflectionCompletionHandler = @Sendable ((any MTLComputePipelineState)?, MTLComputePipelineReflection?, (any Error)?) -> Void
public typealias MTLCommandBufferHandler = @Sendable (any MTLCommandBuffer) -> Void
public typealias MTLDrawablePresentedHandler = @Sendable (any MTLDrawable) -> Void
public typealias MTLSharedEventNotificationBlock = @Sendable (any MTLSharedEvent, UInt64) -> Void
public typealias MTLAutoreleasedRenderPipelineReflection = MTLRenderPipelineReflection
public typealias MTLAutoreleasedComputePipelineReflection = MTLComputePipelineReflection
public typealias MTLAutoreleasedArgument = MTLArgument
public typealias MTLMutableDescriptor = NSObject

public protocol MTLDevice: NSObjectProtocol, Sendable {
  var name: String { get }
  var registryID: UInt64 { get }
  var architecture: MTLArchitecture { get }
  var location: MTLDeviceLocation { get }
  var hasUnifiedMemory: Bool { get }
  var maxBufferLength: Int { get }
  var maxThreadsPerThreadgroup: MTLSize { get }
  var maxThreadgroupMemoryLength: Int { get }
  var currentAllocatedSize: Int { get }
  var recommendedMaxWorkingSetSize: UInt64 { get }
  var argumentBuffersSupport: MTLArgumentBuffersTier { get }
  var maxArgumentBufferSamplerCount: Int { get }
  var readWriteTextureSupport: MTLReadWriteTextureTier { get }
  func supportsFamily(_ family: MTLGPUFamily) -> Bool
  func supportsFeatureSet(_ set: MTLFeatureSet) -> Bool
  func supportsTextureSampleCount(_ count: Int) -> Bool
  func minimumLinearTextureAlignment(for format: MTLPixelFormat) -> Int
  func minimumTextureBufferAlignment(for format: MTLPixelFormat) -> Int
  func makeCommandQueue() -> (any MTLCommandQueue)?
  func makeCommandQueue(maxCommandBufferCount: Int) -> (any MTLCommandQueue)?
  func makeCommandQueue(descriptor: MTLCommandQueueDescriptor) -> (any MTLCommandQueue)?
  func makeHeap(descriptor: MTLHeapDescriptor) -> (any MTLHeap)?
  func heapBufferSizeAndAlign(length: Int, options: MTLResourceOptions) -> MTLSizeAndAlign
  func heapTextureSizeAndAlign(descriptor: MTLTextureDescriptor) -> MTLSizeAndAlign
  func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
  func makeBuffer(bytes pointer: UnsafeRawPointer, length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
  func makeBuffer(bytesNoCopy pointer: UnsafeMutableRawPointer, length: Int, options: MTLResourceOptions, deallocator: ((UnsafeMutableRawPointer, Int) -> Void)?) -> (any MTLBuffer)?
  func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)?
  func makeTexture(descriptor: MTLTextureDescriptor, iosurface: IOSurfaceRef, plane: Int) -> (any MTLTexture)?
  func makeSharedTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)?
  func makeSharedTexture(handle: MTLSharedTextureHandle) -> (any MTLTexture)?
  func makeSamplerState(descriptor: MTLSamplerDescriptor) -> (any MTLSamplerState)?
  func makeDepthStencilState(descriptor: MTLDepthStencilDescriptor) -> (any MTLDepthStencilState)?
  func makeDefaultLibrary() -> (any MTLLibrary)?
  func makeDefaultLibrary(bundle: Bundle) throws -> any MTLLibrary
  func makeLibrary(filepath: String) throws -> any MTLLibrary
  func makeLibrary(URL url: URL) throws -> any MTLLibrary
  func makeLibrary(data: DispatchData) throws -> any MTLLibrary
  func makeLibrary(source: String, options: MTLCompileOptions?) throws -> any MTLLibrary
  func makeLibrary(source: String, options: MTLCompileOptions?, completionHandler: @escaping MTLNewLibraryCompletionHandler)
  func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor) throws -> any MTLRenderPipelineState
  func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedRenderPipelineReflection?>?) throws -> any MTLRenderPipelineState
  func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor, completionHandler: @escaping MTLNewRenderPipelineStateCompletionHandler)
  func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewRenderPipelineStateWithReflectionCompletionHandler)
  func makeComputePipelineState(function: any MTLFunction) throws -> any MTLComputePipelineState
  func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState
  func makeComputePipelineState(descriptor: MTLComputePipelineDescriptor, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState
  func makeComputePipelineState(function: any MTLFunction, completionHandler: @escaping MTLNewComputePipelineStateCompletionHandler)
  func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption, completionHandler: @escaping MTLNewComputePipelineStateWithReflectionCompletionHandler)
  func makeComputePipelineState(descriptor: MTLComputePipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewComputePipelineStateWithReflectionCompletionHandler)
  func makeArgumentEncoder(arguments: [MTLArgumentDescriptor]) -> (any MTLArgumentEncoder)?
  func makeArgumentEncoder(bufferBinding: any MTLBufferBinding) -> any MTLArgumentEncoder
  func makeIndirectCommandBuffer(descriptor: MTLIndirectCommandBufferDescriptor, maxCommandCount: Int, options: MTLResourceOptions) -> (any MTLIndirectCommandBuffer)?
  func makeBinaryArchive(descriptor: MTLBinaryArchiveDescriptor) throws -> any MTLBinaryArchive
  func makeResidencySet(descriptor: MTLResidencySetDescriptor) throws -> any MTLResidencySet
  func makeFence() -> (any MTLFence)?
  func makeEvent() -> (any MTLEvent)?
  func makeSharedEvent() -> (any MTLSharedEvent)?
  func makeSharedEvent(handle: MTLSharedEventHandle) -> (any MTLSharedEvent)?
}
extension MTLDevice {
  public var isLowPower: Bool { false }
  public var isRemovable: Bool { false }
  public var isHeadless: Bool { false }
  public var peerGroupID: UInt64 { 0 }
  public var maxTransferRate: UInt64 { 0 }
  public var supportsRaytracing: Bool { false }
  public var supportsRaytracingFromRender: Bool { false }
  public var supportsPrimitiveMotionBlur: Bool { false }
  public var supportsFunctionPointers: Bool { false }
  public var supportsFunctionPointersFromRender: Bool { false }
  public var supportsDynamicLibraries: Bool { false }
  public var supportsRenderDynamicLibraries: Bool { false }
  public var supportsBCTextureCompression: Bool { true }
  public var supportsPullModelInterpolation: Bool { false }
  public var supportsShaderBarycentricCoordinates: Bool { true }
  public var areBarycentricCoordsSupported: Bool { true }
  public var areProgrammableSamplePositionsSupported: Bool { false }
  public var areRasterOrderGroupsSupported: Bool { true }
  public var supports32BitFloatFiltering: Bool { true }
  public var supports32BitMSAA: Bool { true }
  public var supportsQueryTextureLOD: Bool { true }
  public var supportsPlacementSparse: Bool { false }
  public var isDepth24Stencil8PixelFormatSupported: Bool { false }
  public var maximumConcurrentCompilationTaskCount: Int { ProcessInfo.processInfo.activeProcessorCount }
  public var counterSets: [any MTLCounterSet]? { nil }
  public func supportsCounterSampling(_ point: MTLCounterSamplingPoint) -> Bool { false }
  public func supportsVertexAmplificationCount(_ count: Int) -> Bool { count == 1 }
  public func supportsRasterizationRateMap(layerCount: Int) -> Bool { false }
  public func makeRasterizationRateMap(descriptor: MTLRasterizationRateMapDescriptor) -> (any MTLRasterizationRateMap)? { nil }
  public func makeCounterSampleBuffer(descriptor: MTLCounterSampleBufferDescriptor) throws -> any MTLCounterSampleBuffer { throw MTLLibraryError(.unsupported, "This device has no counters.") }
  public func sampleTimestamps() -> (cpu: MTLTimestamp, gpu: MTLTimestamp) { let t = DispatchTime.now().uptimeNanoseconds; return (t, t) }
  public func getDefaultSamplePositions(sampleCount: Int) -> [MTLSamplePosition] {
    let all: [Int: [(Float, Float)]] = [1: [(0.5, 0.5)], 2: [(0.75, 0.75), (0.25, 0.25)], 4: [(0.375, 0.125), (0.875, 0.375), (0.125, 0.625), (0.625, 0.875)]]
    return (all[sampleCount] ?? []).map { MTLSamplePosition(x: $0.0, y: $0.1) }
  }
  public func makeBuffer(length: Int) -> (any MTLBuffer)? { makeBuffer(length: length, options: []) }
  public func makeBuffer(bytes pointer: UnsafeRawPointer, length: Int) -> (any MTLBuffer)? { makeBuffer(bytes: pointer, length: length, options: []) }
  public func makeBuffer(bytesNoCopy pointer: UnsafeMutableRawPointer, length: Int, options: MTLResourceOptions = []) -> (any MTLBuffer)? { makeBuffer(bytesNoCopy: pointer, length: length, options: options, deallocator: nil) }
  public func makeBuffer(bytesNoCopy pointer: UnsafeMutableRawPointer, length: Int, deallocator: ((UnsafeMutableRawPointer, Int) -> Void)?) -> (any MTLBuffer)? { makeBuffer(bytesNoCopy: pointer, length: length, options: [], deallocator: deallocator) }
  public func makeIndirectCommandBuffer(descriptor: MTLIndirectCommandBufferDescriptor, maxCommandCount: Int) -> (any MTLIndirectCommandBuffer)? { makeIndirectCommandBuffer(descriptor: descriptor, maxCommandCount: maxCommandCount, options: []) }
  public func heapBufferSizeAndAlign(length: Int) -> MTLSizeAndAlign { heapBufferSizeAndAlign(length: length, options: []) }
  public func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor, options: MTLPipelineOption) throws -> (any MTLRenderPipelineState, MTLRenderPipelineReflection?) {
    var reflection: MTLRenderPipelineReflection?
    let state = try makeRenderPipelineState(descriptor: descriptor, options: options, reflection: &reflection)
    return (state, reflection)
  }
  public func makeComputePipelineState(descriptor: MTLComputePipelineDescriptor, options: MTLPipelineOption) throws -> (any MTLComputePipelineState, MTLComputePipelineReflection?) {
    var reflection: MTLComputePipelineReflection?
    let state = try makeComputePipelineState(descriptor: descriptor, options: options, reflection: &reflection)
    return (state, reflection)
  }
  public func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption) throws -> (any MTLComputePipelineState, MTLComputePipelineReflection?) {
    var reflection: MTLComputePipelineReflection?
    let state = try makeComputePipelineState(function: function, options: options, reflection: &reflection)
    return (state, reflection)
  }
}

public protocol MTLAllocation: NSObjectProtocol, Sendable { var allocatedSize: Int { get } }
public protocol MTLResource: MTLAllocation {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var cpuCacheMode: MTLCPUCacheMode { get }
  var storageMode: MTLStorageMode { get }
  var hazardTrackingMode: MTLHazardTrackingMode { get }
  var resourceOptions: MTLResourceOptions { get }
  var heap: (any MTLHeap)? { get }
  var heapOffset: Int { get }
  @discardableResult func setPurgeableState(_ state: MTLPurgeableState) -> MTLPurgeableState
  func makeAliasable()
  func isAliasable() -> Bool
}
public protocol MTLBuffer: MTLResource {
  var length: Int { get }
  var gpuAddress: UInt64 { get }
  func contents() -> UnsafeMutableRawPointer
  func didModifyRange(_ range: Range<Int>)
  func makeTexture(descriptor: MTLTextureDescriptor, offset: Int, bytesPerRow: Int) -> (any MTLTexture)?
  func addDebugMarker(_ marker: String, range: Range<Int>)
  func removeAllDebugMarkers()
}
public protocol MTLTexture: MTLResource {
  var textureType: MTLTextureType { get }
  var pixelFormat: MTLPixelFormat { get }
  var width: Int { get }
  var height: Int { get }
  var depth: Int { get }
  var mipmapLevelCount: Int { get }
  var arrayLength: Int { get }
  var sampleCount: Int { get }
  var usage: MTLTextureUsage { get }
  var isFramebufferOnly: Bool { get }
  var isShareable: Bool { get }
  var allowGPUOptimizedContents: Bool { get }
  var compressionType: MTLTextureCompressionType { get }
  var swizzle: MTLTextureSwizzleChannels { get }
  var parent: (any MTLTexture)? { get }
  var parentRelativeLevel: Int { get }
  var parentRelativeSlice: Int { get }
  var buffer: (any MTLBuffer)? { get }
  var bufferOffset: Int { get }
  var bufferBytesPerRow: Int { get }
  var iosurface: IOSurfaceRef? { get }
  var iosurfacePlane: Int { get }
  var gpuResourceID: MTLResourceID { get }
  func getBytes(_ pixelBytes: UnsafeMutableRawPointer, bytesPerRow: Int, bytesPerImage: Int, from region: MTLRegion, mipmapLevel level: Int, slice: Int)
  func getBytes(_ pixelBytes: UnsafeMutableRawPointer, bytesPerRow: Int, from region: MTLRegion, mipmapLevel level: Int)
  func replace(region: MTLRegion, mipmapLevel level: Int, slice: Int, withBytes pixelBytes: UnsafeRawPointer, bytesPerRow: Int, bytesPerImage: Int)
  func replace(region: MTLRegion, mipmapLevel level: Int, withBytes pixelBytes: UnsafeRawPointer, bytesPerRow: Int)
  func makeTextureView(pixelFormat: MTLPixelFormat) -> (any MTLTexture)?
  func makeTextureView(pixelFormat: MTLPixelFormat, textureType: MTLTextureType, levels levelRange: Range<Int>, slices sliceRange: Range<Int>) -> (any MTLTexture)?
  func makeTextureView(pixelFormat: MTLPixelFormat, textureType: MTLTextureType, levels levelRange: Range<Int>, slices sliceRange: Range<Int>, swizzle: MTLTextureSwizzleChannels) -> (any MTLTexture)?
  func newTextureView(with descriptor: MTLTextureViewDescriptor) -> (any MTLTexture)?
  func makeSharedTextureHandle() -> MTLSharedTextureHandle?
}
extension MTLTexture {
  public var isSparse: Bool { false }
  public var firstMipmapInTail: Int { 0 }
  public var tailSizeInBytes: Int { 0 }
  public var rootResource: (any MTLResource)? { buffer ?? parent }
}
public protocol MTLHeap: MTLAllocation {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var type: MTLHeapType { get }
  var storageMode: MTLStorageMode { get }
  var cpuCacheMode: MTLCPUCacheMode { get }
  var hazardTrackingMode: MTLHazardTrackingMode { get }
  var resourceOptions: MTLResourceOptions { get }
  var size: Int { get }
  var usedSize: Int { get }
  var currentAllocatedSize: Int { get }
  func maxAvailableSize(alignment: Int) -> Int
  func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
  func makeBuffer(length: Int, options: MTLResourceOptions, offset: Int) -> (any MTLBuffer)?
  func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)?
  func makeTexture(descriptor: MTLTextureDescriptor, offset: Int) -> (any MTLTexture)?
  @discardableResult func setPurgeableState(_ state: MTLPurgeableState) -> MTLPurgeableState
}
extension MTLHeap { public func makeBuffer(length: Int) -> (any MTLBuffer)? { makeBuffer(length: length, options: []) } }
public protocol MTLResidencySet: NSObjectProtocol, Sendable {
  var label: String? { get }
  var device: any MTLDevice { get }
  var allocatedSize: UInt64 { get }
  var allAllocations: [any MTLAllocation] { get }
  var allocationCount: Int { get }
  func addAllocation(_ allocation: any MTLAllocation)
  func addAllocations(_ allocations: [any MTLAllocation])
  func removeAllocation(_ allocation: any MTLAllocation)
  func removeAllocations(_ allocations: [any MTLAllocation])
  func removeAllAllocations()
  func containsAllocation(_ allocation: any MTLAllocation) -> Bool
  func commit()
  func requestResidency()
  func endResidency()
}

public protocol MTLFence: NSObjectProtocol, Sendable { var device: any MTLDevice { get }; var label: String? { get set } }
public protocol MTLEvent: NSObjectProtocol, Sendable { var device: (any MTLDevice)? { get }; var label: String? { get set } }
public protocol MTLSharedEvent: MTLEvent {
  var signaledValue: UInt64 { get set }
  func notify(_ listener: MTLSharedEventListener, atValue value: UInt64, block: @escaping MTLSharedEventNotificationBlock)
  func makeSharedEventHandle() -> MTLSharedEventHandle
  func wait(untilSignaledValue value: UInt64, timeoutMS milliseconds: UInt64) -> Bool
}
extension MTLSharedEvent {
  public func valueSignaled(_ value: UInt64) async { await withCheckedContinuation { c in notify(MTLSharedEventListener.shared(), atValue: value) { _, _ in c.resume() } } }
}

public protocol MTLFunction: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get set }
  var name: String { get }
  var functionType: MTLFunctionType { get }
  var options: MTLFunctionOptions { get }
  var patchType: MTLPatchType { get }
  var patchControlPointCount: Int { get }
  var vertexAttributes: [MTLVertexAttribute]? { get }
  var stageInputAttributes: [MTLAttribute]? { get }
  var functionConstantsDictionary: [String: MTLFunctionConstant] { get }
  func makeArgumentEncoder(bufferIndex: Int) -> any MTLArgumentEncoder
  func makeArgumentEncoder(bufferIndex: Int, reflection: UnsafeMutablePointer<MTLAutoreleasedArgument?>?) -> any MTLArgumentEncoder
}
public protocol MTLLibrary: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get set }
  var functionNames: [String] { get }
  var type: MTLLibraryType { get }
  var installName: String? { get }
  func makeFunction(name functionName: String) -> (any MTLFunction)?
  func makeFunction(name: String, constantValues: MTLFunctionConstantValues) throws -> any MTLFunction
  func makeFunction(name: String, constantValues: MTLFunctionConstantValues, completionHandler: @escaping @Sendable ((any MTLFunction)?, (any Error)?) -> Void)
  func makeFunction(descriptor: MTLFunctionDescriptor) throws -> any MTLFunction
  func makeFunction(descriptor: MTLFunctionDescriptor, completionHandler: @escaping @Sendable ((any MTLFunction)?, (any Error)?) -> Void)
}
public protocol MTLDynamicLibrary: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get set }
  var installName: String { get }
  func serialize(to url: URL) throws
}
public protocol MTLBinaryArchive: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get set }
  func addComputePipelineFunctions(descriptor: MTLComputePipelineDescriptor) throws
  func addRenderPipelineFunctions(descriptor: MTLRenderPipelineDescriptor) throws
  func addFunction(descriptor: MTLFunctionDescriptor, library: any MTLLibrary) throws
  func serialize(to url: URL) throws
}
public protocol MTLSamplerState: NSObjectProtocol, Sendable { var device: any MTLDevice { get }; var label: String? { get }; var gpuResourceID: MTLResourceID { get } }
public protocol MTLDepthStencilState: NSObjectProtocol, Sendable { var device: any MTLDevice { get }; var label: String? { get }; var gpuResourceID: MTLResourceID { get } }
public protocol MTLRenderPipelineState: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get }
  var gpuResourceID: MTLResourceID { get }
  var maxTotalThreadsPerThreadgroup: Int { get }
  var threadgroupSizeMatchesTileSize: Bool { get }
  var imageblockSampleLength: Int { get }
  var supportIndirectCommandBuffers: Bool { get }
  var shaderValidation: MTLShaderValidation { get }
  var reflection: MTLRenderPipelineReflection? { get }
}
public protocol MTLComputePipelineState: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get }
  var gpuResourceID: MTLResourceID { get }
  var maxTotalThreadsPerThreadgroup: Int { get }
  var threadExecutionWidth: Int { get }
  var staticThreadgroupMemoryLength: Int { get }
  var supportIndirectCommandBuffers: Bool { get }
  var shaderValidation: MTLShaderValidation { get }
  var reflection: MTLComputePipelineReflection? { get }
}

public protocol MTLCommandQueue: NSObjectProtocol, Sendable {
  var label: String? { get set }
  var device: any MTLDevice { get }
  func makeCommandBuffer() -> (any MTLCommandBuffer)?
  func makeCommandBuffer(descriptor: MTLCommandBufferDescriptor) -> (any MTLCommandBuffer)?
  func makeCommandBufferWithUnretainedReferences() -> (any MTLCommandBuffer)?
  func insertDebugCaptureBoundary()
  func addResidencySet(_ set: any MTLResidencySet)
  func addResidencySets(_ sets: [any MTLResidencySet])
  func removeResidencySet(_ set: any MTLResidencySet)
  func removeResidencySets(_ sets: [any MTLResidencySet])
}
public protocol MTLLogState: NSObjectProtocol, Sendable {}
public protocol MTLFunctionLog: NSObjectProtocol { var type: MTLFunctionLogType { get }; var encoderLabel: String? { get }; var function: (any MTLFunction)? { get }; var debugLocation: (any MTLFunctionLogDebugLocation)? { get } }
public protocol MTLLogContainer: Sequence where Element == any MTLFunctionLog {}
public protocol MTLDrawable: NSObjectProtocol, Sendable {
  var drawableID: Int { get }
  var presentedTime: Double { get }
  func present()
  func present(at presentationTime: Double)
  func present(afterMinimumDuration duration: Double)
  func addPresentedHandler(_ block: @escaping MTLDrawablePresentedHandler)
}
// Apple's isn't Sendable, but the compiler is lenient with types of Objective-C: apps hand these to tasks in Swift 6.
public protocol MTLCommandBuffer: NSObjectProtocol, Sendable {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var commandQueue: any MTLCommandQueue { get }
  var status: MTLCommandBufferStatus { get }
  var error: (any Error)? { get }
  var errorOptions: MTLCommandBufferErrorOption { get }
  var retainedReferences: Bool { get }
  var kernelStartTime: Double { get }
  var kernelEndTime: Double { get }
  var gpuStartTime: Double { get }
  var gpuEndTime: Double { get }
  func enqueue()
  func commit()
  func waitUntilScheduled()
  func waitUntilCompleted()
  func addScheduledHandler(_ block: @escaping MTLCommandBufferHandler)
  func addCompletedHandler(_ block: @escaping MTLCommandBufferHandler)
  func present(_ drawable: any MTLDrawable)
  func present(_ drawable: any MTLDrawable, atTime presentationTime: Double)
  func present(_ drawable: any MTLDrawable, afterMinimumDuration duration: Double)
  func makeRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLRenderCommandEncoder)?
  func makeParallelRenderCommandEncoder(descriptor: MTLRenderPassDescriptor) -> (any MTLParallelRenderCommandEncoder)?
  func makeComputeCommandEncoder() -> (any MTLComputeCommandEncoder)?
  func makeComputeCommandEncoder(dispatchType: MTLDispatchType) -> (any MTLComputeCommandEncoder)?
  func makeComputeCommandEncoder(descriptor: MTLComputePassDescriptor) -> (any MTLComputeCommandEncoder)?
  func makeBlitCommandEncoder() -> (any MTLBlitCommandEncoder)?
  func makeBlitCommandEncoder(descriptor: MTLBlitPassDescriptor) -> (any MTLBlitCommandEncoder)?
  func encodeWaitForEvent(_ event: any MTLEvent, value: UInt64)
  func encodeSignalEvent(_ event: any MTLEvent, value: UInt64)
  func useResidencySet(_ set: any MTLResidencySet)
  func useResidencySets(_ sets: [any MTLResidencySet])
  func pushDebugGroup(_ string: String)
  func popDebugGroup()
}
extension MTLCommandBuffer {
  public func completed() async { let me = Unchecked(self); await withCheckedContinuation { c in me.value.addCompletedHandler { _ in c.resume() } } }
  public func scheduled() async { let me = Unchecked(self); await withCheckedContinuation { c in me.value.addScheduledHandler { _ in c.resume() } } }
}
struct Unchecked<T>: @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

public protocol MTLCommandEncoder: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get set }
  func endEncoding()
  func insertDebugSignpost(_ string: String)
  func pushDebugGroup(_ string: String)
  func popDebugGroup()
}
public protocol MTLRenderCommandEncoder: MTLCommandEncoder {
  func setRenderPipelineState(_ pipelineState: any MTLRenderPipelineState)
  func setDepthStencilState(_ depthStencilState: (any MTLDepthStencilState)?)
  func setStencilReferenceValue(_ referenceValue: UInt32)
  func setStencilReferenceValues(front frontReferenceValue: UInt32, back backReferenceValue: UInt32)
  func setViewport(_ viewport: MTLViewport)
  func setViewports(_ viewports: [MTLViewport])
  func setScissorRect(_ rect: MTLScissorRect)
  func setScissorRects(_ scissorRects: [MTLScissorRect])
  func setCullMode(_ cullMode: MTLCullMode)
  func setFrontFacing(_ frontFacingWinding: MTLWinding)
  func setTriangleFillMode(_ fillMode: MTLTriangleFillMode)
  func setDepthClipMode(_ depthClipMode: MTLDepthClipMode)
  func setDepthBias(_ depthBias: Float, slopeScale: Float, clamp: Float)
  func setBlendColor(red: Float, green: Float, blue: Float, alpha: Float)
  func setVisibilityResultMode(_ mode: MTLVisibilityResultMode, offset: Int)
  func setColorStoreAction(_ storeAction: MTLStoreAction, index colorAttachmentIndex: Int)
  func setDepthStoreAction(_ storeAction: MTLStoreAction)
  func setStencilStoreAction(_ storeAction: MTLStoreAction)
  func setVertexBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int)
  func setVertexBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>)
  func setVertexBufferOffset(_ offset: Int, index: Int)
  func setVertexBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
  func setVertexTexture(_ texture: (any MTLTexture)?, index: Int)
  func setVertexTextures(_ textures: [(any MTLTexture)?], range: Range<Int>)
  func setVertexSamplerState(_ sampler: (any MTLSamplerState)?, index: Int)
  func setVertexSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int)
  func setVertexSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>)
  func setVertexSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>)
  func setVertexBuffer(_ buffer: (any MTLBuffer)?, offset: Int, attributeStride: Int, index: Int)
  func setVertexBufferOffset(offset: Int, attributeStride: Int, index: Int)
  func setVertexBytes(_ bytes: UnsafeRawPointer, length: Int, attributeStride: Int, index: Int)
  func setFragmentBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int)
  func setFragmentBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>)
  func setFragmentBufferOffset(_ offset: Int, index: Int)
  func setFragmentBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
  func setFragmentTexture(_ texture: (any MTLTexture)?, index: Int)
  func setFragmentTextures(_ textures: [(any MTLTexture)?], range: Range<Int>)
  func setFragmentSamplerState(_ sampler: (any MTLSamplerState)?, index: Int)
  func setFragmentSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int)
  func setFragmentSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>)
  func setFragmentSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>)
  func drawPrimitives(type primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int)
  func drawPrimitives(type primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int)
  func drawPrimitives(type primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int)
  func drawPrimitives(type primitiveType: MTLPrimitiveType, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int)
  func drawIndexedPrimitives(type primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int)
  func drawIndexedPrimitives(type primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, instanceCount: Int)
  func drawIndexedPrimitives(type primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int)
  func drawIndexedPrimitives(type primitiveType: MTLPrimitiveType, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, indirectBuffer: any MTLBuffer, indirectBufferOffset: Int)
  func useResource(_ resource: any MTLResource, usage: MTLResourceUsage, stages: MTLRenderStages)
  func useResources(_ resources: [any MTLResource], usage: MTLResourceUsage, stages: MTLRenderStages)
  func useHeap(_ heap: any MTLHeap, stages: MTLRenderStages)
  func useHeaps(_ heaps: [any MTLHeap], stages: MTLRenderStages)
  func updateFence(_ fence: any MTLFence, after stages: MTLRenderStages)
  func waitForFence(_ fence: any MTLFence, before stages: MTLRenderStages)
  func memoryBarrier(scope: MTLBarrierScope, after: MTLRenderStages, before: MTLRenderStages)
  func memoryBarrier(resources: [any MTLResource], after: MTLRenderStages, before: MTLRenderStages)
  func executeCommandsInBuffer(_ buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func executeCommandsInBuffer(_ buffer: any MTLIndirectCommandBuffer, indirectBuffer: any MTLBuffer, offset: Int)
}
extension MTLRenderCommandEncoder {
  public var tileWidth: Int { 32 }
  public var tileHeight: Int { 32 }
  public func setColorStoreActionOptions(_ options: MTLStoreActionOptions, index: Int) {}
  public func setDepthStoreActionOptions(_ options: MTLStoreActionOptions) {}
  public func setStencilStoreActionOptions(_ options: MTLStoreActionOptions) {}
  public func useResource(_ resource: any MTLResource, usage: MTLResourceUsage) { useResource(resource, usage: usage, stages: [.vertex, .fragment]) }
  public func useResources(_ resources: [any MTLResource], usage: MTLResourceUsage) { useResources(resources, usage: usage, stages: [.vertex, .fragment]) }
  public func use(_ resource: any MTLResource, usage: MTLResourceUsage, stages: MTLRenderStages) { useResource(resource, usage: usage, stages: stages) }
  public func useHeap(_ heap: any MTLHeap) { useHeap(heap, stages: [.vertex, .fragment]) }
  public func useHeaps(_ heaps: [any MTLHeap]) { useHeaps(heaps, stages: [.vertex, .fragment]) }
  public func textureBarrier() {}
  public func setVertexAmplificationCount(_ count: Int, viewMappings: UnsafePointer<MTLVertexAmplificationViewMapping>?) {}
}
public protocol MTLParallelRenderCommandEncoder: MTLCommandEncoder {
  func makeRenderCommandEncoder() -> (any MTLRenderCommandEncoder)?
  func setColorStoreAction(_ storeAction: MTLStoreAction, index colorAttachmentIndex: Int)
  func setDepthStoreAction(_ storeAction: MTLStoreAction)
  func setStencilStoreAction(_ storeAction: MTLStoreAction)
}
public protocol MTLComputeCommandEncoder: MTLCommandEncoder {
  var dispatchType: MTLDispatchType { get }
  func setComputePipelineState(_ state: any MTLComputePipelineState)
  func setBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int)
  func setBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>)
  func setBufferOffset(_ offset: Int, index: Int)
  func setBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int)
  func setTexture(_ texture: (any MTLTexture)?, index: Int)
  func setTextures(_ textures: [(any MTLTexture)?], range: Range<Int>)
  func setSamplerState(_ sampler: (any MTLSamplerState)?, index: Int)
  func setSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int)
  func setSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>)
  func setSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>)
  func setThreadgroupMemoryLength(_ length: Int, index: Int)
  func setStageInRegion(_ region: MTLRegion)
  func dispatchThreadgroups(_ threadgroupsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func dispatchThreadgroups(indirectBuffer: any MTLBuffer, indirectBufferOffset: Int, threadsPerThreadgroup: MTLSize)
  func dispatchThreads(_ threadsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func updateFence(_ fence: any MTLFence)
  func waitForFence(_ fence: any MTLFence)
  func useResource(_ resource: any MTLResource, usage: MTLResourceUsage)
  func useResources(_ resources: [any MTLResource], usage: MTLResourceUsage)
  func useHeap(_ heap: any MTLHeap)
  func useHeaps(_ heaps: [any MTLHeap])
  func memoryBarrier(scope: MTLBarrierScope)
  func memoryBarrier(resources: [any MTLResource])
  func executeCommandsInBuffer(_ buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func executeCommandsInBuffer(_ buffer: any MTLIndirectCommandBuffer, indirectBuffer: any MTLBuffer, offset: Int)
}
extension MTLComputeCommandEncoder { public func setImageblockWidth(_ width: Int, height: Int) {} }
public protocol MTLBlitCommandEncoder: MTLCommandEncoder {
  func fill(buffer: any MTLBuffer, range: Range<Int>, value: UInt8)
  func generateMipmaps(for texture: any MTLTexture)
  func copy(from sourceBuffer: any MTLBuffer, sourceOffset: Int, to destinationBuffer: any MTLBuffer, destinationOffset: Int, size: Int)
  func copy(from sourceTexture: any MTLTexture, to destinationTexture: any MTLTexture)
  func copy(from sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, to destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, sliceCount: Int, levelCount: Int)
  func copy(from sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, to destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin)
  func copy(from sourceBuffer: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize: MTLSize, to destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin, options: MTLBlitOption)
  func copy(from sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, to destinationBuffer: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int, options: MTLBlitOption)
  func synchronize(resource: any MTLResource)
  func synchronize(texture: any MTLTexture, slice: Int, level: Int)
  func optimizeContentsForGPUAccess(texture: any MTLTexture)
  func optimizeContentsForGPUAccess(texture: any MTLTexture, slice: Int, level: Int)
  func optimizeContentsForCPUAccess(texture: any MTLTexture)
  func optimizeContentsForCPUAccess(texture: any MTLTexture, slice: Int, level: Int)
  func updateFence(_ fence: any MTLFence)
  func waitForFence(_ fence: any MTLFence)
  func resetCommandsInBuffer(_ buffer: any MTLIndirectCommandBuffer, range: Range<Int>)
  func copyIndirectCommandBuffer(_ source: any MTLIndirectCommandBuffer, sourceRange: Range<Int>, destination: any MTLIndirectCommandBuffer, destinationIndex: Int)
  func optimizeIndirectCommandBuffer(_ indirectCommandBuffer: any MTLIndirectCommandBuffer, range: Range<Int>)
}
extension MTLBlitCommandEncoder {
  public func copy(from sourceBuffer: any MTLBuffer, sourceOffset: Int, sourceBytesPerRow: Int, sourceBytesPerImage: Int, sourceSize: MTLSize, to destinationTexture: any MTLTexture, destinationSlice: Int, destinationLevel: Int, destinationOrigin: MTLOrigin) {
    copy(from: sourceBuffer, sourceOffset: sourceOffset, sourceBytesPerRow: sourceBytesPerRow, sourceBytesPerImage: sourceBytesPerImage, sourceSize: sourceSize, to: destinationTexture, destinationSlice: destinationSlice, destinationLevel: destinationLevel, destinationOrigin: destinationOrigin, options: [])
  }
  public func copy(from sourceTexture: any MTLTexture, sourceSlice: Int, sourceLevel: Int, sourceOrigin: MTLOrigin, sourceSize: MTLSize, to destinationBuffer: any MTLBuffer, destinationOffset: Int, destinationBytesPerRow: Int, destinationBytesPerImage: Int) {
    copy(from: sourceTexture, sourceSlice: sourceSlice, sourceLevel: sourceLevel, sourceOrigin: sourceOrigin, sourceSize: sourceSize, to: destinationBuffer, destinationOffset: destinationOffset, destinationBytesPerRow: destinationBytesPerRow, destinationBytesPerImage: destinationBytesPerImage, options: [])
  }
}

public protocol MTLArgumentEncoder: NSObjectProtocol {
  var device: any MTLDevice { get }
  var label: String? { get set }
  var encodedLength: Int { get }
  var alignment: Int { get }
  func setArgumentBuffer(_ argumentBuffer: (any MTLBuffer)?, offset: Int)
  func setArgumentBuffer(_ argumentBuffer: (any MTLBuffer)?, startOffset: Int, arrayElement: Int)
  func setBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int)
  func setBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>)
  func setTexture(_ texture: (any MTLTexture)?, index: Int)
  func setTextures(_ textures: [(any MTLTexture)?], range: Range<Int>)
  func setSamplerState(_ sampler: (any MTLSamplerState)?, index: Int)
  func setSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>)
  func constantData(at index: Int) -> UnsafeMutableRawPointer
  func makeArgumentEncoderForBuffer(atIndex index: Int) -> (any MTLArgumentEncoder)?
}
public protocol MTLIndirectCommandBuffer: MTLResource {
  var size: Int { get }
  func reset(_ range: Range<Int>)
  func indirectRenderCommandAt(_ commandIndex: Int) -> any MTLIndirectRenderCommand
  func indirectComputeCommandAt(_ commandIndex: Int) -> any MTLIndirectComputeCommand
}
extension MTLIndirectCommandBuffer { public func indirectComputeCommand(at commandIndex: Int) -> any MTLIndirectComputeCommand { indirectComputeCommandAt(commandIndex) } }
public protocol MTLIndirectRenderCommand: NSObjectProtocol {
  func setRenderPipelineState(_ pipelineState: any MTLRenderPipelineState)
  func setVertexBuffer(_ buffer: any MTLBuffer, offset: Int, at index: Int)
  func setFragmentBuffer(_ buffer: any MTLBuffer, offset: Int, at index: Int)
  func setDepthStencilState(_ depthStencilState: (any MTLDepthStencilState)?)
  func setDepthBias(_ depthBias: Float, slopeScale: Float, clamp: Float)
  func setDepthClipMode(_ depthClipMode: MTLDepthClipMode)
  func setCullMode(_ cullMode: MTLCullMode)
  func setFrontFacing(_ frontFacingWinding: MTLWinding)
  func setTriangleFillMode(_ fillMode: MTLTriangleFillMode)
  func drawPrimitives(_ primitiveType: MTLPrimitiveType, vertexStart: Int, vertexCount: Int, instanceCount: Int, baseInstance: Int)
  func drawIndexedPrimitives(_ primitiveType: MTLPrimitiveType, indexCount: Int, indexType: MTLIndexType, indexBuffer: any MTLBuffer, indexBufferOffset: Int, instanceCount: Int, baseVertex: Int, baseInstance: Int)
  func setBarrier()
  func clearBarrier()
  func reset()
}
public protocol MTLIndirectComputeCommand: NSObjectProtocol {
  func setComputePipelineState(_ pipelineState: any MTLComputePipelineState)
  func setKernelBuffer(_ buffer: any MTLBuffer, offset: Int, at index: Int)
  func setThreadgroupMemoryLength(_ length: Int, index: Int)
  func concurrentDispatchThreadgroups(_ threadgroupsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func concurrentDispatchThreads(_ threadsPerGrid: MTLSize, threadsPerThreadgroup: MTLSize)
  func setBarrier()
  func clearBarrier()
  func reset()
}

public protocol MTLBinding: NSObjectProtocol, Sendable {
  var name: String { get }
  var type: MTLBindingType { get }
  var access: MTLBindingAccess { get }
  var index: Int { get }
  var isUsed: Bool { get }
  var isArgument: Bool { get }
}
public protocol MTLBufferBinding: MTLBinding {
  var bufferAlignment: Int { get }
  var bufferDataSize: Int { get }
  var bufferDataType: MTLDataType { get }
  var bufferStructType: MTLStructType? { get }
  var bufferPointerType: MTLPointerType? { get }
}
public protocol MTLTextureBinding: MTLBinding {
  var textureType: MTLTextureType { get }
  var textureDataType: MTLDataType { get }
  var isDepthTexture: Bool { get }
  var arrayLength: Int { get }
}
public protocol MTLThreadgroupBinding: MTLBinding {
  var threadgroupMemoryAlignment: Int { get }
  var threadgroupMemoryDataSize: Int { get }
}

public protocol MTLCounter: NSObjectProtocol, Sendable { var name: String { get } }
public protocol MTLCounterSet: NSObjectProtocol, Sendable { var name: String { get }; var counters: [any MTLCounter] { get } }
public protocol MTLCounterSampleBuffer: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String { get }
  var sampleCount: Int { get }
  func resolveCounterRange(_ range: Range<Int>) throws -> Data?
}
public protocol MTLCaptureScope: NSObjectProtocol {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var commandQueue: (any MTLCommandQueue)? { get }
  func begin()
  func end()
}
