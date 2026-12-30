import Foundation
public typealias Pixel_16S = Int16
public typealias Pixel_16Q12 = Int16
public typealias Pixel_32U = UInt32

// The work behind MoreImageFunctions.swift: every kind of pixel can be read as and made from four numbers, alpha, red, green and blue from 0 to 1.

// MARK: Pixels
enum Q12: Component { static let size = 2; static var full: Float { 4096 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { Float(p.loadUnaligned(as: Int16.self)) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { Signed.store(x, p) } }
protocol Order { static var count: Int { get }; /** Where alpha, red, green and blue are */ static var spots: SIMD4<Int> { get } }
enum ARGB: Order { static var count: Int { 4 }; static var spots: SIMD4<Int> { .init(0, 1, 2, 3) } }
enum RGBA: Order { static var count: Int { 4 }; static var spots: SIMD4<Int> { .init(3, 0, 1, 2) } }
enum BGRA: Order { static var count: Int { 4 }; static var spots: SIMD4<Int> { .init(3, 2, 1, 0) } }
enum RGB: Order { static var count: Int { 3 }; static var spots: SIMD4<Int> { .init(-1, 0, 1, 2) } }
enum BGR: Order { static var count: Int { 3 }; static var spots: SIMD4<Int> { .init(-1, 2, 1, 0) } }
protocol PixelKind { static var size: Int { get }; static func get(_ p: UnsafeRawPointer) -> Four; static func put(_ v: Four, _ p: UnsafeMutableRawPointer) }
enum Chunky<C: Component, O: Order>: PixelKind {
  static var size: Int { O.count * C.size }
  @inline(__always) static func get(_ p: UnsafeRawPointer) -> Four { var out = Four(repeating: 1); for i in 0..<4 where O.spots[i] >= 0 { out[i] = C.load(p + O.spots[i] * C.size) / C.full }; return out }
  @inline(__always) static func put(_ v: Four, _ p: UnsafeMutableRawPointer) { for i in 0..<4 where O.spots[i] >= 0 { C.store(v[i] * C.full, p + O.spots[i] * C.size) } }
}
/// Channels of a few bits in one number: how many bits each has, and where they begin
protocol Bits { associatedtype Word: FixedWidthInteger; static var wide: SIMD4<Int> { get }; static var at: SIMD4<Int> { get } }
enum B565: Bits { typealias Word = UInt16; static var wide: SIMD4<Int> { .init(0, 5, 6, 5) }; static var at: SIMD4<Int> { .init(0, 11, 5, 0) } }
enum B1555: Bits { typealias Word = UInt16; static var wide: SIMD4<Int> { .init(1, 5, 5, 5) }; static var at: SIMD4<Int> { .init(15, 10, 5, 0) } }
enum B5551: Bits { typealias Word = UInt16; static var wide: SIMD4<Int> { .init(1, 5, 5, 5) }; static var at: SIMD4<Int> { .init(0, 11, 6, 1) } }
enum B2101010: Bits { typealias Word = UInt32; static var wide: SIMD4<Int> { .init(2, 10, 10, 10) }; static var at: SIMD4<Int> { .init(30, 20, 10, 0) } }
enum BX101010: Bits { typealias Word = UInt32; static var wide: SIMD4<Int> { .init(0, 10, 10, 10) }; static var at: SIMD4<Int> { .init(30, 20, 10, 0) } }
enum B1010102: Bits { typealias Word = UInt32; static var wide: SIMD4<Int> { .init(2, 10, 10, 10) }; static var at: SIMD4<Int> { .init(0, 22, 12, 2) } }
enum Tight<B: Bits>: PixelKind {
  static var size: Int { B.Word.bitWidth / 8 }
  @inline(__always) static func whole(_ p: UnsafeRawPointer) -> SIMD4<Int> { let w = Int(truncatingIfNeeded: p.loadUnaligned(as: B.Word.self)); var out = SIMD4<Int>(repeating: 0); for i in 0..<4 { out[i] = w >> B.at[i] & (1 << B.wide[i] - 1) }; return out }
  @inline(__always) static func put(whole v: SIMD4<Int>, _ p: UnsafeMutableRawPointer) { var w = 0; for i in 0..<4 { w |= min(max(v[i], 0), 1 << B.wide[i] - 1) << B.at[i] }; p.storeBytes(of: B.Word(truncatingIfNeeded: w), as: B.Word.self) }
  @inline(__always) static func get(_ p: UnsafeRawPointer) -> Four { let w = whole(p); var out = Four(repeating: 1); for i in 0..<4 where B.wide[i] > 0 { out[i] = Float(w[i]) / Float(1 << B.wide[i] - 1) }; return out }
  @inline(__always) static func put(_ v: Four, _ p: UnsafeMutableRawPointer) { var w = SIMD4<Int>(repeating: 0); for i in 0..<4 { w[i] = near(v[i] * Float(1 << B.wide[i] - 1)) }; put(whole: w, p) }
}
func tint(_ x: Int16) -> Four { Four(repeating: Float(x)) }
@inline(__always) func near(_ x: Float) -> Int { x.isFinite ? Int(min(max(x, -1e9), 1e9).rounded()) : x > 0 ? 1_000_000_000 : 0 }

@inline(__always) func recode<A: PixelKind, B: PixelKind>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ change: (inout Four) -> Void = { _ in }) -> vImage_Error { copy(src, dest, A.size, B.size) { a, b, _ in var p = A.get(a); change(&p); B.put(p, b) } }
/// Which channel goes where. Without a map all stay.
func order(_ map: UnsafePointer<UInt8>?) -> SIMD4<Int> { guard let map else { return .init(0, 1, 2, 3) }; return .init(Int(map[0] & 3), Int(map[1] & 3), Int(map[2] & 3), Int(map[3] & 3)) }
@inline(__always) func pick(_ v: Four, _ map: SIMD4<Int>) -> Four { Four(v[map[0]], v[map[1]], v[map[2]], v[map[3]]) }
/// To ten bits per color, where `low` and `high` stand for 0 and 1. Numbers beyond them are cut off there, or at other limits.
func shrink<A: PixelKind, B: Bits>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ low: Int32, _ high: Int32, _ map: UnsafePointer<UInt8>?, within: ClosedRange<Int32>? = nil) -> vImage_Error {
  let map = order(map); return copy(src, dest, A.size, 4) { a, b, _ in
    let p = pick(A.get(a), map); var w = SIMD4<Int>(near(p[0] * 3), 0, 0, 0); for i in 1..<4 { let limits = within ?? min(low, high)...max(low, high); w[i] = min(max(near(Float(low) + p[i] * Float(high - low)), Int(limits.lowerBound)), Int(limits.upperBound)) }; Tight<B>.put(whole: w, b)
  }
}
func grow<A: Bits, B: PixelKind>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ low: Int32, _ high: Int32, _ map: UnsafePointer<UInt8>?, alpha: Float? = nil) -> vImage_Error {
  let map = order(map), wide = Float(max(high - low, 1)); return copy(src, dest, 4, B.size) { a, b, _ in
    let w = Tight<A>.whole(a); var p = Four(alpha ?? Float(w[0]) / 3, 0, 0, 0); for i in 1..<4 { p[i] = Float(w[i] - Int(low)) / wide }; B.put(pick(p, map), b)
  }
}
func masked<A: PixelKind, C: Component, O: Order>(_: A.Type, _: Chunky<C, O>.Type, _ src: Buffers, _ dest: Buffers, _ map: UnsafePointer<UInt8>?, _ mask: UInt8, _ color: Four) -> vImage_Error {
  let map = order(map), color = color / C.full; return copy(src, dest, A.size, O.count * C.size) { a, b, _ in var p = pick(A.get(a), map); for i in 0..<4 where mask & (8 >> UInt8(i)) != 0 { p[i] = color[i] }; Chunky<C, O>.put(p, b) }
}
/// Adds an alpha channel, from its own buffer or a number, and maybe multiplies by it.
func opaque<C: Component, O: Order>(_: C.Type, _: O.Type, _ src: Buffers, _ alphas: Buffers?, _ alpha: Float, _ dest: Buffers, _ premultiply: Bool) -> vImage_Error {
  let row = src.pointee.rowBytes, start = UInt(bitPattern: src.pointee.data); return copy(src, dest, 3 * C.size, 4 * C.size) { a, b, _ in
    var p = Chunky<C, RGB>.get(a); let at = Int(UInt(bitPattern: a) - start)
    p[0] = alphas.flatMap { al in al.pointee.data.map { C.load($0 + at / row * al.pointee.rowBytes + at % row / 3) } } ?? alpha; p[0] /= C.full; if premultiply { let t = p[0]; p *= t; p[0] = t }; Chunky<C, O>.put(p, b)
  }
}
/// One sample of several buffers makes one of the result.
func many<C: Component>(_: C.Type, _ from: [Buffers], _ dest: Buffers, _ make: (UnsafePointer<Float>) -> Float) -> vImage_Error {
  let b = dest.pointee; guard let to = b.data, from.allSatisfy({ $0.pointee.data != nil }) else { return kvImageNullPointerArgument }; guard from.allSatisfy({ $0.pointee.width >= b.width && $0.pointee.height >= b.height }) else { return kvImageRoiLargerThanInputBuffer }
  var one = [Float](repeating: 0, count: from.count); for y in 0..<Int(b.height) { let rows = from.map { UnsafeRawPointer($0.pointee.data!) + y * $0.pointee.rowBytes }; for x in 0..<Int(b.width) { for i in rows.indices { one[i] = C.load(rows[i] + x * C.size) / C.full }; C.store(make(one) * C.full, to + y * b.rowBytes + x * C.size) } }
  return kvImageNoError
}
/// Planes to pixels and back, for planes in the order of A, R, G, B. A missing plane is a number.
func gather<C: Component, B: PixelKind>(_: C.Type, _: B.Type, _ planes: [Buffers?], _ fill: Float = 1, _ dest: Buffers, _ low: UnsafePointer<Float>? = nil, _ high: UnsafePointer<Float>? = nil, reverse: Bool = false) -> vImage_Error {
  let b = dest.pointee, here = planes.compactMap { $0 }; guard let to = b.data, here.allSatisfy({ $0.pointee.data != nil }) else { return kvImageNullPointerArgument }; guard here.allSatisfy({ $0.pointee.width >= b.width && $0.pointee.height >= b.height }) else { return kvImageRoiLargerThanInputBuffer }
  let l = low.map { Four($0[0], $0[1], $0[2], $0[3]) } ?? .zero, h = high.map { Four($0[0], $0[1], $0[2], $0[3]) } ?? Four(repeating: 1), wide = h - l
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) {
    var p = Four(repeating: fill); for i in 0..<4 { if let one = planes[i] { p[i] = C.load(one.pointee.data! + y * one.pointee.rowBytes + x * C.size) / C.full } }
    if reverse { for i in 0..<4 where planes[i] != nil { p[i] = (p[i] - l[i]) / wide[i] } } else if low != nil { for i in 0..<4 where planes[i] != nil { p[i] = l[i] + p[i] * wide[i] } }
    B.put(p, to + y * b.rowBytes + x * B.size)
  } }; return kvImageNoError
}
func scatter<A: PixelKind, C: Component>(_: A.Type, _: C.Type, _ src: Buffers, _ planes: [Buffers?], _ low: UnsafePointer<Float>? = nil, _ high: UnsafePointer<Float>? = nil, reverse: Bool = false) -> vImage_Error {
  let l = low.map { Four($0[0], $0[1], $0[2], $0[3]) } ?? .zero, h = high.map { Four($0[0], $0[1], $0[2], $0[3]) } ?? Four(repeating: 1), wide = h - l
  for (i, one) in planes.enumerated() { guard let one else { continue }; let status = copy(src, one, A.size, C.size) { a, b, _ in let v = A.get(a)[i]; C.store((low == nil ? v : reverse ? (v - l[i]) / wide[i] : l[i] + v * wide[i]) * C.full, b) }; if status != 0 { return status } }; return kvImageNoError
}
func strided(_ size: Int, _ count: Int, _ w: UInt, _ h: UInt, _ each: (Int, Int, Int) -> (UnsafeRawPointer?, UnsafeMutableRawPointer?)) -> vImage_Error {
  for c in 0..<count { for y in 0..<Int(h) { for x in 0..<Int(w) { let (a, b) = each(c, y, x); guard let a, let b else { return kvImageNullPointerArgument }; b.copyMemory(from: a, byteCount: size) } } }; return kvImageNoError
}

