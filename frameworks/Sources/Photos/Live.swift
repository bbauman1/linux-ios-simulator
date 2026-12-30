import UIKit

// Live Photos show as their still picture: the library has none, and apps can make them from files.

public let PHLivePhotoInfoErrorKey = "PHLivePhotoInfoErrorKey", PHLivePhotoInfoIsDegradedKey = "PHLivePhotoInfoIsDegradedKey", PHLivePhotoInfoCancelledKey = "PHLivePhotoInfoCancelledKey"
public typealias PHLivePhotoRequestID = Int32
public let PHLivePhotoRequestIDInvalid: PHLivePhotoRequestID = 0
open class PHLivePhoto: NSObject, @unchecked Sendable {
  /// The still picture, for PHLivePhotoView.
  public let _still: UIImage
  open var size: CGSize { CGSize(width: _still.size.width * _still.scale, height: _still.size.height * _still.scale) }
  init(_ still: UIImage) { _still = still }
  @discardableResult open class func request(withResourceFileURLs urls: [URL], placeholderImage: UIImage?, targetSize: CGSize, contentMode: PHImageContentMode,
                                             resultHandler: @escaping (PHLivePhoto?, [AnyHashable: Any]) -> Void) -> PHLivePhotoRequestID {
    let still = urls.lazy.compactMap { UIImage(contentsOfFile: $0.path) }.first
    DispatchQueue.main.async { resultHandler(still.map(PHLivePhoto.init), still == nil ? [PHLivePhotoInfoErrorKey: NSError(domain: "PHPhotosErrorDomain", code: 3302)] : [:]) }
    return 1
  }
  open class func cancelRequest(withRequestID id: PHLivePhotoRequestID) {}
}
