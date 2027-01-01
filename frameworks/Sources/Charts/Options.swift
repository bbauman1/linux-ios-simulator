import Foundation
import SwiftUI

/// What the modifiers around a chart ask for. It travels in the environment, so they also work around a group of charts.
struct ChartOptions {
  struct Style { var names: [_ChartValue] = [], styles: [_ChartValue: AnyShapeStyle] = [:], range: [AnyShapeStyle] = [], gradient: [Color]?, make: ((_ChartValue) -> AnyShapeStyle?)?, showsAll = false, bounds: ClosedRange<Double>?, type: ScaleType? }
  struct Symbols { var shapes: [_ChartValue: AnyShape] = [:], range: [AnyShape] = [], names: [_ChartValue] = [], make: ((_ChartValue) -> AnyShape?)? }
  struct Strokes { var styles: [_ChartValue: StrokeStyle] = [:], range: [StrokeStyle] = [], names: [_ChartValue] = [], make: ((_ChartValue) -> StrokeStyle?)? }
  struct Sizes { var range: [CGFloat] = [20, 400], names: [_ChartValue] = [], make: ((_ChartValue) -> CGFloat?)?, bounds: ClosedRange<Double>?, type: ScaleType? }
  struct Title { let view: AnyView, position: AnnotationPosition, alignment: Alignment?, spacing: CGFloat? }
  enum AxisChoice { case automatic, hidden, sets([_AxisMarkSet]) }
  struct Legend { var visibility = Visibility.automatic, position = AnnotationPosition.automatic, alignment: Alignment?, spacing: CGFloat?, content: AnyView? }
  /// Gets the two ends of what was chosen, which are the same for a single value.
  struct Selection { enum Kind { case x, y, angle, xRange, yRange }; let kind: Kind, set: @MainActor ((CGPoint, CGPoint)?, ChartProxy) -> Void; var isRange: Bool { kind == .xRange || kind == .yRange } }
  var x = ScaleOptions(), y = ScaleOptions(), z = ScaleOptions(), zSets: [_AxisMarkSet]?, hidesZ = false, zTitle: Title?, pose: Binding<Chart3DPose>?, firstPose: Chart3DPose?, projection = Chart3DCameraProjection.automatic, xSets: [_AxisMarkSet]?, ySets: [_AxisMarkSet]?, hidesX = false, hidesY = false
  /// `chartXAxis(.hidden)` hides the axis also when marks for it are given, inside or outside.
  var xAxis: AxisChoice { hidesX ? .hidden : xSets.map { .sets($0) } ?? .automatic }
  var zAxis: AxisChoice { hidesZ ? .hidden : zSets.map { .sets($0) } ?? .automatic }
  var yAxis: AxisChoice { hidesY ? .hidden : ySets.map { .sets($0) } ?? .automatic }
  var xTitle: Title?, yTitle: Title?, legend = Legend()
  var style = Style(), symbols = Symbols(), strokes = Strokes(), sizes = Sizes()
  var overlays: [(Alignment, (ChartProxy) -> AnyView)] = [], backgrounds: [(Alignment, (ChartProxy) -> AnyView)] = [], plotStyle: ((ChartPlotContent) -> AnyView)?
  var selections: [Selection] = [], gestures: [(ChartProxy) -> AnyGesture<Void>] = []
  var scrolls: Axis.Set = [], visibleX: Double?, visibleY: Double?, scrollX: Binding<_ChartValue?>?, scrollY: Binding<_ChartValue?>?, scrollTarget: (any ChartScrollTargetBehavior)?
  var xAxisStyle: ((ChartAxisContent) -> AnyView)?, yAxisStyle: ((ChartAxisContent) -> AnyView)?
}
private struct ChartOptionsKey: EnvironmentKey { static var defaultValue: ChartOptions { ChartOptions() } }
extension EnvironmentValues { var chartOptions: ChartOptions { get { self[ChartOptionsKey.self] } set { self[ChartOptionsKey.self] = newValue } } }

