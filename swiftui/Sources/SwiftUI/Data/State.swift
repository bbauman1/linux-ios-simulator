import Foundation

/// Where a piece of state lives, and which nodes read it.
class StateLocationBase: @unchecked Sendable {
    @MainActor private var dependents: [ObjectIdentifier: WeakNode] = [:]
    @MainActor func addDependent(_ node: EvaluatingNode) { dependents[ObjectIdentifier(node)] = WeakNode(node: node) }
    @MainActor func removeDependent(_ node: EvaluatingNode) { dependents[ObjectIdentifier(node)] = nil }
    /// The view that declared this has left for good.
    @MainActor func ownerHasLeft() {}
    @MainActor func invalidateDependents() { for entry in dependents.values { entry.node?.invalidate() } }

    /// Tells the hosts that show this state, before it changes. See `ViewHost.willChange`.
    @MainActor func announceChange(_ transaction: Transaction) {
        var told: [ViewHost] = []
        for entry in dependents.values {
            guard let host = entry.node?.host, !told.contains(where: { $0 === host }) else { continue }
            told.append(host)
            host.willChange(transaction, for: dependents.values.lazy.compactMap(\.node))
        }
    }

    func recordRead() {
        guard MainQueue.isCurrent else { return }
        MainActor.assumeIsolated { StateLocationBase.reads &+= 1; StateTracking.current?.addDependency(self) }
    }
    /// How often state was read, to notice whether something reads any.
    @MainActor static var reads = 0
}

/// State that keeps actions of the view it belongs to. They hold the view, which holds the state, so they have to go when the view does.
@MainActor protocol HoldsItsView: AnyObject { func letGo() }

final class StateLocation<Value>: StateLocationBase, @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var value: Value
    init(_ value: Value) { self.value = value }
    var current: Value { lock.withLock { value } }
    override func ownerHasLeft() { if Value.self is any HoldsItsView.Type { (current as? any HoldsItsView)?.letGo() } }
    func get() -> Value {
        recordRead()
        return current
    }
    func set(_ newValue: Value, transaction: Transaction) {
        if MainQueue.isCurrent { MainActor.assumeIsolated { if !valuesMatch(current, newValue) { announceChange(transaction) } } }
        let old = lock.withLock { () -> Value in
            defer { value = newValue }
            return value
        }
        guard !valuesMatch(old, newValue) else { return }
        onMain {
            Transaction.applying(transaction) { self.invalidateDependents() }
        }
    }
}

@propertyWrapper
public struct State<Value>: DynamicProperty {
    private let initial: Value
    private var location: StateLocation<Value>?
    public init(wrappedValue: Value) { initial = wrappedValue }
    public init(initialValue: Value) { initial = initialValue }
    public var wrappedValue: Value {
        get { location?.get() ?? initial }
        nonmutating set { location?.set(newValue, transaction: .current) }
    }
    public var projectedValue: Binding<Value> {
        guard let location else { return .constant(initial) }
        return Binding(identity: .init(object: location, path: []),
                       get: { location.get() },
                       set: { location.set($0, transaction: $1) })
    }
}
/// An identity that lasts as long as the view that declares it.
@propertyWrapper
public struct Namespace: DynamicProperty, @unchecked Sendable {  // button styles that are Sendable may have one
    public struct ID: Hashable, Sendable { let value = UUID() }
    @State private var id = ID()
    public init() {}
    public var wrappedValue: ID { id }
}
extension State where Value: ExpressibleByNilLiteral {
    public init() { self.init(wrappedValue: nil) }
}
extension State: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        let location = slot.object as? StateLocation<Value> ?? StateLocation(initial)
        slot.object = location
        self.location = location
    }
}
extension State: ViewValueComparable {
    static var isFilledIn: Bool { true }
    // Only the first initial value counts, so a new one is not a change.
    func isSameViewValue(as other: Any) -> Bool { true }
}

// All of the core runs on the main actor.
extension Binding: @unchecked Sendable where Value: Sendable {}
extension State: @unchecked Sendable where Value: Sendable {}
@propertyWrapper
@dynamicMemberLookup
public struct Binding<Value> {
    /// What the binding points at, so that two bindings to the same place compare equal.
    struct Identity: Equatable {
        let object: AnyObject
        let path: [AnyHashable]
        static func == (a: Identity, b: Identity) -> Bool { a.object === b.object && a.path == b.path }
        private final class Own: Sendable {}
        /// For functions of an app's own: only copies of the binding are the same. An environment that holds one would always look changed otherwise.
        static var own: Identity { Identity(object: Own(), path: []) }
    }
    let identity: Identity?
    public var transaction = Transaction()
    private let getter: () -> Value
    private let setter: (Value, Transaction) -> Void

