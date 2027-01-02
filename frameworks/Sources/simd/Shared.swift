/// What all matrices and quaternions can do alike. One operator for all of them: with one for each type, and for each pair
/// of types that can be multiplied, long arithmetic on plain numbers or vectors takes the compiler too long wherever simd or
/// Metal is imported. They are also second choice, so that the compiler tries plain numbers and vectors first. Even one more `*`
/// for the two most used matrices alone made it need over 4 seconds for a line instead of 0.1, so `@_specialize` makes those quick.
public protocol _SimMatrix {
  associatedtype _Number: BinaryFloatingPoint
  static func _minus(_ a: Self) -> Self
  static func _sum(_ a: Self, _ b: Self) -> Self
  static func _difference(_ a: Self, _ b: Self) -> Self
  static func _scaled(_ a: _Number, _ b: Self) -> Self
}
extension _SimMatrix {
  public static prefix func - (a: Self) -> Self { _minus(a) }
  @_disfavoredOverload public static func + (a: Self, b: Self) -> Self { _sum(a, b) }
  @_disfavoredOverload public static func - (a: Self, b: Self) -> Self { _difference(a, b) }
  @_disfavoredOverload public static func * (a: _Number, b: Self) -> Self { _scaled(a, b) }
  @_disfavoredOverload public static func * (a: Self, b: _Number) -> Self { _scaled(b, a) }
}
/// Columns of type Column; Row has a number for each of them. ByN is a matrix with N such columns.
public protocol _SimGrid: _SimMatrix {
  associatedtype _Column: SIMD; associatedtype _Row: SIMD; associatedtype _By2; associatedtype _By3; associatedtype _By4
  static func _applied(_ a: Self, _ b: _Row) -> _Column
  static func _applied(_ a: _Column, _ b: Self) -> _Row
  static func _two(_ a: _Column, _ b: _Column) -> _By2
  static func _three(_ a: _Column, _ b: _Column, _ c: _Column) -> _By3
  static func _four(_ a: _Column, _ b: _Column, _ c: _Column, _ d: _Column) -> _By4
}
public protocol _Sim2Columns: _SimGrid { var columns: (_Column, _Column) { get } }
public protocol _Sim3Columns: _SimGrid { var columns: (_Column, _Column, _Column) { get } }
public protocol _Sim4Columns: _SimGrid { var columns: (_Column, _Column, _Column, _Column) { get } }
@_disfavoredOverload public func matrix_multiply<A: _SimGrid>(_ a: A, _ b: A._Row) -> A._Column { a * b }
@_disfavoredOverload public func matrix_multiply<A: _SimGrid>(_ a: A._Column, _ b: A) -> A._Row { a * b }
@_disfavoredOverload public func matrix_multiply<A: _SimGrid, B: _Sim2Columns>(_ a: A, _ b: B) -> A._By2 where B._Column == A._Row { a * b }
@_disfavoredOverload public func matrix_multiply<A: _SimGrid, B: _Sim3Columns>(_ a: A, _ b: B) -> A._By3 where B._Column == A._Row { a * b }
@_disfavoredOverload public func matrix_multiply<A: _SimGrid, B: _Sim4Columns>(_ a: A, _ b: B) -> A._By4 where B._Column == A._Row { a * b }
extension _SimGrid {
  @_specialize(where Self == simd_float3x3) @_specialize(where Self == simd_float4x4) @_specialize(where Self == simd_double3x3) @_specialize(where Self == simd_double4x4)
  @_disfavoredOverload public static func * (a: Self, b: _Row) -> _Column { _applied(a, b) }
  @_disfavoredOverload public static func * (a: _Column, b: Self) -> _Row { _applied(a, b) }
  @_disfavoredOverload public static func * <B: _Sim2Columns>(a: Self, b: B) -> _By2 where B._Column == _Row { _two(_applied(a, b.columns.0), _applied(a, b.columns.1)) }
  @_specialize(where Self == simd_float3x3, B == simd_float3x3) @_specialize(where Self == simd_double3x3, B == simd_double3x3)
  @_disfavoredOverload public static func * <B: _Sim3Columns>(a: Self, b: B) -> _By3 where B._Column == _Row { _three(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2)) }
  @_specialize(where Self == simd_float4x4, B == simd_float4x4) @_specialize(where Self == simd_double4x4, B == simd_double4x4)
  @_disfavoredOverload public static func * <B: _Sim4Columns>(a: Self, b: B) -> _By4 where B._Column == _Row { _four(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2), _applied(a, b.columns.3)) }
}

