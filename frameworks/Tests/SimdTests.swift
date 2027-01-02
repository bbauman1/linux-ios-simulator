import Foundation
import simd

@main struct SimdTests {
  static func near(_ a: simd_double3, _ b: simd_double3) -> Bool { simd_distance(a, b) < 1e-9 }
  static func shared() {
    // All matrices share these operators, so that long arithmetic on plain numbers still compiles beside them.
    let m = simd_float3x3(diagonal: .init(1, 2, 3)), n = simd_float3x3(diagonal: .init(4, 4, 4)), wide = simd_double4x2([.init(1, 2), .init(3, 4), .init(5, 6), .init(7, 8)])
    check(2 * m + n * 0.5 - m == simd_float3x3(diagonal: .init(3, 4, 5)) && -m == m * -1 && -(wide - 2 * wide) == wide && (0.5 * simd_float4x4(4) + simd_float4x4(1)) * simd_float4(1, 2, 3, 4) == simd_float4(3, 6, 9, 12), "shared operators")
    let r = 2, s: Float = 1, weights = r > 1 ? (-r...r).map { $0 == 0 ? 1 : exp(-Float($0 * $0) / (2 * s * s)) } : [1], tone = (0..<4).map { Float(sin(Double(r * 4410 + $0) * 441 * 2 * .pi / 44100) * 0.5) }
    check(weights.count == 5 && abs(weights[1] - 0.60653) < 0.0001 && abs(tone[1] - 0.484292) < 0.0001, "long arithmetic")
    // Each of these took over 4 seconds, or too long, with one more operator for two kinds of matrices.
    let base = SIMD3<Float>(1, 2, 3), part: Float = 0.5
    let gray: SIMD3<Float>
    gray = (SIMD3(0.93, 0.995, 1.10) * part * 0.72 + base * 0.28) * (1 - max(part, 0) * 0.62)
    let lit = base * max(sin(part * s), 0.02) * 0.105 + base * 0.62 + gray * 0.25 + base * part * 0.05
    check(abs(gray.x - 0.42421) < 0.0001 && abs(lit.x - (0.05034 + 0.62 + 0.10605 + 0.025)) < 0.0001, "long arithmetic on vectors")
    let odd = SIMD3<Float>(.nan, 2, .nan), low = SIMD3<Float>(0, 0, 1)
    check(simd_clamp(odd, low, SIMD3(repeating: 15.9)) == [0, 2, 1] && simd_min(low, odd) == [0, 0, 1] && simd_max(SIMD8<Float>(repeating: .nan), .one) == .one && simd_min(Float.nan, 3) == 3 && simd_max(3, Float.nan) == 3, "a number wins")
    // Vectors beside all of that
    let x = SIMD3<Float>(1, 0, 0), y = SIMD3<Float>(0, 1, 0), z = SIMD3<Float>(0, 0, 1), inner = SIMD3<Float>(2, 3, 4), u = (Float(0.5), Float(0)), d = SIMD3<Float>(0.6, 0, 0.8)
    let flat = x * u.0 * simd_dot(abs(x), inner) + y * u.1 * simd_dot(abs(y), inner) + z * simd_dot(abs(z), inner), facing = simd_normalize(z + x * tan(u.1 * .pi / 4) + y * tan(u.1 * .pi / 4))
    var c = inner; c += inner * (0.315392 * 0.315392 / 4 * (3 * d.z * d.z - 1))
    check(flat == SIMD3(1, 0, 4) && facing == z && abs(c.x - 2.045758) < 0.0001 && [x].contains { abs($0.x - $0.y) < 1.5 && abs($0.y - $0.z) < 0.5 }, "long arithmetic with vectors")
    // Every pair of shapes that fits
    let a23 = simd_float2x3([.init(1, 2, 3), .init(4, 5, 6)]), a42 = simd_float4x2([.init(1, 0), .init(0, 1), .init(1, 1), .init(2, 0)]), a34 = simd_float3x4([.init(1, 0, 0, 1), .init(0, 1, 0, 0), .init(0, 0, 2, 0)])
    let p: simd_float4x3 = a23 * a42, q: simd_float2x4 = a34 * a23, w: simd_float3x3 = p * a34, one = simd_float2(1, 1) * a42, two: simd_float3 = a23 * simd_float2(1, -1)
    check(p.columns.2 == .init(5, 7, 9) && p.columns.3 == .init(2, 4, 6) && q.columns.1 == .init(4, 5, 12, 4) && w.columns.0 == .init(3, 6, 9) && one == .init(1, 1, 2, 2) && two == .init(-3, -3, -3), "products of shapes")
  }
  static func main() {
    let a = simd_double3(1, 2, 3), b = simd_double3(4, -5, 6)
    same(simd_dot(a, b), 12, "dot"); same(cross(a, b), simd_double3(27, 6, -13), "cross"); same(simd_length(simd_double2(3, 4)), 5, "length"); same(simd_abs(b), simd_double3(4, 5, 6), "abs"); same(simd_abs(simd_int2(-3, 2)), simd_int2(3, 2), "abs of whole numbers")
    same(simd_min(a, b), simd_double3(1, -5, 3), "min"); same(clamp(b, min: 0, max: 5), simd_double3(4, 0, 5), "clamp"); same(mix(a, b, t: 0.5), simd_double3(2.5, -1.5, 4.5), "mix"); same(sign(b), simd_double3(1, -1, 1), "sign")
    same(smoothstep(simd_double2(0.5, 2), edge0: .zero, edge1: .one), simd_double2(0.5, 1), "smoothstep"); same(reflect(simd_double2(1, -1), n: simd_double2(0, 1)), simd_double2(1, 1), "reflect")
    let m = simd_double4x4(rows: [.init(2, 0, 0, 5), .init(0, 3, 0, 6), .init(0, 0, 4, 7), .init(0, 0, 0, 1)])
    same(m * simd_double4(1, 1, 1, 1), simd_double4(7, 9, 11, 1), "matrix and vector"); same(m.columns.3, simd_double4(5, 6, 7, 1), "column"); same(m[3, 1], 6, "one number"); same(m.determinant, 24, "determinant")
    check(simd_almost_equal_elements(m * m.inverse, matrix_identity_double4x4, 1e-12), "inverse"); same(m.transpose.columns.0, simd_double4(2, 0, 0, 5), "transpose")
    let swapped = simd_double3x3(rows: [.init(0, 1, 2), .init(1, 0, 3), .init(4, -3, 8)])
    check(abs(swapped.determinant + 2) < 1e-12, "determinant with a zero first"); check(simd_almost_equal_elements(swapped.inverse * swapped, .init(1), 1e-12), "inverse with a zero first"); same(simd_double3x3().determinant, 0, "no inverse")
    let wide = simd_double3x2([.init(1, 2), .init(3, 4), .init(5, 6)]), tall = simd_double2x3([.init(1, 0, 1), .init(0, 1, 1)])
    same(wide * tall, simd_double2x2(.init(6, 8), .init(8, 10)), "shapes")
    same(simd_float4x4(diagonal: .init(1, 2, 3, 4)) * simd_float4(repeating: 1), simd_float4(1, 2, 3, 4), "float")
    let q = simd_quatd(angle: .pi / 2, axis: .init(0, 0, 1))
    check(near(q.act(.init(1, 0, 0)), .init(0, 1, 0)), "turn"); check(near(simd_double3x3(q) * .init(1, 0, 0), .init(0, 1, 0)), "as a matrix"); check(abs(q.angle - .pi / 2) < 1e-12, "angle"); check(near(q.axis, .init(0, 0, 1)), "axis")
    check(near((q * q).act(.init(1, 0, 0)), .init(-1, 0, 0)), "twice"); check(near((q * q.inverse).act(a), a), "there and back")
    for turn in [q, simd_quatd(angle: 3, axis: simd_normalize(a)), simd_quatd(angle: 3, axis: simd_normalize(b)), simd_quatd(angle: 3.1, axis: .init(0, 1, 0))] { check(near(simd_quatd(simd_double3x3(turn)).act(b), turn.act(b)), "from a matrix") }
    check(near(simd_quatd(from: .init(1, 0, 0), to: .init(-1, 0, 0)).act(.init(1, 0, 0)), .init(-1, 0, 0)), "half a turn"); check(near(simd_slerp(simd_quatd(angle: 0, axis: .init(0, 0, 1)), q, 0.5).act(.init(1, 0, 0)), simd_normalize(.init(1, 1, 0))), "half way")
    // The functions for one type give what the generic ones give.
    func generic<V: SIMD>(_ x: V, _ y: V) -> [V] where V.Scalar: FloatingPoint {
      [simd_min(x, y), simd_max(x, y), simd_clamp(x, .zero, y), simd_abs(x), simd_mix(x, y, V(repeating: 1)), simd_sign(x), simd_reflect(x, y), simd_normalize(y), V(repeating: simd_dot(x, y)), V(repeating: simd_distance(x, y))]
    }
    let x = simd_float4(-1, 0.5, 3, 2), y = simd_float4(1, 2, 2, 4)
    check([simd_min(x, y), simd_max(x, y), simd_clamp(x, .zero, y), simd_abs(x), simd_mix(x, y, simd_float4(repeating: 1)), simd_sign(x), simd_reflect(x, y), simd_normalize(y), .init(repeating: simd_dot(x, y)), .init(repeating: simd_distance(x, y))] == generic(x, y), "functions for one type")
    same(simd_clamp(x, .zero, .one), simd_float4(0, 0.5, 1, 1), "clamp"); same(simd_mix(simd_double2(0, 2), simd_double2(4, 4), 0.5), simd_double2(2, 3), "mix")
    // C's math functions, number by number
    let sixteen = simd_float16((0..<16).map { Float($0) * 0.3 - 2 }), waves = sin(sixteen), powers = pow(simd_float3(1, 2, 3), .init(2, 3, 0.5))
    check((0..<16).allSatisfy { waves[$0] == sin(sixteen[$0]) }, "sine of 16"); check(powers == simd_float3(1, 8, Float(3).squareRoot()), "powers \(powers)")
    same(exp(simd_double2(0, 1)), simd_double2(1, M_E), "exp"); same(floor(simd_float4(-0.5, 0.5, 1, 2.9)), simd_float4(-1, 0, 1, 2), "floor"); same(atan2(simd_double2(1, 0), .init(0, -1)), simd_double2(.pi / 2, .pi), "atan2")
    same(sinpi(simd_double8(0, 0.5, 1, 1.5, 2, -0.5, 101, 0.25)), simd_double8(0, 1, 0, -1, 0, -1, 0, sin(.pi / 4)), "sinpi"); same(cospi(simd_double4(0, 0.5, 1, -1)), simd_double4(1, 0, -1, -1), "cospi")
    same(fmin(simd_float2(.nan, 1), .init(2, 0)), simd_float2(2, 0), "fmin")
    var turned = q; turned *= 2; same(turned.vector, q.vector * 2, "scaled in place"); turned /= 2; same(turned, q, "divided in place"); turned -= q; same(turned.vector, .zero, "taken away"); turned = q; turned /= q; check(near(turned.act(a), a), "divided by itself")
    var small = simd_quatf(ix: 0, iy: 0, iz: 1, r: 0); small *= 0.5; same(small.imag.z, 0.5, "float in place")

    check(simd_quatd().normalized == simd_quatd(ix: 0, iy: 0, iz: 0, r: 1) && simd_quatf().normalized == simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), "an empty turn is none")
    shared()
    let f: Float = 1.75, w: Int32 = -4
    check(simd_clamp(f, 0, 1) == 1 && simd_mix(f, 2.75, 0.5) == 2.25 && simd_fract(-0.25) == 0.75 && simd_step(2, f) == 0 && simd_smoothstep(1, 2, 1.5) == 0.5 && simd_sign(-f) == -1 && simd_max(f, 3) == 3, "single numbers")
    check(simd_abs(w) == 4 && simd_clamp(w, -2, 2) == -2 && simd_min(3, 2) == 2 && simd_rsqrt(4.0) == 0.5, "whole numbers")
    same(matrix_multiply(m, m), m * m, "matrix_multiply"); same(matrix_multiply(m, simd_double4(1, 1, 1, 1)), m * simd_double4(1, 1, 1, 1), "with a vector")
    let two = simd_float2(1, 2), four = simd_int4(1, 2, 3, 4)
    check(simd_make_float3(two, 3) == [1, 2, 3] && simd_make_float3(0, two) == [0, 1, 2] && simd_make_float2(simd_float4(5, 6, 7, 8)) == [5, 6], "vectors from parts")
    check(simd_make_int2(four) == [1, 2] && simd_make_int4(simd_make_int3(four)) == [1, 2, 3, 0] && simd_make_uint4(1, 2, 3, 4) == [1, 2, 3, 4], "missing parts are 0")
    check(simd_make_float4(two, two) == [1, 2, 1, 2] && simd_make_float4(1, two, 3) == [1, 1, 2, 3] && simd_make_float4(9) == [9, 0, 0, 0], "four from parts")
    check(simd_equal(two, two) && !simd_equal(two, -two) && simd_equal(simd_matrix(two, two), simd_float2x2(columns: (two, two))), "equal, and matrices from columns")
    finish("simd")
  }
}
