import Metal
import SceneKit
import simd

/// A mesh whose bytes the app lays out and writes itself. Models that show it follow when the bytes change.
@MainActor public final class LowLevelMesh: @unchecked Sendable {
  public enum VertexSemantic: Hashable, Sendable { case position, normal, tangent, bitangent, color, uv0, uv1, uv2, uv3, uv4, uv5, uv6, uv7, unspecified }
  public struct Attribute: Hashable, Sendable {
    public var semantic: VertexSemantic, format: MTLVertexFormat, layoutIndex: Int, offset: Int
    public init(semantic: VertexSemantic, format: MTLVertexFormat, layoutIndex: Int = 0, offset: Int) { self.semantic = semantic; self.format = format; self.layoutIndex = layoutIndex; self.offset = offset }
  }
  public struct Layout: Hashable, Sendable {
    public var bufferIndex: Int, bufferOffset: Int, bufferStride: Int
    public init(bufferIndex: Int, bufferOffset: Int = 0, bufferStride: Int) { self.bufferIndex = bufferIndex; self.bufferOffset = bufferOffset; self.bufferStride = bufferStride }
  }
  public struct Descriptor: Sendable {
    public var vertexCapacity: Int, vertexAttributes: [Attribute], vertexLayouts: [Layout], indexCapacity: Int, indexType: MTLIndexType
    public init(vertexCapacity: Int = 0, vertexAttributes: [Attribute] = [], vertexLayouts: [Layout] = [], indexCapacity: Int = 0, indexType: MTLIndexType = .uint32) {
      self.vertexCapacity = vertexCapacity; self.vertexAttributes = vertexAttributes; self.vertexLayouts = vertexLayouts; self.indexCapacity = indexCapacity; self.indexType = indexType
    }
    public static var maxVertexBufferCount: Int { 8 }
    public var vertexBufferCount: Int { (vertexLayouts.map(\.bufferIndex).max() ?? -1) + 1 }
  }
  public struct Part: Sendable {
    /// In bytes from the start of the indices
    public var indexOffset: Int, indexCount: Int, topology: MTLPrimitiveType, materialIndex: Int, bounds: BoundingBox
    public init(indexOffset: Int = 0, indexCount: Int, topology: MTLPrimitiveType = .triangle, materialIndex: Int = 0, bounds: BoundingBox) {
      self.indexOffset = indexOffset; self.indexCount = indexCount; self.topology = topology; self.materialIndex = materialIndex; self.bounds = bounds
    }
  }
  public struct PartsCollection: MutableCollection, RandomAccessCollection, Sendable {
    private var all: [Part] = []
    init() {}
    public var startIndex: Int { 0 }
    public var endIndex: Int { all.count }
    public subscript(i: Int) -> Part { get { all[i] } set { all[i] = newValue } }
    public mutating func append(_ part: Part) { all.append(part) }
    public mutating func append<S: Sequence>(contentsOf parts: S) where S.Element == Part { all.append(contentsOf: parts) }
    public mutating func replaceAll<S: Sequence>(_ parts: S) where S.Element == Part { all = Array(parts) }
    public mutating func removeAll() { all = [] }
  }

  public let descriptor: Descriptor
  public var parts = PartsCollection() { didSet { changed() } }
  public var vertexCapacity: Int { descriptor.vertexCapacity }
  public var indexCapacity: Int { descriptor.indexCapacity }
  private var vertices: [UnsafeMutableRawBufferPointer] = [], indices: UnsafeMutableRawBufferPointer
  private struct Follower { weak var mesh: MeshResource? }
  private var followers: [Follower] = [], waits = false

  public init(descriptor d: Descriptor) throws {
    guard d.vertexCapacity > 0, d.indexCapacity > 0 else { throw MeshError("a mesh needs room for vertices and indices") }
    guard d.vertexAttributes.contains(where: { $0.semantic == .position }) else { throw MeshError("a mesh needs positions") }
    for a in d.vertexAttributes {
      guard d.vertexLayouts.indices.contains(a.layoutIndex) else { throw MeshError("an attribute names a layout that isn't there") }
      guard let size = a.format.bytes else { throw MeshError("this vertex format isn't supported") }
      let l = d.vertexLayouts[a.layoutIndex]; guard a.offset >= 0, l.bufferIndex >= 0, l.bufferOffset >= 0, a.offset + size <= l.bufferStride else { throw MeshError("an attribute doesn't fit into its layout") }
    }
    descriptor = d
    func room(_ n: Int) -> UnsafeMutableRawBufferPointer { let b = UnsafeMutableRawBufferPointer.allocate(byteCount: Swift.max(n, 1), alignment: 16); b.initializeMemory(as: UInt8.self, repeating: 0); return b }
    indices = room(d.indexCapacity * (d.indexType == .uint16 ? 2 : 4))
    vertices = (0..<d.vertexBufferCount).map { i in room(d.vertexLayouts.filter { $0.bufferIndex == i }.map { $0.bufferOffset + $0.bufferStride * d.vertexCapacity }.max() ?? 0) }
  }
  deinit { vertices.forEach { $0.deallocate() }; indices.deallocate() }

