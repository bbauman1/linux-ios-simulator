import Foundation

// Matrices and quaternions of Double. build.sh makes the ones of Float from this file, by replacing the word.
// The types themselves are C's, in modules/simd/simd.h, so an app's own C headers can use them.

public func simd_cross(_ a: simd_double3, _ b: simd_double3) -> simd_double3 {
  let x: Double = a.y * b.z - a.z * b.y, y: Double = a.z * b.x - a.x * b.z, z: Double = a.x * b.y - a.y * b.x
  return simd_double3(x, y, z)
}
public func simd_cross(_ a: simd_double2, _ b: simd_double2) -> simd_double3 { .init(0, 0, a.x * b.y - a.y * b.x) }
public func cross(_ a: simd_double3, _ b: simd_double3) -> simd_double3 { simd_cross(a, b) }
public func cross(_ a: simd_double2, _ b: simd_double2) -> simd_double3 { simd_cross(a, b) }

/// 2 columns of 2
extension simd_double2x2: _SimGrid, _Sim2Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x2; public typealias _By3 = simd_double3x2; public typealias _By4 = simd_double4x2
  public static func _two(_ a: simd_double2, _ b: simd_double2) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2, _ d: simd_double2) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double2, _ c1: simd_double2) { self.init(columns: (c0, c1)) }
  public init(_ columns: [simd_double2]) { precondition(columns.count == 2); self.init(columns: (columns[0], columns[1])) }
  public init(rows: [simd_double2]) { precondition(rows.count == 2); self.init(simd_double2(rows[0].x, rows[1].x), simd_double2(rows[0].y, rows[1].y)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double2) { self.init(simd_double2(d.x, 0), simd_double2(0, d.y)) }
  public subscript(column: Int) -> simd_double2 {
    get { switch column { case 0: columns.0; case 1: columns.1; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double2x2 { simd_double2x2(simd_double2(columns.0.x, columns.1.x), simd_double2(columns.0.y, columns.1.y)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double2.self), try box.decode(simd_double2.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1) }
  public var debugDescription: String { "simd_double2x2([\((0..<2).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double2) -> simd_double2 { var sum: simd_double2 = a.columns.0 * b.x; sum += a.columns.1 * b.y; return sum }
  public static func _applied(_ a: simd_double2, _ b: Self) -> simd_double2 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1)) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
  /// Its numbers are infinite or not numbers when there is no inverse.
  public var inverse: Self { solve().inverse }
  public var determinant: Double { solve().determinant }
  /// Gauss and Jordan, with the largest number of each column as its pivot
  private func solve() -> (inverse: Self, determinant: Double) {
    var a = self, out = Self(1), determinant = 1.0 as Double
    // Works on columns, which gives the same inverse as working on rows.
    for i in 0..<2 {
      var pivot = i
      for j in i..<2 where Swift.abs(a[j, i]) > Swift.abs(a[pivot, i]) { pivot = j }
      if pivot != i { (a[i], a[pivot]) = (a[pivot], a[i]); (out[i], out[pivot]) = (out[pivot], out[i]); determinant = -determinant }
      let by = a[i, i]; determinant *= by
      a[i] /= by; out[i] /= by
      for j in 0..<2 where j != i { let times = a[j, i]; a[j] -= times * a[i]; out[j] -= times * out[i] }
    }
    return (out, determinant.isNaN ? 0 : determinant)
  }
}
public typealias double2x2 = simd_double2x2
public typealias matrix_double2x2 = simd_double2x2
public func simd_transpose(_ a: simd_double2x2) -> simd_double2x2 { a.transpose }
public func simd_mul(_ a: simd_double2x2, _ b: simd_double2) -> simd_double2 { a * b }
public func simd_mul(_ a: simd_double2, _ b: simd_double2x2) -> simd_double2 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double2x2) -> simd_double2x2 { a * b }
public func simd_mul(_ a: simd_double2x2, _ b: simd_double2x2) -> simd_double2x2 { a * b }
public func simd_mul(_ a: simd_double2x2, _ b: simd_double3x2) -> simd_double3x2 { a * b }
public func simd_mul(_ a: simd_double2x2, _ b: simd_double4x2) -> simd_double4x2 { a * b }
public func simd_almost_equal_elements(_ a: simd_double2x2, _ b: simd_double2x2, _ tolerance: Double) -> Bool { (0..<2).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }
public func simd_inverse(_ a: simd_double2x2) -> simd_double2x2 { a.inverse }
public func simd_determinant(_ a: simd_double2x2) -> Double { a.determinant }
public let matrix_identity_double2x2 = simd_double2x2(1)

/// 2 columns of 3
extension simd_double2x3: _SimGrid, _Sim2Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x3; public typealias _By3 = simd_double3x3; public typealias _By4 = simd_double4x3
  public static func _two(_ a: simd_double3, _ b: simd_double3) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3, _ d: simd_double3) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double3, _ c1: simd_double3) { self.init(columns: (c0, c1)) }
  public init(_ columns: [simd_double3]) { precondition(columns.count == 2); self.init(columns: (columns[0], columns[1])) }
  public init(rows: [simd_double2]) { precondition(rows.count == 3); self.init(simd_double3(rows[0].x, rows[1].x, rows[2].x), simd_double3(rows[0].y, rows[1].y, rows[2].y)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double2) { self.init(simd_double3(d.x, 0, 0), simd_double3(0, d.y, 0)) }
  public subscript(column: Int) -> simd_double3 {
    get { switch column { case 0: columns.0; case 1: columns.1; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double3x2 { simd_double3x2(simd_double2(columns.0.x, columns.1.x), simd_double2(columns.0.y, columns.1.y), simd_double2(columns.0.z, columns.1.z)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double3.self), try box.decode(simd_double3.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1) }
  public var debugDescription: String { "simd_double2x3([\((0..<2).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double2) -> simd_double3 { var sum: simd_double3 = a.columns.0 * b.x; sum += a.columns.1 * b.y; return sum }
  public static func _applied(_ a: simd_double3, _ b: Self) -> simd_double2 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1)) }
}
public typealias double2x3 = simd_double2x3
public typealias matrix_double2x3 = simd_double2x3
public func simd_transpose(_ a: simd_double2x3) -> simd_double3x2 { a.transpose }
public func simd_mul(_ a: simd_double2x3, _ b: simd_double2) -> simd_double3 { a * b }
public func simd_mul(_ a: simd_double3, _ b: simd_double2x3) -> simd_double2 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double2x3) -> simd_double2x3 { a * b }
public func simd_mul(_ a: simd_double2x3, _ b: simd_double2x2) -> simd_double2x3 { a * b }
public func simd_mul(_ a: simd_double2x3, _ b: simd_double3x2) -> simd_double3x3 { a * b }
public func simd_mul(_ a: simd_double2x3, _ b: simd_double4x2) -> simd_double4x3 { a * b }
public func simd_almost_equal_elements(_ a: simd_double2x3, _ b: simd_double2x3, _ tolerance: Double) -> Bool { (0..<2).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 2 columns of 4
extension simd_double2x4: _SimGrid, _Sim2Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x4; public typealias _By3 = simd_double3x4; public typealias _By4 = simd_double4x4
  public static func _two(_ a: simd_double4, _ b: simd_double4) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4, _ d: simd_double4) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double4, _ c1: simd_double4) { self.init(columns: (c0, c1)) }
  public init(_ columns: [simd_double4]) { precondition(columns.count == 2); self.init(columns: (columns[0], columns[1])) }
  public init(rows: [simd_double2]) { precondition(rows.count == 4); self.init(simd_double4(rows[0].x, rows[1].x, rows[2].x, rows[3].x), simd_double4(rows[0].y, rows[1].y, rows[2].y, rows[3].y)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double2) { self.init(simd_double4(d.x, 0, 0, 0), simd_double4(0, d.y, 0, 0)) }
  public subscript(column: Int) -> simd_double4 {
    get { switch column { case 0: columns.0; case 1: columns.1; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double4x2 { simd_double4x2(simd_double2(columns.0.x, columns.1.x), simd_double2(columns.0.y, columns.1.y), simd_double2(columns.0.z, columns.1.z), simd_double2(columns.0.w, columns.1.w)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double4.self), try box.decode(simd_double4.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1) }
  public var debugDescription: String { "simd_double2x4([\((0..<2).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double2) -> simd_double4 { var sum: simd_double4 = a.columns.0 * b.x; sum += a.columns.1 * b.y; return sum }
  public static func _applied(_ a: simd_double4, _ b: Self) -> simd_double2 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1)) }
}
public typealias double2x4 = simd_double2x4
public typealias matrix_double2x4 = simd_double2x4
public func simd_transpose(_ a: simd_double2x4) -> simd_double4x2 { a.transpose }
public func simd_mul(_ a: simd_double2x4, _ b: simd_double2) -> simd_double4 { a * b }
public func simd_mul(_ a: simd_double4, _ b: simd_double2x4) -> simd_double2 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double2x4) -> simd_double2x4 { a * b }
public func simd_mul(_ a: simd_double2x4, _ b: simd_double2x2) -> simd_double2x4 { a * b }
public func simd_mul(_ a: simd_double2x4, _ b: simd_double3x2) -> simd_double3x4 { a * b }
public func simd_mul(_ a: simd_double2x4, _ b: simd_double4x2) -> simd_double4x4 { a * b }
public func simd_almost_equal_elements(_ a: simd_double2x4, _ b: simd_double2x4, _ tolerance: Double) -> Bool { (0..<2).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 3 columns of 2
extension simd_double3x2: _SimGrid, _Sim3Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x2; public typealias _By3 = simd_double3x2; public typealias _By4 = simd_double4x2
  public static func _two(_ a: simd_double2, _ b: simd_double2) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2, _ d: simd_double2) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double2, _ c1: simd_double2, _ c2: simd_double2) { self.init(columns: (c0, c1, c2)) }
  public init(_ columns: [simd_double2]) { precondition(columns.count == 3); self.init(columns: (columns[0], columns[1], columns[2])) }
  public init(rows: [simd_double3]) { precondition(rows.count == 2); self.init(simd_double2(rows[0].x, rows[1].x), simd_double2(rows[0].y, rows[1].y), simd_double2(rows[0].z, rows[1].z)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double2) { self.init(simd_double2(d.x, 0), simd_double2(0, d.y), simd_double2(0, 0)) }
  public subscript(column: Int) -> simd_double2 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double2x3 { simd_double2x3(simd_double3(columns.0.x, columns.1.x, columns.2.x), simd_double3(columns.0.y, columns.1.y, columns.2.y)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double2.self), try box.decode(simd_double2.self), try box.decode(simd_double2.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2) }
  public var debugDescription: String { "simd_double3x2([\((0..<3).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double3) -> simd_double2 { var sum: simd_double2 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; return sum }
  public static func _applied(_ a: simd_double2, _ b: Self) -> simd_double3 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2)) }
}
public typealias double3x2 = simd_double3x2
public typealias matrix_double3x2 = simd_double3x2
public func simd_transpose(_ a: simd_double3x2) -> simd_double2x3 { a.transpose }
public func simd_mul(_ a: simd_double3x2, _ b: simd_double3) -> simd_double2 { a * b }
public func simd_mul(_ a: simd_double2, _ b: simd_double3x2) -> simd_double3 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double3x2) -> simd_double3x2 { a * b }
public func simd_mul(_ a: simd_double3x2, _ b: simd_double2x3) -> simd_double2x2 { a * b }
public func simd_mul(_ a: simd_double3x2, _ b: simd_double3x3) -> simd_double3x2 { a * b }
public func simd_mul(_ a: simd_double3x2, _ b: simd_double4x3) -> simd_double4x2 { a * b }
public func simd_almost_equal_elements(_ a: simd_double3x2, _ b: simd_double3x2, _ tolerance: Double) -> Bool { (0..<3).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 3 columns of 3
extension simd_double3x3: _SimGrid, _Sim3Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  // Also by themselves, since a shared operator is slower in debug builds.
  @_disfavoredOverload public static func * (a: Self, b: Self) -> Self { .init(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2)) }
  @_disfavoredOverload public static func * (a: Self, b: simd_double3) -> simd_double3 { _applied(a, b) }
  public typealias _By2 = simd_double2x3; public typealias _By3 = simd_double3x3; public typealias _By4 = simd_double4x3
  public static func _two(_ a: simd_double3, _ b: simd_double3) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3, _ d: simd_double3) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3) { self.init(columns: (c0, c1, c2)) }
  public init(_ columns: [simd_double3]) { precondition(columns.count == 3); self.init(columns: (columns[0], columns[1], columns[2])) }
  public init(rows: [simd_double3]) { precondition(rows.count == 3); self.init(simd_double3(rows[0].x, rows[1].x, rows[2].x), simd_double3(rows[0].y, rows[1].y, rows[2].y), simd_double3(rows[0].z, rows[1].z, rows[2].z)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double3) { self.init(simd_double3(d.x, 0, 0), simd_double3(0, d.y, 0), simd_double3(0, 0, d.z)) }
  public subscript(column: Int) -> simd_double3 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double3x3 { simd_double3x3(simd_double3(columns.0.x, columns.1.x, columns.2.x), simd_double3(columns.0.y, columns.1.y, columns.2.y), simd_double3(columns.0.z, columns.1.z, columns.2.z)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double3.self), try box.decode(simd_double3.self), try box.decode(simd_double3.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2) }
  public var debugDescription: String { "simd_double3x3([\((0..<3).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double3) -> simd_double3 { var sum: simd_double3 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; return sum }
  public static func _applied(_ a: simd_double3, _ b: Self) -> simd_double3 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2)) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
  /// Its numbers are infinite or not numbers when there is no inverse.
  public var inverse: Self { solve().inverse }
  public var determinant: Double { solve().determinant }
  /// Gauss and Jordan, with the largest number of each column as its pivot
  private func solve() -> (inverse: Self, determinant: Double) {
    var a = self, out = Self(1), determinant = 1.0 as Double
    // Works on columns, which gives the same inverse as working on rows.
    for i in 0..<3 {
      var pivot = i
      for j in i..<3 where Swift.abs(a[j, i]) > Swift.abs(a[pivot, i]) { pivot = j }
      if pivot != i { (a[i], a[pivot]) = (a[pivot], a[i]); (out[i], out[pivot]) = (out[pivot], out[i]); determinant = -determinant }
      let by = a[i, i]; determinant *= by
      a[i] /= by; out[i] /= by
      for j in 0..<3 where j != i { let times = a[j, i]; a[j] -= times * a[i]; out[j] -= times * out[i] }
    }
    return (out, determinant.isNaN ? 0 : determinant)
  }
}
public typealias double3x3 = simd_double3x3
public typealias matrix_double3x3 = simd_double3x3
public func simd_transpose(_ a: simd_double3x3) -> simd_double3x3 { a.transpose }
public func simd_mul(_ a: simd_double3x3, _ b: simd_double3) -> simd_double3 { a * b }
public func simd_mul(_ a: simd_double3, _ b: simd_double3x3) -> simd_double3 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double3x3) -> simd_double3x3 { a * b }
public func simd_mul(_ a: simd_double3x3, _ b: simd_double2x3) -> simd_double2x3 { a * b }
public func simd_mul(_ a: simd_double3x3, _ b: simd_double3x3) -> simd_double3x3 { a * b }
public func simd_mul(_ a: simd_double3x3, _ b: simd_double4x3) -> simd_double4x3 { a * b }
public func simd_almost_equal_elements(_ a: simd_double3x3, _ b: simd_double3x3, _ tolerance: Double) -> Bool { (0..<3).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }
public func simd_inverse(_ a: simd_double3x3) -> simd_double3x3 { a.inverse }
public func simd_determinant(_ a: simd_double3x3) -> Double { a.determinant }
public let matrix_identity_double3x3 = simd_double3x3(1)

