import Foundation

// Liquid Glass, and the bars and alerts that iOS 26 and later make of it. The renderer draws the
// glass itself, see "Liquid Glass" in rendering/README.md. Sizes here are measured on the iOS 27.2
// captures in test-apps.

/// Glass over whatever is drawn before it, in the node's own coordinates.
@_spi(Host) public struct GlassDrawing: Hashable, Sendable {
    public enum Kind: Int, Sendable { case regular = 1, clear, frosted, lens, keyboard, lensBelow }
    /// Of a popover. Where its middle is along that side of the glass, from the left or the top. The sides are 1 above, 2 below, 4 left and 8 right.
    public struct Arrow: Hashable, Sendable { public var at: CGFloat, height: CGFloat, side: Int32 }
    public struct Shape: Hashable, Sendable {
        public var rect: CGRect, cornerRadius: CGFloat
        /// Nil for the same as at the top.
        public var bottomRadius: CGFloat? = nil
        public var arrow: Arrow? = nil
        /// The round ends of a capsule ease into its long sides.
        public var isEased = false
        /// Any other shape, counted in `rect`: from 0 to 1 along each side. The radii then don't matter.
        public var outline: Path? = nil
        /// In a container, pieces with the same one become a single piece.
        var union: GlassUnion?
        /// From `glassEffectID`.
        var match: GlassUnion?
    }
    public var kind: Kind, isDark: Bool
    public var tint: Color.Resolved?
    /// Shapes closer than about half of this flow together.
    public var spacing: CGFloat = 0
    public var shapes: [Shape] = []
    public var opacity = 1.0
    /// Lies on other glass, so a container around both leaves it there.
    var isApart = false
    /// The light along the edge lies over the content. It is drawn on its own only where that makes a difference.
    public enum Light: Int, Sendable { case included, left, only }
    public var light = Light.included
    /// From `.blur(radius:)` around it. In a layer of its own the glass would see nothing.
    public var blur: CGFloat = 0
}

extension Path {
    /// From 0 to 1 across the box.
    fileprivate func inUnits(of box: CGRect) -> Path { mapPoints { CGPoint(x: ($0.x - box.minX) / box.width, y: ($0.y - box.minY) / box.height) } }
    /// If this is a rounded rectangle, as many shapes that apps write themselves are.
    fileprivate func cornerRadius(in box: CGRect) -> CGFloat? {
        guard elements.count <= 20 else { return nil }
        var side = CGFloat.infinity  // where the upper side begins
        func look(_ p: CGPoint) { if abs(p.y - box.minY) < 0.01 { side = min(side, p.x - box.minX) } }
        for element in elements {
            switch element {
            case .move(let p), .line(let p), .quadCurve(let p, _), .curve(let p, _, _): look(p)
            case .closeSubpath: break
            }
        }
        let half = min(box.width, box.height) / 2
        for (radius, style) in [(side, RoundedCornerStyle.circular), (side / 1.528665, .continuous), (half, .circular), (half, .continuous)] where radius <= half + 0.01 {
            let radius = min(max(radius, 0), half)
            if isNearly(Path(roundedRect: box, cornerRadius: radius, style: style)) || isNearly(Path(roundedRect: box, cornerRadii: .init(topLeading: radius, bottomLeading: radius, bottomTrailing: radius, topTrailing: radius), style: style)) { return radius }
        }
        return side < 0.01 && isNearly(Path(box)) ? 0 : nil
    }
    private func isNearly(_ other: Path) -> Bool {
        func near(_ a: CGPoint, _ b: CGPoint) -> Bool { abs(a.x - b.x) < 0.05 && abs(a.y - b.y) < 0.05 }
        return elements.count == other.elements.count && zip(elements, other.elements).allSatisfy {
            switch $0 {
            case (.move(let a), .move(let b)), (.line(let a), .line(let b)): near(a, b)
            case (.quadCurve(let a, let c), .quadCurve(let b, let d)): near(a, b) && near(c, d)
            case (.curve(let a, let c, let e), .curve(let b, let d, let f)): near(a, b) && near(c, d) && near(e, f)
            case (.closeSubpath, .closeSubpath): true
            default: false
            }
        }
    }
}
extension GlassDrawing {
    /// The same glass where a projection puts it. Nil if that can't be said with an outline.
    @_spi(Host) public func projected(_ place: (CGPoint) -> CGPoint?) -> GlassDrawing? {
        guard kind != .lens, kind != .lensBelow, !shapes.contains(where: { $0.arrow != nil }) else { return nil }
        var result = self
        for i in shapes.indices {
            let shape = shapes[i], r = shape.cornerRadius, b = shape.bottomRadius ?? r
            let path = shape.placedOutline ?? (r == b ? Path(roundedRect: shape.rect, cornerRadius: r, style: .continuous)
                : Path(roundedRect: shape.rect, cornerRadii: .init(topLeading: r, bottomLeading: b, bottomTrailing: b, topTrailing: r), style: .continuous))
            guard let path = path.projected(place) else { return nil }
            let box = path.boundingRect
            guard box.width > 0.5, box.height > 0.5 else { return nil }
            result.shapes[i] = Shape(rect: box, cornerRadius: 0, outline: path.inUnits(of: box))
        }
        return result
    }
}
extension Path {
    /// Straight lines stay straight. Curves are cut into four first, which is close enough to what a projection makes of them.
    fileprivate func projected(_ place: (CGPoint) -> CGPoint?) -> Path? {
        var result = Path(), last = CGPoint.zero, start = CGPoint.zero
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        func curve(_ p: CGPoint, _ a: CGPoint, _ b: CGPoint) -> Bool {
            var from = last, a = a, b = b
            for parts in stride(from: CGFloat(4), to: 0, by: -1) {
                let t = 1 / parts, ab = mix(a, b, t), c = mix(from, a, t), d = mix(c, ab, t), e = mix(b, p, t), f = mix(ab, e, t), to = mix(d, f, t)
                guard let x = place(c), let y = place(d), let z = place(to) else { return false }
                result.addCurve(to: z, control1: x, control2: y)
                (from, a, b) = (to, f, e)
            }
            return true
        }
        for element in elements {
            switch element {
            case .move(let p):
                guard let q = place(p) else { return nil }
                result.move(to: q)
                (last, start) = (p, p)
            case .line(let p):
                guard let q = place(p) else { return nil }
                result.addLine(to: q)
                last = p
            case .quadCurve(let p, let c):
                guard curve(p, mix(last, c, 2 / 3), mix(p, c, 2 / 3)) else { return nil }
                last = p
            case .curve(let p, let a, let b):
                guard curve(p, a, b) else { return nil }
                last = p
            case .closeSubpath:
                result.closeSubpath()
                last = start
            }
        }
        return result
    }
}
struct GlassUnion: Hashable, @unchecked Sendable { let id: AnyHashable, namespace: Namespace.ID }
extension GlassDrawing.Shape {
    /// The outline where `rect` is.
    @_spi(Host) public var placedOutline: Path? { outline?.mapPoints { CGPoint(x: rect.minX + $0.x * rect.width, y: rect.minY + $0.y * rect.height) } }
    /// The glass of an effect in a shape.
    fileprivate init(_ shape: any Shape, in bounds: CGRect, isEased: Bool) {
        let path = shape.path(in: bounds), box = path.boundingRect, half = min(box.width, box.height) / 2
        self.init(rect: box.isNull ? .zero : box, cornerRadius: 0, isEased: isEased)
        switch shape {
        case let shape as SheetShape: (cornerRadius, bottomRadius) = (shape.radius, shape.bottomRadius)
        case is DefaultGlassEffectShape, is Capsule, is Circle: cornerRadius = half
        case let shape as RoundedRectangle: cornerRadius = min(shape.cornerSize.width, half)
        case let shape as ButtonBorderShape:
            switch shape.kind {
            // The round ends of buttons ease into the sides, those of other capsules don't.
            case .capsule, .circle: (cornerRadius, self.isEased) = (half, true)
            case .automatic, .rounded(nil): cornerRadius = min(7, half)
            case .rounded(let own?): cornerRadius = min(own, half)
            }
        case let shape as UnevenRoundedRectangle where shape.cornerRadii.topLeading == shape.cornerRadii.topTrailing && shape.cornerRadii.bottomLeading == shape.cornerRadii.bottomTrailing:
            (cornerRadius, bottomRadius) = (min(shape.cornerRadii.topLeading, half), min(shape.cornerRadii.bottomLeading, half))
        case let shape as AnyShape: self.init(shape.base, in: bounds, isEased: isEased)
        default:
            guard half > 0 else { break }
            if let radius = path.cornerRadius(in: box) { cornerRadius = radius } else {
                outline = path.inUnits(of: box)
            }
        }
    }
    fileprivate mutating func grow(to other: Self) {
        if outline != nil || other.outline != nil {
            func placed(_ shape: Self) -> Path { shape.placedOutline ?? Path(roundedRect: shape.rect, cornerRadius: shape.cornerRadius) }
            let both = Path { $0.addPath(placed(self)); $0.addPath(placed(other)) }, box = rect.union(other.rect)
            (rect, outline) = (box, both.inUnits(of: box))
            return
        }
        let isRound = cornerRadius >= min(rect.width, rect.height) / 2 - 0.01
        rect = rect.union(other.rect)
        if isRound { cornerRadius = min(rect.width, rect.height) / 2 }
    }
}
private struct GlassMatchKey: EnvironmentKey { static var defaultValue: GlassUnion? { nil } }
extension EnvironmentValues { fileprivate var glassMatch: GlassUnion? { get { self[GlassMatchKey.self] } set { self[GlassMatchKey.self] = newValue } } }
private struct GlassUnionKey: EnvironmentKey { static var defaultValue: GlassUnion? { nil } }
extension EnvironmentValues { fileprivate var glassUnion: GlassUnion? { get { self[GlassUnionKey.self] } set { self[GlassUnionKey.self] = newValue } } }
private struct SystemVersionKey: EnvironmentKey { static var defaultValue: Int { 18 } }
extension EnvironmentValues {
    /// The iOS version whose look the bars and alerts take: 18 or 27.
    @_spi(Host) public var systemVersion: Int { get { self[SystemVersionKey.self] } set { self[SystemVersionKey.self] = newValue } }
    var usesGlass: Bool { systemVersion >= 26 }
}

