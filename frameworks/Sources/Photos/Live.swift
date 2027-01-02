import AVFoundation
import CoreImage
import FoundationAdditions
import UIKit

// Live Photos: a picture and a short film. In the library they are two files of one name, see _PhotoAsset.film. Apps can also make one from two files.

public let PHLivePhotoInfoErrorKey = "PHLivePhotoInfoErrorKey", PHLivePhotoInfoIsDegradedKey = "PHLivePhotoInfoIsDegradedKey", PHLivePhotoInfoCancelledKey = "PHLivePhotoInfoCancelledKey"
public typealias PHLivePhotoRequestID = Int32
public let PHLivePhotoRequestIDInvalid: PHLivePhotoRequestID = 0
public final class PHLivePhoto: NSObject, NSCopying, NSItemProviderReading, Transferable, @unchecked Sendable {
  /// The still picture and the film, for PHLivePhotoView.
  public let _still: UIImage, _film: URL?
  public var size: CGSize { CGSize(width: _still.size.width * _still.scale, height: _still.size.height * _still.scale) }
  let files: [URL]
  init(_ still: UIImage, _ f: [URL] = []) { _still = still; files = f; _film = f.first { UTType(filenameExtension: $0.pathExtension)?.conforms(to: .movie) == true } }
  /// A size of zero keeps the picture as it is.
  convenience init?(_ asset: _PhotoAsset, _ size: CGSize, _ mode: PHImageContentMode = .aspectFit) { guard let film = asset.film else { return nil }; self.init(files: [asset.url, film], size, mode) }
  private convenience init?(files: [URL], _ size: CGSize, _ mode: PHImageContentMode) {
    guard let still = files.lazy.compactMap({ UIImage(contentsOfFile: $0.path) }).first else { return nil }
    let w = still.size.width * still.scale, h = still.size.height * still.scale
    let by = size.width > 0 && size.height > 0 && w > 0 && h > 0 ? mode == .aspectFill ? max(size.width / w, size.height / h) : min(size.width / w, size.height / h) : 1
    self.init(by < 1 ? still.preparingThumbnail(of: CGSize(width: (w * by).rounded(), height: (h * by).rounded())) ?? still : still, files)
  }
  @discardableResult public class func request(withResourceFileURLs urls: [URL], placeholderImage: UIImage?, targetSize: CGSize, contentMode: PHImageContentMode,
                                               resultHandler: @escaping (PHLivePhoto?, [AnyHashable: Any]) -> Void) -> PHLivePhotoRequestID {
    let it = PHLivePhoto(files: urls, targetSize, contentMode)
    nonisolated(unsafe) let done = resultHandler
    DispatchQueue.main.async { done(it, it == nil ? [PHLivePhotoInfoErrorKey: PHPhotosError(.invalidResource)] : [:]) }
    return 1
  }
  public class func cancelRequest(withRequestID id: PHLivePhotoRequestID) {}
  public func copy(with zone: NSZone? = nil) -> Any { self }

