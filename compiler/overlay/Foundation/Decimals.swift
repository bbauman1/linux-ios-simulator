// Decimal and NSDecimalNumber. GNUstep's NSDecimal has another layout, so values go from one to the other as text.
import FoundationEssentials
import ObjectiveC

private let plain = NSLocale(localeIdentifier: "en_US_POSIX")
extension NSNumber {
  public var decimalValue: Decimal {
    if let number = self as? NSDecimalNumber { return Decimal(string: number.description(withLocale: plain)) ?? .nan }
    switch objCType.pointee {
    case 0x66, 0x64: return Decimal(doubleValue)                                      // f, d
    case 0x43, 0x53, 0x49, 0x4C, 0x51, 0x42: return Decimal(uint64Value)              // C, S, I, L, Q, B
    default: return Decimal(int64Value)
    }
  }
}
extension NSDecimalNumber {
  public convenience init(decimal: Decimal) { self.init(string: decimal.isNaN ? "NaN" : "\(decimal)") }
}
extension Decimal: _FoundationValue, @retroactive _ObjectiveCBridgeable {
  public typealias _ObjectiveCType = NSDecimalNumber
  public func _bridgeToObjectiveC() -> NSDecimalNumber { NSDecimalNumber(decimal: self) }
  public init?(_bridging source: NSDecimalNumber) { self = source.decimalValue }
}

// The C functions for Decimal. GNUstep's take its own NSDecimal, and round 15 to 0 instead of 20 in tens with .bankers.
// Results have all digits that a Decimal keeps, and a loss of the last of them isn't reported.
private func rounded(_ value: Decimal, _ scale: Int, _ mode: NSDecimalNumber.RoundingMode) -> Decimal {
  guard value.isFinite, !value.isZero, scale > -200, scale < 200, -scale > value.exponent else { return value }
  let extra = -scale - value.exponent, digits = "\(value.significand.magnitude)", padded = String(repeating: "0", count: max(0, extra + 1 - digits.count)) + digits
  let kept = padded.dropLast(extra), cut = padded.suffix(extra), isExact = cut.allSatisfy { $0 == "0" }
  let half = "5" + String(repeating: "0", count: extra - 1), isOdd = "13579".contains(kept.last!)
  let goesAway = switch mode {
  case .down: value.sign == .minus && !isExact
  case .up: value.sign == .plus && !isExact
  case .bankers: String(cut) == half ? isOdd : String(cut) > half
  default: String(cut) >= half
  }
  let whole = Decimal(string: String(kept))! + (goesAway ? 1 : 0)
  return whole.isZero ? 0 : Decimal(sign: value.sign, exponent: -scale, significand: whole)
}
private func store(_ result: UnsafeMutablePointer<Decimal>, _ value: Decimal) -> NSDecimalNumber.CalculationError {
  result.pointee = value; return value.isNaN ? .overflow : .noError
}
public func NSDecimalRound(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ scale: Int, _ roundingMode: NSDecimalNumber.RoundingMode) { result.pointee = rounded(number.pointee, scale, roundingMode) }
@discardableResult public func NSDecimalAdd(_ result: UnsafeMutablePointer<Decimal>, _ left: UnsafePointer<Decimal>, _ right: UnsafePointer<Decimal>, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { store(result, left.pointee + right.pointee) }
@discardableResult public func NSDecimalSubtract(_ result: UnsafeMutablePointer<Decimal>, _ left: UnsafePointer<Decimal>, _ right: UnsafePointer<Decimal>, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { store(result, left.pointee - right.pointee) }
@discardableResult public func NSDecimalMultiply(_ result: UnsafeMutablePointer<Decimal>, _ left: UnsafePointer<Decimal>, _ right: UnsafePointer<Decimal>, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { store(result, left.pointee * right.pointee) }
@discardableResult public func NSDecimalDivide(_ result: UnsafeMutablePointer<Decimal>, _ left: UnsafePointer<Decimal>, _ right: UnsafePointer<Decimal>, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError {
  guard !right.pointee.isZero else { result.pointee = .nan; return .divideByZero }
  return store(result, left.pointee / right.pointee)
}
@discardableResult public func NSDecimalPower(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ power: Int, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { store(result, pow(number.pointee, power)) }
@discardableResult public func NSDecimalMultiplyByPowerOf10(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ power: Int16, _ roundingMode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError {
  store(result, number.pointee * Decimal(sign: .plus, exponent: Int(power), significand: 1))
}
public func NSDecimalCompare(_ left: UnsafePointer<Decimal>, _ right: UnsafePointer<Decimal>) -> ComparisonResult { left.pointee < right.pointee ? .orderedAscending : left.pointee > right.pointee ? .orderedDescending : .orderedSame }
public func NSDecimalCopy(_ destination: UnsafeMutablePointer<Decimal>, _ source: UnsafePointer<Decimal>) { destination.pointee = source.pointee }
public func NSDecimalCompact(_ number: UnsafeMutablePointer<Decimal>) {}
public func NSDecimalIsNotANumber(_ number: UnsafePointer<Decimal>) -> Bool { number.pointee.isNaN }
public func NSDecimalString(_ number: UnsafePointer<Decimal>, _ locale: Any?) -> String {
  let point = (locale as? Locale)?.decimalSeparator ?? (locale as? NSLocale)?.object(forKey: .decimalSeparator) as? String ?? "."
  return number.pointee.isNaN ? "NaN" : "\(number.pointee)".replacingOccurrences(of: ".", with: point)
}
