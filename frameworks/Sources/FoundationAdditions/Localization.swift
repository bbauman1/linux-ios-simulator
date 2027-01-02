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
  /// Disfavored: a plain text in quotes takes the form above, or an app's own with a StaticString.
  @_disfavoredOverload public init(localized resource: LocalizedStringResource) {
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
      if let variants = entry as? [String: Any] { var plural = PluralFormat(variants, value.arguments, locale); plural.language = Languages.spoken(bundle); return plural.text }
      if let text = entry as? String { return fill(text, value.arguments, locale) }
    }
    return fill(lookUp(key, value.format, table, bundle), value.arguments, locale)
  }
  // MARK: For FoundationShadow.swift
  private final class Plurals: @unchecked Sendable { let lock = NSLock(); var byText: [String: (entry: [String: Any], language: String?)] = [:] }
  private static let plurals = Plurals()
  /// The text for a key. For a plural it is the "other" form, which is remembered so that `format` can choose another one later.
  static func plain(_ key: String, _ table: String?, _ bundle: Bundle, _ value: String) -> String {
    switch pluralTable(table, bundle)?[key] {
    case let entry as [String: Any]:
      let text = PluralFormat(entry, [], .current).otherForm
      plurals.lock.withLock { plurals.byText[text] = (entry, Languages.spoken(bundle)) }
      return text
    case let text as String: return text
    default: return lookUp(key, value, table, bundle)
    }
  }
  /// The entry that a format from `plain` came from.
  static func plural(_ format: String) -> (entry: [String: Any], language: String?)? { plurals.lock.withLock { plurals.byText[format] } }
  static func format(_ format: String, _ locale: Locale?, _ arguments: [any CVarArg]) -> String {
    guard !arguments.isEmpty, let (entry, language) = plurals.lock.withLock({ plurals.byText[format] }) else { return String(format: format, locale: locale, arguments: arguments) }
    var plural = PluralFormat(entry, arguments.map { argument in
      switch argument {
      case let value as any BinaryInteger: value is any SignedInteger ? .int(Int64(truncatingIfNeeded: value)) : .unsigned(UInt64(truncatingIfNeeded: value))
      case let value as Double: .double(value)
      case let value as Float: .double(Double(value))
      case let value as CGFloat: .double(Double(value))
      case let value as NSNumber: .double(value.doubleValue)
      default: .text("\(argument)")
      }
    }, locale ?? Locale(identifier: "en_US_POSIX"))
    plural.language = language
    return plural.text
  }

  static func fill(_ format: String, _ arguments: [String.LocalizationValue.Argument], _ locale: Locale) -> String {
    if arguments.isEmpty { return format }
    return String(format: format, locale: locale, arguments: arguments.map { argument -> any CVarArg in
      switch argument { case .text(let text): NSString(string: text); case .int(let value): value; case .unsigned(let value): value; case .double(let value): value }
    })
  }

  private final class Cache: @unchecked Sendable { let lock = NSLock(); var tables: [String: [String: Any]?] = [:] }
  private static let cache = Cache()
  static func pluralTable(_ table: String?, _ bundle: Bundle) -> [String: Any]? { read(table, bundle, ["plurals", "stringsdict"]) }
  /// The texts of a table in the language that the app runs in, or nil if the bundle isn't divided into languages.
  private static func strings(_ table: String?, _ bundle: Bundle) -> [String: Any]? { bundle.localizations.isEmpty ? nil : read(table, bundle, ["strings"]) }
  /// What InfoPlist.strings says in the language that the app runs in. Foundation reads the file of the app's own language.
  static func info(_ bundle: Bundle) -> [String: Any]? { strings("InfoPlist", bundle) }
  static func lookUp(_ key: String, _ value: String, _ table: String?, _ bundle: Bundle) -> String {
    // A class of the app's own, as apps have it that let people choose a language, answers itself.
    if type(of: bundle) != Bundle.self { return bundle.localizedString(forKey: key, value: value, table: table) }
    guard let strings = strings(table, bundle) else { return bundle.localizedString(forKey: key, value: value, table: table) }
    return strings[key] as? String ?? (value.isEmpty ? key : value)
  }
  // simbuild names the files with plurals .plurals, because Linux Foundation crashes on keys that it finds in a .stringsdict.
  private static func read(_ table: String?, _ bundle: Bundle, _ endings: [String]) -> [String: Any]? {
    let name = table.flatMap { $0.isEmpty ? nil : $0 } ?? "Localizable", place = bundle.bundlePath + "|" + name + "|" + endings[0]
    return cache.lock.withLock {
      if let known = cache.tables[place] { return known }
      var url: URL?
      if let folder = bundle.resourceURL {
        let languages = Languages.chosen(bundle) + [Languages.own(bundle), "Base"].compactMap { $0 }
        url = languages.lazy.flatMap { language in endings.lazy.map { folder.appendingPathComponent("\(language).lproj/\(name).\($0)") } }.first { FileManager.default.fileExists(atPath: $0.path) }
      }
      url = url ?? endings.lazy.compactMap { bundle.url(forResource: name, withExtension: $0) }.first
      let read = url.flatMap { try? Data(contentsOf: $0) }.flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [String: Any]
      cache.tables[place] = .some(read)
      return read
    }
  }
}

