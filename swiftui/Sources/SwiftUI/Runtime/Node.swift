import Foundation

@MainActor
struct NodeContext {
    unowned let host: ViewHost
    let parent: Node?
}

/// Finds a node as long as it exists. Any `weak` reference to an object makes every later retain and release of it slow, and
/// each node is needed this way, by its children and by the state that it reads. So nodes have one of these instead. Only for
/// the main actor, where nodes live and go.
final class NodeLink: @unchecked Sendable {
    fileprivate(set) unowned(unsafe) var node: Node?
    fileprivate init() {}
}

/// One position in the view tree. A node outlives the view values that describe it, so it is
/// where state, subscriptions and identity live.
@MainActor
class Node {
    unowned let host: ViewHost
    private let parentLink: NodeLink?
    nonisolated let link = NodeLink()
    final var parent: Node? { parentLink?.node }
    let depth: Int
    let id: Int
    private(set) var view: (any View)?
    private(set) var env = EnvironmentValues()
    private(set) var isMounted = true
    private var itemCache: [LayoutItem]?

    init(_ context: NodeContext) {
        host = context.host
        parentLink = context.parent?.link
        depth = (context.parent?.depth ?? 0) + 1
        id = context.host.nextNodeID()
        link.node = self
    }
    deinit { link.node = nil }

    /// Itself, if it wants to hear when it is on the screen.
    var asDrawn: (any DrawnNode)? { nil }
    /// The animation of the current changes in this part of the tree.
    var scopedAnimation: AnimationScope { .inherited }
    final var currentAnimation: Animation? {
        var node: Node? = self, changes: [(Animation?) -> Animation?] = [], animation = host.currentAnimation
        search: while let current = node {
            switch current.scopedAnimation {
            case .use(let own): animation = own; break search
            case .transform(let change): changes.append(change)
            case .inherited: break
            }
            if let own = current.host.ownAnimation(of: current) { animation = own; break }
            node = current.parent
        }
        // From the outside in, as when it is drawn.
        for change in changes.reversed() { animation = change(animation) }
        return animation
    }

    /// Also true for the node itself.
    final func isInside(_ other: Node) -> Bool {
        var node: Node? = self
        while let current = node, current.depth >= other.depth { if current === other { return true }; node = current.parent }
        return false
    }
    /// Whether what is inside can be exchanged as a whole. See Host/LifecycleOrder.swift.
    var isExchangeable: Bool { false }
    /// Whether it is one view to what is around it, whatever is inside.
    var isContainer: Bool { false }
    /// Whether it is several views beside each other, without a container.
    var isList: Bool { false }

    /// Child nodes in view order.
    var children: [Node] { [] }

    /// Takes a new view value of the same type, or a new environment, or both.
    func update(_ view: any View, _ env: EnvironmentValues) {
        self.view = view
        self.env = env
        itemCache = nil
    }

    func willUnmount() {}
    final func unmount() {
        guard isMounted else { return }
        for child in children { child.unmount() }
        willUnmount()
        isMounted = false
        // The items often hold their node, so neither would ever be freed.
        itemCache = nil
    }

    /// Reuses `node` if it already shows this type of view, otherwise replaces it.
    final func reconcile(_ node: Node?, _ view: any View, _ env: EnvironmentValues) -> Node {
        // What one node finds out about its own views says nothing about those beside it.
        let passes = (host.passesSameViews, host.passesNewAppViews)
        defer { (host.passesSameViews, host.passesNewAppViews) = passes }
        if let node, let old = node.view, type(of: old) == type(of: view) {
            node.update(view, env)
            return node
        }
        node?.unmount()
        let new = makeNode(for: view, NodeContext(host: host, parent: self))
        new.update(view, env)
        return new
    }

    // MARK: Layout items

