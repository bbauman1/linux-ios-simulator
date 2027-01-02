// Messages and the conversation that an iMessage app works on. There is no Messages app here: what an app inserts or sends stays
// in the conversation, where a test can look at it (`_draft` and `_sent`).
import Foundation
import UIKit

open class MSSession: NSObject, NSSecureCoding, @unchecked Sendable {
  let id: UUID
  public override init() { id = UUID() }
  public static var supportsSecureCoding: Bool { true }
  public required init?(coder: NSCoder) { id = (coder.decodeObject(of: NSString.self, forKey: "id") as String?).flatMap(UUID.init(uuidString:)) ?? UUID() }
  open func encode(with coder: NSCoder) { coder.encode(id.uuidString as NSString, forKey: "id") }
  open override func isEqual(_ object: Any?) -> Bool { (object as? MSSession)?.id == id }
  open override var hash: Int { id.hashValue }
}

open class MSMessageLayout: NSObject, NSCopying, @unchecked Sendable {
  public override init() {}
  open func copy(with zone: NSZone? = nil) -> Any { MSMessageLayout() }
}
open class MSMessageTemplateLayout: MSMessageLayout, @unchecked Sendable {
  open var caption: String?, subcaption: String?, trailingCaption: String?, trailingSubcaption: String?
  open var image: UIImage?, mediaFileURL: URL?, imageTitle: String?, imageSubtitle: String?
  open override func copy(with zone: NSZone? = nil) -> Any {
    let copy = MSMessageTemplateLayout(); copy.caption = caption; copy.subcaption = subcaption; copy.trailingCaption = trailingCaption; copy.trailingSubcaption = trailingSubcaption
    copy.image = image; copy.mediaFileURL = mediaFileURL; copy.imageTitle = imageTitle; copy.imageSubtitle = imageSubtitle; return copy
  }
}
open class MSMessageLiveLayout: MSMessageLayout, @unchecked Sendable {
  public let alternateLayout: MSMessageTemplateLayout
  public init(alternateLayout: MSMessageTemplateLayout) { self.alternateLayout = alternateLayout; super.init() }
  open override func copy(with zone: NSZone? = nil) -> Any { MSMessageLiveLayout(alternateLayout: alternateLayout.copy() as! MSMessageTemplateLayout) }
}

open class MSMessage: NSObject, NSCopying, @unchecked Sendable {
  public let session: MSSession?
  public internal(set) var isPending = false, senderParticipantIdentifier = UUID()
  open var layout: MSMessageLayout?, url: URL?, shouldExpire = false, summaryText: String?, error: (any Error)?
  #if !SIM_OBJC_RUNTIME   // Otherwise every object has it.
  open var accessibilityLabel: String?
  #endif
  public override init() { session = nil }
  public init(session: MSSession) { self.session = session }
  open func copy(with zone: NSZone? = nil) -> Any {
    let copy = session.map(MSMessage.init(session:)) ?? MSMessage()
    copy.isPending = isPending; copy.senderParticipantIdentifier = senderParticipantIdentifier; copy.layout = layout?.copy() as? MSMessageLayout; copy.url = url
    copy.shouldExpire = shouldExpire; copy.summaryText = summaryText; copy.error = error; copy.accessibilityLabel = accessibilityLabel; return copy
  }
}

open class MSConversation: NSObject, @unchecked Sendable {
  public enum _Part { case message(MSMessage), sticker(MSSticker), text(String), attachment(URL, name: String) }
  public internal(set) var selectedMessage: MSMessage?
  public let localParticipantIdentifier = UUID(), remoteParticipantIdentifiers = [UUID()]
  /// What waits in the text field, and what was sent.
  public private(set) var _draft: [_Part] = [], _sent: [_Part] = []
  weak var app: MSMessagesAppViewController?
  public override init() {}

  private func check(_ part: _Part) -> (any Error)? {
    switch part {
    case .message(let message):
      // Apple allows 5,000 characters in a message's address.
      if let url = message.url, url.absoluteString.count > 5000 { return _problem(MSMessagesErrorDomain, .urlExceedsMaxSize, "The message's address is longer than 5,000 characters.") }
    case .attachment(let url, _):
      if !url.isFileURL { return _problem(MSMessagesErrorDomain, .improperFileURL, "The attachment's address is not a file.") }
      if !FileManager.default.fileExists(atPath: url.path) { return _problem(MSMessagesErrorDomain, .fileNotFound, "The attachment was not found.") }
    default: break
    }
    return nil
  }
  private func take(_ part: _Part, send: Bool, _ done: (((any Error)?) -> Void)?) {
    let problem = check(part)
    if problem == nil {
      if case .message(let message) = part { message.senderParticipantIdentifier = localParticipantIdentifier; message.isPending = !send; if !send { _draft.removeAll { if case .message = $0 { true } else { false } } } }
      if send { _sent.append(part) } else { _draft.append(part) }
    }
    DispatchQueue.main.async { [self] in
      done?(problem)
      if send, problem == nil, case .message(let message) = part { MainActor.assumeIsolated { app?.didStartSending(message, conversation: self) } }
    }
  }
  /// The person taps Send, or empties the text field.
  @MainActor public func _send() {
    let parts = _draft; _draft = []; _sent += parts
    for case .message(let message) in parts { message.isPending = false; app?.didStartSending(message, conversation: self) }
  }
  @MainActor public func _discard() { let parts = _draft; _draft = []; for case .message(let message) in parts { app?.didCancelSending(message, conversation: self) } }
  /// A message comes in from the other side, or the person taps one.
  @MainActor public func _receive(_ message: MSMessage) { message.senderParticipantIdentifier = remoteParticipantIdentifiers[0]; app?.didReceive(message, conversation: self) }
  @MainActor public func _select(_ message: MSMessage) { app?.willSelect(message, conversation: self); selectedMessage = message; app?.didSelect(message, conversation: self) }

