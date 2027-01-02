import CoreText
import Foundation

let all = CFRange(location: 0, length: 0)
let system = CTFontCreateUIFontForLanguage(.system, 17, nil)!
func text(_ s: String, _ more: [CFString: Any] = [:]) -> CFAttributedString {
    var attributes: [CFString: Any] = [kCTFontAttributeName: system]
    attributes.merge(more) { $1 }
    return CFAttributedStringCreate(nil, s as CFString, attributes as CFDictionary)!
}
func line(_ s: String, _ more: [CFString: Any] = [:]) -> CTLine { CTLineCreateWithAttributedString(text(s, more)) }
func runs(_ line: CTLine) -> [CTRun] { CTLineGetGlyphRuns(line) as! [CTRun] }
func width(_ line: CTLine) -> Double { CTLineGetTypographicBounds(line, nil, nil, nil) }
func near(_ a: Double, _ b: Double, _ name: String) { near(a, b, 0.01, name) }
func near(_ a: Double, _ b: Double, _ tolerance: Double, _ name: String) { check(abs(a - b) <= tolerance, "\(name): \(a), expected \(b)") }

@main struct CoreTextTests {
    static func main() throws {
        fonts(); try manager(); attributed(); positions(); breaking(); frames(); drawing(); ruby()
        finish("CoreText")
    }

    static func fonts() {
        let bold = CTFontCreateUIFontForLanguage(.emphasizedSystem, 20, nil)!
        same(CTFontGetSize(bold), 20, "size"); check(CTFontGetSymbolicTraits(bold).contains(.traitBold), "bold")
        near(((CTFontCopyTraits(bold) as NSDictionary)[kCTFontWeightTrait] as! NSNumber).doubleValue, 0.4, 0.001, "weight trait")
        var glyphs: [CGGlyph] = [0, 0], advances = [CGSize.zero, .zero]
        check(CTFontGetGlyphsForCharacters(bold, Array("Hi".utf16), &glyphs, 2) && glyphs[0] != 0 && glyphs[1] != 0, "glyphs")
        near(CTFontGetAdvancesForGlyphs(bold, .default, glyphs, &advances, 2), Double(advances[0].width + advances[1].width), "advances")
        let box = CTFontGetBoundingRectsForGlyphs(bold, .default, glyphs, nil, 1)
        near(Double(box.minY), 0, 0.1, "on the baseline"); near(Double(box.height), Double(CTFontGetCapHeight(bold)), 0.2, "y goes up")
        near(Double(CTFontCreatePathForGlyph(bold, glyphs[0], nil)!.boundingBoxOfPath.minY), 0, 0.1, "path")
        var twice = CGAffineTransform(scaleX: 2, y: 2)
        near(Double(CTFontCreatePathForGlyph(bold, glyphs[0], &twice)!.boundingBoxOfPath.height), Double(box.height) * 2, 0.1, "path with a matrix")
        var space: [CGGlyph] = [0]; _ = CTFontGetGlyphsForCharacters(bold, [32], &space, 1); check(CTFontCreatePathForGlyph(bold, space[0], nil) == nil, "a space has no path")
        let known = CTFontCopyCharacterSet(bold) as CharacterSet; check(known.contains("H") && known.contains("é") && known.contains(" ") && !known.contains("\u{E123}") && !known.contains("\u{2A6DE}"), "the characters of a font")
        let bigger = CTFontCreateCopyWithAttributes(bold, 24, nil, nil)
        same(CTFontGetSize(bigger), 24, "copy"); check(CTFontGetSymbolicTraits(bigger).contains(.traitBold), "copy stays bold")
        check(CTFontGetSymbolicTraits(CTFontCreateForString(system, "\u{1F600}" as CFString, CFRange(location: 0, length: 2))).contains(.traitColorGlyphs), "font for emoji")
        check(CTFontCreateForString(system, "abc" as CFString, CFRange(location: 0, length: 3)) === system, "font for letters")
        let italic = CTFontCreateCopyWithSymbolicTraits(system, 0, nil, .traitItalic, .traitItalic)!
        check(CTFontGetSymbolicTraits(italic).contains(.traitItalic) && !CTFontGetSymbolicTraits(italic).contains(.traitBold), "italic")
        let heavier = CTFontCreateCopyWithAttributes(system, 0, nil, CTFontDescriptorCreateWithAttributes([kCTFontTraitsAttribute: [kCTFontWeightTrait: 0.4]] as CFDictionary))
        same(CTFontGetSize(heavier), 17, "size kept"); check(CTFontGetSymbolicTraits(heavier).contains(.traitBold), "weight from a descriptor")
        check(CTFontGetSymbolicTraits(CTFontCreateUIFontForLanguage(.userFixedPitch, 12, nil)!).contains(.traitMonoSpace), "monospaced")
        check(CTFontGetSize(CTFontCreateWithName("NoSuchFont-Bold" as CFString, 0, nil)) == 12, "unknown names give some font, and 0 means 12")
        same(CFGetTypeID(system), CTFontGetTypeID(), "type"); same(CFGetTypeID("a" as CFString), CFStringGetTypeID(), "type of a string")
        check(CTFontCopyFontDescriptor(bold).isEqual(CTFontCopyFontDescriptor(bold)), "descriptors are equal")
        same(CTFontCreateWithFontDescriptor(CTFontCopyFontDescriptor(bold), 0, nil), bold, "there and back")
        let faces = CTFontDescriptorCreateMatchingFontDescriptors(CTFontDescriptorCreateWithAttributes([kCTFontFamilyNameAttribute: "DejaVu Serif"] as CFDictionary), nil) as? [CTFontDescriptor]
        check((CTFontManagerCopyAvailableFontFamilyNames() as? [String])?.contains("DejaVu Serif") == true, "families")
        check((CTFontManagerCopyAvailablePostScriptNames() as? [String])?.contains("DejaVuSerif-Bold") == true, "names of faces")
        if let faces { check(faces.contains { CTFontDescriptorCopyAttribute($0, kCTFontNameAttribute) as? String == "DejaVuSerif-Bold" }, "faces of a family") }
    }

