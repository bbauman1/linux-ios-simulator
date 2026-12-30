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
        addCorners(r, radii, verticalScale: cornerSize.width > 0 ? cornerSize.height / cornerSize.width : 1, style: style)
    }
    /// Corners as cubic curves.
    mutating func addCorners(_ r: CGRect, _ radii: RectangleCornerRadii, verticalScale: CGFloat = 1, style: RoundedCornerStyle = .circular) {
        if style == .continuous, verticalScale == 1, addContinuousCorners(r, radii) { return }
        let k: CGFloat = 0.5522847498
        func fit(_ v: CGFloat) -> (CGFloat, CGFloat) { (min(max(v, 0), r.width / 2), min(max(v * verticalScale, 0), r.height / 2)) }
        let (tlx, tly) = fit(radii.topLeading), (trx, tryy) = fit(radii.topTrailing), (brx, bry) = fit(radii.bottomTrailing), (blx, bly) = fit(radii.bottomLeading)
        func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        move(to: p(r.minX + tlx, r.minY))
        addLine(to: p(r.maxX - trx, r.minY))
        addCurve(to: p(r.maxX, r.minY + tryy), control1: p(r.maxX - trx * (1 - k), r.minY), control2: p(r.maxX, r.minY + tryy * (1 - k)))
        addLine(to: p(r.maxX, r.maxY - bry))
        addCurve(to: p(r.maxX - brx, r.maxY), control1: p(r.maxX, r.maxY - bry * (1 - k)), control2: p(r.maxX - brx * (1 - k), r.maxY))
        addLine(to: p(r.minX + blx, r.maxY))
        addCurve(to: p(r.minX, r.maxY - bly), control1: p(r.minX + blx * (1 - k), r.maxY), control2: p(r.minX, r.maxY - bly * (1 - k)))
        addLine(to: p(r.minX, r.minY + tly))
        addCurve(to: p(r.minX + tlx, r.minY), control1: p(r.minX, r.minY + tly * (1 - k)), control2: p(r.minX + tlx * (1 - k), r.minY))
        closeSubpath()
    }
    /// The widely published measurements of UIBezierPath's rounded rectangle, as offsets from the
    /// corner in units of the radius: cubic, line, cubic, cubic. The rendering engine uses the
    /// same numbers, including the blend towards a circle when a side is too short.
    private static let continuousCorner: [(x: CGFloat, y: CGFloat)] = [
        (1.52866471, 0), (1.08849323, 0), (0.86840689, 0), (0.66993427, 0.06549600), (0.63149399, 0.07491100),
        (0.37282392, 0.16905899), (0.16906013, 0.37282401), (0.07491176, 0.63149399), (0, 0.86840701), (0, 1.08849299), (0, 1.52866483),
    ]
    private static let circularCorner: [(x: CGFloat, y: CGFloat)] = {
        func at(_ a: Double) -> (x: CGFloat, y: CGFloat) { (1 - sin(a), 1 - cos(a)) }
        func arc(_ a: Double, _ b: Double) -> [(x: CGFloat, y: CGFloat)] {
            let k = 4.0 / 3 * tan((b - a) / 4), p = at(a), q = at(b)
            return [(p.x - k * cos(a), p.y + k * sin(a)), (q.x + k * cos(b), q.y - k * sin(b)), q]
        }
        let a1 = atan2(0.33006573, 0.934504), a2 = atan2(0.36850601, 0.925089)
        return [at(0)] + arc(0, a1) + [at(a2)] + arc(a2, .pi / 2 - a1) + arc(.pi / 2 - a1, .pi / 2)
    }()
    private mutating func addContinuousCorners(_ r: CGRect, _ radii: RectangleCornerRadii) -> Bool {
        let half = min(r.width, r.height) / 2
        let all = [radii.topTrailing, radii.bottomTrailing, radii.bottomLeading, radii.topLeading].map { min(max($0, 0), half) }
        guard let largest = all.max(), largest > 0, half / largest > 1.0001 else { return false }
        func corner(_ x: CGFloat, _ y: CGFloat, _ sx: CGFloat, _ sy: CGFloat, _ radius: CGFloat, fromHorizontal: Bool, first: Bool = false) {
            guard radius > 0 else {
                if first { move(to: CGPoint(x: x, y: y)) } else { addLine(to: CGPoint(x: x, y: y)) }
                return
            }
            let u = min(1, (half / radius - 1) / (Self.continuousCorner[0].x - 1))
            var p = zip(Self.circularCorner, Self.continuousCorner).map { a, b in
                CGPoint(x: x + sx * radius * (a.x * (1 - u) + b.x * u), y: y + sy * radius * (a.y * (1 - u) + b.y * u))
            }
            if !fromHorizontal { p.reverse() }
            if first { move(to: p[0]) } else { addLine(to: p[0]) }
            if fromHorizontal {
                addCurve(to: p[3], control1: p[1], control2: p[2])
                addLine(to: p[4])
                addCurve(to: p[7], control1: p[5], control2: p[6])
            } else {
                addCurve(to: p[3], control1: p[1], control2: p[2])
                addCurve(to: p[6], control1: p[4], control2: p[5])
                addLine(to: p[7])
            }
            addCurve(to: p[10], control1: p[8], control2: p[9])
        }
        corner(r.maxX, r.minY, -1, 1, all[0], fromHorizontal: true, first: true)
        corner(r.maxX, r.maxY, -1, -1, all[1], fromHorizontal: false)
        corner(r.minX, r.maxY, 1, -1, all[2], fromHorizontal: true)
        corner(r.minX, r.minY, 1, 1, all[3], fromHorizontal: false)
        closeSubpath()
        return true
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
        var result: [[CGPoint]] = [], current: [CGPoint] = []
        func mix(_ a: CGPoint, _ b: CGPoint, _ t: CGFloat) -> CGPoint { CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
        for element in elements {
            let from = current.last ?? .zero
            switch element {
            case .move(let p):
                if !current.isEmpty { result.append(current) }
                current = [p]
            case .line(let p): current.append(p)
            case .quadCurve(let p, let c):
                for i in 1...8 { let t = CGFloat(i) / 8; current.append(mix(mix(from, c, t), mix(c, p, t), t)) }
            case .curve(let p, let a, let b):
                for i in 1...steps {
                    let t = CGFloat(i) / CGFloat(steps), ab = mix(a, b, t)
                    current.append(mix(mix(mix(from, a, t), ab, t), mix(ab, mix(b, p, t), t), t))
                }
            case .closeSubpath: if let first = current.first { current.append(first) }
            }
        }
        if !current.isEmpty { result.append(current) }
        return result
    }
    public var boundingRect: CGRect {
        let points = polygons.joined()
        guard let first = points.first else { return .null }
        return points.reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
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

public protocol Shape: View, Animatable, Sendable {
    nonisolated func path(in rect: CGRect) -> Path
    nonisolated func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize
}
public struct AnyShape: Shape {
    private let make: @Sendable (CGRect) -> Path, fit: @Sendable (ProposedViewSize) -> CGSize
    /// The shape itself, for what draws some shapes in its own way.
    let base: any Shape
    nonisolated public init<S: Shape>(_ shape: S) { (base, make, fit) = ((shape as? AnyShape)?.base ?? shape, { shape.path(in: $0) }, { shape.sizeThatFits($0) }) }
    nonisolated public func path(in rect: CGRect) -> Path { make(rect) }
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { fit(proposal) }
}
extension Shape {
    nonisolated public func sizeThatFits(_ proposal: ProposedViewSize) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    public var body: _ShapeView<Self, ForegroundStyle> { _ShapeView(shape: self, style: ForegroundStyle()) }
    public func fill<S: ShapeStyle>(_ content: S = ForegroundStyle(), style: FillStyle = FillStyle()) -> _ShapeView<Self, S> { .init(shape: self, style: content, fill: style) }
    public func stroke<S: ShapeStyle>(_ content: S, style: StrokeStyle) -> _ShapeView<Self, S> { .init(shape: self, style: content, stroke: style) }
    public func stroke<S: ShapeStyle>(_ content: S, lineWidth: CGFloat = 1) -> _ShapeView<Self, S> { stroke(content, style: StrokeStyle(lineWidth: lineWidth)) }
    public func stroke(lineWidth: CGFloat = 1) -> _ShapeView<Self, ForegroundStyle> { stroke(ForegroundStyle(), lineWidth: lineWidth) }
    public func stroke(style: StrokeStyle) -> _ShapeView<Self, ForegroundStyle> { stroke(ForegroundStyle(), style: style) }
    public func offset(x: CGFloat = 0, y: CGFloat = 0) -> some Shape { _MappedShape(base: self) { rect, base in base.path(in: rect).offsetBy(dx: x, dy: y) } }
}
struct _MappedShape<Base: Shape>: Shape {
    var base: Base
    let map: @Sendable (CGRect, Base) -> Path
    nonisolated func path(in rect: CGRect) -> Path { map(rect, base) }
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
        let lines = polygons(steps: 32)
        let total = lines.reduce(0) { sum, line in zip(line, line.dropFirst()).reduce(sum) { $0 + hypot($1.1.x - $1.0.x, $1.1.y - $1.0.y) } }
        let first = total * start, last = total * end
        var result = Path(), at: CGFloat = 0
        for line in lines {
            var isOpen = false
            for (a, b) in zip(line, line.dropFirst()) {
                let length = hypot(b.x - a.x, b.y - a.y), next = at + length
                defer { at = next }
                guard length > 0, next > first, at < last else { continue }
                func point(_ d: CGFloat) -> CGPoint { let t = min(max((d - at) / length, 0), 1); return CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) }
                if !isOpen { result.move(to: point(first)); isOpen = true }
                result.addLine(to: point(last))
            }
        }
        return result
    }
}

