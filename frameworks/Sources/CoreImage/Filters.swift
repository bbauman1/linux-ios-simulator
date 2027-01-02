import FoundationAdditions
import Foundation
import Synchronization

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
  /// The app's own filter that a registered name stands for
  private var own: CIFilter?
  public override init() { name = ""; recipe = nil; values = [:]; super.init(); name = "\(type(of: self))" }
  init(name: String, recipe: Recipe) { self.name = name; self.recipe = recipe; values = recipe.defaults }
  private init(_ other: CIFilter) { name = other.name; recipe = other.recipe; values = other.values; own = other.own?.copy() as? CIFilter }
  /// Names that aren't here give nil, as wrong names do on iOS.
  public convenience init?(name: String) {
    if let made = registered.withLock({ $0[name] })?.constructor.filter(withName: name) { self.init(); self.name = name; own = made; return }
    guard let recipe = recipes[name] else { return nil }; self.init(name: name, recipe: recipe)
  }
  public convenience init?(name: String, parameters: [String: Any]?) { self.init(name: name); for (key, value) in parameters ?? [:] { setValue(value, forKey: key) } }
  public convenience init?(name: String, withInputParameters parameters: [String: Any]?) { self.init(name: name, parameters: parameters) }
  open func copy(with zone: NSZone? = nil) -> Any { CIFilter(self) }
  open func setDefaults() { own?.setDefaults(); values = recipe?.defaults ?? [:] }
  /*override*/ open func setValue(_ value: Any?, forKey key: String) {
    if let own { return own.setValue(value, forKey: key) }
    if recipe == nil, _ownProperty?(self, key, .some(value)) != nil { return }
#if SIM_OBJC_RUNTIME
    if recipe == nil, responds(to: Selector("set\(key.prefix(1).uppercased())\(key.dropFirst()):")) { return super.setValue(value, forKey: key) }
#endif
    values[key] = value
  }
  /*override*/ open func value(forKey key: String) -> Any? {
    if key == kCIOutputImageKey { return outputImage }
    if let own { return own.value(forKey: key) }
    if let found = recipe == nil ? _ownProperty?(self, key, nil) : nil { return found }
#if SIM_OBJC_RUNTIME
    if recipe == nil, responds(to: Selector(key)) { return super.value(forKey: key) }
#endif
    return values[key]
  }
  open var inputKeys: [String] {
    if let own { return own.inputKeys }
    guard let recipe else { return Mirror(reflecting: self).children.compactMap(\.label).filter { $0.hasPrefix("input") } }
    return facts[name]?.keys ?? recipe.images + recipe.defaults.keys.sorted()
  }
  open var outputKeys: [String] { own?.outputKeys ?? facts[name]?.outputs ?? [kCIOutputImageKey] }
  open var attributes: [String: Any] {
    if let own { return (registered.withLock { $0[name]?.attributes } ?? [:]).merging(own.attributes) { $1 } }
    var all: [String: Any] = [kCIAttributeFilterName: name, kCIAttributeFilterDisplayName: name]
    if let known = facts[name] { all[kCIAttributeFilterDisplayName] = known.name; all[kCIAttributeFilterCategories] = known.categories; all[kCIAttributeFilterAvailable_iOS] = known.since; return all.merging(known.values) { $1 } }
    for key in inputKeys { all[key] = [kCIAttributeName: key, kCIAttributeClass: key.hasSuffix("Image") ? "CIImage" : "NSNumber"] }
    return all
  }
  open var outputImage: CIImage? { own?.outputImage ?? recipe?.make(self) }
  open class func filterNames(inCategory category: String?) -> [String] { filterNames(inCategories: category.map { [$0] }) }
  open class func filterNames(inCategories categories: [String]?) -> [String] {
    let wanted = categories ?? [], added = registered.withLock { all in all.filter { one in wanted.allSatisfy { (one.value.attributes[kCIAttributeFilterCategories] as? [String])?.contains($0) ?? false } }.keys }
    return (recipes.keys.filter { name in wanted.allSatisfy { facts[name]?.categories.contains($0) ?? false } } + added).sorted()
  }
  /// Gives a filter of the app's own a name, by which `CIFilter(name:)` and the lists of names find it.
  open class func registerName(_ name: String, constructor: any CIFilterConstructor, classAttributes: [String: Any] = [:]) { registered.withLock { $0[name] = (constructor, classAttributes) } }
  open class func localizedName(forFilterName name: String) -> String? { registered.withLock { $0[name]?.attributes[kCIAttributeFilterDisplayName] as? String } ?? facts[name]?.name }
  open class func localizedName(forCategory category: String) -> String { shownCategory(category) }
  open class func localizedDescription(forFilterName name: String) -> String? { nil }

  // Numbers may come as NSNumber or any of Swift's own.
  func number(_ key: String) -> Float {
    switch values[key] {
    case let v as Float: v
    case let v as Double: Float(v)
    case let v as CGFloat: Float(v)
    case let v as Int: Float(v)
    case let v as Bool: v ? 1 : 0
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

#if !SIM_OBJC_RUNTIME
extension CIFilter: _KeyValueReadable {
  /// `value(forKeyPath:)` is NSObject's, and for apps UIKit's.
  public func setValue(_ value: Any?, forKeyPath path: String) { setValue(value, forKey: path) }
}
#endif

private let registered = Mutex<[String: (constructor: any CIFilterConstructor, attributes: [String: Any])]>([:])
/// Reads (nil) or writes a property of an app's own filter by its name. UIKit's Swift half knows them and sets this.
nonisolated(unsafe) public var _ownProperty: ((NSObject, String, Any??) -> Any?)?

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
    let a = top.lines, b = below.lines, m = mask.lines
    return CIImage(top.extent.union(below.extent), lines: { area in
      let over = a(area), under = b(area), masks = m(area)
      return { y, to in
        over(y, to)
        spare(area.width) { low in spare(area.width) { shares in under(y, low); masks(y, shares); for x in 0..<area.width { to[x] = mix(low[x], to[x], min(max(share(shares[x]), 0), 1)) } } }
      }
    })
  }
}
/// Black at the edges of a photo, tones and so on, as a matrix on the light and a curve on what the eye sees
/// One color of a photo effect: how much of each color counts, bent by a power, then a curve through nine points for what the eye sees
struct Tone {
  let share: SIMD3<Float>, bend: Float, curve: [Float]
  init(_ share: SIMD3<Float>, _ bend: Float, _ curve: [Float]) { self.share = share; self.bend = bend; self.curve = curve }
}
/// Three tones, for red, green and blue, worked out together. One tone is for all three colors.
struct Tones {
  private let shares: (SIMD4<Float>, SIMD4<Float>, SIMD4<Float>), bends: (Float, Float, Float), same: Bool, steps: Steps
  init(_ tones: [Tone]) {
    let t = tones.count == 1 ? [tones[0], tones[0], tones[0]] : tones
    shares = (.init(t[0].share, 0), .init(t[1].share, 0), .init(t[2].share, 0)); bends = (t[0].bend, t[1].bend, t[2].bend)
    same = bends.0 == bends.1 && bends.1 == bends.2
    steps = Steps { sums in
      let places = pointwiseMin(power(sums, .init(1 / (2.2 * t[0].bend), 1 / (2.2 * t[1].bend), 1 / (2.2 * t[2].bend), 1)), .one)
      func at(_ c: Int) -> Float { let curve = t[c].curve, p = places[c] * Float(curve.count - 1), i = min(Int(p), curve.count - 2); return curve[i] + (curve[i + 1] - curve[i]) * (p - Float(i)) }
      return linear(pointwiseMin(pointwiseMax(.init(at(0), at(1), at(2), 0), .zero), .one))
    }
  }
  func callAsFunction(_ v: SIMD4<Float>) -> SIMD4<Float> {
    var c = pointwiseMax(v, .zero); c.w = 0
    func bent(_ by: Float) -> SIMD4<Float> { by == 1 ? c : power(c, .init(repeating: by)) }
    let r = bent(bends.0), g = same ? r : bent(bends.1), b = same ? r : bent(bends.2)
    return keepAlpha(steps(.init((r * shares.0).sum(), (g * shares.1).sum(), (b * shares.2).sum(), 0)), v.w)
  }
}
/// Fitted to pictures of colors that Apple's filters made
private func photo(_ tones: [Tone]) -> Recipe { let tones = Tones(tones); return onColor(["inputExtrapolate": false]) { _ in { tones($0) } } }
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
    let reach = max((Int(f.number(kCIInputRadiusKey)) - 1) / 2, 0), kernel = [Float](repeating: 1 / Float(2 * reach + 1), count: 2 * reach + 1), render = image.render
    return CIImage(image.extent.insetBy(dx: -CGFloat(reach), dy: -CGFloat(reach))) { convolved(render($0.grown(reach)), kernel, $0) }
  }
  all["CIUnsharpMask"] = Recipe([kCIInputRadiusKey: 2.5, kCIInputIntensityKey: 0.5]) { f in
    guard let image = f.image() else { return nil }
    let amount = f.number(kCIInputIntensityKey), soft = image.clampedToExtent().blurred(f.number(kCIInputRadiusKey)).cropped(to: image.extent)
    return image.blended(with: soft) { a, b in keepAlpha(a + (a - b) * amount, a.w) }
  }
  all["CISharpenLuminance"] = Recipe([kCIInputSharpnessKey: 0.4, kCIInputRadiusKey: 1.69]) { f in
    guard let image = f.image() else { return nil }
    let amount = f.number(kCIInputSharpnessKey), soft = image.clampedToExtent().blurred(f.number(kCIInputRadiusKey)).cropped(to: image.extent)
    return image.blended(with: soft) { a, b in keepAlpha(a + (a - b) * amount, a.w) }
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
  // Pale colors change most, nothing leaves the range that can be shown, and skin hardly changes.
  all["CIVibrance"] = onColor(["inputAmount": 0]) { f in
    let amount = min(max(f.number("inputAmount"), -1), 1)
    return { v in
      let grey = (v.x + v.y + v.z) / 3, most = max(v.x, v.y, v.z), least = min(v.x, v.y, v.z), room = min(grey / max(grey - least, 1e-6), (1 - grey) / max(most - grey, 1e-6)) - 1
      guard most - least > 1e-6, amount != 0 else { return v }
      let red = most == v.x && v.y >= v.z ? (v.y - v.z) / (most - least) * 60 : 180  // the hue in degrees, where it may be skin
      let skin = min(max(min(red + 2, 58 - red) / 8, 0), 1) * min(max((0.98 - most) / 0.08, 0), 1), strength = 0.74 * (1 - 0.82 * skin)
      let k = amount < 0 ? amount * (strength + 0.11 * (1 - skin) / (1 + max(room, 0) * 4)) : room <= 0 ? 0 : 1 / (1 / (2.7 * strength * amount) / (2.7 * strength * amount) + 1 / (1.16 * strength * room) / (1.16 * strength * room)).squareRoot()
      return rgb(v) { $0 + ($0 - grey) * k }
    }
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
  let sepia = Tones([Tone(.init(0.2126, 0.7152, 0.0722), 1, [-0.018, 0.187, 0.337, 0.468, 0.587, 0.7, 0.804, 0.903, 1]), Tone(.init(0.2126, 0.7152, 0.0722), 1, [-0.044, 0.077, 0.212, 0.34, 0.47, 0.602, 0.734, 0.865, 0.995]), Tone(.init(0.2126, 0.7152, 0.0722), 1, [0.003, -0.004, 0.034, 0.128, 0.246, 0.389, 0.558, 0.75, 0.963])])
  all["CISepiaTone"] = onColor([kCIInputIntensityKey: 1]) { f in
    let amount = f.number(kCIInputIntensityKey)
    return { v in mix(v, sepia(v), amount) }
  }
  all["CIColorPosterize"] = onColor(["inputLevels": 6]) { f in let n = max(f.number("inputLevels"), 2) - 1; return { v in rgb(v) { (min(max($0, 0), 1) * n).rounded() / n } } }
  all["CIColorThreshold"] = onColor(["inputThreshold": 0.5]) { f in let t = f.number("inputThreshold"); return { v in rgb(v) { $0 >= t ? 1 : 0 } } }
  all["CIMaskToAlpha"] = onColor { _ in { v in .init(1, 1, 1, min(max(v.y, 0), 1)) } }
  all["CIMaximumComponent"] = onColor { _ in { v in let m = max(v.x, v.y, v.z); return rgb(v) { _ in m } } }
  all["CIMinimumComponent"] = onColor { _ in { v in let m = min(v.x, v.y, v.z); return rgb(v) { _ in m } } }
  all["CILinearToSRGBToneCurve"] = onColor { _ in { v in keepAlpha(encoded(pointwiseMax(v, .zero)), v.w) } }
  all["CISRGBToneCurveToLinear"] = onColor { _ in { v in keepAlpha(linear(pointwiseMax(v, .zero)), v.w) } }
  // Apple's recipes for these aren't public, so they only go the same way.
  // Grey as old television counts it, through a soft curve measured at 17 points
  let soft: [Float] = [0.094, 0.148, 0.213, 0.277, 0.346, 0.409, 0.479, 0.545, 0.61, 0.667, 0.72, 0.768, 0.808, 0.848, 0.878, 0.906, 0.922]
  all["CIPhotoEffectChrome"] = photo([.init([0.907,0.031,0.061], 1.50, [0.01,0.011,0.064,0.449,0.643,0.773,0.89,0.972,1.002]), .init([0.063,0.869,0.068], 0.85, [0.021,-0.001,0.107,0.454,0.629,0.743,0.836,0.927,1.01]), .init([-0.012,0.03,0.958], 1.50, [0.01,0.022,0.134,0.503,0.649,0.781,0.872,0.951,1.003])])
  all["CIPhotoEffectFade"] = photo([.init([0.532,0.424,-0.045], 1.06, [0.009,0.055,0.178,0.367,0.578,0.743,0.865,0.918,1.004]), .init([0.01,0.877,0.113], 0.53, [-0.02,0.066,0.202,0.359,0.542,0.689,0.793,0.879,0.981]), .init([0.04,0.444,0.516], 0.62, [-0.025,0.049,0.192,0.355,0.546,0.696,0.805,0.888,0.977])])
  all["CIPhotoEffectInstant"] = photo([.init([0.583,0.368,0.049], 0.83, [0.163,0.166,0.324,0.56,0.711,0.797,0.869,0.925,0.951]), .init([0.091,0.861,0.047], 0.99, [0.134,0.131,0.311,0.475,0.616,0.72,0.802,0.873,0.959]), .init([0.074,0.297,0.63], 0.66, [0.181,0.282,0.384,0.532,0.658,0.722,0.767,0.847,0.986])])
  all["CIPhotoEffectProcess"] = photo([.init([0.781,0.142,0.077], 1.20, [0.01,-0.007,0.015,-0.019,0.415,0.644,0.816,0.969,1.023]), .init([0.028,0.963,0.009], 1.05, [-0.029,0.111,0.275,0.441,0.585,0.712,0.822,0.919,1.007]), .init([0.005,0.03,0.965], 1.50, [0.126,0.212,0.372,0.492,0.56,0.62,0.684,0.763,0.864])])
  all["CIPhotoEffectTransfer"] = photo([.init([0.893,0.069,0.038], 0.49, [0.055,0.083,0.173,0.433,0.644,0.791,0.882,0.916,0.972]), .init([0.023,0.934,0.043], 0.94, [-0.021,0.093,0.221,0.409,0.583,0.7,0.789,0.861,0.902]), .init([0.165,0.018,0.817], 0.23, [0.072,0.082,0.199,0.332,0.463,0.595,0.701,0.82,0.912])])
  all["CIPhotoEffectNoir"] = photo([.init([0.811,0.089,0.1], 0.15, [0.012,0.025,0.08,0.194,0.36,0.539,0.681,0.811,0.974])])
  all["CIPhotoEffectMono"] = photo([.init([0.222,0.706,0.072], 1.02, [-0.015,0.067,0.194,0.346,0.512,0.675,0.817,0.934,0.998])])
  all["CIPhotoEffectTonal"] = onColor(["inputExtrapolate": false]) { _ in { v in
    let e = encoded(pointwiseMax(v, .zero)), g = 0.299 * e.x + 0.587 * e.y + 0.114 * e.z, p = min(g, 1) * 16, i = min(Int(p), 15), l = linear(soft[i] + (soft[i + 1] - soft[i]) * (p - Float(i)))
    return .init(l, l, l, v.w)
  } }
  all["CIVignette"] = Recipe([kCIInputRadiusKey: 1, kCIInputIntensityKey: 0]) { f in
    guard let image = f.image() else { return nil }
    if image.extent.isInfinite { return image }
    let e = image.extent, x0 = Float(e.midX), y0 = Float(e.midY), half = Float(hypot(e.width, e.height) / 2), amount = f.number(kCIInputIntensityKey), radius = max(f.number(kCIInputRadiusKey), 0.01)
    return image.placed { x, y, v in
      let u = (Float(x) + 0.5 - x0) / half / radius, w = (Float(y) + 0.5 - y0) / half / radius, k = max(1 - amount * min(u * u + w * w, 1) * 0.6, 0)
      return v * SIMD4(k, k, k, 1)
    }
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
  // How much each color changes across the two diagonals of four pixels, squared and added, as Apple does it
  all["CIEdges"] = Recipe([kCIInputIntensityKey: 1]) { f in
    guard let image = f.image() else { return nil }
    let strength = f.number(kCIInputIntensityKey), render = image.render
    return CIImage(image.extent) { area in
      let all = render(area.grown(2))
      return Pixels(area) { px, py in
        let x = Float(px) + 0.5, y = Float(py) + 0.5
        let a = all.near(x + 1, y - 1) - all.near(x, y), b = all.near(x + 1, y) - all.near(x, y - 1)
        var edge = (a * a + b * b) * strength
        edge.w = all.near(x, y).w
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
    Recipe([kCIInputExtentKey: CIVector(x: 0, y: 0, z: 0, w: 0)]) { f in
      guard let image = f.image() else { return nil }
      let rect = f.part(of: image), render = image.render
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
    } }.samplingNearest()
  }
  addDistortions(&all); addTiles(&all); addModels(&all); addColors(&all); addEffects(&all); addMeasures(&all); addGenerators(&all); addTransitions(&all); addMoreFilters(&all)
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
