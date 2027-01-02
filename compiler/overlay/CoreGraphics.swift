// The Swift half of CoreGraphics. The initializers' names are in coregraphics-names.py.
@_exported import CoreGraphics
@_exported import CoreFoundation
import Foundation

public enum CGPathFillRule: Int, Sendable { case winding, evenOdd }

// MARK: Transforms

extension CGAffineTransform: Equatable, Hashable {
  public static let identity = CGAffineTransform(a: 1, b: 0, c: 0, d: 1, tx: 0, ty: 0)
  public init(translationX x: CGFloat, y: CGFloat) { self.init(a: 1, b: 0, c: 0, d: 1, tx: x, ty: y) }
  public init(scaleX x: CGFloat, y: CGFloat) { self.init(a: x, b: 0, c: 0, d: y, tx: 0, ty: 0) }
  public init(rotationAngle angle: CGFloat) { self = CGAffineTransformMakeRotation(angle) }
  public init(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ tx: CGFloat, _ ty: CGFloat) {
    self.init(a: a, b: b, c: c, d: d, tx: tx, ty: ty)
  }
  public var isIdentity: Bool { self == .identity }
  public func concatenating(_ t: CGAffineTransform) -> CGAffineTransform { CGAffineTransformConcat(self, t) }
  public func translatedBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransformTranslate(self, x, y) }
  public func scaledBy(x: CGFloat, y: CGFloat) -> CGAffineTransform { CGAffineTransformScale(self, x, y) }
  public func rotated(by angle: CGFloat) -> CGAffineTransform { CGAffineTransformRotate(self, angle) }
  public func inverted() -> CGAffineTransform { CGAffineTransformInvert(self) }
  public static func == (l: CGAffineTransform, r: CGAffineTransform) -> Bool { CGAffineTransformEqualToTransform(l, r) }
  public func hash(into h: inout Hasher) { for v in [a, b, c, d, tx, ty] { h.combine(v) } }
}
extension CGPoint { public func applying(_ t: CGAffineTransform) -> CGPoint { CGPointApplyAffineTransform(self, t) } }
extension CGSize { public func applying(_ t: CGAffineTransform) -> CGSize { CGSizeApplyAffineTransform(self, t) } }
extension CGRect { public func applying(_ t: CGAffineTransform) -> CGRect { CGRectApplyAffineTransform(self, t) } }
extension CGVector: @retroactive Equatable {
  public static func == (a: CGVector, b: CGVector) -> Bool { a.dx == b.dx && a.dy == b.dy }
  public static var zero: CGVector { CGVector() }
  public init(dx: Double, dy: Double) { self.init(dx: CGFloat(dx), dy: CGFloat(dy)) }
  public init(dx: Int, dy: Int) { self.init(dx: CGFloat(dx), dy: CGFloat(dy)) }
}
private func with<T>(_ t: CGAffineTransform, _ body: (UnsafePointer<CGAffineTransform>?) -> T) -> T {
  if t.isIdentity { return body(nil) }
  return withUnsafePointer(to: t) { body($0) }
}

// MARK: Colours

