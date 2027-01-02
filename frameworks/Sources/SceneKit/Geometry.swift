import Metal
import CoreText

public enum SCNGeometryPrimitiveType: Int, Sendable { case triangles, triangleStrip, line, point, polygon }

open class SCNGeometrySource: NSObject {
  public struct Semantic: RawRepresentable, Hashable, Sendable {
    public let rawValue: String
    public init(rawValue: String) { self.rawValue = rawValue }
    public static let vertex = Semantic(rawValue: "kGeometrySourceSemanticVertex"), normal = Semantic(rawValue: "kGeometrySourceSemanticNormal"), color = Semantic(rawValue: "kGeometrySourceSemanticColor")
    public static let texcoord = Semantic(rawValue: "kGeometrySourceSemanticTexcoord"), tangent = Semantic(rawValue: "kGeometrySourceSemanticTangent")
    public static let boneWeights = Semantic(rawValue: "kGeometrySourceSemanticBoneWeights"), boneIndices = Semantic(rawValue: "kGeometrySourceSemanticBoneIndices")
  }
  public let semantic: Semantic, vectorCount: Int, usesFloatComponents: Bool, componentsPerVector: Int, bytesPerComponent: Int, dataOffset: Int, dataStride: Int
  /// For a buffer, what is in it now.
  public var data: Data { buffer?.now ?? kept }
  private let kept: Data, numbers: Numbers?
  let buffer: (any MTLBuffer)?
  public init(data: Data, semantic: Semantic, vectorCount: Int, usesFloatComponents: Bool, componentsPerVector: Int, bytesPerComponent: Int, dataOffset: Int, dataStride: Int) {
    (kept, self.semantic, self.vectorCount, self.usesFloatComponents, buffer, numbers) = (data, semantic, vectorCount, usesFloatComponents, nil, nil)
    (self.componentsPerVector, self.bytesPerComponent, self.dataOffset, self.dataStride) = (componentsPerVector, bytesPerComponent, dataOffset, dataStride)
    super.init()
  }
  /// Numbers that a compute shader can change before each picture.
  public init(buffer: any MTLBuffer, vertexFormat: MTLVertexFormat, semantic: Semantic, vertexCount: Int, dataOffset offset: Int, dataStride stride: Int) {
    let n = Numbers(vertexFormat), parts = n.map { $0.count == 3 && $0.bytes < 4 ? 4 : $0.count } ?? 0, size = parts * (n?.bytes ?? 0);   // three small ones count as four, as measured
    if n == nil { Missing.tell("a geometry source with the vertex format \(vertexFormat.rawValue) has no points.") }
    (kept, self.semantic, vectorCount, usesFloatComponents, self.buffer, numbers) = (Data(), semantic, n == nil ? 0 : vertexCount, n?.kind == .float || n?.whole == true, buffer, n)
    (componentsPerVector, bytesPerComponent, dataOffset, dataStride) = (parts, n?.bytes ?? 0, offset, stride == 0 ? size : stride)
    super.init()
  }
  /// How a Metal vertex format writes its numbers
  struct Numbers {
    enum Kind { case float, signed, unsigned }
    var count: Int, bytes: Int, kind: Kind, whole = false
    private static let all: [([MTLVertexFormat], Int, Kind, Bool)] = [
      ([.float, .float2, .float3, .float4], 4, .float, false), ([.half, .half2, .half3, .half4], 2, .float, false),
      ([.int, .int2, .int3, .int4], 4, .signed, false), ([.uint, .uint2, .uint3, .uint4], 4, .unsigned, false),
      ([.short, .short2, .short3, .short4], 2, .signed, false), ([.ushort, .ushort2, .ushort3, .ushort4], 2, .unsigned, false),
      ([.char, .char2, .char3, .char4], 1, .signed, false), ([.uchar, .uchar2, .uchar3, .uchar4], 1, .unsigned, false),
      ([.shortNormalized, .short2Normalized, .short3Normalized, .short4Normalized], 2, .signed, true), ([.ushortNormalized, .ushort2Normalized, .ushort3Normalized, .ushort4Normalized], 2, .unsigned, true),
      ([.charNormalized, .char2Normalized, .char3Normalized, .char4Normalized], 1, .signed, true), ([.ucharNormalized, .uchar2Normalized, .uchar3Normalized, .uchar4Normalized], 1, .unsigned, true)]
    init?(_ f: MTLVertexFormat) {
      for (formats, bytes, kind, whole) in Self.all { if let i = formats.firstIndex(of: f) { (count, self.bytes, self.kind, self.whole) = (i + 1, bytes, kind, whole); return } }
      return nil
    }
    func read(_ raw: UnsafeRawBufferPointer, _ at: Int) -> Float {
      switch (kind, bytes) {
      case (.float, 2): half(raw.loadUnaligned(fromByteOffset: at, as: UInt16.self))
      case (.float, _): raw.loadUnaligned(fromByteOffset: at, as: Float.self)
      case (.signed, 1): whole ? max(-1, Float(Int8(bitPattern: raw[at])) / 127) : Float(Int8(bitPattern: raw[at]))
      case (.signed, 2): whole ? max(-1, Float(raw.loadUnaligned(fromByteOffset: at, as: Int16.self)) / 32767) : Float(raw.loadUnaligned(fromByteOffset: at, as: Int16.self))
      case (.signed, _): Float(raw.loadUnaligned(fromByteOffset: at, as: Int32.self))
      case (.unsigned, 1): Float(raw[at]) / (whole ? 255 : 1)
      case (.unsigned, 2): Float(raw.loadUnaligned(fromByteOffset: at, as: UInt16.self)) / (whole ? 65535 : 1)
      case (.unsigned, _): Float(raw.loadUnaligned(fromByteOffset: at, as: UInt32.self))
      }
    }
  }
  private convenience init<T>(_ list: [T], _ semantic: Semantic, _ parts: Int, bytes: Int = 4) {
    self.init(data: list.withUnsafeBytes { Data($0) }, semantic: semantic, vectorCount: list.count, usesFloatComponents: true, componentsPerVector: parts, bytesPerComponent: bytes, dataOffset: 0, dataStride: MemoryLayout<T>.stride)
  }
  public convenience init(vertices: [SCNVector3]) { self.init(vertices, .vertex, 3) }
  public convenience init(normals: [SCNVector3]) { self.init(normals, .normal, 3) }
  public convenience init(textureCoordinates: [CGPoint]) { self.init(textureCoordinates, .texcoord, 2, bytes: 8) }
  public convenience init(vertices: UnsafePointer<SCNVector3>, count: Int) { self.init(vertices: Array(UnsafeBufferPointer(start: vertices, count: count))) }
  public convenience init(normals: UnsafePointer<SCNVector3>, count: Int) { self.init(normals: Array(UnsafeBufferPointer(start: normals, count: count))) }
  public convenience init(textureCoordinates: UnsafePointer<CGPoint>, count: Int) { self.init(textureCoordinates: Array(UnsafeBufferPointer(start: textureCoordinates, count: count))) }

  func vectors(rest: Float = 0) -> [SIMD4<Float>] {
    let stride = dataStride == 0 ? componentsPerVector * bytesPerComponent : dataStride
    return read { raw in
      (0..<vectorCount).map { i in
        var v = SIMD4<Float>(0, 0, 0, rest)
        for c in 0..<min(numbers?.count ?? componentsPerVector, 4) {
          let at = dataOffset + i * stride + c * bytesPerComponent
          guard at + bytesPerComponent <= raw.count else { continue }
          if let numbers { v[c] = numbers.read(raw, at); continue }
          switch (usesFloatComponents, bytesPerComponent) {
          case (true, 8): v[c] = Float(raw.loadUnaligned(fromByteOffset: at, as: Double.self))
          case (true, 2): v[c] = half(raw.loadUnaligned(fromByteOffset: at, as: UInt16.self))
          case (true, _): v[c] = raw.loadUnaligned(fromByteOffset: at, as: Float.self)
          case (false, 1): v[c] = Float(raw[at]) / (semantic == .color ? 255 : 1)
          case (false, 2): v[c] = Float(raw.loadUnaligned(fromByteOffset: at, as: UInt16.self)) / (semantic == .color ? 65535 : 1)
          default: v[c] = Float(raw.loadUnaligned(fromByteOffset: at, as: Int32.self))
          }
        }
        return v
      }
    }
  }
  private func read<T>(_ body: (UnsafeRawBufferPointer) -> T) -> T { buffer.map { body(UnsafeRawBufferPointer(start: $0.contents(), count: $0.length)) } ?? kept.withUnsafeBytes(body) }
}
private func half(_ h: UInt16) -> Float {
  let sign: Float = h >> 15 == 1 ? -1 : 1, e = Int(h >> 10 & 31), m = Float(h & 1023)
  return e == 0 ? sign * m * exp2(-24) : e == 31 ? .infinity * sign : sign * (1 + m / 1024) * exp2(Float(e - 15))
}
extension MTLBuffer {
  var now: Data { Data(bytes: contents(), count: length) }
  func holds(_ old: Data) -> Bool { old.count == length && old.withUnsafeBytes { length == 0 || memcmp($0.baseAddress!, contents(), length) == 0 } }
}

