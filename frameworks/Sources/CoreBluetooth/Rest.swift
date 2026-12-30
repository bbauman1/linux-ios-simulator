// Names of CoreBluetooth that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CoreBluetooth: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CoreBluetooth: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CBCentralManager {
  public static func supports(_ a: CBCentralManager.Feature) -> Bool { _idle(); return false }
  public func registerForConnectionEvents(options: [CBConnectionEventMatchingOption : Any]? = nil) { _idle() }
}
extension CBCentralManager { public struct Feature: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let extendedScanAndConnect = Feature(rawValue: 1 << 0)
  public static let channelSounding = Feature(rawValue: 1 << 1)
} }
public enum CBConnectionEvent: Int, Sendable {
  case peerConnected
  case peerDisconnected
}
public struct CBConnectionEventMatchingOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let peripheralUUIDs = CBConnectionEventMatchingOption(rawValue: "peripheralUUIDs")
  public static let serviceUUIDs = CBConnectionEventMatchingOption(rawValue: "serviceUUIDs")
}
public enum CBCentralManagerState: Int, Sendable {
  case poweredOff
  case poweredOn
  case resetting
  case unauthorized
  case unknown
  case unsupported
}
extension CBCentralManagerDelegate {
  public func centralManager(_ a: CBCentralManager, connectionEventDidOccur: CBConnectionEvent, for c: CBPeripheral) {  }
  public func centralManagerDidUpdateState(_ a: CBCentralManager) {  }
  public func centralManager(_ a: CBCentralManager, didUpdateANCSAuthorizationFor: CBPeripheral) {  }
  public func centralManager(_ a: CBCentralManager, didDisconnectPeripheral: CBPeripheral, timestamp: CFAbsoluteTime, isReconnecting: Bool, error: (any Error)?) {  }
}
extension CBPeripheral {
  public func discoverIncludedServices(_ a: [CBUUID]?, for b: CBService) { _idle() }
  public func readValue(for a: CBDescriptor) { _idle() }
  public func writeValue(_ a: Data, for b: CBDescriptor) { _idle() }
  public func cancelChannelSoundingSession() { _idle() }
  public func startChannelSoundingSession(_ a: CBChannelSoundingSessionConfiguration) { _idle() }
}
open class CBL2CAPChannel: NSObject, @unchecked Sendable {
  open var inputStream: InputStream! = nil
  open var outputStream: OutputStream! = nil
  open var peer: CBPeer! = nil
}
extension CBPeripheralDelegate {
  public func peripheral(_ a: CBPeripheral, didDiscoverIncludedServicesFor: CBService, error: (any Error)?) {  }
  public func peripheral(_ a: CBPeripheral, didUpdateValueFor: CBDescriptor, error: (any Error)?) {  }
  public func peripheral(_ a: CBPeripheral, didWriteValueFor: CBDescriptor, error: (any Error)?) {  }
  public func peripheralDidUpdateRSSI(_ a: CBPeripheral, error: (any Error)?) {  }
  public func peripheral(_ a: CBPeripheral, didOpen: CBL2CAPChannel?, error: (any Error)?) {  }
  public func peripheral(_ a: CBPeripheral, didCompleteChannelSoundingSession: (any Error)?) {  }
  public func peripheral(_ a: CBPeripheral, didReceive: CBChannelSoundingProcedureResults?, error: (any Error)?) {  }
}
extension CBPeripheralManager {
  public static func authorizationStatus() -> CBPeripheralManagerAuthorizationStatus { _idle(); return .notDetermined }
  public func setDesiredConnectionLatency(_ a: CBPeripheralManagerConnectionLatency, for b: CBCentral) { _idle() }
  public func publishL2CAPChannel(withEncryption: Bool) { _idle() }
}
public enum CBPeripheralManagerAuthorizationStatus: Int, Sendable {
  case notDetermined
  case restricted
  case denied
  case authorized
}
public enum CBPeripheralManagerState: Int, Sendable {
  case unknown
  case resetting
  case unsupported
  case unauthorized
  case poweredOff
  case poweredOn
}
public enum CBPeripheralManagerConnectionLatency: Int, Sendable {
  case low
  case medium
  case high
}
extension CBPeripheralManagerDelegate {
  public func peripheralManagerDidUpdateState(_ a: CBPeripheralManager) {  }
  public func peripheralManager(_ a: CBPeripheralManager, didOpen: CBL2CAPChannel?, error: (any Error)?) {  }
}
extension CBAttributePermissions {
}
open class CBChannelSoundingProcedureResults: NSObject, @unchecked Sendable {
  open var distance: Double = 0
}
open class CBChannelSoundingSessionConfiguration: NSObject, @unchecked Sendable {
  open var role: CBChannelSoundingSessionConfiguration.Role = .initiator
  public convenience init(role: CBChannelSoundingSessionConfiguration.Role) { self.init(); self.role = role }
}
extension CBChannelSoundingSessionConfiguration { public enum Role: Int, Sendable {
  case initiator
} }
extension CBMutableService {
}
extension CBCharacteristicProperties {
}
extension CBMutableCharacteristic {
}
extension CBMutableDescriptor {
}
extension CBManager {
}
extension CBUUID {
}
extension CBError {
  public static var unknown: CBError.Code { .unknown }
  public static var invalidParameters: CBError.Code { .invalidParameters }
  public static var invalidHandle: CBError.Code { .invalidHandle }
  public static var notConnected: CBError.Code { .notConnected }
  public static var outOfSpace: CBError.Code { .outOfSpace }
  public static var operationCancelled: CBError.Code { .operationCancelled }
  public static var connectionTimeout: CBError.Code { .connectionTimeout }
  public static var peripheralDisconnected: CBError.Code { .peripheralDisconnected }
  public static var uuidNotAllowed: CBError.Code { .uuidNotAllowed }
  public static var alreadyAdvertising: CBError.Code { .alreadyAdvertising }
  public static var connectionFailed: CBError.Code { .connectionFailed }
  public static var connectionLimitReached: CBError.Code { .connectionLimitReached }
  public static var operationNotSupported: CBError.Code { .operationNotSupported }
  public static var unknownDevice: CBError.Code { .unknownDevice }
}
extension CBATTError {
  public static var success: CBATTError.Code { .success }
  public static var invalidHandle: CBATTError.Code { .invalidHandle }
  public static var readNotPermitted: CBATTError.Code { .readNotPermitted }
  public static var writeNotPermitted: CBATTError.Code { .writeNotPermitted }
  public static var invalidPdu: CBATTError.Code { .invalidPdu }
  public static var insufficientAuthentication: CBATTError.Code { .insufficientAuthentication }
  public static var requestNotSupported: CBATTError.Code { .requestNotSupported }
  public static var invalidOffset: CBATTError.Code { .invalidOffset }
  public static var insufficientAuthorization: CBATTError.Code { .insufficientAuthorization }
  public static var prepareQueueFull: CBATTError.Code { .prepareQueueFull }
  public static var attributeNotFound: CBATTError.Code { .attributeNotFound }
  public static var attributeNotLong: CBATTError.Code { .attributeNotLong }
  public static var insufficientEncryptionKeySize: CBATTError.Code { .insufficientEncryptionKeySize }
  public static var invalidAttributeValueLength: CBATTError.Code { .invalidAttributeValueLength }
  public static var unlikelyError: CBATTError.Code { .unlikelyError }
  public static var insufficientEncryption: CBATTError.Code { .insufficientEncryption }
  public static var unsupportedGroupType: CBATTError.Code { .unsupportedGroupType }
  public static var insufficientResources: CBATTError.Code { .insufficientResources }
}
public let CBCentralManagerRestoredStateScanServicesKey: String = "CBCentralManagerRestoredStateScanServicesKey"
public let CBCentralManagerRestoredStateScanOptionsKey: String = "CBCentralManagerRestoredStateScanOptionsKey"
public let CBConnectPeripheralOptionEnableAutoReconnect: String = "CBConnectPeripheralOptionEnableAutoReconnect"
public let CBConnectPeripheralOptionEnableTransportBridgingKey: String = "CBConnectPeripheralOptionEnableTransportBridgingKey"
public let CBConnectPeripheralOptionNotifyOnConnectionKey: String = "CBConnectPeripheralOptionNotifyOnConnectionKey"
public let CBConnectPeripheralOptionNotifyOnDisconnectionKey: String = "CBConnectPeripheralOptionNotifyOnDisconnectionKey"
public let CBConnectPeripheralOptionNotifyOnNotificationKey: String = "CBConnectPeripheralOptionNotifyOnNotificationKey"
public let CBConnectPeripheralOptionRequiresANCS: String = "CBConnectPeripheralOptionRequiresANCS"
public let CBConnectPeripheralOptionStartDelayKey: String = "CBConnectPeripheralOptionStartDelayKey"
public let CBAdvertisementDataOverflowServiceUUIDsKey: String = "CBAdvertisementDataOverflowServiceUUIDsKey"
public let CBAdvertisementDataSolicitedServiceUUIDsKey: String = "CBAdvertisementDataSolicitedServiceUUIDsKey"
public let CBPeripheralManagerOptionShowPowerAlertKey: String = "CBPeripheralManagerOptionShowPowerAlertKey"
public let CBPeripheralManagerOptionRestoreIdentifierKey: String = "CBPeripheralManagerOptionRestoreIdentifierKey"
public let CBPeripheralManagerRestoredStateServicesKey: String = "CBPeripheralManagerRestoredStateServicesKey"
public let CBPeripheralManagerRestoredStateAdvertisementDataKey: String = "CBPeripheralManagerRestoredStateAdvertisementDataKey"
public let CBUUIDCharacteristicObservationScheduleString: String = "CBUUIDCharacteristicObservationScheduleString"
public let CBUUIDCharacteristicExtendedPropertiesString: String = "CBUUIDCharacteristicExtendedPropertiesString"
public let CBUUIDCharacteristicUserDescriptionString: String = "CBUUIDCharacteristicUserDescriptionString"
public let CBUUIDClientCharacteristicConfigurationString: String = "CBUUIDClientCharacteristicConfigurationString"
public let CBUUIDServerCharacteristicConfigurationString: String = "CBUUIDServerCharacteristicConfigurationString"
public let CBUUIDCharacteristicFormatString: String = "CBUUIDCharacteristicFormatString"
public let CBUUIDCharacteristicAggregateFormatString: String = "CBUUIDCharacteristicAggregateFormatString"
public let CBUUIDL2CAPPSMCharacteristicString: String = "CBUUIDL2CAPPSMCharacteristicString"
public let CBCentralManagerOptionDeviceAccessForMedia: String = "CBCentralManagerOptionDeviceAccessForMedia"
public let CBUUIDCharacteristicValidRangeString: String = "CBUUIDCharacteristicValidRangeString"
