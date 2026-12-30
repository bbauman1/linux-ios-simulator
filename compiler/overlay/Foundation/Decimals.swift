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
