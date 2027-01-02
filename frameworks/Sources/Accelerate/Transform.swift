import Foundation

public typealias FFTRadix = Int32
public typealias FFTDirection = Int32
public let FFT_FORWARD = 1, FFT_INVERSE = -1, FFT_RADIX2 = 0, FFT_RADIX3 = 1, FFT_RADIX5 = 2, kFFTDirection_Forward = 1, kFFTDirection_Inverse = -1, kFFTRadix2 = 0, kFFTRadix3 = 1, kFFTRadix5 = 2
public let vDSP_HALF_WINDOW = 1, vDSP_HANN_DENORM = 0, vDSP_HANN_NORM = 2, vDSP_Version0 = 1155, vDSP_Version1 = 0
public typealias FFTSetup = OpaquePointer
public typealias FFTSetupD = OpaquePointer
public typealias vDSP_DFT_Setup = OpaquePointer
public typealias vDSP_DFT_SetupD = OpaquePointer
public typealias vDSP_DFT_Interleaved_Setup = OpaquePointer
public typealias vDSP_DFT_Interleaved_SetupD = OpaquePointer
public typealias vDSP_biquad_Setup = OpaquePointer
public typealias vDSP_biquad_SetupD = OpaquePointer
public typealias vDSP_biquadm_Setup = OpaquePointer
public typealias vDSP_biquadm_SetupD = OpaquePointer
public enum vDSP_DFT_Direction: Int32, Sendable { case FORWARD = 1, INVERSE = -1 }
public enum vDSP_DFT_RealtoComplex: Int32, Sendable { case interleaved_ComplextoComplex = 0, interleaved_RealtoComplex = 1 }
public enum vDSP_DCT_Type: Int32, Sendable { case II = 2, III = 3, IV = 4 }
public struct vDSP_int24: Sendable { public var bytes: (UInt8, UInt8, UInt8); public init() { bytes = (0, 0, 0) }; public init(bytes: (UInt8, UInt8, UInt8)) { self.bytes = bytes } }
public struct vDSP_uint24: Sendable { public var bytes: (UInt8, UInt8, UInt8); public init() { bytes = (0, 0, 0) }; public init(bytes: (UInt8, UInt8, UInt8)) { self.bytes = bytes } }

func whole<A: BinaryFloatingPoint, B: FixedWidthInteger>(_ x: A) -> B { x.isNaN ? 0 : x <= A(B.min) ? .min : x >= A(B.max) ? .max : B(x) }
@inline(__always) func total<T: BinaryFloatingPoint>(_ a: UnsafePointer<T>, _ ia: Int, _ n: UInt, _ each: (T) -> T) -> T { var sum: T = 0; for i in 0..<Int(n) { sum += each(a[i * ia]) }; return sum }
@inline(__always) func first<T: BinaryFloatingPoint>(_ a: UnsafePointer<T>, _ ia: Int, _ n: UInt, _ start: T, _ each: (T) -> T, than better: (T, T) -> Bool) -> (T, UInt) { var best = start, at = 0; for i in 0..<Int(n) { let x = each(a[i * ia]); if better(x, best) { best = x; at = i * ia } }; return (best, UInt(at)) }
/// A filter over a picture. Pixels too close to the edge for it are 0.
func filter<T: BinaryFloatingPoint>(_ a: UnsafePointer<T>, _ rows: Int, _ columns: Int, _ f: UnsafePointer<T>, _ c: UnsafeMutablePointer<T>, _ p: Int, _ q: Int) {
  var out = [T](repeating: 0, count: rows * columns)
  if rows >= p, columns >= q { for y in p / 2..<rows - p / 2 { for x in q / 2..<columns - q / 2 { var sum: T = 0; for i in 0..<p { for j in 0..<q { sum += a[(y - p / 2 + i) * columns + x - q / 2 + j] * f[i * q + j] } }; out[y * columns + x] = sum } } }
  for i in out.indices { c[i] = out[i] }
}
/// The sum of products, with the first vector conjugated if `s` is -1.
func dot(_ a: UnsafePointer<DSPSplitComplex>, _ ia: Int, _ b: UnsafePointer<DSPSplitComplex>, _ ib: Int, _ n: UInt, _ s: Float) -> (Float, Float) {
  let a = a.pointee, b = b.pointee; var x: Float = 0, y: Float = 0; for i in 0..<Int(n) { let ar = a.realp[i * ia], ai = s * a.imagp[i * ia], br = b.realp[i * ib], bi = b.imagp[i * ib]; let p = ar * br - ai * bi, q = ar * bi + ai * br; x += p; y += q }; return (x, y)
}
func dot(_ a: UnsafePointer<DSPDoubleSplitComplex>, _ ia: Int, _ b: UnsafePointer<DSPDoubleSplitComplex>, _ ib: Int, _ n: UInt, _ s: Double) -> (Double, Double) {
  let a = a.pointee, b = b.pointee; var x = 0.0, y = 0.0; for i in 0..<Int(n) { let ar = a.realp[i * ia], ai = s * a.imagp[i * ia], br = b.realp[i * ib], bi = b.imagp[i * ib]; let p = ar * br - ai * bi, q = ar * bi + ai * br; x += p; y += q }; return (x, y)
}
func dftLength(_ n: UInt, _ least: UInt) -> Bool { [1, 3, 5, 15].contains { (f: UInt) -> Bool in let power = n / f; return n % f == 0 && power.nonzeroBitCount == 1 && power >= least } }