// MARK: Fewer colors
public let kvImageConvert_DitherNone = 0, kvImageConvert_DitherOrdered = 1, kvImageConvert_DitherOrderedReproducible = 2, kvImageConvert_DitherFloydSteinberg = 3, kvImageConvert_DitherAtkinson = 4
public let kvImageConvert_OrderedGaussianBlue = 0, kvImageConvert_OrderedUniformBlue = 1 << 28, kvImageConvert_OrderedNoiseShapeMask = 0xF << 28
/// Whole numbers from 0 to `top` for values from 0 to 1. The error goes to the neighbors, or a fixed pattern hides it.
func dither(_ w: Int, _ h: Int, _ how: Int32, top: Float, levels: [Float]? = nil, _ get: (Int, Int) -> Float, _ put: (Int, Int, Int) -> Void) {
  let kind = Int(how) & 0xFF; var rows = [[Float]](repeating: [Float](repeating: 0, count: w + 4), count: 3)
  func nearest(_ v: Float) -> (Int, Float) {
    if let levels { let i = levels.indices.min { abs(levels[$0] - v) < abs(levels[$1] - v) }!; return (i, levels[i]) }; let i = min(max((v * top).rounded(), 0), top); return (Int(i), i / top)
  }
  for y in 0..<h { for x in 0..<w {
    let v = min(max(get(x, y), 0), 1)
    switch kind {
    case kvImageConvert_DitherFloydSteinberg:
      let want = v + rows[0][x + 2], (i, got) = nearest(want), off = want - got; put(x, y, i); rows[0][x + 3] += off * 7 / 16; rows[1][x + 1] += off * 3 / 16; rows[1][x + 2] += off * 5 / 16; rows[1][x + 3] += off / 16
    case kvImageConvert_DitherAtkinson:
      let want = v + rows[0][x + 2], (i, got) = nearest(want), off = (want - got) / 8; put(x, y, i); rows[0][x + 3] += off; if x + 1 < w { rows[0][x + 4] += off }; rows[1][x + 1] += off; rows[1][x + 2] += off; rows[1][x + 3] += off; rows[2][x + 2] += off
    case kvImageConvert_DitherOrdered, kvImageConvert_DitherOrderedReproducible:
      // Eight by eight thresholds that are spread evenly
      var t = 0; for bit in 0..<3 { let a = x >> bit & 1, b = y >> bit & 1; t |= ((a ^ b) << 1 | b) << (2 * (2 - bit)) }; let push = (Float(t) + 0.5) / 64 - 0.5
      if let levels { let sorted = levels.sorted(), below = sorted.last { $0 <= v } ?? sorted[0], above = sorted.first { $0 >= v } ?? sorted.last!; let pickOne = above > below && (v - below) / (above - below) > push + 0.5 ? above : below; put(x, y, levels.firstIndex(of: pickOne)!) } else { put(x, y, Int(min(max((v * top + push).rounded(), 0), top))) }
    default: put(x, y, nearest(v).0)
    }
  }; rows.removeFirst(); rows.append([Float](repeating: 0, count: w + 4)) }
}
func dithered<A: PixelKind, B: PixelKind>(_: A.Type, _: B.Type, _ tops: Four, _ src: Buffers, _ dest: Buffers, _ how: Int32, _ map: UnsafePointer<UInt8>? = nil, _ flags: vImage_Flags = 0, _ low: Four = .zero, _ high: Four = .init(repeating: 1)) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee, map = order(map); guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  let w = Int(b.width), h = Int(b.height); var all = [Four](repeating: .zero, count: w * h)
  for c in 0..<4 where tops[c] > 0 { dither(w, h, how, top: tops[c]) { x, y in (A.get(from + y * a.rowBytes + x * A.size)[map[c]] - low[c]) / (high[c] - low[c]) } _: { x, y, v in all[y * w + x][c] = Float(v) / tops[c] } }
  for y in 0..<h { for x in 0..<w { B.put(all[y * w + x], to + y * b.rowBytes + x * B.size) } }; return kvImageNoError
}
func dithered<A: Component>(_: A.Type, _ src: Buffers, _ dest: Buffers, _ how: Int32, _ low: Float, _ high: Float) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  dither(Int(b.width), Int(b.height), how, top: 255) { x, y in (A.load(from + y * a.rowBytes + x * A.size) - low) / (high - low) } _: { x, y, v in to.storeBytes(of: UInt8(v), toByteOffset: y * b.rowBytes + x, as: UInt8.self) }; return kvImageNoError
}
/// Pixels of 1, 2 or 4 bits. The first one is in the highest bits.
func unpack(_ bits: Int, _ src: Buffers, _ dest: Buffers, _ table: UnsafePointer<UInt8>?) -> vImage_Error {
  let a = src.pointee, b = dest.pointee, top = 1 << bits - 1; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) { let at = x * bits, v = Int(from.load(fromByteOffset: y * a.rowBytes + at / 8, as: UInt8.self)) >> (8 - bits - at % 8) & top; to.storeBytes(of: table?[v] ?? UInt8(v * 255 / top), toByteOffset: y * b.rowBytes + x, as: UInt8.self) } }; return kvImageNoError
}
func pack(_ bits: Int, _ src: Buffers, _ dest: Buffers, _ colors: UnsafeMutablePointer<UInt8>?, _ how: Int32, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }
  let a = src.pointee, b = dest.pointee, top = 1 << bits - 1; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  func gray(_ x: Int, _ y: Int) -> Int { Int(from.load(fromByteOffset: y * a.rowBytes + x, as: UInt8.self)) }; let w = Int(b.width), h = Int(b.height)
  if let colors, (0...top).allSatisfy({ colors[$0] == 0 }) {
    // Colors for groups of equal size, moved to the middle of the pixels that they stand for
    let all = counts(Byte.self, 1, src, 256, 0, 255)[0], sum = all.reduce(0, +); var middle = [Double](), seen: UInt = 0, next = 0
    for v in 0..<256 { seen += all[v]; while next <= top, sum > 0, Double(seen) >= (Double(next) + 0.5) / Double(top + 1) * Double(sum) { middle.append(Double(v)); next += 1 } }
    if middle.isEmpty { middle = (0...top).map { Double($0 * 255 / top) } }
    for _ in 0..<16 { var total = [Double](repeating: 0, count: top + 1), count = total; for v in 0..<256 where all[v] > 0 { let i = middle.indices.min { abs(middle[$0] - Double(v)) < abs(middle[$1] - Double(v)) }!; total[i] += Double(v) * Double(all[v]); count[i] += Double(all[v]) }; for i in middle.indices where count[i] > 0 { middle[i] = total[i] / count[i] } }
    for i in 0...top { colors[i] = UInt8(middle[i].rounded()) }
  }
  for y in 0..<h { memset(to + y * b.rowBytes, 0, (w * bits + 7) / 8) }
  dither(w, h, how, top: Float(top), levels: colors.map { c in (0...top).map { Float(c[$0]) / 255 } }) { x, y in Float(gray(x, y)) / 255 } _: { x, y, v in let at = x * bits, p = to + y * b.rowBytes + at / 8; p.storeBytes(of: p.load(as: UInt8.self) | UInt8(v << (8 - bits - at % 8)), as: UInt8.self) }
  return kvImageNoError
}
/// Two samples of 12 bits in 3 bytes, the high bits first
func twelve(_ src: Buffers, _ dest: Buffers, widen: Bool) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) {
    let p = from + y * a.rowBytes, q = to + y * b.rowBytes, at = x / 2 * 3
    if widen { func byte(_ i: Int) -> Int { Int(p.load(fromByteOffset: at + i, as: UInt8.self)) }; let v = x % 2 == 0 ? byte(0) << 4 | byte(1) >> 4 : (byte(1) & 15) << 8 | byte(2); q.storeBytes(of: UInt16((v * 65535 + 2047) / 4095), toByteOffset: x * 2, as: UInt16.self) } else {
      let v = (Int(p.load(fromByteOffset: x * 2, as: UInt16.self)) * 4095 + 32767) / 65535
      if x % 2 == 0 { q.storeBytes(of: UInt8(v >> 4), toByteOffset: at, as: UInt8.self); q.storeBytes(of: UInt8(v & 15) << 4, toByteOffset: at + 1, as: UInt8.self) } else { q.storeBytes(of: q.load(fromByteOffset: at + 1, as: UInt8.self) & 0xF0 | UInt8(v >> 8), toByteOffset: at + 1, as: UInt8.self); q.storeBytes(of: UInt8(v & 255), toByteOffset: at + 2, as: UInt8.self) }
    }
  } }; return kvImageNoError
}

