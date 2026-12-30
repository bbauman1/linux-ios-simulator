import Foundation

// Meshes in simple shapes. Spheres, cylinders and capsules take their radii, boxes, cones and planes their whole sizes. The order of points and triangles, the normals and the places in a picture are those of Apple's simulator, oddities included: apps index into these.

private typealias V = SIMD3<Float>
private struct Shape {
  var p: [SIMD4<Float>] = [], n: [SIMD4<Float>] = [], uv: [SIMD4<Float>] = [], quads: [UInt32] = [], triangles: [UInt32] = [], lines: [UInt32] = []
  var next: UInt32 { UInt32(p.count) }
  mutating func add(_ at: V, _ normal: V, _ u: Float, _ v: Float) { p.append(SIMD4(at, 1)); n.append(SIMD4(normal, 1)); uv.append(SIMD4(u, v, 0, 1)) }
  mutating func grid(_ w: Int, _ rows: Int, _ point: (Float, Float) -> (V, V, Float, Float)) { for y in 0...rows { for x in 0...w { let a = point(Float(x) / Float(w), Float(y)); add(a.0, a.1, a.2, a.3) } } }
  /// Quads between rows of w + 1 points: the corners are the point itself, the next one, the one below it, and the one below. `cut` picks the corners of the two triangles, `quad` those of the whole.
  mutating func sheet(_ first: UInt32, _ w: Int, _ rows: Int, _ cut: [Int], _ quad: [Int] = []) {
    let row = UInt32(w + 1)
    for y in 0..<UInt32(rows) { for x in 0..<UInt32(w) { let i = first + y * row + x, q = [i, i + 1, i + row + 1, i + row]; triangles += cut.map { q[$0] }; quads += quad.map { q[$0] }; around(q) } }
  }
  private mutating func around(_ q: [UInt32]) { for k in q.indices { lines += [q[k], q[(k + 1) % q.count]] } }
  /// Rings that are closed twice: the last point lies on the first, and there is one more quad between the two.
  mutating func tube(_ first: UInt32, _ w: Int, _ rows: Int) {
    let row = UInt32(w + 1)
    for y in 0..<UInt32(rows) { for x in 0...UInt32(w) { let i = first + y * row, a = i + x, b = i + (x + 1) % row; around([a, b, b + row, a + row]); triangles += [a, a + row, b + row]; triangles += [b, a, b + row] } }
  }
  mutating func fan(_ center: UInt32, _ first: UInt32, _ w: Int, up: Bool, closed: Bool = true) {
    let row = UInt32(w + 1); for x in 0..<(closed ? row : row - 1) { let a = first + x, b = first + (x + 1) % row; triangles += up ? [center, b, a] : [center, a, b]; lines += [center, a, a, b] }
  }
}
extension MDLMesh {
  private convenience init(_ s: Shape, _ inward: Bool, _ g: MDLGeometryType, _ a: (any MDLMeshBufferAllocator)?) {
    var list = s.triangles, kind = MDLGeometryType.triangles; if g == .quads, !s.quads.isEmpty { list = s.quads; kind = .quads }
    if g == .lines {
      kind = .lines
      if s.lines.isEmpty { list = list.indices.flatMap { [list[$0], list[$0 % 3 == 2 ? $0 - 2 : $0 + 1]] } } else { list = s.lines }
    }
    if g == .points { kind = .points; list = (0..<s.next).map { $0 } }
    self.init("", [(MDLVertexAttributePosition, .float3, s.p), (MDLVertexAttributeNormal, .float3, inward ? s.n.map { SIMD4(-$0.x, -$0.y, -$0.z, 1) } : s.n), (MDLVertexAttributeTextureCoordinate, .float2, s.uv)], [("", list, nil)], kind, a)
  }
  private static func unit(_ v: V, or other: V = V(0, 1, 0)) -> V { let l = (v * v).sum(); return l > 0 ? v / l.squareRoot() : other }
  /// From the top to the bottom, starting at x
  private static func ball(_ r: V, _ w: Int, _ h: Int, rows: Int) -> Shape {
    var s = Shape(); let least = r.x == 0 || r.y == 0 || r.z == 0
    s.grid(w, rows) { u, y in
      let v = y / Float(h), a = u * 2 * .pi, b = v * .pi, across = y == 0 || Int(y) == h ? 0 : sin(b), d = V(across * cos(a), cos(b), across * sin(a))
      return (d * r, least ? d : unit(d / r), u, v)
    }
    return s
  }
  public convenience init(boxWithExtent e: SIMD3<Float>, segments: SIMD3<UInt32>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let n = (0..<3).map { max(1, Int(segments[$0])) }
    // Which way a side looks, and which ways its picture goes, right and down
    let sides: [(V, V, V)] = [([1, 0, 0], [0, 0, -1], [0, -1, 0]), ([-1, 0, 0], [0, 0, 1], [0, -1, 0]), ([0, 1, 0], [1, 0, 0], [0, 0, 1]), ([0, -1, 0], [1, 0, 0], [0, 0, -1]), ([0, 0, 1], [1, 0, 0], [0, -1, 0]), ([0, 0, -1], [-1, 0, 0], [0, -1, 0])]
    for (out, right, down) in sides {
      let w = n[(0..<3).first { right[$0] != 0 }!], h = n[(0..<3).first { down[$0] != 0 }!], first = s.next
      s.grid(w, h) { u, y in let v = y / Float(h); return ((out / 2 + right * (u - 0.5) + down * (v - 0.5)) * e, out, u, v) }
      s.sheet(first, w, h, inwardNormals ? [0, 1, 2, 0, 2, 3] : [0, 2, 1, 0, 3, 2], inwardNormals ? [0, 1, 2, 3] : [0, 3, 2, 1])
      let row = UInt32(w + 1); s.lines.removeLast(8 * w * h)  // each line once: across a row, then down from it
      for y in 0...UInt32(h) { let i = first + y * row; for x in 0..<UInt32(w) { s.lines += [i + x, i + x + 1] }; if y < h { for x in 0..<row { s.lines += [i + x, i + x + row] } } }
    }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(sphereWithExtent r: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    let w = max(3, Int(segments.x)), h = max(2, Int(segments.y)); var s = Self.ball(r, w, h, rows: h); s.sheet(0, w, h, [0, 2, 3, 0, 1, 2])
    for _ in 0...w { s.add(V(), V(), 0, 0) }  // a row that no triangle uses
    self.init(s, inwardNormals, geometryType, allocator)
  }
  /// Half of a sphere's rows are drawn, and never a cap.
  public convenience init(hemisphereWithExtent r: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    let w = max(3, Int(segments.x)), h = max(2, Int(segments.y)); var s = Self.ball(r, w, h, rows: h + h % 2); s.sheet(0, w, h / 2, [0, 2, 3, 0, 1, 2])
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(cylinderWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, topCap: Bool, bottomCap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(3, Int(segments.x)), h = max(1, Int(segments.y)), y = e.y / 2
    func ring(_ u: Float) -> V { let a = u * 2 * .pi; return V(-sin(a), 0, cos(a)) }
    func cap(_ side: Float) { s.grid(w, 0) { u, _ in let d = ring(u); return (d * e + V(0, side * y, 0), V(0, side, 0), 0.5 - d.x / 2, (side > 0 ? 1 : 5) / 6 - side * d.z / 6) } }
    if bottomCap { cap(-1) }; let sides = s.next
    s.grid(w, h) { u, row in let d = ring(u) * e, t = row / Float(h); return (d + V(0, (t - 0.5) * e.y, 0), Self.unit(d), u, (2 - t) / 3) }
    let top = s.next; if topCap { cap(1) }
    if bottomCap { let c = s.next; s.add(V(0, -y, 0), V(0, -1, 0), 0.5, 5 / 6); s.fan(c, 0, w, up: false) }
    s.tube(sides, w, h)
    if topCap { let c = s.next; s.add(V(0, y, 0), V(0, 1, 0), 0.5, 1 / 6); s.fan(c, top, w, up: true) }
    self.init(s, inwardNormals, geometryType, allocator)
  }
  /// The extent is the whole width here, not the radius. The cap is always there.
  public convenience init(coneWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, inwardNormals: Bool, cap: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(3, Int(segments.x)), h = max(1, Int(segments.y)), sides = UInt32(w + 1), n = Float(h)
    func ring(_ u: Float) -> V { let a = u * 2 * .pi; return V(-sin(a), 0, cos(a)) }
    s.grid(w, 0) { u, _ in let d = ring(u); return (d * e / 2 - V(0, e.y / 2, 0), V(0, -1, 0), 0.5 + d.x / 2, 5 / 6 - d.z / 6) }
    s.grid(w, h) { u, row in let d = ring(u), t = row / n, at = d * e / 2 * (1 - t); return (at + V(0, (t - 0.5) * e.y, 0), Self.unit(at - V(0, e.x / e.y / 4, 0)), (1 + d.z) / 4, 2 / 3 - row * 3 / Float(w)) }
    let c = s.next; s.add(V(0, -e.y / 2, 0), V(0, -1, 0), 0.5, 5 / 6); s.fan(c, 0, w, up: false, closed: false); s.sheet(sides, w, h, [0, 3, 2, 0, 2, 1]);
    self.init(s, inwardNormals, geometryType, allocator)
  }
  public convenience init(capsuleWithExtent e: SIMD3<Float>, cylinderSegments c: SIMD2<UInt32>, hemisphereSegments h: Int32, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    // The height is the whole one, ends included. What isn't higher than wide becomes a ball.
    if e.y <= e.x + e.z { self.init(sphereWithExtent: V(e.x, e.y / 2, e.z), segments: [c.x, UInt32(max(2, h))], inwardNormals: inwardNormals, geometryType: geometryType, allocator: allocator); return }
    var s = Shape(); let r = (e.x + e.z) / 2, body = e.y - 2 * r, half = max(1, Int(h)), rows = max(1, Int(c.y)), all = 2 * (half - 1) + rows, w = max(3, Int(c.x))
    s.grid(w, all) { u, row in
      let i = Int(row) + 1, a = u * 2 * .pi
      let b = i <= half ? (Float(i) / Float(half) - 1) * .pi / 2 : i < half + rows ? 0 : Float(i - half - rows) / Float(half) * .pi / 2, y = i <= half ? -body / 2 : i < half + rows ? (Float(i - half) / Float(rows) - 0.5) * body : body / 2
      let n = V(-cos(b) * sin(a), sin(b), cos(b) * cos(a)), at = V(n.x * e.x, n.y * r + y, n.z * e.z); return (at, n, u, 0.5 - at.y / e.y)
    }
    let ends = s.next; s.add(V(0, -e.y / 2, 0), V(0, -1, 0), 0.5, 1); s.add(V(0, e.y / 2, 0), V(0, 1, 0), 0.5, 0)
    s.fan(ends, 0, w, up: false); s.tube(0, w, all); s.fan(ends + 1, ends - UInt32(w + 1), w, up: true)
    self.init(s, inwardNormals, geometryType, allocator)
  }
  /// It lies across the axis with no size. With three sizes it faces x.
  public convenience init(planeWithExtent e: SIMD3<Float>, segments: SIMD2<UInt32>, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let w = max(1, Int(segments.x)), h = max(1, Int(segments.y)), rows = Float(h)
    if e.z == 0 { s.grid(w, h) { u, y in (V((u - 0.5) * e.x, (y / rows - 0.5) * e.y, 0), V(0, 0, -1), u, y / rows) } }
    else if e.y == 0 { s.grid(w, h) { u, y in (V((u - 0.5) * e.x, 0, (y / rows - 0.5) * e.z), V(0, 1, 0), u, y / rows) } }
    else { s.grid(w, h) { u, y in (V(0, (u - 0.5) * e.y, (y / rows - 0.5) * e.z), V(-1, 0, 0), u, y / rows) } }
    s.sheet(0, w, h, [1, 0, 3, 1, 3, 2], [0, 3, 2, 1]); s.lines = []
    let row = UInt32(w + 1), last = UInt32(h) * row
    for y in 0..<UInt32(h) { for x in 0..<UInt32(w) { let i = y * row + x; s.lines += [i + 1, i, i, i + row] } }
    for x in 0..<UInt32(w) { s.lines += [last + x, last + x + 1] }; for y in 0..<UInt32(h) { s.lines += [y * row + UInt32(w), (y + 1) * row + UInt32(w)] }
    self.init(s, false, geometryType, allocator)
  }
  public convenience init(icosahedronWithExtent r: SIMD3<Float>, inwardNormals: Bool, geometryType: MDLGeometryType, allocator: (any MDLMeshBufferAllocator)?) {
    var s = Shape(); let y = Float(0.2).squareRoot(), out = 2 * y
    for i in 0..<10 {
      let upper = i < 5, turn = (upper ? 36 : 0) + 72 * i, a = Float((turn % 360 > 180 ? turn % 360 - 360 : turn % 360)) * .pi / 180, n = V(out * cos(a), upper ? y : -y, out * sin(a))
      s.add(n * r, n, 0.5 + (a < 0 ? -0.5 : 0.5) * cos(a / 2), (n.y + 1) / 2)
    }
    s.add(V(0, r.y, 0), V(0, 1, 0), 0.5, 1); s.add(V(0, -r.y, 0), V(0, -1, 0), 0.5, 0)
    for i in 0..<UInt32(5) { s.triangles += [10, (i + 1) % 5, i] }
    for i in 0..<UInt32(5) { let k = (i + 1) % 5; s.triangles += [i, 5 + k, 5 + i, k, 5 + k, i] }
    for i in 0..<UInt32(5) { s.triangles += [11, 5 + i, 5 + (i + 1) % 5] }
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
