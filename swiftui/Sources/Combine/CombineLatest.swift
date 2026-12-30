import Foundation

// The newest value of each of several publishers, sent on whenever one of them changes.

extension Publisher {
    public func combineLatest<B: Publisher>(_ b: B) -> Publishers.CombineLatest<Self, B> where B.Failure == Failure { .init(self, b) }
    public func combineLatest<B: Publisher, T>(_ b: B, _ transform: @escaping (Output, B.Output) -> T) -> Publishers.Map<Publishers.CombineLatest<Self, B>, T> where B.Failure == Failure { combineLatest(b).map { transform($0.0, $0.1) } }
    public func combineLatest<B: Publisher, C: Publisher>(_ b: B, _ c: C) -> Publishers.CombineLatest3<Self, B, C> where B.Failure == Failure, C.Failure == Failure { .init(self, b, c) }
    public func combineLatest<B: Publisher, C: Publisher, T>(_ b: B, _ c: C, _ transform: @escaping (Output, B.Output, C.Output) -> T) -> Publishers.Map<Publishers.CombineLatest3<Self, B, C>, T> where B.Failure == Failure, C.Failure == Failure { combineLatest(b, c).map { transform($0.0, $0.1, $0.2) } }
    public func combineLatest<B: Publisher, C: Publisher, D: Publisher>(_ b: B, _ c: C, _ d: D) -> Publishers.CombineLatest4<Self, B, C, D> where B.Failure == Failure, C.Failure == Failure, D.Failure == Failure { .init(self, b, c, d) }
    public func combineLatest<B: Publisher, C: Publisher, D: Publisher, T>(_ b: B, _ c: C, _ d: D, _ transform: @escaping (Output, B.Output, C.Output, D.Output) -> T) -> Publishers.Map<Publishers.CombineLatest4<Self, B, C, D>, T> where B.Failure == Failure, C.Failure == Failure, D.Failure == Failure { combineLatest(b, c, d).map { transform($0.0, $0.1, $0.2, $0.3) } }
}
extension Publishers {
    public struct CombineLatest<A: Publisher, B: Publisher>: Publisher where B.Failure == A.Failure {
        public typealias Output = (A.Output, B.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B
        public init(_ a: A, _ b: B) { (self.a, self.b) = (a, b) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let latest = Latest(subscriber, count: 2) { ($0[0] as! A.Output, $0[1] as! B.Output) }
            a.subscribe(latest.side(0, A.Output.self))
            b.subscribe(latest.side(1, B.Output.self))
        }
    }
    public struct CombineLatest3<A: Publisher, B: Publisher, C: Publisher>: Publisher where B.Failure == A.Failure, C.Failure == A.Failure {
        public typealias Output = (A.Output, B.Output, C.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C
        public init(_ a: A, _ b: B, _ c: C) { (self.a, self.b, self.c) = (a, b, c) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let latest = Latest(subscriber, count: 3) { ($0[0] as! A.Output, $0[1] as! B.Output, $0[2] as! C.Output) }
            a.subscribe(latest.side(0, A.Output.self))
            b.subscribe(latest.side(1, B.Output.self))
            c.subscribe(latest.side(2, C.Output.self))
        }
    }
    public struct CombineLatest4<A: Publisher, B: Publisher, C: Publisher, D: Publisher>: Publisher where B.Failure == A.Failure, C.Failure == A.Failure, D.Failure == A.Failure {
        public typealias Output = (A.Output, B.Output, C.Output, D.Output)
        public typealias Failure = A.Failure
        public let a: A, b: B, c: C, d: D
        public init(_ a: A, _ b: B, _ c: C, _ d: D) { (self.a, self.b, self.c, self.d) = (a, b, c, d) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let latest = Latest(subscriber, count: 4) { ($0[0] as! A.Output, $0[1] as! B.Output, $0[2] as! C.Output, $0[3] as! D.Output) }
            a.subscribe(latest.side(0, A.Output.self))
            b.subscribe(latest.side(1, B.Output.self))
            c.subscribe(latest.side(2, C.Output.self))
            d.subscribe(latest.side(3, D.Output.self))
        }
    }
}

private final class Latest<S: Subscriber>: Subscription {
    private let lock = UnfairLock.allocate(), downstream: S, make: ([Any]) -> S.Input
    private var values: [Any?], subscriptions: [(any Subscription)?], ended: [Bool]
    /// Results not yet sent. With limited demand only the newest one is kept.
    private var waiting: [S.Input] = [], demand = Subscribers.Demand.none, isOver = false, isDelivering = false
    init(_ downstream: S, count: Int, make: @escaping ([Any]) -> S.Input) {
        (self.downstream, self.make) = (downstream, make)
        values = Array(repeating: nil, count: count)
        subscriptions = Array(repeating: nil, count: count)
        ended = Array(repeating: false, count: count)
        downstream.receive(subscription: self)
    }
    deinit { lock.deallocate() }
    func side<Input>(_ index: Int, _: Input.Type) -> Side<Input> { Side(owner: self, index: index) }
    private func locked<T>(_ work: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return work() }
    func request(_ more: Subscribers.Demand) { locked { demand += more }; deliver() }
    func cancel() {
        let all = locked { () -> [any Subscription] in
            isOver = true
            waiting = []
            defer { subscriptions = subscriptions.map { _ in nil } }
            return subscriptions.compactMap { $0 }
        }
        for subscription in all { subscription.cancel() }
    }
    private func deliver() {
        guard locked({ isDelivering ? false : { isDelivering = true; return true }() }) else { return }
        while let next = locked({ () -> S.Input? in
            guard !isOver, demand > .none, !waiting.isEmpty else { isDelivering = false; return nil }
            if demand != .unlimited { demand -= 1 }
            return waiting.removeFirst()
        }) {
            let more = downstream.receive(next)
            if more > .none { locked { demand += more } }
        }
        // Over when all are, or when one ended without ever having had a value.
        if locked({ waiting.isEmpty && !isOver && (ended.allSatisfy { $0 } || zip(ended, values).contains { $0 && $1 == nil }) }) { finish(.finished) }
    }
    private func finish(_ completion: Subscribers.Completion<S.Failure>) {
        guard locked({ isOver ? false : { isOver = true; return true }() }) else { return }
        downstream.receive(completion: completion)
        cancel()
    }
    struct Side<Input>: Subscriber {
        typealias Failure = S.Failure
        let owner: Latest, index: Int, combineIdentifier = CombineIdentifier()
        func receive(subscription: any Subscription) {
            let isNew = owner.locked { () -> Bool in
                guard !owner.isOver, owner.subscriptions[index] == nil else { return false }
                owner.subscriptions[index] = subscription
                return true
            }
            if isNew { subscription.request(.unlimited) } else { subscription.cancel() }
        }
        func receive(_ input: Input) -> Subscribers.Demand {
            owner.locked {
                guard !owner.isOver else { return }
                owner.values[index] = .some(input)
                let all = owner.values.compactMap { $0 }
                guard all.count == owner.values.count else { return }
                if owner.demand != .unlimited { owner.waiting = [] }
                owner.waiting.append(owner.make(all))
            }
            owner.deliver()
            return .none
        }
        func receive(completion: Subscribers.Completion<Failure>) {
            if case .failure = completion { return owner.finish(completion) }
            owner.locked { owner.ended[index] = true }
            owner.deliver()
        }
    }
}

// MARK: - Values in UserDefaults

import Foundation

extension UserDefaults {
    /// Sends the value now and each time it has changed. On Apple's systems key-value observing does this for any property.
    /// Here it reads the property again after every change of the defaults, so setting an equal value sends nothing.
    public func publisher<Value>(for keyPath: KeyPath<UserDefaults, Value>) -> AnyPublisher<Value, Never> {
        nonisolated(unsafe) let store = self, path = keyPath
        return Deferred {
            NotificationCenter.default.publisher(for: UserDefaults.didChangeNotification, object: store).map { _ in store[keyPath: path] }.prepend(store[keyPath: path])
                .removeDuplicates { old, new in
                    func isEqual<T: Equatable>(_ old: T) -> Bool { old == new as? T }
                    return (old as? any Equatable).map { isEqual($0) } ?? false
                }
        }.eraseToAnyPublisher()
    }
}