  public static var readableTypeIdentifiersForItemProvider: [String] { [UTType.livePhoto.identifier] }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> PHLivePhoto {
    guard let it = PHLivePhoto(files: _PhotoAsset.files(ofLivePhoto: data), .zero, .aspectFit) else { throw PHPhotosError(.invalidResource) }
    return it
  }
  public static var transferRepresentation: some TransferRepresentation { DataRepresentation(importedContentType: .livePhoto) { try object(withItemProviderData: $0, typeIdentifier: UTType.livePhoto.identifier) } }
}
open class PHLivePhotoRequestOptions: NSObject, NSCopying, @unchecked Sendable {
  open var version = PHImageRequestOptionsVersion.current, deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic, isNetworkAccessAllowed = false
  open var progressHandler: PHAssetImageProgressHandler?
  open func copy(with zone: NSZone? = nil) -> Any { let o = PHLivePhotoRequestOptions(); o.version = version; o.deliveryMode = deliveryMode; o.isNetworkAccessAllowed = isNetworkAccessAllowed; o.progressHandler = progressHandler; return o }
}
extension PHImageManager {
  @discardableResult public func requestLivePhoto(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode, options: PHLivePhotoRequestOptions?, resultHandler: @escaping (PHLivePhoto?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    nonisolated(unsafe) let done = resultHandler
    let asset = asset.asset
    DispatchQueue.global().async {
      let it = PHLivePhoto(asset, targetSize, contentMode)
      DispatchQueue.main.async { done(it, it == nil ? [PHImageErrorKey: PHPhotosError(.invalidResource)] : [PHImageResultIsDegradedKey: false]) }
    }
    return asset.film == nil ? PHInvalidImageRequestID : 1
  }
}

// MARK: Changing one

public enum PHLivePhotoFrameType: Int, Sendable { case photo, video }
/// The picture, or one frame of the film
public protocol PHLivePhotoFrame {
  var image: CIImage { get }
  var time: CMTime { get }
  var type: PHLivePhotoFrameType { get }
  var renderScale: CGFloat { get }
}
public typealias PHLivePhotoFrameProcessingBlock = (any PHLivePhotoFrame, NSErrorPointer) -> CIImage?
public struct PHLivePhotoEditingOption: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let shouldRenderAtPlaybackTime = Self(rawValue: "PHLivePhotoShouldRenderAtPlaybackTime")
}
public let PHLivePhotoEditingErrorDomain = "PHLivePhotoEditingErrorDomain"
public enum PHLivePhotoEditingErrorCode: Int, Sendable { case unknown, aborted }

open class PHLivePhotoEditingContext: NSObject, @unchecked Sendable {
  private struct Frame: PHLivePhotoFrame { let image: CIImage, time: CMTime, type: PHLivePhotoFrameType, renderScale: CGFloat }
  private let picture: URL, film: AVURLAsset
  private let lock = NSLock()
  private var running: AVAssetExportSession?, isCancelled = false
  public let fullSizeImage: CIImage, duration: CMTime, orientation: CGImagePropertyOrientation
  open var frameProcessor: PHLivePhotoFrameProcessingBlock?
  /// From 0 to 1
  open var audioVolume: Float = 1
  /// Where the film has its mark for the picture, or else the middle of it
  public private(set) lazy var photoTime: CMTime = {
    if let track = film.tracks(withMediaType: .metadata).first, let reader = try? AVAssetReader(asset: film) {
      let output = AVAssetReaderTrackOutput(track: track, outputSettings: nil), notes = AVAssetReaderOutputMetadataAdaptor(assetReaderTrackOutput: output)
      reader.add(output)
      if reader.startReading() { while let group = notes.nextTimedMetadataGroup() { if group.items.contains(where: { $0.identifier?.rawValue == "mdta/com.apple.quicktime.still-image-time" }) { return group.timeRange.start } } }
    }
    return CMTime(value: duration.value / 2, timescale: duration.timescale)
  }()

