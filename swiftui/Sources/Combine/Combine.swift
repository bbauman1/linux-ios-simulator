// A small, source-compatible subset of Combine: what ObservableObject, @Published and
// onReceive need. Written from Apple's public API documentation.
import Foundation

public protocol CustomCombineIdentifierConvertible {}

public protocol Cancellable { func cancel() }

public final class AnyCancellable: Cancellable, Hashable {
    private var action: (() -> Void)?
    public init(_ cancel: @escaping () -> Void) { action = cancel }
    public init<C: Cancellable>(_ canceller: C) { action = canceller.cancel }
    public func cancel() {
        let pending = action
        action = nil
        pending?()
    }
    deinit { action?() }
    public static func == (a: AnyCancellable, b: AnyCancellable) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }
    public func store(in set: inout Set<AnyCancellable>) { set.insert(self) }
    public func store<C: RangeReplaceableCollection>(in collection: inout C) where C.Element == AnyCancellable {
        collection.append(self)
    }
}

public enum Subscribers {
    public struct Demand: Equatable, Sendable {
        let count: Int?
        public static let unlimited = Demand(count: nil)
        public static let none = Demand(count: 0)
        public static func max(_ value: Int) -> Demand { Demand(count: value) }
    }
    public enum Completion<Failure: Error> { case finished, failure(Failure) }
}
extension Subscribers.Completion: Equatable where Failure: Equatable {}

public protocol Subscription: AnyObject, Cancellable { func request(_ demand: Subscribers.Demand) }

public protocol Subscriber<Input, Failure> {
    associatedtype Input
    associatedtype Failure: Error
    func receive(subscription: any Subscription)
    func receive(_ input: Input) -> Subscribers.Demand
    func receive(completion: Subscribers.Completion<Failure>)
}

public protocol Publisher<Output, Failure> {
    associatedtype Output
    associatedtype Failure: Error
    func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure
}

final class SinkSubscriber<Input, Failure: Error>: Subscriber, Cancellable {
    var onValue: ((Input) -> Void)?
    var onCompletion: ((Subscribers.Completion<Failure>) -> Void)?
    var subscription: (any Subscription)?
    init(_ value: @escaping (Input) -> Void, _ completion: @escaping (Subscribers.Completion<Failure>) -> Void) {
        onValue = value
        onCompletion = completion
    }
    func receive(subscription: any Subscription) {
        self.subscription = subscription
        subscription.request(.unlimited)
    }
    func receive(_ input: Input) -> Subscribers.Demand { onValue?(input); return .none }
    func receive(completion: Subscribers.Completion<Failure>) {
        onCompletion?(completion)
        subscription = nil
        onValue = nil
        onCompletion = nil
    }
    func cancel() {
        subscription?.cancel()
        subscription = nil
        onValue = nil
        onCompletion = nil
    }
}

extension Publisher {
    public func sink(
        receiveCompletion: @escaping (Subscribers.Completion<Failure>) -> Void,
        receiveValue: @escaping (Output) -> Void
    ) -> AnyCancellable {
        let sink = SinkSubscriber<Output, Failure>(receiveValue, receiveCompletion)
        receive(subscriber: sink)
        return AnyCancellable { sink.cancel() }
    }
    public func map<T>(_ transform: @escaping (Output) -> T) -> Publishers.Map<Self, T> { .init(upstream: self, transform: transform) }
    public func filter(_ isIncluded: @escaping (Output) -> Bool) -> Publishers.Filter<Self> { .init(upstream: self, isIncluded: isIncluded) }
    public func eraseToAnyPublisher() -> AnyPublisher<Output, Failure> { AnyPublisher(self) }
}
extension Publisher where Failure == Never {
    public func sink(receiveValue: @escaping (Output) -> Void) -> AnyCancellable {
        sink(receiveCompletion: { _ in }, receiveValue: receiveValue)
    }
    public func assign<Root: AnyObject>(to keyPath: ReferenceWritableKeyPath<Root, Output>, on object: Root) -> AnyCancellable {
        sink { object[keyPath: keyPath] = $0 }
    }
}

struct ForwardingSubscriber<Input, Failure: Error>: Subscriber {
    let onSubscription: (any Subscription) -> Void
    let onInput: (Input) -> Subscribers.Demand
    let onCompletion: (Subscribers.Completion<Failure>) -> Void
    func receive(subscription: any Subscription) { onSubscription(subscription) }
    func receive(_ input: Input) -> Subscribers.Demand { onInput(input) }
    func receive(completion: Subscribers.Completion<Failure>) { onCompletion(completion) }
}

