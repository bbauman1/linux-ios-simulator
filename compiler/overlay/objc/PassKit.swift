import Foundation
import UIKit

// Structures and sets of them reach Objective-C as strings and numbers.
extension PKPaymentRequest {
  @objc(availableNetworks) public class func _networksForObjC() -> [String] { availableNetworks().map(\.rawValue) }
  @objc(supportedNetworks) public var _supportedNetworks: [String] { get { supportedNetworks.map(\.rawValue) } set { supportedNetworks = newValue.map { PKPaymentNetwork($0) } } }
  @objc(merchantCapabilities) public var _merchantCapabilities: UInt { get { merchantCapabilities.rawValue } set { merchantCapabilities = PKMerchantCapability(rawValue: newValue) } }
  @objc(requiredBillingContactFields) public var _billingFields: Set<String> { get { Set(requiredBillingContactFields.map(\.rawValue)) } set { requiredBillingContactFields = Set(newValue.map { PKContactField(rawValue: $0) }) } }
  @objc(requiredShippingContactFields) public var _shippingFields: Set<String> { get { Set(requiredShippingContactFields.map(\.rawValue)) } set { requiredShippingContactFields = Set(newValue.map { PKContactField(rawValue: $0) }) } }
}
extension PKPaymentMethod { @objc(network) public var _network_: String? { network?.rawValue } }
extension PKPaymentSummaryItem { @objc(summaryItemWithLabel:amount:) public class func _item(_ label: String, _ amount: NSDecimalNumber) -> PKPaymentSummaryItem { PKPaymentSummaryItem(label: label, amount: amount) } }
extension PKPaymentAuthorizationViewController {
  @objc(canMakePaymentsUsingNetworks:) public class func _canPay(_ networks: [String]) -> Bool { canMakePayments(usingNetworks: networks.map { PKPaymentNetwork($0) }) }
  @objc(canMakePaymentsUsingNetworks:capabilities:) public class func _canPay(_ networks: [String], _ capabilities: UInt) -> Bool { canMakePayments(usingNetworks: networks.map { PKPaymentNetwork($0) }, capabilities: PKMerchantCapability(rawValue: capabilities)) }
}
