import Foundation

public struct Path: Hashable, Sendable, LosslessStringConvertible {
    public enum Element: Hashable, Sendable {
        case move(to: CGPoint), line(to: CGPoint)
        case quadCurve(to: CGPoint, control: CGPoint)
        case curve(to: CGPoint, control1: CGPoint, control2: CGPoint)
        case closeSubpath
        public func hash(into hasher: inout Hasher) { hasher.combine("\(self)") }
    }
    @_spi(Host) public private(set) var elements: [Element] = []
    public init() {}
    init(elements: [Element]) { self.elements = elements }
    public init(_ rect: CGRect) { addRect(rect) }
    public init(ellipseIn rect: CGRect) { addEllipse(in: rect) }
    public init(roundedRect rect: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous) { addRoundedRect(in: rect, cornerSize: cornerSize, style: style) }
    public init(roundedRect rect: CGRect, cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) { self = UnevenRoundedRectangle(cornerRadii: cornerRadii, style: style).path(in: rect) }
    public init(roundedRect rect: CGRect, cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) { addRoundedRect(in: rect, cornerSize: CGSize(width: cornerRadius, height: cornerRadius), style: style) }
    public init(_ build: (inout Path) -> Void) { build(&self) }
    public init?(_ description: String) { return nil }
    public var description: String { elements.map { "\($0)" }.joined(separator: " ") }
    public var isEmpty: Bool { elements.isEmpty }
    public var currentPoint: CGPoint? {
        switch elements.last {
        case .move(let p), .line(let p), .quadCurve(let p, _), .curve(let p, _, _): return p
        default: return nil
        }
    }
    public func forEach(_ body: (Element) -> Void) { elements.forEach(body) }

