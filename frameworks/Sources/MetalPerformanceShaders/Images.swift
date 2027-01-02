import Foundation
import Metal

// Pictures with any number of channels, which networks work on. Four channels share a slice of a texture array.

public enum MPSImageFeatureChannelFormat: UInt, Sendable {
  case none = 0, unorm8 = 1, unorm16 = 2, float16 = 3, float32 = 4, count = 6
  var bytes: Int { switch self { case .unorm8: 1; case .unorm16, .float16: 2; case .float32: 4; default: 0 } }
  func format(_ channels: Int) -> MTLPixelFormat {
    let k = channels == 1 ? 0 : channels == 2 ? 1 : 2
    switch self {
    case .unorm8: return [.r8Unorm, .rg8Unorm, .rgba8Unorm][k]
    case .unorm16: return [.r16Unorm, .rg16Unorm, .rgba16Unorm][k]
    case .float16: return [.r16Float, .rg16Float, .rgba16Float][k]
    case .float32: return [.r32Float, .rg32Float, .rgba32Float][k]
    default: return .invalid
    }
  }
  init(_ f: MTLPixelFormat) {
    switch f {
    case .r8Unorm, .rg8Unorm, .rgba8Unorm, .bgra8Unorm, .a8Unorm, .rgba8Unorm_srgb, .bgra8Unorm_srgb: self = .unorm8
    case .r16Unorm, .rg16Unorm, .rgba16Unorm: self = .unorm16
    case .r16Float, .rg16Float, .rgba16Float: self = .float16
    case .r32Float, .rg32Float, .rgba32Float: self = .float32
    default: self = .none
    }
  }
}
public enum MPSDataLayout: UInt, Sendable { case HeightxWidthxFeatureChannels, featureChannelsxHeightxWidth }
public enum MPSPurgeableState: UInt, Sendable { case allocationDeferred, keepCurrent, nonVolatile, volatile, empty }
public struct MPSImageReadWriteParams: Sendable {
  public var featureChannelOffset = 0, numberOfFeatureChannelsToReadWrite = 0
  public init() {}
  public init(featureChannelOffset: Int, numberOfFeatureChannelsToReadWrite: Int) { self.featureChannelOffset = featureChannelOffset; self.numberOfFeatureChannelsToReadWrite = numberOfFeatureChannelsToReadWrite }
}

open class MPSImageDescriptor: NSObject, NSCopying {
  open var width: Int, height: Int, featureChannels: Int, numberOfImages: Int, channelFormat: MPSImageFeatureChannelFormat
  open var cpuCacheMode = MTLCPUCacheMode.defaultCache, storageMode = MTLStorageMode.shared, usage: MTLTextureUsage
  open var pixelFormat: MTLPixelFormat { channelFormat.format(featureChannels) }
  public init(channelFormat: MPSImageFeatureChannelFormat, width: Int, height: Int, featureChannels: Int, numberOfImages: Int, usage: MTLTextureUsage) {
    self.channelFormat = channelFormat; self.width = width; self.height = height; self.featureChannels = featureChannels; self.numberOfImages = numberOfImages; self.usage = usage
  }
  public convenience init(channelFormat: MPSImageFeatureChannelFormat, width: Int, height: Int, featureChannels: Int) { self.init(channelFormat: channelFormat, width: width, height: height, featureChannels: featureChannels, numberOfImages: 1, usage: [.shaderRead, .shaderWrite]) }
  open func copy(with zone: NSZone? = nil) -> Any {
    let d = MPSImageDescriptor(channelFormat: channelFormat, width: width, height: height, featureChannels: featureChannels, numberOfImages: numberOfImages, usage: usage)
    d.cpuCacheMode = cpuCacheMode; d.storageMode = storageMode; return d
  }
  var texture: MTLTextureDescriptor {
    let d = MTLTextureDescriptor(), slices = (featureChannels + 3) / 4 * numberOfImages
    d.textureType = slices > 1 ? .type2DArray : .type2D; d.pixelFormat = pixelFormat; d.width = width; d.height = height; d.arrayLength = slices; d.usage = usage; d.storageMode = storageMode; d.cpuCacheMode = cpuCacheMode
    return d
  }
}

