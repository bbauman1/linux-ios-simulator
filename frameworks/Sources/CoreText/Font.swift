@_exported import CoreFoundation
@_exported import CoreGraphics
import Foundation
@_implementationOnly import SimRender

public let kNoGlyph: CGGlyph = 0xFFFF
func letGo(_ object: OpaquePointer) { sr_release(UnsafeMutableRawPointer(object)) }

public struct CTFontSymbolicTraits: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let traitItalic = Self(rawValue: 1), traitBold = Self(rawValue: 2), traitExpanded = Self(rawValue: 1 << 5), traitCondensed = Self(rawValue: 1 << 6)
    public static let traitMonoSpace = Self(rawValue: 1 << 10), traitVertical = Self(rawValue: 1 << 11), traitUIOptimized = Self(rawValue: 1 << 12), traitColorGlyphs = Self(rawValue: 1 << 13)
    public static let italicTrait = traitItalic, boldTrait = traitBold, monoSpaceTrait = traitMonoSpace, colorGlyphsTrait = traitColorGlyphs
}
public enum CTFontOrientation: UInt32, Sendable { case `default`, horizontal, vertical }
public enum CTFontUIFontType: UInt32, Sendable {
    case user, userFixedPitch, system, emphasizedSystem, smallSystem, smallEmphasizedSystem, miniSystem, miniEmphasizedSystem, views, application, label
}
public struct CTFontOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let preventAutoActivation = Self(rawValue: 1), preventAutoDownload = Self(rawValue: 2), preferSystemFont = Self(rawValue: 4)
}
public struct CTFontTableOptions: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
}

/// For fonts of other modules: a UIFont, say, can stand in an attributed string where Core Text looks for a CTFont.
public protocol _CTFontConvertible: Sendable { var _ctFont: CTFont { get } }

/// What the rewriter puts in place of `as? CTFont` and `as? [NSAttributedString.Key: Any]`.
public func _readCTFont(_ value: Any?) -> CTFont? { (value as? any _CTFontConvertible)?._ctFont }
public func _readAttributes(_ value: Any?) -> [NSAttributedString.Key: Any]? {
    if let all = value as? [NSAttributedString.Key: Any] { return all }
    return (value as? [String: Any]).map { Dictionary(uniqueKeysWithValues: $0.map { (NSAttributedString.Key($0.key), $0.value) }) }
}

