// The names of Apple's CarPlay, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreMedia
import CoreLocation
import MapKit

func _missing<T>(_ what: String = #function) -> T { fatalError("CarPlay: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor public protocol CPTemplateApplicationSceneDelegate: UISceneDelegate {
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didConnect: CPInterfaceController)
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didConnect: CPInterfaceController, to: CPWindow)
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didDisconnectInterfaceController: CPInterfaceController)
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didDisconnect: CPInterfaceController, from: CPWindow)
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didSelect: CPManeuver)
  func templateApplicationScene(_ a: CPTemplateApplicationScene, didSelect: CPNavigationAlert)
  func contentStyleDidChange(_ a: UIUserInterfaceStyle)
}
extension CPTemplateApplicationSceneDelegate {
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didConnect: CPInterfaceController) {  }
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didConnect: CPInterfaceController, to: CPWindow) {  }
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didDisconnectInterfaceController: CPInterfaceController) {  }
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didDisconnect: CPInterfaceController, from: CPWindow) {  }
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didSelect: CPManeuver) {  }
  public func templateApplicationScene(_ a: CPTemplateApplicationScene, didSelect: CPNavigationAlert) {  }
  public func contentStyleDidChange(_ a: UIUserInterfaceStyle) {  }
}
@preconcurrency @MainActor public protocol CPInterfaceControllerDelegate: NSObjectProtocol {
  func templateWillAppear(_ a: CPTemplate, animated: Bool)
  func templateDidAppear(_ a: CPTemplate, animated: Bool)
  func templateWillDisappear(_ a: CPTemplate, animated: Bool)
  func templateDidDisappear(_ a: CPTemplate, animated: Bool)
}
extension CPInterfaceControllerDelegate {
  public func templateWillAppear(_ a: CPTemplate, animated: Bool) {  }
  public func templateDidAppear(_ a: CPTemplate, animated: Bool) {  }
  public func templateWillDisappear(_ a: CPTemplate, animated: Bool) {  }
  public func templateDidDisappear(_ a: CPTemplate, animated: Bool) {  }
}
@preconcurrency @MainActor public protocol CPSessionConfigurationDelegate: NSObjectProtocol {
  func sessionConfiguration(_ a: CPSessionConfiguration, contentStyleChanged: CPContentStyle)
  func sessionConfiguration(_ a: CPSessionConfiguration, limitedUserInterfacesChanged: CPLimitableUserInterface)
}
extension CPSessionConfigurationDelegate {
  public func sessionConfiguration(_ a: CPSessionConfiguration, contentStyleChanged: CPContentStyle) {  }
  public func sessionConfiguration(_ a: CPSessionConfiguration, limitedUserInterfacesChanged: CPLimitableUserInterface) {  }
}
public struct CPContentStyle: OptionSet {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let dark = CPContentStyle(rawValue: 2)
  public static let light = CPContentStyle(rawValue: 1)
}
public struct CPLimitableUserInterface: OptionSet {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let keyboard = CPLimitableUserInterface(rawValue: 1 << 0)
  public static let lists = CPLimitableUserInterface(rawValue: 1 << 1)
}
@preconcurrency @MainActor open class CPWindow: UIWindow, @unchecked Sendable {
  open var templateApplicationScene: CPTemplateApplicationScene? = nil
  private var _mapButtonSafeAreaLayoutGuide: UILayoutGuide?; open var mapButtonSafeAreaLayoutGuide: UILayoutGuide { get { _mapButtonSafeAreaLayoutGuide ?? _missing() } set { _mapButtonSafeAreaLayoutGuide = newValue } }
}
@preconcurrency @MainActor public protocol CPTabBarTemplateDelegate: NSObjectProtocol {
  func tabBarTemplate(_ a: CPTabBarTemplate, didSelect: CPTemplate)
}
extension CPTabBarTemplateDelegate {
  public func tabBarTemplate(_ a: CPTabBarTemplate, didSelect: CPTemplate) {  }
}
@preconcurrency @MainActor public protocol CPListTemplateDelegate: NSObjectProtocol {
  func listTemplate(_ a: CPListTemplate, didSelect: CPListItem, completionHandler: @escaping () -> Void)
}
extension CPListTemplateDelegate {
  public func listTemplate(_ a: CPListTemplate, didSelect: CPListItem, completionHandler: @escaping () -> Void) { completionHandler() }
}
@preconcurrency @MainActor open class CPGridTemplate: CPTemplate, @unchecked Sendable {
  public static var maximumGridButtonImageSize: CGSize { .zero }
  open var title: String = ""
  open var gridButtons: [CPGridButton] = []
  public convenience init(title: String? = nil, gridButtons: [CPGridButton]) { self.init(); self.gridButtons = gridButtons; if let title { self.title = title } }
  open func updateTitle(_ a: String) { title = a }
  open func updateGridButtons(_ a: [CPGridButton]) { gridButtons = a }
}
@preconcurrency @MainActor open class CPMapTemplate: CPTemplate, @unchecked Sendable {
  open var automaticallyHidesNavigationBar: Bool = false
  open var hidesButtonsWithNavigationBar: Bool = false
  open var guidanceBackgroundColor: UIColor = .clear
  open var mapButtons: [CPMapButton] = []
  open var mapDelegate: (any CPMapTemplateDelegate)? = nil
  open var tripEstimateStyle: CPTripEstimateStyle = .light
  open var currentNavigationAlert: CPNavigationAlert? = nil
  open var isPanningInterfaceVisible: Bool = false
  open func showTripPreviews(_ a: [CPTrip], textConfiguration: CPTripPreviewTextConfiguration? = nil) {  }
  open func showTripPreviews(_ a: [CPTrip], selectedTrip: CPTrip? = nil, textConfiguration: CPTripPreviewTextConfiguration? = nil) {  }
  open func hideTripPreviews() {  }
  open func showRouteChoicesPreview(for a: CPTrip, textConfiguration: CPTripPreviewTextConfiguration? = nil) {  }
  open func updateEstimates(_ a: CPTravelEstimates, for b: CPTrip) {  }
  open func update(_ a: CPTravelEstimates, for b: CPTrip, with: CPTimeRemainingColor) {  }
  open func startNavigationSession(for a: CPTrip) -> CPNavigationSession { CPNavigationSession() }
  open func present(navigationAlert: CPNavigationAlert, animated: Bool) {  }
  open func dismissNavigationAlert(animated: Bool, completion: @escaping (Bool) -> Void) { completion(false) }
  open func showPanel(_ a: CPMapPanel, completion: ((Bool, (any Error)?) -> Void)? = nil) { completion?(false, _unavailable()) }
  open func hidePanel(completion: ((Bool, (any Error)?) -> Void)? = nil) { completion?(false, _unavailable()) }
  open func pushPanel(_ a: CPMapPanel, completion: ((Bool, (any Error)?) -> Void)? = nil) { completion?(false, _unavailable()) }
  open func popPanel(completion: ((Bool, (any Error)?) -> Void)? = nil) { completion?(false, _unavailable()) }
  open func showPanningInterface(animated: Bool) {  }
  open func dismissPanningInterface(animated: Bool) {  }
  @discardableResult open func dismissNavigationAlert(animated: Bool) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in dismissNavigationAlert(animated: animated, completion: { x in done.resume(returning: x) }) } }
  @discardableResult open func showPanel(_ a: CPMapPanel) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in showPanel(a, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  @discardableResult open func hidePanel() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in hidePanel(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  @discardableResult open func pushPanel(_ a: CPMapPanel) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in pushPanel(a, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  @discardableResult open func popPanel() async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in popPanel(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
@preconcurrency @MainActor public protocol CPMapTemplateDelegate: NSObjectProtocol {
  func mapTemplate(_ a: CPMapTemplate, displayStyleFor: CPManeuver) -> CPManeuverDisplayStyle
  func mapTemplateDidShowPanningInterface(_ a: CPMapTemplate)
  func mapTemplateWillDismissPanningInterface(_ a: CPMapTemplate)
  func mapTemplateDidDismissPanningInterface(_ a: CPMapTemplate)
  func mapTemplateDidBeginPanGesture(_ a: CPMapTemplate)
  func mapTemplate(_ a: CPMapTemplate, panBeganWith: CPMapTemplate.PanDirection)
  func mapTemplate(_ a: CPMapTemplate, panWith: CPMapTemplate.PanDirection)
  func mapTemplate(_ a: CPMapTemplate, panEndedWith: CPMapTemplate.PanDirection)
  func mapTemplate(_ a: CPMapTemplate, didEndPanGestureWithVelocity: CGPoint)
  func mapTemplate(_ a: CPMapTemplate, didUpdatePanGestureWithTranslation: CGPoint, velocity: CGPoint)
  func mapTemplateDidBeginZoomGesture(_ a: CPMapTemplate)
  func mapTemplate(_ a: CPMapTemplate, didUpdateZoomGestureWithCenter: CGPoint, scale: CGFloat, velocity: CGFloat)
  func mapTemplate(_ a: CPMapTemplate, didEndZoomGestureWithVelocity: CGFloat)
  func mapTemplateDidBeginRotationGesture(_ a: CPMapTemplate)
  func mapTemplate(_ a: CPMapTemplate, didRotateWithCenter: CGPoint, rotation: CGFloat, velocity: CGFloat)
  func mapTemplate(_ a: CPMapTemplate, rotationDidEndWithVelocity: CGFloat)
  func mapTemplateDidBeginPitchGesture(_ a: CPMapTemplate)
  func mapTemplate(_ a: CPMapTemplate, pitchWithCenter: CGPoint)
  func mapTemplate(_ a: CPMapTemplate, pitchEndedWithCenter: CGPoint)
  func mapTemplate(_ a: CPMapTemplate, selectedPreviewFor: CPTrip, using: CPRouteChoice)
  func mapTemplate(_ a: CPMapTemplate, startedTrip: CPTrip, using: CPRouteChoice)
  func mapTemplateDidCancelNavigation(_ a: CPMapTemplate)
  func mapTemplateShouldProvideNavigationMetadata(_ a: CPMapTemplate) -> Bool
  func mapTemplate(_ a: CPMapTemplate, didRequestToInsert: CPNavigationWaypoint, into: CPRouteSegment, completion: @escaping (CPTravelEstimates) -> Void)
  func mapTemplate(_ a: CPMapTemplate, didRequestToRemove: CPNavigationWaypoint)
  func mapTemplate(_ a: CPMapTemplate, waypoint: CPNavigationWaypoint, accepted: Bool, forSegment: CPRouteSegment?)
  func mapTemplate(_ a: CPMapTemplate, didReceiveRequestForDestination: CPNavigationWaypoint)
  func mapTemplate(_ a: CPMapTemplate, didRequestToRemoveDestination: CPNavigationWaypoint)
  func mapTemplate(_ a: CPMapTemplate, didReceiveUpdatedRouteSource: CPRouteSource)
  func mapTemplateShouldProvideMultiStopRouting(_ a: CPMapTemplate) -> Bool
  func mapTemplate(_ a: CPMapTemplate, didRequestMultiStopCardConfigurationWithCompletion: @escaping (CPMultiStopCardConfiguration) -> Void)
  func mapTemplate(_ a: CPMapTemplate, shouldShowNotificationFor: CPManeuver) -> Bool
  func mapTemplate(_ a: CPMapTemplate, shouldUpdateNotificationFor: CPManeuver, with: CPTravelEstimates) -> Bool
  func mapTemplateShouldProvideRouteSharing(_ a: CPMapTemplate) -> Bool
  func mapTemplate(_ a: CPMapTemplate, didUpdateRouteSharingEnabled: Bool)
  func mapTemplate(_ a: CPMapTemplate, willShareDestinationFor: CPTrip)
  func mapTemplate(_ a: CPMapTemplate, didShareDestinationFor: CPTrip)
  func mapTemplate(_ a: CPMapTemplate, didFailToShareDestinationFor: CPTrip, error: any Error)
  func mapTemplate(_ a: CPMapTemplate, shouldShowNotificationFor: CPNavigationAlert) -> Bool
  func mapTemplate(_ a: CPMapTemplate, willShow: CPNavigationAlert)
  func mapTemplate(_ a: CPMapTemplate, didShow: CPNavigationAlert)
  func mapTemplate(_ a: CPMapTemplate, willDismiss: CPNavigationAlert, dismissalContext: CPNavigationAlert.DismissalContext)
  func mapTemplate(_ a: CPMapTemplate, didDismiss: CPNavigationAlert, dismissalContext: CPNavigationAlert.DismissalContext)
}
extension CPMapTemplateDelegate {
  public func mapTemplate(_ a: CPMapTemplate, displayStyleFor: CPManeuver) -> CPManeuverDisplayStyle { [] }
  public func mapTemplateDidShowPanningInterface(_ a: CPMapTemplate) {  }
  public func mapTemplateWillDismissPanningInterface(_ a: CPMapTemplate) {  }
  public func mapTemplateDidDismissPanningInterface(_ a: CPMapTemplate) {  }
  public func mapTemplateDidBeginPanGesture(_ a: CPMapTemplate) {  }
  public func mapTemplate(_ a: CPMapTemplate, panBeganWith: CPMapTemplate.PanDirection) {  }
  public func mapTemplate(_ a: CPMapTemplate, panWith: CPMapTemplate.PanDirection) {  }
  public func mapTemplate(_ a: CPMapTemplate, panEndedWith: CPMapTemplate.PanDirection) {  }
  public func mapTemplate(_ a: CPMapTemplate, didEndPanGestureWithVelocity: CGPoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, didUpdatePanGestureWithTranslation: CGPoint, velocity: CGPoint) {  }
  public func mapTemplateDidBeginZoomGesture(_ a: CPMapTemplate) {  }
  public func mapTemplate(_ a: CPMapTemplate, didUpdateZoomGestureWithCenter: CGPoint, scale: CGFloat, velocity: CGFloat) {  }
  public func mapTemplate(_ a: CPMapTemplate, didEndZoomGestureWithVelocity: CGFloat) {  }
  public func mapTemplateDidBeginRotationGesture(_ a: CPMapTemplate) {  }
  public func mapTemplate(_ a: CPMapTemplate, didRotateWithCenter: CGPoint, rotation: CGFloat, velocity: CGFloat) {  }
  public func mapTemplate(_ a: CPMapTemplate, rotationDidEndWithVelocity: CGFloat) {  }
  public func mapTemplateDidBeginPitchGesture(_ a: CPMapTemplate) {  }
  public func mapTemplate(_ a: CPMapTemplate, pitchWithCenter: CGPoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, pitchEndedWithCenter: CGPoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, selectedPreviewFor: CPTrip, using: CPRouteChoice) {  }
  public func mapTemplate(_ a: CPMapTemplate, startedTrip: CPTrip, using: CPRouteChoice) {  }
  public func mapTemplateDidCancelNavigation(_ a: CPMapTemplate) {  }
  public func mapTemplateShouldProvideNavigationMetadata(_ a: CPMapTemplate) -> Bool { false }
  public func mapTemplate(_ a: CPMapTemplate, didRequestToInsert: CPNavigationWaypoint, into: CPRouteSegment, completion: @escaping (CPTravelEstimates) -> Void) {  }
  public func mapTemplate(_ a: CPMapTemplate, didRequestToRemove: CPNavigationWaypoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, waypoint: CPNavigationWaypoint, accepted: Bool, forSegment: CPRouteSegment?) {  }
  public func mapTemplate(_ a: CPMapTemplate, didReceiveRequestForDestination: CPNavigationWaypoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, didRequestToRemoveDestination: CPNavigationWaypoint) {  }
  public func mapTemplate(_ a: CPMapTemplate, didReceiveUpdatedRouteSource: CPRouteSource) {  }
  public func mapTemplateShouldProvideMultiStopRouting(_ a: CPMapTemplate) -> Bool { false }
  public func mapTemplate(_ a: CPMapTemplate, didRequestMultiStopCardConfigurationWithCompletion: @escaping (CPMultiStopCardConfiguration) -> Void) {  }
  public func mapTemplate(_ a: CPMapTemplate, shouldShowNotificationFor: CPManeuver) -> Bool { false }
  public func mapTemplate(_ a: CPMapTemplate, shouldUpdateNotificationFor: CPManeuver, with: CPTravelEstimates) -> Bool { false }
  public func mapTemplateShouldProvideRouteSharing(_ a: CPMapTemplate) -> Bool { false }
  public func mapTemplate(_ a: CPMapTemplate, didUpdateRouteSharingEnabled: Bool) {  }
  public func mapTemplate(_ a: CPMapTemplate, willShareDestinationFor: CPTrip) {  }
  public func mapTemplate(_ a: CPMapTemplate, didShareDestinationFor: CPTrip) {  }
  public func mapTemplate(_ a: CPMapTemplate, didFailToShareDestinationFor: CPTrip, error: any Error) {  }
  public func mapTemplate(_ a: CPMapTemplate, shouldShowNotificationFor: CPNavigationAlert) -> Bool { false }
  public func mapTemplate(_ a: CPMapTemplate, willShow: CPNavigationAlert) {  }
  public func mapTemplate(_ a: CPMapTemplate, didShow: CPNavigationAlert) {  }
  public func mapTemplate(_ a: CPMapTemplate, willDismiss: CPNavigationAlert, dismissalContext: CPNavigationAlert.DismissalContext) {  }
  public func mapTemplate(_ a: CPMapTemplate, didDismiss: CPNavigationAlert, dismissalContext: CPNavigationAlert.DismissalContext) {  }
}
public struct CPManeuverDisplayStyle: OptionSet {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let leadingSymbol = CPManeuverDisplayStyle(rawValue: 1 << 0)
  public static let trailingSymbol = CPManeuverDisplayStyle(rawValue: 1 << 1)
  public static let instructionOnly = CPManeuverDisplayStyle(rawValue: 1 << 2)
  public static let symbolOnly = CPManeuverDisplayStyle(rawValue: 3)
}
extension CPMapTemplate { public struct PanDirection: OptionSet {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let down = PanDirection(rawValue: 1 << 0)
  public static let left = PanDirection(rawValue: 1 << 1)
  public static let right = PanDirection(rawValue: 1 << 2)
  public static let up = PanDirection(rawValue: 1 << 3)
} }
extension CPNavigationAlert { public enum DismissalContext: UInt, Sendable {
  case timeout
  case systemDismissed
  case userDismissed
} }
@preconcurrency @MainActor open class CPTripPreviewTextConfiguration: NSObject, @unchecked Sendable {
  open var startButtonTitle: String? = nil
  open var additionalRoutesButtonTitle: String? = nil
  open var overviewButtonTitle: String? = nil
  public convenience init(startButtonTitle: String? = nil, additionalRoutesButtonTitle: String? = nil, overviewButtonTitle: String? = nil) { self.init(); self.startButtonTitle = startButtonTitle; self.additionalRoutesButtonTitle = additionalRoutesButtonTitle; self.overviewButtonTitle = overviewButtonTitle }
}
public enum CPTimeRemainingColor: UInt, Sendable {
  case `default`
  case green
  case orange
  case red
}
public enum CPTripEstimateStyle: UInt, Sendable {
  case light
  case dark
}
@preconcurrency @MainActor open class CPPointOfInterestTemplate: CPTemplate, @unchecked Sendable {
  open var pointOfInterestDelegate: (any CPPointOfInterestTemplateDelegate)? = nil
  open var title: String = ""
  open var pointsOfInterest: [CPPointOfInterest] = []
  open var selectedIndex: Int = 0
  public convenience init(title: String, pointsOfInterest: [CPPointOfInterest], selectedIndex: Int) { self.init(); self.title = title; self.pointsOfInterest = pointsOfInterest; self.selectedIndex = selectedIndex }
  open func setPointsOfInterest(_ a: [CPPointOfInterest], selectedIndex: Int) {  }
}
@preconcurrency @MainActor open class CPPointOfInterest: NSObject, @unchecked Sendable {
  public static var pinImageSize: CGSize { .zero }
  public static var selectedPinImageSize: CGSize { .zero }
  private var _location: MKMapItem?; open var location: MKMapItem { get { _location ?? _missing() } set { _location = newValue } }
  open var pinImage: UIImage? = nil
  open var title: String = ""
  open var subtitle: String? = nil
  open var summary: String? = nil
  open var detailTitle: String? = nil
  open var detailSubtitle: String? = nil
  open var detailSummary: String? = nil
  open var selectedPinImage: UIImage? = nil
  open var primaryButton: CPTextButton? = nil
  open var secondaryButton: CPTextButton? = nil
  open var userInfo: Any? = nil
  public convenience init(location: MKMapItem, title: String, subtitle: String? = nil, summary: String? = nil, detailTitle: String? = nil, detailSubtitle: String? = nil, detailSummary: String? = nil, pinImage: UIImage? = nil) { self.init(); self.location = location; self.title = title; self.subtitle = subtitle; self.summary = summary; self.detailTitle = detailTitle; self.detailSubtitle = detailSubtitle; self.detailSummary = detailSummary; self.pinImage = pinImage }
  public convenience init(location: MKMapItem, title: String, subtitle: String? = nil, summary: String? = nil, detailTitle: String? = nil, detailSubtitle: String? = nil, detailSummary: String? = nil, pinImage: UIImage? = nil, selectedPinImage: UIImage? = nil) { self.init(); self.location = location; self.title = title; self.subtitle = subtitle; self.summary = summary; self.detailTitle = detailTitle; self.detailSubtitle = detailSubtitle; self.detailSummary = detailSummary; self.pinImage = pinImage; self.selectedPinImage = selectedPinImage }
}
@preconcurrency @MainActor public protocol CPPointOfInterestTemplateDelegate: NSObjectProtocol {
  func pointOfInterestTemplate(_ a: CPPointOfInterestTemplate, didChangeMapRegion: MKCoordinateRegion)
  func pointOfInterestTemplate(_ a: CPPointOfInterestTemplate, didSelectPointOfInterest: CPPointOfInterest)
}
extension CPPointOfInterestTemplateDelegate {
  public func pointOfInterestTemplate(_ a: CPPointOfInterestTemplate, didChangeMapRegion: MKCoordinateRegion) {  }
  public func pointOfInterestTemplate(_ a: CPPointOfInterestTemplate, didSelectPointOfInterest: CPPointOfInterest) {  }
}
@preconcurrency @MainActor open class CPInformationTemplate: CPTemplate, @unchecked Sendable {
  open var layout: CPInformationTemplateLayout = .leading
  open var title: String = ""
  open var items: [CPInformationItem] = []
  open var actions: [CPTextButton] = []
  public convenience init(title: String, layout: CPInformationTemplateLayout, items: [CPInformationItem], actions: [CPTextButton]) { self.init(); self.title = title; self.layout = layout; self.items = items; self.actions = actions }
}
public enum CPInformationTemplateLayout: Int, Sendable {
  case leading
  case twoColumn
}
@preconcurrency @MainActor open class CPInformationItem: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var detail: String? = nil
  public convenience init(title: String? = nil, detail: String? = nil) { self.init(); self.title = title; self.detail = detail }
}
@preconcurrency @MainActor open class CPInformationRatingItem: CPInformationItem, @unchecked Sendable {
  open var rating: NSNumber? = nil
  open var maximumRating: NSNumber? = nil
  public convenience init(rating: NSNumber? = nil, maximumRating: NSNumber? = nil, title: String? = nil, detail: String? = nil) { self.init(); self.rating = rating; self.maximumRating = maximumRating }
}
@preconcurrency @MainActor open class CPContactTemplate: CPInformationTemplate, @unchecked Sendable {
  private var _contact: CPContact?; open var contact: CPContact { get { if let it = _contact { return it }; let it: CPContact = CPContact(); _contact = it; return it } set { _contact = newValue } }
  public convenience init(contact: CPContact) { self.init(); self.contact = contact }
}
@preconcurrency @MainActor open class CPContact: CPInformationItem, @unchecked Sendable {
  open var image: UIImage = UIImage()
  open var name: String = ""
  open var subtitle: String? = nil
  open var informativeText: String? = nil
  open var actions: [CPButton]? = nil
  public convenience init(name: String, image: UIImage) { self.init(); self.name = name; self.image = image }
}
@preconcurrency @MainActor open class CPContactCallButton: CPButton, @unchecked Sendable {
  public convenience init(handler: ((CPButton) -> Void)? = nil) { self.init() }
}
@preconcurrency @MainActor open class CPContactDirectionsButton: CPButton, @unchecked Sendable {
  public convenience init(handler: ((CPButton) -> Void)? = nil) { self.init() }
}
@preconcurrency @MainActor open class CPContactMessageButton: CPButton, @unchecked Sendable {
  open var phoneOrEmail: String = ""
  public convenience init(phoneOrEmail: String) { self.init(); self.phoneOrEmail = phoneOrEmail }
}
@preconcurrency @MainActor open class CPSearchTemplate: CPTemplate, @unchecked Sendable {
  open weak var delegate: (any CPSearchTemplateDelegate)? = nil
}
@preconcurrency @MainActor public protocol CPSearchTemplateDelegate: NSObjectProtocol {
  func searchTemplate(_ a: CPSearchTemplate, updatedSearchText: String, completionHandler: @escaping ([CPListItem]) -> Void)
  func searchTemplate(_ a: CPSearchTemplate, selectedResult: CPListItem, completionHandler: @escaping () -> Void)
  func searchTemplateSearchButtonPressed(_ a: CPSearchTemplate)
}
extension CPSearchTemplateDelegate {
  public func searchTemplate(_ a: CPSearchTemplate, updatedSearchText: String, completionHandler: @escaping ([CPListItem]) -> Void) { completionHandler([]) }
  public func searchTemplate(_ a: CPSearchTemplate, selectedResult: CPListItem, completionHandler: @escaping () -> Void) { completionHandler() }
  public func searchTemplateSearchButtonPressed(_ a: CPSearchTemplate) {  }
}
@preconcurrency @MainActor open class CPVoiceControlTemplate: CPTemplate, @unchecked Sendable {
  open var activeStateIdentifier: String? = nil
  open var voiceControlStates: [CPVoiceControlState] = []
  open var backButton: CPBarButton? = nil
  open var leadingNavigationBarButtons: [CPBarButton] = []
  open var trailingNavigationBarButtons: [CPBarButton] = []
  public convenience init(voiceControlStates: [CPVoiceControlState]) { self.init(); self.voiceControlStates = voiceControlStates }
  open func activateVoiceControlState(withIdentifier: String) {  }
}
@preconcurrency @MainActor open class CPVoiceControlState: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var titleVariants: [String]? = nil
  open var image: UIImage? = nil
  open var repeats: Bool = false
  open var actionButtons: [CPButton] = []
  open var backgroundImage: UIImage? = nil
  public static var maximumActionButtonCount: Int { 0 }
  public convenience init(identifier: String, titleVariants: [String]? = nil, image: UIImage? = nil, repeats: Bool) { self.init(); self.identifier = identifier; self.titleVariants = titleVariants; self.image = image; self.repeats = repeats }
  public convenience init(identifier: String, titleVariants: [String]? = nil, image: UIImage? = nil, backgroundImage: UIImage? = nil, repeats: Bool) { self.init(); self.identifier = identifier; self.titleVariants = titleVariants; self.image = image; self.backgroundImage = backgroundImage; self.repeats = repeats }
}
@preconcurrency @MainActor open class CPActionSheetTemplate: CPTemplate, @unchecked Sendable {
  open var title: String? = nil
  open var message: String? = nil
  open var actions: [CPAlertAction] = []
  public convenience init(title: String? = nil, message: String? = nil, actions: [CPAlertAction]) { self.init(); self.title = title; self.message = message; self.actions = actions }
}
@preconcurrency @MainActor open class CPAlertTemplate: CPTemplate, @unchecked Sendable {
  public static var maximumActionCount: Int { 0 }
  open var titleVariants: [String] = []
  open var actions: [CPAlertAction] = []
  public convenience init(titleVariants: [String], actions: [CPAlertAction]) { self.init(); self.titleVariants = titleVariants; self.actions = actions }
}
public typealias CPBarButtonHandler = (CPBarButton) -> Void
public enum CPBarButtonStyle: Int, Sendable {
  case none
  case rounded
}
@preconcurrency @MainActor open class CPMessageComposeBarButton: CPBarButton, @unchecked Sendable {
  public convenience init(image: UIImage) { self.init() }
}
public enum CPListItemAccessoryType: Int, Sendable {
  case none
  case disclosureIndicator
  case cloud
}
public enum CPListItemPlayingIndicatorLocation: Int, Sendable {
  case leading
  case trailing
}
@preconcurrency @MainActor open class CPMessageListItem: NSObject, @unchecked Sendable {
  open var conversationIdentifier: String? = nil
  open var phoneOrEmailAddress: String? = nil
  open var text: String? = nil
  open var detailText: String? = nil
  open var trailingText: String? = nil
  open var leadingDetailTextImage: UIImage? = nil
  private var _leadingConfiguration: CPMessageListItemLeadingConfiguration?; open var leadingConfiguration: CPMessageListItemLeadingConfiguration { get { if let it = _leadingConfiguration { return it }; let it: CPMessageListItemLeadingConfiguration = CPMessageListItemLeadingConfiguration(); _leadingConfiguration = it; return it } set { _leadingConfiguration = newValue } }
  open var trailingConfiguration: CPMessageListItemTrailingConfiguration? = nil
  open var userInfo: Any? = nil
  open var isEnabled: Bool = true
  public convenience init(conversationIdentifier: String, text: String, leadingConfiguration: CPMessageListItemLeadingConfiguration, trailingConfiguration: CPMessageListItemTrailingConfiguration? = nil, detailText: String? = nil, trailingText: String? = nil) { self.init(); self.conversationIdentifier = conversationIdentifier; self.text = text; self.leadingConfiguration = leadingConfiguration; self.trailingConfiguration = trailingConfiguration; self.detailText = detailText; self.trailingText = trailingText }
  public convenience init(fullName: String, phoneOrEmailAddress: String, leadingConfiguration: CPMessageListItemLeadingConfiguration, trailingConfiguration: CPMessageListItemTrailingConfiguration? = nil, detailText: String? = nil, trailingText: String? = nil) { self.init(); self.phoneOrEmailAddress = phoneOrEmailAddress; self.leadingConfiguration = leadingConfiguration; self.trailingConfiguration = trailingConfiguration; self.detailText = detailText; self.trailingText = trailingText }
}
@preconcurrency @MainActor open class CPListImageRowItemRowElement: CPListImageRowItemElement, @unchecked Sendable {
  open var title: String? = nil
  open var subtitle: String? = nil
  public convenience init(image: UIImage, title: String? = nil, subtitle: String? = nil) { self.init(); self.title = title; self.subtitle = subtitle }
}
@preconcurrency @MainActor open class CPListImageRowItemCardElement: CPListImageRowItemElement, @unchecked Sendable {
  open var title: String = ""
  open var subtitle: String? = nil
  open var tintColor: UIColor? = nil
  open var thumbnail: CPThumbnailImage? = nil
  open var showsImageFullHeight: Bool = false
  public static var maximumFullHeightImageSize: CGSize { .zero }
  public convenience init(image: UIImage, showsImageFullHeight: Bool, title: String? = nil, subtitle: String? = nil, tintColor: UIColor? = nil) { self.init(); self.showsImageFullHeight = showsImageFullHeight; self.subtitle = subtitle; self.tintColor = tintColor; if let title { self.title = title } }
  public convenience init(thumbnail: CPThumbnailImage, title: String? = nil, subtitle: String? = nil, tintColor: UIColor? = nil) { self.init(); self.thumbnail = thumbnail; self.subtitle = subtitle; self.tintColor = tintColor; if let title { self.title = title } }
}
@preconcurrency @MainActor open class CPListImageRowItemCondensedElement: CPListImageRowItemElement, @unchecked Sendable {
  open var title: String = ""
  open var subtitle: String? = nil
  open var accessorySymbolName: String? = nil
  open var imageShape: CPListImageRowItemCondensedElement.Shape = .circular
  public convenience init(image: UIImage, imageShape: CPListImageRowItemCondensedElement.Shape, title: String, subtitle: String? = nil, accessorySymbolName: String? = nil) { self.init(); self.imageShape = imageShape; self.title = title; self.subtitle = subtitle; self.accessorySymbolName = accessorySymbolName }
}
extension CPListImageRowItemCondensedElement { public enum Shape: Int, Sendable {
  case circular
  case roundedRectangle
} }
@preconcurrency @MainActor open class CPListImageRowItemImageGridElement: CPListImageRowItemElement, @unchecked Sendable {
  open var title: String = ""
  open var accessorySymbolName: String? = nil
  open var imageShape: CPListImageRowItemImageGridElement.Shape = .circular
  public convenience init(image: UIImage, imageShape: CPListImageRowItemImageGridElement.Shape, title: String, accessorySymbolName: String? = nil) { self.init(); self.imageShape = imageShape; self.title = title; self.accessorySymbolName = accessorySymbolName }
}
extension CPListImageRowItemImageGridElement { public enum Shape: Int, Sendable {
  case circular
  case roundedRectangle
} }
@preconcurrency @MainActor open class CPMessageListItemLeadingConfiguration: NSObject, @unchecked Sendable {
  open var leadingItem: CPMessageLeadingItem = .none
  open var leadingImage: UIImage? = nil
  open var isUnread: Bool = false
  public convenience init(leadingItem: CPMessageLeadingItem, leadingImage: UIImage? = nil, unread: Bool) { self.init(); self.leadingItem = leadingItem; self.leadingImage = leadingImage }
}
public enum CPMessageLeadingItem: Int, Sendable {
  case none
  case pin
  case star
}
@preconcurrency @MainActor open class CPMessageListItemTrailingConfiguration: NSObject, @unchecked Sendable {
  open var trailingItem: CPMessageTrailingItem = .none
  open var trailingImage: UIImage? = nil
  public convenience init(trailingItem: CPMessageTrailingItem, trailingImage: UIImage? = nil) { self.init(); self.trailingItem = trailingItem; self.trailingImage = trailingImage }
}
public enum CPMessageTrailingItem: Int, Sendable {
  case none
  case mute
}
@preconcurrency @MainActor open class CPAssistantCellConfiguration: NSObject, @unchecked Sendable {
  open var assistantAction: CPAssistantCellActionType = .playMedia
  open var position: CPListItem.AssistantCellPosition = .bottom
  open var visibility: CPListItem.AssistantCellVisibility = .always
  public convenience init(position: CPListItem.AssistantCellPosition, visibility: CPListItem.AssistantCellVisibility, assistantAction: CPAssistantCellActionType) { self.init(); self.position = position; self.visibility = visibility; self.assistantAction = assistantAction }
}
public enum CPAssistantCellActionType: Int, Sendable {
  case playMedia
  case startCall
}
extension CPListItem { public enum AssistantCellPosition: Int, Sendable {
  case bottom
  case top
} }
extension CPListItem { public enum AssistantCellVisibility: Int, Sendable {
  case always
  case off
  case whileLimitedUIActive
} }
@preconcurrency @MainActor open class CPListTemplateDetailsHeader: NSObject, @unchecked Sendable {
  public static var maximumActionButtonCount: Int { 0 }
  public static var maximumActionButtonSize: CGSize { .zero }
  private var _thumbnail: CPThumbnailImage?; open var thumbnail: CPThumbnailImage { get { if let it = _thumbnail { return it }; let it: CPThumbnailImage = CPThumbnailImage(); _thumbnail = it; return it } set { _thumbnail = newValue } }
  open var title: String? = nil
  open var subtitle: String? = nil
  open var bodyVariants: [NSAttributedString] = []
  open var actionButtons: [CPButton] = []
  open var wantsAdaptiveBackgroundStyle: Bool = false
  public convenience init(thumbnail: CPThumbnailImage, title: String? = nil, subtitle: String? = nil, actionButtons: [CPButton]) { self.init(); self.thumbnail = thumbnail; self.title = title; self.subtitle = subtitle; self.actionButtons = actionButtons }
  public convenience init(thumbnail: CPThumbnailImage, title: String? = nil, subtitle: String? = nil, bodyVariants: [NSAttributedString], actionButtons: [CPButton]) { self.init(); self.thumbnail = thumbnail; self.title = title; self.subtitle = subtitle; self.bodyVariants = bodyVariants; self.actionButtons = actionButtons }
}
@preconcurrency @MainActor open class CPImageOverlay: NSObject, @unchecked Sendable {
  open var image: UIImage? = nil
  open var text: String? = nil
  open var textColor: UIColor? = nil
  open var backgroundColor: UIColor? = nil
  open var alignment: CPImageOverlay.Alignment = .center
  public convenience init(image: UIImage, alignment: CPImageOverlay.Alignment) { self.init(); self.image = image; self.alignment = alignment }
  public convenience init(text: String, textColor: UIColor, backgroundColor: UIColor, alignment: CPImageOverlay.Alignment) { self.init(); self.text = text; self.textColor = textColor; self.backgroundColor = backgroundColor; self.alignment = alignment }
}
extension CPImageOverlay { public enum Alignment: Int, Sendable {
  case center
  case leading
  case trailing
} }
@preconcurrency @MainActor open class CPSportsOverlay: NSObject, @unchecked Sendable {
  private var _leftTeam: CPNowPlayingSportsTeam?; open var leftTeam: CPNowPlayingSportsTeam { get { if let it = _leftTeam { return it }; let it: CPNowPlayingSportsTeam = CPNowPlayingSportsTeam(); _leftTeam = it; return it } set { _leftTeam = newValue } }
  private var _rightTeam: CPNowPlayingSportsTeam?; open var rightTeam: CPNowPlayingSportsTeam { get { if let it = _rightTeam { return it }; let it: CPNowPlayingSportsTeam = CPNowPlayingSportsTeam(); _rightTeam = it; return it } set { _rightTeam = newValue } }
  open var eventStatus: CPNowPlayingSportsEventStatus? = nil
  public convenience init(leftTeam: CPNowPlayingSportsTeam, rightTeam: CPNowPlayingSportsTeam, eventStatus: CPNowPlayingSportsEventStatus? = nil) { self.init(); self.leftTeam = leftTeam; self.rightTeam = rightTeam; self.eventStatus = eventStatus }
}
@preconcurrency @MainActor open class CPThumbnailImage: NSObject, @unchecked Sendable {
  open var image: UIImage = UIImage()
  open var imageOverlay: CPImageOverlay? = nil
  open var sportsOverlay: CPSportsOverlay? = nil
  public convenience init(image: UIImage) { self.init(); self.image = image }
  public convenience init(image: UIImage, imageOverlay: CPImageOverlay? = nil, sportsOverlay: CPSportsOverlay? = nil) { self.init(); self.image = image; self.imageOverlay = imageOverlay; self.sportsOverlay = sportsOverlay }
  public static func maximumImageSize(forAspectRatio: CGFloat) -> CGSize { .zero }
}
@preconcurrency @MainActor open class CPListImageRowItemElement: NSObject, @unchecked Sendable {
  open var image: UIImage = UIImage()
  public static var maximumImageSize: CGSize { .zero }
  #if !SIM_OBJC_RUNTIME   // Otherwise every object has it.
  open var accessibilityLabel: String? = nil
  #endif
  open var isEnabled: Bool = true
}
@preconcurrency @MainActor public protocol CPListTemplateItem: NSObjectProtocol {
  var text: String? { get }
  var userInfo: Any? { get }
  var isEnabled: Bool { get }
}
extension CPListTemplateItem {
  public var text: String? { nil }
  public var userInfo: Any? { nil }
  public var isEnabled: Bool { false }
}
@preconcurrency @MainActor open class CPMessageGridItemConfiguration: NSObject, @unchecked Sendable {
  open var conversationIdentifier: String = ""
  open var isUnread: Bool = false
  public convenience init(conversationIdentifier: String, unread: Bool) { self.init(); self.conversationIdentifier = conversationIdentifier }
}
@preconcurrency @MainActor open class CPMapButton: UIView, @unchecked Sendable {
  open var image: UIImage? = nil
  open var focusedImage: UIImage? = nil
  open var isEnabled: Bool = true
  public convenience init(handler: ((CPMapButton) -> Void)? = nil) { self.init() }
}
@preconcurrency @MainActor open class CPMapPanel: NSObject, @unchecked Sendable {
  open weak var delegate: (any CPMapPanel.Delegate)? = nil
  open var title: String? = nil
  open var sections: [CPMapPanelSection] = []
  open var buttonConfiguration: CPMapPanelButtonConfiguration? = nil
  public convenience init(title: String? = nil, sections: [CPMapPanelSection], buttonConfiguration: CPMapPanelButtonConfiguration? = nil) { self.init(); self.title = title; self.sections = sections; self.buttonConfiguration = buttonConfiguration }
}
extension CPMapPanel { public protocol Delegate: NSObjectProtocol {
  func panelDidShow(_ a: CPMapPanel)
  func panelDidHide(_ a: CPMapPanel)
} }
extension CPMapPanel.Delegate {
  public func panelDidShow(_ a: CPMapPanel) {  }
  public func panelDidHide(_ a: CPMapPanel) {  }
}
@preconcurrency @MainActor open class CPMapPanelSection: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var items: [CPMapPanelItem] = []
  public convenience init(title: String? = nil, items: [CPMapPanelItem]) { self.init(); self.title = title; self.items = items }
}
@preconcurrency @MainActor open class CPMapPanelItem: NSObject, @unchecked Sendable {
  public convenience init(trip: CPTrip, handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
  public convenience init(travelEstimates: CPTravelEstimates, handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
  public convenience init(routeChoice: CPRouteChoice, handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
  public convenience init(routeDetails: [CPRouteDetail], handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
  public convenience init(chargingStationConnection: CPChargingStationConnection, handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
  public convenience init(mapTemplateWaypoint: CPMapTemplateWaypoint, image: UIImage? = nil, handler: ((CPMapPanelItem, () -> Void) -> Void)? = nil) { self.init() }
}
@preconcurrency @MainActor open class CPMapPanelButtonConfiguration: NSObject, @unchecked Sendable {
  open var secondaryButton: CPButton? = nil
  open var travelEstimates: CPTravelEstimates? = nil
  public convenience init(primaryAction: CPTextButton, secondaryButton: CPButton? = nil, travelEstimates: CPTravelEstimates) { self.init(); self.secondaryButton = secondaryButton; self.travelEstimates = travelEstimates }
}
@preconcurrency @MainActor open class CPChargingStationConnection: NSObject, @unchecked Sendable {
  open var connector: CPChargingStationConnection.Connector = .ccs1
  private var _voltage: Measurement<UnitElectricPotentialDifference>?; open var voltage: Measurement<UnitElectricPotentialDifference> { get { if let it = _voltage { return it }; let it: Measurement<UnitElectricPotentialDifference> = Measurement(value: 0, unit: .baseUnit()); _voltage = it; return it } set { _voltage = newValue } }
  private var _power: Measurement<UnitPower>?; open var power: Measurement<UnitPower> { get { if let it = _power { return it }; let it: Measurement<UnitPower> = Measurement(value: 0, unit: .baseUnit()); _power = it; return it } set { _power = newValue } }
  public convenience init(connector: CPChargingStationConnection.Connector, voltage: Measurement<UnitElectricPotentialDifference>, power: Measurement<UnitPower>) { self.init(); self.connector = connector; self.voltage = voltage; self.power = power }
}
extension CPChargingStationConnection { public enum Connector: Int, Sendable {
  case ccs1
  case ccs2
  case chaDeMo
  case gbtAC
  case gbtDC
  case j1772
  case mennekes
  case nacsAC
  case nacsDC
} }
@preconcurrency @MainActor public protocol CPNowPlayingTemplateObserver {
  func nowPlayingTemplateAlbumArtistButtonTapped(_ a: CPNowPlayingTemplate)
  func nowPlayingTemplateUpNextButtonTapped(_ a: CPNowPlayingTemplate)
}
extension CPNowPlayingTemplateObserver {
  public func nowPlayingTemplateAlbumArtistButtonTapped(_ a: CPNowPlayingTemplate) {  }
  public func nowPlayingTemplateUpNextButtonTapped(_ a: CPNowPlayingTemplate) {  }
}
@preconcurrency @MainActor open class CPNowPlayingModeSports: CPNowPlayingMode, @unchecked Sendable {
  private var _leftTeam: CPNowPlayingSportsTeam?; open var leftTeam: CPNowPlayingSportsTeam { get { if let it = _leftTeam { return it }; let it: CPNowPlayingSportsTeam = CPNowPlayingSportsTeam(); _leftTeam = it; return it } set { _leftTeam = newValue } }
  private var _rightTeam: CPNowPlayingSportsTeam?; open var rightTeam: CPNowPlayingSportsTeam { get { if let it = _rightTeam { return it }; let it: CPNowPlayingSportsTeam = CPNowPlayingSportsTeam(); _rightTeam = it; return it } set { _rightTeam = newValue } }
  open var eventStatus: CPNowPlayingSportsEventStatus? = nil
  open var backgroundArtwork: UIImage? = nil
  public convenience init(leftTeam: CPNowPlayingSportsTeam, rightTeam: CPNowPlayingSportsTeam, eventStatus: CPNowPlayingSportsEventStatus? = nil, backgroundArtwork: UIImage? = nil) { self.init(); self.leftTeam = leftTeam; self.rightTeam = rightTeam; self.eventStatus = eventStatus; self.backgroundArtwork = backgroundArtwork }
}
@preconcurrency @MainActor open class CPNowPlayingMode: NSObject, @unchecked Sendable {
  public static let `default`: CPNowPlayingMode = CPNowPlayingMode()
}
@preconcurrency @MainActor open class CPNowPlayingShuffleButton: CPNowPlayingButton, @unchecked Sendable {
}
@preconcurrency @MainActor open class CPNowPlayingRepeatButton: CPNowPlayingButton, @unchecked Sendable {
}
@preconcurrency @MainActor open class CPNowPlayingPlaybackRateButton: CPNowPlayingButton, @unchecked Sendable {
}
@preconcurrency @MainActor open class CPNowPlayingAddToLibraryButton: CPNowPlayingButton, @unchecked Sendable {
}
@preconcurrency @MainActor open class CPNowPlayingMoreButton: CPNowPlayingButton, @unchecked Sendable {
}
@preconcurrency @MainActor open class CPNowPlayingSportsTeam: NSObject, @unchecked Sendable {
  open var name: String = ""
  private var _logo: CPNowPlayingSportsTeamLogo?; open var logo: CPNowPlayingSportsTeamLogo { get { if let it = _logo { return it }; let it: CPNowPlayingSportsTeamLogo = CPNowPlayingSportsTeamLogo(); _logo = it; return it } set { _logo = newValue } }
  open var isFavorite: Bool = false
  open var teamStandings: String? = nil
  open var eventScore: String = ""
  open var possessionIndicator: UIImage? = nil
  public convenience init(name: String, logo: CPNowPlayingSportsTeamLogo, teamStandings: String? = nil, eventScore: String, possessionIndicator: UIImage? = nil, favorite: Bool) { self.init(); self.name = name; self.logo = logo; self.teamStandings = teamStandings; self.eventScore = eventScore; self.possessionIndicator = possessionIndicator }
}
@preconcurrency @MainActor open class CPNowPlayingSportsTeamLogo: NSObject, @unchecked Sendable {
  open var logo: UIImage? = nil
  open var initials: String? = nil
  public convenience init(teamLogo: UIImage) { self.init() }
  public convenience init(teamInitials: String) { self.init() }
}
@preconcurrency @MainActor open class CPNowPlayingSportsEventStatus: NSObject, @unchecked Sendable {
  open var eventStatusText: [String]? = nil
  open var eventStatusImage: UIImage? = nil
  open var eventClock: CPNowPlayingSportsClock? = nil
  public convenience init(eventStatusText: [String]? = nil, eventStatusImage: UIImage? = nil, eventClock: CPNowPlayingSportsClock? = nil) { self.init(); self.eventStatusText = eventStatusText; self.eventStatusImage = eventStatusImage; self.eventClock = eventClock }
}
@preconcurrency @MainActor open class CPNowPlayingSportsClock: NSObject, @unchecked Sendable {
  open var timeValue: TimeInterval = 0
  open var countsUp: Bool = false
  open var isPaused: Bool = false
  public convenience init(elapsedTime: TimeInterval, paused: Bool) { self.init() }
  public convenience init(timeRemaining: TimeInterval, paused: Bool) { self.init() }
}
extension CPAlertAction { public enum Style: UInt, Sendable {
  case `default`
  case cancel
  case destructive
} }
public typealias CPAlertActionHandler = (CPAlertAction) -> Void
public enum CPTextButtonStyle: Int, Sendable {
  case normal = 0
  case confirm = 2
  case cancel = 1
}
@preconcurrency @MainActor open class CPImageSet: NSObject, @unchecked Sendable {
  open var lightContentImage: UIImage = UIImage()
  open var darkContentImage: UIImage = UIImage()
  public convenience init(lightContentImage: UIImage, darkContentImage: UIImage) { self.init(); self.lightContentImage = lightContentImage; self.darkContentImage = darkContentImage }
}
@preconcurrency @MainActor open class CPPanel: NSObject, @unchecked Sendable {
  open var showsCloseButton: Bool = false
  public static var maximumPanelItemsCount: Int { 0 }
}
@preconcurrency @MainActor open class CPPanelItem: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = true
  open var showsBottomSeparator: Bool = false
  open var userInfo: Any? = nil
  public convenience init(listItem: CPListItem) { self.init() }
  public convenience init(gridButtons: [CPGridButton]) { self.init() }
}
@preconcurrency @MainActor open class CPPanelButtonConfiguration: NSObject, @unchecked Sendable {
  private var _primaryAction: CPTextButton?; open var primaryAction: CPTextButton { get { _primaryAction ?? _missing() } set { _primaryAction = newValue } }
  open var secondaryAction: CPTextButton? = nil
  public convenience init(primaryAction: CPTextButton, secondaryAction: CPTextButton? = nil) { self.init(); self.primaryAction = primaryAction; self.secondaryAction = secondaryAction }
}
@preconcurrency @MainActor open class CPPlaybackConfiguration: NSObject, @unchecked Sendable {
  open var duration: CMTime = .invalid
  open var elapsedTime: CMTime = .invalid
  open var playbackAction: CPPlaybackConfiguration.Action = .none
  open var preferredPresentation: CPPlaybackConfiguration.Presentation = .none
  public convenience init(preferredPresentation: CPPlaybackConfiguration.Presentation, playbackAction: CPPlaybackConfiguration.Action, elapsedTime: CMTime, duration: CMTime) { self.init(); self.preferredPresentation = preferredPresentation; self.playbackAction = playbackAction; self.elapsedTime = elapsedTime; self.duration = duration }
}
extension CPPlaybackConfiguration { public enum Action: Int, Sendable {
  case none
  case pause
  case play
  case replay
} }
extension CPPlaybackConfiguration { public enum Presentation: Int, Sendable {
  case audio
  case none
  case video
} }
@preconcurrency @MainActor public protocol CPPlayableItem {
  var playbackConfiguration: CPPlaybackConfiguration? { get }
}
extension CPPlayableItem {
  public var playbackConfiguration: CPPlaybackConfiguration? { nil }
}
@preconcurrency @MainActor open class CPDashboardController: NSObject, @unchecked Sendable {
  open var shortcutButtons: [CPDashboardButton] = []
}
@preconcurrency @MainActor open class CPDashboardButton: UIView, @unchecked Sendable {
  open var titleVariants: [String] = []
  open var subtitleVariants: [String] = []
  open var image: UIImage = UIImage()
  public convenience init(titleVariants: [String], subtitleVariants: [String], image: UIImage, handler: ((CPDashboardButton) -> Void)? = nil) { self.init(); self.titleVariants = titleVariants; self.subtitleVariants = subtitleVariants; self.image = image }
}
@preconcurrency @MainActor open class CPTemplateApplicationDashboardScene: UIScene, @unchecked Sendable {
  private var _dashboardController: CPDashboardController?; open var dashboardController: CPDashboardController { get { if let it = _dashboardController { return it }; let it: CPDashboardController = CPDashboardController(); _dashboardController = it; return it } set { _dashboardController = newValue } }
  private var _dashboardWindow: UIWindow?; open var dashboardWindow: UIWindow { get { _dashboardWindow ?? _missing() } set { _dashboardWindow = newValue } }
}
@preconcurrency @MainActor public protocol CPTemplateApplicationDashboardSceneDelegate: UISceneDelegate {
  func templateApplicationDashboardScene(_ a: CPTemplateApplicationDashboardScene, didConnect: CPDashboardController, to: UIWindow)
  func templateApplicationDashboardScene(_ a: CPTemplateApplicationDashboardScene, didDisconnect: CPDashboardController, from: UIWindow)
}
extension CPTemplateApplicationDashboardSceneDelegate {
  public func templateApplicationDashboardScene(_ a: CPTemplateApplicationDashboardScene, didConnect: CPDashboardController, to: UIWindow) {  }
  public func templateApplicationDashboardScene(_ a: CPTemplateApplicationDashboardScene, didDisconnect: CPDashboardController, from: UIWindow) {  }
}
@preconcurrency @MainActor open class CPTemplateApplicationInstrumentClusterScene: UIScene, @unchecked Sendable {
  private var _instrumentClusterController: CPInstrumentClusterController?; open var instrumentClusterController: CPInstrumentClusterController { get { if let it = _instrumentClusterController { return it }; let it: CPInstrumentClusterController = CPInstrumentClusterController(); _instrumentClusterController = it; return it } set { _instrumentClusterController = newValue } }
  private var _contentStyle: UIUserInterfaceStyle?; open var contentStyle: UIUserInterfaceStyle { get { if let it = _contentStyle { return it }; let it: UIUserInterfaceStyle = .unspecified; _contentStyle = it; return it } set { _contentStyle = newValue } }
}
@preconcurrency @MainActor public protocol CPTemplateApplicationInstrumentClusterSceneDelegate: UISceneDelegate {
  func templateApplicationInstrumentClusterScene(_ a: CPTemplateApplicationInstrumentClusterScene, didConnect: CPInstrumentClusterController)
  func templateApplicationInstrumentClusterScene(_ a: CPTemplateApplicationInstrumentClusterScene, didDisconnectInstrumentClusterController: CPInstrumentClusterController)
  func contentStyleDidChange(_ a: UIUserInterfaceStyle)
}
extension CPTemplateApplicationInstrumentClusterSceneDelegate {
  public func templateApplicationInstrumentClusterScene(_ a: CPTemplateApplicationInstrumentClusterScene, didConnect: CPInstrumentClusterController) {  }
  public func templateApplicationInstrumentClusterScene(_ a: CPTemplateApplicationInstrumentClusterScene, didDisconnectInstrumentClusterController: CPInstrumentClusterController) {  }
  public func contentStyleDidChange(_ a: UIUserInterfaceStyle) {  }
}
@preconcurrency @MainActor open class CPInstrumentClusterController: NSObject, @unchecked Sendable {
  open var instrumentClusterWindow: UIWindow? = nil
  open var inactiveDescriptionVariants: [String] = []
  open var attributedInactiveDescriptionVariants: [NSAttributedString] = []
  open var speedLimitSetting: CPInstrumentClusterSetting = .disabled
  open var compassSetting: CPInstrumentClusterSetting = .disabled
  open weak var delegate: (any CPInstrumentClusterControllerDelegate)? = nil
}
@preconcurrency @MainActor public protocol CPInstrumentClusterControllerDelegate: NSObjectProtocol {
  func instrumentClusterControllerDidConnect(_ a: UIWindow)
  func instrumentClusterControllerDidDisconnectWindow(_ a: UIWindow)
  func instrumentClusterController(_ a: CPInstrumentClusterController, didChangeSpeedLimitSetting: CPInstrumentClusterSetting)
  func instrumentClusterController(_ a: CPInstrumentClusterController, didChangeCompassSetting: CPInstrumentClusterSetting)
  func instrumentClusterControllerDidZoom(in a: CPInstrumentClusterController)
  func instrumentClusterControllerDidZoomOut(_ a: CPInstrumentClusterController)
}
extension CPInstrumentClusterControllerDelegate {
  public func instrumentClusterControllerDidConnect(_ a: UIWindow) {  }
  public func instrumentClusterControllerDidDisconnectWindow(_ a: UIWindow) {  }
  public func instrumentClusterController(_ a: CPInstrumentClusterController, didChangeSpeedLimitSetting: CPInstrumentClusterSetting) {  }
  public func instrumentClusterController(_ a: CPInstrumentClusterController, didChangeCompassSetting: CPInstrumentClusterSetting) {  }
  public func instrumentClusterControllerDidZoom(in a: CPInstrumentClusterController) {  }
  public func instrumentClusterControllerDidZoomOut(_ a: CPInstrumentClusterController) {  }
}
public enum CPInstrumentClusterSetting: UInt, Sendable {
  case disabled = 2
  case enabled = 1
  case unspecified = 0
  case userPreference = 3
}
@preconcurrency @MainActor open class CPNavigationSession: NSObject, @unchecked Sendable {
  private var _trip: CPTrip?; open var trip: CPTrip { get { if let it = _trip { return it }; let it: CPTrip = CPTrip(); _trip = it; return it } set { _trip = newValue } }
  open var upcomingManeuvers: [CPManeuver] = []
  open var maneuverState: CPManeuverState = .prepare
  open var currentRoadNameVariants: [String] = []
  open var currentLaneGuidance: CPLaneGuidance? = nil
  private var _currentSegment: CPRouteSegment?; open var currentSegment: CPRouteSegment { get { if let it = _currentSegment { return it }; let it: CPRouteSegment = CPRouteSegment(); _currentSegment = it; return it } set { _currentSegment = newValue } }
  open var isRouteSharingEnabled: Bool = false
  open var isRouteSharingSupported: Bool = false
  open var optionsPanel: CPMapPanel? = nil
  open var routeSegments: [CPRouteSegment] = []
  open func pauseTrip(for a: CPNavigationSession.PauseReason, description: String? = nil) {  }
  open func pauseTrip(for a: CPNavigationSession.PauseReason, description: String? = nil, turnCardColor: UIColor? = nil) {  }
  open func resumeTrip(updatedRouteInformation: CPRouteInformation) {  }
  open func finishTrip() {  }
  open func cancelTrip() {  }
  open func add(_ a: [CPManeuver]) {  }
  open func add(_ a: [CPLaneGuidance]) {  }
  open func updateEstimates(_ a: CPTravelEstimates, for b: CPManeuver) {  }
  open func addRouteSegments(_ a: [CPRouteSegment]) {  }
  open func resumeNavigation(updatedTrip: CPTrip, routeSegments: [CPRouteSegment], currentSegment: CPRouteSegment, rerouteReason: CPRerouteReason) {  }
  open func resumeTrip(updatedRouteSegments: [CPRouteSegment], currentSegment: CPRouteSegment, rerouteReason: CPRerouteReason) {  }
}
extension CPNavigationSession { public enum PauseReason: UInt, Sendable {
  case arrived
  case loading
  case locating
  case proceedToRoute
  case rerouting
} }
@preconcurrency @MainActor open class CPManeuver: NSObject, @unchecked Sendable {
  open var instructionVariants: [String] = []
  open var dashboardInstructionVariants: [String] = []
  open var notificationInstructionVariants: [String] = []
  open var attributedInstructionVariants: [NSAttributedString] = []
  open var dashboardAttributedInstructionVariants: [NSAttributedString] = []
  open var notificationAttributedInstructionVariants: [NSAttributedString] = []
  open var initialTravelEstimates: CPTravelEstimates? = nil
  open var symbolImage: UIImage? = nil
  open var dashboardSymbolImage: UIImage? = nil
  open var notificationSymbolImage: UIImage? = nil
  open var symbolSet: CPImageSet? = nil
  open var junctionImage: UIImage? = nil
  open var dashboardJunctionImage: UIImage? = nil
  open var junctionType: CPJunctionType = .intersection
  open var junctionExitAngle: Measurement<UnitAngle>? = nil
  open var junctionElementAngles: Set<Measurement<UnitAngle>>? = nil
  open var maneuverType: CPManeuverType = .arriveAtDestination
  open var roadFollowingManeuverVariants: [String]? = nil
  private var _linkedLaneGuidance: CPLaneGuidance?; open var linkedLaneGuidance: CPLaneGuidance { get { if let it = _linkedLaneGuidance { return it }; let it: CPLaneGuidance = CPLaneGuidance(); _linkedLaneGuidance = it; return it } set { _linkedLaneGuidance = newValue } }
  open var highwayExitLabel: String = ""
  open var trafficSide: CPTrafficSide = .right
  open var userInfo: Any? = nil
  open var cardBackgroundColor: UIColor? = nil
}
@preconcurrency @MainActor open class CPTravelEstimates: NSObject, @unchecked Sendable {
  private var _distanceRemaining: Measurement<UnitLength>?; open var distanceRemaining: Measurement<UnitLength> { get { if let it = _distanceRemaining { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _distanceRemaining = it; return it } set { _distanceRemaining = newValue } }
  private var _distanceRemainingToDisplay: Measurement<UnitLength>?; open var distanceRemainingToDisplay: Measurement<UnitLength> { get { if let it = _distanceRemainingToDisplay { return it }; let it: Measurement<UnitLength> = Measurement(value: 0, unit: .baseUnit()); _distanceRemainingToDisplay = it; return it } set { _distanceRemainingToDisplay = newValue } }
  open var timeRemaining: TimeInterval = 0
  open var routeDetails: [CPRouteDetail] = []
  public convenience init(distanceRemaining: Measurement<UnitLength>, timeRemaining: TimeInterval) { self.init(); self.distanceRemaining = distanceRemaining; self.timeRemaining = timeRemaining }
  public convenience init(distanceRemaining: Measurement<UnitLength>, distanceRemainingToDisplay: Measurement<UnitLength>, timeRemaining: TimeInterval) { self.init(); self.distanceRemaining = distanceRemaining; self.distanceRemainingToDisplay = distanceRemainingToDisplay; self.timeRemaining = timeRemaining }
  public convenience init(distanceRemaining: Measurement<UnitLength>, distanceRemainingToDisplay: Measurement<UnitLength>, timeRemaining: TimeInterval, routeDetails: [CPRouteDetail]) { self.init(); self.distanceRemaining = distanceRemaining; self.distanceRemainingToDisplay = distanceRemainingToDisplay; self.timeRemaining = timeRemaining; self.routeDetails = routeDetails }
}
@preconcurrency @MainActor open class CPTrip: NSObject, @unchecked Sendable {
  private var _originWaypoint: CPNavigationWaypoint?; open var originWaypoint: CPNavigationWaypoint { get { if let it = _originWaypoint { return it }; let it: CPNavigationWaypoint = CPNavigationWaypoint(); _originWaypoint = it; return it } set { _originWaypoint = newValue } }
  private var _destinationWaypoint: CPNavigationWaypoint?; open var destinationWaypoint: CPNavigationWaypoint { get { if let it = _destinationWaypoint { return it }; let it: CPNavigationWaypoint = CPNavigationWaypoint(); _destinationWaypoint = it; return it } set { _destinationWaypoint = newValue } }
  open var routeChoices: [CPRouteChoice] = []
  open var userInfo: Any? = nil
  private var _origin: MKMapItem?; open var origin: MKMapItem { get { _origin ?? _missing() } set { _origin = newValue } }
  private var _destination: MKMapItem?; open var destination: MKMapItem { get { _destination ?? _missing() } set { _destination = newValue } }
  open var destinationNameVariants: [String]? = nil
  open var hasShareableDestination: Bool = false
  open var routeSegmentsAvailableForRegion: Bool = false
  public convenience init(originWaypoint: CPNavigationWaypoint, destinationWaypoint: CPNavigationWaypoint, routeChoices: [CPRouteChoice]) { self.init(); self.originWaypoint = originWaypoint; self.destinationWaypoint = destinationWaypoint; self.routeChoices = routeChoices }
  public convenience init(origin: MKMapItem, destination: MKMapItem, routeChoices: [CPRouteChoice]) { self.init(); self.origin = origin; self.destination = destination; self.routeChoices = routeChoices }
}
@preconcurrency @MainActor open class CPMapTemplateWaypoint: NSObject, @unchecked Sendable {
  private var _waypoint: CPNavigationWaypoint?; open var waypoint: CPNavigationWaypoint { get { if let it = _waypoint { return it }; let it: CPNavigationWaypoint = CPNavigationWaypoint(); _waypoint = it; return it } set { _waypoint = newValue } }
  private var _travelEstimates: CPTravelEstimates?; open var travelEstimates: CPTravelEstimates { get { if let it = _travelEstimates { return it }; let it: CPTravelEstimates = CPTravelEstimates(); _travelEstimates = it; return it } set { _travelEstimates = newValue } }
  public convenience init(waypoint: CPNavigationWaypoint, travelEstimates: CPTravelEstimates) { self.init(); self.waypoint = waypoint; self.travelEstimates = travelEstimates }
}
@preconcurrency @MainActor open class CPNavigationWaypoint: NSObject, @unchecked Sendable {
  open var addressVariants: [String] = []
  open var nameVariants: [String] = []
  private var _centerPoint: CPLocationCoordinate3D?; open var centerPoint: CPLocationCoordinate3D { get { if let it = _centerPoint { return it }; let it: CPLocationCoordinate3D = CPLocationCoordinate3D(); _centerPoint = it; return it } set { _centerPoint = newValue } }
  open var entryPoints: [CPLocationCoordinate3D] = []
  open var locationThreshold: Measurement<UnitLength>? = nil
  open var timeZone: TimeZone? = nil
  open var name: String? = nil
  open var address: String? = nil
  public convenience init(centerPoint: CPLocationCoordinate3D, locationThreshold: Measurement<UnitLength>? = nil, name: String? = nil, address: String? = nil, entryPoints: [CPLocationCoordinate3D], timeZone: TimeZone? = nil) { self.init(); self.centerPoint = centerPoint; self.locationThreshold = locationThreshold; self.name = name; self.address = address; self.entryPoints = entryPoints; self.timeZone = timeZone }
  public convenience init(centerPoint: CPLocationCoordinate3D, locationThreshold: Measurement<UnitLength>? = nil, nameVariants: [String], addressVariants: [String], entryPoints: [CPLocationCoordinate3D], timeZone: TimeZone? = nil) { self.init(); self.centerPoint = centerPoint; self.locationThreshold = locationThreshold; self.nameVariants = nameVariants; self.addressVariants = addressVariants; self.entryPoints = entryPoints; self.timeZone = timeZone }
  public convenience init(mapItem: MKMapItem, locationThreshold: Measurement<UnitLength>? = nil, entryPoints: [CPLocationCoordinate3D]) { self.init(); self.locationThreshold = locationThreshold; self.entryPoints = entryPoints }
}
@preconcurrency @MainActor open class CPMultiStopCardConfiguration: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var image: UIImage? = nil
  open var buttons: [CPTextButton] = []
  public convenience init(title: String? = nil, buttons: [CPTextButton]) { self.init(); self.title = title; self.buttons = buttons }
  public convenience init(title: String? = nil, buttons: [CPTextButton], image: UIImage? = nil) { self.init(); self.title = title; self.buttons = buttons; self.image = image }
}
@preconcurrency @MainActor open class CPRouteChoice: NSObject, @unchecked Sendable {
  open var summaryVariants: [String] = []
  open var additionalInformationVariants: [String]? = nil
  open var selectionSummaryVariants: [String]? = nil
  open var userInfo: Any? = nil
  open var travelEstimates: CPTravelEstimates? = nil
  public convenience init(summaryVariants: [String], additionalInformationVariants: [String], selectionSummaryVariants: [String]) { self.init(); self.summaryVariants = summaryVariants; self.additionalInformationVariants = additionalInformationVariants; self.selectionSummaryVariants = selectionSummaryVariants }
  public convenience init(summaryVariants: [String], additionalInformationVariants: [String], selectionSummaryVariants: [String], travelEstimates: CPTravelEstimates? = nil) { self.init(); self.summaryVariants = summaryVariants; self.additionalInformationVariants = additionalInformationVariants; self.selectionSummaryVariants = selectionSummaryVariants; self.travelEstimates = travelEstimates }
}
@preconcurrency @MainActor open class CPRouteInformation: NSObject, @unchecked Sendable {
  private var _currentLaneGuidance: CPLaneGuidance?; open var currentLaneGuidance: CPLaneGuidance { get { if let it = _currentLaneGuidance { return it }; let it: CPLaneGuidance = CPLaneGuidance(); _currentLaneGuidance = it; return it } set { _currentLaneGuidance = newValue } }
  open var currentManeuvers: [CPManeuver] = []
  open var laneGuidances: [CPLaneGuidance] = []
  private var _maneuverTravelEstimates: CPTravelEstimates?; open var maneuverTravelEstimates: CPTravelEstimates { get { if let it = _maneuverTravelEstimates { return it }; let it: CPTravelEstimates = CPTravelEstimates(); _maneuverTravelEstimates = it; return it } set { _maneuverTravelEstimates = newValue } }
  open var maneuvers: [CPManeuver] = []
  private var _tripTravelEstimates: CPTravelEstimates?; open var tripTravelEstimates: CPTravelEstimates { get { if let it = _tripTravelEstimates { return it }; let it: CPTravelEstimates = CPTravelEstimates(); _tripTravelEstimates = it; return it } set { _tripTravelEstimates = newValue } }
  public convenience init(maneuvers: [CPManeuver], laneGuidances: [CPLaneGuidance], currentManeuvers: [CPManeuver], currentLaneGuidance: CPLaneGuidance, trip: CPTravelEstimates, maneuverTravelEstimates: CPTravelEstimates) { self.init(); self.maneuvers = maneuvers; self.laneGuidances = laneGuidances; self.currentManeuvers = currentManeuvers; self.currentLaneGuidance = currentLaneGuidance; self.maneuverTravelEstimates = maneuverTravelEstimates }
  public convenience init(maneuvers: [CPManeuver], laneGuidances: [CPLaneGuidance], currentManeuvers: [CPManeuver], currentLaneGuidance: CPLaneGuidance, tripTravelEstimates: CPTravelEstimates, maneuverTravelEstimates: CPTravelEstimates) { self.init(); self.maneuvers = maneuvers; self.laneGuidances = laneGuidances; self.currentManeuvers = currentManeuvers; self.currentLaneGuidance = currentLaneGuidance; self.tripTravelEstimates = tripTravelEstimates; self.maneuverTravelEstimates = maneuverTravelEstimates }
}
@preconcurrency @MainActor open class CPRouteDetail: NSObject, @unchecked Sendable {
  open var symbolTintColor: UIColor? = nil
  public convenience init(HOV: String) { self.init() }
  public convenience init(batteryLevel: Double) { self.init() }
  public convenience init(carbonFootprint: Measurement<UnitMass>) { self.init() }
  public convenience init(ecoScore: Double) { self.init() }
  public convenience init(emissions: Measurement<UnitMass>) { self.init() }
  public convenience init(fuelEnergy: Measurement<UnitEnergy>) { self.init() }
  public convenience init(fuelLevel: Measurement<UnitVolume>) { self.init() }
  public convenience init(fuelMass: Measurement<UnitMass>) { self.init() }
  public convenience init(hov: String) { self.init() }
  public convenience init(info: String) { self.init() }
  public convenience init(kilowattHours: Measurement<UnitEnergy>) { self.init() }
  public convenience init(parking: String) { self.init() }
  public convenience init(rating: Double) { self.init() }
  public convenience init(symbolName: String, value: String) { self.init() }
  public convenience init(tollAmount: Double, locale: Locale) { self.init() }
  public convenience init(trafficLights: Int) { self.init() }
  public convenience init(warning: String) { self.init() }
}
@preconcurrency @MainActor open class CPRouteSegment: NSObject, @unchecked Sendable {
  open var coordinates: [CPLocationCoordinate3D] = []
  private var _currentLaneGuidance: CPLaneGuidance?; open var currentLaneGuidance: CPLaneGuidance { get { if let it = _currentLaneGuidance { return it }; let it: CPLaneGuidance = CPLaneGuidance(); _currentLaneGuidance = it; return it } set { _currentLaneGuidance = newValue } }
  open var currentManeuvers: [CPManeuver] = []
  private var _destination: CPNavigationWaypoint?; open var destination: CPNavigationWaypoint { get { if let it = _destination { return it }; let it: CPNavigationWaypoint = CPNavigationWaypoint(); _destination = it; return it } set { _destination = newValue } }
  open var identifier: UUID = UUID()
  open var laneGuidances: [CPLaneGuidance] = []
  private var _maneuverTravelEstimates: CPTravelEstimates?; open var maneuverTravelEstimates: CPTravelEstimates { get { if let it = _maneuverTravelEstimates { return it }; let it: CPTravelEstimates = CPTravelEstimates(); _maneuverTravelEstimates = it; return it } set { _maneuverTravelEstimates = newValue } }
  open var maneuvers: [CPManeuver] = []
  private var _origin: CPNavigationWaypoint?; open var origin: CPNavigationWaypoint { get { if let it = _origin { return it }; let it: CPNavigationWaypoint = CPNavigationWaypoint(); _origin = it; return it } set { _origin = newValue } }
  private var _tripTravelEstimates: CPTravelEstimates?; open var tripTravelEstimates: CPTravelEstimates { get { if let it = _tripTravelEstimates { return it }; let it: CPTravelEstimates = CPTravelEstimates(); _tripTravelEstimates = it; return it } set { _tripTravelEstimates = newValue } }
  public convenience init(origin: CPNavigationWaypoint, destination: CPNavigationWaypoint, maneuvers: [CPManeuver], laneGuidances: [CPLaneGuidance], currentManeuvers: [CPManeuver], currentLaneGuidance: CPLaneGuidance, tripTravelEstimates: CPTravelEstimates, maneuverTravelEstimates: CPTravelEstimates, coordinates: [CPLocationCoordinate3D]) { self.init(); self.origin = origin; self.destination = destination; self.maneuvers = maneuvers; self.laneGuidances = laneGuidances; self.currentManeuvers = currentManeuvers; self.currentLaneGuidance = currentLaneGuidance; self.tripTravelEstimates = tripTravelEstimates; self.maneuverTravelEstimates = maneuverTravelEstimates; self.coordinates = coordinates }
}
public enum CPRerouteReason: Int, Sendable {
  case alternateRoute = 3
  case missedTurn = 1
  case offline = 2
  case mandated = 5
  case waypointModified = 4
  case unknown = 0
}
public enum CPRouteSource: UInt, Sendable {
  case sourceInactive = 0
  case sourceVehicle = 5
  case sourceiOSDestinationsOnly = 4
  case sourceiOSRouteDestinationsModified = 3
  case sourceiOSRouteModified = 2
  case sourceiOSUnchanged = 1
}
public enum CPManeuverState: Int, Sendable {
  case prepare = 2
  case initial = 1
  case execute = 3
  case `continue` = 0
}
public enum CPManeuverType: UInt, Sendable {
  case arriveAtDestination = 12
  case arriveAtDestinationLeft = 24
  case arriveAtDestinationRight = 25
  case arriveEndOfDirections = 27
  case arriveEndOfNavigation = 10
  case changeFerry = 17
  case changeHighway = 51
  case changeHighwayLeft = 52
  case changeHighwayRight = 53
  case enterRoundabout = 6
  case enter_Ferry = 15
  case exitFerry = 16
  case exitRoundabout = 7
  case followRoad = 5
  case highwayOffRampLeft = 22
  case highwayOffRampRight = 23
  case keepLeft = 13
  case keepRight = 14
  case leftTurn = 1
  case leftTurnAtEnd = 20
  case noTurn = 0
  case offRamp = 8
  case onRamp = 9
  case rightTurn = 2
  case rightTurnAtEnd = 21
  case roundaboutExit1 = 28
  case roundaboutExit10 = 37
  case roundaboutExit11 = 38
  case roundaboutExit12 = 39
  case roundaboutExit13 = 40
  case roundaboutExit14 = 41
  case roundaboutExit15 = 42
  case roundaboutExit16 = 43
  case roundaboutExit17 = 44
  case roundaboutExit18 = 45
  case roundaboutExit19 = 46
  case roundaboutExit2 = 29
  case roundaboutExit3 = 30
  case roundaboutExit4 = 31
  case roundaboutExit5 = 32
  case roundaboutExit6 = 33
  case roundaboutExit7 = 34
  case roundaboutExit8 = 35
  case roundaboutExit9 = 36
  case sharpLeftTurn = 47
  case sharpRightTurn = 48
  case slightLeftTurn = 49
  case slightRightTurn = 50
  case startRoute = 11
  case startRouteWithUTurn = 18
  case straightAhead = 3
  case uTurn = 4
  case uTurnAtRoundabout = 19
  case uTurnWhenPossible = 26
}
public struct CPLocationCoordinate3D: @unchecked Sendable {
  private var _altitude: CLLocationDistance?; public var altitude: CLLocationDistance { get { _altitude ?? _missing() } set { _altitude = newValue } }
  private var _latitude: CLLocationDegrees?; public var latitude: CLLocationDegrees { get { _latitude ?? _missing() } set { _latitude = newValue } }
  private var _longitude: CLLocationDegrees?; public var longitude: CLLocationDegrees { get { _longitude ?? _missing() } set { _longitude = newValue } }
  public init() {  }
  public init(latitude: CLLocationDegrees, longitude: CLLocationDegrees, altitude: CLLocationDistance) { self.latitude = latitude; self.longitude = longitude; self.altitude = altitude }
}
@preconcurrency @MainActor open class CPLane: NSObject, @unchecked Sendable {
  private var _primaryAngle: Measurement<UnitAngle>?; open var primaryAngle: Measurement<UnitAngle> { get { if let it = _primaryAngle { return it }; let it: Measurement<UnitAngle> = Measurement(value: 0, unit: .baseUnit()); _primaryAngle = it; return it } set { _primaryAngle = newValue } }
  open var secondaryAngles: [Measurement<UnitAngle>] = []
  open var status: CPLaneStatus = .notGood
  open var angles: [Measurement<UnitAngle>] = []
  open var highlightedAngle: Measurement<UnitAngle>? = nil
  public convenience init(angles: [Measurement<UnitAngle>]) { self.init(); self.angles = angles }
  public convenience init(angles: [Measurement<UnitAngle>], highlightedAngle: Measurement<UnitAngle>, isPreferred: Bool) { self.init(); self.angles = angles; self.highlightedAngle = highlightedAngle }
}
public enum CPLaneStatus: Int, Sendable {
  case notGood
  case good
  case preferred
}
@preconcurrency @MainActor open class CPLaneGuidance: NSObject, @unchecked Sendable {
  open var instructionVariants: [String] = []
  open var lanes: [CPLane] = []
}
public enum CPJunctionType: UInt, Sendable {
  case intersection
  case roundabout
}
public enum CPTrafficSide: UInt, Sendable {
  case right
  case left
}
@preconcurrency @MainActor open class CPNavigationAlert: NSObject, @unchecked Sendable {
  open var titleVariants: [String] = []
  open var subtitleVariants: [String] = []
  open var image: UIImage? = nil
  open var imageSet: CPImageSet? = nil
  open var alertImage: UIImage? = nil
  open var avatarImage: UIImage? = nil
  public static var maximumAlertImageSize: CGSize { .zero }
  public static var maximumAvatarImageSize: CGSize { .zero }
  open var actions: [CPAlertAction] = []
  private var _primaryAction: CPAlertAction?; open var primaryAction: CPAlertAction { get { if let it = _primaryAction { return it }; let it: CPAlertAction = CPAlertAction(); _primaryAction = it; return it } set { _primaryAction = newValue } }
  open var secondaryAction: CPAlertAction? = nil
  public static var maximumActionsCount: Int { 0 }
  open var showsCloseButton: Bool = false
  open var duration: TimeInterval = 0
  public convenience init(titleVariants: [String], subtitleVariants: [String]? = nil, image: UIImage? = nil, primaryAction: CPAlertAction, secondaryAction: CPAlertAction? = nil, duration: TimeInterval) { self.init(); self.titleVariants = titleVariants; self.image = image; self.primaryAction = primaryAction; self.secondaryAction = secondaryAction; self.duration = duration; if let subtitleVariants { self.subtitleVariants = subtitleVariants } }
  public convenience init(titleVariants: [String], subtitleVariants: [String], avatarImage: UIImage? = nil, alert: UIImage? = nil, actions: [CPAlertAction], duration: TimeInterval) { self.init(); self.titleVariants = titleVariants; self.subtitleVariants = subtitleVariants; self.avatarImage = avatarImage; self.actions = actions; self.duration = duration }
  public convenience init(titleVariants: [String], subtitleVariants: [String], avatarImage: UIImage? = nil, alertImage: UIImage? = nil, actions: [CPAlertAction], duration: TimeInterval) { self.init(); self.titleVariants = titleVariants; self.subtitleVariants = subtitleVariants; self.avatarImage = avatarImage; self.alertImage = alertImage; self.actions = actions; self.duration = duration }
  public convenience init(titleVariants: [String], subtitleVariants: [String]? = nil, imageSet: CPImageSet? = nil, primaryAction: CPAlertAction, secondaryAction: CPAlertAction? = nil, duration: TimeInterval) { self.init(); self.titleVariants = titleVariants; self.imageSet = imageSet; self.primaryAction = primaryAction; self.secondaryAction = secondaryAction; self.duration = duration; if let subtitleVariants { self.subtitleVariants = subtitleVariants } }
  open func updateTitleVariants(_ a: [String], subtitleVariants: [String]) {  }
  open func updateTitleVariants(_ a: [String], subtitleVariants: [String], avatarImage: UIImage? = nil, alert: UIImage? = nil, actions: [CPAlertAction], duration: TimeInterval) {  }
}
@preconcurrency @MainActor public protocol CPApplicationDelegate: UIApplicationDelegate {
  func application(_ a: UIApplication, didConnectCarInterfaceController: CPInterfaceController, to: CPWindow)
  func application(_ a: UIApplication, didDisconnectCarInterfaceController: CPInterfaceController, from: CPWindow)
  func application(_ a: UIApplication, didSelect: CPNavigationAlert)
  func application(_ a: UIApplication, didSelect: CPManeuver)
}
extension CPApplicationDelegate {
  public func application(_ a: UIApplication, didConnectCarInterfaceController: CPInterfaceController, to: CPWindow) {  }
  public func application(_ a: UIApplication, didDisconnectCarInterfaceController: CPInterfaceController, from: CPWindow) {  }
  public func application(_ a: UIApplication, didSelect: CPNavigationAlert) {  }
  public func application(_ a: UIApplication, didSelect: CPManeuver) {  }
}
public let CPMaximumListSectionImageSize: CGSize = .zero
public let CPMaximumNumberOfGridImages: Int = 24
public let CPMaximumMessageItemImageSize: CGSize = .zero
public let CPMaximumMessageItemLeadingDetailTextImageSize: CGSize = .zero
public let CPGridTemplateMaximumItems: Int = 8
public let CPNowPlayingButtonMaximumImageSize: CGSize = .zero
public let CPButtonMaximumImageSize: CGSize = .zero
public func NSStringFromCPRerouteReason(_ a: CPRerouteReason) -> String! { nil }
public func NSStringFromCPManeuverType(_ a: CPManeuverType) -> String! { nil }
public func NSStringFromCPJunctionType(_ a: CPJunctionType) -> String! { nil }
public func NSStringFromCPLaneStatus(_ a: CPLaneStatus) -> String! { nil }
public func NSStringFromCPTrafficSide(_ a: CPTrafficSide) -> String! { nil }
public let CPNavigationAlertMinimumDuration: TimeInterval = 0
public let CarPlayErrorDomain: String = "CarPlayErrorDomain"
