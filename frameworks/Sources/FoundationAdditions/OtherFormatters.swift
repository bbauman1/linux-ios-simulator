import Foundation

open class ListFormatter: Formatter, @unchecked Sendable {
  open var locale: Locale! = .current
  open var itemFormatter: Formatter?
  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open func string(from items: [Any]) -> String? {
    (locale ?? .current).list(items.map { itemFormatter?.string(for: $0) ?? "\($0)" })
  }
  open override func string(for object: Any?) -> String? { (object as? [Any]).flatMap { string(from: $0) } }
  open class func localizedString(byJoining strings: [String]) -> String { Locale.current.list(strings) }
}

/// ICU's name for a unit, such as "meter-per-second".
private func icuName(_ unit: Unit) -> String? {
  let names: [String: String] = switch unit {
  case is UnitLength: ["Mm": "megameter", "km": "kilometer", "hm": "hectometer", "dam": "decameter", "m": "meter", "dm": "decimeter", "cm": "centimeter", "mm": "millimeter",
    "µm": "micrometer", "nm": "nanometer", "pm": "picometer", "in": "inch", "ft": "foot", "yd": "yard", "mi": "mile", "smi": "mile-scandinavian", "ly": "light-year",
    "NM": "nautical-mile", "ftm": "fathom", "fur": "furlong", "ua": "astronomical-unit", "pc": "parsec"]
  case is UnitTemperature: ["K": "kelvin", "°C": "celsius", "°F": "fahrenheit"]
  case is UnitMass: ["kg": "kilogram", "g": "gram", "dg": "decigram", "cg": "centigram", "mg": "milligram", "µg": "microgram", "ng": "nanogram", "pg": "picogram", "oz": "ounce",
    "lb": "pound", "st": "stone", "t": "tonne", "ton": "ton", "ct": "carat", "oz t": "ounce-troy", "slug": "slug"]
  case is UnitDuration: ["h": "hour", "min": "minute", "s": "second", "ms": "millisecond", "µs": "microsecond", "ns": "nanosecond", "ps": "picosecond"]
  case is UnitSpeed: ["m/s": "meter-per-second", "km/h": "kilometer-per-hour", "mph": "mile-per-hour", "kn": "knot"]
  case is UnitArea: ["Mm²": "square-megameter", "km²": "square-kilometer", "m²": "square-meter", "cm²": "square-centimeter", "mm²": "square-millimeter", "in²": "square-inch",
    "ft²": "square-foot", "yd²": "square-yard", "mi²": "square-mile", "ac": "acre", "ha": "hectare"]
  case is UnitVolume: ["ML": "megaliter", "kL": "kiloliter", "L": "liter", "dL": "deciliter", "cL": "centiliter", "mL": "milliliter", "km³": "cubic-kilometer", "m³": "cubic-meter",
    "cm³": "cubic-centimeter", "in³": "cubic-inch", "ft³": "cubic-foot", "tsp": "teaspoon", "tbsp": "tablespoon", "fl oz": "fluid-ounce", "cup": "cup", "pt": "pint", "qt": "quart", "gal": "gallon"]
  case is UnitAngle: ["°": "degree", "ʹ": "arc-minute", "ʹʹ": "arc-second", "rad": "radian", "rev": "revolution"]
  case is UnitEnergy: ["kJ": "kilojoule", "J": "joule", "kCal": "kilocalorie", "cal": "calorie", "kWh": "kilowatt-hour"]
  case is UnitPower: ["GW": "gigawatt", "MW": "megawatt", "kW": "kilowatt", "W": "watt", "mW": "milliwatt", "hp": "horsepower"]
  case is UnitPressure: ["N/m²": "pascal", "hPa": "hectopascal", "kPa": "kilopascal", "mbar": "millibar", "bar": "bar", "mmHg": "millimeter-ofhg", "psi": "pound-force-per-square-inch", "inHg": "inch-ofhg"]
  case is UnitFrequency: ["GHz": "gigahertz", "MHz": "megahertz", "kHz": "kilohertz", "Hz": "hertz"]
  case is UnitElectricCurrent: ["A": "ampere", "mA": "milliampere"]
  case is UnitElectricPotentialDifference: ["V": "volt"]
  case is UnitInformationStorage: ["b": "bit", "B": "byte", "kb": "kilobit", "Mb": "megabit", "Gb": "gigabit", "kB": "kilobyte", "KB": "kilobyte", "MB": "megabyte", "GB": "gigabyte", "TB": "terabyte", "PB": "petabyte"]
  default: [:]
  }
  return names[unit.symbol]
}

