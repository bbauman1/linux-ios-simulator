// Geometry. As on Apple's systems, these types belong to CoreFoundation.
@_exported import CoreFoundation

extension CGPoint {
  public static var zero: CGPoint { CGPoint() }
}
extension CGSize {
  public static var zero: CGSize { CGSize() }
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
