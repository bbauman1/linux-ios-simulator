import Foundation

// Tensors: arrays with up to 16 dimensions, the innermost first. The memory is a buffer's: an app's, or the tensor's own.
// Shaders can't take them as arguments here; apps, copies and MPSGraph can use them.

public let MTL_TENSOR_MAX_RANK: Int32 = 16
/// A tensor's numbers, and what belongs to them, such as the scales of numbers with few bits
public enum MTLTensorPlaneType: Int, Sendable { case data = 0, scales }

extension MTLTensorDataType {
  var bits: Int {
    switch self {
    case .none: return 0
    case .float32, .int32, .uint32: return 32
    case .float16, .bfloat16, .int16, .uint16: return 16
    case .int4, .uint4, .metalFloat4e2m1: return 4
    case .int2, .uint2: return 2
    default: return 8
    }
  }
}

public protocol MTLTensor: MTLResource {
  var gpuResourceID: MTLResourceID { get }
  /// Nil for a tensor that isn't made from a buffer
  var buffer: (any MTLBuffer)? { get }
  var bufferOffset: Int { get }
  var strides: MTLTensorExtents? { get }
  var dimensions: MTLTensorExtents { get }
  var dataType: MTLTensorDataType { get }
  var usage: MTLTensorUsage { get }
  var auxiliaryPlanes: [any MTLTensorAuxiliaryPlane] { get }
  func replace(sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents, plane: MTLTensorPlaneType, withBytes bytes: UnsafeRawPointer, strides: MTLTensorExtents)
  func getBytes(_ bytes: UnsafeMutableRawPointer, strides: MTLTensorExtents, sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents, plane: MTLTensorPlaneType)
}
extension MTLTensor {
  public func replace(sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents, withBytes bytes: UnsafeRawPointer, strides: MTLTensorExtents) { replace(sliceOrigin: sliceOrigin, sliceDimensions: sliceDimensions, plane: .data, withBytes: bytes, strides: strides) }
  public func getBytes(_ bytes: UnsafeMutableRawPointer, strides: MTLTensorExtents, sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents) { getBytes(bytes, strides: strides, sliceOrigin: sliceOrigin, sliceDimensions: sliceDimensions, plane: .data) }
}
public protocol MTLTensorAuxiliaryPlane: NSObjectProtocol {
  var planeType: MTLTensorPlaneType { get }
  var dataType: MTLTensorDataType { get }
  /// How many numbers of the tensor share one here, for each dimension
  var blockFactors: MTLTensorExtents { get }
  var buffer: (any MTLBuffer)? { get }
  var bufferOffset: Int { get }
}
open class MTLTensorAuxiliaryPlaneDescriptor: NSObject, NSCopying {
  open var dataType: MTLTensorDataType = .float32
  open var blockFactors = MTLTensorExtents()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.dataType = dataType; c.blockFactors = blockFactors; return c }
}
open class MTLTensorAuxiliaryPlaneDescriptorMap: NSObject, NSCopying {
  var all: [MTLTensorPlaneType: MTLTensorAuxiliaryPlaneDescriptor] = [:]
  public required override init() { super.init() }
  open func descriptor(for plane: MTLTensorPlaneType) -> MTLTensorAuxiliaryPlaneDescriptor? { all[plane] }
  open func setDescriptor(_ descriptor: MTLTensorAuxiliaryPlaneDescriptor, for plane: MTLTensorPlaneType) { all[plane] = descriptor.copy() as? MTLTensorAuxiliaryPlaneDescriptor }
  open func reset() { all = [:] }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.all = all.mapValues { $0.copy() as! MTLTensorAuxiliaryPlaneDescriptor }; return c }
}
/// Which buffer holds which plane
open class MTLTensorBufferAttachments: NSObject, NSCopying {
  var all: [MTLTensorPlaneType: (any MTLBuffer, Int)] = [:]
  public required override init() { super.init() }
  open func buffer(for plane: MTLTensorPlaneType) -> (any MTLBuffer)? { all[plane]?.0 }
  open func offset(for plane: MTLTensorPlaneType) -> Int { all[plane]?.1 ?? 0 }
  open func setBuffer(_ buffer: any MTLBuffer, offset: Int, for plane: MTLTensorPlaneType) { all[plane] = (buffer, offset) }
  open func reset() { all = [:] }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); c.all = all; return c }
}