public protocol MPSImageAllocator: NSObjectProtocol {
  func image(for commandBuffer: any MTLCommandBuffer, imageDescriptor: MPSImageDescriptor, kernel: MPSKernel) -> MPSImage
  func imageBatch(for commandBuffer: any MTLCommandBuffer, imageDescriptor: MPSImageDescriptor, kernel: MPSKernel, count: Int) -> [MPSImage]
}
extension MPSImageAllocator {
  public func imageBatch(for b: any MTLCommandBuffer, imageDescriptor d: MPSImageDescriptor, kernel: MPSKernel, count: Int) -> [MPSImage] { (0..<count).map { _ in image(for: b, imageDescriptor: d, kernel: kernel) } }
}
private final class Allocator: NSObject, MPSImageAllocator, @unchecked Sendable {
  let temporary: Bool; init(_ t: Bool) { temporary = t }
  static let lasting = Allocator(false), passing = Allocator(true)
  func image(for b: any MTLCommandBuffer, imageDescriptor d: MPSImageDescriptor, kernel: MPSKernel) -> MPSImage { temporary ? MPSTemporaryImage(commandBuffer: b, imageDescriptor: d) : MPSImage(device: kernel.device, imageDescriptor: d) }
}

open class MPSImage: NSObject {
  public let device: any MTLDevice, texture: any MTLTexture, featureChannels: Int, numberOfImages: Int, parent: MPSImage?
  open var label: String? { didSet { texture.label = label } }
  /// The run of a dropout that made it
  var dropped: UInt64 = 0
  open var width: Int { texture.width }
  open var height: Int { texture.height }
  open var textureType: MTLTextureType { texture.textureType }
  open var pixelFormat: MTLPixelFormat { texture.pixelFormat }
  open var usage: MTLTextureUsage { texture.usage }
  open var featureChannelFormat: MPSImageFeatureChannelFormat { .init(pixelFormat) }
  /// Bits in a channel that count
  open var precision: Int { switch featureChannelFormat { case .unorm8: 8; case .unorm16: 16; case .float16: 11; case .float32: 24; default: 0 } }
  /// Bytes from one pixel to the next, with all its channels
  open var pixelSize: Int { featureChannelFormat.bytes * (featureChannels <= 2 ? featureChannels : (featureChannels + 3) / 4 * 4) }
  /// The slices of one picture
  var slices: Int { (featureChannels + 3) / 4 }

  init(_ t: any MTLTexture, _ channels: Int, _ count: Int, _ parent: MPSImage? = nil) { device = t.device; texture = t; featureChannels = channels; numberOfImages = count; self.parent = parent }
  public convenience init(device: any MTLDevice, imageDescriptor d: MPSImageDescriptor) {
    guard let t = device.makeTexture(descriptor: d.texture) else { fatalError("MPSImage: a texture can't be made for \(d.width) x \(d.height) with \(d.featureChannels) channels") }
    self.init(t, d.featureChannels, d.numberOfImages)
  }
  public convenience init(texture: any MTLTexture, featureChannels: Int) { self.init(texture, featureChannels, max(1, texture.arrayLength / max(1, (featureChannels + 3) / 4))) }
  public init(parentImage p: MPSImage, sliceRange r: NSRange, featureChannels: Int) {
    let count = max(1, r.length / max(1, (featureChannels + 3) / 4))
    guard let t = p.texture.makeTextureView(pixelFormat: p.pixelFormat, textureType: r.length > 1 ? .type2DArray : .type2D, levels: 0..<1, slices: r.location..<r.location + r.length) else { fatalError("MPSImage: the slices \(r) aren't in this image") }
    device = p.device; texture = t; self.featureChannels = featureChannels; numberOfImages = count; parent = p
  }
  open func batchRepresentation(withSubRange r: NSRange) -> [MPSImage] { (r.location..<r.location + r.length).map { MPSImage(parentImage: self, sliceRange: NSRange(location: $0 * slices, length: slices), featureChannels: featureChannels) } }
  open func batchRepresentation() -> [MPSImage] { batchRepresentation(withSubRange: NSRange(location: 0, length: numberOfImages)) }
  /// The range starts at a multiple of four.
  open func subImage(withFeatureChannelRange r: NSRange) -> MPSImage { MPSImage(parentImage: self, sliceRange: NSRange(location: r.location / 4, length: (r.length + 3) / 4), featureChannels: r.length) }
  open func resourceSize() -> Int { texture.allocatedSize }
  open func synchronize(on commandBuffer: any MTLCommandBuffer) {}
  @discardableResult open func setPurgeableState(_ s: MPSPurgeableState) -> MPSPurgeableState { .nonVolatile }
  open class func defaultAllocator() -> any MPSImageAllocator { Allocator.lasting }

