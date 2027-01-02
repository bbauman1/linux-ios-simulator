import Foundation
import Metal

// Filters that an app writes itself, in plain code or with Metal.

public protocol CIImageProcessorInput {
  var region: CGRect { get }
  var bytesPerRow: Int { get }
  var format: CIFormat { get }
  var baseAddress: UnsafeRawPointer { get }
  var metalTexture: (any MTLTexture)? { get }
  var pixelBuffer: CVPixelBuffer? { get }
  /// The same for the same pixels
  var digest: UInt64 { get }
  var roiTileIndex: Int { get }
  var roiTileCount: Int { get }
}
public protocol CIImageProcessorOutput {
  var region: CGRect { get }
  var bytesPerRow: Int { get }
  var format: CIFormat { get }
  var baseAddress: UnsafeMutableRawPointer { get }
  var metalTexture: (any MTLTexture)? { get }
  var metalCommandBuffer: (any MTLCommandBuffer)? { get }
  var pixelBuffer: CVPixelBuffer? { get }
  var digest: UInt64 { get }
  /// Memory for the kernel's own steps, kept under that name until it is done
  func temporaryPixelBuffer(identifier: String, format: OSType, width: Int, height: Int, attributes: [AnyHashable: Any]?) -> CVPixelBuffer?
}
/// Belongs to a sheet and to its texture, whichever lives longer: commands run after a kernel has let go of its inputs.
private final class Memory: @unchecked Sendable {
  let start: UnsafeMutableRawPointer
  init(_ size: Int) { start = .allocate(byteCount: max(size, 1), alignment: 16); memset(start, 0, size) }
  deinit { start.deallocate() }
}
/// A part of a picture in memory, its top row first
private final class Sheet: CIImageProcessorInput {
  let area: Area, format: CIFormat, bytesPerRow: Int, owner: Memory
  var memory: UnsafeMutableRawPointer { owner.start }
  init(_ area: Area, _ format: CIFormat) {
    self.area = area; self.format = format; bytesPerRow = (area.width * format.size + 15) / 16 * 16
    owner = Memory(bytesPerRow * area.height)
  }
  var region: CGRect { CGRect(x: area.x, y: area.y, width: area.width, height: area.height) }
  var baseAddress: UnsafeRawPointer { UnsafeRawPointer(memory) }
  /// The same memory as a texture, for kernels that run Metal
  private(set) lazy var metalTexture: (any MTLTexture)? = {
    let pixel: MTLPixelFormat? = switch format {
    case .RGBA8: .rgba8Unorm; case .BGRA8: .bgra8Unorm; case .RGBAh: .rgba16Float; case .RGBAf: .rgba32Float
    case .R8, .L8: .r8Unorm; case .Rh: .r16Float; case .Rf: .r32Float; case .RG8: .rg8Unorm; case .RGh: .rg16Float; case .RGf: .rg32Float
    default: nil
    }
    guard let pixel, area.width > 0, area.height > 0 else { return nil }
    let d = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: pixel, width: area.width, height: area.height, mipmapped: false)
    d.usage = [.shaderRead, .shaderWrite, .renderTarget]; d.storageMode = .shared
    return MTLCreateSystemDefaultDevice()?.makeBuffer(bytesNoCopy: memory, length: bytesPerRow * area.height, options: .storageModeShared, deallocator: { [owner] _, _ in withExtendedLifetime(owner) {} })?.makeTexture(descriptor: d, offset: 0, bytesPerRow: bytesPerRow)
  }()
  /// The same memory as a pixel buffer
  private(set) lazy var pixelBuffer: CVPixelBuffer? = {
    let pixel: OSType? = switch format {
    case .RGBA8: kCVPixelFormatType_32RGBA; case .BGRA8: kCVPixelFormatType_32BGRA; case .ARGB8: kCVPixelFormatType_32ARGB; case .RGBAh: kCVPixelFormatType_64RGBAHalf; case .RGBAf: kCVPixelFormatType_128RGBAFloat
    case .R8, .L8: kCVPixelFormatType_OneComponent8; case .Rh: kCVPixelFormatType_OneComponent16Half; case .Rf: kCVPixelFormatType_OneComponent32Float
    case .RG8: kCVPixelFormatType_TwoComponent8; case .RGh: kCVPixelFormatType_TwoComponent16Half; case .RGf: kCVPixelFormatType_TwoComponent32Float
    default: nil
    }
    guard let pixel else { return nil }
    var made: CVPixelBuffer?
    CVPixelBufferCreateWithBytes(nil, area.width, area.height, pixel, memory, bytesPerRow, { kept, _ in if let kept { Unmanaged<Memory>.fromOpaque(kept).release() } }, Unmanaged.passRetained(owner).toOpaque(), nil, &made)
    return made
  }()
  var digest: UInt64 {
    var h: UInt64 = 0xcbf2_9ce4_8422_2325
    for y in 0..<area.height { let row = memory + y * bytesPerRow; for x in 0..<(area.width * format.size) { h = (h ^ UInt64(row.load(fromByteOffset: x, as: UInt8.self))) &* 0x100_0000_01b3 } }
    return h
  }
  var roiTileIndex = 0, roiTileCount = 1
  var temporary: [String: CVPixelBuffer] = [:]
  /// Made when a kernel asks for it, and run once the kernel is done
  private(set) lazy var commands: (any MTLCommandBuffer)? = { asked = true; return Sheet.queue?.makeCommandBuffer() }()
  private var asked = false
  private nonisolated(unsafe) static let queue = MTLCreateSystemDefaultDevice()?.makeCommandQueue()
  func run() { if asked, let commands { if commands.status.rawValue < MTLCommandBufferStatus.committed.rawValue { commands.commit() }; commands.waitUntilCompleted() } }
  var pixels: Pixels { Pixels(area) { [self] x, y in format.read(memory + (area.y + area.height - 1 - y) * bytesPerRow + (x - area.x) * format.size) } }
}
private struct Out: CIImageProcessorOutput {
  let sheet: Sheet
  var region: CGRect { sheet.region }
  var bytesPerRow: Int { sheet.bytesPerRow }
  var format: CIFormat { sheet.format }
  var baseAddress: UnsafeMutableRawPointer { sheet.memory }
  var metalTexture: (any MTLTexture)? { sheet.metalTexture }
  var metalCommandBuffer: (any MTLCommandBuffer)? { sheet.commands }
  var pixelBuffer: CVPixelBuffer? { sheet.pixelBuffer }
  var digest: UInt64 { sheet.digest }
  func temporaryPixelBuffer(identifier: String, format: OSType, width: Int, height: Int, attributes: [AnyHashable: Any]?) -> CVPixelBuffer? {
    if let known = sheet.temporary[identifier] { return known }
    var made: CVPixelBuffer?; CVPixelBufferCreate(nil, width, height, format, attributes.map { $0 as NSDictionary }, &made); sheet.temporary[identifier] = made; return made
  }
}

