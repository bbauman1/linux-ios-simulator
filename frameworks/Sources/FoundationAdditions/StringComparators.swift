import Foundation

// The comparators for names, which Linux Foundation leaves out. Its comparator has the room for them: options, whether it is localized, the order.
// They know no language's own order: é sorts with e everywhere.
extension String.StandardComparator {
  /// Linux Foundation stops the program when it looks at the case or accents of letters outside ASCII. The one of scripts/build-foundation.sh doesn't.
  private static let isMended: Bool = {
    guard let data = try? FileHandle(forReadingAtPath: "/proc/self/maps")?.readToEnd(), let line = String(decoding: data, as: UTF8.self).split(separator: "\n").first(where: { $0.hasSuffix("/libFoundationEssentials.so") }) else { return false }
    return !line.contains("/lib/swift/linux/")
  }()
  private static func localized(_ options: String.CompareOptions) -> Self {
    precondition(MemoryLayout<Self>.size == 10 && MemoryLayout<String.CompareOptions>.size == 8)
    let options = isMended ? options : options.intersection([.numeric, .forcedOrdering])
    var comparator = lexical
    withUnsafeMutableBytes(of: &comparator) { $0.storeBytes(of: options.rawValue, as: UInt.self); $0.storeBytes(of: 1, toByteOffset: 8, as: UInt8.self) }
    return comparator
  }
  /// As the Files app sorts: numbers by value, and capitals as small letters.
  public static let localizedStandard = localized([.numeric, .caseInsensitive, .widthInsensitive, .diacriticInsensitive, .forcedOrdering])
  public static let localized = localized([.caseInsensitive, .diacriticInsensitive, .forcedOrdering])
}
extension SortComparator where Self == String.StandardComparator {
  public static var localizedStandard: Self { String.StandardComparator.localizedStandard }
  public static var localized: Self { String.StandardComparator.localized }
}
