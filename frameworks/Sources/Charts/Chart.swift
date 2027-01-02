import Foundation
@_spi(Host) import SwiftUI

public struct Chart<Content: ChartContent>: View {
  let content: Content
  @Environment(\.chartOptions) private var options
  public init(@ChartContentBuilder content: () -> Content) { self.content = content() }
  public init<Data: RandomAccessCollection, C: ChartContent>(_ data: Data, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, Data.Element.ID, C>, Data.Element: Identifiable { self.content = ForEach(data, content: content) }
  public init<Data: RandomAccessCollection, ID: Hashable, C: ChartContent>(_ data: Data, id: KeyPath<Data.Element, ID>, @ChartContentBuilder content: @escaping (Data.Element) -> C) where Content == ForEach<Data, ID, C> { self.content = ForEach(data, id: id, content: content) }
  public var body: some View {
    ChartBodyView(model: ChartModel(content._marks, options)).environment(\.chartOptions, ChartOptions())
  }
}
/// The plot with its marks, for `chartPlotStyle`.
public struct ChartPlotContent: View {
  let content: AnyView
  public var body: some View { content }
}
private struct PlotFrameKey: PreferenceKey {
  static var defaultValue: Anchor<CGRect>? { nil }
  static func reduce(value: inout Anchor<CGRect>?, nextValue: () -> Anchor<CGRect>?) { value = value ?? nextValue() }
}

/// One line, tick or label of an axis.
private struct AxisPart: Identifiable { let id: String, value: _ChartValue, center: _ChartValue, element: _AxisElement, isLeading: Bool, unit: Calendar.Component?, isCentered: Bool, withYear: Bool }

private struct ChartBodyView: View {
  let model: ChartModel
  private var options: ChartOptions { model.options }

  private func parts(_ choice: ChartOptions.AxisChoice, _ scale: Scale) -> [AxisPart] {
    let sets: [_AxisMarkSet]
    switch choice {
    case .hidden: return []
    case .automatic: sets = [.init(position: .automatic, values: .automatic, make: nil)]
    case .sets(let own): sets = own
    }
    // A single bar has values along one side only.
    guard model.hasPlane, scale.isVertical ? model.hasY : model.hasX else { return [] }
    var result: [AxisPart] = []
    for (number, set) in sets.enumerated() {
      let (values, unit) = scale.ticks(set.values, shown: scale.isVertical ? visibleYPart : visiblePart), isNames = { if case .names = scale.domain { true } else { false } }()
      let withYear = Self.years(scale) > 1, isLeading = scale.isVertical ? set.position == .leading : set.position == .top
      for (index, value) in values.enumerated() {
        guard let part = scale.part(value), part > -1e-6, part < 1 + 1e-6 else { continue }
        let elements = set.make?(AxisValue(index: index, count: values.count, value: value)) ?? Self.standard(isVertical: scale.isVertical)
        for (place, element) in elements.enumerated() {
          let isCentered = element.isCentered ?? isNames, center = isCentered ? Self.middle(value, unit) : value
          // The last of the centered labels may have only part of its room.
          guard scale.part(center).map({ $0 < 1 + 1e-6 }) ?? true else { continue }
          result.append(.init(id: "\(number) \(value) \(place)", value: value, center: center, element: element, isLeading: isLeading, unit: unit, isCentered: isCentered, withYear: withYear))
        }
      }
    }
    return result
  }
  @MainActor private static func standard(isVertical: Bool) -> [_AxisElement] { AxisGridLine()._elements + (isVertical ? [] : AxisTick()._elements) + AxisValueLabel()._elements }
  /// How many calendar years the dates of an axis touch.
  private static func years(_ scale: Scale) -> Int {
    guard case .continuous(let a, let b, true) = scale.domain else { return 0 }
    func year(_ n: Double) -> Int { Calendar.autoupdatingCurrent.component(.year, from: Date(timeIntervalSinceReferenceDate: n)) }
    return abs(year(b) - year(a)) + 1
  }
  /// The middle of the unit that starts at a date.
  private static func middle(_ value: _ChartValue, _ unit: Calendar.Component?) -> _ChartValue {
    guard case .date(let n) = value, let unit, let next = Calendar.autoupdatingCurrent.date(byAdding: unit, value: 1, to: Date(timeIntervalSinceReferenceDate: n)) else { return value }
    return .date((n + next.timeIntervalSinceReferenceDate) / 2)
  }

  var body: some View {
    let legend = options.legend, showsLegend = legend.visibility != .hidden && (legend.content != nil || !model.styleNames.isEmpty || !model.symbolNames.isEmpty)
    let position = legend.position, isBeside = position == .leading || position == .trailing, isFirst = position == .top || position == .leading || position == .topLeading || position == .topTrailing
    let gap = legend.spacing ?? (isBeside ? 8 : 4), layout = isBeside ? AnyLayout(HStackLayout(alignment: legend.alignment?.vertical ?? .top, spacing: gap)) : AnyLayout(VStackLayout(alignment: legend.alignment?.horizontal ?? .leading, spacing: gap))
    layout {
      if showsLegend, isFirst, position != .overlay { legendView }
      HStack(spacing: 4) {
        if let title = options.yTitle, title.position == .leading { sideTitle(title) }
        plot.overlay(alignment: legend.alignment ?? .topLeading) { if showsLegend, position == .overlay { legendView } }
        if let title = options.yTitle, title.position == .trailing { sideTitle(title) }
      }
      if showsLegend, !isFirst, position != .overlay { legendView }
    }
  }
  private func axisTitle(_ title: ChartOptions.Title) -> some View { title.view.font(.caption2).foregroundStyle(.secondary).accessibilityHidden(true) }
  private func sideTitle(_ title: ChartOptions.Title) -> some View { TurnedLayout { axisTitle(title).lineLimit(1).rotationEffect(.degrees(-90)) } }

