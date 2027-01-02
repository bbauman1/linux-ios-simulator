import UIKit

// Live Photos show as their still picture: the library has none, and apps can make them from files.

public let PHLivePhotoInfoErrorKey = "PHLivePhotoInfoErrorKey", PHLivePhotoInfoIsDegradedKey = "PHLivePhotoInfoIsDegradedKey", PHLivePhotoInfoCancelledKey = "PHLivePhotoInfoCancelledKey"
public typealias PHLivePhotoRequestID = Int32
public let PHLivePhotoRequestIDInvalid: PHLivePhotoRequestID = 0
open class PHLivePhoto: NSObject, @unchecked Sendable {
  /// The still picture, for PHLivePhotoView.
  public let _still: UIImage
  open var size: CGSize { CGSize(width: _still.size.width * _still.scale, height: _still.size.height * _still.scale) }
  let files: [URL]
  init(_ still: UIImage, _ f: [URL] = []) { _still = still; files = f }
  @discardableResult open class func request(withResourceFileURLs urls: [URL], placeholderImage: UIImage?, targetSize: CGSize, contentMode: PHImageContentMode,
                                             resultHandler: @escaping (PHLivePhoto?, [AnyHashable: Any]) -> Void) -> PHLivePhotoRequestID {
    let still = urls.lazy.compactMap { UIImage(contentsOfFile: $0.path) }.first
    DispatchQueue.main.async { resultHandler(still.map { PHLivePhoto($0, urls) }, still == nil ? [PHLivePhotoInfoErrorKey: NSError(domain: "PHPhotosErrorDomain", code: 3302)] : [:]) }
    return 1
  }
  open class func cancelRequest(withRequestID id: PHLivePhotoRequestID) {}
}
open class PHLivePhotoRequestOptions: NSObject, @unchecked Sendable {
  open var version = PHImageRequestOptionsVersion.current, deliveryMode = PHImageRequestOptionsDeliveryMode.opportunistic, isNetworkAccessAllowed = false
  open var progressHandler: PHAssetImageProgressHandler?
}
extension PHImageManager {
  /// The library has no Live Photos, so none comes.
  @discardableResult public func requestLivePhoto(for asset: PHAsset, targetSize: CGSize, contentMode: PHImageContentMode, options: PHLivePhotoRequestOptions?, resultHandler: @escaping (PHLivePhoto?, [AnyHashable: Any]?) -> Void) -> PHImageRequestID {
    nonisolated(unsafe) let done = resultHandler
    DispatchQueue.main.async { done(nil, [PHImageErrorKey: PHPhotosError(.invalidResource)]) }
    return PHInvalidImageRequestID
  }
}
