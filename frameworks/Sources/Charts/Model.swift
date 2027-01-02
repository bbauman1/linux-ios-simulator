import Foundation
@_spi(Host) import SwiftUI

/// The marks of a chart with their stacks added up, and the scales they are drawn with.
struct ChartModel {
  struct Placed {
    /// Marks are large, and places are copied a lot, so they share them.
    private final class Shared { let mark: _ChartMark; init(_ mark: _ChartMark) { self.mark = mark } }
    private let shared: Shared
    var mark: _ChartMark { _read { yield shared.mark } }
    /// The two ends along each axis. Without an end, the mark goes over the whole plot.
    var x: (_ChartValue, _ChartValue)?, y: (_ChartValue, _ChartValue)?
    /// Whether it is the length of a bar that lies.
    var isHorizontal = false
    /// From 0 to 1 around a pie.
    var turn = (0.0, 0.0)
    /// Whether nothing is stacked on its end, which is then round.
    var isLast = true
    init(mark: _ChartMark) { shared = Shared(mark) }
  }
  var marks: [Placed] = [] { didSet { gaps = Gaps() } }
  var x: Scale, y: Scale, hasPlane: Bool
  /// Gaps that were already looked for, because every bar asks for them.
  private final class Gaps { var known: [[CGFloat]: CGFloat?] = [:] }
  private var gaps = Gaps()
  /// Whether any mark has a value along the axis.
  let hasX: Bool, hasY: Bool
  let styleNames: [_ChartValue], symbolNames: [_ChartValue], strokeNames: [_ChartValue], placeNames: [_ChartValue], sizeNames: [_ChartValue], options: ChartOptions
  private let styleRange: ClosedRange<Double>?, sizeRange: ClosedRange<Double>?

