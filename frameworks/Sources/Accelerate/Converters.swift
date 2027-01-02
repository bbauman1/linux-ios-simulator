#if canImport(CoreVideo)
import CoreGraphics
import CoreVideo
import Foundation

// vImageConverter: from any picture in memory to any other, with its order of channels, its depth, its alpha and its color space, and to and from the pixels of video.

public let kvImageInternalError = -21776, kvImageInvalidRowBytes = -21777, kvImageInvalidImageFormat = -21778, kvImageColorSyncIsAbsent = -21779, kvImageOutOfPlaceOperationRequired = -21780
public let kvImageInvalidImageObject = -21781, kvImageInvalidCVImageFormat = -21782, kvImageUnsupportedConversion = -21783, kvImageCoreVideoIsAbsent = -21784
/// What a video format still needs before it can be converted
public let kvImageCVImageFormat_NoError = 0, kvImageCVImageFormat_ColorSpace = 1, kvImageCVImageFormat_ChromaSiting = 2, kvImageCVImageFormat_ConversionMatrix = 3, kvImageCVImageFormat_VideoChannelDescription = 4, kvImageCVImageFormat_AlphaIsOneHint = 5
public typealias vImageCVImageFormatError = Int
public typealias vImageMatrixType = UInt32
public let kvImageMatrixType_None = 0, kvImageMatrixType_ARGBToYpCbCrMatrix = 1
public typealias vImageBufferTypeCode = UInt32
public let kvImageBufferTypeCode_EndOfList = 0, kvImageBufferTypeCode_ColorSpaceChannel1 = 1, kvImageBufferTypeCode_ColorSpaceChannel2 = 2, kvImageBufferTypeCode_ColorSpaceChannel3 = 3, kvImageBufferTypeCode_ColorSpaceChannel4 = 4, kvImageBufferTypeCode_ColorSpaceChannel5 = 5, kvImageBufferTypeCode_ColorSpaceChannel6 = 6, kvImageBufferTypeCode_ColorSpaceChannel7 = 7, kvImageBufferTypeCode_ColorSpaceChannel8 = 8
public let kvImageBufferTypeCode_ColorSpaceChannel9 = 9, kvImageBufferTypeCode_ColorSpaceChannel10 = 10, kvImageBufferTypeCode_ColorSpaceChannel11 = 11, kvImageBufferTypeCode_ColorSpaceChannel12 = 12, kvImageBufferTypeCode_ColorSpaceChannel13 = 13, kvImageBufferTypeCode_ColorSpaceChannel14 = 14, kvImageBufferTypeCode_ColorSpaceChannel15 = 15, kvImageBufferTypeCode_ColorSpaceChannel16 = 16
public let kvImageBufferTypeCode_Alpha = 17, kvImageBufferTypeCode_Indexed = 18, kvImageBufferTypeCode_CVPixelBuffer_YCbCr = 19, kvImageBufferTypeCode_Luminance = 20, kvImageBufferTypeCode_Chroma = 21, kvImageBufferTypeCode_Cb = 22, kvImageBufferTypeCode_Cr = 23, kvImageBufferTypeCode_CGFormat = 24, kvImageBufferTypeCode_Chunky = 25, kvImageBufferTypeCode_UniqueFormatCount = 26
public let kvImageBufferTypeCode_Monochrome = 1, kvImageBufferTypeCode_RGB_Red = 1, kvImageBufferTypeCode_RGB_Green = 2, kvImageBufferTypeCode_RGB_Blue = 3, kvImageBufferTypeCode_CMYK_Cyan = 1, kvImageBufferTypeCode_CMYK_Magenta = 2, kvImageBufferTypeCode_CMYK_Yellow = 3, kvImageBufferTypeCode_CMYK_Black = 4
public let kvImageBufferTypeCode_XYZ_X = 1, kvImageBufferTypeCode_XYZ_Y = 2, kvImageBufferTypeCode_XYZ_Z = 3, kvImageBufferTypeCode_LAB_L = 1, kvImageBufferTypeCode_LAB_A = 2, kvImageBufferTypeCode_LAB_B = 3

/// How pixels in memory become alpha, red, green and blue from 0 to 1, and back
protocol Frame { var buffers: [UInt32] { get }; func get(_ from: [vImage_Buffer], _ x: Int, _ y: Int) -> Four; func put(_ p: Four, _ to: [vImage_Buffer], _ x: Int, _ y: Int) }