  open func readBytes(_ to: UnsafeMutableRawPointer, dataLayout l: MPSDataLayout, imageIndex i: Int) {
    let size = featureChannelFormat.bytes, row = l == .HeightxWidthxFeatureChannels ? width * featureChannels * size : width * size
    readBytes(to, dataLayout: l, bytesPerRow: row, region: MTLRegionMake2D(0, 0, width, height), featureChannelInfo: .init(featureChannelOffset: 0, numberOfFeatureChannelsToReadWrite: featureChannels), imageIndex: i)
  }
  open func readBytes(_ to: UnsafeMutableRawPointer, dataLayout l: MPSDataLayout, bytesPerRow row: Int, region r: MTLRegion, featureChannelInfo c: MPSImageReadWriteParams, imageIndex i: Int) { readBytes(to, dataLayout: l, bytesPerRow: row, bytesPerImage: row * r.size.height, region: r, featureChannelInfo: c, imageIndex: i) }
  open func readBytes(_ to: UnsafeMutableRawPointer, dataLayout l: MPSDataLayout, bytesPerRow row: Int, bytesPerImage plane: Int, region r: MTLRegion, featureChannelInfo c: MPSImageReadWriteParams, imageIndex i: Int) {
    let all = Tensor(self, i), f = featureChannelFormat, size = f.bytes
    for y in 0..<r.size.height { for x in 0..<r.size.width { for k in 0..<c.numberOfFeatureChannelsToReadWrite {
      let v = all[r.origin.x + x, r.origin.y + y, c.featureChannelOffset + k], p = to + (l == .HeightxWidthxFeatureChannels ? y * row + (x * c.numberOfFeatureChannelsToReadWrite + k) * size : k * plane + y * row + x * size)
      switch f {
      case .unorm8: p.storeBytes(of: UInt8((min(max(v, 0), 1) * 255).rounded()), as: UInt8.self)
      case .unorm16: p.storeBytes(of: UInt16((min(max(v, 0), 1) * 65535).rounded()), as: UInt16.self)
      case .float16: p.storeBytes(of: Float16(v), as: Float16.self)
      default: p.storeBytes(of: v, as: Float.self)
      }
    } } }
  }
  open func writeBytes(_ from: UnsafeRawPointer, dataLayout l: MPSDataLayout, imageIndex i: Int) {
    let size = featureChannelFormat.bytes, row = l == .HeightxWidthxFeatureChannels ? width * featureChannels * size : width * size
    writeBytes(from, dataLayout: l, bytesPerRow: row, region: MTLRegionMake2D(0, 0, width, height), featureChannelInfo: .init(featureChannelOffset: 0, numberOfFeatureChannelsToReadWrite: featureChannels), imageIndex: i)
  }
  open func writeBytes(_ from: UnsafeRawPointer, dataLayout l: MPSDataLayout, bytesPerRow row: Int, region r: MTLRegion, featureChannelInfo c: MPSImageReadWriteParams, imageIndex i: Int) { writeBytes(from, dataLayout: l, bytesPerRow: row, bytesPerImage: row * r.size.height, region: r, featureChannelInfo: c, imageIndex: i) }
  open func writeBytes(_ from: UnsafeRawPointer, dataLayout l: MPSDataLayout, bytesPerRow row: Int, bytesPerImage plane: Int, region r: MTLRegion, featureChannelInfo c: MPSImageReadWriteParams, imageIndex i: Int) {
    var all = Tensor(self, i); let f = featureChannelFormat, size = f.bytes
    for y in 0..<r.size.height { for x in 0..<r.size.width { for k in 0..<c.numberOfFeatureChannelsToReadWrite {
      let p = from + (l == .HeightxWidthxFeatureChannels ? y * row + (x * c.numberOfFeatureChannelsToReadWrite + k) * size : k * plane + y * row + x * size), v: Float
      switch f {
      case .unorm8: v = Float(p.load(as: UInt8.self)) / 255
      case .unorm16: v = Float(p.loadUnaligned(as: UInt16.self)) / 65535
      case .float16: v = Float(p.loadUnaligned(as: Float16.self))
      default: v = p.loadUnaligned(as: Float.self)
      }
      all[r.origin.x + x, r.origin.y + y, c.featureChannelOffset + k] = v
    } } }
    all.write(self, i, 0, 0, 0)
  }
}
/// Its memory lives as long as the object here, so its read count changes nothing.
open class MPSTemporaryImage: MPSImage {
  open var readCount = 1
  public convenience init(commandBuffer: any MTLCommandBuffer, imageDescriptor: MPSImageDescriptor) { self.init(device: commandBuffer.device, imageDescriptor: imageDescriptor) }
  public convenience init(commandBuffer: any MTLCommandBuffer, textureDescriptor d: MTLTextureDescriptor) { self.init(commandBuffer: commandBuffer, textureDescriptor: d, featureChannels: channels(d.pixelFormat) * max(1, d.arrayLength)) }
  public convenience init(commandBuffer: any MTLCommandBuffer, textureDescriptor d: MTLTextureDescriptor, featureChannels: Int) {
    let own = d.copy() as! MTLTextureDescriptor; own.storageMode = .shared
    guard let t = commandBuffer.device.makeTexture(descriptor: own) else { fatalError("MPSTemporaryImage: a texture can't be made") }
    self.init(texture: t, featureChannels: featureChannels)
  }
  open class func prefetchStorage(with commandBuffer: any MTLCommandBuffer, imageDescriptorList: [MPSImageDescriptor]) {}
  override open class func defaultAllocator() -> any MPSImageAllocator { Allocator.passing }
}