// MARK: Video
public struct vImage_ARGBToYpCbCrMatrix: Sendable { public var R_Yp: Float = 0, G_Yp: Float = 0, B_Yp: Float = 0, R_Cb: Float = 0, G_Cb: Float = 0, B_Cb_R_Cr: Float = 0, G_Cr: Float = 0, B_Cr: Float = 0; public init() {}
  public init(R_Yp: Float, G_Yp: Float, B_Yp: Float, R_Cb: Float, G_Cb: Float, B_Cb_R_Cr: Float, G_Cr: Float, B_Cr: Float) { self.R_Yp = R_Yp; self.G_Yp = G_Yp; self.B_Yp = B_Yp; self.R_Cb = R_Cb; self.G_Cb = G_Cb; self.B_Cb_R_Cr = B_Cb_R_Cr; self.G_Cr = G_Cr; self.B_Cr = B_Cr } }
public struct vImage_ARGBToYpCbCr: Sendable { var matrix = vImage_ARGBToYpCbCrMatrix(), range = vImage_YpCbCrPixelRange(); public init() {} }
private func kept<T>(_ value: T) -> UnsafePointer<T> { let p = UnsafeMutablePointer<T>.allocate(capacity: 1); p.initialize(to: value); return UnsafePointer(p) }
public nonisolated(unsafe) let kvImage_ARGBToYpCbCrMatrix_ITU_R_601_4: UnsafePointer<vImage_ARGBToYpCbCrMatrix>! = kept(.init(R_Yp: 0.299, G_Yp: 0.587, B_Yp: 0.114, R_Cb: -0.168736, G_Cb: -0.331264, B_Cb_R_Cr: 0.5, G_Cr: -0.418688, B_Cr: -0.081312))
public nonisolated(unsafe) let kvImage_ARGBToYpCbCrMatrix_ITU_R_709_2: UnsafePointer<vImage_ARGBToYpCbCrMatrix>! = kept(.init(R_Yp: 0.2126, G_Yp: 0.7152, B_Yp: 0.0722, R_Cb: -0.114572, G_Cb: -0.385428, B_Cb_R_Cr: 0.5, G_Cr: -0.454153, B_Cr: -0.045847))
public let kvImage422CbYpCrYp8: UInt32 = 0, kvImage422YpCbYpCr8: UInt32 = 1, kvImage422CbYpCrYp8_AA8: UInt32 = 2, kvImage444AYpCbCr8: UInt32 = 5, kvImage444CbYpCrA8: UInt32 = 6, kvImage444CrYpCb8: UInt32 = 7
public let kvImage422CrYpCbYpCbYpCbYpCrYpCrYp10: UInt32 = 8, kvImage444CrYpCb10: UInt32 = 9, kvImage422CbYpCrYp16: UInt32 = 13, kvImage444AYpCbCr16: UInt32 = 14, kvImageARGB16U: UInt32 = 1, kvImageARGB16Q12: UInt32 = 2