    public mutating func move(to p: CGPoint) { elements.append(.move(to: p)) }
    public mutating func addLine(to p: CGPoint) { elements.append(.line(to: p)) }
    public mutating func addQuadCurve(to p: CGPoint, control: CGPoint) { elements.append(.quadCurve(to: p, control: control)) }
    public mutating func addCurve(to p: CGPoint, control1: CGPoint, control2: CGPoint) { elements.append(.curve(to: p, control1: control1, control2: control2)) }
    public mutating func closeSubpath() { elements.append(.closeSubpath) }
    public mutating func addLines(_ points: [CGPoint]) {
        guard let first = points.first else { return }
        move(to: first)
        points.dropFirst().forEach { addLine(to: $0) }
    }
    public mutating func addPath(_ path: Path) { elements += path.elements }
    public mutating func addRect(_ r: CGRect) {
        addLines([r.origin, CGPoint(x: r.maxX, y: r.minY), CGPoint(x: r.maxX, y: r.maxY), CGPoint(x: r.minX, y: r.maxY)])
        closeSubpath()
    }
    /// Starts at the right and goes clockwise, which `trim` makes visible.
    public mutating func addEllipse(in r: CGRect) {
        let k: CGFloat = 0.5522847498, a = r.width / 2, b = r.height / 2
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: r.midX + a * x, y: r.midY + b * y) }
        move(to: p(1, 0))
        addCurve(to: p(0, 1), control1: p(1, k), control2: p(k, 1))
        addCurve(to: p(-1, 0), control1: p(-k, 1), control2: p(-1, k))
        addCurve(to: p(0, -1), control1: p(-1, -k), control2: p(-k, -1))
        addCurve(to: p(1, 0), control1: p(k, -1), control2: p(1, -k))
        closeSubpath()
    }
    public mutating func addRoundedRect(in r: CGRect, cornerSize: CGSize, style: RoundedCornerStyle = .continuous) {
        let radii = RectangleCornerRadii(topLeading: cornerSize.width, bottomLeading: cornerSize.width, bottomTrailing: cornerSize.width, topTrailing: cornerSize.width)
        addCorners(r, radii, verticalScale: cornerSize.width > 0 && cornerSize.width != cornerSize.height ? cornerSize.height / cornerSize.width : 1, style: style)
    }
    /// Corners as cubic curves. The points and their order are those that iOS 18.0 gives (test-apps/path-probe): from the middle
    /// of the right side down. Where a path starts decides what a trimmed shape, such as a progress ring, shows.
    mutating func addCorners(_ r: CGRect, _ radii: RectangleCornerRadii, verticalScale: CGFloat = 1, style: RoundedCornerStyle = .circular) {
        let halfWidth = r.width / 2, halfHeight = r.height / 2, half = min(halfWidth, halfHeight), isEased = style == .continuous && verticalScale == 1
        func fit(_ v: CGFloat) -> CGSize {
            verticalScale == 1 ? CGSize(width: min(max(v, 0), half), height: min(max(v, 0), half)) : CGSize(width: min(max(v, 0), halfWidth), height: min(max(v * verticalScale, 0), halfHeight))
        }
        let topLeft = fit(radii.topLeading), topRight = fit(radii.topTrailing), bottomRight = fit(radii.bottomTrailing), bottomLeft = fit(radii.bottomLeading)
        guard [topLeft, topRight, bottomRight, bottomLeft].contains(where: { $0.width > 0 && $0.height > 0 }) else { return addRect(r) }
        /// How much of the easing there is space for on an edge: 0 for half circles that touch, 1 for all of it.
        func ease(_ length: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat { min(max((length / max(a + b, 1e-6) - 1) / 0.528665, 0), 1) }
        let right = ease(r.height, topRight.height, bottomRight.height), bottom = ease(r.width, bottomRight.width, bottomLeft.width)
        let left = ease(r.height, bottomLeft.height, topLeft.height), top = ease(r.width, topLeft.width, topRight.width)
        /// `a` points back along the edge before the corner, `b` along the one after it.
        func corner(_ x: CGFloat, _ y: CGFloat, _ size: CGSize, _ a: (CGFloat, CGFloat), _ b: (CGFloat, CGFloat), _ before: CGFloat, _ after: CGFloat) {
            guard size.width > 0, size.height > 0 else { return addLine(to: CGPoint(x: x, y: y)) }
            func at(_ u: CGFloat, _ v: CGFloat) -> CGPoint { CGPoint(x: x + (a.0 * u + b.0 * v) * size.width, y: y + (a.1 * u + b.1 * v) * size.height) }
            guard isEased else {
                let k: CGFloat = 1 - 0.5522847498
                addLine(to: at(1, 0))
                return addCurve(to: at(0, 1), control1: at(k, 0), control2: at(0, k))
            }
            addLine(to: at(1 + 0.528665 * before, 0))
            addCurve(to: at(0.631494, 0.074911), control1: at(0.96 + 0.128493 * before, 0), control2: at(0.82 + 0.048407 * before, 0))
            addCurve(to: at(0.074911, 0.631494), control1: at(0.372824, 0.16906), control2: at(0.16906, 0.372824))
            addCurve(to: at(0, 1 + 0.528665 * after), control1: at(0, 0.82 + 0.048407 * after), control2: at(0, 0.96 + 0.128493 * after))
        }
        move(to: CGPoint(x: r.maxX, y: (r.minY + topRight.height + r.maxY - bottomRight.height) / 2))
        corner(r.maxX, r.maxY, bottomRight, (0, -1), (-1, 0), right, bottom)
        corner(r.minX, r.maxY, bottomLeft, (1, 0), (0, -1), bottom, left)
        corner(r.minX, r.minY, topLeft, (0, 1), (1, 0), left, top)
        corner(r.maxX, r.minY, topRight, (-1, 0), (0, 1), top, right)
        closeSubpath()
    }
    /// Angles grow clockwise on screen, because y points down. `clockwise` keeps Core Graphics'
    /// meaning, which is the visual opposite.
    public mutating func addArc(center: CGPoint, radius: CGFloat, startAngle: Angle, endAngle: Angle, clockwise: Bool) {
        var sweep = endAngle.radians - startAngle.radians
        let full = 2 * Double.pi
        if clockwise { while sweep > 0 { sweep -= full } } else { while sweep < 0 { sweep += full } }
        sweep = min(max(sweep, -full), full)
        let steps = max(1, Int((abs(sweep) / (.pi / 2)).rounded(.up)))
        let step = sweep / Double(steps), k = 4 / 3 * tan(step / 4)
        func point(_ a: Double) -> CGPoint { CGPoint(x: center.x + radius * cos(a), y: center.y + radius * sin(a)) }
        var angle = startAngle.radians
        if elements.isEmpty || elements.last == .closeSubpath { move(to: point(angle)) } else { addLine(to: point(angle)) }
        for _ in 0..<steps {
            let from = point(angle), to = point(angle + step)
            addCurve(to: to,
                     control1: CGPoint(x: from.x - k * radius * sin(angle), y: from.y + k * radius * cos(angle)),
                     control2: CGPoint(x: to.x + k * radius * sin(angle + step), y: to.y - k * radius * cos(angle + step)))
            angle += step
        }
    }
    public mutating func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: Angle, delta: Angle) {
        addArc(center: center, radius: radius, startAngle: startAngle, endAngle: .radians(startAngle.radians + delta.radians), clockwise: delta.radians < 0)
    }
    /// Rounds the corner at `first` between the current point and `second`.
    public mutating func addArc(tangent1End first: CGPoint, tangent2End second: CGPoint, radius: CGFloat) {
        guard let start = currentPoint else { return }
        let a = CGPoint(x: start.x - first.x, y: start.y - first.y), b = CGPoint(x: second.x - first.x, y: second.y - first.y)
        let lengths = hypot(a.x, a.y) * hypot(b.x, b.y), cross = a.x * b.y - a.y * b.x
        guard radius > 0, lengths > 0, abs(cross) > lengths * 1e-6 else { return addLine(to: first) }
        let half = acos(min(max((a.x * b.x + a.y * b.y) / lengths, -1), 1)) / 2, reach = radius / tan(half)
        func along(_ v: CGPoint) -> CGPoint { let l = hypot(v.x, v.y); return CGPoint(x: first.x + v.x / l * reach, y: first.y + v.y / l * reach) }
        let from = along(a), to = along(b), side: CGFloat = cross > 0 ? 1 : -1, length = hypot(a.x, a.y)
        let center = CGPoint(x: from.x - a.y / length * radius * side, y: from.y + a.x / length * radius * side)
        addArc(center: center, radius: radius, startAngle: .radians(atan2(from.y - center.y, from.x - center.x)), endAngle: .radians(atan2(to.y - center.y, to.x - center.x)), clockwise: cross > 0)
    }
    public func offsetBy(dx: CGFloat, dy: CGFloat) -> Path {
        mapPoints { CGPoint(x: $0.x + dx, y: $0.y + dy) }
    }
    func mapPoints(_ f: (CGPoint) -> CGPoint) -> Path {
        var copy = self
        copy.elements = elements.map {
            switch $0 {
            case .move(let p): return .move(to: f(p))
            case .line(let p): return .line(to: f(p))
            case .quadCurve(let p, let c): return .quadCurve(to: f(p), control: f(c))
            case .curve(let p, let a, let b): return .curve(to: f(p), control1: f(a), control2: f(b))
            case .closeSubpath: return .closeSubpath
            }
        }
        return copy
    }
    /// The path as closed polygons, precise enough for hit testing.
    private var polygons: [[CGPoint]] { polygons(steps: 12) }
    nonisolated private func polygons(steps: Int) -> [[CGPoint]] {
        var result: [[CGPoint]] = []
        visitPoints(steps: steps) { p, isFirst in if isFirst { result.append([p]) } else { result[result.count - 1].append(p) } }
        return result
    }
    /// The corners of the path's polygons, and for each whether a new polygon starts there.
    @inline(__always) nonisolated private func visitPoints(steps: Int, _ body: (CGPoint, Bool) -> Void) {
        var first: CGPoint?, last = CGPoint.zero
        func add(_ p: CGPoint) { body(p, first == nil); if first == nil { first = p }; last = p }
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        for element in elements {
            let from = last
            switch element {
            case .move(let p): first = nil; add(p)
            case .line(let p): add(p)
            case .quadCurve(let p, let c):
                for i in 1...8 { let t = CGFloat(i) / 8; add(mix(mix(from, c, t), mix(c, p, t), t)) }
            case .curve(let p, let a, let b):
                for i in 1...steps {
                    let t = CGFloat(i) / CGFloat(steps), ab = mix(a, b, t)
                    add(mix(mix(mix(from, a, t), ab, t), mix(ab, mix(b, p, t), t), t))
                }
            case .closeSubpath: if let first { add(first) }
            }
        }
    }
    public var boundingRect: CGRect {
        var box: (left: CGFloat, top: CGFloat, right: CGFloat, bottom: CGFloat) = (.infinity, .infinity, -.infinity, -.infinity)
        func add(_ p: CGPoint) { box = (min(box.left, p.x), min(box.top, p.y), max(box.right, p.x), max(box.bottom, p.y)) }
        func isInside(_ p: CGPoint) -> Bool { p.x >= box.left && p.x <= box.right && p.y >= box.top && p.y <= box.bottom }
        // A curve stays between its ends and its control points. So if those lie inside already, as in most paths, its points needn't be worked out.
        var goesOut = false
        for element in elements {
            switch element {
            case .move(let p), .line(let p), .quadCurve(let p, _), .curve(let p, _, _): add(p)
            case .closeSubpath: break
            }
        }
        if case .move? = elements.first {
            for element in elements where !goesOut {
                switch element {
                case .quadCurve(_, let c): goesOut = !isInside(c)
                case .curve(_, let a, let b): goesOut = !isInside(a) || !isInside(b)
                default: break
                }
            }
        } else { goesOut = true }  // starts at 0, 0
        if goesOut { visitPoints(steps: 12) { p, _ in add(p) } }
        return box.left > box.right ? .null : CGRect(x: box.left, y: box.top, width: box.right - box.left, height: box.bottom - box.top)
    }
    public func contains(_ p: CGPoint, eoFill: Bool = false) -> Bool {
        var winding = 0, crossings = 0
        for polygon in polygons {
            for (a, b) in zip(polygon, polygon.dropFirst() + [polygon[0]]) where (a.y > p.y) != (b.y > p.y) {
                if p.x < (b.x - a.x) * (p.y - a.y) / (b.y - a.y) + a.x {
                    crossings += 1
                    winding += a.y < b.y ? 1 : -1
                }
            }
        }
        return eoFill ? crossings % 2 == 1 : winding != 0
    }
}
extension Path: Shape { nonisolated public func path(in rect: CGRect) -> Path { offsetBy(dx: rect.minX, dy: rect.minY) } }

