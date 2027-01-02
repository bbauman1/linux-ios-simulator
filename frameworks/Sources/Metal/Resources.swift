import Dispatch
import Foundation
@_implementationOnly import CMetal

// Buffers and textures: ordinary memory, which the shaders read and write directly.

extension MTLPixelFormat {
  /// Bytes a pixel, or 0 for formats that this device doesn't have.
  var bytes: Int {
    switch rawValue {
    case 1...14, 253: return 1
    case 20...43, 250: return 2
    case 53...94, 252, 554, 555: return 4
    case 103...115, 260, 261, 552, 553: return 8
    case 123...125: return 16
    default: return 0
    }
  }
}

final class Buffer: NSObject, MTLBuffer, @unchecked Sendable {
  var label: String?
  let bytes: UnsafeMutableRawPointer, length: Int, resourceOptions: MTLResourceOptions
  let free: ((UnsafeMutableRawPointer, Int) -> Void)?
  let owner: Heap?, heapOffset: Int
  init(_ bytes: UnsafeMutableRawPointer, _ length: Int, _ options: MTLResourceOptions, heap: Heap? = nil, offset: Int = 0, free: ((UnsafeMutableRawPointer, Int) -> Void)?) {
    self.bytes = bytes; self.length = length; resourceOptions = options; self.free = free; owner = heap; heapOffset = offset
  }
  deinit { free?(bytes, length); if aliased.made { owner?.give(back: length) } }
  private let aliased = Aliased()
  func makeAliasable() { if let owner, aliased.made { owner.give(back: length) } }
  func isAliasable() -> Bool { aliased.is }
  static func make(_ length: Int, _ options: MTLResourceOptions, heap: Heap? = nil) -> Buffer? {
    // More than asked for: shaders read whole vectors, and apps that start one thread too many write past the end, which a GPU forgives.
    guard length > 0, length <= Device.shared.maxBufferLength, let p = calloc(1, length + 1024) else { return nil }
    Device.shared.count(length)
    return Buffer(p, length, options, heap: heap) { p, n in Foundation.free(p); Device.shared.count(-n) }
  }
  var device: any MTLDevice { Device.shared }
  var gpuAddress: UInt64 { UInt64(UInt(bitPattern: bytes)) }
  var allocatedSize: Int { length }
  var heap: (any MTLHeap)? { owner }
  func contents() -> UnsafeMutableRawPointer { bytes }
  func didModifyRange(_ range: Range<Int>) {}
  func addDebugMarker(_ marker: String, range: Range<Int>) {}
  func removeAllDebugMarkers() {}
  func makeTexture(descriptor: MTLTextureDescriptor, offset: Int, bytesPerRow: Int) -> (any MTLTexture)? {
    let row = descriptor.width * descriptor.pixelFormat.bytes
    guard row > 0, bytesPerRow >= row, offset >= 0, bytesPerRow * (descriptor.height - 1) + row <= length - offset else { return nil }
    return Texture(descriptor, memory: bytes + offset, stride: bytesPerRow, owner: self, offset: offset)
  }
}
/// Whether a heap may give out a resource's memory again. Each resource has memory of its own, so only the heap's count changes.
final class Aliased: @unchecked Sendable {
  private let lock = NSLock()
  private var done = false
  var `is`: Bool { lock.withLock { done } }
  /// True the first time.
  var made: Bool { lock.withLock { defer { done = true }; return !done } }
}
extension MTLResource {
  var cpuCacheMode: MTLCPUCacheMode { .init(rawValue: resourceOptions.rawValue & 15) ?? .defaultCache }
  var storageMode: MTLStorageMode { .init(rawValue: resourceOptions.rawValue >> 4 & 15) ?? .shared }
  var hazardTrackingMode: MTLHazardTrackingMode { .init(rawValue: resourceOptions.rawValue >> 8 & 3) ?? .default }
}
extension NSObjectProtocol where Self: MTLResource {
  func setPurgeableState(_ state: MTLPurgeableState) -> MTLPurgeableState { .nonVolatile }
  func makeAliasable() {}
  func isAliasable() -> Bool { false }
}

