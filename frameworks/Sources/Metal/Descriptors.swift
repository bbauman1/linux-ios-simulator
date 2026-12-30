import Foundation

// What an app fills in to ask for textures, pipelines and render passes. Each copies what it holds, as Metal's do.
open class MTLTextureDescriptor: NSObject, NSCopying {
  open var textureType: MTLTextureType = .type2D
  open var pixelFormat: MTLPixelFormat = .rgba8Unorm
  open var width: Int = 1
  open var height: Int = 1
  open var depth: Int = 1
  open var mipmapLevelCount: Int = 1
  open var sampleCount: Int = 1
  open var arrayLength: Int = 1
  open var cpuCacheMode: MTLCPUCacheMode = .defaultCache
  open var storageMode: MTLStorageMode = .shared
  open var hazardTrackingMode: MTLHazardTrackingMode = .default
  open var allowGPUOptimizedContents: Bool = true
  open var usage: MTLTextureUsage = .shaderRead
  open var swizzle: MTLTextureSwizzleChannels = .init(red: .red, green: .green, blue: .blue, alpha: .alpha)
  open var compressionType: MTLTextureCompressionType = .lossless
  open var placementSparsePageSize: MTLSparsePageSize = .size16
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLTextureDescriptor) { c.textureType = textureType; c.pixelFormat = pixelFormat; c.width = width; c.height = height; c.depth = depth; c.mipmapLevelCount = mipmapLevelCount; c.sampleCount = sampleCount; c.arrayLength = arrayLength; c.cpuCacheMode = cpuCacheMode; c.storageMode = storageMode; c.hazardTrackingMode = hazardTrackingMode; c.allowGPUOptimizedContents = allowGPUOptimizedContents; c.usage = usage; c.swizzle = swizzle; c.compressionType = compressionType; c.placementSparsePageSize = placementSparsePageSize }
  open var resourceOptions: MTLResourceOptions {
    get { .init(rawValue: cpuCacheMode.rawValue | storageMode.rawValue << 4 | hazardTrackingMode.rawValue << 8) }
    set {
      cpuCacheMode = .init(rawValue: newValue.rawValue & 15) ?? .defaultCache; storageMode = .init(rawValue: newValue.rawValue >> 4 & 15) ?? .shared
      hazardTrackingMode = .init(rawValue: newValue.rawValue >> 8 & 3) ?? .default
    }
  }
  open class func texture2DDescriptor(pixelFormat: MTLPixelFormat, width: Int, height: Int, mipmapped: Bool) -> MTLTextureDescriptor {
    let d = MTLTextureDescriptor(); d.pixelFormat = pixelFormat; d.width = width; d.height = height
    if mipmapped { d.mipmapLevelCount = Int.bitWidth - max(width, height, 1).leadingZeroBitCount }
    return d
  }
  open class func textureCubeDescriptor(pixelFormat: MTLPixelFormat, size: Int, mipmapped: Bool) -> MTLTextureDescriptor {
    let d = texture2DDescriptor(pixelFormat: pixelFormat, width: size, height: size, mipmapped: mipmapped); d.textureType = .typeCube; return d
  }
  open class func textureBufferDescriptor(with pixelFormat: MTLPixelFormat, width: Int, resourceOptions: MTLResourceOptions = [], usage: MTLTextureUsage) -> MTLTextureDescriptor {
    let d = texture2DDescriptor(pixelFormat: pixelFormat, width: width, height: 1, mipmapped: false)
    d.textureType = .typeTextureBuffer; d.resourceOptions = resourceOptions; d.usage = usage; return d
  }
}
open class MTLTextureViewDescriptor: NSObject, NSCopying {
  open var pixelFormat: MTLPixelFormat = .invalid
  open var textureType: MTLTextureType = .type2D
  open var levelRange: Range<Int> = 0..<1
  open var sliceRange: Range<Int> = 0..<1
  open var swizzle: MTLTextureSwizzleChannels = .init(red: .red, green: .green, blue: .blue, alpha: .alpha)
  open var minLOD: Float = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLTextureViewDescriptor) { c.pixelFormat = pixelFormat; c.textureType = textureType; c.levelRange = levelRange; c.sliceRange = sliceRange; c.swizzle = swizzle; c.minLOD = minLOD }
}
open class MTLSamplerDescriptor: NSObject, NSCopying {
  open var label: String? = nil
  open var normalizedCoordinates: Bool = true
  open var rAddressMode: MTLSamplerAddressMode = .clampToEdge
  open var sAddressMode: MTLSamplerAddressMode = .clampToEdge
  open var tAddressMode: MTLSamplerAddressMode = .clampToEdge
  open var borderColor: MTLSamplerBorderColor = .transparentBlack
  open var minFilter: MTLSamplerMinMagFilter = .nearest
  open var magFilter: MTLSamplerMinMagFilter = .nearest
  open var mipFilter: MTLSamplerMipFilter = .notMipmapped
  open var lodMinClamp: Float = 0
  open var lodMaxClamp: Float = .greatestFiniteMagnitude
  open var lodAverage: Bool = false
  open var lodBias: Float = 0
  open var maxAnisotropy: Int = 1
  open var compareFunction: MTLCompareFunction = .never
  open var reductionMode: MTLSamplerReductionMode = .weightedAverage
  open var supportArgumentBuffers: Bool = false
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLSamplerDescriptor) { c.label = label; c.normalizedCoordinates = normalizedCoordinates; c.rAddressMode = rAddressMode; c.sAddressMode = sAddressMode; c.tAddressMode = tAddressMode; c.borderColor = borderColor; c.minFilter = minFilter; c.magFilter = magFilter; c.mipFilter = mipFilter; c.lodMinClamp = lodMinClamp; c.lodMaxClamp = lodMaxClamp; c.lodAverage = lodAverage; c.lodBias = lodBias; c.maxAnisotropy = maxAnisotropy; c.compareFunction = compareFunction; c.reductionMode = reductionMode; c.supportArgumentBuffers = supportArgumentBuffers }
}
open class MTLStencilDescriptor: NSObject, NSCopying {
  open var stencilFailureOperation: MTLStencilOperation = .keep
  open var depthFailureOperation: MTLStencilOperation = .keep
  open var depthStencilPassOperation: MTLStencilOperation = .keep
  open var stencilCompareFunction: MTLCompareFunction = .always
  open var readMask: UInt32 = .max
  open var writeMask: UInt32 = .max
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLStencilDescriptor) { c.stencilFailureOperation = stencilFailureOperation; c.depthFailureOperation = depthFailureOperation; c.depthStencilPassOperation = depthStencilPassOperation; c.stencilCompareFunction = stencilCompareFunction; c.readMask = readMask; c.writeMask = writeMask }
}
open class MTLDepthStencilDescriptor: NSObject, NSCopying {
  open var label: String? = nil
  open var depthCompareFunction: MTLCompareFunction = .always
  open var isDepthWriteEnabled: Bool = false
  open var backFaceStencil: MTLStencilDescriptor! = MTLStencilDescriptor()
  open var frontFaceStencil: MTLStencilDescriptor! = MTLStencilDescriptor()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLDepthStencilDescriptor) { c.label = label; c.depthCompareFunction = depthCompareFunction; c.isDepthWriteEnabled = isDepthWriteEnabled; c.backFaceStencil = backFaceStencil?.copy() as? MTLStencilDescriptor; c.frontFaceStencil = frontFaceStencil?.copy() as? MTLStencilDescriptor }
}
open class MTLVertexAttributeDescriptor: NSObject, NSCopying {
  open var format: MTLVertexFormat = .invalid
  open var offset: Int = 0
  open var bufferIndex: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLVertexAttributeDescriptor) { c.format = format; c.offset = offset; c.bufferIndex = bufferIndex }
}
open class MTLAttributeDescriptor: NSObject, NSCopying {
  open var format: MTLAttributeFormat = .invalid
  open var offset: Int = 0
  open var bufferIndex: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLAttributeDescriptor) { c.format = format; c.offset = offset; c.bufferIndex = bufferIndex }
}
open class MTLVertexBufferLayoutDescriptor: NSObject, NSCopying {
  open var stepFunction: MTLVertexStepFunction = .perVertex
  open var stepRate: Int = 1
  open var stride: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLVertexBufferLayoutDescriptor) { c.stepFunction = stepFunction; c.stepRate = stepRate; c.stride = stride }
}
open class MTLBufferLayoutDescriptor: NSObject, NSCopying {
  open var stepFunction: MTLStepFunction = .perVertex
  open var stepRate: Int = 1
  open var stride: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLBufferLayoutDescriptor) { c.stepFunction = stepFunction; c.stepRate = stepRate; c.stride = stride }
}
open class MTLVertexAttributeDescriptorArray: NSObject {
  var all: [Int: MTLVertexAttributeDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLVertexAttributeDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 31, "MTLVertexAttributeDescriptorArray has 31 places"); let d = MTLVertexAttributeDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLVertexAttributeDescriptor) }
  }
  func copied() -> MTLVertexAttributeDescriptorArray { let c = MTLVertexAttributeDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLVertexAttributeDescriptor }; return c }
}
open class MTLAttributeDescriptorArray: NSObject {
  var all: [Int: MTLAttributeDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLAttributeDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 31, "MTLAttributeDescriptorArray has 31 places"); let d = MTLAttributeDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLAttributeDescriptor) }
  }
  func copied() -> MTLAttributeDescriptorArray { let c = MTLAttributeDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLAttributeDescriptor }; return c }
}
open class MTLVertexBufferLayoutDescriptorArray: NSObject {
  var all: [Int: MTLVertexBufferLayoutDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLVertexBufferLayoutDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 31, "MTLVertexBufferLayoutDescriptorArray has 31 places"); let d = MTLVertexBufferLayoutDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLVertexBufferLayoutDescriptor) }
  }
  func copied() -> MTLVertexBufferLayoutDescriptorArray { let c = MTLVertexBufferLayoutDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLVertexBufferLayoutDescriptor }; return c }
}
open class MTLBufferLayoutDescriptorArray: NSObject {
  var all: [Int: MTLBufferLayoutDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLBufferLayoutDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 31, "MTLBufferLayoutDescriptorArray has 31 places"); let d = MTLBufferLayoutDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLBufferLayoutDescriptor) }
  }
  func copied() -> MTLBufferLayoutDescriptorArray { let c = MTLBufferLayoutDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLBufferLayoutDescriptor }; return c }
}
open class MTLVertexDescriptor: NSObject, NSCopying {
  public private(set) var attributes = MTLVertexAttributeDescriptorArray()
  public private(set) var layouts = MTLVertexBufferLayoutDescriptorArray()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLVertexDescriptor) { c.attributes = attributes.copied(); c.layouts = layouts.copied() }
  open func reset() { (MTLVertexDescriptor().copy() as! MTLVertexDescriptor).take(self) }
}
open class MTLStageInputOutputDescriptor: NSObject, NSCopying {
  public private(set) var attributes = MTLAttributeDescriptorArray()
  public private(set) var layouts = MTLBufferLayoutDescriptorArray()
  open var indexBufferIndex: Int = 0
  open var indexType: MTLIndexType = .uint16
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLStageInputOutputDescriptor) { c.indexBufferIndex = indexBufferIndex; c.indexType = indexType; c.attributes = attributes.copied(); c.layouts = layouts.copied() }
  open func reset() { (MTLStageInputOutputDescriptor().copy() as! MTLStageInputOutputDescriptor).take(self) }
}
open class MTLPipelineBufferDescriptor: NSObject, NSCopying {
  open var mutability: MTLMutability = .default
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLPipelineBufferDescriptor) { c.mutability = mutability }
}
open class MTLPipelineBufferDescriptorArray: NSObject {
  var all: [Int: MTLPipelineBufferDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLPipelineBufferDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 31, "MTLPipelineBufferDescriptorArray has 31 places"); let d = MTLPipelineBufferDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLPipelineBufferDescriptor) }
  }
  func copied() -> MTLPipelineBufferDescriptorArray { let c = MTLPipelineBufferDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLPipelineBufferDescriptor }; return c }
}
open class MTLRenderPipelineColorAttachmentDescriptor: NSObject, NSCopying {
  open var pixelFormat: MTLPixelFormat = .invalid
  open var writeMask: MTLColorWriteMask = .all
  open var isBlendingEnabled: Bool = false
  open var alphaBlendOperation: MTLBlendOperation = .add
  open var rgbBlendOperation: MTLBlendOperation = .add
  open var destinationAlphaBlendFactor: MTLBlendFactor = .zero
  open var destinationRGBBlendFactor: MTLBlendFactor = .zero
  open var sourceAlphaBlendFactor: MTLBlendFactor = .one
  open var sourceRGBBlendFactor: MTLBlendFactor = .one
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLRenderPipelineColorAttachmentDescriptor) { c.pixelFormat = pixelFormat; c.writeMask = writeMask; c.isBlendingEnabled = isBlendingEnabled; c.alphaBlendOperation = alphaBlendOperation; c.rgbBlendOperation = rgbBlendOperation; c.destinationAlphaBlendFactor = destinationAlphaBlendFactor; c.destinationRGBBlendFactor = destinationRGBBlendFactor; c.sourceAlphaBlendFactor = sourceAlphaBlendFactor; c.sourceRGBBlendFactor = sourceRGBBlendFactor }
}
open class MTLRenderPipelineColorAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLRenderPipelineColorAttachmentDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLRenderPipelineColorAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 8, "MTLRenderPipelineColorAttachmentDescriptorArray has 8 places"); let d = MTLRenderPipelineColorAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLRenderPipelineColorAttachmentDescriptor) }
  }
  func copied() -> MTLRenderPipelineColorAttachmentDescriptorArray { let c = MTLRenderPipelineColorAttachmentDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLRenderPipelineColorAttachmentDescriptor }; return c }
}
open class MTLLinkedFunctions: NSObject, NSCopying {
  open var functions: [any MTLFunction]? = nil
  open var binaryFunctions: [any MTLFunction]? = nil
  open var groups: [String: [any MTLFunction]]? = nil
  open var privateFunctions: [any MTLFunction]? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLLinkedFunctions) { c.functions = functions; c.binaryFunctions = binaryFunctions; c.groups = groups; c.privateFunctions = privateFunctions }
}
open class MTLRenderPipelineDescriptor: NSObject, NSCopying {
  public private(set) var colorAttachments = MTLRenderPipelineColorAttachmentDescriptorArray()
  public private(set) var vertexBuffers = MTLPipelineBufferDescriptorArray()
  public private(set) var fragmentBuffers = MTLPipelineBufferDescriptorArray()
  open var label: String? = nil
  open var vertexFunction: (any MTLFunction)? = nil
  open var fragmentFunction: (any MTLFunction)? = nil
  open var vertexDescriptor: MTLVertexDescriptor? = nil
  open var depthAttachmentPixelFormat: MTLPixelFormat = .invalid
  open var stencilAttachmentPixelFormat: MTLPixelFormat = .invalid
  open var isAlphaToCoverageEnabled: Bool = false
  open var isAlphaToOneEnabled: Bool = false
  open var isRasterizationEnabled: Bool = true
  open var inputPrimitiveTopology: MTLPrimitiveTopologyClass = .unspecified
  open var rasterSampleCount: Int = 1
  open var maxVertexCallStackDepth: Int = 1
  open var maxFragmentCallStackDepth: Int = 1
  open var maxTessellationFactor: Int = 16
  open var isTessellationFactorScaleEnabled: Bool = false
  open var tessellationFactorFormat: MTLTessellationFactorFormat = .half
  open var tessellationControlPointIndexType: MTLTessellationControlPointIndexType = .none
  open var tessellationFactorStepFunction: MTLTessellationFactorStepFunction = .constant
  open var tessellationOutputWindingOrder: MTLWinding = .clockwise
  open var tessellationPartitionMode: MTLTessellationPartitionMode = .pow2
  open var supportIndirectCommandBuffers: Bool = false
  open var maxVertexAmplificationCount: Int = 1
  open var supportAddingVertexBinaryFunctions: Bool = false
  open var supportAddingFragmentBinaryFunctions: Bool = false
  open var binaryArchives: [any MTLBinaryArchive]? = nil
  open var vertexPreloadedLibraries: [any MTLDynamicLibrary] = []
  open var fragmentPreloadedLibraries: [any MTLDynamicLibrary] = []
  open var vertexLinkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var fragmentLinkedFunctions: MTLLinkedFunctions! = MTLLinkedFunctions()
  open var shaderValidation: MTLShaderValidation = .default
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLRenderPipelineDescriptor) { c.label = label; c.vertexFunction = vertexFunction; c.fragmentFunction = fragmentFunction; c.vertexDescriptor = vertexDescriptor?.copy() as? MTLVertexDescriptor; c.depthAttachmentPixelFormat = depthAttachmentPixelFormat; c.stencilAttachmentPixelFormat = stencilAttachmentPixelFormat; c.isAlphaToCoverageEnabled = isAlphaToCoverageEnabled; c.isAlphaToOneEnabled = isAlphaToOneEnabled; c.isRasterizationEnabled = isRasterizationEnabled; c.inputPrimitiveTopology = inputPrimitiveTopology; c.rasterSampleCount = rasterSampleCount; c.maxVertexCallStackDepth = maxVertexCallStackDepth; c.maxFragmentCallStackDepth = maxFragmentCallStackDepth; c.maxTessellationFactor = maxTessellationFactor; c.isTessellationFactorScaleEnabled = isTessellationFactorScaleEnabled; c.tessellationFactorFormat = tessellationFactorFormat; c.tessellationControlPointIndexType = tessellationControlPointIndexType; c.tessellationFactorStepFunction = tessellationFactorStepFunction; c.tessellationOutputWindingOrder = tessellationOutputWindingOrder; c.tessellationPartitionMode = tessellationPartitionMode; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers; c.maxVertexAmplificationCount = maxVertexAmplificationCount; c.supportAddingVertexBinaryFunctions = supportAddingVertexBinaryFunctions; c.supportAddingFragmentBinaryFunctions = supportAddingFragmentBinaryFunctions; c.binaryArchives = binaryArchives; c.vertexPreloadedLibraries = vertexPreloadedLibraries; c.fragmentPreloadedLibraries = fragmentPreloadedLibraries; c.vertexLinkedFunctions = vertexLinkedFunctions?.copy() as? MTLLinkedFunctions; c.fragmentLinkedFunctions = fragmentLinkedFunctions?.copy() as? MTLLinkedFunctions; c.shaderValidation = shaderValidation; c.colorAttachments = colorAttachments.copied(); c.vertexBuffers = vertexBuffers.copied(); c.fragmentBuffers = fragmentBuffers.copied() }
  open var sampleCount: Int { get { rasterSampleCount } set { rasterSampleCount = newValue } }
  open func reset() { (MTLRenderPipelineDescriptor().copy() as! MTLRenderPipelineDescriptor).take(self) }
}
open class MTLComputePipelineDescriptor: NSObject, NSCopying {
  open var contentionRelief: MTLContentionRelief = .none
  open var forwardProgressUsage: MTLForwardProgressUsage = .automatic
  open var optimizeForPersistentKernel: Bool = false
  public private(set) var buffers = MTLPipelineBufferDescriptorArray()
  open var label: String? = nil
  open var computeFunction: (any MTLFunction)? = nil
  open var threadGroupSizeIsMultipleOfThreadExecutionWidth: Bool = false
  open var maxTotalThreadsPerThreadgroup: Int = 0
  open var requiredThreadsPerThreadgroup: MTLSize = .init()
  open var maxCallStackDepth: Int = 1
  open var stageInputDescriptor: MTLStageInputOutputDescriptor? = nil
  open var supportIndirectCommandBuffers: Bool = false
  open var shaderValidation: MTLShaderValidation = .default
  open var preloadedLibraries: [any MTLDynamicLibrary] = []
  open var linkedFunctions: MTLLinkedFunctions? = MTLLinkedFunctions()
  open var supportAddingBinaryFunctions: Bool = false
  open var binaryArchives: [any MTLBinaryArchive]? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLComputePipelineDescriptor) { c.label = label; c.computeFunction = computeFunction; c.threadGroupSizeIsMultipleOfThreadExecutionWidth = threadGroupSizeIsMultipleOfThreadExecutionWidth; c.maxTotalThreadsPerThreadgroup = maxTotalThreadsPerThreadgroup; c.requiredThreadsPerThreadgroup = requiredThreadsPerThreadgroup; c.maxCallStackDepth = maxCallStackDepth; c.stageInputDescriptor = stageInputDescriptor?.copy() as? MTLStageInputOutputDescriptor; c.supportIndirectCommandBuffers = supportIndirectCommandBuffers; c.shaderValidation = shaderValidation; c.preloadedLibraries = preloadedLibraries; c.linkedFunctions = linkedFunctions?.copy() as? MTLLinkedFunctions; c.supportAddingBinaryFunctions = supportAddingBinaryFunctions; c.binaryArchives = binaryArchives; c.buffers = buffers.copied() }
  open func reset() { (MTLComputePipelineDescriptor().copy() as! MTLComputePipelineDescriptor).take(self) }
}
open class MTLRenderPassAttachmentDescriptor: NSObject, NSCopying {
  open var texture: (any MTLTexture)? = nil
  open var level: Int = 0
  open var slice: Int = 0
  open var depthPlane: Int = 0
  open var resolveTexture: (any MTLTexture)? = nil
  open var resolveLevel: Int = 0
  open var resolveSlice: Int = 0
  open var resolveDepthPlane: Int = 0
  open var loadAction: MTLLoadAction = .dontCare
  open var storeAction: MTLStoreAction = .dontCare
  open var storeActionOptions: MTLStoreActionOptions = []
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLRenderPassAttachmentDescriptor) { c.texture = texture; c.level = level; c.slice = slice; c.depthPlane = depthPlane; c.resolveTexture = resolveTexture; c.resolveLevel = resolveLevel; c.resolveSlice = resolveSlice; c.resolveDepthPlane = resolveDepthPlane; c.loadAction = loadAction; c.storeAction = storeAction; c.storeActionOptions = storeActionOptions }
}
open class MTLRenderPassColorAttachmentDescriptor: MTLRenderPassAttachmentDescriptor {
  open var clearColor: MTLClearColor = .init(red: 0, green: 0, blue: 0, alpha: 1)
  public required init() { super.init(); storeAction = .store }
  override func fill(_ c: MTLRenderPassAttachmentDescriptor) { super.fill(c); let c = c as! MTLRenderPassColorAttachmentDescriptor; c.clearColor = clearColor }
}
open class MTLRenderPassDepthAttachmentDescriptor: MTLRenderPassAttachmentDescriptor {
  open var clearDepth: Double = 1
  open var depthResolveFilter: MTLMultisampleDepthResolveFilter = .sample0
  public required init() { super.init(); loadAction = .clear }
  override func fill(_ c: MTLRenderPassAttachmentDescriptor) { super.fill(c); let c = c as! MTLRenderPassDepthAttachmentDescriptor; c.clearDepth = clearDepth; c.depthResolveFilter = depthResolveFilter }
}
open class MTLRenderPassStencilAttachmentDescriptor: MTLRenderPassAttachmentDescriptor {
  open var clearStencil: UInt32 = 0
  open var stencilResolveFilter: MTLMultisampleStencilResolveFilter = .sample0
  public required init() { super.init(); loadAction = .clear }
  override func fill(_ c: MTLRenderPassAttachmentDescriptor) { super.fill(c); let c = c as! MTLRenderPassStencilAttachmentDescriptor; c.clearStencil = clearStencil; c.stencilResolveFilter = stencilResolveFilter }
}
open class MTLRenderPassColorAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLRenderPassColorAttachmentDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLRenderPassColorAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 8, "MTLRenderPassColorAttachmentDescriptorArray has 8 places"); let d = MTLRenderPassColorAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLRenderPassColorAttachmentDescriptor) }
  }
  func copied() -> MTLRenderPassColorAttachmentDescriptorArray { let c = MTLRenderPassColorAttachmentDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLRenderPassColorAttachmentDescriptor }; return c }
}
open class MTLRenderPassSampleBufferAttachmentDescriptor: NSObject, NSCopying {
  open var sampleBuffer: (any MTLCounterSampleBuffer)? = nil
  open var startOfVertexSampleIndex: Int = MTLCounterDontSample
  open var endOfVertexSampleIndex: Int = MTLCounterDontSample
  open var startOfFragmentSampleIndex: Int = MTLCounterDontSample
  open var endOfFragmentSampleIndex: Int = MTLCounterDontSample
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLRenderPassSampleBufferAttachmentDescriptor) { c.sampleBuffer = sampleBuffer; c.startOfVertexSampleIndex = startOfVertexSampleIndex; c.endOfVertexSampleIndex = endOfVertexSampleIndex; c.startOfFragmentSampleIndex = startOfFragmentSampleIndex; c.endOfFragmentSampleIndex = endOfFragmentSampleIndex }
}
open class MTLRenderPassSampleBufferAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLRenderPassSampleBufferAttachmentDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLRenderPassSampleBufferAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 4, "MTLRenderPassSampleBufferAttachmentDescriptorArray has 4 places"); let d = MTLRenderPassSampleBufferAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLRenderPassSampleBufferAttachmentDescriptor) }
  }
  func copied() -> MTLRenderPassSampleBufferAttachmentDescriptorArray { let c = MTLRenderPassSampleBufferAttachmentDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLRenderPassSampleBufferAttachmentDescriptor }; return c }
}
open class MTLComputePassSampleBufferAttachmentDescriptor: NSObject, NSCopying {
  open var sampleBuffer: (any MTLCounterSampleBuffer)? = nil
  open var startOfEncoderSampleIndex: Int = MTLCounterDontSample
  open var endOfEncoderSampleIndex: Int = MTLCounterDontSample
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLComputePassSampleBufferAttachmentDescriptor) { c.sampleBuffer = sampleBuffer; c.startOfEncoderSampleIndex = startOfEncoderSampleIndex; c.endOfEncoderSampleIndex = endOfEncoderSampleIndex }
}
open class MTLComputePassSampleBufferAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLComputePassSampleBufferAttachmentDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLComputePassSampleBufferAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 4, "MTLComputePassSampleBufferAttachmentDescriptorArray has 4 places"); let d = MTLComputePassSampleBufferAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLComputePassSampleBufferAttachmentDescriptor) }
  }
  func copied() -> MTLComputePassSampleBufferAttachmentDescriptorArray { let c = MTLComputePassSampleBufferAttachmentDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLComputePassSampleBufferAttachmentDescriptor }; return c }
}
open class MTLBlitPassSampleBufferAttachmentDescriptor: NSObject, NSCopying {
  open var sampleBuffer: (any MTLCounterSampleBuffer)? = nil
  open var startOfEncoderSampleIndex: Int = MTLCounterDontSample
  open var endOfEncoderSampleIndex: Int = MTLCounterDontSample
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLBlitPassSampleBufferAttachmentDescriptor) { c.sampleBuffer = sampleBuffer; c.startOfEncoderSampleIndex = startOfEncoderSampleIndex; c.endOfEncoderSampleIndex = endOfEncoderSampleIndex }
}
open class MTLBlitPassSampleBufferAttachmentDescriptorArray: NSObject {
  var all: [Int: MTLBlitPassSampleBufferAttachmentDescriptor] = [:]
  public override init() { super.init() }
  open subscript(index: Int) -> MTLBlitPassSampleBufferAttachmentDescriptor! {
    get { if let d = all[index] { return d }; precondition(index >= 0 && index < 4, "MTLBlitPassSampleBufferAttachmentDescriptorArray has 4 places"); let d = MTLBlitPassSampleBufferAttachmentDescriptor(); all[index] = d; return d }
    set { all[index] = (newValue?.copy() as? MTLBlitPassSampleBufferAttachmentDescriptor) }
  }
  func copied() -> MTLBlitPassSampleBufferAttachmentDescriptorArray { let c = MTLBlitPassSampleBufferAttachmentDescriptorArray(); c.all = all.mapValues { $0.copy() as! MTLBlitPassSampleBufferAttachmentDescriptor }; return c }
}
open class MTLRenderPassDescriptor: NSObject, NSCopying {
  public private(set) var colorAttachments = MTLRenderPassColorAttachmentDescriptorArray()
  public private(set) var sampleBufferAttachments = MTLRenderPassSampleBufferAttachmentDescriptorArray()
  open var depthAttachment: MTLRenderPassDepthAttachmentDescriptor! = MTLRenderPassDepthAttachmentDescriptor()
  open var stencilAttachment: MTLRenderPassStencilAttachmentDescriptor! = MTLRenderPassStencilAttachmentDescriptor()
  open var visibilityResultBuffer: (any MTLBuffer)? = nil
  open var visibilityResultType: MTLVisibilityResultType = .reset
  open var renderTargetArrayLength: Int = 0
  open var renderTargetWidth: Int = 0
  open var renderTargetHeight: Int = 0
  open var imageblockSampleLength: Int = 0
  open var threadgroupMemoryLength: Int = 0
  open var tileWidth: Int = 0
  open var tileHeight: Int = 0
  open var defaultRasterSampleCount: Int = 0
  open var rasterizationRateMap: (any MTLRasterizationRateMap)? = nil
  open var supportColorAttachmentMapping: Bool = false
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLRenderPassDescriptor) { c.supportColorAttachmentMapping = supportColorAttachmentMapping; c.depthAttachment = depthAttachment?.copy() as? MTLRenderPassDepthAttachmentDescriptor; c.stencilAttachment = stencilAttachment?.copy() as? MTLRenderPassStencilAttachmentDescriptor; c.visibilityResultBuffer = visibilityResultBuffer; c.visibilityResultType = visibilityResultType; c.renderTargetArrayLength = renderTargetArrayLength; c.renderTargetWidth = renderTargetWidth; c.renderTargetHeight = renderTargetHeight; c.imageblockSampleLength = imageblockSampleLength; c.threadgroupMemoryLength = threadgroupMemoryLength; c.tileWidth = tileWidth; c.tileHeight = tileHeight; c.defaultRasterSampleCount = defaultRasterSampleCount; c.rasterizationRateMap = rasterizationRateMap; c.colorAttachments = colorAttachments.copied(); c.sampleBufferAttachments = sampleBufferAttachments.copied() }
  private var positions: [MTLSamplePosition] = []
  open func setSamplePositions(_ positions: [MTLSamplePosition]) { self.positions = positions }
  open func getSamplePositions() -> [MTLSamplePosition] { positions }
}
open class MTLComputePassDescriptor: NSObject, NSCopying {
  public private(set) var sampleBufferAttachments = MTLComputePassSampleBufferAttachmentDescriptorArray()
  open var dispatchType: MTLDispatchType = .serial
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLComputePassDescriptor) { c.dispatchType = dispatchType; c.sampleBufferAttachments = sampleBufferAttachments.copied() }
}
open class MTLBlitPassDescriptor: NSObject, NSCopying {
  public private(set) var sampleBufferAttachments = MTLBlitPassSampleBufferAttachmentDescriptorArray()
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); take(c); return c }
  private func take(_ c: MTLBlitPassDescriptor) { c.sampleBufferAttachments = sampleBufferAttachments.copied() }
}
open class MTLHeapDescriptor: NSObject, NSCopying {
  open var type: MTLHeapType = .automatic
  open var storageMode: MTLStorageMode = .private
  open var cpuCacheMode: MTLCPUCacheMode = .defaultCache
  open var hazardTrackingMode: MTLHazardTrackingMode = .default
  open var size: Int = 0
  open var sparsePageSize: MTLSparsePageSize = .size16
  open var maxCompatiblePlacementSparsePageSize: MTLSparsePageSize = .size16
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLHeapDescriptor) { c.maxCompatiblePlacementSparsePageSize = maxCompatiblePlacementSparsePageSize; c.type = type; c.storageMode = storageMode; c.cpuCacheMode = cpuCacheMode; c.hazardTrackingMode = hazardTrackingMode; c.size = size; c.sparsePageSize = sparsePageSize }
  open var resourceOptions: MTLResourceOptions {
    get { .init(rawValue: cpuCacheMode.rawValue | storageMode.rawValue << 4 | hazardTrackingMode.rawValue << 8) }
    set {
      cpuCacheMode = .init(rawValue: newValue.rawValue & 15) ?? .defaultCache; storageMode = .init(rawValue: newValue.rawValue >> 4 & 15) ?? .shared
      hazardTrackingMode = .init(rawValue: newValue.rawValue >> 8 & 3) ?? .default
    }
  }
}
open class MTLCompileOptions: NSObject, NSCopying {
  open var preprocessorMacros: [String: NSObject]? = nil
  open var fastMathEnabled: Bool = true
  open var mathMode: MTLMathMode = .fast
  open var mathFloatingPointFunctions: MTLMathFloatingPointFunctions = .fast
  open var languageVersion: MTLLanguageVersion = .version3_2
  open var libraryType: MTLLibraryType = .executable
  open var installName: String? = nil
  open var libraries: [any MTLDynamicLibrary]? = nil
  open var preserveInvariance: Bool = false
  open var optimizationLevel: MTLLibraryOptimizationLevel = .default
  open var compileSymbolVisibility: MTLCompileSymbolVisibility = .default
  open var allowReferencingUndefinedSymbols: Bool = false
  open var maxTotalThreadsPerThreadgroup: Int = 0
  open var requiredThreadsPerThreadgroup: MTLSize = .init()
  open var enableLogging: Bool = false
  open var floatingPointConversionRoundingMode: MTLFloatingPointConversionRoundingMode = .toNearestEven
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLCompileOptions) { c.floatingPointConversionRoundingMode = floatingPointConversionRoundingMode; c.preprocessorMacros = preprocessorMacros; c.fastMathEnabled = fastMathEnabled; c.mathMode = mathMode; c.mathFloatingPointFunctions = mathFloatingPointFunctions; c.languageVersion = languageVersion; c.libraryType = libraryType; c.installName = installName; c.libraries = libraries; c.preserveInvariance = preserveInvariance; c.optimizationLevel = optimizationLevel; c.compileSymbolVisibility = compileSymbolVisibility; c.allowReferencingUndefinedSymbols = allowReferencingUndefinedSymbols; c.maxTotalThreadsPerThreadgroup = maxTotalThreadsPerThreadgroup; c.requiredThreadsPerThreadgroup = requiredThreadsPerThreadgroup; c.enableLogging = enableLogging }
}
open class MTLFunctionDescriptor: NSObject, NSCopying {
  open var name: String? = nil
  open var specializedName: String? = nil
  open var constantValues: MTLFunctionConstantValues? = nil
  open var options: MTLFunctionOptions = []
  open var binaryArchives: [any MTLBinaryArchive]? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLFunctionDescriptor) { c.name = name; c.specializedName = specializedName; c.constantValues = constantValues?.copy() as? MTLFunctionConstantValues; c.options = options; c.binaryArchives = binaryArchives }
  open class func functionDescriptor() -> Self { Self() }
}
open class MTLArgumentDescriptor: NSObject, NSCopying {
  open var dataType: MTLDataType = .none
  open var index: Int = 0
  open var arrayLength: Int = 0
  open var access: MTLBindingAccess = .readOnly
  open var textureType: MTLTextureType = .type1D
  open var constantBlockAlignment: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLArgumentDescriptor) { c.dataType = dataType; c.index = index; c.arrayLength = arrayLength; c.access = access; c.textureType = textureType; c.constantBlockAlignment = constantBlockAlignment }
  open class func argumentDescriptor() -> MTLArgumentDescriptor { MTLArgumentDescriptor() }
}
open class MTLIndirectCommandBufferDescriptor: NSObject, NSCopying {
  open var commandTypes: MTLIndirectCommandType = []
  open var inheritPipelineState: Bool = true
  open var inheritBuffers: Bool = true
  open var inheritDepthStencilState: Bool = true
  open var inheritDepthBias: Bool = true
  open var inheritDepthClipMode: Bool = true
  open var inheritCullMode: Bool = true
  open var inheritFrontFacingWinding: Bool = true
  open var inheritTriangleFillMode: Bool = true
  open var maxVertexBufferBindCount: Int = 31
  open var maxFragmentBufferBindCount: Int = 31
  open var maxKernelBufferBindCount: Int = 31
  open var maxKernelThreadgroupMemoryBindCount: Int = 0
  open var supportRayTracing: Bool = false
  open var supportDynamicAttributeStride: Bool = false
  open var maxObjectBufferBindCount: Int = 0
  open var maxMeshBufferBindCount: Int = 0
  open var maxObjectThreadgroupMemoryBindCount: Int = 0
  open var supportColorAttachmentMapping: Bool = false
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLIndirectCommandBufferDescriptor) { c.maxObjectBufferBindCount = maxObjectBufferBindCount; c.maxMeshBufferBindCount = maxMeshBufferBindCount; c.maxObjectThreadgroupMemoryBindCount = maxObjectThreadgroupMemoryBindCount; c.supportColorAttachmentMapping = supportColorAttachmentMapping; c.commandTypes = commandTypes; c.inheritPipelineState = inheritPipelineState; c.inheritBuffers = inheritBuffers; c.inheritDepthStencilState = inheritDepthStencilState; c.inheritDepthBias = inheritDepthBias; c.inheritDepthClipMode = inheritDepthClipMode; c.inheritCullMode = inheritCullMode; c.inheritFrontFacingWinding = inheritFrontFacingWinding; c.inheritTriangleFillMode = inheritTriangleFillMode; c.maxVertexBufferBindCount = maxVertexBufferBindCount; c.maxFragmentBufferBindCount = maxFragmentBufferBindCount; c.maxKernelBufferBindCount = maxKernelBufferBindCount; c.maxKernelThreadgroupMemoryBindCount = maxKernelThreadgroupMemoryBindCount; c.supportRayTracing = supportRayTracing; c.supportDynamicAttributeStride = supportDynamicAttributeStride }
}
open class MTLBinaryArchiveDescriptor: NSObject, NSCopying {
  open var url: URL? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLBinaryArchiveDescriptor) { c.url = url }
}
open class MTLCommandBufferDescriptor: NSObject, NSCopying {
  open var retainedReferences: Bool = true
  open var errorOptions: MTLCommandBufferErrorOption = []
  open var logState: (any MTLLogState)? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLCommandBufferDescriptor) { c.retainedReferences = retainedReferences; c.errorOptions = errorOptions; c.logState = logState }
}
open class MTLCommandQueueDescriptor: NSObject, NSCopying {
  open var maxCommandBufferCount: Int = 64
  open var logState: (any MTLLogState)? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLCommandQueueDescriptor) { c.maxCommandBufferCount = maxCommandBufferCount; c.logState = logState }
}
open class MTLResidencySetDescriptor: NSObject, NSCopying {
  open var label: String? = nil
  open var initialCapacity: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLResidencySetDescriptor) { c.label = label; c.initialCapacity = initialCapacity }
}
open class MTLLogStateDescriptor: NSObject, NSCopying {
  open var level: MTLLogLevel = .undefined
  open var bufferSize: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLLogStateDescriptor) { c.level = level; c.bufferSize = bufferSize }
}
open class MTLCaptureDescriptor: NSObject, NSCopying {
  open var captureObject: Any? = nil
  open var destination: MTLCaptureDestination = .developerTools
  open var outputURL: URL? = nil
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLCaptureDescriptor) { c.captureObject = captureObject; c.destination = destination; c.outputURL = outputURL }
}
open class MTLCounterSampleBufferDescriptor: NSObject, NSCopying {
  open var counterSet: (any MTLCounterSet)? = nil
  open var label: String = ""
  open var storageMode: MTLStorageMode = .shared
  open var sampleCount: Int = 0
  public required override init() { super.init() }
  open func copy(with zone: NSZone? = nil) -> Any { let c = Self(); fill(c); return c }
  func fill(_ c: MTLCounterSampleBufferDescriptor) { c.counterSet = counterSet; c.label = label; c.storageMode = storageMode; c.sampleCount = sampleCount }
}
public var MTLCounterDontSample: Int { -1 }
public var MTLCounterErrorValue: UInt64 { .max }
