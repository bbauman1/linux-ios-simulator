import Foundation
// Texts of a value that changes as time goes by, in a format of the app's or in one of SwiftUI's.

/// A value that depends on the time.
public struct TimeDataSource<Value>: Sendable {
    /// What it counts from, to tell it from others.
    let anchor: [Date], value: @Sendable (Date) -> Value
}
extension TimeDataSource where Value == Date { public static var currentDate: Self { .init(anchor: []) { $0 } } }
extension TimeDataSource where Value == Range<Date> {
    public static func dateRange(startingAt date: Date) -> Self { .init(anchor: [date]) { date..<max(date, $0) } }
    public static func dateRange(endingAt date: Date) -> Self { .init(anchor: [date, date]) { min(date, $0)..<date } }
}
extension TimeDataSource where Value == Duration { public static func durationOffset(to date: Date) -> Self { .init(anchor: [date]) { .seconds($0.timeIntervalSince(date)) } } }

struct LiveValue: Equatable, Sendable {
    let anchor: [Date], format: any Equatable & Sendable, make: @Sendable (Date) -> AttributedString, next: @Sendable (Date) -> Date?
    static func == (a: Self, b: Self) -> Bool { a.anchor == b.anchor && valuesMatch(a.format, b.format) }
    func text(at now: Date) -> AttributedString { make(now) }
    func nextChange(after now: Date) -> Date? { next(now) }
}
/// A format that knows when its text changes.
private protocol ChangingFormat { func nextChange(after now: Date) -> Date? }
extension Text {
    nonisolated public init<V, F: FormatStyle>(_ source: TimeDataSource<V>, format: F) where V == F.FormatInput, F.FormatOutput == AttributedString { self.init(source, format) { $0 } }
    nonisolated public init<V, F: FormatStyle>(_ source: TimeDataSource<V>, format: F) where V == F.FormatInput, F.FormatOutput == String { self.init(source, format) { AttributedString($0) } }
    nonisolated private init<V, F: FormatStyle>(_ source: TimeDataSource<V>, _ format: F, _ text: @escaping @Sendable (F.FormatOutput) -> AttributedString) where V == F.FormatInput {
        nonisolated(unsafe) let format = format
        self.init(storage: .live(LiveValue(anchor: source.anchor, format: Unchecked(format), make: { text(format.format(source.value($0))) }, next: { now in
            if let own = format as? any ChangingFormat { return own.nextChange(after: now) }
            // Other formats don't say when they change. Most show whole seconds. One that shows less has another text within a second.
            let second = now.timeIntervalSinceReferenceDate.rounded(.down)
            let texts = Set([0.05, 0.2, 0.35, 0.5].map { text(format.format(source.value(Date(timeIntervalSinceReferenceDate: second + $0)))) })
            return texts.count > 2 ? now.addingTimeInterval(1 / 30) : Date(timeIntervalSinceReferenceDate: second + 1)
        })))
    }
    @_disfavoredOverload nonisolated public init<F: FormatStyle>(_ input: F.FormatInput, format: F) where F.FormatInput: Equatable, F.FormatOutput == AttributedString { self.init(storage: .attributed(format.format(input))) }
}
private struct Unchecked<T: Equatable>: Equatable, @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

