import Foundation

// Model I/O's meshes in Metal's buffers

public struct MTKModelError: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let domain = Self(rawValue: "MTKModelErrorDomain"), key = Self(rawValue: "MTKModelErrorKey")
}
private func error(_ what: String) -> NSError { NSError(domain: MTKModelError.domain.rawValue, code: 0, userInfo: [NSLocalizedDescriptionKey: what, MTKModelError.key.rawValue: what]) }

public final class MTKMeshBufferAllocator: NSObject, MDLMeshBufferAllocator, @unchecked Sendable {
  public let device: any MTLDevice
  public init(device: any MTLDevice) { self.device = device }
  public func newZone(_ capacity: Int) -> any MDLMeshBufferZone { Zone(self, capacity) }
  public func newZoneForBuffers(withSize sizes: [NSNumber], andType types: [NSNumber]) -> any MDLMeshBufferZone { Zone(self, sizes.reduce(0) { $0 + $1.intValue }) }
  public func newBuffer(_ length: Int, type: MDLMeshBufferType) -> any MDLMeshBuffer { MTKMeshBuffer(self, length, type) }
  public func newBuffer(with data: Data, type: MDLMeshBufferType) -> any MDLMeshBuffer { let b = MTKMeshBuffer(self, data.count, type); b.fill(data, offset: 0); return b }
  public func newBuffer(from zone: (any MDLMeshBufferZone)?, length: Int, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(length, type: type) }
  public func newBuffer(from zone: (any MDLMeshBufferZone)?, data: Data, type: MDLMeshBufferType) -> (any MDLMeshBuffer)? { newBuffer(with: data, type: type) }
  final class Zone: NSObject, MDLMeshBufferZone {
    let allocator: any MDLMeshBufferAllocator, capacity: Int
    init(_ a: any MDLMeshBufferAllocator, _ n: Int) { allocator = a; capacity = n }
  }
}
public final class MTKMeshBuffer: NSObject, MDLMeshBuffer, @unchecked Sendable {
  public let buffer: any MTLBuffer, type: MDLMeshBufferType, length: Int, offset = 0
  public let allocator: any MDLMeshBufferAllocator
  init(_ a: MTKMeshBufferAllocator, _ n: Int, _ t: MDLMeshBufferType) { allocator = a; length = n; type = t; buffer = a.device.makeBuffer(length: max(n, 16), options: [])! }
  public func fill(_ data: Data, offset: Int) { let n = min(data.count, length - offset); if offset >= 0, n > 0 { data.withUnsafeBytes { (buffer.contents() + offset).copyMemory(from: $0.baseAddress!, byteCount: n) } } }
  public func map() -> MDLMeshBufferMap { MDLMeshBufferMap(bytes: buffer.contents()) { _ = self } }
  public var zone: any MDLMeshBufferZone { MTKMeshBufferAllocator.Zone(allocator, length) }
}

public final class MTKSubmesh: NSObject, @unchecked Sendable {
  public let primitiveType: MTLPrimitiveType, indexType: MTLIndexType, indexBuffer: MTKMeshBuffer, indexCount: Int
  public var name: String
  public private(set) weak var mesh: MTKMesh?
  init(_ s: MDLSubmesh, _ m: MTKMesh) throws {
    let kinds: [MDLGeometryType: MTLPrimitiveType] = [.points: .point, .lines: .line, .triangles: .triangle, .triangleStrips: .triangleStrip]
    guard let kind = kinds[s.geometryType] else { throw error("Metal can't draw faces with four or more corners.") }
    guard s.indexType == .uInt16 || s.indexType == .uInt32, let b = s.indexBuffer as? MTKMeshBuffer else { throw error("The submesh's indices must be in an MTKMeshBuffer, in 16 or 32 bits.") }
    primitiveType = kind; indexType = s.indexType == .uInt16 ? .uint16 : .uint32; indexBuffer = b; indexCount = s.indexCount; name = s.name; mesh = m
  }
}
public final class MTKMesh: NSObject, @unchecked Sendable {
  public let vertexBuffers: [MTKMeshBuffer], vertexDescriptor: MDLVertexDescriptor, vertexCount: Int
  public private(set) var submeshes: [MTKSubmesh] = []
  public var name: String
  public init(mesh: MDLMesh, device: any MTLDevice) throws {
    let buffers = mesh.vertexBuffers.compactMap { $0 as? MTKMeshBuffer }
    guard buffers.count == mesh.vertexBuffers.count else { throw error("The mesh's vertices must be in buffers of an MTKMeshBufferAllocator.") }
    vertexBuffers = buffers; vertexDescriptor = mesh.vertexDescriptor; vertexCount = mesh.vertexCount; name = mesh.name
    super.init()
    submeshes = try (mesh.submeshes ?? []).compactMap { $0 as? MDLSubmesh }.map { try MTKSubmesh($0, self) }
  }
  public class func newMeshes(asset: MDLAsset, device: any MTLDevice) throws -> (modelIOMeshes: [MDLMesh], metalKitMeshes: [MTKMesh]) {
    let all = asset.childObjects(of: MDLMesh.self).map { $0 as! MDLMesh }
    return (all, try all.map { try MTKMesh(mesh: $0, device: device) })
  }
}

