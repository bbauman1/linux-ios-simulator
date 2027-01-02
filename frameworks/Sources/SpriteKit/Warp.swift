import CoreGraphics
import UIKit

/// How a sprite is pulled out of shape.
open class SKWarpGeometry: NSObject, @unchecked Sendable {}
/// A grid over the sprite, from (0, 0) at the bottom left to (1, 1) at the top right, whose corners move.
open class SKWarpGeometryGrid: SKWarpGeometry, @unchecked Sendable {
  public let numberOfColumns: Int, numberOfRows: Int
  let from: [SIMD2<Float>], to: [SIMD2<Float>]
  open var vertexCount: Int { from.count }
  /// Positions go from left to right, row by row from the bottom. Without them the grid is even.
  public init(columns: Int, rows: Int, sourcePositions: [SIMD2<Float>] = [], destinationPositions: [SIMD2<Float>] = []) {
    let columns = max(columns, 1), rows = max(rows, 1), count = (columns + 1) * (rows + 1); numberOfColumns = columns; numberOfRows = rows
    let even = (0..<count).map { SIMD2(Float($0 % (columns + 1)) / Float(columns), Float($0 / (columns + 1)) / Float(rows)) }
    from = sourcePositions.count == count ? sourcePositions : even; to = destinationPositions.count == count ? destinationPositions : from
  }
  open class func grid(withColumns columns: Int, rows: Int) -> SKWarpGeometryGrid { SKWarpGeometryGrid(columns: columns, rows: rows) }
  open func sourcePosition(at index: Int) -> SIMD2<Float> { from[index] }
  open func destPosition(at index: Int) -> SIMD2<Float> { to[index] }
  open func replacingBySourcePositions(positions: [SIMD2<Float>]) -> SKWarpGeometryGrid { SKWarpGeometryGrid(columns: numberOfColumns, rows: numberOfRows, sourcePositions: positions, destinationPositions: to) }
  open func replacingByDestinationPositions(positions: [SIMD2<Float>]) -> SKWarpGeometryGrid { SKWarpGeometryGrid(columns: numberOfColumns, rows: numberOfRows, sourcePositions: from, destinationPositions: positions) }

  var changesNothing: Bool { from == to }
  /// Between this one and another with the same corners. Others change at once.
  func mixed(_ other: SKWarpGeometryGrid, _ t: Float) -> SKWarpGeometryGrid {
    guard other.numberOfColumns == numberOfColumns, other.numberOfRows == numberOfRows, t < 1 else { return other }
    func mix(_ a: [SIMD2<Float>], _ b: [SIMD2<Float>]) -> [SIMD2<Float>] { zip(a, b).map { $0 + ($1 - $0) * t } }
    return SKWarpGeometryGrid(columns: numberOfColumns, rows: numberOfRows, sourcePositions: mix(from, other.from), destinationPositions: mix(to, other.to))
  }
  /// Draws the picture in triangles, two for each cell.
  func draw(_ bounds: CGRect, in context: CGContext, _ picture: (CGContext) -> Void) {
    func place(_ p: SIMD2<Float>) -> CGPoint { CGPoint(x: bounds.minX + CGFloat(p.x) * bounds.width, y: bounds.minY + CGFloat(p.y) * bounds.height) }
    let m = context.ctm, pixel = 0.5 / max(hypot(m.a, m.b), 0.001)
    for row in 0..<numberOfRows { for column in 0..<numberOfColumns {
      let i = row * (numberOfColumns + 1) + column, up = i + numberOfColumns + 1
      for corners in [[i, i + 1, up + 1], [i, up + 1, up]] {
        let a = corners.map { place(from[$0]) }, b = corners.map { place(to[$0]) }
        guard let move = Self.move(a, b) else { continue }
        // Half a pixel wider, so that no gap shows between neighbors
        let middle = CGPoint(x: (b[0].x + b[1].x + b[2].x) / 3, y: (b[0].y + b[1].y + b[2].y) / 3)
        context.saveGState(); context.beginPath()
        context.addLines(between: b.map { p in let x = p.x - middle.x, y = p.y - middle.y, k = 1 + 2 * pixel / max(hypot(x, y), 0.001); return CGPoint(x: middle.x + x * k, y: middle.y + y * k) })
        context.closePath(); context.clip(); context.concatenate(move); picture(context); context.restoreGState()
      }
    } }
  }
  /// What takes one triangle to another
  private static func move(_ a: [CGPoint], _ b: [CGPoint]) -> CGAffineTransform? {
    let t = CGAffineTransform(a: a[1].x - a[0].x, b: a[1].y - a[0].y, c: a[2].x - a[0].x, d: a[2].y - a[0].y, tx: a[0].x, ty: a[0].y)
    let u = CGAffineTransform(a: b[1].x - b[0].x, b: b[1].y - b[0].y, c: b[2].x - b[0].x, d: b[2].y - b[0].y, tx: b[0].x, ty: b[0].y)
    guard abs(t.a * t.d - t.b * t.c) > 1e-9, abs(u.a * u.d - u.b * u.c) > 1e-9 else { return nil }
    return t.inverted().concatenating(u)
  }
}
@preconcurrency @MainActor public protocol SKWarpable: AnyObject {
  var warpGeometry: SKWarpGeometry? { get set }
  var subdivisionLevels: Int { get set }
}
extension SKSpriteNode: SKWarpable {}
extension SKEffectNode: SKWarpable {}

extension SKAction {
  open class func warp(to warp: SKWarpGeometry, duration: TimeInterval) -> SKAction? { animate(withWarps: [warp], times: [NSNumber(value: duration)]) }
  open class func animate(withWarps warps: [SKWarpGeometry], times: [NSNumber]) -> SKAction? { animate(withWarps: warps, times: times, restore: false) }
  /// Each warp is reached at its time, counted from the start.
  open class func animate(withWarps warps: [SKWarpGeometry], times: [NSNumber], restore: Bool) -> SKAction? {
    let grids = warps.compactMap { $0 as? SKWarpGeometryGrid }, ends = times.map(\.doubleValue)
    guard !grids.isEmpty, grids.count == warps.count, ends.count == grids.count, zip(ends, ends.dropFirst()).allSatisfy({ $0 <= $1 }) else { return nil }
    let long = ends.last!
    return SKAction(.timed { node in
      guard let node = node as? any SKWarpable else { return { _, _ in } }
      let before = node.warpGeometry, first = before as? SKWarpGeometryGrid ?? SKWarpGeometryGrid(columns: grids[0].numberOfColumns, rows: grids[0].numberOfRows)
      return { progress, _ in
        let now = Double(progress) * long
        guard progress < 1, let i = ends.firstIndex(where: { $0 > now }) else { node.warpGeometry = restore ? before : grids.last; return }
        let start = i == 0 ? 0 : ends[i - 1]; node.warpGeometry = (i == 0 ? first : grids[i - 1]).mixed(grids[i], Float((now - start) / (ends[i] - start)))
      }
    }, long)
  }
}
