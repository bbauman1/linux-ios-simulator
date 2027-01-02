import Foundation
@_implementationOnly import SimRender
@_spi(Host) import SwiftUI

/// Text measured and laid out by the rendering engine.
final class RenderTextEngine: TextEngine {
    let scale: CGFloat
    private var fonts: [ResolvedFont: OpaquePointer] = [:]
    init(scale: CGFloat) {
        self.scale = scale
        // Chinese characters that languages share look different in each.
        if let language = UserDefaults.standard.stringArray(forKey: "AppleLanguages")?.first { sr_fonts_set_language(language) }
    }

    private func font(_ font: ResolvedFont) -> OpaquePointer {
        if let known = fonts[font] { return known }
        let family: String
        switch (font.family, font.design) {
        case (let name?, _): family = name
        case (nil, .serif): family = "system-serif"
        case (nil, .rounded): family = "system-rounded"
        case (nil, .monospaced): family = "system-mono"
        // The three other widths that we have fonts for. What lies between goes to the closest.
        case (nil, .default): family = font.width <= -0.25 ? "system-compressed" : font.width <= -0.1 ? "system-condensed" : font.width >= 0.1 ? "system-expanded" : "system"
        }
        // A custom font goes by its PostScript name or by its family's.
        var named = font.family == nil ? nil : sr_font_create_postscript(family, Double(font.size))
        if let plain = named, font.weight != 400 && font.weight != sr_font_weight(plain) || font.isItalic && !sr_font_is_italic(plain) {
            // Made bold or italic: another font of the same family.
            var name = [CChar](repeating: 0, count: 256)
            sr_font_family_name(plain, &name, 256)
            if let other = sr_font_create(name, Double(font.size), font.weight == 400 ? sr_font_weight(plain) : font.weight, font.isItalic || sr_font_is_italic(plain)) {
                sr_release(UnsafeMutableRawPointer(plain))
                named = other
            }
        }
        var new = named ?? sr_font_create(family, Double(font.size), font.weight, font.isItalic)!
        if font.monospacedDigits, let digits = sr_font_copy_monospaced_digits(new) {
            sr_release(UnsafeMutableRawPointer(new))
            new = digits
        }
        fonts[font] = new
        return new
    }
    private func up(_ v: Double) -> CGFloat { CGFloat(((v * Double(scale)) - 0.001).rounded(.up)) / scale }