private let formats: [(MDLVertexFormat, MTLVertexFormat)] = [
  (.uChar, .uchar), (.uChar2, .uchar2), (.uChar3, .uchar3), (.uChar4, .uchar4),
  (.uCharNormalized, .ucharNormalized), (.uChar2Normalized, .uchar2Normalized), (.uChar3Normalized, .uchar3Normalized), (.uChar4Normalized, .uchar4Normalized),
  (.char, .char), (.char2, .char2), (.char3, .char3), (.char4, .char4),
  (.charNormalized, .charNormalized), (.char2Normalized, .char2Normalized), (.char3Normalized, .char3Normalized), (.char4Normalized, .char4Normalized),
  (.uShort, .ushort), (.uShort2, .ushort2), (.uShort3, .ushort3), (.uShort4, .ushort4),
  (.uShortNormalized, .ushortNormalized), (.uShort2Normalized, .ushort2Normalized), (.uShort3Normalized, .ushort3Normalized), (.uShort4Normalized, .ushort4Normalized),
  (.short, .short), (.short2, .short2), (.short3, .short3), (.short4, .short4),
  (.shortNormalized, .shortNormalized), (.short2Normalized, .short2Normalized), (.short3Normalized, .short3Normalized), (.short4Normalized, .short4Normalized),
  (.uInt, .uint), (.uInt2, .uint2), (.uInt3, .uint3), (.uInt4, .uint4),
  (.int, .int), (.int2, .int2), (.int3, .int3), (.int4, .int4),
  (.half, .half), (.half2, .half2), (.half3, .half3), (.half4, .half4),
  (.float, .float), (.float2, .float2), (.float3, .float3), (.float4, .float4),
  (.uInt1010102Normalized, .uint1010102Normalized), (.int1010102Normalized, .int1010102Normalized),
]
public func MTKMetalVertexFormatFromModelIO(_ f: MDLVertexFormat) -> MTLVertexFormat { formats.first { $0.0 == f }?.1 ?? .invalid }
public func MTKModelIOVertexFormatFromMetal(_ f: MTLVertexFormat) -> MDLVertexFormat { formats.first { $0.1 == f }?.0 ?? .invalid }
public func MTKMetalVertexDescriptorFromModelIOWithError(_ d: MDLVertexDescriptor) throws -> MTLVertexDescriptor {
  let out = MTLVertexDescriptor()
  for (i, a) in d.attributes.enumerated() {
    guard let a = a as? MDLVertexAttribute, a.format != .invalid else { continue }
    let f = MTKMetalVertexFormatFromModelIO(a.format)
    guard f != .invalid, i < 31, a.bufferIndex < 31 else { throw error("The attribute \(a.name) has a format that Metal doesn't know.") }
    out.attributes[i].format = f; out.attributes[i].offset = a.offset; out.attributes[i].bufferIndex = a.bufferIndex
    out.layouts[a.bufferIndex].stride = (d.layouts[a.bufferIndex] as? MDLVertexBufferLayout)?.stride ?? 0
  }
  return out
}
public func MTKMetalVertexDescriptorFromModelIO(_ d: MDLVertexDescriptor) -> MTLVertexDescriptor? { try? MTKMetalVertexDescriptorFromModelIOWithError(d) }
/// Attributes have no names yet: the app sets them.
public func MTKModelIOVertexDescriptorFromMetal(_ d: MTLVertexDescriptor) -> MDLVertexDescriptor {
  let out = MDLVertexDescriptor()
  for i in 0..<31 {
    out.layouts[i] = MDLVertexBufferLayout(stride: d.layouts[i].stride)
    if d.attributes[i].format != .invalid { out.attributes[i] = MDLVertexAttribute(name: "", format: MTKModelIOVertexFormatFromMetal(d.attributes[i].format), offset: d.attributes[i].offset, bufferIndex: d.attributes[i].bufferIndex) }
  }
  return out
}
public func MTKModelIOVertexDescriptorFromMetalWithError(_ d: MTLVertexDescriptor) throws -> MDLVertexDescriptor { MTKModelIOVertexDescriptorFromMetal(d) }

extension MTKTextureLoader {
  public func newTexture(texture t: MDLTexture, options: [Option: Any]? = nil) throws -> any MTLTexture {
    var options = options ?? [:]; if t.isCube, options[.cubeLayout] == nil { options[.cubeLayout] = CubeLayout.vertical }
    guard let image = t.imageFromTexture()?.takeRetainedValue() else { throw NSError(domain: Error.domain.rawValue, code: 0, userInfo: [NSLocalizedDescriptionKey: "The texture \(t.name) has no pixels that can be read."]) }
    let out = try newTexture(cgImage: image, options: options); out.label = t.name; return out
  }
  public func newTexture(texture t: MDLTexture, options: [Option: Any]? = nil, completionHandler done: @escaping Callback) { do { done(try newTexture(texture: t, options: options), nil) } catch { done(nil, error) } }
}
