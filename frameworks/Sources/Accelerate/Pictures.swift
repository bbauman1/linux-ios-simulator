import Foundation
#if canImport(CoreGraphics)
import CoreGraphics
#endif

public typealias Pixel_88 = (UInt8, UInt8)
public typealias Pixel_FFFF = (Float, Float, Float, Float)
public typealias Pixel_16U = UInt16
public typealias Pixel_16F = UInt16
public let kRotate0DegreesClockwise = 0, kRotate90DegreesClockwise = 3, kRotate180DegreesClockwise = 2, kRotate270DegreesClockwise = 1, kRotate0DegreesCounterClockwise = 0, kRotate90DegreesCounterClockwise = 1, kRotate180DegreesCounterClockwise = 2, kRotate270DegreesCounterClockwise = 3
public let kvImagePrintDiagnosticsToConsole = 256, kvImageNoAllocate = 512, kvImageHDRContent = 1024, kvImageDoNotClamp = 2048
public struct vImage_AffineTransform: Sendable { public var a: Float = 1, b: Float = 0, c: Float = 0, d: Float = 1, tx: Float = 0, ty: Float = 0; public init() { a = 0; d = 0 }; public init(a: Float, b: Float, c: Float, d: Float, tx: Float, ty: Float) { self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty } }
public struct vImage_AffineTransform_Double: Sendable { public var a = 0.0, b = 0.0, c = 0.0, d = 0.0, tx = 0.0, ty = 0.0; public init() {}; public init(a: Double, b: Double, c: Double, d: Double, tx: Double, ty: Double) { self.a = a; self.b = b; self.c = c; self.d = d; self.tx = tx; self.ty = ty }
  init(_ t: vImage_AffineTransform) { self.init(a: Double(t.a), b: Double(t.b), c: Double(t.c), d: Double(t.d), tx: Double(t.tx), ty: Double(t.ty)) } }
public typealias vImage_CGAffineTransform = vImage_AffineTransform_Double

/// One number of a pixel. Colours are between 0 and 1 where they are multiplied, and in their own unit elsewhere; `full` is a colour's largest value.
protocol Component { static var size: Int { get }; static var full: Float { get }; static func load(_ p: UnsafeRawPointer) -> Float; static func store(_ x: Float, _ p: UnsafeMutableRawPointer) }
enum Byte: Component { static let size = 1; static var full: Float { 255 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { Float(p.load(as: UInt8.self)) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: UInt8(min(max(x + 0.5, 0), 255)), as: UInt8.self) } }
enum Word: Component { static let size = 2; static var full: Float { 65535 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { Float(p.loadUnaligned(as: UInt16.self)) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: UInt16(min(max(x + 0.5, 0), 65535)), as: UInt16.self) } }
enum Signed: Component { static let size = 2; static var full: Float { 32767 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { Float(p.loadUnaligned(as: Int16.self)) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: Int16(min(max(x.rounded(), -32768), 32767)), as: Int16.self) } }
enum Half: Component { static let size = 2; static var full: Float { 1 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { Float(Float16(bitPattern: p.loadUnaligned(as: UInt16.self))) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: Float16(x).bitPattern, as: UInt16.self) } }
enum Single: Component { static let size = 4; static var full: Float { 1 }; @inline(__always) static func load(_ p: UnsafeRawPointer) -> Float { p.loadUnaligned(as: Float.self) }; @inline(__always) static func store(_ x: Float, _ p: UnsafeMutableRawPointer) { p.storeBytes(of: x, as: Float.self) } }
typealias Four = SIMD4<Float>
typealias Buffers = UnsafePointer<vImage_Buffer>

func tint(_ x: Float) -> Four { Four(repeating: x) }
func tint(_ x: UInt8) -> Four { Four(repeating: Float(x)) }
/// Whole 16-bit numbers. Half floats come as their bits, but a background of 0 is the same in both.
func tint(_ x: UInt16) -> Four { Four(repeating: Float(x)) }
func tint<T: BinaryInteger>(_ p: UnsafePointer<T>?, _ n: Int) -> Four { var out = Four.zero; if let p { for i in 0..<n { out[i] = Float(p[i]) } }; return out }
func tint(_ p: UnsafePointer<Float>?, _ n: Int) -> Four { var out = Four.zero; if let p { for i in 0..<n { out[i] = p[i] } }; return out }
func numbers<T: BinaryInteger>(_ p: UnsafePointer<T>, _ n: UInt32) -> [Float] { (0..<Int(n)).map { Float(p[$0]) } }
func numbers(_ p: UnsafePointer<Float>, _ n: UInt32) -> [Float] { (0..<Int(n)).map { p[$0] } }