  @ViewBuilder private var plot: some View {
    let x = parts(options.xAxis, model.x), y = parts(options.yAxis, model.y)
    if let part = visiblePart {
      ScrollingPlot(part: part, model: model, isVertical: false) { frame(x, [], lines: (x, y)) } axis: { frame(x, y, axisOnly: .vertical) }
    } else if let part = visibleYPart {
      ScrollingPlot(part: part, model: model, isVertical: true) { frame([], y, lines: (x, y)) } axis: { frame(x, y, axisOnly: .horizontal) }
    } else { frame(x, y) }
  }
  @Environment(\.systemVersion) private var systemVersion
  private var visiblePart: Double? { options.scrolls.contains(.horizontal) ? visible(model.x, options.visibleX) : nil }
  /// A chart scrolls along one axis at a time here.
  private var visibleYPart: Double? { options.scrolls.contains(.vertical) && visiblePart == nil ? visible(model.y, options.visibleY) : nil }
  private func visible(_ scale: Scale, _ length: Double?) -> Double? {
    switch scale.domain {
    case .continuous(let a, let b, _): let span = abs(b - a); return length.flatMap { $0 < span && span > 0 ? $0 / span : nil }
    case .names(let names):
      let count = length ?? 5, all = Double(names.count)
      // iOS 27 shows a little more: it counts from the first name to the last, as it does for numbers.
      return all > count ? count / (systemVersion >= 27 ? all - 1 : all) : nil
    }
  }
  /// `lines` has the parts whose lines the plot shows, when the labels of an axis are elsewhere.
  private func frame(_ xParts: [AxisPart], _ yParts: [AxisPart], lines: (x: [AxisPart], y: [AxisPart])? = nil, axisOnly: Axis? = nil) -> some View {
    ChartFrame(x: model.x, y: model.y, axisOnly: axisOnly) {
      Group {
        if axisOnly != nil { Color.clear } else {
          let content = ChartPlotContent(content: AnyView(PlotView(model: model, xParts: lines?.x ?? xParts, yParts: lines?.y ?? yParts)))
          if let style = options.plotStyle { style(content) } else { content }
        }
      }
      .anchorPreference(key: PlotFrameKey.self, value: .bounds) { axisOnly != nil ? nil : $0 }
      .layoutValue(key: SlotKey.self, value: .plot)
      labels(xParts.filter(\.isLabel), isVertical: false, options.xAxisStyle).opacity(axisOnly == .vertical ? 0 : 1)
      labels(yParts.filter(\.isLabel), isVertical: true, options.yAxisStyle).opacity(axisOnly == .horizontal ? 0 : 1)
      if axisOnly == nil {
        if let title = options.xTitle { axisTitle(title).layoutValue(key: SlotKey.self, value: .title(isTop: title.position == .top, inPlot: true, part: Self.part(title.alignment), spacing: title.spacing)) }
        if let title = options.yTitle, title.position != .leading, title.position != .trailing { axisTitle(title).layoutValue(key: SlotKey.self, value: .title(isTop: title.position != .bottom, inPlot: false, part: Self.part(title.alignment), spacing: title.spacing)) }
      }
    }
    .overlayPreferenceValue(PlotFrameKey.self) { anchor in if axisOnly == nil { Layers(model: model, layers: options.overlays, anchor: anchor, takesTouches: true) } }
    .backgroundPreferenceValue(PlotFrameKey.self) { anchor in if axisOnly == nil { Layers(model: model, layers: options.backgrounds, anchor: anchor, takesTouches: false) } }
  }
  /// Each label finds its own place, unless the app changes the axis as a whole.
  @ViewBuilder private func labels(_ parts: [AxisPart], isVertical: Bool, _ style: ((ChartAxisContent) -> AnyView)?) -> some View {
    if let style, !parts.isEmpty {
      let axis = ChartFrame(x: model.x, y: model.y, axisOnly: isVertical ? .vertical : .horizontal) {
        Color.clear.layoutValue(key: SlotKey.self, value: .plot)
        ForEach(parts) { label($0, isVertical: isVertical) }
      }
      style(ChartAxisContent(content: AnyView(axis))).layoutValue(key: SlotKey.self, value: .axis(isVertical: isVertical, isLeading: parts.allSatisfy(\.isLeading)))
    } else { ForEach(parts) { label($0, isVertical: isVertical) } }
  }
  private static func part(_ alignment: Alignment?) -> CGFloat { alignment?.horizontal == .trailing ? 1 : alignment != nil && alignment?.horizontal != .leading ? 0.5 : 0 }
  /// What a label does that is wider than the room for its name. Measured with test app 15. Labels with a view of the app's keep their size.
  private func fit(_ part: AxisPart, isOwn: Bool, isVertical: Bool) -> LabelFit {
    guard !isVertical, part.element.anchor == nil else { return .drop }
    if part.element.collisions == .disabled { return .keep }
    guard case .category = part.value, part.isCentered else { return .drop }
    return part.element.collisions == .truncate ? .shortenAtNeighbors(andEdges: systemVersion < 27) : part.element.collisions == .greedy ? .drop : isOwn ? .keep : .shorten
  }
  @ViewBuilder private func label(_ part: AxisPart, isVertical: Bool) -> some View {
    if case .label(let make, _) = part.element.kind {
      Group { if let make { make(part.value, part.unit) } else { AxisText.text(part.value, part.unit, withYear: part.withYear) } }
        .font(part.element.font ?? .caption2).foregroundStyle(part.element.style ?? AnyShapeStyle(Color.secondary)).lineLimit(1)
        .offset(part.element.offset).accessibilityHidden(true)
        .layoutValue(key: SlotKey.self, value: .label(value: part.center, isVertical: isVertical, isLeading: part.isLeading, anchor: part.element.anchor, spacing: part.element.spacing, startsAtLine: !part.isCentered, isInside: isVertical && model.y.inset > 0 && part.element.anchor == nil, fit: fit(part, isOwn: make != nil, isVertical: isVertical)))
    }
  }
  private var legendView: some View { ChartLegendView(model: model) }
}
/// What the colors and symbols of a chart mean.
struct ChartLegendView: View {
  let model: ChartModel
  private var options: ChartOptions { model.options }
  var body: some View {
    if let content = options.legend.content { content } else {
      let isGradient = model.styleNames.count > 1 && options.style.names.isEmpty && model.styleNames.allSatisfy { $0.number != nil }
      if isGradient {
        let numbers = model.styleNames.map { $0.number! }
        ColorKey(low: numbers.min()!, high: numbers.max()!, colors: options.style.gradient)
      } else {
        FlowLayout(spacing: 8, lineSpacing: 4) {
          let isStyled = !model.styleNames.isEmpty, names = isStyled ? model.styleNames : model.symbolNames
          ForEach(names, id: \.self) { name in
            HStack(spacing: 5) {
              (model.symbolNames.contains(name) ? model.symbol(for: name) : AnyShape(Circle())).fill(isStyled ? model.style(for: name) : AnyShapeStyle(Color.blue)).frame(width: 8, height: 8).accessibilityHidden(true)
              AxisText.text(name, nil).foregroundStyle(.secondary)
            }
          }
        }
        .font(.caption2)
      }
    }
  }
}
/// The colors that numbers stand for, with a scale below.
private struct ColorKey: View {
  let low: Double, high: Double, colors: [Color]?
  @Environment(\.colorScheme) private var scheme
  var body: some View {
    let step = Ticks.step(high - low, 3), ticks = Ticks.numbers(low, high, step: step, isInside: false), start = min(ticks.first ?? low, low), end = max(ticks.last ?? high, high), span = max(end - start, 1e-9), width = 120.0
    let colors = colors ?? ChartModel.ramp(scheme), count = 24
    let stops = (0...count).map { i -> Gradient.Stop in
      let part = Double(i) / Double(count), at = part * Double(colors.count - 1), index = min(Int(at), max(colors.count - 2, 0))
      return .init(color: colors.count > 1 ? colors[index].mix(with: colors[index + 1], by: at - Double(index)) : colors.first ?? .blue, location: (low + (high - low) * part - start) / span)
    }
    ZStack(alignment: .topLeading) {
      LinearGradient(stops: stops, startPoint: .leading, endPoint: .trailing).frame(width: width, height: 12)
      ForEach(ticks, id: \.self) { tick in
        let x = (tick - start) / span * width
        Rectangle().fill(.tertiary).frame(width: 1, height: 4).offset(x: x - 0.5, y: 12)
        AxisText.text(.number(tick), nil).font(.caption2).foregroundStyle(.secondary).fixedSize().frame(width: 0, height: 13.33).offset(x: x, y: 18.67).accessibilityHidden(true)
      }
    }
    .frame(width: width, height: 32, alignment: .topLeading).padding(EdgeInsets(top: 4, leading: 8, bottom: 0, trailing: 8))
  }
}
extension AxisPart { fileprivate var isLabel: Bool { if case .label = element.kind { true } else { false } } }

/// What the app puts over or under a chart, and what follows the finger.
private struct Layers: View {
  let model: ChartModel, layers: [(Alignment, (ChartProxy) -> AnyView)], anchor: Anchor<CGRect>?, takesTouches: Bool
  var body: some View {
    if anchor != nil, !layers.isEmpty || takesTouches && !(model.options.selections.isEmpty && model.options.gestures.isEmpty) {
      GeometryReader { space in
        let frame = anchor.map { space[$0] } ?? .zero, proxy = ChartProxy(model: model, frame: anchor, plotSize: frame.size)
        ZStack(alignment: .topLeading) {
          if takesTouches, !(model.options.selections.isEmpty && model.options.gestures.isEmpty) { touches(proxy).frame(width: frame.width, height: frame.height).offset(x: frame.minX, y: frame.minY) }
          ForEach(Array(layers.enumerated()), id: \.offset) { _, layer in layer.1(proxy).frame(width: space.size.width, height: space.size.height, alignment: layer.0) }
        }
      }
    }
  }
  private func touches(_ proxy: ChartProxy) -> some View {
    var view = AnyView(Color.clear.contentShape(Rectangle()))
    let selections = model.options.selections
    let single = selections.filter { !$0.isRange }, ranges = selections.filter(\.isRange)
    // The app's own gesture comes in place of the usual ones.
    if model.options.gestures.isEmpty {
      if !single.isEmpty {
        view = AnyView(view.gesture(DragGesture(minimumDistance: 0).onChanged { drag in single.forEach { $0.set((drag.location, drag.location), proxy) } }.onEnded { _ in single.forEach { $0.set(nil, proxy) } }))
      }
      if !ranges.isEmpty { view = AnyView(view.simultaneousGesture(SpatialEventGesture().onChanged { touches in choose(ranges, touches, proxy) }.onEnded { _ in ranges.forEach { $0.set(nil, proxy) } })) }
    }
    for gesture in model.options.gestures { view = AnyView(view.gesture(gesture(proxy))) }
    return view
  }
}

@MainActor private func choose(_ ranges: [ChartOptions.Selection], _ touches: SpatialEventCollection, _ proxy: ChartProxy) {
  let places = touches.filter { $0.phase == .active }.map(\.location)
  if places.count >= 2 { ranges.forEach { $0.set((places[0], places[1]), proxy) } }
}

// MARK: - Layouts

private enum LabelFit: Equatable { case drop, keep, shorten, shortenAtNeighbors(andEdges: Bool) }
private enum Slot: Sendable {
  case plot, label(value: _ChartValue, isVertical: Bool, isLeading: Bool, anchor: UnitPoint?, spacing: CGFloat?, startsAtLine: Bool, isInside: Bool, fit: LabelFit)
  /// All labels of an axis as one view.
  case axis(isVertical: Bool, isLeading: Bool)
  case title(isTop: Bool, inPlot: Bool, part: CGFloat, spacing: CGFloat?)
}
private struct SlotKey: LayoutValueKey { static let defaultValue = Slot.plot }
/// Gives the labels the room they need along the edges, and the plot the rest.
private struct ChartFrame: Layout {
  let x: Scale, y: Scale
  /// Room for the labels of one axis only, without a plot.
  let axisOnly: Axis?
  private func edges(_ subviews: Subviews) -> EdgeInsets {
    var edges = EdgeInsets(), titles = EdgeInsets()
    for view in subviews {
      if case .title(let isTop, _, _, let spacing) = view[SlotKey.self] {
        let room = view.sizeThatFits(.unspecified).height.rounded(.up) + (spacing ?? 8)
        if isTop { titles.top += room } else { titles.bottom += room }
      }
      if case .axis(let isVertical, let isLeading) = view[SlotKey.self] {
        let size = view.sizeThatFits(.unspecified)
        if isVertical { if isLeading { edges.leading = size.width } else { edges.trailing = size.width } } else if isLeading { edges.top = size.height } else { edges.bottom = size.height }
      }
      guard case .label(_, let isVertical, let isLeading, _, let spacing, _, let isInside, _) = view[SlotKey.self], !isInside else { continue }
      let size = view.sizeThatFits(.unspecified)
      if isVertical { let room = (size.width + (spacing ?? 4)).rounded(.up); if isLeading { edges.leading = max(edges.leading, room) } else { edges.trailing = max(edges.trailing, room) } }
      else { let room = (size.height + (spacing ?? 4)).rounded(.up); if isLeading { edges.top = max(edges.top, room) } else { edges.bottom = max(edges.bottom, room) } }
    }
    edges.top += titles.top; edges.bottom += titles.bottom
    return edges
  }
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
    let edges = edges(subviews), isFree = proposal.width == nil && proposal.height == nil
    // As wide as high by itself, which `aspectRatio(contentMode:)` keeps.
    let size = proposal.replacingUnspecifiedDimensions(by: CGSize(width: 300, height: isFree ? 300 : 200))
    switch axisOnly {
    case .vertical?: return CGSize(width: edges.leading + edges.trailing, height: size.height)
    case .horizontal?: return CGSize(width: size.width, height: edges.top + edges.bottom)
    case nil: break
    }
    // A style for the plot may set its size.
    let plot = subviews.first?.sizeThatFits(.init(width: max(size.width - edges.leading - edges.trailing, 0), height: max(size.height - edges.top - edges.bottom, 0))) ?? .zero
    return CGSize(width: plot.width + edges.leading + edges.trailing, height: plot.height + edges.top + edges.bottom)
  }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    let edges = edges(subviews)
    let plot = CGRect(x: bounds.minX + edges.leading, y: bounds.minY + edges.top, width: max(bounds.width - edges.leading - edges.trailing, 0), height: max(bounds.height - edges.top - edges.bottom, 0))
    var ends: [Bool: CGFloat] = [:]
    for view in subviews {
      switch view[SlotKey.self] {
      case .axis(let isVertical, let isLeading):
        let size = isVertical ? CGSize(width: isLeading ? edges.leading : edges.trailing, height: plot.height) : CGSize(width: plot.width, height: isLeading ? edges.top : edges.bottom)
        view.place(at: isVertical ? CGPoint(x: isLeading ? plot.minX - size.width : plot.maxX, y: plot.minY) : CGPoint(x: plot.minX, y: isLeading ? plot.minY - size.height : plot.maxY), anchor: .topLeading, proposal: .init(size))
      case .plot: view.place(at: plot.origin, anchor: .topLeading, proposal: .init(plot.size))
      case .title(let isTop, let inPlot, let part, _):
        let size = view.sizeThatFits(.unspecified), space = inPlot ? plot : bounds
        view.place(at: CGPoint(x: space.minX + (space.width - size.width) * part, y: isTop ? bounds.minY : bounds.maxY - size.height), anchor: .topLeading, proposal: .init(size))
      case .label(let value, let isVertical, let isLeading, let anchor, let spacing, let startsAtLine, let isInside, let fit):
        var size = view.sizeThatFits(.unspecified)
        if isInside {
          let middle = y.position(value, in: plot.height) ?? 0, top = middle - (y.band(in: plot.height) ?? 0) / 2 - y.inset
          view.place(at: CGPoint(x: plot.minX + 4, y: plot.minY + top + 4), anchor: .topLeading, proposal: .init(size))
          continue
        }
        if isVertical {
          let at = plot.minY + (y.position(value, in: plot.height) ?? 0)
          let top = at - size.height * (anchor?.y ?? 0.5)
          view.place(at: CGPoint(x: isLeading ? plot.minX - (spacing ?? 4) - size.width : plot.maxX + (spacing ?? 4), y: top), anchor: .topLeading, proposal: .init(size))
        } else {
          let at = plot.minX + (x.position(value, in: plot.width) ?? 0)
          if fit != .drop {
            if let band = x.band(in: plot.width) {
              var limit = CGFloat.infinity
              if fit == .shorten { limit = band - 1.5 }
              if case .shortenAtNeighbors(let andEdges) = fit {
                if andEdges { limit = max(2 * min(at - plot.minX, bounds.maxX - at), 0) }
                for case (let other, .label(let name, false, isLeading, _, _, _, _, _)) in subviews.map({ ($0, $0[SlotKey.self]) }) where name != value {
                  let distance = abs(plot.minX + (x.position(name, in: plot.width) ?? 0) - at)
                  if (size.width + other.sizeThatFits(.unspecified).width) / 2 > distance { limit = min(limit, band) }
                }
              }
              if size.width > limit { size = CGSize(width: limit, height: view.sizeThatFits(.init(width: limit, height: nil)).height) }
            }
            if fit == .keep { view.place(at: CGPoint(x: at, y: isLeading ? plot.minY - (spacing ?? 4) - size.height : plot.maxY + (spacing ?? 4)), anchor: .top, proposal: .unspecified); continue }
            view.place(at: CGPoint(x: at - size.width / 2, y: isLeading ? plot.minY - (spacing ?? 4) - size.height : plot.maxY + (spacing ?? 4)), anchor: .topLeading, proposal: .init(size))
            continue
          }
          let left = anchor.map { at - size.width * $0.x } ?? (startsAtLine ? at + 4 : at - size.width / 2)
          // A label without room is left out.
          let isShown = left >= (ends[isLeading] ?? -.infinity) && (anchor != nil || left + size.width <= plot.maxX + 1)
          if isShown { ends[isLeading] = left + size.width + 2 }
          view.place(at: CGPoint(x: isShown ? left : -10000, y: isLeading ? plot.minY - (spacing ?? 4) - size.height : plot.maxY + (spacing ?? 4)), anchor: .topLeading, proposal: .init(size))
        }
      }
    }
  }
}
/// Swaps width and height, for a title that is turned by 90 degrees.
private struct TurnedLayout: Layout {
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { let size = subviews.first?.sizeThatFits(.unspecified) ?? .zero; return CGSize(width: size.height, height: size.width) }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) { subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: .unspecified) }
}
private struct FlowLayout: Layout {
  let spacing: CGFloat, lineSpacing: CGFloat
  private func places(_ width: CGFloat, _ subviews: Subviews) -> ([CGPoint], CGSize) {
    var places: [CGPoint] = [], x: CGFloat = 0, y: CGFloat = 0, line: CGFloat = 0, widest: CGFloat = 0
    for view in subviews {
      let size = view.sizeThatFits(.unspecified)
      if x > 0, x + size.width > width { x = 0; y += line + lineSpacing; line = 0 }
      places.append(CGPoint(x: x, y: y))
      x += size.width + spacing; line = max(line, size.height); widest = max(widest, x - spacing)
    }
    return (places, CGSize(width: widest, height: y + line))
  }
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { places(proposal.width ?? .infinity, subviews).1 }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    for (view, place) in zip(subviews, places(bounds.width, subviews).0) { view.place(at: CGPoint(x: bounds.minX + place.x, y: bounds.minY + place.y), anchor: .topLeading, proposal: .unspecified) }
  }
}
/// Leaves a chart without such a behavior alone, since one of the app's own changes how far a flick carries.
private struct EndsAtTargets: ViewModifier {
  let behavior: (any ChartScrollTargetBehavior)?, model: ChartModel
  func body(content: Content) -> some View { if let behavior { content.scrollTargetBehavior(ScrollEnd(behavior: behavior, model: model)) } else { content } }
}
/// A plot longer than the screen, whose other axis stays in place.
private struct ScrollingPlot<Plot: View, AxisLabels: View>: View {
  let part: Double, model: ChartModel, isVertical: Bool
  @ViewBuilder let plot: () -> Plot
  @ViewBuilder let axis: () -> AxisLabels
  @State private var position = ScrollPosition()
  @State private var hasStarted = false
  private var start: Binding<_ChartValue?>? { isVertical ? model.options.scrollY : model.options.scrollX }
  private var scale: Scale { isVertical ? model.y : model.x }
  /// From the upper edge to where the position is counted from: numbers grow upwards, from the lower edge.
  private func shift(_ size: CGSize) -> CGFloat { isVertical && !model.y.isNames ? size.height : 0 }
  var body: some View {
    let layout = isVertical ? AnyLayout(VStackLayout(spacing: 0)) : AnyLayout(HStackLayout(spacing: 0))
    layout {
      GeometryReader { space in
        let size = space.size, length = (isVertical ? size.height : size.width) / part, start = start, isVertical = isVertical
        ScrollView(isVertical ? .vertical : .horizontal) { plot().frame(width: isVertical ? size.width : length, height: isVertical ? length : size.height) }
          .scrollIndicators(.hidden)
          .scrollPosition($position)
          .modifier(EndsAtTargets(behavior: model.options.scrollTarget, model: model))
          .onScrollGeometryChange(for: CGFloat.self) { isVertical ? $0.contentOffset.y : $0.contentOffset.x } action: { _, new in if hasStarted, let start { start.wrappedValue = scale.value(at: new + shift(size), in: length) } }
          .onAppear {
            guard !hasStarted, size.width > 0 else { return }
            if let value = start?.wrappedValue, let place = scale.position(value, in: length) {
              if isVertical { position.scrollTo(y: max(place - shift(size), 0)) } else { position.scrollTo(x: place) }
            }
            hasStarted = true
          }
      }
      axis().fixedSize(horizontal: !isVertical, vertical: isVertical)
    }
  }
}

