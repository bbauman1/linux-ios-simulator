import Dispatch
import Foundation
@_implementationOnly import CMetal

// Metal on the processor. objc-frameworks/src/MetalDraw.cpp draws, with shaders that metalc made. Work runs when it is committed, in order.

public func MTLCreateSystemDefaultDevice() -> (any MTLDevice)? { Device.shared }
public func MTLCopyAllDevices() -> [any MTLDevice] { [Device.shared] }

public final class MTLArchitecture: NSObject, @unchecked Sendable { public let name = "tapsim" }

final class Device: NSObject, MTLDevice, @unchecked Sendable {
  static let shared = Device()
  private let lock = NSLock()
  private var allocated = 0
  func count(_ n: Int) { lock.withLock { allocated += n } }

  let name = "tapsim GPU", registryID: UInt64 = 1, architecture = MTLArchitecture(), location = MTLDeviceLocation.builtIn
  let hasUnifiedMemory = true, maxBufferLength = 1 << 30, maxThreadgroupMemoryLength = 32768, recommendedMaxWorkingSetSize: UInt64 = 1 << 31
  let maxThreadsPerThreadgroup = MTLSize(width: 1024, height: 1024, depth: 1024)
  let argumentBuffersSupport = MTLArgumentBuffersTier.tier2, maxArgumentBufferSamplerCount = 1024, readWriteTextureSupport = MTLReadWriteTextureTier.tier2
  var currentAllocatedSize: Int { lock.withLock { allocated } }
  func supportsFamily(_ f: MTLGPUFamily) -> Bool { (1001...1005).contains(f.rawValue) || (3001...3003).contains(f.rawValue) || f == .metal4 && Device.hasMetal4 }
  /// Metal 4 works on every version, but only iOS 26 and later say so.
  static let hasMetal4 = getenv("SIM_IOS").map { (Int(String(cString: $0).prefix { $0 != "." }) ?? 27) >= 26 } ?? true
  func supportsFeatureSet(_ set: MTLFeatureSet) -> Bool { true }
  func supportsTextureSampleCount(_ n: Int) -> Bool { [1, 2, 4].contains(n) }
  func minimumLinearTextureAlignment(for format: MTLPixelFormat) -> Int { 16 }
  func minimumTextureBufferAlignment(for format: MTLPixelFormat) -> Int { 16 }

