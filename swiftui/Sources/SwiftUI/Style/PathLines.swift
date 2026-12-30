import Foundation

// The parts of a path's line, not of its area, that lie inside or outside another path.

extension Path {
    /// The parts of this path's line that are inside the other path.
    public func lineIntersection(_ other: Path, eoFill: Bool = false) -> Path { line(in: other, eoFill: eoFill, keepsInside: true) }
    /// The parts of this path's line that are outside the other path.
    public func lineSubtraction(_ other: Path, eoFill: Bool = false) -> Path { line(in: other, eoFill: eoFill, keepsInside: false) }

    private func line(in other: Path, eoFill: Bool, keepsInside: Bool) -> Path {
        var result = Path(), start = CGPoint.zero, current = CGPoint.zero
        /// Where the result ends, to go on from there without a gap.
        var end: CGPoint?
        func add(_ curve: LineCurve) {
            func isKept(_ t: CGFloat) -> Bool { other.contains(curve.point(t), eoFill: eoFill) == keepsInside }
            // Crossings are looked for in 64 steps and then narrowed down, so two that are closer to each other can be missed.
            let steps = 64
            var from: CGFloat = 0, wasKept = isKept(0.0001)
            func keep(_ a: CGFloat, _ b: CGFloat) {
                let part = curve.part(a, b), first = part.points[0]
                if end.map({ hypot($0.x - first.x, $0.y - first.y) > 0.001 }) ?? true { result.move(to: first) }
                switch part.points.count {
                case 2: result.addLine(to: part.points[1])
                case 3: result.addQuadCurve(to: part.points[2], control: part.points[1])
                default: result.addCurve(to: part.points[3], control1: part.points[1], control2: part.points[2])
                }
                end = part.points.last
            }
            for step in 1...steps {
                let t = step == steps ? 0.9999 : CGFloat(step) / CGFloat(steps), now = isKept(t)
                guard now != wasKept else { continue }
                var (low, high) = (CGFloat(step - 1) / CGFloat(steps), t)
                for _ in 0..<24 { let middle = (low + high) / 2; if isKept(middle) == wasKept { low = middle } else { high = middle } }
                if wasKept { keep(from, high) }
                (from, wasKept) = (high, now)
            }
            if wasKept { keep(from, 1) }
        }
        forEach { element in
            switch element {
            case .move(let to): (start, current, end) = (to, to, nil)
            case .line(let to): add(LineCurve(points: [current, to])); current = to
            case .quadCurve(let to, let control): add(LineCurve(points: [current, control, to])); current = to
            case .curve(let to, let control1, let control2): add(LineCurve(points: [current, control1, control2, to])); current = to
            case .closeSubpath: if current != start { add(LineCurve(points: [current, start])) }; current = start
            }
        }
        return result
    }
}
/// A straight line or a Bézier curve by its control points.
private struct LineCurve {
    var points: [CGPoint]
    /// The control points of the two halves on both sides of `t`.
    private func split(_ t: CGFloat) -> (LineCurve, LineCurve) {
        var row = points, left = [row[0]], right = [row[row.count - 1]]
        while row.count > 1 {
            row = zip(row, row.dropFirst()).map { a, b in CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
            left.append(row[0]); right.append(row[row.count - 1])
        }
        return (LineCurve(points: left), LineCurve(points: right.reversed()))
    }
    func point(_ t: CGFloat) -> CGPoint { split(t).1.points[0] }
    func part(_ a: CGFloat, _ b: CGFloat) -> LineCurve {
        var curve = self
        if b < 1 { curve = curve.split(b).0 }
        if a > 0 { curve = curve.split(a / b).1 }
        return curve
    }
}
extension Shape {
    nonisolated public func lineIntersection<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.lineIntersection($1, eoFill: eoFill) } }
    nonisolated public func lineSubtraction<T: Shape>(_ other: T, eoFill: Bool = false) -> some Shape { _CombinedShape(a: self, b: other) { $0.lineSubtraction($1, eoFill: eoFill) } }
}
/// Two shapes combined into one.
public struct _CombinedShape<A: Shape, B: Shape>: Shape {
    var a: A, b: B
    let combine: @Sendable (Path, Path) -> Path
    nonisolated public func path(in rect: CGRect) -> Path { combine(a.path(in: rect), b.path(in: rect)) }
    nonisolated public var animatableData: AnimatablePair<A.AnimatableData, B.AnimatableData> {
        get { AnimatablePair(a.animatableData, b.animatableData) }
        set { (a.animatableData, b.animatableData) = (newValue.first, newValue.second) }
    }
}