// MARK: - Marks

private struct PlotView: View {
  let model: ChartModel, xParts: [AxisPart], yParts: [AxisPart]
  @Environment(\.self) private var environment
  var body: some View { GeometryReader { space in content(space.size) } }

  /// One thing to draw, in a frame of its own.
  private struct Item: Identifiable { let id: AnyHashable, zIndex: Double, rect: CGRect, mark: _ChartMark, view: AnyView }

  private func content(_ size: CGSize) -> some View {
    let items = items(size, environment)
    return ZStack(alignment: .topLeading) {
      ForEach(xParts) { line($0, model.x, size) }
      ForEach(yParts) { line($0, model.y, size) }
      ForEach(items) { item in
        item.view.frame(width: item.rect.width, height: item.rect.height).offset(x: item.rect.minX + item.mark.offset.width, y: item.rect.minY + item.mark.offset.height).zIndex(item.zIndex)
      }
      ForEach(ChartSummary.all(model, in: size)) { part in
        Color.clear.frame(width: part.rect.width, height: part.rect.height).allowsHitTesting(false).accessibilityElement().accessibilityLabel(part.label).accessibilityValue(part.value).offset(x: part.rect.minX, y: part.rect.minY)
      }
      ForEach(notes(size)) { $0.view.zIndex(1000) }
    }
    .frame(width: size.width, height: size.height, alignment: .topLeading)
  }
  @ViewBuilder private func line(_ part: AxisPart, _ scale: Scale, _ size: CGSize) -> some View {
    let isLine = { if case .line = part.element.kind { true } else { false } }(), own: CGFloat? = { if case .tick(let length) = part.element.kind { length } else { nil } }()
    let length = own ?? (scale.isVertical ? 4 : ChartModel.labelRoom), full = scale.isVertical ? size.height : size.width
    // Names have their lines at the borders between them. The last name also draws the one at the end.
    let borders = scale.borders(in: full), index = scale.isNames ? Int((scale.part(part.value) ?? 0) * Double(max(borders.count - 1, 1))) : 0
    let places = scale.isNames ? (index == borders.count - 2 ? Array(borders.suffix(2)) : borders.indices.contains(index) ? [borders[index]] : []) : scale.position(part.center, in: full).map { [$0] } ?? []
    if !part.isLabel, !places.isEmpty {
      // Upright lines are dashed, and go on below the plot without a break.
      let stroke = part.element.stroke ?? StrokeStyle(lineWidth: 0.5, dash: scale.isVertical || own != nil ? [] : [2, 2], dashPhase: isLine || scale.isVertical ? 0 : size.height.truncatingRemainder(dividingBy: 4)), style = part.element.style ?? AnyShapeStyle(.tertiary)
      Path { path in
        for at in places {
        if scale.isVertical {
          let x: (CGFloat, CGFloat) = isLine ? (0, size.width) : part.isLeading ? (-length, 0) : (size.width, size.width + length)
          path.move(to: CGPoint(x: x.0, y: at)); path.addLine(to: CGPoint(x: x.1, y: at))
        } else {
          let y: (CGFloat, CGFloat) = isLine ? (0, size.height) : part.isLeading ? (-length, 0) : (size.height, size.height + length)
          path.move(to: CGPoint(x: at, y: y.0)); path.addLine(to: CGPoint(x: at, y: y.1))
        }
        }
      }
      .stroke(style, style: stroke).offset(part.element.offset).accessibilityHidden(true)
    }
  }

