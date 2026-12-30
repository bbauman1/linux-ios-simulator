import MetalKit
import SwiftUI

/// Draws a triangle over the whole view with one fragment function and a few numbers
final class FullScreen: NSObject, MTKViewDelegate {
    struct Values {
        var size = SIMD2<Float>()
        var time: Float = 0
        var amount: Float = 0
        var warm: UInt32 = 0
    }
    var values = Values()
    private let queue: MTLCommandQueue
    private let pipeline: MTLRenderPipelineState

    init(device: MTLDevice, fragment: String, format: MTLPixelFormat) throws {
        let library = try device.makeDefaultLibrary(bundle: .main), descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "full_screen")
        descriptor.fragmentFunction = library.makeFunction(name: fragment)
        descriptor.colorAttachments[0].pixelFormat = format
        pipeline = try device.makeRenderPipelineState(descriptor: descriptor)
        queue = device.makeCommandQueue()!
    }
    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) { values.size = [Float(size.width), Float(size.height)] }
    func draw(in view: MTKView) {
        guard let pass = view.currentRenderPassDescriptor, let commands = queue.makeCommandBuffer(), let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        values.time = Float(Clock.now)
        encoder.setRenderPipelineState(pipeline)
        encoder.setFragmentBytes(&values, length: MemoryLayout<Values>.stride, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        view.currentDrawable.map(commands.present)
        commands.commit()
    }
}

struct WavesView: UIViewRepresentable {
    var height: Float
    var warm: Bool

    func makeCoordinator() -> FullScreen { try! FullScreen(device: MTLCreateSystemDefaultDevice()!, fragment: "waves", format: .bgra8Unorm) }
    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.delegate = context.coordinator
        view.preferredFramesPerSecond = 60
        return view
    }
    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.values.amount = height
        context.coordinator.values.warm = warm ? 1 : 0
    }
}

struct RingView: UIViewRepresentable {
    var progress: Float

    func makeCoordinator() -> FullScreen { try! FullScreen(device: MTLCreateSystemDefaultDevice()!, fragment: "ring", format: .bgra8Unorm) }
    func makeUIView(context: Context) -> MTKView {
        let view = MTKView()
        view.device = MTLCreateSystemDefaultDevice()
        view.isPaused = true
        view.enableSetNeedsDisplay = true
        view.isOpaque = false
        view.backgroundColor = .clear
        view.clearColor = MTLClearColorMake(0, 0, 0, 0)
        view.delegate = context.coordinator
        return view
    }
    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.values.amount = progress
        view.setNeedsDisplay()
    }
}

enum Clock {
    static let fixed = UserDefaults.standard.object(forKey: "time") != nil ? UserDefaults.standard.double(forKey: "time") : nil
    private static let start = CACurrentMediaTime()
    static var now: Double { fixed ?? CACurrentMediaTime() - start }
}
