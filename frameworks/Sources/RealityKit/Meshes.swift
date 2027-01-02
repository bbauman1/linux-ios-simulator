import CoreGraphics
import CoreText
import SceneKit

public struct BoundingBox: Hashable, Sendable {
  public var min: SIMD3<Float>, max: SIMD3<Float>
  public static let empty = BoundingBox()
  public init() { min = SIMD3(repeating: .infinity); max = SIMD3(repeating: -.infinity) }
  public init(min: SIMD3<Float>, max: SIMD3<Float>) { self.min = min; self.max = max }
  public var isEmpty: Bool { min.x > max.x || min.y > max.y || min.z > max.z }
  public var center: SIMD3<Float> { isEmpty ? .zero : (min + max) / 2 }
  public var extents: SIMD3<Float> { isEmpty ? .zero : max - min }
  public var boundingRadius: Float { simd_length(extents) / 2 }
  public func contains(_ p: SIMD3<Float>) -> Bool { all(p .>= min) && all(p .<= max) }
  public func union(_ o: BoundingBox) -> BoundingBox { BoundingBox(min: pointwiseMin(min, o.min), max: pointwiseMax(max, o.max)) }
  public func union(_ p: SIMD3<Float>) -> BoundingBox { BoundingBox(min: pointwiseMin(min, p), max: pointwiseMax(max, p)) }
  public mutating func formUnion(_ o: BoundingBox) { self = union(o) }
  public mutating func formUnion(_ p: SIMD3<Float>) { self = union(p) }
  public func transformed(by m: float4x4) -> BoundingBox { if isEmpty { return self }; var out = BoundingBox.empty; for i in 0..<8 { out.formUnion(m.point(SIMD3(i & 1 == 0 ? min.x : max.x, i & 2 == 0 ? min.y : max.y, i & 4 == 0 ? min.z : max.z))) }; return out }
  public func distanceSquared(toPoint p: SIMD3<Float>) -> Float { simd_length_squared(p - simd_clamp(p, min, max)) }
  public static func + (a: Self, b: Self) -> Self { a.union(b) }
}

// MARK: Buffers
public struct MeshBuffer<Element>: Sequence, @unchecked Sendable {
  public let elements: [Element], indices: [UInt32]?
  public init(_ elements: [Element]) { self.elements = elements; indices = nil }
  public init<S: Sequence>(_ all: S) where S.Element == Element { self.init(Array(all)) }
  /// `indices` say which element each corner of the triangles uses.
  public init(elements: [Element], indices: [UInt32]) { self.elements = elements; self.indices = indices }
  public var count: Int { elements.count }
  public subscript(_ i: Int) -> Element { elements[i] }
  public func makeIterator() -> IndexingIterator<[Element]> { elements.makeIterator() }
  public func forEach(_ body: (Element) throws -> Void) rethrows { try elements.forEach(body) }
  public enum Rate: Hashable, Sendable { case vertex, face, faceVarying }
  public var rate: Rate { indices == nil ? .vertex : .faceVarying }
}
extension MeshBuffer: ExpressibleByArrayLiteral { public init(arrayLiteral all: Element...) { self.init(all) } }
public enum MeshBuffers {
  public typealias Positions = MeshBuffer<SIMD3<Float>>
  public typealias Normals = MeshBuffer<SIMD3<Float>>
  public typealias Tangents = MeshBuffer<SIMD3<Float>>
  public typealias TextureCoordinates = MeshBuffer<SIMD2<Float>>
  public typealias TriangleIndices = MeshBuffer<UInt32>
  public struct Semantic<Element>: Identifiable, Sendable { public let id: String; public var name: String { id }; public init(custom name: String) { id = name } ; init(_ id: String) { self.id = id } }
  public static var positions: Semantic<SIMD3<Float>> { .init("vertexPosition") }
  public static var normals: Semantic<SIMD3<Float>> { .init("vertexNormal") }
  public static var tangents: Semantic<SIMD3<Float>> { .init("vertexTangent") }
  public static var bitangents: Semantic<SIMD3<Float>> { .init("vertexBitangent") }
  public static var textureCoordinates: Semantic<SIMD2<Float>> { .init("vertexUV") }
  public static var triangleIndices: Semantic<UInt32> { .init("triangleIndices") }
  public static func custom<E>(_ name: String, type: E.Type) -> Semantic<E> { .init(name) }
}
public protocol MeshBufferContainer { var _buffers: [String: Any] { get set } }
extension MeshBufferContainer {
  public subscript<E>(_ kind: MeshBuffers.Semantic<E>) -> MeshBuffer<E>? { get { _buffers[kind.id] as? MeshBuffer<E> } set { _buffers[kind.id] = newValue } }
  public var normals: MeshBuffers.Normals? { get { self[MeshBuffers.normals] } set { self[MeshBuffers.normals] = newValue } }
  public var tangents: MeshBuffers.Tangents? { get { self[MeshBuffers.tangents] } set { self[MeshBuffers.tangents] = newValue } }
  public var bitangents: MeshBuffers.Tangents? { get { self[MeshBuffers.bitangents] } set { self[MeshBuffers.bitangents] = newValue } }
  public var textureCoordinates: MeshBuffers.TextureCoordinates? { get { self[MeshBuffers.textureCoordinates] } set { self[MeshBuffers.textureCoordinates] = newValue } }
}
public struct MeshDescriptor: MeshBufferContainer, @unchecked Sendable {
  public enum Primitives: Sendable { case triangles([UInt32]), trianglesAndQuads(triangles: [UInt32], quads: [UInt32]), polygons([UInt8], [UInt32]) }
  public enum Materials: Sendable { case allFaces(UInt32), perFace([UInt32]) }
  public var name: String, primitives: Primitives?, materials = Materials.allFaces(0), _buffers: [String: Any] = [:]
  public init(name: String = "") { self.name = name }
  public var positions: MeshBuffers.Positions { get { self[MeshBuffers.positions] ?? [] } set { self[MeshBuffers.positions] = newValue } }
}

