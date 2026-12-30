import Combine
import Foundation

/// Draws a view into a picture, without showing it.
@MainActor public final class ImageRenderer<Content: View>: ObservableObject {
    public var content: Content { willSet { objectWillChange.send() } didSet { changed() } }
    /// How much room the view is offered. By default it takes its ideal size.
    public var proposedSize = ProposedViewSize.unspecified { willSet { objectWillChange.send() } didSet { changed() } }
    public var scale: CGFloat = 1 { willSet { objectWillChange.send() } didSet { changed() } }
    public var isOpaque = false { willSet { objectWillChange.send() } didSet { changed() } }
    public var colorMode = ColorRenderingMode.nonLinear
    public let objectWillChange = ObservableObjectPublisher()
    private func changed() { onChange?() }
    @_spi(Host) public var onChange: (() -> Void)?
    public init(content: Content) { self.content = content }

    @_spi(Host) public func pixels() -> PixelImage? {
        guard let host = OffscreenDrawing.host, let draw = OffscreenDrawing.draw else { return nil }
        var environment = EnvironmentValues()
        environment.systemVersion = host.environment.systemVersion
        environment.displayScale = scale
        func make(_ size: CGSize) -> ViewHost {
            ViewHost(size: size, textEngine: host.textEngine, environment: environment, imageSize: host.imageSize, symbolMetrics: host.symbolMetrics, hasSymbol: host.hasSymbol, rootView: content)
        }
        let size = make(CGSize(width: 1, height: 1)).sizeThatFits(width: proposedSize.width, height: proposedSize.height)
        guard size.width > 0, size.height > 0 else { return nil }
        return draw(make(size).render(), size, scale, isOpaque)
    }
    #if canImport(CoreGraphics)
    public var cgImage: CGImage? {
        guard let pixels = pixels(), let provider = CGDataProvider(data: pixels.rgba as CFData) else { return nil }
        return CGImage(width: pixels.width, height: pixels.height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: pixels.width * 4, space: CGColorSpace(name: CGColorSpace.sRGB)!,
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), provider: provider, decode: nil, shouldInterpolate: true, intent: .defaultIntent)
    }
    #endif
}
/// Set by the platform side, which knows how to draw.
@_spi(Host) @MainActor public enum OffscreenDrawing {
    static weak var host: ViewHost?
    public static var draw: ((_ tree: RenderNode, _ size: CGSize, _ scale: CGFloat, _ isOpaque: Bool) -> PixelImage?)?
}

extension Image {
    /// An image that a canvas draws. It is drawn once, when it is made, in light mode.
    nonisolated public init(size: CGSize, label: Text? = nil, opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, renderer: @escaping (inout GraphicsContext) -> Void) {
        nonisolated(unsafe) let renderer = renderer
        let draw: @Sendable () -> (PixelImage?, CGFloat) = {
            MainActor.assumeIsolated {
                let drawing = ImageRenderer(content: Canvas(opaque: opaque, colorMode: colorMode) { context, _ in renderer(&context) }.frame(width: size.width, height: size.height))
                drawing.scale = OffscreenDrawing.host?.environment.displayScale ?? 3
                drawing.isOpaque = opaque
                return (drawing.pixels(), drawing.scale)
            }
        }
        // Apps make such images on other threads too, but views are only drawn on the main one.
        let (pixels, scale) = Thread.isMainThread ? draw() : DispatchQueue.main.sync(execute: draw)
        self.init(pixels: pixels, scale: scale, label: label)
    }
}
