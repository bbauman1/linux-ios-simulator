import CoreFoundation
import CoreGraphics
import Foundation

// Ruby: small text beside other text that says how to read it, as in Japanese and Chinese.

public enum CTRubyAlignment: UInt8, Sendable { case auto = 0, start, center, end, distributeLetter, distributeSpace, lineEdge, invalid = 255 }
public enum CTRubyOverhang: UInt8, Sendable { case auto = 0, start, end, none, invalid = 255 }
public enum CTRubyPosition: UInt8, Sendable { case before, after, interCharacter, inline, count }

nonisolated(unsafe) public let kCTRubyAnnotationAttributeName: CFString = "CTRubyAnnotation"
nonisolated(unsafe) public let kCTRubyAnnotationSizeFactorAttributeName: CFString = "CTRubyAnnotationSizeFactor"
nonisolated(unsafe) public let kCTRubyAnnotationScaleToFitAttributeName: CFString = "CTRubyAnnotationScaleToFit"

public final class CTRubyAnnotation: NSObject, @unchecked Sendable {
    let alignment: CTRubyAlignment, overhang: CTRubyOverhang, factor: CGFloat, texts: [CTRubyPosition: String], attributes: [NSAttributedString.Key: Any], fits: Bool
    init(_ alignment: CTRubyAlignment, _ overhang: CTRubyOverhang, _ factor: CGFloat, _ texts: [CTRubyPosition: String], _ attributes: [NSAttributedString.Key: Any] = [:], fits: Bool = false) {
        self.alignment = alignment; self.overhang = overhang; self.factor = factor; self.texts = texts; self.attributes = attributes; self.fits = fits
    }
}
public func CTRubyAnnotationGetTypeID() -> CFTypeID { _cfTypeID(of: CTRubyAnnotation.self) }
/// `text` has room for one string for each position before `count`.
public func CTRubyAnnotationCreate(_ alignment: CTRubyAlignment, _ overhang: CTRubyOverhang, _ sizeFactor: CGFloat, _ text: UnsafeMutablePointer<Unmanaged<CFString>?>) -> CTRubyAnnotation {
    var texts: [CTRubyPosition: String] = [:]
    for i in 0..<CTRubyPosition.count.rawValue { if let one = text[Int(i)] { texts[CTRubyPosition(rawValue: i)!] = one.takeUnretainedValue() as String } }
    return CTRubyAnnotation(alignment, overhang, sizeFactor, texts)
}
public func CTRubyAnnotationCreateWithAttributes(_ alignment: CTRubyAlignment, _ overhang: CTRubyOverhang, _ position: CTRubyPosition, _ string: CFString, _ attributes: CFDictionary) -> CTRubyAnnotation {
    var own: [NSAttributedString.Key: Any] = [:]
    for (key, value) in attributes as NSDictionary { if let key = key as? String ?? (key as? NSAttributedString.Key)?.rawValue { own[NSAttributedString.Key(key)] = value } }
    let factor = number(own.removeValue(forKey: .init(kCTRubyAnnotationSizeFactorAttributeName as String))), fit = own.removeValue(forKey: .init(kCTRubyAnnotationScaleToFitAttributeName as String))
    let hasFont = own[.init(kCTFontAttributeName as String)] != nil
    // A font without a factor keeps its own size.
    return CTRubyAnnotation(alignment, overhang, CGFloat(factor ?? (hasFont ? 0 : 0.5)), [position: string as String], own, fits: fit as? Bool ?? ((number(fit) ?? 0) != 0))
}
public func CTRubyAnnotationCreateCopy(_ ruby: CTRubyAnnotation) -> CTRubyAnnotation { CTRubyAnnotation(ruby.alignment, ruby.overhang, ruby.factor, ruby.texts, ruby.attributes, fits: ruby.fits) }
public func CTRubyAnnotationGetAlignment(_ ruby: CTRubyAnnotation) -> CTRubyAlignment { ruby.alignment }
public func CTRubyAnnotationGetOverhang(_ ruby: CTRubyAnnotation) -> CTRubyOverhang { ruby.overhang }
public func CTRubyAnnotationGetSizeFactor(_ ruby: CTRubyAnnotation) -> CGFloat { ruby.factor }
public func CTRubyAnnotationGetTextForPosition(_ ruby: CTRubyAnnotation, _ position: CTRubyPosition) -> CFString? { ruby.texts[position].map { $0 as CFString } }

/// A line of ruby, placed from where its run's first glyph is; y goes up.
struct SmallLine { let line: CTLine; var at: CGPoint }