/// 3 columns of 4
extension simd_double3x4: _SimGrid, _Sim3Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x4; public typealias _By3 = simd_double3x4; public typealias _By4 = simd_double4x4
  public static func _two(_ a: simd_double4, _ b: simd_double4) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4, _ d: simd_double4) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double4, _ c1: simd_double4, _ c2: simd_double4) { self.init(columns: (c0, c1, c2)) }
  public init(_ columns: [simd_double4]) { precondition(columns.count == 3); self.init(columns: (columns[0], columns[1], columns[2])) }
  public init(rows: [simd_double3]) { precondition(rows.count == 4); self.init(simd_double4(rows[0].x, rows[1].x, rows[2].x, rows[3].x), simd_double4(rows[0].y, rows[1].y, rows[2].y, rows[3].y), simd_double4(rows[0].z, rows[1].z, rows[2].z, rows[3].z)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double3) { self.init(simd_double4(d.x, 0, 0, 0), simd_double4(0, d.y, 0, 0), simd_double4(0, 0, d.z, 0)) }
  public subscript(column: Int) -> simd_double4 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double4x3 { simd_double4x3(simd_double3(columns.0.x, columns.1.x, columns.2.x), simd_double3(columns.0.y, columns.1.y, columns.2.y), simd_double3(columns.0.z, columns.1.z, columns.2.z), simd_double3(columns.0.w, columns.1.w, columns.2.w)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double4.self), try box.decode(simd_double4.self), try box.decode(simd_double4.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2) }
  public var debugDescription: String { "simd_double3x4([\((0..<3).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double3) -> simd_double4 { var sum: simd_double4 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; return sum }
  public static func _applied(_ a: simd_double4, _ b: Self) -> simd_double3 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2)) }
}
public typealias double3x4 = simd_double3x4
public typealias matrix_double3x4 = simd_double3x4
public func simd_transpose(_ a: simd_double3x4) -> simd_double4x3 { a.transpose }
public func simd_mul(_ a: simd_double3x4, _ b: simd_double3) -> simd_double4 { a * b }
public func simd_mul(_ a: simd_double4, _ b: simd_double3x4) -> simd_double3 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double3x4) -> simd_double3x4 { a * b }
public func simd_mul(_ a: simd_double3x4, _ b: simd_double2x3) -> simd_double2x4 { a * b }
public func simd_mul(_ a: simd_double3x4, _ b: simd_double3x3) -> simd_double3x4 { a * b }
public func simd_mul(_ a: simd_double3x4, _ b: simd_double4x3) -> simd_double4x4 { a * b }
public func simd_almost_equal_elements(_ a: simd_double3x4, _ b: simd_double3x4, _ tolerance: Double) -> Bool { (0..<3).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 4 columns of 2
extension simd_double4x2: _SimGrid, _Sim4Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x2; public typealias _By3 = simd_double3x2; public typealias _By4 = simd_double4x2
  public static func _two(_ a: simd_double2, _ b: simd_double2) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double2, _ b: simd_double2, _ c: simd_double2, _ d: simd_double2) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double2, _ c1: simd_double2, _ c2: simd_double2, _ c3: simd_double2) { self.init(columns: (c0, c1, c2, c3)) }
  public init(_ columns: [simd_double2]) { precondition(columns.count == 4); self.init(columns: (columns[0], columns[1], columns[2], columns[3])) }
  public init(rows: [simd_double4]) { precondition(rows.count == 2); self.init(simd_double2(rows[0].x, rows[1].x), simd_double2(rows[0].y, rows[1].y), simd_double2(rows[0].z, rows[1].z), simd_double2(rows[0].w, rows[1].w)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double2) { self.init(simd_double2(d.x, 0), simd_double2(0, d.y), simd_double2(0, 0), simd_double2(0, 0)) }
  public subscript(column: Int) -> simd_double2 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; case 3: columns.3; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double2x4 { simd_double2x4(simd_double4(columns.0.x, columns.1.x, columns.2.x, columns.3.x), simd_double4(columns.0.y, columns.1.y, columns.2.y, columns.3.y)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2); hasher.combine(columns.3) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double2.self), try box.decode(simd_double2.self), try box.decode(simd_double2.self), try box.decode(simd_double2.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2); try box.encode(columns.3) }
  public var debugDescription: String { "simd_double4x2([\((0..<4).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2, a.columns.3 + b.columns.3) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2, a.columns.3 - b.columns.3) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2, a * b.columns.3) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double4) -> simd_double2 { var sum: simd_double2 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; sum += a.columns.3 * b.w; return sum }
  public static func _applied(_ a: simd_double2, _ b: Self) -> simd_double4 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2), simd_dot(a, b.columns.3)) }
}
public typealias double4x2 = simd_double4x2
public typealias matrix_double4x2 = simd_double4x2
public func simd_transpose(_ a: simd_double4x2) -> simd_double2x4 { a.transpose }
public func simd_mul(_ a: simd_double4x2, _ b: simd_double4) -> simd_double2 { a * b }
public func simd_mul(_ a: simd_double2, _ b: simd_double4x2) -> simd_double4 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double4x2) -> simd_double4x2 { a * b }
public func simd_mul(_ a: simd_double4x2, _ b: simd_double2x4) -> simd_double2x2 { a * b }
public func simd_mul(_ a: simd_double4x2, _ b: simd_double3x4) -> simd_double3x2 { a * b }
public func simd_mul(_ a: simd_double4x2, _ b: simd_double4x4) -> simd_double4x2 { a * b }
public func simd_almost_equal_elements(_ a: simd_double4x2, _ b: simd_double4x2, _ tolerance: Double) -> Bool { (0..<4).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 4 columns of 3
extension simd_double4x3: _SimGrid, _Sim4Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public typealias _By2 = simd_double2x3; public typealias _By3 = simd_double3x3; public typealias _By4 = simd_double4x3
  public static func _two(_ a: simd_double3, _ b: simd_double3) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double3, _ b: simd_double3, _ c: simd_double3, _ d: simd_double3) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double3, _ c1: simd_double3, _ c2: simd_double3, _ c3: simd_double3) { self.init(columns: (c0, c1, c2, c3)) }
  public init(_ columns: [simd_double3]) { precondition(columns.count == 4); self.init(columns: (columns[0], columns[1], columns[2], columns[3])) }
  public init(rows: [simd_double4]) { precondition(rows.count == 3); self.init(simd_double3(rows[0].x, rows[1].x, rows[2].x), simd_double3(rows[0].y, rows[1].y, rows[2].y), simd_double3(rows[0].z, rows[1].z, rows[2].z), simd_double3(rows[0].w, rows[1].w, rows[2].w)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double3) { self.init(simd_double3(d.x, 0, 0), simd_double3(0, d.y, 0), simd_double3(0, 0, d.z), simd_double3(0, 0, 0)) }
  public subscript(column: Int) -> simd_double3 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; case 3: columns.3; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double3x4 { simd_double3x4(simd_double4(columns.0.x, columns.1.x, columns.2.x, columns.3.x), simd_double4(columns.0.y, columns.1.y, columns.2.y, columns.3.y), simd_double4(columns.0.z, columns.1.z, columns.2.z, columns.3.z)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2); hasher.combine(columns.3) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double3.self), try box.decode(simd_double3.self), try box.decode(simd_double3.self), try box.decode(simd_double3.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2); try box.encode(columns.3) }
  public var debugDescription: String { "simd_double4x3([\((0..<4).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2, a.columns.3 + b.columns.3) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2, a.columns.3 - b.columns.3) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2, a * b.columns.3) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double4) -> simd_double3 { var sum: simd_double3 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; sum += a.columns.3 * b.w; return sum }
  public static func _applied(_ a: simd_double3, _ b: Self) -> simd_double4 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2), simd_dot(a, b.columns.3)) }
}
public typealias double4x3 = simd_double4x3
public typealias matrix_double4x3 = simd_double4x3
public func simd_transpose(_ a: simd_double4x3) -> simd_double3x4 { a.transpose }
public func simd_mul(_ a: simd_double4x3, _ b: simd_double4) -> simd_double3 { a * b }
public func simd_mul(_ a: simd_double3, _ b: simd_double4x3) -> simd_double4 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double4x3) -> simd_double4x3 { a * b }
public func simd_mul(_ a: simd_double4x3, _ b: simd_double2x4) -> simd_double2x3 { a * b }
public func simd_mul(_ a: simd_double4x3, _ b: simd_double3x4) -> simd_double3x3 { a * b }
public func simd_mul(_ a: simd_double4x3, _ b: simd_double4x4) -> simd_double4x3 { a * b }
public func simd_almost_equal_elements(_ a: simd_double4x3, _ b: simd_double4x3, _ tolerance: Double) -> Bool { (0..<4).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }

