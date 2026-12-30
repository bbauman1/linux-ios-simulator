// Names of SystemConfiguration that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("SystemConfiguration: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("SystemConfiguration: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct SCDynamicStoreContext: @unchecked Sendable {
  public var copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil
  public var info: UnsafeMutableRawPointer? = nil
  public var release: ((UnsafeRawPointer) -> Void)? = nil
  public var retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? _missing() } set { _version = newValue } }
  public init() {  }
  public init(version: CFIndex, info: UnsafeMutableRawPointer? = nil, retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil, release: ((UnsafeRawPointer) -> Void)? = nil, copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
open class SCDynamicStore: NSObject, @unchecked Sendable {
}
open class SCNetworkInterface: NSObject, @unchecked Sendable {
}
open class SCBondStatus: NSObject, @unchecked Sendable {
}
open class SCNetworkProtocol: NSObject, @unchecked Sendable {
}
open class SCNetworkService: NSObject, @unchecked Sendable {
}
open class SCNetworkSet: NSObject, @unchecked Sendable {
}
open class SCNetworkConnection: NSObject, @unchecked Sendable {
}
public struct SCNetworkConnectionContext: @unchecked Sendable {
  public var copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil
  public var info: UnsafeMutableRawPointer? = nil
  public var release: ((UnsafeRawPointer) -> Void)? = nil
  public var retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? _missing() } set { _version = newValue } }
  public init() {  }
  public init(version: CFIndex, info: UnsafeMutableRawPointer? = nil, retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil, release: ((UnsafeRawPointer) -> Void)? = nil, copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
public enum SCNetworkConnectionStatus: Int32, Sendable {
  case invalid
  case disconnected
  case connecting
  case connected
  case disconnecting
}
public enum SCNetworkConnectionPPPStatus: Int32, Sendable {
  case disconnected
  case initializing
  case connectingLink
  case dialOnTraffic
  case negotiatingLink
  case authenticating
  case waitingForCallBack
  case negotiatingNetwork
  case connected
  case terminating
  case disconnectingLink
  case holdingLinkOff
  case suspended
  case waitingForRedial
}
extension SCNetworkReachabilityContext {
}
extension SCNetworkReachabilityFlags {
}
open class SCPreferences: NSObject, @unchecked Sendable {
}
public struct SCPreferencesContext: @unchecked Sendable {
  public var copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil
  public var info: UnsafeMutableRawPointer? = nil
  public var release: ((UnsafeRawPointer) -> Void)? = nil
  public var retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? _missing() } set { _version = newValue } }
  public init() {  }
  public init(version: CFIndex, info: UnsafeMutableRawPointer? = nil, retain: ((UnsafeRawPointer) -> UnsafeRawPointer)? = nil, release: ((UnsafeRawPointer) -> Void)? = nil, copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)? = nil) { self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription }
}
public struct SCPreferencesNotification: OptionSet, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public static let commit = SCPreferencesNotification(rawValue: 1 << 0)
  public static let apply = SCPreferencesNotification(rawValue: 1 << 1)
}
public func SCDynamicStoreAddTemporaryValue(_ a: SCDynamicStore, _ b: CFString, _ c: CFPropertyList) -> Bool { _idle(); return false }
public func SCDynamicStoreAddValue(_ a: SCDynamicStore?, _ b: CFString, _ c: CFPropertyList) -> Bool { _idle(); return false }
public func SCDynamicStoreSetMultiple(_ a: SCDynamicStore?, _ b: CFDictionary?, _ c: CFArray?, _ d: CFArray?) -> Bool { _idle(); return false }
public func SCDynamicStoreSetValue(_ a: SCDynamicStore?, _ b: CFString, _ c: CFPropertyList) -> Bool { _idle(); return false }
public func SCDynamicStoreCopyKeyList(_ a: SCDynamicStore?, _ b: CFString) -> CFArray? { _idle(); return nil }
public func SCDynamicStoreCopyMultiple(_ a: SCDynamicStore?, _ b: CFArray?, _ c: CFArray?) -> CFDictionary? { _idle(); return nil }
public func SCDynamicStoreCopyNotifiedKeys(_ a: SCDynamicStore) -> CFArray? { _idle(); return nil }
public func SCDynamicStoreCopyValue(_ a: SCDynamicStore?, _ b: CFString) -> CFPropertyList? { _idle(); return nil }
public func SCDynamicStoreNotifyValue(_ a: SCDynamicStore?, _ b: CFString) -> Bool { _idle(); return false }
public func SCDynamicStoreSetNotificationKeys(_ a: SCDynamicStore, _ b: CFArray?, _ c: CFArray?) -> Bool { _idle(); return false }
public func SCDynamicStoreSetDispatchQueue(_ a: SCDynamicStore, _ b: DispatchQueue?) -> Bool { _idle(); return false }
public func SCDynamicStoreRemoveValue(_ a: SCDynamicStore?, _ b: CFString) -> Bool { _idle(); return false }
public func SCDynamicStoreCreateRunLoopSource(_ a: CFAllocator?, _ b: SCDynamicStore, _ c: CFIndex) -> CFRunLoopSource? { _idle(); return nil }
public func SCDynamicStoreGetTypeID() -> CFTypeID { _missing("SCDynamicStoreGetTypeID") }
nonisolated(unsafe) public let kSCDynamicStoreUseSessionKeys: CFString = "kSCDynamicStoreUseSessionKeys"
public func SCDynamicStoreCopyComputerName(_ a: SCDynamicStore?, _ b: UnsafeMutablePointer<CFStringEncoding>?) -> CFString? { _idle(); return nil }
public func SCDynamicStoreCopyConsoleUser(_ a: SCDynamicStore?, _ b: UnsafeMutablePointer<uid_t>?, _ c: UnsafeMutablePointer<gid_t>?) -> CFString? { _idle(); return nil }
public func SCDynamicStoreCopyLocalHostName(_ a: SCDynamicStore?) -> CFString? { _idle(); return nil }
public func SCDynamicStoreCopyLocation(_ a: SCDynamicStore?) -> CFString? { _idle(); return nil }
public func SCDynamicStoreCopyProxies(_ a: SCDynamicStore?) -> CFDictionary? { _idle(); return nil }
public func SCDynamicStoreKeyCreateNetworkGlobalEntity(_ a: CFAllocator?, _ b: CFString, _ c: CFString) -> CFString { _idle(); return "SCDynamicStoreKeyCreateNetworkGlobalEntity" as NSString }
public func SCDynamicStoreKeyCreateNetworkInterface(_ a: CFAllocator?, _ b: CFString) -> CFString { _idle(); return "SCDynamicStoreKeyCreateNetworkInterface" as NSString }
public func SCDynamicStoreKeyCreateNetworkInterfaceEntity(_ a: CFAllocator?, _ b: CFString, _ c: CFString, _ d: CFString?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateNetworkInterfaceEntity" as NSString }
public func SCDynamicStoreKeyCreateNetworkServiceEntity(_ a: CFAllocator?, _ b: CFString, _ c: CFString, _ d: CFString?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateNetworkServiceEntity" as NSString }
public func SCDynamicStoreKeyCreateComputerName(_ a: CFAllocator?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateComputerName" as NSString }
public func SCDynamicStoreKeyCreateConsoleUser(_ a: CFAllocator?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateConsoleUser" as NSString }
public func SCDynamicStoreKeyCreateHostNames(_ a: CFAllocator?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateHostNames" as NSString }
public func SCDynamicStoreKeyCreateLocation(_ a: CFAllocator?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateLocation" as NSString }
public func SCDynamicStoreKeyCreateProxies(_ a: CFAllocator?) -> CFString { _idle(); return "SCDynamicStoreKeyCreateProxies" as NSString }
public let kSCNetworkFlagsTransientConnection: Int = 0
public let kSCNetworkFlagsReachable: Int = 0
public let kSCNetworkFlagsConnectionRequired: Int = 0
public let kSCNetworkFlagsConnectionAutomatic: Int = 0
public let kSCNetworkFlagsInterventionRequired: Int = 0
public let kSCNetworkFlagsIsLocalAddress: Int = 0
public let kSCNetworkFlagsIsDirect: Int = 0
public func SCBondInterfaceCopyAll(_ a: SCPreferences) -> CFArray { _idle(); return NSArray() }
public func SCBondInterfaceCopyAvailableMemberInterfaces(_ a: SCPreferences) -> CFArray { _idle(); return NSArray() }
public func SCBondStatusGetInterfaceStatus(_ a: SCBondStatus, _ b: SCNetworkInterface?) -> CFDictionary? { _idle(); return nil }
public func SCBondStatusGetMemberInterfaces(_ a: SCBondStatus) -> CFArray? { _idle(); return nil }
public func SCBondStatusGetTypeID() -> CFTypeID { _missing("SCBondStatusGetTypeID") }
public func SCNetworkInterfaceCopyAll() -> CFArray { _idle(); return NSArray() }
public func SCNetworkInterfaceCopyMTU(_ a: SCNetworkInterface, _ b: UnsafeMutablePointer<Int32>?, _ c: UnsafeMutablePointer<Int32>?, _ d: UnsafeMutablePointer<Int32>?) -> Bool { _idle(); return false }
public func SCNetworkInterfaceCopyMediaOptions(_ a: SCNetworkInterface, _ b: UnsafeMutablePointer<Unmanaged<CFDictionary>?>?, _ c: UnsafeMutablePointer<Unmanaged<CFDictionary>?>?, _ d: UnsafeMutablePointer<Unmanaged<CFArray>?>?, _ e: Bool) -> Bool { _idle(); return false }
public func SCNetworkInterfaceCopyMediaSubTypeOptions(_ a: CFArray, _ b: CFString) -> CFArray? { _idle(); return nil }
public func SCNetworkInterfaceCopyMediaSubTypes(_ a: CFArray) -> CFArray? { _idle(); return nil }
public func SCNetworkInterfaceCreateWithInterface(_ a: SCNetworkInterface, _ b: CFString) -> SCNetworkInterface? { _idle(); return nil }
public func SCNetworkInterfaceForceConfigurationRefresh(_ a: SCNetworkInterface) -> Bool { _idle(); return false }
public func SCNetworkInterfaceGetBSDName(_ a: SCNetworkInterface) -> CFString? { _idle(); return nil }
public func SCNetworkInterfaceGetConfiguration(_ a: SCNetworkInterface) -> CFDictionary? { _idle(); return nil }
public func SCNetworkInterfaceGetExtendedConfiguration(_ a: SCNetworkInterface, _ b: CFString) -> CFDictionary? { _idle(); return nil }
public func SCNetworkInterfaceGetHardwareAddressString(_ a: SCNetworkInterface) -> CFString? { _idle(); return nil }
public func SCNetworkInterfaceGetInterface(_ a: SCNetworkInterface) -> SCNetworkInterface? { _idle(); return nil }
public func SCNetworkInterfaceGetInterfaceType(_ a: SCNetworkInterface) -> CFString? { _idle(); return nil }
public func SCNetworkInterfaceGetLocalizedDisplayName(_ a: SCNetworkInterface) -> CFString? { _idle(); return nil }
public func SCNetworkInterfaceGetSupportedInterfaceTypes(_ a: SCNetworkInterface) -> CFArray? { _idle(); return nil }
public func SCNetworkInterfaceGetSupportedProtocolTypes(_ a: SCNetworkInterface) -> CFArray? { _idle(); return nil }
public func SCNetworkInterfaceGetTypeID() -> CFTypeID { _missing("SCNetworkInterfaceGetTypeID") }
public func SCNetworkInterfaceSetConfiguration(_ a: SCNetworkInterface, _ b: CFDictionary?) -> Bool { _idle(); return false }
public func SCNetworkInterfaceSetExtendedConfiguration(_ a: SCNetworkInterface, _ b: CFString, _ c: CFDictionary?) -> Bool { _idle(); return false }
public func SCNetworkInterfaceSetMTU(_ a: SCNetworkInterface, _ b: Int32) -> Bool { _idle(); return false }
public func SCNetworkInterfaceSetMediaOptions(_ a: SCNetworkInterface, _ b: CFString?, _ c: CFArray?) -> Bool { _idle(); return false }
public func SCNetworkProtocolGetConfiguration(_ a: SCNetworkProtocol) -> CFDictionary? { _idle(); return nil }
public func SCNetworkProtocolGetEnabled(_ a: SCNetworkProtocol) -> Bool { _idle(); return false }
public func SCNetworkProtocolGetProtocolType(_ a: SCNetworkProtocol) -> CFString? { _idle(); return nil }
public func SCNetworkProtocolGetTypeID() -> CFTypeID { _missing("SCNetworkProtocolGetTypeID") }
public func SCNetworkProtocolSetConfiguration(_ a: SCNetworkProtocol, _ b: CFDictionary?) -> Bool { _idle(); return false }
public func SCNetworkProtocolSetEnabled(_ a: SCNetworkProtocol, _ b: Bool) -> Bool { _idle(); return false }
public func SCNetworkServiceAddProtocolType(_ a: SCNetworkService, _ b: CFString) -> Bool { _idle(); return false }
public func SCNetworkServiceCopy(_ a: SCPreferences, _ b: CFString) -> SCNetworkService? { _idle(); return nil }
public func SCNetworkServiceCopyAll(_ a: SCPreferences) -> CFArray? { _idle(); return nil }
public func SCNetworkServiceCopyProtocol(_ a: SCNetworkService, _ b: CFString) -> SCNetworkProtocol? { _idle(); return nil }
public func SCNetworkServiceCopyProtocols(_ a: SCNetworkService) -> CFArray? { _idle(); return nil }
public func SCNetworkServiceCreate(_ a: SCPreferences, _ b: SCNetworkInterface) -> SCNetworkService? { _idle(); return nil }
public func SCNetworkServiceEstablishDefaultConfiguration(_ a: SCNetworkService) -> Bool { _idle(); return false }
public func SCNetworkServiceGetEnabled(_ a: SCNetworkService) -> Bool { _idle(); return false }
public func SCNetworkServiceGetInterface(_ a: SCNetworkService) -> SCNetworkInterface? { _idle(); return nil }
public func SCNetworkServiceGetName(_ a: SCNetworkService) -> CFString? { _idle(); return nil }
public func SCNetworkServiceGetServiceID(_ a: SCNetworkService) -> CFString? { _idle(); return nil }
public func SCNetworkServiceGetTypeID() -> CFTypeID { _missing("SCNetworkServiceGetTypeID") }
public func SCNetworkServiceRemove(_ a: SCNetworkService) -> Bool { _idle(); return false }
public func SCNetworkServiceRemoveProtocolType(_ a: SCNetworkService, _ b: CFString) -> Bool { _idle(); return false }
public func SCNetworkServiceSetEnabled(_ a: SCNetworkService, _ b: Bool) -> Bool { _idle(); return false }
public func SCNetworkServiceSetName(_ a: SCNetworkService, _ b: CFString?) -> Bool { _idle(); return false }
public func SCNetworkSetAddService(_ a: SCNetworkSet, _ b: SCNetworkService) -> Bool { _idle(); return false }
public func SCNetworkSetContainsInterface(_ a: SCNetworkSet, _ b: SCNetworkInterface) -> Bool { _idle(); return false }
public func SCNetworkSetCopy(_ a: SCPreferences, _ b: CFString) -> SCNetworkSet? { _idle(); return nil }
public func SCNetworkSetCopyAll(_ a: SCPreferences) -> CFArray? { _idle(); return nil }
public func SCNetworkSetCopyCurrent(_ a: SCPreferences) -> SCNetworkSet? { _idle(); return nil }
public func SCNetworkSetCopyServices(_ a: SCNetworkSet) -> CFArray? { _idle(); return nil }
public func SCNetworkSetCreate(_ a: SCPreferences) -> SCNetworkSet? { _idle(); return nil }
public func SCNetworkSetGetName(_ a: SCNetworkSet) -> CFString? { _idle(); return nil }
public func SCNetworkSetGetServiceOrder(_ a: SCNetworkSet) -> CFArray? { _idle(); return nil }
public func SCNetworkSetGetSetID(_ a: SCNetworkSet) -> CFString? { _idle(); return nil }
public func SCNetworkSetGetTypeID() -> CFTypeID { _missing("SCNetworkSetGetTypeID") }
public func SCNetworkSetRemove(_ a: SCNetworkSet) -> Bool { _idle(); return false }
public func SCNetworkSetRemoveService(_ a: SCNetworkSet, _ b: SCNetworkService) -> Bool { _idle(); return false }
public func SCNetworkSetSetCurrent(_ a: SCNetworkSet) -> Bool { _idle(); return false }
public func SCNetworkSetSetName(_ a: SCNetworkSet, _ b: CFString?) -> Bool { _idle(); return false }
public func SCNetworkSetSetServiceOrder(_ a: SCNetworkSet, _ b: CFArray) -> Bool { _idle(); return false }
public func SCVLANInterfaceCopyAll(_ a: SCPreferences) -> CFArray { _idle(); return NSArray() }
public func SCVLANInterfaceCopyAvailablePhysicalInterfaces() -> CFArray { _idle(); return NSArray() }
public let kSCBondStatusOK: Int = 0
public let kSCBondStatusLinkInvalid: Int = 0
public let kSCBondStatusNoPartner: Int = 0
public let kSCBondStatusNotInActiveGroup: Int = 0
public let kSCBondStatusUnknown: Int = 0
nonisolated(unsafe) public let kSCBondStatusDeviceAggregationStatus: CFString = "kSCBondStatusDeviceAggregationStatus"
nonisolated(unsafe) public let kSCBondStatusDeviceCollecting: CFString = "kSCBondStatusDeviceCollecting"
nonisolated(unsafe) public let kSCBondStatusDeviceDistributing: CFString = "kSCBondStatusDeviceDistributing"
nonisolated(unsafe) public let kSCNetworkInterfaceType6to4: CFString = "kSCNetworkInterfaceType6to4"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeBluetooth: CFString = "kSCNetworkInterfaceTypeBluetooth"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeBond: CFString = "kSCNetworkInterfaceTypeBond"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeEthernet: CFString = "kSCNetworkInterfaceTypeEthernet"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeFireWire: CFString = "kSCNetworkInterfaceTypeFireWire"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeIEEE80211: CFString = "kSCNetworkInterfaceTypeIEEE80211"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeIPSec: CFString = "kSCNetworkInterfaceTypeIPSec"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeIrDA: CFString = "kSCNetworkInterfaceTypeIrDA"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeL2TP: CFString = "kSCNetworkInterfaceTypeL2TP"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeModem: CFString = "kSCNetworkInterfaceTypeModem"
nonisolated(unsafe) public let kSCNetworkInterfaceTypePPP: CFString = "kSCNetworkInterfaceTypePPP"
nonisolated(unsafe) public let kSCNetworkInterfaceTypePPTP: CFString = "kSCNetworkInterfaceTypePPTP"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeSerial: CFString = "kSCNetworkInterfaceTypeSerial"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeVLAN: CFString = "kSCNetworkInterfaceTypeVLAN"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeWWAN: CFString = "kSCNetworkInterfaceTypeWWAN"
nonisolated(unsafe) public let kSCNetworkInterfaceTypeIPv4: CFString = "kSCNetworkInterfaceTypeIPv4"
// let kSCNetworkInterfaceIPv4: SCNetworkInterface
nonisolated(unsafe) public let kSCNetworkProtocolTypeDNS: CFString = "kSCNetworkProtocolTypeDNS"
nonisolated(unsafe) public let kSCNetworkProtocolTypeIPv4: CFString = "kSCNetworkProtocolTypeIPv4"
nonisolated(unsafe) public let kSCNetworkProtocolTypeIPv6: CFString = "kSCNetworkProtocolTypeIPv6"
nonisolated(unsafe) public let kSCNetworkProtocolTypeProxies: CFString = "kSCNetworkProtocolTypeProxies"
nonisolated(unsafe) public let kSCNetworkProtocolTypeSMB: CFString = "kSCNetworkProtocolTypeSMB"
public func SCNetworkConnectionGetTypeID() -> CFTypeID { _missing("SCNetworkConnectionGetTypeID") }
public func SCNetworkConnectionCopyUserPreferences(_ a: CFDictionary?, _ b: UnsafeMutablePointer<Unmanaged<CFString>?>, _ c: UnsafeMutablePointer<Unmanaged<CFDictionary>?>) -> Bool { _idle(); return false }
public func SCNetworkConnectionCopyServiceID(_ a: SCNetworkConnection) -> CFString? { _idle(); return nil }
public func SCNetworkConnectionGetStatus(_ a: SCNetworkConnection) -> SCNetworkConnectionStatus { _idle(); return .invalid }
public func SCNetworkConnectionCopyExtendedStatus(_ a: SCNetworkConnection) -> CFDictionary? { _idle(); return nil }
public func SCNetworkConnectionCopyStatistics(_ a: SCNetworkConnection) -> CFDictionary? { _idle(); return nil }
public func SCNetworkConnectionCopyUserOptions(_ a: SCNetworkConnection) -> CFDictionary? { _idle(); return nil }
public func SCNetworkConnectionStart(_ a: SCNetworkConnection, _ b: CFDictionary?, _ c: Bool) -> Bool { _idle(); return false }
public func SCNetworkConnectionStop(_ a: SCNetworkConnection, _ b: Bool) -> Bool { _idle(); return false }
public func SCNetworkConnectionScheduleWithRunLoop(_ a: SCNetworkConnection, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCNetworkConnectionUnscheduleFromRunLoop(_ a: SCNetworkConnection, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCNetworkConnectionSetDispatchQueue(_ a: SCNetworkConnection, _ b: DispatchQueue?) -> Bool { _idle(); return false }
public let kSCNetworkConnectionBytesIn: String = "kSCNetworkConnectionBytesIn"
public let kSCNetworkConnectionBytesOut: String = "kSCNetworkConnectionBytesOut"
public let kSCNetworkConnectionPacketsIn: String = "kSCNetworkConnectionPacketsIn"
public let kSCNetworkConnectionPacketsOut: String = "kSCNetworkConnectionPacketsOut"
public let kSCNetworkConnectionErrorsIn: String = "kSCNetworkConnectionErrorsIn"
public let kSCNetworkConnectionErrorsOut: String = "kSCNetworkConnectionErrorsOut"
public let kSCNetworkConnectionSelectionOptionOnDemandHostName: String = "kSCNetworkConnectionSelectionOptionOnDemandHostName"
public let kSCNetworkConnectionSelectionOptionOnDemandRetry: String = "kSCNetworkConnectionSelectionOptionOnDemandRetry"
public func SCNetworkReachabilityCreateWithAddressPair(_ a: CFAllocator?, _ b: UnsafePointer<sockaddr>?, _ c: UnsafePointer<sockaddr>?) -> SCNetworkReachability? { _idle(); return nil }
public func SCNetworkReachabilityGetTypeID() -> CFTypeID { _missing("SCNetworkReachabilityGetTypeID") }
public func SCNetworkReachabilityScheduleWithRunLoop(_ a: SCNetworkReachability, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCNetworkReachabilityUnscheduleFromRunLoop(_ a: SCNetworkReachability, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCPreferencesCreate(_ a: CFAllocator?, _ b: CFString, _ c: CFString?) -> SCPreferences? { _idle(); return nil }
public func SCPreferencesGetTypeID() -> CFTypeID { _missing("SCPreferencesGetTypeID") }
public func SCPreferencesCopyKeyList(_ a: SCPreferences) -> CFArray? { _idle(); return nil }
public func SCPreferencesGetSignature(_ a: SCPreferences) -> CFData? { _idle(); return nil }
public func SCPreferencesAddValue(_ a: SCPreferences, _ b: CFString, _ c: CFPropertyList) -> Bool { _idle(); return false }
public func SCPreferencesGetValue(_ a: SCPreferences, _ b: CFString) -> CFPropertyList? { _idle(); return nil }
public func SCPreferencesSetValue(_ a: SCPreferences, _ b: CFString, _ c: CFPropertyList) -> Bool { _idle(); return false }
public func SCPreferencesRemoveValue(_ a: SCPreferences, _ b: CFString) -> Bool { _idle(); return false }
public func SCPreferencesApplyChanges(_ a: SCPreferences) -> Bool { _idle(); return false }
public func SCPreferencesCommitChanges(_ a: SCPreferences) -> Bool { _idle(); return false }
public func SCPreferencesSynchronize(_ a: SCPreferences) { _idle() }
public func SCPreferencesScheduleWithRunLoop(_ a: SCPreferences, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCPreferencesUnscheduleFromRunLoop(_ a: SCPreferences, _ b: CFRunLoop, _ c: CFString) -> Bool { _idle(); return false }
public func SCPreferencesSetDispatchQueue(_ a: SCPreferences, _ b: DispatchQueue?) -> Bool { _idle(); return false }
public func SCPreferencesLock(_ a: SCPreferences, _ b: Bool) -> Bool { _idle(); return false }
public func SCPreferencesUnlock(_ a: SCPreferences) -> Bool { _idle(); return false }
public func SCPreferencesPathCreateUniqueChild(_ a: SCPreferences, _ b: CFString) -> CFString? { _idle(); return nil }
public func SCPreferencesPathSetValue(_ a: SCPreferences, _ b: CFString, _ c: CFDictionary) -> Bool { _idle(); return false }
public func SCPreferencesPathSetLink(_ a: SCPreferences, _ b: CFString, _ c: CFString) -> Bool { _idle(); return false }
public func SCPreferencesPathGetValue(_ a: SCPreferences, _ b: CFString) -> CFDictionary? { _idle(); return nil }
public func SCPreferencesPathGetLink(_ a: SCPreferences, _ b: CFString) -> CFString? { _idle(); return nil }
public func SCPreferencesPathRemoveValue(_ a: SCPreferences, _ b: CFString) -> Bool { _idle(); return false }
public func SCPreferencesSetComputerName(_ a: SCPreferences, _ b: CFString?, _ c: CFStringEncoding) -> Bool { _idle(); return false }
public func SCPreferencesSetLocalHostName(_ a: SCPreferences, _ b: CFString?) -> Bool { _idle(); return false }
nonisolated(unsafe) public let kSCPropInterfaceName: CFString = "kSCPropInterfaceName"
nonisolated(unsafe) public let kSCPropMACAddress: CFString = "kSCPropMACAddress"
nonisolated(unsafe) public let kSCPropUserDefinedName: CFString = "kSCPropUserDefinedName"
nonisolated(unsafe) public let kSCPropVersion: CFString = "kSCPropVersion"
nonisolated(unsafe) public let kSCPrefCurrentSet: CFString = "kSCPrefCurrentSet"
nonisolated(unsafe) public let kSCPrefNetworkServices: CFString = "kSCPrefNetworkServices"
nonisolated(unsafe) public let kSCPrefSets: CFString = "kSCPrefSets"
nonisolated(unsafe) public let kSCPrefSystem: CFString = "kSCPrefSystem"
nonisolated(unsafe) public let kSCCompNetwork: CFString = "kSCCompNetwork"
nonisolated(unsafe) public let kSCCompService: CFString = "kSCCompService"
nonisolated(unsafe) public let kSCCompGlobal: CFString = "kSCCompGlobal"
nonisolated(unsafe) public let kSCCompHostNames: CFString = "kSCCompHostNames"
nonisolated(unsafe) public let kSCCompInterface: CFString = "kSCCompInterface"
nonisolated(unsafe) public let kSCCompSystem: CFString = "kSCCompSystem"
nonisolated(unsafe) public let kSCCompUsers: CFString = "kSCCompUsers"
nonisolated(unsafe) public let kSCCompAnyRegex: CFString = "kSCCompAnyRegex"
nonisolated(unsafe) public let kSCPropNetOverridePrimary: CFString = "kSCPropNetOverridePrimary"
nonisolated(unsafe) public let kSCPropNetServiceOrder: CFString = "kSCPropNetServiceOrder"
nonisolated(unsafe) public let kSCPropNetPPPOverridePrimary: CFString = "kSCPropNetPPPOverridePrimary"
nonisolated(unsafe) public let kSCPropNetInterfaces: CFString = "kSCPropNetInterfaces"
nonisolated(unsafe) public let kSCPropNetLocalHostName: CFString = "kSCPropNetLocalHostName"
nonisolated(unsafe) public let kSCEntNetAirPort: CFString = "kSCEntNetAirPort"
nonisolated(unsafe) public let kSCEntNetDHCP: CFString = "kSCEntNetDHCP"
nonisolated(unsafe) public let kSCEntNetDNS: CFString = "kSCEntNetDNS"
nonisolated(unsafe) public let kSCEntNetEthernet: CFString = "kSCEntNetEthernet"
nonisolated(unsafe) public let kSCEntNetFireWire: CFString = "kSCEntNetFireWire"
nonisolated(unsafe) public let kSCEntNetInterface: CFString = "kSCEntNetInterface"
nonisolated(unsafe) public let kSCEntNetIPSec: CFString = "kSCEntNetIPSec"
nonisolated(unsafe) public let kSCEntNetIPv4: CFString = "kSCEntNetIPv4"
nonisolated(unsafe) public let kSCEntNetIPv6: CFString = "kSCEntNetIPv6"
nonisolated(unsafe) public let kSCEntNetL2TP: CFString = "kSCEntNetL2TP"
nonisolated(unsafe) public let kSCEntNetLink: CFString = "kSCEntNetLink"
nonisolated(unsafe) public let kSCEntNetModem: CFString = "kSCEntNetModem"
nonisolated(unsafe) public let kSCEntNetPPP: CFString = "kSCEntNetPPP"
nonisolated(unsafe) public let kSCEntNetPPPoE: CFString = "kSCEntNetPPPoE"
nonisolated(unsafe) public let kSCEntNetPPPSerial: CFString = "kSCEntNetPPPSerial"
nonisolated(unsafe) public let kSCEntNetPPTP: CFString = "kSCEntNetPPTP"
nonisolated(unsafe) public let kSCEntNetProxies: CFString = "kSCEntNetProxies"
nonisolated(unsafe) public let kSCEntNetSMB: CFString = "kSCEntNetSMB"
nonisolated(unsafe) public let kSCEntNet6to4: CFString = "kSCEntNet6to4"
nonisolated(unsafe) public let kSCPropNetDNSDomainName: CFString = "kSCPropNetDNSDomainName"
nonisolated(unsafe) public let kSCPropNetDNSOptions: CFString = "kSCPropNetDNSOptions"
nonisolated(unsafe) public let kSCPropNetDNSSearchDomains: CFString = "kSCPropNetDNSSearchDomains"
nonisolated(unsafe) public let kSCPropNetDNSSearchOrder: CFString = "kSCPropNetDNSSearchOrder"
nonisolated(unsafe) public let kSCPropNetDNSServerAddresses: CFString = "kSCPropNetDNSServerAddresses"
nonisolated(unsafe) public let kSCPropNetDNSServerPort: CFString = "kSCPropNetDNSServerPort"
nonisolated(unsafe) public let kSCPropNetDNSServerTimeout: CFString = "kSCPropNetDNSServerTimeout"
nonisolated(unsafe) public let kSCPropNetDNSSortList: CFString = "kSCPropNetDNSSortList"
nonisolated(unsafe) public let kSCPropNetDNSSupplementalMatchDomains: CFString = "kSCPropNetDNSSupplementalMatchDomains"
nonisolated(unsafe) public let kSCPropNetDNSSupplementalMatchOrders: CFString = "kSCPropNetDNSSupplementalMatchOrders"
nonisolated(unsafe) public let kSCPropNetEthernetMediaSubType: CFString = "kSCPropNetEthernetMediaSubType"
nonisolated(unsafe) public let kSCPropNetEthernetMediaOptions: CFString = "kSCPropNetEthernetMediaOptions"
nonisolated(unsafe) public let kSCPropNetEthernetMTU: CFString = "kSCPropNetEthernetMTU"
nonisolated(unsafe) public let kSCPropNetInterfaceDeviceName: CFString = "kSCPropNetInterfaceDeviceName"
nonisolated(unsafe) public let kSCPropNetInterfaceHardware: CFString = "kSCPropNetInterfaceHardware"
nonisolated(unsafe) public let kSCPropNetInterfaceType: CFString = "kSCPropNetInterfaceType"
nonisolated(unsafe) public let kSCPropNetInterfaceSubType: CFString = "kSCPropNetInterfaceSubType"
nonisolated(unsafe) public let kSCPropNetInterfaceSupportsModemOnHold: CFString = "kSCPropNetInterfaceSupportsModemOnHold"
nonisolated(unsafe) public let kSCValNetInterfaceTypeEthernet: CFString = "kSCValNetInterfaceTypeEthernet"
nonisolated(unsafe) public let kSCValNetInterfaceTypeFireWire: CFString = "kSCValNetInterfaceTypeFireWire"
nonisolated(unsafe) public let kSCValNetInterfaceTypePPP: CFString = "kSCValNetInterfaceTypePPP"
nonisolated(unsafe) public let kSCValNetInterfaceType6to4: CFString = "kSCValNetInterfaceType6to4"
nonisolated(unsafe) public let kSCValNetInterfaceTypeIPSec: CFString = "kSCValNetInterfaceTypeIPSec"
nonisolated(unsafe) public let kSCValNetInterfaceSubTypePPPoE: CFString = "kSCValNetInterfaceSubTypePPPoE"
nonisolated(unsafe) public let kSCValNetInterfaceSubTypePPPSerial: CFString = "kSCValNetInterfaceSubTypePPPSerial"
nonisolated(unsafe) public let kSCValNetInterfaceSubTypeL2TP: CFString = "kSCValNetInterfaceSubTypeL2TP"
nonisolated(unsafe) public let kSCValNetInterfaceSubTypePPTP: CFString = "kSCValNetInterfaceSubTypePPTP"
nonisolated(unsafe) public let kSCPropNetIPSecLocalIdentifier: CFString = "kSCPropNetIPSecLocalIdentifier"
nonisolated(unsafe) public let kSCPropNetIPSecLocalIdentifierType: CFString = "kSCPropNetIPSecLocalIdentifierType"
nonisolated(unsafe) public let kSCPropNetIPSecAuthenticationMethod: CFString = "kSCPropNetIPSecAuthenticationMethod"
nonisolated(unsafe) public let kSCPropNetIPSecSharedSecret: CFString = "kSCPropNetIPSecSharedSecret"
nonisolated(unsafe) public let kSCPropNetIPSecSharedSecretEncryption: CFString = "kSCPropNetIPSecSharedSecretEncryption"
nonisolated(unsafe) public let kSCPropNetIPSecLocalCertificate: CFString = "kSCPropNetIPSecLocalCertificate"
nonisolated(unsafe) public let kSCPropNetIPSecConnectTime: CFString = "kSCPropNetIPSecConnectTime"
nonisolated(unsafe) public let kSCPropNetIPSecRemoteAddress: CFString = "kSCPropNetIPSecRemoteAddress"
nonisolated(unsafe) public let kSCPropNetIPSecStatus: CFString = "kSCPropNetIPSecStatus"
nonisolated(unsafe) public let kSCPropNetIPSecXAuthEnabled: CFString = "kSCPropNetIPSecXAuthEnabled"
nonisolated(unsafe) public let kSCPropNetIPSecXAuthName: CFString = "kSCPropNetIPSecXAuthName"
nonisolated(unsafe) public let kSCPropNetIPSecXAuthPassword: CFString = "kSCPropNetIPSecXAuthPassword"
nonisolated(unsafe) public let kSCPropNetIPSecXAuthPasswordEncryption: CFString = "kSCPropNetIPSecXAuthPasswordEncryption"
nonisolated(unsafe) public let kSCValNetIPSecAuthenticationMethodSharedSecret: CFString = "kSCValNetIPSecAuthenticationMethodSharedSecret"
nonisolated(unsafe) public let kSCValNetIPSecAuthenticationMethodCertificate: CFString = "kSCValNetIPSecAuthenticationMethodCertificate"
nonisolated(unsafe) public let kSCValNetIPSecAuthenticationMethodHybrid: CFString = "kSCValNetIPSecAuthenticationMethodHybrid"
nonisolated(unsafe) public let kSCValNetIPSecLocalIdentifierTypeKeyID: CFString = "kSCValNetIPSecLocalIdentifierTypeKeyID"
nonisolated(unsafe) public let kSCValNetIPSecSharedSecretEncryptionKeychain: CFString = "kSCValNetIPSecSharedSecretEncryptionKeychain"
nonisolated(unsafe) public let kSCValNetIPSecXAuthPasswordEncryptionKeychain: CFString = "kSCValNetIPSecXAuthPasswordEncryptionKeychain"
nonisolated(unsafe) public let kSCValNetIPSecXAuthPasswordEncryptionPrompt: CFString = "kSCValNetIPSecXAuthPasswordEncryptionPrompt"
nonisolated(unsafe) public let kSCPropNetIPv4Addresses: CFString = "kSCPropNetIPv4Addresses"
nonisolated(unsafe) public let kSCPropNetIPv4ConfigMethod: CFString = "kSCPropNetIPv4ConfigMethod"
nonisolated(unsafe) public let kSCPropNetIPv4DHCPClientID: CFString = "kSCPropNetIPv4DHCPClientID"
nonisolated(unsafe) public let kSCPropNetIPv4Router: CFString = "kSCPropNetIPv4Router"
nonisolated(unsafe) public let kSCPropNetIPv4SubnetMasks: CFString = "kSCPropNetIPv4SubnetMasks"
nonisolated(unsafe) public let kSCPropNetIPv4DestAddresses: CFString = "kSCPropNetIPv4DestAddresses"
nonisolated(unsafe) public let kSCPropNetIPv4BroadcastAddresses: CFString = "kSCPropNetIPv4BroadcastAddresses"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodAutomatic: CFString = "kSCValNetIPv4ConfigMethodAutomatic"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodBOOTP: CFString = "kSCValNetIPv4ConfigMethodBOOTP"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodDHCP: CFString = "kSCValNetIPv4ConfigMethodDHCP"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodINFORM: CFString = "kSCValNetIPv4ConfigMethodINFORM"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodLinkLocal: CFString = "kSCValNetIPv4ConfigMethodLinkLocal"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodManual: CFString = "kSCValNetIPv4ConfigMethodManual"
nonisolated(unsafe) public let kSCValNetIPv4ConfigMethodPPP: CFString = "kSCValNetIPv4ConfigMethodPPP"
nonisolated(unsafe) public let kSCPropNetIPv6Addresses: CFString = "kSCPropNetIPv6Addresses"
nonisolated(unsafe) public let kSCPropNetIPv6ConfigMethod: CFString = "kSCPropNetIPv6ConfigMethod"
nonisolated(unsafe) public let kSCPropNetIPv6DestAddresses: CFString = "kSCPropNetIPv6DestAddresses"
nonisolated(unsafe) public let kSCPropNetIPv6Flags: CFString = "kSCPropNetIPv6Flags"
nonisolated(unsafe) public let kSCPropNetIPv6PrefixLength: CFString = "kSCPropNetIPv6PrefixLength"
nonisolated(unsafe) public let kSCPropNetIPv6Router: CFString = "kSCPropNetIPv6Router"
nonisolated(unsafe) public let kSCValNetIPv6ConfigMethodAutomatic: CFString = "kSCValNetIPv6ConfigMethodAutomatic"
nonisolated(unsafe) public let kSCValNetIPv6ConfigMethodLinkLocal: CFString = "kSCValNetIPv6ConfigMethodLinkLocal"
nonisolated(unsafe) public let kSCValNetIPv6ConfigMethodManual: CFString = "kSCValNetIPv6ConfigMethodManual"
nonisolated(unsafe) public let kSCValNetIPv6ConfigMethodRouterAdvertisement: CFString = "kSCValNetIPv6ConfigMethodRouterAdvertisement"
nonisolated(unsafe) public let kSCValNetIPv6ConfigMethod6to4: CFString = "kSCValNetIPv6ConfigMethod6to4"
nonisolated(unsafe) public let kSCPropNet6to4Relay: CFString = "kSCPropNet6to4Relay"
nonisolated(unsafe) public let kSCPropNetLinkActive: CFString = "kSCPropNetLinkActive"
nonisolated(unsafe) public let kSCPropNetLinkDetaching: CFString = "kSCPropNetLinkDetaching"
nonisolated(unsafe) public let kSCPropNetModemAccessPointName: CFString = "kSCPropNetModemAccessPointName"
nonisolated(unsafe) public let kSCPropNetModemConnectionPersonality: CFString = "kSCPropNetModemConnectionPersonality"
nonisolated(unsafe) public let kSCPropNetModemConnectionScript: CFString = "kSCPropNetModemConnectionScript"
nonisolated(unsafe) public let kSCPropNetModemConnectSpeed: CFString = "kSCPropNetModemConnectSpeed"
nonisolated(unsafe) public let kSCPropNetModemDataCompression: CFString = "kSCPropNetModemDataCompression"
nonisolated(unsafe) public let kSCPropNetModemDeviceContextID: CFString = "kSCPropNetModemDeviceContextID"
nonisolated(unsafe) public let kSCPropNetModemDeviceModel: CFString = "kSCPropNetModemDeviceModel"
nonisolated(unsafe) public let kSCPropNetModemDeviceVendor: CFString = "kSCPropNetModemDeviceVendor"
nonisolated(unsafe) public let kSCPropNetModemDialMode: CFString = "kSCPropNetModemDialMode"
nonisolated(unsafe) public let kSCPropNetModemErrorCorrection: CFString = "kSCPropNetModemErrorCorrection"
nonisolated(unsafe) public let kSCPropNetModemHoldCallWaitingAudibleAlert: CFString = "kSCPropNetModemHoldCallWaitingAudibleAlert"
nonisolated(unsafe) public let kSCPropNetModemHoldDisconnectOnAnswer: CFString = "kSCPropNetModemHoldDisconnectOnAnswer"
nonisolated(unsafe) public let kSCPropNetModemHoldEnabled: CFString = "kSCPropNetModemHoldEnabled"
nonisolated(unsafe) public let kSCPropNetModemHoldReminder: CFString = "kSCPropNetModemHoldReminder"
nonisolated(unsafe) public let kSCPropNetModemHoldReminderTime: CFString = "kSCPropNetModemHoldReminderTime"
nonisolated(unsafe) public let kSCPropNetModemNote: CFString = "kSCPropNetModemNote"
nonisolated(unsafe) public let kSCPropNetModemPulseDial: CFString = "kSCPropNetModemPulseDial"
nonisolated(unsafe) public let kSCPropNetModemSpeaker: CFString = "kSCPropNetModemSpeaker"
nonisolated(unsafe) public let kSCPropNetModemSpeed: CFString = "kSCPropNetModemSpeed"
nonisolated(unsafe) public let kSCValNetModemDialModeIgnoreDialTone: CFString = "kSCValNetModemDialModeIgnoreDialTone"
nonisolated(unsafe) public let kSCValNetModemDialModeManual: CFString = "kSCValNetModemDialModeManual"
nonisolated(unsafe) public let kSCValNetModemDialModeWaitForDialTone: CFString = "kSCValNetModemDialModeWaitForDialTone"
nonisolated(unsafe) public let kSCPropNetPPPACSPEnabled: CFString = "kSCPropNetPPPACSPEnabled"
nonisolated(unsafe) public let kSCPropNetPPPConnectTime: CFString = "kSCPropNetPPPConnectTime"
nonisolated(unsafe) public let kSCPropNetPPPDeviceLastCause: CFString = "kSCPropNetPPPDeviceLastCause"
nonisolated(unsafe) public let kSCPropNetPPPDialOnDemand: CFString = "kSCPropNetPPPDialOnDemand"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectOnFastUserSwitch: CFString = "kSCPropNetPPPDisconnectOnFastUserSwitch"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectOnIdle: CFString = "kSCPropNetPPPDisconnectOnIdle"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectOnIdleTimer: CFString = "kSCPropNetPPPDisconnectOnIdleTimer"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectOnLogout: CFString = "kSCPropNetPPPDisconnectOnLogout"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectOnSleep: CFString = "kSCPropNetPPPDisconnectOnSleep"
nonisolated(unsafe) public let kSCPropNetPPPDisconnectTime: CFString = "kSCPropNetPPPDisconnectTime"
nonisolated(unsafe) public let kSCPropNetPPPIdleReminderTimer: CFString = "kSCPropNetPPPIdleReminderTimer"
nonisolated(unsafe) public let kSCPropNetPPPIdleReminder: CFString = "kSCPropNetPPPIdleReminder"
nonisolated(unsafe) public let kSCPropNetPPPLastCause: CFString = "kSCPropNetPPPLastCause"
nonisolated(unsafe) public let kSCPropNetPPPLogfile: CFString = "kSCPropNetPPPLogfile"
nonisolated(unsafe) public let kSCPropNetPPPPlugins: CFString = "kSCPropNetPPPPlugins"
nonisolated(unsafe) public let kSCPropNetPPPRetryConnectTime: CFString = "kSCPropNetPPPRetryConnectTime"
nonisolated(unsafe) public let kSCPropNetPPPSessionTimer: CFString = "kSCPropNetPPPSessionTimer"
nonisolated(unsafe) public let kSCPropNetPPPStatus: CFString = "kSCPropNetPPPStatus"
nonisolated(unsafe) public let kSCPropNetPPPUseSessionTimer: CFString = "kSCPropNetPPPUseSessionTimer"
nonisolated(unsafe) public let kSCPropNetPPPVerboseLogging: CFString = "kSCPropNetPPPVerboseLogging"
nonisolated(unsafe) public let kSCPropNetPPPAuthEAPPlugins: CFString = "kSCPropNetPPPAuthEAPPlugins"
nonisolated(unsafe) public let kSCPropNetPPPAuthName: CFString = "kSCPropNetPPPAuthName"
nonisolated(unsafe) public let kSCPropNetPPPAuthPassword: CFString = "kSCPropNetPPPAuthPassword"
nonisolated(unsafe) public let kSCPropNetPPPAuthPasswordEncryption: CFString = "kSCPropNetPPPAuthPasswordEncryption"
nonisolated(unsafe) public let kSCPropNetPPPAuthPrompt: CFString = "kSCPropNetPPPAuthPrompt"
nonisolated(unsafe) public let kSCPropNetPPPAuthProtocol: CFString = "kSCPropNetPPPAuthProtocol"
nonisolated(unsafe) public let kSCPropNetPPPCommAlternateRemoteAddress: CFString = "kSCPropNetPPPCommAlternateRemoteAddress"
nonisolated(unsafe) public let kSCPropNetPPPCommConnectDelay: CFString = "kSCPropNetPPPCommConnectDelay"
nonisolated(unsafe) public let kSCPropNetPPPCommDisplayTerminalWindow: CFString = "kSCPropNetPPPCommDisplayTerminalWindow"
nonisolated(unsafe) public let kSCPropNetPPPCommRedialCount: CFString = "kSCPropNetPPPCommRedialCount"
nonisolated(unsafe) public let kSCPropNetPPPCommRedialEnabled: CFString = "kSCPropNetPPPCommRedialEnabled"
nonisolated(unsafe) public let kSCPropNetPPPCommRedialInterval: CFString = "kSCPropNetPPPCommRedialInterval"
nonisolated(unsafe) public let kSCPropNetPPPCommRemoteAddress: CFString = "kSCPropNetPPPCommRemoteAddress"
nonisolated(unsafe) public let kSCPropNetPPPCommTerminalScript: CFString = "kSCPropNetPPPCommTerminalScript"
nonisolated(unsafe) public let kSCPropNetPPPCommUseTerminalScript: CFString = "kSCPropNetPPPCommUseTerminalScript"
nonisolated(unsafe) public let kSCPropNetPPPCCPEnabled: CFString = "kSCPropNetPPPCCPEnabled"
nonisolated(unsafe) public let kSCPropNetPPPCCPMPPE40Enabled: CFString = "kSCPropNetPPPCCPMPPE40Enabled"
nonisolated(unsafe) public let kSCPropNetPPPCCPMPPE128Enabled: CFString = "kSCPropNetPPPCCPMPPE128Enabled"
nonisolated(unsafe) public let kSCPropNetPPPIPCPCompressionVJ: CFString = "kSCPropNetPPPIPCPCompressionVJ"
nonisolated(unsafe) public let kSCPropNetPPPIPCPUsePeerDNS: CFString = "kSCPropNetPPPIPCPUsePeerDNS"
nonisolated(unsafe) public let kSCPropNetPPPLCPEchoEnabled: CFString = "kSCPropNetPPPLCPEchoEnabled"
nonisolated(unsafe) public let kSCPropNetPPPLCPEchoFailure: CFString = "kSCPropNetPPPLCPEchoFailure"
nonisolated(unsafe) public let kSCPropNetPPPLCPEchoInterval: CFString = "kSCPropNetPPPLCPEchoInterval"
nonisolated(unsafe) public let kSCPropNetPPPLCPCompressionACField: CFString = "kSCPropNetPPPLCPCompressionACField"
nonisolated(unsafe) public let kSCPropNetPPPLCPCompressionPField: CFString = "kSCPropNetPPPLCPCompressionPField"
nonisolated(unsafe) public let kSCPropNetPPPLCPMRU: CFString = "kSCPropNetPPPLCPMRU"
nonisolated(unsafe) public let kSCPropNetPPPLCPMTU: CFString = "kSCPropNetPPPLCPMTU"
nonisolated(unsafe) public let kSCPropNetPPPLCPReceiveACCM: CFString = "kSCPropNetPPPLCPReceiveACCM"
nonisolated(unsafe) public let kSCPropNetPPPLCPTransmitACCM: CFString = "kSCPropNetPPPLCPTransmitACCM"
nonisolated(unsafe) public let kSCValNetPPPAuthPasswordEncryptionKeychain: CFString = "kSCValNetPPPAuthPasswordEncryptionKeychain"
nonisolated(unsafe) public let kSCValNetPPPAuthPasswordEncryptionToken: CFString = "kSCValNetPPPAuthPasswordEncryptionToken"
nonisolated(unsafe) public let kSCValNetPPPAuthPromptBefore: CFString = "kSCValNetPPPAuthPromptBefore"
nonisolated(unsafe) public let kSCValNetPPPAuthPromptAfter: CFString = "kSCValNetPPPAuthPromptAfter"
nonisolated(unsafe) public let kSCValNetPPPAuthProtocolCHAP: CFString = "kSCValNetPPPAuthProtocolCHAP"
nonisolated(unsafe) public let kSCValNetPPPAuthProtocolEAP: CFString = "kSCValNetPPPAuthProtocolEAP"
nonisolated(unsafe) public let kSCValNetPPPAuthProtocolMSCHAP1: CFString = "kSCValNetPPPAuthProtocolMSCHAP1"
nonisolated(unsafe) public let kSCValNetPPPAuthProtocolMSCHAP2: CFString = "kSCValNetPPPAuthProtocolMSCHAP2"
nonisolated(unsafe) public let kSCValNetPPPAuthProtocolPAP: CFString = "kSCValNetPPPAuthProtocolPAP"
nonisolated(unsafe) public let kSCPropNetL2TPIPSecSharedSecret: CFString = "kSCPropNetL2TPIPSecSharedSecret"
nonisolated(unsafe) public let kSCPropNetL2TPIPSecSharedSecretEncryption: CFString = "kSCPropNetL2TPIPSecSharedSecretEncryption"
nonisolated(unsafe) public let kSCPropNetL2TPTransport: CFString = "kSCPropNetL2TPTransport"
nonisolated(unsafe) public let kSCValNetL2TPIPSecSharedSecretEncryptionKeychain: CFString = "kSCValNetL2TPIPSecSharedSecretEncryptionKeychain"
nonisolated(unsafe) public let kSCValNetL2TPTransportIP: CFString = "kSCValNetL2TPTransportIP"
nonisolated(unsafe) public let kSCValNetL2TPTransportIPSec: CFString = "kSCValNetL2TPTransportIPSec"
nonisolated(unsafe) public let kSCPropNetProxiesExceptionsList: CFString = "kSCPropNetProxiesExceptionsList"
nonisolated(unsafe) public let kSCPropNetProxiesExcludeSimpleHostnames: CFString = "kSCPropNetProxiesExcludeSimpleHostnames"
nonisolated(unsafe) public let kSCPropNetProxiesFTPEnable: CFString = "kSCPropNetProxiesFTPEnable"
nonisolated(unsafe) public let kSCPropNetProxiesFTPPassive: CFString = "kSCPropNetProxiesFTPPassive"
nonisolated(unsafe) public let kSCPropNetProxiesFTPPort: CFString = "kSCPropNetProxiesFTPPort"
nonisolated(unsafe) public let kSCPropNetProxiesFTPProxy: CFString = "kSCPropNetProxiesFTPProxy"
nonisolated(unsafe) public let kSCPropNetProxiesGopherEnable: CFString = "kSCPropNetProxiesGopherEnable"
nonisolated(unsafe) public let kSCPropNetProxiesGopherPort: CFString = "kSCPropNetProxiesGopherPort"
nonisolated(unsafe) public let kSCPropNetProxiesGopherProxy: CFString = "kSCPropNetProxiesGopherProxy"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPEnable: CFString = "kSCPropNetProxiesHTTPEnable"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPPort: CFString = "kSCPropNetProxiesHTTPPort"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPProxy: CFString = "kSCPropNetProxiesHTTPProxy"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPSEnable: CFString = "kSCPropNetProxiesHTTPSEnable"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPSPort: CFString = "kSCPropNetProxiesHTTPSPort"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPSProxy: CFString = "kSCPropNetProxiesHTTPSProxy"
nonisolated(unsafe) public let kSCPropNetProxiesRTSPEnable: CFString = "kSCPropNetProxiesRTSPEnable"
nonisolated(unsafe) public let kSCPropNetProxiesRTSPPort: CFString = "kSCPropNetProxiesRTSPPort"
nonisolated(unsafe) public let kSCPropNetProxiesRTSPProxy: CFString = "kSCPropNetProxiesRTSPProxy"
nonisolated(unsafe) public let kSCPropNetProxiesSOCKSEnable: CFString = "kSCPropNetProxiesSOCKSEnable"
nonisolated(unsafe) public let kSCPropNetProxiesSOCKSPort: CFString = "kSCPropNetProxiesSOCKSPort"
nonisolated(unsafe) public let kSCPropNetProxiesSOCKSProxy: CFString = "kSCPropNetProxiesSOCKSProxy"
nonisolated(unsafe) public let kSCPropNetProxiesProxyAutoConfigEnable: CFString = "kSCPropNetProxiesProxyAutoConfigEnable"
nonisolated(unsafe) public let kSCPropNetProxiesProxyAutoConfigJavaScript: CFString = "kSCPropNetProxiesProxyAutoConfigJavaScript"
nonisolated(unsafe) public let kSCPropNetProxiesProxyAutoConfigURLString: CFString = "kSCPropNetProxiesProxyAutoConfigURLString"
nonisolated(unsafe) public let kSCPropNetProxiesProxyAutoDiscoveryEnable: CFString = "kSCPropNetProxiesProxyAutoDiscoveryEnable"
nonisolated(unsafe) public let kSCPropNetSMBNetBIOSName: CFString = "kSCPropNetSMBNetBIOSName"
nonisolated(unsafe) public let kSCPropNetSMBNetBIOSNodeType: CFString = "kSCPropNetSMBNetBIOSNodeType"
nonisolated(unsafe) public let kSCPropNetSMBWINSAddresses: CFString = "kSCPropNetSMBWINSAddresses"
nonisolated(unsafe) public let kSCPropNetSMBWorkgroup: CFString = "kSCPropNetSMBWorkgroup"
nonisolated(unsafe) public let kSCValNetSMBNetBIOSNodeTypeBroadcast: CFString = "kSCValNetSMBNetBIOSNodeTypeBroadcast"
nonisolated(unsafe) public let kSCValNetSMBNetBIOSNodeTypePeer: CFString = "kSCValNetSMBNetBIOSNodeTypePeer"
nonisolated(unsafe) public let kSCValNetSMBNetBIOSNodeTypeMixed: CFString = "kSCValNetSMBNetBIOSNodeTypeMixed"
nonisolated(unsafe) public let kSCValNetSMBNetBIOSNodeTypeHybrid: CFString = "kSCValNetSMBNetBIOSNodeTypeHybrid"
nonisolated(unsafe) public let kSCEntUsersConsoleUser: CFString = "kSCEntUsersConsoleUser"
nonisolated(unsafe) public let kSCPropSystemComputerName: CFString = "kSCPropSystemComputerName"
nonisolated(unsafe) public let kSCPropSystemComputerNameEncoding: CFString = "kSCPropSystemComputerNameEncoding"
nonisolated(unsafe) public let kSCDynamicStoreDomainFile: CFString = "kSCDynamicStoreDomainFile"
nonisolated(unsafe) public let kSCDynamicStoreDomainPlugin: CFString = "kSCDynamicStoreDomainPlugin"
nonisolated(unsafe) public let kSCDynamicStoreDomainSetup: CFString = "kSCDynamicStoreDomainSetup"
nonisolated(unsafe) public let kSCDynamicStoreDomainState: CFString = "kSCDynamicStoreDomainState"
nonisolated(unsafe) public let kSCDynamicStoreDomainPrefs: CFString = "kSCDynamicStoreDomainPrefs"
nonisolated(unsafe) public let kSCDynamicStorePropSetupCurrentSet: CFString = "kSCDynamicStorePropSetupCurrentSet"
nonisolated(unsafe) public let kSCDynamicStorePropSetupLastUpdated: CFString = "kSCDynamicStorePropSetupLastUpdated"
nonisolated(unsafe) public let kSCDynamicStorePropNetInterfaces: CFString = "kSCDynamicStorePropNetInterfaces"
nonisolated(unsafe) public let kSCDynamicStorePropNetPrimaryInterface: CFString = "kSCDynamicStorePropNetPrimaryInterface"
nonisolated(unsafe) public let kSCDynamicStorePropNetPrimaryService: CFString = "kSCDynamicStorePropNetPrimaryService"
nonisolated(unsafe) public let kSCDynamicStorePropNetServiceIDs: CFString = "kSCDynamicStorePropNetServiceIDs"
nonisolated(unsafe) public let kSCResvLink: CFString = "kSCResvLink"
nonisolated(unsafe) public let kSCResvInactive: CFString = "kSCResvInactive"
public func SCCopyLastError() -> CFError { _missing("SCCopyLastError") }
public func SCError() -> Int32 { _idle(); return 0 }
public func SCErrorString(_ a: Int32) -> UnsafePointer<CChar> { _missing("SCErrorString") }
public let kSCStatusOK: Int = 0
public let kSCStatusFailed: Int = 0
public let kSCStatusInvalidArgument: Int = 0
public let kSCStatusAccessError: Int = 0
public let kSCStatusNoKey: Int = 0
public let kSCStatusKeyExists: Int = 0
public let kSCStatusLocked: Int = 0
public let kSCStatusNeedLock: Int = 0
public let kSCStatusNoStoreSession: Int = 0
public let kSCStatusNoStoreServer: Int = 0
public let kSCStatusNotifierActive: Int = 0
public let kSCStatusNoPrefsSession: Int = 0
public let kSCStatusPrefsBusy: Int = 0
public let kSCStatusNoConfigFile: Int = 0
public let kSCStatusNoLink: Int = 0
public let kSCStatusStale: Int = 0
public let kSCStatusMaxLink: Int = 0
public let kSCStatusReachabilityUnknown: Int = 0
public let kSCStatusConnectionNoService: Int = 0
public let kSCStatusConnectionIgnore: Int = 0
nonisolated(unsafe) public let kCFErrorDomainSystemConfiguration: CFString = "kCFErrorDomainSystemConfiguration"
nonisolated(unsafe) public let kSCPropNetProxiesFTPUser: CFString = "kSCPropNetProxiesFTPUser"
nonisolated(unsafe) public let kSCPropNetProxiesGopherUser: CFString = "kSCPropNetProxiesGopherUser"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPSUser: CFString = "kSCPropNetProxiesHTTPSUser"
nonisolated(unsafe) public let kSCPropNetProxiesHTTPUser: CFString = "kSCPropNetProxiesHTTPUser"
nonisolated(unsafe) public let kSCPropNetProxiesRTSPUser: CFString = "kSCPropNetProxiesRTSPUser"
nonisolated(unsafe) public let kSCPropNetProxiesSOCKSUser: CFString = "kSCPropNetProxiesSOCKSUser"
