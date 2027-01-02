// OpenCombine has no publisher that collects by time. This one is ours.

extension Publishers {

    /// When `collect(_:options:)` passes on what it has.
    public enum TimeGroupingStrategy<Context: Scheduler> {
        case byTime(Context, Context.SchedulerTimeType.Stride)
        case byTimeOrCount(Context, Context.SchedulerTimeType.Stride, Int)
    }

    public struct CollectByTime<Upstream: Publisher, Context: Scheduler>: Publisher {

        public typealias Output = [Upstream.Output]

        public typealias Failure = Upstream.Failure

        public let upstream: Upstream

        public let strategy: Publishers.TimeGroupingStrategy<Context>

        public let options: Context.SchedulerOptions?

        public init(upstream: Upstream,
                    strategy: Publishers.TimeGroupingStrategy<Context>,
                    options: Context.SchedulerOptions?) {
            self.upstream = upstream
            self.strategy = strategy
            self.options = options
        }

        public func receive<Downstream: Subscriber>(subscriber: Downstream)
            where Downstream.Failure == Failure, Downstream.Input == Output
        {
            upstream.subscribe(Inner(downstream: subscriber, strategy: strategy, options: options))
        }
    }
}

extension Publisher {

    public func collect<Context: Scheduler>(
        _ strategy: Publishers.TimeGroupingStrategy<Context>,
        options: Context.SchedulerOptions? = nil
    ) -> Publishers.CollectByTime<Self, Context> {
        return .init(upstream: self, strategy: strategy, options: options)
    }
}

extension Publishers.CollectByTime {

    private final class Inner<Downstream: Subscriber>: Subscriber, Subscription
        where Downstream.Input == [Upstream.Output], Downstream.Failure == Upstream.Failure
    {
        typealias Input = Upstream.Output

        typealias Failure = Upstream.Failure

        private let downstream: Downstream

        private let scheduler: Context

        private let interval: Context.SchedulerTimeType.Stride

        private let limit: Int?

        private let options: Context.SchedulerOptions?

        private let lock = UnfairLock.allocate()

        private var buffer: [Input] = []

        private var demand = Subscribers.Demand.none

        private var subscription: Subscription?

        private var timer: Cancellable?

        private var finished = false

        init(downstream: Downstream,
             strategy: Publishers.TimeGroupingStrategy<Context>,
             options: Context.SchedulerOptions?) {
            self.downstream = downstream
            self.options = options
            switch strategy {
            case let .byTime(scheduler, interval):
                (self.scheduler, self.interval, limit) = (scheduler, interval, nil)
            case let .byTimeOrCount(scheduler, interval, count):
                (self.scheduler, self.interval, limit) = (scheduler, interval, count)
            }
        }

        deinit {
            lock.deallocate()
        }

        func receive(subscription: Subscription) {
            lock.lock()
            if finished || self.subscription != nil {
                lock.unlock()
                subscription.cancel()
                return
            }
            self.subscription = subscription
            lock.unlock()
            let timer = scheduler.schedule(after: scheduler.now.advanced(by: interval),
                                           interval: interval,
                                           tolerance: scheduler.minimumTolerance,
                                           options: options) { [weak self] in self?.pass() }
            lock.lock()
            let late = finished
            if !late { self.timer = timer }
            lock.unlock()
            if late { timer.cancel() }
            downstream.receive(subscription: self)
            subscription.request(.unlimited)
        }

        func receive(_ input: Input) -> Subscribers.Demand {
            lock.lock()
            if finished {
                lock.unlock()
                return .none
            }
            buffer.append(input)
            guard let limit, buffer.count >= limit, demand > 0 else {
                lock.unlock()
                return .none
            }
            let output = take()
            lock.unlock()
            scheduler.schedule(options: options) { [weak self] in self?.send(output) }
            return .none
        }

        /// Hands on what there is. Without demand it stays, and the next time takes it along.
        private func pass() {
            lock.lock()
            guard !finished, !buffer.isEmpty, demand > 0 else {
                lock.unlock()
                return
            }
            let output = take()
            lock.unlock()
            send(output)
        }

        private func take() -> [Input] {
            let output = buffer
            buffer = []
            demand -= 1
            return output
        }

        private func send(_ output: [Input]) {
            let more = downstream.receive(output)
            lock.lock()
            demand += more
            lock.unlock()
        }

        func receive(completion: Subscribers.Completion<Failure>) {
            lock.lock()
            guard !finished else {
                lock.unlock()
                return
            }
            finished = true
            var rest = buffer
            let timer = self.timer
            (buffer, subscription, self.timer) = ([], nil, nil)
            lock.unlock()
            timer?.cancel()
            if case .failure = completion { rest = [] }
            scheduler.schedule(options: options) { [downstream] in
                if !rest.isEmpty { _ = downstream.receive(rest) }
                downstream.receive(completion: completion)
            }
        }

        func request(_ demand: Subscribers.Demand) {
            lock.lock()
            self.demand += demand
            lock.unlock()
        }

        func cancel() {
            lock.lock()
            finished = true
            let (subscription, timer) = (self.subscription, self.timer)
            (buffer, self.subscription, self.timer) = ([], nil, nil)
            lock.unlock()
            timer?.cancel()
            subscription?.cancel()
        }
    }
}
