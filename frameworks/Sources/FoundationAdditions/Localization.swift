import Foundation

extension String {
  /// A string to look up in the app's translations, with the values that go into it.
  public struct LocalizationValue: ExpressibleByStringInterpolation, Equatable, Codable, Sendable {
    enum Argument: Equatable, Codable, Sendable { case text(String), int(Int64), unsigned(UInt64), double(Double) }
    /// The pieces between the values. The key is made from these.
    var format: String
    var arguments: [Argument]

    public init(_ value: String) { format = value; arguments = [] }
    public init(stringLiteral value: String) { self.init(value) }
    public init(stringInterpolation: StringInterpolation) {
      arguments = stringInterpolation.arguments
      format = stringInterpolation.arguments.isEmpty ? stringInterpolation.literal : stringInterpolation.format
    }

    public enum Placeholder: Hashable, Sendable {
      case int, uint, float, double, object
      var specifier: String { switch self { case .int: "%lld"; case .uint: "%llu"; case .float: "%f"; case .double: "%lf"; case .object: "%@" } }
    }
    public struct StringInterpolation: StringInterpolationProtocol, Sendable {
      var format = "", literal = "", arguments: [Argument] = []
      public init(literalCapacity: Int, interpolationCount: Int) {}
      public mutating func appendLiteral(_ text: String) { literal += text; format += text.replacingOccurrences(of: "%", with: "%%") }
      private mutating func add(_ specifier: String, _ argument: Argument) { format += specifier; arguments.append(argument) }

      /// A value that is filled in later, such as the number in "3 recipes"
      public mutating func appendInterpolation(placeholder: Placeholder) { format += placeholder.specifier; literal += placeholder.specifier }
      public mutating func appendInterpolation(placeholder: Placeholder, specifier: String) { format += specifier; literal += specifier }
      public mutating func appendInterpolation(_ value: String) { add("%@", .text(value)) }
      public mutating func appendInterpolation(_ value: Substring) { add("%@", .text(String(value))) }
      public mutating func appendInterpolation(_ value: Int) { add("%lld", .int(Int64(value))) }
      public mutating func appendInterpolation(_ value: Int8) { add("%d", .int(Int64(value))) }
      public mutating func appendInterpolation(_ value: Int16) { add("%d", .int(Int64(value))) }
      public mutating func appendInterpolation(_ value: Int32) { add("%d", .int(Int64(value))) }
      public mutating func appendInterpolation(_ value: Int64) { add("%lld", .int(value)) }
      public mutating func appendInterpolation(_ value: UInt) { add("%llu", .unsigned(UInt64(value))) }
      public mutating func appendInterpolation(_ value: UInt8) { add("%u", .unsigned(UInt64(value))) }
      public mutating func appendInterpolation(_ value: UInt16) { add("%u", .unsigned(UInt64(value))) }
      public mutating func appendInterpolation(_ value: UInt32) { add("%u", .unsigned(UInt64(value))) }
      public mutating func appendInterpolation(_ value: UInt64) { add("%llu", .unsigned(value)) }
      public mutating func appendInterpolation(_ value: Double) { add("%lf", .double(value)) }
      public mutating func appendInterpolation(_ value: Float) { add("%f", .double(Double(value))) }
      public mutating func appendInterpolation(_ value: CGFloat) { add("%lf", .double(Double(value))) }
      public mutating func appendInterpolation(_ value: AttributedString) { add("%@", .text(String(value.characters))) }
      public mutating func appendInterpolation(_ value: LocalizedStringResource) { add("%@", .text(String(localized: value))) }
      public mutating func appendInterpolation<S: FormatStyle>(_ value: S.FormatInput, format: S) where S.FormatOutput == String { add("%@", .text(format.format(value))) }
      public mutating func appendInterpolation<S: FormatStyle>(_ value: S.FormatInput, format: S) where S.FormatOutput == AttributedString {
        add("%@", .text(String(format.format(value).characters)))
      }
      public mutating func appendInterpolation(_ value: Int, specifier: String) { add(specifier, .int(Int64(value))) }
      public mutating func appendInterpolation(_ value: Double, specifier: String) { add(specifier, .double(value)) }
      public mutating func appendInterpolation<T: SignedInteger>(_ value: T, specifier: String) { add(specifier, .int(Int64(truncatingIfNeeded: value))) }
      public mutating func appendInterpolation<T: UnsignedInteger>(_ value: T, specifier: String) { add(specifier, .unsigned(UInt64(truncatingIfNeeded: value))) }
      public mutating func appendInterpolation<T: BinaryFloatingPoint>(_ value: T, specifier: String) { add(specifier, .double(Double(value))) }
      public mutating func appendInterpolation(_ value: String, specifier: String) { add(specifier, .text(value)) }
      @_disfavoredOverload
      public mutating func appendInterpolation<T>(_ value: T) { add("%@", .text(String(describing: value))) }
    }
  }

