import Foundation

// Liquid Glass, and the bars and alerts that iOS 26 and later make of it. The renderer draws the
// glass itself, see "Liquid Glass" in rendering/README.md. Sizes here are measured on the iOS 27.2
// captures in test-apps.

/// Glass over whatever is drawn before it, in the node's own coordinates.
@_spi(Host) public struct GlassDrawing: Hashable, Sendable {
    public enum Kind: Int, Sendable { case regular = 1, clear, frosted, lens }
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
    enum Kind { case regular, clear, frosted, lens, identity }
    var kind: Kind, tint: Color? = nil, isInteractive = false
    public static let regular = Self(kind: .regular), clear = Self(kind: .clear)
    /// No glass at all.
    public static let identity = Self(kind: .identity)
    static let frosted = Self(kind: .frosted), lens = Self(kind: .lens)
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
        case .lens: kind = .lens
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
///
/// The selection is a grey capsule. Under a finger it lifts into a clear lens, which follows the finger and shows the tabs
/// under it larger. The tabs are there twice: in black outside of the capsule, and in the tint colour inside of it.
/// Measured on tab-drag-light.mp4 of test-apps/06-store-uikit; UITabBarController.m in uikit does the same.
struct GlassTabBar: View {
    let labels: [TabItemKey.Item], current: Int, select: @MainActor (Int) -> Void
    /// Neighbouring selection capsules would overlap by this much.
    private static let overlap: CGFloat = 7 + 1 / 3, inset: CGFloat = 4, height: CGFloat = 62
    /// How far the lens reaches beyond the capsule, and how much it and the bar grow.
    private static let reach: CGFloat = 8.6, magnification: CGFloat = 1.15, growth: CGFloat = 1.0765
    private struct Selection: Equatable { var x: CGFloat, isLifted: Bool }
    @State private var pressed: Int?
    /// The tab where a drag began, and how far it went.
    @State private var drag: (from: Int, distance: CGFloat)?
    var body: some View {
        GeometryReader { space in
            let count = CGFloat(max(labels.count, 1)), extra = 2 * Self.inset + Self.overlap
            let pitch = min(86 + 2 / 3, (space.size.width - 42 - extra) / count), width = pitch * count + extra
            let last = pitch * (count - 1), x = drag.map { min(max(pitch * CGFloat($0.from) + $0.distance, 0), last) } ?? pitch * CGFloat(pressed ?? current)
            let selection = Selection(x: x, isLifted: drag != nil || pressed != nil), isLifted = selection.isLifted
            let pill = CGRect(x: Self.inset + x, y: Self.inset, width: pitch + Self.overlap, height: Self.height - 2 * Self.inset)
                .insetBy(dx: isLifted ? -Self.reach : 0, dy: isLifted ? -Self.reach : 0)
            ZStack(alignment: .topLeading) {
                // Brightens the glass by a twentieth and keeps its colours.
                Capsule().fill(Color(white: isLifted ? 0.05 : 0)).glassGlow()
                Capsule().fill(Color.black.opacity(isLifted ? 0 : 1)).glassBlend(isFill: true)
                    .frame(width: pill.width, height: pill.height).offset(x: pill.minX, y: pill.minY)
                HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { offset, item in
                        tab(item, pitch).contentShape(Rectangle())
                            .buttonBehavior({ select(offset) }) { pressed = $0 ? offset : nil }
                            .accessibilityValue(item.badge ?? Text(verbatim: ""))
                    }
                }
                .padding(.horizontal, extra / 2)
                .mask { PillShape(pill: pill, isHole: true).fill(Color.black, style: FillStyle(eoFill: true)) }
                HStack(spacing: 0) {
                    ForEach(Array(labels.enumerated()), id: \.offset) { _, item in
                        tab(item, pitch, isSelected: true).scaleEffect(isLifted ? Self.magnification : 1)
                    }
                }
                .padding(.horizontal, extra / 2)
                .clipShape(PillShape(pill: pill, isHole: false))
                .allowsHitTesting(false).accessibilityHidden(true)
                Color.clear.frame(width: pill.width, height: pill.height).glassEffect(.lens).opacity(isLifted ? 1 : 0)
                    .offset(x: pill.minX, y: pill.minY).allowsHitTesting(false).accessibilityHidden(true)
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
            .glassEffect(.regular)
            .scaleEffect(isLifted ? Self.growth : 1)
            .gesture(DragGesture(minimumDistance: 3).onChanged { value in
                drag = (drag?.from ?? nearest(value.startLocation.x - extra / 2 - pitch / 2, pitch), value.translation.width)
            }.onEnded { value in
                let end = nearest(pitch * CGFloat(drag?.from ?? current) + value.translation.width, pitch)
                drag = nil
                select(end)
            })
            .animation(.spring(response: drag == nil ? 0.2 : 0.1, dampingFraction: 1), value: selection)
            .frame(width: space.size.width)
        }
        .frame(height: 49)
    }
    private func nearest(_ x: CGFloat, _ pitch: CGFloat) -> Int { min(max(Int((x / pitch).rounded()), 0), max(labels.count - 1, 0)) }
    private func tab(_ item: TabItemKey.Item, _ pitch: CGFloat, isSelected: Bool = false) -> some View {
        TabLabel(content: item.label).fontWeight(isSelected ? .semibold : nil).glassBlend(isEnabled: isSelected)
            .foregroundStyle(isSelected ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
            .frame(width: pitch, height: Self.height, alignment: .top)
            .overlay(alignment: .top) { if let badge = item.badge { TabBadge(label: badge).offset(x: 20, y: 6 + 1 / 3) } }
    }
}
/// The selection capsule, or everything but it.
private struct PillShape: Shape {
    let pill: CGRect, isHole: Bool
    nonisolated func path(in rect: CGRect) -> Path {
        let capsule = Capsule().path(in: pill)
        guard isHole else { return capsule }
        var path = Path(rect.insetBy(dx: -20, dy: -20))
        path.addPath(capsule)
        return path
    }
}
extension View {
    fileprivate func glassGlow() -> some View { effect { $0.glassBlend = GlassBlend(isFill: true, isDark: false, isGlow: true) } }
    /// Lets the light of the glass below through. For coloured labels, and the capsule that marks a selection.
    func glassBlend(isFill: Bool = false, isEnabled: Bool = true) -> some View { modifier(GlassBlendModifier(isFill: isFill, isEnabled: isEnabled)) }
}
private struct GlassBlendModifier: ViewModifier {
    let isFill: Bool, isEnabled: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let blend = isEnabled ? GlassBlend(isFill: isFill, isDark: scheme == .dark) : nil
        content.effect { $0.glassBlend = blend }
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
