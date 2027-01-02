import Foundation
import FoundationAdditions

extension Notification.Name { public static let CKAccountChanged = Notification.Name("CKAccountChangedNotification") }

public enum CKAccountStatus: Int, Sendable { case couldNotDetermine, available, restricted, noAccount, temporarilyUnavailable }

public class CKServerChangeToken: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    let change: Int
    init(_ change: Int) { self.change = change }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(change, forKey: "change") }
    public required init?(coder: NSCoder) { change = coder.decodeInteger(forKey: "change") }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CKServerChangeToken)?.change == change }
    public override var hash: Int { change }
}

public class CKQuery: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let recordType: CKRecord.RecordType, predicate: NSPredicate
    public var sortDescriptors: [NSSortDescriptor]?
    public init(recordType: CKRecord.RecordType, predicate: NSPredicate) { self.recordType = recordType; self.predicate = predicate }
    public func copy(with zone: NSZone? = nil) -> Any { let new = CKQuery(recordType: recordType, predicate: predicate); new.sortDescriptors = sortDescriptors; return new }
    public static var supportsSecureCoding: Bool { true }
    /// The predicate is kept as its text. One with values that a text can't hold, such as a record, is not found again.
    public func encode(with coder: NSCoder) {
        coder.encode(recordType as NSString, forKey: "recordType"); coder.encode(predicate._format as NSString, forKey: "predicate")
        coder.encode((sortDescriptors ?? []).map { order in
            let at = (order as? CKLocationSortDescriptor)?.relativeLocation.coordinate
            return (order.ascending ? "+" : "-") + (order.key ?? "") + (at.map { "\t\($0.latitude)\t\($0.longitude)" } ?? "")
        }.joined(separator: "\n") as NSString, forKey: "order")
    }
    public required init?(coder: NSCoder) {
        guard let type = coder.decodeObject(of: NSString.self, forKey: "recordType"), let text = coder.decodeObject(of: NSString.self, forKey: "predicate") else { return nil }
        recordType = type as String; predicate = NSPredicate(format: text as String, argumentArray: nil)
        let order = (coder.decodeObject(of: NSString.self, forKey: "order") as String? ?? "").split(separator: "\n")
        if !order.isEmpty { sortDescriptors = order.map { one in
            let parts = one.dropFirst().split(separator: "\t").map(String.init)
            if parts.count == 3, let x = Double(parts[1]), let y = Double(parts[2]) { return CKLocationSortDescriptor(key: parts[0], relativeLocation: CLLocation(latitude: x, longitude: y)) }
            return NSSortDescriptor(key: parts.first ?? "", ascending: one.first == "+")
        } }
    }
}

public class CKContainer: NSObject, @unchecked Sendable {
    public struct ApplicationPermissions: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let userDiscoverability = ApplicationPermissions(rawValue: 1)
    }
    public enum ApplicationPermissionStatus: Int, Sendable { case initialState, couldNotComplete, denied, granted }

    public let containerIdentifier: String?
    public let publicCloudDatabase: CKDatabase, privateCloudDatabase: CKDatabase, sharedCloudDatabase: CKDatabase
    nonisolated(unsafe) private static var stores: [String: [CKDatabase.Scope: Store]] = [:]
    private static let lock = NSLock()

    public required init(identifier containerIdentifier: String) {
        self.containerIdentifier = containerIdentifier
        let name = containerIdentifier.replacingOccurrences(of: "/", with: "_")
        let stores = Self.lock.withLock {
            if let stores = Self.stores[name] { return stores }
            let new = Dictionary(uniqueKeysWithValues: [CKDatabase.Scope.public, .private, .shared].map { ($0, Store(container: name, scope: $0)) })
            Self.stores[name] = new
            return new
        }
        publicCloudDatabase = CKDatabase(stores[.public]!); privateCloudDatabase = CKDatabase(stores[.private]!); sharedCloudDatabase = CKDatabase(stores[.shared]!)
    }
    /// The first container in the app's entitlements, which simbuild puts into the app.
    static func main(of app: Bundle) -> String {
        let entitlements = NSDictionary(contentsOf: app.bundleURL.appendingPathComponent("archived-expanded-entitlements.xcent"))
        return (entitlements?["com.apple.developer.icloud-container-identifiers"] as? [String])?.first ?? "iCloud." + (app.bundleIdentifier ?? "app")
    }
    private static let shared = CKContainer(identifier: main(of: .main))
    public class func `default`() -> CKContainer { shared }
    public func database(with scope: CKDatabase.Scope) -> CKDatabase {
        switch scope {
        case .public: publicCloudDatabase
        case .private: privateCloudDatabase
        case .shared: sharedCloudDatabase
        }
    }
    public func add(_ operation: CKOperation) { CKDatabase.queue.addOperation(operation) }

    private var status: CKAccountStatus { Store.setting == nil ? .noAccount : .available }
    public func accountStatus() async throws -> CKAccountStatus { status }
    @preconcurrency public func accountStatus(completionHandler: @escaping @Sendable (CKAccountStatus, (any Error)?) -> Void) { answer { completionHandler(self.status, nil) } }
    private func user() throws -> CKRecord.ID {
        if status != .available { throw CKError(.notAuthenticated, "No iCloud account is configured") }
        return Store.user
    }
    public func userRecordID() async throws -> CKRecord.ID { try user() }
    @preconcurrency public func fetchUserRecordID(completionHandler: @escaping @Sendable (CKRecord.ID?, (any Error)?) -> Void) {
        answer { let result = Result { try self.user() }; completionHandler(result.value, result.error) }
    }
    public func applicationPermissionStatus(for permission: ApplicationPermissions) async throws -> ApplicationPermissionStatus { .denied }
    public func requestApplicationPermission(_ permission: ApplicationPermissions) async throws -> ApplicationPermissionStatus { .denied }
    @preconcurrency public func requestApplicationPermission(_ permission: ApplicationPermissions, completionHandler: @escaping @Sendable (ApplicationPermissionStatus, (any Error)?) -> Void) {
        answer { completionHandler(.denied, nil) }
    }
}

