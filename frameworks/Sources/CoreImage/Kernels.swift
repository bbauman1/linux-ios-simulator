import Dispatch
import Foundation
import Metal

// An app's own kernels, in Metal or in Core Image's older language. metalc gives each one a `kernel` function that works on
// rows of floats: tapsim_ci_<letters>__<name>, whose letters say what the kernel takes.

public typealias CIKernelROICallback = (Int32, CGRect) -> CGRect

private struct KernelError: CustomNSError, LocalizedError {
  let text: String
  static var errorDomain: String { "CIKernel" }
  var errorCode: Int { 1 }
  var errorDescription: String? { text }
  var errorUserInfo: [String: Any] { [NSLocalizedDescriptionKey: text] }
}

/// A kernel's compiled function. The compiler may still be at work when the kernel is made; drawing waits for it.
final class KernelProgram: @unchecked Sendable {
  let name: String, letters: [Character]
  private let made = DispatchGroup()
  private var state: (any MTLComputePipelineState)?
  private static nonisolated(unsafe) let device = MTLCreateSystemDefaultDevice()
  private static nonisolated(unsafe) let queue = device?.makeCommandQueue()
  private static let work = DispatchQueue(label: "CIKernel", qos: .userInitiated, attributes: .concurrent)
  private static let start = "tapsim_ci_"

  init(name: String, letters: [Character], make: @escaping @Sendable () throws -> any MTLFunction) {
    self.name = name; self.letters = letters
    Self.work.async(group: made) { [self] in
      do { state = try Self.device?.makeComputePipelineState(function: make()) } catch { NSLog("tapsim: the Core Image kernel %@ doesn't work: %@", name, error.localizedDescription) }
    }
  }
  var isWarp: Bool { letters.first == "w" }
  var isGeneral: Bool { letters.contains("s") }
  /// How many arguments the app gives
  var count: Int { letters.dropFirst().filter { !"diu".contains($0) }.count }

  // The library's functions, by the kernels' names
  static func all(in library: any MTLLibrary) -> [(name: String, letters: [Character], full: String)] {
    library.functionNames.compactMap { full in
      guard full.hasPrefix(start), let cut = full.range(of: "__") else { return nil }
      return (String(full[cut.upperBound...]), Array(full[full.index(full.startIndex, offsetBy: start.count)..<cut.lowerBound]), full)
    }
  }
  static func programs(in library: any MTLLibrary) -> [KernelProgram] {
    nonisolated(unsafe) let library = library
    return all(in: library).map { one in KernelProgram(name: one.name, letters: one.letters) { guard let f = library.makeFunction(name: one.full) else { throw KernelError(text: "no function") }; return f } }
  }
  private static let lock = NSLock()
  private nonisolated(unsafe) static var libraries: [Data: any MTLLibrary] = [:]
  /// The app's default.metallib, mostly the same one for each of its kernels
  static func library(_ data: Data) throws -> any MTLLibrary {
    lock.lock(); defer { lock.unlock() }
    if let known = libraries[data] { return known }
    guard let device else { throw KernelError(text: "There is no Metal device.") }
    let new = try data.withUnsafeBytes { try device.makeLibrary(data: DispatchData(bytes: $0) as __DispatchData) }
    libraries[data] = new; return new
  }
  static func compiled(_ source: String) throws -> any MTLLibrary {
    guard let device else { throw KernelError(text: "There is no Metal device.") }
    return try device.makeLibrary(source: source, options: nil)
  }
  /// The kernels of a source in the older language. What they take is read from the source, so that nobody waits for the compiler.
  static func programs(language source: String) -> [KernelProgram] {
    guard let (metal, kernels) = KernelLanguage.metal(source) else { return [] }
    let once = Cache { () -> Result<any MTLLibrary, any Error> in Result { try compiled(metal) } }
    return kernels.compactMap { name in
      guard let letters = KernelLanguage.letters(metal, name) else { return nil }
      nonisolated(unsafe) let once = once
      return KernelProgram(name: name, letters: letters) {
        let library = try once.value.get()
        guard let one = all(in: library).first(where: { $0.name == name }), let f = library.makeFunction(name: one.full) else { throw KernelError(text: "It takes or returns something that Core Image doesn't have.") }
        return f
      }
    }
  }

