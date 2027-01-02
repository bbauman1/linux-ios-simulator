import Foundation

/// Calls back as its content appears, disappears and gets a new `value`.
struct LifecycleView<Content: View, V: Equatable>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, events: LifecycleEvents<V>
    nonisolated init(content: Content, value: V, appear: (@MainActor () -> Void)? = nil, disappear: (@MainActor () -> Void)? = nil, change: (@MainActor (V, V) -> Void)? = nil, isInitial: Bool = false, asBefore: Bool = false,
                     ignoresHiding: Bool = false, task: (@Sendable () async -> Void)? = nil, priority: TaskPriority? = nil, taskName: String? = nil, executor: (any TaskExecutor)? = nil) {
        self.content = content
        events = LifecycleEvents(value: value, appear: appear, disappear: disappear, change: change, isInitial: isInitial, asBefore: asBefore, ignoresHiding: ignoresHiding, task: task, priority: priority, taskName: taskName, executor: executor)
    }
    func makeNode(_ context: NodeContext) -> Node { LifecycleNode<Content, V>(context) }
}
struct LifecycleEvents<V: Equatable> {
    let value: V
    var appear: (@MainActor () -> Void)?
    var disappear: (@MainActor () -> Void)?
    var change: (@MainActor (V, V) -> Void)?
    var isInitial = false
    /// The older `onChange(of:perform:)`: its closure is the one from before the change, with what it captured then.
    var asBefore = false
    /// For our own use: hidden tabs and covered screens count as shown.
    var ignoresHiding = false
    /// Runs for as long as the content is shown, and restarts when `value` changes.
    var task: (@Sendable () async -> Void)?
    var priority: TaskPriority?, taskName: String?, executor: (any TaskExecutor)?
}
final class LifecycleNode<Content: View, V: Equatable>: Node, DrawnNode {
    private var child: Node?
    private var task: Task<Void, Never>?
    private var hasAppeared = false
    /// The tab that this is around.
    private var around: VisibilityScope?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override var asDrawn: (any DrawnNode)? { self }
    private var current: LifecycleEvents<V> { look(view, as: LifecycleView<Content, V>.self) { $0.pointee.events } }