@inline(__always) func read<C: Component>(_: C.Type, _ n: Int, _ p: UnsafeRawPointer) -> Four { var out = Four.zero; for i in 0..<n { out[i] = C.load(p + i * C.size) }; return out }
@inline(__always) func write<C: Component>(_: C.Type, _ n: Int, _ x: Four, _ p: UnsafeMutableRawPointer) { for i in 0..<n { C.store(x[i], p + i * C.size) } }
/// Every pixel of the result with its source, which may be the same memory
@inline(__always) func copy(_ src: Buffers, _ dest: Buffers, _ from: Int, _ to: Int? = nil, _ each: (UnsafeRawPointer, UnsafeMutableRawPointer, Int) -> Void) -> vImage_Error {
  let a = src.pointee, b = dest.pointee, to = to ?? from; guard let x = a.data, let y = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  for r in 0..<Int(b.height) { let p = UnsafeRawPointer(x) + r * a.rowBytes, q = y + r * b.rowBytes; for c in 0..<Int(b.width) { each(p + c * from, q + c * to, c) } }; return kvImageNoError
}
@inline(__always) func pixels<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ change: (inout Four) -> Void) -> vImage_Error { copy(src, dest, n * C.size) { a, b, _ in var p = read(C.self, n, a) / C.full; change(&p); write(C.self, n, p * C.full, b) } }
@inline(__always) func samples<A: Component, B: Component>(_: A.Type, _: B.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ change: (Float) -> Float) -> vImage_Error { copy(src, dest, A.size, B.size) { a, b, _ in B.store(change(A.load(a)), b) } }
@inline(__always) func gray(_ src: Buffers, _ dest: Buffers, _ change: (Four) -> Float) -> vImage_Error { copy(src, dest, 4, 1) { a, b, _ in Byte.store(change(read(Byte.self, 4, a)), b) } }
@inline(__always) func blend<C: Component>(_: C.Type, _ top: Buffers, _ bottom: Buffers, _ dest: Buffers, _ mix: (Four, Four) -> Four) -> vImage_Error {
  guard let under = bottom.pointee.data else { return kvImageNullPointerArgument }; let start = UInt(bitPattern: top.pointee.data), row = top.pointee.rowBytes
  return copy(top, dest, 4 * C.size) { a, b, _ in let at = Int(UInt(bitPattern: a) - start), p = under + at / row * bottom.pointee.rowBytes + at % row; write(C.self, 4, mix(read(C.self, 4, a) / C.full, read(C.self, 4, p) / C.full) * C.full, b) }
}
func channels<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ map: [Int]) -> vImage_Error { guard map.allSatisfy({ (0..<n).contains($0) }) else { return kvImageInvalidParameter }; return copy(src, dest, n * C.size, map.count * C.size) { a, b, _ in let p = read(C.self, n, a); for (i, from) in map.enumerated() { C.store(p[from], b + i * C.size) } } }
func fill<C: Component>(_: C.Type, _ n: Int, _ dest: Buffers, _ color: Four) -> vImage_Error { copy(dest, dest, n * C.size) { _, b, _ in write(C.self, n, C.self == Half.self ? Four((0..<4).map { Float(Float16(bitPattern: UInt16(color[$0]))) }) : color, b) } }
func join(_ size: Int, _ from: [Buffers], _ dest: Buffers) -> vImage_Error {
  let to = dest.pointee; guard let out = to.data, from.allSatisfy({ $0.pointee.data != nil }) else { return kvImageNullPointerArgument }; guard from.allSatisfy({ $0.pointee.width >= to.width && $0.pointee.height >= to.height }) else { return kvImageRoiLargerThanInputBuffer }
  for y in 0..<Int(to.height) { for (c, one) in from.enumerated() { let a = one.pointee.data! + y * one.pointee.rowBytes, b = out + y * to.rowBytes; for x in 0..<Int(to.width) { (b + (x * from.count + c) * size).copyMemory(from: a + x * size, byteCount: size) } } }; return kvImageNoError
}
func split(_ size: Int, _ src: Buffers, _ to: [Buffers]) -> vImage_Error {
  for (c, one) in to.enumerated() { let status = copy(src, one, to.count * size, size) { a, b, _ in b.copyMemory(from: a + c * size, byteCount: size) }; if status != 0 { return status } }; return kvImageNoError
}
func widen(_ src: Buffers, _ alphas: Buffers?, _ alpha: UInt8, _ dest: Buffers, _ premultiply: Bool, _ order: [Int]) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let x = a.data, let y = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  for r in 0..<Int(b.height) { for c in 0..<Int(b.width) {
    let p = (x + r * a.rowBytes + 3 * c).assumingMemoryBound(to: UInt8.self), q = (y + r * b.rowBytes + 4 * c).assumingMemoryBound(to: UInt8.self), one = alphas.map { $0.pointee.data.load(fromByteOffset: r * $0.pointee.rowBytes + c, as: UInt8.self) } ?? alpha
    for i in 0..<3 { q[order[i]] = premultiply ? UInt8((Int(p[i]) * Int(one) + 127) / 255) : p[i] }; q[order[3]] = one
  } }; return kvImageNoError
}