  func makeCommandQueue() -> (any MTLCommandQueue)? { Queue() }
  func makeCommandQueue(maxCommandBufferCount: Int) -> (any MTLCommandQueue)? { Queue() }
  func makeCommandQueue(descriptor: MTLCommandQueueDescriptor) -> (any MTLCommandQueue)? { Queue() }
  func makeHeap(descriptor: MTLHeapDescriptor) -> (any MTLHeap)? { Heap(descriptor) }
  func heapBufferSizeAndAlign(length: Int, options: MTLResourceOptions) -> MTLSizeAndAlign { MTLSizeAndAlign(size: length, align: 256) }
  func heapTextureSizeAndAlign(descriptor d: MTLTextureDescriptor) -> MTLSizeAndAlign {
    var n = 0
    for l in 0..<max(1, d.mipmapLevelCount) { n += ((max(1, d.width >> l) * max(1, d.pixelFormat.stored.bytes) + 15) & ~15) * max(1, d.height >> l) * max(1, d.depth >> l) }
    return MTLSizeAndAlign(size: (n * max(1, d.arrayLength) * max(1, d.sampleCount) * (d.textureType == .typeCube || d.textureType == .typeCubeArray ? 6 : 1) + 255) & ~255, align: 256)
  }
  func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)? { Buffer.make(length, options) }
  func makeBuffer(bytes: UnsafeRawPointer, length: Int, options: MTLResourceOptions) -> (any MTLBuffer)? {
    let b = Buffer.make(length, options)
    b?.bytes.copyMemory(from: bytes, byteCount: length)
    return b
  }
  func makeBuffer(bytesNoCopy p: UnsafeMutableRawPointer, length: Int, options: MTLResourceOptions, deallocator: ((UnsafeMutableRawPointer, Int) -> Void)?) -> (any MTLBuffer)? { length > 0 ? Buffer(p, length, options, free: deallocator) : nil }
  func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)? { Texture(descriptor) }
  func makeTexture(descriptor d: MTLTextureDescriptor, iosurface s: IOSurfaceRef, plane: Int) -> (any MTLTexture)? {
    let bytes = d.pixelFormat.stored.bytes
    guard d.textureType == .type2D, d.mipmapLevelCount == 1, Blocks(d.pixelFormat) == nil, plane >= 0, plane < max(1, s.planeCount), d.width <= s.widthOfPlane(at: plane), d.height <= s.heightOfPlane(at: plane), d.width * bytes <= s.bytesPerRowOfPlane(at: plane) else { return nil }
    return Texture(d, memory: s.baseAddressOfPlane(at: plane), stride: s.bytesPerRowOfPlane(at: plane), owner: s)
  }
  func makeSharedTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)? { Texture(descriptor) }
  func makeSharedTexture(handle: MTLSharedTextureHandle) -> (any MTLTexture)? { nil }
  func makeSamplerState(descriptor: MTLSamplerDescriptor) -> (any MTLSamplerState)? { Sampler(descriptor) }
  func makeDepthStencilState(descriptor: MTLDepthStencilDescriptor) -> (any MTLDepthStencilState)? { DepthState(descriptor) }

  private let libraries = NSLock()
  private var known: [String: Library] = [:]
  private func library(_ path: String) throws -> Library { try libraries.withLock { if let l = known[path] { return l }; let l = try Library(path: path); known[path] = l; return l } }
  func makeDefaultLibrary() -> (any MTLLibrary)? { try? makeDefaultLibrary(bundle: .main) }
  func makeDefaultLibrary(bundle: Bundle) throws -> any MTLLibrary {
    guard let path = bundle.path(forResource: "default", ofType: "metallib") else { throw MTLLibraryError(.fileNotFound, "no default library was found") }
    return try library(path)
  }
  func makeLibrary(filepath: String) throws -> any MTLLibrary { try library(filepath) }
  func makeLibrary(URL url: URL) throws -> any MTLLibrary { try library(url.path) }
  func makeLibrary(data: DispatchData) throws -> any MTLLibrary {
    let file = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + ".metallib")
    try Data(data).write(to: file); defer { try? FileManager.default.removeItem(at: file) }
    return try Library(path: file.path)
  }
  func makeLibrary(source: String, options: MTLCompileOptions?) throws -> any MTLLibrary { try Library.compile(source, options) }
  func makeLibrary(source: String, options: MTLCompileOptions?, completionHandler: @escaping MTLNewLibraryCompletionHandler) { let o = Unchecked(options); later(completionHandler) { try Library.compile(source, o.value) } }

  func makeRenderPipelineState(descriptor d: MTLRenderPipelineDescriptor) throws -> any MTLRenderPipelineState { try RenderPipeline(d) }
  func makeRenderPipelineState(descriptor d: MTLRenderPipelineDescriptor, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedRenderPipelineReflection?>?) throws -> any MTLRenderPipelineState {
    if options.contains(.failOnBinaryArchiveMiss) { throw MTLBinaryArchiveError(.compilationFailure, "The pipeline is not in the archive.") }
    let p = try RenderPipeline(d)
    reflection?.pointee = p.reflection
    return p
  }
  func makeRenderPipelineState(descriptor d: MTLRenderPipelineDescriptor, completionHandler: @escaping MTLNewRenderPipelineStateCompletionHandler) { let d = Unchecked(d.copy() as! MTLRenderPipelineDescriptor); later(completionHandler) { try RenderPipeline(d.value) } }
  func makeRenderPipelineState(descriptor d: MTLRenderPipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewRenderPipelineStateWithReflectionCompletionHandler) {
    let d = Unchecked(d.copy() as! MTLRenderPipelineDescriptor)
    later({ (p: RenderPipeline?, e: (any Error)?) in completionHandler(p, p?.reflection, e) }) { try RenderPipeline(d.value) }
  }
  private func compute(_ f: (any MTLFunction)?) -> MTLComputePipelineDescriptor { let d = MTLComputePipelineDescriptor(); d.computeFunction = f; return d }
  func makeComputePipelineState(function: any MTLFunction) throws -> any MTLComputePipelineState { try ComputePipeline(compute(function)) }
  func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState { try makeComputePipelineState(descriptor: compute(function), options: options, reflection: reflection) }
  func makeComputePipelineState(descriptor d: MTLComputePipelineDescriptor, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState {
    if options.contains(.failOnBinaryArchiveMiss) { throw MTLBinaryArchiveError(.compilationFailure, "The pipeline is not in the archive.") }
    let p = try ComputePipeline(d)
    reflection?.pointee = p.reflection
    return p
  }
  func makeComputePipelineState(function: any MTLFunction, completionHandler: @escaping MTLNewComputePipelineStateCompletionHandler) { let d = Unchecked(compute(function)); later(completionHandler) { try ComputePipeline(d.value) } }
  func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption, completionHandler: @escaping MTLNewComputePipelineStateWithReflectionCompletionHandler) { makeComputePipelineState(descriptor: compute(function), options: options, completionHandler: completionHandler) }
  func makeComputePipelineState(descriptor d: MTLComputePipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewComputePipelineStateWithReflectionCompletionHandler) {
    let d = Unchecked(d.copy() as! MTLComputePipelineDescriptor)
    later({ (p: ComputePipeline?, e: (any Error)?) in completionHandler(p, p?.reflection, e) }) { try ComputePipeline(d.value) }
  }
  func makeArgumentEncoder(arguments: [MTLArgumentDescriptor]) -> (any MTLArgumentEncoder)? { arguments.isEmpty ? nil : ArgumentEncoder(arguments) }
  func makeArgumentEncoder(bufferBinding: any MTLBufferBinding) -> any MTLArgumentEncoder { ArgumentEncoder((bufferBinding as! Argument).about.what) }
  func makeIndirectCommandBuffer(descriptor: MTLIndirectCommandBufferDescriptor, maxCommandCount: Int, options: MTLResourceOptions) -> (any MTLIndirectCommandBuffer)? { IndirectBuffer(descriptor, maxCommandCount, options) }
  func makeBinaryArchive(descriptor d: MTLBinaryArchiveDescriptor) throws -> any MTLBinaryArchive {
    if let u = d.url, !FileManager.default.fileExists(atPath: u.path) { throw MTLBinaryArchiveError(.invalidFile, "The archive's file does not exist.") }
    return Archive()
  }
  func makeResidencySet(descriptor: MTLResidencySetDescriptor) throws -> any MTLResidencySet { ResidencySet(descriptor.label) }
  func makeFence() -> (any MTLFence)? { Fence() }
  func makeEvent() -> (any MTLEvent)? { Event() }
  func makeSharedEvent() -> (any MTLSharedEvent)? { Event() }
  func makeSharedEvent(handle: MTLSharedEventHandle) -> (any MTLSharedEvent)? { handle.event }
}