open class SCNGeometryElement: NSObject {
  public let primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int
  public var data: Data { buffer?.now ?? kept }
  /// With more than one channel, a corner has an index of its own for each, as in OBJ files. They stand side by side, or one channel after the other.
  public let indicesChannelCount: Int, hasInterleavedIndicesChannels: Bool
  private let kept: Data
  let buffer: (any MTLBuffer)?
  open var primitiveRange = NSRange(location: NSNotFound, length: 0) { didSet { changes += 1; Changes.note() } }
  open var pointSize: CGFloat = 1 { didSet { changes += 1; Changes.note() } }
  /// Geometries that use this one make their triangles again when it grows.
  private(set) var changes = 0
  open var minimumPointScreenSpaceRadius: CGFloat = 1, maximumPointScreenSpaceRadius: CGFloat = 1
  public convenience init(data: Data?, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int) { self.init(data, nil, primitiveType, primitiveCount, 1, true, bytesPerIndex) }
  public convenience init(data: Data?, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, indicesChannelCount: Int, interleavedIndicesChannels: Bool, bytesPerIndex: Int) {
    self.init(data, nil, primitiveType, primitiveCount, indicesChannelCount, interleavedIndicesChannels, bytesPerIndex)
  }
  public convenience init(buffer: any MTLBuffer, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, bytesPerIndex: Int) { self.init(nil, buffer, primitiveType, primitiveCount, 1, true, bytesPerIndex) }
  public convenience init(buffer: any MTLBuffer, primitiveType: SCNGeometryPrimitiveType, primitiveCount: Int, indicesChannelCount: Int, interleavedIndicesChannels: Bool, bytesPerIndex: Int) {
    self.init(nil, buffer, primitiveType, primitiveCount, indicesChannelCount, interleavedIndicesChannels, bytesPerIndex)
  }
  private init(_ data: Data?, _ buffer: (any MTLBuffer)?, _ type: SCNGeometryPrimitiveType, _ count: Int, _ channels: Int, _ interleaved: Bool, _ bytes: Int) {
    (kept, self.buffer, primitiveType, primitiveCount, bytesPerIndex, indicesChannelCount, hasInterleavedIndicesChannels) = (data ?? Data(), buffer, type, count, bytes, max(channels, 1), interleaved)
    ordered = data == nil && buffer == nil
    super.init()
  }
  private let ordered: Bool
  public convenience init<I: FixedWidthInteger>(indices: [I], primitiveType: SCNGeometryPrimitiveType) {
    let n = indices.count, count: Int
    switch primitiveType {
    case .triangles: count = n / 3
    case .triangleStrip: count = max(n - 2, 0)
    case .line: count = n / 2
    case .point: count = n
    case .polygon: var i = 0, faces = 0, left = n; while left > 0 { left -= 1 + Int(indices[i]); i += 1; faces += 1 }; count = faces
    }
    if MemoryLayout<I>.size == 8 { self.init(data: indices.map { UInt32(truncatingIfNeeded: $0) }.withUnsafeBytes { Data($0) }, primitiveType: primitiveType, primitiveCount: count, bytesPerIndex: 4) }
    else { self.init(data: indices.withUnsafeBytes { Data($0) }, primitiveType: primitiveType, primitiveCount: count, bytesPerIndex: MemoryLayout<I>.size) }
  }
  /// As triangles, or as pairs or single points.
  func faces(_ channel: Int = 0) -> [Int32] {
    let wanted: Int, channel = min(max(channel, 0), indicesChannelCount - 1)
    switch primitiveType {
    case .triangles: wanted = primitiveCount * 3
    case .triangleStrip: wanted = primitiveCount + 2
    case .line: wanted = primitiveCount * 2
    case .point: wanted = primitiveCount
    case .polygon: wanted = 0
    }
    var sizes: [Int] = []
    let all: [Int32] = ordered ? (0..<Int32(wanted)).map { $0 } : read { raw in
      let room = raw.count / max(bytesPerIndex, 1)
      func index(_ i: Int) -> Int32 {
        switch bytesPerIndex {
        case 1: Int32(raw[i])
        case 2: Int32(raw.loadUnaligned(fromByteOffset: i * 2, as: UInt16.self))
        case 8: Int32(truncatingIfNeeded: raw.loadUnaligned(fromByteOffset: i * 8, as: Int.self))
        default: raw.loadUnaligned(fromByteOffset: i * 4, as: Int32.self)
        }
      }
      // Polygons first say how many corners each has.
      var from = 0, count = wanted
      if primitiveType == .polygon { from = min(primitiveCount, room); sizes = (0..<from).map { max(0, Int(index($0))) }; count = min(sizes.reduce(0, +), room - from) }
      let first = from + (hasInterleavedIndicesChannels ? channel : channel * count), step = hasInterleavedIndicesChannels ? indicesChannelCount : 1
      return stride(from: first, to: min(first + count * step, room), by: step).map(index)
    }
    var out: [Int32]
    switch primitiveType {
    case .triangles, .line, .point: out = all
    case .triangleStrip:
      out = []
      for i in 0..<max(all.count - 2, 0) { let odd = i % 2; out += [all[i + odd], all[i + 1 - odd], all[i + 2]] }
    case .polygon:
      out = []; var at = 0
      for count in sizes where at + count <= all.count {
        if count > 2 { for i in 1..<count - 1 { out += [all[at], all[at + i], all[at + i + 1]] } }
        at += count
      }
    }
    if primitiveRange.location != NSNotFound {
      let size = primitiveType == .line ? 2 : primitiveType == .point ? 1 : 3
      out = Array(out.dropFirst(primitiveRange.location * size).prefix(primitiveRange.length * size))
    }
    return out
  }
  private func read<T>(_ body: (UnsafeRawBufferPointer) -> T) -> T { buffer.map { body(UnsafeRawBufferPointer(start: $0.contents(), count: $0.length)) } ?? kept.withUnsafeBytes(body) }
}

/// A geometry as the renderer wants it.
final class Mesh {
  struct Part { var type: SCNGeometryPrimitiveType, faces: [Int32], pointSize: Float }
  var points: [SIMD3<Float>] = [], normals: [SIMD3<Float>] = [], places: [SIMD2<Float>] = [], colors: [SIMD4<Float>] = [], parts: [Part] = []
  private(set) lazy var box: (min: SIMD3<Float>, max: SIMD3<Float>) = {
    guard var low = points.first else { return (.zero, .zero) }
    var high = low; for p in points { low = simd_min(low, p); high = simd_max(high, p) }
    return (low, high)
  }()

  /// The same for the shaders, made when it is first drawn.
  private(set) lazy var buffers = Buffers(self)

