import Foundation

public enum MDLIndexBitDepth: UInt, Sendable {
  case invalid = 0, uInt8 = 8, uInt16 = 16, uInt32 = 32
  public static var uint8: Self { .uInt8 }
  public static var uint16: Self { .uInt16 }
  public static var uint32: Self { .uInt32 }
}
public enum MDLGeometryType: Int, Sendable { case points, lines, triangles, triangleStrips, quads, variableTopology }

open class MDLSubmesh: NSObject, MDLNamed, @unchecked Sendable {
  open var name = "", material: MDLMaterial?, topology: MDLSubmeshTopology?
  public let indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType
  public init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?, topology: MDLSubmeshTopology?) {
    self.name = name; self.indexBuffer = indexBuffer; self.indexCount = indexCount; self.indexType = indexType; self.geometryType = geometryType; self.material = material; self.topology = topology
  }
  public convenience init(name: String, indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?) { self.init(name: name, indexBuffer: indexBuffer, indexCount: indexCount, indexType: indexType, geometryType: geometryType, material: material, topology: nil) }
  public convenience init(indexBuffer: any MDLMeshBuffer, indexCount: Int, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType, material: MDLMaterial?) { self.init(name: "", indexBuffer: indexBuffer, indexCount: indexCount, indexType: indexType, geometryType: geometryType, material: material) }
  public convenience init?(mdlSubmesh s: MDLSubmesh, indexType: MDLIndexBitDepth, geometryType: MDLGeometryType) {
    guard let list = s.geometryType == geometryType ? s.indices : geometryType == .triangles ? s.triangles : nil else { return nil }
    self.init(s.name, list, geometryType, s.material, s.indexBuffer.allocator, indexType)
  }
  convenience init(_ name: String, _ list: [UInt32], _ g: MDLGeometryType, _ m: MDLMaterial?, _ a: any MDLMeshBufferAllocator, _ t: MDLIndexBitDepth? = nil) {
    let t = t ?? .uInt32
    self.init(name: name, indexBuffer: a.newBuffer(with: Self.pack(list, t), type: .index), indexCount: list.count, indexType: t, geometryType: g, material: m)
  }
  private static func pack(_ list: [UInt32], _ t: MDLIndexBitDepth) -> Data {
    t == .uInt8 ? Data(list.map { UInt8(truncatingIfNeeded: $0) }) : t == .uInt16 ? list.map { UInt16(truncatingIfNeeded: $0) }.withUnsafeBytes { Data($0) } : list.withUnsafeBytes { Data($0) }
  }
  open func indexBuffer(asIndexType t: MDLIndexBitDepth) -> any MDLMeshBuffer { t == indexType ? indexBuffer : indexBuffer.allocator.newBuffer(with: Self.pack(indices, t), type: .index) }
  var indices: [UInt32] {
    let m = indexBuffer.map(), p = UnsafeRawPointer(m.bytes)
    return withExtendedLifetime(m) { (0..<indexCount).map { indexType == .uInt32 ? p.load(fromByteOffset: $0 * 4, as: UInt32.self) : indexType == .uInt16 ? UInt32(p.load(fromByteOffset: $0 * 2, as: UInt16.self)) : UInt32(p.load(fromByteOffset: $0, as: UInt8.self)) } }
  }
  var triangles: [UInt32]? {
    let i = indices
    var out: [UInt32] = []
    switch geometryType {
    case .triangles: return i
    case .quads: for f in stride(from: 0, to: i.count - 3, by: 4) { out += [i[f], i[f + 1], i[f + 2]]; out += [i[f], i[f + 2], i[f + 3]] }; return out
    case .triangleStrips: for f in 0..<max(0, i.count - 2) { out += f % 2 == 0 ? [i[f], i[f + 1], i[f + 2]] : [i[f + 1], i[f], i[f + 2]] }; return out
    default: return nil
    }
  }
}

