import Foundation

// Shapes made from other shapes, shape views that can be painted again, and shapes that follow their container.

/// The outline of a shape as a shape of its own, which can be filled, clipped to or trimmed.
public struct _StrokedShape<S: Shape>: Shape {
    var shape: S, style: StrokeStyle
    nonisolated public static var role: ShapeRole { .stroke }
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { shape.layoutDirectionBehavior }
    nonisolated public func path(in rect: CGRect) -> Path {
        #if canImport(CoreGraphics)
        shape.path(in: rect).strokedPath(style)
        #else
        shape.path(in: rect)
        #endif
    }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { shape.sizeThatFits(proposal) }
    nonisolated public var animatableData: AnimatablePair<S.AnimatableData, CGFloat> {
        get { .init(shape.animatableData, style.lineWidth) }
        set { (shape.animatableData, style.lineWidth) = (newValue.first, newValue.second) }
    }
}
/// Always as large as `size`, from the corner of its space.
public struct _SizedShape<S: Shape>: Shape {
    var shape: S, size: CGSize, anchor = UnitPoint.topLeading
    nonisolated public func path(in rect: CGRect) -> Path { shape.path(in: CGRect(x: rect.minX + (rect.width - size.width) * anchor.x, y: rect.minY + (rect.height - size.height) * anchor.y, width: size.width, height: size.height)) }
    nonisolated public var animatableData: AnimatablePair<S.AnimatableData, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(shape.animatableData, .init(size.width, size.height)) }
        set { (shape.animatableData, size) = (newValue.first, CGSize(width: newValue.second.first, height: newValue.second.second)) }
    }
}
public struct ScaledShape<Content: Shape>: Shape {
    public var shape: Content, scale: CGSize, anchor: UnitPoint
    nonisolated public init(shape: Content, scale: CGSize, anchor: UnitPoint = .center) { (self.shape, self.scale, self.anchor) = (shape, scale, anchor) }
    nonisolated public func path(in rect: CGRect) -> Path {
        let x = rect.minX + anchor.x * rect.width, y = rect.minY + anchor.y * rect.height
        return shape.path(in: rect).mapPoints { CGPoint(x: x + ($0.x - x) * scale.width, y: y + ($0.y - y) * scale.height) }
    }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { shape.sizeThatFits(proposal) }
    nonisolated public var animatableData: AnimatablePair<Content.AnimatableData, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(shape.animatableData, .init(scale.width, scale.height)) }
        set { (shape.animatableData, scale) = (newValue.first, CGSize(width: newValue.second.first, height: newValue.second.second)) }
    }
}
public struct RotatedShape<Content: Shape>: Shape {
    public var shape: Content, angle: Angle, anchor: UnitPoint
    nonisolated public init(shape: Content, angle: Angle, anchor: UnitPoint = .center) { (self.shape, self.angle, self.anchor) = (shape, angle, anchor) }
    nonisolated public func path(in rect: CGRect) -> Path {
        let x = rect.minX + anchor.x * rect.width, y = rect.minY + anchor.y * rect.height, c = CGFloat(cos(angle.radians)), s = CGFloat(sin(angle.radians))
        return shape.path(in: rect).mapPoints { CGPoint(x: x + ($0.x - x) * c - ($0.y - y) * s, y: y + ($0.x - x) * s + ($0.y - y) * c) }
    }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { shape.sizeThatFits(proposal) }
    nonisolated public var animatableData: AnimatablePair<Content.AnimatableData, Double> {
        get { .init(shape.animatableData, angle.radians) }
        set { (shape.animatableData, angle) = (newValue.first, .radians(newValue.second)) }
    }
}
public struct OffsetShape<Content: Shape>: Shape {
    public var shape: Content, offset: CGSize
    nonisolated public init(shape: Content, offset: CGSize) { (self.shape, self.offset) = (shape, offset) }
    nonisolated public func path(in rect: CGRect) -> Path { shape.path(in: rect).offsetBy(dx: offset.width, dy: offset.height) }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { shape.sizeThatFits(proposal) }
    nonisolated public var animatableData: AnimatablePair<Content.AnimatableData, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(shape.animatableData, .init(offset.width, offset.height)) }
        set { (shape.animatableData, offset) = (newValue.first, CGSize(width: newValue.second.first, height: newValue.second.second)) }
    }
}
extension ScaledShape: InsettableShape where Content: InsettableShape {
    nonisolated public func inset(by amount: CGFloat) -> ScaledShape<Content.InsetShape> { .init(shape: shape.inset(by: amount), scale: scale, anchor: anchor) }
}
extension RotatedShape: InsettableShape where Content: InsettableShape {
    nonisolated public func inset(by amount: CGFloat) -> RotatedShape<Content.InsetShape> { .init(shape: shape.inset(by: amount), angle: angle, anchor: anchor) }
}
extension OffsetShape: InsettableShape where Content: InsettableShape {
    nonisolated public func inset(by amount: CGFloat) -> OffsetShape<Content.InsetShape> { .init(shape: shape.inset(by: amount), offset: offset) }
}
extension Shape {
    nonisolated public func stroke(lineWidth: CGFloat = 1) -> some Shape { _StrokedShape(shape: self, style: StrokeStyle(lineWidth: lineWidth)) }
    nonisolated public func stroke(style: StrokeStyle) -> some Shape { _StrokedShape(shape: self, style: style) }
    nonisolated public func size(_ size: CGSize, anchor: UnitPoint) -> some Shape { _SizedShape(shape: self, size: size, anchor: anchor) }
    nonisolated public func size(width: CGFloat, height: CGFloat, anchor: UnitPoint) -> some Shape { _SizedShape(shape: self, size: CGSize(width: width, height: height), anchor: anchor) }
    nonisolated public func size(_ size: CGSize) -> some Shape { _SizedShape(shape: self, size: size) }
    nonisolated public func size(width: CGFloat, height: CGFloat) -> some Shape { _SizedShape(shape: self, size: CGSize(width: width, height: height)) }
    nonisolated public func scale(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> ScaledShape<Self> { .init(shape: self, scale: CGSize(width: x, height: y), anchor: anchor) }
    nonisolated public func scale(_ scale: CGFloat, anchor: UnitPoint = .center) -> ScaledShape<Self> { .init(shape: self, scale: CGSize(width: scale, height: scale), anchor: anchor) }
    nonisolated public func rotation(_ angle: Angle, anchor: UnitPoint = .center) -> RotatedShape<Self> { .init(shape: self, angle: angle, anchor: anchor) }
    nonisolated public func offset(_ offset: CGSize) -> OffsetShape<Self> { .init(shape: self, offset: offset) }
    nonisolated public func offset(_ offset: CGPoint) -> OffsetShape<Self> { .init(shape: self, offset: CGSize(width: offset.x, height: offset.y)) }
    nonisolated public func offset(x: CGFloat = 0, y: CGFloat = 0) -> OffsetShape<Self> { .init(shape: self, offset: CGSize(width: x, height: y)) }
}

// MARK: Painting a shape more than once

/// A painted shape that can be painted again, as in `Circle().fill(.red).stroke(.blue)`.
@MainActor @preconcurrency public protocol ShapeView<Content>: View {
    associatedtype Content: Shape
    var shape: Content { get }
}
extension _ShapeView: ShapeView {}
public struct FillShapeView<Content: Shape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, fillStyle: FillStyle, background: Background
    nonisolated public init(shape: Content, style: Style, fillStyle: FillStyle, background: Background) { (self.shape, self.style, self.fillStyle, self.background) = (shape, style, fillStyle, background) }
    public var body: some View { background.overlay(shape.fill(style, style: fillStyle)) }
}
public struct StrokeShapeView<Content: Shape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background
    nonisolated public init(shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background) { (self.shape, self.style, self.strokeStyle, self.isAntialiased, self.background) = (shape, style, strokeStyle, isAntialiased, background) }
    public var body: some View { background.overlay(shape.stroke(style, style: strokeStyle)) }
}
public struct StrokeBorderShapeView<Content: InsettableShape, Style: ShapeStyle, Background: View>: ShapeView {
    public var shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background
    nonisolated public init(shape: Content, style: Style, strokeStyle: StrokeStyle, isAntialiased: Bool, background: Background) { (self.shape, self.style, self.strokeStyle, self.isAntialiased, self.background) = (shape, style, strokeStyle, isAntialiased, background) }
    public var body: some View {
        let line = shape.inset(by: strokeStyle.lineWidth / 2).stroke(style, style: strokeStyle)
        if Background.self == EmptyView.self { line } else { background.overlay(line) }
    }
}
extension ShapeView {
    public func fill<S: ShapeStyle>(_ content: S = ForegroundStyle(), style: FillStyle = FillStyle()) -> FillShapeView<Content, S, Self> { .init(shape: shape, style: content, fillStyle: style, background: self) }
    public func stroke<S: ShapeStyle>(_ content: S, style: StrokeStyle, antialiased: Bool = true) -> StrokeShapeView<Content, S, Self> { .init(shape: shape, style: content, strokeStyle: style, isAntialiased: antialiased, background: self) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> StrokeShapeView<Content, S, Self> { stroke(content, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
extension ShapeView where Content: InsettableShape {
    public func strokeBorder<S: ShapeStyle>(_ content: S = ForegroundStyle(), style: StrokeStyle, antialiased: Bool = true) -> StrokeBorderShapeView<Content, S, Self> { .init(shape: shape, style: content, strokeStyle: style, isAntialiased: antialiased, background: self) }
    public func strokeBorder<S: ShapeStyle>(_ content: S = ForegroundStyle(), lineWidth: CGFloat = 1, antialiased: Bool = true) -> StrokeBorderShapeView<Content, S, Self> { strokeBorder(content, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}
extension InsettableShape {
    public func strokeBorder<S: ShapeStyle>(_ content: S = ForegroundStyle(), style: StrokeStyle, antialiased: Bool = true) -> StrokeBorderShapeView<Self, S, EmptyView> { .init(shape: self, style: content, strokeStyle: style, isAntialiased: antialiased, background: EmptyView()) }
    public func strokeBorder<S: ShapeStyle>(_ content: S = ForegroundStyle(), lineWidth: CGFloat = 1, antialiased: Bool = true) -> StrokeBorderShapeView<Self, S, EmptyView> { strokeBorder(content, style: StrokeStyle(lineWidth: lineWidth), antialiased: antialiased) }
}

// MARK: The shape of a container

/// Takes the shape of the container that it is in, with corners that share their center with the container's. Without a container it is a rectangle.
public struct ContainerRelativeShape: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    var amount: CGFloat = 0
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path {
        let rect = rect.insetBy(dx: amount, dy: amount)
        guard !rect.isNull else { return Path() }
        return ContainerArea.current.flatMap { $0.isScreen ? nil : $0.path(in: rect) } ?? Path(rect)
    }
    nonisolated public func inset(by amount: CGFloat) -> some InsettableShape { var new = self; new.amount += amount; return new }
}
extension Shape where Self == ContainerRelativeShape { nonisolated public static var containerRelative: ContainerRelativeShape { .init() } }
/// A container on the screen, and where what is being drawn starts in the window.
struct ContainerArea {
    let shape: any InsettableShape, frame: CGRect
    var origin = CGPoint.zero
    /// The whole screen, whose corners only concentric shapes follow.
    var isScreen = false
    /// How round the corners of the phone's screen are, on iOS 27. Told by its size.
    static func screen(_ size: CGSize) -> ContainerArea? {
        let radius: CGFloat? = switch (min(size.width, size.height), max(size.width, size.height)) {
        case (402, 874), (440, 956), (420, 912): 62
        case (393, 852), (430, 932): 55
        case (390, 844): 47 + 1 / 3
        case (428, 926): 53 + 1 / 3
        default: nil
        }
        return radius.map { ContainerArea(shape: RoundedRectangle(cornerRadius: $0), frame: CGRect(origin: .zero, size: size), isScreen: true) }
    }
    /// Shapes are only given their own rectangle, so this is set around drawing them. Drawing happens on one thread.
    nonisolated(unsafe) static var current: ContainerArea?

    func path(in rect: CGRect) -> Path {
        let place = rect.offsetBy(dx: origin.x, dy: origin.y)
        let gap = max(min(place.minX - frame.minX, place.minY - frame.minY, frame.maxX - place.maxX, frame.maxY - place.maxY), 0)
        func path(_ shape: some InsettableShape) -> Path { shape.inset(by: gap).path(in: rect.insetBy(dx: -gap, dy: -gap)) }
        return path(shape)
    }
    @MainActor static func drawing<R>(_ area: ContainerArea?, at origin: CGPoint, _ draw: () -> R) -> R {
        guard var area else { return draw() }
        area.origin = origin
        let old = current
        current = area
        defer { current = old }
        return draw()
    }
}
private final class ContainerShapeItem<S: InsettableShape>: UnaryItem {
    let shape: S
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, shape: S) { self.shape = shape; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var context = context
        context.containerShape = ContainerArea(shape: shape, frame: rect.offsetBy(dx: context.origin.x, dy: context.origin.y))
        return super.render(in: rect, p, context)
    }
}
extension View {
    nonisolated public func containerShape<T: InsettableShape>(_ shape: T) -> some View { modifyItems { ContainerShapeItem($0, id: $1, env: $2, shape: shape) } }
}