final class Texture: NSObject, MTLTexture, @unchecked Sendable {
  var label: String?
  let about: MTLTextureDescriptor
  let shared: UnsafeMutablePointer<TMTexture>  // what shaders see. Argument buffers hold this pointer
  let pixel: Int                               // bytes of one, unpacked
  let blocks: Blocks?                          // for compressed formats
  let owner: AnyObject?                        // whose memory it is, or nil for its own
  let bufferOffset: Int, parentRelativeLevel: Int, parentRelativeSlice: Int
  var isFramebufferOnly = false

  /// `memory` belongs to `owner`. Without it, the texture makes its own.
  init?(_ d: MTLTextureDescriptor, memory: UnsafeMutableRawPointer? = nil, stride: Int = 0, owner: AnyObject? = nil, offset: Int = 0) {
    let bpp = d.pixelFormat.stored.bytes, flat = d.textureType == .type2D || d.textureType == .typeTextureBuffer
    let samples = d.textureType == .type2DMultisample || d.textureType == .type2DMultisampleArray ? max(1, d.sampleCount) : 1
    let faces = d.textureType == .typeCube || d.textureType == .typeCubeArray ? 6 : 1
    guard bpp > 0 else {
      NSLog("tapsim: Metal textures of the format %@ don't work here", "\(d.pixelFormat)")
      return nil
    }
    guard d.width > 0, d.height > 0, d.depth > 0, d.arrayLength > 0, d.mipmapLevelCount > 0, d.mipmapLevelCount <= Int(TMLevels), d.width <= (d.textureType == .typeTextureBuffer ? 1 << 28 : 16384), d.height <= 16384, d.depth <= 2048, d.arrayLength <= 2048, samples <= Int(TMSamples), memory == nil || flat else {
      NSLog("tapsim: no Metal texture has %ld x %ld x %ld pixels, %ld layers, %ld levels and %ld samples", d.width, d.height, d.depth, d.arrayLength, d.mipmapLevelCount, samples)
      return nil
    }
    if 160...167 ~= d.pixelFormat.rawValue, d.width & (d.width - 1) != 0 || d.height & (d.height - 1) != 0 { NSLog("tapsim: PVRTC textures need sides that are powers of two, not %ld x %ld", d.width, d.height); return nil }
    let slices = d.arrayLength * samples * faces
    var size = 0, places: [(at: Int, width: Int, height: Int, stride: Int)] = []
    for l in 0..<d.mipmapLevelCount {
      let w = max(1, d.width >> l), h = max(1, d.height >> l), row = l == 0 && stride > 0 ? stride : (w * bpp + 15) & ~15
      places.append((size, w, h, row))
      size += row * h * (d.textureType == .type3D ? max(1, d.depth >> l) : 1)
    }
    size = (size + 63) & ~63
    guard let base = memory ?? calloc(1, size * slices + 64) else { return nil }
    shared = .allocate(capacity: 1)
    shared.initialize(to: TMTexture())
    for (l, p) in places.enumerated() { cm_level(shared, UInt32(l), (base + p.at).assumingMemoryBound(to: UInt8.self), UInt32(p.width), UInt32(p.height), p.stride) }
    shared.pointee.levels = UInt32(d.mipmapLevelCount); shared.pointee.format = UInt32(d.pixelFormat.stored.rawValue)
    shared.pointee.slices = UInt32(slices); shared.pointee.samples = UInt32(samples); shared.pointee.depth = UInt32(d.textureType == .type3D ? d.depth : 1)
    shared.pointee.slice = size; shared.pointee.volume = d.textureType == .type3D ? 1 : 0
    about = d.copy() as! MTLTextureDescriptor; pixel = bpp; blocks = Blocks(d.pixelFormat); self.owner = owner; bufferOffset = offset; parentRelativeLevel = 0; parentRelativeSlice = 0
    super.init()
    swizzled(d.swizzle)
    if memory == nil { Device.shared.count(size * slices) }
  }
  /// The same memory seen another way
  init(of t: Texture, _ format: MTLPixelFormat, _ type: MTLTextureType, _ levels: Range<Int>, _ slices: Range<Int>, _ swizzle: MTLTextureSwizzleChannels) {
    let d = t.about.copy() as! MTLTextureDescriptor
    d.pixelFormat = format; d.textureType = type; d.mipmapLevelCount = levels.count; d.swizzle = swizzle
    d.width = max(1, d.width >> levels.lowerBound); d.height = max(1, d.height >> levels.lowerBound); d.depth = max(1, d.depth >> levels.lowerBound)
    d.arrayLength = type == .typeCube || type == .typeCubeArray ? max(1, slices.count / 6) : slices.count
    let samples = Int(t.shared.pointee.samples), from = t.shared
    shared = .allocate(capacity: 1)
    shared.initialize(to: from.pointee)
    for l in levels { cm_level(shared, UInt32(l - levels.lowerBound), cm_bytes(from, UInt32(l)) + slices.lowerBound * samples * from.pointee.slice, cm_width(from, UInt32(l)), cm_height(from, UInt32(l)), cm_stride(from, UInt32(l))) }
    shared.pointee.levels = UInt32(levels.count); shared.pointee.format = UInt32(format.stored.rawValue); shared.pointee.slices = UInt32(slices.count * samples)
    shared.pointee.depth = UInt32(d.textureType == .type3D ? d.depth : 1)
    about = d; pixel = t.pixel; blocks = Blocks(format); owner = t; bufferOffset = t.bufferOffset; parentRelativeLevel = levels.lowerBound; parentRelativeSlice = slices.lowerBound
    super.init()
    swizzled(swizzle)
  }
  private let aliased = Aliased()
  func makeAliasable() { if let heap = owner as? Heap, aliased.made { heap.give(back: Device.shared.heapTextureSizeAndAlign(descriptor: about).size) } }
  func isAliasable() -> Bool { aliased.is }
  private func swizzled(_ s: MTLTextureSwizzleChannels) {
    shared.pointee.swizzle = (s.red.rawValue, s.green.rawValue, s.blue.rawValue, s.alpha.rawValue); shared.pointee.swizzled = s.plain ? 0 : 1
  }
  deinit {
    if owner == nil || owner is Heap { free(cm_bytes(shared, 0)); Device.shared.count(-allocatedSize); makeAliasable() }
    shared.deinitialize(count: 1); shared.deallocate()
  }

