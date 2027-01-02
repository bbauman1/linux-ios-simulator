import Foundation

/// A model file: USDZ, USDC, USDA, OBJ with its MTL materials, STL or PLY. Alembic files can't be read.
open class MDLAsset: NSObject, @unchecked Sendable {
  open private(set) var url: URL?
  open private(set) var bufferAllocator: any MDLMeshBufferAllocator, vertexDescriptor: MDLVertexDescriptor?
  open var frameInterval = 0.0, startTime = 0.0, endTime = 0.0, upAxis = SIMD3<Float>(0, 1, 0)
  open var resolver: (any MDLAssetResolver)?
  open var masters: any MDLObjectContainerComponent = MDLObjectContainer(), originals: any MDLObjectContainerComponent = MDLObjectContainer(), animations: any MDLObjectContainerComponent = MDLObjectContainer()
  private var top: [MDLObject] = []

  public init(bufferAllocator a: (any MDLMeshBufferAllocator)?) { bufferAllocator = a ?? MDLMeshBufferDataAllocator(); super.init() }
  public override convenience init() { self.init(bufferAllocator: nil) }
  public convenience init(url: URL) { self.init(url: url, vertexDescriptor: nil, bufferAllocator: nil) }
  public convenience init(url: URL?, vertexDescriptor: MDLVertexDescriptor?, bufferAllocator: (any MDLMeshBufferAllocator)?) { self.init(url: url, vertexDescriptor, bufferAllocator, nil) }
  public convenience init(url: URL, vertexDescriptor: MDLVertexDescriptor?, bufferAllocator: (any MDLMeshBufferAllocator)?, preserveTopology: Bool, error: UnsafeMutablePointer<NSError?>?) { self.init(url: url, vertexDescriptor, bufferAllocator, error) }
  private convenience init(url: URL?, _ d: MDLVertexDescriptor?, _ a: (any MDLMeshBufferAllocator)?, _ error: UnsafeMutablePointer<NSError?>?) {
    self.init(bufferAllocator: a); self.url = url; vertexDescriptor = d; resolver = MDLRelativeAssetResolver(asset: self)
    guard let url else { return }
    do { try read(url) } catch let e { error?.pointee = e as NSError; NSLog("Model I/O: %@: %@", url.lastPathComponent, "\(e.localizedDescription)") }
  }
  public class func canImportFileExtension(_ e: String) -> Bool { ["usd", "usda", "usdc", "usdz", "obj", "stl", "ply"].contains(e.lowercased()) }
  public class func canExportFileExtension(_ e: String) -> Bool { ["obj", "stl"].contains(e.lowercased()) }

  open var count: Int { top.count }
  open func object(at i: Int) -> MDLObject { top[i] }
  open subscript(_ i: Int) -> MDLObject? { top.indices.contains(i) ? top[i] : nil }
  open func add(_ o: MDLObject) { top.append(o) }
  open func remove(_ o: MDLObject) { top.removeAll { $0 === o } }
  /// Every object of a kind, also deep in the tree
  open func childObjects(of kind: AnyClass) -> [MDLObject] { func all(_ o: MDLObject) -> [MDLObject] { (o.isKind(of: kind) ? [o] : []) + o.children.objects.flatMap(all) }; return top.flatMap(all) }
  open func object(atPath path: String) -> MDLObject? { let p = path.split(separator: "/"); return p.first.flatMap { n in top.first { $0.name == n } }.flatMap { $0.atPath(p.dropFirst().joined(separator: "/")) } }
  open func boundingBox(atTime t: TimeInterval) -> MDLAxisAlignedBoundingBox {
    var box = MDLAxisAlignedBoundingBox.none
    for o in top where !((o as? MDLMesh)?.vertexCount == 0 && o.children.count == 0) { box.add(o.boundingBox(atTime: t), o.transform?.localTransform(atTime: t) ?? matrix_identity_float4x4) }
    return box.isEmpty ? MDLAxisAlignedBoundingBox() : box
  }
  open var boundingBox: MDLAxisAlignedBoundingBox { boundingBox(atTime: 0) }
  open func loadTextures() { guard let resolver else { return }; for m in childObjects(of: MDLMesh.self) { for s in (m as! MDLMesh).parts { s.material?.loadTextures(using: resolver) } } }
  public class func placeLightProbes(withDensity: Float, heuristic: MDLProbePlacement, using: any MDLLightProbeIrradianceDataSource) -> [MDLLightProbe] { [] }