  open func insert(_ message: MSMessage, completionHandler: (((any Error)?) -> Void)? = nil) { take(.message(message.copy() as! MSMessage), send: false, completionHandler) }
  open func insert(_ sticker: MSSticker, completionHandler: (((any Error)?) -> Void)? = nil) { take(.sticker(sticker), send: false, completionHandler) }
  open func insertText(_ text: String, completionHandler: (((any Error)?) -> Void)? = nil) { take(.text(text), send: false, completionHandler) }
  open func insertAttachment(_ url: URL, withAlternateFilename name: String? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { take(.attachment(url, name: name ?? url.lastPathComponent), send: false, completionHandler) }
  open func send(_ message: MSMessage, completionHandler: (((any Error)?) -> Void)? = nil) { take(.message(message.copy() as! MSMessage), send: true, completionHandler) }
  open func send(_ sticker: MSSticker, completionHandler: (((any Error)?) -> Void)? = nil) { take(.sticker(sticker), send: true, completionHandler) }
  open func sendText(_ text: String, completionHandler: (((any Error)?) -> Void)? = nil) { take(.text(text), send: true, completionHandler) }
  open func sendAttachment(_ url: URL, withAlternateFilename name: String? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { take(.attachment(url, name: name ?? url.lastPathComponent), send: true, completionHandler) }

  private func wait(_ start: (@escaping ((any Error)?) -> Void) -> Void) async throws {
    try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in start { if let error = $0 { done.resume(throwing: error) } else { done.resume() } } }
  }
  open func insert(_ message: MSMessage) async throws { try await wait { insert(message, completionHandler: $0) } }
  open func insert(_ sticker: MSSticker) async throws { try await wait { insert(sticker, completionHandler: $0) } }
  open func insertText(_ text: String) async throws { try await wait { insertText(text, completionHandler: $0) } }
  open func insertAttachment(_ url: URL, withAlternateFilename name: String? = nil) async throws { try await wait { insertAttachment(url, withAlternateFilename: name, completionHandler: $0) } }
  open func send(_ message: MSMessage) async throws { try await wait { send(message, completionHandler: $0) } }
  open func send(_ sticker: MSSticker) async throws { try await wait { send(sticker, completionHandler: $0) } }
  open func sendText(_ text: String) async throws { try await wait { sendText(text, completionHandler: $0) } }
  open func sendAttachment(_ url: URL, withAlternateFilename name: String? = nil) async throws { try await wait { sendAttachment(url, withAlternateFilename: name, completionHandler: $0) } }
}

@preconcurrency @MainActor open class MSMessagesAppViewController: UIViewController, MSMessagesAppTranscriptPresentation, @unchecked Sendable {
  public private(set) var activeConversation: MSConversation?
  public private(set) var presentationStyle: MSMessagesAppPresentationStyle = .compact
  open var presentationContext: MSMessagesAppPresentationContext { .messages }
  /// Called with the style that the system changed to; Messages would also resize the view.
  open func requestPresentationStyle(_ style: MSMessagesAppPresentationStyle) {
    guard style != presentationStyle, style != .transcript else { return }
    willTransition(to: style); presentationStyle = style; didTransition(to: style)
  }
  /// What Messages does when a person opens the app in a conversation, and leaves it.
  public func _begin(_ conversation: MSConversation = MSConversation()) { conversation.app = self; activeConversation = conversation; willBecomeActive(with: conversation); didBecomeActive(with: conversation) }
  public func _end() { guard let conversation = activeConversation else { return }; willResignActive(with: conversation); activeConversation = nil; didResignActive(with: conversation); conversation.app = nil }
  open func dismiss() { _end() }
  open func willBecomeActive(with conversation: MSConversation) {}
  open func didBecomeActive(with conversation: MSConversation) {}
  open func willResignActive(with conversation: MSConversation) {}
  open func didResignActive(with conversation: MSConversation) {}
  open func willSelect(_ message: MSMessage, conversation: MSConversation) {}
  open func didSelect(_ message: MSMessage, conversation: MSConversation) {}
  open func didReceive(_ message: MSMessage, conversation: MSConversation) {}
  open func didStartSending(_ message: MSMessage, conversation: MSConversation) {}
  open func didCancelSending(_ message: MSMessage, conversation: MSConversation) {}
  open func willTransition(to presentationStyle: MSMessagesAppPresentationStyle) {}
  open func didTransition(to presentationStyle: MSMessagesAppPresentationStyle) {}
  open func contentSizeThatFits(_ size: CGSize) -> CGSize { size }
}