open class MDLMesh: MDLObject, @unchecked Sendable {
  open private(set) var vertexCount = 0
  open var vertexBuffers: [any MDLMeshBuffer] = []
  open var submeshes: NSMutableArray? = NSMutableArray()
  open private(set) var allocator: any MDLMeshBufferAllocator
  private var layout = MDLVertexDescriptor()
  var parts: [MDLSubmesh] { (submeshes ?? []).compactMap { $0 as? MDLSubmesh } }

  public init(bufferAllocator: (any MDLMeshBufferAllocator)?) { allocator = bufferAllocator ?? MDLMeshBufferDataAllocator(); super.init() }
  public override convenience init() { self.init(bufferAllocator: nil) }
  public convenience init(vertexBuffers: [any MDLMeshBuffer], vertexCount: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) {
    self.init(bufferAllocator: vertexBuffers.first?.allocator)
    self.vertexBuffers = vertexBuffers; self.vertexCount = vertexCount; layout = MDLVertexDescriptor(vertexDescriptor: descriptor); self.submeshes = NSMutableArray(array: submeshes)
  }
  public convenience init(vertexBuffer: any MDLMeshBuffer, vertexCount: Int, descriptor: MDLVertexDescriptor, submeshes: [MDLSubmesh]) { self.init(vertexBuffers: [vertexBuffer], vertexCount: vertexCount, descriptor: descriptor, submeshes: submeshes) }
  /// Attributes one after another in one buffer, unless a descriptor says otherwise
  convenience init(_ name: String, _ values: [(String, MDLVertexFormat, [SIMD4<Float>])], _ parts: [(String, [UInt32], MDLMaterial?)], _ g: MDLGeometryType, _ a: (any MDLMeshBufferAllocator)?, _ d: MDLVertexDescriptor? = nil) {
    self.init(bufferAllocator: a)
    self.name = name; vertexCount = values.first?.2.count ?? 0
    let own = MDLVertexDescriptor(); for (i, v) in values.enumerated() { own.attributes[i] = MDLVertexAttribute(name: v.0, format: v.1, offset: 0, bufferIndex: 0) }; own.setPackedOffsets(); own.setPackedStrides()
    lay(out: d ?? own, Dictionary(uniqueKeysWithValues: values.map { ($0.0, $0.2) }))
    submeshes = NSMutableArray(array: parts.map { MDLSubmesh($0.0, $0.1, g, $0.2, allocator, vertexCount <= 65535 ? .uInt16 : .uInt32) })
  }

  // MARK: Attributes

