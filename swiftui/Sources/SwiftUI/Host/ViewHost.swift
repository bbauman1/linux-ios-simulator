import Foundation

/// Runs a view tree without a screen. A platform host, such as a UIHostingController, feeds it
/// a size and input, and draws the `RenderNode` tree it returns.
@_spi(Host) @MainActor public final class ViewHost {
    /// Called once when something changed and `render()` should run again.
    public var onNeedsUpdate: (() -> Void)?
    public let textEngine: any TextEngine
    /// Natural size of an asset catalog image, in points.
    public let imageSize: (String) -> CGSize?
    /// Size of a named symbol. Nil falls back to an estimate.
    public let symbolMetrics: (SymbolRequest) -> SymbolMetrics?
    public var hasSymbol: (String) -> Bool
    public var size: CGSize { didSet { if size != oldValue { needsLayout = true; requestUpdate() } } }
    /// The host that is only asked for its content's size and has none itself yet. What views report about their geometry waits in the list.
    public static weak var measured: ViewHost?
    var afterFirstSize: [() -> Void] = []
    /// Parts of the window covered by the status bar, home indicator and similar.
    public var safeAreaInsets: EdgeInsets { didSet { if safeAreaInsets != oldValue { needsLayout = true; requestUpdate() } } }
    /// Values the platform provides, such as the color scheme.
    public private(set) var environment: EnvironmentValues
    /// Set while a new environment goes down to views that are the same as before. The app's closures, such as the rows of a `ForEach`,
    /// don't run again then: a model made in one would start over.
    var passesSameViews = false
    /// Set below a view or a closure of the app that has just run. Below views of ours that were made again, the app's views can still be the same.
    var passesNewAppViews = false
    /// The kinds of nodes that have read an `@Observable` model.
    var readsModels: Set<ObjectIdentifier> = []
    private var knownAsOurs: [ObjectIdentifier: Bool] = [:]
    /// Whether a type hasn't been asked about yet.
    func isNew(_ type: any View.Type) -> Bool { knownAsOurs[ObjectIdentifier(type)] == nil }
    /// Whether a view belongs to SwiftUI itself.
    func isOurs(_ type: any View.Type) -> Bool {
        if let known = knownAsOurs[ObjectIdentifier(type)] { return known }
        let isOurs = _typeName(type).hasPrefix("SwiftUI.")
        knownAsOurs[ObjectIdentifier(type)] = isOurs
        return isOurs
    }
    /// Whether the app wants to see the status bar, and how. Up to date after `render()`.
    private var wantedStatusBar = StatusBarWish()
    private var wantedBar = BarContent()
    /// How often the views have asked something else of the navigation bar around them, and what they ask.
    @_spi(Host) public private(set) var barChanges = 0
    @_spi(Host) public var hostedBar: HostedBar { HostedBar(wantedBar, in: environment) }
    /// Whether scrolled content goes on past the top and the bottom of the safe area. UIKit's bars around the views are solid then.
    @_spi(Host) public internal(set) var contentUnder = (top: false, bottom: false)
    /// On iOS 27.2 the keyboard covers the bar for swiping home.
    public var statusBar: StatusBarWish {
        var bar = wantedStatusBar
        if environment.usesGlass, editing.coveredHeight > 0 { bar.hidesHomeIndicator = true }
        return bar
    }
    /// The animation of the changes since the previous `render()`, if any.
    public private(set) var animation: Animation?

    private var lastNodeID = 0
    private var itemIDs: [ItemKey: Int] = [:]
    private struct ItemKey: Hashable { let node: Int, item: Int }
    private var dirty: [EvaluatingNode] = []
    private var isUpdateRequested = false
    private var needsLayout = true
    private var isRendering = false
    private var afterLayout: [() -> Void] = []
    private var events: [LifecycleEvent] = []
    /// What publishers sent while something else was going on, see `receive`.
    private var received: [(isMounting: Bool, action: () -> Void)] = []
    private var inputDepth = 0
    private var preferenceObservers: [ObjectIdentifier: WeakObserver] = [:]
    private struct WeakObserver { weak var node: Node?; let isEarly: Bool, check: () -> Void }
    private var pendingAnimation: Animation?
    /// Drawings since the last `render()` that came before a change with another animation.
    private var steps: [DrawingStep] = []
    /// Views that change with an animation of their own, and what they draw. A row of views that each start a little later
    /// than the one before would otherwise need a drawing of the whole page for each.
    private var ownAnimations: [Int: Animation?] = [:], ownDrawn: [Int: Animation?] = [:], aroundOwn: Set<Int> = []
    func ownAnimation(of node: Node) -> Animation?? { ownAnimations.isEmpty ? nil : ownAnimations[node.id] }
    /// Whether something was moved without looking at a view since the last layout.
    private var hasMoved = false
    /// Whether a state has changed, or views were placed, since the last step or `render()`.
    private var hasChanged = false, hasLaidOut = false
    private var hasOwnChange = true
    /// Whether the last `render()` only shows changes that go on for good, see `Transaction.isEndless`.
    public private(set) var isOnlyLooping = false
    /// While the actions of views run in the middle of an update, when nothing is being evaluated or placed.
    private var isActing = false
    /// Changes without an animation that answer another change move along with it.
    private var mergesPlainChanges = false
    /// Set by new views with `animation(_:value:)`. What their `onAppear` changes then starts from what they looked like before.
    var hasNewAnimatedViews = false
    private var isFirstChange = false
    /// The animation of the changes that are being applied.
    var currentAnimation: Animation? { pendingAnimation }
    /// Whether views with animatable data of their own run through the values in between. For hosts
    /// that call `advance(to:)` before each frame. Without it they show the final value at once.
    public var playsAnimatedValues = false
    private var playing: [WeakNode] = []
    var isPlayingValues: Bool { !playing.isEmpty }
    func play(_ node: EvaluatingNode) { if !playing.contains(where: { $0.node === node }) { playing.append(WeakNode(node: node)) } }
    func advanceValues(to time: Double) { playing.removeAll { $0.node?.advanceAnimation(to: time) != true } }