    /// The things this node contributes to the nearest layout container. A `Group` or `ForEach`
    /// contributes one item per child, an `EmptyView` none.
    final var items: [LayoutItem] {
        if let itemCache { return itemCache }
        if readsAllItems { for child in children { _ = child.items } }
        let items = makeItems()
        itemCache = items
        return items
    }
    final var knownItems: [LayoutItem]? { itemCache }
    /// Drops the items built from this node, here and in every ancestor. An update that starts at
    /// the parent does not need this, because `update` clears each node on its way down.
    final func invalidateLayout() {
        var node: Node? = self
        while let current = node {
            current.itemCache = nil
            node = current.parent
        }
    }
    /// Whether `makeItems` always asks every child. They are then made before it runs, so that what it keeps on the stack, such as
    /// a copy of the view, isn't there once for each level of the tree.
    var readsAllItems: Bool { false }
    func makeItems() -> [LayoutItem] { children.flatMap(\.items) }

    /// The node's content as one item, for places that hold a single view.
    final func singleItem(alignment: Alignment = .center) -> LayoutItem? {
        let items = items
        if items.count <= 1 { return items.first }
        return LayoutContainerItem(id: host.itemID(id, -1), layout: ZStackLayout(alignment: alignment), items: items, env: env)
    }

    /// The same for a page: what shows several views without a stack of its own has them below each other.
    final func pageItem() -> LayoutItem? {
        let items = items
        if items.count <= 1 { return items.first }
        return LayoutContainerItem(id: host.itemID(id, -1), layout: VStackLayout(), items: items, env: env)
    }

    // MARK: Preferences

    /// The keys that this node or one below it sets, as bits.
    private(set) final var preferencesBelow: UInt64 = 0
    /// While only one of a node's children counts, by the node. See `ShownScreens`.
    static var onlyChild: [ObjectIdentifier: Node] = [:]
    final func counts(_ child: Node, _ bit: UInt64) -> Bool {
        guard child.preferencesBelow & bit != 0 else { return false }
        return Node.onlyChild.isEmpty || Node.onlyChild[ObjectIdentifier(self)].map { $0 === child } ?? true
    }

    func preference<K: PreferenceKey>(_ key: K.Type) -> K.Value? {
        var result: K.Value?
        let bit = preferenceBit(key)
        for child in children where counts(child, bit) {
            guard let next = child.preference(key) else { continue }
            if var value = result {
                K.reduce(value: &value) { next }
                result = value
            } else {
                result = next
            }
        }
        return result
    }
    /// Identifies the versions of everything that contributes to a preference.
    func preferenceRevisions<K: PreferenceKey>(_ key: K.Type) -> [Int] {
        let bit = preferenceBit(key)
        var result: [Int] = []
        for child in children where counts(child, bit) { result += child.preferenceRevisions(key) }
        return result
    }
    /// This node sets the preference. Nodes above remember it, so that lookups go only where they can find something. That
    /// it stays noted after the node is gone does no harm.
    final func setsPreference<K: PreferenceKey>(_ key: K.Type) {
        notePreferences(preferenceBit(key))
    }
    final func notePreferences(_ bits: UInt64) {
        var node: Node? = self
        while let current = node, current.preferencesBelow & bits != bits {
            current.preferencesBelow |= bits
            node = current.parent
            node?.noted(bits, below: current)
        }
    }
    /// One of its children holds something that sets these preferences, which it didn't before.
    func noted(_ bits: UInt64, below child: Node) {}
    /// The children whose items together are its own, if it passes them on.
    var itemSources: [Node] { children }
}

/// One of 64 bits for a key. Two keys can share one, which only makes lookups visit more nodes.
func preferenceBit<K: PreferenceKey>(_ key: K.Type) -> UInt64 {
    1 << ((UInt64(UInt(bitPattern: ObjectIdentifier(key)) >> 3) &* 0x9E37_79B9_7F4A_7C15) >> 58)
}

/// Works out a view in a stack frame of its own. A view value holds all the views in it and can take many kilobytes, and a node
/// updates the ones below it before it returns. What it keeps on the stack meanwhile is there once for each level of the tree.
@MainActor @inline(never) func apart<R>(_ work: () -> R) -> R { work() }

