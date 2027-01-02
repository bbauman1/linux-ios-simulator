import Foundation

/// Changes to how a view is drawn that leave its layout alone.
public protocol VisualEffect: Sendable, Animatable { var _changes: _VisualChanges { get } }
public struct _VisualChanges: Sendable { var list: [@Sendable (inout RenderNode, EnvironmentValues) -> Void] = [] }
public struct EmptyVisualEffect: VisualEffect { public init() {}; public var _changes: _VisualChanges { .init() } }
public struct _ChangedVisualEffect: VisualEffect { public let _changes: _VisualChanges }
extension VisualEffect {
    private func adding(_ change: @escaping @Sendable (inout RenderNode) -> Void) -> _ChangedVisualEffect { addingInEnvironment { node, _ in change(&node) } }
    func addingInEnvironment(_ change: @escaping @Sendable (inout RenderNode, EnvironmentValues) -> Void) -> _ChangedVisualEffect { .init(_changes: .init(list: _changes.list + [change])) }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some VisualEffect { adding { $0.transforms.append(.matrix([1, 0, 0, 0, 1, 0, Double(x), Double(y), 1])) } }
    public func offset(_ offset: CGSize) -> some VisualEffect { self.offset(x: offset.width, y: offset.height) }
    public func blendMode(_ mode: BlendMode) -> some VisualEffect { adding { $0.blendMode = mode } }
    public func opacity(_ opacity: Double) -> some VisualEffect { adding { $0.opacity *= opacity } }
    public func blur(radius: CGFloat, opaque: Bool = false) -> some VisualEffect { adding { $0.blurRadius = max($0.blurRadius, radius) } }
    public func scaleEffect(x: CGFloat = 1, y: CGFloat = 1, anchor: UnitPoint = .center) -> some VisualEffect { adding { $0.transforms.append(.scale(x: x, y: y, anchor: anchor)) } }
    public func scaleEffect(_ s: CGFloat, anchor: UnitPoint = .center) -> some VisualEffect { scaleEffect(x: s, y: s, anchor: anchor) }
    public func scaleEffect(_ s: CGSize, anchor: UnitPoint = .center) -> some VisualEffect { scaleEffect(x: s.width, y: s.height, anchor: anchor) }
    public func rotationEffect(_ angle: Angle, anchor: UnitPoint = .center) -> some VisualEffect { adding { $0.transforms.append(.rotation(radians: angle.radians, anchor: anchor)) } }
    public func rotation3DEffect(_ angle: Angle, axis: (x: CGFloat, y: CGFloat, z: CGFloat), anchor: UnitPoint = .center, anchorZ: CGFloat = 0, perspective: CGFloat = 1) -> some VisualEffect {
        let axis = [axis.x, axis.y, axis.z].map { Double($0) }
        return adding { $0.transforms.append(.rotation3D(radians: angle.radians, axis: axis, anchor: anchor, anchorZ: anchorZ, perspective: perspective)) }
    }
    public func brightness(_ amount: Double) -> some VisualEffect { adding { $0.addColors(.brightness(amount)) } }
    public func contrast(_ amount: Double) -> some VisualEffect { adding { $0.addColors(.contrast(amount)) } }
    public func saturation(_ amount: Double) -> some VisualEffect { adding { $0.addColors(.saturation(amount)) } }
    public func grayscale(_ amount: Double) -> some VisualEffect { adding { $0.addColors(.saturation(1 - amount)) } }
    public func hueRotation(_ angle: Angle) -> some VisualEffect { adding { $0.addColors(.hueRotation(angle.radians)) } }
}
private final class VisualEffectItem: UnaryItem {
    let effect: (GeometryProxy) -> _VisualChanges, env: EnvironmentValues
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, effect: @escaping (GeometryProxy) -> _VisualChanges) { (self.effect, self.env) = (effect, env); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        for change in effect(context.proxy(for: rect)).list { change(&node, env) }
        return [node]
    }
}