  var device: any MTLDevice { Device.shared }
  var resourceOptions: MTLResourceOptions { about.resourceOptions }
  var textureType: MTLTextureType { about.textureType }
  var pixelFormat: MTLPixelFormat { about.pixelFormat }
  var width: Int { about.width }
  var height: Int { about.height }
  var depth: Int { about.depth }
  var mipmapLevelCount: Int { about.mipmapLevelCount }
  var arrayLength: Int { about.arrayLength }
  var sampleCount: Int { Int(shared.pointee.samples) }
  var usage: MTLTextureUsage { about.usage }
  var isShareable: Bool { false }
  var allowGPUOptimizedContents: Bool { about.allowGPUOptimizedContents }
  var compressionType: MTLTextureCompressionType { about.compressionType }
  var swizzle: MTLTextureSwizzleChannels { about.swizzle }
  var parent: (any MTLTexture)? { owner as? Texture }
  var buffer: (any MTLBuffer)? { owner as? Buffer }
  var bufferBytesPerRow: Int { buffer == nil ? 0 : cm_stride(shared, 0) }
  var iosurface: IOSurfaceRef? { owner as? IOSurface ?? (owner as? Texture)?.iosurface }
  var iosurfacePlane: Int { iosurface.flatMap { s in (0..<max(1, s.planeCount)).first { s.baseAddressOfPlane(at: $0) == UnsafeMutableRawPointer(cm_bytes(shared, 0)) } } ?? 0 }
  var heap: (any MTLHeap)? { owner as? Heap }
  var heapOffset: Int { 0 }
  var gpuResourceID: MTLResourceID { MTLResourceID(_impl: UInt64(UInt(bitPattern: shared))) }
  var allocatedSize: Int { shared.pointee.slice * Int(shared.pointee.slices) }
  func makeSharedTextureHandle() -> MTLSharedTextureHandle? { nil }

