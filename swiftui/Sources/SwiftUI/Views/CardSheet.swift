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
    private var screen: EdgeInsets? { editing?.host.safeAreaInsets }
    /// Nil where the content says how large it is. Measured on an 11-inch iPad with iOS 18.0: a page has the shape of A4 paper.
    private func size(in window: CGSize) -> CGSize? {
        switch settings.sizing {
        case .fitted: nil
        case .page where usesGlass: CGSize(width: min(928, window.width), height: window.width <= 928 ? window.height : window.height - 12)
        case .page: CGSize(width: min(704, window.width - 40), height: min(995.5, window.height - 41))
        default: CGSize(width: min(580, window.width - 40), height: min(usesGlass ? 660 : 640, window.height - 20))
        }
    }
    /// Above a keyboard it is in the middle of all that is left, the status bar included. Where it doesn't fit, it goes on behind the keyboard.
    private func lift(_ height: CGFloat?, _ window: CGSize) -> CGFloat {
        guard let editing, editing.coveredHeight > 0 else { return 0 }
        let above = editing.host.size.height - editing.coveredHeight, high = height ?? 0
        return max((above - high) / 2, usesGlass ? 42 : 45) + high / 2 - editing.host.safeAreaInsets.top - window.height / 2
    }
    /// The heights that the card can have, from low to high. A lower card keeps its bottom edge where it is.
    private func heights(_ size: CGSize) -> [(detent: PresentationDetent, height: CGFloat)] {
        let context = PresentationDetent.Context(maxDetentValue: size.height, environment: environment)
        return (settings.detents ?? []).map { ($0, ($0.height(context) * 2).rounded() / 2) }.sorted { $0.1 < $1.1 }
    }
    private func card(in window: CGSize) -> some View {
        // On iOS 27.2 a card with heights of its own stands on the safe area. Others are in the middle of the screen, and a wide page fills the window's lower end.
        let hasHeights = usesGlass && settings.detents.map { !$0.isEmpty && $0 != [.large] } == true, isAttached = usesGlass && !hasHeights && settings.sizing == .page && window.width <= 928
        let place = hasHeights || !usesGlass || (editing?.coveredHeight ?? 0) > 0 ? 0 : isAttached ? (screen?.bottom ?? 0) / 2 : ((screen?.bottom ?? 0) - (screen?.top ?? 0)) / 2
        let full = hasHeights ? size(in: window).map { CGSize(width: $0.width, height: window.height) } : isAttached ? CGSize(width: window.width, height: window.height + (screen?.bottom ?? 0)) : size(in: window), isLocked = settings.isLocked, heights = full.map(heights) ?? []
        let current = heights.first { $0.detent == settings.selection?.wrappedValue ?? chosen } ?? heights.first
        // Pulled up, a card with a larger height to go to grows with the finger.
        let grown = max(0, min(-distance, (heights.last?.height ?? 0) - (current?.height ?? 0)))
        let size = full.map { CGSize(width: $0.width, height: current.map { $0.height + grown } ?? $0.height) }, lower = (full?.height ?? 0) - (size?.height ?? 0)
        let hasGrabber = settings.indicator == .visible || settings.indicator == .automatic && heights.count > 1
        func rest(_ detent: PresentationDetent) { withAnimation(.present) { distance = 0; chosen = detent; settings.selection?.wrappedValue = detent } }
        let radius = settings.cornerRadius ?? (usesGlass ? 34 : 10), foot: CGFloat? = isAttached ? 0 : nil
        let isClear = hasHeights || usesGlass && size == nil, shape = SheetShape(radius: radius, bottomRadius: foot ?? radius, extra: 0)
        let isOpenBehind = settings.letsTouchesThrough(heights, current?.height ?? full?.height ?? 0)
        return ZStack {
            Color.black.opacity(isOpenBehind ? 0 : scheme == .dark ? 0.48 : 0.2).contentShape(Rectangle()).ignoresSafeArea().onTapGesture { _ = settings.leaves(item.dismiss) }
                .accessibilityElement().accessibilityLabel("dismiss popup").accessibilityHidden(isOpenBehind).allowsHitTesting(!isOpenBehind)
            item.content.padding(.vertical, usesGlass && size == nil ? 10 : 0).environment(\.isWideWindow, true).environment(\.hasWindowButtons, false).environment(\.horizontalSizeClass, settings.sizing == .page ? .regular : .compact).environment(\.cardRadius, radius).environment(\.cardFoot, foot).environment(\.isInFreeCard, foot == nil).environment(\.sheetFloat, isClear && settings.background == nil ? 1 : 0)
                .frame(maxWidth: size == nil ? nil : .infinity, maxHeight: size == nil ? nil : .infinity)
                .background { if let background = settings.background { LatestBackgroundView(latest: background).clipShape(shape) } else if isClear, size == nil { shape.fill(Color.adaptive(0xF4F4F2, 0x1C1C1E)) } else if isClear { Color.clear.glassEffect(.frosted, in: shape) } else if usesGlass { shape.fill(Color.systemBackground) } else { RoundedRectangle(cornerRadius: radius).fill(Color.systemBackground) } }
                .frame(width: size?.width, height: size?.height)
                .fixedSize(horizontal: size == nil, vertical: size == nil)
                .overlay(alignment: .top) { if hasGrabber, usesGlass { SheetGrabber().padding(.top, 0) } else if hasGrabber { Capsule().fill(Color.tertiary).frame(width: 36, height: 5).padding(.top, 5).accessibilityElement().accessibilityLabel("Sheet Grabber") } }
                .modifyItems { CardItem($0, id: $1, env: $2, casts: !hasHeights, radius: radius, foot: foot, covered: editing?.coveredHeight ?? 0, low: isAttached ? screen?.bottom ?? 0 : 0) }
                .offset(y: place + lift(full?.height, window))
                .offset(y: lower / 2)
                .offset(y: isLocked ? TouchTracker.rubberBand(max(distance, 0), 300) : max(distance, 0))
                .observePreference(PresentationSettingsKey.self) { settings = $0 }
                .interactive {
                    $0.pullsBothWays = heights.count > 1 && settings.content != .scrolls
                    $0.pull = DragHandler(minimumDistance: 10, changed: { drag, _ in distance = drag.location.y - drag.start.y }, ended: { drag, _ in
                        let end = drag.location.y - drag.start.y + drag.velocity.height * 0.1
                        if let current, let index = heights.firstIndex(where: { $0.detent == current.detent }) {
                            let wanted = current.height - end, next = heights.indices.min { abs(heights[$0].height - wanted) < abs(heights[$1].height - wanted) }!
                            if next != index { return rest(heights[next].detent) }
                        }
                        if end > (size?.height ?? 300) * 0.4, settings.leaves(item.dismiss) { return }
                        withAnimation(.present) { distance = 0 }
                    }, cancelled: { withAnimation(.present) { distance = 0 } })
                }
                .transition(.parts(insertion: [.window(.bottom, 1)], removal: [.window(.bottom, 1)]))
        }
        .frame(width: window.width, height: window.height)
        .preference(key: OpenBehindKey.self, value: isOpenBehind)
    }
}
/// For what is in the card, the card is the window, and no bars of the window cover it.
private final class CardItem: UnaryItem {
    let radius: CGFloat, foot: CGFloat?, covered: CGFloat, low: CGFloat, usesGlass: Bool
    /// Without a shadow the glass has one of its own.
    let casts: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, casts: Bool, radius: CGFloat, foot: CGFloat?, covered: CGFloat, low: CGFloat) { (self.casts, self.radius, self.foot, self.covered, self.low, usesGlass) = (casts, radius, foot, covered, low, env.usesGlass); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var inner = context.moved(by: rect.origin)
        let card = CGRect(origin: inner.origin, size: rect.size)
        inner.outer = context.outer ?? (context.container, context.safeArea)
        (inner.container, inner.safeArea, inner.withoutKeyboard, inner.ignoredArea) = (card, card, nil, nil)
        inner.safeArea.size.height -= low
        if covered > 0 { inner.safeArea.size.height -= max(0, card.maxY - (context.host.size.height - covered)) }
        var node = RenderNode(id: id, frame: rect)
        node.children = (casts ? [.panelShadow(id: -id, frame: node.bounds, cornerRadius: radius, isGlass: usesGlass, foot: foot, strength: 0.63)] : []) + base.render(in: node.bounds, p, inner)
        return [node]
    }
}
/// The card's own content keeps to its corners. What it presents doesn't.
final class CardClipItem: UnaryItem {
    let radius: CGFloat, foot: CGFloat?
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, radius: CGFloat, foot: CGFloat?) { (self.radius, self.foot) = (radius, foot); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        node.clip = SheetShape(radius: radius, bottomRadius: foot ?? radius, extra: 0).path(in: node.bounds)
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
private struct FreeCardKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct CardFootKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
extension EnvironmentValues {
    /// In a card that touches no edge of the screen, and so has no safe area.
    var isInFreeCard: Bool { get { self[FreeCardKey.self] } set { self[FreeCardKey.self] = newValue } }
    /// The radius of its lower corners where that is another one.
    var cardFoot: CGFloat? { get { self[CardFootKey.self] } set { self[CardFootKey.self] = newValue } }
    /// Of the card that the presented view fills.
    var cardRadius: CGFloat? { get { self[CardRadiusKey.self] } set { self[CardRadiusKey.self] = newValue } }
}