  /// Setting one moves every attribute to its place there, by name. New ones get their initial value.
  open var vertexDescriptor: MDLVertexDescriptor {
    get { layout }
    set {
      let d = MDLVertexDescriptor(vertexDescriptor: newValue)
      if d.isEqual(layout) { layout = d; return }
      var all: [String: [SIMD4<Float>]] = [:]; for a in d.used { all[a.name] = values(a.name) }
      lay(out: d, all)
    }
  }
  private func lay(out d: MDLVertexDescriptor, _ all: [String: [SIMD4<Float>]]) {
    layout = MDLVertexDescriptor(vertexDescriptor: d)
    let strides = layout.strides, used = layout.used, last = used.map(\.bufferIndex).max() ?? -1
    vertexBuffers = (0..<last + 1).map { allocator.newBuffer(max(strides[$0] * vertexCount, 16), type: .vertex) }
    for a in used { put(all[a.name] ?? Array(repeating: a.initializationValue, count: vertexCount), a) }
  }
  private func put(_ v: [SIMD4<Float>], _ a: MDLVertexAttribute) {
    let b = vertexBuffers[a.bufferIndex], step = layout.strides[a.bufferIndex], m = b.map()
    withExtendedLifetime(m) { for i in 0..<min(v.count, vertexCount) where a.offset + i * step + a.format.size <= b.length { a.format.write(v[i], m.bytes + a.offset + i * step) } }
  }
  func values(_ name: String) -> [SIMD4<Float>]? {
    guard let a = layout.attributeNamed(name), a.bufferIndex < vertexBuffers.count else { return nil }
    let b = vertexBuffers[a.bufferIndex], step = layout.strides[a.bufferIndex], m = b.map()
    return withExtendedLifetime(m) { (0..<vertexCount).map { a.offset + $0 * step + a.format.size <= b.length ? a.format.read(m.bytes + a.offset + $0 * step) : a.initializationValue } }
  }
  /// An attribute that isn't there yet gets a buffer of its own.
  private func set(_ name: String, _ f: MDLVertexFormat, _ v: [SIMD4<Float>]) {
    if layout.attributeNamed(name) == nil {
      let d = MDLVertexDescriptor(vertexDescriptor: layout), i = vertexBuffers.count
      d.addOrReplaceAttribute(MDLVertexAttribute(name: name, format: f, offset: 0, bufferIndex: i)); (d.layouts[i] as! MDLVertexBufferLayout).stride = f.size
      layout = d; vertexBuffers.append(allocator.newBuffer(max(f.size * vertexCount, 16), type: .vertex))
    }
    put(v, layout.attributeNamed(name)!)
  }
  open func addAttribute(withName name: String, format: MDLVertexFormat) { set(name, format, Array(repeating: SIMD4(0, 0, 0, 1), count: vertexCount)) }
  open func addAttribute(withName name: String, format: MDLVertexFormat, type: String, data: Data, stride: Int) {
    let step = stride == 0 ? format.size : stride
    if vertexCount == 0, step > 0 { vertexCount = data.count / step }
    set(name, format, data.withUnsafeBytes { p in (0..<vertexCount).map { $0 * step + format.size <= p.count ? format.read(p.baseAddress! + $0 * step) : SIMD4(0, 0, 0, 1) } })
  }
  open func addAttribute(withName name: String, format: MDLVertexFormat, type: String, data: Data, stride: Int, time: TimeInterval) { addAttribute(withName: name, format: format, type: type, data: data, stride: stride) }
  open func removeAttributeNamed(_ name: String) { let d = MDLVertexDescriptor(vertexDescriptor: layout); d.removeAttributeNamed(name); layout = d }
  private func read(_ d: MDLVertexAttributeData) -> [SIMD4<Float>] { (0..<vertexCount).map { d.format.read(d.dataStart + $0 * d.stride) } }
  open func updateAttributeNamed(_ name: String, with data: MDLVertexAttributeData) { set(name, data.format, read(data)) }
  open func replaceAttributeNamed(_ name: String, with data: MDLVertexAttributeData) { let v = read(data); removeAttributeNamed(name); set(name, data.format, v) }
  open func vertexAttributeData(forAttributeNamed name: String) -> MDLVertexAttributeData? {
    guard let a = layout.attributeNamed(name), a.bufferIndex < vertexBuffers.count else { return nil }
    let b = vertexBuffers[a.bufferIndex]
    return MDLVertexAttributeData(b.map(), a.offset, layout.strides[a.bufferIndex], a.format, b.length)
  }
  open func vertexAttributeData(forAttributeNamed name: String, as f: MDLVertexFormat) -> MDLVertexAttributeData? {
    guard let a = layout.attributeNamed(name) else { return nil }
    if a.format == f { return vertexAttributeData(forAttributeNamed: name) }
    let b = MDLMeshBufferData(type: .custom, length: max(16, f.size * vertexCount)), m = b.map()
    for (i, v) in (values(name) ?? []).enumerated() { f.write(v, m.bytes + i * f.size) }
    return MDLVertexAttributeData(m, 0, f.size, f, b.length)
  }
  open var boundingBox: MDLAxisAlignedBoundingBox {
    var box = MDLAxisAlignedBoundingBox.none; for p in values(MDLVertexAttributePosition) ?? [] { box.add(SIMD3(p.x, p.y, p.z)) }
    return box.isEmpty ? MDLAxisAlignedBoundingBox() : box
  }

