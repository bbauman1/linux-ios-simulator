import Foundation
@_implementationOnly import SimRender

public enum CGPatternTiling: Int32, Sendable { case noDistortion, constantSpacingMinimalDistortion, constantSpacing }
/// Plain Swift functions here: without Objective-C, a CGContext can't be passed to a C function.
public typealias CGPatternDrawPatternCallback = (UnsafeMutableRawPointer?, CGContext) -> Void
public typealias CGPatternReleaseInfoCallback = (UnsafeMutableRawPointer?) -> Void
public struct CGPatternCallbacks {
    public var version: UInt32, drawPattern: CGPatternDrawPatternCallback?, releaseInfo: CGPatternReleaseInfoCallback?
    public init(version: UInt32, drawPattern: CGPatternDrawPatternCallback?, releaseInfo: CGPatternReleaseInfoCallback?) {
        self.version = version; self.drawPattern = drawPattern; self.releaseInfo = releaseInfo
    }
}

/// A cell that is drawn over and over. The spacing is always exact, whatever the tiling asks for.
public final class CGPattern: Hashable, @unchecked Sendable {
    private let info: UnsafeMutableRawPointer?, callbacks: CGPatternCallbacks
    let bounds: CGRect, matrix: CGAffineTransform, xStep, yStep: CGFloat, isColored: Bool

    public init?(info: UnsafeMutableRawPointer?, bounds: CGRect, matrix: CGAffineTransform, xStep: CGFloat, yStep: CGFloat, tiling: CGPatternTiling, isColored: Bool, callbacks: UnsafePointer<CGPatternCallbacks>) {
        self.info = info; self.bounds = bounds.standardized; self.matrix = matrix; self.isColored = isColored; self.callbacks = callbacks.pointee
        self.xStep = abs(xStep) > 0 ? abs(xStep) : bounds.width; self.yStep = abs(yStep) > 0 ? abs(yStep) : bounds.height
        guard self.xStep > 0, self.yStep > 0, bounds.width > 0, bounds.height > 0 else { return nil }
    }
    deinit { callbacks.releaseInfo?(info) }
    public static func == (a: CGPattern, b: CGPattern) -> Bool { a === b }
    public func hash(into hasher: inout Hasher) { hasher.combine(ObjectIdentifier(self)) }

    /// Records one cell. `color` is for patterns without colors of their own.
    fileprivate func record(_ color: CGColor?) -> OpaquePointer? {
        guard let recorder = sr_context_create_recording_rect(sr(bounds)) else { return nil }
        defer { release(recorder) }
        let context = CGContext(live: recorder, owner: nil)
        context.clip(to: bounds)
        if let color { context.setFillColor(color); context.setStrokeColor(color) }
        callbacks.drawPattern?(info, context)
        return sr_context_finish_recording(recorder)
    }
}

/// A pattern that is set as the fill or stroke, with the alpha and color it was set with.
struct PatternPaint {
    let pattern: CGPattern, color: CGColor?, alpha: CGFloat

    init(_ pattern: CGPattern, _ components: UnsafePointer<CGFloat>, _ space: CGColorSpace?) {
        self.pattern = pattern
        let base = pattern.isColored ? nil : space?.baseColorSpace ?? CGColorSpaceCreateDeviceGray()
        color = base.flatMap { CGColor(colorSpace: $0, components: components) }
        alpha = pattern.isColored ? components[0] : 1
    }
    /// Covers the inside of `area`, which is in the context's user space.
    func fill(_ context: CGContext, _ area: OpaquePointer, evenOdd: Bool, phase: CGSize) {
        guard let cell = pattern.record(color) else { return }
        defer { release(cell) }
        let ref = context.ref
        sr_context_save(ref)
        defer { sr_context_restore(ref) }
        if alpha < 1 { sr_context_set_alpha(ref, Double(context.alphaNow * alpha)) }
        sr_context_begin_layer(ref)
        defer { sr_context_end_layer(ref) }
        sr_context_clip_path(ref, area, evenOdd)
        // Patterns are fixed to the context's first coordinate system, not to the current one.
        sr_context_concat(ref, sr(context.ctm.inverted()))
        sr_context_translate(ref, Double(phase.width), Double(phase.height))
        sr_context_concat(ref, sr(pattern.matrix))
        let clip = cg(sr_context_get_clip_bounds(ref)), b = pattern.bounds
        guard !clip.isEmpty, clip.width.isFinite, clip.height.isFinite else { return }
        let columns = Int(((clip.minX - b.maxX) / pattern.xStep).rounded(.down))...Int(((clip.maxX - b.minX) / pattern.xStep).rounded(.up))
        let rows = Int(((clip.minY - b.maxY) / pattern.yStep).rounded(.down))...Int(((clip.maxY - b.minY) / pattern.yStep).rounded(.up))
        guard columns.count * rows.count <= 1_000_000 else { return }
        for row in rows { for column in columns {
            sr_context_save(ref)
            sr_context_translate(ref, Double(CGFloat(column) * pattern.xStep), Double(CGFloat(row) * pattern.yStep))
            sr_context_draw_picture(ref, cell)
            sr_context_restore(ref)
        } }
    }
}

/// Where a PDF is written to. Writing PDFs doesn't work yet, so making a context for one gives nil.
public final class CGDataConsumer {
    public init?(data: CFMutableData) {}
    public init?(url: CFURL) {}
}
extension CGContext {
    public convenience init?(consumer: CGDataConsumer, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) { return nil }
    public convenience init?(_ url: CFURL, mediaBox: UnsafePointer<CGRect>?, _ auxiliaryInfo: CFDictionary?) { return nil }
    public func beginPage(mediaBox: UnsafePointer<CGRect>?) {}
    public func endPage() {}
    public func beginPDFPage(_ pageInfo: CFDictionary?) {}
    public func endPDFPage() {}
    public func closePDF() {}
}