public enum RoundedCornerStyle: Hashable, Sendable { case circular, continuous }
public enum ContentMode: Hashable, CaseIterable, Sendable { case fit, fill }
public struct StrokeStyle: Hashable, Sendable {
    public var lineWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, dash: [CGFloat], dashPhase: CGFloat
    public init(lineWidth: CGFloat = 1, lineCap: CGLineCap = .butt, lineJoin: CGLineJoin = .miter, miterLimit: CGFloat = 10, dash: [CGFloat] = [], dashPhase: CGFloat = 0) {
        (self.lineWidth, self.lineCap, self.lineJoin, self.miterLimit, self.dash, self.dashPhase) = (lineWidth, lineCap, lineJoin, miterLimit, dash, dashPhase)
    }
}
public struct FillStyle: Hashable, Sendable {
    public var isEOFilled: Bool, isAntialiased: Bool
    public init(eoFill: Bool = false, antialiased: Bool = true) { (isEOFilled, isAntialiased) = (eoFill, antialiased) }
}

/// A protocol of the main actor and of this one belongs to neither. Shapes are views, but may be drawn on any thread, so an app's own shapes must not
/// belong to the main actor, not even if everything else in the app does (Xcode's setting for new projects). Apple's shapes conform to a protocol of this name.
@_NoActor public protocol _RemoveGlobalActorIsolation {}
@globalActor public actor _NoActor { public static let shared = _NoActor() }

