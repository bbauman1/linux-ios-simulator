import Foundation

// GLKit's vectors, matrices (by columns) and quaternions. Made by scripts/glkit-math.py.

public func GLKMathDegreesToRadians(_ degrees: Float) -> Float { degrees * (.pi / 180) }
public func GLKMathRadiansToDegrees(_ radians: Float) -> Float { radians * (180 / .pi) }

public struct GLKVector2: Equatable, Sendable {
  public var x: Float, y: Float
  public init() { x = 0; y = 0 }
  public init(x: Float, y: Float) { self.x = x; self.y = y }
  public init(v: (Float, Float)) { x = v.0; y = v.1 }
  public var v: (Float, Float) { get { (x, y) } set { (x, y) = newValue } }
  public var s: Float { get { x } set { x = newValue } }
  public var t: Float { get { y } set { y = newValue } }
}
public func GLKVector2Make(_ x: Float, _ y: Float) -> GLKVector2 { GLKVector2(x: x, y: y) }
public func GLKVector2MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector2 { GLKVector2(x: v[0], y: v[1]) }
public func GLKVector2Add(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x + b.x, y: a.y + b.y) }
public func GLKVector2AddScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x + s, y: a.y + s) }
public func GLKVector2Subtract(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x - b.x, y: a.y - b.y) }
public func GLKVector2SubtractScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x - s, y: a.y - s) }
public func GLKVector2Multiply(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x * b.x, y: a.y * b.y) }
public func GLKVector2MultiplyScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x * s, y: a.y * s) }
public func GLKVector2Divide(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: a.x / b.x, y: a.y / b.y) }
public func GLKVector2DivideScalar(_ a: GLKVector2, _ s: Float) -> GLKVector2 { GLKVector2(x: a.x / s, y: a.y / s) }
public func GLKVector2Negate(_ a: GLKVector2) -> GLKVector2 { GLKVector2(x: -a.x, y: -a.y) }
public func GLKVector2Maximum(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: max(a.x, b.x), y: max(a.y, b.y)) }
public func GLKVector2Minimum(_ a: GLKVector2, _ b: GLKVector2) -> GLKVector2 { GLKVector2(x: min(a.x, b.x), y: min(a.y, b.y)) }
public func GLKVector2AllEqualToVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x == b.x && a.y == b.y }
public func GLKVector2AllEqualToScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x == s && a.y == s }
public func GLKVector2AllGreaterThanVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x > b.x && a.y > b.y }
public func GLKVector2AllGreaterThanScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x > s && a.y > s }
public func GLKVector2AllGreaterThanOrEqualToVector2(_ a: GLKVector2, _ b: GLKVector2) -> Bool { a.x >= b.x && a.y >= b.y }
public func GLKVector2AllGreaterThanOrEqualToScalar(_ a: GLKVector2, _ s: Float) -> Bool { a.x >= s && a.y >= s }
public func GLKVector2DotProduct(_ a: GLKVector2, _ b: GLKVector2) -> Float { a.x * b.x + a.y * b.y }
public func GLKVector2Length(_ a: GLKVector2) -> Float { GLKVector2DotProduct(a, a).squareRoot() }
public func GLKVector2Distance(_ a: GLKVector2, _ b: GLKVector2) -> Float { GLKVector2Length(GLKVector2Subtract(b, a)) }
public func GLKVector2Normalize(_ a: GLKVector2) -> GLKVector2 { GLKVector2MultiplyScalar(a, 1 / GLKVector2Length(a)) }
public func GLKVector2Lerp(_ a: GLKVector2, _ b: GLKVector2, _ t: Float) -> GLKVector2 { GLKVector2(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
public func GLKVector2Project(_ a: GLKVector2, _ onto: GLKVector2) -> GLKVector2 { GLKVector2MultiplyScalar(onto, GLKVector2DotProduct(onto, a) / GLKVector2DotProduct(onto, onto)) }
public func NSStringFromGLKVector2(_ v: GLKVector2) -> String { "{" + [v.x, v.y].map { String(format: "%g", Double($0)) }.joined(separator: ", ") + "}" }

public struct GLKVector3: Equatable, Sendable {
  public var x: Float, y: Float, z: Float
  public init() { x = 0; y = 0; z = 0 }
  public init(x: Float, y: Float, z: Float) { self.x = x; self.y = y; self.z = z }
  public init(v: (Float, Float, Float)) { x = v.0; y = v.1; z = v.2 }
  public var v: (Float, Float, Float) { get { (x, y, z) } set { (x, y, z) = newValue } }
  public var r: Float { get { x } set { x = newValue } }
  public var g: Float { get { y } set { y = newValue } }
  public var b: Float { get { z } set { z = newValue } }
  public var s: Float { get { x } set { x = newValue } }
  public var t: Float { get { y } set { y = newValue } }
  public var p: Float { get { z } set { z = newValue } }
}
public func GLKVector3Make(_ x: Float, _ y: Float, _ z: Float) -> GLKVector3 { GLKVector3(x: x, y: y, z: z) }
public func GLKVector3MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector3 { GLKVector3(x: v[0], y: v[1], z: v[2]) }
public func GLKVector3Add(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z) }
public func GLKVector3AddScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x + s, y: a.y + s, z: a.z + s) }
public func GLKVector3Subtract(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z) }
public func GLKVector3SubtractScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x - s, y: a.y - s, z: a.z - s) }
public func GLKVector3Multiply(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x * b.x, y: a.y * b.y, z: a.z * b.z) }
public func GLKVector3MultiplyScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x * s, y: a.y * s, z: a.z * s) }
public func GLKVector3Divide(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.x / b.x, y: a.y / b.y, z: a.z / b.z) }
public func GLKVector3DivideScalar(_ a: GLKVector3, _ s: Float) -> GLKVector3 { GLKVector3(x: a.x / s, y: a.y / s, z: a.z / s) }
public func GLKVector3Negate(_ a: GLKVector3) -> GLKVector3 { GLKVector3(x: -a.x, y: -a.y, z: -a.z) }
public func GLKVector3Maximum(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: max(a.x, b.x), y: max(a.y, b.y), z: max(a.z, b.z)) }
public func GLKVector3Minimum(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: min(a.x, b.x), y: min(a.y, b.y), z: min(a.z, b.z)) }
public func GLKVector3AllEqualToVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z }
public func GLKVector3AllEqualToScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x == s && a.y == s && a.z == s }
public func GLKVector3AllGreaterThanVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x > b.x && a.y > b.y && a.z > b.z }
public func GLKVector3AllGreaterThanScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x > s && a.y > s && a.z > s }
public func GLKVector3AllGreaterThanOrEqualToVector3(_ a: GLKVector3, _ b: GLKVector3) -> Bool { a.x >= b.x && a.y >= b.y && a.z >= b.z }
public func GLKVector3AllGreaterThanOrEqualToScalar(_ a: GLKVector3, _ s: Float) -> Bool { a.x >= s && a.y >= s && a.z >= s }
public func GLKVector3DotProduct(_ a: GLKVector3, _ b: GLKVector3) -> Float { a.x * b.x + a.y * b.y + a.z * b.z }
public func GLKVector3Length(_ a: GLKVector3) -> Float { GLKVector3DotProduct(a, a).squareRoot() }
public func GLKVector3Distance(_ a: GLKVector3, _ b: GLKVector3) -> Float { GLKVector3Length(GLKVector3Subtract(b, a)) }
public func GLKVector3Normalize(_ a: GLKVector3) -> GLKVector3 { GLKVector3MultiplyScalar(a, 1 / GLKVector3Length(a)) }
public func GLKVector3Lerp(_ a: GLKVector3, _ b: GLKVector3, _ t: Float) -> GLKVector3 { GLKVector3(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t) }
public func GLKVector3Project(_ a: GLKVector3, _ onto: GLKVector3) -> GLKVector3 { GLKVector3MultiplyScalar(onto, GLKVector3DotProduct(onto, a) / GLKVector3DotProduct(onto, onto)) }
public func NSStringFromGLKVector3(_ v: GLKVector3) -> String { "{" + [v.x, v.y, v.z].map { String(format: "%g", Double($0)) }.joined(separator: ", ") + "}" }

