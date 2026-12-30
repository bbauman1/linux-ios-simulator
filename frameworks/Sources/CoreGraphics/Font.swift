import Foundation
@_implementationOnly import SimRender

public typealias CGGlyph = UInt16
public typealias CGFontIndex = UInt16
public enum CGTextDrawingMode: Int32, Sendable { case fill, stroke, fillStroke, invisible, fillClip, strokeClip, fillStrokeClip, clip }

/// What a TrueType or OpenType file says about itself. For a collection, its first font.
public struct _SimFontFile: Sendable {
    public let data: Data
    public private(set) var postScriptName = ""
    public private(set) var unitsPerEm = 1000, glyphCount = 0
    private var tables: [UInt32: Range<Int>] = [:]

    public init?(_ source: Data) {
        data = Data(source)
        guard var at = number(0, 4) else { return nil }
        var start = 0
        if at == 0x74746366 { guard let first = number(12, 4), let kind = number(first, 4) else { return nil }; start = first; at = kind }  // "ttcf"
        guard [0x00010000, 0x4F54544F, 0x74727565].contains(at), let count = number(start + 4, 2) else { return nil }  // TrueType, "OTTO", "true"
        for i in 0..<count {
            guard let tag = number(start + 12 + i * 16, 4), let from = number(start + 20 + i * 16, 4), let size = number(start + 24 + i * 16, 4) else { return nil }
            if from + size <= data.count { tables[UInt32(tag)] = from..<from + size }
        }
        guard let head = tables[0x68656164]?.lowerBound, let maxp = tables[0x6D617870]?.lowerBound, let name = tables[0x6E616D65]?.lowerBound,
              let units = number(head + 18, 2), let glyphs = number(maxp + 4, 2), let names = number(name + 2, 2), let text = number(name + 4, 2) else { return nil }
        unitsPerEm = units; glyphCount = glyphs
        for i in 0..<names {
            let record = name + 6 + i * 12
            guard number(record + 6, 2) == 6, let platform = number(record, 2), let size = number(record + 8, 2), let offset = number(record + 10, 2),
                  name + text + offset + size <= data.count else { continue }
            let bytes = data[(name + text + offset)..<(name + text + offset + size)]
            postScriptName = String(decoding: platform == 1 ? Array(bytes) : bytes.filter { $0 != 0 }, as: UTF8.self)  // always ASCII
            if platform == 3 { break }
        }
        if postScriptName.isEmpty { return nil }
    }
    private func number(_ at: Int, _ bytes: Int) -> Int? {
        guard at >= 0, at + bytes <= data.count else { return nil }
        return data[at..<at + bytes].reduce(0) { $0 << 8 | Int($1) }
    }
    public func table(_ tag: UInt32) -> Data? { tables[tag].map { Data(data[$0]) } }
    public var tableTags: [UInt32] { tables.keys.sorted() }
}

/// The fonts that the app brought along, by PostScript name.
public final class _SimFonts: @unchecked Sendable {
    public static let shared = _SimFonts()
    private let lock = NSLock()
    private var files: [String: _SimFontFile] = [:]
    public func file(_ postScriptName: String) -> _SimFontFile? { lock.withLock { files[postScriptName] } }
    /// Gives the font to the renderer, which keeps it. The first font with a name wins.
    public func add(_ file: _SimFontFile) -> Bool {
        lock.withLock {
            if files[file.postScriptName] != nil { return true }
            guard file.data.withUnsafeBytes({ sr_fonts_register_data($0.baseAddress, $0.count) }) > 0 else { return false }
            files[file.postScriptName] = file
            return true
        }
    }
}

public final class CGFont: Hashable, @unchecked Sendable {
    let ref: OpaquePointer  // as large as the units of its design
    private let name: String
    private let file: _SimFontFile?

    /// Unlike on iOS, the font can also be found by its name from then on.
    public init?(_ provider: CGDataProvider) {
        guard let data = provider.data, let file = _SimFontFile(data as Data), _SimFonts.shared.add(file),
              let ref = sr_font_create_postscript(file.postScriptName, Double(file.unitsPerEm)) else { return nil }
        self.ref = ref; self.file = file; name = file.postScriptName
    }
    public init?(_ name: CFString) {
        let file = _SimFonts.shared.file(name as String)
        guard let ref = sr_font_create_postscript(name as String, Double(file?.unitsPerEm ?? 1000)) else { return nil }
        self.ref = ref; self.file = file; self.name = name as String
    }
    deinit { release(ref) }
    public static func == (a: CGFont, b: CGFont) -> Bool { a.name == b.name }
    public func hash(into hasher: inout Hasher) { hasher.combine(name) }

    public var postScriptName: CFString? { name as NSString }
    public var fullName: CFString? {
        let length = sr_font_family_name(ref, nil, 0)
        var bytes = [CChar](repeating: 0, count: length + 1)
        _ = sr_font_family_name(ref, &bytes, bytes.count)
        let family = String(decoding: bytes.prefix(length).map { UInt8(bitPattern: $0) }, as: UTF8.self)
        let style = name.split(separator: "-").dropFirst().last.map(String.init) ?? "Regular"
        return (style == "Regular" ? family : "\(family) \(style)") as NSString
    }
    /// 1000 for the fonts of the system.
    public var unitsPerEm: Int32 { Int32(file?.unitsPerEm ?? 1000) }
    /// 0 for the fonts of the system.
    public var numberOfGlyphs: Int { file?.glyphCount ?? 0 }
    public var ascent: Int32 { Int32(sr_font_metrics(ref).ascent.rounded()) }
    public var descent: Int32 { -Int32(sr_font_metrics(ref).descent.rounded()) }
    public var leading: Int32 { Int32(sr_font_metrics(ref).leading.rounded()) }
    public var capHeight: Int32 { Int32(sr_font_metrics(ref).cap_height.rounded()) }
    public var xHeight: Int32 { Int32(sr_font_metrics(ref).x_height.rounded()) }
    public func getGlyphAdvances(glyphs: UnsafePointer<CGGlyph>, count: Int, advances: UnsafeMutablePointer<Int32>) -> Bool {
        var all = [Double](repeating: 0, count: count)
        sr_font_advances(ref, glyphs, &all, Int32(count))
        for i in 0..<count { advances[i] = Int32(all[i].rounded()) }
        return true
    }
    func glyph(for letter: UInt16) -> CGGlyph { var letter = letter, glyph: CGGlyph = 0; _ = sr_font_glyphs(ref, &letter, &glyph, 1); return glyph }
    public func table(for tag: UInt32) -> CFData? { file?.table(tag).map { $0 as NSData } }
}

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
