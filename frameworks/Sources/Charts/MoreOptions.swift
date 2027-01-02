import Foundation
import SwiftUI

// Scales with their own domain, range and type, charts that scroll up and down, and touches that choose a range.

/// What a scale turns values into: a list, or a stretch between two of them.
public protocol ScaleRange { associatedtype VisualValue; var _values: [VisualValue] { get } }
extension Array: ScaleRange { public var _values: [Element] { self } }
extension ClosedRange: ScaleRange { public var _values: [Bound] { [lowerBound, upperBound] } }
extension Gradient: ScaleRange { public var _values: [Color] { stops.map(\.color) } }

extension _ScaleDomain {
  var numbers: ClosedRange<Double>? { bounds.flatMap { ends in ends.0.number.flatMap { a in ends.1.number.map { min(a, $0)...max(a, $0) } } } }
}
extension ScaleType {
  /// Where a number lies between two others on such a scale.
  func part(_ n: Double, _ range: ClosedRange<Double>) -> Double {
    let low = even(range.lowerBound), span = even(range.upperBound) - low
    return span == 0 ? 1 : min(max((even(n) - low) / span, 0), 1)
  }
}
extension View {
  // MARK: Colors

  public func chartForegroundStyleScale<D: ScaleDomain, R: ScaleRange>(domain: D, range: R, type: ScaleType? = nil) -> some View where R.VisualValue: ShapeStyle {
    let domain = domain._domain, styles = range._values.map { AnyShapeStyle($0) }, colors = range._values.compactMap { $0 as? Color }
    return chartOption { $0.style = .init(names: domain.names ?? [], range: domain.names == nil ? styles : range is Gradient ? [] : styles, gradient: colors.count == styles.count ? colors : nil, showsAll: domain.names != nil, bounds: domain.numbers, type: type) }
  }
  public func chartForegroundStyleScale<R: ScaleRange>(range: R, type: ScaleType? = nil) -> some View where R.VisualValue: ShapeStyle {
    let styles = range._values.map { AnyShapeStyle($0) }, colors = range._values.compactMap { $0 as? Color }
    return chartOption { $0.style = .init(range: range is Gradient ? [] : styles, gradient: colors.count == styles.count ? colors : nil, type: type) }
  }
  public func chartForegroundStyleScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View {
    let domain = domain._domain
    return chartOption { ($0.style.names, $0.style.showsAll, $0.style.bounds, $0.style.type) = (domain.names ?? [], domain.names != nil, domain.numbers, type ?? $0.style.type) }
  }
  public func chartForegroundStyleScale(type: ScaleType?) -> some View { chartOption { $0.style.type = type } }

  // MARK: Symbols

  public func chartSymbolScale<D: ScaleDomain>(domain: D) -> some View { let names = domain._domain.names ?? []; return chartOption { $0.symbols.names = names } }
  public func chartSymbolScale<D: ScaleDomain, R: ScaleRange>(domain: D, range: R) -> some View where R.VisualValue: ChartSymbolShape {
    let names = domain._domain.names ?? [], range = range._values.map { AnyShape($0) }
    return chartOption { $0.symbols = .init(range: range, names: names) }
  }
  public func chartSymbolScale<D: Collection, S: ChartSymbolShape>(domain: D, mapping: @escaping (D.Element) -> S) -> some View where D.Element: Plottable {
    let names = domain.map(\.chartValue)
    return chartOption { $0.symbols = .init(names: names, make: { D.Element(chartValue: $0).map { AnyShape(mapping($0)) } }) }
  }
  public func chartSymbolScale<D: Plottable, S: ChartSymbolShape>(mapping: @escaping (D) -> S) -> some View { chartOption { $0.symbols = .init(make: { D(chartValue: $0).map { AnyShape(mapping($0)) } }) } }
  @_disfavoredOverload public func chartSymbolScale(range: [any ChartSymbolShape]) -> some View { let range = range.map { AnyShape($0) }; return chartOption { $0.symbols.range = range } }

  // MARK: Lines

  public func chartLineStyleScale<D: ScaleDomain>(domain: D) -> some View { let names = domain._domain.names ?? []; return chartOption { $0.strokes.names = names } }
  public func chartLineStyleScale<D: ScaleDomain, R: ScaleRange>(domain: D, range: R) -> some View where R.VisualValue == StrokeStyle {
    let names = domain._domain.names ?? [], range = range._values
    return chartOption { $0.strokes = .init(range: range, names: names) }
  }
  public func chartLineStyleScale<R: ScaleRange>(range: R) -> some View where R.VisualValue == StrokeStyle { let range = range._values; return chartOption { $0.strokes.range = range } }
  public func chartLineStyleScale<D: Collection>(domain: D, mapping: @escaping (D.Element) -> StrokeStyle) -> some View where D.Element: Plottable {
    let names = domain.map(\.chartValue)
    return chartOption { $0.strokes = .init(names: names, make: { D.Element(chartValue: $0).map(mapping) }) }
  }
  public func chartLineStyleScale<D: Plottable>(mapping: @escaping (D) -> StrokeStyle) -> some View { chartOption { $0.strokes = .init(make: { D(chartValue: $0).map(mapping) }) } }

