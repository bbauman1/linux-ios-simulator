// Names of AVKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit
import CoreGraphics
import CoreMedia
import AVFoundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AVKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("AVKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension AVPlayerViewController {
}
open class AVViewport: NSObject, @unchecked Sendable {
  open var portal: AVPortalViewport? = nil
}
open class AVPortalViewport: NSObject, @unchecked Sendable {
  open var aspectRatio: Double? = nil
}
public struct AVVideoFrameAnalysisType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let `default` = AVVideoFrameAnalysisType(rawValue: 0)
  public static let text = AVVideoFrameAnalysisType(rawValue: 1)
  public static let subject = AVVideoFrameAnalysisType(rawValue: 2)
  public static let visualSearch = AVVideoFrameAnalysisType(rawValue: 3)
  public static let machineReadableCode = AVVideoFrameAnalysisType(rawValue: 4)
}
extension AVPlaybackSpeed {
}
public enum AVPlayerViewControllerSkippingBehavior: Int, Sendable {
  case `default`
  case skipItem
}
public enum AVDisplayDynamicRange: Int, Sendable {
  case automatic = 0
  case standard = 1
  case constrainedHigh = 2
  case high = 3
}
extension AVPlayerViewControllerDelegate {
  public func playerViewControllerShouldDismiss(_ a: AVPlayerViewController) -> Bool { false }
  public func playerViewControllerWillBeginDismissalTransition(_ a: AVPlayerViewController) {  }
  public func playerViewControllerDidEndDismissalTransition(_ a: AVPlayerViewController) {  }
  public func playerViewController(_ a: AVPlayerViewController, timeToSeekAfterUserNavigatedFrom: CMTime, to: CMTime) -> CMTime { .invalid }
  public func playerViewController(_ a: AVPlayerViewController, willResumePlaybackAfterUserNavigatedFrom: CMTime, to: CMTime) {  }
  public func skipToPreviousItem(for a: AVPlayerViewController) {  }
  public func skipToNextItem(for a: AVPlayerViewController) {  }
  public func playerViewController(_ a: AVPlayerViewController, willPresent: AVInterstitialTimeRange) {  }
  public func playerViewController(_ a: AVPlayerViewController, didPresent: AVInterstitialTimeRange) {  }
  public func playerViewController(_ a: AVPlayerViewController, shouldPresent: AVContentProposal) -> Bool { false }
  public func playerViewController(_ a: AVPlayerViewController, didAccept: AVContentProposal) {  }
  public func playerViewController(_ a: AVPlayerViewController, didReject: AVContentProposal) {  }
  public func playerViewController(_ a: AVPlayerViewController, willTransitionToVisibilityOfTransportBar: Bool, with: any AVPlayerViewControllerAnimationCoordinator) {  }
  public func playerViewController(_ a: AVPlayerViewController, skipToNextChannel: @escaping (Bool) -> Void) {  }
  public func playerViewController(_ a: AVPlayerViewController, skipToPreviousChannel: @escaping (Bool) -> Void) {  }
  public func playerViewController(_ a: AVPlayerViewController, restoreUserInterfaceForFullScreenExitWithCompletionHandler: @escaping (Bool) -> Void) { restoreUserInterfaceForFullScreenExitWithCompletionHandler(false) }
}
public protocol AVPlayerViewControllerAnimationCoordinator: NSObjectProtocol {
  func addCoordinatedAnimations(_ a: (() -> Void)?, completion: ((Bool) -> Void)?)
}
extension AVPlayerViewControllerAnimationCoordinator {
  public func addCoordinatedAnimations(_ a: (() -> Void)?, completion: ((Bool) -> Void)?) { a?(); completion?(false) }
}
open class AVPlayerView: UIView {
  open var controlsStyle: AVPlayerViewControlsStyle = .none
  open var showsFrameSteppingButtons: Bool = false
  open var showsSharingServiceButton: Bool = false
  open var showsFullScreenToggleButton: Bool = false
  open var showsTimecodes: Bool = false
  open var updatesNowPlayingInfoCenter: Bool = false
  open var isReadyForDisplay: Bool = false
  private var _videoBounds: NSRect?; open var videoBounds: NSRect { get { _videoBounds ?? _missing() } set { _videoBounds = newValue } }
  private var _videoGravity: AVLayerVideoGravity?; open var videoGravity: AVLayerVideoGravity { get { _videoGravity ?? _missing() } set { _videoGravity = newValue } }
  open var allowsVideoFrameAnalysis: Bool = false
  private var _videoFrameAnalysisTypes: AVVideoFrameAnalysisType?; open var videoFrameAnalysisTypes: AVVideoFrameAnalysisType { get { _videoFrameAnalysisTypes ?? _missing() } set { _videoFrameAnalysisTypes = newValue } }
  open var speeds: [AVPlaybackSpeed] = []
  open var selectedSpeed: AVPlaybackSpeed? = nil
  open var allowsPictureInPicturePlayback: Bool = false
  open var pictureInPictureDelegate: (any AVPlayerViewPictureInPictureDelegate)? = nil
  open var allowsMagnification: Bool = false
  open var magnification: CGFloat = 0
  open var canBeginTrimming: Bool = false
  open var player: AVPlayer? = nil
  open weak var delegate: (any AVPlayerViewDelegate)? = nil
  open var preferredDisplayDynamicRange: AVDisplayDynamicRange = .automatic
  open func selectSpeed(_ a: AVPlaybackSpeed) { _idle() }
  open func setMagnification(_ a: CGFloat, centeredAt: CGPoint) { _idle() }
  open func flashChapterNumber(_ a: Int, chapterTitle: String? = nil) { _idle() }
}
public enum AVPlayerViewControlsStyle: Int, Sendable {
  case none
  case inline
  case floating
  case minimal
  public static var `default`: AVPlayerViewControlsStyle { .none }
}
public protocol AVPlayerViewPictureInPictureDelegate: NSObjectProtocol {
  func playerViewWillStartPicture(inPicture: AVPlayerView)
  func playerViewDidStartPicture(inPicture: AVPlayerView)
  func playerViewWillStopPicture(inPicture: AVPlayerView)
  func playerViewDidStopPicture(inPicture: AVPlayerView)
  func playerView(_ a: AVPlayerView, failedToStartPictureInPictureWithError: any Error)
  func playerView(_ a: AVPlayerView, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler: @escaping (Bool) -> Void)
  func playerViewShouldAutomaticallyDismissAtPicture(inPictureStart: AVPlayerView) -> Bool
}
extension AVPlayerViewPictureInPictureDelegate {
  public func playerViewWillStartPicture(inPicture: AVPlayerView) {  }
  public func playerViewDidStartPicture(inPicture: AVPlayerView) {  }
  public func playerViewWillStopPicture(inPicture: AVPlayerView) {  }
  public func playerViewDidStopPicture(inPicture: AVPlayerView) {  }
  public func playerView(_ a: AVPlayerView, failedToStartPictureInPictureWithError: any Error) {  }
  public func playerView(_ a: AVPlayerView, restoreUserInterfaceForPictureInPictureStopWithCompletionHandler: @escaping (Bool) -> Void) { restoreUserInterfaceForPictureInPictureStopWithCompletionHandler(false) }
  public func playerViewShouldAutomaticallyDismissAtPicture(inPictureStart: AVPlayerView) -> Bool { false }
}
public enum AVPlayerViewTrimResult: Int, Sendable {
  case okButton
  case cancelButton
}
public protocol AVPlayerViewDelegate: NSObjectProtocol {
  func playerViewWillEnterFullScreen(_ a: AVPlayerView)
  func playerViewDidEnterFullScreen(_ a: AVPlayerView)
  func playerViewWillExitFullScreen(_ a: AVPlayerView)
  func playerViewDidExitFullScreen(_ a: AVPlayerView)
  func playerView(_ a: AVPlayerView, restoreUserInterfaceForFullScreenExitWithCompletionHandler: @escaping (Bool) -> Void)
}
extension AVPlayerViewDelegate {
  public func playerViewWillEnterFullScreen(_ a: AVPlayerView) {  }
  public func playerViewDidEnterFullScreen(_ a: AVPlayerView) {  }
  public func playerViewWillExitFullScreen(_ a: AVPlayerView) {  }
  public func playerViewDidExitFullScreen(_ a: AVPlayerView) {  }
  public func playerView(_ a: AVPlayerView, restoreUserInterfaceForFullScreenExitWithCompletionHandler: @escaping (Bool) -> Void) { restoreUserInterfaceForFullScreenExitWithCompletionHandler(false) }
}
public struct VideoPlayer: @unchecked Sendable {
  public init(player: AVPlayer? = nil) {  }
  init() {}
}
open class AVExperienceController: NSObject, @unchecked Sendable {
  private var _allowedExperiences: AVExperienceController.Experiences?; open var allowedExperiences: AVExperienceController.Experiences { get { if let it = _allowedExperiences { return it }; let it: AVExperienceController.Experiences = AVExperienceController.Experiences(); _allowedExperiences = it; return it } set { _allowedExperiences = newValue } }
  private var _availableExperiences: AVExperienceController.Experiences?; open var availableExperiences: AVExperienceController.Experiences { get { if let it = _availableExperiences { return it }; let it: AVExperienceController.Experiences = AVExperienceController.Experiences(); _availableExperiences = it; return it } set { _availableExperiences = newValue } }
  open var experience: AVExperienceController.Experience = .embedded
  private var _configuration: AVExperienceController.Configuration?; open var configuration: AVExperienceController.Configuration { get { if let it = _configuration { return it }; let it: AVExperienceController.Configuration = AVExperienceController.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open weak var delegate: (any AVExperienceController.Delegate)? = nil
  open func transition(to: AVExperienceController.Experience) async -> AVExperienceController.TransitionContext.TransitionResult { _idle(); return .completed }
}
extension AVExperienceController { public struct Experiences: @unchecked Sendable {
  init() {}
  public static func only<C>(_ a: C) -> AVExperienceController.Experiences { _idle(); return AVExperienceController.Experiences() }
  public static func recommended<C>(excluding: C, including: C) -> AVExperienceController.Experiences { _idle(); return AVExperienceController.Experiences() }
} }
extension AVExperienceController { public enum Experience: Sendable {
  case embedded
  case expanded
  case multiview
  case immersive
} }
extension AVExperienceController { public struct Configuration: @unchecked Sendable {
  private var _expanded: AVExperienceController.ExpandedConfiguration?; public var expanded: AVExperienceController.ExpandedConfiguration { get { _expanded ?? AVExperienceController.ExpandedConfiguration() } set { _expanded = newValue } }
  private var _placement: AVExperienceController.Configuration.Placement?; public var placement: AVExperienceController.Configuration.Placement { get { _placement ?? AVExperienceController.Configuration.Placement() } set { _placement = newValue } }
  init() {}
} }
extension AVExperienceController { public struct ExpandedConfiguration: @unchecked Sendable {
  private var _fallbackPlacement: AVExperienceController.ExpandedConfiguration.Placement?; public var fallbackPlacement: AVExperienceController.ExpandedConfiguration.Placement { get { _fallbackPlacement ?? AVExperienceController.ExpandedConfiguration.Placement() } set { _fallbackPlacement = newValue } }
  public var automaticTransitionToImmersive: AVExperienceController.ExpandedConfiguration.AutomaticTransitionToImmersive = .none
  public init(fallbackPlacement: AVExperienceController.ExpandedConfiguration.Placement) { self.fallbackPlacement = fallbackPlacement }
  init() {}
} }
extension AVExperienceController.ExpandedConfiguration { public struct Placement: @unchecked Sendable {
  private var _which = ""
  public static var unspecified: AVExperienceController.ExpandedConfiguration.Placement { var it = Placement(); it._which = "unspecified"; return it }
  init() {}
  public static func over(scene: UIScene) -> AVExperienceController.ExpandedConfiguration.Placement { _idle(); return AVExperienceController.ExpandedConfiguration.Placement() }
} }
extension AVExperienceController.ExpandedConfiguration { public enum AutomaticTransitionToImmersive: Sendable {
  case `default`
  case none
} }
extension AVExperienceController.Configuration { public struct Placement: @unchecked Sendable {
  private var _which = ""
  public static var unspecified: AVExperienceController.Configuration.Placement { var it = Placement(); it._which = "unspecified"; return it }
  init() {}
  public static func over(scene: UIScene) -> AVExperienceController.Configuration.Placement { _idle(); return AVExperienceController.Configuration.Placement() }
} }
extension AVExperienceController { public struct TransitionGroup: @unchecked Sendable {
  init() {}
} }
extension AVExperienceController { public protocol Delegate: NSObjectProtocol {
  func experienceController(_ a: AVExperienceController, didChangeAvailableExperiences: AVExperienceController.Experiences)
  func experienceController(_ a: AVExperienceController, prepareForTransitionUsing: AVExperienceController.TransitionContext) async
  func experienceController(_ a: AVExperienceController, didChangeTransitionContext: AVExperienceController.TransitionContext)
} }
extension AVExperienceController.Delegate {
  public func experienceController(_ a: AVExperienceController, didChangeAvailableExperiences: AVExperienceController.Experiences) {  }
  public func experienceController(_ a: AVExperienceController, prepareForTransitionUsing: AVExperienceController.TransitionContext) async {  }
  public func experienceController(_ a: AVExperienceController, didChangeTransitionContext: AVExperienceController.TransitionContext) {  }
}
extension AVExperienceController { public struct TransitionContext: @unchecked Sendable {
  public var fromExperience: AVExperienceController.Experience = .embedded
  public var toExperience: AVExperienceController.Experience = .embedded
  public var status: AVExperienceController.TransitionContext.Status = .preparing
  init() {}
} }
extension AVExperienceController.TransitionContext { public enum Status: Sendable {
  case preparing
  case transitioning
  case finished(result: AVExperienceController.TransitionContext.TransitionResult)
} }
extension AVExperienceController.TransitionContext { public enum TransitionResult: Sendable {
  case completed
  case reversed(reason: AVExperienceController.TransitionContext.ReversedReason)
} }
extension AVExperienceController.TransitionContext { public enum ReversedReason: Sendable {
  case invalidConfiguration
  case invalidExperience
  case transitionCancelled
  case transitionFailed
  case transitionInProgress
} }
open class AVMultiviewManager: NSObject, @unchecked Sendable {
  public static let `default`: AVMultiviewManager = AVMultiviewManager()
  open var contentSelectionViewController: AVContentSelectionViewController? = nil
  open func dismiss() { _idle() }
}
open class AVContentSelectionViewController: UIViewController {
}
open class AVGroupExperienceCoordinator: NSObject, @unchecked Sendable {
}
open class AVInterstitialTimeRange: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  public convenience init(timeRange: CMTimeRange) { self.init(); self.timeRange = timeRange }
}
open class AVNavigationMarkersGroup: NSObject, @unchecked Sendable {
  open var title: String? = nil
}
open class AVContentProposal: NSObject, @unchecked Sendable {
  open var contentTimeForTransition: CMTime = .invalid
  open var title: String = ""
  open var previewImage: UIImage? = nil
  open var metadata: [AVMetadataItem] = []
  open var automaticAcceptanceInterval: TimeInterval = 0
  open var url: URL? = nil
  public convenience init(contentTimeForTransition: CMTime, title: String, previewImage: UIImage? = nil) { self.init(); self.contentTimeForTransition = contentTimeForTransition; self.title = title; self.previewImage = previewImage }
}
public enum AVContentProposalAction: Int, Sendable {
  case accept
  case reject
  case `defer`
}
open class AVContentProposalViewController: UIViewController {
  open var contentProposal: AVContentProposal? = nil
  open var dateOfAutomaticAcceptance: Date? = nil
  private var _playerLayoutGuide: UILayoutGuide?; open var playerLayoutGuide: UILayoutGuide { get { _playerLayoutGuide ?? _missing() } set { _playerLayoutGuide = newValue } }
  open var preferredPlayerViewFrame: CGRect = .zero
  open var playerViewController: AVPlayerViewController? = nil
}
open class AVDisplayManager: NSObject, @unchecked Sendable {
  open var isDisplayCriteriaMatchingEnabled: Bool = false
  open var isDisplayModeSwitchInProgress: Bool = false
}
extension AVPictureInPictureController {
}
extension AVPictureInPictureController { open class ContentSource: NSObject, @unchecked Sendable {
  open var playerLayer: AVPlayerLayer? = nil
  open var sampleBufferDisplayLayer: AVSampleBufferDisplayLayer? = nil
  open var activeVideoCallSourceView: UIView? = nil
  private var _activeVideoCallContentViewController: AVPictureInPictureVideoCallViewController?; open var activeVideoCallContentViewController: AVPictureInPictureVideoCallViewController { get { _activeVideoCallContentViewController ?? _missing() } set { _activeVideoCallContentViewController = newValue } }
  open var sampleBufferPlaybackDelegate: (any AVPictureInPictureSampleBufferPlaybackDelegate)? = nil
  public convenience init(playerLayer: AVPlayerLayer) { self.init(); self.playerLayer = playerLayer }
  public convenience init(sampleBufferDisplayLayer: AVSampleBufferDisplayLayer, playbackDelegate: any AVPictureInPictureSampleBufferPlaybackDelegate) { self.init(); self.sampleBufferDisplayLayer = sampleBufferDisplayLayer }
  public convenience init(activeVideoCallSourceView: UIView, contentViewController: AVPictureInPictureVideoCallViewController) { self.init(); self.activeVideoCallSourceView = activeVideoCallSourceView }
} }
open class AVPictureInPictureVideoCallViewController: UIViewController {
}
public protocol AVPictureInPictureSampleBufferPlaybackDelegate: NSObjectProtocol {
  func pictureInPictureController(_ a: AVPictureInPictureController, setPlaying: Bool)
  func pictureInPictureControllerTimeRangeForPlayback(_ a: AVPictureInPictureController) -> CMTimeRange
  func pictureInPictureControllerIsPlaybackPaused(_ a: AVPictureInPictureController) -> Bool
  func pictureInPictureController(_ a: AVPictureInPictureController, didTransitionToRenderSize: CMVideoDimensions)
  func pictureInPictureController(_ a: AVPictureInPictureController, skipByInterval: CMTime, completion: @escaping () -> Void)
  func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ a: AVPictureInPictureController) -> Bool
}
extension AVPictureInPictureSampleBufferPlaybackDelegate {
  public func pictureInPictureController(_ a: AVPictureInPictureController, setPlaying: Bool) {  }
  public func pictureInPictureControllerTimeRangeForPlayback(_ a: AVPictureInPictureController) -> CMTimeRange { CMTimeRange(start: .zero, duration: .zero) }
  public func pictureInPictureControllerIsPlaybackPaused(_ a: AVPictureInPictureController) -> Bool { false }
  public func pictureInPictureController(_ a: AVPictureInPictureController, didTransitionToRenderSize: CMVideoDimensions) {  }
  public func pictureInPictureController(_ a: AVPictureInPictureController, skipByInterval: CMTime, completion: @escaping () -> Void) { completion() }
  public func pictureInPictureControllerShouldProhibitBackgroundAudioPlayback(_ a: AVPictureInPictureController) -> Bool { false }
}
extension AVPictureInPictureControllerDelegate {
}
open class AVLegibleMediaOptionsMenuController: NSObject, @unchecked Sendable {
  private var _menuState: AVLegibleMediaOptionsMenuState?; open var menuState: AVLegibleMediaOptionsMenuState { get { if let it = _menuState { return it }; let it: AVLegibleMediaOptionsMenuState = AVLegibleMediaOptionsMenuState(); _menuState = it; return it } set { _menuState = newValue } }
  private var _player: AVPlayer?; open var player: AVPlayer { get { _player ?? _missing() } set { _player = newValue } }
  open weak var delegate: (any AVLegibleMediaOptionsMenuController.Delegate)? = nil
  public convenience init(player: AVPlayer? = nil) { self.init() }
  open func menu(contents: AVLegibleMediaOptionsMenuController.MenuContents) -> UIMenu? { _idle(); return nil }
}
extension AVLegibleMediaOptionsMenuController { public struct MenuContents: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let all = MenuContents(rawValue: 1 << 0)
  public static let captionAppearance = MenuContents(rawValue: 1 << 1)
  public static let legible = MenuContents(rawValue: 1 << 2)
} }
public struct AVLegibleMediaOptionsMenuState: @unchecked Sendable {
  private var _enabled: ObjCBool?; public var enabled: ObjCBool { get { _enabled ?? _missing() } set { _enabled = newValue } }
  public var reason: AVLegibleMediaOptionsMenuController.StateChangeReason = .none
  public init() {  }
  public init(enabled: ObjCBool, reason: AVLegibleMediaOptionsMenuController.StateChangeReason) { self.enabled = enabled; self.reason = reason }
}
extension AVLegibleMediaOptionsMenuController { public enum StateChangeReason: Int, Sendable {
  case none = 0
  case languageMismatch = 1
} }
extension AVLegibleMediaOptionsMenuController { public protocol Delegate: NSObjectProtocol {
  func legibleMenuController(_ a: AVLegibleMediaOptionsMenuController, didChange: AVLegibleMediaOptionsMenuState)
  func legibleMenuController(_ a: AVLegibleMediaOptionsMenuController, didRequestCaptionPreviewForProfileID: String)
  func legibleMenuControllerDidRequestStoppingSubtitleCaptionPreview(_ a: AVLegibleMediaOptionsMenuController)
} }
extension AVLegibleMediaOptionsMenuController.Delegate {
  public func legibleMenuController(_ a: AVLegibleMediaOptionsMenuController, didChange: AVLegibleMediaOptionsMenuState) {  }
  public func legibleMenuController(_ a: AVLegibleMediaOptionsMenuController, didRequestCaptionPreviewForProfileID: String) {  }
  public func legibleMenuControllerDidRequestStoppingSubtitleCaptionPreview(_ a: AVLegibleMediaOptionsMenuController) {  }
}
public protocol AVRoutePickerViewDelegate: NSObjectProtocol {
  func routePickerViewWillBeginPresentingRoutes(_ a: AVRoutePickerView)
  func routePickerViewDidEndPresentingRoutes(_ a: AVRoutePickerView)
}
extension AVRoutePickerViewDelegate {
  public func routePickerViewWillBeginPresentingRoutes(_ a: AVRoutePickerView) {  }
  public func routePickerViewDidEndPresentingRoutes(_ a: AVRoutePickerView) {  }
}
public enum AVRoutePickerViewButtonStyle: Int, Sendable {
  case custom
  case plain
  case system
}
extension AVRoutePickerView { public enum ButtonState: Int, Sendable {
  case normal
  case normalHighlighted
  case active
  case activeHighlighted
} }
public protocol AVPlaybackUserInterfaceControllable {
}
public protocol AVPlaybackUserInterfacePlaybackControllable {
  var containsLiveStreamingContent: Bool { get }
  var error: (any Error)? { get }
  var isBuffering: Bool { get }
  var isPlaying: Bool { get }
  var isReady: Bool { get }
  var playbackSpeed: Float { get }
  var scanSpeed: Float { get }
  var state: AVPlaybackUserInterfacePlaybackState { get }
  var supportedSeekCapabilities: AVPlaybackUserInterfaceSeekCapabilities { get }
}
extension AVPlaybackUserInterfacePlaybackControllable {
  public var containsLiveStreamingContent: Bool { false }
  public var error: (any Error)? { nil }
  public var isBuffering: Bool { false }
  public var isPlaying: Bool { false }
  public var isReady: Bool { false }
  public var playbackSpeed: Float { 0 }
  public var scanSpeed: Float { 0 }
  public var state: AVPlaybackUserInterfacePlaybackState { .normal }
  public var supportedSeekCapabilities: AVPlaybackUserInterfaceSeekCapabilities { [] }
}
public enum AVPlaybackUserInterfacePlaybackState: Int, Sendable {
  case normal = 0
  case scanning = 1
  case scrubbing = 2
}
public struct AVPlaybackUserInterfaceSeekCapabilities: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let scanBackward = AVPlaybackUserInterfaceSeekCapabilities(rawValue: 1 << 0)
  public static let scanForward = AVPlaybackUserInterfaceSeekCapabilities(rawValue: 1 << 1)
  public static let seek = AVPlaybackUserInterfaceSeekCapabilities(rawValue: 1 << 2)
}
public protocol AVPlaybackUserInterfaceTimeControllable {
  var currentSegment: AVPlaybackUserInterfaceTimelineSegment { get }
  var playbackPosition: AVPlaybackUserInterfacePlaybackPosition { get }
  var seekableTimeRanges: [CMTimeRange]? { get }
  var segments: [AVPlaybackUserInterfaceTimelineSegment] { get }
  var timeRange: CMTimeRange { get }
  func seek(to: CMTime, tolerance: CMTime)
}
extension AVPlaybackUserInterfaceTimeControllable {
  public var seekableTimeRanges: [CMTimeRange]? { nil }
  public var segments: [AVPlaybackUserInterfaceTimelineSegment] { [] }
  public func seek(to: CMTime, tolerance: CMTime) {  }
}
open class AVPlaybackUserInterfacePlaybackPosition: NSObject, @unchecked Sendable {
  open var hostTime: CMTime = .invalid
  open var position: CMTime = .invalid
  open var rate: Float = 0
  public convenience init(position: CMTime, hostTime: CMTime, rate: Float) { self.init(); self.position = position; self.hostTime = hostTime; self.rate = rate }
}
open class AVPlaybackUserInterfaceTimelineSegment: NSObject, @unchecked Sendable {
  open var identifier: String? = nil
  open var isMarked: Bool = false
  open var requiresLinearPlayback: Bool = false
  open var segmentType: AVPlaybackUserInterfaceTimelineSegmentType = .advertisement
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  public convenience init(timeRange: CMTimeRange, segmentType: AVPlaybackUserInterfaceTimelineSegmentType, marked: Bool, requiresLinearPlayback: Bool, identifier: String? = nil) { self.init(); self.timeRange = timeRange; self.segmentType = segmentType; self.requiresLinearPlayback = requiresLinearPlayback; self.identifier = identifier }
}
public enum AVPlaybackUserInterfaceTimelineSegmentType: Int, Sendable {
  case advertisement = 1
  case bonus = 2
  case credits = 3
  case intro = 4
  case other = 7
  case primary = 0
  case recap = 5
  case trailer = 6
}
public protocol AVPlaybackUserInterfaceMediaSelectionControllable {
  var audioDescriptionOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { get }
  var audioOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { get }
  var currentAudioDescriptionOption: AVPlaybackUserInterfaceMediaSelectionOption? { get }
  var currentAudioOption: AVPlaybackUserInterfaceMediaSelectionOption? { get }
  var currentLegibleOption: AVPlaybackUserInterfaceMediaSelectionOption? { get }
  var legibleOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { get }
}
extension AVPlaybackUserInterfaceMediaSelectionControllable {
  public var audioDescriptionOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { [] }
  public var audioOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { [] }
  public var currentAudioDescriptionOption: AVPlaybackUserInterfaceMediaSelectionOption? { nil }
  public var currentAudioOption: AVPlaybackUserInterfaceMediaSelectionOption? { nil }
  public var currentLegibleOption: AVPlaybackUserInterfaceMediaSelectionOption? { nil }
  public var legibleOptions: [AVPlaybackUserInterfaceMediaSelectionOption] { [] }
}
open class AVPlaybackUserInterfaceMediaSelectionOption: NSObject, @unchecked Sendable {
  open var displayName: String = ""
  open var identifier: String = ""
  open var language: Locale.Language? = nil
  open var mediaCharacteristics: [AVMediaCharacteristic] = []
  public convenience init(displayName: String, identifier: String, language: Locale.Language? = nil, mediaCharacteristics: [AVMediaCharacteristic]) { self.init(); self.displayName = displayName; self.identifier = identifier; self.language = language; self.mediaCharacteristics = mediaCharacteristics }
}
public protocol AVPlaybackUserInterfaceVolumeControllable {
  var hasAudio: Bool { get }
  var isMuted: Bool { get }
  var volume: Float { get }
}
extension AVPlaybackUserInterfaceVolumeControllable {
  public var hasAudio: Bool { false }
  public var isMuted: Bool { false }
  public var volume: Float { 0 }
}
public protocol AVPlaybackUserInterfaceMetadataProviding {
  var metadata: AVPlaybackUserInterfaceContentMetadata { get }
}
public struct AVPlaybackUserInterfaceContentMetadata: @unchecked Sendable {
  public var artworkRepresentations: [AVPlaybackUserInterfaceContentArtwork] = []
  public var subtitle: String? = nil
  public var title: String? = nil
  public var videoProperties: AVPlaybackUserInterfaceContentMetadata.VideoProperties? = nil
  public init(videoProperties: AVPlaybackUserInterfaceContentMetadata.VideoProperties? = nil, title: String? = nil, subtitle: String? = nil, artworkRepresentations: [AVPlaybackUserInterfaceContentArtwork]) { self.videoProperties = videoProperties; self.title = title; self.subtitle = subtitle; self.artworkRepresentations = artworkRepresentations }
  init() {}
}
extension AVPlaybackUserInterfaceContentMetadata { public struct VideoProperties: @unchecked Sendable {
  public var presentationSize: CGSize = .zero
  public init(presentationSize: CGSize) { self.presentationSize = presentationSize }
  init() {}
} }
open class AVPlaybackUserInterfaceContentArtwork: NSObject, @unchecked Sendable {
  open var size: CGSize = .zero
  public static func artwork(url: URL, contentType: UTType, size: CGSize) -> AVPlaybackUserInterfaceContentURLArtwork { _idle(); return AVPlaybackUserInterfaceContentURLArtwork() }
}
open class AVPlaybackUserInterfaceContentURLArtwork: AVPlaybackUserInterfaceContentArtwork, @unchecked Sendable {
  private var _contentType: UTType?; open var contentType: UTType { get { if let it = _contentType { return it }; let it: UTType = .data; _contentType = it; return it } set { _contentType = newValue } }
  open var url: URL = URL(fileURLWithPath: "/")
}
open class AVCaptureEventInteraction: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  public static var defaultCaptureSoundDisabled: Bool { false }
  public convenience init(handler: @escaping (AVCaptureEvent) -> Void) { self.init() }
  public convenience init(primary: @escaping (AVCaptureEvent) -> Void, secondary: @escaping (AVCaptureEvent) -> Void) { self.init() }
  public convenience init(eventHandler: @escaping (AVCaptureEvent) -> Void) { self.init() }
  public convenience init(primaryEventHandler: @escaping (AVCaptureEvent) -> Void, secondaryEventHandler: @escaping (AVCaptureEvent) -> Void) { self.init() }
}
open class AVCaptureEvent: NSObject, @unchecked Sendable {
  open var phase: AVCaptureEventPhase = .began
  open var shouldPlaySound: Bool = false
  open func play(_ a: AVCaptureEventSound) -> Bool { _idle(); return false }
}
public enum AVCaptureEventPhase: UInt, Sendable {
  case began = 0
  case ended = 1
  case cancelled = 2
}
open class AVCaptureEventSound: NSObject, @unchecked Sendable {
  public static let cameraShutter: AVCaptureEventSound = AVCaptureEventSound()
  public static let beginVideoRecording: AVCaptureEventSound = AVCaptureEventSound()
  public static let endVideoRecording: AVCaptureEventSound = AVCaptureEventSound()
  public convenience init(url: URL) throws { self.init() }
  public convenience init(URL: URL) throws { self.init() }
}
open class AVCaptureDeviceDirectionCoordinator: NSObject, @unchecked Sendable {
  private var _deviceDirections: AVCaptureDeviceDirectionMap?; open var deviceDirections: AVCaptureDeviceDirectionMap { get { if let it = _deviceDirections { return it }; let it: AVCaptureDeviceDirectionMap = AVCaptureDeviceDirectionMap(); _deviceDirections = it; return it } set { _deviceDirections = newValue } }
  public convenience init(view: UIView, deviceTypes: [AVCaptureDevice.DeviceType], changeHandler: ((AVCaptureDeviceDirectionMap) -> Void)? = nil) { self.init() }
}
open class AVCaptureDeviceDirectionMap: NSObject, @unchecked Sendable {
  open var forwardFacingDeviceDescriptors: [AVCaptureDeviceDescriptor] = []
  open var backwardFacingDeviceDescriptors: [AVCaptureDeviceDescriptor] = []
}
open class AVCaptureDeviceDescriptor: NSObject, @unchecked Sendable {
  open var uniqueID: String = ""
  open var localizedName: String = ""
  private var _deviceType: AVCaptureDevice.DeviceType?; open var deviceType: AVCaptureDevice.DeviceType { get { _deviceType ?? _missing() } set { _deviceType = newValue } }
  open var mediaTypes: Set<AVMediaType> = []
  private var _position: AVCaptureDevice.Position?; open var position: AVCaptureDevice.Position { get { _position ?? _missing() } set { _position = newValue } }
}
open class AVInputPickerInteraction: NSObject, @unchecked Sendable {
  open var isPresented: Bool = false
  open weak var delegate: (any AVInputPickerInteraction.Delegate)? = nil
  private var _audioSession: AVAudioSession?; open var audioSession: AVAudioSession { get { _audioSession ?? _missing() } set { _audioSession = newValue } }
  public convenience init(audioSession: AVAudioSession? = nil) { self.init() }
  open func present() { _idle() }
  open func dismiss() { _idle() }
}
extension AVInputPickerInteraction { public protocol Delegate: NSObjectProtocol {
  func inputPickerInteractionWillBeginPresenting(_ a: AVInputPickerInteraction)
  func inputPickerInteractionDidEndPresenting(_ a: AVInputPickerInteraction)
  func inputPickerInteractionWillBeginDismissing(_ a: AVInputPickerInteraction)
  func inputPickerInteractionDidEndDismissing(_ a: AVInputPickerInteraction)
} }
extension AVInputPickerInteraction.Delegate {
  public func inputPickerInteractionWillBeginPresenting(_ a: AVInputPickerInteraction) {  }
  public func inputPickerInteractionDidEndPresenting(_ a: AVInputPickerInteraction) {  }
  public func inputPickerInteractionWillBeginDismissing(_ a: AVInputPickerInteraction) {  }
  public func inputPickerInteractionDidEndDismissing(_ a: AVInputPickerInteraction) {  }
}
open class AVContinuityDevicePickerViewController: UIViewController {
  public static var isSupported: Bool { false }
  open weak var delegate: (any AVContinuityDevicePickerViewControllerDelegate)? = nil
}
public protocol AVContinuityDevicePickerViewControllerDelegate: NSObjectProtocol {
  func continuityDevicePickerWillBeginPresenting(_ a: AVContinuityDevicePickerViewController)
  func continuityDevicePickerDidCancel(_ a: AVContinuityDevicePickerViewController)
  func continuityDevicePickerDidEndPresenting(_ a: AVContinuityDevicePickerViewController)
}
extension AVContinuityDevicePickerViewControllerDelegate {
  public func continuityDevicePickerWillBeginPresenting(_ a: AVContinuityDevicePickerViewController) {  }
  public func continuityDevicePickerDidCancel(_ a: AVContinuityDevicePickerViewController) {  }
  public func continuityDevicePickerDidEndPresenting(_ a: AVContinuityDevicePickerViewController) {  }
}
open class AVCaptureView: UIView {
  open var session: AVCaptureSession? = nil
  open var controlsStyle: AVCaptureViewControlsStyle = .inline
  private var _videoGravity: AVLayerVideoGravity?; open var videoGravity: AVLayerVideoGravity { get { _videoGravity ?? _missing() } set { _videoGravity = newValue } }
  open weak var delegate: (any AVCaptureViewDelegate)? = nil
  open var fileOutput: AVCaptureFileOutput? = nil
  open func setSession(_ a: AVCaptureSession?, showVideoPreview: Bool, showAudioPreview: Bool) { _idle() }
}
public enum AVCaptureViewControlsStyle: Int, Sendable {
  case inline
  case floating
  case inlineDeviceSelection
  public static var `default`: AVCaptureViewControlsStyle { .inline }
}
public protocol AVCaptureViewDelegate: NSObjectProtocol {
  func captureView(_ a: AVCaptureView, startRecordingTo: AVCaptureFileOutput)
}
extension AVCaptureViewDelegate {
  public func captureView(_ a: AVCaptureView, startRecordingTo: AVCaptureFileOutput) {  }
}
public struct AVKitError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "AVKitErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var unknown: AVKitError.Code { .unknown }
  public static var contentRatingUnknown: AVKitError.Code { .contentRatingUnknown }
  public static var contentDisallowedByPasscode: AVKitError.Code { .contentDisallowedByPasscode }
  public static var contentDisallowedByProfile: AVKitError.Code { .contentDisallowedByProfile }
  public static var pictureInPictureStartFailed: AVKitError.Code { .pictureInPictureStartFailed }
}
extension AVKitError { public enum Code: Int, Sendable {
  case unknown = -1000
  case contentRatingUnknown = -1100
  case contentDisallowedByPasscode = -1101
  case pictureInPictureStartFailed = -1001
  case contentDisallowedByProfile = -1102
} }
public let AVKitMetadataIdentifierExactStartDate: String = "AVKitMetadataIdentifierExactStartDate"
public let AVKitMetadataIdentifierExactEndDate: String = "AVKitMetadataIdentifierExactEndDate"
public let AVKitMetadataIdentifierApproximateStartDate: String = "AVKitMetadataIdentifierApproximateStartDate"
public let AVKitMetadataIdentifierApproximateEndDate: String = "AVKitMetadataIdentifierApproximateEndDate"
public let AVKitMetadataIdentifierPlaybackProgress: String = "AVKitMetadataIdentifierPlaybackProgress"
public let AVKitMetadataIdentifierExternalContentIdentifier: String = "AVKitMetadataIdentifierExternalContentIdentifier"
public let AVKitMetadataIdentifierExternalUserProfileIdentifier: String = "AVKitMetadataIdentifierExternalUserProfileIdentifier"
public let AVKitMetadataIdentifierServiceIdentifier: String = "AVKitMetadataIdentifierServiceIdentifier"
public let AVKitErrorDomain: String = "AVKitErrorDomain"
public let PLATFORM_SUPPORTS_AVKITCORE: Bool = false