extension CTRubyAnnotation {
    /// The text in the small font, with what it takes over from the text that it explains.
    fileprivate func line(_ text: String, like run: CTRun, scale: CGFloat, plain: Bool = false) -> CTLine {
        var values = run.attributes
        for name in [kCTRubyAnnotationAttributeName, kCTRunDelegateAttributeName, kCTUnderlineStyleAttributeName, kCTBackgroundColorAttributeName, kCTKernAttributeName, kCTTrackingAttributeName] { values[.init(name as String)] = nil }
        if !plain {
            values.merge(attributes) { $1 }
            let font = attributes[.init(kCTFontAttributeName as String)].flatMap { _readCTFont($0) } ?? run.font
            let size = (factor > 0 ? run.font.size * factor : font.size) * scale
            values[.init(kCTFontAttributeName as String)] = CTFontCreateCopyWithAttributes(font, size, nil, nil)
        }
        let source = Source(NSAttributedString(string: text, attributes: values))
        return CTLine(source, 0..<source.units.count)
    }
}
extension CTLine {
    /// Gives the texts that have ruby their small lines, and the room that these need.
    func addRuby() {
        let name = NSAttributedString.Key(kCTRubyAnnotationAttributeName as String)
        func ruby(_ i: Int) -> CTRubyAnnotation? { runs.indices.contains(i) ? runs[i].attributes[name] as? CTRubyAnnotation : nil }
        var first = 0
        while first < runs.count {
            guard let annotation = ruby(first) else { first += 1; continue }
            var end = first + 1
            while let next = ruby(end), next === annotation { end += 1 }
            let base = Array(runs[first..<end]), atStart = first == 0, atEnd = end == runs.count
            // Small text may reach over its neighbors, unless they have small text too.
            let canLeft = !atStart && ruby(first - 1) == nil && [.auto, isRightToLeft ? .end : .start].contains(annotation.overhang)
            let canRight = !atEnd && ruby(end) == nil && [.auto, isRightToLeft ? .start : .end].contains(annotation.overhang)
            place(annotation, base, later: Array(runs[end...]), left: canLeft, right: canRight, atStart: atStart, atEnd: atEnd)
            first = end
        }
    }
    private func place(_ ruby: CTRubyAnnotation, _ base: [CTRun], later: [CTRun], left: Bool, right: Bool, atStart: Bool, atEnd: Bool) {
        let model = base[0], up = base.map(\.ascent).max()!, down = base.map(\.descent).max()!
        func shift(_ runs: [CTRun], _ x: CGFloat) { for run in runs { for i in run.positions.indices { run.positions[i].x += x } } }
        let edge = model.positions[0].x
        var wide = base.reduce(0) { $0 + $1.width() }, small: [SmallLine] = []
        func widen(_ x: CGFloat) { base.last!.advances[base.last!.advances.count - 1].width += x; wide += x; shift(later, x) }
        for position in [CTRubyPosition.before, .after] {
            guard let text = ruby.texts[position], !text.isEmpty else { continue }
            var line = ruby.line(text, like: model, scale: 1)
            if ruby.fits, line.width > wide, wide > 0 { line = ruby.line(text, like: model, scale: wide / line.width) }
            let reach = (line.runs.first?.font.size ?? 0) / 2, over = line.width - wide
            if over > 1e-6 {  // what can't reach over the neighbors pushes the letters apart
                let kept = min(over, (left ? reach : 0) + (right ? reach : 0)), count = base.reduce(0) { $0 + $1.glyphs.count }, share = (over - kept) / CGFloat(count)
                var done: CGFloat = 0
                for run in base { for i in run.glyphs.indices { run.positions[i].x += (done + 0.5) * share; run.advances[i].width += share; done += 1 } }
                shift(later, over - kept); wide += over - kept
            }
            let free = wide - line.width
            var x: CGFloat
            if free < -1e-6 { x = left && right ? free / 2 : left ? free : 0 } else {
                switch ruby.alignment {
                case .start: x = isRightToLeft ? free : 0
                case .end: x = isRightToLeft ? 0 : free
                case .lineEdge where atStart != atEnd: x = atStart ? 0 : free
                case .distributeLetter, .distributeSpace:
                    let count = line.runs.reduce(0) { $0 + $1.glyphs.count }, letters = ruby.alignment == .distributeLetter
                    x = letters && count > 0 ? free / CGFloat(2 * count) : 0
                    let gap = letters ? 2 * x : count > 1 ? free / CGFloat(count - 1) : 0
                    if count == 1 { x = free / 2 }
                    var done: CGFloat = 0
                    for run in line.runs { for i in run.glyphs.indices { run.positions[i].x += done * gap; done += 1 } }
                default: x = free / 2
                }
            }
            small.append(SmallLine(line: line, at: CGPoint(x: edge + x, y: position == .before ? up + line.descent : -down - line.ascent)))
            for run in base { if position == .before { run.ascent = max(run.ascent, up + line.ascent + line.descent) } else { run.descent = max(run.descent, down + line.ascent + line.descent) } }
        }
        // At the right of the text, its letters below one another, as Bopomofo is written.
        if let text = ruby.texts[.interCharacter], !text.isEmpty {
            let letters = text.map { ruby.line(String($0), like: model, scale: 1) }
            let high = letters.reduce(0) { $0 + $1.ascent + $1.descent }, column = letters.map(\.width).max()!
            let scale = min(1, (up + down) / high)
            var y = (up - down) / 2 + high * scale / 2
            for letter in scale < 1 ? text.map({ ruby.line(String($0), like: model, scale: scale) }) : letters {
                y -= letter.ascent
                small.append(SmallLine(line: letter, at: CGPoint(x: edge + wide + (column * scale - letter.width) / 2, y: y)))
                y -= letter.descent
            }
            widen(column * scale)
        }
        if let text = ruby.texts[.inline], !text.isEmpty {  // follows the text and looks like it
            let line = ruby.line(text, like: model, scale: 1, plain: true)
            small.append(SmallLine(line: line, at: CGPoint(x: edge + wide, y: 0)))
            widen(line.width)
        }
        model.ruby = small.map { SmallLine(line: $0.line, at: CGPoint(x: $0.at.x - model.positions[0].x, y: $0.at.y)) }
    }
}