public final class CTFont: NSObject, _CFTyped, _CTFontConvertible, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1001 }
    let ref: OpaquePointer
    let matrix: CGAffineTransform
    public var _ctFont: CTFont { self }

    init(taking ref: OpaquePointer, matrix: CGAffineTransform = .identity) { self.ref = ref; self.matrix = matrix }
    deinit { letGo(ref) }
    /// For uikit-bridge/ and swiftui/: from and to the renderer's font.
    public static func _sim(retaining ref: UnsafeMutableRawPointer) -> CTFont { sr_retain(ref); return CTFont(taking: OpaquePointer(ref)) }
    public var _simRef: UnsafeMutableRawPointer { UnsafeMutableRawPointer(ref) }

    /// For uikit-bridge/: the same font.
    public convenience init(_same font: CTFont) { sr_retain(font._simRef); self.init(taking: font.ref, matrix: font.matrix) }
    public convenience init(_ name: CFString, size: CGFloat) { let font = CTFontCreateWithName(name, size, nil); sr_retain(font._simRef); self.init(taking: font.ref) }
    public convenience init(_ descriptor: CTFontDescriptor, size: CGFloat) { let font = CTFontCreateWithFontDescriptor(descriptor, size, nil); sr_retain(font._simRef); self.init(taking: font.ref) }
    public convenience init(_ type: CTFontUIFontType, size: CGFloat, language: CFString? = nil) {
        let font = CTFontCreateUIFontForLanguage(type, size, language) ?? CTFontCreateUIFontForLanguage(.system, size, nil)!
        sr_retain(font._simRef); self.init(taking: font.ref)
    }

    // The renderer keeps the fonts it falls back to and returns the same one for the same request.
    private static let lock = NSLock()
    nonisolated(unsafe) private static var fallbacks: [OpaquePointer: CTFont] = [:]
    static func fallback(_ ref: OpaquePointer) -> CTFont {
        lock.withLock {
            if let known = fallbacks[ref] { return known }
            let made = CTFont._sim(retaining: UnsafeMutableRawPointer(ref)); fallbacks[ref] = made
            return made
        }
    }

    private func text(_ read: (OpaquePointer?, UnsafeMutablePointer<CChar>?, Int) -> Int) -> String {
        var bytes = [CChar](repeating: 0, count: read(ref, nil, 0) + 1)
        _ = read(ref, &bytes, bytes.count)
        return String(decoding: bytes.dropLast().map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }
    var postScriptName: String { text(sr_font_postscript_name) }
    var family: String { text(sr_font_family_name) }
    var style: String { postScriptName.contains("-") ? String(postScriptName.split(separator: "-").last ?? "Regular") : "Regular" }
    var metrics: SrFontMetrics { sr_font_metrics(ref) }
    var size: CGFloat { CGFloat(metrics.size) }
    var weight: Double { sr_font_weight(ref) }
    var isItalic: Bool { sr_font_is_italic(ref) }
    var isColor: Bool { postScriptName.contains("ColorEmoji") }
    var traits: CTFontSymbolicTraits {
        var result: CTFontSymbolicTraits = []
        if isItalic { result.insert(.traitItalic) }
        if weight >= 600 { result.insert(.traitBold) }
        if isColor { result.insert(.traitColorGlyphs) }
        var pair: [CGGlyph] = [0, 0], wide = [0.0, 0.0]
        if sr_font_glyphs(ref, Array("iW".utf16), &pair, 2) { sr_font_advances(ref, pair, &wide, 2); if abs(wide[0] - wide[1]) < 0.001 { result.insert(.traitMonoSpace) } }
        return result
    }
    var traitDictionary: [String: Any] {
        [kCTFontSymbolicTrait as String: NSNumber(value: traits.rawValue), kCTFontWeightTrait as String: NSNumber(value: Weight.trait(weight)),
         kCTFontWidthTrait as String: NSNumber(value: 0.0), kCTFontSlantTrait as String: NSNumber(value: isItalic ? 0.07 : 0.0)]
    }
    var descriptor: CTFontDescriptor {
        CTFontDescriptor([kCTFontNameAttribute as String: postScriptName, kCTFontFamilyNameAttribute as String: family, kCTFontSizeAttribute as String: NSNumber(value: Double(size)),
                          kCTFontStyleNameAttribute as String: style, kCTFontTraitsAttribute as String: traitDictionary as NSDictionary])
    }
    public override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? CTFont else { return false }
        return ref == other.ref || size == other.size && postScriptName == other.postScriptName && weight == other.weight && isItalic == other.isItalic && matrix == other.matrix
    }
    public override var hash: Int { postScriptName.hashValue ^ size.hashValue }
    public override var description: String { "<CTFont: \(postScriptName) \(size)>" }

    /// The box around a glyph's outline with y going up, or nil for a space.
    func box(_ glyph: CGGlyph) -> CGRect? {
        guard glyph != kNoGlyph, let shape = sr_font_copy_glyph_path(ref, glyph) else { return nil }
        defer { letGo(shape) }
        let r = sr_path_bounds(shape)
        var box = CGRect(x: r.origin.x, y: -r.origin.y - r.size.height, width: r.size.width, height: r.size.height)
        if box.width <= 0 || box.height <= 0 {
            guard isColor else { return nil }
            var glyph = glyph, wide = 0.0
            sr_font_advances(ref, &glyph, &wide, 1)
            box = CGRect(x: 0, y: -metrics.descent, width: wide, height: metrics.ascent + metrics.descent)
        }
        return box.applying(matrix)
    }
    func draw(_ glyphs: ArraySlice<CGGlyph>, _ positions: ArraySlice<CGPoint>, _ context: OpaquePointer) {
        if matrix != .identity {
            for (glyph, at) in zip(glyphs, positions) where glyph != kNoGlyph {
                sr_context_save(context)
                sr_context_translate(context, Double(at.x), -Double(at.y))
                sr_context_concat(context, SrAffine(a: Double(matrix.a), b: -Double(matrix.b), c: -Double(matrix.c), d: Double(matrix.d), tx: Double(matrix.tx), ty: -Double(matrix.ty)))
                var glyph = glyph, zero = SrPoint()
                sr_context_draw_glyphs(context, ref, &glyph, &zero, 1)
                sr_context_restore(context)
            }
            return
        }
        let shown = zip(glyphs, positions).filter { $0.0 != kNoGlyph }
        if !shown.isEmpty { sr_context_draw_glyphs(context, ref, shown.map(\.0), shown.map { SrPoint(x: Double($0.1.x), y: -Double($0.1.y)) }, Int32(shown.count)) }
    }
}