  init(_ source: [_ChartMark], _ options: ChartOptions) {
    self.options = options
    func names(_ key: (_ChartMark) -> _ChartDatum?) -> [_ChartValue] { var seen = Set<_ChartValue>(); return source.compactMap { key($0)?.value }.filter { seen.insert($0).inserted } }
    let found = names(\.styleBy)
    // The app's own order comes first.
    styleNames = options.style.names.filter { found.contains($0) || options.style.showsAll } + found.filter { !options.style.names.contains($0) }
    /// The app's own order comes first.
    func sorted(_ found: [_ChartValue], _ own: [_ChartValue]) -> [_ChartValue] { own.filter(found.contains) + found.filter { !own.contains($0) } }
    (symbolNames, strokeNames, placeNames) = (sorted(names(\.symbolBy), options.symbols.names), sorted(names(\.strokeBy), options.strokes.names), names { $0.place?.by })
    func range(_ values: [_ChartValue]) -> ClosedRange<Double>? { let n = values.compactMap(\.number); return n.count == values.count && !n.isEmpty ? n.min()!...n.max()! : nil }
    styleRange = options.style.bounds ?? range(found)
    sizeNames = sorted(names(\.sizeBy), options.sizes.names)
    sizeRange = options.sizes.bounds ?? range(sizeNames)

    struct Pile: Hashable { let isHorizontal: Bool, kind: _ChartMark.Kind, at: _ChartValue?, place: _ChartValue? }
    var totals: [Pile: (Double, Double)] = [:], sums: [Pile: Double] = [:]
    func isLying(_ mark: _ChartMark) -> Bool {
      guard mark.kind == .bar, let x = mark.x, x.end == nil, case .number = x.value else { return false }
      guard let y = mark.y else { return true }
      if mark.yEnd != nil { return false }
      if mark.xEnd != nil || y.end != nil { return true }
      if case .number = y.value { return false }
      return true
    }
    func pile(_ mark: _ChartMark) -> (Pile, Double)? {
      guard let method = mark.stacking, method != .unstacked, mark.xEnd == nil, mark.yEnd == nil else { return nil }
      let lies = isLying(mark), value = lies ? mark.x : mark.y
      guard let value, value.end == nil, case .number(let n) = value.value else { return nil }
      return (Pile(isHorizontal: lies, kind: mark.kind, at: (lies ? mark.y : mark.x)?.value, place: mark.place?.by.value), n)
    }
    for mark in source { if let (pile, n) = pile(mark) { sums[pile, default: 0] += abs(n) } }
    let circle = source.filter { $0.kind == .sector }.compactMap { $0.y?.value.number }.reduce(0, +)
    var turned = 0.0
    var ends: [(index: Int, pile: Pile, isUp: Bool)] = []
    for mark in source {
      var placed = Placed(mark: mark)
      func span(_ a: _ChartDatum?, _ b: _ChartDatum?) -> (_ChartValue, _ChartValue)? { a.map { ($0.value, b.map { $0.end ?? $0.value } ?? $0.end ?? $0.value) } }
      (placed.x, placed.y) = (span(mark.x, mark.xEnd), span(mark.y, mark.yEnd))
      placed.isHorizontal = isLying(mark)
      if mark.kind == .sector {
        let part = circle > 0 ? (mark.y?.value.number ?? 0) / circle : 0
        placed.turn = (turned, turned + part)
        turned += part
      } else if let (pile, n) = pile(mark) {
        var (up, down) = totals[pile] ?? (0, 0)
        let sum = sums[pile] ?? 0, isNormal = mark.stacking == .normalized, part = isNormal && sum > 0 ? n / sum : n
        var span = part >= 0 ? (up, up + part) : (down, down + part)
        ends.append((marks.count, pile, part >= 0))
        if part >= 0 { up += part } else { down += part }
        totals[pile] = (up, down)
        if mark.stacking == .center { span = (span.0 - sum / 2, span.1 - sum / 2) }
        if placed.isHorizontal { placed.x = (.number(span.0), .number(span.1)) } else { placed.y = (.number(span.0), .number(span.1)) }
      } else if mark.kind == .bar || mark.kind == .area, mark.xEnd == nil, mark.yEnd == nil {
        if placed.isHorizontal { if let end = placed.x?.1 { placed.x = (.number(0), end) } } else if let y = mark.y, y.end == nil, case .number = y.value { placed.y = (.number(0), y.value) }
      }
      marks.append(placed)
    }
    var finished = Set<[AnyHashable]>()
    for end in ends.reversed() { marks[end.index].isLast = finished.insert([end.pile, end.isUp]).inserted }
    let flat = marks.filter { $0.mark.kind != .sector }
    hasPlane = !flat.isEmpty
    func data(_ ends: (Placed) -> (_ChartValue, _ChartValue)?, _ own: (_ChartMark) -> _ChartDatum?) -> [_ChartDatum] {
      flat.compactMap { placed in ends(placed).map { _ChartDatum(value: $0.0, end: $0.1 == $0.0 ? nil : $0.1, unit: own(placed.mark)?.unit) } }
    }
    func bands(_ key: (_ChartMark) -> _ChartDatum?) -> Bool { source.contains { ($0.kind == .bar || $0.kind == .rectangle) && key($0)?.unit != nil } }
    // A chart whose marks only show through a mask has the scales of the mask.
    let inner = source.flatMap { $0.masks.flatMap { $0 } }, hidden = inner.isEmpty ? nil : ChartModel(inner, options)
    let xData = data(\.x, \.x), yData = data(\.y, \.y)
    hasX = !xData.isEmpty || hidden?.hasX == true
    hasY = !yData.isEmpty || hidden?.hasY == true
    x = Scale(xData, options.x, axis: options.xAxis, isVertical: false, startsAtZero: true, hasBands: bands(\.x))
    y = Scale(yData, options.y, axis: options.yAxis, isVertical: true, startsAtZero: true, hasBands: bands(\.y))
    if xData.isEmpty, let hidden { x = hidden.x }
    if yData.isEmpty, let hidden { y = hidden.y }
    // Names beside lying bars stand above them, inside the plot, unless the app wants them elsewhere.
    if y.isNames {
      switch options.yAxis {
      case .hidden: break
      case .automatic: y.inset = Self.labelRoom
      case .sets(let sets): if sets.contains(where: { $0.position == .automatic }) { y.inset = Self.labelRoom }
      }
    }
  }

