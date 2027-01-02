// What CoreText, ImageIO, PDFKit and frameworks/Sources/CoreGraphics/{Font,Encoding,PDF}.swift need from the renderer, for the objects
// of UIKit's Core Graphics. frameworks/Sources/CoreGraphics/Bridge.swift does the same for the one written in Swift.
import CoreFoundation
import Foundation
import ObjectiveC
@_implementationOnly import SimRender

@_silgen_name("SIMContext") private func renderer(of c: CGContext) -> UnsafeMutableRawPointer
@_silgen_name("SIMImage") private func renderer(of i: CGImage) -> UnsafeMutableRawPointer
@_silgen_name("SIMTextMode") private func textMode(_ c: CGContext) -> Int32
@_silgen_name("SIMImageMake") private func makeImage(_ i: UnsafeMutableRawPointer, _ opaque: Bool) -> Unmanaged<CGImage>
@_silgen_name("SIMPathMake") private func makePath(_ p: UnsafeMutableRawPointer) -> Unmanaged<CGPath>

func cg(_ t: SrAffine) -> CGAffineTransform { CGAffineTransform(a: t.a, b: t.b, c: t.c, d: t.d, tx: t.tx, ty: t.ty) }
func sr(_ t: CGAffineTransform) -> SrAffine { SrAffine(a: Double(t.a), b: Double(t.b), c: Double(t.c), d: Double(t.d), tx: Double(t.tx), ty: Double(t.ty)) }
func release(_ object: OpaquePointer) { sr_release(UnsafeMutableRawPointer(object)) }

extension CGPath { public static func _sim(taking ref: UnsafeMutableRawPointer) -> CGPath { makePath(ref).takeRetainedValue() } }
extension CGImage {
  var ref: OpaquePointer { OpaquePointer(renderer(of: self)) }
  public var _simRetained: UnsafeMutableRawPointer { let image = renderer(of: self); sr_retain(image); return image }
  public static func _sim(retaining ref: UnsafeMutableRawPointer, alpha: CGImageAlphaInfo = .premultipliedLast, gray: Bool = false) -> CGImage {
    makeImage(ref, [.none, .noneSkipFirst, .noneSkipLast].contains(alpha)).takeRetainedValue()
  }
  /// 8 bits, red first, alpha multiplied in. Copies the pixels.
  public static func _sim(rgba: UnsafeRawPointer, width: Int, height: Int, bytesPerRow: Int, opaque: Bool) -> CGImage? {
    guard let ref = sr_image_create_rgba(rgba, Int32(width), Int32(height), Int64(bytesPerRow), true, 1) else { return nil }
    defer { release(ref) }
    return _sim(retaining: UnsafeMutableRawPointer(ref), alpha: opaque ? .noneSkipLast : .premultipliedLast)
  }
  /// Triangles in space, for 3D charts. Each corner is laid out as an SrCorner: x, y and depth as Float, then a color of four from byte 16 on.
  public static func _triangles(_ corners: UnsafeRawPointer, count: Int, width: Int, height: Int) -> CGImage? {
    guard let ref = sr_image_create_triangles(corners.assumingMemoryBound(to: SrCorner.self), count, Int32(width), Int32(height), 1) else { return nil }
    defer { release(ref) }
    return _sim(retaining: UnsafeMutableRawPointer(ref))
  }
  /// Frames of a video: 8 bits, blue first, without alpha. Copies the pixels.
  public static func _sim(bgrx: UnsafeRawPointer, width: Int, height: Int, bytesPerRow: Int) -> CGImage? {
    guard width > 0, height > 0, bytesPerRow >= width * 4 else { return nil }
    let pixels = [UInt32](unsafeUninitializedCapacity: width * height) { out, count in
      for y in 0..<height {
        let row = bgrx + y * bytesPerRow, to = out.baseAddress! + y * width
        for x in 0..<width {
          let p = UInt32(littleEndian: row.loadUnaligned(fromByteOffset: x * 4, as: UInt32.self))
          to[x] = (0xff00_0000 | (p & 0xff00) | (p >> 16 & 0xff) | (p & 0xff) << 16).littleEndian
        }
      }
      count = width * height
    }
    return pixels.withUnsafeBytes { _sim(rgba: $0.baseAddress!, width: width, height: height, bytesPerRow: width * 4, opaque: true) }
  }
  /// The pixels in that form
  public func _simRead(into bytes: UnsafeMutableRawPointer, bytesPerRow: Int) -> Bool { sr_image_read_rgba(ref, bytes, Int64(bytesPerRow), true) }
}
extension CGColor { public var _simComponents: [Double] { CGColorGetComponents(self).map { k in (0..<4).map { Double(k[$0]) } } ?? [0, 0, 0, 0] } }

public typealias CGFontIndex = UInt16
private struct TextState { var font: CGFont?, size: CGFloat = 0, spacing: CGFloat = 0 }
private let textKey = UnsafeRawPointer(UnsafeMutableRawPointer.allocate(byteCount: 1, alignment: 1))
extension CGContext {
  var ref: OpaquePointer { OpaquePointer(renderer(of: self)) }
  public var _simTextMode: CGTextDrawingMode { CGTextDrawingMode(rawValue: textMode(self)) ?? .fill }
  /// Runs `body` with the renderer's context in text space, turned over because the renderer draws upright glyphs with y going down.
  public func _simDrawText(_ body: (UnsafeMutableRawPointer) -> Void) {
    sr_context_save(ref)
    sr_context_concat(ref, sr(textMatrix))
    sr_context_scale(ref, 1, -1)
    body(UnsafeMutableRawPointer(ref))
    sr_context_restore(ref)
  }

  // Unlike the rest of the state, the font isn't saved and restored.
  private var text: TextState {
    get { objc_getAssociatedObject(self, textKey) as? TextState ?? TextState() }
    set { objc_setAssociatedObject(self, textKey, newValue, .OBJC_ASSOCIATION_RETAIN) }
  }
  public func setFont(_ font: CGFont) { text.font = font }
  public func setFontSize(_ size: CGFloat) { text.size = size }
  public func setCharacterSpacing(_ spacing: CGFloat) { text.spacing = spacing }
  public func showGlyphs(_ glyphs: [CGGlyph], at positions: [CGPoint]) {
    guard let font = text.font, let name = font.postScriptName as String?, let scaled = sr_font_create_postscript(name, Double(text.size)) else { return }
    defer { release(scaled) }
    let count = min(glyphs.count, positions.count), mode = _simTextMode
    _simDrawText { context in
      let context = OpaquePointer(context), points = positions.map { SrPoint(x: Double($0.x), y: -Double($0.y)) }
      if [.fill, .fillStroke, .fillClip, .fillStrokeClip].contains(mode) { sr_context_draw_glyphs(context, scaled, glyphs, points, Int32(count)) }
      guard [.stroke, .fillStroke, .strokeClip, .fillStrokeClip].contains(mode) else { return }
      for i in 0..<count {
        guard let shape = sr_font_copy_glyph_path(scaled, glyphs[i]) else { continue }
        if let moved = sr_path_copy_transformed(shape, SrAffine(a: 1, b: 0, c: 0, d: 1, tx: points[i].x, ty: points[i].y)) { sr_context_draw_path(context, moved, 4); release(moved) }  // 4 is SR_DRAW_STROKE.
        release(shape)
      }
    }
  }
}
