import CoreGraphics
#if canImport(CoreVideo)
import CoreVideo
#endif
import Foundation

// vImage.PixelBuffer: pictures whose type says how their pixels look. The functions for each kind are in PixelBufferFunctions.swift.

public protocol PixelFormat: Sendable { associatedtype ComponentType }
public protocol SinglePlanePixelFormat: PixelFormat {}
public protocol StaticPixelFormat: SinglePlanePixelFormat {
  static var channelCount: Int { get }
  static var bitCountPerComponent: Int { get }
  /// One component as a number from 0 to 1, or any for floating point
  static func _read(_ p: UnsafeRawPointer) -> Float
  static func _write(_ v: Float, _ p: UnsafeMutableRawPointer)
}
extension StaticPixelFormat { public static var bitCountPerPixel: Int { bitCountPerComponent * channelCount } }
public protocol InitializableFromCGImage: SinglePlanePixelFormat {}
public protocol MultiplePlanePixelFormat: PixelFormat {
  associatedtype PlanarPixelFormat: StaticPixelFormat where PlanarPixelFormat.ComponentType == ComponentType
  static var planeCount: Int { get }
}
extension MultiplePlanePixelFormat {
  public static var bitCountPerPlanarPixel: Int { PlanarPixelFormat.bitCountPerPixel }
  public static var bitCountPerComponent: Int { PlanarPixelFormat.bitCountPerComponent }
}
public protocol _Bytes: StaticPixelFormat where ComponentType == UInt8 {}
extension _Bytes {
  public static var bitCountPerComponent: Int { 8 }
  public static func _read(_ p: UnsafeRawPointer) -> Float { Float(p.load(as: UInt8.self)) / 255 }
  public static func _write(_ v: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: UInt8((v > 0 ? min(v, 1) * 255 : 0).rounded(.toNearestOrEven)), as: UInt8.self) }
}
public protocol _Words: StaticPixelFormat where ComponentType == UInt16 {}
extension _Words {
  public static var bitCountPerComponent: Int { 16 }
  public static func _read(_ p: UnsafeRawPointer) -> Float { Float(p.load(as: UInt16.self)) / 65535 }
  public static func _write(_ v: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: UInt16((v > 0 ? min(v, 1) * 65535 : 0).rounded(.toNearestOrEven)), as: UInt16.self) }
}
public protocol _Halves: StaticPixelFormat where ComponentType == UInt16 {}
extension _Halves {
  public static var bitCountPerComponent: Int { 16 }
  public static func _read(_ p: UnsafeRawPointer) -> Float { Float(Float16(bitPattern: p.load(as: UInt16.self))) }
  public static func _write(_ v: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: Float16(v).bitPattern, as: UInt16.self) }
}
public protocol _Floats: StaticPixelFormat where ComponentType == Float {}
extension _Floats {
  public static var bitCountPerComponent: Int { 32 }
  public static func _read(_ p: UnsafeRawPointer) -> Float { p.load(as: Float.self) }
  public static func _write(_ v: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: v, as: Float.self) }
}
public typealias Pixel_FF = (Float, Float)
public typealias Pixel_16U16U = (UInt16, UInt16)
public typealias Pixel_16F16F = (UInt16, UInt16)
public typealias Pixel_ARGB_16U = (UInt16, UInt16, UInt16, UInt16)
public typealias Pixel_ARGB_16F = (UInt16, UInt16, UInt16, UInt16)

