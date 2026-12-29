import Foundation

// Liquid Glass, and the bars and alerts that iOS 26 and later make of it. The renderer draws the
// glass itself, see "Liquid Glass" in rendering/README.md. Sizes here are measured on the iOS 27.2
// captures in test-apps.

/// Glass over whatever is drawn before it, in the node's own coordinates.
@_spi(Host) public struct GlassDrawing: Hashable, Sendable {
    public enum Kind: Int, Sendable { case regular = 1, clear, frosted }
    public struct Shape: Hashable, Sendable { public var rect: CGRect, cornerRadius: CGFloat }
    public var kind: Kind, isDark: Bool
    public var tint: Color.Resolved?
    /// Shapes closer than about half of this flow together.
    public var spacing: CGFloat = 0
    public var shapes: [Shape] = []
    public var opacity = 1.0
}

private struct SystemVersionKey: EnvironmentKey { static var defaultValue: Int { 18 } }
extension EnvironmentValues {
    /// The iOS version whose look the bars and alerts take: 18 or 27.
    @_spi(Host) public var systemVersion: Int { get { self[SystemVersionKey.self] } set { self[SystemVersionKey.self] = newValue } }
    var usesGlass: Bool { systemVersion >= 26 }
}

// MARK: - Public interface

public struct Glass: Equatable, Sendable {
    enum Kind { case regular, clear, frosted, identity }
    var kind: Kind, tint: Color? = nil, isInteractive = false
    public static let regular = Self(kind: .regular), clear = Self(kind: .clear)
    /// No glass at all.
    public static let identity = Self(kind: .identity)
    static let frosted = Self(kind: .frosted)
    public func tint(_ color: Color?) -> Glass { var copy = self; copy.tint = color; return copy }
    /// Interactive glass does not react to touches yet.
    public func interactive(_ isEnabled: Bool = true) -> Glass { var copy = self; copy.isInteractive = isEnabled; return copy }
}
public struct DefaultGlassEffectShape: Shape {
    public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Capsule().path(in: rect) }
}
extension View {
    /// Glass has the shape of a rounded rectangle, capsule or circle. Any other shape gets the box around it.
    public func glassEffect<S: Shape>(_ glass: Glass = .regular, in shape: S = DefaultGlassEffectShape(), isEnabled: Bool = true) -> some View {
        modifyItems { base, id, env in GlassItem(base, id: id, env: env, glass: isEnabled ? glass : .identity, shape: shape) }
    }
}
/// Draws the glass of everything inside as one piece, below the contents.
public struct GlassEffectContainer<Content: View>: View {
    let spacing: CGFloat?, content: Content
    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.spacing, self.content) = (spacing, content()) }
    public var body: some View { content.modifyItems { [spacing] in GlassContainerItem($0, id: $1, env: $2, spacing: spacing ?? 8) } }
}

public struct GlassButtonStyle: ButtonStyle {
    let glass: Glass
    public init(_ glass: Glass = .regular) { self.glass = glass }
    public func makeBody(configuration: Configuration) -> some View { GlassButtonBody(configuration: configuration, glass: glass, isProminent: false) }
}
public struct GlassProminentButtonStyle: ButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { GlassButtonBody(configuration: configuration, glass: .regular, isProminent: true) }
}
extension ButtonStyle where Self == GlassButtonStyle {
    public static var glass: Self { .init() }
    public static func glass(_ glass: Glass) -> Self { .init(glass) }
}
extension ButtonStyle where Self == GlassProminentButtonStyle { public static var glassProminent: Self { .init() } }
private struct GlassButtonBody: View {
    let configuration: ButtonStyleConfiguration, glass: Glass, isProminent: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.self) private var environment
    var body: some View {
        let tint = isProminent ? Color(environment.tintColor) : glass.tint
        configuration.label
            .foregroundStyle(!isEnabled ? AnyShapeStyle(HierarchicalShapeStyle.tertiary) : isProminent ? AnyShapeStyle(Color.white) : AnyShapeStyle(Color.primary))
            .padding(.horizontal, 12).padding(.vertical, 7).frame(minHeight: 34)
            .contentShape(Capsule())
            .glassEffect(glass.tint(isEnabled ? tint : nil))
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
private extension EnvironmentValues {
    var tintColor: Color.Resolved { if case .color(let c) = TintShapeStyle().paint(in: self) { return c } else { return Color.accentColor.resolve(in: self) } }
}

// MARK: - Items

private final class GlassItem: UnaryItem {
    let glass: Glass, isDark: Bool, tint: Color.Resolved?, shape: any Shape
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, glass: Glass, shape: any Shape) {
        (self.glass, self.shape, isDark, tint) = (glass, shape, env.colorScheme == .dark, glass.tint?.resolve(in: env))
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        let kind: GlassDrawing.Kind
        switch glass.kind {
        case .identity: return [node]
        case .regular: kind = .regular
        case .clear: kind = .clear
        case .frosted: kind = .frosted
        }
        let box = shape.path(in: node.bounds).boundingRect, half = min(box.width, box.height) / 2, radius: CGFloat
        switch shape {
        case is DefaultGlassEffectShape, is Capsule, is Circle: radius = half
        case let shape as RoundedRectangle: radius = min(shape.cornerSize.width, half)
        default: radius = 0
        }
        // The glass is a node of its own below the content, so that a container can collect it.
        var pane = RenderNode(id: -id, frame: node.bounds)
        pane.content = .glass(GlassDrawing(kind: kind, isDark: isDark, tint: tint, shapes: [.init(rect: box, cornerRadius: radius)]))
        node.children.insert(pane, at: 0)
        return [node]
    }
}
private final class GlassContainerItem: UnaryItem {
    let spacing: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, spacing: CGFloat) { self.spacing = spacing; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        // One pane for each look. Glass that is transformed, clipped or faded stays where it is.
        var panes: [GlassDrawing] = []
        func collect(_ node: inout RenderNode, _ origin: CGPoint) {
            guard node.transforms.isEmpty, node.clip == nil, node.mask == nil, node.opacity == 1, node.shadow == nil, node.blurRadius == 0 else { return }
            let origin = origin + node.frame.origin
            if case .glass(let glass) = node.content {
                node.content = .group
                let shapes = glass.shapes.map { GlassDrawing.Shape(rect: $0.rect.offsetBy(dx: origin.x, dy: origin.y), cornerRadius: $0.cornerRadius) }
                var look = glass
                (look.shapes, look.spacing) = ([], spacing)
                if let index = panes.firstIndex(where: { var other = $0; other.shapes = []; return other == look }) { panes[index].shapes += shapes } else { look.shapes = shapes; panes.append(look) }
            }
            for index in node.children.indices { collect(&node.children[index], origin) }
        }
        for index in node.children.indices { collect(&node.children[index], .zero) }
        for (index, glass) in panes.enumerated().reversed() {
            var pane = RenderNode(id: -id - index * (1 << 40), frame: node.bounds)
            pane.content = .glass(glass)
            node.children.insert(pane, at: 0)
        }
        return [node]
    }
}