    init(identity: Identity?, get: @escaping () -> Value, set: @escaping (Value, Transaction) -> Void) {
        self.identity = identity
        getter = get
        setter = set
    }
    public init(get: @escaping () -> Value, set: @escaping (Value) -> Void) {
        self.init(identity: .own, get: get, set: { value, _ in set(value) })
    }
    public init(get: @escaping () -> Value, set: @escaping (Value, Transaction) -> Void) {
        self.init(identity: .own, get: get, set: set)
    }
    public init(projectedValue: Binding<Value>) { self = projectedValue }
    public static func constant(_ value: Value) -> Binding<Value> {
        Binding(identity: .own, get: { value }, set: { _, _ in })
    }

    public var wrappedValue: Value {
        get { getter() }
        nonmutating set {
            var active = Transaction.current
            if active.animation == nil { active.animation = transaction.animation }
            setter(newValue, active)
        }
    }
    public var projectedValue: Binding<Value> { self }

    public subscript<Subject>(dynamicMember keyPath: WritableKeyPath<Value, Subject>) -> Binding<Subject> {
        derived(keyPath, get: { $0[keyPath: keyPath] }, set: { $0[keyPath: keyPath] = $1 })
    }
    func derived<Subject>(_ step: AnyHashable, get: @escaping (Value) -> Subject, set: @escaping (inout Value, Subject) -> Void) -> Binding<Subject> {
        let base = self
        return Binding<Subject>(
            identity: identity.map { .init(object: $0.object, path: $0.path + [step]) },
            get: { get(base.getter()) },
            set: { subject, transaction in
                var value = base.getter()
                set(&value, subject)
                base.setter(value, transaction)
            })
    }
    public func transaction(_ transaction: Transaction) -> Binding<Value> {
        var copy = self
        copy.transaction = transaction
        return copy
    }
    public func animation(_ animation: Animation? = .default) -> Binding<Value> {
        var copy = self
        copy.transaction.animation = animation
        return copy
    }
    public init?(_ base: Binding<Value?>) {
        guard let value = base.wrappedValue else { return nil }
        self = base.derived("unwrap", get: { $0 ?? value }, set: { $0 = $1 })
    }
    public init<V>(_ base: Binding<V>) where Value == V? {
        self = base.derived("wrap", get: { $0 }, set: { if let new = $1 { $0 = new } })
    }
}
extension Binding: DynamicProperty {}
/// A view that an app compares itself (`Equatable`) is kept with the values that its bindings had. Otherwise the old and the new one
/// would both read the same place, and never differ.
protocol HoldsLiveValue { func withPresentValue() -> Self }
extension Binding: HoldsLiveValue {
    func withPresentValue() -> Self {
        let value = getter()
        return Binding(identity: identity, get: { value }, set: setter)
    }
}
extension Binding: ViewValueComparable {
    func isSameViewValue(as other: Any) -> Bool {
        guard let identity, let other = (other as? Binding<Value>)?.identity else { return false }
        return identity == other
    }
}
extension Binding: Identifiable where Value: Identifiable {
    public var id: Value.ID { wrappedValue.id }
}
extension Binding: Sequence where Value: MutableCollection {
    public typealias Element = Binding<Value.Element>
    public typealias Iterator = IndexingIterator<Binding<Value>>
}
extension Binding: Collection where Value: MutableCollection {
    public typealias Index = Value.Index
    public typealias Indices = Value.Indices
    public var startIndex: Value.Index { wrappedValue.startIndex }
    public var endIndex: Value.Index { wrappedValue.endIndex }
    public var indices: Value.Indices { wrappedValue.indices }
    public func index(after i: Value.Index) -> Value.Index { wrappedValue.index(after: i) }
    public subscript(position: Value.Index) -> Binding<Value.Element> {
        let last = wrappedValue[position]
        func isValid(_ value: Value) -> Bool { position >= value.startIndex && position < value.endIndex }
        // A row can be asked for its value while it is being removed, hence the checks.
        let step = (position as? any Hashable).map { AnyHashable($0) }
        let binding = derived(step ?? AnyHashable(0), get: { isValid($0) ? $0[position] : last }, set: { if isValid($0) { $0[position] = $1 } })
        if step != nil { return binding }
        return Binding<Value.Element>(identity: nil, get: { binding.wrappedValue }, set: { binding.setter($0, $1) })
    }
}
extension Binding: BidirectionalCollection where Value: BidirectionalCollection & MutableCollection {
    public func index(before i: Value.Index) -> Value.Index { wrappedValue.index(before: i) }
}
extension Binding: RandomAccessCollection where Value: RandomAccessCollection & MutableCollection {}