// MARK: - Public interface

public struct Glass: Equatable, Sendable {
    enum Kind { case regular, clear, frosted, lens, keyboard, lensBelow, identity }
    var kind: Kind, tint: Color? = nil, isInteractive = false, isEased = false
    /// Lies on other glass and is no part of its container.
    var isApart = false
    var apart: Glass { var copy = self; copy.isApart = true; return copy }
    /// Below 1, it fades along with the button whose glass it is.
    var opacity = 1.0
    public static let regular = Self(kind: .regular), clear = Self(kind: .clear)
    /// The system's own bars and fields. Their round ends ease into the long sides; those of `.capsule` in an app don't.
    static let bar = Self(kind: .regular, isEased: true)
    /// No glass at all.
    public static let identity = Self(kind: .identity)
    static let frosted = Self(kind: .frosted), lens = Self(kind: .lens), lensBelow = Self(kind: .lensBelow), keyboard = Self(kind: .keyboard)
    public func tint(_ color: Color?) -> Glass { var copy = self; copy.tint = color; return copy }
    /// Interactive glass grows and lights up under a finger.
    public func interactive(_ isEnabled: Bool = true) -> Glass { var copy = self; copy.isInteractive = isEnabled; return copy }
}
public struct DefaultGlassEffectShape: Shape {
    public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Capsule().path(in: rect) }
}
extension View {
    nonisolated public func glassEffect<S: Shape>(_ glass: Glass = .regular, in shape: S = DefaultGlassEffectShape(), isEnabled: Bool = true) -> some View {
        modifier(GlassEffect(glass: isEnabled ? glass : .identity, shape: shape))
    }
}
private struct GlassEffect<S: Shape>: ViewModifier {
    let glass: Glass, shape: S
    @Environment(\.surface) private var outer
    @ViewBuilder func body(content: Content) -> some View {
        let plain = content.environment(\.surface, glass.kind == .identity ? outer : .glass).modifyItems { [glass, shape] base, id, env in GlassItem(base, id: id, env: env, glass: glass, shape: shape) }
        if glass.isInteractive, glass.kind != .identity { TouchedGlass(content: plain, shape: shape, tint: glass.tint) } else { plain }
    }
}
private struct ReactionLight<S: Shape>: View {
    let shape: S, tint: Color?
    @Environment(\.self) private var environment
    var body: some View {
        let strength = Double(tint?.resolve(in: environment).opacity ?? 0)
        ZStack {
            if strength < 1 { shape.fill(Color.white).effect { $0.opacity = GlassReaction.light($0.frame.size, tint: strength).veil } }
            shape.fill(Color.white).effect { $0.opacity = GlassReaction.light($0.frame.size, tint: strength).added }.blendMode(.plusLighter)
        }
    }
}
private struct TouchedGlass<Content: View, S: Shape>: View {
    let content: Content, shape: S, tint: Color?
    @State private var isTouched = false
    var body: some View {
        content.glassReaction(isTouched, in: shape, tint: tint).interactive { $0.onTouch = { isTouched = $0 } }
    }
}
/// What interactive glass does under a finger, as measured on test-apps/14-glass-swiftui, `-page press`, on iOS 27.2. The stretch
/// towards a finger that moves away, a point or two, is left out.
enum GlassReaction {
    /// The longer side gains 16 points, a little less where it is long (14 on a tab bar), and 4 where the glass is large.
    static func growth(_ size: CGSize) -> CGFloat {
        let long = max(size.width, size.height), short = min(size.width, size.height)
        guard long > 0 else { return 1 }
        let most = 16 - 0.0055 * long
        return 1 + (most + (4 - most) * min(max((short - 62) / (160 - 62), 0), 1)) / long
    }
    /// What covers the glass and all on it: a white veil, and light added on top. The veil turns dark labels gray, most on small
    /// pieces. Tinted glass keeps its colour and gets only light.
    /// The stronger the glass is tinted, from 0 to 1, the more of it is light.
    static func light(_ size: CGSize, tint: Double) -> (veil: Double, added: Double) {
        let long = Double(max(size.width, size.height)), small = min(max((160 - long) / 60, 0), 1), large = min(max((long - 160) / 160, 0), 1)
        return ((1 - tint) * (0.093 + 0.294 * small - 0.033 * large), tint * 0.106 + (1 - tint) * (0.052 - 0.027 * small - 0.044 * large))
    }
    static let press = Animation.spring(response: 0.25, dampingFraction: 0.62), release = Animation.spring(response: 0.29, dampingFraction: 0.5)
}
extension View {
    fileprivate func glassReaction<S: Shape>(_ isTouched: Bool, in shape: S, tint: Color?) -> some View {
        overlay {
            ZStack {
                if isTouched { ReactionLight(shape: shape, tint: tint) }
            }
            // Keeps its size when it is empty, or the light would move while it fades out.
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .animation(.easeOut(duration: isTouched ? 0.08 : 0.45), value: isTouched)
            .effect { $0.castsNoShadow = true }
            .allowsHitTesting(false).accessibilityHidden(true)
        }
        .animation(isTouched ? GlassReaction.press : GlassReaction.release) { inner in
            inner.effect {
                let scale = isTouched ? GlassReaction.growth($0.frame.size) : 1
                $0.transforms = [.scale(x: scale, y: scale, anchor: .center)]
            }
        }
    }
}
/// Draws the glass of everything inside as one piece, below the contents.
public struct GlassEffectContainer<Content: View>: View {
    let spacing: CGFloat?, content: Content
    @State private var memory = GlassMemory()
    public init(spacing: CGFloat? = nil, @ViewBuilder content: () -> Content) { (self.spacing, self.content) = (spacing, content()) }
    public var body: some View { content.modifyItems { [spacing, memory] in GlassContainerItem($0, id: $1, env: $2, spacing: spacing ?? 8, memory: memory) } }
}