public protocol Shape: View, Animatable, Sendable, _RemoveGlobalActorIsolation {
    nonisolated func path(in rect: CGRect) -> Path
    nonisolated func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize
    /// Whether the path is turned around where text runs from right to left. It is, unless a shape says otherwise.
    nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { get }
    nonisolated static var role: ShapeRole { get }
}
public struct AnyShape: Shape {
    private let make: @Sendable (CGRect) -> Path, fit: @Sendable (ProposedViewSize) -> CGSize
    /// The shape itself, for what draws some shapes in its own way.
    let base: any Shape
    nonisolated public init<S: Shape>(_ shape: S) { (base, make, fit) = ((shape as? AnyShape)?.base ?? shape, { shape.path(in: $0) }, { shape.sizeThatFits($0) }) }
    nonisolated public func path(in rect: CGRect) -> Path { make(rect) }
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { base.layoutDirectionBehavior }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { fit(proposal) }
}
extension Shape {
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    public var body: _ShapeView<Self, ForegroundStyle> { _ShapeView(shape: self, style: ForegroundStyle()) }
    public func fill<S: ShapeStyle>(_ content: S = ForegroundStyle(), style: FillStyle = FillStyle()) -> _ShapeView<Self, S> { .init(shape: self, style: content, fill: style) }
    public func stroke<S: ShapeStyle>(_ content: S, style: StrokeStyle, antialiased: Bool = true) -> _ShapeView<Self, S> { .init(shape: self, style: content, stroke: style) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1, antialiased: Bool = true) -> _ShapeView<Self, S> { stroke(content, style: StrokeStyle(lineWidth: lineWidth)) }
}
extension Shape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .mirrors }
    nonisolated public static var role: ShapeRole { .fill }
    /// The path as it is drawn where text runs in the given direction.
    nonisolated func path(in rect: CGRect, _ direction: LayoutDirection) -> Path {
        guard direction != .leftToRight || layoutDirectionBehavior != .mirrors, case .mirrors(let wanted) = layoutDirectionBehavior, wanted == direction else { return path(in: rect) }
        return path(in: rect).mapPoints { CGPoint(x: rect.minX + rect.maxX - $0.x, y: $0.y) }
    }
}
struct _MappedShape<Base: Shape>: Shape {
    var base: Base
    let map: @Sendable (CGRect, Base) -> Path
    nonisolated func path(in rect: CGRect) -> Path { map(rect, base) }
    nonisolated var layoutDirectionBehavior: LayoutDirectionBehavior { base.layoutDirectionBehavior }
    nonisolated var animatableData: Base.AnimatableData { get { base.animatableData } set { base.animatableData = newValue } }
}
public struct _TrimmedShape<Base: Shape>: Shape {
    var base: Base, from: CGFloat, to: CGFloat
    nonisolated public func path(in rect: CGRect) -> Path { base.path(in: rect).trimmedPath(from: from, to: to) }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { base.sizeThatFits(proposal) }
    nonisolated public var animatableData: AnimatablePair<Base.AnimatableData, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(base.animatableData, .init(from, to)) }
        set { (base.animatableData, from, to) = (newValue.first, newValue.second.first, newValue.second.second) }
    }
}
extension Shape {
    nonisolated public func trim(from start: CGFloat = 0, to end: CGFloat = 1) -> some Shape { _TrimmedShape(base: self, from: start, to: end) }
}
extension Path {
    /// The part of the path between two fractions of its length. Curves become short lines.
    nonisolated public func trimmedPath(from start: CGFloat, to end: CGFloat) -> Path {
        let start = min(max(start, 0), 1), end = min(max(end, 0), 1)
        if start == 0, end == 1 { return self }
        guard start < end else { return Path() }
        // Lines and curves as their points, with the lengths up to 32 places along each.
        var pieces: [(points: [CGPoint], lengths: [CGFloat], starts: Bool)] = [], from = CGPoint.zero, first = CGPoint.zero, starts = true
        func at(_ p: [CGPoint], _ t: CGFloat) -> CGPoint {
            var p = p
            while p.count > 1 { p = zip(p, p.dropFirst()).map { CGPoint(x: $0.x + ($1.x - $0.x) * t, y: $0.y + ($1.y - $0.y) * t) } }
            return p[0]
        }
        func add(_ points: [CGPoint]) {
            let steps = points.count == 2 ? 1 : 32
            var lengths: [CGFloat] = [0], last = points[0]
            for step in 1...steps { let next = at(points, CGFloat(step) / CGFloat(steps)); lengths.append(lengths.last! + hypot(next.x - last.x, next.y - last.y)); last = next }
            if lengths.last! > 0 { pieces.append((points, lengths, starts)); starts = false }
            from = points.last!
        }
        for element in elements {
            switch element {
            case .move(let p): (from, first, starts) = (p, p, true)
            case .line(let p): add([from, p])
            case .quadCurve(let p, let c): add([from, c, p])
            case .curve(let p, let a, let b): add([from, a, b, p])
            case .closeSubpath: add([from, first]); starts = true
            }
        }
        let total = pieces.reduce(0) { $0 + $1.lengths.last! }
        var result = Path(), passed: CGFloat = 0, isOpen = false
        for piece in pieces {
            let length = piece.lengths.last!, a = max(total * start - passed, 0), b = min(total * end - passed, length)
            passed += length
            if piece.starts { isOpen = false }
            guard a < b else { continue }
            func place(_ d: CGFloat) -> CGFloat {
                let index = min(max(piece.lengths.firstIndex { $0 >= d } ?? piece.lengths.count - 1, 1), piece.lengths.count - 1), low = piece.lengths[index - 1], high = piece.lengths[index]
                return (CGFloat(index - 1) + (high > low ? (d - low) / (high - low) : 0)) / CGFloat(piece.lengths.count - 1)
            }
            // The part of a curve between two places is a curve of the same kind.
            var points = piece.points
            let from = place(a), to = place(b)
            if to < 1 { points = points.indices.map { at(Array(points[...$0]), to) } }
            if from > 0 { let t = from / to; points = points.indices.map { at(Array(points[$0...]), t) } }
            if !isOpen { result.move(to: points[0]); isOpen = true }
            switch points.count {
            case 2: result.addLine(to: points[1])
            case 3: result.addQuadCurve(to: points[2], control: points[1])
            default: result.addCurve(to: points[3], control1: points[1], control2: points[2])
            }
        }
        return result
    }
}

