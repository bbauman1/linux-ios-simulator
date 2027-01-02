import Foundation
import FoundationAdditions

/// Keeps an app's records and a database the same. The app says what changed, hands over the records when asked, and hears what
/// came from elsewhere. It works on the store that stands in for iCloud (SIM_ICLOUD), so engines in one process sync with each other.
///
/// The order of events and what ends a send follow Apple's documentation and the tests of its sample for CKSyncEngine.
public final class CKSyncEngine: NSObject, @unchecked Sendable {
    public struct Configuration: Sendable {
        public var database: CKDatabase, stateSerialization: State.Serialization?, delegate: any CKSyncEngineDelegate
        public var automaticallySync = true, subscriptionID: CKSubscription.ID?
        public init(database: CKDatabase, stateSerialization: State.Serialization?, delegate: any CKSyncEngineDelegate) {
            self.database = database; self.stateSerialization = stateSerialization; self.delegate = delegate
        }
    }
    public let database: CKDatabase, state: State
    private weak let delegate: (any CKSyncEngineDelegate)?
    private let automatic: Bool, lock = NSLock()
    private var last: Task<Void, Never>?, running: [UUID: Task<Void, any Error>] = [:], sendIsDue = false, fetchIsDue = false, handling: Int?

    public init(_ configuration: Configuration) {
        database = configuration.database; delegate = configuration.delegate; automatic = configuration.automaticallySync
        state = State(configuration.stateSerialization?.stored ?? .init())
        super.init()
        state.engine = self
        database.store.watch(self) { [weak self] in self?.schedule(fetch: true) }
        Task { [weak self] in try? await self?.inLine { _ in } }
        if automatic { schedule(fetch: true); if state.hasPending { schedule(fetch: false) } }
    }

    // MARK: One after the other
    /// Events come one at a time, so whatever makes some waits for what came before. Who signed in or out is told first.
    private func inLine(_ work: @escaping @Sendable (CKSyncEngine) async throws -> Void) async throws {
        let caller = withUnsafeCurrentTask { $0?.hashValue }, id = UUID()
        let task: Task<Void, any Error>? = lock.withLock {
            if let handling, handling == caller { return nil }
            let before = last
            let new = Task { [self] in
                await before?.value
                defer { lock.withLock { running[id] = nil } }
                await checkAccount()
                do { try await work(self) } catch { await tellState(); throw error }
                await tellState()
            }
            running[id] = new; last = Task { _ = await new.result }
            return new
        }
        guard let task else {
            FileHandle.standardError.write(Data("CloudKit: a sync engine's delegate can't fetch or send changes while it handles an event\n".utf8))
            throw CKError(.invalidArguments, "The sync engine waits for its delegate to handle an event")
        }
        try await withTaskCancellationHandler { try await task.value } onCancel: { task.cancel() }
    }
    private func tell(_ event: Event) async {
        guard let delegate else { return }
        lock.withLock { handling = withUnsafeCurrentTask { $0?.hashValue } }
        await delegate.handleEvent(event, syncEngine: self)
        lock.withLock { handling = nil }
        if case .stateUpdate = event { return }
        await tellState()
    }
    private func tellState() async { while let new = state.news() { await tell(.stateUpdate(.init(stateSerialization: new))) } }
    private func checkAccount() async {
        let now = Store.setting == nil ? nil : Store.user.recordName, old = state.read { $0.user }
        guard now != old else { return }
        // Who signs out or changes accounts loses what wasn't sent yet.
        state.change { if old != nil { $0 = .init() }; $0.user = now }
        let change: Event.AccountChange.ChangeType = switch (old.map { CKRecord.ID(recordName: $0) }, now.map { CKRecord.ID(recordName: $0) }) {
        case (let old?, nil): .signOut(previousUser: old)
        case (let old?, let new?): .switchAccounts(previousUser: old, currentUser: new)
        case (nil, let new): .signIn(currentUser: new ?? Store.user)
        }
        await tell(.accountChange(.init(changeType: change)))
    }
    private func goesOn() throws { if Task.isCancelled { throw CKError(.operationCancelled, "The sync engine's operations were cancelled") } }