// MARK: States

public enum MPSStateResourceType: UInt, Sendable { case none, buffer, texture }
open class MPSStateResourceList: NSObject {
  enum Entry { case buffer(Int), texture(MTLTextureDescriptor) }
  var entries: [Entry] = []
  open func appendBuffer(_ size: Int) { entries.append(.buffer(size)) }
  open func appendTexture(_ d: MTLTextureDescriptor) { entries.append(.texture(d)) }
}
open class MPSState: NSObject {
  open var readCount = 1, label: String?
  open internal(set) var isTemporary = false
  var all: [any MTLResource]
  public init(resources: [any MTLResource]?) { all = resources ?? [] }
  public convenience init(resource: (any MTLResource)?) { self.init(resources: resource.map { [$0] }) }
  public convenience init(device: any MTLDevice, bufferSize: Int) { self.init(resource: device.makeBuffer(length: bufferSize)) }
  public convenience init(device: any MTLDevice, textureDescriptor: MTLTextureDescriptor) { self.init(resource: device.makeTexture(descriptor: textureDescriptor)) }
  public convenience init(device: any MTLDevice, resourceList l: MPSStateResourceList) { self.init(resources: l.entries.compactMap { e -> (any MTLResource)? in switch e { case .buffer(let n): device.makeBuffer(length: n); case .texture(let d): device.makeTexture(descriptor: d) } }) }
  open class func temporaryState(with b: any MTLCommandBuffer) -> MPSState { let s = MPSState(resources: nil); s.isTemporary = true; return s }
  open class func temporaryState(with b: any MTLCommandBuffer, bufferSize: Int) -> MPSState { let s = MPSState(device: b.device, bufferSize: bufferSize); s.isTemporary = true; return s }
  open class func temporaryState(with b: any MTLCommandBuffer, textureDescriptor: MTLTextureDescriptor) -> MPSState { let s = MPSState(device: b.device, textureDescriptor: textureDescriptor); s.isTemporary = true; return s }
  open class func temporaryState(with b: any MTLCommandBuffer, resourceList: MPSStateResourceList) -> MPSState { let s = MPSState(device: b.device, resourceList: resourceList); s.isTemporary = true; return s }
  open var resource: (any MTLResource)? { all.first }
  open var resourceCount: Int { all.count }
  open func resource(at i: Int, allocateMemory: Bool) -> (any MTLResource)? { all.indices.contains(i) ? all[i] : nil }
  open func resourceType(at i: Int) -> MPSStateResourceType { guard let r = resource(at: i, allocateMemory: false) else { return .none }; return r is any MTLBuffer ? .buffer : .texture }
  open func bufferSize(at i: Int) -> Int { (resource(at: i, allocateMemory: false) as? any MTLBuffer)?.length ?? 0 }
  open func resourceSize() -> Int { all.reduce(0) { $0 + $1.allocatedSize } }
  open func synchronize(on commandBuffer: any MTLCommandBuffer) {}
  open func destinationImageDescriptor(forSourceImages: [MPSImage], sourceStates: [MPSState]?, for kernel: MPSKernel, suggestedDescriptor d: MPSImageDescriptor) -> MPSImageDescriptor { d }
}

