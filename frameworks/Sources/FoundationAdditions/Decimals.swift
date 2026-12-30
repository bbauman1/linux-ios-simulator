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
extension Decimal {
  /// 1 for numbers below zero, and for NaN, which is a negative number without digits.
  public var _isNegative: UInt32 { get { sign == .minus || isNaN ? 1 : 0 } set { if newValue != _isNegative { negate() } } }
}