extension CGColor: _CGColorMaking {}
/// Only an extension of a protocol can add an initializer to one of Core Graphics' types.
public protocol _CGColorMaking {}
extension _CGColorMaking where Self: CGColor {
  public init(genericCMYKCyan c: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) {
    self = unsafeDowncast(CGColor(colorSpace: CGColorSpace(name: CGColorSpace.genericCMYK)!, components: [c, magenta, yellow, black, alpha])!, to: Self.self)
  }
  public init(gray: CGFloat, alpha: CGFloat) { self = unsafeDowncast(CGColor(srgbRed: gray, green: gray, blue: gray, alpha: alpha), to: Self.self) }
  public init(_colorLiteralRed red: Float, green: Float, blue: Float, alpha: Float) {
    self = unsafeDowncast(CGColor(srgbRed: CGFloat(red), green: CGFloat(green), blue: CGFloat(blue), alpha: CGFloat(alpha)), to: Self.self)
  }
}
extension CGColor: @retroactive _ExpressibleByColorLiteral {}
extension CGColor {
  public var alpha: CGFloat { CGColorGetAlpha(self) }
  public var numberOfComponents: Int { SIMColorGetSpace(self).map { $0.numberOfComponents + 1 } ?? CGColorGetNumberOfComponents(self) }
  public var components: [CGFloat]? { (SIMColorGetOwnComponents(self) ?? CGColorGetComponents(self)).map { Array(UnsafeBufferPointer(start: $0, count: numberOfComponents)) } }
  public var colorSpace: CGColorSpace? { SIMColorGetSpace(self) ?? CGColorGetColorSpace(self) }
  public func converted(to space: CGColorSpace, intent: CGColorRenderingIntent, options: [AnyHashable: Any]?) -> CGColor? {
    _converted(to: space)
  }
  public func copy(alpha: CGFloat) -> CGColor? {
    guard let space = SIMColorGetSpace(self), let own = components else { return CGColorCreateCopyWithAlpha(self, alpha) }
    return CGColor(colorSpace: space, components: own.dropLast() + [alpha])
  }
}
extension CGColor: Equatable, Hashable {
  public static func == (a: CGColor, b: CGColor) -> Bool { CGColorEqualToColor(a, b) && a.components == b.components && a.colorSpace == b.colorSpace }
  public func hash(into h: inout Hasher) { h.combine(components) }
}
extension CGColorSpace: _CGColorSpaceMaking {}
public protocol _CGColorSpaceMaking {}
extension _CGColorSpaceMaking where Self: CGColorSpace {
  public init?(name: CFString) {
    guard let space = CGColorSpace(name: name as String) ?? _simSpace(name as String) else { return nil }
    self = unsafeDowncast(space, to: Self.self)
  }
}
extension CGColorSpace {
  public static var sRGB: CFString { kCGColorSpaceSRGB as NSString }
  public static var linearSRGB: CFString { "kCGColorSpaceLinearSRGB" as NSString }
  public static var extendedSRGB: CFString { kCGColorSpaceExtendedSRGB as NSString }
  public static var extendedLinearSRGB: CFString { kCGColorSpaceExtendedLinearSRGB as NSString }
  public static var displayP3: CFString { kCGColorSpaceDisplayP3 as NSString }
  public static var genericGrayGamma2_2: CFString { kCGColorSpaceGenericGrayGamma2_2 as NSString }
  public var numberOfComponents: Int { CGColorSpaceGetNumberOfComponents(self) }
  public var model: CGColorSpaceModel { CGColorSpaceGetModel(self) }
  public var name: CFString? { CGColorSpaceGetName(self) as NSString? }
}

public enum CGImageByteOrderInfo: UInt32, Sendable { case orderMask = 0x7000, orderDefault = 0, order16Little = 0x1000, order32Little = 0x2000, order16Big = 0x3000, order32Big = 0x4000 }
extension CGBitmapInfo {
  public init(alpha: CGImageAlphaInfo, component: CGImageComponentInfo, byteOrder: CGImageByteOrderInfo = .orderDefault) { self.init(rawValue: alpha.rawValue | component.rawValue | byteOrder.rawValue) }
  public init(alpha: CGImageAlphaInfo, byteOrder: CGImageByteOrderInfo = .orderDefault) { self.init(rawValue: alpha.rawValue | byteOrder.rawValue) }
}

// MARK: Paths