  // MARK: Made from positions

  private func points() -> [SIMD3<Float>]? { values(MDLVertexAttributePosition)?.map { SIMD3($0.x, $0.y, $0.z) } }
  /// Faces that share a place and point about the same way share a normal. Above a threshold of 1 or at sharp edges, vertices are split.
  open func addNormals(withAttributeNamed name: String?, creaseThreshold: Float) {
    guard let p = points() else { return }
    let name = name ?? MDLVertexAttributeNormal, lists = parts.map { $0.triangles ?? [] }, faces = lists.flatMap { $0 }
    var normals: [SIMD3<Float>] = [], around: [SIMD3<Float>: [Int]] = [:]
    for f in stride(from: 0, to: faces.count - 2, by: 3) {
      let n = simd_cross(p[Int(faces[f + 1])] - p[Int(faces[f])], p[Int(faces[f + 2])] - p[Int(faces[f])]); normals.append(n)  // its length weighs it by area
      for k in 0..<3 { around[p[Int(faces[f + k])], default: []].append(f / 3) }
    }
    func unit(_ v: SIMD3<Float>) -> SIMD3<Float> { let l = simd_length(v); return l > 0 ? v / l : v }
    var made: [SIMD4<Float>] = [], from: [Int] = [], known: [SIMD4<Float>: UInt32] = [:], out: [[UInt32]] = [], f = 0
    for list in lists {
      var new: [UInt32] = []
      for i in 0..<list.count / 3 * 3 {
        let old = Int(list[i]), own = unit(normals[f / 3]); f += 1
        let n = unit((around[p[old]] ?? []).reduce(SIMD3<Float>()) { simd_dot(unit(normals[$1]), own) >= min(creaseThreshold, 0.99999) ? $0 + normals[$1] : $0 }), key = SIMD4((n * 1024).rounded(.toNearestOrEven), Float(bitPattern: UInt32(old) &+ 0x100_0000))
        if let k = known[key] { new.append(k); continue }
        known[key] = UInt32(from.count); new.append(UInt32(from.count)); from.append(old); made.append(SIMD4(n, 1))
      }
      out.append(new)
    }
    split(from, out, [(name, .float3, made)])
  }
  private func split(_ from: [Int], _ lists: [[UInt32]], _ more: [(String, MDLVertexFormat, [SIMD4<Float>])]) {
    let d = MDLVertexDescriptor(vertexDescriptor: layout), old = parts, materials = old.map { ($0.name, $0.material) }
    var all: [String: [SIMD4<Float>]] = [:]; for a in d.used { if let v = values(a.name) { all[a.name] = from.map { v[$0] } } }
    vertexCount = from.count; lay(out: d, all)
    for m in more { set(m.0, m.1, m.2) }
    submeshes = NSMutableArray(array: zip(lists, materials).map { MDLSubmesh($1.0, $0, .triangles, $1.1, allocator, vertexCount <= 65535 ? .uInt16 : .uInt32) })
  }
  open func makeVerticesUnique() { let l = parts.map { $0.triangles ?? [] }, all = l.flatMap { $0 }; var at: UInt32 = 0; split(all.map { Int($0) }, l.map { $0.map { _ in at += 1; return at - 1 } }, []) }
  open func makeVerticesUniqueAndReturnError() throws { makeVerticesUnique() }