    override func update(_ view: any View, _ env: EnvironmentValues) {
        let old = self.view
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: LifecycleView<Content, V>.self) { $0.pointee.content as any View } }, env)
        schedule(after: old)
    }
    private func schedule(after old: (any View)?) {
        let new = current
        if let old = old.map({ look($0, as: LifecycleView<Content, V>.self) { $0.pointee.events } }) {
            guard old.value != new.value else { return }
            host.schedule(.change, of: self) { [weak self] in
                guard self?.isMounted == true else { return }
                (new.asBefore ? old : new).change?(old.value, new.value)
                if new.task != nil, self?.hasAppeared == true { self?.startTask() }
            }
        } else {
            host.schedule(.appearance, of: self) { [weak self] in
                guard let self, isMounted else { return }
                // Inside a list this waits until the row is drawn. What draws nothing cannot wait for that.
                if waits, !items.isEmpty { return }
                appear()
            }
        }
    }
    var ignoresHiding: Bool { current.ignoresHiding }
    private var waits: Bool { env.appearsWhenDrawn }
    private var wasToldInitially = false
    func appear() {
        guard isMounted, !hasAppeared else { return }
        guard host.isInWindow else { return host.waitForWindow(self) }
        var scope = ignoresHiding ? nil : env.visibility
        if scope?.holdsTabs == true, let tab = items.first?.traits.visibility { scope = tab; tab.surround(self); around = tab }
        if let scope, !scope.isShown { return scope.wait(self) }
        hasAppeared = true
        current.appear?()
        if current.isInitial, !wasToldInitially { current.change?(current.value, current.value) }
        wasToldInitially = true
        if current.task != nil { startTask() }
    }
    @discardableResult func leave() -> Bool {
        guard isMounted, hasAppeared else { host.stopWaiting(self); return false }
        hasAppeared = false
        task?.cancel()
        task = nil
        current.disappear?()
        return true
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let items = super.makeItems(), view = current
        guard waits, view.appear != nil || view.disappear != nil || view.task != nil || view.isInitial, let first = items.first else { return items }
        return [DrawnItem(first, env: env, node: self)] + items.dropFirst()
    }
    private func startTask() {
        task?.cancel()
        guard let work = current.task else { return }
        // On iOS 27 it starts at once, and before that when everything else is through.
        let view = current
        if env.systemVersion >= 27, #available(iOS 26, *) {
            task = Task.immediate(name: view.taskName, priority: view.priority, executorPreference: view.executor) { await work() }
        } else { task = Task(name: view.taskName, executorPreference: view.executor, priority: view.priority) { await work() } }
    }
    override func willUnmount() {
        super.willUnmount()
        env.visibility?.forget(self)
        around?.forget(self)
        task?.cancel()
        if hasAppeared, let disappear = current.disappear { host.schedule(.disappearance, of: self, disappear) }
    }
}
extension View {
    /// Runs when the view is made and when it is removed, also on a hidden tab or under another screen.
    func onMount(perform action: @escaping @MainActor () -> Void, onRemoval: (@MainActor () -> Void)? = nil) -> some View { LifecycleView(content: self, value: 0, appear: action, disappear: onRemoval, ignoresHiding: true) }
    nonisolated public func onAppear(perform action: (() -> Void)? = nil) -> some View { LifecycleView(content: self, value: 0, appear: action) }
    nonisolated public func onDisappear(perform action: (() -> Void)? = nil) -> some View { LifecycleView(content: self, value: 0, disappear: action) }
    nonisolated public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping (_ oldValue: V, _ newValue: V) -> Void) -> some View {
        LifecycleView(content: self, value: value, change: action, isInitial: initial)
    }
    nonisolated public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void) -> some View {
        LifecycleView(content: self, value: value, change: { _, _ in action() }, isInitial: initial)
    }
    nonisolated public func onChange<V: Equatable>(of value: V, perform action: @escaping (_ newValue: V) -> Void) -> some View {
        LifecycleView(content: self, value: value, change: { _, new in action(new) }, asBefore: true)
    }
    nonisolated public func task(priority: TaskPriority = .userInitiated, @_inheritActorContext _ action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: 0, task: action, priority: priority)
    }
    nonisolated public func task<T: Equatable>(id value: T, priority: TaskPriority = .userInitiated, @_inheritActorContext _ action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: value, task: action, priority: priority)
    }
    /// Without a name the task goes by the place in the app's sources.
    nonisolated public func task(name: String?, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext _ action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: 0, task: action, priority: priority, taskName: name ?? "\(file):\(line)")
    }
    nonisolated public func task<T: Equatable>(id: T, name: String?, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, @_inheritActorContext _ action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: id, task: action, priority: priority, taskName: name ?? "\(file):\(line)")
    }
    nonisolated public func task(name: String? = nil, executorPreference taskExecutor: any TaskExecutor, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: 0, task: action, priority: priority, taskName: name ?? "\(file):\(line)", executor: taskExecutor)
    }
    nonisolated public func task<T: Equatable>(id: T, name: String? = nil, executorPreference taskExecutor: any TaskExecutor, priority: TaskPriority = .userInitiated, file: String = #fileID, line: Int = #line, _ action: @escaping @Sendable () async -> Void) -> some View {
        LifecycleView(content: self, value: id, task: action, priority: priority, taskName: name ?? "\(file):\(line)", executor: taskExecutor)
    }
    nonisolated public func onReceive<P: Publisher>(_ publisher: P, perform action: @escaping (P.Output) -> Void) -> some View where P.Failure == Never {
        ReceiveView(content: self, publisher: publisher, action: action)
    }
    nonisolated public func id<ID: Hashable>(_ id: ID) -> some View { IdentifiedView(content: self, id: id) }
}
struct ReceiveView<Content: View, P: Publisher>: View, PrimitiveView where P.Failure == Never {
    typealias Body = Never
    let content: Content, publisher: P, action: (P.Output) -> Void
    func makeNode(_ context: NodeContext) -> Node { ReceiveNode<Content, P>(context) }
}
final class ReceiveNode<Content: View, P: Publisher>: Node where P.Failure == Never {
    private var child: Node?
    private var subscription: AnyCancellable?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { look(view, as: ReceiveView<Content, P>.self) { $0.pointee.content as any View } }, env)
        let publisher = look(view, as: ReceiveView<Content, P>.self) { $0.pointee.publisher }
        // Subscribe once. The latest action is looked up for each value.
        if subscription == nil {
            var isMounting = true
            subscription = publisher.sink { [weak self] value in
                onMain {
                    guard let self else { return }
                    self.host.receive(isMounting: isMounting) { [weak self] in if let view = self?.view { look(view, as: ReceiveView<Content, P>.self) { $0.pointee.action }(value) } }
                }
            }
            isMounting = false
        }
    }
    override func willUnmount() { subscription = nil }
}
/// Replaces its content, and with it all state, when the id changes.
struct IdentifiedView<Content: View, ID: Hashable>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, id: ID
    func makeNode(_ context: NodeContext) -> Node { IdentifiedNode<Content, ID>(context) }
}
final class IdentifiedNode<Content: View, ID: Hashable>: Node {
    override var isExchangeable: Bool { true }
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        let content: any View = apart {
            let old = self.view.map { look($0, as: IdentifiedView<Content, ID>.self) { $0.pointee.id } }
            super.update(view, env)
            return look(view, as: IdentifiedView<Content, ID>.self) { new in
                if let old, old != new.pointee.id {
                    child?.unmount()
                    child = nil
                }
                return new.pointee.content
            }
        }
        child = reconcile(child, content, env)
    }
    override var readsAllItems: Bool { true }
    override func makeItems() -> [LayoutItem] {
        let items = super.makeItems(), key = AnyHashable(look(view, as: IdentifiedView<Content, ID>.self) { $0.pointee.id })
        guard let places = env.scrollPlaces, let first = items.first else { return items }
        return [ScrollPlaceItem(first, id: first.id, env: env, places: places, key: key)] + items.dropFirst()
    }
}

