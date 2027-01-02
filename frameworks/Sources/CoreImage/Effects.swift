import Foundation

// Blurs, edges, halftones and lights, pictures made from nothing, and transitions.
// Apple describes most of these only in words, so details such as the strength of an edge follow those words and not Apple's pixels.

private let middle = CIVector(x: 150, y: 150)
private func smooth(_ a: Float, _ b: Float, _ x: Float) -> Float { let t = min(max((x - a) / (b - a), 0), 1); return t * t * (3 - 2 * t) }
private func opaque(_ v: Float) -> SIMD4<Float> { .init(v, v, v, 1) }

extension CIImage {
  /// Each pixel is made from the ones up to `reach` away.
  func around(_ reach: Int, grow: Bool = false, _ make: @escaping (Pixels, Int, Int) -> SIMD4<Float>) -> CIImage {
    let render = render; return CIImage(grow ? extent.insetBy(dx: -CGFloat(reach), dy: -CGFloat(reach)) : extent) { area in let all = render(area.grown(reach)); return Pixels(area) { make(all, $0, $1) } }
  }
  /// Each pixel is the sum of others at the same places around it, each with its weight. A row at a time, which is many times faster than asking for each.
  func summed(_ spots: [(x: Int, y: Int, weight: Float)], grow: CGSize) -> CIImage {
    let render = render, wide = spots.map { abs($0.x) }.max() ?? 0, high = spots.map { abs($0.y) }.max() ?? 0
    return CIImage(extent.insetBy(dx: -grow.width, dy: -grow.height)) { area in
      let all = render(Area(x: area.x - wide, y: area.y - high, width: area.width + 2 * wide, height: area.height + 2 * high)), count = area.width
      return Pixels(area) { y, out in
        out.initialize(repeating: .zero, count: count)
        all.data.withUnsafeBufferPointer { data in
          for spot in spots {
            let from = data.baseAddress! + (y + spot.y - all.area.y) * all.area.width + area.x + spot.x - all.area.x, weight = spot.weight
            for x in 0..<count { out[x] += from[x] * weight }
          }
        }
      }
    }
  }
  /// The same where the edge pixels go on outside the picture
  func inside(_ reach: Int, _ make: @escaping (Pixels, Int, Int) -> SIMD4<Float>) -> CIImage { clampedToExtent().around(reach, make).cropped(to: extent) }
}
/// How steep the light is, to the right and up
private func slope(_ all: Pixels, _ x: Int, _ y: Int, _ value: (SIMD4<Float>) -> Float) -> Spot {
  func v(_ i: Int, _ j: Int) -> Float { value(all.at(x + i, y + j)) }
  return Spot(v(1, 1) + 2 * v(1, 0) + v(1, -1) - v(-1, 1) - 2 * v(-1, 0) - v(-1, -1), v(-1, 1) + 2 * v(0, 1) + v(1, 1) - v(-1, -1) - 2 * v(0, -1) - v(1, -1))
}

