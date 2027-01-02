// What apps see of Combine without importing it. tapsim's app builds import this module into every file, so that files which only
// import Foundation can observe and publish, as on iOS. `Future` is left out for apps that have one of their own, `Cancellable` for the picture library Nuke, which has its own, and `Subscription` too: Apple's sample app Food Truck has a type of that
// name, and uses it in files that import SwiftUI and StoreKit without saying which one it means. `Record` belongs to the network library Apollo, and `Subject`
// to the e-book library Readium: a name from here wins over one from a package that a file imports.
@_exported import class Combine.AnyCancellable
@_exported import class Combine.CurrentValueSubject
@_exported import class Combine.ObservableObjectPublisher
@_exported import class Combine.PassthroughSubject
@_exported import enum Combine.Publishers
@_exported import enum Combine.Subscribers
@_exported import enum Combine.Subscriptions
@_exported import protocol Combine.ConnectablePublisher
@_exported import protocol Combine.CustomCombineIdentifierConvertible
@_exported import protocol Combine.ObservableObject
@_exported import protocol Combine.Publisher
@_exported import protocol Combine.Scheduler
@_exported import protocol Combine.SchedulerTimeIntervalConvertible
@_exported import protocol Combine.Subscriber
@_exported import protocol Combine.TopLevelDecoder
@_exported import protocol Combine.TopLevelEncoder
@_exported import struct Combine.AnyPublisher
@_exported import struct Combine.AnySubscriber
@_exported import struct Combine.AsyncPublisher
@_exported import struct Combine.AsyncThrowingPublisher
@_exported import struct Combine.CombineIdentifier
@_exported import struct Combine.Deferred
@_exported import struct Combine.Empty
@_exported import struct Combine.Fail
@_exported import struct Combine.ImmediateScheduler
@_exported import struct Combine.Just
@_exported import struct Combine.Published
