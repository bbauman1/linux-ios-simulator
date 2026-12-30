"""Writes Sources/GLKit/Math.swift, whose functions repeat for each size. usage: glkit-math.py Sources/GLKit/Math.swift"""
o=[]
w=o.append
w('''import Foundation

// GLKit's vectors, matrices (by columns) and quaternions. Made by scripts/glkit-math.py.

public func GLKMathDegreesToRadians(_ degrees: Float) -> Float { degrees * (.pi / 180) }
public func GLKMathRadiansToDegrees(_ radians: Float) -> Float { radians * (180 / .pi) }
''')
names={2:['xy','st'],3:['xyz','rgb','stp'],4:['xyzw','rgba','stpq']}
for n in (2,3,4):
    c='xyzw'[:n]; T=f'GLKVector{n}'; tup='('+', '.join(['Float']*n)+')'
    w(f'public struct {T}: Equatable, Sendable {{')
    w(f"  public var {', '.join(f'{a}: Float' for a in c)}")
    w(f"  public init() {{ {'; '.join(f'{a} = 0' for a in c)} }}")
    w(f"  public init({', '.join(f'{a}: Float' for a in c)}) {{ {'; '.join(f'self.{a} = {a}' for a in c)} }}")
    w(f"  public init(v: {tup}) {{ {'; '.join(f'{a} = v.{i}' for i,a in enumerate(c))} }}")
    w(f"  public var v: {tup} {{ get {{ ({', '.join(c)}) }} set {{ ({', '.join(c)}) = newValue }} }}")
    for al in names[n][1:]:
        for a,b in zip(al,c): w(f'  public var {a}: Float {{ get {{ {b} }} set {{ {b} = newValue }} }}')
    w('}')
    P=', '.join(f'_ {a}: Float' for a in c)
    w(f"public func {T}Make({P}) -> {T} {{ {T}({', '.join(f'{a}: {a}' for a in c)}) }}")
    w(f"public func {T}MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> {T} {{ {T}({', '.join(f'{a}: v[{i}]' for i,a in enumerate(c))}) }}")
    if n==4: w('public func GLKVector4MakeWithVector3(_ v: GLKVector3, _ w: Float) -> GLKVector4 { GLKVector4(x: v.x, y: v.y, z: v.z, w: w) }')
    for fn,op in [('Add','+'),('Subtract','-'),('Multiply','*'),('Divide','/')]:
        w(f"public func {T}{fn}(_ a: {T}, _ b: {T}) -> {T} {{ {T}({', '.join(f'{x}: a.{x} {op} b.{x}' for x in c)}) }}")
        w(f"public func {T}{fn}Scalar(_ a: {T}, _ s: Float) -> {T} {{ {T}({', '.join(f'{x}: a.{x} {op} s' for x in c)}) }}")
    w(f"public func {T}Negate(_ a: {T}) -> {T} {{ {T}({', '.join(f'{x}: -a.{x}' for x in c)}) }}")
    for fn,f in [('Maximum','max'),('Minimum','min')]: w(f"public func {T}{fn}(_ a: {T}, _ b: {T}) -> {T} {{ {T}({', '.join(f'{x}: {f}(a.{x}, b.{x})' for x in c)}) }}")
    for fn,op in [('EqualToVector'+str(n),'=='),('GreaterThanVector'+str(n),'>'),('GreaterThanOrEqualToVector'+str(n),'>=')]:
        w(f"public func {T}All{fn}(_ a: {T}, _ b: {T}) -> Bool {{ {' && '.join(f'a.{x} {op} b.{x}' for x in c)} }}")
        w(f"public func {T}All{fn[:-7]}Scalar(_ a: {T}, _ s: Float) -> Bool {{ {' && '.join(f'a.{x} {op} s' for x in c)} }}")
    w(f"public func {T}DotProduct(_ a: {T}, _ b: {T}) -> Float {{ {' + '.join(f'a.{x} * b.{x}' for x in c)} }}")
    w(f"public func {T}Length(_ a: {T}) -> Float {{ {T}DotProduct(a, a).squareRoot() }}")
    w(f"public func {T}Distance(_ a: {T}, _ b: {T}) -> Float {{ {T}Length({T}Subtract(b, a)) }}")
    w(f"public func {T}Normalize(_ a: {T}) -> {T} {{ {T}MultiplyScalar(a, 1 / {T}Length(a)) }}")
    w(f"public func {T}Lerp(_ a: {T}, _ b: {T}, _ t: Float) -> {T} {{ {T}({', '.join(f'{x}: a.{x} + (b.{x} - a.{x}) * t' for x in c)}) }}")
    w(f"public func {T}Project(_ a: {T}, _ onto: {T}) -> {T} {{ {T}MultiplyScalar(onto, {T}DotProduct(onto, a) / {T}DotProduct(onto, onto)) }}")
    w(f"public func NSStringFrom{T}(_ v: {T}) -> String {{ \"{{\" + [{', '.join(f'v.{x}' for x in c)}].map {{ String(format: \"%g\", Double($0)) }}.joined(separator: \", \") + \"}}\" }}")
    w('')