  func size(_ level: Int) -> MTLSize { MTLSize(width: max(1, width >> level), height: max(1, height >> level), depth: max(1, depth >> level)) }
  func holds(_ o: MTLOrigin, _ n: MTLSize, level: Int, slice: Int) -> Bool {
    guard level >= 0, level < mipmapLevelCount, slice >= 0, slice < Int(shared.pointee.slices), o.x >= 0, o.y >= 0, o.z >= 0 else { return false }
    let all = size(level)
    return o.x + n.width <= all.width && o.y + n.height <= all.height && o.z + n.depth <= all.depth
  }
  func at(_ o: MTLOrigin, level: Int, slice: Int) -> UnsafeMutableRawPointer {
    let l = UInt32(level), stride = cm_stride(shared, l)
    return UnsafeMutableRawPointer(cm_bytes(shared, l)!) + slice * shared.pointee.slice + (o.z * Int(cm_height(shared, l)) + o.y) * stride + o.x * pixel
  }
  /// The blocks of a compressed texture aren't kept.
  func packed() -> Bool { if blocks != nil { NSLog("tapsim: a compressed texture can't be read back") }; return blocks != nil }
  /// Between a part of the texture and other memory
  func move(_ theirs: UnsafeMutableRawPointer, stride: Int, image: Int, _ o: MTLOrigin, _ n: MTLSize, level: Int, slice: Int, in into: Bool) {
    guard holds(o, n, level: level, slice: slice) else { return NSLog("tapsim: Metal copy outside a texture of %ld x %ld", width, height) }
    let row = n.width * pixel, stride = stride == 0 ? row : stride, image = image == 0 ? stride * n.height : image, own = cm_stride(shared, UInt32(level))
    for z in 0..<n.depth {
      let mine = at(MTLOrigin(x: o.x, y: o.y, z: o.z + z), level: level, slice: slice), other = theirs + z * image
      if own == row, stride == row { if into { memmove(mine, other, row * n.height) } else { memmove(other, mine, row * n.height) }; continue }
      for y in 0..<n.height { if into { memmove(mine + y * own, other + y * stride, row) } else { memmove(other + y * stride, mine + y * own, row) } }
    }
  }
  func getBytes(_ p: UnsafeMutableRawPointer, bytesPerRow: Int, bytesPerImage: Int, from r: MTLRegion, mipmapLevel l: Int, slice: Int) { if packed() { return }; move(p, stride: bytesPerRow, image: bytesPerImage, r.origin, r.size, level: l, slice: slice, in: false) }
  func getBytes(_ p: UnsafeMutableRawPointer, bytesPerRow: Int, from r: MTLRegion, mipmapLevel l: Int) { if packed() { return }; move(p, stride: bytesPerRow, image: 0, r.origin, r.size, level: l, slice: 0, in: false) }
  func replace(region r: MTLRegion, mipmapLevel l: Int, slice: Int, withBytes p: UnsafeRawPointer, bytesPerRow: Int, bytesPerImage: Int) {
    fill(p, stride: bytesPerRow, image: bytesPerImage, r.origin, r.size, level: l, slice: slice)
  }
  func replace(region r: MTLRegion, mipmapLevel l: Int, withBytes p: UnsafeRawPointer, bytesPerRow: Int) { replace(region: r, mipmapLevel: l, slice: 0, withBytes: p, bytesPerRow: bytesPerRow, bytesPerImage: 0) }

