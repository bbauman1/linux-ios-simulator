import CloudKit
import CoreTransferable
import FoundationAdditions
import Foundation

@main struct Tests {
  static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString); setenv("SIM_ICLOUD", folder.path, 1)
    let container = CKContainer(identifier: "iCloud.shares"), database = container.privateCloudDatabase, zone = CKRecordZone(zoneName: "Walks")
    _ = try await database.save(zone)
    // A whole zone
    let made = CKShare(recordZoneID: zone.zoneID); made[CKShare.SystemFieldKey.title] = "Walks"; made.publicPermission = .readOnly
    check(made.url == nil && made.recordID.recordName == CKRecordNameZoneWideShare && made.recordType == "cloudkit.share", "before it is saved")
    let saved = try await database.modifyRecords(saving: [made], deleting: []).saveResults[made.recordID]?.get() as? CKShare
    check(saved?.url?.host == "www.icloud.com" && made.url == saved?.url, "saved, with a link"); same(saved?.publicPermission, .readOnly, "its permission"); same(saved?[CKShare.SystemFieldKey.title], "Walks", "its title"); same(saved?.allKeys(), ["cloudkit.title"], "only the app's fields")
    guard let again = try await database.record(for: made.recordID) as? CKShare else { return check(false, "fetched as a share") }
    same(again.owner.role, .owner, "the owner"); check(again.owner.userIdentity.userRecordID == Store_user && again.currentUserParticipant === again.owner, "is the user")
    // People
    let friend = try await container.shareParticipant(forEmailAddress: "friend@example.com"); friend.permission = .readWrite; again.addParticipant(friend); again.addParticipant(friend); again.publicPermission = .none
    _ = try await database.modifyRecords(saving: [again], deleting: [])
    let third = try await database.record(for: made.recordID) as! CKShare
    same(third.participants.map(\.userIdentity.lookupInfo?.emailAddress), [nil, "friend@example.com"], "a participant is kept"); same(third.participants.last?.permission, .readWrite, "with the permission"); same(third.participants.last?.acceptanceStatus, .pending, "invited"); same(third.publicPermission, .none, "closed to others")
    third.participants.last!.permission = .readOnly; try await database.save(third); same((try await database.record(for: made.recordID) as? CKShare)?.participants.last?.permission, .readOnly, "changed in place")
    third.removeParticipant(friend); third.removeParticipant(third.owner); same(third.participants.count, 1, "removed, but never the owner")
    // The link
    let link = third.url!, metadata = try await container.shareMetadata(for: link); check(metadata.participantRole == .owner && metadata.share.recordID == made.recordID && metadata.containerIdentifier == "iCloud.shares", "what the link leads to")
    do { _ = try await container.shareMetadata(for: URL(string: "https://www.icloud.com/share/none")!); check(false, "no such share") } catch { same((error as? CKError)?.code, .unknownItem, "no such share") }
    // A link that works once
    let guest = CKShare.Participant.oneTimeURLParticipant(); third.addParticipant(guest); let id = guest.participantID; try await database.save(third)
    let once = third.oneTimeURL(for: id); check(once != nil && once != third.url && third.oneTimeURL(for: third.owner.participantID) == nil, "a link for one person")
    same(try await container.shareMetadata(for: once!).share.recordID, made.recordID, "it leads to the same share")
    let fetched = try await database.record(for: made.recordID) as? CKShare
    check(fetched?.participants.contains { $0.participantID == id } == true, "the same ID after fetching"); third.removeParticipant(guest); try await database.save(third)
    // One record and what hangs on it
    let walk = CKRecord(recordType: "Walk", recordID: .init(recordName: "w", zoneID: zone.zoneID)), one = CKShare(rootRecord: walk); same(walk.share?.recordID, one.recordID, "the root knows its share")
    _ = try await database.modifyRecords(saving: [walk, one], deleting: []); same(try await database.record(for: walk.recordID).share?.recordID, one.recordID, "also after saving")
    same(try await container.shareMetadata(for: one.url!).hierarchicalRootRecordID, walk.recordID, "the link leads to the root")
    // Archives
    let coder = NSKeyedArchiver(requiringSecureCoding: true); one.encodeSystemFields(with: coder); coder.finishEncoding(); let back = CKShare(coder: try NSKeyedUnarchiver(forReadingFrom: coder.encodedData)); check(back?.recordID == one.recordID && back?.url == one.url, "in an archive")
    _ = try await database.modifyRecords(saving: [], deleting: [one.recordID]); let alone = try await database.record(for: walk.recordID); check(alone.share == nil, "no longer shared")
    // Not the default zone
    do { try await database.save(CKShare(rootRecord: CKRecord(recordType: "Walk"))); check(false, "the default zone") } catch { same((error as? CKError)?.code, .invalidArguments, "the default zone") }
    let others = try await CKContainer.default().sharedCloudDatabase.allRecordZones(); same(others, [], "nobody shared anything")
    let group = CKRecordZone(zoneName: "Shared as a whole"); try await database.save(group)
    let none = try await database.recordZone(for: group.zoneID).share; check(none == nil, "not shared yet"); _ = try await database.modifyRecords(saving: [CKShare(recordZoneID: group.zoneID)], deleting: [])
    let zoneShare = try await database.recordZone(for: group.zoneID).share; check(zoneShare != nil, "a zone knows its share")
    if let zoneShare { let it = try await database.record(for: zoneShare.recordID); check(it is CKShare, "which is a share") }
    let theirs = CKShare(recordZoneID: group.zoneID); theirs.currentUserParticipant?.permission = .readOnly
    let archiver = NSKeyedArchiver(requiringSecureCoding: true); theirs.encodeSystemFields(with: archiver)
    let kept = CKShare(coder: try NSKeyedUnarchiver(forReadingFrom: archiver.encodedData))
    check(kept?.currentUserParticipant?.permission == .readOnly && kept?.recordID == theirs.recordID, "the user's own permission is kept with the system fields")
    // Shared as a value, by its link
    let sent = NSItemProvider(); sent.register(Walk(name: "new"))
    let bytes: Data? = await withCheckedContinuation { c in _ = sent.loadDataRepresentation(forTypeIdentifier: "public.url") { d, _ in c.resume(returning: d) } }
    let address = bytes.flatMap { URL(dataRepresentation: $0, relativeTo: nil) }; check(address?.host == "www.icloud.com", "a ShareLink gives the link")
    if let address { same(try await container.shareMetadata(for: address).share[CKShare.SystemFieldKey.title], "new", "of the share that was made for it") }
    finish("CloudKit sharing")
  }
  static let Store_user = CKRecord.ID(recordName: "_simulated-user")
}
struct Walk: Transferable {
  let name: String
  static var transferRepresentation: some TransferRepresentation {
    CKShareTransferRepresentation { walk in
      .prepareShare(container: CKContainer(identifier: "iCloud.shares"), allowedSharingOptions: CKAllowedSharingOptions(allowedParticipantPermissionOptions: .any, allowedParticipantAccessOptions: .specifiedRecipientsOnly)) {
        let zone = CKRecordZone(zoneName: walk.name), database = CKContainer(identifier: "iCloud.shares").privateCloudDatabase
        try await database.save(zone)
        let share = CKShare(recordZoneID: zone.zoneID); share[CKShare.SystemFieldKey.title] = walk.name
        _ = try await database.modifyRecords(saving: [share], deleting: []); return share
      }
    }
  }
}