for n in (2,4): pass
w('public func GLKVector3CrossProduct(_ a: GLKVector3, _ b: GLKVector3) -> GLKVector3 { GLKVector3(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x) }')
w('public func GLKVector4CrossProduct(_ a: GLKVector4, _ b: GLKVector4) -> GLKVector4 { GLKVector4(x: a.y * b.z - a.z * b.y, y: a.z * b.x - a.x * b.z, z: a.x * b.y - a.y * b.x, w: 0) }\n')
for n in (2,3,4):
    T=f'GLKMatrix{n}'; k=n*n; tup='('+', '.join(['Float']*k)+')'; mm=[f'm{c}{r}' for c in range(n) for r in range(n)]; V=f'GLKVector{n}'; ax='xyzw'[:n]
    w(f'public struct {T}: Equatable, Sendable {{')
    w(f"  public var {', '.join(f'{a}: Float' for a in mm)}")
    w(f"  public init() {{ {'; '.join(f'{a} = 0' for a in mm)} }}")
    w(f"  public init({', '.join(f'{a}: Float' for a in mm)}) {{ {'; '.join(f'self.{a} = {a}' for a in mm)} }}")
    w(f"  public init(m: {tup}) {{ {'; '.join(f'{a} = m.{i}' for i,a in enumerate(mm))} }}")
    w(f"  public var m: {tup} {{ get {{ ({', '.join(mm)}) }} set {{ ({', '.join(mm)}) = newValue }} }}")
    w(f"  init(_ m: (Int, Int) -> Float) {{ {'; '.join(f'm{c}{r} = m({c}, {r})' for c in range(n) for r in range(n))} }}")
    w(f"  subscript(column: Int, row: Int) -> Float {{ withUnsafeBytes(of: self) {{ $0.load(fromByteOffset: (column * {n} + row) * 4, as: Float.self) }} }}")
    w('}')
    if n==2: continue
    w(f"public let {T}Identity = {T} {{ $0 == $1 ? 1 : 0 }}")
    w(f"public func {T}Make({', '.join(f'_ {a}: Float' for a in mm)}) -> {T} {{ {T}({', '.join(f'{a}: {a}' for a in mm)}) }}")
    w(f"public func {T}MakeAndTranspose({', '.join(f'_ {a}: Float' for a in mm)}) -> {T} {{ {T}Transpose({T}({', '.join(f'{a}: {a}' for a in mm)})) }}")
    w(f"public func {T}MakeWithArray(_ v: UnsafeMutablePointer<Float>) -> {T} {{ {T} {{ v[$0 * {n} + $1] }} }}")
    w(f"public func {T}MakeWithArrayAndTranspose(_ v: UnsafeMutablePointer<Float>) -> {T} {{ {T} {{ v[$1 * {n} + $0] }} }}")
    w(f"public func {T}MakeWithRows({', '.join(f'_ r{i}: {V}' for i in range(n))}) -> {T} {{ {T}Transpose({T}MakeWithColumns({', '.join(f'r{i}' for i in range(n))})) }}")
    w(f"public func {T}MakeWithColumns({', '.join(f'_ c{i}: {V}' for i in range(n))}) -> {T} {{ {T}({', '.join(f'm{c}{r}: c{c}.{ax[r]}' for c in range(n) for r in range(n))}) }}")
    w(f"public func {T}Transpose(_ a: {T}) -> {T} {{ {T}({', '.join(f'm{c}{r}: a.m{r}{c}' for c in range(n) for r in range(n))}) }}")
    for fn,op in (('Add','+'),('Subtract','-')): w(f"public func {T}{fn}(_ a: {T}, _ b: {T}) -> {T} {{ {T}({', '.join(f'{x}: a.{x} {op} b.{x}' for x in mm)}) }}")
    w(f"public func {T}Multiply(_ a: {T}, _ b: {T}) -> {T} {{")
    w(f"  var out = {T}()")
    for c in range(n):
        for r in range(n): w(f"  out.m{c}{r} = {' + '.join(f'a.m{i}{r} * b.m{c}{i}' for i in range(n))}")
    w('  return out\n}')
    w(f"public func {T}GetRow(_ a: {T}, _ row: Int32) -> {V} {{ {V}({', '.join(f'{ax[i]}: a[{i}, Int(row)]' for i in range(n))}) }}")
    w(f"public func {T}GetColumn(_ a: {T}, _ column: Int32) -> {V} {{ {V}({', '.join(f'{ax[i]}: a[Int(column), {i}]' for i in range(n))}) }}")
    w(f"public func {T}SetRow(_ a: {T}, _ row: Int32, _ v: {V}) -> {T} {{ let new = [{', '.join('v.'+x for x in ax)}]; return {T} {{ $1 == Int(row) ? new[$0] : a[$0, $1] }} }}")
    w(f"public func {T}SetColumn(_ a: {T}, _ column: Int32, _ v: {V}) -> {T} {{ let new = [{', '.join('v.'+x for x in ax)}]; return {T} {{ $0 == Int(column) ? new[$1] : a[$0, $1] }} }}")
    w(f"public func NSStringFrom{T}(_ a: {T}) -> String {{ \"{{\" + (0..<{n}).map {{ c in \"{{\" + (0..<{n}).map {{ String(format: \"%g\", Double(a[c, $0])) }}.joined(separator: \", \") + \"}}\" }}.joined(separator: \", \") + \"}}\" }}")
    w(f"public func {T}Rotate(_ a: {T}, _ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> {T} {{ {T}Multiply(a, {T}MakeRotation(radians, x, y, z)) }}")
    w(f"public func {T}RotateWithVector3(_ a: {T}, _ radians: Float, _ axis: GLKVector3) -> {T} {{ {T}Rotate(a, radians, axis.x, axis.y, axis.z) }}")
    w(f"public func {T}RotateWithVector4(_ a: {T}, _ radians: Float, _ axis: GLKVector4) -> {T} {{ {T}Rotate(a, radians, axis.x, axis.y, axis.z) }}")
    w(f"public func {T}Scale(_ a: {T}, _ x: Float, _ y: Float, _ z: Float) -> {T} {{ {T}Multiply(a, {T}MakeScale(x, y, z)) }}")
    w(f"public func {T}ScaleWithVector3(_ a: {T}, _ s: GLKVector3) -> {T} {{ {T}Scale(a, s.x, s.y, s.z) }}")
    w(f"public func {T}ScaleWithVector4(_ a: {T}, _ s: GLKVector4) -> {T} {{ {T}Scale(a, s.x, s.y, s.z) }}")
    for A in 'XYZ':
        on={'X':'1, 0, 0','Y':'0, 1, 0','Z':'0, 0, 1'}[A]
        w(f"public func {T}Make{A}Rotation(_ radians: Float) -> {T} {{ {T}MakeRotation(radians, {on}) }}")
        w(f"public func {T}Rotate{A}(_ a: {T}, _ radians: Float) -> {T} {{ {T}Rotate(a, radians, {on}) }}")
    I=T+'Identity'
    w(f"public func {T}MakeScale(_ x: Float, _ y: Float, _ z: Float) -> {T} {{ var a = {I}; a.m00 = x; a.m11 = y; a.m22 = z; return a }}")
    w(f'''public func {T}MakeRotation(_ radians: Float, _ x: Float, _ y: Float, _ z: Float) -> {T} {{
  let v = GLKVector3Normalize(GLKVector3(x: x, y: y, z: z)), c = cos(radians), t = 1 - c, s = sin(radians); var a = {I}
  a.m00 = c + t * v.x * v.x; a.m01 = t * v.x * v.y + v.z * s; a.m02 = t * v.x * v.z - v.y * s
  a.m10 = t * v.x * v.y - v.z * s; a.m11 = c + t * v.y * v.y; a.m12 = t * v.y * v.z + v.x * s
  a.m20 = t * v.x * v.z + v.y * s; a.m21 = t * v.y * v.z - v.x * s; a.m22 = c + t * v.z * v.z
  return a
}}
public func {T}MakeWithQuaternion(_ q: GLKQuaternion) -> {T} {{
  let l = GLKQuaternionLength(q), x = q.x / l, y = q.y / l, z = q.z / l, w = q.w / l; var a = {I}
  a.m00 = 1 - 2 * (y * y + z * z); a.m01 = 2 * (x * y + w * z); a.m02 = 2 * (x * z - w * y)
  a.m10 = 2 * (x * y - w * z); a.m11 = 1 - 2 * (x * x + z * z); a.m12 = 2 * (y * z + w * x)
  a.m20 = 2 * (x * z + w * y); a.m21 = 2 * (y * z - w * x); a.m22 = 1 - 2 * (x * x + y * y)
  return a
}}''')
w('''public func GLKMatrix4GetMatrix3(_ a: GLKMatrix4) -> GLKMatrix3 { GLKMatrix3 { a[$0, $1] } }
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
public func GLKMatrixStackRotateZ(_ s: GLKMatrixStack, _ radians: Float) { s.top = GLKMatrix4RotateZ(s.top, radians) }''')
import sys
open(sys.argv[1],'w').write('\n'.join(o)+'\n')
