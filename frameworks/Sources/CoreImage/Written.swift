// Colors and vectors as texts, pictures out of surfaces, and copies of pictures with other facts about them.
import CoreGraphics
import CoreVideo
import Foundation
import IOSurface

private func text(_ v: CGFloat) -> String { String(format: "%g", Double(v)) }
private func numbers(_ text: String) -> [CGFloat] {
  text.split { " ,[]()\t\n".contains($0) }.prefix { Double($0) != nil }.map { CGFloat(Double($0)!) }
}
extension CIColor {
  /// Red, green, blue and alpha, as in "0.2 0.4 0.6 1"
  public var stringRepresentation: String { [red, green, blue, alpha].map(text).joined(separator: " ") }
  public convenience init(string representation: String) {
    let n = numbers(representation), at = { (i: Int) in i < n.count ? n[i] : 0 }
    self.init(red: at(0), green: at(1), blue: at(2), alpha: n.isEmpty ? 0 : n.count > 3 ? n[3] : 1)
  }
}
extension CIVector {
  /// As in "[1 0.5 0.3]"
  public var stringRepresentation: String { "[" + values.map(text).joined(separator: " ") + "]" }
  public convenience init(string representation: String) { self.init(values: numbers(representation)) }
  public convenience init(cgAffineTransform m: CGAffineTransform) { self.init(values: [m.a, m.b, m.c, m.d, m.tx, m.ty]) }
  public var cgAffineTransformValue: CGAffineTransform { CGAffineTransform(a: value(at: 0), b: value(at: 1), c: value(at: 2), d: value(at: 3), tx: value(at: 4), ty: value(at: 5)) }
}
extension CIImage {
  static func buffer(of surface: IOSurfaceRef) -> CVPixelBuffer {
    var made: Unmanaged<CVPixelBuffer>?
    guard CVPixelBufferCreateWithIOSurface(nil, surface, nil, &made) == kCVReturnSuccess, let made else { fatalError("Core Image can't read a surface of this format") }
    return made.takeRetainedValue()
  }
  public convenience init(ioSurface surface: IOSurfaceRef, options: [CIImageOption: Any]? = nil) { self.init(cvPixelBuffer: CIImage.buffer(of: surface), options: options) }

  private func same() -> CIImage {
    let c = CIImage(extent, lines: lines); (c.properties, c.keepsSquares, c.contentHeadroom, c.contentAverageLightLevel) = (properties, keepsSquares, contentHeadroom, contentAverageLightLevel); return c
  }
  public func settingProperties(_ properties: [AnyHashable: Any]) -> CIImage {
    let c = same(); c.properties = Dictionary(properties.compactMap { k, v in (k.base as? String ?? (k.base as? NSString).map { String(describing: $0) }).map { ($0, v) } }) { $1 }; return c
  }
  public func settingContentHeadroom(_ headroom: Float) -> CIImage { let c = same(); c.contentHeadroom = headroom >= 1 ? headroom : 0; return c }
  public func settingContentAverageLightLevel(_ average: Float) -> CIImage { let c = same(); c.contentAverageLightLevel = max(0, average); return c }

  /// The picture's pixels are worked out once, when something first asks for them, and kept.
  public func insertingIntermediate() -> CIImage { insertingIntermediate(cache: true) }
  public func insertingIntermediate(cache: Bool) -> CIImage {
    guard cache, !extent.isInfinite, !extent.isEmpty, extent.width * extent.height < 67_108_864 else { return self }
    let whole = Area(extent), render = render, kept = Cache { render(whole) }, c = CIImage(extent) { area in let all = kept.value; return Pixels(area) { all.at($0, $1) } }
    (c.properties, c.keepsSquares, c.contentHeadroom, c.contentAverageLightLevel) = (properties, keepsSquares, contentHeadroom, contentAverageLightLevel); return c
  }
  public func insertingTiledIntermediate() -> CIImage { insertingIntermediate() }

  /// L from 0 to 100, a and b around 0
  public func convertingWorkingSpaceToLab() -> CIImage { applyingFilter("CIConvertRGBtoLab") }
  public func convertingLabToWorkingSpace() -> CIImage { applyingFilter("CIConvertLabToRGB") }

  /// Whether it is known that nothing in it is transparent
  public var isOpaque: Bool {
    if let i = cgImage { return [.none, .noneSkipFirst, .noneSkipLast].contains(i.alphaInfo) }
    return pixelBuffer.map { [kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8Planar, kCVPixelFormatType_24RGB].contains(CVPixelBufferGetPixelFormatType($0)) } ?? false
  }
  /// A gain map says by itself how bright it makes a picture. Without that the picture stays as it is.
  public func applyingGainMap(_ gainmap: CIImage) -> CIImage { self }
  public func applyingGainMap(_ gainmap: CIImage, headroom: Float) -> CIImage { self }
}
