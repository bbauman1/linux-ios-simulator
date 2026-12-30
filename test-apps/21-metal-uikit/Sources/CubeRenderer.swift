import MetalKit
import simd

/// A lit cube with a checkered texture: vertex descriptor, index buffer, uniforms, depth, mipmaps and four samples
final class CubeRenderer: NSObject, Renderer {
    private struct Vertex {
        var position: SIMD3<Float>
        var normal: SIMD3<Float>
        var uv: SIMD2<Float>
    }
    private struct Uniforms {
        var model: simd_float4x4
        var viewProjection: simd_float4x4
        var light: SIMD3<Float>
    }

    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState
    private let depth: MTLDepthStencilState
    private let sampler: MTLSamplerState
    private let vertices: MTLBuffer
    private let indices: MTLBuffer
    private let texture: MTLTexture
    private var aspect: Float = 1

    init(view: MTKView) throws {
        let device = view.device!
        view.colorPixelFormat = .bgra8Unorm_srgb
        view.depthStencilPixelFormat = .depth32Float
        view.sampleCount = 4
        view.clearColor = MTLClearColor(red: 0.02, green: 0.03, blue: 0.08, alpha: 1)
        queue = device.makeCommandQueue()!

        let library = device.makeDefaultLibrary()!
        let layout = MTLVertexDescriptor()
        layout.attributes[0].format = .float3
        layout.attributes[1].format = .float3
        layout.attributes[1].offset = MemoryLayout<Vertex>.offset(of: \.normal)!
        layout.attributes[2].format = .float2
        layout.attributes[2].offset = MemoryLayout<Vertex>.offset(of: \.uv)!
        layout.layouts[0].stride = MemoryLayout<Vertex>.stride
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.label = "Cube"
        descriptor.vertexFunction = library.makeFunction(name: "cube_vertex")
        descriptor.fragmentFunction = library.makeFunction(name: "cube_fragment")
        descriptor.vertexDescriptor = layout
        descriptor.rasterSampleCount = view.sampleCount
        descriptor.colorAttachments[0].pixelFormat = view.colorPixelFormat
        descriptor.depthAttachmentPixelFormat = view.depthStencilPixelFormat
        pipeline = try device.makeRenderPipelineState(descriptor: descriptor)

        let nearer = MTLDepthStencilDescriptor()
        nearer.depthCompareFunction = .less
        nearer.isDepthWriteEnabled = true
        depth = device.makeDepthStencilState(descriptor: nearer)!
        let smooth = MTLSamplerDescriptor()
        smooth.minFilter = .linear
        smooth.magFilter = .linear
        smooth.mipFilter = .linear
        sampler = device.makeSamplerState(descriptor: smooth)!

        var corners: [Vertex] = [], order: [UInt16] = []
        for axis in 0..<3 {
            for side: Float in [-1, 1] {
                var normal = SIMD3<Float>(), u = SIMD3<Float>(), v = SIMD3<Float>()
                normal[axis] = side
                u[(axis + 1) % 3] = 1
                v[(axis + 2) % 3] = side
                let first = UInt16(corners.count)
                for (a, b) in [(Float(-1), Float(-1)), (1, -1), (1, 1), (-1, 1)] {
                    corners.append(Vertex(position: normal + u * a + v * b, normal: normal, uv: [(a + 1) / 2, (b + 1) / 2]))
                }
                order += [0, 1, 2, 0, 2, 3].map { first + $0 }
            }
        }
        vertices = device.makeBuffer(bytes: corners, length: corners.count * MemoryLayout<Vertex>.stride)!
        indices = device.makeBuffer(bytes: order, length: order.count * 2)!

        let size = 128
        var pixels = [UInt8]()
        for y in 0..<size { for x in 0..<size { pixels += (x / 16 + y / 16) % 2 == 0 ? [255, 236, 200, 255] : [235, 90, 40, 255] } }
        let picture = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm_srgb, width: size, height: size, mipmapped: true)
        texture = device.makeTexture(descriptor: picture)!
        texture.replace(region: MTLRegionMake2D(0, 0, size, size), mipmapLevel: 0, withBytes: pixels, bytesPerRow: size * 4)
        super.init()
        let commands = queue.makeCommandBuffer()!, blit = commands.makeBlitCommandEncoder()!
        blit.generateMipmaps(for: texture)
        blit.endEncoding()
        commands.commit()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { aspect = Float(size.width / size.height) }

    func draw(in view: MTKView) {
        guard let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let commands = queue.makeCommandBuffer(), let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        let time = Float(Clock.now)
        let turn = simd_float4x4(simd_quatf(angle: time * 0.7, axis: simd_normalize([0.3, 1, 0.2])))
        var away = matrix_identity_float4x4
        away.columns.3 = [0, 0, -5, 1]
        var uniforms = Uniforms(model: turn, viewProjection: perspective(0.9, aspect, 0.1, 20) * away, light: simd_normalize([0.4, 0.7, 1]))
        encoder.setRenderPipelineState(pipeline)
        encoder.setDepthStencilState(depth)
        encoder.setFrontFacing(.counterClockwise)
        encoder.setCullMode(.back)
        encoder.setVertexBuffer(vertices, offset: 0, index: 0)
        encoder.setVertexBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        encoder.setFragmentBytes(&uniforms, length: MemoryLayout<Uniforms>.stride, index: 1)
        encoder.setFragmentTexture(texture, index: 0)
        encoder.setFragmentSamplerState(sampler, index: 0)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: 36, indexType: .uint16, indexBuffer: indices, indexBufferOffset: 0)
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
    }
}

func perspective(_ angle: Float, _ aspect: Float, _ near: Float, _ far: Float) -> simd_float4x4 {
    let y = 1 / tan(angle / 2), z = far / (near - far)
    return simd_float4x4([y / aspect, 0, 0, 0], [0, y, 0, 0], [0, 0, z, -1], [0, 0, z * near, 0])
}