/// 4 columns of 4
extension simd_double4x4: _SimGrid, _Sim4Columns, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  // Also by themselves, since a shared operator is slower in debug builds.
  @_disfavoredOverload public static func * (a: Self, b: Self) -> Self { .init(_applied(a, b.columns.0), _applied(a, b.columns.1), _applied(a, b.columns.2), _applied(a, b.columns.3)) }
  @_disfavoredOverload public static func * (a: Self, b: simd_double4) -> simd_double4 { _applied(a, b) }
  public typealias _By2 = simd_double2x4; public typealias _By3 = simd_double3x4; public typealias _By4 = simd_double4x4
  public static func _two(_ a: simd_double4, _ b: simd_double4) -> _By2 { .init(a, b) }
  public static func _three(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4) -> _By3 { .init(a, b, c) }
  public static func _four(_ a: simd_double4, _ b: simd_double4, _ c: simd_double4, _ d: simd_double4) -> _By4 { .init(a, b, c, d) }
  public init(_ c0: simd_double4, _ c1: simd_double4, _ c2: simd_double4, _ c3: simd_double4) { self.init(columns: (c0, c1, c2, c3)) }
  public init(_ columns: [simd_double4]) { precondition(columns.count == 4); self.init(columns: (columns[0], columns[1], columns[2], columns[3])) }
  public init(rows: [simd_double4]) { precondition(rows.count == 4); self.init(simd_double4(rows[0].x, rows[1].x, rows[2].x, rows[3].x), simd_double4(rows[0].y, rows[1].y, rows[2].y, rows[3].y), simd_double4(rows[0].z, rows[1].z, rows[2].z, rows[3].z), simd_double4(rows[0].w, rows[1].w, rows[2].w, rows[3].w)) }
  public init(_ scalar: Double) { self.init(diagonal: .init(repeating: scalar)) }
  public init(diagonal d: simd_double4) { self.init(simd_double4(d.x, 0, 0, 0), simd_double4(0, d.y, 0, 0), simd_double4(0, 0, d.z, 0), simd_double4(0, 0, 0, d.w)) }
  public subscript(column: Int) -> simd_double4 {
    get { switch column { case 0: columns.0; case 1: columns.1; case 2: columns.2; case 3: columns.3; default: preconditionFailure("column out of range") } }
    set { switch column { case 0: columns.0 = newValue; case 1: columns.1 = newValue; case 2: columns.2 = newValue; case 3: columns.3 = newValue; default: preconditionFailure("column out of range") } }
  }
  public subscript(column: Int, row: Int) -> Double { get { self[column][row] } set { self[column][row] = newValue } }
  public var transpose: simd_double4x4 { simd_double4x4(simd_double4(columns.0.x, columns.1.x, columns.2.x, columns.3.x), simd_double4(columns.0.y, columns.1.y, columns.2.y, columns.3.y), simd_double4(columns.0.z, columns.1.z, columns.2.z, columns.3.z), simd_double4(columns.0.w, columns.1.w, columns.2.w, columns.3.w)) }
  public static func == (a: Self, b: Self) -> Bool { a.columns == b.columns }
  public func hash(into hasher: inout Hasher) { hasher.combine(columns.0); hasher.combine(columns.1); hasher.combine(columns.2); hasher.combine(columns.3) }
  public init(from decoder: any Decoder) throws { var box = try decoder.unkeyedContainer(); self.init(try box.decode(simd_double4.self), try box.decode(simd_double4.self), try box.decode(simd_double4.self), try box.decode(simd_double4.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.unkeyedContainer(); try box.encode(columns.0); try box.encode(columns.1); try box.encode(columns.2); try box.encode(columns.3) }
  public var debugDescription: String { "simd_double4x4([\((0..<4).map { "\(self[$0])" }.joined(separator: ", "))])" }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 + b.columns.0, a.columns.1 + b.columns.1, a.columns.2 + b.columns.2, a.columns.3 + b.columns.3) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(a.columns.0 - b.columns.0, a.columns.1 - b.columns.1, a.columns.2 - b.columns.2, a.columns.3 - b.columns.3) }
  public static func _minus(_ a: Self) -> Self { -1 * a }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(a * b.columns.0, a * b.columns.1, a * b.columns.2, a * b.columns.3) }
  public static func *= (a: inout Self, b: Double) { a = b * a }
  public static func _applied(_ a: Self, _ b: simd_double4) -> simd_double4 { var sum: simd_double4 = a.columns.0 * b.x; sum += a.columns.1 * b.y; sum += a.columns.2 * b.z; sum += a.columns.3 * b.w; return sum }
  public static func _applied(_ a: simd_double4, _ b: Self) -> simd_double4 { .init(simd_dot(a, b.columns.0), simd_dot(a, b.columns.1), simd_dot(a, b.columns.2), simd_dot(a, b.columns.3)) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
  /// Its numbers are infinite or not numbers when there is no inverse.
  public var inverse: Self { solve().inverse }
  public var determinant: Double { solve().determinant }
  /// Gauss and Jordan, with the largest number of each column as its pivot
  private func solve() -> (inverse: Self, determinant: Double) {
    var a = self, out = Self(1), determinant = 1.0 as Double
    // Works on columns, which gives the same inverse as working on rows.
    for i in 0..<4 {
      var pivot = i
      for j in i..<4 where Swift.abs(a[j, i]) > Swift.abs(a[pivot, i]) { pivot = j }
      if pivot != i { (a[i], a[pivot]) = (a[pivot], a[i]); (out[i], out[pivot]) = (out[pivot], out[i]); determinant = -determinant }
      let by = a[i, i]; determinant *= by
      a[i] /= by; out[i] /= by
      for j in 0..<4 where j != i { let times = a[j, i]; a[j] -= times * a[i]; out[j] -= times * out[i] }
    }
    return (out, determinant.isNaN ? 0 : determinant)
  }
}
public typealias double4x4 = simd_double4x4
public typealias matrix_double4x4 = simd_double4x4
public func simd_transpose(_ a: simd_double4x4) -> simd_double4x4 { a.transpose }
public func simd_mul(_ a: simd_double4x4, _ b: simd_double4) -> simd_double4 { a * b }
public func simd_mul(_ a: simd_double4, _ b: simd_double4x4) -> simd_double4 { a * b }
public func simd_mul(_ a: Double, _ b: simd_double4x4) -> simd_double4x4 { a * b }
public func simd_mul(_ a: simd_double4x4, _ b: simd_double2x4) -> simd_double2x4 { a * b }
public func simd_mul(_ a: simd_double4x4, _ b: simd_double3x4) -> simd_double3x4 { a * b }
public func simd_mul(_ a: simd_double4x4, _ b: simd_double4x4) -> simd_double4x4 { a * b }
public func simd_almost_equal_elements(_ a: simd_double4x4, _ b: simd_double4x4, _ tolerance: Double) -> Bool { (0..<4).allSatisfy { simd_abs(a[$0] - b[$0]).max() <= tolerance } }
public func simd_inverse(_ a: simd_double4x4) -> simd_double4x4 { a.inverse }
public func simd_determinant(_ a: simd_double4x4) -> Double { a.determinant }
public let matrix_identity_double4x4 = simd_double4x4(1)

