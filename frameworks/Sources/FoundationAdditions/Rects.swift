import Foundation

// Two rectangles that only touch count as overlapping in Linux Foundation, and don't on Apple's systems (measured on macOS 27.2).
// FastData.swift puts this in place of Foundation's. An empty rectangle overlaps what it lies in, but not at the far edges.
extension CGRect {
  @_silgen_name("tapsim_rect_intersects") public func _overlaps(_ r: CGRect) -> Bool {
    if isNull || r.isNull { return false }
    func meet(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat) -> Bool { let at = max(a, c); return at <= min(b, d) && (a == b || at < b) && (c == d || at < d) }
    return meet(minX, maxX, r.minX, r.maxX) && meet(minY, maxY, r.minY, r.maxY)
  }
}