    // MARK: When
    fileprivate func stateChanged(toSend: Bool) {
        if toSend { schedule(fetch: false) }
        Task { [weak self] in try? await self?.inLine { _ in } }
    }
    /// A moment later, so that many changes go together.
    private func schedule(fetch: Bool, after seconds: Double = 0.3) {
        guard automatic, Store.setting != nil else { return }
        let isNew = lock.withLock { if fetch ? fetchIsDue : sendIsDue { return false }; if fetch { fetchIsDue = true } else { sendIsDue = true }; return true }
        guard isNew else { return }
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1e9))
            guard let self else { return }
            lock.withLock { if fetch { fetchIsDue = false } else { sendIsDue = false } }
            if fetch { try? await self.fetch(.init(), .scheduled); return }
            do { try await send(.init(), .scheduled) } catch { if state.hasPending { schedule(fetch: false, after: min(60, max(1, seconds * 2))) } }
        }
    }
    public func cancelOperations() async { for task in lock.withLock({ Array(running.values) }) { task.cancel() } }

    // MARK: Fetching
    public func fetchChanges(_ options: FetchChangesOptions = .init()) async throws { try await fetch(options, .manual) }
    private func fetch(_ options: FetchChangesOptions, _ reason: SyncReason) async throws {
        try await inLine { engine in
            var context = FetchChangesContext(reason: reason, options: options)
            if let delegate = engine.delegate { context = .init(reason: reason, options: await delegate.nextFetchChangesOptions(context, syncEngine: engine)) }
            await engine.tell(.willFetchChanges(.init(context: context)))
            var failure: (any Error)?
            do { try await engine.fetch(context.options) } catch { failure = error }
            await engine.tell(.didFetchChanges(.init(context: context)))
            if let failure { throw failure }
        }
    }
    private func fetch(_ options: FetchChangesOptions) async throws {
        let store = database.store
        try goesOn()
        var new: (changed: [CKRecordZone.ID], deleted: [CKRecordZone.ID], token: CKServerChangeToken)
        new = try store.zoneChanges(since: state.read { $0.token }.map(CKServerChangeToken.init))
        // A store that was deleted starts over.
        if new.token.change < state.read({ $0.token ?? 0 }) { state.change { $0.token = nil; $0.zones = [:] }; new = try store.zoneChanges(since: nil) }
        let found = new
        state.change { s in
            s.token = found.token.change
            for zone in found.deleted { s.zones[zone.zoneName] = nil; s.unfetched.removeAll { $0 == zone.zoneName } }
            for zone in found.changed where !s.unfetched.contains(zone.zoneName) && s.zones[zone.zoneName] ?? 0 < found.token.change { s.unfetched.append(zone.zoneName) }
        }
        if !new.changed.isEmpty || !new.deleted.isEmpty {
            await tell(.fetchedDatabaseChanges(.init(modifications: new.changed.map { .init(zoneID: $0) }, deletions: new.deleted.map { .init(zoneID: $0, reason: .deleted) })))
        }
        let zones = state.zoneIDsWithUnfetchedServerChanges.filter(options.scope.contains), first = options.prioritizedZoneIDs.filter(zones.contains)
        var failures: [AnyHashable: any Error] = [:]
        for zone in first + zones.filter({ !first.contains($0) }) {
            try goesOn()
            await tell(.willFetchRecordZoneChanges(.init(zoneID: zone)))
            var failure: CKError?
            do { try await fetch(zone) } catch { failure = error as? CKError ?? CKError(.internalError, "\(error)") }
            if let failure { failures[zone] = failure }
            await tell(.didFetchRecordZoneChanges(.init(zoneID: zone, error: failure)))
        }
        if !failures.isEmpty { throw CKError(.partialFailure, "Some zones could not be fetched", [CKPartialErrorsByItemIDKey: failures]) }
    }
    private func fetch(_ zone: CKRecordZone.ID) async throws {
        while true {
            try goesOn()
            let token = state.read { $0.zones[zone.zoneName] }
            let new = try database.store.changes(in: zone, since: token.map(CKServerChangeToken.init), keys: nil, limit: 0)
            state.change { $0.zones[zone.zoneName] = new.token.change; if !new.more { $0.unfetched.removeAll { $0 == zone.zoneName } } }
            if !new.changed.isEmpty || !new.deleted.isEmpty {
                await tell(.fetchedRecordZoneChanges(.init(modifications: new.changed.map { .init(record: $0) }, deletions: new.deleted.map { .init(recordID: $0.0, recordType: $0.1) })))
            }
            if !new.more { return }
        }
    }

    // MARK: Sending
    public func sendChanges(_ options: SendChangesOptions = .init()) async throws { try await send(options, .manual) }
    private func send(_ options: SendChangesOptions, _ reason: SyncReason) async throws {
        try await inLine { engine in
            let context = SendChangesContext(reason: reason, options: options)
            await engine.tell(.willSendChanges(.init(context: context)))
            var failure: (any Error)?
            do { try await engine.send(context) } catch { failure = error }
            await engine.tell(.didSendChanges(.init(context: context)))
            if let failure { throw failure }
        }
    }
    /// What fails stays in the list only if trying again can help. The rest is the delegate's to decide.
    private static func isPassing(_ error: CKError) -> Bool {
        [.networkFailure, .networkUnavailable, .zoneBusy, .serviceUnavailable, .requestRateLimited, .notAuthenticated, .accountTemporarilyUnavailable, .operationCancelled, .batchRequestFailed].contains(error.code)
    }
    private func send(_ context: SendChangesContext) async throws {
        let store = database.store, scope = context.options.scope
        func problem(_ error: any Error) -> CKError { error as? CKError ?? CKError(.internalError, "\(error)") }
        var failures: [AnyHashable: any Error] = [:]
        func check() throws { if !failures.isEmpty { throw CKError(.partialFailure, "Failed to modify some items", [CKPartialErrorsByItemIDKey: failures]) } }
        try goesOn()
        if Store.setting == nil { throw CKError(.notAuthenticated, "This request requires an authenticated account") }

        let zones = state.pendingDatabaseChanges.filter { scope.contains($0.zoneID) }
        if !zones.isEmpty {
            state.change { $0.database.removeAll { change in zones.contains { $0.zoneID == change.change.zoneID } } }
            var saved: [CKRecordZone] = [], deleted: [CKRecordZone.ID] = [], unsaved: [Event.SentDatabaseChanges.FailedZoneSave] = [], undeleted: [CKRecordZone.ID: CKError] = [:]
            for change in zones {
                do {
                    switch change {
                    case .saveZone(let zone): try store.from(self) { try store.modifyZones(save: [zone], delete: []) }; saved.append(zone)
                    case .deleteZone(let id): try store.from(self) { try store.modifyZones(save: [], delete: [id]) }; deleted.append(id)
                    }
                } catch {
                    let error = problem(error); failures[change.zoneID] = error
                    if Self.isPassing(error) { state.change { $0.database.append(.init(change)) } }
                    switch change { case .saveZone(let zone): unsaved.append(.init(zone: zone, error: error)); case .deleteZone(let id): undeleted[id] = error }
                }
            }
            await tell(.sentDatabaseChanges(.init(savedZones: saved, failedZoneSaves: unsaved, deletedZoneIDs: deleted, failedZoneDeletes: undeleted)))
            try check()
        }
        state.change { $0.untracked = nil }
        while let delegate {
            try goesOn()
            guard let batch = await delegate.nextRecordZoneChangeBatch(context, syncEngine: self) else { return }
            let all = batch.recordsToSave.map { PendingRecordZoneChange.saveRecord($0.recordID) } + batch.recordIDsToDelete.map { .deleteRecord($0) }
            if all.isEmpty { return }
            if !all.allSatisfy(scope.contains) { throw CKError(.invalidArguments, "The batch has changes that are not in the scope of this send") }
            // Out of the list while they are on their way: a record that changes again meanwhile has to be sent again.
            let waiting = Set(state.pendingRecordZoneChanges).intersection(all); state.take(waiting)
            var result: Store.Changes = ([], [])
            if all.count > RecordZoneChangeBatch.limit {
                let error = CKError(.limitExceeded, "A batch can have \(RecordZoneChangeBatch.limit) records")
                result = (batch.recordsToSave.map { ($0.recordID, .failure(error)) }, batch.recordIDsToDelete.map { ($0, .failure(error)) })
            } else {
                var ids: [CKRecordZone.ID] = []; for change in all where !ids.contains(change.recordID.zoneID) { ids.append(change.recordID.zoneID) }
                for zone in ids {
                    let records = batch.recordsToSave.filter { $0.recordID.zoneID == zone }, gone = batch.recordIDsToDelete.filter { $0.zoneID == zone }
                    do {
                        let one = try store.from(self) { try store.modify(save: records, delete: gone, policy: .ifServerRecordUnchanged, atomic: batch.atomicByZone) }
                        result.saved += one.saved; result.deleted += one.deleted
                    } catch { result.saved += records.map { ($0.recordID, .failure(error)) }; result.deleted += gone.map { ($0, .failure(error)) } }
                }
            }
            var saved: [CKRecord] = [], unsaved: [Event.SentRecordZoneChanges.FailedRecordSave] = [], deleted: [CKRecord.ID] = [], undeleted: [CKRecord.ID: CKError] = [:], again: [PendingRecordZoneChange] = []
            let given = Dictionary(batch.recordsToSave.map { ($0.recordID, $0) }) { $1 }
            for (id, one) in result.saved {
                switch one {
                case .success(let record): saved.append(record)
                case .failure(let error):
                    let error = problem(error); failures[id] = error; unsaved.append(.init(record: given[id]!, error: error))
                    if Self.isPassing(error) { again.append(.saveRecord(id)) }
                }
            }
            for (id, one) in result.deleted {
                switch one {
                case .success: deleted.append(id)
                case .failure(let error): let error = problem(error); failures[id] = error; undeleted[id] = error; if Self.isPassing(error) { again.append(.deleteRecord(id)) }
                }
            }
            state.putBack(again.filter(waiting.contains))
            await tell(.sentRecordZoneChanges(.init(savedRecords: saved, failedRecordSaves: unsaved, deletedRecordIDs: deleted, failedRecordDeletes: undeleted)))
            try check()
        }
    }
    public override var description: String { "<CKSyncEngine: \(database.databaseScope), \(automatic ? "automatic" : "manual")>" }
}

