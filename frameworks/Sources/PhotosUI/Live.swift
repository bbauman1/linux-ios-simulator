#if canImport(UIKit)
import Photos
import UIKit

public enum PHLivePhotoViewPlaybackStyle: Int, Sendable { case undefined, full, hint }
public struct PHLivePhotoBadgeOptions: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }; public static let overContent = Self(rawValue: 1), liveOff = Self(rawValue: 2) }
@preconcurrency @MainActor public protocol PHLivePhotoViewDelegate: NSObjectProtocol {
  func livePhotoView(_ livePhotoView: PHLivePhotoView, canBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) -> Bool
  func livePhotoView(_ livePhotoView: PHLivePhotoView, willBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle)
  func livePhotoView(_ livePhotoView: PHLivePhotoView, didEndPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle)
}
extension PHLivePhotoViewDelegate {
  public func livePhotoView(_ livePhotoView: PHLivePhotoView, canBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) -> Bool { true }
  public func livePhotoView(_ livePhotoView: PHLivePhotoView, willBeginPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) {}
  public func livePhotoView(_ livePhotoView: PHLivePhotoView, didEndPlaybackWith playbackStyle: PHLivePhotoViewPlaybackStyle) {}
}
/// Shows the still picture. Playing starts and ends at once.
@preconcurrency @MainActor open class PHLivePhotoView: UIView, @unchecked Sendable {
  private let still = UIImageView()
  open weak var delegate: (any PHLivePhotoViewDelegate)?
  open var livePhoto: PHLivePhoto? { didSet { still.image = livePhoto?._still; if still.superview == nil { still.clipsToBounds = true; addSubview(still) }; place() } }
  open var contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1), isMuted = false
  public let playbackGestureRecognizer: UIGestureRecognizer = UILongPressGestureRecognizer()
  open override var contentMode: UIView.ContentMode { didSet { still.contentMode = contentMode } }
  open override var frame: CGRect { didSet { place() } }
  open override var bounds: CGRect { didSet { place() } }
  private func place() { still.frame = CGRect(origin: .zero, size: bounds.size) }
  open func startPlayback(with style: PHLivePhotoViewPlaybackStyle) {
    guard livePhoto != nil, delegate?.livePhotoView(self, canBeginPlaybackWith: style) ?? true else { return }
    delegate?.livePhotoView(self, willBeginPlaybackWith: style); delegate?.livePhotoView(self, didEndPlaybackWith: style)
  }
  open func stopPlayback() {}
  open class func livePhotoBadgeImage(options: PHLivePhotoBadgeOptions = []) -> UIImage { UIImage(systemName: options.contains(.liveOff) ? "livephoto.slash" : "livephoto") ?? UIImage() }
}
extension PHPhotoLibrary {
  /// Lets the person choose more pictures when the app may see only some. Access is to all or none here, so there is nothing to choose.
  @MainActor public func presentLimitedLibraryPicker(from controller: UIViewController) {}
  @MainActor public func presentLimitedLibraryPicker(from controller: UIViewController, completionHandler: @escaping ([String]) -> Void) { completionHandler([]) }
}
#endif