open class MeasurementFormatter: Formatter, @unchecked Sendable {
  public struct UnitOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let providedUnit = Self(rawValue: 1 << 0), naturalScale = Self(rawValue: 1 << 1), temperatureWithoutUnit = Self(rawValue: 1 << 2)
  }
  open var unitOptions: UnitOptions = []
  open var unitStyle = Formatter.UnitStyle.medium
  open var locale: Locale! = .current { didSet { numberFormatter.locale = locale } }
  open var numberFormatter: NumberFormatter! = {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    return formatter
  }()
  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  open func string<UnitType: Unit>(from measurement: Measurement<UnitType>) -> String { text(measurement.value, measurement.unit) }
  open func string(from unit: Unit) -> String {
    // The unit alone: what is left of "0 km" without the number.
    let zero = text(0, unit, provided: true), number = (locale ?? .current).number(0, "precision-integer")
    return zero.replacingOccurrences(of: number, with: "").trimmingCharacters(in: .whitespaces)
  }
  open override func string(for object: Any?) -> String? {
    (object as? NSMeasurement).map { text($0.doubleValue, $0.unit) }
  }

  private func text(_ value: Double, _ unit: Unit, provided: Bool = false) -> String {
    let locale = locale ?? .current, numbers = numberFormatter ?? NumberFormatter()
    let least = numbers.minimumFractionDigits, most = max(least, numbers.maximumFractionDigits)
    let digits = most == 0 ? "precision-integer" : "." + String(repeating: "0", count: least) + String(repeating: "#", count: most - least)
    guard let name = icuName(unit) else { return "\(locale.number(value, digits)) \(unit.symbol)" }
    if unitOptions.contains(.temperatureWithoutUnit), unit is UnitTemperature { return locale.number(value, digits) + "°" }
    let width = switch unitStyle { case .short: "unit-width-narrow"; case .long: "unit-width-full-name"; default: "unit-width-short" }
    let usage = provided || unitOptions.contains(.providedUnit) ? "" : unit is UnitTemperature ? " usage/weather" : " usage/default"
    // ICU rounds to two digits when it chooses the unit, so the digits have to be given in any case.
    return locale.number(value, "unit/\(name) \(width) \(digits)\(usage)")
  }
}

open class PersonNameComponentsFormatter: Formatter, @unchecked Sendable {
  public enum Style: Int, Sendable { case `default`, short, medium, long, abbreviated }
  public struct Options: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let phonetic = Self(rawValue: 1 << 1)
  }
  open var style = Style.default
  open var isPhonetic = false
  open var locale: Locale! = .current
  public override init() { super.init() }
  public required init?(coder: NSCoder) { super.init(coder: coder) }

  open func string(from components: PersonNameComponents) -> String {
    let name = isPhonetic ? components.phoneticRepresentation ?? components : components
    func written(_ text: String?) -> String? { text.flatMap { $0.isEmpty ? nil : $0 } }
    let given = written(name.givenName), family = written(name.familyName)
    // Chinese, Japanese and Korean names go family name first, without a space.
    let ideographic = ((given ?? "") + (family ?? "")).unicodeScalars.contains { (0x2E80...0x9FFF).contains($0.value) || (0xAC00...0xD7AF).contains($0.value) }
    let familyFirst = ideographic || locale?.language.languageCode?.identifier == "hu"
    let short: [String?] = familyFirst ? [family, given] : [given, family]
    let parts: [String?] = switch style {
    case .default, .medium: short
    case .short: [written(name.nickname) ?? (ideographic ? family : given) ?? given ?? family]
    case .long: familyFirst ? [name.namePrefix, family, name.middleName, given, name.nameSuffix] : [name.namePrefix, given, name.middleName, family, name.nameSuffix]
    case .abbreviated: ideographic ? [family] : short.map { $0.map { String($0.prefix(1)) } }
    }
    return parts.compactMap(written).joined(separator: ideographic || style == .abbreviated ? "" : " ")
  }
  open func personNameComponents(from string: String) -> PersonNameComponents? {
    let words = string.split(whereSeparator: \.isWhitespace).map(String.init)
    guard !words.isEmpty else { return nil }
    var result = PersonNameComponents()
    result.givenName = words[0]
    if words.count > 1 { result.familyName = words.last }
    if words.count > 2 { result.middleName = words[1..<(words.count - 1)].joined(separator: " ") }
    return result
  }
  open override func string(for object: Any?) -> String? { (object as? PersonNameComponents).map { string(from: $0) } }
  open class func localizedString(from components: PersonNameComponents, style: Style, options: Options = []) -> String {
    let formatter = PersonNameComponentsFormatter()
    formatter.style = style; formatter.isPhonetic = options.contains(.phonetic)
    return formatter.string(from: components)
  }
}

extension PersonNameComponents {
  public struct FormatStyle: Foundation.FormatStyle, Sendable {
    public enum Style: Codable, Hashable, Sendable { case short, medium, long, abbreviated }
    public var style: Style, locale: Locale
    public init(style: Style = .medium, locale: Locale = .autoupdatingCurrent) { self.style = style; self.locale = locale }
    public func locale(_ locale: Locale) -> Self { Self(style: style, locale: locale) }
    public func format(_ value: PersonNameComponents) -> String {
      let formatter = PersonNameComponentsFormatter()
      formatter.locale = locale
      formatter.style = switch style { case .short: .short; case .medium: .medium; case .long: .long; case .abbreviated: .abbreviated }
      return formatter.string(from: value)
    }
  }
  public func formatted() -> String { formatted(FormatStyle()) }
  public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == PersonNameComponents { style.format(self) }
}
extension FormatStyle where Self == PersonNameComponents.FormatStyle {
  public static func name(style: PersonNameComponents.FormatStyle.Style) -> Self { .init(style: style) }
}