// MARK: Core Graphics' formats
struct Bitmap: Frame {
  enum Kind { case bytes, words, halves, floats, b555, b565, b101010 }
  let kind: Kind, spots: SIMD4<Int>, size: Int, swaps: Bool, isGray: Bool, planes: Bool, buffers: [UInt32]
  /// Multiplied by alpha, and whether there is an alpha at all
  let multiplied: Bool, hasAlpha: Bool, decode: [Float]?
  init?(_ f: vImage_CGImageFormat) {
    let info = f.bitmapInfo.rawValue, alpha = info & 0x1F, order = info & 0x7000, isFloat = info & 0xF00 == 0x100, packed = info & 0xF0000, bits = Int(f.bitsPerComponent), all = Int(f.bitsPerPixel); guard bits > 0, all > 0 else { return nil }
    let space = f.colorSpace?.takeUnretainedValue(); isGray = space?.model == .monochrome; guard isGray || space == nil || space?.model == .rgb else { return nil }; let colors = isGray ? 1 : 3
    hasAlpha = (1...4).contains(alpha) || alpha == 7; multiplied = alpha == 1 || alpha == 2; let first = alpha == 2 || alpha == 4 || alpha == 6; let extra = alpha != 0 && alpha != 7 ? 1 : 0; guard alpha != 7 else { return nil }
    if let d = f.decode { decode = (0..<2 * colors).map { Float(d[$0]) } } else { decode = nil }
    if all == 16, bits == 5 { kind = packed == 0x20000 ? .b565 : .b555; spots = first ? .init(0, 1, 2, 3) : .init(3, 0, 1, 2); size = 2; swaps = order == 0x3000 || order == 0; planes = false; buffers = [24]; return }
    if all == 32, bits == 10 { kind = .b101010; spots = first ? .init(0, 1, 2, 3) : .init(3, 0, 1, 2); size = 4; swaps = order != 0x2000; planes = false; buffers = [24]; return }
    switch (bits, isFloat) { case (8, false): kind = .bytes; case (16, false): kind = .words; case (16, true): kind = .halves; case (32, true): kind = .floats; default: return nil }
    planes = all == bits && colors + extra > 1; let count = all / bits; guard planes || count >= colors + (extra == 1 && hasAlpha ? 1 : 0) else { return nil }
    size = planes ? bits / 8 : all / 8
    var at = isGray ? SIMD4<Int>(extra == 1 ? (first ? 0 : 1) : -1, 0, 0, 0) : SIMD4<Int>(extra == 1 ? (first ? 0 : 3) : -1, 0, 1, 2)
    if first, extra == 1 { for i in 1..<4 { at[i] += 1 } }
    // The order of the bytes in a number turns pixels of four bytes around, and pairs of them.
    if bits == 8, !planes, count == 4, order == 0x2000 { for i in 0..<4 where at[i] >= 0 { at[i] = 3 - at[i] } } else if bits == 8, !planes, count % 2 == 0, order == 0x1000 { for i in 0..<4 where at[i] >= 0 { at[i] ^= 1 } }
    if !hasAlpha { at[0] = at[0] >= 0 && extra == 1 ? -2 - at[0] : -1 }; spots = at
    swaps = bits == 16 ? order != 0x1000 : bits == 32 ? order != 0x2000 : false
    buffers = planes ? (0..<(colors + extra)).map { i in first && extra == 1 ? (i == 0 ? 17 : UInt32(i)) : i < colors ? UInt32(i + 1) : 17 } : [24]
  }
  @inline(__always) private func one(_ p: UnsafeRawPointer) -> Float {
    switch kind {
    case .bytes: return Float(p.load(as: UInt8.self)) / 255
    case .words: let v = p.loadUnaligned(as: UInt16.self); return Float(swaps ? v.byteSwapped : v) / 65535
    case .halves: let v = p.loadUnaligned(as: UInt16.self); return Float(Float16(bitPattern: swaps ? v.byteSwapped : v))
    default: let v = p.loadUnaligned(as: UInt32.self); return Float(bitPattern: swaps ? v.byteSwapped : v)
    }
  }
  @inline(__always) private func store(_ x: Float, _ p: UnsafeMutableRawPointer) {
    switch kind {
    case .bytes: Byte.store(x * 255, p)
    case .words: let v = UInt16(near(min(max(x, 0), 1) * 65535)); p.storeBytes(of: swaps ? v.byteSwapped : v, as: UInt16.self)
    case .halves: let v = Float16(x).bitPattern; p.storeBytes(of: swaps ? v.byteSwapped : v, as: UInt16.self)
    default: p.storeBytes(of: swaps ? x.bitPattern.byteSwapped : x.bitPattern, as: UInt32.self)
    }
  }
  /// Widths and places of alpha, red, green and blue in a packed number
  private var tight: (SIMD4<Int>, SIMD4<Int>) {
    switch kind {
    case .b565: (.init(0, 5, 6, 5), .init(0, 11, 5, 0))
    case .b555: spots[0] == 0 ? (.init(1, 5, 5, 5), .init(15, 10, 5, 0)) : (.init(1, 5, 5, 5), .init(0, 11, 6, 1))
    default: spots[0] == 0 ? (.init(2, 10, 10, 10), .init(30, 20, 10, 0)) : (.init(2, 10, 10, 10), .init(0, 22, 12, 2))
    }
  }
  func get(_ from: [vImage_Buffer], _ x: Int, _ y: Int) -> Four {
    var out = Four(repeating: 1); let p = from[0].data! + y * from[0].rowBytes + x * size
    switch kind {
    case .b555, .b565, .b101010:
      let w = size == 2 ? Int(swaps ? p.loadUnaligned(as: UInt16.self).byteSwapped : p.loadUnaligned(as: UInt16.self)) : Int(swaps ? p.loadUnaligned(as: UInt32.self).byteSwapped : p.loadUnaligned(as: UInt32.self)), (wide, at) = tight
      for i in 0..<4 where wide[i] > 0 && (i > 0 || hasAlpha) { out[i] = Float(w >> at[i] & (1 << wide[i] - 1)) / Float(1 << wide[i] - 1) }
    default:
      let step = planes ? 0 : MemoryLayout<UInt8>.size * component; for i in 0..<4 where spots[i] >= 0 { out[i] = planes ? one(from[spots[i]].data! + y * from[spots[i]].rowBytes + x * size) : one(p + spots[i] * step) }
    }
    if let decode { for i in 1..<4 { let c = isGray ? 0 : i - 1; out[i] = decode[2 * c] + out[i] * (decode[2 * c + 1] - decode[2 * c]) } }
    if multiplied { let a = out[0]; out = a == 0 ? .zero : out / a; out[0] = a }
    return out
  }
  private var component: Int { switch kind { case .bytes: 1; case .words, .halves: 2; default: 4 } }
  func put(_ p: Four, _ to: [vImage_Buffer], _ x: Int, _ y: Int) {
    var v = p; if multiplied { let a = v[0]; v *= a; v[0] = a }; if let decode { for i in 1..<4 { let c = isGray ? 0 : i - 1, wide = decode[2 * c + 1] - decode[2 * c]; v[i] = wide == 0 ? 0 : (v[i] - decode[2 * c]) / wide } }
    let q = to[0].data! + y * to[0].rowBytes + x * size
    switch kind {
    case .b555, .b565, .b101010:
      let (wide, at) = tight; var w = 0; for i in 0..<4 { let top = 1 << wide[i] - 1; w |= (i == 0 && !hasAlpha ? top : min(max(near(v[i] * Float(top)), 0), top)) << at[i] }
      if size == 2 { let w = UInt16(w); q.storeBytes(of: swaps ? w.byteSwapped : w, as: UInt16.self) } else { let w = UInt32(w); q.storeBytes(of: swaps ? w.byteSwapped : w, as: UInt32.self) }
    default: for i in (isGray ? 0..<2 : 0..<4) { if spots[i] >= 0 { store(v[i], planes ? to[spots[i]].data! + y * to[spots[i]].rowBytes + x * size : q + spots[i] * component) } else if spots[i] < -1, !planes { store(1, q + (-2 - spots[i]) * component) } }
    }
  }
}

// MARK: Formats of video
public struct vImageChannelDescription: Sendable { public var min: CGFloat = 0, zero: CGFloat = 0, full: CGFloat = 0, max: CGFloat = 0; public init() {}; public init(min: CGFloat, zero: CGFloat, full: CGFloat, max: CGFloat) { self.min = min; self.zero = zero; self.full = full; self.max = max } }
private func fourcc(_ s: String) -> UInt32 { s.utf8.reduce(0) { $0 << 8 | UInt32($1) } }
/// What a code of Core Video says: pixels as in Core Graphics, or brightness and color, packed or in planes
private enum Kind { case picture(bits: UInt32, all: UInt32, info: UInt32, gray: Bool), packed(Video, full: Bool, bits: Int), planes(across: Int, down: Int, together: Bool, bits: Int, full: Bool), other }
private let kinds: [UInt32: Kind] = {
  var out: [UInt32: Kind] = [32: .picture(bits: 8, all: 32, info: 4, gray: false), 24: .picture(bits: 8, all: 24, info: 0, gray: false), 16: .picture(bits: 5, all: 16, info: 6 | 0x3000, gray: false), 1: .other, 2: .other, 4: .other, 8: .other, 33: .other, 34: .other, 36: .other, 40: .other]
  func add(_ s: String, _ k: Kind) { out[fourcc(s)] = k }
  add("BGRA", .picture(bits: 8, all: 32, info: 4 | 0x2000, gray: false)); add("RGBA", .picture(bits: 8, all: 32, info: 3, gray: false)); add("ABGR", .picture(bits: 8, all: 32, info: 3 | 0x2000, gray: false)); add("24BG", .other); add("w30r", .other); add("a2vy", .other); for s in ["2C08", "2C0h", "2C0f", "bgg4", "gbr4", "grb4", "rgg4"] { add(s, .other) }
  add("L555", .picture(bits: 5, all: 16, info: 6 | 0x1000, gray: false)); add("5551", .picture(bits: 5, all: 16, info: 3 | 0x1000, gray: false)); add("B565", .picture(bits: 5, all: 16, info: 0x20000 | 0x3000, gray: false)); add("L565", .picture(bits: 5, all: 16, info: 0x20000 | 0x1000, gray: false))
  add("b64a", .picture(bits: 16, all: 64, info: 4 | 0x3000, gray: false)); add("b48r", .picture(bits: 16, all: 48, info: 0x3000, gray: false)); add("b16g", .picture(bits: 16, all: 16, info: 0x3000, gray: true)); add("b32a", .picture(bits: 16, all: 32, info: 3 | 0x3000, gray: true))
  add("R10k", .picture(bits: 10, all: 32, info: 5 | 0x30000 | 0x4000, gray: false)); add("l10r", .picture(bits: 10, all: 32, info: 4 | 0x30000 | 0x2000, gray: false)); add("L008", .picture(bits: 8, all: 8, info: 0, gray: true)); add("L00h", .picture(bits: 16, all: 16, info: 0x1100, gray: true)); add("L00f", .picture(bits: 32, all: 32, info: 0x2100, gray: true))
  for s in ["hdis", "hdep"] { add(s, .picture(bits: 16, all: 16, info: 0x1100, gray: true)) }; for s in ["fdis", "fdep"] { add(s, .picture(bits: 32, all: 32, info: 0x2100, gray: true)) }
  add("RGhA", .picture(bits: 16, all: 64, info: 0x1100 | 3, gray: false)); add("RGfA", .picture(bits: 32, all: 128, info: 0x2100 | 3, gray: false))
  add("2vuy", .packed(.cycb8, full: false, bits: 8)); add("yuvs", .packed(.ycyc8, full: false, bits: 8)); add("yuvf", .packed(.ycyc8, full: true, bits: 8)); add("v216", .packed(.cycy16, full: false, bits: 16)); add("v210", .packed(.v210, full: false, bits: 10))
  add("v308", .packed(.cyc8, full: false, bits: 8)); add("v408", .packed(.cyca8, full: false, bits: 8)); add("r408", .packed(.aycc8, full: false, bits: 8)); add("y408", .packed(.aycc8, full: false, bits: 8)); add("y416", .packed(.aycc16, full: false, bits: 16)); add("v410", .packed(.cyc10, full: false, bits: 10))
  add("y420", .planes(across: 2, down: 2, together: false, bits: 8, full: false)); add("f420", .planes(across: 2, down: 2, together: false, bits: 8, full: true)); add("420v", .planes(across: 2, down: 2, together: true, bits: 8, full: false)); add("420f", .planes(across: 2, down: 2, together: true, bits: 8, full: true))
  add("422v", .planes(across: 2, down: 1, together: true, bits: 8, full: false)); add("422f", .planes(across: 2, down: 1, together: true, bits: 8, full: true)); add("444v", .planes(across: 1, down: 1, together: true, bits: 8, full: false)); add("444f", .planes(across: 1, down: 1, together: true, bits: 8, full: true))
  add("x420", .planes(across: 2, down: 2, together: true, bits: 10, full: false)); add("xf20", .planes(across: 2, down: 2, together: true, bits: 10, full: true)); add("x422", .planes(across: 2, down: 1, together: true, bits: 10, full: false)); add("xf22", .planes(across: 2, down: 1, together: true, bits: 10, full: true)); add("x444", .planes(across: 1, down: 1, together: true, bits: 10, full: false)); add("xf44", .planes(across: 1, down: 1, together: true, bits: 10, full: true))
  return out
}()

