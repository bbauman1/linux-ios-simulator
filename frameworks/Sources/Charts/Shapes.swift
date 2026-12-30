import Foundation
@_spi(Builders) import SwiftUI

/// A line through points, or the area between two of them.
struct SeriesShape: Shape {
  /// In the shape's own coordinates.
  var points: [CGPoint], base: [CGPoint], method: InterpolationMethod
  nonisolated var animatableData: AnimatablePair<_AnimatableList, _AnimatableList> {
    get { .init(.init(points.flatMap { [$0.x, $0.y] }), .init(base.flatMap { [$0.x, $0.y] })) }
    set {
      func read(_ list: [Double]) -> [CGPoint] { stride(from: 0, to: list.count - 1, by: 2).map { CGPoint(x: list[$0], y: list[$0 + 1]) } }
      (points, base) = (read(newValue.first.values), read(newValue.second.values))
    }
  }
  nonisolated func path(in rect: CGRect) -> Path {
    Path { path in
      guard let first = points.first else { return }
      path.move(to: first)
      Self.add(points, method, to: &path)
      if !base.isEmpty {
        path.addLine(to: base.last!)
        let back: InterpolationMethod = method == .stepStart ? .stepEnd : method == .stepEnd ? .stepStart : method
        Self.add(base.reversed(), back, to: &path)
        path.closeSubpath()
      }
    }
  }
  /// Goes on from the first point, where the path already is.
  nonisolated private static func add(_ p: [CGPoint], _ method: InterpolationMethod, to path: inout Path) {
    guard p.count > 1 else { return }
    switch method.kind {
    case .linear: for point in p.dropFirst() { path.addLine(to: point) }
    case .stepStart: for i in 1..<p.count { path.addLine(to: CGPoint(x: p[i - 1].x, y: p[i].y)); path.addLine(to: p[i]) }
    case .stepEnd: for i in 1..<p.count { path.addLine(to: CGPoint(x: p[i].x, y: p[i - 1].y)); path.addLine(to: p[i]) }
    case .stepCenter:
      for i in 1..<p.count { let x = (p[i - 1].x + p[i].x) / 2; path.addLine(to: CGPoint(x: x, y: p[i - 1].y)); path.addLine(to: CGPoint(x: x, y: p[i].y)); path.addLine(to: p[i]) }
    case .monotone:
      // Slopes after Fritsch and Carlson, which never go beyond the values.
      guard p.count > 2 else { path.addLine(to: p[1]); return }
      let slopes = (1..<p.count).map { i in p[i].x == p[i - 1].x ? 0 : (p[i].y - p[i - 1].y) / (p[i].x - p[i - 1].x) }
      var m = [CGFloat](repeating: 0, count: p.count)
      for i in 1..<p.count - 1 {
        let a = slopes[i - 1], b = slopes[i], h = p[i].x - p[i - 1].x, k = p[i + 1].x - p[i].x
        if a * b > 0 { let mean = (a * k + b * h) / (h + k); m[i] = (a < 0 ? -1 : 1) * min(abs(a), abs(b), abs(mean) / 2) * 2 }
      }
      m[0] = (3 * slopes[0] - m[1]) / 2
      m[p.count - 1] = (3 * slopes[slopes.count - 1] - m[p.count - 2]) / 2
      for i in 1..<p.count {
        let third = (p[i].x - p[i - 1].x) / 3
        path.addCurve(to: p[i], control1: CGPoint(x: p[i - 1].x + third, y: p[i - 1].y + m[i - 1] * third), control2: CGPoint(x: p[i].x - third, y: p[i].y - m[i] * third))
      }
    case .cardinal(let tension):
      let k = (1 - tension) / 6
      for i in 1..<p.count {
        let a = p[max(i - 2, 0)], b = p[i - 1], c = p[i], d = p[min(i + 1, p.count - 1)]
        path.addCurve(to: c, control1: CGPoint(x: b.x + (c.x - a.x) * k, y: b.y + (c.y - a.y) * k), control2: CGPoint(x: c.x - (d.x - b.x) * k, y: c.y - (d.y - b.y) * k))
      }
    case .catmullRom(let alpha):
      for i in 1..<p.count {
        let a = p[max(i - 2, 0)], b = p[i - 1], c = p[i], d = p[min(i + 1, p.count - 1)]
        func far(_ p: CGPoint, _ q: CGPoint) -> CGFloat { pow(hypot(q.x - p.x, q.y - p.y), alpha) }
        let l1 = far(a, b), l2 = far(b, c), l3 = far(c, d)
        var (one, two) = (b, c)
        if l1 > 1e-6 {
          let u = 2 * l1 * l1 + 3 * l1 * l2 + l2 * l2, n = 3 * l1 * (l1 + l2)
          one = CGPoint(x: (b.x * u - a.x * l2 * l2 + c.x * l1 * l1) / n, y: (b.y * u - a.y * l2 * l2 + c.y * l1 * l1) / n)
        }
        if l3 > 1e-6 {
          let u = 2 * l3 * l3 + 3 * l3 * l2 + l2 * l2, n = 3 * l3 * (l3 + l2)
          two = CGPoint(x: (c.x * u + b.x * l3 * l3 - d.x * l2 * l2) / n, y: (c.y * u + b.y * l3 * l3 - d.y * l2 * l2) / n)
        }
        path.addCurve(to: c, control1: one, control2: two)
      }
    }
  }
}
struct SectorShape: Shape {
  var start: Double, end: Double, inner: MarkDimension, outer: MarkDimension, inset: CGFloat, corner: CGFloat = 0
  nonisolated var animatableData: AnimatablePair<Double, Double> { get { .init(start, end) } set { (start, end) = (newValue.first, newValue.second) } }
  nonisolated static func radii(_ rect: CGRect, _ inner: MarkDimension, _ outer: MarkDimension) -> (CGFloat, CGFloat) {
    let full = min(rect.width, rect.height) / 2, radius = outer.size(in: full, automatic: full)
    // An inset counts from the edge of the slice.
    if case .inset(let inset) = inner.kind { return (max(radius - inset, 0), radius) }
    return (min(inner.size(in: radius, automatic: 0), radius), radius)
  }
  nonisolated func path(in rect: CGRect) -> Path {
    let (hole, radius) = Self.radii(rect, inner, outer), center = CGPoint(x: rect.midX, y: rect.midY)
    return Path { path in
      guard end > start, radius > 0 else { return }
      if end - start > 0.99999 {
        path.addEllipse(in: CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2))
        if hole > 0 { path.addArc(center: center, radius: hole, startAngle: .radians(2 * .pi), endAngle: .zero, clockwise: true) }
        return
      }
      let from = start * 2 * .pi - .pi / 2, to = end * 2 * .pi - .pi / 2, half = (to - from) / 2
      // The sides run beside the radius at the distance of the inset, so the gap between two slices is the same all the way in.
      func turn(_ side: CGFloat, _ far: CGFloat) -> CGFloat { far > 0 ? min(asin(min(side / far, 1)), half) : half }
      func at(_ far: CGFloat, _ angle: CGFloat) -> CGPoint { CGPoint(x: center.x + cos(angle) * far, y: center.y + sin(angle) * far) }
      // A narrow slice has no room for large corners.
      let r = max(min(corner, (radius - hole) / 2, radius * sin(min(half, .pi / 2)) / 2 - inset), 0)
      let far = turn(inset + r, radius - r), near = turn(inset + r, hole + r)
      func round(_ far: CGFloat, _ middle: CGFloat, _ a: CGFloat, _ b: CGFloat) { path.addArc(center: at(far, middle), radius: r, startAngle: .radians(a), endAngle: .radians(b), clockwise: false) }
      if r > 0 { round(radius - r, from + far, from - .pi / 2, from + far) }
      path.addArc(center: center, radius: radius, startAngle: .radians(from + far), endAngle: .radians(to - far), clockwise: false)
      if r > 0 { round(radius - r, to - far, to - far, to + .pi / 2) }
      if hole > 0 {
        if r > 0 { round(hole + r, to - near, to + .pi / 2, to - near + .pi) }
        path.addArc(center: center, radius: hole, startAngle: .radians(to - near), endAngle: .radians(from + near), clockwise: true)
        if r > 0 { round(hole + r, from + near, from + near + .pi, from + 1.5 * .pi) }
      } else {
        path.addLine(to: at(half > 0 ? min(inset / max(sin(min(half, .pi / 2)), 0.05), radius) : 0, (from + to) / 2))
      }
      path.closeSubpath()
    }
  }
}