public struct _ShapeView<S: Shape, Style: ShapeStyle>: View, PrimitiveView {
    public typealias Body = Never
    let shape: S, style: Style
    var fill = FillStyle()
    var stroke: StrokeStyle?
    nonisolated init(shape: S, style: Style, fill: FillStyle = FillStyle(), stroke: StrokeStyle? = nil) { (self.shape, self.style, self.fill, self.stroke) = (shape, style, fill, stroke) }
    func makeNode(_ context: NodeContext) -> Node {
        LeafNode(context) { node, view in
            let view = view as! Self
            let paint = AnyShapeStyle(view.style).paint(in: node.env), shape = view.shape
            let morph = AnimatableNumbers.list(shape.animatableData).map { numbers in
                ShapeMorph(type: ObjectIdentifier(S.self), numbers: numbers) { rect, numbers in
                    var shape = shape, rest = numbers[...]
                    if let data = AnimatableNumbers.make(S.AnimatableData.self, &rest) { shape.animatableData = data }
                    return shape.path(in: rect)
                }
            }
            return ContentItem(id: node.host.itemID(node.id, 0), size: { view.shape.sizeThatFits($0) },
                               content: { .shape(view.shape.path(in: $0), paint, .init(evenOdd: view.fill.isEOFilled, stroke: view.stroke)) }, morph: morph)
        }
    }
    public func stroke<T: ShapeStyle>(_ content: T, lineWidth: CGFloat = 1) -> some View {
        overlay(shape.stroke(content, lineWidth: lineWidth))
    }
    public func strokeBorder<T: ShapeStyle>(_ content: T, lineWidth: CGFloat = 1) -> some View where S: InsettableShape {
        overlay(shape.strokeBorder(content, lineWidth: lineWidth))
    }
}

