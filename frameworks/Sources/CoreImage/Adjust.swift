import CoreGraphics
import Foundation

// The filters that make a photo look better by itself, chosen from how light and colorful its pixels are. Apple doesn't say
// how it chooses, so this only goes in the same direction.
extension CIImage {
  public func autoAdjustmentFilters() -> [CIFilter] { autoAdjustmentFilters(options: nil) }
  public func autoAdjustmentFilters(options: [CIImageAutoAdjustmentOption: Any]? = nil) -> [CIFilter] {
    func wants(_ option: CIImageAutoAdjustmentOption) -> Bool { (options?[option] as? NSNumber)?.boolValue ?? (options?[option] as? Bool) ?? true }
    guard wants(.enhance), !extent.isInfinite, extent.width >= 1, extent.height >= 1 else { return [] }
    // At most 64 pixels each way are enough to judge by.
    let k = min(64 / max(extent.width, extent.height), 1), small = transformed(by: CGAffineTransform(scaleX: k, y: k))
    let seen = small.render(Area(small.extent.integral)).data.filter { $0.w > 0.5 }; guard !seen.isEmpty else { return [] }
    func shown(_ v: Float) -> Float { let v = min(max(v, 0), 1); return v <= 0.0031308 ? v * 12.92 : 1.055 * pow(v, 1 / 2.4) - 0.055 }
    let lights = seen.map { shown(brightness($0) / $0.w) }.sorted(), n = lights.count
    let dark = min(lights[n / 100], 0.2), middle = lights[n / 2], bright = max(lights[n - 1 - n / 100], 0.8)
    let strength = seen.reduce(Float(0)) { sum, p in let high = max(p.x, p.y, p.z); return sum + (high > 0 ? (high - max(min(p.x, p.y, p.z), 0)) / high : 0) } / Float(n)
    var filters: [CIFilter] = []
    func add(_ name: String, _ values: [String: Any]) { if let filter = CIFilter(name: name, parameters: values.merging([kCIInputImageKey: filters.last?.outputImage ?? self]) { $1 }) { filters.append(filter) } }
    // Pale pictures get more color, strong ones hardly any.
    add("CIVibrance", ["inputAmount": Double(max(0.4 * (1 - strength), 0))])
    // The darkest and brightest pixels move to the ends, and the middle a third of the way to one half.
    func place(_ x: Float) -> Float { min(max((x - dark) / (bright - dark), 0), 1) }
    let lift = (0.5 - place(middle)) / 3
    add("CIToneCurve", Dictionary(uniqueKeysWithValues: (0..<5).map { i in
      let x = Float(i) / 4, y = min(max(place(x) + lift * 4 * x * (1 - x), 0), 1); return ("inputPoint\(i)", CIVector(x: CGFloat(x), y: CGFloat(y)) as Any)
    }))
    let shadows = Float(lights.prefix { $0 < 0.25 }.count) / Float(n)
    if shadows > 0.1 { add("CIHighlightShadowAdjust", ["inputShadowAmount": Double(min(shadows, 0.6)), "inputHighlightAmount": 1.0]) }
    return filters
  }

  /// The part of `image` that `rect` of this picture is made from. Not followed through the filters: it is all of the image.
  public func regionOfInterest(for image: CIImage, in rect: CGRect) -> CGRect { rect.isNull || rect.isEmpty || !rect.intersects(extent) ? .null : image.extent }
}

extension CIImage {
  public func orientationTransform(forExifOrientation number: Int32) -> CGAffineTransform { CGImagePropertyOrientation(rawValue: UInt32(clamping: number)).map { orientationTransform(for: $0) } ?? .identity }
}