// What a shader says about its tensors
public final class MTLTensorAuxiliaryPlaneType: NSObject, @unchecked Sendable {
  public let planeType: MTLTensorPlaneType, dataType: MTLTensorDataType, blockFactors: MTLTensorExtents
  init(_ p: MTLTensorPlaneType, _ t: MTLTensorDataType, _ b: MTLTensorExtents) { planeType = p; dataType = t; blockFactors = b }
}
public final class MTLTensorReferenceType: MTLType, @unchecked Sendable {
  public let tensorDataType: MTLTensorDataType, indexType: MTLDataType, dimensions: MTLTensorExtents?, access: MTLBindingAccess, auxiliaryPlanes: [MTLTensorAuxiliaryPlaneType]
  init(_ t: MTLTensorDataType, _ i: MTLDataType, _ d: MTLTensorExtents?, _ a: MTLBindingAccess) { tensorDataType = t; indexType = i; dimensions = d; access = a; auxiliaryPlanes = []; super.init(.tensor) }
}
public protocol MTLTensorBinding: MTLBinding {
  var tensorDataType: MTLTensorDataType { get }
  var indexType: MTLDataType { get }
  var dimensions: MTLTensorExtents? { get }
  var auxiliaryPlanes: [MTLTensorAuxiliaryPlaneType] { get }
}

final class TensorPlane: NSObject, MTLTensorAuxiliaryPlane, @unchecked Sendable {
  let planeType: MTLTensorPlaneType, dataType: MTLTensorDataType, blockFactors: MTLTensorExtents, sizes: [Int], steps: [Int], store: any MTLBuffer, start: Int, outside: Bool
  var buffer: (any MTLBuffer)? { outside ? store : nil }
  var bufferOffset: Int { outside ? start : 0 }

  /// Numbers from one step to the next, without gaps; rows of small numbers fill whole bytes.
  static func packed(_ sizes: [Int], _ t: MTLTensorDataType) -> [Int] { var n = 1; return sizes.enumerated().map { i, s in defer { n *= i == 0 && (1..<8).contains(t.bits) ? (s * t.bits + 7) / 8 * 8 / t.bits : s }; return n } }
  static func bytes(_ sizes: [Int], _ steps: [Int], _ t: MTLTensorDataType) -> Int { (zip(sizes, steps).reduce(1) { $0 + ($1.0 - 1) * $1.1 } * t.bits + 7) / 8 }