// MARK: Padding

/// Where a filter's window starts and how large its result is
public struct MPSNNPaddingMethod: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let centered = Self([]), alignTopLeft = Self(rawValue: 1), alignBottomRight = Self(rawValue: 2), align_reserved = Self(rawValue: 3), alignMask = Self(rawValue: 3)
  public static let topLeft = Self([]), addRemainderToTopLeft = Self([]), addRemainderToTopRight = Self(rawValue: 1 << 2), addRemainderToBottomLeft = Self(rawValue: 2 << 2), addRemainderToBottomRight = Self(rawValue: 3 << 2), addRemainderToMask = Self(rawValue: 3 << 2)
  public static let validOnly = Self([]), sizeSame = Self(rawValue: 1 << 4), sizeFull = Self(rawValue: 2 << 4), size_reserved = Self(rawValue: 3 << 4), sizeMask = Self(rawValue: 2032)
  public static let customAllowForNodeFusion = Self(rawValue: 1 << 13), customWhitelistForNodeFusion = Self(rawValue: 1 << 13), custom = Self(rawValue: 1 << 14), excludeEdges = Self(rawValue: 1 << 15)
}
public protocol MPSNNPadding: NSObjectProtocol {
  func paddingMethod() -> MPSNNPaddingMethod
  func label() -> String
  func destinationImageDescriptor(forSourceImages: [MPSImage], sourceStates: [MPSState]?, for kernel: MPSKernel, suggestedDescriptor: MPSImageDescriptor) -> MPSImageDescriptor
  func inverse() -> Self?
}
extension MPSNNPadding {
  public func label() -> String { "" }
  public func destinationImageDescriptor(forSourceImages: [MPSImage], sourceStates: [MPSState]?, for kernel: MPSKernel, suggestedDescriptor d: MPSImageDescriptor) -> MPSImageDescriptor { d }
  public func inverse() -> Self? { nil }
}
extension MPSNNPadding {
  /// What the padding makes of the suggestion. Objective-C classes don't have to have an opinion.
  func chosen(_ images: [MPSImage], _ states: [MPSState]?, _ kernel: MPSKernel, _ d: MPSImageDescriptor) -> MPSImageDescriptor {
    #if SIM_OBJC_RUNTIME
    destinationImageDescriptor?(forSourceImages: images, sourceStates: states, for: kernel, suggestedDescriptor: d) ?? d
    #else
    destinationImageDescriptor(forSourceImages: images, sourceStates: states, for: kernel, suggestedDescriptor: d)
    #endif
  }
}
open class MPSNNDefaultPadding: NSObject, MPSNNPadding {
  let method: MPSNNPaddingMethod
  public init(method: MPSNNPaddingMethod) { self.method = method }
  open func paddingMethod() -> MPSNNPaddingMethod { method }
  open func label() -> String { "MPSNNDefaultPadding" }
  open class func forTensorflowAveragePooling() -> MPSNNDefaultPadding { .init(method: [.sizeSame, .addRemainderToBottomRight, .excludeEdges]) }
  open class func forTensorflowAveragePoolingValidOnly() -> MPSNNDefaultPadding { .init(method: [.validOnly, .addRemainderToBottomRight, .excludeEdges]) }
}