    /// A laid-out text, to be released by the caller.
    func layout(_ text: ResolvedText, width: CGFloat?, lines: Int?) -> OpaquePointer {
        let layout = plainLayout(text, width: width, lines: lines)
        guard text.avoidsOrphans, width != nil, sr_text_layout_line_count(layout) == 2, let moved = pushingWordsDown(text, layout) else { return layout }
        let new = plainLayout(moved, width: width, lines: lines)
        guard sr_text_layout_line_count(new) == sr_text_layout_line_count(layout) else { sr_release(UnsafeMutableRawPointer(new)); return layout }
        sr_release(UnsafeMutableRawPointer(layout))
        return new
    }
    /// The longest word that doesn't stay alone on a last line. 10 itself wasn't measured.
    private static let longestLoneWord = 10
    /// Only in texts of two lines: one of three kept its lone word on iOS 18.0 and 27.2 (page text-renderer of test app 18).
    /// A single word on the last line of a paragraph takes the word before it along, unless the line above gets much shorter
    /// than the last one. The limit lies between 57% and 59% of its width on iOS.
    /// Words of 3 to 9 characters do that and those of 11 and 13 don't, whatever the font, the size and the width (pages wrap-*).
    private func pushingWordsDown(_ text: ResolvedText, _ layout: OpaquePointer) -> ResolvedText? {
        let string = text.runs.map(\.string).joined() as NSString, count = sr_text_layout_line_count(layout), space = 0x20 as unichar, newline = 0x0A as unichar
        var breaks: [Int] = [], above = SrTextLine(), line = SrTextLine()
        _ = sr_text_layout_line(layout, 0, &above)
        func filled(_ x: Double, _ line: SrRect) -> Double { text.isRightToLeft ? line.origin.x + line.size.width - x : x - line.origin.x }
        for index in 1..<count {
            defer { above = line }
            _ = sr_text_layout_line(layout, index, &line)
            let start = Int(line.range.location), end = min(start + Int(line.range.length), string.length), first = Int(above.range.location)
            guard start > first, start < end, string.character(at: start - 1) == space, end == string.length || string.character(at: end - 1) == newline else { continue }
            let word = string.substring(with: NSRange(location: start, length: end - start)).trimmingCharacters(in: .whitespacesAndNewlines)
            guard word.count <= Self.longestLoneWord, !word.contains(" ") else { continue }
            // The space before the last word above.
            var place = start - 1
            while place > first, string.character(at: place) == space { place -= 1 }
            while place > first, string.character(at: place) != space { place -= 1 }
            guard place > first else { continue }
            func width(_ index: Int) -> Double { filled(sr_text_layout_caret(layout, Int64(index)).origin.x, above.rect) }
            let left = width(place), last = width(start - 1) - left + line.rect.size.width
            guard left >= last * 0.58 else { continue }
            breaks.append(place)
        }
        if breaks.isEmpty { return nil }
        var moved = text, start = 0
        for index in moved.runs.indices {
            let run = NSMutableString(string: moved.runs[index].string)
            for place in breaks where place >= start && place < start + run.length { run.replaceCharacters(in: NSRange(location: place - start, length: 1), with: "\n") }
            start += run.length
            moved.runs[index].string = run as String
        }
        return moved
    }
    /// Laying out takes far longer than drawing, and most texts look the same from one frame to the next. Those in use move from
    /// the older half to the newer one, and the others go when that is full.
    private final class Layouts {
        var known: [Key: OpaquePointer] = [:]
        deinit { for layout in known.values { sr_release(UnsafeMutableRawPointer(layout)) } }
        struct Key: Hashable { let text: ResolvedText, width: CGFloat?, lines: Int? }
    }
    private var recent = Layouts(), older = Layouts()
    private func plainLayout(_ text: ResolvedText, width: CGFloat?, lines: Int?) -> OpaquePointer {
        let key = Layouts.Key(text: text, width: width, lines: lines)
        if let known = recent.known[key] { return OpaquePointer(sr_retain(UnsafeMutableRawPointer(known))) }
        if recent.known.count >= 1000 { (older, recent) = (recent, Layouts()) }
        let layout = older.known.removeValue(forKey: key) ?? newLayout(text, width: width, lines: lines)
        recent.known[key] = layout
        return OpaquePointer(sr_retain(UnsafeMutableRawPointer(layout)))
    }
    private func newLayout(_ text: ResolvedText, width: CGFloat?, lines: Int?) -> OpaquePointer {
        let string = sr_text_create()!
        defer { sr_release(UnsafeMutableRawPointer(string)) }
        for run in text.runs.isEmpty ? [.init(string: "\u{200B}", font: text.emptyFont, paint: .color(.init(red: 0, green: 0, blue: 0)))] : text.runs {
            var attributes = sr_text_attributes_default()
            attributes.font = font(run.font)
            attributes.color = run.paint.averageColor
            attributes.kern = Double(run.kerning)
            attributes.baseline_offset = Double(run.baselineOffset)
            if let line = run.underline { (attributes.underline, attributes.underline_color) = (line.engineStyle, line.color.map(SrColor.init) ?? attributes.underline_color) }
            if let line = run.strikethrough { (attributes.strikethrough, attributes.strikethrough_color) = (line.engineStyle, line.color.map(SrColor.init) ?? attributes.strikethrough_color) }
            if let image = run.image {
                sr_text_append_attachment(string, SrRect(CGRect(x: 0, y: image.baseline - image.size.height - run.baselineOffset, width: image.size.width, height: image.size.height)), nil)
                continue
            }
            run.string.withCString { sr_text_append(string, $0, run.string.utf8.count, &attributes) }
        }
        var style = sr_paragraph_style_default()
        // Zero means unlimited to the engine.
        if let width, width.isFinite { style.max_width = max(Double(width), 0.01) }
        style.max_lines = Int32(clamping: lines ?? 0)
        switch text.alignment {
        case .leading: style.align = text.isRightToLeft ? SR_ALIGN_RIGHT : SR_ALIGN_LEFT
        case .center: style.align = SR_ALIGN_CENTER
        case .trailing: style.align = text.isRightToLeft ? SR_ALIGN_LEFT : SR_ALIGN_RIGHT
        }
        if lines != nil {
            switch text.truncation {
            case .head: style.line_break = SR_BREAK_TRUNCATE_HEAD
            case .tail: style.line_break = SR_BREAK_TRUNCATE_TAIL
            case .middle: style.line_break = SR_BREAK_TRUNCATE_MIDDLE
            }
        }
        style.line_spacing = Double(text.lineSpacing)
        return sr_text_layout_create(string, &style)!
    }
    private struct Fit: Hashable { let text: ResolvedText, width: CGFloat?, height: CGFloat? }
    private var fits: [Fit: CGFloat] = [:]
    /// The text as large as it can be, down to its smallest size, without being cut off.
    private func fitted(_ text: ResolvedText, width: CGFloat?, height: CGFloat?) -> ResolvedText {
        let least = text.minimumScaleFactor
        guard least < 1, width != nil || height != nil else { return text }
        let key = Fit(text: text, width: width, height: height)
        if let known = self.fits[key] { return known == 1 ? text : text.scaled(by: known) }
        func fits(_ scale: CGFloat) -> Bool {
            let text = scale == 1 ? text : text.scaled(by: scale)
            guard let lines = lineLimit(text, width: width, height: height) else { return true }
            let layout = plainLayout(text, width: width, lines: lines)
            defer { sr_release(UnsafeMutableRawPointer(layout)) }
            return !sr_text_layout_is_truncated(layout)
        }
        // Steps of a hundredth keep the number of fonts small.
        var scale: CGFloat = 1
        if !fits(1) {
            var low = Int((max(least, 0.01) * 100).rounded(.up)), high = 100
            while high - low > 1 { let middle = (low + high) / 2; if fits(CGFloat(middle) / 100) { low = middle } else { high = middle } }
            scale = CGFloat(low) / 100
        }
        if self.fits.count > 500 { self.fits.removeAll() }
        self.fits[key] = scale
        return scale == 1 ? text : text.scaled(by: scale)
    }
    /// How many lines fit, when the height limits them.
    private func lineLimit(_ text: ResolvedText, width: CGFloat?, height: CGFloat?) -> Int? {
        var limit = text.lineLimit.map { max($0, 1) }
        if let height, height.isFinite, text.runs.contains(where: { $0.image != nil || $0.font.family != nil || $0.font.design != .default || $0.font.size != text.runs[0].font.size }) {
            // Lines with pictures, other sizes or other fonts can be lower or higher than those of the system's font, so they are counted.
            let whole = plainLayout(text, width: width, lines: nil)
            defer { sr_release(UnsafeMutableRawPointer(whole)) }
            var line = SrTextLine(), count: Int32 = 0
            while sr_text_layout_line(whole, count, &line), line.baseline + line.descent <= Double(height) + 0.5 { count += 1 }
            if count < sr_text_layout_line_count(whole) { limit = min(limit ?? .max, max(1, Int(count))) }
        } else if let height, height.isFinite {
            let size = text.runs.map(\.font.size).max() ?? text.emptyFont.size
            let line = size * 1.193359375 + text.lineSpacing
            limit = min(limit ?? .max, max(1, Int(min((height + text.lineSpacing + 0.5) / max(line, 0.01), 1e6))))
        }
        return limit
    }
    func measure(_ text: ResolvedText, in proposal: ProposedViewSize) -> TextMetrics {
        let text = fitted(text, width: proposal.width, height: proposal.height)
        let layout = layout(text, width: proposal.width, lines: lineLimit(text, width: proposal.width, height: proposal.height))
        defer { sr_release(UnsafeMutableRawPointer(layout)) }
        // As on iOS, the width includes the spaces that wrapped lines end with.
        var size = sr_text_layout_size(layout)
        size.width = sr_text_layout_width_with_spaces(layout)
        var first = SrTextLine(), last = SrTextLine()
        _ = sr_text_layout_line(layout, 0, &first)
        _ = sr_text_layout_line(layout, max(0, sr_text_layout_line_count(layout) - 1), &last)
        // So it does the spaces at the very end. Apps put texts of one letter each side by side, some of them spaces.
        let spaces = text.string.utf16.reversed().prefix { $0 == 32 }.count
        if spaces > 0, !sr_text_layout_is_truncated(layout) {
            var rects = [SrRect](repeating: SrRect(), count: 4)
            let count = sr_text_layout_rects(layout, SrRange(location: Int64(text.string.utf16.count - spaces), length: Int64(spaces)), &rects, 4)
            let width = rects.prefix(Int(min(count, 4))).filter { $0.origin.y + $0.size.height > last.rect.origin.y }.reduce(0) { $0 + $1.size.width }
            size.width = max(size.width, last.rect.size.width + width)
        }
        return TextMetrics(size: CGSize(width: min(up(size.width), proposal.width.map { max($0, 0) } ?? .infinity), height: up(size.height)),
                           firstBaseline: CGFloat(first.baseline), lastBaseline: CGFloat(last.baseline))
    }
    func caret(_ text: ResolvedText, width: CGFloat, _ index: Int) -> CGRect {
        let layout = layout(text, width: width + 0.01, lines: nil)
        defer { sr_release(UnsafeMutableRawPointer(layout)) }
        return CGRect(sr_text_layout_caret(layout, Int64(index)))
    }
    func selectionRects(_ text: ResolvedText, width: CGFloat, _ range: Range<Int>) -> [CGRect] {
        let layout = layout(text, width: width + 0.01, lines: nil)
        defer { sr_release(UnsafeMutableRawPointer(layout)) }
        var rects = [SrRect](repeating: SrRect(), count: 256)
        let count = sr_text_layout_rects(layout, SrRange(location: Int64(range.lowerBound), length: Int64(range.count)), &rects, 256)
        return rects.prefix(Int(min(count, 256))).map { CGRect($0) }
    }
    func index(_ text: ResolvedText, width: CGFloat, at point: CGPoint) -> Int {
        let layout = layout(text, width: width + 0.01, lines: nil)
        defer { sr_release(UnsafeMutableRawPointer(layout)) }
        return Int(sr_text_layout_index_at(layout, SrPoint(x: Double(point.x), y: Double(point.y))))
    }
    func placement(_ text: ResolvedText, size: CGSize) -> TextPlacement {
        let text = fitted(text, width: size.width + 0.01, height: size.height)
        let layout = layout(text, width: size.width + 0.01, lines: lineLimit(text, width: size.width + 0.01, height: size.height))
        defer { sr_release(UnsafeMutableRawPointer(layout)) }
        let lines = (0..<sr_text_layout_line_count(layout)).map { index in
            var line = SrTextLine()
            _ = sr_text_layout_line(layout, index, &line)
            let start = Int(line.range.location)
            return TextPlacement.Line(range: start..<start + Int(line.range.length), rect: CGRect(line.rect), baseline: CGFloat(line.baseline), ascent: CGFloat(line.ascent), descent: CGFloat(line.descent))
        }
        let characters = TextPlacement.ranges(text.string).compactMap { range -> (range: Range<Int>, rect: CGRect)? in
            var rect = SrRect()
            guard sr_text_layout_rects(layout, SrRange(location: Int64(range.lowerBound), length: Int64(range.count)), &rect, 1) > 0 else { return nil }
            return (range: range, rect: CGRect(rect))
        }
        return TextPlacement(text: text, lines: lines, isTruncated: sr_text_layout_is_truncated(layout), characters: characters)
    }
    /// `drawImage` gets the images inside the text, with their places. `cover` calls its last argument for the shape to draw,
    /// and puts the paint on that.
    func draw(_ text: ResolvedText, size: CGSize, in context: OpaquePointer, onGlass: Bool = false, cover: (Paint, () -> Void) -> Void, drawImage: @escaping (ResolvedText.InlineImage, CGRect) -> Void) {
        var paints: [Paint] = []
        func isPlain(_ paint: Paint?) -> Bool { paint.map { $0.isSolid && !(onGlass && $0.followsGlass) && !$0.isMaterialLabel } ?? true }
        for run in text.runs { if let paint = run.shownPaint, !isPlain(paint), !paints.contains(paint) { paints.append(paint) } }
        guard !paints.isEmpty else { return draw(text, size: size, in: context, drawImage: drawImage) }
        // Emoji keep their own colors.
        let runs = text.runs.flatMap(\.withoutEmoji)
        // The same text for each paint, with everything else invisible, so that all letters keep their places.
        func only(_ shows: (Paint?) -> Bool) -> ResolvedText? {
            guard runs.contains(where: { shows($0.shownPaint) }) else { return nil }
            var part = text
            part.runs = runs.map { run in
                var run = run
                let paint = run.shownPaint, isShown = shows(paint)
                if !isShown { run.paint = .color(.init(red: 0, green: 0, blue: 0, opacity: 0)) }
                else if paint?.isSolid == false { run.paint = .color(.init(red: 0, green: 0, blue: 0)) }
                if run.image != nil {
                    if !isShown { run.image!.isInvisible = true } else if paint?.isSolid == false { run.image!.drawing.tint = run.paint }
                }
                return run
            }
            return part
        }
        if let rest = only(isPlain) { draw(rest, size: size, in: context, drawImage: drawImage) }
        for paint in paints { if let part = only({ $0 == paint && !isPlain($0) }) { cover(paint) { draw(part, size: size, in: context, drawImage: drawImage) } } }
    }
    private func draw(_ text: ResolvedText, size: CGSize, in context: OpaquePointer, drawImage: (ResolvedText.InlineImage, CGRect) -> Void) {
        let text = fitted(text, width: size.width + 0.01, height: size.height)
        let layout = layout(text, width: size.width + 0.01, lines: lineLimit(text, width: size.width + 0.01, height: size.height))
        var place = 0
        for run in text.runs {
            var rect = SrRect()
            if let image = run.image, !image.isInvisible, sr_text_layout_rects(layout, SrRange(location: Int64(place), length: 1), &rect, 1) > 0 { drawImage(image, CGRect(rect)) }
            place += run.string.utf16.count
        }
        sr_context_draw_text(context, layout, SrPoint(x: 0, y: 0))
        sr_release(UnsafeMutableRawPointer(layout))
    }
}

