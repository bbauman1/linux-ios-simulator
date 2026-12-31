import Foundation
import SwiftUI

public struct ScaleType: Hashable, Sendable {
  enum Kind: Hashable { case automatic, linear, log, symmetricLog(Double), squareRoot, power(Double), date, category }
  let kind: Kind
  public static let linear = Self(kind: .linear), log = Self(kind: .log), squareRoot = Self(kind: .squareRoot), date = Self(kind: .date), category = Self(kind: .category), symmetricLog = Self(kind: .symmetricLog(1))
  public static func power(exponent: Double) -> Self { Self(kind: .power(exponent)) }
  public static func symmetricLog(slopeAtZero: Double) -> Self { Self(kind: .symmetricLog(slopeAtZero)) }
  /// The number whose distance on the scale is even, and the way back.
  func even(_ v: Double) -> Double {
    switch kind {
    case .log: Foundation.log(max(v, 1e-12))
    case .symmetricLog(let slope): (v < 0 ? -1 : 1) * Foundation.log(1 + abs(v * slope))
    case .squareRoot: (v < 0 ? -1 : 1) * abs(v).squareRoot()
    case .power(let e): (v < 0 ? -1 : 1) * pow(abs(v), e)
    default: v
    }
  }
  func back(_ v: Double) -> Double {
    switch kind {
    case .log: exp(v)
    case .symmetricLog(let slope): (v < 0 ? -1 : 1) * (exp(abs(v)) - 1) / slope
    case .squareRoot: (v < 0 ? -1 : 1) * v * v
    case .power(let e): (v < 0 ? -1 : 1) * pow(abs(v), 1 / e)
    default: v
    }
  }
}
/// What `chartXScale(domain:)` takes: a range, a list of names, or a hint for how to choose.
public protocol ScaleDomain { var _domain: _ScaleDomain { get } }
public struct _ScaleDomain {
  var bounds: (_ChartValue, _ChartValue)?, names: [_ChartValue]?, includesZero: Bool?, isReversed = false
}
extension ClosedRange: ScaleDomain where Bound: Plottable { public var _domain: _ScaleDomain { .init(bounds: (lowerBound.chartValue, upperBound.chartValue)) } }
extension Range: ScaleDomain where Bound: Plottable { public var _domain: _ScaleDomain { .init(bounds: (lowerBound.chartValue, upperBound.chartValue)) } }
extension Array: ScaleDomain where Element: Plottable {
  public var _domain: _ScaleDomain {
    let values = map(\.chartValue), numbers = values.compactMap(\.number)
    // Two or more numbers are a range, which may run backwards.
    if numbers.count == values.count, let a = values.first, let b = values.last, values.count > 1 { return .init(bounds: (a, b)) }
    return .init(names: values)
  }
}
public struct AutomaticScaleDomain: ScaleDomain { public let _domain: _ScaleDomain }
extension ScaleDomain where Self == AutomaticScaleDomain {
  public static var automatic: Self { .init(_domain: .init()) }
  public static func automatic(includesZero: Bool? = nil, reversed: Bool? = nil) -> Self { .init(_domain: .init(includesZero: includesZero, isReversed: reversed ?? false)) }
  public static func automatic<T: Plottable>(includesZero: Bool? = nil, reversed: Bool? = nil, dataType: T.Type = T.self, modifyInferredDomain: @escaping (inout [T]) -> Void) -> Self { .automatic(includesZero: includesZero, reversed: reversed) }
}
/// How much of the plot the domain fills.
public struct PlotDimensionScaleRange: Sendable {
  var start: CGFloat = 0, end: CGFloat = 0
  public static var plotDimension: Self { .init() }
  public static func plotDimension(padding: CGFloat = 0) -> Self { .init(start: padding, end: padding) }
  public static func plotDimension(startPadding: CGFloat = 0, endPadding: CGFloat = 0) -> Self { .init(start: startPadding, end: endPadding) }
}

struct ScaleOptions { var domain: _ScaleDomain?, range = PlotDimensionScaleRange(), type: ScaleType?, room: ClosedRange<Double>? }

/// Turns the values of one axis into places.
struct Scale {
  enum Domain { case continuous(Double, Double, isDate: Bool), names([_ChartValue]) }
  var domain: Domain, type = ScaleType.linear, padding = PlotDimensionScaleRange(), isVertical: Bool, unit: Calendar.Component?
  /// Whether marks cover whole units or names, so that labels belong in the middle of them.
  var hasBands = false
  /// Room for a label at the top of each name's band.
  var inset: CGFloat = 0
  var isNames: Bool { if case .names = domain { true } else { false } }

  /// From 0 to 1 in the direction of the axis.
  func part(_ value: _ChartValue) -> Double? {
    switch domain {
    case .continuous(let a, let b, _):
      guard let n = value.number else { return nil }
      let start = type.even(a), span = type.even(b) - start
      return span == 0 ? 0.5 : (type.even(n) - start) / span
    case .names(let names): return names.firstIndex(of: value).map { (Double($0) + 0.5) / Double(names.count) }
    }
  }
  /// Numbers grow upwards, and names are listed downwards.
  private var isFlipped: Bool { if case .continuous = domain { isVertical } else { false } }
  func position(_ value: _ChartValue, in length: CGFloat) -> CGFloat? { part(value).map { place($0, in: length) + (isNames ? inset / 2 : 0) } }
  /// The borders between the names.
  func borders(in length: CGFloat) -> [CGFloat] { if case .names(let names) = domain, !names.isEmpty { (0...names.count).map { place(Double($0) / Double(names.count), in: length) } } else { [] } }
  func place(_ part: Double, in length: CGFloat) -> CGFloat {
    let along = padding.start + part * max(length - padding.start - padding.end, 0)
    return isFlipped ? length - along : along
  }
  func value(at position: CGFloat, in length: CGFloat) -> _ChartValue? {
    let along = isFlipped ? length - position : position, room = max(length - padding.start - padding.end, 1), part = (along - padding.start) / room
    switch domain {
    case .continuous(let a, let b, let isDate):
      let start = type.even(a), number = type.back(start + (type.even(b) - start) * part)
      return isDate ? .date(number) : .number(number)
    case .names(let names): return names.isEmpty || part < 0 || part > 1 ? nil : names[min(Int(part * Double(names.count)), names.count - 1)]
    }
  }
  /// The room for one name.
  func band(in length: CGFloat) -> CGFloat? { if case .names(let names) = domain { max(max(length - padding.start - padding.end, 0) / CGFloat(max(names.count, 1)) - inset, 0) } else { nil } }