// MARK: - Tab bar

/// The floating tab bar. It starts at the top of the space the iOS 18 bar would have and hangs 13 points into the safe area.
struct GlassTabBar: View {
    let labels: [TabItemKey.Item], current: Int, select: @MainActor (Int) -> Void
    @Environment(\.colorScheme) private var scheme
    /// Neighbouring selection capsules would overlap by this much.
    private static let overlap: CGFloat = 7 + 1 / 3, inset: CGFloat = 4, height: CGFloat = 62
    var body: some View {
        GeometryReader { space in
            let count = CGFloat(max(labels.count, 1)), extra = 2 * Self.inset + Self.overlap
            let pitch = min(86 + 2 / 3, (space.size.width - 42 - extra) / count), width = pitch * count + extra
            ZStack(alignment: .topLeading) {
                Capsule().fill(Color.black.opacity(scheme == .dark ? 0.3 : 0.057))
                    .frame(width: pitch + Self.overlap, height: Self.height - 2 * Self.inset)
                    .offset(x: Self.inset + pitch * CGFloat(current), y: Self.inset)
                    .animation(.snappy, value: current)
                HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { offset, item in
                        Button { select(offset) } label: {
                            TabLabel(content: item.label).fontWeight(offset == current ? .semibold : nil)
                                .foregroundStyle(offset == current ? AnyShapeStyle(GlassTintStyle()) : AnyShapeStyle(Color.primary))
                                .frame(width: pitch, height: Self.height, alignment: .top).contentShape(Rectangle())
                                .overlay(alignment: .top) { if let badge = item.badge { TabBadge(label: badge).offset(x: 20, y: 6 + 1 / 3) } }
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(item.badge ?? Text(verbatim: ""))
                    }
                }
                .padding(.horizontal, extra / 2)
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
            .glassEffect(.regular)
            .frame(width: space.size.width)
        }
        .frame(height: 49)
    }
}
/// The tint of content on glass: a little darker in light appearance and much lighter in dark. Measured with blue on iOS 27.2.
struct GlassTintStyle: PaintableStyle {
    func paint(in env: EnvironmentValues) -> Paint {
        guard case .color(var color) = TintShapeStyle().paint(in: env), !env.isTintDimmed else { return TintShapeStyle().paint(in: env) }
        let change: Float = env.colorScheme == .dark ? 78 / 255 : -14 / 255
        func shift(_ value: Float) -> Float { min(max(value + change, 0), 1) }
        (color.red, color.green, color.blue) = (shift(color.red), shift(color.green), shift(color.blue))
        return .color(color)
    }
}
struct TabBadge: View {
    let label: Text
    var body: some View {
        label.font(.system(size: 13)).foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
            .background(Color.red, in: Capsule()).accessibilityHidden(true)
    }
}

// MARK: - Bar buttons

extension View {
    /// The glass behind one bar button, or behind a group of them.
    func barButtonGlass(tint: Color? = nil) -> some View {
        frame(minWidth: 44, minHeight: 44).fixedSize().glassEffect(.regular.tint(tint))
    }
}