public struct GLKVector4: Equatable, Sendable {
  public var x: Float, y: Float, z: Float, w: Float
  public init() { x = 0; y = 0; z = 0; w = 0 }
  public init(x: Float, y: Float, z: Float, w: Float) { self.x = x; self.y = y; self.z = z; self.w = w }
  public init(v: (Float, Float, Float, Float)) { x = v.0; y = v.1; z = v.2; w = v.3 }
  public var v: (Float, Float, Float, Float) { get { (x, y, z, w) } set { (x, y, z, w) = newValue } }
  public var r: Float { get { x } set { x = newValue } }
  public var g: Float { get { y } set { y = newValue } }
  public var b: Float { get { z } set { z = newValue } }
  public var a: Float { get { w } set { w = newValue } }
  public var s: Float { get { x } set { x = newValue } }
  public var t: Float { get { y } set { y = newValue } }
  public var p: Float { get { z } set { z = newValue } }
  public var q: Float { get { w } set { w = newValue } }
}
public func GLKVector4Make(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> GLKVector4 { GLKVector4(x: x, y: y, z: z, w: w) }
public func GLKVector4MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKVector4 { GLKVector4(x: v[0], y: v[1], z: v[2], w: v[3]) }
public func GLKVector4MakeWithVector3(_ v: GLKVector3, _ w: Float) -> GLKVector4 { GLKVector4(x: v.x, y: v.y, z: v.z, w: w) }
public func GLKVector4Add(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x + b.x, y: a.y + b.y, z: a.z + b.z, w: a.w + b.w) }
public func GLKVector4AddScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x + s, y: a.y + s, z: a.z + s, w: a.w + s) }
public func GLKVector4Subtract(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x - b.x, y: a.y - b.y, z: a.z - b.z, w: a.w - b.w) }
public func GLKVector4SubtractScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x - s, y: a.y - s, z: a.z - s, w: a.w - s) }
public func GLKVector4Multiply(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x * b.x, y: a.y * b.y, z: a.z * b.z, w: a.w * b.w) }
public func GLKVector4MultiplyScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x * s, y: a.y * s, z: a.z * s, w: a.w * s) }
public func GLKVector4Divide(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.x / b.x, y: a.y / b.y, z: a.z / b.z, w: a.w / b.w) }
public func GLKVector4DivideScalar(_ a: GLKVector4, _ s: Float) -> GLKVector4 { GLKVector4(x: a.x / s, y: a.y / s, z: a.z / s, w: a.w / s) }
public func GLKVector4Negate(_ a: GLKVector4) -> GLKVector4 { GLKVector4(x: -a.x, y: -a.y, z: -a.z, w: -a.w) }
public func GLKVector4Maximum(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: max(a.x, b.x), y: max(a.y, b.y), z: max(a.z, b.z), w: max(a.w, b.w)) }
public func GLKVector4Minimum(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: min(a.x, b.x), y: min(a.y, b.y), z: min(a.z, b.z), w: min(a.w, b.w)) }
public func GLKVector4AllEqualToVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x == b.x && a.y == b.y && a.z == b.z && a.w == b.w }
public func GLKVector4AllEqualToScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x == s && a.y == s && a.z == s && a.w == s }
public func GLKVector4AllGreaterThanVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x > b.x && a.y > b.y && a.z > b.z && a.w > b.w }
public func GLKVector4AllGreaterThanScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x > s && a.y > s && a.z > s && a.w > s }
public func GLKVector4AllGreaterThanOrEqualToVector4(_ a: GLKVector4, _ b: GLKVector4) -> Bool { a.x >= b.x && a.y >= b.y && a.z >= b.z && a.w >= b.w }
public func GLKVector4AllGreaterThanOrEqualToScalar(_ a: GLKVector4, _ s: Float) -> Bool { a.x >= s && a.y >= s && a.z >= s && a.w >= s }
public func GLKVector4DotProduct(_ a: GLKVector4, _ b: GLKVector4) -> Float { a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w }
public func GLKVector4Length(_ a: GLKVector4) -> Float { GLKVector4DotProduct(a, a).squareRoot() }
public func GLKVector4Distance(_ a: GLKVector4, _ b: GLKVector4) -> Float { GLKVector4Length(GLKVector4Subtract(b, a)) }
public func GLKVector4Normalize(_ a: GLKVector4) -> GLKVector4 { GLKVector4MultiplyScalar(a, 1 / GLKVector4Length(a)) }
public func GLKVector4Lerp(_ a: GLKVector4, _ b: GLKVector4, _ t: Float) -> GLKVector4 { GLKVector4(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t, z: a.z + (b.z - a.z) * t, w: a.w + (b.w - a.w) * t) }
public func GLKVector4Project(_ a: GLKVector4, _ onto: GLKVector4) -> GLKVector4 { GLKVector4MultiplyScalar(onto, GLKVector4DotProduct(onto, a) / GLKVector4DotProduct(onto, onto)) }
public func NSStringFromGLKVector4(_ v: GLKVector4) -> String { "{" + [v.x, v.y, v.z, v.w].map { String(format: "%g", Double($0)) }.joined(separator: ", ") + "}" }

public func GLKVector3CrossProduct(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x) }
public func GLKVector4CrossProduct(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x, w: 0) }