  init(_ p: MTLTensorPlaneType, _ t: MTLTensorDataType, _ sizes: [Int], _ strides: [Int]?, blocks: MTLTensorExtents = MTLTensorExtents(), _ from: (any MTLBuffer, Int)?, _ options: MTLResourceOptions) throws {
    planeType = p; dataType = t; self.sizes = sizes; blockFactors = blocks; steps = strides ?? Self.packed(sizes, t); outside = from != nil
    guard (1...16).contains(sizes.count), sizes.allSatisfy({ $0 > 0 }), t.bits > 0, steps.count == sizes.count, steps[0] == 1, zip(steps, steps.dropFirst()).allSatisfy({ $0 <= $1 }) else { throw MTLTensorError(.invalidDescriptor) }
    let n = Self.bytes(sizes, steps, t)
    if let (b, at) = from { guard at >= 0, at + n <= b.length else { throw MTLTensorError(.invalidDescriptor) }; store = b; start = at } else { guard let b = Buffer.make(n, options) else { throw MTLTensorError(.internalError) }; store = b; start = 0 }
  }
  /// Moves a slice between here and memory with steps of its own.
  func move(_ origin: [Int], _ size: [Int], _ other: UnsafeMutableRawPointer, _ otherOrigin: [Int], _ otherSteps: [Int], write: Bool) {
    let n = sizes.count; guard origin.count == n, size.count == n, otherSteps.count == n, otherOrigin.count == n, zip(sizes, zip(origin, size)).allSatisfy({ $1.0 >= 0 && $1.1 >= 0 && $1.0 + $1.1 <= $0 }) else { NSLog("tapsim: a slice doesn't fit its tensor, so nothing was copied"); return }
    guard !size.contains(0) else { return }
    let mine = store.contents() + start, bits = dataType.bits; var at = [Int](repeating: 0, count: n)
    while true {
      let a = (0..<n).reduce(0) { $0 + (origin[$1] + at[$1]) * steps[$1] }, b = (0..<n).reduce(0) { $0 + (otherOrigin[$1] + at[$1]) * otherSteps[$1] }
      if bits >= 8 { let w = bits / 8; if write { memmove(mine + a * w, other + b * w, size[0] * w) } else { memmove(other + b * w, mine + a * w, size[0] * w) } }
      else { for i in 0..<size[0] { write ? Self.small(mine, a + i, other, b + i, bits) : Self.small(other, b + i, mine, a + i, bits) } }
      var d = 1; while d < n { at[d] += 1; if at[d] < size[d] { break }; at[d] = 0; d += 1 }
      if d >= n { return }
    }
  }
  private static func small(_ to: UnsafeMutableRawPointer, _ i: Int, _ from: UnsafeMutableRawPointer, _ j: Int, _ bits: Int) {
    let mask = UInt8(1 << bits - 1), v = from.load(fromByteOffset: j * bits / 8, as: UInt8.self) >> UInt8(j * bits % 8) & mask, at = i * bits / 8, shift = UInt8(i * bits % 8)
    to.storeBytes(of: to.load(fromByteOffset: at, as: UInt8.self) & ~(mask << shift) | v << shift, toByteOffset: at, as: UInt8.self)
  }
}
final class Tensor: NSObject, MTLTensor, @unchecked Sendable {
  var label: String?
  let main: TensorPlane, others: [TensorPlane], usage: MTLTensorUsage, resourceOptions: MTLResourceOptions
  init(_ d: MTLTensorDescriptor, _ from: MTLTensorBufferAttachments?) throws {
    let n = d.dimensions.extents; resourceOptions = MTLResourceOptions(rawValue: d.resourceOptions.rawValue | d.cpuCacheMode.rawValue | d.storageMode.rawValue << 4 | d.hazardTrackingMode.rawValue << 8); usage = d.usage
    main = try TensorPlane(.data, d.dataType, n, d.strides?.extents, from?.all[.data], resourceOptions); let options = resourceOptions
    others = try (d.auxiliaryPlanes?.all ?? [:]).filter { $0.key != .data }.sorted { $0.key.rawValue < $1.key.rawValue }.map { k, p in
      let b = p.blockFactors.extents; guard b.count == n.count, b.allSatisfy({ $0 > 0 }) else { throw MTLTensorError(.invalidDescriptor) }
      return try TensorPlane(k, p.dataType, zip(n, b).map { ($0 + $1 - 1) / $1 }, nil, blocks: p.blockFactors, from?.all[k], options)
    }
  }
  var device: any MTLDevice { Device.shared }
  var allocatedSize: Int { ([main] + others).reduce(0) { $0 + ($1.outside ? 0 : $1.store.length) } }
  var heap: (any MTLHeap)? { nil }
  var heapOffset: Int { 0 }
  var gpuResourceID: MTLResourceID { var r = MTLResourceID(); r._impl = main.store.gpuAddress + UInt64(main.start); return r }
  var buffer: (any MTLBuffer)? { main.buffer }
  var bufferOffset: Int { main.bufferOffset }
  /// Only a tensor on a buffer has steps that an app can know.
  var strides: MTLTensorExtents? { main.outside ? MTLTensorExtents(main.steps) : nil }
  var dimensions: MTLTensorExtents { MTLTensorExtents(main.sizes)! }
  var dataType: MTLTensorDataType { main.dataType }
  var auxiliaryPlanes: [any MTLTensorAuxiliaryPlane] { others }
  func plane(_ p: MTLTensorPlaneType) -> TensorPlane { guard let r = ([main] + others).first(where: { $0.planeType == p }) else { fatalError("This tensor has no plane for \(p)") }; return r }
  private func move(_ p: MTLTensorPlaneType, _ origin: MTLTensorExtents, _ size: MTLTensorExtents, _ bytes: UnsafeMutableRawPointer, _ steps: MTLTensorExtents, write: Bool) { plane(p).move(origin.extents, size.extents, bytes, .init(repeating: 0, count: size.rank), steps.extents, write: write) }
  func replace(sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents, plane: MTLTensorPlaneType, withBytes bytes: UnsafeRawPointer, strides: MTLTensorExtents) { move(plane, sliceOrigin, sliceDimensions, UnsafeMutableRawPointer(mutating: bytes), strides, write: true) }
  func getBytes(_ bytes: UnsafeMutableRawPointer, strides: MTLTensorExtents, sliceOrigin: MTLTensorExtents, sliceDimensions: MTLTensorExtents, plane: MTLTensorPlaneType) { move(plane, sliceOrigin, sliceDimensions, bytes, strides, write: false) }
}
/// Where a tensor's numbers are: for MPSGraph
public func _simMemory(_ t: any MTLTensor) -> (buffer: any MTLBuffer, offset: Int, strides: [Int]) { let p = (t as! Tensor).main; return (p.store, p.start, p.steps) }

