#if canImport(UIKit)
import AVFoundation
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
/// Shows the still picture, and the film over it while someone presses on it or the app plays it.
@preconcurrency @MainActor open class PHLivePhotoView: UIView, @unchecked Sendable {
  private let still = UIImageView(), film = AVPlayerLayer(), watcher = Watcher()
  private var style = PHLivePhotoViewPlaybackStyle.undefined, length: DispatchWorkItem?
  private lazy var press: UILongPressGestureRecognizer = {
    let g = UILongPressGestureRecognizer(target: watcher, action: #selector(Watcher.pressed(_:))); g.minimumPressDuration = 0.25; return g
  }()
  open weak var delegate: (any PHLivePhotoViewDelegate)?
  open var livePhoto: PHLivePhoto? {
    didSet {
      if oldValue !== livePhoto { stopPlayback() }
      if still.superview == nil { still.clipsToBounds = true; still.contentMode = contentMode; addSubview(still); film.opacity = 0; layer.addSublayer(film); layer.masksToBounds = true; watcher.view = self; addGestureRecognizer(press); isUserInteractionEnabled = true }
      still.image = livePhoto?._still; film.player = nil; place()
    }
  }
  /// The part of the picture that is shown, as on CALayer
  open var contentsRect = CGRect(x: 0, y: 0, width: 1, height: 1) { didSet { still.layer.contentsRect = contentsRect } }
  open var isMuted = false { didSet { film.player?.isMuted = isMuted } }
  open var playbackGestureRecognizer: UIGestureRecognizer { press }
  open override var contentMode: UIView.ContentMode { didSet { still.contentMode = contentMode; place() } }
  open override var frame: CGRect { didSet { place() } }
  open override var bounds: CGRect { didSet { place() } }
  private func place() {
    still.frame = CGRect(origin: .zero, size: bounds.size)
    CATransaction.begin(); CATransaction.setDisableActions(true)
    film.frame = still.frame; film.videoGravity = contentMode == .scaleAspectFill ? .resizeAspectFill : contentMode == .scaleToFill ? .resize : .resizeAspect
    CATransaction.commit()
  }
  /// A hint is the first second of it; the full style plays the film once, with its sound.
  open func startPlayback(with style: PHLivePhotoViewPlaybackStyle) {
    guard self.style == .undefined, style != .undefined, let url = livePhoto?._film, delegate?.livePhotoView(self, canBeginPlaybackWith: style) ?? true else { return }
    delegate?.livePhotoView(self, willBeginPlaybackWith: style)
    self.style = style
    let player = film.player ?? AVPlayer(url: url)
    film.player = player; player.isMuted = isMuted || style == .hint
    NotificationCenter.default.addObserver(watcher, selector: #selector(Watcher.ended(_:)), name: AVPlayerItem.didPlayToEndTimeNotification, object: player.currentItem)
    player.seek(to: .zero); player.play(); film.opacity = 1
    if style == .hint {
      let stop = DispatchWorkItem { [weak self] in MainActor.assumeIsolated { self?.stopPlayback() } }
      length = stop; DispatchQueue.main.asyncAfter(deadline: .now() + 1, execute: stop)
    }
  }
  open func stopPlayback() {
    guard style != .undefined else { return }
    let old = style
    style = .undefined; length?.cancel(); length = nil
    NotificationCenter.default.removeObserver(watcher)
    film.player?.pause(); film.opacity = 0
    delegate?.livePhotoView(self, didEndPlaybackWith: old)
  }
  open class func livePhotoBadgeImage(options: PHLivePhotoBadgeOptions = []) -> UIImage { UIImage(systemName: options.contains(.liveOff) ? "livephoto.slash" : "livephoto") ?? UIImage() }

  /// Hears of presses and of the film's end, so that the view itself gets no methods of Objective-C.
  @MainActor private final class Watcher: NSObject {
    weak var view: PHLivePhotoView?
    @objc func pressed(_ g: UILongPressGestureRecognizer) { if g.state == .began { view?.startPlayback(with: .full) } else if g.state == .ended || g.state == .cancelled { view?.stopPlayback() } }
    @objc func ended(_ n: Notification) { view?.stopPlayback() }
  }
}
extension PHPhotoLibrary {
  /// Lets the person choose more pictures when the app may see only some. Access is to all or none here, so there is nothing to choose.
  @MainActor public func presentLimitedLibraryPicker(from controller: UIViewController) {}
  @MainActor public func presentLimitedLibraryPicker(from controller: UIViewController, completionHandler: @escaping ([String]) -> Void) { completionHandler([]) }
}
#endif
