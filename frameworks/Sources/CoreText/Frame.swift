import CoreFoundation
import CoreGraphics
import Foundation

/// Shapes one paragraph at a time, when it is asked about.
public final class CTTypesetter: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1008 }
    let source: Source
    private let lock = NSRecursiveLock()
    private var paragraph: (line: CTLine, widths: [CGFloat], flags: [UInt8])?  // the last one asked about
    init(_ source: Source) { self.source = source }

    private func paragraph(at index: Int) -> (line: CTLine, widths: [CGFloat], flags: [UInt8]) {
        if let paragraph, paragraph.line.range.contains(index) { return paragraph }
        let units = source.units
        let start = units[..<index].lastIndex(where: isNewline).map { $0 + 1 } ?? 0
        var end = units[index...].firstIndex(where: isNewline) ?? units.count
        if end < units.count { end += units[end] == 13 && end + 1 < units.count && units[end + 1] == 10 ? 2 : 1 }
        let line = CTLine(source, start..<end), made = (line, line.widths(), source.breaks(start..<end))
        paragraph = made
        return made
    }
    /// How many characters from `start` fit.
    func count(from start: Int, _ width: CGFloat, words: Bool) -> Int {
        guard source.units.indices.contains(start) else { return 0 }
        return lock.withLock {
            let (line, widths, flags) = paragraph(at: start), base = line.range.lowerBound, count = line.range.count, from = start - base
            var word = 0, character = 0, used: CGFloat = 0
            for i in from..<count {
                if i > from, flags[i] & Break.character != 0 { character = i }
                if i > from, flags[i] & Break.line != 0 { word = i }
                used += widths[i]
                if used <= width + slack(width) || isSpace(source.units[base + i]) { continue }  // spaces may hang over the end
                if words && word > 0 { return word - from }
                if character > 0 { return character - from }
                var end = i + 1  // at least one goes on each line
                while flags[end] & Break.character == 0 { end += 1 }
                while end < count, isSpace(source.units[base + end]) { end += 1 }
                return end - from
            }
            return count - from
        }
    }
    func line(_ range: Range<Int>) -> CTLine {
        if let whole = lock.withLock({ paragraph?.line }), whole.range == range { return whole }
        return CTLine(source, range)
    }
}
public func CTTypesetterGetTypeID() -> CFTypeID { CTTypesetter._cfTypeID }
public func CTTypesetterCreateWithAttributedString(_ string: CFAttributedString) -> CTTypesetter { CTTypesetter(Source(string)) }
public func CTTypesetterCreateWithAttributedStringAndOptions(_ string: CFAttributedString, _ options: CFDictionary?) -> CTTypesetter? { CTTypesetter(Source(string)) }
public func CTTypesetterCreateLine(_ typesetter: CTTypesetter, _ range: CFRange) -> CTLine { typesetter.line(within(range, typesetter.source.units.count)) }
public func CTTypesetterCreateLineWithOffset(_ typesetter: CTTypesetter, _ range: CFRange, _ offset: Double) -> CTLine { CTTypesetterCreateLine(typesetter, range) }
public func CTTypesetterSuggestLineBreak(_ typesetter: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { typesetter.count(from: start, CGFloat(width), words: true) }
public func CTTypesetterSuggestLineBreakWithOffset(_ typesetter: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { CTTypesetterSuggestLineBreak(typesetter, start, width) }
public func CTTypesetterSuggestClusterBreak(_ typesetter: CTTypesetter, _ start: CFIndex, _ width: Double) -> CFIndex { typesetter.count(from: start, CGFloat(width), words: false) }
public func CTTypesetterSuggestClusterBreakWithOffset(_ typesetter: CTTypesetter, _ start: CFIndex, _ width: Double, _ offset: Double) -> CFIndex { CTTypesetterSuggestClusterBreak(typesetter, start, width) }

public final class CTFrame: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1009 }
    let path: CGPath, attributes: CFDictionary?, range: Range<Int>, visible: Range<Int>, lines: [CTLine], origins: [CGPoint]  // from the lower left corner of the path's box
    fileprivate init(_ fill: Fill, _ path: CGPath, _ attributes: CFDictionary?) {
        let height = path.boundingBox.isNull ? 0 : path.boundingBox.height
        self.path = path; self.attributes = attributes; range = fill.range; visible = fill.visible; lines = fill.lines
        origins = fill.baselines.map { CGPoint(x: $0.x, y: height - $0.y) }
    }
}
/// Paths keep their numbers with 32 bits, so a box may be a little smaller than the size that it was made with.
private func slack(_ size: CGFloat) -> CGFloat { size.isFinite ? max(size * 1e-6, 1e-4) : 0 }
/// Lines from the top of a box down, for as long as they fit.
private struct Fill {
    var range: Range<Int>, visible: Range<Int>, lines: [CTLine] = [], baselines: [CGPoint] = [], used = CGSize.zero  // y from the top
    init(_ setter: CTTypesetter, _ asked: CFRange, _ box: CGSize) {
        let source = setter.source, units = source.units
        range = within(asked, units.count)
        var at = range.lowerBound, y: CGFloat = 0, widest: CGFloat = 0
        while at < range.upperBound {
            let attributes = source.attributes(at: at).values, para = paragraph(attributes), p = para.values, mode = p.lineBreakMode
            let first = at == 0 || isNewline(units[at - 1]), indent = first ? p[.firstLineHeadIndent] : p[.headIndent]
            let room = max((p[.tailIndent] > 0 ? p[.tailIndent] : box.width + p[.tailIndent]) - indent, 0)
            let truncates = mode.rawValue > CTLineBreakMode.byClipping.rawValue
            let count = min(setter.count(from: at, truncates || mode == .byClipping ? .infinity : room, words: mode != .byCharWrapping), range.upperBound - at)
            var line = setter.line(at..<at + count)
            if truncates, line.width - line.trailing > room {
                let dots = CTLine(Source(NSAttributedString(string: "\u{2026}", attributes: attributes)), 0..<1)
                line = line.truncated(room, mode == .byTruncatingHead ? .start : mode == .byTruncatingMiddle ? .middle : .end, dots) ?? line
            }
            var up = line.ascent, tall = line.ascent + line.descent
            func stretch(_ to: CGFloat) { up += to - tall; tall = to }
            if p[.lineHeightMultiple] > 0 { stretch(tall * p[.lineHeightMultiple]) }
            if p[.minimumLineHeight] > tall { stretch(p[.minimumLineHeight]) }
            if p[.maximumLineHeight] > 0, p[.maximumLineHeight] < tall { stretch(p[.maximumLineHeight]) }
            let top = y + (first && !lines.isEmpty ? p[.paragraphSpacingBefore] : 0)
            if top + tall > box.height + slack(box.height) { break }
            let last = at + count >= units.count || isNewline(units[at + count - 1])
            let align: CTTextAlignment = p.alignment == .natural || p.alignment == .justified && last ? (line.isRightToLeft ? .right : .left) : p.alignment
            if align == .justified, room.isFinite { line = line.justified(1, room) ?? line }
            let x = room.isFinite ? CGFloat(CTLineGetPenOffsetForFlush(line, align == .right ? 1 : align == .center ? 0.5 : 0, Double(room))) : 0
            baselines.append(CGPoint(x: indent + x, y: top + up)); lines.append(line)
            widest = max(widest, indent + line.width - line.trailing)
            used = CGSize(width: widest, height: top + tall)
            y = used.height + line.leading + para.lineSpacing + (last ? p[.paragraphSpacing] : 0)
            at += count
        }
        visible = range.lowerBound..<at
    }
}
public final class CTFramesetter: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1010 }
    let typesetter: CTTypesetter
    init(_ typesetter: CTTypesetter) { self.typesetter = typesetter }
}
public let kCTFrameProgressionAttributeName: CFString = "CTFrameProgression", kCTFramePathFillRuleAttributeName: CFString = "CTFramePathFillRule"
public func CTFramesetterGetTypeID() -> CFTypeID { CTFramesetter._cfTypeID }
public func CTFrameGetTypeID() -> CFTypeID { CTFrame._cfTypeID }
public func CTFramesetterCreateWithAttributedString(_ string: CFAttributedString) -> CTFramesetter { CTFramesetter(CTTypesetter(Source(string))) }
public func CTFramesetterCreateWithTypesetter(_ typesetter: CTTypesetter) -> CTFramesetter { CTFramesetter(typesetter) }
public func CTFramesetterGetTypesetter(_ framesetter: CTFramesetter) -> CTTypesetter { framesetter.typesetter }
/// Text fills the bounding box of the path, whatever its shape.
public func CTFramesetterCreateFrame(_ framesetter: CTFramesetter, _ range: CFRange, _ path: CGPath, _ attributes: CFDictionary?) -> CTFrame {
    CTFrame(Fill(framesetter.typesetter, range, path.boundingBox.isNull ? .zero : path.boundingBox.size), path, attributes)
}
public func CTFramesetterSuggestFrameSizeWithConstraints(_ framesetter: CTFramesetter, _ range: CFRange, _ attributes: CFDictionary?, _ constraints: CGSize, _ fit: UnsafeMutablePointer<CFRange>?) -> CGSize {
    // 0 and the largest numbers mean no limit.
    func limit(_ x: CGFloat) -> CGFloat { x > 0 && x < 1e7 ? x : .infinity }
    let fill = Fill(framesetter.typesetter, range, CGSize(width: limit(constraints.width), height: limit(constraints.height)))
    fit?.pointee = CFRange(location: fill.visible.lowerBound, length: fill.visible.count)
    return fill.used
}
public func CTFrameGetStringRange(_ frame: CTFrame) -> CFRange { CFRange(location: frame.range.lowerBound, length: frame.range.count) }
public func CTFrameGetVisibleStringRange(_ frame: CTFrame) -> CFRange { CFRange(location: frame.visible.lowerBound, length: frame.visible.count) }
public func CTFrameGetPath(_ frame: CTFrame) -> CGPath { frame.path }
public func CTFrameGetFrameAttributes(_ frame: CTFrame) -> CFDictionary? { frame.attributes }
public func CTFrameGetLines(_ frame: CTFrame) -> CFArray { frame.lines as NSArray }
public func CTFrameGetLineOrigins(_ frame: CTFrame, _ range: CFRange, _ origins: UnsafeMutablePointer<CGPoint>) { for (i, at) in frame.origins[within(range, frame.origins.count)].enumerated() { origins[i] = at } }
public func CTFrameDraw(_ frame: CTFrame, _ context: CGContext) {
    let base = frame.path.boundingBox.origin
    for (line, at) in zip(frame.lines, frame.origins) { context.textPosition = CGPoint(x: base.x + at.x, y: base.y + at.y); CTLineDraw(line, context) }
}
