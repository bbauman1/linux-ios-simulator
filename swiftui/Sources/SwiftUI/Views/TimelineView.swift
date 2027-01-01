import Foundation

public enum TimelineScheduleMode: Sendable { case normal, lowFrequency }
public protocol TimelineSchedule {
    typealias Mode = TimelineScheduleMode
    associatedtype Entries: Sequence where Entries.Element == Date
    func entries(from startDate: Date, mode: Mode) -> Entries
}
public struct AnimationTimelineSchedule: TimelineSchedule, Sendable {
    let interval: Double, paused: Bool
    public init(minimumInterval: Double? = nil, paused: Bool = false) { (interval, self.paused) = (max(minimumInterval ?? 0, 1 / 60), paused) }
    public func entries(from start: Date, mode: Mode) -> AnySequence<Date> {
        let interval = interval
        return paused ? AnySequence([start]) : AnySequence(sequence(first: start) { $0 + interval })
    }
}
public struct PeriodicTimelineSchedule: TimelineSchedule, Sendable {
    public typealias Entries = AnySequence<Date>
    let start: Date, interval: Double
    public init(from startDate: Date, by interval: Double) { (start, self.interval) = (startDate, max(interval, 0.001)) }
    public func entries(from date: Date, mode: Mode) -> AnySequence<Date> {
        let first = date <= start ? start : start + ((date.timeIntervalSince(start) / interval).rounded(.down) * interval), interval = interval
        return AnySequence(sequence(first: first) { $0 + interval })
    }
}
public struct EveryMinuteTimelineSchedule: TimelineSchedule, Sendable {
    public typealias Entries = AnySequence<Date>
    public init() {}
    public func entries(from date: Date, mode: Mode) -> AnySequence<Date> {
        AnySequence(sequence(first: Date(timeIntervalSinceReferenceDate: (date.timeIntervalSinceReferenceDate / 60).rounded(.down) * 60)) { $0 + 60 })
    }
}
public struct ExplicitTimelineSchedule<Entries: Sequence>: TimelineSchedule where Entries.Element == Date {
    let dates: Entries
    public init(_ dates: Entries) { self.dates = dates }
    public func entries(from startDate: Date, mode: Mode) -> Entries { dates }
}
extension TimelineSchedule where Self == AnimationTimelineSchedule {
    public static var animation: Self { .init() }
    public static func animation(minimumInterval: Double? = nil, paused: Bool = false) -> Self { .init(minimumInterval: minimumInterval, paused: paused) }
}
extension TimelineSchedule where Self == PeriodicTimelineSchedule { public static func periodic(from startDate: Date, by interval: Double) -> Self { .init(from: startDate, by: interval) } }
extension TimelineSchedule where Self == EveryMinuteTimelineSchedule { public static var everyMinute: Self { .init() } }
extension TimelineSchedule { public static func explicit<S: Sequence>(_ dates: S) -> Self where Self == ExplicitTimelineSchedule<S>, S.Element == Date { .init(dates) } }

public typealias TimelineViewDefaultContext = TimelineView<EveryMinuteTimelineSchedule, Never>.Context
/// Makes its content again at the times of a schedule.
public struct TimelineView<Schedule: TimelineSchedule, Content> {
    public struct Context {
        public enum Cadence: Comparable, Hashable, Sendable { case live, seconds, minutes }
        public let date: Date, cadence: Cadence
        /// For screens that are always on, which show old content until then.
        public func invalidateTimelineContent() {}
    }
    let schedule: Schedule, content: (TimelineViewDefaultContext) -> Content
    @State private var date = Date()
}
extension TimelineView: View where Content: View {
    public init(_ schedule: Schedule, @ViewBuilder content: @escaping (TimelineViewDefaultContext) -> Content) { (self.schedule, self.content) = (schedule, content) }
    public var body: some View {
        // Read here, so that each new date runs this body again.
        let now = date
        content(.init(date: now, cadence: schedule is EveryMinuteTimelineSchedule ? .minutes : .live))
            .task(id: String(describing: schedule)) { @MainActor in
                for entry in schedule.entries(from: Date(), mode: .normal) {
                    let wait = entry.timeIntervalSinceNow
                    // Late frames are left out.
                    if wait < -0.5, schedule is AnimationTimelineSchedule { continue }
                    if wait > 0 { try? await Task.sleep(nanoseconds: UInt64(min(wait, 1e8) * 1e9)) }
                    if Task.isCancelled { return }
                    var transaction = Transaction()
                    transaction.isEndless = true
                    if entry != date { withTransaction(transaction) { date = entry } }
                }
            }
    }
}
