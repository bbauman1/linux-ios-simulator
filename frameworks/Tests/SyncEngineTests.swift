import CloudKit

/// One device: a list of texts that it syncs.
actor Device: CKSyncEngineDelegate {
    static let zone = CKRecordZone.ID(zoneName: "Notes")
    nonisolated let name: String
    var notes: [String: String] = [:], known: [String: CKRecord] = [:], saved: Data?, events: [String] = [], states = 0, limit = 0, outside = false, inside: String?
    var engine: CKSyncEngine!
    init(_ name: String) { self.name = name }

    func start(automatic: Bool = false, from state: Data? = nil) {
        var configuration = CKSyncEngine.Configuration(database: CKContainer.default().privateCloudDatabase, stateSerialization: state.map { try! JSONDecoder().decode(CKSyncEngine.State.Serialization.self, from: $0) }, delegate: self)
        check(configuration.automaticallySync && configuration.subscriptionID == nil, "defaults"); configuration.automaticallySync = automatic
        engine = CKSyncEngine(configuration)
    }
    static func id(_ name: String) -> CKRecord.ID { CKRecord.ID(recordName: name, zoneID: zone) }
    func write(_ name: String, _ text: String?) {
        notes[name] = text; engine.state.add(pendingRecordZoneChanges: [text == nil ? .deleteRecord(Self.id(name)) : .saveRecord(Self.id(name))])
    }
    func clear() -> [String] { defer { events = [] }; return events }
    func callInside(_ on: Bool) { outside = on }
    func set(limit: Int) { self.limit = limit }

    func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        if case .stateUpdate(let e) = event { states += 1; saved = try! JSONEncoder().encode(e.stateSerialization); return }
        events.append(String("\(event)".prefix { $0 != ":" }))
        switch event {
        case .accountChange(let e): if case .signIn(let user) = e.changeType { check(user.recordName == "_simulated-user", "who"); syncEngine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: Self.zone))]) }
        case .fetchedRecordZoneChanges(let e):
            for one in e.modifications { let id = one.record.recordID.recordName; notes[id] = one.record["text"]; known[id] = one.record }
            for one in e.deletions { notes[one.recordID.recordName] = nil; known[one.recordID.recordName] = nil }
        case .sentRecordZoneChanges(let e):
            for record in e.savedRecords { known[record.recordID.recordName] = record }
            for failed in e.failedRecordSaves where failed.error.code == .serverRecordChanged { known[failed.record.recordID.recordName] = failed.error.serverRecord; syncEngine.state.add(pendingRecordZoneChanges: [.saveRecord(failed.record.recordID)]) }
            for failed in e.failedRecordSaves { events.append("\(failed.error.code)") }
        case .willFetchChanges where outside: do { try await syncEngine.fetchChanges(); inside = "went on" } catch { inside = "refused" }
        default: break
        }
    }
    func nextRecordZoneChangeBatch(_ context: CKSyncEngine.SendChangesContext, syncEngine: CKSyncEngine) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let changes = syncEngine.state.pendingRecordZoneChanges.filter { context.options.scope.contains($0) }, notes = notes, known = known
        if limit > 0, !changes.isEmpty { return .init(recordsToSave: (0..<limit).map { CKRecord(recordType: "Note", recordID: Self.id("big \($0)")) }) }
        return await .init(pendingChanges: changes) { id in
            guard let text = notes[id.recordName] else { syncEngine.state.remove(pendingRecordZoneChanges: [.saveRecord(id)]); return nil }
            let record = known[id.recordName] ?? CKRecord(recordType: "Note", recordID: id); record["text"] = text; return record
        }
    }
}

@main struct SyncEngineTests {
    static func main() async throws {
        setenv("SIM_ICLOUD", "1", 1); setenv("HOME", FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString).path, 1)
        let a = Device("a"), b = Device("b"); await a.start(); await b.start()
        await a.write("one", "1"); await a.write("two", "2")
        try await a.engine.sendChanges()
        same(await a.clear(), ["AccountChange", "WillSendChanges", "SentDatabaseChanges", "SentRecordZoneChanges", "DidSendChanges"], "events of sending")
        same(await a.engine.state.pendingRecordZoneChanges, [], "all sent"); same(await a.engine.state.pendingDatabaseChanges, [], "zones too")
        try await b.engine.fetchChanges(); same(await b.notes, ["one": "1", "two": "2"], "fetched")
        same(await b.clear(), ["AccountChange", "WillFetchChanges", "FetchedDatabaseChanges", "WillFetchRecordZoneChanges", "FetchedRecordZoneChanges", "DidFetchRecordZoneChanges", "DidFetchChanges"], "events of fetching")
        try await b.engine.fetchChanges(); same(await b.clear(), ["WillFetchChanges", "DidFetchChanges"], "nothing new")

