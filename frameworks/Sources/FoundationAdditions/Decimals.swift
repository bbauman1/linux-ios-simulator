import Foundation

// Old names that apps still use. The formatters of iOS have only had one behavior since iOS 2.
extension NumberFormatter {
  public enum Behavior: UInt, Sendable { case `default` = 0, behavior10_4 = 1040 }
  public var formatterBehavior: Behavior { get { .behavior10_4 } set {} }
  public class func defaultFormatterBehavior() -> Behavior { .behavior10_4 }
  public class func setDefaultFormatterBehavior(_ behavior: Behavior) {}
}
extension DateFormatter {
  public enum Behavior: UInt, Sendable { case `default` = 0, behavior10_4 = 1040 }
  public var formatterBehavior: Behavior { get { .behavior10_4 } set {} }
  public class var defaultFormatterBehavior: Behavior { get { .behavior10_4 } set {} }
}

// MARK: The parts of a decimal number, which Apple's Foundation shows and swift-foundation keeps to itself
// Its bytes: the exponent, then from the lowest bit on two spare ones, whether it is compact, the sign and the length (4 bits), two spare bytes, and the digits.
extension Decimal {
  public typealias _Mantissa = (UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16, UInt16)
  private func flag(_ bit: UInt8, _ width: UInt8 = 1) -> UInt32 { withUnsafeBytes(of: self) { UInt32($0[1] >> bit) & (1 << width - 1) } }
  private mutating func setFlag(_ bit: UInt8, _ width: UInt8 = 1, _ value: UInt32) {
    withUnsafeMutableBytes(of: &self) { let mask = UInt8(1 << width - 1) << bit; $0[1] = $0[1] & ~mask | UInt8(truncatingIfNeeded: value) << bit & mask }
  }
  public var _exponent: Int32 {
    get { withUnsafeBytes(of: self) { Int32(Int8(bitPattern: $0[0])) } }
    set { withUnsafeMutableBytes(of: &self) { $0[0] = UInt8(bitPattern: Int8(truncatingIfNeeded: newValue)) } }
  }
  public var _length: UInt32 { get { flag(4, 4) } set { setFlag(4, 4, newValue) } }
  /// 1 for numbers below zero, and for NaN, which is a negative number without digits.
  public var _isNegative: UInt32 { get { flag(3) } set { setFlag(3, 1, newValue) } }
  public var _isCompact: UInt32 { get { flag(2) } set { setFlag(2, 1, newValue) } }
  public var _reserved: UInt32 { get { 0 } set {} }
  public var _mantissa: _Mantissa {
    get { withUnsafeBytes(of: self) { $0.loadUnaligned(fromByteOffset: 4, as: _Mantissa.self) } }
    set { withUnsafeMutableBytes(of: &self) { $0.storeBytes(of: newValue, toByteOffset: 4, as: _Mantissa.self) } }
  }
  public init(_exponent: Int32, _length: UInt32, _isNegative: UInt32, _isCompact: UInt32, _reserved: UInt32, _mantissa: _Mantissa) {
    self.init()
    (self._exponent, self._length, self._isNegative, self._isCompact, self._mantissa) = (_exponent, _length, _isNegative, _isCompact, _mantissa)
  }
}
