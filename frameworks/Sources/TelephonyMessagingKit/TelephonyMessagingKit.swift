// The names of Apple's TelephonyMessagingKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreLocation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("TelephonyMessagingKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class TelephonyMessagingSession: NSObject, @unchecked Sendable, Identifiable {
  public static let shared: TelephonyMessagingSession = TelephonyMessagingSession()
  open var cellularServices: [CellularServiceState] = []
  public var cellularServiceStateUpdates: some AsyncSequence<CellularServiceState, Never> { AsyncStream<CellularServiceState> { $0.finish() } }
  private var _smsService: SMSService?; open var smsService: SMSService { get { if let it = _smsService { return it }; let it: SMSService = SMSService(); _smsService = it; return it } set { _smsService = newValue } }
  private var _mmsService: MMSService?; open var mmsService: MMSService { get { if let it = _mmsService { return it }; let it: MMSService = MMSService(); _mmsService = it; return it } set { _mmsService = newValue } }
  private var _rcsService: RCSService?; open var rcsService: RCSService { get { if let it = _rcsService { return it }; let it: RCSService = RCSService(); _rcsService = it; return it } set { _rcsService = newValue } }
  open var id: UUID = UUID()
  open var isConfiguredForCarrierMessaging: Bool = false
}
public struct CellularServiceState: @unchecked Sendable, Codable {
  private var _id: CellularServiceID?; public var id: CellularServiceID { get { _id ?? CellularServiceID() } set { _id = newValue } }
  public var label: String = ""
  init() {}
}
public struct CellularServiceID: @unchecked Sendable, Codable {
  init() {}
}
open class SMSService: NSObject, @unchecked Sendable {
  public var viabilityNotifications: some AsyncSequence<SMSService.ViabilityNotification, Never> { AsyncStream<SMSService.ViabilityNotification> { $0.finish() } }
  public var incomingMessageNotifications: some AsyncSequence<SMSService.IncomingMessageNotification, Never> { AsyncStream<SMSService.IncomingMessageNotification> { $0.finish() } }
  public var criticalMessageStateNotifications: some AsyncSequence<SMSService.CriticalMessageStateNotification, Never> { AsyncStream<SMSService.CriticalMessageStateNotification> { $0.finish() } }
  open func isViable(for a: CellularServiceID) -> Bool { false }
  open func sendMessage(_ a: SMSMessage) async throws { throw _unavailable() }
  open func reportSpam(_ a: SMSMessage) async throws { throw _unavailable() }
}
extension SMSService { public struct ViabilityNotification: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var isViable: Bool = false
  init() {}
} }
public struct SMSMessage: @unchecked Sendable, Codable {
  private var _content: SMSContent?; public var content: SMSContent { get { _content ?? SMSContent() } set { _content = newValue } }
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: SMSHandle?; public var handle: SMSHandle { get { _handle ?? SMSHandle() } set { _handle = newValue } }
  private var _messageID: SMSMessageID?; public var messageID: SMSMessageID { get { _messageID ?? _missing() } set { _messageID = newValue } }
  public init(cellularServiceID: CellularServiceID, handle: SMSHandle, messageID: SMSMessageID, content: SMSContent) { self.cellularServiceID = cellularServiceID; self.handle = handle; self.messageID = messageID; self.content = content }
  init() {}
}
public struct SMSContent: @unchecked Sendable, Codable {
  public var body: String = ""
  public init(body: String) { self.body = body }
  init() {}
}
public struct SMSHandle: @unchecked Sendable, Codable {
  public var phoneNumber: String = ""
  public init(phoneNumber: String) { self.phoneNumber = phoneNumber }
  init() {}
}
public struct SMSMessageID: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
}
extension SMSService { public struct IncomingMessageNotification: @unchecked Sendable {
  private var _message: SMSMessage?; public var message: SMSMessage { get { _message ?? SMSMessage() } set { _message = newValue } }
  init() {}
} }
extension SMSService { public struct CriticalMessageStateNotification: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _messageID: SMSMessageID?; public var messageID: SMSMessageID { get { _messageID ?? _missing() } set { _messageID = newValue } }
  public var state: SMSService.CriticalMessageStateNotification.State = .sent
  init() {}
} }
extension SMSService.CriticalMessageStateNotification { public enum State: Sendable {
  case sent
} }
extension SMSService { public enum Error: Swift.Error, Sendable, Codable, LocalizedError {
  case notSupported
  case permanentFailure
  case temporaryFailure
  case unknown
} }
open class MMSService: NSObject, @unchecked Sendable {
  public var viabilityNotifications: some AsyncSequence<MMSService.ViabilityNotification, Never> { AsyncStream<MMSService.ViabilityNotification> { $0.finish() } }
  public var incomingMessageNotifications: some AsyncSequence<MMSService.IncomingMessageNotification, Never> { AsyncStream<MMSService.IncomingMessageNotification> { $0.finish() } }
  open func isViable(for a: CellularServiceID) -> Bool { false }
  open func configuration(for a: CellularServiceID) async throws -> MMSService.Configuration { throw _unavailable() }
  open func sendMessage(_ a: MMSMessage) async throws { throw _unavailable() }
  open func reportSpam(_ a: MMSMessage) async throws { throw _unavailable() }
  open func receiveMessage(using: CellularServiceID, messageID: MMSMessageID) async throws -> MMSMessage { throw _unavailable() }
}
extension MMSService { public struct ViabilityNotification: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var isViable: Bool = false
  init() {}
} }
extension MMSService { public struct Configuration: @unchecked Sendable, Codable {
  public var maximumImageSize: Measurement<UnitInformationStorage>? = nil
  public var maximumMessageSize: Measurement<UnitInformationStorage>? = nil
  public var maximumRecipients: Int? = nil
  public var maximumSubjectSize: Measurement<UnitInformationStorage>? = nil
  public var smsSizeToBeSentAsMMSInstead: Measurement<UnitInformationStorage>? = nil
  init() {}
} }
public struct MMSMessage: @unchecked Sendable, Codable {
  private var _content: MMSContent?; public var content: MMSContent { get { _content ?? MMSContent() } set { _content = newValue } }
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _messageID: MMSMessageID?; public var messageID: MMSMessageID { get { _messageID ?? _missing() } set { _messageID = newValue } }
  private var _totalSize: Measurement<UnitInformationStorage>?; public var totalSize: Measurement<UnitInformationStorage> { get { _totalSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _totalSize = newValue } }
  public init(cellularServiceID: CellularServiceID, messageID: MMSMessageID, content: MMSContent) { self.cellularServiceID = cellularServiceID; self.messageID = messageID; self.content = content }
  init() {}
}
public struct MMSContent: @unchecked Sendable, Codable {
  public var parts: [MMSPartContent] = []
  public var subject: String? = nil
  public var headers: [String : String] = [:]
  public var from: MMSHandle? = nil
  public var recipients: [MMSHandle] = []
  public init() {  }
  public init(parts: [MMSPartContent], recipients: [MMSHandle], subject: String? = nil) { self.parts = parts; self.recipients = recipients; self.subject = subject }
}
public struct MMSPartContent: @unchecked Sendable, Codable {
  public var data: Data = Data()
  public var disposition: MMSPartContent.MMSDispositionType = .attachment
  public var filename: String = ""
  public var contentID: String = ""
  public var contentType: UTType? = nil
  public var customHeaders: [MMSPartContent.MMSCustomHeader] = []
  public init(data: Data, contentType: UTType? = nil, contentID: String, disposition: MMSPartContent.MMSDispositionType, fileName: String) { self.data = data; self.contentType = contentType; self.contentID = contentID; self.disposition = disposition }
  init() {}
  public func addCustomHeader(_ a: MMSPartContent.MMSCustomHeader) {  }
}
extension MMSPartContent { public enum MMSDispositionType: Sendable, Codable {
  case attachment
  case inline
} }
extension MMSPartContent { public struct MMSCustomHeader: @unchecked Sendable, Codable {
  public var key: String = ""
  public var value: String = ""
  init() {}
} }
public struct MMSHandle: @unchecked Sendable, Codable {
  public var phoneNumber: String = ""
  public init(phoneNumber: String) { self.phoneNumber = phoneNumber }
  init() {}
}
public struct MMSMessageID: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
}
extension MMSService { public struct IncomingMessageNotification: @unchecked Sendable {
  private var _message: MMSMessage?; public var message: MMSMessage { get { _message ?? MMSMessage() } set { _message = newValue } }
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _messageID: MMSMessageID?; public var messageID: MMSMessageID { get { _messageID ?? _missing() } set { _messageID = newValue } }
  init() {}
} }
extension MMSService { public enum Error: Swift.Error, Sendable, Codable, LocalizedError {
  case unknown
  case notSupported
  case invalidRecipient
  case invalidMessageParts
  case internalError
  case mmsNotReady
  case mmsNotConfiguredForCarrier
  case maximumSizeExceeded
} }
open class RCSService: NSObject, @unchecked Sendable {
  public var viabilityNotifications: some AsyncSequence<RCSService.ViabilityNotification, Never> { AsyncStream<RCSService.ViabilityNotification> { $0.finish() } }
  public var incomingMessageNotifications: some AsyncSequence<RCSService.IncomingMessageNotification, Never> { AsyncStream<RCSService.IncomingMessageNotification> { $0.finish() } }
  public var remoteHandleUpdates: some AsyncSequence<RCSService.RemoteHandleUpdate, Never> { AsyncStream<RCSService.RemoteHandleUpdate> { $0.finish() } }
  public var groupChatEvents: some AsyncSequence<RCSService.GroupChatEvent, Never> { AsyncStream<RCSService.GroupChatEvent> { $0.finish() } }
  open func isViable(for a: CellularServiceID) -> Bool { false }
  open func configuration(for a: CellularServiceID) throws -> RCSService.Configuration { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.Text, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.FileTransfer, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.ComposingIndicator, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.GeolocationPush, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.DispositionNotification, to: RCSHandle.URI, using: CellularServiceID, messageID: RCSMessageID, group: RCSHandle.Group? = nil) async throws { throw _unavailable() }
  open func sendEncryptedMessageRequest(_ a: RCSService.SendEncryptedMessageRequest) async throws -> RCSService.SendEncryptedMessageRequest.Result { throw _unavailable() }
  open func revokeMessage(_ a: RCSService.RevokeMessageRequest) async throws -> Bool { throw _unavailable() }
  open func upload(_ a: RCSService.FileUploadRequest) async throws -> RCSService.FileUploadRequest.Metadata { throw _unavailable() }
  open func download(_ a: RCSService.FileDownloadRequest) async throws -> RCSService.FileDownloadRequest.Metadata { throw _unavailable() }
  open func reportSpam(_ a: RCSService.ReportSpamRequest) async throws { throw _unavailable() }
  open func createGroupChat(_ a: RCSService.CreateGroupChatRequest) async throws -> RCSService.CreateGroupChatRequest.Result { throw _unavailable() }
  open func leaveGroupChat(_ a: RCSService.LeaveGroupChatRequest) async throws { throw _unavailable() }
  open func addGroupChatParticipants(_ a: RCSService.AddGroupChatParticipantsRequest) async throws -> RCSService.AddGroupChatParticipantsRequest.Result { throw _unavailable() }
  open func removeGroupChatParticipants(_ a: RCSService.RemoveGroupChatParticipantsRequest) async throws -> RCSService.RemoveGroupChatParticipantsRequest.Result { throw _unavailable() }
  open func changeGroupChatSubject(_ a: RCSService.ChangeGroupChatSubjectRequest) async throws { throw _unavailable() }
  open func remoteCapabilities(for a: RCSService.RemoteCapabilitiesRequest) async throws -> RCSService.RemoteCapabilities? { throw _unavailable() }
  open func sendSuggestionResponse(_ a: RCSService.SuggestionResponse) async throws { throw _unavailable() }
  open func sendDeviceSpecifics(to: RCSHandle.URI, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func businessInformation(for a: RCSService.BusinessInformationRequest) async throws -> RCSService.Business? { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.Reply, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.Reaction, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
  open func sendMessage(_ a: RCSMessage.CustomReaction, to: RCSHandle, using: CellularServiceID, messageID: RCSMessageID) async throws { throw _unavailable() }
}
extension RCSService { public struct ViabilityNotification: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var isViable: Bool = false
  init() {}
} }
extension RCSService { public struct Configuration: @unchecked Sendable {
  public var maximumTextMessageSize: Measurement<UnitInformationStorage>? = nil
  public var maximumFileTransferSize: Measurement<UnitInformationStorage>? = nil
  public var fileTransferWarningSize: Measurement<UnitInformationStorage>? = nil
  public var chatRevokeTimeout: Duration? = nil
  public var maximumGroupSize: Int? = nil
  public var supportsEndToEndEncryption: Bool = false
  init() {}
} }
extension RCSMessage { public struct Text: @unchecked Sendable, Codable {
  public var body: String = ""
  public var isEndToEndEncrypted: Bool = false
  public init(body: String) { self.body = body }
  public init(stringLiteral: String) {  }
  init() {}
} }
extension RCSMessage { public struct FileTransfer: @unchecked Sendable, Codable {
  private var _fileMetadata: RCSFileTransferMetadata?; public var fileMetadata: RCSFileTransferMetadata { get { _fileMetadata ?? RCSFileTransferMetadata() } set { _fileMetadata = newValue } }
  public var thumbnailMetadata: RCSFileTransferMetadata? = nil
  public var isEndToEndEncrypted: Bool = false
  public init(fileMetadata: RCSFileTransferMetadata, thumbnailMetadata: RCSFileTransferMetadata? = nil) { self.fileMetadata = fileMetadata; self.thumbnailMetadata = thumbnailMetadata }
  init() {}
} }
public struct RCSFileTransferMetadata: @unchecked Sendable, Codable {
  public var url: URL = URL(fileURLWithPath: "/")
  public var fileName: String? = nil
  public var fileSize: Int = 0
  public var contentType: UTType? = nil
  public var expirationDate: Date = Date(timeIntervalSince1970: 0)
  public var playbackLength: Duration? = nil
  public var disposition: RCSFileTransferMetadata.Disposition? = nil
  init() {}
}
extension RCSFileTransferMetadata { public enum Disposition: Sendable, Codable {
  case attachment
  case render
} }
extension RCSMessage { public struct ComposingIndicator: @unchecked Sendable, Codable {
  public var state: RCSMessage.ComposingIndicator.State = .active
  public var lastActive: Date? = nil
  public var contentType: UTType? = nil
  public var refreshInterval: Duration? = nil
  public var isEndToEndEncrypted: Bool = false
  public init(state: RCSMessage.ComposingIndicator.State, lastActive: Date? = nil, contentType: UTType? = nil, refreshInterval: Duration? = nil) { self.state = state; self.lastActive = lastActive; self.contentType = contentType; self.refreshInterval = refreshInterval }
  init() {}
} }
extension RCSMessage.ComposingIndicator { public enum State: Sendable, Codable {
  case active
  case idle
} }
extension RCSMessage { public struct GeolocationPush: @unchecked Sendable, Codable {
  public var latitude: Double = 0
  public var longitude: Double = 0
  public var isEndToEndEncrypted: Bool = false
  public var description: String? = nil
  public init(latitude: Double, longitude: Double, description: String? = nil) { self.latitude = latitude; self.longitude = longitude; self.description = description }
  init() {}
} }
extension RCSMessage { public struct DispositionNotification: @unchecked Sendable {
  public var disposition: RCSMessage.Disposition = .delivered
  private var _disposedMessageID: RCSMessageID?; public var disposedMessageID: RCSMessageID { get { _disposedMessageID ?? RCSMessageID() } set { _disposedMessageID = newValue } }
  public var isEndToEndEncrypted: Bool = false
  public init(disposition: RCSMessage.Disposition, disposedMessageID: RCSMessageID) { self.disposition = disposition; self.disposedMessageID = disposedMessageID }
  init() {}
} }
extension RCSMessage { public enum Disposition: Sendable {
  case delivered
  case deliveryFailed
  case displayed
  case interworkingDelivered
  case interworkingFailed
  case deliveryFailedDueToDecryptionFailure
} }
public enum RCSHandle: Sendable, Codable {
  case uri(RCSHandle.URI)
  case group(RCSHandle.Group)
  public static func phoneNumber(_ a: String) -> RCSHandle? { nil }
}
extension RCSHandle { public struct URI: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
} }
extension RCSHandle { public struct Group: @unchecked Sendable, Codable {
  public var focus: String = ""
  public var conversationID: String = ""
  init() {}
} }
public struct RCSMessageID: @unchecked Sendable, Codable {
  init() {}
}
extension RCSService { public struct SendEncryptedMessageRequest: @unchecked Sendable {
  public var secureSendReceipt: RCSMessage.SecureSendReceipt? = nil
  public init(content: RCSMessage.GeolocationPush, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  public init(content: RCSMessage.Text, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  public init(content: RCSMessage.FileTransfer, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  public init(content: RCSMessage.Reply, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  public init(content: RCSMessage.Reaction, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  public init(content: RCSMessage.CustomReaction, destination: RCSHandle, cellularServiceID: CellularServiceID, messageID: RCSMessageID) {  }
  init() {}
} }
extension RCSMessage { public struct SecureSendReceipt: @unchecked Sendable, Codable, Identifiable {
  public var id: UUID = UUID()
  init() {}
} }
extension RCSService.SendEncryptedMessageRequest { public struct Result: @unchecked Sendable {
  public var secureSendReceipt: RCSMessage.SecureSendReceipt? = nil
  init() {}
} }
extension RCSService { public struct IncomingMessageNotification: @unchecked Sendable {
  private var _message: RCSMessage?; public var message: RCSMessage { get { _message ?? RCSMessage() } set { _message = newValue } }
  public var groupContext: RCSGroupContext? = nil
  public var suggestions: [RCSService.Business.Suggestion] = []
  public var requestedDispositions: [RCSMessage.Disposition] = []
  init() {}
} }
public struct RCSGroupContext: @unchecked Sendable, Codable {
  private var _handle: RCSHandle.Group?; public var handle: RCSHandle.Group { get { _handle ?? RCSHandle.Group() } set { _handle = newValue } }
  public var isEndToEndEncrypted: Bool = false
  init() {}
}
extension RCSService.Business { public enum Suggestion: Sendable {
  case action(RCSService.Business.SuggestedAction)
  case reply(RCSService.Business.SuggestedReply)
} }
extension RCSService.Business { public struct SuggestedAction: @unchecked Sendable {
  public var displayText: String = ""
  public var action: RCSService.Business.SuggestedAction.Action = .sendLocation
  init() {}
} }
extension RCSService.Business.SuggestedAction { public enum Action: Sendable {
  case openURL(RCSService.Business.OpenURLAction)
  case dialPhoneNumber(RCSService.Business.DialPhoneNumberAction)
  case showLocation(RCSService.Business.ShowLocationAction)
  case sendLocation
  case createCalendarEvent(RCSService.Business.CreateCalendarEventAction)
  case composeText(RCSService.Business.ComposeTextAction)
  case composeRecording(RCSService.Business.ComposeRecordingAction)
  case sendDeviceSpecifics
  case enableDisplayedNotifications
} }
extension RCSService.Business { public struct OpenURLAction: @unchecked Sendable, Codable {
  public var url: URL = URL(fileURLWithPath: "/")
  public var target: RCSService.Business.OpenURLAction.Target = .defaultBrowser
  init() {}
} }
extension RCSService.Business.OpenURLAction { public enum Target: Sendable, Codable {
  case defaultBrowser
  case inApp(detent: RCSService.Business.OpenURLAction.Detent)
} }
extension RCSService.Business.OpenURLAction { public enum Detent: Sendable, Codable {
  case large
  case medium
  case mediumLarge
} }
extension RCSService.Business { public struct DialPhoneNumberAction: @unchecked Sendable, Codable {
  public var phoneNumber: String = ""
  public var fallbackURL: URL? = nil
  init() {}
} }
extension RCSService.Business { public struct ShowLocationAction: @unchecked Sendable {
  private var _method: RCSService.Business.ShowLocationAction.Method?; public var method: RCSService.Business.ShowLocationAction.Method { get { _method ?? _missing() } set { _method = newValue } }
  public var label: String? = nil
  public var fallbackURL: URL? = nil
  init() {}
} }
extension RCSService.Business.ShowLocationAction { public enum Method: Sendable {
  case coordinates(CLLocationCoordinate2D)
  case query(String)
} }
extension RCSService.Business { public struct CreateCalendarEventAction: @unchecked Sendable, Codable {
  public var startTime: Date = Date(timeIntervalSince1970: 0)
  public var endTime: Date = Date(timeIntervalSince1970: 0)
  public var title: String = ""
  public var description: String? = nil
  public var fallbackURL: URL? = nil
  init() {}
} }
extension RCSService.Business { public struct ComposeTextAction: @unchecked Sendable, Codable {
  public var phoneNumber: String = ""
  public var text: String = ""
  init() {}
} }
extension RCSService.Business { public struct ComposeRecordingAction: @unchecked Sendable, Codable {
  public var mediaType: RCSService.Business.ComposeRecordingAction.MediaType = .audio
  public var phoneNumber: String = ""
  init() {}
} }
extension RCSService.Business.ComposeRecordingAction { public enum MediaType: Sendable, Codable {
  case audio
  case video
} }
extension RCSService.Business { public struct SuggestedReply: @unchecked Sendable, Codable {
  public var displayText: String = ""
  init() {}
} }
public struct RCSMessage: @unchecked Sendable {
  private var _content: RCSMessage.Content?; public var content: RCSMessage.Content { get { _content ?? _missing() } set { _content = newValue } }
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: RCSHandle?; public var handle: RCSHandle { get { _handle ?? _missing() } set { _handle = newValue } }
  private var _id: RCSMessageID?; public var id: RCSMessageID { get { _id ?? RCSMessageID() } set { _id = newValue } }
  public var originalID: RCSMessageID? = nil
  init() {}
}
extension RCSMessage { public enum Content: Sendable {
  case text(RCSMessage.Text)
  case fileTransfer(RCSMessage.FileTransfer)
  case geolocationPush(RCSMessage.GeolocationPush)
  case composingIndicator(RCSMessage.ComposingIndicator)
  case dispositionNotification(RCSMessage.DispositionNotification)
  case businessCard(RCSService.Business.Card)
  case businessCardCarousel(RCSService.Business.CardCarousel)
  case customReaction(RCSMessage.CustomReaction)
  case reaction(RCSMessage.Reaction)
  case reply(RCSMessage.Reply)
} }
extension RCSService.Business { public struct Card: @unchecked Sendable {
  private var _content: RCSService.Business.Card.Content?; public var content: RCSService.Business.Card.Content { get { _content ?? RCSService.Business.Card.Content() } set { _content = newValue } }
  private var _titleFontStyle: RCSService.Business.Card.FontStyle?; public var titleFontStyle: RCSService.Business.Card.FontStyle { get { _titleFontStyle ?? RCSService.Business.Card.FontStyle() } set { _titleFontStyle = newValue } }
  private var _descriptionFontStyle: RCSService.Business.Card.FontStyle?; public var descriptionFontStyle: RCSService.Business.Card.FontStyle { get { _descriptionFontStyle ?? RCSService.Business.Card.FontStyle() } set { _descriptionFontStyle = newValue } }
  public var imageAlignment: RCSService.Business.Card.ImageAlignment? = nil
  public var orientation: RCSService.Business.Card.Orientation = .vertical
  public var styleSheetURL: URL? = nil
  init() {}
} }
extension RCSService.Business.Card { public struct Content: @unchecked Sendable {
  public var media: RCSService.Business.Card.Media? = nil
  public var title: String? = nil
  public var description: String? = nil
  public var suggestions: [RCSService.Business.Suggestion] = []
  init() {}
} }
extension RCSService.Business.Card { public struct Media: @unchecked Sendable, Codable {
  public var url: URL = URL(fileURLWithPath: "/")
  public var contentType: UTType? = nil
  private var _fileSize: Measurement<UnitInformationStorage>?; public var fileSize: Measurement<UnitInformationStorage> { get { _fileSize ?? Measurement(value: 0, unit: .baseUnit()) } set { _fileSize = newValue } }
  public var thumbnailURL: URL? = nil
  public var thumbnailContentType: UTType? = nil
  public var thumbnailFileSize: Measurement<UnitInformationStorage>? = nil
  public var displayHeight: RCSService.Business.Card.Media.Height = .short
  public var description: String? = nil
  init() {}
} }
extension RCSService.Business.Card.Media { public enum Height: Sendable, Codable {
  case short
  case medium
  case tall
} }
extension RCSService.Business.Card { public struct FontStyle: OptionSet, Hashable, Codable, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let italics = Self(rawValue: 1 << 0)
  public static let bold = Self(rawValue: 1 << 1)
  public static let underline = Self(rawValue: 1 << 2)
} }
extension RCSService.Business.Card { public enum ImageAlignment: Sendable, Codable {
  case left
  case right
} }
extension RCSService.Business.Card { public enum Orientation: Sendable, Codable {
  case vertical
  case horizontal
} }
extension RCSService.Business.Card { public enum Width: Sendable, Codable {
  case medium
  case small
} }
extension RCSService.Business { public struct CardCarousel: @unchecked Sendable {
  public var width: RCSService.Business.Card.Width = .medium
  private var _titleFontStyle: RCSService.Business.Card.FontStyle?; public var titleFontStyle: RCSService.Business.Card.FontStyle { get { _titleFontStyle ?? RCSService.Business.Card.FontStyle() } set { _titleFontStyle = newValue } }
  private var _descriptionFontStyle: RCSService.Business.Card.FontStyle?; public var descriptionFontStyle: RCSService.Business.Card.FontStyle { get { _descriptionFontStyle ?? RCSService.Business.Card.FontStyle() } set { _descriptionFontStyle = newValue } }
  public var styleSheetURL: URL? = nil
  public var contents: [RCSService.Business.Card.Content] = []
  init() {}
} }
extension RCSMessage { public struct CustomReaction: @unchecked Sendable {
  public var isEndToEndEncrypted: Bool = false
  public var operation: RCSMessage.CustomReaction.Operation = .remove
  private var _targetMessageID: RCSMessageID?; public var targetMessageID: RCSMessageID { get { _targetMessageID ?? RCSMessageID() } set { _targetMessageID = newValue } }
  public init(targetMessageID: RCSMessageID, operation: RCSMessage.CustomReaction.Operation) { self.targetMessageID = targetMessageID; self.operation = operation }
  public init(targetMessageID: RCSMessageID, operation: RCSMessage.CustomReaction.Operation, isEndToEndEncrypted: Bool) { self.targetMessageID = targetMessageID; self.operation = operation; self.isEndToEndEncrypted = isEndToEndEncrypted }
  init() {}
} }
extension RCSMessage.CustomReaction { public enum Operation: Sendable {
  case add(RCSFileTransferMetadata)
  case remove
} }
extension RCSMessage { public struct Reaction: @unchecked Sendable, Codable {
  public var isEndToEndEncrypted: Bool = false
  private var _operation: RCSMessage.Reaction.Operation?; public var operation: RCSMessage.Reaction.Operation { get { _operation ?? _missing() } set { _operation = newValue } }
  private var _targetMessageID: RCSMessageID?; public var targetMessageID: RCSMessageID { get { _targetMessageID ?? RCSMessageID() } set { _targetMessageID = newValue } }
  public init(targetMessageID: RCSMessageID, operation: RCSMessage.Reaction.Operation) { self.targetMessageID = targetMessageID; self.operation = operation }
  public init(targetMessageID: RCSMessageID, operation: RCSMessage.Reaction.Operation, isEndToEndEncrypted: Bool) { self.targetMessageID = targetMessageID; self.operation = operation; self.isEndToEndEncrypted = isEndToEndEncrypted }
  init() {}
} }
extension RCSMessage.Reaction { public enum Operation: Sendable, Codable {
  case addEmoji(String)
  case removeEmoji(String)
} }
extension RCSMessage { public struct Reply: @unchecked Sendable {
  private var _content: RCSMessage.Reply.Content?; public var content: RCSMessage.Reply.Content { get { _content ?? _missing() } set { _content = newValue } }
  private var _targetMessageID: RCSMessageID?; public var targetMessageID: RCSMessageID { get { _targetMessageID ?? RCSMessageID() } set { _targetMessageID = newValue } }
  public init(targetMessageID: RCSMessageID, content: RCSMessage.Reply.Content) { self.targetMessageID = targetMessageID; self.content = content }
  init() {}
} }
extension RCSMessage.Reply { public enum Content: Sendable {
  case fileTransfer(RCSMessage.FileTransfer)
  case geolocationPush(RCSMessage.GeolocationPush)
  case text(RCSMessage.Text)
} }
extension RCSService { public struct RevokeMessageRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: RCSHandle?; public var handle: RCSHandle { get { _handle ?? _missing() } set { _handle = newValue } }
  private var _messageID: RCSMessageID?; public var messageID: RCSMessageID { get { _messageID ?? RCSMessageID() } set { _messageID = newValue } }
  public init(cellularServiceID: CellularServiceID, handle: RCSHandle, messageID: RCSMessageID) { self.cellularServiceID = cellularServiceID; self.handle = handle; self.messageID = messageID }
  init() {}
} }
extension RCSService { public struct FileUploadRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var fileURL: URL = URL(fileURLWithPath: "/")
  public var contentType: UTType? = nil
  public var thumbnailURL: URL? = nil
  public var thumbnailContentType: UTType? = nil
  public var isEndToEndEncrypted: Bool = false
  public init(cellularServiceID: CellularServiceID, fileURL: URL, contentType: UTType? = nil, thumbnailURL: URL? = nil, thumbnailContentType: UTType? = nil) { self.cellularServiceID = cellularServiceID; self.fileURL = fileURL; self.contentType = contentType; self.thumbnailURL = thumbnailURL; self.thumbnailContentType = thumbnailContentType }
  init() {}
} }
extension RCSService.FileUploadRequest { public struct Metadata: @unchecked Sendable {
  public var transactionID: UUID = UUID()
  private var _fileMetadata: RCSFileTransferMetadata?; public var fileMetadata: RCSFileTransferMetadata { get { _fileMetadata ?? RCSFileTransferMetadata() } set { _fileMetadata = newValue } }
  public var thumbnailMetadata: RCSFileTransferMetadata? = nil
  init() {}
} }
extension RCSService { public struct FileDownloadRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var fileURL: URL = URL(fileURLWithPath: "/")
  public var destinationFileURL: URL = URL(fileURLWithPath: "/")
  public init(cellularServiceID: CellularServiceID, fileURL: URL, destinationFileURL: URL) { self.cellularServiceID = cellularServiceID; self.fileURL = fileURL; self.destinationFileURL = destinationFileURL }
  public init(cellularServiceID: CellularServiceID, fileMetadata: RCSFileTransferMetadata, destinationFileURL: URL) { self.cellularServiceID = cellularServiceID; self.destinationFileURL = destinationFileURL }
  init() {}
} }
extension RCSService.FileDownloadRequest { public struct Metadata: @unchecked Sendable {
  public var contentType: UTType? = nil
  public var suggestedFileName: String? = nil
  init() {}
} }
extension RCSService { public struct RemoteHandleUpdate: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: RCSHandle?; public var handle: RCSHandle { get { _handle ?? _missing() } set { _handle = newValue } }
  public var newHandle: RCSHandle? = nil
  public var isBusinessHandle: Bool = false
  public var capabilities: RCSService.RemoteCapabilities? = nil
  init() {}
} }
extension RCSService { public struct ReportSpamRequest: @unchecked Sendable {
  private var _message: RCSMessage?; public var message: RCSMessage { get { _message ?? RCSMessage() } set { _message = newValue } }
  public var fileContent: Data? = nil
  public var category: RCSService.ReportSpamRequest.Category? = nil
  public var reason: String? = nil
  public init(message: RCSMessage, fileContent: Data? = nil, category: RCSService.ReportSpamRequest.Category? = nil, reason: String? = nil) { self.message = message; self.fileContent = fileContent; self.category = category; self.reason = reason }
  init() {}
} }
extension RCSService.ReportSpamRequest { public enum Category: Sendable, Codable {
  case invalid
  case spam
  case fraud
  case inappropriateContent
  case other
} }
extension RCSService { public struct CreateGroupChatRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  public var participants: [RCSHandle.URI] = []
  public var subject: String = ""
  public var isEndToEndEncrypted: Bool = false
  public init(cellularServiceID: CellularServiceID, participants: [RCSHandle.URI], subject: String) { self.cellularServiceID = cellularServiceID; self.participants = participants; self.subject = subject }
  init() {}
} }
extension RCSService.CreateGroupChatRequest { public struct Result: @unchecked Sendable {
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var participants: [RCSHandle.URI] = []
  public var subject: String? = nil
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct LeaveGroupChatRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public init(cellularServiceID: CellularServiceID, groupHandle: RCSHandle.Group) { self.cellularServiceID = cellularServiceID; self.groupHandle = groupHandle }
  init() {}
} }
extension RCSService { public struct AddGroupChatParticipantsRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var participants: [RCSHandle.URI] = []
  public var isEndToEndEncrypted: Bool = false
  public init(cellularServiceID: CellularServiceID, groupHandle: RCSHandle.Group, participants: [RCSHandle.URI]) { self.cellularServiceID = cellularServiceID; self.groupHandle = groupHandle; self.participants = participants }
  init() {}
} }
extension RCSService.AddGroupChatParticipantsRequest { public struct Result: @unchecked Sendable {
  public var added: [RCSHandle.URI] = []
  init() {}
} }
extension RCSService { public struct RemoveGroupChatParticipantsRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var participants: [RCSHandle.URI] = []
  public var isEndToEndEncrypted: Bool = false
  public init(cellularServiceID: CellularServiceID, groupHandle: RCSHandle.Group, participants: [RCSHandle.URI]) { self.cellularServiceID = cellularServiceID; self.groupHandle = groupHandle; self.participants = participants }
  init() {}
} }
extension RCSService.RemoveGroupChatParticipantsRequest { public struct Result: @unchecked Sendable {
  public var removed: [RCSHandle.URI] = []
  init() {}
} }
extension RCSService { public struct ChangeGroupChatSubjectRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var newSubject: String = ""
  public var isEndToEndEncrypted: Bool = false
  public init(cellularServiceID: CellularServiceID, groupHandle: RCSHandle.Group, newSubject: String) { self.cellularServiceID = cellularServiceID; self.groupHandle = groupHandle; self.newSubject = newSubject }
  init() {}
} }
extension RCSService { public enum GroupChatEvent: Sendable {
  case started(RCSService.GroupChatStartedEvent)
  case ended(RCSService.GroupChatEndedEvent)
  case subjectUpdated(RCSService.GroupChatSubjectUpdatedEvent)
  case participantsAdded(RCSService.GroupChatParticipantsAddedEvent)
  case participantsRemoved(RCSService.GroupChatParticipantsRemovedEvent)
  case subjectInvalidated(RCSService.GroupChatSubjectInvalidatedEvent)
} }
extension RCSService { public struct GroupChatStartedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var participants: [RCSHandle.URI] = []
  private var _creator: RCSHandle.URI?; public var creator: RCSHandle.URI { get { _creator ?? _missing() } set { _creator = newValue } }
  public var subject: String = ""
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct GroupChatEndedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  private var _endedBy: RCSHandle.URI?; public var endedBy: RCSHandle.URI { get { _endedBy ?? _missing() } set { _endedBy = newValue } }
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct GroupChatSubjectUpdatedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var newSubject: String = ""
  private var _changedBy: RCSHandle.URI?; public var changedBy: RCSHandle.URI { get { _changedBy ?? _missing() } set { _changedBy = newValue } }
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct GroupChatParticipantsAddedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var addedParticipants: [RCSHandle.URI] = []
  private var _addedBy: RCSHandle.URI?; public var addedBy: RCSHandle.URI { get { _addedBy ?? _missing() } set { _addedBy = newValue } }
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct GroupChatParticipantsRemovedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  public var removedParticipants: [RCSHandle.URI] = []
  private var _removedBy: RCSHandle.URI?; public var removedBy: RCSHandle.URI { get { _removedBy ?? _missing() } set { _removedBy = newValue } }
  public var removedCurrentUser: Bool = false
  public var isEndToEndEncrypted: Bool = false
  init() {}
} }
extension RCSService { public struct RemoteCapabilitiesRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: RCSHandle?; public var handle: RCSHandle { get { _handle ?? _missing() } set { _handle = newValue } }
  public var cachePolicy: RCSService.RemoteCapabilitiesRequest.CachePolicy = .cacheOnly
  public init(cellularServiceID: CellularServiceID, handle: RCSHandle, cachePolicy: RCSService.RemoteCapabilitiesRequest.CachePolicy) { self.cellularServiceID = cellularServiceID; self.handle = handle; self.cachePolicy = cachePolicy }
  init() {}
} }
extension RCSService.RemoteCapabilitiesRequest { public enum CachePolicy: Sendable, Codable {
  case cacheOnly
  case cacheOrRemote
} }
extension RCSService { public struct RemoteCapabilities: @unchecked Sendable, Codable {
  public var alternativeHandles: [RCSHandle] = []
  public var isBusinessHandle: Bool = false
  public var supportsChat: Bool = false
  public var supportsFileTransfer: Bool = false
  public var supportsGeolocation: Bool = false
  public var availability: RCSService.RemoteCapabilities.Availability? = nil
  public var validUntil: Date? = nil
  public var supportsEndToEndEncryption: Bool = false
  public var supportsExtendedMessagingCustomReaction: Bool = false
  public var supportsExtendedMessagingReaction: Bool = false
  public var supportsExtendedMessagingReply: Bool = false
  init() {}
} }
extension RCSService.RemoteCapabilities { public enum Availability: Sendable, Codable {
  case available
  case unavailable
} }
extension RCSService { public struct SuggestionResponse: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _destination: RCSHandle?; public var destination: RCSHandle { get { _destination ?? _missing() } set { _destination = newValue } }
  private var _messageID: RCSMessageID?; public var messageID: RCSMessageID { get { _messageID ?? RCSMessageID() } set { _messageID = newValue } }
  private var _originatingMessageID: RCSMessageID?; public var originatingMessageID: RCSMessageID { get { _originatingMessageID ?? RCSMessageID() } set { _originatingMessageID = newValue } }
  private var _suggestion: RCSService.Business.Suggestion?; public var suggestion: RCSService.Business.Suggestion { get { _suggestion ?? _missing() } set { _suggestion = newValue } }
  public init(cellularServiceID: CellularServiceID, destination: RCSHandle, messageID: RCSMessageID, originatingMessageID: RCSMessageID, suggestion: RCSService.Business.Suggestion) { self.cellularServiceID = cellularServiceID; self.destination = destination; self.messageID = messageID; self.originatingMessageID = originatingMessageID; self.suggestion = suggestion }
  init() {}
} }
extension RCSService { public struct BusinessInformationRequest: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _handle: RCSHandle.URI?; public var handle: RCSHandle.URI { get { _handle ?? _missing() } set { _handle = newValue } }
  public var cachePolicy: RCSService.BusinessInformationRequest.CachePolicy = .cacheOnly
  public var welcomeMessageInformation: RCSService.BusinessInformationRequest.WelcomeMessageInformation? = nil
  public init(cellularServiceID: CellularServiceID, handle: RCSHandle.URI, cachePolicy: RCSService.BusinessInformationRequest.CachePolicy) { self.cellularServiceID = cellularServiceID; self.handle = handle; self.cachePolicy = cachePolicy }
  init() {}
} }
extension RCSService.BusinessInformationRequest { public enum CachePolicy: Sendable, Codable {
  case cacheOnly
  case remoteOnly
  case cacheOrRemote
} }
extension RCSService.BusinessInformationRequest { public struct WelcomeMessageInformation: @unchecked Sendable {
  public var contextualInformation: String? = nil
  public var identifier: String = ""
  public init(identifier: String, contextualInformation: String? = nil) { self.identifier = identifier; self.contextualInformation = contextualInformation }
  init() {}
} }
extension RCSService { public struct Business: @unchecked Sendable {
  public var description: String? = nil
  public var providerName: String? = nil
  public var organizationNames: [RCSService.Business.OrganizationName] = []
  public var categoryNames: [String] = []
  public var communicationAddress: RCSService.Business.CommunicationAddress? = nil
  public var addressEntries: [RCSService.Business.AddressEntry] = []
  public var emailAddress: String? = nil
  public var websiteURL: URL? = nil
  public var verificationDetails: RCSService.Business.VerificationDetails? = nil
  public var termsAndConditionsURL: URL? = nil
  public var themeColor: CGColor? = nil
  public var backgroundImageURL: URL? = nil
  public var styleSheetTemplateURL: URL? = nil
  public var persistentMenu: RCSService.Business.Menu? = nil
  public var mediaEntries: [RCSService.Business.MediaEntry] = []
  public var version: String? = nil
  public var capabilities: RCSService.Business.Capabilities? = nil
  public var welcomeMessage: RCSService.Business.WelcomeMessage? = nil
  init() {}
} }
extension RCSService.Business { public struct OrganizationName: @unchecked Sendable, Codable {
  public var displayName: String = ""
  public var nameType: RCSService.Business.OrganizationName.NameType = .officialName
  init() {}
} }
extension RCSService.Business.OrganizationName { public enum NameType: Sendable, Codable {
  case officialName
} }
extension RCSService.Business { public struct CommunicationAddress: @unchecked Sendable, Codable {
  private var _telephoneDetails: RCSService.Business.TelephoneDetails?; public var telephoneDetails: RCSService.Business.TelephoneDetails { get { _telephoneDetails ?? RCSService.Business.TelephoneDetails() } set { _telephoneDetails = newValue } }
  public var uriEntries: [RCSService.Business.URIEntry] = []
  init() {}
} }
extension RCSService.Business { public struct TelephoneDetails: @unchecked Sendable, Codable {
  public var label: String = ""
  public var phoneNumber: String = ""
  public var phoneNumberType: String = ""
  init() {}
} }
extension RCSService.Business { public struct URIEntry: @unchecked Sendable, Codable {
  public var uri: URL = URL(fileURLWithPath: "/")
  public var type: RCSService.Business.URIEntry.URIType = .sip
  public var label: RCSService.Business.URIEntry.Label = .serviceID
  init() {}
} }
extension RCSService.Business.URIEntry { public enum URIType: Sendable, Codable {
  case sip
  case other
} }
extension RCSService.Business.URIEntry { public enum Label: Sendable, Codable {
  case serviceID
  case sms
} }
extension RCSService.Business { public struct AddressEntry: @unchecked Sendable, Codable {
  public var address: String = ""
  public var label: String = ""
  init() {}
} }
extension RCSService.Business { public struct VerificationDetails: @unchecked Sendable, Codable {
  public var isVerified: Bool = false
  public var verifiedBy: String? = nil
  public var expirationDate: Date? = nil
  init() {}
} }
extension RCSService.Business { public struct Menu: @unchecked Sendable {
  public var title: String? = nil
  public var contents: [RCSService.Business.Menu.Content] = []
  init() {}
} }
extension RCSService.Business.Menu { public enum Content: Sendable {
  case submenu(RCSService.Business.Menu)
  case suggestion(RCSService.Business.Suggestion)
} }
extension RCSService.Business { public struct MediaEntry: @unchecked Sendable {
  public var label: RCSService.Business.MediaEntry.Label = .icon
  private var _media: RCSService.Business.Media?; public var media: RCSService.Business.Media { get { _media ?? RCSService.Business.Media() } set { _media = newValue } }
  public var contentType: RCSService.Business.MediaEntry.ContentType = .logo
  init() {}
} }
extension RCSService.Business.MediaEntry { public enum Label: Sendable, Codable {
  case icon
} }
extension RCSService.Business { public struct Media: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  public var sha256Digest: String? = nil
  init() {}
} }
extension RCSService.Business.MediaEntry { public enum ContentType: Sendable, Codable {
  case logo
  case other
} }
extension RCSService.Business { public struct Capabilities: @unchecked Sendable, Codable {
  public var supportedFeatures: [RCSService.Business.Feature] = []
  public var versionID: String = ""
  init() {}
} }
extension RCSService.Business { public struct WelcomeMessage: @unchecked Sendable {
  private var _content: RCSService.Business.WelcomeMessage.Content?; public var content: RCSService.Business.WelcomeMessage.Content { get { _content ?? _missing() } set { _content = newValue } }
  init() {}
} }
extension RCSService.Business.WelcomeMessage { public enum Content: Sendable {
  case card(RCSService.Business.Card)
  case cardCarousel(RCSService.Business.CardCarousel)
  case prefilledText(String)
} }
extension RCSService.Business { public enum Feature: Sendable, Codable {
  case business
  case businessStandalone
  case chat
  case customReaction
  case fileTransfer
  case geoPush
  case reaction
  case reply
} }
extension RCSService { public enum Error: Swift.Error, Sendable {
  case serviceUnavailable
  case invalidArgument
  case decodingFailed
  case notSupported
  case unknown
  case temporaryError
  case permanentError
  case internalError
  case notFound
  case maximumSizeExceeded
  case endToEndEncryptionNotSupported
} }
extension RCSService { public struct GroupChatSubjectInvalidatedEvent: @unchecked Sendable {
  private var _cellularServiceID: CellularServiceID?; public var cellularServiceID: CellularServiceID { get { _cellularServiceID ?? CellularServiceID() } set { _cellularServiceID = newValue } }
  private var _groupHandle: RCSHandle.Group?; public var groupHandle: RCSHandle.Group { get { _groupHandle ?? RCSHandle.Group() } set { _groupHandle = newValue } }
  init() {}
} }
extension TelephonyMessagingSession { public enum Error: Swift.Error, Sendable, Codable, LocalizedError {
  case invalidSession
  case serviceUnavailable
  case invalidArgument
  case internalError
} }
