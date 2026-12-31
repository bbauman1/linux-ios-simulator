//
//  DispatchQueue.swift
//
//
//  Created by Sergej Jaskiewicz on 21.08.2019.
//

import Dispatch

// As Apple's. Packages that are built as for Linux see it only here (GRDB 7).
extension DispatchWorkItemFlags: @retroactive @unchecked Sendable {}

extension DispatchQueue {

    public struct OCombine: Scheduler {

        public let queue: DispatchQueue

        public init(_ queue: DispatchQueue) {
            self.queue = queue
        }

        public struct SchedulerTimeType: Strideable, Codable, Hashable {

            public var dispatchTime: DispatchTime

            public init(_ time: DispatchTime) {
                dispatchTime = time
            }

            public func distance(to other: SchedulerTimeType) -> Stride {
                return Stride(dispatchTime.polyfillDistance(to: other.dispatchTime))
            }

            public func advanced(by stride: Stride) -> SchedulerTimeType {
                return stride.magnitude == .max
                    ? .init(.distantFuture)
                    : .init(dispatchTime + stride.timeInterval)
            }

            public func hash(into hasher: inout Hasher) {
                hasher.combine(dispatchTime.rawValue)
            }

            public func encode(to encoder: Encoder) throws {
                var container = encoder.singleValueContainer()
                try container.encode(dispatchTime.uptimeNanoseconds)
            }

            public init(from decoder: Decoder) throws {
                let container = try decoder.singleValueContainer()
                dispatchTime = try .init(uptimeNanoseconds: container.decode(UInt64.self))
            }

            public struct Stride: SchedulerTimeIntervalConvertible,
                                  Comparable,
                                  SignedNumeric,
                                  ExpressibleByFloatLiteral,
                                  Hashable,
                                  Codable {

                public typealias FloatLiteralType = Double

                public typealias IntegerLiteralType = Int

                public typealias Magnitude = Int

                private var _nanoseconds: Int64

                public var magnitude: Int {
                    get {
                        return Int(_nanoseconds)
                    }
                    set {
                        _nanoseconds = Int64(newValue)
                    }
                }

                public var timeInterval: DispatchTimeInterval {
                    return .nanoseconds(magnitude)
                }

                private init(magnitude: Int64) {
                    _nanoseconds = magnitude
                }

                public init(_ timeInterval: DispatchTimeInterval) {
                    switch timeInterval {
                    case .seconds(let seconds):
                        self = .seconds(seconds)
                    case .milliseconds(let milliseconds):
                        self = .milliseconds(milliseconds)
                    case .microseconds(let microseconds):
                        self = .microseconds(microseconds)
                    case .nanoseconds(let nanoseconds):
                        self = .nanoseconds(nanoseconds)
// This dance is to avoid the warning 'default will never be executed'
// on non-Darwin platforms.
// There really shouldn't be a warning.
// See https://forums.swift.org/t/unknown-default-produces-a-warning-on-linux-with-non-frozen-enum/31687
//
// Thanks to Jeremy David Giesbrecht for suggesting this workaround.
#if canImport(Darwin)
                    case .never:
                        self = .nanoseconds(.max)
                    @unknown default:
                        self.init(__guessFromUnknown: timeInterval)
#else
                    default:
                        if case .never = timeInterval {
                            self = .nanoseconds(.max)
                        } else {
                            self.init(__guessFromUnknown: timeInterval)
                        }
#endif
                    }
                }

                public // testable
                init(__guessFromUnknown timeInterval: DispatchTimeInterval) {
                    // Let's take some reference time,
                    // add `timeInterval` to it, take the `rawValue` from the result
                    // and subtract the `rawValue` of the reference time.
                    //
                    // We won't be able to provide the exact implementation though,
                    // because something will definitely overflow.
                    //
                    // However, we can try to support as wide a range of values
                    // as possible.
                    //
                    // By trial and error I got that the `rawValue` of `UInt64.max / 13`
                    // gives us probably the widest range of supported values:
                    // from `Int.min / 6.5` to `Int.max / 2.889` nanoseconds.
                    // That's with Int being 64 bits. Since here only UInt64 can overflow,
                    // when Int is 32 bits, we don't have this issue.
                    // It should be more than enough.

                    let referenceTime = DispatchTime(uptimeNanoseconds: .max / 13)
                    self = SchedulerTimeType(referenceTime)
                        .distance(to: SchedulerTimeType(referenceTime + timeInterval))
                }

                public init(floatLiteral value: Double) {
                    self = .seconds(value)
                }

                public init(integerLiteral value: Int) {
                    self = .seconds(value)
                }

                public init?<Source: BinaryInteger>(exactly source: Source) {
                    guard let value = Int(exactly: source) else { return nil }
                    self = .seconds(value)
                }

                public static func < (lhs: Stride, rhs: Stride) -> Bool {
                    return lhs._nanoseconds < rhs._nanoseconds
                }

                public static func * (lhs: Stride, rhs: Stride) -> Stride {
                    return Stride(magnitude: 0)
                }

                public static func + (lhs: Stride, rhs: Stride) -> Stride {
                    return Stride(magnitude: lhs._nanoseconds + rhs._nanoseconds)
                }

                public static func - (lhs: Stride, rhs: Stride) -> Stride {
                    return Stride(magnitude: lhs._nanoseconds - rhs._nanoseconds)
                }

                public static func -= (lhs: inout Stride, rhs: Stride) {
                    lhs._nanoseconds -= rhs._nanoseconds
                }

                public static func *= (lhs: inout Stride, rhs: Stride) {
                    lhs._nanoseconds = 0
                }

                public static func += (lhs: inout Stride, rhs: Stride) {
                    lhs._nanoseconds += rhs._nanoseconds
                }

                public static func seconds(_ value: Double) -> Stride {
                    let nanoseconds = value * 1_000_000_000
                    if nanoseconds >= Double(Int64.max) {
                        return Stride(magnitude: .max)
                    }
                    if nanoseconds <= Double(Int64.min) {
                        return Stride(magnitude: .min)
                    }
                    return Stride(magnitude: Int64(nanoseconds))
                }

                public static func seconds(_ value: Int) -> Stride {
                    return Stride(magnitude: clampedIntProduct(Int64(value),
                                                               1_000_000_000))
                }

                public static func milliseconds(_ value: Int) -> Stride {
                    return Stride(magnitude: clampedIntProduct(Int64(value), 1_000_000))
                }

                public static func microseconds(_ value: Int) -> Stride {
                    return Stride(magnitude: clampedIntProduct(Int64(value), 1_000))
                }

                public static func nanoseconds(_ value: Int) -> Stride {
                    return Stride(magnitude: Int64(value))
                }
            }
        }