  // MARK: Reading

  private typealias Values = [(String, MDLVertexFormat, [SIMD4<Float>])]
  private func read(_ url: URL) throws {
    let data = try Data(contentsOf: url)
    switch url.pathExtension.lowercased() {
    case "obj": obj([UInt8](data), url)
    case "stl": stl(data, url)
    case "ply": try ply(data, url)
    case "usd", "usda", "usdc", "usdz": try usd(data, url)
    default: throw NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "Files of the type \(url.pathExtension) can't be read."])
    }
  }
  private func add(_ name: String, _ values: Values, _ parts: [(String, [UInt32], MDLMaterial?)]) {
    let m = MDLMesh(name, values, parts, .triangles, bufferAllocator)
    if let d = vertexDescriptor {
      if d.attributeNamed(MDLVertexAttributeNormal) != nil, m.vertexDescriptor.attributeNamed(MDLVertexAttributeNormal) == nil { m.addNormals(withAttributeNamed: nil, creaseThreshold: 0) }
      m.vertexDescriptor = d
    }
    top.append(m)
  }

  private struct Corner: Hashable { var p, t, n: Int32 }
  private struct Group { var name = "", list: [UInt32] = [], material: MDLMaterial? }
  private func obj(_ b: [UInt8], _ url: URL) {
    var p: [SIMD4<Float>] = [], t: [SIMD4<Float>] = [], n: [SIMD4<Float>] = [], colors: [SIMD4<Float>] = [], materials: [String: MDLMaterial] = [:], material: MDLMaterial?
    var known: [Corner: UInt32] = [:], corners: [Corner] = [], groups = [Group()], name = "", group = ""
    func finish() {
      let used = groups.filter { !$0.list.isEmpty }
      if !used.isEmpty {
        var v: Values = [(MDLVertexAttributePosition, .float3, corners.map { p[Int($0.p)] })]
        if corners.contains(where: { $0.n >= 0 }) { v.append((MDLVertexAttributeNormal, .float3, corners.map { $0.n >= 0 ? n[Int($0.n)] : SIMD4(0, 0, 0, 1) })) }
        if corners.contains(where: { $0.t >= 0 }) { v.append((MDLVertexAttributeTextureCoordinate, .float2, corners.map { $0.t >= 0 ? t[Int($0.t)] : SIMD4(0, 0, 0, 1) })) }
        if colors.count == p.count { v.append((MDLVertexAttributeColor, .float3, corners.map { colors[Int($0.p)] })) }
        add(name, v, used.map { ($0.name, $0.list, $0.material) })
      }
      known = [:]; corners = []; groups = [Group(name: group.isEmpty ? material?.name ?? "" : group, material: material)]
    }
    var at = 0, face: [UInt32] = [], polygon: [Corner] = []
    b.withUnsafeBufferPointer { b in
      func space() { while at < b.count, b[at] == 32 || b[at] == 9 || b[at] == 92 && at + 1 < b.count && (b[at + 1] == 10 || b[at + 1] == 13) { at += b[at] == 92 ? (b[at + 1] == 13 ? 3 : 2) : 1 } }
      var ends: Bool { at >= b.count || b[at] == 10 || b[at] == 13 || b[at] == 35 }
      func word() -> String { space(); let s = at; while !ends, b[at] != 32, b[at] != 9 { at += 1 }; return String(decoding: b[s..<at], as: UTF8.self) }
      func rest() -> String { space(); let s = at; while at < b.count, b[at] != 10, b[at] != 13 { at += 1 }; return String(decoding: b[s..<at], as: UTF8.self).trimmingCharacters(in: .whitespaces) }
      func whole() -> Int? { var minus = false, v = 0, any = false; if at < b.count, b[at] == 45 { minus = true; at += 1 }; while at < b.count, b[at] >= 48, b[at] <= 57 { v = v &* 10 &+ Int(b[at] - 48); at += 1; any = true }; return any ? minus ? -v : v : nil }
      func number() -> Float? { space(); return ends ? nil : fast(b, &at) }
      func numbers() -> [Float] { var v: [Float] = []; while let x = number() { v.append(x) }; return v }
      func index(_ i: Int?, _ count: Int) -> Int32 { guard let i else { return -1 }; let k = i < 0 ? count + i : i - 1; return k >= 0 && k < count ? Int32(k) : -1 }
      while at < b.count {
        let key = word()
        switch key {
        case "v": let v = numbers(); if v.count >= 3 { p.append(SIMD4(v[0], v[1], v[2], 1)); if v.count >= 6 { colors.append(SIMD4(v[3], v[4], v[5], 1)) } }
        case "vt": let v = numbers(); t.append(SIMD4(v.first ?? 0, v.count > 1 ? v[1] : 0, 0, 1))
        case "vn": let v = numbers(); if v.count >= 3 { n.append(SIMD4(v[0], v[1], v[2], 1)) }
        case "f":
          polygon.removeAll(keepingCapacity: true); face.removeAll(keepingCapacity: true)
          while true {
            space(); guard let i = whole() else { break }
            var c = Corner(p: index(i, p.count), t: -1, n: -1)
            if at < b.count, b[at] == 47 { at += 1; c.t = index(whole(), t.count); if at < b.count, b[at] == 47 { at += 1; c.n = index(whole(), n.count) } }
            if c.p >= 0 { polygon.append(c) }
          }
          for c in polygon { if let k = known[c] { face.append(k) } else { known[c] = UInt32(corners.count); face.append(UInt32(corners.count)); corners.append(c) } }
          if face.count > 2 { for k in 1..<face.count - 1 { groups[groups.count - 1].list += [face[0], face[k], face[k + 1]] } }
        case "o": finish(); name = rest()
        case "g": group = rest(); groups.append(Group(name: group, material: material)); if name.isEmpty, corners.isEmpty { name = group }
        case "usemtl": material = materials[rest()]; groups.append(Group(name: material?.name ?? group, material: material))
        case "mtllib": for (k, m) in mtl(url.deletingLastPathComponent().appendingPathComponent(rest())) { materials[k] = m }
        default: break
        }
        while at < b.count, b[at] != 10, b[at] != 13 { at += 1 }
        while at < b.count, b[at] == 10 || b[at] == 13 { at += 1 }
      }
    }
    finish()
  }
  private func mtl(_ url: URL) -> [String: MDLMaterial] {
    guard let text = try? String(contentsOf: url, encoding: .utf8) ?? String(contentsOf: url, encoding: .isoLatin1) else { return [:] }
    var out: [String: MDLMaterial] = [:], m: MDLMaterial?
    for line in text.split(whereSeparator: \.isNewline) {
      let w = line.split(whereSeparator: { $0 == " " || $0 == "\t" }).map(String.init); guard w.count > 1 else { continue }
      let v = w.dropFirst().compactMap(Float.init), all = w.dropFirst().joined(separator: " "), f = m?.scatteringFunction as? MDLPhysicallyPlausibleScatteringFunction
      func three(_ p: MDLMaterialProperty?) { if v.count >= 3 { p?.float3Value = SIMD3(v[0], v[1], v[2]) } }
      func one(_ p: MDLMaterialProperty?) { if let x = v.first { p?.floatValue = x } }
      func picture(_ name: String, _ s: MDLMaterialSemantic) { let u = url.deletingLastPathComponent().appendingPathComponent((w.last ?? "").replacingOccurrences(of: "\\", with: "/")); m?.setProperty(MDLMaterialProperty(name: name, semantic: s, url: u)) }
      switch w[0].lowercased() {
      case "newmtl": m = MDLMaterial(name: all, scatteringFunction: MDLPhysicallyPlausibleScatteringFunction()); out[all] = m
      case "kd": three(f?.baseColor)
      case "ks": three(f?.specular)
      case "ke": three(f?.emission)
      case "ns": if let x = v.first { m?.setProperty(MDLMaterialProperty(name: "specularExponent", semantic: .specularExponent, float: x)) }
      case "d": if let x = v.first { m?.setProperty(MDLMaterialProperty(name: "opacity", semantic: .opacity, float: x)) }
      case "tr": if let x = v.first { m?.setProperty(MDLMaterialProperty(name: "opacity", semantic: .opacity, float: 1 - x)) }
      case "ni": one(f?.materialIndexOfRefraction)
      case "pr": one(f?.roughness)
      case "pm": one(f?.metallic)
      case "map_kd": picture("map_Kd", .baseColor)
      case "map_ks": picture("map_Ks", .specular)
      case "map_ke": picture("map_Ke", .emission)
      case "map_d": picture("map_d", .opacity)
      case "map_pr", "map_ns": picture("map_Pr", .roughness)
      case "map_pm": picture("map_Pm", .metallic)
      case "map_ao": picture("map_ao", .ambientOcclusion)
      case "map_tangentspacenormal", "norm", "map_kn": picture("map_tangentSpaceNormal", .tangentSpaceNormal)
      case "bump", "map_bump": picture("map_bump", .bump)
      case "disp": picture("disp", .displacement)
      default: break
      }
    }
    return out
  }
  private func faces(_ corners: [SIMD3<Float>], _ normals: [SIMD3<Float>], _ url: URL) {
    add(url.deletingPathExtension().lastPathComponent, [(MDLVertexAttributePosition, .float3, corners.map { SIMD4($0, 1) }), (MDLVertexAttributeNormal, .float3, normals.map { SIMD4($0, 1) })], [("", (0..<UInt32(corners.count)).map { $0 }, nil)])
  }
  private func stl(_ d: Data, _ url: URL) {
    var p: [SIMD3<Float>] = [], n: [SIMD3<Float>] = []
    let count = d.count >= 84 ? d.withUnsafeBytes { Int($0.loadUnaligned(fromByteOffset: 80, as: UInt32.self)) } : -1
    func triangle(_ a: SIMD3<Float>, _ b: SIMD3<Float>, _ c: SIMD3<Float>) { let v = simd_cross(b - a, c - a), l = simd_length(v); p += [a, b, c]; n += Array(repeating: l > 0 ? v / l : v, count: 3) }
    if count >= 0, d.count == 84 + count * 50 {
      d.withUnsafeBytes { b in for i in 0..<count { func at(_ k: Int) -> SIMD3<Float> { let o = 84 + i * 50 + 12 + k * 12; return SIMD3(b.loadUnaligned(fromByteOffset: o, as: Float.self), b.loadUnaligned(fromByteOffset: o + 4, as: Float.self), b.loadUnaligned(fromByteOffset: o + 8, as: Float.self)) }; triangle(at(0), at(1), at(2)) } }
    } else {
      var v: [SIMD3<Float>] = []
      for line in String(decoding: d, as: UTF8.self).split(whereSeparator: \.isNewline) { let w = line.split(separator: " "); if w.first == "vertex", w.count >= 4 { v.append(SIMD3(Float(w[1]) ?? 0, Float(w[2]) ?? 0, Float(w[3]) ?? 0)); if v.count == 3 { triangle(v[0], v[1], v[2]); v = [] } } }
    }
    if !p.isEmpty { faces(p, n, url) }
  }
  private func ply(_ d: Data, _ url: URL) throws {
    func bad() -> NSError { NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "The PLY file can't be read."]) }
    guard let end = d.range(of: Data("end_header".utf8)), let line = d[end.upperBound...].firstIndex(of: 10) else { throw bad() }
    struct Field { var name: String, type: String, counted: String? = nil }
    var elements: [(name: String, count: Int, fields: [Field])] = [], format = "ascii"
    for l in String(decoding: d[..<end.lowerBound], as: UTF8.self).split(whereSeparator: \.isNewline) {
      let w = l.split(separator: " ").map(String.init)
      if w.first == "format", w.count > 1 { format = w[1] } else if w.first == "element", w.count > 2, let n = Int(w[2]), n >= 0 { elements.append((w[1], n, [])) }
      else if w.first == "property", w.count > 2, !elements.isEmpty { elements[elements.count - 1].fields.append(w[1] == "list" && w.count > 4 ? Field(name: w[4], type: w[3], counted: w[2]) : Field(name: w[2], type: w[1])) }
    }
    let body = [UInt8](d[(line + 1)...]), text = format == "ascii", swap = format.contains("big")
    var at = 0
    func next(_ type: String) throws -> Float64 {
      if text { return try body.withUnsafeBufferPointer { b in while at < b.count, b[at] <= 32 { at += 1 }; guard at < b.count else { throw bad() }; return Double(fast(b, &at) ?? 0) } }
      func raw<T: FixedWidthInteger>(_: T.Type) throws -> T { guard at + MemoryLayout<T>.size <= body.count else { throw bad() }; defer { at += MemoryLayout<T>.size }; let v = body.withUnsafeBytes { $0.loadUnaligned(fromByteOffset: at, as: T.self) }; return swap ? v.byteSwapped : v }
      switch type { case "char", "int8": return Double(try raw(Int8.self)); case "uchar", "uint8": return Double(try raw(UInt8.self)); case "short", "int16": return Double(try raw(Int16.self)); case "ushort", "uint16": return Double(try raw(UInt16.self))
      case "int", "int32": return Double(try raw(Int32.self)); case "uint", "uint32": return Double(try raw(UInt32.self)); case "double", "float64": return Double(bitPattern: try raw(UInt64.self)); default: return Double(Float(bitPattern: try raw(UInt32.self))) }
    }
    var v: [String: [Float]] = [:], list: [UInt32] = [], count = 0
    for e in elements { if e.name == "vertex" { count = e.count }; for _ in 0..<e.count { for f in e.fields {
      if let c = f.counted { let n = Int(try next(c)); let i = try (0..<max(0, n)).map { _ in UInt32(max(0, try next(f.type))) }; if e.name == "face", f.name.hasPrefix("vertex_ind"), n > 2 { for k in 1..<n - 1 { list += [i[0], i[k], i[k + 1]] } } }
      else { let x = Float(try next(f.type)); if e.name == "vertex" { v[f.name, default: []].append(f.type.hasPrefix("u") && ["red", "green", "blue"].contains(f.name) ? x / 255 : x) } }
    } } }
    func three(_ a: String, _ b: String, _ c: String) -> [SIMD4<Float>]? { guard let a = v[a], let b = v[b], let c = v[c] else { return nil }; return a.indices.map { SIMD4(a[$0], b[$0], c[$0], 1) } }
    guard let p = three("x", "y", "z"), list.allSatisfy({ $0 < count }) else { throw bad() }
    var all: Values = [(MDLVertexAttributePosition, .float3, p)]
    if let n = three("nx", "ny", "nz") { all.append((MDLVertexAttributeNormal, .float3, n)) }
    if let s = v["s"] ?? v["u"] ?? v["texture_u"], let t = v["t"] ?? v["v"] ?? v["texture_v"] { all.append((MDLVertexAttributeTextureCoordinate, .float2, s.indices.map { SIMD4(s[$0], t[$0], 0, 1) })) }
    if let c = three("red", "green", "blue") { all.append((MDLVertexAttributeColor, .float3, c)) }
    add(url.deletingPathExtension().lastPathComponent, all, [("", list, nil)])
  }

  // MARK: Writing

  open func export(to url: URL) throws {
    var text = "", base = 1, solid = url.pathExtension.lowercased() == "stl"
    guard Self.canExportFileExtension(url.pathExtension) else { throw NSError(domain: "MDLErrorDomain", code: 0, userInfo: [NSLocalizedDescriptionKey: "Files of the type \(url.pathExtension) can't be written."]) }
    if solid { text = "solid model\n" }
    for o in childObjects(of: MDLMesh.self) {
      let m = o as! MDLMesh, world = MDLTransform.globalTransform(with: m, atTime: 0), p = (m.values(MDLVertexAttributePosition) ?? []).map { world * SIMD4($0.x, $0.y, $0.z, 1) }, n = m.values(MDLVertexAttributeNormal), t = m.values(MDLVertexAttributeTextureCoordinate)
      if solid {
        for l in m.parts.compactMap(\.triangles) { for f in stride(from: 0, to: l.count - 2, by: 3) { text += "facet normal 0 0 0\nouter loop\n" + (0..<3).map { let v = p[Int(l[f + $0])]; return "vertex \(v.x) \(v.y) \(v.z)\n" }.joined() + "endloop\nendfacet\n" } }
        continue
      }
      text += "o \(m.name)\n" + p.map { "v \($0.x) \($0.y) \($0.z)\n" }.joined() + (t ?? []).map { "vt \($0.x) \($0.y)\n" }.joined() + (n ?? []).map { "vn \($0.x) \($0.y) \($0.z)\n" }.joined()
      for s in m.parts {
        guard let l = s.triangles else { continue }
        text += "g \(s.name)\n"
        for f in stride(from: 0, to: l.count - 2, by: 3) { text += "f" + (0..<3).map { let i = Int(l[f + $0]) + base; return " \(i)" + (t == nil && n == nil ? "" : "/" + (t == nil ? "" : "\(i)") + (n == nil ? "" : "/\(i)")) }.joined() + "\n" }
      }
      base += p.count
    }
    if solid { text += "endsolid model\n"; solid = false }
    try text.write(to: url, atomically: true, encoding: .utf8)
  }
}
/// A number at a place in text. Much faster than going through String.
private func fast(_ b: UnsafeBufferPointer<UInt8>, _ at: inout Int) -> Float? {
  let start = at; var minus = false, v = 0.0, digits = 0, e = 0
  if at < b.count, b[at] == 45 || b[at] == 43 { minus = b[at] == 45; at += 1 }
  while at < b.count, b[at] >= 48, b[at] <= 57 { v = v * 10 + Double(b[at] - 48); at += 1; digits += 1 }
  if at < b.count, b[at] == 46 { at += 1; while at < b.count, b[at] >= 48, b[at] <= 57 { v = v * 10 + Double(b[at] - 48); at += 1; digits += 1; e -= 1 } }
  guard digits > 0 else { at = start; while at < b.count, b[at] > 32 { at += 1 }; return Float(String(decoding: b[start..<at], as: UTF8.self)) }
  if at < b.count, b[at] | 32 == 101 {
    var k = at + 1, m = false, x = 0; if k < b.count, b[k] == 45 || b[k] == 43 { m = b[k] == 45; k += 1 }
    if k < b.count, b[k] >= 48, b[k] <= 57 { while k < b.count, b[k] >= 48, b[k] <= 57 { x = min(x * 10 + Int(b[k] - 48), 999); k += 1 }; e += m ? -x : x; at = k }
  }
  return Float((minus ? -v : v) * (e == 0 ? 1 : pow(10, Double(e))))
}
