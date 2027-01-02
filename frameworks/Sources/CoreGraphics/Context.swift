import Foundation
@_implementationOnly import SimRender

public enum CGBlendMode: Int32, Sendable {
    case normal, multiply, screen, overlay, darken, lighten, colorDodge, colorBurn, softLight, hardLight, difference, exclusion
    case hue, saturation, color, luminosity, clear, copy, sourceIn, sourceOut, sourceAtop, destinationOver, destinationIn
    case destinationOut, destinationAtop, xor, plusDarker, plusLighter
}
public enum CGInterpolationQuality: Int32, Sendable { case `default` = 0, none = 1, low = 2, medium = 4, high = 3 }

/// What the renderer's own state has no place for
private struct Paint {
    var fill: PatternPaint?, stroke: PatternPaint?, fillSpace: CGColorSpace?, strokeSpace: CGColorSpace?, fillColor = CGColor.black, alpha: CGFloat = 1, phase = CGSize.zero
    /// For contexts with more than 8 bits, which draw pictures themselves
    var blend = CGBlendMode.normal, isClipped = false, hasShadow = false
}

public typealias CGBitmapContextReleaseDataCallback = @convention(c) (UnsafeMutableRawPointer?, UnsafeMutableRawPointer?) -> Void
/// A bitmap context, with its origin at the bottom left. The renderer draws in its own RGBA pixels; `data` is a copy in the
/// format the app asked for. Once an app has seen that memory, it is brought up to date after each drawing call, and what the
/// app writes there is picked up before the next one.
public final class CGContext {
    private(set) var ref: OpaquePointer
    private let format: PixelFormat
    private var flip: CGAffineTransform
    /// The document that this draws a page of, if it writes a PDF.
    var pdf: PDFWriter?
    private var pixels: UnsafeMutableRawPointer
    private let ownsPixels: Bool
    private var released: (() -> Void)?
    /// The renderer draws on `pixels` itself, so there is nothing to copy between them.
    private let isDirect: Bool
    private var isShared: Bool
    private var lastSeen: Data
    private var builder = CGMutablePath()  // in base space, so later changes of the CTM do not move it

    public let width, height, bytesPerRow: Int
    public let colorSpace: CGColorSpace?
    public var bitsPerComponent: Int { deep.map { $0.layout.numberSize * 8 } ?? 8 }
    public var bitsPerPixel: Int { (deep?.layout.size ?? format.bytes) * 8 }
    public var bitmapInfo: CGBitmapInfo { deep?.layout.info ?? format.info }
    public var alphaInfo: CGImageAlphaInfo { deep?.layout.alpha ?? format.alpha }

