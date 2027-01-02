import Foundation
import CoreFoundation

// Core Graphics' older functions

public func CGPointMake(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
public func CGSizeMake(_ width: CGFloat, _ height: CGFloat) -> CGSize { CGSize(width: width, height: height) }
public func CGRectMake(_ x: CGFloat, _ y: CGFloat, _ width: CGFloat, _ height: CGFloat) -> CGRect { CGRect(x: x, y: y, width: width, height: height) }
public let CGPointZero = CGPoint.zero, CGSizeZero = CGSize.zero, CGRectZero = CGRect.zero, CGRectNull = CGRect.null, CGRectInfinite = CGRect.infinite
public func CGVectorMake(_ dx: CGFloat, _ dy: CGFloat) -> CGVector { CGVector(dx: dx, dy: dy) }
public func CGRectGetMinX(_ rect: CGRect) -> CGFloat { rect.minX }
public func CGRectGetMidX(_ rect: CGRect) -> CGFloat { rect.midX }
public func CGRectGetMaxX(_ rect: CGRect) -> CGFloat { rect.maxX }
public func CGRectGetMinY(_ rect: CGRect) -> CGFloat { rect.minY }
public func CGRectGetMidY(_ rect: CGRect) -> CGFloat { rect.midY }
public func CGRectGetMaxY(_ rect: CGRect) -> CGFloat { rect.maxY }
public func CGRectGetWidth(_ rect: CGRect) -> CGFloat { rect.width }
public func CGRectGetHeight(_ rect: CGRect) -> CGFloat { rect.height }
public func CGRectStandardize(_ rect: CGRect) -> CGRect { rect.standardized }
public func CGRectIntegral(_ rect: CGRect) -> CGRect { rect.integral }
public func CGRectIsEmpty(_ rect: CGRect) -> Bool { rect.isEmpty }
public func CGRectIsNull(_ rect: CGRect) -> Bool { rect.isNull }
public func CGRectIsInfinite(_ rect: CGRect) -> Bool { rect.isInfinite }
public func CGRectInset(_ rect: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { rect.insetBy(dx: dx, dy: dy) }
public func CGRectOffset(_ rect: CGRect, _ dx: CGFloat, _ dy: CGFloat) -> CGRect { rect.offsetBy(dx: dx, dy: dy) }
public func CGRectUnion(_ a: CGRect, _ b: CGRect) -> CGRect { a.union(b) }
public func CGRectIntersection(_ a: CGRect, _ b: CGRect) -> CGRect { a.intersection(b) }
public func CGRectIntersectsRect(_ a: CGRect, _ b: CGRect) -> Bool { a.intersects(b) }
public func CGRectContainsPoint(_ rect: CGRect, _ point: CGPoint) -> Bool { rect.contains(point) }
public func CGRectContainsRect(_ a: CGRect, _ b: CGRect) -> Bool { a.contains(b) }
public func CGRectEqualToRect(_ a: CGRect, _ b: CGRect) -> Bool { a == b }
public func CGPointEqualToPoint(_ a: CGPoint, _ b: CGPoint) -> Bool { a == b }
public func CGSizeEqualToSize(_ a: CGSize, _ b: CGSize) -> Bool { a == b }
public func CGPointApplyAffineTransform(_ point: CGPoint, _ t: CGAffineTransform) -> CGPoint { point.applying(t) }
public func CGSizeApplyAffineTransform(_ size: CGSize, _ t: CGAffineTransform) -> CGSize { size.applying(t) }
public func CGRectApplyAffineTransform(_ rect: CGRect, _ t: CGAffineTransform) -> CGRect { rect.applying(t) }
public let CGAffineTransformIdentity = CGAffineTransform.identity
public func CGAffineTransformMake(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ tx: CGFloat, _ ty: CGFloat) -> CGAffineTransform { CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty) }
public func CGAffineTransformMakeTranslation(_ tx: CGFloat, _ ty: CGFloat) -> CGAffineTransform { CGAffineTransform(translationX: tx, y: ty) }
public func CGAffineTransformMakeScale(_ sx: CGFloat, _ sy: CGFloat) -> CGAffineTransform { CGAffineTransform(scaleX: sx, y: sy) }
public func CGAffineTransformMakeRotation(_ angle: CGFloat) -> CGAffineTransform { CGAffineTransform(rotationAngle: angle) }
public func CGAffineTransformTranslate(_ t: CGAffineTransform, _ tx: CGFloat, _ ty: CGFloat) -> CGAffineTransform { t.translatedBy(x: tx, y: ty) }
public func CGAffineTransformScale(_ t: CGAffineTransform, _ sx: CGFloat, _ sy: CGFloat) -> CGAffineTransform { t.scaledBy(x: sx, y: sy) }
public func CGAffineTransformRotate(_ t: CGAffineTransform, _ angle: CGFloat) -> CGAffineTransform { t.rotated(by: angle) }
public func CGAffineTransformInvert(_ t: CGAffineTransform) -> CGAffineTransform { t.inverted() }
public func CGAffineTransformConcat(_ a: CGAffineTransform, _ b: CGAffineTransform) -> CGAffineTransform { a.concatenating(b) }
public func CGAffineTransformIsIdentity(_ t: CGAffineTransform) -> Bool { t.isIdentity }
public func CGAffineTransformEqualToTransform(_ a: CGAffineTransform, _ b: CGAffineTransform) -> Bool { a == b }
public func __CGAffineTransformMake(_ a: CGFloat, _ b: CGFloat, _ c: CGFloat, _ d: CGFloat, _ tx: CGFloat, _ ty: CGFloat) -> CGAffineTransform { CGAffineTransform(a: a, b: b, c: c, d: d, tx: tx, ty: ty) }
public func __CGPointEqualToPoint(_ a: CGPoint, _ b: CGPoint) -> Bool { a == b }
public func __CGSizeEqualToSize(_ a: CGSize, _ b: CGSize) -> Bool { a == b }
public let kCGBitmapByteOrder16Host = CGBitmapInfo.byteOrder16Little, kCGBitmapByteOrder32Host = CGBitmapInfo.byteOrder32Little
public typealias CGPathApplierFunction = @convention(c) (UnsafeMutableRawPointer?, UnsafePointer<CGPathElement>) -> Void

// The numbers mean nothing beyond this app
extension CGColor: _CFTyped { public static var _cfTypeID: CFTypeID { 301 }; public class var typeID: CFTypeID { 301 } }
extension CGColorSpace: _CFTyped { public static var _cfTypeID: CFTypeID { 302 }; public class var typeID: CFTypeID { 302 } }
extension CGImage: _CFTyped { public static var _cfTypeID: CFTypeID { 303 }; public class var typeID: CFTypeID { 303 } }
extension CGPath: _CFTyped { public static var _cfTypeID: CFTypeID { 304 }; public class var typeID: CFTypeID { 304 } }
extension CGContext: _CFTyped { public static var _cfTypeID: CFTypeID { 305 }; public class var typeID: CFTypeID { 305 } }
extension CGLayer: _CFTyped { public static var _cfTypeID: CFTypeID { 306 }; public class var typeID: CFTypeID { 306 } }
extension CGFont: _CFTyped { public static var _cfTypeID: CFTypeID { 307 }; public class var typeID: CFTypeID { 307 } }
extension CGGradient: _CFTyped { public static var _cfTypeID: CFTypeID { 308 }; public class var typeID: CFTypeID { 308 } }
extension CGPattern: _CFTyped { public static var _cfTypeID: CFTypeID { 309 }; public class var typeID: CFTypeID { 309 } }
extension CGDataProvider: _CFTyped { public static var _cfTypeID: CFTypeID { 310 }; public class var typeID: CFTypeID { 310 } }
extension CGPDFDocument: _CFTyped { public static var _cfTypeID: CFTypeID { 311 }; public class var typeID: CFTypeID { 311 } }
extension CGPDFPage: _CFTyped { public static var _cfTypeID: CFTypeID { 312 }; public class var typeID: CFTypeID { 312 } }
extension CGShading: _CFTyped { public static var _cfTypeID: CFTypeID { 313 }; public class var typeID: CFTypeID { 313 } }
extension CGFunction: _CFTyped { public static var _cfTypeID: CFTypeID { 314 }; public class var typeID: CFTypeID { 314 } }
extension CGColorConversionInfo: _CFTyped { public static var _cfTypeID: CFTypeID { 315 }; public class var typeID: CFTypeID { 315 } }

extension CGBitmapInfo {
  public var alpha: CGImageAlphaInfo { CGImageAlphaInfo(rawValue: rawValue & 0x1f) ?? .none }
  public var byteOrder: CGImageByteOrderInfo { CGImageByteOrderInfo(rawValue: rawValue & 0x7000) ?? .orderDefault }
}
extension CGColorSpace {
  public func isHDR() -> Bool { isHLGBased() || isPQBased() }
  public func isHLGBased() -> Bool { (name as String?)?.contains("HLG") ?? false }
  public func isPQBased() -> Bool { (name as String?)?.contains("PQ") ?? false }
}
public func CGColorSpaceIsHLGBased(_ space: CGColorSpace) -> Bool { space.isHLGBased() }
public func CGColorSpaceIsPQBased(_ space: CGColorSpace) -> Bool { space.isPQBased() }

extension CGPath {
  /// Four corners in a row whose sides follow the axes.
  public func isRect(_ rect: UnsafeMutablePointer<CGRect>?) -> Bool {
    var points: [CGPoint] = [], plain = true
    applyWithBlock { item in
      switch item.pointee.type {
      case .moveToPoint: if points.isEmpty { points.append(item.pointee.points[0]) } else if item.pointee.points[0] != points[0] { plain = false }
      case .addLineToPoint: points.append(item.pointee.points[0])
      case .closeSubpath: break
      default: plain = false
      }
    }
    if points.count == 5, points.last == points.first { points.removeLast() }
    guard plain, points.count == 4 else { return false }
    let across = points[0].y == points[1].y && points[1].x == points[2].x && points[2].y == points[3].y && points[3].x == points[0].x
    let down = points[0].x == points[1].x && points[1].y == points[2].y && points[2].x == points[3].x && points[3].y == points[0].y
    guard across || down else { return false }
    rect?.pointee = boundingBoxOfPath; return true
  }
}

// MARK: Shadings: gradients whose colors a function works out
public typealias CGFunctionEvaluateCallback = (UnsafeMutableRawPointer?, UnsafePointer<CGFloat>, UnsafeMutablePointer<CGFloat>) -> Void
public typealias CGFunctionReleaseInfoCallback = (UnsafeMutableRawPointer?) -> Void
public struct CGFunctionCallbacks {
  public var version: UInt32 = 0, evaluate: CGFunctionEvaluateCallback?, releaseInfo: CGFunctionReleaseInfoCallback?
  public init() {}
  public init(version: UInt32, evaluate: CGFunctionEvaluateCallback?, releaseInfo: CGFunctionReleaseInfoCallback?) { self.version = version; self.evaluate = evaluate; self.releaseInfo = releaseInfo }
}
public final class CGFunction: @unchecked Sendable {
  private let info: UnsafeMutableRawPointer?, callbacks: CGFunctionCallbacks, range: [CGFloat]
  let inputs: Int, outputs: Int, domain: [CGFloat]
  public init?(info: UnsafeMutableRawPointer? = nil, domainDimension: Int, domain: UnsafePointer<CGFloat>? = nil, rangeDimension: Int, range: UnsafePointer<CGFloat>? = nil, callbacks: UnsafePointer<CGFunctionCallbacks>) {
    guard domainDimension > 0, rangeDimension > 0, callbacks.pointee.evaluate != nil else { return nil }
    self.info = info; self.callbacks = callbacks.pointee; inputs = domainDimension; outputs = rangeDimension
    self.domain = domain.map { Array(UnsafeBufferPointer(start: $0, count: domainDimension * 2)) } ?? (0..<domainDimension).flatMap { _ in [0, 1] }
    self.range = range.map { Array(UnsafeBufferPointer(start: $0, count: rangeDimension * 2)) } ?? []
  }
  deinit { callbacks.releaseInfo?(info) }
  func callAsFunction(_ t: CGFloat) -> [CGFloat] {
    var out = [CGFloat](repeating: 0, count: outputs), input = [CGFloat](repeating: 0, count: inputs); input[0] = domain[0] + t * (domain[1] - domain[0]); callbacks.evaluate!(info, input, &out)
    if !range.isEmpty { for i in 0..<outputs { out[i] = min(max(out[i], range[i * 2]), range[i * 2 + 1]) } }
    return out
  }
}
public final class CGShading: @unchecked Sendable {
  let gradient: CGGradient, start: CGPoint, end: CGPoint, radii: (CGFloat, CGFloat)?, options: CGGradientDrawingOptions
  public var contentHeadroom: Float { 0 }
  private init?(_ space: CGColorSpace, _ start: CGPoint, _ end: CGPoint, _ radii: (CGFloat, CGFloat)?, _ function: CGFunction, _ before: Bool, _ after: Bool) {
    guard function.inputs == 1, function.outputs == space.numberOfComponents + 1 else { return nil }
    // Straight lines between 256 samples: finer than 8 bits of color can show
    let places = (0...255).map { CGFloat($0) / 255 }, colors = places.flatMap { function($0) }
    guard let made = CGGradient(colorSpace: space, colorComponents: colors, locations: places, count: places.count) else { return nil }
    gradient = made; self.start = start; self.end = end; self.radii = radii
    options = before ? (after ? [.drawsBeforeStartLocation, .drawsAfterEndLocation] : .drawsBeforeStartLocation) : after ? .drawsAfterEndLocation : []
  }
  public convenience init?(axialSpace space: CGColorSpace, start: CGPoint, end: CGPoint, function: CGFunction, extendStart: Bool, extendEnd: Bool) { self.init(space, start, end, nil, function, extendStart, extendEnd) }
  public convenience init?(radialSpace space: CGColorSpace, start: CGPoint, startRadius: CGFloat, end: CGPoint, endRadius: CGFloat, function: CGFunction, extendStart: Bool, extendEnd: Bool) {
    self.init(space, start, end, (startRadius, endRadius), function, extendStart, extendEnd)
  }
}
extension CGContext {
  public func drawShading(_ shading: CGShading) {
    if let radii = shading.radii { drawRadialGradient(shading.gradient, startCenter: shading.start, startRadius: radii.0, endCenter: shading.end, endRadius: radii.1, options: shading.options) }
    else { drawLinearGradient(shading.gradient, start: shading.start, end: shading.end, options: shading.options) }
  }
  public func setFillColor(cyan: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) { setFillColor(CGColor(genericCMYKCyan: cyan, magenta: magenta, yellow: yellow, black: black, alpha: alpha)) }
  public func setStrokeColor(cyan: CGFloat, magenta: CGFloat, yellow: CGFloat, black: CGFloat, alpha: CGFloat) { setStrokeColor(CGColor(genericCMYKCyan: cyan, magenta: magenta, yellow: yellow, black: black, alpha: alpha)) }
}
extension CGImage {
  /// Makes the pixels transparent whose color lies between these pairs of least and most, each from 0 to 255.
  public func copy(maskingColorComponents limits: [CGFloat]) -> CGImage? {
    let gray = colorSpace?.model == .monochrome; guard limits.count == (gray ? 2 : 6), alphaInfo == .none || alphaInfo == .noneSkipLast || alphaInfo == .noneSkipFirst else { return nil }
    guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    context.draw(self, in: CGRect(x: 0, y: 0, width: width, height: height)); guard let bytes = context.data?.assumingMemoryBound(to: UInt8.self) else { return nil }
    let range = (0..<3).map { limits[gray ? 0 : $0 * 2]...max(limits[gray ? 0 : $0 * 2], limits[gray ? 1 : $0 * 2 + 1]) }
    for y in 0..<height {
      let row = bytes + y * context.bytesPerRow
      for x in 0..<width where range[0].contains(CGFloat(row[x * 4])) && range[1].contains(CGFloat(row[x * 4 + 1])) && range[2].contains(CGFloat(row[x * 4 + 2])) { for i in 0..<4 { row[x * 4 + i] = 0 } }
    }
    return context.makeImage()
  }
}

/// How to get from one color space to another. Core Graphics converts here by itself when it draws.
public final class CGColorConversionInfo: @unchecked Sendable {
  public let source: CGColorSpace, destination: CGColorSpace
  public init?(src: CGColorSpace, dst: CGColorSpace) { guard src.model != .pattern, dst.model != .pattern else { return nil }; source = src; destination = dst }
  public convenience init?(optionsSrc: CGColorSpace, dst: CGColorSpace, options: CFDictionary? = nil) { self.init(src: optionsSrc, dst: dst) }
}
public enum CGColorConversionInfoTransformType: UInt32, Sendable { case transformFromSpace, transformToSpace, transformApplySpace }
