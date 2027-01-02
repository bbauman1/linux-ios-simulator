import CoreFoundation
import CoreGraphics
import Foundation
@_implementationOnly import SimRender

// MARK: Run delegates: boxes in the text

public let kCTRunDelegateVersion1 = 1, kCTRunDelegateCurrentVersion = 1
/// On iOS these are C functions. CGFloat has no C counterpart on Linux, so here they are Swift functions; a closure that captures nothing fits both.
public struct CTRunDelegateCallbacks {
    public var version: CFIndex
    public var dealloc: (UnsafeMutableRawPointer) -> Void
    public var getAscent, getDescent, getWidth: (UnsafeMutableRawPointer) -> CGFloat
    public init(version: CFIndex, dealloc: @escaping (UnsafeMutableRawPointer) -> Void, getAscent: @escaping (UnsafeMutableRawPointer) -> CGFloat,
                getDescent: @escaping (UnsafeMutableRawPointer) -> CGFloat, getWidth: @escaping (UnsafeMutableRawPointer) -> CGFloat) {
        self.version = version; self.dealloc = dealloc; self.getAscent = getAscent; self.getDescent = getDescent; self.getWidth = getWidth
    }
}
public final class CTRunDelegate: NSObject, _CFTyped {
    public static var _cfTypeID: CFTypeID { 1005 }
    let calls: CTRunDelegateCallbacks, context: UnsafeMutableRawPointer?
    // iOS hands a missing context on as a null pointer, which Swift's callbacks can't take.
    fileprivate var pointer: UnsafeMutableRawPointer { context ?? UnsafeMutableRawPointer(bitPattern: 1)! }
    init(_ calls: CTRunDelegateCallbacks, _ context: UnsafeMutableRawPointer?) { self.calls = calls; self.context = context }
    deinit { calls.dealloc(pointer) }
}
public func CTRunDelegateGetTypeID() -> CFTypeID { CTRunDelegate._cfTypeID }
public func CTRunDelegateCreate(_ callbacks: UnsafePointer<CTRunDelegateCallbacks>, _ context: UnsafeMutableRawPointer?) -> CTRunDelegate? { CTRunDelegate(callbacks.pointee, context) }
public func CTRunDelegateGetRefCon(_ delegate: CTRunDelegate) -> UnsafeMutableRawPointer { delegate.pointer }

// MARK: Text

func isNewline(_ c: UInt16) -> Bool { [0x0A, 0x0B, 0x0C, 0x0D, 0x85, 0x2028, 0x2029].contains(c) }
func isSpace(_ c: UInt16) -> Bool { c == 0x20 || c == 9 || c == 0x1680 || (0x2000...0x200B).contains(c) && c != 0x2007 || c == 0x205F || c == 0x3000 || isNewline(c) }

/// A copy of the text that lines are made from.
final class Source {
    let string: NSAttributedString, units: [UInt16]
    init(_ string: NSAttributedString) { self.string = NSAttributedString(attributedString: string); units = Array(string.string.utf16) }
    func attributes(at index: Int) -> (values: [NSAttributedString.Key: Any], end: Int) {
        var range = NSRange()
        let values = string.attributes(at: index, effectiveRange: &range)
        return (values, range.location + range.length)
    }
    func breaks(_ range: Range<Int>) -> [UInt8] {
        var flags = [UInt8](repeating: 0, count: range.count)
        sr_text_break_flags(Array(units[range]), Int32(range.count), &flags)
        return flags + [Break.line | Break.character]
    }
}
enum Break { static let line: UInt8 = 1, character: UInt8 = 4 }