// MARK: - Observable objects

@propertyWrapper
@dynamicMemberLookup
public struct Bindable<Value> {
    public var wrappedValue: Value
    public init(wrappedValue: Value) where Value: AnyObject & Observable { self.wrappedValue = wrappedValue }
    public init(_ wrappedValue: Value) where Value: AnyObject & Observable { self.wrappedValue = wrappedValue }
    public var projectedValue: Bindable<Value> { self }
    public init(projectedValue: Bindable<Value>) { self = projectedValue }
    public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<Value, Subject>) -> Binding<Subject> where Value: AnyObject {
        objectBinding(wrappedValue, keyPath)
    }
}
extension Bindable: DynamicProperty {}

func objectBinding<Object: AnyObject, Subject>(_ object: Object, _ keyPath: ReferenceWritableKeyPath<Object, Subject>) -> Binding<Subject> {
    Binding(identity: .init(object: object, path: [keyPath]),
            get: { object[keyPath: keyPath] },
            set: { value, transaction in Transaction.applying(transaction) { object[keyPath: keyPath] = value } })
}

@MainActor
final class ObjectSubscription {
    let object: AnyObject
    var cancellable: AnyCancellable?
    init<Object: ObservableObject>(_ object: Object, node: EvaluatingNode) {
        self.object = object
        let reference = WeakNode(node: node)
        cancellable = object.objectWillChange.sink { _ in onMain { reference.node?.invalidate() } }
    }
    static func update<Object: ObservableObject>(_ slot: PropertySlot, _ object: Object, node: EvaluatingNode) {
        if (slot.object as? ObjectSubscription)?.object !== object {
            slot.object = ObjectSubscription(object, node: node)
        }
    }
}

@MainActor @preconcurrency @propertyWrapper
public struct ObservedObject<ObjectType: ObservableObject>: DynamicProperty {
    @MainActor @preconcurrency @dynamicMemberLookup
    public struct Wrapper {
        let object: ObjectType
        public subscript<Subject>(dynamicMember keyPath: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> {
            // Views holding a binding do not subscribe to the object, so never treat it as unchanged.
            Binding(get: { object[keyPath: keyPath] }, set: { value, transaction in
                Transaction.applying(transaction) { object[keyPath: keyPath] = value }
            })
        }
    }
    public var wrappedValue: ObjectType
    public init(wrappedValue: ObjectType) { self.wrappedValue = wrappedValue }
    public init(initialValue: ObjectType) { wrappedValue = initialValue }
    public var projectedValue: Wrapper { Wrapper(object: wrappedValue) }
}
extension ObservedObject: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        ObjectSubscription.update(slot, wrappedValue, node: node)
    }
}

@MainActor @preconcurrency @propertyWrapper
public struct StateObject<ObjectType: ObservableObject>: DynamicProperty {
    private let thunk: () -> ObjectType
    private var object: ObjectType?
    nonisolated public init(wrappedValue thunk: @autoclosure @escaping () -> ObjectType) { self.thunk = thunk }
    public var wrappedValue: ObjectType { object ?? thunk() }
    public var projectedValue: ObservedObject<ObjectType>.Wrapper { .init(object: wrappedValue) }
}
extension StateObject: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        let object = (slot.object as? ObjectSubscription)?.object as? ObjectType ?? thunk()
        ObjectSubscription.update(slot, object, node: node)
        self.object = object
    }
}
extension StateObject: ViewValueComparable {
    static var isFilledIn: Bool { true }
    func isSameViewValue(as other: Any) -> Bool { true }
}

