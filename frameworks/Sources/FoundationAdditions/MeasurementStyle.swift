import Foundation

/// How people use an amount decides its unit: a road is measured in miles, a person in feet and inches. ICU has a table for each region.
public struct MeasurementFormatUnitUsage<UnitType: Dimension>: Hashable, Codable, Sendable {
  let name: String
  init(_ name: String) { self.name = name }
  public static var general: Self { Self("default") }
  public static var asProvided: Self { Self("") }
}
extension MeasurementFormatUnitUsage where UnitType == UnitLength { public static var person: Self { Self("person") }; public static var personHeight: Self { Self("person-height") }; public static var road: Self { Self("road") }; public static var focalLength: Self { Self("focal-length") }; public static var rainfall: Self { Self("rainfall") }; public static var snowfall: Self { Self("snowfall") }; public static var visibility: Self { Self("visiblty") } }
extension MeasurementFormatUnitUsage where UnitType == UnitTemperature { public static var person: Self { Self("person") }; public static var weather: Self { Self("weather") } }
extension MeasurementFormatUnitUsage where UnitType == UnitMass { public static var personWeight: Self { Self("person") } }
extension MeasurementFormatUnitUsage where UnitType == UnitVolume { public static var liquid: Self { Self("fluid") } }
extension MeasurementFormatUnitUsage where UnitType == UnitEnergy { public static var food: Self { Self("food") }; public static var workout: Self { Self("default") } }
extension MeasurementFormatUnitUsage where UnitType == UnitSpeed { public static var wind: Self { Self("wind") } }
extension MeasurementFormatUnitUsage where UnitType == UnitPressure { public static var barometric: Self { Self("baromtrc") } }