/// Finds values for places in a chart, and places for values. Places are in the plot's own coordinates.
@preconcurrency @MainActor public struct ChartProxy {
  let model: ChartModel, frame: Anchor<CGRect>?
  public let plotSize: CGSize
  public var plotAreaSize: CGSize { plotSize }
  public var plotFrame: Anchor<CGRect>? { frame }
  public var plotAreaFrame: Anchor<CGRect> { frame! }
  public var plotContainerFrame: Anchor<CGRect>? { frame }
  public func position<P: Plottable>(forX value: P) -> CGFloat? { model.x.position(value.chartValue, in: plotSize.width) }
  public func position<P: Plottable>(forY value: P) -> CGFloat? { model.y.position(value.chartValue, in: plotSize.height) }
  public func position<X: Plottable, Y: Plottable>(for value: (x: X, y: Y)) -> CGPoint? { position(forX: value.x).flatMap { x in position(forY: value.y).map { CGPoint(x: x, y: $0) } } }
  /// The room that a value with a unit or a name takes.
  public func positionRange<P: Plottable>(forX value: P) -> ClosedRange<CGFloat>? { range(model.x, value.chartValue, plotSize.width) }
  public func positionRange<P: Plottable>(forY value: P) -> ClosedRange<CGFloat>? { range(model.y, value.chartValue, plotSize.height) }
  private func range(_ scale: Scale, _ value: _ChartValue, _ length: CGFloat) -> ClosedRange<CGFloat>? {
    if let unit = scale.unit, case .date(let n) = value, let span = Calendar.autoupdatingCurrent.dateInterval(of: unit, for: Date(timeIntervalSinceReferenceDate: n)), let a = scale.position(span.start._chartValue, in: length), let b = scale.position(span.end._chartValue, in: length) { return min(a, b)...max(a, b) }
    guard let middle = scale.position(value, in: length) else { return nil }
    let half = (scale.band(in: length) ?? 0) / 2
    return middle - half...middle + half
  }
  public func value<P: Plottable>(atX position: CGFloat, as type: P.Type = P.self) -> P? { model.x.value(at: position, in: plotSize.width).flatMap { P(chartValue: $0) ?? Self.rounded($0) } }
  public func value<P: Plottable>(atY position: CGFloat, as type: P.Type = P.self) -> P? { model.y.value(at: position, in: plotSize.height).flatMap { P(chartValue: $0) ?? Self.rounded($0) } }
  public func value<X: Plottable, Y: Plottable>(at position: CGPoint, as type: (X, Y).Type = (X, Y).self) -> (X, Y)? { value(atX: position.x, as: X.self).flatMap { x in value(atY: position.y, as: Y.self).map { (x, $0) } } }
  private static func rounded<P: Plottable>(_ value: _ChartValue) -> P? { value.number.flatMap { P(chartValue: value.with($0.rounded())) } }
  public func foregroundStyle<P: Plottable>(for value: P) -> AnyShapeStyle? { model.style(for: value.chartValue) }
  public func symbol<P: Plottable>(for value: P) -> AnyShape? { model.symbol(for: value.chartValue) }
  public func angle(at position: CGPoint) -> Angle {
    let turn = atan2(position.x - plotSize.width / 2, plotSize.height / 2 - position.y)
    return .radians(turn < 0 ? turn + 2 * .pi : turn)
  }
  /// The sum of the slices up to an angle.
  public func value<P: Plottable>(atAngle angle: Angle, as type: P.Type = P.self) -> P? {
    let total = model.marks.filter { $0.mark.kind == .sector }.compactMap { $0.mark.y?.value.number }.reduce(0, +), value = _ChartValue.number(total * angle.radians / (2 * .pi))
    return P(chartValue: value) ?? Self.rounded(value)
  }
}

extension View {
  func chartOption(_ change: @escaping (inout ChartOptions) -> Void) -> some View { transformEnvironment(\.chartOptions, transform: change) }

  // MARK: Scales