// MARK: - Preferences

public protocol PreferenceKey {
    associatedtype Value
    static var defaultValue: Value { get }
    static func reduce(value: inout Value, nextValue: () -> Value)
}
extension PreferenceKey where Value: ExpressibleByNilLiteral { public static var defaultValue: Value { nil } }

struct PreferenceView<Content: View, K: PreferenceKey>: View, PrimitiveView {
    typealias Body = Never
    let content: Content, use: PreferenceUse<K>
    nonisolated init(content: Content, transform: @escaping (K.Value?, _ revision: Int) -> K.Value?, observe: (@MainActor (K.Value) -> Void)? = nil, isSame: ((K.Value, K.Value) -> Bool)? = nil) {
        (self.content, use) = (content, PreferenceUse(transform: transform, observe: observe, isSame: isSame))
    }
    func makeNode(_ context: NodeContext) -> Node { PreferenceNode<Content, K>(context) }
}
struct PreferenceUse<K: PreferenceKey> {
    /// Turns the content's own value into the value passed up. The number identifies this version
    /// of the closure.
    let transform: (K.Value?, _ revision: Int) -> K.Value?
    var observe: (@MainActor (K.Value) -> Void)?
    var isSame: ((K.Value, K.Value) -> Bool)?
}
final class PreferenceNode<Content: View, K: PreferenceKey>: Node {
    private var child: Node?
    private var last: K.Value?
    private var revision = 0, checkedVersion: Int?
    override var children: [Node] { child.map { [$0] } ?? [] }
    private var current: PreferenceUse<K> { look(view, as: PreferenceView<Content, K>.self) { $0.pointee.use } }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        let (content, observes): (any View, Bool) = apart {
            let old = self.view == nil ? nil : current.transform
            super.update(view, env)
            let new = current
            if old.map({ !valuesMatch($0, new.transform) }) ?? true {
                revision = host.nextNodeID()
                if new.observe == nil { host.preferenceChanged(K.self) }
            }
            if new.observe == nil { setsPreference(K.self) }
            return (look(view, as: PreferenceView<Content, K>.self) { $0.pointee.content }, new.observe != nil)
        }
        child = reconcile(child, content, env)
        guard observes else { return }
        host.observePreferences(self, isEarly: true) { [unowned self] in
            let version = host.preferenceVersion(K.self)
            if let version, version == checkedVersion { return }
            checkedVersion = version
            let value = child?.preference(K.self) ?? K.defaultValue
            if let last, current.isSame?(last, value) == true { return }
            last = value
            current.observe?(value)
        }
    }
    override func preference<Other: PreferenceKey>(_ key: Other.Type) -> Other.Value? {
        guard key == K.self else { return super.preference(key) }
        return current.transform(super.preference(K.self), revision) as! Other.Value?
    }
    override func preferenceRevisions<Other: PreferenceKey>(_ key: Other.Type) -> [Int] {
        let below = super.preferenceRevisions(key)
        return key == K.self && current.observe == nil ? [revision] + below : below
    }
    override func willUnmount() {
        host.stopObservingPreferences(self)
        if current.observe == nil { host.preferenceChanged(K.self) }
    }
}
extension View {
    nonisolated public func preference<K: PreferenceKey>(key: K.Type = K.self, value: K.Value) -> some View { PreferenceView<Self, K>(content: self, transform: { _, _ in value }) }
    nonisolated public func transformPreference<K: PreferenceKey>(_ key: K.Type = K.self, _ callback: @escaping (inout K.Value) -> Void) -> some View {
        PreferenceView<Self, K>(content: self, transform: { old, _ in var value = old ?? K.defaultValue; callback(&value); return value })
    }
    nonisolated public func onPreferenceChange<K: PreferenceKey>(_ key: K.Type = K.self, perform action: @escaping (K.Value) -> Void) -> some View where K.Value: Equatable {
        PreferenceView<Self, K>(content: self, transform: { value, _ in value }, observe: action, isSame: ==)
    }
}
