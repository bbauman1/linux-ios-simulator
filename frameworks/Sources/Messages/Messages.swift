// The names of Apple's Messages, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("Messages: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class MSStickerBrowserViewController: UIViewController {
  private var _stickerBrowserView: MSStickerBrowserView?; open var stickerBrowserView: MSStickerBrowserView { get { if let it = _stickerBrowserView { return it }; let it: MSStickerBrowserView = MSStickerBrowserView(); _stickerBrowserView = it; return it } set { _stickerBrowserView = newValue } }
  open var stickerSize: MSStickerSize = .small
  public convenience init(stickerSize: MSStickerSize) { self.init(); self.stickerSize = stickerSize }
}
open class MSStickerBrowserView: UIView {
  open weak var dataSource: (any MSStickerBrowserViewDataSource)? = nil
  open var contentInset: UIEdgeInsets = .zero
  open var contentOffset: CGPoint = .zero
  open var stickerSize: MSStickerSize = .small
  public convenience init(frame: CGRect, stickerSize: MSStickerSize) { self.init(); self.stickerSize = stickerSize }
  open func reloadData() {  }
  open func setContentOffset(_ a: CGPoint, animated: Bool) {  }
}
public protocol MSStickerBrowserViewDataSource: NSObjectProtocol {
  func numberOfStickers(in a: MSStickerBrowserView) -> Int
  func stickerBrowserView(_ a: MSStickerBrowserView, stickerAt: Int) -> MSSticker
}
extension MSStickerBrowserViewDataSource {
  public func numberOfStickers(in a: MSStickerBrowserView) -> Int { 0 }
  public func stickerBrowserView(_ a: MSStickerBrowserView, stickerAt: Int) -> MSSticker { MSSticker() }
}
public enum MSStickerSize: Int, Sendable {
  case small
  case regular
  case large
}
open class MSStickerView: UIView {
  open var sticker: MSSticker? = nil
  open var animationDuration: TimeInterval = 0
  public convenience init(frame: CGRect, sticker: MSSticker? = nil) { self.init(); self.sticker = sticker }
  open func isAnimating() -> Bool { false }
  open func startAnimating() {  }
  open func stopAnimating() {  }
}
open class MSMessagesAppViewController: UIViewController {
  open var activeConversation: MSConversation? = nil
  open var presentationStyle: MSMessagesAppPresentationStyle = .compact
  open var presentationContext: MSMessagesAppPresentationContext = .media
  open func dismiss() {  }
  open func willBecomeActive(with: MSConversation) {  }
  open func didBecomeActive(with: MSConversation) {  }
  open func willResignActive(with: MSConversation) {  }
  open func didResignActive(with: MSConversation) {  }
  open func willSelect(_ a: MSMessage, conversation: MSConversation) {  }
  open func didSelect(_ a: MSMessage, conversation: MSConversation) {  }
  open func didReceive(_ a: MSMessage, conversation: MSConversation) {  }
  open func didStartSending(_ a: MSMessage, conversation: MSConversation) {  }
  open func didCancelSending(_ a: MSMessage, conversation: MSConversation) {  }
  open func requestPresentationStyle(_ a: MSMessagesAppPresentationStyle) {  }
  open func willTransition(to: MSMessagesAppPresentationStyle) {  }
  open func didTransition(to: MSMessagesAppPresentationStyle) {  }
}
public enum MSMessagesAppPresentationStyle: UInt, Sendable {
  case compact
  case expanded
  case transcript
}
public enum MSMessagesAppPresentationContext: UInt, Sendable {
  case media = 1
  case messages = 0
}
public protocol MSMessagesAppTranscriptPresentation: NSObjectProtocol {
  func contentSizeThatFits(_ a: CGSize) -> CGSize
  var messageCornerRadius: CGFloat { get }
  var messageTintColor: UIColor? { get }
  func invalidateMessageTintColor()
}
extension MSMessagesAppTranscriptPresentation {
  public func contentSizeThatFits(_ a: CGSize) -> CGSize { .zero }
  public var messageCornerRadius: CGFloat { 0 }
  public var messageTintColor: UIColor? { nil }
  public func invalidateMessageTintColor() {  }
}
open class MSConversation: NSObject, @unchecked Sendable {
  open var selectedMessage: MSMessage? = nil
  open var localParticipantIdentifier: UUID = UUID()
  open var remoteParticipantIdentifiers: [UUID] = []
  open func insertAttachment(_ a: URL, withAlternateFilename: String? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func insert(_ a: MSMessage, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func insert(_ a: MSSticker, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func insertText(_ a: String, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func sendAttachment(_ a: URL, withAlternateFilename: String? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func send(_ a: MSMessage, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func send(_ a: MSSticker, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func sendText(_ a: String, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func insertAttachment(_ a: URL, withAlternateFilename: String? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in insertAttachment(a, withAlternateFilename: withAlternateFilename, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func insert(_ a: MSMessage) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in insert(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func insert(_ a: MSSticker) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in insert(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func insertText(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in insertText(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func sendAttachment(_ a: URL, withAlternateFilename: String? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in sendAttachment(a, withAlternateFilename: withAlternateFilename, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func send(_ a: MSMessage) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in send(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func send(_ a: MSSticker) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in send(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func sendText(_ a: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in sendText(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class MSSticker: NSObject, @unchecked Sendable {
  open var imageFileURL: URL = URL(fileURLWithPath: "/")
  open var localizedDescription: String = ""
  public convenience init(contentsOfFileURL: URL, localizedDescription: String) throws { self.init(); self.localizedDescription = localizedDescription }
}
open class MSMessage: NSObject, @unchecked Sendable {
  #if !SIM_OBJC_RUNTIME   // Otherwise every object has it.
  open var accessibilityLabel: String? = nil
  #endif
  open var error: (any Error)? = nil
  open var isPending: Bool = false
  open var layout: MSMessageLayout? = nil
  open var senderParticipantIdentifier: UUID = UUID()
  open var session: MSSession? = nil
  open var shouldExpire: Bool = false
  open var summaryText: String? = nil
  open var url: URL? = nil
  public convenience init(session: MSSession) { self.init(); self.session = session }
}
open class MSSession: NSObject, @unchecked Sendable {
}
open class MSMessageLayout: NSObject, @unchecked Sendable {
}
open class MSMessageTemplateLayout: MSMessageLayout, @unchecked Sendable {
  open var image: UIImage? = nil
  open var mediaFileURL: URL? = nil
  open var imageTitle: String? = nil
  open var imageSubtitle: String? = nil
  open var caption: String? = nil
  open var subcaption: String? = nil
  open var trailingCaption: String? = nil
  open var trailingSubcaption: String? = nil
}
open class MSMessageLiveLayout: MSMessageLayout, @unchecked Sendable {
  private var _alternateLayout: MSMessageTemplateLayout?; open var alternateLayout: MSMessageTemplateLayout { get { if let it = _alternateLayout { return it }; let it: MSMessageTemplateLayout = MSMessageTemplateLayout(); _alternateLayout = it; return it } set { _alternateLayout = newValue } }
  public convenience init(alternateLayout: MSMessageTemplateLayout) { self.init(); self.alternateLayout = alternateLayout }
}
open class MSCriticalSMSMessenger: NSObject, @unchecked Sendable {
  open var maximumCriticalMessagingRecipients: Int = 0
  open func requestAuthorization(for a: [MSRecipient]) async throws -> [MSRecipient : MSCriticalMessagingAuthorizationStatus] { throw _unavailable() }
  open func checkAuthorizationStatus(for a: [MSRecipient]) async throws -> [MSRecipient : MSCriticalMessagingAuthorizationStatus] { throw _unavailable() }
  open func send(_ a: MSCriticalMessage, to: MSRecipient) async throws -> Bool { throw _unavailable() }
}
public struct MSRecipient: Hashable, @unchecked Sendable {
  public var phoneNumber: String = ""
  public init(phoneNumber: String) { self.phoneNumber = phoneNumber }
  init() {}
}
public struct MSCriticalMessage: @unchecked Sendable {
  public var messageText: String = ""
  public init(messageText: String) { self.messageText = messageText }
  init() {}
}
public enum MSCriticalMessagingAuthorizationStatus: Sendable {
  case unknown
  case denied
  case approved
}
public enum MSMessageErrorCode: Int, Sendable {
  case fileNotFound = 1
  case fileUnreadable = 2
  case improperFileType = 3
  case improperFileURL = 4
  case stickerFileImproperFileAttributes = 5
  case stickerFileImproperFileSize = 6
  case stickerFileImproperFileFormat = 7
  case urlExceedsMaxSize = 8
  case sendWhileNotVisible = 10
  case sendWithoutRecentInteraction = 9
  case apiUnavailableInPresentationContext = 11
  case unknown = -1
}
public enum MSCriticalMessagingError: Swift.Error, Sendable {
  case unknown
  case invalidAuthenticationRequest
  case notSupported
  case notAuthorized
  case sendFailed
}
open class MSUPIRequest: NSObject, @unchecked Sendable {
  open var recipients: [String] = []
  open var validationToken: String = ""
  public convenience init(validationToken: String, recipients: [String]) { self.init(); self.validationToken = validationToken; self.recipients = recipients }
  open func send(completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  @discardableResult open func send() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in send(completionHandler: { x in done.resume(returning: x) }) } }
}
public let MSStickersErrorDomain: String = "com.apple.messages.stickers-error"
public let MSMessagesErrorDomain: String = "com.apple.messages.messagesapp-error"
