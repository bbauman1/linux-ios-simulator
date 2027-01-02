import Combine
import Foundation

/// Draws a view into a picture, without showing it.
@MainActor public final class ImageRenderer<Content: View>: ObservableObject {
    public var content: Content { willSet { willChange() } didSet { changed() } }
    /// How much room the view is offered. By default it takes its ideal size.
    public var proposedSize = ProposedViewSize.unspecified { willSet { willChange() } didSet { changed() } }
    public var scale: CGFloat = 1 { willSet { willChange() } didSet { changed() } }
    public var isOpaque = false { willSet { willChange() } didSet { changed() } }
    public var colorMode = ColorRenderingMode.nonLinear
    /// Turned off, nobody who observes the renderer hears of changes.
    public var isObservationEnabled = true
    /// Pictures are made in the standard range, whatever it says.
    public var allowedDynamicRange: Image.DynamicRange?
    var scheme = ColorScheme.light
    public let objectWillChange = ObservableObjectPublisher()
    private func willChange() { if isObservationEnabled { objectWillChange.send() } }
    private func changed() { onChange?() }
    @_spi(Host) public var onChange: (() -> Void)?
    public init(content: Content) { self.content = content }

    @_spi(Host) public func pixels() -> PixelImage? {
        guard let (size, tree) = drawing() else { return nil }
        return OffscreenDrawing.draw?(tree, size, scale, isOpaque)
    }
    private func drawing() -> (CGSize, RenderNode)? {
        guard let host = OffscreenDrawing.host else { return nil }
        var environment = EnvironmentValues()
        environment.systemVersion = host.environment.systemVersion
        environment.displayScale = scale
        environment.colorScheme = scheme
        func make(_ size: CGSize) -> ViewHost {
            ViewHost(size: size, textEngine: host.textEngine, environment: environment, imageSize: host.imageSize, symbolMetrics: host.symbolMetrics, hasSymbol: host.hasSymbol, rootView: content)
        }
        let size = make(CGSize(width: 1, height: 1)).sizeThatFits(width: proposedSize.width, height: proposedSize.height)
        guard size.width > 0, size.height > 0 else { return nil }
        return (size, make(size).render())
    }
    #if canImport(CoreGraphics)
    /// Hands the view's size, and a function that draws the view into a context, such as a page of a PDF. The context's origin is at the bottom left.
    /// The view is drawn as one picture. A page of a PDF is one as well, at three pixels for each point, so there it gets as many.
    public func render(rasterizationScale: CGFloat = 1, renderer: (CGSize, (CGContext) -> Void) -> Void) {
        guard let (size, tree) = drawing() else { return renderer(.zero) { _ in } }
        renderer(size) { context in
            guard let pixels = OffscreenDrawing.draw?(tree, size, max(rasterizationScale, 3), isOpaque), let image = Self.image(pixels) else { return }
            context.draw(image, in: CGRect(x: 0, y: 0, width: CGFloat(pixels.width) / max(rasterizationScale, 3), height: CGFloat(pixels.height) / max(rasterizationScale, 3)))
        }
    }
    public var cgImage: CGImage? {
        pixels().flatMap(Self.image)
    }
    private static func image(_ pixels: PixelImage) -> CGImage? {
        guard let provider = CGDataProvider(data: pixels.rgba as CFData) else { return nil }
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
    /// Without a run loop, such as in tests, another thread can work off the main queue.
    nonisolated private static let onMainQueue = { let key = DispatchSpecificKey<Bool>(); DispatchQueue.main.setSpecific(key: key, value: true); return key }()
    /// An image that a canvas draws. It is drawn when it is made, and again if it is shown in dark mode. Measured on iOS 18.0 with page behind-filled of test app 18.
    nonisolated public init(size: CGSize, label: Text? = nil, opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, renderer: @escaping (inout GraphicsContext) -> Void) {
        // Code on other threads makes images as well. They are drawn on the main thread.
        nonisolated(unsafe) let renderer = renderer
        let draw: @MainActor @Sendable () -> Image = { Image(drawing: size, label, opaque, colorMode, renderer) }
        self = Thread.isMainThread || DispatchQueue.getSpecific(key: Self.onMainQueue) != nil ? MainActor.assumeIsolated(draw) : DispatchQueue.main.sync { MainActor.assumeIsolated(draw) }
    }
    @MainActor private init(drawing size: CGSize, _ label: Text?, _ opaque: Bool, _ colorMode: ColorRenderingMode, _ renderer: @escaping (inout GraphicsContext) -> Void) {
        let drawing = ImageRenderer(content: Canvas(opaque: opaque, colorMode: colorMode) { context, _ in renderer(&context) }.frame(width: size.width, height: size.height))
        drawing.scale = OffscreenDrawing.host?.environment.displayScale ?? 3
        drawing.isOpaque = opaque
        let pixels = drawing.pixels()
        pixels?.drawDark = { drawing.scheme = .dark; return drawing.pixels() }
        self.init(pixels: pixels, scale: drawing.scale, label: label)
    }
}
