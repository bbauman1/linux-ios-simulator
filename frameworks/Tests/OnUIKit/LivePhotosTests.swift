import AVFoundation
import CoreImage
import Foundation
import ImageIO
import Photos
import PhotosUI
import UIKit

// Live Photos in the library: saved, listed, shown, played, edited and deleted
@main struct LivePhotosTests {
  @MainActor static func main() async throws {
    let folder = FileManager.default.temporaryDirectory.appendingPathComponent("live-photos-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    let store = folder.appendingPathComponent("store"); try FileManager.default.createDirectory(at: store, withIntermediateDirectories: true); setenv("SIM_PHOTOS", store.path, 1)
    let library = PHPhotoLibrary.shared(), status = await PHPhotoLibrary.requestAuthorization(for: .readWrite); same(status, .authorized, "allowed")

    // A blue picture of 320 by 240, and a red film of 2 seconds with a tone
    let picture = folder.appendingPathComponent("a.jpg"), film = folder.appendingPathComponent("b.mov")
    let c = CGContext(data: nil, width: 320, height: 240, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    c.setFillColor(red: 0, green: 0, blue: 1, alpha: 1); c.fill(CGRect(x: 0, y: 0, width: 320, height: 240))
    try UIImage(cgImage: c.makeImage()!).jpegData(compressionQuality: 1)!.write(to: picture)
    let make = Process(); make.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    make.arguments = ["ffmpeg", "-v", "error", "-f", "lavfi", "-i", "color=red:s=160x120:r=10:d=2", "-f", "lavfi", "-i", "sine=440:d=2", "-pix_fmt", "yuv420p", "-c:a", "aac", film.path]
    try make.run(); make.waitUntilExit()

    check(PHAssetCreationRequest.supportsAssetResourceTypes([1, 9]) && !PHAssetCreationRequest.supportsAssetResourceTypes([9]), "kinds that go together")
    nonisolated(unsafe) var id = ""
    try library.performChangesAndWait {
      let r = PHAssetCreationRequest.forAsset()
      r.addResource(with: .photo, fileURL: picture, options: nil); r.addResource(with: .pairedVideo, fileURL: film, options: nil)
      id = r.placeholderForCreatedAsset!.localIdentifier
    }
    let all = PHAsset.fetchAssets(with: nil); same(all.count, 1, "one asset, not two")
    let asset = all.firstObject!; same(asset.localIdentifier, id, "its identifier"); same(asset.mediaType, .image, "a picture"); same(asset.mediaSubtypes, .photoLive, "a live one"); same(asset.playbackStyle, .livePhoto, "how it plays")
    let live = PHFetchOptions(); live.predicate = NSPredicate(format: "(mediaSubtypes & %d) != 0", PHAssetMediaSubtype.photoLive.rawValue)
    same(PHAsset.fetchAssets(with: live).count, 1, "found by its kind")
    let album = PHAssetCollection.fetchAssetCollections(with: .smartAlbum, subtype: .smartAlbumLivePhotos, options: nil).firstObject!; same(PHAsset.fetchAssets(in: album, options: nil).count, 1, "in the album of Live Photos")
    same(PHAssetResource.assetResources(for: asset).map(\.type), [.photo, .pairedVideo], "its two files")
    check(PHPickerFilter.livePhotos._accepts(_PhotoLibrary.shared.assets()[0]), "the picker's filter")

    func photo(_ a: PHAsset, _ side: CGFloat) async -> PHLivePhoto? {
      await withCheckedContinuation { c in PHImageManager.default().requestLivePhoto(for: a, targetSize: CGSize(width: side, height: side), contentMode: .aspectFit, options: nil) { p, _ in c.resume(returning: p) } }
    }
    let shown = await photo(asset, 160); same(shown?.size, CGSize(width: 160, height: 120), "as small as asked for"); check(shown?._film != nil, "with its film")
    let provider = _PhotoLibrary.shared.assets()[0].itemProvider()
    check(provider.hasItemConformingToTypeIdentifier(UTType.livePhoto.identifier) && provider.canLoadObject(ofClass: PHLivePhoto.self), "offered by a picker")
    let picked: PHLivePhoto? = await withCheckedContinuation { c in _ = provider.loadObject(ofClass: PHLivePhoto.self) { p, _ in c.resume(returning: p as? PHLivePhoto) } }
    same(picked?.size, CGSize(width: 320, height: 240), "and picked")
    let moved: PHLivePhoto? = await withCheckedContinuation { c in _ = provider.loadTransferable(type: PHLivePhoto.self) { c.resume(returning: try? $0.get()) } }
    check(moved?._film != nil, "as a Transferable")

    // Playing
    final class Ear: NSObject, PHLivePhotoViewDelegate {
      var heard: [String] = []
      func livePhotoView(_ v: PHLivePhotoView, willBeginPlaybackWith s: PHLivePhotoViewPlaybackStyle) { heard.append("begin \(s)") }
      func livePhotoView(_ v: PHLivePhotoView, didEndPlaybackWith s: PHLivePhotoViewPlaybackStyle) { heard.append("end \(s)") }
    }
    let view = PHLivePhotoView(frame: CGRect(x: 0, y: 0, width: 160, height: 120)), ear = Ear()
    view.delegate = ear; view.livePhoto = shown; view.isMuted = true
    view.startPlayback(with: .hint); same(ear.heard, ["begin hint"], "a hint begins")
    try await Task.sleep(for: .seconds(1.3)); same(ear.heard, ["begin hint", "end hint"], "and ends")
    view.startPlayback(with: .full); view.startPlayback(with: .full); view.stopPlayback(); same(ear.heard.suffix(2), ["begin full", "end full"], "once, and stopped")

    // Editing: every frame loses its red and gets green instead
    let input: PHContentEditingInput? = await withCheckedContinuation { c in asset.requestContentEditingInput(with: nil) { i, _ in c.resume(returning: i) } }
    check(input?.livePhoto != nil && input?.audiovisualAsset != nil, "what there is to edit")
    let context = PHLivePhotoEditingContext(livePhotoEditingInput: input!)!
    same(context.fullSizeImage.extent.size, CGSize(width: 320, height: 240), "its picture"); check(abs(context.duration.seconds - 2) < 0.15, "its length")
    final class Seen: @unchecked Sendable { let lock = NSLock(); var photos = 0, frames = 0 }
    let seen = Seen()
    context.frameProcessor = { frame, _ in
      seen.lock.withLock { if frame.type == .photo { seen.photos += 1 } else { seen.frames += 1 } }
      return CIImage(color: CIColor(red: 0, green: 1, blue: 0)).cropped(to: frame.image.extent)
    }
    context.audioVolume = 0.5
    let small: PHLivePhoto? = await withCheckedContinuation { c in context.prepareLivePhotoForPlayback(withTargetSize: CGSize(width: 100, height: 100), options: nil) { p, _ in c.resume(returning: p) } }
    same(small?.size, CGSize(width: 100, height: 75), "a small one to look at"); check(seen.photos == 1 && seen.frames >= 18, "each frame once: \(seen.photos), \(seen.frames)")
    let output = PHContentEditingOutput(contentEditingInput: input!); check((try? output.renderedContentURL(for: output.defaultRenderedContentType!)) == output.renderedContentURL && (try? output.renderedContentURL(for: .pdf)) == nil, "a place for each kind")
    let saved: Bool = await withCheckedContinuation { c in context.saveLivePhoto(to: output, options: nil) { ok, _ in c.resume(returning: ok) } }; check(saved, "saved")
    output.adjustmentData = PHAdjustmentData(formatIdentifier: "test", formatVersion: "1", data: Data())
    try library.performChangesAndWait { PHAssetChangeRequest(for: asset).contentEditingOutput = output }
    func color(_ i: CGImage?) -> [Int] {
      guard let i, let c = CGContext(data: nil, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return [] }
      c.draw(i, in: CGRect(x: 0, y: 0, width: 1, height: 1)); let p = c.data!.assumingMemoryBound(to: UInt8.self); return [Int(p[0]), Int(p[1]), Int(p[2])]
    }
    let new = _PhotoLibrary.shared.assets(); same(new.count, 1, "still one"); check(new[0].film != nil, "still live")
    let a = color(new[0].image()), stills = AVAssetImageGenerator(asset: AVURLAsset(url: new[0].film!)), b = color(try? stills.copyCGImage(at: CMTime(value: 1, timescale: 1), actualTime: nil))
    check(a.count == 3 && a[0] < 30 && a[1] > 200 && a[2] < 30, "the picture is green: \(a)"); check(b.count == 3 && b[0] < 40 && b[1] > 200 && b[2] < 40, "the film is green: \(b)")

    try library.performChangesAndWait { PHAssetChangeRequest.deleteAssets([asset] as NSArray) }
    same(try FileManager.default.contentsOfDirectory(atPath: store.path).filter { !$0.hasPrefix(".") }, [], "both files are deleted")
    finish("LivePhotos")
  }
}