// MARK: Geometry
@inline(__always) func near(_ i: Int, _ n: Int) -> Int { min(max(i, 0), n - 1) }
func reflect(_ src: Buffers, _ dest: Buffers, _ size: Int, across: Bool) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let x = a.data, let y = b.data else { return kvImageNullPointerArgument }; guard b.width <= a.width, b.height <= a.height else { return kvImageRoiLargerThanInputBuffer }
  let w = Int(b.width), h = Int(b.height), room = UnsafeMutableRawPointer.allocate(byteCount: max(w * h * size, 1), alignment: 16); defer { room.deallocate() }
  for r in 0..<h { let from = x + (across ? r : h - 1 - r) * a.rowBytes, to = room + r * w * size; if across { for c in 0..<w { (to + c * size).copyMemory(from: from + (w - 1 - c) * size, byteCount: size) } } else { to.copyMemory(from: from, byteCount: w * size) } }
  for r in 0..<h { (y + r * b.rowBytes).copyMemory(from: room + r * w * size, byteCount: w * size) }; return kvImageNoError
}
/// Turns counterclockwise. If the sizes don't fit, the centres do.
func quarter<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ turns: UInt8, _ back: Four) -> vImage_Error {
  let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard turns < 4 else { return kvImageInvalidParameter }
  let w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), size = n * C.size, (tw, th) = turns % 2 == 0 ? (w, h) : (h, w), left = (tw - dw) / 2, up = (th - dh) / 2
  for y in 0..<dh { for x in 0..<dw {
    let c = x + left, r = y + up, q = to + y * b.rowBytes + x * size, (sx, sy) = turns == 0 ? (c, r) : turns == 1 ? (w - 1 - r, c) : turns == 2 ? (w - 1 - c, h - 1 - r) : (r, h - 1 - c)
    if sx >= 0, sx < w, sy >= 0, sy < h { q.copyMemory(from: from + sy * a.rowBytes + sx * size, byteCount: size) } else { write(C.self, n, back, q) }
  } }; return kvImageNoError
}
func lanczos(_ x: Double, _ a: Double) -> Double { if x == 0 { return 1 }; if abs(x) >= a { return 0 }; let t = x * .pi; return a * sin(t) * sin(t / a) / (t * t) }
func scale<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }
  let w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), reach = flags & UInt32(kvImageHighQualityResampling) != 0 ? 5.0 : 3.0; guard w > 0, h > 0, dw > 0, dh > 0 else { return kvImageNoError }
  // For each place in the result: where to start, and how much of each neighbour. Smaller results widen the filter.
  func weights(_ from: Int, _ to: Int) -> [(Int, [Float])] {
    let step = Double(from) / Double(to), wide = max(step, 1); return (0..<to).map { i in let centre = (Double(i) + 0.5) * step - 0.5, low = Int((centre - reach * wide).rounded(.up)), high = Int((centre + reach * wide).rounded(.down)); let all = (low...max(low, high)).map { lanczos((Double($0) - centre) / wide, reach) }, sum = all.reduce(0, +); return (low, all.map { Float($0 / sum) }) }
  }
  let across = weights(w, dw), down = weights(h, dh); var rows = [Four](repeating: .zero, count: dw * h), line = [Four](repeating: .zero, count: w)
  for y in 0..<h { for x in 0..<w { line[x] = read(C.self, n, from + y * a.rowBytes + x * n * C.size) }; for x in 0..<dw { var sum = Four.zero; let (low, all) = across[x]; for i in all.indices { sum += line[min(max(low + i, 0), w - 1)] * all[i] }; rows[y * dw + x] = sum } }
  for y in 0..<dh { let (low, all) = down[y]; for x in 0..<dw { var sum = Four.zero; for i in all.indices { sum += rows[min(max(low + i, 0), h - 1) * dw + x] * all[i] }; write(C.self, n, sum, to + y * b.rowBytes + x * n * C.size) } }
  return kvImageNoError
}
/// Counterclockwise, centre on centre
func around(_ src: Buffers, _ dest: Buffers, _ angle: Double) -> vImage_AffineTransform_Double { let c = cos(angle), s = sin(angle), x = Double(src.pointee.width) / 2, y = Double(src.pointee.height) / 2; return .init(a: c, b: s, c: -s, d: c, tx: Double(dest.pointee.width) / 2 - c * x + s * y, ty: Double(dest.pointee.height) / 2 - s * x - c * y) }
/// The origin is the lower left corner, as in Core Graphics.
func warp<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ t: vImage_AffineTransform_Double, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }
  let extend = flags & UInt32(kvImageEdgeExtend) != 0; guard extend || flags & UInt32(kvImageBackgroundColorFill) != 0 else { return kvImageInvalidEdgeStyle }; let det = t.a * t.d - t.b * t.c; guard det != 0 else { return kvImageInvalidParameter }
  let w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), size = n * C.size; var sx = [Float](repeating: 0, count: 6), sy = sx
  for y in 0..<dh { for x in 0..<dw {
    let u = Double(x) + 0.5 - t.tx, v = Double(dh - y) - 0.5 - t.ty, px = (t.d * u - t.c * v) / det - 0.5, py = Double(h) - (t.a * v - t.b * u) / det - 0.5, q = to + y * b.rowBytes + x * size
    let cx = Int(px.rounded(.down)), cy = Int(py.rounded(.down)); if !extend, cx < -3 || cy < -3 || cx > w + 2 || cy > h + 2 { write(C.self, n, back, q); continue }
    var tx: Float = 0, ty: Float = 0; for i in 0..<6 { sx[i] = Float(lanczos(px - Double(cx + i - 2), 3)); sy[i] = Float(lanczos(py - Double(cy + i - 2), 3)); tx += sx[i]; ty += sy[i] }
    var sum = Four.zero
    for j in 0..<6 where sy[j] != 0 { for i in 0..<6 where sx[i] != 0 {
      let c = cx + i - 2, r = cy + j - 2, inside = c >= 0 && c < w && r >= 0 && r < h; var one = back
      if inside || extend { one = read(C.self, n, from + near(r, h) * a.rowBytes + near(c, w) * size) }
      let part: Float = sx[i] * sy[j]; sum += one * part
    } }
    write(C.self, n, sum / (tx * ty), q)
  } }; return kvImageNoError
}