public final class vImageCVImageFormat: @unchecked Sendable {
  public let formatCode: UInt32
  var matrix: UnsafeMutablePointer<vImage_ARGBToYpCbCrMatrix>?, siting: CFString?, space: CGColorSpace?, opaque = false, descriptions: [UInt32: UnsafeMutablePointer<vImageChannelDescription>] = [:], names: UnsafeMutablePointer<vImageBufferTypeCode>, count: Int, userData: UnsafeMutableRawPointer?, release: ((vImageCVImageFormat?, UnsafeMutableRawPointer?) -> Void)?
  fileprivate let kind: Kind
  init(_ code: UInt32) {
    formatCode = code; kind = kinds[code] ?? .other; var list: [UInt32] = [], full = false, bits = 8, isVideo = true
    switch kind {
    case .picture(_, _, let info, let gray): let extra = (1...4).contains(info & 0x1F); list = gray ? [1] : [1, 2, 3]; if extra { list.append(17) }; isVideo = false
    case .packed(let v, let f, let b): list = [20, 22, 23]; full = f; bits = b; if v == .aycc8 || v == .cyca8 || v == .aycc16 { list.append(17) }
    case .planes(_, _, _, let b, let f): list = [20, 22, 23]; full = f; bits = b
    case .other: isVideo = false
    }
    count = list.count; names = .allocate(capacity: count + 1); for (i, n) in (list + [0]).enumerated() { names[i] = n }
    let one = CGFloat(1 << (bits - 8)), top = CGFloat(1 << bits - 1)
    for n in list {
      let p = UnsafeMutablePointer<vImageChannelDescription>.allocate(capacity: 1); descriptions[n] = p
      if !isVideo { p.initialize(to: .init(min: 0, zero: 0, full: 1, max: 1)) } else if n == 17 { p.initialize(to: .init(min: 0, zero: 0, full: top, max: top)) } else if n == 20 { p.initialize(to: full ? .init(min: 0, zero: 0, full: top, max: top) : .init(min: 0, zero: 16 * one, full: 235 * one, max: top)) }
      else { p.initialize(to: full ? .init(min: 0, zero: 128 * one, full: top, max: top) : .init(min: 0, zero: 128 * one, full: 240 * one, max: top)) }
    }
  }
  deinit { release?(self, userData); matrix?.deallocate(); names.deallocate(); descriptions.values.forEach { $0.deallocate() } }
  func set(matrix new: vImage_ARGBToYpCbCrMatrix?) { matrix?.deallocate(); matrix = new.map { m in let p = UnsafeMutablePointer<vImage_ARGBToYpCbCrMatrix>.allocate(capacity: 1); p.initialize(to: m); return p } }
  var isSubsampled: Bool { switch kind { case .packed(let v, _, _): v.shared == 2; case .planes(let across, _, _, _, _): across == 2; default: false } }
  var isVideo: Bool { switch kind { case .packed, .planes: true; default: false } }
  /// The first thing that is missing for a conversion
  func missing() -> Int { if case .other = kind { return kvImageInvalidCVImageFormat }; if space == nil { return kvImageCVImageFormat_ColorSpace }; if isVideo, matrix == nil { return kvImageCVImageFormat_ConversionMatrix }; if isSubsampled, siting == nil { return kvImageCVImageFormat_ChromaSiting }; return 0 }
  /// The format of Core Graphics with the same pixels
  var picture: vImage_CGImageFormat? { guard case .picture(let bits, let all, let info, let gray) = kind else { return nil }; let s = space ?? (gray ? CGColorSpaceCreateDeviceGray() : CGColorSpaceCreateDeviceRGB()); space = s; return .init(bitsPerComponent: bits, bitsPerPixel: all, colorSpace: .passUnretained(s), bitmapInfo: .init(rawValue: opaque && (1...4).contains(info & 0x1F) ? info & ~0x1F | (info & 1 == 1 ? 5 : 6) : info), version: 0, decode: nil, renderingIntent: .defaultIntent) }
  var frame: (any Frame)? {
    switch kind {
    case .picture: return picture.flatMap { Bitmap($0) }
    case .packed, .planes:
      guard let m = matrix?.pointee, let y = descriptions[20]?.pointee, let c = descriptions[22]?.pointee else { return nil }
      return Film(kind, m, y, c, opaque: opaque || descriptions[17] == nil)
    case .other: return nil
    }
  }
}
public typealias vImageConstCVImageFormat = vImageCVImageFormat