@MainActor @preconcurrency @propertyWrapper
public struct EnvironmentObject<ObjectType: ObservableObject>: DynamicProperty {
    private var object: ObjectType?
    public init() {}
    public var wrappedValue: ObjectType {
        guard let object else {
            fatalError("No ObservableObject of type \(ObjectType.self) found. A View.environmentObject(_:) for \(ObjectType.self) may be missing as an ancestor of this view.")
        }
        return object
    }
    @MainActor @preconcurrency @dynamicMemberLookup public struct Wrapper {
        let object: ObjectType
        public subscript<Subject>(dynamicMember path: ReferenceWritableKeyPath<ObjectType, Subject>) -> Binding<Subject> { ObservedObject<ObjectType>.Wrapper(object: object)[dynamicMember: path] }
    }
    public var projectedValue: Wrapper { .init(object: wrappedValue) }
}
extension EnvironmentObject: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        object = env.object(ObjectType.self)
        let installed = object
        slot.environmentIsCurrent = { $0.object(ObjectType.self) === installed }
        if let object { ObjectSubscription.update(slot, object, node: node) }
    }
}
extension EnvironmentObject: ViewValueComparable {
    static var isFilledIn: Bool { true }
    func isSameViewValue(as other: Any) -> Bool { true }
}

// MARK: - Other wrappers

@propertyWrapper
public struct AppStorage<Value>: DynamicProperty {
    private let key: String
    /// The one it was made with. Without it, `defaultAppStorage` chooses.
    private let given: UserDefaults?
    private var store: UserDefaults
    private let read: (UserDefaults, String) -> Value
    private let write: (UserDefaults, String, Value) -> Void
    private var location: StateLocation<Int>?

    init(key: String, store: UserDefaults?, read: @escaping (UserDefaults, String) -> Value, write: @escaping (UserDefaults, String, Value) -> Void) {
        self.key = key
        given = store
        self.store = store ?? .standard
        self.read = read
        self.write = write
    }
    public var wrappedValue: Value {
        get {
            location?.recordRead()
            return read(store, key)
        }
        nonmutating set {
            write(store, key, newValue)
            AppStorageLocations.shared.changed(key, store)
        }
    }
    public var projectedValue: Binding<Value> {
        let copy = self
        return Binding(identity: location.map { .init(object: $0, path: []) }, get: { copy.wrappedValue }, set: { value, _ in copy.wrappedValue = value })
    }
}
extension AppStorage: ViewValueComparable {
    static var isFilledIn: Bool { true }
    func isSameViewValue(as other: Any) -> Bool { (other as? AppStorage<Value>).map { $0.key == key && $0.given === given } ?? false }
}
extension AppStorage: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        store = given ?? env.defaultAppStorage ?? .standard
        location = AppStorageLocations.shared.location(key, store)
    }
}
private struct DefaultAppStorageKey: EnvironmentKey { static var defaultValue: UserDefaults? { nil } }
extension EnvironmentValues {
    var defaultAppStorage: UserDefaults? { get { self[DefaultAppStorageKey.self] } set { self[DefaultAppStorageKey.self] = newValue } }
}
extension View {
    /// The settings that `AppStorage` in this view uses if it names none.
    nonisolated public func defaultAppStorage(_ store: UserDefaults) -> some View { environment(\.defaultAppStorage, store) }
}
/// One location per key, so every view that shows the key updates together.
final class AppStorageLocations: @unchecked Sendable {
    static let shared = AppStorageLocations()
    private struct Key: Hashable { let store: ObjectIdentifier; let key: String }
    private let lock = NSLock()
    private struct Entry { let location: StateLocation<Int>; weak var store: UserDefaults?; var last: AnyHashable? }
    private var entries: [Key: Entry] = [:]
    /// Settings can also change without a view, as in `UserDefaults.standard.set(...)`.
    private init() {
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { [weak self] note in
            guard let self, let store = note.object as? UserDefaults else { return }
            let id = ObjectIdentifier(store)
            for key in lock.withLock({ self.entries.keys.filter { $0.store == id } }) { changed(key.key, store) }
        }
    }
    private static func value(_ key: String, _ store: UserDefaults) -> AnyHashable? {
        store.object(forKey: key).map { $0 as? AnyHashable ?? AnyHashable(UUID()) }
    }
    func location(_ key: String, _ store: UserDefaults) -> StateLocation<Int> {
        let id = Key(store: ObjectIdentifier(store), key: key)
        return lock.withLock {
            if let known = entries[id], known.store === store { return known.location }
            let entry = Entry(location: StateLocation(0), store: store, last: Self.value(key, store))
            entries[id] = entry
            return entry.location
        }
    }
    func changed(_ key: String, _ store: UserDefaults) {
        let location = location(key, store), id = Key(store: ObjectIdentifier(store), key: key), now = Self.value(key, store)
        let isNew = lock.withLock {
            defer { entries[id]?.last = now }
            return entries[id]?.last != now
        }
        if isNew { location.set(location.current + 1, transaction: .current) }
    }
}
public protocol _AppStorageValue {}
extension Bool: _AppStorageValue {}
extension Int: _AppStorageValue {}
extension Double: _AppStorageValue {}
extension String: _AppStorageValue {}
extension Data: _AppStorageValue {}
extension AppStorage where Value: _AppStorageValue {
    public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) {
        self.init(key: key, store: store, read: { store, key in store.object(forKey: key) == nil ? wrappedValue : Self.stored(Value.self, store, key) ?? wrappedValue },
                  write: { store, key, value in Self.write(value, store, key) })
    }
}
extension AppStorage where Value: ExpressibleByNilLiteral {
    public init<V: _AppStorageValue>(_ key: String, store: UserDefaults? = nil) where Value == V? {
        self.init(key: key, store: store, read: { store, key in
            guard store.object(forKey: key) != nil else { return nil }
            return AppStorage<V?>.stored(V.self, store, key)
        }, write: { store, key, value in if let value { AppStorage<V>.write(value, store, key) } else { store.removeObject(forKey: key) } })
    }
    public init<R: RawRepresentable>(_ key: String, store: UserDefaults? = nil) where Value == R?, R.RawValue: _AppStorageValue {
        self.init(key: key, store: store, read: { ($0.object(forKey: $1) as? R.RawValue).flatMap(R.init(rawValue:)) },
                  write: { store, key, value in if let value { store.set(value.rawValue, forKey: key) } else { store.removeObject(forKey: key) } })
    }
}
extension AppStorage {
    fileprivate static func stored<V>(_ type: V.Type, _ store: UserDefaults, _ key: String) -> V? {
        if V.self == Bool.self { return store.bool(forKey: key) as? V }
        if V.self == Int.self { return store.integer(forKey: key) as? V }
        if V.self == Double.self { return store.double(forKey: key) as? V }
        if V.self == URL.self { return store.string(forKey: key).flatMap { $0.hasPrefix("/") ? URL(fileURLWithPath: $0) : URL(string: $0) } as? V }
        return store.object(forKey: key) as? V
    }
    fileprivate static func write<V>(_ value: V, _ store: UserDefaults, _ key: String) {
        // Foundation on Linux keeps only the path of a URL.
        if let url = value as? URL { store.set(url.isFileURL ? url.path : url.absoluteString, forKey: key) } else { store.set(value, forKey: key) }
    }
}
extension URL: _AppStorageValue {}
extension Date: _AppStorageValue {}
extension AppStorage where Value: RawRepresentable, Value.RawValue: _AppStorageValue {
    // An app can make a type that is stored as it is, such as Date, raw representable too. The stored one wins on iOS.
    @_disfavoredOverload public init(wrappedValue: Value, _ key: String, store: UserDefaults? = nil) {
        self.init(key: key, store: store,
                  read: { ($0.object(forKey: $1) as? Value.RawValue).flatMap(Value.init(rawValue:)) ?? wrappedValue },
                  write: { $0.set($2.rawValue, forKey: $1) })
    }
}