/// A rotation in space when its length is 1. The vector is (ix, iy, iz, r).
extension simd_quatd: _SimMatrix, Equatable, Hashable, @unchecked Sendable, Codable, CustomDebugStringConvertible {
  public static func == (a: Self, b: Self) -> Bool { a.vector == b.vector }
  public func hash(into hasher: inout Hasher) { hasher.combine(vector) }
  public init(from decoder: any Decoder) throws { self.init(vector: try decoder.singleValueContainer().decode(simd_double4.self)) }
  public func encode(to encoder: any Encoder) throws { var box = encoder.singleValueContainer(); try box.encode(vector) }
  public init(ix: Double, iy: Double, iz: Double, r: Double) { self.init(vector: .init(ix, iy, iz, r)) }
  public init(real: Double, imag: simd_double3) { self.init(vector: .init(imag, real)) }
  public init(angle: Double, axis: simd_double3) { self.init(real: cos(angle / 2), imag: sin(angle / 2) * axis) }
  /// Turns `from` to `to`, two directions of length 1, by the shortest way.
  public init(from: simd_double3, to: simd_double3) {
    let half = from + to
    if simd_length_squared(half) < 1e-12 {  // opposite: half a turn around anything at a right angle
      let other = Swift.abs(from.x) < 0.9 ? simd_double3(1, 0, 0) : simd_double3(0, 1, 0)
      self.init(real: 0, imag: simd_normalize(simd_cross(from, other)))
    } else { let middle = simd_normalize(half); self.init(real: simd_dot(from, middle), imag: simd_cross(from, middle)) }
  }
  public init(_ m: simd_double3x3) {
    let (a, b, c) = m.columns, trace = a.x + b.y + c.z
    if trace >= 0 { let s = 2 * (1 + trace).squareRoot(); self.init(ix: (b.z - c.y) / s, iy: (c.x - a.z) / s, iz: (a.y - b.x) / s, r: s / 4) }
    else if a.x >= b.y, a.x >= c.z { let s = 2 * (1 + a.x - b.y - c.z).squareRoot(); self.init(ix: s / 4, iy: (b.x + a.y) / s, iz: (c.x + a.z) / s, r: (b.z - c.y) / s) }
    else if b.y >= c.z { let s = 2 * (1 - a.x + b.y - c.z).squareRoot(); self.init(ix: (b.x + a.y) / s, iy: s / 4, iz: (c.y + b.z) / s, r: (c.x - a.z) / s) }
    else { let s = 2 * (1 - a.x - b.y + c.z).squareRoot(); self.init(ix: (c.x + a.z) / s, iy: (c.y + b.z) / s, iz: s / 4, r: (a.y - b.x) / s) }
  }
  public init(_ m: simd_double4x4) { self.init(simd_double3x3(simd_double3(m.columns.0.x, m.columns.0.y, m.columns.0.z), .init(m.columns.1.x, m.columns.1.y, m.columns.1.z), .init(m.columns.2.x, m.columns.2.y, m.columns.2.z))) }
  public var real: Double { get { vector.w } set { vector.w = newValue } }
  public var imag: simd_double3 { get { .init(vector.x, vector.y, vector.z) } set { vector = .init(newValue, vector.w) } }
  public var angle: Double { 2 * atan2(simd_length(imag), real) }
  public var axis: simd_double3 { simd_normalize(imag) }
  public var conjugate: simd_quatd { .init(real: real, imag: -imag) }
  public var inverse: simd_quatd { .init(vector: conjugate.vector / simd_length_squared(vector)) }
  public var length: Double { simd_length(vector) }
  public var normalized: simd_quatd { vector == .zero ? .init(vector: .init(0, 0, 0, 1)) : .init(vector: simd_normalize(vector)) }
  public func act(_ v: simd_double3) -> simd_double3 { let t = 2 * simd_cross(imag, v); return v + real * t + simd_cross(imag, t) }
  public static func _sum(_ a: Self, _ b: Self) -> Self { .init(vector: a.vector + b.vector) }
  public static func _difference(_ a: Self, _ b: Self) -> Self { .init(vector: a.vector - b.vector) }
  public static func _minus(_ a: Self) -> Self { .init(vector: -a.vector) }
  public static func * (a: Self, b: Self) -> Self { .init(real: a.real * b.real - simd_dot(a.imag, b.imag), imag: a.real * b.imag + b.real * a.imag + simd_cross(a.imag, b.imag)) }
  public static func _scaled(_ a: Double, _ b: Self) -> Self { .init(vector: a * b.vector) }
  public static func / (a: Self, b: Self) -> Self { a * b.inverse }
  public static func / (a: Self, b: Double) -> Self { .init(vector: a.vector / b) }
  public static func *= (a: inout Self, b: Self) { a = a * b }
  public static func *= (a: inout Self, b: Double) { a = a * b }
  public static func /= (a: inout Self, b: Self) { a = a / b }
  public static func /= (a: inout Self, b: Double) { a = a / b }
  public static func += (a: inout Self, b: Self) { a = a + b }
  public static func -= (a: inout Self, b: Self) { a = a - b }
  public var debugDescription: String { "simd_quatd(real: \(real), imag: \(imag))" }
}
extension simd_double3x3 {
  public init(_ q: simd_quatd) { self.init(q.act(.init(1, 0, 0)), q.act(.init(0, 1, 0)), q.act(.init(0, 0, 1))) }
}
extension simd_double4x4 {
  public init(_ q: simd_quatd) { let m = simd_double3x3(q); self.init(.init(m.columns.0, 0), .init(m.columns.1, 0), .init(m.columns.2, 0), .init(0, 0, 0, 1)) }
}
public func simd_quaternion(_ ix: Double, _ iy: Double, _ iz: Double, _ r: Double) -> simd_quatd { .init(ix: ix, iy: iy, iz: iz, r: r) }
public func simd_quaternion(_ angle: Double, _ axis: simd_double3) -> simd_quatd { .init(angle: angle, axis: axis) }
public func simd_quaternion(_ from: simd_double3, _ to: simd_double3) -> simd_quatd { .init(from: from, to: to) }
public func simd_quaternion(_ m: simd_double3x3) -> simd_quatd { .init(m) }
public func simd_quaternion(_ m: simd_double4x4) -> simd_quatd { .init(m) }
public func simd_matrix3x3(_ q: simd_quatd) -> simd_double3x3 { .init(q) }
public func simd_matrix4x4(_ q: simd_quatd) -> simd_double4x4 { .init(q) }
public func simd_real(_ q: simd_quatd) -> Double { q.real }
public func simd_imag(_ q: simd_quatd) -> simd_double3 { q.imag }
public func simd_angle(_ q: simd_quatd) -> Double { q.angle }
public func simd_axis(_ q: simd_quatd) -> simd_double3 { q.axis }
public func simd_act(_ q: simd_quatd, _ v: simd_double3) -> simd_double3 { q.act(v) }
public func simd_mul(_ a: simd_quatd, _ b: simd_quatd) -> simd_quatd { a * b }
public func simd_inverse(_ q: simd_quatd) -> simd_quatd { q.inverse }
public func simd_conjugate(_ q: simd_quatd) -> simd_quatd { q.conjugate }
public func simd_normalize(_ q: simd_quatd) -> simd_quatd { q.normalized }
public func simd_length(_ q: simd_quatd) -> Double { q.length }
public func simd_dot(_ a: simd_quatd, _ b: simd_quatd) -> Double { simd_dot(a.vector, b.vector) }
/// At an even speed along the shorter way; simd_slerp_longest takes the other.
public func simd_slerp(_ a: simd_quatd, _ b: simd_quatd, _ t: Double) -> simd_quatd { slerp(a, simd_dot(a, b) < 0 ? -b : b, t) }
public func simd_slerp_longest(_ a: simd_quatd, _ b: simd_quatd, _ t: Double) -> simd_quatd { slerp(a, simd_dot(a, b) < 0 ? b : -b, t) }
private func slerp(_ a: simd_quatd, _ b: simd_quatd, _ t: Double) -> simd_quatd {
  let angle = 2 * atan2(simd_length(a.vector - b.vector), simd_length(a.vector + b.vector)), whole = sin(angle)
  if Swift.abs(whole) < 1e-6 { return .init(vector: simd_normalize(simd_mix(a.vector, b.vector, t))) }
  return .init(vector: a.vector * (sin((1 - t) * angle) / whole) + b.vector * (sin(t * angle) / whole))
}

