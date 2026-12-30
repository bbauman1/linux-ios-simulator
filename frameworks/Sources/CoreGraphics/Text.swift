import Foundation
@_implementationOnly import SimRender

public typealias CGGlyph = UInt16
public typealias CGFontIndex = UInt16
public enum CGTextDrawingMode: Int32, Sendable { case fill, stroke, fillStroke, invisible, fillClip, strokeClip, fillStrokeClip, clip }

struct TextState {
    var font: CGFont?, size: CGFloat = 0, mode = CGTextDrawingMode.fill, spacing: CGFloat = 0
}
extension CGContext {
    public func setFont(_ font: CGFont) { text.font = font }
    public func setFontSize(_ size: CGFloat) { text.size = size }
    /// The modes that clip draw only.
    public func setTextDrawingMode(_ mode: CGTextDrawingMode) { text.mode = mode }
    public var _simTextMode: CGTextDrawingMode { text.mode }
    public func setCharacterSpacing(_ spacing: CGFloat) { text.spacing = spacing }
    public func setShouldSmoothFonts(_ on: Bool) {}
    public func setAllowsFontSmoothing(_ on: Bool) {}
    public func setShouldSubpixelPositionFonts(_ on: Bool) {}
    public func setAllowsFontSubpixelPositioning(_ on: Bool) {}
    public func setShouldSubpixelQuantizeFonts(_ on: Bool) {}
    public func setAllowsFontSubpixelQuantization(_ on: Bool) {}
    public var textPosition: CGPoint {
        get { CGPoint(x: textMatrix.tx, y: textMatrix.ty) }
        set { textMatrix.tx = newValue.x; textMatrix.ty = newValue.y }
    }
    public func showGlyphs(_ glyphs: [CGGlyph], at positions: [CGPoint]) {
        guard let font = text.font, let name = font.postScriptName as String?, let scaled = sr_font_create_postscript(name, Double(text.size)) else { return }
        defer { release(scaled) }
        let count = min(glyphs.count, positions.count)
        _simDrawText { [text] context in
            let context = OpaquePointer(context)
            let points = positions.map { SrPoint(x: Double($0.x), y: -Double($0.y)) }
            if [.fill, .fillStroke, .fillClip, .fillStrokeClip].contains(text.mode) { sr_context_draw_glyphs(context, scaled, glyphs, points, Int32(count)) }
            guard [.stroke, .fillStroke, .strokeClip, .fillStrokeClip].contains(text.mode) else { return }
            for i in 0..<count {
                guard let shape = sr_font_copy_glyph_path(scaled, glyphs[i]), let moved = sr_path_copy_transformed(shape, SrAffine(a: 1, b: 0, c: 0, d: 1, tx: points[i].x, ty: points[i].y)) else { continue }
                sr_context_draw_path(context, moved, 4)  // SR_DRAW_STROKE
                release(moved); release(shape)
            }
        }
    }
    /// Runs `body` with the renderer's context in text space, turned over because the renderer draws upright glyphs with y going down.
    public func _simDrawText(_ body: (UnsafeMutableRawPointer) -> Void) {
        draw {
            sr_context_save(ref)
            sr_context_concat(ref, sr(textMatrix))
            sr_context_scale(ref, 1, -1)
            body(UnsafeMutableRawPointer(ref))
            sr_context_restore(ref)
        }
    }
}