extension CGPath {
  public var isEmpty: Bool { CGPathIsEmpty(self) }
  public var currentPoint: CGPoint { CGPathGetCurrentPoint(self) }
  public var boundingBox: CGRect { CGPathGetBoundingBox(self) }
  public var boundingBoxOfPath: CGRect { CGPathGetPathBoundingBox(self) }
  public func copy() -> CGPath? { CGPathCreateCopy(self) }
  public func apply(info: UnsafeMutableRawPointer?, function: CGPathApplierFunction) { CGPathApply(self, info, function) }
  public func applyWithBlock(_ block: (UnsafePointer<CGPathElement>) -> Void) { withoutActuallyEscaping(block) { CGPathApplyWithBlock(self, $0) } }
  public func mutableCopy() -> CGMutablePath? { CGPathCreateMutableCopy(self) }
  public func copy(using transform: UnsafePointer<CGAffineTransform>?) -> CGPath? { CGPathCreateCopyByTransformingPath(self, transform) }
  public func copy(strokingWithWidth width: CGFloat, lineCap: CGLineCap, lineJoin: CGLineJoin, miterLimit: CGFloat, transform: CGAffineTransform = .identity) -> CGPath {
    with(transform) { CGPathCreateCopyByStrokingPath(self, $0, width, lineCap, lineJoin, miterLimit) } ?? CGMutablePath()
  }
  public func copy(dashingWithPhase phase: CGFloat, lengths: [CGFloat], transform: CGAffineTransform = .identity) -> CGPath {
    with(transform) { CGPathCreateCopyByDashingPath(self, $0, phase, lengths, lengths.count) } ?? CGMutablePath()
  }
  public func union(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { CGPathCreateCopyByUnioningPath(self, other, rule == .evenOdd) ?? self }
  public func intersection(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { CGPathCreateCopyByIntersectingPath(self, other, rule == .evenOdd) ?? self }
  public func subtracting(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { CGPathCreateCopyBySubtractingPath(self, other, rule == .evenOdd) ?? self }
  public func symmetricDifference(_ other: CGPath, using rule: CGPathFillRule = .winding) -> CGPath { CGPathCreateCopyBySymmetricDifferenceOfPath(self, other, rule == .evenOdd) ?? self }
  public func normalized(using rule: CGPathFillRule = .winding) -> CGPath { union(CGMutablePath(), using: rule) }
  /// Lines in place of the curves, never further from them than the threshold.
  public func flattened(threshold: CGFloat) -> CGPath {
      let flat = CGMutablePath(), near = max(threshold, 1e-4)
      var from = CGPoint.zero, start = CGPoint.zero
      func curve(_ points: [CGPoint]) {
          // How far a curve is from its chord goes with the second differences of its points, and falls with the square of the steps.
          let bends = (0..<points.count - 2).map { (i: Int) -> CGFloat in
              let a = points[i], b = points[i + 1], c = points[i + 2]
              let x: CGFloat = a.x - 2 * b.x + c.x, y: CGFloat = a.y - 2 * b.y + c.y
              return (x * x + y * y).squareRoot()
          }
          let degree = CGFloat(points.count - 1), most: CGFloat = bends.max() ?? 0
          let wanted: CGFloat = (degree * (degree - 1) / 8 * most / near).squareRoot().rounded(.up)
          let steps = max(1, Int(min(4096, wanted)))
          for step in 1...steps {
              let t = CGFloat(step) / CGFloat(steps); var p = points
              while p.count > 1 { p = zip(p, p.dropFirst()).map { (a: CGPoint, b: CGPoint) -> CGPoint in CGPoint(x: a.x + (b.x - a.x) * t, y: a.y + (b.y - a.y) * t) } }
              flat.addLine(to: p[0])
          }
      }
      applyWithBlock { e in
          let p = e.pointee.points
          switch e.pointee.type {
          case .moveToPoint: flat.move(to: p[0]); (from, start) = (p[0], p[0])
          case .addLineToPoint: flat.addLine(to: p[0]); from = p[0]
          case .addQuadCurveToPoint: curve([from, p[0], p[1]]); from = p[1]
          case .addCurveToPoint: curve([from, p[0], p[1], p[2]]); from = p[2]
          default: flat.closeSubpath(); from = start
          }
      }
      return flat
  }
  public func contains(_ point: CGPoint, using rule: CGPathFillRule = .winding, transform: CGAffineTransform = .identity) -> Bool {
    with(transform) { CGPathContainsPoint(self, $0, point, rule == .evenOdd) }
  }
}
extension CGPath: Equatable, Hashable {
  public static func == (a: CGPath, b: CGPath) -> Bool { CGPathEqualToPath(a, b) }
  public func hash(into h: inout Hasher) { h.combine(boundingBox) }
}
extension CGMutablePath {
  public func move(to p: CGPoint, transform t: CGAffineTransform = .identity) { with(t) { CGPathMoveToPoint(self, $0, p.x, p.y) } }
  public func addLine(to p: CGPoint, transform t: CGAffineTransform = .identity) { with(t) { CGPathAddLineToPoint(self, $0, p.x, p.y) } }
  public func addLines(between points: [CGPoint], transform t: CGAffineTransform = .identity) {
    for (i, p) in points.enumerated() { if i == 0 { move(to: p, transform: t) } else { addLine(to: p, transform: t) } }
  }
  public func addQuadCurve(to end: CGPoint, control c: CGPoint, transform t: CGAffineTransform = .identity) {
    with(t) { CGPathAddQuadCurveToPoint(self, $0, c.x, c.y, end.x, end.y) }
  }
  public func addCurve(to end: CGPoint, control1 a: CGPoint, control2 b: CGPoint, transform t: CGAffineTransform = .identity) {
    with(t) { CGPathAddCurveToPoint(self, $0, a.x, a.y, b.x, b.y, end.x, end.y) }
  }
  public func addRect(_ rect: CGRect, transform t: CGAffineTransform = .identity) { with(t) { CGPathAddRect(self, $0, rect) } }
  public func addRects(_ rects: [CGRect], transform t: CGAffineTransform = .identity) { for r in rects { addRect(r, transform: t) } }
  public func addEllipse(in rect: CGRect, transform t: CGAffineTransform = .identity) { with(t) { CGPathAddEllipseInRect(self, $0, rect) } }
  public func addRoundedRect(in rect: CGRect, cornerWidth: CGFloat, cornerHeight: CGFloat, transform t: CGAffineTransform = .identity) {
    with(t) { CGPathAddRoundedRect(self, $0, rect, cornerWidth, cornerHeight) }
  }
  public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool, transform t: CGAffineTransform = .identity) {
    with(t) { CGPathAddArc(self, $0, center.x, center.y, radius, startAngle, endAngle, clockwise) }
  }
  public func addRelativeArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, delta: CGFloat, transform t: CGAffineTransform = .identity) {
    addArc(center: center, radius: radius, startAngle: startAngle, endAngle: startAngle + delta, clockwise: delta < 0, transform: t)
  }
  public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat, transform t: CGAffineTransform = .identity) {
    with(t) { CGPathAddArcToPoint(self, $0, a.x, a.y, b.x, b.y, radius) }
  }
  public func addPath(_ path: CGPath, transform t: CGAffineTransform = .identity) { with(t) { CGPathAddPath(self, $0, path) } }
  public func closeSubpath() { CGPathCloseSubpath(self) }
}

