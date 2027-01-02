import Foundation
import FoundationAdditions

/// What stands in for iCloud: one database's zones, records and subscriptions, in a file of its own.
///
/// SIM_ICLOUD=1 signs in to it, and the files go to the app's Library/Caches/CloudKit. SIM_ICLOUD=<folder> keeps them there, so that
/// they outlive the app. Without it nobody is signed in, as in a new simulator: only the public database can be read.
final class Store: @unchecked Sendable {
    static let setting: String? = {
        if let text = ProcessInfo.processInfo.environment["SIM_ICLOUD"], !text.isEmpty { return text == "0" ? nil : text }
        simulatorHint("SIM_ICLOUD", "No iCloud account is signed in. Start the app with SIM_ICLOUD=1 to sign in to a stand-in for CloudKit."); return nil
    }()
    static let folder = setting.flatMap { $0 == "1" ? nil : URL(fileURLWithPath: $0) } ?? URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Caches/CloudKit")
    static let user = CKRecord.ID(recordName: "_simulated-user")

    struct Deleted: Codable { var name: String, type: String, change: Int }
    struct Item: Codable { var record: Stored.Record, change: Int }
    struct Zone: Codable { var items: [String: Item] = [:], deleted: [Deleted] = [] }
    struct Subscription: Codable { var id: String, kind: String, type: String?, zone: String?, predicate: String?, options: UInt?, silent: Bool, alert: String? }
    struct Contents: Codable {
        var change = 0, zones = [CKRecordZone.ID.defaultZoneName: Zone()], subscriptions: [String: Subscription] = [:]
        /// When each zone was made or changed, and which ones are gone.
        var zoneChanges: [String: Int] = [:], deletedZones: [String: Int] = [:]
    }
    let scope: CKDatabase.Scope
    private let file: URL, lock = NSLock(), writer = DispatchQueue(label: "CloudKit.store")
    private var contents: Contents, isDirty = false

    init(container: String, scope: CKDatabase.Scope) {
        self.scope = scope
        file = Store.folder.appendingPathComponent(container).appendingPathComponent(["public", "private", "shared"][scope.rawValue - 1] + ".plist")
        contents = (try? Data(contentsOf: file)).flatMap { try? PropertyListDecoder().decode(Contents.self, from: $0) } ?? Contents()
        if scope == .shared { contents.zones[CKRecordZone.ID.defaultZoneName] = nil }  // only zones of others are there
    }

    func read<T>(_ work: (Contents) throws -> T) throws -> T {
        if scope != .public, Store.setting == nil { throw CKError(.notAuthenticated, "CloudKit access was denied by user settings") }
        return try lock.withLock { try work(contents) }
    }
    func write<T>(_ work: (inout Contents) throws -> T) throws -> T {
        if Store.setting == nil { throw CKError(.notAuthenticated, "This request requires an authenticated account") }
        if scope == .shared { throw CKError(.invalidArguments, "The shared database can't be changed here") }
        let before = lock.withLock { contents.change }
        defer { if lock.withLock({ contents.change }) != before { for one in lock.withLock({ watchers }) where one.who != nil && one.who !== Store.origin { one.hear() } } }
        return try lock.withLock {
            defer { save() }
            return try work(&contents)
        }
    }

    // MARK: Who hears of changes. Whoever makes one isn't told of it, as with pushes.
    private struct Watcher { weak var who: AnyObject?; let hear: @Sendable () -> Void }
    private var watchers: [Watcher] = []
    @TaskLocal private static var origin: CKSyncEngine?
    func watch(_ who: AnyObject, _ hear: @escaping @Sendable () -> Void) { lock.withLock { watchers.removeAll { $0.who == nil }; watchers.append(Watcher(who: who, hear: hear)) } }
    func from<T>(_ origin: CKSyncEngine, _ work: () throws -> T) rethrows -> T { try Store.$origin.withValue(origin, operation: work) }

    /// Many changes in a row are written once.
    private func save() {
        guard !isDirty else { return }
        isDirty = true
        writer.async { [self] in
            let now = lock.withLock { isDirty = false; return contents }
            let encoder = PropertyListEncoder(); encoder.outputFormat = .binary
            try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
            do { try encoder.encode(now).write(to: file, options: .atomic) } catch { print("CloudKit can't write \(file.path): \(error)") }
        }
    }
    static func missing(_ zone: CKRecordZone.ID) -> CKError { CKError(.zoneNotFound, "Zone '\(zone.zoneName)' does not exist") }
    static func missing(_ id: CKRecord.ID) -> CKError { CKError(.unknownItem, "Record not found: \(id.recordName)") }

