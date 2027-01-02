import Foundation
import ImageIO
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

    // What a picture says about itself
    let c = CGContext(data: nil, width: 8, height: 8, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!, data = NSMutableData()
    let to = CGImageDestinationCreateWithData(data as CFMutableData, "public.jpeg" as CFString, 1, nil)!
    let facts: [String: Any] = ["{GPS}": ["Latitude": 33.5, "LatitudeRef": "S", "Longitude": 70.25, "LongitudeRef": "W", "Altitude": 520.0], "{IPTC}": ["Caption/Abstract": "Two dogs", "Keywords": ["dog", "park"]],
      "{Exif}": ["OffsetTimeOriginal": "-03:30"]]
    CGImageDestinationAddImage(to, c.makeImage()!, facts as CFDictionary); CGImageDestinationFinalize(to)
    try library.performChangesAndWait { PHAssetCreationRequest.forAsset().addResource(with: .photo, data: data as Data, options: nil) }
    let options = PHFetchOptions(); options.prefetchAssetExtendedMetadata = true
    let asset = PHAsset.fetchAssets(with: options).firstObject!, about = asset.extendedMetadata
    same(about.caption, "Two dogs", "caption"); same(about.keywords, ["dog", "park"], "keywords"); same(about.timeZone?.secondsFromGMT(), -12600, "time zone"); check(about.originalFilename?.isEmpty == false, "file name")
    check(abs((asset.location?.coordinate.latitude ?? 0) + 33.5) < 1e-4 && abs((asset.location?.coordinate.longitude ?? 0) + 70.25) < 1e-4, "where it was taken: \(asset.location.map { "\($0)" } ?? "nowhere")"); same(asset.location?.altitude.rounded(), 520, "how high")
    finish("Photo folders")
  }
}
