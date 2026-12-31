import Foundation
import SwiftUI

/// Many plain dots of one color as a single shape, because a view for each takes long to lay out.
/// The view is what moves, not its shape: shapes only know how to blend lists of the same length.
struct DotsView: View, Animatable {
  var dots: DotList
  let color: Color
  nonisolated var animatableData: DotList {
    get { dots }
    set { dots = newValue }
  }
  var body: some View { DotsShape(places: dots.places).fill(color) }
}
private struct DotsShape: Shape {
  let places: [SIMD3<Double>]
  nonisolated func path(in rect: CGRect) -> Path {
    Path { path in
      for dot in places { path.addEllipse(in: CGRect(x: dot.x - dot.z, y: dot.y - dot.z, width: dot.z * 2, height: dot.z * 2)) }
    }
  }
}

/// The middle and radius of each dot. Dots are told apart by the identity of their marks, so that one that goes away
/// doesn't make the others move to their neighbors' places. New dots appear where they belong.
struct DotList: VectorArithmetic, @unchecked Sendable {
  var ids: [AnyHashable], places: [SIMD3<Double>]
  init(_ ids: [AnyHashable], _ places: [SIMD3<Double>]) { (self.ids, self.places) = (ids, places) }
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
  /// Whether the mark is only a dot, with nothing that needs a view of its own.
  var isPlainDot: Bool {
    kind == .point && symbol == nil && symbolBy == nil && opacity == 1 && blur == 0 && shadow == nil && clip == nil && masks.isEmpty && offset == .zero && ChartSummary.covers(self)
  }
}