/// How glass in a container comes and goes. Pieces near others come out of them, and pieces far away fade.
public struct GlassEffectTransition: Sendable {
    let value: AnyTransition?
    public static let matchedGeometry = Self(value: nil), materialize = Self(value: .opacity), identity = Self(value: .identity)
}
extension View {
    /// In a `GlassEffectContainer`, a view with glass turns into another one with the same ID that takes its place.
    nonisolated public func glassEffectID<ID: Hashable & Sendable>(_ id: ID?, in namespace: Namespace.ID) -> some View {
        environment(\.glassMatch, id.map { GlassUnion(id: AnyHashable($0), namespace: namespace) })
    }
    /// In a `GlassEffectContainer`, all glass of the same kind with this ID is one piece, which reaches around all of it.
    nonisolated public func glassEffectUnion<ID: Hashable & Sendable>(id: ID?, namespace: Namespace.ID) -> some View {
        environment(\.glassUnion, id.map { GlassUnion(id: AnyHashable($0), namespace: namespace) })
    }
    @ViewBuilder nonisolated public func glassEffectTransition(_ transition: GlassEffectTransition) -> some View { if let value = transition.value { self.transition(value) } else { self } }
}

private struct GlassLook: ButtonStyle {
    let glass: Glass, isProminent: Bool
    func makeBody(configuration: Configuration) -> some View { GlassButtonBody(configuration: configuration, glass: glass, isProminent: isProminent) }
}
public struct GlassButtonStyle: PrimitiveButtonStyle {
    let glass: Glass
    public init(_ glass: Glass = .regular) { self.glass = glass }
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: GlassLook(glass: glass, isProminent: false), configuration: configuration) }
}
public struct GlassProminentButtonStyle: PrimitiveButtonStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { PressableButton(style: GlassLook(glass: .regular, isProminent: true), configuration: configuration) }
}
extension PrimitiveButtonStyle where Self == GlassButtonStyle {
    public static var glass: Self { .init() }
    public static func glass(_ glass: Glass) -> Self { .init(glass) }
}
extension PrimitiveButtonStyle where Self == GlassProminentButtonStyle { public static var glassProminent: Self { .init() } }
private struct ProminentTintKey: EnvironmentKey { static var defaultValue: Color.Resolved? { nil } }
extension EnvironmentValues { var prominentTint: Color.Resolved? { get { self[ProminentTintKey.self] } set { self[ProminentTintKey.self] = newValue } } }
private struct GlassButtonBody: View {
    let configuration: ButtonStyleConfiguration, glass: Glass, isProminent: Bool
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.self) private var environment
    @Environment(\.isInBar) private var isInBar
    @Environment(\.barButtonSize) private var barSize
    @Environment(\.controlSize) private var size
    @Environment(\.buttonBorderShape) private var border
    var body: some View {
        let padding: (h: CGFloat, v: CGFloat) = switch size {
        case .large, .extraLarge: (20, 15)
        case .regular: (12, 7)
        case .small, .mini: (10, 5)
        }
        let shape = border.kind == .automatic || isInBar ? .capsule : border.kind == .rounded(nil) ? .roundedRectangle(radius: size == .large || size == .extraLarge ? 12 : 7) : border
        let full = environment.prominentTint ?? environment.tintColor
        let tint = isProminent ? (isEnabled ? Color(full) : full.disabledOnGlass(isDark: environment.colorScheme == .dark)) : isEnabled ? glass.tint : nil
        // With a tint, the label of plain glass has its colour, and lets the light behind through.
        // A color that the app gives wins over it.
        let own = isEnabled && !(isProminent && isInBar) ? environment.appForeground : nil
        let hasTintedLabel = isEnabled && !isProminent && !isInBar && environment.tint != nil && own == nil
        configuration.label.fontWeight(isInBar && isProminent ? .semibold : nil).glassBlend(isLabel: !isEnabled, isEnabled: hasTintedLabel || !isEnabled)
            .foregroundStyle(!isEnabled ? AnyShapeStyle(Color.primary.opacity(environment.colorScheme == .dark ? 0.6 : 0.745)) : own != nil ? own! : isProminent ? AnyShapeStyle(isInBar && full.takesBlackInBars ? Color.black : .white) : hasTintedLabel ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.primary))
            .frame(minHeight: 18).modifyItems { [side = isInBar ? 16 : padding.h, isInBar] in
                // A symbol alone gets a circle in a bar.
                let side = isInBar && $0.traits.textLeading == nil ? min(side, 10) : side
                return PaddingItem($0, id: $1, env: $2, insets: EdgeInsets(top: 0, leading: side, bottom: 0, trailing: side))
            }.padding(.vertical, isInBar ? 0 : padding.v).frame(minWidth: isInBar ? barSize : nil, minHeight: isInBar ? barSize : nil)
            .contentShape(shape)
            .modifier(ButtonGlass(glass: (isInBar && glass == .regular ? .bar : glass).tint(tint), shape: shape, isLeftToBar: isInBar && environment.leavesGlassToBar, isPressed: configuration.isPressed))
            .trait { $0.drawsOwnGlass = true }
    }
}
private struct ButtonGlass: ViewModifier {
    let glass: Glass, shape: ButtonBorderShape, isLeftToBar: Bool, isPressed: Bool
    func body(content: Content) -> some View {
        if isLeftToBar { content.opacity(isPressed ? 0.8 : 1).trait { $0.barGlass = glass } } else { content.glassEffect(glass.interactive(false), in: shape).glassReaction(isPressed, in: shape, tint: glass.tint) }
    }
}
extension Color.Resolved {
    /// Prominent buttons in bars have black labels on light tints: on white and yellow, not on orange (page light-tints of test app 14, iOS 27.2).
    /// Between them it changes from 0.74 to 0.78 (page between-tints). Buttons in the page keep white ones, even on white.
    var takesBlackInBars: Bool { 0.2126 * red + 0.7152 * green + 0.0722 * blue > 0.765 }
    /// The tint of a disabled prominent button is gray, and lighter for lighter colors. Fitted to glass-off in test app 18 on iOS 27.2.
    func disabledOnGlass(isDark: Bool) -> Color {
        let r = Double(red), g = Double(green), b = Double(blue)
        if isDark { return Color(white: min(0.03 + 0.98 * pow(max(0.17 * r + 0.72 * g + 0.11 * b, 0), 1.35), 1), opacity: 0.348) }
        return Color(white: min(max(1.3 * (0.16 * r + 0.69 * g + 0.15 * b), 0), 0.76), opacity: 0.45)
    }
}
extension EnvironmentValues {
    var tintColor: Color.Resolved { if case .color(let c) = TintShapeStyle().paint(in: self) { return c } else { return Color.accentColor.resolve(in: self) } }
}