// MARK: Neighbours
func convolve<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ kernel: [Float], _ kh: UInt32, _ kw: UInt32, _ divisor: Float, _ bias: Float, _ back: Four, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard kh % 2 == 1, kw % 2 == 1 else { return kvImageInvalidKernelSize }
  let w = Int(a.width), h = Int(a.height), dw = Int(b.width), dh = Int(b.height), size = n * C.size, H = Int(kh), W = Int(kw), extend = flags & UInt32(kvImageEdgeExtend) != 0, same = flags & UInt32(kvImageCopyInPlace) != 0, cut = flags & UInt32(kvImageTruncateKernel) != 0
  guard extend || same || cut || flags & UInt32(kvImageBackgroundColorFill) != 0 else { return kvImageInvalidEdgeStyle }; guard Int(x0) + dw <= w, Int(y0) + dh <= h else { return kvImageRoiLargerThanInputBuffer }; let all = kernel.reduce(0, +)
  for y in 0..<dh { for x in 0..<dw {
    let cy = y + Int(y0), cx = x + Int(x0), p = from + cy * a.rowBytes + cx * size, q = to + y * b.rowBytes + x * size, edge = cy < H / 2 || cx < W / 2 || cy + H / 2 >= h || cx + W / 2 >= w; if edge, same { q.copyMemory(from: p, byteCount: size); continue }
    var sum = Four.zero, used: Float = 0
    for j in 0..<H { for i in 0..<W { let k = kernel[j * W + i]; if k == 0 { continue }; let r = cy + j - H / 2, c = cx + i - W / 2, inside = !edge || (r >= 0 && r < h && c >= 0 && c < w); if inside || extend { let one: Four = read(C.self, n, from + near(r, h) * a.rowBytes + near(c, w) * size); sum += one * k; used += k } else if !cut { sum += back * k } } }
    if cut, edge, used != 0, all != 0 { sum *= all / used }
    sum = (sum + bias) / divisor; if n == 4, flags & UInt32(kvImageLeaveAlphaUnchanged) != 0 { sum[0] = C.load(p) }; write(C.self, n, sum, q)
  } }; return kvImageNoError
}
/// Dilation takes the largest neighbour less the kernel's distance from its centre, erosion the smallest one. Without a kernel, all count alike.
func morph<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ dest: Buffers, _ x0: UInt, _ y0: UInt, _ kernel: [Float]?, _ H: Int, _ W: Int, grow: Bool, _ flags: vImage_Flags) -> vImage_Error {
  if flags & UInt32(kvImageGetTempBufferSize) != 0 { return 0 }; let a = src.pointee, b = dest.pointee; guard let from = a.data, let to = b.data else { return kvImageNullPointerArgument }; guard H % 2 == 1, W % 2 == 1 else { return kvImageInvalidKernelSize }
  let w = Int(a.width), h = Int(a.height), size = n * C.size, dw = Int(b.width), dh = Int(b.height), centre = kernel?[H / 2 * W + W / 2] ?? 0; guard Int(x0) + dw <= w, Int(y0) + dh <= h else { return kvImageRoiLargerThanInputBuffer }; var out = [Four](repeating: .zero, count: dw * dh)
  for y in 0..<dh { for x in 0..<dw { var best = Four(repeating: grow ? -.infinity : .infinity); let cy = y + Int(y0), cx = x + Int(x0)
    for r in max(cy - H / 2, 0)...min(cy + H / 2, h - 1) { for c in max(cx - W / 2, 0)...min(cx + W / 2, w - 1) { let p = read(C.self, n, from + r * a.rowBytes + c * size), k = kernel.map { $0[(r - cy + H / 2) * W + c - cx + W / 2] - centre } ?? 0; best = grow ? pointwiseMax(best, p - k) : pointwiseMin(best, p + k) } }
    if n == 4, flags & UInt32(kvImageLeaveAlphaUnchanged) != 0 { best[0] = C.load(from + cy * a.rowBytes + cx * size) }; out[y * dw + x] = best } }
  for y in 0..<dh { for x in 0..<dw { write(C.self, n, out[y * dw + x], to + y * b.rowBytes + x * size) } }; return kvImageNoError
}
extension SIMD4 where Scalar == Float { func min(_ o: Self) -> Self { pointwiseMin(self, o) }; func max(_ o: Self) -> Self { pointwiseMax(self, o) } }
func matrix4<C: Component>(_: C.Type, _ src: Buffers, _ dest: Buffers, _ m: [Float], _ divisor: Float, _ before: [Float]?, _ after: [Float]?) -> vImage_Error {
  // Each row of the matrix says where one channel of the source goes.
  let rows = (0..<4).map { Four(m[$0 * 4], m[$0 * 4 + 1], m[$0 * 4 + 2], m[$0 * 4 + 3]) / divisor }, b = before.map { Four($0) } ?? .zero, e = (after.map { Four($0) } ?? .zero) / divisor
  return copy(src, dest, 4 * C.size) { x, y, _ in let p = read(C.self, 4, x) + b; var sum = e; for i in 0..<4 { sum += rows[i] * p[i] }; write(C.self, 4, sum, y) }
}

