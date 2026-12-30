import Foundation
import ImageIO
import PhotosUI

@main struct PhotosTests {
    static func main() async throws {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("photos-\(UUID())"), library = _PhotoLibrary.shared
        // Without SIM_PHOTOS there are sample pictures.
        let samples = library.assets()
        check(samples.count == 8 && samples[0].pixelSize == CGSize(width: 900, height: 1200), "sample pictures")
        check(samples.map(\.date) == samples.map(\.date).sorted(by: >), "newest first")
        check(samples[1].image(maxPixelSize: 100).map { max($0.width, $0.height) } == 100, "thumbnail")
        check(library.asset(id: samples[2].id) == samples[2] && library.asset(id: "../x.png") == nil && library.asset(id: "none.png") == nil, "by identifier")

        let film = _PhotoAsset(id: "a.mov", url: folder, type: .quickTimeMovie, date: Date()), picture = samples[0]
        let filters: [(PHPickerFilter, Bool, Bool)] = [(.images, true, false), (.videos, false, true), (.any(of: [.images, .videos]), true, true), (.not(.videos), true, false), (.screenshots, false, false), (.all(of: [.images, .not(.screenshots)]), true, false)]
        check(filters.allSatisfy { $0._accepts(picture) == $1 && $0._accepts(film) == $2 }, "filters")

        let data: Data? = await withCheckedContinuation { next in _ = picture.itemProvider().loadTransferable(type: Data.self) { next.resume(returning: try? $0.get()) } }
        check(data == (try Data(contentsOf: picture.url)), "loading data")

        nonisolated(unsafe) var changes = 0
        let watcher = NotificationCenter.default.addObserver(forName: _PhotoLibrary.didChange, object: nil, queue: nil) { _ in changes += 1 }
        let added = try library.add(data!, type: .png)
        check(library.assets().first == added && library.assets().count == 9, "adding")
        try library.remove(added)
        check(library.assets().count == 8 && changes == 2, "removing")
        NotificationCenter.default.removeObserver(watcher)
        finish("Photos")
    }
}
