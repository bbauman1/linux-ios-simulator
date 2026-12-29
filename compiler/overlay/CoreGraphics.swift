// The Swift half of CoreGraphics: Apple's Swift names over the C functions in uikit/include/CoreGraphics.
@_exported import CoreGraphics
@_exported import CoreFoundation
import Foundation

public enum CGPathFillRule: Int, Sendable { case winding, evenOdd }

// MARK: Transforms
extension CGAffineTransform: @retroactive Equatable, @retroactive Hashable {
  public static func == (s: Self, o: Self) -> Bool { CGAffineTransformEqualToTransform(s, o) }
  public func hash(into h: inout Hasher) { for v in [a, b, c, d, tx, ty] { h.combine(v) } }
  public static var identity: Self { CGAffineTransformIdentity }
  public init(translationX x: CGFloat, y: CGFloat) { self = CGAffineTransformMakeTranslation(x, y) }
  public init(scaleX x: CGFloat, y: CGFloat) { self = CGAffineTransformMakeScale(x, y) }
  public init(rotationAngle a: CGFloat) { self = CGAffineTransformMakeRotation(a) }
  public var isIdentity: Bool { CGAffineTransformIsIdentity(self) }
  public func translatedBy(x: CGFloat, y: CGFloat) -> Self { CGAffineTransformTranslate(self, x, y) }
  public func scaledBy(x: CGFloat, y: CGFloat) -> Self { CGAffineTransformScale(self, x, y) }
  public func rotated(by a: CGFloat) -> Self { CGAffineTransformRotate(self, a) }
  public func concatenating(_ t: Self) -> Self { CGAffineTransformConcat(self, t) }
  public func inverted() -> Self { CGAffineTransformInvert(self) }
}
extension CGPoint { public func applying(_ t: CGAffineTransform) -> CGPoint { CGPointApplyAffineTransform(self, t) } }
extension CGSize { public func applying(_ t: CGAffineTransform) -> CGSize { CGSizeApplyAffineTransform(self, t) } }
extension CGRect { public func applying(_ t: CGAffineTransform) -> CGRect { CGRectApplyAffineTransform(self, t) } }
extension CGVector: @retroactive Equatable, @retroactive Hashable {
  public static func == (a: Self, b: Self) -> Bool { a.dx == b.dx && a.dy == b.dy }
  public func hash(into h: inout Hasher) { h.combine(dx); h.combine(dy) }
  public static var zero: Self { CGVector(dx: 0, dy: 0) }
}

// MARK: Colours
extension CGColorSpace {
  public class var sRGB: CFStringName { kCGColorSpaceSRGB as NSString }
  public class var extendedSRGB: CFStringName { kCGColorSpaceExtendedSRGB as NSString }
  public class var displayP3: CFStringName { kCGColorSpaceDisplayP3 as NSString }
  public class var genericGrayGamma2_2: CFStringName { kCGColorSpaceGenericGrayGamma2_2 as NSString }
  public typealias CFStringName = NSString  // CFString lives in objc-frameworks/, and is this class
  public var numberOfComponents: Int { CGColorSpaceGetNumberOfComponents(self) }
  public var model: CGColorSpaceModel { CGColorSpaceGetModel(self) }
}
extension CGColor {
  public var numberOfComponents: Int { CGColorGetNumberOfComponents(self) }
  public var alpha: CGFloat { CGColorGetAlpha(self) }
  public var components: [CGFloat]? { CGColorGetComponents(self).map { Array(UnsafeBufferPointer(start: $0, count: numberOfComponents)) } }
  public func copy(alpha: CGFloat) -> CGColor? { CGColorCreateCopyWithAlpha(self, alpha) }
}