  // MARK: Sizes of symbols, in square points

  public func chartSymbolSizeScale<D: Plottable>(_ mapping: KeyValuePairs<D, CGFloat>) -> some View { let sizes = Dictionary(mapping.map { ($0.key.chartValue, $0.value) }) { a, _ in a }; return chartOption { $0.sizes = .init(make: { sizes[$0] }) } }
  public func chartSymbolSizeScale<D: Collection>(domain: D, mapping: @escaping (D.Element) -> CGFloat) -> some View where D.Element: Plottable { chartSymbolSizeScale(mapping: mapping) }
  public func chartSymbolSizeScale<D: Plottable>(mapping: @escaping (D) -> CGFloat) -> some View { chartOption { $0.sizes = .init(make: { D(chartValue: $0).map(mapping) }) } }
  public func chartSymbolSizeScale<D: ScaleDomain, R: ScaleRange>(domain: D, range: R, type: ScaleType? = nil) -> some View where R.VisualValue == CGFloat {
    let domain = domain._domain, range = range._values
    return chartOption { $0.sizes = .init(range: range, names: domain.names ?? [], bounds: domain.numbers, type: type) }
  }
  public func chartSymbolSizeScale<D: ScaleDomain>(domain: D, type: ScaleType? = nil) -> some View {
    let domain = domain._domain
    return chartOption { ($0.sizes.names, $0.sizes.bounds, $0.sizes.type) = (domain.names ?? [], domain.numbers, type ?? $0.sizes.type) }
  }
  public func chartSymbolSizeScale<R: ScaleRange>(range: R, type: ScaleType? = nil) -> some View where R.VisualValue == CGFloat { let range = range._values; return chartOption { $0.sizes.range = range; $0.sizes.type = type ?? $0.sizes.type } }
  public func chartSymbolSizeScale(type: ScaleType?) -> some View { chartOption { $0.sizes.type = type } }

  // MARK: Axes

  /// Changes the labels of an axis as one view. Its lines belong to the plot.
  public func chartXAxisStyle<C: View>(@ViewBuilder content: @escaping (ChartAxisContent) -> C) -> some View { chartOption { $0.xAxisStyle = { AnyView(content($0)) } } }
  public func chartYAxisStyle<C: View>(@ViewBuilder content: @escaping (ChartAxisContent) -> C) -> some View { chartOption { $0.yAxisStyle = { AnyView(content($0)) } } }

  // MARK: Scrolling

  public func chartYVisibleDomain<P: Plottable>(length: P) -> some View where P.PrimitivePlottable: BinaryFloatingPoint { let n = length.chartValue.number; return chartOption { $0.visibleY = n } }
  public func chartYVisibleDomain<P: Plottable>(length: P) -> some View where P.PrimitivePlottable: BinaryInteger { let n = length.chartValue.number; return chartOption { $0.visibleY = n } }
  /// The value at the lower edge, or at the upper one for names.
  public func chartScrollPosition<P: Plottable>(initialY y: P) -> some View { let value = y.chartValue; return chartOption { $0.scrollY = .constant(value) } }
  public func chartScrollPosition<P: Plottable>(y: Binding<P>) -> some View {
    let binding = Binding<_ChartValue?>(get: { y.wrappedValue.chartValue }, set: { if let new = $0.flatMap({ P(chartValue: $0) }) { y.wrappedValue = new } })
    return chartOption { $0.scrollY = binding }
  }
  public func chartScrollTargetBehavior<B: ChartScrollTargetBehavior>(_ behavior: B) -> some View { chartOption { $0.scrollTarget = behavior } }

  // MARK: Choosing a range

