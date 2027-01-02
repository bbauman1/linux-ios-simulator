import CoreGraphics
import CoreVideo
import Foundation

extension CIImage {
  public convenience init(cvPixelBuffer b: CVPixelBuffer, options: [CIImageOption: Any]? = nil) {
    let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
    self.init(width: w, height: h) { b._simRGBA() ?? .init(repeating: 0, count: w * h * 4) }
    pixelBuffer = b
  }
  public convenience init(cvImageBuffer b: CVImageBuffer, options: [CIImageOption: Any]? = nil) { self.init(cvPixelBuffer: b, options: options) }
}
extension CIContext {
  public func render(_ image: CIImage, to surface: IOSurfaceRef, bounds: CGRect, colorSpace: CGColorSpace?) {
    var buffer: Unmanaged<CVPixelBuffer>?
    if CVPixelBufferCreateWithIOSurface(nil, surface, nil, &buffer) == kCVReturnSuccess, let buffer = buffer?.takeRetainedValue() { render(image, to: buffer, bounds: bounds, colorSpace: colorSpace) }
  }
  public func render(_ image: CIImage, to buffer: CVPixelBuffer) { render(image, to: buffer, bounds: CGRect(x: 0, y: 0, width: CVPixelBufferGetWidth(buffer), height: CVPixelBufferGetHeight(buffer)), colorSpace: CGColorSpace(name: CGColorSpace.sRGB)) }
  /// The picture's (0, 0) is the lower left corner of the buffer. Only what lies in `bounds` changes.
  public func render(_ image: CIImage, to buffer: CVPixelBuffer, bounds: CGRect, colorSpace: CGColorSpace?) {
    let w = CVPixelBufferGetWidth(buffer), h = CVPixelBufferGetHeight(buffer), all = CGRect(x: 0, y: 0, width: w, height: h), part = bounds.integral.intersection(all); guard !part.isEmpty else { return }
    var bytes = part == all ? [UInt8](repeating: 0, count: w * h * 4) : buffer._simRGBA() ?? .init(repeating: 0, count: w * h * 4)
    let top = h - Int(part.maxY), start = (top * w + Int(part.minX)) * 4
    bytes.withUnsafeMutableBytes { render(image, toBitmap: $0.baseAddress! + start, rowBytes: w * 4, bounds: part, format: .RGBA8, colorSpace: colorSpace) }
    buffer._simFill(rgba: bytes, rowBytes: w * 4)
  }
}
