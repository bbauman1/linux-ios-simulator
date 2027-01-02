// Geometry. As on Apple's systems, these types belong to CoreFoundation.
@_exported import CoreFoundation
import ObjectiveC

extension CGPoint {
  public static var zero: CGPoint { CGPoint() }
  public init(x: Int, y: Int) { self.init(x: CGFloat(x), y: CGFloat(y)) }
  // Field by field: in here the C initializer takes Doubles too, so calling it would call this one again.
  public init(x: Double, y: Double) { self.init(); self.x = CGFloat(x); self.y = CGFloat(y) }
}
extension CGSize {
  public static var zero: CGSize { CGSize() }
  public init(width: Int, height: Int) { self.init(width: CGFloat(width), height: CGFloat(height)) }
  public init(width: Double, height: Double) { self.init(); self.width = CGFloat(width); self.height = CGFloat(height) }
}
extension CGRect {
  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
    self.init(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
  }
  public init(x: Int, y: Int, width: Int, height: Int) {
    self.init(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height))
  }
  public init(x: Double, y: Double, width: Double, height: Double) {
    self.init(x: CGFloat(x), y: CGFloat(y), width: CGFloat(width), height: CGFloat(height))
  }
  public static var zero: CGRect { CGRect() }
  public static var null: CGRect { CGRect(x: CGFloat.infinity, y: CGFloat.infinity, width: 0, height: 0) }
  public var standardized: CGRect {
    CGRect(x: Swift.min(origin.x, origin.x + size.width), y: Swift.min(origin.y, origin.y + size.height),
           width: abs(size.width), height: abs(size.height))
  }
  public var width: CGFloat { abs(size.width) }
  public var height: CGFloat { abs(size.height) }
  public var minX: CGFloat { standardized.origin.x }
  public var minY: CGFloat { standardized.origin.y }
  public var maxX: CGFloat { minX + width }
  public var maxY: CGFloat { minY + height }
  public var midX: CGFloat { minX + width / 2 }
  public var midY: CGFloat { minY + height / 2 }
  public static var infinite: CGRect {
    let m = CGFloat.greatestFiniteMagnitude
    return CGRect(x: -m / 2, y: -m / 2, width: m, height: m)
  }
  public var isNull: Bool { origin.x == .infinity || origin.y == .infinity }
  public var isInfinite: Bool { self == .infinite }
  public var isEmpty: Bool { isNull || size.width == 0 || size.height == 0 }
  public var integral: CGRect {
    if isNull { return self }
    let x = minX.rounded(.down), y = minY.rounded(.down)
    return CGRect(x: x, y: y, width: maxX.rounded(.up) - x, height: maxY.rounded(.up) - y)
  }
  /// Null when the insets are larger than the rectangle.
  public func insetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    if isNull { return self }
    let w = width - 2 * dx, h = height - 2 * dy
    return w < 0 || h < 0 ? .null : CGRect(x: minX + dx, y: minY + dy, width: w, height: h)
  }
  public func offsetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    isNull ? self : CGRect(x: minX + dx, y: minY + dy, width: width, height: height)
  }
  public func union(_ r: CGRect) -> CGRect {
    if isNull { return r }
    if r.isNull { return self }
    let x = Swift.min(minX, r.minX), y = Swift.min(minY, r.minY)
    return CGRect(x: x, y: y, width: Swift.max(maxX, r.maxX) - x, height: Swift.max(maxY, r.maxY) - y)
  }
  /// Rectangles that only touch meet in one of no width or height. Ones apart give null.
  public func intersection(_ r: CGRect) -> CGRect {
    if isNull || r.isNull { return .null }
    let x = Swift.max(minX, r.minX), y = Swift.max(minY, r.minY)
    let w = Swift.min(maxX, r.maxX) - x, h = Swift.min(maxY, r.maxY) - y
    return w < 0 || h < 0 ? .null : CGRect(x: x, y: y, width: w, height: h)
  }
  /// Edges that only touch don't count. An empty rectangle does, unless it is at the other's far edge.
  public func intersects(_ r: CGRect) -> Bool {
    if isNull || r.isNull { return false }
    func meet(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> Bool { let at = max(a, c); return at <= min(b, d) && (a == b || at < b) && (c == d || at < d) }
    return meet(minX, maxX, r.minX, r.maxX) && meet(minY, maxY, r.minY, r.maxY)
  }
  public func contains(_ p: CGPoint) -> Bool { p.x >= minX && p.x < maxX && p.y >= minY && p.y < maxY }
  public func contains(_ r: CGRect) -> Bool { !isNull && union(r) == standardized }
  public func divided(atDistance d: CGFloat, from edge: CGRectEdge) -> (slice: CGRect, remainder: CGRect) {
    let r = standardized
    let along = edge == .minXEdge || edge == .maxXEdge
    let n = Swift.min(Swift.max(d, 0), along ? r.width : r.height), m = (along ? r.width : r.height) - n
    func part(_ start: CGFloat, _ length: CGFloat) -> CGRect {
      along ? CGRect(x: r.minX + start, y: r.minY, width: length, height: r.height)
            : CGRect(x: r.minX, y: r.minY + start, width: r.width, height: length)
    }
    return edge == .minXEdge || edge == .minYEdge ? (part(0, n), part(n, m)) : (part(m, n), part(0, m))
  }
}
public enum CGRectEdge: UInt32, Sendable { case minXEdge, minYEdge, maxXEdge, maxYEdge }
extension CGPoint: @retroactive Equatable, @retroactive Hashable {
  public static func == (a: CGPoint, b: CGPoint) -> Bool { a.x == b.x && a.y == b.y }
  public func hash(into h: inout Hasher) { h.combine(x); h.combine(y) }
}
extension CGSize: @retroactive Equatable, @retroactive Hashable {
  public static func == (a: CGSize, b: CGSize) -> Bool { a.width == b.width && a.height == b.height }
  public func hash(into h: inout Hasher) { h.combine(width); h.combine(height) }
}
extension CGRect: @retroactive Equatable, @retroactive Hashable {
  public static func == (a: CGRect, b: CGRect) -> Bool { a.origin == b.origin && a.size == b.size }
  public func hash(into h: inout Hasher) { h.combine(origin); h.combine(size) }
}