private func key(_ name: CFString) -> NSAttributedString.Key { NSAttributedString.Key(name as String) }
private enum Key {
    static let font = key(kCTFontAttributeName), color = key(kCTForegroundColorAttributeName), contextColor = key(kCTForegroundColorFromContextAttributeName), kern = key(kCTKernAttributeName)
    static let tracking = key(kCTTrackingAttributeName), paragraph = key(kCTParagraphStyleAttributeName), strokeWidth = key(kCTStrokeWidthAttributeName), strokeColor = key(kCTStrokeColorAttributeName)
    static let underline = key(kCTUnderlineStyleAttributeName), underlineColor = key(kCTUnderlineColorAttributeName), offset = key(kCTBaselineOffsetAttributeName)
    static let delegate = key(kCTRunDelegateAttributeName), background = key(kCTBackgroundColorAttributeName)
    // UIKit's names for colors, whose values are UIColors.
    static let uiColor = key("NSColor"), uiStroke = key("NSStrokeColor"), uiUnderline = key("NSUnderlineColor")
}
/// For the colors of UIKit.
public protocol _CGColorConvertible { var _cgColor: CGColor { get } }
private func color(_ value: Any?) -> SrColor? {
    #if SIM_OBJC_RUNTIME   // `as? CGColor` would take any object.
    guard let color = (value as? any _CGColorConvertible)?._cgColor ?? (value as AnyObject?).flatMap({ CFGetTypeID($0) == CGColor.typeID ? unsafeDowncast($0, to: CGColor.self) : nil }) else { return nil }
    #else
    guard let color = value as? CGColor ?? (value as? any _CGColorConvertible)?._cgColor else { return nil }
    #endif
    let c = color._simComponents
    return SrColor(r: c[0], g: c[1], b: c[2], a: c[3])
}
func paragraph(_ attributes: [NSAttributedString.Key: Any]) -> CTParagraphStyle { (attributes[Key.paragraph] as? any _CTParagraphStyleConvertible)?._ctParagraphStyle ?? .standard }

// MARK: Runs