  enum Argument { case picture(CIImage, nearest: Bool), numbers(SIMD4<Float>), data(Data) }
  /// What the app gave, or nil where that doesn't fit the kernel
  func arguments(_ given: [Any]) -> [Argument]? {
    var out: [Argument] = [], left = given[...]
    for letter in letters.dropFirst() {
      if letter == "d" || letter == "i" || letter == "u" { continue }
      guard let one = left.popFirst() else { NSLog("tapsim: the Core Image kernel %@ takes %ld arguments, and was given %ld", name, count, given.count); return nil }
      let argument: Argument? = switch letter {
      case "s", "c": (one as? CIImage).map { .picture($0, nearest: false) } ?? (one as? CISampler).map { .picture($0.image, nearest: $0.isNearest) }
      case "b": (one as? Data ?? (one as? NSData).map { Data(referencing: $0) }).map { .data($0) }
      default: Self.numbers(one).map { .numbers($0) }
      }
      guard let argument else { NSLog("tapsim: the Core Image kernel %@ was given %@ as argument %ld, which doesn't fit", name, "\(type(of: one))", out.count); return nil }
      out.append(argument)
    }
    return out
  }
  private static func numbers(_ one: Any) -> SIMD4<Float>? {
    switch one {
    case let v as CIColor: unmanaged ? SIMD4(Float(v.red * v.alpha), Float(v.green * v.alpha), Float(v.blue * v.alpha), Float(v.alpha)) : v.premultiplied
    case let v as CIVector: SIMD4(Float(v.x), Float(v.y), Float(v.z), Float(v.w))
    case let v as CGFloat: SIMD4(Float(v), 0, 0, 0)
    case let v as Bool: SIMD4(v ? 1 : 0, 0, 0, 0)
    case let v as any BinaryFloatingPoint: SIMD4(Float(v), 0, 0, 0)
    case let v as any BinaryInteger: SIMD4(Float(v), 0, 0, 0)
    case let v as NSNumber: SIMD4(v.floatValue, 0, 0, 0)
    case let v as CGPoint: SIMD4(Float(v.x), Float(v.y), 0, 0)
    case let v as CGSize: SIMD4(Float(v.width), Float(v.height), 0, 0)
    case let v as CGRect: SIMD4(Float(v.minX), Float(v.minY), Float(v.width), Float(v.height))
    default: nil
    }
  }

