@_exported import SwiftUI
import Foundation

// Values that a chart can place: numbers, dates and names.

public enum _ChartValue: Hashable, Sendable {
  case number(Double), date(Double), category(String)
  var number: Double? {
    switch self {
    case .number(let n), .date(let n): n
    case .category: nil
    }
  }
  func with(_ number: Double) -> Self { if case .date = self { .date(number) } else { .number(number) } }
}
public protocol Plottable {
  associatedtype PrimitivePlottable: PrimitivePlottableProtocol
  var primitivePlottable: PrimitivePlottable { get }
  init?(primitivePlottable: PrimitivePlottable)
}
public protocol PrimitivePlottableProtocol: Plottable {
  var _chartValue: _ChartValue { get }
  init?(_chartValue: _ChartValue)
}
extension PrimitivePlottableProtocol where PrimitivePlottable == Self {
  public var primitivePlottable: Self { self }
  public init?(primitivePlottable: Self) { self = primitivePlottable }
}
extension Plottable where Self: RawRepresentable, RawValue: PrimitivePlottableProtocol {
  public var primitivePlottable: RawValue { rawValue }
  public init?(primitivePlottable: RawValue) { self.init(rawValue: primitivePlottable) }
}
extension Plottable {
  var chartValue: _ChartValue { primitivePlottable._chartValue }
  init?(chartValue: _ChartValue) { guard let value = PrimitivePlottable(_chartValue: chartValue) else { return nil }; self.init(primitivePlottable: value) }
}
extension BinaryFloatingPoint where Self: PrimitivePlottableProtocol {
  public var _chartValue: _ChartValue { .number(Double(self)) }
  public init?(_chartValue: _ChartValue) { guard case .number(let n) = _chartValue else { return nil }; self = Self(n) }
}
extension BinaryInteger where Self: PrimitivePlottableProtocol {
  public var _chartValue: _ChartValue { .number(Double(self)) }
  public init?(_chartValue: _ChartValue) { guard case .number(let n) = _chartValue, let value = Self(exactly: n.rounded()) else { return nil }; self = value }
}
extension Double: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Double }
extension Float: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Float }
// Not CGFloat, as on iOS. Apps have functions that return either a Date or a CGFloat, and only one of them fits a mark.
extension Int: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Int }
extension Int8: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Int8 }
extension Int16: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Int16 }
extension Int32: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Int32 }
extension Int64: PrimitivePlottableProtocol { public typealias PrimitivePlottable = Int64 }
extension UInt: PrimitivePlottableProtocol { public typealias PrimitivePlottable = UInt }
extension UInt8: PrimitivePlottableProtocol { public typealias PrimitivePlottable = UInt8 }
extension UInt16: PrimitivePlottableProtocol { public typealias PrimitivePlottable = UInt16 }
extension UInt32: PrimitivePlottableProtocol { public typealias PrimitivePlottable = UInt32 }
extension UInt64: PrimitivePlottableProtocol { public typealias PrimitivePlottable = UInt64 }
extension Decimal: PrimitivePlottableProtocol {
  public typealias PrimitivePlottable = Decimal
  public var _chartValue: _ChartValue { .number(NSDecimalNumber(decimal: self).doubleValue) }
  public init?(_chartValue: _ChartValue) { guard case .number(let n) = _chartValue else { return nil }; self = Decimal(n) }
}
extension String: PrimitivePlottableProtocol {
  public typealias PrimitivePlottable = String
  public var _chartValue: _ChartValue { .category(self) }
  public init?(_chartValue: _ChartValue) { guard case .category(let name) = _chartValue else { return nil }; self = name }
}
extension Date: PrimitivePlottableProtocol {
  public typealias PrimitivePlottable = Date
  public var _chartValue: _ChartValue { .date(timeIntervalSinceReferenceDate) }
  public init?(_chartValue: _ChartValue) { guard case .date(let n) = _chartValue else { return nil }; self.init(timeIntervalSinceReferenceDate: n) }
}

