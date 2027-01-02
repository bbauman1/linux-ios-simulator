import Foundation

extension SIMD {
  /// How Swift 4 said it. Apple's SDK still has this, marked as old.
  @available(swift, deprecated: 5, renamed: "init(repeating:)")
  public init(_ scalar: Scalar) { self.init(repeating: scalar) }
}
#if SIM_OBJC_RUNTIME
@_exported import SimDarwin  // As on Apple's systems, where simd brings the C math functions along
#endif

// Functions for vectors of any size. The vectors themselves are Swift's own SIMD types.

public typealias simd_double2 = SIMD2<Double>
public typealias simd_double3 = SIMD3<Double>
public typealias simd_double4 = SIMD4<Double>
public typealias simd_double8 = SIMD8<Double>
public typealias simd_float2 = SIMD2<Float>
public typealias simd_float3 = SIMD3<Float>
public typealias simd_float4 = SIMD4<Float>
public typealias simd_float8 = SIMD8<Float>
public typealias simd_float16 = SIMD16<Float>
public typealias simd_int2 = SIMD2<Int32>
public typealias simd_int3 = SIMD3<Int32>
public typealias simd_int4 = SIMD4<Int32>
public typealias simd_uint2 = SIMD2<UInt32>
public typealias simd_uint3 = SIMD3<UInt32>
public typealias simd_uint4 = SIMD4<UInt32>
public typealias simd_uchar4 = SIMD4<UInt8>
public typealias simd_uchar16 = SIMD16<UInt8>
public typealias simd_short2 = SIMD2<Int16>
public typealias simd_short4 = SIMD4<Int16>
public typealias simd_long2 = SIMD2<Int>
public typealias simd_long4 = SIMD4<Int>
public typealias vector_double2 = simd_double2
public typealias vector_double3 = simd_double3
public typealias vector_double4 = simd_double4
public typealias vector_float2 = simd_float2
public typealias vector_float3 = simd_float3
public typealias vector_float4 = simd_float4
public typealias vector_int2 = simd_int2
public typealias vector_int3 = simd_int3
public typealias vector_int4 = simd_int4
public typealias vector_uint2 = simd_uint2
public typealias vector_uint3 = simd_uint3
public typealias vector_uint4 = simd_uint4
public typealias float2 = simd_float2
public typealias float3 = simd_float3
public typealias float4 = simd_float4
public typealias double2 = simd_double2
public typealias double3 = simd_double3
public typealias double4 = simd_double4
public typealias int2 = simd_int2
public typealias int3 = simd_int3
public typealias int4 = simd_int4
public typealias uint2 = simd_uint2
public typealias uint3 = simd_uint3
public typealias uint4 = simd_uint4
public typealias simd_bool = Bool

// The older makers, whose type comes from what they are given.
@inlinable public func vector2<T: SIMDScalar>(_ x: T, _ y: T) -> SIMD2<T> { SIMD2(x, y) }
@inlinable public func vector3<T: SIMDScalar>(_ x: T, _ y: T, _ z: T) -> SIMD3<T> { SIMD3(x, y, z) }
@inlinable public func vector3<T: SIMDScalar>(_ xy: SIMD2<T>, _ z: T) -> SIMD3<T> { SIMD3(xy, z) }
@inlinable public func vector4<T: SIMDScalar>(_ x: T, _ y: T, _ z: T, _ w: T) -> SIMD4<T> { SIMD4(x, y, z, w) }
@inlinable public func vector4<T: SIMDScalar>(_ xyz: SIMD3<T>, _ w: T) -> SIMD4<T> { SIMD4(xyz, w) }
@inlinable public func vector4<T: SIMDScalar>(_ xy: SIMD2<T>, _ zw: SIMD2<T>) -> SIMD4<T> { SIMD4(lowHalf: xy, highHalf: zw) }