  /// The height of an axis label with the gap before it.
  static let labelRoom: CGFloat = 4 + 13.33
  /// The colors that numbers get: from pale in the light and nearly black in the dark, to blue.
  static func ramp(_ scheme: ColorScheme) -> [Color] { [scheme == .dark ? Color(red: 8 / 255, green: 14 / 255, blue: 33 / 255) : Color(red: 210 / 255, green: 231 / 255, blue: 1), .blue] }
  struct RampStyle: ShapeStyle {
    let part: Double
    func resolve(in environment: EnvironmentValues) -> Color { let colors = ChartModel.ramp(environment.colorScheme); return colors[0].mix(with: colors[1], by: part) }
  }
  static let palette: [Color] = [.blue, .green, .orange, .purple, .red, .cyan, .yellow]
  func style(for value: _ChartValue) -> AnyShapeStyle {
    if let own = options.style.styles[value] ?? options.style.make?(value) { return own }
    if let range = styleRange, options.style.names.isEmpty, let n = value.number {
      let part = (options.style.type ?? .linear).part(n, range)
      guard let colors = options.style.gradient else { return AnyShapeStyle(RampStyle(part: part)) }
      guard colors.count > 1 else { return AnyShapeStyle(colors.first ?? .blue) }
      let at = part * Double(colors.count - 1), index = min(Int(at), colors.count - 2)
      return AnyShapeStyle(colors[index].mix(with: colors[index + 1], by: at - Double(index)))
    }
    let index = styleNames.firstIndex(of: value) ?? 0
    // Names get evenly spaced colors of a gradient.
    if let colors = options.style.gradient, options.style.range.isEmpty, let first = colors.first {
      guard colors.count > 1, styleNames.count > 1 else { return AnyShapeStyle(first) }
      let at = Double(index) / Double(styleNames.count - 1) * Double(colors.count - 1), start = min(Int(at), colors.count - 2)
      return AnyShapeStyle(colors[start].mix(with: colors[start + 1], by: at - Double(start)))
    }
    if !options.style.range.isEmpty { return options.style.range[index % options.style.range.count] }
    return AnyShapeStyle(Self.palette[index % Self.palette.count])
  }
  func style(of mark: _ChartMark) -> AnyShapeStyle { mark.style ?? mark.styleBy.map { style(for: $0.value) } ?? AnyShapeStyle(Color.blue) }
  /// The color of a mark that has only one, also where it goes by a number.
  func color(of mark: _ChartMark, _ environment: EnvironmentValues) -> Color? {
    if let color = style(of: mark)._color { return color }
    guard mark.style == nil, let by = mark.styleBy, options.style.styles[by.value] == nil, options.style.make == nil, options.style.gradient == nil, options.style.names.isEmpty, let range = styleRange, let n = by.value.number else { return nil }
    return RampStyle(part: range.upperBound > range.lowerBound ? (n - range.lowerBound) / (range.upperBound - range.lowerBound) : 1).resolve(in: environment)
  }
  func symbol(for value: _ChartValue) -> AnyShape {
    let index = symbolNames.firstIndex(of: value) ?? 0, range = options.symbols.range
    return options.symbols.shapes[value] ?? options.symbols.make?(value) ?? (range.isEmpty ? AnyShape(BasicChartSymbolShape.all[index % 8]) : range[index % range.count])
  }
  func symbol(of mark: _ChartMark) -> ChartSymbol? { mark.symbol ?? mark.symbolBy.map { .shape(symbol(for: $0.value), inside: symbol(for: $0.value)) } }
  func symbolArea(of mark: _ChartMark) -> CGFloat {
    if let value = mark.sizeBy?.value {
      let sizes = options.sizes, own = sizes.range
      if let size = sizes.make?(value) { return size }
      if let first = own.first, let last = own.last {
        if let n = value.number, let range = sizeRange, sizes.names.isEmpty { return first + (last - first) * (sizes.type ?? .linear).part(n, range) }
        // Names get evenly spaced sizes, or those of a list that has enough of them.
        let index = sizeNames.firstIndex(of: value) ?? 0
        return own.count >= sizeNames.count ? own[index] : first + (last - first) * CGFloat(index) / CGFloat(max(sizeNames.count - 1, 1))
      }
    }
    return mark.symbolSize ?? 50
  }
  func stroke(of mark: _ChartMark, width: CGFloat) -> StrokeStyle {
    if let stroke = mark.stroke { return stroke }
    let own = options.strokes
    if let by = mark.strokeBy?.value, let index = strokeNames.firstIndex(of: by), let style = own.styles[by] ?? own.make?(by) ?? (own.range.isEmpty ? nil : own.range[index % own.range.count]) { return style }
    let dashes: [[CGFloat]] = [[], [6, 4], [2, 3], [8, 3, 2, 3]]
    return StrokeStyle(lineWidth: width, lineCap: .butt, lineJoin: .round, dash: mark.strokeBy.flatMap { by in strokeNames.firstIndex(of: by.value).map { dashes[$0 % 4] } } ?? [])
  }

  // MARK: Places