/// How brightness, the two color differences and alpha lie in a row
enum Video {
  case cycb8, ycyc8, cycy16, v210, aycc8, cyca8, cyc8, cyc10, aycc16
  /// Pixels that share their colors, and the pixels and bytes of the smallest group
  var shared: Int { switch self { case .cycb8, .ycyc8, .cycy16, .v210: 2; default: 1 } }
  var full: Float { switch self { case .aycc16: 65535; default: 255 } }
  func rowBytes(_ w: Int) -> Int { switch self { case .cycb8, .ycyc8: (w + 1) / 2 * 4; case .cycy16: (w + 1) / 2 * 8; case .v210: (w + 5) / 6 * 16; case .aycc8, .cyca8, .cyc10: w * 4; case .cyc8: w * 3; case .aycc16: w * 8 } }
  private func eight(_ p: UnsafeRawPointer, _ i: Int) -> Int32 { Int32(p.load(fromByteOffset: i, as: UInt8.self)) }
  private func sixteen(_ p: UnsafeRawPointer, _ i: Int) -> Int32 { Int32(p.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self)) }
  /// The word and the shift of the numbers in a group of six pixels: six of brightness, then blue and red differences of three pairs
  private static let ten: [(Int, Int)] = [(0, 10), (1, 0), (1, 20), (2, 10), (3, 0), (3, 20), (0, 0), (1, 10), (2, 20), (0, 20), (2, 0), (3, 10)]
  func get(_ p: UnsafeRawPointer, _ x: Int) -> (y: Int32, u: Int32, v: Int32, a: Int32?) {
    let pair = x / 2 * 4
    switch self {
    case .cycb8: return (eight(p, pair + 1 + x % 2 * 2), eight(p, pair), eight(p, pair + 2), nil)
    case .ycyc8: return (eight(p, pair + x % 2 * 2), eight(p, pair + 1), eight(p, pair + 3), nil)
    case .cycy16: return (sixteen(p, pair + 1 + x % 2 * 2), sixteen(p, pair), sixteen(p, pair + 2), nil)
    case .aycc8: return (eight(p, x * 4 + 1), eight(p, x * 4 + 2), eight(p, x * 4 + 3), eight(p, x * 4))
    case .cyca8: return (eight(p, x * 4 + 1), eight(p, x * 4), eight(p, x * 4 + 2), eight(p, x * 4 + 3))
    case .cyc8: return (eight(p, x * 3 + 1), eight(p, x * 3 + 2), eight(p, x * 3), nil)
    case .aycc16: return (sixteen(p, x * 4 + 1), sixteen(p, x * 4 + 2), sixteen(p, x * 4 + 3), sixteen(p, x * 4))
    case .cyc10: let w = p.loadUnaligned(fromByteOffset: x * 4, as: UInt32.self); return (Int32(w >> 12 & 1023), Int32(w >> 2 & 1023), Int32(w >> 22), nil)
    case .v210:
      func one(_ i: Int) -> Int32 { let (word, shift) = Self.ten[i]; return Int32(p.loadUnaligned(fromByteOffset: x / 6 * 16 + word * 4, as: UInt32.self) >> UInt32(shift) & 1023) }
      return (one(x % 6), one(6 + x % 6 / 2), one(9 + x % 6 / 2), nil)
    }
  }
  /// The rows were cleared before.
  func put(_ y: Int32, _ color: (Int32, Int32)?, _ a: Int32, _ p: UnsafeMutableRawPointer, _ x: Int) {
    func eight(_ i: Int, _ v: Int32) { p.storeBytes(of: UInt8(clamping: v), toByteOffset: i, as: UInt8.self) }; func sixteen(_ i: Int, _ v: Int32) { p.storeBytes(of: UInt16(clamping: v), toByteOffset: i * 2, as: UInt16.self) }; let pair = x / 2 * 4
    switch self {
    case .cycb8: eight(pair + 1 + x % 2 * 2, y); if let (u, v) = color { eight(pair, u); eight(pair + 2, v) }
    case .ycyc8: eight(pair + x % 2 * 2, y); if let (u, v) = color { eight(pair + 1, u); eight(pair + 3, v) }
    case .cycy16: sixteen(pair + 1 + x % 2 * 2, y); if let (u, v) = color { sixteen(pair, u); sixteen(pair + 2, v) }
    case .aycc8: eight(x * 4, a); eight(x * 4 + 1, y); if let (u, v) = color { eight(x * 4 + 2, u); eight(x * 4 + 3, v) }
    case .cyca8: eight(x * 4 + 3, a); eight(x * 4 + 1, y); if let (u, v) = color { eight(x * 4, u); eight(x * 4 + 2, v) }
    case .cyc8: eight(x * 3 + 1, y); if let (u, v) = color { eight(x * 3 + 2, u); eight(x * 3, v) }
    case .aycc16: sixteen(x * 4, a); sixteen(x * 4 + 1, y); if let (u, v) = color { sixteen(x * 4 + 2, u); sixteen(x * 4 + 3, v) }
    case .cyc10: let (u, v) = color ?? (0, 0); p.storeBytes(of: UInt32(min(max(v, 0), 1023)) << 22 | UInt32(min(max(y, 0), 1023)) << 12 | UInt32(min(max(u, 0), 1023)) << 2, toByteOffset: x * 4, as: UInt32.self)
    case .v210:
      func one(_ i: Int, _ v: Int32) { let (word, shift) = Self.ten[i], q = p + x / 6 * 16 + word * 4; q.storeBytes(of: q.loadUnaligned(as: UInt32.self) & ~(1023 << UInt32(shift)) | UInt32(min(max(v, 0), 1023)) << UInt32(shift), as: UInt32.self) }
      one(x % 6, y); if let (u, v) = color { one(6 + x % 6 / 2, u); one(9 + x % 6 / 2, v) }
    }
  }
}
func seen<B: PixelKind>(_ kind: Video, _: B.Type, _ src: Buffers, _ dest: Buffers, _ info: vImage_YpCbCrToARGB, _ map: UnsafePointer<UInt8>?, _ alpha: Float, alphas: Buffers? = nil) -> vImage_Error {
  let a = src.pointee, b = dest.pointee, r = info.range, m = info.matrix, map = order(map), ky = m.Yp / Float(max(r.YpRangeMax - r.Yp_bias, 1)), kc = 1 / Float(max(2 * (r.CbCrRangeMax - r.CbCr_bias), 1))
  guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) {
    let (l, u, v, own) = kind.get(from + y * a.rowBytes, x), Y = Float(min(max(l, r.YpMin), r.YpMax) - r.Yp_bias) * ky, cb = Float(min(max(u, r.CbCrMin), r.CbCrMax) - r.CbCr_bias) * kc, cr = Float(min(max(v, r.CbCrMin), r.CbCrMax) - r.CbCr_bias) * kc
    let see = own.map { Float($0) / kind.full } ?? alphas.flatMap { al in al.pointee.data.map { Byte.load($0 + y * al.pointee.rowBytes + x) / 255 } } ?? alpha
    B.put(pick(Four(see, Y + m.Cr_R * cr, Y + m.Cr_G * cr + m.Cb_G * cb, Y + m.Cb_B * cb), map), to + y * b.rowBytes + x * B.size)
  } }; return kvImageNoError
}
private struct Mixer { let m: vImage_ARGBToYpCbCrMatrix, r: vImage_YpCbCrPixelRange, map: SIMD4<Int>
  func light(_ p: Four) -> Int32 { let y = p[1] * m.R_Yp + p[2] * m.G_Yp + p[3] * m.B_Yp; return min(max(Int32(near(Float(r.Yp_bias) + y * Float(r.YpRangeMax - r.Yp_bias))), r.YpMin), r.YpMax) }
  func color(_ p: Four) -> (Int32, Int32) { let wide = Float(2 * (r.CbCrRangeMax - r.CbCr_bias)); func one(_ v: Float) -> Int32 { min(max(Int32(near(Float(r.CbCr_bias) + v * wide)), r.CbCrMin), r.CbCrMax) }
    return (one(p[1] * m.R_Cb + p[2] * m.G_Cb + p[3] * m.B_Cb_R_Cr), one(p[1] * m.B_Cb_R_Cr + p[2] * m.G_Cr + p[3] * m.B_Cr)) }
}
func filmed<A: PixelKind>(_: A.Type, _ kind: Video, _ src: Buffers, _ dest: Buffers, _ info: vImage_ARGBToYpCbCr, _ map: UnsafePointer<UInt8>?, alphas: Buffers? = nil) -> vImage_Error {
  let a = src.pointee, b = dest.pointee, mix = Mixer(m: info.matrix, r: info.range, map: order(map)); guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }; let w = Int(b.width)
  for y in 0..<Int(b.height) {
    memset(to + y * b.rowBytes, 0, kind.rowBytes(w)); func at(_ x: Int) -> Four { pick(A.get(from + y * a.rowBytes + min(x, w - 1) * A.size), mix.map) }
    for x in 0..<w { let p = at(x), color = kind.shared == 1 ? mix.color(p) : x % 2 == 0 ? mix.color((p + at(x + 1)) / 2) : nil; kind.put(mix.light(p), color, Int32(near(p[0] * kind.full)), to + y * b.rowBytes, x)
      if let alphas, let q = alphas.pointee.data { Byte.store(p[0] * 255, q + y * alphas.pointee.rowBytes + x) } }
    if kind.shared == 2, w % 2 == 1 { kind.put(mix.light(at(w - 1)), nil, 0, to + y * b.rowBytes, w) }
  }; return kvImageNoError
}
/// Colors for squares of four pixels, in one plane or in two
func quartered(_ src: Buffers, _ light: Buffers, _ blue: Buffers, _ red: Buffers?, _ info: vImage_ARGBToYpCbCr, _ map: UnsafePointer<UInt8>?) -> vImage_Error {
  let a = src.pointee, b = light.pointee, u = blue.pointee, v = red?.pointee, mix = Mixer(m: info.matrix, r: info.range, map: order(map)); guard let from = a.data, let to = b.data, let cu = u.data, v == nil || v?.data != nil else { return kvImageNullPointerArgument }
  guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }; let w = Int(b.width), h = Int(b.height); func at(_ x: Int, _ y: Int) -> Four { pick(Chunky<Byte, ARGB>.get(from + min(y, h - 1) * a.rowBytes + min(x, w - 1) * 4), mix.map) }
  for y in 0..<h { for x in 0..<w { to.storeBytes(of: UInt8(clamping: mix.light(at(x, y))), toByteOffset: y * b.rowBytes + x, as: UInt8.self) } }
  for y in 0..<min((h + 1) / 2, Int(u.height)) { for x in 0..<min((w + 1) / 2, Int(u.width)) {
    let (cb, cr) = mix.color((at(2 * x, 2 * y) + at(2 * x + 1, 2 * y) + at(2 * x, 2 * y + 1) + at(2 * x + 1, 2 * y + 1)) / 4)
    if let v { cu.storeBytes(of: UInt8(clamping: cb), toByteOffset: y * u.rowBytes + x, as: UInt8.self); v.data!.storeBytes(of: UInt8(clamping: cr), toByteOffset: y * v.rowBytes + x, as: UInt8.self) } else { cu.storeBytes(of: UInt8(clamping: cb), toByteOffset: y * u.rowBytes + 2 * x, as: UInt8.self); cu.storeBytes(of: UInt8(clamping: cr), toByteOffset: y * u.rowBytes + 2 * x + 1, as: UInt8.self) }
  } }; return kvImageNoError
}