public protocol InsettableShape: Shape {
    associatedtype InsetShape: InsettableShape
    nonisolated func inset(by amount: CGFloat) -> InsetShape
}
extension InsettableShape {
    public func strokeBorder<S: ShapeStyle>(_ content: S = ForegroundStyle(), lineWidth: CGFloat = 1) -> some View {
        inset(by: lineWidth / 2).stroke(content, lineWidth: lineWidth)
    }
    public func strokeBorder<S: ShapeStyle>(_ content: S, style: StrokeStyle) -> some View {
        inset(by: style.lineWidth / 2).stroke(content, style: style)
    }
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
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Base> { .init(base: base, amount: self.amount + amount) }
}

public struct Rectangle: InsettableShape {
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Path(rect) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Rectangle> { .init(base: self, amount: amount) }
}
public struct RoundedRectangle: InsettableShape {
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
    nonisolated public func path(in rect: CGRect) -> Path { Path { $0.addCorners(rect, cornerRadii) } }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<UnevenRoundedRectangle> { .init(base: self, amount: amount) }
}
public struct Circle: InsettableShape {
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
    nonisolated public init() {}
    nonisolated public func path(in rect: CGRect) -> Path { Path(ellipseIn: rect) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Ellipse> { .init(base: self, amount: amount) }
}
public struct Capsule: InsettableShape {
    public var style: RoundedCornerStyle
    nonisolated public init(style: RoundedCornerStyle = .continuous) { self.style = style }
    nonisolated public func path(in rect: CGRect) -> Path { Path(roundedRect: rect, cornerRadius: min(rect.width, rect.height) / 2, style: style) }
    nonisolated public func inset(by amount: CGFloat) -> _InsetShape<Capsule> { .init(base: self, amount: amount) }
}
extension Shape where Self == Rectangle { nonisolated public static var rect: Rectangle { .init() } }
extension Shape where Self == Circle { nonisolated public static var circle: Circle { .init() } }
extension Shape where Self == Capsule { nonisolated public static var capsule: Capsule { .init() } }
extension Shape where Self == Ellipse { nonisolated public static var ellipse: Ellipse { .init() } }
extension Shape where Self == RoundedRectangle {
    nonisolated public static func rect(cornerRadius: CGFloat, style: RoundedCornerStyle = .continuous) -> RoundedRectangle { .init(cornerRadius: cornerRadius, style: style) }
}