open class CIImageProcessorKernel: NSObject {
  open class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, output: any CIImageProcessorOutput) throws {}
  open class func roi(forInput input: Int32, arguments: [String: Any]?, outputRect: CGRect) -> CGRect { outputRect }
  open class func formatForInput(at input: Int32) -> CIFormat { .RGBAh }
  open class var outputFormat: CIFormat { .RGBAh }
  open class var outputIsOpaque: Bool { false }
  open class var synchronizeInputs: Bool { true }
  open class func outputFormat(at index: Int32, arguments: [String: Any]?) -> CIFormat { outputFormat }
  open class func process(with inputs: [any CIImageProcessorInput]?, arguments: [String: Any]?, outputs: [any CIImageProcessorOutput]) throws {}
  /// The parts of an input that one part of the output needs. The kernel gets them one after the other, as inputs of their own.
  open class func roiTileArray(forInput input: Int32, arguments: [String: Any]?, outputRect: CGRect) -> [CIVector] { [] }

  private class func sources(_ inputs: [CIImage]?, _ arguments: [String: Any]?, _ rect: CGRect) -> [Sheet] {
    (inputs ?? []).enumerated().flatMap { i, image -> [Sheet] in
      let tiles = roiTileArray(forInput: Int32(i), arguments: arguments, outputRect: rect).map(\.cgRectValue)
      let parts = tiles.isEmpty ? [roi(forInput: Int32(i), arguments: arguments, outputRect: rect)] : tiles
      return parts.enumerated().map { n, part in
        let part = Area(part), sheet = Sheet(part, formatForInput(at: Int32(i)))
        write(image.render(part), to: sheet.memory, rowBytes: sheet.bytesPerRow, format: sheet.format) { $0 }
        sheet.roiTileIndex = n; sheet.roiTileCount = parts.count; return sheet
      }
    }
  }
  private class func made(_ area: Area, _ inputs: [CIImage]?, _ arguments: [String: Any]?) -> Pixels {
    let sources = sources(inputs, arguments, CGRect(x: area.x, y: area.y, width: area.width, height: area.height)), out = Sheet(area, outputFormat)
    do { try process(with: inputs == nil ? nil : sources, arguments: arguments, output: Out(sheet: out)); withExtendedLifetime(sources) { out.run() } } catch { return Pixels(area) }
    return out.pixels
  }
  /// The kernel runs when a context draws the picture. If it throws then, that part stays clear.
  open class func apply(withExtent extent: CGRect, inputs: [CIImage]?, arguments: [String: Any]?) throws -> CIImage { CIImage(extent) { made($0, inputs, arguments) } }
  /// The kernel makes one tile after the other, each of them whole.
  open class func apply(tiledExtent tiles: [CIVector], inputs: [CIImage]?, arguments: [String: Any]?) throws -> CIImage {
    let tiles = tiles.map(\.cgRectValue), known = tiles.map { tile in Cache { made(Area(tile), inputs, arguments) } }
    return CIImage(tiles.reduce(.null) { $0.union($1) }) { area in
      let rect = CGRect(x: area.x, y: area.y, width: area.width, height: area.height), wanted = tiles.indices.filter { tiles[$0].intersects(rect) }.map { known[$0].value }
      return Pixels(area) { x, y in for one in wanted where x >= one.area.x && y >= one.area.y && x < one.area.x + one.area.width && y < one.area.y + one.area.height { return one.at(x, y) }; return .zero }
    }
  }
  /// Several pictures that the kernel makes in one go
  open class func apply(withExtents extents: [CIVector], inputs: [CIImage]?, arguments: [String: Any]?) throws -> [CIImage] {
    let extents = extents.map(\.cgRectValue), all = Cache { () -> [Pixels] in
      let sources = sources(inputs, arguments, extents.reduce(.null) { $0.union($1) }), out = extents.enumerated().map { Sheet(Area($1), outputFormat(at: Int32($0), arguments: arguments)) }
      do { try process(with: inputs == nil ? nil : sources, arguments: arguments, outputs: out.map { Out(sheet: $0) }); withExtendedLifetime(sources) { out.forEach { $0.run() } } } catch { return out.map { Pixels($0.area) } }
      return out.map(\.pixels)
    }
    return extents.enumerated().map { i, extent in CIImage(extent, lines: { area in let now = all.value[i]; return { y, to in for x in 0..<area.width { to[x] = now.at(area.x + x, y) } } }) }
  }
}