// MARK: Images and gradients

extension CGImage {
  public var renderingIntent: CGColorRenderingIntent { .defaultIntent }
  public var width: Int { CGImageGetWidth(self) }
  public var height: Int { CGImageGetHeight(self) }
  public var bitsPerComponent: Int { CGImageGetBitsPerComponent(self) }
  public var bitsPerPixel: Int { CGImageGetBitsPerPixel(self) }
  public var bytesPerRow: Int { CGImageGetBytesPerRow(self) }
  public var alphaInfo: CGImageAlphaInfo { CGImageGetAlphaInfo(self) }
  public var bitmapInfo: CGBitmapInfo { CGImageGetBitmapInfo(self) }
  /// The format of the file that it came from, which nothing remembers.
  public var utType: CFString? { nil }
  public var colorSpace: CGColorSpace? { CGImageGetColorSpace(self) }
  public var dataProvider: CGDataProvider? { CGImageGetDataProvider(self) }
  public func copy() -> CGImage? { CGImageCreateCopy(self) }
  public func copy(colorSpace: CGColorSpace) -> CGImage? { CGImageCreateCopyWithColorSpace(self, colorSpace) }
  public var isMask: Bool { CGImageIsMask(self) }
  public func masking(_ mask: CGImage) -> CGImage? { CGImageCreateWithMask(self, mask) }
  public func cropping(to rect: CGRect) -> CGImage? { CGImageCreateWithImageInRect(self, rect) }
}
extension CGDataProvider: _CGDataProviderMaking { public var data: CFData? { CGDataProviderCopyNSData(self).map { $0 as NSData } } }
/// Only an extension of a protocol can add an initializer to one of Core Graphics' types.
public protocol _CGDataProviderMaking {}
extension _CGDataProviderMaking where Self: CGDataProvider {
  public init?(data: CFData) {
    guard let made = _CGDataProviderCreate(data as Data) else { return nil }
    self = unsafeDowncast(made, to: Self.self)
  }
}

// MARK: Drawing