@propertyWrapper
public struct FocusState<Value: Hashable>: DynamicProperty {
    private var location: StateLocation<Value>?
    private let initial: Value
    public init() where Value == Bool { initial = false }
    public init<T: Hashable>() where Value == T? { initial = nil }
    public var wrappedValue: Value {
        get { location?.get() ?? initial }
        nonmutating set { location?.set(newValue, transaction: .current) }
    }
    @propertyWrapper
    public struct Binding {
        let binding: SwiftUI.Binding<Value>
        let reset: Value
        public var wrappedValue: Value {
            get { binding.wrappedValue }
            nonmutating set { binding.wrappedValue = newValue }
        }
        public var projectedValue: Binding { self }
    }
    public var projectedValue: Binding {
        guard let location else { return Binding(binding: .constant(initial), reset: initial) }
        return Binding(binding: .init(identity: .init(object: location, path: []), get: { location.get() }, set: { location.set($0, transaction: $1) }), reset: initial)
    }
}
extension FocusState: StoredProperty {
    mutating func install(_ slot: PropertySlot, node: EvaluatingNode, env: EnvironmentValues) {
        let location = slot.object as? StateLocation<Value> ?? StateLocation(initial)
        slot.object = location
        self.location = location
    }
}
extension FocusState: ViewValueComparable {
    static var isFilledIn: Bool { true }
    func isSameViewValue(as other: Any) -> Bool { true }
}
