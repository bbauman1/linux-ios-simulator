import Foundation

/// Immediate-mode drawing. The commands become nodes, so any backend can draw them.
@MainActor public struct GraphicsContext {
    final class Recording { var nodes: [RenderNode] = [], blends = false }
    /// Maps x, y to a x + c y + tx, b x + d y + ty, as in Core Graphics.
    struct Matrix: Equatable {
        var a: CGFloat = 1, b: CGFloat = 0, c: CGFloat = 0, d: CGFloat = 1, tx: CGFloat = 0, ty: CGFloat = 0
        func callAsFunction(_ p: CGPoint) -> CGPoint { CGPoint(x: a * p.x + c * p.y + tx, y: b * p.x + d * p.y + ty) }
        /// `m` first, then this one.
        func after(_ m: Matrix) -> Matrix {
            Matrix(a: m.a * a + m.b * c, b: m.a * b + m.b * d, c: m.c * a + m.d * c, d: m.c * b + m.d * d, tx: m.tx * a + m.ty * c + tx, ty: m.tx * b + m.ty * d + ty)
        }
        var values: [Double] { [a, b, 0, c, d, 0, tx, ty, 1].map { Double($0) } }
    }
    private enum Clip { case path(Path, evenOdd: Bool), layer([RenderNode]) }

    var matrix = Matrix()
    private var clips: [Clip] = []
    private var filters: [Filter] = []
    let bounds: CGRect, recording: Recording, host: ViewHost
    fileprivate var symbols: [LayoutItem] = [], symbolContext: RenderContext?
    public let environment: EnvironmentValues
    public var opacity = 1.0
    public var blendMode = BlendMode.normal

    init(bounds: CGRect, recording: Recording, host: ViewHost, environment: EnvironmentValues) {
        (self.bounds, self.recording, self.host, self.environment) = (bounds, recording, host, environment)
    }

    // MARK: Recording

    private mutating func layer(_ content: (inout GraphicsContext) throws -> Void) rethrows -> [RenderNode] {
        let inner = Recording()
        var copy = GraphicsContext(bounds: bounds, recording: inner, host: host, environment: environment)
        (copy.matrix, copy.symbols, copy.symbolContext) = (matrix, symbols, symbolContext)
        try content(&copy)
        return inner.nodes
    }
    /// Puts `content` at `frame`, which is in the current coordinates.
    func add(_ content: RenderContent, frame: CGRect, children: [RenderNode] = [], extra: Matrix = Matrix()) {
        // The transform of a node starts from its corner.
        var linear = matrix.after(extra)
        (linear.tx, linear.ty) = (0, 0)
        var node = RenderNode(id: 0, frame: CGRect(origin: matrix(frame.origin), size: frame.size), content: content)
        if linear != Matrix() { node.transforms = [.matrix(linear.values)] }
        node.children = children
        add(node)
    }
    /// With the filters, opacity, blending and clips of now. The node is in the coordinates of the whole canvas.
    private func add(_ node: RenderNode) {
        var node = node
        func wrap(_ change: (inout RenderNode) -> Void) {
            var outer = RenderNode(id: 0, frame: bounds)
            outer.children = [node]
            change(&outer)
            node = outer
        }
        // The filter added last comes first.
        for filter in filters.reversed() { wrap { filter.apply(&$0, environment) } }
        node.opacity *= opacity
        if let mode = blendMode.mode, mode != .normal {
            recording.blends = true
            if clips.isEmpty { node.blendMode = mode }
        }
        for clip in clips {
            wrap {
                switch clip {
                case .path(let path, let evenOdd): ($0.clip, $0.clipsEvenOdd) = (path, evenOdd)
                case .layer(let nodes): $0.mask = nodes
                }
            }
        }
        if let mode = blendMode.mode, mode != .normal, !clips.isEmpty { node.blendMode = mode }
        recording.nodes.append(node)
    }

    // MARK: Coordinates, clips and filters

