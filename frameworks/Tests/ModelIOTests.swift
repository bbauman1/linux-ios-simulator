import Foundation
import ModelIO
import simd

/// A mesh's triangles and corners, read through its descriptor
struct Corners {
  var at: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], uv: [SIMD2<Float>] = [], triangles: [(Int, Int, Int)] = []
  init(_ m: MDLMesh) {
    func each<T>(_ name: String, _ format: MDLVertexFormat, _ body: (UnsafeRawPointer) -> T) -> [T] {
      guard let a = m.vertexAttributeData(forAttributeNamed: name, as: format) else { return [] }
      return (0..<m.vertexCount).map { body(UnsafeRawPointer(a.dataStart) + $0 * a.stride) }
    }
    func three(_ p: UnsafeRawPointer) -> SIMD3<Float> { SIMD3(p.loadUnaligned(as: Float.self), p.loadUnaligned(fromByteOffset: 4, as: Float.self), p.loadUnaligned(fromByteOffset: 8, as: Float.self)) }
    at = each(MDLVertexAttributePosition, .float3, three)
    normals = each(MDLVertexAttributeNormal, .float3, three)
    uv = each(MDLVertexAttributeTextureCoordinate, .float2) { SIMD2($0.loadUnaligned(as: Float.self), $0.loadUnaligned(fromByteOffset: 4, as: Float.self)) }
    for s in m.submeshes as! [MDLSubmesh] where s.geometryType == .triangles {
      let map = s.indexBuffer(asIndexType: .uInt32).map(), p = UnsafeRawPointer(map.bytes)
      let i = (0..<s.indexCount).map { Int(p.loadUnaligned(fromByteOffset: $0 * 4, as: UInt32.self)) }
      for k in stride(from: 0, to: i.count - 2, by: 3) { triangles.append((i[k], i[k + 1], i[k + 2])) }
    }
  }
  func side(_ t: (Int, Int, Int)) -> SIMD3<Float> { simd_cross(at[t.1] - at[t.0], at[t.2] - at[t.0]) }
  /// All triangles wind the way that their normals point.
  var agree: Bool { !triangles.isEmpty && triangles.allSatisfy { let n = side($0); return simd_length(n) < 1e-7 || simd_dot(n, normals[$0.0] + normals[$0.1] + normals[$0.2]) > 0 } }
  /// Six times the volume inside is the sum over a closed surface; it is negative when the triangles face in.
  var volume: Float { triangles.reduce(0) { $0 + simd_dot(at[$1.0], simd_cross(at[$1.1], at[$1.2])) } / 6 }
  var area: Float { triangles.reduce(0) { $0 + simd_length(side($1)) } / 2 }
  /// Spheres end with a row of zeros that nothing uses, as Apple's do.
  var unit: Bool { normals.allSatisfy { let l = simd_length($0); return l == 0 || abs(l - 1) < 1e-3 } }
}
func near(_ a: Float, _ b: Float, _ by: Float = 0.02) -> Bool { abs(a - b) <= abs(b) * by + 1e-5 }