    /// Takes 8 or 16 bits per component, and 16 or 32 as floating point numbers. As on iOS, RGB needs four components with premultiplied or no alpha.
    public init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32) {
        if bitsPerComponent > 8 {
            guard (1...32767).contains(width), (1...32767).contains(height), let layout = DeepLayout(space: space, info: CGBitmapInfo(rawValue: bitmapInfo), bits: bitsPerComponent, bitsPerPixel: nil),
                  layout.isMultiplied, layout.isGray ? layout.count == 1 : layout.count == 4 else { return nil }
            let row = bytesPerRow == 0 ? (width * layout.size + 15) / 16 * 16 : bytesPerRow
            guard row >= width * layout.size, let ref = sr_context_create_bitmap(Int32(width), Int32(height), 1) else { return nil }
            pixels = data ?? .allocate(byteCount: row * height, alignment: 16)
            if data == nil { pixels.initializeMemory(as: UInt8.self, repeating: 0, count: row * height) }
            self.ref = ref; self.width = width; self.height = height; self.bytesPerRow = row; colorSpace = space
            format = PixelFormat(space: nil, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), bitsPerPixel: nil)!
            ownsPixels = data == nil; isDirect = true; isShared = false; lastSeen = Data()
            flip = CGAffineTransform(1, 0, 0, -1, 0, CGFloat(height))
            deep = DeepCanvas(layout: layout, pixels: pixels, width: width, height: height, bytesPerRow: row, space: space)
            sr_context_concat(ref, sr(flip))
            setFillColor(.black); setStrokeColor(.black)
            return
        }
        guard (1...32767).contains(width), (1...32767).contains(height), bitsPerComponent == 8,
              let format = PixelFormat(space: space, info: CGBitmapInfo(rawValue: bitmapInfo), bitsPerPixel: nil) else { return nil }
        guard format.bytes == 4 || format.bytes == 1, format.alpha != .first, format.alpha != .last else { return nil }
        let row = bytesPerRow == 0 ? (width * format.bytes + 15) / 16 * 16 : bytesPerRow
        guard row >= width * format.bytes else { return nil }
        let pixels = data ?? .allocate(byteCount: row * height, alignment: 16)
        if data == nil { pixels.initializeMemory(as: UInt8.self, repeating: 0, count: row * height) }
        let direct = format.direct.flatMap { sr_context_create_bitmap_on(pixels, Int32(width), Int32(height), Int64(row), $0, 1) }
        guard let ref = direct ?? sr_context_create_bitmap(Int32(width), Int32(height), 1) else {
            if data == nil { pixels.deallocate() }
            return nil
        }
        if data != nil, direct != nil { sr_context_shares_pixels(ref) }
        self.pixels = pixels; isDirect = direct != nil
        self.ref = ref; self.format = format; self.width = width; self.height = height
        self.bytesPerRow = row; colorSpace = format.alpha == .alphaOnly ? nil : space
        ownsPixels = data == nil; isShared = data != nil && direct == nil
        lastSeen = Data(count: direct == nil ? row * height : 0)
        flip = CGAffineTransform(1, 0, 0, -1, 0, CGFloat(height))
        readSharedPixels()
        sr_context_concat(ref, sr(flip))
        setFillColor(.black); setStrokeColor(.black)
    }
    public convenience init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: CGBitmapInfo) {
        self.init(data: data, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow, space: space, bitmapInfo: bitmapInfo.rawValue)
    }
    /// The memory has to outlive the context. So the callback runs when the context is gone.
    public convenience init?(data: UnsafeMutableRawPointer?, width: Int, height: Int, bitsPerComponent: Int, bytesPerRow: Int, space: CGColorSpace, bitmapInfo: UInt32,
                             releaseCallback: CGBitmapContextReleaseDataCallback?, releaseInfo: UnsafeMutableRawPointer?) {
        self.init(data: data, width: width, height: height, bitsPerComponent: bitsPerComponent, bytesPerRow: bytesPerRow, space: space, bitmapInfo: bitmapInfo)
        if let releaseCallback { released = { releaseCallback(releaseInfo, data) } }
    }
    /// UIKit's own context object, when this is the context that a view is drawing in. See Bridge.swift.
    /// UIKit may have drawn in this context without a call to it.
    public var _simDrawnElsewhere = false
    public private(set) var _simOwner: UnsafeMutableRawPointer?
    init(live ref: OpaquePointer, owner: UnsafeMutableRawPointer?) {
        sr_retain(UnsafeMutableRawPointer(ref))
        let space = CGColorSpace(name: CGColorSpace.sRGB)!
        self.ref = ref; _simOwner = owner; colorSpace = space; width = 0; height = 0; bytesPerRow = 0; flip = .identity
        format = PixelFormat(space: space, info: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue), bitsPerPixel: nil)!
        pixels = .allocate(byteCount: 1, alignment: 1); ownsPixels = true; isShared = false; isDirect = false; lastSeen = Data()
    }

    /// Goes on with an empty page of a PDF.
    func turnPage(_ new: OpaquePointer, _ box: CGRect) {
        release(ref); ref = new; saved = []; paint = Paint(); text = TextState(); textMatrix = .identity; builder = CGMutablePath()
        flip = CGAffineTransform(1, 0, 0, -1, -box.minX, box.maxY)
        sr_context_concat(ref, sr(flip))
        setFillColor(.black); setStrokeColor(.black)
    }
    deinit {
        closePDF()
        release(ref)
        if ownsPixels { pixels.deallocate() }
        released?()
    }

    // MARK: Memory

    private func readSharedPixels() {
        guard isShared, lastSeen.withUnsafeBytes({ memcmp($0.baseAddress!, pixels, $0.count) }) != 0,
              let image = CoreGraphics.makeImage(format.toRGBA(pixels, width: width, height: height, bytesPerRow: bytesPerRow), width, height) else { return }
        // The app's own changes replace everything, whatever clip, transform or blend mode is set. The renderer has no call for
        // that, so a clip that is active does limit them.
        sr_context_save(ref)
        sr_context_concat(ref, sr(cg(sr_context_get_ctm(ref)).inverted()))
        sr_context_set_alpha(ref, 1)
        sr_context_set_shadow(ref, SrSize(), 0, SrColor())
        sr_context_set_image_filter(ref, SR_FILTER_NONE)
        sr_context_set_blend_mode(ref, SR_BLEND_COPY)
        sr_context_draw_image(ref, image, SrRect(origin: SrPoint(), size: SrSize(width: Double(width), height: Double(height))))
        sr_context_restore(ref)
        release(image)
        lastSeen = Data(bytes: pixels, count: lastSeen.count)
    }
    private func writePixels() {
        guard let image = sr_context_copy_image(ref) else { return }
        defer { release(image) }
        format.fromRGBA(readRGBA(image), to: pixels, width: width, height: height, bytesPerRow: bytesPerRow)
        lastSeen = Data(bytes: pixels, count: lastSeen.count)
    }
    /// Replaces all that the renderer has, whatever is set. A clip limits it, and does so softly at its edges, hence the repeats.
    private func fillSheet(_ image: OpaquePointer?) {
        sr_context_save(ref)
        sr_context_concat(ref, sr(cg(sr_context_get_ctm(ref)).inverted()))
        sr_context_set_alpha(ref, 1)
        sr_context_set_shadow(ref, SrSize(), 0, SrColor())
        sr_context_set_image_filter(ref, SR_FILTER_NONE)
        sr_context_set_blend_mode(ref, SR_BLEND_COPY)
        let all = SrRect(origin: SrPoint(), size: SrSize(width: Double(width), height: Double(height)))
        for _ in 0..<(paint.isClipped ? 6 : 1) { if let image { sr_context_draw_image(ref, image, all) } else { sr_context_clear_rect(ref, all) } }
        sr_context_restore(ref)
    }
    private func sheet() -> [UInt8] {
        guard let image = sr_context_copy_image(ref) else { return [UInt8](repeating: 0, count: width * height * 4) }
        defer { release(image) }
        return readRGBA(image)
    }
    /// Normal drawing is laid over the pixels. Other ways of mixing need to see them, with 8 bits.
    private func drawDeep(_ deep: DeepCanvas, clears: Bool = false, _ body: () -> Void) {
        if paint.blend == .normal && !clears { body(); deep.lay(over: sheet()) } else {
            guard let image = CoreGraphics.makeImage(deep.shown(), width, height) else { return }
            fillSheet(image); release(image)
            let before = sheet(); body(); deep.take(sheet(), was: before)
        }
        fillSheet(nil)
    }
    /// Pictures keep all their bits, unless they are part of a layer or cast a shadow.
    private func drawDeep(_ image: CGImage, _ rect: CGRect) -> Bool {
        guard let deep, layers == 0, !image.isMask, !paint.hasShadow, paint.blend == .normal || paint.blend == .copy else { return false }
        var cover: [UInt8]?
        if paint.isClipped {
            sr_context_save(ref)
            sr_context_set_alpha(ref, 1); sr_context_set_blend_mode(ref, SR_BLEND_NORMAL); sr_context_set_fill_color(ref, SrColor(r: 1, g: 1, b: 1, a: 1))
            sr_context_concat(ref, sr(cg(sr_context_get_ctm(ref)).inverted()))
            sr_context_fill_rect(ref, SrRect(origin: SrPoint(), size: SrSize(width: Double(width), height: Double(height))))
            sr_context_restore(ref)
            cover = sheet(); fillSheet(nil)
        }
        let place = CGAffineTransform(rect.width, 0, 0, -rect.height, rect.minX, rect.maxY).concatenating(cg(sr_context_get_ctm(ref)))
        deep.draw(image, place, alpha: Float(paint.alpha), copies: paint.blend == .copy, smooth: quality != .none && image.shouldInterpolate, cover: cover)
        return true
    }
    func draw(_ body: () -> Void) {
        if let deep { if layers == 0 { drawDeep(deep, body) } else { body() }; return }
        readSharedPixels()
        body()
        if isShared && layers == 0 { writePixels() }
    }
    public var data: UnsafeMutableRawPointer? {
        if isDirect { sr_context_shares_pixels(ref); return pixels }
        if !isShared || _simDrawnElsewhere { isShared = true; _simDrawnElsewhere = false; writePixels() }
        return pixels
    }
    public func makeImage() -> CGImage? {
        if let deep, let colorSpace {
            return CGImage(DeepPixels(layout: deep.layout, width: width, height: height, bytesPerRow: bytesPerRow, data: Data(bytes: pixels, count: bytesPerRow * height)), space: colorSpace)
        }
        readSharedPixels()
        guard let copy = sr_context_copy_image(ref) else { return nil }
        guard format.isOpaque, !isDirect else { return CGImage(taking: copy, format: format, space: colorSpace, bytesPerRow: bytesPerRow) }
        defer { release(copy) }
        var rgba = readRGBA(copy)
        for i in stride(from: 3, to: rgba.count, by: 4) { rgba[i] = 255 }
        return CoreGraphics.makeImage(rgba, width, height).map { CGImage(taking: $0, format: format, space: colorSpace, bytesPerRow: bytesPerRow) }
    }
    public func flush() {}
    public func synchronize() {}

    // MARK: State

    public func saveGState() { sr_context_save(ref); saved.append((quality, text, paint)) }
    public func restoreGState() {
        guard let last = saved.popLast() else { return }
        (quality, text, paint) = last
        sr_context_restore(ref)
    }
    private var saved: [(CGInterpolationQuality, TextState, Paint)] = []
    private var paint = Paint()
    var alphaNow: CGFloat { paint.alpha }
    var text = TextState()
    /// Not part of what saveGState() saves.
    public var textMatrix = CGAffineTransform.identity
    private var quality = CGInterpolationQuality.default
    public var interpolationQuality: CGInterpolationQuality {
        get { quality }
        set {
            quality = newValue
            sr_context_set_image_filter(ref, newValue == .none ? SR_FILTER_NONE : newValue == .high ? SR_FILTER_HIGH : SR_FILTER_LINEAR)
        }
    }
    public var ctm: CGAffineTransform { cg(sr_context_get_ctm(ref)).concatenating(flip) }  // the flip is its own inverse
    public var userSpaceToDeviceSpaceTransform: CGAffineTransform { ctm }
    public func translateBy(x: CGFloat, y: CGFloat) { sr_context_translate(ref, Double(x), Double(y)) }
    public func scaleBy(x: CGFloat, y: CGFloat) { sr_context_scale(ref, Double(x), Double(y)) }
    public func rotate(by angle: CGFloat) { sr_context_rotate(ref, Double(angle)) }
    public func concatenate(_ t: CGAffineTransform) { sr_context_concat(ref, sr(t)) }
    public func convertToDeviceSpace(_ p: CGPoint) -> CGPoint { p.applying(ctm) }
    public func convertToUserSpace(_ p: CGPoint) -> CGPoint { p.applying(ctm.inverted()) }
    public func convertToDeviceSpace(_ r: CGRect) -> CGRect { r.applying(ctm) }
    public func convertToUserSpace(_ r: CGRect) -> CGRect { r.applying(ctm.inverted()) }

    private func color(_ c: CGColor) -> SrColor { let v = c.srgb; return SrColor(r: v[0], g: v[1], b: v[2], a: v[3]) }
    public func setFillColor(_ c: CGColor) {
        if let pattern = c.pattern { c.withComponents { paint.fill = PatternPaint(pattern, $0, c.colorSpace) }; return }
        paint.fill = nil; paint.fillColor = c; paint.fillSpace = c.colorSpace
        sr_context_set_fill_color(ref, color(c))
    }
    public func setStrokeColor(_ c: CGColor) {
        if let pattern = c.pattern { c.withComponents { paint.stroke = PatternPaint(pattern, $0, c.colorSpace) }; return }
        paint.stroke = nil; paint.strokeSpace = c.colorSpace
        sr_context_set_stroke_color(ref, color(c))
    }
    public func setFillColorSpace(_ space: CGColorSpace) { paint.fillSpace = space }
    public func setStrokeColorSpace(_ space: CGColorSpace) { paint.strokeSpace = space }
    /// In the color space that was set last
    public func setFillColor(_ components: UnsafePointer<CGFloat>) { CGColor(colorSpace: paint.fillSpace ?? CGColorSpaceCreateDeviceGray(), components: components).map(setFillColor) }
    public func setStrokeColor(_ components: UnsafePointer<CGFloat>) { CGColor(colorSpace: paint.strokeSpace ?? CGColorSpaceCreateDeviceGray(), components: components).map(setStrokeColor) }
    public func setFillPattern(_ pattern: CGPattern, colorComponents: UnsafePointer<CGFloat>) { paint.fill = PatternPaint(pattern, colorComponents, paint.fillSpace) }
    public func setStrokePattern(_ pattern: CGPattern, colorComponents: UnsafePointer<CGFloat>) { paint.stroke = PatternPaint(pattern, colorComponents, paint.strokeSpace) }
    public func setPatternPhase(_ phase: CGSize) { paint.phase = phase }
    public func setFillColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { setFillColor(CGColor(red: red, green: green, blue: blue, alpha: alpha)) }
    public func setStrokeColor(red: CGFloat, green: CGFloat, blue: CGFloat, alpha: CGFloat) { setStrokeColor(CGColor(red: red, green: green, blue: blue, alpha: alpha)) }
    public func setFillColor(gray: CGFloat, alpha: CGFloat) { setFillColor(CGColor(gray: gray, alpha: alpha)) }
    public func setStrokeColor(gray: CGFloat, alpha: CGFloat) { setStrokeColor(CGColor(gray: gray, alpha: alpha)) }
    public func setLineWidth(_ width: CGFloat) { sr_context_set_line_width(ref, Double(width)) }
    public func setLineCap(_ cap: CGLineCap) { sr_context_set_line_cap(ref, SrLineCap(UInt32(cap.rawValue))) }
    public func setLineJoin(_ join: CGLineJoin) { sr_context_set_line_join(ref, SrLineJoin(UInt32(join.rawValue))) }
    public func setMiterLimit(_ limit: CGFloat) { sr_context_set_miter_limit(ref, Double(limit)) }
    public func setLineDash(phase: CGFloat, lengths: [CGFloat]) { sr_context_set_line_dash(ref, Double(phase), lengths.map(Double.init), Int32(lengths.count)) }
    public func setAlpha(_ alpha: CGFloat) { paint.alpha = min(max(alpha, 0), 1); sr_context_set_alpha(ref, Double(alpha)) }
    public func setBlendMode(_ mode: CGBlendMode) { paint.blend = mode; sr_context_set_blend_mode(ref, SrBlendMode(UInt32(mode.rawValue))) }
    public func setShouldAntialias(_ on: Bool) { sr_context_set_antialias(ref, on) }
    public func setAllowsAntialiasing(_ on: Bool) { if !on { sr_context_set_antialias(ref, false) } }
    /// The offset is in base space, where y points up, and down in the contexts of UIKit.
    public func setShadow(offset: CGSize, blur: CGFloat, color shadow: CGColor?) {
        paint.hasShadow = shadow != nil
        sr_context_set_shadow(ref, SrSize(width: Double(offset.width), height: Double(_simOwner == nil ? -offset.height : offset.height)), Double(blur), shadow.map(color) ?? SrColor())
    }
    public func setShadow(offset: CGSize, blur: CGFloat) { setShadow(offset: offset, blur: blur, color: CGColor(gray: 0, alpha: 1.0 / 3)) }

    // MARK: Path

    /// The current path in the user space of this moment.
    public var path: CGPath? {
        var inverse = ctm.inverted()
        return builder.isEmpty ? nil : builder.copy(using: &inverse)
    }
    public var isPathEmpty: Bool { builder.isEmpty }
    public var currentPointOfPath: CGPoint { builder.currentPoint.applying(ctm.inverted()) }
    public var boundingBoxOfPath: CGRect { path?.boundingBox ?? .null }
    public func pathContains(_ point: CGPoint, mode: CGPathDrawingMode) -> Bool {
        path?.contains(point, using: mode == .eoFill || mode == .eoFillStroke ? .evenOdd : .winding) ?? false
    }
    /// Turns the path into the outline that stroking it would fill.
    public func replacePathWithStrokedPath() {
        guard let path, let outline = sr_context_copy_stroke_outline(ref, path.ref) else { return }
        beginPath(); addPath(CGPath(taking: outline))
    }
    public func beginPath() { builder = CGMutablePath() }
    public func closePath() { builder.closeSubpath() }
    public func move(to p: CGPoint) { builder.move(to: p, transform: ctm) }
    public func addLine(to p: CGPoint) { builder.addLine(to: p, transform: ctm) }
    public func addLines(between points: [CGPoint]) { builder.addLines(between: points, transform: ctm) }
    public func addQuadCurve(to end: CGPoint, control: CGPoint) { builder.addQuadCurve(to: end, control: control, transform: ctm) }
    public func addCurve(to end: CGPoint, control1: CGPoint, control2: CGPoint) { builder.addCurve(to: end, control1: control1, control2: control2, transform: ctm) }
    public func addArc(center: CGPoint, radius: CGFloat, startAngle: CGFloat, endAngle: CGFloat, clockwise: Bool) {
        builder.addArc(center: center, radius: radius, startAngle: startAngle, endAngle: endAngle, clockwise: clockwise, transform: ctm)
    }
    public func addArc(tangent1End: CGPoint, tangent2End: CGPoint, radius: CGFloat) {
        builder.addArc(tangent1End: tangent1End, tangent2End: tangent2End, radius: radius, transform: ctm)
    }
    public func addRect(_ rect: CGRect) { builder.addRect(rect, transform: ctm) }
    public func addRects(_ rects: [CGRect]) { builder.addRects(rects, transform: ctm) }
    public func addEllipse(in rect: CGRect) { builder.addEllipse(in: rect, transform: ctm) }
    public func addPath(_ path: CGPath) { builder.addPath(path, transform: ctm) }

    // MARK: Clip

    public func clip(using rule: CGPathFillRule = .winding) {
        paint.isClipped = true; if let path { sr_context_clip_path(ref, path.ref, rule == .evenOdd) }
        beginPath()
    }
    public func clip(to rect: CGRect) { paint.isClipped = true; sr_context_clip_rect(ref, sr(rect)); beginPath() }
    /// An ordinary image lets through what is bright. An image mask lets through what is black.
    public func clip(to rect: CGRect, mask: CGImage) {
        paint.isClipped = true
        mask.withAlphaOnly { sr_context_clip_image(ref, $0, sr(rect.standardized), true) }
        beginPath()
    }
    public func clip(to rects: [CGRect]) { beginPath(); addRects(rects); clip() }
    public var boundingBoxOfClipPath: CGRect { cg(sr_context_get_clip_bounds(ref)) }

    // MARK: Drawing

    public func drawPath(using mode: CGPathDrawingMode) {
        if let path {
            let flags: [UInt32] = [1, 1 | 2, 4, 1 | 4, 1 | 2 | 4]  // SR_DRAW_FILL, SR_DRAW_EVEN_ODD, SR_DRAW_STROKE
            draw { draw(path, flags[Int(mode.rawValue)]) }
        }
        beginPath()
    }
    private func draw(_ path: CGPath, _ flags: UInt32) {
        defer { withExtendedLifetime(path) {} }
        guard paint.fill != nil && flags & 1 != 0 || paint.stroke != nil && flags & 4 != 0 else { return sr_context_draw_path(ref, path.ref, flags) }
        if flags & 1 != 0 {
            if let fill = paint.fill { fill.fill(self, path.ref, evenOdd: flags & 2 != 0, phase: paint.phase) } else { sr_context_draw_path(ref, path.ref, flags & 3) }
        }
        if flags & 4 != 0 {
            if let stroke = paint.stroke {
                guard let outline = sr_context_copy_stroke_outline(ref, path.ref) else { return }
                stroke.fill(self, outline, evenOdd: false, phase: paint.phase)
                release(outline)
            } else { sr_context_draw_path(ref, path.ref, 4) }
        }
    }
    public func fillPath(using rule: CGPathFillRule = .winding) { drawPath(using: rule == .evenOdd ? .eoFill : .fill) }
    public func strokePath() { drawPath(using: .stroke) }
    public func fill(_ rect: CGRect) { fill([rect]) }
    public func fill(_ rects: [CGRect]) { draw { for r in rects { if paint.fill == nil { sr_context_fill_rect(ref, sr(r)) } else { draw(CGPath(rect: r, transform: nil), 1) } } } }
    public func stroke(_ rect: CGRect) { draw { if paint.stroke == nil { sr_context_stroke_rect(ref, sr(rect)) } else { draw(CGPath(rect: rect, transform: nil), 4) } } }
    public func stroke(_ rect: CGRect, width: CGFloat) {
        saveGState(); setLineWidth(width); stroke(rect); restoreGState()
    }
    public func clear(_ rect: CGRect) {
        if let deep, layers == 0 { drawDeep(deep, clears: true) { sr_context_clear_rect(ref, sr(rect)) }; return }
        draw { sr_context_clear_rect(ref, sr(rect)) }
    }
    public func fillEllipse(in rect: CGRect) { beginPath(); addEllipse(in: rect); fillPath() }
    public func strokeEllipse(in rect: CGRect) { beginPath(); addEllipse(in: rect); strokePath() }
    public func strokeLineSegments(between points: [CGPoint]) {
        beginPath()
        for i in stride(from: 0, to: points.count - 1, by: 2) { move(to: points[i]); addLine(to: points[i + 1]) }
        strokePath()
    }
    /// The image is upright when y points up, which is why it is turned over again for the renderer.
    public func draw(_ image: CGImage, in rect: CGRect, byTiling: Bool = false) {
        let rect = rect.standardized
        if !byTiling, drawDeep(image, rect) { return }
        draw {
            sr_context_save(ref)
            let clip = boundingBoxOfClipPath
            sr_context_translate(ref, Double(rect.minX), Double(rect.maxY))
            sr_context_scale(ref, 1, -1)
            let size = SrSize(width: Double(rect.width), height: Double(rect.height))
            if byTiling, rect.width > 0, rect.height > 0, !clip.isNull {
                let columns = Int(((clip.minX - rect.minX) / rect.width).rounded(.down))...Int(((clip.maxX - rect.minX) / rect.width).rounded(.up))
                let rows = Int(((clip.minY - rect.minY) / rect.height).rounded(.down))...Int(((clip.maxY - rect.minY) / rect.height).rounded(.up))
                for row in rows { for column in columns {
                    put(image, SrRect(origin: SrPoint(x: Double(column) * size.width, y: -Double(row) * size.height), size: size))
                } }
            } else {
                put(image, SrRect(origin: SrPoint(), size: size))
            }
            sr_context_restore(ref)
        }
    }
    /// An image mask is painted in the fill color.
    private func put(_ image: CGImage, _ rect: SrRect) {
        if image.isMask { sr_context_draw_image_tinted(ref, image.ref, rect, color(paint.fillColor)) } else { sr_context_draw_image(ref, image.ref, rect) }
    }
    private func draw(_ gradient: CGGradient, _ type: SrGradientType, _ p0: CGPoint, _ r0: CGFloat, _ p1: CGPoint, _ r1: CGFloat, _ options: CGGradientDrawingOptions) {
        let colors = gradient.colors.map { SrColor(r: $0[0], g: $0[1], b: $0[2], a: $0[3]) }
        draw { sr_context_draw_gradient(ref, type, colors, gradient.locations, Int32(colors.count), sr(p0), Double(r0), sr(p1), Double(r1), options.rawValue) }
    }
    public func drawLinearGradient(_ gradient: CGGradient, start: CGPoint, end: CGPoint, options: CGGradientDrawingOptions) {
        draw(gradient, SR_GRADIENT_LINEAR, start, 0, end, 0, options)
    }
    public func drawRadialGradient(_ gradient: CGGradient, startCenter: CGPoint, startRadius: CGFloat, endCenter: CGPoint, endRadius: CGFloat, options: CGGradientDrawingOptions) {
        draw(gradient, SR_GRADIENT_RADIAL, startCenter, startRadius, endCenter, endRadius, options)
    }
    /// Colors around a point, from an angle on and all the way round
    fileprivate func drawConic(_ gradient: CGGradient, _ center: CGPoint, _ angle: CGFloat) { draw(gradient, SR_GRADIENT_CONIC, center, angle, center, 0, []) }
    private var layers = 0
    private var beforeLayer: [UInt8]?
    /// The memory of a context with more than 8 bits for each component. The renderer then draws on an empty sheet, which is laid over it.
    private var deep: DeepCanvas?
    public func beginTransparencyLayer(auxiliaryInfo: CFDictionary?) {
        readSharedPixels()
        if let deep, layers == 0, paint.blend != .normal, let image = CoreGraphics.makeImage(deep.shown(), width, height) { fillSheet(image); release(image); beforeLayer = sheet() }
        saveGState(); sr_context_begin_layer(ref); layers += 1
    }
    public func beginTransparencyLayer(in rect: CGRect, auxiliaryInfo: CFDictionary?) { beginTransparencyLayer(auxiliaryInfo: auxiliaryInfo); clip(to: rect) }
    public func endTransparencyLayer() {
        guard layers > 0 else { return }
        layers -= 1
        sr_context_end_layer(ref); restoreGState()
        if isShared && layers == 0 { writePixels() }
        if let deep, layers == 0 {
            if let before = beforeLayer { deep.take(sheet(), was: before) } else { deep.lay(over: sheet()) }
            beforeLayer = nil; fillSheet(nil)
        }
    }
}

public func CGContextDrawConicGradient(_ context: CGContext, _ gradient: CGGradient?, _ center: CGPoint, _ angle: CGFloat) { if let gradient { context.drawConic(gradient, center, angle) } }

extension CGContext: CustomStringConvertible {
    public var description: String { "<CGContext 0x\(String(UInt(bitPattern: Unmanaged.passUnretained(self).toOpaque()), radix: 16))> (\(width > 0 ? "kCGContextTypeBitmap" : "kCGContextTypeUnknown"))" }
}
