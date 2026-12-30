import Metal
import QuartzCore
import UIKit

/// Without MetalKit: a view on a CAMetalLayer that a display link draws
final class LayerView: UIView {
    override class var layerClass: AnyClass { CAMetalLayer.self }
    private var metalLayer: CAMetalLayer { layer as! CAMetalLayer }
    private let device = MTLCreateSystemDefaultDevice()!
    private lazy var queue = device.makeCommandQueue()!
    private lazy var pipeline = makePipeline()
    private var link: CADisplayLink?

    override init(frame: CGRect) {
        super.init(frame: frame)
        metalLayer.device = device
        metalLayer.pixelFormat = .bgra8Unorm
        metalLayer.framebufferOnly = true
        metalLayer.isOpaque = false
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    private func makePipeline() -> MTLRenderPipelineState {
        let library = device.makeDefaultLibrary()!, descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "triangle_vertex")
        descriptor.fragmentFunction = library.makeFunction(name: "triangle_fragment")
        descriptor.colorAttachments[0].pixelFormat = metalLayer.pixelFormat
        return try! device.makeRenderPipelineState(descriptor: descriptor)
    }
    override func didMoveToWindow() {
        super.didMoveToWindow()
        link?.invalidate()
        link = nil
        guard let window else { return }
        metalLayer.contentsScale = window.screen.scale
        link = CADisplayLink(target: self, selector: #selector(frameDue))
        link?.add(to: .main, forMode: .common)
    }
    override func layoutSubviews() {
        super.layoutSubviews()
        metalLayer.drawableSize = CGSize(width: bounds.width * metalLayer.contentsScale, height: bounds.height * metalLayer.contentsScale)
    }
    @objc private func frameDue() {
        guard let drawable = metalLayer.nextDrawable(), let commands = queue.makeCommandBuffer() else { return }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = drawable.texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        let encoder = commands.makeRenderCommandEncoder(descriptor: pass)!
        var angle = Float(Clock.now)
        encoder.setRenderPipelineState(pipeline)
        encoder.setVertexBytes(&angle, length: 4, index: 0)
        encoder.drawPrimitives(type: .triangle, vertexStart: 0, vertexCount: 3)
        encoder.endEncoding()
        commands.present(drawable)
        commands.commit()
    }
}

final class LayerViewController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Layer"
        view.backgroundColor = .systemYellow  // shows around the triangle, as the layer isn't opaque
        let triangle = LayerView(frame: .zero)
        triangle.accessibilityIdentifier = "triangle"
        triangle.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(triangle)
        NSLayoutConstraint.activate([
            triangle.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            triangle.centerYAnchor.constraint(equalTo: view.centerYAnchor),
            triangle.widthAnchor.constraint(equalToConstant: 300),
            triangle.heightAnchor.constraint(equalToConstant: 300),
        ])
    }
}
