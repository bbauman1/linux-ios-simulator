// Names of CloudKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreLocation

func _missing<T>(_ what: String = #function) -> T { fatalError("CloudKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CloudKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CKRecordZone { public enum EncryptionScope: Int, Sendable {
  case perRecord = 0
  case perZone = 1
} }
extension CKRecord {
  public func allTokens() -> [String] { _idle(); return [] }
}
public struct CKRecordKeyValueIterator: @unchecked Sendable {
  init() {}
}
extension CKAsset { public struct ExportedAssetID: @unchecked Sendable {
  init() {}
} }
/// The nearest first.
open class CKLocationSortDescriptor: NSSortDescriptor, @unchecked Sendable {
  public let relativeLocation: CLLocation
  public init(key: String, relativeLocation: CLLocation) { 
    self.relativeLocation = relativeLocation
    let nearer: Comparator = { a, b in
      let a = (a as? CLLocation)?.distance(from: relativeLocation) ?? .infinity, b = (b as? CLLocation)?.distance(from: relativeLocation) ?? .infinity
      return a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame
    }
    #if SIM_OBJC_RUNTIME
    super.init(key: key, ascending: true, comparator: nearer)
    #else
    super.init(keyPath: \Any.self, ascending: true, comparator: Self._comparator(key: key, nearer)); _name(key)
    #endif
  }
  #if SIM_OBJC_RUNTIME
  public override init() { relativeLocation = CLLocation(latitude: 0, longitude: 0); super.init() }  // GNUstep's copies start with it
  public required init?(coder: NSCoder) { relativeLocation = CLLocation(latitude: 0, longitude: 0); super.init(coder: coder) }
  #endif
}
extension CKFetchRecordZoneChangesOperation { open class ZoneOptions: NSObject, @unchecked Sendable {
  open var desiredKeys: [String]? = nil
  open var previousServerChangeToken: CKServerChangeToken? = nil
  open var resultsLimit: Int = 0
} }
extension CKNotification { open class ID: NSObject, @unchecked Sendable {
} }
public enum CKSyncEngineAccountChangeType: Int, Sendable {
  case signIn
  case signOut
  case switchAccounts
}
public enum CKSyncEngineZoneDeletionReason: Int, Sendable {
  case deleted = 0
  case encryptedDataReset = 2
  case purged = 1
}
public enum CKSyncEngineEventType: Int, Sendable {
  case stateUpdate
  case accountChange
  case fetchedDatabaseChanges
  case fetchedRecordZoneChanges
  case sentDatabaseChanges
  case sentRecordZoneChanges
  case willFetchChanges
  case willFetchRecordZoneChanges
  case didFetchRecordZoneChanges
  case didFetchChanges
  case willSendChanges
  case didSendChanges
}
public enum CKSyncEngineSyncReason: Int, Sendable {
  case scheduled
  case manual
}
public enum CKSyncEnginePendingRecordZoneChangeType: Int, Sendable {
  case deleteRecord = 1
  case saveRecord = 0
}
public enum CKSyncEnginePendingDatabaseChangeType: Int, Sendable {
  case deleteZone = 1
  case saveZone = 0
}
extension CKShare { public enum ParticipantAcceptanceStatus: Int, Sendable {
  case unknown = 0
  case pending = 1
  case accepted = 2
  case removed = 3
} }
extension CKShare { public enum ParticipantPermission: Int, Sendable {
  case none = 1
  case readOnly = 2
  case readWrite = 3
  case unknown = 0
} }
extension CKShare { public enum ParticipantRole: Int, Sendable {
  case owner = 1
  case privateUser = 3
  case publicUser = 4
  case unknown = 0
  case administrator = 2
} }
extension CKShare { open class AccessRequester: NSObject, @unchecked Sendable {
  private var _participantLookupInfo: CKUserIdentity.LookupInfo?; open var participantLookupInfo: CKUserIdentity.LookupInfo { get { if let it = _participantLookupInfo { return it }; let it: CKUserIdentity.LookupInfo = CKUserIdentity.LookupInfo(); _participantLookupInfo = it; return it } set { _participantLookupInfo = newValue } }
  private var _userIdentity: CKUserIdentity?; open var userIdentity: CKUserIdentity { get { if let it = _userIdentity { return it }; let it: CKUserIdentity = CKUserIdentity(); _userIdentity = it; return it } set { _userIdentity = newValue } }
} }
extension CKShare { open class BlockedIdentity: NSObject, @unchecked Sendable {
  private var _userIdentity: CKUserIdentity?; open var userIdentity: CKUserIdentity { get { if let it = _userIdentity { return it }; let it: CKUserIdentity = CKUserIdentity(); _userIdentity = it; return it } set { _userIdentity = newValue } }
} }
public struct CKShareTransferRepresentation: @unchecked Sendable {
  init() {}
}
extension CKShareTransferRepresentation { public struct ExportedShare: @unchecked Sendable {
  init() {}
} }
open class CKAllowedSharingOptions: NSObject, @unchecked Sendable {
  public static let standard: CKAllowedSharingOptions = CKAllowedSharingOptions()
  open var allowedParticipantAccessOptions: CKSharingParticipantAccessOption = []
  open var allowedParticipantPermissionOptions: CKSharingParticipantPermissionOption = []
  open var allowsAccessRequests: Bool = false
  open var allowsParticipantsToInviteOthers: Bool = false
  public convenience init(allowedParticipantPermissionOptions: CKSharingParticipantPermissionOption, allowedParticipantAccessOptions: CKSharingParticipantAccessOption) { self.init(); self.allowedParticipantPermissionOptions = allowedParticipantPermissionOptions; self.allowedParticipantAccessOptions = allowedParticipantAccessOptions }
}
public struct CKSharingParticipantAccessOption: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `any` = CKSharingParticipantAccessOption(rawValue: 3)
  public static let anyoneWithLink = CKSharingParticipantAccessOption(rawValue: 1)
  public static let specifiedRecipientsOnly = CKSharingParticipantAccessOption(rawValue: 2)
}
public struct CKSharingParticipantPermissionOption: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `any` = CKSharingParticipantPermissionOption(rawValue: 3)
  public static let readOnly = CKSharingParticipantPermissionOption(rawValue: 1)
  public static let readWrite = CKSharingParticipantPermissionOption(rawValue: 2)
}
open class CKSystemSharingUIObserver: NSObject, @unchecked Sendable {
  open var systemSharingUIDidSaveShareBlock: ((CKRecord.ID, Result<CKShare, any Error>) -> Void)? = nil
  open var systemSharingUIDidStopSharingBlock: ((CKRecord.ID, Result<Void, any Error>) -> Void)? = nil
  public convenience init(container: CKContainer) { self.init() }
}
open class CKUserIdentity: NSObject, @unchecked Sendable {
  open var hasiCloudAccount: Bool = false
  open var lookupInfo: CKUserIdentity.LookupInfo? = nil
  open var userRecordID: CKRecord.ID? = nil
  open var contactIdentifiers: [String] = []
  open var nameComponents: PersonNameComponents? = nil
}
extension CKUserIdentity { open class LookupInfo: NSObject, @unchecked Sendable {
  open var emailAddress: String? = nil
  open var phoneNumber: String? = nil
  open var userRecordID: CKRecord.ID? = nil
  public convenience init(emailAddress: String) { self.init(); self.emailAddress = emailAddress }
  public convenience init(phoneNumber: String) { self.init(); self.phoneNumber = phoneNumber }
  public convenience init(userRecordID: CKRecord.ID) { self.init(); self.userRecordID = userRecordID }
} }
extension CKContainer {
  public func status(forApplicationPermission: CKContainer.ApplicationPermissions, completionHandler: @escaping (CKContainer.ApplicationPermissionStatus, (any Error)?) -> Void) { _idle(); return completionHandler(.initialState, _unavailable()) }
  public func discoverAllIdentities(completionHandler: @escaping ([CKUserIdentity]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withEmailAddress: String, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withPhoneNumber: String, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withUserRecordID: CKRecord.ID, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func allUserIdentitiesFromContacts() async throws -> [CKUserIdentity] { throw _unavailable() }
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: (CKContainer) throws -> R) rethrows -> R { try body(self) }
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: (CKContainer) async throws -> R) async rethrows -> R { try await body(self) }
  public func discoverUserIdentities(forEmailAddresses: [String], completionHandler: @escaping (Result<[String : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func discoverUserIdentities(forPhoneNumbers: [String], completionHandler: @escaping (Result<[String : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func discoverUserIdentities(forUserRecordIDs: [CKRecord.ID], completionHandler: @escaping (Result<[CKRecord.ID : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func requestShareAccess(for a: [URL]) async throws -> [URL : Result<Void, any Error>] { throw _unavailable() }
  public func userIdentities(forEmailAddresses: [String]) async throws -> [String : CKUserIdentity] { throw _unavailable() }
  public func userIdentities(forPhoneNumbers: [String]) async throws -> [String : CKUserIdentity] { throw _unavailable() }
  public func userIdentities(forUserRecordIDs: [CKRecord.ID]) async throws -> [CKRecord.ID : CKUserIdentity] { throw _unavailable() }
  public func userIdentity(forEmailAddress: String) async throws -> CKUserIdentity? { throw _unavailable() }
  public func userIdentity(forPhoneNumber: String) async throws -> CKUserIdentity? { throw _unavailable() }
  public func userIdentity(forUserRecordID: CKRecord.ID) async throws -> CKUserIdentity? { throw _unavailable() }
  public func status(forApplicationPermission: CKContainer.ApplicationPermissions) async throws -> CKContainer.ApplicationPermissionStatus { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKContainer.ApplicationPermissionStatus, any Error>) in status(forApplicationPermission: forApplicationPermission, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func discoverAllIdentities() async throws -> [CKUserIdentity] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[CKUserIdentity], any Error>) in discoverAllIdentities(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func discoverUserIdentity(withEmailAddress: String) async throws -> CKUserIdentity { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKUserIdentity, any Error>) in discoverUserIdentity(withEmailAddress: withEmailAddress, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func discoverUserIdentity(withPhoneNumber: String) async throws -> CKUserIdentity { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKUserIdentity, any Error>) in discoverUserIdentity(withPhoneNumber: withPhoneNumber, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func discoverUserIdentity(withUserRecordID: CKRecord.ID) async throws -> CKUserIdentity { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKUserIdentity, any Error>) in discoverUserIdentity(withUserRecordID: withUserRecordID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension CKContainer { public enum Application: Sendable {
} }
extension CKOperationGroup { public enum TransferSize: Int, Sendable {
  case kilobytes = 1
  case megabytes = 2
  case gigabytes = 5
  case tensOfMegabytes = 3
  case tensOfGigabytes = 6
  case hundredsOfMegabytes = 4
  case hundredsOfGigabytes = 7
  case unknown = 0
} }
open class CKFetchWebAuthTokenOperation: CKDatabaseOperation, @unchecked Sendable {
  open var apiToken: String? = nil
  open var fetchWebAuthTokenCompletionBlock: ((String?, (any Error)?) -> Void)? = nil
  open var fetchWebAuthTokenResultBlock: ((Result<String, any Error>) -> Void)? = nil
  public convenience init(apiToken: String) { self.init(); self.apiToken = apiToken }
  public convenience init(APIToken: String) { self.init(apiToken: APIToken) }
  override func finish(with error: CKError?) {
    let error = error ?? CKError(.notAuthenticated, "No iCloud account is configured")
    fetchWebAuthTokenCompletionBlock?(nil, error); fetchWebAuthTokenResultBlock?(.failure(error))
  }
}
extension CKError {
  public static var resultsTruncated: CKError.Code { .resultsTruncated }
}
open class CKDiscoverAllUserIdentitiesOperation: CKOperation, @unchecked Sendable {
  open var userIdentityDiscoveredBlock: ((CKUserIdentity) -> Void)? = nil
  open var discoverAllUserIdentitiesCompletionBlock: (((any Error)?) -> Void)? = nil
  open var discoverAllUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  override func finish(with error: CKError?) {
    let error = error ?? CKError(.notAuthenticated, "No iCloud account is configured")
    discoverAllUserIdentitiesCompletionBlock?(error); discoverAllUserIdentitiesResultBlock?(.failure(error))
  }
}
open class CKDiscoverUserIdentitiesOperation: CKOperation, @unchecked Sendable {
  open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo] = []
  open var userIdentityDiscoveredBlock: ((CKUserIdentity, CKUserIdentity.LookupInfo) -> Void)? = nil
  open var discoverUserIdentitiesCompletionBlock: (((any Error)?) -> Void)? = nil
  open var discoverUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  public convenience init(userIdentityLookupInfos: [CKUserIdentity.LookupInfo]) { self.init(); self.userIdentityLookupInfos = userIdentityLookupInfos }
}
open class CKFetchRecordChangesOperation: CKDatabaseOperation, @unchecked Sendable {
  open var recordZoneID: CKRecordZone.ID? = nil
  open var previousServerChangeToken: CKServerChangeToken? = nil
  open var desiredKeys: [String]? = nil
  open var resultsLimit: Int = 0
  open var moreComing: Bool = false
  open var recordChangedBlock: ((CKRecord) -> Void)? = nil
  open var recordWithIDWasDeletedBlock: ((CKRecord.ID) -> Void)? = nil
  open var fetchRecordChangesCompletionBlock: ((CKServerChangeToken?, Data?, (any Error)?) -> Void)? = nil
  public convenience init(recordZoneID: CKRecordZone.ID, previousServerChangeToken: CKServerChangeToken? = nil) { self.init(); self.recordZoneID = recordZoneID; self.previousServerChangeToken = previousServerChangeToken }
}
open class CKShareRequestAccessOperation: CKOperation, @unchecked Sendable {
  open var perShareAccessRequestResultBlock: ((URL, Result<Void, any Error>) -> Void)? = nil
  open var shareAccessRequestResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var shareURLs: [URL]? = nil
  public convenience init(shareURLs: [URL]) { self.init(); self.shareURLs = shareURLs }
}
public let CKOwnerDefaultName: String = "__defaultOwner__"
public let CKRecordParentKey: String = "CKRecordParentKey"
public let CKRecordShareKey: String = "CKRecordShareKey"
public let CKRecordTypeShare: String = "CKRecordTypeShare"
public let CKRecordTypeUserRecord: String = "CKRecordTypeUserRecord"
public let CKRecordZoneDefaultName: String = "CKRecordZoneDefaultName"
public let CKShareThumbnailImageDataKey: String = "CKShareThumbnailImageDataKey"
public let CKShareTitleKey: String = "CKShareTitleKey"
public let CKShareTypeKey: String = "CKShareTypeKey"