// MARK: Tables and curves
@inline(__always) func table<A: Component, T>(_: A.Type, _ src: Buffers, _ dest: Buffers, _ size: Int, _ all: UnsafePointer<T>, _ index: (Float) -> Int) -> vImage_Error { copy(src, dest, A.size, size) { a, b, _ in b.copyMemory(from: all + index(A.load(a)), byteCount: size) } }
func polynomial(_ x: Float, _ c: UnsafePointer<Float>, _ order: UInt32) -> Float { var out: Float = 0; for i in stride(from: Int(order), through: 0, by: -1) { out = out * x + c[i] }; return out }
/// The value, kept within the boundaries, and the number of its part
func part(_ x: Float, _ edges: UnsafePointer<Float>, _ log2: UInt32) -> (Float, Int) { let n = 1 << Int(log2), x = min(max(x, edges[0]), edges[n]); var i = 0; while i + 1 < n, x >= edges[i + 1] { i += 1 }; return (x, i) }
func curve<A: Component, B: Component>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ all: UnsafeMutablePointer<UnsafePointer<Float>?>, _ edges: UnsafePointer<Float>, _ order: UInt32, _ log2: UInt32, symmetric: Bool = false) -> vImage_Error {
  samples(A.self, B.self, 1, src, dest) { v in let v = v / A.full, (x, i) = part(symmetric ? abs(v) : v, edges, log2), y = all[i].map { polynomial(x, $0, order) } ?? 0; return (symmetric && v < 0 ? -y : y) * B.full }
}
func gamma<A: Component, B: Component>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ e: UnsafePointer<Float>, _ power: Float, _ l: UnsafePointer<Float>, _ edge: Float, symmetric: Bool = false) -> vImage_Error {
  samples(A.self, B.self, 1, src, dest) { v in let v = v / A.full, x = symmetric ? abs(v) : v, y = x >= edge ? pow(max(e[0] * x + e[1], 0), power) + e[2] : l[0] * x + l[1]; return (symmetric && v < 0 ? -y : y) * B.full }
}
public typealias GammaFunction = OpaquePointer
public let kvImageGamma_UseGammaValue: Int32 = 0, kvImageGamma_UseGammaValue_half_precision: Int32 = 1, kvImageGamma_5_over_9_half_precision: Int32 = 2, kvImageGamma_9_over_5_half_precision: Int32 = 3, kvImageGamma_5_over_11_half_precision: Int32 = 4, kvImageGamma_11_over_5_half_precision: Int32 = 5
public let kvImageGamma_sRGB_forward_half_precision: Int32 = 6, kvImageGamma_sRGB_reverse_half_precision: Int32 = 7, kvImageGamma_11_over_9_half_precision: Int32 = 8, kvImageGamma_9_over_11_half_precision: Int32 = 9, kvImageGamma_BT709_forward_half_precision: Int32 = 10, kvImageGamma_BT709_reverse_half_precision: Int32 = 11
private final class Held<T> { let value: T; init(_ value: T) { self.value = value } }
private func hold<T>(_ value: T) -> UnsafeMutableRawPointer { Unmanaged.passRetained(Held(value)).toOpaque() }
private func held<T>(_ p: UnsafeRawPointer, _: T.Type) -> T { Unmanaged<Held<T>>.fromOpaque(p).takeUnretainedValue().value }
public func vImageCreateGammaFunction(_ gamma: Float, _ gamma_type: Int32, _ flags: vImage_Flags) -> GammaFunction! {
  func raise(_ p: Float) -> (Float) -> Float { { v in v < 0 ? -pow(-v, p) : pow(v, p) } }; let f: (Float) -> Float
  switch gamma_type {
  case 0, 1: f = raise(gamma); case 2: f = raise(5 / 9); case 3: f = raise(9 / 5); case 4: f = raise(5 / 11); case 5: f = raise(11 / 5); case 8: f = raise(11 / 9); case 9: f = raise(9 / 11)
  case 6: f = { $0 <= 0.0031308 ? 12.92 * $0 : 1.055 * pow($0, 1 / 2.4) - 0.055 }; case 7: f = { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
  case 10: f = { $0 < 0.018 ? 4.5 * $0 : 1.099 * pow($0, 0.45) - 0.099 }; case 11: f = { $0 < 0.081 ? $0 / 4.5 : pow(($0 + 0.099) / 1.099, 1 / 0.45) }
  default: return nil
  }
  return OpaquePointer(hold(f))
}
public func vImageDestroyGammaFunction(_ f: GammaFunction!) { if let f { Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(f)).release() } }
func gamma<A: Component, B: Component>(_: A.Type, _: B.Type, _ src: Buffers, _ dest: Buffers, _ f: GammaFunction!) -> vImage_Error { guard let f else { return kvImageNullPointerArgument }; let make = held(UnsafeRawPointer(f), ((Float) -> Float).self); return samples(A.self, B.self, 1, src, dest) { make($0 / A.full) * B.full } }

public typealias vImage_MultidimensionalTable = OpaquePointer
public struct vImageMDTableUsageHint: RawRepresentable, Hashable, Sendable { public var rawValue: UInt32; public init(rawValue: UInt32) { self.rawValue = rawValue }; public init(_ rawValue: UInt32) { self.rawValue = rawValue } }
public let kvImageMDTableHint_16Q12 = vImageMDTableUsageHint(1), kvImageMDTableHint_Float = vImageMDTableUsageHint(2)
public struct vImage_InterpolationMethod: RawRepresentable, Hashable, Sendable { public var rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public init(_ rawValue: Int32) { self.rawValue = rawValue } }
public let kvImageNoInterpolation = vImage_InterpolationMethod(0), kvImageFullInterpolation = vImage_InterpolationMethod(1), kvImageHalfInterpolation = vImage_InterpolationMethod(2)
private struct Space { let cells: [Float], from: Int, to: Int, counts: [Int] }
public func vImageMultidimensionalTable_Create(_ tableData: UnsafePointer<UInt16>, _ numSrcChannels: UInt32, _ numDestChannels: UInt32, _ table_entries_per_dimension: UnsafePointer<UInt8>, _ hint: vImageMDTableUsageHint, _ flags: vImage_Flags, _ err: UnsafeMutablePointer<vImage_Error>!) -> vImage_MultidimensionalTable! {
  let counts = (0..<Int(numSrcChannels)).map { Int(table_entries_per_dimension[$0]) }, all = counts.reduce(Int(numDestChannels), *); guard all > 0, numSrcChannels <= 16 else { err?.pointee = kvImageInvalidParameter; return nil }; err?.pointee = kvImageNoError
  return OpaquePointer(hold(Space(cells: (0..<all).map { Float(tableData[$0]) / 65535 }, from: counts.count, to: Int(numDestChannels), counts: counts)))
}
@discardableResult public func vImageMultidimensionalTable_Retain(_ table: vImage_MultidimensionalTable!) -> vImage_Error { guard let table else { return kvImageNullPointerArgument }; _ = Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(table)).retain(); return kvImageNoError }
@discardableResult public func vImageMultidimensionalTable_Release(_ table: vImage_MultidimensionalTable!) -> vImage_Error { guard let table else { return kvImageNullPointerArgument }; Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(table)).release(); return kvImageNoError }
/// Mixes the corners of the cell that a color lies in. The first channel moves through the table in the largest steps.
func space<C: Component>(_: C.Type, _ src: Buffers, _ dest: Buffers, _ table: vImage_MultidimensionalTable, _ method: vImage_InterpolationMethod) -> vImage_Error {
  let s = held(UnsafeRawPointer(table), Space.self), from = (0..<s.from).map { src[$0] }, to = (0..<s.to).map { dest[$0] }; guard (from + to).allSatisfy({ $0.data != nil }) else { return kvImageNullPointerArgument }
  let w = to[0].width, h = to[0].height; guard from.allSatisfy({ $0.width >= w && $0.height >= h }) else { return kvImageRoiLargerThanInputBuffer }; guard to.allSatisfy({ $0.width == w && $0.height == h }) else { return kvImageBufferSizeMismatch }
  var steps = [Int](repeating: s.to, count: s.from); for i in (0..<max(s.from - 1, 0)).reversed() { steps[i] = steps[i + 1] * s.counts[i + 1] }; var sum = [Float](repeating: 0, count: s.to), low = [Int](repeating: 0, count: s.from), part = [Float](repeating: 0, count: s.from)
  for y in 0..<Int(h) { for x in 0..<Int(w) {
    for i in 0..<s.from { let top = Float(s.counts[i] - 1); var v = min(max(C.load(from[i].data + y * from[i].rowBytes + x * C.size) / C.full, 0), 1) * top; if method == kvImageNoInterpolation { v = v.rounded() }; low[i] = min(Int(v), max(s.counts[i] - 2, 0)); part[i] = v - Float(low[i]) }; for i in sum.indices { sum[i] = 0 }
    for corner in 0..<(1 << s.from) { var k: Float = 1, at = 0; for i in 0..<s.from { let up = corner >> i & 1; k *= up == 1 ? part[i] : 1 - part[i]; at += (low[i] + up) * steps[i] }; if k > 0 { for i in sum.indices { sum[i] += k * s.cells[at + i] } } }
    for i in sum.indices { C.store(sum[i] * C.full, to[i].data + y * to[i].rowBytes + x * C.size) }
  } }; return kvImageNoError
}
/// Every plane of the result is a mix of the planes of the source.
func matrix<C: Component>(_: C.Type, _ srcs: UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, _ dests: UnsafeMutablePointer<UnsafePointer<vImage_Buffer>?>, _ from: UInt32, _ to: UInt32, _ m: [Float], _ divisor: Float, _ before: [Float]?, _ after: [Float]?) -> vImage_Error {
  let a = (0..<Int(from)).compactMap { srcs[$0]?.pointee }, b = (0..<Int(to)).compactMap { dests[$0]?.pointee }; guard a.count == from, b.count == to, let size = b.first, (a + b).allSatisfy({ $0.data != nil }) else { return kvImageNullPointerArgument }
  guard a.allSatisfy({ $0.width >= size.width && $0.height >= size.height }) else { return kvImageRoiLargerThanInputBuffer }; var p = [Float](repeating: 0, count: a.count)
  for y in 0..<Int(size.height) { for x in 0..<Int(size.width) {
    for i in a.indices { p[i] = C.load(a[i].data! + y * a[i].rowBytes + x * C.size) + (before?[i] ?? 0) }
    for j in b.indices { var sum = after?[j] ?? 0; for i in a.indices { sum += p[i] * m[i * b.count + j] }; C.store(sum / divisor, b[j].data! + y * b[j].rowBytes + x * C.size) }
  } }; return kvImageNoError
}