@inlinable public func simd_dot<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * b).sum() }
@inlinable public func dot<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * b).sum() }
@inlinable public func simd_length_squared<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum() }
@inlinable public func length_squared<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum() }
@inlinable public func simd_length<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum().squareRoot() }
@inlinable public func length<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { (a * a).sum().squareRoot() }
@inlinable public func simd_distance_squared<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { simd_length_squared(a - b) }
@inlinable public func distance_squared<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { simd_length_squared(a - b) }
@inlinable public func simd_distance<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { simd_length(a - b) }
@inlinable public func distance<V: SIMD>(_ a: V, _ b: V) -> V.Scalar where V.Scalar: FloatingPoint { simd_length(a - b) }
@inlinable public func simd_normalize<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a / simd_length(a) }
@inlinable public func normalize<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a / simd_length(a) }
@inlinable public func simd_project<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func project<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: FloatingPoint { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func simd_reflect<V: SIMD>(_ a: V, _ n: V) -> V where V.Scalar: FloatingPoint { a - n * (2 * simd_dot(a, n)) }
@inlinable public func reflect<V: SIMD>(_ a: V, n: V) -> V where V.Scalar: FloatingPoint { simd_reflect(a, n) }
@inlinable public func simd_abs<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.replacing(with: -a, where: a .< 0) }
@_disfavoredOverload @inlinable public func abs<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a.replacing(with: -a, where: a .< 0) }
@inlinable public func simd_abs<V: SIMD>(_ a: V) -> V where V.Scalar: FixedWidthInteger & SignedInteger { a.replacing(with: 0 &- a, where: a .< 0) }
@inlinable public func simd_sign<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { V.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func sign<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { V.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func simd_min<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable { a.replacing(with: b, where: b .< a) }
@_disfavoredOverload @inlinable public func min<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable { a.replacing(with: b, where: b .< a) }
@inlinable public func simd_max<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable { a.replacing(with: b, where: b .> a) }
@_disfavoredOverload @inlinable public func max<V: SIMD>(_ a: V, _ b: V) -> V where V.Scalar: Comparable { a.replacing(with: b, where: b .> a) }
@inlinable public func simd_clamp<V: SIMD>(_ a: V, _ low: V, _ high: V) -> V where V.Scalar: Comparable { simd_min(simd_max(a, low), high) }
@inlinable public func clamp<V: SIMD>(_ a: V, min: V, max: V) -> V where V.Scalar: Comparable { simd_clamp(a, min, max) }
@inlinable public func clamp<V: SIMD>(_ a: V, min: V.Scalar, max: V.Scalar) -> V where V.Scalar: Comparable { simd_clamp(a, V(repeating: min), V(repeating: max)) }
@inlinable public func simd_mix<V: SIMD>(_ a: V, _ b: V, _ t: V) -> V where V.Scalar: FloatingPoint { a + (b - a) * t }
@inlinable public func simd_mix<V: SIMD>(_ a: V, _ b: V, _ t: V.Scalar) -> V where V.Scalar: FloatingPoint { a + (b - a) * t }
@inlinable public func mix<V: SIMD>(_ a: V, _ b: V, t: V) -> V where V.Scalar: FloatingPoint { simd_mix(a, b, t) }
@inlinable public func mix<V: SIMD>(_ a: V, _ b: V, t: V.Scalar) -> V where V.Scalar: FloatingPoint { simd_mix(a, b, t) }
@inlinable public func simd_smoothstep<V: SIMD>(_ low: V, _ high: V, _ a: V) -> V where V.Scalar: FloatingPoint { let t = simd_clamp((a - low) / (high - low), .zero, .one); return t * t * (V(repeating: 3) - 2 * t) }
@inlinable public func smoothstep<V: SIMD>(_ a: V, edge0: V, edge1: V) -> V where V.Scalar: FloatingPoint { simd_smoothstep(edge0, edge1, a) }
@inlinable public func simd_step<V: SIMD>(_ edge: V, _ a: V) -> V where V.Scalar: FloatingPoint { V.one.replacing(with: 0, where: a .< edge) }
@inlinable public func step<V: SIMD>(_ a: V, edge: V) -> V where V.Scalar: FloatingPoint { simd_step(edge, a) }
@inlinable public func simd_fract<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a - a.rounded(.down) }
@inlinable public func fract<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { a - a.rounded(.down) }
@inlinable public func simd_recip<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { 1 / a }
@inlinable public func recip<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { 1 / a }
@inlinable public func simd_rsqrt<V: SIMD>(_ a: V) -> V where V.Scalar: FloatingPoint { 1 / a.squareRoot() }
@inlinable public func simd_muladd<V: SIMD>(_ a: V, _ b: V, _ c: V) -> V where V.Scalar: FloatingPoint { a * b + c }
@inlinable public func simd_reduce_add<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.sum() }
@inlinable public func reduce_add<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: FloatingPoint { a.sum() }
@inlinable public func simd_reduce_min<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: Comparable { a.min() }
@inlinable public func reduce_min<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: Comparable { a.min() }
@inlinable public func simd_reduce_max<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: Comparable { a.max() }
@inlinable public func reduce_max<V: SIMD>(_ a: V) -> V.Scalar where V.Scalar: Comparable { a.max() }

