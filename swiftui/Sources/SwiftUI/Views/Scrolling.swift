import Foundation

public struct ScrollView<Content: View>: View {
    public var axes: Axis.Set, showsIndicators: Bool, content: Content
    @Environment(\.scrollMargins) private var margins
    @Environment(\.scrollBehavior) private var behavior
    @State private var targets = ScrollTargets()
    public init(_ axes: Axis.Set = .vertical, showsIndicators: Bool = true, @ViewBuilder content: () -> Content) { (self.axes, self.showsIndicators, self.content) = (axes, showsIndicators, content()) }
    public var body: some View {
        // What scrolls in a row of a list isn't laid out like a row: links there have no arrow.
        let content = content.environment(\.isInList, false).environment(\.scrollMargins, EdgeInsets()).environment(\.scrollBarMargins, EdgeInsets()).environment(\.scrollBehavior, nil).environment(\.scrollTargets, targets)
        ScrollContainer(behavior: behavior, targets: targets, margins: margins, showsBars: showsIndicators, axes: axes, content: axes == .horizontal ? AnyView(HStack { content }.padding(margins)) : AnyView(VStack { content }.padding(margins)))
    }
}
struct ScrollContainer<Content: View>: View, PrimitiveView {
    typealias Body = Never
    var behavior: _ScrollTargetBehaviorKind? = nil, targets: ScrollTargets? = nil, margins = EdgeInsets()
    /// The page that shows, for paged tab views.
    var page: Binding<Int>? = nil
    var showsBars = true
    /// Told whether there is something between the bar and this view.
    var isBelowOther: Binding<Bool>? = nil
    let axes: Axis.Set, content: Content
    func makeNode(_ context: NodeContext) -> Node { ScrollNode<Content>(context) }
}
final class ScrollNode<Content: View>: EvaluatingNode {
    override var isContainer: Bool { true }
    private var child: Node?
    var offset = CGPoint.zero, stretch = CGSize.zero
    private let paging = PageState(), container = ContainerSize(), memory = ScrollMemory()
    private var contentEnv: (source: Int, env: EnvironmentValues)?
    private var page: Int?
    private var refreshing: Task<Void, Never>?
    private let pull = StateLocation(RefreshPull())
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        reevaluate()
    }
    override func reevaluate() {
        page = evaluate { (view as! ScrollContainer<Content>).page?.wrappedValue }
        updateContent()
    }
    private func updateContent() {
        let (content, inner) = apart { makeContent() }
        child = reconcile(child, content, inner)
    }
    private func makeContent() -> (any View, EnvironmentValues) {
        let view = view as! ScrollContainer<Content>
        // Made again only when it changes, because every new environment makes the content look for changes.
        if contentEnv?.source != env.id {
            var new = env
            new.containerSize = container
            if env.scrollObserver != nil || env.scrollPlacement != nil || env.scrollAnchors != ScrollAnchors() { new.scrollSettings = ScrollSettings() }
            if !env.isScrollEnabled { new.isScrollEnabled = true }
            if env.scrollPlacement != nil || env.scrollObserver?.wantsTargets == true { memory.places.outer = env.scrollPlaces; new.scrollPlaces = memory.places }
            contentEnv = (env.id, new)
        }
        let env = contentEnv!.env
        if env.refresh != nil, view.axes == .vertical, view.page == nil {
            // Only the outermost scroll view refreshes.
            var inner = env
            inner.refresh = nil
            return (RefreshableContent(content: view.content, isRefreshing: refreshing != nil, pull: pull), inner)
        }
        return (view.content, env)
    }
    private func refresh() -> Bool {
        guard refreshing == nil, let action = env.refresh else { return false }
        refreshing = Task { @MainActor [weak self] in
            await action()
            guard let self, isMounted else { return }
            endRefreshing()
        }
        changeRoom(RefreshPull.room)
        return true
    }
    /// Under a finger the content stays where it is. Otherwise it moves.
    private func changeRoom(_ room: CGFloat) {
        if host.keepPlace(of: host.itemID(id, 0), room: room) { invalidate() } else { withAnimation(.spring(response: 0.4, dampingFraction: 1)) { invalidate() } }
    }
    private func endRefreshing() {
        refreshing = nil
        changeRoom(-RefreshPull.room)
    }
    override func willUnmount() {
        super.willUnmount()
        refreshing?.cancel()
    }
    /// On the way to `offset`, when the app scrolls far with an animation.
    private var glide: AnimatedValue?
    private var shownOffset: CGPoint { glide.map { $0.current(offset) as! CGPoint } ?? offset }
    private func move(to new: CGPoint) {
        guard offset != new else { return }
        let transaction = Transaction.current, animation = transaction.disablesAnimations ? nil : transaction.animation, page = container.size.current ?? .zero
        // Over a short way what was in view and what comes into view move together. Over more than a page, there would be a gap between
        // the two, so the content is laid out at each place on the way, as under a finger.
        if host.playsAnimatedValues, let animation, glide != nil || abs(new.x - offset.x) > page.width || abs(new.y - offset.y) > page.height {
            let glide = glide ?? AnimatedValue.make(for: new)
            glide?.change(from: offset, to: new, animation)
            (self.glide, offset) = (glide, new)
            host.play(self)
            withTransaction(Transaction()) { host.layoutAgain() }
        } else {
            (glide, offset) = (nil, new)
            host.layoutAgain()
        }
    }
    override func startAnimation(at time: Double) { glide?.start(at: time) }
    override func advanceAnimation(to time: Double) -> Bool {
        guard let glide, isMounted else { return false }
        glide.advance(to: time)
        if glide.isOver { self.glide = nil }
        withTransaction(Transaction()) { host.layoutAgain() }
        return self.glide != nil
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        guard let content = child?.singleItem() else { return [] }
        let view = view as! ScrollContainer<Content>
        memory.showsBars = view.showsBars && view.page == nil
        if memory.flashes != env.scrollFlash {
            memory.flashes = env.scrollFlash
            host.scrollBars.flash(host.itemID(id, 0))
        }
        memory.isBelowOther = view.isBelowOther
        // A custom transition still draws what has left the page, where it was last.
        var last = shownOffset
        return [ScrollItem(content, id: host.itemID(id, 0), env: env, behavior: view.behavior, targets: view.targets, margins: view.margins, axes: view.axes, offset: { [weak self] in if let self { last = self.shownOffset }; return last }, setOffset: { [weak self] in self?.move(to: $0) }, stretch: { [weak self] in self?.stretch ?? .zero }, setStretch: { [weak self] in
            guard let self, stretch != $0 else { return }
            stretch = $0
            host.layoutAgain()
        }, paging: paging, page: page.map { ($0, { view.page?.wrappedValue = $0 }) }, refresh: env.refresh == nil || view.axes != .vertical || view.page != nil ? nil : { [weak self] in self?.refresh() ?? false }, pull: pull, room: refreshing == nil ? 0 : RefreshPull.room, container: container, memory: memory)]
    }
}
final class ScrollItem: UnaryItem {
    let axes: Axis.Set, offset: () -> CGPoint, setOffset: (CGPoint) -> Void, env: EnvironmentValues
    let behavior: _ScrollTargetBehaviorKind?, targets: ScrollTargets?, margins: EdgeInsets
    var stretch: CGSize { currentStretch() }
    let currentStretch: () -> CGSize, setStretch: (CGSize) -> Void
    let container: ContainerSize, memory: ScrollMemory
    let paging: PageState, page: (index: Int, set: (Int) -> Void)?, refresh: (() -> Bool)?
    /// Where it tells the spinner how far it is pulled, and the room that is in the content for the spinner.
    let pull: StateLocation<RefreshPull>, room: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, behavior: _ScrollTargetBehaviorKind?, targets: ScrollTargets?, margins: EdgeInsets, axes: Axis.Set, offset: @escaping () -> CGPoint, setOffset: @escaping (CGPoint) -> Void, stretch: @escaping () -> CGSize, setStretch: @escaping (CGSize) -> Void, paging: PageState, page: (Int, (Int) -> Void)?, refresh: (() -> Bool)?, pull: StateLocation<RefreshPull>, room: CGFloat, container: ContainerSize, memory: ScrollMemory) {
        (self.container, self.memory) = (container, memory)
        (self.paging, self.page, self.refresh, self.pull, self.room) = (paging, page, refresh, pull, room)
        (currentStretch, self.setStretch) = (stretch, setStretch)
        (self.axes, self.offset, self.setOffset, self.env) = (axes, offset, setOffset, env)
        (self.behavior, self.targets, self.margins) = (behavior, targets, margins)
        super.init(base, id: id, env: env)
    }
    override func childProposal(_ p: ProposedViewSize) -> ProposedViewSize { .init(width: axes.contains(.horizontal) ? nil : p.width, height: axes.contains(.vertical) ? nil : p.height) }
    override func computeSize(_ p: ProposedViewSize) -> CGSize {
        let content = base.size(childProposal(p))
        return CGSize(width: axes.contains(.horizontal) ? p.width ?? content.width : content.width, height: axes.contains(.vertical) ? p.height ?? content.height : content.height)
    }
    override func explicitGuide(_ key: AlignmentKey, _ p: ProposedViewSize) -> CGFloat? { nil }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        // Content scrolls under the bars, with insets that keep its ends clear of them.
        let area = context.extended(rect, edges: axes == .horizontal ? .horizontal : .all)
        let content = base.size(childProposal(p))
        // The first scroll view under a large title moves the title away before its own content.
        let title = axes.contains(.vertical) ? env.titleCollapse : nil
        let isUnderTitle = title.map { abs(context.origin.y + rect.minY - $0.contentTop) < 1 } ?? false
        let collapsed = isUnderTitle ? title!.collapsed : 0, room = room
        if let title, let told = memory.isBelowOther {
            let isBelow = context.origin.y + rect.minY > title.contentTop + 1
            if told.wrappedValue != isBelow { context.host.scheduleAfterLayout { told.wrappedValue = isBelow } }
        }
        let limit = CGPoint(x: max(0, content.width - rect.width), y: max(0, content.height - (rect.height - collapsed)))
        var current = offset()
        if let page, page.index != paging.shown {
            // The app chose another page.
            paging.shown = page.index
            current.x = CGFloat(page.index) * rect.width
            context.host.scheduleAfterLayout { [setOffset, current] in setOffset(current) }
        }
        let asked = place(from: current, limit, rect.size, context.host)
        if let asked { current = asked }
        let position = CGPoint(x: min(max(current.x, 0), limit.x), y: min(max(current.y, 0), limit.y))
        // With an inset of the app's own above the bar, it is the content that goes on under it.
        func reaches(_ bottom: CGFloat) -> Bool { abs(context.origin.y + rect.maxY - bottom) < 1 || context.origin.y + area.maxY > bottom + 1 }
        let bar = axes.contains(.vertical) ? env.tabBarEdge.flatMap { reaches($0.contentBottom) ? $0 : nil } : nil
        if let bar { bar.found = position.y < limit.y - 0.5 }
        if let edge = title?.bottom, reaches(edge.contentBottom) { edge.found = position.y < limit.y - 0.5 }
        let scrolled = max(position.y - room, 0), pulled = room + stretch.height - position.y
        if axes.contains(.vertical) {
            if scrolled > 0.5, context.origin.y + area.minY < context.container.minY + 1 { context.host.contentUnder.top = true }
            if position.y < limit.y - 0.5, context.origin.y + area.maxY > context.container.maxY - 1 { context.host.contentUnder.bottom = true }
        }
        if isUnderTitle, let title, title.offset.current != scrolled { context.host.scheduleAfterLayout { title.offset.set(scrolled, transaction: .current) } }
        // A large title comes down with the content.
        if isUnderTitle, let title, title.pull.current != max(pulled, 0) { context.host.scheduleAfterLayout { title.pull.set(max(pulled, 0), transaction: .current) } }
        if refresh != nil {
            // The spinner stays at the top, above a large title.
            let new = RefreshPull(distance: max(pulled, 0), place: 30.3 - pulled + room - (isUnderTitle && !title!.isSearching.current ? title!.stops.last! : 0))
            if pull.current != new { context.host.scheduleAfterLayout { [pull] in pull.set(new, transaction: .current) } }
        }
        // Measured on iOS 27.2: the bar is tinted from the start over a scroll view that ignores the safe area.
        if let title, env.usesGlass {
            let top = context.origin.y + rect.minY, isCovered = !env.hiddenEdgeEffects.contains(.top) && top < title.contentTop - 1 && top <= context.container.minY + 1
            if isCovered || isUnderTitle, title.isCovered.current != isCovered { context.host.scheduleAfterLayout { title.isCovered.set(isCovered, transaction: .current) } }
        }
        var node = RenderNode(id: id, frame: area)
        if !env.scrollClipDisabled { node.clip = Path(node.bounds) }
        node.contentShape = Path(node.bounds)
        let interaction = Interaction(), axes = axes, setOffset = setOffset
        // Content that is too wide doesn't count, or views as wide as this would make it wider and wider.
        let width = axes.contains(.horizontal) ? rect.width : min(rect.width, p.width ?? rect.width)
        container.report(CGSize(width: width - margins.leading - margins.trailing, height: rect.height - margins.top - margins.bottom), context.host)
        // Where the targets start, as scroll positions. Read when a flick ends.
        targets?.frames = []
        let environment = env, origin = context.origin + rect.origin, behavior = behavior, targets = targets, paging = paging, page = page, margins = margins, pageSize = rect.size, isRTL = isRightToLeft
        interaction.scrollAxes = axes
        interaction.pixel = 1 / env.displayScale
        (interaction.scrollPosition, interaction.scrollLimit, interaction.isRightToLeft, interaction.onStretch) = (position, limit, isRightToLeft, setStretch)
        // Content that fits doesn't move at all, if the app wants that.
        let isStill = !env.isScrollEnabled || (!axes.contains(.vertical) || env.verticalScrollBounceBehavior == .basedOnSize && limit.y == 0) && (!axes.contains(.horizontal) || env.horizontalScrollBounceBehavior == .basedOnSize && limit.x == 0)
        let placement = env.scrollPlacement, observer = env.scrollObserver, memory = memory
        interaction.settlesOnTargets = behavior != nil
        interaction.locksAxis = axes == [.horizontal, .vertical] && env.locksScrollAxis
        memory.observer = observer
        if observer != nil { interaction.onScrollPhase = { memory.enter($0) } }
        if !isStill { interaction.onRefresh = refresh }
        // The room for the spinner opens without resistance.
        if refresh != nil, room == 0 { interaction.freePull = RefreshPull.room }
        interaction.keyboardGoes = switch env.scrollDismissesKeyboard {
        case .never: .never
        case .immediately: .atOnce
        case .interactively: .whenReached
        default: targets == nil ? .atOnce : .whenReached  // measured in a plain scroll view only; a list follows Apple's documentation
        }
        interaction.onScroll = { delta, isEnd in
            var x = position.x - (isRTL ? -delta.width : delta.width), y = position.y - delta.height
            // Where the finger went down decides how far one flick can go.
            let start = paging.start ?? position
            paging.start = isEnd ? nil : start
            if isEnd, let behavior {
                func snap(_ value: CGFloat, _ stops: [CGFloat], _ page: CGFloat, from now: CGFloat) -> CGFloat {
                    if case .paging = behavior { return page > 0 ? min(max((value / page).rounded(), (now / page).rounded() - 1), (now / page).rounded() + 1) * page : value }
                    let sorted = stops.sorted()
                    if case .viewAlignedUnlimited = behavior { return sorted.min { abs($0 - value) < abs($1 - value) } ?? value }
                    // One flick moves by at most one target.
                    guard let current = sorted.indices.min(by: { abs(sorted[$0] - now) < abs(sorted[$1] - now) }) else { return value }
                    return sorted[max(0, current - 1)...min(sorted.count - 1, current + 1)].min { abs($0 - value) < abs($1 - value) }!
                }
                if case .custom(let custom) = behavior {
                    // A flick covers about half its speed, so that is what the speed was.
                    let context = ScrollTargetBehaviorContext(originalTarget: ScrollTarget(rect: CGRect(origin: start, size: pageSize)), velocity: CGVector(dx: (x - position.x) * 2, dy: (y - position.y) * 2), contentSize: content, containerSize: pageSize, axes: axes, environment: environment)
                    var target = ScrollTarget(rect: CGRect(x: min(max(x, 0), limit.x), y: min(max(y, 0), limit.y), width: pageSize.width, height: pageSize.height))
                    custom.updateTarget(&target, context: context)
                    let anchor = target.anchor ?? .topLeading
                    (x, y) = (target.rect.minX + (target.rect.width - pageSize.width) * anchor.x, target.rect.minY + (target.rect.height - pageSize.height) * anchor.y)
                } else {
                let frames = targets?.frames ?? [], anchor: UnitPoint = switch behavior { case .viewAligned(let anchor), .viewAlignedUnlimited(let anchor): anchor ?? .topLeading; default: .topLeading }
                // The room beside a view that is smaller than the scroll view, by the anchor.
                let roomX = pageSize.width - margins.leading - margins.trailing, roomY = pageSize.height - margins.top - margins.bottom
                x = snap(x, frames.map { isRTL ? origin.x + pageSize.width - $0.maxX + position.x - margins.trailing - (roomX - $0.width) * anchor.x : $0.minX - origin.x + position.x - margins.leading - (roomX - $0.width) * anchor.x }, pageSize.width, from: start.x)
                y = snap(y, frames.map { $0.minY - origin.y + position.y - margins.top - (roomY - $0.height) * anchor.y }, pageSize.height, from: start.y)
                }
                if let page, pageSize.width > 0 {
                    let index = Int((min(max(x, 0), limit.x) / pageSize.width).rounded())
                    paging.shown = index
                    if index != page.index { page.set(index) }
                }
            }
            // A large title and a search field end up fully open or fully closed.
            if isEnd, isUnderTitle, let stops = title?.stops.map({ $0 + room }), y > room, y < stops.last! { y = stops.min { abs($0 - y) < abs($1 - y) }! }
            bar?.scrolled(by: min(max(y, 0), limit.y) - position.y)
            setOffset(CGPoint(x: axes.contains(.horizontal) ? min(max(x, 0), limit.x) : 0, y: axes.contains(.vertical) ? min(max(y, 0), limit.y) : 0))
            if isEnd { memory.enter(.idle) } else { memory.moved() }
            placement?.link.change { $0.isPositionedByUser = true }
        }
        if isStill { (interaction.onScroll, interaction.onStretch) = (nil, nil) }
        node.interaction = interaction
        node.accessibility = AccessibilityProperties(element: .containChildren, role: "scrollView")
        let start = CGPoint(x: isRightToLeft && axes.contains(.horizontal) ? rect.maxX - content.width + position.x : rect.minX - position.x, y: rect.minY - position.y + collapsed) + CGPoint(x: stretch.width, y: stretch.height) + aligned(content, in: rect.size)
        var inner = context.moved(by: area.origin)
        inner.row = nil
        inner.viewport = ScrollViewport(visible: CGRect(x: origin.x, y: origin.y, width: rect.width, height: rect.height), titleRoom: isUnderTitle ? title!.stops.last! - collapsed : 0, position: position, limit: limit, axes: axes, isRightToLeft: isRightToLeft, move: observer == nil ? setOffset : { memory.animates(from: position, to: $0); setOffset($0) })
        let own = env.scrollMargins
        let corner = CGPoint(x: context.origin.x + rect.minX + own.leading, y: context.origin.y + rect.minY + own.top)
        let seen = CGSize(width: max(rect.width - own.leading - own.trailing, 0), height: max(rect.height - own.top - own.bottom, 0))
        (inner.spaces[ScrollSpace.any], inner.spaceSizes[ScrollSpace.any]) = (corner, seen)
        if axes.contains(.horizontal) { (inner.spaces[ScrollSpace.horizontal], inner.spaceSizes[ScrollSpace.horizontal]) = (corner, seen) }
        if axes.contains(.vertical) {
            (inner.spaces[ScrollSpace.vertical], inner.spaceSizes[ScrollSpace.vertical]) = (corner, seen)
            (inner.scrollTop, inner.scrollBottom) = (context.origin.y + rect.minY, context.origin.y + rect.maxY)
            // The insets keep the content clear of the bars, so its own backgrounds don't reach under them.
            inner.safeArea = CGRect(x: context.safeArea.minX, y: context.container.minY, width: context.safeArea.width, height: context.container.height)
            inner.areaBetweenBars = context.areaBetweenBars ?? context.safeArea
        }
        let hidden = env.hiddenEdgeEffects, isUnderTabs = env.usesGlass && env.topTabsHeight > 0 && !env.hasTabsInSidebar
        let isSoftUnderTitle = isUnderTitle && env.usesGlass && (isUnderTabs || env.softEdgeEffects.contains(.top)) && position.y > title!.stops.last!
        let top = axes.contains(.vertical) && !hidden.contains(.top) ? context.fadeTop ?? (isSoftUnderTitle ? title!.contentTop : nil) : nil, bottom = axes.contains(.vertical) && !hidden.contains(.bottom) ? context.fadeBottom : nil
        (inner.fadeTop, inner.fadeBottom, inner.fadePush, inner.fadeSafeTop) = (nil, nil, (0, 0), 0)
        node.children = base.render(in: CGRect(origin: start - area.origin, size: content), childProposal(p), inner)
        // Without a bar, what has scrolled under the status bar is blurred and mixed with a very wide blur of itself. Measured on iOS 27.2 with
        // the pages `scroll-to-bottom` and `sections-end` of test app 29.
        if top == nil, bottom == nil, env.usesGlass, axes.contains(.vertical), !isUnderTitle, !hidden.contains(.top), rect.minY - area.minY > 20, context.origin.y + area.minY < 0.5, start.y < rect.minY - 0.5 {
            node.children = EdgeFade.apply(node.children, in: area, top: EdgeFade.Reach(length: rect.minY - area.minY, isMix: true), bottom: nil, id: id)
        }
        if top != nil || bottom != nil {
            let soft = env.softEdgeEffects.union(isUnderTabs ? .top : []), safeTop = context.host.safeAreaInsets.top, ends = (top: top.map { $0 - inner.origin.y }, bottom: bottom.map { $0 - inner.origin.y })
            // On an iPad a page shows sharp beside the row of tabs, and fades only behind the status bar.
            // Under the title bar of a sheet the fade was measured to begin 39 points below the bar.
            let above = soft.contains(.top) ? ends.top.flatMap { isUnderTabs ? EdgeFade.Reach(length: safeTop, isMix: true) : isSoftUnderTitle ? EdgeFade.Reach(length: $0 + 39) : EdgeFade.reach(under: $0, safeArea: context.fadeSafeTop, push: context.fadePush.top) } : nil
            let below = soft.contains(.bottom) ? ends.bottom.flatMap { EdgeFade.reach(under: area.height - $0, safeArea: 0, push: context.fadePush.bottom) } : nil
            node.children = EdgeFade.apply(node.children, in: area, top: above, bottom: below, id: id)
            // Without content underneath there is nothing to veil.
            let y = start.y - area.minY, veiledTop = ends.top.flatMap { !soft.contains(.top) && y < $0 - 0.5 ? $0 : nil }
            let veiledBottom = ends.bottom.flatMap { !soft.contains(.bottom) && y + content.height > $0 + 0.5 ? $0 : nil }
            if veiledTop != nil || veiledBottom != nil {
                node.children += EdgeFade.veils(in: area, top: veiledTop, bottom: veiledBottom, paint: Material.scrollEdge(in: env, isGrouped: env.isGroupedPage), id: id)
            }
        }
        report(position - CGPoint(x: stretch.width, y: stretch.height + collapsed), content, rect, area, inner.viewport!, context.host)
        let shown = context.host.scrollBars.opacity(of: id)
        if shown > 0, memory.showsBars {
            let margins = env.scrollBarMargins, left = isRightToLeft ? margins.trailing : margins.leading
            let seen = CGRect(x: rect.minX - area.minX + left, y: rect.minY - area.minY + collapsed + margins.top,
                              width: max(0, rect.width - margins.leading - margins.trailing), height: max(0, rect.height - collapsed - margins.top - margins.bottom))
            if axes.contains(.vertical), limit.y > 0, env.verticalScrollIndicatorVisibility.showsBars {
                let whole = area.height / max(content.height + area.height - seen.height, 1)
                let (at, length) = ScrollBars.place(position.y, limit.y, stretch.height, track: seen.height - 6, part: whole)
                node.children.append(ScrollBars.bar(CGRect(x: isRightToLeft ? 3 + margins.trailing : area.width - 6 - margins.trailing, y: seen.minY + 3 + at, width: 3, height: length), shown, id: id, number: 1, env))
            }
            if axes.contains(.horizontal), limit.x > 0, env.horizontalScrollIndicatorVisibility.showsBars {
                let whole = area.width / max(content.width + area.width - seen.width, 1), x = isRightToLeft ? limit.x - position.x : position.x
                let (at, length) = ScrollBars.place(x, limit.x, stretch.width, track: seen.width - 6, part: whole)
                node.children.append(ScrollBars.bar(CGRect(x: seen.minX + 3 + at, y: seen.maxY - 6, width: length, height: 3), shown, id: id, number: 2, env))
            }
        }
        return [node]
    }
}
extension ScrollItem {
    /// Where the app wants the content now, if that is not where it already is.
    private func place(from now: CGPoint, _ limit: CGPoint, _ size: CGSize, _ host: ViewHost) -> CGPoint? {
        guard size.width > 0, size.height > 0 else { return nil }
        let old = memory.limit, anchors = env.scrollAnchors, placement = env.scrollPlacement
        memory.limit = limit
        var new = now, transaction = Transaction()
        func edge(_ edge: Edge) {
            switch edge {
            case .top: new.y = 0
            case .bottom: new.y = limit.y
            case .leading: new.x = 0
            case .trailing: new.x = limit.x
            }
        }
        if old == nil, let anchor = anchors.initial { new = CGPoint(x: limit.x * anchor.x, y: limit.y * anchor.y) }
        if let old, let anchor = anchors.sizeChanges {
            // Content that grows keeps the end in view that was in view before.
            if abs(now.y - old.y * anchor.y) < 1 { new.y = limit.y * anchor.y }
            if abs(now.x - old.x * anchor.x) < 1 { new.x = limit.x * anchor.x }
        }
        if let request = placement?.position.request {
            let isNew = request != memory.request
            memory.request = request
            if isNew, old != nil { transaction = request.transaction }
            switch request.target {
            case .edge(let target): if isNew || placement?.position.isPositionedByUser == false { edge(target) }
            case .x(let x): if isNew { new.x = x }
            case .y(let y): if isNew { new.y = y }
            case .point(let point): if isNew { new = point }
            case .id(let id, let anchor): if isNew { withTransaction(transaction) { memory.places.host = host; memory.places.scroll(to: id, anchor ?? placement?.anchor) } }
            }
        }
        new = CGPoint(x: axes.contains(.horizontal) ? min(max(new.x, 0), limit.x) : 0, y: axes.contains(.vertical) ? min(max(new.y, 0), limit.y) : 0)
        guard new != now else { return nil }
        // The first layout starts there. Later the content moves, so that an animation can show it.
        host.scheduleAfterLayout { [setOffset, transaction, memory] in withTransaction(transaction) { memory.animates(from: now, to: new); setOffset(new) } }
        return transaction.animation == nil ? new : nil
    }
    private func aligned(_ content: CGSize, in size: CGSize) -> CGPoint {
        // Measured: along both axes, small content is in the middle on iOS 18.0, and at the start on 27.2.
        guard let anchor = env.scrollAnchors.alignment ?? (axes == [.horizontal, .vertical] && !env.usesGlass ? .center : nil) else { return .zero }
        return CGPoint(x: axes.contains(.horizontal) ? max(0, size.width - content.width) * anchor.x : 0, y: axes.contains(.vertical) ? max(0, size.height - content.height) * anchor.y : 0)
    }
    private func report(_ position: CGPoint, _ content: CGSize, _ rect: CGRect, _ area: CGRect, _ viewport: ScrollViewport, _ host: ViewHost) {
        if let observer = env.scrollObserver {
            // Measured with the page `scroll-geometry` of test-apps/29-used-swiftui: the margins count as insets, not as content.
            let own = env.scrollMargins
            let insets = EdgeInsets(top: rect.minY - area.minY + own.top, leading: rect.minX - area.minX + own.leading, bottom: area.maxY - rect.maxY + own.bottom, trailing: area.maxX - rect.maxX + own.trailing)
            let content = CGSize(width: content.width - own.leading - own.trailing, height: content.height - own.top - own.bottom)
            let new = ScrollGeometry(contentOffset: CGPoint(x: position.x - insets.leading, y: position.y - insets.top), contentSize: content, contentInsets: insets, containerSize: CGSize(width: max(area.width - insets.width, 0), height: max(area.height - insets.height, 0)))
            if new != memory.geometry {
                let isFirst = memory.geometry == nil
                memory.geometry = new
                host.scheduleAfterLayout { observer.report(new); if isFirst { observer.report(.idle, .idle, new) } }
            }
        }
        if let observer = env.scrollObserver, observer.wantsTargets {
            let visible = viewport.visible
            // How much of each shows, from its top to its end.
            let shown = memory.places.places.compactMap { key, place -> (id: AnyHashable, part: Double, rect: CGRect)? in
                let part = place.rect.intersection(visible), whole = place.rect.width * place.rect.height
                return place.viewport === viewport && !part.isNull && whole > 0 ? (key, Double(part.width * part.height / whole), place.rect) : nil
            }.sorted { ($0.rect.minY, $0.rect.minX) < ($1.rect.minY, $1.rect.minX) }
            host.scheduleAfterLayout { observer.report(shown.map { ($0.id, $0.part) }) }
        }
        if let placement = env.scrollPlacement, memory.seen != nil && memory.seen != position {
            // The view at the anchor, or the first one that shows.
            let anchor = placement.anchor ?? .topLeading, visible = viewport.visible
            let point = CGPoint(x: visible.minX + visible.width * anchor.x, y: visible.minY + visible.height * anchor.y)
            func distance(_ r: CGRect) -> CGFloat { abs(r.minX + r.width * anchor.x - point.x) + abs(r.minY + r.height * anchor.y - point.y) }
            let shown = memory.places.places.filter { $0.value.viewport === viewport && $0.value.rect.intersects(visible) }
            if let id = shown.min(by: { distance($0.value.rect) < distance($1.value.rect) })?.key {
                host.scheduleAfterLayout { placement.link.change { $0.visible = .init(id: id) } }
            }
        }
        memory.seen = position
    }
}
extension View {
    /// Whether lists, forms and text editors have their usual background.
    nonisolated public func scrollContentBackground(_ visibility: Visibility) -> some View { environment(\.hidesScrollBackground, visibility == .hidden) }
    nonisolated public func scrollIndicators(_ visibility: ScrollIndicatorVisibility, axes: Axis.Set = [.vertical, .horizontal]) -> some View {
        transformEnvironment(\.horizontalScrollIndicatorVisibility) { if axes.contains(.horizontal) { $0 = visibility } }
            .transformEnvironment(\.verticalScrollIndicatorVisibility) { if axes.contains(.vertical) { $0 = visibility } }
    }
    nonisolated public func contentMargins(_ edges: Edge.Set = .all, _ length: CGFloat?, for placement: ContentMarginPlacement = .automatic) -> some View {
        let margins = EdgeInsets(edges, length ?? 0)
        return transformEnvironment(\.scrollMargins) { if placement != .scrollIndicators { $0 = margins } }
            .transformEnvironment(\.scrollBarMargins) { if placement != .scrollContent { $0 = margins } }
    }
    nonisolated public func contentMargins(_ length: CGFloat, for placement: ContentMarginPlacement = .automatic) -> some View { contentMargins(.all, length, for: placement) }
    /// Each child of the layout is a place where scrolling can stop.
    nonisolated public func scrollTargetLayout(isEnabled: Bool = true) -> some View { modifyItems { isEnabled ? ScrollTargetItem($0, id: $1, env: $2) : $0 } }
}
public struct ScrollIndicatorVisibility: Equatable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), visible = Self(name: "visible"), hidden = Self(name: "hidden"), never = Self(name: "never") }

