/// What all matrices and quaternions can do alike. One operator for all of them: with one for each type, long
/// arithmetic on plain numbers takes the compiler too long wherever simd or Metal is imported.
public protocol _SimMatrix {
  associatedtype _Number: BinaryFloatingPoint & ExpressibleByFloatLiteral
  static func _sum(_ a: Self, _ b: Self) -> Self
  static func _difference(_ a: Self, _ b: Self) -> Self
  static func _scaled(_ a: _Number, _ b: Self) -> Self
}
extension _SimMatrix {
  @inlinable public static prefix func - (a: Self) -> Self { _scaled(-1, a) }
  @inlinable public static func + (a: Self, b: Self) -> Self { _sum(a, b) }
  @inlinable public static func - (a: Self, b: Self) -> Self { _difference(a, b) }
  @inlinable public static func * (a: _Number, b: Self) -> Self { _scaled(a, b) }
  @inlinable public static func * (a: Self, b: _Number) -> Self { _scaled(b, a) }
}