extension CGContext {
  public func saveGState() { CGContextSaveGState(self) }
  public func restoreGState() { CGContextRestoreGState(self) }
  public var ctm: CGAffineTransform { CGContextGetCTM(self) }
  public var userSpaceToDeviceSpaceTransform: CGAffineTransform { ctm }
  public func convertToDeviceSpace(_ point: CGPoint) -> CGPoint { point.applying(ctm) }
  public func convertToUserSpace(_ point: CGPoint) -> CGPoint { point.applying(ctm.inverted()) }
  public func convertToDeviceSpace(_ rect: CGRect) -> CGRect { rect.applying(ctm) }
  public func convertToUserSpace(_ rect: CGRect) -> CGRect { rect.applying(ctm.inverted()) }
  public func convertToDeviceSpace(_ size: CGSize) -> CGSize { size.applying(ctm) }
  public func convertToUserSpace(_ size: CGSize) -> CGSize { size.applying(ctm.inverted()) }
  public func translateBy(x: CGFloat, y: CGFloat) { CGContextTranslateCTM(self, x, y) }
  public func scaleBy(x: CGFloat, y: CGFloat) { CGContextScaleCTM(self, x, y) }
  public func rotate(by angle: CGFloat) { CGContextRotateCTM(self, angle) }
  public func concatenate(_ t: CGAffineTransform) { CGContextConcatCTM(self, t) }

  public func setFillColor(_ c: CGColor) { CGContextSetFillColorWithColor(self, c) }
  public func setStrokeColor(_ c: CGColor) { CGContextSetStrokeColorWithColor(self, c) }
  public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { CGContextSetRGBFillColor(self, red, green, blue, alpha) }
  public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { CGContextSetRGBStrokeColor(self, red, green, blue, alpha) }
  public func setFillColor(gray: CGFloat, alpha: CGFloat) { CGContextSetRGBFillColor(self, gray, gray, gray, alpha) }
  public func setStrokeColor(gray: CGFloat, alpha: CGFloat) { CGContextSetRGBStrokeColor(self, gray, gray, gray, alpha) }
  public func setLineWidth(_ width: CGFloat) { CGContextSetLineWidth(self, width) }
  public func setLineCap(_ cap: CGLineCap) { CGContextSetLineCap(self, cap) }
  public func setLineJoin(_ join: CGLineJoin) { CGContextSetLineJoin(self, join) }
  public func setMiterLimit(_ limit: CGFloat) { CGContextSetMiterLimit(self, limit) }
  public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { CGContextSetLineDash(self, phase, lengths, lengths.count) }
  public func setAlpha(_ alpha: CGFloat) { CGContextSetAlpha(self, alpha) }
  public func setBlendMode(_ mode: CGBlendMode) { CGContextSetBlendMode(self, mode) }
  public func setShadow(offset: CGSize, blur: CGFloat, color: CGColor?) { CGContextSetShadowWithColor(self, offset, blur, color) }
  public func setShadow(offset: CGSize, blur: CGFloat) { setShadow(offset: offset, blur: blur, color: CGColor(srgbRed: 0, green: 0, blue: 0, alpha: 1.0 / 3)) }
  public func setShouldAntialias(_ on: Bool) { CGContextSetShouldAntialias(self, on) }
  public func setAllowsAntialiasing(_ on: Bool) { CGContextSetAllowsAntialiasing(self, on) }

