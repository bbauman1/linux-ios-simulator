import Foundation
@_exported import Metal

// Apple's ready-made filters, worked out on the processor in Float, on all cores. A filter runs in its place among a command
// buffer's other work, with the settings that it had when it was encoded.

/// True: the filters and matrices below work. Training networks and ray tracing are not here.
public func MPSSupportsMTLDevice(_ device: (any MTLDevice)?) -> Bool { device != nil }

public struct MPSKernelOptions: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let skipAPIValidation = Self(rawValue: 1), allowReducedPrecision = Self(rawValue: 2), disableInternalTiling = Self(rawValue: 4), insertDebugGroups = Self(rawValue: 8), verbose = Self(rawValue: 16)
}
public enum MPSImageEdgeMode: UInt, Sendable { case zero, clamp, mirror, mirrorWithEdge, constant }
public enum MPSAlphaType: UInt, Sendable { case nonPremultiplied, alphaIsOne, premultiplied }
public struct MPSOffset: Sendable { public var x = 0, y = 0, z = 0; public init() {}; public init(x: Int, y: Int, z: Int) { self.x = x; self.y = y; self.z = z } }
public struct MPSOrigin: Sendable { public var x = 0.0, y = 0.0, z = 0.0; public init() {}; public init(x: Double, y: Double, z: Double) { self.x = x; self.y = y; self.z = z } }
public struct MPSSize: Sendable { public var width = 0.0, height = 0.0, depth = 0.0; public init() {}; public init(width: Double, height: Double, depth: Double) { self.width = width; self.height = height; self.depth = depth } }
public struct MPSRegion: Sendable { public var origin = MPSOrigin(), size = MPSSize(); public init() {}; public init(origin: MPSOrigin, size: MPSSize) { self.origin = origin; self.size = size } }
public struct MPSScaleTransform: Sendable {
  public var scaleX = 0.0, scaleY = 0.0, translateX = 0.0, translateY = 0.0
  public init() {}
  public init(scaleX: Double, scaleY: Double, translateX: Double, translateY: Double) { self.scaleX = scaleX; self.scaleY = scaleY; self.translateX = translateX; self.translateY = translateY }
}
public let MPSRectNoClip = MTLRegion(origin: MTLOrigin(x: 0, y: 0, z: 0), size: MTLSize(width: .max, height: .max, depth: .max))
public typealias MPSCopyAllocator = (MPSKernel, any MTLCommandBuffer, any MTLTexture) -> any MTLTexture

open class MPSKernel: NSObject {
  public let device: any MTLDevice
  open var label: String?
  open var options: MPSKernelOptions = []
  public init(device: any MTLDevice) { self.device = device; super.init() }
}

// MARK: Pictures

/// A texture's pixels, or part of them
struct Pixels: @unchecked Sendable {
  var width: Int, height: Int, data: [SIMD4<Float>]
  init(_ w: Int, _ h: Int) { width = w; height = h; data = .init(repeating: .zero, count: w * h) }
  init(_ t: any MTLTexture, _ level: Int = 0) {
    self.init(max(1, t.width >> level), max(1, t.height >> level)); let w = width
    data.withUnsafeMutableBufferPointer { nonisolated(unsafe) let p = $0, t = t; parallel(height, w) { _simRow(t, level: level, x: 0, y: $0, p.baseAddress! + $0 * w, w, write: false) } }
  }
  /// Works out all pixels, rows in parallel.
  init(_ w: Int, _ h: Int, _ pixel: @Sendable (_ x: Int, _ y: Int) -> SIMD4<Float>) {
    self.init(w, h)
    withoutActuallyEscaping(pixel) { pixel in data.withUnsafeMutableBufferPointer { nonisolated(unsafe) let p = $0; parallel(h, w * 4) { y in for x in 0..<w { p[y * w + x] = pixel(x, y) } } } }
  }
  func write(_ t: any MTLTexture, _ x: Int = 0, _ y: Int = 0, _ level: Int = 0) {
    data.withUnsafeBufferPointer { nonisolated(unsafe) let p = $0, t = t; parallel(height, width) { _simRow(t, level: level, x: x, y: y + $0, UnsafeMutablePointer(mutating: p.baseAddress! + $0 * width), width, write: true) } }
  }
  var turned: Pixels { Pixels(height, width) { x, y in data[x * width + y] } }
  func at(_ x: Int, _ y: Int, _ edge: MPSImageEdgeMode) -> SIMD4<Float> {
    if x >= 0, y >= 0, x < width, y < height { return data[y * width + x] }
    guard edge != .zero, edge != .constant else { return .zero }
    return data[place(y, height, edge) * width + place(x, width, edge)]
  }
}
func place(_ i: Int, _ n: Int, _ edge: MPSImageEdgeMode) -> Int {
  if i >= 0, i < n { return i }
  if edge == .clamp || n == 1 { return min(max(i, 0), n - 1) }
  let around = edge == .mirror ? 2 * n - 2 : 2 * n, k = ((i % around) + around) % around
  return k < n ? k : around - k - (edge == .mirror ? 0 : 1)
}
func parallel(_ n: Int, _ cost: Int, _ body: @Sendable (Int) -> Void) {
  if n * cost < 1 << 14 { for i in 0..<n { body(i) }; return }
  let step = max(1, n / 64)
  DispatchQueue.concurrentPerform(iterations: (n + step - 1) / step) { k in for i in k * step..<min(n, k * step + step) { body(i) } }
}
let gray = SIMD4<Float>(0.299, 0.587, 0.114, 0)
func vector(_ p: UnsafePointer<Float>?) -> SIMD4<Float> { p.map { SIMD4($0[0], $0[1], $0[2], 0) } ?? gray }
func bright(_ c: SIMD4<Float>, _ v: SIMD4<Float>) -> Float { (c * v).sum() }
func channels(_ f: MTLPixelFormat) -> Int {
  switch f {
  case .a8Unorm, .r8Unorm, .r8Unorm_srgb, .r8Snorm, .r8Uint, .r8Sint, .r16Unorm, .r16Snorm, .r16Uint, .r16Sint, .r16Float, .r32Uint, .r32Sint, .r32Float: 1
  case .rg8Unorm, .rg8Unorm_srgb, .rg8Snorm, .rg8Uint, .rg8Sint, .rg16Unorm, .rg16Snorm, .rg16Uint, .rg16Sint, .rg16Float, .rg32Uint, .rg32Sint, .rg32Float: 2
  default: 4
  }
}

