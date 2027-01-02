import Metal
import RealityKit
import UIKit

struct Vertex { var position: SIMD3<Float>, normal: SIMD3<Float>, uv: SIMD2<Float> }

@main struct LowLevelMeshTests {
  @MainActor static func main() async throws {
    let layout = [LowLevelMesh.Attribute(semantic: .position, format: .float3, offset: 0), .init(semantic: .normal, format: .float3, offset: 16), .init(semantic: .uv0, format: .float2, offset: 32)]
    let d = LowLevelMesh.Descriptor(vertexCapacity: 8, vertexAttributes: layout, vertexLayouts: [.init(bufferIndex: 0, bufferStride: MemoryLayout<Vertex>.stride)], indexCapacity: 12, indexType: .uint16)
    let low = try LowLevelMesh(descriptor: d)
    func quad(_ z: Float) {
      low.withUnsafeMutableBytes(bufferIndex: 0) { b in
        let v = b.bindMemory(to: Vertex.self)
        for (i, p) in [SIMD2<Float>(-1, -1), [1, -1], [1, 1], [-1, 1]].enumerated() { v[i] = Vertex(position: [p.x, p.y, z], normal: [0, 0, 1], uv: (p + 1) / 2) }
      }
    }
    quad(0)
    low.withUnsafeMutableIndices { b in for (i, x) in [UInt16(0), 1, 2, 0, 2, 3, 0, 1, 3, 2].enumerated() { b.storeBytes(of: x, toByteOffset: i * 2, as: UInt16.self) } }
    let box = BoundingBox(min: [-1, -1, 0], max: [1, 1, 0])
    low.parts.replaceAll([.init(indexCount: 6, bounds: box), .init(indexOffset: 12, indexCount: 4, topology: .triangleStrip, materialIndex: 1, bounds: box)])
    let mesh = try MeshResource(from: low), parts = mesh.contents.models.first!.parts
    same(mesh.expectedMaterialCount, 2, "materials"); same(mesh.bounds, box, "bounds")
    same(parts.count, 2, "parts"); same(parts.map(\.positions.count), [4, 4], "both parts' corners")
    same(parts.map { $0.triangleIndices?.count ?? 0 }, [6, 6], "four triangles"); same(parts.map(\.materialIndex), [0, 1], "their materials")
    // Changes arrive in what shows the mesh
    let e = ModelEntity(mesh: mesh, materials: [UnlitMaterial(color: .red)])
    quad(3)
    for _ in 0..<20 where mesh.contents.models.first?.parts.first?.positions[0].z != 3 { try await Task.sleep(nanoseconds: 10_000_000) }
    same(mesh.contents.models.first?.parts.first?.positions[0].z ?? 0, 3, "moved"); same(e.model?.mesh === mesh, true, "the same mesh")
    // Metal's way
    let device = MTLCreateSystemDefaultDevice()!, commands = device.makeCommandQueue()!.makeCommandBuffer()!
    let b = low.replace(bufferIndex: 0, using: commands); b.contents().storeBytes(of: 7, toByteOffset: 8, as: Float.self); commands.commit()
    for _ in 0..<50 where low.withUnsafeBytes(bufferIndex: 0, { $0.load(fromByteOffset: 8, as: Float.self) }) != 7 { try await Task.sleep(nanoseconds: 10_000_000) }
    same(low.withUnsafeBytes(bufferIndex: 0) { $0.load(fromByteOffset: 8, as: Float.self) }, 7, "written by Metal")
    // What can't be
    var bad = d; bad.vertexAttributes[2].offset = 4000; check((try? LowLevelMesh(descriptor: bad)) == nil, "outside of its layout")
    bad = d; bad.vertexAttributes.removeFirst(); check((try? LowLevelMesh(descriptor: bad)) == nil, "without positions")
    low.parts.removeAll(); check((try? MeshResource(from: low)) != nil, "empty")
    // Samplers
    let s = MTLSamplerDescriptor(); s.sAddressMode = .mirrorRepeat; let one = MaterialParameters.Texture.Sampler(s); s.sAddressMode = .clampToEdge
    same(one.access { $0.sAddressMode } == .mirrorRepeat, true, "a copy"); same(one == .init(s), false, "different"); same(MaterialParameters.Texture.Sampler() == .init(), true, "alike")
    finish("LowLevelMesh")
  }
}