  public func beginPath() { CGContextBeginPath(self) }
  public func closePath() { CGContextClosePath(self) }
  public func move(to p: CGPoint) { CGContextMoveToPoint(self, p.x, p.y) }
  public func addLine(to p: CGPoint) { CGContextAddLineToPoint(self, p.x, p.y) }
  public func addLines(between points: [CGPoint]) { CGContextAddLines(self, points, points.count) }
  public func addQuadCurve(to end: CGPoint, control c: CGPoint) { CGContextAddQuadCurveToPoint(self, c.x, c.y, end.x, end.y) }
  public func addCurve(to end: CGPoint, control1 a: CGPoint, control2 b: CGPoint) { CGContextAddCurveToPoint(self, a.x, a.y, b.x, b.y, end.x, end.y) }
  public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) {
    CGContextAddArc(self, center.x, center.y, radius, startAngle, endAngle, clockwise ? 1 : 0)
  }
  public func addArc(tangent1End a: CGPoint, tangent2End b: CGPoint, radius: CGFloat) { CGContextAddArcToPoint(self, a.x, a.y, b.x, b.y, radius) }
  public func addRect(_ rect: CGRect) { CGContextAddRect(self, rect) }
  public func addRects(_ rects: [CGRect]) { for r in rects { addRect(r) } }
  public func addEllipse(in rect: CGRect) { CGContextAddEllipseInRect(self, rect) }
  public func addPath(_ path: CGPath) { CGContextAddPath(self, path) }

  public func clip(using rule: CGPathFillRule = .winding) { if rule == .evenOdd { CGContextEOClip(self) } else { CGContextClip(self) } }
  public func clip(to rect: CGRect) { CGContextClipToRect(self, rect) }
  public func clip(to rect: CGRect, mask: CGImage) { CGContextClipToMask(self, rect, mask) }
  public func resetClip() { CGContextResetClip(self) }
  public func replacePathWithStrokedPath() { CGContextReplacePathWithStrokedPath(self) }
  public var textPosition: CGPoint { get { CGContextGetTextPosition(self) } set { CGContextSetTextPosition(self, newValue.x, newValue.y) } }
  public var textMatrix: CGAffineTransform { get { CGContextGetTextMatrix(self) } set { CGContextSetTextMatrix(self, newValue) } }
  /// Text is always drawn with gray edges, as on an iPhone, so font smoothing with colored ones does nothing.
  public func setShouldSmoothFonts(_ on: Bool) {}
  public func setAllowsFontSmoothing(_ on: Bool) {}
  public func setTextDrawingMode(_ mode: CGTextDrawingMode) { CGContextSetTextDrawingMode(self, mode) }
  public var path: CGPath? { CGContextCopyPath(self) }
  public var isPathEmpty: Bool { CGContextIsPathEmpty(self) }
  public var currentPointOfPath: CGPoint { CGContextGetPathCurrentPoint(self) }
  public var boundingBoxOfPath: CGRect { CGContextGetPathBoundingBox(self) }
  public func pathContains(_ point: CGPoint, mode: CGPathDrawingMode) -> Bool { CGContextPathContainsPoint(self, point, mode) }
  public func setAllowsFontSubpixelPositioning(_ on: Bool) { CGContextSetAllowsFontSubpixelPositioning(self, on) }
  public func setShouldSubpixelPositionFonts(_ on: Bool) { CGContextSetShouldSubpixelPositionFonts(self, on) }
  public func setAllowsFontSubpixelQuantization(_ on: Bool) { CGContextSetAllowsFontSubpixelQuantization(self, on) }
  public func setShouldSubpixelQuantizeFonts(_ on: Bool) { CGContextSetShouldSubpixelQuantizeFonts(self, on) }
  public var colorSpace: CGColorSpace? { CGBitmapContextGetColorSpace(self) }
  public var bitmapInfo: CGBitmapInfo { CGBitmapContextGetBitmapInfo(self) }
  public var bitsPerComponent: Int { CGBitmapContextGetBitsPerComponent(self) }
  public var alphaInfo: CGImageAlphaInfo { CGBitmapContextGetAlphaInfo(self) }
  public func clip(to rects: [CGRect]) { beginPath(); addRects(rects); clip() }
  public var boundingBoxOfClipPath: CGRect { CGContextGetClipBoundingBox(self) }
  public func drawPath(using mode: CGPathDrawingMode) { CGContextDrawPath(self, mode) }
  public func fillPath(using rule: CGPathFillRule = .winding) { if rule == .evenOdd { CGContextEOFillPath(self) } else { CGContextFillPath(self) } }
  public func strokePath() { CGContextStrokePath(self) }
  public func fill(_ rect: CGRect) { CGContextFillRect(self, rect) }
  public func fill(_ rects: [CGRect]) { for r in rects { fill(r) } }
  public func stroke(_ rect: CGRect) { CGContextStrokeRect(self, rect) }
  public func stroke(_ rect: CGRect, width: CGFloat) { CGContextStrokeRectWithWidth(self, rect, width) }
  public func clear(_ rect: CGRect) { CGContextClearRect(self, rect) }
  public func fillEllipse(in rect: CGRect) { CGContextFillEllipseInRect(self, rect) }
  public func strokeEllipse(in rect: CGRect) { CGContextStrokeEllipseInRect(self, rect) }
  public func strokeLineSegments(between points: [CGPoint]) { CGContextStrokeLineSegments(self, points, points.count) }

  public func draw(_ image: CGImage, in rect: CGRect) { CGContextDrawImage(self, rect, image) }
  public func draw(_ image: CGImage, in rect: CGRect, byTiling: Bool) {
    if byTiling { CGContextDrawTiledImage(self, rect, image) } else { CGContextDrawImage(self, rect, image) }
  }
  public func drawLinearGradient(_ gradient: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) {
    CGContextDrawLinearGradient(self, gradient, start, end, options)
  }
  public func drawRadialGradient(_ gradient: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) {
    CGContextDrawRadialGradient(self, gradient, startCenter, startRadius, endCenter, endRadius, options)
  }
  public func beginTransparencyLayer(auxiliaryInfo: NSDictionary?) { CGContextBeginTransparencyLayer(self, nil) }
  public func endTransparencyLayer() { CGContextEndTransparencyLayer(self) }

  public var width: Int { CGBitmapContextGetWidth(self) }
  public var height: Int { CGBitmapContextGetHeight(self) }
  public var bytesPerRow: Int { CGBitmapContextGetBytesPerRow(self) }
  public var bitsPerPixel: Int { CGBitmapContextGetBitsPerPixel(self) }
  public var data: UnsafeMutableRawPointer? { CGBitmapContextGetData(self) }
  public func makeImage() -> CGImage? { CGBitmapContextCreateImage(self) }
  public var interpolationQuality: CGInterpolationQuality {
    get { .default }
    set { CGContextSetInterpolationQuality(self, newValue) }
  }
}
extension CGColor {
  public static let black = CGColor(gray: 0, alpha: 1), white = CGColor(gray: 1, alpha: 1), clear = CGColor(gray: 0, alpha: 0)
}
extension _CGDataProviderMaking where Self: CGDataProvider {
  /// nil if the file can't be read
  public init?(url: CFURL) {
    guard let data = try? Data(contentsOf: url as URL) else { return nil }
    self.init(data: data as CFData)
  }
  public init?(filename: UnsafePointer<CChar>) { self.init(url: NSURL(fileURLWithPath: String(cString: filename))) }
}
extension CGImage { public static var typeID: UInt { CGImageGetTypeID() } }
extension CGColor { public static var typeID: UInt { CGColorGetTypeID() } }
extension CGPath { public static var typeID: UInt { CGPathGetTypeID() } }
extension CGColorSpace { public static var typeID: UInt { CGColorSpaceGetTypeID() } }
extension CGContext { public static var typeID: UInt { CGContextGetTypeID() } }
// Drawing goes to memory right away.
extension CGContext { public func flush() {}; public func synchronize() {} }
extension CGColorRenderingIntent { public static var defaultIntent: Self { Self(rawValue: 0)! } }
extension CGColorSpace { public var supportsOutput: Bool { model != .pattern && model != .indexed } }
extension CGColorSpaceModel { public static let rgb = CGColorSpaceModel.RGB, cmyk = CGColorSpaceModel.CMYK, xyz = CGColorSpaceModel.XYZ }

