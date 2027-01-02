import CloudKit
import CoreData
import _CloudKit_CoreData  // apps get it with the two above

/// What Core Data's container answers about iCloud when nothing has gone there.
@main struct CloudContainerTests {
    static func main() async throws {
        let container = NSPersistentCloudKitContainer(name: "Notes", managedObjectModel: NSManagedObjectModel()), ids: [NSManagedObjectID] = []
        same(container.recordIDs(for: ids).count, 0, "no records"); same(container.records(for: ids).count, 0, "none to read")
        same(try container.fetchShares(matching: ids).count, 0, "no shares"); same(try container.fetchShares(in: nil).count, 0, "none in a store")
        do { _ = try await container.share([], to: nil); check(false, "sharing needs an account") } catch { same((error as? CKError)?.code, .notAuthenticated, "sharing needs an account") }
        finish("Core Data with CloudKit")
    }
}
