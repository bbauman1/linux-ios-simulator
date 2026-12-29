//
//  NotificationCenter.swift
//  
//
//  Created by Sergej Jaskiewicz on 10.10.2019.
//

import Foundation

extension NotificationCenter {

    public struct OCombine {

        public let center: NotificationCenter

        public init(_ center: NotificationCenter) {
            self.center = center
        }

        public struct Publisher: Combine.Publisher {

            public typealias Output = Notification

            public typealias Failure = Never

            public let center: NotificationCenter

            public let name: Notification.Name

            public let object: AnyObject?

            public init(center: NotificationCenter,
                        name: Notification.Name,
                        object: AnyObject? = nil) {
                self.center = center
                self.name = name
                self.object = object
            }

            public func receive<Downstream: Subscriber>(subscriber: Downstream)
                where Downstream.Failure == Never, Downstream.Input == Notification
            {
                let subscription = Notification.Subscription(center: center,
                                                             name: name,
                                                             object: object,
                                                             downstream: subscriber)
                subscriber.receive(subscription: subscription)
            }
        }

        public func publisher(for name: Notification.Name,
                              object: AnyObject? = nil) -> Publisher {
            return .init(center: center, name: name, object: object)
        }
    }

#if true
    public typealias Publisher = OCombine.Publisher
#endif
}

extension NotificationCenter {

    public var ocombine: OCombine { return .init(self) }

#if true
    public func publisher(for name: Notification.Name,
                          object: AnyObject? = nil) -> OCombine.Publisher {
        return ocombine.publisher(for: name, object: object)
    }
#endif
}

extension NotificationCenter.OCombine.Publisher: Equatable {
    public static func == (lhs: NotificationCenter.OCombine.Publisher,
                           rhs: NotificationCenter.OCombine.Publisher) -> Bool {
        return lhs.center == rhs.center &&
               lhs.name == rhs.name &&
               lhs.object === rhs.object
    }
}

extension Notification {
    fileprivate final class Subscription<Downstream: Subscriber>
        : Combine.Subscription,
          CustomStringConvertible,
          CustomReflectable,
          CustomPlaygroundDisplayConvertible
        where Downstream.Input == Notification, Downstream.Failure == Never
    {
        private let lock = UnfairLock.allocate()

        fileprivate let downstreamLock = UnfairRecursiveLock.allocate()

        fileprivate var demand = Subscribers.Demand.none

        private var center: NotificationCenter?

        private let name: Name

        private var object: AnyObject?

        private var observation: AnyObject?

        fileprivate init(center: NotificationCenter,
                         name: Notification.Name,
                         object: AnyObject?,
                         downstream: Downstream) {
            self.center = center
            self.name = name
            self.object = object
            self.observation = center
                .addObserver(forName: name, object: object, queue: nil) { [weak self] in
                    self?.didReceiveNotification($0, downstream: downstream)
                }
        }

        deinit {
            lock.deallocate()
            downstreamLock.deallocate()
        }

        private func didReceiveNotification(_ notification: Notification,
                                            downstream: Downstream) {
            lock.lock()
            guard demand > 0 else {
                lock.unlock()
                return
            }
            demand -= 1
            lock.unlock()
            downstreamLock.lock()
            let newDemand = downstream.receive(notification)
            downstreamLock.unlock()
            lock.lock()
            demand += newDemand
            lock.unlock()
        }

        func request(_ demand: Subscribers.Demand) {
            lock.lock()
            self.demand += demand
            lock.unlock()
        }

        func cancel() {
            lock.lock()
            guard let center = self.center.take(),
                  let observation = self.observation.take()
            else {
                lock.unlock()
                return
            }
            self.object = nil
            lock.unlock()
            center.removeObserver(observation)
        }

        fileprivate var description: String { return "NotificationCenter Observer" }

        fileprivate var customMirror: Mirror {
            lock.lock()
            defer { lock.unlock() }
            let children: [Mirror.Child] = [
                ("center", center as Any),
                ("name", name),
                ("object", object as Any),
                ("demand", demand)
            ]
            return Mirror(self, children: children)
        }

        fileprivate var playgroundDescription: Any { return description }
    }
}