  /// Two fingers choose the range between them.
  public func chartXSelection<P: Plottable & Comparable>(range: Binding<ClosedRange<P>?>) -> some View {
    chartOption { $0.selections.append(.init(kind: .xRange) { ends, proxy in range.wrappedValue = ends.flatMap { ends in Self.between(proxy.value(atX: proxy.inside(x: ends.0.x), as: P.self), proxy.value(atX: proxy.inside(x: ends.1.x), as: P.self)) } }) }
  }
  public func chartYSelection<P: Plottable & Comparable>(range: Binding<ClosedRange<P>?>) -> some View {
    chartOption { $0.selections.append(.init(kind: .yRange) { ends, proxy in range.wrappedValue = ends.flatMap { ends in Self.between(proxy.value(atY: proxy.inside(y: ends.0.y), as: P.self), proxy.value(atY: proxy.inside(y: ends.1.y), as: P.self)) } }) }
  }
  /// Nothing selects depth with a finger here yet, so the value stays as it is.
  public func chartZSelection<P: Plottable>(value: Binding<P?>) -> some View { _noteNotYet("chartZSelection"); return self }
  public func chartZSelection<P: Plottable & Comparable>(range: Binding<ClosedRange<P>?>) -> some View { _noteNotYet("chartZSelection"); return self }
  private static func between<P: Comparable>(_ a: P?, _ b: P?) -> ClosedRange<P>? { a.flatMap { a in b.map { min(a, $0)...max(a, $0) } } }
}
/// The labels of an axis, for `chartXAxisStyle`.
public struct ChartAxisContent: View {
  let content: AnyView
  public var body: some View { content }
}
extension ChartProxy {
  func inside(x: CGFloat) -> CGFloat { min(max(x, 0), plotSize.width - 0.01) }
  func inside(y: CGFloat) -> CGFloat { min(max(y, 0), plotSize.height - 0.01) }
  private func select(_ kind: ChartOptions.Selection.Kind, _ a: CGPoint, _ b: CGPoint) { for selection in model.options.selections where selection.kind == kind { selection.set((a, b), self) } }
  /// For gestures of the app: these set the bindings of the chart's selections.
  public func selectXValue(at x: CGFloat) { select(.x, CGPoint(x: x, y: 0), CGPoint(x: x, y: 0)) }
  public func selectYValue(at y: CGFloat) { select(.y, CGPoint(x: 0, y: y), CGPoint(x: 0, y: y)) }
  public func selectXRange(from: CGFloat, to: CGFloat) { select(.xRange, CGPoint(x: from, y: 0), CGPoint(x: to, y: 0)) }
  public func selectYRange(from: CGFloat, to: CGFloat) { select(.yRange, CGPoint(x: 0, y: from), CGPoint(x: 0, y: to)) }
  public func selectAngleValue(at angle: Angle) {
    let place = CGPoint(x: plotSize.width / 2 + sin(angle.radians) * 10, y: plotSize.height / 2 - cos(angle.radians) * 10)
    select(.angle, place, place)
  }
}

// MARK: - Where scrolling ends