public enum Publishers {
    public struct Map<Upstream: Publisher, Output>: Publisher {
        public typealias Failure = Upstream.Failure
        let upstream: Upstream
        let transform: (Upstream.Output) -> Output
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            upstream.receive(subscriber: ForwardingSubscriber<Upstream.Output, Failure>(
                onSubscription: subscriber.receive(subscription:),
                onInput: { subscriber.receive(transform($0)) },
                onCompletion: subscriber.receive(completion:)))
        }
    }
    public struct Filter<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        let upstream: Upstream
        let isIncluded: (Output) -> Bool
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            upstream.receive(subscriber: ForwardingSubscriber<Output, Failure>(
                onSubscription: subscriber.receive(subscription:),
                onInput: { isIncluded($0) ? subscriber.receive($0) : .max(1) },
                onCompletion: subscriber.receive(completion:)))
        }
    }
}

public struct AnyPublisher<Output, Failure: Error>: Publisher {
    private let subscribe: (ForwardingSubscriber<Output, Failure>) -> Void
    public init<P: Publisher>(_ publisher: P) where P.Output == Output, P.Failure == Failure {
        subscribe = { publisher.receive(subscriber: $0) }
    }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
        subscribe(ForwardingSubscriber(
            onSubscription: subscriber.receive(subscription:),
            onInput: { subscriber.receive($0) },
            onCompletion: subscriber.receive(completion:)))
    }
}

public struct Just<Output>: Publisher {
    public typealias Failure = Never
    public let output: Output
    public init(_ output: Output) { self.output = output }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Never {
        subscriber.receive(subscription: EmptySubscription())
        _ = subscriber.receive(output)
        subscriber.receive(completion: .finished)
    }
}
final class EmptySubscription: Subscription {
    func request(_ demand: Subscribers.Demand) {}
    func cancel() {}
}

/// Thread-safe list of subscribers shared by the subjects below. Demand is treated as unlimited.
final class SubscriberList<Output, Failure: Error> {
    final class Token: Subscription {
        weak var list: SubscriberList?
        let id: Int
        init(list: SubscriberList, id: Int) { self.list = list; self.id = id }
        func request(_ demand: Subscribers.Demand) {}
        func cancel() { list?.remove(id) }
    }
    private let lock = NSRecursiveLock()
    private var nextID = 0
    private var entries: [(id: Int, value: (Output) -> Void, completion: (Subscribers.Completion<Failure>) -> Void)] = []
    private var completion: Subscribers.Completion<Failure>?

    func add<S: Subscriber>(_ subscriber: S, initial: (() -> Output)?) where S.Input == Output, S.Failure == Failure {
        lock.lock()
        if let completion {
            lock.unlock()
            subscriber.receive(subscription: EmptySubscription())
            subscriber.receive(completion: completion)
            return
        }
        nextID += 1
        let token = Token(list: self, id: nextID)
        entries.append((nextID, { _ = subscriber.receive($0) }, subscriber.receive(completion:)))
        lock.unlock()
        subscriber.receive(subscription: token)
        if let initial { _ = subscriber.receive(initial()) }
    }
    func remove(_ id: Int) { lock.withLock { entries.removeAll { $0.id == id } } }
    func send(_ value: Output) {
        let current = lock.withLock { entries }
        for entry in current { entry.value(value) }
    }
    func finish(_ completion: Subscribers.Completion<Failure>) {
        let current = lock.withLock { () -> [(id: Int, value: (Output) -> Void, completion: (Subscribers.Completion<Failure>) -> Void)] in
            self.completion = completion
            defer { entries = [] }
            return entries
        }
        for entry in current { entry.completion(completion) }
    }
}

public protocol Subject<Output, Failure>: AnyObject, Publisher {
    func send(_ value: Output)
    func send(completion: Subscribers.Completion<Failure>)
}
extension Subject where Output == Void { public func send() { send(()) } }

public final class PassthroughSubject<Output, Failure: Error>: Subject {
    let list = SubscriberList<Output, Failure>()
    public init() {}
    public func send(_ value: Output) { list.send(value) }
    public func send(completion: Subscribers.Completion<Failure>) { list.finish(completion) }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
        list.add(subscriber, initial: nil)
    }
}