  private func basis(_ uv: String) -> (t: [SIMD3<Float>], b: [SIMD3<Float>])? {
    guard let p = points(), let uv = values(uv) else { return nil }
    var t = Array(repeating: SIMD3<Float>(), count: p.count), b = t
    for list in parts.compactMap(\.triangles) { for f in stride(from: 0, to: list.count - 2, by: 3) {
      let i = Int(list[f]), j = Int(list[f + 1]), k = Int(list[f + 2]), e = p[j] - p[i], g = p[k] - p[i], u = uv[j] - uv[i], v = uv[k] - uv[i], area = u.x * v.y - v.x * u.y
      guard abs(area) > 1e-12 else { continue }
      let s = (e * v.y - g * u.y) / area, w = (g * u.x - e * v.x) / area
      for n in [i, j, k] { t[n] += s; b[n] += w }
    } }
    return (t, b)
  }
  open func addTangentBasis(forTextureCoordinateAttributeNamed uv: String, normalAttributeNamed normal: String, tangentAttributeNamed tangent: String) {
    guard let (t, b) = basis(uv), let n = values(normal) else { return }
    set(tangent, .float4, t.indices.map { i in
      let n = SIMD3(n[i].x, n[i].y, n[i].z), flat = t[i] - n * simd_dot(n, t[i]), l = simd_length(flat), one = l > 0 ? flat / l : SIMD3<Float>(1, 0, 0)
      return SIMD4(one, simd_dot(simd_cross(n, one), b[i]) < 0 ? -1 : 1)
    })
  }
  open func addOrthTanBasis(forTextureCoordinateAttributeNamed uv: String, normalAttributeNamed n: String, tangentAttributeNamed t: String) { addTangentBasis(forTextureCoordinateAttributeNamed: uv, normalAttributeNamed: n, tangentAttributeNamed: t) }
  open func addTangentBasis(forTextureCoordinateAttributeNamed uv: String, tangentAttributeNamed tangent: String, bitangentAttributeNamed bitangent: String?) {
    guard let (t, b) = basis(uv) else { return }
    func unit(_ v: [SIMD3<Float>]) -> [SIMD4<Float>] { v.map { let l = simd_length($0); return SIMD4(l > 0 ? $0 / l : $0, 1) } }
    set(tangent, .float3, unit(t)); if let bitangent { set(bitangent, .float3, unit(b)) }
  }
  open func flipTextureCoordinates(inAttributeNamed name: String) { if let v = values(name), let a = layout.attributeNamed(name) { put(v.map { SIMD4($0.x, 1 - $0.y, $0.z, $0.w) }, a) } }
  open func addUnwrappedTextureCoordinates(forAttributeNamed name: String) {
    // Each vertex seen from the side its normal points to
    guard let p = points() else { return }
    if values(MDLVertexAttributeNormal) == nil { addNormals(withAttributeNamed: nil, creaseThreshold: 0.5); return addUnwrappedTextureCoordinates(forAttributeNamed: name) }
    let n = values(MDLVertexAttributeNormal)!, box = boundingBox, size = simd_max(box.maxBounds - box.minBounds, SIMD3(repeating: 1e-9))
    set(name, .float2, p.indices.map { i in
      let q = (p[i] - box.minBounds) / size, a = abs(n[i]); return a.x >= a.y && a.x >= a.z ? SIMD4(q.z, q.y, 0, 1) : a.y >= a.z ? SIMD4(q.x, q.z, 0, 1) : SIMD4(q.x, q.y, 0, 1)
    })
  }
  open func generateAmbientOcclusionTexture(withQuality: Float, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateAmbientOcclusionTexture(withSize: vector_int2, raysPerSample: Int, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateAmbientOcclusionVertexColors(withQuality: Float, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
  open func generateAmbientOcclusionVertexColors(withRaysPerSample: Int, attenuationFactor: Float, objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
  open func generateLightMapTexture(withQuality: Float, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateLightMapTexture(withTextureSize: vector_int2, lightsToConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String, materialPropertyNamed: String) -> Bool { false }
  open func generateLightMapVertexColorsWithLights(toConsider: [MDLLight], objectsToConsider: [MDLObject], vertexAttributeNamed: String) -> Bool { false }
}