  func makeTextureView(pixelFormat f: MTLPixelFormat) -> (any MTLTexture)? { makeTextureView(pixelFormat: f, textureType: textureType, levels: 0..<mipmapLevelCount, slices: 0..<Int(shared.pointee.slices) / sampleCount) }
  func makeTextureView(pixelFormat f: MTLPixelFormat, textureType: MTLTextureType, levels: Range<Int>, slices: Range<Int>) -> (any MTLTexture)? { makeTextureView(pixelFormat: f, textureType: textureType, levels: levels, slices: slices, swizzle: swizzle) }
  func makeTextureView(pixelFormat f: MTLPixelFormat, textureType: MTLTextureType, levels: Range<Int>, slices: Range<Int>, swizzle: MTLTextureSwizzleChannels) -> (any MTLTexture)? {
    guard f.stored.bytes == pixel, (Blocks(f) == nil) == (blocks == nil), !levels.isEmpty, !slices.isEmpty, levels.lowerBound >= 0, levels.upperBound <= mipmapLevelCount, slices.lowerBound >= 0, slices.upperBound <= Int(shared.pointee.slices) / sampleCount else { return nil }
    return Texture(of: self, f, textureType, levels, slices, swizzle)
  }
  func newTextureView(with d: MTLTextureViewDescriptor) -> (any MTLTexture)? { makeTextureView(pixelFormat: d.pixelFormat, textureType: d.textureType, levels: d.levelRange, slices: d.sliceRange, swizzle: d.swizzle) }
}

public final class MTLSharedTextureHandle: NSObject, @unchecked Sendable {
  public let device: any MTLDevice, label: String?
  init(_ d: any MTLDevice) { device = d; label = nil }
}

final class Heap: NSObject, MTLHeap, @unchecked Sendable {
  var label: String?
  let about: MTLHeapDescriptor
  private let lock = NSLock()
  private var used = 0
  init(_ d: MTLHeapDescriptor) { about = d.copy() as! MTLHeapDescriptor }
  var device: any MTLDevice { Device.shared }
  var type: MTLHeapType { about.type }
  var storageMode: MTLStorageMode { about.storageMode }
  var cpuCacheMode: MTLCPUCacheMode { about.cpuCacheMode }
  var hazardTrackingMode: MTLHazardTrackingMode { about.hazardTrackingMode }
  var resourceOptions: MTLResourceOptions { about.resourceOptions }
  var size: Int { about.size }
  var usedSize: Int { lock.withLock { used } }
  var currentAllocatedSize: Int { usedSize }
  var allocatedSize: Int { size }
  func maxAvailableSize(alignment: Int) -> Int { max(0, size - usedSize) / max(1, alignment) * max(1, alignment) }
  // Each resource has memory of its own. The heap only counts, so nothing overlaps and an offset means nothing.
  private func take<T>(_ n: Int, _ make: () -> T?) -> T? {
    lock.withLock { guard type == .placement || used + n <= size, let made = make() else { return nil }; used += n; return made }
  }
  func give(back n: Int) { lock.withLock { used -= n } }
  func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)? {
    take(length) {
      guard let p = calloc(1, length + 1024) else { return nil }
      return Buffer(p, length, options, heap: self) { p, _ in free(p) }
    }
  }
  func makeBuffer(length: Int, options: MTLResourceOptions, offset: Int) -> (any MTLBuffer)? { makeBuffer(length: length, options: options) }
  func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)? { take(Device.shared.heapTextureSizeAndAlign(descriptor: descriptor).size) { Texture(descriptor, owner: self) } }
  func makeTexture(descriptor: MTLTextureDescriptor, offset: Int) -> (any MTLTexture)? { makeTexture(descriptor: descriptor) }
  func setPurgeableState(_ state: MTLPurgeableState) -> MTLPurgeableState { .nonVolatile }
}
final class ResidencySet: NSObject, MTLResidencySet, @unchecked Sendable {
  let label: String?
  private let lock = NSLock()
  private var all: [ObjectIdentifier: any MTLAllocation] = [:]
  init(_ label: String?) { self.label = label }
  var device: any MTLDevice { Device.shared }
  var allocatedSize: UInt64 { allAllocations.reduce(0) { $0 + UInt64($1.allocatedSize) } }
  var allAllocations: [any MTLAllocation] { lock.withLock { Array(all.values) } }
  var allocationCount: Int { lock.withLock { all.count } }
  func addAllocation(_ a: any MTLAllocation) { lock.withLock { all[ObjectIdentifier(a)] = a } }
  func addAllocations(_ a: [any MTLAllocation]) { a.forEach(addAllocation) }
  func removeAllocation(_ a: any MTLAllocation) { lock.withLock { _ = all.removeValue(forKey: ObjectIdentifier(a)) } }
  func removeAllocations(_ a: [any MTLAllocation]) { a.forEach(removeAllocation) }
  func removeAllAllocations() { lock.withLock { all.removeAll() } }
  func containsAllocation(_ a: any MTLAllocation) -> Bool { lock.withLock { all[ObjectIdentifier(a)] != nil } }
  func commit() {}
  func requestResidency() {}
  func endResidency() {}
}