/// Handlers run on a queue in the background, as CloudKit's do.
func answer(_ work: @escaping @Sendable () -> Void) { CKDatabase.callbacks.async(execute: work) }

extension Result {
    var value: Success? { try? get() }
    var error: Failure? { if case .failure(let error) = self { error } else { nil } }
}

public class CKDatabase: NSObject, @unchecked Sendable {
    public enum Scope: Int, Sendable { case `public` = 1, `private`, shared }
    static let queue: OperationQueue = { let queue = OperationQueue(); queue.name = "CloudKit"; return queue }()
    static let callbacks = DispatchQueue(label: "CloudKit.callbacks")

    let store: Store
    public var databaseScope: Scope { store.scope }
    init(_ store: Store) { self.store = store }
    public func add(_ operation: CKDatabaseOperation) { operation.database = self; Self.queue.addOperation(operation) }

    private func reply<T>(_ handler: @escaping @Sendable (T?, (any Error)?) -> Void, _ work: @escaping @Sendable () throws -> T) {
        answer { let result = Result { try work() }; handler(result.value, result.error) }
    }

    // MARK: Records
    private func one(_ id: CKRecord.ID) throws -> CKRecord { try store.fetch([id], keys: nil)[0].1.get() }
    private func put(_ record: CKRecord) throws -> CKRecord { try store.modify(save: [record], delete: [], policy: .ifServerRecordUnchanged, atomic: true).saved[0].1.get() }
    private func drop(_ id: CKRecord.ID) throws -> CKRecord.ID { try store.modify(save: [], delete: [id], policy: .ifServerRecordUnchanged, atomic: true).deleted[0].1.get(); return id }

    public func record(for recordID: CKRecord.ID) async throws -> CKRecord { try one(recordID) }
    @preconcurrency public func fetch(withRecordID recordID: CKRecord.ID, completionHandler: @escaping @Sendable (CKRecord?, (any Error)?) -> Void) { reply(completionHandler) { try self.one(recordID) } }
    @discardableResult public func save(_ record: CKRecord) async throws -> CKRecord { try put(record) }
    @preconcurrency public func save(_ record: CKRecord, completionHandler: @escaping @Sendable (CKRecord?, (any Error)?) -> Void) { reply(completionHandler) { try self.put(record) } }
    @discardableResult public func deleteRecord(withID recordID: CKRecord.ID) async throws -> CKRecord.ID { try drop(recordID) }
    @preconcurrency public func delete(withRecordID recordID: CKRecord.ID, completionHandler: @escaping @Sendable (CKRecord.ID?, (any Error)?) -> Void) { reply(completionHandler) { try self.drop(recordID) } }

