import Foundation

public class CKOperationGroup: NSObject, @unchecked Sendable {
    public var name: String?, quantity = 0, defaultConfiguration = CKOperation.Configuration()
    public let operationGroupID = UUID().uuidString
}
open class CKOperation: Operation, @unchecked Sendable {
    public typealias ID = String
    public class Configuration: NSObject, @unchecked Sendable {
        public var container: CKContainer?, qualityOfService = QualityOfService.default, allowsCellularAccess = true, isLongLived = false
        public var timeoutIntervalForRequest: TimeInterval = 60, timeoutIntervalForResource: TimeInterval = 604800
        public override init() { super.init() }
    }
    public var configuration: Configuration! = Configuration(), group: CKOperationGroup?
    public let operationID: ID = UUID().uuidString
    public var longLivedOperationWasPersistedBlock: (() -> Void)?

    /// The work is short, so an operation can be cancelled only before it starts.
    open override func main() { finish(with: isCancelled ? CKError(.operationCancelled, "Operation was cancelled") : nil) }
    // An operation that is cancelled before its start still tells its blocks.
    open override func start() { if isCancelled { main() }; super.start() }
    func finish(with error: CKError?) {}
}
open class CKDatabaseOperation: CKOperation, @unchecked Sendable {
    public var database: CKDatabase?
    var store: Store { (database ?? configuration.container?.privateCloudDatabase ?? CKContainer.default().privateCloudDatabase).store }
}

/// One error for all the parts that failed.
func partial<K: Hashable>(_ errors: [K: any Error]) -> CKError? {
    errors.isEmpty ? nil : CKError(.partialFailure, "Failed to modify some records", [CKPartialErrorsByItemIDKey: Dictionary(uniqueKeysWithValues: errors.map { (AnyHashable($0.key), $0.value) })])
}

open class CKFetchRecordsOperation: CKDatabaseOperation, @unchecked Sendable {
    public var recordIDs: [CKRecord.ID]?, desiredKeys: [CKRecord.FieldKey]?
    public var perRecordProgressBlock: ((CKRecord.ID, Double) -> Void)?, perRecordResultBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?
    public var perRecordCompletionBlock: ((CKRecord?, CKRecord.ID?, (any Error)?) -> Void)?
    public var fetchRecordsResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordsCompletionBlock: (([CKRecord.ID: CKRecord]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordIDs: [CKRecord.ID]) { self.init(); self.recordIDs = recordIDs }

    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            var found: [CKRecord.ID: CKRecord] = [:], errors: [CKRecord.ID: any Error] = [:]
            for (id, result) in try store.fetch(recordIDs ?? [], keys: desiredKeys) {
                switch result {
                case .success(let record): found[id] = record; perRecordProgressBlock?(id, 1)
                case .failure(let error): errors[id] = error
                }
                perRecordResultBlock?(id, result); perRecordCompletionBlock?(result.value, id, result.error)
            }
            let error = partial(errors)
            fetchRecordsResultBlock?(error.map { .failure($0) } ?? .success(())); fetchRecordsCompletionBlock?(found, error)
        } catch { fetchRecordsResultBlock?(.failure(error)); fetchRecordsCompletionBlock?(nil, error) }
    }
}

open class CKModifyRecordsOperation: CKDatabaseOperation, @unchecked Sendable {
    public enum RecordSavePolicy: Int, Sendable { case ifServerRecordUnchanged, changedKeys, allKeys }
    public var recordsToSave: [CKRecord]?, recordIDsToDelete: [CKRecord.ID]?, savePolicy = RecordSavePolicy.ifServerRecordUnchanged, isAtomic = true, clientChangeTokenData: Data?
    public var perRecordProgressBlock: ((CKRecord, Double) -> Void)?, perRecordCompletionBlock: ((CKRecord, (any Error)?) -> Void)?
    public var perRecordSaveBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, perRecordDeleteBlock: ((CKRecord.ID, Result<Void, any Error>) -> Void)?
    public var modifyRecordsResultBlock: ((Result<Void, any Error>) -> Void)?, modifyRecordsCompletionBlock: (([CKRecord]?, [CKRecord.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordsToSave: [CKRecord]? = nil, recordIDsToDelete: [CKRecord.ID]? = nil) {
        self.init(); self.recordsToSave = recordsToSave; self.recordIDsToDelete = recordIDsToDelete
    }

    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            let records = recordsToSave ?? []
            if records.count + (recordIDsToDelete?.count ?? 0) > 400 { throw CKError(.limitExceeded, "Your request contains more than the maximum number of items in a single request (400)") }
            let done = try store.modify(save: records, delete: recordIDsToDelete ?? [], policy: savePolicy, atomic: isAtomic)
            var errors: [CKRecord.ID: any Error] = [:]
            for (record, (id, result)) in zip(records, done.saved) {
                if case .failure(let error) = result { errors[id] = error } else { perRecordProgressBlock?(record, 1) }
                perRecordSaveBlock?(id, result); perRecordCompletionBlock?(record, result.error)
            }
            for (id, result) in done.deleted { errors[id] = result.error ?? errors[id]; perRecordDeleteBlock?(id, result) }
            let error = partial(errors)
            modifyRecordsResultBlock?(error.map { .failure($0) } ?? .success(()))
            modifyRecordsCompletionBlock?(done.saved.compactMap(\.1.value), done.deleted.filter { $0.1.error == nil }.map(\.0), error)
        } catch { modifyRecordsResultBlock?(.failure(error)); modifyRecordsCompletionBlock?(nil, nil, error) }
    }
}

