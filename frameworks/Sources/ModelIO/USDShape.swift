import Foundation
import simd

// What a stage's things look like: places, meshes, materials, bones.

extension simd_float4x4 {
  /// USD writes points before the matrix, so its rows are the columns here.
  init?(usd f: [Float]) { guard f.count >= 16 else { return nil }; self.init(SIMD4(f[0], f[1], f[2], f[3]), SIMD4(f[4], f[5], f[6], f[7]), SIMD4(f[8], f[9], f[10], f[11]), SIMD4(f[12], f[13], f[14], f[15])) }
}
private func xyz(_ f: [Float]) -> SIMD3<Float>? { f.count >= 3 ? SIMD3(f[0], f[1], f[2]) : nil }

extension _USDPrim {
  private var steps: [(name: String, kind: Substring, back: Bool)] {
    (self["xformOpOrder"]?.words ?? []).compactMap { w in
      let back = w.hasPrefix("!invert!"), name = back ? String(w.dropFirst(8)) : w, parts = name.split(separator: ":"); return parts.count > 1 && parts[0] == "xformOp" ? (name, parts[1], back) : nil
    }
  }
  /// The thing stands in the world, not in its parent.
  public var standsAlone: Bool { self["xformOpOrder"]?.words.contains("!resetXformStack!") ?? false }
  /// When its place changes
  public var moves: [Double] { Array(Set(steps.flatMap { properties[$0.name]?.samples?.map(\.time) ?? [] })).sorted() }
  /// Turns given as angles don't go the straight way between two times.
  public var turnsByAngles: Bool { steps.contains { $0.kind.hasPrefix("rotate") && properties[$0.name]?.samples != nil } }
  public func transform(at time: Double? = nil) -> simd_float4x4 { time.map { places(at: [$0])[0] } ?? place { $0.value } }
  public func places(at times: [Double]) -> [simd_float4x4] { let tracks = steps.filter { properties[$0.name] != nil }.map { properties[$0.name]!.track }; var i = 0; return times.map { time in i = 0; return place { p in defer { i += 1 }; return tracks[i].map { $0.value(at: time) } ?? p.value } } }
  private func place(_ value: (_USDProperty) -> _USDValue?) -> simd_float4x4 {
    var all = matrix_identity_float4x4
    for (name, kind, back) in steps where properties[name] != nil {
      guard let f = value(properties[name]!)?.floats, !f.isEmpty else { continue }; var m = matrix_identity_float4x4
      func turn(_ axis: Character, _ degrees: Float) -> simd_float4x4 { simd_float4x4(simd_quatf(angle: degrees * .pi / 180, axis: axis == "X" ? [1, 0, 0] : axis == "Y" ? [0, 1, 0] : [0, 0, 1])) }
      switch kind {
      case "translate": if let v = xyz(f) { m.columns.3 = SIMD4(v, 1) }
      case "scale": if let v = xyz(f) { m = simd_float4x4(diagonal: SIMD4(v, 1)) }
      case "orient": if f.count >= 4 { let q = SIMD4(f[0], f[1], f[2], f[3]), l = simd_length(q); if l > 0 { m = simd_float4x4(simd_quatf(vector: q / l)) } }
      case "transform": if let t = simd_float4x4(usd: f) { m = t }
      case "rotateX", "rotateY", "rotateZ": m = turn(kind.last!, f[0])
      default: if kind.hasPrefix("rotate"), kind.count == 9, let v = xyz(f) { for axis in kind.suffix(3) { m = turn(axis, axis == "X" ? v.x : axis == "Y" ? v.y : v.z) * m } }
      }
      all = all * (back ? m.inverse : m)
    }
    return all
  }
}