public struct CTRunStatus: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let rightToLeft = Self(rawValue: 1), nonMonotonic = Self(rawValue: 2), hasNonIdentityMatrix = Self(rawValue: 4)
}
public final class CTRun: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1006 }
    let font: CTFont, attributes: [NSAttributedString.Key: Any], isRightToLeft: Bool
    var glyphs: ContiguousArray<CGGlyph> = [], positions: ContiguousArray<CGPoint> = [], advances: ContiguousArray<CGSize> = [], indices: ContiguousArray<CFIndex> = []
    var range = CFRange(), isToken = false  // a token was added by truncation, so it is not part of the line's text
    var ascent: CGFloat, descent: CGFloat, leading: CGFloat
    var ruby: [SmallLine] = []  // on the first run of the text that they belong to
    private(set) lazy var dictionary: NSDictionary = {
        var all: [String: Any] = [:]
        for (key, value) in attributes { all[key.rawValue] = value }
        return all as NSDictionary
    }()

    init(_ font: CTFont, _ attributes: [NSAttributedString.Key: Any], _ isRightToLeft: Bool) {
        self.font = font; self.attributes = attributes; self.isRightToLeft = isRightToLeft
        let m = font.metrics
        ascent = CGFloat(m.ascent); descent = CGFloat(m.descent); leading = CGFloat(m.leading)
    }
    func moved(_ dx: CGFloat, token: Bool) -> CTRun {
        let run = CTRun(font, attributes, isRightToLeft)
        run.glyphs = glyphs; run.advances = advances; run.indices = indices; run.range = range; run.isToken = isToken || token
        run.positions = ContiguousArray(positions.map { CGPoint(x: $0.x + dx, y: $0.y) })
        run.ascent = ascent; run.descent = descent; run.leading = leading; run.ruby = ruby
        return run
    }
    func width(_ part: Range<Int>? = nil) -> CGFloat { advances[part ?? 0..<advances.count].reduce(0) { $0 + $1.width } }
    /// A length of 0 means up to the end.
    func part(_ range: CFRange) -> Range<Int> { within(range, glyphs.count) }

    func box(_ part: Range<Int>) -> CGRect? {
        var all: CGRect?
        for small in ruby where part.contains(0) { if let box = small.line.box()?.offsetBy(dx: positions[0].x + small.at.x, dy: small.at.y) { all = all.map { $0.union(box) } ?? box } }
        for i in part { if let box = font.box(glyphs[i])?.offsetBy(dx: positions[i].x, dy: positions[i].y) { all = all.map { $0.union(box) } ?? box } }
        return all
    }
    func draw(_ part: Range<Int>, _ context: CGContext) {
        guard !part.isEmpty else { return }
        for small in ruby where part.contains(0) {
            let old = context.textMatrix
            context.textMatrix = old.translatedBy(x: positions[0].x + small.at.x, y: small.at.y)
            for run in small.line.runs { run.draw(0..<run.glyphs.count, context) }
            context.textMatrix = old
        }
        context._simDrawText { pointer in
            let c = OpaquePointer(pointer)
            if let back = color(attributes[Key.background]) {
                sr_context_save(c); sr_context_set_fill_color(c, back)
                sr_context_fill_rect(c, SrRect(origin: SrPoint(x: Double(positions[part.lowerBound].x), y: -Double(ascent)), size: SrSize(width: Double(width(part)), height: Double(ascent + descent))))
                sr_context_restore(c)
            }
            let own = (number(attributes[Key.contextColor]) ?? 0) == 0 && attributes[Key.contextColor] as? Bool != true
            let fill = color(attributes[Key.color]) ?? color(attributes[Key.uiColor]) ?? SrColor(r: 0, g: 0, b: 0, a: 1)
            if own { sr_context_set_fill_color(c, fill) }
            let outline = number(attributes[Key.strokeWidth]) ?? 0, mode = context._simTextMode  // percent of the size; below 0 fills too
            let hidden = mode == .invisible || mode == .clip, strokes = [.stroke, .fillStroke, .strokeClip, .fillStrokeClip].contains(mode)
            if !hidden, mode != .stroke, mode != .strokeClip, outline <= 0 { font.draw(ArraySlice(glyphs[part]), ArraySlice(positions[part]), c) }
            if !hidden, outline != 0 || strokes {
                if let stroke = color(attributes[Key.strokeColor]) ?? color(attributes[Key.uiStroke]) { sr_context_set_stroke_color(c, stroke) } else if own && outline != 0 { sr_context_set_stroke_color(c, fill) }
                if outline != 0 { sr_context_set_line_width(c, abs(outline) / 100 * Double(font.size)) }
                for i in part where glyphs[i] != kNoGlyph {
                    guard let shape = sr_font_copy_glyph_path(font.ref, glyphs[i]) else { continue }
                    let moved = sr_path_copy_transformed(shape, SrAffine(a: 1, b: 0, c: 0, d: 1, tx: Double(positions[i].x), ty: -Double(positions[i].y)))!
                    sr_context_draw_path(c, moved, 4)  // SR_DRAW_STROKE
                    letGo(moved); letGo(shape)
                }
            }
            let line = Int(number(attributes[Key.underline]) ?? 0) & 0xF
            if line != 0 {
                if let under = color(attributes[Key.underlineColor]) ?? color(attributes[Key.uiUnderline]) { sr_context_set_fill_color(c, under) }
                let m = font.metrics, thick = m.underline_thickness * (line == CTUnderlineStyle.thick.rawValue ? 2 : 1)
                for row in 0..<(line == CTUnderlineStyle.double.rawValue ? 2 : 1) {
                    sr_context_fill_rect(c, SrRect(origin: SrPoint(x: Double(positions[part.lowerBound].x), y: m.underline_position + Double(2 * row) * thick), size: SrSize(width: Double(width(part)), height: thick)))
                }
            }
        }
    }
}
public struct CTUnderlineStyle: OptionSet, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }
    public static let single = Self(rawValue: 1), thick = Self(rawValue: 2), double = Self(rawValue: 9)
}
public struct CTUnderlineStyleModifiers: OptionSet, Sendable {
    public let rawValue: Int32
    public init(rawValue: Int32) { self.rawValue = rawValue }
    public static let patternDot = Self(rawValue: 0x100), patternDash = Self(rawValue: 0x200), patternDashDot = Self(rawValue: 0x300), patternDashDotDot = Self(rawValue: 0x400)
}
func within(_ range: CFRange, _ count: Int) -> Range<Int> {
    let start = min(max(range.location, 0), count)
    return start..<(range.length > 0 ? min(start + range.length, count) : count)
}
private func copy<T>(_ all: ContiguousArray<T>, _ range: CFRange, _ out: UnsafeMutablePointer<T>) { for (i, x) in all[within(range, all.count)].enumerated() { out[i] = x } }
public func CTRunGetTypeID() -> CFTypeID { CTRun._cfTypeID }
public func CTRunGetGlyphCount(_ run: CTRun) -> CFIndex { run.glyphs.count }
public func CTRunGetAttributes(_ run: CTRun) -> CFDictionary { run.dictionary }
public func CTRunGetStatus(_ run: CTRun) -> CTRunStatus { run.isRightToLeft ? .rightToLeft : [] }
/// The pointers are valid as long as the run is alive. Characters without a glyph of their own, such as newlines and those with a run delegate, have glyph 0xFFFF.
public func CTRunGetGlyphsPtr(_ run: CTRun) -> UnsafePointer<CGGlyph>? { run.glyphs.withUnsafeBufferPointer { $0.baseAddress } }
public func CTRunGetPositionsPtr(_ run: CTRun) -> UnsafePointer<CGPoint>? { run.positions.withUnsafeBufferPointer { $0.baseAddress } }
public func CTRunGetAdvancesPtr(_ run: CTRun) -> UnsafePointer<CGSize>? { run.advances.withUnsafeBufferPointer { $0.baseAddress } }
public func CTRunGetStringIndicesPtr(_ run: CTRun) -> UnsafePointer<CFIndex>? { run.indices.withUnsafeBufferPointer { $0.baseAddress } }
public func CTRunGetGlyphs(_ run: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGGlyph>) { copy(run.glyphs, range, out) }
public func CTRunGetPositions(_ run: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGPoint>) { copy(run.positions, range, out) }
public func CTRunGetAdvances(_ run: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CGSize>) { copy(run.advances, range, out) }
public func CTRunGetStringIndices(_ run: CTRun, _ range: CFRange, _ out: UnsafeMutablePointer<CFIndex>) { copy(run.indices, range, out) }
public func CTRunGetStringRange(_ run: CTRun) -> CFRange { run.range }
public func CTRunGetTextMatrix(_ run: CTRun) -> CGAffineTransform { .identity }
@discardableResult public func CTRunGetTypographicBounds(_ run: CTRun, _ range: CFRange, _ ascent: UnsafeMutablePointer<CGFloat>?, _ descent: UnsafeMutablePointer<CGFloat>?, _ leading: UnsafeMutablePointer<CGFloat>?) -> Double {
    ascent?.pointee = run.ascent; descent?.pointee = run.descent; leading?.pointee = run.leading
    return Double(run.width(run.part(range)))
}
public func CTRunGetImageBounds(_ run: CTRun, _ context: CGContext?, _ range: CFRange) -> CGRect {
    let at = context?.textPosition ?? .zero
    return run.box(run.part(range))?.offsetBy(dx: at.x, dy: at.y) ?? .zero
}
public func CTRunDraw(_ run: CTRun, _ context: CGContext, _ range: CFRange) { run.draw(run.part(range), context) }