/// Archives keep nothing: pipelines are ready at once here.
final class Archive: NSObject, MTLBinaryArchive, @unchecked Sendable {
  var label: String?
  var device: any MTLDevice { Device.shared }
  func addComputePipelineFunctions(descriptor: MTLComputePipelineDescriptor) throws {}
  func addRenderPipelineFunctions(descriptor: MTLRenderPipelineDescriptor) throws {}
  func addFunction(descriptor: MTLFunctionDescriptor, library: any MTLLibrary) throws {}
  func serialize(to url: URL) throws { try Data("tapsim".utf8).write(to: url) }
}

final class Sampler: NSObject, MTLSamplerState, @unchecked Sendable {
  let label: String?, shared: UnsafeMutablePointer<TMSampler>
  init(_ d: MTLSamplerDescriptor) {
    label = d.label
    shared = .allocate(capacity: 1)
    shared.initialize(to: Sampler.make(d, d.lodMinClamp, d.lodMaxClamp))
    about = d.copy() as! MTLSamplerDescriptor
  }
  private let about: MTLSamplerDescriptor
  private static func make(_ d: MTLSamplerDescriptor, _ low: Float, _ high: Float) -> TMSampler {
    func n<T: RawRepresentable>(_ v: T) -> UInt32 where T.RawValue == UInt { UInt32(v.rawValue) }
    return cm_make_sampler(n(d.sAddressMode), n(d.tAddressMode), n(d.rAddressMode), n(d.magFilter), n(d.minFilter), n(d.mipFilter), d.normalizedCoordinates ? 0 : 1, n(d.borderColor), n(d.compareFunction), low, high)
  }
  func clamped(_ low: Float, _ high: Float) -> Sampler { let d = about.copy() as! MTLSamplerDescriptor; d.lodMinClamp = low; d.lodMaxClamp = high; return Sampler(d) }
  deinit { shared.deallocate() }
  var device: any MTLDevice { Device.shared }
  // Argument buffers hold a sampler by its value, which has eight bytes.
  var gpuResourceID: MTLResourceID { MTLResourceID(_impl: UnsafeRawPointer(shared).load(as: UInt64.self)) }
}
final class DepthState: NSObject, MTLDepthStencilState, @unchecked Sendable {
  let label: String?, compare: UInt8, writes: Bool, front: TMStencil, back: TMStencil
  init(_ d: MTLDepthStencilDescriptor) {
    func stencil(_ s: MTLStencilDescriptor?) -> TMStencil {
      let s = s ?? MTLStencilDescriptor()
      return TMStencil(compare: UInt8(s.stencilCompareFunction.rawValue), fail: UInt8(s.stencilFailureOperation.rawValue), depthFail: UInt8(s.depthFailureOperation.rawValue), pass: UInt8(s.depthStencilPassOperation.rawValue), read: UInt8(truncatingIfNeeded: s.readMask), write: UInt8(truncatingIfNeeded: s.writeMask))
    }
    label = d.label; compare = UInt8(d.depthCompareFunction.rawValue); writes = d.isDepthWriteEnabled; front = stencil(d.frontFaceStencil); back = stencil(d.backFaceStencil)
  }
  var device: any MTLDevice { Device.shared }
  var gpuResourceID: MTLResourceID { MTLResourceID() }
}
final class RenderPipeline: NSObject, MTLRenderPipelineState, @unchecked Sendable {
  let label: String?, vertex: Function, fragment: Function?
  let shared: UnsafeMutablePointer<TMDraw>  // only what a pipeline decides
  let supportIndirectCommandBuffers: Bool, reflection: MTLRenderPipelineReflection?
  var made: MTL4RenderPipelineDescriptor?  // what Metal 4 made it from
  init(_ d: MTLRenderPipelineDescriptor) throws {
    guard let v = d.vertexFunction as? Function, v.functionType == .vertex else { throw MTLLibraryError(.functionNotFound, "vertexFunction must not be nil") }
    let f = d.fragmentFunction as? Function
    if let f, f.functionType != .fragment { throw MTLLibraryError(.functionNotFound, "\(f.name) is not a fragment function") }
    if let missing = v.vertexAttributes?.first(where: { d.vertexDescriptor?.attributes[$0.attributeIndex].format ?? .invalid == .invalid }) {
      throw MTLLibraryError(.compileFailure, d.vertexDescriptor == nil ? "Vertex function has input attributes but no vertex descriptor was set." : "Vertex attribute \(missing.name)(\(missing.attributeIndex)) is missing from the vertex descriptor")
    }
    vertex = v; fragment = d.isRasterizationEnabled ? f : nil; label = d.label; supportIndirectCommandBuffers = d.supportIndirectCommandBuffers
    reflection = MTLRenderPipelineReflection(v, f)
    shared = .allocate(capacity: 1)
    memset(shared, 0, MemoryLayout<TMDraw>.size)
    shared.pointee.vertex = v.code; shared.pointee.fragment = fragment?.code
    func n<T: RawRepresentable>(_ v: T) -> UInt8 where T.RawValue == UInt { UInt8(v.rawValue) }
    for i in 0..<8 {
      let c = d.colorAttachments[i]!
      cm_blend(shared, UInt32(i), c.isBlendingEnabled ? 1 : 0, UInt8(c.writeMask.rawValue), n(c.sourceRGBBlendFactor), n(c.destinationRGBBlendFactor), n(c.rgbBlendOperation), n(c.sourceAlphaBlendFactor), n(c.destinationAlphaBlendFactor), n(c.alphaBlendOperation))
    }
    if let vd = d.vertexDescriptor {
      for (i, a) in vd.attributes.all where a.format != .invalid && a.bufferIndex >= 0 && a.bufferIndex < Int(TMBuffers) {
        let l = vd.layouts[a.bufferIndex]!
        cm_attribute(shared, UInt32(i), n(a.format), UInt8(a.bufferIndex), UInt32(a.offset), l.stride == .max ? 0 : UInt32(l.stride), UInt32(l.stepFunction.rawValue), UInt32(l.stepRate))
      }
    }
  }
  deinit { shared.deallocate() }
  var device: any MTLDevice { Device.shared }
  var gpuResourceID: MTLResourceID { MTLResourceID() }
  var maxTotalThreadsPerThreadgroup: Int { 1024 }
  var threadgroupSizeMatchesTileSize: Bool { false }
  var imageblockSampleLength: Int { 0 }
  var shaderValidation: MTLShaderValidation { .default }
}
final class ComputePipeline: NSObject, MTLComputePipelineState, @unchecked Sendable {
  let label: String?, function: Function, supportIndirectCommandBuffers: Bool, reflection: MTLComputePipelineReflection?
  let maxTotalThreadsPerThreadgroup: Int
  init(_ d: MTLComputePipelineDescriptor) throws {
    guard let f = d.computeFunction as? Function, f.functionType == .kernel else { throw MTLLibraryError(.functionNotFound, "computeFunction must be a kernel function") }
    function = f; label = d.label ?? f.label; supportIndirectCommandBuffers = d.supportIndirectCommandBuffers; reflection = MTLComputePipelineReflection(f)
    let most = Int(f.more?.mostThreads ?? 0)
    maxTotalThreadsPerThreadgroup = most > 0 ? most : d.maxTotalThreadsPerThreadgroup > 0 ? d.maxTotalThreadsPerThreadgroup : 1024
  }
  var device: any MTLDevice { Device.shared }
  var gpuResourceID: MTLResourceID { MTLResourceID() }
  var threadExecutionWidth: Int { 32 }
  var staticThreadgroupMemoryLength: Int { 0 }
  var shaderValidation: MTLShaderValidation { .default }
}