// Single whole numbers, as in simd's C header
@inlinable public func simd_abs(_ a: Int32) -> Int32 { a < 0 ? 0 &- a : a }
@inlinable public func simd_min(_ a: Int32, _ b: Int32) -> Int32 { b < a ? b : a }
@inlinable public func simd_max(_ a: Int32, _ b: Int32) -> Int32 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: Int32, _ low: Int32, _ high: Int32) -> Int32 { simd_min(simd_max(a, low), high) }
@inlinable public func simd_min(_ a: UInt32, _ b: UInt32) -> UInt32 { b < a ? b : a }
@inlinable public func simd_max(_ a: UInt32, _ b: UInt32) -> UInt32 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: UInt32, _ low: UInt32, _ high: UInt32) -> UInt32 { simd_min(simd_max(a, low), high) }
@inlinable public func simd_abs(_ a: Int) -> Int { a < 0 ? 0 &- a : a }
@inlinable public func simd_min(_ a: Int, _ b: Int) -> Int { b < a ? b : a }
@inlinable public func simd_max(_ a: Int, _ b: Int) -> Int { b > a ? b : a }
@inlinable public func simd_clamp(_ a: Int, _ low: Int, _ high: Int) -> Int { simd_min(simd_max(a, low), high) }
@inlinable public func simd_min(_ a: UInt, _ b: UInt) -> UInt { b < a ? b : a }
@inlinable public func simd_max(_ a: UInt, _ b: UInt) -> UInt { b > a ? b : a }
@inlinable public func simd_clamp(_ a: UInt, _ low: UInt, _ high: UInt) -> UInt { simd_min(simd_max(a, low), high) }
@inlinable public func simd_abs(_ a: Int16) -> Int16 { a < 0 ? 0 &- a : a }
@inlinable public func simd_min(_ a: Int16, _ b: Int16) -> Int16 { b < a ? b : a }
@inlinable public func simd_max(_ a: Int16, _ b: Int16) -> Int16 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: Int16, _ low: Int16, _ high: Int16) -> Int16 { simd_min(simd_max(a, low), high) }
@inlinable public func simd_min(_ a: UInt16, _ b: UInt16) -> UInt16 { b < a ? b : a }
@inlinable public func simd_max(_ a: UInt16, _ b: UInt16) -> UInt16 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: UInt16, _ low: UInt16, _ high: UInt16) -> UInt16 { simd_min(simd_max(a, low), high) }
@inlinable public func simd_abs(_ a: Int8) -> Int8 { a < 0 ? 0 &- a : a }
@inlinable public func simd_min(_ a: Int8, _ b: Int8) -> Int8 { b < a ? b : a }
@inlinable public func simd_max(_ a: Int8, _ b: Int8) -> Int8 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: Int8, _ low: Int8, _ high: Int8) -> Int8 { simd_min(simd_max(a, low), high) }
@inlinable public func simd_min(_ a: UInt8, _ b: UInt8) -> UInt8 { b < a ? b : a }
@inlinable public func simd_max(_ a: UInt8, _ b: UInt8) -> UInt8 { b > a ? b : a }
@inlinable public func simd_clamp(_ a: UInt8, _ low: UInt8, _ high: UInt8) -> UInt8 { simd_min(simd_max(a, low), high) }

/// Whether the highest bit is set in any, or in every, element: what a comparison of two vectors gives in C.
@inlinable public func simd_any<V: SIMD>(_ x: V) -> Bool where V.Scalar: FixedWidthInteger {
    for i in x.indices where x[i].leadingZeroBitCount == 0 { return true }
    return false
}
@inlinable public func simd_all<V: SIMD>(_ x: V) -> Bool where V.Scalar: FixedWidthInteger {
    for i in x.indices where x[i].leadingZeroBitCount != 0 { return false }
    return true
}
/// The elements of `y` where the mask's highest bit is set, and those of `x` elsewhere.
@inlinable public func simd_select<V: SIMD>(_ x: V, _ y: V, _ mask: V.MaskStorage) -> V {
    var out = x
    for i in x.indices where mask[i].leadingZeroBitCount == 0 { out[i] = y[i] }
    return out
}
