// Geometry. As on Apple's systems, these types belong to CoreFoundation.
@_exported import CoreFoundation
import ObjectiveC

extension CGPoint {
  public static var zero: CGPoint { CGPoint() }
  public func equalTo(_ p: CGPoint) -> Bool { self == p }
}
extension CGSize {
  public static var zero: CGSize { CGSize() }
  public func equalTo(_ s: CGSize) -> Bool { self == s }
}
extension CGRect {
  public init(x: CGFloat, y: CGFloat, width: CGFloat, height: CGFloat) {
    self.init(origin: CGPoint(x: x, y: y), size: CGSize(width: width, height: height))
  }
  public static var zero: CGRect { CGRect() }
  public static var null: CGRect { CGRect(x: .infinity, y: .infinity, width: 0, height: 0) }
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
  public var isEmpty: Bool { size.width == 0 || size.height == 0 || self == .null }
  public func insetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    CGRect(x: minX + dx, y: minY + dy, width: width - 2 * dx, height: height - 2 * dy)
  }
  public func offsetBy(dx: CGFloat, dy: CGFloat) -> CGRect {
    CGRect(x: minX + dx, y: minY + dy, width: width, height: height)
  }
  public static var infinite: CGRect {
    let far = CGFloat.greatestFiniteMagnitude
    return CGRect(x: -far / 2, y: -far / 2, width: far, height: far)
  }
  public var isNull: Bool { origin.x == .infinity || origin.y == .infinity }
  public var isInfinite: Bool { self == .infinite }
  public var integral: CGRect {
    if isNull { return self }
    let x = minX.rounded(.down), y = minY.rounded(.down)
    return CGRect(x: x, y: y, width: maxX.rounded(.up) - x, height: maxY.rounded(.up) - y)
  }
  public func union(_ r: CGRect) -> CGRect {
    if isNull { return r }
    if r.isNull { return self }
    let x = Swift.min(minX, r.minX), y = Swift.min(minY, r.minY)
    return CGRect(x: x, y: y, width: Swift.max(maxX, r.maxX) - x, height: Swift.max(maxY, r.maxY) - y)
  }
  /// `.null` when they don't touch.
  public func intersection(_ r: CGRect) -> CGRect {
    if isNull || r.isNull { return .null }
    let x = Swift.max(minX, r.minX), y = Swift.max(minY, r.minY), right = Swift.min(maxX, r.maxX), bottom = Swift.min(maxY, r.maxY)
    return right < x || bottom < y ? .null : CGRect(x: x, y: y, width: right - x, height: bottom - y)
  }
  public func intersects(_ r: CGRect) -> Bool { !intersection(r).isEmpty }
  public func contains(_ r: CGRect) -> Bool { union(r) == standardized }
  public func equalTo(_ r: CGRect) -> Bool { standardized == r.standardized }
  /// Cuts a strip off one edge, and gives it and what is left.
  public func divided(atDistance d: CGFloat, from edge: CGRectEdge) -> (slice: CGRect, remainder: CGRect) {
    let r = standardized
    let along = edge == .minXEdge || edge == .maxXEdge ? r.width : r.height, d = Swift.max(0, Swift.min(d, along)), rest = along - d
    switch edge {
    case .minXEdge: return (CGRect(x: r.minX, y: r.minY, width: d, height: r.height), CGRect(x: r.minX + d, y: r.minY, width: rest, height: r.height))
    case .maxXEdge: return (CGRect(x: r.minX + rest, y: r.minY, width: d, height: r.height), CGRect(x: r.minX, y: r.minY, width: rest, height: r.height))
    case .minYEdge: return (CGRect(x: r.minX, y: r.minY, width: r.width, height: d), CGRect(x: r.minX, y: r.minY + d, width: r.width, height: rest))
    case .maxYEdge: return (CGRect(x: r.minX, y: r.minY + rest, width: r.width, height: d), CGRect(x: r.minX, y: r.minY, width: r.width, height: rest))
    }
  }
  public func contains(_ p: CGPoint) -> Bool { p.x >= minX && p.x < maxX && p.y >= minY && p.y < maxY }
}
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
public enum CGRectEdge: UInt32, Sendable { case minXEdge, minYEdge, maxXEdge, maxYEdge }

/// Swift gives this protocol to every Core Foundation type it imports. They are all Objective-C objects here.
public protocol _CFObject: AnyObject, Hashable {}
extension _CFObject {
  public static func == (a: Self, b: Self) -> Bool { unsafeBitCast(a, to: NSObject.self).isEqual(b) }
  public func hash(into h: inout Hasher) { h.combine(unsafeBitCast(self, to: NSObject.self).hash) }
  public var hashValue: Int { unsafeBitCast(self, to: NSObject.self).hash }  // the compiler can't derive it for these types
}