@MainActor @preconcurrency public protocol ChartScrollTargetBehavior {
  typealias TargetContext = ChartScrollTargetBehaviorContext
  func updateTarget(_ target: inout ScrollTarget, context: TargetContext)
}
@dynamicMemberLookup public struct ChartScrollTargetBehaviorContext {
  /// Its places are those of the whole plot, also of the part that is out of sight.
  public let chartProxy: ChartProxy
  let base: ScrollTargetBehaviorContext
  public subscript<T>(dynamicMember path: KeyPath<ScrollTargetBehaviorContext, T>) -> T { base[keyPath: path] }
}
struct ScrollEnd: ScrollTargetBehavior {
  let behavior: any ChartScrollTargetBehavior, model: ChartModel
  func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
    behavior.updateTarget(&target, context: .init(chartProxy: ChartProxy(model: model, frame: nil, plotSize: context.contentSize), base: context))
  }
}
/// The larger steps that a quick swipe stops at.
public struct MajorValueAlignment<Value> {
  enum Kind { case page, unit(Double), matching(DateComponents) }
  let kind: Kind
  public static var page: Self { .init(kind: .page) }
}
extension MajorValueAlignment where Value: Plottable { public static func unit(_ unit: Value) -> Self { .init(kind: unit.chartValue.number.map { .unit($0) } ?? .page) } }
extension MajorValueAlignment where Value == Date { public static func matching(_ components: DateComponents) -> Self { .init(kind: .matching(components)) } }
/// Whether one swipe goes further than the next larger step.
public struct ValueAlignedLimitBehavior: Hashable, Sendable {
  let name: String
  public static let automatic = Self(name: "automatic"), always = Self(name: "always"), never = Self(name: "never")
}
/// Ends at values with even distances.
public struct ValueAlignedChartScrollTargetBehavior: ChartScrollTargetBehavior {
  enum Step { case unit(Double), matching(DateComponents) }
  struct Rule { var step: Step, major: Step? = nil, isPaged = false }
  let x: Rule, y: Rule, limit: ValueAlignedLimitBehavior
  private static func rule<T>(_ step: Step, _ major: MajorValueAlignment<T>?) -> Rule {
    switch major?.kind {
    case nil: Rule(step: step)
    case .page: Rule(step: step, isPaged: true)
    case .unit(let n): Rule(step: step, major: .unit(n))
    case .matching(let c): Rule(step: step, major: .matching(c))
    }
  }
  private static func step<T: Plottable>(_ unit: T) -> Step { .unit(unit.chartValue.number ?? 1) }
  public init(matching: DateComponents, majorAlignment: MajorValueAlignment<Date>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) { x = Self.rule(.matching(matching), majorAlignment); y = x; limit = limitBehavior }
  public init<T: Plottable>(unit: T, majorAlignment: MajorValueAlignment<T>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) { x = Self.rule(Self.step(unit), majorAlignment); y = x; limit = limitBehavior }
  public init(xMatching: DateComponents, yMatching: DateComponents, xMajorAlignment: MajorValueAlignment<Date>? = nil, yMajorAlignment: MajorValueAlignment<Date>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) {
    (x, y, limit) = (Self.rule(.matching(xMatching), xMajorAlignment), Self.rule(.matching(yMatching), yMajorAlignment), limitBehavior)
  }
  public init<Y: Plottable>(xMatching: DateComponents, yUnit: Y, xMajorAlignment: MajorValueAlignment<Date>? = nil, yMajorAlignment: MajorValueAlignment<Y>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) {
    (x, y, limit) = (Self.rule(.matching(xMatching), xMajorAlignment), Self.rule(Self.step(yUnit), yMajorAlignment), limitBehavior)
  }
  public init<X: Plottable>(xUnit: X, yMatching: DateComponents, xMajorAlignment: MajorValueAlignment<X>? = nil, yMajorAlignment: MajorValueAlignment<Date>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) {
    (x, y, limit) = (Self.rule(Self.step(xUnit), xMajorAlignment), Self.rule(.matching(yMatching), yMajorAlignment), limitBehavior)
  }
  public init<X: Plottable, Y: Plottable>(xUnit: X, yUnit: Y, xMajorAlignment: MajorValueAlignment<X>? = nil, yMajorAlignment: MajorValueAlignment<Y>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) {
    (x, y, limit) = (Self.rule(Self.step(xUnit), xMajorAlignment), Self.rule(Self.step(yUnit), yMajorAlignment), limitBehavior)
  }
  /// The closest value of a step.
  private static func nearest(_ value: _ChartValue, _ step: Step) -> _ChartValue {
    guard let n = value.number else { return value }
    switch step {
    case .unit(let unit): return unit > 0 ? value.with((n / unit).rounded() * unit) : value
    case .matching(let components):
      let calendar = Calendar.autoupdatingCurrent, date = Date(timeIntervalSinceReferenceDate: n)
      if calendar.date(date, matchesComponents: components) { return value }
      let around = [Calendar.SearchDirection.backward, .forward].compactMap { calendar.nextDate(after: date, matching: components, matchingPolicy: .nextTime, direction: $0)?.timeIntervalSinceReferenceDate }
      return around.min { abs($0 - n) < abs($1 - n) }.map { value.with($0) } ?? value
    }
  }
  /// `edge` is where the scale starts in the part that can be seen: its lower edge for numbers that grow upwards.
  private func end(_ rule: Rule, _ scale: Scale, _ edge: CGFloat, from start: CGFloat, speed: CGFloat, page: CGFloat, length: CGFloat) -> CGFloat {
    let isQuick = abs(speed) > 500, single = limit != .never && (rule.isPaged || limit == .always)
    var edge = edge
    if rule.isPaged, isQuick, single { edge = start + (speed > 0 ? page : -page) }
    if scale.isNames { return scale.borders(in: length).min { abs($0 - edge) < abs($1 - edge) } ?? edge }
    guard let value = scale.value(at: edge, in: length) else { return edge }
    return scale.position(Self.nearest(value, isQuick ? rule.major ?? rule.step : rule.step), in: length) ?? edge
  }
  public func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
    let model = context.chartProxy.model, size = context.contentSize, page = context.containerSize
    if context.axes.contains(.horizontal) { target.rect.origin.x = end(x, model.x, target.rect.minX, from: context.originalTarget.rect.minX, speed: context.velocity.dx, page: page.width, length: size.width) }
    if context.axes.contains(.vertical) {
      let shift = model.y.isNames ? 0 : page.height
      target.rect.origin.y = end(y, model.y, target.rect.minY + shift, from: context.originalTarget.rect.minY + shift, speed: context.velocity.dy, page: page.height, length: size.height) - shift
    }
  }
}
extension ChartScrollTargetBehavior where Self == ValueAlignedChartScrollTargetBehavior {
  public static func valueAligned(matching: DateComponents, majorAlignment: MajorValueAlignment<Date>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) -> Self { .init(matching: matching, majorAlignment: majorAlignment, limitBehavior: limitBehavior) }
  public static func valueAligned<T: Plottable>(unit: T, majorAlignment: MajorValueAlignment<T>? = nil, limitBehavior: ValueAlignedLimitBehavior = .automatic) -> Self { .init(unit: unit, majorAlignment: majorAlignment, limitBehavior: limitBehavior) }
}