    public func records(for ids: [CKRecord.ID], desiredKeys: [CKRecord.FieldKey]? = nil) async throws -> [CKRecord.ID: Result<CKRecord, any Error>] {
        Dictionary(try store.fetch(ids, keys: desiredKeys)) { $1 }
    }
    public func fetch(withRecordIDs ids: [CKRecord.ID], desiredKeys: [CKRecord.FieldKey]? = nil,
                      completionHandler: @escaping @Sendable (Result<[CKRecord.ID: Result<CKRecord, any Error>], any Error>) -> Void) {
        answer { completionHandler(Result { Dictionary(try self.store.fetch(ids, keys: desiredKeys)) { $1 } }) }
    }
    @discardableResult
    public func modifyRecords(saving: [CKRecord], deleting: [CKRecord.ID], savePolicy: CKModifyRecordsOperation.RecordSavePolicy = .ifServerRecordUnchanged, atomically: Bool = true)
        async throws -> (saveResults: [CKRecord.ID: Result<CKRecord, any Error>], deleteResults: [CKRecord.ID: Result<Void, any Error>]) {
        let done = try store.modify(save: saving, delete: deleting, policy: savePolicy, atomic: atomically)
        return (Dictionary(done.saved) { $1 }, Dictionary(done.deleted) { $1 })
    }

    // MARK: Queries
    public typealias Matches = (matchResults: [(CKRecord.ID, Result<CKRecord, any Error>)], queryCursor: CKQueryOperation.Cursor?)
    func matches(_ cursor: CKQueryOperation.Cursor, _ keys: [String]?, _ limit: Int) throws -> Matches {
        let page = try store.query(cursor.query, zone: cursor.zone, keys: keys, from: cursor.start, limit: limit)
        return (page.records.map { ($0.recordID, .success($0)) }, page.next.map { CKQueryOperation.Cursor(cursor.query, cursor.zone, $0) })
    }
    public func records(matching query: CKQuery, inZoneWith zoneID: CKRecordZone.ID? = nil, desiredKeys: [CKRecord.FieldKey]? = nil,
                        resultsLimit: Int = CKQueryOperation.maximumResults) async throws -> Matches { try matches(.init(query, zoneID, 0), desiredKeys, resultsLimit) }
    public func records(continuingMatchFrom queryCursor: CKQueryOperation.Cursor, desiredKeys: [CKRecord.FieldKey]? = nil,
                        resultsLimit: Int = CKQueryOperation.maximumResults) async throws -> Matches { try matches(queryCursor, desiredKeys, resultsLimit) }
    public func fetch(withQuery query: CKQuery, inZoneWith zoneID: CKRecordZone.ID? = nil, desiredKeys: [CKRecord.FieldKey]? = nil,
                      resultsLimit: Int = CKQueryOperation.maximumResults, completionHandler: @escaping @Sendable (Result<Matches, any Error>) -> Void) {
        answer { completionHandler(Result { try self.matches(.init(query, zoneID, 0), desiredKeys, resultsLimit) }) }
    }
    public func fetch(withCursor queryCursor: CKQueryOperation.Cursor, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int = CKQueryOperation.maximumResults,
                      completionHandler: @escaping @Sendable (Result<Matches, any Error>) -> Void) {
        answer { completionHandler(Result { try self.matches(queryCursor, desiredKeys, resultsLimit) }) }
    }
    @preconcurrency public func perform(_ query: CKQuery, inZoneWith zoneID: CKRecordZone.ID?, completionHandler: @escaping @Sendable ([CKRecord]?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.store.query(query, zone: zoneID, keys: nil, from: 0, limit: 0).records }
    }