  public init(localized keyAndValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
    self = Translations.text(keyAndValue.format, keyAndValue, table, bundle ?? .main, locale)
  }
  public init(localized key: StaticString, defaultValue: LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
    self = Translations.text("\(key)", defaultValue, table, bundle ?? .main, locale)
  }
  public init(localized resource: LocalizedStringResource) {
    self = Translations.text(resource.key, resource.defaultValue, resource.table, resource.bundle.bundle, resource.locale)
  }
}

public struct LocalizedStringResource: ExpressibleByStringInterpolation, Equatable, Codable, Sendable, CustomLocalizedStringResourceConvertible {
  public enum BundleDescription: Equatable, Codable, Sendable {
    case main, atURL(URL)
    public static func forClass(_ type: AnyClass) -> Self { .atURL(Bundle(for: type).bundleURL) }
    init(_ bundle: Bundle?) { self = bundle.map { $0 == .main ? .main : .atURL($0.bundleURL) } ?? .main }
    var bundle: Bundle { switch self { case .main: .main; case .atURL(let url): Bundle(url: url) ?? .main } }
  }
  public let key: String
  public let defaultValue: String.LocalizationValue
  public let table: String?
  public var locale: Locale
  public let bundle: BundleDescription

  public init(_ keyAndValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) {
    key = keyAndValue.format; defaultValue = keyAndValue; self.table = table; self.locale = locale; self.bundle = bundle
  }
  public init(_ key: StaticString, defaultValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: BundleDescription = .main, comment: StaticString? = nil) {
    self.key = "\(key)"; self.defaultValue = defaultValue; self.table = table; self.locale = locale; self.bundle = bundle
  }
  @_disfavoredOverload
  public init(_ keyAndValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: Bundle?, comment: StaticString? = nil) {
    self.init(keyAndValue, table: table, locale: locale, bundle: BundleDescription(bundle), comment: comment)
  }
  @_disfavoredOverload
  public init(_ key: StaticString, defaultValue: String.LocalizationValue, table: String? = nil, locale: Locale = .current, bundle: Bundle?, comment: StaticString? = nil) {
    self.init(key, defaultValue: defaultValue, table: table, locale: locale, bundle: BundleDescription(bundle), comment: comment)
  }
  public init(stringLiteral value: String) { self.init(String.LocalizationValue(value)) }
  public init(stringInterpolation: String.LocalizationValue.StringInterpolation) { self.init(String.LocalizationValue(stringInterpolation: stringInterpolation)) }
  public var localizedStringResource: LocalizedStringResource { self }
}
public protocol CustomLocalizedStringResourceConvertible { var localizedStringResource: LocalizedStringResource { get } }

/// Finds translations, including plurals, and puts values into them.
enum Translations {
  static func text(_ key: String, _ value: String.LocalizationValue, _ table: String?, _ bundle: Bundle, _ locale: Locale) -> String {
    if let entry = pluralTable(table, bundle)?[key] {
      if let variants = entry as? [String: Any] { return PluralFormat(variants, value.arguments, locale).text }
      if let text = entry as? String { return fill(text, value.arguments, locale) }
    }
    return fill(bundle.localizedString(forKey: key, value: value.format, table: table), value.arguments, locale)
  }
  // MARK: For FoundationShadow.swift
  private final class Plurals: @unchecked Sendable { let lock = NSLock(); var byText: [String: [String: Any]] = [:] }
  private static let plurals = Plurals()
  /// The text for a key. For a plural it is the "other" form, which is remembered so that `format` can choose another one later.
  static func plain(_ key: String, _ table: String?, _ bundle: Bundle, _ value: String) -> String {
    switch pluralTable(table, bundle)?[key] {
    case let entry as [String: Any]:
      let text = PluralFormat(entry, [], .current).otherForm
      plurals.lock.withLock { plurals.byText[text] = entry }
      return text
    case let text as String: return text
    default: return bundle.localizedString(forKey: key, value: value, table: table)
    }
  }
  static func format(_ format: String, _ locale: Locale?, _ arguments: [any CVarArg]) -> String {
    guard !arguments.isEmpty, let entry = plurals.lock.withLock({ plurals.byText[format] }) else { return String(format: format, locale: locale, arguments: arguments) }
    return PluralFormat(entry, arguments.map { argument in
      switch argument {
      case let value as any BinaryInteger: value is any SignedInteger ? .int(Int64(truncatingIfNeeded: value)) : .unsigned(UInt64(truncatingIfNeeded: value))
      case let value as Double: .double(value)
      case let value as Float: .double(Double(value))
      case let value as CGFloat: .double(Double(value))
      case let value as NSNumber: .double(value.doubleValue)
      default: .text("\(argument)")
      }
    }, locale ?? Locale(identifier: "en_US_POSIX")).text
  }