    // MARK: Records
    func fetch(_ ids: [CKRecord.ID], keys: [String]?) throws -> [(CKRecord.ID, Result<CKRecord, any Error>)] {
        try read { contents in
            ids.map { id in
                guard let zone = contents.zones[id.zoneID.zoneName] else { return (id, .failure(Store.missing(id.zoneID))) }
                guard let item = zone.items[id.recordName] else {
                    // The account's own record is always there.
                    return (id, id.recordName == Store.user.recordName ? .success(CKRecord(recordType: CKRecord.SystemType.userRecord, recordID: id)) : .failure(Store.missing(id)))
                }
                return (id, .success(item.record.record.copy(keys: keys)))
            }
        }
    }

    typealias Changes = (saved: [(CKRecord.ID, Result<CKRecord, any Error>)], deleted: [(CKRecord.ID, Result<Void, any Error>)])

    func modify(save records: [CKRecord], delete ids: [CKRecord.ID], policy: CKModifyRecordsOperation.RecordSavePolicy, atomic: Bool) throws -> Changes {
        try write { contents in
            var next = contents, results: Changes = ([], []), failed = false
            let now = Date()
            for record in records {
                let id = record.recordID; record.settle()
                do {
                    if record is CKShare, id.zoneID == .default { throw CKError(.invalidArguments, "The default zone and its records can't be shared") }
                    guard let old = next.zones[id.zoneID.zoneName] else { throw Store.missing(id.zoneID) }
                    let server = old.items[id.recordName]?.record.record
                    if policy == .ifServerRecordUnchanged, let server, server.recordChangeTag != record.recordChangeTag {
                        throw CKError(.serverRecordChanged, record.recordChangeTag == nil ? "record to insert already exists" : "client oplock error updating record",
                                      [CKRecordChangedErrorServerRecordKey: server, CKRecordChangedErrorClientRecordKey: record])
                    }
                    if server == nil, record.recordChangeTag != nil, policy == .ifServerRecordUnchanged { throw Store.missing(id) }
                    if let server, server.recordType != record.recordType { throw CKError(.invalidArguments, "The type of a record can't change") }
                    next.change += 1
                    let new = server ?? CKRecord.make(record.recordType, id)
                    for key in policy == .allKeys ? Set(record.fields.keys).union(record.changed) : record.changed where !["___parent", "___share", "___url"].contains(key) {
                        new.fields[key] = try record.fields[key].map { try keep($0) }
                        if record.encrypted.contains(key) { new.encrypted.insert(key) } else { new.encrypted.remove(key) }
                    }
                    if record.changed.contains("___parent") || policy == .allKeys { new.parent = record.parent }
                    if record.changed.contains("___share") || policy == .allKeys { new.share = record.share }
                    if server == nil, new is CKShare { new.fields["___url"] = "https://www.icloud.com/share/0" + UUID().uuidString.replacingOccurrences(of: "-", with: "").prefix(21) }
                    new.changed = []; new.recordChangeTag = String(next.change, radix: 36)
                    new.creationDate = new.creationDate ?? now; new.modificationDate = now
                    new.creatorUserRecordID = new.creatorUserRecordID ?? Store.user; new.lastModifiedUserRecordID = Store.user
                    next.zones[id.zoneID.zoneName]!.items[id.recordName] = Item(record: Stored.Record(new), change: next.change)
                    next.zones[id.zoneID.zoneName]!.deleted.removeAll { $0.name == id.recordName }
                    next.zoneChanges[id.zoneID.zoneName] = next.change
                    results.saved.append((id, .success(new)))
                } catch { failed = true; results.saved.append((id, .failure(error))) }
            }
            for id in ids {
                // Deleting what isn't there succeeds.
                if next.zones[id.zoneID.zoneName] == nil { failed = true; results.deleted.append((id, .failure(Store.missing(id.zoneID)))); continue }
                delete(id.recordName, in: id.zoneID.zoneName, &next)
                results.deleted.append((id, .success(())))
            }
            if failed, atomic, (records.map(\.recordID) + ids).contains(where: { $0.zoneID.zoneName != CKRecordZone.ID.defaultZoneName }) {
                let error = CKError(.batchRequestFailed, "Atomic failure")
                return (results.saved.map { if case .success = $1 { ($0, .failure(error)) } else { ($0, $1) } },
                        results.deleted.map { if case .success = $1 { ($0, .failure(error)) } else { ($0, $1) } })
            }
            // The app's own objects are up to date now too, so that they can be changed and saved again.
            for (record, (_, result)) in zip(records, results.saved) { if case .success(let new) = result { record.takeSystemFields(of: new); record.changed = [] } }
            contents = next
            return results
        }
    }
    /// Also deletes what belongs to the record.
    private func delete(_ name: String, in zone: String, _ contents: inout Contents) {
        guard let item = contents.zones[zone]!.items.removeValue(forKey: name) else { return }
        contents.change += 1
        contents.zones[zone]!.deleted.append(Deleted(name: name, type: item.record.type, change: contents.change))
        contents.zoneChanges[zone] = contents.change
        if item.record.type == CKRecord.SystemType.share {
            for (root, var other) in contents.zones[zone]!.items { if case .reference(name, _, _, _)? = other.record.share { other.record.share = nil; contents.zones[zone]!.items[root] = other } }
        }
        func belongs(_ value: Stored) -> Bool {
            switch value {
            case .reference(let other, let otherZone, _, let action): action == .deleteSelf && other == name && otherZone == zone
            case .list(let items): items.contains(where: belongs)
            default: false
            }
        }
        for other in contents.zones[zone]!.items.filter({ $0.value.record.fields.values.contains(where: belongs) }).keys.sorted() { delete(other, in: zone, &contents) }
    }
    /// The file of an asset is the app's, and can go away. So the store has a copy.
    private func keep(_ value: CKRecordValue) throws -> CKRecordValue {
        if let list = value as? [CKAsset] { return try list.map { try keep($0) as! CKAsset } }
        guard let asset = value as? CKAsset else { return value }
        guard let url = asset.fileURL, FileManager.default.fileExists(atPath: url.path) else { throw CKError(.assetFileNotFound, "There is no file at \(asset.fileURL?.path ?? "the asset's place")") }
        let assets = file.deletingLastPathComponent().appendingPathComponent("Assets")
        if url.deletingLastPathComponent().path == assets.path { return asset }
        try FileManager.default.createDirectory(at: assets, withIntermediateDirectories: true)
        let copy = assets.appendingPathComponent(UUID().uuidString)
        try FileManager.default.copyItem(at: url, to: copy)
        return CKAsset(fileURL: copy)
    }

    /// The share that a link belongs to, with its root.
    func share(at url: URL) throws -> (share: CKShare, root: CKRecord?)? {
        try read { contents in
            for zone in contents.zones.values {
                for item in zone.items.values where item.record.type == CKRecord.SystemType.share {
                    guard let share = item.record.record as? CKShare, share.url == url || share.oneTimeURL(for: url.fragment ?? "") == url else { continue }
                    return (share, zone.items.values.first { if case .reference(item.record.name, _, _, _)? = $0.record.share { true } else { false } }?.record.record)
                }
            }
            return nil
        }
    }

    // MARK: Queries
    func query(_ query: CKQuery, zone: CKRecordZone.ID?, keys: [String]?, from start: Int, limit: Int) throws -> (records: [CKRecord], next: Int?) {
        let found: [(row: [String: Any], item: Item)] = try read { contents in
            if let zone, contents.zones[zone.zoneName] == nil { throw Store.missing(zone) }
            let items = contents.zones.filter { zone == nil || $0.key == zone!.zoneName }.values.flatMap(\.items.values)
            return items.filter { $0.record.type == query.recordType }.sorted { $0.change < $1.change }.map { (row($0), $0) }
        }
        var rows = found.filter { query.predicate.evaluate(with: $0.row) }
        if let order = query.sortDescriptors, !order.isEmpty {
            rows = rows.enumerated().sorted { a, b in
                for part in order {
                    switch part._order(a.element.row, b.element.row) {
                    case .orderedAscending: return true
                    case .orderedDescending: return false
                    default: continue
                    }
                }
                return a.offset < b.offset
            }.map(\.element)
        }
        // CloudKit decides how much is in one answer. It is about a hundred records if the app doesn't say.
        let page = rows.dropFirst(start).prefix(limit > 0 ? limit : 100), end = start + page.count
        return (page.map { $0.item.record.record.copy(keys: keys) }, end < rows.count ? end : nil)
    }
    private func row(_ item: Item) -> [String: Any] {
        let record = item.record.record
        var row = record.fields as [String: Any]
        row["recordID"] = record.recordID; row["___recordID"] = record.recordID
        row["creationDate"] = record.creationDate; row["___createTime"] = record.creationDate
        row["modificationDate"] = record.modificationDate; row["___modTime"] = record.modificationDate
        row["creatorUserRecordID"] = record.creatorUserRecordID; row["___createdBy"] = record.creatorUserRecordID
        row["parent"] = record.parent; row["___parent"] = record.parent
        return row
    }

    // MARK: Changes
    func changes(in zone: CKRecordZone.ID, since token: CKServerChangeToken?, keys: [String]?, limit: Int)
        throws -> (changed: [CKRecord], deleted: [(CKRecord.ID, String)], token: CKServerChangeToken, more: Bool) {
        try read { contents in
            guard let there = contents.zones[zone.zoneName] else { throw Store.missing(zone) }
            let start = token?.change ?? 0
            if start > contents.change { throw CKError(.changeTokenExpired, "The change token is not from this database") }
            var steps: [(change: Int, record: Stored.Record?, deleted: Deleted?)] = there.items.values.filter { $0.change > start }.map { ($0.change, $0.record, nil) }
            // Whoever starts from nothing needs no word of what is gone.
            if token != nil { steps += there.deleted.filter { $0.change > start }.map { ($0.change, nil, $0) } }
            steps.sort { $0.change < $1.change }
            let page = steps.prefix(limit > 0 ? limit : 200), more = page.count < steps.count
            return (page.compactMap { $0.record?.record.copy(keys: keys) },
                    page.compactMap { step in step.deleted.map { (CKRecord.ID(recordName: $0.name, zoneID: zone), $0.type) } },
                    CKServerChangeToken(more ? page.last!.change : contents.change), more)
        }
    }
    func zoneChanges(since token: CKServerChangeToken?) throws -> (changed: [CKRecordZone.ID], deleted: [CKRecordZone.ID], token: CKServerChangeToken) {
        try read { contents in
            func after(_ all: [String: Int]) -> [CKRecordZone.ID] { all.filter { $0.value > token?.change ?? 0 }.sorted { $0.value < $1.value }.map { CKRecordZone.ID(zoneName: $0.key) } }
            return (after(contents.zoneChanges).filter { $0 != .default }, token == nil ? [] : after(contents.deletedZones), CKServerChangeToken(contents.change))
        }
    }

    // MARK: Zones
    func zones() throws -> [CKRecordZone] { 
        try read { contents in
            contents.zones.sorted { $0.key < $1.key }.map { name, inside in
                let zone = CKRecordZone(zoneName: name)
                if inside.items[CKRecordNameZoneWideShare] != nil { zone.share = .init(recordID: .init(recordName: CKRecordNameZoneWideShare, zoneID: zone.zoneID), action: .none) }
                return zone
            }
        }
    }
    func modifyZones(save: [CKRecordZone], delete: [CKRecordZone.ID]) throws {
        if scope == .public { throw CKError(.invalidArguments, "The public database has only the default zone") }
        try write { contents in
            for zone in save where contents.zones[zone.zoneID.zoneName] == nil {
                contents.change += 1
                contents.zones[zone.zoneID.zoneName] = Zone(); contents.zoneChanges[zone.zoneID.zoneName] = contents.change; contents.deletedZones[zone.zoneID.zoneName] = nil
            }
            for zone in delete where zone != .default && contents.zones.removeValue(forKey: zone.zoneName) != nil {
                contents.change += 1
                contents.zoneChanges[zone.zoneName] = nil; contents.deletedZones[zone.zoneName] = contents.change
            }
        }
    }

    // MARK: Subscriptions
    func subscriptions() throws -> [CKSubscription] { try read { $0.subscriptions.sorted { $0.key < $1.key }.map { CKSubscription.make($0.value) } } }
    func modifySubscriptions(save: [CKSubscription], delete: [String]) throws {
        try write { contents in
            for item in save { contents.subscriptions[item.subscriptionID] = item.stored }
            for id in delete { contents.subscriptions[id] = nil }
        }
    }
}