  /// Which way the pictures run on the surface, for shader modifiers. The last number says on which side the other way is.
  private(set) lazy var tangents: (any MTLBuffer)? = {
    var along = [SIMD3<Float>](repeating: .zero, count: points.count), other = along
    for part in parts where part.type != .line && part.type != .point {
      for i in stride(from: 0, to: part.faces.count - 2, by: 3) {
        let (a, b, c) = (Int(part.faces[i]), Int(part.faces[i + 1]), Int(part.faces[i + 2])), e1 = points[b] - points[a], e2 = points[c] - points[a], d1 = places[b] - places[a], d2 = places[c] - places[a], det = d1.x * d2.y - d2.x * d1.y
        if det == 0 { continue }; let x = (e1 * d2.y - e2 * d1.y) / det, y = (e2 * d1.x - e1 * d2.x) / det; for k in [a, b, c] { along[k] += x; other[k] += y }
      }
    }
    let all = points.indices.map { i -> SIMD4<Float> in
      let n = normals[i], x = along[i] - n * simd_dot(n, along[i]), l = simd_length(x); return l > 1e-9 ? SIMD4(x / l, simd_dot(simd_cross(n, x), other[i]) < 0 ? -1 : 1) : SIMD4(0, 0, 0, 1)
    }
    return all.withUnsafeBytes { $0.count == 0 ? nil : Drawing.device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: []) }
  }()

  /// The same four numbers for every point, where a program asks for something that the shape doesn't have
  func plain(_ n: Float) -> (any MTLBuffer)? {
    if let b = plains[n] { return b }; let b = [SIMD4<Float>](repeating: SIMD4(repeating: n), count: max(points.count, 1)).withUnsafeBytes { Drawing.device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: []) }; plains[n] = b; return b
  }
  private var plains: [Float: any MTLBuffer] = [:]

  init() {}
  /// `known` are the faces of an earlier mesh, if only the points may have changed.
  init(_ sources: [SCNGeometrySource], _ elements: [SCNGeometryElement], _ channels: [Int]? = nil, known: [Part]? = nil) {
    func list(_ s: SCNGeometrySource.Semantic) -> [SIMD4<Float>] { sources.first { $0.semantic == s }?.vectors(rest: s == .color ? 1 : 0) ?? [] }
    points = list(.vertex).map(\.xyz); normals = list(.normal).map(\.xyz); places = list(.texcoord).map { SIMD2($0.x, $0.y) }; colors = list(.color)
    if let channels, elements.contains(where: { $0.indicesChannelCount > 1 }) { join(sources, elements, channels) }
    else if let known { parts = known }
    else { parts = elements.map { Part(type: $0.primitiveType, faces: $0.faces().filter { $0 >= 0 && $0 < points.count }, pointSize: Float($0.pointSize)) } }
    if places.count < points.count { places += Array(repeating: .zero, count: points.count - places.count) }
    if colors.count < points.count { colors = [] }
    if normals.count < points.count { flatNormals() }
  }
  /// Corners whose point, normal, place and color have different indices: each combination becomes a vertex.
  private func join(_ sources: [SCNGeometrySource], _ elements: [SCNGeometryElement], _ channels: [Int]) {
    func channel(_ s: SCNGeometrySource.Semantic) -> Int { sources.firstIndex { $0.semantic == s }.flatMap { $0 < channels.count ? channels[$0] : nil } ?? 0 }
    let old = (points, normals, places, colors), which = (channel(.vertex), channel(.normal), channel(.texcoord), channel(.color)); (points, normals, places, colors) = ([], [], [], [])
    var known: [SIMD4<Int32>: Int32] = [:]
    func one<T>(_ list: [T], _ i: Int32, _ none: T) -> T { i >= 0 && i < list.count ? list[Int(i)] : none }
    parts = elements.map { e in
      let p = e.faces(which.0), n = e.faces(which.1), t = e.faces(which.2), c = e.faces(which.3); var out: [Int32] = []; out.reserveCapacity(p.count)
      for i in 0..<min(min(p.count, n.count), min(t.count, c.count)) where p[i] >= 0 && p[i] < old.0.count {
        let key = SIMD4(p[i], n[i], t[i], c[i])
        if let k = known[key] { out.append(k); continue }
        let new = Int32(points.count); known[key] = new; out.append(new); points.append(old.0[Int(p[i])])
        if !old.1.isEmpty { normals.append(one(old.1, n[i], SIMD3(0, 0, 1))) }; if !old.2.isEmpty { places.append(one(old.2, t[i], .zero)) }; if !old.3.isEmpty { colors.append(one(old.3, c[i], SIMD4(repeating: 1))) }
      }
      return Part(type: e.primitiveType, faces: out, pointSize: Float(e.pointSize))
    }
  }
  func flatNormals() {
    normals = Array(repeating: .zero, count: points.count)
    for part in parts where part.type != .line && part.type != .point {
      for i in stride(from: 0, to: part.faces.count - 2, by: 3) {
        let (a, b, c) = (Int(part.faces[i]), Int(part.faces[i + 1]), Int(part.faces[i + 2])), n = simd_cross(points[b] - points[a], points[c] - points[a])
        normals[a] += n; normals[b] += n; normals[c] += n
      }
    }
    normals = normals.map { simd_length_squared($0) > 0 ? simd_normalize($0) : $0 }
  }

  // MARK: Building

  func part() { parts.append(Part(type: .triangles, faces: [], pointSize: 1)) }
  @discardableResult func add(_ p: SIMD3<Float>, _ n: SIMD3<Float>, _ t: SIMD2<Float>) -> Int32 { points.append(p); normals.append(n); places.append(t); return Int32(points.count - 1) }
  func face(_ a: Int32, _ b: Int32, _ c: Int32) { parts[parts.count - 1].faces += [a, b, c] }
  /// A net of quads. Its front is seen when u runs right and v runs down.
  func net(_ across: Int, _ down: Int, _ at: (Float, Float) -> (SIMD3<Float>, SIMD3<Float>, SIMD2<Float>)) {
    let start = Int32(points.count), row = Int32(across + 1)
    for j in 0...down { for i in 0...across { let (p, n, t) = at(Float(i) / Float(across), Float(j) / Float(down)); add(p, n, t) } }
    for j in 0..<Int32(down) { for i in 0..<Int32(across) {
      let a = start + j * row + i
      face(a, a + row, a + 1); face(a + 1, a + row, a + row + 1)
    } }
  }
  /// A flat ring around the y axis, looking up or down.
  func disc(_ inner: Float, _ outer: Float, y: Float, up: Bool, _ around: Int) {
    net(around, 1) { u, v in
      let angle = (up ? u : 1 - u) * 2 * .pi, r = inner + (outer - inner) * v, p = SIMD3(sin(angle) * r, y, cos(angle) * r)
      return (p, SIMD3(0, up ? 1 : -1, 0), SIMD2(0.5 + p.x / outer / 2, 0.5 + (up ? 1 : -1) * p.z / outer / 2))
    }
  }
}

open class SCNGeometry: NSObject, NSCopying {
  open var name: String?
  open var materials: [SCNMaterial] = [SCNMaterial()] { didSet { Changes.note() } }
  open var firstMaterial: SCNMaterial? {
    get { materials.first }
    set { if let newValue { if materials.isEmpty { materials = [newValue] } else { materials[0] = newValue } } else if !materials.isEmpty { materials.removeFirst() } }
  }
  open func insertMaterial(_ material: SCNMaterial, at index: Int) { materials.insert(material, at: index) }
  open func removeMaterial(at index: Int) { materials.remove(at: index) }
  open func replaceMaterial(at index: Int, with material: SCNMaterial) { materials[index] = material }
  open func material(named name: String) -> SCNMaterial? { materials.first { $0.name == name } }
  open var subdivisionLevel = 0, wantsAdaptiveSubdivision = true, levelsOfDetail: [SCNLevelOfDetail]?, edgeCreasesElement: SCNGeometryElement?, edgeCreasesSource: SCNGeometrySource?, tessellator: Any?
  open var shaderModifiers: [SCNShaderModifierEntryPoint: String]? { didSet { Changes.note() } }
  open var program: SCNProgram? { didSet { Changes.note() } }
  private var given: (sources: [SCNGeometrySource], elements: [SCNGeometryElement])?
  /// What was in the Metal buffers of sources and elements when the mesh was made
  private var held: (sources: [Data], elements: [Data]) = ([], [])
  /// Which of the elements' channels each source follows
  public private(set) var geometrySourceChannels: [NSNumber]?
  public convenience init(sources: [SCNGeometrySource], elements: [SCNGeometryElement]?, sourceChannels: [NSNumber]?) { self.init(sources: sources, elements: elements); geometrySourceChannels = sourceChannels }
  private var made: Mesh?, madeFrom = 0

  public override init() { given = nil; super.init() }
  public convenience init(sources: [SCNGeometrySource], elements: [SCNGeometryElement]?) { self.init(); given = (sources, elements ?? []) }
  public required init?(coder: NSCoder) { nil }
  convenience init(copying other: SCNGeometry) { self.init(); (given, held, geometrySourceChannels) = (other.given, other.held, other.geometrySourceChannels); (name, materials, subdivisionLevel, made, madeFrom, levelsOfDetail) = (other.name, other.materials, other.subdivisionLevel, other.made, other.madeFrom, other.levelsOfDetail) }

  func build(_ mesh: Mesh) {}
  final func reshape() { made = nil; Changes.note() }