extension CIFormat {
  /// Bytes for one pixel
  var size: Int {
    switch self {
    case .R8, .A8, .L8: 1
    case .Rh, .RG8, .R16: 2
    case .RGh, .Rf: 4
    case .RGBAh, .RGf, .RGBA16: 8
    case .RGBAf: 16
    default: 4
    }
  }
  /// Which channels it holds, in order
  var channels: [Int] {
    switch self {
    case .R8, .Rh, .Rf, .R16, .L8: [0]
    case .A8: [3]
    case .RG8, .RGh, .RGf: [0, 1]
    case .BGRA8: [2, 1, 0, 3]
    case .ARGB8: [3, 0, 1, 2]
    case .ABGR8: [3, 2, 1, 0]
    default: [0, 1, 2, 3]
    }
  }
  func store(_ v: SIMD4<Float>, _ to: UnsafeMutableRawPointer, _ channels: [Int]) {
    let each = size / channels.count
    for (k, c) in channels.enumerated() {
      switch each {
      case 1: to.storeBytes(of: UInt8((min(max(v[c], 0), 1) * 255).rounded()), toByteOffset: k, as: UInt8.self)
      case 2 where self == .R16 || self == .RGBA16: to.storeBytes(of: UInt16((min(max(v[c], 0), 1) * 65535).rounded()), toByteOffset: k * 2, as: UInt16.self)
      case 2: to.storeBytes(of: half(v[c]), toByteOffset: k * 2, as: UInt16.self)
      default: to.storeBytes(of: v[c], toByteOffset: k * 4, as: Float.self)
      }
    }
  }
  func read(_ from: UnsafeRawPointer) -> SIMD4<Float> {
    let channels = channels, each = size / channels.count; var v = SIMD4<Float>(0, 0, 0, channels.contains(3) ? 0 : 1)
    for (k, c) in channels.enumerated() {
      v[c] = switch each {
      case 1: Float(from.load(fromByteOffset: k, as: UInt8.self)) / 255
      case 2 where self == .R16 || self == .RGBA16: Float(from.loadUnaligned(fromByteOffset: k * 2, as: UInt16.self)) / 65535
      case 2: whole(from.loadUnaligned(fromByteOffset: k * 2, as: UInt16.self))
      default: from.loadUnaligned(fromByteOffset: k * 4, as: Float.self)
      }
    }
    if self == .L8 { v.y = v.x; v.z = v.x }
    return v
  }
}
func half(_ v: Float) -> UInt16 { Float16(v).bitPattern }
func whole(_ v: UInt16) -> Float { Float(Float16(bitPattern: v)) }
func write(_ all: Pixels, to data: UnsafeMutableRawPointer, rowBytes: Int, format: CIFormat, _ change: (SIMD4<Float>) -> SIMD4<Float>) {
  let area = all.area, size = format.size, channels = format.channels
  rows(area.height, area.width) { y in
    let from = (area.height - 1 - y) * area.width, to = data + y * rowBytes
    for x in 0..<area.width { format.store(change(all.data[from + x]), to + x * size, channels) }
  }
}