public enum _ScrollTargetBehaviorKind { case viewAligned(UnitPoint?), viewAlignedUnlimited(UnitPoint?), paging, custom(any ScrollTargetBehavior) }
public enum ContentMarginPlacement: Sendable { case automatic, scrollContent, scrollIndicators }
/// The page that a paged scroll view last moved to, and where the current drag began.
final class PageState { nonisolated(unsafe) var shown = 0, start: CGPoint?; nonisolated init() {} }
/// Where the children of a `scrollTargetLayout` are in the window.
final class ScrollTargets { nonisolated(unsafe) var frames: [CGRect] = []; nonisolated init() {} }
private final class ScrollTargetItem: UnaryItem {
    let targets: ScrollTargets?
    override init(_ base: LayoutItem, id: Int, env: EnvironmentValues) { targets = env.scrollTargets; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var context = context
        context.reportChild = { [targets] in targets?.frames.append($0) }
        return super.render(in: rect, p, context)
    }
}
private struct ScrollTargetsKey: EnvironmentKey { static var defaultValue: ScrollTargets? { nil } }
private struct ScrollBehaviorKey: EnvironmentKey { static var defaultValue: _ScrollTargetBehaviorKind? { nil } }
extension EnvironmentValues {
    var scrollTargets: ScrollTargets? { get { self[ScrollTargetsKey.self] } set { self[ScrollTargetsKey.self] = newValue } }
    var scrollBehavior: _ScrollTargetBehaviorKind? { get { self[ScrollBehaviorKey.self] } set { self[ScrollBehaviorKey.self] = newValue } }
}
private struct HidesBackgroundKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues { var hidesScrollBackground: Bool { get { self[HidesBackgroundKey.self] } set { self[HidesBackgroundKey.self] = newValue } } }
private struct ScrollMarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets() } }
extension EnvironmentValues { var scrollMargins: EdgeInsets { get { self[ScrollMarginsKey.self] } set { self[ScrollMarginsKey.self] = newValue } } }
private struct ScrollBarMarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets() } }
extension EnvironmentValues { var scrollBarMargins: EdgeInsets { get { self[ScrollBarMarginsKey.self] } set { self[ScrollBarMarginsKey.self] = newValue } } }