  public func chartXScale<D: ScaleDomain>(domain: D, range: PlotDimensionScaleRange = .plotDimension, type: ScaleType? = nil) -> some View { chartOption { $0.x = .init(domain: domain._domain, range: range, type: type ?? $0.x.type) } }
  public func chartXScale(range: PlotDimensionScaleRange, type: ScaleType? = nil) -> some View { chartOption { $0.x.range = range; $0.x.type = type ?? $0.x.type } }
  public func chartXScale(type: ScaleType?) -> some View { chartOption { $0.x.type = type } }
  public func chartYScale<D: ScaleDomain>(domain: D, range: PlotDimensionScaleRange = .plotDimension, type: ScaleType? = nil) -> some View { chartOption { $0.y = .init(domain: domain._domain, range: range, type: type ?? $0.y.type) } }
  public func chartYScale(range: PlotDimensionScaleRange, type: ScaleType? = nil) -> some View { chartOption { $0.y.range = range; $0.y.type = type ?? $0.y.type } }
  public func chartYScale(type: ScaleType?) -> some View { chartOption { $0.y.type = type } }

  public func chartForegroundStyleScale<D: Plottable, S: ShapeStyle>(_ mapping: KeyValuePairs<D, S>) -> some View {
    let pairs = mapping.map { ($0.key.chartValue, AnyShapeStyle($0.value)) }
    return chartOption { $0.style = .init(names: pairs.map(\.0), styles: Dictionary(pairs) { a, _ in a }, showsAll: true) }
  }
  public func chartForegroundStyleScale<D: Plottable, S: ShapeStyle>(domain: [D], range: [S]) -> some View {
    let names = domain.map(\.chartValue), range = range.map { AnyShapeStyle($0) }
    return chartOption { $0.style = .init(names: names, range: range, showsAll: true) }
  }
  public func chartForegroundStyleScale<S: ShapeStyle>(range: [S]) -> some View {
    let styles = range.map { AnyShapeStyle($0) }, colors = range.compactMap { $0 as? Color }
    return chartOption { $0.style = .init(range: styles, gradient: colors.count == styles.count ? colors : nil) }
  }
  public func chartForegroundStyleScale(range: Gradient) -> some View { let colors = range.stops.map(\.color); return chartOption { $0.style = .init(gradient: colors) } }
  public func chartForegroundStyleScale<D: Plottable>(domain: [D]) -> some View { let names = domain.map(\.chartValue); return chartOption { $0.style.names = names; $0.style.showsAll = true } }
  public func chartForegroundStyleScale<D: Plottable, S: ShapeStyle>(domain: [D], mapping: @escaping (D) -> S) -> some View {
    let names = domain.map(\.chartValue)
    return chartOption { $0.style = .init(names: names, make: { D(chartValue: $0).map { AnyShapeStyle(mapping($0)) } }, showsAll: true) }
  }
  public func chartForegroundStyleScale<D: Plottable, S: ShapeStyle>(mapping: @escaping (D) -> S) -> some View { chartOption { $0.style = .init(make: { D(chartValue: $0).map { AnyShapeStyle(mapping($0)) } }) } }
  public func chartSymbolScale<D: Plottable, S: ChartSymbolShape>(_ mapping: KeyValuePairs<D, S>) -> some View {
    let shapes = Dictionary(mapping.map { ($0.key.chartValue, AnyShape($0.value)) }) { a, _ in a }
    return chartOption { $0.symbols.shapes = shapes }
  }
  public func chartSymbolScale<S: ChartSymbolShape>(range: [S]) -> some View { let range = range.map { AnyShape($0) }; return chartOption { $0.symbols.range = range } }
  public func chartLineStyleScale<D: Plottable>(_ mapping: KeyValuePairs<D, StrokeStyle>) -> some View { let styles = Dictionary(mapping.map { ($0.key.chartValue, $0.value) }) { a, _ in a }; return chartOption { $0.strokes.styles = styles } }

  // MARK: Axes, titles and the legend