// The most used functions of Vectors.swift once more, for these types alone. An app built without optimization can't make a
// generic function fit its types: each call then takes about half a microsecond, and a loop over pixels takes seconds.
@inlinable public func simd_dot(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { (a * b).sum() }
@inlinable public func simd_dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }
@inlinable public func simd_dot(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { (a * b).sum() }
@inlinable public func dot(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { (a * b).sum() }
@inlinable public func dot(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { (a * b).sum() }
@inlinable public func dot(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { (a * b).sum() }
@inlinable public func simd_length_squared(_ a: SIMD2<Double>) -> Double { (a * a).sum() }
@inlinable public func simd_length_squared(_ a: SIMD3<Double>) -> Double { (a * a).sum() }
@inlinable public func simd_length_squared(_ a: SIMD4<Double>) -> Double { (a * a).sum() }
@inlinable public func length_squared(_ a: SIMD2<Double>) -> Double { (a * a).sum() }
@inlinable public func length_squared(_ a: SIMD3<Double>) -> Double { (a * a).sum() }
@inlinable public func length_squared(_ a: SIMD4<Double>) -> Double { (a * a).sum() }
@inlinable public func simd_length(_ a: SIMD2<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func simd_length(_ a: SIMD3<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func simd_length(_ a: SIMD4<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func length(_ a: SIMD2<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func length(_ a: SIMD3<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func length(_ a: SIMD4<Double>) -> Double { (a * a).sum().squareRoot() }
@inlinable public func simd_distance_squared(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func simd_distance_squared(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func simd_distance_squared(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func distance_squared(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func distance_squared(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func distance_squared(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { simd_length_squared(a - b) }
@inlinable public func simd_distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { simd_length(a - b) }
@inlinable public func simd_distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { simd_length(a - b) }
@inlinable public func simd_distance(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { simd_length(a - b) }
@inlinable public func distance(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double { simd_length(a - b) }
@inlinable public func distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { simd_length(a - b) }
@inlinable public func distance(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> Double { simd_length(a - b) }
@inlinable public func simd_normalize(_ a: SIMD2<Double>) -> SIMD2<Double> { a / simd_length(a) }
@inlinable public func simd_normalize(_ a: SIMD3<Double>) -> SIMD3<Double> { a / simd_length(a) }
@inlinable public func simd_normalize(_ a: SIMD4<Double>) -> SIMD4<Double> { a / simd_length(a) }
@inlinable public func normalize(_ a: SIMD2<Double>) -> SIMD2<Double> { a / simd_length(a) }
@inlinable public func normalize(_ a: SIMD3<Double>) -> SIMD3<Double> { a / simd_length(a) }
@inlinable public func normalize(_ a: SIMD4<Double>) -> SIMD4<Double> { a / simd_length(a) }
@inlinable public func simd_project(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func simd_project(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func simd_project(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func project(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func project(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func project(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { b * (simd_dot(a, b) / simd_dot(b, b)) }
@inlinable public func simd_reflect(_ a: SIMD2<Double>, _ n: SIMD2<Double>) -> SIMD2<Double> { a - n * (2 * simd_dot(a, n)) }
@inlinable public func simd_reflect(_ a: SIMD3<Double>, _ n: SIMD3<Double>) -> SIMD3<Double> { a - n * (2 * simd_dot(a, n)) }
@inlinable public func simd_reflect(_ a: SIMD4<Double>, _ n: SIMD4<Double>) -> SIMD4<Double> { a - n * (2 * simd_dot(a, n)) }
@inlinable public func reflect(_ a: SIMD2<Double>, n: SIMD2<Double>) -> SIMD2<Double> { simd_reflect(a, n) }
@inlinable public func reflect(_ a: SIMD3<Double>, n: SIMD3<Double>) -> SIMD3<Double> { simd_reflect(a, n) }
@inlinable public func reflect(_ a: SIMD4<Double>, n: SIMD4<Double>) -> SIMD4<Double> { simd_reflect(a, n) }
@inlinable public func simd_abs(_ a: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: -a, where: a .< 0) }
@inlinable public func simd_abs(_ a: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: -a, where: a .< 0) }
@inlinable public func simd_abs(_ a: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: -a, where: a .< 0) }
@_disfavoredOverload @inlinable public func abs(_ a: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: -a, where: a .< 0) }
@_disfavoredOverload @inlinable public func abs(_ a: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: -a, where: a .< 0) }
@_disfavoredOverload @inlinable public func abs(_ a: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: -a, where: a .< 0) }
@inlinable public func simd_sign(_ a: SIMD2<Double>) -> SIMD2<Double> { SIMD2<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func simd_sign(_ a: SIMD3<Double>) -> SIMD3<Double> { SIMD3<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func simd_sign(_ a: SIMD4<Double>) -> SIMD4<Double> { SIMD4<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func sign(_ a: SIMD2<Double>) -> SIMD2<Double> { SIMD2<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func sign(_ a: SIMD3<Double>) -> SIMD3<Double> { SIMD3<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func sign(_ a: SIMD4<Double>) -> SIMD4<Double> { SIMD4<Double>.zero.replacing(with: 1, where: a .> 0).replacing(with: -1, where: a .< 0) }
@inlinable public func simd_min(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: b, where: b .< a) }
@inlinable public func simd_min(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: b, where: b .< a) }
@inlinable public func simd_min(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: b, where: b .< a) }
@_disfavoredOverload @inlinable public func min(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: b, where: b .< a) }
@_disfavoredOverload @inlinable public func min(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: b, where: b .< a) }
@_disfavoredOverload @inlinable public func min(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: b, where: b .< a) }
@inlinable public func simd_max(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: b, where: b .> a) }
@inlinable public func simd_max(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: b, where: b .> a) }
@inlinable public func simd_max(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: b, where: b .> a) }
@_disfavoredOverload @inlinable public func max(_ a: SIMD2<Double>, _ b: SIMD2<Double>) -> SIMD2<Double> { a.replacing(with: b, where: b .> a) }
@_disfavoredOverload @inlinable public func max(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> SIMD3<Double> { a.replacing(with: b, where: b .> a) }
@_disfavoredOverload @inlinable public func max(_ a: SIMD4<Double>, _ b: SIMD4<Double>) -> SIMD4<Double> { a.replacing(with: b, where: b .> a) }
@inlinable public func simd_clamp(_ a: SIMD2<Double>, _ low: SIMD2<Double>, _ high: SIMD2<Double>) -> SIMD2<Double> { simd_min(simd_max(a, low), high) }
@inlinable public func simd_clamp(_ a: SIMD3<Double>, _ low: SIMD3<Double>, _ high: SIMD3<Double>) -> SIMD3<Double> { simd_min(simd_max(a, low), high) }
@inlinable public func simd_clamp(_ a: SIMD4<Double>, _ low: SIMD4<Double>, _ high: SIMD4<Double>) -> SIMD4<Double> { simd_min(simd_max(a, low), high) }
@inlinable public func clamp(_ a: SIMD2<Double>, min: SIMD2<Double>, max: SIMD2<Double>) -> SIMD2<Double> { simd_clamp(a, min, max) }
@inlinable public func clamp(_ a: SIMD3<Double>, min: SIMD3<Double>, max: SIMD3<Double>) -> SIMD3<Double> { simd_clamp(a, min, max) }
@inlinable public func clamp(_ a: SIMD4<Double>, min: SIMD4<Double>, max: SIMD4<Double>) -> SIMD4<Double> { simd_clamp(a, min, max) }
@inlinable public func clamp(_ a: SIMD2<Double>, min: Double, max: Double) -> SIMD2<Double> { simd_clamp(a, SIMD2<Double>(repeating: min), SIMD2<Double>(repeating: max)) }
@inlinable public func clamp(_ a: SIMD3<Double>, min: Double, max: Double) -> SIMD3<Double> { simd_clamp(a, SIMD3<Double>(repeating: min), SIMD3<Double>(repeating: max)) }
@inlinable public func clamp(_ a: SIMD4<Double>, min: Double, max: Double) -> SIMD4<Double> { simd_clamp(a, SIMD4<Double>(repeating: min), SIMD4<Double>(repeating: max)) }
@inlinable public func simd_mix(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ t: SIMD2<Double>) -> SIMD2<Double> { a + (b - a) * t }
@inlinable public func simd_mix(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ t: SIMD3<Double>) -> SIMD3<Double> { a + (b - a) * t }
@inlinable public func simd_mix(_ a: SIMD4<Double>, _ b: SIMD4<Double>, _ t: SIMD4<Double>) -> SIMD4<Double> { a + (b - a) * t }
@inlinable public func simd_mix(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ t: Double) -> SIMD2<Double> { a + (b - a) * t }
@inlinable public func simd_mix(_ a: SIMD3<Double>, _ b: SIMD3<Double>, _ t: Double) -> SIMD3<Double> { a + (b - a) * t }
@inlinable public func simd_mix(_ a: SIMD4<Double>, _ b: SIMD4<Double>, _ t: Double) -> SIMD4<Double> { a + (b - a) * t }
@inlinable public func mix(_ a: SIMD2<Double>, _ b: SIMD2<Double>, t: SIMD2<Double>) -> SIMD2<Double> { simd_mix(a, b, t) }
@inlinable public func mix(_ a: SIMD3<Double>, _ b: SIMD3<Double>, t: SIMD3<Double>) -> SIMD3<Double> { simd_mix(a, b, t) }
@inlinable public func mix(_ a: SIMD4<Double>, _ b: SIMD4<Double>, t: SIMD4<Double>) -> SIMD4<Double> { simd_mix(a, b, t) }
@inlinable public func mix(_ a: SIMD2<Double>, _ b: SIMD2<Double>, t: Double) -> SIMD2<Double> { simd_mix(a, b, t) }
@inlinable public func mix(_ a: SIMD3<Double>, _ b: SIMD3<Double>, t: Double) -> SIMD3<Double> { simd_mix(a, b, t) }
@inlinable public func mix(_ a: SIMD4<Double>, _ b: SIMD4<Double>, t: Double) -> SIMD4<Double> { simd_mix(a, b, t) }
@inlinable public func simd_smoothstep(_ low: SIMD2<Double>, _ high: SIMD2<Double>, _ a: SIMD2<Double>) -> SIMD2<Double> { let t = simd_clamp((a - low) / (high - low), .zero, .one); return t * t * (SIMD2<Double>(repeating: 3) - 2 * t) }
@inlinable public func simd_smoothstep(_ low: SIMD3<Double>, _ high: SIMD3<Double>, _ a: SIMD3<Double>) -> SIMD3<Double> { let t = simd_clamp((a - low) / (high - low), .zero, .one); return t * t * (SIMD3<Double>(repeating: 3) - 2 * t) }
@inlinable public func simd_smoothstep(_ low: SIMD4<Double>, _ high: SIMD4<Double>, _ a: SIMD4<Double>) -> SIMD4<Double> { let t = simd_clamp((a - low) / (high - low), .zero, .one); return t * t * (SIMD4<Double>(repeating: 3) - 2 * t) }
@inlinable public func smoothstep(_ a: SIMD2<Double>, edge0: SIMD2<Double>, edge1: SIMD2<Double>) -> SIMD2<Double> { simd_smoothstep(edge0, edge1, a) }
@inlinable public func smoothstep(_ a: SIMD3<Double>, edge0: SIMD3<Double>, edge1: SIMD3<Double>) -> SIMD3<Double> { simd_smoothstep(edge0, edge1, a) }
@inlinable public func smoothstep(_ a: SIMD4<Double>, edge0: SIMD4<Double>, edge1: SIMD4<Double>) -> SIMD4<Double> { simd_smoothstep(edge0, edge1, a) }

// MARK: C's math functions for every number of a vector

// These are second choice (@_disfavoredOverload), so that the compiler tries plain numbers first. Otherwise a formula for
// a sound, with one sin and six products, is too much for it.
@_specialize(where V == SIMD2<Double>) @_specialize(where V == SIMD3<Double>) @_specialize(where V == SIMD4<Double>) @_specialize(where V == SIMD8<Double>) @_specialize(where V == SIMD16<Double>)
public func _each<V: SIMD>(_ x: V, _ f: (Double) -> Double) -> V where V.Scalar == Double { var r = x; for i in 0..<x.scalarCount { r[i] = f(x[i]) }; return r }
@_specialize(where V == SIMD2<Double>) @_specialize(where V == SIMD3<Double>) @_specialize(where V == SIMD4<Double>) @_specialize(where V == SIMD8<Double>) @_specialize(where V == SIMD16<Double>)
public func _each<V: SIMD>(_ x: V, _ y: V, _ f: (Double, Double) -> Double) -> V where V.Scalar == Double { var r = x; for i in 0..<x.scalarCount { r[i] = f(x[i], y[i]) }; return r }
@_disfavoredOverload public func acos<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.acos($0) } }
@_disfavoredOverload public func asin<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.asin($0) } }
@_disfavoredOverload public func atan<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.atan($0) } }
@_disfavoredOverload public func cos<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.cos($0) } }
@_disfavoredOverload public func sin<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.sin($0) } }
@_disfavoredOverload public func tan<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.tan($0) } }
@_disfavoredOverload public func acosh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.acosh($0) } }
@_disfavoredOverload public func asinh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.asinh($0) } }
@_disfavoredOverload public func atanh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.atanh($0) } }
@_disfavoredOverload public func cosh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.cosh($0) } }
@_disfavoredOverload public func sinh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.sinh($0) } }
@_disfavoredOverload public func tanh<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.tanh($0) } }
@_disfavoredOverload public func exp<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.exp($0) } }
@_disfavoredOverload public func exp2<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.exp2($0) } }
@_disfavoredOverload public func expm1<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.expm1($0) } }
@_disfavoredOverload public func log<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.log($0) } }
@_disfavoredOverload public func log2<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.log2($0) } }
@_disfavoredOverload public func log10<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.log10($0) } }
@_disfavoredOverload public func log1p<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.log1p($0) } }
@_disfavoredOverload public func cbrt<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.cbrt($0) } }
@_disfavoredOverload public func erf<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.erf($0) } }
@_disfavoredOverload public func erfc<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.erfc($0) } }
@_disfavoredOverload public func tgamma<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.tgamma($0) } }
@_disfavoredOverload public func sqrt<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.sqrt($0) } }
@_disfavoredOverload public func ceil<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.ceil($0) } }
@_disfavoredOverload public func floor<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.floor($0) } }
@_disfavoredOverload public func rint<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.rint($0) } }
@_disfavoredOverload public func round<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.round($0) } }
@_disfavoredOverload public func trunc<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.trunc($0) } }
@_disfavoredOverload public func fabs<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { $0.magnitude } }
@_disfavoredOverload public func exp10<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { Foundation.pow(10, $0) } }
/// The sine of so many half turns, exact at quarters
@_disfavoredOverload public func sinpi<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { sineOfHalfTurns($0) } }
@_disfavoredOverload public func cospi<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { cosineOfHalfTurns($0) } }
@_disfavoredOverload public func tanpi<V: SIMD>(_ x: V) -> V where V.Scalar == Double { _each(x) { sineOfHalfTurns($0) / cosineOfHalfTurns($0) } }
private func sineOfHalfTurns(_ x: Double) -> Double {
  let r = x.remainder(dividingBy: 2), a = r.magnitude, s = a > 0.5 ? 1 - a : a  // -1...1, folded to 0...0.5
  return (r < 0 ? -1 : 1) * (s > 0.25 ? Foundation.cos((0.5 - s) * .pi) : Foundation.sin(s * .pi))
}
private func cosineOfHalfTurns(_ x: Double) -> Double {
  let a = x.remainder(dividingBy: 2).magnitude, s = a > 0.5 ? 1 - a : a, c = s > 0.25 ? Foundation.sin((0.5 - s) * .pi) : Foundation.cos(s * .pi)
  return a > 0.5 ? -c : c
}
// One for each size: beside a generic one, the compiler finds pow(a.x, 2) + 1 ambiguous when a is a point and the sum a Double.
@_disfavoredOverload public func atan2(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.atan2($0, $1) } }
@_disfavoredOverload public func atan2(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.atan2($0, $1) } }
@_disfavoredOverload public func atan2(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.atan2($0, $1) } }
@_disfavoredOverload public func atan2(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.atan2($0, $1) } }
@_disfavoredOverload public func pow(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.pow($0, $1) } }
@_disfavoredOverload public func pow(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.pow($0, $1) } }
@_disfavoredOverload public func pow(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.pow($0, $1) } }
@_disfavoredOverload public func pow(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.pow($0, $1) } }
@_disfavoredOverload public func fmod(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.fmod($0, $1) } }
@_disfavoredOverload public func fmod(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.fmod($0, $1) } }
@_disfavoredOverload public func fmod(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.fmod($0, $1) } }
@_disfavoredOverload public func fmod(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.fmod($0, $1) } }
@_disfavoredOverload public func remainder(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.remainder($0, $1) } }
@_disfavoredOverload public func remainder(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.remainder($0, $1) } }
@_disfavoredOverload public func remainder(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.remainder($0, $1) } }
@_disfavoredOverload public func remainder(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.remainder($0, $1) } }
@_disfavoredOverload public func hypot(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.hypot($0, $1) } }
@_disfavoredOverload public func hypot(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.hypot($0, $1) } }
@_disfavoredOverload public func hypot(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.hypot($0, $1) } }
@_disfavoredOverload public func hypot(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.hypot($0, $1) } }
@_disfavoredOverload public func copysign(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.copysign($0, $1) } }
@_disfavoredOverload public func copysign(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.copysign($0, $1) } }
@_disfavoredOverload public func copysign(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.copysign($0, $1) } }
@_disfavoredOverload public func copysign(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.copysign($0, $1) } }
@_disfavoredOverload public func nextafter(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.nextafter($0, $1) } }
@_disfavoredOverload public func nextafter(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.nextafter($0, $1) } }
@_disfavoredOverload public func nextafter(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.nextafter($0, $1) } }
@_disfavoredOverload public func nextafter(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.nextafter($0, $1) } }
@_disfavoredOverload public func fdim(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Foundation.fdim($0, $1) } }
@_disfavoredOverload public func fdim(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Foundation.fdim($0, $1) } }
@_disfavoredOverload public func fdim(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Foundation.fdim($0, $1) } }
@_disfavoredOverload public func fdim(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Foundation.fdim($0, $1) } }
@_disfavoredOverload public func fmin(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Double.minimum($0, $1) } }
@_disfavoredOverload public func fmin(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Double.minimum($0, $1) } }
@_disfavoredOverload public func fmin(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Double.minimum($0, $1) } }
@_disfavoredOverload public func fmin(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Double.minimum($0, $1) } }
@_disfavoredOverload public func fmax(_ x: SIMD2<Double>, _ y: SIMD2<Double>) -> SIMD2<Double> { _each(x, y) { Double.maximum($0, $1) } }
@_disfavoredOverload public func fmax(_ x: SIMD3<Double>, _ y: SIMD3<Double>) -> SIMD3<Double> { _each(x, y) { Double.maximum($0, $1) } }
@_disfavoredOverload public func fmax(_ x: SIMD4<Double>, _ y: SIMD4<Double>) -> SIMD4<Double> { _each(x, y) { Double.maximum($0, $1) } }
@_disfavoredOverload public func fmax(_ x: SIMD8<Double>, _ y: SIMD8<Double>) -> SIMD8<Double> { _each(x, y) { Double.maximum($0, $1) } }
@_disfavoredOverload public func fma<V: SIMD>(_ x: V, _ y: V, _ z: V) -> V where V.Scalar == Double { z.addingProduct(x, y) }