@MainActor
func makeNode(for view: any View, _ context: NodeContext) -> Node {
    if let type = Conformances.type(type(of: view), as: (any PrimitiveView).self, { $0 as? any PrimitiveView.Type }) {
        func primitive<P: PrimitiveView>(_: P.Type) -> Node { (view as! P).makeNode(context) }
        return primitive(type)
    }
    func composite<V: View>(_ view: V) -> Node {
        if context.host.isNew(V.self), !context.host.isOurs(V.self) { Warming.prepare(V.self) }
        return CompositeNode<V>(context)
    }
    return composite(view)
}

/// A node whose content comes from running user code that may read state.
@MainActor
class EvaluatingNode: Node {
    private(set) var needsEvaluation = true
    /// Whether what it evaluates is the app's.
    var runsAppCode: Bool { false }
    private var dependencies: [ObjectIdentifier: StateLocationBase] = [:]

    final func invalidate() {
        guard isMounted, !needsEvaluation else { return }
        needsEvaluation = true
        host.enqueue(self)
    }

    /// For drawing code that changes what it reads: the change counts from the next frame on, or this one would never end.
    final func leaveForNextFrame() {
        guard needsEvaluation else { return }
        needsEvaluation = false
        let reference = WeakNode(node: self)
        DispatchQueue.main.async { MainActor.assumeIsolated { reference.node?.invalidate() } }
    }

    /// Runs `work`, recording the state and observable properties it reads.
    final func evaluate<T>(_ work: () -> T) -> T {
        needsEvaluation = false
        host.passesSameViews = false
        if runsAppCode { host.passesNewAppViews = true }
        for location in dependencies.values { location.removeDependent(self) }
        dependencies = [:]
        let previous = StateTracking.current
        StateTracking.current = self
        defer { StateTracking.current = previous }
        endObservation()
        let reference = WeakNode(node: self), kind = ObjectIdentifier(type(of: self))
        guard host.readsModels.contains(kind) else {
            // Whether it reads a model shows only now. This closure is made just then.
            return withObservationTracking(work, onChange: { host.readsModels.insert(kind); return { onMain { reference.node?.invalidate() } } }())
        }
        let end = ObservationEnd()
        observationEnd = end
        return withObservationTracking({ end.read(); return work() }) {
            if !end.isOver { onMain { reference.node?.invalidate() } }
        }
    }

    private var observationEnd: ObservationEnd?
    private func endObservation() {
        observationEnd?.end()
        observationEnd = nil
    }

    final func addDependency(_ location: StateLocationBase) {
        guard dependencies.updateValue(location, forKey: ObjectIdentifier(location)) == nil else { return }
        location.addDependent(self)
    }

    /// Moves the view's own animation on. Returns whether there is more to come.
    func advanceAnimation(to time: Double) -> Bool { false }
    func startAnimation(at time: Double) {}
    /// Re-runs the user code with the current view value and environment.
    func reevaluate() {}

    override func willUnmount() {
        super.willUnmount()
        for location in dependencies.values { location.removeDependent(self) }
        dependencies = [:]
        endObservation()
    }
}

/// Ends what `withObservationTracking` started. A tracking lasts until something that was read changes, so a view that is worked out
/// for every frame of an animation left one behind each time, and the next change called them all. Reading this too and then
/// changing it ends the tracking for everything it covers.
private final class ObservationEnd: Observable, @unchecked Sendable {
    private let registrar = ObservationRegistrar()
    private let mark = 0
    // Written on the main actor. A model that changes on another thread at that moment only asks for one more evaluation.
    private(set) var isOver = false
    func read() { registrar.access(self, keyPath: \.mark) }
    func end() {
        isOver = true
        registrar.withMutation(of: self, keyPath: \.mark) {}
    }
}

struct WeakNode: Sendable {
    private let link: NodeLink
    @MainActor init(node: EvaluatingNode) { link = node.link }
    @MainActor var node: EvaluatingNode? { link.node.map { unsafeDowncast($0, to: EvaluatingNode.self) } }
}

