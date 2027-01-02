import Foundation

/// Several zones at once. Without IDs, all of them.
open class CKFetchRecordZonesOperation: CKDatabaseOperation, @unchecked Sendable {
    public var recordZoneIDs: [CKRecordZone.ID]?
    public var perRecordZoneResultBlock: ((CKRecordZone.ID, Result<CKRecordZone, any Error>) -> Void)?
    public var fetchRecordZonesResultBlock: ((Result<Void, any Error>) -> Void)?, fetchRecordZonesCompletionBlock: (([CKRecordZone.ID: CKRecordZone]?, (any Error)?) -> Void)?
    private var isForAll = false
    public override init() { super.init() }
    public convenience init(recordZoneIDs: [CKRecordZone.ID]) { self.init(); self.recordZoneIDs = recordZoneIDs }
    open class func fetchAllRecordZonesOperation() -> Self {
        let all = CKFetchRecordZonesOperation(); all.isForAll = true
        return unsafeDowncast(all, to: Self.self)
    }
    override func finish(with error: CKError?) {
        do {
            if let error { throw error }
            let results = try isForAll ? store.zones().map { ($0.zoneID, .success($0)) } : store.zones(recordZoneIDs ?? [])
            var found: [CKRecordZone.ID: CKRecordZone] = [:], errors: [CKRecordZone.ID: any Error] = [:]
            for (id, result) in results {
                switch result { case .success(let zone): found[id] = zone; case .failure(let error): errors[id] = error }
                perRecordZoneResultBlock?(id, result)
            }
            let error = partial(errors)
            fetchRecordZonesResultBlock?(error.map { .failure($0) } ?? .success(())); fetchRecordZonesCompletionBlock?(found, error)
        } catch { fetchRecordZonesResultBlock?(.failure(error)); fetchRecordZonesCompletionBlock?(nil, error) }
    }
}
extension CKFetchRecordsOperation {
    public class func fetchCurrentUserRecordOperation() -> Self { unsafeDowncast(CKFetchRecordsOperation(recordIDs: [Store.user]), to: Self.self) }
}
extension Store {
    func zones(_ ids: [CKRecordZone.ID]) throws -> [(CKRecordZone.ID, Result<CKRecordZone, any Error>)] {
        let all = try zones()
        return ids.map { id in (id, all.first { $0.zoneID.zoneName == id.zoneName }.map { .success($0) } ?? .failure(Store.missing(id))) }
    }
}

extension CKDatabase {
    private func answer<T>(_ handler: @escaping @Sendable (Result<T, any Error>) -> Void, _ work: @escaping @Sendable () async throws -> T) {
        Task { do { handler(.success(try await work())) } catch { handler(.failure(error)) } }
    }
    public func recordZones(for ids: [CKRecordZone.ID]) async throws -> [CKRecordZone.ID: Result<CKRecordZone, any Error>] { Dictionary(try store.zones(ids)) { $1 } }
    @preconcurrency public func fetch(withRecordZoneIDs ids: [CKRecordZone.ID], completionHandler: @escaping @Sendable (Result<[CKRecordZone.ID: Result<CKRecordZone, any Error>], any Error>) -> Void) {
        answer(completionHandler) { try await self.recordZones(for: ids) }
    }
    public func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID]) async throws
        -> (saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID: Result<Void, any Error>]) {
        try store.modifyZones(save: saving, delete: deleting)
        return (Dictionary(saving.map { ($0.zoneID, .success($0)) }) { $1 }, Dictionary(deleting.map { ($0, .success(())) }) { $1 })
    }
    @preconcurrency public func modifyRecordZones(saving: [CKRecordZone], deleting: [CKRecordZone.ID], completionHandler: @escaping @Sendable
        (Result<(saveResults: [CKRecordZone.ID: Result<CKRecordZone, any Error>], deleteResults: [CKRecordZone.ID: Result<Void, any Error>]), any Error>) -> Void) {
        answer(completionHandler) { try await self.modifyRecordZones(saving: saving, deleting: deleting) }
    }
    public func modifySubscriptions(saving: [CKSubscription], deleting: [CKSubscription.ID]) async throws
        -> (saveResults: [CKSubscription.ID: Result<CKSubscription, any Error>], deleteResults: [CKSubscription.ID: Result<Void, any Error>]) {
        try store.modifySubscriptions(save: saving, delete: deleting)
        return (Dictionary(saving.map { ($0.subscriptionID, .success($0)) }) { $1 }, Dictionary(deleting.map { ($0, .success(())) }) { $1 })
    }
    @preconcurrency public func modifySubscriptions(saving: [CKSubscription], deleting: [CKSubscription.ID], completionHandler: @escaping @Sendable
        (Result<(saveResults: [CKSubscription.ID: Result<CKSubscription, any Error>], deleteResults: [CKSubscription.ID: Result<Void, any Error>]), any Error>) -> Void) {
        answer(completionHandler) { try await self.modifySubscriptions(saving: saving, deleting: deleting) }
    }
    public func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID], savePolicy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged, atomically: Bool = true,
        completionHandler: @escaping @Sendable (Result<(saveResults: [CKRecord.ID: Result<CKRecord, any Error>], deleteResults: [CKRecord.ID: Result<Void, any Error>]), any Error>) -> Void) {
        answer(completionHandler) { try await self.modifyRecords(saving: saving, deleting: deleting, savePolicy: savePolicy, atomically: atomically) }
    }
    @preconcurrency public func fetchDatabaseChanges(since token: CKServerChangeToken? = nil, resultsLimit: Int? = nil, completionHandler: @escaping @Sendable
        (Result<(modifications: [CKDatabase.DatabaseChange.Modification], deletions: [CKDatabase.DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool), any Error>) -> Void) {
        answer(completionHandler) { try await self.databaseChanges(since: token, resultsLimit: resultsLimit) }
    }
    public func perform(_ query: CKQuery, inZoneWith zoneID: CKRecordZone.ID? = nil) async throws -> [CKRecord] { try store.query(query, zone: zoneID, keys: nil, from: 0, limit: 0).records }
    public func records(matching query: CKQuery, inZoneWith zoneID: CKRecordZone.ID? = nil) async throws -> [CKRecord] { try await perform(query, inZoneWith: zoneID) }

    /// There is no network, so the settings change nothing.
    @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: (CKDatabase) async throws -> R) async rethrows -> R { try await body(self) }
    @discardableResult public func configuredWith<R>(configuration: CKOperation.Configuration? = nil, group: CKOperationGroup? = nil, body: (CKDatabase) throws -> R) rethrows -> R { try body(self) }
}
