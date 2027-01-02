@_exported import AVFoundation
@_exported import UIKit

// The system's video page, with simpler controls than Apple's: play, a slider, the times, and Done on a full screen.

@MainActor @preconcurrency public protocol AVPlayerViewControllerDelegate: NSObjectProtocol {
  func playerViewController(_ c: AVPlayerViewController, willBeginFullScreenPresentationWithAnimationCoordinator coordinator: any UIViewControllerTransitionCoordinator)
  func playerViewController(_ c: AVPlayerViewController, willEndFullScreenPresentationWithAnimationCoordinator coordinator: any UIViewControllerTransitionCoordinator)
  func playerViewControllerWillStartPictureInPicture(_ c: AVPlayerViewController)
  func playerViewControllerDidStartPictureInPicture(_ c: AVPlayerViewController)
  func playerViewControllerWillStopPictureInPicture(_ c: AVPlayerViewController)
  func playerViewControllerDidStopPictureInPicture(_ c: AVPlayerViewController)
  func playerViewController(_ c: AVPlayerViewController, failedToStartPictureInPictureWithError error: any Error)
  func playerViewControllerShouldAutomaticallyDismissAtPictureInPictureStart(_ c: AVPlayerViewController) -> Bool
  func playerViewController(_ c: AVPlayerViewController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler h: @escaping (Bool) -> Void)
}
extension AVPlayerViewControllerDelegate {
  public func playerViewController(_ c: AVPlayerViewController, willBeginFullScreenPresentationWithAnimationCoordinator coordinator: any UIViewControllerTransitionCoordinator) {}
  public func playerViewController(_ c: AVPlayerViewController, willEndFullScreenPresentationWithAnimationCoordinator coordinator: any UIViewControllerTransitionCoordinator) {}
  public func playerViewControllerWillStartPictureInPicture(_ c: AVPlayerViewController) {}
  public func playerViewControllerDidStartPictureInPicture(_ c: AVPlayerViewController) {}
  public func playerViewControllerWillStopPictureInPicture(_ c: AVPlayerViewController) {}
  public func playerViewControllerDidStopPictureInPicture(_ c: AVPlayerViewController) {}
  public func playerViewController(_ c: AVPlayerViewController, failedToStartPictureInPictureWithError error: any Error) {}
  public func playerViewControllerShouldAutomaticallyDismissAtPictureInPictureStart(_ c: AVPlayerViewController) -> Bool { true }
  public func playerViewController(_ c: AVPlayerViewController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler h: @escaping (Bool) -> Void) { h(true) }
}
private final class Screen: UIView { override class var layerClass: AnyClass { AVPlayerLayer.self } }

@preconcurrency @MainActor open class AVPlayerViewController: UIViewController, @unchecked Sendable {
  open var player: AVPlayer? { didSet { if player !== oldValue { stopWatching(oldValue); if isViewLoaded { connect() } } } }
  open var showsPlaybackControls = true { didSet { if isViewLoaded { showControls(shown) } } }
  open var videoGravity = AVLayerVideoGravity.resizeAspect { didSet { if isViewLoaded { screenLayer?.videoGravity = videoGravity } } }
  open weak var delegate: (any AVPlayerViewControllerDelegate)?
  open var allowsPictureInPicturePlayback = true, canStartPictureInPictureAutomaticallyFromInline = false, updatesNowPlayingInfoCenter = true, entersFullScreenWhenPlaybackBegins = false, exitsFullScreenWhenPlaybackEnds = false
  open var requiresLinearPlayback = false { didSet { slider.isEnabled = !requiresLinearPlayback } }
  open var allowsVideoFrameAnalysis = true, showsTimecodes = false, speeds: [AVPlaybackSpeed] = AVPlaybackSpeed.systemDefaultSpeeds
  open private(set) lazy var contentOverlayView: UIView? = UIView()
  open var isReadyForDisplay: Bool { isViewLoaded && screenLayer?.isReadyForDisplay == true }
  open var videoBounds: CGRect { isViewLoaded ? screenLayer?.videoRect ?? .zero : .zero }

