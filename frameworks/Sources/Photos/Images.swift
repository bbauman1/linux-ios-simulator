@_exported import AVFoundation  // as Apple's Photos does
import FoundationAdditions
import ImageIO
import UIKit
// Pictures and films of assets, in the size that the app wants.

enum Movie {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var known: [_PhotoAsset: (size: CGSize, duration: Double)] = [:]
  static func facts(_ a: _PhotoAsset) -> (size: CGSize, duration: Double) {
    lock.lock(); defer { lock.unlock() }
    if let k = known[a] { return k }
    let film = AVURLAsset(url: a.url), size = film.tracks(withMediaType: .video).first?.naturalSize ?? .zero, r = (size, film.duration.seconds.isFinite ? film.duration.seconds : 0)
    known[a] = r
    return r
  }
}

public typealias PHImageRequestID = Int32
public let PHInvalidImageRequestID: PHImageRequestID = 0
public let PHImageManagerMaximumSize = CGSize(width: -1, height: -1)
public let PHImageResultIsInCloudKey = "PHImageResultIsInCloudKey", PHImageResultIsDegradedKey = "PHImageResultIsDegradedKey", PHImageResultRequestIDKey = "PHImageResultRequestIDKey"
public let PHImageCancelledKey = "PHImageCancelledKey", PHImageErrorKey = "PHImageErrorKey"
public enum PHImageContentMode: Int, Sendable { case aspectFit, aspectFill; public static let `default` = PHImageContentMode.aspectFit }
public enum PHImageRequestOptionsVersion: Int, Sendable { case current, unadjusted, original }
public enum PHImageRequestOptionsDeliveryMode: Int, Sendable { case opportunistic, highQualityFormat, fastFormat }
public enum PHImageRequestOptionsResizeMode: Int, Sendable { case none, fast, exact }
public enum PHVideoRequestOptionsVersion: Int, Sendable { case current, original }
public enum PHVideoRequestOptionsDeliveryMode: Int, Sendable { case automatic, highQualityFormat, mediumQualityFormat, fastFormat }
public typealias PHAssetImageProgressHandler = @Sendable (Double, (any Error)?, UnsafeMutablePointer<ObjCBool>, [AnyHashable: Any]?) -> Void

/// Everything is on this computer and unchanged, so most of these make no difference.
open class PHImageRequestOptions: NSObject, NSCopying, @unchecked Sendable {
  open var version = PHImageRequestOptionsVersion.current, deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic, resizeMode = PHImageRequestOptionsResizeMode.fast
  open var normalizedCropRect = CGRect.zero, isNetworkAccessAllowed = false, isSynchronous = false, allowSecondaryDegradedImage = false, progressHandler: PHAssetImageProgressHandler?
  /// Pictures are decoded for a usual screen, so these only keep what the app set.
  open var preferHDR = false, targetHDRHeadroom: CGFloat = 0
  open func copy(with zone: NSZone? = nil) -> Any { let o = PHImageRequestOptions(); o.preferHDR = preferHDR; o.targetHDRHeadroom = targetHDRHeadroom; o.version = version; o.deliveryMode = deliveryMode; o.resizeMode = resizeMode; o.normalizedCropRect = normalizedCropRect; o.isNetworkAccessAllowed = isNetworkAccessAllowed; o.isSynchronous = isSynchronous; o.progressHandler = progressHandler; return o }
}
open class PHVideoRequestOptions: NSObject, NSCopying, @unchecked Sendable {
  open var version = PHVideoRequestOptionsVersion.current, deliveryMode = PHVideoRequestOptionsDeliveryMode.automatic, isNetworkAccessAllowed = false, progressHandler: PHAssetImageProgressHandler?
  open func copy(with zone: NSZone? = nil) -> Any { let o = PHVideoRequestOptions(); o.version = version; o.deliveryMode = deliveryMode; o.isNetworkAccessAllowed = isNetworkAccessAllowed; return o }
}

