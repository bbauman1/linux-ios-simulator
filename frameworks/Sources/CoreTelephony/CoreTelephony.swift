@_exported import Foundation

// A device without a SIM card, as Apple's simulator is.

public let CTRadioAccessTechnologyGPRS = "CTRadioAccessTechnologyGPRS", CTRadioAccessTechnologyEdge = "CTRadioAccessTechnologyEdge", CTRadioAccessTechnologyWCDMA = "CTRadioAccessTechnologyWCDMA"
public let CTRadioAccessTechnologyHSDPA = "CTRadioAccessTechnologyHSDPA", CTRadioAccessTechnologyHSUPA = "CTRadioAccessTechnologyHSUPA", CTRadioAccessTechnologyCDMA1x = "CTRadioAccessTechnologyCDMA1x"
public let CTRadioAccessTechnologyCDMAEVDORev0 = "CTRadioAccessTechnologyCDMAEVDORev0", CTRadioAccessTechnologyCDMAEVDORevA = "CTRadioAccessTechnologyCDMAEVDORevA"
public let CTRadioAccessTechnologyCDMAEVDORevB = "CTRadioAccessTechnologyCDMAEVDORevB", CTRadioAccessTechnologyeHRPD = "CTRadioAccessTechnologyeHRPD"
public let CTRadioAccessTechnologyLTE = "CTRadioAccessTechnologyLTE", CTRadioAccessTechnologyNRNSA = "CTRadioAccessTechnologyNRNSA", CTRadioAccessTechnologyNR = "CTRadioAccessTechnologyNR"
extension Notification.Name { public static let CTServiceRadioAccessTechnologyDidChange = Notification.Name("CTServiceRadioAccessTechnologyDidChangeNotification") }

open class CTCarrier: NSObject, @unchecked Sendable {
  open var carrierName: String? { nil }
  open var mobileCountryCode: String? { nil }
  open var mobileNetworkCode: String? { nil }
  open var isoCountryCode: String? { nil }
  open var allowsVOIP: Bool { true }
}
public protocol CTTelephonyNetworkInfoDelegate: NSObjectProtocol { func dataServiceIdentifierDidChange(_ identifier: String) }
extension CTTelephonyNetworkInfoDelegate { public func dataServiceIdentifierDidChange(_ identifier: String) {} }
open class CTTelephonyNetworkInfo: NSObject, @unchecked Sendable {
  open weak var delegate: (any CTTelephonyNetworkInfoDelegate)?
  open var dataServiceIdentifier: String? { nil }
  open var serviceSubscriberCellularProviders: [String: CTCarrier]? { nil }
  open var serviceSubscriberCellularProvidersDidUpdateNotifier: ((String) -> Void)?
  open var serviceCurrentRadioAccessTechnology: [String: String]? { nil }
  open var subscriberCellularProvider: CTCarrier? { nil }
  open var currentRadioAccessTechnology: String? { nil }
}
public enum CTCellularDataRestrictedState: UInt, Sendable { case restrictedStateUnknown, restricted, notRestricted }
open class CTCellularData: NSObject, @unchecked Sendable {
  open var restrictedState: CTCellularDataRestrictedState { .restrictedStateUnknown }
  open var cellularDataRestrictionDidUpdateNotifier: ((CTCellularDataRestrictedState) -> Void)? {
    didSet { nonisolated(unsafe) let tell = cellularDataRestrictionDidUpdateNotifier; DispatchQueue.global().async { tell?(.restrictedStateUnknown) } }
  }
}