public protocol CKSyncEngineDelegate: AnyObject, Sendable {
    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async
    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch?
    func nextFetchChangesOptions(_ context: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions
}
extension CKSyncEngineDelegate {
    public func nextFetchChangesOptions(_ context: CKSyncEngine.FetchChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.FetchChangesOptions { context.options }
}

// MARK: State
extension CKSyncEngine {
    public final class State: NSObject, @unchecked Sendable {
        struct Stored: Codable, Equatable {
            struct Zone: Codable, Equatable {
                var name: String, owner: String, deletes: Bool
                init(_ change: PendingDatabaseChange) { name = change.zoneID.zoneName; owner = change.zoneID.ownerName; if case .deleteZone = change { deletes = true } else { deletes = false } }
                var change: PendingDatabaseChange { let id = CKRecordZone.ID(zoneName: name, ownerName: owner); return deletes ? .deleteZone(id) : .saveZone(CKRecordZone(zoneID: id)) }
            }
            struct Record: Codable, Equatable {
                var name: String, zone: String, owner: String, deletes: Bool
                init(_ change: PendingRecordZoneChange) {
                    let id = change.recordID; name = id.recordName; zone = id.zoneID.zoneName; owner = id.zoneID.ownerName; if case .deleteRecord = change { deletes = true } else { deletes = false }
                }
                var change: PendingRecordZoneChange { let id = CKRecord.ID(recordName: name, zoneID: .init(zoneName: zone, ownerName: owner)); return deletes ? .deleteRecord(id) : .saveRecord(id) }
            }
            var user: String?, token: Int?, zones: [String: Int] = [:], unfetched: [String] = [], database: [Zone] = [], records: [Record] = [], untracked: Bool?
        }
        /// What an app saves for the next start.
        public struct Serialization: Codable, Sendable {
            let stored: Stored
            init(_ stored: Stored) { self.stored = stored }
            public init(from decoder: any Decoder) throws { stored = try Stored(from: decoder) }
            public func encode(to encoder: any Encoder) throws { try stored.encode(to: encoder) }
        }
        private var stored: Stored, told: Stored, lock = NSLock()
        fileprivate weak var engine: CKSyncEngine?
        init(_ stored: Stored) { self.stored = stored; told = stored }