/// A mesh with one entry for each corner that differs
public struct _USDMesh {
  public struct Part { public var name: String, indices: [UInt32], material: String? }
  public var points: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], places: [SIMD2<Float>]?, morePlaces: [SIMD2<Float>]?, colors: [SIMD4<Float>]?, parts: [Part] = [], isDoubleSided = false, hasOwnNormals = false
  /// Which of the file's points each entry was
  public var origins: [Int32] = []
}
public struct _USDMaterial {
  public struct Picture { public var url: URL, channel = "rgb", wrapS = "repeat", wrapT = "repeat", scale = SIMD4<Float>.one, bias = SIMD4<Float>.zero, size = SIMD2<Float>.one, turn: Float = 0, offset = SIMD2<Float>.zero, isRaw = false }
  public enum Input { case value([Float]), picture(Picture) }
  /// By UsdPreviewSurface's names: diffuseColor, roughness and so on
  public var name: String, inputs: [String: Input] = [:]
  public func number(_ n: String) -> Float? { if case .value(let f)? = inputs[n] { return f.first }; return nil }
  public func color(_ n: String) -> SIMD3<Float>? { if case .value(let f)? = inputs[n] { return f.count >= 3 ? SIMD3(f[0], f[1], f[2]) : f.first.map { SIMD3(repeating: $0) } }; return nil }
  public func picture(_ n: String) -> Picture? { if case .picture(let p)? = inputs[n] { return p }; return nil }
}
/// Bones, and how they move
public struct _USDSkeleton {
  public var path: String, joints: [String], parents: [Int?], bind: [simd_float4x4], rest: [simd_float4x4], animation: _USDPrim?
  public var names: [String] { joints.map { String($0.split(separator: "/").last ?? "") } }
}
/// What pulls on a mesh: up to four bones for each of its entries
public struct _USDSkin { public var skeleton: String, bind: simd_float4x4, bones: [SIMD4<UInt16>], weights: [SIMD4<Float>] }

extension _USDStage {
  // MARK: Meshes

  /// Attributes of a mesh hold a value for each point, each corner of a face, each face, or one for all.
  private struct Values {
    let data: [Float], parts: Int, indices: [Int32]?, kind: String
    init?(_ prim: _USDPrim, _ name: String, _ parts: Int, usual: String) {
      guard let p = prim.properties[name], case .floats(let f, let n)? = p.value, n >= min(parts, 2), !f.isEmpty else { return nil }
      data = f; self.parts = n; kind = p.fact("interpolation")?.word ?? usual; let i = prim[name + ":indices"]?.ints; indices = i?.isEmpty == false ? i : nil
    }
    func at(point: Int, corner: Int, face: Int) -> SIMD4<Float> {
      var i = switch kind { case "constant": 0; case "uniform": face; case "faceVarying": corner; default: point }
      if let indices { i = i < indices.count ? Int(indices[i]) : -1 }; var v = SIMD4<Float>(0, 0, 0, 1)
      if i >= 0, (i + 1) * parts <= data.count { for c in 0..<min(parts, 4) { v[c] = data[i * parts + c] } }; return v
    }
    var byPoint: Bool { kind == "vertex" || kind == "varying" || kind == "constant" }
  }
  private struct Corner: Hashable { var point: Int32, normal: SIMD3<Float>, place: SIMD2<Float>, more: SIMD2<Float>, color: SIMD4<Float> }

