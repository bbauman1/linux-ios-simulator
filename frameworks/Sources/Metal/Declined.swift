import CoreFoundation
import Dispatch
import Foundation

// What the graphics processors of newer devices do and this one declines: maps for drawing some parts coarser, shaders for tiles, and sparse textures. Apps can ask, and get the answer Metal has for "no".

#if !SIM_OBJC_RUNTIME // there Dispatch has it
public typealias __DispatchData = DispatchData
#endif

public final class MTLRasterizationRateSampleArray: NSObject {
  var all: [Float]
  init(_ all: [Float]) { self.all = all }
  public subscript(index: Int) -> Float { get { all[index] } set { all[index] = newValue } }
}
open class MTLRasterizationRateLayerDescriptor: NSObject, NSCopying {
  public private(set) var horizontal: MTLRasterizationRateSampleArray, vertical: MTLRasterizationRateSampleArray
  public let maxSampleCount: MTLSize
  /// Can become smaller than what the layer was made for, and larger again.
  open var sampleCount: MTLSize { didSet { precondition(sampleCount.width <= maxSampleCount.width && sampleCount.height <= maxSampleCount.height, "sampleCount is larger than maxSampleCount") } }
  public init(sampleCount n: MTLSize) { sampleCount = n; maxSampleCount = n; horizontal = .init(.init(repeating: 0, count: n.width)); vertical = .init(.init(repeating: 0, count: n.height)) }
  public convenience init(horizontal h: [Float], vertical v: [Float]) { self.init(sampleCount: MTLSize(width: h.count, height: v.count, depth: 1)); horizontal.all = h; vertical.all = v }
  open func copy(with zone: NSZone? = nil) -> Any {
    let c = MTLRasterizationRateLayerDescriptor(sampleCount: maxSampleCount); c.sampleCount = sampleCount; c.horizontal.all = horizontal.all; c.vertical.all = vertical.all; return c
  }
}
public final class MTLRasterizationRateLayerArray: NSObject {
  var all: [Int: MTLRasterizationRateLayerDescriptor] = [:]
  public subscript(index: Int) -> MTLRasterizationRateLayerDescriptor? { get { all[index] } set { all[index] = newValue } }
}
open class MTLRasterizationRateMapDescriptor: NSObject, NSCopying {
  open var label: String?
  open var screenSize = MTLSize(width: 0, height: 0, depth: 0)
  public let layers = MTLRasterizationRateLayerArray()
  /// Layers up to the first gap
  public var layerCount: Int { (0...).first { layers.all[$0] == nil }! }
  public override init() { super.init() }
  public convenience init(screenSize: MTLSize, label: String? = nil) { self.init(); self.screenSize = screenSize; self.label = label }
  public convenience init(screenSize: MTLSize, layer: MTLRasterizationRateLayerDescriptor, label: String? = nil) { self.init(screenSize: screenSize, layers: [layer], label: label) }
  public convenience init(screenSize: MTLSize, layers all: [MTLRasterizationRateLayerDescriptor], label: String? = nil) { self.init(screenSize: screenSize, label: label); for (i, l) in all.enumerated() { layers[i] = l } }
  open func layer(at index: Int) -> MTLRasterizationRateLayerDescriptor? { layers[index] }
  open func setLayer(_ layer: MTLRasterizationRateLayerDescriptor?, at index: Int) { layers[index] = layer }
  open func copy(with zone: NSZone? = nil) -> Any { let c = MTLRasterizationRateMapDescriptor(screenSize: screenSize, label: label); c.layers.all = layers.all.mapValues { $0.copy() as! MTLRasterizationRateLayerDescriptor }; return c }
}
public protocol MTLRasterizationRateMap: NSObjectProtocol, Sendable {
  var device: any MTLDevice { get }
  var label: String? { get }
  var layerCount: Int { get }
  var screenSize: MTLSize { get }
  var physicalGranularity: MTLSize { get }
  var parameterDataSizeAndAlign: MTLSizeAndAlign { get }
  func physicalSize(layer: Int) -> MTLSize
  func physicalCoordinates(screenCoordinates: MTLCoordinate2D, layer: Int) -> MTLCoordinate2D
  func screenCoordinates(physicalCoordinates: MTLCoordinate2D, layer: Int) -> MTLCoordinate2D
  func copyParameterData(buffer: any MTLBuffer, offset: Int)
}

