import Dispatch
import Foundation

/// Draws triangles into a picture with a depth for each pixel, so that surfaces and points can cut through each other.
@_spi(Tests) public enum Raster3D {
  public struct Vertex {
    public var x: Float, y: Float, depth: Float, color: SIMD4<Float>
    public init(x: Float, y: Float, depth: Float, color: SIMD4<Float>) { (self.x, self.y, self.depth, self.color) = (x, y, depth, color) }
  }

  /// The picture as premultiplied bytes. Each pixel is the mean of four, and `corners` counts in those smaller ones: three vertices for each triangle,
  /// with a larger depth nearer to the eye. Colors are premultiplied.
  public static func draw(_ corners: [Vertex], width: Int, height: Int) -> Data {
    // Strips are drawn on several cores, each with only the triangles that reach it.
    let strip = 32, count = (height + strip - 1) / strip
    var solid = Array(repeating: [Int32](), count: count), clear: [(first: Int, last: Int, corner: Int32, depth: Float)] = []
    for i in stride(from: 0, to: corners.count - 2, by: 3) {
      let (a, b, c) = (corners[i], corners[i + 1], corners[i + 2]), top = min(a.y, b.y, c.y), bottom = max(a.y, b.y, c.y)
      guard top < Float(height * 2), bottom > 0 else { continue }
      let first = Int(max(top, 0)) / (strip * 2), last = min(Int(min(bottom, Float(height * 2))) / (strip * 2), count - 1)
      if min(a.color.w, b.color.w, c.color.w) > 0.999 { for s in first...last { solid[s].append(Int32(i)) } } else { clear.append((first, last, Int32(i), a.depth + b.depth + c.depth)) }
    }
    // What can be seen through is mixed from the back to the front.
    clear.sort { $0.depth < $1.depth }
    var seeThrough = Array(repeating: [Int32](), count: count)
    for item in clear { for s in item.first...item.last { seeThrough[s].append(item.corner) } }
    let size = width * height * 4, bytes = UnsafeMutableRawPointer.allocate(byteCount: size, alignment: 16)
    let target = Target(bytes: bytes), all = solid, late = seeThrough
    DispatchQueue.concurrentPerform(iterations: count) { s in
      let rows = s * strip..<min((s + 1) * strip, height), out = target.bytes + rows.lowerBound * width * 4
      guard !all[s].isEmpty || !late[s].isEmpty else { memset(out, 0, rows.count * width * 4); return }
      let fine = rows.lowerBound * 2..<rows.upperBound * 2, across = width * 2, room = fine.count * across
      withUnsafeTemporaryAllocation(of: SIMD4<Float>.self, capacity: room) { colors in withUnsafeTemporaryAllocation(of: Float.self, capacity: room) { depths in
        colors.initialize(repeating: .zero); depths.initialize(repeating: -.infinity)
        corners.withUnsafeBufferPointer { corners in
          for i in all[s] { let i = Int(i); fill(corners[i], corners[i + 1], corners[i + 2], colors, depths, across, fine, isSolid: true) }
          for i in late[s] { let i = Int(i); fill(corners[i], corners[i + 1], corners[i + 2], colors, depths, across, fine, isSolid: false) }
        }
        let pixels = out.assumingMemoryBound(to: UInt32.self)
        for y in 0..<rows.count { for x in 0..<width {
          let i = y * 2 * across + x * 2, sum = colors[i] + colors[i + 1] + colors[i + across] + colors[i + across + 1]
          guard sum.w > 0 else { pixels[y * width + x] = 0; continue }
          func byte(_ part: Float) -> UInt32 { UInt32(min(max(part * 63.75 + 0.5, 0), 255)) }
          pixels[y * width + x] = byte(sum.x) | byte(sum.y) << 8 | byte(sum.z) << 16 | byte(sum.w) << 24
        } }
      } }
    }
    return Data(bytesNoCopy: bytes, count: size, deallocator: .custom { bytes, _ in bytes.deallocate() })
  }
  private struct Target: @unchecked Sendable { let bytes: UnsafeMutableRawPointer }

  private static func fill(_ a: Vertex, _ b: Vertex, _ c: Vertex, _ colors: UnsafeMutableBufferPointer<SIMD4<Float>>, _ depths: UnsafeMutableBufferPointer<Float>, _ width: Int, _ rows: Range<Int>, isSolid: Bool) {
    let area = (b.x - a.x) * (c.y - a.y) - (c.x - a.x) * (b.y - a.y)
    guard abs(area) > 1e-6, area.isFinite else { return }
    let top = max(Int((min(a.y, b.y, c.y) - 0.5).rounded(.up)), rows.lowerBound), bottom = min(Int((max(a.y, b.y, c.y) - 0.5).rounded(.up)), rows.upperBound)
    guard top < bottom else { return }
    // How the shares of b and c, and with them the depth and the color, change from one pixel to the next.
    let bx = (c.y - a.y) / area, by = (a.x - c.x) / area, cx = (a.y - b.y) / area, cy = (b.x - a.x) / area
    let depthX = bx * (b.depth - a.depth) + cx * (c.depth - a.depth), colorX = (b.color - a.color) * bx + (c.color - a.color) * cx
    for y in top..<bottom {
      let py = Float(y) + 0.5
      var low = Float.infinity, high = -Float.infinity
      func cross(_ p: Vertex, _ q: Vertex) {
        guard (p.y <= py) != (q.y <= py) else { return }
        let x = p.x + (py - p.y) / (q.y - p.y) * (q.x - p.x)
        low = min(low, x); high = max(high, x)
      }
      cross(a, b); cross(b, c); cross(c, a)
      guard low < high, high > 0, low < Float(width) else { continue }
      let start = Int((max(low, 0) - 0.5).rounded(.up)), end = min(Int((min(high, Float(width)) - 0.5).rounded(.up)), width)
      guard start < end else { continue }
      let px = Float(start) + 0.5 - a.x, dy = py - a.y, sb = px * bx + dy * by, sc = px * cx + dy * cy
      var depth = a.depth + sb * (b.depth - a.depth) + sc * (c.depth - a.depth), color = a.color + (b.color - a.color) * sb + (c.color - a.color) * sc
      let row = (y - rows.lowerBound) * width
      for i in row + start..<row + end {
        if depth > depths[i] {
          if isSolid { colors[i] = color; depths[i] = depth } else { colors[i] = color + colors[i] * (1 - color.w) }
        }
        depth += depthX; color += colorX
      }
    }
  }
}