/// Core Text's -1...1 and the renderer's 100...900.
enum Weight {
    static let steps: [(trait: Double, weight: Double)] = [(-0.8, 100), (-0.6, 200), (-0.4, 300), (0, 400), (0.23, 500), (0.3, 600), (0.4, 700), (0.56, 800), (0.62, 900)]
    static func between(_ x: Double, _ from: ((trait: Double, weight: Double)) -> Double, _ to: ((trait: Double, weight: Double)) -> Double) -> Double {
        guard let high = steps.firstIndex(where: { from($0) >= x }) else { return to(steps[steps.count - 1]) }
        if high == 0 { return to(steps[0]) }
        let a = steps[high - 1], b = steps[high]
        return to(a) + (to(b) - to(a)) * (x - from(a)) / (from(b) - from(a))
    }
    static func renderer(_ trait: Double) -> Double { between(trait, \.trait, \.weight) }
    static func trait(_ weight: Double) -> Double { between(weight, \.weight, \.trait) }
    static let words: [(String, Double)] = [("ultralight", 100), ("thin", 200), ("light", 300), ("medium", 500), ("semibold", 600), ("demibold", 600), ("extrabold", 800), ("heavy", 800), ("black", 900), ("bold", 700)]
}

func number(_ value: Any?) -> Double? {
    switch value {
    case let v as NSNumber: v.doubleValue
    case let v as Double: v
    case let v as CGFloat: Double(v)
    case let v as Int: Double(v)
    case let v as UInt32: Double(v)
    default: nil
    }
}
private func named(_ name: String, _ size: CGFloat, _ matrix: CGAffineTransform) -> CTFont? {
    sr_font_create_postscript(name, Double(size)).map { CTFont(taking: $0, matrix: matrix) }
}
/// Core Text always returns some font, so an unknown name gives the system's, with the weight and slant that the name asks for.
private func anyFont(_ name: String, _ size: CGFloat, _ matrix: CGAffineTransform) -> CTFont {
    let size = size > 0 ? size : 12
    if let exact = named(name, size, matrix) { return exact }
    let low = name.lowercased(), family = name.split(separator: "-").first.map(String.init) ?? name
    let known = [name, family].first { (candidate: String) in sr_font_family_exists(candidate) }
    let weight = Weight.words.first { low.contains($0.0) }?.1 ?? 400
    let fallback = low.contains("mono") || low.hasPrefix("menlo") || low.hasPrefix("courier") ? "system-mono" : "system"
    return CTFont(taking: sr_font_create(known ?? fallback, Double(size), weight, low.contains("italic") || low.contains("oblique")), matrix: matrix)
}
private func value(_ matrix: UnsafePointer<CGAffineTransform>?) -> CGAffineTransform { matrix?.pointee ?? .identity }

