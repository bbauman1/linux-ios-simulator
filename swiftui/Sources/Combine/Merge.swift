// Ours, not from OpenCombine, which has no merging of several publishers. Written from Combine's documentation.

extension Publisher {
    public func merge(with other: Self) -> Publishers.MergeMany<Self> { .init(self, other) }
    @_disfavoredOverload public func merge<B: Publisher>(with b: B) -> Publishers.Merge<Self, B> where B.Output == Output, B.Failure == Failure { .init(self, b) }
    public func merge<B: Publisher, C: Publisher>(with b: B, _ c: C) -> Publishers.Merge3<Self, B, C> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure { .init(self, b, c) }
    public func merge<B: Publisher, C: Publisher, D: Publisher>(with b: B, _ c: C, _ d: D) -> Publishers.Merge4<Self, B, C, D> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure { .init(self, b, c, d) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher>(with b: B, _ c: C, _ d: D, _ e: E) -> Publishers.Merge5<Self, B, C, D, E> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure { .init(self, b, c, d, e) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F) -> Publishers.Merge6<Self, B, C, D, E, F> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure { .init(self, b, c, d, e, f) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) -> Publishers.Merge7<Self, B, C, D, E, F, G> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure, G.Output == Output, G.Failure == Failure { .init(self, b, c, d, e, f, g) }
    public func merge<B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher, H: Publisher>(with b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) -> Publishers.Merge8<Self, B, C, D, E, F, G, H> where B.Output == Output, B.Failure == Failure, C.Output == Output, C.Failure == Failure, D.Output == Output, D.Failure == Failure, E.Output == Output, E.Failure == Failure, F.Output == Output, F.Failure == Failure, G.Output == Output, G.Failure == Failure, H.Output == Output, H.Failure == Failure { .init(self, b, c, d, e, f, g, h) }
}

extension Publishers {
    public struct Merge<A: Publisher, B: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public init(_ a: A, _ b: B) { (self.a, self.b) = (a, b) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 2)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
        }
    }
    public struct Merge3<A: Publisher, B: Publisher, C: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public init(_ a: A, _ b: B, _ c: C) { (self.a, self.b, self.c) = (a, b, c) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 3)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
        }
    }
    public struct Merge4<A: Publisher, B: Publisher, C: Publisher, D: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure, D.Output == A.Output, D.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public let d: D
        public init(_ a: A, _ b: B, _ c: C, _ d: D) { (self.a, self.b, self.c, self.d) = (a, b, c, d) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 4)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
            d.subscribe(merger.side(3))
        }
    }
    public struct Merge5<A: Publisher, B: Publisher, C: Publisher, D: Publisher, E: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure, D.Output == A.Output, D.Failure == A.Failure, E.Output == A.Output, E.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public let d: D
        public let e: E
        public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E) { (self.a, self.b, self.c, self.d, self.e) = (a, b, c, d, e) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 5)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
            d.subscribe(merger.side(3))
            e.subscribe(merger.side(4))
        }
    }
    public struct Merge6<A: Publisher, B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure, D.Output == A.Output, D.Failure == A.Failure, E.Output == A.Output, E.Failure == A.Failure, F.Output == A.Output, F.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public let d: D
        public let e: E
        public let f: F
        public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F) { (self.a, self.b, self.c, self.d, self.e, self.f) = (a, b, c, d, e, f) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 6)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
            d.subscribe(merger.side(3))
            e.subscribe(merger.side(4))
            f.subscribe(merger.side(5))
        }
    }
    public struct Merge7<A: Publisher, B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure, D.Output == A.Output, D.Failure == A.Failure, E.Output == A.Output, E.Failure == A.Failure, F.Output == A.Output, F.Failure == A.Failure, G.Output == A.Output, G.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public let d: D
        public let e: E
        public let f: F
        public let g: G
        public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G) { (self.a, self.b, self.c, self.d, self.e, self.f, self.g) = (a, b, c, d, e, f, g) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 7)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
            d.subscribe(merger.side(3))
            e.subscribe(merger.side(4))
            f.subscribe(merger.side(5))
            g.subscribe(merger.side(6))
        }
    }
    public struct Merge8<A: Publisher, B: Publisher, C: Publisher, D: Publisher, E: Publisher, F: Publisher, G: Publisher, H: Publisher>: Publisher where B.Output == A.Output, B.Failure == A.Failure, C.Output == A.Output, C.Failure == A.Failure, D.Output == A.Output, D.Failure == A.Failure, E.Output == A.Output, E.Failure == A.Failure, F.Output == A.Output, F.Failure == A.Failure, G.Output == A.Output, G.Failure == A.Failure, H.Output == A.Output, H.Failure == A.Failure {
        public typealias Output = A.Output
        public typealias Failure = A.Failure
        public let a: A
        public let b: B
        public let c: C
        public let d: D
        public let e: E
        public let f: F
        public let g: G
        public let h: H
        public init(_ a: A, _ b: B, _ c: C, _ d: D, _ e: E, _ f: F, _ g: G, _ h: H) { (self.a, self.b, self.c, self.d, self.e, self.f, self.g, self.h) = (a, b, c, d, e, f, g, h) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: 8)
            a.subscribe(merger.side(0))
            b.subscribe(merger.side(1))
            c.subscribe(merger.side(2))
            d.subscribe(merger.side(3))
            e.subscribe(merger.side(4))
            f.subscribe(merger.side(5))
            g.subscribe(merger.side(6))
            h.subscribe(merger.side(7))
        }
    }
    public struct MergeMany<Upstream: Publisher>: Publisher {
        public typealias Output = Upstream.Output
        public typealias Failure = Upstream.Failure
        public let publishers: [Upstream]
        public init(_ upstream: Upstream...) { publishers = upstream }
        public init<S: Swift.Sequence>(_ upstream: S) where S.Element == Upstream { publishers = Array(upstream) }
        public func receive<S: Subscriber>(subscriber: S) where S.Input == Output, S.Failure == Failure {
            let merger = Merger(subscriber, count: publishers.count)
            for (index, publisher) in publishers.enumerated() { publisher.subscribe(merger.side(index)) }
        }
        public func merge(with other: Upstream) -> MergeMany<Upstream> { .init(publishers + [other]) }
    }
}