/// Which of its languages an app runs in. Linux's Foundation always takes the first one that it finds.
enum Languages {
  static var wanted: [String] {
    let defaults = UserDefaults.standard
    if let list = defaults.stringArray(forKey: "AppleLanguages"), !list.isEmpty { return list }
    // As a scheme passes it: -AppleLanguages "(fr, en)"
    if let text = defaults.string(forKey: "AppleLanguages") {
      let list = text.split(whereSeparator: { "(), \"\n".contains($0) }).map(String.init)
      if !list.isEmpty { return list }
    }
    return Locale.preferredLanguages
  }
  private static let names = ["english": "en", "french": "fr", "german": "de", "italian": "it", "japanese": "ja", "spanish": "es", "dutch": "nl"]
  /// Language, script and region in one spelling. Chinese has two scripts, which the region implies.
  private static func parts(_ code: String) -> [String] {
    var parts = (names[code.lowercased()] ?? code).lowercased().split(whereSeparator: { "-_".contains($0) }).map(String.init)
    if parts.first == "zh", !parts.contains("hans"), !parts.contains("hant") {
      parts.insert(parts.contains(where: ["tw", "hk", "mo"].contains) ? "hant" : "hans", at: 1)
    }
    if parts.first == "nb" { parts[0] = "no" }
    if parts.first == "iw" { parts[0] = "he" }
    if parts.first == "in" { parts[0] = "id" }
    return parts
  }
  /// The first wanted language that there is, in its closest form, or none.
  static func match(_ available: [String], _ wanted: [String]) -> String? {
    let known = available.filter { $0 != "Base" }.map { ($0, parts($0)) }
    for language in wanted {
      let all = parts(language)
      guard let first = all.first else { continue }
      for count in stride(from: all.count, to: 0, by: -1) {
        if count == 1, first == "zh" { break }
        if let found = known.first(where: { $0.1 == Array(all.prefix(count)) }) { return found.0 }
      }
      if let found = known.first(where: { first == "zh" ? $0.1.starts(with: all.prefix(2)) : $0.1.first == first }) { return found.0 }
    }
    return nil
  }
  /// The language that the app was made in. Foundation's developmentLocalization crashes when the bundle doesn't say.
  static func own(_ bundle: Bundle) -> String? { bundle.infoDictionary?["CFBundleDevelopmentRegion"] as? String }
  static func chosen(_ bundle: Bundle) -> [String] {
    var available = bundle.localizations
    if available.contains("Base"), let own = own(bundle), !available.contains(own) { available.append(own) }   // Base.lproj has the files of this one.
    if let found = match(available, wanted) { return [found] }
    return [own(bundle).flatMap { available.contains($0) ? $0 : nil } ?? available.first].compactMap { $0 }
  }
}
extension Languages {
  /// The language of a bundle's texts. An app can open the folder of one language, such as ar.lproj, as a bundle of its own.
  static func spoken(_ bundle: Bundle) -> String? {
    let folder = URL(fileURLWithPath: bundle.bundlePath)
    if folder.pathExtension == "lproj", folder.deletingPathExtension().lastPathComponent != "Base" { return folder.deletingPathExtension().lastPathComponent }
    return chosen(bundle).first
  }
}
/// For FoundationShadow.swift.
public func simulatorLanguages(of bundle: Bundle) -> [String] { Languages.chosen(bundle) }
public func simulatorLanguages(from available: [String], for wanted: [String]?) -> [String] {
  [Languages.match(available, wanted ?? Languages.wanted) ?? available.first].compactMap { $0 }
}

#if SIM_OBJC_RUNTIME
/// compiler/overlay/Foundation/AppleNames.m asks these for NSBundle's methods.
@_cdecl("SIMBundleLanguages") public func _simBundleLanguages(_ bundle: Bundle) -> NSArray { Languages.chosen(bundle) as NSArray }
@_cdecl("SIMMatchingLanguages") public func _simMatchingLanguages(_ available: NSArray, _ wanted: NSArray?) -> NSArray {
  simulatorLanguages(from: available.compactMap { $0 as? String }, for: wanted?.compactMap { $0 as? String }) as NSArray
}
#endif

/// One entry of a .stringsdict: a format with variables such as `%#@items@`, each with a text for every plural category.
struct PluralFormat {
  let entry: [String: Any], arguments: [String.LocalizationValue.Argument], locale: Locale
  /// Leaves the placeholders in, each with its position, so that the caller can fill them.
  var keepsPlaceholders = false
  /// The language of the translation, which chooses among the forms
  var language: String?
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
    let language = Locale(identifier: language ?? Languages.chosen(.main).first ?? "en")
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
    plural.keepsPlaceholders = true; plural.language = Languages.spoken(bundle)
    return plural.text
  case let text as String: return text
  default:
    let missing = "\u{F0000}", text = Translations.lookUp(key, missing, table, bundle)
    return text == missing ? nil : text
  }
}
/// For FoundationShadow.swift.
public func simulatorLocalizedString(_ key: String, _ table: String?, _ bundle: Bundle, _ value: String) -> String { Translations.plain(key, table, bundle, value) }
public func simulatorFormat(_ format: String, _ locale: Locale?, _ arguments: [any CVarArg]) -> String { Translations.format(format, locale, arguments) }