extension vImage {
  public struct Planar8: _Bytes, InitializableFromCGImage { public typealias ComponentType = UInt8; public static var channelCount: Int { 1 } }
  public struct Planar16U: _Words, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 1 } }
  public struct Planar16F: _Halves, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 1 }; public static func makePixel(_ pixel: Pixel_F) -> Pixel_16F { Float16(pixel).bitPattern } }
  public struct PlanarF: _Floats, InitializableFromCGImage { public typealias ComponentType = Float; public static var channelCount: Int { 1 }; public static func makePixel(_ pixel: Pixel_16F) -> Pixel_F { Float(Float16(bitPattern: pixel)) } }
  public struct Interleaved8x2: _Bytes, InitializableFromCGImage { public typealias ComponentType = UInt8; public static var channelCount: Int { 2 } }
  public struct Interleaved8x3: _Bytes, InitializableFromCGImage { public typealias ComponentType = UInt8; public static var channelCount: Int { 3 } }
  public struct Interleaved8x4: _Bytes, InitializableFromCGImage { public typealias ComponentType = UInt8; public static var channelCount: Int { 4 } }
  public struct Interleaved16Ux2: _Words, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 2 } }
  public struct Interleaved16Ux4: _Words, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 4 } }
  public struct Interleaved16Fx2: _Halves, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 2 }; public static func makePixel(_ p: Pixel_FF) -> Pixel_16F16F { (Planar16F.makePixel(p.0), Planar16F.makePixel(p.1)) } }
  public struct Interleaved16Fx4: _Halves, InitializableFromCGImage { public typealias ComponentType = UInt16; public static var channelCount: Int { 4 }; public static func makePixel(_ p: Pixel_FFFF) -> Pixel_ARGB_16F { (Planar16F.makePixel(p.0), Planar16F.makePixel(p.1), Planar16F.makePixel(p.2), Planar16F.makePixel(p.3)) } }
  public struct InterleavedFx2: _Floats, InitializableFromCGImage { public typealias ComponentType = Float; public static var channelCount: Int { 2 }; public static func makePixel(_ p: Pixel_16F16F) -> Pixel_FF { (PlanarF.makePixel(p.0), PlanarF.makePixel(p.1)) } }
  public struct InterleavedFx3: _Floats, InitializableFromCGImage { public typealias ComponentType = Float; public static var channelCount: Int { 3 } }
  public struct InterleavedFx4: _Floats, InitializableFromCGImage { public typealias ComponentType = Float; public static var channelCount: Int { 4 }; public static func makePixel(_ p: Pixel_ARGB_16F) -> Pixel_FFFF { (PlanarF.makePixel(p.0), PlanarF.makePixel(p.1), PlanarF.makePixel(p.2), PlanarF.makePixel(p.3)) } }
  public struct Planar8x2: MultiplePlanePixelFormat { public typealias ComponentType = UInt8; public typealias PlanarPixelFormat = Planar8; public static var planeCount: Int { 2 } }
  public struct Planar8x3: MultiplePlanePixelFormat { public typealias ComponentType = UInt8; public typealias PlanarPixelFormat = Planar8; public static var planeCount: Int { 3 } }
  public struct Planar8x4: MultiplePlanePixelFormat { public typealias ComponentType = UInt8; public typealias PlanarPixelFormat = Planar8; public static var planeCount: Int { 4 } }
  public struct PlanarFx2: MultiplePlanePixelFormat { public typealias ComponentType = Float; public typealias PlanarPixelFormat = PlanarF; public static var planeCount: Int { 2 } }
  public struct PlanarFx3: MultiplePlanePixelFormat { public typealias ComponentType = Float; public typealias PlanarPixelFormat = PlanarF; public static var planeCount: Int { 3 } }
  public struct PlanarFx4: MultiplePlanePixelFormat { public typealias ComponentType = Float; public typealias PlanarPixelFormat = PlanarF; public static var planeCount: Int { 4 } }
  /// The size of a pixel is only known when the app runs.
  public struct DynamicPixelFormat: SinglePlanePixelFormat { public typealias ComponentType = Never }

  public struct Size: Equatable, Hashable, Sendable {
    public let width: Int, height: Int
    public init(width: Int, height: Int) { self.width = width; self.height = height }
    public init(width: vImagePixelCount, height: vImagePixelCount) { self.init(width: Int(width), height: Int(height)) }
    public init?(exactly size: CGSize) { guard let w = Int(exactly: size.width), let h = Int(exactly: size.height) else { return nil }; self.init(width: w, height: h) }
    public init?<T: BinaryFloatingPoint>(exactWidth width: T, height: T) { guard let w = Int(exactly: width), let h = Int(exactly: height) else { return nil }; self.init(width: w, height: h) }
    #if canImport(CoreVideo)
    public init(cvPixelBuffer: CVPixelBuffer) { self.init(width: CVPixelBufferGetWidth(cvPixelBuffer), height: CVPixelBufferGetHeight(cvPixelBuffer)) }
    #endif
  }
  public enum BlendMode: Sendable { case darken, lighten, multiply, screen }
  public enum ChannelOrdering: Sendable { case ARGB, RGBA }
  public enum CompositeMode<ComponentType> { case nonpremultiplied, premultiplied, nonpremultipliedToPremultiplied, premultipliedWithConstantAlpha(ComponentType) }
  public enum EdgeMode<PixelType> { case truncateKernel, copyInPlace, extend, fill(backgroundColor: PixelType)
    var flag: vImage_Flags { switch self { case .truncateKernel: 64; case .copyInPlace: 2; case .extend: 8; case .fill: 4 } }
    var color: PixelType? { if case .fill(let c) = self { c } else { nil } }
  }
  public enum FloodFillConnectivity: Sendable { case edges, edgesAndCorners; var number: Int32 { self == .edges ? 4 : 8 } }
  public enum ReflectionAxis: Sendable { case horizontal, vertical }
  public enum ShearDirection: Sendable { case horizontal, vertical }
  public enum Rotation: Sendable { case clockwise0Degrees, clockwise90Degrees, clockwise180Degrees, clockwise270Degrees, counterClockwise0Degrees, counterClockwise90Degrees, counterClockwise180Degrees, counterClockwise270Degrees, angleInDegrees(Float), angleInRadians(Float)
    /// Quarter turns against the clock, or an angle
    var turn: (UInt8?, Float) { switch self { case .clockwise0Degrees, .counterClockwise0Degrees: (0, 0); case .counterClockwise90Degrees, .clockwise270Degrees: (1, 0); case .clockwise180Degrees, .counterClockwise180Degrees: (2, 0); case .clockwise90Degrees, .counterClockwise270Degrees: (3, 0); case .angleInDegrees(let a): (nil, a * .pi / 180); case .angleInRadians(let a): (nil, a) } }
  }
  public enum Gamma: Sendable { case fullPrecision(Float), halfPrecision(Float), fiveOverNineHalfPrecision, nineOverFiveHalfPrecision, fiveOverElevenHalfPrecision, elevenOverFiveHalfPrecision, nineOverElevenHalfPrecision, elevenOverNineHalfPrecision, sRGBForwardHalfPrecision, sRGBReverseHalfPrecision, bt709ForwardHalfPrecision, bt709ReverseHalfPrecision
    func callAsFunction(_ x: Float) -> Float {
      func up(_ g: Float) -> Float { x < 0 ? -powf(-x, g) : powf(x, g) }
      switch self {
      case .fullPrecision(let g), .halfPrecision(let g): return up(g)
      case .fiveOverNineHalfPrecision: return up(5.0 / 9); case .nineOverFiveHalfPrecision: return up(9.0 / 5); case .fiveOverElevenHalfPrecision: return up(5.0 / 11); case .elevenOverFiveHalfPrecision: return up(11.0 / 5); case .nineOverElevenHalfPrecision: return up(9.0 / 11); case .elevenOverNineHalfPrecision: return up(11.0 / 9)
      case .sRGBForwardHalfPrecision: return x < 0.0031308 ? 12.92 * x : 1.055 * powf(x, 1 / 2.4) - 0.055
      case .sRGBReverseHalfPrecision: return x < 0.04045 ? x / 12.92 : powf((x + 0.055) / 1.055, 2.4)
      case .bt709ForwardHalfPrecision: return x < 0.018 ? 4.5 * x : 1.099 * powf(x, 0.45) - 0.099
      case .bt709ReverseHalfPrecision: return x < 0.081 ? x / 4.5 : powf((x + 0.099) / 1.099, 1 / 0.45)
      }
    }
  }
  public struct ConvolutionKernel { public static let gaussian1Dx3: [Float] = [0.25, 0.5, 0.25], gaussian1Dx5: [Float] = [0.0625, 0.25, 0.375, 0.25, 0.0625], gaussian1Dx7: [Float] = [1, 6, 15, 20, 15, 6, 1].map { $0 / 64 } }
  public struct ConvolutionKernel2D<ComponentType> {
    public let values: [ComponentType], width: vImagePixelCount, height: vImagePixelCount
    public init(values: [ComponentType], width: Int, height: Int) { precondition(values.count == width * height, "The kernel needs width * height values"); self.values = values; self.width = UInt(width); self.height = UInt(height) }
    public init(values: [ComponentType], size: Size) { self.init(values: values, width: size.width, height: size.height) }
  }
  public typealias StructuringElement = ConvolutionKernel2D
  public enum MorphologyOperation<ComponentType> {
    case dilate(structuringElement: ConvolutionKernel2D<ComponentType>), erode(structuringElement: ConvolutionKernel2D<ComponentType>), maximize(kernelSize: Size), minimize(kernelSize: Size)
    public var structuringElement: ConvolutionKernel2D<ComponentType>? { switch self { case .dilate(let e), .erode(let e): e; default: nil } }
    public var width: vImagePixelCount { switch self { case .dilate(let e), .erode(let e): e.width; case .maximize(let s), .minimize(let s): UInt(s.width) } }
    public var height: vImagePixelCount { switch self { case .dilate(let e), .erode(let e): e.height; case .maximize(let s), .minimize(let s): UInt(s.height) } }
  }

  /// Memory that lasts as long as a pixel buffer needs it
  final class Memory: @unchecked Sendable { let base: UnsafeMutableRawPointer, owner: Any?; init(bytes: Int) { base = .allocate(byteCount: max(bytes, 1), alignment: 64); memset(base, 0, bytes); owner = nil }; init(_ base: UnsafeMutableRawPointer, owner: Any) { self.base = base; self.owner = owner }; deinit { if owner == nil { base.deallocate() } } }

  public struct PixelBuffer<Format: PixelFormat>: @unchecked Sendable {
    var planes: [vImage_Buffer], keep: [Any], pixelBytes: Int
    init(planes: [vImage_Buffer], keep: [Any], pixelBytes: Int) { self.planes = planes; self.keep = keep; self.pixelBytes = pixelBytes }
    static func fresh(_ w: Int, _ h: Int, _ bytes: Int, _ count: Int = 1) -> Self {
      precondition(w > 0 && h > 0, "A pixel buffer needs a width and a height"); let row = (w * bytes + 63) & ~63, memory = Memory(bytes: row * h * count)
      return Self(planes: (0..<count).map { vImage_Buffer(data: memory.base + $0 * row * h, height: UInt(h), width: UInt(w), rowBytes: row) }, keep: [memory], pixelBytes: bytes)
    }
    public var width: Int { Int(planes[0].width) }
    public var height: Int { Int(planes[0].height) }
    public var size: Size { Size(width: width, height: height) }
    /// Runs a function for each plane
    func each<D>(_ d: PixelBuffer<D>, _ name: String = #function, sameSize: Bool = true, _ body: (UnsafePointer<vImage_Buffer>, UnsafePointer<vImage_Buffer>) -> vImage_Error) {
      precondition(planes.count == d.planes.count, "\(name): the buffers have different numbers of planes"); if sameSize { precondition(size == d.size, "\(name): the source is \(width) by \(height) and the destination \(d.width) by \(d.height)") }
      for i in planes.indices { var a = planes[i], b = d.planes[i]; let error = body(&a, &b); precondition(error == 0, "\(name): vImage error \(error)") }
    }
    /// Runs a function that works on one buffer
    func own(_ name: String = #function, _ body: (UnsafePointer<vImage_Buffer>) -> vImage_Error) { for var p in planes { let error = body(&p); precondition(error == 0, "\(name): vImage error \(error)") } }
    public func copy(to destination: PixelBuffer<Format>) { let bytes = pixelBytes; each(destination) { vImageCopyBuffer($0, $1, bytes, 0) } }
    func region(_ r: CGRect) -> Self {
      let r = r.integral; precondition(r.minX >= 0 && r.minY >= 0 && Int(r.maxX) <= width && Int(r.maxY) <= height && r.width > 0 && r.height > 0, "The region isn't inside the picture")
      return Self(planes: planes.map { vImage_Buffer(data: $0.data + Int(r.minY) * $0.rowBytes + Int(r.minX) * pixelBytes, height: UInt(r.height), width: UInt(r.width), rowBytes: $0.rowBytes) }, keep: keep, pixelBytes: pixelBytes)
    }
    public func withUnsafeRegionOfInterest<R>(_ region: CGRect, _ body: (PixelBuffer<Format>) throws -> R) rethrows -> R { try body(self.region(region)) }
  }
}
/// The memory of a pixel as its components
@inline(__always) func components<P, C, R>(_ pixel: P, _: C.Type, _ body: (UnsafePointer<C>) -> R) -> R { withUnsafeBytes(of: pixel) { body($0.baseAddress!.assumingMemoryBound(to: C.self)) } }