public struct _ShapeView<S: Shape, Style: ShapeStyle>: View, PrimitiveView {
    public typealias Body = Never
    public let shape: S
    let style: Style
    var fill = FillStyle()
    var stroke: StrokeStyle?
    nonisolated init(shape: S, style: Style, fill: FillStyle = FillStyle(), stroke: StrokeStyle? = nil) { (self.shape, self.style, self.fill, self.stroke) = (shape, style, fill, stroke) }
    func makeNode(_ context: NodeContext) -> Node { LeafNode(context, isSame: { valuesMatch($0 as! Self, $1 as! Self) }) { node, view in (view as! Self).item(node) } }
    fileprivate func item(_ node: LeafNode) -> LayoutItem {
        // An outline is drawn as a line, which is quicker than filling it.
        if stroke == nil, let line = shape as? any StrokedShape { return line.item(node, style) }
        let paint = AnyShapeStyle(style).paint(in: node.env), shape = shape, direction = node.env.layoutDirection, placed = AnyShapeStyle(style).style as? any PlacedStyle, drawing = ShapeDrawing(evenOdd: fill.isEOFilled, stroke: stroke)
        let morph = AnimatableNumbers.list(shape.animatableData).map { numbers in
            ShapeMorph(type: ObjectIdentifier(S.self), numbers: numbers) { rect, numbers in
                var shape = shape, rest = numbers[...]
                if let data = AnimatableNumbers.make(S.AnimatableData.self, &rest) { shape.animatableData = data }
                return shape.path(in: rect, direction)
            }
        }
        let item = ContentItem(id: node.host.itemID(node.id, 0), size: { shape.sizeThatFits($0) }, content: { .shape(shape.path(in: $0, direction), placed?.place(paint, in: $0) ?? paint, drawing) }, morph: morph)
        return AnyShapeStyle(style).effects(in: node.env).applied(to: item, node)
    }
}
@MainActor private protocol StrokedShape { func item<Style: ShapeStyle>(_ node: LeafNode, _ paint: Style) -> LayoutItem }
extension _StrokedShape: StrokedShape {
    fileprivate func item<Style: ShapeStyle>(_ node: LeafNode, _ paint: Style) -> LayoutItem { _ShapeView(shape: shape, style: paint, stroke: style).item(node) }
}

