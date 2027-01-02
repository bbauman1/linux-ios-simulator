import Foundation

// Filters that move pixels: distortions, tiles, and the corners of a picture.

typealias Spot = SIMD2<Float>
extension Spot {
  /// For `warped`: z is 1 where there is such a place
  var place: SIMD4<Float> { x.isFinite && y.isFinite ? .init(min(max(x, -1e6), 1e6), min(max(y, -1e6), 1e6), 1, 0) : .zero }
}
extension Spot { var length: Float { (x * x + y * y).squareRoot() }; func turned(_ angle: Float) -> Spot { let c = cos(angle), s = sin(angle); return .init(x * c - y * s, x * s + y * c) } }
extension CIFilter {
  func spot(_ key: String) -> Spot { let p = point(key); return .init(Float(p.x), Float(p.y)) }
  func rect(_ key: String) -> CGRect { value(forKey: key) as? CGRect ?? vector(key).cgRectValue }
  /// The part of a picture that `inputExtent` asks for, all of it while that is empty
  func part(of image: CIImage) -> CGRect { let r = rect(kCIInputExtentKey); let all = image.extent, part = r.isEmpty ? all : r.intersection(all); return part.isNull || part.isInfinite ? .zero : part }
}
private let middle = CIVector(x: 150, y: 150)

extension CIImage {
  /// A picture whose every point takes its color from the place that `from` gives. It draws only the part that these places need.
  func warped(_ extent: CGRect? = nil, _ from: @escaping (Spot) -> Spot) -> CIImage { warped(extent) { Pixels($0) { x, y in from(Spot(Float(x) + 0.5, Float(y) + 0.5)).place } } }
  /// The same with the places for a whole area at once, each as Spot.place
  func warped(_ extent: CGRect? = nil, places: @escaping (Area) -> Pixels) -> CIImage {
    let render = render, own = self.extent
    return CIImage(extent ?? own) { area in
      let places = places(area)
      var low = Spot(repeating: .infinity), high = Spot(repeating: -.infinity)
      for p in places.data where p.z == 1 { let s = Spot(p.x, p.y); low = pointwiseMin(low, s); high = pointwiseMax(high, s) }
      guard low.x <= high.x else { return Pixels(area) }
      var needed = CGRect(x: Double(low.x) - 2, y: Double(low.y) - 2, width: Double(high.x - low.x) + 4, height: Double(high.y - low.y) + 4)
      if !own.isInfinite { needed = needed.intersection(own.insetBy(dx: -1, dy: -1)) } else if needed.width * needed.height > 4e7 { needed = needed.intersection(CGRect(x: area.x - 3000, y: area.y - 3000, width: area.width + 6000, height: area.height + 6000)) }
      if needed.isNull || needed.isEmpty { return Pixels(area) }
      let all = render(Area(needed))
      return Pixels(area) { x, y in let p = places.at(x, y); return p.z == 1 ? all.near(p.x, p.y) : .zero }
    }
  }
}