// MARK: Histograms
func counts<C: Component>(_: C.Type, _ n: Int, _ src: Buffers, _ bins: Int, _ low: Float, _ high: Float) -> [[UInt]] {
  var out = Array(repeating: [UInt](repeating: 0, count: bins), count: n); let a = src.pointee; guard let from = a.data, bins > 0 else { return out }
  for y in 0..<Int(a.height) { for x in 0..<Int(a.width) { for c in 0..<n { let one = (C.load(from + y * a.rowBytes + (x * n + c) * C.size) - low) / (high - low) * Float(C.size == 1 ? bins - 1 : bins); out[c][min(max(Int(one), 0), bins - 1)] += 1 } } }; return out
}
func look(_ n: Int, _ src: Buffers, _ dest: Buffers, _ tables: [[UInt8]]) -> vImage_Error { copy(src, dest, n) { a, b, _ in for c in 0..<n { b.storeBytes(of: tables[c][Int(a.load(fromByteOffset: c, as: UInt8.self))], toByteOffset: c, as: UInt8.self) } } }
func remap(_ n: Int, _ src: Buffers, _ dest: Buffers, _ flags: vImage_Flags, _ table: ([UInt]) -> [UInt8]) -> vImage_Error { guard src.pointee.data != nil else { return kvImageNullPointerArgument }; var all = counts(Byte.self, n, src, 256, 0, 255).map(table); if n == 4, flags & UInt32(kvImageLeaveAlphaUnchanged) != 0 { all[0] = Array(0...255) }; return look(n, src, dest, all) }
func equal(_ h: [UInt]) -> [UInt8] { let first = h.first { $0 != 0 } ?? 0, all = h.reduce(0, +); guard all > first else { return Array(0...255) }; var sum: UInt = 0; return h.map { sum += $0; return UInt8((Double(sum < first ? 0 : sum - first) * 255 / Double(all - first)).rounded()) } }
func stretch(_ h: [UInt], _ low: UInt32, _ high: UInt32) -> [UInt8] {
  let all = Double(h.reduce(0, +)); var sum = 0.0, a = 0, b = 255; for i in 0..<256 { sum += Double(h[i]); if sum > all * Double(low) / 100 { a = i; break } }; sum = 0; for i in (0..<256).reversed() { sum += Double(h[i]); if sum > all * Double(high) / 100 { b = i; break } }
  guard b > a else { return Array(0...255) }; return (0..<256).map { UInt8(min(max((Double($0 - a) * 255 / Double(b - a)).rounded(), 0), 255)) }
}
func like(_ h: [UInt], _ wanted: [UInt]) -> [UInt8] { let all = Double(max(h.reduce(0, +), 1)), other = Double(max(wanted.reduce(0, +), 1)); var sum = 0.0, target = Double(wanted[0]), at = 0; return h.map { sum += Double($0); while at < 255, target / other < sum / all - 1e-12 { at += 1; target += Double(wanted[at]) }; return UInt8(at) } }

// MARK: Video
public struct vImage_YpCbCrPixelRange: Sendable { public var Yp_bias: Int32 = 0, CbCr_bias: Int32 = 0, YpRangeMax: Int32 = 0, CbCrRangeMax: Int32 = 0, YpMax: Int32 = 0, YpMin: Int32 = 0, CbCrMax: Int32 = 0, CbCrMin: Int32 = 0; public init() {}
  public init(Yp_bias: Int32, CbCr_bias: Int32, YpRangeMax: Int32, CbCrRangeMax: Int32, YpMax: Int32, YpMin: Int32, CbCrMax: Int32, CbCrMin: Int32) { self.Yp_bias = Yp_bias; self.CbCr_bias = CbCr_bias; self.YpRangeMax = YpRangeMax; self.CbCrRangeMax = CbCrRangeMax; self.YpMax = YpMax; self.YpMin = YpMin; self.CbCrMax = CbCrMax; self.CbCrMin = CbCrMin } }