    /// How many drawings `render()` has handed out.
    private(set) var drawingCount = 0
    private(set) var tree: RenderNode
    private var root: RootNode!
    private(set) var editing: TextEditing!
    private var drawn = DrawnContent()
    var isMoving: Bool { drawn.isMoving }
    /// Counts layouts, of which one drawing can take several.
    private(set) var layoutCount = 0
    func mayLeaveOut(_ cell: Int) -> Bool { drawn.mayLeaveOut(cell) }
    func drew(_ cell: Int) { drawn.drew(cell) }
    func drew(_ node: any DrawnNode) { if drawn.drew(node) { scheduleAfterLayout { [weak node] in node?.appear() } } }
    /// Whether text fields bring up a keyboard on the screen, as on a device without a hardware keyboard.
    public var showsKeyboard: Bool { get { editing.showsKeyboard } set { editing.showsKeyboard = newValue } }
    public var showsTypingBar: Bool { get { editing.showsTypingBar } set { editing.showsTypingBar = newValue } }
    /// Whether a text field has focus.
    public var isEditingText: Bool { editing.input != nil }
    /// Whether the field that shows this keyboard has a bar of its own there, which takes the place of the app's.
    public var outsideKeyboardHasBar: Bool {
        get { editing.outsideHasBar.current }
        set { if newValue != outsideKeyboardHasBar { editing.outsideHasBar.set(newValue, transaction: .current); editing.update() } }
    }
    /// How much of the window a keyboard outside this host covers, from the bottom. The content makes room, and what
    /// the app puts above the keyboard shows there.
    public var outsideKeyboardHeight: CGFloat {
        get { editing.outsideHeight.current }
        set { if newValue != outsideKeyboardHeight { withAnimation(.keyboard) { editing.outsideHeight.set(newValue, transaction: .current) }; editing.update() } }
    }
    /// What the focused text field asks of such a keyboard, or nil without a focused field.
    public var wantedKeyboard: WantedKeyboard? {
        guard let wanted = editing.input?.traits() else { return nil }
        return WantedKeyboard(kind: wanted.kind, returnKey: wanted.returnKey.title, isSecure: wanted.isSecure, capitalization: wanted.capitalization, isUnderMenu: wanted.usesGlass && !editing.openMenus.isEmpty, isDark: wanted.isDark, needsText: wanted.needsText)
    }
    /// Whether the focused text field holds anything.
    public var focusedFieldHasText: Bool { editing.input != nil && !editing.string.isEmpty }
    /// The window's part under the keyboard and the buttons above it. Empty while there is none.
    public var keyboardFrame: CGRect {
        let height = editing.coveredHeight
        return CGRect(x: 0, y: size.height - height, width: size.width, height: height)
    }
    // Input in progress. See Touches.swift.
    var touch: TouchTracker?
    let fingers = Fingers()
    var pinch: PinchTracker?
    /// Views that appear once the host is in a window.
    private var outOfWindow: [any DrawnNode] = []
    /// The taps so far on gestures that need several and work next to others.
    var sideTaps: [Int: (time: Double, count: Int)] = [:]
    /// What the finger carries. See Dragging.swift.
    var dragSession: Carrying?
    /// Views that are never on the screen but keep their state, such as an app's commands.
    var keptNodes: [Int: Node] = [:]
    /// The list row that has moved aside to show its buttons.
    var openRow: (node: Int, close: () -> Void)?
    /// The focused view, where it isn't a text field.
    var keyFocus: KeyFocus?
    var coasting: Coasting?
    var scrollBars = ScrollBars()
    /// For screenshots after a wait that is played shorter than it is.
    @_spi(Host) public func hideScrollBars() { if scrollBars.isShown { scrollBars = ScrollBars(); layoutAgain() } }
    var matchedFrames = MatchedFrames()
    /// Where the views are that a screen can grow out of, and their corners.
    var zoomSources: [MatchKey: (place: CGRect, radius: CGFloat)] = [:]
    var releasing: (interaction: Interaction, end: Double)?
    var lastTap: (node: Int, time: Double, count: Int)?
    /// A tap that waits for whether another one follows.
    var waitingTap: (until: Double, action: () -> Void)?
    /// Whether something changed that the next `render()` will show.
    public var needsUpdate: Bool { isUpdateRequested }
    /// How often each view type's body ran. For tests.
    var bodyCounts: [ObjectIdentifier: Int] = [:]
    /// Updates that gave up because views kept changing state. For tests.
    public private(set) var unsettledUpdates = 0
    func bodyCount<V: View>(_ type: V.Type) -> Int { bodyCounts[ObjectIdentifier(type)] ?? 0 }