// MARK: C's math functions for every number of a vector

/// Float and Double, each with the functions for its vectors
public protocol _SimMath: SIMDScalar {
  static func _acos<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _asin<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _atan<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _cos<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _sin<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _tan<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _acosh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _asinh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _atanh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _cosh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _sinh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _tanh<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _exp<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _exp2<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _expm1<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _log<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _log2<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _log10<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _log1p<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _cbrt<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _erf<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _erfc<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _tgamma<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _sqrt<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _ceil<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _floor<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _rint<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _round<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _trunc<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _fabs<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _exp10<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _sinpi<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _cospi<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _tanpi<V: SIMD>(_ x: V) -> V where V.Scalar == Self
  static func _atan2<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _pow<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _fmod<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _remainder<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _hypot<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _copysign<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _nextafter<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _fdim<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _fmin<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _fmax<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar == Self
  static func _fma<V: SIMD>(_ x: V, _ y: V, _ z: V) -> V where V.Scalar == Self
}
// These are second choice, so that the compiler tries plain numbers first. Otherwise a formula for a sound, with one sin and six
// products, is too much for it. For the same reason one function takes vectors of both kinds of numbers.
@_disfavoredOverload public func acos<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._acos(x) }
@_disfavoredOverload public func asin<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._asin(x) }
@_disfavoredOverload public func atan<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._atan(x) }
@_disfavoredOverload public func cos<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._cos(x) }
@_disfavoredOverload public func sin<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._sin(x) }
@_disfavoredOverload public func tan<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._tan(x) }
@_disfavoredOverload public func acosh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._acosh(x) }
@_disfavoredOverload public func asinh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._asinh(x) }
@_disfavoredOverload public func atanh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._atanh(x) }
@_disfavoredOverload public func cosh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._cosh(x) }
@_disfavoredOverload public func sinh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._sinh(x) }
@_disfavoredOverload public func tanh<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._tanh(x) }
@_disfavoredOverload public func exp<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._exp(x) }
@_disfavoredOverload public func exp2<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._exp2(x) }
@_disfavoredOverload public func expm1<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._expm1(x) }
@_disfavoredOverload public func log<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._log(x) }
@_disfavoredOverload public func log2<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._log2(x) }
@_disfavoredOverload public func log10<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._log10(x) }
@_disfavoredOverload public func log1p<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._log1p(x) }
@_disfavoredOverload public func cbrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._cbrt(x) }
@_disfavoredOverload public func erf<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._erf(x) }
@_disfavoredOverload public func erfc<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._erfc(x) }
@_disfavoredOverload public func tgamma<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._tgamma(x) }
@_disfavoredOverload public func sqrt<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._sqrt(x) }
@_disfavoredOverload public func ceil<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._ceil(x) }
@_disfavoredOverload public func floor<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._floor(x) }
@_disfavoredOverload public func rint<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._rint(x) }
@_disfavoredOverload public func round<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._round(x) }
@_disfavoredOverload public func trunc<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._trunc(x) }
@_disfavoredOverload public func fabs<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._fabs(x) }
@_disfavoredOverload public func exp10<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._exp10(x) }
@_disfavoredOverload public func sinpi<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._sinpi(x) }
@_disfavoredOverload public func cospi<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._cospi(x) }
@_disfavoredOverload public func tanpi<V: SIMD>(_ x: V) -> V where V.Scalar: _SimMath { V.Scalar._tanpi(x) }
@_disfavoredOverload public func atan2<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._atan2(x, y) }
@_disfavoredOverload public func pow<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._pow(x, y) }
@_disfavoredOverload public func fmod<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._fmod(x, y) }
@_disfavoredOverload public func remainder<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._remainder(x, y) }
@_disfavoredOverload public func hypot<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._hypot(x, y) }
@_disfavoredOverload public func copysign<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._copysign(x, y) }
@_disfavoredOverload public func nextafter<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._nextafter(x, y) }
@_disfavoredOverload public func fdim<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._fdim(x, y) }
@_disfavoredOverload public func fmin<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._fmin(x, y) }
@_disfavoredOverload public func fmax<V: SIMD>(_ x: V, _ y: V) -> V where V.Scalar: _SimMath { V.Scalar._fmax(x, y) }
@_disfavoredOverload public func fma<V: SIMD>(_ x: V, _ y: V, _ z: V) -> V where V.Scalar: _SimMath { V.Scalar._fma(x, y, z) }
