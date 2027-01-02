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

/// The 391 names that a font with PostScript outlines can point to by number, in the order of Adobe's Technical Note 5176
private let standardPostScript = """
.notdef space exclam quotedbl numbersign dollar percent ampersand quoteright parenleft parenright asterisk plus comma hyphen period slash zero one two \
three four five six seven eight nine colon semicolon less equal greater question at A B C D E F G H I J K L M N O P Q R S T U V W X Y Z bracketleft \
backslash bracketright asciicircum underscore quoteleft a b c d e f g h i j k l m n o p q r s t u v w x y z braceleft bar braceright asciitilde \
exclamdown cent sterling fraction yen florin section currency quotesingle quotedblleft guillemotleft guilsinglleft guilsinglright fi fl endash dagger \
daggerdbl periodcentered paragraph bullet quotesinglbase quotedblbase quotedblright guillemotright ellipsis perthousand questiondown grave acute \
circumflex tilde macron breve dotaccent dieresis ring cedilla hungarumlaut ogonek caron emdash AE ordfeminine Lslash Oslash OE ordmasculine ae \
dotlessi lslash oslash oe germandbls onesuperior logicalnot mu trademark Eth onehalf plusminus Thorn onequarter divide brokenbar degree thorn \
threequarters twosuperior registered minus eth multiply threesuperior copyright Aacute Acircumflex Adieresis Agrave Aring Atilde Ccedilla Eacute \
Ecircumflex Edieresis Egrave Iacute Icircumflex Idieresis Igrave Ntilde Oacute Ocircumflex Odieresis Ograve Otilde Scaron Uacute Ucircumflex Udieresis \
Ugrave Yacute Ydieresis Zcaron aacute acircumflex adieresis agrave aring atilde ccedilla eacute ecircumflex edieresis egrave iacute icircumflex \
idieresis igrave ntilde oacute ocircumflex odieresis ograve otilde scaron uacute ucircumflex udieresis ugrave yacute ydieresis zcaron exclamsmall \
Hungarumlautsmall dollaroldstyle dollarsuperior ampersandsmall Acutesmall parenleftsuperior parenrightsuperior twodotenleader onedotenleader \
zerooldstyle oneoldstyle twooldstyle threeoldstyle fouroldstyle fiveoldstyle sixoldstyle sevenoldstyle eightoldstyle nineoldstyle commasuperior \
threequartersemdash periodsuperior questionsmall asuperior bsuperior centsuperior dsuperior esuperior isuperior lsuperior msuperior nsuperior \
osuperior rsuperior ssuperior tsuperior ff ffi ffl parenleftinferior parenrightinferior Circumflexsmall hyphensuperior Gravesmall Asmall Bsmall Csmall \
Dsmall Esmall Fsmall Gsmall Hsmall Ismall Jsmall Ksmall Lsmall Msmall Nsmall Osmall Psmall Qsmall Rsmall Ssmall Tsmall Usmall Vsmall Wsmall Xsmall \
Ysmall Zsmall colonmonetary onefitted rupiah Tildesmall exclamdownsmall centoldstyle Lslashsmall Scaronsmall Zcaronsmall Dieresissmall Brevesmall \
Caronsmall Dotaccentsmall Macronsmall figuredash hypheninferior Ogoneksmall Ringsmall Cedillasmall questiondownsmall oneeighth threeeighths \
fiveeighths seveneighths onethird twothirds zerosuperior foursuperior fivesuperior sixsuperior sevensuperior eightsuperior ninesuperior zeroinferior \
oneinferior twoinferior threeinferior fourinferior fiveinferior sixinferior seveninferior eightinferior nineinferior centinferior dollarinferior \
periodinferior commainferior Agravesmall Aacutesmall Acircumflexsmall Atildesmall Adieresissmall Aringsmall AEsmall Ccedillasmall Egravesmall \
Eacutesmall Ecircumflexsmall Edieresissmall Igravesmall Iacutesmall Icircumflexsmall Idieresissmall Ethsmall Ntildesmall Ogravesmall Oacutesmall \
Ocircumflexsmall Otildesmall Odieresissmall OEsmall Oslashsmall Ugravesmall Uacutesmall Ucircumflexsmall Udieresissmall Yacutesmall Thornsmall \
Ydieresissmall 001.000 001.001 001.002 001.003 Black Bold Book Light Medium Regular Roman Semibold
""".split(separator: " ").map(String.init)

