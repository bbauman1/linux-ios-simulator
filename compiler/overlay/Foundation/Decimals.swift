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

// The functions of NSDecimal for Swift's Decimal. Sums, products and quotients are always rounded as Decimal's operators do it.
private func finish(_ result: UnsafeMutablePointer<Decimal>, _ value: Decimal) -> NSDecimalNumber.CalculationError {
  result.pointee = value
  return value.isNaN ? .overflow : .noError
}
@discardableResult public func NSDecimalAdd(_ result: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { finish(result, a.pointee + b.pointee) }
@discardableResult public func NSDecimalSubtract(_ result: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { finish(result, a.pointee - b.pointee) }
@discardableResult public func NSDecimalMultiply(_ result: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError { finish(result, a.pointee * b.pointee) }
@discardableResult public func NSDecimalDivide(_ result: UnsafeMutablePointer<Decimal>, _ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError {
  guard !b.pointee.isZero else { result.pointee = .nan; return .divideByZero }
  return finish(result, a.pointee / b.pointee)
}
@discardableResult public func NSDecimalPower(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ power: Int, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError {
  var value = Decimal(1)
  for _ in 0..<max(power, 0) where !value.isNaN { value *= number.pointee }
  return finish(result, value)
}
@discardableResult public func NSDecimalMultiplyByPowerOf10(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ power: Int16, _ mode: NSDecimalNumber.RoundingMode) -> NSDecimalNumber.CalculationError {
  finish(result, number.pointee * Decimal(sign: .plus, exponent: Int(power), significand: 1))
}
public func NSDecimalCompare(_ a: UnsafePointer<Decimal>, _ b: UnsafePointer<Decimal>) -> ComparisonResult {
  a.pointee < b.pointee ? .orderedAscending : a.pointee == b.pointee ? .orderedSame : .orderedDescending
}
public func NSDecimalCopy(_ to: UnsafeMutablePointer<Decimal>, _ from: UnsafePointer<Decimal>) { to.pointee = from.pointee }
public func NSDecimalCompact(_ number: UnsafeMutablePointer<Decimal>) {}
public func NSDecimalString(_ number: UnsafePointer<Decimal>, _ locale: Any?) -> String {
  let value = NSDecimalNumber(decimal: number.pointee)
  return locale.map { value.description(withLocale: $0) } ?? value.description
}
/// Works on the digits: `scale` of them stay behind the point, and a negative one rounds to tens or hundreds.
public func NSDecimalRound(_ result: UnsafeMutablePointer<Decimal>, _ number: UnsafePointer<Decimal>, _ scale: Int, _ mode: NSDecimalNumber.RoundingMode) {
  let value = number.pointee
  result.pointee = value
  guard value.isFinite, -value.exponent > scale else { return }
  let unit = Decimal(sign: .plus, exponent: scale == .max ? 0 : -scale, significand: 1), isNegative = value < 0
  let digits = Array("\(abs(value.significand))".utf8), cut = -value.exponent - scale  // digits that go
  let kept = cut >= digits.count ? Decimal(0) : Decimal(string: String(decoding: digits.dropLast(cut), as: UTF8.self)) ?? 0
  let first = cut > digits.count ? 0 : Int(digits[digits.count - cut]) - 48, rest = digits.suffix(max(cut - 1, 0)).contains { $0 != 48 }
  let isOdd = cut < digits.count && (digits[digits.count - cut - 1] - 48) % 2 == 1
  let more: Bool = switch mode {
  case .up: !isNegative && (first > 0 || rest)
  case .down: isNegative && (first > 0 || rest)
  case .bankers: first > 5 || first == 5 && (rest || isOdd)
  default: first >= 5
  }
  let whole = (more ? kept + 1 : kept) * unit
  result.pointee = isNegative ? -whole : whole
}