// MARK: One plane
extension vImage.PixelBuffer where Format: SinglePlanePixelFormat {
  public var byteCountPerPixel: Int { pixelBytes }
  public var bytesPerRow: Int { planes[0].rowBytes }
  public func withUnsafePointerToVImageBuffer<R>(_ body: (UnsafePointer<vImage_Buffer>) throws -> R) rethrows -> R { var b = planes[0]; return try body(&b) }
  public func withUnsafeVImageBuffer<R>(_ body: (vImage_Buffer) throws -> R) rethrows -> R { try body(planes[0]) }
}
extension vImage.PixelBuffer where Format: StaticPixelFormat {
  public init(size: vImage.Size, pixelFormat: Format.Type = Format.self) { self = .fresh(size.width, size.height, Format.bitCountPerPixel / 8) }
  public init(width: Int, height: Int, pixelFormat: Format.Type = Format.self) { self = .fresh(width, height, Format.bitCountPerPixel / 8) }
  /// Uses memory of the app's own, which has to stay as long as the buffer.
  public init(data: UnsafeMutableRawPointer, width: Int, height: Int, byteCountPerRow: Int? = nil, pixelFormat: Format.Type = Format.self) {
    let bytes = Format.bitCountPerPixel / 8; self.init(planes: [vImage_Buffer(data: data, height: UInt(height), width: UInt(width), rowBytes: byteCountPerRow ?? width * bytes)], keep: [], pixelBytes: bytes)
  }
  public init<U: Collection>(pixelValues: U, size: vImage.Size, pixelFormat: Format.Type = Format.self) where U.Element == Format.ComponentType {
    self.init(size: size); precondition(pixelValues.count == size.width * size.height * Format.channelCount, "The number of values has to be width * height * channels")
    let row = size.width * Format.channelCount, base = planes[0], n = MemoryLayout<Format.ComponentType>.stride; for (i, v) in pixelValues.enumerated() { (base.data + i / row * base.rowBytes + i % row * n).storeBytes(of: v, as: Format.ComponentType.self) }
  }
  public var channelCount: Int { Format.channelCount }
  /// Components from one row to the next
  public var rowStride: Int { planes[0].rowBytes / (Format.bitCountPerComponent / 8) }
  /// Components in the memory, with the room at the end of each row
  public var count: Int { rowStride * height }
  public var array: [Format.ComponentType] { (0..<height).flatMap { y in UnsafeBufferPointer(start: (planes[0].data + y * planes[0].rowBytes).assumingMemoryBound(to: Format.ComponentType.self), count: width * Format.channelCount) } }
  public func makeArray<U>(of type: U.Type, channelCount: Int) -> [U] { (0..<height).flatMap { y in UnsafeBufferPointer(start: UnsafeRawPointer(planes[0].data + y * planes[0].rowBytes).assumingMemoryBound(to: U.self), count: width * Format.bitCountPerPixel / 8 / MemoryLayout<U>.stride) } }
  public func withUnsafeBufferPointer<R>(_ body: (UnsafeBufferPointer<Format.ComponentType>) throws -> R) rethrows -> R { try body(UnsafeBufferPointer(start: planes[0].data.assumingMemoryBound(to: Format.ComponentType.self), count: count)) }
  public func withUnsafeMutableBufferPointer<R>(_ body: (inout UnsafeMutableBufferPointer<Format.ComponentType>) throws -> R) rethrows -> R { var p = UnsafeMutableBufferPointer(start: planes[0].data.assumingMemoryBound(to: Format.ComponentType.self), count: count); return try body(&p) }
  public func cropped(to region: CGRect) -> vImage.PixelBuffer<Format> { let part = self.region(region), out = Self(size: part.size); part.copy(to: out); return out }
  /// The destination's size says how much is cut out.
  public func crop(at origin: CGPoint, destination: vImage.PixelBuffer<Format>) { region(CGRect(x: origin.x.rounded(), y: origin.y.rounded(), width: CGFloat(destination.width), height: CGFloat(destination.height))).copy(to: destination) }
  /// Each component through a function of numbers from 0 to 1
  func map<D: StaticPixelFormat>(_ d: vImage.PixelBuffer<D>, name: String = #function, _ body: (Float) -> Float) {
    precondition(Format.channelCount == D.channelCount, "\(name): different numbers of channels"); let n = width * Format.channelCount, s = Format.bitCountPerComponent / 8, t = D.bitCountPerComponent / 8
    // Bytes have only 256 values.
    let table: [Float]? = s == 1 ? (0..<256).map { body(Float($0) / 255) } : nil
    each(d, name) { a, b in for y in 0..<Int(a.pointee.height) { let p = a.pointee.data + y * a.pointee.rowBytes, q = b.pointee.data + y * b.pointee.rowBytes; if let table { for i in 0..<n { D._write(table[Int(p.load(fromByteOffset: i, as: UInt8.self))], q + i * t) } } else { for i in 0..<n { D._write(body(Format._read(p + i * s)), q + i * t) } } }; return 0 }
  }
  /// The channels as planes of their own, and back
  func split<P: StaticPixelFormat>(_ to: [vImage.PixelBuffer<P>]) where P.ComponentType == Format.ComponentType {
    precondition(to.count == Format.channelCount, "There have to be as many planes as channels"); let n = Format.channelCount, s = MemoryLayout<Format.ComponentType>.stride
    for (c, d) in to.enumerated() { precondition(d.size == size, "The planes have another size"); for y in 0..<height { let p = planes[0].data + y * planes[0].rowBytes, q = d.planes[0].data + y * d.planes[0].rowBytes; for x in 0..<width { q.storeBytes(of: p.load(fromByteOffset: (x * n + c) * s, as: Format.ComponentType.self), toByteOffset: x * s, as: Format.ComponentType.self) } } }
  }
  func join<P: StaticPixelFormat>(_ from: [vImage.PixelBuffer<P>]) where P.ComponentType == Format.ComponentType {
    precondition(from.count == Format.channelCount, "There have to be as many planes as channels"); let n = Format.channelCount, s = MemoryLayout<Format.ComponentType>.stride
    for (c, d) in from.enumerated() { precondition(d.size == size, "The planes have another size"); for y in 0..<height { let p = planes[0].data + y * planes[0].rowBytes, q = d.planes[0].data + y * d.planes[0].rowBytes; for x in 0..<width { p.storeBytes(of: q.load(fromByteOffset: x * s, as: Format.ComponentType.self), toByteOffset: (x * n + c) * s, as: Format.ComponentType.self) } } }
  }
  /// Picks channels: `from[i]` is the channel that becomes number i, or nil for the highest value.
  func pick<D: StaticPixelFormat>(_ d: vImage.PixelBuffer<D>, _ from: [Int?], full: D.ComponentType) where D.ComponentType == Format.ComponentType {
    let n = Format.channelCount, m = D.channelCount, s = MemoryLayout<Format.ComponentType>.stride
    each(d) { a, b in for y in 0..<Int(a.pointee.height) { let p = a.pointee.data + y * a.pointee.rowBytes, q = b.pointee.data + y * b.pointee.rowBytes; for x in 0..<Int(a.pointee.width) { let old = (0..<n).map { p.load(fromByteOffset: (x * n + $0) * s, as: Format.ComponentType.self) }; for (i, c) in from.enumerated() { q.storeBytes(of: c.map { old[$0] } ?? full, toByteOffset: (x * m + i) * s, as: Format.ComponentType.self) } } }; return 0 }
  }
}
extension vImage.PixelBuffer: AccelerateBuffer where Format: StaticPixelFormat { public typealias Element = Format.ComponentType }
extension vImage.PixelBuffer: AccelerateMutableBuffer where Format: StaticPixelFormat {}

