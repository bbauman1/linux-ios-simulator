@_exported import CoreFoundation
import Foundation

public struct CGVector: Hashable, Sendable {
    public var dx, dy: CGFloat
    public init() { dx = 0; dy = 0 }
    public init(dx: CGFloat, dy: CGFloat) { self.dx = dx; self.dy = dy }
    public init(dx: Double, dy: Double) { self.dx = CGFloat(dx); self.dy = CGFloat(dy) }
    public init(dx: Int, dy: Int) { self.dx = CGFloat(dx); self.dy = CGFloat(dy) }
    public static let zero = CGVector()
}

public struct CGAffineTransform: Hashable, Sendable {
    public var a, b, c, d, tx, ty: CGFloat
    public init() { (a, b, c, d, tx, ty) = (0, 0, 0, 0, 0, 0) }
    public init(a: CGFloat, b: CGFloat, c: CGFloat, d: CGFloat, tx: CGFloat, ty: CGFloat) {
        (self.a, self.b, self.c, self.d, self.tx, self.ty) = (a, b, c, d, tx, ty)
    }
    public init(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ tx: CGFloat, _ ty: CGFloat) {
        self.init(a: a, b: b, c: c, d: d, tx: tx, ty: ty)
    }
    public init(translationX x: CGFloat, y: CGFloat) { self.init(1, 0, 0, 1, x, y) }
    public init(scaleX x: CGFloat, y: CGFloat) { self.init(x, 0, 0, y, 0, 0) }
    public init(rotationAngle angle: CGFloat) {
        let s = CGFloat(sin(Double(angle))), c = CGFloat(cos(Double(angle)))
        self.init(c, s, -s, c, 0, 0)
    }
    public static let identity = CGAffineTransform(1, 0, 0, 1, 0, 0)
    public var isIdentity: Bool { self == .identity }

    /// Applies `self` first, then `t2`.
    public func concatenating(_ t2: CGAffineTransform) -> CGAffineTransform {
        CGAffineTransform(
            a * t2.a + b * t2.c, a * t2.b + b * t2.d, c * t2.a + d * t2.c, c * t2.b + d * t2.d,
            tx * t2.a + ty * t2.c + t2.tx, tx * t2.b + ty * t2.d + t2.ty)
    }
    public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransform(translationX: x, y: y).concatenating(self) }
    public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransform(scaleX: x, y: y).concatenating(self) }
    public func rotated(by angle: CGFloat) -> CGAffineTransform { CGAffineTransform(rotationAngle: angle).concatenating(self) }
    /// Unchanged if it has no inverse, as Apple documents.
    public func inverted() -> CGAffineTransform {
        let det = a * d - b * c
        guard det != 0, det.isFinite else { return self }
        return CGAffineTransform(d / det, -b / det, -c / det, a / det, (c * ty - d * tx) / det, (b * tx - a * ty) / det)
    }
}

extension CGPoint {
    public func applying(_ t: CGAffineTransform) -> CGPoint { CGPoint(x: x * t.a + y * t.c + t.tx, y: x * t.b + y * t.d + t.ty) }
}
extension CGSize {
    public func applying(_ t: CGAffineTransform) -> CGSize { CGSize(width: width * t.a + height * t.c, height: width * t.b + height * t.d) }
}
extension CGRect {
    /// The smallest rectangle around the transformed corners.
    public func applying(_ t: CGAffineTransform) -> CGRect {
        guard !isNull, !isInfinite else { return self }
        let corners = [CGPoint(x: minX, y: minY), CGPoint(x: maxX, y: minY), CGPoint(x: minX, y: maxY), CGPoint(x: maxX, y: maxY)].map { $0.applying(t) }
        let xs = corners.map(\.x), ys = corners.map(\.y)
        return CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
    }
}

extension CGPoint { public func equalTo(_ other: CGPoint) -> Bool { self == other } }
extension CGSize { public func equalTo(_ other: CGSize) -> Bool { self == other } }
extension CGRect { public func equalTo(_ other: CGRect) -> Bool { self == other } }

// Printed the way iOS prints them; Linux would list the type and the names of its parts.
extension CGPoint: @retroactive CustomDebugStringConvertible { public var debugDescription: String { "(\(x), \(y))" } }
extension CGSize: @retroactive CustomDebugStringConvertible { public var debugDescription: String { "(\(width), \(height))" } }
extension CGRect: @retroactive CustomDebugStringConvertible { public var debugDescription: String { "(\(origin.x), \(origin.y), \(size.width), \(size.height))" } }

/// The steps of a transform, done in this order: scale, shear, rotation, translation.
public struct CGAffineTransformComponents: Equatable, Sendable {
    public var scale: CGSize, horizontalShear: CGFloat, rotation: CGFloat, translation: CGVector
    public init() { self.init(scale: .zero, horizontalShear: 0, rotation: 0, translation: CGVector(dx: 0, dy: 0)) }
    public init(scale: CGSize, horizontalShear: CGFloat, rotation: CGFloat, translation: CGVector) {
        (self.scale, self.horizontalShear, self.rotation, self.translation) = (scale, horizontalShear, rotation, translation)
    }
}
extension CGAffineTransform {
    public init(_ components: CGAffineTransformComponents) {
        let (sx, sy, shear) = (components.scale.width, components.scale.height, components.horizontalShear)
        let (sine, cosine) = (sin(components.rotation), cos(components.rotation))
        self.init(a: sx * cosine, b: sx * sine, c: sy * (shear * cosine - sine), d: sy * (shear * sine + cosine), tx: components.translation.dx, ty: components.translation.dy)
    }
    public func decomposed() -> CGAffineTransformComponents {
        let sx = hypot(a, b), turn = sx == 0 ? 0 : atan2(b, a)
        let sy = d * cos(turn) - c * sin(turn), sheared = c * cos(turn) + d * sin(turn)
        return CGAffineTransformComponents(scale: CGSize(width: sx, height: sy), horizontalShear: sy == 0 ? 0 : sheared / sy, rotation: turn, translation: CGVector(dx: tx, dy: ty))
    }
}

// Lists of numbers, as Apple writes them
extension CGVector: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(dx: try list.decode(CGFloat.self), dy: try list.decode(CGFloat.self))
    }
    public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(dx); try list.encode(dy) }
}
extension CGAffineTransform: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(a: try list.decode(CGFloat.self), b: try list.decode(CGFloat.self), c: try list.decode(CGFloat.self), d: try list.decode(CGFloat.self), tx: try list.decode(CGFloat.self), ty: try list.decode(CGFloat.self))
    }
    public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(a); try list.encode(b); try list.encode(c); try list.encode(d); try list.encode(tx); try list.encode(ty) }
}

// Older code makes one with this function of C. Those for points, sizes and rectangles are in FoundationAdditions.
