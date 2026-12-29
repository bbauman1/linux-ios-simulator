import Foundation

/// Immediate-mode drawing. The commands become nodes, so any backend can draw them.
@MainActor public struct GraphicsContext {
    public struct Shading: Sendable {
        let style: AnyShapeStyle
        public static func color(_ color: Color) -> Shading { Shading(style: AnyShapeStyle(color)) }
        public static func color(_ space: Color.RGBColorSpace = .sRGB, red: Double, green: Double, blue: Double, opacity: Double = 1) -> Shading { .color(Color(space, red: red, green: green, blue: blue, opacity: opacity)) }
        public static func style<S: ShapeStyle>(_ style: S) -> Shading { Shading(style: AnyShapeStyle(style)) }
        public static var foreground: Shading { Shading(style: AnyShapeStyle(ForegroundStyle())) }
    }
    final class Recording { var nodes: [RenderNode] = [] }
    /// The transform as a, b, c, d, tx, ty, in Core Graphics' order.
    private var matrix: (a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) = (1, 0, 0, 1, 0, 0)
    private var clipPath: Path?
    private let bounds: CGRect, recording: Recording, host: ViewHost
    public let environment: EnvironmentValues
    public var opacity = 1.0

    init(bounds: CGRect, recording: Recording, host: ViewHost, environment: EnvironmentValues) {
        (self.bounds, self.recording, self.host, self.environment) = (bounds, recording, host, environment)
    }
    private func map(_ p: CGPoint) -> CGPoint { CGPoint(x: matrix.a * p.x + matrix.c * p.y + matrix.tx, y: matrix.b * p.x + matrix.d * p.y + matrix.ty) }
    private var scale: CGFloat { abs(matrix.a * matrix.d - matrix.b * matrix.c).squareRoot() }
    private func add(_ content: RenderContent, frame: CGRect) {
        var node = RenderNode(id: 0, frame: frame, content: content)
        node.opacity = opacity
        if let clipPath {
            var clip = RenderNode(id: 0, frame: bounds)
            clip.clip = clipPath
            clip.children = [node]
            node = clip
        }
        recording.nodes.append(node)
    }

    public mutating func translateBy(x: CGFloat, y: CGFloat) { let p = map(CGPoint(x: x, y: y)); (matrix.tx, matrix.ty) = (p.x, p.y) }
    public mutating func scaleBy(x: CGFloat, y: CGFloat) { matrix.a *= x; matrix.b *= x; matrix.c *= y; matrix.d *= y }
    public mutating func rotate(by angle: Angle) {
        let c = CGFloat(cos(angle.radians)), s = CGFloat(sin(angle.radians)), m = matrix
        matrix = (m.a * c + m.c * s, m.b * c + m.d * s, m.c * c - m.a * s, m.d * c - m.b * s, m.tx, m.ty)
    }
    /// Later clips replace earlier ones. Intersecting them needs path operations.
    public mutating func clip(to path: Path, style: FillStyle = FillStyle()) { clipPath = path.mapPoints(map) }
    public func drawLayer(_ content: (inout GraphicsContext) throws -> Void) rethrows { var copy = self; try content(&copy) }

    public func fill(_ path: Path, with shading: Shading, style: FillStyle = FillStyle()) {
        add(.shape(path.mapPoints(map), shading.style.paint(in: environment), .init(evenOdd: style.isEOFilled)), frame: bounds)
    }
    public func stroke(_ path: Path, with shading: Shading, style: StrokeStyle) {
        var style = style
        style.lineWidth *= scale
        style.dash = style.dash.map { $0 * scale }
        add(.shape(path.mapPoints(map), shading.style.paint(in: environment), .init(stroke: style)), frame: bounds)
    }
    public func stroke(_ path: Path, with shading: Shading, lineWidth: CGFloat = 1) { stroke(path, with: shading, style: StrokeStyle(lineWidth: lineWidth)) }
    /// Text follows the translation, but not a scale or rotation yet.
    public func draw(_ text: Text, at point: CGPoint, anchor: UnitPoint = .center) {
        let resolved = text.resolve(in: environment), size = host.textEngine.measure(resolved, in: .unspecified).size, p = map(point)
        add(.text(resolved), frame: CGRect(x: p.x - size.width * anchor.x, y: p.y - size.height * anchor.y, width: size.width, height: size.height))
    }
    public func draw(_ text: Text, in rect: CGRect) { add(.text(text.resolve(in: environment)), frame: CGRect(origin: map(rect.origin), size: rect.size)) }
}

public struct Canvas<Symbols: View>: View, PrimitiveView {
    public typealias Body = Never
    let renderer: (inout GraphicsContext, CGSize) -> Void
    func makeNode(_ context: NodeContext) -> Node {
        LeafNode(context) { node, view in CanvasItem(id: node.host.itemID(node.id, 0), env: node.env, renderer: (view as! Self).renderer) }
    }
}
extension Canvas where Symbols == EmptyView {
    public init(opaque: Bool = false, rendersAsynchronously: Bool = false, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) { self.renderer = renderer }
}
final class CanvasItem: LayoutItem {
    let env: EnvironmentValues, renderer: (inout GraphicsContext, CGSize) -> Void
    init(id: Int, env: EnvironmentValues, renderer: @escaping (inout GraphicsContext, CGSize) -> Void) {
        (self.env, self.renderer) = (env, renderer)
        super.init(id: id)
    }
    override func computeSize(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    override func render(in rect: CGRect, _ proposal: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let recording = GraphicsContext.Recording()
        var graphics = GraphicsContext(bounds: node.bounds, recording: recording, host: context.host, environment: env)
        renderer(&graphics, rect.size)
        node.children = recording.nodes
        node.accessibility = AccessibilityProperties(isHidden: true)
        return [node]
    }
}