public struct vImage_YpCbCrToARGBMatrix: Sendable { public var Yp: Float = 0, Cr_R: Float = 0, Cr_G: Float = 0, Cb_G: Float = 0, Cb_B: Float = 0; public init() {}; public init(Yp: Float, Cr_R: Float, Cr_G: Float, Cb_G: Float, Cb_B: Float) { self.Yp = Yp; self.Cr_R = Cr_R; self.Cr_G = Cr_G; self.Cb_G = Cb_G; self.Cb_B = Cb_B } }
public nonisolated(unsafe) let kvImage_YpCbCrToARGBMatrix_ITU_R_601_4: UnsafePointer<vImage_YpCbCrToARGBMatrix>! = { let p = UnsafeMutablePointer<vImage_YpCbCrToARGBMatrix>.allocate(capacity: 1); p.initialize(to: .init(Yp: 1, Cr_R: 1.402, Cr_G: -0.714136, Cb_G: -0.344136, Cb_B: 1.772)); return UnsafePointer(p) }()
public nonisolated(unsafe) let kvImage_YpCbCrToARGBMatrix_ITU_R_709_2: UnsafePointer<vImage_YpCbCrToARGBMatrix>! = { let p = UnsafeMutablePointer<vImage_YpCbCrToARGBMatrix>.allocate(capacity: 1); p.initialize(to: .init(Yp: 1, Cr_R: 1.5748, Cr_G: -0.468124, Cb_G: -0.187324, Cb_B: 1.8556)); return UnsafePointer(p) }()
public struct vImage_YpCbCrToARGB: Sendable { var matrix = vImage_YpCbCrToARGBMatrix(), range = vImage_YpCbCrPixelRange(); public init() {} }
public typealias vImageYpCbCrType = UInt32
public typealias vImageARGBType = UInt32
public let kvImage420Yp8_Cb8_Cr8: UInt32 = 3, kvImage420Yp8_CbCr8: UInt32 = 4, kvImageARGB8888: UInt32 = 0
@discardableResult public func vImageConvert_YpCbCrToARGB_GenerateConversion(_ matrix: UnsafePointer<vImage_YpCbCrToARGBMatrix>, _ pixelRange: UnsafePointer<vImage_YpCbCrPixelRange>, _ outInfo: UnsafeMutablePointer<vImage_YpCbCrToARGB>, _ inYpCbCrType: vImageYpCbCrType, _ outARGBType: vImageARGBType, _ flags: vImage_Flags) -> vImage_Error { outInfo.pointee.matrix = matrix.pointee; outInfo.pointee.range = pixelRange.pointee; return kvImageNoError }
private func video(_ dest: Buffers, _ info: vImage_YpCbCrToARGB, _ map: [UInt8], _ alpha: UInt8, _ at: (Int, Int) -> (UInt8, UInt8, UInt8)) -> vImage_Error {
  let b = dest.pointee, r = info.range, m = info.matrix, ky = 255 * m.Yp / Float(max(r.YpRangeMax - r.Yp_bias, 1)), kc = 255 / Float(max(2 * (r.CbCrRangeMax - r.CbCr_bias), 1)); guard let to = b.data else { return kvImageNullPointerArgument }
  for y in 0..<Int(b.height) { for x in 0..<Int(b.width) {
    let (l, u, v) = at(x, y), Y = Float(min(max(Int32(l), r.YpMin), r.YpMax) - r.Yp_bias) * ky, cb = Float(min(max(Int32(u), r.CbCrMin), r.CbCrMax) - r.CbCr_bias) * kc, cr = Float(min(max(Int32(v), r.CbCrMin), r.CbCrMax) - r.CbCr_bias) * kc
    let p = Four(Float(alpha), Y + m.Cr_R * cr, Y + m.Cr_G * cr + m.Cb_G * cb, Y + m.Cb_B * cb), q = to + y * b.rowBytes + 4 * x; for i in 0..<4 { Byte.store(p[Int(map[i])], q + i) }
  } }; return kvImageNoError
}
@discardableResult public func vImageConvert_420Yp8_CbCr8ToARGB8888(_ srcYp: UnsafePointer<vImage_Buffer>, _ srcCbCr: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ info: UnsafePointer<vImage_YpCbCrToARGB>, _ permuteMap: UnsafePointer<UInt8>?, _ alpha: UInt8, _ flags: vImage_Flags) -> vImage_Error {
  let l = srcYp.pointee, c = srcCbCr.pointee; guard let p = l.data, let q = c.data else { return kvImageNullPointerArgument }; guard dest.pointee.width <= l.width, dest.pointee.height <= l.height else { return kvImageRoiLargerThanInputBuffer }
  return video(dest, info.pointee, permuteMap.map { p in (0..<4).map { p[$0] } } ?? [0, 1, 2, 3], alpha) { x, y in let at = q + y / 2 * c.rowBytes + x / 2 * 2; return (p.load(fromByteOffset: y * l.rowBytes + x, as: UInt8.self), at.load(as: UInt8.self), at.load(fromByteOffset: 1, as: UInt8.self)) }
}
@discardableResult public func vImageConvert_420Yp8_Cb8_Cr8ToARGB8888(_ srcYp: UnsafePointer<vImage_Buffer>, _ srcCb: UnsafePointer<vImage_Buffer>, _ srcCr: UnsafePointer<vImage_Buffer>, _ dest: UnsafePointer<vImage_Buffer>, _ info: UnsafePointer<vImage_YpCbCrToARGB>, _ permuteMap: UnsafePointer<UInt8>?, _ alpha: UInt8, _ flags: vImage_Flags) -> vImage_Error {
  let l = srcYp.pointee, u = srcCb.pointee, v = srcCr.pointee; guard let p = l.data, let q = u.data, let s = v.data else { return kvImageNullPointerArgument }; guard dest.pointee.width <= l.width, dest.pointee.height <= l.height else { return kvImageRoiLargerThanInputBuffer }
  return video(dest, info.pointee, permuteMap.map { p in (0..<4).map { p[$0] } } ?? [0, 1, 2, 3], alpha) { x, y in (p.load(fromByteOffset: y * l.rowBytes + x, as: UInt8.self), q.load(fromByteOffset: y / 2 * u.rowBytes + x / 2, as: UInt8.self), s.load(fromByteOffset: y / 2 * v.rowBytes + x / 2, as: UInt8.self)) }
}
@discardableResult public func vImageBuffer_Init(_ buf: UnsafeMutablePointer<vImage_Buffer>, _ height: vImagePixelCount, _ width: vImagePixelCount, _ pixelBits: UInt32, _ flags: vImage_Flags) -> vImage_Error {
  let row = (Int(width) * Int(pixelBits) / 8 + 63) / 64 * 64; buf.pointee.width = width; buf.pointee.height = height; buf.pointee.rowBytes = row; if flags & UInt32(kvImageNoAllocate) != 0 { return 64 }
  guard let data = malloc(max(row * Int(height), 1)) else { return kvImageMemoryAllocationError }; buf.pointee.data = data; return kvImageNoError
}
extension vImage { public struct Options: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public var flags: vImage_Flags { UInt32(rawValue) }
  public static let noFlags = Self([]), leaveAlphaUnchanged = Self(rawValue: 1), copyInPlace = Self(rawValue: 2), backgroundColorFill = Self(rawValue: 4), imageExtend = Self(rawValue: 8), doNotTile = Self(rawValue: 16), highQualityResampling = Self(rawValue: 32), truncateKernel = Self(rawValue: 64), getTempBufferSize = Self(rawValue: 128), printDiagnosticsToConsole = Self(rawValue: 256), noAllocate = Self(rawValue: 512), hdrContent = Self(rawValue: 1024), doNotClamp = Self(rawValue: 2048) } }
