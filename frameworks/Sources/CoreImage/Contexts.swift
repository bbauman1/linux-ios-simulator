import Foundation
import Metal

// The less common ways to make a context and to get pictures out of it.

extension CIContext {
  public convenience init(mtlDevice: any MTLDevice) { self.init() }
  public convenience init(mtlCommandQueue: any MTLCommandQueue) { self.init() }
  /// There are no graphics cards without a screen here.
  public convenience init?(forOfflineGPUAtIndex index: UInt32) { nil }
  public class func offlineGPUCount() -> UInt32 { 0 }
  public func inputImageMaximumSize() -> CGSize { CGSize(width: 32768, height: 32768) }
  public func outputImageMaximumSize() -> CGSize { CGSize(width: 32768, height: 32768) }
  public func reclaimResources() {}

  public func createCGImage(_ image: CIImage, from rect: CGRect, format: CIFormat, colorSpace: CGColorSpace?, deferred: Bool) -> CGImage? { createCGImage(image, from: rect, format: format, colorSpace: colorSpace) }
  public func createCGImage(_ image: CIImage, from rect: CGRect, format: CIFormat, colorSpace: CGColorSpace?, deferred: Bool, calculateHDRStats: Bool) -> CGImage? { createCGImage(image, from: rect, format: format, colorSpace: colorSpace) }
  /// Nothing here is brighter than white on the screen, so there is nothing to add.
  public func calculateHDRStats(for image: CGImage) -> CGImage { image }
  public func calculateHDRStats(for buffer: CVPixelBuffer) {}
  public func calculateHDRStats(for image: CIImage) -> CIImage? { image }
  public func draw(_ image: CIImage, at point: CGPoint, from source: CGRect) { draw(image, in: CGRect(origin: point, size: source.size), from: source) }

  public func tiffRepresentation(of image: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file(image, "public.tiff", options) }
  public func heifRepresentation(of image: CIImage, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) -> Data? { file(image, "public.heic", options) }
  /// With 8 bits for each color here
  public func heif10Representation(of image: CIImage, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws -> Data {
    guard let data = file(image, "public.heic", options) else { throw CocoaError(.fileWriteUnknown) }; return data
  }
  public func openEXRRepresentation(of image: CIImage, options: [CIImageRepresentationOption: Any] = [:]) throws -> Data { throw _unavailable() }
  public func writeTIFFRepresentation(of image: CIImage, to url: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try write(file(image, "public.tiff", options), to: url) }
  public func writeHEIFRepresentation(of image: CIImage, to url: URL, format: CIFormat, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try write(file(image, "public.heic", options), to: url) }
  public func writeHEIF10Representation(of image: CIImage, to url: URL, colorSpace: CGColorSpace, options: [CIImageRepresentationOption: Any] = [:]) throws { try write(file(image, "public.heic", options), to: url) }
  public func writeOpenEXRRepresentation(of image: CIImage, to url: URL, options: [CIImageRepresentationOption: Any] = [:]) throws { throw _unavailable() }
}
extension CIImage {
  /// The working space has the primaries of sRGB, in linear light. Nil for a space that isn't red, green and blue
  private func matched(_ space: CGColorSpace, _ change: @escaping (SIMD4<Float>) -> SIMD4<Float>) -> CIImage? {
    guard space.model == .rgb else { return nil }
    return (space.name as String?)?.lowercased().contains("linear") == true ? self : mapped { c in
      if c.w <= 0 { return c }; let v = c / c.w; var new = (change(pointwiseMax(v, .zero)) - change(pointwiseMax(-v, .zero))) * c.w; new.w = c.w; return new
    }
  }
  public func matchedToWorkingSpace(from space: CGColorSpace) -> CIImage? { matched(space) { linear($0) } }
  public func matchedFromWorkingSpace(to space: CGColorSpace) -> CIImage? { matched(space) { encoded($0) } }
}