/// An ordered set of things with names
public struct MeshCollection<Element: Identifiable>: Collection, ExpressibleByArrayLiteral, @unchecked Sendable where Element.ID == String {
  private var all: [Element] = []
  public init() {}
  public init<S: Sequence>(_ list: S) where S.Element == Element { list.forEach { insert($0) } }
  public init(arrayLiteral list: Element...) { self.init(list) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { all.count }
  public func index(after i: Int) -> Int { i + 1 }
  public subscript(i: Int) -> Element { all[i] }
  public subscript(id: String) -> Element? { get { all.first { $0.id == id } } set { if let newValue { insert(newValue) } else { remove(id) } } }
  @discardableResult public mutating func insert(_ one: Element) -> Element? { if let i = all.firstIndex(where: { $0.id == one.id }) { let old = all[i]; all[i] = one; return old }; all.append(one); return nil }
  @discardableResult public mutating func update(_ one: Element) -> Element? { insert(one) }
  public mutating func remove(_ id: String) { all.removeAll { $0.id == id } }
}
public typealias MeshPartCollection = MeshCollection<MeshResource.Part>
public typealias MeshModelCollection = MeshCollection<MeshResource.Model>
public typealias MeshInstanceCollection = MeshCollection<MeshResource.Instance>

// MARK: Meshes
@preconcurrency @MainActor public class MeshResource: Hashable, @unchecked Sendable {
  var geometry: SCNGeometry
  /// Entities that show this mesh, for one whose bytes the app changes later
  var shownOn: [ObjectIdentifier: () -> Bool] = [:], source: LowLevelMesh?
  var skin: Skin?, forms: [Form] = []
  /// Targets for SceneKit's morpher, made once
  lazy var targets: [SCNGeometry] = { let (p, n, _) = read(geometry); return forms.map { f in let t = SCNGeometry(sources: [SCNGeometrySource(vertices: zip(p, f.moves).map { SCNVector3($0 + $1) }), SCNGeometrySource(normals: zip(n, f.normals).map { SCNVector3(simd_normalize($0 + $1)) })], elements: geometry.elements); t.name = f.name; return t } }()
  public internal(set) var bounds: BoundingBox, expectedMaterialCount: Int
  private var given: Contents?
  init(_ g: SCNGeometry, materials: Int = 1) { geometry = g; let b = g.boundingBox; bounds = BoundingBox(min: SIMD3(b.min), max: SIMD3(b.max)); expectedMaterialCount = materials }
  nonisolated public static func == (a: MeshResource, b: MeshResource) -> Bool { a === b }
  nonisolated public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }

  public struct Part: Identifiable, MeshBufferContainer, @unchecked Sendable {
    public let id: String
    public var materialIndex: Int, skeletonID: String?, _buffers: [String: Any] = [:]
    private var pulls = 0
    public init(id: String, materialIndex: Int = 0) { self.id = id; self.materialIndex = materialIndex }
    public var positions: MeshBuffers.Positions { get { self[MeshBuffers.positions] ?? [] } set { self[MeshBuffers.positions] = newValue } }
    public var jointInfluences: JointInfluences? { get { self[MeshBuffers.jointInfluences].map { .init(influences: $0, influencesPerVertex: pulls) } } set { self[MeshBuffers.jointInfluences] = newValue?.influences; pulls = newValue?.influencesPerVertex ?? 0 } }
    public var triangleIndices: MeshBuffers.TriangleIndices? { get { self[MeshBuffers.triangleIndices] } set { self[MeshBuffers.triangleIndices] = newValue } }
  }
  public struct Model: Identifiable, @unchecked Sendable {
    public let id: String
    public var parts: MeshPartCollection
    public init(id: String, parts: [Part]) { self.id = id; self.parts = .init(parts) }
    public init(id: String, descriptors: [MeshDescriptor]) throws { self.id = id; parts = .init(try descriptors.enumerated().flatMap { try pieces($1, $0) }) }
  }
  public struct Instance: Identifiable, @unchecked Sendable {
    public let id: String, model: String
    public var transform: simd_float4x4
    public init(id: String, model: String, at m: simd_float4x4? = nil) { self.id = id; self.model = model; transform = m ?? matrix_identity_float4x4 }
  }
  public struct Contents: @unchecked Sendable { public var models = MeshModelCollection(), instances = MeshInstanceCollection(), skeletons = MeshSkeletonCollection(); public init() {} }
  /// The triangles of a mesh, also of the ready-made ones
  public var contents: Contents {
    if let given { return given }; let (points, normals, uv) = read(geometry), elements = geometry.elements.map(numbers)
    let parts = elements.enumerated().map { i, list in
      var part = Part(id: i == 0 ? "MeshPart" : "MeshPart-\(i)", materialIndex: i), used: [Int]?, own = list
      if elements.count > 1 { var place = [UInt32](repeating: .max, count: points.count), all: [Int] = []; for (k, v) in list.enumerated() { if place[Int(v)] == .max { place[Int(v)] = UInt32(all.count); all.append(Int(v)) }; own[k] = place[Int(v)] }; used = all }
      func take<E>(_ all: [E]) -> MeshBuffer<E> { MeshBuffer(used.map { $0.map { all[$0] } } ?? all) }
      part.positions = take(points); part.triangleIndices = MeshBuffer(own); if normals.count == points.count { part.normals = take(normals) }; if uv.count == points.count { part.textureCoordinates = take(uv) }
      if let skin { part.skeletonID = skin.skeletons.first?.id; let b = take(skin.bones).elements, w = take(skin.weights).elements; part.jointInfluences = .init(influences: MeshBuffer(b.indices.flatMap { v in (0..<4).map { MeshJointInfluence(jointIndex: Int(b[v][$0]), weight: w[v][$0]) } }), influencesPerVertex: 4) }
      for f in forms { part.setBlendShapeOffsets(named: f.name, buffer: take(f.moves)) }; return part
    }
    var all = Contents(); if let skin { all.skeletons = .init(skin.skeletons.count == 1 ? skin.skeletons : [Skeleton(id: skin.skeletons.first?.id ?? "skeleton", joints: skin.joints)]) }; all.models = [Model(id: "MeshModel", parts: parts)]; all.instances = [Instance(id: "MeshModel-0", model: "MeshModel")]; return all
  }
  static func build(_ all: Contents) throws -> Built {
    var points: [SCNVector3] = [], normals: [SCNVector3] = [], uv: [CGPoint] = [], faces: [Int: [UInt32]] = [:], bones: [SIMD4<UInt16>] = [], pulls: [SIMD4<Float>] = [], skeletons: [Skeleton] = [], forms: [Form] = []
    let instances = all.instances.isEmpty ? all.models.map { Instance(id: $0.id, model: $0.id) } : Array(all.instances)
    for one in instances { guard let model = all.models[one.model] else { throw MeshError("no model named \(one.model)") }
      for part in model.parts {
        let n = part.positions.count, from = UInt32(points.count), list = part.triangleIndices?.elements ?? (0..<UInt32(n)).map { $0 }; guard list.allSatisfy({ $0 < n }) else { throw MeshError("a triangle uses a vertex that isn't there") }
        points += part.positions.elements.map { SCNVector3(one.transform.point($0)) }; let turn = one.transform.inverse.transpose
        let given = part.normals.flatMap { $0.count == n ? $0.elements : nil } ?? smooth(part.positions.elements, list); normals += given.map { let v = turn.direction($0), l = simd_length(v); return SCNVector3(l > 0 ? v / l : v) }
        uv += part.textureCoordinates.flatMap { $0.count == n ? $0.elements.map { CGPoint(x: Double($0.x), y: 1 - Double($0.y)) } : nil } ?? Array(repeating: .zero, count: n)
        faces[part.materialIndex, default: []] += list.map { $0 + from }
        if let id = part.skeletonID, let skeleton = all.skeletons[id], let pull = part.jointInfluences, pull.influencesPerVertex > 0, pull.influences.count >= n * pull.influencesPerVertex {
          var first = 0; if let known = skeletons.firstIndex(where: { $0.id == id + one.id }) { first = skeletons[..<known].reduce(0) { $0 + $1.joints.count } } else { first = skeletons.reduce(0) { $0 + $1.joints.count }; let back = one.transform.inverse; skeletons.append(Skeleton(id: id + one.id, joints: skeleton.joints.map { var j = $0; j.inverseBindPoseMatrix = j.inverseBindPoseMatrix * back; return j })) }
          for v in 0..<n {
            let all = (0..<pull.influencesPerVertex).map { pull.influences[v * pull.influencesPerVertex + $0] }.filter { $0.weight > 0 && skeleton.joints.indices.contains($0.jointIndex) }.sorted { $0.weight > $1.weight }.prefix(4), sum = all.reduce(0) { $0 + $1.weight }
            var b = SIMD4<UInt16>.zero, w = SIMD4<Float>.zero; for (k, one) in all.enumerated() { b[k] = UInt16(first + one.jointIndex); w[k] = one.weight / sum }; bones.append(b); pulls.append(w)
          }
        } else if !all.skeletons.isEmpty { bones += Array(repeating: .zero, count: n); pulls += Array(repeating: .zero, count: n) }
        for name in part.blendShapeNames {
          guard let move = part.blendShapeOffsets(named: name), move.count == n else { continue }; if !forms.contains(where: { $0.name == name }) { forms.append(Form(name: name, moves: Array(repeating: .zero, count: Int(from)), normals: Array(repeating: .zero, count: Int(from)))) }
          let old = smooth(part.positions.elements, list), new = smooth(zip(part.positions.elements, move.elements).map { $0 + $1 }, list); func unit(_ v: SIMD3<Float>) -> SIMD3<Float> { let l = simd_length(v); return l > 0 ? v / l : v }
          for i in forms.indices where forms[i].name == name { forms[i].moves += move.elements.map { one.transform.direction($0) }; forms[i].normals += zip(old, new).map { turn.direction(unit($1) - unit($0)) } }
        }
        for i in forms.indices where forms[i].moves.count < points.count { let rest = points.count - forms[i].moves.count; forms[i].moves += Array(repeating: .zero, count: rest); forms[i].normals += Array(repeating: .zero, count: rest) }
      }
    }
    guard !points.isEmpty else { throw MeshError("a mesh needs at least one triangle") }
    let count = (faces.keys.max() ?? 0) + 1; return Built(geometry: SCNGeometry(sources: [SCNGeometrySource(vertices: points), SCNGeometrySource(normals: normals), SCNGeometrySource(textureCoordinates: uv)], elements: (0..<count).map { SCNGeometryElement(indices: faces[$0] ?? [], primitiveType: .triangles) }), count: count, skin: skeletons.isEmpty ? nil : Skin(skeletons: skeletons, bones: bones, weights: pulls), forms: forms)
  }
  struct Built { var geometry: SCNGeometry, count: Int, skin: Skin?, forms: [Form] }
  private convenience init(_ b: Built, _ all: Contents) { self.init(b.geometry, materials: b.count); given = all; skin = b.skin; forms = b.forms }
  public static func generate(from all: Contents) throws -> MeshResource { MeshResource(try build(all), all) }
  public static func generate(from all: [MeshDescriptor]) throws -> MeshResource { var c = Contents(); c.models = [try Model(id: "MeshModel", descriptors: all)]; c.instances = [Instance(id: "MeshModel-0", model: "MeshModel")]; return try generate(from: c) }
  public static func generateAsync(from all: [MeshDescriptor]) -> Future<MeshResource, any Error> { Future { done in done(Result { try generate(from: all) }) } }
  public convenience init(from all: Contents) async throws { self.init(try Self.build(all), all) }
  public convenience init(from all: [MeshDescriptor]) async throws { var c = Contents(); c.models = [try Model(id: "MeshModel", descriptors: all)]; try await self.init(from: c) }
  /// Models that use this mesh show the change when their component is set again.
  public func replace(with all: Contents) throws { let new = try Self.build(all), b = new.geometry.boundingBox; geometry = new.geometry; given = all; expectedMaterialCount = new.count; skin = new.skin; forms = new.forms; targets = MeshResource(new, all).targets; bounds = BoundingBox(min: SIMD3(b.min), max: SIMD3(b.max)) }

