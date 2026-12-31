import CoreGraphics
import Foundation
import Metal
import simd

/// A picture of everything around a place: a cube's six sides in a strip or a cross, a panorama twice as wide as high, or a mirror ball.
///
/// Side by side, a cube's pictures are right, left, top, bottom, front and back. The front is ahead of a camera that hasn't been turned, which looks along -z.
struct Around {
  enum Layout { case across, down, cross, tallCross, panorama, ball }
  let texture: Texture, layout: Layout
  /// 1 for a cube, 2 for a panorama, 3 for a ball, as the shaders count.
  var kind: Int32 { layout == .panorama ? 2 : layout == .ball ? 3 : 1 }
  var picture: (any MTLTexture)? { kind == 1 ? texture.cube : texture.picture }
  /// How blurred it can get: at the end a side of a cube is only a few pixels wide.
  var deepest: Float {
    let w = texture.picture.width, h = texture.picture.height, side = Float(layout == .across ? h : layout == .down ? w : layout == .cross || layout == .tallCross ? max(w, h) / 4 : h / 2)
    return max(0, log2(max(side, 1)) - 2)
  }

  static func layout(_ width: Int, _ height: Int) -> Layout? {
    func near(_ ratio: Double) -> Bool { abs(Double(width) / Double(height) / ratio - 1) < 0.02 }
    return near(6) ? .across : near(1 / 6) ? .down : near(4 / 3) ? .cross : near(3 / 4) ? .tallCross : near(2) ? .panorama : near(1) ? .ball : nil
  }
  /// With `ball`, square pictures and ones of any other shape are mirror balls. A scene's background is stretched over the view instead.
  init?(_ p: SCNMaterialProperty, ball: Bool) {
    guard let texture = p.texture else { return nil }
    guard let layout = Around.layout(texture.picture.width, texture.picture.height) ?? (ball ? .ball : nil), ball || layout != .ball, ball || p.wholeCube || (layout != .cross && layout != .tallCross) else { return nil }
    (self.texture, self.layout) = (texture, layout)
  }
  /// How bright the light is that falls on a surface, for each way it can face: a few numbers are enough for something this smooth.
  func soft() -> [SIMD4<Float>] {
    if let known = texture.soft { return known }
    var soft = [SIMD3<Float>](repeating: .zero, count: 9); let n = 1024, deep = deepest / 2, levels = texture.levels, low = min(levels.count - 1, Int(deep)), part = deep - Float(low)
    for i in 0..<n {   // evenly spread directions
      let y = 1 - (Float(i) + 0.5) * 2 / Float(n), r = (1 - y * y).squareRoot(), a = Float(i) * 2.3999632, d = SIMD3(cos(a) * r, y, sin(a) * r)
      var c = read(d, levels[low]); if part > 0.01, low + 1 < levels.count { c = c * (1 - part) + read(d, levels[low + 1]) * part }; c *= 4 / Float(n) * Float.pi
      let one: Float = 0.488603 * 0.488603 * 2 / 3, k: Float = 1.092548 * 1.092548 / 4, k7: Float = 0.315392 * 0.315392 / 4, k8: Float = 0.546274 * 0.546274 / 4
      soft[0] += c * (0.282095 * 0.282095); soft[1] += c * (one * d.x); soft[2] += c * (one * d.y); soft[3] += c * (one * d.z)
      soft[4] += c * (k * d.x * d.y); soft[5] += c * (k * d.y * d.z); soft[6] += c * (k * d.x * d.z)
      let up: Float = 3 * d.z * d.z - 1, side: Float = d.x * d.x - d.y * d.y; soft[7] += c * (k7 * up); soft[8] += c * (k8 * side)
    }
    let out = soft.map { SIMD4($0, 0) }; texture.soft = out; return out
  }
  private func read(_ d: SIMD3<Float>, _ level: Texture.Level) -> SIMD3<Float> {
    let width = level.width, height = level.height
    switch layout {
    case .panorama:
      let u = 0.5 + atan2(d.x, -d.z) / (2 * .pi), v = acos(max(-1, min(1, d.y))) / .pi
      return mix(level, u * Float(width) - 0.5, v * Float(height) - 0.5, 0, width, 0, height, around: true)
    case .ball:
      let s = d, m = 2 * (s.x * s.x + s.y * s.y + (s.z + 1) * (s.z + 1)).squareRoot(), u = m > 0 ? s.x / m + 0.5 : 0.5, v = m > 0 ? 0.5 - s.y / m : 0.5
      return mix(level, u * Float(width) - 0.5, v * Float(height) - 0.5, 0, width, 0, height, around: false)
    default:
      let a = simd_abs(d), z = -d.z, face: Int; var u: Float, v: Float
      if a.x >= a.y, a.x >= a.z { face = d.x > 0 ? 0 : 1; u = (d.x > 0 ? -z : z) / a.x; v = -d.y / a.x }
      else if a.y >= a.z { face = d.y > 0 ? 2 : 3; u = d.x / a.y; v = (d.y > 0 ? z : -z) / a.y }
      else { face = z > 0 ? 4 : 5; u = (z > 0 ? d.x : -d.x) / a.z; v = -d.y / a.z }
      var (column, row, columns, rows) = (face, 0, 6, 1)
      switch layout {
      case .down: (column, row, columns, rows) = (0, face, 1, 6)
      case .cross: (columns, rows) = (4, 3); (column, row) = [(2, 1), (0, 1), (1, 0), (1, 2), (1, 1), (3, 1)][face]
      case .tallCross: (columns, rows) = (3, 4); (column, row) = [(2, 1), (0, 1), (1, 0), (1, 2), (1, 1), (1, 3)][face]; if face == 5 { u = -u; v = -v }
      default: break
      }
      let x0 = column * width / columns, x1 = max(x0 + 1, (column + 1) * width / columns), y0 = row * height / rows, y1 = max(y0 + 1, (row + 1) * height / rows)
      return mix(level, Float(x0) + (u + 1) / 2 * Float(x1 - x0) - 0.5, Float(y0) + (v + 1) / 2 * Float(y1 - y0) - 0.5, x0, x1, y0, y1, around: false)
    }
  }
  @inline(__always) private func mix(_ level: Texture.Level, _ x: Float, _ y: Float, _ x0: Int, _ x1: Int, _ y0: Int, _ y1: Int, around: Bool) -> SIMD3<Float> {
    guard x.isFinite, y.isFinite else { return .zero }
    let i = Int(x.rounded(.down)), j = Int(y.rounded(.down)), s = x - Float(i), t = y - Float(j), n = x1 - x0
    func column(_ i: Int) -> Int { around ? ((i % n) + n) % n : max(x0, min(x1 - 1, i)) }
    let a = min(level.width - 1, column(i)), b = min(level.width - 1, column(i + 1)), top = min(level.height - 1, max(y0, min(y1 - 1, j))) * level.width, bottom = min(level.height - 1, max(y0, min(y1 - 1, j + 1))) * level.width
    let p = level.pixels, up = p[top + a] * (1 - s) + p[top + b] * s, down = p[bottom + a] * (1 - s) + p[bottom + b] * s
    return (up * (1 - t) + down * t).xyz
  }
}