extension CGGradient: _CGGradientMaking {}
public protocol _CGGradientMaking {}
extension _CGGradientMaking where Self: CGGradient {
  public init?(colorsSpace space: CGColorSpace?, colors: CFArray, locations: UnsafePointer<CGFloat>?) {
    guard let made = _CGGradientCreate(space, colors as [AnyObject], locations) else { return nil }
    self = unsafeDowncast(made, to: Self.self)
  }
}

// MARK: Patterns and layers
extension CGContext {
  public func setFillColorSpace(_ space: CGColorSpace) { CGContextSetFillColorSpace(self, space) }
  public func setStrokeColorSpace(_ space: CGColorSpace) { CGContextSetStrokeColorSpace(self, space) }
  public func setFillColor(_ components: UnsafePointer<CGFloat>) { CGContextSetFillColor(self, components) }
  public func setStrokeColor(_ components: UnsafePointer<CGFloat>) { CGContextSetStrokeColor(self, components) }
  public func setFillPattern(_ pattern: CGPattern, colorComponents: UnsafePointer<CGFloat>) { CGContextSetFillPattern(self, pattern, colorComponents) }
  public func setStrokePattern(_ pattern: CGPattern, colorComponents: UnsafePointer<CGFloat>) { CGContextSetStrokePattern(self, pattern, colorComponents) }
  public func setPatternPhase(_ phase: CGSize) { CGContextSetPatternPhase(self, phase) }
  public func draw(_ layer: CGLayer, at point: CGPoint) { CGContextDrawLayerAtPoint(self, point, layer) }
  public func draw(_ layer: CGLayer, in rect: CGRect) { CGContextDrawLayerInRect(self, rect, layer) }
}
extension CGLayer {
  public class var typeID: UInt { CGLayerGetTypeID() }
  public var size: CGSize { CGLayerGetSize(self) }
  public var context: CGContext? { CGLayerGetContext(self) }
}
extension CGPattern { public class var typeID: UInt { CGPatternGetTypeID() } }
extension CGColorSpace { public var baseColorSpace: CGColorSpace? { CGColorSpaceGetBaseColorSpace(self) } }
extension CGContext: CustomStringConvertible {
  public var description: String { "<CGContext 0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))> (\(width > 0 ? "kCGContextTypeBitmap" : "kCGContextTypeUnknown"))" }
}