  /// A length of a shape, such as the radius of a ball, that animations and transactions can move
  struct Size {
    let get: () -> CGFloat, set: (CGFloat) -> Void
    init?<T: SCNGeometry>(_ shape: T, _ path: ReferenceWritableKeyPath<T, CGFloat>?) { guard let path else { return nil }; get = { shape[keyPath: path] }; set = { shape[keyPath: path] = $0 } }
  }
  func size(_ name: String) -> Size? { nil }
  public let _moves = _SCNMoves([:], rest: true)
  private var tweens = Tweens(), resizing: Set<String> = [], trying = false, drawn = false, between: (sizes: [CGFloat], mesh: Mesh)?
  final func resized(_ name: String, _ old: CGFloat) {
    if trying { return }
    // A shape that nobody has seen yet gets its size at once.
    if drawn { let now = seen(name, old); tweens.change(name, from: SIMD4(repeating: Float(now))); resizing.insert(name) }
    reshape()
  }
  private func seen(_ name: String, _ model: CGFloat, at time: Double = CACurrentMediaTime()) -> CGFloat {
    CGFloat(_moves.seen(name, tweens.seen(name, SIMD4(repeating: Float(model)), at: time), at: time).x)
  }
  func moving(at time: Double) -> Bool {
    let a = tweens.active(at: time), b = _moves.active(at: time)
    if !a { resizing = [] }
    return a || b
  }
  /// The shape as it looks now, while its sizes may be on their way.
  func mesh(at time: Double) -> Mesh {
    drawn = true
    let names = resizing.union(_moves.paths).sorted().filter { size($0) != nil }; if names.isEmpty { between = nil; return mesh }
    let model = names.map { size($0)!.get() }, now = zip(names, model).map { max(0, seen($0, $1, at: time)) }
    if now == model { return mesh }
    if let between, between.sizes == now { return between.mesh }
    trying = true; defer { trying = false }
    for (name, value) in zip(names, now) { size(name)!.set(value) }
    let new = Mesh(); build(new)
    for (name, value) in zip(names, model) { size(name)!.set(value) }
    between = (now, new); return new
  }
  var mesh: Mesh {
    let changes = given?.elements.reduce(0) { $0 + $1.changes } ?? 0
    func same(_ buffers: [any MTLBuffer], _ old: [Data]) -> Bool { buffers.count == old.count && zip(buffers, old).allSatisfy { $0.holds($1) } }
    let points = given?.sources.compactMap(\.buffer) ?? [], faces = given?.elements.compactMap(\.buffer) ?? []
    var known: [Mesh.Part]?
    if let made, madeFrom == changes, faces.isEmpty || same(faces, held.elements) { if points.isEmpty || same(points, held.sources) { return made }; known = made.parts }
    if !points.isEmpty || !faces.isEmpty { held = (points.map(\.now), faces.map(\.now)) }
    let mesh: Mesh
    if let given { mesh = Mesh(given.sources, given.elements, geometrySourceChannels.map { $0.map(\.intValue) }, known: known) } else { mesh = Mesh(); build(mesh) }
    made = mesh; madeFrom = changes; return mesh
  }
  var hasNormals: Bool { given?.sources.contains { $0.semantic == .normal } ?? true }
  /// Which material a part gets: they are used over and over.
  func material(for part: Int) -> SCNMaterial? { materials.isEmpty ? nil : materials[part % materials.count] }

  open var sources: [SCNGeometrySource] {
    if let given { return given.sources }
    return [SCNGeometrySource(vertices: mesh.points.map { SCNVector3($0) }), SCNGeometrySource(normals: mesh.normals.map { SCNVector3($0) }), SCNGeometrySource(textureCoordinates: mesh.places.map { CGPoint(x: Double($0.x), y: Double($0.y)) })]
  }
  open func sources(for semantic: SCNGeometrySource.Semantic) -> [SCNGeometrySource] { sources.filter { $0.semantic == semantic } }
  open var elements: [SCNGeometryElement] { given?.elements ?? mesh.parts.map { SCNGeometryElement(indices: $0.faces, primitiveType: .triangles) } }
  open var elementCount: Int { given?.elements.count ?? mesh.parts.count }
  open func element(at index: Int) -> SCNGeometryElement { elements[index] }
  /// The box an app gives instead of the shape's own.
  var ownBox: (min: SIMD3<Float>, max: SIMD3<Float>)?
  var box: (min: SIMD3<Float>, max: SIMD3<Float>)? {
    if let ownBox { return ownBox }; let m = mesh; if m.points.isEmpty { return nil }
    // The box of points in a Metal buffer stays as it was first.
    guard given?.sources.contains(where: { $0.buffer != nil && $0.semantic == .vertex }) == true else { return m.box }
    if firstBox == nil { firstBox = m.box }; return firstBox
  }
  private var firstBox: (min: SIMD3<Float>, max: SIMD3<Float>)?
  open var boundingBox: (min: SCNVector3, max: SCNVector3) {
    get { let b = box ?? (.zero, .zero); return (SCNVector3(b.min), SCNVector3(b.max)) }
    set { ownBox = (SIMD3(newValue.min), SIMD3(newValue.max)); Changes.note() }
  }
  open var boundingSphere: (center: SCNVector3, radius: Float) { let b = box ?? (.zero, .zero); return (SCNVector3((b.min + b.max) / 2), simd_length(b.max - b.min) / 2) }
  open func copy(with zone: NSZone? = nil) -> Any { duplicate() }
  func duplicate() -> SCNGeometry { SCNGeometry(sources: sources, elements: elements, sourceChannels: geometrySourceChannels).taking(self) }
  func taking(_ other: SCNGeometry) -> Self { ownBox = other.ownBox; (shaderModifiers, extra) = (other.shaderModifiers, other.extra); (name, materials, subdivisionLevel, levelsOfDetail) = (other.name, other.materials, other.subdivisionLevel, other.levelsOfDetail); return self }
  /*override*/ open func setValue(_ value: Any?, forKey key: String) { extra[key] = value; Changes.note() }
  /*override*/ open func value(forKey key: String) -> Any? { extra[key] }
  private var extra: [String: Any] = [:]
}
public struct SCNShaderModifierEntryPoint: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let geometry = Self(rawValue: "SCNShaderModifierEntryPointGeometry"), surface = Self(rawValue: "SCNShaderModifierEntryPointSurface")
  public static let lightingModel = Self(rawValue: "SCNShaderModifierEntryPointLightingModel"), fragment = Self(rawValue: "SCNShaderModifierEntryPointFragment")
}
open class SCNLevelOfDetail: NSObject {
  public let geometry: SCNGeometry?, screenSpaceRadius: CGFloat, worldSpaceDistance: CGFloat
  public init(geometry: SCNGeometry?, screenSpaceRadius radius: CGFloat) { (self.geometry, screenSpaceRadius, worldSpaceDistance) = (geometry, radius, 0); super.init() }
  public init(geometry: SCNGeometry?, worldSpaceDistance distance: CGFloat) { (self.geometry, screenSpaceRadius, worldSpaceDistance) = (geometry, 0, distance); super.init() }
}

// MARK: Basic shapes

