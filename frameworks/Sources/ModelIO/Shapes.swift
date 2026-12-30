import Foundation

// Meshes in simple shapes. Spheres, cylinders, cones and capsules take their radii, boxes and planes their whole sizes.

private typealias V = SIMD3<Float>
private struct Shape {
  var p: [SIMD4<Float>] = [], n: [SIMD4<Float>] = [], uv: [SIMD4<Float>] = [], quads: [UInt32] = [], triangles: [UInt32] = []
  mutating func add(_ at: V, _ normal: V, _ u: Float, _ v: Float) { p.append(SIMD4(at, 1)); n.append(SIMD4(normal, 1)); uv.append(SIMD4(u, v, 0, 1)) }
  /// A grid of points, with its sides going around counterclockwise as seen from outside
  mutating func grid(_ w: Int, _ h: Int, _ point: (Float, Float) -> (V, V)) {
    let first = UInt32(p.count), row = UInt32(w + 1)
    for y in 0...h { for x in 0...w { let u = Float(x) / Float(w), v = Float(y) / Float(h), (a, b) = point(u, v); add(a, b, u, v) } }
    for y in 0..<UInt32(h) { for x in 0..<UInt32(w) { let i = first + y * row + x; quads += [i, i + 1, i + row + 1, i + row] } }
  }
  mutating func disc(_ w: Int, _ y: Float, _ r: SIMD2<Float>, up: Bool) {
    let c = UInt32(p.count), n = V(0, up ? 1 : -1, 0); add(V(0, y, 0), n, 0.5, 0.5)
    for x in 0...w { let a = Float(x) / Float(w) * 2 * .pi; add(V(r.x * sin(a), y, r.y * cos(a)), n, 0.5 + sin(a) / 2, 0.5 + (up ? -1 : 1) * cos(a) / 2) }
    for x in 0..<UInt32(w) { triangles += up ? [c, c + x + 1, c + x + 2] : [c, c + x + 2, c + x + 1] }
  }
}
extension MDLMesh {
  private convenience init(_ s: Shape, _ inward: Bool, _ g: MDLGeometryType, _ a: (any MDLMeshBufferAllocator)?) {
    var s = s; s.face()
    var list: [UInt32], kind = MDLGeometryType.triangles
    if g == .quads, s.triangles.isEmpty { list = s.quads; kind = .quads } else {
      list = []
      for i in stride(from: 0, to: s.quads.count, by: 4) { let q = s.quads; list += [q[i], q[i + 1], q[i + 2]]; list += [q[i], q[i + 2], q[i + 3]] }
      list += s.triangles
      // Not the flat ones, at poles
      var full: [UInt32] = []
      for i in stride(from: 0, to: list.count, by: 3) { let (a, b, c) = (list[i], list[i + 1], list[i + 2]), (x, y, z) = (s.p[Int(a)], s.p[Int(b)], s.p[Int(c)]); if x != y, y != z, x != z { full += [a, b, c] } }
      list = full
    }
    if inward { list.reverse() }
    if g == .lines { let n = kind == .quads ? 4 : 3; var out: [UInt32] = []; for f in stride(from: 0, to: list.count, by: n) { for k in 0..<n { out.append(list[f + k]); out.append(list[f + (k + 1) % n]) } }; list = out; kind = .lines }
    if g == .points { kind = .points; list = (0..<UInt32(s.p.count)).map { $0 } }
    self.init("", [(MDLVertexAttributePosition, .float3, s.p), (MDLVertexAttributeNormal, .float3, inward ? s.n.map { SIMD4(-$0.x, -$0.y, -$0.z, 1) } : s.n), (MDLVertexAttributeTextureCoordinate, .float2, s.uv)], [("", list, nil)], kind, a)
  }
  private static func round(_ r: V, _ w: Int, _ h: Int, half: Bool) -> Shape {
    var s = Shape(); let least = r.x == 0 || r.y == 0 || r.z == 0
    s.grid(max(3, w), max(2, h)) { u, v in
      let a = u * 2 * .pi, b = (half ? 1 - v : 1 - 2 * v) * .pi / 2, d = V(cos(b) * sin(a), sin(b), cos(b) * cos(a)), n = least ? d : simd_normalize(d / r)
      return (d * r, n)
    }
    return s
  }
  public convenience init(boxWithExtent e: SIMD3<Float>, segments: SIMD3<UInt32>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape()
    for axis in 0..<3 { for side: Float in [1, -1] {
      let i = axis == 0 ? 2 : 0, j = axis == 1 ? 2 : 1, turned = (axis == 2) == (side > 0)
      s.grid(max(1, Int(segments[i])), max(1, Int(segments[j]))) { u, v in
        var p = V(), n = V(); p[axis] = side * e[axis] / 2; n[axis] = side; p[i] = (turned ? u - 0.5 : 0.5 - u) * e[i]; p[j] = (axis == 1 ? (side > 0) == turned ? 0.5 - v : v - 0.5 : v - 0.5) * e[j]
        return (p, n)
      }
    } }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(sphereWithExtent r: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) { self.init(Self.round(r, Int(segments.x), Int(segments.y), half: false), inwardNormals, geometryType, allocator) }
  public convenience init(hemisphereWithExtent r: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Self.round(r, Int(segments.x), Int(segments.y), half: true); if cap { s.disc(max(3, Int(segments.x)), 0, [r.x, r.z], up: false) }; self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(cylinderWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, topCap: Bool, bottomCap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(3, Int(segments.x))
    s.grid(w, max(1, Int(segments.y))) { u, v in let a = u * 2 * .pi; return (V(e.x * sin(a), (v - 0.5) * e.y, e.z * cos(a)), simd_normalize(V(sin(a) * e.z, 0, cos(a) * e.x))) }
    if topCap { s.disc(w, e.y / 2, [e.x, e.z], up: true) }; if bottomCap { s.disc(w, -e.y / 2, [e.x, e.z], up: false) }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(coneWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(3, Int(segments.x)), slope = (e.x + e.z) / 4  // the extent is the whole width here, not the radius
    s.grid(w, max(1, Int(segments.y))) { u, v in let a = u * 2 * .pi, k = (1 - v) / 2; return (V(e.x * k * sin(a), (v - 0.5) * e.y, e.z * k * cos(a)), simd_normalize(V(sin(a) * e.y, slope, cos(a) * e.y))) }
    if cap { s.disc(w, -e.y / 2, [e.x / 2, e.z / 2], up: false) }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(capsuleWithExtent e: SIMD3<Float>, cylinderSegments c: SIMD2<UInt32>, hemisphereSegments h: Int32, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    // The height is the whole one, ends included.
    var s = Shape(); let r = min((e.x + e.z) / 2, e.y / 2), body = e.y - 2 * r, half = max(1, Int(h)), rows = max(1, Int(c.y)), all = 2 * half + rows
    s.grid(max(3, Int(c.x)), all) { u, v in
      let i = Int((v * Float(all)).rounded()), a = u * 2 * .pi
      let b = i <= half ? (Float(i) / Float(half) - 1) * .pi / 2 : i < half + rows ? 0 : Float(i - half - rows) / Float(half) * .pi / 2, y = i <= half ? -body / 2 : i < half + rows ? (Float(i - half) / Float(rows) - 0.5) * body : body / 2
      let n = V(cos(b) * sin(a), sin(b), cos(b) * cos(a)); return (V(n.x * e.x, n.y * r + y, n.z * e.z), n)
    }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  /// It lies across the axis with no size. With three sizes it faces x.
  public convenience init(planeWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(1, Int(segments.x)), h = max(1, Int(segments.y))
    if e.z == 0 { s.grid(w, h) { u, v in (V((u - 0.5) * e.x, (v - 0.5) * e.y, 0), V(0, 0, 1)) } }
    else if e.y == 0 { s.grid(w, h) { u, v in (V((u - 0.5) * e.x, 0, (0.5 - v) * e.z), V(0, 1, 0)) } }
    else { s.grid(w, h) { u, v in (V(0, (v - 0.5) * e.y, (0.5 - u) * e.z), V(1, 0, 0)) } }
    self.init(s, false, geometryType, allocator)
  }
  public convenience init(icosahedronWithExtent r: SIMD3<Float>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let t: Float = 1.618034
    let c: [V] = [[-1, t, 0], [1, t, 0], [-1, -t, 0], [1, -t, 0], [0, -1, t], [0, 1, t], [0, -1, -t], [0, 1, -t], [t, 0, -1], [t, 0, 1], [-t, 0, -1], [-t, 0, 1]]
    for v in c { let n = simd_normalize(v); s.add(n * r, n, atan2(n.x, n.z) / (2 * .pi) + 0.5, asin(n.y) / .pi + 0.5) }
    s.triangles = [0, 11, 5, 0, 5, 1, 0, 1, 7, 0, 7, 10, 0, 10, 11, 1, 5, 9, 5, 11, 4, 11, 10, 2, 10, 7, 6, 7, 1, 8, 3, 9, 4, 3, 4, 2, 3, 2, 6, 3, 6, 8, 3, 8, 9, 4, 9, 5, 2, 4, 11, 6, 2, 10, 8, 6, 7, 9, 8, 1]
    self.init(s, inwardNormals, geometryType, allocator)
  }
  // Older names. They return MDLMesh, as a class method can't make a subclass here.
  public class func newBox(withDimensions d: SIMD3<Float>, segments: SIMD3<UInt32>, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(boxWithExtent: d, segments: segments, inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator) }
  public class func newEllipsoid(withRadii r: SIMD3<Float>, radialSegments w: Int, verticalSegments h: Int, geometryType: MDLGeometryType, inwardNormals: Bool, hemisphere: Bool, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh {
    hemisphere ? MDLMesh(hemisphereWithExtent: r, segments: [UInt32(w), UInt32(h)], inwardNormals: inwardNormals, cap: false, geometryType: geometryType, allocator: allocator) : MDLMesh(sphereWithExtent: r, segments: [UInt32(w), UInt32(h)], inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator)
  }
  public class func newCylinder(withHeight h: Float, radii r: SIMD2<Float>, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(cylinderWithExtent: [r.x, h, r.y], segments: [UInt32(radialSegments), UInt32(verticalSegments)], inwardNormals: inwardNormals, topCap: true, bottomCap: true, geometryType: geometryType, allocator: allocator) }
  public class func newEllipticalCone(withHeight h: Float, radii r: SIMD2<Float>, radialSegments: Int, verticalSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(coneWithExtent: [r.x, h, r.y], segments: [UInt32(radialSegments), UInt32(verticalSegments)], inwardNormals: inwardNormals, cap: true, geometryType: geometryType, allocator: allocator) }
  public class func newPlane(withDimensions d: SIMD2<Float>, segments: SIMD2<UInt32>, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(planeWithExtent: [d.x, 0, d.y], segments: segments, geometryType: geometryType, allocator: allocator) }
  public class func newCapsule(withHeight h: Float, radii r: SIMD2<Float>, radialSegments: Int, verticalSegments: Int, hemisphereSegments: Int, geometryType: MDLGeometryType, inwardNormals: Bool, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(capsuleWithExtent: [r.x, h, r.y], cylinderSegments: [UInt32(radialSegments), UInt32(verticalSegments)], hemisphereSegments: Int32(hemisphereSegments), inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator) }
  public class func newIcosahedron(withRadius r: Float, inwardNormals: Bool, geometryType: MDLGeometryType = .triangles, allocator: (any MDLMeshBufferAllocator)?) -> MDLMesh { MDLMesh(icosahedronWithExtent: SIMD3(repeating: r), inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator) }
  /// Each triangle in four, as often as asked. Corners stay where they are.
  public class func newSubdividedMesh(_ mesh: MDLMesh, submeshIndex: Int, subdivisionLevels: Int) -> MDLMesh? {
    guard submeshIndex < mesh.parts.count, var list = mesh.parts[submeshIndex].triangles else { return nil }
    var all = mesh.vertexDescriptor.used.map { ($0.name, $0.format, mesh.values($0.name) ?? []) }
    for _ in 0..<subdivisionLevels {
      var middle: [UInt64: UInt32] = [:], next: [UInt32] = []
      func between(_ a: UInt32, _ b: UInt32) -> UInt32 {
        let key = UInt64(min(a, b)) << 32 | UInt64(max(a, b)); if let m = middle[key] { return m }
        for i in all.indices { all[i].2.append((all[i].2[Int(a)] + all[i].2[Int(b)]) / 2) }
        middle[key] = UInt32(all[0].2.count - 1); return middle[key]!
      }
      for f in stride(from: 0, to: list.count - 2, by: 3) { let (a, b, c) = (list[f], list[f + 1], list[f + 2]), (x, y, z) = (between(a, b), between(b, c), between(c, a)); next += [a, x, z, x, b, y, z, y, c, x, y, z] }
      list = next
    }
    return MDLMesh(mesh.name, all, [(mesh.parts[submeshIndex].name, list, mesh.parts[submeshIndex].material)], .triangles, mesh.allocator)
  }
}
private extension Shape {
  /// Turns quads that look away from their normal
  mutating func face() {
    for q in stride(from: 0, to: quads.count, by: 4) {
      func at(_ k: Int) -> V { let v = p[Int(quads[q + k])]; return V(v.x, v.y, v.z) }
      let m = (0..<4).reduce(V()) { let v = n[Int(quads[q + $1])]; return $0 + V(v.x, v.y, v.z) }
      if simd_dot(simd_cross(at(2) - at(0), at(3) - at(1)), m) < 0 { quads.swapAt(q + 1, q + 3) }
    }
  }
}
