import Metal
import MetalKit

struct Scene {
    var size: SIMD2<Float>
    var time: Float
    var unused: Float = 0
}

/// Metal 4 throughout: its queue, compiler, argument tables, command allocators and barriers
@MainActor
final class GameRenderer: NSObject, MTKViewDelegate {
    private static let frames = 3, stars = 90, most = 1024
    private struct Slot { let allocator: any MTL4CommandAllocator, shapes, stars, scene: any MTLBuffer }

    private let queue: any MTL4CommandQueue, commands: any MTL4CommandBuffer
    private let sky: any MTLComputePipelineState, look: any MTLRenderPipelineState
    private let table: any MTL4ArgumentTable
    private let slots: [Slot], done: any MTLSharedEvent
    private var frame: UInt64 = 0
    private var last: CFTimeInterval?, left: Double = 0, played: Double = 0
    private let fixed: Double?
    var game = Game()
    var scored: ((Int) -> Void)?

    init(view: MTKView, stopAt fixed: Double?) throws {
        self.fixed = fixed
        guard let device = view.device, device.supportsFamily(.metal4), let queue = device.makeMTL4CommandQueue(), let commands = device.makeCommandBuffer(),
              let library = device.makeDefaultLibrary(), let done = device.makeSharedEvent()
        else { throw CocoaError(.featureUnsupported, userInfo: [NSLocalizedDescriptionKey: "No Metal 4"]) }
        (self.queue, self.commands, self.done) = (queue, commands, done)

        func function(_ name: String) -> MTL4LibraryFunctionDescriptor {
            let f = MTL4LibraryFunctionDescriptor()
            f.library = library
            f.name = name
            return f
        }
        let compiler = try device.makeCompiler(descriptor: MTL4CompilerDescriptor())
        let compute = MTL4ComputePipelineDescriptor()
        compute.computeFunctionDescriptor = function("stars")
        sky = try compiler.makeComputePipelineState(descriptor: compute)
        let render = MTL4RenderPipelineDescriptor()
        render.vertexFunctionDescriptor = function("shape_vertex")
        render.fragmentFunctionDescriptor = function("shape_fragment")
        let color = render.colorAttachments[0]!
        color.pixelFormat = view.colorPixelFormat
        color.blendingState = .enabled
        color.sourceRGBBlendFactor = .one
        color.destinationRGBBlendFactor = .oneMinusSourceAlpha
        color.sourceAlphaBlendFactor = .one
        color.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        look = try compiler.makeRenderPipelineState(descriptor: render)

        let about = MTL4ArgumentTableDescriptor()
        about.maxBufferBindCount = 2
        table = try device.makeArgumentTable(descriptor: about)

        let memory = try device.makeResidencySet(descriptor: MTLResidencySetDescriptor())
        slots = (0..<Self.frames).map { _ in
            let slot = Slot(allocator: device.makeCommandAllocator()!,
                            shapes: device.makeBuffer(length: Self.most * MemoryLayout<Shape>.stride)!,
                            stars: device.makeBuffer(length: Self.stars * MemoryLayout<Shape>.stride)!,
                            scene: device.makeBuffer(length: MemoryLayout<Scene>.stride)!)
            memory.addAllocations([slot.shapes, slot.stars, slot.scene])
            return slot
        }
        memory.commit()
        queue.addResidencySet(memory)
        queue.addResidencySet((view.layer as! CAMetalLayer).residencySet)
        super.init()
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    private func play() {
        if let fixed {
            while played < fixed { game.advance(); played += Double(Game.step) }
            return
        }
        let now = CACurrentMediaTime()
        left += min(now - (last ?? now), 0.1)
        last = now
        while left >= Double(Game.step) { game.advance(); left -= Double(Game.step); played += Double(Game.step) }
    }

    func draw(in view: MTKView) {
        let before = game.score
        play()
        if game.score != before { scored?(game.score) }
        guard let drawable = view.currentDrawable, let pass = view.currentMTL4RenderPassDescriptor else { return }
        frame += 1
        if frame > UInt64(Self.frames) { _ = done.wait(untilSignaledValue: frame - UInt64(Self.frames), timeoutMS: 1000) }
        let slot = slots[Int(frame % UInt64(Self.frames))], shapes = game.shapes.prefix(Self.most)
        _ = shapes.withUnsafeBytes { memcpy(slot.shapes.contents(), $0.baseAddress!, $0.count) }
        slot.scene.contents().storeBytes(of: Scene(size: Game.size, time: Float(played)), as: Scene.self)

        slot.allocator.reset()
        commands.beginCommandBuffer(allocator: slot.allocator)
        table.setAddress(slot.stars.gpuAddress, index: 0)
        table.setAddress(slot.scene.gpuAddress, index: 1)
        if let encoder = commands.makeComputeCommandEncoder() {
            encoder.setComputePipelineState(sky)
            encoder.setArgumentTable(table)
            encoder.dispatchThreads(threadsPerGrid: MTLSize(width: Self.stars, height: 1, depth: 1), threadsPerThreadgroup: MTLSize(width: 30, height: 1, depth: 1))
            encoder.endEncoding()
        }
        if let encoder = commands.makeRenderCommandEncoder(descriptor: pass) {
            encoder.barrier(afterQueueStages: .dispatch, beforeStages: .vertex)
            encoder.setRenderPipelineState(look)
            encoder.setArgumentTable(table, stages: [.vertex, .fragment])
            encoder.drawPrimitives(primitiveType: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: Self.stars)
            table.setAddress(slot.shapes.gpuAddress, index: 0)
            encoder.drawPrimitives(primitiveType: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: shapes.count)
            encoder.endEncoding()
        }
        commands.endCommandBuffer()
        queue.waitForDrawable(drawable)
        queue.commit([commands])
        queue.signalDrawable(drawable)
        queue.signalEvent(done, value: frame)
        drawable.present()
    }
}
