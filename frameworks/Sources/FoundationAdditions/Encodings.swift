import Foundation

public struct StringEncodingDetectionOptionsKey: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let suggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionSuggestedEncodingsKey"), disallowedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionDisallowedEncodingsKey")
  public static let useOnlySuggestedEncodingsKey = Self(rawValue: "NSStringEncodingDetectionUseOnlySuggestedEncodingsKey"), allowLossyKey = Self(rawValue: "NSStringEncodingDetectionAllowLossyKey")
  public static let fromWindowsKey = Self(rawValue: "NSStringEncodingDetectionFromWindowsKey"), lossySubstitutionKey = Self(rawValue: "NSStringEncodingDetectionLossySubstitutionKey")
  public static let likelyLanguageKey = Self(rawValue: "NSStringEncodingDetectionLikelyLanguageKey")
}

extension NSString {
  /// Which encoding a text is likely in: what its first bytes say, UTF-8 if it is valid, the suggested ones, and else Windows' Latin letters.
  /// 0 when none fits.
  public class func stringEncoding(for data: Data, encodingOptions options: [StringEncodingDetectionOptionsKey: Any]? = nil,
                                   convertedString: UnsafeMutablePointer<NSString?>?, usedLossyConversion: UnsafeMutablePointer<ObjCBool>?) -> UInt {
    func encodings(_ key: StringEncodingDetectionOptionsKey) -> [String.Encoding] {
      ((options?[key] as? [Any]) ?? []).compactMap { ($0 as? UInt ?? ($0 as? NSNumber)?.uintValue).map(String.Encoding.init(rawValue:)) }
    }
    let start = [UInt8](data.prefix(4)), suggested = encodings(.suggestedEncodingsKey), banned = encodings(.disallowedEncodingsKey)
    let only = options?[.useOnlySuggestedEncodingsKey] as? Bool ?? false
    var marked: [String.Encoding] = []
    if start.starts(with: [0xEF, 0xBB, 0xBF]) { marked = [.utf8] }
    else if start == [0xFF, 0xFE, 0, 0] || start == [0, 0, 0xFE, 0xFF] { marked = [.utf32] }
    else if start.starts(with: [0xFF, 0xFE]) || start.starts(with: [0xFE, 0xFF]) { marked = [.utf16] }
    let candidates = only ? suggested : marked + [.utf8] + suggested + [.windowsCP1252, .isoLatin1]
    usedLossyConversion?.pointee = false
    for encoding in candidates where !banned.contains(encoding) {
      guard let text = String(data: data, encoding: encoding) else { continue }
      convertedString?.pointee = NSString(string: text)
      return encoding.rawValue
    }
    convertedString?.pointee = nil
    return 0
  }
}