/// The formats of SwiftUI for times that go by.
public enum SystemFormatStyle: Sendable {
    /// Counts up from a date, with hundredths of a second.
    public struct Stopwatch: FormatStyle, Hashable, Sendable {
        let start: Date, showsHours: Bool, maxFieldCount: Int, maxPrecision: Double
        public init(startingAt startDate: Date, showsHours: Bool = true, maxFieldCount: Int = 4, maxPrecision: Duration = .milliseconds(10)) {
            (start, self.showsHours, self.maxFieldCount, self.maxPrecision) = (startDate, showsHours, maxFieldCount, maxPrecision.inSeconds)
        }
        public func format(_ value: Date) -> AttributedString {
            AttributedString(Clock.text(max(0, value.timeIntervalSince(start)), showsHours, maxFieldCount, maxPrecision, padsFirst: true))
        }
    }
    /// Counts through a range and stands still at its end.
    public struct Timer: FormatStyle, Hashable, Sendable {
        let range: Range<Date>, countsDown: Bool, showsHours: Bool, maxFieldCount: Int, maxPrecision: Double
        public init(countingDownIn interval: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) {
            (range, countsDown, self.showsHours, self.maxFieldCount, self.maxPrecision) = (interval, true, showsHours, maxFieldCount, maxPrecision.inSeconds)
        }
        public init(countingUpIn interval: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) {
            (range, countsDown, self.showsHours, self.maxFieldCount, self.maxPrecision) = (interval, false, showsHours, maxFieldCount, maxPrecision.inSeconds)
        }
        public func format(_ value: Date) -> AttributedString {
            let now = min(max(value, range.lowerBound), range.upperBound), step = max(maxPrecision, 0.01)
            // A countdown shows a step until it is over.
            let seconds = countsDown ? ((range.upperBound.timeIntervalSince(now) / step) - 1e-6).rounded(.up) * step : now.timeIntervalSince(range.lowerBound)
            return AttributedString(Clock.text(max(0, seconds), showsHours, maxFieldCount, maxPrecision, padsFirst: false))
        }
    }
    /// How long ago an anchor was, such as "2 days, 3 hours".
    public struct DateOffset: FormatStyle, Hashable, Sendable {
        let anchor: Date, fields: Set<Date.ComponentsFormatStyle.Field>, maxFieldCount: Int, sign: NumberFormatStyleConfiguration.SignDisplayStrategy
        var calendar = Calendar.autoupdatingCurrent, locale = Locale.autoupdatingCurrent
        public init(to anchor: Date, allowedFields: Set<Date.ComponentsFormatStyle.Field> = [.year, .month, .day, .hour, .minute, .second], maxFieldCount: Int = 2, sign: NumberFormatStyleConfiguration.SignDisplayStrategy = .automatic) {
            (self.anchor, fields, self.maxFieldCount, self.sign) = (anchor, allowedFields, maxFieldCount, sign)
        }
        public func calendar(_ calendar: Calendar) -> Self { var copy = self; copy.calendar = calendar; return copy }
        public func locale(_ locale: Locale) -> Self { var copy = self; copy.locale = locale; return copy }
        public func format(_ value: Date) -> AttributedString {
            let isBefore = value < anchor, past = abs(value.timeIntervalSince(anchor)) + 1e-6, mark: String
            if isBefore { mark = sign == .never ? "" : "\u{2212}" } else { mark = past >= 1 && (sign == .always(includingZero: false) || sign == .always()) ? "+" : "" }
            if fields == [.minute, .second], maxFieldCount == 2 { return AttributedString(mark + Clock.text(past, false, 2, 1, padsFirst: false)) }
            if fields == [.hour, .minute, .second], maxFieldCount == 3 { return AttributedString(mark + Clock.text(past, true, 3, 1, padsFirst: false)) }
            let (from, to) = isBefore ? (value, anchor) : (anchor, value)
            let order: [(Date.ComponentsFormatStyle.Field, Calendar.Component)] = [(.year, .year), (.month, .month), (.week, .weekOfMonth), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second)]
            let used = order.filter { fields.contains($0.0) }.map(\.1), parts = calendar.dateComponents(Set(used), from: from, to: to.addingTimeInterval(1e-6))
            let shown = used.map { ($0, parts.value(for: $0) ?? 0) }.drop { $0.1 == 0 }.prefix(max(maxFieldCount, 1)).filter { $0.1 != 0 }
            let text = (shown.isEmpty ? used.suffix(1).map { ($0, 0) } : shown).map { name($0.0, $0.1) }.joined(separator: ", ")
            return AttributedString(mark + text)
        }
        private func name(_ unit: Calendar.Component, _ count: Int) -> String {
            func units(_ allowed: Duration.UnitsFormatStyle.Unit, _ seconds: Int) -> String {
                Duration.seconds(count * seconds).formatted(.units(allowed: [allowed], width: .wide, zeroValueUnits: .show(length: 1)).locale(locale))
            }
            switch unit {
            case .weekOfMonth: return units(.weeks, 604_800)
            case .day: return units(.days, 86_400)
            case .hour: return units(.hours, 3600)
            case .minute: return units(.minutes, 60)
            case .second: return units(.seconds, 1)
            // Foundation for Linux has no names for these in other languages.
            default: return "\(count) \(unit == .year ? "year" : "month")\(count == 1 ? "" : "s")"
            }
        }
    }
    /// Names a date as people would: "in 5 minutes", "tomorrow", "Monday, June 3".
    public struct DateReference: FormatStyle, Hashable, Sendable {
        let date: Date, fields: Set<Date.RelativeFormatStyle.Field>, maxFieldCount: Int, threshold: Date.RelativeFormatStyle.Field
        var calendar = Calendar.autoupdatingCurrent, locale = Locale.autoupdatingCurrent
        public init(to date: Date, allowedFields: Set<Date.RelativeFormatStyle.Field> = [.year, .month, .day, .hour, .minute], maxFieldCount: Int = 2, thresholdField: Date.RelativeFormatStyle.Field = .day) {
            (self.date, fields, self.maxFieldCount, threshold) = (date, allowedFields, maxFieldCount, thresholdField)
        }
        public func calendar(_ calendar: Calendar) -> Self { var copy = self; copy.calendar = calendar; return copy }
        public func locale(_ locale: Locale) -> Self { var copy = self; copy.locale = locale; return copy }
        public func format(_ value: Date) -> AttributedString {
            let isFuture = date > value, (from, to) = isFuture ? (value, date) : (date, value), passed = calendar.dateComponents([.year, .month], from: from, to: to)
            let isFar: Bool = switch threshold {
            case .year: false
            case .month: (passed.year ?? 0) > 0
            case .day, .week: (passed.year ?? 0) > 0 || (passed.month ?? 0) > 0
            default: !calendar.isDate(date, inSameDayAs: value)
            }
            if isFar {
                var style = Date.FormatStyle(locale: locale, calendar: calendar, timeZone: calendar.timeZone)
                if calendar.component(.year, from: date) == calendar.component(.year, from: value) {
                    style = style.month(.wide).day()
                    if maxFieldCount >= 2 { style = style.weekday(.wide) }
                } else {
                    style = style.year()
                    if maxFieldCount >= 2 { style = style.month(.wide) }
                    if maxFieldCount >= 3 { style = style.day() }
                }
                return AttributedString(style.format(date))
            }
            var style = Date.AnchoredRelativeFormatStyle(anchor: date, presentation: .named, unitsStyle: .wide, locale: locale, calendar: calendar)
            style.allowedFields = fields
            return AttributedString(style.format(value))
        }
    }
}
private enum Clock {
    /// Minutes and seconds, with hours or parts of a second where they fit.
    static func text(_ seconds: Double, _ showsHours: Bool, _ maxFields: Int, _ precision: Double, padsFirst: Bool) -> String {
        if precision >= 60 {
            let minutes = Int(seconds / 60 + 1e-6), hours = showsHours ? minutes / 60 : 0
            return hours > 0 ? hours == 1 ? "1 hour" : "\(hours) hours" : minutes == 1 ? "1 minute" : "\(minutes) minutes"
        }
        let digits = precision >= 1 ? 0 : precision >= 0.1 ? 1 : precision >= 0.01 ? 2 : 3, unit = [1, 10, 100, 1000][digits]
        let whole = Int((seconds * Double(unit) + 1e-6).rounded(.down)), s = whole / unit, hasHours = showsHours && s >= 3600
        func two(_ n: Int) -> String { n < 10 ? "0\(n)" : "\(n)" }
        let first = hasHours ? s / 3600 : s / 60
        var text = padsFirst && !(hasHours && maxFields <= 2) ? two(first) : "\(first)", fields = 1
        for part in hasHours ? [s / 60 % 60, s % 60] : [s % 60] where fields < maxFields { text += ":" + two(part); fields += 1 }
        if digits > 0, fields == (hasHours ? 3 : 2), fields < maxFields { text += "." + String(repeating: "0", count: digits - "\(whole % unit)".count) + "\(whole % unit)" }
        return text
    }
}
extension Duration { fileprivate var inSeconds: Double { Double(components.seconds) + Double(components.attoseconds) / 1e18 } }
extension SystemFormatStyle.Stopwatch: ChangingFormat {
    fileprivate func nextChange(after now: Date) -> Date? {
        if now < start { return start }
        let step = max(maxPrecision >= 60 ? 60 : maxFieldCount <= 2 ? 1 : maxPrecision, 1 / 60)
        return start.addingTimeInterval(((now.timeIntervalSince(start) / step + 1e-3).rounded(.down) + 1) * step)
    }
}
extension SystemFormatStyle.Timer: ChangingFormat {
    fileprivate func nextChange(after now: Date) -> Date? {
        if now < range.lowerBound { return range.lowerBound }
        guard now < range.upperBound else { return nil }
        let step = max(maxPrecision, 1 / 60), end = countsDown ? range.upperBound : range.lowerBound
        return end.addingTimeInterval(((now.timeIntervalSince(end) / step + 1e-3).rounded(.down) + 1) * step)
    }
}
extension SystemFormatStyle.DateOffset: ChangingFormat { fileprivate func nextChange(after now: Date) -> Date? { LiveDate.nextSecond(of: anchor, after: now) } }
extension SystemFormatStyle.DateReference: ChangingFormat { fileprivate func nextChange(after now: Date) -> Date? { LiveDate.nextSecond(of: date, after: now) } }
extension FormatStyle where Self == SystemFormatStyle.Stopwatch {
    public static func stopwatch(startingAt startDate: Date, showsHours: Bool = true, maxFieldCount: Int = 4, maxPrecision: Duration = .milliseconds(10)) -> Self { .init(startingAt: startDate, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
}
extension FormatStyle where Self == SystemFormatStyle.Timer {
    public static func timer(countingDownIn interval: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) -> Self { .init(countingDownIn: interval, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
    public static func timer(countingUpIn interval: Range<Date>, showsHours: Bool = true, maxFieldCount: Int = 3, maxPrecision: Duration = .seconds(1)) -> Self { .init(countingUpIn: interval, showsHours: showsHours, maxFieldCount: maxFieldCount, maxPrecision: maxPrecision) }
}
extension FormatStyle where Self == SystemFormatStyle.DateOffset {
    public static func offset(to anchor: Date, allowedFields: Set<Date.ComponentsFormatStyle.Field> = [.year, .month, .day, .hour, .minute, .second], maxFieldCount: Int = 2, sign: NumberFormatStyleConfiguration.SignDisplayStrategy = .automatic) -> Self { .init(to: anchor, allowedFields: allowedFields, maxFieldCount: maxFieldCount, sign: sign) }
}
extension FormatStyle where Self == SystemFormatStyle.DateReference {
    public static func reference(to date: Date, allowedFields: Set<Date.RelativeFormatStyle.Field> = [.year, .month, .day, .hour, .minute], maxFieldCount: Int = 2, thresholdField: Date.RelativeFormatStyle.Field = .day) -> Self { .init(to: date, allowedFields: allowedFields, maxFieldCount: maxFieldCount, thresholdField: thresholdField) }
}