public func CTFontGetTypeID() -> CFTypeID { CTFont._cfTypeID }
public func CTFontCreateWithName(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { anyFont(name as String, size, value(matrix)) }
public func CTFontCreateWithNameAndOptions(_ name: CFString, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ options: CTFontOptions) -> CTFont { CTFontCreateWithName(name, size, matrix) }
public func CTFontCreateWithFontDescriptor(_ descriptor: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?) -> CTFont { descriptor.font(size, value(matrix)) }
public func CTFontCreateWithFontDescriptorAndOptions(_ descriptor: CTFontDescriptor, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ options: CTFontOptions) -> CTFont { descriptor.font(size, value(matrix)) }
public func CTFontCreateWithGraphicsFont(_ font: CGFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ attributes: CTFontDescriptor?) -> CTFont {
    let made = anyFont(font.postScriptName! as String, size, value(matrix))
    return attributes.map { CTFontCreateCopyWithAttributes(made, size, matrix, $0) } ?? made
}
public func CTFontCopyGraphicsFont(_ font: CTFont, _ attributes: UnsafeMutablePointer<Unmanaged<CTFontDescriptor>?>?) -> CGFont {
    attributes?.pointee = Unmanaged.passRetained(font.descriptor)
    return CGFont(font.postScriptName as NSString)!
}
public func CTFontCreateUIFontForLanguage(_ type: CTFontUIFontType, _ size: CGFloat, _ language: CFString?) -> CTFont? {
    let small = type == .smallSystem || type == .smallEmphasizedSystem, mini = type == .miniSystem || type == .miniEmphasizedSystem
    let bold = type == .emphasizedSystem || type == .smallEmphasizedSystem || type == .miniEmphasizedSystem
    return CTFont(taking: sr_font_create(type == .userFixedPitch ? "system-mono" : "system", Double(size > 0 ? size : small ? 11 : mini ? 9 : 13), bold ? 700 : 400, false))
}
public func CTFontCreateCopyWithAttributes(_ font: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ attributes: CTFontDescriptor?) -> CTFont {
    let size = size > 0 ? size : font.size, matrix = matrix?.pointee ?? font.matrix
    // The list of fonts to fall back to is not followed, so asking for nothing but one gives the same font.
    let asked = (attributes?.attributes ?? [:]).filter { $0.key != kCTFontCascadeListAttribute as String && $0.key != kCTFontSizeAttribute as String }
    if asked.isEmpty {
        if size == font.size && matrix == font.matrix { return font }
        // Weights of the system's font share one name, so the name is not enough to find it again.
        if let same = named(font.postScriptName, size, matrix), same.weight == font.weight { return same }
        return CTFont(taking: sr_font_create(font.family, Double(size), font.weight, font.isItalic), matrix: matrix)
    }
    var all: [String: Any] = [kCTFontFamilyNameAttribute as String: font.family, kCTFontTraitsAttribute as String: font.traitDictionary as NSDictionary]
    for (key, value) in asked { all[key] = value }
    if let more = asked[kCTFontTraitsAttribute as String] as? NSDictionary {
        var traits = font.traitDictionary
        if more[kCTFontSymbolicTrait] != nil && more[kCTFontWeightTrait] == nil { traits[kCTFontWeightTrait as String] = nil }
        if more[kCTFontWeightTrait] != nil && more[kCTFontSymbolicTrait] == nil { traits[kCTFontSymbolicTrait as String] = NSNumber(value: font.traits.subtracting(.traitBold).rawValue) }
        more.enumerateKeysAndObjects(options: []) { key, value, _ in traits[key as! String] = value }
        all[kCTFontTraitsAttribute as String] = traits as NSDictionary
    }
    return CTFontDescriptor(all).font(size, matrix)
}
public func CTFontCreateCopyWithSymbolicTraits(_ font: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ value: CTFontSymbolicTraits, _ mask: CTFontSymbolicTraits) -> CTFont? {
    let wanted = font.traits.subtracting(mask).union(value.intersection(mask))
    let bold = wanted.contains(.traitBold)
    let weight = bold == font.traits.contains(.traitBold) ? font.weight : bold ? 700 : 400
    let family = wanted.contains(.traitMonoSpace) && !font.traits.contains(.traitMonoSpace) ? "system-mono" : font.family
    return CTFont(taking: sr_font_create(family, Double(size > 0 ? size : font.size), weight, wanted.contains(.traitItalic)), matrix: matrix?.pointee ?? font.matrix)
}
public func CTFontCreateCopyWithFamily(_ font: CTFont, _ size: CGFloat, _ matrix: UnsafePointer<CGAffineTransform>?, _ family: CFString) -> CTFont? {
    guard sr_font_family_exists(family as String) else { return nil }
    return CTFont(taking: sr_font_create(family as String, Double(size > 0 ? size : font.size), font.weight, font.isItalic), matrix: matrix?.pointee ?? font.matrix)
}
/// The font that draws the start of the range when `font` lacks its characters, or else `font`.
public func CTFontCreateForString(_ font: CTFont, _ string: CFString, _ range: CFRange) -> CTFont {
    let part = string.substring(with: NSRange(location: range.location, length: range.length))
    let line = CTLineCreateWithAttributedString(NSAttributedString(string: part, attributes: [NSAttributedString.Key(kCTFontAttributeName as String): font]))
    return line.runs.first { $0.range.location == 0 }?.font ?? font
}

public func CTFontGetSize(_ font: CTFont) -> CGFloat { font.size }
public func CTFontGetMatrix(_ font: CTFont) -> CGAffineTransform { font.matrix }
public func CTFontGetSymbolicTraits(_ font: CTFont) -> CTFontSymbolicTraits { font.traits }
public func CTFontCopyTraits(_ font: CTFont) -> CFDictionary { font.traitDictionary as NSDictionary }
public func CTFontCopyFontDescriptor(_ font: CTFont) -> CTFontDescriptor { font.descriptor }
public func CTFontCopyAttribute(_ font: CTFont, _ attribute: CFString) -> CFTypeRef? { CTFontDescriptorCopyAttribute(font.descriptor, attribute) }
public func CTFontCopyPostScriptName(_ font: CTFont) -> CFString { font.postScriptName as NSString }
public func CTFontCopyFamilyName(_ font: CTFont) -> CFString { font.family as NSString }
public func CTFontCopyFullName(_ font: CTFont) -> CFString { (font.style == "Regular" ? font.family : "\(font.family) \(font.style)") as NSString }
public func CTFontCopyDisplayName(_ font: CTFont) -> CFString { CTFontCopyFullName(font) }
public func CTFontCopyName(_ font: CTFont, _ key: CFString) -> CFString? {
    switch key {
    case kCTFontPostScriptNameKey: CTFontCopyPostScriptName(font)
    case kCTFontFamilyNameKey: CTFontCopyFamilyName(font)
    case kCTFontFullNameKey: CTFontCopyFullName(font)
    case kCTFontStyleNameKey: font.style as NSString
    default: nil
    }
}
public func CTFontGetAscent(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.ascent) }
public func CTFontGetDescent(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.descent) }
public func CTFontGetLeading(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.leading) }
public func CTFontGetCapHeight(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.cap_height) }
public func CTFontGetXHeight(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.x_height) }
public func CTFontGetSlantAngle(_ font: CTFont) -> CGFloat { font.isItalic ? -12 : 0 }
public func CTFontGetUnderlinePosition(_ font: CTFont) -> CGFloat { -CGFloat(font.metrics.underline_position) }
public func CTFontGetUnderlineThickness(_ font: CTFont) -> CGFloat { CGFloat(font.metrics.underline_thickness) }
/// Known for fonts that the app brought along. The system's report 1000 units, no glyph count and no tables.
public func CTFontGetUnitsPerEm(_ font: CTFont) -> UInt32 { UInt32(_SimFonts.shared.file(font.postScriptName)?.unitsPerEm ?? 1000) }
public func CTFontGetGlyphCount(_ font: CTFont) -> CFIndex { _SimFonts.shared.file(font.postScriptName)?.glyphCount ?? 0 }
public func CTFontCopyTable(_ font: CTFont, _ table: CTFontTableTag, _ options: CTFontTableOptions) -> CFData? { _SimFonts.shared.file(font.postScriptName)?.table(table).map { $0 as NSData } }
public func CTFontHasTable(_ font: CTFont, _ table: CTFontTableTag) -> Bool { _SimFonts.shared.file(font.postScriptName)?.table(table) != nil }