// Single numbers, as in simd's C header
@inlinable public func simd_abs(_ a: Double) -> Double { Swift.abs(a) }
@inlinable public func simd_sign(_ a: Double) -> Double { a > 0 ? 1 : a < 0 ? -1 : 0 }
@inlinable public func simd_min(_ a: Double, _ b: Double) -> Double { b < a ? b : a }
@inlinable public func simd_max(_ a: Double, _ b: Double) -> Double { b > a ? b : a }
@inlinable public func simd_clamp(_ a: Double, _ low: Double, _ high: Double) -> Double { simd_min(simd_max(a, low), high) }
@inlinable public func simd_mix(_ a: Double, _ b: Double, _ t: Double) -> Double { a + (b - a) * t }
@inlinable public func simd_smoothstep(_ low: Double, _ high: Double, _ a: Double) -> Double { let t = simd_clamp((a - low) / (high - low), 0, 1); return t * t * (3 - 2 * t) }
@inlinable public func simd_step(_ edge: Double, _ a: Double) -> Double { a < edge ? 0 : 1 }
@inlinable public func simd_fract(_ a: Double) -> Double { a - a.rounded(.down) }
@inlinable public func simd_recip(_ a: Double) -> Double { 1 / a }
@inlinable public func simd_rsqrt(_ a: Double) -> Double { 1 / a.squareRoot() }
@inlinable public func simd_muladd(_ a: Double, _ b: Double, _ c: Double) -> Double { a * b + c }