// MARK: The numbers of one picture

struct Tensor: @unchecked Sendable {
  var width: Int, height: Int, channels: Int, data: [Float]
  init(_ w: Int, _ h: Int, _ c: Int) { width = w; height = h; channels = c; data = .init(repeating: 0, count: w * h * c) }
  subscript(x: Int, y: Int, c: Int) -> Float {
    get { data[(y * width + x) * channels + c] }
    set { data[(y * width + x) * channels + c] = newValue }
  }
  /// Fills rows in parallel.
  init(_ w: Int, _ h: Int, _ c: Int, cost: Int = 1, _ row: @Sendable (_ y: Int, _ to: UnsafeMutablePointer<Float>) -> Void) {
    self.init(w, h, c); guard w * h * c > 0 else { return }
    data.withUnsafeMutableBufferPointer { nonisolated(unsafe) let p = $0.baseAddress!; parallel(h, w * c * cost) { row($0, p + $0 * w * c) } }
  }
  static func slices(_ i: MPSImage, _ index: Int, _ from: Int, _ count: Int) -> [any MTLTexture] {
    (0..<count).compactMap { k in let s = index * i.slices + from + k; return i.texture.arrayLength <= 1 && s == 0 ? i.texture : i.texture.makeTextureView(pixelFormat: i.pixelFormat, textureType: .type2D, levels: 0..<1, slices: s..<s + 1) }
  }
  init(_ i: MPSImage, _ index: Int) {
    let w = i.width, c = i.featureChannels; nonisolated(unsafe) let all = Self.slices(i, index, 0, i.slices)
    self.init(w, i.height, c) { y, to in
      withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: w) { b in
        for (s, t) in all.enumerated() { _simRow(t, level: 0, x: 0, y: y, b.baseAddress!, w, write: false); for k in 0..<min(4, c - s * 4) { for x in 0..<w { to[x * c + s * 4 + k] = b[x][k] } } }
      }
    }
  }
  /// `channel` is a multiple of four.
  func write(_ i: MPSImage, _ index: Int, _ x: Int, _ y: Int, _ channel: Int) {
    let c = channels, w = width; nonisolated(unsafe) let all = Self.slices(i, index, channel / 4, min((c + 3) / 4, i.slices - channel / 4)); guard w > 0 else { return }
    data.withUnsafeBufferPointer { nonisolated(unsafe) let p = $0; parallel(height, w * c) { row in
      withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: w) { b in
        for (s, t) in all.enumerated() {
          b.initialize(repeating: .zero); for k in 0..<min(4, c - s * 4) { for x in 0..<w { b[x][k] = p[(row * w + x) * c + s * 4 + k] } }
          _simRow(t, level: 0, x: x, y: y + row, b.baseAddress!, w, write: true)
        }
      }
    } }
  }
}
