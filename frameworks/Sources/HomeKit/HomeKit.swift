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
  public static let authorized = HMHomeManagerAuthorizationStatus(rawValue: 1 << 1)
  public static let restricted = HMHomeManagerAuthorizationStatus(rawValue: 1 << 2)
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
  case connected
  case disconnected
  case notAvailable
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
  case muted
  case incomingAudioAllowed
  case bidirectionalAudioAllowed
}
public enum HMCameraStreamState: UInt, Sendable {
  case notStreaming
  case starting
  case stopping
  case streaming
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
open class HMCameraView: UIView {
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
  case hide
  case show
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
  case cool
  case heat
  case off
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
  case closed
  case open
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
  case securedRemotely
  case securedUsingPhysicalMovement
  case securedUsingPhysicalMovementExterior
  case securedUsingPhysicalMovementInterior
  case securedWithAutomaticSecureTimeout
  case securedWithKeypad
  case unsecuredRemotely
  case unsecuredUsingPhysicalMovement
  case unsecuredUsingPhysicalMovementExterior
  case unsecuredUsingPhysicalMovementInterior
  case unsecuredWithKeypad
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
  case secured
  case unsecured
}
public enum HMCharacteristicValueRemoteKey: Int, Sendable {
  case arrowDown
  case arrowLeft
  case arrowRight
  case arrowUp
  case back
  case exit
  case fastForward
  case home
  case info
  case menu
  case nextTrack
  case pause
  case play
  case playPause
  case previousTrack
  case rewind
  case select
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
  case volumeDecrement
  case volumeIncrement
}
public enum HMCharacteristicValueVolumeControlType: Int, Sendable {
  case absolute
  case none
  case relative
  case relativeWithCurrent
}
public enum HMCharacteristicValueClosedCaptions: Int, Sendable {
  case disabled
  case enabled
}
public enum HMCharacteristicValuePictureMode: Int, Sendable {
  case bright
  case calibrated
  case computer
  case custom1
  case custom2
  case custom3
  case dark
  case game
  case movie
  case night
  case photo
  case sport
  case standard
  case vivid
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
  case notScheduled
  case scheduleOverriddenToManual
  case scheduled
}
public enum HMCharacteristicValueWiFiSatelliteStatus: Int, Sendable {
  case connected
  case notConnected
  case unknown
}
public enum HMCharacteristicValueTargetMediaState: Int, Sendable {
  case pause
  case play
  case stop
}
public enum HMCharacteristicValueRouterStatus: Int, Sendable {
  case notReady
  case ready
}
public enum HMCharacteristicValueCurrentMediaState: Int, Sendable {
  case interrupted
  case loading
  case paused
  case playing
  case stopped
  case unknown
}
public enum HMCharacteristicValueCurrentVisibilityState: Int, Sendable {
  case alwaysShown
  case connected
  case hidden
  case shown
}
public enum HMCharacteristicValueTargetVisibilityState: Int, Sendable {
  case hide
  case show
}
public enum HMCharacteristicValueLabelNamespace: Int, Sendable {
  case dot
  case numeral
}
public enum HMCharacteristicValueInputDeviceType: Int, Sendable {
  case audioSystem
  case none
  case other
  case playback
  case recording
  case tuner
  case tv
}
public enum HMCharacteristicValueInputSourceType: Int, Sendable {
  case airPlay
  case application
  case componentVideo
  case compositeVideo
  case dvi
  case hdmi
  case homeScreen
  case other
  case sVideo
  case tuner
  case usb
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
extension HMAccessory.ManufacturerFeature { public enum Kind: Sendable {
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
open class HMCharacteristicWriteAction: HMAction, @unchecked Sendable {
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
  case disabled
  case disabledNoCompatibleHomeHub
  case disabledNoHomeHub
  case disabledNoLocationServicesAuthorization
  case enabled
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
open class HMCharacteristicEvent: HMEvent, @unchecked Sendable {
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
  case everyEntry
  case everyExit
  case firstEntry
  case lastExit
  public static var atHome: HMPresenceEventType { .everyEntry }
  public static var notAtHome: HMPresenceEventType { .everyEntry }
}
public enum HMPresenceEventUserType: UInt, Sendable {
  case currentUser
  case homeUsers
  case customUsers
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
extension HMHome { public struct ProvisionalHomeConnectionDetails: @unchecked Sendable {
  public var transferToken: Data = Data()
  public init(transferToken: Data) { self.transferToken = transferToken }
  init() {}
} }
extension HMHome { public struct ProvisionalHomeTransferResult: @unchecked Sendable {
  public var transferredAccessories: [HMHome.ProvisionalHomeTransferResult.TransferredAccessory] = []
  public var failedAccessories: [HMHome.ProvisionalHomeTransferResult.FailedAccessory] = []
  public init(transferredAccessories: [HMHome.ProvisionalHomeTransferResult.TransferredAccessory], failedAccessories: [HMHome.ProvisionalHomeTransferResult.FailedAccessory]) { self.transferredAccessories = transferredAccessories; self.failedAccessories = failedAccessories }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult { public struct TransferredAccessory: @unchecked Sendable {
  public var uuid: UUID = UUID()
  public var name: String = ""
  public init(uuid: UUID, name: String) { self.uuid = uuid; self.name = name }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult { public struct FailedAccessory: @unchecked Sendable {
  public var uuid: UUID = UUID()
  public var name: String = ""
  public var reason: HMHome.ProvisionalHomeTransferResult.FailedAccessory.Reason = .unknown
  public var localizedFailureDescription: String? = nil
  public init(uuid: UUID, name: String, reason: HMHome.ProvisionalHomeTransferResult.FailedAccessory.Reason, localizedFailureDescription: String? = nil) { self.uuid = uuid; self.name = name; self.reason = reason; self.localizedFailureDescription = localizedFailureDescription }
  init() {}
} }
extension HMHome.ProvisionalHomeTransferResult.FailedAccessory { public enum Reason: Sendable {
  case unknown
  case unsupportedAccessoryType
} }
extension HMHome { public enum ProvisionalHomeTransferError: Swift.Error, Sendable {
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
extension HMHomeManager { public struct PairingIdentity: @unchecked Sendable {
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
public let HMAccessoryCategoryTypeLightbulb: String = "HMAccessoryCategoryTypeLightbulb"
public let HMAccessoryCategoryTypeOutlet: String = "HMAccessoryCategoryTypeOutlet"
public let HMAccessoryCategoryTypeProgrammableSwitch: String = "HMAccessoryCategoryTypeProgrammableSwitch"
public let HMAccessoryCategoryTypeSwitch: String = "HMAccessoryCategoryTypeSwitch"
public let HMAccessoryCategoryTypeFan: String = "HMAccessoryCategoryTypeFan"
public let HMAccessoryCategoryTypeAirPurifier: String = "HMAccessoryCategoryTypeAirPurifier"
public let HMAccessoryCategoryTypeThermostat: String = "HMAccessoryCategoryTypeThermostat"
public let HMAccessoryCategoryTypeAirConditioner: String = "HMAccessoryCategoryTypeAirConditioner"
public let HMAccessoryCategoryTypeAirDehumidifier: String = "HMAccessoryCategoryTypeAirDehumidifier"
public let HMAccessoryCategoryTypeAirHeater: String = "HMAccessoryCategoryTypeAirHeater"
public let HMAccessoryCategoryTypeAirHumidifier: String = "HMAccessoryCategoryTypeAirHumidifier"
public let HMAccessoryCategoryTypeWindow: String = "HMAccessoryCategoryTypeWindow"
public let HMAccessoryCategoryTypeWindowCovering: String = "HMAccessoryCategoryTypeWindowCovering"
public let HMAccessoryCategoryTypeDoor: String = "HMAccessoryCategoryTypeDoor"
public let HMAccessoryCategoryTypeDoorLock: String = "HMAccessoryCategoryTypeDoorLock"
public let HMAccessoryCategoryTypeGarageDoorOpener: String = "HMAccessoryCategoryTypeGarageDoorOpener"
public let HMAccessoryCategoryTypeVideoDoorbell: String = "HMAccessoryCategoryTypeVideoDoorbell"
public let HMAccessoryCategoryTypeSensor: String = "HMAccessoryCategoryTypeSensor"
public let HMAccessoryCategoryTypeSecuritySystem: String = "HMAccessoryCategoryTypeSecuritySystem"
public let HMAccessoryCategoryTypeIPCamera: String = "HMAccessoryCategoryTypeIPCamera"
public let HMAccessoryCategoryTypeSprinkler: String = "HMAccessoryCategoryTypeSprinkler"
public let HMAccessoryCategoryTypeFaucet: String = "HMAccessoryCategoryTypeFaucet"
public let HMAccessoryCategoryTypeShowerHead: String = "HMAccessoryCategoryTypeShowerHead"
public let HMAccessoryCategoryTypeBridge: String = "HMAccessoryCategoryTypeBridge"
public let HMAccessoryCategoryTypeRangeExtender: String = "HMAccessoryCategoryTypeRangeExtender"
public let HMAccessoryCategoryTypeAirPort: String = "HMAccessoryCategoryTypeAirPort"
public let HMAccessoryCategoryTypeWiFiRouter: String = "HMAccessoryCategoryTypeWiFiRouter"
public let HMAccessoryCategoryTypeAudioReceiver: String = "HMAccessoryCategoryTypeAudioReceiver"
public let HMAccessoryCategoryTypeSpeaker: String = "HMAccessoryCategoryTypeSpeaker"
public let HMAccessoryCategoryTypeTelevision: String = "HMAccessoryCategoryTypeTelevision"
public let HMAccessoryCategoryTypeTelevisionSetTopBox: String = "HMAccessoryCategoryTypeTelevisionSetTopBox"
public let HMAccessoryCategoryTypeTelevisionStreamingStick: String = "HMAccessoryCategoryTypeTelevisionStreamingStick"
public let HMAccessoryCategoryTypeOther: String = "HMAccessoryCategoryTypeOther"
public let HMCharacteristicPropertyReadable: String = "HMCharacteristicPropertyReadable"
public let HMCharacteristicPropertyWritable: String = "HMCharacteristicPropertyWritable"
public let HMCharacteristicPropertyHidden: String = "HMCharacteristicPropertyHidden"
public let HMCharacteristicTypeCurrentLightLevel: String = "HMCharacteristicTypeCurrentLightLevel"
public let HMCharacteristicTypeHue: String = "HMCharacteristicTypeHue"
public let HMCharacteristicTypeBrightness: String = "HMCharacteristicTypeBrightness"
public let HMCharacteristicTypeSaturation: String = "HMCharacteristicTypeSaturation"
public let HMCharacteristicTypeColorTemperature: String = "HMCharacteristicTypeColorTemperature"
public let HMCharacteristicTypeBatteryLevel: String = "HMCharacteristicTypeBatteryLevel"
public let HMCharacteristicTypeChargingState: String = "HMCharacteristicTypeChargingState"
public let HMCharacteristicTypeContactState: String = "HMCharacteristicTypeContactState"
public let HMCharacteristicTypeOutletInUse: String = "HMCharacteristicTypeOutletInUse"
public let HMCharacteristicTypePowerState: String = "HMCharacteristicTypePowerState"
public let HMCharacteristicTypeStatusLowBattery: String = "HMCharacteristicTypeStatusLowBattery"
public let HMCharacteristicTypeOutputState: String = "HMCharacteristicTypeOutputState"
public let HMCharacteristicTypeInputEvent: String = "HMCharacteristicTypeInputEvent"
public let HMCharacteristicTypePowerModeSelection: String = "HMCharacteristicTypePowerModeSelection"
public let HMCharacteristicTypeCurrentTemperature: String = "HMCharacteristicTypeCurrentTemperature"
public let HMCharacteristicTypeTargetTemperature: String = "HMCharacteristicTypeTargetTemperature"
public let HMCharacteristicTypeTemperatureUnits: String = "HMCharacteristicTypeTemperatureUnits"
public let HMCharacteristicTypeTargetHeatingCooling: String = "HMCharacteristicTypeTargetHeatingCooling"
public let HMCharacteristicTypeCurrentHeatingCooling: String = "HMCharacteristicTypeCurrentHeatingCooling"
public let HMCharacteristicTypeTargetHeaterCoolerState: String = "HMCharacteristicTypeTargetHeaterCoolerState"
public let HMCharacteristicTypeCurrentHeaterCoolerState: String = "HMCharacteristicTypeCurrentHeaterCoolerState"
public let HMCharacteristicTypeCoolingThreshold: String = "HMCharacteristicTypeCoolingThreshold"
public let HMCharacteristicTypeHeatingThreshold: String = "HMCharacteristicTypeHeatingThreshold"
public let HMCharacteristicTypeCurrentRelativeHumidity: String = "HMCharacteristicTypeCurrentRelativeHumidity"
public let HMCharacteristicTypeTargetRelativeHumidity: String = "HMCharacteristicTypeTargetRelativeHumidity"
public let HMCharacteristicTypeCurrentHumidifierDehumidifierState: String = "HMCharacteristicTypeCurrentHumidifierDehumidifierState"
public let HMCharacteristicTypeTargetHumidifierDehumidifierState: String = "HMCharacteristicTypeTargetHumidifierDehumidifierState"
public let HMCharacteristicTypeHumidifierThreshold: String = "HMCharacteristicTypeHumidifierThreshold"
public let HMCharacteristicTypeDehumidifierThreshold: String = "HMCharacteristicTypeDehumidifierThreshold"
public let HMCharacteristicTypeAirQuality: String = "HMCharacteristicTypeAirQuality"
public let HMCharacteristicTypeAirParticulateDensity: String = "HMCharacteristicTypeAirParticulateDensity"
public let HMCharacteristicTypeAirParticulateSize: String = "HMCharacteristicTypeAirParticulateSize"
public let HMCharacteristicTypeSmokeDetected: String = "HMCharacteristicTypeSmokeDetected"
public let HMCharacteristicTypeCarbonDioxideDetected: String = "HMCharacteristicTypeCarbonDioxideDetected"
public let HMCharacteristicTypeCarbonDioxideLevel: String = "HMCharacteristicTypeCarbonDioxideLevel"
public let HMCharacteristicTypeCarbonDioxidePeakLevel: String = "HMCharacteristicTypeCarbonDioxidePeakLevel"
public let HMCharacteristicTypeCarbonMonoxideDetected: String = "HMCharacteristicTypeCarbonMonoxideDetected"
public let HMCharacteristicTypeCarbonMonoxideLevel: String = "HMCharacteristicTypeCarbonMonoxideLevel"
public let HMCharacteristicTypeCarbonMonoxidePeakLevel: String = "HMCharacteristicTypeCarbonMonoxidePeakLevel"
public let HMCharacteristicTypeNitrogenDioxideDensity: String = "HMCharacteristicTypeNitrogenDioxideDensity"
public let HMCharacteristicTypeOzoneDensity: String = "HMCharacteristicTypeOzoneDensity"
public let HMCharacteristicTypePM10Density: String = "HMCharacteristicTypePM10Density"
public let HMCharacteristicTypePM2_5Density: String = "HMCharacteristicTypePM2_5Density"
public let HMCharacteristicTypeSulphurDioxideDensity: String = "HMCharacteristicTypeSulphurDioxideDensity"
public let HMCharacteristicTypeVolatileOrganicCompoundDensity: String = "HMCharacteristicTypeVolatileOrganicCompoundDensity"
public let HMCharacteristicTypeCurrentFanState: String = "HMCharacteristicTypeCurrentFanState"
public let HMCharacteristicTypeTargetFanState: String = "HMCharacteristicTypeTargetFanState"
public let HMCharacteristicTypeRotationDirection: String = "HMCharacteristicTypeRotationDirection"
public let HMCharacteristicTypeRotationSpeed: String = "HMCharacteristicTypeRotationSpeed"
public let HMCharacteristicTypeSwingMode: String = "HMCharacteristicTypeSwingMode"
public let HMCharacteristicTypeCurrentAirPurifierState: String = "HMCharacteristicTypeCurrentAirPurifierState"
public let HMCharacteristicTypeTargetAirPurifierState: String = "HMCharacteristicTypeTargetAirPurifierState"
public let HMCharacteristicTypeFilterLifeLevel: String = "HMCharacteristicTypeFilterLifeLevel"
public let HMCharacteristicTypeFilterChangeIndication: String = "HMCharacteristicTypeFilterChangeIndication"
public let HMCharacteristicTypeFilterResetChangeIndication: String = "HMCharacteristicTypeFilterResetChangeIndication"
public let HMCharacteristicTypeWaterLevel: String = "HMCharacteristicTypeWaterLevel"
public let HMCharacteristicTypeValveType: String = "HMCharacteristicTypeValveType"
public let HMCharacteristicTypeLeakDetected: String = "HMCharacteristicTypeLeakDetected"
public let HMCharacteristicTypeCurrentDoorState: String = "HMCharacteristicTypeCurrentDoorState"
public let HMCharacteristicTypeTargetDoorState: String = "HMCharacteristicTypeTargetDoorState"
public let HMCharacteristicTypeCurrentPosition: String = "HMCharacteristicTypeCurrentPosition"
public let HMCharacteristicTypeTargetPosition: String = "HMCharacteristicTypeTargetPosition"
public let HMCharacteristicTypePositionState: String = "HMCharacteristicTypePositionState"
public let HMCharacteristicTypeStatusJammed: String = "HMCharacteristicTypeStatusJammed"
public let HMCharacteristicTypeHoldPosition: String = "HMCharacteristicTypeHoldPosition"
public let HMCharacteristicTypeSlatType: String = "HMCharacteristicTypeSlatType"
public let HMCharacteristicTypeCurrentSlatState: String = "HMCharacteristicTypeCurrentSlatState"
public let HMCharacteristicTypeCurrentHorizontalTilt: String = "HMCharacteristicTypeCurrentHorizontalTilt"
public let HMCharacteristicTypeTargetHorizontalTilt: String = "HMCharacteristicTypeTargetHorizontalTilt"
public let HMCharacteristicTypeCurrentVerticalTilt: String = "HMCharacteristicTypeCurrentVerticalTilt"
public let HMCharacteristicTypeTargetVerticalTilt: String = "HMCharacteristicTypeTargetVerticalTilt"
public let HMCharacteristicTypeCurrentTilt: String = "HMCharacteristicTypeCurrentTilt"
public let HMCharacteristicTypeTargetTilt: String = "HMCharacteristicTypeTargetTilt"
public let HMCharacteristicTypeLockManagementAutoSecureTimeout: String = "HMCharacteristicTypeLockManagementAutoSecureTimeout"
public let HMCharacteristicTypeLockManagementControlPoint: String = "HMCharacteristicTypeLockManagementControlPoint"
public let HMCharacteristicTypeLockMechanismLastKnownAction: String = "HMCharacteristicTypeLockMechanismLastKnownAction"
public let HMCharacteristicTypeLockPhysicalControls: String = "HMCharacteristicTypeLockPhysicalControls"
public let HMCharacteristicTypeMotionDetected: String = "HMCharacteristicTypeMotionDetected"
public let HMCharacteristicTypeCurrentLockMechanismState: String = "HMCharacteristicTypeCurrentLockMechanismState"
public let HMCharacteristicTypeTargetLockMechanismState: String = "HMCharacteristicTypeTargetLockMechanismState"
public let HMCharacteristicTypeRemoteKey: String = "HMCharacteristicTypeRemoteKey"
public let HMCharacteristicTypeCurrentSecuritySystemState: String = "HMCharacteristicTypeCurrentSecuritySystemState"
public let HMCharacteristicTypeTargetSecuritySystemState: String = "HMCharacteristicTypeTargetSecuritySystemState"
public let HMCharacteristicTypeObstructionDetected: String = "HMCharacteristicTypeObstructionDetected"
public let HMCharacteristicTypeOccupancyDetected: String = "HMCharacteristicTypeOccupancyDetected"
public let HMCharacteristicTypeSecuritySystemAlarmType: String = "HMCharacteristicTypeSecuritySystemAlarmType"
public let HMCharacteristicPropertyRequiresAuthorizationData: String = "HMCharacteristicPropertyRequiresAuthorizationData"
public let HMCharacteristicTypeSupportedRTPConfiguration: String = "HMCharacteristicTypeSupportedRTPConfiguration"
public let HMCharacteristicTypeDigitalZoom: String = "HMCharacteristicTypeDigitalZoom"
public let HMCharacteristicTypeOpticalZoom: String = "HMCharacteristicTypeOpticalZoom"
public let HMCharacteristicTypeImageMirroring: String = "HMCharacteristicTypeImageMirroring"
public let HMCharacteristicTypeImageRotation: String = "HMCharacteristicTypeImageRotation"
public let HMCharacteristicTypeNightVision: String = "HMCharacteristicTypeNightVision"
public let HMCharacteristicTypeStreamingStatus: String = "HMCharacteristicTypeStreamingStatus"
public let HMCharacteristicTypeSupportedVideoStreamConfiguration: String = "HMCharacteristicTypeSupportedVideoStreamConfiguration"
public let HMCharacteristicTypeSupportedAudioStreamConfiguration: String = "HMCharacteristicTypeSupportedAudioStreamConfiguration"
public let HMCharacteristicTypeSelectedStreamConfiguration: String = "HMCharacteristicTypeSelectedStreamConfiguration"
public let HMCharacteristicTypeSetupStreamEndpoint: String = "HMCharacteristicTypeSetupStreamEndpoint"
public let HMCharacteristicTypeAudioFeedback: String = "HMCharacteristicTypeAudioFeedback"
public let HMCharacteristicTypeVolume: String = "HMCharacteristicTypeVolume"
public let HMCharacteristicTypeMute: String = "HMCharacteristicTypeMute"
public let HMCharacteristicTypeVolumeSelector: String = "HMCharacteristicTypeVolumeSelector"
public let HMCharacteristicTypeVolumeControlType: String = "HMCharacteristicTypeVolumeControlType"
public let HMCharacteristicTypeClosedCaptions: String = "HMCharacteristicTypeClosedCaptions"
public let HMCharacteristicTypePictureMode: String = "HMCharacteristicTypePictureMode"
public let HMCharacteristicTypeActive: String = "HMCharacteristicTypeActive"
public let HMCharacteristicTypeStatusTampered: String = "HMCharacteristicTypeStatusTampered"
public let HMCharacteristicTypeStatusFault: String = "HMCharacteristicTypeStatusFault"
public let HMCharacteristicTypeStatusActive: String = "HMCharacteristicTypeStatusActive"
public let HMCharacteristicTypeInUse: String = "HMCharacteristicTypeInUse"
public let HMCharacteristicTypeIsConfigured: String = "HMCharacteristicTypeIsConfigured"
public let HMCharacteristicTypeRemainingDuration: String = "HMCharacteristicTypeRemainingDuration"
public let HMCharacteristicTypeSetDuration: String = "HMCharacteristicTypeSetDuration"
public let HMCharacteristicTypeProgramMode: String = "HMCharacteristicTypeProgramMode"
public let HMCharacteristicTypeWiFiSatelliteStatus: String = "HMCharacteristicTypeWiFiSatelliteStatus"
public let HMCharacteristicTypeWANStatusList: String = "HMCharacteristicTypeWANStatusList"
public let HMCharacteristicTypeTargetMediaState: String = "HMCharacteristicTypeTargetMediaState"
public let HMCharacteristicTypeRouterStatus: String = "HMCharacteristicTypeRouterStatus"
public let HMCharacteristicTypeCurrentMediaState: String = "HMCharacteristicTypeCurrentMediaState"
public let HMCharacteristicTypeCurrentVisibilityState: String = "HMCharacteristicTypeCurrentVisibilityState"
public let HMCharacteristicTypeTargetVisibilityState: String = "HMCharacteristicTypeTargetVisibilityState"
public let HMCharacteristicPropertySupportsEventNotification: String = "HMCharacteristicPropertySupportsEventNotification"
public let HMCharacteristicTypeName: String = "HMCharacteristicTypeName"
public let HMCharacteristicTypeIdentify: String = "HMCharacteristicTypeIdentify"
public let HMCharacteristicTypeVersion: String = "HMCharacteristicTypeVersion"
public let HMCharacteristicTypeLogs: String = "HMCharacteristicTypeLogs"
public let HMCharacteristicTypeAdminOnlyAccess: String = "HMCharacteristicTypeAdminOnlyAccess"
public let HMCharacteristicTypeHardwareVersion: String = "HMCharacteristicTypeHardwareVersion"
public let HMCharacteristicTypeSoftwareVersion: String = "HMCharacteristicTypeSoftwareVersion"
public let HMCharacteristicTypeLabelIndex: String = "HMCharacteristicTypeLabelIndex"
public let HMCharacteristicTypeLabelNamespace: String = "HMCharacteristicTypeLabelNamespace"
public let HMCharacteristicTypeActiveIdentifier: String = "HMCharacteristicTypeActiveIdentifier"
public let HMCharacteristicTypeIdentifier: String = "HMCharacteristicTypeIdentifier"
public let HMCharacteristicTypeInputDeviceType: String = "HMCharacteristicTypeInputDeviceType"
public let HMCharacteristicTypeInputSourceType: String = "HMCharacteristicTypeInputSourceType"
public let HMCharacteristicTypeConfiguredName: String = "HMCharacteristicTypeConfiguredName"
public let HMCharacteristicTypeManufacturer: String = "HMCharacteristicTypeManufacturer"
public let HMCharacteristicTypeModel: String = "HMCharacteristicTypeModel"
public let HMCharacteristicTypeFirmwareVersion: String = "HMCharacteristicTypeFirmwareVersion"
public let HMCharacteristicTypeSerialNumber: String = "HMCharacteristicTypeSerialNumber"
public let HMCharacteristicMetadataFormatBool: String = "HMCharacteristicMetadataFormatBool"
public let HMCharacteristicMetadataFormatString: String = "HMCharacteristicMetadataFormatString"
public let HMCharacteristicMetadataFormatInt: String = "HMCharacteristicMetadataFormatInt"
public let HMCharacteristicMetadataFormatFloat: String = "HMCharacteristicMetadataFormatFloat"
public let HMCharacteristicMetadataFormatUInt8: String = "HMCharacteristicMetadataFormatUInt8"
public let HMCharacteristicMetadataFormatUInt16: String = "HMCharacteristicMetadataFormatUInt16"
public let HMCharacteristicMetadataFormatUInt32: String = "HMCharacteristicMetadataFormatUInt32"
public let HMCharacteristicMetadataFormatUInt64: String = "HMCharacteristicMetadataFormatUInt64"
public let HMCharacteristicMetadataFormatData: String = "HMCharacteristicMetadataFormatData"
public let HMCharacteristicMetadataFormatTLV8: String = "HMCharacteristicMetadataFormatTLV8"
public let HMCharacteristicMetadataFormatArray: String = "HMCharacteristicMetadataFormatArray"
public let HMCharacteristicMetadataFormatDictionary: String = "HMCharacteristicMetadataFormatDictionary"
public let HMCharacteristicMetadataUnitsPercentage: String = "HMCharacteristicMetadataUnitsPercentage"
public let HMCharacteristicMetadataUnitsPartsPerMillion: String = "HMCharacteristicMetadataUnitsPartsPerMillion"
public let HMCharacteristicMetadataUnitsCelsius: String = "HMCharacteristicMetadataUnitsCelsius"
public let HMCharacteristicMetadataUnitsFahrenheit: String = "HMCharacteristicMetadataUnitsFahrenheit"
public let HMCharacteristicMetadataUnitsSeconds: String = "HMCharacteristicMetadataUnitsSeconds"
public let HMCharacteristicMetadataUnitsLux: String = "HMCharacteristicMetadataUnitsLux"
public let HMCharacteristicMetadataUnitsMicrogramsPerCubicMeter: String = "HMCharacteristicMetadataUnitsMicrogramsPerCubicMeter"
public let HMCharacteristicMetadataUnitsArcDegree: String = "HMCharacteristicMetadataUnitsArcDegree"
public let HMServiceTypeLightbulb: String = "HMServiceTypeLightbulb"
public let HMServiceTypeLightSensor: String = "HMServiceTypeLightSensor"
public let HMServiceTypeSwitch: String = "HMServiceTypeSwitch"
public let HMServiceTypeBattery: String = "HMServiceTypeBattery"
public let HMServiceTypeOutlet: String = "HMServiceTypeOutlet"
public let HMServiceTypeStatefulProgrammableSwitch: String = "HMServiceTypeStatefulProgrammableSwitch"
public let HMServiceTypeStatelessProgrammableSwitch: String = "HMServiceTypeStatelessProgrammableSwitch"
public let HMServiceTypeAirPurifier: String = "HMServiceTypeAirPurifier"
public let HMServiceTypeAirQualitySensor: String = "HMServiceTypeAirQualitySensor"
public let HMServiceTypeCarbonDioxideSensor: String = "HMServiceTypeCarbonDioxideSensor"
public let HMServiceTypeCarbonMonoxideSensor: String = "HMServiceTypeCarbonMonoxideSensor"
public let HMServiceTypeSmokeSensor: String = "HMServiceTypeSmokeSensor"
public let HMServiceTypeHeaterCooler: String = "HMServiceTypeHeaterCooler"
public let HMServiceTypeTemperatureSensor: String = "HMServiceTypeTemperatureSensor"
public let HMServiceTypeThermostat: String = "HMServiceTypeThermostat"
public let HMServiceTypeFan: String = "HMServiceTypeFan"
public let HMServiceTypeFilterMaintenance: String = "HMServiceTypeFilterMaintenance"
public let HMServiceTypeHumidifierDehumidifier: String = "HMServiceTypeHumidifierDehumidifier"
public let HMServiceTypeHumiditySensor: String = "HMServiceTypeHumiditySensor"
public let HMServiceTypeVentilationFan: String = "HMServiceTypeVentilationFan"
public let HMServiceTypeWindow: String = "HMServiceTypeWindow"
public let HMServiceTypeWindowCovering: String = "HMServiceTypeWindowCovering"
public let HMServiceTypeSlats: String = "HMServiceTypeSlats"
public let HMServiceTypeFaucet: String = "HMServiceTypeFaucet"
public let HMServiceTypeValve: String = "HMServiceTypeValve"
public let HMServiceTypeIrrigationSystem: String = "HMServiceTypeIrrigationSystem"
public let HMServiceTypeLeakSensor: String = "HMServiceTypeLeakSensor"
public let HMServiceTypeDoor: String = "HMServiceTypeDoor"
public let HMServiceTypeDoorbell: String = "HMServiceTypeDoorbell"
public let HMServiceTypeGarageDoorOpener: String = "HMServiceTypeGarageDoorOpener"
public let HMServiceTypeLockManagement: String = "HMServiceTypeLockManagement"
public let HMServiceTypeLockMechanism: String = "HMServiceTypeLockMechanism"
public let HMServiceTypeMotionSensor: String = "HMServiceTypeMotionSensor"
public let HMServiceTypeOccupancySensor: String = "HMServiceTypeOccupancySensor"
public let HMServiceTypeSecuritySystem: String = "HMServiceTypeSecuritySystem"
public let HMServiceTypeContactSensor: String = "HMServiceTypeContactSensor"
public let HMServiceTypeCameraControl: String = "HMServiceTypeCameraControl"
public let HMServiceTypeCameraRTPStreamManagement: String = "HMServiceTypeCameraRTPStreamManagement"
public let HMServiceTypeMicrophone: String = "HMServiceTypeMicrophone"
public let HMServiceTypeSpeaker: String = "HMServiceTypeSpeaker"
public let HMServiceTypeInputSource: String = "HMServiceTypeInputSource"
public let HMServiceTypeTelevision: String = "HMServiceTypeTelevision"
public let HMServiceTypeWiFiRouter: String = "HMServiceTypeWiFiRouter"
public let HMServiceTypeWiFiSatellite: String = "HMServiceTypeWiFiSatellite"
public let HMServiceTypeLabel: String = "HMServiceTypeLabel"
public let HMServiceTypeAccessoryInformation: String = "HMServiceTypeAccessoryInformation"
public let HMActionSetTypeHomeArrival: String = "HMActionSetTypeHomeArrival"
public let HMActionSetTypeHomeDeparture: String = "HMActionSetTypeHomeDeparture"
public let HMActionSetTypeSleep: String = "HMActionSetTypeSleep"
public let HMActionSetTypeWakeUp: String = "HMActionSetTypeWakeUp"
public let HMActionSetTypeUserDefined: String = "HMActionSetTypeUserDefined"
public let HMActionSetTypeTriggerOwned: String = "HMActionSetTypeTriggerOwned"
public let HMCharacteristicKeyPath: String = "HMCharacteristicKeyPath"
public let HMCharacteristicValueKeyPath: String = "HMCharacteristicValueKeyPath"
public let HMPresenceKeyPath: String = "HMPresenceKeyPath"
public let HMUserFailedAccessoriesKey: String = "HMUserFailedAccessoriesKey"
public let HMErrorDomain: String = "HMErrorDomain"