extension Measurement where UnitType: Dimension {
  public struct FormatStyle: Foundation.FormatStyle, Sendable {
    public struct UnitWidth: Hashable, Codable, Sendable { let name: String; public static var wide: Self { Self(name: "unit-width-full-name") }; public static var abbreviated: Self { Self(name: "unit-width-short") }; public static var narrow: Self { Self(name: "unit-width-narrow") } }
    public var width: UnitWidth, locale: Locale, usage: MeasurementFormatUnitUsage<UnitType>?, numberFormatStyle: FloatingPointFormatStyle<Double>?, hidesScaleName = false
    public init(width: UnitWidth, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitType> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) { self.width = width; self.locale = locale; self.usage = usage; self.numberFormatStyle = numberFormatStyle }
    public func locale(_ locale: Locale) -> Self { var new = self; new.locale = locale; new.numberFormatStyle = numberFormatStyle?.locale(locale); return new }
    public func format(_ measurement: Measurement<UnitType>) -> String {
      var value = measurement.value, unit: Dimension = measurement.unit; guard var name = icuName(unit) else { return "\((numberFormatStyle ?? .number.locale(locale)).format(value)) \(unit.symbol)" }
      let how = usage?.name ?? "default"
      // ICU's own choice of unit and digits, unless the caller has a way to write the number
      if numberFormatStyle == nil, !hidesScaleName, !how.isEmpty { let text = locale.number(value, "unit/\(name) usage/\(how) \(width.name)"); if !text.isEmpty { return text } }
      if !how.isEmpty, let better = MeasurementFormatter.preferred(unit, value, locale, natural: true) { value = better.converter.value(fromBaseUnitValue: unit.converter.baseUnitValue(fromValue: value)); unit = better; name = icuName(better) ?? name }
      let digits = numberFormatStyle == nil && !how.isEmpty ? "precision-integer" : ".######", kind = hidesScaleName && unit is UnitTemperature ? "measure-unit/temperature-generic" : "unit/\(name)", text = locale.number(value, "\(kind) \(width.name) \(digits)")
      guard let numberFormatStyle else { return text }; return text.replacingOccurrences(of: locale.number(value, digits), with: numberFormatStyle.format(value))
    }
  }
  /// The text with its number and its unit marked.
  public struct AttributedStyle: Foundation.FormatStyle, Sendable {
    let base: Measurement<UnitType>.FormatStyle
    public func locale(_ locale: Locale) -> Self { .init(base: base.locale(locale)) }
    public func format(_ measurement: Measurement<UnitType>) -> AttributedString {
      let text = base.format(measurement); var result = AttributedString(text)
      // From the first digit to the last, with a sign in front. The rest is the unit, without the spaces between them.
      guard let first = text.firstIndex(where: \.isNumber), let last = text.lastIndex(where: \.isNumber) else { return result }
      let start = text[..<first].last.map { "-+\u{2212}".contains($0) } == true ? text.index(before: first) : first, end = text.index(after: last)
      func mark(_ part: Substring, _ kind: AttributeScopes.FoundationAttributes.MeasurementAttribute.Component) {
        guard let from = part.firstIndex(where: { !$0.isWhitespace }), let to = part.lastIndex(where: { !$0.isWhitespace }) else { return }
        let a = result.characters.index(result.startIndex, offsetBy: text.distance(from: text.startIndex, to: from)), b = result.characters.index(a, offsetBy: text.distance(from: from, to: to) + 1)
        result[a..<b].measurement = kind
      }
      mark(text[..<start], .unit); mark(text[start..<end], .value); mark(text[end...], .unit)
      return result
    }
  }
  public func formatted() -> String { FormatStyle(width: .abbreviated).format(self) }
  public func formatted<S: Foundation.FormatStyle>(_ style: S) -> S.FormatOutput where S.FormatInput == Self { style.format(self) }
}
extension Measurement.FormatStyle where UnitType: Dimension { public var attributed: Measurement<UnitType>.AttributedStyle { .init(base: self) } }
extension Measurement.FormatStyle where UnitType == UnitTemperature {
  public init(width: UnitWidth = .abbreviated, locale: Locale = .autoupdatingCurrent, usage: MeasurementFormatUnitUsage<UnitTemperature> = .general, hidesScaleName: Bool, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) { self.init(width: width, locale: locale, usage: usage, numberFormatStyle: numberFormatStyle); self.hidesScaleName = hidesScaleName }
}
extension FormatStyle {
  public static func measurement<U: Dimension>(width: Measurement<U>.FormatStyle.UnitWidth, usage: MeasurementFormatUnitUsage<U> = .general, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<U>.FormatStyle { Self(width: width, usage: usage, numberFormatStyle: numberFormatStyle) }
  public static func measurement(width: Measurement<UnitTemperature>.FormatStyle.UnitWidth = .abbreviated, usage: MeasurementFormatUnitUsage<UnitTemperature> = .general, hidesScaleName: Bool, numberFormatStyle: FloatingPointFormatStyle<Double>? = nil) -> Self where Self == Measurement<UnitTemperature>.FormatStyle { Self(width: width, usage: usage, hidesScaleName: hidesScaleName, numberFormatStyle: numberFormatStyle) }
}

// The unit that people in a place use for something, such as Fahrenheit for the weather in the United States.
private func used<U: Dimension>(_ from: U, _ locale: Locale) -> U { MeasurementFormatter.preferred(from, 1, locale, natural: false) as? U ?? from }
extension UnitTemperature { public convenience init(forLocale locale: Locale, usage: MeasurementFormatUnitUsage<UnitTemperature> = .general) { let u = used(UnitTemperature.celsius, locale); self.init(symbol: u.symbol, converter: u.converter) } }
extension UnitLength { public convenience init(forLocale locale: Locale, usage: MeasurementFormatUnitUsage<UnitLength> = .general) {
  let metric = locale.measurementSystem == .metric, u = usage == .person || usage == .personHeight ? (metric ? UnitLength.centimeters : .inches) : used(UnitLength.meters, locale)
  self.init(symbol: u.symbol, converter: u.converter)
} }
extension UnitMass { public convenience init(forLocale locale: Locale, usage: MeasurementFormatUnitUsage<UnitMass> = .general) { let u = used(UnitMass.kilograms, locale); self.init(symbol: u.symbol, converter: u.converter) } }
extension UnitSpeed { public convenience init(forLocale locale: Locale, usage: MeasurementFormatUnitUsage<UnitSpeed> = .general) { let u = used(UnitSpeed.metersPerSecond, locale); self.init(symbol: u.symbol, converter: u.converter) } }
extension UnitVolume { public convenience init(forLocale locale: Locale, usage: MeasurementFormatUnitUsage<UnitVolume> = .general) { let u = used(UnitVolume.liters, locale); self.init(symbol: u.symbol, converter: u.converter) } }