        func read<T>(_ work: (Stored) -> T) -> T { lock.withLock { work(stored) } }
        func change(_ work: (inout Stored) -> Void) { lock.withLock { work(&stored) } }
        func news() -> Serialization? { lock.withLock { if stored == told { return nil }; told = stored; return .init(stored) } }
        var hasPending: Bool { read { !$0.database.isEmpty || !$0.records.isEmpty || $0.untracked == true } }
        func take(_ changes: Set<PendingRecordZoneChange>) { change { $0.records.removeAll { changes.contains($0.change) } } }
        /// Unless the app has said something newer about the record.
        func putBack(_ changes: [PendingRecordZoneChange]) { change { s in let newer = Set(s.records.map { $0.change.recordID }); s.records = changes.filter { !newer.contains($0.recordID) }.map(Stored.Record.init) + s.records } }

        public var pendingDatabaseChanges: [PendingDatabaseChange] { read { $0.database.map(\.change) } }
        public var pendingRecordZoneChanges: [PendingRecordZoneChange] { read { $0.records.map(\.change) } }
        public var zoneIDsWithUnfetchedServerChanges: [CKRecordZone.ID] { read { $0.unfetched.map { CKRecordZone.ID(zoneName: $0) } } }
        public var hasPendingUntrackedChanges: Bool {
            get { read { $0.untracked == true } }
            set { change { $0.untracked = newValue ? true : nil }; engine?.stateChanged(toSend: newValue) }
        }
        /// The latest word about a zone or a record counts.
        public func add(pendingDatabaseChanges new: [PendingDatabaseChange]) {
            guard !new.isEmpty else { return }
            change { s in for one in new { let it = Stored.Zone(one); s.database.removeAll { $0.name == it.name && $0.owner == it.owner }; s.database.append(it) } }
            engine?.stateChanged(toSend: true)
        }
        public func remove(pendingDatabaseChanges old: [PendingDatabaseChange]) {
            guard !old.isEmpty else { return }
            change { s in let gone = old.map(Stored.Zone.init); s.database.removeAll(where: gone.contains) }
            engine?.stateChanged(toSend: false)
        }
        public func add(pendingRecordZoneChanges new: [PendingRecordZoneChange]) {
            guard !new.isEmpty else { return }
            change { s in
                var latest: [CKRecord.ID: PendingRecordZoneChange] = [:], order: [CKRecord.ID] = []
                for one in s.records.map(\.change) + new { if let old = latest[one.recordID] { if old != one { order.removeAll { $0 == one.recordID }; order.append(one.recordID) } } else { order.append(one.recordID) }; latest[one.recordID] = one }
                s.records = order.map { Stored.Record(latest[$0]!) }
            }
            engine?.stateChanged(toSend: true)
        }
        public func remove(pendingRecordZoneChanges old: [PendingRecordZoneChange]) {
            guard !old.isEmpty else { return }
            take(Set(old)); engine?.stateChanged(toSend: false)
        }
    }