/// Passes on what several publishers send. While the subscriber asks for a limited number of values, each publisher is asked
/// for one at a time, and that one waits here until there is demand for it.
private final class Merger<S: Subscriber>: Subscription, @unchecked Sendable {
    private let downstream: S, lock = UnfairRecursiveLock.allocate()
    private var subscriptions: [(any Subscription)?], waiting: [(side: Int, value: S.Input)] = []
    private var demand = Subscribers.Demand.none, running: Int, isOver = false, isDelivering = false
    init(_ downstream: S, count: Int) {
        self.downstream = downstream
        running = count
        subscriptions = Array(repeating: nil, count: count)
        downstream.receive(subscription: self)
        if count == 0 { finish(.finished) }
    }
    deinit { lock.deallocate() }
    func side(_ index: Int) -> Side { Side(merger: self, index: index) }
    private func locked<T>(_ work: () -> T) -> T { lock.lock(); defer { lock.unlock() }; return work() }

    func request(_ more: Subscribers.Demand) {
        let started = locked { () -> [any Subscription] in
            guard !isOver else { return [] }
            let wasUnlimited = demand == .unlimited
            demand += more
            return demand == .unlimited && !wasUnlimited ? subscriptions.compactMap { $0 } : []
        }
        for subscription in started { subscription.request(.unlimited) }
        deliver()
    }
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
        while true {
            let next = locked { () -> (value: S.Input, source: (any Subscription)?)? in
                guard !isOver, demand > .none, !waiting.isEmpty else { isDelivering = false; return nil }
                let first = waiting.removeFirst()
                if demand != .unlimited { demand -= 1 }
                return (first.value, demand == .unlimited ? nil : subscriptions[first.side])
            }
            guard let next else { break }
            let more = downstream.receive(next.value)
            if more > .none { request(more) }
            next.source?.request(.max(1))
        }
        if locked({ running == 0 && waiting.isEmpty && !isOver }) { finish(.finished) }
    }
    private func finish(_ completion: Subscribers.Completion<S.Failure>) {
        guard locked({ isOver ? false : { isOver = true; return true }() }) else { return }
        downstream.receive(completion: completion)
    }

    struct Side: Subscriber {
        typealias Input = S.Input
        typealias Failure = S.Failure
        let merger: Merger, index: Int, combineIdentifier = CombineIdentifier()
        func receive(subscription: any Subscription) {
            let first = merger.locked { () -> Subscribers.Demand? in
                guard !merger.isOver, merger.subscriptions[index] == nil else { return nil }
                merger.subscriptions[index] = subscription
                return merger.demand == .unlimited ? .unlimited : .max(1)
            }
            if let first { subscription.request(first) } else { subscription.cancel() }
        }
        func receive(_ input: Input) -> Subscribers.Demand {
            merger.locked { if !merger.isOver { merger.waiting.append((index, input)) } }
            merger.deliver()
            return .none
        }
        func receive(completion: Subscribers.Completion<Failure>) {
            if case .failure = completion {
                merger.finish(completion)
                return merger.cancel()
            }
            merger.locked { merger.subscriptions[index] = nil; merger.running -= 1 }
            merger.deliver()
        }
    }
}