    public mutating func translateBy(x: CGFloat, y: CGFloat) { let p = matrix(CGPoint(x: x, y: y)); (matrix.tx, matrix.ty) = (p.x, p.y) }
    public mutating func scaleBy(x: CGFloat, y: CGFloat) { matrix = matrix.after(Matrix(a: x, d: y)) }
    public mutating func rotate(by angle: Angle) {
        let c = CGFloat(cos(angle.radians)), s = CGFloat(sin(angle.radians))
        matrix = matrix.after(Matrix(a: c, b: s, c: -s, d: c))
    }
    public struct ClipOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let inverse = Self(rawValue: 1)
    }
    public mutating func clip(to path: Path, style: FillStyle = FillStyle(), options: ClipOptions = []) {
        var path = path.mapPoints { matrix($0) }
        // Outside of the path is inside of a large rectangle around it. That holds for paths that don't cross themselves.
        if options.contains(.inverse) { path.addRect(bounds.union(path.boundingRect).insetBy(dx: -10, dy: -10)) }
        clips.append(.path(path, evenOdd: style.isEOFilled || options.contains(.inverse)))
    }
    /// The `inverse` option has no effect here yet.
    public mutating func clipToLayer(opacity: Double = 1, options: ClipOptions = [], content: (inout GraphicsContext) throws -> Void) rethrows {
        clips.append(.layer(try layer(content).map { var node = $0; node.opacity *= opacity; return node }))
    }
    public mutating func addFilter(_ filter: Filter, options: FilterOptions = []) { filters.append(filter) }
    public func drawLayer(content: (inout GraphicsContext) throws -> Void) rethrows {
        var copy = self, group = RenderNode(id: 0, frame: bounds)
        group.children = try copy.layer(content)
        add(group)
    }

    // MARK: Shapes

    public func fill(_ path: Path, with shading: Shading, style: FillStyle = FillStyle()) { draw(path, shading, .init(evenOdd: style.isEOFilled)) }
    public func stroke(_ path: Path, with shading: Shading, style: StrokeStyle) { draw(path, shading, .init(stroke: style)) }
    public func stroke(_ path: Path, with shading: Shading, lineWidth: CGFloat = 1) { stroke(path, with: shading, style: StrokeStyle(lineWidth: lineWidth)) }
    private func draw(_ path: Path, _ shading: Shading, _ drawing: ShapeDrawing) {
        // The path keeps its own coordinates, and with them the shading and the width of lines.
        var node = RenderNode(id: 0, frame: bounds, content: .shape(path, shading.paint(environment, bounds.size), drawing))
        if matrix != Matrix() { node.transforms = [.matrix(matrix.values)] }
        add(node)
    }

    // MARK: Text

    public struct ResolvedText {
        var text: SwiftUI.ResolvedText
        fileprivate let engine: any TextEngine, environment: EnvironmentValues
        /// The color or gradient of all of the text.
        public var shading: Shading {
            didSet { for index in text.runs.indices { text.runs[index].paint = shading.paint(environment, measure(in: CGSize(width: CGFloat.infinity, height: .infinity))) } }
        }
        @MainActor private func metrics(_ size: CGSize) -> TextMetrics { engine.measure(text, in: ProposedViewSize(size)) }
        nonisolated public func measure(in size: CGSize) -> CGSize { MainActor.assumeIsolated { metrics(size).size } }
        nonisolated public func firstBaseline(in size: CGSize) -> CGFloat { MainActor.assumeIsolated { metrics(size).firstBaseline } }
        nonisolated public func lastBaseline(in size: CGSize) -> CGFloat { MainActor.assumeIsolated { metrics(size).lastBaseline } }
    }
    public func resolve(_ text: Text) -> ResolvedText { ResolvedText(text: text.resolve(in: environment), engine: host.textEngine, environment: environment, shading: .foreground) }
    public func draw(_ text: ResolvedText, in rect: CGRect) { add(.text(text.text), frame: rect) }
    public func draw(_ text: ResolvedText, at point: CGPoint, anchor: UnitPoint = .center) {
        draw(text, in: place(host.textEngine.measure(text.text, in: .unspecified).size, point, anchor))
    }
    public func draw(_ text: Text, in rect: CGRect) { draw(resolve(text), in: rect) }
    public func draw(_ text: Text, at point: CGPoint, anchor: UnitPoint = .center) { draw(resolve(text), at: point, anchor: anchor) }
    private func place(_ size: CGSize, _ p: CGPoint, _ anchor: UnitPoint) -> CGRect {
        CGRect(x: p.x - size.width * anchor.x, y: p.y - size.height * anchor.y, width: size.width, height: size.height)
    }

    // MARK: Images

    public struct ResolvedImage {
        fileprivate var image: SwiftUI.ResolvedText.InlineImage?
        fileprivate let environment: EnvironmentValues
        /// Measured down from the top edge.
        public let baseline: CGFloat
        public var size: CGSize { image?.size ?? .zero }
        /// The color or gradient of a symbol or template. Nil for an image in its own colors.
        public var shading: Shading? {
            didSet { if image?.drawing.tint != nil, let shading { image!.drawing.tint = shading.paint(environment, size) } }
        }
    }
    public func resolve(_ image: Image) -> ResolvedImage {
        var font = environment.font ?? .body
        if let weight = environment.fontWeight { font.weight = weight }
        let found = image.inline(font.resolve(in: environment), ForegroundStyle().paint(in: environment), environment)
        return ResolvedImage(image: found, environment: environment, baseline: found.map { $0.size.height - $0.baseline } ?? 0, shading: found?.drawing.tint == nil ? nil : .foreground)
    }
    public func draw(_ image: ResolvedImage, in rect: CGRect, style: FillStyle = FillStyle()) {
        if let image = image.image { add(.image(image.source, image.drawing), frame: rect) }
    }
    public func draw(_ image: ResolvedImage, at point: CGPoint, anchor: UnitPoint = .center) { draw(image, in: place(image.size, point, anchor)) }
    public func draw(_ image: Image, in rect: CGRect, style: FillStyle = FillStyle()) { draw(resolve(image), in: rect, style: style) }
    public func draw(_ image: Image, at point: CGPoint, anchor: UnitPoint = .center) { draw(resolve(image), at: point, anchor: anchor) }

    // MARK: Views

    public struct ResolvedSymbol {
        fileprivate let nodes: [RenderNode]
        public let size: CGSize
    }
    /// One of the views given to the canvas, by its tag.
    public func resolveSymbol<ID: Hashable>(id: ID) -> ResolvedSymbol? {
        guard let context = symbolContext, let item = symbols.first(where: { $0.traits.tag == AnyHashable(id) }) else { return nil }
        let size = item.size(.unspecified)
        func anonymous(_ node: RenderNode) -> RenderNode {
            var node = node
            node.id = 0
            node.children = node.children.map(anonymous)
            return node
        }
        return ResolvedSymbol(nodes: item.render(in: CGRect(origin: .zero, size: size), .unspecified, context).map(anonymous), size: size)
    }
    public func draw(_ symbol: ResolvedSymbol, in rect: CGRect) {
        guard symbol.size.width > 0, symbol.size.height > 0 else { return }
        add(.group, frame: CGRect(origin: rect.origin, size: symbol.size), children: symbol.nodes, extra: Matrix(a: rect.width / symbol.size.width, d: rect.height / symbol.size.height))
    }
    public func draw(_ symbol: ResolvedSymbol, at point: CGPoint, anchor: UnitPoint = .center) { draw(symbol, in: place(symbol.size, point, anchor)) }
}

