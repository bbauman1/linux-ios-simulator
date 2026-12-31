import Foundation

// More filters of single colors: curves, tables, polynomials, the rest of the blend modes, and measures of a whole picture.

func three(_ v: CIVector) -> SIMD3<Float> { .init(Float(v.x), Float(v.y), Float(v.z)) }
func four(_ v: CIVector) -> SIMD4<Float> { .init(Float(v.x), Float(v.y), Float(v.z), Float(v.w)) }
private func plain(_ v: SIMD4<Float>) -> SIMD4<Float> { v.w > 0 ? SIMD4(v.x / v.w, v.y / v.w, v.z / v.w, v.w) : .zero }
private func seen(_ v: SIMD4<Float>) -> SIMD4<Float> { let p = plain(v); return keepAlpha(encoded(pointwiseMax(p, .zero)), v.w) }
private func unseen(_ v: SIMD4<Float>, _ alpha: Float) -> SIMD4<Float> { keepAlpha(linear(pointwiseMax(v, .zero)) * alpha, alpha) }
/// A color wheel's color. The hue goes from 0 to 1.
func hue(_ h: Float, _ s: Float, _ v: Float) -> SIMD3<Float> {
  let k = (h - h.rounded(.down)) * 6, f = k - k.rounded(.down), p = v * (1 - s), q = v * (1 - s * f), t = v * (1 - s * (1 - f))
  switch Int(k) { case 0: return .init(v, t, p); case 1: return .init(q, v, p); case 2: return .init(p, v, t); case 3: return .init(p, q, v); case 4: return .init(t, p, v); default: return .init(v, p, q) }
}
/// A table of colors with `n` steps for each of red, green and blue, red first. The colors are premultiplied floats.
/// The smallest table, which changes nothing
let sameColors: Data = {
  var corners: [SIMD4<Float>] = []
  for blue in 0...1 { for green in 0...1 { for red in 0...1 { corners.append(SIMD4<Float>(Float(red), Float(green), Float(blue), 1)) } } }
  return corners.withUnsafeBytes { Data($0) }
}()
/// Whether the color space of a table is one with a curve, like sRGB
private func isForTheEye(_ f: CIFilter) -> Bool {
  guard let space = f.value(forKey: "inputColorSpace"), CFGetTypeID(space as CFTypeRef) == CGColorSpace.typeID else { return false }
  let name = (space as! CGColorSpace).name as String? ?? ""; return !name.contains("Linear") && !name.contains("XYZ")
}
struct Cube {
  let n: Int, data: [SIMD4<Float>], eye: Bool
  init?(_ f: CIFilter, _ key: String) {
    guard let raw = f.value(forKey: key) as? Data ?? (f.value(forKey: key) as? NSData).map({ $0 as Data }) else { return nil }
    eye = isForTheEye(f); n = Int(f.number("inputCubeDimension")); guard n >= 2, raw.count >= n * n * n * 16 else { return nil }
    let count = n * n * n; data = raw.withUnsafeBytes { bytes in (0..<count).map { bytes.loadUnaligned(fromByteOffset: $0 * 16, as: SIMD4<Float>.self) } }
  }
  func at(_ c: SIMD4<Float>) -> SIMD4<Float> {
    let top = Float(n - 1); func place(_ v: Float) -> (Int, Float) { let t = min(max(v, 0), 1) * top, i = min(Int(t), n - 2); return (i, t - Float(i)) }
    let (r, a) = place(c.x), (g, b) = place(c.y), (l, d) = place(c.z)
    func one(_ i: Int, _ j: Int, _ k: Int) -> SIMD4<Float> { data[(k * n + j) * n + i] }
    func side(_ k: Int) -> SIMD4<Float> { mix(mix(one(r, g, k), one(r + 1, g, k), a), mix(one(r, g + 1, k), one(r + 1, g + 1, k), a), b) }
    return mix(side(l), side(l + 1), d)
  }
  /// The table holds amounts of light, unless a color space says that it holds colors as the eye sees them.
  func color(_ v: SIMD4<Float>) -> SIMD4<Float> { if eye { let s = seen(v), out = at(s); return unseen(plain(out), out.w * v.w) }; return at(plain(v)) * v.w }
}
/// A smooth line through points, which never turns back between two that rise
private func curve(_ points: [Spot], goesOn: Bool = false) -> (Float) -> Float {
  let p = points.sorted { $0.x < $1.x }, n = p.count, slopes = (0..<n - 1).map { i -> Float in let w = p[i + 1].x - p[i].x; return w > 0 ? (p[i + 1].y - p[i].y) / w : 0 }
  let turns = (0..<n).map { i -> Float in if i == 0 { return slopes[0] }; if i == n - 1 { return slopes[n - 2] }; let a = slopes[i - 1], b = slopes[i]; return a * b <= 0 ? 0 : 2 * a * b / (a + b) }
  return { x in
    if x <= p[0].x { return goesOn ? p[0].y + (x - p[0].x) * turns[0] : p[0].y }; if x >= p[n - 1].x { return goesOn ? p[n - 1].y + (x - p[n - 1].x) * turns[n - 1] : p[n - 1].y }
    let i = (p.firstIndex { $0.x > x } ?? n - 1) - 1, w = p[i + 1].x - p[i].x, t = (x - p[i].x) / w, u = 1 - t, a = p[i].y * u * u * (1 + 2 * t), b = turns[i] * w * t * u * u, c = p[i + 1].y * t * t * (3 - 2 * t), d = turns[i + 1] * w * t * t * u
    return a + b + c - d
  }
}
/// Light as three kinds of cells in the eye see it, close to Bradford's numbers
private let toEye: (SIMD3<Float>, SIMD3<Float>, SIMD3<Float>) = (.init(0.9941, 0.1604, -0.1545), .init(-0.6382, 1.5791, 0.0591), .init(0.0458, -0.0825, 1.0367))
/// White under a lamp of that many kelvin, which a tint moves across the line of all temperatures (Krystek's fit)
private func lamp(_ v: CIVector) -> SIMD3<Float> {
  func place(_ t: Double) -> (u: Double, v: Double) { ((0.860117757 + 1.54118254e-4 * t + 1.28641212e-7 * t * t) / (1 + 8.42420235e-4 * t + 7.08145163e-7 * t * t), (0.317398726 + 4.22806245e-5 * t + 4.20481691e-8 * t * t) / (1 - 2.89741816e-5 * t + 1.61456053e-7 * t * t)) }
  let t = min(max(Double(v.x), 1000), 40000), a = place(t), b = place(t * 1.001), du = b.u - a.u, dv = b.v - a.v, long = hypot(du, dv), tint = -Double(v.y) / 3000
  let u = a.u - dv / long * tint, w = a.v + du / long * tint, under = 2 * u - 8 * w + 4, x = 3 * u / under, y = max(2 * w / under, 1e-3), xyz = SIMD3(Float(x / y), 1, Float((1 - x - y) / y))
  return pointwiseMax(.init((toEye.0 * xyz).sum(), (toEye.1 * xyz).sum(), (toEye.2 * xyz).sum()), .init(repeating: 1e-3))
}

