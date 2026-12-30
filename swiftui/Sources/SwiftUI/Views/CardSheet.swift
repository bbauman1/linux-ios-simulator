import Foundation

/// A sheet in a wide window, as on an iPad: a card in the middle that comes up from below. The screen behind it stays as it is and gets darker.
struct CardSheet: View {
    let item: Presentation, setFull: @MainActor (Bool) -> Void
    @State private var settings = PresentationSettings()
    @State private var distance: CGFloat = 0
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { proxy in card(in: proxy.size) }.avoidsKeyboard().onAppear { setFull(false) }
    }
    /// Nil where the content says how large it is.
    private func size(in window: CGSize) -> CGSize? {
        switch settings.sizing {
        case .fitted: nil
        case .page: CGSize(width: min(704, window.width - 40), height: window.height - 40)
        default: CGSize(width: min(540, window.width - 40), height: min(620, window.height - 20))
        }
    }
    private func card(in window: CGSize) -> some View {
        let size = size(in: window), isLocked = settings.isLocked
        let radius = settings.cornerRadius ?? (usesGlass ? 38 : 10)
        return ZStack {
            Color.black.opacity(scheme == .dark ? 0.48 : 0.2).ignoresSafeArea().contentShape(Rectangle()).onTapGesture { if !isLocked { item.dismiss() } }
                .accessibilityElement().accessibilityLabel("dismiss popup")
            item.content.environment(\.isWideWindow, true).environment(\.horizontalSizeClass, .compact).environment(\.cardRadius, radius)
                .frame(maxWidth: size == nil ? nil : .infinity, maxHeight: size == nil ? nil : .infinity)
                .background { if let background = settings.background { LatestBackgroundView(latest: background).clipShape(RoundedRectangle(cornerRadius: radius)) } else { RoundedRectangle(cornerRadius: radius).fill(Color.systemBackground) } }
                .frame(width: size?.width, height: size?.height)
                .fixedSize(horizontal: size == nil, vertical: size == nil)
                .modifyItems { CardItem($0, id: $1, env: $2) }
                .offset(y: isLocked ? TouchTracker.rubberBand(max(distance, 0), 300) : max(distance, 0))
                .observePreference(PresentationSettingsKey.self) { settings = $0 }
                .interactive {
                    $0.pull = DragHandler(minimumDistance: 10, changed: { drag, _ in distance = drag.location.y - drag.start.y }, ended: { drag, _ in
                        let end = drag.location.y - drag.start.y + drag.velocity.height * 0.1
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
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context.moved(by: rect.origin)
        let card = CGRect(origin: inner.origin, size: rect.size)
        inner.outer = context.outer ?? (context.container, context.safeArea)
        (inner.container, inner.safeArea, inner.withoutKeyboard, inner.ignoredArea) = (card, card, nil, nil)
        var node = RenderNode(id: id, frame: rect)
        node.children = base.render(in: node.bounds, p, inner)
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