  /// The smallest distance between two different values that are no units, for the width of their bars.
  private func gap(_ scale: Scale, _ ends: (Placed) -> (_ChartValue, _ChartValue)?, in length: CGFloat) -> CGFloat? {
    let key = [scale.isVertical ? 1 : 0, length]
    if let known = gaps.known[key] { return known }
    var places = Set<CGFloat>()
    for index in marks.indices where marks[index].mark.kind == .bar || marks[index].mark.kind == .rectangle {
      if let ends = ends(marks[index]), let place = scale.position(ends.0, in: length) { places.insert(place) }
    }
    let sorted = places.sorted(), gap = zip(sorted, sorted.dropFirst()).map { $1 - $0 }.min()
    gaps.known[key] = gap
    return gap
  }
  /// Where a mark with a thickness lies along the axis across its length.
  private func across(_ placed: Placed, _ scale: Scale, _ ends: (Placed) -> (_ChartValue, _ChartValue)?, _ size: MarkDimension, hasEnd: Bool, in length: CGFloat) -> (CGFloat, CGFloat)? {
    guard let (a, b) = ends(placed), let start = scale.position(a, in: length), let end = scale.position(b, in: length) else { return nil }
    let room: CGFloat, middle = (start + end) / 2
    if hasEnd { return (min(start, end), max(start, end)) }
    if a != b { room = abs(end - start) } else { room = scale.band(in: length) ?? gap(scale, ends, in: length) ?? 24 }
    if let place = placed.mark.place, placeNames.count > 0, let index = placeNames.firstIndex(of: place.by.value) {
      let all = place.span.size(in: room, automatic: room * 0.7), each = all / CGFloat(placeNames.count), thick = size.size(in: each, automatic: each * 0.7)
      let center = middle - all / 2 + each * (CGFloat(index) + 0.5)
      return (center - thick / 2, center + thick / 2)
    }
    let thick = max(size.size(in: room, automatic: room * 0.7), 1)
    return (middle - thick / 2, middle + thick / 2)
  }
  /// The place of a bar or rectangle, and of the others the box around them.
  func rect(_ placed: Placed, in size: CGSize) -> CGRect? {
    let moved = placed.mark.endOffsets
    func box(_ x: (CGFloat, CGFloat), _ y: (CGFloat, CGFloat)) -> CGRect {
      let x = (x.0 + moved.xStart, x.1 + moved.xEnd), y = (y.0 + moved.yStart, y.1 + moved.yEnd)
      return CGRect(x: min(x.0, x.1), y: min(y.0, y.1), width: abs(x.1 - x.0), height: abs(y.1 - y.0))
    }
    func along(_ ends: (_ChartValue, _ChartValue)?, _ scale: Scale, _ length: CGFloat) -> (CGFloat, CGFloat)? {
      guard let ends else { return (0, length) }
      guard let a = scale.position(ends.0, in: length), let b = scale.position(ends.1, in: length) else { return nil }
      return (a, b)
    }
    let mark = placed.mark
    switch mark.kind {
    case .bar:
      if placed.isHorizontal {
        guard let x = along(placed.x, x, size.width), let y = mark.y == nil ? (0, size.height) : across(placed, y, \.y, mark.height, hasEnd: false, in: size.height) else { return nil }
        return box(x, y)
      }
      let isRange = mark.xEnd != nil
      guard let x = mark.x == nil ? (0, size.width) : across(placed, x, \.x, mark.width, hasEnd: isRange, in: size.width), let y = isRange ? across(placed, y, \.y, mark.height, hasEnd: false, in: size.height) : along(placed.y, y, size.height) else { return nil }
      return box(x, y)
    case .rectangle:
      guard let x = mark.x == nil ? (0, size.width) : across(placed, x, \.x, mark.width, hasEnd: mark.xEnd != nil, in: size.width), let y = mark.y == nil ? (0, size.height) : across(placed, y, \.y, mark.height, hasEnd: mark.yEnd != nil, in: size.height) else { return nil }
      return box(x, y)
    case .rule:
      func middle(_ datum: _ChartDatum?, _ end: _ChartDatum?, _ ends: (_ChartValue, _ChartValue)?, _ scale: Scale, _ length: CGFloat) -> (CGFloat, CGFloat)? {
        guard let datum else { return (0, length) }
        return end != nil ? along(ends, scale, length) : scale.position(datum.center, in: length).map { ($0, $0) }
      }
      guard let x = middle(mark.x, mark.xEnd, placed.x, x, size.width), let y = middle(mark.y, mark.yEnd, placed.y, y, size.height) else { return nil }
      return box(x, y)
    case .point, .line, .area:
      guard let point = point(placed, in: size) else { return nil }
      let radius = mark.kind == .area ? 0 : (symbolArea(of: mark) / .pi).squareRoot()
      return CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
    case .sector: return CGRect(origin: .zero, size: size)
    }
  }
  /// The end of a line's or area's stretch, and the middle of a point.
  func point(_ placed: Placed, in size: CGSize) -> CGPoint? {
    let mark = placed.mark
    var center = CGPoint(x: size.width / 2, y: size.height / 2)
    if let datum = mark.x { guard let place = x.position(mark.kind == .area && mark.xEnd != nil ? placed.x!.1 : datum.center, in: size.width) else { return nil }; center.x = place }
    if let ends = placed.y { guard let place = y.position(mark.kind == .area ? ends.1 : mark.y!.center, in: size.height) else { return nil }; center.y = place }
    if let place = mark.place, let index = placeNames.firstIndex(of: place.by.value), let room = x.band(in: size.width) {
      let all = place.span.size(in: room, automatic: room * 0.7)
      center.x += -all / 2 + all / CGFloat(placeNames.count) * (CGFloat(index) + 0.5)
    }
    return center
  }
}