public func CTFontGetGlyphsForCharacters(_ font: CTFont, _ characters: UnsafePointer<UniChar>, _ glyphs: UnsafeMutablePointer<CGGlyph>, _ count: CFIndex) -> Bool { sr_font_glyphs(font.ref, characters, glyphs, Int32(count)) }
@discardableResult public func CTFontGetAdvancesForGlyphs(_ font: CTFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ advances: UnsafeMutablePointer<CGSize>?, _ count: CFIndex) -> Double {
    var all = [Double](repeating: 0, count: count)
    sr_font_advances(font.ref, glyphs, &all, Int32(count))
    for i in 0..<count { if glyphs[i] == kNoGlyph { all[i] = 0 }; advances?[i] = CGSize(width: all[i], height: 0) }
    return all.reduce(0, +)
}
@discardableResult public func CTFontGetBoundingRectsForGlyphs(_ font: CTFont, _ orientation: CTFontOrientation, _ glyphs: UnsafePointer<CGGlyph>, _ rects: UnsafeMutablePointer<CGRect>?, _ count: CFIndex) -> CGRect {
    var all: CGRect?
    for i in 0..<count {
        let box = font.box(glyphs[i])
        rects?[i] = box ?? .zero
        if let box { all = all.map { $0.union(box) } ?? box }
    }
    return all ?? .zero
}
/// Nil for a glyph without an outline, such as a space.
public func CTFontCreatePathForGlyph(_ font: CTFont, _ glyph: CGGlyph, _ matrix: UnsafePointer<CGAffineTransform>?) -> CGPath? {
    guard glyph != kNoGlyph, let shape = sr_font_copy_glyph_path(font.ref, glyph) else { return nil }
    defer { letGo(shape) }
    guard sr_path_bounds(shape).size.width > 0 else { return nil }
    let t = CGAffineTransform(scaleX: 1, y: -1).concatenating(font.matrix).concatenating(value(matrix))  // the renderer's y goes down
    return CGPath._sim(taking: UnsafeMutableRawPointer(sr_path_copy_transformed(shape, SrAffine(a: Double(t.a), b: Double(t.b), c: Double(t.c), d: Double(t.d), tx: Double(t.tx), ty: Double(t.ty)))))
}
public func CTFontDrawGlyphs(_ font: CTFont, _ glyphs: UnsafePointer<CGGlyph>, _ positions: UnsafePointer<CGPoint>, _ count: Int, _ context: CGContext) {
    let glyphs = Array(UnsafeBufferPointer(start: glyphs, count: count)), positions = Array(UnsafeBufferPointer(start: positions, count: count))
    context._simDrawText { font.draw(glyphs[...], positions[...], OpaquePointer($0)) }
}

