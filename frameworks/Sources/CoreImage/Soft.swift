// A wide blur leaves nothing fine in a picture, so it can be worked out in cells of several pixels, as long as the softness that the cells bring themselves is taken off.

/// How many pixels wide the cells are for a blur
func coarse(_ sigma: Float) -> Int { sigma < 8 ? 1 : sigma < 16 ? 2 : sigma < 32 ? 4 : 8 }

/// The same as `convolved`, in cells of `k` pixels. The cells lie on a grid that doesn't move with `area`, so a part of a picture looks the same drawn alone.
func softened(_ lines: (Area) -> Line, _ k: Int, _ kernel: [Float], _ area: Area) -> Pixels {
  func cell(_ v: Int) -> Int { v >= 0 ? v / k : -((k - 1 - v) / k) }
  // Averaging over a cell, and the smooth curve between cells afterwards, each blur a little.
  let size = Float(k), half = kernel.count / 2
  var spread: Float = 0; for i in kernel.indices { spread += kernel[i] * Float((i - half) * (i - half)) }
  let wanted = (spread - (size * size - 1) / 12) / (size * size) - 1.0 / 3, reach = Int((3 * wanted.squareRoot()).rounded(.up))
  // Cutting the ends off makes a bell narrower, so it starts out a little wider.
  var square = wanted, weights: [Float] = []
  for _ in 0..<6 {
    weights = (-reach...reach).map { exp(-Float($0 * $0) / (2 * square)) }; let sum = weights.reduce(0, +); weights = weights.map { $0 / sum }
    square *= wanted / weights.indices.reduce(0) { $0 + weights[$1] * Float(($1 - reach) * ($1 - reach)) }
  }
  // The curve between cells takes four of them.
  let x0 = cell(area.x) - 2, y0 = cell(area.y) - 2
  let cells = Area(x: x0, y: y0, width: cell(area.x + area.width - 1) + 3 - x0, height: cell(area.y + area.height - 1) + 3 - y0), wide = cells.grown(reach)
  let all = Area(x: wide.x * k, y: wide.y * k, width: wide.width * k, height: wide.height * k), line = lines(all)
  var means = Pixels(wide)
  means.data.withUnsafeMutableBufferPointer { to in let to = to.baseAddress!
    rows(wide.height, all.width * k) { row in spare(all.width) { from in
      let to = to + row * wide.width
      for j in 0..<k { line(all.y + row * k + j, from); var i = 0; for x in 0..<wide.width { var sum = SIMD4<Float>.zero; for _ in 0..<k { sum += from[i]; i += 1 }; to[x] += sum } }
      for x in 0..<wide.width { to[x] /= size * size }
    } }
  }
  let small = convolved(means, weights, cells)
  /// Which cell to begin with, and how much each of the four counts
  func curve(_ v: Int, _ first: Int) -> (Int, SIMD4<Float>) {
    let at = (Float(v) + 0.5) / size - 0.5, whole = at.rounded(.down), t = at - whole, u = 1 - t
    return (Int(whole) - 1 - first, SIMD4(u * u * u, 3 * t * t * t - 6 * t * t + 4, 3 * u * u * u - 6 * u * u + 4, t * t * t) / 6)
  }
  let across = (0..<area.width).map { curve(area.x + $0, x0) }, w = cells.width
  return Pixels(area) { (y: Int, to: UnsafeMutablePointer<SIMD4<Float>>) in
    let (from, up) = curve(y, y0)
    spare(w) { row in
      small.data.withUnsafeBufferPointer { let a = $0.baseAddress! + from * w; for x in 0..<w { row[x] = a[x] * up.x + a[x + w] * up.y + a[x + 2 * w] * up.z + a[x + 3 * w] * up.w } }
      across.withUnsafeBufferPointer { for x in 0..<area.width { let (i, k) = $0[x]; to[x] = row[i] * k.x + row[i + 1] * k.y + row[i + 2] * k.z + row[i + 3] * k.w } }
    }
  }
}
