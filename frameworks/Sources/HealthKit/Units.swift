@_exported import Foundation

public enum HKMetricPrefix: Int, Sendable {
  case none, femto = 13, pico = 1, nano, micro, milli, centi, deci, deca, hecto, kilo, mega, giga, tera
  var factor: Double {
    switch self {
    case .none: 1; case .femto: 1e-15; case .pico: 1e-12; case .nano: 1e-9; case .micro: 1e-6; case .milli: 1e-3; case .centi: 1e-2; case .deci: 1e-1
    case .deca: 10; case .hecto: 100; case .kilo: 1e3; case .mega: 1e6; case .giga: 1e9; case .tera: 1e12
    }
  }
  var text: String {
    switch self {
    case .none: ""; case .femto: "f"; case .pico: "p"; case .nano: "n"; case .micro: "mc"; case .milli: "m"; case .centi: "c"; case .deci: "d"
    case .deca: "da"; case .hecto: "h"; case .kilo: "k"; case .mega: "M"; case .giga: "G"; case .tera: "T"
    }
  }
}

/// A unit is a factor to base units and the power of each base dimension.
open class HKUnit: NSObject, @unchecked Sendable {
  enum Base: String, CaseIterable { case gram, meter, second, kelvin, liter, joule, pascal, siemens, volt, count, mole, hertz, decibel, unit, diopter, prism, lux, angle, hearing, appleEffort }
  let factor: Double, offset: Double, powers: [Base: Int]
  open private(set) var unitString: String
  init(_ text: String, _ factor: Double, _ powers: [Base: Int], offset: Double = 0) {
    unitString = text; self.factor = factor; self.powers = powers.filter { $0.value != 0 }; self.offset = offset
  }
  private static let prefixes: [HKMetricPrefix] = [.none, .deca, .femto, .pico, .nano, .micro, .milli, .centi, .deci, .hecto, .kilo, .mega, .giga, .tera]
  private static func named(_ text: String) -> HKUnit? {
    switch text {
    case "count", "": return count()
    case "1": return HKUnit("1", 1, [:])
    case "%": return percent()
    case "min": return minute(); case "hr": return hour(); case "d": return day()
    case "oz": return ounce(); case "lb": return pound(); case "st": return stone()
    case "in": return inch(); case "ft": return foot(); case "yd": return yard(); case "mi": return mile()
    case "degC": return degreeCelsius(); case "degF": return degreeFahrenheit(); case "K": return kelvin()
    case "cal": return smallCalorie(); case "kcal": return kilocalorie(); case "Cal": return largeCalorie()
    case "mmHg": return millimeterOfMercury(); case "cmAq": return centimeterOfWater(); case "atm": return atmosphere(); case "inHg": return inchesOfMercury()
    case "fl_oz_us": return fluidOunceUS(); case "fl_oz_imp": return fluidOunceImperial(); case "pt_us": return pintUS(); case "pt_imp": return pintImperial()
    case "cup_us": return cupUS(); case "cup_imp": return cupImperial(); case "IU": return internationalUnit(); case "dBASPL": return decibelAWeightedSoundPressureLevel(); case "dBHL": return decibelHearingLevel()
    case "D": return diopter(); case "pD": return prismDiopter(); case "deg": return degreeAngle(); case "appleEffortScore": return appleEffortScore()
    default: break
    }
    for prefix in prefixes where text.hasPrefix(prefix.text) {
      switch text.dropFirst(prefix.text.count) {
      case "g": return gramUnit(with: prefix); case "m": return meterUnit(with: prefix); case "s": return secondUnit(with: prefix)
      case "L", "l": return literUnit(with: prefix); case "J": return jouleUnit(with: prefix); case "Pa": return pascalUnit(with: prefix)
      case "S": return siemenUnit(with: prefix); case "V": return voltUnit(with: prefix); case "Hz": return hertzUnit(with: prefix); case "W": return wattUnit(with: prefix)
      case "rad": return radianAngleUnit(with: prefix); case "lx": return luxUnit(with: prefix)
      case let rest where rest.hasPrefix("mol<"): return Double(rest.dropFirst(4).dropLast()).map { moleUnit(with: prefix, molarMass: $0) }
      default: continue
      }
    }
    return nil
  }
  /// Reads "count/min", "mL/(kg*min)", "m/s^2".
  public convenience init(from string: String) {
    var rest = Substring(string)
    func product() -> HKUnit {
      var result = factor(), divides = false
      while let c = rest.first, c != ")" {
        guard "/*·.".contains(c) else { fatalError("Unable to parse factorization string \(string)") }
        rest.removeFirst(); divides = c == "/"; let next = factor()
        result = divides ? result.unitDivided(by: next) : result.unitMultiplied(by: next)
      }
      return result
    }
    func factor() -> HKUnit {
      var unit: HKUnit
      if rest.first == "(" { rest.removeFirst(); unit = product(); rest = rest.dropFirst() } else {
        var depth = 0
        let name = rest.prefix { c in if c == "<" { depth += 1 }; if c == ">" { depth -= 1 }; return depth > 0 || !"/*·.^()".contains(c) }
        rest = rest.dropFirst(name.count)
        guard let found = HKUnit.named(String(name)) else { fatalError("Unable to parse factorization string \(string)") }
        unit = found
      }
      if rest.first == "^" { rest.removeFirst(); let power = rest.prefix { $0 == "-" || $0.isNumber }; rest = rest.dropFirst(power.count); unit = unit.unitRaised(toPower: Int(power) ?? 1) }
      return unit
    }
    let unit = product()
    self.init(string, unit.factor, unit.powers, offset: unit.offset)
  }
  open func isNull() -> Bool { powers.isEmpty && factor == 1 }
  open func unitMultiplied(by unit: HKUnit) -> HKUnit { HKUnit("\(unitString)·\(unit.unitString)", factor * unit.factor, powers.merging(unit.powers, uniquingKeysWith: +)) }
  open func unitDivided(by unit: HKUnit) -> HKUnit { HKUnit("\(unitString)/\(unit.unitString.contains("·") ? "(\(unit.unitString))" : unit.unitString)", factor / unit.factor, powers.merging(unit.powers.mapValues { -$0 }, uniquingKeysWith: +)) }
  open func unitRaised(toPower power: Int) -> HKUnit { HKUnit("\(unitString)^\(power)", pow(factor, Double(power)), powers.mapValues { $0 * power }) }
  open func reciprocal() -> HKUnit { HKUnit("1/\(unitString)", 1 / factor, powers.mapValues { -$0 }) }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKUnit).map { $0.powers == powers && $0.offset == offset && abs($0.factor - factor) <= 1e-12 * abs(factor) } ?? false }
  open override var hash: Int { powers.hashValue }
  open override var description: String { unitString }

  private class func si(_ prefix: HKMetricPrefix, _ text: String, _ base: Base, _ factor: Double = 1) -> HKUnit { HKUnit(prefix.text + text, prefix.factor * factor, [base: 1]) }
  open class func calorie() -> HKUnit { smallCalorie() }
  open class func decibelHearingLevel() -> HKUnit { HKUnit("dBHL", 1, [.hearing: 1]) }
  open class func diopter() -> HKUnit { HKUnit("D", 1, [.diopter: 1]) }
  open class func prismDiopter() -> HKUnit { HKUnit("pD", 1, [.prism: 1]) }
  open class func radianAngleUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "rad", .angle) }
  open class func radianAngle() -> HKUnit { radianAngleUnit(with: .none) }
  open class func degreeAngle() -> HKUnit { HKUnit("deg", .pi / 180, [.angle: 1]) }
  open class func luxUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "lx", .lux) }
  open class func lux() -> HKUnit { luxUnit(with: .none) }
  open class func appleEffortScore() -> HKUnit { HKUnit("appleEffortScore", 1, [.appleEffort: 1]) }
  // Which unit a formatter should use for this one. Others than those of the formatter are an error, as in Apple's.
  private static func same<U>(_ unit: HKUnit, _ all: [(HKUnit, U)]) -> U { all.first { $0.0 == unit }?.1 ?? all.first { $0.0.powers == unit.powers }?.1 ?? { fatalError("no formatter unit for \(unit)") }() }
  open class func energyFormatterUnit(from unit: HKUnit) -> EnergyFormatter.Unit { same(unit, [(.kilocalorie(), .kilocalorie), (.smallCalorie(), .calorie), (.jouleUnit(with: .kilo), .kilojoule), (.joule(), .joule)]) }
  open class func lengthFormatterUnit(from unit: HKUnit) -> LengthFormatter.Unit { same(unit, [(.meter(), .meter), (.meterUnit(with: .kilo), .kilometer), (.meterUnit(with: .centi), .centimeter), (.meterUnit(with: .milli), .millimeter), (.inch(), .inch), (.foot(), .foot), (.yard(), .yard), (.mile(), .mile)]) }
  open class func massFormatterUnit(from unit: HKUnit) -> MassFormatter.Unit { same(unit, [(.gramUnit(with: .kilo), .kilogram), (.gram(), .gram), (.pound(), .pound), (.ounce(), .ounce), (.stone(), .stone)]) }
  open class func gramUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "g", .gram) }
  open class func gram() -> HKUnit { gramUnit(with: .none) }
  open class func ounce() -> HKUnit { HKUnit("oz", 28.349523125, [.gram: 1]) }
  open class func pound() -> HKUnit { HKUnit("lb", 453.59237, [.gram: 1]) }
  open class func stone() -> HKUnit { HKUnit("st", 6350.29318, [.gram: 1]) }
  open class func moleUnit(with prefix: HKMetricPrefix, molarMass: Double) -> HKUnit { HKUnit("\(prefix.text)mol<\(molarMass)>", prefix.factor * molarMass, [.gram: 1]) }
  open class func moleUnit(withMolarMass molarMass: Double) -> HKUnit { moleUnit(with: .none, molarMass: molarMass) }
  open class func meterUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "m", .meter) }
  open class func meter() -> HKUnit { meterUnit(with: .none) }
  open class func inch() -> HKUnit { HKUnit("in", 0.0254, [.meter: 1]) }
  open class func foot() -> HKUnit { HKUnit("ft", 0.3048, [.meter: 1]) }
  open class func yard() -> HKUnit { HKUnit("yd", 0.9144, [.meter: 1]) }
  open class func mile() -> HKUnit { HKUnit("mi", 1609.344, [.meter: 1]) }
  open class func literUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "L", .liter) }
  open class func liter() -> HKUnit { literUnit(with: .none) }
  open class func fluidOunceUS() -> HKUnit { HKUnit("fl_oz_us", 0.0295735295625, [.liter: 1]) }
  open class func fluidOunceImperial() -> HKUnit { HKUnit("fl_oz_imp", 0.0284130625, [.liter: 1]) }
  open class func pintUS() -> HKUnit { HKUnit("pt_us", 0.473176473, [.liter: 1]) }
  open class func pintImperial() -> HKUnit { HKUnit("pt_imp", 0.56826125, [.liter: 1]) }
  open class func cupUS() -> HKUnit { HKUnit("cup_us", 0.2365882365, [.liter: 1]) }
  open class func cupImperial() -> HKUnit { HKUnit("cup_imp", 0.284130625, [.liter: 1]) }
  open class func pascalUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "Pa", .pascal) }
  open class func pascal() -> HKUnit { pascalUnit(with: .none) }
  open class func millimeterOfMercury() -> HKUnit { HKUnit("mmHg", 133.322387415, [.pascal: 1]) }
  open class func inchesOfMercury() -> HKUnit { HKUnit("inHg", 3386.38864034, [.pascal: 1]) }
  open class func centimeterOfWater() -> HKUnit { HKUnit("cmAq", 98.0665, [.pascal: 1]) }
  open class func atmosphere() -> HKUnit { HKUnit("atm", 101325, [.pascal: 1]) }
  open class func secondUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "s", .second) }
  open class func second() -> HKUnit { secondUnit(with: .none) }
  open class func minute() -> HKUnit { HKUnit("min", 60, [.second: 1]) }
  open class func hour() -> HKUnit { HKUnit("hr", 3600, [.second: 1]) }
  open class func day() -> HKUnit { HKUnit("d", 86400, [.second: 1]) }
  open class func jouleUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "J", .joule) }
  open class func joule() -> HKUnit { jouleUnit(with: .none) }
  open class func kilocalorie() -> HKUnit { HKUnit("kcal", 4184, [.joule: 1]) }
  open class func smallCalorie() -> HKUnit { HKUnit("cal", 4.184, [.joule: 1]) }
  open class func largeCalorie() -> HKUnit { HKUnit("Cal", 4184, [.joule: 1]) }
  open class func wattUnit(with prefix: HKMetricPrefix) -> HKUnit { HKUnit(prefix.text + "W", prefix.factor, [.joule: 1, .second: -1]) }
  open class func watt() -> HKUnit { wattUnit(with: .none) }
  open class func kelvin() -> HKUnit { HKUnit("K", 1, [.kelvin: 1]) }
  open class func degreeCelsius() -> HKUnit { HKUnit("degC", 1, [.kelvin: 1], offset: 273.15) }
  open class func degreeFahrenheit() -> HKUnit { HKUnit("degF", 5.0 / 9, [.kelvin: 1], offset: 459.67 * 5 / 9) }
  open class func siemenUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "S", .siemens) }
  open class func siemen() -> HKUnit { siemenUnit(with: .none) }
  open class func voltUnit(with prefix: HKMetricPrefix) -> HKUnit { si(prefix, "V", .volt) }
  open class func volt() -> HKUnit { voltUnit(with: .none) }
  open class func hertzUnit(with prefix: HKMetricPrefix) -> HKUnit { HKUnit(prefix.text + "Hz", prefix.factor, [.second: -1]) }
  open class func hertz() -> HKUnit { hertzUnit(with: .none) }
  open class func internationalUnit() -> HKUnit { HKUnit("IU", 1, [.unit: 1]) }
  open class func decibelAWeightedSoundPressureLevel() -> HKUnit { HKUnit("dBASPL", 1, [.decibel: 1]) }
  open class func count() -> HKUnit { HKUnit("count", 1, [:]) }
  /// 1 is 100%, as in Apple's.
  open class func percent() -> HKUnit { HKUnit("%", 1, [:]) }
}
public let HKUnitMolarMassBloodGlucose = 180.15588000005408

open class HKQuantity: NSObject, @unchecked Sendable {
  let unit: HKUnit, value: Double
  public init(unit: HKUnit, doubleValue value: Double) { self.unit = unit; self.value = value }
  open func `is`(compatibleWith unit: HKUnit) -> Bool { self.unit.powers == unit.powers }
  open func doubleValue(for unit: HKUnit) -> Double {
    precondition(self.is(compatibleWith: unit), "Attempt to convert incompatible units: \(self.unit), \(unit)")
    if self.unit === unit || (self.unit.factor == unit.factor && self.unit.offset == unit.offset) { return value }
    return (value * self.unit.factor + self.unit.offset - unit.offset) / unit.factor
  }
  open func compare(_ quantity: HKQuantity) -> ComparisonResult { let other = quantity.doubleValue(for: unit); return value < other ? .orderedAscending : value > other ? .orderedDescending : .orderedSame }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKQuantity).map { $0.is(compatibleWith: unit) && $0.doubleValue(for: unit) == value } ?? false }
  open override var hash: Int { unit.powers.hashValue }
  open override var description: String { "\(value.formatted(.number.grouping(.never))) \(unit)" }
}
