import Foundation

// There is no graphics processor here, as on a Mac's virtual machine: MTLCreateSystemDefaultDevice() gives nil, and
// code that can do without Metal goes its other way. The types are for such code to compile.

public func MTLCreateSystemDefaultDevice() -> (any MTLDevice)? { nil }

public protocol MTLDevice: NSObjectProtocol {
  var name: String { get }
  var registryID: UInt64 { get }
  var maxBufferLength: Int { get }
  func makeCommandQueue() -> (any MTLCommandQueue)?
  func makeTexture(descriptor: MTLTextureDescriptor) -> (any MTLTexture)?
  func makeBuffer(length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
  func makeBuffer(bytes: UnsafeRawPointer, length: Int, options: MTLResourceOptions) -> (any MTLBuffer)?
  func supportsFamily(_ family: MTLGPUFamily) -> Bool
}
public protocol MTLCommandQueue: NSObjectProtocol {
  var label: String? { get set }
  var device: any MTLDevice { get }
  func makeCommandBuffer() -> (any MTLCommandBuffer)?
}
public protocol MTLCommandBuffer: NSObjectProtocol {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var status: MTLCommandBufferStatus { get }
  var error: (any Error)? { get }
  func commit()
  func waitUntilScheduled()
  func waitUntilCompleted()
  func addCompletedHandler(_ block: @escaping (any MTLCommandBuffer) -> Void)
}
public protocol MTLResource: NSObjectProtocol {
  var label: String? { get set }
  var device: any MTLDevice { get }
  var storageMode: MTLStorageMode { get }
}
public protocol MTLBuffer: MTLResource {
  var length: Int { get }
  func contents() -> UnsafeMutableRawPointer
}
public protocol MTLTexture: MTLResource {
  var width: Int { get }
  var height: Int { get }
  var pixelFormat: MTLPixelFormat { get }
  var usage: MTLTextureUsage { get }
  func getBytes(_ pixelBytes: UnsafeMutableRawPointer, bytesPerRow: Int, from region: MTLRegion, mipmapLevel level: Int)
  func replace(region: MTLRegion, mipmapLevel level: Int, withBytes pixelBytes: UnsafeRawPointer, bytesPerRow: Int)
}

public enum MTLCommandBufferStatus: UInt, Sendable { case notEnqueued, enqueued, committed, scheduled, completed, error }
public enum MTLStorageMode: UInt, Sendable { case shared = 0, `private` = 2, memoryless = 3 }
public enum MTLGPUFamily: Int, Sendable { case apple1 = 1001, apple2, apple3, apple4, apple5, apple6, apple7, apple8, apple9, common1 = 3001, common2, common3, metal3 = 5001 }
public struct MTLResourceOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let storageModeShared: Self = [], cpuCacheModeWriteCombined = Self(rawValue: 1), storageModePrivate = Self(rawValue: 32), storageModeMemoryless = Self(rawValue: 48)
}
public struct MTLTextureUsage: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let unknown: Self = [], shaderRead = Self(rawValue: 1), shaderWrite = Self(rawValue: 2), renderTarget = Self(rawValue: 4), pixelFormatView = Self(rawValue: 16)
}
public enum MTLPixelFormat: UInt, Sendable {
  case invalid = 0, a8Unorm = 1, r8Unorm = 10, r16Unorm = 20, r16Float = 25, rg8Unorm = 30, r32Float = 55, rg16Float = 65, rgba8Unorm = 70, rgba8Unorm_srgb = 71, bgra8Unorm = 80, bgra8Unorm_srgb = 81
  case rgb10a2Unorm = 90, rg32Float = 105, rgba16Float = 115, rgba32Float = 125, depth32Float = 252, stencil8 = 253, bgr10_xr = 554, bgr10_xr_srgb = 555
}
public struct MTLOrigin: Equatable, Sendable { public var x, y, z: Int; public init(x: Int = 0, y: Int = 0, z: Int = 0) { self.x = x; self.y = y; self.z = z } }
public struct MTLSize: Equatable, Sendable { public var width, height, depth: Int; public init(width: Int = 0, height: Int = 0, depth: Int = 0) { self.width = width; self.height = height; self.depth = depth } }
public struct MTLRegion: Equatable, Sendable { public var origin: MTLOrigin, size: MTLSize; public init(origin: MTLOrigin = .init(), size: MTLSize = .init()) { self.origin = origin; self.size = size } }
public func MTLOriginMake(_ x: Int, _ y: Int, _ z: Int) -> MTLOrigin { .init(x: x, y: y, z: z) }
public func MTLSizeMake(_ width: Int, _ height: Int, _ depth: Int) -> MTLSize { .init(width: width, height: height, depth: depth) }
public func MTLRegionMake2D(_ x: Int, _ y: Int, _ width: Int, _ height: Int) -> MTLRegion { .init(origin: .init(x: x, y: y), size: .init(width: width, height: height, depth: 1)) }
public struct MTLClearColor: Equatable, Sendable { public var red, green, blue, alpha: Double; public init(red: Double = 0, green: Double = 0, blue: Double = 0, alpha: Double = 0) { self.red = red; self.green = green; self.blue = blue; self.alpha = alpha } }
public func MTLClearColorMake(_ red: Double, _ green: Double, _ blue: Double, _ alpha: Double) -> MTLClearColor { .init(red: red, green: green, blue: blue, alpha: alpha) }

open class MTLTextureDescriptor: NSObject {
  open var pixelFormat = MTLPixelFormat.rgba8Unorm, width = 1, height = 1, depth = 1, mipmapLevelCount = 1, sampleCount = 1, arrayLength = 1, storageMode = MTLStorageMode.shared, usage = MTLTextureUsage.shaderRead
  public override init() { super.init() }
  open class func texture2DDescriptor(pixelFormat: MTLPixelFormat, width: Int, height: Int, mipmapped: Bool) -> MTLTextureDescriptor {
    let d = MTLTextureDescriptor(); (d.pixelFormat, d.width, d.height) = (pixelFormat, width, height)
    if mipmapped { d.mipmapLevelCount = Int.bitWidth - max(width, height, 1).leadingZeroBitCount }
    return d
  }
}