extension GraphicsContext {
    public struct GradientOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        /// `linearColor` has no effect yet.
        public static let `repeat` = Self(rawValue: 1), mirror = Self(rawValue: 2), linearColor = Self(rawValue: 4)
    }
    public struct Shading: Sendable {
        /// The size is that of the space the paint is for, to turn points into parts of it.
        let paint: @Sendable (EnvironmentValues, CGSize) -> Paint
        public static func color(_ color: Color) -> Shading { style(color) }
        public static func color(_ space: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) -> Shading { .color(Color(space, red: red, green: green, blue: blue, opacity: opacity)) }
        public static func color(_ space: Color.RGBColorSpace = .sRGB, white: Double, opacity: Double = 1) -> Shading { .color(Color(space, white: white, opacity: opacity)) }
        public static func style<S: ShapeStyle>(_ style: S) -> Shading { let style = AnyShapeStyle(style); return Shading { env, _ in style.paint(in: env) } }
        public static var foreground: Shading { style(ForegroundStyle()) }
        /// Draws with the first one.
        public static func palette(_ array: [Shading]) -> Shading { array.first ?? .foreground }
        public static func shader(_ shader: Shader, bounds: CGRect = .zero) -> Shading { style(shader) }
        public static func linearGradient(_ gradient: Gradient, startPoint a: CGPoint, endPoint b: CGPoint, options: GradientOptions = []) -> Shading {
            Shading { env, size in
                let dx = b.x - a.x, dy = b.y - a.y, length = (dx * dx + dy * dy).squareRoot()
                let far = [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)].map { (($0.x - a.x) * dx + ($0.y - a.y) * dy) / max(length * length, 1e-6) }
                let (stops, from, to) = options.repeated(gradient.resolve(env), from: far.min()!, to: far.max()!)
                func unit(_ t: CGFloat) -> UnitPoint { UnitPoint(x: (a.x + dx * t) / max(size.width, 1e-6), y: (a.y + dy * t) / max(size.height, 1e-6)) }
                return .linear(stops, unit(from), unit(to))
            }
        }
        public static func radialGradient(_ gradient: Gradient, center: CGPoint, startRadius: CGFloat, endRadius: CGFloat, options: GradientOptions = []) -> Shading {
            Shading { env, size in
                let width = endRadius - startRadius, far = [CGPoint.zero, CGPoint(x: size.width, y: 0), CGPoint(x: 0, y: size.height), CGPoint(x: size.width, y: size.height)].map { hypot($0.x - center.x, $0.y - center.y) }.max()!
                let (stops, from, to) = options.repeated(gradient.resolve(env), from: 0, to: width > 0 ? (far - startRadius) / width : 1)
                return .radial(stops, center: UnitPoint(x: center.x / max(size.width, 1e-6), y: center.y / max(size.height, 1e-6)), startRadius: startRadius + width * from, endRadius: startRadius + width * to)
            }
        }
        public static func conicGradient(_ gradient: Gradient, center: CGPoint, angle: Angle = Angle(), options: GradientOptions = []) -> Shading {
            Shading { env, size in
                .angular(gradient.resolve(env), center: UnitPoint(x: center.x / max(size.width, 1e-6), y: center.y / max(size.height, 1e-6)), start: angle.radians, end: angle.radians + 2 * .pi)
            }
        }
    }
    public struct FilterOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let linearColor = Self(rawValue: 1)
    }
    public struct ShadowOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        /// These have no effect yet.
        public static let shadowAbove = Self(rawValue: 1), shadowOnly = Self(rawValue: 2), invertsAlpha = Self(rawValue: 4), disablesGroup = Self(rawValue: 8)
    }
    public struct BlurOptions: OptionSet, Sendable {
        public let rawValue: UInt32
        public init(rawValue: UInt32) { self.rawValue = rawValue }
        public static let opaque = Self(rawValue: 1), dithersResult = Self(rawValue: 2)
    }
    public struct Filter: Sendable {
        let apply: @Sendable @MainActor (inout RenderNode, EnvironmentValues) -> Void
        private static func colors(_ matrix: ColorMatrix) -> Filter { Filter { node, _ in node.colors = matrix } }
        public static func projectionTransform(_ matrix: ProjectionTransform) -> Filter { Filter { node, _ in node.transforms = [.matrix(matrix.values)] } }
        public static func shadow(color: Color = Color(.sRGBLinear, white: 0, opacity: 0.33), radius: CGFloat, x: CGFloat = 0, y: CGFloat = 0, blendMode: BlendMode = .normal, options: ShadowOptions = []) -> Filter {
            Filter { $0.shadow = ShadowEffect(color: color.resolve(in: $1), radius: radius, offset: CGSize(width: x, height: y)) }
        }
        public static func colorMultiply(_ color: Color) -> Filter { Filter { $0.colors = .multiply(color.resolve(in: $1)) } }
        public static func hueRotation(_ angle: Angle) -> Filter { colors(.hueRotation(angle.radians)) }
        public static func saturation(_ amount: Double) -> Filter { colors(.saturation(amount)) }
        public static func brightness(_ amount: Double) -> Filter { colors(.brightness(amount)) }
        public static func contrast(_ amount: Double) -> Filter { colors(.contrast(amount)) }
        public static func colorInvert(_ amount: Double = 1) -> Filter { colors(ColorMatrix(zip(ColorMatrix.invert.values, ColorMatrix.brightness(0).values).map { $0 * amount + $1 * (1 - amount) })) }
        public static func grayscale(_ amount: Double) -> Filter { colors(.saturation(1 - amount)) }
        public static var luminanceToAlpha: Filter { colors(.luminanceToAlpha) }
        public static func blur(radius: CGFloat, options: BlurOptions = []) -> Filter { Filter { node, _ in node.blurRadius = radius } }
        /// One color wherever the opacity is at least `min`. `max` has no effect yet.
        public static func alphaThreshold(min: Double, max: Double = 1, color: Color = .black) -> Filter {
            Filter {
                let c = color.resolve(in: $1), steep = 255.0
                $0.colors = ColorMatrix([0, 0, 0, 0, Double(c.red), 0, 0, 0, 0, Double(c.green), 0, 0, 0, 0, Double(c.blue), 0, 0, 0, steep, 0.5 - steep * min])
                $0.opacity *= Double(c.opacity)
            }
        }
        private static func shaded(_ shader: Shader, _ kind: ShaderEffect.Kind, _ reach: CGSize) -> Filter { Filter { $0.shaders = [ShaderEffect(shader: shader.resolve(in: $1), kind: kind, reach: reach)] } }
        public static func colorShader(_ shader: Shader) -> Filter { shaded(shader, .color, .zero) }
        public static func distortionShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter { shaded(shader, .distortion, maxSampleOffset) }
        public static func layerShader(_ shader: Shader, maxSampleOffset: CGSize) -> Filter { shaded(shader, .layer, maxSampleOffset) }
    }
    public struct BlendMode: Equatable, Sendable {
        let mode: SwiftUI.BlendMode?
        private init(_ mode: SwiftUI.BlendMode) { self.mode = mode }
        public static let normal = Self(.normal), multiply = Self(.multiply), screen = Self(.screen), overlay = Self(.overlay), darken = Self(.darken), lighten = Self(.lighten)
        public static let colorDodge = Self(.colorDodge), colorBurn = Self(.colorBurn), softLight = Self(.softLight), hardLight = Self(.hardLight), difference = Self(.difference), exclusion = Self(.exclusion)
        public static let hue = Self(.hue), saturation = Self(.saturation), color = Self(.color), luminosity = Self(.luminosity)
        public static let sourceAtop = Self(.sourceAtop), destinationOver = Self(.destinationOver), destinationOut = Self(.destinationOut), plusDarker = Self(.plusDarker), plusLighter = Self(.plusLighter)
    }
}
extension GraphicsContext.GradientOptions {
    /// The colors again and again, to reach from one place to another. They run from 0 to 1 at first.
    func repeated(_ stops: [Paint.Stop], from: CGFloat, to: CGFloat) -> ([Paint.Stop], CGFloat, CGFloat) {
        guard contains(.repeat) || contains(.mirror), from.isFinite, to.isFinite else { return (stops, 0, 1) }
        let first = max(Int(from.rounded(.down)), -100), last = min(max(Int(to.rounded(.up)), first + 1), 100), count = CGFloat(last - first)
        let all = (first..<last).flatMap { turn -> [Paint.Stop] in
            let isBack = contains(.mirror) && turn % 2 != 0
            return (isBack ? stops.reversed() : stops).map { .init(color: $0.color, location: (CGFloat(turn - first) + (isBack ? 1 - $0.location : $0.location)) / count) }
        }
        return (all, CGFloat(first), CGFloat(last))
    }
}
public struct Canvas<Symbols: View>: View, PrimitiveView {
    public typealias Body = Never
    public var symbols: Symbols
    public var renderer: (inout GraphicsContext, CGSize) -> Void
    public var isOpaque: Bool, rendersAsynchronously: Bool, colorMode: ColorRenderingMode
    public init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false,
                renderer: @escaping (inout GraphicsContext, CGSize) -> Void, @ViewBuilder symbols: () -> Symbols) {
        (self.symbols, self.renderer, isOpaque, self.rendersAsynchronously, self.colorMode) = (symbols(), renderer, opaque, rendersAsynchronously, colorMode)
    }
    func makeNode(_ context: NodeContext) -> Node { CanvasNode<Symbols>(context) }
}
extension Canvas where Symbols == EmptyView {
    public init(opaque: Bool = false, colorMode: ColorRenderingMode = .nonLinear, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {
        self.init(opaque: opaque, colorMode: colorMode, rendersAsynchronously: rendersAsynchronously, renderer: renderer) { EmptyView() }
    }
}

final class CanvasNode<Symbols: View>: Node {
    private var symbols: Node?
    override var children: [Node] { [symbols].compactMap { $0 } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        symbols = reconcile(symbols, (view as! Canvas<Symbols>).symbols, env)
    }
    override func makeItems() -> [LayoutItem] {
        guard let view = view as? Canvas<Symbols> else { return [] }
        return [CanvasItem(id: host.itemID(id, 0), env: env, symbols: symbols?.items ?? [], renderer: view.renderer)]
    }
}
final class CanvasItem: LayoutItem {
    let env: EnvironmentValues, symbols: [LayoutItem], renderer: (inout GraphicsContext, CGSize) -> Void
    init(id: Int, env: EnvironmentValues, symbols: [LayoutItem], renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {
        (self.env, self.symbols, self.renderer) = (env, symbols, renderer)
        super.init(id: id)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let recording = GraphicsContext.Recording()
        var graphics = GraphicsContext(bounds: node.bounds, recording: recording, host: context.host, environment: env)
        (graphics.symbols, graphics.symbolContext) = (symbols, context.moved(by: rect.origin))
        renderer(&graphics, rect.size)
        node.children = recording.nodes
        // Blending stays inside the canvas, so it needs a picture of its own.
        if recording.blends { node.colors = .brightness(0) }
        node.accessibility = AccessibilityProperties(isHidden: true)
        return [node]
    }
}
