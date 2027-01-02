import AVFoundation
import CoreGraphics
import FoundationAdditions
import ImageIO
import UIKit

// Changing the pictures of the library. An app gets the file, writes a new one and hands that in with a change request.

public typealias PHContentEditingInputRequestID = Int
public let PHContentEditingInputResultIsInCloudKey = "PHContentEditingInputResultIsInCloudKey", PHContentEditingInputCancelledKey = "PHContentEditingInputCancelledKey", PHContentEditingInputErrorKey = "PHContentEditingInputErrorKey"

/// What an app did to a picture, in its own words. The library doesn't keep it.
open class PHAdjustmentData: NSObject, @unchecked Sendable {
  public let formatIdentifier: String, formatVersion: String, data: Data
  public init(formatIdentifier: String, formatVersion: String, data: Data) { self.formatIdentifier = formatIdentifier; self.formatVersion = formatVersion; self.data = data }
}
open class PHContentEditingInputRequestOptions: NSObject, @unchecked Sendable {
  open var canHandleAdjustmentData: (PHAdjustmentData) -> Bool = { _ in false }
  open var isNetworkAccessAllowed = false, progressHandler: ((Double, UnsafeMutablePointer<ObjCBool>) -> Void)?
}
open class PHContentEditingInput: NSObject, @unchecked Sendable {
  let asset: PHAsset
  init(_ a: PHAsset) { asset = a }
  open var mediaType: PHAssetMediaType { asset.mediaType }
  open var mediaSubtypes: PHAssetMediaSubtype { asset.mediaSubtypes }
  open var creationDate: Date? { asset.creationDate }
  open var location: CLLocation? { asset.location }
  open var uniformTypeIdentifier: String? { asset.asset.type.identifier }
  open var contentType: UTType { asset.asset.type }
  open var playbackStyle: PHAssetPlaybackStyle { asset.playbackStyle }
  open var adjustmentData: PHAdjustmentData? { nil }
  public private(set) lazy var livePhoto: PHLivePhoto? = PHLivePhoto(asset.asset, .zero)
  open var fullSizeImageURL: URL? { mediaType == .image ? asset.asset.url : nil }
  open var fullSizeImageOrientation: Int32 {
    guard let url = fullSizeImageURL, let source = CGImageSourceCreateWithURL(url as CFURL, nil), let facts = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] else { return 1 }
    return (facts["Orientation"] as? NSNumber)?.int32Value ?? 1
  }
  public private(set) lazy var displaySizeImage: UIImage? = mediaType == .image ? UIImage(contentsOfFile: asset.asset.url.path) : _filmStill(asset.asset, 1024).map { UIImage(cgImage: $0) }
  open var audiovisualAsset: AVAsset? { mediaType == .video ? AVURLAsset(url: asset.asset.url) : asset.asset.film.map { AVURLAsset(url: $0) } }
}
open class PHContentEditingOutput: NSObject, @unchecked Sendable {
  open var adjustmentData: PHAdjustmentData?
  public private(set) var renderedContentURL: URL
  /// Where the app writes the changed picture as another kind of file. The library then takes that one.
  public func renderedContentURL(for type: UTType) throws -> URL {
    guard let ending = type.preferredFilenameExtension else { throw PHPhotosError(.invalidResource) }
    if defaultRenderedContentType != type { renderedContentURL = renderedContentURL.deletingPathExtension().appendingPathExtension(ending) }
    return renderedContentURL
  }
  open var defaultRenderedContentType: UTType? { UTType(filenameExtension: renderedContentURL.pathExtension) }
  open var supportedRenderedContentTypes: [UTType] { defaultRenderedContentType.map { [$0] } ?? [] }
  /// The changed film of a Live Photo, next to the picture
  var film: URL { renderedContentURL.deletingPathExtension().appendingPathExtension("mov") }
  private init(_ ending: String) { renderedContentURL = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + "." + ending) }
  public convenience init(contentEditingInput: PHContentEditingInput) { self.init(contentEditingInput.asset.asset.url.pathExtension) }
  public convenience init(placeholderForCreatedAsset: PHObjectPlaceholder) { self.init((placeholderForCreatedAsset.localIdentifier as NSString).pathExtension) }
}
extension PHAsset {
  @discardableResult
  public func requestContentEditingInput(with options: PHContentEditingInputRequestOptions?, completionHandler: @escaping (PHContentEditingInput?, [AnyHashable: Any]) -> Void) -> PHContentEditingInputRequestID {
    let there = FileManager.default.isReadableFile(atPath: asset.url.path), input = PHContentEditingInput(self)
    nonisolated(unsafe) let done = completionHandler
    DispatchQueue.main.async { if there { done(input, [:]) } else { done(nil, [PHContentEditingInputErrorKey: PHPhotosError(.invalidResource)]) } }
    return 1
  }
  public func cancelContentEditingInputRequest(_ requestID: PHContentEditingInputRequestID) {}
}