/// The four corners of a picture: where in the plain one a place of the other lies, and the other way round.
struct Projection {
  // x' = (a x + b y + c) / (g x + h y + 1), y' = (d x + e y + f) / (g x + h y + 1)
  var m: [Double]
  /// Maps the unit square, whose corners are given in the order bottom left, bottom right, top right, top left
  init(_ p: [CGPoint]) {
    let x = p.map { Double($0.x) }, y = p.map { Double($0.y) }, sx = x[0] - x[1] + x[2] - x[3], sy = y[0] - y[1] + y[2] - y[3], dx1 = x[1] - x[2], dx2 = x[3] - x[2], dy1 = y[1] - y[2], dy2 = y[3] - y[2]
    let under = dx1 * dy2 - dx2 * dy1, g = under == 0 ? 0 : (sx * dy2 - dx2 * sy) / under, h = under == 0 ? 0 : (dx1 * sy - sx * dy1) / under
    m = [x[1] - x[0] + g * x[1], x[3] - x[0] + h * x[3], x[0], y[1] - y[0] + g * y[1], y[3] - y[0] + h * y[3], y[0], g, h, 1]
  }
  func callAsFunction(_ x: Double, _ y: Double) -> Spot { let w = m[6] * x + m[7] * y + m[8]; return w <= 0 ? .init(repeating: .nan) : .init(Float((m[0] * x + m[1] * y + m[2]) / w), Float((m[3] * x + m[4] * y + m[5]) / w)) }
  var inverted: Projection {
    var out = self; let a = m
    out.m = [a[4] * a[8] - a[5] * a[7], a[2] * a[7] - a[1] * a[8], a[1] * a[5] - a[2] * a[4], a[5] * a[6] - a[3] * a[8], a[0] * a[8] - a[2] * a[6], a[2] * a[3] - a[0] * a[5], a[3] * a[7] - a[4] * a[6], a[1] * a[6] - a[0] * a[7], a[0] * a[4] - a[1] * a[3]]
    let whole = a[0] * out.m[0] + a[1] * out.m[3] + a[2] * out.m[6]; if whole < 0 { out.m = out.m.map { -$0 } }
    return out
  }
}
private let cornerKeys = ["inputBottomLeft", "inputBottomRight", "inputTopRight", "inputTopLeft"]
private let cornerDefaults: [String: Any] = ["inputTopLeft": CIVector(x: 118, y: 484), "inputTopRight": CIVector(x: 646, y: 507), "inputBottomRight": CIVector(x: 548, y: 140), "inputBottomLeft": CIVector(x: 155, y: 153)]
private func bounds(_ p: [CGPoint]) -> CGRect { let x = p.map(\.x), y = p.map(\.y); return CGRect(x: x.min()!, y: y.min()!, width: x.max()! - x.min()!, height: y.max()! - y.min()!) }

