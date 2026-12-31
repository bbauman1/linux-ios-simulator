/// What all matrices and quaternions can do alike. One operator for all of them: with one for each type, and for each pair
/// of types that can be multiplied, long arithmetic on plain numbers or vectors takes the compiler too long wherever simd or
/// Metal is imported. They are also second choice, so that the compiler tries plain numbers and vectors first.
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
  @_disfavoredOverload public static func * (a: Self, b: _Row) -> _Column { _applied(a, b) }
  @_disfavoredOverload public static func * (a: _Column, b: Self) -> _Row { _applied(a, b) }
  @_disfavoredOverload public static func * <B: _Sim2Columns>(a: Self, b: B) -> _By2 where B._Column == _Row { _two(_applied(a, b.columns.0), _applied(a, b.columns.1)) }
  @_disfavoredOverload public static func * <B: _Sim3Columns>(a: Self, b: B) -> _By3 where B._Column == _Row { _three(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2)) }
  @_disfavoredOverload public static func * <B: _Sim4Columns>(a: Self, b: B) -> _By4 where B._Column == _Row { _four(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2), _applied(a, b.columns.3)) }
}