// MARK: - Items

private final class GlassItem: UnaryItem {
    /// Whether larger glass goes away under a menu too hasn't been measured.
    static let tallestBar: CGFloat = 80
    let glass: Glass, isDark: Bool, tint: Color.Resolved?, shape: any Shape, union: GlassUnion?, match: GlassUnion?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, glass: Glass, shape: any Shape) {
        (self.glass, self.shape, isDark, tint, union, match) = (glass, (shape as? AnyShape)?.base ?? shape, env.colorScheme == .dark, glass.tint?.resolve(in: env), env.glassUnion, env.glassMatch)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let menus = FloatingAnchorItem.underMenus
        context.glassMemory?.offsets[-id] = context.glassOffset == .zero ? nil : context.glassOffset
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        // A menu grows out of the whole glass bar its button is in, so nothing of the bar shows while it is open.
        if glass.kind != .identity, FloatingAnchorItem.underMenus > menus, rect.height <= Self.tallestBar {
            node.opacity = 0
            // Its top or bottom is where the bar's was.
            if let anchor = FloatingAnchorItem.lastUnderMenu { (anchor.frame.origin.y, anchor.frame.size.height) = (context.origin.y + rect.minY, rect.height) }
        }
        let kind: GlassDrawing.Kind
        switch glass.kind {
        case .identity: return [node]
        case .regular: kind = .regular
        case .clear: kind = .clear
        case .frosted: kind = .frosted
        case .lens: kind = .lens
        case .lensBelow: kind = .lensBelow
        case .keyboard: kind = .keyboard
        }
        var form = GlassDrawing.Shape(shape, in: node.bounds, isEased: glass.isEased)
        (form.union, form.match) = (union, match)
        // The glass is a node of its own below the content, so that a container can collect it.
        var pane = RenderNode(id: -id, frame: node.bounds)
        pane.content = .glass(GlassDrawing(kind: kind, isDark: isDark, tint: tint, shapes: [form], opacity: glass.opacity, isApart: glass.isApart))
        if kind.isLitOnTop, node.children.contains(where: { $0.covers(edgeOf: form.rect) }), case .glass(var light) = pane.content {
            light.light = .left
            pane.content = .glass(light)
            light.light = .only
            var above = RenderNode(id: -id - (1 << 41), frame: node.bounds, content: .glass(light))
            above.allowsHitTesting = false
            node.children.append(above)
        }
        node.children.insert(pane, at: 0)
        if kind == .regular || kind == .clear || kind == .frosted { node.glassBelow = isDark }
        return [node]
    }
}
extension GlassDrawing.Kind { fileprivate var isLitOnTop: Bool { self == .regular || self == .clear || self == .frosted } }
extension RenderNode {
    /// Whether a fill or picture in here lies over the light along the edge of glass. Labels and what belongs to the glass itself don't count.
    fileprivate func covers(edgeOf glass: CGRect) -> Bool {
        let place = glass.offsetBy(dx: -frame.minX, dy: -frame.minY)
        guard opacity > 0, glassBlend == nil, !children.isEmpty || bounds.intersects(place) else { return false }
        let own: CGRect? = switch content {
        case .shape(_, .color(let color), _) where color.opacity == 0: nil
        case .shape(let path, _, _): path.boundingRect
        case .image(.pixels, _), .image(.named, _): bounds
        default: nil
        }
        if let own, own.intersects(place), !place.insetBy(dx: 3, dy: 3).contains(own) { return true }
        return children.contains { $0.covers(edgeOf: place) }
    }
}
/// Where the pieces of glass in a container are, and where they were before the last one came or went.
final class GlassMemory {
    /// `home` is the place without `.offset`. It decides what is near when a piece comes, and `place` when it goes.
    struct Piece { let view: Int, place: CGRect, home: CGRect, match: GlassUnion? }
    struct Layout { var container = 0, origin = CGPoint.zero, pieces: [Int: Piece] = [:] }
    var last = Layout(), before = Layout(), changes = 0
    var offsets: [Int: CGSize] = [:]
    nonisolated init() {}
}
private final class GlassContainerItem: UnaryItem {
    let spacing: CGFloat, memory: GlassMemory
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, spacing: CGFloat, memory: GlassMemory) { (self.spacing, self.memory) = (spacing, memory); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect), inside = context.moved(by: rect.origin)
        (inside.glassMemory, inside.glassOffset) = (memory, .zero)
        node.children = base.render(in: node.bounds, p, inside)
        node.glassSpacing = spacing
        node.animation = .transform { $0 == .default ? .glass : $0 }
        // All glass here is one piece below the contents, so none has its light on top.
        func rejoin(_ node: inout RenderNode) {
            node.children.removeAll { if case .glass(let glass) = $0.content { glass.light == .only } else { false } }
            for index in node.children.indices {
                if case .glass(var glass) = node.children[index].content, glass.light == .left { glass.light = .included; node.children[index].content = .glass(glass) }
                rejoin(&node.children[index])
            }
        }
        rejoin(&node)
        var now = GlassMemory.Layout(container: id, origin: context.origin + rect.origin)
        func find(_ node: RenderNode, _ origin: CGPoint) {
            let origin = origin + node.frame.origin
            for child in node.children {
                if case .glass(let glass) = child.content {
                    let place = child.frame.offsetBy(dx: origin.x, dy: origin.y), offset = memory.offsets[child.id] ?? .zero
                    now.pieces[child.id] = .init(view: node.id, place: place, home: place.offsetBy(dx: -offset.width, dy: -offset.height), match: glass.shapes.first?.match)
                }
                find(child, origin)
            }
        }
        find(node, CGPoint(x: -rect.minX, y: -rect.minY))
        if Set(now.pieces.keys) != Set(memory.last.pieces.keys) { memory.before = memory.last; memory.changes += 1 }
        memory.last = now
        let before = memory.before, stayed = Set(now.pieces.keys).intersection(before.pieces.keys)
        // A piece comes out of the nearest one that is already there, and goes back into it, if the gaps on the way there are
        // no larger than the spacing. Others fade where they are. The container itself may move, which is taken out again.
        var sources: Set<Int> = []
        func parts(_ piece: GlassMemory.Piece, in here: GlassMemory.Layout, towards there: GlassMemory.Layout, from site: KeyPath<GlassMemory.Piece, CGRect>) -> [TransitionPart] {
            func gap(_ a: CGRect, _ b: CGRect) -> CGFloat { hypot(max(a.minX - b.maxX, b.minX - a.maxX, 0), max(a.minY - b.maxY, b.minY - a.maxY, 0)) }
            var near: Set<Int> = [], ends = [piece[keyPath: site]]
            while let end = ends.popLast() {
                for (id, piece) in here.pieces where !near.contains(id) && gap(end, piece[keyPath: site]) <= spacing + 0.01 { near.insert(id); ends.append(piece[keyPath: site]) }
            }
            let nearest = near.intersection(stayed).map { ($0, gap(piece[keyPath: site], here.pieces[$0]![keyPath: site])) }.min { ($0.1, $0.0) < ($1.1, $1.0) }
            if let nearest {
                sources.insert(here.pieces[nearest.0]!.view)
                let source = there.pieces[nearest.0]!.place, place = piece.place
                return [.glass(offset: CGSize(width: source.midX - place.midX, height: source.midY - place.midY), scale: 0.35)]
            }
            let shift = before.pieces.isEmpty ? CGSize.zero : CGSize(width: here.origin.x - there.origin.x, height: here.origin.y - there.origin.y)
            return [.opacity, .glass(offset: shift, scale: 1.12)]
        }
        /// The piece on the other side of the change with the same ID. The container moves with an animation of its own,
        /// unless it is another one, as with `if` and `else` right inside of it.
        func twin(_ piece: GlassMemory.Piece, _ there: GlassMemory.Layout, without here: GlassMemory.Layout) -> CGRect? {
            guard let match = piece.match, let place = there.pieces.first(where: { $0.value.match == match && here.pieces[$0.key] == nil })?.value.place else { return nil }
            return here.container == there.container ? place : place.offsetBy(dx: there.origin.x - here.origin.x, dy: there.origin.y - here.origin.y)
        }
        var arriving: [Int: [TransitionPart]] = [:], leaving: [Int: [TransitionPart]] = [:]
        for (id, piece) in now.pieces { 
            if before.pieces[id] != nil { arriving[piece.view] = [.opacity] } else if let start = twin(piece, before, without: now) {
                arriving[piece.view] = [.turnFrom(start.offsetBy(dx: -piece.place.minX, dy: -piece.place.minY))]
            } else { arriving[piece.view] = parts(piece, in: now, towards: before, from: \.home) }
        }
        for (id, piece) in before.pieces where now.pieces[id] == nil { 
            leaving[piece.view] = twin(piece, now, without: before).map { [.turnInto(offset: CGSize(width: $0.midX - piece.place.midX, height: $0.midY - piece.place.midY))] }
                ?? parts(piece, in: before, towards: now, from: \.place)
        }
        /// Returns the glass in the node. A row with several pieces that comes or goes doesn't fade as a whole. What only lies
        /// around a piece, such as its light under a finger, moves with it.
        @discardableResult func setTransitions(_ node: inout RenderNode) -> [(size: CGSize, transition: NodeTransition?)] {
            if let parts = arriving[node.id], node.transition == nil { node.transition = NodeTransition(insertion: parts, removal: parts, isFromGlass: true) }
            var glass: [(size: CGSize, transition: NodeTransition?)] = []
            for index in node.children.indices { glass += setTransitions(&node.children[index]) }
            if arriving[node.id] != nil { return [(node.frame.size, node.transition)] }
            if !glass.isEmpty, node.children.count > 1, node.transition == nil {
                if glass.count == 1, glass[0].size == node.frame.size { node.transition = glass[0].transition } else if node.clip == nil, node.transforms.isEmpty {
                    node.transition = NodeTransition(insertion: [.opacity], removal: [.opacity], goesInside: true, isFromGlass: true)
                }
            }
            return glass
        }
        for index in node.children.indices { setTransitions(&node.children[index]) }
        for view in sources { leaving[view] = [.swell(memory.changes)] }
        node.glassRemovals = leaving
        return [node]
    }
}
extension RenderNode {
    /// Whether a clip cuts nothing off the glass in the node, as with `.glassEffect(in: .circle).clipShape(.circle)`. How much
    /// a finger enlarges the glass doesn't count.
    private static func holdsGlass(_ node: RenderNode, _ origin: CGPoint, in clip: Path) -> Bool {
        if case .glass(let glass) = node.content {
            for shape in glass.shapes {
                let rect = shape.rect.offsetBy(dx: origin.x, dy: origin.y).insetBy(dx: 0.75, dy: 0.75), corner = max(shape.cornerRadius - 0.75, 0) * (1 - 0.5.squareRoot())
                let box = rect.insetBy(dx: corner, dy: corner)
                let points = [rect.minX, rect.maxX].map { CGPoint(x: $0, y: rect.midY) } + [rect.minY, rect.maxY].map { CGPoint(x: rect.midX, y: $0) }
                    + [box.minX, box.maxX].flatMap { x in [box.minY, box.maxY].map { CGPoint(x: x, y: $0) } }
                if !points.allSatisfy({ clip.contains($0) }) { return false }
            }
        }
        return node.children.allSatisfy { holdsGlass($0, CGPoint(x: origin.x + $0.frame.minX, y: origin.y + $0.frame.minY), in: clip) }
    }
    /// For a container, after any animation: its glass as one pane for each look, below the content. Glass that is
    /// rotated, clipped or faded stays where it is. A blur around one piece leaves its glass sharp, as in an app's pictures from iOS 26.
    @_spi(Host) public func collectingGlass() -> RenderNode {
        guard let glassSpacing else { return self }
        var result = self, panes: [GlassDrawing] = []
        result.glassSpacing = nil
        func collect(_ node: inout RenderNode, _ origin: CGPoint, _ scale: CGFloat) {
            guard node.clip.map({ Self.holdsGlass(node, .zero, in: $0) }) ?? true, node.mask == nil, node.opacity == 1, node.shadow == nil, node.shaders.isEmpty else { return }
            var origin = CGPoint(x: origin.x + node.frame.minX * scale, y: origin.y + node.frame.minY * scale), scale = scale
            for transform in node.transforms.reversed() {
                guard case .scale(let x, let y, let anchor) = transform, x == y else { return }
                origin.x += node.frame.width * anchor.x * (1 - x) * scale
                origin.y += node.frame.height * anchor.y * (1 - x) * scale
                scale *= x
            }
            // A lens lies on top of what it magnifies.
            if case .glass(let glass) = node.content, glass.kind != .lens, glass.kind != .lensBelow, !glass.isApart {
                node.content = .group
                let shapes = glass.shapes.map { GlassDrawing.Shape(rect: CGRect(x: origin.x + $0.rect.minX * scale, y: origin.y + $0.rect.minY * scale, width: $0.rect.width * scale, height: $0.rect.height * scale), cornerRadius: $0.cornerRadius * scale, bottomRadius: $0.bottomRadius.map { $0 * scale }, isEased: $0.isEased, outline: $0.outline, union: $0.union) }
                var look = glass
                // One that joins an earlier piece makes that larger.
                if let new = shapes.first, new.union != nil {
                    for i in panes.indices {
                        var other = panes[i]
                        (other.shapes, look.shapes, look.spacing) = ([], [], glassSpacing)
                        guard other == look, let j = panes[i].shapes.firstIndex(where: { $0.union == new.union }) else { continue }
                        panes[i].shapes[j].grow(to: new)
                        for index in node.children.indices { collect(&node.children[index], origin, scale) }
                        return
                    }
                }
                (look.shapes, look.spacing) = ([], glassSpacing)
                if let index = panes.firstIndex(where: { var other = $0; other.shapes = []; return other == look }) { panes[index].shapes += shapes } else { look.shapes = shapes; panes.append(look) }
            }
            for index in node.children.indices { collect(&node.children[index], origin, scale) }
        }
        for index in result.children.indices { collect(&result.children[index], .zero, 1) }
        for (index, glass) in panes.enumerated().reversed() {
            var pane = RenderNode(id: -id - index * (1 << 40), frame: bounds)
            pane.content = .glass(glass)
            result.children.insert(pane, at: 0)
        }
        return result
    }
}