  public init?(livePhotoEditingInput: PHContentEditingInput) {
    let asset = livePhotoEditingInput.asset.asset
    guard let f = asset.film, let image = CIImage(contentsOf: asset.url) else { return nil }
    picture = asset.url; film = AVURLAsset(url: f); duration = film.duration
    orientation = CGImagePropertyOrientation(rawValue: UInt32(livePhotoEditingInput.fullSizeImageOrientation)) ?? .up
    fullSizeImage = image
  }
  private static let aborted = NSError(domain: PHLivePhotoEditingErrorDomain, code: PHLivePhotoEditingErrorCode.aborted.rawValue)
  private func write(picture to: URL, film toFilm: URL, fitting size: CGSize?) throws {
    lock.withLock { isCancelled = false }
    let upright = fullSizeImage.oriented(orientation), by = size.map { min(1, min($0.width / upright.extent.width, $0.height / upright.extent.height)) } ?? 1
    let small = by < 1 ? upright.transformed(by: CGAffineTransform(scaleX: by, y: by)) : upright
    func change(_ frame: Frame) throws -> CIImage {
      guard let frameProcessor else { return frame.image }
      var problem: NSError?
      guard let image = frameProcessor(frame, &problem) else { throw problem ?? Self.aborted }
      return image
    }
    let still = try change(Frame(image: small, time: photoTime, type: .photo, renderScale: by))
    let type = UTType(filenameExtension: to.pathExtension) ?? .jpeg
    guard let pixels = CIContext().createCGImage(still, from: still.extent.isInfinite ? small.extent : still.extent),
          let target = CGImageDestinationCreateWithURL(to as CFURL, (type == .png ? UTType.png : type == .heic ? .heic : .jpeg).identifier as CFString, 1, nil) else { throw PHPhotosError(.invalidResource) }
    CGImageDestinationAddImage(target, pixels, nil)
    guard CGImageDestinationFinalize(target) else { throw PHPhotosError(.invalidResource) }

    try? FileManager.default.removeItem(at: toFilm)
    guard let session = AVAssetExportSession(asset: film, presetName: size == nil ? AVAssetExportPresetHighestQuality : AVAssetExportPreset960x540) else { throw PHPhotosError(.invalidResource) }
    let problem = Problem()
    if frameProcessor != nil {
      nonisolated(unsafe) let change = change
      session.videoComposition = AVMutableVideoComposition(asset: film) { request in
        do { request.finish(with: try change(Frame(image: request.sourceImage, time: request.compositionTime, type: .video, renderScale: by)), context: nil) } catch { problem.set(error); request.finish(with: error) }
      }
    }
    if audioVolume != 1 {
      let mix = AVMutableAudioMix()
      mix.inputParameters = film.tracks(withMediaType: .audio).map { let p = AVMutableAudioMixInputParameters(track: $0); p.setVolume(audioVolume, at: .zero); return p }
      session.audioMix = mix
    }
    session.outputURL = toFilm; session.outputFileType = .mov
    guard lock.withLock({ if !isCancelled { running = session }; return !isCancelled }) else { throw Self.aborted }
    defer { lock.withLock { running = nil } }
    let done = DispatchSemaphore(value: 0)
    session.exportAsynchronously { done.signal() }
    done.wait()
    if session.status != .completed { throw session.status == .cancelled ? Self.aborted : problem.error ?? session.error ?? PHPhotosError(.invalidResource) }
  }
  /// The first thing that went wrong in an app's own code
  private final class Problem: @unchecked Sendable {
    private let lock = NSLock()
    private var first: (any Error)?
    var error: (any Error)? { lock.withLock { first } }
    func set(_ e: any Error) { lock.withLock { if first == nil { first = e } } }
  }
  open func prepareLivePhotoForPlayback(withTargetSize targetSize: CGSize, options: [PHLivePhotoEditingOption: Any]? = nil, completionHandler: @escaping (PHLivePhoto?, (any Error)?) -> Void) {
    let name = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString), files = [name.appendingPathExtension("jpg"), name.appendingPathExtension("mov")]
    nonisolated(unsafe) let done = completionHandler
    DispatchQueue.global().async {
      var it: PHLivePhoto?, problem: (any Error)?
      do { try self.write(picture: files[0], film: files[1], fitting: targetSize); it = UIImage(contentsOfFile: files[0].path).map { PHLivePhoto($0, files) } } catch { problem = error }
      DispatchQueue.main.async { [it, problem] in done(it, problem) }
    }
  }
  open func saveLivePhoto(to output: PHContentEditingOutput, options: [PHLivePhotoEditingOption: Any]? = nil, completionHandler: @escaping (Bool, (any Error)?) -> Void) {
    nonisolated(unsafe) let done = completionHandler
    DispatchQueue.global().async {
      var problem: (any Error)?
      do { try self.write(picture: output.renderedContentURL, film: output.film, fitting: nil) } catch { problem = error }
      DispatchQueue.main.async { [problem] in done(problem == nil, problem) }
    }
  }
  open func cancel() { lock.withLock { isCancelled = true; running?.cancelExport() } }
}
