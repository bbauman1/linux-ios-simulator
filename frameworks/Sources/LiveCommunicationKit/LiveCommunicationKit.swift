// The names of Apple's LiveCommunicationKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("LiveCommunicationKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class TelephonyConversationManager: NSObject, @unchecked Sendable {
  public static let sharedInstance: TelephonyConversationManager = TelephonyConversationManager()
  open var cellularServices: [CellularService] = []
  open func startCellularConversation(_ a: StartCellularConversationAction) async throws { throw _unavailable() }
}
public struct StartCellularConversationAction: @unchecked Sendable {
  public init(_ a: Handle, cellularService: CellularService? = nil) {  }
  public init(_ a: ConversationHistoryManager.RecentConversation) {  }
  init() {}
}
public struct CellularService: @unchecked Sendable {
  public var label: String = ""
  public var id: UUID = UUID()
  init() {}
}
public struct Handle: Hashable, @unchecked Sendable {
  public var type: Handle.Kind = .emailAddress
  public var displayName: String = ""
  public var value: String = ""
  public init(type: Handle.Kind, value: String, displayName: String? = nil) { self.type = type; self.value = value }
  init() {}
}
extension Handle { public enum Kind: Sendable {
  case emailAddress
  case phoneNumber
  case generic
} }
open class ConversationManager: NSObject, @unchecked Sendable {
  private var _configuration: ConversationManager.Configuration?; open var configuration: ConversationManager.Configuration { get { if let it = _configuration { return it }; let it: ConversationManager.Configuration = ConversationManager.Configuration(); _configuration = it; return it } set { _configuration = newValue } }
  open var conversations: [Conversation] = []
  open var pendingActions: [ConversationAction] = []
  open weak var delegate: (any ConversationManagerDelegate)? = nil
  public convenience init(configuration: ConversationManager.Configuration) { self.init(); self.configuration = configuration }
  open func perform(_ a: [ConversationAction]) async throws { throw _unavailable() }
  open func invalidate() {  }
  open func pendingConversationActions(of: ConversationAction.Type, for b: Conversation) -> [ConversationAction] { [] }
  open func reportConversationEvent(_ a: Conversation.Event, for b: Conversation) {  }
  open func reportNewIncomingConversation(uuid: UUID, update: Conversation.Update) async throws { throw _unavailable() }
  public static func reportNewIncomingVoIPPushPayload(_ a: [AnyHashable : Any]) async throws { throw _unavailable() }
}
extension ConversationManager { public struct Configuration: @unchecked Sendable {
  public var iconTemplateImageData: Data? = nil
  public var includesConversationInRecents: Bool = false
  public var maximumConversationGroups: Int = 0
  public var maximumConversationsPerConversationGroup: Int = 0
  public var ringtoneName: String? = nil
  public var supportedHandleTypes: Set<Handle.Kind> = []
  public var supportsAudioTranslation: Bool = false
  public var supportsVideo: Bool = false
  public init(ringtoneName: String? = nil, iconTemplateImageData: Data? = nil, maximumConversationGroups: Int, maximumConversationsPerConversationGroup: Int, includesConversationInRecents: Bool, supportsVideo: Bool, supportedHandleTypes: Set<Handle.Kind>) { self.ringtoneName = ringtoneName; self.iconTemplateImageData = iconTemplateImageData; self.maximumConversationGroups = maximumConversationGroups; self.maximumConversationsPerConversationGroup = maximumConversationsPerConversationGroup; self.includesConversationInRecents = includesConversationInRecents; self.supportsVideo = supportsVideo; self.supportedHandleTypes = supportedHandleTypes }
  public init(ringtoneName: String? = nil, iconTemplateImageData: Data? = nil, maximumConversationGroups: Int, maximumConversationsPerConversationGroup: Int, includesConversationInRecents: Bool, supportsVideo: Bool, supportedHandleTypes: Set<Handle.Kind>, supportsAudioTranslation: Bool) { self.ringtoneName = ringtoneName; self.iconTemplateImageData = iconTemplateImageData; self.maximumConversationGroups = maximumConversationGroups; self.maximumConversationsPerConversationGroup = maximumConversationsPerConversationGroup; self.includesConversationInRecents = includesConversationInRecents; self.supportsVideo = supportsVideo; self.supportedHandleTypes = supportedHandleTypes; self.supportsAudioTranslation = supportsAudioTranslation }
  init() {}
} }
public protocol ConversationManagerDelegate: NSObjectProtocol {
  func conversationManagerDidBegin(_ a: ConversationManager)
  func conversationManagerDidReset(_ a: ConversationManager)
  func conversationManager(_ a: ConversationManager, conversationChanged: Conversation)
  func conversationManager(_ a: ConversationManager, didActivate: AVAudioSession)
  func conversationManager(_ a: ConversationManager, didDeactivate: AVAudioSession)
  func conversationManager(_ a: ConversationManager, perform: ConversationAction)
  func conversationManager(_ a: ConversationManager, timedOutPerforming: ConversationAction)
}
extension ConversationManagerDelegate {
  public func conversationManagerDidBegin(_ a: ConversationManager) {  }
  public func conversationManagerDidReset(_ a: ConversationManager) {  }
  public func conversationManager(_ a: ConversationManager, conversationChanged: Conversation) {  }
  public func conversationManager(_ a: ConversationManager, didActivate: AVAudioSession) {  }
  public func conversationManager(_ a: ConversationManager, didDeactivate: AVAudioSession) {  }
  public func conversationManager(_ a: ConversationManager, perform: ConversationAction) {  }
  public func conversationManager(_ a: ConversationManager, timedOutPerforming: ConversationAction) {  }
}
open class ConversationHistoryManager: NSObject, @unchecked Sendable {
  public static let sharedInstance: ConversationHistoryManager = ConversationHistoryManager()
  open func recentConversations(matching: Predicate<ConversationHistoryManager.RecentConversation>) async throws -> [ConversationHistoryManager.RecentConversation] { throw _unavailable() }
  open func markConversationAsRead(_ a: ConversationHistoryManager.RecentConversation) async throws { throw _unavailable() }
  open func markConversationsAsRead(_ a: [ConversationHistoryManager.RecentConversation]) async throws { throw _unavailable() }
}
extension ConversationHistoryManager { public struct RecentConversation: @unchecked Sendable {
  public var date: Date = Date(timeIntervalSince1970: 0)
  public var direction: ConversationHistoryManager.RecentConversation.Direction = .incoming
  public var duration: TimeInterval = 0
  public var handles: [Handle] = []
  public var isRead: Bool = false
  public var status: ConversationHistoryManager.RecentConversation.Status = .unknown
  public var id: UUID = UUID()
  init() {}
} }
extension ConversationHistoryManager.RecentConversation { public enum Direction: Sendable {
  case incoming
  case outgoing
} }
extension ConversationHistoryManager.RecentConversation { public enum Status: Sendable {
  case answeredElsewhere
  case cancelled
  case connected
  case missed
  case unknown
} }
extension ConversationHistoryManager { public struct ConversationHistoryDidUpdate: @unchecked Sendable {
  public init() {  }
} }
open class Conversation: NSObject, @unchecked Sendable {
  open var localMember: Handle? = nil
  open var state: Conversation.State = .idle
  open var uuid: UUID = UUID()
}
extension Conversation { public enum State: Sendable {
  case idle
  case joined
  case joining
  case leaving
  case left
  case paused
} }
extension Conversation { public enum Event: Sendable {
  case conversationConnected(Date)
  case conversationEnded(Date, Conversation.EndedReason)
  case conversationStartedConnecting(Date)
  case conversationUpdated(Conversation.Update)
} }
extension Conversation { public enum EndedReason: Sendable {
  case declinedElsewhere
  case failed
  case joinedElsewhere
  case remoteEnded
  case unanswered
} }
extension Conversation { public struct Update: @unchecked Sendable {
  public var activeRemoteMembers: Set<Handle>? = nil
  public var capabilities: Conversation.Capabilities? = nil
  public var localMember: Handle? = nil
  public var members: Set<Handle>? = nil
  public init(localMember: Handle? = nil, members: Set<Handle>? = nil, activeRemoteMembers: Set<Handle>? = nil, capabilities: Conversation.Capabilities? = nil) { self.localMember = localMember; self.members = members; self.activeRemoteMembers = activeRemoteMembers; self.capabilities = capabilities }
  init() {}
} }
extension Conversation { public struct Capabilities: @unchecked Sendable {
  private var _which = ""
  public static var merging: Conversation.Capabilities { var it = Capabilities(); it._which = "merging"; return it }
  public static var pausing: Conversation.Capabilities { var it = Capabilities(); it._which = "pausing"; return it }
  public static var playingTones: Conversation.Capabilities { var it = Capabilities(); it._which = "playingTones"; return it }
  public static var unmerging: Conversation.Capabilities { var it = Capabilities(); it._which = "unmerging"; return it }
  public static var video: Conversation.Capabilities { var it = Capabilities(); it._which = "video"; return it }
  init() {}
} }
open class ConversationAction: NSObject, @unchecked Sendable {
  open var conversationUUID: UUID = UUID()
  open var uuid: UUID = UUID()
  open var timeoutDate: Date = Date(timeIntervalSince1970: 0)
  open var state: ConversationAction.State = .complete
  public convenience init(conversationUUID: UUID, timeoutDate: Date) { self.init(); self.conversationUUID = conversationUUID; self.timeoutDate = timeoutDate }
  open func fulfill() {  }
  open func fail() {  }
}
extension ConversationAction { public enum State: Sendable {
  case complete
  case failed(reason: String)
  case idle
  case running
} }
open class EndConversationAction: ConversationAction, @unchecked Sendable {
  public convenience init(conversationUUID: UUID) { self.init() }
  open func fulfill(dateEnded: Date) {  }
}
open class JoinConversationAction: ConversationAction, @unchecked Sendable {
  public convenience init(conversationUUID: UUID) { self.init() }
  open func fulfill(dateConnected: Date) {  }
}
open class MergeConversationAction: ConversationAction, @unchecked Sendable {
  open var conversationUUIDToMergeWith: UUID = UUID()
  public convenience init(conversationUUID: UUID, conversationUUIDToMergeWith: UUID) { self.init(); self.conversationUUIDToMergeWith = conversationUUIDToMergeWith }
}
open class MuteConversationAction: ConversationAction, @unchecked Sendable {
  open var isMuted: Bool = false
  public convenience init(conversationUUID: UUID, isMuted: Bool) { self.init(); self.isMuted = isMuted }
}
open class PauseConversationAction: ConversationAction, @unchecked Sendable {
  open var isPaused: Bool = false
  public convenience init(conversationUUID: UUID, isPaused: Bool) { self.init(); self.isPaused = isPaused }
}
open class PlayToneAction: ConversationAction, @unchecked Sendable {
  open var digits: String = ""
  open var tone: PlayToneAction.Tone = .hardPause
  public convenience init(conversationUUID: UUID, digits: String, tone: PlayToneAction.Tone) { self.init(); self.digits = digits; self.tone = tone }
}
extension PlayToneAction { public enum Tone: Sendable {
  case hardPause
  case single
  case softPause
} }
open class SetTranslatingAction: ConversationAction, @unchecked Sendable {
  open var isTranslating: Bool = false
  private var _localLanguage: Locale.Language?; open var localLanguage: Locale.Language { get { if let it = _localLanguage { return it }; let it: Locale.Language = Locale.current.language; _localLanguage = it; return it } set { _localLanguage = newValue } }
  private var _remoteLanguage: Locale.Language?; open var remoteLanguage: Locale.Language { get { if let it = _remoteLanguage { return it }; let it: Locale.Language = Locale.current.language; _remoteLanguage = it; return it } set { _remoteLanguage = newValue } }
  public convenience init(conversationID: UUID, isTranslating: Bool, localLanguage: Locale.Language, remoteLanguage: Locale.Language) { self.init(); self.isTranslating = isTranslating; self.localLanguage = localLanguage; self.remoteLanguage = remoteLanguage }
  open func fulfill(using: SetTranslatingAction.TranslationEngine) {  }
}
extension SetTranslatingAction { public enum TranslationEngine: Sendable {
  case `default`
  case custom
} }
open class StartConversationAction: ConversationAction, @unchecked Sendable {
  open var handles: [Handle] = []
  open var isVideo: Bool = false
  public convenience init(conversationUUID: UUID, handles: [Handle], isVideo: Bool) { self.init(); self.handles = handles; self.isVideo = isVideo }
  open func fulfill(dateStarted: Date) {  }
}
open class UnmergeConversationAction: ConversationAction, @unchecked Sendable {
  public convenience init(conversationUUID: UUID) { self.init() }
}
public protocol LiveAssistanceExtension {
  func prepareAssistanceRequest(_ a: LiveAssistanceRequest) async throws -> LiveAssistanceRequest.Response
  func resumeRequest(_ a: LiveAssistanceRequest) async throws -> LiveAssistanceRequest.Response
}
extension LiveAssistanceExtension {
  public func prepareAssistanceRequest(_ a: LiveAssistanceRequest) async throws -> LiveAssistanceRequest.Response { throw _unavailable() }
  public func resumeRequest(_ a: LiveAssistanceRequest) async throws -> LiveAssistanceRequest.Response { throw _unavailable() }
}
public struct LiveAssistanceRequest: @unchecked Sendable {
  public var id: UUID = UUID()
  public var url: URL = URL(fileURLWithPath: "/")
  init() {}
}
extension LiveAssistanceRequest { public enum Response: Sendable {
  case proceed
  case requiresUserInput(reason: LiveAssistanceLaunchReason)
} }
public enum LiveAssistanceLaunchReason: Sendable {
  case signIn
  case additionalInfo
}
public enum LiveAssistanceRequestError: Swift.Error, Sendable {
  case cannotFulfill(message: String?)
  case unknown(message: String)
}
public protocol LiveAssistanceExtensionConfiguration {
}
public enum LiveAssistance: Sendable {
  public static var extensionPointName: String { "" }
  public static var containerAppLaunchActivityType: String { "" }
  public static var containerAppLaunchRequestIDKey: String { "" }
  public static var containerAppLaunchReasonKey: String { "" }
  public static func returnToCall(requestID: UUID) {  }
}
public protocol LiveAssistanceRequesterPresenceObserving {
  func requesterDidLeave(_ a: LiveAssistanceRequest) async
  func requesterDidRejoin(_ a: LiveAssistanceRequest) async
  func requestCallDidEnd(_ a: LiveAssistanceRequest) async
}
extension LiveAssistanceRequesterPresenceObserving {
  public func requesterDidLeave(_ a: LiveAssistanceRequest) async {  }
  public func requesterDidRejoin(_ a: LiveAssistanceRequest) async {  }
  public func requestCallDidEnd(_ a: LiveAssistanceRequest) async {  }
}