public class CKQueryCursor: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let query: CKQuery, zone: CKRecordZone.ID?, start: Int
    init(_ query: CKQuery, _ zone: CKRecordZone.ID?, _ start: Int) { self.query = query; self.zone = zone; self.start = start }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(query, forKey: "query"); coder.encode(zone, forKey: "zone"); coder.encode(start, forKey: "start") }
    public required init?(coder: NSCoder) {
        guard let query = coder.decodeObject(of: CKQuery.self, forKey: "query") else { return nil }
        self.query = query; zone = coder.decodeObject(of: CKRecordZone.ID.self, forKey: "zone"); start = coder.decodeInteger(forKey: "start")
    }
}
open class CKQueryOperation: CKDatabaseOperation, @unchecked Sendable {
    public typealias Cursor = CKQueryCursor
    public static let maximumResults = 0
    public var query: CKQuery?, cursor: Cursor?, zoneID: CKRecordZone.ID?, resultsLimit = CKQueryOperation.maximumResults, desiredKeys: [CKRecord.FieldKey]?
    public var recordMatchedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, queryResultBlock: ((Result<Cursor?, any Error>) -> Void)?
    public var recordFetchedBlock: ((CKRecord) -> Void)?, queryCompletionBlock: ((Cursor?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(query: CKQuery) { self.init(); self.query = query }
    public convenience init(cursor: Cursor) { self.init(); self.cursor = cursor }

    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            guard let start = cursor ?? query.map({ Cursor($0, zoneID, 0) }) else { throw CKError(.invalidArguments, "The operation has no query") }
            let page = try CKDatabase(store).matches(start, desiredKeys, resultsLimit)
            for (id, result) in page.matchResults { recordMatchedBlock?(id, result); if let record = result.value { recordFetchedBlock?(record) } }
            queryResultBlock?(.success(page.queryCursor)); queryCompletionBlock?(page.queryCursor, nil)
        } catch { queryResultBlock?(.failure(error)); queryCompletionBlock?(nil, error) }
    }
}