  // MARK: Ready-made
  public static func generateBox(size: Float, cornerRadius: Float = 0) -> MeshResource { generateBox(size: SIMD3(repeating: size), cornerRadius: cornerRadius) }
  public static func generateBox(size s: SIMD3<Float>, cornerRadius: Float = 0) -> MeshResource { .init(one(box(s, cornerRadius))) }
  /// Six materials: front, top, right, back, bottom, left
  public static func generateBox(width: Float, height: Float, depth: Float, cornerRadius: Float = 0, splitFaces: Bool = false) -> MeshResource {
    guard splitFaces else { return generateBox(size: [width, height, depth], cornerRadius: cornerRadius) }; let g = box([width, height, depth], cornerRadius); guard g.elementCount == 6 else { return .init(g) }
    // SceneKit's order is front, right, back, left, top, bottom.
    return .init(SCNGeometry(sources: g.sources, elements: [0, 4, 1, 2, 5, 3].map { g.element(at: $0) }), materials: 6)
  }
  public static func generateBox(size s: SIMD3<Float>, majorCornerRadius: Float = 0.2, minorCornerRadius: Float = 0.05) -> MeshResource { generateBox(size: s, cornerRadius: minorCornerRadius) }
  private static func box(_ s: SIMD3<Float>, _ r: Float) -> SCNGeometry { SCNBox(width: CGFloat(s.x), height: CGFloat(s.y), length: CGFloat(s.z), chamferRadius: CGFloat(Swift.min(r, s.min() / 2))) }
  /// All faces with the first material
  private static func one(_ g: SCNGeometry) -> SCNGeometry { g.elementCount < 2 ? g : SCNGeometry(sources: g.sources, elements: [SCNGeometryElement(indices: g.elements.flatMap(numbers), primitiveType: .triangles)]) }
  /// Stands, and faces the front
  public static func generatePlane(width: Float, height: Float, cornerRadius: Float = 0) -> MeshResource { let p = SCNPlane(width: CGFloat(width), height: CGFloat(height)); p.cornerRadius = CGFloat(cornerRadius); return .init(p) }
  /// Lies, and faces up
  public static func generatePlane(width: Float, depth: Float, cornerRadius: Float = 0) -> MeshResource { let p = SCNPlane(width: CGFloat(width), height: CGFloat(depth)); p.cornerRadius = CGFloat(cornerRadius); return .init(moved(p, simd_float4x4(simd_quatf(angle: -.pi / 2, axis: [1, 0, 0])))) }
  public static func generateSphere(radius: Float) -> MeshResource { .init(SCNSphere(radius: CGFloat(radius))) }
  public static func generateCylinder(height: Float, radius: Float) -> MeshResource { .init(one(SCNCylinder(radius: CGFloat(radius), height: CGFloat(height)))) }
  public static func generateCone(height: Float, radius: Float) -> MeshResource { .init(one(SCNCone(topRadius: 0, bottomRadius: CGFloat(radius), height: CGFloat(height)))) }
  public typealias Font = UIFont
  /// Sizes are in metres, so the letters are made large and then shrunk.
  public static func generateText(_ string: String, extrusionDepth: Float = 0.25, font: Font = .systemFont(ofSize: 0.25), containerFrame: CGRect = .zero, alignment: CTTextAlignment = .left, lineBreakMode: CTLineBreakMode = .byTruncatingTail) -> MeshResource {
    let k = 64 / Swift.max(font.pointSize, 1e-6), t = SCNText(string: string, extrusionDepth: CGFloat(extrusionDepth) * k); t.font = font.withSize(64); t.flatness = 0.4; t.alignmentMode = alignment == .center ? "center" : alignment == .right ? "right" : "natural"
    if containerFrame != .zero { t.isWrapped = true; t.containerFrame = CGRect(x: containerFrame.minX * k, y: containerFrame.minY * k, width: containerFrame.width * k, height: containerFrame.height * k) }
    var m = matrix_identity_float4x4; m.columns.0.x = Float(1 / k); m.columns.1.y = m.columns.0.x; m.columns.2.z = m.columns.0.x; return .init(one(moved(t, m)))
  }
  public convenience init(shape: ShapeResource) { let all = shape.pieces.map { moved($0.geometry, $0.at) }; self.init(all.count == 1 ? Self.one(all[0]) : all.first ?? SCNGeometry()) }
}
public struct MeshError: Error, CustomStringConvertible { public let description: String; init(_ text: String) { description = text } }

