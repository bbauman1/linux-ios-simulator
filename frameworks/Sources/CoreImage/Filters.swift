import Foundation

public let kCIInputImageKey = "inputImage", kCIInputBackgroundImageKey = "inputBackgroundImage", kCIInputTargetImageKey = "inputTargetImage", kCIInputMaskImageKey = "inputMaskImage", kCIOutputImageKey = "outputImage"
public let kCIInputRadiusKey = "inputRadius", kCIInputScaleKey = "inputScale", kCIInputAspectRatioKey = "inputAspectRatio", kCIInputAngleKey = "inputAngle", kCIInputCenterKey = "inputCenter", kCIInputWidthKey = "inputWidth"
public let kCIInputColorKey = "inputColor", kCIInputIntensityKey = "inputIntensity", kCIInputSaturationKey = "inputSaturation", kCIInputBrightnessKey = "inputBrightness", kCIInputContrastKey = "inputContrast", kCIInputEVKey = "inputEV"
public let kCIInputTransformKey = "inputTransform", kCIInputExtentKey = "inputExtent", kCIInputSharpnessKey = "inputSharpness", kCIInputTimeKey = "inputTime"
public let kCICategoryBlur = "CICategoryBlur", kCICategoryColorAdjustment = "CICategoryColorAdjustment", kCICategoryColorEffect = "CICategoryColorEffect", kCICategoryCompositeOperation = "CICategoryCompositeOperation", kCICategoryGenerator = "CICategoryGenerator", kCICategoryBuiltIn = "CICategoryBuiltIn"
public let kCIAttributeFilterName = "CIAttributeFilterName", kCIAttributeFilterDisplayName = "CIAttributeFilterDisplayName"

/// A filter's values by their keys. `make` gives nil while a picture that it needs is missing.
struct Recipe {
  let defaults: [String: Any], images: [String], make: (CIFilter) -> CIImage?
  init(_ defaults: [String: Any] = [:], images: [String] = [kCIInputImageKey], _ make: @escaping (CIFilter) -> CIImage?) { self.defaults = defaults; self.images = images; self.make = make }
}

open class CIFilter: NSObject, NSCopying, @unchecked Sendable {
  open private(set) var name: String
  private let recipe: Recipe?
  private var values: [String: Any]
  public override init() { name = ""; recipe = nil; values = [:] }
  init(name: String, recipe: Recipe) { self.name = name; self.recipe = recipe; values = recipe.defaults }
  private init(_ other: CIFilter) { name = other.name; recipe = other.recipe; values = other.values }
  /// Names that aren't here give nil, as wrong names do on iOS.
  public convenience init?(name: String) { guard let recipe = recipes[name] else { return nil }; self.init(name: name, recipe: recipe) }
  public convenience init?(name: String, parameters: [String: Any]?) { self.init(name: name); for (key, value) in parameters ?? [:] { setValue(value, forKey: key) } }
  public convenience init?(name: String, withInputParameters parameters: [String: Any]?) { self.init(name: name, parameters: parameters) }
  open func copy(with zone: NSZone? = nil) -> Any { CIFilter(self) }
  open func setDefaults() { values = recipe?.defaults ?? [:] }
  /*override*/ open func setValue(_ value: Any?, forKey key: String) { values[key] = value }
  /*override*/ open func value(forKey key: String) -> Any? { key == kCIOutputImageKey ? outputImage : values[key] }
  open var inputKeys: [String] { ((recipe?.images ?? []) + (recipe.map { Array($0.defaults.keys) } ?? [])).sorted() }
  open var outputKeys: [String] { [kCIOutputImageKey] }
  open var attributes: [String: Any] { var all: [String: Any] = [kCIAttributeFilterName: name, kCIAttributeFilterDisplayName: name]; for key in inputKeys { all[key] = [String: Any]() }; return all }
  open var outputImage: CIImage? { recipe?.make(self) }
  open class func filterNames(inCategory category: String?) -> [String] { recipes.keys.sorted() }
  open class func filterNames(inCategories categories: [String]?) -> [String] { recipes.keys.sorted() }