// MARK: - List

struct ListTraits { /* The value of the row's link, which a list can select too. */ var link: AnyHashable?; var insets: EdgeInsets?; var insetEdges: [Edge: CGFloat] = [:]; var indexLabel: Text?; var sectionMargins: [Edge: CGFloat] = [:]; var sectionSpacing: CGFloat?; var background: AnyView?; var hidesSeparator = false, separatorTint: Color?; /** The lines around a whole section. */ var hidesSectionTop = false, hidesSectionBottom = false, sectionTint: Color?, hidesTopSeparator = false, topTint: Color?, sectionTopTint: Color?, isNotSelectable = false, isOpen = false, /* A large header. */ isProminent = false; var badge: RowBadgeLabel?, showsBadge = false; /** How far the row is moved in, inside open groups. */ var indent: CGFloat = 0 }
public enum _ListStyleKind: Sendable { case automatic, plain, grouped, insetGrouped, sidebar }
private struct ListStyleKey: EnvironmentKey { static var defaultValue: _ListStyleKind { .automatic } }
private struct ListRowSpacingKey: EnvironmentKey { static var defaultValue: CGFloat? { nil } }
private struct InListKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var listStyle: _ListStyleKind { get { self[ListStyleKey.self] } set { self[ListStyleKey.self] = newValue } }
    var listRowSpacing: CGFloat? { get { self[ListRowSpacingKey.self] } set { self[ListRowSpacingKey.self] = newValue } }
    var isInList: Bool { get { self[InListKey.self] } set { self[InListKey.self] = newValue } }
}
public enum Visibility: Hashable, CaseIterable, Sendable { case automatic, visible, hidden }
extension View {
    nonisolated public func listRowInsets(_ insets: EdgeInsets?) -> some View { trait { $0.list.insets = insets; $0.list.insetEdges = [:] } }
    /// Changes some edges and leaves the others as they are. `nil` is the list's own inset.
    nonisolated public func listRowInsets(_ edges: Edge.Set = .all, _ length: CGFloat?) -> some View {
        trait { traits in for edge in Edge.allCases where edges.contains(Edge.Set(edge)) { traits.list.insetEdges[edge] = length } }
    }
    nonisolated public func listRowBackground<V: View>(_ view: V?) -> some View { trait { $0.list.background = view.map { AnyView($0) } } }
    nonisolated public func listRowSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View { trait {
        if edges.contains(.bottom) { $0.list.hidesSeparator = visibility == .hidden }
        if edges.contains(.top) { $0.list.hidesTopSeparator = visibility == .hidden }
    } }
    /// The color of the lines below and above the row.
    nonisolated public func listRowSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View { trait { if edges.contains(.bottom) { $0.list.separatorTint = color }; if edges.contains(.top) { $0.list.topTint = color } } }
    nonisolated public func listSectionSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View { trait {
        if edges.contains(.top) { $0.list.hidesSectionTop = visibility == .hidden }
        if edges.contains(.bottom) { $0.list.hidesSectionBottom = visibility == .hidden }
    } }
    nonisolated public func listSectionSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View { trait { if edges.contains(.bottom) { $0.list.sectionTint = color }; if edges.contains(.top) { $0.list.sectionTopTint = color } } }
    /// Room around a section with its header and footer, in the place of the list's own.
    nonisolated public func listSectionMargins(_ edges: Edge.Set = .all, _ length: CGFloat?) -> some View {
        trait { for edge in Edge.allCases where edges.contains(Edge.Set(edge)) { if $0.list.sectionMargins[edge] == nil { $0.list.sectionMargins[edge] = length } } }
    }
    /// Room between rows. In lists with rounded sections, every row then is a card of its own.
    nonisolated public func listRowSpacing(_ spacing: CGFloat?) -> some View { environment(\.listRowSpacing, spacing) }
    /// While editing, the row can't be picked, and choosing it does nothing.
    nonisolated public func selectionDisabled(_ isDisabled: Bool = true) -> some View { trait { $0.list.isNotSelectable = isDisabled } }
}

