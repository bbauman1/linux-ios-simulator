import CloudKit
import Foundation
import FoundationAdditions

/// Runs itself again, once as an app that finds what the first run saved, and once without an account.
extension __CKRecordObjCValue {
    var words: String { self is NSNumber ? "number" : "text" }
}

@main struct Tests {
    static let folder = ProcessInfo.processInfo.environment["SIM_ICLOUD"].map { URL(fileURLWithPath: $0) } ?? FileManager.default.temporaryDirectory.appendingPathComponent("cloud-\(UUID().uuidString)")
    static func again(_ part: String, account: String?) throws -> Int32 {
        let run = Process(); run.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); run.arguments = [part]
        run.environment = ProcessInfo.processInfo.environment; run.environment!["SIM_ICLOUD"] = account ?? ""
        try run.run(); run.waitUntilExit(); return run.terminationStatus
    }
    static func code(_ work: () async throws -> Void) async -> CKError.Code? { do { try await work(); return nil } catch { return (error as? CKError)?.code } }
    static func run(_ operation: CKDatabaseOperation, on database: CKDatabase) { database.add(operation); operation.waitUntilFinished() }

    static func main() async throws {
        switch CommandLine.arguments.dropFirst().first {
        case "main": try await signedIn()
        case "later": try await later()
        case "nobody": try await nobody()
        default:
            defer { try? FileManager.default.removeItem(at: folder) }
            for (part, account) in [("main", folder.path), ("later", folder.path), ("nobody", nil)] { same(try again(part, account: account), 0, part) }
            try? FileManager.default.removeItem(at: folder)
            finish("CloudKit")
        }
    }

    static func nobody() async throws {
        let container = CKContainer.default()
        same(try await container.accountStatus(), .noAccount, "account")
        same(await code { _ = try await container.userRecordID() }, .notAuthenticated, "user")
        same(await code { try await container.privateCloudDatabase.save(CKRecord(recordType: "A")) }, .notAuthenticated, "private save")
        same(await code { try await container.publicCloudDatabase.save(CKRecord(recordType: "A")) }, .notAuthenticated, "public save")
        same(try await container.publicCloudDatabase.records(matching: CKQuery(recordType: "A", predicate: NSPredicate(value: true))).matchResults.count, 0, "public read")
        let fetch = CKFetchRecordZoneChangesOperation(recordZoneIDs: [.init(zoneName: "Z")]); var why: CKError?
        fetch.fetchRecordZoneChangesResultBlock = { why = $0.error as? CKError }
        run(fetch, on: container.privateCloudDatabase); same(why?.code, .notAuthenticated, "changes")
        finish("  without an account")
    }

    static func later() async throws {
        let database = CKContainer.default().privateCloudDatabase
        let ada = try await database.record(for: .init(recordName: "ada", zoneID: .init(zoneName: "People")))
        same(ada["name"] as? String, "Ada", "saved in an earlier run"); same(ada["tags"] as? [String], ["x", "y"], "list"); same(ada["age"] as? Int, 37, "integer")
        same((ada["home"] as? CLLocation)?.coordinate.latitude, 51.5, "place")
        same(try await database.allSubscriptions().map(\.subscriptionID), ["people", "q"], "subscriptions")
        let query = try await database.subscription(for: "q") as? CKQuerySubscription
        check(query?.predicate.evaluate(with: ["age": 40]) == true && query?.predicate.evaluate(with: ["age": 3]) == false, "predicate of a subscription")
        same(query?.querySubscriptionOptions, [.firesOnRecordCreation], "its options"); same(query?.notificationInfo?.alertBody, "New", "its alert")
        finish("  a later run")
    }

    static func signedIn() async throws {
        let container = CKContainer.default(), database = container.privateCloudDatabase, shared = container.publicCloudDatabase
        same(try await container.accountStatus(), .available, "account"); same(database.databaseScope, .private, "scope")
        let zone = CKRecordZone(zoneName: "People")
        same(await code { try await database.save(CKRecord(recordType: "Person", zoneID: zone.zoneID)) }, .zoneNotFound, "no zone yet")
        try await database.save(zone); same(try await database.allRecordZones().map(\.zoneID.zoneName), ["People", "_defaultZone"], "zones")
        same(await code { try await shared.save(zone) }, .invalidArguments, "zones are private")

        // Values
        let ada = CKRecord(recordType: "Person", recordID: .init(recordName: "ada", zoneID: zone.zoneID))
        let day = Date(timeIntervalSince1970: 1e9), name: String? = "Ada"
        ada["name"] = name; ada["age"] = 36; ada["height"] = 1.7; ada["on"] = true; ada["born"] = day; ada["raw"] = Data([1, 2]); ada["tags"] = ["x", "y"]
        ada["home"] = CLLocation(latitude: 51.5, longitude: -0.1); ada["number"] = NSNumber(value: 5); ada["old"] = "text" as CKRecordValue
        ada.setObject("Z" as NSString, forKey: "letter"); ada["gone"] = "x"; ada["gone"] = nil as String?
        same(ada.allKeys(), ["age", "born", "height", "home", "letter", "name", "number", "old", "on", "raw", "tags"], "keys")
        let wide: Double? = ada["age"], narrow: Int32? = ada["age"], wrong: Int? = ada["name"]
        check(wide == 36 && narrow == 36 && wrong == nil, "numbers in the type asked for")
        check(ada["letter"] as? String == "Z" && ada["number"] as? Int == 5 && ada["on"] as? Bool == true, "from Foundation's classes")
        check(ada["age"] as? Int64 == 36 && ada["age"] as? Double == 36 && ada["on"] as? Int == 1 && ada["height"] as? Int == nil && ada["tags"] as? [String] == ["x", "y"], "read as any type that fits")
        check(ada["name"] is NSString && ada["age"] is NSNumber && ada.object(forKey: "born") is NSDate && ada["age"]?.words == "number" && ada["name"]?.words == "text", "fields are objects")
        func put(_ value: some CKRecordValueProtocol & Equatable) -> Bool { if ada.encryptedValues["put"] == value { return false }; ada.encryptedValues["put"] = value; return true }
        check(put(Int64(4)) && !put(Int64(4)) && put("4") && ada["put"] as? String == "4", "compared and set as a generic value")
        let some: any CKRecordValueProtocol = Int32(9); ada["put"] = some; same(ada["put"] as? [Int] ?? [ada["put"] as? Int ?? 0], [9], "any value")
        ada["put"] = [Int64(1), 2]; same(ada["put"] as? [Int] ?? [], [1, 2], "a list of numbers"); ada["put"] = nil
        ada.encryptedValues["secret"] = "x"; same(ada.encryptedValues.allKeys(), ["secret"], "the fields that were set as encrypted")
        let other = ada.copy() as! CKRecord
        check(ada.allKeys().contains("secret") && other.encryptedValues.allKeys() == ["secret"] && ada.encryptedValues["secret"] as? String == "x", "and in a copy"); ada["secret"] = nil
        check(ada["put"] == nil && type(of: container).init(identifier: "iCloud.other") !== container, "taken out")
        let link = CKRecord.Reference(record: ada, action: .deleteSelf), archive = try NSKeyedArchiver.archivedData(withRootObject: link, requiringSecureCoding: true)
        let again = try NSKeyedUnarchiver.unarchivedObject(ofClass: CKRecord.Reference.self, from: archive)
        check(again?.recordID == ada.recordID && again?.recordID.zoneID == zone.zoneID && again?.action == .deleteSelf, "references and the two kinds of IDs in an archive")
        check(ada.recordChangeTag == nil && ada.creationDate == nil, "not saved yet")
        let saved = try await database.save(ada)
        check(saved.recordChangeTag != nil && saved.creationDate != nil && saved.creatorUserRecordID != nil && ada.changedKeys().isEmpty, "system fields")
        let read = try await database.record(for: ada.recordID)
        check(read["born"] as? Date == day && read["raw"] as? Data == Data([1, 2]) && read["height"] as? Double == 1.7, "read back")
        same(read.allKeys().count, 11, "all fields")

        // Two devices
        read["age"] = 37; try await database.save(read)
        ada["name"] = "Other"
        do { try await database.save(ada); check(false, "a conflict was missed") } catch let error as CKError {
            same(error.code, .serverRecordChanged, "conflict"); same(error.serverRecord?["age"] as? Int, 37, "the server's record"); check(error.clientRecord === ada, "the app's record")
        }
        same((try await database.modifyRecords(saving: [ada], deleting: [], savePolicy: .changedKeys).saveResults[ada.recordID]?.get())?["age"] as? Int, 37, "changed keys only")
        let brief = CKRecord(recordType: "Person"); brief["a"] = 1; brief["b"] = 2; try await database.save(brief); brief["a"] = nil
        same((try await database.modifyRecords(saving: [brief], deleting: [], savePolicy: .allKeys).saveResults[brief.recordID]?.get())?.allKeys(), ["b"], "a cleared field goes with all keys"); try await database.deleteRecord(withID: brief.recordID)
        let fresh = CKRecord(recordType: "Person", recordID: ada.recordID)
        do { try await database.save(fresh); check(false, "") } catch CKError.serverRecordChanged {} catch { check(false, "other error \(error)") }
        ada["name"] = "Ada"; try await database.save(ada)

        // Changes
        var token: CKServerChangeToken?, changed: [String] = [], deleted: [String] = []
        func changes(limit: Int = 0, all: Bool = true) -> Bool {
            changed = []; deleted = []; var more = false
            let operation = CKFetchRecordZoneChangesOperation(recordZoneIDs: [zone.zoneID], configurationsByRecordZoneID: [zone.zoneID: .init(previousServerChangeToken: token, resultsLimit: limit)])
            operation.fetchAllChanges = all
            operation.recordWasChangedBlock = { id, result in if result.value != nil { changed.append(id.recordName) } }
            operation.recordWithIDWasDeletedBlock = { id, type in deleted.append(type + " " + id.recordName) }
            operation.recordZoneFetchResultBlock = { _, result in if case .success(let (new, _, coming)) = result { token = new; more = coming } }
            var good = false; operation.fetchRecordZoneChangesResultBlock = { good = $0.error == nil }
            run(operation, on: database); check(good, "changes"); return more
        }
        _ = changes(); same(changed, ["ada"], "first changes"); _ = changes(); same(changed, [], "nothing new")
        let people = (1...5).map { n in let one = CKRecord(recordType: "Person", recordID: .init(recordName: "p\(n)", zoneID: zone.zoneID)); one["age"] = n; one["name"] = "P\(n)"; return one }
        let save = CKModifyRecordsOperation(recordsToSave: people); var each = 0, done: Result<Void, any Error>?
        save.perRecordSaveBlock = { _, result in if result.value != nil { each += 1 } }; save.modifyRecordsResultBlock = { done = $0 }
        run(save, on: database); same(each, 5, "each record"); check(done?.error == nil && done != nil, "all of them")
        check(changes(limit: 2, all: false), "more are coming"); same(changed, ["p1", "p2"], "first page"); check(!changes(limit: 2), "all pages"); same(changed, ["p3", "p4", "p5"], "the rest")
        let data = try NSKeyedArchiver.archivedData(withRootObject: token!, requiringSecureCoding: true)
        same(try NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data), token, "a token in the defaults")

        // What belongs to a record goes with it.
        let note = CKRecord(recordType: "Note", zoneID: zone.zoneID); note["about"] = CKRecord.Reference(record: people[4], action: .deleteSelf); note["text"] = "hi"; try await database.save(note)
        same(try await database.records(matching: CKQuery(recordType: "Note", predicate: NSPredicate(format: "about == %@", people[4].recordID))).matchResults.count, 1, "by reference")
        same(try await database.records(matching: CKQuery(recordType: "Note", predicate: NSPredicate(format: "about == %@", CKRecord.Reference(recordID: people[3].recordID, action: .none)))).matchResults.count, 0, "by another")
        _ = changes(); try await database.deleteRecord(withID: people[4].recordID); _ = changes(); same(deleted, ["Person p5", "Note \(note.recordID.recordName)"], "deleted together")
        same(await code { _ = try await database.record(for: people[4].recordID) }, .unknownItem, "gone")

        // All or nothing
        let good = CKRecord(recordType: "Person", recordID: .init(recordName: "good", zoneID: zone.zoneID)), bad = CKRecord(recordType: "Person", recordID: ada.recordID)
        let mixed = CKModifyRecordsOperation(recordsToSave: [good, bad]); var error: CKError?
        mixed.modifyRecordsResultBlock = { error = $0.error as? CKError }; run(mixed, on: database)
        same(error?.code, .partialFailure, "partial failure"); let parts = error?.userInfo[CKPartialErrorsByItemIDKey] as? [AnyHashable: CKError]
        same(parts?[good.recordID]?.code, .batchRequestFailed, "the good one"); same(parts?[ada.recordID]?.code, .serverRecordChanged, "the bad one")
        same(await code { _ = try await database.record(for: good.recordID) }, .unknownItem, "nothing was saved")

        // Queries
        let query = CKQuery(recordType: "Person", predicate: NSPredicate(format: "age > %d AND name BEGINSWITH 'P'", 1)); query.sortDescriptors = [NSSortDescriptor(key: "age", ascending: false)]
        let first = try await database.records(matching: query, inZoneWith: zone.zoneID, desiredKeys: ["name"], resultsLimit: 2)
        same(first.matchResults.map(\.0.recordName), ["p4", "p3"], "sorted, first page"); same(try first.matchResults[0].1.get().allKeys(), ["name"], "desired keys")
        let kept = try NSKeyedUnarchiver.unarchivedObject(ofClass: CKQueryOperation.Cursor.self, from: NSKeyedArchiver.archivedData(withRootObject: first.queryCursor!, requiringSecureCoding: true))
        same(try await database.records(continuingMatchFrom: kept!).matchResults.map(\.0.recordName), ["p2"], "the second page after the app was closed")
        let second = try await database.records(continuingMatchFrom: first.queryCursor!); same(second.matchResults.map(\.0.recordName), ["p2"], "second page"); check(second.queryCursor == nil, "the end")
        let operation = CKQueryOperation(query: query); operation.resultsLimit = 1; var names: [String] = [], cursor: CKQueryOperation.Cursor?
        operation.recordMatchedBlock = { id, _ in names.append(id.recordName) }; operation.queryResultBlock = { cursor = $0.value ?? nil }; run(operation, on: database)
        check(names == ["p4"] && cursor != nil, "query operation")
        same(try await database.records(matching: CKQuery(recordType: "Person", predicate: NSPredicate(format: "creationDate > %@", Date(timeIntervalSinceNow: -100) as NSDate))).matchResults.count, 5, "by date")
        let stopped = CKQueryOperation(query: query); var end: CKError?; stopped.queryResultBlock = { end = $0.error as? CKError }; stopped.cancel(); run(stopped, on: database)
        same(end?.code, .operationCancelled, "cancelled")

        // Files, and the older calls
        let file = folder.appendingPathComponent("a.txt"); try "sound".write(to: file, atomically: true, encoding: .utf8)
        let sound = CKRecord(recordType: "Sound"); sound["audio"] = CKAsset(fileURL: file)
        let back: CKRecord? = await withCheckedContinuation { go in shared.save(sound) { record, _ in go.resume(returning: record) } }
        try FileManager.default.removeItem(at: file)
        same(try String(contentsOf: (back!["audio"] as! CKAsset).fileURL!, encoding: .utf8), "sound", "asset")
        sound["audio"] = CKAsset(fileURL: file); same(await code { try await shared.save(sound) }, .assetFileNotFound, "asset without a file")
        let all: [CKRecord]? = await withCheckedContinuation { go in shared.perform(CKQuery(recordType: "Sound", predicate: NSPredicate(value: true)), inZoneWith: nil) { found, _ in go.resume(returning: found) } }
        same(all?.count, 1, "perform"); same(try await database.records(matching: CKQuery(recordType: "Sound", predicate: NSPredicate(value: true))).matchResults.count, 0, "databases are apart")

        // Several zones at once
        let odd = CKRecordZone.ID(zoneName: "Nowhere")
        let zones = try await database.recordZones(for: [zone.zoneID, odd])
        check(zones[zone.zoneID]?.value?.zoneID == zone.zoneID && (zones[odd]?.error as? CKError)?.code == .zoneNotFound, "zones by identifier")
        for operation in [CKFetchRecordZonesOperation(recordZoneIDs: [zone.zoneID, odd]), .fetchAllRecordZonesOperation()] {
            nonisolated(unsafe) var each: [String: Bool] = [:], end: Result<Void, any Error>?
            operation.perRecordZoneResultBlock = { each[$0.zoneName] = $1.value != nil }; operation.fetchRecordZonesResultBlock = { end = $0 }
            await withCheckedContinuation { done in operation.completionBlock = { done.resume() }; database.add(operation) }
            check(each[zone.zoneID.zoneName] == true && (each["Nowhere"] == false) == (end?.error != nil), "zones by operation")
        }
        let more = try await database.modifyRecordZones(saving: [CKRecordZone(zoneName: "Brief")], deleting: [])
        check(more.saveResults.count == 1, "saving zones")
        _ = try await database.modifyRecordZones(saving: [], deleting: [CKRecordZone.ID(zoneName: "Brief")])
        let me = try await container.userRecordID()
        let mine = try? await database.record(for: me)
        check(mine?.recordType == "Users", "the user's own record")

        // Archives
        let coder = NSKeyedArchiver(requiringSecureCoding: true); read.encodeSystemFields(with: coder); coder.finishEncoding()
        let open = try NSKeyedUnarchiver(forReadingFrom: coder.encodedData), system = CKRecord(coder: open)
        check(system?.recordID == read.recordID && system?.recordChangeTag == read.recordChangeTag && system?.allKeys() == [], "system fields in an archive")

        // Subscriptions and notifications
        let news = CKQuerySubscription(recordType: "Person", predicate: NSPredicate(format: "age > 10"), subscriptionID: "q", options: .firesOnRecordCreation); news.notificationInfo = .init(alertBody: "New", soundName: "default")
        try await database.save(news); try await database.save(CKRecordZoneSubscription(zoneID: zone.zoneID, subscriptionID: "people")); try await database.save(CKDatabaseSubscription(subscriptionID: "all"))
        let gone = try await database.modifySubscriptions(saving: [], deleting: ["all"])
        check(gone.deleteResults.count == 1, "deleting subscriptions")
        for operation in [CKFetchSubscriptionsOperation(subscriptionIDs: ["people", "none"]), .fetchAllSubscriptionsOperation()] {
            nonisolated(unsafe) var each: [String: Bool] = [:]
            operation.perSubscriptionResultBlock = { id, result in each[id] = result.value != nil; if let e = result.error { check((e as? CKError)?.code == .unknownItem, "which error") } }
            let end: Result<Void, any Error> = await withCheckedContinuation { c in operation.fetchSubscriptionsResultBlock = { c.resume(returning: $0) }; database.add(operation) }
            if operation.subscriptionIDs != nil { same(each, ["people": true, "none": false], "subscriptions by name"); check((end.error as? CKError)?.code == .partialFailure, "one is missing") }
            else { same(each, ["people": true, "q": true], "all subscriptions"); check(end.error == nil, "without an error") }
        }
        let push: [AnyHashable: Any] = ["ck": ["cid": "iCloud.x", "fet": ["zid": "People", "zoid": "_me", "sid": "people"]], "aps": ["alert": "Hi"]]
        same(CKRecordZoneNotification(fromRemoteNotificationDictionary: push)?.recordZoneID?.zoneName, "People", "zone notification"); same(CKRecordZoneNotification(fromRemoteNotificationDictionary: push)?.databaseScope, .private, "its database"); same(CKNotification(fromRemoteNotificationDictionary: push)?.alertBody, "Hi", "its alert")
        let worded = CKNotification(fromRemoteNotificationDictionary: ["ck": ["fet": [:]], "aps": ["alert": ["title-loc-key": "NEWS", "title-loc-args": ["Ann"], "loc-key": "TEXT"], "badge": 3, "sound": "ping"]])
        check(worded?.titleLocalizationKey == "NEWS" && worded?.titleLocalizationArgs == ["Ann"] && worded?.alertLocalizationKey == "TEXT" && worded?.badge == 3 && worded?.soundName == "ping" && worded?.alertBody == nil, "what a push says by its keys")
        check(CKQueryNotification(fromRemoteNotificationDictionary: push) == nil && CKNotification(fromRemoteNotificationDictionary: [:]) == nil, "other notifications")
        try await Task.sleep(nanoseconds: 300_000_000)  // the file is written in the background
        finish("  with an account")
    }
}
extension Result {
    var value: Success? { try? get() }
    var error: Failure? { if case .failure(let error) = self { error } else { nil } }
}