func addEffects(_ all: inout [String: Recipe]) {
  // Blurs
  func disc(_ image: CIImage, _ radius: Float, ring: Float = 0, width: Float = 0.1) -> CIImage {
    let r = min(max(radius, 0), 100), reach = Int(r.rounded(.up)); if reach == 0 { return image }
    var spots: [(Int, Int, Float)] = []; let step = max(reach / 12, 1)
    for y in stride(from: -reach, through: reach, by: step) { for x in stride(from: -reach, through: reach, by: step) { let l = Spot(Float(x), Float(y)).length; if l <= r { spots.append((x, y, l > r * (1 - width) ? 1 + ring * 4 : 1)) } } }
    let sum = spots.reduce(0) { $0 + $1.2 }; return image.summed(spots.map { ($0.0, $0.1, $0.2 / sum) }, grow: CGSize(width: reach, height: reach))
  }
  all["CIDiscBlur"] = Recipe([kCIInputRadiusKey: 8]) { f in f.image().map { disc($0, f.number(kCIInputRadiusKey)) } }
  all["CIBokehBlur"] = Recipe([kCIInputRadiusKey: 20, "inputRingAmount": 0, "inputRingSize": 0.1, "inputSoftness": 1]) { f in f.image().map { disc($0, f.number(kCIInputRadiusKey), ring: f.number("inputRingAmount"), width: f.number("inputRingSize")) } }
  // A bell curve along a line, three times as long as the radius on both sides
  all["CIMotionBlur"] = Recipe([kCIInputRadiusKey: 20, kCIInputAngleKey: 0]) { f in
    guard let image = f.image() else { return nil }
    let r = min(max(f.number(kCIInputRadiusKey), 0), 200), a = f.number(kCIInputAngleKey), way = Spot(cos(a), sin(a)), n = Int((3 * r).rounded(.up)); if n == 0 { return image }
    let weights = (-n...n).map { exp(-Float($0 * $0) / (2 * r * r)) }, sum = weights.reduce(0, +), wide = CGFloat((abs(way.x) * 3 * r).rounded(.up)), high = CGFloat((abs(way.y) * 3 * r).rounded(.up))
    // A place on the line lies between four pixels, and it's the same four for each pixel of the picture.
    var spots: [SIMD2<Int32>: Float] = [:]
    for i in -n...n {
      let p = way * Float(i), low = p.rounded(.down), t = p - low, w = weights[i + n] / sum, at = SIMD2<Int32>(low)
      for (x, y, k) in [(0, 0, (1 - t.x) * (1 - t.y)), (1, 0, t.x * (1 - t.y)), (0, 1, (1 - t.x) * t.y), (1, 1, t.x * t.y)] as [(Int32, Int32, Float)] where k > 1e-5 { spots[at &+ SIMD2(x, y), default: 0] += w * k }
    }
    return image.summed(spots.sorted { ($0.key.y, $0.key.x) < ($1.key.y, $1.key.x) }.map { (Int($0.key.x), Int($0.key.y), $0.value) }, grow: CGSize(width: wide, height: high))
  }
  // Mixed from pictures between the size it has and a larger one. The numbers fit a measurement of Apple's.
  all["CIZoomBlur"] = Recipe([kCIInputCenterKey: middle, "inputAmount": 20]) { f in
    guard let image = f.image() else { return nil }; let c = f.spot(kCIInputCenterKey), amount = max(f.number("inputAmount"), 0) / 100, steps = 24; if amount == 0 { return image }
    let sizes = (0...steps).map { i in exp(-2.05 * amount * Float(i) / Float(steps)) }, weights = (0...steps).map { i -> Float in let t = Float(i) / Float(steps) - 0.5; return exp(-t * t / 0.46) * (i == 0 || i == steps ? 0.5 : 1) }, sum = weights.reduce(0, +)
    let parts = sizes.map { k in image.warped { c + ($0 - c) * k }.render }, grow = CGFloat(exp(2.05 * amount)), e = image.extent, x = CGFloat(c.x), y = CGFloat(c.y)
    let large = CGRect(x: x + (e.minX - x) * grow, y: y + (e.minY - y) * grow, width: e.width * grow, height: e.height * grow)
    return CIImage(e.isInfinite ? e : e.union(large).integral) { area in var out = Pixels(area); for (part, w) in zip(parts, weights) { let one = part(area); for i in out.data.indices { out.data[i] += one.data[i] * (w / sum) } }; return out }
  }
  all["CIMaskedVariableBlur"] = Recipe([kCIInputRadiusKey: 5], images: [kCIInputImageKey, "inputMask"]) { f in
    // Mixed from four blurs, each twice as strong as the one before
    guard let image = f.image(), let mask = f.image("inputMask") else { return f.image() }; let r = f.number(kCIInputRadiusKey), wide = image.clampedToExtent()
    let parts = [image] + [Float(0.125), 0.25, 0.5, 1].map { wide.blurred(r * $0).cropped(to: image.extent) }, stops: [Float] = [0, 0.125, 0.25, 0.5, 1], renders = parts.map(\.render), m = mask.render
    return CIImage(image.extent) { area in let all = renders.map { $0(area) }, masks = m(area); return Pixels(area) { x, y in let t = min(max(brightness(masks.at(x, y)), 0), 1), i = min((stops.firstIndex { $0 >= t } ?? 4), 4); return i == 0 ? all[0].at(x, y) : mix(all[i - 1].at(x, y), all[i].at(x, y), (t - stops[i - 1]) / (stops[i] - stops[i - 1])) } }
  }
  all["CIMedianFilter"] = Recipe { f in f.image()?.inside(1) { all, x, y in var nine: [SIMD4<Float>] = []; for j in -1...1 { for i in -1...1 { nine.append(all.at(x + i, y + j)) } }; var out = SIMD4<Float>.zero; for c in 0..<4 { out[c] = nine.map { $0[c] }.sorted()[4] }; return out } }
  all["CINoiseReduction"] = Recipe(["inputNoiseLevel": 0.02, kCIInputSharpnessKey: 0.4]) { f in
    let level = max(f.number("inputNoiseLevel"), 0.0001), sharp = f.number(kCIInputSharpnessKey)
    // Small differences to the neighbours are noise and go, bigger ones are edges and get sharper.
    return f.image()?.inside(1) { all, x, y in let v = all.at(x, y); var sum = SIMD4<Float>.zero; for j in -1...1 { for i in -1...1 { sum += all.at(x + i, y + j) } }; let mean = sum / 9, d = brightness(v) - brightness(mean); return abs(d) < level ? keepAlpha(mean, v.w) : keepAlpha(pointwiseMax(v + (v - mean) * sharp, .zero), v.w) }
  }
  func box(_ least: Bool) -> Recipe {
    Recipe([kCIInputWidthKey: 5, "inputHeight": 5]) { f in
      let w = min(max(Int(f.number(kCIInputWidthKey)) / 2, 0), 100), h = min(max(Int(f.number("inputHeight")) / 2, 0), 100), pick: (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float> = least ? { pointwiseMin($0, $1) } : { pointwiseMax($0, $1) }
      return f.image()?.around(w, grow: true) { all, x, y in var v = all.at(x, y); for i in -w...w { v = pick(v, all.at(x + i, y)) }; return v }.around(h, grow: true) { all, x, y in var v = all.at(x, y); for i in -h...h { v = pick(v, all.at(x, y + i)) }; return v }
        .cropped(to: f.image()!.extent.insetBy(dx: CGFloat(least ? w : -w), dy: CGFloat(least ? h : -h)))
    }
  }
  all["CIMorphologyRectangleMaximum"] = box(false); all["CIMorphologyRectangleMinimum"] = box(true)
  all["CIMorphologyGradient"] = Recipe([kCIInputRadiusKey: 5]) { f in let r = Int(f.number(kCIInputRadiusKey)); guard let big = neighbours(f, r, { pointwiseMax($0, $1) }), let small = neighbours(f, r, { pointwiseMin($0, $1) }) else { return nil }; return big.blended(with: small) { keepAlpha(($0 - $1) / 2, $0.w) }.cropped(to: f.image()!.extent) }
  // Weights that the app gives, first the bottom left one
  func weights(_ name: String, _ w: Int, _ h: Int) {
    for colors in [false, true] {
      let own = CIVector(values: (0..<w * h).map { $0 == w * h / 2 ? 1 : 0 })
      all["CIConvolution\(colors ? "RGB" : "")\(name)"] = Recipe(["inputWeights": own, "inputBias": 0]) { f in
        let v = f.vector("inputWeights"), bias = f.number("inputBias"), k = (0..<w * h).map { Float(v.value(at: $0)) }, spots = k.indices.filter { k[$0] != 0 }.map { ($0 % w - w / 2, $0 / w - h / 2, k[$0]) }
        return f.image()?.around(max(w, h) / 2, grow: true) { all, x, y in var out = SIMD4<Float>.zero; for (i, j, k) in spots { out += all.at(x + i, y + j) * k }; let a = colors ? all.at(x, y).w : out.w + bias; return .init(out.x + bias * a, out.y + bias * a, out.z + bias * a, a) }
      }
    }
  }
  weights("3X3", 3, 3); weights("5X5", 5, 5); weights("7X7", 7, 7); weights("9Horizontal", 9, 1); weights("9Vertical", 1, 9)

  // Light
  func glow(_ dark: Bool) -> Recipe {
    Recipe([kCIInputRadiusKey: 10, kCIInputIntensityKey: 0.5]) { f in
      guard let image = f.image() else { return nil }; let k = f.number(kCIInputIntensityKey), soft = image.blurred(f.number(kCIInputRadiusKey))
      return image.blended(with: soft) { v, s in let other = dark ? pointwiseMin(v, s) : pointwiseMax(v, s); return keepAlpha(v + (other - v) * k, dark ? v.w : v.w + (max(v.w, s.w) - v.w) * k) }
    }
  }
  all["CIBloom"] = glow(false); all["CIGloom"] = glow(true)
  all["CIHighlightShadowAdjust"] = Recipe([kCIInputRadiusKey: 0, "inputShadowAmount": 0, "inputHighlightAmount": 1]) { f in
    guard let image = f.image() else { return nil }; let r = f.number(kCIInputRadiusKey), s = f.number("inputShadowAmount"), h = f.number("inputHighlightAmount"), soft = r > 0 ? image.clampedToExtent().blurred(r).cropped(to: image.extent) : image
    return image.blended(with: soft) { v, around in
      let t = encoded(min(max(brightness(around), 0), 1)), dark = pow(1 - t, 3), bright = pow(t, 3); let e = encoded(pointwiseMax(v, .zero)), up = (s > 0 ? e.squareRoot() - e : e) * (s * dark); return keepAlpha(linear(pointwiseMax(e + up - e * ((1 - h) * bright * 0.35), .zero)), v.w)
    }
  }
  all["CIVignetteEffect"] = Recipe([kCIInputCenterKey: middle, kCIInputRadiusKey: 150, kCIInputIntensityKey: 1, "inputFalloff": 0.5]) { f in
    let c = f.spot(kCIInputCenterKey), r = max(f.number(kCIInputRadiusKey), 0.01), k = f.number(kCIInputIntensityKey), fall = max(f.number("inputFalloff"), 0.01)
    return f.image()?.around(0) { all, x, y in let l = (Spot(Float(x) + 0.5, Float(y) + 0.5) - c).length / r, d = smooth(1 - fall * 0.5, 1 + fall, l); return rgb(all.at(x, y)) { max($0 * (1 - k * d), 0) } }
  }
  all["CISpotLight"] = Recipe(["inputLightPosition": CIVector(x: 400, y: 600, z: 150), "inputLightPointsAt": CIVector(x: 200, y: 200, z: 0), kCIInputBrightnessKey: 3, "inputConcentration": 0.1, kCIInputColorKey: CIColor.white]) { f in
    let at = three(f.vector("inputLightPosition")), to = three(f.vector("inputLightPointsAt")), k = f.number(kCIInputBrightnessKey), narrow = max(f.number("inputConcentration"), 0.001), color = f.color(kCIInputColorKey).light
    func unit(_ v: SIMD3<Float>) -> SIMD3<Float> { let l = (v * v).sum().squareRoot(); return l > 0 ? v / l : v }; let way = unit(to - at)
    return f.image()?.around(0) { all, x, y in let v = all.at(x, y), ray = unit(SIMD3(Float(x) + 0.5, Float(y) + 0.5, 0) - at), aim = max((ray * way).sum(), 0), l = pow(aim, 1 / narrow) * max(-ray.z, 0) * k; return .init(v.x * color.x * l, v.y * color.y * l, v.z * color.z * l, v.w) }
  }

  // Edges
  func edges(_ all: Pixels, _ x: Int, _ y: Int) -> Float {
    func v(_ i: Int, _ j: Int) -> Float { min(max(brightness(all.at(x + i, y + j)), 0), 1) }
    let corners = encoded(SIMD4(v(1, 1), v(1, -1), v(-1, 1), v(-1, -1))), sides = encoded(SIMD4(v(1, 0), v(-1, 0), v(0, 1), v(0, -1)))
    return Spot(corners.x + 2 * sides.x + corners.y - corners.z - 2 * sides.y - corners.w, corners.z + 2 * sides.z + corners.x - corners.w - 2 * sides.w - corners.y).length
  }
  all["CISobelGradients"] = Recipe { f in f.image()?.inside(1) { all, x, y in
    // The color that changes the most decides.
    var g = slope(all, x, y) { $0.x }; for next in [slope(all, x, y) { $0.y }, slope(all, x, y) { $0.z }] where next.x * next.x + next.y * next.y > g.x * g.x + g.y * g.y { g = next }
    return .init(g.x, g.y, 0, 1)
  } }
  all["CIGaborGradients"] = Recipe { f in f.image()?.inside(2) { all, x, y in func v(_ i: Int, _ j: Int) -> Float { brightness(all.at(x + i, y + j)) }; return .init((v(1, 0) - v(-1, 0)) * 0.6 + (v(2, 0) - v(-2, 0)) * 0.2, (v(0, 1) - v(0, -1)) * 0.6 + (v(0, 2) - v(0, -2)) * 0.2, 0, 1) } }
  all["CIEdgeWork"] = Recipe([kCIInputRadiusKey: 3]) { f in
    guard let image = f.image() else { return nil }; let r = max(f.number(kCIInputRadiusKey), 0.1), wide = image.clampedToExtent(), one = wide.blurred(r * 0.5), two = wide.blurred(r)
    return one.blended(with: two) { a, b in let d = abs(brightness(a) - brightness(b)) * 12, v = min(d, 1); return .init(v, v, v, v) }.cropped(to: image.extent)
  }
  all["CILineOverlay"] = Recipe(["inputNRNoiseLevel": 0.07, "inputNRSharpness": 0.71, "inputEdgeIntensity": 1, "inputThreshold": 0.1, kCIInputContrastKey: 50]) { f in
    let k = f.number("inputEdgeIntensity"), from = f.number("inputThreshold"), hard = max(f.number(kCIInputContrastKey), 0.1); guard let image = f.image() else { return nil }
    return image.clampedToExtent().blurred(max(f.number("inputNRNoiseLevel") * 10, 0.1)).around(1) { all, x, y in let e = edges(all, x, y) * k * 0.25, a = min(max((e - from) * hard * 0.2, 0), 1); return .init(0, 0, 0, a) }.cropped(to: image.extent)
  }
  all["CICannyEdgeDetector"] = Recipe(["inputGaussianSigma": 1.6, "inputPerceptual": false, "inputThresholdHigh": 0.05, "inputThresholdLow": 0.02, "inputHysteresisPasses": 1]) { f in
    guard let image = f.image() else { return nil }
    let low = f.number("inputThresholdLow"), high = f.number("inputThresholdHigh"), eye = f.number("inputPerceptual") != 0, passes = min(max(Int(f.number("inputHysteresisPasses")), 0), 20)
    func value(_ v: SIMD4<Float>) -> Float { let b = brightness(v); return eye ? encoded(min(max(b, 0), 1)) : b }
    let thin = image.clampedToExtent().blurred(f.number("inputGaussianSigma")).around(2) { all, x, y in
      // An edge is where it is steepest along its own way up: 1 for a sure one, half for a doubtful one
      let g = slope(all, x, y, value) / 4, l = g.length; if l < low || l == 0 { return .zero }
      let i = Int((g.x / l).rounded()), j = Int((g.y / l).rounded()), a = slope(all, x + i, y + j, value).length / 4, b = slope(all, x - i, y - j, value).length / 4; return l >= a && l > b ? opaque(l >= high ? 1 : 0.5) : .zero
    }
    var out = thin; for _ in 0..<passes { out = out.around(1) { all, x, y in let v = all.at(x, y); if v.x != 0.5 { return v }; for j in -1...1 { for i in -1...1 where all.at(x + i, y + j).x == 1 { return opaque(1) } }; return v } }
    return out.mapped { opaque($0.x == 1 ? 1 : 0) }.cropped(to: image.extent)
  }
  all["CIComicEffect"] = Recipe { f in
    guard let image = f.image() else { return nil }
    return image.inside(1) { all, x, y in
      let v = all.at(x, y); if v.w == 0 { return v }; let ink = 1 - min(max((edges(all, x, y) - 0.35) * 4, 0), 1), u = Spot(Float(x), Float(y)).turned(.pi / 4) / 6, dot = (Spot(u.x - u.x.rounded(), u.y - u.y.rounded())).length, dark = 1 - encoded(min(max(brightness(v), 0), 1))
      let dotted: Float = dark > 0.25 && dot < dark * 0.62 ? 0.55 : 1; return keepAlpha(linear((encoded(pointwiseMin(pointwiseMax(v, .zero), .one)) * 5).rounded(.toNearestOrAwayFromZero) / 5) * (ink * dotted), v.w)
    }
  }
  // Surfaces
  all["CIHeightFieldFromMask"] = Recipe([kCIInputRadiusKey: 10]) { f in
    guard let image = f.image() else { return nil }; let r = max(f.number(kCIInputRadiusKey), 0.1)
    return image.blended(with: image.blurred(r / 2)) { v, s in let inside = min(max(brightness(v), 0), 1), h = max(brightness(s) * 2 - 1, 0) * inside; return opaque((1 - (1 - h) * (1 - h)).squareRoot()) }.cropped(to: image.extent)
  }
  all["CIShadedMaterial"] = Recipe([kCIInputScaleKey: 10], images: [kCIInputImageKey, "inputShadingImage"]) { f in
    guard let image = f.image(), let ball = f.image("inputShadingImage"), !ball.extent.isInfinite else { return f.image() }; let k = f.number(kCIInputScaleKey), e = ball.extent, sheet = Cache { ball.render(Area(e)) }
    return image.inside(1) { all, x, y in let g = slope(all, x, y, brightness) / 8 * k, l = (1 + (g * g).sum()).squareRoot(), n = Spot(-g.x / l, -g.y / l); return sheet.value.near(Float(e.midX) + n.x * Float(e.width) / 2 * 0.99, Float(e.midY) + n.y * Float(e.height) / 2 * 0.99) * all.at(x, y).w }
  }
  all["CIDepthOfField"] = Recipe(["inputPoint0": CIVector(x: 0, y: 300), "inputPoint1": CIVector(x: 300, y: 300), kCIInputSaturationKey: 1.5, "inputUnsharpMaskRadius": 2.5, "inputUnsharpMaskIntensity": 0.5, kCIInputRadiusKey: 6]) { f in
    guard let image = f.image() else { return nil }; let a = f.spot("inputPoint0"), b = f.spot("inputPoint1"), r = f.number(kCIInputRadiusKey), s = f.number(kCIInputSaturationKey), soft = image.clampedToExtent().blurred(r).cropped(to: image.extent).render, sharp = image.render
    let way = b - a, size = max(way.length, 0.001), band = Float(image.extent.isInfinite ? 600 : image.extent.height) * 0.12
    return CIImage(image.extent) { area in let near = sharp(area), far = soft(area); return Pixels(area) { x, y in
      let p = Spot(Float(x), Float(y)) - a, d = abs(p.x * way.y - p.y * way.x) / size, v = near.at(x, y), grey = brightness(v); return mix(rgb(v) { max(grey + ($0 - grey) * s, 0) }, far.at(x, y), smooth(band, band * 2.5, d))
    } }
  }

  // Cells and dots
  func cells(_ f: CIFilter, _ size: Float, _ pick: @escaping (Spot) -> (Spot, Bool)) -> CIImage? {
    f.image().map { image in image.around(Int(size) + 2) { all, x, y in let (p, shown) = pick(Spot(Float(x) + 0.5, Float(y) + 0.5)); return shown ? all.near(p.x, p.y) : .zero } }
  }
  all["CIHexagonalPixellate"] = Recipe([kCIInputCenterKey: middle, kCIInputScaleKey: 8]) { f in
    let c = f.spot(kCIInputCenterKey), s = max(f.number(kCIInputScaleKey), 1), w = s * Float(3).squareRoot(), h = s * 3
    return cells(f, 2 * s) { p in func near(_ o: Spot) -> Spot { let q = p - c - o; return c + o + Spot((q.x / w).rounded() * w, (q.y / h).rounded() * h) }; let a = near(.zero), b = near(Spot(w / 2, h / 2)); return ((p - a).length <= (p - b).length ? a : b, true) }
  }
  all["CIPointillize"] = Recipe([kCIInputCenterKey: middle, kCIInputRadiusKey: 20]) { f in
    let c = f.spot(kCIInputCenterKey), r = max(f.number(kCIInputRadiusKey), 1)
    guard let image = f.image() else { return nil }
    return image.around(Int(2 * r) + 2) { all, x, y in
      let p = Spot(Float(x) + 0.5, Float(y) + 0.5), q = (p - c) / r, i = Int(q.x.rounded(.down)), j = Int(q.y.rounded(.down)); var best = p, far = Float.infinity
      for v in j - 1...j + 1 { for u in i - 1...i + 1 { let o = c + Spot(Float(u) + noise(u, v, 1), Float(v) + noise(u, v, 2)) * r, l = (p - o).length; if l < far { (best, far) = (o, l) } } }
      return mix(all.near(best.x, best.y), .one, smooth(r * 0.5, r * 0.5 + 1, far))
    }
  }
  func screen(_ more: [String: Any] = [:], _ level: @escaping (Spot) -> Float) -> Recipe {
    Recipe([kCIInputCenterKey: middle, kCIInputWidthKey: 6, kCIInputSharpnessKey: 0.7].merging(more) { _, b in b }) { f in
      let c = f.spot(kCIInputCenterKey), w = max(f.number(kCIInputWidthKey), 1), a = f.number(kCIInputAngleKey), hard = 1 / max(1 - min(f.number(kCIInputSharpnessKey), 0.99), 0.01)
      return f.image()?.around(0) { all, x, y in let v = all.at(x, y), t = encoded(min(max(brightness(v), 0), 1)), l = level((Spot(Float(x) + 0.5, Float(y) + 0.5) - c).turned(-a) / w); let g = min(max((t - l) * hard + 0.5, 0), 1) * v.w; return .init(g, g, g, v.w) }
    }
  }
  func wave(_ v: Float) -> Float { 0.5 + 0.5 * cos(2 * .pi * v) }
  let turned: [String: Any] = [kCIInputAngleKey: 0]
  all["CIDotScreen"] = screen(turned) { 0.5 + 0.25 * (cos(2 * .pi * $0.x) + cos(2 * .pi * $0.y)) }; all["CILineScreen"] = screen(turned) { wave($0.y) }; all["CICircularScreen"] = screen { wave($0.length) }
  all["CIHatchedScreen"] = screen(turned) { max(wave($0.x), wave($0.y)) * 0.5 + min(wave($0.x), wave($0.y)) * 0.5 }
  all["CICMYKHalftone"] = Recipe([kCIInputCenterKey: middle, kCIInputWidthKey: 6, kCIInputSharpnessKey: 0.7, kCIInputAngleKey: 0, "inputGCR": 1, "inputUCR": 0.5]) { f in
    // Four inks, each on a grid of its own angle: 15, 75, 0 and 45 degrees
    let c = f.spot(kCIInputCenterKey), w = max(f.number(kCIInputWidthKey), 1), a = f.number(kCIInputAngleKey), hard = 1 / max(1 - min(f.number(kCIInputSharpnessKey), 0.99), 0.01), black = f.number("inputGCR"), less = f.number("inputUCR"), angles: [Float] = [.pi / 12, 5 * .pi / 12, 0, .pi / 4]
    return f.image()?.around(0) { all, x, y in
      let v = all.at(x, y); if v.w == 0 { return v }; let p = Spot(Float(x) + 0.5, Float(y) + 0.5) - c
      var ink = SIMD4(1 - encoded(min(max(v.x / v.w, 0), 1)), 1 - encoded(min(max(v.y / v.w, 0), 1)), 1 - encoded(min(max(v.z / v.w, 0), 1)), 0); let k = min(ink.x, ink.y, ink.z); ink.w = k * black * k; let cut = ink.w * (0.5 + less * 0.5); ink.x -= cut; ink.y -= cut; ink.z -= cut
      func dots(_ i: Int) -> Float { let q = p.turned(a + angles[i]) / w; return min(max((ink[i] - (0.5 - 0.25 * (cos(2 * .pi * q.x) + cos(2 * .pi * q.y)))) * hard + 0.5, 0), 1) }
      let b = 1 - dots(3); return .init((1 - dots(0)) * b * v.w, (1 - dots(1)) * b * v.w, (1 - dots(2)) * b * v.w, v.w)
    }
  }
}

func addGenerators(_ all: inout [String: Recipe]) {
  let blackAndWhite: [String: Any] = ["inputColor0": CIColor.white, "inputColor1": CIColor.black], box: [String: Any] = [kCIInputExtentKey: CIVector(x: 0, y: 0, z: 100, w: 100)]
  func made(_ defaults: [String: Any], _ extent: ((CIFilter) -> CGRect)? = nil, _ make: @escaping (CIFilter) -> (Spot) -> SIMD4<Float>) -> Recipe {
    Recipe(defaults, images: []) { f in let color = make(f); return CIImage(extent?(f) ?? .infinite) { Pixels($0) { x, y in color(Spot(Float(x) + 0.5, Float(y) + 0.5)) } } }
  }
  all["CIRandomGenerator"] = Recipe(images: []) { _ in CIImage(.infinite) { Pixels($0) { x, y in let a = noise(x, y, 3); return .init(noise(x, y, 0) * a, noise(x, y, 1) * a, noise(x, y, 2) * a, a) } } }
  all["CIStripesGenerator"] = made(blackAndWhite.merging([kCIInputCenterKey: middle, kCIInputWidthKey: 80, kCIInputSharpnessKey: 1]) { a, _ in a }) { f in
    let c = f.spot(kCIInputCenterKey).x, w = max(f.number(kCIInputWidthKey), 0.5), a = f.color("inputColor0").premultiplied, b = f.color("inputColor1").premultiplied, soft = max((1 - f.number(kCIInputSharpnessKey)) * w / 2, 0.5)
    return { p in let t = (p.x - c) / (2 * w), u = (t - t.rounded(.down)) * 2 * w; return mix(b, a, min(max(min(u, w - u) / soft * 0.5 + 0.5, 0), 1) * (u < w + soft ? 1 : 0) + max(0, min(1, (u - 2 * w) / soft * 0.5 + 0.5))) }
  }
  all["CIGaussianGradient"] = made([kCIInputCenterKey: middle, "inputColor0": CIColor.white, "inputColor1": CIColor.clear, kCIInputRadiusKey: 300]) { f in
    let c = f.spot(kCIInputCenterKey), r = max(f.number(kCIInputRadiusKey), 0.01), a = f.color("inputColor0").premultiplied, b = f.color("inputColor1").premultiplied; return { p in let t = min((p - c).length / r, 1); return mix(b, a, (1 - t * t) * (1 - t * t) * exp(-t * t)) }
  }
  all["CISmoothLinearGradient"] = made(blackAndWhite.merging(["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 200, y: 200)]) { a, _ in a }) { f in
    let p0 = f.spot("inputPoint0"), way = f.spot("inputPoint1") - p0, size = max((way * way).sum(), 1e-6), a = f.color("inputColor0").premultiplied, b = f.color("inputColor1").premultiplied; return { mix(a, b, smooth(0, 1, (($0 - p0) * way).sum() / size)) }
  }
  all["CIHueSaturationValueGradient"] = made([ "inputValue": 1, kCIInputRadiusKey: 300, "inputSoftness": 1, "inputDither": 1], { f in let r = CGFloat(f.number(kCIInputRadiusKey)); return CGRect(x: 0, y: 0, width: 2 * r, height: 2 * r) }) { f in
    let v = f.number("inputValue"), r = max(f.number(kCIInputRadiusKey), 0.5), soft = max(f.number("inputSoftness"), 0.01)
    return { p in let d = p - Spot(r, r), l = d.length, a = min(max((r - l) / soft, 0), 1), c = hue(atan2(d.y, d.x) / (2 * .pi) + 1, min(l / r, 1), v); return .init(linear(c.x) * a, linear(c.y) * a, linear(c.z) * a, a) }
  }
  /// How far outside a rectangle with round corners a place is, less than zero inside
  func outside(_ r: CGRect, _ radius: Float) -> (Spot) -> Float {
    let c = Spot(Float(r.midX), Float(r.midY)), k = min(max(radius, 0), Float(min(r.width, r.height)) / 2), h = Spot(Float(r.width) / 2 - k, Float(r.height) / 2 - k)
    return { p in let d = p - c, q = Spot(abs(d.x), abs(d.y)) - h; return pointwiseMax(q, .zero).length + min(max(q.x, q.y), 0) - k }
  }
  all["CIRoundedRectangleGenerator"] = made(box.merging([kCIInputRadiusKey: 10, "inputSmoothness": 0, kCIInputColorKey: CIColor.white]) { a, _ in a }, { $0.rect(kCIInputExtentKey) }) { f in let far = outside(f.rect(kCIInputExtentKey), f.number(kCIInputRadiusKey)), c = f.color(kCIInputColorKey).premultiplied; return { c * min(max(0.5 - far($0), 0), 1) } }
  all["CIRoundedRectangleStrokeGenerator"] = made(box.merging([kCIInputRadiusKey: 10, "inputSmoothness": 0, kCIInputWidthKey: 10, kCIInputColorKey: CIColor.white]) { a, _ in a }, { $0.rect(kCIInputExtentKey).insetBy(dx: -CGFloat($0.number(kCIInputWidthKey) / 2), dy: -CGFloat($0.number(kCIInputWidthKey) / 2)) }) { f in
    let far = outside(f.rect(kCIInputExtentKey), f.number(kCIInputRadiusKey)), c = f.color(kCIInputColorKey).premultiplied, w = f.number(kCIInputWidthKey) / 2; return { c * min(max(w + 0.5 - abs(far($0)), 0), 1) }
  }
  for name in ["CIBlurredRectangleGenerator", "CIBlurredRoundedRectangleGenerator"] {
    all[name] = made(box.merging(["inputSigma": 10, kCIInputColorKey: CIColor.white].merging(name.contains("Rounded") ? [kCIInputRadiusKey: 10, "inputSmoothness": 0] : [:]) { a, _ in a }) { a, _ in a }, { $0.rect(kCIInputExtentKey).insetBy(dx: -CGFloat($0.number("inputSigma") * 3), dy: -CGFloat($0.number("inputSigma") * 3)) }) { f in
      let r = f.rect(kCIInputExtentKey), s = max(f.number("inputSigma"), 0.01), c = f.color(kCIInputColorKey).premultiplied, k = 1 / (s * Float(2).squareRoot()), corner = f.number(kCIInputRadiusKey), far = outside(r, corner); func across(_ v: Float, _ a: CGFloat, _ b: CGFloat) -> Float { (erff((v - Float(a)) * k) - erff((v - Float(b)) * k)) / 2 }
      return { p in corner > 0 ? c * ((1 - erff(far(p) * k)) / 2) : c * (across(p.x, r.minX, r.maxX) * across(p.y, r.minY, r.maxY)) }
    }
  }
  // Lights
  all["CIStarShineGenerator"] = made([kCIInputCenterKey: middle, kCIInputColorKey: CIColor(red: 1, green: 0.8, blue: 0.6), kCIInputRadiusKey: 50, "inputCrossScale": 15, "inputCrossAngle": 0.6, "inputCrossOpacity": -2, "inputCrossWidth": 2.5, "inputEpsilon": -2]) { f in
    let c = f.spot(kCIInputCenterKey), r = max(f.number(kCIInputRadiusKey), 0.1), color = f.color(kCIInputColorKey).light, long = r * max(f.number("inputCrossScale"), 0.1) / 4, a = f.number("inputCrossAngle"), w = max(f.number("inputCrossWidth"), 0.1), k = min(exp(f.number("inputCrossOpacity") / 2) * 2, 1)
    return { p in let d = p - c, q = d.turned(-a), l = d.length; func ray(_ u: Float, _ v: Float) -> Float { exp(-abs(v) / w) * exp(-abs(u) / long) }; let t = min(exp(-l * l / (r * r) * 4) * 1.4 + (ray(q.x, q.y) + ray(q.y, q.x)) * k, 1); return mix(color, .one, t * t) * t }
  }
  all["CISunbeamsGenerator"] = made([kCIInputCenterKey: middle, kCIInputColorKey: CIColor(red: 1, green: 0.5, blue: 0), "inputSunRadius": 40, "inputMaxStriationRadius": 2.58, "inputStriationStrength": 0.5, "inputStriationContrast": 1.375, kCIInputTimeKey: 0]) { f in beams(f, f.number("inputSunRadius"), f.number(kCIInputTimeKey)) }
  all["CILenticularHaloGenerator"] = made([kCIInputCenterKey: middle, kCIInputColorKey: CIColor(red: 1, green: 0.9, blue: 0.8), "inputHaloRadius": 70, "inputHaloWidth": 87, "inputHaloOverlap": 0.77, "inputStriationStrength": 0.5, "inputStriationContrast": 1, kCIInputTimeKey: 0]) { f in
    let c = f.spot(kCIInputCenterKey), r = f.number("inputHaloRadius"), w = max(f.number("inputHaloWidth"), 0.1), over = f.number("inputHaloOverlap"), k = f.number("inputStriationStrength"), hard = f.number("inputStriationContrast"), time = f.number(kCIInputTimeKey), color = f.color(kCIInputColorKey).light
    return { p in let d = p - c, l = d.length, line = 1 - k * 0.5 * (1 - streaks(atan2(d.y, d.x), time, hard)); func ring(_ at: Float) -> Float { let t = (l - r - at * w * (1 - over) * 0.5) / w * 2; return max(1 - t * t, 0) }; let v = SIMD4(ring(1), ring(0), ring(-1), 0) * color * line; return .init(v.x, v.y, v.z, min(max(v.x, v.y, v.z), 1)) }
  }
  all["CICode128BarcodeGenerator"] = Recipe(["inputQuietSpace": 10, "inputBarcodeHeight": 32], images: ["inputMessage"]) { f in
    guard let data = f.value(forKey: "inputMessage") as? Data ?? (f.value(forKey: "inputMessage") as? NSData).map({ $0 as Data }), let bars = code128([UInt8](data)) else { return nil }
    let quiet = min(max(Int(f.number("inputQuietSpace")), 0), 100), high = min(max(Int(f.number("inputBarcodeHeight")), 1), 500), w = bars.count + 2 * quiet, h = high + 2 * quiet
    return CIImage(CGRect(x: 0, y: 0, width: w, height: h)) { Pixels($0) { x, y in x < 0 || y < 0 || x >= w || y >= h ? .zero : opaque(y >= quiet && y < quiet + high && bars.indices.contains(x - quiet) && bars[x - quiet] ? 0 : 1) } }.samplingNearest()
  }
}
/// Rays of different strength around a light, from 0 to 1
private func streaks(_ angle: Float, _ time: Float, _ contrast: Float) -> Float { let n: Float = 90, t = (angle / (2 * .pi) + 1) * n, i = Int(t.rounded(.down)), s = t - t.rounded(.down), k = Int(time * 10); func one(_ i: Int) -> Float { noise(i % Int(n), k, 7) }; return min(max((one(i) * (1 - s) + one(i + 1) * s - 0.5) * contrast + 0.5, 0), 1) }
private func beams(_ f: CIFilter, _ radius: Float, _ time: Float) -> (Spot) -> SIMD4<Float> {
  let c = f.spot(kCIInputCenterKey), r = max(radius, 0.01), far = max(f.number("inputMaxStriationRadius"), 0.1), k = f.number("inputStriationStrength"), hard = f.number("inputStriationContrast"), color = f.color(kCIInputColorKey).light
  return { p in let d = p - c, l = d.length / r, sun = min(max(2 - l, 0), 1), halo = 1 / (1 + max(l - 1, 0) * max(l - 1, 0)), ray = k * streaks(atan2(d.y, d.x), time, hard) * max(1 - l / (far * 2), 0), t = min(max(sun, halo * 0.7) + ray, 1); return mix(color, .one, sun * sun) * t }
}
/// The bars of a text, one for each unit of width. Digits in pairs take half the room.
func code128(_ text: [UInt8]) -> [Bool]? {
  guard !text.isEmpty, text.allSatisfy({ $0 < 128 }) else { return nil }
  let widths = "212222222122222221121223121322131222122213122312132212221213221312231212112232122132122231113222123122123221223211221132221231213212223112312131311222321122321221312212322112322211212123212321232121111323131123131321112313132113132311211313231113231311112133112331132131113123113321133121313121211331231131213113213311213131311123311321331121312113312311332111314111221411431111111224111422121124121421141122141221112214112412122114122411142112142211241211221114413111241112134111111242121142121241114212124112124211411212421112421211212141214121412121111143111341131141114113114311411113411311113141114131311141411131211412211214211232".map { Int(String($0))! }
  func digits(_ i: Int) -> Int { var n = 0; while i + n < text.count, (48...57).contains(text[i + n]) { n += 1 }; return n }
  var codes: [Int] = [], set = 1, i = 0  // 0 is A with control characters, 1 is B with small letters, 2 is C with pairs of digits
  func wanted(_ i: Int) -> Int { if digits(i) >= (i == 0 && digits(0) == text.count ? 2 : 6) { return 2 }; return text[i] < 32 ? 0 : text[i] >= 96 || set == 2 ? 1 : set }
  set = wanted(0); codes.append(103 + set)
  while i < text.count {
    let next = set == 2 ? (digits(i) >= 2 ? 2 : wanted(i)) : wanted(i)
    if next == 2, set != 2, digits(i) % 2 == 1 { codes.append(set == 0 && text[i] < 32 ? Int(text[i]) + 64 : Int(text[i]) - 32); i += 1; continue }
    if next != set { codes.append(next == 2 ? 99 : next == 1 ? 100 : 101); set = next }
    if set == 2 { codes.append(Int(text[i] - 48) * 10 + Int(text[i + 1] - 48)); i += 2 } else { codes.append(text[i] < 32 ? Int(text[i]) + 64 : Int(text[i]) - 32); i += 1 }
  }
  codes.append((codes[0] + codes.enumerated().reduce(0) { $0 + $1.offset * $1.element }) % 103)
  var bars: [Bool] = []; for code in codes { for k in 0..<6 { bars += [Bool](repeating: k % 2 == 0, count: widths[code * 6 + k]) } }
  for (k, w) in [2, 3, 3, 1, 1, 1, 2].enumerated() { bars += [Bool](repeating: k % 2 == 0, count: w) }
  return bars
}

func addTransitions(_ all: inout [String: Recipe]) {
  let whole: [String: Any] = [kCIInputExtentKey: CIVector(x: 0, y: 0, z: 300, w: 300)]
  func change(_ defaults: [String: Any], images: [String] = [], _ make: @escaping (CIFilter, Float) -> (Pixels, Pixels, Int, Int) -> SIMD4<Float>) -> Recipe {
    Recipe([kCIInputTimeKey: 0].merging(defaults) { _, b in b }, images: [kCIInputImageKey, kCIInputTargetImageKey] + images) { f in
      guard let from = f.image(), let to = f.image(kCIInputTargetImageKey) else { return nil }
      let draw = make(f, min(max(f.number(kCIInputTimeKey), 0), 1)), a = from.render, b = to.render; return CIImage(from.extent.union(to.extent)) { area in let one = a(area), two = b(area); return Pixels(area) { draw(one, two, $0, $1) } }
    }
  }
  /// How far along the way a place is, from 0 to 1 across the extent
  func along(_ f: CIFilter) -> (at: (Int, Int) -> Float, length: Float) {
    let r = f.rect(kCIInputExtentKey), a = f.number(kCIInputAngleKey), way = Spot(cos(a), sin(a)), c = Spot(Float(r.midX), Float(r.midY)), l = max(abs(way.x) * Float(r.width) + abs(way.y) * Float(r.height), 1)
    return ({ x, y in ((Spot(Float(x) + 0.5, Float(y) + 0.5) - c) * way).sum() / l + 0.5 }, l)
  }
  all["CISwipeTransition"] = change(whole.merging([kCIInputColorKey: CIColor.white, kCIInputAngleKey: 0, kCIInputWidthKey: 300, "inputOpacity": 0]) { a, _ in a }) { f, t in
    let (at, l) = along(f), w = max(f.number(kCIInputWidthKey), 1) / l, color = f.color(kCIInputColorKey).premultiplied, k = f.number("inputOpacity")
    return { a, b, x, y in let s = (t * (1 + w) - at(x, y)) / w, m = min(max(s, 0), 1), v = mix(a.at(x, y), b.at(x, y), m); return mix(v, color, k * (1 - abs(2 * m - 1))) }
  }
  all["CICopyMachineTransition"] = change(whole.merging([kCIInputColorKey: CIColor(red: 0.6, green: 1, blue: 0.8), kCIInputAngleKey: 0, kCIInputWidthKey: 200, "inputOpacity": 1.3]) { a, _ in a }) { f, t in
    let (at, l) = along(f), w = max(f.number(kCIInputWidthKey), 1) / l, color = f.color(kCIInputColorKey).premultiplied, k = f.number("inputOpacity")
    return { a, b, x, y in let s = (t * (1 + w) - w / 2 - at(x, y)) / (w / 2), v = s >= 0 ? b.at(x, y) : a.at(x, y); return pointwiseMin(v + color * (k * max(1 - s * s, 0)), .one) }
  }
  all["CIBarsSwipeTransition"] = Recipe([kCIInputTimeKey: 0, kCIInputAngleKey: Double.pi, kCIInputWidthKey: 30, "inputBarOffset": 10], images: [kCIInputImageKey, kCIInputTargetImageKey]) { f in
    guard let from = f.image(), let to = f.image(kCIInputTargetImageKey) else { return nil }
    // The first picture leaves in bars, each a little later than the one before
    let t = min(max(f.number(kCIInputTimeKey), 0), 1), a = f.number(kCIInputAngleKey), w = max(f.number(kCIInputWidthKey), 1), late = f.number("inputBarOffset"), way = Spot(cos(a), sin(a)), e = from.extent, c = Spot(Float(e.midX), Float(e.midY)), long = e.isInfinite ? 1000 : Float(hypot(e.width, e.height)), bars = max(long / w, 1), under = to.render
    let moved = from.warped { p in let n = (((p - c) * Spot(-way.y, way.x)).sum() / w + bars / 2).rounded(.down); return p - way * max(t * (long + bars * abs(late)) - n * abs(late), 0) }.render
    return CIImage(e.union(to.extent)) { area in let top = moved(area), below = under(area); return Pixels(area) { x, y in let v = top.at(x, y); return v + below.at(x, y) * (1 - v.w) } }
  }
  all["CIFlashTransition"] = change(whole.merging([kCIInputCenterKey: middle, kCIInputColorKey: CIColor(red: 1, green: 0.8, blue: 0.6), "inputMaxStriationRadius": 2.58, "inputStriationStrength": 0.5, "inputStriationContrast": 1.375, "inputFadeThreshold": 0.85]) { a, _ in a }) { f, t in
    let r = f.rect(kCIInputExtentKey), size = Float(hypot(r.width, r.height)), grown = t < 0.5 ? t * 2 : (1 - t) * 2, light = beams(f, max(size * grown * grown, 0.01), 0), fade = f.number("inputFadeThreshold")
    return { a, b, x, y in if grown == 0 { return t < 0.5 ? a.at(x, y) : b.at(x, y) }; let v = mix(a.at(x, y), b.at(x, y), smooth(0.5 - (1 - fade) , 0.5 + (1 - fade), t)), l = light(Spot(Float(x) + 0.5, Float(y) + 0.5)) * grown; return pointwiseMin(v * (1 - l.w) + l, .one) }
  }
  all["CIModTransition"] = change([kCIInputCenterKey: middle, kCIInputAngleKey: 2, kCIInputRadiusKey: 150, "inputCompression": 300]) { f, t in
    let c = f.spot(kCIInputCenterKey), a = f.number(kCIInputAngleKey), r = max(f.number(kCIInputRadiusKey), 1), k = max(f.number("inputCompression"), 1)
    // Holes on a turned grid that open first near the center
    return { a1, b1, x, y in let d = Spot(Float(x) + 0.5, Float(y) + 0.5) - c, q = d.turned(a) / r, l = Spot(q.x - q.x.rounded(), q.y - q.y.rounded()).length, open = t * (1 + d.length / k * (1 - t)) * 0.75 - d.length / k * (1 - t) * 0.1; return mix(a1.at(x, y), b1.at(x, y), t >= 1 ? 1 : min(max((open - l) * r + 0.5, 0), 1)) }
  }
  all["CIDisintegrateWithMaskTransition"] = Recipe([kCIInputTimeKey: 0, "inputShadowRadius": 8, "inputShadowDensity": 0.65, "inputShadowOffset": CIVector(x: 0, y: -10)], images: [kCIInputImageKey, kCIInputTargetImageKey, kCIInputMaskImageKey]) { f in
    guard let from = f.image(), let to = f.image(kCIInputTargetImageKey), let mask = f.image(kCIInputMaskImageKey) else { return nil }; let t = min(max(f.number(kCIInputTimeKey), 0), 1), o = f.point("inputShadowOffset"), k = f.number("inputShadowDensity")
    let left = mask.mapped { v in opaque(min(max((brightness(v) - t) * 20 + 1 - t, 0), 1)) }, shade = left.blurred(f.number("inputShadowRadius")).transformed(by: .init(translationX: o.x, y: o.y)).render, a = from.render, b = to.render, m = left.render
    return CIImage(from.extent.union(to.extent)) { area in let one = a(area), two = b(area), masks = m(area), shades = shade(area); return Pixels(area) { x, y in let s = min(shades.at(x, y).x * k * (1 - t) * min(t * 10, 1), 1); return mix(rgb(two.at(x, y)) { $0 * (1 - s) }, one.at(x, y), masks.at(x, y).x) } }
  }
  all["CIRippleTransition"] = Recipe(whole.merging([kCIInputTimeKey: 0, kCIInputCenterKey: middle, kCIInputWidthKey: 100, kCIInputScaleKey: 50]) { a, _ in a }, images: [kCIInputImageKey, kCIInputTargetImageKey, "inputShadingImage"]) { f in
    guard let from = f.image(), let to = f.image(kCIInputTargetImageKey) else { return nil }
    let t = min(max(f.number(kCIInputTimeKey), 0), 1), c = f.spot(kCIInputCenterKey), w = max(f.number(kCIInputWidthKey), 1), k = f.number(kCIInputScaleKey), r = f.rect(kCIInputExtentKey), far = Float(hypot(max(r.maxX - CGFloat(c.x), CGFloat(c.x) - r.minX), max(r.maxY - CGFloat(c.y), CGFloat(c.y) - r.minY))), front = t * (far + w)
    func bent(_ image: CIImage) -> (Area) -> Pixels { image.clampedToExtent().warped(.infinite) { p in let d = p - c, l = d.length, s = (front - l) / w; return s <= 0 || s >= 1 || l == 0 ? p : p + d / l * sin(s * .pi * 2) * k * 0.3 * (1 - s) }.render }
    let a = bent(from), b = bent(to); return CIImage(from.extent.union(to.extent)) { area in let one = a(area), two = b(area); return Pixels(area) { x, y in let l = (Spot(Float(x) + 0.5, Float(y) + 0.5) - c).length, s = (front - l) / w; let v = mix(one.at(x, y), two.at(x, y), smooth(0, 1, s)); return s > 0 && s < 1 ? rgb(v) { $0 * (1 + 0.25 * sin(s * .pi * 2) * (1 - s)) } : v } }
  }
  all["CIAccordionFoldTransition"] = Recipe([kCIInputTimeKey: 0, "inputBottomHeight": 0, "inputNumberOfFolds": 3, "inputFoldShadowAmount": 0.1], images: [kCIInputImageKey, kCIInputTargetImageKey]) { f in
    guard let from = f.image(), let to = f.image(kCIInputTargetImageKey), !from.extent.isInfinite else { return nil }
    let t = min(max(f.number(kCIInputTimeKey), 0), 1), e = from.extent, low = Float(e.minY), high = Float(e.height), foot = min(max(f.number("inputBottomHeight"), 0), high), folds = max(f.number("inputNumberOfFolds").rounded(), 1), dark = f.number("inputFoldShadowAmount"), size = foot + (high - foot) * (1 - t), k = (size - foot) / max(high - foot, 0.001)
    let top = from.warped { p in let y = p.y - low; return y < foot ? p : y >= size || k <= 0 ? .init(repeating: .nan) : Spot(p.x, low + foot + (y - foot) / k) }.render, under = to.render
    return CIImage(e.union(to.extent)) { area in let one = top(area), two = under(area); return Pixels(area) { x, y in let v = one.at(x, y), h = Float(y) + 0.5 - low - foot, n = k > 0 && h > 0 ? h / max(size - foot, 0.001) * folds * 2 : 0, shade = Int(n) % 2 == 1 ? 1 - dark * 4 * t : 1; return rgb(v) { $0 * max(shade, 0) } + two.at(x, y) * (1 - v.w) } }
  }
  for name in ["CIPageCurlTransition", "CIPageCurlWithShadowTransition"] {
    let shadows: [String: Any] = name.contains("Shadow") ? ["inputShadowSize": 0.5, "inputShadowAmount": 0.7, "inputShadowExtent": CIVector(x: 0, y: 0, z: 0, w: 0)] : [:]
    all[name] = Recipe(whole.merging([kCIInputTimeKey: 0, kCIInputAngleKey: 0, kCIInputRadiusKey: 100]) { a, _ in a }.merging(shadows) { a, _ in a }.merging(shadows.isEmpty ? [:] : [kCIInputExtentKey: CIVector(x: 0, y: 0, z: 0, w: 0)]) { _, b in b }, images: [kCIInputImageKey, kCIInputTargetImageKey, "inputBacksideImage"] + (shadows.isEmpty ? ["inputShadingImage"] : [])) { f in
      guard let from = f.image(), let to = f.image(kCIInputTargetImageKey) else { return nil }
      // The page rolls around a cylinder that moves over it: flat before it, its back above, and gone behind
      let t = min(max(f.number(kCIInputTimeKey), 0), 1), a = f.number(kCIInputAngleKey), r = max(f.number(kCIInputRadiusKey), 1), given = f.rect(kCIInputExtentKey), box = given.isEmpty ? from.extent : given, way = Spot(cos(a), sin(a)), c = Spot(Float(box.midX), Float(box.midY)), half = (abs(way.x) * Float(box.width) + abs(way.y) * Float(box.height)) / 2, line = half + r - t * (2 * half + 2 * r + .pi * r), back = f.image("inputBacksideImage") ?? from, dark = shadows.isEmpty ? 0.5 : f.number("inputShadowAmount")
      func at(_ p: Spot) -> Float { ((p - c) * way).sum() - line }
      let front = from.warped { p in let s = at(p); if s <= 0 { return p }; return s >= r ? .init(repeating: .nan) : p + way * (r * asin(s / r) - s) }.render
      let rolled = back.warped(from.extent) { p in let s = at(p); if s >= r { return .init(repeating: .nan) }; return p + way * (r * (.pi - asin(max(s, 0) / r)) - s - (s < 0 ? s * 2 : 0) + (s < 0 ? s : 0) ) }.render, under = to.render
      return CIImage(from.extent.union(to.extent)) { area in let one = front(area), two = rolled(area), three = under(area); return Pixels(area) { x, y in
        let s = at(Spot(Float(x) + 0.5, Float(y) + 0.5)), shade = s >= 0 && s < r ? (1 - s * s / (r * r)).squareRoot() * 0.5 + 0.5 : 1; let b = rgb(two.at(x, y)) { $0 * shade }, page = rgb(one.at(x, y)) { $0 * shade }
        let below = rgb(three.at(x, y)) { $0 * (s > 0 ? 1 - dark * max(1 - max(s - r, 0) / (r * 0.5), 0) * (t > 0 && t < 1 ? 1 : 0) : 1) }, paper = page + below * (1 - page.w); return b + paper * (1 - b.w)
      } }
    }
  }
}
