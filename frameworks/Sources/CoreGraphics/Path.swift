@_exported import CoreGraphics  // the C part, modules/CoreGraphics
import Foundation
@_implementationOnly import SimRender

public enum CGLineCap: Int32, Sendable { case butt, round, square }
public enum CGLineJoin: Int32, Sendable { case miter, round, bevel }
public enum CGPathFillRule: Int, Sendable { case winding, evenOdd }
public enum CGPathDrawingMode: Int32, Sendable { case fill, eoFill, stroke, fillStroke, eoFillStroke }
public enum CGPathElementType: Int32, Sendable { case moveToPoint, addLineToPoint, addQuadCurveToPoint, addCurveToPoint, closeSubpath }
public typealias CGPathElement = SIMPathElement
extension CGPathElement {
    public init(type: CGPathElementType, points: UnsafeMutablePointer<CGPoint>) { self.init(_kind: type.rawValue, _corners: points) }
    public var type: CGPathElementType { get { .init(rawValue: _kind) ?? .closeSubpath } set { _kind = newValue.rawValue } }
    public var points: UnsafeMutablePointer<CGPoint> { get { _corners.assumingMemoryBound(to: CGPoint.self) } set { _corners = .init(newValue) } }
}

func sr(_ p: CGPoint) -> SrPoint { SrPoint(x: Double(p.x), y: Double(p.y)) }
func sr(_ r: CGRect) -> SrRect { let r = r.standardized; return SrRect(origin: sr(r.origin), size: SrSize(width: Double(r.width), height: Double(r.height))) }
func sr(_ t: CGAffineTransform) -> SrAffine { SrAffine(a: Double(t.a), b: Double(t.b), c: Double(t.c), d: Double(t.d), tx: Double(t.tx), ty: Double(t.ty)) }
func cg(_ p: SrPoint) -> CGPoint { CGPoint(x: p.x, y: p.y) }
func cg(_ r: SrRect) -> CGRect { CGRect(x: r.origin.x, y: r.origin.y, width: r.size.width, height: r.size.height) }
func cg(_ t: SrAffine) -> CGAffineTransform { CGAffineTransform(CGFloat(t.a), CGFloat(t.b), CGFloat(t.c), CGFloat(t.d), CGFloat(t.tx), CGFloat(t.ty)) }
func release(_ object: OpaquePointer) { sr_release(UnsafeMutableRawPointer(object)) }

public class CGPath: Hashable, @unchecked Sendable {
    let ref: OpaquePointer
    init(taking ref: OpaquePointer) { self.ref = ref }
    deinit { release(ref) }

    fileprivate static func build(_ transform: UnsafePointer<CGAffineTransform>?, _ body: (OpaquePointer) -> Void) -> OpaquePointer {
        let path = sr_path_create()!
        body(path)
        guard let transform else { return path }
        defer { release(path) }
        return sr_path_copy_transformed(path, sr(transform.pointee))
    }
    public convenience init(rect: CGRect, transform: UnsafePointer<CGAffineTransform>?) {
        self.init(taking: Self.build(transform) { sr_path_add_rect($0, sr(rect)) })
    }
    public convenience init(ellipseIn rect: CGRect, transform: UnsafePointer<CGAffineTransform>?) {
        self.init(taking: Self.build(transform) { sr_path_add_ellipse($0, sr(rect)) })
    }
    public convenience init(roundedRect rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform: UnsafePointer<CGAffineTransform>?) {
        self.init(taking: Self.build(transform) { sr_path_add_rounded_rect($0, sr(rect), Double(cornerWidth), Double(cornerHeight)) })
    }

    /// The C functions' names, from before `copy(strokingWithWidth:…)` and `copy(dashingWithPhase:…)`. Old code still calls them.
    public convenience init?(__byStroking path: CGPath, transform: UnsafePointer<CGAffineTransform>?, lineWidth: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat) {
        let made = path.copy(strokingWithWidth: lineWidth, lineCap: lineCap, lineJoin: lineJoin, miterLimit: miterLimit, transform: transform?.pointee ?? .identity)
        self.init(taking: withExtendedLifetime(made) { sr_path_copy(made.ref) })
    }
    public convenience init?(__byDashing path: CGPath, transform: UnsafePointer<CGAffineTransform>?, phase: CGFloat, lengths: UnsafePointer<CGFloat>?, count: Int) {
        let made = path.copy(dashingWithPhase: phase, lengths: lengths.map { Array(UnsafeBufferPointer(start: $0, count: count)) } ?? [], transform: transform?.pointee ?? .identity)
        self.init(taking: withExtendedLifetime(made) { sr_path_copy(made.ref) })
    }