  public func mesh(_ prim: _USDPrim) -> _USDMesh? {
    if prim.type != "Mesh" { return shape(prim) }
    let p = prim["points"]?.floats ?? [], count = p.count / 3, sizes = prim["faceVertexCounts"]?.ints ?? [], list = prim["faceVertexIndices"]?.ints ?? []
    guard count > 0, !list.isEmpty else { return nil }; var out = _USDMesh(); out.isDoubleSided = prim["doubleSided"]?.number == 1
    func point(_ i: Int32) -> SIMD3<Float> { let i = Int(i); return i >= 0 && i < count ? SIMD3(p[3 * i], p[3 * i + 1], p[3 * i + 2]) : .zero }

    // Pictures are laid on by the first set of places: usually named st.
    let sets = prim.properties.values.filter { $0.name.hasPrefix("primvars:") && ["texCoord2f[]", "texCoord2d[]", "texCoord2h[]", "float2[]"].contains($0.fact("typeName")?.word ?? "") }.map(\.name).sorted { a, b in
      func rank(_ n: String) -> Int { ["primvars:st", "primvars:UVMap", "primvars:st0", "primvars:uv", "primvars:map1"].firstIndex(of: n) ?? 9 }; return (rank(a), a) < (rank(b), b) }
    let uv = sets.first.flatMap { Values(prim, $0, 2, usual: "vertex") }, second = sets.count > 1 ? Values(prim, sets[1], 2, usual: "vertex") : nil
    var normal = Values(prim, "primvars:normals", 3, usual: "vertex") ?? Values(prim, "normals", 3, usual: "vertex"); let color = Values(prim, "primvars:displayColor", 3, usual: "constant"), alpha = Values(prim, "primvars:displayOpacity", 1, usual: "constant")
    if let n = normal, n.indices == nil, n.kind == "faceVarying", n.data.count / n.parts < list.count { normal = nil }
    let turned = prim["orientation"]?.word == "leftHanded", smooth = (prim["subdivisionScheme"]?.word ?? "catmullClark") != "none"; out.hasOwnNormals = normal != nil
    // A hue that is the same everywhere belongs to the material.
    let colored = color != nil && !(color!.kind == "constant" || color!.data.count <= 3)

    let holes = Set(prim["holeIndices"]?.ints ?? []); var starts: [Int] = [], at = 0
    for n in sizes { starts.append(at); at += max(0, Int(n)) }; guard at <= list.count else { return nil }
    var even: [SIMD3<Float>] = []
    if normal == nil, smooth {
      even = Array(repeating: .zero, count: count)
      for (f, n) in sizes.enumerated() where n > 2 { let s = starts[f], a = point(list[s]); for k in 1..<Int(n) - 1 { let v = simd_cross(point(list[s + k]) - a, point(list[s + k + 1]) - a); for c in [s, s + k, s + k + 1] where list[c] >= 0 && Int(list[c]) < count { even[Int(list[c])] += v } } }
      for i in even.indices { let l = simd_length(even[i]); if l > 0 { even[i] /= turned ? -l : l } }
    }
    let split = [uv, second, normal, colored ? color : nil].contains { $0.map { !$0.byPoint } ?? false } || normal == nil && !smooth
    var known: [Corner: UInt32] = [:], byPoint = [Int32](repeating: -1, count: split ? 0 : count), places: [SIMD2<Float>] = [], more: [SIMD2<Float>] = [], colors: [SIMD4<Float>] = []; if split { known.reserveCapacity(list.count) }
    func entry(_ corner: Int, _ face: Int, _ flat: SIMD3<Float>) -> UInt32? {
      let i = list[corner]; guard i >= 0, Int(i) < count else { return nil }; if !split, byPoint[Int(i)] >= 0 { return UInt32(byPoint[Int(i)]) }
      var c = Corner(point: i, normal: flat, place: .zero, more: .zero, color: .one)
      func v(_ x: Values) -> SIMD4<Float> { x.at(point: Int(i), corner: corner, face: face) }
      if let normal { let n = v(normal), l = simd_length(SIMD3(n.x, n.y, n.z)); c.normal = l > 0 ? SIMD3(n.x, n.y, n.z) / l : flat } else if smooth { c.normal = even[Int(i)] }
      if let uv { let n = v(uv); c.place = SIMD2(n.x, n.y) }; if let second { let n = v(second); c.more = SIMD2(n.x, n.y) }; if colored { c.color = v(color!); c.color.w = alpha.map { v($0).x } ?? 1 }
      if split, let old = known[c] { return old }; let new = UInt32(out.points.count)
      if split { known[c] = new } else { byPoint[Int(i)] = Int32(new) }
      out.points.append(point(i)); out.normals.append(c.normal); out.origins.append(i); if uv != nil { places.append(c.place) }; if second != nil { more.append(c.more) }; if colored { colors.append(c.color) }; return new
    }
    // Faces that have a material of their own are listed in things below the mesh.
    let own = material(of: prim); var groups: [(name: String, material: String?)] = [("", own)], group = [Int32](repeating: 0, count: sizes.count)
    for s in prim.children where s.type == "GeomSubset" && ["face", nil].contains(s["elementType"]?.word) && (s["familyName"]?.word == "materialBind" || s.properties["material:binding"] != nil) {
      groups.append((s.name, s.properties["material:binding"].flatMap { binding($0) } ?? own)); for f in s["indices"]?.ints ?? [] where f >= 0 && Int(f) < group.count { group[Int(f)] = Int32(groups.count - 1) }
    }
    var faces = groups.map { _ in [UInt32]() }
    for (f, n) in sizes.enumerated() where n > 2 && !holes.contains(Int32(f)) {
      let s = starts[f], a = point(list[s]); var flat = SIMD3<Float>.zero; for k in 1..<Int(n) - 1 { flat += simd_cross(point(list[s + k]) - a, point(list[s + k + 1]) - a) }
      let l = simd_length(flat); flat = l > 0 ? flat / (turned ? -l : l) : [0, 1, 0]; var corners: [UInt32] = []; for k in 0..<Int(n) { if let e = entry(s + k, f, flat) { corners.append(e) } }
      guard corners.count > 2 else { continue }; let g = Int(group[f])
      for t in Self.triangles(corners, out.points, turned ? -flat : flat) { faces[g] += turned ? [t.0, t.2, t.1] : [t.0, t.1, t.2] }
    }
    out.parts = zip(groups, faces).filter { !$1.isEmpty }.map { .init(name: $0.name, indices: $1, material: $0.material) }; if out.parts.isEmpty { return nil }
    out.places = uv == nil ? nil : places; out.morePlaces = second == nil ? nil : more; out.colors = colored ? colors : nil; return out
  }
  /// A face with any number of corners. One that bends inwards loses a corner at a time.
  private static func triangles(_ c: [UInt32], _ p: [SIMD3<Float>], _ n: SIMD3<Float>) -> [(UInt32, UInt32, UInt32)] {
    func turn(_ a: UInt32, _ b: UInt32, _ d: UInt32) -> Float { simd_dot(simd_cross(p[Int(b)] - p[Int(a)], p[Int(d)] - p[Int(b)]), n) }
    if c.count == 3 { return [(c[0], c[1], c[2])] }
    if c.count > 200 || c.indices.allSatisfy({ turn(c[$0], c[($0 + 1) % c.count], c[($0 + 2) % c.count]) >= 0 }) { return (1..<c.count - 1).map { (c[0], c[$0], c[$0 + 1]) } }
    var left = c, out: [(UInt32, UInt32, UInt32)] = []
    while left.count > 3 {
      let m = left.count, ear = left.indices.first { i in
        let a = left[i], b = left[(i + 1) % m], d = left[(i + 2) % m]; guard turn(a, b, d) > 0 else { return false }
        return !left.contains { q in q != a && q != b && q != d && turn(a, b, q) >= 0 && turn(b, d, q) >= 0 && turn(d, a, q) >= 0 }
      } ?? 0
      out.append((left[ear], left[(ear + 1) % m], left[(ear + 2) % m])); left.remove(at: (ear + 1) % m)
    }
    return out + [(left[0], left[1], left[2])]
  }
  /// Cubes, balls and so on
  private func shape(_ prim: _USDPrim) -> _USDMesh? {
    let r = Float(prim.number("radius", prim.type == "Capsule" ? 0.5 : 1)), h = Float(prim.number("height", prim.type == "Capsule" ? 1 : 2)), axis = prim["axis"]?.word ?? "Z", m: MDLMesh
    switch prim.type {
    case "Cube": m = MDLMesh(boxWithExtent: SIMD3(repeating: Float(prim.number("size", 2))), segments: [1, 1, 1], inwardNormals: false, geometryType: .triangles, allocator: nil)
    case "Sphere": m = MDLMesh(sphereWithExtent: SIMD3(repeating: r), segments: [48, 24], inwardNormals: false, geometryType: .triangles, allocator: nil)
    case "Cylinder": m = MDLMesh(cylinderWithExtent: [r, h, r], segments: [48, 1], inwardNormals: false, topCap: true, bottomCap: true, geometryType: .triangles, allocator: nil)
    case "Cone": m = MDLMesh(coneWithExtent: [r, h, r], segments: [48, 1], inwardNormals: false, cap: true, geometryType: .triangles, allocator: nil)
    case "Capsule": m = MDLMesh(capsuleWithExtent: [r, h + 2 * r, r], cylinderSegments: [48, 1], hemisphereSegments: 12, inwardNormals: false, geometryType: .triangles, allocator: nil)
    case "Plane": m = MDLMesh(planeWithExtent: [Float(prim.number("width", 2)), 0, Float(prim.number("length", 2))], segments: [1, 1], geometryType: .triangles, allocator: nil)
    default: return nil
    }
    // Model I/O's shapes stand along y, and a plane faces up.
    let turn: simd_quatf = ["Cube", "Sphere"].contains(prim.type) || axis == "Y" ? simd_quatf(ix: 0, iy: 0, iz: 0, r: 1) : axis == "X" ? simd_quatf(angle: -.pi / 2, axis: [0, 0, 1]) : simd_quatf(angle: .pi / 2, axis: [1, 0, 0])
    func all(_ n: String) -> [SIMD3<Float>] { (m.values(n) ?? []).map { turn.act(SIMD3($0.x, $0.y, $0.z)) } }
    var out = _USDMesh(points: all(MDLVertexAttributePosition), normals: all(MDLVertexAttributeNormal), places: m.values(MDLVertexAttributeTextureCoordinate)?.map { SIMD2($0.x, $0.y) }, hasOwnNormals: true); out.isDoubleSided = prim["doubleSided"]?.number == 1
    out.parts = [.init(name: "", indices: m.parts.flatMap { $0.triangles ?? [] }, material: material(of: prim))]; out.origins = out.points.indices.map(Int32.init); return out
  }