func addDistortions(_ all: inout [String: Recipe]) {
  func around(_ defaults: [String: Any], _ make: @escaping (CIFilter, Spot) -> (Spot, Float) -> Spot) -> Recipe {
    Recipe(defaults.merging([kCIInputCenterKey: middle]) { a, _ in a }) { f in let c = f.spot(kCIInputCenterKey), move = make(f, c); return f.image()?.warped { p in let d = p - c; return c + move(d, d.length) } }
  }
  /// Out to the edge a bump gets weaker; a negative scale makes a dent.
  func bump(_ far: Float, _ scale: Float) -> Float { far >= 1 ? 1 : { let near = 1 - far * far; return max(1 - scale * near * near, 0.001) }() }
  all["CIBumpDistortion"] = around([kCIInputRadiusKey: 300, kCIInputScaleKey: 0.5]) { f, _ in let r = max(f.number(kCIInputRadiusKey), 0.01), k = f.number(kCIInputScaleKey); return { d, l in d * bump(l / r, k) } }
  all["CIBumpDistortionLinear"] = around([kCIInputRadiusKey: 300, kCIInputAngleKey: 0, kCIInputScaleKey: 0.5]) { f, _ in
    let r = max(f.number(kCIInputRadiusKey), 0.01), k = f.number(kCIInputScaleKey), a = f.number(kCIInputAngleKey)
    return { d, _ in var e = d.turned(-a); e.x *= bump(abs(e.x) / r, k); return e.turned(a) }
  }
  all["CIPinchDistortion"] = around([kCIInputRadiusKey: 300, kCIInputScaleKey: 0.5]) { f, _ in
    let r = max(f.number(kCIInputRadiusKey), 0.01), k = min(max(f.number(kCIInputScaleKey), 0), 2)
    return { d, l in l >= r || l == 0 ? d : d * pow(l / r, -k * 0.5 * (1 - l / r)) }
  }
  all["CIHoleDistortion"] = around([kCIInputRadiusKey: 150]) { f, _ in
    // The middle opens to a hole of this size, and what was there is pressed into the ring around it.
    let r = max(f.number(kCIInputRadiusKey), 0.01); return { d, l in l < r ? .init(repeating: .nan) : d * ((l - r * r / l) / l) }
  }
  all["CICircleSplashDistortion"] = around([kCIInputRadiusKey: 150]) { f, _ in let r = f.number(kCIInputRadiusKey); return { d, l in l <= r ? d : d * (r / l) } }
  all["CITwirlDistortion"] = around([kCIInputRadiusKey: 300, kCIInputAngleKey: Double.pi]) { f, _ in
    let r = max(f.number(kCIInputRadiusKey), 0.01), a = f.number(kCIInputAngleKey); return { d, l in l >= r ? d : d.turned(-a * { let n = 1 - l / r; return n * n * (3 - 2 * n) }()) }
  }
  all["CIVortexDistortion"] = around([kCIInputRadiusKey: 300, kCIInputAngleKey: 56.55]) { f, _ in let r = max(f.number(kCIInputRadiusKey), 0.01), a = f.number(kCIInputAngleKey); return { d, l in l >= r ? d : d.turned(-a * pow(1 - l / r, 2) * l / r) } }
  all["CITorusLensDistortion"] = around([kCIInputRadiusKey: 160, kCIInputWidthKey: 80, "inputRefraction": 1.7]) { f, _ in
    let r = f.number(kCIInputRadiusKey), w = max(f.number(kCIInputWidthKey) / 2, 0.01), n = max(f.number("inputRefraction"), 0.01)
    return { d, l in let t = (l - (r - w)) / w; return abs(t) >= 1 || l == 0 ? d : d * ((l - t * w * (1 - 1 / n) * (1 - t * t).squareRoot()) / l) }
  }
  all["CILightTunnel"] = around(["inputRotation": 0, kCIInputRadiusKey: 100]) { f, _ in
    let r = f.number(kCIInputRadiusKey), a = f.number("inputRotation"); return { d, l in l <= r ? d : (d * (r / l)).turned(a * (l - r) / max(r, 1)) }
  }
  all["CICircularWrap"] = Recipe([kCIInputCenterKey: middle, kCIInputRadiusKey: 150, kCIInputAngleKey: 0]) { f in
    guard let image = f.image(), !image.extent.isInfinite else { return f.image() }
    let c = f.spot(kCIInputCenterKey), r = f.number(kCIInputRadiusKey), start = f.number(kCIInputAngleKey), e = image.extent, far = CGFloat(r) + e.height
    return image.warped(CGRect(x: CGFloat(c.x) - far, y: CGFloat(c.y) - far, width: 2 * far, height: 2 * far)) { p in
      let d = p - c, l = d.length; if l < r { return .init(repeating: .nan) }
      var a = (Float.pi / 2 - atan2(d.y, d.x) + start) / (2 * .pi) + 0.5; a -= a.rounded(.down); return Spot(Float(e.minX) + a * Float(e.width), Float(e.minY) + l - r)
    }
  }
  all["CIGlassLozenge"] = Recipe(["inputPoint0": middle, "inputPoint1": CIVector(x: 350, y: 150), kCIInputRadiusKey: 100, "inputRefraction": 1.7]) { f in
    let a = f.spot("inputPoint0"), b = f.spot("inputPoint1"), r = max(f.number(kCIInputRadiusKey), 0.01), n = max(f.number("inputRefraction"), 0.01), along = b - a, size = max((along * along).sum(), 1e-6)
    return f.image()?.warped { p in let t = min(max(((p - a) * along).sum() / size, 0), 1), c = a + along * t, d = p - c, l = d.length / r; return l >= 1 ? p : c + d * (1 - (1 - 1 / n) * (1 - l * l).squareRoot()) }
  }
  /// Moves by a second picture: by its colors, or by how steep it is.
  func pushed(_ key: String, _ defaults: [String: Any], _ way: @escaping (CIFilter) -> (Pixels, Int, Int) -> Spot, _ reach: @escaping (CIFilter) -> CGFloat) -> Recipe {
    Recipe(defaults, images: [kCIInputImageKey, key]) { f in
      guard let image = f.image(), let map = f.image(key) else { return f.image() }
      let way = way(f), far = reach(f), render = image.render, other = map.render, e = image.extent.insetBy(dx: -far, dy: -far)
      return CIImage(e) { area in let wide = Int(far) + 2, source = render(area.grown(wide)), push = other(area.grown(1)); return Pixels(area) { x, y in let d = way(push, x, y); return source.near(Float(x) + 0.5 + d.x, Float(y) + 0.5 + d.y) } }
    }
  }
  all["CIDisplacementDistortion"] = pushed("inputDisplacementImage", [kCIInputScaleKey: 50], { f in let k = f.number(kCIInputScaleKey); return { all, x, y in let v = all.at(x, y); return Spot(v.x - 0.5, v.y - 0.5) * k } }) { CGFloat(abs($0.number(kCIInputScaleKey)) / 2) }
  all["CIGlassDistortion"] = Recipe([kCIInputCenterKey: middle, kCIInputScaleKey: 200], images: [kCIInputImageKey, "inputTexture"]) { f in
    guard let image = f.image(), let glass = f.image("inputTexture") else { return f.image() }
    let k = f.number(kCIInputScaleKey), far = abs(k) / 2, c = f.spot(kCIInputCenterKey), size = Float(glass.extent.isInfinite ? 0 : glass.extent.width), high = Float(glass.extent.isInfinite ? 0 : glass.extent.height), render = image.render
    let sheet = Cache { size > 0 ? glass.render(Area(glass.extent)) : Pixels(Area(.zero)) }, o = Spot(Float(glass.extent.minX), Float(glass.extent.minY)); if size == 0 { return image }
    return CIImage(image.extent.insetBy(dx: -CGFloat(far), dy: -CGFloat(far))) { area in
      let all = render(area.grown(Int(far) + 2)), tile = sheet.value
      func height(_ x: Int, _ y: Int) -> Float { func wrap(_ v: Float, _ s: Float) -> Int { Int(v - (v / s).rounded(.down) * s) }; return brightness(tile.at(wrap(Float(x) - c.x, size) + Int(o.x), wrap(Float(y) - c.y, high) + Int(o.y))) }
      return Pixels(area) { x, y in let dx = min(max((height(x + 1, y) - height(x - 1, y)) * k, -far), far), dy = min(max((height(x, y + 1) - height(x, y - 1)) * k, -far), far); return all.near(Float(x) + 0.5 + dx, Float(y) + 0.5 + dy) }
    }
  }
  // Pictures in nine parts, whose corners keep their size
  func nine(_ tiled: Bool) -> Recipe {
    Recipe(["inputBreakpoint0": CIVector(x: 50, y: 50), "inputBreakpoint1": CIVector(x: 150, y: 150), "inputGrowAmount": CIVector(x: 100, y: 100)].merging(tiled ? ["inputFlipYTiles": true] : [:]) { a, _ in a }) { f in
      guard let image = f.image() else { return nil }
      let a = f.spot("inputBreakpoint0"), b = f.spot("inputBreakpoint1"), grow = f.spot("inputGrowAmount"), e = image.extent, flips = f.number("inputFlipYTiles") != 0
      func back(_ v: Float, _ a: Float, _ b: Float, _ grow: Float, _ flips: Bool) -> Float {
        if v <= a || b <= a { return v }; if v >= b + grow { return v - grow }
        if !tiled { return a + (v - a) * (b - a) / (b - a + grow) }
        let n = ((v - a) / (b - a)).rounded(.down), at = v - a - n * (b - a); return a + (flips && Int(n) % 2 == 1 ? b - a - at : at)
      }
      return image.warped(CGRect(x: e.minX, y: e.minY, width: e.width + CGFloat(max(grow.x, 0)), height: e.height + CGFloat(max(grow.y, 0)))) { Spot(back($0.x, a.x, b.x, grow.x, false), back($0.y, a.y, b.y, grow.y, flips)) }
    }
  }
  all["CINinePartStretched"] = nine(false); all["CINinePartTiled"] = nine(true)
  all["CIStretchCrop"] = Recipe(["inputSize": CIVector(x: 1280, y: 720), "inputCropAmount": 0.25, "inputCenterStretchAmount": 0.25]) { f in
    guard let image = f.image(), !image.extent.isInfinite else { return f.image() }
    let size = f.point("inputSize"), e = image.extent, crop = CGFloat(f.number("inputCropAmount")), bend = f.number("inputCenterStretchAmount"); if size.x <= 0 || size.y <= 0 { return nil }
    // Between filling the height and filling the width, and stretched less in the middle than at the sides
    let fit = size.y / e.height, fill = max(size.x / e.width, fit), tall = fit + (fill - fit) * crop, y0 = Float(e.midY), x0 = Float(e.midX), half = Float(e.width / 2)
    return image.warped(CGRect(origin: .zero, size: CGSize(width: size.x, height: size.y))) { p in let u = p.x / Float(size.x) * 2 - 1; return Spot(x0 + half * (u + bend * u * (1 - u * u) * 0.5), y0 + (p.y - Float(size.y) / 2) / Float(tall)) }
  }

  // Corners
  all["CIPerspectiveTransform"] = Recipe(cornerDefaults) { f in
    guard let image = f.image(), !image.extent.isInfinite, !image.extent.isEmpty else { return f.image() }
    let p = cornerKeys.map(f.point), e = image.extent, back = Projection(p).inverted
    return image.warped(bounds(p)) { let u = back(Double($0.x), Double($0.y)); return Spot(Float(e.minX) + u.x * Float(e.width), Float(e.minY) + u.y * Float(e.height)) }
  }
  all["CIPerspectiveTransformWithExtent"] = Recipe(cornerDefaults.merging([kCIInputExtentKey: CIVector(x: 0, y: 0, z: 300, w: 300)]) { a, _ in a }) { f in
    guard let image = f.image() else { return nil }
    let p = cornerKeys.map(f.point), e = f.rect(kCIInputExtentKey), to = Projection(p), back = to.inverted; if e.isEmpty { return image }
    let shown = [CGPoint(x: image.extent.minX, y: image.extent.minY), CGPoint(x: image.extent.maxX, y: image.extent.minY), CGPoint(x: image.extent.maxX, y: image.extent.maxY), CGPoint(x: image.extent.minX, y: image.extent.maxY)].map { c -> CGPoint in
      let q = to(Double((c.x - e.minX) / e.width), Double((c.y - e.minY) / e.height)); return CGPoint(x: CGFloat(q.x), y: CGFloat(q.y))
    }
    return image.warped(image.extent.isInfinite || shown.contains { !$0.x.isFinite } ? .infinite : bounds(shown)) { let u = back(Double($0.x), Double($0.y)); return Spot(Float(e.minX) + u.x * Float(e.width), Float(e.minY) + u.y * Float(e.height)) }
  }
  all["CIPerspectiveCorrection"] = Recipe(cornerDefaults.merging(["inputCrop": true]) { a, _ in a }) { f in
    guard let image = f.image() else { return nil }
    let p = cornerKeys.map(f.point), to = Projection(p)
    func far(_ a: Int, _ b: Int) -> CGFloat { hypot(p[a].x - p[b].x, p[a].y - p[b].y) }
    let size = CGSize(width: max(far(0, 1), far(3, 2)).rounded(), height: max(far(0, 3), far(1, 2)).rounded()); if size.width < 1 || size.height < 1 { return nil }
    return image.warped(CGRect(origin: .zero, size: size)) { to(Double($0.x) / size.width, Double($0.y) / size.height) }
  }
  all["CIStraightenFilter"] = Recipe([kCIInputAngleKey: 0]) { f in
    // Turned, then made just big enough that no corner is empty
    guard let image = f.image(), !image.extent.isInfinite else { return f.image() }
    let a = f.number(kCIInputAngleKey), e = image.extent, w = Float(e.width), h = Float(e.height), s = abs(sin(a)), c = abs(cos(a)), k = max((w * c + h * s) / w, (w * s + h * c) / h), m = Spot(Float(e.midX), Float(e.midY))
    return image.warped { m + ($0 - m).turned(-a) / k }
  }
  all["CIBicubicScaleTransform"] = Recipe([kCIInputScaleKey: 1, kCIInputAspectRatioKey: 1, "inputB": 0, "inputC": 0.75]) { f in
    let s = CGFloat(f.number(kCIInputScaleKey)), ratio = CGFloat(f.number(kCIInputAspectRatioKey)); return s > 0 && ratio > 0 ? f.image()?.transformed(by: .init(scaleX: s * ratio, y: s)) : nil
  }
  // The small one is made as big as the other. Its edges stay as they are, not sharpened after the big one's.
  all["CIEdgePreserveUpsampleFilter"] = Recipe(["inputSpatialSigma": 3, "inputLumaSigma": 0.15], images: [kCIInputImageKey, "inputSmallImage"]) { f in
    guard let image = f.image(), let small = f.image("inputSmallImage"), !small.extent.isInfinite, !small.extent.isEmpty else { return f.image() }
    let a = small.extent, b = image.extent; return small.clampedToExtent().transformed(by: CGAffineTransform(translationX: -a.minX, y: -a.minY).concatenating(.init(scaleX: b.width / a.width, y: b.height / a.height)).concatenating(.init(translationX: b.minX, y: b.minY))).cropped(to: b)
  }
}