// MARK: Descriptors

public final class CTFontDescriptor: NSObject, _CFTyped, @unchecked Sendable {
    public static var _cfTypeID: CFTypeID { 1002 }
    let attributes: [String: Any]
    init(_ attributes: [String: Any]) { self.attributes = attributes }
    init(_ attributes: CFDictionary) {
        var all: [String: Any] = [:]
        attributes.enumerateKeysAndObjects(options: []) { key, value, _ in if let key = key as? String { all[key] = value } }
        self.attributes = all
    }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CTFontDescriptor).map { ($0.attributes as NSDictionary).isEqual(to: attributes) } ?? false }
    public override var hash: Int { attributes.count }

    func font(_ size: CGFloat, _ matrix: CGAffineTransform) -> CTFont {
        let size = size > 0 ? size : number(attributes[kCTFontSizeAttribute as String]).map { CGFloat($0) } ?? 12
        let traits = attributes[kCTFontTraitsAttribute as String] as? NSDictionary
        let family = attributes[kCTFontFamilyNameAttribute as String] as? String, name = attributes[kCTFontNameAttribute as String] as? String
        let symbolic = CTFontSymbolicTraits(rawValue: UInt32(number(traits?[kCTFontSymbolicTrait]) ?? 0))
        let weight = number(traits?[kCTFontWeightTrait]).map(Weight.renderer)
        if let name {
            let font = anyFont(name, size, matrix)
            // The weights of the system's font share one name.
            guard font.weight != weight ?? font.weight, sr_font_create_postscript(name, Double(size)).map({ letGo($0); return false }) ?? true || font.family == family else { return font }
            return CTFont(taking: sr_font_create(font.family, Double(size), weight!, font.isItalic), matrix: matrix)
        }
        let style = (attributes[kCTFontStyleNameAttribute as String] as? String)?.lowercased() ?? ""
        let resolved = weight ?? (symbolic.contains(.traitBold) ? 700 : Weight.words.first { style.contains($0.0) }?.1 ?? 400)
        let known = family.flatMap { sr_font_family_exists($0) ? $0 : nil }
        return CTFont(taking: sr_font_create(known ?? (symbolic.contains(.traitMonoSpace) ? "system-mono" : "system"), Double(size),
                                             symbolic.contains(.traitBold) ? max(resolved, 600) : resolved, symbolic.contains(.traitItalic) || style.contains("italic")), matrix: matrix)
    }
}
public func CTFontDescriptorGetTypeID() -> CFTypeID { CTFontDescriptor._cfTypeID }
public func CTFontDescriptorCreateWithAttributes(_ attributes: CFDictionary) -> CTFontDescriptor { CTFontDescriptor(attributes) }
public func CTFontDescriptorCreateWithNameAndSize(_ name: CFString, _ size: CGFloat) -> CTFontDescriptor {
    CTFontDescriptor([kCTFontNameAttribute as String: name as String, kCTFontSizeAttribute as String: NSNumber(value: Double(size))])
}
public func CTFontDescriptorCreateCopyWithAttributes(_ original: CTFontDescriptor, _ attributes: CFDictionary) -> CTFontDescriptor {
    CTFontDescriptor(original.attributes.merging(CTFontDescriptor(attributes).attributes) { $1 })
}
/// The settings are kept with the descriptor, but not applied: the fonts drawn here have no such features by number.
public func CTFontDescriptorCreateCopyWithFeature(_ original: CTFontDescriptor, _ type: CFNumber, _ selector: CFNumber) -> CTFontDescriptor {
    let key = kCTFontFeatureSettingsAttribute as String
    let setting: NSDictionary = [kCTFontFeatureTypeIdentifierKey as String: type, kCTFontFeatureSelectorIdentifierKey as String: selector]
    return CTFontDescriptor(original.attributes.merging([key: (original.attributes[key] as? [Any] ?? []) + [setting]]) { $1 })
}
public func CTFontDescriptorCreateCopyWithSymbolicTraits(_ original: CTFontDescriptor, _ value: CTFontSymbolicTraits, _ mask: CTFontSymbolicTraits) -> CTFontDescriptor? {
    CTFontCreateCopyWithSymbolicTraits(original.font(0, .identity), 0, nil, value, mask)?.descriptor
}
public func CTFontDescriptorCopyAttributes(_ descriptor: CTFontDescriptor) -> CFDictionary { descriptor.attributes as NSDictionary }
/// What the descriptor was not told comes from the font that it finds.
public func CTFontDescriptorCopyAttribute(_ descriptor: CTFontDescriptor, _ attribute: CFString) -> CFTypeRef? {
    if let own = descriptor.attributes[attribute as String] { return own as AnyObject }
    return descriptor.font(0, .identity).descriptor.attributes[attribute as String].map { $0 as AnyObject }
}
/// Fonts that iOS would download from Apple aren't here, so only those that are installed are found.
@discardableResult public func CTFontDescriptorMatchFontDescriptorsWithProgressHandler(_ descriptors: CFArray, _ mandatory: CFSet?, _ progress: @escaping (CTFontDescriptorMatchingState, CFDictionary) -> Bool) -> Bool {
    nonisolated(unsafe) let progress = progress
    let found = ((descriptors as NSArray) as? [CTFontDescriptor] ?? []).map { CTFontDescriptorCreateMatchingFontDescriptors($0, mandatory).map { ($0 as NSArray).count > 0 } ?? false }
    DispatchQueue.global().async {
        let nothing = NSDictionary() as CFDictionary
        guard progress(.didBegin, nothing) else { return }
        _ = progress(!found.contains(false) ? .didMatch : .didFailWithError, nothing)
        _ = progress(.didFinish, nothing)
    }
    return true
}
/// One for each face of the family.
public func CTFontDescriptorCreateMatchingFontDescriptors(_ descriptor: CTFontDescriptor, _ mandatory: CFSet?) -> CFArray? {
    let family = descriptor.attributes[kCTFontFamilyNameAttribute as String] as? String
    if let family, !sr_font_family_exists(family) { return nil }
    if family == nil, let name = descriptor.attributes[kCTFontNameAttribute as String] as? String { return named(name, 12, .identity).map { [$0.descriptor] as NSArray } }
    var seen = Set<String>(), found: [CTFontDescriptor] = []
    for weight in stride(from: 100.0, through: 900, by: 100) {
        for italic in [false, true] {
            let font = CTFont(taking: sr_font_create(family ?? "system", 12, weight, italic))
            if seen.insert(font.postScriptName).inserted { found.append(named(font.postScriptName, 12, .identity)?.descriptor ?? font.descriptor) }
        }
    }
    return found as NSArray
}
public func CTFontDescriptorCreateMatchingFontDescriptor(_ descriptor: CTFontDescriptor, _ mandatory: CFSet?) -> CTFontDescriptor? { descriptor.font(0, .identity).descriptor }