  // MARK: Bytes
  public func withUnsafeBytes<R>(bufferIndex: Int, _ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(UnsafeRawBufferPointer(vertices[bufferIndex])) }
  public func withUnsafeMutableBytes<R>(bufferIndex: Int, _ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { defer { changed() }; return try body(vertices[bufferIndex]) }
  public func withUnsafeIndices<R>(_ body: (UnsafeRawBufferPointer) throws -> R) rethrows -> R { try body(UnsafeRawBufferPointer(indices)) }
  public func withUnsafeMutableIndices<R>(_ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { defer { changed() }; return try body(indices) }
  public func replaceUnsafeMutableBytes<R>(bufferIndex: Int, _ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { try withUnsafeMutableBytes(bufferIndex: bufferIndex, body) }
  public func replaceUnsafeMutableIndices<R>(_ body: (UnsafeMutableRawBufferPointer) throws -> R) rethrows -> R { try withUnsafeMutableIndices(body) }

  /// Metal's side gets a buffer of its own. What the commands write there arrives here when they are done.
  private func buffer(_ bytes: UnsafeMutableRawBufferPointer, _ commands: any MTLCommandBuffer, writes: Bool) -> any MTLBuffer {
    guard let b = commands.device.makeBuffer(bytes: bytes.baseAddress!, length: bytes.count, options: .storageModeShared) else { fatalError("There is no memory for a mesh of \(bytes.count) bytes") }
    if writes {
      nonisolated(unsafe) let b = b, bytes = bytes
      commands.addCompletedHandler { @Sendable _ in DispatchQueue.main.async { bytes.copyMemory(from: UnsafeRawBufferPointer(start: b.contents(), count: bytes.count)); self.changed() } }
    }
    return b
  }
  public func read(bufferIndex: Int, using commands: any MTLCommandBuffer) -> any MTLBuffer { buffer(vertices[bufferIndex], commands, writes: false) }
  public func readIndices(using commands: any MTLCommandBuffer) -> any MTLBuffer { buffer(indices, commands, writes: false) }
  public func replace(bufferIndex: Int, using commands: any MTLCommandBuffer) -> any MTLBuffer { buffer(vertices[bufferIndex], commands, writes: true) }
  public func replaceIndices(using commands: any MTLCommandBuffer) -> any MTLBuffer { buffer(indices, commands, writes: true) }

  // MARK: What is drawn
  private func values(_ kind: VertexSemantic) -> [SIMD4<Float>]? {
    guard let a = descriptor.vertexAttributes.first(where: { $0.semantic == kind }) else { return nil }
    let l = descriptor.vertexLayouts[a.layoutIndex], from = UnsafeRawBufferPointer(vertices[l.bufferIndex])
    return (0..<vertexCapacity).map { a.format.read(from, l.bufferOffset + $0 * l.bufferStride + a.offset) }
  }
  func contents() -> MeshResource.Contents {
    let points = values(.position) ?? [], normals = values(.normal), uv = values(.uv0)
    let list = descriptor.indexType == .uint16 ? indices.bindMemory(to: UInt16.self).map(UInt32.init) : Array(indices.bindMemory(to: UInt32.self)), size = descriptor.indexType == .uint16 ? 2 : 4
    var pieces: [MeshResource.Part] = []
    for (i, part) in parts.enumerated() {
      let from = part.indexOffset / size; guard from >= 0, part.indexCount > 0, from + part.indexCount <= list.count else { continue }
      var corners = Array(list[from..<from + part.indexCount])
      switch part.topology {
      case .triangle: corners.removeLast(corners.count % 3)
      case .triangleStrip:
        guard corners.count > 2 else { continue }
        var all: [UInt32] = []
        for k in 0..<corners.count - 2 { let (a, b, c) = (corners[k], corners[k + 1], corners[k + 2]); all += k % 2 == 0 ? [a, b, c] : [b, a, c] }
        corners = all
      default: continue  // points and lines have no surface
      }
      var valid: [UInt32] = []
      for t in stride(from: 0, to: corners.count, by: 3) where Swift.max(corners[t], corners[t + 1], corners[t + 2]) < points.count { valid += corners[t..<t + 3] }
      // Only the vertices that this part uses
      var place: [UInt32: UInt32] = [:], used: [Int] = []
      let new = valid.map { c -> UInt32 in if let p = place[c] { return p }; let p = UInt32(used.count); place[c] = p; used.append(Int(c)); return p }
      guard !new.isEmpty else { continue }
      var piece = MeshResource.Part(id: "MeshPart-\(i)", materialIndex: part.materialIndex)
      func three(_ v: SIMD4<Float>) -> SIMD3<Float> { SIMD3(v.x, v.y, v.z) }
      piece.positions = MeshBuffer(used.map { three(points[$0]) }); piece.triangleIndices = MeshBuffer(new)
      if let normals { piece.normals = MeshBuffer(used.map { three(normals[$0]) }) }
      if let uv { piece.textureCoordinates = MeshBuffer(used.map { SIMD2(uv[$0].x, uv[$0].y) }) }
      pieces.append(piece)
    }
    var all = MeshResource.Contents(); all.models = [.init(id: "MeshModel", parts: pieces)]; all.instances = [.init(id: "MeshModel-0", model: "MeshModel")]; return all
  }
  var box: BoundingBox { parts.reduce(.empty) { $0.union($1.bounds) } }

  func follow(_ mesh: MeshResource) { followers.removeAll { $0.mesh == nil }; followers.append(Follower(mesh: mesh)) }
  /// Several changes in a row are shown once.
  private func changed() {
    guard !waits, followers.contains(where: { $0.mesh != nil }) else { return }
    waits = true
    DispatchQueue.main.async { [self] in waits = false; for f in followers { f.mesh?.readAgain() } }
  }
}
extension MeshResource {
  public convenience init(from mesh: LowLevelMesh) throws {
    let all = mesh.contents()
    if all.models.first?.parts.isEmpty ?? true { self.init(SCNGeometry(sources: [SCNGeometrySource(vertices: [])], elements: [])) } else { let b = try Self.build(all); self.init(b.geometry, materials: b.count) }
    source = mesh; mesh.follow(self); bounds = mesh.box
  }
  /// The mesh that this one shows, if it was made from one
  public var lowLevelMesh: LowLevelMesh? { source }
  public func replace(with mesh: LowLevelMesh) throws { source = mesh; mesh.follow(self); readAgain() }
  fileprivate func readAgain() {
    guard let source else { return }
    let all = source.contents(); let parts = all.models.first?.parts
    if parts?.isEmpty ?? true { geometry = SCNGeometry(sources: [SCNGeometrySource(vertices: [])], elements: []) } else if let b = try? Self.build(all) { geometry = b.geometry; expectedMaterialCount = b.count } else { return }
    bounds = source.box
    shownOn = shownOn.filter { $0.value() }
  }
}

extension MTLVertexFormat {
  /// How a format is stored: numbers, bytes of each, signed, whether it stands for 0 to 1 (or -1 to 1), and whether it is a floating point one
  private var shape: (count: Int, size: Int, signed: Bool, unit: Bool, float: Bool)? {
    switch self {
    case .float: (1, 4, true, false, true); case .float2: (2, 4, true, false, true); case .float3: (3, 4, true, false, true); case .float4: (4, 4, true, false, true)
    case .half2: (2, 2, true, false, true); case .half3: (3, 2, true, false, true); case .half4: (4, 2, true, false, true)
    case .uchar2Normalized: (2, 1, false, true, false); case .uchar3Normalized: (3, 1, false, true, false); case .uchar4Normalized: (4, 1, false, true, false)
    case .char2Normalized: (2, 1, true, true, false); case .char3Normalized: (3, 1, true, true, false); case .char4Normalized: (4, 1, true, true, false)
    case .ushort2Normalized: (2, 2, false, true, false); case .ushort3Normalized: (3, 2, false, true, false); case .ushort4Normalized: (4, 2, false, true, false)
    case .short2Normalized: (2, 2, true, true, false); case .short3Normalized: (3, 2, true, true, false); case .short4Normalized: (4, 2, true, true, false)
    case .uchar4: (4, 1, false, false, false); case .ushort4: (4, 2, false, false, false); case .uint: (1, 4, false, false, false); case .uint4: (4, 4, false, false, false)
    default: nil
    }
  }
  fileprivate var bytes: Int? { shape.map { $0.count * $0.size } }
  fileprivate func read(_ b: UnsafeRawBufferPointer, _ at: Int) -> SIMD4<Float> {
    var out = SIMD4<Float>(0, 0, 0, 1); guard let s = shape else { return out }
    func get<T>(_ i: Int, _: T.Type) -> T { b.loadUnaligned(fromByteOffset: at + i * s.size, as: T.self) }
    for i in 0..<s.count {
      if s.float { out[i] = s.size == 4 ? get(i, Float.self) : Float(get(i, Float16.self)); continue }
      switch (s.size, s.signed) {
      case (1, false): out[i] = Float(get(i, UInt8.self)) / (s.unit ? 255 : 1)
      case (1, true): out[i] = Swift.max(-1, Float(get(i, Int8.self)) / 127)
      case (2, false): out[i] = Float(get(i, UInt16.self)) / (s.unit ? 65535 : 1)
      case (2, true): out[i] = Swift.max(-1, Float(get(i, Int16.self)) / 32767)
      default: out[i] = Float(get(i, UInt32.self))
      }
    }
    return out
  }
}