open class PHImageManager: NSObject, @unchecked Sendable {
  private static let only = PHImageManager()
  open class func `default`() -> PHImageManager { only }
  private static let queue = DispatchQueue(label: "Photos.images", qos: .userInitiated, attributes: .concurrent), room = DispatchSemaphore(value: 4)
  private let lock = NSLock()
  private var last: PHImageRequestID = 0, open: Set<PHImageRequestID> = []
  fileprivate let cache = NSCache<NSString, UIImage>()
  public override init() { cache.totalCostLimit = 64 << 20 }

  private func begin() -> PHImageRequestID { lock.lock(); defer { lock.unlock() }; last += 1; open.insert(last); return last }
  /// False when the request was cancelled
  private func end(_ id: PHImageRequestID) -> Bool { lock.lock(); defer { lock.unlock() }; return open.remove(id) != nil }
  open func cancelImageRequest(_ requestID: PHImageRequestID) { _ = end(requestID) }

  private static func load(_ a: PHAsset, _ target: CGSize, _ mode: PHImageContentMode, _ o: PHImageRequestOptions?) -> UIImage? {
    let w = CGFloat(a.pixelWidth), h = CGFloat(a.pixelHeight)
    guard w > 0, h > 0 else { return nil }
    let isWhole = target.width <= 0 || target.height <= 0 || o?.resizeMode == PHImageRequestOptionsResizeMode.none
    // Never larger than the original
    let scale = isWhole ? 1 : min(1, mode == .aspectFill ? max(target.width / w, target.height / h) : min(target.width / w, target.height / h))
    let longer = Int((max(w, h) * scale).rounded(.up))
    var picture: CGImage?
    if a.mediaType == .video {
      let g = AVAssetImageGenerator(asset: AVURLAsset(url: a.asset.url)); g.appliesPreferredTrackTransform = true; g.maximumSize = CGSize(width: longer, height: longer)
      picture = try? g.copyCGImage(at: .zero, actualTime: nil)
    } else { picture = a.asset.image(maxPixelSize: longer) }
    if let c = picture, let crop = o?.normalizedCropRect, crop != .zero, o?.resizeMode == .exact { let cw = CGFloat(c.width), ch = CGFloat(c.height); picture = c.cropping(to: CGRect(x: crop.minX * cw, y: crop.minY * ch, width: crop.width * cw, height: crop.height * ch)) ?? c }
    return picture.map { UIImage(cgImage: $0) }
  }
  @discardableResult
  open func requestImage(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode, options: PHImageRequestOptions?, resultHandler: @escaping (UIImage?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    let id = begin(), options = options?.copy() as? PHImageRequestOptions
    let key = "\(asset.localIdentifier) \(asset.asset.date.timeIntervalSince1970) \(targetSize) \(contentMode.rawValue) \(options?.resizeMode.rawValue ?? 1) \(options?.normalizedCropRect ?? .zero)" as NSString
    let answer = { [self] (i: UIImage?) in
      guard end(id) else { return }
      var info: [AnyHashable: Any] = [PHImageResultRequestIDKey: Int(id), PHImageResultIsDegradedKey: false, PHImageResultIsInCloudKey: false]
      if i == nil { info[PHImageErrorKey] = PHPhotosError(.invalidResource) }
      resultHandler(i, info)
    }
    let work = { [self] () -> UIImage? in
      if let i = cache.object(forKey: key) { return i }
      let i = Self.load(asset, targetSize, contentMode, options)
      if let i { cache.setObject(i, forKey: key, cost: Int(i.size.width * i.size.height) * 4) }
      return i
    }
    if options?.isSynchronous == true { answer(work()); return id }
    nonisolated(unsafe) let w = work, a = answer
    Self.queue.async { [self] in
      Self.room.wait(); defer { Self.room.signal() }
      lock.lock(); let isWanted = open.contains(id); lock.unlock()
      guard isWanted else { return }
      nonisolated(unsafe) let i = w()
      DispatchQueue.main.async { a(i) }
    }
    return id
  }
  private func later(_ synchronous: Bool, _ work: @escaping () -> () -> Void) -> PHImageRequestID {
    let id = begin()
    if synchronous { let f = work(); if end(id) { f() }; return id }
    nonisolated(unsafe) let w = work
    Self.queue.async { nonisolated(unsafe) let f = w(); DispatchQueue.main.async { if self.end(id) { f() } } }
    return id
  }
  @discardableResult
  open func requestImageDataAndOrientation(for asset: PHAsset, options: PHImageRequestOptions?, resultHandler: @escaping (Data?, String?, CGImagePropertyOrientation, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    later(options?.isSynchronous == true) {
      let d = asset.mediaType == .image ? try? Data(contentsOf: asset.asset.url) : nil
      var turn = CGImagePropertyOrientation.up
      if let s = CGImageSourceCreateWithURL(asset.asset.url as CFURL, nil), let v = CGImageSourceCopyPropertiesAtIndex(s, 0, nil) as? [String: Any], let n = (v["Orientation"] as? NSNumber)?.uint32Value { turn = CGImagePropertyOrientation(rawValue: n) ?? .up }
      return { resultHandler(d, d == nil ? nil : asset.asset.type.identifier, turn, d == nil ? [PHImageErrorKey: PHPhotosError(.invalidResource)] : [PHImageResultIsDegradedKey: false, "PHImageFileURLKey": asset.asset.url]) }
    }
  }
  @discardableResult
  open func requestImageData(for asset: PHAsset, options: PHImageRequestOptions?, resultHandler: @escaping (Data?, String?, UIImage.Orientation, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    requestImageDataAndOrientation(for: asset, options: options) { d, t, o, i in
      let turn: UIImage.Orientation = switch o { case .up: .up; case .upMirrored: .upMirrored; case .down: .down; case .downMirrored: .downMirrored; case .leftMirrored: .leftMirrored; case .right: .right; case .rightMirrored: .rightMirrored; case .left: .left; @unknown default: .up }
      resultHandler(d, t, turn, i)
    }
  }
  @discardableResult
  open func requestAVAsset(forVideo asset: PHAsset, options: PHVideoRequestOptions?, resultHandler: @escaping (AVAsset?, AVAudioMix?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    later(false) { let f = asset.mediaType == .video ? AVURLAsset(url: asset.asset.url) : nil; return { resultHandler(f, nil, [:]) } }
  }
  @discardableResult
  open func requestPlayerItem(forVideo asset: PHAsset, options: PHVideoRequestOptions?, resultHandler: @escaping (AVPlayerItem?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    requestAVAsset(forVideo: asset, options: options) { a, _, i in resultHandler(a.map { AVPlayerItem(asset: $0) }, i) }
  }
  @discardableResult
  open func requestExportSession(forVideo asset: PHAsset, options: PHVideoRequestOptions?, exportPreset: String, resultHandler: @escaping (AVAssetExportSession?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    requestAVAsset(forVideo: asset, options: options) { a, _, i in resultHandler(a.flatMap { AVAssetExportSession(asset: $0, presetName: exportPreset) }, i) }
  }
}
/// Every manager remembers what it made. This one can make it ahead of time.
open class PHCachingImageManager: PHImageManager, @unchecked Sendable {
  open var allowsCachingHighQualityImages = true
  open func startCachingImages(for assets: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode, options: PHImageRequestOptions?) { for a in assets { requestImage(for: a, targetSize: targetSize, contentMode: contentMode, options: options) { _, _ in } } }
  open func stopCachingImages(for assets: [PHAsset], targetSize: CGSize, contentMode: PHImageContentMode, options: PHImageRequestOptions?) {}
  open func stopCachingImagesForAllAssets() { cache.removeAllObjects() }
}

// MARK: The files of an asset

open class PHAssetResource: NSObject, @unchecked Sendable {
  let url: URL, size: (Int, Int)
  public let type: PHAssetResourceType, assetLocalIdentifier: String, uniformTypeIdentifier: String
  init(_ a: PHAsset) {
    url = a.asset.url; size = (a.pixelWidth, a.pixelHeight); type = a.mediaType == .video ? .video : .photo; assetLocalIdentifier = a.localIdentifier; uniformTypeIdentifier = a.asset.type.identifier
  }
  /// A part of a Live Photo that was put together from files
  init(_ file: URL, _ t: PHAssetResourceType, _ s: CGSize) {
    url = file; size = (Int(s.width), Int(s.height)); type = t; assetLocalIdentifier = ""; uniformTypeIdentifier = (UTType(filenameExtension: file.pathExtension) ?? .data).identifier
  }
  init(film: URL, of a: PHAsset) { url = film; size = (a.pixelWidth, a.pixelHeight); type = .pairedVideo; assetLocalIdentifier = a.localIdentifier; uniformTypeIdentifier = UTType.quickTimeMovie.identifier }
  open var originalFilename: String { url.lastPathComponent }
  open var filename: String? { originalFilename }
  open var pixelWidth: Int { size.0 }
  open var pixelHeight: Int { size.1 }
  open class func assetResources(for asset: PHAsset) -> [PHAssetResource] { [PHAssetResource(asset)] + (asset.asset.film.map { [PHAssetResource(film: $0, of: asset)] } ?? []) }
  open class func assetResources(for livePhoto: PHLivePhoto) -> [PHAssetResource] {
    livePhoto.files.map { file in PHAssetResource(file, UTType(filenameExtension: file.pathExtension)?.conforms(to: .movie) == true ? .pairedVideo : .photo, livePhoto.size) }
  }
}
public typealias PHAssetResourceDataRequestID = Int32
open class PHAssetResourceRequestOptions: NSObject, @unchecked Sendable { open var isNetworkAccessAllowed = false, progressHandler: (@Sendable (Double) -> Void)? }
open class PHAssetResourceManager: NSObject, @unchecked Sendable {
  private static let only = PHAssetResourceManager()
  open class func `default`() -> PHAssetResourceManager { only }
  @discardableResult
  @preconcurrency open func requestData(for resource: PHAssetResource, options: PHAssetResourceRequestOptions?, dataReceivedHandler: @escaping @Sendable (Data) -> Void, completionHandler: @escaping @Sendable ((any Error)?) -> Void) -> PHAssetResourceDataRequestID {
    DispatchQueue.global().async { do { dataReceivedHandler(try Data(contentsOf: resource.url)); completionHandler(nil) } catch { completionHandler(error) } }
    return 1
  }
  @preconcurrency open func writeData(for resource: PHAssetResource, toFile fileURL: URL, options: PHAssetResourceRequestOptions?, completionHandler: @escaping @Sendable ((any Error)?) -> Void) {
    DispatchQueue.global().async { do { try FileManager.default.copyItem(at: resource.url, to: fileURL); completionHandler(nil) } catch { completionHandler(error) } }
  }
  open func writeData(for resource: PHAssetResource, toFile fileURL: URL, options: PHAssetResourceRequestOptions?) async throws { try FileManager.default.copyItem(at: resource.url, to: fileURL) }
  open func cancelDataRequest(_ requestID: PHAssetResourceDataRequestID) {}
}
/// For the picker
public func _filmStill(_ a: _PhotoAsset, _ side: Int) -> CGImage? {
  let g = AVAssetImageGenerator(asset: AVURLAsset(url: a.url)); g.appliesPreferredTrackTransform = true; g.maximumSize = CGSize(width: side, height: side)
  return try? g.copyCGImage(at: .zero, actualTime: nil)
}