    public func copy() -> CGPath? { CGPath(taking: sr_path_copy(ref)) }
    public func copy(using transform: UnsafePointer<CGAffineTransform>?) -> CGPath? { CGPath(taking: sr_path_copy_transformed(ref, sr(transform?.pointee ?? .identity))) }
    public func mutableCopy() -> CGMutablePath? { CGMutablePath(taking: sr_path_copy(ref)) }
    public func mutableCopy(using transform: UnsafePointer<CGAffineTransform>?) -> CGMutablePath? {
        CGMutablePath(taking: sr_path_copy_transformed(ref, sr(transform?.pointee ?? .identity)))
    }
    public func copy(strokingWithWidth width: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, transform: CGAffineTransform = .identity) -> CGPath {
        let stroked = sr_path_copy_stroked(ref, Double(width), SrLineCap(UInt32(lineCap.rawValue)), SrLineJoin(UInt32(lineJoin.rawValue)), Double(miterLimit))!
        defer { release(stroked) }
        return CGPath(taking: sr_path_copy_transformed(stroked, sr(transform)))
    }
    public func copy(dashingWithPhase phase: CGFloat, lengths: [CGFloat], transform: CGAffineTransform = .identity) -> CGPath {
        let dashed = sr_path_copy_dashed(ref, Double(phase), lengths.map(Double.init), Int32(lengths.count))!
        defer { release(dashed) }
        return CGPath(taking: sr_path_copy_transformed(dashed, sr(transform)))
    }
    /// A path that nothing else holds ends with its last use in Swift, which is before C reads it.
    private func combined(_ other: CGPath, _ op: SrPathOp, _ rule: CGPathFillRule) -> CGPath { withExtendedLifetime((self, other)) { CGPath(taking: sr_path_copy_op_rule(ref, other.ref, op, rule == .evenOdd) ?? sr_path_create()) } }
    /// Whether the two cover a common area.
    public func intersects(_ other: CGPath, using rule: CGPathFillRule = .winding) -> Bool {
        guard !isEmpty, !other.isEmpty, boundingBoxOfPath.intersects(other.boundingBoxOfPath) else { return false }
        return !combined(other, SR_OP_INTERSECT, rule).isEmpty
    }
    public func union(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { combined(other, SR_OP_UNION, rule) }
    public func intersection(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { combined(other, SR_OP_INTERSECT, rule) }
    public func subtracting(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { combined(other, SR_OP_SUBTRACT, rule) }
    public func symmetricDifference(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { combined(other, SR_OP_XOR, rule) }
    public func normalized(using rule: CGPathFillRule = .winding) -> CGPath { union(CGMutablePath(), using: rule) }
    /// Lines in place of the curves, never further from them than the threshold.
    public func flattened(threshold: CGFloat) -> CGPath {
        let flat = CGMutablePath(), near = max(threshold, 1e-4)
        var from = CGPoint.zero, start = CGPoint.zero
        func curve(_ points: [CGPoint]) {
            // How far a curve is from its chord goes with the second differences of its points, and falls with the square of the steps.
            let bends = (0..<points.count - 2).map { (i: Int) -> CGFloat in
                let a = points[i], b = points[i + 1], c = points[i + 2]
                let x: CGFloat = a.x - 2 * b.x + c.x, y: CGFloat = a.y - 2 * b.y + c.y
                return (x * x + y * y).squareRoot()
            }
            let degree = CGFloat(points.count - 1), most: CGFloat = bends.max() ?? 0
            let wanted: CGFloat = (degree * (degree - 1) / 8 * most / near).squareRoot().rounded(.up)
            let steps = max(1, Int(min(4096, wanted)))
            for step in 1...steps {
                let t = CGFloat(step) / CGFloat(steps); var p = points
                while p.count > 1 { p = zip(p, p.dropFirst()).map { (a: CGPoint, b: CGPoint) -> CGPoint in CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) } }
                flat.addLine(to: p[0])
            }
        }
        applyWithBlock { e in
            let p = e.pointee.points
            switch e.pointee.type {
            case .moveToPoint: flat.move(to: p[0]); (from, start) = (p[0], p[0])
            case .addLineToPoint: flat.addLine(to: p[0]); from = p[0]
            case .addQuadCurveToPoint: curve([from, p[0], p[1]]); from = p[1]
            case .addCurveToPoint: curve([from, p[0], p[1], p[2]]); from = p[2]
            default: flat.closeSubpath(); from = start
            }
        }
        return flat
    }

    public var isEmpty: Bool { sr_path_is_empty(ref) }
    public var boundingBox: CGRect { isEmpty ? .null : cg(sr_path_control_bounds(ref)) }
    public var boundingBoxOfPath: CGRect { isEmpty ? .null : cg(sr_path_bounds(ref)) }
    public var currentPoint: CGPoint {
        var point = SrPoint()
        return sr_path_current_point(ref, &point) ? cg(point) : .zero
    }
    public func contains(_ point: CGPoint, using rule: CGPathFillRule = .winding, transform: CGAffineTransform = .identity) -> Bool {
        sr_path_contains(ref, sr(point.applying(transform.inverted())), rule == .evenOdd)
    }
    /// The older way. The function gets info.
    public func apply(info: UnsafeMutableRawPointer?, function: CGPathApplierFunction) { applyWithBlock { function(info, $0) } }
    public func applyWithBlock(_ block: (UnsafePointer<CGPathElement>) -> Void) {
        withoutActuallyEscaping(block) { block in
            var box = block
            withUnsafeMutablePointer(to: &box) { box in
                sr_path_visit(ref, { user, type, points in
                    let block = user!.assumingMemoryBound(to: ((UnsafePointer<CGPathElement>) -> Void).self).pointee
                    var copy = (0..<3).map { i in i < [1, 1, 2, 3, 0][Int(type.rawValue)] ? cg(points![i]) : .zero }
                    copy.withUnsafeMutableBufferPointer {
                        var element = CGPathElement(type: CGPathElementType(rawValue: Int32(type.rawValue))!, points: $0.baseAddress!)
                        block(&element)
                    }
                }, box)
            }
        }
    }
    public static func == (a: CGPath, b: CGPath) -> Bool { a === b || sr_path_equal(a.ref, b.ref) }
    public func hash(into hasher: inout Hasher) {
        let box = boundingBox
        hasher.combine(box.isNull ? 0 : box.origin.x); hasher.combine(box.isNull ? 0 : box.size.width)
    }
}

public final class CGMutablePath: CGPath, @unchecked Sendable {
    public init() { super.init(taking: sr_path_create()) }
    override init(taking ref: OpaquePointer) { super.init(taking: ref) }

    private func add(_ t: CGAffineTransform, _ body: (OpaquePointer) -> Void) {
        if t.isIdentity { return body(ref) }
        let part = sr_path_create()!
        body(part)
        sr_path_add_path(ref, part, sr(t))
        release(part)
    }
    public func move(to p: CGPoint, transform t: CGAffineTransform = .identity) { let p = sr(p.applying(t)); sr_path_move(ref, p.x, p.y) }
    public func addLine(to p: CGPoint, transform t: CGAffineTransform = .identity) { let p = sr(p.applying(t)); sr_path_line(ref, p.x, p.y) }
    public func addLines(between points: [CGPoint], transform t: CGAffineTransform = .identity) {
        guard let first = points.first else { return }
        move(to: first, transform: t)
        for p in points.dropFirst() { addLine(to: p, transform: t) }
    }
    public func addQuadCurve(to end: CGPoint, control: CGPoint, transform t: CGAffineTransform = .identity) {
        let c = sr(control.applying(t)), e = sr(end.applying(t))
        sr_path_quad(ref, c.x, c.y, e.x, e.y)
    }
    public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint, transform t: CGAffineTransform = .identity) {
        let a = sr(control1.applying(t)), b = sr(control2.applying(t)), e = sr(end.applying(t))
        sr_path_cubic(ref, a.x, a.y, b.x, b.y, e.x, e.y)
    }
    public func closeSubpath() { sr_path_close(ref) }
    public func addRect(_ rect: CGRect, transform: CGAffineTransform = .identity) { add(transform) { sr_path_add_rect($0, sr(rect)) } }
    public func addRects(_ rects: [CGRect], transform: CGAffineTransform = .identity) { for r in rects { addRect(r, transform: transform) } }
    public func addEllipse(in rect: CGRect, transform: CGAffineTransform = .identity) { add(transform) { sr_path_add_ellipse($0, sr(rect)) } }
    public func addRoundedRect(in rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform: CGAffineTransform = .identity) {
        add(transform) { sr_path_add_rounded_rect($0, sr(rect), Double(cornerWidth), Double(cornerHeight)) }
    }
    /// `clockwise` has Apple's meaning, for a y axis that points up. The renderer's flag is for one that points down.
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool, transform: CGAffineTransform = .identity) {
        let start = CGPoint(x: center.x + radius * CGFloat(cos(Double(startAngle))), y: center.y + radius * CGFloat(sin(Double(startAngle))))
        if !transform.isIdentity, !isEmpty { addLine(to: start, transform: transform) }
        add(transform) { sr_path_add_arc($0, sr(center), Double(radius), Double(startAngle), Double(endAngle), !clockwise) }
    }
    public func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, delta: CGFloat, transform: CGAffineTransform = .identity) {
        addArc(center: center, radius: radius, startAngle: startAngle, endAngle: startAngle + delta, clockwise: delta < 0, transform: transform)
    }
    public func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat, transform: CGAffineTransform = .identity) {
        guard transform.isIdentity else {
            let part = CGMutablePath()
            part.move(to: currentPoint.applying(transform.inverted()))
            part.addArc(tangent1End: tangent1End, tangent2End: tangent2End, radius: radius)
            var first = true
            part.applyWithBlock { element in  // continue the current subpath instead of starting another
                defer { first = false }
                let p = element.pointee.points
                switch element.pointee.type {
                case .moveToPoint: if !first { self.move(to: p[0], transform: transform) }
                case .addLineToPoint: self.addLine(to: p[0], transform: transform)
                case .addQuadCurveToPoint: self.addQuadCurve(to: p[1], control: p[0], transform: transform)
                case .addCurveToPoint: self.addCurve(to: p[2], control1: p[0], control2: p[1], transform: transform)
                case .closeSubpath: self.closeSubpath()
                }
            }
            return
        }
        sr_path_add_arc_to(ref, sr(tangent1End), sr(tangent2End), Double(radius))
    }
    public func addPath(_ path: CGPath, transform: CGAffineTransform = .identity) { withExtendedLifetime(path) { sr_path_add_path(ref, path.ref, sr(transform)) } }
}