// MARK: Histograms of floats
func remapped(_ n: Int, _ src: Buffers, _ dest: Buffers, _ entries: UInt32, _ low: Float, _ high: Float, _ flags: vImage_Flags, _ table: (Int, [UInt]) -> [Float]) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; guard src.pointee.data != nil else { return kvImageNullPointerArgument }; guard entries > 1, high > low else { return kvImageInvalidParameter }
  let bins = Int(entries), all = counts(Single.self, n, src, bins, low, high).enumerated().map { table($0.offset, $0.element) }, keep = n == 4 && flags & UInt32(kvImageLeaveAlphaUnchanged) != 0
  return copy(src, dest, n * 4) { a, b, _ in for c in 0..<n { let v = Single.load(a + c * 4); if keep && c == 0 { Single.store(v, b); continue }
    // Tables say where the edges of the bins go.
    let at = min(max((v - low) / (high - low) * Float(bins), 0), Float(bins)), i = min(Int(at), bins - 1), t = all[c]; Single.store(low + (t[i] + (t[i + 1] - t[i]) * (at - Float(i))) * (high - low), b + c * 4) } }
}
func equalEdges(_ h: [UInt]) -> [Float] { let all = Float(max(h.reduce(0, +), 1)); var sum: UInt = 0; return [0] + h.map { sum += $0; return Float(sum) / all } }
func stretchedEdges(_ h: [UInt], _ low: UInt32, _ high: UInt32) -> [Float] {
  let all = Double(h.reduce(0, +)), n = h.count; var sum = 0.0, a = 0, b = n; for i in 0..<n { sum += Double(h[i]); if sum > all * Double(low) / 100 { a = i; break } }; sum = 0; for i in (0..<n).reversed() { sum += Double(h[i]); if sum > all * Double(high) / 100 { b = i + 1; break } }
  return (0...n).map { b > a ? min(max(Float($0 - a) / Float(b - a), 0), 1) : Float($0) / Float(n) }
}
func likeEdges(_ h: [UInt], _ wanted: [UInt]) -> [Float] {
  let from = equalEdges(h), to = equalEdges(wanted); var i = 0; while i + 1 < wanted.count, wanted[i] == 0 { i += 1 }; return from.map { v in while i + 1 < to.count - 1, to[i + 1] < v { i += 1 }; let wide = to[i + 1] - to[i]; return (Float(i) + (wide > 0 ? min(max((v - to[i]) / wide, 0), 1) : 0)) / Float(wanted.count) }
}

// MARK: Channels
/// The top picture over the bottom one, whose channels are put in another order first
func over(_ top: Buffers, _ bottom: Buffers, _ dest: Buffers, _ map: SIMD4<Int>, alpha: Int, _ opaque: Bool) -> vImage_Error {
  guard let from = bottom.pointee.data, let start = top.pointee.data else { return kvImageNullPointerArgument }; guard bottom.pointee.width >= dest.pointee.width, bottom.pointee.height >= dest.pointee.height else { return kvImageRoiLargerThanInputBuffer }
  return copy(top, dest, 4) { a, b, _ in let at = a - UnsafeRawPointer(start), t = read(Byte.self, 4, a), u = pick(read(Byte.self, 4, from + at / top.pointee.rowBytes * bottom.pointee.rowBytes + at % top.pointee.rowBytes), map); var p = t + u * (1 - t[alpha] / 255); if opaque { p[alpha] = 255 }; write(Byte.self, 4, p, b) }
}
func overwrite<C: Component>(_: C.Type, _ new: Buffers, _ old: Buffers, _ dest: Buffers, _ mask: UInt8) -> vImage_Error {
  guard let from = new.pointee.data, let start = old.pointee.data else { return kvImageNullPointerArgument }; guard new.pointee.width >= dest.pointee.width, new.pointee.height >= dest.pointee.height else { return kvImageRoiLargerThanInputBuffer }
  return copy(old, dest, 4 * C.size) { a, b, _ in let at = a - UnsafeRawPointer(start); var p = read(C.self, 4, a); let q = C.load(from + at / old.pointee.rowBytes * new.pointee.rowBytes + at % old.pointee.rowBytes / 4); for i in 0..<4 where mask & (8 >> UInt8(i)) != 0 { p[i] = q }; write(C.self, 4, p, b) }
}
/// A color in the order of a picture, as alpha, red, green and blue
func placed<O: Order>(_ color: UnsafePointer<UInt8>, _: O.Type) -> Four { ordered(tint(color, 4), O.self) }
func placed<O: Order>(_ color: UnsafePointer<Int16>, _: O.Type) -> Four { ordered(tint(color, 4), O.self) }
func placed<O: Order>(_ color: UnsafePointer<Float>, _: O.Type) -> Four { ordered(tint(color, 4), O.self) }
private func ordered<O: Order>(_ v: Four, _: O.Type) -> Four { pick(v, O.spots) }
/// Works on floats in between, for pixels of ten bits per color.
func loosely(_ src: Buffers, _ dest: Buffers, _ work: (Buffers, Buffers) -> vImage_Error) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; var from = [Four](repeating: .zero, count: Int(a.width * a.height)), to = [Four](repeating: .zero, count: Int(b.width * b.height))
  return from.withUnsafeMutableBytes { p in to.withUnsafeMutableBytes { q in
    var x = vImage_Buffer(data: p.baseAddress, height: a.height, width: a.width, rowBytes: Int(a.width) * 16), y = vImage_Buffer(data: q.baseAddress, height: b.height, width: b.width, rowBytes: Int(b.width) * 16)
    var status = recode(Tight<BX101010>.self, Chunky<Single, ARGB>.self, src, &x); if status == 0 { status = work(&x, &y) }; return status == 0 ? recode(Chunky<Single, ARGB>.self, Tight<BX101010>.self, &y, dest) : status
  } }
}

// MARK: Shapes
public struct vImage_PerpsectiveTransform: Sendable { public var a: Float = 0, b: Float = 0, c: Float = 0, d: Float = 0, tx: Float = 0, ty: Float = 0, vx: Float = 0, vy: Float = 0, v: Float = 0; public init() {}
  public init(a: Float, b: Float, c: Float, d: Float, tx: Float, ty: Float, vx: Float, vy: Float, v: Float) { self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty; self.vx = vx; self.vy = vy; self.v = v } }