  // Numbers may come as NSNumber or any of Swift's own.
  func number(_ key: String) -> Float {
    switch values[key] {
    case let v as Float: v
    case let v as Double: Float(v)
    case let v as CGFloat: Float(v)
    case let v as Int: Float(v)
    case let v as NSNumber: v.floatValue
    default: 0
    }
  }
  func image(_ key: String = kCIInputImageKey) -> CIImage? { values[key] as? CIImage }
  func color(_ key: String) -> CIColor { values[key] as? CIColor ?? .clear }
  func vector(_ key: String) -> CIVector { values[key] as? CIVector ?? CIVector(values: []) }
  func point(_ key: String) -> CGPoint { values[key] as? CGPoint ?? vector(key).cgPointValue }
  func set(_ value: Any?, _ key: String) { setValue(value, forKey: key) }
}

func brightness(_ v: SIMD4<Float>) -> Float { 0.2126 * v.x + 0.7152 * v.y + 0.0722 * v.z }
func rgb(_ v: SIMD4<Float>, _ change: (Float) -> Float) -> SIMD4<Float> { .init(change(v.x), change(v.y), change(v.z), v.w) }
func mix(_ a: SIMD4<Float>, _ b: SIMD4<Float>, _ t: Float) -> SIMD4<Float> { a + (b - a) * t }
func onColor(_ defaults: [String: Any] = [:], _ make: @escaping (CIFilter) -> (SIMD4<Float>) -> SIMD4<Float>) -> Recipe { Recipe(defaults) { f in f.image()?.mapped(make(f)) } }
func keepAlpha(_ v: SIMD4<Float>, _ w: Float) -> SIMD4<Float> { var v = v; v.w = w; return v }