extension CGImage {
  public var shouldInterpolate: Bool { true }
  public var decode: UnsafePointer<CGFloat>? { nil }
  public var contentHeadroom: Float { 1 }
  public var pixelFormatInfo: CGImagePixelFormatInfo { .packed }
}

/// The steps of a transform, done in this order: scale, shear, rotation, translation.
public struct CGAffineTransformComponents: Equatable, Sendable {
  public var scale: CGSize, horizontalShear: CGFloat, rotation: CGFloat, translation: CGVector
  public init() { self.init(scale: .zero, horizontalShear: 0, rotation: 0, translation: CGVector(dx: 0, dy: 0)) }
  public init(scale: CGSize, horizontalShear: CGFloat, rotation: CGFloat, translation: CGVector) {
    (self.scale, self.horizontalShear, self.rotation, self.translation) = (scale, horizontalShear, rotation, translation)
  }
}
extension CGAffineTransform {
  public init(_ components: CGAffineTransformComponents) {
    let (sx, sy, shear) = (components.scale.width, components.scale.height, components.horizontalShear)
    let (sine, cosine) = (sin(components.rotation), cos(components.rotation))
    self.init(a: sx * cosine, b: sx * sine, c: sy * (shear * cosine - sine), d: sy * (shear * sine + cosine), tx: components.translation.dx, ty: components.translation.dy)
  }
  public func decomposed() -> CGAffineTransformComponents {
    let sx = hypot(a, b), turn = sx == 0 ? 0 : atan2(b, a)
    let sy = d * cos(turn) - c * sin(turn), sheared = c * cos(turn) + d * sin(turn)
    return CGAffineTransformComponents(scale: CGSize(width: sx, height: sy), horizontalShear: sy == 0 ? 0 : sheared / sy, rotation: turn, translation: CGVector(dx: tx, dy: ty))
  }
}

// Lists of numbers, as Apple writes them
extension CGVector: @retroactive Codable {
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(dx: try list.decode(CGFloat.self), dy: try list.decode(CGFloat.self))
  }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(dx); try list.encode(dy) }
}
extension CGAffineTransform: @retroactive Codable {
  public init(from decoder: any Decoder) throws {
    var list = try decoder.unkeyedContainer()
    self.init(a: try list.decode(CGFloat.self), b: try list.decode(CGFloat.self), c: try list.decode(CGFloat.self), d: try list.decode(CGFloat.self), tx: try list.decode(CGFloat.self), ty: try list.decode(CGFloat.self))
  }
  public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(a); try list.encode(b); try list.encode(c); try list.encode(d); try list.encode(tx); try list.encode(ty) }
}

@_silgen_name("sr_thread_yields") private func threadYields(_ yields: Bool)
/// Draws in the background of a thread that draws frames: the frames get most cores. Other frameworks of ours use it.
public func _simYielding<T>(_ draw: () -> T) -> T { threadYields(true); defer { threadYields(false) }; return draw() }
