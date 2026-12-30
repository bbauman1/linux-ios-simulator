import Foundation

// Texts that change by themselves: `Text(date, style: .timer)`, `.relative` and `.offset`, and `Text(timerInterval:)`.

struct TimerInterval: Equatable, Sendable {
    let range: ClosedRange<Date>, pause: Date?, countsDown: Bool, showsHours: Bool
    private func seconds(at now: Date) -> Double {
        let now = min(max(min(now, pause ?? now), range.lowerBound), range.upperBound)
        // A countdown shows a second until it is over, so that it starts at the full time and reaches zero at the end.
        return countsDown ? range.upperBound.timeIntervalSince(now).rounded(.up) : now.timeIntervalSince(range.lowerBound).rounded(.down)
    }
    func text(at now: Date) -> String { LiveDate.clock(Int(seconds(at: now)), showsHours: showsHours) }
    func nextChange(after now: Date) -> Date? {
        guard pause.map({ $0 > now }) ?? true, now < range.upperBound else { return nil }
        if now < range.lowerBound { return range.lowerBound }
        return LiveDate.nextSecond(of: countsDown ? range.upperBound : range.lowerBound, after: now)
    }
}
enum LiveDate {
    static func clock(_ seconds: Int, showsHours: Bool = true) -> String {
        let s = max(0, seconds)
        return showsHours && s >= 3600 ? String(format: "%d:%02d:%02d", s / 3600, s / 60 % 60, s % 60) : String(format: "%d:%02d", s / 60, s % 60)
    }
    /// The next moment that is a whole number of seconds away from `date`.
    static func nextSecond(of date: Date, after now: Date) -> Date {
        let past = now.timeIntervalSince(date)
        return date.addingTimeInterval((past + 0.001).rounded(.down) + 1)
    }
    static func text(_ date: Date, _ style: Text.DateStyle, _ env: EnvironmentValues, now: Date) -> String {
        let seconds = Int(abs(date.timeIntervalSince(now)).rounded(.down))
        if style == .timer { return clock(seconds) }
        // "2 hr, 32 min" for .relative and "+2 hours" for .offset
        let isShort = style == .relative, count = isShort ? 2 : 1, text: String
        var calendar = env.calendar
        calendar.timeZone = env.timeZone
        let long = calendar.dateComponents([.year, .month, .day], from: min(date, now), to: max(date, now)), years = long.year ?? 0, months = long.month ?? 0
        if years > 0 || months > 0 {
            // Foundation for Linux has no names for these in other languages.
            let parts = [(years, isShort ? "yr" : "year"), (months, isShort ? "mth" : "month"), (long.day ?? 0, "day")].filter { $0.0 > 0 }.prefix(count)
            text = parts.map { "\($0) \($1)" + ($0 == 1 || $1 == "yr" ? "" : "s") }.joined(separator: ", ")
        } else {
            text = Duration.seconds(seconds).formatted(.units(allowed: [.days, .hours, .minutes, .seconds], width: isShort ? .abbreviated : .wide, maximumUnitCount: count, fractionalPart: .hide(rounded: .down)).locale(env.locale))
        }
        return style == .offset ? (date > now ? "-" : "+") + text : text
    }
}
extension Text {
    /// When this text says something else, if it changes by itself.
    func nextChange(after now: Date) -> Date? {
        switch storage {
        case .date(let date, let style): style == .time || style == .date ? nil : LiveDate.nextSecond(of: date, after: now)
        case .timer(let timer): timer.nextChange(after: now)
        case .live(let value): value.nextChange(after: now)
        case .concat(let a, let b): [a.nextChange(after: now), b.nextChange(after: now)].compactMap { $0 }.min()
        case .localized(let key, _, _): key.texts.compactMap { $0.nextChange(after: now) }.min()
        default: nil
        }
    }
}
/// Builds a text's item again at the time it changes.
@MainActor final class LiveTextClock {
    private var next: Date?, task: Task<Void, Never>?
    func follow(_ date: Date?, _ node: LeafNode) {
        guard date != next else { return }
        next = date
        task?.cancel()
        task = date.map { date in
            Task { [weak node] in
                try? await Task.sleep(nanoseconds: UInt64(max(0, min(date.timeIntervalSinceNow, 1e8)) * 1e9))
                guard !Task.isCancelled, let node, node.isMounted else { return }
                next = nil
                node.invalidateLayout()
                node.host.layoutAgain()
            }
        }
    }
    deinit { task?.cancel() }
}