    public enum PendingDatabaseChange: Hashable, Sendable, CustomStringConvertible {
        case saveZone(CKRecordZone), deleteZone(CKRecordZone.ID)
        var zoneID: CKRecordZone.ID { switch self { case .saveZone(let zone): zone.zoneID; case .deleteZone(let id): id } }
        public static func == (a: Self, b: Self) -> Bool { State.Stored.Zone(a) == State.Stored.Zone(b) }
        public func hash(into hasher: inout Hasher) { hasher.combine(zoneID) }
        public var description: String { if case .saveZone = self { "saveZone(\(zoneID.zoneName))" } else { "deleteZone(\(zoneID.zoneName))" } }
    }
    public enum PendingRecordZoneChange: Hashable, Sendable, CustomStringConvertible {
        case saveRecord(CKRecord.ID), deleteRecord(CKRecord.ID)
        var recordID: CKRecord.ID { switch self { case .saveRecord(let id), .deleteRecord(let id): id } }
        public var description: String { if case .saveRecord = self { "saveRecord(\(recordID.recordName))" } else { "deleteRecord(\(recordID.recordName))" } }
    }

    // MARK: Options
    public enum SyncReason: Hashable, Sendable, CustomStringConvertible { case scheduled, manual; public var description: String { self == .manual ? "manual" : "scheduled" } }
    public struct FetchChangesOptions: Sendable, CustomStringConvertible {
        public enum Scope: Equatable, Sendable {
            case all, allExcluding([CKRecordZone.ID]), zoneIDs([CKRecordZone.ID])
            public func contains(_ zoneID: CKRecordZone.ID) -> Bool {
                switch self { case .all: true; case .allExcluding(let ids): !ids.contains(zoneID); case .zoneIDs(let ids): ids.contains(zoneID) }
            }
        }
        public var scope: Scope, operationGroup: CKOperationGroup, prioritizedZoneIDs: [CKRecordZone.ID] = []
        public init(scope: Scope = .all, operationGroup: CKOperationGroup? = nil) { self.scope = scope; self.operationGroup = operationGroup ?? CKOperationGroup() }
        public var description: String { "scope: \(scope)" }
    }
    public struct SendChangesOptions: Sendable, CustomStringConvertible {
        public enum Scope: Equatable, Sendable {
            case all, allExcluding([CKRecordZone.ID]), zoneIDs([CKRecordZone.ID]), recordIDs([CKRecord.ID])
            public func contains(_ recordID: CKRecord.ID) -> Bool {
                switch self {
                case .all: true
                case .allExcluding(let ids): !ids.contains(recordID.zoneID)
                case .zoneIDs(let ids): ids.contains(recordID.zoneID)
                case .recordIDs(let ids): ids.contains(recordID)
                }
            }
            public func contains(_ pendingRecordZoneChange: PendingRecordZoneChange) -> Bool { contains(pendingRecordZoneChange.recordID) }
            func contains(_ zone: CKRecordZone.ID) -> Bool {
                switch self {
                case .all: true
                case .allExcluding(let ids): !ids.contains(zone)
                case .zoneIDs(let ids): ids.contains(zone)
                case .recordIDs(let ids): ids.contains { $0.zoneID == zone }
                }
            }
        }
        public var scope: Scope, operationGroup: CKOperationGroup
        public init(scope: Scope = .all, operationGroup: CKOperationGroup? = nil) { self.scope = scope; self.operationGroup = operationGroup ?? CKOperationGroup() }
        public var description: String { "scope: \(scope)" }
    }
    public struct FetchChangesContext: Sendable, CustomStringConvertible {
        public let reason: SyncReason, options: FetchChangesOptions
        public var description: String { "reason: \(reason), \(options)" }
    }
    public struct SendChangesContext: Sendable, CustomStringConvertible {
        public let reason: SyncReason, options: SendChangesOptions
        public var description: String { "reason: \(reason), \(options)" }
    }
    public struct RecordZoneChangeBatch: Sendable, CustomStringConvertible {
        static let limit = 250
        public var recordsToSave: [CKRecord], recordIDsToDelete: [CKRecord.ID], atomicByZone: Bool
        public init(recordsToSave: [CKRecord] = [], recordIDsToDelete: [CKRecord.ID] = [], atomicByZone: Bool = false) {
            self.recordsToSave = recordsToSave; self.recordIDsToDelete = recordIDsToDelete; self.atomicByZone = atomicByZone
        }
        /// As many of the changes as fit, in order. What the provider has no record for is left out.
        @preconcurrency public init?(pendingChanges: [PendingRecordZoneChange], recordProvider: @Sendable (CKRecord.ID) async -> CKRecord?) async {
            self.init()
            for change in pendingChanges {
                if recordsToSave.count + recordIDsToDelete.count == Self.limit { break }
                switch change {
                case .saveRecord(let id): if let record = await recordProvider(id) { recordsToSave.append(record) }
                case .deleteRecord(let id): recordIDsToDelete.append(id)
                }
            }
            if recordsToSave.isEmpty, recordIDsToDelete.isEmpty { return nil }
        }
        public var description: String { "\(recordsToSave.count) to save, \(recordIDsToDelete.count) to delete" }
    }
}

// MARK: Events
extension CKSyncEngine {
    public enum Event: Sendable, CustomStringConvertible {
        case stateUpdate(StateUpdate), accountChange(AccountChange)
        case fetchedDatabaseChanges(FetchedDatabaseChanges), fetchedRecordZoneChanges(FetchedRecordZoneChanges)
        case sentDatabaseChanges(SentDatabaseChanges), sentRecordZoneChanges(SentRecordZoneChanges)
        case willFetchChanges(WillFetchChanges), willFetchRecordZoneChanges(WillFetchRecordZoneChanges)
        case didFetchRecordZoneChanges(DidFetchRecordZoneChanges), didFetchChanges(DidFetchChanges)
        case willSendChanges(WillSendChanges), didSendChanges(DidSendChanges)

