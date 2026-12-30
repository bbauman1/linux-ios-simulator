import CoreFoundation
import Foundation

// The names of glyphs, from a font's own 'post' table

/// The 258 names that every font can point to by number, in the order of the OpenType specification
private let standard = """
.notdef .null nonmarkingreturn space exclam quotedbl numbersign dollar percent ampersand quotesingle parenleft parenright asterisk plus comma hyphen period slash \
zero one two three four five six seven eight nine colon semicolon less equal greater question at \
A B C D E F G H I J K L M N O P Q R S T U V W X Y Z bracketleft backslash bracketright asciicircum underscore grave \
a b c d e f g h i j k l m n o p q r s t u v w x y z braceleft bar braceright asciitilde \
Adieresis Aring Ccedilla Eacute Ntilde Odieresis Udieresis aacute agrave acircumflex adieresis atilde aring ccedilla eacute egrave ecircumflex edieresis \
iacute igrave icircumflex idieresis ntilde oacute ograve ocircumflex odieresis otilde uacute ugrave ucircumflex udieresis \
dagger degree cent sterling section bullet paragraph germandbls registered copyright trademark acute dieresis notequal AE Oslash infinity plusminus lessequal greaterequal \
yen mu partialdiff summation product pi integral ordfeminine ordmasculine Omega ae oslash questiondown exclamdown logicalnot radical florin approxequal Delta \
guillemotleft guillemotright ellipsis nonbreakingspace Agrave Atilde Otilde OE oe endash emdash quotedblleft quotedblright quoteleft quoteright divide lozenge \
ydieresis Ydieresis fraction currency guilsinglleft guilsinglright fi fl daggerdbl periodcentered quotesinglbase quotedblbase perthousand \
Acircumflex Ecircumflex Aacute Edieresis Egrave Iacute Icircumflex Idieresis Igrave Oacute Ocircumflex apple Ograve Uacute Ucircumflex Ugrave \
dotlessi circumflex tilde macron breve dotaccent ring cedilla hungarumlaut ogonek caron Lslash lslash Scaron scaron Zcaron zcaron brokenbar Eth eth Yacute yacute \
Thorn thorn minus multiply onesuperior twosuperior threesuperior onehalf onequarter threequarters franc Gbreve gbreve Idotaccent Scedilla scedilla \
Cacute cacute Ccaron ccaron dcroat
""".split(separator: " ").map(String.init)

private let lock = NSLock()
private nonisolated(unsafe) var known: [String: [String]] = [:]

extension CGFont {
    /// Empty when the font has none, as one with PostScript outlines, whose names we don't read
    private var glyphNames: [String] {
        guard let key = postScriptName as String?, let table = table(for: 0x706F7374) as Data? else { return [] }
        if let names = lock.withLock({ known[key] }) { return names }
        let bytes = [UInt8](table)
        func word(_ at: Int) -> Int { at + 1 < bytes.count ? Int(bytes[at]) << 8 | Int(bytes[at + 1]) : 0 }
        var names: [String] = []
        switch word(0) << 16 | word(2) {
        case 0x10000: names = standard
        case 0x20000:
            let count = word(32)
            var own: [String] = [], at = 34 + 2 * count
            while at < bytes.count { let end = min(at + 1 + Int(bytes[at]), bytes.count); own.append(String(decoding: bytes[(at + 1)..<max(end, at + 1)], as: UTF8.self)); at = max(end, at + 1) }
            names = (0..<count).map { let i = word(34 + 2 * $0); return i < 258 ? standard[i] : i - 258 < own.count ? own[i - 258] : "" }
        default: break
        }
        lock.withLock { known[key] = names }
        return names
    }
    /// Only for fonts that the app brought along: nil for those of the system
    public func name(for glyph: CGGlyph) -> CFString? {
        let names = glyphNames
        return Int(glyph) < names.count && !names[Int(glyph)].isEmpty ? names[Int(glyph)] as NSString : nil
    }
    /// 0 for a name that the font doesn't have. With a font of the system, names of a single letter are found.
    public func getGlyphWithGlyphName(name: CFString) -> CGGlyph {
        let name = name as String
        if let i = glyphNames.firstIndex(of: name) { return CGGlyph(i) }
        guard glyphNames.isEmpty, name.utf16.count == 1, let letter = name.utf16.first else { return 0 }
        return glyph(for: letter)
    }
}
