// What the eye sees and the amounts of light behind it: the curve of sRGB. Pictures need this for every pixel, so the power is worked out for four numbers at once.

/// `x` to the power of `y`, to about six digits. What is 0 or less gives 0.
@inline(__always) func power(_ x: SIMD4<Float>, _ y: SIMD4<Float>) -> SIMD4<Float> {
  typealias Bits = SIMD4<Int32>
  // x = m * 2^e, with m around 1. The logarithm of m is a short row of powers of t.
  let bits = unsafeBitCast(x, to: Bits.self), e = (bits &- 0x3f35_04f3) &>> 23, m = unsafeBitCast(bits &- (e &<< 23), to: SIMD4<Float>.self)
  let t = (m - 1) / (m + 1), u = t * t
  // Adding 1.5 * 2^23 leaves a whole number in the lowest bits.
  let whole: Float = 12_582_912, wholeBits: Int32 = 0x4b40_0000
  let exponent = unsafeBitCast(e &+ wholeBits, to: SIMD4<Float>.self) - whole
  let series = (((u * 0.320_598_9 + 0.412_198_58) * u + 0.577_078_04) * u + 0.961_796_7) * u + 2.885_390_1
  var p = (exponent + t * series) * y
  p.replace(with: -126, where: p .< -126); p.replace(with: 127, where: p .> 127)
  let r = p + whole, f = p - (r - whole)
  let low = ((f * 1.540_353e-4 + 1.333_355_8e-3) * f + 9.618_129e-3) * f + 5.550_410_9e-2
  let part = ((low * f + 0.240_226_51) * f + 0.693_147_18) * f + 1
  var out = unsafeBitCast(unsafeBitCast(part, to: Bits.self) &+ ((unsafeBitCast(r, to: Bits.self) &- wholeBits) &<< 23), to: SIMD4<Float>.self)
  out.replace(with: 0, where: x .<= 0)
  return out
}
func linear(_ v: SIMD4<Float>) -> SIMD4<Float> {
  var new = power((v + 0.055) / 1.055, .init(repeating: 2.4)); new.replace(with: v / 12.92, where: v .<= 0.04045); return new
}
func encoded(_ v: SIMD4<Float>) -> SIMD4<Float> {
  var new = power(v, .init(repeating: 1 / 2.4)) * 1.055 - 0.055; new.replace(with: v * 12.92, where: v .<= 0.003_130_8); return new
}
func linear(_ v: Float) -> Float { v <= 0.04045 ? v / 12.92 : power(.init(repeating: (v + 0.055) / 1.055), .init(repeating: 2.4)).x }
func encoded(_ v: Float) -> Float { v <= 0.0031308 ? v * 12.92 : power(.init(repeating: v), .init(repeating: 1 / 2.4)).x * 1.055 - 0.055 }
// The standard library's own look at one number after the other. These four at once, and pass over what isn't a number as those do.
@inline(__always) func pointwiseMax(_ a: SIMD4<Float>, _ b: SIMD4<Float>) -> SIMD4<Float> { a.replacing(with: b, where: (b .> a) .| (a .!= a)) }
@inline(__always) func pointwiseMin(_ a: SIMD4<Float>, _ b: SIMD4<Float>) -> SIMD4<Float> { a.replacing(with: b, where: (b .< a) .| (a .!= a)) }

/// A change of single amounts of light between 0 and 1, kept as a table. The steps are finer where it is dark.
struct Steps {
  private let points: [SIMD4<Float>], last: Int32
  /// `make` gets four amounts at once, and may treat each of the four differently.
  init(_ make: (SIMD4<Float>) -> SIMD4<Float>) {
    let count = 4096
    points = (0...count).map { let t = Float($0) / Float(count); return make(.init(repeating: t * t)) }; last = Int32(count - 1)
  }
  func callAsFunction(_ v: SIMD4<Float>) -> SIMD4<Float> {
    let t = pointwiseMin(pointwiseMax(v, .zero), .one).squareRoot() * Float(last + 1)
    return points.withUnsafeBufferPointer { points in
      func at(_ c: Int) -> Float { let i = min(Int32(t[c]), last), p = points.baseAddress! + Int(i), low = p[0][c]; return low + (p[1][c] - low) * (t[c] - Float(i)) }
      return .init(at(0), at(1), at(2), at(3))
    }
  }
}
