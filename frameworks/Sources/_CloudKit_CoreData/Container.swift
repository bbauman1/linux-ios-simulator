@_exported import CloudKit
import CoreData

/// What an app that imports both modules asks its container. The container keeps everything on this computer (see NSPersistentCloudKitContainer),
/// so no object has a record in iCloud yet, as before a first exchange, and nothing can be shared.
extension NSPersistentCloudKitContainer {
  public func record(for managedObjectID: NSManagedObjectID) -> CKRecord? { nil }
  public func records(for managedObjectIDs: [NSManagedObjectID]) -> [NSManagedObjectID: CKRecord] { [:] }
  public func recordID(for managedObjectID: NSManagedObjectID) -> CKRecord.ID? { nil }
  public func recordIDs(for managedObjectIDs: [NSManagedObjectID]) -> [NSManagedObjectID: CKRecord.ID] { [:] }

  public func fetchShares(matching objectIDs: [NSManagedObjectID]) throws -> [NSManagedObjectID: CKShare] { [:] }
  public func fetchShares(in persistentStore: NSPersistentStore? = nil) throws -> [CKShare] { [] }

  private var noAccount: any Error { CKError(.notAuthenticated) }
  public func share(_ managedObjects: [NSManagedObject], to share: CKShare?, completion: @escaping (Set<NSManagedObjectID>?, CKShare?, CKContainer?, (any Error)?) -> Void) { completion(nil, nil, nil, noAccount) }
  public func share(_ managedObjects: [NSManagedObject], to share: CKShare?) async throws -> (Set<NSManagedObjectID>, CKShare, CKContainer) { throw noAccount }
  public func persistUpdatedShare(_ share: CKShare, in persistentStore: NSPersistentStore, completion: ((CKShare?, (any Error)?) -> Void)? = nil) { completion?(nil, noAccount) }
  @discardableResult public func persistUpdatedShare(_ share: CKShare, in persistentStore: NSPersistentStore) async throws -> CKShare { throw noAccount }
  public func purgeObjectsAndRecordsInZone(with zoneID: CKRecordZone.ID, in persistentStore: NSPersistentStore? = nil, completion: ((CKRecordZone.ID?, (any Error)?) -> Void)? = nil) { completion?(nil, noAccount) }
  @discardableResult public func purgeObjectsAndRecordsInZone(with zoneID: CKRecordZone.ID, in persistentStore: NSPersistentStore? = nil) async throws -> CKRecordZone.ID { throw noAccount }
  public func acceptShareInvitations(from metadata: [CKShare.Metadata], into persistentStore: NSPersistentStore, completion: (([CKShare.Metadata]?, (any Error)?) -> Void)? = nil) { completion?(nil, noAccount) }
  @discardableResult public func acceptShareInvitations(from metadata: [CKShare.Metadata], into persistentStore: NSPersistentStore) async throws -> [CKShare.Metadata] { throw noAccount }
  public func fetchParticipants(matching lookupInfos: [CKUserIdentity.LookupInfo], into persistentStore: NSPersistentStore, completion: @escaping ([CKShare.Participant]?, (any Error)?) -> Void) { completion(nil, noAccount) }
  public func fetchParticipants(matching lookupInfos: [CKUserIdentity.LookupInfo], into persistentStore: NSPersistentStore) async throws -> [CKShare.Participant] { throw noAccount }
}
