// Objective-C code makes these with class methods, which Swift has as init().
import CoreVideo
import Foundation
import Metal
import CoreGraphics

extension CIImage {
  @objc(imageWithCGImage:) public class func _objc_make(_ i: CGImage) -> CIImage { CIImage(cgImage: i) }
  @objc(imageWithCGImage:options:) public class func _objc_make(_ i: CGImage, _ o: [CIImageOption: Any]?) -> CIImage { CIImage(cgImage: i, options: o) }
  @objc(initWithCGImage:) public convenience init(_objc i: CGImage) { self.init(cgImage: i) }
  @objc(imageWithCVPixelBuffer:) public class func _objc_make(pixels b: CVPixelBuffer) -> CIImage { CIImage(cvPixelBuffer: b) }
  @objc(imageWithCVPixelBuffer:options:) public class func _objc_make(pixels b: CVPixelBuffer, _ o: [CIImageOption: Any]?) -> CIImage { CIImage(cvPixelBuffer: b, options: o) }
  @objc(imageWithCVImageBuffer:) public class func _objc_make(buffer b: CVImageBuffer) -> CIImage { CIImage(cvImageBuffer: b) }
  @objc(imageWithCVImageBuffer:options:) public class func _objc_make(buffer b: CVImageBuffer, _ o: [CIImageOption: Any]?) -> CIImage { CIImage(cvImageBuffer: b, options: o) }
  @objc(initWithCVPixelBuffer:) public convenience init(_objc b: CVPixelBuffer) { self.init(cvPixelBuffer: b) }
  @objc(initWithCVImageBuffer:) public convenience init(_objcBuffer b: CVImageBuffer) { self.init(cvImageBuffer: b) }
  @objc(imageWithMTLTexture:options:) public class func _objc_make(_ t: any MTLTexture, _ o: [CIImageOption: Any]?) -> CIImage? { CIImage(mtlTexture: t, options: o) }
  @objc(imageWithData:) public class func _objc_make(_ d: Data) -> CIImage? { CIImage(data: d) }
  @objc(imageWithData:options:) public class func _objc_make(_ d: Data, _ o: [CIImageOption: Any]?) -> CIImage? { CIImage(data: d, options: o) }
  @objc(initWithData:) public convenience init?(_objc d: Data) { self.init(data: d) }
  @objc(imageWithContentsOfURL:) public class func _objc_make(_ u: URL) -> CIImage? { CIImage(contentsOf: u) }
  @objc(imageWithContentsOfURL:options:) public class func _objc_make(_ u: URL, _ o: [CIImageOption: Any]?) -> CIImage? { CIImage(contentsOf: u, options: o) }
  @objc(initWithContentsOfURL:) public convenience init?(_objc u: URL) { self.init(contentsOf: u) }
  @objc(imageWithColor:) public class func _objc_make(_ c: CIColor) -> CIImage { CIImage(color: c) }
  @objc(imageByApplyingFilter:) public func _objc_filter(_ name: String) -> CIImage { applyingFilter(name) }
}
extension CIColor {
  @objc(colorWithRed:green:blue:) public class func _objc_make(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat) -> CIColor { CIColor(red: r, green: g, blue: b) }
  @objc(colorWithRed:green:blue:alpha:) public class func _objc_make(_ r: CGFloat, _ g: CGFloat, _ b: CGFloat, _ a: CGFloat) -> CIColor { CIColor(red: r, green: g, blue: b, alpha: a) }
  @objc(initWithRed:green:blue:) public convenience init(_objc r: CGFloat, _ g: CGFloat, _ b: CGFloat) { self.init(red: r, green: g, blue: b, alpha: 1) }
  @objc(colorWithCGColor:) public class func _objc_make(_ c: CGColor) -> CIColor { CIColor(cgColor: c) }
}
extension CIVector {
  @objc(vectorWithX:) public class func _objc_make(_ x: CGFloat) -> CIVector { CIVector(x: x) }
  @objc(vectorWithX:Y:) public class func _objc_make(_ x: CGFloat, _ y: CGFloat) -> CIVector { CIVector(x: x, y: y) }
  @objc(vectorWithX:Y:Z:) public class func _objc_make(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat) -> CIVector { CIVector(x: x, y: y, z: z) }
  @objc(vectorWithX:Y:Z:W:) public class func _objc_make(_ x: CGFloat, _ y: CGFloat, _ z: CGFloat, _ w: CGFloat) -> CIVector { CIVector(x: x, y: y, z: z, w: w) }
  @objc(vectorWithCGPoint:) public class func _objc_make(_ p: CGPoint) -> CIVector { CIVector(cgPoint: p) }
  @objc(vectorWithCGRect:) public class func _objc_make(_ r: CGRect) -> CIVector { CIVector(cgRect: r) }
  @objc(vectorWithValues:count:) public class func _objc_make(_ v: UnsafePointer<CGFloat>, _ n: Int) -> CIVector { CIVector(values: v, count: n) }
}
extension CIContext {
  @objc(context) public class func _objc_make() -> CIContext { CIContext() }
  @objc(contextWithOptions:) public class func _objc_make(_ o: [CIContextOption: Any]?) -> CIContext { CIContext(options: o) }
  @objc(contextWithCGContext:options:) public class func _objc_make(_ c: CGContext, _ o: [CIContextOption: Any]?) -> CIContext { CIContext(cgContext: c, options: o) }
  @objc(contextWithMTLDevice:) public class func _objc_make(_ d: any MTLDevice) -> CIContext { CIContext(mtlDevice: d) }
  @objc(contextWithMTLDevice:options:) public class func _objc_make(_ d: any MTLDevice, _ o: [CIContextOption: Any]?) -> CIContext { CIContext(mtlDevice: d, options: o) }
  @objc(contextWithMTLCommandQueue:) public class func _objc_make(queue q: any MTLCommandQueue) -> CIContext { CIContext(mtlCommandQueue: q) }
  @objc(contextWithMTLCommandQueue:options:) public class func _objc_make(queue q: any MTLCommandQueue, _ o: [CIContextOption: Any]?) -> CIContext { CIContext(mtlCommandQueue: q, options: o) }
  // Core Image draws on the processor here, whatever the context is made for.
  @objc(contextWithEAGLContext:) public class func _objc_make(gl c: AnyObject) -> CIContext { CIContext() }
  @objc(contextWithEAGLContext:options:) public class func _objc_make(gl c: AnyObject, _ o: [CIContextOption: Any]?) -> CIContext { CIContext(options: o) }
}
extension CIFilter {
  @objc(filterWithName:) public class func _objc_make(_ n: String) -> CIFilter? { CIFilter(name: n) }
  @objc(filterWithName:withInputParameters:) public class func _objc_make(_ n: String, _ p: [String: Any]?) -> CIFilter? { CIFilter(name: n, parameters: p) }
}
extension CIDetector {
  @objc(detectorOfType:context:options:) public class func _objc_make(_ t: String, _ c: CIContext?, _ o: [String: Any]?) -> CIDetector? { CIDetector(ofType: t, context: c, options: o) }
}
// For a filter written in Objective-C. See MetalKit.swift.
@_silgen_name("SIMMakeObject") private func make(_ type: AnyClass) -> Unmanaged<AnyObject>
public protocol _CIFilterMaking {}
extension CIFilter: _CIFilterMaking {}
extension _CIFilterMaking {
  public init() { self = make(Self.self as! AnyClass).takeRetainedValue() as! Self }
}