// MARK: Lines

public enum CTLineTruncationType: UInt32, Sendable { case start, end, middle }
public struct CTLineBoundsOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let excludeTypographicLeading = Self(rawValue: 1), excludeTypographicShifts = Self(rawValue: 2), useHangingPunctuation = Self(rawValue: 4)
    public static let useGlyphPathBounds = Self(rawValue: 8), useOpticalBounds = Self(rawValue: 16), includeLanguageExtents = Self(rawValue: 32)
}

private final class Collector {
    struct Style { var values: [NSAttributedString.Key: Any], font: CTFont, box: (up: CGFloat, down: CGFloat, wide: CGFloat)? }
    var styles: [Style] = [], owner: [Int] = [], runs: [CTRun] = [], offset = 0, last = -1
    var lastFont: OpaquePointer?
    func add(_ part: SrGlyphRun) {
        for i in 0..<Int(part.count) {
            let at = Int(part.indices[i])
            guard at < owner.count else { continue }  // the mark at the end
            let style = owner[at], own = styles[style].font
            let font = part.glyphs[i] == kNoGlyph ? own.ref : part.font!
            if runs.isEmpty || style != last || font != lastFont || runs[runs.count - 1].isRightToLeft != part.right_to_left {
                var values = styles[style].values
                let used = font == own.ref ? own : CTFont.fallback(font)
                values[Key.font] = used
                runs.append(CTRun(used, values, part.right_to_left)); last = style; lastFont = font
            }
            let run = runs[runs.count - 1]
            run.glyphs.append(part.glyphs[i]); run.positions.append(CGPoint(x: part.positions[i].x, y: -part.positions[i].y))
            run.advances.append(CGSize(width: part.advances[i], height: 0)); run.indices.append(offset + at)
        }
    }
}
/// The first letter decides.
private func startsRightToLeft(_ units: ArraySlice<UInt16>) -> Bool {
    for c in units {
        if c == 0x200F { return true }
        if c == 0x200E { return false }
        if let scalar = Unicode.Scalar(c), scalar.properties.isAlphabetic { return (0x590..<0x900).contains(c) || (0xFB1D..<0xFE00).contains(c) || (0xFE70..<0xFF00).contains(c) }
    }
    return false
}