/// Four rows of five numbers that make new red, green, blue and alpha from the old ones and 1.
public struct ColorMatrix: Hashable, Sendable {
    @_spi(Host) public var values: [Double]
    /// Makes everything solid that isn't all but invisible.
    @_spi(Host) public static let solid = { var matrix = ColorMatrix(); matrix.values[18] = 45; return matrix }()
    /// Changes nothing.
    public init() { values = [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0] }
    public var r1: Float { get { Float(values[0]) } set { values[0] = Double(newValue) } }
    public var r2: Float { get { Float(values[1]) } set { values[1] = Double(newValue) } }
    public var r3: Float { get { Float(values[2]) } set { values[2] = Double(newValue) } }
    public var r4: Float { get { Float(values[3]) } set { values[3] = Double(newValue) } }
    public var r5: Float { get { Float(values[4]) } set { values[4] = Double(newValue) } }
    public var g1: Float { get { Float(values[5]) } set { values[5] = Double(newValue) } }
    public var g2: Float { get { Float(values[6]) } set { values[6] = Double(newValue) } }
    public var g3: Float { get { Float(values[7]) } set { values[7] = Double(newValue) } }
    public var g4: Float { get { Float(values[8]) } set { values[8] = Double(newValue) } }
    public var g5: Float { get { Float(values[9]) } set { values[9] = Double(newValue) } }
    public var b1: Float { get { Float(values[10]) } set { values[10] = Double(newValue) } }
    public var b2: Float { get { Float(values[11]) } set { values[11] = Double(newValue) } }
    public var b3: Float { get { Float(values[12]) } set { values[12] = Double(newValue) } }
    public var b4: Float { get { Float(values[13]) } set { values[13] = Double(newValue) } }
    public var b5: Float { get { Float(values[14]) } set { values[14] = Double(newValue) } }
    public var a1: Float { get { Float(values[15]) } set { values[15] = Double(newValue) } }
    public var a2: Float { get { Float(values[16]) } set { values[16] = Double(newValue) } }
    public var a3: Float { get { Float(values[17]) } set { values[17] = Double(newValue) } }
    public var a4: Float { get { Float(values[18]) } set { values[18] = Double(newValue) } }
    public var a5: Float { get { Float(values[19]) } set { values[19] = Double(newValue) } }
    init(_ values: [Double]) { self.values = values }
    /// Whether colors stay as they are, to far less than one step of 255.
    @_spi(Host) public var changesNothing: Bool { zip(values, Self().values).allSatisfy { abs($0 - $1) < 1e-4 } }
    private static func mixing(_ m: [Double], offset: Double = 0) -> Self { .init([m[0], m[1], m[2], 0, offset, m[3], m[4], m[5], 0, offset, m[6], m[7], m[8], 0, offset, 0, 0, 0, 1, 0]) }
    static func brightness(_ amount: Double) -> Self { mixing([1, 0, 0, 0, 1, 0, 0, 0, 1], offset: amount) }
    static func contrast(_ c: Double) -> Self { mixing([c, 0, 0, 0, c, 0, 0, 0, c], offset: (1 - c) / 2) }
    static func multiply(_ c: Color.Resolved) -> Self { .init([Double(c.red), 0, 0, 0, 0, 0, Double(c.green), 0, 0, 0, 0, 0, Double(c.blue), 0, 0, 0, 0, 0, Double(c.opacity), 0]) }
    static let invert = Self([-1, 0, 0, 0, 1, 0, -1, 0, 0, 1, 0, 0, -1, 0, 1, 0, 0, 0, 1, 0])
    static let luminanceToAlpha = Self([0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0.2125, 0.7154, 0.0721, 0, 0])
    // The matrices of the W3C's Filter Effects.
    static func saturation(_ s: Double) -> Self {
        mixing([0.213 + 0.787 * s, 0.715 - 0.715 * s, 0.072 - 0.072 * s, 0.213 - 0.213 * s, 0.715 + 0.285 * s, 0.072 - 0.072 * s, 0.213 - 0.213 * s, 0.715 - 0.715 * s, 0.072 + 0.928 * s])
    }
    static func hueRotation(_ angle: Double) -> Self {
        let c = cos(angle), s = sin(angle)
        return mixing([0.213 + 0.787 * c - 0.213 * s, 0.715 - 0.715 * c - 0.715 * s, 0.072 - 0.072 * c + 0.928 * s,
                       0.213 - 0.213 * c + 0.143 * s, 0.715 + 0.285 * c + 0.14 * s, 0.072 - 0.072 * c - 0.283 * s,
                       0.213 - 0.213 * c - 0.787 * s, 0.715 - 0.715 * c + 0.715 * s, 0.072 + 0.928 * c + 0.072 * s])
    }
    /// This one after `first`.
    func after(_ first: Self) -> Self {
        var result = [Double](repeating: 0, count: 20)
        for row in 0..<4 { for column in 0..<5 {
            result[row * 5 + column] = (0..<4).reduce(column == 4 ? values[row * 5 + 4] : 0) { $0 + values[row * 5 + $1] * first.values[$1 * 5 + column] }
        } }
        return Self(result)
    }
}
extension RenderNode { mutating func addColors(_ matrix: ColorMatrix) { colors = colors.map { matrix.after($0) } ?? matrix } }
public enum BlendMode: Hashable, Sendable {
    case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn, softLight, hardLight, difference, exclusion
    case hue, saturation, color, luminosity, sourceAtop, destinationOver, destinationOut, plusDarker, plusLighter
}
extension View {
    /// Changes how the view is drawn, from where it is.
    nonisolated public func visualEffect(_ effect: @escaping @Sendable (EmptyVisualEffect, GeometryProxy) -> some VisualEffect) -> some View {
        modifyItems { VisualEffectItem($0, id: $1, env: $2) { effect(EmptyVisualEffect(), $0)._changes } }
    }
    nonisolated public func blendMode(_ mode: BlendMode) -> some View { effect { $0.blendMode = mode } }
    nonisolated public func brightness(_ amount: Double) -> some View { effect { $0.colors = .brightness(amount) } }
    nonisolated public func contrast(_ amount: Double) -> some View { effect { $0.colors = .contrast(amount) } }
    nonisolated public func saturation(_ amount: Double) -> some View { effect { $0.colors = .saturation(amount) } }
    nonisolated public func grayscale(_ amount: Double) -> some View { effect { $0.colors = .saturation(1 - amount) } }
    nonisolated public func hueRotation(_ angle: Angle) -> some View { effect { $0.colors = .hueRotation(angle.radians) } }
    nonisolated public func colorInvert() -> some View { effect { $0.colors = .invert } }
    nonisolated public func luminanceToAlpha() -> some View { effect { $0.colors = .luminanceToAlpha } }
    nonisolated public func colorMultiply(_ color: Color) -> some View {
        modifyItems { base, id, env in
            let matrix = ColorMatrix.multiply(color.resolve(in: env))
            return EffectItem(base, id: id, env: env) { $0.colors = matrix }
        }
    }
}

