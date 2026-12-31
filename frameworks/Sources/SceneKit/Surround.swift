import CoreGraphics
import Foundation
import simd

/// A picture of everything around a place: a cube's six sides in a strip or a cross, a panorama twice as wide as high, or a mirror ball.
///
/// Side by side, a cube's pictures are right, left, top, bottom, front and back. The front is ahead of a camera that hasn't been turned, which looks along -z.
struct Surround {
  enum Layout { case across, down, cross, tallCross, panorama, ball }
  private let levels: UnsafeMutableBufferPointer<Texture.Level>, layout: Layout, strength: Float, view: simd_float3x3
  /// How bright the light is that falls on a surface, for each way it can face: a few numbers are enough for something this smooth.
  private var soft: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>, SIMD3<Float>)

  static func layout(_ width: Int, _ height: Int) -> Layout? {
    func near(_ ratio: Double) -> Bool { abs(Double(width) / Double(height) / ratio - 1) < 0.02 }
    return near(6) ? .across : near(1 / 6) ? .down : near(4 / 3) ? .cross : near(3 / 4) ? .tallCross : near(2) ? .panorama : near(1) ? .ball : nil
  }

  /// With `ball`, square pictures and ones of any other shape are mirror balls. A scene's background is stretched over the view instead.
  init?(_ p: SCNMaterialProperty, ball: Bool, view: simd_float4x4, soft wanted: Bool = false) {
    guard let texture = p.texture, let first = texture.levels.first else { return nil }
    guard let layout = Surround.layout(first.width, first.height) ?? (ball ? .ball : nil), ball || layout != .ball, ball || p.wholeCube || (layout != .cross && layout != .tallCross) else { return nil }
    (levels, self.layout, strength) = (texture.levels, layout, Float(p.intensity))
    self.view = simd_float3x3(columns: (view.columns.0.xyz, view.columns.1.xyz, view.columns.2.xyz))
    soft = (.zero, .zero, .zero, .zero, .zero, .zero, .zero, .zero, .zero)
    guard wanted else { return }
    let n = 1024
    for i in 0..<n {   // evenly spread directions
      let y = 1 - (Float(i) + 0.5) * 2 / Float(n), r = (1 - y * y).squareRoot(), a = Float(i) * 2.3999632, d = SIMD3(cos(a) * r, y, sin(a) * r), c = at(d, blur: 0.5) * (4 / Float(n))
      soft.0 += c * 0.282095 * 0.282095
      let one: Float = 0.488603 * 0.488603 * 2 / 3
      soft.1 += c * (one * d.x); soft.2 += c * (one * d.y); soft.3 += c * (one * d.z)
      let k: Float = 1.092548 * 1.092548 / 4
      let xy: Float = k * d.x * d.y, yz: Float = k * d.y * d.z, xz: Float = k * d.x * d.z
      let up: Float = 3 * d.z * d.z - 1, side: Float = d.x * d.x - d.y * d.y, k7: Float = 0.315392 * 0.315392 / 4, k8: Float = 0.546274 * 0.546274 / 4
      soft.4 += c * xy; soft.5 += c * yz; soft.6 += c * xz; soft.7 += c * (k7 * up); soft.8 += c * (k8 * side)
    }
    let pi = Float.pi; soft = (soft.0 * pi, soft.1 * pi, soft.2 * pi, soft.3 * pi, soft.4 * pi, soft.5 * pi, soft.6 * pi, soft.7 * pi, soft.8 * pi)
  }

  func falling(on n: SIMD3<Float>) -> SIMD3<Float> {
    var c = soft.0; c += soft.1 * n.x; c += soft.2 * n.y; c += soft.3 * n.z
    c += soft.4 * (n.x * n.y); c += soft.5 * (n.y * n.z); c += soft.6 * (n.x * n.z)
    c += soft.7 * (3 * n.z * n.z - 1); c += soft.8 * (n.x * n.x - n.y * n.y)
    return simd_max(c, .zero)
  }

  /// The color in a direction. A `blur` of 0 is sharp, and at 1 a side of the cube is only a few pixels wide.
  func at(_ d: SIMD3<Float>, blur: Float) -> SIMD3<Float> {
    let first = levels[0], side = Float(layout == .across ? first.height : layout == .down ? first.width : layout == .cross || layout == .tallCross ? max(first.width, first.height) / 4 : first.height / 2)
    let deep = max(0, min(1, blur)) * max(0, log2(max(side, 1)) - 2), low = min(levels.count - 1, Int(deep)), part = deep - Float(low)
    var c = read(d, levels[low]); if part > 0.01, low + 1 < levels.count { c = c * (1 - part) + read(d, levels[low + 1]) * part }
    return c * strength
  }

  private func read(_ d: SIMD3<Float>, _ level: Texture.Level) -> SIMD3<Float> {
    let width = level.width, height = level.height
    switch layout {
    case .panorama:
      let u = 0.5 + atan2(d.x, -d.z) / (2 * .pi), v = acos(max(-1, min(1, d.y))) / .pi
      return mix(level, u * Float(width) - 0.5, v * Float(height) - 0.5, 0, width, 0, height, around: true)
    case .ball:
      let s = view * d, m = 2 * (s.x * s.x + s.y * s.y + (s.z + 1) * (s.z + 1)).squareRoot(), u = m > 0 ? s.x / m + 0.5 : 0.5, v = m > 0 ? 0.5 - s.y / m : 0.5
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

/// How much of what is around a physically based surface it reflects, from how it is turned. After Karis, "Physically Based Shading on Mobile".
func reflects(_ f0: SIMD3<Float>, _ rough: Float, _ facing: Float) -> SIMD3<Float> {
  let r = SIMD4<Float>(-1, -0.0275, -0.572, 0.022) * rough + SIMD4<Float>(1, 0.0425, 1.04, -0.04), a = min(r.x * r.x, exp2(-9.28 * facing)) * r.x + r.y
  return f0 * (-1.04 * a + r.z) + SIMD3(repeating: 1.04 * a + r.w)
}