/// Recording for Xcode's debugger, which isn't here. Nothing is captured.
public final class MTLCaptureManager: NSObject, @unchecked Sendable {
  static let one = MTLCaptureManager()
  public class func shared() -> MTLCaptureManager { one }
  public var defaultCaptureScope: (any MTLCaptureScope)?
  public var isCapturing: Bool { false }
  public func supportsDestination(_ destination: MTLCaptureDestination) -> Bool { false }
  public func startCapture(with descriptor: MTLCaptureDescriptor) throws { throw MTLLibraryError(.unsupported, "Capturing is not supported.") }
  public func startCapture(device: any MTLDevice) {}
  public func startCapture(commandQueue: any MTLCommandQueue) {}
  public func startCapture(scope: any MTLCaptureScope) {}
  public func stopCapture() {}
  public func makeCaptureScope(device: any MTLDevice) -> any MTLCaptureScope { Scope(nil) }
  public func makeCaptureScope(commandQueue: any MTLCommandQueue) -> any MTLCaptureScope { Scope(commandQueue) }
  final class Scope: NSObject, MTLCaptureScope {
    var label: String?
    let commandQueue: (any MTLCommandQueue)?
    init(_ q: (any MTLCommandQueue)?) { commandQueue = q }
    var device: any MTLDevice { Device.shared }
    func begin() {}
    func end() {}
  }
}