@main struct Main {
  static func main() throws {
    let one = SIMD3<Float>(1, 1, 1)
    func shape(_ name: String, _ m: MDLMesh, volume: Float, box: SIMD3<Float>) {
      let c = Corners(m), b = m.boundingBox
      check(c.agree, "\(name): triangles wind the way the normals point")
      check(c.unit && c.uv.count == m.vertexCount, "\(name): normals of length 1, and texture coordinates")
      check(near(c.volume, volume, 0.03), "\(name): volume \(c.volume), expected \(volume)")
      check(simd_length(b.maxBounds - b.minBounds - box) < 0.03, "\(name): size \(b.maxBounds - b.minBounds)")
    }
    shape("box", MDLMesh(boxWithExtent: [1, 2, 3], segments: [2, 3, 1], inwardNormals: false, geometryType: .triangles, allocator: nil), volume: 6, box: [1, 2, 3])
    shape("box facing in", MDLMesh(boxWithExtent: one, segments: [1, 1, 1], inwardNormals: true, geometryType: .triangles, allocator: nil), volume: -1, box: one)
    shape("sphere", MDLMesh(sphereWithExtent: one, segments: [48, 48], inwardNormals: false, geometryType: .triangles, allocator: nil), volume: 4 * .pi / 3, box: one * 2)
    shape("cylinder", MDLMesh(cylinderWithExtent: [1, 2, 1], segments: [64, 2], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: nil), volume: 2 * .pi, box: [2, 2, 2])
    shape("cone", MDLMesh(coneWithExtent: [1, 3, 1], segments: [64, 2], inwardNormals: false, cap: true, geometryType: .triangles, allocator: nil), volume: .pi / 4, box: [1, 3, 1])
    let ball = MDLMesh(icosahedronWithExtent: one, inwardNormals: false, geometryType: .triangles, allocator: nil)
    shape("icosahedron", ball, volume: 2.536, box: ball.boundingBox.maxBounds - ball.boundingBox.minBounds)
    check(Corners(ball).triangles.count == 20, "an icosahedron has 20 sides")
    let plane = MDLMesh(planeWithExtent: [2, 0, 4], segments: [1, 1], geometryType: .triangles, allocator: nil), flat = Corners(plane)
    check(near(flat.area, 8) && flat.agree && flat.normals.allSatisfy { $0 == [0, 1, 0] }, "a plane without height faces up: \(flat.area) \(flat.normals.first ?? .zero)")

    // Another layout of the same corners
    let d = MDLVertexDescriptor()
    d.attributes[0] = MDLVertexAttribute(name: MDLVertexAttributePosition, format: .float3, offset: 0, bufferIndex: 0)
    d.attributes[1] = MDLVertexAttribute(name: MDLVertexAttributeNormal, format: .float3, offset: 0, bufferIndex: 1)
    d.layouts[0] = MDLVertexBufferLayout(stride: 16); d.layouts[1] = MDLVertexBufferLayout(stride: 12)
    let box = MDLMesh(boxWithExtent: one, segments: [1, 1, 1], inwardNormals: false, geometryType: .triangles, allocator: nil), before = Corners(box)
    box.vertexDescriptor = d
    let after = Corners(box)
    check(before.at == after.at && before.normals == after.normals && box.vertexBuffers.count == 2, "a new vertex descriptor keeps the corners")
    check(box.vertexBuffers[0].length >= 16 * box.vertexCount, "and uses its strides")

    // Files
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("modelio-\(ProcessInfo.processInfo.processIdentifier)")
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); defer { try? FileManager.default.removeItem(at: folder) }
    try """
    newmtl red
    Kd 1 0 0
    Ns 20
    newmtl blue
    Kd 0 0 1
    map_Kd blue.png
    """.write(to: folder.appendingPathComponent("two.mtl"), atomically: true, encoding: .utf8)
    try """
    mtllib two.mtl
    o thing
    v 0 0 0
    v 1 0 0
    v 1 1 0
    v 0 1 0
    v 2 0 0
    vt 0 0
    vt 1 0
    vt 1 1
    vt 0 1
    usemtl red
    f 1/1 2/2 3/3 4/4
    usemtl blue
    f -4/1 -1/2 -3/3
    """.write(to: folder.appendingPathComponent("two.obj"), atomically: true, encoding: .utf8)
    let asset = MDLAsset(url: folder.appendingPathComponent("two.obj")), mesh = (asset.childObjects(of: MDLMesh.self) as? [MDLMesh])?.first
    check(asset.count == 1 && mesh != nil, "an OBJ file gives a mesh")
    if let mesh {
      let c = Corners(mesh), subs = mesh.submeshes as! [MDLSubmesh]
      check(near(c.area, 1.5) && c.triangles.count == 3, "a square becomes two triangles: \(c.triangles.count), area \(c.area)")
      check(subs.count == 2 && subs.map { $0.material?.name ?? "" } == ["red", "blue"], "one part for each material")
      check(subs[0].material?.property(with: .baseColor)?.float3Value == [1, 0, 0], "the material's color")
      check(subs[1].material?.property(with: .baseColor)?.urlValue?.lastPathComponent == "blue.png", "the material's picture")
      mesh.addNormals(withAttributeNamed: MDLVertexAttributeNormal, creaseThreshold: 0)
      check(Corners(mesh).normals.allSatisfy { simd_length($0 - [0, 0, 1]) < 1e-4 }, "worked out normals")
    }
    let out = MDLAsset(); out.add(box)
    for kind in ["obj", "stl"] {
      let url = folder.appendingPathComponent("box." + kind); try out.export(to: url)
      let back = (MDLAsset(url: url).childObjects(of: MDLMesh.self) as! [MDLMesh]).first.map(Corners.init)
      check(back.map { near($0.volume, 1) && $0.triangles.count == 12 } ?? false, "a box comes back from its \(kind) file")
    }
    try "ply\nformat ascii 1.0\nelement vertex 3\nproperty float x\nproperty float y\nproperty float z\nelement face 1\nproperty list uchar int vertex_indices\nend_header\n0 0 0\n2 0 0\n0 2 0\n3 0 1 2\n".write(to: folder.appendingPathComponent("a.ply"), atomically: true, encoding: .utf8)
    check((MDLAsset(url: folder.appendingPathComponent("a.ply")).childObjects(of: MDLMesh.self) as! [MDLMesh]).first.map { near(Corners($0).area, 2) } ?? false, "a PLY file")

