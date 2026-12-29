import Foundation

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
  open var allowsFractionalUnits = false
  open var maximumUnitCount = 0
  open var collapsesLargestUnit = false
  open var includesApproximationPhrase = false
  open var includesTimeRemainingPhrase = false
  open var formattingContext = Formatter.Context.unknown

  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  private struct Part { let unit: NSCalendar.Unit, component: Calendar.Component, icu: String, letter: String, seconds: Double }
  private static let parts = [
    Part(unit: .year, component: .year, icu: "year", letter: "y", seconds: 31_557_600), Part(unit: .month, component: .month, icu: "month", letter: "mo", seconds: 2_629_800),
    Part(unit: .weekOfMonth, component: .weekOfMonth, icu: "week", letter: "w", seconds: 604_800), Part(unit: .day, component: .day, icu: "day", letter: "d", seconds: 86_400),
    Part(unit: .hour, component: .hour, icu: "hour", letter: "h", seconds: 3600), Part(unit: .minute, component: .minute, icu: "minute", letter: "m", seconds: 60),
    Part(unit: .second, component: .second, icu: "second", letter: "s", seconds: 1),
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
    if maximumUnitCount > 0, let first = values.firstIndex(where: { $0 != 0 }), first + maximumUnitCount < parts.count {
      // Fewer units than there are: the smallest one shown is rounded.
      shown = Array(parts[..<(first + maximumUnitCount)])
      let half = shown.last!.seconds / 2
      values = split(shown, end.addingTimeInterval(end < start ? -half : half))
    }
    if allowsFractionalUnits, shown.count == 1 {
      return finish([text(end.timeIntervalSince(start) / shown[0].seconds, shown[0], first: true, fraction: true)])
    }
    if collapsesLargestUnit, shown.count > 1, let first = values.firstIndex(where: { $0 != 0 }), first + 1 < shown.count, values[first] == 1,
       let below = Optional(split(Array(shown[(first + 1)...]), end)), Double(below[0]) * shown[first + 1].seconds < 2 * shown[first].seconds {
      shown = Array(shown[(first + 1)...]); values = below
    }
    return finish(texts(Array(zip(values, shown))))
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

  private func texts(_ all: [(Int, Part)]) -> [String] {
    var behavior = zeroFormattingBehavior
    if behavior.contains(.default) { behavior.formUnion(unitsStyle == .positional ? .dropLeading : .dropAll) }
    let first = all.firstIndex { $0.0 != 0 }, last = all.lastIndex { $0.0 != 0 }
    var kept = all.enumerated().filter { index, item in
      if item.0 != 0 { return true }
      guard let first, let last else { return behavior.isDisjoint(with: .dropAll) }
      return !behavior.contains(index < first ? .dropLeading : index > last ? .dropTrailing : .dropMiddle)
    }.map(\.element)
    if kept.isEmpty { kept = [all.last!] }
    return kept.enumerated().map { text(Double($1.0), $1.1, first: $0 == 0) }
  }
  private func text(_ value: Double, _ part: Part, first: Bool, fraction: Bool = false) -> String {
    let locale = usedCalendar.locale ?? .current, digits = fraction ? " .###" : " precision-integer"
    switch unitsStyle {
    case .positional:
      let clock = part.seconds <= 3600
      if !clock { return locale.number(value, "group-off") + part.letter + " " }
      let padded = (!first && part.seconds < 3600) || (zeroFormattingBehavior.contains(.pad) && (part.seconds < 3600 || first))
      return locale.number(value, "group-off" + (padded ? " integer-width/+00" : "") + digits)
    case .abbreviated: return locale.number(value, "unit/\(part.icu) unit-width-narrow" + digits)
    case .short: return locale.number(value, "unit/\(part.icu) unit-width-short" + digits)
    case .full: return locale.number(value, "unit/\(part.icu) unit-width-full-name" + digits)
    case .brief: return locale.number(value, "unit/\(part.icu) unit-width-short" + digits).replacingOccurrences(of: " ", with: "")
    case .spellOut:
      let number = locale.number(value, "precision-integer"), full = locale.number(value, "unit/\(part.icu) unit-width-full-name precision-integer")
      return full.replacingOccurrences(of: number, with: locale.spelled(value))
    }
  }
  private func finish(_ texts: [String]) -> String {
    let locale = usedCalendar.locale ?? .current
    var result = switch unitsStyle {
    case .positional: texts.reduce("") { $0.isEmpty || $0.hasSuffix(" ") ? $0 + $1 : $0 + ":" + $1 }.trimmingCharacters(in: .whitespaces)
    case .abbreviated: locale.list(texts, .units, .narrow)
    case .brief: texts.joined(separator: " ")
    case .short: locale.list(texts, .units, .short)
    case .full, .spellOut: locale.list(texts, .units, .wide)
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
    let all = [components.year, components.quarter, components.month, components.weekOfMonth ?? components.weekOfYear, components.day, components.hour, components.minute, components.second]
    let index = all.firstIndex { ($0 ?? 0) != 0 } ?? all.lastIndex { $0 != nil } ?? 7
    return text(all[index] ?? 0, index)
  }
  open func localizedString(fromTimeInterval interval: TimeInterval) -> String {
    let now = Date(timeIntervalSinceReferenceDate: 0)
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