private struct Film: Frame {
  let kind: Kind, buffers: [UInt32], m: vImage_ARGBToYpCbCrMatrix, back: [Float], y0: Float, yw: Float, c0: Float, cw: Float, opaque: Bool, limits: (Float, Float, Float, Float)
  init(_ kind: Kind, _ m: vImage_ARGBToYpCbCrMatrix, _ y: vImageChannelDescription, _ c: vImageChannelDescription, opaque: Bool) {
    self.kind = kind; self.m = m; self.opaque = opaque; y0 = Float(y.zero); yw = Float(y.full - y.zero); c0 = Float(c.zero); cw = Float(2 * (c.full - c.zero)); limits = (Float(y.min), Float(y.max), Float(c.min), Float(c.max))
    if case .planes(_, _, let together, _, _) = kind { buffers = together ? [20, 21] : [20, 22, 23] } else { buffers = [19] }
    // The inverse of the matrix
    let a = [m.R_Yp, m.G_Yp, m.B_Yp, m.R_Cb, m.G_Cb, m.B_Cb_R_Cr, m.B_Cb_R_Cr, m.G_Cr, m.B_Cr]; func minor(_ i: Int, _ j: Int, _ k: Int, _ l: Int) -> Float { a[i] * a[l] - a[j] * a[k] }
    let all = [minor(4, 5, 7, 8), -minor(1, 2, 7, 8), minor(1, 2, 4, 5), -minor(3, 5, 6, 8), minor(0, 2, 6, 8), -minor(0, 2, 3, 5), minor(3, 4, 6, 7), -minor(0, 1, 6, 7), minor(0, 1, 3, 4)], det = a[0] * all[0] + a[1] * all[3] + a[2] * all[6]; back = all.map { det == 0 ? 0 : $0 / det }
  }
  private func sample(_ b: vImage_Buffer, _ i: Int, _ y: Int, _ bits: Int) -> Float { bits == 8 ? Float(b.data.load(fromByteOffset: y * b.rowBytes + i, as: UInt8.self)) : Float(b.data.loadUnaligned(fromByteOffset: y * b.rowBytes + 2 * i, as: UInt16.self) >> UInt16(16 - bits)) }
  private func store(_ v: Float, _ b: vImage_Buffer, _ i: Int, _ y: Int, _ bits: Int) { let n = min(max(near(v), 0), 1 << bits - 1); if bits == 8 { b.data.storeBytes(of: UInt8(n), toByteOffset: y * b.rowBytes + i, as: UInt8.self) } else { b.data.storeBytes(of: UInt16(n) << UInt16(16 - bits), toByteOffset: y * b.rowBytes + 2 * i, as: UInt16.self) } }
  func get(_ from: [vImage_Buffer], _ x: Int, _ y: Int) -> Four {
    var l: Float, u: Float, v: Float, a: Float = 1
    switch kind {
    case .packed(let video, _, _): let p = video.get(from[0].data! + y * from[0].rowBytes, x); (l, u, v) = (Float(p.y), Float(p.u), Float(p.v)); if let own = p.a, !opaque { a = Float(own) / video.full }
    case .planes(let across, let down, let together, let bits, _): l = sample(from[0], x, y, bits); let cx = x / across, cy = y / down; if together { u = sample(from[1], 2 * cx, cy, bits); v = sample(from[1], 2 * cx + 1, cy, bits) } else { u = sample(from[1], cx, cy, bits); v = sample(from[2], cx, cy, bits) }
    default: return .zero
    }
    let Y = (min(max(l, limits.0), limits.1) - y0) / yw, cb = (min(max(u, limits.2), limits.3) - c0) / cw, cr = (min(max(v, limits.2), limits.3) - c0) / cw
    func row(_ i: Int) -> Float { min(max(back[i] * Y + back[i + 1] * cb + back[i + 2] * cr, 0), 1) }; return Four(a, row(0), row(3), row(6))
  }
  func put(_ p: Four, _ to: [vImage_Buffer], _ x: Int, _ y: Int) {}
  /// Whole rows at once, since pixels share their colors
  func write(_ rows: [[Four]], _ to: [vImage_Buffer], _ y: Int) {
    func light(_ p: Four) -> Float { min(max(y0 + yw * (p[1] * m.R_Yp + p[2] * m.G_Yp + p[3] * m.B_Yp), limits.0), limits.1) }
    func color(_ p: Four) -> (Float, Float) { func one(_ v: Float) -> Float { min(max(c0 + cw * v, limits.2), limits.3) }; return (one(p[1] * m.R_Cb + p[2] * m.G_Cb + p[3] * m.B_Cb_R_Cr), one(p[1] * m.B_Cb_R_Cr + p[2] * m.G_Cr + p[3] * m.B_Cr)) }
    let w = rows[0].count
    switch kind {
    case .packed(let video, _, _):
      let q = to[0].data! + y * to[0].rowBytes; memset(q, 0, video.rowBytes(w))
      for x in 0..<w { let p = rows[0][x], c = video.shared == 1 ? color(p) : x % 2 == 0 ? color((p + rows[0][min(x + 1, w - 1)]) / 2) : nil; video.put(Int32(near(light(p))), c.map { (Int32(near($0.0)), Int32(near($0.1))) }, Int32(near((opaque ? 1 : p[0]) * video.full)), q, x) }
    case .planes(let across, let down, let together, let bits, _):
      for (r, row) in rows.enumerated() { for x in 0..<w { store(light(row[x]), to[0], x, y + r, bits) } }
      for x in 0..<(w + across - 1) / across { var sum = Four.zero; for r in 0..<down { for i in 0..<across { sum += rows[min(r, rows.count - 1)][min(x * across + i, w - 1)] } }; let (u, v) = color(sum / Float(across * down)), cy = y / down; if together { store(u, to[1], 2 * x, cy, bits); store(v, to[1], 2 * x + 1, cy, bits) } else { store(u, to[1], x, cy, bits); store(v, to[2], x, cy, bits) } }
    default: break
    }
  }
  var step: Int { if case .planes(_, let down, _, _, _) = kind { down } else { 1 } }
}