// The compiler gives this to every Core Foundation class.
public protocol _CFObject: AnyObject, Hashable {}
extension _CFObject {
  public static func == (a: Self, b: Self) -> Bool { a === b || (a as AnyObject as? NSObject)?.isEqual(b) == true }
  public var hashValue: Int { (self as AnyObject as? NSObject)?.hash ?? ObjectIdentifier(self).hashValue }
  public func hash(into h: inout Hasher) { h.combine(hashValue) }
}

extension CGPoint: CustomDebugStringConvertible { public var debugDescription: String { "(\(Double(x)), \(Double(y)))" } }
extension CGSize: CustomDebugStringConvertible { public var debugDescription: String { "(\(Double(width)), \(Double(height)))" } }
extension CGRect: CustomDebugStringConvertible {
  public var debugDescription: String { "(\(Double(origin.x)), \(Double(origin.y)), \(Double(size.width)), \(Double(size.height)))" }
}
extension CGPoint { public func equalTo(_ other: CGPoint) -> Bool { self == other } }
extension CGSize { public func equalTo(_ other: CGSize) -> Bool { self == other } }
extension CGRect { public func equalTo(_ other: CGRect) -> Bool { self == other } }

// Lists of numbers, as Apple writes them
extension CGPoint: @retroactive Codable {
  public init(from decoder: any Decoder) throws { var list = try decoder.unkeyedContainer(); self.init(x: try list.decode(CGFloat.self), y: try list.decode(CGFloat.self)) }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(x); try list.encode(y) }
}
extension CGSize: @retroactive Codable {
  public init(from decoder: any Decoder) throws { var list = try decoder.unkeyedContainer(); self.init(width: try list.decode(CGFloat.self), height: try list.decode(CGFloat.self)) }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(width); try list.encode(height) }
}
extension CGRect: @retroactive Codable {
  public init(from decoder: any Decoder) throws { var list = try decoder.unkeyedContainer(); self.init(origin: try list.decode(CGPoint.self), size: try list.decode(CGSize.self)) }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(origin); try list.encode(size) }
}
