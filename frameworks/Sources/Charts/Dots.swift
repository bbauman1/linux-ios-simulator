import Foundation
import SwiftUI

/// Many plain dots, bars and rectangles as one view, because a view for each takes long to lay out.
/// The view is what moves, not its shape: shapes only know how to blend lists of the same length.
struct DotsView: View, Animatable {
  /// What a mark looks like, apart from its place.
  enum Look: Equatable { case dot, box, rounded(RectangleCornerRadii, RoundedCornerStyle) }
  var dots: DotList
  let ids: [AnyHashable], looks: [Look], colors: [Color], solid: [Bool]
  nonisolated var animatableData: DotList {
    get { dots }
    set { dots = newValue }
  }
  init(_ list: DotList, looks: [Look], colors: [Color], solid: [Bool]) { (dots, ids, self.looks, self.colors, self.solid) = (list, list.ids, looks, colors, solid) }

  var body: some View {
    // While dots come and go, the list that moves may have others than the one that it ends at.
    let known = dots.ids == ids ? nil : Dictionary(zip(ids, ids.indices)) { first, _ in first }
    let found = known.map { known in dots.ids.map { known[$0] } } ?? Array(ids.indices)
    if solid.allSatisfy({ $0 }), let first = colors.first, colors.allSatisfy({ $0 == first }), looks.allSatisfy({ $0 == .dot }) {
      Path { path in for (place, index) in zip(dots.places, found) { if let index { add(looks[index], place, &path) } } }.fill(first)
    } else {
      GeometryReader { room in
        let over = dots.places.reduce(0) { max($0, $1.z - $1.x, $1.w - $1.y, $1.x + $1.z - room.size.width, $1.y + $1.w - room.size.height) }.rounded(.up) + 2
        Canvas { context, _ in
          context.translateBy(x: over, y: over)
          var next = 0
          while next < found.count {
            guard let index = found[next] else { next += 1; continue }
            var path = Path()
            if case .rounded(let radii, let style) = looks[index], solid[index], fillLong(dots.places[next], radii, style, colors[index], context) { next += 1; continue }
            add(looks[index], dots.places[next], &path)
            next += 1
            // Dots of one opaque color look the same as one shape. A shape of many bars takes longer than the bars.
            while solid[index], looks[index] == .dot, next < found.count, let other = found[next], looks[other] == .dot, solid[other], colors[other] == colors[index] { add(looks[other], dots.places[next], &path); next += 1 }
            context.fill(path, with: .color(colors[index]))
          }
        }
        .frame(width: room.size.width + 2 * over, height: room.size.height + 2 * over).offset(x: -over, y: -over)
      }
    }
  }
  /// A long upright bar takes as long as its whole outline has rows, so only its round ends are drawn as one. The straight part lies over them a little.
  private func fillLong(_ place: SIMD4<Double>, _ radii: RectangleCornerRadii, _ style: RoundedCornerStyle, _ color: Color, _ context: GraphicsContext) -> Bool {
    let end = 2 * max(radii.topLeading, radii.topTrailing, radii.bottomLeading, radii.bottomTrailing)
    guard place.w * 2 > end * 4 else { return false }
    let low = place.y - place.w, high = place.y + place.w, x = place.x - place.z, width = place.z * 2
    func round(_ y: Double, _ radii: RectangleCornerRadii) { context.fill(UnevenRoundedRectangle(cornerRadii: radii, style: style).path(in: CGRect(x: x, y: y, width: width, height: end)), with: .color(color)) }
    let isRoundAbove = max(radii.topLeading, radii.topTrailing) > 0, isRoundBelow = max(radii.bottomLeading, radii.bottomTrailing) > 0
    if isRoundAbove { round(low, .init(topLeading: radii.topLeading, topTrailing: radii.topTrailing)) }
    if isRoundBelow { round(high - end, .init(bottomLeading: radii.bottomLeading, bottomTrailing: radii.bottomTrailing)) }
    let from = isRoundAbove ? low + end * 0.9 : low, to = isRoundBelow ? high - end * 0.9 : high
    context.fill(Path(CGRect(x: x, y: from, width: width, height: to - from)), with: .color(color))
    return true
  }
  private func add(_ look: Look, _ place: SIMD4<Double>, _ path: inout Path) {
    let rect = CGRect(x: place.x - place.z, y: place.y - place.w, width: place.z * 2, height: place.w * 2)
    switch look {
    case .dot: path.addEllipse(in: rect)
    case .box: path.addRect(rect)
    case .rounded(let radii, let style): path.addPath(UnevenRoundedRectangle(cornerRadii: radii, style: style).path(in: rect))
    }
  }
}

/// The middle of each mark, and half its width and height. Dots are told apart by the identity of their marks, so that one that goes away
/// doesn't make the others move to their neighbors' places. New dots appear where they belong.
struct DotList: VectorArithmetic, @unchecked Sendable {
  var ids: [AnyHashable], places: [SIMD4<Double>]
  init(_ ids: [AnyHashable], _ places: [SIMD4<Double>]) { (self.ids, self.places) = (ids, places) }
  static var zero: Self { .init([], []) }
  /// Nothing in common, or no difference at all, is the same as no change.
  static func == (a: Self, b: Self) -> Bool {
    if a.places.isEmpty || b.places.isEmpty { return (a.places + b.places).allSatisfy { $0 == .zero } }
    return a.places == b.places && a.ids == b.ids
  }
  static func + (a: Self, b: Self) -> Self {
    if a.places.isEmpty { return b }
    if b.places.isEmpty { return a }
    if a.ids == b.ids { return .init(a.ids, zip(a.places, b.places).map { $0 + $1 }) }
    let others = Dictionary(zip(b.ids, b.places)) { first, _ in first }
    return .init(a.ids, zip(a.ids, a.places).map { $1 + (others[$0] ?? .zero) })
  }
  static func - (a: Self, b: Self) -> Self {
    if a.places.isEmpty { return .init(b.ids, b.places.map { -$0 }) }
    if b.places.isEmpty { return a }
    if a.ids == b.ids { return .init(a.ids, zip(a.places, b.places).map { $0 - $1 }) }
    let others = Dictionary(zip(b.ids, b.places)) { first, _ in first }
    var result = Self.zero
    for (id, place) in zip(a.ids, a.places) { if let other = others[id] { result.ids.append(id); result.places.append(place - other) } }
    return result
  }
  mutating func scale(by rhs: Double) { for index in places.indices { places[index] *= rhs } }
  var magnitudeSquared: Double { places.reduce(0) { $0 + ($1 * $1).sum() } }
}

extension _ChartMark {
  /// Whether the mark is only a dot, a bar or a rectangle, with nothing that needs a view of its own.
  var isPlain: Bool {
    (kind == .point || kind == .bar || kind == .rectangle) && symbol == nil && symbolBy == nil && blur == 0 && shadow == nil && clip == nil && masks.isEmpty && ChartSummary.covers(self)
  }
}