    // MARK: Changes
    public enum RecordZoneChange {
        public struct Modification: Sendable { public let record: CKRecord }
        public struct Deletion: Sendable { public let recordID: CKRecord.ID, recordType: CKRecord.RecordType }
    }
    public enum DatabaseChange {
        public struct Modification: Sendable { public let zoneID: CKRecordZone.ID }
        public struct Deletion: Sendable {
            public enum Reason: Sendable { case deleted, purged, encryptedDataReset }
            public let zoneID: CKRecordZone.ID, reason: Reason
        }
    }
    public func recordZoneChanges(inZoneWith zoneID: CKRecordZone.ID, since token: CKServerChangeToken?, desiredKeys: [CKRecord.FieldKey]? = nil, resultsLimit: Int? = nil) async throws
        -> (modificationResultsByID: [CKRecord.ID: Result<RecordZoneChange.Modification, any Error>], deletions: [RecordZoneChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) {
        let new = try store.changes(in: zoneID, since: token, keys: desiredKeys, limit: resultsLimit ?? 0)
        return (Dictionary(uniqueKeysWithValues: new.changed.map { ($0.recordID, .success(.init(record: $0))) }), new.deleted.map { .init(recordID: $0.0, recordType: $0.1) }, new.token, new.more)
    }
    public func databaseChanges(since token: CKServerChangeToken?, resultsLimit: Int? = nil) async throws
        -> (modifications: [DatabaseChange.Modification], deletions: [DatabaseChange.Deletion], changeToken: CKServerChangeToken, moreComing: Bool) {
        let new = try store.zoneChanges(since: token)
        return (new.changed.map { .init(zoneID: $0) }, new.deleted.map { .init(zoneID: $0, reason: .deleted) }, new.token, false)
    }

    // MARK: Zones
    func zone(_ id: CKRecordZone.ID) throws -> CKRecordZone {
        guard let zone = try store.zones().first(where: { $0.zoneID.zoneName == id.zoneName }) else { throw Store.missing(id) }
        return zone
    }
    public func allRecordZones() async throws -> [CKRecordZone] { try store.zones() }
    @preconcurrency public func fetchAllRecordZones(completionHandler: @escaping @Sendable ([CKRecordZone]?, (any Error)?) -> Void) { reply(completionHandler) { try self.store.zones() } }
    public func recordZone(for id: CKRecordZone.ID) async throws -> CKRecordZone { try zone(id) }
    @preconcurrency public func fetch(withRecordZoneID id: CKRecordZone.ID, completionHandler: @escaping @Sendable (CKRecordZone?, (any Error)?) -> Void) { reply(completionHandler) { try self.zone(id) } }
    @discardableResult public func save(_ zone: CKRecordZone) async throws -> CKRecordZone { try store.modifyZones(save: [zone], delete: []); return zone }
    @preconcurrency public func save(_ zone: CKRecordZone, completionHandler: @escaping @Sendable (CKRecordZone?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.store.modifyZones(save: [zone], delete: []); return zone }
    }
    @discardableResult public func deleteRecordZone(withID id: CKRecordZone.ID) async throws -> CKRecordZone.ID { try store.modifyZones(save: [], delete: [id]); return id }
    @preconcurrency public func delete(withRecordZoneID id: CKRecordZone.ID, completionHandler: @escaping @Sendable (CKRecordZone.ID?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.store.modifyZones(save: [], delete: [id]); return id }
    }

    // MARK: Subscriptions
    func subscription(_ id: CKSubscription.ID) throws -> CKSubscription {
        guard let found = try store.subscriptions().first(where: { $0.subscriptionID == id }) else { throw CKError(.unknownItem, "Subscription not found: \(id)") }
        return found
    }
    public func allSubscriptions() async throws -> [CKSubscription] { try store.subscriptions() }
    @preconcurrency public func fetchAllSubscriptions(completionHandler: @escaping @Sendable ([CKSubscription]?, (any Error)?) -> Void) { reply(completionHandler) { try self.store.subscriptions() } }
    public func subscription(for id: CKSubscription.ID) async throws -> CKSubscription { try subscription(id) }
    @preconcurrency public func fetch(withSubscriptionID id: CKSubscription.ID, completionHandler: @escaping @Sendable (CKSubscription?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.subscription(id) }
    }
    @discardableResult public func save(_ subscription: CKSubscription) async throws -> CKSubscription { try store.modifySubscriptions(save: [subscription], delete: []); return subscription }
    @preconcurrency public func save(_ subscription: CKSubscription, completionHandler: @escaping @Sendable (CKSubscription?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.store.modifySubscriptions(save: [subscription], delete: []); return subscription }
    }
    @discardableResult public func deleteSubscription(withID id: CKSubscription.ID) async throws -> CKSubscription.ID { try store.modifySubscriptions(save: [], delete: [id]); return id }
    @preconcurrency public func delete(withSubscriptionID id: CKSubscription.ID, completionHandler: @escaping @Sendable (CKSubscription.ID?, (any Error)?) -> Void) {
        reply(completionHandler) { try self.store.modifySubscriptions(save: [], delete: [id]); return id }
    }
}
