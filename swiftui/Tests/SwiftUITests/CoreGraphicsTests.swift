#if canImport(CoreGraphics)
@testable @_spi(Host) import SwiftUI
import Testing

@MainActor @Suite struct CoreGraphicsTests {
    @Test func pathsConvertBothWays() {
        // Core Graphics paths keep 32-bit numbers, so these are ones that survive.
        let path = Path { $0.move(to: CGPoint(x: 1, y: 2)); $0.addQuadCurve(to: CGPoint(x: 5, y: 6), control: CGPoint(x: 3.5, y: 4)); $0.addCurve(to: .zero, control1: CGPoint(x: 7, y: 8), control2: CGPoint(x: 9, y: 10)); $0.closeSubpath() }
        #expect(Path(path.cgPath) == path)
        let moved = Path(CGRect(x: 0, y: 0, width: 10, height: 10)).applying(CGAffineTransform(translationX: 5, y: 0))
        #expect(moved.boundingRect == CGRect(x: 5, y: 0, width: 10, height: 10))
        #expect(moved.intersection(Path(CGRect(x: 0, y: 0, width: 8, height: 8))).boundingRect == CGRect(x: 5, y: 0, width: 3, height: 8))
        #expect(Path { $0.move(to: .zero); $0.addLine(to: CGPoint(x: 10, y: 0)) }.strokedPath(StrokeStyle(lineWidth: 4)).boundingRect == CGRect(x: 0, y: -2, width: 10, height: 4))
    }
    private func pixels(_ node: RenderNode) -> PixelImage? {
        if case .image(.pixels(let pixels, _), _) = node.content { return pixels }
        return node.children.lazy.compactMap(pixels).first
    }
    @Test func canvasDrawsThroughCoreGraphics() {
        let host = ViewHost(size: CGSize(width: 20, height: 10), rootView: Canvas { context, _ in
            context.withCGContext { $0.setFillColor(CGColor(srgbRed: 1, green: 0, blue: 0, alpha: 1)); $0.fill(CGRect(x: 0, y: 0, width: 20, height: 1)) }
        })
        let image = pixels(host.render())
        #expect(image?.width == 60 && image?.height == 30)
        // The first row is at the top, where SwiftUI's y axis starts.
        #expect(image.map { Array($0.rgba.prefix(4)) } == [255, 0, 0, 255])
        #expect(image.map { Array($0.rgba.suffix(4)) } == [0, 0, 0, 0])
    }
    @Test func imagesTakeTheirSizeFromPixels() {
        let context = CGContext(data: nil, width: 30, height: 60, bitsPerComponent: 8, bytesPerRow: 120, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
        let image = context.makeImage()!
        let host = ViewHost(size: CGSize(width: 100, height: 100), rootView: VStack(spacing: 0) { Image(decorative: image, scale: 3); Image(image, scale: 3, label: Text("Chart")) })
        let elements = host.accessibilityElements()
        #expect(elements.map(\.label) == ["Chart"])
        #expect(elements.first.map { Array($0.frame.suffix(2)) } == [10, 20])
    }
}
#endif