  private func described(_ mark: _ChartMark, _ view: some View) -> AnyView {
    if ChartSummary.covers(mark) { return AnyView(view.accessibilityHidden(true)) }
    // With one axis only, the name of the color comes first.
    let label = mark.label ?? (mark.y == nil ? nil : mark.x.map { AxisText.text($0.value, $0.unit) }) ?? mark.styleBy.map { AxisText.text($0.value, nil) } ?? Text(verbatim: "")
    let value = mark.value ?? (mark.y ?? mark.x).map { AxisText.text($0.value, $0.unit) } ?? Text(verbatim: "")
    let base = view.accessibilityElement().accessibilityLabel(label).accessibilityValue(value).accessibilityHidden(mark.isHidden)
    return mark.identifier.map { AnyView(base.accessibilityIdentifier($0)) } ?? AnyView(base)
  }
  private func effects(_ mark: _ChartMark, _ size: CGSize, _ rect: CGRect, _ view: some View) -> AnyView {
    var result = AnyView(view)
    for marks in mark.masks {
      // The mask has the scales of the whole chart.
      var model = model
      model.marks = ChartModel(marks, model.options).marks
      let plot = PlotView(model: model, xParts: [], yParts: []), items = plot.items(size), notes = plot.notes(size)
      result = AnyView(result.mask(alignment: .topLeading) {
        ZStack(alignment: .topLeading) { ForEach(items) { item in item.view.frame(width: item.rect.width, height: item.rect.height).offset(x: item.rect.minX - rect.minX, y: item.rect.minY - rect.minY) }; ForEach(notes) { $0.view.offset(x: -rect.minX, y: -rect.minY) } }.frame(width: rect.width, height: rect.height, alignment: .topLeading)
      })
    }
    if let clip = mark.clip { result = AnyView(result.clipShape(PathShape(make: clip))) }
    if mark.blur > 0 { result = AnyView(result.blur(radius: mark.blur)) }
    if let shadow = mark.shadow { result = AnyView(result.shadow(color: shadow.0, radius: shadow.1, x: shadow.2, y: shadow.3)) }
    return AnyView(result.opacity(mark.opacity))
  }