        public struct SchedulerOptions {

            public var qos: DispatchQoS

            public var flags: DispatchWorkItemFlags

            public var group: DispatchGroup?

            public init(qos: DispatchQoS = .unspecified,
                        flags: DispatchWorkItemFlags = [],
                        group: DispatchGroup? = nil) {
                self.qos = qos
                self.flags = flags
                self.group = group
            }
        }

        public var minimumTolerance: SchedulerTimeType.Stride {
            return .nanoseconds(0)
        }

        public var now: SchedulerTimeType {
            return .init(.now())
        }

        public func schedule(options: SchedulerOptions?,
                             _ action: @escaping () -> Void) {
            let options = options ?? SchedulerOptions()
            queue.async(group: options.group,
                        qos: options.qos,
                        flags: options.flags,
                        execute: action)
        }

        public func schedule(after date: SchedulerTimeType,
                             tolerance: SchedulerTimeType.Stride,
                             options: SchedulerOptions?,
                             _ action: @escaping () -> Void) {
            let options = options ?? SchedulerOptions()
            queue.asyncAfter(deadline: date.dispatchTime,
                             qos: options.qos,
                             flags: options.flags,
                             execute: action)
        }

        public func schedule(after date: SchedulerTimeType,
                             interval: SchedulerTimeType.Stride,
                             tolerance: SchedulerTimeType.Stride,
                             options: SchedulerOptions?,
                             _ action: @escaping () -> Void) -> Cancellable {
            let options = options ?? SchedulerOptions()
            let timer = DispatchSource.makeTimerSource(queue: queue)
            timer.setEventHandler(qos: options.qos,
                                  flags: options.flags,
                                  handler: action)
            timer.schedule(deadline: date.dispatchTime,
                           repeating: interval.timeInterval,
                           leeway: tolerance.timeInterval)
            timer.resume()
            return AnyCancellable(timer.cancel)
        }
    }

    public var ocombine: OCombine {
        return OCombine(self)
    }
}

#if true
extension DispatchQueue: Combine.Scheduler {

    public typealias SchedulerOptions = OCombine.SchedulerOptions

    public typealias SchedulerTimeType = OCombine.SchedulerTimeType

    public var minimumTolerance: OCombine.SchedulerTimeType.Stride {
        return ocombine.minimumTolerance
    }

    public var now: OCombine.SchedulerTimeType {
        return ocombine.now
    }

    public func schedule(options: OCombine.SchedulerOptions?,
                         _ action: @escaping () -> Void) {
        ocombine.schedule(options: options, action)
    }

    public func schedule(after date: OCombine.SchedulerTimeType,
                         tolerance: OCombine.SchedulerTimeType.Stride,
                         options: OCombine.SchedulerOptions?,
                         _ action: @escaping () -> Void) {
        ocombine.schedule(after: date, tolerance: tolerance, options: options, action)
    }

    public func schedule(after date: OCombine.SchedulerTimeType,
                         interval: OCombine.SchedulerTimeType.Stride,
                         tolerance: OCombine.SchedulerTimeType.Stride,
                         options: OCombine.SchedulerOptions?,
                         _ action: @escaping () -> Void) -> Cancellable {
        return ocombine.schedule(after: date,
                                 interval: interval,
                                 tolerance: tolerance,
                                 options: options,
                                 action)
    }
}
#endif

// This function is taken from swift-corelibs-libdispatch:
// https://github.com/apple/swift-corelibs-libdispatch/blob/c992dacf3ca114806e6ac9ffc9113b19255be9fe/src/swift/Time.swift#L134-L144
//
// Returns m1 * m2, clamped to the range [Int64.min, Int64.max].
// Because of the way this function is used, we can always assume
// that m2 > 0.
private func clampedIntProduct(_ lhs: Int64, _ rhs: Int64) -> Int64 {
    assert(rhs > 0, "multiplier must be positive")
    let (result, overflow) = lhs.multipliedReportingOverflow(by: rhs)
    if overflow {
        return lhs > 0 ? .max : .min
    }
    return result
}

extension DispatchTime {

    fileprivate func polyfillDistance(to other: DispatchTime) -> DispatchTimeInterval {
#if canImport(Darwin) && compiler(>=5.1)
        if #available(macOS 12.0, iOS 15.0, watchOS 8.0, tvOS 15.0, *) {
            return distance(to: other)
        }
#endif
        let start = rawValue
        let end = other.rawValue
        if end >= start {
            let result = end &- start
            if result > UInt64(Int.max) {
                return .never
            } else {
                return .nanoseconds(Int(result))
            }
        } else {
            let result = start &- end
            if result > UInt64(Int.max) {
                return .never
            } else {
                return .nanoseconds(-Int(result))
            }
        }
    }
}
