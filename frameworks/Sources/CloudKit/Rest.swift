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

extension CKRecordZone {
}
extension CKRecordZone.ID {
}
extension CKRecordZone.Capabilities {
}
extension CKRecordZone { public enum EncryptionScope: Int, Sendable {
  case perRecord
  case perZone
} }
extension CKRecord {
  public func makeIterator() -> CKRecordKeyValueIterator { _idle(); return CKRecordKeyValueIterator() }
  public func allTokens() -> [String] { _idle(); return [] }
}
public struct CKRecordKeyValueIterator: @unchecked Sendable {
  init() {}
}
extension CKRecordKeyValueSetting {
  public func allKeys() -> [String] { [] }
  public func changedKeys() -> [String] { [] }
}
extension CKRecord.ID {
}
extension CKRecord.Reference {
}
extension CKAsset {
}
extension CKAsset { public struct ExportedAssetID: @unchecked Sendable {
  init() {}
} }
extension CKModifyRecordZonesOperation {
}
extension CKModifyRecordsOperation {
}
open class CKFetchRecordZonesOperation: NSObject, @unchecked Sendable {
  open var recordZoneIDs: [CKRecordZone.ID]? = nil
  open var fetchRecordZonesCompletionBlock: (([CKRecordZone.ID : CKRecordZone]?, (any Error)?) -> Void)? = nil
  open var fetchRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var perRecordZoneResultBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)? = nil
  public convenience init(recordZoneIDs: [CKRecordZone.ID]) { self.init(); self.recordZoneIDs = recordZoneIDs }
  public static func fetchAllRecordZonesOperation() -> Self { _missing("fetchAllRecordZonesOperation") }
}
extension CKFetchRecordsOperation {
  public static func fetchCurrentUserRecordOperation() -> Self { _missing("fetchCurrentUserRecordOperation") }
}
extension CKQueryOperation {
}
open class CKLocationSortDescriptor: NSObject, @unchecked Sendable {
  private var _relativeLocation: CLLocation?; open var relativeLocation: CLLocation { get { if let it = _relativeLocation { return it }; let it: CLLocation = CLLocation(latitude: 0, longitude: 0); _relativeLocation = it; return it } set { _relativeLocation = newValue } }
  public convenience init(key: String, relativeLocation: CLLocation) { self.init(); self.relativeLocation = relativeLocation }
  public convenience init(key: String? = nil, ascending: Bool, comparator: Comparator) { self.init() }
}
extension CKFetchDatabaseChangesOperation {
}
extension CKRecordZoneSubscription {
}
extension CKFetchRecordZoneChangesOperation {
}
extension CKFetchRecordZoneChangesOperation { open class ZoneOptions: NSObject, @unchecked Sendable {
  open var desiredKeys: [String]? = nil
  open var previousServerChangeToken: CKServerChangeToken? = nil
  open var resultsLimit: Int = 0
} }
open class CKFetchSubscriptionsOperation: NSObject, @unchecked Sendable {
  open var fetchSubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  public static func fetchAllSubscriptionsOperation() -> Self { _missing("fetchAllSubscriptionsOperation") }
}
extension CKQuerySubscription.Options {
}
extension CKNotification {
}
extension CKNotification { open class ID: NSObject, @unchecked Sendable {
} }
open class CKSyncEngine: NSObject, @unchecked Sendable {
  private var _state: CKSyncEngine.State?; open var state: CKSyncEngine.State { get { if let it = _state { return it }; let it: CKSyncEngine.State = CKSyncEngine.State(); _state = it; return it } set { _state = newValue } }
  public convenience init(_ a: CKSyncEngine.Configuration) { self.init() }
  open func fetchChanges(_ a: CKSyncEngine.FetchChangesOptions) async throws { throw _unavailable() }
  open func sendChanges(_ a: CKSyncEngine.SendChangesOptions) async throws { throw _unavailable() }
  open func cancelOperations() async { _idle() }
}
extension CKSyncEngine { public struct Configuration: @unchecked Sendable {
  private var _delegate: (any CKSyncEngineDelegate)?; public var delegate: any CKSyncEngineDelegate { get { _delegate ?? _missing() } set { _delegate = newValue } }
  public var automaticallySync: Bool = false
  public var stateSerialization: CKSyncEngine.State.Serialization? = nil
  init() {}
} }
public protocol CKSyncEngineDelegate: NSObjectProtocol {
  func handleEvent(_ a: CKSyncEngine.Event, syncEngine: CKSyncEngine) async
  func nextRecordZoneChangeBatch(_ a: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch?
  func nextFetchChangesOptions(_ a: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions
}
extension CKSyncEngineDelegate {
  public func handleEvent(_ a: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {  }
  public func nextRecordZoneChangeBatch(_ a: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? { nil }
  public func nextFetchChangesOptions(_ a: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions { CKSyncEngine.FetchChangesOptions() }
}
extension CKSyncEngine { public enum Event: Sendable {
  case accountChange(CKSyncEngine.Event.AccountChange)
  case willFetchChanges(CKSyncEngine.Event.WillFetchChanges)
  case fetchedDatabaseChanges(CKSyncEngine.Event.FetchedDatabaseChanges)
  case didFetchChanges(CKSyncEngine.Event.DidFetchChanges)
  case willFetchRecordZoneChanges(CKSyncEngine.Event.WillFetchRecordZoneChanges)
  case fetchedRecordZoneChanges(CKSyncEngine.Event.FetchedRecordZoneChanges)
  case didFetchRecordZoneChanges(CKSyncEngine.Event.DidFetchRecordZoneChanges)
  case willSendChanges(CKSyncEngine.Event.WillSendChanges)
  case sentDatabaseChanges(CKSyncEngine.Event.SentDatabaseChanges)
  case sentRecordZoneChanges(CKSyncEngine.Event.SentRecordZoneChanges)
  case didSendChanges(CKSyncEngine.Event.DidSendChanges)
  case stateUpdate(CKSyncEngine.Event.StateUpdate)
} }
extension CKSyncEngine.Event { public struct AccountChange: @unchecked Sendable {
  private var _changeType: CKSyncEngine.Event.AccountChange.ChangeType?; public var changeType: CKSyncEngine.Event.AccountChange.ChangeType { get { _changeType ?? _missing() } set { _changeType = newValue } }
  init() {}
} }
extension CKSyncEngine.Event.AccountChange { public enum ChangeType: Sendable {
  case signIn(currentUser: CKRecord.ID)
  case signOut(previousUser: CKRecord.ID)
  case switchAccounts(previousUser: CKRecord.ID, currentUser: CKRecord.ID)
} }
public enum CKSyncEngineAccountChangeType: Int, Sendable {
  case signIn
  case signOut
  case switchAccounts
}
extension CKSyncEngine.Event { public struct WillFetchChanges: @unchecked Sendable {
  private var _context: CKSyncEngine.FetchChangesContext?; public var context: CKSyncEngine.FetchChangesContext { get { _context ?? CKSyncEngine.FetchChangesContext() } set { _context = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct FetchedDatabaseChanges: @unchecked Sendable {
  public var deletions: [CKDatabase.DatabaseChange.Deletion] = []
  public var modifications: [CKDatabase.DatabaseChange.Modification] = []
  init() {}
} }
public enum CKSyncEngineZoneDeletionReason: Int, Sendable {
  case deleted
  case encryptedDataReset
  case purged
}
extension CKSyncEngine.Event { public struct DidFetchChanges: @unchecked Sendable {
  private var _context: CKSyncEngine.FetchChangesContext?; public var context: CKSyncEngine.FetchChangesContext { get { _context ?? CKSyncEngine.FetchChangesContext() } set { _context = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct WillFetchRecordZoneChanges: @unchecked Sendable {
  private var _zoneID: CKRecordZone.ID?; public var zoneID: CKRecordZone.ID { get { _zoneID ?? CKRecordZone.ID() } set { _zoneID = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct FetchedRecordZoneChanges: @unchecked Sendable {
  public var deletions: [CKDatabase.RecordZoneChange.Deletion] = []
  public var modifications: [CKDatabase.RecordZoneChange.Modification] = []
  init() {}
} }
extension CKSyncEngine.Event { public struct DidFetchRecordZoneChanges: @unchecked Sendable {
  private var _zoneID: CKRecordZone.ID?; public var zoneID: CKRecordZone.ID { get { _zoneID ?? CKRecordZone.ID() } set { _zoneID = newValue } }
  public var error: CKError? = nil
  init() {}
} }
extension CKSyncEngine.Event { public struct WillSendChanges: @unchecked Sendable {
  private var _context: CKSyncEngine.SendChangesContext?; public var context: CKSyncEngine.SendChangesContext { get { _context ?? CKSyncEngine.SendChangesContext() } set { _context = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct SentDatabaseChanges: @unchecked Sendable {
  public var deletedZoneIDs: [CKRecordZone.ID] = []
  public var savedZones: [CKRecordZone] = []
  public var failedZoneDeletes: [CKRecordZone.ID : CKError] = [:]
  public var failedZoneSaves: [CKSyncEngine.Event.SentDatabaseChanges.FailedZoneSave] = []
  init() {}
} }
extension CKSyncEngine.Event.SentDatabaseChanges { public struct FailedZoneSave: @unchecked Sendable {
  private var _error: CKError?; public var error: CKError { get { _error ?? _missing() } set { _error = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct SentRecordZoneChanges: @unchecked Sendable {
  public var deletedRecordIDs: [CKRecord.ID] = []
  public var savedRecords: [CKRecord] = []
  public var failedRecordDeletes: [CKRecord.ID : CKError] = [:]
  public var failedRecordSaves: [CKSyncEngine.Event.SentRecordZoneChanges.FailedRecordSave] = []
  init() {}
} }
extension CKSyncEngine.Event.SentRecordZoneChanges { public struct FailedRecordSave: @unchecked Sendable {
  private var _error: CKError?; public var error: CKError { get { _error ?? _missing() } set { _error = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct DidSendChanges: @unchecked Sendable {
  private var _context: CKSyncEngine.SendChangesContext?; public var context: CKSyncEngine.SendChangesContext { get { _context ?? CKSyncEngine.SendChangesContext() } set { _context = newValue } }
  init() {}
} }
extension CKSyncEngine.Event { public struct StateUpdate: @unchecked Sendable {
  private var _stateSerialization: CKSyncEngine.State.Serialization?; public var stateSerialization: CKSyncEngine.State.Serialization { get { _stateSerialization ?? CKSyncEngine.State.Serialization() } set { _stateSerialization = newValue } }
  init() {}
} }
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
extension CKSyncEngine { public struct SendChangesContext: @unchecked Sendable {
  public var reason: CKSyncEngine.SyncReason = .scheduled
  private var _options: CKSyncEngine.SendChangesOptions?; public var options: CKSyncEngine.SendChangesOptions { get { _options ?? CKSyncEngine.SendChangesOptions() } set { _options = newValue } }
  init() {}
} }
extension CKSyncEngine { public enum SyncReason: Sendable {
  case scheduled
  case manual
} }
public enum CKSyncEngineSyncReason: Int, Sendable {
  case scheduled
  case manual
}
extension CKSyncEngine { public struct SendChangesOptions: @unchecked Sendable {
  private var _operationGroup: CKOperationGroup?; public var operationGroup: CKOperationGroup { get { _operationGroup ?? CKOperationGroup() } set { _operationGroup = newValue } }
  public var scope: CKSyncEngine.SendChangesOptions.Scope = .all
  public init(scope: CKSyncEngine.SendChangesOptions.Scope, operationGroup: CKOperationGroup? = nil) { self.scope = scope }
  init() {}
} }
extension CKSyncEngine.SendChangesOptions { public enum Scope: Sendable {
  case all
  case allExcluding([CKRecordZone.ID])
  case recordIDs([CKRecord.ID])
  case zoneIDs([CKRecordZone.ID])
  public func contains(_ a: CKRecord.ID) -> Bool { _idle(); return false }
  public func contains(_ a: CKSyncEngine.PendingRecordZoneChange) -> Bool { _idle(); return false }
} }
extension CKSyncEngine { public struct RecordZoneChangeBatch: @unchecked Sendable {
  public var atomicByZone: Bool = false
  public var recordIDsToDelete: [CKRecord.ID] = []
  public var recordsToSave: [CKRecord] = []
  public init?(pendingChanges: [CKSyncEngine.PendingRecordZoneChange], recordProvider: @escaping (CKRecord.ID) async -> CKRecord?) async {  }
  public init(recordsToSave: [CKRecord], recordIDsToDelete: [CKRecord.ID], atomicByZone: Bool) { self.recordsToSave = recordsToSave; self.recordIDsToDelete = recordIDsToDelete; self.atomicByZone = atomicByZone }
  init() {}
} }
extension CKSyncEngine { public enum PendingRecordZoneChange: Sendable {
  case deleteRecord(CKRecord.ID)
  case saveRecord(CKRecord.ID)
} }
public enum CKSyncEnginePendingRecordZoneChangeType: Int, Sendable {
  case deleteRecord
  case saveRecord
}
extension CKSyncEngine { open class State: NSObject, @unchecked Sendable {
  open var hasPendingUntrackedChanges: Bool = false
  open var pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange] = []
  open var pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange] = []
  open var zoneIDsWithUnfetchedServerChanges: [CKRecordZone.ID] = []
  open func add(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) { _idle() }
  open func remove(pendingDatabaseChanges: [CKSyncEngine.PendingDatabaseChange]) { _idle() }
  open func add(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) { _idle() }
  open func remove(pendingRecordZoneChanges: [CKSyncEngine.PendingRecordZoneChange]) { _idle() }
} }
extension CKSyncEngine { public enum PendingDatabaseChange: Sendable, Equatable {
  case deleteZone(CKRecordZone.ID)
  case saveZone(CKRecordZone)
} }
public enum CKSyncEnginePendingDatabaseChangeType: Int, Sendable {
  case deleteZone
  case saveZone
}
extension CKSyncEngine.State { public struct Serialization: @unchecked Sendable {
  init() {}
} }
extension CKSyncEngine { public struct FetchChangesOptions: @unchecked Sendable {
  private var _operationGroup: CKOperationGroup?; public var operationGroup: CKOperationGroup { get { _operationGroup ?? CKOperationGroup() } set { _operationGroup = newValue } }
  public var prioritizedZoneIDs: [CKRecordZone.ID] = []
  public var scope: CKSyncEngine.FetchChangesOptions.Scope = .all
  public init(scope: CKSyncEngine.FetchChangesOptions.Scope, operationGroup: CKOperationGroup? = nil) { self.scope = scope }
  init() {}
} }
extension CKSyncEngine.FetchChangesOptions { public enum Scope: Sendable {
  case all
  case allExcluding([CKRecordZone.ID])
  case zoneIDs([CKRecordZone.ID])
  public func contains(_ a: CKRecordZone.ID) -> Bool { _idle(); return false }
} }
extension CKSyncEngine { public struct FetchChangesContext: @unchecked Sendable {
  private var _options: CKSyncEngine.FetchChangesOptions?; public var options: CKSyncEngine.FetchChangesOptions { get { _options ?? CKSyncEngine.FetchChangesOptions() } set { _options = newValue } }
  public var reason: CKSyncEngine.SyncReason = .scheduled
  init() {}
} }
open class CKShare: NSObject, @unchecked Sendable {
  private var _owner: CKShare.Participant?; open var owner: CKShare.Participant { get { if let it = _owner { return it }; let it: CKShare.Participant = CKShare.Participant(); _owner = it; return it } set { _owner = newValue } }
  open var currentUserParticipant: CKShare.Participant? = nil
  open var participants: [CKShare.Participant] = []
  open var url: URL? = nil
  open var publicPermission: CKShare.ParticipantPermission = .none
  open var allowsAccessRequests: Bool = false
  open var blockedIdentities: [CKShare.BlockedIdentity] = []
  open var requesters: [CKShare.AccessRequester] = []
  public convenience init(rootRecord: CKRecord) { self.init() }
  public convenience init(rootRecord: CKRecord, shareID: CKRecord.ID) { self.init() }
  public convenience init(recordZoneID: CKRecordZone.ID) { self.init() }
  public convenience init(rootRecord: CKRecord, share: CKRecord.ID) { self.init() }
  open func addParticipant(_ a: CKShare.Participant) { _idle() }
  open func removeParticipant(_ a: CKShare.Participant) { _idle() }
  open func blockRequesters(_ a: [CKShare.AccessRequester]) { _idle() }
  open func denyRequesters(_ a: [CKShare.AccessRequester]) { _idle() }
  open func unblockIdentities(_ a: [CKShare.BlockedIdentity]) { _idle() }
}
extension CKShare { open class Participant: NSObject, @unchecked Sendable {
  open var acceptanceStatus: CKShare.ParticipantAcceptanceStatus = .unknown
  private var _userIdentity: CKUserIdentity?; open var userIdentity: CKUserIdentity { get { if let it = _userIdentity { return it }; let it: CKUserIdentity = CKUserIdentity(); _userIdentity = it; return it } set { _userIdentity = newValue } }
  open var permission: CKShare.ParticipantPermission = .none
  open var role: CKShare.ParticipantRole = .unknown
  open var dateAddedToShare: Date? = nil
  open var isApprovedRequester: Bool = false
  public static func oneTimeURLParticipant() -> Self { _missing("oneTimeURLParticipant") }
} }
extension CKShare { public enum ParticipantAcceptanceStatus: Int, Sendable {
  case unknown
  case pending
  case accepted
  case removed
} }
extension CKShare { public enum ParticipantPermission: Int, Sendable {
  case none
  case readOnly
  case readWrite
  case unknown
} }
extension CKShare { public enum ParticipantRole: Int, Sendable {
  case owner
  case privateUser
  case publicUser
  case unknown
  case administrator
} }
extension CKShare { open class Metadata: NSObject, @unchecked Sendable {
  private var _share: CKShare?; open var share: CKShare { get { if let it = _share { return it }; let it: CKShare = CKShare(); _share = it; return it } set { _share = newValue } }
  open var containerIdentifier: String = ""
  private var _ownerIdentity: CKUserIdentity?; open var ownerIdentity: CKUserIdentity { get { if let it = _ownerIdentity { return it }; let it: CKUserIdentity = CKUserIdentity(); _ownerIdentity = it; return it } set { _ownerIdentity = newValue } }
  open var hierarchicalRootRecordID: CKRecord.ID? = nil
  open var rootRecord: CKRecord? = nil
  private var _rootRecordID: CKRecord.ID?; open var rootRecordID: CKRecord.ID { get { if let it = _rootRecordID { return it }; let it: CKRecord.ID = CKRecord.ID(); _rootRecordID = it; return it } set { _rootRecordID = newValue } }
  open var participantRole: CKShare.ParticipantRole = .unknown
  open var participantPermission: CKShare.ParticipantPermission = .none
  open var participantStatus: CKShare.ParticipantAcceptanceStatus = .unknown
} }
extension CKShare { public enum SystemFieldKey: Sendable {
} }
extension CKShare { open class AccessRequester: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { _contact ?? _missing() } set { _contact = newValue } }
  private var _participantLookupInfo: CKUserIdentity.LookupInfo?; open var participantLookupInfo: CKUserIdentity.LookupInfo { get { if let it = _participantLookupInfo { return it }; let it: CKUserIdentity.LookupInfo = CKUserIdentity.LookupInfo(); _participantLookupInfo = it; return it } set { _participantLookupInfo = newValue } }
  private var _userIdentity: CKUserIdentity?; open var userIdentity: CKUserIdentity { get { if let it = _userIdentity { return it }; let it: CKUserIdentity = CKUserIdentity(); _userIdentity = it; return it } set { _userIdentity = newValue } }
} }
extension CKShare { open class BlockedIdentity: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { _contact ?? _missing() } set { _contact = newValue } }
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
  public static let `any` = CKSharingParticipantAccessOption(rawValue: 1 << 0)
  public static let anyoneWithLink = CKSharingParticipantAccessOption(rawValue: 1 << 1)
  public static let specifiedRecipientsOnly = CKSharingParticipantAccessOption(rawValue: 1 << 2)
}
public struct CKSharingParticipantPermissionOption: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `any` = CKSharingParticipantPermissionOption(rawValue: 1 << 0)
  public static let readOnly = CKSharingParticipantPermissionOption(rawValue: 1 << 1)
  public static let readWrite = CKSharingParticipantPermissionOption(rawValue: 1 << 2)
}
open class CKSystemSharingUIObserver: NSObject, @unchecked Sendable {
  open var systemSharingUIDidSaveShareBlock: ((CKRecord.ID, Result<CKShare, any Error>) -> Void)? = nil
  open var systemSharingUIDidStopSharingBlock: ((CKRecord.ID, Result<Void, any Error>) -> Void)? = nil
  public convenience init(container: CKContainer) { self.init() }
}
open class CKFetchShareMetadataOperation: NSObject, @unchecked Sendable {
  open var shareURLs: [URL]? = nil
  open var shouldFetchRootRecord: Bool = false
  open var perShareMetadataBlock: ((URL, CKShare.Metadata?, (any Error)?) -> Void)? = nil
  open var fetchShareMetadataCompletionBlock: (((any Error)?) -> Void)? = nil
  open var fetchShareMetadataResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var perShareMetadataResultBlock: ((URL, Result<CKShare.Metadata, any Error>) -> Void)? = nil
  public convenience init(shareURLs: [URL]) { self.init(); self.shareURLs = shareURLs }
  public convenience init(share: [URL]) { self.init() }
}
open class CKAcceptSharesOperation: NSObject, @unchecked Sendable {
  open var shareMetadatas: [CKShare.Metadata]? = nil
  open var perShareCompletionBlock: ((CKShare.Metadata, CKShare?, (any Error)?) -> Void)? = nil
  open var acceptSharesCompletionBlock: (((any Error)?) -> Void)? = nil
  open var acceptSharesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var perShareResultBlock: ((CKShare.Metadata, Result<CKShare, any Error>) -> Void)? = nil
  public convenience init(shareMetadatas: [CKShare.Metadata]) { self.init(); self.shareMetadatas = shareMetadatas }
}
open class CKFetchShareParticipantsOperation: NSObject, @unchecked Sendable {
  open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo]? = nil
  open var shareParticipantFetchedBlock: ((CKShare.Participant) -> Void)? = nil
  open var fetchShareParticipantsCompletionBlock: (((any Error)?) -> Void)? = nil
  open var fetchShareParticipantsResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var perShareParticipantResultBlock: ((CKUserIdentity.LookupInfo, Result<CKShare.Participant, any Error>) -> Void)? = nil
  public convenience init(userIdentityLookupInfos: [CKUserIdentity.LookupInfo]) { self.init(); self.userIdentityLookupInfos = userIdentityLookupInfos }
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
  public static func lookupInfos(withEmails: [String]) -> [CKUserIdentity.LookupInfo] { _idle(); return [] }
  public static func lookupInfos(withPhoneNumbers: [String]) -> [CKUserIdentity.LookupInfo] { _idle(); return [] }
  public static func lookupInfos(with: [CKRecord.ID]) -> [CKUserIdentity.LookupInfo] { _idle(); return [] }
} }
extension CKContainer {
  public func accountStatus(completionHandler: @escaping (CKAccountStatus, (any Error)?) -> Void) { _idle(); return completionHandler(.available, _unavailable()) }
  public func requestApplicationPermission(_ a: CKContainer.ApplicationPermissions, completionHandler: @escaping (CKContainer.ApplicationPermissionStatus, (any Error)?) -> Void) { _idle(); return completionHandler(.initialState, _unavailable()) }
  public func status(forApplicationPermission: CKContainer.ApplicationPermissions, completionHandler: @escaping (CKContainer.ApplicationPermissionStatus, (any Error)?) -> Void) { _idle(); return completionHandler(.initialState, _unavailable()) }
  public func discoverAllIdentities(completionHandler: @escaping ([CKUserIdentity]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withEmailAddress: String, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withPhoneNumber: String, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func discoverUserIdentity(withUserRecordID: CKRecord.ID, completionHandler: @escaping (CKUserIdentity?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchShareParticipant(withEmailAddress: String, completionHandler: @escaping (CKShare.Participant?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchShareParticipant(withPhoneNumber: String, completionHandler: @escaping (CKShare.Participant?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchShareParticipant(withUserRecordID: CKRecord.ID, completionHandler: @escaping (CKShare.Participant?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchShareMetadata(with: URL, completionHandler: @escaping (CKShare.Metadata?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func accept(_ a: CKShare.Metadata, completionHandler: @escaping (CKShare?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func accept(_ a: CKShare.Metadata) async throws -> CKShare { throw _unavailable() }
  public func accept(_ a: [CKShare.Metadata]) async throws -> [CKShare.Metadata : Result<CKShare, any Error>] { throw _unavailable() }
  public func accept(_ a: [CKShare.Metadata], completionHandler: @escaping (Result<[CKShare.Metadata : Result<CKShare, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func allUserIdentitiesFromContacts() async throws -> [CKUserIdentity] { throw _unavailable() }
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: @escaping (CKContainer) throws -> R) rethrows -> R { _missing("configuredWith") }
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: @escaping (CKContainer) async throws -> R) async rethrows -> R { _missing("configuredWith") }
  public func discoverUserIdentities(forEmailAddresses: [String], completionHandler: @escaping (Result<[String : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func discoverUserIdentities(forPhoneNumbers: [String], completionHandler: @escaping (Result<[String : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func discoverUserIdentities(forUserRecordIDs: [CKRecord.ID], completionHandler: @escaping (Result<[CKRecord.ID : CKUserIdentity], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func fetchShareMetadatas(for a: [URL], completionHandler: @escaping (Result<[URL : Result<CKShare.Metadata, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func fetchShareParticipants(forEmailAddresses: [String], completionHandler: @escaping (Result<[String : Result<CKShare.Participant, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func fetchShareParticipants(forPhoneNumbers: [String], completionHandler: @escaping (Result<[String : Result<CKShare.Participant, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func fetchShareParticipants(forUserRecordIDs: [CKRecord.ID], completionHandler: @escaping (Result<[CKRecord.ID : Result<CKShare.Participant, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func requestShareAccess(for a: [URL]) async throws -> [URL : Result<Void, any Error>] { throw _unavailable() }
  public func shareMetadata(for a: URL) async throws -> CKShare.Metadata { throw _unavailable() }
  public func shareMetadatas(for a: [URL]) async throws -> [URL : Result<CKShare.Metadata, any Error>] { throw _unavailable() }
  public func shareParticipant(forEmailAddress: String) async throws -> CKShare.Participant { throw _unavailable() }
  public func shareParticipant(forPhoneNumber: String) async throws -> CKShare.Participant { throw _unavailable() }
  public func shareParticipant(forUserRecordID: CKRecord.ID) async throws -> CKShare.Participant { throw _unavailable() }
  public func shareParticipants(for a: [CKUserIdentity.LookupInfo]) async throws -> [CKUserIdentity.LookupInfo : Result<CKShare.Participant, any Error>] { throw _unavailable() }
  public func shareParticipants(forEmailAddresses: [String]) async throws -> [String : Result<CKShare.Participant, any Error>] { throw _unavailable() }
  public func shareParticipants(forPhoneNumbers: [String]) async throws -> [String : Result<CKShare.Participant, any Error>] { throw _unavailable() }
  public func shareParticipants(forUserRecordIDs: [CKRecord.ID]) async throws -> [CKRecord.ID : Result<CKShare.Participant, any Error>] { throw _unavailable() }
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
  public func fetchShareParticipant(withEmailAddress: String) async throws -> CKShare.Participant { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKShare.Participant, any Error>) in fetchShareParticipant(withEmailAddress: withEmailAddress, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func fetchShareParticipant(withPhoneNumber: String) async throws -> CKShare.Participant { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKShare.Participant, any Error>) in fetchShareParticipant(withPhoneNumber: withPhoneNumber, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func fetchShareParticipant(withUserRecordID: CKRecord.ID) async throws -> CKShare.Participant { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKShare.Participant, any Error>) in fetchShareParticipant(withUserRecordID: withUserRecordID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func fetchShareMetadata(with: URL) async throws -> CKShare.Metadata { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CKShare.Metadata, any Error>) in fetchShareMetadata(with: with, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension CKContainer { public enum Application: Sendable {
} }
extension CKContainer.ApplicationPermissions {
}
extension CKDatabase {
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: @escaping (CKDatabase) async throws -> R) async rethrows -> R { _missing("configuredWith") }
  @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: @escaping (CKDatabase) throws -> R) rethrows -> R { _missing("configuredWith") }
  public func perform(_ a: CKQuery, inZoneWith: CKRecordZone.ID? = nil, completionHandler: @escaping ([CKRecord]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func records(matching: CKQuery, inZoneWith: CKRecordZone.ID? = nil) async throws -> [CKRecord] { throw _unavailable() }
  public func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID], savePolicy: CKModifyRecordsOperation.RecordSavePolicy, atomically: Bool, completionHandler: @escaping (Result<(saveResults: [CKRecord.ID : Result<CKRecord, any Error>], deleteResults: [CKRecord.ID : Result<Void, any Error>]), any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func save(_ a: CKRecord, completionHandler: @escaping (CKRecord?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func recordZones(for a: [CKRecordZone.ID]) async throws -> [CKRecordZone.ID : Result<CKRecordZone, any Error>] { throw _unavailable() }
  public func fetch(withRecordZoneIDs: [CKRecordZone.ID], completionHandler: @escaping (Result<[CKRecordZone.ID : Result<CKRecordZone, any Error>], any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID]) async throws -> (saveResults: [CKRecordZone.ID : Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID : Result<Void, any Error>]) { throw _unavailable() }
  public func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID], completionHandler: @escaping (Result<(saveResults: [CKRecordZone.ID : Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID : Result<Void, any Error>]), any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func save(_ a: CKRecordZone, completionHandler: @escaping (CKRecordZone?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func save(_ a: CKSubscription, completionHandler: @escaping (CKSubscription?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func fetchDatabaseChanges(since: CKServerChangeToken? = nil, resultsLimit: Int? = nil, completionHandler: @escaping (Result<(modifications: [CKDatabase.DatabaseChange.Modification], deletions: [CKDatabase.DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void) { _idle(); return completionHandler(.failure(_unavailable())) }
  public func perform(_ a: CKQuery, inZoneWith: CKRecordZone.ID? = nil) async throws -> [CKRecord] { throw _unavailable() }
}
extension CKOperationGroup { public enum TransferSize: Int, Sendable {
  case kilobytes
  case megabytes
  case gigabytes
  case tensOfMegabytes
  case tensOfGigabytes
  case hundredsOfMegabytes
  case hundredsOfGigabytes
  case unknown
} }
open class CKFetchWebAuthTokenOperation: NSObject, @unchecked Sendable {
  open var apiToken: String? = nil
  open var fetchWebAuthTokenCompletionBlock: ((String?, (any Error)?) -> Void)? = nil
  open var fetchWebAuthTokenResultBlock: ((Result<String, any Error>) -> Void)? = nil
  public convenience init(apiToken: String) { self.init(); self.apiToken = apiToken }
  public convenience init(APIToken: String) { self.init() }
}
extension CKError {
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var resultsTruncated: CKError.Code { .resultsTruncated }
}
open class CKDiscoverAllUserIdentitiesOperation: NSObject, @unchecked Sendable {
  open var userIdentityDiscoveredBlock: ((CKUserIdentity) -> Void)? = nil
  open var discoverAllUserIdentitiesCompletionBlock: (((any Error)?) -> Void)? = nil
  open var discoverAllUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
}
open class CKDiscoverUserIdentitiesOperation: NSObject, @unchecked Sendable {
  open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo] = []
  open var userIdentityDiscoveredBlock: ((CKUserIdentity, CKUserIdentity.LookupInfo) -> Void)? = nil
  open var discoverUserIdentitiesCompletionBlock: (((any Error)?) -> Void)? = nil
  open var discoverUserIdentitiesResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  public convenience init(userIdentityLookupInfos: [CKUserIdentity.LookupInfo]) { self.init(); self.userIdentityLookupInfos = userIdentityLookupInfos }
}
open class CKFetchRecordChangesOperation: NSObject, @unchecked Sendable {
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
open class CKShareRequestAccessOperation: NSObject, @unchecked Sendable {
  open var perShareAccessRequestResultBlock: ((URL, Result<Void, any Error>) -> Void)? = nil
  open var shareAccessRequestResultBlock: ((Result<Void, any Error>) -> Void)? = nil
  open var shareURLs: [URL]? = nil
  public convenience init(shareURLs: [URL]) { self.init(); self.shareURLs = shareURLs }
}
public let CKOwnerDefaultName: String = "CKOwnerDefaultName"
public let CKRecordParentKey: String = "CKRecordParentKey"
public let CKRecordShareKey: String = "CKRecordShareKey"
public let CKRecordTypeShare: String = "CKRecordTypeShare"
public let CKRecordTypeUserRecord: String = "CKRecordTypeUserRecord"
public let CKRecordZoneDefaultName: String = "CKRecordZoneDefaultName"
public let CKShareThumbnailImageDataKey: String = "CKShareThumbnailImageDataKey"
public let CKShareTitleKey: String = "CKShareTitleKey"
public let CKShareTypeKey: String = "CKShareTypeKey"