  static func fill(_ format: String, _ arguments: [String.LocalizationValue.Argument], _ locale: Locale) -> String {
    if arguments.isEmpty { return format }
    return String(format: format, locale: locale, arguments: arguments.map { argument -> any CVarArg in
      switch argument { case .text(let text): NSString(string: text); case .int(let value): value; case .unsigned(let value): value; case .double(let value): value }
    })
  }

  private final class Cache: @unchecked Sendable { let lock = NSLock(); var tables: [URL: [String: Any]] = [:] }
  private static let cache = Cache()
  static func pluralTable(_ table: String?, _ bundle: Bundle) -> [String: Any]? {
    // simbuild names these files .plurals, because Linux Foundation crashes on keys that it finds in a .stringsdict.
    let name = table.flatMap { $0.isEmpty ? nil : $0 } ?? "Localizable"
    guard let url = bundle.url(forResource: name, withExtension: "plurals") ?? bundle.url(forResource: name, withExtension: "stringsdict") else { return nil }
    return cache.lock.withLock {
      if let known = cache.tables[url] { return known }
      let read = (try? Data(contentsOf: url)).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [String: Any]
      cache.tables[url] = read ?? [:]
      return read
    }
  }
}

/// One entry of a .stringsdict: a format with variables such as `%#@items@`, each with a text for every plural category.
struct PluralFormat {
  let entry: [String: Any], arguments: [String.LocalizationValue.Argument], locale: Locale
  /// Leaves the placeholders in, each with its position, so that the caller can fill them.
  var keepsPlaceholders = false
  init(_ entry: [String: Any], _ arguments: [String.LocalizationValue.Argument], _ locale: Locale) { self.entry = entry; self.arguments = arguments; self.locale = locale }