// MARK: One picture in, one out

/// What a filter knows when it runs. `x` and `y` are the place in the source of the first pixel that it makes.
struct Job { var x: Int, y: Int, width: Int, height: Int, edge: MPSImageEdgeMode, sourceChannels: Int, targetChannels: Int, whole: (width: Int, height: Int), clip: (x: Int, y: Int) }
typealias Work = @Sendable (Pixels, Job) -> Pixels

open class MPSUnaryImageKernel: MPSKernel {
  open var offset = MPSOffset(), clipRect = MPSRectNoClip, edgeMode = MPSImageEdgeMode.zero
  /// The filter with today's settings
  var work: Work { { s, j in Pixels(j.width, j.height) { s.at($0 + j.x, $1 + j.y, j.edge) } } }
  open func encode(commandBuffer: any MTLCommandBuffer, sourceTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    let x = max(0, clipRect.origin.x), y = max(0, clipRect.origin.y)
    let w = min(clipRect.size.width, destinationTexture.width - x), h = min(clipRect.size.height, destinationTexture.height - y); guard w > 0, h > 0 else { return }
    let job = Job(x: x + offset.x, y: y + offset.y, width: w, height: h, edge: edgeMode, sourceChannels: channels(sourceTexture.pixelFormat), targetChannels: channels(destinationTexture.pixelFormat), whole: (destinationTexture.width, destinationTexture.height), clip: (x, y)), work = work
    nonisolated(unsafe) let from = sourceTexture, to = destinationTexture
    _simRun(commandBuffer) { work(Pixels(from), job).write(to, x, y) }
  }
  open func encode(commandBuffer: any MTLCommandBuffer, sourceImage s: MPSImage, destinationImage d: MPSImage) {
    for k in 0..<min(s.numberOfImages, d.numberOfImages) { for (a, b) in zip(Tensor.slices(s, k, 0, s.slices), Tensor.slices(d, k, 0, d.slices)) { encode(commandBuffer: commandBuffer, sourceTexture: a, destinationTexture: b) } }
  }
  /// Reads all of the texture before it writes, so any filter can work in place.
  @discardableResult open func encode(commandBuffer: any MTLCommandBuffer, inPlaceTexture: UnsafeMutablePointer<any MTLTexture>, fallbackCopyAllocator: MPSCopyAllocator? = nil) -> Bool {
    encode(commandBuffer: commandBuffer, sourceTexture: inPlaceTexture.pointee, destinationTexture: inPlaceTexture.pointee); return true
  }
  /// How far the filter looks around a pixel
  var reach: (Int, Int) { (0, 0) }
  open func sourceRegion(destinationSize s: MTLSize) -> MPSRegion {
    MPSRegion(origin: .init(x: Double(offset.x - reach.0), y: Double(offset.y - reach.1), z: Double(offset.z)), size: .init(width: Double(s.width + 2 * reach.0), height: Double(s.height + 2 * reach.1), depth: Double(s.depth)))
  }
}

