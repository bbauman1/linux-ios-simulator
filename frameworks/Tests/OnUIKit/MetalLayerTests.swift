import Metal
import MetalKit
import UIKit

// The size and scale of CAMetalLayer, as measured on iOS 18.0 and 27.2.

class LayerView: UIView {
  var displays = 0, draws = 0
  override class var layerClass: AnyClass { CAMetalLayer.self }
  var metal: CAMetalLayer { layer as! CAMetalLayer }
}
final class ShownView: LayerView {
  override func display(_ layer: CALayer) { displays += 1 }
}
final class DrawnView: LayerView {
  override func display(_ layer: CALayer) { displays += 1 }
  override func draw(_ rect: CGRect) { draws += 1 }
}

@main struct MetalLayerTests {
  @MainActor static func main() {
    func size(_ l: CAMetalLayer) -> CGSize? { l.nextDrawable().map { CGSize(width: $0.texture.width, height: $0.texture.height) } }
    let l = CAMetalLayer(), first = CGSize(width: 100, height: 60)
    check(size(l) == nil && l.drawableSize == .zero, "nothing to draw on without a size")
    l.bounds.size = first
    check(l.drawableSize == .zero, "no size before the first drawable")
    check(size(l) == first && l.drawableSize == first, "the first drawable takes the layer's size")
    l.contentsScale = 3; l.bounds.size.width = 200; l.layoutIfNeeded()
    check(size(l) == first && l.drawableSize == first, "the size doesn't follow the layer")
    l.drawableSize = CGSize(width: 50, height: 40); l.drawableSize = .zero
    check(size(l) == CGSize(width: 50, height: 40), "a size stays, and zero is ignored")

    l.nextDrawable()?.present()
    check(l.sublayers?.first?.contentsScale == 3, "a picture has the layer's scale")

    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 300, height: 300)), scale = UIScreen.main.scale
    let plain = LayerView(), shown = ShownView(), drawn = DrawnView(), kit = MTKView(frame: .zero, device: l.device)
    check(MTKView(frame: CGRect(x: 0, y: 0, width: 10, height: 20), device: l.device).drawableSize == CGSize(width: 10 * scale, height: 20 * scale), "an MTKView knows its size in init")
    let grown = MTKView(); grown.frame = CGRect(x: 0, y: 0, width: 10, height: 20)
    check(grown.drawableSize == CGSize(width: 10 * scale, height: 20 * scale), "and after a new frame, before layout")
    for v in [plain, shown, drawn, kit] { v.frame = CGRect(origin: .zero, size: first); window.addSubview(v) }
    window.isHidden = false; window.layoutIfNeeded(); CATransaction.flush()
    check([plain, shown, drawn, kit].map(\.contentScaleFactor) == [1, 1, scale, scale], "the scale is 1 without a draw(_:)")
    check(UIView().contentScaleFactor == scale, "other views keep the screen's scale")
    for v in [plain, shown, drawn] { v.setNeedsDisplay(); v.layer.displayIfNeeded() }
    check(shown.displays == 0 && drawn.displays > 0 && drawn.draws == 0, "display(_:) is called only beside a draw(_:): \(shown.displays) \(drawn.displays) \(drawn.draws)")
    finish("metal layer")
  }
}