/// Blending as the PDF standard has it: `mix` gets the plain colors, below and above.
func blend(_ mix: @escaping (Float, Float) -> Float) -> Recipe {
  Recipe(images: [kCIInputImageKey, kCIInputBackgroundImageKey]) { f in
    guard let top = f.image() else { return nil }
    guard let below = f.image(kCIInputBackgroundImageKey) else { return top }
    return top.blended(with: below) { s, b in
      if s.w == 0 { return b }; if b.w == 0 { return s }
      var out = s * (1 - b.w) + b * (1 - s.w)
      for c in 0..<3 { out[c] += s.w * b.w * mix(b[c] / b.w, s[c] / s.w) }
      out.w = s.w + b.w - s.w * b.w
      return out
    }
  }
}
func composite(_ mix: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> Recipe {
  Recipe(images: [kCIInputImageKey, kCIInputBackgroundImageKey]) { f in
    guard let top = f.image() else { return nil }
    return f.image(kCIInputBackgroundImageKey).map { top.blended(with: $0, mix) }
  }
}
func blendWithMask(_ share: @escaping (SIMD4<Float>) -> Float) -> Recipe {
  Recipe(images: [kCIInputImageKey, kCIInputBackgroundImageKey, kCIInputMaskImageKey]) { f in
    guard let top = f.image() else { return nil }
    let below = f.image(kCIInputBackgroundImageKey) ?? .empty(), mask = f.image(kCIInputMaskImageKey) ?? .empty()
    let a = top.render, b = below.render, m = mask.render
    return CIImage(top.extent.union(below.extent)) { area in
      var out = a(area); let under = b(area), masks = m(area)
      for i in out.data.indices { out.data[i] = mix(under.data[i], out.data[i], min(max(share(masks.data[i]), 0), 1)) }
      return out
    }
  }
}
/// Black at the edges of a photo, tones and so on, as a matrix on the light and a curve on what the eye sees
private func photo(saturation: Float, contrast: Float, lift: Float, tint: SIMD3<Float>) -> Recipe {
  onColor(["inputExtrapolate": false]) { _ in { v in
    let grey = brightness(v)
    var out = v
    for c in 0..<3 {
      let light = max(grey + (v[c] - grey) * saturation, 0)
      out[c] = linear(min(max((encoded(light) - 0.5) * contrast + 0.5 + lift, 0), 1) * tint[c])
    }
    return out
  } }
}
func gradient(_ f: CIFilter, _ place: @escaping (Float, Float) -> Float) -> CIImage {
  let from = f.color("inputColor0").premultiplied, to = f.color("inputColor1").premultiplied
  return CIImage(.infinite) { Pixels($0) { x, y in mix(from, to, min(max(place(Float(x) + 0.5, Float(y) + 0.5), 0), 1)) } }
}
func neighbours(_ f: CIFilter, _ radius: Int, _ pick: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>) -> CIImage? {
  guard let image = f.image() else { return nil }
  let render = image.render
  return CIImage(image.extent.insetBy(dx: -CGFloat(radius), dy: -CGFloat(radius))) { area in
    let all = render(area.grown(radius))
    return Pixels(area) { x, y in
      var best = all.at(x, y)
      for j in -radius...radius { for i in -radius...radius where i * i + j * j <= radius * radius { best = pick(best, all.at(x + i, y + j)) } }
      return best
    }
  }
}

let recipes: [String: Recipe] = {
  var all: [String: Recipe] = [:]
  let center = CIVector(x: 150, y: 150)

  // Blur
  all["CIGaussianBlur"] = Recipe([kCIInputRadiusKey: 10]) { f in f.image()?.blurred(f.number(kCIInputRadiusKey)) }
  all["CIBoxBlur"] = Recipe([kCIInputRadiusKey: 10]) { f in
    guard let image = f.image() else { return nil }
    let reach = max(Int(f.number(kCIInputRadiusKey) / 2), 0), kernel = [Float](repeating: 1 / Float(2 * reach + 1), count: 2 * reach + 1), render = image.render
    return CIImage(image.extent.insetBy(dx: -CGFloat(reach), dy: -CGFloat(reach))) { convolved(render($0.grown(reach)), kernel, $0) }
  }
  all["CIUnsharpMask"] = Recipe([kCIInputRadiusKey: 2.5, kCIInputIntensityKey: 0.5]) { f in
    guard let image = f.image() else { return nil }
    let amount = f.number(kCIInputIntensityKey), soft = image.clampedToExtent().blurred(f.number(kCIInputRadiusKey)).cropped(to: image.extent)
    return image.blended(with: soft) { a, b in keepAlpha(a + (a - b) * amount, a.w).clamped(lowerBound: .zero, upperBound: .init(repeating: a.w)) }
  }
  all["CISharpenLuminance"] = Recipe([kCIInputSharpnessKey: 0.4, kCIInputRadiusKey: 1.69]) { f in
    guard let image = f.image() else { return nil }
    let amount = f.number(kCIInputSharpnessKey), soft = image.clampedToExtent().blurred(f.number(kCIInputRadiusKey)).cropped(to: image.extent)
    return image.blended(with: soft) { a, b in let more = (brightness(a) - brightness(b)) * amount; return rgb(a) { min(max($0 + more, 0), a.w) } }
  }
  all["CIMorphologyMaximum"] = Recipe([kCIInputRadiusKey: 0]) { f in neighbours(f, Int(f.number(kCIInputRadiusKey))) { pointwiseMax($0, $1) } }
  all["CIMorphologyMinimum"] = Recipe([kCIInputRadiusKey: 0]) { f in neighbours(f, Int(f.number(kCIInputRadiusKey))) { pointwiseMin($0, $1) } }

  // Color
  all["CIColorControls"] = onColor([kCIInputSaturationKey: 1, kCIInputBrightnessKey: 0, kCIInputContrastKey: 1]) { f in
    let s = f.number(kCIInputSaturationKey), b = f.number(kCIInputBrightnessKey), c = f.number(kCIInputContrastKey)
    return { v in let grey = brightness(v); return rgb(v) { ((grey + ($0 - grey) * s) + b - 0.5) * c + 0.5 } }
  }
  all["CIExposureAdjust"] = onColor([kCIInputEVKey: 0]) { f in let k = pow(2, f.number(kCIInputEVKey)); return { v in rgb(v) { $0 * k } } }
  all["CIGammaAdjust"] = onColor(["inputPower": 1]) { f in let p = f.number("inputPower"); return { v in rgb(v) { pow(max($0, 0), p) } } }
  all["CIVibrance"] = onColor(["inputAmount": 0]) { f in
    let amount = f.number("inputAmount")
    return { v in let grey = brightness(v), spread = max(v.x, v.y, v.z) - min(v.x, v.y, v.z), k = 1 + amount * (1 - min(spread, 1)); return rgb(v) { grey + ($0 - grey) * k } }
  }
  all["CIHueAdjust"] = onColor([kCIInputAngleKey: 0]) { f in
    let a = f.number(kCIInputAngleKey), c = cos(a), s = sin(a)
    return { v in
      let r = SIMD3(0.213 + c * 0.787 - s * 0.213, 0.715 - c * 0.715 - s * 0.715, 0.072 - c * 0.072 + s * 0.928)
      let g = SIMD3(0.213 - c * 0.213 + s * 0.143, 0.715 + c * 0.285 + s * 0.140, 0.072 - c * 0.072 - s * 0.283)
      let b = SIMD3(0.213 - c * 0.213 - s * 0.787, 0.715 - c * 0.715 + s * 0.715, 0.072 + c * 0.928 + s * 0.072)
      let p = SIMD3(v.x, v.y, v.z)
      return .init((r * p).sum(), (g * p).sum(), (b * p).sum(), v.w)
    }
  }
  all["CIColorInvert"] = onColor { _ in { v in rgb(v) { v.w - $0 } } }
  all["CIColorMatrix"] = onColor(["inputRVector": CIVector(x: 1, y: 0, z: 0, w: 0), "inputGVector": CIVector(x: 0, y: 1, z: 0, w: 0), "inputBVector": CIVector(x: 0, y: 0, z: 1, w: 0), "inputAVector": CIVector(x: 0, y: 0, z: 0, w: 1), "inputBiasVector": CIVector(x: 0, y: 0, z: 0, w: 0)]) { f in
    func row(_ key: String) -> SIMD4<Float> { let v = f.vector(key); return .init(Float(v.x), Float(v.y), Float(v.z), Float(v.w)) }
    let r = row("inputRVector"), g = row("inputGVector"), b = row("inputBVector"), a = row("inputAVector"), bias = row("inputBiasVector")
    return { v in SIMD4((v * r).sum(), (v * g).sum(), (v * b).sum(), (v * a).sum()) + bias }
  }
  all["CIColorClamp"] = onColor(["inputMinComponents": CIVector(x: 0, y: 0, z: 0, w: 0), "inputMaxComponents": CIVector(x: 1, y: 1, z: 1, w: 1)]) { f in
    func row(_ key: String) -> SIMD4<Float> { let v = f.vector(key); return .init(Float(v.x), Float(v.y), Float(v.z), Float(v.w)) }
    let low = row("inputMinComponents"), high = row("inputMaxComponents")
    return { pointwiseMin(pointwiseMax($0, low), high) }
  }
  all["CIColorMonochrome"] = onColor([kCIInputColorKey: CIColor(red: 0.6, green: 0.45, blue: 0.3), kCIInputIntensityKey: 1]) { f in
    let tint = f.color(kCIInputColorKey).light, amount = f.number(kCIInputIntensityKey)
    // The tint laid over the brightness: dark places get more of it, bright ones go to white
    return { v in
      let y = v.w > 0 ? brightness(v) / v.w : 0, toned = y < 0.5 ? tint * (2 * y) : SIMD4(repeating: 1) - (SIMD4(repeating: 1) - tint) * (2 - 2 * y)
      return keepAlpha(mix(v, toned * v.w, amount), v.w)
    }
  }
  all["CIFalseColor"] = onColor(["inputColor0": CIColor(red: 0.3, green: 0, blue: 0), "inputColor1": CIColor(red: 1, green: 0.9, blue: 0.8)]) { f in
    let dark = f.color("inputColor0").light, bright = f.color("inputColor1").light
    return { v in var out = mix(dark, bright, min(max(brightness(v), 0), 1)); out.w *= v.w; return out }
  }
  all["CISepiaTone"] = onColor([kCIInputIntensityKey: 1]) { f in
    let amount = f.number(kCIInputIntensityKey)
    return { v in
      let r = encoded(max(v.x, 0)), g = encoded(max(v.y, 0)), b = encoded(max(v.z, 0))
      let brown = SIMD4(linear(min(0.393 * r + 0.769 * g + 0.189 * b, 1)), linear(min(0.349 * r + 0.686 * g + 0.168 * b, 1)), linear(min(0.272 * r + 0.534 * g + 0.131 * b, 1)), v.w)
      return mix(v, brown, amount)
    }
  }
  all["CIColorPosterize"] = onColor(["inputLevels": 6]) { f in let n = max(f.number("inputLevels"), 2) - 1; return { v in rgb(v) { (min(max($0, 0), 1) * n).rounded() / n } } }
  all["CIColorThreshold"] = onColor(["inputThreshold": 0.5]) { f in let t = f.number("inputThreshold"); return { v in rgb(v) { $0 >= t ? 1 : 0 } } }
  all["CIMaskToAlpha"] = onColor { _ in { v in .init(1, 1, 1, min(max(v.y, 0), 1)) } }
  all["CIMaximumComponent"] = onColor { _ in { v in let m = max(v.x, v.y, v.z); return rgb(v) { _ in m } } }
  all["CIMinimumComponent"] = onColor { _ in { v in let m = min(v.x, v.y, v.z); return rgb(v) { _ in m } } }
  all["CILinearToSRGBToneCurve"] = onColor { _ in { v in rgb(v) { encoded(max($0, 0)) } } }
  all["CISRGBToneCurveToLinear"] = onColor { _ in { v in rgb(v) { linear(max($0, 0)) } } }
  // Apple's recipes for these aren't public, so they only go the same way.
  all["CIPhotoEffectMono"] = photo(saturation: 0, contrast: 1, lift: 0, tint: .one)
  // Grey as old television counts it, through a soft curve measured at 17 points
  let soft: [Float] = [0.094, 0.148, 0.213, 0.277, 0.346, 0.409, 0.479, 0.545, 0.61, 0.667, 0.72, 0.768, 0.808, 0.848, 0.878, 0.906, 0.922]
  all["CIPhotoEffectTonal"] = onColor(["inputExtrapolate": false]) { _ in { v in
    let g = 0.299 * encoded(max(v.x, 0)) + 0.587 * encoded(max(v.y, 0)) + 0.114 * encoded(max(v.z, 0)), p = min(g, 1) * 16, i = min(Int(p), 15), l = linear(soft[i] + (soft[i + 1] - soft[i]) * (p - Float(i)))
    return .init(l, l, l, v.w)
  } }
  all["CIPhotoEffectNoir"] = photo(saturation: 0, contrast: 1.35, lift: -0.02, tint: .one)
  all["CIPhotoEffectFade"] = photo(saturation: 0.7, contrast: 0.8, lift: 0.06, tint: .one)
  all["CIPhotoEffectChrome"] = photo(saturation: 1.3, contrast: 1.1, lift: 0, tint: .one)
  all["CIPhotoEffectProcess"] = photo(saturation: 0.9, contrast: 1.05, lift: 0.02, tint: .init(0.94, 1, 1))
  all["CIPhotoEffectTransfer"] = photo(saturation: 0.9, contrast: 0.95, lift: 0.03, tint: .init(1, 0.97, 0.88))
  all["CIPhotoEffectInstant"] = photo(saturation: 0.75, contrast: 0.9, lift: 0.04, tint: .init(1, 0.98, 0.92))
  all["CIVignette"] = Recipe([kCIInputRadiusKey: 1, kCIInputIntensityKey: 0]) { f in
    guard let image = f.image() else { return nil }
    if image.extent.isInfinite { return image }
    let e = image.extent, x0 = Float(e.midX), y0 = Float(e.midY), half = Float(hypot(e.width, e.height) / 2), amount = f.number(kCIInputIntensityKey), radius = max(f.number(kCIInputRadiusKey), 0.01), render = image.render
    return CIImage(e) { area in let all = render(area); return Pixels(area) { x, y in
      let far = hypot(Float(x) + 0.5 - x0, Float(y) + 0.5 - y0) / half / radius, v = all.at(x, y)
      return rgb(v) { $0 * max(1 - amount * min(far * far, 1) * 0.6, 0) }
    } }
  }

  // Two pictures
  all["CISourceOverCompositing"] = composite { $0 + $1 * (1 - $0.w) }
  all["CISourceInCompositing"] = composite { $0 * $1.w }
  all["CISourceOutCompositing"] = composite { $0 * (1 - $1.w) }
  all["CISourceAtopCompositing"] = composite { $0 * $1.w + $1 * (1 - $0.w) }
  all["CIAdditionCompositing"] = composite { let sum = $0 + $1; return sum.w > 1 ? sum / sum.w : sum }  // alpha is added too, and more than all is no more
  all["CIMultiplyCompositing"] = composite { $0 * $1 }
  all["CIMaximumCompositing"] = composite { pointwiseMax($0, $1) }
  all["CIMinimumCompositing"] = composite { pointwiseMin($0, $1) }
  all["CIMultiplyBlendMode"] = blend { $0 * $1 }
  all["CIScreenBlendMode"] = blend { $0 + $1 - $0 * $1 }
  all["CIOverlayBlendMode"] = blend { b, s in b <= 0.5 ? 2 * b * s : 1 - 2 * (1 - b) * (1 - s) }
  all["CIHardLightBlendMode"] = blend { b, s in s <= 0.5 ? 2 * b * s : 1 - 2 * (1 - b) * (1 - s) }
  all["CISoftLightBlendMode"] = blend { b, s in s <= 0.5 ? b - (1 - 2 * s) * b * (1 - b) : b + (2 * s - 1) * ((b <= 0.25 ? ((16 * b - 12) * b + 4) * b : max(b, 0).squareRoot()) - b) }
  all["CIDarkenBlendMode"] = blend { min($0, $1) }
  all["CILightenBlendMode"] = blend { max($0, $1) }
  all["CIDifferenceBlendMode"] = blend { abs($0 - $1) }
  all["CIExclusionBlendMode"] = blend { $0 + $1 - 2 * $0 * $1 }
  all["CIColorDodgeBlendMode"] = blend { b, s in b == 0 ? 0 : s >= 1 ? 1 : min(1, b / (1 - s)) }
  all["CIColorBurnBlendMode"] = blend { b, s in b >= 1 ? 1 : s <= 0 ? 0 : 1 - min(1, (1 - b) / s) }
  all["CIBlendWithMask"] = blendWithMask(brightness)
  all["CIBlendWithAlphaMask"] = blendWithMask { $0.w }
  all["CIDissolveTransition"] = Recipe([kCIInputTimeKey: 0], images: [kCIInputImageKey, kCIInputTargetImageKey]) { f in
    guard let from = f.image(), let to = f.image(kCIInputTargetImageKey) else { return nil }
    let t = min(max(f.number(kCIInputTimeKey), 0), 1)
    return from.blended(with: to) { mix($0, $1, t) }
  }

  // Shape
  all["CIAffineTransform"] = Recipe([kCIInputTransformKey: CGAffineTransform.identity]) { f in f.image()?.transformed(by: f.value(forKey: kCIInputTransformKey) as? CGAffineTransform ?? .identity) }
  all["CIAffineClamp"] = Recipe([kCIInputTransformKey: CGAffineTransform.identity]) { f in f.image()?.transformed(by: f.value(forKey: kCIInputTransformKey) as? CGAffineTransform ?? .identity).clampedToExtent() }
  all["CICrop"] = Recipe(["inputRectangle": CIVector(cgRect: .infinite)]) { f in f.image()?.cropped(to: f.value(forKey: "inputRectangle") as? CGRect ?? f.vector("inputRectangle").cgRectValue) }
  all["CILanczosScaleTransform"] = Recipe([kCIInputScaleKey: 1, kCIInputAspectRatioKey: 1]) { f in
    let s = CGFloat(f.number(kCIInputScaleKey)), ratio = CGFloat(f.number(kCIInputAspectRatioKey))
    return s > 0 && ratio > 0 ? f.image()?.transformed(by: .init(scaleX: s * ratio, y: s)) : nil
  }
  all["CIPixellate"] = Recipe([kCIInputCenterKey: center, kCIInputScaleKey: 8]) { f in
    guard let image = f.image() else { return nil }
    let size = max(f.number(kCIInputScaleKey), 1), c = f.point(kCIInputCenterKey), cx = Float(c.x), cy = Float(c.y), render = image.render, reach = Int(size.rounded(.up)) + 1
    func middle(_ v: Int, _ c: Float) -> Float { ((Float(v) + 0.5 - c) / size).rounded(.down) * size + size / 2 + c }
    return CIImage(image.extent.isInfinite ? image.extent : image.extent.insetBy(dx: -CGFloat(size), dy: -CGFloat(size))) { area in
      let all = render(area.grown(reach)); return Pixels(area) { all.near(middle($0, cx), middle($1, cy)) }
    }
  }
  // How much each color changes from one pixel to the next, in both directions
  all["CIEdges"] = Recipe([kCIInputIntensityKey: 1]) { f in
    guard let image = f.image() else { return nil }
    let strength = f.number(kCIInputIntensityKey), render = image.render
    return CIImage(image.extent) { area in
      let all = render(area.grown(2))
      return Pixels(area) { px, py in
        let x = Float(px) + 0.5, y = Float(py) + 0.5
        let a = all.near(x + 1, y + 1) - all.near(x, y), b = all.near(x + 1, y) - all.near(x, y + 1)
        var edge = (a * a + b * b).squareRoot() * strength
        edge = pointwiseMin(edge, .one); edge.w = all.near(x, y).w
        return edge
      }
    }
  }
  // Every point takes the color of the nearest of a loose grid of seeds.
  all["CICrystallize"] = Recipe([kCIInputRadiusKey: 20, kCIInputCenterKey: center]) { f in
    guard let image = f.image() else { return nil }
    let size = max(f.number(kCIInputRadiusKey), 1), c = f.point(kCIInputCenterKey), cx = Float(c.x), cy = Float(c.y), render = image.render, reach = Int(2 * size) + 2
    func seed(_ column: Int, _ row: Int) -> (x: Float, y: Float) {
      var h = UInt32(truncatingIfNeeded: column) &* 0x9E37_79B1 ^ UInt32(truncatingIfNeeded: row) &* 0x85EB_CA77
      h = (h ^ h >> 15) &* 0x2C1B_3C6D; h ^= h >> 12
      return ((Float(column) + Float(h & 0xFFFF) / 65535) * size + cx, (Float(row) + Float(h >> 16) / 65535) * size + cy)
    }
    return CIImage(image.extent) { area in
      let all = render(area.grown(reach))
      return Pixels(area) { px, py in
        let x = Float(px) + 0.5, y = Float(py) + 0.5, column = Int(((x - cx) / size).rounded(.down)), row = Int(((y - cy) / size).rounded(.down))
        var best = seed(column, row), distance = Float.infinity
        for r in row - 1...row + 1 { for k in column - 1...column + 1 {
          let s = seed(k, r), d = (s.x - x) * (s.x - x) + (s.y - y) * (s.y - y)
          if d < distance { (best, distance) = (s, d) }
        } }
        return all.near(best.x, best.y)
      }
    }
  }

  // Measures
  all["CILabDeltaE"] = Recipe(images: [kCIInputImageKey, "inputImage2"]) { f in
    guard let one = f.image(), let two = f.image("inputImage2") else { return f.image() }
    return one.blended(with: two) { let d = $0 == $1 ? 0 : labDifference(lab($0), lab($1)); return .init(d, d, d, 1) }
  }
  func area(_ start: SIMD4<Float>, _ add: @escaping (SIMD4<Float>, SIMD4<Float>) -> SIMD4<Float>, mean: Bool = false) -> Recipe {
    Recipe([kCIInputExtentKey: CIVector(x: 0, y: 0, z: 640, w: 80)]) { f in
      guard let image = f.image() else { return nil }
      let rect = (f.value(forKey: kCIInputExtentKey) as? CGRect ?? f.vector(kCIInputExtentKey).cgRectValue).intersection(image.extent), render = image.render
      let value = Cache { () -> SIMD4<Float> in
        let part = Area(rect); if part.width == 0 || part.height == 0 { return .zero }
        let all = render(part); if !mean { return all.data.reduce(start, add) }
        // In Double, or small numbers get lost in the big sum
        var sum = SIMD4<Double>.zero; for one in all.data { sum += SIMD4<Double>(one) }
        return SIMD4<Float>(sum / Double(all.data.count))
      }
      return CIImage(CGRect(x: 0, y: 0, width: 1, height: 1)) { let one = value.value; return Pixels($0) { x, y in x == 0 && y == 0 ? one : .zero } }
    }
  }
  all["CIAreaAverage"] = area(.zero, { $0 + $1 }, mean: true)
  all["CIAreaMaximum"] = area(.init(repeating: -.infinity)) { pointwiseMax($0, $1) }
  all["CIAreaMinimum"] = area(.init(repeating: .infinity)) { pointwiseMin($0, $1) }
  // Pictures from nothing
  all["CIConstantColorGenerator"] = Recipe([kCIInputColorKey: CIColor.red], images: []) { CIImage(color: $0.color(kCIInputColorKey)) }
  all["CILinearGradient"] = Recipe(["inputPoint0": CIVector(x: 0, y: 0), "inputPoint1": CIVector(x: 200, y: 200), "inputColor0": CIColor.white, "inputColor1": CIColor.black], images: []) { f in
    let a = f.point("inputPoint0"), b = f.point("inputPoint1"), dx = Float(b.x - a.x), dy = Float(b.y - a.y), length = max(dx * dx + dy * dy, 1e-6), x0 = Float(a.x), y0 = Float(a.y)
    return gradient(f) { x, y in ((x - x0) * dx + (y - y0) * dy) / length }
  }
  all["CIRadialGradient"] = Recipe([kCIInputCenterKey: center, "inputRadius0": 5, "inputRadius1": 100, "inputColor0": CIColor.white, "inputColor1": CIColor.black], images: []) { f in
    let c = f.point(kCIInputCenterKey), cx = Float(c.x), cy = Float(c.y), r0 = f.number("inputRadius0"), width = max(f.number("inputRadius1") - r0, 1e-6)
    return gradient(f) { x, y in (hypot(x - cx, y - cy) - r0) / width }
  }
  all["CICheckerboardGenerator"] = Recipe([kCIInputCenterKey: center, "inputColor0": CIColor.white, "inputColor1": CIColor.black, kCIInputWidthKey: 80, kCIInputSharpnessKey: 1], images: []) { f in
    let c = f.point(kCIInputCenterKey), cx = Float(c.x), cy = Float(c.y), size = max(f.number(kCIInputWidthKey), 1)
    return gradient(f) { x, y in Float(abs(Int(((x - cx) / size).rounded(.down)) + Int(((y - cy) / size).rounded(.down))) % 2) }
  }
  all["CIQRCodeGenerator"] = Recipe(["inputCorrectionLevel": "M"], images: ["inputMessage"]) { f in
    guard let data = f.value(forKey: "inputMessage") as? Data ?? (f.value(forKey: "inputMessage") as? NSData).map({ $0 as Data }), let code = qrCode([UInt8](data), level: f.value(forKey: "inputCorrectionLevel") as? String ?? "M") else { return nil }
    // One white pixel all around, as Core Image leaves it
    let n = code.count, black = SIMD4<Float>(0, 0, 0, 1), white = SIMD4<Float>.one
    return CIImage(CGRect(x: 0, y: 0, width: n + 2, height: n + 2)) { Pixels($0) { x, y in
      guard x >= 0, y >= 0, x < n + 2, y < n + 2 else { return .zero }
      return x > 0 && y > 0 && x <= n && y <= n && code[n - y][x - 1] ? black : white
    } }
  }
  addDistortions(&all); addTiles(&all); addColors(&all); addEffects(&all); addMeasures(&all); addGenerators(&all); addTransitions(&all)
  return all
}()

func lab(_ v: SIMD4<Float>) -> SIMD3<Float> {
  func f(_ t: Float) -> Float { t > 216 / 24389 ? cbrtf(t) : (24389 / 27 * t + 16) / 116 }
  let x = f((0.4124564 * v.x + 0.3575761 * v.y + 0.1804375 * v.z) / 0.95047), y = f(0.2126729 * v.x + 0.7151522 * v.y + 0.0721750 * v.z), z = f((0.0193339 * v.x + 0.1191920 * v.y + 0.9503041 * v.z) / 1.08883)
  return .init(116 * y - 16, 500 * (x - y), 200 * (y - z))
}
/// CIE 1994, as for graphic arts. 2 is about what an eye just notices.
private func labDifference(_ p: SIMD3<Float>, _ q: SIMD3<Float>) -> Float {
  let c = hypotf(p.y, p.z), d = hypotf(q.y, q.z), l = p.x - q.x, chroma = c - d, a = p.y - q.y, b = p.z - q.z
  let hue = max(a * a + b * b - chroma * chroma, 0), sc = 1 + 0.045 * c, sh = 1 + 0.015 * c
  return min((l * l + chroma * chroma / (sc * sc) + hue / (sh * sh)).squareRoot(), 100)
}