        // A deletion, and more than fits in one batch
        await a.write("one", nil); for i in 0..<300 { await a.write("n\(i)", "\(i)") }
        try await a.engine.sendChanges(); same(await a.clear().filter { $0 == "SentRecordZoneChanges" }.count, 2, "two batches")
        try await b.engine.fetchChanges(); same(await b.notes.count, 301, "all there"); same(await b.notes["one"], nil, "deleted")

        // Both change one record: the second to send hears of it, and sends again when told to
        await a.write("two", "A"); await b.write("two", "B"); try await a.engine.sendChanges(); _ = await b.clear()
        do { try await b.engine.sendChanges(); check(false, "a conflict is an error") } catch let error as CKError { check(error.code == .partialFailure && (error.partialErrorsByItemID?[Device.id("two")] as? CKError)?.code == .serverRecordChanged, "conflict") }
        same(await b.clear().contains("serverRecordChanged"), true, "its event"); same(await b.engine.state.pendingRecordZoneChanges, [.saveRecord(Device.id("two"))], "waits again")
        try await b.engine.sendChanges(); try await a.engine.fetchChanges(); same(await a.notes["two"], "B", "the later one")

        // What waits: once per record, the latest word, and only what is in scope
        let state = await a.engine.state, x = Device.id("x"), y = Device.id("y")
        state.add(pendingRecordZoneChanges: [.saveRecord(x), .saveRecord(y), .saveRecord(x)]); same(state.pendingRecordZoneChanges, [.saveRecord(x), .saveRecord(y)], "once each")
        state.add(pendingRecordZoneChanges: [.deleteRecord(x)]); same(state.pendingRecordZoneChanges, [.saveRecord(y), .deleteRecord(x)], "the latest")
        try await a.engine.sendChanges(.init(scope: .recordIDs([x]))); same(state.pendingRecordZoneChanges, [.saveRecord(y)], "only x"); state.remove(pendingRecordZoneChanges: [.saveRecord(y)])
        let other = CKRecordZone.ID(zoneName: "Other")
        check(CKSyncEngine.SendChangesOptions.Scope.allExcluding([other]).contains(x) && !CKSyncEngine.SendChangesOptions.Scope.zoneIDs([other]).contains(x) && !CKSyncEngine.FetchChangesOptions.Scope.allExcluding([other]).contains(other), "scopes")
        await a.write("two", "C"); try await a.engine.sendChanges(); _ = await b.clear()
        try await b.engine.fetchChanges(.init(scope: .zoneIDs([other]))); same(await b.engine.state.zoneIDsWithUnfetchedServerChanges, [Device.zone], "left for later"); same(await b.notes["two"], "B", "not fetched")
        try await b.engine.fetchChanges(); same(await b.notes["two"], "C", "then it is")

        // Too many at once, and calls from inside an event
        await a.set(limit: 251); await a.write("big", "b"); do { try await a.engine.sendChanges(); check(false, "too many") } catch { }; same(await a.clear().contains("limitExceeded"), true, "limit"); await a.set(limit: 0); state.remove(pendingRecordZoneChanges: [.saveRecord(Device.id("big"))])
        await b.callInside(true); try await b.engine.fetchChanges(); same(await b.inside, "refused", "no fetch from inside an event"); await b.callInside(false)

        // The next start goes on where the last one ended
        try await Task.sleep(nanoseconds: 50_000_000); let saved = await b.saved, again = Device("again"); await again.start(from: saved)
        try await again.engine.fetchChanges(); same(await again.clear(), ["WillFetchChanges", "DidFetchChanges"], "the saved state")
        await a.write("waits", "w"); try await Task.sleep(nanoseconds: 50_000_000); let waiting = Device("waiting"); await waiting.start(from: a.saved); same(await waiting.engine.state.pendingRecordZoneChanges, [.saveRecord(Device.id("waits"))], "what waited")

        // By itself: sends, and hears of what others send
        let c = Device("c"), d = Device("d"); await c.start(automatic: true); await d.start(automatic: true); await c.write("auto", "!")
        for _ in 0..<50 { if await d.notes["auto"] != nil { break }; try await Task.sleep(nanoseconds: 100_000_000) }
        same(await d.notes["auto"], "!", "came by itself"); same(await c.notes["two"], "C", "and the first ones")

        // The zone goes
        try await c.engine.database.deleteRecordZone(withID: Device.zone); try await a.engine.fetchChanges(); same(await a.clear().contains("FetchedDatabaseChanges"), true, "the zone is gone")
        await a.write("waits", "w"); do { try await a.engine.sendChanges(); check(false, "no zone") } catch { }; same(await a.clear().contains("zoneNotFound"), true, "its error")
        same(CKError(_nsError: NSError(domain: CKErrorDomain, code: CKError.Code.quotaExceeded.rawValue)).code, .quotaExceeded, "from an NSError")
        finish("CKSyncEngine")
    }
}
