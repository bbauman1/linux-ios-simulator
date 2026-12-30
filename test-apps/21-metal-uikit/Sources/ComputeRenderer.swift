import MetalKit

/// A kernel writes a Julia set straight into the drawable.
final class ComputeRenderer: NSObject, Renderer {
    private let queue: MTLCommandQueue
    private let pipeline: MTLComputePipelineState

    init(view: MTKView) throws {
        let device = view.device!
        view.framebufferOnly = false
        queue = device.makeCommandQueue()!
        pipeline = try device.makeComputePipelineState(function: device.makeDefaultLibrary()!.makeFunction(name: "julia")!)
        super.init()
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
    func draw(in view: MTKView) {
        guard let drawable = view.currentDrawable, let commands = queue.makeCommandBuffer(), let encoder = commands.makeComputeCommandEncoder() else { return }
        var time = Float(Clock.now)
        encoder.setComputePipelineState(pipeline)
        encoder.setTexture(drawable.texture, index: 0)
        encoder.setBytes(&time, length: 4, index: 0)
        let w = pipeline.threadExecutionWidth, h = pipeline.maxTotalThreadsPerThreadgroup / w
        encoder.dispatchThreads(MTLSize(width: drawable.texture.width, height: drawable.texture.height, depth: 1), threadsPerThreadgroup: MTLSize(width: w, height: h, depth: 1))
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
    }
}

/// A kernel moves about two thousand particles, and instances of one square draw them with additive blending.
final class ParticleRenderer: NSObject, Renderer {
    private static let count = 1984
    private let queue: MTLCommandQueue
    private let place: MTLComputePipelineState
    private let render: MTLRenderPipelineState
    private let particles: MTLBuffer

    init(view: MTKView) throws {
        let device = view.device!, library = device.makeDefaultLibrary()!
        queue = device.makeCommandQueue()!
        place = try device.makeComputePipelineState(function: library.makeFunction(name: "place_particles")!)
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "particle_vertex")
        descriptor.fragmentFunction = library.makeFunction(name: "particle_fragment")
        let color = descriptor.colorAttachments[0]!
        color.pixelFormat = view.colorPixelFormat
        color.isBlendingEnabled = true
        color.sourceRGBBlendFactor = .sourceAlpha
        color.destinationRGBBlendFactor = .one
        render = try device.makeRenderPipelineState(descriptor: descriptor)
        particles = device.makeBuffer(length: Self.count * 32, options: .storageModePrivate)!
        super.init()
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}
    func draw(in view: MTKView) {
        guard let commands = queue.makeCommandBuffer(), let compute = commands.makeComputeCommandEncoder() else { return }
        var time = Float(Clock.now)
        compute.setComputePipelineState(place)
        compute.setBuffer(particles, offset: 0, index: 0)
        compute.setBytes(&time, length: 4, index: 1)
        compute.dispatchThreadgroups(MTLSize(width: Self.count / 64, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 64, height: 1, depth: 1))
        compute.endEncoding()
        guard let pass = view.currentRenderPassDescriptor, let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        encoder.setRenderPipelineState(render)
        encoder.setVertexBuffer(particles, offset: 0, index: 0)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: Self.count)
        encoder.endEncoding()
        if let drawable = view.currentDrawable { commands.present(drawable) }
        commands.commit()
    }
}
