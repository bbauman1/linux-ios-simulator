// The names of Apple's Messages, as its public documentation lists them. Stickers.swift and Conversation.swift
// hold what works: stickers, and a conversation that stays inside the app. Text messages in an emergency need a phone.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("Messages: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor public protocol MSStickerBrowserViewDataSource: NSObjectProtocol {
  func numberOfStickers(in stickerBrowserView: MSStickerBrowserView) -> Int
  func stickerBrowserView(_ stickerBrowserView: MSStickerBrowserView, stickerAt index: Int) -> MSSticker
}
public enum MSStickerSize: Int, Sendable {
  case small
  case regular
  case large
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
@preconcurrency @MainActor public protocol MSMessagesAppTranscriptPresentation: NSObjectProtocol {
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
public enum MSCriticalMessagingAuthorizationStatus: Int, Sendable {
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
public enum MSCriticalMessagingError:Int,  Swift.Error, Sendable, LocalizedError {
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