  // MARK: Materials

  private func binding(_ p: _USDProperty) -> String? { p.targets.first.flatMap { prim($0) != nil ? $0 : nil } }
  /// The path of the material that a thing or the nearest one around it asks for
  public func material(of prim: _USDPrim) -> String? { (prim.inherited("material:binding:preview") ?? prim.inherited("material:binding")).flatMap(binding) }
  /// Goes back along connections to the thing that makes a value.
  private func source(_ prim: _USDPrim, _ name: String, _ depth: Int = 0) -> (_USDPrim, String)? {
    guard let p = prim.properties[name] else { return nil }; guard depth < 20, let to = p.targets.first, let (next, n) = property(to) else { return (prim, name) }
    return next.properties[n]?.isConnected == true || !["Shader"].contains(next.type) ? source(next, n, depth + 1) ?? (next, n) : (next, n)
  }
  private static let names = ["baseColor": "diffuseColor", "base_color": "diffuseColor", "diffuse_color": "diffuseColor", "color": "emissiveColor", "emission_color": "emissiveColor", "ambientOcclusion": "occlusion", "metalness": "metallic", "specular_roughness": "roughness", "hasPremultipliedAlpha": "", "coat": "clearcoat", "coat_roughness": "clearcoatRoughness"]
  public func material(_ path: String) -> _USDMaterial? {
    guard let m = prim(path) else { return nil }; var out = _USDMaterial(name: m.name)
    for output in ["outputs:surface", "outputs:realitykit:surface", "outputs:mtlx:surface"] {
      guard m.properties[output] != nil, let (surface, _) = source(m, output), surface.type == "Shader" else { continue }
      let id = surface["info:id"]?.word ?? "", preview = id == "UsdPreviewSurface"
      for p in surface.properties.values where p.name.hasPrefix("inputs:") {
        let raw = String(p.name.dropFirst(7)), name = preview ? raw : Self.names[raw] ?? raw; guard !name.isEmpty, let (from, end) = source(surface, p.name) else { continue }
        if end.hasPrefix("outputs:"), let picture = picture(from, String(end.dropFirst(8))) { out.inputs[name] = .picture(picture) }
        else if end.hasPrefix("outputs:") {  // a color of the mesh, or a calculation that isn't followed
          if let f = (from["inputs:fallback"] ?? from["inputs:value"])?.floats, !f.isEmpty { out.inputs[name] = .value(f) }
        } else if let f = from[end]?.floats, !f.isEmpty { out.inputs[name] = .value(f) }
      }
      if !out.inputs.isEmpty || preview { break }
    }
    return out
  }
  private func picture(_ p: _USDPrim, _ channel: String, _ depth: Int = 0) -> _USDMaterial.Picture? {
    guard let (holder, name) = source(p, "inputs:file"), let url = file(holder, name) else {
      // Something that changes a picture on its way, such as a node that reads a normal map
      guard depth < 8 else { return nil }
      for q in p.properties.values.sorted(by: { $0.name < $1.name }) where q.name.hasPrefix("inputs:") && q.isConnected { if let (next, end) = source(p, q.name), next !== p, end.hasPrefix("outputs:"), let found = picture(next, String(end.dropFirst(8)), depth + 1) { return found } }
      return nil
    }
    var t = _USDMaterial.Picture(url: url); t.channel = ["r", "g", "b", "a", "rgb"].contains(channel) ? channel : "rgb"
    for (key, side) in [("inputs:wrapS", \_USDMaterial.Picture.wrapS), ("inputs:wrapT", \.wrapT)] { if let w = p[key]?.word, w != "useMetadata" { t[keyPath: side] = w } }
    func four(_ n: String) -> SIMD4<Float>? { p[n].map(\.floats).flatMap { $0.count >= 4 ? SIMD4($0[0], $0[1], $0[2], $0[3]) : nil } }; t.scale = four("inputs:scale") ?? .one; t.bias = four("inputs:bias") ?? .zero
    t.isRaw = p["inputs:sourceColorSpace"]?.word == "raw"
    if p.properties["inputs:st"]?.isConnected == true, let (move, _) = source(p, "inputs:st"), move["info:id"]?.word == "UsdTransform2d" {
      func two(_ n: String) -> SIMD2<Float>? { move[n].map(\.floats).flatMap { $0.count >= 2 ? SIMD2($0[0], $0[1]) : nil } }
      t.size = two("inputs:scale") ?? .one; t.offset = two("inputs:translation") ?? .zero; t.turn = Float(move.number("inputs:rotation", 0)) * .pi / 180
    }
    return t
  }