// MARK: The font manager

public enum CTFontManagerScope: UInt32, Sendable { case none, process, persistent, session; public static let user = CTFontManagerScope.persistent }
public struct CTFontManagerError: Error, Hashable, RawRepresentable, CustomNSError, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static var errorDomain: String { kCTFontManagerErrorDomain as String }
    public var errorCode: Int { rawValue }
    public static let fileNotFound = Self(rawValue: 101), insufficientPermissions = Self(rawValue: 102), unrecognizedFormat = Self(rawValue: 103), invalidFontData = Self(rawValue: 104)
    public static let alreadyRegistered = Self(rawValue: 105), exceededResourceLimit = Self(rawValue: 106), assetNotFound = Self(rawValue: 107), notRegistered = Self(rawValue: 201)
    public static let inUse = Self(rawValue: 202), systemRequired = Self(rawValue: 203), registrationFailed = Self(rawValue: 301), missingEntitlement = Self(rawValue: 302)
    public static let insufficientInfo = Self(rawValue: 303), cancelledByUser = Self(rawValue: 304), duplicatedName = Self(rawValue: 305), invalidFilePath = Self(rawValue: 306), unsupportedScope = Self(rawValue: 307)
}
private final class Registered: @unchecked Sendable {
    static let shared = Registered()
    let lock = NSLock()
    var names: [String: URL?] = [:]
}
private func fail(_ error: CTFontManagerError, _ text: String, _ url: URL?, _ out: CFErrorPointer?) -> Bool {
    var info: [String: Any] = [NSLocalizedDescriptionKey: text]
    if let url { info[kCTFontManagerErrorFontURLsKey as String] = [url as NSURL] as NSArray }
    out?.pointee = Unmanaged.passRetained(NSError(domain: CTFontManagerError.errorDomain, code: error.rawValue, userInfo: info))
    return false
}
private func register(_ data: Data, _ url: URL?, _ error: CFErrorPointer?) -> Bool {
    guard let file = _SimFontFile(data) else { return fail(.unrecognizedFormat, "The file is not in a recognized format.", url, error) }
    let manager = Registered.shared
    manager.lock.lock(); defer { manager.lock.unlock() }
    if let known = manager.names[file.postScriptName] {
        return known == url ? fail(.alreadyRegistered, "The file has already been registered in the specified scope.", url, error)
            : fail(.duplicatedName, "The PostScript name \(file.postScriptName) is already in use.", url, error)
    }
    guard _SimFonts.shared.add(file) else { return fail(.invalidFontData, "The file contains invalid font data.", url, error) }
    manager.names[file.postScriptName] = url
    return true
}
@discardableResult public func CTFontManagerRegisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: CFErrorPointer?) -> Bool {
    guard let data = try? Data(contentsOf: url as URL) else { return fail(.fileNotFound, "The file does not exist at the specified URL.", url as URL, error) }
    return register(data, (url as URL).standardizedFileURL, error)
}
/// The renderer keeps the font, so text that already names it goes on using it.
@discardableResult public func CTFontManagerUnregisterFontsForURL(_ url: CFURL, _ scope: CTFontManagerScope, _ error: CFErrorPointer?) -> Bool {
    let url = (url as URL).standardizedFileURL, manager = Registered.shared
    manager.lock.lock(); defer { manager.lock.unlock() }
    guard let name = manager.names.first(where: { $0.value == url })?.key else { return fail(.notRegistered, "The file is not registered in the specified scope.", url, error) }
    manager.names[name] = nil
    return true
}
@discardableResult public func CTFontManagerRegisterGraphicsFont(_ font: CGFont, _ error: CFErrorPointer?) -> Bool {
    guard let file = _SimFonts.shared.file(font.postScriptName! as String) else { return fail(.alreadyRegistered, "The font is part of the system.", nil, error) }
    return register(file.data, nil, error)
}
@discardableResult public func CTFontManagerUnregisterGraphicsFont(_ font: CGFont, _ error: CFErrorPointer?) -> Bool {
    let manager = Registered.shared
    manager.lock.lock(); defer { manager.lock.unlock() }
    return manager.names.removeValue(forKey: font.postScriptName! as String) != nil || fail(.notRegistered, "The font is not registered.", nil, error)
}
public func CTFontManagerRegisterFontURLs(_ urls: CFArray, _ scope: CTFontManagerScope, _ enabled: Bool, _ handler: ((CFArray, Bool) -> Bool)?) {
    var errors: [NSError] = []
    for url in urls { var error: Unmanaged<CFError>?; if let url = url as? URL, !CTFontManagerRegisterFontsForURL(url as NSURL, scope, &error), let error { errors.append(error.takeRetainedValue()) } }
    _ = handler?(errors as NSArray, true)
}
public func CTFontManagerCreateFontDescriptorsFromURL(_ url: CFURL) -> CFArray? { (try? Data(contentsOf: url as URL)).flatMap { CTFontManagerCreateFontDescriptorFromData($0 as NSData) }.map { [$0] as NSArray } }
public func CTFontManagerCreateFontDescriptorFromData(_ data: CFData) -> CTFontDescriptor? {
    guard let file = _SimFontFile(data as Data), _SimFonts.shared.add(file) else { return nil }
    return named(file.postScriptName, 12, .identity)?.descriptor
}

public func CTFontManagerCopyAvailableFontFamilyNames() -> CFArray { _families() as NSArray }
private func _families() -> [String] {
    final class Names { var all: [String] = [] }
    let names = Names()
    sr_fonts_visit_families({ user, family in
        if let user, let family { Unmanaged<Names>.fromOpaque(user).takeUnretainedValue().all.append(String(cString: family)) }
    }, Unmanaged.passUnretained(names).toOpaque())
    return withExtendedLifetime(names) { names.all.sorted() }
}
/// The renderer gives the closest face to a weight, so asking for all of them finds each one.
public func CTFontManagerCopyAvailablePostScriptNames() -> CFArray {
    var found: Set<String> = []
    for family in _families() { for italic in [false, true] { for weight in stride(from: 100.0, through: 900, by: 100) {
        if let font = sr_font_create(family, 12, weight, italic) { found.insert(CTFont(taking: font).postScriptName) }
    } } }
    return found.sorted() as NSArray
}