// Order between work. Everything here runs in the order it was committed, so only shared events have something to do.
final class Fence: NSObject, MTLFence, @unchecked Sendable { var label: String?; var device: any MTLDevice { Device.shared } }
public final class MTLSharedEventListener: NSObject, @unchecked Sendable {
  public let dispatchQueue: DispatchQueue
  public init(dispatchQueue: DispatchQueue) { self.dispatchQueue = dispatchQueue }
  public override convenience init() { self.init(dispatchQueue: DispatchQueue(label: "MTLSharedEventListener")) }
  static let one = MTLSharedEventListener()
  public class func shared() -> MTLSharedEventListener { one }
}
public final class MTLSharedEventHandle: NSObject, @unchecked Sendable {
  let event: Event
  init(_ e: Event) { event = e }
  public var label: String? { event.label }
}
final class Event: NSObject, MTLSharedEvent, @unchecked Sendable {
  var label: String?
  private let changed = NSCondition()
  private var value: UInt64 = 0, waiting: [(UInt64, (UInt64) -> Void)] = []
  var device: (any MTLDevice)? { Device.shared }
  var signaledValue: UInt64 {
    get { changed.withLock { value } }
    set {
      let ready = changed.withLock { () -> [(UInt64, (UInt64) -> Void)] in
        value = newValue
        let ready = waiting.filter { $0.0 <= newValue }
        waiting.removeAll { $0.0 <= newValue }
        changed.broadcast()
        return ready
      }
      for (_, act) in ready { act(newValue) }
    }
  }
  /// Calls `act` on the thread that signals, or says that the value is there already.
  func reached(_ at: UInt64, else act: @escaping (UInt64) -> Void) -> Bool { changed.withLock { if value >= at { return true }; waiting.append((at, act)); return false } }
  func notify(_ listener: MTLSharedEventListener, atValue at: UInt64, block: @escaping MTLSharedEventNotificationBlock) {
    let tell: @Sendable (UInt64) -> Void = { v in listener.dispatchQueue.async { block(self, v) } }
    if reached(at, else: tell) { tell(signaledValue) }
  }
  func makeSharedEventHandle() -> MTLSharedEventHandle { MTLSharedEventHandle(self) }
  func wait(untilSignaledValue at: UInt64, timeoutMS: UInt64) -> Bool {
    let end = Date(timeIntervalSinceNow: Double(min(timeoutMS, 1 << 40)) / 1000)
    changed.lock(); defer { changed.unlock() }
    while value < at { if !changed.wait(until: end) { return value >= at } }
    return true
  }
}
