import Foundation

public typealias CFStringEncoding = UInt32
public let kCFStringEncodingInvalidId: CFStringEncoding = 0xffff_ffff
public enum CFStringBuiltInEncodings: UInt32, Sendable {
  case macRoman = 0, windowsLatin1 = 0x0500, isoLatin1 = 0x0201, nextStepLatin = 0x0B01, ASCII = 0x0600, unicode = 0x0100, UTF8 = 0x0800_0100, nonLossyASCII = 0x0BFF
  case UTF16BE = 0x1000_0100, UTF16LE = 0x1400_0100, UTF32 = 0x0c00_0100, UTF32BE = 0x1800_0100, UTF32LE = 0x1c00_0100
  public static let UTF16 = CFStringBuiltInEncodings.unicode
}
public enum CFStringEncodings: CFIndex, Sendable {
  case isoLatin2 = 0x0202, isoLatinCyrillic = 0x0205, isoLatinGreek = 0x0207, isoLatin5 = 0x0209, isoLatin9 = 0x020F, windowsLatin2 = 0x0501, windowsCyrillic = 0x0502, windowsGreek = 0x0503, windowsLatin5 = 0x0504
  case GB_18030_2000 = 0x0632, GB_2312_80 = 0x0630, GBK_95 = 0x0631, ISO_2022_JP = 0x0820, EUC_JP = 0x0920, EUC_CN = 0x0930, EUC_TW = 0x0931, EUC_KR = 0x0940, shiftJIS = 0x0A01, KOI8_R = 0x0A02, big5 = 0x0A03, dosJapanese = 0x0420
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
