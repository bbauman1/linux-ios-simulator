import Foundation

// `.localizedStandard` and `.localized` for sorting. Linux Foundation's own comparator for strings has `.lexical` only, and can't be
// extended with them, so they belong to a comparator of their own here.
public struct LocalizedStringOrder: SortComparator, Codable, Sendable {
  public var order = SortOrder.forward
  let isStandard: Bool
  public func compare(_ a: String, _ b: String) -> ComparisonResult {
    let r = isStandard ? a.localizedStandardCompare(b) : a.localizedCompare(b)
    return order == .forward ? r : ComparisonResult(rawValue: -r.rawValue)!
  }
}
extension SortComparator where Self == LocalizedStringOrder {
  public static var localizedStandard: LocalizedStringOrder { .init(isStandard: true) }
  public static var localized: LocalizedStringOrder { .init(isStandard: false) }
}
public struct _LocalizedStandardText: Comparable {
  let text: String
  public static func < (a: Self, b: Self) -> Bool { a.text.localizedStandardCompare(b.text) == .orderedAscending }
}
public struct _LocalizedText: Comparable {
  let text: String
  public static func < (a: Self, b: Self) -> Bool { a.text.localizedCompare(b.text) == .orderedAscending }
}
extension String {
  public var _localizedStandardText: _LocalizedStandardText { .init(text: self) }
  public var _localizedText: _LocalizedText { .init(text: self) }
}
extension SortDescriptor {
  // Descriptors take any comparable value, so the comparator becomes part of the path.
  public init(_ keyPath: KeyPath<Compared, String>, comparator: LocalizedStringOrder) { self.init(keyPath, comparator: comparator, order: comparator.order) }
  public init(_ keyPath: KeyPath<Compared, String>, comparator: LocalizedStringOrder, order: SortOrder) {
    if comparator.isStandard { self.init(keyPath.appending(path: \._localizedStandardText), order: order) } else { self.init(keyPath.appending(path: \._localizedText), order: order) }
  }
}