// MARK: Paths
private func with<R>(_ t: CGAffineTransform, _ body: (UnsafePointer<CGAffineTransform>?) -> R) -> R { withUnsafePointer(to: t) { body(t.isIdentity ? nil : $0) } }
extension CGPath {
  public var isEmpty: Bool { CGPathIsEmpty(self) }
  public var currentPoint: CGPoint { CGPathGetCurrentPoint(self) }
  public var boundingBox: CGRect { CGPathGetBoundingBox(self) }
  public var boundingBoxOfPath: CGRect { CGPathGetPathBoundingBox(self) }
  public func copy() -> CGPath? { CGPathCreateCopy(self) }
  public func mutableCopy() -> CGMutablePath? { CGPathCreateMutableCopy(self) }
  public func copy(using t: UnsafePointer<CGAffineTransform>?) -> CGPath? { CGPathCreateCopyByTransformingPath(self, t) }
  public func copy(strokingWithWidth w: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, transform: CGAffineTransform = .identity) -> CGPath {
    with(transform) { CGPathCreateCopyByStrokingPath(self, $0, w, lineCap, lineJoin, miterLimit) } ?? CGMutablePath()
  }
  public func contains(_ p: CGPoint, using rule: CGPathFillRule = .winding, transform: CGAffineTransform = .identity) -> Bool {
    with(transform) { CGPathContainsPoint(self, $0, p, rule == .evenOdd) }
  }
}
extension CGMutablePath {
  public func move(to p: CGPoint, transform: CGAffineTransform = .identity) { with(transform) { CGPathMoveToPoint(self, $0, p.x, p.y) } }
  public func addLine(to p: CGPoint, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddLineToPoint(self, $0, p.x, p.y) } }
  public func addLines(between points: [CGPoint], transform: CGAffineTransform = .identity) {
    for (i, p) in points.enumerated() { if i == 0 { move(to: p, transform: transform) } else { addLine(to: p, transform: transform) } }
  }
  public func addQuadCurve(to p: CGPoint, control c: CGPoint, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddQuadCurveToPoint(self, $0, c.x, c.y, p.x, p.y) } }
  public func addCurve(to p: CGPoint, control1 a: CGPoint, control2 b: CGPoint, transform: CGAffineTransform = .identity) {
    with(transform) { CGPathAddCurveToPoint(self, $0, a.x, a.y, b.x, b.y, p.x, p.y) }
  }
  public func addRect(_ r: CGRect, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddRect(self, $0, r) } }
  public func addRects(_ all: [CGRect], transform: CGAffineTransform = .identity) { for r in all { addRect(r, transform: transform) } }
  public func addEllipse(in r: CGRect, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddEllipseInRect(self, $0, r) } }
  public func addRoundedRect(in r: CGRect, cornerWidth w: CGFloat, cornerHeight h: CGFloat, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddRoundedRect(self, $0, r, w, h) } }
  public func addArc(center c: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool, transform: CGAffineTransform = .identity) {
    with(transform) { CGPathAddArc(self, $0, c.x, c.y, radius, startAngle, endAngle, clockwise) }
  }
  public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddArcToPoint(self, $0, a.x, a.y, b.x, b.y, radius) } }
  public func addPath(_ p: CGPath, transform: CGAffineTransform = .identity) { with(transform) { CGPathAddPath(self, $0, p) } }
  public func closeSubpath() { CGPathCloseSubpath(self) }
}

// MARK: Images
extension CGImage {
  public var width: Int { CGImageGetWidth(self) }
  public var height: Int { CGImageGetHeight(self) }
  public var bitsPerComponent: Int { CGImageGetBitsPerComponent(self) }
  public var bitsPerPixel: Int { CGImageGetBitsPerPixel(self) }
  public var bytesPerRow: Int { CGImageGetBytesPerRow(self) }
  public var alphaInfo: CGImageAlphaInfo { CGImageGetAlphaInfo(self) }
  public var bitmapInfo: CGBitmapInfo { CGImageGetBitmapInfo(self) }
  public var colorSpace: CGColorSpace? { CGImageGetColorSpace(self) }
  public var dataProvider: CGDataProvider? { CGImageGetDataProvider(self) }
  public func copy() -> CGImage? { CGImageCreateCopy(self) }
  public func cropping(to r: CGRect) -> CGImage? { CGImageCreateWithImageInRect(self, r) }
}
extension CGDataProvider { public var data: NSData? { CGDataProviderCopyNSData(self) as NSData? } }

// MARK: Contexts
extension CGContext {
  public var width: Int { CGBitmapContextGetWidth(self) }
  public var height: Int { CGBitmapContextGetHeight(self) }
  public var bytesPerRow: Int { CGBitmapContextGetBytesPerRow(self) }
  public var bitsPerPixel: Int { CGBitmapContextGetBitsPerPixel(self) }
  public var data: UnsafeMutableRawPointer? { CGBitmapContextGetData(self) }
  public func makeImage() -> CGImage? { CGBitmapContextCreateImage(self) }

  public func saveGState() { CGContextSaveGState(self) }
  public func restoreGState() { CGContextRestoreGState(self) }
  public func translateBy(x: CGFloat, y: CGFloat) { CGContextTranslateCTM(self, x, y) }
  public func scaleBy(x: CGFloat, y: CGFloat) { CGContextScaleCTM(self, x, y) }
  public func rotate(by a: CGFloat) { CGContextRotateCTM(self, a) }
  public func concatenate(_ t: CGAffineTransform) { CGContextConcatCTM(self, t) }
  public var ctm: CGAffineTransform { CGContextGetCTM(self) }
  public var textMatrix: CGAffineTransform { get { CGContextGetTextMatrix(self) } set { CGContextSetTextMatrix(self, newValue) } }
  public var textPosition: CGPoint { get { CGContextGetTextPosition(self) } set { CGContextSetTextPosition(self, newValue.x, newValue.y) } }