/// Triangles with one set of corners. Corners that differ by face are doubled.
private func pieces(_ d: MeshDescriptor, _ i: Int) throws -> [MeshResource.Part] {
  var corners: [UInt32] = [], faces: [Int] = [] // which face of the descriptor a triangle is from
  let slots: [Int] // for values per corner: where each corner of `corners` is in the given list
  switch d.primitives {
  case nil: throw MeshError("a mesh descriptor needs primitives")
  case .triangles(let t): corners = t; faces = (0..<t.count / 3).map { $0 }; slots = Array(0..<t.count)
  case .trianglesAndQuads(let t, let q):
    corners = t; faces = (0..<t.count / 3).map { $0 }; var s = Array(0..<t.count)
    for f in 0..<q.count / 4 { for c in [0, 1, 2, 0, 2, 3] { corners.append(q[4 * f + c]); s.append(t.count + 4 * f + c) }; faces += [t.count / 3 + f, t.count / 3 + f] }; slots = s
  case .polygons(let sizes, let p):
    var at = 0, s: [Int] = []; guard sizes.reduce(0, { $0 + Int($1) }) == p.count else { throw MeshError("the polygons don't use all corners") }
    for (f, n) in sizes.enumerated() { for k in 1..<Swift.max(Int(n) - 1, 1) { for c in [0, k, k + 1] { corners.append(p[at + c]); s.append(at + c) }; faces.append(f) }; at += Int(n) }; slots = s
  }
  let points = d.positions.elements; guard corners.count % 3 == 0, corners.allSatisfy({ $0 < points.count }) else { throw MeshError("a face uses a vertex that isn't there") }
  func byCorner<E>(_ b: MeshBuffer<E>?) -> [E]? { guard let b, let list = b.indices, slots.allSatisfy({ $0 < list.count && list[$0] < b.count }) else { return nil }; return slots.map { b[Int(list[$0])] } }
  let normals = byCorner(d.normals), uv = byCorner(d.textureCoordinates), split = normals != nil || uv != nil
  func spread<E>(_ b: MeshBuffer<E>?, _ own: [E]?) -> MeshBuffer<E>? { own.map { MeshBuffer($0) } ?? (b?.count == points.count ? split ? MeshBuffer(corners.map { b![Int($0)] }) : b : nil) }
  var groups: [Int: [UInt32]] = [:]
  for t in 0..<corners.count / 3 { let m: Int; switch d.materials { case .allFaces(let n): m = Int(n); case .perFace(let all): m = faces[t] < all.count ? Int(all[faces[t]]) : 0 }; groups[m, default: []] += (0..<3).map { split ? UInt32(3 * t + $0) : corners[3 * t + $0] } }
  return groups.sorted { $0.key < $1.key }.map { m, list in var part = MeshResource.Part(id: "\(d.name.isEmpty ? "MeshPart" : d.name)-\(i)-\(m)", materialIndex: m); part.positions = split ? MeshBuffer(corners.map { points[Int($0)] }) : d.positions; part.normals = spread(d.normals, normals); part.textureCoordinates = spread(d.textureCoordinates, uv); part.triangleIndices = MeshBuffer(list); return part }
}
private func smooth(_ p: [SIMD3<Float>], _ t: [UInt32]) -> [SIMD3<Float>] {
  var out = [SIMD3<Float>](repeating: .zero, count: p.count); for i in stride(from: 0, to: t.count - 2, by: 3) { let (a, b, c) = (Int(t[i]), Int(t[i + 1]), Int(t[i + 2])), n = simd_cross(p[b] - p[a], p[c] - p[a]); out[a] += n; out[b] += n; out[c] += n }; return out
}
func numbers(_ e: SCNGeometryElement) -> [UInt32] {
  let n = e.data.count / Swift.max(e.bytesPerIndex, 1); return e.data.withUnsafeBytes { raw in (0..<n).map { e.bytesPerIndex == 1 ? UInt32(raw[$0]) : e.bytesPerIndex == 2 ? UInt32(raw.loadUnaligned(fromByteOffset: 2 * $0, as: UInt16.self)) : raw.loadUnaligned(fromByteOffset: 4 * $0, as: UInt32.self) } }
}
private func floats(_ s: SCNGeometrySource) -> [SIMD4<Float>] {
  let step = s.dataStride == 0 ? s.componentsPerVector * s.bytesPerComponent : s.dataStride
  return s.data.withUnsafeBytes { raw in (0..<s.vectorCount).map { i in var v = SIMD4<Float>.zero; for c in 0..<Swift.min(s.componentsPerVector, 4) { let at = s.dataOffset + i * step + c * s.bytesPerComponent; v[c] = s.bytesPerComponent == 8 ? Float(raw.loadUnaligned(fromByteOffset: at, as: Double.self)) : raw.loadUnaligned(fromByteOffset: at, as: Float.self) }; return v } }
}
private func xyz(_ v: SIMD4<Float>) -> SIMD3<Float> { SIMD3(v.x, v.y, v.z) }
/// RealityKit counts texture coordinates from the bottom, SceneKit from the top.
func read(_ g: SCNGeometry) -> ([SIMD3<Float>], [SIMD3<Float>], [SIMD2<Float>]) { func all(_ k: SCNGeometrySource.Semantic) -> [SIMD4<Float>] { g.sources(for: k).first.map(floats) ?? [] }; return (all(.vertex).map(xyz), all(.normal).map(xyz), all(.texcoord).map { SIMD2($0.x, 1 - $0.y) }) }
func moved(_ g: SCNGeometry, _ m: float4x4) -> SCNGeometry {
  if m == matrix_identity_float4x4 { return g }; let (p, n, uv) = read(g), turn = m.inverse.transpose
  return SCNGeometry(sources: [SCNGeometrySource(vertices: p.map { SCNVector3(m.point($0)) }), SCNGeometrySource(normals: n.map { SCNVector3(simd_normalize(turn.direction($0))) }), SCNGeometrySource(textureCoordinates: uv.map { CGPoint(x: Double($0.x), y: 1 - Double($0.y)) })], elements: g.elements)
}
extension float4x4 { static func == (a: Self, b: Self) -> Bool { a.columns.0 == b.columns.0 && a.columns.1 == b.columns.1 && a.columns.2 == b.columns.2 && a.columns.3 == b.columns.3 } }