/// Reads the names from a 'CFF ' table: a list of numbers, one for each glyph, that stand for a standard name or one of the font's own
private struct PostScriptNames {
    let bytes: [UInt8]
    func byte(_ at: Int) -> Int { bytes.indices.contains(at) ? Int(bytes[at]) : 0 }
    func number(_ at: Int, _ size: Int) -> Int { (0..<size).reduce(0) { $0 << 8 | byte(at + $1) } }
    /// The places of the entries of an index, and where it ends
    func index(_ at: Int) -> (entries: [Range<Int>], end: Int) {
        let count = number(at, 2), size = byte(at + 2)
        guard count > 0, (1...4).contains(size), at + 3 + (count + 1) * size <= bytes.count else { return ([], at + 2) }
        let base = at + 2 + (count + 1) * size
        let ends = (0...count).map { min(base + number(at + 3 + $0 * size, size), bytes.count) }
        return (zip(ends, ends.dropFirst()).map { $0..<max($0, $1) }, ends[count])
    }
    /// The whole numbers that a dictionary has for its operators
    func dictionary(_ range: Range<Int>) -> [Int: [Int]] {
        var result: [Int: [Int]] = [:], values: [Int] = [], at = range.lowerBound
        while at < range.upperBound {
            let first = byte(at)
            at += 1
            switch first {
            case 0...21:
                var key = first
                if first == 12 { key = 1200 + byte(at); at += 1 }
                result[key] = values
                values = []
            case 28: values.append(Int(Int16(truncatingIfNeeded: number(at, 2)))); at += 2
            case 29: values.append(Int(Int32(truncatingIfNeeded: number(at, 4)))); at += 4
            case 30:
                // A fraction, which ends with a half byte of 15. Nothing here needs its value.
                while at < range.upperBound, byte(at) & 15 != 15, byte(at) >> 4 != 15 { at += 1 }
                at += 1
                values.append(0)
            case 32...246: values.append(first - 139)
            case 247...250: values.append((first - 247) * 256 + byte(at) + 108); at += 1
            case 251...254: values.append(-(first - 251) * 256 - byte(at) - 108); at += 1
            default: break
            }
        }
        return result
    }
    var names: [String] {
        let fonts = index(byte(2)), tops = index(fonts.end), strings = index(tops.end)
        guard let top = tops.entries.first.map(dictionary), top[1230] == nil, let outlines = top[17]?.last else { return [] }
        let count = index(outlines).entries.count, charset = top[15]?.last ?? 0
        // 0 to 2 stand for fixed lists. Only the first is used in practice: the standard names in their order.
        guard charset > 2 else { return charset == 0 ? Array(standardPostScript.prefix(min(count, 229))) : [] }
        var ids = [0], at = charset + 1
        switch byte(charset) {
        case 0: while ids.count < count, at < bytes.count { ids.append(number(at, 2)); at += 2 }
        case let format where format == 1 || format == 2:
            while ids.count < count, at < bytes.count {
                let first = number(at, 2), more = number(at + 2, format)
                ids += first...(first + min(more, count - ids.count - 1))
                at += 2 + format
            }
        default: return []
        }
        return ids.map { id in
            if id < standardPostScript.count { return standardPostScript[id] }
            let own = id - standardPostScript.count
            return own < strings.entries.count ? String(decoding: bytes[strings.entries[own]], as: UTF8.self) : ""
        }
    }
}

private let lock = NSLock()
private nonisolated(unsafe) var known: [String: [String]] = [:]

extension CGFont {
    /// Empty when the font has none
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
        default: if let outlines = self.table(for: 0x43464620) as Data? { names = PostScriptNames(bytes: [UInt8](outlines)).names }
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