// MARK: - Safe area

/// Keeps the content clear of the edges, while scroll views and backgrounds inside still reach them.
private final class SafeAreaPaddingItem: UnaryItem {
    let insets: EdgeInsets
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, insets: EdgeInsets) { self.insets = insets; super.init(base, id: id, env: env) }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { p.inset(by: insets) }
    override func childOrigin(_ p: ProposedViewSize) -> CGPoint { CGPoint(x: insets.leading, y: insets.top) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let size = super.computeSize(p)
        return CGSize(width: size.width + insets.width, height: size.height + insets.height)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        // Setting the safe area forgets the room for bars, which no padding must not do.
        if insets == EdgeInsets() { return super.render(in: rect, p, context) }
        let inner = childRect(rect, p).offsetBy(dx: context.origin.x, dy: context.origin.y), safe = context.safeArea
        let (left, right) = isRightToLeft ? (insets.trailing, insets.leading) : (insets.leading, insets.trailing)
        var context = context
        // Away from the edge of the safe area, content reaches no further than the padding does.
        let whole = rect.offsetBy(dx: context.origin.x, dy: context.origin.y), window = context.container
        let from = CGPoint(x: left > 0 && whole.minX > safe.minX + 0.5 ? max(window.minX, whole.minX) : window.minX, y: insets.top > 0 && whole.minY > safe.minY + 0.5 ? max(window.minY, whole.minY) : window.minY)
        let to = CGPoint(x: right > 0 && whole.maxX < safe.maxX - 0.5 ? min(window.maxX, whole.maxX) : window.maxX, y: insets.bottom > 0 && whole.maxY < safe.maxY - 0.5 ? min(window.maxY, whole.maxY) : window.maxY)
        context.container = CGRect(x: from.x, y: from.y, width: max(0, to.x - from.x), height: max(0, to.y - from.y))
        let minX = left > 0 ? max(safe.minX, inner.minX) : safe.minX, minY = insets.top > 0 ? max(safe.minY, inner.minY) : safe.minY + insets.top  // less than 0 takes back what one around it added
        context.safeArea = CGRect(x: minX, y: minY, width: max(0, (right > 0 ? min(safe.maxX, inner.maxX) : safe.maxX) - minX), height: max(0, (insets.bottom > 0 ? min(safe.maxY, inner.maxY) : safe.maxY) - minY))
        return super.render(in: rect, p, context)
    }
}
extension View {
    /// The room that a scene keeps free around its content. 16 points, or 20 with the regular width: from memory, not measured.
    nonisolated public func scenePadding(_ edges: Edge.Set = .all) -> some View { modifier(ScenePaddingModifier(edges: edges)) }
    nonisolated public func scenePadding(_ padding: ScenePadding, edges: Edge.Set = .all) -> some View { modifier(ScenePaddingModifier(edges: edges)) }
    nonisolated public func safeAreaPadding(_ insets: EdgeInsets) -> some View { modifyItems { SafeAreaPaddingItem($0, id: $1, env: $2, insets: insets) } }
    nonisolated public func safeAreaPadding(_ edges: Edge.Set = .all, _ length: CGFloat? = nil) -> some View { safeAreaPadding(EdgeInsets(edges, length ?? 16)) }
    nonisolated public func safeAreaPadding(_ length: CGFloat) -> some View { safeAreaPadding(EdgeInsets(.all, length)) }
}

/// Which room `scenePadding` adds. All kinds are the same here.
public struct ScenePadding: Equatable, Sendable {
    let name: String
    public static let minimum = Self(name: "minimum")
}
struct ScenePaddingModifier: ViewModifier {
    let edges: Edge.Set
    @Environment(\.horizontalSizeClass) private var sizeClass
    func body(content: Content) -> some View { content.padding(edges, sizeClass == .regular ? 20 : 16) }
}