struct ListSectionLabel<Content: View>: View {
    let content: Content, isHeader: Bool
    @Environment(\.listStyle) private var style
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.headerProminence) private var prominence
    @Environment(\.columnKind) private var column
    @Environment(\.isWideWindow) private var isWide
    var body: some View {
        if column == .sidebar, usesGlass, style == .automatic || style == .sidebar {
            content.font(.body.weight(isHeader ? .medium : .regular)).containerForeground(Color.secondary)
        } else if column == .sidebar, !usesGlass, style == .automatic || style == .sidebar {
            content.font(.body.weight(isHeader ? .medium : .regular)).containerForeground(Color.secondary)
        } else if isHeader, prominence == .increased {
            content.font(.title3.weight(.semibold)).containerForeground(Color.primary).trait { $0.list.isProminent = true }
        } else if usesGlass, isHeader {
            content.font(.headline).containerForeground(Color.secondary)
        } else if style == .plain {
            // A plain footer looks like a row.
            if !isHeader { content.font(.body).containerForeground(Color.primary) } else { content.font(.subheadline.weight(.semibold)).containerForeground(Color.secondary) }
        } else {
            content.font(isHeader ? .footnote : .footnote.leading(.tight)).containerForeground(Color.secondary).textCase(isHeader ? .uppercase : nil)
        }
    }
}
public struct List<SelectionValue: Hashable, Content: View>: View {
    let content: Content
    var selection: ListSelection?
    @Environment(\.editMode) private var editMode
    @Environment(\.splitColumn) private var column
    @Environment(\.hidesScrollBackground) private var isBare
    @State private var starts = ScrollPlaces()
    @State private var stuck = StuckHeaders()
    @State private var isBelowOther = false
    /// How far a list on iOS 18 is narrower than a screen: 1 when its rows are at most 320 points wide, 2 when it is itself.
    @State private var narrow = 0
    /// An empty list is white, as measured with the page `unavailable` of test-apps/29-used-swiftui.
    @State private var hasNoRows = false
    /// What the app animates with, while the rows move in their own way.
    @State private var outer = OuterAnimation()
    @Environment(\.listStyle) private var style
    @Environment(\.titleCollapse) private var title
    @Environment(\.hasSmallTitles) private var hasSmallTitles
    @Environment(\.usesGlass) private var usesGlass
    public init(selection: Binding<SelectionValue?>?, @ViewBuilder content: () -> Content) { (self.content, self.selection) = (content(), selection.map { ListSelection(single: $0) }) }
    public init(selection: Binding<Set<SelectionValue>>?, @ViewBuilder content: () -> Content) { (self.content, self.selection) = (content(), selection.map { ListSelection(set: $0) }) }
    @Environment(\.listSectionSpacing) private var spacing
    @Environment(\.listRowSpacing) private var rowSpacing
    @Environment(\.columnKind) private var columnKind
    @Environment(\.columnFloats) private var columnFloats
    @Environment(\.isFirstOfThree) private var isFirstOfThree
    @Environment(\.isOnPanel) private var isInInspector
    @Environment(\.sheetFloat) private var sheetFloat
    @Environment(\.scrollMargins) private var margins
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    private var isRegular: Bool { hasWindowButtons || isWide && sizeClass == .regular }
    @Environment(\.isLoneColumn) private var isLoneColumn
    private var isOnPanel: Bool { isInInspector || isLoneColumn && usesGlass || isWide && sheetFloat == 1 }
    private struct Group: Identifiable { let id: Int; var headers: [ChildView] = [], rows: [ChildView] = [], footers: [ChildView] = []
        private var traits: ListTraits? { (rows.first ?? headers.first ?? footers.first)?.traits.list }
        var indexLabel: Text? { traits?.indexLabel }
        var spacing: CGFloat? { traits?.sectionSpacing }
    }
    private static func groups(_ children: [ChildView]) -> [Group] {
        var result: [Group] = []
        for child in children {
            let section = child.section, id = section?.id ?? 0
            if result.last?.id != id { result.append(Group(id: id)) }
            switch section?.role ?? .row {
            case .header: result[result.count - 1].headers.append(child)
            case .row: result[result.count - 1].rows.append(child)
            case .footer: result[result.count - 1].footers.append(child)
            }
        }
        return result
    }
    /// Between two sections there is the margin of the one above, whose place a footer takes, and that of the one below.
    private func gap(above group: Group, in groups: [Group], top: CGFloat) -> CGFloat {
        let hasHeader = !group.headers.isEmpty, margin: CGFloat = 17 + 2 / 3
        guard let index = groups.firstIndex(where: { $0.id == group.id }), index > 0 else { return top > 0 && !hasHeader ? 15 : 0 }
        let above = groups[index - 1].spacing ?? spacing, below = group.spacing ?? spacing
        if above != nil || below != nil {
            // Measured with the page `sections` of test-apps/29-used-swiftui: each section has half of its spacing on each side. A footer
            // leaves all of it to the section below. On iOS 18.0 a section without a spacing of its own has none to add.
            let spacing = switch (above, below) {
            case (_, let below?) where !groups[index - 1].footers.isEmpty: below
            case (let above?, let below?): (above + below) / 2
            default: usesGlass ? (above ?? 2 * margin) / 2 + (below ?? 2 * margin) / 2 : above ?? below ?? 0
            }
            return hasHeader ? max(spacing - 17, 0) : spacing
        }
        return (hasHeader ? 0 : margin) + (groups[index - 1].footers.isEmpty ? margin : 0)
    }
    public var body: some View {
        let selection = selection, isEditing = editMode?.wrappedValue.isEditing == true
        // In the first column of a split view on an iPad, rows have no card, and the chosen one is on a box. The second column's rows have lines too.
        let isSidebar = columnKind == .sidebar && (style == .automatic || style == .sidebar), isMiddle = columnKind == .content && style == .automatic
        let isPlain = style == .plain || isMiddle, isInset = !isPlain && style != .grouped && !isSidebar
        let edge: CGFloat = usesGlass && isSidebar ? 16 : usesGlass || !isWide ? (isInset && narrow > 0 ? 16 : 20) : isSidebar ? 8 : 16, look = RowLook(margin: edge, isBare: isSidebar || isMiddle, isMiddle: isMiddle, floats: columnFloats)
        // On iOS 18.0 a list that is below another view starts as it does without a bar.
        let isAway = isBelowOther && !usesGlass
        let top: CGFloat = isPlain || hasSmallTitles || title?.hasNoListMargin.get() == true || !isAway && title?.isLarge.get() == true && !(usesGlass && title?.isSearching.get() == true) ? 0 : 20
        let hasBar = !isAway && (title.map { !$0.hasNoBar.get() } ?? (isWide && !usesGlass)), hasCards = isInset && (rowSpacing ?? 0) > 0, radius: CGFloat = usesGlass ? 26 : 10
        // Above and below, the app's margins come on top of the list's own. At the sides they take their place (from memory).
        let around = EdgeInsets(top: margins.top, leading: isPlain ? margins.leading : 0, bottom: margins.bottom, trailing: isPlain ? margins.trailing : 0)
        ScrollContainer(margins: around, isBelowOther: usesGlass || isPlain ? nil : $isBelowOther, axes: .vertical, content: ChildrenReader(content.environment(\.scrollMargins, EdgeInsets()).environment(\.sidebarChosen, isSidebar && !(usesGlass && isFirstOfThree) ? selection?.chosen : nil).environment(\.isInList, true).environment(\.appearsWhenDrawn, true)) { children in
            let groups = Self.groups(children), side: CGFloat = usesGlass && isRegular ? 20 : usesGlass || isWide || narrow > 1 ? 16 : 20
            // On iOS 27.2 a footer at the end has no margin below it.
            let endsLow = usesGlass && groups.last?.footers.isEmpty == false
            let extents = SectionExtent.chain(groups.map { ($0.id, !$0.headers.isEmpty) }, stuck)
            VStack(alignment: .leading, spacing: 0) {
                // A list without rows is as wide as any other, so that it can be found and pulled down.
                if groups.isEmpty { Color.clear.frame(height: 0).onMount { hasNoRows = true } onRemoval: { hasNoRows = false } }
                ForEach(groups) { group in
                    let places = Dictionary(group.rows.enumerated().map { ($1.id, $0) }, uniquingKeysWith: { first, _ in first })
                    let extent = extents[group.id] ?? SectionExtent(), isFirst = group.id == groups.first?.id
                    let margins = (group.rows.first ?? group.headers.first ?? group.footers.first)?.traits.list.sectionMargins ?? [:], own = isInset ? side : 0
                    // A section without margins at its sides looks like one of a plain list.
                    let reachesEdges = isInset && margins[.leading] == 0 && margins[.trailing] == 0
                    let last = groups.firstIndex { $0.id == group.id }.flatMap { $0 > 0 ? groups[$0 - 1] : nil }.flatMap { $0.rows.first ?? $0.headers.first ?? $0.footers.first }?.traits.list.sectionMargins[.bottom]
                    let sides = EdgeInsets(top: 0, leading: margins[.leading].map { $0 - own } ?? 0, bottom: 0, trailing: margins[.trailing].map { $0 - own } ?? 0)
                    if !isPlain, !isSidebar, margins[.top] != nil || last != nil {
                        // Between sections there is the margin of the one above, and that of the one below, which is 0 when it has a header.
                        Color.clear.frame(height: (isFirst ? 0 : last ?? 17 + 2 / 3) + (margins[.top] ?? (group.headers.isEmpty ? 17 + 2 / 3 : 0)))
                    } else if let top = margins[.top] { Color.clear.frame(height: top) } else if isSidebar {
                        if group.headers.isEmpty { Color.clear.frame(height: isFirst ? 0 : spacing ?? (usesGlass ? 10 : 20)) }
                    } else if isPlain {
                        if !group.headers.isEmpty { Color.clear.frame(height: isFirst && usesGlass && (title?.startsAtHeader == true || isWide) ? 0 : 22) }
                    } else {
                        Color.clear.frame(height: gap(above: group, in: groups, top: top))
                    }
                    if group.indexLabel != nil { SectionStart(group: group.id, places: starts) }
                    if isSidebar {
                        ForEach(group.headers) { $0.frame(maxWidth: .infinity, alignment: .leading).padding(EdgeInsets(top: isFirst ? 11.75 : usesGlass ? 21.75 : 22.25, leading: edge, bottom: 11.75, trailing: edge)) }
                    } else if isPlain { ForEach(group.headers) { PlainHeader(header: $0, extent: extent) }.zIndex(extent.level) } else {
                        ForEach(group.headers) { $0.padding(usesGlass ? EdgeInsets(top: 10, leading: 20, bottom: 10, trailing: 20).reachingEdges(reachesEdges) : $0.traits.list.isProminent ? EdgeInsets(top: 8, leading: edge, bottom: 11, trailing: edge) : EdgeInsets(top: 17, leading: edge, bottom: 6, trailing: edge)).padding(sides) }
                    }
                    LayoutView(layout: VStackLayout(spacing: rowSpacing ?? 0), content:
                        ForEach(group.rows) { [places] row in ListRow(row: row, below: places[row.id].flatMap { $0 + 1 < group.rows.count ? group.rows[$0 + 1].traits.list : nil }, hasSeparator: !hasCards && !isSidebar && (isPlain || reachesEdges ? row.id != group.rows.last?.id || !row.traits.list.hidesSectionBottom : row.id != group.rows.last?.id), endsSection: row.id == group.rows.last?.id, cardRadius: hasCards ? radius : nil, startsList: (reachesEdges || isPlain && !isMiddle && isFirst && group.headers.isEmpty) && row.id == group.rows.first?.id, reachesEdges: reachesEdges, isInset: isInset, isPlain: isPlain, selection: selection, isEditing: isEditing, look: look, outer: outer) }.environment(\.appearsWhenDrawn, true), isLazy: true)
                    .clipShape(RowsShape(radius: isInset && !hasCards && !reachesEdges ? radius : nil, beyond: look.isBare ? 30 : 0))
                    .padding(sides)
                    .modifyItems { SectionExtentItem($0, id: $1, env: $2, extent: extent, startsSection: true) }
                    ForEach(group.footers) { $0.frame(maxWidth: isPlain ? .infinity : nil, alignment: .leading).padding(isPlain && usesGlass ? EdgeInsets(top: 15.75, leading: isRegular ? 20 : 16, bottom: 15.75, trailing: 16) : isPlain ? EdgeInsets(top: 12, leading: edge, bottom: 12, trailing: edge) : EdgeInsets(top: usesGlass ? 8 : 6, leading: edge, bottom: usesGlass ? 6 : 12, trailing: edge).reachingEdges(reachesEdges))
                        .overlay(alignment: .bottom) { if isPlain, usesGlass { Color.adaptive(0x000000, 0x545458, 0.09, 0.5).frame(maxWidth: .infinity).frame(height: 1).padding(.horizontal, isRegular ? 20 : 16) } else if isPlain, !isWide { Color.separator.frame(maxWidth: .infinity).frame(height: 1 / 3).padding(.leading, edge) } }.padding(sides) }
                    if let bottom = margins[.bottom], bottom > 0, isPlain || group.id == groups.last?.id { Color.clear.frame(height: bottom) }
                }
            }
            .preference(key: SectionIndexKey.self, value: groups.compactMap { group in group.indexLabel.map { SectionIndexEntry(group: group.id, label: $0) } })
            .padding(EdgeInsets(top: isSidebar || (!hasBar || usesGlass && !isWide) && groups.first?.headers.isEmpty == false ? 0 : top, leading: isInset ? (margins.leading > 0 ? margins.leading : side) : isSidebar ? 16 : isMiddle ? 8 : 0, bottom: isPlain || endsLow ? 0 : 20, trailing: isInset ? (margins.trailing > 0 ? margins.trailing : side) : isSidebar ? 16 : isMiddle ? 8 : 0))
            .padding(around)
            .modifier(RowPace(outer: outer))
        })
        .modifier(SectionIndexModifier(places: starts))
        .environment(\.isOnPanel, isOnPanel)
        .environment(\.isGroupedPage, !isPlain && !isSidebar)
        // Without a size of its own, so that a popover goes by the size that the app gives it.
        .frame(idealHeight: isWide ? 10 : nil).frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(isBare || look.isBare && (columnFloats || usesGlass && isSidebar) || isOnPanel ? Color.clear : isPlain || hasNoRows ? Color.systemBackground : Color.groupedBackground)
        .transformPreference(BarKey.self) { $0.isGrouped = !isPlain && !hasNoRows }
        .onGeometryChange(for: Int.self) { [isNever = usesGlass || isWide] in isNever || $0.size.width > 360 ? 0 : $0.size.width > 320 ? 1 : 2 } action: { narrow = $0 }
        .testDetails(.init(type: "collectionView"))
        .modifier(SplitSelection(selection: selection, column: isEditing ? nil : column))
    }
}
/// Where a section's rows end in the window. Set while placing them, before the header is placed.
final class SectionExtent {
    nonisolated(unsafe) var top = -CGFloat.infinity, bottom = CGFloat.infinity
    /// For asking the lazy container around the header.
    let section: Int?
    /// The next section that has a header, and whether none before this one has.
    nonisolated(unsafe) var next: SectionExtent?, isFirst = false
    /// Earlier headers are above later ones, because the bar behind a later one reaches up to the top of the screen.
    nonisolated(unsafe) var level = 1.0, stuck: StuckHeaders?, id = 0
    nonisolated init(section: Int? = nil) { self.section = section }
    nonisolated static func chain(_ sections: [(id: Int, hasHeader: Bool)], _ stuck: StuckHeaders) -> [Int: SectionExtent] {
        var result: [Int: SectionExtent] = [:], last: SectionExtent?
        for section in sections {
            let extent = SectionExtent()
            (extent.stuck, extent.id, extent.level) = (stuck, section.id, 2 - Double(result.count) / Double(sections.count))
            result[section.id] = extent
            guard section.hasHeader else { continue }
            if let last { last.next = extent } else { extent.isFirst = true }
            last = extent
        }
        return result
    }
}
/// The headers that stuck at the top, until they are back in their places. Once pushed away, iOS 27 goes on showing them over the bar,
/// but not those that a jump went past.
final class StuckHeaders {
    nonisolated(unsafe) var sections: Set<Int> = []
    nonisolated init() {}
}
final class SectionExtentItem: UnaryItem {
    let extent: SectionExtent, startsSection: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, extent: SectionExtent, startsSection: Bool = false) { (self.extent, self.startsSection) = (extent, startsSection); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        extent.bottom = context.origin.y + rect.maxY
        if startsSection { extent.top = context.origin.y + rect.minY }
        return super.render(in: rect, p, context)
    }
}
/// The header of a plain section, which stays at the top while its rows scroll by.
private struct PlainHeader: View {
    let header: ChildView, extent: SectionExtent
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    var body: some View {
        header.padding(usesGlass ? EdgeInsets(top: 10, leading: hasWindowButtons || isWide && sizeClass == .regular ? 20 : 16, bottom: 10, trailing: 16) : EdgeInsets(top: header.traits.list.isProminent ? 8 : 4, leading: isWide ? 16 : 20, bottom: header.traits.list.isProminent ? 11 : 4, trailing: isWide ? 16 : 20)).frame(maxWidth: .infinity, alignment: .leading)
            .modifyItems { PinnedItem($0, id: $1, env: $2, extent: extent, hasBar: true) }
            .transformPreference(BarKey.self) { $0.hasPinnedHeaders = true }
    }
}
final class PinnedItem: UnaryItem {
    let extent: SectionExtent, hasBar: Bool, bar: Paint, separator: Paint, pixel: CGFloat, usesGlass: Bool, margin: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, extent: SectionExtent, hasBar: Bool) {
        (self.extent, self.hasBar) = (extent, hasBar)
        usesGlass = env.usesGlass
        margin = env.isWideWindow ? 16 : 20
        (bar, separator, pixel) = (usesGlass ? Material.scrollEdge(in: env) : Material.bar.paint(in: env), .color((usesGlass ? Color.primary.opacity(0.1) : Color.separator).resolve(in: env)), 1 / env.displayScale)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var frame = rect
        if traits.section?.role == .footer {
            // A footer waits at the bottom while its rows come in, and never lies over the header.
            if let end = context.scrollBottom {
                let top = extent.section.flatMap { context.sectionStart?($0) } ?? extent.top
                frame.origin.y = min(rect.minY, max(end - context.origin.y - rect.height, top - context.origin.y))
            }
        } else if let top = context.scrollTop {
            let bottom = extent.section.flatMap { context.sectionEnd?($0) } ?? extent.bottom
            frame.origin.y = max(rect.minY, min(top - context.origin.y, bottom - context.origin.y - rect.height))
        }
        var node = RenderNode(id: id, frame: frame)
        node.children = base.render(in: node.bounds, p, context.moved(by: frame.origin))
        func fill(_ id: Int, _ area: CGRect, _ paint: Paint) -> RenderNode { RenderNode(id: id, frame: area, content: .shape(Path(CGRect(origin: .zero, size: area.size)), paint, ShapeDrawing())) }
        if !hasBar { return [node] }
        let whole = context.extended(rect, edges: .horizontal), left = whole.minX - rect.minX
        if usesGlass, let top = context.scrollTop {
            // On iOS 27 the header and the bar above share one blur, which stays put when the next header pushes this one away, and
            // is only the bar's when no header sticks. The last section that has begun draws it.
            let rest = context.origin.y + rect.minY, next = extent.next.map { $0.top - rect.height } ?? .infinity
            let isPushedOut = context.origin.y + frame.maxY <= top + 0.01, sticks = frame.minY > rect.minY + 0.01 && !isPushedOut
            if sticks { extent.stuck?.sections.insert(extent.id) } else if !isPushedOut { extent.stuck?.sections.remove(extent.id) }
            if isPushedOut, extent.stuck?.sections.contains(extent.id) != true { node.children = [] }
            let hasMoved = (context.viewport?.position.y ?? 0) > 0.01  // a list that rests shows nothing behind its bar
            if rest <= top + 0.01 ? next > top + 0.01 && (hasMoved || !extent.isFirst) : extent.isFirst && hasMoved {
                let start = -context.origin.y - frame.minY, end = start + top + (sticks ? rect.height : 0)
                node.children.insert(fill(-id, CGRect(x: left, y: start, width: whole.width, height: end - start), bar), at: 0)
                node.children.insert(fill(-id - 1, CGRect(x: left, y: end - pixel, width: whole.width, height: pixel), separator), at: 1)
            }
        } else if frame.minY > rect.minY {
            node.children.insert(fill(-id, CGRect(x: left, y: 0, width: whole.width, height: rect.height), bar), at: 0)
        } else {
            node.children.append(fill(-id, CGRect(x: isRightToLeft ? left : margin, y: rect.height - pixel, width: (isRightToLeft ? rect.width - left : whole.width + left) - margin, height: pixel), separator))
        }
        return [node]
    }
}
/// The rows of a section. Those without margins may reach the edges of a phone that is held sideways.
private struct RowsShape: Shape {
    let radius: CGFloat?
    /// How far a chosen row's shadow may reach.
    var beyond: CGFloat = 0
    func path(in rect: CGRect) -> Path { radius.map { RoundedRectangle(cornerRadius: $0).path(in: rect) } ?? Path(rect.insetBy(dx: -100, dy: -beyond)) }
}
/// How rows look, apart from the list's style.
private struct RowLook { let margin: CGFloat; /** In a column of a split view, without a background of their own. */ let isBare: Bool, isMiddle: Bool, floats: Bool }
extension EdgeInsets {
    /// Text keeps 16 points from the edge of the screen.
    fileprivate func reachingEdges(_ reaches: Bool) -> EdgeInsets { reaches ? EdgeInsets(top: top, leading: 16, bottom: bottom, trailing: 16) : self }
}
/// Up to iOS 18, content that takes all it is offered, such as a bar of color beside the text, leaves only 4 points of the row's height
/// free above and below, though the row gets its height from the wider insets.
private final class RowRoomItem: UnaryItem {
    let reach: CGFloat
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, reach: CGFloat) { self.reach = reach; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        guard p.height == nil else { return super.render(in: rect, p, context) }
        let room = ProposedViewSize(width: p.width, height: rect.height + reach), size = base.size(room)
        return base.render(in: CGRect(x: rect.minX, y: rect.midY - size.height / 2, width: rect.width, height: size.height), room, context)
    }
}
/// Rows come, go and move at the list's own pace when a change is animated.
private struct RowPace: ViewModifier {
    let outer: OuterAnimation
    @Environment(\.usesGlass) private var usesGlass
    func body(content: Content) -> some View {
        ScopedAnimationView(content: content, scope: .transform { [outer, usesGlass] in outer.value = $0; return $0.map { _ in .rows(onGlass: usesGlass) } })
    }
}
/// The number that a row is drawn under.
@MainActor private final class RowPlace { var id = 0 }
private struct ListRow: View {
    let row: ChildView, /* The next row's wishes for the line between the two. */ below: ListTraits?, hasSeparator: Bool, endsSection: Bool, cardRadius: CGFloat?, startsList: Bool, reachesEdges: Bool, isInset: Bool, isPlain: Bool, selection: ListSelection?, isEditing: Bool, look: RowLook, outer: OuterAnimation
    @Environment(\.editing) private var editing
    @State private var swipe = RowSwipe()
    @State private var place = RowPlace()
    @Environment(\.layoutDirection) private var direction
    private var aside: RowSwiping { RowSwiping(swipe: $swipe, traits: row.traits, direction: direction) }
    private var choose: (@MainActor () -> Void)? {
        guard let selection, let tag = row.traits.tag, !row.traits.list.isNotSelectable else { return nil }
        if !isEditing, let open = menu?.open { return { if !open(tag), !selection.isMultiple { selection.toggle(tag) } } }
        if selection.isMultiple, !isEditing {
            guard column?.isStacked == true else { return nil }
            return { if !selection.chosen.isEmpty { selection.clear() }; selection.toggle(tag) }
        }
        return { selection.toggle(tag) }
    }
    @Environment(\.selectionMenu) private var menu
    @Environment(\.splitColumn) private var column
    @Environment(\.defaultMinListRowHeight) private var minimumHeight
    @Environment(\.usesGlass) private var usesGlass
    /// What editing adds comes from beside the row together with the row's own content, fading as far as it has moved. Measured on iOS 18.0.
    private func slidesIn(from x: CGFloat) -> AnyTransition { .offset(x: direction == .rightToLeft ? -x : x).combined(with: .opacity) }
    @ViewBuilder private func content(picks: Bool, deletes: Bool, isChosen: Bool) -> some View {
        HStack(spacing: 16) {
            if picks {
                Image(systemName: isChosen ? "checkmark.circle.fill" : "circle").font(.system(size: 22)).foregroundStyle(isChosen ? AnyShapeStyle(TintShapeStyle()) : AnyShapeStyle(Color.tertiary)).frame(width: 24).accessibilityHidden(true).transition(slidesIn(from: -41.3))
            } else if deletes {
                Image(systemName: "minus.circle.fill").font(.system(size: 22)).foregroundStyle(Color.red).background { Circle().fill(Color.white).padding(4) }.padding(.vertical, -4).accessibilityLabel("remove").accessibilityIdentifier("minus.circle.fill").onTapGesture { aside.open(place.id, editing?.host) }.frame(width: 24).transition(slidesIn(from: -41.3))
            }
            // What is too wide doesn't make the list wider, and sticks out on both sides.
            ScopedAnimationView(content: SelectionMenuRow(row: row, tag: isEditing ? nil : row.traits.tag, chosen: selection?.chosen), scope: .transform { [outer] _ in outer.value }).geometryGroup().frame(maxWidth: .infinity, alignment: .leading).frame(minWidth: 0, maxWidth: .infinity)
            if let badge = row.traits.list.badge, !row.traits.list.showsBadge { badge }
            if isEditing, row.traits.rowDrop?.move != nil {
                Image(systemName: "line.3.horizontal").font(.system(size: 20)).foregroundStyle(Color.tertiary)
                    // As large for fingers and in the accessibility tree as on iOS, without taking that room from the row.
                    .frame(width: 27, height: 44).contentShape(Rectangle()).interactive { $0.liftsAtOnce = true }.accessible { $0.element = .ignoreChildren; $0.role = "button"; $0.fieldMargins = EdgeInsets(); $0.label = "Reorder" }.padding(EdgeInsets(top: -11, leading: -3, bottom: -11, trailing: -1.5)).transition(slidesIn(from: 55))
            }
        }
    }
    @Environment(\.isFirstOfThree) private var isFirstOfThree
    @Environment(\.isOnPanel) private var isOnPanel
    @Environment(\.isWideWindow) private var isWide
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(\.hasWindowButtons) private var hasWindowButtons
    private var isRegular: Bool { hasWindowButtons || isWide && sizeClass == .regular }
    @ViewBuilder private var chosenBox: some View { if usesGlass, !look.isMiddle { RoundedRectangle(cornerRadius: 22).fill(isFirstOfThree ? AnyShapeStyle(Color.primary.opacity(0.087)) : AnyShapeStyle(TintShapeStyle())) } else if usesGlass { Color.selectedRow } else { ChosenRowBox(fill: look.floats ? .adaptive(0xFFFFFF, 0xFFFFFF, 0.2, 0.1) : .groupedCell) } }
    var body: some View {
        let traits = row.traits
        var insets = traits.list.insets ?? (usesGlass ? EdgeInsets(top: look.isMiddle ? 11 : 15, leading: isPlain && !isRegular || look.isBare || look.isMiddle ? 16 : 20, bottom: look.isMiddle ? 11 : 15, trailing: look.isMiddle || look.isBare ? 16 : isPlain && !isRegular ? 16 : 20) : EdgeInsets(top: 11, leading: look.margin, bottom: 11, trailing: look.margin)).reachingEdges(reachesEdges && traits.list.insets == nil)
        let _ = traits.list.insetEdges.forEach { edge, length in
            switch edge { case .top: insets.top = length; case .bottom: insets.bottom = length; case .leading: insets.leading = length; case .trailing: insets.trailing = length }
        }
        let _ = insets.leading += traits.list.indent
        let picks = isEditing && selection?.isMultiple == true && !traits.list.isNotSelectable, deletes = isEditing && !picks && traits.delete != nil
        let isChosen = selection.flatMap { chosen in traits.tag == nil && traits.list.link == nil ? nil : [traits.tag, traits.list.link].contains { $0.map { chosen.chosen.contains($0) } == true } } ?? traits.list.isOpen
        content(picks: picks, deletes: deletes, isChosen: isChosen)
            .padding(insets)
            .frame(minHeight: usesGlass && minimumHeight == 44 ? 52 : minimumHeight)
            .modifyItems { [fills = !usesGlass && traits.list.insets == nil && traits.list.insetEdges.isEmpty && !look.isBare] in fills ? RowRoomItem($0, id: $1, env: $2, reach: insets.top + insets.bottom - 8) : $0 }
            .background { traits.list.background ?? AnyView(look.isBare ? Color.clear : isPlain ? Color.systemBackground : isOnPanel ? Color.primary.opacity(0.065) : Color.groupedCell) }
            .background { if isChosen { if look.isBare { if traits.list.background == nil { chosenBox } } else { Color.selectedRow } } }
            .movedAside(aside)
            .modifyItems { [aside, place] in
                place.id = $1
                let item = RowItem($0, id: $1, env: $2, choose: choose, isEditing: isEditing, delete: aside.actions(.trailing).first.flatMap { $0.allowsFullSwipe ? $0.performFirst : nil }, rowDrop: traits.rowDrop, separatorInset: hasSeparator && !traits.list.hidesSeparator && below?.hidesTopSeparator != true ? insets.leading : nil, separatorEnd: usesGlass && !reachesEdges ? (isPlain && (!isRegular || look.isMiddle) ? 16 : 20) : look.isBare ? 8 : 0, startsList: startsList && !traits.list.hidesTopSeparator && !traits.list.hidesSectionTop)
                (item.cardRadius, item.reachesEdges) = (cardRadius, reachesEdges)
                item.tint(traits.list, below: below, endsSection: endsSection, $2)
                item.shift = aside.shift; item.isChosen = isChosen
                if !isEditing, aside.hasActions { item.swipe = aside.moveAside; item.canMove = aside.canMove }
                return item
            }
            .modifyItems { [item = row.item] in LazyCellItem($0, id: $1, env: $2, source: item) }
    }
}
/// Makes the whole row respond when it holds a button, carries swipe to delete, and draws the
/// separator, which starts where the row's first text does.
private final class RowItem: UnaryItem {
    let delete: (@MainActor () -> Void)?, choose: (@MainActor () -> Void)?, isEditing: Bool, rowDrop: RowDrop?
    /// The first row of a plain list has a line above it too.
    let startsList: Bool
    /// The line above a section that reaches the edges of the screen starts there too.
    var reachesEdges = false
    let separatorInset: CGFloat?, separatorEnd: CGFloat, separatorID: Int, pixel: CGFloat
    var separator: Paint, topSeparator: Paint
    var cardRadius: CGFloat?
    func tint(_ traits: ListTraits, below: ListTraits?, endsSection: Bool, _ env: EnvironmentValues) {
        if let color = below?.topTint ?? traits.separatorTint ?? (endsSection ? traits.sectionTint : nil) { separator = .color(color.resolve(in: env)) }
        if let color = traits.topTint ?? traits.sectionTopTint { topSeparator = .color(color.resolve(in: env)) }
    }
    /// How far the content has moved aside.
    var shift: CGFloat = 0, isChosen = false
    var swipe: (@MainActor (CGFloat, Int, ViewHost) -> DragHandler)?, canMove: @MainActor (CGFloat) -> Bool = { _ in false }
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, choose: (@MainActor () -> Void)?, isEditing: Bool, delete: (@MainActor () -> Void)?, rowDrop: RowDrop?, separatorInset: CGFloat?, separatorEnd: CGFloat, startsList: Bool) {
        self.startsList = startsList
        self.separatorEnd = separatorEnd
        self.rowDrop = rowDrop
        (self.delete, self.choose, self.isEditing) = (delete, choose, isEditing)
        self.separatorInset = separatorInset
        separator = .color(Color.separator.resolve(in: env))
        topSeparator = separator
        separatorID = -id
        pixel = env.usesGlass ? 1 : 1 / env.displayScale
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var node = RenderNode(id: id, frame: rect)
        let menus = RowMenus()
        var inner = context.moved(by: rect.origin)
        inner.rowMenus = menus
        inner.row = CGRect(origin: context.origin + rect.origin, size: rect.size)
        node.children = base.render(in: node.bounds, p, inner)
        node.contentShape = Path(node.bounds)
        for (anchor, isLifted) in menus.found {
            var picture = node
            picture.frame.origin = .zero
            if isLifted { node.opacity = 0 }
            anchor.preview = [picture]
            anchor.frame = CGRect(origin: context.origin + rect.origin, size: rect.size)
            anchor.rowShape = RoundedRectangle(cornerRadius: cardRadius ?? 10).path(in: node.bounds)
        }
        var actions: [Interaction] = []
        func findActions(_ nodes: [RenderNode]) {
            for node in nodes {
                if let role = node.accessibility?.role, role == "tabGroup" || role == "stepper" { continue }
                if let interaction = node.interaction, interaction.fillsRow { actions.append(interaction) }
                findActions(node.children)  // A link can have a button as its label.
            }
        }
        findActions(node.children)
        // A tap anywhere in the row, also on one of them, runs all buttons that have no style of their own. Measured on iOS 18.0 and 27.2.
        if actions.count > 1 {
            let all = actions.filter(\.isEnabled).compactMap { $0.onOwnTap ?? $0.onTap }
            for action in actions { action.onOwnTap = action.onOwnTap ?? action.onTap; action.onTap = { for tap in all { tap() } } }
        }
        let interaction = Interaction(), action = actions.first
        interaction.isEnabled = action?.isEnabled ?? true
        // While editing, a tap picks the row instead of opening it.
        interaction.onTap = action?.onTap
        if let choose, isEditing || action == nil { interaction.onTap = { choose() } }
        if !isEditing { interaction.onDelete = delete }
        if !isEditing, rowDrop?.move == nil { interaction.onLongPress = menus.found.first?.anchor.open }
        if let swipe { interaction.swipe = (swipe(rect.width, id, context.host), { [canMove] side in MainActor.assumeIsolated { canMove(side) } }) }
        if let cardRadius { node.clip = RoundedRectangle(cornerRadius: cardRadius).path(in: node.bounds) } else if shift != 0 { node.clip = Path(node.bounds) }
        if let rowDrop {
            interaction.drop = rowDrop.target
            if let move = rowDrop.move {
                interaction.moveRow = move
                if let gap = context.host.dragSession?.gap, gap.source == rowDrop.source {
                    interaction.rowShift = gap.shift(of: rowDrop.index)
                    node.frame.origin.y += interaction.rowShift
                    // The finger carries it.
                    if gap.old == rowDrop.index { node.opacity = 0 }
                }
                interaction.row = (rowDrop.source, rowDrop.index)
                interaction.lift = { DragPayload(row: (rowDrop.source, rowDrop.index)) }
            }
        }
        node.interaction = interaction
        node.accessibility = AccessibilityProperties(givesFrameToContent: true)
        node.accessibility?.container = .init(type: "cell", selected: isChosen)
        if let separatorInset {
            func firstText(_ nodes: [RenderNode], _ x: CGFloat) -> CGRect? {
                for node in nodes {
                    if node.accessibility?.role == "tabGroup" { continue }
                    if case .text = node.content { return node.frame.offsetBy(dx: x, dy: 0) }
                    // A field's text may stand anywhere in it.
                    if let role = node.accessibility?.role, role == "textField" || role == "secureTextField" { return node.frame.offsetBy(dx: x, dy: 0) }
                    if let found = firstText(node.children, x + node.frame.minX) { return found }
                }
                return nil
            }
            let text = firstText(node.children, -shift)
            let start = explicitGuide(HorizontalAlignment.listRowSeparatorLeading.key, p) ?? text.map { isRightToLeft ? rect.width - $0.maxX : $0.minX } ?? separatorInset
            // In a list without margins, lines go on to the edge of the screen.
            let whole = context.extended(rect, edges: .horizontal), beyond = separatorEnd > 0 ? 0 : isRightToLeft ? rect.minX - whole.minX : whole.maxX - rect.maxX
            let end = explicitGuide(HorizontalAlignment.listRowSeparatorTrailing.key, p) ?? rect.width - separatorEnd + beyond, width = max(0, end - start)
            let line = CGRect(x: isRightToLeft ? rect.width - end : start, y: rect.height - pixel, width: width, height: pixel)
            node.children.append(RenderNode(id: separatorID, frame: line, content: .shape(Path(CGRect(origin: .zero, size: line.size)), separator, ShapeDrawing())))
            if startsList {
                let top = reachesEdges ? CGRect(x: 0, y: 0, width: rect.width, height: pixel) : line.offsetBy(dx: 0, dy: (pixel < 1 ? -pixel : 0) - line.minY)
                node.children.append(RenderNode(id: separatorID - (1 << 41), frame: top, content: .shape(Path(CGRect(origin: .zero, size: top.size)), topSeparator, ShapeDrawing())))
            }
        }
        return [node]
    }
}
extension List {
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, Data.Element.ID, Row>, Data.Element: Identifiable { self.init(selection: selection) { ForEach(data, content: rowContent) } }
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, Data.Element.ID, Row>, Data.Element: Identifiable { self.init(selection: selection) { ForEach(data, content: rowContent) } }
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, ID, Row> { self.init(selection: selection) { ForEach(data, id: id, content: rowContent) } }
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, ID, Row> { self.init(selection: selection) { ForEach(data, id: id, content: rowContent) } }
}
extension List {
    public init<Row: View>(_ data: Range<Int>, selection: Binding<SelectionValue?>?, @ViewBuilder rowContent: @escaping (Int) -> Row) where Content == ForEach<Range<Int>, Int, Row> { self.init(selection: selection) { ForEach(data, content: rowContent) } }
    public init<Row: View>(_ data: Range<Int>, selection: Binding<Set<SelectionValue>>?, @ViewBuilder rowContent: @escaping (Int) -> Row) where Content == ForEach<Range<Int>, Int, Row> { self.init(selection: selection) { ForEach(data, content: rowContent) } }
}
extension List where SelectionValue == Never {
    public init<Row: View>(_ data: Range<Int>, @ViewBuilder rowContent: @escaping (Int) -> Row) where Content == ForEach<Range<Int>, Int, Row> { content = ForEach(data, content: rowContent) }
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, Data.Element.ID, Row>, Data.Element: Identifiable { content = ForEach(data, content: rowContent) }
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Content == ForEach<Data, ID, Row> { content = ForEach(data, id: id, content: rowContent) }
}

private struct ListItemTintKey: EnvironmentKey { static var defaultValue: AnyShapeStyle? { nil } }
extension EnvironmentValues { var listItemTint: AnyShapeStyle? { get { self[ListItemTintKey.self] } set { self[ListItemTintKey.self] = newValue } } }
public struct ListItemTint: Sendable {
    let style: AnyShapeStyle
    public static func fixed(_ tint: Color) -> Self { Self(style: AnyShapeStyle(tint)) }
    public static func preferred(_ tint: Color) -> Self { Self(style: AnyShapeStyle(tint)) }
    /// Gray on iOS 18.0 and 27.2
    public static let monochrome = Self(style: AnyShapeStyle(Color.secondary))
}
extension View {
    /// The color of the icons of labels in rows.
    nonisolated public func listItemTint(_ tint: ListItemTint?) -> some View { environment(\.listItemTint, tint?.style) }
    nonisolated public func listItemTint(_ tint: Color?) -> some View { environment(\.listItemTint, tint.map { AnyShapeStyle($0) }) }
}
private extension EdgeInsets {
    mutating func set(_ edge: Edge, _ length: CGFloat) {
        switch edge { case .top: top = length; case .bottom: bottom = length; case .leading: leading = length; case .trailing: trailing = length }
    }
}