    public init(size: CGSize, safeAreaInsets: EdgeInsets = EdgeInsets(), textEngine: any TextEngine = EstimatedTextEngine(),
                environment: EnvironmentValues = EnvironmentValues(), imageSize: @escaping (String) -> CGSize? = { _ in nil },
                symbolMetrics: @escaping (SymbolRequest) -> SymbolMetrics? = { _ in nil }, hasSymbol: @escaping (String) -> Bool = { _ in false }, rootView: some View) {
        self.imageSize = imageSize
        self.symbolMetrics = symbolMetrics
        self.hasSymbol = hasSymbol
        self.size = size
        self.safeAreaInsets = safeAreaInsets
        self.textEngine = textEngine
        self.environment = environment
        tree = RenderNode(id: 0, frame: CGRect(origin: .zero, size: size))
        editing = TextEditing(self)
        self.environment.editing = editing
        root = RootNode(NodeContext(host: self, parent: nil))
        if OffscreenDrawing.host == nil { OffscreenDrawing.host = self }
        setRootView(rootView)
    }

    public func setRootView(_ view: some View) {
        let content = RootContent(view).observePreference(BarKey.self) { [unowned self] in wantedBar = $0; barChanges += 1 }
        root.show(PresentationRoot(content: content, isWindow: true, isPart: partOfPage).observePreference(PresentationKey.self) { [unowned self] in onPresent?(OutsidePresentations(list: $0)) }
            .observePreference(StatusBarKey.self) { [unowned self] in wantedStatusBar = $0 }, environment)
        needsLayout = true
        requestUpdate()
    }
    private let partOfPage = StateLocation(false)
    /// Whether the views are only a part of the page on the screen. Then `onPresent` gets the sheets, covers and alerts that they open.
    public var isPartOfPage = false { didSet { if isPartOfPage != oldValue { partOfPage.set(isPartOfPage, transaction: .current) } } }
    public var onPresent: ((OutsidePresentations) -> Void)?
    public func updateEnvironment(_ change: (inout EnvironmentValues) -> Void) {
        let old = environment.id
        change(&environment)
        environment.editing = editing  // also when the environment comes from another host
        guard environment.id != old else { return }
        root.updateEnvironment(environment)
        needsLayout = true
        requestUpdate()
    }
    /// Whether the views are in a window. When they leave it, `onDisappear` runs and tasks are cancelled, but the state stays.
    /// Back in a window, `onAppear` runs again and tasks start again.
    public var isInWindow = true {
        didSet {
            guard isInWindow != oldValue else { return }
            if isInWindow {
                let nodes = outOfWindow
                outOfWindow = []
                for node in nodes { node.appear() }
            } else {
                func visit(_ node: Node) {
                    if let node = node.asDrawn, node.leave() { outOfWindow.append(node) }
                    node.children.forEach(visit)
                }
                visit(root)
            }
            requestUpdate()
        }
    }
    func waitForWindow(_ node: any DrawnNode) { if !outOfWindow.contains(where: { $0 === node }) { outOfWindow.append(node) } }
    func stopWaiting(_ node: any DrawnNode) { outOfWindow.removeAll { $0 === node } }
    /// Ends the views' lifetime: runs `onDisappear` and cancels tasks.
    /// Tells the views that the app comes to the front, leaves it or goes to the background. What they do then, such as saving, is done on return.
    public func enter(_ phase: ScenePhase) {
        guard environment.scenePhase != phase else { return }
        updateEnvironment { $0.scenePhase = phase }
        update()
        requestUpdate()
    }
    /// For an app that has just drawn its first screen: the tasks of that screen begin before it is active, as on iOS.
    /// They get there by way of another thread, so this waits for about two frames, or until a finger comes down.
    public func entersActiveNext() {
        isStarting = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.03) { [weak self] in MainActor.assumeIsolated { self?.finishStarting() } }
    }
    private var isStarting = false
    /// Becoming active in the middle of a press would lose it.
    func finishStarting() { if isStarting { isStarting = false; enter(.active) } }
    public func close() {
        root.unmount()
        runAfterLayout()
        runEvents(.disappearance)
    }

    // MARK: Services for nodes

    /// Called before a state changes. Changes with different animations are applied one after the other, so that
    /// in `x = 1; withAnimation { x = 0 }` the view jumps to 1 and moves from there.
    func willChange(_ transaction: Transaction, for nodes: some Sequence<EvaluatingNode>) {
        let new = transaction.disablesAnimations ? nil : transaction.animation
        // A view that has its own animation already, or has such a view around or inside it, changes once more.
        let isSecond = !ownAnimations.isEmpty && !(new == nil && mergesPlainChanges) && nodes.contains { node in
            if aroundOwn.contains(node.id) { return true }
            var node: Node? = node
            while let current = node { if let own = ownAnimations[current.id], own != new { return true }; node = current.parent }
            return false
        }
        guard isSecond || hasChanged || hasLaidOut, isSecond || new != pendingAnimation || isFirstChange, !(new == nil && mergesPlainChanges), !isRendering || isActing, steps.count < 200 else { return }
        let wasRendering = isRendering, wasActing = isActing
        (isRendering, isActing) = (true, false)
        let isApart = !isSecond && !hasLaidOut && !isFirstChange && !hasMoved && (!needsLayout || !ownAnimations.isEmpty) && setApart(before: nodes)
        if !isApart {
            updateDirtyNodes()
            if needsLayout { layout() }
        }
        (isRendering, isActing) = (wasRendering, wasActing)
        if !isApart { steps.append(DrawingStep(tree: finishTree(), animation: pendingAnimation)) }
        (pendingAnimation, hasChanged, hasLaidOut, isFirstChange) = (nil, false, false, false)
        requestUpdate()
    }
    /// Updates the views that have changed, and notes that they have this animation for themselves. Only if that moves nothing around them,
    /// and what changes next is elsewhere.
    private func setApart(before next: some Sequence<EvaluatingNode>) -> Bool {
        let nodes = dirty.filter { $0.isMounted && $0.needsEvaluation }
        for (one, other) in next.lazy.flatMap({ one in nodes.lazy.map { (one, $0) } }) where one.isInside(other) || other.isInside(one) { return false }
        let old = nodes.map(\.knownItems)
        updateDirtyNodes()
        var ids: [Int] = []
        for (node, old) in zip(nodes, old) where node.isMounted {
            guard let old else { return false }
            let items = node.items
            guard items.count == old.count, zip(items, old).allSatisfy({ $0.takesThePlace(of: $1) }), items.allSatisfy({ $0.findDrawnIDs(&ids) }) else { return false }
        }
        for id in ids { ownDrawn[id] = .some(pendingAnimation) }
        for node in nodes where node.isMounted {
            ownAnimations[node.id] = .some(pendingAnimation)
            var next = node.parent
            while let current = next, aroundOwn.insert(current.id).inserted { next = current.parent }
        }
        return true
    }
    /// The drawing with the animations that parts of it have for themselves.
    private func finishTree() -> RenderNode {
        guard !ownAnimations.isEmpty else { return tree }
        var drawing = tree
        drawing.ownAnimations = ownDrawn
        (ownAnimations, ownDrawn, aroundOwn) = ([:], [:], [])
        return drawing
    }
    func nextNodeID() -> Int { lastNodeID += 1; return lastNodeID }
    func itemID(_ node: Int, _ item: Int) -> Int {
        let key = ItemKey(node: node, item: item)
        if let known = itemIDs[key] { return known }
        let id = nextNodeID()
        itemIDs[key] = id
        return id
    }
    func enqueue(_ node: EvaluatingNode) {
        dirty.append(node)
        hasChanged = true
        noteAnimation()
        requestUpdate()
    }
    /// Places everything again without looking at any view: for things that only move.
    func layoutAgain() {
        (needsLayout, hasMoved) = (true, true)
        noteAnimation()
        requestUpdate()
    }
    /// Asks for another layout from inside one, because sizes turned out to be others than assumed.
    func measureAgain() { needsLayout = true }
    private func noteAnimation() {
        if !Transaction.current.isEndless { hasOwnChange = true }
        if let animation = Transaction.current.animation, !Transaction.current.disablesAnimations { pendingAnimation = animation }
    }
    /// Runs `action` once the current update has been laid out.
    func scheduleAfterLayout(_ action: @escaping () -> Void) {
        afterLayout.append(action)
        requestUpdate()
    }
    /// The same for what views want to know about themselves, in the order of Host/LifecycleOrder.swift.
    func schedule(_ kind: LifecycleKind, of node: Node, _ action: @escaping () -> Void) {
        events.append(LifecycleEvent(node: node, id: node.id, kind: kind, action: action))
        requestUpdate()
    }
    /// Runs the action of an `onReceive`. What an action of the app sends arrives once that action has ended, and what comes as a view is
    /// made waits for `onPreferenceChange` (measured with the page `changes` of test-apps/29-used-swiftui).
    func receive(isMounting: Bool, _ action: @escaping () -> Void) {
        guard isMounting || isRendering || inputDepth > 0 else { return action() }
        let transaction = Transaction.current
        received.append((isMounting, { withTransaction(transaction, action) }))
        requestUpdate()
    }
    private func runReceived(ofNewViews: Bool) {
        guard received.contains(where: { ofNewViews || !$0.isMounting }) else { return }
        (isActing, mergesPlainChanges) = (true, true)
        defer { (isActing, mergesPlainChanges) = (false, false) }
        while let index = received.firstIndex(where: { ofNewViews || !$0.isMounting }) { received.remove(at: index).action() }
    }
    /// Around everything that can call an action of the app.
    func beginInput() { inputDepth += 1 }
    func endInput() {
        inputDepth -= 1
        if inputDepth == 0, !received.isEmpty { update() }
    }
    /// Early ones are looked at before `onAppear` and the like, whose animations then don't take in what follows from them.
    func observePreferences(_ node: Node, isEarly: Bool, _ check: @escaping () -> Void) {
        preferenceObservers[ObjectIdentifier(node)] = WeakObserver(node: node, isEarly: isEarly, check: check)
    }
    /// How often what sets a preference has changed, come or gone. Who looks a preference up in a large tree does so again only then.
    private var preferenceVersions: [ObjectIdentifier: Int] = [:], orderVersion = 0
    func preferenceChanged<K: PreferenceKey>(_ key: K.Type) { preferenceVersions[ObjectIdentifier(key), default: 0] += 1 }
    /// Children changed places, which changes how their preferences are combined.
    func orderChanged() { orderVersion += 1 }
    /// Nil when it also depends on something else, such as which screen shows.
    func preferenceVersion<K: PreferenceKey>(_ key: K.Type) -> Int? { key is any ShownScreenKey.Type ? nil : preferenceVersions[ObjectIdentifier(key), default: 0] + orderVersion }
    func stopObservingPreferences(_ node: Node) { preferenceObservers[ObjectIdentifier(node)] = nil }
    private func requestUpdate() {
        guard !isUpdateRequested, !isRendering else { return }
        isUpdateRequested = true
        onNeedsUpdate?()
    }

    // MARK: Update cycle

    /// The size that the root view chooses when it is offered this much. Nil asks for its ideal size.
    public func sizeThatFits(width: CGFloat? = nil, height: CGFloat? = nil) -> CGSize {
        update()
        return root.pageItem()?.size(ProposedViewSize(width: width, height: height)) ?? .zero
    }
    /// Applies pending changes and returns the current drawing. Changes that start an animation
    /// start it at `time`, on the clock of `advance(to:)`.
    @discardableResult
    public func render(at time: Double? = nil) -> RenderNode {
        guard !isRendering else { return tree }
        if OffscreenDrawing.host == nil { OffscreenDrawing.host = self }  // the one before may be gone
        update()
        if !afterFirstSize.isEmpty, size.width > 0 {
            let waiting = afterFirstSize; afterFirstSize = []
            waiting.forEach { $0() }; update()
        }
        if let time { for reference in playing { reference.node?.startAnimation(at: time) } }
        isUpdateRequested = false
        animation = pendingAnimation
        pendingAnimation = nil
        (isOnlyLooping, hasOwnChange) = (!hasOwnChange, false)
        (hasChanged, hasLaidOut) = (false, false)
        drawingCount += 1
        var drawing = finishTree()
        drawing.earlier = steps
        steps = []
        return drawing
    }
    /// Settles the tree after input or before a query. The platform still gets the animation
    /// from its next `render()`.
    @discardableResult
    func update() -> RenderNode {
        guard !isRendering else { return tree }
        isRendering = true
        defer { isRendering = false }
        // Appearing views, onChange and preferences can change state again. The limit stops
        // views that never settle.
        for _ in 0..<32 {
            runReceived(ofNewViews: false)
            updateDirtyNodes()
            if needsLayout { layout() }
            (isActing, mergesPlainChanges) = (true, true)
            for observer in preferenceObservers.values where observer.isEarly && observer.node?.isMounted == true { observer.check() }
            (isActing, mergesPlainChanges) = (false, false)
            if !dirty.isEmpty { continue }
            if !received.isEmpty { runReceived(ofNewViews: true); continue }
            runAfterLayout()
            (isActing, mergesPlainChanges) = (true, true)
            for observer in preferenceObservers.values where observer.node?.isMounted == true { observer.check() }
            (isActing, mergesPlainChanges) = (false, false)
            if dirty.isEmpty, !needsLayout, afterLayout.isEmpty, events.isEmpty, received.isEmpty { return tree }
        }
        let changing = dirty.prefix(4).map { String(describing: Swift.type(of: $0.view ?? EmptyView())).prefix(160) }.joined(separator: "; ")
        print("SwiftUI: the view tree did not settle after 32 updates in one frame." + (changing.isEmpty ? "" : " Still changing: \(changing)"))
        unsettledUpdates += 1
        // Try again in the next frame rather than leave views stale.
        isUpdateRequested = false
        DispatchQueue.main.async { MainActor.assumeIsolated { [weak self] in self?.requestUpdate() } }
        return tree
    }
    private func updateDirtyNodes() {
        while !dirty.isEmpty {
            let nodes = dirty.sorted { $0.depth < $1.depth }
            dirty = []
            for node in nodes where node.isMounted && node.needsEvaluation {
                node.reevaluate()
                (passesSameViews, passesNewAppViews) = (false, false)
                node.invalidateLayout()
                needsLayout = true
            }
        }
    }
    private func layout() {
        (needsLayout, hasMoved) = (false, false)
        layoutCount += 1
        hasLaidOut = true
        contentUnder = (false, false)
        let window = CGRect(origin: .zero, size: size)
        let isRTL = environment.layoutDirection == .rightToLeft
        let safe = CGRect(x: isRTL ? safeAreaInsets.trailing : safeAreaInsets.leading, y: safeAreaInsets.top,
                          width: max(0, size.width - safeAreaInsets.width), height: max(0, size.height - safeAreaInsets.height))
        tree = RenderNode(id: 0, frame: window)
        drawn.begin(pendingAnimation)
        defer { for node in drawn.end() { scheduleAfterLayout { [weak node] in node?.leave() } } }
        guard let item = root.pageItem() else { return }
        let proposal = ProposedViewSize(safe.size), content = item.size(proposal)
        let rect = CGRect(x: safe.midX - content.width / 2, y: safe.midY - content.height / 2, width: content.width, height: content.height)
        var context = RenderContext(host: self, container: window, safeArea: safe)
        if environment.usesGlass { context.containerShape = .screen(size) }
        tree.children = item.render(in: rect, proposal, context) + drawDrag()
    }
    private func runAfterLayout() {
        let actions = afterLayout
        afterLayout = []
        (isActing, mergesPlainChanges) = (true, true)
        defer { (isActing, mergesPlainChanges) = (false, false) }
        for action in actions { action() }
        runEvents(.change)
        mergesPlainChanges = false
        (isFirstChange, hasNewAnimatedViews) = (hasNewAnimatedViews, false)
        runEvents(.appearance)
        isFirstChange = false
        if dirty.isEmpty, !needsLayout { runEvents(.disappearance) }
    }
    private func runEvents(_ kind: LifecycleKind) {
        let now = events.filter { $0.kind == kind }
        guard !now.isEmpty else { return }
        events.removeAll { $0.kind == kind }
        var order = LifecycleOrder()
        for event in order.sort(now) { event.action() }
    }

    // MARK: Input

    func interactions(at point: CGPoint) -> [(interaction: Interaction, unit: CGPoint)] {
        var hits = update().hitTest(point) ?? []
        if let outer = hits.lastIndex(where: \.interaction.mutesInside) {
            hits = hits[..<outer].filter { $0.interaction.onScroll != nil || $0.interaction.text != nil || $0.interaction.onSlide != nil } + hits[outer...]
        }
        return hits.contains { $0.interaction.isHighPriority } ? hits.filter(\.interaction.isHighPriority) + hits.filter { !$0.interaction.isHighPriority } : hits
    }
    /// Sends a tap. Returns false when nothing at the point responds.
    @discardableResult public func tap(at point: CGPoint) -> Bool {
        let all = interactions(at: point), hits = all.filter { !$0.interaction.isSimultaneous }
        let sides = all.map(\.interaction).filter { $0.isSimultaneous && $0.isEnabled && ($0.drag?.minimumDistance == 0 || ($0.onTap != nil && $0.tapCount == 1)) }
        // Gestures that work next to others need the whole touch.
        if !sides.isEmpty {
            let now = ProcessInfo.processInfo.systemUptime
            touchBegan(at: point, time: now); touchEnded(at: point, time: now + 0.05)
            return true
        }
        for (index, (interaction, unit)) in hits.enumerated() {
            if interaction.isEnabled, interaction.onTap != nil, interaction.tapCount > 1 {
                if let single = interaction.fewerTaps.first(where: { $0.count == 1 }) { single.action(); update(); return true }
                if hits[(index + 1)...].contains(where: { $0.interaction.onTap != nil && $0.interaction.tapCount == 1 }) { continue }
            }
            // A drag that starts at once also hears a finger that only touches.
            if interaction.isEnabled, interaction.onTap == nil, interaction.drag?.minimumDistance == 0 {
                let now = ProcessInfo.processInfo.systemUptime
                touchBegan(at: point, time: now); touchEnded(at: point, time: now + 0.05)
                return true
            }
            guard interaction.onTap != nil || interaction.text != nil || interaction.onSlide != nil else { continue }
            editing.closeMenu(touched: [interaction])
            guard interaction.isEnabled else { return true }
            if let text = interaction.text, let place = place(of: interaction) { editing.tap(text, at: CGPoint(x: point.x - place.x, y: point.y - place.y), count: 1) }
            interaction.onPress?(true)
            if let slide = interaction.onSlide { slide(min(max(unit.x, 0), 1)) }
            update()
            beginInput()
            defer { endInput() }
            interaction.onPress?(false)
            interaction.onTap?()
            if interaction.isSwipeButton { openRow = nil }
            editing.isCopiedNew = false
            editing.endCopy()
            update()
            return true
        }
        return false
    }
    @discardableResult public func longPress(at point: CGPoint) -> Bool {
        guard let action = interactions(at: point).lazy.compactMap({ $0.interaction.isEnabled ? $0.interaction.onLongPress : nil }).first else { return tap(at: point) }  // a button held down acts when the finger lifts
        beginInput()
        defer { endInput() }
        action()
        update()
        return true
    }
    /// Performs the full swipe that deletes a list row.
    @discardableResult public func swipeToDelete(at point: CGPoint) -> Bool {
        guard let delete = interactions(at: point).lazy.compactMap({ $0.interaction.onDelete }).first else { return false }
        withAnimation { delete() }
        update()
        return true
    }
    /// Moves a finger. Negative heights scroll towards the end of the content. A flick lets go at
    /// speed: the content travels four fifths as far again, an estimate that fits test app 03.
    @discardableResult public func scroll(at point: CGPoint, by offset: CGSize, isFlick: Bool = false) -> Bool {
        guard let scroll = interactions(at: point).lazy.compactMap({ $0.interaction.onScroll }).first else { return false }
        scroll(isFlick ? CGSize(width: offset.width * 1.79, height: offset.height * 1.79) : offset, isFlick)
        update()
        return true
    }
    /// Types into the focused text field, as a hardware keyboard does. "\n" is the return key and "\u{8}" deletes.
    /// With `capitalizes`, sentences start with a capital.
    @discardableResult public func type(_ string: String, capitalizes: Bool = true) -> Bool { type(string, capitalizes: capitalizes, asksHandlers: true) }
    /// The app's key handlers are asked once per key, so not here if they have been already.
    private func type(_ string: String, capitalizes: Bool, asksHandlers: Bool) -> Bool {
        guard editing.input != nil || keyFocus != nil else { return false }
        for character in string {
            if asksHandlers, press(character, editing.input?.keyHandlers() ?? keyFocus?.handlers ?? []) { update(); continue }
            guard let input = editing.input else { continue }
            let isCapital = capitalizes && editing.shift.current != .off && input.traits().capitalization == .sentences && !input.traits().isSecure
            switch character {
            case "\u{8}": editing.deleteBackward()
            default: editing.insert(isCapital ? character.uppercased() : String(character))
            }
            update()
        }
        return true
    }
    /// The undo manager, and where to find that of the window around this host. Kept as objects, because this module can be built without the class.
    var ownUndoManager: AnyObject?
    @_spi(Host) public var outerUndoManager: (() -> AnyObject?)?
    /// Presses a key of a hardware keyboard: "return", "delete", "tab", "escape", "space", "up", "down", "left", "right" or a
    /// character, with "command+", "shift+", "option+" or "control+" before it. The focused view comes first,
    /// then `keyboardShortcut`, and then what the key does in a text field.
    @discardableResult public func pressKey(_ name: String) -> Bool {
        guard let press = KeyPress(name) else { return false }
        beginInput()
        defer { endInput() }
        if perform(press, editing.input?.keyHandlers() ?? keyFocus?.handlers ?? []) { update(); return true }
        let isPlain = press.modifiers.isSubset(of: .shift)
        // Plain keys belong to the text field, except those that it has no use for.
        if !isPlain || editing.input == nil || [.escape, .tab].contains(press.key), performShortcut(press) || undo(for: press) { return true }
        guard isPlain, editing.input != nil else { return false }
        switch press.key {
        case .leftArrow: return moveCaret(by: -1)
        case .rightArrow: return moveCaret(by: 1)
        case .return: return type("\n", capitalizes: true, asksHandlers: false)
        case .delete: return type("\u{8}", capitalizes: true, asksHandlers: false)
        case .escape, .tab, .upArrow, .downArrow, .deleteForward: return false
        default: return type(press.characters, capitalizes: false, asksHandlers: false)
        }
    }
    private func performShortcut(_ press: KeyPress) -> Bool {
        let wanted = KeyboardShortcut(press.key, modifiers: press.modifiers)
        func tap(in node: RenderNode) -> Interaction? {
            if let own = node.interaction, own.onTap != nil { return own }
            return node.children.lazy.compactMap(tap).first
        }
        // What lies on top comes last. Hidden buttons count, because apps use them for this.
        func find(in node: RenderNode) -> Interaction? {
            node.children.reversed().lazy.compactMap(find).first ?? (node.shortcut?.key == wanted.key && node.shortcut?.modifiers == wanted.modifiers ? tap(in: node) : nil)
        }
        // Closed menus come after everything on the screen. They are drawn just to find the button.
        func findInMenus(_ node: RenderNode, _ values: FocusedValues) -> Interaction? {
            if let drawn = node.keyExtras?.menu?(self, values) {
                for node in drawn { if let found = find(in: node) ?? findInMenus(node, values) { return found } }
            }
            return node.children.reversed().lazy.compactMap { findInMenus($0, values) }.first
        }
        let tree = update()
        guard let found = find(in: tree) ?? findInMenus(tree, focusedValues(in: tree)), found.isEnabled else { return editsText(press) || editsItems(press, in: tree) }
        found.onTap?()
        update()
        return true
    }
    /// What Command and A, X, C or V do in a text field, when the app has no shortcut like it.
    private func editsText(_ press: KeyPress) -> Bool {
        guard editing.input != nil, press.modifiers == .command, let command: TextEditing.Command = ["a": .selectAll, "x": .cut, "c": .copy, "v": .paste][press.key.character] else { return false }
        // Only the menu's commands that make sense now, such as no copying of a password.
        if editing.commands.contains(command) { editing.perform(command); update() }
        return true
    }
    /// The focused text field's text up to the cursor, for a keyboard outside this host.
    public var textBeforeCaret: String { editing.textBeforeCaret }
    /// Moves the cursor in the focused text field.
    @discardableResult public func moveCaret(by step: Int) -> Bool {
        guard editing.input != nil else { return false }
        editing.moveCaret(by: step)
        update()
        return true
    }
    /// Alerts have several fields appear at once, and only the first gets the focus.
    func focusFirst(_ text: Interaction.TextInput) { if editing.input.map({ $0.id > text.id || !$0.isInAlert }) ?? true { editing.focus(text) } }
    func setFocus(_ text: Interaction.TextInput, _ isFocused: Bool) {
        if isFocused { editing.focus(text) } else if editing.input?.id == text.id { editing.focus(nil) }
    }

    public func accessibilityElements() -> [AccessibilityElement] {
        let all = AccessibilityElement.sorted(update().accessibilityElements())
        return AccessibilityElement.isTested ? AccessibilityElement.forTests(all) : all
    }
    /// The whole screen as the project's shared accessibility JSON describes it.
    public func accessibilityTree(label: String? = nil) -> AccessibilityElement {
        AccessibilityElement(role: "application", label: label, frame: [0, 0, size.width, size.height].map { Double($0) }, children: accessibilityElements())
    }
    /// The first element with this identifier.
    public func element(identifier: String) -> AccessibilityElement? { find { $0.identifier == identifier } }
    public func element(label: String) -> AccessibilityElement? { find { $0.label == label } }
    /// The element with this label, preferring controls over plain text.
    /// One part of a joined label is enough when nothing has exactly this one.
    public func control(label: String) -> AccessibilityElement? {
        find { $0.label == label && $0.role != "staticText" } ?? element(label: label)
            ?? find { $0.role != "staticText" && $0.label?.components(separatedBy: ", ").contains(label) == true }
    }
    private func find(_ matches: (AccessibilityElement) -> Bool) -> AccessibilityElement? {
        func search(_ elements: [AccessibilityElement]) -> AccessibilityElement? {
            for element in elements {
                if matches(element) { return element }
                if let found = search(element.children) { return found }
            }
            return nil
        }
        // What can be used now comes first.
        let all = accessibilityElements()
        return search(all.filter { $0.covered != true }) ?? search(all.filter { $0.covered == true })
    }
    /// Taps the middle of an element, as the test scripts do.
    @discardableResult public func longPress(_ element: AccessibilityElement?) -> Bool {
        guard let frame = element?.frame else { return false }
        return longPress(at: CGPoint(x: frame[0] + frame[2] / 2, y: frame[1] + frame[3] / 2))
    }
    /// Does one of the element's `actions`, as an assistive app would.
    @discardableResult public func perform(_ action: String, on element: AccessibilityElement?) -> Bool {
        guard let action = element?.actions.first(where: { $0.name == action }) else { return false }
        beginInput()
        defer { endInput() }
        action.perform()
        update()
        return true
    }
    @discardableResult public func tap(_ element: AccessibilityElement?) -> Bool {
        guard let element else { return false }
        let frame = element.frame
        return tap(at: element.activationPoint ?? CGPoint(x: frame[0] + frame[2] / 2, y: frame[1] + frame[3] / 2))
    }
}

private final class RootNode: Node {
    private var child: Node?
    private var content: (any View)?
    override var children: [Node] { child.map { [$0] } ?? [] }
    func show(_ view: any View, _ env: EnvironmentValues) {
        content = view
        child = reconcile(child, view, env)
        invalidateLayout()
    }
    func updateEnvironment(_ env: EnvironmentValues) {
        guard let content else { return }
        host.passesSameViews = true
        defer { host.passesSameViews = false }
        show(content, env)
    }
}