  private let screen = Screen(), controls = UIView(), playButton = UIButton(type: .system), doneButton = UIButton(type: .system), slider = UISlider(), elapsed = UILabel(), left = UILabel()
  private var screenLayer: AVPlayerLayer? { screen.layer as? AVPlayerLayer }
  private var shown = true, observer: Any?, watch: NSKeyValueObservation?, hideRun = 0

  /// Covers the screen unless the app asks for something else, as on iOS.
  public override init(nibName: String?, bundle: Bundle?) { super.init(nibName: nibName, bundle: bundle); modalPresentationStyle = .fullScreen }
  public required init?(coder: NSCoder) { super.init(coder: coder); if modalPresentationStyle == .automatic { modalPresentationStyle = .fullScreen } }

  open override func viewDidLoad() {
    super.viewDidLoad()
    view.backgroundColor = .black
    view.addSubview(screen)
    if let contentOverlayView { contentOverlayView.isUserInteractionEnabled = false; view.addSubview(contentOverlayView) }
    controls.backgroundColor = UIColor(white: 0, alpha: 0.3)
    for v in [playButton, doneButton, slider, elapsed, left] as [UIView] { v.tintColor = .white; controls.addSubview(v) }
    for l in [elapsed, left] { l.font = .monospacedDigitSystemFont(ofSize: 12, weight: .medium); l.textColor = .white }
    left.textAlignment = .right
    doneButton.setImage(UIImage(systemName: "xmark"), for: .normal); doneButton.accessibilityLabel = "Close"
    doneButton.addTarget(self, action: #selector(done), for: .touchUpInside)
    playButton.addTarget(self, action: #selector(playOrPause), for: .touchUpInside)
    slider.addTarget(self, action: #selector(slide), for: .valueChanged)
    slider.isEnabled = !requiresLinearPlayback; slider.accessibilityLabel = "Current position"
    view.addSubview(controls)
    view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped(_:))))
    screenLayer?.videoGravity = videoGravity
    showControls(true)
    connect()
  }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let b = view.bounds, s = view.safeAreaInsets
    screen.frame = b; contentOverlayView?.frame = b; controls.frame = b
    playButton.frame = CGRect(x: b.midX - 30, y: b.midY - 30, width: 60, height: 60)
    doneButton.frame = CGRect(x: s.left + 8, y: s.top + 4, width: 44, height: 44)
    doneButton.isHidden = presentingViewController == nil
    let y = b.height - s.bottom - 40, l = s.left + 16, r = b.width - s.right - 16
    elapsed.frame = CGRect(x: l, y: y, width: 48, height: 28); left.frame = CGRect(x: r - 48, y: y, width: 48, height: 28)
    slider.frame = CGRect(x: l + 52, y: y, width: max(0, r - l - 104), height: 28)
  }
  open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); if isBeingDismissed { player?.pause() } }

  private func stopWatching(_ p: AVPlayer?) { if let observer { p?.removeTimeObserver(observer) }; observer = nil; watch?.invalidate(); watch = nil }
  private func connect() {
    screenLayer?.player = player
    guard let player else { refresh(); return }
    observer = player.addPeriodicTimeObserver(forInterval: CMTime(value: 1, timescale: 4), queue: .main) { [weak self] _ in MainActor.assumeIsolated { self?.refresh() } }
    watch = player.observe(\.timeControlStatus, options: .initial) { [weak self] p, _ in
      DispatchQueue.main.async { guard let self, self.player === p else { return }; self.refresh(); if p.timeControlStatus == .playing { self.hideSoon() } else { self.showControls(true) } }
    }
  }
  private func text(_ s: Double) -> String {
    let t = Int(max(0, s)), rest = String(format: "%02d", t % 60)
    return t >= 3600 ? "\(t / 3600):" + String(format: "%02d", t / 60 % 60) + ":" + rest : String(format: "%02d", t / 60) + ":" + rest
  }
  private func refresh() {
    let playing = player.map { $0.rate != 0 } ?? false
    playButton.setImage(UIImage(systemName: playing ? "pause.fill" : "play.fill", withConfiguration: UIImage.SymbolConfiguration(pointSize: 34))?.withTintColor(.white, renderingMode: .alwaysOriginal), for: .normal)
    playButton.accessibilityLabel = playing ? "Pause" : "Play"
    let now = player?.currentTime().seconds ?? 0, all = player?.currentItem?.duration.seconds ?? .nan
    if all.isFinite, all > 0 { if !slider.isTracking { slider.value = Float(now / all) }; left.text = "-" + text((all - now).rounded(.up)) } else { left.text = "--:--" }
    elapsed.text = text(now)
  }
  private func showControls(_ on: Bool) { shown = on; controls.alpha = on && showsPlaybackControls ? 1 : 0; controls.isUserInteractionEnabled = on && showsPlaybackControls }
  private func hideSoon() {
    hideRun += 1; let mine = hideRun
    DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
      guard let self, hideRun == mine, player?.timeControlStatus == .playing, !slider.isTracking else { return }
      UIView.animate(withDuration: 0.3) { self.showControls(false) }
    }
  }
  @objc private func tapped(_ g: UITapGestureRecognizer) {
    if shown, playButton.frame.insetBy(dx: -8, dy: -8).contains(g.location(in: view)) { return }
    UIView.animate(withDuration: 0.2) { self.showControls(!self.shown) }
    if shown { hideSoon() }
  }
  @objc private func playOrPause() {
    guard let player else { return }
    if player.rate != 0 { player.pause(); return }
    // At the end, play starts again
    if let d = player.currentItem?.duration, d.isNumeric, player.currentTime() >= d { player.seek(to: .zero) }
    player.play()
  }
  @objc private func slide() {
    guard let d = player?.currentItem?.duration, d.isNumeric else { return }
    player?.seek(to: CMTime(seconds: Double(slider.value) * d.seconds, preferredTimescale: 600)); refresh()
  }
  @objc private func done() { dismiss(animated: true) }
}
open class AVPlaybackSpeed: NSObject, @unchecked Sendable {
  public let rate: Float, localizedName: String
  public init(rate: Float, localizedName: String) { self.rate = rate; self.localizedName = localizedName }
  open var localizedNumericName: String { "\(rate)×" }
  public static let systemDefaultSpeeds: [AVPlaybackSpeed] = [(0.5, "Half Speed"), (1, "Normal"), (1.25, "1.25×"), (1.5, "1.5×"), (2, "2×")].map { AVPlaybackSpeed(rate: $0.0, localizedName: $0.1) }
}