// MARK: - Controls

/// The white handle of a slider, a switch or a segmented control. Under a finger it turns into a larger clear lens.
/// Measured on controls-light.mp4 of test-apps/14-glass-swiftui.
struct GlassKnob: View {
    var color = Color.white, hasShadow = false
    let isLifted: Bool, reach: CGSize
    var body: some View {
        Color.clear.overlay {
            Capsule().fill(color).shadow(color: .black.opacity(hasShadow && !isLifted ? 0.12 : 0), radius: 6, y: 2).opacity(isLifted ? 0 : 1)
                .padding(.horizontal, isLifted ? -reach.width : 0).padding(.vertical, isLifted ? -reach.height : 0)
        }
        .overlay {
            Color.clear.glassEffect(.lens).opacity(isLifted ? 1 : 0)
                .padding(.horizontal, isLifted ? -reach.width : 0).padding(.vertical, isLifted ? -reach.height : 0)
        }
        .animation(.lens, value: isLifted)
        .allowsHitTesting(false)
    }
}
extension Animation {
    static let lens = Animation.spring(response: 0.2, dampingFraction: 1)
}
/// A segmented control. The selection follows a finger that starts on it.
struct GlassSegments: View {
    let children: [ChildView], selectedForms: [ChildView], current: Int?
    /// In a bar the control is a piece of glass itself, measured on an iPad with iOS 27.2 and seen on iPhones.
    var isGlass = false
    let choose: @MainActor (Int) -> Void
    @State private var pressed: Int?
    @State private var drag: (from: Int, distance: CGFloat)?
    @State private var room = Room()
    @Environment(\.colorScheme) private var scheme
    /// How wide a segment is.
    private final class Room { nonisolated(unsafe) var step: CGFloat = 1; nonisolated init() {} }
    var body: some View {
        SegmentRow(spacing: 0, least: 32) {
            ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                let bold = index == current && index < selectedForms.count ? selectedForms[index] : nil
                child.opacity(bold == nil ? 1 : 0).accessibilityHidden(bold != nil)
                    .padding(.horizontal, SegmentRow.inset).frame(maxWidth: .infinity, maxHeight: .infinity)
                    .overlay { if let bold { bold.padding(.horizontal, SegmentRow.inset) } }.contentShape(Rectangle())
                    .buttonBehavior({ choose(index) }) { pressed = $0 ? index : nil }
                    .accessible { $0.role = "radioButton"; $0.value = index == current ? "1" : "0" }
            }
        }
        .background { GeometryReader { space in
            let step = space.size.width / CGFloat(max(children.count, 1)), last = step * CGFloat(max(children.count - 1, 0)), _ = room.step = max(step, 1)
            let x = drag.map { min(max(step * CGFloat($0.from) + $0.distance, 0), last) } ?? (pressed ?? current).map { step * CGFloat($0) }
            ZStack(alignment: .topLeading) {
                if isGlass {
                    if let x {
                        Capsule().fill(.black).glassBlend(isFill: true).frame(width: step - 8, height: space.size.height - 8).offset(x: x + 4, y: 4)
                            .animation(drag == nil ? .lens : .spring(response: 0.1, dampingFraction: 1), value: x)
                    }
                } else { Capsule().fill(Color.tertiaryFill) }
                if !isGlass, let x {
                    GlassKnob(color: scheme == .dark ? Color(red: 0.85, green: 0.85, blue: 0.89, opacity: 1 / 3) : .white, isLifted: pressed != nil || drag != nil, reach: CGSize(width: 9, height: 5))
                        .frame(width: step - 4, height: space.size.height - 4).offset(x: x + 2, y: 2)
                        .animation(drag == nil ? .lens : .spring(response: 0.1, dampingFraction: 1), value: x)
                }
            }
        } }
        .gesture(DragGesture(minimumDistance: 3).onChanged { value in
            drag = (drag?.from ?? nearest(value.startLocation.x - room.step / 2, room.step), value.translation.width)
        }.onEnded { value in
            let end = nearest(room.step * CGFloat(drag?.from ?? current ?? 0) + value.translation.width, room.step)
            drag = nil
            choose(end)
        })
        .frame(height: isGlass ? 48 : 32)
        .trait { $0.holdsBarButtons = isGlass }  // the bar leaves 4 points beside it, too
        // Not part of the container of a bar at the bottom: Apple draws it on the bar's glass.
        .background { if isGlass { Color.clear.glassEffect(.regular.apart, in: Capsule()) } }
        // It is drawn a point higher than the room it takes.
        .padding(.bottom, isGlass ? 0 : -1)
    }
    private func nearest(_ x: CGFloat, _ step: CGFloat) -> Int { min(max(step > 0 ? Int((x / step).rounded()) : 0, 0), max(children.count - 1, 0)) }
}