public final class CurrentValueSubject<Output, Failure: Error>: Subject {
    let list = SubscriberList<Output, Failure>()
    private var current: Output
    public init(_ value: Output) { current = value }
    public var value: Output {
        get { current }
        set { current = newValue; list.send(newValue) }
    }
    public func send(_ value: Output) { self.value = value }
    public func send(completion: Subscribers.Completion<Failure>) { list.finish(completion) }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
        list.add(subscriber, initial: { self.current })
    }
}

// MARK: - ObservableObject

public final class ObservableObjectPublisher: Publisher {
    public typealias Output = Void
    public typealias Failure = Never
    let list = SubscriberList<Void, Never>()
    public init() {}
    public func send() { list.send(()) }
    public func receive<S: Subscriber>(subscriber: S) where S.Input == Void, S.Failure == Never {
        list.add(subscriber, initial: nil)
    }
}

public protocol ObservableObject: AnyObject {
    associatedtype ObjectWillChangePublisher: Publisher = ObservableObjectPublisher where ObjectWillChangePublisher.Failure == Never
    var objectWillChange: ObjectWillChangePublisher { get }
}

protocol PublishedStorage { var objectPublisher: ObservableObjectPublisher? { get nonmutating set } }

/// Publishers for objects that have no @Published property to hold one.
private final class PublisherTable: @unchecked Sendable {
    static let shared = PublisherTable()
    private struct Entry { weak var object: AnyObject?; let publisher: ObservableObjectPublisher }
    private let lock = NSLock()
    private var entries: [ObjectIdentifier: Entry] = [:]
    func publisher(for object: AnyObject) -> ObservableObjectPublisher {
        lock.withLock {
            if let entry = entries[ObjectIdentifier(object)], entry.object === object { return entry.publisher }
            entries = entries.filter { $0.value.object != nil }
            let entry = Entry(object: object, publisher: ObservableObjectPublisher())
            entries[ObjectIdentifier(object)] = entry
            return entry.publisher
        }
    }
}

extension ObservableObject where ObjectWillChangePublisher == ObservableObjectPublisher {
    public var objectWillChange: ObservableObjectPublisher {
        var fields: [any PublishedStorage] = []
        var mirror: Mirror? = Mirror(reflecting: self)
        while let current = mirror {
            fields += current.children.compactMap { $0.value as? any PublishedStorage }
            mirror = current.superclassMirror
        }
        guard !fields.isEmpty else { return PublisherTable.shared.publisher(for: self) }
        let publisher = fields.lazy.compactMap(\.objectPublisher).first ?? ObservableObjectPublisher()
        for field in fields { field.objectPublisher = publisher }
        return publisher
    }
}

@propertyWrapper
public struct Published<Value>: PublishedStorage {
    final class Box {
        var value: Value
        var objectPublisher: ObservableObjectPublisher?
        let list = SubscriberList<Value, Never>()
        init(_ value: Value) { self.value = value }
    }
    let box: Box
    public init(wrappedValue: Value) { box = Box(wrappedValue) }
    public init(initialValue: Value) { box = Box(initialValue) }

    var objectPublisher: ObservableObjectPublisher? {
        get { box.objectPublisher }
        nonmutating set { box.objectPublisher = newValue }
    }

    @available(*, unavailable, message: "@Published is only available on properties of classes")
    public var wrappedValue: Value {
        get { fatalError() }
        set { fatalError() }
    }
    public static subscript<Owner: AnyObject>(
        _enclosingInstance object: Owner,
        wrapped wrappedKeyPath: ReferenceWritableKeyPath<Owner, Value>,
        storage storageKeyPath: ReferenceWritableKeyPath<Owner, Published<Value>>
    ) -> Value {
        get { object[keyPath: storageKeyPath].box.value }
        set {
            let box = object[keyPath: storageKeyPath].box
            box.objectPublisher?.send()
            box.list.send(newValue)
            box.value = newValue
        }
    }
    public struct Publisher: Combine.Publisher {
        public typealias Output = Value
        public typealias Failure = Never
        let box: Box
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Value, S.Failure == Never {
            box.list.add(subscriber, initial: { box.value })
        }
    }
    public var projectedValue: Publisher { Publisher(box: box) }
}