  var text: String {
    var next = 0
    return expand(entry["NSStringLocalizedFormatKey"] as? String ?? "", current: nil, &next, depth: 0)
  }
  /// The format with every variable replaced by its "other" text, and the placeholders left in.
  var otherForm: String {
    var text = entry["NSStringLocalizedFormatKey"] as? String ?? ""
    for (name, rule) in entry { if let other = (rule as? [String: Any])?["other"] as? String {
      text = text.replacing(try! Regex("%(?:([0-9]+)\\$)?#@" + NSRegularExpression.escapedPattern(for: name) + "@"), with: { _ in other })
    } }
    return text
  }
  // A placeholder: %, an optional position such as 2$, then a variable in #@...@, or flags and a type.
  private static let placeholder = try! NSRegularExpression(pattern: #"%(?:%|(?:(\d+)\$)?(?:#@([^@]+)@|([-+ 0#']*\d*(?:\.\d+)?(?:hh|h|ll|l|q|z|t|j|L)?[@a-zA-Z])))"#)

  /// `next` is the argument that a placeholder without a position takes. `current` is the one that the variable being expanded stands for.
  private func expand(_ format: String, current: Int?, _ next: inout Int, depth: Int) -> String {
    guard depth < 10 else { return "" }
    let source = format as NSString
    var result = "", end = 0
    for match in Self.placeholder.matches(in: format, range: NSRange(location: 0, length: source.length)) {
      result += source.substring(with: NSRange(location: end, length: match.range.location - end))
      end = match.range.location + match.range.length
      func part(_ index: Int) -> String? { let range = match.range(at: index); return range.location == NSNotFound ? nil : source.substring(with: range) }
      let position = part(1).flatMap { Int($0) }.map { $0 - 1 }
      if let name = part(2) {
        let index = position ?? current ?? next
        if position == nil, current == nil { next += 1 }
        guard let rule = entry[name] as? [String: Any] else { continue }
        result += expand(variant(rule, index), current: index, &next, depth: depth + 1)
      } else if let specifier = part(3) {
        let index: Int
        if let position { index = position } else if let current { index = current } else { index = next; next += 1 }
        if keepsPlaceholders { result += "%\(index + 1)$" + specifier } else if arguments.indices.contains(index) { result += Translations.fill("%" + specifier, [arguments[index]], locale) }
      } else { result += keepsPlaceholders ? "%%" : "%" }
    }
    return result + source.substring(from: end)
  }
  private func variant(_ rule: [String: Any], _ index: Int) -> String {
    var number = 0.0
    if arguments.indices.contains(index) {
      switch arguments[index] { case .int(let value): number = Double(value); case .unsigned(let value): number = Double(value); case .double(let value): number = value; case .text: break }
    }
    if number == 0, let zero = rule["zero"] as? String { return zero }
    // The language of the translation decides, not the region the user is in.
    let language = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
    return rule[language.plural(number)] as? String ?? rule["other"] as? String ?? ""
  }
}

extension AttributedString {
  public init(localized keyAndValue: String.LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
    self.init(marked: String(localized: keyAndValue, table: table, bundle: bundle, locale: locale))
  }
  public init(localized key: StaticString, defaultValue: String.LocalizationValue, table: String? = nil, bundle: Bundle? = nil, locale: Locale = .current, comment: StaticString? = nil) {
    self.init(marked: String(localized: key, defaultValue: defaultValue, table: table, bundle: bundle, locale: locale))
  }
  public init(localized resource: LocalizedStringResource) { self.init(marked: String(localized: resource)) }
  private init(marked text: String) { self = InlineMarkdown.parse(text, keepsWhitespace: true) }
}

/// For SwiftUI: the translation of a key with its placeholders still in it, or nil if there is none. `numbers` choose plural forms.
public func simulatorTemplate(_ key: String, _ table: String?, _ bundle: Bundle, _ numbers: [Double?]) -> String? {
  switch Translations.pluralTable(table, bundle)?[key] {
  case let entry as [String: Any]:
    var plural = PluralFormat(entry, numbers.map { $0.map { .double($0) } ?? .text("") }, .current)
    plural.keepsPlaceholders = true
    return plural.text
  case let text as String: return text
  default:
    let missing = "\u{F0000}", text = bundle.localizedString(forKey: key, value: missing, table: table)
    return text == missing ? nil : text
  }
}
/// For FoundationShadow.swift.
public func simulatorLocalizedString(_ key: String, _ table: String?, _ bundle: Bundle, _ value: String) -> String { Translations.plain(key, table, bundle, value) }
public func simulatorFormat(_ format: String, _ locale: Locale?, _ arguments: [any CVarArg]) -> String { Translations.format(format, locale, arguments) }

#if !SIM_OBJC_RUNTIME
// Foundation for Linux has these, but keeps them to itself.
extension NSLocale {
  public func localizedString(forLocaleIdentifier identifier: String) -> String { (self as Locale).localizedString(forIdentifier: identifier) ?? identifier }
  public func localizedString(forLanguageCode code: String) -> String? { (self as Locale).localizedString(forLanguageCode: code) }
  public func localizedString(forCountryCode code: String) -> String? { (self as Locale).localizedString(forRegionCode: code) }
  public func localizedString(forScriptCode code: String) -> String? { (self as Locale).localizedString(forScriptCode: code) }
  public func localizedString(forVariantCode code: String) -> String? { (self as Locale).localizedString(forVariantCode: code) }
  public func localizedString(forCurrencyCode code: String) -> String? { (self as Locale).localizedString(forCurrencyCode: code) }
  public func localizedString(forCollationIdentifier identifier: String) -> String? { (self as Locale).localizedString(forCollationIdentifier: identifier) }
  public func localizedString(forCollatorIdentifier identifier: String) -> String? { (self as Locale).localizedString(forCollatorIdentifier: identifier) }
}
#endif
