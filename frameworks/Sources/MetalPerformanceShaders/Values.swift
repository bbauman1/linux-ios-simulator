import Foundation
import Metal

// Small types and functions around images, devices and an app's own kernels

public struct MPSImageRegion: Sendable { public var offset = MPSImageCoordinate(), size = MPSImageCoordinate(); public init() {}; public init(offset: MPSImageCoordinate, size: MPSImageCoordinate) { self.offset = offset; self.size = size } }
public protocol MPSImageSizeEncodingState: NSObjectProtocol { var sourceWidth: Int { get }; var sourceHeight: Int { get } }
public struct MPSIntegerDivisionParams: Sendable {
  public var divisor: UInt16 = 0, recip: UInt16 = 0, addend: UInt16 = 0, shift: UInt16 = 0
  public init() {}
  public init(divisor: UInt16, recip: UInt16, addend: UInt16, shift: UInt16) { self.divisor = divisor; self.recip = recip; self.addend = addend; self.shift = shift }
}
/// Numbers with which n / divisor is ((n * recip + addend) >> 16) >> shift for every 16-bit n
public func MPSFindIntegerDivisionParams(_ divisor: UInt16) -> MPSIntegerDivisionParams {
  guard divisor > 1 else { return .init(divisor: divisor, recip: .max, addend: .max, shift: 0) }
  let d = UInt64(divisor), shift = UInt64(15 - divisor.leadingZeroBitCount), all = UInt64(1) << (16 + shift), low = all / d, rest = all % d
  if rest == 0 { return .init(divisor: divisor, recip: UInt16(truncatingIfNeeded: low - 1), addend: UInt16(truncatingIfNeeded: low - 1), shift: UInt16(shift)) }
  // Either a little too much without an addend, or a little too little with one
  return d - rest <= 1 << shift ? .init(divisor: divisor, recip: UInt16(low + 1), addend: 0, shift: UInt16(shift)) : .init(divisor: divisor, recip: UInt16(low), addend: UInt16(low), shift: UInt16(shift))
}

public struct MPSDeviceOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let Default: Self = [], lowPower = Self(rawValue: 1), skipRemovable = Self(rawValue: 2) }
public func MPSGetPreferredDevice(_ options: MPSDeviceOptions) -> (any MTLDevice)? { MTLCreateSystemDefaultDevice() }
public func MPSSizeofMPSDataType(_ t: MPSDataType) -> Int { t.bytes }
public func MPSDataTypeBitsCount(_ t: MPSDataType) -> Int { t.bits }
/// Memory comes straight from the system here, so there is no store of it to steer.
public func MPSHintTemporaryMemoryHighWaterMark(_ cmdBuf: any MTLCommandBuffer, _ bytes: Int) {}
public func MPSSetHeapCacheDuration(_ cmdBuf: any MTLCommandBuffer, _ seconds: Double) {}

private func unique(_ batch: [MPSImage]) -> [MPSImage] { var seen: Set<ObjectIdentifier> = []; return batch.filter { seen.insert(ObjectIdentifier($0)).inserted } }
/// Stops as soon as the block gives something other than 0, and gives that.
public func MPSImageBatchIterate(_ batch: [MPSImage], _ iteratorBlock: @escaping (MPSImage, Int) -> Int) -> Int { for (i, m) in unique(batch).enumerated() { let r = iteratorBlock(m, i); if r != 0 { return r } }; return 0 }
public func MPSImageBatchIncrementReadCount(_ batch: [MPSImage], _ amount: Int) -> Int { for m in unique(batch) { (m as? MPSTemporaryImage)?.readCount += amount }; return batch.count }
public func MPSImageBatchSynchronize(_ batch: [MPSImage], _ cmdBuf: any MTLCommandBuffer) { unique(batch).forEach { $0.synchronize(on: cmdBuf) } }
public func MPSImageBatchResourceSize(_ batch: [MPSImage]) -> Int { unique(batch).reduce(0) { $0 + $1.resourceSize() } }

public struct MPSCustomKernelArgumentCount: Sendable {
  public var destinationTextureCount: UInt = 0, sourceTextureCount: UInt = 0, broadcastTextureCount: UInt = 0
  public init() {}
  public init(destinationTextureCount: UInt, sourceTextureCount: UInt, broadcastTextureCount: UInt) { self.destinationTextureCount = destinationTextureCount; self.sourceTextureCount = sourceTextureCount; self.broadcastTextureCount = broadcastTextureCount }
}
// Textures that come once for all images take the last places. The others share the rest: for each image its results and its sources.
public func MPSGetCustomKernelMaxBatchSize(_ c: MPSCustomKernelArgumentCount, _ MPSMaxTextures: UInt) -> UInt { (MPSMaxTextures - c.broadcastTextureCount) / max(1, c.destinationTextureCount + c.sourceTextureCount) }
public func MPSGetCustomKernelBatchedDestinationIndex(_ c: MPSCustomKernelArgumentCount) -> UInt { 0 }
public func MPSGetCustomKernelBatchedSourceIndex(_ c: MPSCustomKernelArgumentCount, _ sourceIndex: UInt, _ MPSMaxTextures: UInt) -> UInt { (c.destinationTextureCount + sourceIndex) * MPSGetCustomKernelMaxBatchSize(c, MPSMaxTextures) }
public func MPSGetCustomKernelBroadcastSourceIndex(_ c: MPSCustomKernelArgumentCount, _ sourceIndex: UInt, _ MPSMaxTextures: UInt) -> UInt { MPSMaxTextures - c.broadcastTextureCount + sourceIndex }

public struct _MPSPackedFloat3: Sendable {
  public var x: Float = 0, y: Float = 0, z: Float = 0
  public init() {}
  public init(_ x: Float, _ y: Float, _ z: Float) { self.x = x; self.y = y; self.z = z }
  public init(x: Float, y: Float, z: Float) { self.init(x, y, z) }
  public var elements: (Float, Float, Float) { get { (x, y, z) } set { (x, y, z) = newValue } }
}
public typealias MPSPackedFloat3 = _MPSPackedFloat3
public struct _MPSAxisAlignedBoundingBox: Sendable { public var min = SIMD3<Float>(), max = SIMD3<Float>(); public init() {}; public init(min: SIMD3<Float>, max: SIMD3<Float>) { self.min = min; self.max = max } }
public typealias MPSAxisAlignedBoundingBox = _MPSAxisAlignedBoundingBox

public struct MPSStateTextureInfo: Sendable {
  public var width = 0, height = 0, depth = 0, arrayLength = 0, pixelFormat = MTLPixelFormat.invalid, textureType = MTLTextureType.type2D, usage: MTLTextureUsage = []
  public init() {}
}
extension MPSState {
  public func textureInfo(at index: Int) -> MPSStateTextureInfo {
    var i = MPSStateTextureInfo(); guard let t = resource(at: index, allocateMemory: false) as? any MTLTexture else { return i }
    (i.width, i.height, i.depth, i.arrayLength, i.pixelFormat, i.textureType, i.usage) = (t.width, t.height, t.depth, t.arrayLength, t.pixelFormat, t.textureType, t.usage); return i
  }
}
extension MPSAliasingStrategy { public static let `default`: Self = [] }
extension MPSKernelOptions { public static let none: Self = [] }