public struct vImage_WarpInterpolation: RawRepresentable, Hashable, Sendable { public var rawValue: Int32; public init(rawValue: Int32) { self.rawValue = rawValue }; public init(_ rawValue: Int32) { self.rawValue = rawValue } }
public let kvImageInterpolationNearest = vImage_WarpInterpolation(0), kvImageInterpolationLinear = vImage_WarpInterpolation(1)
@discardableResult public func vImageGetPerspectiveWarp(_ srcPoints: UnsafePointer<(Float, Float)>, _ destPoints: UnsafePointer<(Float, Float)>, _ transform: UnsafeMutablePointer<vImage_PerpsectiveTransform>, _ flags: vImage_Flags) -> vImage_Error {
  // Eight equations for eight numbers. The ninth is 1.
  var m = [[Double]](); for i in 0..<4 { let (x, y) = (Double(srcPoints[i].0), Double(srcPoints[i].1)), (u, v) = (Double(destPoints[i].0), Double(destPoints[i].1)); m.append([x, y, 1, 0, 0, 0, -u * x, -u * y, u]); m.append([0, 0, 0, x, y, 1, -v * x, -v * y, v]) }
  for i in 0..<8 { let best = (i..<8).max { abs(m[$0][i]) < abs(m[$1][i]) }!; guard abs(m[best][i]) > 1e-9 else { return kvImageInvalidParameter }; m.swapAt(i, best); for r in 0..<8 where r != i { let k = m[r][i] / m[i][i]; if k != 0 { for c in i..<9 { m[r][c] -= k * m[i][c] } } } }
  let s = (0..<8).map { Float(m[$0][8] / m[$0][$0]) }; transform.pointee = .init(a: s[0], b: s[3], c: s[1], d: s[4], tx: s[2], ty: s[5], vx: s[6], vy: s[7], v: 1); return kvImageNoError
}
/// The origin is the lower left corner, as for the other transforms.
func perspective<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ t: vImage_PerpsectiveTransform, _ how: vImage_WarpInterpolation, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; let extend = flags & UInt32(kvImageEdgeExtend) != 0; guard extend || flags & UInt32(kvImageBackgroundColorFill) != 0 else { return kvImageInvalidEdgeStyle }
  let (A, B, D, E, X, Y, G, H, I) = (Double(t.a), Double(t.c), Double(t.b), Double(t.d), Double(t.tx), Double(t.ty), Double(t.vx), Double(t.vy), Double(t.v)), w = Int(a.width), h = Int(a.height), size = n * C.size; guard w > 0, h > 0 else { return kvImageNoError }
  // The inverse, but for a factor
  let i = [E * I - Y * H, X * H - B * I, B * Y - X * E, Y * G - D * I, A * I - X * G, X * D - A * Y, D * H - E * G, B * G - A * H, A * E - B * D]; guard abs(A * i[0] + B * i[3] + X * i[6]) > 1e-30 else { return kvImageInvalidParameter }
  for r in 0..<Int(b.height) { for c in 0..<Int(b.width) {
    let u = Double(c) + 0.5, v = Double(Int(b.height) - r) - 0.5, z = i[6] * u + i[7] * v + i[8], x = (i[0] * u + i[1] * v + i[2]) / z - 0.5, y = Double(h) - (i[3] * u + i[4] * v + i[5]) / z - 0.5, q = to + r * b.rowBytes + c * size
    guard x.isFinite, y.isFinite, abs(x) < 1e8, abs(y) < 1e8 else { write(C.self, n, back, q); continue }
    func at(_ x: Int, _ y: Int) -> Four { extend || (x >= 0 && y >= 0 && x < w && y < h) ? read(C.self, n, from + near(y, h) * a.rowBytes + near(x, w) * size) : back }
    if how == kvImageInterpolationNearest { write(C.self, n, at(Int(x.rounded()), Int(y.rounded())), q); continue }
    let l = Int(x.rounded(.down)), k = Int(y.rounded(.down)), s = Float(x - Double(l)), f = Float(y - Double(k)), top = at(l, k) * (1 - s) + at(l + 1, k) * s, low = at(l, k + 1) * (1 - s) + at(l + 1, k + 1) * s; write(C.self, n, top * (1 - f) + low * f, q)
  } }; return kvImageNoError
}
public typealias ResamplingFilter = UnsafeMutableRawPointer
private struct Resampling { let scale: Double, reach: Double, make: (Double) -> Double }
public func vImageNewResamplingFilter(_ scale: Float, _ flags: vImage_Flags) -> ResamplingFilter! {
  guard scale > 0 else { return nil }; let reach = flags & UInt32(kvImageHighQualityResampling) != 0 ? 5.0 : 3.0; let all = UnsafeMutableRawPointer.allocate(byteCount: 16, alignment: 8); all.storeBytes(of: hold(Resampling(scale: Double(scale), reach: reach) { lanczos($0, reach) }), as: UnsafeMutableRawPointer.self); return all
}
@discardableResult public func vImageNewResamplingFilterForFunctionUsingBuffer(_ filter: ResamplingFilter, _ scale: Float, _ kernelFunc: ((UnsafePointer<Float>?, UnsafeMutablePointer<Float>?, UInt, UnsafeMutableRawPointer?) -> Void)!, _ kernelWidth: Float, _ userData: UnsafeMutableRawPointer!, _ flags: vImage_Flags) -> vImage_Error {
  guard scale > 0 else { return kvImageInvalidParameter }; guard let kernelFunc else { filter.storeBytes(of: hold(Resampling(scale: Double(scale), reach: 3) { lanczos($0, 3) }), as: UnsafeMutableRawPointer.self); return kvImageNoError }
  // The function gives the filter's values at any place. They are asked once, and kept for places close together.
  let n = 2048, places = (0...n).map { Float($0) / Float(n) * kernelWidth }; func ask(_ sign: Float) -> [Float] { var out = [Float](repeating: 0, count: n + 1); kernelFunc(places.map { $0 * sign }, &out, UInt(n + 1), userData); return out }; let right = ask(1), left = ask(-1), wide = Double(kernelWidth)
  filter.storeBytes(of: hold(Resampling(scale: Double(scale), reach: wide) { x in let t = abs(x) / wide * Double(n); guard t <= Double(n) else { return 0 }; let i = min(Int(t), n - 1), side = x < 0 ? left : right; return Double(side[i]) + (Double(side[i + 1]) - Double(side[i])) * (t - Double(i)) }), as: UnsafeMutableRawPointer.self); return kvImageNoError
}
public func vImageGetResamplingFilterSize(_ scale: Float, _ kernelFunc: ((UnsafePointer<Float>?, UnsafeMutablePointer<Float>?, UInt, UnsafeMutableRawPointer?) -> Void)!, _ kernelWidth: Float, _ flags: vImage_Flags) -> Int { 16 }
public func vImageGetResamplingFilterExtent(_ filter: ResamplingFilter, _ flags: vImage_Flags) -> vImagePixelCount { let f = held(filter.load(as: UnsafeMutableRawPointer.self), Resampling.self); return UInt((f.reach * max(1 / f.scale, 1)).rounded(.up)) }
public func vImageDestroyResamplingFilter(_ filter: ResamplingFilter!) { if let filter { Unmanaged<AnyObject>.fromOpaque(filter.load(as: UnsafeMutableRawPointer.self)).release(); filter.deallocate() } }
/// Moves each row, or each column, by its own distance. A positive slope leans the picture to the right at its top, or down at its right side.
func shear<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ move: Double, _ slope: Double, _ filter: ResamplingFilter!, _ back: Four, _ flags: vImage_Flags, across: Bool) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data, let filter else { return kvImageNullPointerArgument }; let extend = flags & UInt32(kvImageEdgeExtend) != 0; guard extend || flags & UInt32(kvImageBackgroundColorFill) != 0 else { return kvImageInvalidEdgeStyle }
  let f = held(filter.load(as: UnsafeMutableRawPointer.self), Resampling.self), w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), size = n * C.size, long = across ? w : h, wide = max(1 / f.scale, 1), lines = across ? dh : dw, places = across ? dw : dh
  guard Int(across ? y0 : x0) + lines <= (across ? h : w) else { return kvImageRoiLargerThanInputBuffer }
  for line in 0..<lines {
    let shift = move + slope * (across ? Double(dh - 1 - line) + 0.5 : Double(line) + 0.5), row = line + Int(across ? y0 : x0)
    for i in 0..<places {
      let center = (Double(i) + 0.5 - shift) / f.scale - 0.5 + Double(across ? x0 : y0), low = Int((center - f.reach * wide).rounded(.up)), high = Int((center + f.reach * wide).rounded(.down)); var sum = Four.zero, all: Float = 0
      if low <= high { for k in low...high { let part = Float(f.make((Double(k) - center) / wide)); if part == 0 { continue }; let p = extend || (k >= 0 && k < long) ? read(C.self, n, from + (across ? row : near(k, long)) * a.rowBytes + (across ? near(k, long) : row) * size) : back; sum += p * part; all += part } }
      write(C.self, n, all == 0 ? back : sum / all, to + (across ? line : i) * b.rowBytes + (across ? i : line) * size)
    }
  }; return kvImageNoError
}
func flood<T: Equatable>(_ buffer: Buffers, _ n: Int, _ x: UInt, _ y: UInt, _ new: [T], _ ways: Int32) -> vImage_Error {
  let b = buffer.pointee, w = Int(b.width), h = Int(b.height); guard let data = b.data else { return kvImageNullPointerArgument }; guard x < b.width, y < b.height else { return kvImageInvalidParameter }; guard ways == 4 || ways == 8 else { return kvImageInvalidParameter }
  func at(_ x: Int, _ y: Int) -> UnsafeMutablePointer<T> { (data + y * b.rowBytes).assumingMemoryBound(to: T.self) + x * n }; let old = (0..<n).map { at(Int(x), Int(y))[$0] }; if old == new { return kvImageNoError }
  func same(_ x: Int, _ y: Int) -> Bool { let p = at(x, y); return (0..<n).allSatisfy { p[$0] == old[$0] } }; var open = [(Int(x), Int(y))]
  while let (x, y) = open.popLast() {
    guard same(x, y) else { continue }; var l = x, r = x; while l > 0, same(l - 1, y) { l -= 1 }; while r + 1 < w, same(r + 1, y) { r += 1 }; for i in l...r { let p = at(i, y); for c in 0..<n { p[c] = new[c] } }
    let more = ways == 8 ? 1 : 0; for next in [y - 1, y + 1] where next >= 0 && next < h { var inside = false; for i in max(l - more, 0)...min(r + more, w - 1) { let one = same(i, next); if one, !inside { open.append((i, next)) }; inside = one } }
  }; return kvImageNoError
}

