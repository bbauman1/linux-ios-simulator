/// Plurals for every way to look up and fill a text, from Swift and from Objective-C. Plurals.m calls these from NSBundle and NSString.

/// The "other" form of a plural, or nil if the key has none
@_cdecl("SIMPluralText")
func pluralText(_ key: NSString, _ table: NSString?, _ bundle: Bundle) -> Unmanaged<NSString>? {
  let key = key as String, table = table as String?
  guard Translations.pluralTable(table, bundle)?[key] is [String: Any] else { return nil }
  return .passRetained(Translations.plain(key, table, bundle, "") as NSString)
}
/// The format with the forms that fit the numbers. Its placeholders have positions. `count` arguments are known.
@_cdecl("SIMPluralFormat")
func pluralFormat(_ format: NSString, _ numbers: UnsafePointer<Double>, _ count: Int) -> Unmanaged<NSString>? {
  guard let (entry, language) = Translations.plural(format as String) else { return nil }
  var plural = PluralFormat(entry, (0..<count).map { .double(numbers[$0]) }, .current)
  plural.keepsPlaceholders = true; plural.language = language
  return .passRetained(plural.text as NSString)
}