private func keep<T>(_ x: T?) -> Unmanaged<T>? where T: AnyObject { x.map { .passRetained($0) } }
public func vImageCVImageFormat_Create(_ imageFormatType: UInt32, _ matrix: UnsafePointer<vImage_ARGBToYpCbCrMatrix>!, _ cvImageBufferChromaLocation: CFString!, _ baseColorspace: CGColorSpace!, _ alphaIsOneHint: Int32) -> Unmanaged<vImageCVImageFormat>! {
  let f = vImageCVImageFormat(imageFormatType); guard f.count > 0 || kinds[imageFormatType] != nil else { return nil }; f.set(matrix: matrix?.pointee); f.siting = cvImageBufferChromaLocation; f.space = baseColorspace; f.opaque = alphaIsOneHint != 0; return .passRetained(f)
}
public func vImageCVImageFormat_CreateWithCVPixelBuffer(_ buffer: CVPixelBuffer!) -> Unmanaged<vImageCVImageFormat>! {
  guard let buffer else { return nil }; let f = vImageCVImageFormat(CVPixelBufferGetPixelFormatType(buffer)); func text(_ key: CFString) -> String? { CVBufferCopyAttachment(buffer, key, nil) as? String }
  if let name = text(kCVImageBufferYCbCrMatrixKey) {
    if name == kCVImageBufferYCbCrMatrix_ITU_R_601_4 as String { f.set(matrix: kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4.pointee) } else if name == kCVImageBufferYCbCrMatrix_ITU_R_709_2 as String { f.set(matrix: kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2.pointee) }
    else if name.contains("2020") { f.set(matrix: .init(R_Yp: 0.2627, G_Yp: 0.678, B_Yp: 0.0593, R_Cb: -0.13963, G_Cb: -0.36037, B_Cb_R_Cr: 0.5, G_Cr: -0.459786, B_Cr: -0.040214)) } else if name.contains("240M") { f.set(matrix: .init(R_Yp: 0.212, G_Yp: 0.701, B_Yp: 0.087, R_Cb: -0.116, G_Cb: -0.384, B_Cb_R_Cr: 0.5, G_Cr: -0.445, B_Cr: -0.055)) }
  }
  f.siting = text(kCVImageBufferChromaLocationTopFieldKey) as CFString?; f.space = colorSpace(CVBufferCopyAttachment(buffer, kCVImageBufferCGColorSpaceKey, nil)) ?? CVImageBufferGetColorSpace(buffer)?.takeUnretainedValue(); return .passRetained(f)
}
public func vImageCVImageFormat_Copy(_ desc: vImageConstCVImageFormat) -> Unmanaged<vImageCVImageFormat>! { let f = vImageCVImageFormat(desc.formatCode); f.set(matrix: desc.matrix?.pointee); f.siting = desc.siting; f.space = desc.space; f.opaque = desc.opaque; for (k, v) in desc.descriptions { f.descriptions[k]?.pointee = v.pointee }; return .passRetained(f) }
@discardableResult public func vImageCVImageFormat_Retain(_ fmt: vImageCVImageFormat!) -> vImage_Error { if let fmt { _ = Unmanaged.passRetained(fmt) }; return 0 }
public func vImageCVImageFormat_Release(_ fmt: vImageCVImageFormat!) { if let fmt { Unmanaged.passUnretained(fmt).release() } }
public func vImageCVImageFormat_GetFormatCode(_ format: vImageConstCVImageFormat) -> UInt32 { format.formatCode }
public func vImageCVImageFormat_GetChannelCount(_ format: vImageConstCVImageFormat) -> UInt32 { UInt32(format.count) }
public func vImageCVImageFormat_GetChannelNames(_ format: vImageConstCVImageFormat) -> UnsafePointer<vImageBufferTypeCode>! { UnsafePointer(format.names) }
public func vImageCVImageFormat_GetColorSpace(_ format: vImageConstCVImageFormat) -> Unmanaged<CGColorSpace>! { format.space.map { .passUnretained($0) } }
@discardableResult public func vImageCVImageFormat_SetColorSpace(_ format: vImageCVImageFormat, _ colorspace: CGColorSpace!) -> vImage_Error { format.space = colorspace; return 0 }
public func vImageCVImageFormat_GetChromaSiting(_ format: vImageConstCVImageFormat) -> Unmanaged<CFString>! { format.siting.map { .passUnretained($0) } }
@discardableResult public func vImageCVImageFormat_SetChromaSiting(_ format: vImageCVImageFormat, _ siting: CFString!) -> vImage_Error { format.siting = siting; return 0 }
public func vImageCVImageFormat_GetConversionMatrix(_ format: vImageConstCVImageFormat, _ outType: UnsafeMutablePointer<vImageMatrixType>!) -> UnsafeRawPointer! { outType?.pointee = format.matrix == nil ? 0 : 1; return format.matrix.map { UnsafeRawPointer($0) } }
@discardableResult public func vImageCVImageFormat_CopyConversionMatrix(_ format: vImageCVImageFormat, _ matrix: UnsafeRawPointer, _ inType: vImageMatrixType) -> vImage_Error { guard inType == 1 else { return kvImageInvalidParameter }; format.set(matrix: matrix.load(as: vImage_ARGBToYpCbCrMatrix.self)); return 0 }
public func vImageCVImageFormat_GetAlphaHint(_ format: vImageConstCVImageFormat) -> Int32 { format.opaque ? 1 : 0 }
@discardableResult public func vImageCVImageFormat_SetAlphaHint(_ format: vImageCVImageFormat, _ alphaIsOne: Int32) -> vImage_Error { format.opaque = alphaIsOne != 0; return 0 }
public func vImageCVImageFormat_GetChannelDescription(_ format: vImageConstCVImageFormat, _ type: vImageBufferTypeCode) -> UnsafePointer<vImageChannelDescription>! { format.descriptions[type].map { UnsafePointer($0) } }
@discardableResult public func vImageCVImageFormat_CopyChannelDescription(_ format: vImageCVImageFormat, _ desc: UnsafePointer<vImageChannelDescription>, _ type: vImageBufferTypeCode) -> vImage_Error { guard let p = format.descriptions[type] else { return kvImageInvalidParameter }; p.pointee = desc.pointee; return 0 }
public func vImageCVImageFormat_GetUserData(_ format: vImageConstCVImageFormat) -> UnsafeMutableRawPointer! { format.userData }
@discardableResult public func vImageCVImageFormat_SetUserData(_ format: vImageCVImageFormat, _ userData: UnsafeMutableRawPointer!, _ userDataReleaseCallback: ((vImageCVImageFormat?, UnsafeMutableRawPointer?) -> Void)!) -> vImage_Error { format.release?(format, format.userData); format.userData = userData; format.release = userDataReleaseCallback; return 0 }

