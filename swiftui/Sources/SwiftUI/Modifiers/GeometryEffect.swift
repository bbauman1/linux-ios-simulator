import Foundation

/// A 3 by 3 matrix, which can also show a view in perspective.
public struct ProjectionTransform: Equatable, Sendable {
    public var m11: CGFloat = 1, m12: CGFloat = 0, m13: CGFloat = 0
    public var m21: CGFloat = 0, m22: CGFloat = 1, m23: CGFloat = 0
    public var m31: CGFloat = 0, m32: CGFloat = 0, m33: CGFloat = 1
    public init() {}
    public var isIdentity: Bool { self == ProjectionTransform() }
    public var isAffine: Bool { m13 == 0 && m23 == 0 && m33 == 1 }
    var values: [Double] {
        get { [m11, m12, m13, m21, m22, m23, m31, m32, m33].map { Double($0) } }
        set { let m = newValue.map { CGFloat($0) }; (m11, m12, m13, m21, m22, m23, m31, m32, m33) = (m[0], m[1], m[2], m[3], m[4], m[5], m[6], m[7], m[8]) }
    }
    public func concatenating(_ other: Self) -> Self {
        let a = values, b = other.values
        var result = self
        result.values = (0..<9).map { (i: Int) -> Double in
            let row = i / 3 * 3, column = i % 3
            return a[row] * b[column] + a[row + 1] * b[column + 3] + a[row + 2] * b[column + 6]
        }
        return result
    }
    @discardableResult public mutating func invert() -> Bool {
        guard let new = inverse(of: values) else { return false }
        values = new
        return true
    }
    public func inverted() -> Self { var copy = self; copy.invert(); return copy }
}
#if canImport(CoreGraphics)
extension ProjectionTransform {
    public init(_ m: CGAffineTransform) { (m11, m12, m21, m22, m31, m32) = (m.a, m.b, m.c, m.d, m.tx, m.ty) }
}
extension View {
    nonisolated public func transformEffect(_ transform: CGAffineTransform) -> some View { projectionEffect(ProjectionTransform(transform)) }
}
#endif
extension ProjectionTransform {
    init(_ values: [Double]) { self.values = values }
    /// From the coordinates inside one set of effects to those inside another. Nil when they are the same.
    static func change(from a: Self?, to b: Self?) -> Self? {
        if a == b { return nil }
        guard let b else { return a }
        return a.map { $0.concatenating(b.inverted()) } ?? b.inverted()
    }
}
extension CGRect {
    /// The smallest upright rectangle around this one when it is drawn with the transform.
    func around(_ transform: ProjectionTransform) -> CGRect {
        let m = transform.values, corners = [CGPoint(x: minX, y: minY), CGPoint(x: maxX, y: minY), CGPoint(x: minX, y: maxY), CGPoint(x: maxX, y: maxY)].map { $0.applying(m) }
        let xs = corners.map(\.x), ys = corners.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }
}
extension RenderNode {
    /// What the node's transforms do to places in the coordinates of its frame.
    var placement: ProjectionTransform {
        transforms.reduce(ProjectionTransform()) { all, transform in
            func about(_ p: CGPoint, _ m: [Double]) -> ProjectionTransform {
                let x = Double(p.x), y = Double(p.y)
                return ProjectionTransform([1, 0, 0, 0, 1, 0, -x, -y, 1]).concatenating(ProjectionTransform(m)).concatenating(ProjectionTransform([1, 0, 0, 0, 1, 0, x, y, 1]))
            }
            func point(_ a: UnitPoint) -> CGPoint { CGPoint(x: frame.minX + frame.width * a.x, y: frame.minY + frame.height * a.y) }
            let next: ProjectionTransform? = switch transform {
            case .scale(let x, let y, let anchor): about(point(anchor), [Double(x), 0, 0, 0, Double(y), 0, 0, 0, 1])
            case .rotation(let angle, let anchor): about(point(anchor), [cos(angle), sin(angle), 0, -sin(angle), cos(angle), 0, 0, 0, 1])
            case .rotation3D(let angle, let axis, let anchor, let z, let perspective): about(point(anchor), projection(angle, axis, z, perspective))
            case .matrix(let m): about(frame.origin, m)
            case .wheel: nil
            }
            return next.map(all.concatenating) ?? all
        }
    }
}
extension RenderNode {
    /// `placement` for a node whose frame is at `place` in other coordinates: three rows, for x, y and the origin. Nil if nothing moves.
    @_spi(Host) public func projection(at place: CGRect) -> [Double]? {
        guard transforms.contains(where: { !$0.isAtRest }) else { return nil }
        var node = RenderNode.group(id: id, frame: place, [])
        node.transforms = transforms
        return node.placement.values
    }
}
@_spi(Host) public func inverse(of m: [Double]) -> [Double]? {
    let c = [m[4] * m[8] - m[5] * m[7], m[2] * m[7] - m[1] * m[8], m[1] * m[5] - m[2] * m[4],
             m[5] * m[6] - m[3] * m[8], m[0] * m[8] - m[2] * m[6], m[2] * m[3] - m[0] * m[5],
             m[3] * m[7] - m[4] * m[6], m[1] * m[6] - m[0] * m[7], m[0] * m[4] - m[1] * m[3]]
    let d = m[0] * c[0] + m[1] * c[3] + m[2] * c[6]
    return abs(d) < 1e-12 ? nil : c.map { $0 / d }
}
/// First `a`, then `b`
@_spi(Host) public func multiply(_ a: [Double], _ b: [Double]) -> [Double] {
    var result = [Double](repeating: 0, count: 9)
    for row in 0..<3 { for column in 0..<3 { for k in 0..<3 { result[row * 3 + column] += a[row * 3 + k] * b[k * 3 + column] } } }
    return result
}
extension CGPoint {
    @_spi(Host) public func applying(_ m: [Double]) -> CGPoint {
        let x = Double(x), y = Double(y), w = x * m[2] + y * m[5] + m[8]
        guard abs(w) > 1e-9 else { return CGPoint(x: -1e9, y: -1e9) }
        return CGPoint(x: (x * m[0] + y * m[3] + m[6]) / w, y: (x * m[1] + y * m[4] + m[7]) / w)
    }
}
/// Moves the drawing of a view without changing the layout around it.
public protocol GeometryEffect: Animatable, ViewModifier, SendableMetatype, _RemoveGlobalActorIsolation {
    nonisolated func effectValue(size: CGSize) -> ProjectionTransform
}
extension GeometryEffect {
    @MainActor @preconcurrency public func body(content: Content) -> _GeometryEffectBody<Self> { _GeometryEffectBody(content: content, effect: self) }
    /// Places read inside the view already leave the effect out.
    public func ignoredByLayout() -> Self { self }
}
public struct _GeometryEffectBody<Effect: GeometryEffect>: View {
    let content: _ViewModifier_Content<Effect>, effect: Effect
    public var body: some View { content.movingEffect { [effect] in $0.transforms.append(.matrix(effect.effectValue(size: $0.frame.size).values)) } }
}
@MainActor @preconcurrency public protocol AnimatableModifier: Animatable, ViewModifier {}
extension View {
    nonisolated public func projectionEffect(_ transform: ProjectionTransform) -> some View { movingEffect { $0.transforms.append(.matrix(transform.values)) } }
}
