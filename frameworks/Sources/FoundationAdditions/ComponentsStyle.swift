#if canImport(Foundation) && !SIM_OBJC_RUNTIME
import Foundation
#endif

extension Date {
  /// Writes how long a range of dates is, such as "2 hr, 10 min". Foundation for Linux has an empty type of Apple's name, so
  /// the rewriter gives apps this one instead.
  public struct _ComponentsFormatStyle: Foundation.FormatStyle, @unchecked Sendable {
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