  public func setFillColor(_ c: CGColor) { CGContextSetFillColorWithColor(self, c) }
  public func setStrokeColor(_ c: CGColor) { CGContextSetStrokeColorWithColor(self, c) }
  public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { CGContextSetRGBFillColor(self, red, green, blue, alpha) }
  public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { CGContextSetRGBStrokeColor(self, red, green, blue, alpha) }
  public func setFillColor(gray: CGFloat, alpha: CGFloat) { CGContextSetRGBFillColor(self, gray, gray, gray, alpha) }
  public func setStrokeColor(gray: CGFloat, alpha: CGFloat) { CGContextSetRGBStrokeColor(self, gray, gray, gray, alpha) }
  public func setLineWidth(_ w: CGFloat) { CGContextSetLineWidth(self, w) }
  public func setLineCap(_ c: CGLineCap) { CGContextSetLineCap(self, c) }
  public func setLineJoin(_ j: CGLineJoin) { CGContextSetLineJoin(self, j) }
  public func setMiterLimit(_ l: CGFloat) { CGContextSetMiterLimit(self, l) }
  public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { CGContextSetLineDash(self, phase, lengths, lengths.count) }
  public func setAlpha(_ a: CGFloat) { CGContextSetAlpha(self, a) }
  public func setBlendMode(_ m: CGBlendMode) { CGContextSetBlendMode(self, m) }
  public func setShadow(offset: CGSize, blur: CGFloat, color: CGColor?) { CGContextSetShadowWithColor(self, offset, blur, color) }
  public func setShadow(offset: CGSize, blur: CGFloat) { CGContextSetShadowWithColor(self, offset, blur, CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1 / 3)) }
  public func setShouldAntialias(_ on: Bool) { CGContextSetShouldAntialias(self, on) }
  public func setAllowsAntialiasing(_ on: Bool) { CGContextSetAllowsAntialiasing(self, on) }
  public func setShouldSmoothFonts(_ on: Bool) { CGContextSetShouldSmoothFonts(self, on) }
  public func setAllowsFontSmoothing(_ on: Bool) { CGContextSetAllowsFontSmoothing(self, on) }

  public func beginPath() { CGContextBeginPath(self) }
  public func closePath() { CGContextClosePath(self) }
  public func move(to p: CGPoint) { CGContextMoveToPoint(self, p.x, p.y) }
  public func addLine(to p: CGPoint) { CGContextAddLineToPoint(self, p.x, p.y) }
  public func addLines(between points: [CGPoint]) { CGContextAddLines(self, points, points.count) }
  public func addQuadCurve(to p: CGPoint, control c: CGPoint) { CGContextAddQuadCurveToPoint(self, c.x, c.y, p.x, p.y) }
  public func addCurve(to p: CGPoint, control1 a: CGPoint, control2 b: CGPoint) { CGContextAddCurveToPoint(self, a.x, a.y, b.x, b.y, p.x, p.y) }
  public func addArc(center c: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) { CGContextAddArc(self, c.x, c.y, radius, startAngle, endAngle, clockwise ? 1 : 0) }
  public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat) { CGContextAddArcToPoint(self, a.x, a.y, b.x, b.y, radius) }
  public func addRect(_ r: CGRect) { CGContextAddRect(self, r) }
  public func addRects(_ all: [CGRect]) { for r in all { CGContextAddRect(self, r) } }
  public func addEllipse(in r: CGRect) { CGContextAddEllipseInRect(self, r) }
  public func addPath(_ p: CGPath) { CGContextAddPath(self, p) }

  public func drawPath(using mode: CGPathDrawingMode) { CGContextDrawPath(self, mode) }
  public func fillPath(using rule: CGPathFillRule = .winding) { if rule == .winding { CGContextFillPath(self) } else { CGContextEOFillPath(self) } }
  public func strokePath() { CGContextStrokePath(self) }
  public func fill(_ r: CGRect) { CGContextFillRect(self, r) }
  public func fill(_ all: [CGRect]) { for r in all { CGContextFillRect(self, r) } }
  public func stroke(_ r: CGRect) { CGContextStrokeRect(self, r) }
  public func stroke(_ r: CGRect, width: CGFloat) { CGContextStrokeRectWithWidth(self, r, width) }
  public func clear(_ r: CGRect) { CGContextClearRect(self, r) }
  public func fillEllipse(in r: CGRect) { CGContextFillEllipseInRect(self, r) }
  public func strokeEllipse(in r: CGRect) { CGContextStrokeEllipseInRect(self, r) }
  public func strokeLineSegments(between points: [CGPoint]) { CGContextStrokeLineSegments(self, points, points.count) }

  public func clip(using rule: CGPathFillRule = .winding) { if rule == .winding { CGContextClip(self) } else { CGContextEOClip(self) } }
  public func clip(to r: CGRect) { CGContextClipToRect(self, r) }
  public func clip(to all: [CGRect]) { beginPath(); addRects(all); clip() }
  public var boundingBoxOfClipPath: CGRect { CGContextGetClipBoundingBox(self) }

  /// `byTiling` isn't there yet: it would draw the image once.
  public func draw(_ image: CGImage, in r: CGRect) { CGContextDrawImage(self, r, image) }
  public func drawLinearGradient(_ g: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) { CGContextDrawLinearGradient(self, g, start, end, options) }
  public func drawRadialGradient(_ g: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) {
    CGContextDrawRadialGradient(self, g, startCenter, startRadius, endCenter, endRadius, options)
  }
  public func beginTransparencyLayer(auxiliaryInfo: NSDictionary?) { CGContextBeginTransparencyLayer(self, auxiliaryInfo as? [AnyHashable: Any]) }
  public func endTransparencyLayer() { CGContextEndTransparencyLayer(self) }
}