// MARK: - Tab bar

/// The floating tab bar. It starts at the top of the space the iOS 18 bar would have and hangs 13 points into the safe area.
///
/// The selection is a grey capsule. Under a finger it lifts into a clear lens, which follows the finger and shows the tabs
/// under it larger. The tabs are there twice: in black outside of the capsule, and in the tint colour inside of it.
/// Measured on tab-drag-light.mp4 of test-apps/06-store-uikit; UITabBarController.m in uikit does the same.
struct GlassTabBar: View {
    let labels: [TabItemKey.Item], current: Int, edge: TabBarEdge, select: @MainActor (Int) -> Void
    /// The app chose light or dark for the bar with `toolbarColorScheme`. Then the selected tab is white or black too, measured on iOS 27.2
    /// (pages bar-scheme and scheme-tint), also in an app with a tint of its own.
    var hasScheme = false
    @Environment(\.tint) private var tint
    private var chosen: AnyShapeStyle { hasScheme ? AnyShapeStyle(Color.primary) : AnyShapeStyle(TintShapeStyle()) }
    @Environment(\.tabBarMinimizeBehavior) private var minimizeBehavior
    @Environment(\.tabAccessory) private var accessory
    @Environment(\.editing) private var editing
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    /// Above the safe area. An iPad's is lower than a phone's, but the bar is as far from the edge as 15 points.
    @Environment(\.isInFreeCard) private var isInFreeCard
    /// A card in the middle of an iPad has no safe area below, so the bar stays as far from its edge as from its sides.
    private var room: CGFloat { isInFreeCard ? Self.height + 21 : hasWindowButtons ? 57 : 49 }
    /// The tab that was open before the search tab.
    @State private var previous = 0
    /// Neighbouring selection capsules would overlap by this much.
    private static let inset: CGFloat = 4, height: CGFloat = 62
    /// The small bar: circles of this size, and how far they are from the edges of the screen.
    private static let small: CGFloat = 48, smallMargin: CGFloat = 28
    /// A bar with an accessory takes the whole width.
    private var isWide: Bool { accessory != nil }
    private var overlap: CGFloat { isWide ? 10 : 7 + 1 / 3 }
    /// How far the lens reaches beyond the capsule, and how much it and the bar grow.
    private static let reach: CGFloat = 8.6, magnification: CGFloat = 1.15, growth: CGFloat = 1.0765
    private struct Selection: Equatable { var x: CGFloat, isLifted: Bool }
    @State private var pressed: Int?
    /// The tab where a drag began, and how far it went.
    @State private var drag: (from: Int, distance: CGFloat)?
    var body: some View {
        // Measured on iOS 27.2 with test app 14: a search tab that starts a search has its own round button, which turns into the field.
        // So has a prominent tab, always, as an app's own picture of iOS 27 shows.
        let isMinimized = minimizeBehavior.isEnabled && edge.isMinimized.get(), parts = button != nil, gap: CGFloat = searchButton == nil ? 8 : 14
        let field = searchButton == current ? edge.field.get() : nil, search = field?.bar.get().search, isField = search != nil
        let isSmall = isMinimized || isField, shown = Array(labels.enumerated()).filter { $0.offset != button }
        let tabs = shown.filter { !$0.element.isSearch && !$0.element.isMore } + shown.filter(\.element.isSearch) + shown.filter(\.element.isMore)  // the search tab is always last
        let kept = isField ? previous : current, slot = tabs.firstIndex { $0.offset == (isField ? previous : current) }
        GeometryReader { space in
            let count = CGFloat(max(tabs.count, 1)), extra = 2 * Self.inset + overlap
            let pitch = min(isWide ? .infinity : hasWindowButtons ? 78 : button != nil && searchButton == nil ? 92 : 86 + 2 / 3, (space.size.width - 42 - (parts ? Self.height + gap : 0) - extra) / count), width = pitch * count + extra
            let last = pitch * (count - 1), x = drag.map { min(max(pitch * CGFloat($0.from) + $0.distance, 0), last) } ?? pitch * CGFloat(pressed ?? slot ?? 0)
            let selection = Selection(x: x, isLifted: drag != nil || pressed != nil), isLifted = selection.isLifted
            let pill = CGRect(x: Self.inset + x, y: Self.inset, width: pitch + overlap, height: Self.height - 2 * Self.inset)
                .insetBy(dx: isLifted ? -Self.reach : 0, dy: isLifted ? -Self.reach : 0)
            let middle = space.size.height - room + Self.height / 2, start = parts ? 21 : (space.size.width - width) / 2
            ZStack(alignment: .topLeading) {
            // The small button of the search tab splits off from the bar.
            ZStack(alignment: .topLeading) {
            ZStack(alignment: .topLeading) {
                // Brightens the glass by a twentieth and keeps its colours.
                Capsule().fill(Color(white: isLifted ? 0.05 : 0)).glassGlow()
                Capsule().fill(Color.black.opacity(isLifted || slot == nil ? 0 : 1)).glassBlend(isFill: true)
                    .frame(width: pill.width, height: pill.height).offset(x: pill.minX, y: pill.minY)
                lens(.lensBelow, pill, isLifted)
                HStack(spacing: 0) {
                    ForEach(tabs, id: \.offset) { offset, item in
                        tab(item, pitch, isSmall: isSmall).contentShape(Rectangle())
                            .buttonBehavior({ select(offset) }) { isPressed in pressed = isPressed ? tabs.firstIndex { $0.offset == offset } : nil }
                            .accessibilityValue(item.badge ?? Text(verbatim: "")).testDetails(.init(selected: offset == slot.map { tabs[$0].offset })).tabChanges(item)
                    }
                }
                .padding(.horizontal, extra / 2)
                .clipShape(PillShape(pill: slot == nil && !isLifted ? CGRect(x: pill.midX, y: pill.midY, width: 0, height: 0) : pill, isHole: true), style: FillStyle(eoFill: true))
                HStack(spacing: 0) {
                    ForEach(tabs, id: \.offset) { _, item in
                        tab(item, pitch, isSmall: isSmall, isSelected: true).scaleEffect(isLifted ? Self.magnification : 1)
                    }
                }
                .padding(.horizontal, extra / 2)
                .clipShape(PillShape(pill: pill, isHole: false)).opacity(slot == nil && !isLifted ? 0 : 1)
                .allowsHitTesting(false).accessibilityHidden(true)
                lens(.lens, pill, isLifted)
            }
            .frame(width: width, height: Self.height, alignment: .topLeading)
            .opacity(isSmall ? 0 : 1)
            .offset(x: isSmall ? Self.small / 2 - Self.inset - (pitch + overlap) / 2 - pitch * CGFloat(slot ?? 0) : 0)
            .frame(width: isSmall ? Self.small : width, height: isSmall ? Self.small : Self.height, alignment: .leading)
            .clipShape(ShrinkingRoom(size: isSmall ? 0 : 1))
            .glassEffect(.bar)
            .scaleEffect(isLifted ? Self.growth : 1)
            .allowsHitTesting(!isSmall).accessibilityHidden(isSmall)
            .gesture(DragGesture(minimumDistance: 3).onChanged { value in
                drag = (drag?.from ?? nearest(value.startLocation.x - extra / 2 - pitch / 2, pitch, tabs.count), value.translation.width)
            }.onEnded { value in
                let end = nearest(pitch * CGFloat(drag?.from ?? slot ?? 0) + value.translation.width, pitch, tabs.count)
                drag = nil
                select(tabs[end].offset)
            })
            .animation(.spring(response: drag == nil ? 0.2 : 0.1, dampingFraction: 1), value: selection)
            .offset(x: isSmall ? Self.smallMargin : start, y: middle - (isSmall ? Self.small : Self.height) / 2)
                if minimizeBehavior.isEnabled || parts {
                    circle(kept, isSelected: !isField, isSmall: isSmall, hasGlass: false) { if isField { select(kept) } else { edge.minimize(false) } }
                        .offset(x: Self.smallMargin, y: middle - Self.small / 2)
                    if let search = labels.firstIndex(where: \.isSearch), search != current, !parts {
                        circle(search, isSelected: false, isSmall: isSmall, hasGlass: true) { edge.minimize(false); select(search) }
                            .offset(x: isSmall ? space.size.width - Self.smallMargin - Self.small : start + width - Self.small - (Self.height - Self.small) / 2, y: middle - Self.small / 2)
                    }
                }
            }
            .modifier(MergedGlass(isEnabled: minimizeBehavior.isEnabled))
                if let button {
                    // The keyboard covers the bar, and the field moves above it.
                    let covered = editing?.coveredHeight ?? 0, isUp = isField && covered > 0, isSearching = isField && field?.title.isSearching.get() == true
                    let size = isSmall ? Self.small : Self.height, margin: CGFloat = isUp ? 8 : isSmall ? Self.smallMargin : 21
                    let left = !isField ? space.size.width - margin - size : isUp ? 8 : Self.smallMargin + 60
                    let top = middle - size / 2 - (isUp ? covered - 20 : 0)
                    let end = space.size.width - margin - (isSearching ? Self.small + (isUp ? 8 : 12) : 0)
                    if isSearching {
                        Button { select(previous) } label: { Image(systemName: "xmark").font(.system(size: 20, weight: .semibold)).frame(width: Self.small, height: Self.small) }
                            .accessibilityLabel(Text(verbatim: "Close")).tint(Color.primary).barButtonGlass()
                            .offset(x: space.size.width - margin - Self.small, y: top)
                            .transition(.offset(x: -60).combined(with: .opacity))
                    }
                    ZStack(alignment: .leading) {
                        // The button's symbol becomes the field's.
                        searchIcon(button).scaleEffect(isField ? 0.735 : 1).offset(x: isField ? 22 + 1 / 3 - size / 2 : 0).frame(width: size, height: size).contentShape(Circle())
                            .buttonBehavior { edge.minimize(false); select(button) }.allowsHitTesting(!isField).accessibilityHidden(isField)
                        if let search, let field {
                            SearchField(search: search, look: .tabBar)
                                .environment(\.focusBinding, Binding(get: { field.title.isSearching.get() }, set: { if $0 { field.start() } }))
                                .transition(.opacity)
                        }
                    }
                    .frame(width: end - left, height: size, alignment: .leading)
                    .clipShape(Capsule())
                    .glassEffect(.bar)
                    .offset(x: left, y: top)
                    .animation(.spring(response: 0.35, dampingFraction: 0.9), value: isSearching)
                    .animation(.spring(response: 0.35, dampingFraction: 0.9), value: isUp)
                }
                if let accessory {
                    let sides = 2 * Self.smallMargin + (hasSmallSearch ? 2 : 1) * Self.small + (hasSmallSearch ? 2 : 1) * 14
                    accessory.environment(\.tabViewBottomAccessoryPlacement, isSmall ? .inline : .expanded)
                        .frame(width: isSmall ? space.size.width - sides : width, height: Self.small).clipShape(Capsule()).glassEffect(.bar)
                        .offset(x: isSmall ? Self.smallMargin + Self.small + 14 : start, y: isSmall ? middle - Self.small / 2 : middle - Self.height / 2 - 8 - Self.small)
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.9), value: isSmall)
        }
        .frame(height: room + (accessory == nil ? 0 : isSmall ? 43 : 106))
        .onChange(of: current, initial: true) { _, new in if new != searchButton { previous = new } }
    }
    /// The search tab, if it has its own button.
    private var searchButton: Int? { edge.activatesSearch ? labels.firstIndex(where: \.isSearch) : nil }
    private var button: Int? { searchButton ?? labels.firstIndex(where: \.isProminent) }
    private func searchIcon(_ index: Int) -> some View {
        TabLabel(content: labels[index].label, iconOnly: true).environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly))
            .foregroundStyle(index == current && labels[index].isProminent ? chosen : AnyShapeStyle(Color.primary))
    }
    private func lens(_ part: Glass, _ pill: CGRect, _ isLifted: Bool) -> some View {
        Color.clear.frame(width: pill.width, height: pill.height).glassEffect(part).opacity(isLifted ? 1 : 0)
            .offset(x: pill.minX, y: pill.minY).allowsHitTesting(false).accessibilityHidden(true)
    }
    private var hasSmallSearch: Bool { labels.indices.contains { labels[$0].isSearch && $0 != current } }
    /// What is left of a tab in the small bar.
    @ViewBuilder private func circle(_ index: Int, isSelected: Bool, isSmall: Bool, hasGlass: Bool, action: @escaping @MainActor () -> Void) -> some View {
        if labels.indices.contains(index) {
            TabLabel(content: labels[index].label, iconOnly: true).environment(\.labelStyle, AnyLabelStyle(kind: .iconOnly)).fontWeight(isSelected ? .semibold : nil)
                .blur(radius: isSmall ? 0 : 8).opacity(isSmall ? 1 : 0)
                .glassBlend(isEnabled: isSelected).foregroundStyle(isSelected ? chosen : AnyShapeStyle(Color.primary))
                .frame(width: Self.small, height: Self.small).contentShape(Circle())
                .buttonBehavior(action)
                .modifier(OptionalGlass(isEnabled: hasGlass))
                .allowsHitTesting(isSmall).accessibilityHidden(!isSmall)
        }
    }
    private func nearest(_ x: CGFloat, _ pitch: CGFloat, _ count: Int) -> Int { min(max(Int((x / pitch).rounded()), 0), max(count - 1, 0)) }
    private func tab(_ item: TabItemKey.Item, _ pitch: CGFloat, isSmall: Bool, isSelected: Bool = false) -> some View {
        TabLabel(content: item.label).fontWeight(isSelected ? .semibold : nil).blur(radius: isSmall ? 8 : 0).glassBlend(isEnabled: isSelected)
            .foregroundStyle(isSelected ? chosen : AnyShapeStyle(Color.primary))
            .frame(width: pitch, height: Self.height, alignment: .top)
            .overlay(alignment: .top) { if let badge = item.badge { TabBadge(label: badge).offset(x: 20, y: 6 + 1 / 3) } }
    }
}
private struct MergedGlass: ViewModifier {
    let isEnabled: Bool
    func body(content: Content) -> some View { if isEnabled { GlassEffectContainer(spacing: 8) { content } } else { content } }
}
private struct OptionalGlass: ViewModifier {
    let isEnabled: Bool
    func body(content: Content) -> some View { if isEnabled { content.glassEffect(.bar) } else { content } }
}
/// Keeps the labels of a shrinking bar inside it. At full size there is room for the lens, which is larger than the bar.
private struct ShrinkingRoom: Shape {
    /// 1 is the whole bar.
    var size: CGFloat
    var animatableData: CGFloat { get { size } set { size = newValue } }
    nonisolated func path(in rect: CGRect) -> Path { Capsule().path(in: rect.insetBy(dx: -30 * max(size * 20 - 19, 0), dy: -30 * max(size * 20 - 19, 0))) }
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
    func glassBlend(isFill: Bool = false, isLabel: Bool = false, isEnabled: Bool = true) -> some View { modifier(GlassBlendModifier(isFill: isFill, isLabel: isLabel, isEnabled: isEnabled)) }
}
private struct GlassBlendModifier: ViewModifier {
    let isFill: Bool, isLabel: Bool, isEnabled: Bool
    @Environment(\.colorScheme) private var scheme
    func body(content: Content) -> some View {
        let blend = isEnabled ? GlassBlend(isFill: isFill, isDark: scheme == .dark, isLabel: isLabel) : nil
        content.effect { $0.glassBlend = blend }
    }
}
struct TabBadge: View {
    let label: Text
    var body: some View {
        label.font(.system(size: 13)).foregroundStyle(.white).padding(.horizontal, 5).frame(minWidth: 18, minHeight: 18)
            .background(Color.red.steady, in: Capsule()).accessibilityHidden(true)
    }
}

// MARK: - Bar buttons

extension View {
    /// The glass behind one bar button, or behind a group of them.
    func barButtonGlass(tint: Color? = nil) -> some View {
        frame(minWidth: 44, minHeight: 44).fixedSize().glassEffect(.bar.tint(tint))
    }
}