func addTiles(_ all: inout [String: Recipe]) {
  func fold(_ v: Float, _ w: Float) -> Float { let t = v / w, n = t.rounded(.down), r = t - n; return (Int(n) % 2 == 0 ? r : 1 - r) * w }
  func wrap(_ v: Float, _ w: Float) -> Float { v - (v / w).rounded(.down) * w }
  /// `move` gets the place from the center, turned back by the angle, and the size of a tile.
  func tile(_ more: [String: Any] = [:], turns: Bool = true, _ move: @escaping (CIFilter) -> (Spot, Float) -> Spot) -> Recipe {
    Recipe([kCIInputCenterKey: middle, kCIInputAngleKey: 0, kCIInputWidthKey: 100].merging(more) { _, b in b }) { f in
      let c = f.spot(kCIInputCenterKey), a = f.number(kCIInputAngleKey), w = max(f.number(kCIInputWidthKey), 1), go = move(f); return f.image()?.warped(.infinite) { p in let q = go((p - c).turned(-a), w); return turns ? c + q.turned(a) : c + q }
    }
  }
  /// The first of `n` equal wedges, in mirror images
  func wedge(_ p: Spot, _ n: Float) -> Spot { let step = 2 * Float.pi / n; var a = atan2(p.y, p.x); a = wrap(a, step); if a > step / 2 { a = step - a }; let l = p.length; return Spot(cos(a) * l, sin(a) * l) }
  /// Back to the hexagon around the middle, `w` from side to side
  func hexagon(_ p: Spot, _ w: Float) -> Spot {
    let h = w * Float(3).squareRoot()
    func near(_ o: Spot) -> Spot { let q = p - o; return Spot(q.x - (q.x / w).rounded() * w, q.y - (q.y / h).rounded() * h) }
    let a = near(.zero), b = near(Spot(w / 2, h / 2)); return a.length <= b.length ? a : b
  }
  all["CIFourfoldReflectedTile"] = tile(["inputAcuteAngle": Double.pi / 2]) { f in { p, w in Spot(fold(p.x, w), fold(p.y, w)) } }
  all["CIEightfoldReflectedTile"] = tile { _ in { p, w in let q = Spot(fold(p.x, w), fold(p.y, w)); return q.x >= q.y ? q : Spot(q.y, q.x) } }
  func slanted(_ f: CIFilter) -> (Spot, Float) -> Spot { let t = f.number("inputAcuteAngle"), s = max(abs(sin(t)), 0.05), c = cos(t); return { p, w in let v = p.y / s, u = p.x - v * c, a = wrap(u, w), b = wrap(v, w); return Spot(a + b * c, b * s) } }
  all["CIFourfoldTranslatedTile"] = tile(["inputAcuteAngle": Double.pi / 2], slanted); all["CIParallelogramTile"] = tile(["inputAcuteAngle": Double.pi / 2], slanted)
  all["CIFourfoldRotatedTile"] = tile { _ in { p, w in
    var q = Spot(wrap(p.x, 2 * w), wrap(p.y, 2 * w)) - Spot(w, w); if q.x < 0, q.y >= 0 { q = Spot(q.y, -q.x) } else if q.x < 0 { q = -q } else if q.y < 0 { q = Spot(-q.y, q.x) }; return q
  } }
  all["CIGlideReflectedTile"] = tile { _ in { p, w in let n = (p.y / w).rounded(.down); return Spot(Int(n) % 2 == 0 ? wrap(p.x, w) : w - wrap(p.x + w / 2, w), p.y - n * w) } }
  all["CISixfoldReflectedTile"] = tile { _ in { p, w in wedge(hexagon(p, w), 6) } }
  all["CITwelvefoldReflectedTile"] = tile { _ in { p, w in wedge(hexagon(p, w), 12) } }
  func sixfold(_ n: Float) -> (Spot, Float) -> Spot { { p, w in let q = hexagon(p, w), step = 2 * Float.pi / n; return q.turned(-(atan2(q.y, q.x) / step).rounded(.down) * step) } }
  all["CISixfoldRotatedTile"] = tile { _ in sixfold(6) }; all["CITriangleTile"] = tile { _ in sixfold(3) }
  all["CIKaleidoscope"] = Recipe(["inputCount": 6, kCIInputCenterKey: middle, kCIInputAngleKey: 0]) { f in
    let c = f.spot(kCIInputCenterKey), n = max(f.number("inputCount").rounded(), 1), a = f.number(kCIInputAngleKey); return f.image()?.warped(.infinite) { c + wedge(($0 - c).turned(-a), n).turned(a) }
  }
  all["CITriangleKaleidoscope"] = Recipe(["inputPoint": middle, "inputSize": 700, "inputRotation": 5.924285296593801, "inputDecay": 0.85]) { f in
    guard let image = f.image() else { return nil }
    // Triangles on a loose grid of hexagons, each darker the further it is
    let c = f.spot("inputPoint"), size = max(f.number("inputSize"), 1), a = f.number("inputRotation"), decay = min(max(f.number("inputDecay"), 0), 1), folded = image.warped(.infinite) { c + wedge(hexagon(($0 - c).turned(-a), size), 6).turned(a) }, render = folded.render
    return CIImage(.infinite) { area in let all = render(area); return Pixels(area) { x, y in all.at(x, y) * pow(decay, (Spot(Float(x), Float(y)) - c).length / size) } }
  }
  all["CIAffineTile"] = Recipe([kCIInputTransformKey: CGAffineTransform.identity]) { f in
    guard let image = f.image(), !image.extent.isInfinite, !image.extent.isEmpty else { return f.image() }
    let t = (f.value(forKey: kCIInputTransformKey) as? CGAffineTransform ?? .identity).inverted(), e = image.extent, x0 = Float(e.minX), y0 = Float(e.minY), w = Float(e.width), h = Float(e.height), all = Cache { image.render(Area(e)) }
    let a = Float(t.a), b = Float(t.b), c = Float(t.c), d = Float(t.d), tx = Float(t.tx), ty = Float(t.ty)
    return CIImage(.infinite) { area in let all = all.value; return Pixels(area) { x, y in
      let u = Float(x) + 0.5, v = Float(y) + 0.5, p = a * u + c * v + tx - x0 - 0.5, q = b * u + d * v + ty - y0 - 0.5, i = p.rounded(.down), j = q.rounded(.down), s = p - i, t = q - j
      func at(_ x: Float, _ y: Float) -> SIMD4<Float> { all.at(Int(wrap(x, w)) + all.area.x, Int(wrap(y, h)) + all.area.y) }
      return mix(mix(at(i, j), at(i + 1, j), s), mix(at(i, j + 1), at(i + 1, j + 1), s), t)
    } }
  }
  all["CIOpTile"] = Recipe([kCIInputCenterKey: middle, kCIInputScaleKey: 2.8, kCIInputAngleKey: 0, kCIInputWidthKey: 65]) { f in
    let c = f.spot(kCIInputCenterKey), k = max(f.number(kCIInputScaleKey), 0.1), a = f.number(kCIInputAngleKey), w = max(f.number(kCIInputWidthKey), 1)
    return f.image()?.warped(.infinite) { p in let q = (p - c).turned(-a), n = Spot((q.x / w).rounded(), (q.y / w).rounded()) * w; return c + (n + (q - n) * k).turned(a) }
  }
  // The picture covers a floor that goes on for ever, seen through its four corners.
  all["CIPerspectiveTile"] = Recipe(["inputTopLeft": CIVector(x: 118, y: 484), "inputTopRight": CIVector(x: 646, y: 507), "inputBottomRight": CIVector(x: 548, y: 140), "inputBottomLeft": CIVector(x: 155, y: 153)]) { f in
    guard let image = f.image(), !image.extent.isInfinite else { return f.image() }
    let back = Projection(["inputBottomLeft", "inputBottomRight", "inputTopRight", "inputTopLeft"].map(f.point)).inverted, e = image.extent
    return image.warped(.infinite) { let u = back(Double($0.x), Double($0.y)); return u.x.isFinite ? Spot(Float(e.minX) + wrap(u.x, 1) * Float(e.width), Float(e.minY) + wrap(u.y, 1) * Float(e.height)) : u }
  }
}