/// A value with its name. A value with a unit, such as a day, stands for all of it.
public struct _ChartDatum {
  var value: _ChartValue, end: _ChartValue? = nil, unit: Calendar.Component? = nil, label: Text? = nil
  var center: _ChartValue { if let a = value.number, let b = end?.number { value.with((a + b) / 2) } else { value } }
}
public struct PlottableValue<Value: Plottable> {
  let datum: _ChartDatum
  public static func value(_ label: LocalizedStringKey, _ value: Value) -> Self { Self.value(Text(label), value) }
  @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ value: Value) -> Self { Self.value(Text(label), value) }
  public static func value(_ label: Text, _ value: Value) -> Self { Self(datum: .init(value: value.chartValue, label: label)) }

}
extension PlottableValue where Value: Comparable {
  public static func value(_ label: LocalizedStringKey, _ range: Range<Value>) -> Self { bin(Text(label), range.lowerBound, range.upperBound) }
  public static func value(_ label: LocalizedStringKey, _ range: ClosedRange<Value>) -> Self { bin(Text(label), range.lowerBound, range.upperBound) }
  public static func value(_ label: LocalizedStringKey, _ range: ChartBinRange<Value>) -> Self { bin(Text(label), range.lowerBound, range.upperBound) }
  private static func bin(_ label: Text, _ a: Value, _ b: Value) -> Self { Self(datum: .init(value: a.chartValue, end: b.chartValue, label: label)) }
}
extension PlottableValue where Value == Date {
  public static func value(_ label: LocalizedStringKey, _ value: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { Self.value(Text(label), value, unit: unit, calendar: calendar) }
  @_disfavoredOverload public static func value<S: StringProtocol>(_ label: S, _ value: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self { Self.value(Text(label), value, unit: unit, calendar: calendar) }
  public static func value(_ label: Text, _ value: Date, unit: Calendar.Component, calendar: Calendar = .autoupdatingCurrent) -> Self {
    guard let span = calendar.dateInterval(of: unit, for: value) else { return Self.value(label, value) }
    return Self(datum: .init(value: span.start._chartValue, end: span.end._chartValue, unit: unit, label: label))
  }
}
public struct ChartBinRange<Bound: Comparable>: Equatable {
  public let lowerBound: Bound, upperBound: Bound
}
extension ChartBinRange: Hashable where Bound: Hashable {}
/// Groups numbers into ranges of the same size.
public struct NumberBins<Value: BinaryFloatingPoint> {
  public let thresholds: [Value]
  public init(thresholds: [Value]) { self.thresholds = thresholds }
  public init(range: ClosedRange<Value>, count: Int) {
    let step = (range.upperBound - range.lowerBound) / Value(max(count, 1))
    thresholds = (0...max(count, 1)).map { range.lowerBound + step * Value($0) }
  }
  public init(size: Value, range: ClosedRange<Value>) {
    var list = [(range.lowerBound / size).rounded(.down) * size]
    while list.last! < range.upperBound, size > 0 { list.append(list.last! + size) }
    thresholds = list
  }
  public init(data: [Value], desiredCount: Int = 10) {
    let low = Double(data.min() ?? 0), high = Double(data.max() ?? 1), ticks = Ticks.numbers(low, high > low ? high : low + 1, desiredCount, isInside: false)
    thresholds = ticks.map { Value($0) }
  }
  public func index(for value: Value) -> Int { min(max((thresholds.firstIndex { $0 > value } ?? thresholds.count) - 1, 0), max(thresholds.count - 2, 0)) }
  public subscript(index: Int) -> ChartBinRange<Value> { .init(lowerBound: thresholds[index], upperBound: thresholds[index + 1]) }
}

/// Groups dates into ranges of the calendar, such as months, or of a fixed length.
public struct DateBins {
  public let thresholds: [Date]
  public init(thresholds: [Date]) { self.thresholds = thresholds }
  public init(unit: Calendar.Component, by count: Int = 1, range: ClosedRange<Date>, calendar: Calendar = .autoupdatingCurrent) {
    let count = max(count, 1), first = calendar.dateInterval(of: unit, for: range.lowerBound)?.start ?? range.lowerBound
    // Every third hour starts at midnight, and so on.
    let larger: [Calendar.Component: Calendar.Component] = [.nanosecond: .second, .second: .minute, .minute: .hour, .hour: .day, .month: .year]
    var start = first
    if count > 1, let outer = larger[unit], let base = calendar.dateInterval(of: outer, for: first)?.start, let passed = calendar.dateComponents([unit], from: base, to: first).value(for: unit) {
      start = calendar.date(byAdding: unit, value: passed / count * count, to: base) ?? first
    }
    var list = [start], step = 0
    while list.last! < range.upperBound, list.count < 100_000 {
      step += count
      guard let next = calendar.date(byAdding: unit, value: step, to: start), next > list.last! else { break }
      list.append(next)
    }
    thresholds = list
  }
  public init(unit: Calendar.Component, by count: Int = 1, data: [Date], calendar: Calendar = .autoupdatingCurrent) {
    let low = data.min() ?? Date(timeIntervalSinceReferenceDate: 0)
    self.init(unit: unit, by: count, range: low...max(low, data.max() ?? low), calendar: calendar)
  }
  public init(timeInterval: TimeInterval, range: ClosedRange<Date>) {
    let bins = NumberBins(size: timeInterval, range: range.lowerBound.timeIntervalSinceReferenceDate...range.upperBound.timeIntervalSinceReferenceDate)
    thresholds = bins.thresholds.map { Date(timeIntervalSinceReferenceDate: $0) }
  }
  public func index(for value: Date) -> Int { min(max((thresholds.firstIndex { $0 > value } ?? thresholds.count) - 1, 0), max(thresholds.count - 2, 0)) }
  public subscript(index: Int) -> ChartBinRange<Date> { .init(lowerBound: thresholds[index], upperBound: thresholds[index + 1]) }
}

/// Round places for grid lines.
enum Ticks {
  static func step(_ span: Double, _ count: Int) -> Double {
    let raw = span / Double(max(count, 1)), size = pow(10, floor(log10(raw)))
    // Whole steps are the round ones nearest to it. Below 1 there are no quarters.
    if raw < 1 { return ([1, 2, 5, 10].first { $0 * size >= raw * 0.85 } ?? 10) * size }
    let round = [1, 2, 2.5, 5, 10].map { $0 * size }.filter { $0 == $0.rounded() }
    // Of two that are equally near, the wider one: 30 in 4 parts has steps of 10.
    let nearest = round.reversed().min { abs($0 - raw) < abs($1 - raw) } ?? size
    // One that leaves less room at the end is better: 625 is on an axis up to 750 in steps of 250, not up to 800. Measured with test app 15.
    func end(_ step: Double) -> Double { (span / step - 1e-9).rounded(.up) * step }
    let others = round.filter { (3...max(Double(count), 3)).contains((span / $0 - 1e-9).rounded(.up)) }
    return others.filter { end($0) < end(nearest) - span * 1e-9 }.min { end($0) < end($1) } ?? nearest
  }
  /// The multiples of a round step. Those just outside too, unless `isInside`.
  static func numbers(_ low: Double, _ high: Double, _ count: Int, isInside: Bool = true) -> [Double] {
    guard high > low, low.isFinite, high.isFinite else { return [low] }
    return numbers(low, high, step: step(high - low, count), isInside: isInside)
  }
  static func numbers(_ low: Double, _ high: Double, step: Double, isInside: Bool = true) -> [Double] {
    guard step > 0, (high - low) / step < 1000 else { return [low, high] }
    let first = isInside ? (low / step - 1e-9).rounded(.up) : (low / step + 1e-9).rounded(.down), last = isInside ? (high / step + 1e-9).rounded(.down) : (high / step - 1e-9).rounded(.up)
    return first > last ? [] : stride(from: first, through: last, by: 1).map { $0 * step + 0 }  // not -0
  }
  private static let units: [(Calendar.Component, Int, Double)] = [
    (.second, 1, 1), (.second, 5, 5), (.second, 15, 15), (.second, 30, 30), (.minute, 1, 60), (.minute, 5, 300), (.minute, 15, 900), (.minute, 30, 1800),
    (.hour, 1, 3600), (.hour, 3, 10800), (.hour, 6, 21600), (.hour, 12, 43200), (.day, 1, 86400), (.day, 2, 172_800), (.weekOfYear, 1, 604_800), (.month, 1, 2_629_800),
    (.month, 3, 7_889_400), (.month, 6, 15_778_800), (.year, 1, 31_557_600), (.year, 2, 63_115_200), (.year, 5, 157_788_000), (.year, 10, 315_576_000), (.year, 50, 1_577_880_000),
  ]
  /// Stretches of dates of a round length that cover a range, with one end more than there are stretches.
  static func stretches(_ low: Double, _ high: Double, _ count: Int) -> ([Double], Calendar.Component, hasHours: Bool) {
    let raw = (high - low) / Double(count), calendar = Calendar.autoupdatingCurrent
    let (unit, step, length) = units.min { abs(log($0.2 / raw)) < abs(log($1.2 / raw)) }!
    // Quarters and halves of a year count from its start.
    var start = low
    if unit == .month || unit == .year, let first = calendar.dateInterval(of: .year, for: Date(timeIntervalSinceReferenceDate: low))?.start { start = first.timeIntervalSinceReferenceDate }
    if unit != .month, unit != .year, let first = calendar.dateInterval(of: step == 1 ? unit : .day, for: Date(timeIntervalSinceReferenceDate: low))?.start { start = first.timeIntervalSinceReferenceDate }
    let all = dates(start, high + length * 1.2, by: unit, step, calendar)
    return (Array(all.dropFirst(max((all.firstIndex { $0 > low + 0.5 } ?? 1) - 1, 0))), unit, length < 86400 * 1.5)
  }
  /// `shown` is how much of it a scrolling chart shows at a time.
  static func dates(_ low: Double, _ high: Double, _ count: Int, shown: Double? = nil) -> ([Double], Calendar.Component) {
    let found = units.first { (shown ?? high - low) / $0.2 <= Double(count) + 1 } ?? units.last!
    return (dates(low, high, by: found.0, found.1, .autoupdatingCurrent), found.0)
  }
  static func dates(_ low: Double, _ high: Double, by unit: Calendar.Component, _ count: Int, _ calendar: Calendar) -> [Double] {
    let start = Date(timeIntervalSinceReferenceDate: low)
    // Larger steps begin at the start of the next larger unit. Days and months count from the first one.
    let larger: Calendar.Component? = count == 1 ? nil : unit == .second ? .minute : unit == .minute ? .hour : unit == .hour ? .day : nil
    guard var date = calendar.dateInterval(of: larger ?? unit, for: start)?.start else { return [] }
    if unit == .year, count > 1 { let year = calendar.component(.year, from: date); date = calendar.date(byAdding: .year, value: -(year % count), to: date) ?? date }
    let origin = date
    var result: [Double] = [], n = 0
    while date.timeIntervalSinceReferenceDate <= high + 0.5, n < 5000 {
      if date.timeIntervalSinceReferenceDate >= low - 0.5 { result.append(date.timeIntervalSinceReferenceDate) }
      n += 1
      guard let next = calendar.date(byAdding: unit, value: count * n, to: origin) else { break }
      date = next
    }
    return result
  }
}
