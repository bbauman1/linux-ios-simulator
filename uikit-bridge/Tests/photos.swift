import Photos
import PhotosUI
import UIKit

// The photo library and its pickers
@_silgen_name("tapsim_on_question") func onQuestion(_ handler: (@convention(c) (UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>, UnsafePointer<CChar>) -> Void)?)
@_silgen_name("tapsim_answer_question") func answerQuestion(_ identifier: UnsafePointer<CChar>, _ allowed: Int32)
@main struct Test {
    // Nobody is here to answer the question for access.
    @MainActor static func main() { setenv("SIM_PHOTOS_ACCESS", "allow", 1); UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self)) }
}
class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = Page(); window!.makeKeyAndVisible(); return true
    }
}
final class Watcher: NSObject, PHPhotoLibraryChangeObserver {
    var changes: [PHChange] = []
    func photoLibraryDidChange(_ changeInstance: PHChange) { DispatchQueue.main.sync { changes.append(changeInstance) } }
}
class Page: UIViewController, PHPickerViewControllerDelegate, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
    var failures = 0, results: [PHPickerResult]?, info: [UIImagePickerController.InfoKey: Any]?
    func check(_ name: String, _ ok: Bool, _ detail: Any = "") { if !ok { failures += 1; print("FAILED \(name) \(detail)") } }
    func until(_ what: () -> Bool) async { for _ in 0..<100 { if what() { return }; try? await Task.sleep(nanoseconds: 30_000_000) } }
    func picker(_ picker: PHPickerViewController, didFinishPicking results: [PHPickerResult]) { self.results = results; picker.dismiss(animated: false) }
    func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) { self.info = info; picker.dismiss(animated: false) }
    override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); if results == nil && info == nil && !started { started = true; Task { await run() } } }
    var started = false
    func grid(_ v: UIView) -> UICollectionView? { v as? UICollectionView ?? v.subviews.lazy.compactMap { self.grid($0) }.first }

    func run() async {
        check("not asked", PHPhotoLibrary.authorizationStatus(for: .readWrite) == .notDetermined && PHAsset.fetchAssets(with: nil).count == 0)
        onQuestion { id, _, _, _, _ in answerQuestion(id, 1) }  // the user allows it
        let status = await PHPhotoLibrary.requestAuthorization(for: .readWrite); check("asked", status == .authorized && PHPhotoLibrary.authorizationStatus() == .authorized, status)

        // Fetching
        let all = PHAsset.fetchAssets(with: .image, options: nil)
        check("all", all.count == 8 && all.countOfAssets(with: .image) == 8 && PHAsset.fetchAssets(with: .video, options: nil).count == 0, all.count)
        check("oldest first", all.firstObject!.creationDate! < all.lastObject!.creationDate!)
        let options = PHFetchOptions(); options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]; options.fetchLimit = 3
        options.predicate = NSPredicate(format: "mediaType == %d AND pixelWidth > %d", PHAssetMediaType.image.rawValue, 1000)
        let some = PHAsset.fetchAssets(with: options); var seen: [Int] = []
        some.enumerateObjects { a, i, stop in seen.append(a.pixelWidth); if i == 1 { stop.pointee = true } }
        check("options", some.count == 3 && seen == [1200, 1200] && some[0].creationDate! > some[1].creationDate!, seen)
        check("identifier", PHAsset.fetchAssets(withLocalIdentifiers: [some[0].localIdentifier], options: nil).firstObject == some[0])

        // Pictures
        let first = some[0]
        let small = await withCheckedContinuation { c in PHImageManager.default().requestImage(for: first, targetSize: CGSize(width: 300, height: 300), contentMode: .aspectFill, options: nil) { i, info in nonisolated(unsafe) let i = i; c.resume(returning: i) } }
        check("fills", small?.size == CGSize(width: 400, height: 300), small?.size as Any)
        let now = PHImageRequestOptions(); now.isSynchronous = true; var whole: CGSize?
        PHImageManager.default().requestImage(for: first, targetSize: PHImageManagerMaximumSize, contentMode: .default, options: now) { i, _ in whole = i?.size }
        check("whole, at once", whole == CGSize(width: 1200, height: 900), whole as Any)
        var data: Data?, type: String?
        PHImageManager.default().requestImageDataAndOrientation(for: first, options: now) { d, t, _, _ in data = d; type = t }
        check("data", data.flatMap { UIImage(data: $0) } != nil && type == "public.png", type as Any)
        var late = false; let id = PHImageManager.default().requestImage(for: first, targetSize: CGSize(width: 77, height: 77), contentMode: .aspectFit, options: nil) { _, _ in late = true }
        PHImageManager.default().cancelImageRequest(id)

        // Changes
        let watcher = Watcher(); PHPhotoLibrary.shared().register(watcher)
        let start = PHPhotoLibrary.shared().currentChangeToken
        let red = UIGraphicsImageRenderer(size: CGSize(width: 30, height: 20)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 30, height: 20)) }
        var new: String?, album: String?
        do {
            try PHPhotoLibrary.shared().performChangesAndWait {
                let r = PHAssetChangeRequest.creationRequestForAsset(from: red); r.isFavorite = true; new = r.placeholderForCreatedAsset?.localIdentifier
                let a = PHAssetCollectionChangeRequest.creationRequestForAssetCollection(withTitle: "Mine"); a.addAssets([r.placeholderForCreatedAsset!] as NSArray); album = a.placeholderForCreatedAssetCollection.localIdentifier
            }
        } catch { check("saving", false, error) }
        let made = PHAsset.fetchAssets(withLocalIdentifiers: [new!], options: nil).firstObject
        check("saved", made?.isFavorite == true && PHAsset.fetchAssets(with: nil).count == 9, made as Any)
        let mine = PHAssetCollection.fetchAssetCollections(withLocalIdentifiers: [album!], options: nil).firstObject
        check("album", mine?.localizedTitle == "Mine" && mine.map { PHAsset.fetchAssets(in: $0, options: nil).firstObject == made } == true, mine as Any)
        let favorites = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumFavorites, options: nil).firstObject!
        check("favorites", favorites.estimatedAssetCount == 1)
        await until { !watcher.changes.isEmpty }
        let details = watcher.changes.first?.changeDetails(for: all)
        check("told", details?.insertedObjects == [made!] && details?.fetchResultAfterChanges.count == 9 && details?.removedIndexes?.isEmpty == true, details as Any)
        do {
            // A token can be kept and read again in a later run.
            let kept = try NSKeyedUnarchiver.unarchivedObject(ofClass: PHPersistentChangeToken.self, from: NSKeyedArchiver.archivedData(withRootObject: start, requiringSecureCoding: true))
            check("token", kept == start && kept != PHPhotoLibrary.shared().currentChangeToken, kept as Any)
            let since = Array(try PHPhotoLibrary.shared().fetchPersistentChanges(since: kept!))
            let pictures = try since.first?.changeDetails(for: .asset), albums = try since.first?.changeDetails(for: .assetCollection)
            check("history", since.count == 1 && pictures?.insertedLocalIdentifiers == [new!] && pictures?.deletedLocalIdentifiers == [] && albums?.insertedLocalIdentifiers == [album!], since)
            check("nothing new", Array(try PHPhotoLibrary.shared().fetchPersistentChanges(since: since[0].changeToken)).isEmpty)
        } catch { check("history", false, error) }
        do { try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest.deleteAssets([made!] as NSArray) } } catch { check("deleting", false, error) }
        check("deleted", PHAsset.fetchAssets(with: nil).count == 8 && favorites.estimatedAssetCount == 0)
        check("cancelled", !late)

        // Editing: the app writes a new picture, which takes the place of the old one
        let input = await withCheckedContinuation { c in first.requestContentEditingInput(with: nil) { i, _ in nonisolated(unsafe) let i = i; c.resume(returning: i) } }
        check("to edit", input?.fullSizeImageURL != nil && input?.displaySizeImage != nil && input?.fullSizeImageOrientation == 1)
        if let input {
            nonisolated(unsafe) let output = PHContentEditingOutput(contentEditingInput: input)
            output.adjustmentData = PHAdjustmentData(formatIdentifier: "red", formatVersion: "1", data: Data())
            do {
                try red.jpegData(compressionQuality: 1)!.write(to: output.renderedContentURL)
                nonisolated(unsafe) let asset = first
                try await PHPhotoLibrary.shared().performChanges { PHAssetChangeRequest(for: asset).contentEditingOutput = output }
            } catch { check("editing", false, error) }
            let now = PHAsset.fetchAssets(withLocalIdentifiers: [first.localIdentifier], options: nil).firstObject
            check("edited", now?.pixelWidth == Int(30 * red.scale) && PHAsset.fetchAssets(with: nil).count == 8, now?.pixelWidth as Any)
        }

        // Apple's new picker
        var c = PHPickerConfiguration(photoLibrary: .shared()); c.filter = .images; c.selectionLimit = 2
        let p = PHPickerViewController(configuration: c); p.delegate = self
        present(p, animated: false); try? await Task.sleep(nanoseconds: 300_000_000)
        if let g = grid(p.view) {
            check("picker's pictures", g.numberOfItems(inSection: 0) == 8 && g.visibleCells.count == 8, g.visibleCells.count)
            for i in [1, 2, 3] { p.collectionView(g, didSelectItemAt: IndexPath(item: i, section: 0)) }
            let item = (p.view.subviews.compactMap { $0 as? UINavigationBar }.first)?.items?.first; check("chosen", item?.title == "2 Photos Selected", item?.title as Any)
            if let b = item?.rightBarButtonItem { UIApplication.shared.sendAction(b.action!, to: b.target, from: b, for: nil) }
        } else { check("picker's grid", false) }
        check("results", results?.count == 2 && results?[0].assetIdentifier != nil && results?[0].itemProvider.canLoadObject(ofClass: UIImage.self) == true, results as Any)
        if let provider = results?.first?.itemProvider {
            let image: UIImage? = await withCheckedContinuation { c in provider.loadObject(ofClass: UIImage.self) { o, _ in nonisolated(unsafe) let i = o as? UIImage; c.resume(returning: i) } }
            check("picked", image.map { max($0.size.width, $0.size.height) } == 1200, image as Any)
        }
        try? await Task.sleep(nanoseconds: 300_000_000)

        // The old one shows the same library
        let old = UIImagePickerController(); old.delegate = self
        old.imageExportPreset = .current; old.videoExportPreset = "passthrough"
        check("export presets are kept", old.imageExportPreset == .current && old.videoExportPreset == "passthrough")
        present(old, animated: false); try? await Task.sleep(nanoseconds: 300_000_000)
        if let g = grid(old.view) { check("old picker", g.numberOfItems(inSection: 0) == 8, g.numberOfItems(inSection: 0)); g.delegate?.collectionView?(g, didSelectItemAt: IndexPath(item: 0, section: 0)) } else { check("old picker's grid", false) }
        check("old picker's image", info?[.originalImage] is UIImage)
        print(failures == 0 ? "photos: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