open class SCNPlane: SCNGeometry {
  open var width: CGFloat = 1 { didSet { resized("width", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  open var cornerRadius: CGFloat = 0 { didSet { resized("cornerRadius", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["width": \.width, "height": \.height, "cornerRadius": \.cornerRadius][name]) }
  open var widthSegmentCount = 1 { didSet { reshape() } }
  open var heightSegmentCount = 1 { didSet { reshape() } }
  open var cornerSegmentCount = 10 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(width: CGFloat, height: CGFloat) { self.init(); (self.width, self.height) = (width, height) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNPlane(width: width, height: height); (c.cornerRadius, c.widthSegmentCount, c.heightSegmentCount, c.cornerSegmentCount) = (cornerRadius, widthSegmentCount, heightSegmentCount, cornerSegmentCount); return c.taking(self) }
  override func build(_ m: Mesh) {
    let w = Float(width), h = Float(height), r = min(Float(cornerRadius), w / 2, h / 2), n = SIMD3<Float>(0, 0, 1); m.part()
    guard r > 0 else { return m.net(max(widthSegmentCount, 1), max(heightSegmentCount, 1)) { u, v in (SIMD3((u - 0.5) * w, (0.5 - v) * h, 0), n, SIMD2(u, v)) } }
    func put(_ p: SIMD2<Float>) -> Int32 { m.add(SIMD3(p, 0), n, SIMD2(p.x / w + 0.5, 0.5 - p.y / h)) }
    let middle = put(.zero), steps = max(cornerSegmentCount, 1); var edge: [Int32] = []
    for (i, c) in [SIMD2(w / 2 - r, h / 2 - r), SIMD2(r - w / 2, h / 2 - r), SIMD2(r - w / 2, r - h / 2), SIMD2(w / 2 - r, r - h / 2)].enumerated() {
      for s in 0...steps { let a = (Float(i) + Float(s) / Float(steps)) * .pi / 2; edge.append(put(c + r * SIMD2(cos(a), sin(a)))) }
    }
    for i in edge.indices { m.face(middle, edge[i], edge[(i + 1) % edge.count]) }
  }
}

open class SCNBox: SCNGeometry {
  open var width: CGFloat = 1 { didSet { resized("width", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  open var length: CGFloat = 1 { didSet { resized("length", oldValue) } }
  open var chamferRadius: CGFloat = 0 { didSet { resized("chamferRadius", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["width": \.width, "height": \.height, "length": \.length, "chamferRadius": \.chamferRadius][name]) }
  open var widthSegmentCount = 1 { didSet { reshape() } }
  open var heightSegmentCount = 1 { didSet { reshape() } }
  open var lengthSegmentCount = 1 { didSet { reshape() } }
  open var chamferSegmentCount = 5 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(width: CGFloat, height: CGFloat, length: CGFloat, chamferRadius: CGFloat) { self.init(); (self.width, self.height, self.length, self.chamferRadius) = (width, height, length, chamferRadius) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry {
    let c = SCNBox(width: width, height: height, length: length, chamferRadius: chamferRadius)
    (c.widthSegmentCount, c.heightSegmentCount, c.lengthSegmentCount, c.chamferSegmentCount) = (widthSegmentCount, heightSegmentCount, lengthSegmentCount, chamferSegmentCount); return c.taking(self)
  }
  /// Front, right, back, left, top, bottom.
  override func build(_ m: Mesh) {
    let half = SIMD3(Float(width), Float(height), Float(length)) / 2, r = max(0, min(Float(chamferRadius), half.min())), inner = half - r
    let sides: [(SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)] = [([1, 0, 0], [0, 1, 0], [0, 0, 1]), ([0, 0, -1], [0, 1, 0], [1, 0, 0]), ([-1, 0, 0], [0, 1, 0], [0, 0, -1]), ([0, 0, 1], [0, 1, 0], [-1, 0, 0]), ([1, 0, 0], [0, 0, -1], [0, 1, 0]), ([1, 0, 0], [0, 0, 1], [0, -1, 0])]
    /// Where the lines of the net are, from -1 to 1 of the flat part, and how far they lean over the rounded edge.
    func lines(_ flat: Int) -> [(Float, Float)] {
      let middle = (0...max(flat, 1)).map { (Float($0) / Float(max(flat, 1)) * 2 - 1, Float(0)) }
      guard r > 0 else { return middle }
      let steps = max(chamferSegmentCount, 1)
      return (0..<steps).map { (-1, Float($0) / Float(steps) - 1) } + middle + (1...steps).map { (1, Float($0) / Float(steps)) }
    }
    for (i, (x, y, z)) in sides.enumerated() {
      m.part()
      let across = lines([0, 2].contains(i) || i > 3 ? widthSegmentCount : lengthSegmentCount), down = lines(i > 3 ? lengthSegmentCount : heightSegmentCount)
      m.net(across.count - 1, down.count - 1) { u, v in
        let a = across[Int((u * Float(across.count - 1)).rounded())], b = down[down.count - 1 - Int((v * Float(down.count - 1)).rounded())]
        let ax: SIMD3<Float> = simd_abs(x), ay: SIMD3<Float> = simd_abs(y), az: SIMD3<Float> = simd_abs(z)
        let right: Float = a.0 * simd_dot(ax, inner), up: Float = b.0 * simd_dot(ay, inner), front: Float = simd_dot(az, inner)
        let flat: SIMD3<Float> = x * right + y * up + z * front
        let leanX: Float = tan(a.1 * Float.pi / 4), leanY: Float = tan(b.1 * Float.pi / 4)
        let n: SIMD3<Float> = simd_normalize(z + x * leanX + y * leanY), p: SIMD3<Float> = flat + n * r
        let s: Float = simd_dot(p, x) / simd_dot(ax, half), t: Float = simd_dot(p, y) / simd_dot(ay, half)
        return (p, n, SIMD2<Float>(s / 2 + 0.5, 0.5 - t / 2))
      }
    }
  }
}

open class SCNPyramid: SCNGeometry {
  open var width: CGFloat = 1 { didSet { resized("width", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  open var length: CGFloat = 1 { didSet { resized("length", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["width": \.width, "height": \.height, "length": \.length][name]) }
  open var widthSegmentCount = 1, heightSegmentCount = 1, lengthSegmentCount = 1
  public override init() { super.init() }
  public convenience init(width: CGFloat, height: CGFloat, length: CGFloat) { self.init(); (self.width, self.height, self.length) = (width, height, length) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNPyramid(width: width, height: height, length: length); (c.widthSegmentCount, c.heightSegmentCount, c.lengthSegmentCount) = (widthSegmentCount, heightSegmentCount, lengthSegmentCount); return c.taking(self) }
  /// It stands on the ground: its origin is the middle of its base.
  override func build(_ m: Mesh) {
    let w = Float(width) / 2, l = Float(length) / 2, top = SIMD3<Float>(0, Float(height), 0), base: [SIMD3<Float>] = [[-w, 0, l], [w, 0, l], [w, 0, -l], [-w, 0, -l]]
    for i in 0..<4 {
      let a = base[i], b = base[(i + 1) % 4], n = simd_normalize(simd_cross(b - a, top - a)); m.part()
      m.face(m.add(a, n, [0, 1]), m.add(b, n, [1, 1]), m.add(top, n, [0.5, 0]))
    }
    m.part(); m.net(1, 1) { u, v in ([(u * 2 - 1) * w, 0, (1 - v * 2) * l], [0, -1, 0], [u, v]) }
  }
}

open class SCNSphere: SCNGeometry {
  open var radius: CGFloat = 0.5 { didSet { resized("radius", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["radius": \.radius][name]) }
  open var isGeodesic = false { didSet { reshape() } }
  open var segmentCount = 48 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(radius: CGFloat) { self.init(); self.radius = radius }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNSphere(radius: radius); (c.isGeodesic, c.segmentCount) = (isGeodesic, segmentCount); return c.taking(self) }
  override func build(_ m: Mesh) {
    let r = Float(radius), n = max(segmentCount, 3); m.part()
    m.net(n, max(n / 2, 2)) { u, v in
      let a = u * 2 * .pi, b = v * .pi, d = SIMD3(-sin(a) * sin(b), cos(b), -cos(a) * sin(b))
      return (d * r, d, SIMD2(u, v))
    }
  }
}

open class SCNCylinder: SCNGeometry {
  open var radius: CGFloat = 0.5 { didSet { resized("radius", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["radius": \.radius, "height": \.height][name]) }
  open var radialSegmentCount = 48 { didSet { reshape() } }
  open var heightSegmentCount = 1 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(radius: CGFloat, height: CGFloat) { self.init(); (self.radius, self.height) = (radius, height) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNCylinder(radius: radius, height: height); (c.radialSegmentCount, c.heightSegmentCount) = (radialSegmentCount, heightSegmentCount); return c.taking(self) }
  /// Side, top, bottom.
  override func build(_ m: Mesh) { barrel(m, Float(radius), Float(radius), Float(height), radialSegmentCount, heightSegmentCount) }
}
private func barrel(_ m: Mesh, _ top: Float, _ bottom: Float, _ h: Float, _ around: Int, _ down: Int) {
  m.part()
  m.net(max(around, 3), max(down, 1)) { u, v in
    let a = u * 2 * .pi, r = top + (bottom - top) * v, d = SIMD3(-sin(a), 0, -cos(a))
    return (SIMD3(d.x * r, h / 2 - v * h, d.z * r), simd_normalize(SIMD3(d.x * h, bottom - top, d.z * h)), SIMD2(u, v))
  }
  if top > 0 { m.part(); m.disc(0, top, y: h / 2, up: true, max(around, 3)) }
  if bottom > 0 { m.part(); m.disc(0, bottom, y: -h / 2, up: false, max(around, 3)) }
}

open class SCNCone: SCNGeometry {
  open var topRadius: CGFloat = 0 { didSet { resized("topRadius", oldValue) } }
  open var bottomRadius: CGFloat = 0.5 { didSet { resized("bottomRadius", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["topRadius": \.topRadius, "bottomRadius": \.bottomRadius, "height": \.height][name]) }
  open var radialSegmentCount = 48 { didSet { reshape() } }
  open var heightSegmentCount = 1 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(topRadius: CGFloat, bottomRadius: CGFloat, height: CGFloat) { self.init(); (self.topRadius, self.bottomRadius, self.height) = (topRadius, bottomRadius, height) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNCone(topRadius: topRadius, bottomRadius: bottomRadius, height: height); (c.radialSegmentCount, c.heightSegmentCount) = (radialSegmentCount, heightSegmentCount); return c.taking(self) }
  override func build(_ m: Mesh) { barrel(m, Float(topRadius), Float(bottomRadius), Float(height), radialSegmentCount, heightSegmentCount) }
}

open class SCNTube: SCNGeometry {
  open var innerRadius: CGFloat = 0.25 { didSet { resized("innerRadius", oldValue) } }
  open var outerRadius: CGFloat = 0.5 { didSet { resized("outerRadius", oldValue) } }
  open var height: CGFloat = 1 { didSet { resized("height", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["innerRadius": \.innerRadius, "outerRadius": \.outerRadius, "height": \.height][name]) }
  open var radialSegmentCount = 48 { didSet { reshape() } }
  open var heightSegmentCount = 1 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(innerRadius: CGFloat, outerRadius: CGFloat, height: CGFloat) { self.init(); (self.innerRadius, self.outerRadius, self.height) = (innerRadius, outerRadius, height) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNTube(innerRadius: innerRadius, outerRadius: outerRadius, height: height); (c.radialSegmentCount, c.heightSegmentCount) = (radialSegmentCount, heightSegmentCount); return c.taking(self) }
  /// Outside, inside, top, bottom.
  override func build(_ m: Mesh) {
    let h = Float(height), around = max(radialSegmentCount, 3), down = max(heightSegmentCount, 1)
    for (r, way) in [(Float(outerRadius), Float(1)), (Float(innerRadius), -1)] {
      m.part(); m.net(around, down) { u, v in let a = u * 2 * .pi * way, d = SIMD3(-sin(a), 0, -cos(a)); return (SIMD3(d.x * r, h / 2 - v * h, d.z * r), d * way, SIMD2(u, v)) }
    }
    for up in [true, false] { m.part(); m.disc(Float(innerRadius), Float(outerRadius), y: up ? h / 2 : -h / 2, up: up, around) }
  }
}

open class SCNCapsule: SCNGeometry {
  open var capRadius: CGFloat = 0.5 { didSet { resized("capRadius", oldValue) } }
  open var height: CGFloat = 2 { didSet { resized("height", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["capRadius": \.capRadius, "height": \.height][name]) }
  open var radialSegmentCount = 48 { didSet { reshape() } }
  open var heightSegmentCount = 1
  open var capSegmentCount = 24 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(capRadius: CGFloat, height: CGFloat) { self.init(); (self.capRadius, self.height) = (capRadius, height) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNCapsule(capRadius: capRadius, height: height); (c.radialSegmentCount, c.heightSegmentCount, c.capSegmentCount) = (radialSegmentCount, heightSegmentCount, capSegmentCount); return c.taking(self) }
  override func build(_ m: Mesh) {
    let r = Float(capRadius), h = Float(height), straight = max(h / 2 - r, 0), cap = max(capSegmentCount / 2, 2), rows = cap * 2 + 1; m.part()
    m.net(max(radialSegmentCount, 3), rows) { u, v in
      let row = Int((v * Float(rows)).rounded()), low = row > cap, b = Float(low ? row - 1 : row) / Float(cap * 2) * .pi, a = u * 2 * .pi
      let d = SIMD3(-sin(a) * sin(b), cos(b), -cos(a) * sin(b)), p = d * r + SIMD3(0, low ? -straight : straight, 0)
      return (p, d, SIMD2(u, 0.5 - p.y / h))
    }
  }
}

open class SCNTorus: SCNGeometry {
  open var ringRadius: CGFloat = 0.5 { didSet { resized("ringRadius", oldValue) } }
  open var pipeRadius: CGFloat = 0.25 { didSet { resized("pipeRadius", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["ringRadius": \.ringRadius, "pipeRadius": \.pipeRadius][name]) }
  open var ringSegmentCount = 48 { didSet { reshape() } }
  open var pipeSegmentCount = 24 { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(ringRadius: CGFloat, pipeRadius: CGFloat) { self.init(); (self.ringRadius, self.pipeRadius) = (ringRadius, pipeRadius) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNTorus(ringRadius: ringRadius, pipeRadius: pipeRadius); (c.ringSegmentCount, c.pipeSegmentCount) = (ringSegmentCount, pipeSegmentCount); return c.taking(self) }
  override func build(_ m: Mesh) {
    let ring = Float(ringRadius), pipe = Float(pipeRadius); m.part()
    m.net(max(ringSegmentCount, 3), max(pipeSegmentCount, 3)) { u, v in
      let a = u * 2 * .pi, b = v * 2 * .pi, out = SIMD3(-sin(a), 0, -cos(a)), n = -out * cos(b) + SIMD3(0, sin(b), 0)
      return (out * ring + n * pipe, n, SIMD2(u, v))
    }
  }
}

/// It goes on for ever, which here means a long way.
open class SCNFloor: SCNGeometry {
  open var reflectivity: CGFloat = 0.25, reflectionFalloffStart: CGFloat = 0, reflectionFalloffEnd: CGFloat = 0, reflectionResolutionScaleFactor: CGFloat = 0.5, reflectionCategoryBitMask = -1
  open var width: CGFloat = 0 { didSet { resized("width", oldValue) } }
  open var length: CGFloat = 0 { didSet { resized("length", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["width": \.width, "length": \.length][name]) }
  public override init() { super.init() }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNFloor(); (c.width, c.length, c.reflectivity, c.reflectionFalloffStart, c.reflectionFalloffEnd, c.reflectionResolutionScaleFactor, c.reflectionCategoryBitMask) = (width, length, reflectivity, reflectionFalloffStart, reflectionFalloffEnd, reflectionResolutionScaleFactor, reflectionCategoryBitMask); return c.taking(self) }
  override func build(_ m: Mesh) {
    let w = width > 0 ? Float(width) : 2000, l = length > 0 ? Float(length) : 2000; m.part()
    m.net(1, 1) { u, v in let p = SIMD3((u - 0.5) * w, 0, (v - 0.5) * l); return (p, [0, 1, 0], width > 0 ? SIMD2(u, v) : SIMD2(p.x, p.z)) }
  }
}

// MARK: Outlines with depth

public enum SCNChamferMode: Int, Sendable { case both, front, back }

/// The inside of a path as triangles. Slices it where edges start, end or cross.
private enum Filled { case evenOdd, any, left }
private func fill(_ rings: [[SIMD2<Double>]], _ rule: Filled, _ put: (SIMD2<Double>, SIMD2<Double>, SIMD2<Double>) -> Void) {
  struct Edge { var a: SIMD2<Double>, b: SIMD2<Double>, way: Int; func x(_ y: Double) -> Double { a.x + (b.x - a.x) * (y - a.y) / (b.y - a.y) } }
  var edges: [Edge] = [], heights: [Double] = []
  for ring in rings { for i in ring.indices {
    let a = ring[i], b = ring[(i + 1) % ring.count]; heights.append(a.y)
    if a.y < b.y { edges.append(Edge(a: a, b: b, way: 1)) } else if a.y > b.y { edges.append(Edge(a: b, b: a, way: -1)) }
  } }
  edges.sort { $0.a.y < $1.a.y }
  heights = Array(Set(heights)).sorted()
  for (low, high) in zip(heights, heights.dropFirst()) where high - low > 1e-9 {
    let mid = (low + high) / 2, across = edges.filter { $0.a.y <= low && $0.b.y >= high }.sorted { $0.x(mid) < $1.x(mid) }
    var wind = 0, open: Edge?; func filled(_ n: Int) -> Bool { switch rule { case .evenOdd: n % 2 != 0; case .any: n != 0; case .left: n < 0 } }
    for e in across {
      let was = filled(wind); wind += rule == .evenOdd ? 1 : e.way; let now = filled(wind)
      if !was, now { open = e } else if was, !now, let left = open {
        let a = SIMD2(left.x(low), low), b = SIMD2(e.x(low), low), c = SIMD2(e.x(high), high), d = SIMD2(left.x(high), high)
        if b.x - a.x > 1e-9 { put(a, b, c) }
        if c.x - d.x > 1e-9 { put(a, c, d) }
      }
    }
  }
}
/// A path as closed rings of straight lines.
private func rings(_ path: CGPath, flatness: Double, segments: Int? = nil) -> [[SIMD2<Double>]] {
  var out: [[SIMD2<Double>]] = [], ring: [SIMD2<Double>] = []
  func close() { if ring.count > 1, ring.first == ring.last { ring.removeLast() }; if ring.count > 2 { out.append(ring) }; ring = [] }
  func curve(_ steps: Int, _ at: (Double) -> SIMD2<Double>) { for i in 1...steps { ring.append(at(Double(i) / Double(steps))) } }
  path.applyWithBlock { e in
    let p = e.pointee.points; func v(_ i: Int) -> SIMD2<Double> { SIMD2(Double(p[i].x), Double(p[i].y)) }
    let from = ring.last ?? .zero
    func steps(_ length: Double) -> Int { if let segments { return max(segments, 1) }; return max(2, min(24, Int((length / max(flatness, 1e-6)).squareRoot().rounded(.up)))) }
    switch e.pointee.type {
    case .moveToPoint: close(); ring = [v(0)]
    case .addLineToPoint: if v(0) != from { ring.append(v(0)) }
    case .addQuadCurveToPoint: let (a, b) = (v(0), v(1)); curve(steps(simd_length(a - from) + simd_length(b - a))) { t in let u = 1 - t; let x = from * (u * u) + a * (2 * u * t); return x + b * (t * t) }
    case .addCurveToPoint:
      let (a, b, c) = (v(0), v(1), v(2))
      curve(steps(simd_length(a - from) + simd_length(b - a) + simd_length(c - b))) { t in let u = 1 - t; let x = from * (u * u * u) + a * (3 * u * u * t); return x + b * (3 * u * t * t) + c * (t * t * t) }
    case .closeSubpath: let first = ring.first; close(); if let first { ring = [first] }
    @unknown default: break
    }
  }
  close(); return out
}
/// How a shape grows out of its outline: one outline after another from the back to the front, each at its place and drawn in by `inset`. `_SCNExtrusion` lets RealityKit use it.
public struct _ExtrusionSections {
  /// Which material a face takes, in SceneKit's order
  public enum Side: Int { case front, back, sides, frontChamfer, backChamfer }
  var outlines: [(inset: Double, at: float4x4)], between: [Side]
  /// `profile` runs from the face (0, 0) to the side (1, 1): how far from the face, how far out. Without one the edge is a quarter of a circle.
  public init(along frames: [float4x4], chamfer r: Float, front: Bool, back: Bool, profile: [SIMD2<Float>]?, steps: Int = 8) {
    let n = Swift.max(steps, 1), edge = profile ?? (0...n).map { let a = Float($0) / Float(n) * .pi / 2; return SIMD2(1 - cos(a), sin(a)) }
    func moved(_ f: float4x4, _ z: Float) -> float4x4 { var f = f; f.columns.3 += f.columns.2 * z; return f }
    (outlines, between) = ([], []); guard let first = frames.first, let last = frames.last else { return }
    if back, r > 0 { for p in edge { outlines.append((Double(r * (1 - p.y)), moved(first, r * p.x))); between.append(.backChamfer) } } else { outlines.append((0, first)); between.append(.sides) }
    between[between.count - 1] = .sides
    for f in frames.dropFirst().dropLast() { outlines.append((0, f)); between.append(.sides) }
    if front, r > 0 { for p in edge.reversed() { outlines.append((Double(r * (1 - p.y)), moved(last, -r * p.x))); between.append(.frontChamfer) } } else { outlines.append((0, last)); between.append(.sides) }
    between.removeLast()
  }
  static func straight(_ depth: Float, from z: Float, chamfer: CGFloat, mode: SCNChamferMode, profile: UIBezierPath?) -> Self {
    func at(_ z: Float) -> float4x4 { var m = matrix_identity_float4x4; m.columns.3.z = z; return m }
    // SceneKit's profiles run from the side (1, 0) to the face (0, 1).
    let edge = profile.map { lines($0.cgPath).reversed().map { SIMD2(1 - Float($0.y), Float($0.x)) } }.flatMap { $0.count > 1 ? $0 : nil }
    return .init(along: depth > 0 ? [at(z), at(z + depth)] : [at(z)], chamfer: min(Float(chamfer), depth / 2), front: mode != .back, back: mode != .front, profile: edge)
  }
  /// The points of an open path, for profiles
  public static func _points(_ path: CGPath, steps: Int) -> [SIMD2<Float>] { lines(path, steps: steps).map { SIMD2(Float($0.x), Float($0.y)) } }
}
private func lines(_ path: CGPath, steps n: Int = 8) -> [SIMD2<Double>] {
  var out: [SIMD2<Double>] = []
  path.applyWithBlock { e in
    let p = e.pointee.points; func v(_ i: Int) -> SIMD2<Double> { SIMD2(Double(p[i].x), Double(p[i].y)) }
    let from = out.last ?? .zero
    switch e.pointee.type {
    case .moveToPoint, .addLineToPoint: out.append(v(0))
    case .addQuadCurveToPoint: let (a, b) = (v(0), v(1)); for i in 1...n { let t = Double(i) / Double(n), u = 1 - t; let x = from * (u * u) + a * (2 * u * t); out.append(x + b * (t * t)) }
    case .addCurveToPoint: let (a, b, c) = (v(0), v(1), v(2)); for i in 1...n { let t = Double(i) / Double(n), u = 1 - t; let x = from * (u * u * u) + a * (3 * u * u * t); out.append(x + b * (3 * u * t * t) + c * (t * t * t)) }
    default: break
    }
  }
  return out
}
/// Front, back, sides and the two rounded edges, as far as there are any. One outline alone gives one flat face.
private func extrude(_ m: Mesh, _ path: CGPath, evenOdd: Bool, _ sections: _ExtrusionSections, flatness: Double, segments: Int? = nil) {
  let all = rings(path, flatness: flatness, segments: segments), box = path.boundingBoxOfPath, outlines = sections.outlines; guard let first = outlines.first, let last = outlines.last else { return }
  func place(_ p: SIMD2<Double>) -> SIMD2<Float> { SIMD2(Float((p.x - Double(box.minX)) / max(Double(box.width), 1e-9)), Float(1 - (p.y - Double(box.minY)) / max(Double(box.height), 1e-9))) }
  func at(_ p: SIMD2<Double>, _ f: float4x4) -> SIMD3<Float> { let v = f.columns.0 * Float(p.x) + f.columns.1 * Float(p.y) + f.columns.3; return SIMD3(v.x, v.y, v.z) }
  func inside(_ p: SIMD2<Double>) -> Bool { path.contains(CGPoint(x: p.x, y: p.y), using: evenOdd ? .evenOdd : .winding) }
  let size = max(Double(max(box.width, box.height)), 1e-6)
  // Every ring runs so that the shape is on its left.
  let shapes = all.map { ring -> [SIMD2<Double>] in
    // The side of the longest edge on which the shape is tells which way a ring runs.
    let longest = ring.indices.max { simd_length(ring[($0 + 1) % ring.count] - ring[$0]) < simd_length(ring[($1 + 1) % ring.count] - ring[$1]) }!
    let a = ring[longest], d = simd_normalize(ring[(longest + 1) % ring.count] - a), middle = (a + ring[(longest + 1) % ring.count]) / 2
    return inside(middle + SIMD2(-d.y, d.x) * (size * 1e-4)) ? ring : ring.reversed()
  }
  let normals = shapes.map { line in line.indices.map { i -> SIMD2<Double> in let d = simd_normalize(line[(i + 1) % line.count] - line[i]); return SIMD2(d.y, -d.x) } }
  func drawn(_ r: Int, in inset: Double) -> [SIMD2<Double>] {
    if inset == 0 { return shapes[r] }; let n = normals[r]
    return shapes[r].indices.map { i in let a = n[(i + n.count - 1) % n.count], b = n[i], m = (a + b) / max(1 + simd_dot(a, b), 0.25); return shapes[r][i] - m * inset }
  }
  for isFront in outlines.count > 1 ? [true, false] : [true] {
    m.part(); let (inset, f) = isFront ? last : first, z = simd_normalize(SIMD3(f.columns.2.x, f.columns.2.y, f.columns.2.z)), n = isFront ? z : -z
    // Thin parts that are drawn in by more than their width turn inside out, and are left away.
    fill(inset == 0 ? all : shapes.indices.map { drawn($0, in: inset) }, inset == 0 ? evenOdd ? .evenOdd : .any : .left) { a, b, c in
      let (i, j, k) = (m.add(at(a, f), n, place(a)), m.add(at(b, f), n, place(b)), m.add(at(c, f), n, place(c)))
      if isFront { m.face(i, j, k) } else { m.face(i, k, j) }
    }
  }
  guard outlines.count > 1 else { return }
  let used = Set(sections.between), gaps = sections.between.count
  for side in [_ExtrusionSections.Side.sides, .frontChamfer, .backChamfer] {
    m.part(); guard used.contains(side) else { continue }
    let mine = (0..<gaps).filter { sections.between[$0] == side }
    for r in shapes.indices {
      let count = shapes[r].count, rows = outlines.map { o in drawn(r, in: o.inset).map { at($0, o.at) } }
      /// Which way the strip between two outlines faces at an edge
      func way(_ g: Int, _ i: Int) -> SIMD3<Float> { let j = (i + 1) % count, n = simd_cross(rows[g + 1][j] - rows[g][i], rows[g + 1][i] - rows[g][j]), l = simd_length(n); return l > 1e-20 ? n / l : .zero }
      let ways = mine.map { g in (0..<count).map { way(g, $0) } }
      for (k, g) in mine.enumerated() {
        for i in 0..<count {
          let n = ways[k][i], before = (i + count - 1) % count, after = (i + 1) % count; if n == .zero { continue }
          func normal(_ up: Int, _ beside: Int) -> SIMD3<Float> {
            var sum = n; let next = mine.indices.contains(k + up) && mine[k + up] == g + up
            for other in [ways[k][beside], next ? ways[k + up][i] : .zero, next ? ways[k + up][beside] : .zero] where simd_dot(n, other) > 0.8 { sum += other }; return simd_normalize(sum)
          }
          let u = Float(i) / Float(count), v = Float(i + 1) / Float(count), low = 1 - Float(k) / Float(mine.count), high = 1 - Float(k + 1) / Float(mine.count)
          let a = m.add(rows[g][i], normal(-1, before), [u, low]), b = m.add(rows[g][after], normal(-1, after), [v, low]), c = m.add(rows[g + 1][after], normal(1, after), [v, high]), d = m.add(rows[g + 1][i], normal(1, before), [u, high])
          m.face(a, b, c); m.face(a, c, d)
        }
      }
    }
  }
  while let end = m.parts.last, end.faces.isEmpty, m.parts.count > 3 { m.parts.removeLast() }
}
/// RealityKit's extruded shapes
open class _SCNExtrusion: SCNGeometry {
  let path: CGPath, sections: _ExtrusionSections, evenOdd: Bool, segments: Int
  public init(path: CGPath, evenOdd: Bool, sections: _ExtrusionSections, segments: Int) { (self.path, self.sections, self.evenOdd, self.segments) = (path, sections, evenOdd, segments); super.init(); reshape() }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { _SCNExtrusion(path: path, evenOdd: evenOdd, sections: sections, segments: segments).taking(self) }
  override func build(_ m: Mesh) { extrude(m, path, evenOdd: evenOdd, sections, flatness: 1, segments: segments) }
}

open class SCNShape: SCNGeometry {
  open var path: UIBezierPath? { didSet { reshape() } }
  open var extrusionDepth: CGFloat = 1 { didSet { resized("extrusionDepth", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["extrusionDepth": \.extrusionDepth][name]) }
  open var chamferRadius: CGFloat = 0 { didSet { reshape() } }
  open var chamferMode = SCNChamferMode.both { didSet { reshape() } }
  open var chamferProfile: UIBezierPath? { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(path: UIBezierPath?, extrusionDepth: CGFloat) { self.init(); (self.path, self.extrusionDepth) = (path, extrusionDepth) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNShape(path: path, extrusionDepth: extrusionDepth); (c.chamferRadius, c.chamferMode, c.chamferProfile) = (chamferRadius, chamferMode, chamferProfile); return c.taking(self) }
  override func build(_ m: Mesh) {
    guard let path else { return }
    extrude(m, path.cgPath, evenOdd: path.usesEvenOddFillRule, .straight(Float(extrusionDepth), from: -Float(extrusionDepth) / 2, chamfer: chamferRadius, mode: chamferMode, profile: chamferProfile), flatness: min(0.6, Double(max(path.bounds.width, path.bounds.height)) / 100))
  }
}

/// Its origin is the lower left corner of the first line's box, and it grows towards the viewer.
open class SCNText: SCNGeometry {
  open var string: Any? { didSet { reshape() } }
  open var extrusionDepth: CGFloat = 1 { didSet { resized("extrusionDepth", oldValue) } }
  override func size(_ name: String) -> Size? { Size(self, ["extrusionDepth": \.extrusionDepth][name]) }
  open var font: UIFont! = UIFont.systemFont(ofSize: 36) { didSet { reshape() } }
  open var isWrapped = false { didSet { reshape() } }
  open var containerFrame = CGRect.zero { didSet { reshape() } }
  open var truncationMode = "none"
  open var alignmentMode = "natural" { didSet { reshape() } }
  open var flatness: CGFloat = 0.6 { didSet { reshape() } }
  open var chamferRadius: CGFloat = 0 { didSet { reshape() } }
  open var chamferProfile: UIBezierPath? { didSet { reshape() } }
  public override init() { super.init() }
  public convenience init(string: Any?, extrusionDepth: CGFloat) { self.init(); (self.string, self.extrusionDepth) = (string, extrusionDepth) }
  public required init?(coder: NSCoder) { nil }
  override func duplicate() -> SCNGeometry { let c = SCNText(string: string, extrusionDepth: extrusionDepth); (c.font, c.isWrapped, c.containerFrame, c.alignmentMode, c.flatness) = (font, isWrapped, containerFrame, alignmentMode, flatness); (c.chamferRadius, c.chamferProfile) = (chamferRadius, chamferProfile); return c.taking(self) }
  open var textSize: CGSize { let b = mesh.box; return CGSize(width: Double(b.max.x - b.min.x), height: Double(b.max.y - b.min.y)) }

  /// The letters as one path. They can be made larger, because small letters have rough outlines.
  public func _outline(times k: CGFloat = 1) -> CGPath {
    let plain = self.font ?? UIFont.systemFont(ofSize: 36), font = k == 1 ? plain : plain.withSize(plain.pointSize * k), containerFrame = k == 1 ? self.containerFrame : self.containerFrame.applying(CGAffineTransform(scaleX: k, y: k)), all = CGMutablePath(), ct = CTFontCreateWithName(font.fontName as NSString, font.pointSize, nil)
    let text = (string as? NSAttributedString).map { NSMutableAttributedString(attributedString: $0) } ?? NSMutableAttributedString(string: string.map { "\($0)" } ?? "")
    guard text.length > 0 else { return all }
    text.enumerateAttribute(.font, in: NSRange(location: 0, length: text.length)) { value, range, _ in
      let f = (value as? UIFont).map { CTFontCreateWithName($0.fontName as NSString, $0.pointSize * k, nil) } ?? ct
      text.addAttribute(NSAttributedString.Key(kCTFontAttributeName as! String), value: f, range: range)
    }
    let setter = CTTypesetterCreateWithAttributedString(text), wide = isWrapped && containerFrame.width > 0 ? Double(containerFrame.width) : 1e7
    let step = Double(font.ascender - font.descender + font.leading), words = text.string as NSString
    var at = 0, lines: [(CTLine, Double)] = []
    while at < text.length {
      let hard = words.range(of: "\n", options: [], range: NSRange(location: at, length: text.length - at)).location, end = hard == NSNotFound ? text.length : hard
      let count = max(min(CTTypesetterSuggestLineBreak(setter, at, wide), end - at), end == at ? 0 : 1)
      let line = CTTypesetterCreateLine(setter, CFRange(location: at, length: count)); lines.append((line, CTLineGetTypographicBounds(line, nil, nil, nil)))
      at += count; if at == hard { at += 1 }
    }
    let widest = containerFrame.width > 0 ? Double(containerFrame.width) : lines.map(\.1).max() ?? 0
    var y = containerFrame.height > 0 ? Double(containerFrame.maxY) - Double(font.ascender) : Double(lines.count - 1) * step - Double(font.descender)
    for (line, width) in lines {
      let x = Double(containerFrame.minX) + (alignmentMode == "center" ? (widest - width) / 2 : alignmentMode == "right" ? widest - width : 0)
      for run in CTLineGetGlyphRuns(line) as! [CTRun] {
        let n = CTRunGetGlyphCount(run); var glyphs = [CGGlyph](repeating: 0, count: n), places = [CGPoint](repeating: .zero, count: n)
        CTRunGetGlyphs(run, CFRange(location: 0, length: n), &glyphs); CTRunGetPositions(run, CFRange(location: 0, length: n), &places)
        let f = (CTRunGetAttributes(run) as NSDictionary)[kCTFontAttributeName] as! CTFont? ?? ct
        for (glyph, place) in zip(glyphs, places) { if let p = CTFontCreatePathForGlyph(f, glyph, nil) { all.addPath(p, transform: CGAffineTransform(translationX: CGFloat(x) + place.x, y: CGFloat(y) + place.y)) } }
      }
      y -= step
    }
    return all
  }
  override func build(_ m: Mesh) {
    extrude(m, _outline(), evenOdd: false, .straight(Float(extrusionDepth), from: 0, chamfer: chamferRadius, mode: .both, profile: chamferProfile), flatness: Double(flatness))
  }
}