    static func manager() throws {
        let path = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono-Bold.ttf"
        guard FileManager.default.fileExists(atPath: path) else { print("fonts-dejavu is not installed: the font manager goes untested"); return }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("other-\(getpid()).ttf")
        try FileManager.default.copyItem(at: URL(fileURLWithPath: path), to: copy); defer { try? FileManager.default.removeItem(at: copy) }
        let url = URL(fileURLWithPath: path) as CFURL
        var error: Unmanaged<CFError>?
        check(CTFontManagerRegisterFontsForURL(url, .process, &error) && error == nil, "register")
        check(!CTFontManagerRegisterFontsForURL(url, .process, &error), "twice")
        let first = error!.takeRetainedValue()
        same(CFErrorGetDomain(first), kCTFontManagerErrorDomain, "domain"); same(CFErrorGetCode(first), CTFontManagerError.alreadyRegistered.rawValue, "already registered")
        check(!CTFontManagerRegisterFontsForURL(copy as CFURL, .process, &error), "same name"); same(CFErrorGetCode(error!.takeRetainedValue()), CTFontManagerError.duplicatedName.rawValue, "duplicated name")
        check(!CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "/etc/hostname") as CFURL, .process, &error), "no font"); same(CFErrorGetCode(error!.takeRetainedValue()), 103, "not a font")
        check(!CTFontManagerRegisterFontsForURL(URL(fileURLWithPath: "/nothing") as CFURL, .process, &error), "no file"); same(CFErrorGetCode(error!.takeRetainedValue()), 101, "no file")
        let font = CTFontCreateWithName("DejaVuSansMono-Bold" as CFString, 10, nil)
        same(CTFontCopyPostScriptName(font) as String, "DejaVuSansMono-Bold", "name"); same(CTFontGetUnitsPerEm(font), 2048, "units"); check(CTFontGetGlyphCount(font) > 3000, "glyph count")
        same(CTFontCopyFullName(font) as String, "DejaVu Sans Mono Bold", "full name")
        same((CTFontCopyTable(font, CTFontTableTag(kCTFontTableOS2), []) as Data?).map { Int($0[4]) << 8 | Int($0[5]) }, 700, "weight in the OS/2 table")
        let graphics = CGFont(CGDataProvider(url: url)!)!
        same(graphics.unitsPerEm, 2048, "CGFont"); same(graphics.postScriptName as String?, "DejaVuSansMono-Bold", "CGFont's name")
        same(CTFontCreateWithGraphicsFont(graphics, 10, nil, nil), font, "from a CGFont")
        check(CTFontManagerUnregisterFontsForURL(url, .process, nil) && CTFontManagerRegisterFontsForURL(url, .process, nil), "unregister, and register again")
        check(CGFont(CGDataProvider(data: Data([1, 2, 3]) as CFData)!) == nil, "CGFont from nonsense")
    }

    static func attributed() {
        let string = NSMutableAttributedString(attributedString: text("Hello red world  "))
        let red = CGColor(red: 1, green: 0, blue: 0, alpha: 1)
        string.addAttribute(NSAttributedString.Key(kCTForegroundColorAttributeName as String), value: red, range: NSRange(location: 6, length: 3))
        let l = CTLineCreateWithAttributedString(string), parts = runs(l)
        same(parts.count, 3, "runs"); same(CTLineGetGlyphCount(l), 17, "glyphs")
        var sum = 0.0, next = 0
        for run in parts {
            let range = CTRunGetStringRange(run); same(range.location, next, "runs follow each other"); next += range.length
            var at = CGPoint.zero; CTRunGetPositions(run, CFRange(location: 0, length: 1), &at); near(Double(at.x), sum, "position")
            sum += CTRunGetTypographicBounds(run, all, nil, nil, nil)
        }
        same(next, 17, "all characters"); near(sum, width(l), "width")
        check((CTRunGetAttributes(parts[1]) as NSDictionary)[kCTForegroundColorAttributeName] as! CGColor == red, "attributes")
        near(width(l) - CTLineGetTrailingWhitespaceWidth(l), width(line("Hello red world")), "trailing spaces")
        // The way C code goes through an array.
        let array = CTLineGetGlyphRuns(l)
        same(CTRunGetGlyphCount(unsafeBitCast(CFArrayGetValueAtIndex(array, 1), to: CTRun.self)), 3, "by pointer"); same(CFArrayGetCount(array), 3, "count")
        same(Array(UnsafeBufferPointer(start: CTRunGetStringIndicesPtr(parts[1])!, count: 3)), [6, 7, 8], "indices")
        near(width(line("abcd", [kCTKernAttributeName: 2])), width(line("abcd")) + 8, 0.5, "kern")

        let family = runs(line("ab \u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}!\n"))
        same(family.count, 3, "emoji have a run"); same(CTRunGetGlyphCount(family[1]), 1, "one glyph"); same(CTRunGetStringRange(family[1]).length, 8, "for 8 characters")
        check(CTFontGetSymbolicTraits((CTRunGetAttributes(family[1]) as NSDictionary)[kCTFontAttributeName] as! CTFont).contains(.traitColorGlyphs), "the run names its font")
        same(CTRunGetGlyphsPtr(family[2])![1], 0xFFFF, "a newline has no glyph")
        let hebrew = runs(line("abc \u{5D0}\u{5D1}\u{5D2} def"))
        same(hebrew.count, 3, "directions"); same(CTRunGetStatus(hebrew[1]), .rightToLeft, "right to left")
        var order = [0, 0, 0]; CTRunGetStringIndices(hebrew[1], all, &order); same(order, [6, 5, 4], "from left to right")

        var size: [CGFloat] = [30, 4, 50]
        size.withUnsafeMutableBytes { bytes in
            var calls = CTRunDelegateCallbacks(version: kCTRunDelegateCurrentVersion, dealloc: { _ in }, getAscent: { $0.load(as: CGFloat.self) },
                                               getDescent: { $0.load(fromByteOffset: 8, as: CGFloat.self) }, getWidth: { $0.load(fromByteOffset: 16, as: CGFloat.self) })
            let string = NSMutableAttributedString(attributedString: text("a\u{FFFC}b"))
            string.addAttribute(NSAttributedString.Key(kCTRunDelegateAttributeName as String), value: CTRunDelegateCreate(&calls, bytes.baseAddress)!, range: NSRange(location: 1, length: 1))
            let l = CTLineCreateWithAttributedString(string)
            var up: CGFloat = 0
            _ = CTLineGetTypographicBounds(l, &up, nil, nil)
            same(up, 30, "a delegate's ascent"); near(Double(CTLineGetOffsetForStringIndex(l, 2, nil) - CTLineGetOffsetForStringIndex(l, 1, nil)), 50, "a delegate's width")
        }
        check(width(line("")) == 0 && runs(line("")).isEmpty, "empty")
    }

    static func positions() {
        for s in ["Hello world", "\u{5E9}\u{5DC}\u{5D5}\u{5DD}", "a\u{1F600}b", "office"] {
            let l = line(s), units = Array(s.utf16), rtl = units[0] == 0x5E9
            var last = -1.0
            for i in 0...units.count where i == units.count || units[i] & 0xFC00 != 0xDC00 {
                let x = Double(CTLineGetOffsetForStringIndex(l, i, nil)), along = rtl ? width(l) - x : x
                check(along > last, "\(s): offsets grow"); last = along
                same(CTLineGetStringIndexForPosition(l, CGPoint(x: x + (rtl ? -0.5 : 0.5), y: 0)), i, "\(s): index at \(i)")
            }
            near(last, width(l), "\(s): the end")
        }
    }

    static func breaking() {
        let s = "The quick brown fox jumps over the lazy dog.\nNext paragraph, with a verylongwordthatcannotfit in it.", units = Array(s.utf16)
        let setter = CTTypesetterCreateWithAttributedString(text(s))
        var at = 0, lines: [String] = []
        while at < units.count {
            let count = CTTypesetterSuggestLineBreak(setter, at, 120)
            guard count > 0 else { check(false, "stuck"); return }
            let l = CTTypesetterCreateLine(setter, CFRange(location: at, length: count))
            check(width(l) - CTLineGetTrailingWhitespaceWidth(l) <= 120.01, "fits")
            lines.append(String(decoding: units[at..<at + count], as: UTF16.self)); at += count
        }
        same(lines.joined(), s, "nothing lost"); check(lines.contains { $0.hasSuffix("dog.\n") }, "ends at a newline"); same(lines[0], "The quick ", "first line")
        check(CTTypesetterSuggestClusterBreak(setter, 0, 120) > lines[0].utf16.count, "by character")

        let l = line("The quick brown fox"), dots = line("\u{2026}")
        for type in [CTLineTruncationType.start, .end, .middle] {
            let short = CTLineCreateTruncatedLine(l, 80, type, dots)!
            check(width(short) <= 80.01 && width(short) > 60, "truncated"); check(runs(short).count == (type == .middle ? 3 : 2), "truncated runs")
        }
        check(CTLineCreateTruncatedLine(l, 500, .end, dots) === l, "fits as it is"); check(CTLineCreateTruncatedLine(l, 1, .end, dots) == nil, "no room for the token")
        near(width(CTLineCreateJustifiedLine(l, 1, 200)!), 200, "justified")
        near(CTLineGetPenOffsetForFlush(l, 0.5, 200), (200 - width(l)) / 2, "centered")
    }

    static func frames() {
        var align = CTTextAlignment.center, gap: CGFloat = 5
        let style = withUnsafePointer(to: &align) { a in withUnsafePointer(to: &gap) { g in
            CTParagraphStyleCreate([CTParagraphStyleSetting(spec: .alignment, valueSize: 1, value: a), CTParagraphStyleSetting(spec: .lineSpacingAdjustment, valueSize: 8, value: g)], 2)
        } }
        var read = CTTextAlignment.left
        check(CTParagraphStyleGetValueForSpecifier(style, .alignment, 1, &read) && read == .center, "read a style")
        let setter = CTFramesetterCreateWithAttributedString(text("One two three four five six seven", [kCTParagraphStyleAttributeName: style]))
        var fit = CFRange()
        let size = CTFramesetterSuggestFrameSizeWithConstraints(setter, all, nil, CGSize(width: 100, height: CGFloat.greatestFiniteMagnitude), &fit)
        same(fit.length, 33, "all fits"); check(size.width <= 100 && size.height > 40, "size")
        let frame = CTFramesetterCreateFrame(setter, all, CGPath(rect: CGRect(x: 10, y: 20, width: 100, height: size.height), transform: nil), nil)
        let lines = CTFrameGetLines(frame) as! [CTLine]
        var origins = [CGPoint](repeating: .zero, count: lines.count); CTFrameGetLineOrigins(frame, all, &origins)
        check(lines.count > 1 && origins[0].y > origins[1].y, "from the top down")
        let l = lines[0]
        near(Double(origins[0].x), (100 - width(l) + CTLineGetTrailingWhitespaceWidth(l)) / 2, "centered")
        near(Double(origins[0].y - origins[1].y), Double(CTFontGetAscent(system) + CTFontGetDescent(system) + CTFontGetLeading(system)) + 5, 0.01, "line spacing")
        let low = CTFramesetterCreateFrame(setter, all, CGPath(rect: CGRect(x: 0, y: 0, width: 100, height: 25), transform: nil), nil)
        same((CTFrameGetLines(low) as NSArray).count, 1, "only what fits"); check(CTFrameGetVisibleStringRange(low).length < 33, "visible part")
    }

    static func drawing() {
        func ink(_ draw: (CGContext) -> Void) -> (left: Int, top: Int, right: Int, bottom: Int, color: [UInt8])? {
            let c = CGContext(data: nil, width: 100, height: 60, bitsPerComponent: 8, bytesPerRow: 400, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            draw(c)
            var found: (left: Int, top: Int, right: Int, bottom: Int, color: [UInt8])?
            for y in 0..<60 { for x in 0..<100 {
                let p = (0..<4).map { c.data!.load(fromByteOffset: y * 400 + x * 4 + $0, as: UInt8.self) }
                guard p[3] > 128 else { continue }
                found = found.map { (min($0.left, x), $0.top, max($0.right, x), y, p[3] == 255 ? p : $0.color) } ?? (x, y, x, y, p)
            } }
            return found
        }
        let big = CTFontCreateUIFontForLanguage(.emphasizedSystem, 40, nil)!, red = CGColor(red: 1, green: 0, blue: 0, alpha: 1)
        let letter = line("L", [kCTFontAttributeName: big, kCTForegroundColorAttributeName: red])
        let box = CTLineGetBoundsWithOptions(letter, .useGlyphPathBounds)
        guard let drawn = ink({ $0.textPosition = CGPoint(x: 20, y: 10); CTLineDraw(letter, $0) }) else { check(false, "nothing drawn"); return }
        // The baseline is 10 above the bottom, so it is 50 from the top.
        near(Double(drawn.bottom), 49, 1, "stands on the baseline"); near(Double(drawn.top), 50 - Double(box.maxY), 1.5, "upright"); near(Double(drawn.left), 20 + Double(box.minX), 1.5, "left edge")
        same(drawn.color, [255, 0, 0, 255], "color")
        let fromContext = line("L", [kCTFontAttributeName: big, kCTForegroundColorFromContextAttributeName: true])
        same(ink { $0.setFillColor(CGColor(red: 0, green: 0, blue: 1, alpha: 1)); $0.textPosition = CGPoint(x: 20, y: 10); CTLineDraw(fromContext, $0) }?.color, [0, 0, 255, 255], "the context's color")
        let under = ink { $0.textPosition = CGPoint(x: 20, y: 20); CTLineDraw(line("L", [kCTFontAttributeName: big, kCTUnderlineStyleAttributeName: CTUnderlineStyle.single.rawValue]), $0) }
        check(under!.bottom > 41, "underline")
        check(ink { $0.setTextDrawingMode(.invisible); CTLineDraw(letter, $0) } == nil, "invisible")
        var glyph: [CGGlyph] = [0]; _ = CTFontGetGlyphsForCharacters(big, [76], &glyph, 1)
        let same1 = ink { CTFontDrawGlyphs(big, glyph, [CGPoint(x: 20, y: 10)], 1, $0) }
        check(same1?.left == drawn.left && same1?.top == drawn.top, "glyphs land where lines do")
        let sentence = CTFramesetterCreateWithAttributedString(NSAttributedString(string: "A few words that fill three lines or four", attributes: [.init(kCTFontAttributeName as String): CTFontCreateWithName("Helvetica" as CFString, 100.3, nil)]))
        let room = CTFramesetterSuggestFrameSizeWithConstraints(sentence, CFRange(location: 0, length: 0), nil, CGSize(width: 700, height: 0), nil)
        let full = CTFramesetterCreateFrame(sentence, CFRange(location: 0, length: 0), CGPath(rect: CGRect(origin: .zero, size: room), transform: nil), nil)
        same(CTFrameGetVisibleStringRange(full).length, 41, "all of a text fits in the size that is suggested for it")
        check(ink { $0.textPosition = CGPoint(x: 20, y: 10); CTRunDraw(runs(fromContext)[0], $0, all) } != nil, "a run on its own")
    }

    static func ruby() {
        let big = CTFontCreateUIFontForLanguage(.system, 20, nil)!, half = CTFontCreateUIFontForLanguage(.system, 10, nil)!, name = kCTRubyAnnotationAttributeName
        func annotation(_ text: String, _ position: CTRubyPosition = .before, _ alignment: CTRubyAlignment = .center, _ overhang: CTRubyOverhang = .none, _ more: [String: Any] = [:]) -> CTRubyAnnotation {
            CTRubyAnnotationCreateWithAttributes(alignment, overhang, position, text as CFString, more as NSDictionary)
        }
        var texts: [Unmanaged<CFString>?] = [Unmanaged.passRetained("over" as CFString), nil, nil, Unmanaged.passRetained("beside" as CFString)]
        let two = CTRubyAnnotationCreateCopy(CTRubyAnnotationCreate(.end, .start, 0.4, &texts))
        check(CTRubyAnnotationGetAlignment(two) == .end && CTRubyAnnotationGetOverhang(two) == .start && CTRubyAnnotationGetSizeFactor(two) == 0.4, "what it was made with")
        check(CTRubyAnnotationGetTextForPosition(two, .before) as String? == "over" && CTRubyAnnotationGetTextForPosition(two, .after) == nil && CTRubyAnnotationGetTextForPosition(two, .inline) as String? == "beside", "texts")
        func bounds(_ line: CTLine) -> (up: Double, down: Double, wide: Double) {
            var a: CGFloat = 0, d: CGFloat = 0
            let w = CTLineGetTypographicBounds(line, &a, &d, nil)
            return (Double(a), Double(d), w)
        }
        func with(_ ruby: CTRubyAnnotation, _ text: String = "WWWW") -> CTLine { line(text, [kCTFontAttributeName: big, name: ruby]) }
        let bare = line("WWWW", [kCTFontAttributeName: big]), plain = bounds(bare), small = bounds(line("ii", [kCTFontAttributeName: half]))
        let over = bounds(with(annotation("ii"))), under = bounds(with(annotation("ii", .after)))
        near(over.up, plain.up + small.up + small.down, 0.3, "higher with text above"); near(over.down, plain.down, "not deeper"); near(over.wide, plain.wide, "as wide as its text")
        near(under.down, plain.down + small.up + small.down, 0.3, "deeper with text below"); near(under.up, plain.up, "not higher")
        near(bounds(with(annotation("MMMMMMMM"), "i")).wide, bounds(line("MMMMMMMM", [kCTFontAttributeName: CTFontCreateCopyWithAttributes(big, 10, nil, nil)])).wide, 0.3, "long ruby makes room for itself")
        near(bounds(with(annotation("MMMMMMMM", .before, .center, .none, [kCTRubyAnnotationScaleToFitAttributeName as String: true]), "WW")).wide, plain.wide / 2, 0.3, "or gets smaller")
        // Next to other text it may reach over that.
        func sentence(_ overhang: CTRubyOverhang) -> Double {
            let all = NSMutableAttributedString(string: "aaaiaaa", attributes: [.init(kCTFontAttributeName as String): big])
            all.addAttribute(.init(name as String), value: annotation("MMMM", .before, .center, overhang), range: NSRange(location: 3, length: 1))
            return bounds(CTLineCreateWithAttributedString(all)).wide
        }
        check(sentence(.auto) < sentence(.start) && sentence(.start) < sentence(.none), "reaches over its neighbors")
        near(sentence(.start), sentence(.end), "on either side")
        check(bounds(with(annotation("ii", .inline))).wide > plain.wide + 5 && bounds(with(annotation("ii", .interCharacter))).wide > plain.wide + 1, "beside the text")
        // Where it is drawn
        func ink(_ line: CTLine, _ rows: Range<Int>) -> (Int, Int)? {
            let c = CGContext(data: nil, width: 120, height: 60, bitsPerComponent: 8, bytesPerRow: 480, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
            c.textPosition = CGPoint(x: 10, y: 20); CTLineDraw(line, c)
            let found = (0..<120).filter { x in rows.contains { c.data!.load(fromByteOffset: $0 * 480 + x * 4 + 3, as: UInt8.self) > 90 } }
            return found.first.map { ($0, found.last!) }
        }
        let above = 0..<Int(40 - plain.up)
        func place(_ alignment: CTRubyAlignment) -> (Int, Int) { ink(with(annotation("MM", .before, alignment)), above) ?? (-99, -99) }
        check(ink(bare, above) == nil, "nothing above without ruby")
        let left = place(.start), middle = place(.center), right = place(.end), spread = place(.distributeSpace)
        check(left.0 > 0 && left.0 < middle.0 && middle.0 < right.0 && left.0 < 13, "start, center, end")
        near(Double(middle.0 + middle.1) / 2, 10 + plain.wide / 2, 1.5, "in the middle"); near(Double(right.1), 10 + plain.wide, 2.5, "at the end")
        check(abs(spread.0 - left.0) <= 1 && abs(spread.1 - right.1) <= 1, "spread over the text")
        check(ink(with(annotation("MM", .after)), Int(40 + plain.down)..<60) != nil, "drawn below")
    }
}