public protocol InsettableShape: Shape {
    associatedtype InsetShape: InsettableShape
    nonisolated func inset(by amount: CGFloat) -> InsetShape
}
public struct _InsetShape<Base: InsettableShape>: InsettableShape {
    var base: Base, amount: CGFloat
    nonisolated public var animatableData: AnimatablePair<Base.AnimatableData, CGFloat> {
        get { .init(base.animatableData, amount) }
        set { (base.animatableData, amount) = (newValue.first, newValue.second) }
    }
    nonisolated public func path(in rect: CGRect) -> Path {
        let inset = rect.insetBy(dx: amount, dy: amount)
        guard !inset.isNull else { return Path() }
        // The inset corner keeps the same center, so its radius shrinks by the inset.
        if let rounded = base as? RoundedRectangle {
            return Path(roundedRect: inset, cornerRadius: max(0, rounded.cornerSize.width - amount), style: rounded.style)
        }
        return base.path(in: inset)
    }
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { base.layoutDirectionBehavior }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Base> { .init(base: base, amount: self.amount + amount) }
}

public struct Rectangle: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Path(rect) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Rectangle> { .init(base: self, amount: amount) }
}
public struct RoundedRectangle: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    public var cornerSize: CGSize, style: RoundedCornerStyle
    nonisolated public var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { .init(cornerSize.width, cornerSize.height) }
        set { cornerSize = CGSize(width: max(newValue.first, 0), height: max(newValue.second, 0)) }
    }
    nonisolated public init(cornerSize: CGSize, style: RoundedCornerStyle = .continuous) { (self.cornerSize, self.style) = (cornerSize, style) }
    nonisolated public init(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) { self.init(cornerSize: CGSize(width: cornerRadius, height: cornerRadius), style: style) }
    nonisolated public func path(in rect: CGRect) -> Path { Path { $0.addRoundedRect(in: rect, cornerSize: cornerSize, style: style) } }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<RoundedRectangle> { .init(base: self, amount: amount) }
}
public struct RectangleCornerRadii: Hashable, Sendable {
    public var topLeading: CGFloat, bottomLeading: CGFloat, bottomTrailing: CGFloat, topTrailing: CGFloat
    public init(topLeading: CGFloat = 0, bottomLeading: CGFloat = 0, bottomTrailing: CGFloat = 0, topTrailing: CGFloat = 0) {
        (self.topLeading, self.bottomLeading, self.bottomTrailing, self.topTrailing) = (topLeading, bottomLeading, bottomTrailing, topTrailing)
    }
}
public struct UnevenRoundedRectangle: InsettableShape {
    public var cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle
    nonisolated public var animatableData: AnimatablePair<AnimatablePair<CGFloat, CGFloat>, AnimatablePair<CGFloat, CGFloat>> {
        get { .init(.init(cornerRadii.topLeading, cornerRadii.bottomLeading), .init(cornerRadii.bottomTrailing, cornerRadii.topTrailing)) }
        set { cornerRadii = .init(topLeading: max(newValue.first.first, 0), bottomLeading: max(newValue.first.second, 0), bottomTrailing: max(newValue.second.first, 0), topTrailing: max(newValue.second.second, 0)) }
    }
    nonisolated public init(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) { (self.cornerRadii, self.style) = (cornerRadii, style) }
    nonisolated public init(topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0, topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous) {
        self.init(cornerRadii: .init(topLeading: topLeadingRadius, bottomLeading: bottomLeadingRadius, bottomTrailing: bottomTrailingRadius, topTrailing: topTrailingRadius), style: style)
    }
    nonisolated public func path(in rect: CGRect) -> Path { Path { $0.addCorners(rect, cornerRadii, style: style) } }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<UnevenRoundedRectangle> { .init(base: self, amount: amount) }
}
public struct Circle: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path {
        let side = min(rect.width, rect.height)
        return Path(ellipseIn: CGRect(x: rect.midX - side / 2, y: rect.midY - side / 2, width: side, height: side))
    }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize {
        let size = proposal.replacingUnspecifiedDimensions(), side = min(size.width, size.height)
        return CGSize(width: side, height: side)
    }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Circle> { .init(base: self, amount: amount) }
}
public struct Ellipse: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Path(ellipseIn: rect) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Ellipse> { .init(base: self, amount: amount) }
}
public struct Capsule: InsettableShape {
    nonisolated public var layoutDirectionBehavior: LayoutDirectionBehavior { .fixed }
    public var style: RoundedCornerStyle
    nonisolated public init(style: RoundedCornerStyle = .continuous) { self.style = style }
    nonisolated public func path(in rect: CGRect) -> Path { Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2, style: style) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Capsule> { .init(base: self, amount: amount) }
}
extension Shape where Self == Rectangle { nonisolated public static var rect: Rectangle { .init() } }
extension Shape where Self == Circle { nonisolated public static var circle: Circle { .init() } }
extension Shape where Self == Capsule {
    nonisolated public static var capsule: Capsule { .init() }
    nonisolated public static func capsule(style: RoundedCornerStyle) -> Capsule { .init(style: style) }
}
extension Shape where Self == Ellipse { nonisolated public static var ellipse: Ellipse { .init() } }
extension Shape where Self == RoundedRectangle {
    nonisolated public static func rect(cornerSize: CGSize, style: RoundedCornerStyle = .continuous) -> RoundedRectangle { .init(cornerSize: cornerSize, style: style) }
    nonisolated public static func rect(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> RoundedRectangle { .init(cornerRadius: cornerRadius, style: style) }
}
extension Shape where Self == UnevenRoundedRectangle {
    nonisolated public static func rect(cornerRadii: RectangleCornerRadii, style: RoundedCornerStyle = .continuous) -> Self { .init(cornerRadii: cornerRadii, style: style) }
    nonisolated public static func rect(topLeadingRadius: CGFloat = 0, bottomLeadingRadius: CGFloat = 0, bottomTrailingRadius: CGFloat = 0, topTrailingRadius: CGFloat = 0, style: RoundedCornerStyle = .continuous) -> Self {
        .init(topLeadingRadius: topLeadingRadius, bottomLeadingRadius: bottomLeadingRadius, bottomTrailingRadius: bottomTrailingRadius, topTrailingRadius: topTrailingRadius, style: style)
    }
}
extension Path {
    /// The rectangle that this goes around once, if it does. Corners too small to see count as none: the whole window is clipped
    /// to such a shape, and as a path that took a tenth of every frame.
    @_spi(Host) public var plainRect: CGRect? {
        guard elements.count <= 60 else { return nil }
        let box = boundingRect, near: CGFloat = 0.01
        guard box.width > 1, box.height > 1 else { return nil }
        var corners: [Int] = [], start: CGPoint?  // rounded rectangles begin in the middle of a side
        func add(_ p: CGPoint) -> Bool {
            let left = abs(p.x - box.minX) < near, top = abs(p.y - box.minY) < near
            guard left || abs(p.x - box.maxX) < near, top || abs(p.y - box.maxY) < near else { return false }
            let corner = top ? (left ? 0 : 1) : (left ? 3 : 2)
            if corners.last != corner { corners.append(corner) }
            return true
        }
        // A curve has to stay in one corner. With its ends in two, it can leave the sides.
        func bend(_ points: CGPoint...) -> Bool {
            let before = corners.count
            return before > 0 && points.allSatisfy(add) && corners.count == before
        }
        for (index, element) in elements.enumerated() {
            switch element {
            case .move(let p):
                guard index == 0 else { return nil }
                if !add(p) {
                    guard min(abs(p.x - box.minX), abs(p.x - box.maxX), abs(p.y - box.minY), abs(p.y - box.maxY)) < near else { return nil }
                    start = p
                }
            case .line(let p): guard add(p) || p == start && index >= elements.count - 2 else { return nil }
            case .quadCurve(let p, let c): guard bend(c, p) else { return nil }
            case .curve(let p, let a, let b): guard bend(a, b, p) else { return nil }
            case .closeSubpath: guard index == elements.count - 1 else { return nil }
            }
        }
        if corners.count == 5, corners[0] == corners[4] { corners.removeLast() }
        guard corners.count == 4, Set(corners).count == 4 else { return nil }
        let step = (corners[1] - corners[0] + 4) % 4
        return step != 2 && (1..<4).allSatisfy { (corners[$0] - corners[$0 - 1] + 4) % 4 == step } ? box : nil
    }
}