extension CGRect { init(_ r: SrRect) { self.init(x: r.origin.x, y: r.origin.y, width: r.size.width, height: r.size.height) } }
private extension ResolvedText.Run.Line {
    /// The engine has no lines of dashes and dots together.
    var engineStyle: Int32 { switch pattern { case .solid: 1; case .dot: 3; case .dash: 4; case .dashDot: 5; case .dashDotDot: 6 } }
}
extension SrColor {
    init(_ c: SwiftUI.Color.Resolved) {
        func shown(_ v: Float) -> Double { Double(min(max(v, 0), 1)) }
        self.init(r: shown(c.red), g: shown(c.green), b: shown(c.blue), a: Double(c.opacity))
    }
}
private extension ResolvedText {
    func scaled(by scale: CGFloat) -> ResolvedText {
        var text = self
        text.minimumScaleFactor = 1
        text.lineSpacing *= scale
        text.emptyFont.size *= scale
        for index in text.runs.indices {
            text.runs[index].font.size *= scale
            text.runs[index].kerning *= scale
            text.runs[index].baselineOffset *= scale
            if let image = text.runs[index].image {
                text.runs[index].image!.size = CGSize(width: image.size.width * scale, height: image.size.height * scale)
                text.runs[index].image!.baseline *= scale
            }
        }
        return text
    }
}
extension ResolvedText.Run {
    /// Nil for a picture in its own colors.
    var shownPaint: Paint? { image == nil ? paint : image!.drawing.tint }
    var withoutEmoji: [ResolvedText.Run] {
        func isEmoji(_ c: Character) -> Bool { c.unicodeScalars.contains { $0.properties.isEmojiPresentation || $0.value == 0xFE0F } }
        guard image == nil, !paint.isSolid, string.contains(where: isEmoji) else { return [self] }
        var parts: [(String, Bool)] = []
        for c in string { if parts.last?.1 == isEmoji(c) { parts[parts.count - 1].0.append(c) } else { parts.append((String(c), isEmoji(c))) } }
        return parts.map { part, isEmoji in
            var run = self
            run.string = part
            if isEmoji { run.paint = .color(.init(red: 0, green: 0, blue: 0)) }
            return run
        }
    }
}
extension Paint {
    /// Whether text can take it as its color.
    var isSolid: Bool { switch self { case .color, .material: true; default: false } }
    /// One color for all of it. A gradient uses its first stop.
    var averageColor: SrColor {
        switch self {
        case .color(let c), .material(_, let c): return SrColor(c)
        case .linear(let s, _, _), .radial(let s, _, _, _), .elliptical(let s, _, _, _), .angular(let s, _, _, _): return s.first.map { SrColor($0.color) } ?? SrColor()
        case .mesh(let mesh): return SrColor(mesh.firstColor)
        case .shader(_, let opacity), .image(_, _, _, let opacity): return SrColor(r: 0, g: 0, b: 0, a: opacity)
        }
    }
}