// MARK: Conversions
public final class vImageConverter: @unchecked Sendable {
  let from: any Frame, to: any Frame, colors: _SimColorMapping?, background: Four?, sources: UnsafeMutablePointer<vImageBufferTypeCode>, results: UnsafeMutablePointer<vImageBufferTypeCode>
  init(_ from: any Frame, _ to: any Frame, _ colors: _SimColorMapping?, _ background: Four?) {
    self.from = from; self.to = to; self.colors = colors?.isIdentity == true ? nil : colors; self.background = background
    func list(_ a: [UInt32]) -> UnsafeMutablePointer<vImageBufferTypeCode> { let p = UnsafeMutablePointer<vImageBufferTypeCode>.allocate(capacity: a.count + 1); for (i, n) in (a + [0]).enumerated() { p[i] = n }; return p }; sources = list(from.buffers); results = list(to.buffers)
  }
  deinit { sources.deallocate(); results.deallocate() }
  func run(_ a: [vImage_Buffer], _ b: [vImage_Buffer]) -> vImage_Error {
    guard a.allSatisfy({ $0.data != nil }), b.allSatisfy({ $0.data != nil }) else { return kvImageNullPointerArgument }; let w = Int(b[0].width), h = Int(b[0].height); guard w <= a[0].width, h <= a[0].height else { return kvImageRoiLargerThanInputBuffer }
    var before = Four(repeating: .nan), after = Four.zero
    func pixel(_ x: Int, _ y: Int) -> Four {
      var p = from.get(a, x, y); if let colors { if p != before { before = p; after = colors.map(p) }; p = after }
      if let background { let t = p[0]; p = p * t + background * (1 - t); p[0] = 1 }; return p
    }
    if let film = to as? Film { for y in stride(from: 0, to: h, by: film.step) { film.write((y..<min(y + film.step, h)).map { r in (0..<w).map { pixel($0, r) } }, b, y) } } else { for y in 0..<h { for x in 0..<w { to.put(pixel(x, y), b, x, y) } } }
    return kvImageNoError
  }
}
private func mapping(_ a: CGColorSpace?, _ b: CGColorSpace?) -> _SimColorMapping? { let device = CGColorSpaceCreateDeviceRGB(); return _SimColorMapping(a ?? device, b ?? device) }
/// Where the result has no alpha, the picture is put on the background, if there is one.
private func under(_ color: UnsafePointer<CGFloat>?, _ a: any Frame, _ b: any Frame) -> Four? { guard let color, (a as? Bitmap)?.hasAlpha ?? true, let b = b as? Bitmap, !b.hasAlpha else { return nil }; return b.isGray ? Four(1, Float(color[0]), Float(color[0]), Float(color[0])) : Four(1, Float(color[0]), Float(color[1]), Float(color[2])) }
public func vImageConverter_CreateWithCGImageFormat(_ srcFormat: UnsafePointer<vImage_CGImageFormat>, _ destFormat: UnsafePointer<vImage_CGImageFormat>, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<vImageConverter>! {
  let a = srcFormat.pointee, b = destFormat.pointee; guard let from = Bitmap(a), let to = Bitmap(b), let colors = mapping(a.colorSpace?.takeUnretainedValue(), b.colorSpace?.takeUnretainedValue()) else { error?.pointee = kvImageInvalidImageFormat; return nil }
  error?.pointee = 0; return .passRetained(vImageConverter(from, to, colors, under(backgroundColor, from, to)))
}
/// The conversion info names the two color spaces.
public func vImageConverter_CreateWithCGColorConversionInfo(_ colorConversionInfoRef: CGColorConversionInfo, _ sFormat: UnsafePointer<vImage_CGImageFormat>, _ dFormat: UnsafePointer<vImage_CGImageFormat>, _ bg: UnsafePointer<CGFloat>!, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<vImageConverter>! {
  guard let from = Bitmap(sFormat.pointee), let to = Bitmap(dFormat.pointee), let colors = mapping(colorConversionInfoRef.source, colorConversionInfoRef.destination) else { error?.pointee = kvImageInvalidImageFormat; return nil }; error?.pointee = 0; return .passRetained(vImageConverter(from, to, colors, under(bg, from, to)))
}
/// ColorSync's code fragments don't exist here.
public func vImageConverter_CreateWithColorSyncCodeFragment(_ codeFragment: CFTypeRef, _ srcFormat: UnsafePointer<vImage_CGImageFormat>, _ destFormat: UnsafePointer<vImage_CGImageFormat>!, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<vImageConverter>! { error?.pointee = kvImageColorSyncIsAbsent; return nil }
public func vImageConverter_CreateForCGToCVImageFormat(_ srcFormat: UnsafePointer<vImage_CGImageFormat>, _ destFormat: vImageCVImageFormat, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<vImageConverter>! {
  let missing = destFormat.missing(); guard missing == 0 else { error?.pointee = missing; return nil }; let a = srcFormat.pointee; guard let from = Bitmap(a), let to = destFormat.frame, let colors = mapping(a.colorSpace?.takeUnretainedValue(), destFormat.space) else { error?.pointee = kvImageUnsupportedConversion; return nil }
  error?.pointee = 0; return .passRetained(vImageConverter(from, to, colors, under(backgroundColor, from, to)))
}
public func vImageConverter_CreateForCVToCGImageFormat(_ srcFormat: vImageCVImageFormat, _ destFormat: UnsafePointer<vImage_CGImageFormat>, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<vImageConverter>! {
  let missing = srcFormat.missing(); guard missing == 0 else { error?.pointee = missing; return nil }; let b = destFormat.pointee; guard let from = srcFormat.frame, let to = Bitmap(b), let colors = mapping(srcFormat.space, b.colorSpace?.takeUnretainedValue()) else { error?.pointee = kvImageUnsupportedConversion; return nil }
  error?.pointee = 0; return .passRetained(vImageConverter(from, to, colors, under(backgroundColor, from, to)))
}
@discardableResult public func vImageConverter_Retain(_ converter: vImageConverter!) -> vImage_Error { if let converter { _ = Unmanaged.passRetained(converter) }; return 0 }
public func vImageConverter_Release(_ converter: vImageConverter!) { if let converter { Unmanaged.passUnretained(converter).release() } }
@discardableResult public func vImageConvert_AnyToAny(_ converter: vImageConverter, _ srcs: UnsafePointer<vImage_Buffer>, _ dests: UnsafePointer<vImage_Buffer>, _ tempBuffer: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; return converter.run((0..<converter.from.buffers.count).map { srcs[$0] }, (0..<converter.to.buffers.count).map { dests[$0] })
}
public func vImageConverter_GetNumberOfSourceBuffers(_ converter: vImageConverter) -> UInt { UInt(converter.from.buffers.count) }
public func vImageConverter_GetNumberOfDestinationBuffers(_ converter: vImageConverter) -> UInt { UInt(converter.to.buffers.count) }
public func vImageConverter_GetSourceBufferOrder(_ converter: vImageConverter) -> UnsafePointer<vImageBufferTypeCode>! { UnsafePointer(converter.sources) }
public func vImageConverter_GetDestinationBufferOrder(_ converter: vImageConverter) -> UnsafePointer<vImageBufferTypeCode>! { UnsafePointer(converter.results) }
/// Pixels of the same size can be converted where they are.
public func vImageConverter_MustOperateOutOfPlace(_ converter: vImageConverter, _ srcs: UnsafePointer<vImage_Buffer>!, _ dests: UnsafePointer<vImage_Buffer>!, _ flags: vImage_Flags) -> vImage_Error {
  guard let a = converter.from as? Bitmap, let b = converter.to as? Bitmap, a.size == b.size, !a.planes, !b.planes else { return kvImageOutOfPlaceOperationRequired }; if let srcs, let dests, srcs[0].data == dests[0].data, srcs[0].rowBytes != dests[0].rowBytes { return kvImageOutOfPlaceOperationRequired }; return 0
}
public func vImageCGImageFormat_IsEqual(_ f1: UnsafePointer<vImage_CGImageFormat>!, _ f2: UnsafePointer<vImage_CGImageFormat>!) -> Bool {
  guard let a = f1?.pointee, let b = f2?.pointee else { return f1 == f2 }; func same(_ x: UnsafePointer<CGFloat>?, _ y: UnsafePointer<CGFloat>?) -> Bool { guard let x, let y else { return x == y }; return (0..<2 * a.componentCount).allSatisfy { x[$0] == y[$0] } }
  return a.bitsPerComponent == b.bitsPerComponent && a.bitsPerPixel == b.bitsPerPixel && a.bitmapInfo == b.bitmapInfo && a.renderingIntent == b.renderingIntent && a.colorSpace?.takeUnretainedValue() == b.colorSpace?.takeUnretainedValue() && same(a.decode, b.decode)
}
public func vImageCGImageFormat_GetComponentCount(_ format: UnsafePointer<vImage_CGImageFormat>) -> UInt32 { let f = format.pointee, alpha = f.bitmapInfo.rawValue & 0x1F; return UInt32(f.colorSpace?.takeUnretainedValue().numberOfComponents ?? 3) + (alpha == 0 ? 0 : 1) }

// MARK: Pixel buffers of Core Video
private func planes(_ b: CVPixelBuffer) -> [vImage_Buffer] {
  if CVPixelBufferGetPlaneCount(b) == 0 { return [.init(data: CVPixelBufferGetBaseAddress(b), height: UInt(CVPixelBufferGetHeight(b)), width: UInt(CVPixelBufferGetWidth(b)), rowBytes: CVPixelBufferGetBytesPerRow(b))] }
  return (0..<CVPixelBufferGetPlaneCount(b)).map { .init(data: CVPixelBufferGetBaseAddressOfPlane(b, $0), height: UInt(CVPixelBufferGetHeightOfPlane(b, $0)), width: UInt(CVPixelBufferGetWidthOfPlane(b, $0)), rowBytes: CVPixelBufferGetBytesPerRowOfPlane(b, $0)) }
}
@discardableResult public func vImageBuffer_InitWithCVPixelBuffer(_ buffer: UnsafeMutablePointer<vImage_Buffer>, _ desiredFormat: UnsafeMutablePointer<vImage_CGImageFormat>, _ cvPixelBuffer: CVPixelBuffer, _ cvImageFormat: vImageCVImageFormat!, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags) -> vImage_Error {
  let own = cvImageFormat ?? vImageCVImageFormat_CreateWithCVPixelBuffer(cvPixelBuffer).takeRetainedValue(); if desiredFormat.pointee.bitsPerComponent == 0, let same = own.picture { desiredFormat.pointee = same }
  if own.space == nil { own.space = CGColorSpaceCreateDeviceRGB() }; var error = 0; guard let converter = vImageConverter_CreateForCVToCGImageFormat(own, desiredFormat, backgroundColor, flags, &error)?.takeRetainedValue() else { return error }
  let size = desiredFormat.pointee.bitsPerPixel, count = converter.to.buffers.count, noMemory = flags & UInt32(kvImageNoAllocate) != 0
  for i in 0..<count { if noMemory { guard buffer[i].data != nil else { return kvImageNullPointerArgument }; continue }; let status = vImageBuffer_Init(buffer + i, UInt(CVPixelBufferGetHeight(cvPixelBuffer)), UInt(CVPixelBufferGetWidth(cvPixelBuffer)), size, flags); if status != 0 { return status } }
  CVPixelBufferLockBaseAddress(cvPixelBuffer, .readOnly); defer { CVPixelBufferUnlockBaseAddress(cvPixelBuffer, .readOnly) }; return converter.run(planes(cvPixelBuffer), (0..<count).map { buffer[$0] })
}
@discardableResult public func vImageBuffer_CopyToCVPixelBuffer(_ buffer: UnsafePointer<vImage_Buffer>, _ bufferFormat: UnsafePointer<vImage_CGImageFormat>, _ cvPixelBuffer: CVPixelBuffer, _ cvImageFormat: vImageCVImageFormat!, _ backgroundColor: UnsafePointer<CGFloat>!, _ flags: vImage_Flags) -> vImage_Error {
  let own = cvImageFormat ?? vImageCVImageFormat_CreateWithCVPixelBuffer(cvPixelBuffer).takeRetainedValue(); if own.space == nil { own.space = bufferFormat.pointee.colorSpace?.takeUnretainedValue() ?? CGColorSpaceCreateDeviceRGB() }
  var error = 0; guard let converter = vImageConverter_CreateForCGToCVImageFormat(bufferFormat, own, backgroundColor, flags, &error)?.takeRetainedValue() else { return error }
  CVPixelBufferLockBaseAddress(cvPixelBuffer, []); defer { CVPixelBufferUnlockBaseAddress(cvPixelBuffer, []) }; return converter.run((0..<converter.from.buffers.count).map { buffer[$0] }, planes(cvPixelBuffer))
}
private func ready(_ buffers: UnsafeMutablePointer<vImage_Buffer>, _ frame: any Frame, _ b: CVPixelBuffer) -> vImage_Error { let all = planes(b); guard all.count == frame.buffers.count else { return kvImageInvalidParameter }; for (i, one) in all.enumerated() { buffers[i] = one }; return 0 }
/// The buffers point into the pixel buffer, which has to stay locked.
@discardableResult public func vImageBuffer_InitForCopyToCVPixelBuffer(_ buffers: UnsafeMutablePointer<vImage_Buffer>, _ converter: vImageConverter, _ pixelBuffer: CVPixelBuffer, _ flags: vImage_Flags) -> vImage_Error { ready(buffers, converter.to, pixelBuffer) }
@discardableResult public func vImageBuffer_InitForCopyFromCVPixelBuffer(_ buffers: UnsafeMutablePointer<vImage_Buffer>, _ converter: vImageConverter, _ pixelBuffer: CVPixelBuffer, _ flags: vImage_Flags) -> vImage_Error { ready(buffers, converter.from, pixelBuffer) }

// MARK: Color spaces from numbers
public struct vImageWhitePoint: Sendable { public var white_x: Float = 0, white_y: Float = 0; public init() {}; public init(white_x: Float, white_y: Float) { self.white_x = white_x; self.white_y = white_y } }
public struct vImageRGBPrimaries: Sendable { public var red_x: Float = 0, green_x: Float = 0, blue_x: Float = 0, white_x: Float = 0, red_y: Float = 0, green_y: Float = 0, blue_y: Float = 0, white_y: Float = 0; public init() {}
  public init(red_x: Float, green_x: Float, blue_x: Float, white_x: Float, red_y: Float, green_y: Float, blue_y: Float, white_y: Float) { self.red_x = red_x; self.green_x = green_x; self.blue_x = blue_x; self.white_x = white_x; self.red_y = red_y; self.green_y = green_y; self.blue_y = blue_y; self.white_y = white_y } }
/// From light to values: c0 · (c1 · light + c2)^gamma + c3 from the cutoff on, and c4 · light + c5 below
public struct vImageTransferFunction: Sendable { public var c0: CGFloat = 0, c1: CGFloat = 0, c2: CGFloat = 0, c3: CGFloat = 0, gamma: CGFloat = 0, cutoff: CGFloat = 0, c4: CGFloat = 0, c5: CGFloat = 0; public init() {}
  public init(c0: CGFloat, c1: CGFloat, c2: CGFloat, c3: CGFloat, gamma: CGFloat, cutoff: CGFloat, c4: CGFloat, c5: CGFloat) { self.c0 = c0; self.c1 = c1; self.c2 = c2; self.c3 = c3; self.gamma = gamma; self.cutoff = cutoff; self.c4 = c4; self.c5 = c5 }
  /// Light for 4,096 values
  var curve: [Double] {
    let (c0, c1, c2, c3, c4, c5, g, cut) = (Double(c0), Double(c1), Double(c2), Double(c3), Double(c4), Double(c5), Double(gamma), Double(cutoff)), edge = c0 * pow(max(c1 * cut + c2, 0), g) + c3
    return (0..<4096).map { i in let v = Double(i) / 4095; if v < edge, c4 != 0 { return min(max((v - c5) / c4, 0), 1) }; return c0 == 0 || c1 == 0 || g == 0 ? v : min(max((pow(max((v - c3) / c0, 0), 1 / g) - c2) / c1, 0), 1) }
  } }
public func vImageCreateRGBColorSpaceWithPrimariesAndTransferFunction(_ primaries: UnsafePointer<vImageRGBPrimaries>, _ tf: UnsafePointer<vImageTransferFunction>, _ intent: CGColorRenderingIntent, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<CGColorSpace>! {
  let p = primaries.pointee; guard p.white_y > 0, p.red_y > 0, p.green_y > 0, p.blue_y > 0 else { error?.pointee = kvImageInvalidParameter; return nil }; error?.pointee = 0
  return .passRetained(._simRGB(primaries: [p.red_x, p.red_y, p.green_x, p.green_y, p.blue_x, p.blue_y].map(Double.init), white: (Double(p.white_x), Double(p.white_y)), curve: tf.pointee.curve))
}
public func vImageCreateMonochromeColorSpaceWithWhitePointAndTransferFunction(_ whitePoint: UnsafePointer<vImageWhitePoint>, _ tf: UnsafePointer<vImageTransferFunction>, _ intent: CGColorRenderingIntent, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>!) -> Unmanaged<CGColorSpace>! { guard whitePoint.pointee.white_y > 0 else { error?.pointee = kvImageInvalidParameter; return nil }; error?.pointee = 0; return .passRetained(._simGray(curve: tf.pointee.curve)) }

// MARK: Swift's names
extension vImage {
  public enum BufferType: Int, Hashable, Sendable {
    case alpha, indexed, YCbCr, luminance, chroma, Cb, Cr, coreGraphics, chunky, monochrome, rgbRed, rgbGreen, rgbBlue, cmykCyan, cmykMagenta, cmykYellow, cmykBlack, xyzX, xyzY, xyzZ, labL, labA, labB
    private static let plain: [Int: Self] = [17: .alpha, 18: .indexed, 19: .YCbCr, 20: .luminance, 21: .chroma, 22: .Cb, 23: .Cr, 24: .coreGraphics, 25: .chunky]
    /// The first channels depend on the kind of color space.
    public init?(bufferTypeCode: Int, model: CGColorSpaceModel? = nil) {
      if let known = Self.plain[bufferTypeCode] { self = known; return }
      let list: [Self]; switch model { case .monochrome?: list = [.monochrome]; case .rgb?: list = [.rgbRed, .rgbGreen, .rgbBlue]; case .cmyk?: list = [.cmykCyan, .cmykMagenta, .cmykYellow, .cmykBlack]; case .XYZ?: list = [.xyzX, .xyzY, .xyzZ]; case .lab?: list = [.labL, .labA, .labB]; default: return nil }
      guard list.indices.contains(bufferTypeCode - 1) else { return nil }; self = list[bufferTypeCode - 1]
    }
    public var bufferTypeCode: vImageBufferTypeCode {
      switch self { case .monochrome, .rgbRed, .cmykCyan, .xyzX, .labL: 1; case .rgbGreen, .cmykMagenta, .xyzY, .labA: 2; case .rgbBlue, .cmykYellow, .xyzZ, .labB: 3; case .cmykBlack: 4; default: UInt32(Self.plain.first { $0.value == self }!.key) }
    }
  }
}
extension vImageCVImageFormat {
  public enum Format: UInt32, Sendable {
    case format128RGBAFloat = 1380410945, format14Bayer_BGGR = 1650943796, format14Bayer_GBRG = 1734505012, format14Bayer_GRBG = 1735549492, format14Bayer_RGGB = 1919379252, format16BE555 = 16
    case format16BE565 = 1110783541, format16Gray = 1647392359, format16LE555 = 1278555445, format16LE5551 = 892679473, format16LE565 = 1278555701, format1IndexedGray_WhiteIsZero = 33
    case format1Monochrome = 1, format24BGR = 842285639, format24RGB = 24, format2Indexed = 2, format2IndexedGray_WhiteIsZero = 34, format30RGB = 1378955371
    case format30RGBLEPackedWideGamut = 1999843442, format32ABGR = 1094862674, format32ARGB = 32, format32AlphaGray = 1647522401, format32BGRA = 1111970369, format32RGBA = 1380401729
    case format420YpCbCr10BiPlanarFullRange = 2019963440, format420YpCbCr10BiPlanarVideoRange = 2016686640, format420YpCbCr8BiPlanarFullRange = 875704422, format420YpCbCr8BiPlanarVideoRange = 875704438, format420YpCbCr8Planar = 2033463856, format420YpCbCr8PlanarFullRange = 1714696752
    case format422YpCbCr10 = 1983000880, format422YpCbCr10BiPlanarFullRange = 2019963442, format422YpCbCr10BiPlanarVideoRange = 2016686642, format422YpCbCr16 = 1983000886, format422YpCbCr8 = 846624121, format422YpCbCr8FullRange = 2037741158
    case format422YpCbCr8_yuvs = 2037741171, format422YpCbCr_4A_8BiPlanar = 1630697081, format4444AYpCbCr16 = 2033463606, format4444AYpCbCr8 = 2033463352, format4444YpCbCrA8 = 1983131704, format4444YpCbCrA8R = 1916022840
    case format444YpCbCr10 = 1983131952, format444YpCbCr10BiPlanarFullRange = 2019963956, format444YpCbCr10BiPlanarVideoRange = 2016687156, format444YpCbCr8 = 1983066168, format48RGB = 1647589490, format4Indexed = 4
    case format4IndexedGray_WhiteIsZero = 36, format64ARGB = 1647719521, format64RGBAHalf = 1380411457, format8Indexed = 8, format8IndexedGray_WhiteIsZero = 40, formatARGB2101010LEPacked = 1815162994
    case formatDepthFloat16 = 1751410032, formatDepthFloat32 = 1717855600, formatDisparityFloat16 = 1751411059, formatDisparityFloat32 = 1717856627, formatOneComponent16Half = 1278226536, formatOneComponent32Float = 1278226534
    case formatOneComponent8 = 1278226488, formatTwoComponent16Half = 843264104, formatTwoComponent32Float = 843264102, formatTwoComponent8 = 843264056
  }
  public enum ChromaSiting: Sendable, CaseIterable { case left, center, topLeft, top, bottomLeft, bottom, dv420
    var name: CFString { switch self { case .left: kCVImageBufferChromaLocation_Left; case .center: kCVImageBufferChromaLocation_Center; case .topLeft: kCVImageBufferChromaLocation_TopLeft; case .top: kCVImageBufferChromaLocation_Top; case .bottomLeft: kCVImageBufferChromaLocation_BottomLeft; case .bottom: kCVImageBufferChromaLocation_Bottom; case .dv420: kCVImageBufferChromaLocation_DV420 } }
  }
  public static func make(buffer: CVPixelBuffer) -> vImageCVImageFormat? { vImageCVImageFormat_CreateWithCVPixelBuffer(buffer)?.takeRetainedValue() }
  /// For formats without YpCbCr
  public static func make(format: Format, colorSpace: CGColorSpace, alphaIsOpaqueHint: Bool = false) -> vImageCVImageFormat? { let f = vImageCVImageFormat_Create(format.rawValue, nil, nil, colorSpace, alphaIsOpaqueHint ? 1 : 0)?.takeRetainedValue(); return f?.isVideo == true ? nil : f }
  public static func make(format: Format, matrix: vImage_ARGBToYpCbCrMatrix, chromaSiting: ChromaSiting, colorSpace: CGColorSpace, alphaIsOpaqueHint: Bool = false) -> vImageCVImageFormat? { var m = matrix; return vImageCVImageFormat_Create(format.rawValue, &m, chromaSiting.name, colorSpace, alphaIsOpaqueHint ? 1 : 0)?.takeRetainedValue() }
  public var channelCount: UInt32 { UInt32(count) }
  public var channels: [vImage.BufferType] { (0..<count).compactMap { .init(bufferTypeCode: Int(names[$0]), model: space?.model ?? (count < 3 ? .monochrome : .rgb)) } }
  public func channelDescription(bufferType: vImage.BufferType) -> vImageChannelDescription? { descriptions[bufferType.bufferTypeCode]?.pointee }
  public var alphaIsOpaqueHint: Bool { get { opaque } set { opaque = newValue } }
  public var colorSpace: CGColorSpace? { get { space } set { space = newValue } }
  public var chromaSiting: ChromaSiting? { get { siting.flatMap { s in ChromaSiting.allCases.first { $0.name as String == s as String } } } set { siting = newValue?.name } }
}
extension vImageConverter {
  private static func made(_ body: (UnsafeMutablePointer<vImage_Error>) -> Unmanaged<vImageConverter>?) throws -> vImageConverter {
    var error = 0; if let c = body(&error) { return c.takeRetainedValue() }
    // The small numbers say what a video format lacks.
    throw error > 0 ? vImage.Error.invalidCVImageFormat : vImage.Error(vImageError: error)
  }
  public static func make(sourceFormat: vImage_CGImageFormat, destinationFormat: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws -> vImageConverter { var a = sourceFormat, b = destinationFormat; return try made { vImageConverter_CreateWithCGImageFormat(&a, &b, nil, flags.flags, $0) } }
  public static func make(sourceFormat: vImage_CGImageFormat, destinationFormat: vImage_CGImageFormat, colorConversionInfo: CGColorConversionInfo) throws -> vImageConverter { var a = sourceFormat, b = destinationFormat; return try made { vImageConverter_CreateWithCGColorConversionInfo(colorConversionInfo, &a, &b, nil, 0, $0) } }
  public static func make(sourceFormat: vImageCVImageFormat, destinationFormat: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws -> vImageConverter { var b = destinationFormat; return try made { vImageConverter_CreateForCVToCGImageFormat(sourceFormat, &b, nil, flags.flags, $0) } }
  public static func make(sourceFormat: vImage_CGImageFormat, destinationFormat: vImageCVImageFormat, flags: vImage.Options = .noFlags) throws -> vImageConverter { var a = sourceFormat; return try made { vImageConverter_CreateForCGToCVImageFormat(&a, destinationFormat, nil, flags.flags, $0) } }
  public var sourceBufferCount: Int { from.buffers.count }
  public var destinationBufferCount: Int { to.buffers.count }
  public func sourceBuffers(colorSpace: CGColorSpace) -> [vImage.BufferType?] { from.buffers.map { .init(bufferTypeCode: Int($0), model: colorSpace.model) } }
  public func destinationBuffers(colorSpace: CGColorSpace) -> [vImage.BufferType?] { to.buffers.map { .init(bufferTypeCode: Int($0), model: colorSpace.model) } }
  public func mustOperateOutOfPlace(source: vImage_Buffer, destination: vImage_Buffer, flags: vImage.Options = .noFlags) throws -> Bool {
    var a = source, b = destination; let status = vImageConverter_MustOperateOutOfPlace(self, &a, &b, flags.flags); if status == kvImageOutOfPlaceOperationRequired { return true }; if status != 0 { throw vImage.Error(vImageError: status) }; return false
  }
  public func convert(source: vImage_Buffer, destination: inout vImage_Buffer, flags: vImage.Options = .noFlags) throws { let status = run([source], [destination]); if status != 0 { throw vImage.Error(vImageError: status) } }
}
#endif

// A cast to a Core Graphics type takes any object when these are Objective-C's, as with Apple's own.
private func colorSpace(_ value: Any?) -> CGColorSpace? {
  #if SIM_OBJC_RUNTIME
  guard let value, CFGetTypeID(value as AnyObject) == CGColorSpace.typeID else { return nil }
  return (value as! CGColorSpace)
  #else
  return value as? CGColorSpace
  #endif
}