@MainActor @preconcurrency public protocol AVPictureInPictureControllerDelegate: NSObjectProtocol {
  func pictureInPictureControllerWillStartPictureInPicture(_ c: AVPictureInPictureController)
  func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController)
  func pictureInPictureController(_ c: AVPictureInPictureController, failedToStartPictureInPictureWithError error: any Error)
  func pictureInPictureControllerWillStopPictureInPicture(_ c: AVPictureInPictureController)
  func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController)
  func pictureInPictureController(_ c: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler h: @escaping (Bool) -> Void)
}
extension AVPictureInPictureControllerDelegate {
  public func pictureInPictureControllerWillStartPictureInPicture(_ c: AVPictureInPictureController) {}
  public func pictureInPictureControllerDidStartPictureInPicture(_ c: AVPictureInPictureController) {}
  public func pictureInPictureController(_ c: AVPictureInPictureController, failedToStartPictureInPictureWithError error: any Error) {}
  public func pictureInPictureControllerWillStopPictureInPicture(_ c: AVPictureInPictureController) {}
  public func pictureInPictureControllerDidStopPictureInPicture(_ c: AVPictureInPictureController) {}
  public func pictureInPictureController(_ c: AVPictureInPictureController, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler h: @escaping (Bool) -> Void) { h(true) }
}
/// Not supported, which apps have to ask first, as on Apple's iPhone simulator.
public protocol AVPictureInPictureSampleBufferPlaybackDelegate: NSObjectProtocol {
  func pictureInPictureController(_ controller: AVPictureInPictureController, setPlaying playing: Bool)
  func pictureInPictureControllerTimeRangeForPlayback(_ controller: AVPictureInPictureController) -> CMTimeRange
  func pictureInPictureControllerIsPlaybackPaused(_ controller: AVPictureInPictureController) -> Bool
  func pictureInPictureController(_ controller: AVPictureInPictureController, didTransitionToRenderSize newRenderSize: CMVideoDimensions)
  func pictureInPictureController(_ controller: AVPictureInPictureController, skipByInterval interval: CMTime, completion: @escaping () -> Void)
  func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ controller: AVPictureInPictureController) -> Bool
}
extension AVPictureInPictureSampleBufferPlaybackDelegate {
  public func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ controller: AVPictureInPictureController) -> Bool { false }
}
@preconcurrency @MainActor open class AVPictureInPictureVideoCallViewController: UIViewController, @unchecked Sendable {}
@MainActor @preconcurrency open class AVPictureInPictureController: NSObject, @unchecked Sendable {
  nonisolated open class func isPictureInPictureSupported() -> Bool { false }
  /// What the small window shows.
  public class ContentSource: NSObject {
    public private(set) var playerLayer: AVPlayerLayer?, sampleBufferDisplayLayer: AVSampleBufferDisplayLayer?
    public private(set) weak var sampleBufferPlaybackDelegate: (any AVPictureInPictureSampleBufferPlaybackDelegate)?, activeVideoCallSourceView: UIView?
    public private(set) var activeVideoCallContentViewController: AVPictureInPictureVideoCallViewController?
    public init(playerLayer: AVPlayerLayer) { super.init(); self.playerLayer = playerLayer }
    public init(sampleBufferDisplayLayer layer: AVSampleBufferDisplayLayer, playbackDelegate: any AVPictureInPictureSampleBufferPlaybackDelegate) { super.init(); (sampleBufferDisplayLayer, sampleBufferPlaybackDelegate) = (layer, playbackDelegate) }
    public init(activeVideoCallSourceView view: UIView, contentViewController: AVPictureInPictureVideoCallViewController) { super.init(); (activeVideoCallSourceView, activeVideoCallContentViewController) = (view, contentViewController) }
  }
  open var contentSource: ContentSource?
  public var playerLayer: AVPlayerLayer { contentSource?.playerLayer ?? AVPlayerLayer() }
  public init?(playerLayer: AVPlayerLayer) { return nil }
  public init(contentSource: ContentSource) { self.contentSource = contentSource; super.init() }
  open var isPictureInPictureSuspended: Bool { false }
  open func invalidatePlaybackState() {}
  nonisolated open class func pictureInPictureButtonStartImage(compatibleWith traits: UITraitCollection?) -> UIImage { UIImage(systemName: "pip.enter") ?? UIImage() }
  nonisolated open class func pictureInPictureButtonStopImage(compatibleWith traits: UITraitCollection?) -> UIImage { UIImage(systemName: "pip.exit") ?? UIImage() }
  open weak var delegate: (any AVPictureInPictureControllerDelegate)?
  open var canStartPictureInPictureAutomaticallyFromInline = false, requiresLinearPlayback = false
  open var isPictureInPicturePossible: Bool { false }
  open var isPictureInPictureActive: Bool { false }
  open func startPictureInPicture() {}
  open func stopPictureInPicture() {}
}
/// The AirPlay button. No other screens or speakers are ever around, so a tap does nothing.
@MainActor @preconcurrency open class AVRoutePickerView: UIView, @unchecked Sendable {
  open var activeTintColor: UIColor!, prioritizesVideoDevices = false
  private let icon = UIImageView(image: UIImage(systemName: "airplayaudio"))
  public override init(frame: CGRect) { super.init(frame: frame); icon.contentMode = .center; addSubview(icon); isAccessibilityElement = true; accessibilityLabel = "AirPlay" }
  public required init?(coder: NSCoder) { super.init(coder: coder) }
  open override func layoutSubviews() { super.layoutSubviews(); icon.frame = bounds }
}