public struct GLKMatrix2: Equatable, Sendable {
  public var m00: Float, m01: Float, m10: Float, m11: Float
  public init() { m00 = 0; m01 = 0; m10 = 0; m11 = 0 }
  public init(m00: Float, m01: Float, m10: Float, m11: Float) { self.m00 = m00; self.m01 = m01; self.m10 = m10; self.m11 = m11 }
  public init(m: (Float, Float, Float, Float)) { m00 = m.0; m01 = m.1; m10 = m.2; m11 = m.3 }
  public var m: (Float, Float, Float, Float) { get { (m00, m01, m10, m11) } set { (m00, m01, m10, m11) = newValue } }
  init(_ m: (Int, Int) -> Float) { m00 = m(0, 0); m01 = m(0, 1); m10 = m(1, 0); m11 = m(1, 1) }
  subscript(column: Int, row: Int) -> Float { withUnsafeBytes(of: self) { $0.load(fromByteOffset: (column * 2 + row) * 4, as: Float.self) } }
}
public struct GLKMatrix3: Equatable, Sendable {
  public var m00: Float, m01: Float, m02: Float, m10: Float, m11: Float, m12: Float, m20: Float, m21: Float, m22: Float
  public init() { m00 = 0; m01 = 0; m02 = 0; m10 = 0; m11 = 0; m12 = 0; m20 = 0; m21 = 0; m22 = 0 }
  public init(m00: Float, m01: Float, m02: Float, m10: Float, m11: Float, m12: Float, m20: Float, m21: Float, m22: Float) { self.m00 = m00; self.m01 = m01; self.m02 = m02; self.m10 = m10; self.m11 = m11; self.m12 = m12; self.m20 = m20; self.m21 = m21; self.m22 = m22 }
  public init(m: (Float, Float, Float, Float, Float, Float, Float, Float, Float)) { m00 = m.0; m01 = m.1; m02 = m.2; m10 = m.3; m11 = m.4; m12 = m.5; m20 = m.6; m21 = m.7; m22 = m.8 }
  public var m: (Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { (m00, m01, m02, m10, m11, m12, m20, m21, m22) } set { (m00, m01, m02, m10, m11, m12, m20, m21, m22) = newValue } }
  init(_ m: (Int, Int) -> Float) { m00 = m(0, 0); m01 = m(0, 1); m02 = m(0, 2); m10 = m(1, 0); m11 = m(1, 1); m12 = m(1, 2); m20 = m(2, 0); m21 = m(2, 1); m22 = m(2, 2) }
  subscript(column: Int, row: Int) -> Float { withUnsafeBytes(of: self) { $0.load(fromByteOffset: (column * 3 + row) * 4, as: Float.self) } }
}
public let GLKMatrix3Identity = GLKMatrix3 { $0 == $1 ? 1 : 0 }
public func GLKMatrix3Make(_ m00: Float, _ m01: Float, _ m02: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m20: Float, _ m21: Float, _ m22: Float) -> GLKMatrix3 { GLKMatrix3(m00: m00, m01: m01, m02: m02, m10: m10, m11: m11, m12: m12, m20: m20, m21: m21, m22: m22) }
public func GLKMatrix3MakeAndTranspose(_ m00: Float, _ m01: Float, _ m02: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m20: Float, _ m21: Float, _ m22: Float) -> GLKMatrix3 { GLKMatrix3Transpose(GLKMatrix3(m00: m00, m01: m01, m02: m02, m10: m10, m11: m11, m12: m12, m20: m20, m21: m21, m22: m22)) }
public func GLKMatrix3MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix3 { GLKMatrix3 { v[$0 * 3 + $1] } }
public func GLKMatrix3MakeWithArrayAndTranspose(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix3 { GLKMatrix3 { v[$1 * 3 + $0] } }
public func GLKMatrix3MakeWithRows(_ r0: GLKVector3, _ r1: GLKVector3, _ r2: GLKVector3) -> GLKMatrix3 { GLKMatrix3Transpose(GLKMatrix3MakeWithColumns(r0, r1, r2)) }
public func GLKMatrix3MakeWithColumns(_ c0: GLKVector3, _ c1: GLKVector3, _ c2: GLKVector3) -> GLKMatrix3 { GLKMatrix3(m00: c0.x, m01: c0.y, m02: c0.z, m10: c1.x, m11: c1.y, m12: c1.z, m20: c2.x, m21: c2.y, m22: c2.z) }
public func GLKMatrix3Transpose(_ a: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00, m01: a.m10, m02: a.m20, m10: a.m01, m11: a.m11, m12: a.m21, m20: a.m02, m21: a.m12, m22: a.m22) }
public func GLKMatrix3Add(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00 + b.m00, m01: a.m01 + b.m01, m02: a.m02 + b.m02, m10: a.m10 + b.m10, m11: a.m11 + b.m11, m12: a.m12 + b.m12, m20: a.m20 + b.m20, m21: a.m21 + b.m21, m22: a.m22 + b.m22) }
public func GLKMatrix3Subtract(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 { GLKMatrix3(m00: a.m00 - b.m00, m01: a.m01 - b.m01, m02: a.m02 - b.m02, m10: a.m10 - b.m10, m11: a.m11 - b.m11, m12: a.m12 - b.m12, m20: a.m20 - b.m20, m21: a.m21 - b.m21, m22: a.m22 - b.m22) }
public func GLKMatrix3Multiply(_ a: GLKMatrix3, _ b: GLKMatrix3) -> GLKMatrix3 {
  var out = GLKMatrix3()
  out.m00 = a.m00 * b.m00 + a.m10 * b.m01 + a.m20 * b.m02
  out.m01 = a.m01 * b.m00 + a.m11 * b.m01 + a.m21 * b.m02
  out.m02 = a.m02 * b.m00 + a.m12 * b.m01 + a.m22 * b.m02
  out.m10 = a.m00 * b.m10 + a.m10 * b.m11 + a.m20 * b.m12
  out.m11 = a.m01 * b.m10 + a.m11 * b.m11 + a.m21 * b.m12
  out.m12 = a.m02 * b.m10 + a.m12 * b.m11 + a.m22 * b.m12
  out.m20 = a.m00 * b.m20 + a.m10 * b.m21 + a.m20 * b.m22
  out.m21 = a.m01 * b.m20 + a.m11 * b.m21 + a.m21 * b.m22
  out.m22 = a.m02 * b.m20 + a.m12 * b.m21 + a.m22 * b.m22
  return out
}
public func GLKMatrix3GetRow(_ a: GLKMatrix3, _ row: Int32) -> GLKVector3 { GLKVector3(x: a[0, Int(row)], y: a[1, Int(row)], z: a[2, Int(row)]) }
public func GLKMatrix3GetColumn(_ a: GLKMatrix3, _ column: Int32) -> GLKVector3 { GLKVector3(x: a[Int(column), 0], y: a[Int(column), 1], z: a[Int(column), 2]) }
public func GLKMatrix3SetRow(_ a: GLKMatrix3, _ row: Int32, _ v: GLKVector3) -> GLKMatrix3 { let new = [v.x, v.y, v.z]; return GLKMatrix3 { $1 == Int(row) ? new[$0] : a[$0, $1] } }
public func GLKMatrix3SetColumn(_ a: GLKMatrix3, _ column: Int32, _ v: GLKVector3) -> GLKMatrix3 { let new = [v.x, v.y, v.z]; return GLKMatrix3 { $0 == Int(column) ? new[$1] : a[$0, $1] } }
public func NSStringFromGLKMatrix3(_ a: GLKMatrix3) -> String { "{" + (0..<3).map { c in "{" + (0..<3).map { String(format: "%g", Double(a[c, $0])) }.joined(separator: ", ") + "}" }.joined(separator: ", ") + "}" }
public func GLKMatrix3Rotate(_ a: GLKMatrix3, _ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { GLKMatrix3Multiply(a, GLKMatrix3MakeRotation(radians, x, y, z)) }
public func GLKMatrix3RotateWithVector3(_ a: GLKMatrix3, _ radians: Float, _ axis: GLKVector3) -> GLKMatrix3 { GLKMatrix3Rotate(a, radians, axis.x, axis.y, axis.z) }
public func GLKMatrix3RotateWithVector4(_ a: GLKMatrix3, _ radians: Float, _ axis: GLKVector4) -> GLKMatrix3 { GLKMatrix3Rotate(a, radians, axis.x, axis.y, axis.z) }
public func GLKMatrix3Scale(_ a: GLKMatrix3, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { GLKMatrix3Multiply(a, GLKMatrix3MakeScale(x, y, z)) }
public func GLKMatrix3ScaleWithVector3(_ a: GLKMatrix3, _ s: GLKVector3) -> GLKMatrix3 { GLKMatrix3Scale(a, s.x, s.y, s.z) }
public func GLKMatrix3ScaleWithVector4(_ a: GLKMatrix3, _ s: GLKVector4) -> GLKMatrix3 { GLKMatrix3Scale(a, s.x, s.y, s.z) }
public func GLKMatrix3MakeXRotation(_ radians: Float) -> GLKMatrix3 { GLKMatrix3MakeRotation(radians, 1, 0, 0) }
public func GLKMatrix3RotateX(_ a: GLKMatrix3, _ radians: Float) -> GLKMatrix3 { GLKMatrix3Rotate(a, radians, 1, 0, 0) }
public func GLKMatrix3MakeYRotation(_ radians: Float) -> GLKMatrix3 { GLKMatrix3MakeRotation(radians, 0, 1, 0) }
public func GLKMatrix3RotateY(_ a: GLKMatrix3, _ radians: Float) -> GLKMatrix3 { GLKMatrix3Rotate(a, radians, 0, 1, 0) }
public func GLKMatrix3MakeZRotation(_ radians: Float) -> GLKMatrix3 { GLKMatrix3MakeRotation(radians, 0, 0, 1) }
public func GLKMatrix3RotateZ(_ a: GLKMatrix3, _ radians: Float) -> GLKMatrix3 { GLKMatrix3Rotate(a, radians, 0, 0, 1) }
public func GLKMatrix3MakeScale(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 { var a = GLKMatrix3Identity; a.m00 = x; a.m11 = y; a.m22 = z; return a }
public func GLKMatrix3MakeRotation(_ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix3 {
  let v = GLKVector3Normalize(GLKVector3(x: x, y: y, z: z)), c = cos(radians), t = 1 - c, s = sin(radians); var a = GLKMatrix3Identity
  a.m00 = c + t * v.x * v.x; a.m01 = t * v.x * v.y + v.z * s; a.m02 = t * v.x * v.z - v.y * s
  a.m10 = t * v.x * v.y - v.z * s; a.m11 = c + t * v.y * v.y; a.m12 = t * v.y * v.z + v.x * s
  a.m20 = t * v.x * v.z + v.y * s; a.m21 = t * v.y * v.z - v.x * s; a.m22 = c + t * v.z * v.z
  return a
}
public func GLKMatrix3MakeWithQuaternion(_ q: GLKQuaternion) -> GLKMatrix3 {
  let l = GLKQuaternionLength(q), x = q.x / l, y = q.y / l, z = q.z / l, w = q.w / l; var a = GLKMatrix3Identity
  a.m00 = 1 - 2 * (y * y + z * z); a.m01 = 2 * (x * y + w * z); a.m02 = 2 * (x * z - w * y)
  a.m10 = 2 * (x * y - w * z); a.m11 = 1 - 2 * (x * x + z * z); a.m12 = 2 * (y * z + w * x)
  a.m20 = 2 * (x * z + w * y); a.m21 = 2 * (y * z - w * x); a.m22 = 1 - 2 * (x * x + y * y)
  return a
}
public struct GLKMatrix4: Equatable, Sendable {
  public var m00: Float, m01: Float, m02: Float, m03: Float, m10: Float, m11: Float, m12: Float, m13: Float, m20: Float, m21: Float, m22: Float, m23: Float, m30: Float, m31: Float, m32: Float, m33: Float
  public init() { m00 = 0; m01 = 0; m02 = 0; m03 = 0; m10 = 0; m11 = 0; m12 = 0; m13 = 0; m20 = 0; m21 = 0; m22 = 0; m23 = 0; m30 = 0; m31 = 0; m32 = 0; m33 = 0 }
  public init(m00: Float, m01: Float, m02: Float, m03: Float, m10: Float, m11: Float, m12: Float, m13: Float, m20: Float, m21: Float, m22: Float, m23: Float, m30: Float, m31: Float, m32: Float, m33: Float) { self.m00 = m00; self.m01 = m01; self.m02 = m02; self.m03 = m03; self.m10 = m10; self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m20 = m20; self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m30 = m30; self.m31 = m31; self.m32 = m32; self.m33 = m33 }
  public init(m: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float)) { m00 = m.0; m01 = m.1; m02 = m.2; m03 = m.3; m10 = m.4; m11 = m.5; m12 = m.6; m13 = m.7; m20 = m.8; m21 = m.9; m22 = m.10; m23 = m.11; m30 = m.12; m31 = m.13; m32 = m.14; m33 = m.15 }
  public var m: (Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float, Float) { get { (m00, m01, m02, m03, m10, m11, m12, m13, m20, m21, m22, m23, m30, m31, m32, m33) } set { (m00, m01, m02, m03, m10, m11, m12, m13, m20, m21, m22, m23, m30, m31, m32, m33) = newValue } }
  init(_ m: (Int, Int) -> Float) { m00 = m(0, 0); m01 = m(0, 1); m02 = m(0, 2); m03 = m(0, 3); m10 = m(1, 0); m11 = m(1, 1); m12 = m(1, 2); m13 = m(1, 3); m20 = m(2, 0); m21 = m(2, 1); m22 = m(2, 2); m23 = m(2, 3); m30 = m(3, 0); m31 = m(3, 1); m32 = m(3, 2); m33 = m(3, 3) }
  subscript(column: Int, row: Int) -> Float { withUnsafeBytes(of: self) { $0.load(fromByteOffset: (column * 4 + row) * 4, as: Float.self) } }
}
public let GLKMatrix4Identity = GLKMatrix4 { $0 == $1 ? 1 : 0 }
public func GLKMatrix4Make(_ m00: Float, _ m01: Float, _ m02: Float, _ m03: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m13: Float, _ m20: Float, _ m21: Float, _ m22: Float, _ m23: Float, _ m30: Float, _ m31: Float, _ m32: Float, _ m33: Float) -> GLKMatrix4 { GLKMatrix4(m00: m00, m01: m01, m02: m02, m03: m03, m10: m10, m11: m11, m12: m12, m13: m13, m20: m20, m21: m21, m22: m22, m23: m23, m30: m30, m31: m31, m32: m32, m33: m33) }
public func GLKMatrix4MakeAndTranspose(_ m00: Float, _ m01: Float, _ m02: Float, _ m03: Float, _ m10: Float, _ m11: Float, _ m12: Float, _ m13: Float, _ m20: Float, _ m21: Float, _ m22: Float, _ m23: Float, _ m30: Float, _ m31: Float, _ m32: Float, _ m33: Float) -> GLKMatrix4 { GLKMatrix4Transpose(GLKMatrix4(m00: m00, m01: m01, m02: m02, m03: m03, m10: m10, m11: m11, m12: m12, m13: m13, m20: m20, m21: m21, m22: m22, m23: m23, m30: m30, m31: m31, m32: m32, m33: m33)) }
public func GLKMatrix4MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix4 { GLKMatrix4 { v[$0 * 4 + $1] } }
public func GLKMatrix4MakeWithArrayAndTranspose(_ v: UnsafeMutablePointer<Float>) -> GLKMatrix4 { GLKMatrix4 { v[$1 * 4 + $0] } }
public func GLKMatrix4MakeWithRows(_ r0: GLKVector4, _ r1: GLKVector4, _ r2: GLKVector4, _ r3: GLKVector4) -> GLKMatrix4 { GLKMatrix4Transpose(GLKMatrix4MakeWithColumns(r0, r1, r2, r3)) }
public func GLKMatrix4MakeWithColumns(_ c0: GLKVector4, _ c1: GLKVector4, _ c2: GLKVector4, _ c3: GLKVector4) -> GLKMatrix4 { GLKMatrix4(m00: c0.x, m01: c0.y, m02: c0.z, m03: c0.w, m10: c1.x, m11: c1.y, m12: c1.z, m13: c1.w, m20: c2.x, m21: c2.y, m22: c2.z, m23: c2.w, m30: c3.x, m31: c3.y, m32: c3.z, m33: c3.w) }
public func GLKMatrix4Transpose(_ a: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00, m01: a.m10, m02: a.m20, m03: a.m30, m10: a.m01, m11: a.m11, m12: a.m21, m13: a.m31, m20: a.m02, m21: a.m12, m22: a.m22, m23: a.m32, m30: a.m03, m31: a.m13, m32: a.m23, m33: a.m33) }
public func GLKMatrix4Add(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00 + b.m00, m01: a.m01 + b.m01, m02: a.m02 + b.m02, m03: a.m03 + b.m03, m10: a.m10 + b.m10, m11: a.m11 + b.m11, m12: a.m12 + b.m12, m13: a.m13 + b.m13, m20: a.m20 + b.m20, m21: a.m21 + b.m21, m22: a.m22 + b.m22, m23: a.m23 + b.m23, m30: a.m30 + b.m30, m31: a.m31 + b.m31, m32: a.m32 + b.m32, m33: a.m33 + b.m33) }
public func GLKMatrix4Subtract(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 { GLKMatrix4(m00: a.m00 - b.m00, m01: a.m01 - b.m01, m02: a.m02 - b.m02, m03: a.m03 - b.m03, m10: a.m10 - b.m10, m11: a.m11 - b.m11, m12: a.m12 - b.m12, m13: a.m13 - b.m13, m20: a.m20 - b.m20, m21: a.m21 - b.m21, m22: a.m22 - b.m22, m23: a.m23 - b.m23, m30: a.m30 - b.m30, m31: a.m31 - b.m31, m32: a.m32 - b.m32, m33: a.m33 - b.m33) }
public func GLKMatrix4Multiply(_ a: GLKMatrix4, _ b: GLKMatrix4) -> GLKMatrix4 {
  var out = GLKMatrix4()
  out.m00 = a.m00 * b.m00 + a.m10 * b.m01 + a.m20 * b.m02 + a.m30 * b.m03
  out.m01 = a.m01 * b.m00 + a.m11 * b.m01 + a.m21 * b.m02 + a.m31 * b.m03
  out.m02 = a.m02 * b.m00 + a.m12 * b.m01 + a.m22 * b.m02 + a.m32 * b.m03
  out.m03 = a.m03 * b.m00 + a.m13 * b.m01 + a.m23 * b.m02 + a.m33 * b.m03
  out.m10 = a.m00 * b.m10 + a.m10 * b.m11 + a.m20 * b.m12 + a.m30 * b.m13
  out.m11 = a.m01 * b.m10 + a.m11 * b.m11 + a.m21 * b.m12 + a.m31 * b.m13
  out.m12 = a.m02 * b.m10 + a.m12 * b.m11 + a.m22 * b.m12 + a.m32 * b.m13
  out.m13 = a.m03 * b.m10 + a.m13 * b.m11 + a.m23 * b.m12 + a.m33 * b.m13
  out.m20 = a.m00 * b.m20 + a.m10 * b.m21 + a.m20 * b.m22 + a.m30 * b.m23
  out.m21 = a.m01 * b.m20 + a.m11 * b.m21 + a.m21 * b.m22 + a.m31 * b.m23
  out.m22 = a.m02 * b.m20 + a.m12 * b.m21 + a.m22 * b.m22 + a.m32 * b.m23
  out.m23 = a.m03 * b.m20 + a.m13 * b.m21 + a.m23 * b.m22 + a.m33 * b.m23
  out.m30 = a.m00 * b.m30 + a.m10 * b.m31 + a.m20 * b.m32 + a.m30 * b.m33
  out.m31 = a.m01 * b.m30 + a.m11 * b.m31 + a.m21 * b.m32 + a.m31 * b.m33
  out.m32 = a.m02 * b.m30 + a.m12 * b.m31 + a.m22 * b.m32 + a.m32 * b.m33
  out.m33 = a.m03 * b.m30 + a.m13 * b.m31 + a.m23 * b.m32 + a.m33 * b.m33
  return out
}
public func GLKMatrix4GetRow(_ a: GLKMatrix4, _ row: Int32) -> GLKVector4 { GLKVector4(x: a[0, Int(row)], y: a[1, Int(row)], z: a[2, Int(row)], w: a[3, Int(row)]) }
public func GLKMatrix4GetColumn(_ a: GLKMatrix4, _ column: Int32) -> GLKVector4 { GLKVector4(x: a[Int(column), 0], y: a[Int(column), 1], z: a[Int(column), 2], w: a[Int(column), 3]) }
public func GLKMatrix4SetRow(_ a: GLKMatrix4, _ row: Int32, _ v: GLKVector4) -> GLKMatrix4 { let new = [v.x, v.y, v.z, v.w]; return GLKMatrix4 { $1 == Int(row) ? new[$0] : a[$0, $1] } }
public func GLKMatrix4SetColumn(_ a: GLKMatrix4, _ column: Int32, _ v: GLKVector4) -> GLKMatrix4 { let new = [v.x, v.y, v.z, v.w]; return GLKMatrix4 { $0 == Int(column) ? new[$1] : a[$0, $1] } }
public func NSStringFromGLKMatrix4(_ a: GLKMatrix4) -> String { "{" + (0..<4).map { c in "{" + (0..<4).map { String(format: "%g", Double(a[c, $0])) }.joined(separator: ", ") + "}" }.joined(separator: ", ") + "}" }
public func GLKMatrix4Rotate(_ a: GLKMatrix4, _ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(a, GLKMatrix4MakeRotation(radians, x, y, z)) }
public func GLKMatrix4RotateWithVector3(_ a: GLKMatrix4, _ radians: Float, _ axis: GLKVector3) -> GLKMatrix4 { GLKMatrix4Rotate(a, radians, axis.x, axis.y, axis.z) }
public func GLKMatrix4RotateWithVector4(_ a: GLKMatrix4, _ radians: Float, _ axis: GLKVector4) -> GLKMatrix4 { GLKMatrix4Rotate(a, radians, axis.x, axis.y, axis.z) }
public func GLKMatrix4Scale(_ a: GLKMatrix4, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(a, GLKMatrix4MakeScale(x, y, z)) }
public func GLKMatrix4ScaleWithVector3(_ a: GLKMatrix4, _ s: GLKVector3) -> GLKMatrix4 { GLKMatrix4Scale(a, s.x, s.y, s.z) }
public func GLKMatrix4ScaleWithVector4(_ a: GLKMatrix4, _ s: GLKVector4) -> GLKMatrix4 { GLKMatrix4Scale(a, s.x, s.y, s.z) }
public func GLKMatrix4MakeXRotation(_ radians: Float) -> GLKMatrix4 { GLKMatrix4MakeRotation(radians, 1, 0, 0) }
public func GLKMatrix4RotateX(_ a: GLKMatrix4, _ radians: Float) -> GLKMatrix4 { GLKMatrix4Rotate(a, radians, 1, 0, 0) }
public func GLKMatrix4MakeYRotation(_ radians: Float) -> GLKMatrix4 { GLKMatrix4MakeRotation(radians, 0, 1, 0) }
public func GLKMatrix4RotateY(_ a: GLKMatrix4, _ radians: Float) -> GLKMatrix4 { GLKMatrix4Rotate(a, radians, 0, 1, 0) }
public func GLKMatrix4MakeZRotation(_ radians: Float) -> GLKMatrix4 { GLKMatrix4MakeRotation(radians, 0, 0, 1) }
public func GLKMatrix4RotateZ(_ a: GLKMatrix4, _ radians: Float) -> GLKMatrix4 { GLKMatrix4Rotate(a, radians, 0, 0, 1) }
public func GLKMatrix4MakeScale(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { var a = GLKMatrix4Identity; a.m00 = x; a.m11 = y; a.m22 = z; return a }
public func GLKMatrix4MakeRotation(_ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 {
  let v = GLKVector3Normalize(GLKVector3(x: x, y: y, z: z)), c = cos(radians), t = 1 - c, s = sin(radians); var a = GLKMatrix4Identity
  a.m00 = c + t * v.x * v.x; a.m01 = t * v.x * v.y + v.z * s; a.m02 = t * v.x * v.z - v.y * s
  a.m10 = t * v.x * v.y - v.z * s; a.m11 = c + t * v.y * v.y; a.m12 = t * v.y * v.z + v.x * s
  a.m20 = t * v.x * v.z + v.y * s; a.m21 = t * v.y * v.z - v.x * s; a.m22 = c + t * v.z * v.z
  return a
}
public func GLKMatrix4MakeWithQuaternion(_ q: GLKQuaternion) -> GLKMatrix4 {
  let l = GLKQuaternionLength(q), x = q.x / l, y = q.y / l, z = q.z / l, w = q.w / l; var a = GLKMatrix4Identity
  a.m00 = 1 - 2 * (y * y + z * z); a.m01 = 2 * (x * y + w * z); a.m02 = 2 * (x * z - w * y)
  a.m10 = 2 * (x * y - w * z); a.m11 = 1 - 2 * (x * x + z * z); a.m12 = 2 * (y * z + w * x)
  a.m20 = 2 * (x * z + w * y); a.m21 = 2 * (y * z - w * x); a.m22 = 1 - 2 * (x * x + y * y)
  return a
}
public func GLKMatrix4GetMatrix3(_ a: GLKMatrix4) -> GLKMatrix3 { GLKMatrix3 { a[$0, $1] } }
public func GLKMatrix4GetMatrix2(_ a: GLKMatrix4) -> GLKMatrix2 { GLKMatrix2 { a[$0, $1] } }
public func GLKMatrix3GetMatrix2(_ a: GLKMatrix3) -> GLKMatrix2 { GLKMatrix2 { a[$0, $1] } }
public func GLKMatrix3MultiplyVector3(_ a: GLKMatrix3, _ v: GLKVector3) -> GLKVector3 { GLKVector3(x: a.m00 * v.x + a.m10 * v.y + a.m20 * v.z, y: a.m01 * v.x + a.m11 * v.y + a.m21 * v.z, z: a.m02 * v.x + a.m12 * v.y + a.m22 * v.z) }
public func GLKMatrix3MultiplyVector3Array(_ a: GLKMatrix3, _ v: UnsafeMutablePointer<GLKVector3>, _ count: Int) { for i in 0..<count { v[i] = GLKMatrix3MultiplyVector3(a, v[i]) } }
public func GLKMatrix4MultiplyVector4(_ a: GLKMatrix4, _ v: GLKVector4) -> GLKVector4 { GLKVector4(x: a.m00 * v.x + a.m10 * v.y + a.m20 * v.z + a.m30 * v.w, y: a.m01 * v.x + a.m11 * v.y + a.m21 * v.z + a.m31 * v.w, z: a.m02 * v.x + a.m12 * v.y + a.m22 * v.z + a.m32 * v.w, w: a.m03 * v.x + a.m13 * v.y + a.m23 * v.z + a.m33 * v.w) }
public func GLKMatrix4MultiplyVector4Array(_ a: GLKMatrix4, _ v: UnsafeMutablePointer<GLKVector4>, _ count: Int) { for i in 0..<count { v[i] = GLKMatrix4MultiplyVector4(a, v[i]) } }
/// Without the matrix's translation
public func GLKMatrix4MultiplyVector3(_ a: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let p = GLKMatrix4MultiplyVector4(a, GLKVector4MakeWithVector3(v, 0)); return GLKVector3(x: p.x, y: p.y, z: p.z) }
public func GLKMatrix4MultiplyVector3WithTranslation(_ a: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let p = GLKMatrix4MultiplyVector4(a, GLKVector4MakeWithVector3(v, 1)); return GLKVector3(x: p.x, y: p.y, z: p.z) }
public func GLKMatrix4MultiplyAndProjectVector3(_ a: GLKMatrix4, _ v: GLKVector3) -> GLKVector3 { let p = GLKMatrix4MultiplyVector4(a, GLKVector4MakeWithVector3(v, 1)); return GLKVector3(x: p.x / p.w, y: p.y / p.w, z: p.z / p.w) }
public func GLKMatrix4MultiplyVector3Array(_ a: GLKMatrix4, _ v: UnsafeMutablePointer<GLKVector3>, _ count: Int) { for i in 0..<count { v[i] = GLKMatrix4MultiplyVector3(a, v[i]) } }
public func GLKMatrix4MultiplyVector3ArrayWithTranslation(_ a: GLKMatrix4, _ v: UnsafeMutablePointer<GLKVector3>, _ count: Int) { for i in 0..<count { v[i] = GLKMatrix4MultiplyVector3WithTranslation(a, v[i]) } }
public func GLKMatrix4MultiplyAndProjectVector3Array(_ a: GLKMatrix4, _ v: UnsafeMutablePointer<GLKVector3>, _ count: Int) { for i in 0..<count { v[i] = GLKMatrix4MultiplyAndProjectVector3(a, v[i]) } }

public func GLKMatrix4MakeTranslation(_ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { var a = GLKMatrix4Identity; a.m30 = x; a.m31 = y; a.m32 = z; return a }
public func GLKMatrix4Translate(_ a: GLKMatrix4, _ x: Float, _ y: Float, _ z: Float) -> GLKMatrix4 { GLKMatrix4Multiply(a, GLKMatrix4MakeTranslation(x, y, z)) }
public func GLKMatrix4TranslateWithVector3(_ a: GLKMatrix4, _ v: GLKVector3) -> GLKMatrix4 { GLKMatrix4Translate(a, v.x, v.y, v.z) }
public func GLKMatrix4TranslateWithVector4(_ a: GLKMatrix4, _ v: GLKVector4) -> GLKMatrix4 { GLKMatrix4Translate(a, v.x, v.y, v.z) }
public func GLKMatrix4MakePerspective(_ fovy: Float, _ aspect: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { let c = 1 / tan(fovy / 2); var a = GLKMatrix4(); a.m00 = c / aspect; a.m11 = c; a.m22 = (far + near) / (near - far); a.m23 = -1; a.m32 = 2 * far * near / (near - far); return a }
public func GLKMatrix4MakeFrustum(_ left: Float, _ right: Float, _ bottom: Float, _ top: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { var a = GLKMatrix4(); a.m00 = 2 * near / (right - left); a.m11 = 2 * near / (top - bottom); a.m20 = (right + left) / (right - left); a.m21 = (top + bottom) / (top - bottom); a.m22 = -(far + near) / (far - near); a.m23 = -1; a.m32 = -2 * far * near / (far - near); return a }
public func GLKMatrix4MakeOrtho(_ left: Float, _ right: Float, _ bottom: Float, _ top: Float, _ near: Float, _ far: Float) -> GLKMatrix4 { var a = GLKMatrix4Identity; a.m00 = 2 / (right - left); a.m11 = 2 / (top - bottom); a.m22 = -2 / (far - near); a.m30 = -(right + left) / (right - left); a.m31 = -(top + bottom) / (top - bottom); a.m32 = -(far + near) / (far - near); return a }
public func GLKMatrix4MakeLookAt(_ eyeX: Float, _ eyeY: Float, _ eyeZ: Float, _ centerX: Float, _ centerY: Float, _ centerZ: Float, _ upX: Float, _ upY: Float, _ upZ: Float) -> GLKMatrix4 {
  let eye = GLKVector3(x: eyeX, y: eyeY, z: eyeZ), n = GLKVector3Normalize(GLKVector3Subtract(eye, GLKVector3(x: centerX, y: centerY, z: centerZ))), u = GLKVector3Normalize(GLKVector3CrossProduct(GLKVector3(x: upX, y: upY, z: upZ), n)), v = GLKVector3CrossProduct(n, u)
  return GLKMatrix4(m00: u.x, m01: v.x, m02: n.x, m03: 0, m10: u.y, m11: v.y, m12: n.y, m13: 0, m20: u.z, m21: v.z, m22: n.z, m23: 0, m30: -GLKVector3DotProduct(u, eye), m31: -GLKVector3DotProduct(v, eye), m32: -GLKVector3DotProduct(n, eye), m33: 1)
}
/// Gauss and Jordan. A matrix that has no inverse gives the identity.
private func inverse(_ size: Int, _ at: (Int, Int) -> Float) -> [[Double]]? {
  var a = (0..<size).map { r in (0..<size).map { Double(at($0, r)) } + (0..<size).map { $0 == r ? 1.0 : 0 } }
  for c in 0..<size { let p = (c..<size).max { abs(a[$0][c]) < abs(a[$1][c]) }!; guard abs(a[p][c]) > 1e-12 else { return nil }; a.swapAt(c, p); let d = a[c][c]; for k in 0..<2 * size { a[c][k] /= d }; for r in 0..<size where r != c { let f = a[r][c]; if f != 0 { for k in 0..<2 * size { a[r][k] -= f * a[c][k] } } } }
  return a.map { Array($0[size...]) }
}
public func GLKMatrix4Invert(_ a: GLKMatrix4, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix4 { let new = inverse(4) { a[$0, $1] }; isInvertible?.pointee = new != nil; guard let new else { return GLKMatrix4Identity }; return GLKMatrix4 { Float(new[$1][$0]) } }
public func GLKMatrix4InvertAndTranspose(_ a: GLKMatrix4, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix4 { GLKMatrix4Transpose(GLKMatrix4Invert(a, isInvertible)) }
public func GLKMatrix3Invert(_ a: GLKMatrix3, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix3 { let new = inverse(3) { a[$0, $1] }; isInvertible?.pointee = new != nil; guard let new else { return GLKMatrix3Identity }; return GLKMatrix3 { Float(new[$1][$0]) } }
public func GLKMatrix3InvertAndTranspose(_ a: GLKMatrix3, _ isInvertible: UnsafeMutablePointer<Bool>?) -> GLKMatrix3 { GLKMatrix3Transpose(GLKMatrix3Invert(a, isInvertible)) }
public func GLKMathProject(_ object: GLKVector3, _ model: GLKMatrix4, _ projection: GLKMatrix4, _ viewport: UnsafeMutablePointer<Int32>) -> GLKVector3 { let p = GLKMatrix4MultiplyAndProjectVector3(GLKMatrix4Multiply(projection, model), object); return GLKVector3(x: Float(viewport[0]) + Float(viewport[2]) * (p.x + 1) / 2, y: Float(viewport[1]) + Float(viewport[3]) * (p.y + 1) / 2, z: (p.z + 1) / 2) }
public func GLKMathUnproject(_ window: GLKVector3, _ model: GLKMatrix4, _ projection: GLKMatrix4, _ viewport: UnsafeMutablePointer<Int32>, _ success: UnsafeMutablePointer<Bool>?) -> GLKVector3 {
  var fine = false; let back = GLKMatrix4Invert(GLKMatrix4Multiply(projection, model), &fine); success?.pointee = fine; guard fine else { return GLKVector3() }
  return GLKMatrix4MultiplyAndProjectVector3(back, GLKVector3(x: (window.x - Float(viewport[0])) / Float(viewport[2]) * 2 - 1, y: (window.y - Float(viewport[1])) / Float(viewport[3]) * 2 - 1, z: window.z * 2 - 1))
}

// MARK: Quaternions

public struct GLKQuaternion: Equatable, Sendable {
  public var x: Float, y: Float, z: Float, w: Float
  public init() { x = 0; y = 0; z = 0; w = 0 }
  public init(q: (Float, Float, Float, Float)) { (x, y, z, w) = q }
  init(_ x: Float, _ y: Float, _ z: Float, _ w: Float) { self.x = x; self.y = y; self.z = z; self.w = w }
  public var q: (Float, Float, Float, Float) { get { (x, y, z, w) } set { (x, y, z, w) = newValue } }
  public var v: GLKVector3 { get { GLKVector3(x: x, y: y, z: z) } set { x = newValue.x; y = newValue.y; z = newValue.z } }
  public var s: Float { get { w } set { w = newValue } }
}
public let GLKQuaternionIdentity = GLKQuaternion(0, 0, 0, 1)
public func GLKQuaternionMake(_ x: Float, _ y: Float, _ z: Float, _ w: Float) -> GLKQuaternion { GLKQuaternion(x, y, z, w) }
public func GLKQuaternionMakeWithVector3(_ v: GLKVector3, _ s: Float) -> GLKQuaternion { GLKQuaternion(v.x, v.y, v.z, s) }
public func GLKQuaternionMakeWithArray(_ v: UnsafeMutablePointer<Float>) -> GLKQuaternion { GLKQuaternion(v[0], v[1], v[2], v[3]) }
/// The axis must have the length 1
public func GLKQuaternionMakeWithAngleAndAxis(_ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> GLKQuaternion { let s = sin(radians / 2); return GLKQuaternion(s * x, s * y, s * z, cos(radians / 2)) }
public func GLKQuaternionMakeWithAngleAndVector3Axis(_ radians: Float, _ axis: GLKVector3) -> GLKQuaternion { GLKQuaternionMakeWithAngleAndAxis(radians, axis.x, axis.y, axis.z) }
public func GLKQuaternionMakeWithMatrix3(_ a: GLKMatrix3) -> GLKQuaternion {
  let t = a.m00 + a.m11 + a.m22
  if t > 0 { let s = (t + 1).squareRoot() * 2; return GLKQuaternion((a.m12 - a.m21) / s, (a.m20 - a.m02) / s, (a.m01 - a.m10) / s, s / 4) }
  if a.m00 > a.m11, a.m00 > a.m22 { let s = (1 + a.m00 - a.m11 - a.m22).squareRoot() * 2; return GLKQuaternion(s / 4, (a.m10 + a.m01) / s, (a.m20 + a.m02) / s, (a.m12 - a.m21) / s) }
  if a.m11 > a.m22 { let s = (1 + a.m11 - a.m00 - a.m22).squareRoot() * 2; return GLKQuaternion((a.m10 + a.m01) / s, s / 4, (a.m21 + a.m12) / s, (a.m20 - a.m02) / s) }
  let s = (1 + a.m22 - a.m00 - a.m11).squareRoot() * 2; return GLKQuaternion((a.m20 + a.m02) / s, (a.m21 + a.m12) / s, s / 4, (a.m01 - a.m10) / s)
}
public func GLKQuaternionMakeWithMatrix4(_ a: GLKMatrix4) -> GLKQuaternion { GLKQuaternionMakeWithMatrix3(GLKMatrix4GetMatrix3(a)) }
public func GLKQuaternionAngle(_ q: GLKQuaternion) -> Float { 2 * acos(GLKQuaternionNormalize(q).w) }
public func GLKQuaternionAxis(_ q: GLKQuaternion) -> GLKVector3 { let l = GLKVector3Length(q.v); return l == 0 ? GLKVector3() : GLKVector3DivideScalar(q.v, l) }
public func GLKQuaternionAdd(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(a.x + b.x, a.y + b.y, a.z + b.z, a.w + b.w) }
public func GLKQuaternionSubtract(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(a.x - b.x, a.y - b.y, a.z - b.z, a.w - b.w) }
public func GLKQuaternionMultiply(_ a: GLKQuaternion, _ b: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(a.w * b.x + a.x * b.w + a.y * b.z - a.z * b.y, a.w * b.y + a.y * b.w + a.z * b.x - a.x * b.z, a.w * b.z + a.z * b.w + a.x * b.y - a.y * b.x, a.w * b.w - a.x * b.x - a.y * b.y - a.z * b.z) }
public func GLKQuaternionLength(_ q: GLKQuaternion) -> Float { (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w).squareRoot() }
public func GLKQuaternionConjugate(_ q: GLKQuaternion) -> GLKQuaternion { GLKQuaternion(-q.x, -q.y, -q.z, q.w) }
public func GLKQuaternionInvert(_ q: GLKQuaternion) -> GLKQuaternion { let s = 1 / (q.x * q.x + q.y * q.y + q.z * q.z + q.w * q.w); return GLKQuaternion(-q.x * s, -q.y * s, -q.z * s, q.w * s) }
public func GLKQuaternionNormalize(_ q: GLKQuaternion) -> GLKQuaternion { let s = 1 / GLKQuaternionLength(q); return GLKQuaternion(q.x * s, q.y * s, q.z * s, q.w * s) }
public func GLKQuaternionSlerp(_ a: GLKQuaternion, _ b: GLKQuaternion, _ t: Float) -> GLKQuaternion {
  var end = b, dot = a.x * b.x + a.y * b.y + a.z * b.z + a.w * b.w; if dot < 0 { end = GLKQuaternion(-b.x, -b.y, -b.z, -b.w); dot = -dot }
  let angle = acos(min(1, dot)), s = sin(angle), p = s < 1e-4 ? 1 - t : sin((1 - t) * angle) / s, q = s < 1e-4 ? t : sin(t * angle) / s; return GLKQuaternion(a.x * p + end.x * q, a.y * p + end.y * q, a.z * p + end.z * q, a.w * p + end.w * q)
}
public func GLKQuaternionRotateVector3(_ q: GLKQuaternion, _ v: GLKVector3) -> GLKVector3 { GLKQuaternionMultiply(GLKQuaternionMultiply(q, GLKQuaternion(v.x, v.y, v.z, 0)), GLKQuaternionInvert(q)).v }
public func GLKQuaternionRotateVector4(_ q: GLKQuaternion, _ v: GLKVector4) -> GLKVector4 { GLKVector4MakeWithVector3(GLKQuaternionRotateVector3(q, GLKVector3(x: v.x, y: v.y, z: v.z)), v.w) }
public func GLKQuaternionRotateVector3Array(_ q: GLKQuaternion, _ v: UnsafeMutablePointer<GLKVector3>, _ count: Int) { for i in 0..<count { v[i] = GLKQuaternionRotateVector3(q, v[i]) } }
public func GLKQuaternionRotateVector4Array(_ q: GLKQuaternion, _ v: UnsafeMutablePointer<GLKVector4>, _ count: Int) { for i in 0..<count { v[i] = GLKQuaternionRotateVector4(q, v[i]) } }
public func NSStringFromGLKQuaternion(_ q: GLKQuaternion) -> String { "{" + [q.x, q.y, q.z, q.w].map { String(format: "%g", Double($0)) }.joined(separator: ", ") + "}" }

// MARK: Stack

public final class GLKMatrixStack { var list = [GLKMatrix4Identity]; init() {}; var top: GLKMatrix4 { get { list[list.count - 1] } set { list[list.count - 1] = newValue } } }
public typealias GLKMatrixStackRef = GLKMatrixStack
public func GLKMatrixStackCreate(_ allocator: CFAllocator?) -> Unmanaged<GLKMatrixStack>? { .passRetained(GLKMatrixStack()) }
public func GLKMatrixStackGetTypeID() -> CFTypeID { 0x474C4B }
public func GLKMatrixStackPush(_ s: GLKMatrixStack) { s.list.append(s.top) }
public func GLKMatrixStackPop(_ s: GLKMatrixStack) { if s.list.count > 1 { s.list.removeLast() } }
public func GLKMatrixStackSize(_ s: GLKMatrixStack) -> Int32 { Int32(s.list.count) }
public func GLKMatrixStackLoadMatrix4(_ s: GLKMatrixStack, _ a: GLKMatrix4) { s.top = a }
public func GLKMatrixStackGetMatrix4(_ s: GLKMatrixStack) -> GLKMatrix4 { s.top }
public func GLKMatrixStackGetMatrix3(_ s: GLKMatrixStack) -> GLKMatrix3 { GLKMatrix4GetMatrix3(s.top) }
public func GLKMatrixStackGetMatrix2(_ s: GLKMatrixStack) -> GLKMatrix2 { GLKMatrix4GetMatrix2(s.top) }
public func GLKMatrixStackGetMatrix4Inverse(_ s: GLKMatrixStack) -> GLKMatrix4 { GLKMatrix4Invert(s.top, nil) }
public func GLKMatrixStackGetMatrix4InverseTranspose(_ s: GLKMatrixStack) -> GLKMatrix4 { GLKMatrix4InvertAndTranspose(s.top, nil) }
public func GLKMatrixStackGetMatrix3Inverse(_ s: GLKMatrixStack) -> GLKMatrix3 { GLKMatrix3Invert(GLKMatrix4GetMatrix3(s.top), nil) }
public func GLKMatrixStackGetMatrix3InverseTranspose(_ s: GLKMatrixStack) -> GLKMatrix3 { GLKMatrix3InvertAndTranspose(GLKMatrix4GetMatrix3(s.top), nil) }
public func GLKMatrixStackMultiplyMatrix4(_ s: GLKMatrixStack, _ a: GLKMatrix4) { s.top = GLKMatrix4Multiply(s.top, a) }
public func GLKMatrixStackMultiplyMatrixStack(_ s: GLKMatrixStack, _ other: GLKMatrixStack) { s.top = GLKMatrix4Multiply(s.top, other.top) }
public func GLKMatrixStackTranslate(_ s: GLKMatrixStack, _ x: Float, _ y: Float, _ z: Float) { s.top = GLKMatrix4Translate(s.top, x, y, z) }
public func GLKMatrixStackTranslateWithVector3(_ s: GLKMatrixStack, _ v: GLKVector3) { s.top = GLKMatrix4TranslateWithVector3(s.top, v) }
public func GLKMatrixStackTranslateWithVector4(_ s: GLKMatrixStack, _ v: GLKVector4) { s.top = GLKMatrix4TranslateWithVector4(s.top, v) }
public func GLKMatrixStackScale(_ s: GLKMatrixStack, _ x: Float, _ y: Float, _ z: Float) { s.top = GLKMatrix4Scale(s.top, x, y, z) }
public func GLKMatrixStackScaleWithVector3(_ s: GLKMatrixStack, _ v: GLKVector3) { s.top = GLKMatrix4ScaleWithVector3(s.top, v) }
public func GLKMatrixStackScaleWithVector4(_ s: GLKMatrixStack, _ v: GLKVector4) { s.top = GLKMatrix4ScaleWithVector4(s.top, v) }
public func GLKMatrixStackRotate(_ s: GLKMatrixStack, _ radians: Float, _ x: Float, _ y: Float, _ z: Float) { s.top = GLKMatrix4Rotate(s.top, radians, x, y, z) }
public func GLKMatrixStackRotateWithVector3(_ s: GLKMatrixStack, _ radians: Float, _ axis: GLKVector3) { s.top = GLKMatrix4RotateWithVector3(s.top, radians, axis) }
public func GLKMatrixStackRotateWithVector4(_ s: GLKMatrixStack, _ radians: Float, _ axis: GLKVector4) { s.top = GLKMatrix4RotateWithVector4(s.top, radians, axis) }
public func GLKMatrixStackRotateX(_ s: GLKMatrixStack, _ radians: Float) { s.top = GLKMatrix4RotateX(s.top, radians) }
public func GLKMatrixStackRotateY(_ s: GLKMatrixStack, _ radians: Float) { s.top = GLKMatrix4RotateY(s.top, radians) }
public func GLKMatrixStackRotateZ(_ s: GLKMatrixStack, _ radians: Float) { s.top = GLKMatrix4RotateZ(s.top, radians) }
