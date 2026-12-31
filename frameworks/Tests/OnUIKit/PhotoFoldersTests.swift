import Foundation
import Photos
import UIKit

// Folders of albums: made, filled, put in order and deleted
@main struct PhotoFoldersTests {
  @MainActor static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("photo-folders-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); setenv("SIM_PHOTOS", folder.path, 1)
    // Written before there were folders
    try Data(#"{"favorites":[],"albums":{"old":{"title":"Old","assets":[]}}}"#.utf8).write(to: folder.appendingPathComponent(".tapsim-photos.json"))
    let library = PHPhotoLibrary.shared()
    let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite); same(status, .authorized, "allowed")
    func names(_ r: PHFetchResult<PHCollection>) -> [String] { (0..<r.count).map { r[$0] }.map { $0.localizedTitle ?? "" } }
    func top() -> [String] { names(PHCollection.fetchTopLevelUserCollections(with: nil)).sorted() }
    same(top(), ["Old"], "albums from before")

    try library.performChangesAndWait {
      let trip = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Trip"), home = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Home")
      let inner = PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle: "Inner")
      let year = PHCollectionListChangeRequest.creationRequestForCollectionList(withTitle: "2026")
      year.addChildCollections([trip.placeholderForCreatedAssetCollection, home.placeholderForCreatedAssetCollection, inner.placeholderForCreatedCollectionList] as NSArray)
    }
    same(top(), ["2026", "Old"], "what is in a folder isn't at the top")
    let lists = PHCollectionList.fetchCollectionLists(with: .folder, subtype: .any, options: nil); same(lists.count, 2, "folders")
    let year = lists.firstObject!; same(year.localizedTitle, "2026", "its title"); same(year.collectionListType, .folder, "its type"); check(year.canContainCollections && !year.canContainAssets, "what it holds")
    let children = PHCollection.fetchCollections(in: year, options: nil); same(names(children), ["Trip", "Home", "Inner"], "in order")
    same(PHCollectionList.fetchCollectionListsContaining(children[0], options: nil).firstObject?.localIdentifier, year.localIdentifier, "the folder of an album")
    same(PHCollectionList.fetchCollectionLists(withLocalIdentifiers: [year.localIdentifier, "none"], options: nil).count, 1, "by identifier")

    try library.performChangesAndWait {
      let change = PHCollectionListChangeRequest(for: year, childCollections: children)!
      change.title = "Year"; change.moveChildCollections(at: IndexSet(integer: 2), to: 0); change.removeChildCollections(at: IndexSet(integer: 1))
    }
    let now = PHCollectionList.fetchCollectionLists(withLocalIdentifiers: [year.localIdentifier], options: nil).firstObject!
    same(now.localizedTitle, "Year", "renamed"); same(names(PHCollection.fetchCollections(in: now, options: nil)), ["Inner", "Home"], "moved and taken out"); same(top(), ["Old", "Trip", "Year"], "back at the top")

    let inner = lists.lastObject!
    try library.performChangesAndWait { PHCollectionListChangeRequest(for: inner)!.addChildCollections([children[0]] as NSArray) }
    try library.performChangesAndWait { PHAssetCollectionChangeRequest.deleteAssetCollections([children[1]] as NSArray) }
    same(names(PHCollection.fetchCollections(in: now, options: nil)), ["Inner"], "a deleted album leaves its folder")
    try library.performChangesAndWait { PHCollectionListChangeRequest.deleteCollectionLists([inner] as NSArray) }
    same(top(), ["Old", "Trip", "Year"], "its albums stay"); check(PHCollectionListChangeRequest(for: inner) == nil, "no change to what is gone")
    finish("Photo folders")
  }
}