  /// Runs the kernel for every pixel of an area.
  func run(_ area: Area, _ arguments: [Argument], _ roi: CIKernelROICallback?) -> Pixels {
    made.wait()
    var out = Pixels(area)
    guard let state, area.width > 0, area.height > 0, let commands = Self.queue?.makeCommandBuffer(), let encoder = commands.makeComputeCommandEncoder(), let device = Self.device else { return out }
    var pictures: [[SIMD4<Float>]] = [], held = [SIMD4<Int32>](repeating: .zero, count: 32), whole = [SIMD4<Float>](repeating: .zero, count: 16), values: [SIMD4<Float>] = [], index: Int32 = 0
    for (letter, argument) in zip(letters.dropFirst().filter { !"diu".contains($0) }, arguments) {
      switch argument {
      case .picture(let image, let nearest):
        let rect = CGRect(x: area.x, y: area.y, width: area.width, height: area.height), asked = letter == "s" ? roi?(index, rect) ?? rect : rect
        // Between pixels the next ones count too
        var part = (letter == "s" ? asked.insetBy(dx: -1, dy: -1) : asked).intersection(image.extent)
        if part.isInfinite || part.width * part.height > 4e8 { part = rect.insetBy(dx: -2000, dy: -2000).intersection(image.extent) }
        let source = part.isNull || part.isEmpty ? Pixels(Area(.zero)) : image.render(Area(part)), k = pictures.count, e = image.extent
        held[k] = SIMD4(Int32(source.area.x), Int32(source.area.y), Int32(source.area.width), Int32(source.area.height)); held[k + 16].x = nearest ? 1 : 0
        whole[k] = e.isInfinite || e.isNull ? SIMD4(-1e6, -1e6, 2e6, 2e6) : SIMD4(Float(e.minX), Float(e.minY), Float(e.width), Float(e.height))
        pictures.append(source.data.isEmpty ? [.zero] : source.data); index += 1
      case .data(let data):
        let size = max((data.count + 15) / 16, 1); var copy = [SIMD4<Float>](repeating: .zero, count: size)
        copy.withUnsafeMutableBytes { _ = data.copyBytes(to: $0) }
        pictures.append(copy)
      case .numbers(let v): values.append(v)
      }
    }
    if values.isEmpty { values.append(.zero) }
    var place = SIMD4(Int32(area.x), Int32(area.y), Int32(area.width), Int32(area.height))
    encoder.setComputePipelineState(state)
    encoder.setBytes(&place, length: 16, index: 1); encoder.setBytes(values, length: values.count * 16, index: 2)
    encoder.setBytes(held, length: 32 * 16, index: 3); encoder.setBytes(whole, length: 16 * 16, index: 4)
    /// Lends one picture after the other to the kernel, without copying
    func lend(_ k: Int) {
      if k == pictures.count {
        out.data.withUnsafeMutableBytes { to in
          encoder.setBuffer(device.makeBuffer(bytesNoCopy: to.baseAddress!, length: to.count, options: .storageModeShared, deallocator: nil), offset: 0, index: 0)
          encoder.dispatchThreads(MTLSize(width: area.width, height: area.height, depth: 1), threadsPerThreadgroup: MTLSize(width: min(area.width, 512), height: 1, depth: 1))
          encoder.endEncoding(); commands.commit(); commands.waitUntilCompleted()
        }
        return
      }
      pictures[k].withUnsafeBytes { from in
        encoder.setBuffer(device.makeBuffer(bytesNoCopy: UnsafeMutableRawPointer(mutating: from.baseAddress!), length: from.count, options: .storageModeShared, deallocator: nil), offset: 0, index: 5 + k); lend(k + 1)
      }
    }
    lend(0)
    return out
  }
}

open class CIKernel: NSObject, @unchecked Sendable {
  var program: KernelProgram!
  open var name: String { program?.name ?? "" }
  override init() { super.init() }
  /// Whether this class can be a kernel like this
  class func fits(_ program: KernelProgram) -> Bool { true }
  public convenience init(functionName: String, fromMetalLibraryData data: Data) throws {
    let all = KernelProgram.programs(in: try KernelProgram.library(data))
    guard let one = all.first(where: { $0.name == functionName }) else { throw KernelError(text: "The library has no Core Image kernel named \(functionName).") }
    guard Self.fits(one) else { throw KernelError(text: "\(functionName) isn't a kernel for \(Self.self).") }
    self.init(); program = one
  }
  /// The pixels are kept as floats here, whatever the format.
  public convenience init(functionName: String, fromMetalLibraryData data: Data, outputPixelFormat format: CIFormat) throws { try self.init(functionName: functionName, fromMetalLibraryData: data) }
  public required convenience init?(source: String) {
    guard let one = KernelProgram.programs(language: source).first, Self.fits(one) else { return nil }
    self.init(); program = one
  }
  public convenience init?(string: String) { self.init(source: string) }
  public class func kernelNames(fromMetalLibraryData data: Data) -> [String] { (try? KernelProgram.library(data)).map { KernelProgram.all(in: $0).map(\.name) } ?? [] }
  private static func made(_ program: KernelProgram) -> CIKernel {
    let kernel = program.isWarp ? CIWarpKernel() : program.isGeneral ? CIKernel() : CIColorKernel()
    kernel.program = program; return kernel
  }
  public class func kernels(withMetalString source: String) throws -> [CIKernel] {
    let all = KernelProgram.programs(in: try KernelProgram.compiled(source))
    if all.isEmpty { throw KernelError(text: "The source has no Core Image kernel.") }
    return all.sorted { a, b in (source.range(of: " \(a.name)(")?.lowerBound ?? source.endIndex) < (source.range(of: " \(b.name)(")?.lowerBound ?? source.endIndex) }.map(made)
  }
  public class func makeKernels(source: String) -> [CIKernel]? { let all = KernelProgram.programs(language: source).map(made); return all.isEmpty ? nil : all }
  open func apply(extent: CGRect, roiCallback: @escaping CIKernelROICallback, arguments: [Any]) -> CIImage? { drawn(extent, roiCallback, arguments) }
  func drawn(_ extent: CGRect, _ roi: CIKernelROICallback?, _ given: [Any]) -> CIImage? {
    guard let program else { return nil }
    if program.isWarp, let image = given.first as? CIImage { return warped(image, extent, Array(given.dropFirst())) }
    guard let arguments = program.arguments(given) else { return nil }
    return CIImage(.infinite) { program.run($0, arguments, roi) }.cropped(to: extent)
  }
  func warped(_ image: CIImage, _ extent: CGRect, _ given: [Any]) -> CIImage? {
    guard let program, program.isWarp, let arguments = program.arguments(given) else { return nil }
    return image.warped(.infinite, places: { area in var places = program.run(area, arguments, nil); for i in places.data.indices { let p = places.data[i]; places.data[i] = Spot(p.x, p.y).place }; return places }).cropped(to: extent)
  }
}
open class CIColorKernel: CIKernel, @unchecked Sendable {
  override class func fits(_ program: KernelProgram) -> Bool { !program.isWarp && !program.isGeneral }
  open func apply(extent: CGRect, arguments: [Any]) -> CIImage? { drawn(extent, nil, arguments) }
}
open class CIWarpKernel: CIKernel, @unchecked Sendable {
  override class func fits(_ program: KernelProgram) -> Bool { program.isWarp }
  open func apply(extent: CGRect, roiCallback: @escaping CIKernelROICallback, image: CIImage, arguments: [Any]) -> CIImage? { warped(image, extent, arguments) }
}