// MARK: Two pictures in, one out

open class MPSBinaryImageKernel: MPSKernel {
  open var primaryOffset = MPSOffset(), secondaryOffset = MPSOffset(), primaryEdgeMode = MPSImageEdgeMode.zero, secondaryEdgeMode = MPSImageEdgeMode.zero, clipRect = MPSRectNoClip
  var pixel: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { { a, _ in a } }
  var strides: (MTLSize, MTLSize) { (MTLSizeMake(1, 1, 1), MTLSizeMake(1, 1, 1)) }
  open func encode(commandBuffer: any MTLCommandBuffer, primaryTexture: any MTLTexture, secondaryTexture: any MTLTexture, destinationTexture: any MTLTexture) {
    let x = max(0, clipRect.origin.x), y = max(0, clipRect.origin.y)
    let w = min(clipRect.size.width, destinationTexture.width - x), h = min(clipRect.size.height, destinationTexture.height - y); guard w > 0, h > 0 else { return }
    let p = primaryOffset, s = secondaryOffset, pe = primaryEdgeMode, se = secondaryEdgeMode, (ps, ss) = strides, pixel = pixel
    nonisolated(unsafe) let first = primaryTexture, second = secondaryTexture, to = destinationTexture
    _simRun(commandBuffer) {
      let a = Pixels(first), b = Pixels(second)
      Pixels(w, h) { pixel(a.at(($0 + x) * ps.width + p.x, ($1 + y) * ps.height + p.y, pe), b.at(($0 + x) * ss.width + s.x, ($1 + y) * ss.height + s.y, se)) }.write(to, x, y)
    }
  }
  open func encode(commandBuffer: any MTLCommandBuffer, primaryImage a: MPSImage, secondaryImage b: MPSImage, destinationImage d: MPSImage) {
    for k in 0..<min(a.numberOfImages, b.numberOfImages, d.numberOfImages) { let p = Tensor.slices(a, k, 0, a.slices), q = Tensor.slices(b, k, 0, b.slices), r = Tensor.slices(d, k, 0, d.slices); for i in 0..<min(p.count, q.count, r.count) { encode(commandBuffer: commandBuffer, primaryTexture: p[i], secondaryTexture: q[i], destinationTexture: r[i]) } }
  }
  @discardableResult open func encode(commandBuffer: any MTLCommandBuffer, primaryTexture: any MTLTexture, inPlaceSecondaryTexture: UnsafeMutablePointer<any MTLTexture>, fallbackCopyAllocator: MPSCopyAllocator? = nil) -> Bool {
    encode(commandBuffer: commandBuffer, primaryTexture: primaryTexture, secondaryTexture: inPlaceSecondaryTexture.pointee, destinationTexture: inPlaceSecondaryTexture.pointee); return true
  }
  @discardableResult open func encode(commandBuffer: any MTLCommandBuffer, inPlacePrimaryTexture: UnsafeMutablePointer<any MTLTexture>, secondaryTexture: any MTLTexture, fallbackCopyAllocator: MPSCopyAllocator? = nil) -> Bool {
    encode(commandBuffer: commandBuffer, primaryTexture: inPlacePrimaryTexture.pointee, secondaryTexture: secondaryTexture, destinationTexture: inPlacePrimaryTexture.pointee); return true
  }
}
open class MPSImageArithmetic: MPSBinaryImageKernel {
  open var primaryScale: Float = 1, secondaryScale: Float = 1, bias: Float = 0, minimumValue = -Float.greatestFiniteMagnitude, maximumValue = Float.greatestFiniteMagnitude
  open var primaryStrideInPixels = MTLSizeMake(1, 1, 1), secondaryStrideInPixels = MTLSizeMake(1, 1, 1)
  override var strides: (MTLSize, MTLSize) { (primaryStrideInPixels, secondaryStrideInPixels) }
  func combine(_ how: @escaping @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> {
    let p = primaryScale, s = secondaryScale, b = bias, low = SIMD4<Float>(repeating: minimumValue), high = SIMD4<Float>(repeating: maximumValue)
    return { (how($0 * p, $1 * s) + b).clamped(lowerBound: low, upperBound: high) }
  }
}
public final class MPSImageAdd: MPSImageArithmetic { override var pixel: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { combine { $0 + $1 } } }
public final class MPSImageSubtract: MPSImageArithmetic { override var pixel: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { combine { $0 - $1 } } }
public final class MPSImageMultiply: MPSImageArithmetic { override var pixel: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { combine { $0 * $1 } } }
public final class MPSImageDivide: MPSImageArithmetic { override var pixel: @Sendable (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> { combine { $0 / $1 } } }