        public struct StateUpdate: Sendable, CustomStringConvertible { public let stateSerialization: State.Serialization; public var description: String { "StateUpdate" } }
        public struct AccountChange: Sendable, CustomStringConvertible {
            public enum ChangeType: Sendable { case signIn(currentUser: CKRecord.ID), signOut(previousUser: CKRecord.ID), switchAccounts(previousUser: CKRecord.ID, currentUser: CKRecord.ID) }
            public let changeType: ChangeType
            public var description: String { switch changeType { case .signIn: "AccountChange: signIn"; case .signOut: "AccountChange: signOut"; case .switchAccounts: "AccountChange: switchAccounts" } }
        }
        public struct FetchedDatabaseChanges: Sendable, CustomStringConvertible {
            public let modifications: [CKDatabase.DatabaseChange.Modification], deletions: [CKDatabase.DatabaseChange.Deletion]
            public var description: String { "FetchedDatabaseChanges: \(modifications.count) changed, \(deletions.count) deleted" }
        }
        public struct FetchedRecordZoneChanges: Sendable, CustomStringConvertible {
            public let modifications: [CKDatabase.RecordZoneChange.Modification], deletions: [CKDatabase.RecordZoneChange.Deletion]
            public var description: String { "FetchedRecordZoneChanges: \(modifications.count) changed, \(deletions.count) deleted" }
        }
        public struct SentDatabaseChanges: Sendable, CustomStringConvertible {
            public struct FailedZoneSave: Sendable, CustomStringConvertible { public let zone: CKRecordZone, error: CKError; public var description: String { "\(zone.zoneID.zoneName): \(error.localizedDescription)" } }
            public let savedZones: [CKRecordZone], failedZoneSaves: [FailedZoneSave], deletedZoneIDs: [CKRecordZone.ID], failedZoneDeletes: [CKRecordZone.ID: CKError]
            public var description: String { "SentDatabaseChanges: \(savedZones.count) saved, \(failedZoneSaves.count) not saved, \(deletedZoneIDs.count) deleted, \(failedZoneDeletes.count) not deleted" }
        }
        public struct SentRecordZoneChanges: Sendable, CustomStringConvertible {
            public struct FailedRecordSave: Sendable, CustomStringConvertible { public let record: CKRecord, error: CKError; public var description: String { "\(record.recordID.recordName): \(error.localizedDescription)" } }
            public let savedRecords: [CKRecord], failedRecordSaves: [FailedRecordSave], deletedRecordIDs: [CKRecord.ID], failedRecordDeletes: [CKRecord.ID: CKError]
            public var description: String { "SentRecordZoneChanges: \(savedRecords.count) saved, \(failedRecordSaves.count) not saved, \(deletedRecordIDs.count) deleted, \(failedRecordDeletes.count) not deleted" }
        }
        public struct WillFetchChanges: Sendable, CustomStringConvertible { public let context: FetchChangesContext; public var description: String { "WillFetchChanges: \(context)" } }
        public struct WillFetchRecordZoneChanges: Sendable, CustomStringConvertible { public let zoneID: CKRecordZone.ID; public var description: String { "WillFetchRecordZoneChanges: \(zoneID.zoneName)" } }
        public struct DidFetchRecordZoneChanges: Sendable, CustomStringConvertible {
            public let zoneID: CKRecordZone.ID, error: CKError?
            public var description: String { "DidFetchRecordZoneChanges: \(zoneID.zoneName)" + (error.map { ", \($0.localizedDescription)" } ?? "") }
        }
        public struct DidFetchChanges: Sendable, CustomStringConvertible { public let context: FetchChangesContext; public var description: String { "DidFetchChanges: \(context)" } }
        public struct WillSendChanges: Sendable, CustomStringConvertible { public let context: SendChangesContext; public var description: String { "WillSendChanges: \(context)" } }
        public struct DidSendChanges: Sendable, CustomStringConvertible { public let context: SendChangesContext; public var description: String { "DidSendChanges: \(context)" } }

        public var description: String {
            switch self {
            case .stateUpdate(let e): e.description
            case .accountChange(let e): e.description
            case .fetchedDatabaseChanges(let e): e.description
            case .fetchedRecordZoneChanges(let e): e.description
            case .sentDatabaseChanges(let e): e.description
            case .sentRecordZoneChanges(let e): e.description
            case .willFetchChanges(let e): e.description
            case .willFetchRecordZoneChanges(let e): e.description
            case .didFetchRecordZoneChanges(let e): e.description
            case .didFetchChanges(let e): e.description
            case .willSendChanges(let e): e.description
            case .didSendChanges(let e): e.description
            }
        }
    }
}
