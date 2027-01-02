// The names of Apple's SharedWithYou, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("SharedWithYou: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class SWAttributionView: UIView, @unchecked Sendable {
  open var backgroundStyle: SWAttributionView.BackgroundStyle = .`default`
  open var displayContext: SWAttributionView.DisplayContext = .summary
  open var highlight: SWHighlight? = nil
  private var _highlightMenu: UIMenu?; open var highlightMenu: UIMenu { get { _highlightMenu ?? _missing() } set { _highlightMenu = newValue } }
  open var horizontalAlignment: SWAttributionView.HorizontalAlignment = .`default`
  open var menuTitleForHideAction: String? = nil
  open var preferredMaxLayoutWidth: CGFloat = 0
  open var supplementalMenu: UIMenu? = nil
}
extension SWAttributionView { public enum BackgroundStyle: Int, Sendable {
  case `default`
  case color
  case material
} }
extension SWAttributionView { public enum DisplayContext: Int, Sendable {
  case summary
  case detail
} }
extension SWAttributionView { public enum HorizontalAlignment: Int, Sendable {
  case `default`
  case leading
  case center
  case trailing
} }
open class SWHighlight: NSObject, @unchecked Sendable {
  private var _identifier: (any NSCopying & NSSecureCoding)?; open var identifier: any NSCopying & NSSecureCoding { get { _identifier ?? _missing() } set { _identifier = newValue } }
  open var url: URL = URL(fileURLWithPath: "/")
}
open class SWHighlightCenter: NSObject, @unchecked Sendable {
  open weak var delegate: (any SWHighlightCenterDelegate)? = nil
  open var highlights: [SWHighlight] = []
  public static var highlightCollectionTitle: String { "" }
  public static var isSystemCollaborationSupportAvailable: Bool { false }
  open func collaborationHighlight(forIdentifier: String) throws -> SWCollaborationHighlight { throw _unavailable() }
  open func getCollaborationHighlight(for a: URL, completionHandler: @escaping (SWCollaborationHighlight?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func getHighlightFor(_ a: URL, completionHandler: @escaping (SWHighlight?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func postNotice(for a: any SWHighlightEvent) {  }
  open func clearNotices(for a: SWCollaborationHighlight) {  }
  open func getCollaborationHighlight(for a: URL) async throws -> SWCollaborationHighlight { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SWCollaborationHighlight, any Error>) in getCollaborationHighlight(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func getHighlightFor(_ a: URL) async throws -> SWHighlight { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SWHighlight, any Error>) in getHighlightFor(a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public protocol SWHighlightCenterDelegate: NSObjectProtocol {
  func highlightCenterHighlightsDidChange(_ a: SWHighlightCenter)
}
extension SWHighlightCenterDelegate {
  public func highlightCenterHighlightsDidChange(_ a: SWHighlightCenter) {  }
}
public enum SWHighlightCenterErrorCode: Int, Sendable {
  case noError
  case internalError
  case invalidURL
  case accessDenied
}
public protocol SWHighlightEvent: NSObjectProtocol, NSCopying {
  var highlightURL: URL { get }
}
extension SWHighlightEvent {
  public var highlightURL: URL { URL(fileURLWithPath: "/") }
}
open class SWHighlightChangeEvent: NSObject, @unchecked Sendable {
  open var highlightURL: URL = URL(fileURLWithPath: "/")
  open var changeEventTrigger: SWHighlightChangeEventTrigger = .edit
  public convenience init(highlight: SWHighlight, trigger: SWHighlightChangeEventTrigger) { self.init() }
}
public enum SWHighlightChangeEventTrigger: Int, Sendable {
  case edit = 1
  case comment = 2
}
open class SWHighlightMembershipEvent: NSObject, @unchecked Sendable {
  open var membershipEventTrigger: SWHighlightMembershipEventTrigger = .addedCollaborator
  public convenience init(highlight: SWHighlight, trigger: SWHighlightMembershipEventTrigger) { self.init() }
}
public enum SWHighlightMembershipEventTrigger: Int, Sendable {
  case addedCollaborator = 1
  case removedCollaborator = 2
}
open class SWHighlightMentionEvent: NSObject, @unchecked Sendable {
  open var mentionedPersonHandle: String = ""
  public convenience init(highlight: SWHighlight, mentionedPersonCloudKitShareHandle: String) { self.init() }
}
open class SWHighlightPersistenceEvent: NSObject, @unchecked Sendable {
  open var persistenceEventTrigger: SWHighlightPersistenceEventTrigger = .created
  public convenience init(highlight: SWHighlight, trigger: SWHighlightPersistenceEventTrigger) { self.init() }
}
public enum SWHighlightPersistenceEventTrigger: Int, Sendable {
  case created = 1
  case deleted = 2
  case renamed = 3
  case moved = 4
}
open class SWRemoveParticipantAlert: NSObject, @unchecked Sendable {
}
open class SWRemoveParticipantAlertController: NSObject, @unchecked Sendable {
}
@preconcurrency @MainActor open class SWCollaborationView: UIView, @unchecked Sendable {
  open var activeParticipantCount: Int = 0
  open weak var delegate: (any SWCollaborationViewDelegate)? = nil
  open var headerImage: UIImage = UIImage()
  open var headerSubtitle: String = ""
  open var headerTitle: String = ""
  open var manageButtonTitle: String = ""
  open var pendingAccessRequestsCount: Int = 0
  open var showsParticipantCount: Bool = false
  public convenience init(itemProvider: NSItemProvider) { self.init() }
  open func setContent(_ a: UIView) {  }
  open func setDetailViewListContent<ListContent>(_ a: ListContent) {  }
  open func setDetailViewListContent<ListContent>(_ a: @escaping () -> ListContent) {  }
  open func setShowManageButton(_ a: Bool) {  }
  open func dismissPopover(_ a: (() -> Void)?) { a?() }
}
open class SWCollaborationBarButtonItem: NSObject, @unchecked Sendable {
  open var manageButtonTitle: String = ""
  open var showManageButton: Bool = false
  open var showsParticipantCount: Bool = false
  open var activeParticipantCount: Int = 0
  open var detailViewListContent: UIView? = nil
  open var pendingAccessRequestsCount: Int = 0
  public convenience init(itemProvider: NSItemProvider) { self.init() }
  open func dismissPopover(animated: Bool, completion: (() -> Void)? = nil) { completion?() }
  open func dismissPopover(animated: Bool) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in dismissPopover(animated: animated, completion: { done.resume(returning: ()) }) } }
}
open class SWCollaborationToolbarItem: NSObject, @unchecked Sendable {
  open var manageButtonTitle: String = ""
  open var showManageButton: Bool = false
  open var showsParticipantCount: Bool = false
  open var activeParticipantCount: Int = 0
  open var pendingAccessRequestsCount: Int = 0
  public convenience init(itemProvider: NSItemProvider) { self.init() }
  open func dismissPopover(animated: Bool, completion: (() -> Void)? = nil) { completion?() }
  open func dismissPopover(animated: Bool) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in dismissPopover(animated: animated, completion: { done.resume(returning: ()) }) } }
}
open class SWCollaborationHighlight: NSObject, @unchecked Sendable {
  open var collaborationIdentifier: String = ""
  private var _contentType: UTType?; open var contentType: UTType { get { if let it = _contentType { return it }; let it: UTType = .data; _contentType = it; return it } set { _contentType = newValue } }
  open var creationDate: Date = Date(timeIntervalSince1970: 0)
  open var title: String? = nil
}
public protocol SWCollaborationViewDelegate: NSObjectProtocol {
  func collaborationViewShouldPresentPopover(_ a: SWCollaborationView) -> Bool
  func collaborationViewDidDismissPopover(_ a: SWCollaborationView)
  func collaborationViewWillPresentPopover(_ a: SWCollaborationView)
}
extension SWCollaborationViewDelegate {
  public func collaborationViewShouldPresentPopover(_ a: SWCollaborationView) -> Bool { false }
  public func collaborationViewDidDismissPopover(_ a: SWCollaborationView) {  }
  public func collaborationViewWillPresentPopover(_ a: SWCollaborationView) {  }
}
public let SWCollaborationMetadataTypeIdentifier: String = "com.apple.SharedWithYou.SWCollaborationMetadata"
public let SWCopyRepresentationTypeIdentifier: String = "com.apple.SWCopyRepresentationType"