  public func chartXAxis(_ visibility: Visibility) -> some View { chartOption { if visibility != .automatic { $0.hidesX = visibility == .hidden } } }
  public func chartYAxis(_ visibility: Visibility) -> some View { chartOption { if visibility != .automatic { $0.hidesY = visibility == .hidden } } }
  public func chartXAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { let sets = content()._sets; return chartOption { $0.xSets = sets } }
  public func chartYAxis<C: AxisContent>(@AxisContentBuilder content: () -> C) -> some View { let sets = content()._sets; return chartOption { $0.ySets = sets } }
  public func chartXAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View {
    let title = ChartOptions.Title(view: AnyView(content()), position: position, alignment: alignment, spacing: spacing)
    return chartOption { $0.xTitle = title }
  }
  public func chartXAxisLabel(_ label: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
  @_disfavoredOverload public func chartXAxisLabel<S: StringProtocol>(_ label: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartXAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
  public func chartYAxisLabel<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View {
    let title = ChartOptions.Title(view: AnyView(content()), position: position, alignment: alignment, spacing: spacing)
    return chartOption { $0.yTitle = title }
  }
  public func chartYAxisLabel(_ label: LocalizedStringKey, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
  @_disfavoredOverload public func chartYAxisLabel<S: StringProtocol>(_ label: S, position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartYAxisLabel(position: position, alignment: alignment, spacing: spacing) { Text(label) } }
  public func chartLegend(_ visibility: Visibility) -> some View { chartOption { $0.legend.visibility = visibility } }
  public func chartLegend(position: AnnotationPosition, alignment: Alignment? = nil, spacing: CGFloat? = nil) -> some View { chartOption { ($0.legend.position, $0.legend.alignment, $0.legend.spacing) = (position, alignment, spacing) } }
  public func chartLegend<C: View>(position: AnnotationPosition = .automatic, alignment: Alignment? = nil, spacing: CGFloat? = nil, @ViewBuilder content: () -> C) -> some View {
    let content = AnyView(content())
    return chartOption { $0.legend = .init(visibility: .visible, position: position, alignment: alignment, spacing: spacing, content: content) }
  }

  // MARK: The plot, what lies over it, and touches

  public func chartPlotStyle<C: View>(@ViewBuilder content: @escaping (ChartPlotContent) -> C) -> some View { chartOption { $0.plotStyle = { AnyView(content($0)) } } }
  public func chartOverlay<V: View>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View { chartOption { $0.overlays.append((alignment, { AnyView(content($0)) })) } }
  public func chartBackground<V: View>(alignment: Alignment = .center, @ViewBuilder content: @escaping (ChartProxy) -> V) -> some View { chartOption { $0.backgrounds.append((alignment, { AnyView(content($0)) })) } }
  public func chartGesture<G: Gesture>(_ gesture: @escaping (ChartProxy) -> G) -> some View { chartOption { $0.gestures.append { proxy in AnyGesture(gesture(proxy).map { _ in () }) } } }
  public func chartXSelection<P: Plottable>(value: Binding<P?>) -> some View {
    chartOption { $0.selections.append(.init(kind: .x) { ends, proxy in value.wrappedValue = ends.flatMap { proxy.value(atX: proxy.inside(x: $0.0.x), as: P.self) } }) }
  }
  public func chartYSelection<P: Plottable>(value: Binding<P?>) -> some View {
    chartOption { $0.selections.append(.init(kind: .y) { ends, proxy in value.wrappedValue = ends.flatMap { proxy.value(atY: proxy.inside(y: $0.0.y), as: P.self) } }) }
  }
  public func chartAngleSelection<P: Plottable>(value: Binding<P?>) -> some View {
    chartOption { $0.selections.append(.init(kind: .angle) { ends, proxy in value.wrappedValue = ends.flatMap { proxy.value(atAngle: proxy.angle(at: $0.0), as: P.self) } }) }
  }
  public func chartScrollableAxes(_ axes: Axis.Set) -> some View { chartOption { $0.scrolls = axes } }
  public func chartXVisibleDomain<P: Plottable>(length: P) -> some View where P.PrimitivePlottable: BinaryFloatingPoint { let n = length.chartValue.number; return chartOption { $0.visibleX = n } }
  public func chartXVisibleDomain<P: Plottable>(length: P) -> some View where P.PrimitivePlottable: BinaryInteger { let n = length.chartValue.number; return chartOption { $0.visibleX = n } }
  public func chartScrollPosition<P: Plottable>(initialX x: P) -> some View { let value = x.chartValue; return chartOption { $0.scrollX = .constant(value) } }
  public func chartScrollPosition<P: Plottable>(x: Binding<P>) -> some View {
    let binding = Binding<_ChartValue?>(get: { x.wrappedValue.chartValue }, set: { if let new = $0.flatMap({ P(chartValue: $0) }) { x.wrappedValue = new } })
    return chartOption { $0.scrollX = binding }
  }
}