open class CKFetchRecordZoneChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    public class ZoneConfiguration: NSObject, @unchecked Sendable {
        public var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, desiredKeys: [CKRecord.FieldKey]?
        public override init() { super.init() }
        public convenience init(previousServerChangeToken: CKServerChangeToken? = nil, resultsLimit: Int? = nil, desiredKeys: [CKRecord.FieldKey]? = nil) {
            self.init(); self.previousServerChangeToken = previousServerChangeToken; self.resultsLimit = resultsLimit ?? 0; self.desiredKeys = desiredKeys
        }
    }
    public var recordZoneIDs: [CKRecordZone.ID]?, configurationsByRecordZoneID: [CKRecordZone.ID: ZoneConfiguration]?, fetchAllChanges = true
    public var recordWasChangedBlock: ((CKRecord.ID, Result<CKRecord, any Error>) -> Void)?, recordChangedBlock: ((CKRecord) -> Void)?
    public var recordWithIDWasDeletedBlock: ((CKRecord.ID, CKRecord.RecordType) -> Void)?
    public var recordZoneChangeTokensUpdatedBlock: ((CKRecordZone.ID, CKServerChangeToken?, Data?) -> Void)?
    public var recordZoneFetchResultBlock: ((CKRecordZone.ID, Result<(serverChangeToken: CKServerChangeToken, clientChangeTokenData: Data?, moreComing: Bool), any Error>) -> Void)?
    public var recordZoneFetchCompletionBlock: ((CKRecordZone.ID, CKServerChangeToken?, Data?, Bool, (any Error)?) -> Void)?
    public var fetchRecordZoneChangesResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordZoneChangesCompletionBlock: (((any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZoneIDs: [CKRecordZone.ID]? = nil, configurationsByRecordZoneID: [CKRecordZone.ID: ZoneConfiguration]? = nil) {
        self.init(); self.recordZoneIDs = recordZoneIDs; self.configurationsByRecordZoneID = configurationsByRecordZoneID
    }

    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            var errors: [CKRecordZone.ID: any Error] = [:]
            for zone in recordZoneIDs ?? [] {
                let settings = configurationsByRecordZoneID?[zone]
                do {
                    var token = settings?.previousServerChangeToken, more = true
                    while more {
                        let new = try store.changes(in: zone, since: token, keys: settings?.desiredKeys, limit: settings?.resultsLimit ?? 0)
                        for record in new.changed { recordWasChangedBlock?(record.recordID, .success(record)); recordChangedBlock?(record) }
                        for (id, type) in new.deleted { recordWithIDWasDeletedBlock?(id, type) }
                        token = new.token; more = new.more && fetchAllChanges
                        if more { recordZoneChangeTokensUpdatedBlock?(zone, token, nil); continue }
                        recordZoneFetchResultBlock?(zone, .success((new.token, nil, new.more))); recordZoneFetchCompletionBlock?(zone, token, nil, new.more, nil)
                    }
                } catch {
                    errors[zone] = error
                    recordZoneFetchResultBlock?(zone, .failure(error)); recordZoneFetchCompletionBlock?(zone, nil, nil, false, error)
                }
            }
            // Without an account no zone can be read, and the whole operation says why.
            let error: (any Error)? = errors.values.first { ($0 as? CKError)?.code == .notAuthenticated } ?? partial(errors)
            fetchRecordZoneChangesResultBlock?(error.map { .failure($0) } ?? .success(())); fetchRecordZoneChangesCompletionBlock?(error)
        } catch { fetchRecordZoneChangesResultBlock?(.failure(error)); fetchRecordZoneChangesCompletionBlock?(error) }
    }
}

