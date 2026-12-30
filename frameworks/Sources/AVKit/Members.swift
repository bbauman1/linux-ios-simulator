// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreMedia
import AVFoundation
import UniformTypeIdentifiers
import FoundationAdditions

extension AVPlayerViewController {
  public var appliesPreferredDisplayCriteriaAutomatically: Bool { get { _simKept(self, "appliesPreferredDisplayCriteriaAutomatically") ?? false } set { _simKeep(self, "appliesPreferredDisplayCriteriaAutomatically", newValue) } }
  public var playbackControlsIncludeTransportBar: Bool { get { _simKept(self, "playbackControlsIncludeTransportBar") ?? false } set { _simKeep(self, "playbackControlsIncludeTransportBar", newValue) } }
  public var playbackControlsIncludeInfoViews: Bool { get { _simKept(self, "playbackControlsIncludeInfoViews") ?? false } set { _simKeep(self, "playbackControlsIncludeInfoViews", newValue) } }
  public var transportBarIncludesTitleView: Bool { get { _simKept(self, "transportBarIncludesTitleView") ?? false } set { _simKeep(self, "transportBarIncludesTitleView", newValue) } }
  public var transportBarCustomMenuItems: [UIMenuElement] { get { _simKept(self, "transportBarCustomMenuItems") ?? [] } set { _simKeep(self, "transportBarCustomMenuItems", newValue) } }
  public var customInfoViewControllers: [UIViewController] { get { _simKept(self, "customInfoViewControllers") ?? [] } set { _simKeep(self, "customInfoViewControllers", newValue) } }
  public var infoViewActions: [UIAction]! { get { _simKept(self, "infoViewActions") ?? nil } set { _simKeep(self, "infoViewActions", newValue) } }
  public var contextualActions: [UIAction] { get { _simKept(self, "contextualActions") ?? [] } set { _simKeep(self, "contextualActions", newValue) } }
  public var customOverlayViewController: UIViewController? { get { _simKept(self, "customOverlayViewController") ?? nil } set { _simKeep(self, "customOverlayViewController", newValue) } }
  public var unobscuredContentGuide: UILayoutGuide { get { _simKept(self, "unobscuredContentGuide") ?? _missing() } set { _simKeep(self, "unobscuredContentGuide", newValue) } }
  public var customInfoViewController: UIViewController? { get { _simKept(self, "customInfoViewController") ?? nil } set { _simKeep(self, "customInfoViewController", newValue) } }
  public var contextualActionsInfoView: UIView { get { _simKept(self, "contextualActionsInfoView") ?? _missing() } set { _simKeep(self, "contextualActionsInfoView", newValue) } }
  public var contextualActionsPreviewImage: UIImage? { get { _simKept(self, "contextualActionsPreviewImage") ?? nil } set { _simKeep(self, "contextualActionsPreviewImage", newValue) } }
  public var requiresMonoscopicViewingMode: Bool { get { _simKept(self, "requiresMonoscopicViewingMode") ?? false } set { _simKeep(self, "requiresMonoscopicViewingMode", newValue) } }
  public var experienceController: AVExperienceController { get { _simKept(self, "experienceController") ?? _missing() } set { _simKeep(self, "experienceController", newValue) } }
  public var groupExperienceCoordinator: AVGroupExperienceCoordinator { get { _simKept(self, "groupExperienceCoordinator") ?? _missing() } set { _simKeep(self, "groupExperienceCoordinator", newValue) } }
  public var viewport: AVViewport { get { _simKept(self, "viewport") ?? _missing() } set { _simKeep(self, "viewport", newValue) } }
  public var canBeginTrimming: Bool { get { _simKept(self, "canBeginTrimming") ?? false } set { _simKeep(self, "canBeginTrimming", newValue) } }
  public var toggleLookupAction: UIAction { get { _simKept(self, "toggleLookupAction") ?? _missing() } set { _simKeep(self, "toggleLookupAction", newValue) } }
  public var videoFrameAnalysisTypes: AVVideoFrameAnalysisType { get { _simKept(self, "videoFrameAnalysisTypes") ?? _missing() } set { _simKeep(self, "videoFrameAnalysisTypes", newValue) } }
  public var selectedSpeed: AVPlaybackSpeed? { get { _simKept(self, "selectedSpeed") ?? nil } set { _simKeep(self, "selectedSpeed", newValue) } }
  public var allowedSubtitleOptionLanguages: [String]? { get { _simKept(self, "allowedSubtitleOptionLanguages") ?? nil } set { _simKeep(self, "allowedSubtitleOptionLanguages", newValue) } }
  public var requiresFullSubtitles: Bool { get { _simKept(self, "requiresFullSubtitles") ?? false } set { _simKeep(self, "requiresFullSubtitles", newValue) } }
  public static var mediaCharacteristicsForSupportedCustomMediaSelectionSchemes: [AVMediaCharacteristic] { [] }
  public var isSkipForwardEnabled: Bool { get { _simKept(self, "isSkipForwardEnabled") ?? false } set { _simKeep(self, "isSkipForwardEnabled", newValue) } }
  public var isSkipBackwardEnabled: Bool { get { _simKept(self, "isSkipBackwardEnabled") ?? false } set { _simKeep(self, "isSkipBackwardEnabled", newValue) } }
  public var skippingBehavior: AVPlayerViewControllerSkippingBehavior { get { _simKept(self, "skippingBehavior") ?? .`default` } set { _simKeep(self, "skippingBehavior", newValue) } }
  public var contentProposalViewController: AVContentProposalViewController! { get { _simKept(self, "contentProposalViewController") ?? nil } set { _simKeep(self, "contentProposalViewController", newValue) } }
  public var pixelBufferAttributes: [String : Any]? { get { _simKept(self, "pixelBufferAttributes") ?? nil } set { _simKeep(self, "pixelBufferAttributes", newValue) } }
  public var preferredDisplayDynamicRange: AVDisplayDynamicRange { get { _simKept(self, "preferredDisplayDynamicRange") ?? .automatic } set { _simKeep(self, "preferredDisplayDynamicRange", newValue) } }
  public func beginTrimming(completionHandler: ((Bool) -> Void)? = nil) { completionHandler?(false) }
  public func selectSpeed(_ a: AVPlaybackSpeed) {  }
  @discardableResult public func beginTrimming() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in beginTrimming(completionHandler: { x in done.resume(returning: x) }) } }
}
extension AVPictureInPictureController {
  public var contentSource: AVPictureInPictureController.ContentSource? { get { _simKept(self, "contentSource") ?? nil } set { _simKeep(self, "contentSource", newValue) } }
  public var isPictureInPictureSuspended: Bool { get { _simKept(self, "isPictureInPictureSuspended") ?? false } set { _simKeep(self, "isPictureInPictureSuspended", newValue) } }
  public var canStopPictureInPicture: Bool { get { _simKept(self, "canStopPictureInPicture") ?? false } set { _simKeep(self, "canStopPictureInPicture", newValue) } }
  public static var pictureInPictureButtonStartImage: UIImage { UIImage() }
  public static var pictureInPictureButtonStopImage: UIImage { UIImage() }
  public func invalidatePlaybackState() {  }
  public static func pictureInPictureButtonStartImage(compatibleWith: UITraitCollection? = nil) -> UIImage { UIImage() }
  public static func pictureInPictureButtonStopImage(compatibleWith: UITraitCollection? = nil) -> UIImage { UIImage() }
}
extension AVRoutePickerView {
  public var delegate: (any AVRoutePickerViewDelegate)? { get { _simKept(self, "delegate") ?? nil } set { _simKeep(self, "delegate", newValue, weak: true) } }
  public var isRoutePickerButtonBordered: Bool { get { _simKept(self, "isRoutePickerButtonBordered") ?? false } set { _simKeep(self, "isRoutePickerButtonBordered", newValue) } }
  public var routePickerButtonStyle: AVRoutePickerViewButtonStyle { get { _simKept(self, "routePickerButtonStyle") ?? .custom } set { _simKeep(self, "routePickerButtonStyle", newValue) } }
  public var player: AVPlayer? { get { _simKept(self, "player") ?? nil } set { _simKeep(self, "player", newValue) } }
}
