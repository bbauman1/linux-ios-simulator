import Foundation

extension Date {
  /// Writes how long a range of dates is, such as "2 hr, 10 min". Foundation for Linux has an empty type of Apple's name, so
  /// the rewriter gives apps this one instead.
  public struct _ComponentsFormatStyle: Foundation.FormatStyle {
    public typealias Field = Date.ComponentsFormatStyle.Field
    private static let units: [(Field, NSCalendar.Unit)] = [(.year, .year), (.month, .month), (.week, .weekOfMonth), (.day, .day), (.hour, .hour), (.minute, .minute), (.second, .second)]
    public struct Style: Hashable, Codable, Sendable {
      let raw: Int
      public static let wide = Self(raw: DateComponentsFormatter.UnitsStyle.full.rawValue), abbreviated = Self(raw: DateComponentsFormatter.UnitsStyle.short.rawValue)
      public static let condensedAbbreviated = Self(raw: DateComponentsFormatter.UnitsStyle.brief.rawValue), narrow = Self(raw: DateComponentsFormatter.UnitsStyle.abbreviated.rawValue)
      public static let spellOut = Self(raw: DateComponentsFormatter.UnitsStyle.spellOut.rawValue)
    }
    public var style: Style, locale: Locale, calendar: Calendar, fields: Set<Field>?
    public init(style: Style, locale: Locale = .autoupdatingCurrent, calendar: Calendar = .autoupdatingCurrent, fields: Set<Field>? = nil) {
      (self.style, self.locale, self.calendar, self.fields) = (style, locale, calendar, fields)
    }
    public func locale(_ locale: Locale) -> Self { var new = self; new.locale = locale; return new }
    public func calendar(_ calendar: Calendar) -> Self { var new = self; new.calendar = calendar; return new }
    public func format(_ range: Range<Date>) -> String {
      let formatter = DateComponentsFormatter()
      formatter.unitsStyle = .init(rawValue: style.raw)!
      formatter.calendar = calendar; formatter.calendar?.locale = locale
      formatter.zeroFormattingBehavior = .dropAll
      if let fields { formatter.allowedUnits = Self.units.reduce(into: NSCalendar.Unit()) { if fields.contains($1.0) { $0.insert($1.1) } } }
      return formatter.string(from: range.lowerBound, to: range.upperBound) ?? ""
    }
  }
}
extension FormatStyle where Self == Date._ComponentsFormatStyle {
  public static func components(style: Date._ComponentsFormatStyle.Style, fields: Set<Date._ComponentsFormatStyle.Field>? = nil) -> Self { .init(style: style, fields: fields) }
}
extension DateFormatter {
  /// Kept for the app. The dates read the same in every context here.
  public var formattingContext: Formatter.Context {
    get { objc_getAssociatedObject(self, &contextKey) as? Formatter.Context ?? .unknown }
    set { objc_setAssociatedObject(self, &contextKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
  }
}
nonisolated(unsafe) private var contextKey = 0

#if !SIM_OBJC_RUNTIME  // With Objective-C, Foundation's own header says so.
/// Apple declares these as `[String]!` and `String!`, so apps may write `formatter.monthSymbols?[0]`. Foundation for Linux has them
/// without the `!`. Everything that compiles with its own takes its own; setting nil gives back the words of the formatter's language.
extension DateFormatter {
  private typealias Own<Value> = ReferenceWritableKeyPath<DateFormatter, Value>
  private func set<Value>(_ path: Own<Value>, _ value: Value?) {
    if let value { self[keyPath: path] = value; return }
    let fresh = DateFormatter(); fresh.locale = locale; fresh.calendar = calendar
    self[keyPath: path] = fresh[keyPath: path]
  }
  @_disfavoredOverload public var eraSymbols: [String]! { get { self.Foundation::eraSymbols } set { set(\.Foundation::eraSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var longEraSymbols: [String]! { get { self.Foundation::longEraSymbols } set { set(\.Foundation::longEraSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var monthSymbols: [String]! { get { self.Foundation::monthSymbols } set { set(\.Foundation::monthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortMonthSymbols: [String]! { get { self.Foundation::shortMonthSymbols } set { set(\.Foundation::shortMonthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var veryShortMonthSymbols: [String]! { get { self.Foundation::veryShortMonthSymbols } set { set(\.Foundation::veryShortMonthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var standaloneMonthSymbols: [String]! { get { self.Foundation::standaloneMonthSymbols } set { set(\.Foundation::standaloneMonthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortStandaloneMonthSymbols: [String]! { get { self.Foundation::shortStandaloneMonthSymbols } set { set(\.Foundation::shortStandaloneMonthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var veryShortStandaloneMonthSymbols: [String]! { get { self.Foundation::veryShortStandaloneMonthSymbols } set { set(\.Foundation::veryShortStandaloneMonthSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var weekdaySymbols: [String]! { get { self.Foundation::weekdaySymbols } set { set(\.Foundation::weekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortWeekdaySymbols: [String]! { get { self.Foundation::shortWeekdaySymbols } set { set(\.Foundation::shortWeekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var veryShortWeekdaySymbols: [String]! { get { self.Foundation::veryShortWeekdaySymbols } set { set(\.Foundation::veryShortWeekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var standaloneWeekdaySymbols: [String]! { get { self.Foundation::standaloneWeekdaySymbols } set { set(\.Foundation::standaloneWeekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortStandaloneWeekdaySymbols: [String]! { get { self.Foundation::shortStandaloneWeekdaySymbols } set { set(\.Foundation::shortStandaloneWeekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var veryShortStandaloneWeekdaySymbols: [String]! { get { self.Foundation::veryShortStandaloneWeekdaySymbols } set { set(\.Foundation::veryShortStandaloneWeekdaySymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var quarterSymbols: [String]! { get { self.Foundation::quarterSymbols } set { set(\.Foundation::quarterSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortQuarterSymbols: [String]! { get { self.Foundation::shortQuarterSymbols } set { set(\.Foundation::shortQuarterSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var standaloneQuarterSymbols: [String]! { get { self.Foundation::standaloneQuarterSymbols } set { set(\.Foundation::standaloneQuarterSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var shortStandaloneQuarterSymbols: [String]! { get { self.Foundation::shortStandaloneQuarterSymbols } set { set(\.Foundation::shortStandaloneQuarterSymbols as Own<[String]>, newValue) } }
  @_disfavoredOverload public var amSymbol: String! { get { self.Foundation::amSymbol } set { set(\.Foundation::amSymbol as Own<String>, newValue) } }
  @_disfavoredOverload public var pmSymbol: String! { get { self.Foundation::pmSymbol } set { set(\.Foundation::pmSymbol as Own<String>, newValue) } }
}
#endif

open class DateComponentsFormatter: Formatter, @unchecked Sendable {
  public enum UnitsStyle: Int, Sendable { case positional, abbreviated, short, full, spellOut, brief }
  public struct ZeroFormattingBehavior: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let `default` = Self(rawValue: 1 << 0), dropLeading = Self(rawValue: 1 << 1), dropMiddle = Self(rawValue: 1 << 2)
    public static let dropTrailing = Self(rawValue: 1 << 3), dropAll: Self = [.dropLeading, .dropMiddle, .dropTrailing], pad = Self(rawValue: 1 << 16)
  }

  open var unitsStyle = UnitsStyle.positional
  open var allowedUnits: NSCalendar.Unit = []
  open var zeroFormattingBehavior = ZeroFormattingBehavior.default
  open var calendar: Calendar? = .current
  open var referenceDate: Date?
  /// Has no effect, as in Apple's formatter.
  open var allowsFractionalUnits = false
  open var maximumUnitCount = 0
  /// Not implemented.
  open var collapsesLargestUnit = false
  open var includesApproximationPhrase = false
  open var includesTimeRemainingPhrase = false
  open var formattingContext = Formatter.Context.unknown

  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  private struct Part { let unit: NSCalendar.Unit, component: Calendar.Component, icu: String, seconds: Double }
  private static let parts = [
    Part(unit: .year, component: .year, icu: "year", seconds: 31_557_600), Part(unit: .month, component: .month, icu: "month", seconds: 2_629_800),
    Part(unit: .weekOfMonth, component: .weekOfMonth, icu: "week", seconds: 604_800), Part(unit: .day, component: .day, icu: "day", seconds: 86_400),
    Part(unit: .hour, component: .hour, icu: "hour", seconds: 3600), Part(unit: .minute, component: .minute, icu: "minute", seconds: 60),
    Part(unit: .second, component: .second, icu: "second", seconds: 1),
  ]
  private var usedCalendar: Calendar { calendar ?? .current }

  open func string(from start: Date, to end: Date) -> String? {
    let parts = allowedUnits.isEmpty ? Self.parts : Self.parts.filter { allowedUnits.contains($0.unit) }
    guard !parts.isEmpty else { return nil }
    let calendar = usedCalendar
    func split(_ parts: [Part], _ end: Date) -> [Int] {
      let found = calendar.dateComponents(Set(parts.map(\.component)), from: start, to: end)
      return parts.map { found.value(for: $0.component) ?? 0 }
    }
    var shown = parts, values = split(parts, end)
    let used = values.indices.filter { values[$0] != 0 }
    if maximumUnitCount > 0, used.count > maximumUnitCount {
      // More units than wanted: the smallest one shown is rounded, which can carry into the ones above.
      shown = Array(parts[...used[maximumUnitCount - 1]])
      let half = shown.last!.seconds / 2
      values = split(shown, end.addingTimeInterval(end < start ? -half : half))
      if let first = values.firstIndex(where: { $0 != 0 }), values[first...].count(where: { $0 != 0 }) < maximumUnitCount || maximumUnitCount == 1 {
        shown = Array(shown[...max(first, values.lastIndex { $0 != 0 }!)]); values = Array(values[..<shown.count])
      }
    }
    return finish(kept(Array(zip(values, shown))))
  }
  open func string(from interval: TimeInterval) -> String? {
    let start = referenceDate ?? Date(timeIntervalSinceReferenceDate: 0)
    return string(from: start, to: start.addingTimeInterval(interval))
  }
  open func string(from components: DateComponents) -> String? {
    let start = referenceDate ?? Date(timeIntervalSinceReferenceDate: 0)
    return usedCalendar.date(byAdding: components, to: start).flatMap { string(from: start, to: $0) }
  }
  open override func string(for object: Any?) -> String? { (object as? DateComponents).flatMap { string(from: $0) } }
  open class func localizedString(from components: DateComponents, unitsStyle: UnitsStyle) -> String? {
    let formatter = DateComponentsFormatter()
    formatter.unitsStyle = unitsStyle
    return formatter.string(from: components)
  }

  /// Leaves out the zeros that `zeroFormattingBehavior` does not want. Compared with Apple's formatter, see Tests.
  private func kept(_ all: [(Int, Part)]) -> [(Int, Part)] {
    var behavior = zeroFormattingBehavior
    if behavior.contains(.default) { behavior.formUnion(unitsStyle == .positional ? .dropLeading : .dropAll) }
    guard !behavior.isDisjoint(with: .dropAll) else { return all }
    guard let first = all.firstIndex(where: { $0.0 != 0 }), let last = all.lastIndex(where: { $0.0 != 0 }) else { return [all.last!] }
    return all.enumerated().filter { index, item in
      if item.0 != 0 { return true }
      // Dropping the middle also drops what comes first, but keeps the smallest unit.
      if index < first { return behavior.isDisjoint(with: [.dropLeading, .dropMiddle]) }
      if index > last, behavior.contains(.dropTrailing) { return false }
      return !behavior.contains(.dropMiddle) || index == all.count - 1
    }.map(\.element)
  }
  private func text(_ value: Int, _ part: Part, _ width: String) -> String {
    (usedCalendar.locale ?? .current).number(Double(value), "unit/\(part.icu) \(width) precision-integer")
  }
  private func finish(_ all: [(Int, Part)]) -> String {
    let locale = usedCalendar.locale ?? .current
    // Only the first number shows that the time runs backwards.
    let items = all.enumerated().map { ($0 == 0 ? $1.0 : abs($1.0), $1.1) }
    func texts(_ width: String) -> [String] { items.map { text($0.0, $0.1, width) } }
    var result: String
    switch unitsStyle {
    case .positional:
      let clock = items.filter { $0.1.seconds <= 3600 }, others = items.filter { $0.1.seconds > 3600 }
      let gap = clock.count == 2 && clock[0].1.seconds == 3600 && clock[1].1.seconds == 1
      let bare = clock.count == 1 && others.isEmpty && !includesApproximationPhrase && !includesTimeRemainingPhrase
      var pieces = others.map { text($0.0, $0.1, "unit-width-narrow") }
      if bare || (clock.count > 1 && !gap) {
        pieces.append(clock.enumerated().map { index, item in
          locale.number(Double(item.0), index > 0 || (zeroFormattingBehavior.contains(.pad) && !bare) ? "integer-width/+00 precision-integer" : "precision-integer")
        }.joined(separator: ":"))
      } else { pieces += clock.map { text($0.0, $0.1, "unit-width-narrow") } }
      result = pieces.joined(separator: " ")
    case .abbreviated: result = locale.list(texts("unit-width-narrow"), .units, .narrow)
    case .brief: result = locale.list(texts("unit-width-short").map { $0.replacingOccurrences(of: " ", with: "") }, .units, .narrow)
    case .short: result = locale.list(texts("unit-width-short"), .units, .short)
    case .full: result = locale.list(texts("unit-width-full-name"), .units, .wide)
    case .spellOut:
      result = locale.list(items.map { item in
        text(item.0, item.1, "unit-width-full-name").replacingOccurrences(of: locale.number(Double(item.0), "precision-integer"), with: locale.spelled(Double(item.0)))
      }, .units, .wide)
    }
    // Apple translates these two; here they are English only.
    if includesApproximationPhrase { result = "About " + result }
    if includesTimeRemainingPhrase { result += " remaining" }
    return result
  }
}

open class RelativeDateTimeFormatter: Formatter, @unchecked Sendable {
  public enum DateTimeStyle: Int, Sendable { case numeric, named }
  public enum UnitsStyle: Int, Sendable { case full, spellOut, short, abbreviated }
  open var dateTimeStyle = DateTimeStyle.numeric
  open var unitsStyle = UnitsStyle.full
  open var formattingContext = Formatter.Context.unknown
  open var calendar: Calendar! = .current
  open var locale: Locale! = .current

  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  open func localizedString(from components: DateComponents) -> String {
    let all = [components.year, nil, components.month, components.weekOfMonth ?? components.weekOfYear, components.day, components.hour, components.minute, components.second]
    guard let index = all.firstIndex(where: { ($0 ?? 0) != 0 }) ?? all.lastIndex(where: { $0 != nil }) else { return "" }
    return text(all[index] ?? 0, index)
  }
  open func localizedString(fromTimeInterval interval: TimeInterval) -> String {
    let now = Date()   // so 30 days can be a month or not, depending on the day
    return localizedString(for: now.addingTimeInterval(interval), relativeTo: now)
  }
  open func localizedString(for date: Date, relativeTo reference: Date) -> String {
    localizedString(from: (calendar ?? .current).dateComponents([.year, .month, .weekOfMonth, .day, .hour, .minute, .second], from: reference, to: date))
  }
  open override func string(for object: Any?) -> String? { (object as? Date).map { localizedString(for: $0, relativeTo: Date()) } }

  private func text(_ value: Int, _ unit: Int) -> String {
    let locale = locale ?? .current, width: Width = switch unitsStyle { case .full, .spellOut: .wide; case .short: .short; case .abbreviated: .narrow }
    let result = locale.relative(Double(value), unit, named: dateTimeStyle == .named, width)
    guard unitsStyle == .spellOut else { return result }
    return result.replacingOccurrences(of: locale.number(Double(abs(value)), "precision-integer"), with: locale.spelled(Double(abs(value))))
  }
}