extension MTLDevice {
  public func makeTensor(descriptor: MTLTensorDescriptor) throws -> any MTLTensor {
    guard descriptor.strides == nil else { throw MTLTensorError(.invalidDescriptor) }; return try Tensor(descriptor, nil)
  }
  public func makeTensor(descriptor: MTLTensorDescriptor, attachments: MTLTensorBufferAttachments) throws -> any MTLTensor { try Tensor(descriptor, attachments) }
  public func tensorSizeAndAlign(descriptor d: MTLTensorDescriptor) -> MTLSizeAndAlign {
    let n = d.dimensions.extents, steps = d.strides?.extents ?? TensorPlane.packed(n, d.dataType); return MTLSizeAndAlign(size: n.isEmpty || steps.count != n.count ? 0 : TensorPlane.bytes(n, steps, d.dataType), align: 64)
  }
  /// This device has no sparse memory.
  public func makeBuffer(length: Int, options: MTLResourceOptions = [], placementSparsePageSize: MTLSparsePageSize) -> (any MTLBuffer)? { nil }
}
extension MTLBuffer {
  public func makeTensor(descriptor: MTLTensorDescriptor, offset: Int) throws -> any MTLTensor { let a = MTLTensorBufferAttachments(); a.setBuffer(self, offset: offset, for: .data); return try Tensor(descriptor, a) }
}
private func copied(_ s: any MTLTensor, _ from: MTLTensorExtents, _ size: MTLTensorExtents, _ sp: MTLTensorPlaneType, _ d: any MTLTensor, _ to: MTLTensorExtents, _ toSize: MTLTensorExtents, _ dp: MTLTensorPlaneType) -> @Sendable () -> Void {
  guard let s = s as? Tensor, let d = d as? Tensor, size == toSize, s.plane(sp).dataType.bits == d.plane(dp).dataType.bits else { NSLog("tapsim: a copy between tensors needs slices of the same size and numbers of the same width"); return {} }
  let a = s.plane(sp), b = d.plane(dp); return { b.move(to.extents, size.extents, a.store.contents() + a.start, from.extents, a.steps, write: true) }
}
extension MTLBlitCommandEncoder {
  public func copy(from s: any MTLTensor, sourceOrigin: MTLTensorExtents, sourceDimensions: MTLTensorExtents, to d: any MTLTensor, destinationOrigin: MTLTensorExtents, destinationDimensions: MTLTensorExtents) { copy(from: s, sourceOrigin: sourceOrigin, sourceDimensions: sourceDimensions, sourcePlane: .data, to: d, destinationOrigin: destinationOrigin, destinationDimensions: destinationDimensions, destinationPlane: .data) }
  public func copy(from s: any MTLTensor, sourceOrigin: MTLTensorExtents, sourceDimensions: MTLTensorExtents, sourcePlane: MTLTensorPlaneType, to d: any MTLTensor, destinationOrigin: MTLTensorExtents, destinationDimensions: MTLTensorExtents, destinationPlane: MTLTensorPlaneType) { (self as? BlitEncoder)?.buffer.add(copied(s, sourceOrigin, sourceDimensions, sourcePlane, d, destinationOrigin, destinationDimensions, destinationPlane)) }
}
extension MTL4ComputeCommandEncoder {
  public func copy(sourceTensor: any MTLTensor, sourceOrigin: MTLTensorExtents, sourceDimensions: MTLTensorExtents, destinationTensor: any MTLTensor, destinationOrigin: MTLTensorExtents, destinationDimensions: MTLTensorExtents) { copy(sourceTensor: sourceTensor, sourceOrigin: sourceOrigin, sourceDimensions: sourceDimensions, sourcePlane: .data, destinationTensor: destinationTensor, destinationOrigin: destinationOrigin, destinationDimensions: destinationDimensions, destinationPlane: .data) }
  public func copy(sourceTensor s: any MTLTensor, sourceOrigin: MTLTensorExtents, sourceDimensions: MTLTensorExtents, sourcePlane: MTLTensorPlaneType, destinationTensor d: any MTLTensor, destinationOrigin: MTLTensorExtents, destinationDimensions: MTLTensorExtents, destinationPlane: MTLTensorPlaneType) { (self as? ComputeEncoder4)?.add(copied(s, sourceOrigin, sourceDimensions, sourcePlane, d, destinationOrigin, destinationDimensions, destinationPlane)) }
}