// MARK: Several planes
extension vImage.PixelBuffer where Format: MultiplePlanePixelFormat {
  public typealias Plane = vImage.PixelBuffer<Format.PlanarPixelFormat>
  public init(size: vImage.Size, pixelFormat: Format.Type = Format.self) { self = .fresh(size.width, size.height, Format.bitCountPerPlanarPixel / 8, Format.planeCount) }
  public init(width: Int, height: Int, pixelFormat: Format.Type = Format.self) { self.init(size: .init(width: width, height: height)) }
  /// Shares the memory of the planes.
  public init(planarBuffers: [Plane], pixelFormat: Format.Type = Format.self) { precondition(planarBuffers.count == Format.planeCount, "There have to be \(Format.planeCount) planes"); self.init(planes: planarBuffers.map { $0.planes[0] }, keep: planarBuffers.flatMap(\.keep), pixelBytes: Format.bitCountPerPlanarPixel / 8) }
  var parts: [Plane] { planes.map { Plane(planes: [$0], keep: keep, pixelBytes: pixelBytes) } }
  public func withUnsafePixelBuffer<R>(at index: Int, _ body: (Plane) throws -> R) rethrows -> R { try body(parts[index]) }
  public func withUnsafePixelBuffers<R>(_ body: ([Plane]) throws -> R) rethrows -> R { try body(parts) }
  public func withUnsafeVImageBuffers<R>(_ body: ([vImage_Buffer]) throws -> R) rethrows -> R { try body(planes) }
}