open class MTLTileRenderPipelineColorAttachmentDescriptor: NSObject, NSCopying {
  open var pixelFormat: MTLPixelFormat = .invalid
  open func copy(with zone: NSZone? = nil) -> Any { let c = MTLTileRenderPipelineColorAttachmentDescriptor(); c.pixelFormat = pixelFormat; return c }
}
open class MTLTileRenderPipelineColorAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLTileRenderPipelineColorAttachmentDescriptor] = [:]
  open subscript(index: Int) -> MTLTileRenderPipelineColorAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 8, "MTLTileRenderPipelineColorAttachmentDescriptorArray has 8 places"); let d = MTLTileRenderPipelineColorAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = newValue?.copy() as? MTLTileRenderPipelineColorAttachmentDescriptor }
  }
}
open class MTLTileRenderPipelineDescriptor: NSObject, NSCopying {
  open var label: String?
  open var tileFunction: (any MTLFunction)!
  open var rasterSampleCount = 1
  public private(set) var colorAttachments = MTLTileRenderPipelineColorAttachmentDescriptorArray()
  public private(set) var tileBuffers = MTLPipelineBufferDescriptorArray()
  open var threadgroupSizeMatchesTileSize = false
  open var maxTotalThreadsPerThreadgroup = 0
  open var requiredThreadsPerThreadgroup = MTLSize(width: 0, height: 0, depth: 0)
  open var maxCallStackDepth = 1
  open var supportAddingBinaryFunctions = false
  open var binaryArchives: [any MTLBinaryArchive]?
  open var preloadedLibraries: [any MTLDynamicLibrary] = []
  open var linkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var shaderValidation: MTLShaderValidation = .default
  open func reset() { (MTLTileRenderPipelineDescriptor()).fill(self) }
  open func copy(with zone: NSZone? = nil) -> Any { let c = MTLTileRenderPipelineDescriptor(); fill(c); return c }
  private func fill(_ c: MTLTileRenderPipelineDescriptor) {
    c.label = label; c.tileFunction = tileFunction; c.rasterSampleCount = rasterSampleCount; c.threadgroupSizeMatchesTileSize = threadgroupSizeMatchesTileSize
    c.maxTotalThreadsPerThreadgroup = maxTotalThreadsPerThreadgroup; c.requiredThreadsPerThreadgroup = requiredThreadsPerThreadgroup; c.maxCallStackDepth = maxCallStackDepth
    c.supportAddingBinaryFunctions = supportAddingBinaryFunctions; c.binaryArchives = binaryArchives; c.preloadedLibraries = preloadedLibraries; c.shaderValidation = shaderValidation
    c.linkedFunctions = linkedFunctions?.copy() as? MTLLinkedFunctions; c.tileBuffers = tileBuffers.copied()
    c.colorAttachments = .init(); c.colorAttachments.all = colorAttachments.all.mapValues { $0.copy() as! MTLTileRenderPipelineColorAttachmentDescriptor }
  }
}