open class CKFetchDatabaseChangesOperation: CKDatabaseOperation, @unchecked Sendable {
    public var previousServerChangeToken: CKServerChangeToken?, resultsLimit = 0, fetchAllChanges = true
    public var recordZoneWithIDChangedBlock: ((CKRecordZone.ID) -> Void)?, recordZoneWithIDWasDeletedBlock: ((CKRecordZone.ID) -> Void)?
    public var recordZoneWithIDWasPurgedBlock: ((CKRecordZone.ID) -> Void)?, changeTokenUpdatedBlock: ((CKServerChangeToken) -> Void)?
    public var fetchDatabaseChangesResultBlock: ((Result<(serverChangeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void)?
    public var fetchDatabaseChangesCompletionBlock: ((CKServerChangeToken?, Bool, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(previousServerChangeToken: CKServerChangeToken?) { self.init(); self.previousServerChangeToken = previousServerChangeToken }

    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            let new = try store.zoneChanges(since: previousServerChangeToken)
            new.changed.forEach { recordZoneWithIDChangedBlock?($0) }; new.deleted.forEach { recordZoneWithIDWasDeletedBlock?($0) }
            changeTokenUpdatedBlock?(new.token)
            fetchDatabaseChangesResultBlock?(.success((new.token, false))); fetchDatabaseChangesCompletionBlock?(new.token, false, nil)
        } catch { fetchDatabaseChangesResultBlock?(.failure(error)); fetchDatabaseChangesCompletionBlock?(nil, false, error) }
    }
}

open class CKModifyRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    public var recordZonesToSave: [CKRecordZone]?, recordZoneIDsToDelete: [CKRecordZone.ID]?
    public var perRecordZoneSaveBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?, perRecordZoneDeleteBlock: ((CKRecordZone.ID, Result<Void, any Error>) -> Void)?
    public var modifyRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?, modifyRecordZonesCompletionBlock: (([CKRecordZone]?, [CKRecordZone.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(recordZonesToSave: [CKRecordZone]? = nil, recordZoneIDsToDelete: [CKRecordZone.ID]? = nil) {
        self.init(); self.recordZonesToSave = recordZonesToSave; self.recordZoneIDsToDelete = recordZoneIDsToDelete
    }
    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            try store.modifyZones(save: recordZonesToSave ?? [], delete: recordZoneIDsToDelete ?? [])
            recordZonesToSave?.forEach { perRecordZoneSaveBlock?($0.zoneID, .success($0)) }; recordZoneIDsToDelete?.forEach { perRecordZoneDeleteBlock?($0, .success(())) }
            modifyRecordZonesResultBlock?(.success(())); modifyRecordZonesCompletionBlock?(recordZonesToSave ?? [], recordZoneIDsToDelete ?? [], nil)
        } catch { modifyRecordZonesResultBlock?(.failure(error)); modifyRecordZonesCompletionBlock?(nil, nil, error) }
    }
}

open class CKModifySubscriptionsOperation: CKDatabaseOperation, @unchecked Sendable {
    public var subscriptionsToSave: [CKSubscription]?, subscriptionIDsToDelete: [CKSubscription.ID]?
    public var perSubscriptionSaveBlock: ((CKSubscription.ID, Result<CKSubscription, any Error>) -> Void)?, perSubscriptionDeleteBlock: ((CKSubscription.ID, Result<Void, any Error>) -> Void)?
    public var modifySubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)?, modifySubscriptionsCompletionBlock: (([CKSubscription]?, [CKSubscription.ID]?, (any Error)?) -> Void)?
    public override init() { super.init() }
    public convenience init(subscriptionsToSave: [CKSubscription]? = nil, subscriptionIDsToDelete: [CKSubscription.ID]? = nil) {
        self.init(); self.subscriptionsToSave = subscriptionsToSave; self.subscriptionIDsToDelete = subscriptionIDsToDelete
    }
    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            try store.modifySubscriptions(save: subscriptionsToSave ?? [], delete: subscriptionIDsToDelete ?? [])
            subscriptionsToSave?.forEach { perSubscriptionSaveBlock?($0.subscriptionID, .success($0)) }; subscriptionIDsToDelete?.forEach { perSubscriptionDeleteBlock?($0, .success(())) }
            modifySubscriptionsResultBlock?(.success(())); modifySubscriptionsCompletionBlock?(subscriptionsToSave ?? [], subscriptionIDsToDelete ?? [], nil)
        } catch { modifySubscriptionsResultBlock?(.failure(error)); modifySubscriptionsCompletionBlock?(nil, nil, error) }
    }
}
open class CKFetchSubscriptionsOperation: CKDatabaseOperation, @unchecked Sendable {
    public var subscriptionIDs: [CKSubscription.ID]?
    public var perSubscriptionResultBlock: ((CKSubscription.ID, Result<CKSubscription, any Error>) -> Void)?
    public var fetchSubscriptionsResultBlock: ((Result<Void, any Error>) -> Void)?, fetchSubscriptionCompletionBlock: (([CKSubscription.ID: CKSubscription]?, (any Error)?) -> Void)?
    private var isForAll = false
    public override init() { super.init() }
    public convenience init(subscriptionIDs: [CKSubscription.ID]) { self.init(); self.subscriptionIDs = subscriptionIDs }
    open class func fetchAllSubscriptionsOperation() -> Self {
        let all = CKFetchSubscriptionsOperation(); all.isForAll = true
        return unsafeDowncast(all, to: Self.self)
    }
    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            let kept = Dictionary(try store.subscriptions().map { ($0.subscriptionID, $0) }) { a, _ in a }
            var found: [CKSubscription.ID: CKSubscription] = [:], errors: [CKSubscription.ID: any Error] = [:]
            for id in isForAll ? kept.keys.sorted() : subscriptionIDs ?? [] {
                if let it = kept[id] { found[id] = it; perSubscriptionResultBlock?(id, .success(it)) }
                else { let e = CKError(.unknownItem, "Subscription not found: \(id)"); errors[id] = e; perSubscriptionResultBlock?(id, .failure(e)) }
            }
            let error = partial(errors)
            fetchSubscriptionsResultBlock?(error.map { .failure($0) } ?? .success(())); fetchSubscriptionCompletionBlock?(found, error)
        } catch { fetchSubscriptionsResultBlock?(.failure(error)); fetchSubscriptionCompletionBlock?(nil, error) }
    }
}