func addColors(_ all: inout [String: Recipe]) {
  all["CIToneCurve"] = onColor(["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 0.25, y: 0.25), "inputPoint2": CIVector(x: 0.5, y: 0.5), "inputPoint3": CIVector(x: 0.75, y: 0.75), "inputPoint4": CIVector(x: 1, y: 1), "inputExtrapolate": false]) { f in
    let c = curve((0..<5).map { f.spot("inputPoint\($0)") }, goesOn: f.number("inputExtrapolate") != 0)
    let steps = Steps { let s = encoded($0); return linear(pointwiseMax(.init(repeating: c(s.x)), .zero)) }
    return { v in
      let p = plain(v); if max(p.x, p.y, p.z) <= 1 { return keepAlpha(steps(p) * v.w, v.w) }
      let s = seen(v); return unseen(.init(c(s.x), c(s.y), c(s.z), 1), v.w)
    }
  }
  all["CIColorCurves"] = Recipe(["inputCurvesDomain": CIVector(x: 0, y: 1)], images: [kCIInputImageKey, "inputCurvesData", "inputColorSpace"]) { f in
    guard let image = f.image(), let data = f.value(forKey: "inputCurvesData") as? Data, data.count >= 24 else { return f.image() }
    let eye = isForTheEye(f)
    let n = data.count / 12, domain = f.spot("inputCurvesDomain"), all = data.withUnsafeBytes { b in (0..<n * 3).map { b.loadUnaligned(fromByteOffset: $0 * 4, as: Float.self) } }
    func at(_ v: Float, _ c: Int) -> Float { let t = min(max((v - domain.x) / max(domain.y - domain.x, 1e-6), 0), 1) * Float(n - 1), i = min(Int(t), n - 2), s = t - Float(i); return all[i * 3 + c] * (1 - s) + all[i * 3 + 3 + c] * s }
    return image.mapped { v in let s = eye ? seen(v) : plain(v), out = SIMD4(at(s.x, 0), at(s.y, 1), at(s.z, 2), 1); return eye ? unseen(out, v.w) : out * v.w }
  }
  for name in ["CIColorCube", "CIColorCubeWithColorSpace"] { all[name] = Recipe(["inputCubeDimension": 2, "inputExtrapolate": false, "inputCubeData": sameColors], images: name == "CIColorCube" ? [kCIInputImageKey] : [kCIInputImageKey, "inputColorSpace"]) { f in f.image()?.mapped({ f in guard let cube = Cube(f, "inputCubeData") else { return { $0 } }; return { cube.color($0) } }(f)) } }
  all["CIColorCubesMixedWithMask"] = Recipe(["inputCubeDimension": 2, "inputExtrapolate": false, "inputCube0Data": sameColors, "inputCube1Data": sameColors], images: [kCIInputImageKey, kCIInputMaskImageKey, "inputColorSpace"]) { f in
    guard let image = f.image(), let a = Cube(f, "inputCube0Data"), let b = Cube(f, "inputCube1Data"), let mask = f.image(kCIInputMaskImageKey) else { return f.image() }
    return image.blended(with: mask) { mix(a.color($0), b.color($0), min(max(brightness($1), 0), 1)) }.cropped(to: image.extent)
  }
  all["CIColorMap"] = Recipe(images: [kCIInputImageKey, "inputGradientImage"]) { f in
    guard let image = f.image(), let map = f.image("inputGradientImage"), !map.extent.isInfinite, map.extent.width >= 1 else { return f.image() }
    let row = Cache { map.render(Area(x: Int(map.extent.minX), y: Int(map.extent.minY), width: Int(map.extent.width), height: 1)).data }
    return image.mapped(later: { let row = row.value; return { v in let t = min(max(brightness(v), 0), 1) * Float(row.count - 1), i = min(Int(t), max(row.count - 2, 0)); return mix(row[i], row[min(i + 1, row.count - 1)], t - Float(i)) * v.w } })
  }
  func polynomial() -> Recipe {
    let same = CIVector(x: 0, y: 1, z: 0, w: 0)
    return onColor(["inputRedCoefficients": same, "inputGreenCoefficients": same, "inputBlueCoefficients": same, "inputAlphaCoefficients": same]) { f in
      let k = ["Red", "Green", "Blue", "Alpha"].map { four(f.vector("input\($0)Coefficients")) }
      return { v in let p = plain(v); func of(_ i: Int) -> Float { k[i].x + p[i] * (k[i].y + p[i] * (k[i].z + p[i] * k[i].w)) }; let a = of(3); return .init(of(0) * a, of(1) * a, of(2) * a, a) }
    }
  }
  all["CIColorPolynomial"] = polynomial()
  func first(_ i: Int) -> CIVector { CIVector(values: (0..<10).map { $0 == i ? 1 : 0 }) }
  all["CIColorCrossPolynomial"] = onColor(["inputRedCoefficients": first(0), "inputGreenCoefficients": first(1), "inputBlueCoefficients": first(2)]) { f in
    let k = ["Red", "Green", "Blue"].map { name in (0..<10).map { Float(f.vector("input\(name)Coefficients").value(at: $0)) } }
    return { v in let p = plain(v), r = p.x, g = p.y, b = p.z, terms = [r, g, b, r * r, g * g, b * b, r * g, g * b, b * r, 1]; func of(_ i: Int) -> Float { zip(k[i], terms).reduce(0) { $0 + $1.0 * $1.1 } }; return .init(of(0) * v.w, of(1) * v.w, of(2) * v.w, v.w) }
  }
  all["CITemperatureAndTint"] = onColor(["inputNeutral": CIVector(x: 6500, y: 0), "inputTargetNeutral": CIVector(x: 6500, y: 0)]) { f in
    // What was white in the first light becomes white in the second.
    let k = lamp(f.vector("inputTargetNeutral")) / lamp(f.vector("inputNeutral"))
    return { v in
      let e = SIMD3(0.44115 * v.x + 0.45176 * v.y + 0.04413 * v.z, 0.07374 * v.x + 0.90814 * v.y + 0.05498 * v.z, 0.02139 * v.x + 0.08094 * v.y + 0.98749 * v.z) * k
      return .init(2.47393 * e.x - 1.22691 * e.y - 0.04225 * e.z, -0.19862 * e.x + 1.20515 * e.y - 0.05822 * e.z, -0.03731 * e.x - 0.07220 * e.y + 1.01836 * e.z, v.w)
    }
  }
  all["CIWhitePointAdjust"] = onColor([kCIInputColorKey: CIColor.white]) { f in let k = f.color(kCIInputColorKey).light; return { SIMD4($0.x * k.x, $0.y * k.y, $0.z * k.z, $0.w) } }
  all["CIColorAbsoluteDifference"] = Recipe(images: [kCIInputImageKey, "inputImage2"]) { f in guard let a = f.image(), let b = f.image("inputImage2") else { return f.image() }; return a.blended(with: b) { a, b in var d = a - b; d = pointwiseMax(d, -d); d.w = min(a.w, b.w); return d } }
  all["CIConvertRGBtoLab"] = onColor(["inputNormalize": false]) { f in let short = f.number("inputNormalize") != 0; return { v in let l = lab(plain(v)); return short ? .init(l.x / 100, (l.y + 128) / 255, (l.z + 128) / 255, v.w) : .init(l.x, l.y, l.z, v.w) } }
  all["CIConvertLabToRGB"] = onColor(["inputNormalize": false]) { f in
    let short = f.number("inputNormalize") != 0
    return { v in
      let l = short ? v.x * 100 : v.x, a = short ? v.y * 255 - 128 : v.y, b = short ? v.z * 255 - 128 : v.z, y = (l + 16) / 116
      func back(_ t: Float) -> Float { t * t * t > 216 / 24389 ? t * t * t : (116 * t - 16) * 27 / 24389 }
      let X = back(y + a / 500) * 0.95047, Y = back(y), Z = back(y - b / 200) * 1.08883, red = 3.2404542 * X - 1.5371385 * Y - 0.4985314 * Z, green = -0.9692660 * X + 1.8760108 * Y + 0.0415560 * Z
      return .init(red * v.w, green * v.w, (0.0556434 * X - 0.2040259 * Y + 1.0572252 * Z) * v.w, v.w)
    }
  }
  // Heat and X-ray pictures: Apple's exact colors aren't public.
  // Each is a curve of the brightness as old television counts it, met at 17 points that were measured.
  func by(_ red: [Float], _ green: [Float], _ blue: [Float]) -> Recipe {
    func at(_ points: [Float], _ t: Float) -> Float { let p = t * Float(points.count - 1), i = min(Int(p), points.count - 2); return points[i] + (points[i + 1] - points[i]) * (p - Float(i)) }
    return onColor { _ in { v in let t = encoded(min(max(0.299 * v.x + 0.587 * v.y + 0.114 * v.z, 0), 1)); return .init(linear(at(red, t)), linear(at(green, t)), linear(at(blue, t)), v.w) } }
  }
  all["CIThermal"] = by([0.409, 0.411, 0.435, 0.537, 0.695, 0.846, 0.977, 1, 0.993, 1, 0.891, 0.646, 0.29, 0.351, 0.41, 0.348, 0.344], [0, 0, 0, 0, 0, 0.003, 0, 0.614, 0.813, 0.981, 1, 0.998, 1, 0.992, 1, 0.65, 0], [0.351, 0.355, 0.364, 0.435, 0.525, 0.583, 0.537, 0.471, 0.529, 0.583, 0.567, 0.536, 0.531, 0.801, 1, 0.979, 0.986])
  all["CIXRay"] = by([0.977, 0.975, 0.971, 0.965, 0.953, 0.937, 0.912, 0.881, 0.837, 0.782, 0.708, 0.613, 0.505, 0.286, 0, 0.012, 0], [0.986, 0.982, 0.979, 0.971, 0.959, 0.943, 0.918, 0.887, 0.844, 0.789, 0.717, 0.622, 0.518, 0.295, 0, 0.013, 0], [0.91, 0.907, 0.904, 0.895, 0.882, 0.866, 0.837, 0.802, 0.753, 0.688, 0.598, 0.488, 0.289, 0.067, 0, 0.001, 0])
  all["CIDocumentEnhancer"] = Recipe(["inputAmount": 1]) { f in
    // Paper turns white: each place is measured against the light around it.
    guard let image = f.image(), !image.extent.isInfinite else { return f.image() }
    let amount = min(max(f.number("inputAmount"), 0), 10), soft = image.clampedToExtent().blurred(Float(max(image.extent.width, image.extent.height)) / 30).cropped(to: image.extent)
    return image.blended(with: soft) { v, around in rgb(v) { c in let k = 1 / max(brightness(around), 0.05), white = min(c * k, 1); return c + (white * white * white - c) * min(amount, 1) } }
  }
  all["CIDither"] = Recipe([kCIInputIntensityKey: 0.1]) { f in
    guard let image = f.image() else { return nil }; let k = f.number(kCIInputIntensityKey)
    return image.placed { x, y, v in v + SIMD4(noise(x, y, 0) - 0.5, noise(x, y, 1) - 0.5, noise(x, y, 2) - 0.5, 0) * (k * v.w) }
  }
  all["CIPalettize"] = Recipe(["inputPerceptual": false], images: [kCIInputImageKey, "inputPaletteImage"]) { f in
    guard let image = f.image(), let palette = palette(f) else { return f.image() }
    return image.mapped(later: { let colors = palette.value; return { v in v.w == 0 || colors.isEmpty ? v : colors[nearest(plain(v), colors)] * v.w } })
  }
  all["CIPaletteCentroid"] = Recipe(["inputPerceptual": false], images: [kCIInputImageKey, "inputPaletteImage"]) { f in
    guard let image = f.image(), !image.extent.isInfinite, let palette = palette(f) else { return nil }; let count = Int(f.image("inputPaletteImage")!.extent.width)
    let found = Cache { () -> [SIMD4<Float>] in
      // For each color the middle of the pixels nearest to it, in x and y, and how many there are
      var sums = [SIMD4<Float>](repeating: .zero, count: count); let area = Area(image.extent), all = image.render(area), colors = palette.value; if colors.isEmpty { return sums }
      for y in area.y..<area.y + area.height { for x in area.x..<area.x + area.width { sums[nearest(plain(all.at(x, y)), colors)] += SIMD4(Float(x) + 0.5, Float(y) + 0.5, 0, 1) } }
      return sums.map { $0.w > 0 ? .init($0.x / $0.w, $0.y / $0.w, 0, $0.w / Float(area.width * area.height)) : .zero }
    }
    return CIImage(CGRect(x: 0, y: 0, width: count, height: 1)) { let row = found.value; return Pixels($0) { x, y in y == 0 && row.indices.contains(x) ? row[x] : .zero } }
  }

  // Blend modes
  all["CISubtractBlendMode"] = blend { b, s in max(b - s, 0) }
  all["CIDivideBlendMode"] = blend { b, s in s <= 0 ? (b <= 0 ? 0 : 1) : min(b / s, 1) }
  all["CILinearBurnBlendMode"] = blend { max($0 + $1 - 1, 0) }
  all["CILinearDodgeBlendMode"] = blend { min($0 + $1, 1) }
  all["CILinearLightBlendMode"] = blend { b, s in min(max(b + 2 * s - 1, 0), 1) }
  all["CIPinLightBlendMode"] = blend { b, s in s <= 0.5 ? min(b, 2 * s) : max(b, 2 * s - 1) }
  all["CIVividLightBlendMode"] = blend { b, s in s <= 0.5 ? (s <= 0 ? 0 : max(1 - (1 - b) / (2 * s), 0)) : (s >= 1 ? 1 : min(b / (2 * (1 - s)), 1)) }
  // Those that take the hue, the strength or the light of a color, as the PDF standard has them
  func light(_ c: SIMD3<Float>) -> Float { 0.3 * c.x + 0.59 * c.y + 0.11 * c.z }
  func strength(_ c: SIMD3<Float>) -> Float { c.max() - c.min() }
  func with(light l: Float, _ c: SIMD3<Float>) -> SIMD3<Float> {
    var c = c + (l - light(c)); let n = c.min(), x = c.max(); if n < 0, l > n { c = (c - l) * (l / (l - n)) + l }; if x > 1, x > l { c = (c - l) * ((1 - l) / (x - l)) + l }; return c
  }
  func with(strength s: Float, _ c: SIMD3<Float>) -> SIMD3<Float> { let r = strength(c); return r > 0 ? (c - c.min()) * (s / r) : .zero }
  func whole(_ mode: @escaping (SIMD3<Float>, SIMD3<Float>) -> SIMD3<Float>) -> Recipe {
    composite { s, b in
      if s.w == 0 { return b }; if b.w == 0 { return s }; let m = mode(SIMD3(b.x, b.y, b.z) / b.w, SIMD3(s.x, s.y, s.z) / s.w) * (s.w * b.w)
      var out = s * (1 - b.w) + b * (1 - s.w); out.x += m.x; out.y += m.y; out.z += m.z; out.w = s.w + b.w - s.w * b.w; return out
    }
  }
  all["CIHueBlendMode"] = whole { b, s in with(light: light(b), with(strength: strength(b), s)) }
  all["CISaturationBlendMode"] = whole { b, s in with(light: light(b), with(strength: strength(s), b)) }
  all["CIColorBlendMode"] = whole { b, s in with(light: light(b), s) }
  all["CILuminosityBlendMode"] = whole { b, s in with(light: light(s), b) }
  all["CIBlendWithRedMask"] = blendWithMask { $0.x }; all["CIBlendWithBlueMask"] = blendWithMask { $0.z }
  all["CIMix"] = Recipe(["inputAmount": 1], images: [kCIInputImageKey, kCIInputBackgroundImageKey]) { f in
    guard let top = f.image(), let below = f.image(kCIInputBackgroundImageKey) else { return f.image() }; let t = f.number("inputAmount"); return top.blended(with: below) { mix($1, $0, t) }
  }
  all["CISpotColor"] = onColor(["inputCenterColor1": CIColor(red: 0.0784, green: 0.0627, blue: 0.0706), "inputReplacementColor1": CIColor(red: 0.4392, green: 0.1922, blue: 0.1961), "inputCloseness1": 0.22, "inputContrast1": 0.98, "inputCenterColor2": CIColor(red: 0.5255, green: 0.3059, blue: 0.3451), "inputReplacementColor2": CIColor(red: 0.9137, green: 0.5608, blue: 0.5059), "inputCloseness2": 0.15, "inputContrast2": 0.98, "inputCenterColor3": CIColor(red: 0.9216, green: 0.4549, blue: 0.3333), "inputReplacementColor3": CIColor(red: 0.9098, green: 0.7529, blue: 0.6078), "inputCloseness3": 0.5, "inputContrast3": 0.99]) { f in
    let spots = (1...3).map { (f.color("inputCenterColor\($0)").light, f.color("inputReplacementColor\($0)").light, max(f.number("inputCloseness\($0)"), 0.001), min(max(f.number("inputContrast\($0)"), 0), 0.999)) }
    return { v in
      let p = plain(v); var sum = SIMD4<Float>.zero, share: Float = 0
      for (from, to, close, hard) in spots { let d = p - from, far = SIMD3(d.x, d.y, d.z), l = (far * far).sum().squareRoot() / close, t = min(max((1 - l) / (1 - hard), 0), 1); sum += to * t; share += t }
      if share == 0 { return .init(v.w, v.w, v.w, v.w) }; var out = mix(.one, sum / share, min(share, 1)) * v.w; out.w = v.w; return out
    }
  }
}
/// The colors of a palette, which is a picture of one row
private func palette(_ f: CIFilter) -> Cache<[SIMD4<Float>]>? {
  guard let image = f.image("inputPaletteImage"), !image.extent.isInfinite, image.extent.width >= 1 else { return nil }
  return Cache { image.render(Area(x: Int(image.extent.minX), y: Int(image.extent.minY), width: Int(image.extent.width), height: 1)).data }
}
private func nearest(_ v: SIMD4<Float>, _ colors: [SIMD4<Float>]) -> Int { var best = 0, far = Float.infinity; for (i, c) in colors.enumerated() { let d = c - v, l = (d * d).sum(); if l < far { (best, far) = (i, l) } }; return best }
/// The same number from 0 to 1 for a place every time
func noise(_ x: Int, _ y: Int, _ c: UInt32) -> Float {
  var h = UInt32(truncatingIfNeeded: x) &* 0x9E37_79B1 ^ UInt32(truncatingIfNeeded: y) &* 0x85EB_CA77 ^ c &* 0xC2B2_AE3D; h = (h ^ h >> 15) &* 0x2C1B_3C6D; h = (h ^ h >> 12) &* 0x297A_2D39; h ^= h >> 15; return Float(h >> 8) / Float(1 << 24)
}

func addMeasures(_ all: inout [String: Recipe]) {
  let part: [String: Any] = [kCIInputExtentKey: CIVector(x: 0, y: 0, z: 640, w: 80)]
  func pixels(_ f: CIFilter) -> [SIMD4<Float>] { guard let image = f.image() else { return [] }; let r = f.rect(kCIInputExtentKey).intersection(image.extent); return r.isNull || r.isEmpty ? [] : image.render(Area(r)).data }
  /// A picture `width` pixels wide and one high, counted once when it is first drawn
  func row(_ width: Int, _ make: @escaping () -> [SIMD4<Float>]) -> CIImage {
    let made = Cache(make); return CIImage(CGRect(x: 0, y: 0, width: width, height: 1)) { let row = made.value; return Pixels($0) { x, y in y == 0 && row.indices.contains(x) ? row[x] : .zero } }
  }
  func one(_ make: @escaping ([SIMD4<Float>]) -> SIMD4<Float>) -> Recipe { Recipe(part) { f in f.image() == nil ? nil : row(1) { let all = pixels(f); return [all.isEmpty ? .zero : make(all)] } } }
  all["CIAreaMaximumAlpha"] = one { $0.max { $0.w < $1.w }! }; all["CIAreaMinimumAlpha"] = one { $0.min { $0.w < $1.w }! }
  all["CIAreaMinMaxRed"] = one { all in .init(all.reduce(.infinity) { min($0, $1.x) }, all.reduce(-.infinity) { max($0, $1.x) }, 0, 1) }
  all["CIAreaAverageMaximumRed"] = one { all in .init(all.reduce(0) { $0 + $1.x } / Float(all.count), all.reduce(-.infinity) { max($0, $1.x) }, 0, 1) }
  all["CIAreaMinMax"] = Recipe(part) { f in f.image() == nil ? nil : row(2) { let all = pixels(f); return all.isEmpty ? [] : [all.reduce(all[0], { pointwiseMin($0, $1) }), all.reduce(all[0], { pointwiseMax($0, $1) })] } }
  func histogram(_ defaults: [String: Any], _ place: @escaping (CIFilter) -> (Float) -> Float) -> Recipe {
    Recipe(part.merging(defaults) { _, b in b }) { f in
      guard f.image() != nil else { return nil }; let n = min(max(Int(f.number("inputCount")), 1), 2048), k = f.number(kCIInputScaleKey), place = place(f)
      return row(n) { let all = pixels(f); var out = [SIMD4<Float>](repeating: .zero, count: n); for v in all { for c in 0..<4 { let t = place(v[c]); out[min(max(t.isFinite ? Int(t * Float(n)) : 0, 0), n - 1)][c] += 1 } }; return out.map { $0 * (k / Float(max(all.count, 1))) } }
    }
  }
  all["CIAreaHistogram"] = histogram(["inputCount": 64, kCIInputScaleKey: 1]) { _ in { $0 } }
  all["CIAreaAlphaWeightedHistogram"] = Recipe(part.merging(["inputCount": 64, kCIInputScaleKey: 1]) { _, b in b }) { f in
    guard f.image() != nil else { return nil }; let n = min(max(Int(f.number("inputCount")), 1), 2048), k = f.number(kCIInputScaleKey)
    return row(n) { let all = pixels(f); var out = [SIMD4<Float>](repeating: .zero, count: n), sum: Float = 0; for v in all where v.w > 0 { let p = plain(v); sum += v.w; for c in 0..<3 { out[min(max(Int(p[c] * Float(n)), 0), n - 1)][c] += v.w } }; return out.map { var v = $0 * (k / max(sum, 1e-6)); v.w = 1; return v } }
  }
  all["CIAreaLogarithmicHistogram"] = histogram(["inputCount": 64, kCIInputScaleKey: 1, "inputMinimumStop": -10, "inputMaximumStop": 4]) { f in let a = f.number("inputMinimumStop"), b = max(f.number("inputMaximumStop"), a + 0.001); return { $0 <= 0 ? 0 : (log2f($0) - a) / (b - a) } }
  func means(_ rows: Bool) -> Recipe {
    Recipe(part) { f in
      guard let image = f.image() else { return nil }; let r = f.rect(kCIInputExtentKey).intersection(image.extent); if r.isNull || r.isEmpty || r.isInfinite { return nil }
      let area = Area(r), n = rows ? area.height : area.width, made = Cache { () -> [SIMD4<Float>] in
        let all = image.render(area); var out = [SIMD4<Float>](repeating: .zero, count: n); for y in 0..<area.height { for x in 0..<area.width { out[rows ? y : x] += all.data[y * area.width + x] } }; return out.map { $0 / Float(rows ? area.width : area.height) }
      }
      return CIImage(CGRect(x: 0, y: 0, width: n, height: 1)) { let line = made.value; return Pixels($0) { x, y in y == 0 && line.indices.contains(x) ? line[x] : .zero } }  // the means of rows lie in a row too
    }
  }
  all["CIRowAverage"] = means(true); all["CIColumnAverage"] = means(false)
  all["CIHistogramDisplayFilter"] = Recipe(["inputHeight": 100, "inputHighLimit": 1, "inputLowLimit": 0]) { f in
    guard let image = f.image(), !image.extent.isInfinite else { return nil }; let high = Int(min(max(f.number("inputHeight"), 1), 200)), top = f.number("inputHighLimit"), low = f.number("inputLowLimit"), w = Int(image.extent.width)
    let row = Cache { image.render(Area(x: Int(image.extent.minX), y: Int(image.extent.minY), width: w, height: 1)).data }
    return CIImage(CGRect(x: 0, y: 0, width: w, height: high)) { let row = row.value, most = row.reduce(Float(0)) { max($0, $1.x, $1.y, $1.z) }; return Pixels($0) { x, y in
      guard row.indices.contains(x), y >= 0, y < high, most > 0 else { return .zero }; let level = (Float(y) + 0.5) / Float(high), v = row[x], spot = Float(x) / Float(max(w - 1, 1)), bar = spot >= low && spot <= top ? Float(1) : 0.4
      return .init(v.x / most > level ? bar : 0, v.y / most > level ? bar : 0, v.z / most > level ? bar : 0, 1)
    } }
  }
  all["CIColorThresholdOtsu"] = Recipe { f in
    // The level that splits the picture into the two most different halves
    guard let image = f.image(), !image.extent.isInfinite else { return nil }
    let level = Cache { () -> Float in
      var bins = [Double](repeating: 0, count: 256); let all = image.render(Area(image.extent)).data; for v in all { bins[Int(min(max(brightness(v), 0), 1) * 255)] += 1 }
      let sum = bins.enumerated().reduce(0) { $0 + Double($1.offset) * $1.element }, n = Double(all.count); var dark = 0.0, darkSum = 0.0, best = -1.0, at = 0
      for i in 0..<256 { dark += bins[i]; darkSum += Double(i) * bins[i]; if dark == 0 || dark == n { continue }; let d = darkSum / dark - (sum - darkSum) / (n - dark), v = dark * (n - dark) * d * d; if v > best { (best, at) = (v, i) } }
      return (Float(at) + 0.999) / 255
    }
    return image.mapped(later: { let level = level.value; return { v in rgb(v) { $0 > level ? 1 : 0 } } })
  }
  all["CIKMeans"] = Recipe(part.merging(["inputCount": 8, "inputPasses": 5, "inputPerceptual": false]) { a, _ in a }, images: [kCIInputImageKey, "inputMeans"]) { f in
    guard f.image() != nil else { return nil }; let start = f.image("inputMeans"), n = min(max(start.map { Int($0.extent.width) } ?? Int(f.number("inputCount")), 1), 128), passes = min(max(Int(f.number("inputPasses")), 0), 20)
    return row(n) {
      let all = pixels(f); if all.isEmpty { return [] }; let some = stride(from: 0, to: all.count, by: max(all.count / 40_000, 1)).map { all[$0] }
      var means = start.map { $0.render(Area($0.extent)).data } ?? { let sorted = some.sorted { brightness($0) < brightness($1) }; return (0..<n).map { sorted[(2 * $0 + 1) * sorted.count / (2 * n)] } }(), shares = [Float](repeating: 0, count: n)
      for pass in 0...passes {
        var sums = [SIMD4<Float>](repeating: .zero, count: n), counts = [Float](repeating: 0, count: n); for v in some { let i = nearest(v, means); sums[i] += v; counts[i] += 1 }
        shares = counts.map { $0 / Float(some.count) }; if pass < passes { for i in 0..<n where counts[i] > 0 { means[i] = sums[i] / counts[i] } }
      }
      return (0..<n).map { .init(means[$0].x, means[$0].y, means[$0].z, shares[$0]) }  // how common each is goes into the alpha
    }
  }
}