// MARK: Pictures
extension vImage.PixelBuffer where Format: InitializableFromCGImage & StaticPixelFormat {
  /// An empty format is filled in with the picture's own.
  public init(cgImage: CGImage, cgImageFormat: inout vImage_CGImageFormat, pixelFormat: Format.Type = Format.self) throws {
    if cgImageFormat.bitsPerComponent != 0, Int(cgImageFormat.bitsPerPixel) != Format.bitCountPerPixel || Int(cgImageFormat.bitsPerComponent) != Format.bitCountPerComponent { throw vImage.Error.invalidImageFormat }
    self.init(width: cgImage.width, height: cgImage.height); let status = vImageBuffer_InitWithCGImage(&planes[0], &cgImageFormat, nil, cgImage, UInt32(kvImageNoAllocate)); if status != 0 { throw vImage.Error(vImageError: status) }
  }
  /// The picture's colors and order of channels, in this kind of pixels
  public static func makePixelBufferAndCGImageFormat(cgImage: CGImage, pixelFormat: Format.Type = Format.self) throws -> (pixelBuffer: vImage.PixelBuffer<Format>, cgImageFormat: vImage_CGImageFormat) {
    let gray = Format.channelCount < 3, own = cgImage.colorSpace, space = gray ? (own?.model == .monochrome ? own! : CGColorSpaceCreateDeviceGray()) : own?.model == .rgb ? own! : CGColorSpaceCreateDeviceRGB(); var info = Format.channelCount % 2 == 1 ? 0 : (1...6).contains(cgImage.alphaInfo.rawValue) ? cgImage.alphaInfo.rawValue : CGImageAlphaInfo.premultipliedLast.rawValue
    // Numbers of several bytes are little-endian here.
    if Format.bitCountPerComponent == 32 { info |= 0x2100 } else if Format.bitCountPerComponent == 16 { info |= Format.self is any _Halves.Type ? 0x1100 : 0x1000 }
    guard var format = vImage_CGImageFormat(bitsPerComponent: Format.bitCountPerComponent, bitsPerPixel: Format.bitCountPerPixel, colorSpace: space, bitmapInfo: CGBitmapInfo(rawValue: info)) else { throw vImage.Error.invalidImageFormat }
    let buffer = try Self(cgImage: cgImage, cgImageFormat: &format); return (buffer, format)
  }
}
extension vImage.PixelBuffer where Format == vImage.DynamicPixelFormat {
  public static func makeDynamicPixelBufferAndCGImageFormat(cgImage: CGImage) throws -> (pixelBuffer: vImage.PixelBuffer<vImage.DynamicPixelFormat>, cgImageFormat: vImage_CGImageFormat) {
    guard var format = vImage_CGImageFormat(cgImage: cgImage) else { throw vImage.Error.invalidImageFormat }; var out = Self.fresh(cgImage.width, cgImage.height, cgImage.bitsPerPixel / 8); let status = vImageBuffer_InitWithCGImage(&out.planes[0], &format, nil, cgImage, UInt32(kvImageNoAllocate)); if status != 0 { throw vImage.Error(vImageError: status) }; return (out, format)
  }
}
extension vImage.PixelBuffer where Format: SinglePlanePixelFormat {
  public func makeCGImage(cgImageFormat: vImage_CGImageFormat) -> CGImage? { guard Int(cgImageFormat.bitsPerPixel) == pixelBytes * 8 else { return nil }; return try? planes[0].createCGImage(format: cgImageFormat) }
}
#if canImport(CoreVideo)
/// A pixel buffer that stays locked
private final class Locked { let buffer: CVPixelBuffer; init(_ b: CVPixelBuffer) { buffer = b; CVPixelBufferLockBaseAddress(b, []) }; deinit { CVPixelBufferUnlockBaseAddress(buffer, []) } }
extension vImage.PixelBuffer where Format: StaticPixelFormat {
  /// Uses the memory of a plane.
  public init(referencing cvPixelBuffer: CVPixelBuffer, planeIndex: Int = 0, overrideSize: vImage.Size? = nil, pixelFormat: Format.Type = Format.self) {
    let keep = Locked(cvPixelBuffer), b = cvPixelBuffer, flat = CVPixelBufferGetPlaneCount(b) == 0, bytes = Format.bitCountPerPixel / 8
    let w = overrideSize?.width ?? (flat ? CVPixelBufferGetWidth(b) : CVPixelBufferGetWidthOfPlane(b, planeIndex)), h = overrideSize?.height ?? (flat ? CVPixelBufferGetHeight(b) : CVPixelBufferGetHeightOfPlane(b, planeIndex))
    self.init(planes: [vImage_Buffer(data: flat ? CVPixelBufferGetBaseAddress(b) : CVPixelBufferGetBaseAddressOfPlane(b, planeIndex), height: UInt(h), width: UInt(w), rowBytes: flat ? CVPixelBufferGetBytesPerRow(b) : CVPixelBufferGetBytesPerRowOfPlane(b, planeIndex))], keep: [keep], pixelBytes: bytes)
  }
  public init(copying cvPixelBuffer: CVPixelBuffer, cvImageFormat: vImageCVImageFormat, cgImageFormat: inout vImage_CGImageFormat, pixelFormat: Format.Type = Format.self) throws {
    if cgImageFormat.bitsPerComponent == 0 { guard let own = cvImageFormat.picture else { throw vImage.Error.invalidImageFormat }; cgImageFormat = own }; guard Int(cgImageFormat.bitsPerPixel) == Format.bitCountPerPixel else { throw vImage.Error.invalidImageFormat }
    self.init(size: .init(cvPixelBuffer: cvPixelBuffer)); let status = vImageBuffer_InitWithCVPixelBuffer(&planes[0], &cgImageFormat, cvPixelBuffer, cvImageFormat, nil, UInt32(kvImageNoAllocate)); if status != 0 { throw vImage.Error(vImageError: status) }
  }
  public func copy(to cvPixelBuffer: CVPixelBuffer, cvImageFormat: vImageCVImageFormat, cgImageFormat: vImage_CGImageFormat) throws { var a = planes[0], f = cgImageFormat; let status = vImageBuffer_CopyToCVPixelBuffer(&a, &f, cvPixelBuffer, cvImageFormat, nil, 0); if status != 0 { throw vImage.Error(vImageError: status) } }
  /// A pixel buffer of Core Video with the same memory
  public func withCVPixelBuffer(readOnly: Bool, body: (CVPixelBuffer) -> Void) {
    let code: UInt32; switch (Format.channelCount, Format.bitCountPerComponent, Format.self is any _Halves.Type) { case (4, 8, _): code = 32; case (3, 8, _): code = 24; case (1, 8, _): code = 0x4C303038; case (2, 8, _): code = 0x32433038; case (1, 16, true): code = 0x4C303068; case (1, 32, _): code = 0x4C303066; case (2, 32, _): code = 0x32433066; case (2, 16, true): code = 0x32433068; case (4, 16, true): code = 0x52476841; case (4, 32, _): code = 0x52476641; case (4, 16, false): code = 0x62363461; default: code = 0x62313667 }
    var out: CVPixelBuffer?; let b = planes[0]; guard CVPixelBufferCreateWithBytes(nil, width, height, code, b.data, b.rowBytes, nil, nil, nil, &out) == 0, let out else { return }; CVPixelBufferLockBaseAddress(out, readOnly ? .readOnly : []); body(out); CVPixelBufferUnlockBaseAddress(out, readOnly ? .readOnly : [])
  }
}
extension vImageConverter {
  private func views(_ b: CVPixelBuffer, _ frame: any Frame) throws -> [vImage.PixelBuffer<vImage.DynamicPixelFormat>] {
    let keep = Locked(b), n = CVPixelBufferGetPlaneCount(b), all: [(vImage_Buffer, Int)] = n == 0 ? [(vImage_Buffer(data: CVPixelBufferGetBaseAddress(b), height: UInt(CVPixelBufferGetHeight(b)), width: UInt(CVPixelBufferGetWidth(b)), rowBytes: CVPixelBufferGetBytesPerRow(b)), CVPixelBufferGetBytesPerRow(b) / max(CVPixelBufferGetWidth(b), 1))]
      : (0..<n).map { (vImage_Buffer(data: CVPixelBufferGetBaseAddressOfPlane(b, $0), height: UInt(CVPixelBufferGetHeightOfPlane(b, $0)), width: UInt(CVPixelBufferGetWidthOfPlane(b, $0)), rowBytes: CVPixelBufferGetBytesPerRowOfPlane(b, $0)), CVPixelBufferGetBytesPerRowOfPlane(b, $0) / max(CVPixelBufferGetWidthOfPlane(b, $0), 1)) }
    guard all.count == frame.buffers.count else { throw vImage.Error.invalidCVImageFormat }; return all.map { .init(planes: [$0.0], keep: [keep], pixelBytes: $0.1) }
  }
  public func makeCVToCGPixelBuffers(referencing cvPixelBuffer: CVPixelBuffer) throws -> [vImage.PixelBuffer<vImage.DynamicPixelFormat>] { try views(cvPixelBuffer, from) }
  public func makeCGToCVPixelBuffers(referencing cvPixelBuffer: CVPixelBuffer) throws -> [vImage.PixelBuffer<vImage.DynamicPixelFormat>] { try views(cvPixelBuffer, to) }
  public func convert<F1: SinglePlanePixelFormat, F2: SinglePlanePixelFormat>(from source: [vImage.PixelBuffer<F1>], to destination: [vImage.PixelBuffer<F2>]) throws {
    guard source.count == from.buffers.count, destination.count == to.buffers.count else { throw vImage.Error.invalidParameter }; let status = run(source.map { $0.planes[0] }, destination.map { $0.planes[0] }); if status != 0 { throw vImage.Error(vImageError: status) }
  }
  public func convert<Src: PixelFormat, Dest: PixelFormat>(from source: vImage.PixelBuffer<Src>, to destination: vImage.PixelBuffer<Dest>) throws {
    guard source.planes.count == from.buffers.count, destination.planes.count == to.buffers.count else { throw vImage.Error.invalidParameter }; let status = run(source.planes, destination.planes); if status != 0 { throw vImage.Error(vImageError: status) }
  }
}
#endif