public final class CTLine: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1007 }
    let source: Source?  // nil for lines put together from others
    let range: Range<Int>
    var runs: [CTRun] = []
    fileprivate(set) var width: CGFloat = 0, trailing: CGFloat = 0, ascent: CGFloat = 0, descent: CGFloat = 0, leading: CGFloat = 0
    let isRightToLeft: Bool

    fileprivate init(like line: CTLine, _ parts: [CTLine], token: Int?) {
        source = nil; range = line.range; isRightToLeft = line.isRightToLeft
        super.init()
        var x: CGFloat = 0
        for (i, part) in parts.enumerated() { runs += part.runs.map { $0.moved(x, token: i == token) }; x += part.width }
        measure()
    }
    fileprivate func measure() {
        width = runs.reduce(0) { $0 + $1.width() }
        ascent = runs.map(\.ascent).max() ?? 0; descent = runs.map(\.descent).max() ?? 0; leading = runs.map(\.leading).max() ?? 0
    }

    init(_ source: Source, _ range: Range<Int>) {
        self.source = source; self.range = range
        guard !range.isEmpty else { isRightToLeft = false; super.init(); return }
        let units = source.units, collector = Collector(), text = sr_text_create()!
        collector.offset = range.lowerBound
        var hasTabs = false, at = range.lowerBound
        while at < range.upperBound {
            let (values, styleEnd) = source.attributes(at: at), end = min(styleEnd, range.upperBound)
            let font = (values[Key.font] as? any _CTFontConvertible)?._ctFont ?? CTFont(taking: sr_font_create("Helvetica", 12, 400, false))
            let box = (values[Key.delegate] as? CTRunDelegate).map { (up: $0.calls.getAscent($0.pointer), down: $0.calls.getDescent($0.pointer), wide: $0.calls.getWidth($0.pointer)) }
            if at == range.lowerBound || !NSDictionary(dictionary: values).isEqual(to: collector.styles[collector.styles.count - 1].values) { collector.styles.append(.init(values: values, font: font, box: box)) }
            let style = collector.styles.count - 1
            var a = sr_text_attributes_default()
            a.font = collector.styles[style].font.ref
            a.kern = number(values[Key.kern]) ?? number(values[Key.tracking]) ?? 0
            a.baseline_offset = number(values[Key.offset]) ?? 0
            while at < end {
                if box != nil || isNewline(units[at]) || units[at] == 0xFFFC {  // takes its place in the line, without a glyph
                    sr_text_append_attachment(text, SrRect(origin: SrPoint(), size: SrSize(width: Double(box?.wide ?? 0), height: 0)), nil)
                    collector.owner.append(style); at += 1
                    continue
                }
                let stop = units[at..<end].firstIndex { isNewline($0) || $0 == 0xFFFC } ?? end
                hasTabs = hasTabs || units[at..<stop].contains(9)
                var utf8 = String(decoding: units[at..<stop], as: UTF16.self)
                utf8.withUTF8 { bytes in bytes.withMemoryRebound(to: CChar.self) { sr_text_append(text, $0.baseAddress, $0.count, &a) } }
                collector.owner += repeatElement(style, count: stop - at)
                at = stop
            }
        }
        // The renderer leaves out spaces at the end of a line. This mark, of no width, makes them not the end.
        sr_text_append_attachment(text, SrRect(), nil)
        let para = paragraph(collector.styles[0].values), direction = para.values.direction
        isRightToLeft = direction == .rightToLeft || direction == .natural && startsRightToLeft(units[range])
        super.init()
        var p = sr_paragraph_style_default()
        p.max_lines = 1; p.line_break = SR_BREAK_CLIP; p.align = SR_ALIGN_LEFT
        p.direction = direction == .natural ? SR_DIRECTION_NATURAL : direction == .rightToLeft ? SR_DIRECTION_RTL : SR_DIRECTION_LTR
        if hasTabs {
            var format = sr_paragraph_format_default()
            format.align = SR_ALIGN_LEFT; format.direction = p.direction; format.default_tab_interval = Double(para.values[.defaultTabInterval])
            let stops = para.values.tabStops.map { SrTabStop(location: $0.location, align: $0.alignment == .right ? SR_ALIGN_RIGHT : $0.alignment == .center ? SR_ALIGN_CENTER : SR_ALIGN_LEFT) }
            stops.withUnsafeBufferPointer {
                format.tabs = $0.baseAddress; format.tab_count = Int32($0.count)
                sr_text_set_paragraph_format(text, SrRange(location: 0, length: sr_text_length(text)), &format)
            }
        }
        let layout = sr_text_layout_create(text, &p)!
        letGo(text)
        sr_text_layout_visit_glyphs(layout, { user, run in Unmanaged<Collector>.fromOpaque(user!).takeUnretainedValue().add(run!.pointee) }, Unmanaged.passUnretained(collector).toOpaque())
        letGo(layout)
        runs = collector.runs

        // Each run's characters go up to where the next one, in reading order, begins.
        let starts = (runs.flatMap(\.indices) + [range.upperBound]).sorted()
        for run in runs {
            let low = run.indices.min()!, high = run.indices.max()!
            run.range = CFRange(location: low, length: starts[starts.partitioningIndex { $0 > high }] - low)
            if let box = collector.styles[collector.owner[low - range.lowerBound]].box { run.ascent = box.up; run.descent = box.down; run.leading = 0 }
        }
        addRuby()
        measure()
        let end = textEnd
        for run in runs { for (i, index) in run.indices.enumerated() where index >= end { trailing += run.advances[i].width } }
    }
    /// Where the spaces at the end begin.
    fileprivate var textEnd: Int { source.map { source in source.units[range].lastIndex { !isSpace($0) }.map { $0 + 1 } ?? range.lowerBound } ?? range.upperBound }

    /// Of each character; a group that shares glyphs has it all on its first.
    func widths() -> [CGFloat] {
        var all = [CGFloat](repeating: 0, count: range.count + 1)
        for run in runs where !run.isToken { for (i, index) in run.indices.enumerated() { all[index - range.lowerBound] += run.advances[i].width } }
        return all
    }

    /// The groups of characters that share glyphs, from left to right.
    struct Cluster { var start: Int, end = 0, left: CGFloat, right: CGFloat, isRightToLeft: Bool }
    func clusters() -> [Cluster] {
        var all: [Cluster] = [], x: CGFloat = 0
        for run in runs {
            let first = all.count
            for (i, index) in run.indices.enumerated() {
                let wide = run.advances[i].width
                defer { x += wide }
                if run.isToken { continue }
                if all.count > first, all[all.count - 1].start == index { all[all.count - 1].right += wide } else { all.append(Cluster(start: index, left: x, right: x + wide, isRightToLeft: run.isRightToLeft)) }
            }
            for i in first..<all.count {
                let next = run.isRightToLeft ? i - 1 : i + 1
                all[i].end = next >= first && next < all.count ? all[next].start : run.range.location + run.range.length
            }
        }
        return all
    }
    func box() -> CGRect? { runs.reduce(nil) { all, run in run.box(0..<run.glyphs.count).map { all?.union($0) ?? $0 } ?? all } }

    func truncated(_ width: CGFloat, _ type: CTLineTruncationType, _ token: CTLine?) -> CTLine? {
        guard let source, self.width - trailing > width + 1e-6 else { return self }
        let room = width - (token?.width ?? 0)
        if room < 0 { return nil }
        let widths = widths(), flags = source.breaks(range), count = range.count
        var head = 0, tail = count, used: CGFloat = 0, wait: CGFloat = 0
        // Whole characters, as long as they fit; for the middle, half of the room for each end.
        if type != .start {
            let most = type == .middle ? room / 2 : room
            for i in 0..<count { wait += widths[i]; if used + wait > most + 1e-6 { break }; if flags[i + 1] & Break.character != 0 { head = i + 1; used += wait; wait = 0 } }
        }
        if type != .end {
            wait = 0
            for i in (head..<count).reversed() { wait += widths[i]; if used + wait > room + 1e-6 { break }; if flags[i] & Break.character != 0 { tail = i; used += wait; wait = 0 } }
        }
        var parts: [CTLine] = [], tokenAt: Int?
        if head > 0 { parts.append(CTLine(source, range.lowerBound..<range.lowerBound + head)) }
        if let token { tokenAt = parts.count; parts.append(token) }
        if tail < count { parts.append(CTLine(source, range.lowerBound + tail..<range.upperBound)) }
        if isRightToLeft { parts.reverse(); tokenAt = tokenAt.map { parts.count - 1 - $0 } }
        return CTLine(like: self, parts, token: tokenAt)
    }
    func justified(_ factor: CGFloat, _ width: CGFloat) -> CTLine? {
        let extra = (width - (self.width - trailing)) * min(max(factor, 0), 1)
        guard let source, extra > 0 else { return self }
        let end = textEnd
        let gaps = runs.reduce(0) { $0 + $1.indices.reduce(0) { $0 + ($1 < end && isSpace(source.units[$1]) ? 1 : 0) } }
        if gaps == 0 { return nil }
        let line = CTLine(like: self, [self], token: nil)
        var x: CGFloat = 0
        for run in line.runs { for (i, index) in run.indices.enumerated() {
            run.positions[i].x += x
            if index < end && isSpace(source.units[index]) { x += extra / CGFloat(gaps); run.advances[i].width += extra / CGFloat(gaps) }
        } }
        line.measure(); line.trailing = trailing
        return line
    }
}
extension Array {
    /// The first index for which `isPast` holds, in an array where it holds from some point on.
    func partitioningIndex(_ isPast: (Element) -> Bool) -> Int {
        var low = 0, high = count
        while low < high { let middle = (low + high) / 2; if isPast(self[middle]) { high = middle } else { low = middle + 1 } }
        return low
    }
}
public func CTLineGetTypeID() -> CFTypeID { CTLine._cfTypeID }
public func CTLineCreateWithAttributedString(_ string: CFAttributedString) -> CTLine { let source = Source(string); return CTLine(source, 0..<source.units.count) }
public func CTLineCreateTruncatedLine(_ line: CTLine, _ width: Double, _ type: CTLineTruncationType, _ token: CTLine?) -> CTLine? { line.truncated(CGFloat(width), type, token) }
public func CTLineCreateJustifiedLine(_ line: CTLine, _ factor: CGFloat, _ width: Double) -> CTLine? { line.justified(factor, CGFloat(width)) }
public func CTLineGetGlyphCount(_ line: CTLine) -> CFIndex { line.runs.reduce(0) { $0 + $1.glyphs.count } }
public func CTLineGetGlyphRuns(_ line: CTLine) -> CFArray { line.runs as NSArray }
public func CTLineGetStringRange(_ line: CTLine) -> CFRange { CFRange(location: line.range.lowerBound, length: line.range.count) }
public func CTLineGetTrailingWhitespaceWidth(_ line: CTLine) -> Double { Double(line.trailing) }
@discardableResult public func CTLineGetTypographicBounds(_ line: CTLine, _ ascent: UnsafeMutablePointer<CGFloat>?, _ descent: UnsafeMutablePointer<CGFloat>?, _ leading: UnsafeMutablePointer<CGFloat>?) -> Double {
    ascent?.pointee = line.ascent; descent?.pointee = line.descent; leading?.pointee = line.leading
    return Double(line.width)
}
public func CTLineGetPenOffsetForFlush(_ line: CTLine, _ flush: CGFloat, _ width: Double) -> Double { max(0, width - Double(line.width - line.trailing)) * min(max(Double(flush), 0), 1) }
public func CTLineDraw(_ line: CTLine, _ context: CGContext) { for run in line.runs { run.draw(0..<run.glyphs.count, context) } }
public func CTLineGetImageBounds(_ line: CTLine, _ context: CGContext?) -> CGRect {
    let at = context?.textPosition ?? .zero
    return line.box()?.offsetBy(dx: at.x, dy: at.y) ?? .null
}
public func CTLineGetBoundsWithOptions(_ line: CTLine, _ options: CTLineBoundsOptions) -> CGRect {
    if options.contains(.useGlyphPathBounds) { return line.box() ?? .zero }
    let leading = options.contains(.excludeTypographicLeading) ? 0 : line.leading
    return CGRect(x: 0, y: -line.descent - leading, width: line.width, height: line.ascent + line.descent + leading)
}
public func CTLineGetStringIndexForPosition(_ line: CTLine, _ position: CGPoint) -> CFIndex {
    let clusters = line.clusters()
    guard let c = clusters.first(where: { position.x < $0.right }) ?? clusters.last else { return line.range.isEmpty ? kCFNotFound : line.range.lowerBound }
    // Several characters in one glyph, such as "fi", share its width. Those of an emoji don't.
    if c.end - c.start > 1, let source = line.source, position.x > c.left, position.x < c.right {
        let starts = source.breaks(c.start..<c.end).enumerated().filter { $0.element & Break.character != 0 }.map(\.offset)  // the last is the end
        let share = (position.x - c.left) / (c.right - c.left)
        return c.start + starts[Int(((c.isRightToLeft ? 1 - share : share) * CGFloat(starts.count - 1)).rounded())]
    }
    return (position.x < (c.left + c.right) / 2) != c.isRightToLeft ? c.start : c.end
}
@discardableResult public func CTLineGetOffsetForStringIndex(_ line: CTLine, _ index: CFIndex, _ secondary: UnsafeMutablePointer<CGFloat>?) -> CGFloat {
    var leading: CGFloat?, trailing: CGFloat?  // the edge where the character begins, and where the one before it ends
    for c in line.clusters() {
        let from = c.isRightToLeft ? c.right : c.left, to = c.isRightToLeft ? c.left : c.right
        if c.end == index { trailing = to }
        guard index >= c.start, index < c.end else { continue }
        leading = from
        if index > c.start, let source = line.source {
            let starts = source.breaks(c.start..<c.end).enumerated().filter { $0.element & Break.character != 0 }.map(\.offset)
            if let before = starts.firstIndex(of: index - c.start) { leading = from + (to - from) * CGFloat(before) / CGFloat(starts.count - 1) }
        }
    }
    let result = leading ?? trailing ?? ((index <= line.range.lowerBound) == line.isRightToLeft ? line.width : 0)
    secondary?.pointee = trailing ?? result
    return result
}
public func CTLineEnumerateCaretOffsets(_ line: CTLine, _ block: (Double, CFIndex, Bool, UnsafeMutablePointer<Bool>) -> Void) {
    var stop = false
    for c in line.clusters() {
        block(Double(c.left), c.start, !c.isRightToLeft, &stop); if stop { return }
        block(Double(c.right), c.start, c.isRightToLeft, &stop); if stop { return }
    }
}