  /// Bars are round only at the end where their value is, and only if no other bar goes on from there.
  private static func corners(_ placed: ChartModel.Placed, _ rect: CGRect, isReversed: Bool) -> RectangleCornerRadii {
    let own = placed.mark.corners ?? .init(topLeading: 2, bottomLeading: 2, bottomTrailing: 2, topTrailing: 2)
    if placed.mark.xEnd != nil || placed.mark.yEnd != nil { return own }
    guard placed.isLast else { return .init() }
    if placed.isHorizontal { return isReversed ? .init(topLeading: own.topLeading, bottomLeading: own.bottomLeading) : .init(bottomTrailing: own.bottomTrailing, topTrailing: own.topTrailing) }
    return isReversed ? .init(bottomLeading: own.bottomLeading, bottomTrailing: own.bottomTrailing) : .init(topLeading: own.topLeading, topTrailing: own.topTrailing)
  }

  private struct SeriesKey: Hashable { let isArea: Bool, names: [_ChartValue?] }
  /// Runs of many plain marks in plain colors are drawn by one view.
  private func dots(_ size: CGSize, _ environment: EnvironmentValues) -> [Int: (Item, end: Int)] {
    let least = 100, marks = model.marks
    guard marks.count >= least else { return [:] }
    var result: [Int: (Item, end: Int)] = [:], known: [Color: Bool] = [:], start = 0
    let styles = marks.map { $0.mark.isPlain ? model.color(of: $0.mark, environment) : nil }
    while start < marks.count {
      guard styles[start] != nil else { start += 1; continue }
      let zIndex = marks[start].mark.zIndex
      var end = start + 1
      while end < marks.count, marks[end].mark.zIndex == zIndex, styles[end] != nil { end += 1 }
      if end - start >= least {
        var list = DotList.zero, looks: [DotsView.Look] = [], colors: [Color] = [], solid: [Bool] = []
        for index in start..<end {
          let placed = marks[index], mark = placed.mark, color = styles[index]!
          if mark.kind == .point {
            guard let middle = model.point(placed, in: size) else { continue }
            let radius = (model.symbolArea(of: mark) / .pi).squareRoot()
            list.places.append([middle.x + mark.offset.width, middle.y + mark.offset.height, radius, radius]); looks.append(.dot)
          } else {
            guard let rect = model.rect(placed, in: size) else { continue }
            list.places.append([rect.midX + mark.offset.width, rect.midY + mark.offset.height, rect.width / 2, rect.height / 2]); looks.append(Self.radii(placed, rect).map { .rounded($0, mark.corners == nil ? .circular : .continuous) } ?? .box)
          }
          if known[color] == nil { known[color] = color.resolve(in: environment).opacity == 1 }
          list.ids.append(mark.id); colors.append(mark.opacity == 1 ? color : color.opacity(mark.opacity)); solid.append(known[color]! && mark.opacity == 1)
        }
        let view = AnyView(DotsView(list, looks: looks, colors: colors, solid: solid).accessibilityHidden(true))
        var plain = marks[start].mark
        plain.offset = .zero
        result[start] = (Item(id: AnyHashable([AnyHashable("dots"), AnyHashable(result.count)]), zIndex: zIndex, rect: CGRect(origin: .zero, size: size), mark: plain, view: view), end)
      }
      start = end
    }
    return result
  }
  /// The corners of a bar or rectangle, unless they are square.
  private static func radii(_ placed: ChartModel.Placed, _ rect: CGRect) -> RectangleCornerRadii? {
    let radii = placed.mark.kind == .bar ? corners(placed, rect, isReversed: (placed.isHorizontal ? placed.x : placed.y).map { ($0.1.number ?? 0) < ($0.0.number ?? 0) } ?? false) : placed.mark.corners ?? .init()
    return radii == .init() ? nil : radii
  }
  private func items(_ size: CGSize, _ environment: EnvironmentValues? = nil) -> [Item] {
    let dots = environment.map { self.dots(size, $0) } ?? [:]
    var isDrawnTo = 0
    var result: [Item] = [], series: [SeriesKey: [ChartModel.Placed]] = [:]
    for placed in model.marks where placed.mark.kind == .line || placed.mark.kind == .area {
      let mark = placed.mark, key = SeriesKey(isArea: mark.kind == .area, names: [mark.series?.value, mark.styleBy?.value, mark.symbolBy?.value, mark.strokeBy?.value])
      series[key, default: []].append(placed)
    }
    var done = Set<SeriesKey>()
    for (index, placed) in model.marks.enumerated() where index >= isDrawnTo {
      if let (item, end) = dots[index] { result.append(item); isDrawnTo = end; continue }
      let mark = placed.mark
      switch mark.kind {
      case .line, .area:
        let key = SeriesKey(isArea: mark.kind == .area, names: [mark.series?.value, mark.styleBy?.value, mark.symbolBy?.value, mark.strokeBy?.value])
        if done.insert(key).inserted, let members = series[key] { result += self.series(members, key, size) }
      case .sector:
        let shape = SectorShape(start: placed.turn.0, end: placed.turn.1, inner: mark.innerRadius, outer: mark.outerRadius, inset: mark.angularInset, corner: mark.corners?.topLeading ?? 0)
        let view = shape.fill(model.style(of: mark)).accessibilityHidden(true), box = shape.path(in: CGRect(origin: .zero, size: size)).boundingRect
        let spoken = described(mark, Color.clear.frame(width: box.width, height: box.height).allowsHitTesting(false)).offset(x: box.minX, y: box.minY)
        result.append(.init(id: mark.id, zIndex: mark.zIndex, rect: CGRect(origin: .zero, size: size), mark: mark, view: effects(mark, size, .zero, view.contentShape(shape).overlay(alignment: .topLeading) { spoken })))
      case .bar, .rectangle:
        guard let rect = model.rect(placed, in: size) else { continue }
        let shape = UnevenRoundedRectangle(cornerRadii: Self.radii(placed, rect) ?? .init(), style: mark.corners == nil ? .circular : .continuous)
        result.append(.init(id: mark.id, zIndex: mark.zIndex, rect: rect, mark: mark, view: effects(mark, size, rect, described(mark, shape.fill(model.style(of: mark))))))
      case .rule:
        guard let rect = model.rect(placed, in: size) else { continue }
        let isUpright = rect.width < 0.01, stroke = model.stroke(of: mark, width: 1)
        result.append(.init(id: mark.id, zIndex: mark.zIndex, rect: rect, mark: mark, view: effects(mark, size, rect, described(mark, RuleShape(isUpright: isUpright).stroke(model.style(of: mark), style: stroke)))))
      case .point:
        if let item = symbol(placed, size, id: mark.id, isPoint: true) { result.append(item) }
      }
    }
    return result
  }
  private func symbol(_ placed: ChartModel.Placed, _ size: CGSize, id: AnyHashable, isPoint: Bool) -> Item? {
    guard let rect = model.rect(placed, in: size) else { return nil }
    let mark = placed.mark, view: AnyView
    switch model.symbol(of: mark) ?? .shape(AnyShape(Circle()), inside: AnyShape(Circle())) {
    case .shape(let shape, _): view = AnyView(shape.fill(model.style(of: mark)))
    case .view(let own): view = AnyView(own.fixedSize())
    }
    return .init(id: id, zIndex: mark.zIndex, rect: rect, mark: mark, view: effects(mark, size, rect, isPoint ? described(mark, view) : AnyView(view.accessibilityHidden(true))))
  }
  private func series(_ members: [ChartModel.Placed], _ key: SeriesKey, _ size: CGSize) -> [Item] {
    let found = members.compactMap { placed in model.point(placed, in: size).map { (placed, $0) } }
    guard let first = found.first?.0.mark else { return [] }
    let points = found.map(\.1), base: [CGPoint] = !key.isArea ? [] : found.map { placed, point in
      if placed.mark.xEnd != nil { return CGPoint(x: placed.x.flatMap { model.x.position($0.0, in: size.width) } ?? 0, y: point.y) }
      return CGPoint(x: point.x, y: placed.y.flatMap { model.y.position($0.0, in: size.height) } ?? size.height)
    }
    let all = points + base, minX = all.map(\.x).min()!, minY = all.map(\.y).min()!
    let rect = CGRect(x: minX, y: minY, width: all.map(\.x).max()! - minX, height: all.map(\.y).max()! - minY)
    func local(_ points: [CGPoint]) -> [CGPoint] { points.map { CGPoint(x: $0.x - minX, y: $0.y - minY) } }
    let shape = SeriesShape(points: local(points), base: local(base), method: first.interpolation), style = model.style(of: first)
    // The line stops at symbols. Those that a scale picks are rings, and the app's own follow on top.
    let rings = key.isArea ? [] : found.compactMap { placed, point -> (CGPoint, _ChartMark, inside: AnyShape, isOwn: Bool)? in
      guard case .shape(_, let inside)? = model.symbol(of: placed.mark), model.symbolArea(of: placed.mark) > 0 else { return nil }
      return (point, placed.mark, inside, placed.mark.symbol != nil)
    }
    let line = shape.stroke(style, style: model.stroke(of: first, width: 2))
    let view: AnyView = key.isArea ? AnyView(shape.fill(style)) : rings.isEmpty ? AnyView(line) : AnyView(ZStack(alignment: .topLeading) {
      line
      ForEach(Array(rings.enumerated()), id: \.offset) { _, ring in
        let side = 2 * (model.symbolArea(of: ring.1) / .pi).squareRoot(), symbol = ring.inside
        symbol.fill(.black).frame(width: side, height: side).offset(x: ring.0.x - minX - side / 2, y: ring.0.y - minY - side / 2).blendMode(.destinationOut)
        if !ring.isOwn { symbol.stroke(style, lineWidth: 2).frame(width: side - 2, height: side - 2).offset(x: ring.0.x - minX - side / 2 + 1, y: ring.0.y - minY - side / 2 + 1) }
      }
    }.compositingGroup())
    let name = first.label ?? (first.series ?? first.styleBy).map { AxisText.text($0.value, nil) } ?? first.y?.label ?? Text(verbatim: "")
    var items = [Item(id: AnyHashable(key), zIndex: first.zIndex, rect: rect, mark: first, view: effects(first, size, rect, view.accessibilityHidden(true)))]
    if !key.isArea { for (placed, _) in found where placed.mark.symbol != nil { if let item = symbol(placed, size, id: AnyHashable([AnyHashable("symbol"), placed.mark.id]), isPoint: false) { items.append(item) } } }
    return items
  }