/// A complex Fourier transform of one length, made of factors 2, 3, 5 and whatever is left. Not scaled in either direction.
final class Plan<T: BinaryFloatingPoint>: @unchecked Sendable {
  let n: Int, factors: [Int], cosines: [T], sines: [T]
  init(_ n: Int) {
    self.n = n; var rest = n, found: [Int] = []; for f in [4, 2, 3, 5] { while rest % f == 0, rest > 1 { found.append(f); rest /= f } }
    var f = 7; while rest > 1 { while rest % f == 0 { found.append(f); rest /= f }; f += 2 }
    factors = found; let step = 2 * Double.pi / Double(n); cosines = (0..<n).map { (i: Int) -> T in T(cos(step * Double(i))) }; sines = (0..<n).map { (i: Int) -> T in T(-sin(step * Double(i))) }
  }
  @_specialize(where T == Float) @_specialize(where T == Double)
  func run(_ ar: UnsafePointer<T>, _ ai: UnsafePointer<T>, _ ia: Int, _ cr: UnsafeMutablePointer<T>, _ ci: UnsafeMutablePointer<T>, _ ic: Int, back: Bool) {
    // Swapping the parts on the way in and out turns the direction around.
    let (ar, ai) = back ? (ai, ar) : (ar, ai), (cr, ci) = back ? (ci, cr) : (cr, ci), n = n
    if n == 1 { let x = ar[0], y = ai[0]; cr[0] = x; ci[0] = y; return }
    withUnsafeTemporaryAllocation(of: T.self, capacity: 4 * n) { room in cosines.withUnsafeBufferPointer { w in sines.withUnsafeBufferPointer { v in
      var x = room.baseAddress!, y = x + n, x2 = y + n, y2 = x2 + n, done = 1, left = n
      for i in 0..<n { x[i] = ar[i * ia]; y[i] = ai[i * ia] }
      // Each step takes a factor out, and leaves its results in order.
      for f in factors {
        left /= f
        for k in 0..<done {
          let turn = k * left
          for j in 0..<left {
            let from = (k * f) * left + j, to = k * left + j, jump = done * left
            switch f {
            case 2:
              let c = w[turn], s = v[turn], p = x[from + left], q = y[from + left], r = p * c - q * s, i = p * s + q * c, a = x[from], b = y[from]
              x2[to] = a + r; y2[to] = b + i; x2[to + jump] = a - r; y2[to + jump] = b - i
            case 4:
              let c1 = w[turn], s1 = v[turn], c2 = w[2 * turn], s2 = v[2 * turn], c3 = w[3 * turn], s3 = v[3 * turn], f1 = from + left, f2 = f1 + left, f3 = f2 + left
              let r0 = x[from], i0 = y[from], r1 = x[f1] * c1 - y[f1] * s1, i1 = x[f1] * s1 + y[f1] * c1, r2 = x[f2] * c2 - y[f2] * s2, i2 = x[f2] * s2 + y[f2] * c2, r3 = x[f3] * c3 - y[f3] * s3, i3 = x[f3] * s3 + y[f3] * c3
              let a = r0 + r2, b = i0 + i2, c = r0 - r2, d = i0 - i2, e = r1 + r3, g = i1 + i3, h = r1 - r3, l = i1 - i3
              x2[to] = a + e; y2[to] = b + g; x2[to + jump] = c + l; y2[to + jump] = d - h; x2[to + 2 * jump] = a - e; y2[to + 2 * jump] = b - g; x2[to + 3 * jump] = c - l; y2[to + 3 * jump] = d + h
            default:
              for m in 0..<f {
                var r = x[from], i = y[from], step = (turn + m * done * left) % n, at = 0; let add = step
                for q in 1..<f { at += add; if at >= n { at -= n }; step = at; let c = w[step], s = v[step], p = x[from + q * left], z = y[from + q * left]; r += p * c - z * s; i += p * s + z * c }
                x2[to + m * jump] = r; y2[to + m * jump] = i
              }
            }
          }
        }
        done *= f; swap(&x, &x2); swap(&y, &y2)
      }
      for i in 0..<n { cr[i * ic] = x[i]; ci[i * ic] = y[i] }
    } } }
  }
}
/// Real numbers through a complex transform of half the length.
@_specialize(where T == Float) @_specialize(where T == Double)
func real<T: BinaryFloatingPoint>(_ plan: Plan<T>, _ ar: UnsafePointer<T>, _ ai: UnsafePointer<T>, _ ia: Int, _ cr: UnsafeMutablePointer<T>, _ ci: UnsafeMutablePointer<T>, _ ic: Int, back: Bool) {
  let n = plan.n
  withUnsafeTemporaryAllocation(of: T.self, capacity: 2 * n) { room in
    let x = room.baseAddress!, y = x + n
    if back { for i in 0..<n { x[i] = ar[i * ia]; y[i] = ai[i * ia] } } else { plan.run(ar, ai, ia, x, y, 1, back: false) }
    let a = x[0], b = y[0]; if back { x[0] = a + b; y[0] = a - b } else { x[0] = 2 * (a + b); y[0] = 2 * (a - b) }
    if n > 1 { for k in 1...n / 2 {
      let j = n - k, angle = Double.pi * Double(k) / Double(n), c = T(cos(angle)), s = T(sin(angle)), p = x[k], q = y[k], r = x[j], t = y[j]
      let er = p + r, ei = q - t, dr = p - r, di = q + t   // the even part, and the odd one before its turn
      if back { let u = -(di * c + dr * s), v = dr * c - di * s; x[k] = er + u; y[k] = ei + v; x[j] = er - u; y[j] = v - ei }
      else { let u = di * c - dr * s, v = -(dr * c + di * s); x[k] = er + u; y[k] = ei + v; x[j] = er - u; y[j] = v - ei }
    } }
    if back { plan.run(x, y, 1, cr, ci, ic, back: true) } else { for i in 0..<n { cr[i * ic] = x[i]; ci[i * ic] = y[i] } }
  }
}
final class Setup<T: BinaryFloatingPoint>: @unchecked Sendable {
  enum Kind { case complex, real, cosine2, cosine3, cosine4 }
  let length: Int, kind: Kind, back: Bool, lock = NSLock(); var plans: [Int: Plan<T>] = [:]
  init(length: Int, _ kind: Kind, back: Bool) { self.length = length; self.kind = kind; self.back = back }
  convenience init(most: Int) { self.init(length: 0, .complex, back: false) }
  func plan(_ n: Int) -> Plan<T> { lock.withLock { if let one = plans[n] { return one }; let one = Plan<T>(n); plans[n] = one; return one } }
  var id: OpaquePointer { OpaquePointer(Unmanaged.passRetained(self).toOpaque()) }
  static func of(_ id: OpaquePointer) -> Setup { Unmanaged<Setup>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  static func end(_ id: OpaquePointer?) { if let id { Unmanaged<Setup>.fromOpaque(UnsafeRawPointer(id)).release() } }
}
/// Cosine transforms of the second, third and fourth kind, through a complex one
func cosine(_ s: Setup<Float>, _ a: UnsafePointer<Float>, _ c: UnsafeMutablePointer<Float>) {
  let n = s.length, a = Array(UnsafeBufferPointer(start: a, count: n)); var x = [Float](repeating: 0, count: n), y = x
  func turn(_ part: Double) -> (Float, Float) { let angle = Double.pi * part / Double(n); return (Float(cos(angle)), Float(sin(angle))) }
  switch s.kind {
  case .cosine3:
    for k in 0..<n { let (p, q) = turn(Double(k) / 2), v = k == 0 ? 0 : a[n - k]; x[k] = (a[k] * p + v * q) / 2; y[k] = (a[k] * q - v * p) / 2 }
    s.plan(n).run(x, y, 1, &x, &y, 1, back: true); for i in 0..<n / 2 { c[2 * i] = x[i]; c[2 * i + 1] = x[n - 1 - i] }
  case .cosine4:
    let h = n / 2; x = Array(x.prefix(h)); y = x
    for i in 0..<h { let (p, q) = turn(Double(4 * i + 1) / 4), u = a[2 * i], v = a[n - 1 - 2 * i]; x[i] = u * p + v * q; y[i] = v * p - u * q }
    s.plan(h).run(x, y, 1, &x, &y, 1, back: false); for k in 0..<h { let (p, q) = turn(Double(k)); c[2 * k] = x[k] * p + y[k] * q; c[n - 1 - 2 * k] = x[k] * q - y[k] * p }
  default:
    for i in 0..<n / 2 { x[i] = a[2 * i]; x[n - 1 - i] = a[2 * i + 1] }
    s.plan(n).run(x, y, 1, &x, &y, 1, back: false); for k in 0..<n { let (p, q) = turn(Double(k) / 2); c[k] = x[k] * p + y[k] * q }
  }
}
final class Biquad<T: BinaryFloatingPoint>: @unchecked Sendable {
  let sections: Int, channels: Int; var numbers: [T], state: [T], active: [Bool]
  /// Numbers on their way to new values: each sample goes `rate` of what is left, and the last `limit` at once.
  var targets: [T] = [], rate: T = 1, limit: T = 0
  init(_ numbers: UnsafePointer<Double>, sections: Int, channels: Int) { self.numbers = (0..<5 * sections * channels).map { T(numbers[$0]) }; self.sections = sections; self.channels = channels; state = Array(repeating: 0, count: channels * (2 * sections + 2)); active = Array(repeating: true, count: sections) }
  var id: OpaquePointer { OpaquePointer(Unmanaged.passRetained(self).toOpaque()) }
  static func of(_ id: OpaquePointer) -> Biquad { Unmanaged<Biquad>.fromOpaque(UnsafeRawPointer(id)).takeUnretainedValue() }
  static func end(_ id: OpaquePointer?) { if let id { Unmanaged<Biquad>.fromOpaque(UnsafeRawPointer(id)).release() } }
  func run(_ channel: Int, _ delay: UnsafeMutablePointer<T>, _ x: UnsafePointer<T>, _ ix: Int, _ y: UnsafeMutablePointer<T>, _ iy: Int, _ n: Int) {
    let moves = !targets.isEmpty
    for i in 0..<n {
      var one = x[i * ix]
      for s in 0..<sections {
        let k = 5 * (s * channels + channel), d = delay + 2 * s
        if moves { for j in k..<k + 5 { let rest = targets[j] - numbers[j]; numbers[j] = abs(rest) < limit ? targets[j] : numbers[j] + rate * rest } }
        let out = !active[s] ? one : numbers[k] * one + numbers[k + 1] * d[1] + numbers[k + 2] * d[0] - numbers[k + 3] * d[3] - numbers[k + 4] * d[2]
        d[0] = d[1]; d[1] = one; one = out
      }
      let last = delay + 2 * sections; last[0] = last[1]; last[1] = one; y[i * iy] = one
    }
  }
  /// Every channel, with the state that the setup keeps
  func run(_ x: UnsafeMutablePointer<UnsafePointer<T>>, _ ix: Int, _ y: UnsafeMutablePointer<UnsafeMutablePointer<T>>, _ iy: Int, _ n: Int) {
    let each = 2 * sections + 2
    state.withUnsafeMutableBufferPointer { state in for i in 0..<channels { run(i, state.baseAddress! + i * each, x[i], ix, y[i], iy, n) } }
    if !targets.isEmpty, targets == numbers { targets = [] }
  }
  /// New numbers for some sections and channels, in the order of the first ones
  func set<U: BinaryFloatingPoint>(_ new: UnsafePointer<U>, _ section: Int, _ channel: Int, _ sections: Int, _ channels: Int, rate: Float? = nil, limit: Float = 0) {
    var all = targets.isEmpty ? numbers : targets
    for s in 0..<sections { for c in 0..<channels { for j in 0..<5 {
      let to = 5 * ((section + s) * self.channels + channel + c) + j, value = T(new[5 * (s * channels + c) + j])
      all[to] = value; if rate == nil { numbers[to] = value }
    } } }
    if let rate { self.rate = T(rate); self.limit = T(limit); targets = all } else if !targets.isEmpty { targets = all }
  }
}
