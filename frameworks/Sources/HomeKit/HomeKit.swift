// The names of Apple's HomeKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("HomeKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class HMHomeManager: NSObject, @unchecked Sendable {
  open var authorizationStatus: HMHomeManagerAuthorizationStatus = [.determined, .authorized]
  open var homes: [HMHome] = []
  /// Homes, rooms, zones and scenes are kept while the app runs. No accessory can be found here.
  open weak var delegate: (any HMHomeManagerDelegate)? { didSet { DispatchQueue.main.async { [weak self] in if let self { delegate?.homeManagerDidUpdateHomes(self) } } } }
  open var primaryHome: HMHome? = nil
  open func addHome(withName: String, completionHandler: @escaping (HMHome?, (any Error)?) -> Void) {
    let new = HMHome(); new.name = withName; if homes.isEmpty { new.isPrimary = true; primaryHome = new }; homes.append(new); completionHandler(new, nil)
  }
  open func removeHome(_ a: HMHome, completionHandler: @escaping ((any Error)?) -> Void) { homes.removeAll { $0 === a }; if primaryHome === a { primaryHome = homes.first; primaryHome?.isPrimary = true }; completionHandler(nil) }
  open func addProvisionalHome(named: String, configuration: HMHomeManager.ProvisionalConfiguration) async throws -> HMHome { throw _unavailable() }
  open func findVendorAccessory(hapPublicKey: Data, completionHandler: @escaping (HMAccessory?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func updatePrimaryHome(_ a: HMHome, completionHandler: @escaping ((any Error)?) -> Void) { primaryHome?.isPrimary = false; a.isPrimary = true; primaryHome = a; completionHandler(nil) }
  open func addHome(withName: String) async throws -> HMHome { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMHome, any Error>) in addHome(withName: withName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeHome(_ a: HMHome) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeHome(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func findVendorAccessory(hapPublicKey: Data) async throws -> HMAccessory { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMAccessory, any Error>) in findVendorAccessory(hapPublicKey: hapPublicKey, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func updatePrimaryHome(_ a: HMHome) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updatePrimaryHome(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public struct HMHomeManagerAuthorizationStatus: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let determined = HMHomeManagerAuthorizationStatus(rawValue: 1 << 0)
  public static let authorized = HMHomeManagerAuthorizationStatus(rawValue: 4)
  public static let restricted = HMHomeManagerAuthorizationStatus(rawValue: 2)
}
open class HMHome: NSObject, @unchecked Sendable {
  open weak var delegate: (any HMHomeDelegate)? = nil
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var isPrimary: Bool = false
  open var rooms: [HMRoom] = []
  open var zones: [HMZone] = []
  open var accessories: [HMAccessory] = []
  open var supportsAddingNetworkRouter: Bool = false
  open var serviceGroups: [HMServiceGroup] = []
  open var homeHubState: HMHomeHubState = .connected
  open var actionSets: [HMActionSet] = []
  open var triggers: [HMTrigger] = []
  private var _currentUser: HMUser?; open var currentUser: HMUser { get { if let it = _currentUser { return it }; let it: HMUser = HMUser(); _currentUser = it; return it } set { _currentUser = newValue } }
  open var isProvisionalHome: Bool = false
  open var users: [HMUser] = []
  open var matterControllerID: String = ""
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { name = a; completionHandler(nil) }
  open func roomForEntireHome() -> HMRoom { HMRoom() }
  open func addRoom(withName: String, completionHandler: @escaping (HMRoom?, (any Error)?) -> Void) { let new = HMRoom(); new.name = withName; rooms.append(new); completionHandler(new, nil) }
  open func removeRoom(_ a: HMRoom, completionHandler: @escaping ((any Error)?) -> Void) { rooms.removeAll { $0 === a }; completionHandler(nil) }
  open func addZone(withName: String, completionHandler: @escaping (HMZone?, (any Error)?) -> Void) { let new = HMZone(); new.name = withName; zones.append(new); completionHandler(new, nil) }
  open func removeZone(_ a: HMZone, completionHandler: @escaping ((any Error)?) -> Void) { zones.removeAll { $0 === a }; completionHandler(nil) }
  open func addAndSetupAccessories(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addAndSetupAccessories(with: HMAccessorySetupPayload, completionHandler: @escaping ([HMAccessory]?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func addAccessory(_ a: HMAccessory, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func assignAccessory(_ a: HMAccessory, to: HMRoom, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeAccessory(_ a: HMAccessory, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func unblockAccessory(_ a: HMAccessory, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func servicesWithTypes(_ a: [String]) -> [HMService]? { nil }
  open func addServiceGroup(withName: String, completionHandler: @escaping (HMServiceGroup?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func removeServiceGroup(_ a: HMServiceGroup, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addActionSet(withName: String, completionHandler: @escaping (HMActionSet?, (any Error)?) -> Void) { let new = HMActionSet(); new.name = withName; actionSets.append(new); completionHandler(new, nil) }
  open func removeActionSet(_ a: HMActionSet, completionHandler: @escaping ((any Error)?) -> Void) { actionSets.removeAll { $0 === a }; completionHandler(nil) }
  open func executeActionSet(_ a: HMActionSet, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func builtinActionSet(ofType: String) -> HMActionSet? { nil }
  open func addTrigger(_ a: HMTrigger, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeTrigger(_ a: HMTrigger, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func manageUsers(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func homeAccessControl(for a: HMUser) -> HMHomeAccessControl { HMHomeAccessControl() }
  open func isProvisionalHome(forPairingIdentifier: String) async throws -> Bool { throw _unavailable() }
  open func transferProvisionalHome(connectionDetails: HMHome.ProvisionalHomeConnectionDetails, targetHomeUniqueIdentifier: UUID) async throws(HMHome.ProvisionalHomeTransferError) -> HMHome.ProvisionalHomeTransferResult { HMHome.ProvisionalHomeTransferResult() }
  open func addUser(completionHandler: @escaping (HMUser?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func removeUser(_ a: HMUser, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addRoom(withName: String) async throws -> HMRoom { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMRoom, any Error>) in addRoom(withName: withName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeRoom(_ a: HMRoom) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeRoom(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addZone(withName: String) async throws -> HMZone { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMZone, any Error>) in addZone(withName: withName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeZone(_ a: HMZone) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeZone(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addAndSetupAccessories() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addAndSetupAccessories(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addAndSetupAccessories(with: HMAccessorySetupPayload) async throws -> [HMAccessory] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[HMAccessory], any Error>) in addAndSetupAccessories(with: with, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func addAccessory(_ a: HMAccessory) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addAccessory(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func assignAccessory(_ a: HMAccessory, to: HMRoom) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in assignAccessory(a, to: to, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeAccessory(_ a: HMAccessory) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeAccessory(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func unblockAccessory(_ a: HMAccessory) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in unblockAccessory(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addServiceGroup(withName: String) async throws -> HMServiceGroup { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMServiceGroup, any Error>) in addServiceGroup(withName: withName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeServiceGroup(_ a: HMServiceGroup) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeServiceGroup(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addActionSet(withName: String) async throws -> HMActionSet { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMActionSet, any Error>) in addActionSet(withName: withName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeActionSet(_ a: HMActionSet) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeActionSet(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func executeActionSet(_ a: HMActionSet) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in executeActionSet(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addTrigger(_ a: HMTrigger) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addTrigger(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeTrigger(_ a: HMTrigger) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeTrigger(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func manageUsers() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in manageUsers(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addUser() async throws -> HMUser { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMUser, any Error>) in addUser(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func removeUser(_ a: HMUser) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeUser(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public protocol HMHomeDelegate: NSObjectProtocol {
  func homeDidUpdateName(_ a: HMHome)
  func home(_ a: HMHome, didAdd: HMAccessory)
  func home(_ a: HMHome, didUpdate: HMRoom, for c: HMAccessory)
  func home(_ a: HMHome, didRemove: HMAccessory)
  func home(_ a: HMHome, didAdd: HMRoom)
  func home(_ a: HMHome, didUpdateNameFor: HMRoom)
  func home(_ a: HMHome, didAdd: HMRoom, to: HMZone)
  func home(_ a: HMHome, didRemove: HMRoom, from: HMZone)
  func home(_ a: HMHome, didRemove: HMRoom)
  func home(_ a: HMHome, didAdd: HMZone)
  func home(_ a: HMHome, didUpdateNameFor: HMZone)
  func home(_ a: HMHome, didRemove: HMZone)
  func home(_ a: HMHome, didAdd: HMUser)
  func home(_ a: HMHome, didRemove: HMUser)
  func homeDidUpdateAccessControl(forCurrentUser: HMHome)
  func home(_ a: HMHome, didUpdate: HMHomeHubState)
  func homeDidUpdateSupportedFeatures(_ a: HMHome)
  func home(_ a: HMHome, didAdd: HMServiceGroup)
  func home(_ a: HMHome, didUpdateNameFor: HMServiceGroup)
  func home(_ a: HMHome, didAdd: HMService, to: HMServiceGroup)
  func home(_ a: HMHome, didRemove: HMService, from: HMServiceGroup)
  func home(_ a: HMHome, didRemove: HMServiceGroup)
  func home(_ a: HMHome, didAdd: HMActionSet)
  func home(_ a: HMHome, didUpdateNameFor: HMActionSet)
  func home(_ a: HMHome, didUpdateActionsFor: HMActionSet)
  func home(_ a: HMHome, didRemove: HMActionSet)
  func home(_ a: HMHome, didAdd: HMTrigger)
  func home(_ a: HMHome, didUpdateNameFor: HMTrigger)
  func home(_ a: HMHome, didUpdate: HMTrigger)
  func home(_ a: HMHome, didRemove: HMTrigger)
  func home(_ a: HMHome, didEncounterError: any Error, for c: HMAccessory)
  func home(_ a: HMHome, didUnblockAccessory: HMAccessory)
}
extension HMHomeDelegate {
  public func homeDidUpdateName(_ a: HMHome) {  }
  public func home(_ a: HMHome, didAdd: HMAccessory) {  }
  public func home(_ a: HMHome, didUpdate: HMRoom, for c: HMAccessory) {  }
  public func home(_ a: HMHome, didRemove: HMAccessory) {  }
  public func home(_ a: HMHome, didAdd: HMRoom) {  }
  public func home(_ a: HMHome, didUpdateNameFor: HMRoom) {  }
  public func home(_ a: HMHome, didAdd: HMRoom, to: HMZone) {  }
  public func home(_ a: HMHome, didRemove: HMRoom, from: HMZone) {  }
  public func home(_ a: HMHome, didRemove: HMRoom) {  }
  public func home(_ a: HMHome, didAdd: HMZone) {  }
  public func home(_ a: HMHome, didUpdateNameFor: HMZone) {  }
  public func home(_ a: HMHome, didRemove: HMZone) {  }
  public func home(_ a: HMHome, didAdd: HMUser) {  }
  public func home(_ a: HMHome, didRemove: HMUser) {  }
  public func homeDidUpdateAccessControl(forCurrentUser: HMHome) {  }
  public func home(_ a: HMHome, didUpdate: HMHomeHubState) {  }
  public func homeDidUpdateSupportedFeatures(_ a: HMHome) {  }
  public func home(_ a: HMHome, didAdd: HMServiceGroup) {  }
  public func home(_ a: HMHome, didUpdateNameFor: HMServiceGroup) {  }
  public func home(_ a: HMHome, didAdd: HMService, to: HMServiceGroup) {  }
  public func home(_ a: HMHome, didRemove: HMService, from: HMServiceGroup) {  }
  public func home(_ a: HMHome, didRemove: HMServiceGroup) {  }
  public func home(_ a: HMHome, didAdd: HMActionSet) {  }
  public func home(_ a: HMHome, didUpdateNameFor: HMActionSet) {  }
  public func home(_ a: HMHome, didUpdateActionsFor: HMActionSet) {  }
  public func home(_ a: HMHome, didRemove: HMActionSet) {  }
  public func home(_ a: HMHome, didAdd: HMTrigger) {  }
  public func home(_ a: HMHome, didUpdateNameFor: HMTrigger) {  }
  public func home(_ a: HMHome, didUpdate: HMTrigger) {  }
  public func home(_ a: HMHome, didRemove: HMTrigger) {  }
  public func home(_ a: HMHome, didEncounterError: any Error, for c: HMAccessory) {  }
  public func home(_ a: HMHome, didUnblockAccessory: HMAccessory) {  }
}
public enum HMHomeHubState: UInt, Sendable {
  case connected = 1
  case disconnected = 2
  case notAvailable = 0
}
open class HMRoom: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var accessories: [HMAccessory] = []
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { name = a; completionHandler(nil) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMZone: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var rooms: [HMRoom] = []
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addRoom(_ a: HMRoom, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeRoom(_ a: HMRoom, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addRoom(_ a: HMRoom) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addRoom(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeRoom(_ a: HMRoom) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeRoom(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMAccessorySetupPayload: NSObject, @unchecked Sendable {
  public convenience init?(url: URL? = nil) { self.init() }
  public convenience init?(url: URL, ownershipToken: HMAccessoryOwnershipToken? = nil) { self.init() }
  public convenience init?(URL: URL? = nil) { self.init() }
  public convenience init?(URL: URL, ownershipToken: HMAccessoryOwnershipToken? = nil) { self.init() }
}
open class HMAccessoryOwnershipToken: NSObject, @unchecked Sendable {
  public convenience init?(data: Data) { self.init() }
}
open class HMAccessory: NSObject, @unchecked Sendable {
  open weak var delegate: (any HMAccessoryDelegate)? = nil
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var identifier: UUID = UUID()
  private var _category: HMAccessoryCategory?; open var category: HMAccessoryCategory { get { if let it = _category { return it }; let it: HMAccessoryCategory = HMAccessoryCategory(); _category = it; return it } set { _category = newValue } }
  open var room: HMRoom? = nil
  open var profiles: [HMAccessoryProfile] = []
  open var cameraProfiles: [HMCameraProfile]? = nil
  open var isReachable: Bool = false
  open var isBlocked: Bool = false
  open var supportsIdentify: Bool = false
  open var services: [HMService] = []
  open var isBridged: Bool = false
  open var uniqueIdentifiersForBridgedAccessories: [UUID]? = nil
  open var identifiersForBridgedAccessories: [UUID]? = nil
  open var firmwareVersion: String? = nil
  open var manufacturer: String? = nil
  open var model: String? = nil
  open var manufacturerFeatures: [HMAccessory.ManufacturerFeature] = []
  open var matterNodeID: UInt64? = nil
  open var bridgedAccessories: [HMAccessory] = []
  open var hapInstanceID: UInt64? = nil
  open var home: HMHome? = nil
  open var isVendorAccessory: Bool = false
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func identify(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func showManufacturerExtension(for a: HMAccessory.ManufacturerFeature.Kind, featureID: String? = nil) async throws { throw _unavailable() }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func identify() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in identify(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public protocol HMAccessoryDelegate: NSObjectProtocol {
  func accessoryDidUpdateName(_ a: HMAccessory)
  func accessoryDidUpdateReachability(_ a: HMAccessory)
  func accessoryDidUpdateServices(_ a: HMAccessory)
  func accessory(_ a: HMAccessory, didUpdateNameFor: HMService)
  func accessory(_ a: HMAccessory, service: HMService, didUpdateValueFor: HMCharacteristic)
  func accessory(_ a: HMAccessory, didUpdateAssociatedServiceTypeFor: HMService)
  func accessory(_ a: HMAccessory, didAdd: HMAccessoryProfile)
  func accessory(_ a: HMAccessory, didRemove: HMAccessoryProfile)
  func accessory(_ a: HMAccessory, didUpdateFirmwareVersion: String)
}
extension HMAccessoryDelegate {
  public func accessoryDidUpdateName(_ a: HMAccessory) {  }
  public func accessoryDidUpdateReachability(_ a: HMAccessory) {  }
  public func accessoryDidUpdateServices(_ a: HMAccessory) {  }
  public func accessory(_ a: HMAccessory, didUpdateNameFor: HMService) {  }
  public func accessory(_ a: HMAccessory, service: HMService, didUpdateValueFor: HMCharacteristic) {  }
  public func accessory(_ a: HMAccessory, didUpdateAssociatedServiceTypeFor: HMService) {  }
  public func accessory(_ a: HMAccessory, didAdd: HMAccessoryProfile) {  }
  public func accessory(_ a: HMAccessory, didRemove: HMAccessoryProfile) {  }
  public func accessory(_ a: HMAccessory, didUpdateFirmwareVersion: String) {  }
}
open class HMAccessoryCategory: NSObject, @unchecked Sendable {
  open var categoryType: String = ""
  open var localizedDescription: String = ""
}
open class HMAccessoryProfile: NSObject, @unchecked Sendable {
  open var accessory: HMAccessory? = nil
  open var services: [HMService] = []
  open var uniqueIdentifier: UUID = UUID()
}
open class HMNetworkConfigurationProfile: HMAccessoryProfile, @unchecked Sendable {
  open var isNetworkAccessRestricted: Bool = false
  open weak var delegate: (any HMNetworkConfigurationProfileDelegate)? = nil
}
public protocol HMNetworkConfigurationProfileDelegate: NSObjectProtocol {
  func profileDidUpdateNetworkAccessMode(_ a: HMNetworkConfigurationProfile)
}
extension HMNetworkConfigurationProfileDelegate {
  public func profileDidUpdateNetworkAccessMode(_ a: HMNetworkConfigurationProfile) {  }
}
open class HMCameraProfile: HMAccessoryProfile, @unchecked Sendable {
  open var settingsControl: HMCameraSettingsControl? = nil
  open var microphoneControl: HMCameraAudioControl? = nil
  open var speakerControl: HMCameraAudioControl? = nil
  open var streamControl: HMCameraStreamControl? = nil
  open var snapshotControl: HMCameraSnapshotControl? = nil
}
open class HMCameraSettingsControl: HMCameraControl, @unchecked Sendable {
  open var currentHorizontalTilt: HMCharacteristic? = nil
  open var targetHorizontalTilt: HMCharacteristic? = nil
  open var currentVerticalTilt: HMCharacteristic? = nil
  open var targetVerticalTilt: HMCharacteristic? = nil
  open var opticalZoom: HMCharacteristic? = nil
  open var digitalZoom: HMCharacteristic? = nil
  open var imageMirroring: HMCharacteristic? = nil
  open var imageRotation: HMCharacteristic? = nil
  open var nightVision: HMCharacteristic? = nil
}
open class HMCameraControl: NSObject, @unchecked Sendable {
}
open class HMCameraAudioControl: HMCameraControl, @unchecked Sendable {
  open var mute: HMCharacteristic? = nil
  open var volume: HMCharacteristic? = nil
}
open class HMCameraStreamControl: HMCameraControl, @unchecked Sendable {
  open var cameraStream: HMCameraStream? = nil
  open var streamState: HMCameraStreamState = .notStreaming
  open weak var delegate: (any HMCameraStreamControlDelegate)? = nil
  open func startStream() {  }
  open func stopStream() {  }
}
open class HMCameraStream: HMCameraSource, @unchecked Sendable {
  open var audioStreamSetting: HMCameraAudioStreamSetting = .muted
  open func updateAudioStreamSetting(_ a: HMCameraAudioStreamSetting, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func setAudioStreamSetting(_ a: HMCameraAudioStreamSetting) { audioStreamSetting = a }
  open func updateAudioStreamSetting(_ a: HMCameraAudioStreamSetting) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateAudioStreamSetting(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum HMCameraAudioStreamSetting: UInt, Sendable {
  case muted = 1
  case incomingAudioAllowed = 2
  case bidirectionalAudioAllowed = 3
}
public enum HMCameraStreamState: UInt, Sendable {
  case notStreaming = 4
  case starting = 1
  case stopping = 3
  case streaming = 2
}
public protocol HMCameraStreamControlDelegate: NSObjectProtocol {
  func cameraStreamControlDidStartStream(_ a: HMCameraStreamControl)
  func cameraStreamControl(_ a: HMCameraStreamControl, didStopStreamWithError: (any Error)?)
}
extension HMCameraStreamControlDelegate {
  public func cameraStreamControlDidStartStream(_ a: HMCameraStreamControl) {  }
  public func cameraStreamControl(_ a: HMCameraStreamControl, didStopStreamWithError: (any Error)?) {  }
}
open class HMCameraSnapshotControl: HMCameraControl, @unchecked Sendable {
  open var mostRecentSnapshot: HMCameraSnapshot? = nil
  open weak var delegate: (any HMCameraSnapshotControlDelegate)? = nil
  open func takeSnapshot() {  }
}
open class HMCameraSnapshot: HMCameraSource, @unchecked Sendable {
  open var captureDate: Date = Date(timeIntervalSince1970: 0)
}
public protocol HMCameraSnapshotControlDelegate: NSObjectProtocol {
  func cameraSnapshotControl(_ a: HMCameraSnapshotControl, didTake: HMCameraSnapshot?, error: (any Error)?)
  func cameraSnapshotControlDidUpdateMostRecentSnapshot(_ a: HMCameraSnapshotControl)
}
extension HMCameraSnapshotControlDelegate {
  public func cameraSnapshotControl(_ a: HMCameraSnapshotControl, didTake: HMCameraSnapshot?, error: (any Error)?) {  }
  public func cameraSnapshotControlDidUpdateMostRecentSnapshot(_ a: HMCameraSnapshotControl) {  }
}
public struct CameraView: @unchecked Sendable {
  public init(source: HMCameraSource) {  }
  init() {}
}
open class HMCameraSource: NSObject, @unchecked Sendable {
  open var aspectRatio: Double = 0
}
@preconcurrency @MainActor open class HMCameraView: UIView {
  open var cameraSource: HMCameraSource? = nil
}
open class HMService: NSObject, @unchecked Sendable {
  open var characteristics: [HMCharacteristic] = []
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var serviceType: String = ""
  open var localizedDescription: String = ""
  open var isPrimaryService: Bool = false
  open var isUserInteractive: Bool = false
  open var associatedServiceType: String? = nil
  open var linkedServices: [HMService]? = nil
  open var accessory: HMAccessory? = nil
  open var matterEndpointID: UInt16? = nil
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateAssociatedServiceType(_ a: String?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateAssociatedServiceType(_ a: String?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateAssociatedServiceType(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMCharacteristic: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: UUID = UUID()
  open var localizedDescription: String = ""
  open var properties: [String] = []
  open var characteristicType: String = ""
  open var value: Any? = nil
  open var metadata: HMCharacteristicMetadata? = nil
  open var isNotificationEnabled: Bool = false
  open var service: HMService? = nil
  open func readValue(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func writeValue(_ a: Any?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateAuthorizationData(_ a: Data?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func enableNotification(_ a: Bool, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func readValue() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in readValue(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func writeValue(_ a: Any?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in writeValue(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateAuthorizationData(_ a: Data?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateAuthorizationData(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func enableNotification(_ a: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in enableNotification(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum HMCharacteristicValueChargingState: Int, Sendable {
  case none
  case inProgress
  case notChargeable
}
public enum HMCharacteristicValueContactState: Int, Sendable {
  case detected
  case none
}
public enum HMCharacteristicValueBatteryStatus: Int, Sendable {
  case normal
  case low
}
public enum HMCharacteristicValueInputEvent: Int, Sendable {
  case singlePress
  case doublePress
  case longPress
}
public enum HMCharacteristicValuePowerModeSelection: Int, Sendable {
  case hide = 1
  case show = 0
}
public enum HMCharacteristicValueTemperatureUnit: Int, Sendable {
  case celsius
  case fahrenheit
}
public enum HMCharacteristicValueHeatingCooling: Int, Sendable {
  case off
  case heat
  case cool
  case auto
}
public enum HMCharacteristicValueCurrentHeatingCooling: Int, Sendable {
  case cool = 2
  case heat = 1
  case off = 0
}
public enum HMCharacteristicValueTargetHeaterCoolerState: Int, Sendable {
  case automatic
  case heat
  case cool
}
public enum HMCharacteristicValueCurrentHeaterCoolerState: Int, Sendable {
  case inactive
  case idle
  case heating
  case cooling
}
public enum HMCharacteristicValueCurrentHumidifierDehumidifierState: Int, Sendable {
  case inactive
  case idle
  case humidifying
  case dehumidifying
}
public enum HMCharacteristicValueTargetHumidifierDehumidifierState: Int, Sendable {
  case automatic
  case humidify
  case dehumidify
}
public enum HMCharacteristicValueAirQuality: Int, Sendable {
  case unknown
  case excellent
  case good
  case fair
  case inferior
  case poor
}
public enum HMCharacteristicValueAirParticulateSize: Int, Sendable {
  case size2_5
  case size10
}
public enum HMCharacteristicValueSmokeDetectionStatus: Int, Sendable {
  case none
  case detected
}
public enum HMCharacteristicValueCarbonDioxideDetectionStatus: Int, Sendable {
  case notDetected
  case detected
}
public enum HMCharacteristicValueCarbonMonoxideDetectionStatus: Int, Sendable {
  case notDetected
  case detected
}
public enum HMCharacteristicValueCurrentFanState: Int, Sendable {
  case inactive
  case idle
  case active
}
public enum HMCharacteristicValueTargetFanState: Int, Sendable {
  case manual
  case automatic
}
public enum HMCharacteristicValueRotationDirection: Int, Sendable {
  case clockwise
  case counterClockwise
}
public enum HMCharacteristicValueSwingMode: Int, Sendable {
  case disabled
  case enabled
}
public enum HMCharacteristicValueCurrentAirPurifierState: Int, Sendable {
  case inactive
  case idle
  case active
}
public enum HMCharacteristicValueTargetAirPurifierState: Int, Sendable {
  case manual
  case automatic
}
public enum HMCharacteristicValueFilterChange: Int, Sendable {
  case notNeeded
  case needed
}
public enum HMCharacteristicValueValveType: Int, Sendable {
  case genericValve
  case irrigation
  case showerHead
  case waterFaucet
}
public enum HMCharacteristicValueLeakStatus: Int, Sendable {
  case none
  case detected
}
public enum HMCharacteristicValueDoorState: Int, Sendable {
  case open
  case closed
  case opening
  case closing
  case stopped
}
public enum HMCharacteristicValueTargetDoorState: Int, Sendable {
  case closed = 1
  case open = 0
}
public enum HMCharacteristicValuePositionState: Int, Sendable {
  case closing
  case opening
  case stopped
}
public enum HMCharacteristicValueJammedStatus: Int, Sendable {
  case none
  case jammed
}
public enum HMCharacteristicValueSlatType: Int, Sendable {
  case horizontal
  case vertical
}
public enum HMCharacteristicValueCurrentSlatState: Int, Sendable {
  case stationary
  case jammed
  case oscillating
}
public enum HMCharacteristicValueLockMechanismLastKnownAction: Int, Sendable {
  case securedRemotely = 6
  case securedUsingPhysicalMovement = 9
  case securedUsingPhysicalMovementExterior = 2
  case securedUsingPhysicalMovementInterior = 0
  case securedWithAutomaticSecureTimeout = 8
  case securedWithKeypad = 4
  case unsecuredRemotely = 7
  case unsecuredUsingPhysicalMovement = 10
  case unsecuredUsingPhysicalMovementExterior = 3
  case unsecuredUsingPhysicalMovementInterior = 1
  case unsecuredWithKeypad = 5
}
public enum HMCharacteristicValueLockPhysicalControlsState: Int, Sendable {
  case notLocked
  case locked
}
public enum HMCharacteristicValueLockMechanismState: Int, Sendable {
  case unsecured
  case secured
  case jammed
  case unknown
}
public enum HMCharacteristicValueTargetLockMechanismState: Int, Sendable {
  case secured = 1
  case unsecured = 0
}
public enum HMCharacteristicValueRemoteKey: Int, Sendable {
  case arrowDown = 5
  case arrowLeft = 6
  case arrowRight = 7
  case arrowUp = 4
  case back = 9
  case exit = 10
  case fastForward = 1
  case home = 16
  case info = 15
  case menu = 14
  case nextTrack = 2
  case pause = 13
  case play = 12
  case playPause = 11
  case previousTrack = 3
  case rewind = 0
  case select = 8
}
public enum HMCharacteristicValueCurrentSecuritySystemState: Int, Sendable {
  case stayArm
  case awayArm
  case nightArm
  case disarmed
  case triggered
}
public enum HMCharacteristicValueTargetSecuritySystemState: Int, Sendable {
  case stayArm
  case awayArm
  case nightArm
  case disarm
}
public enum HMCharacteristicValueOccupancyStatus: Int, Sendable {
  case notOccupied
  case occupied
}
public enum HMCharacteristicValueSecuritySystemAlarmType: Int, Sendable {
  case noAlarm
  case unknown
}
public enum HMCharacteristicValueVolumeSelector: Int, Sendable {
  case volumeDecrement = 1
  case volumeIncrement = 0
}
public enum HMCharacteristicValueVolumeControlType: Int, Sendable {
  case absolute = 3
  case none = 0
  case relative = 1
  case relativeWithCurrent = 2
}
public enum HMCharacteristicValueClosedCaptions: Int, Sendable {
  case disabled
  case enabled
}
public enum HMCharacteristicValuePictureMode: Int, Sendable {
  case bright = 7
  case calibrated = 10
  case computer = 8
  case custom1 = 11
  case custom2 = 12
  case custom3 = 13
  case dark = 6
  case game = 3
  case movie = 1
  case night = 9
  case photo = 4
  case sport = 2
  case standard = 0
  case vivid = 5
}
public enum HMCharacteristicValueActivationState: Int, Sendable {
  case inactive
  case active
}
public enum HMCharacteristicValueTamperedStatus: Int, Sendable {
  case none
  case tampered
}
public enum HMCharacteristicValueStatusFault: Int, Sendable {
  case noFault
  case generalFault
}
public enum HMCharacteristicValueUsageState: Int, Sendable {
  case notInUse
  case inUse
}
public enum HMCharacteristicValueConfigurationState: Int, Sendable {
  case notConfigured
  case configured
}
public enum HMCharacteristicValueProgramMode: Int, Sendable {
  case notScheduled = 0
  case scheduleOverriddenToManual = 2
  case scheduled = 1
}
public enum HMCharacteristicValueWiFiSatelliteStatus: Int, Sendable {
  case connected = 1
  case notConnected = 2
  case unknown = 0
}
public enum HMCharacteristicValueTargetMediaState: Int, Sendable {
  case pause = 1
  case play = 0
  case stop = 2
}
public enum HMCharacteristicValueRouterStatus: Int, Sendable {
  case notReady = 1
  case ready = 0
}
public enum HMCharacteristicValueCurrentMediaState: Int, Sendable {
  case interrupted = 5
  case loading = 4
  case paused = 1
  case playing = 0
  case stopped = 2
  case unknown = 3
}
public enum HMCharacteristicValueCurrentVisibilityState: Int, Sendable {
  case alwaysShown = 3
  case connected = 2
  case hidden = 1
  case shown = 0
}
public enum HMCharacteristicValueTargetVisibilityState: Int, Sendable {
  case hide = 1
  case show = 0
}
public enum HMCharacteristicValueLabelNamespace: Int, Sendable {
  case dot
  case numeral
}
public enum HMCharacteristicValueInputDeviceType: Int, Sendable {
  case audioSystem = 5
  case none = 6
  case other = 0
  case playback = 4
  case recording = 2
  case tuner = 3
  case tv = 1
}
public enum HMCharacteristicValueInputSourceType: Int, Sendable {
  case airPlay = 8
  case application = 10
  case componentVideo = 6
  case compositeVideo = 4
  case dvi = 7
  case hdmi = 3
  case homeScreen = 1
  case other = 0
  case sVideo = 5
  case tuner = 2
  case usb = 9
}
open class HMCharacteristicMetadata: NSObject, @unchecked Sendable {
  open var manufacturerDescription: String? = nil
  open var validValues: [NSNumber]? = nil
  open var minimumValue: NSNumber? = nil
  open var maximumValue: NSNumber? = nil
  open var stepValue: NSNumber? = nil
  open var maxLength: NSNumber? = nil
  open var format: String? = nil
  open var units: String? = nil
}
extension HMAccessory { public struct ManufacturerFeature: @unchecked Sendable {
  public var id: String? = nil
  public var kind: HMAccessory.ManufacturerFeature.Kind = .helpGuide
  public var name: String = ""
  public init(name: String, id: String? = nil, kind: HMAccessory.ManufacturerFeature.Kind) { self.name = name; self.id = id; self.kind = kind }
  init() {}
} }
extension HMAccessory.ManufacturerFeature { public enum Kind: String, Sendable {
  case helpGuide
  case interactiveSetting
  case primitiveSetting
  case productManual
  case troubleshooting
} }
open class HMAccessoryBrowser: NSObject, @unchecked Sendable {
  open var discoveredAccessories: [HMAccessory] = []
  open weak var delegate: (any HMAccessoryBrowserDelegate)? = nil
  open func startSearchingForNewAccessories() {  }
  open func stopSearchingForNewAccessories() {  }
}
public protocol HMAccessoryBrowserDelegate: NSObjectProtocol {
  func accessoryBrowser(_ a: HMAccessoryBrowser, didFindNewAccessory: HMAccessory)
  func accessoryBrowser(_ a: HMAccessoryBrowser, didRemoveNewAccessory: HMAccessory)
}
extension HMAccessoryBrowserDelegate {
  public func accessoryBrowser(_ a: HMAccessoryBrowser, didFindNewAccessory: HMAccessory) {  }
  public func accessoryBrowser(_ a: HMAccessoryBrowser, didRemoveNewAccessory: HMAccessory) {  }
}
open class HMServiceGroup: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
  open var services: [HMService] = []
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addService(_ a: HMService, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeService(_ a: HMService, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addService(_ a: HMService) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addService(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeService(_ a: HMService) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeService(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMActionSet: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: UUID = UUID()
  open var name: String = ""
  open var actionSetType: String = ""
  open var actions: Set<HMAction> = []
  open var isExecuting: Bool = false
  open var lastExecutionDate: Date? = nil
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addAction(_ a: HMAction, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeAction(_ a: HMAction, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addAction(_ a: HMAction) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addAction(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeAction(_ a: HMAction) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeAction(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
// At Apple the type has to be an NSCopying, which a protocol in Swift never is itself: apps write `as? HMCharacteristicWriteAction<NSCopying>`.
open class HMCharacteristicWriteAction<TargetValueType>: HMAction, @unchecked Sendable {
  private var target: TargetValueType?
  public init(characteristic: HMCharacteristic, targetValue: TargetValueType) { target = targetValue; super.init(); self.characteristic = characteristic }
  open var targetValue: TargetValueType { target! }
  open func updateTargetValue(_ targetValue: TargetValueType, completionHandler: @escaping ((any Error)?) -> Void) { target = targetValue; completionHandler(nil) }
  open func updateTargetValue(_ targetValue: TargetValueType) async throws { target = targetValue }
  private var _characteristic: HMCharacteristic?; open var characteristic: HMCharacteristic { get { if let it = _characteristic { return it }; let it: HMCharacteristic = HMCharacteristic(); _characteristic = it; return it } set { _characteristic = newValue } }
}
open class HMAction: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: UUID = UUID()
  public static func new() -> Self { _missing("new") }
}
open class HMTimerTrigger: HMTrigger, @unchecked Sendable {
  open var fireDate: Date = Date(timeIntervalSince1970: 0)
  open var recurrence: DateComponents? = nil
  open var timeZone: TimeZone? = nil
  open var recurrenceCalendar: Calendar? = nil
  public convenience init(name: String, fireDate: Date, recurrence: DateComponents? = nil) { self.init(); self.fireDate = fireDate; self.recurrence = recurrence }
  public convenience init(name: String, fireDate: Date, timeZone: TimeZone? = nil, recurrence: DateComponents? = nil, recurrenceCalendar: Calendar? = nil) { self.init(); self.fireDate = fireDate; self.timeZone = timeZone; self.recurrence = recurrence; self.recurrenceCalendar = recurrenceCalendar }
  open func updateFireDate(_ a: Date, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateRecurrence(_ a: DateComponents?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateTimeZone(_ a: TimeZone?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateFireDate(_ a: Date) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateFireDate(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateRecurrence(_ a: DateComponents?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateRecurrence(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateTimeZone(_ a: TimeZone?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateTimeZone(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMEventTrigger: HMTrigger, @unchecked Sendable {
  open var triggerActivationState: HMEventTriggerActivationState = .disabled
  open var events: [HMEvent] = []
  open var endEvents: [HMEvent] = []
  open var recurrences: [DateComponents]? = nil
  open var executeOnce: Bool = false
  open var predicate: NSPredicate? = nil
  public convenience init(name: String, events: [HMEvent], predicate: NSPredicate? = nil) { self.init(); self.events = events; self.predicate = predicate }
  public convenience init(name: String, events: [HMEvent], end: [HMEvent]? = nil, recurrences: [DateComponents]? = nil, predicate: NSPredicate? = nil) { self.init(); self.events = events; self.recurrences = recurrences; self.predicate = predicate }
  public convenience init(name: String, events: [HMEvent], endEvents: [HMEvent]? = nil, recurrences: [DateComponents]? = nil, predicate: NSPredicate? = nil) { self.init(); self.events = events; self.recurrences = recurrences; self.predicate = predicate; if let endEvents { self.endEvents = endEvents } }
  open func updateEvents(_ a: [HMEvent], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateEndEvents(_ a: [HMEvent], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateRecurrences(_ a: [DateComponents]?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateExecuteOnce(_ a: Bool, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updatePredicate(_ a: NSPredicate?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func predicateForEvaluatingTriggerOccurring(beforeSignificantEvent: HMSignificantTimeEvent) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTriggerOccurring(afterSignificantEvent: HMSignificantTimeEvent) -> NSPredicate { NSPredicate(value: true) }
  public static func predicate(forEvaluatingTriggerOccurringBetweenSignificantEvent: HMSignificantTimeEvent, secondSignificantEvent: HMSignificantTimeEvent) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTrigger(occurringBefore: DateComponents) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTrigger(occurringOn: DateComponents) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTrigger(occurringAfter: DateComponents) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTriggerOccurringBetweenDate(with: DateComponents, secondDateWith: DateComponents) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTrigger(withPresence: HMPresenceEvent) -> NSPredicate { NSPredicate(value: true) }
  open func addEvent(_ a: HMEvent, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeEvent(_ a: HMEvent, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func predicateForEvaluatingTrigger(occurringBefore: String, applyingOffset: DateComponents? = nil) -> NSPredicate { NSPredicate(value: true) }
  public static func predicateForEvaluatingTrigger(occurringAfter: String, applyingOffset: DateComponents? = nil) -> NSPredicate { NSPredicate(value: true) }
  open func updateEvents(_ a: [HMEvent]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateEvents(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateEndEvents(_ a: [HMEvent]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateEndEvents(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateRecurrences(_ a: [DateComponents]?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateRecurrences(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateExecuteOnce(_ a: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateExecuteOnce(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updatePredicate(_ a: NSPredicate?) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updatePredicate(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addEvent(_ a: HMEvent) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addEvent(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeEvent(_ a: HMEvent) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeEvent(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum HMEventTriggerActivationState: UInt, Sendable {
  case disabled = 0
  case disabledNoCompatibleHomeHub = 2
  case disabledNoHomeHub = 1
  case disabledNoLocationServicesAuthorization = 3
  case enabled = 4
}
open class HMLocationEvent: HMEvent, @unchecked Sendable {
  open var region: CLRegion? = nil
  public convenience init(region: CLRegion) { self.init(); self.region = region }
  open func updateRegion(_ a: CLRegion, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateRegion(_ a: CLRegion) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateRegion(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMMutableLocationEvent: HMLocationEvent, @unchecked Sendable {
}
open class HMCalendarEvent: HMTimeEvent, @unchecked Sendable {
  open var fireDateComponents: DateComponents = DateComponents()
  public convenience init(fire: DateComponents) { self.init() }
  public convenience init(fireDateComponents: DateComponents) { self.init(); self.fireDateComponents = fireDateComponents }
}
open class HMMutableCalendarEvent: HMCalendarEvent, @unchecked Sendable {
}
open class HMTimeEvent: HMEvent, @unchecked Sendable {
}
public struct HMSignificantEvent: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let sunrise = HMSignificantEvent(rawValue: "sunrise")
  public static let sunset = HMSignificantEvent(rawValue: "sunset")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class HMSignificantTimeEvent: HMTimeEvent, @unchecked Sendable {
  private var _significantEvent: HMSignificantEvent?; open var significantEvent: HMSignificantEvent { get { _significantEvent ?? _missing() } set { _significantEvent = newValue } }
  open var offset: DateComponents? = nil
  public convenience init(significantEvent: HMSignificantEvent, offset: DateComponents? = nil) { self.init(); self.significantEvent = significantEvent; self.offset = offset }
}
open class HMMutableSignificantTimeEvent: HMSignificantTimeEvent, @unchecked Sendable {
}
open class HMDurationEvent: HMTimeEvent, @unchecked Sendable {
  open var duration: TimeInterval = 0
  public convenience init(duration: TimeInterval) { self.init(); self.duration = duration }
}
open class HMMutableDurationEvent: HMDurationEvent, @unchecked Sendable {
}
open class HMCharacteristicEvent<TriggerValueType>: HMEvent, @unchecked Sendable {
  /// The value that sets it off. Nil for every change.
  open var triggerValue: TriggerValueType?
  public convenience init(characteristic: HMCharacteristic, triggerValue: TriggerValueType?) { self.init(); self.characteristic = characteristic; self.triggerValue = triggerValue }
  open func updateTriggerValue(_ value: TriggerValueType?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  private var _characteristic: HMCharacteristic?; open var characteristic: HMCharacteristic { get { if let it = _characteristic { return it }; let it: HMCharacteristic = HMCharacteristic(); _characteristic = it; return it } set { _characteristic = newValue } }
}
open class HMNumberRange: NSObject, @unchecked Sendable {
  open var minValue: NSNumber? = nil
  open var maxValue: NSNumber? = nil
  public convenience init(minValue: NSNumber, maxValue: NSNumber) { self.init(); self.minValue = minValue; self.maxValue = maxValue }
  public convenience init(minValue: NSNumber) { self.init(); self.minValue = minValue }
  public convenience init(maxValue: NSNumber) { self.init(); self.maxValue = maxValue }
}
open class HMCharacteristicThresholdRangeEvent: HMEvent, @unchecked Sendable {
  private var _characteristic: HMCharacteristic?; open var characteristic: HMCharacteristic { get { if let it = _characteristic { return it }; let it: HMCharacteristic = HMCharacteristic(); _characteristic = it; return it } set { _characteristic = newValue } }
  private var _thresholdRange: HMNumberRange?; open var thresholdRange: HMNumberRange { get { if let it = _thresholdRange { return it }; let it: HMNumberRange = HMNumberRange(); _thresholdRange = it; return it } set { _thresholdRange = newValue } }
  public convenience init(characteristic: HMCharacteristic, thresholdRange: HMNumberRange) { self.init(); self.characteristic = characteristic; self.thresholdRange = thresholdRange }
}
open class HMMutableCharacteristicThresholdRangeEvent: HMCharacteristicThresholdRangeEvent, @unchecked Sendable {
}
open class HMPresenceEvent: HMEvent, @unchecked Sendable {
  open var presenceEventType: HMPresenceEventType = .everyEntry
  open var presenceUserType: HMPresenceEventUserType = .currentUser
  public convenience init(presenceEventType: HMPresenceEventType, presenceUserType: HMPresenceEventUserType) { self.init(); self.presenceEventType = presenceEventType; self.presenceUserType = presenceUserType }
}
open class HMMutablePresenceEvent: HMPresenceEvent, @unchecked Sendable {
}
public enum HMPresenceEventType: UInt, Sendable {
  case everyEntry = 1
  case everyExit = 2
  case firstEntry = 3
  case lastExit = 4
  public static var atHome: HMPresenceEventType { .everyEntry }
  public static var notAtHome: HMPresenceEventType { .everyEntry }
}
public enum HMPresenceEventUserType: UInt, Sendable {
  case currentUser = 1
  case homeUsers = 2
  case customUsers = 3
}
open class HMEvent: NSObject, @unchecked Sendable {
  open var uniqueIdentifier: UUID = UUID()
  public static func isSupported(for a: HMHome) -> Bool { false }
  public static func new() -> Self { _missing("new") }
}
open class HMTrigger: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var isEnabled: Bool = false
  open var lastFireDate: Date? = nil
  open var uniqueIdentifier: UUID = UUID()
  open var actionSets: [HMActionSet] = []
  open func updateName(_ a: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func enable(_ a: Bool, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func addActionSet(_ a: HMActionSet, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func removeActionSet(_ a: HMActionSet, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func updateName(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateName(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func enable(_ a: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in enable(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func addActionSet(_ a: HMActionSet) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addActionSet(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func removeActionSet(_ a: HMActionSet) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeActionSet(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class HMUser: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var uniqueIdentifier: UUID = UUID()
}
open class HMHomeAccessControl: HMAccessControl, @unchecked Sendable {
  open var isAdministrator: Bool = false
}
open class HMAccessControl: NSObject, @unchecked Sendable {
}
extension HMHome { public struct ProvisionalHomeConnectionDetails: @unchecked Sendable, Codable {
  public var transferToken: Data = Data()
  public init(transferToken: Data) { self.transferToken = transferToken }
  init() {}
} }
extension HMHome { public struct ProvisionalHomeTransferResult: @unchecked Sendable, Codable {
  public var transferredAccessories: [HMHome.ProvisionalHomeTransferResult.TransferredAccessory] = []
  public var failedAccessories: [HMHome.ProvisionalHomeTransferResult.FailedAccessory] = []
  public init(transferredAccessories: [HMHome.ProvisionalHomeTransferResult.TransferredAccessory], failedAccessories: [HMHome.ProvisionalHomeTransferResult.FailedAccessory]) { self.transferredAccessories = transferredAccessories; self.failedAccessories = failedAccessories }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult { public struct TransferredAccessory: @unchecked Sendable, Codable {
  public var uuid: UUID = UUID()
  public var name: String = ""
  public init(uuid: UUID, name: String) { self.uuid = uuid; self.name = name }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult { public struct FailedAccessory: @unchecked Sendable, Codable {
  public var uuid: UUID = UUID()
  public var name: String = ""
  public var reason: HMHome.ProvisionalHomeTransferResult.FailedAccessory.Reason = .unknown
  public var localizedFailureDescription: String? = nil
  public init(uuid: UUID, name: String, reason: HMHome.ProvisionalHomeTransferResult.FailedAccessory.Reason, localizedFailureDescription: String? = nil) { self.uuid = uuid; self.name = name; self.reason = reason; self.localizedFailureDescription = localizedFailureDescription }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult.FailedAccessory { public enum Reason: String, Sendable, Codable {
  case unknown
  case unsupportedAccessoryType
} }
extension HMHome { public enum ProvisionalHomeTransferError: Swift.Error, Sendable, Codable {
  case authenticationFailed
  case connectionFailed
  case serverError
  case targetHomeRejected
} }
public protocol HMHomeManagerDelegate: NSObjectProtocol {
  func homeManagerDidUpdateHomes(_ a: HMHomeManager)
  func homeManager(_ a: HMHomeManager, didAdd: HMHome)
  func homeManager(_ a: HMHomeManager, didRemove: HMHome)
  func homeManagerDidUpdatePrimaryHome(_ a: HMHomeManager)
  func homeManager(_ a: HMHomeManager, didReceiveAddAccessoryRequest: HMAddAccessoryRequest)
  func homeManager(_ a: HMHomeManager, didUpdate: HMHomeManagerAuthorizationStatus)
}
extension HMHomeManagerDelegate {
  public func homeManagerDidUpdateHomes(_ a: HMHomeManager) {  }
  public func homeManager(_ a: HMHomeManager, didAdd: HMHome) {  }
  public func homeManager(_ a: HMHomeManager, didRemove: HMHome) {  }
  public func homeManagerDidUpdatePrimaryHome(_ a: HMHomeManager) {  }
  public func homeManager(_ a: HMHomeManager, didReceiveAddAccessoryRequest: HMAddAccessoryRequest) {  }
  public func homeManager(_ a: HMHomeManager, didUpdate: HMHomeManagerAuthorizationStatus) {  }
}
open class HMAddAccessoryRequest: NSObject, @unchecked Sendable {
  private var _home: HMHome?; open var home: HMHome { get { if let it = _home { return it }; let it: HMHome = HMHome(); _home = it; return it } set { _home = newValue } }
  private var _accessoryCategory: HMAccessoryCategory?; open var accessoryCategory: HMAccessoryCategory { get { if let it = _accessoryCategory { return it }; let it: HMAccessoryCategory = HMAccessoryCategory(); _accessoryCategory = it; return it } set { _accessoryCategory = newValue } }
  open var accessoryName: String = ""
  open var requiresOwnershipToken: Bool = false
  open var requiresSetupPayloadURL: Bool = false
  open func makePayload(ownershipToken: HMAccessoryOwnershipToken) -> HMAccessorySetupPayload? { nil }
  open func makePayload(url: URL, ownershipToken: HMAccessoryOwnershipToken) -> HMAccessorySetupPayload? { nil }
}
extension HMHomeManager { public struct ProvisionalConfiguration: @unchecked Sendable {
  private var _hubPairingIdentity: HMHomeManager.PairingIdentity?; public var hubPairingIdentity: HMHomeManager.PairingIdentity { get { _hubPairingIdentity ?? HMHomeManager.PairingIdentity() } set { _hubPairingIdentity = newValue } }
  public var threadNetworkIdentifier: Data = Data()
  public var dictionaryRepresentation: [String : any Sendable] = [:]
  public init?(dictionaryRepresentation: [String : any Sendable]) { self.dictionaryRepresentation = dictionaryRepresentation }
  public init(threadNetworkIdentifier: Data, hubPairingIdentity: HMHomeManager.PairingIdentity) { self.threadNetworkIdentifier = threadNetworkIdentifier; self.hubPairingIdentity = hubPairingIdentity }
  init() {}
} }
extension HMHomeManager { public struct PairingIdentity: @unchecked Sendable, Codable {
  public var pairingIdentifier: String = ""
  public var publicKey: Data = Data()
  public init(pairingIdentifier: String, publicKey: Data) { self.pairingIdentifier = pairingIdentifier; self.publicKey = publicKey }
  init() {}
} }
open class HMAccessorySetupManager: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  open func performAccessorySetup(using: HMAccessorySetupRequest, completionHandler: @escaping (HMAccessorySetupResult?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func performAccessorySetup(using: HMAccessorySetupRequest) async throws -> HMAccessorySetupResult { try await withCheckedThrowingContinuation { (done: CheckedContinuation<HMAccessorySetupResult, any Error>) in performAccessorySetup(using: using, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class HMAccessorySetupResult: NSObject, @unchecked Sendable {
  open var accessoryUniqueIdentifiers: [UUID] = []
  open var homeUniqueIdentifier: UUID = UUID()
}
open class HMAccessorySetupRequest: NSObject, @unchecked Sendable {
  open var homeUniqueIdentifier: UUID? = nil
  open var payload: HMAccessorySetupPayload? = nil
  open var suggestedAccessoryName: String? = nil
  open var suggestedRoomUniqueIdentifier: UUID? = nil
}
open class HMMediaSourceDisplayOrderProfile: HMAccessoryProfile, @unchecked Sendable {
  open weak var delegate: (any HMMediaSourceDisplayOrderProfile.Delegate)? = nil
  open var order: [Int] = []
  open var canModifyOrder: Bool = false
  open func writeOrder(_ a: [Int]) async throws { throw _unavailable() }
}
extension HMMediaSourceDisplayOrderProfile { public protocol Delegate: NSObjectProtocol {
  func mediaSourceDisplayOrderProfileDidUpdateOrder(_ a: HMMediaSourceDisplayOrderProfile)
} }
extension HMMediaSourceDisplayOrderProfile.Delegate {
  public func mediaSourceDisplayOrderProfileDidUpdateOrder(_ a: HMMediaSourceDisplayOrderProfile) {  }
}
public struct HMError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "HMErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var accessoryIsBlocked: HMError.Code { .accessoryIsBlocked }
  public static var accessoryIsBusy: HMError.Code { .accessoryIsBusy }
  public static var accessoryIsSuspended: HMError.Code { .accessoryIsSuspended }
  public static var accessoryNotReachable: HMError.Code { .accessoryNotReachable }
  public static var accessoryOutOfCompliance: HMError.Code { .accessoryOutOfCompliance }
  public static var accessoryOutOfResources: HMError.Code { .accessoryOutOfResources }
  public static var accessoryPoweredOff: HMError.Code { .accessoryPoweredOff }
  public static var accessoryResponseError: HMError.Code { .accessoryResponseError }
  public static var addAccessoryFailed: HMError.Code { .addAccessoryFailed }
  public static var incompatibleAccessory: HMError.Code { .incompatibleAccessory }
  public static var actionInAnotherActionSet: HMError.Code { .actionInAnotherActionSet }
  public static var actionSetExecutionFailed: HMError.Code { .actionSetExecutionFailed }
  public static var actionSetExecutionInProgress: HMError.Code { .actionSetExecutionInProgress }
  public static var actionSetExecutionPartialSuccess: HMError.Code { .actionSetExecutionPartialSuccess }
  public static var cannotRemoveBuiltinActionSet: HMError.Code { .cannotRemoveBuiltinActionSet }
  public static var noActionsInActionSet: HMError.Code { .noActionsInActionSet }
  public static var noRegisteredActionSets: HMError.Code { .noRegisteredActionSets }
  public static var invalidAssociatedServiceType: HMError.Code { .invalidAssociatedServiceType }
  public static var objectAlreadyAssociatedToHome: HMError.Code { .objectAlreadyAssociatedToHome }
  public static var objectAssociatedToAnotherHome: HMError.Code { .objectAssociatedToAnotherHome }
  public static var objectNotAssociatedToAnyHome: HMError.Code { .objectNotAssociatedToAnyHome }
  public static var invalidOrMissingAuthorizationData: HMError.Code { .invalidOrMissingAuthorizationData }
  public static var locationForHomeDisabled: HMError.Code { .locationForHomeDisabled }
  public static var homeAccessNotAuthorized: HMError.Code { .homeAccessNotAuthorized }
  public static var insufficientPrivileges: HMError.Code { .insufficientPrivileges }
  public static var messageAuthenticationFailed: HMError.Code { .messageAuthenticationFailed }
  public static var notAuthorizedForLocationServices: HMError.Code { .notAuthorizedForLocationServices }
  public static var notAuthorizedForMicrophoneAccess: HMError.Code { .notAuthorizedForMicrophoneAccess }
  public static var notSignedIntoiCloud: HMError.Code { .notSignedIntoiCloud }
  public static var ownershipFailure: HMError.Code { .ownershipFailure }
  public static var securityFailure: HMError.Code { .securityFailure }
  public static var bridgedAccessoryNotReachable: HMError.Code { .bridgedAccessoryNotReachable }
  public static var cannotRemoveNonBridgeAccessory: HMError.Code { .cannotRemoveNonBridgeAccessory }
  public static var cannotUnblockNonBridgeAccessory: HMError.Code { .cannotUnblockNonBridgeAccessory }
  public static var readOnlyCharacteristic: HMError.Code { .readOnlyCharacteristic }
  public static var writeOnlyCharacteristic: HMError.Code { .writeOnlyCharacteristic }
  public static var homeWithSimilarNameExists: HMError.Code { .homeWithSimilarNameExists }
  public static var objectWithSimilarNameExists: HMError.Code { .objectWithSimilarNameExists }
  public static var objectWithSimilarNameExistsInHome: HMError.Code { .objectWithSimilarNameExistsInHome }
  public static var renameWithSimilarName: HMError.Code { .renameWithSimilarName }
  public static var accessDenied: HMError.Code { .accessDenied }
  public static var accessoryCommunicationFailure: HMError.Code { .accessoryCommunicationFailure }
  public static var accessoryPairingFailed: HMError.Code { .accessoryPairingFailed }
  public static var accessorySentInvalidResponse: HMError.Code { .accessorySentInvalidResponse }
  public static var clientRequestError: HMError.Code { .clientRequestError }
  public static var communicationFailure: HMError.Code { .communicationFailure }
  public static var dataResetFailure: HMError.Code { .dataResetFailure }
  public static var timedOutWaitingForAccessory: HMError.Code { .timedOutWaitingForAccessory }
  public static var partialCommunicationFailure: HMError.Code { .partialCommunicationFailure }
  public static var deviceLocked: HMError.Code { .deviceLocked }
  public static var accessoryDiscoveryFailed: HMError.Code { .accessoryDiscoveryFailed }
  public static var alreadyExists: HMError.Code { .alreadyExists }
  public static var genericError: HMError.Code { .genericError }
  public static var incompatibleHomeHub: HMError.Code { .incompatibleHomeHub }
  public static var invalidClass: HMError.Code { .invalidClass }
  public static var notFound: HMError.Code { .notFound }
  public static var notificationAlreadyEnabled: HMError.Code { .notificationAlreadyEnabled }
  public static var notificationNotSupported: HMError.Code { .notificationNotSupported }
  public static var operationNotSupported: HMError.Code { .operationNotSupported }
  public static var unexpectedError: HMError.Code { .unexpectedError }
  public static var missingEntitlement: HMError.Code { .missingEntitlement }
  public static var referToUserManual: HMError.Code { .referToUserManual }
  public static var maximumAccessoriesOfTypeInHome: HMError.Code { .maximumAccessoriesOfTypeInHome }
  public static var roomForHomeCannotBeInZone: HMError.Code { .roomForHomeCannotBeInZone }
  public static var roomForHomeCannotBeUpdated: HMError.Code { .roomForHomeCannotBeUpdated }
  public static var noHomeHub: HMError.Code { .noHomeHub }
  public static var noCompatibleHomeHub: HMError.Code { .noCompatibleHomeHub }
  public static var cannotActivateTriggerTooFarInFuture: HMError.Code { .cannotActivateTriggerTooFarInFuture }
  public static var dateMustBeOnSpecifiedBoundaries: HMError.Code { .dateMustBeOnSpecifiedBoundaries }
  public static var fireDateInPast: HMError.Code { .fireDateInPast }
  public static var invalidMessageSize: HMError.Code { .invalidMessageSize }
  public static var maximumObjectLimitReached: HMError.Code { .maximumObjectLimitReached }
  public static var recurrenceTooLarge: HMError.Code { .recurrenceTooLarge }
  public static var recurrenceTooSmall: HMError.Code { .recurrenceTooSmall }
  public static var recurrenceMustBeOnSpecifiedBoundaries: HMError.Code { .recurrenceMustBeOnSpecifiedBoundaries }
  public static var enterpriseNetworkNotSupported: HMError.Code { .enterpriseNetworkNotSupported }
  public static var failedToJoinNetwork: HMError.Code { .failedToJoinNetwork }
  public static var incompatibleNetwork: HMError.Code { .incompatibleNetwork }
  public static var networkUnavailable: HMError.Code { .networkUnavailable }
  public static var wiFiCredentialGenerationFailed: HMError.Code { .wiFiCredentialGenerationFailed }
  public static var operationCancelled: HMError.Code { .operationCancelled }
  public static var operationInProgress: HMError.Code { .operationInProgress }
  public static var operationTimedOut: HMError.Code { .operationTimedOut }
  public static var invalidParameter: HMError.Code { .invalidParameter }
  public static var missingParameter: HMError.Code { .missingParameter }
  public static var nilParameter: HMError.Code { .nilParameter }
  public static var unconfiguredParameter: HMError.Code { .unconfiguredParameter }
  public static var readWriteFailure: HMError.Code { .readWriteFailure }
  public static var readWritePartialSuccess: HMError.Code { .readWritePartialSuccess }
  public static var cloudDataSyncInProgress: HMError.Code { .cloudDataSyncInProgress }
  public static var keychainSyncNotEnabled: HMError.Code { .keychainSyncNotEnabled }
  public static var userDeclinedAddingUser: HMError.Code { .userDeclinedAddingUser }
  public static var userDeclinedRemovingUser: HMError.Code { .userDeclinedRemovingUser }
  public static var userDeclinedInvite: HMError.Code { .userDeclinedInvite }
  public static var userIDNotEmailAddress: HMError.Code { .userIDNotEmailAddress }
  public static var userManagementFailed: HMError.Code { .userManagementFailed }
  public static var invalidDataFormatSpecified: HMError.Code { .invalidDataFormatSpecified }
  public static var invalidValueType: HMError.Code { .invalidValueType }
  public static var nameContainsProhibitedCharacters: HMError.Code { .nameContainsProhibitedCharacters }
  public static var nameDoesNotEndWithValidCharacters: HMError.Code { .nameDoesNotEndWithValidCharacters }
  public static var nameDoesNotStartWithValidCharacters: HMError.Code { .nameDoesNotStartWithValidCharacters }
  public static var stringLongerThanMaximum: HMError.Code { .stringLongerThanMaximum }
  public static var stringShorterThanMinimum: HMError.Code { .stringShorterThanMinimum }
  public static var valueHigherThanMaximum: HMError.Code { .valueHigherThanMaximum }
  public static var valueLowerThanMinimum: HMError.Code { .valueLowerThanMinimum }
  public static var homeUpgradeRequired: HMError.Code { .homeUpgradeRequired }
}
extension HMError { public enum Code: Int, Sendable {
  /// `catch HMError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? HMError)?.code == code }
  case accessoryIsBlocked
  case accessoryIsBusy
  case accessoryIsSuspended
  case accessoryNotReachable
  case accessoryOutOfCompliance
  case accessoryOutOfResources
  case accessoryPoweredOff
  case accessoryResponseError
  case addAccessoryFailed
  case incompatibleAccessory
  case actionInAnotherActionSet
  case actionSetExecutionFailed
  case actionSetExecutionInProgress
  case actionSetExecutionPartialSuccess
  case cannotRemoveBuiltinActionSet
  case noActionsInActionSet
  case noRegisteredActionSets
  case invalidAssociatedServiceType
  case objectAlreadyAssociatedToHome
  case objectAssociatedToAnotherHome
  case objectNotAssociatedToAnyHome
  case invalidOrMissingAuthorizationData
  case locationForHomeDisabled
  case homeAccessNotAuthorized
  case insufficientPrivileges
  case messageAuthenticationFailed
  case notAuthorizedForLocationServices
  case notAuthorizedForMicrophoneAccess
  case notSignedIntoiCloud
  case ownershipFailure
  case securityFailure
  case bridgedAccessoryNotReachable
  case cannotRemoveNonBridgeAccessory
  case cannotUnblockNonBridgeAccessory
  case readOnlyCharacteristic
  case writeOnlyCharacteristic
  case homeWithSimilarNameExists
  case objectWithSimilarNameExists
  case objectWithSimilarNameExistsInHome
  case renameWithSimilarName
  case accessDenied
  case accessoryCommunicationFailure
  case accessoryPairingFailed
  case accessorySentInvalidResponse
  case clientRequestError
  case communicationFailure
  case dataResetFailure
  case timedOutWaitingForAccessory
  case deviceLocked
  case accessoryDiscoveryFailed
  case alreadyExists
  case genericError
  case invalidClass
  case notFound
  case notificationAlreadyEnabled
  case notificationNotSupported
  case operationNotSupported
  case unexpectedError
  case missingEntitlement
  case referToUserManual
  case maximumAccessoriesOfTypeInHome
  case roomForHomeCannotBeInZone
  case roomForHomeCannotBeUpdated
  case noHomeHub
  case noCompatibleHomeHub
  case cannotActivateTriggerTooFarInFuture
  case dateMustBeOnSpecifiedBoundaries
  case fireDateInPast
  case invalidMessageSize
  case maximumObjectLimitReached
  case recurrenceTooLarge
  case recurrenceTooSmall
  case recurrenceMustBeOnSpecifiedBoundaries
  case enterpriseNetworkNotSupported
  case failedToJoinNetwork
  case incompatibleNetwork
  case networkUnavailable
  case wiFiCredentialGenerationFailed
  case operationCancelled
  case operationInProgress
  case operationTimedOut
  case invalidParameter
  case missingParameter
  case nilParameter
  case unconfiguredParameter
  case readWriteFailure
  case readWritePartialSuccess
  case cloudDataSyncInProgress
  case keychainSyncNotEnabled
  case userDeclinedAddingUser
  case userDeclinedRemovingUser
  case userDeclinedInvite
  case userIDNotEmailAddress
  case userManagementFailed
  case invalidDataFormatSpecified
  case invalidValueType
  case nameContainsProhibitedCharacters
  case nameDoesNotEndWithValidCharacters
  case nameDoesNotStartWithValidCharacters
  case stringLongerThanMaximum
  case stringShorterThanMinimum
  case valueHigherThanMaximum
  case valueLowerThanMinimum
  case partialCommunicationFailure
  case homeUpgradeRequired
  public static var incompatibleHomeHub: HMError.Code { .accessoryIsBlocked }
} }
public typealias HMErrorBlock = ((any Error)?) -> Void
public let HMAccessoryCategoryTypeLightbulb: String = "57D56F4D-3302-41F7-AB34-5365AA180E81"
public let HMAccessoryCategoryTypeOutlet: String = "730F40D4-6D0E-4903-B09E-520A08AFB78C"
public let HMAccessoryCategoryTypeProgrammableSwitch: String = "3F9B944B-B8DF-4570-BAF5-CD31A8B321A7"
public let HMAccessoryCategoryTypeSwitch: String = "2F4C3164-8DE4-4A4F-93BA-DD1D5068DF0B"
public let HMAccessoryCategoryTypeFan: String = "151CB559-0DF9-40AA-8A67-12AF06C4449D"
public let HMAccessoryCategoryTypeAirPurifier: String = "5510B997-D711-4636-870F-82BB61092B15"
public let HMAccessoryCategoryTypeThermostat: String = "79668DCF-89FB-450D-94B5-AEE70B7B09F1"
public let HMAccessoryCategoryTypeAirConditioner: String = "18DDD63A-27F9-4341-B59B-759D3D114586"
public let HMAccessoryCategoryTypeAirDehumidifier: String = "1E15B639-DC98-41D4-A394-2E4A1D54AA3A"
public let HMAccessoryCategoryTypeAirHeater: String = "BF7036FD-93CF-49B5-954F-CD2B760D11DA"
public let HMAccessoryCategoryTypeAirHumidifier: String = "3FEB9075-C9AF-4629-ADBC-A853259C645A"
public let HMAccessoryCategoryTypeWindow: String = "1C501511-408E-4C1E-816B-3FC011FFD5B1"
public let HMAccessoryCategoryTypeWindowCovering: String = "2FB9EE1F-1C21-4D0B-9383-9B65F64DBF0E"
public let HMAccessoryCategoryTypeDoor: String = "DD4DE411-8F01-44EE-866A-1F96144DC1B6"
public let HMAccessoryCategoryTypeDoorLock: String = "C25D5FCE-52EC-4599-A815-1192C5F08C7F"
public let HMAccessoryCategoryTypeGarageDoorOpener: String = "604B6E52-2C87-4596-B4C9-D15077C0C07F"
public let HMAccessoryCategoryTypeVideoDoorbell: String = "957A52E0-BE03-490C-8305-7B20C1CC17BA"
public let HMAccessoryCategoryTypeSensor: String = "772AFB8E-8D2F-455E-90E5-9852E6C4DD31"
public let HMAccessoryCategoryTypeSecuritySystem: String = "14D8FE28-2998-49E3-AC95-E3969BE2957C"
public let HMAccessoryCategoryTypeIPCamera: String = "C9EE63DB-2FF7-4514-826A-2FC2F0D4C9F0"
public let HMAccessoryCategoryTypeSprinkler: String = "94D3FBD5-0A74-4EE4-BE1A-C97E82ADFA33"
public let HMAccessoryCategoryTypeFaucet: String = "43CE6F7E-F7E8-44B4-80CE-5786F6E6CD47"
public let HMAccessoryCategoryTypeShowerHead: String = "39D2A5B4-F9A6-43F6-90E7-0019F0C0E99F"
public let HMAccessoryCategoryTypeBridge: String = "61102194-9993-48BF-A1EF-6C7DC50F0C01"
public let HMAccessoryCategoryTypeRangeExtender: String = "8E33483E-2102-4BFE-9295-0A187D114188"
public let HMAccessoryCategoryTypeAirPort: String = "8BFB739C-1E09-4F7B-ABB8-DD7BADD0E8A9"
public let HMAccessoryCategoryTypeWiFiRouter: String = "337635B4-552A-48AD-A38D-DD2D5E826C9A"
public let HMAccessoryCategoryTypeAudioReceiver: String = "BE15659C-3CE6-4FD0-B152-BCDB488446C6"
public let HMAccessoryCategoryTypeSpeaker: String = "C0F5EDC5-4003-464A-9E5D-0DB36677BC35"
public let HMAccessoryCategoryTypeTelevision: String = "830C0952-7CD8-44FB-B0C0-DA4EDB0F32A9"
public let HMAccessoryCategoryTypeTelevisionSetTopBox: String = "FB953A08-6CDD-44E0-B011-CFAC559A3CFB"
public let HMAccessoryCategoryTypeTelevisionStreamingStick: String = "B0C866C4-3E25-4F6A-8476-A8A3B579A86E"
public let HMAccessoryCategoryTypeOther: String = "0FBA259B-05AC-46F2-875F-204ABB6D9FE7"
public let HMCharacteristicPropertyReadable: String = "HMCharacteristicPropertyReadable"
public let HMCharacteristicPropertyWritable: String = "HMCharacteristicPropertyWritable"
public let HMCharacteristicPropertyHidden: String = "HMCharacteristicPropertyHidden"
public let HMCharacteristicTypeCurrentLightLevel: String = "0000006B-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeHue: String = "00000013-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeBrightness: String = "00000008-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSaturation: String = "0000002F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeColorTemperature: String = "000000CE-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeBatteryLevel: String = "00000068-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeChargingState: String = "0000008F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeContactState: String = "0000006A-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeOutletInUse: String = "00000026-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePowerState: String = "00000025-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStatusLowBattery: String = "00000079-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeOutputState: String = "00000074-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeInputEvent: String = "00000073-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePowerModeSelection: String = "000000DF-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentTemperature: String = "00000011-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetTemperature: String = "00000035-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTemperatureUnits: String = "00000036-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetHeatingCooling: String = "00000033-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentHeatingCooling: String = "0000000F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetHeaterCoolerState: String = "000000B2-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentHeaterCoolerState: String = "000000B1-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCoolingThreshold: String = "0000000D-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeHeatingThreshold: String = "00000012-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentRelativeHumidity: String = "00000010-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetRelativeHumidity: String = "00000034-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentHumidifierDehumidifierState: String = "000000B3-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetHumidifierDehumidifierState: String = "000000B4-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeHumidifierThreshold: String = "000000CA-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeDehumidifierThreshold: String = "000000C9-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeAirQuality: String = "00000095-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeAirParticulateDensity: String = "00000064-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeAirParticulateSize: String = "00000065-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSmokeDetected: String = "00000076-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonDioxideDetected: String = "00000092-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonDioxideLevel: String = "00000093-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonDioxidePeakLevel: String = "00000094-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonMonoxideDetected: String = "00000069-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonMonoxideLevel: String = "00000090-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCarbonMonoxidePeakLevel: String = "00000091-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeNitrogenDioxideDensity: String = "000000C4-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeOzoneDensity: String = "000000C3-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePM10Density: String = "000000C7-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePM2_5Density: String = "000000C6-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSulphurDioxideDensity: String = "000000C5-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeVolatileOrganicCompoundDensity: String = "000000C8-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentFanState: String = "000000AF-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetFanState: String = "000000BF-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeRotationDirection: String = "00000028-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeRotationSpeed: String = "00000029-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSwingMode: String = "000000B6-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentAirPurifierState: String = "000000A9-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetAirPurifierState: String = "000000A8-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeFilterLifeLevel: String = "000000AB-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeFilterChangeIndication: String = "000000AC-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeFilterResetChangeIndication: String = "000000AD-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeWaterLevel: String = "000000B5-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeValveType: String = "000000D5-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLeakDetected: String = "00000070-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentDoorState: String = "0000000E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetDoorState: String = "00000032-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentPosition: String = "0000006D-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetPosition: String = "0000007C-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePositionState: String = "00000072-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStatusJammed: String = "00000078-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeHoldPosition: String = "0000006F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSlatType: String = "000000C0-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentSlatState: String = "000000AA-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentHorizontalTilt: String = "0000006C-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetHorizontalTilt: String = "0000007B-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentVerticalTilt: String = "0000006E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetVerticalTilt: String = "0000007D-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentTilt: String = "000000C1-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetTilt: String = "000000C2-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLockManagementAutoSecureTimeout: String = "0000001A-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLockManagementControlPoint: String = "00000019-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLockMechanismLastKnownAction: String = "0000001C-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLockPhysicalControls: String = "000000A7-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeMotionDetected: String = "00000022-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentLockMechanismState: String = "0000001D-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetLockMechanismState: String = "0000001E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeRemoteKey: String = "000000E1-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentSecuritySystemState: String = "00000066-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetSecuritySystemState: String = "00000067-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeObstructionDetected: String = "00000024-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeOccupancyDetected: String = "00000071-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSecuritySystemAlarmType: String = "0000008E-0000-1000-8000-0026BB765291"
public let HMCharacteristicPropertyRequiresAuthorizationData: String = "HMCharacteristicPropertyRequiresAuthorizationData"
public let HMCharacteristicTypeSupportedRTPConfiguration: String = "00000116-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeDigitalZoom: String = "0000011D-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeOpticalZoom: String = "0000011C-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeImageMirroring: String = "0000011F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeImageRotation: String = "0000011E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeNightVision: String = "0000011B-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStreamingStatus: String = "00000120-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSupportedVideoStreamConfiguration: String = "00000114-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSupportedAudioStreamConfiguration: String = "00000115-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSelectedStreamConfiguration: String = "00000117-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSetupStreamEndpoint: String = "00000118-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeAudioFeedback: String = "00000005-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeVolume: String = "00000119-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeMute: String = "0000011A-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeVolumeSelector: String = "000000EA-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeVolumeControlType: String = "000000E9-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeClosedCaptions: String = "000000DD-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypePictureMode: String = "000000E2-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeActive: String = "000000B0-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStatusTampered: String = "0000007A-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStatusFault: String = "00000077-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeStatusActive: String = "00000075-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeInUse: String = "000000D2-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeIsConfigured: String = "000000D6-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeRemainingDuration: String = "000000D4-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSetDuration: String = "000000D3-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeProgramMode: String = "000000D1-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeWiFiSatelliteStatus: String = "0000021E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeWANStatusList: String = "00000212-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetMediaState: String = "00000137-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeRouterStatus: String = "0000020E-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentMediaState: String = "000000E0-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeCurrentVisibilityState: String = "00000135-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeTargetVisibilityState: String = "00000134-0000-1000-8000-0026BB765291"
public let HMCharacteristicPropertySupportsEventNotification: String = "HMCharacteristicPropertySupportsEventNotification"
public let HMCharacteristicTypeName: String = "00000023-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeIdentify: String = "00000014-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeVersion: String = "00000037-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLogs: String = "0000001F-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeAdminOnlyAccess: String = "00000001-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeHardwareVersion: String = "00000053-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSoftwareVersion: String = "00000054-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLabelIndex: String = "000000CB-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeLabelNamespace: String = "000000CD-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeActiveIdentifier: String = "000000E7-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeIdentifier: String = "000000E6-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeInputDeviceType: String = "000000DC-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeInputSourceType: String = "000000DB-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeConfiguredName: String = "000000E3-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeManufacturer: String = "00000020-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeModel: String = "00000021-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeFirmwareVersion: String = "00000052-0000-1000-8000-0026BB765291"
public let HMCharacteristicTypeSerialNumber: String = "00000030-0000-1000-8000-0026BB765291"
public let HMCharacteristicMetadataFormatBool: String = "bool"
public let HMCharacteristicMetadataFormatString: String = "string"
public let HMCharacteristicMetadataFormatInt: String = "int"
public let HMCharacteristicMetadataFormatFloat: String = "float"
public let HMCharacteristicMetadataFormatUInt8: String = "uint8"
public let HMCharacteristicMetadataFormatUInt16: String = "uint16"
public let HMCharacteristicMetadataFormatUInt32: String = "uint32"
public let HMCharacteristicMetadataFormatUInt64: String = "uint64"
public let HMCharacteristicMetadataFormatData: String = "data"
public let HMCharacteristicMetadataFormatTLV8: String = "tlv8"
public let HMCharacteristicMetadataFormatArray: String = "array"
public let HMCharacteristicMetadataFormatDictionary: String = "dict"
public let HMCharacteristicMetadataUnitsPercentage: String = "percentage"
public let HMCharacteristicMetadataUnitsPartsPerMillion: String = "ppm"
public let HMCharacteristicMetadataUnitsCelsius: String = "celsius"
public let HMCharacteristicMetadataUnitsFahrenheit: String = "fahrenheit"
public let HMCharacteristicMetadataUnitsSeconds: String = "seconds"
public let HMCharacteristicMetadataUnitsLux: String = "lux"
public let HMCharacteristicMetadataUnitsMicrogramsPerCubicMeter: String = "micrograms/m^3"
public let HMCharacteristicMetadataUnitsArcDegree: String = "arcdegrees"
public let HMServiceTypeLightbulb: String = "00000043-0000-1000-8000-0026BB765291"
public let HMServiceTypeLightSensor: String = "00000084-0000-1000-8000-0026BB765291"
public let HMServiceTypeSwitch: String = "00000049-0000-1000-8000-0026BB765291"
public let HMServiceTypeBattery: String = "00000096-0000-1000-8000-0026BB765291"
public let HMServiceTypeOutlet: String = "00000047-0000-1000-8000-0026BB765291"
public let HMServiceTypeStatefulProgrammableSwitch: String = "00000088-0000-1000-8000-0026BB765291"
public let HMServiceTypeStatelessProgrammableSwitch: String = "00000089-0000-1000-8000-0026BB765291"
public let HMServiceTypeAirPurifier: String = "000000BB-0000-1000-8000-0026BB765291"
public let HMServiceTypeAirQualitySensor: String = "0000008D-0000-1000-8000-0026BB765291"
public let HMServiceTypeCarbonDioxideSensor: String = "00000097-0000-1000-8000-0026BB765291"
public let HMServiceTypeCarbonMonoxideSensor: String = "0000007F-0000-1000-8000-0026BB765291"
public let HMServiceTypeSmokeSensor: String = "00000087-0000-1000-8000-0026BB765291"
public let HMServiceTypeHeaterCooler: String = "000000BC-0000-1000-8000-0026BB765291"
public let HMServiceTypeTemperatureSensor: String = "0000008A-0000-1000-8000-0026BB765291"
public let HMServiceTypeThermostat: String = "0000004A-0000-1000-8000-0026BB765291"
public let HMServiceTypeFan: String = "00000040-0000-1000-8000-0026BB765291"
public let HMServiceTypeFilterMaintenance: String = "000000BA-0000-1000-8000-0026BB765291"
public let HMServiceTypeHumidifierDehumidifier: String = "000000BD-0000-1000-8000-0026BB765291"
public let HMServiceTypeHumiditySensor: String = "00000082-0000-1000-8000-0026BB765291"
public let HMServiceTypeVentilationFan: String = "000000B7-0000-1000-8000-0026BB765291"
public let HMServiceTypeWindow: String = "0000008B-0000-1000-8000-0026BB765291"
public let HMServiceTypeWindowCovering: String = "0000008C-0000-1000-8000-0026BB765291"
public let HMServiceTypeSlats: String = "000000B9-0000-1000-8000-0026BB765291"
public let HMServiceTypeFaucet: String = "000000D7-0000-1000-8000-0026BB765291"
public let HMServiceTypeValve: String = "000000D0-0000-1000-8000-0026BB765291"
public let HMServiceTypeIrrigationSystem: String = "000000CF-0000-1000-8000-0026BB765291"
public let HMServiceTypeLeakSensor: String = "00000083-0000-1000-8000-0026BB765291"
public let HMServiceTypeDoor: String = "00000081-0000-1000-8000-0026BB765291"
public let HMServiceTypeDoorbell: String = "00000121-0000-1000-8000-0026BB765291"
public let HMServiceTypeGarageDoorOpener: String = "00000041-0000-1000-8000-0026BB765291"
public let HMServiceTypeLockManagement: String = "00000044-0000-1000-8000-0026BB765291"
public let HMServiceTypeLockMechanism: String = "00000045-0000-1000-8000-0026BB765291"
public let HMServiceTypeMotionSensor: String = "00000085-0000-1000-8000-0026BB765291"
public let HMServiceTypeOccupancySensor: String = "00000086-0000-1000-8000-0026BB765291"
public let HMServiceTypeSecuritySystem: String = "0000007E-0000-1000-8000-0026BB765291"
public let HMServiceTypeContactSensor: String = "00000080-0000-1000-8000-0026BB765291"
public let HMServiceTypeCameraControl: String = "00000111-0000-1000-8000-0026BB765291"
public let HMServiceTypeCameraRTPStreamManagement: String = "00000110-0000-1000-8000-0026BB765291"
public let HMServiceTypeMicrophone: String = "00000112-0000-1000-8000-0026BB765291"
public let HMServiceTypeSpeaker: String = "00000113-0000-1000-8000-0026BB765291"
public let HMServiceTypeInputSource: String = "000000D9-0000-1000-8000-0026BB765291"
public let HMServiceTypeTelevision: String = "000000D8-0000-1000-8000-0026BB765291"
public let HMServiceTypeWiFiRouter: String = "0000020A-0000-1000-8000-0026BB765291"
public let HMServiceTypeWiFiSatellite: String = "0000020F-0000-1000-8000-0026BB765291"
public let HMServiceTypeLabel: String = "000000CC-0000-1000-8000-0026BB765291"
public let HMServiceTypeAccessoryInformation: String = "0000003E-0000-1000-8000-0026BB765291"
public let HMActionSetTypeHomeArrival: String = "HMActionSetTypeHomeArrival"
public let HMActionSetTypeHomeDeparture: String = "HMActionSetTypeHomeDeparture"
public let HMActionSetTypeSleep: String = "HMActionSetTypeSleep"
public let HMActionSetTypeWakeUp: String = "HMActionSetTypeWakeUp"
public let HMActionSetTypeUserDefined: String = "HMActionSetTypeUserDefined"
public let HMActionSetTypeTriggerOwned: String = "HMActionSetTypeTriggerOwned"
public let HMCharacteristicKeyPath: String = "characteristic"
public let HMCharacteristicValueKeyPath: String = "characteristicValue"
public let HMPresenceKeyPath: String = "presence"
public let HMUserFailedAccessoriesKey: String = "HMUserFailedAccessoriesKey"
public let HMErrorDomain: String = "HMErrorDomain"