// MARK: Shapes for collisions
@preconcurrency @MainActor public class ShapeResource: Hashable, @unchecked Sendable {
  struct Piece { var geometry: SCNGeometry, at: float4x4, kind: SCNPhysicsShape.ShapeType? }
  let pieces: [Piece]
  init(_ pieces: [Piece]) { self.pieces = pieces }
  private static func one(_ g: SCNGeometry, _ kind: SCNPhysicsShape.ShapeType? = nil) -> ShapeResource { .init([Piece(geometry: g, at: matrix_identity_float4x4, kind: kind)]) }
  nonisolated public static func == (a: ShapeResource, b: ShapeResource) -> Bool { a === b }
  nonisolated public func hash(into h: inout Hasher) { h.combine(ObjectIdentifier(self)) }
  public var bounds: BoundingBox { pieces.reduce(.empty) { let b = $1.geometry.boundingBox; return $0.union(BoundingBox(min: SIMD3(b.min), max: SIMD3(b.max)).transformed(by: $1.at)) } }
  public static func generateBox(size s: SIMD3<Float>) -> ShapeResource { let s = pointwiseMax(s, SIMD3(repeating: 1e-4)); return one(SCNBox(width: CGFloat(s.x), height: CGFloat(s.y), length: CGFloat(s.z), chamferRadius: 0)) }
  public static func generateBox(width: Float, height: Float, depth: Float) -> ShapeResource { generateBox(size: [width, height, depth]) }
  public static func generateSphere(radius: Float) -> ShapeResource { one(SCNSphere(radius: CGFloat(radius))) }
  public static func generateCapsule(height: Float, radius: Float) -> ShapeResource { one(SCNCapsule(capRadius: CGFloat(radius), height: CGFloat(height))) }
  public static func generateConvex(from mesh: MeshResource) -> ShapeResource { one(mesh.geometry, .convexHull) }
  public static func generateConvex(from points: [SIMD3<Float>]) -> ShapeResource { let n = UInt32(points.count); return one(SCNGeometry(sources: [SCNGeometrySource(vertices: points.map { SCNVector3($0) })], elements: [SCNGeometryElement(indices: n < 3 ? [] : (1..<n - 1).flatMap { [0, $0, $0 + 1] }, primitiveType: .triangles)]), .convexHull) }
  public static func generateConvex(from mesh: MeshResource) async throws -> ShapeResource { one(mesh.geometry, .convexHull) }
  public static func generateStaticMesh(from mesh: MeshResource) async throws -> ShapeResource { one(mesh.geometry, .concavePolyhedron) }
  public static func generateStaticMesh(positions: [SIMD3<Float>], faceIndices: [UInt16]) async throws -> ShapeResource { guard faceIndices.count % 3 == 0, faceIndices.allSatisfy({ $0 < positions.count }) else { throw MeshError("a face uses a vertex that isn't there") }; return one(SCNGeometry(sources: [SCNGeometrySource(vertices: positions.map { SCNVector3($0) })], elements: [SCNGeometryElement(indices: faceIndices, primitiveType: .triangles)]), .concavePolyhedron) }
  public func offsetBy(rotation: simd_quatf = simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), translation: SIMD3<Float> = .zero) -> ShapeResource { let m = Transform(rotation: rotation, translation: translation).matrix; return .init(pieces.map { Piece(geometry: $0.geometry, at: m * $0.at, kind: $0.kind) }) }
  static func shape(_ all: [ShapeResource]) -> SCNPhysicsShape? {
    let pieces = all.flatMap(\.pieces); guard !pieces.isEmpty else { return nil }
    return SCNPhysicsShape(shapes: pieces.map { SCNPhysicsShape(geometry: $0.geometry, options: $0.kind.map { [.type: $0] }) }, transforms: pieces.map { NSValue(scnMatrix4: SCNMatrix4($0.at)) })
  }
}