  init(_ data: [_ChartDatum], _ options: ScaleOptions, axis: ChartOptions.AxisChoice, isVertical: Bool, startsAtZero: Bool, hasBands: Bool) {
    self.isVertical = isVertical
    self.hasBands = hasBands
    padding = options.range
    type = options.type ?? .linear
    unit = data.lazy.compactMap(\.unit).first
    let values = data.flatMap { [$0.value] + ($0.end.map { [$0] } ?? []) }, given = options.domain
    if let names = given?.names { domain = .names(names); return }
    if let (a, b) = given?.bounds, let low = a.number, let high = b.number {
      var isDate = false
      if case .date = a { isDate = true }
      domain = .continuous(low, high, isDate: isDate)
      return
    }
    if case .category? = values.first {
      var seen = Set<_ChartValue>()
      let names = values.filter { seen.insert($0).inserted }
      domain = .names(given?.isReversed == true ? names.reversed() : names)
      self.hasBands = true
      return
    }
    let numbers = values.compactMap(\.number).filter(\.isFinite)
    guard var low = numbers.min(), var high = numbers.max() else { domain = .continuous(0, 1, isDate: false); return }
    var isDate = false
    if case .date? = values.first { isDate = true }
    if isDate {
      if low == high { low -= 43200; high += 43200 }
    } else {
      if type == .log { low = pow(10, log10(max(low, 1e-9)).rounded(.down)); high = pow(10, log10(max(high, 1e-9)).rounded(.up)) } else {
        if given?.includesZero ?? startsAtZero { low = min(low, 0); high = max(high, 0) }
        if low == high { high = low + 1 }
        (low, high) = Self.rounded(low, high, for: axis)
      }
    }
    domain = given?.isReversed == true ? .continuous(high, low, isDate: isDate) : .continuous(low, high, isDate: isDate)
  }

  /// The domain up to the values that the axis shows. Without an axis it ends at the data.
  private static func rounded(_ low: Double, _ high: Double, for axis: ChartOptions.AxisChoice) -> (Double, Double) {
    let all: [AxisMarkValues]
    switch axis {
    case .hidden: return (low, high)
    case .automatic: all = [.automatic]
    case .sets(let sets): all = sets.map(\.values)
    }
    var ends = (low, high)
    for values in all {
      let ticks: [Double]
      switch values.kind {
      case .automatic(let count, let minimum): ticks = Ticks.numbers(low, high, step: max(Ticks.step(high - low, count ?? 4), minimum ?? 0), isInside: false)
      case .step(let step): ticks = Ticks.numbers(low, high, step: step, isInside: false)
      case .list(let list): ticks = list.compactMap(\.number).sorted()
      case .dates: ticks = []
      }
      if values.roundsLow, let first = ticks.first { ends.0 = min(ends.0, first) }
      if values.roundsHigh, let last = ticks.last { ends.1 = max(ends.1, last) }
    }
    return ends
  }

  /// Where the grid lines go when the app does not say so, and the unit that dates are shown in.
  /// In a scrolling chart, `shown` is the part of the axis that is visible at a time. The gaps go by that.
  func ticks(_ values: AxisMarkValues, shown: Double? = nil) -> ([_ChartValue], Calendar.Component?) {
    if case .list(let list) = values.kind { return (list, unit ?? Self.unit(of: list)) }
    switch domain {
    case .names(let names): return (names, nil)
    case .continuous(let a, let b, let isDate):
      let low = min(a, b), high = max(a, b)
      switch values.kind {
      case .dates(let unit, let count, let calendar): return (Ticks.dates(low, high, by: unit, count, calendar).map { .date($0) }, unit)
      case .step(let step): return (Ticks.numbers(low, high, step: step).map { isDate ? .date($0) : .number($0) }, nil)
      case .automatic(let count, let minimum):
        if isDate { let (list, unit) = Ticks.dates(low, high, count ?? 4, shown: shown.map { $0 * (high - low) }); return (list.map { .date($0) }, unit) }
        if type == .log { return (stride(from: log10(max(low, 1e-9)).rounded(.up), through: log10(high) + 1e-9, by: 1).map { .number(pow(10, $0)) }, nil) }
        var step = Ticks.step((high - low) * (shown ?? 1), count ?? 4)
        if let minimum { step = max(step, minimum) }
        return (Ticks.numbers(low, high, step: step).map { .number($0) }, nil)
      case .list: return ([], nil)
      }
    }
  }
  private static func unit(of list: [_ChartValue]) -> Calendar.Component? {
    let dates = list.compactMap { if case .date(let n) = $0 { n } else { nil } }
    guard dates.count > 1 else { return dates.isEmpty ? nil : .day }
    let gap = zip(dates, dates.dropFirst()).map { abs($1 - $0) }.min()!
    return gap < 60 ? .second : gap < 3600 ? .minute : gap < 86000 ? .hour : gap < 2_400_000 ? .day : gap < 31_000_000 ? .month : .year
  }
}