/// Whether the caller runs on the main actor. On Linux the main queue leaves the original main
/// thread once an async `main` starts it, so `Thread.isMainThread` alone is not enough.
enum MainQueue {
    private static let key: DispatchSpecificKey<Bool> = {
        let key = DispatchSpecificKey<Bool>()
        DispatchQueue.main.setSpecific(key: key, value: true)
        return key
    }()
    static var isCurrent: Bool { Thread.isMainThread || DispatchQueue.getSpecific(key: key) == true }
}

/// Runs now when already on the main actor, otherwise soon.
func onMain(_ work: @escaping @MainActor () -> Void) {
    if MainQueue.isCurrent {
        MainActor.assumeIsolated(work)
    } else {
        nonisolated(unsafe) let work = work
        DispatchQueue.main.async { MainActor.assumeIsolated { work() } }
    }
}

@MainActor
enum StateTracking { static var current: EvaluatingNode? }

/// Runs `body` of a user-defined view.
final class CompositeNode<V: View>: EvaluatingNode {
    private let properties = PropertyStore()
    private var content: (any View)?
    private var child: Node?
    private var animated: AnimatedValue?
    private var evaluations = 0
    /// The view to compare the next one with, when that takes more than the view itself
    private var kept: V?
    private lazy var comparesItself = V.self is any Equatable.Type
    override var runsAppCode: Bool { !host.isOurs(V.self) }
    override var children: [Node] { child.map { [$0] } ?? [] }

    override func update(_ view: any View, _ env: EnvironmentValues) {
        let runs = needsEvaluation, count = evaluations
        guard let content = apart({ take(view, env) }) else { return }
        if !runs, count == evaluations { (host.passesSameViews, host.passesNewAppViews) = (true, false) }
        child = reconcile(child, content, env)
    }
    /// The content if it, or what is around it, is new.
    private func take(_ view: any View, _ env: EnvironmentValues) -> (any View)? {
        let old = self.view
        let environmentChanged = env.id != self.env.id
        super.update(view, env)
        let changed = kept.map { !equatableMatch($0, view as! V) } ?? old.map { !viewsMatch($0, view, as: V.self) } ?? true
        if comparesItself {
            let reader = StateTracking.current
            StateTracking.current = nil
            kept = FieldAccess.withPresentValues(view as! V)
            StateTracking.current = reader
        }
        // Finding the animation goes up to the root, so only for what changed.
        if changed, let old, host.playsAnimatedValues, case let animation = currentAnimation, animation != nil || animated != nil {
            let (from, to) = (Self.animatable(old as! V), Self.animatable(view as! V))
            if animated == nil { animated = AnimatedValue.make(for: to) }
            animated?.change(from: from, to: to, animation)
            if animated?.isOver == true { animated = nil }
            if animated != nil { host.play(self) }
        }
        if changed || needsEvaluation || (environmentChanged && properties.environmentChanged(env)) {
            return makeContent()
        }
        return environmentChanged ? content : nil
    }

    override func reevaluate() { child = reconcile(child, apart { makeContent() }, env) }
    private func makeContent() -> any View {
        var view = self.view as! V
        if let animated {
            let value = animated.current(Self.animatable(view))
            if var container = view as? any AnimatableContainer { container.animatable = value; view = container as! V } else { view = value as! V }
            if animated.isOver { self.animated = nil }
        }
        properties.install(into: &view, node: self, env: env)
        host.bodyCounts[ObjectIdentifier(V.self), default: 0] += 1
        evaluations &+= 1
        let content = evaluate { view.body }
        self.content = content
        return content
    }

    override func startAnimation(at time: Double) { animated?.start(at: time) }
    private static func animatable(_ view: V) -> Any { (view as? any AnimatableContainer)?.animatable ?? view }
    override func advanceAnimation(to time: Double) -> Bool {
        guard let animated, isMounted else { return false }
        animated.advance(to: time)
        invalidate()
        return !animated.isOver
    }

    override func willUnmount() {
        super.willUnmount()
        properties.unmount()
    }
}