private let noTiles = MTLLibraryError(.unsupported, "This device has no tile shaders.")
extension MTLDevice {
  public func makeRenderPipelineState(tileDescriptor: MTLTileRenderPipelineDescriptor, options: MTLPipelineOption, reflection: UnsafeMutablePointer<MTLAutoreleasedRenderPipelineReflection?>?) throws -> any MTLRenderPipelineState { throw noTiles }
  @_disfavoredOverload public func makeRenderPipelineState(tileDescriptor: MTLTileRenderPipelineDescriptor, options: MTLPipelineOption, reflection: AutoreleasingUnsafeMutablePointer<MTLAutoreleasedRenderPipelineReflection?>?) throws -> any MTLRenderPipelineState { throw noTiles }
  public func makeRenderPipelineState(tileDescriptor: MTLTileRenderPipelineDescriptor, options: MTLPipelineOption) throws -> (any MTLRenderPipelineState, MTLRenderPipelineReflection?) { throw noTiles }
  public func makeRenderPipelineState(tileDescriptor: MTLTileRenderPipelineDescriptor, options: MTLPipelineOption, completionHandler: @escaping MTLNewRenderPipelineStateWithReflectionCompletionHandler) { DispatchQueue.global().async { completionHandler(nil, nil, noTiles) } }

  /// Code that passes on what it was given as an Objective-C pointer
  @_disfavoredOverload public func makeRenderPipelineState(descriptor: MTLRenderPipelineDescriptor, options: MTLPipelineOption, reflection: AutoreleasingUnsafeMutablePointer<MTLAutoreleasedRenderPipelineReflection?>?) throws -> any MTLRenderPipelineState {
    var r: MTLRenderPipelineReflection?; defer { reflection?.pointee = r }; return try makeRenderPipelineState(descriptor: descriptor, options: options, reflection: &r)
  }
  @_disfavoredOverload public func makeComputePipelineState(function: any MTLFunction, options: MTLPipelineOption, reflection: AutoreleasingUnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState {
    var r: MTLComputePipelineReflection?; defer { reflection?.pointee = r }; return try makeComputePipelineState(function: function, options: options, reflection: &r)
  }
  @_disfavoredOverload public func makeComputePipelineState(descriptor: MTLComputePipelineDescriptor, options: MTLPipelineOption, reflection: AutoreleasingUnsafeMutablePointer<MTLAutoreleasedComputePipelineReflection?>?) throws -> any MTLComputePipelineState {
    var r: MTLComputePipelineReflection?; defer { reflection?.pointee = r }; return try makeComputePipelineState(descriptor: descriptor, options: options, reflection: &r)
  }

  /// Nothing is sparse here, so no tile has a size.
  public var sparseTileSizeInBytes: Int { 0 }
  public func sparseTileSize(with textureType: MTLTextureType, pixelFormat: MTLPixelFormat, sampleCount: Int) -> MTLSize { MTLSize(width: 0, height: 0, depth: 0) }
  public func __getDefaultSamplePositions(_ positions: UnsafeMutablePointer<MTLSamplePosition>, count: Int) { for (i, p) in getDefaultSamplePositions(sampleCount: count).enumerated() { positions[i] = p } }
}

/// Without a tile pipeline there is nothing these could reach.
extension MTLRenderCommandEncoder {
  public func dispatchThreadsPerTile(_ threadsPerTile: MTLSize) {}
  public func setThreadgroupMemoryLength(_ length: Int, offset: Int, index: Int) {}
  public func setTileBuffer(_ buffer: (any MTLBuffer)?, offset: Int, index: Int) {}
  public func setTileBuffers(_ buffers: [(any MTLBuffer)?], offsets: [Int], range: Range<Int>) {}
  public func setTileBytes(_ bytes: UnsafeRawPointer, length: Int, index: Int) {}
  public func setTileBufferOffset(_ offset: Int, index: Int) {}
  public func setTileTexture(_ texture: (any MTLTexture)?, index: Int) {}
  public func setTileTextures(_ textures: [(any MTLTexture)?], range: Range<Int>) {}
  public func setTileSamplerState(_ sampler: (any MTLSamplerState)?, index: Int) {}
  public func setTileSamplerState(_ sampler: (any MTLSamplerState)?, lodMinClamp: Float, lodMaxClamp: Float, index: Int) {}
  public func setTileSamplerStates(_ samplers: [(any MTLSamplerState)?], range: Range<Int>) {}
  public func setTileSamplerStates(_ samplers: [(any MTLSamplerState)?], lodMinClamps: [Float], lodMaxClamps: [Float], range: Range<Int>) {}
}