extension vImage_Buffer { public func copy(destinationBuffer: inout vImage_Buffer, pixelSize: Int, flags: vImage.Options = .noFlags) throws { let status = withUnsafePointer(to: self) { from in vImageCopyBuffer(from, &destinationBuffer, pixelSize, flags.flags) }; if status != 0 { throw vImage.Error(rawValue: status) ?? .invalidParameter } } }

#if canImport(CoreGraphics)
public struct vImage_CGImageFormat {
  public var bitsPerComponent: UInt32 = 0, bitsPerPixel: UInt32 = 0, colorSpace: Unmanaged<CGColorSpace>!, bitmapInfo = CGBitmapInfo(), version: UInt32 = 0, decode: UnsafePointer<CGFloat>!, renderingIntent = CGColorRenderingIntent.defaultIntent
  public init() {}
  public init(bitsPerComponent: UInt32, bitsPerPixel: UInt32, colorSpace: Unmanaged<CGColorSpace>!, bitmapInfo: CGBitmapInfo, version: UInt32, decode: UnsafePointer<CGFloat>!, renderingIntent: CGColorRenderingIntent) { self.bitsPerComponent = bitsPerComponent; self.bitsPerPixel = bitsPerPixel; self.colorSpace = colorSpace; self.bitmapInfo = bitmapInfo; self.version = version; self.decode = decode; self.renderingIntent = renderingIntent }
  public init?(bitsPerComponent: Int, bitsPerPixel: Int, colorSpace: CGColorSpace, bitmapInfo: CGBitmapInfo, renderingIntent: CGColorRenderingIntent = .defaultIntent) { guard bitsPerComponent > 0, bitsPerPixel >= bitsPerComponent else { return nil }; self.bitsPerComponent = UInt32(bitsPerComponent); self.bitsPerPixel = UInt32(bitsPerPixel); self.colorSpace = .passRetained(colorSpace); self.bitmapInfo = bitmapInfo; self.renderingIntent = renderingIntent }
  public init?(cgImage: CGImage) { guard let space = cgImage.colorSpace else { return nil }; self.init(bitsPerComponent: cgImage.bitsPerComponent, bitsPerPixel: cgImage.bitsPerPixel, colorSpace: space, bitmapInfo: cgImage.bitmapInfo, renderingIntent: cgImage.renderingIntent) }
  public var componentCount: Int { bitsPerComponent == 0 ? 0 : Int(bitsPerPixel / bitsPerComponent) }
}
@discardableResult public func vImageBuffer_InitWithCGImage(_ buf: UnsafeMutablePointer<vImage_Buffer>, _ format: UnsafeMutablePointer<vImage_CGImageFormat>, _ backgroundColor: UnsafePointer<CGFloat>?, _ image: CGImage, _ flags: vImage_Flags) -> vImage_Error {
  if format.pointee.bitsPerComponent == 0 { guard let own = vImage_CGImageFormat(cgImage: image) else { return kvImageInvalidParameter }; format.pointee = own }
  let f = format.pointee, given = flags & UInt32(kvImageNoAllocate) != 0
  if given { guard buf.pointee.data != nil, Int(buf.pointee.width) == image.width, Int(buf.pointee.height) == image.height else { return kvImageInvalidParameter } } else { let status = vImageBuffer_Init(buf, UInt(image.height), UInt(image.width), f.bitsPerPixel, flags); if status != 0 { return status } }
  // Memory in the picture's own layout is copied. Everything else is drawn.
  if Int(f.bitsPerPixel) == image.bitsPerPixel, Int(f.bitsPerComponent) == image.bitsPerComponent, f.bitmapInfo == image.bitmapInfo, let data = image.dataProvider?.data as Data? { let row = min(image.bytesPerRow, buf.pointee.rowBytes); if data.count >= image.bytesPerRow * (image.height - 1) + row { data.withUnsafeBytes { raw in for y in 0..<image.height { (buf.pointee.data + y * buf.pointee.rowBytes).copyMemory(from: raw.baseAddress! + y * image.bytesPerRow, byteCount: row) } }; return kvImageNoError } }
  // Where the alpha comes first in memory, it is drawn behind the colors and moved: not every Core Graphics here draws on such pixels.
  let info = f.bitmapInfo.rawValue, alpha = info & 0x1f, little = info & 0x7000 == 0x2000, leads = f.bitsPerPixel == 32 && f.bitsPerComponent == 8 && (1...6).contains(alpha) && (alpha % 2 == 0) != little
  guard let context = CGContext(data: buf.pointee.data, width: image.width, height: image.height, bitsPerComponent: Int(f.bitsPerComponent), bytesPerRow: buf.pointee.rowBytes, space: f.colorSpace?.takeUnretainedValue() ?? CGColorSpaceCreateDeviceRGB(), bitmapInfo: leads ? (alpha % 2 == 0 ? info - 1 : info + 1) : info) else {
    // Core Graphics doesn't draw on such pixels. The picture is drawn on others and converted.
    var status = kvImageInvalidParameter
    if let plain = vImage_CGImageFormat(bitsPerComponent: 8, bitsPerPixel: 32, colorSpace: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGBitmapInfo(rawValue: 1)), plain.bitsPerPixel != f.bitsPerPixel || plain.bitsPerComponent != f.bitsPerComponent || plain.bitmapInfo != f.bitmapInfo {
      var from = vImage_Buffer(), a = plain; status = vImageBuffer_InitWithCGImage(&from, &a, nil, image, 0)
      if status == 0 { status = vImageConverter_CreateWithCGImageFormat(&a, format, backgroundColor, 0, &status)?.takeRetainedValue().run([from], [buf.pointee]) ?? status; free(from.data) }
    }
    if status != 0, !given { free(buf.pointee.data); buf.pointee.data = nil }; return status
  }
  let box = CGRect(x: 0, y: 0, width: image.width, height: image.height); context.clear(box); context.draw(image, in: box)
  if leads { for y in 0..<image.height { let row = (buf.pointee.data + y * buf.pointee.rowBytes).assumingMemoryBound(to: UInt32.self); for x in 0..<image.width { row[x] = row[x] << 8 | row[x] >> 24 } } }
  return kvImageNoError
}
/// `userData`'s callback is called at once, since the memory is copied.
public func vImageCreateCGImageFromBuffer(_ buf: UnsafePointer<vImage_Buffer>, _ format: UnsafePointer<vImage_CGImageFormat>, _ callback: ((UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void)?, _ userData: UnsafeMutableRawPointer?, _ flags: vImage_Flags, _ error: UnsafeMutablePointer<vImage_Error>?) -> Unmanaged<CGImage>? {
  let b = buf.pointee, f = format.pointee; guard let from = b.data else { error?.pointee = kvImageNullPointerArgument; return nil }
  let data = Data(bytes: from, count: b.rowBytes * Int(b.height)); guard let provider = CGDataProvider(data: data as CFData), let image = CGImage(width: Int(b.width), height: Int(b.height), bitsPerComponent: Int(f.bitsPerComponent), bitsPerPixel: Int(f.bitsPerPixel), bytesPerRow: b.rowBytes, space: f.colorSpace?.takeUnretainedValue() ?? CGColorSpaceCreateDeviceRGB(), bitmapInfo: f.bitmapInfo, provider: provider, decode: f.decode, shouldInterpolate: false, intent: f.renderingIntent) else { error?.pointee = kvImageInvalidParameter; return nil }
  callback?(userData, from); error?.pointee = kvImageNoError; return .passRetained(image)
}
extension vImage_Buffer {
  public init(cgImage: CGImage, format: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws { self.init(); var format = format; let status = vImageBuffer_InitWithCGImage(&self, &format, nil, cgImage, flags.flags); if status != 0 { throw vImage.Error(rawValue: status) ?? .invalidParameter } }
  public init(cgImage: CGImage, flags: vImage.Options = .noFlags) throws { guard let format = vImage_CGImageFormat(cgImage: cgImage) else { throw vImage.Error.invalidParameter }; try self.init(cgImage: cgImage, format: format, flags: flags) }
  public func createCGImage(format: vImage_CGImageFormat, flags: vImage.Options = .noFlags) throws -> CGImage { var format = format, copy = self, status = 0; guard let image = vImageCreateCGImageFromBuffer(&copy, &format, nil, nil, flags.flags, &status) else { throw vImage.Error(rawValue: status) ?? .invalidParameter }; return image.takeRetainedValue() }
  public var size: CGSize { CGSize(width: Int(width), height: Int(height)) }
}
#endif