  // MARK: Notes

  private struct NoteItem: Identifiable { let id: AnyHashable, view: AnyView }
  private func notes(_ size: CGSize) -> [NoteItem] {
    model.marks.flatMap { placed -> [NoteItem] in
      guard !placed.mark.notes.isEmpty, var rect = model.rect(placed, in: size) else { return [] }
      if placed.mark.kind == .sector {
        // The middle of the slice
        let (inner, outer) = SectorShape.radii(CGRect(origin: .zero, size: size), placed.mark.innerRadius, placed.mark.outerRadius), angle = (placed.turn.0 + placed.turn.1) * .pi - .pi / 2, far = inner > 0 ? (inner + outer) / 2 : outer * 0.6
        rect = CGRect(x: size.width / 2 + cos(angle) * far, y: size.height / 2 + sin(angle) * far, width: 0, height: 0)
      }
      if placed.mark.kind == .line, model.symbol(of: placed.mark) == nil { rect = CGRect(x: rect.midX, y: rect.midY, width: 0, height: 0) }
      rect = rect.offsetBy(dx: placed.mark.offset.width, dy: placed.mark.offset.height)
      return placed.mark.notes.enumerated().map { index, note in
        var position = note.position
        if position == .automatic {
          if placed.mark.kind == .sector { position = .overlay } else if placed.mark.kind == .bar, placed.isHorizontal { position = .trailing } else { position = .top }
        }
        let view = NoteLayout(target: rect, position: position, alignment: note.alignment, spacing: note.spacing, overflow: note.overflow) { note.make(AnnotationContext(targetSize: rect.size)) }.frame(width: size.width, height: size.height)
        return NoteItem(id: AnyHashable([AnyHashable(index), placed.mark.id]), view: AnyView(view.accessibilityHidden(true)))
      }
    }
  }
}
private struct PathShape: Shape {
  let make: @Sendable (CGRect) -> Path
  init(make: @escaping (CGRect) -> Path) { nonisolated(unsafe) let make = make; self.make = { make($0) } }
  nonisolated func path(in rect: CGRect) -> Path { make(rect) }
}
private struct RuleShape: Shape {
  let isUpright: Bool
  nonisolated func path(in rect: CGRect) -> Path { Path { path in path.move(to: rect.origin); path.addLine(to: isUpright ? CGPoint(x: rect.minX, y: rect.maxY) : CGPoint(x: rect.maxX, y: rect.minY)) } }
}
/// Puts a note next to the mark it is about.
private struct NoteLayout: Layout {
  let target: CGRect, position: AnnotationPosition, alignment: Alignment, spacing: CGFloat, overflow: AnnotationOverflowResolution
  func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions() }
  func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
    guard let view = subviews.first else { return }
    let isInside = position == .overlay, offer: ProposedViewSize = isInside && target.width > 0 ? .init(target.size) : .unspecified, size = view.sizeThatFits(offer)
    func along(_ low: CGFloat, _ length: CGFloat, _ own: CGFloat, _ part: CGFloat) -> CGFloat { low + (length - own) * part }
    let h: CGFloat = alignment.horizontal == .leading ? 0 : alignment.horizontal == .trailing ? 1 : 0.5, v: CGFloat = alignment.vertical == .top ? 0 : alignment.vertical == .bottom ? 1 : 0.5
    var x = along(target.minX, target.width, size.width, h), y = along(target.minY, target.height, size.height, v)
    switch position {
    case .top: y = target.minY - spacing - size.height
    case .bottom: y = target.maxY + spacing
    case .leading: x = target.minX - spacing - size.width
    case .trailing: x = target.maxX + spacing
    case .topLeading: (x, y) = (target.minX, target.minY - spacing - size.height)
    case .topTrailing: (x, y) = (target.maxX - size.width, target.minY - spacing - size.height)
    case .bottomLeading: (x, y) = (target.minX, target.maxY + spacing)
    case .bottomTrailing: (x, y) = (target.maxX - size.width, target.maxY + spacing)
    default: break
    }
    if overflow.x.fits { x = min(max(x, 0), max(bounds.width - size.width, 0)) }
    if overflow.y.fits { y = min(max(y, 0), max(bounds.height - size.height, 0)) }
    view.place(at: CGPoint(x: bounds.minX + x, y: bounds.minY + y), anchor: .topLeading, proposal: offer)
  }
}
