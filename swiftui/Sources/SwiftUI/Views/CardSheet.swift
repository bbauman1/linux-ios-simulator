import Foundation

/// A sheet in a wide window, as on an iPad: a card in the middle that comes up from below. The screen behind it stays as it is and gets darker.
struct CardSheet: View {
    let item: Presentation, setFull: @MainActor (Bool) -> Void
    @State private var settings = PresentationSettings()
    @State private var distance: CGFloat = 0
    @State private var chosen: PresentationDetent?
    @Environment(\.self) private var environment
    @Environment(\.editing) private var editing
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in card(in: proxy.size) }.onAppear { setFull(false) }
    }
    /// Nil where the content says how large it is. Measured on an 11-inch iPad with iOS 18.0: a page has the shape of A4 paper.
    private func size(in window: CGSize) -> CGSize? {
        switch settings.sizing {
        case .fitted: nil
        case .page: CGSize(width: min(704, window.width - 40), height: min(995.5, window.height - 41))
        default: CGSize(width: min(580, window.width - 40), height: min(640, window.height - 20))
        }
    }
    /// Above a keyboard it is in the middle of all that is left, the status bar included. Where it doesn't fit, it goes on behind the keyboard.
    private func lift(_ height: CGFloat?, _ window: CGSize) -> CGFloat {
        guard let editing, editing.coveredHeight > 0 else { return 0 }
        let above = editing.host.size.height - editing.coveredHeight, high = height ?? 0
        return max((above - high) / 2, 45) + high / 2 - editing.host.safeAreaInsets.top - window.height / 2
    }
    /// The heights that the card can have, from low to high. A lower card keeps its bottom edge where it is.
    private func heights(_ size: CGSize) -> [(detent: PresentationDetent, height: CGFloat)] {
        let context = PresentationDetent.Context(maxDetentValue: size.height, environment: environment)
        return (settings.detents ?? []).map { ($0, ($0.height(context) * 2).rounded() / 2) }.sorted { $0.1 < $1.1 }
    }
    private func card(in window: CGSize) -> some View {
        let full = size(in: window), isLocked = settings.isLocked, heights = full.map(heights) ?? []
        let current = heights.first { $0.detent == settings.selection?.wrappedValue ?? chosen } ?? heights.first
        let size = full.map { CGSize(width: $0.width, height: current?.height ?? $0.height) }, lower = (full?.height ?? 0) - (size?.height ?? 0)
        let hasGrabber = settings.indicator == .visible || settings.indicator == .automatic && heights.count > 1
        func rest(_ detent: PresentationDetent) { withAnimation(.present) { distance = 0; chosen = detent; settings.selection?.wrappedValue = detent } }
        let radius = settings.cornerRadius ?? (usesGlass ? 38 : 10)
        return ZStack {
            Color.black.opacity(scheme == .dark ? 0.48 : 0.2).ignoresSafeArea().contentShape(Rectangle()).onTapGesture { if !isLocked { item.dismiss() } }
                .accessibilityElement().accessibilityLabel("dismiss popup")
            item.content.environment(\.isWideWindow, true).environment(\.horizontalSizeClass, settings.sizing == .page ? .regular : .compact).environment(\.cardRadius, radius)
                .frame(maxWidth: size == nil ? nil : .infinity, maxHeight: size == nil ? nil : .infinity)
                .background { if let background = settings.background { LatestBackgroundView(latest: background).clipShape(RoundedRectangle(cornerRadius: radius)) } else { RoundedRectangle(cornerRadius: radius).fill(Color.systemBackground) } }
                .frame(width: size?.width, height: size?.height)
                .fixedSize(horizontal: size == nil, vertical: size == nil)
                .overlay(alignment: .top) { if hasGrabber { Capsule().fill(Color.tertiary).frame(width: 36, height: 5).padding(.top, 5).accessibilityElement().accessibilityLabel("Sheet Grabber") } }
                .modifyItems { CardItem($0, id: $1, env: $2, radius: radius, covered: editing?.coveredHeight ?? 0) }
                .offset(y: lift(full?.height, window))
                .offset(y: lower / 2)
                .offset(y: isLocked ? TouchTracker.rubberBand(max(distance, 0), 300) : max(distance, 0))
                .observePreference(PresentationSettingsKey.self) { settings = $0 }
                .interactive {
                    $0.pull = DragHandler(minimumDistance: 10, changed: { drag, _ in distance = drag.location.y - drag.start.y }, ended: { drag, _ in
                        let end = drag.location.y - drag.start.y + drag.velocity.height * 0.1
                        if let current, let index = heights.firstIndex(where: { $0.detent == current.detent }) {
                            let wanted = current.height - end, next = heights.indices.min { abs(heights[$0].height - wanted) < abs(heights[$1].height - wanted) }!
                            if next != index { return rest(heights[next].detent) }
                        }
                        if !isLocked, end > (size?.height ?? 300) * 0.4 { return item.dismiss() }
                        withAnimation(.present) { distance = 0 }
                    }, cancelled: { withAnimation(.present) { distance = 0 } })
                }
                .transition(.parts(insertion: [.window(.bottom, 1)], removal: [.window(.bottom, 1)]))
        }
        .frame(width: window.width, height: window.height)
    }
}
/// For what is in the card, the card is the window, and no bars of the window cover it.
private final class CardItem: UnaryItem {
    let radius: CGFloat, covered: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, radius: CGFloat, covered: CGFloat) { (self.radius, self.covered) = (radius, covered); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context.moved(by: rect.origin)
        let card = CGRect(origin: inner.origin, size: rect.size)
        inner.outer = context.outer ?? (context.container, context.safeArea)
        (inner.container, inner.safeArea, inner.withoutKeyboard, inner.ignoredArea) = (card, card, nil, nil)
        if covered > 0 { inner.safeArea.size.height -= max(0, card.maxY - (context.host.size.height - covered)) }
        var node = RenderNode(id: id, frame: rect)
        node.children = [.panelShadow(id: -id, frame: node.bounds, cornerRadius: radius, strength: 0.63)] + base.render(in: node.bounds, p, inner)
        return [node]
    }
}
/// The card's own content keeps to its corners. What it presents doesn't.
final class CardClipItem: UnaryItem {
    let radius: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, radius: CGFloat) { self.radius = radius; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.clip = RoundedRectangle(cornerRadius: radius).path(in: node.bounds)
        node.children = base.render(in: node.bounds, p, context.moved(by: rect.origin))
        return [node]
    }
}
/// What a card presents is laid out in the window.
final class WindowItem: UnaryItem {
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard let (container, safeArea) = context.outer else { return super.render(in: rect, p, context) }
        var context = context
        (context.container, context.safeArea, context.outer) = (container, safeArea, nil)
        let whole = safeArea.offsetBy(dx: -context.origin.x, dy: -context.origin.y)
        return base.render(in: whole, ProposedViewSize(width: whole.width, height: whole.height), context)
    }
}
private struct CardRadiusKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
extension EnvironmentValues {
    /// Of the card that the presented view fills.
    var cardRadius: CGFloat? { get { self[CardRadiusKey.self] } set { self[CardRadiusKey.self] = newValue } }
}
