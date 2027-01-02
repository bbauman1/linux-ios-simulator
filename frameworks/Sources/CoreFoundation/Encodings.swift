import Foundation

public typealias CFStringEncoding = UInt32
public let kCFStringEncodingInvalidId: CFStringEncoding = 0xffff_ffff
public enum CFStringBuiltInEncodings: UInt32, Sendable {
  case macRoman = 0, windowsLatin1 = 0x0500, isoLatin1 = 0x0201, nextStepLatin = 0x0B01, ASCII = 0x0600, unicode = 0x0100, UTF8 = 0x0800_0100, nonLossyASCII = 0x0BFF
  case UTF16BE = 0x1000_0100, UTF16LE = 0x1400_0100, UTF32 = 0x0c00_0100, UTF32BE = 0x1800_0100, UTF32LE = 0x1c00_0100
  public static let UTF16 = CFStringBuiltInEncodings.unicode
}
public enum CFStringEncodings: CFIndex, Sendable {
  case macJapanese = 0x0001, macChineseTrad = 0x0002, macKorean = 0x0003, macArabic = 0x0004, macHebrew = 0x0005, macGreek = 0x0006, macCyrillic = 0x0007, macDevanagari = 0x0009, macGurmukhi = 0x000A, macGujarati = 0x000B, macOriya = 0x000C, macBengali = 0x000D, macTamil = 0x000E, macTelugu = 0x000F, macKannada = 0x0010, macMalayalam = 0x0011, macSinhalese = 0x0012, macBurmese = 0x0013, macKhmer = 0x0014, macThai = 0x0015, macLaotian = 0x0016, macGeorgian = 0x0017, macArmenian = 0x0018, macChineseSimp = 0x0019, macTibetan = 0x001A, macMongolian = 0x001B, macEthiopic = 0x001C, macCentralEurRoman = 0x001D, macVietnamese = 0x001E, macExtArabic = 0x001F
  case macSymbol = 0x0021, macDingbats = 0x0022, macTurkish = 0x0023, macCroatian = 0x0024, macIcelandic = 0x0025, macRomanian = 0x0026, macCeltic = 0x0027, macGaelic = 0x0028, macFarsi = 0x008C, macUkrainian = 0x0098, macInuit = 0x00EC, macVT100 = 0x00FC, macHFS = 0x00FF
  case isoLatin2 = 0x0202, isoLatin3 = 0x0203, isoLatin4 = 0x0204, isoLatinCyrillic = 0x0205, isoLatinArabic = 0x0206, isoLatinGreek = 0x0207, isoLatinHebrew = 0x0208, isoLatin5 = 0x0209, isoLatin6 = 0x020A, isoLatinThai = 0x020B, isoLatin7 = 0x020D, isoLatin8 = 0x020E, isoLatin9 = 0x020F, isoLatin10 = 0x0210
  case dosLatinUS = 0x0400, dosGreek = 0x0405, dosBalticRim = 0x0406
  case dosLatin1 = 0x0410, dosGreek1 = 0x0411, dosLatin2 = 0x0412, dosCyrillic = 0x0413, dosTurkish = 0x0414, dosPortuguese = 0x0415, dosIcelandic = 0x0416, dosHebrew = 0x0417, dosCanadianFrench = 0x0418, dosArabic = 0x0419, dosNordic = 0x041A, dosRussian = 0x041B, dosGreek2 = 0x041C, dosThai = 0x041D
  case dosJapanese = 0x0420, dosChineseSimplif = 0x0421, dosKorean = 0x0422, dosChineseTrad = 0x0423
  case windowsLatin2 = 0x0501, windowsCyrillic = 0x0502, windowsGreek = 0x0503, windowsLatin5 = 0x0504, windowsHebrew = 0x0505, windowsArabic = 0x0506, windowsBalticRim = 0x0507, windowsVietnamese = 0x0508, windowsKoreanJohab = 0x0510
  case ANSEL = 0x0601, JIS_X0201_76 = 0x0620, JIS_X0208_83 = 0x0621, JIS_X0208_90 = 0x0622, JIS_X0212_90 = 0x0623, JIS_C6226_78 = 0x0624, shiftJIS_X0213 = 0x0628, shiftJIS_X0213_MenKuTen = 0x0629
  case GB_2312_80 = 0x0630, GBK_95 = 0x0631, GB_18030_2000 = 0x0632, KSC_5601_87 = 0x0640, ksc_5601_92_Johab = 0x0641, CNS_11643_92_P1 = 0x0651, CNS_11643_92_P2 = 0x0652, CNS_11643_92_P3 = 0x0653
  case ISO_2022_JP = 0x0820, ISO_2022_JP_2 = 0x0821, ISO_2022_JP_1 = 0x0822, ISO_2022_JP_3 = 0x0823, ISO_2022_CN = 0x0830, ISO_2022_CN_EXT = 0x0831, ISO_2022_KR = 0x0840
  case EUC_JP = 0x0920, EUC_CN = 0x0930, EUC_TW = 0x0931, EUC_KR = 0x0940
  case shiftJIS = 0x0A01, KOI8_R = 0x0A02, big5 = 0x0A03, macRomanLatin1 = 0x0A04, HZ_GB_2312 = 0x0A05, big5_HKSCS_1999 = 0x0A06, VISCII = 0x0A07, KOI8_U = 0x0A08, big5_E = 0x0A09, UTF7_IMAP = 0x0A10
  case nextStepJapanese = 0x0B02, EBCDIC_US = 0x0C01, EBCDIC_CP037 = 0x0C02, UTF7 = 0x0400_0100
  public static var shiftJIS_X0213_00: CFStringEncodings { .shiftJIS_X0213 }
}
/// Core Foundation's number, Foundation's number if it has one of its own, and the names on the internet, the preferred one first.
private let encodings: [(cf: UInt32, foundation: String.Encoding?, names: [String])] = [
  (0x0800_0100, .utf8, ["utf-8", "utf8"]), (0x0600, .ascii, ["us-ascii", "ascii", "iso646-us"]), (0x0201, .isoLatin1, ["iso-8859-1", "latin1", "iso_8859-1", "l1"]), (0x0500, .windowsCP1252, ["windows-1252", "cp1252"]),
  (0x0100, .utf16, ["utf-16", "utf16", "ucs-2", "iso-10646-ucs-2"]), (0x1000_0100, .utf16BigEndian, ["utf-16be"]), (0x1400_0100, .utf16LittleEndian, ["utf-16le"]),
  (0x0c00_0100, .utf32, ["utf-32"]), (0x1800_0100, .utf32BigEndian, ["utf-32be"]), (0x1c00_0100, .utf32LittleEndian, ["utf-32le"]),
  (0, .macOSRoman, ["macintosh", "mac"]), (0x0B01, .nextstep, ["x-nextstep"]), (0x0BFF, .nonLossyASCII, []), (0x0202, .isoLatin2, ["iso-8859-2", "latin2"]),
  (0x0501, .windowsCP1250, ["windows-1250", "cp1250"]), (0x0502, .windowsCP1251, ["windows-1251", "cp1251"]), (0x0503, .windowsCP1253, ["windows-1253", "cp1253"]), (0x0504, .windowsCP1254, ["windows-1254", "cp1254"]),
  (0x0920, .japaneseEUC, ["euc-jp"]), (0x0A01, .shiftJIS, ["shift_jis", "sjis", "x-sjis"]), (0x0820, .iso2022JP, ["iso-2022-jp"]),
  (0x0205, nil, ["iso-8859-5", "cyrillic"]), (0x0207, nil, ["iso-8859-7", "greek"]), (0x0209, nil, ["iso-8859-9", "latin5"]), (0x020F, nil, ["iso-8859-15", "latin-9"]),
  (0x0632, nil, ["gb18030"]), (0x0631, nil, ["gbk"]), (0x0930, nil, ["gb2312", "euc-cn"]), (0x0931, nil, ["euc-tw"]), (0x0940, nil, ["euc-kr"]), (0x0A02, nil, ["koi8-r"]), (0x0A03, nil, ["big5"]),
]
public func CFStringConvertIANACharSetNameToEncoding(_ name: CFString!) -> CFStringEncoding {
  let wanted = (name as String? ?? "").lowercased(); return encodings.first { $0.names.contains(wanted) }?.cf ?? kCFStringEncodingInvalidId
}
public func CFStringConvertEncodingToIANACharSetName(_ encoding: CFStringEncoding) -> CFString! { (encodings.first { $0.cf == encoding }?.names.first).map { $0 as CFString } }
/// Encodings without a number in Foundation get this one with the highest bit set, as on Apple's systems.
public func CFStringConvertEncodingToNSStringEncoding(_ encoding: CFStringEncoding) -> UInt {
  guard encoding != kCFStringEncodingInvalidId else { return UInt(encoding) }
  return encodings.first { $0.cf == encoding }?.foundation?.rawValue ?? UInt(0x8000_0000 | encoding)
}
public func CFStringConvertNSStringEncodingToEncoding(_ encoding: UInt) -> CFStringEncoding {
  if let known = encodings.first(where: { $0.foundation?.rawValue == encoding }) { return known.cf }
  return encoding & 0x8000_0000 != 0 && encoding <= 0xffff_ffff ? UInt32(encoding) & 0x7fff_ffff : kCFStringEncodingInvalidId
}
public func CFStringIsEncodingAvailable(_ encoding: CFStringEncoding) -> Bool { encodings.contains { $0.cf == encoding && $0.foundation != nil } }