  // MARK: Bones

  public func skeleton(_ prim: _USDPrim) -> _USDSkeleton? {
    let joints = prim["joints"]?.words ?? []; guard prim.type == "Skeleton", !joints.isEmpty else { return nil }
    let place = Dictionary(joints.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a })
    let parents = joints.map { j -> Int? in var up = j; while let cut = up.lastIndex(of: "/") { up = String(up[..<cut]); if let i = place[up] { return i } }; return nil }
    func all(_ n: String) -> [simd_float4x4]? { let f = prim[n]?.floats ?? []; return f.count >= 16 * joints.count ? joints.indices.map { simd_float4x4(usd: Array(f[16 * $0..<16 * $0 + 16]))! } : nil }
    let bind = all("bindTransforms"), rest = all("restTransforms") ?? bind.map { b in joints.indices.map { i in parents[i].map { b[$0].inverse * b[i] } ?? b[i] } } ?? joints.map { _ in matrix_identity_float4x4 }
    var world = rest; if bind == nil { for i in joints.indices { if let p = parents[i], p < i { world[i] = world[p] * rest[i] } } }
    return _USDSkeleton(path: prim.path, joints: joints, parents: parents, bind: bind ?? world, rest: rest, animation: (prim.properties["skel:animationSource"] ?? prim.inherited("skel:animationSource"))?.targets.first.flatMap { self.prim($0) })
  }
  /// The times at which bones change, and where they are then, each to its parent
  public func pose(_ s: _USDSkeleton) -> (times: [Double], at: (Double?) -> [simd_float4x4])? {
    guard let a = s.animation, let names = a["joints"]?.words, !names.isEmpty else { return nil }; let all = ["translations", "rotations", "scales"].compactMap { a.properties[$0] }
    let place = Dictionary(s.joints.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a }), to = names.map { place[$0] }, count = names.count
    let tracks = Dictionary(uniqueKeysWithValues: all.compactMap { p in p.track.map { (p.name, $0) } })
    return (Array(Set(all.flatMap { $0.samples?.map(\.time) ?? [] })).sorted(), { time in
      var out = s.rest; func f(_ n: String) -> [Float] { (time.flatMap { tracks[n]?.value(at: $0) } ?? a[n])?.floats ?? [] }
      let t = f("translations"), r = f("rotations"), k = f("scales"); guard t.count >= 3 * count, r.count >= 4 * count else { return out }
      for i in 0..<count { guard let j = to[i] else { continue }
        let q = SIMD4(r[4 * i], r[4 * i + 1], r[4 * i + 2], r[4 * i + 3]), l = simd_length(q); var m = l > 0 ? simd_float4x4(simd_quatf(vector: q / l)) : matrix_identity_float4x4
        if k.count >= 3 * count { m.columns.0 *= k[3 * i]; m.columns.1 *= k[3 * i + 1]; m.columns.2 *= k[3 * i + 2] }; m.columns.3 = SIMD4(t[3 * i], t[3 * i + 1], t[3 * i + 2], 1); out[j] = m }
      return out
    })
  }
  public func skin(_ prim: _USDPrim, _ mesh: _USDMesh) -> _USDSkin? {
    guard let p = prim.properties["primvars:skel:jointIndices"], let ints = p.value?.ints, !ints.isEmpty, let path = prim.inherited("skel:skeleton")?.targets.first, let holder = self.prim(path), let all = holder["joints"]?.words else { return nil }
    let weights = prim["primvars:skel:jointWeights"]?.floats ?? [], wide = max(1, Int(p.fact("elementSize")?.number ?? 1)), one = p.fact("interpolation")?.word == "constant"; guard weights.count >= ints.count else { return nil }
    let own = prim["skel:joints"]?.words ?? [], place = Dictionary(all.enumerated().map { ($1, $0) }, uniquingKeysWith: { a, _ in a }), to = own.isEmpty ? nil : own.map { place[$0] ?? 0 }
    let points = one ? 1 : ints.count / wide; var bones: [SIMD4<UInt16>] = [], pulls: [SIMD4<Float>] = []
    for i in 0..<points {
      var each = (0..<wide).map { c in (weights[i * wide + c], Int(ints[i * wide + c])) }.filter { $0.0 > 0 && $0.1 >= 0 }; if each.count > 4 { each.sort { $0.0 > $1.0 }; each = Array(each.prefix(4)) }
      let sum = each.reduce(0) { $0 + $1.0 }; var w = SIMD4<Float>.zero, b = SIMD4<UInt16>.zero
      for (c, e) in each.enumerated() where sum > 0 { w[c] = e.0 / sum; b[c] = UInt16(truncatingIfNeeded: to.map { e.1 < $0.count ? $0[e.1] : 0 } ?? e.1) }; bones.append(b); pulls.append(w)
    }
    return _USDSkin(skeleton: path, bind: prim["primvars:skel:geomBindTransform"].flatMap { simd_float4x4(usd: $0.floats) } ?? matrix_identity_float4x4,
      bones: mesh.origins.map { let i = one ? 0 : Int($0); return i < points ? bones[i] : .zero }, weights: mesh.origins.map { let i = one ? 0 : Int($0); return i < points ? pulls[i] : .zero })
  }
  /// How much of each other form of a mesh there is, if that changes
  public func formWeights(_ prim: _USDPrim) -> (times: [Double], at: (Double?) -> [Float])? {
    guard let names = prim["skel:blendShapes"]?.words, !names.isEmpty, let holder = prim.inherited("skel:skeleton")?.targets.first.flatMap({ self.prim($0) }),
      let a = (holder.properties["skel:animationSource"] ?? holder.inherited("skel:animationSource"))?.targets.first.flatMap({ self.prim($0) }), let all = a["blendShapes"]?.words, let p = a.properties["blendShapeWeights"] else { return nil }
    let track = p.track, to = names.map { all.firstIndex(of: $0) }; return (track?.samples.map(\.time) ?? [], { time in let f = (time.flatMap { track?.value(at: $0) } ?? p.value)?.floats ?? []; return to.map { $0.map { $0 < f.count ? f[$0] : 0 } ?? 0 } })
  }
  /// Other forms of a mesh, by name: how far each of its entries moves, and how much of each there is at a time
  public func forms(_ prim: _USDPrim, _ mesh: _USDMesh) -> [(name: String, moves: [SIMD3<Float>], normals: [SIMD3<Float>])] {
    let names = prim["skel:blendShapes"]?.words ?? [], to = prim.properties["skel:blendShapeTargets"]?.targets ?? [], count = (prim["points"]?.floats.count ?? 0) / 3
    return zip(names, to).compactMap { name, path in
      guard let shape = self.prim(path), let f = shape["offsets"]?.floats, !f.isEmpty else { return nil }; let list = shape["pointIndices"]?.ints
      func spread(_ f: [Float]) -> [SIMD3<Float>] {
        var all = [SIMD3<Float>](repeating: .zero, count: count); for k in 0..<f.count / 3 { let i = list.map { k < $0.count ? Int($0[k]) : -1 } ?? k; if i >= 0, i < count { all[i] = SIMD3(f[3 * k], f[3 * k + 1], f[3 * k + 2]) } }; return mesh.origins.map { all[Int($0)] }
      }
      return (name, spread(f), spread(shape["normalOffsets"]?.floats ?? []))
    }
  }
}