open class CIBlendKernel: CIColorKernel, @unchecked Sendable {
  private var mix: ((CIImage, CIImage) -> CIImage)?
  private var own = ""
  open override var name: String { mix == nil ? super.name : own }
  private static func filter(_ name: String, _ filter: String, swapped: Bool = false) -> CIBlendKernel {
    make(name) { a, b in let (top, under) = swapped ? (b, a) : (a, b); return top.applyingFilter(filter, parameters: [kCIInputBackgroundImageKey: under]) }
  }
  private static func make(_ name: String, _ mix: @escaping (CIImage, CIImage) -> CIImage) -> CIBlendKernel { let k = CIBlendKernel(); k.own = name; k.mix = mix; return k }
  private static func pixels(_ name: String, _ mix: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> CIBlendKernel { make(name) { $0.blended(with: $1, mix) } }
  /// With `choose` for two plain colors, the upper one first
  private static func colors(_ name: String, _ choose: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> CIBlendKernel {
    pixels(name) { s, b in
      if s.w <= 0 { return b }; if b.w <= 0 { return s }
      var out = s * (1 - b.w) + b * (1 - s.w) + choose(s / s.w, b / b.w) * (s.w * b.w); out.w = s.w + b.w - s.w * b.w; return out
    }
  }
  private static func luma(_ c: SIMD4<Float>) -> Float { c.x * 0.2126 + c.y * 0.7152 + c.z * 0.0722 }

  // One closure in each line: two in the same `static let` become one and the same with Swift 6.3.
  public static let componentAdd = pixels("componentAdd") { $0 + $1 }
  public static let componentMultiply = pixels("componentMultiply") { $0 * $1 }
  public static let componentMin = pixels("componentMin") { pointwiseMin($0, $1) }
  public static let componentMax = pixels("componentMax") { pointwiseMax($0, $1) }
  public static let clear = pixels("clear") { _, _ in .zero }
  public static let source = pixels("source") { s, _ in s }
  public static let destination = pixels("destination") { _, b in b }
  public static let sourceOver = filter("sourceOver", "CISourceOverCompositing"), destinationOver = filter("destinationOver", "CISourceOverCompositing", swapped: true)
  public static let sourceIn = filter("sourceIn", "CISourceInCompositing"), destinationIn = filter("destinationIn", "CISourceInCompositing", swapped: true)
  public static let sourceOut = filter("sourceOut", "CISourceOutCompositing"), destinationOut = filter("destinationOut", "CISourceOutCompositing", swapped: true)
  public static let sourceAtop = filter("sourceAtop", "CISourceAtopCompositing"), destinationAtop = filter("destinationAtop", "CISourceAtopCompositing", swapped: true)
  public static let exclusiveOr = pixels("exclusiveOr") { $0 * (1 - $1.w) + $1 * (1 - $0.w) }
  public static let multiply = filter("multiply", "CIMultiplyBlendMode"), screen = filter("screen", "CIScreenBlendMode"), overlay = filter("overlay", "CIOverlayBlendMode")
  public static let darken = filter("darken", "CIDarkenBlendMode"), lighten = filter("lighten", "CILightenBlendMode")
  public static let colorDodge = filter("colorDodge", "CIColorDodgeBlendMode"), colorBurn = filter("colorBurn", "CIColorBurnBlendMode")
  public static let hardLight = filter("hardLight", "CIHardLightBlendMode"), softLight = filter("softLight", "CISoftLightBlendMode")
  public static let difference = filter("difference", "CIDifferenceBlendMode"), exclusion = filter("exclusion", "CIExclusionBlendMode")
  public static let hue = filter("hue", "CIHueBlendMode"), saturation = filter("saturation", "CISaturationBlendMode"), color = filter("color", "CIColorBlendMode"), luminosity = filter("luminosity", "CILuminosityBlendMode")
  public static let subtract = filter("subtract", "CISubtractBlendMode"), divide = filter("divide", "CIDivideBlendMode")
  public static let linearBurn = filter("linearBurn", "CILinearBurnBlendMode"), linearDodge = filter("linearDodge", "CILinearDodgeBlendMode"), linearLight = filter("linearLight", "CILinearLightBlendMode")
  public static let vividLight = filter("vividLight", "CIVividLightBlendMode"), pinLight = filter("pinLight", "CIPinLightBlendMode")
  public static let hardMix = colors("hardMix") { s, b in SIMD4(s.x + b.x >= 1 ? 1 : 0, s.y + b.y >= 1 ? 1 : 0, s.z + b.z >= 1 ? 1 : 0, 1) }
  public static let darkerColor = colors("darkerColor") { luma($0) <= luma($1) ? $0 : $1 }
  public static let lighterColor = colors("lighterColor") { luma($0) >= luma($1) ? $0 : $1 }

  open func apply(foreground: CIImage, background: CIImage) -> CIImage? { mix?(foreground, background) ?? drawn(foreground.extent.union(background.extent), nil, [foreground, background]) }
  /// The colors are mixed in the working color space here.
  open func apply(foreground: CIImage, background: CIImage, colorSpace: CGColorSpace) -> CIImage? { apply(foreground: foreground, background: background) }
}

open class CISampler: NSObject, @unchecked Sendable {
  let image: CIImage, isNearest: Bool
  open var definition: CIFilterShape { CIFilterShape(rect: extent) }
  open var extent: CGRect { image.extent }
  public convenience init(image: CIImage) { self.init(image: image, options: nil) }
  public init(image: CIImage, options: [AnyHashable: Any]? = nil) {
    var image = image
    if let m = options?[kCISamplerAffineMatrix] as? CGAffineTransform { image = image.transformed(by: m) }
    else if let m = options?[kCISamplerAffineMatrix] as? [NSNumber], m.count == 6 { let v = m.map { CGFloat($0.doubleValue) }; image = image.transformed(by: CGAffineTransform(a: v[0], b: v[1], c: v[2], d: v[3], tx: v[4], ty: v[5])) }
    if options?[kCISamplerWrapMode] as? String == kCISamplerWrapClamp { image = image.clampedToExtent() }
    self.image = image; isNearest = options?[kCISamplerFilterMode] as? String == kCISamplerFilterNearest
  }
}
/// A rectangle. Shapes that aren't one become the rectangle around them, or with `interior` inside.
open class CIFilterShape: NSObject, NSCopying, @unchecked Sendable {
  public let extent: CGRect
  public init(rect: CGRect) { extent = rect }
  public func copy(with zone: NSZone? = nil) -> Any { self }
  open func insetBy(x: Int32, y: Int32) -> CIFilterShape { .init(rect: extent.insetBy(dx: CGFloat(x), dy: CGFloat(y))) }
  open func intersect(with other: CIFilterShape) -> CIFilterShape { intersect(with: other.extent) }
  open func intersect(with rect: CGRect) -> CIFilterShape { .init(rect: extent.intersection(rect)) }
  open func union(with other: CIFilterShape) -> CIFilterShape { union(with: other.extent) }
  open func union(with rect: CGRect) -> CIFilterShape { .init(rect: extent.union(rect)) }
  open func transform(by m: CGAffineTransform, interior: Bool) -> CIFilterShape {
    if extent.isInfinite || !interior || m.b == 0 && m.c == 0 { return .init(rect: extent.isInfinite ? extent : extent.applying(m)) }
    let box = extent.applying(m), k = (abs(m.a) + abs(m.c)) * (abs(m.b) + abs(m.d)) == 0 ? 0 : abs(m.a * m.d - m.b * m.c) / ((abs(m.a) + abs(m.c)) * (abs(m.b) + abs(m.d)))
    return .init(rect: box.insetBy(dx: box.width * (1 - k.squareRoot()) / 2, dy: box.height * (1 - k.squareRoot()) / 2))
  }
}

/// Keeps what was drawn last, for feedback and painting.
open class CIImageAccumulator: NSObject, @unchecked Sendable {
  public let extent: CGRect, format: CIFormat
  private var pixels: Pixels
  public init?(extent: CGRect, format: CIFormat) { if extent.isInfinite || extent.isEmpty { return nil }; self.extent = extent; self.format = format; pixels = Pixels(Area(extent)) }
  public convenience init?(extent: CGRect, format: CIFormat, colorSpace: CGColorSpace) { self.init(extent: extent, format: format) }
  open func image() -> CIImage { let now = pixels; return CIImage(extent, lines: { area in { y, to in for x in 0..<area.width { to[x] = now.at(area.x + x, y) } } }) }
  open func setImage(_ image: CIImage) { pixels = image.render(Area(extent)) }
  open func setImage(_ image: CIImage, dirtyRect: CGRect) {
    let part = dirtyRect.intersection(extent); if part.isNull || part.isEmpty { return }
    let new = image.render(Area(part)), a = new.area, all = pixels.area
    for y in a.y..<(a.y + a.height) where y >= all.y && y < all.y + all.height { for x in a.x..<(a.x + a.width) where x >= all.x && x < all.x + all.width { pixels.data[(y - all.y) * all.width + x - all.x] = new.at(x, y) } }
  }
  open func clear() { pixels = Pixels(Area(extent)) }
}

extension CIFilter {
  /// Draws a kernel with samplers, pictures and numbers. The options can name the part: kCIApplyOptionExtent, four numbers, or kCIApplyOptionDefinition.
  public func apply(_ kernel: CIKernel, arguments: [Any]? = nil, options: [String: Any]? = nil) -> CIImage? {
    let given = arguments ?? [], pictures = given.compactMap { ($0 as? CIImage)?.extent ?? ($0 as? CISampler)?.extent }
    var extent = pictures.first.map { pictures.dropFirst().reduce($0) { $0.union($1) } } ?? .infinite
    if let v = (options?[kCIApplyOptionExtent] as? CIVector)?.cgRectValue { extent = v } else if let n = options?[kCIApplyOptionExtent] as? [NSNumber], n.count == 4 { extent = CGRect(x: n[0].doubleValue, y: n[1].doubleValue, width: n[2].doubleValue, height: n[3].doubleValue) }
    else if let shape = options?[kCIApplyOptionDefinition] as? CIFilterShape { extent = shape.extent }
    return kernel.drawn(extent, { _, rect in rect.insetBy(dx: -64, dy: -64) }, given)
  }
}