// MARK: What a function takes

public final class MTLFunctionReflection: NSObject, @unchecked Sendable {
  let all: [Argument]
  init(_ f: Function) { all = f.arguments }
  public var bindings: [any MTLBinding] { all }
  /// The text of a function's `user_annotation`, which isn't kept here
  public var userAnnotation: String? { nil }
}
extension MTLLibrary { public func reflection(functionName: String) -> MTLFunctionReflection? { (makeFunction(name: functionName) as? Function).map(MTLFunctionReflection.init) } }

// MARK: Odds and ends

/// Shaders log nothing here.
private final class NoLogs: NSObject, MTLLogContainer { func makeIterator() -> AnyIterator<any MTLFunctionLog> { AnyIterator { nil } } }
extension MTLCommandBuffer { public var logs: any MTLLogContainer { NoLogs() } }
extension MTLCaptureScope { public var mtl4CommandQueue: (any MTL4CommandQueue)? { nil } }
extension MTLTexture { public var minLOD: Float { 0 } }
extension MTLIndirectCommandBuffer { public var gpuResourceID: MTLResourceID { MTLResourceID() } }
extension MTLRenderCommandEncoder {
  /// Newer devices drop pixels whose place already holds a depth outside of the bounds; this one says that it can't.
  public func setDepthTestBounds(_ bounds: ClosedRange<Float>) { if bounds != 0...1 { NSLog("tapsim: this device has no depth bounds test") } }
  public func setColorAttachmentMap(_ mapping: MTLLogicalToPhysicalColorAttachmentMap?) { if mapping?.places.contains(where: { $0.key != $0.value }) ?? false { NSLog("tapsim: this device can't map color attachments") } }
}
extension MTLComputeCommandEncoder { public func setStageInRegionWithIndirectBuffer(_ indirectBuffer: any MTLBuffer, indirectBufferOffset: Int) {} }
extension MTLComputePipelineState {
  public var forwardProgressUsage: MTLForwardProgressUsage { .automatic }
  public func makeComputePipelineState(additionalBinaryFunctions: [any MTL4BinaryFunction]) throws -> any MTLComputePipelineState { if additionalBinaryFunctions.isEmpty { return self }; throw MTLLibraryError(.unsupported, "This device has no function pointers: supportsFunctionPointers is false.") }
  public func recommendedPersistentThreadgroupsPerGrid(forThreadsPerThreadgroup threadsPerThreadgroup: MTLSize) -> Int { ProcessInfo.processInfo.activeProcessorCount }
}
extension MTLRenderPipelineState { public func makeRenderPipelineDescriptorForSpecialization() -> MTL4PipelineDescriptor { (self as? RenderPipeline)?.made?.copy() as? MTL4PipelineDescriptor ?? MTL4RenderPipelineDescriptor() } }
extension MTLIndirectComputeCommand {
  public func setImageblockWidth(_ width: Int, height: Int) {}
  public func setKernelBuffer(_ buffer: any MTLBuffer, offset: Int, attributeStride stride: Int, at index: Int) { setKernelBuffer(buffer, offset: offset, at: index) }
  public func setStageInRegion(_ region: MTLRegion) {}
}
extension MTLArgumentEncoder {
  private func put(_ r: MTLResourceID?, _ index: Int) { (self as? ArgumentEncoder)?.put(r?._impl ?? 0, index) }
  public func setRenderPipelineState(_ pipeline: (any MTLRenderPipelineState)?, index: Int) { put(pipeline?.gpuResourceID, index) }
  public func setRenderPipelineStates(_ pipelines: [(any MTLRenderPipelineState)?], range: Range<Int>) { for (p, i) in zip(pipelines, range) { setRenderPipelineState(p, index: i) } }
  public func setComputePipelineState(_ pipeline: (any MTLComputePipelineState)?, index: Int) { put(pipeline?.gpuResourceID, index) }
  public func setComputePipelineStates(_ pipelines: [(any MTLComputePipelineState)?], range: Range<Int>) { for (p, i) in zip(pipelines, range) { setComputePipelineState(p, index: i) } }
  public func setDepthStencilState(_ depthStencilState: (any MTLDepthStencilState)?, index: Int) { put(depthStencilState?.gpuResourceID, index) }
  public func setDepthStencilStates(_ depthStencilStates: [(any MTLDepthStencilState)?], range: Range<Int>) { for (p, i) in zip(depthStencilStates, range) { setDepthStencilState(p, index: i) } }
  public func setIndirectCommandBuffer(_ indirectCommandBuffer: (any MTLIndirectCommandBuffer)?, index: Int) { put(indirectCommandBuffer?.gpuResourceID, index) }
  public func setIndirectCommandBuffers(_ buffers: [(any MTLIndirectCommandBuffer)?], range: Range<Int>) { for (p, i) in zip(buffers, range) { setIndirectCommandBuffer(p, index: i) } }
}
extension MTL4Archive {
  public func makeComputePipelineState(descriptor: MTL4ComputePipelineDescriptor, dynamicLinkingDescriptor: MTL4PipelineStageDynamicLinkingDescriptor? = nil) throws -> any MTLComputePipelineState { throw noArchive }
  public func makeRenderPipelineState(descriptor: MTL4PipelineDescriptor, dynamicLinkingDescriptor: MTL4RenderPipelineDynamicLinkingDescriptor? = nil) throws -> any MTLRenderPipelineState { throw noArchive }
  public func makeBinaryFunction(descriptor: MTL4BinaryFunctionDescriptor) throws -> any MTL4BinaryFunction { throw noArchive }
}
private let noArchive = MTLLibraryError(.unsupported, "Archives of compiled pipelines belong to Apple's processors. Compile the pipeline instead.")
public typealias MTL4NewBinaryFunctionCompletionHandler = @Sendable ((any MTL4BinaryFunction)?, (any Error)?) -> Void
public typealias MTL4NewMachineLearningPipelineStateCompletionHandler = @Sendable ((any MTL4MachineLearningPipelineState)?, (any Error)?) -> Void

/// What Apple certified a device for. A simulator isn't.
public struct NSDeviceCertification: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let iPhonePerformanceGaming = Self(rawValue: 200) }
public struct NSProcessPerformanceProfile: RawRepresentable, Hashable, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let `default` = Self(rawValue: 1), sustained = Self(rawValue: 2) }
extension ProcessInfo {
  public func isDeviceCertified(for performanceTier: NSDeviceCertification) -> Bool { false }
  public func hasPerformanceProfile(_ performanceProfile: NSProcessPerformanceProfile) -> Bool { performanceProfile == .default }
}