// MARK: More neighbors
/// Two passes, one for each direction
func separate<A: Component, B: Component>(_: A.Type, _: B.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ kx: UnsafePointer<Float>!, _ wx: UInt32, _ ky: UnsafePointer<Float>!, _ wy: UInt32, _ scale: Float, _ bias: Float, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; let X = kx.map { numbers($0, wx) } ?? [1], Y = ky.map { numbers($0, wy) } ?? [1]; guard X.count % 2 == 1, Y.count % 2 == 1 else { return kvImageInvalidKernelSize }
  let extend = flags & UInt32(kvImageEdgeExtend) != 0, same = flags & UInt32(kvImageCopyInPlace) != 0, cut = flags & UInt32(kvImageTruncateKernel) != 0; guard extend || same || cut || flags & UInt32(kvImageBackgroundColorFill) != 0 else { return kvImageInvalidEdgeStyle }
  let w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), hx = X.count / 2, hy = Y.count / 2; guard Int(x0) + dw <= w, Int(y0) + dh <= h else { return kvImageRoiLargerThanInputBuffer }; let ax = X.reduce(0, +), ay = Y.reduce(0, +)
  var rows = [Four](repeating: back * ax, count: dw * (dh + 2 * hy)), out = [Four](repeating: .zero, count: dw)
  for y in 0..<(dh + 2 * hy) { let r = y - hy + Int(y0); if !extend, r < 0 || r >= h { continue }; let line = from + near(r, h) * a.rowBytes
    for x in 0..<dw { let c = x + Int(x0); var sum = Four.zero, used: Float = 0; for i in X.indices { let k = c + i - hx; if extend || (k >= 0 && k < w) { sum += read(A.self, n, line + near(k, w) * n * A.size) * X[i]; used += X[i] } else if !cut { sum += back * X[i] } }; if cut, used != 0 { sum *= ax / used }; rows[y * dw + x] = sum } }
  for y in 0..<dh { let r = y + Int(y0); for x in 0..<dw { var sum = Four.zero, used: Float = 0; for j in Y.indices { let k = r + j - hy; if cut, k < 0 || k >= h { continue }; sum += rows[(y + j) * dw + x] * Y[j]; used += Y[j] }; if cut, used != 0 { sum *= ay / used }
      let c = x + Int(x0); if same, c < hx || r < hy || c + hx >= w || r + hy >= h { out[x] = read(A.self, n, from + r * a.rowBytes + c * n * A.size) } else { out[x] = sum * scale + bias } }
    // Rows were all read before the first one is written.
    for x in 0..<dw { write(B.self, n, out[x], to + y * b.rowBytes + x * n * B.size) } }
  return kvImageNoError
}
/// A kernel of its own for each channel
func convolveEach<C: Component>(_: C.Type, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ kernels: [[Float]], _ kh: UInt32, _ kw: UInt32, _ divisors: Four, _ biases: Four, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; guard kh % 2 == 1, kw % 2 == 1 else { return kvImageInvalidKernelSize }; let b = dest.pointee, w = Int(b.width), h = Int(b.height); guard let to = b.data else { return kvImageNullPointerArgument }; var out = [Four](repeating: .zero, count: w * h)
  for c in 0..<4 {
    var one = [Four](repeating: .zero, count: w * h); let status = one.withUnsafeMutableBytes { p in var made = vImage_Buffer(data: p.baseAddress, height: b.height, width: b.width, rowBytes: w * 16); return withUnsafePointer(to: &made) { made in alike(C.self, src, made, x0, y0, kernels[c], kh, kw, divisors[c], biases[c], back, flags) } }
    if status != 0 { return status }; for i in out.indices { out[i][c] = one[i][c] }
  }
  for y in 0..<h { for x in 0..<w { write(C.self, 4, out[y * w + x], to + y * b.rowBytes + x * 4 * C.size) } }; return kvImageNoError
}
/// One kernel, with results in floats
private func alike<C: Component>(_: C.Type, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ kernel: [Float], _ kh: UInt32, _ kw: UInt32, _ divisor: Float, _ bias: Float, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if C.self == Single.self { return convolve(Single.self, 4, src, dest, x0, y0, kernel, kh, kw, divisor, bias, back, flags) }
  let a = src.pointee, w = Int(a.width), h = Int(a.height); guard let from = a.data else { return kvImageNullPointerArgument }; var wide = [Four](repeating: .zero, count: w * h); for y in 0..<h { for x in 0..<w { wide[y * w + x] = read(C.self, 4, from + y * a.rowBytes + x * 4 * C.size) } }
  return wide.withUnsafeMutableBytes { p in var made = vImage_Buffer(data: p.baseAddress, height: a.height, width: a.width, rowBytes: w * 16); return withUnsafePointer(to: &made) { convolve(Single.self, 4, $0, dest, x0, y0, kernel, kh, kw, divisor, bias, back, flags) } }
}
/// Takes a blur back, step by step (Richardson and Lucy).
func unblur<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ first: [Float], _ second: [Float]?, _ h1: UInt32, _ w1: UInt32, _ h2: UInt32, _ w2: UInt32, _ back: Four, _ times: UInt32, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee, w = Int(a.width), h = Int(a.height); guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard UInt(x0) + b.width <= a.width, UInt(y0) + b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  let second = second ?? Array(first.reversed()), h2 = h2 == 0 ? h1 : h2, w2 = w2 == 0 ? w1 : w2; guard h1 % 2 == 1, w1 % 2 == 1, h2 % 2 == 1, w2 % 2 == 1, first.count == Int(h1 * w1), second.count == Int(h2 * w2) else { return kvImageInvalidKernelSize }
  var seen = [Four](repeating: .zero, count: w * h); for y in 0..<h { for x in 0..<w { seen[y * w + x] = read(C.self, n, from + y * a.rowBytes + x * n * C.size) } }; var guess = seen, status = kvImageNoError
  func blurred(_ p: [Four], _ k: [Float], _ kh: UInt32, _ kw: UInt32) -> [Four] {
    var out = p, p = p; p.withUnsafeMutableBytes { p in out.withUnsafeMutableBytes { q in var s = vImage_Buffer(data: p.baseAddress, height: a.height, width: a.width, rowBytes: w * 16), d = vImage_Buffer(data: q.baseAddress, height: a.height, width: a.width, rowBytes: w * 16); status = convolve(Single.self, 4, &s, &d, 0, 0, k, kh, kw, 1, 0, back, flags & ~UInt32(kvImageLeaveAlphaUnchanged)) } }; return out
  }
  for _ in 0..<times { var ratio = blurred(guess, first, h1, w1); if status != 0 { return status }; for i in ratio.indices { for c in 0..<n { ratio[i][c] = ratio[i][c] > 1e-6 ? seen[i][c] / ratio[i][c] : 0 } }; let fix = blurred(ratio, second, h2, w2); for i in guess.indices { guess[i] *= fix[i] } }
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) { let at = (y + Int(y0)) * w + x + Int(x0); var p = guess[at]; if n == 4, flags & UInt32(kvImageLeaveAlphaUnchanged) != 0 { p[0] = seen[at][0] }; write(C.self, n, p, to + y * b.rowBytes + x * n * C.size) } }; return kvImageNoError
}
public let kvImage_PNG_FILTER_VALUE_NONE = 0, kvImage_PNG_FILTER_VALUE_SUB = 1, kvImage_PNG_FILTER_VALUE_UP = 2, kvImage_PNG_FILTER_VALUE_AVG = 3, kvImage_PNG_FILTER_VALUE_PAETH = 4
@discardableResult public func vImagePNGDecompressionFilter(_ buffer: UnsafePointer<vImage_Buffer>!, _ startScanline: vImagePixelCount, _ scanlineCount: vImagePixelCount, _ bitsPerPixel: UInt32, _ filterMethodNumber: UInt32, _ filterType: UInt32, _ flags: vImage_Flags) -> vImage_Error {
  guard let b = buffer?.pointee, let data = b.data else { return kvImageNullPointerArgument }; guard filterMethodNumber == 0, filterType <= 4 else { return kvImageInvalidParameter }; guard startScanline + scanlineCount <= b.height else { return kvImageRoiLargerThanInputBuffer }
  let wide = (Int(b.width) * Int(bitsPerPixel) + 7) / 8, step = max(Int(bitsPerPixel) / 8, 1)
  for y in Int(startScanline)..<Int(startScanline + scanlineCount) {
    let row = (data + y * b.rowBytes).assumingMemoryBound(to: UInt8.self), above = y > 0 ? (data + (y - 1) * b.rowBytes).assumingMemoryBound(to: UInt8.self) : nil
    for x in 0..<wide { let l = x >= step ? Int(row[x - step]) : 0, u = Int(above?[x] ?? 0), c = x >= step ? Int(above?[x - step] ?? 0) : 0, add: Int
      switch filterType { case 1: add = l; case 2: add = u; case 3: add = (l + u) / 2; case 4: let p = l + u - c, (dl, du, dc) = (abs(p - l), abs(p - u), abs(p - c)); add = dl <= du && dl <= dc ? l : du <= dc ? u : c; default: add = 0 }
      row[x] = row[x] &+ UInt8(add) }
  }; return kvImageNoError
}
public func vImageBuffer_GetSize(_ buf: UnsafePointer<vImage_Buffer>) -> CGSize { CGSize(width: CGFloat(buf.pointee.width), height: CGFloat(buf.pointee.height)) }