    // Places
    let t = MDLTransform(); t.translation = [1, 2, 3]; t.scale = [2, 2, 2]
    check(t.matrix * SIMD4<Float>(1, 1, 1, 1) == [3, 4, 5, 1], "scales, then moves")
    let parent = MDLObject(), child = MDLObject(); parent.name = "a"; child.name = "b"; parent.addChild(child); parent.transform = t; child.transform = t
    check(MDLTransform.globalTransform(with: child, atTime: 0) * SIMD4<Float>(0, 0, 0, 1) == [3, 6, 9, 1], "a child's place includes its parent's")
    check(child.path == "/a/b" && parent.atPath("/a/b") === child, "paths")
    // Skies: numbers from Apple's simulator, on the sides +x, up, down and -z. The halo around the sun is a little softer in ours
    let sky = MDLSkyCubeTexture(name: nil, channelEncoding: .float16, textureDimensions: [32, 32], turbidity: 0.5, sunElevation: 0.7, upperAtmosphereScattering: 0.4, groundAlbedo: 0.3), light = sky.texelDataWithTopLeftOrigin()!
    func seen(_ side: Int, _ x: Int, _ y: Int) -> SIMD3<Float> { SIMD3((0..<3).map { c in Float(Float16(bitPattern: light.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: ((side * 32 + y) * 32 + x) * 8 + c * 2, as: UInt16.self) })) }) }
    check(sky.dimensions == [32, 192] && sky.rowStride == 256 && sky.isCube && light.count == 49152, "a sky's size")
    for (side, y, apple) in [(0, 2, SIMD3<Float>(0.02339, 0.2321, 0.5488)), (0, 14, [0.2161, 0.5386, 0.7871]), (2, 14, [0.02507, 0.1669, 0.4436]), (3, 14, [0.3679, 0.6113, 0.5317]), (5, 6, [0.323, 0.5107, 0.7168])] {
      let ours = seen(side, 14, y); check(simd_reduce_max(abs(ours - apple)) < (side == 5 ? 0.08 : 0.06), "the sky at \(side), \(y): \(ours), Apple's \(apple)")
    }
    sky.sunAzimuth = .pi / 2; sky.update(); check(sky.texelDataWithTopLeftOrigin()! != light, "the sun moves")

    finish("ModelIO")
  }
}
