@_exported import Foundation
import FoundationAdditions

// Siri and Shortcuts are not here. Intents keep what the app puts in them, and donated ones and shortcuts live as long as the app runs.

public let INIntentErrorDomain = "IntentsErrorDomain"
public enum INIntentHandlingStatus: Int, Sendable { case unspecified, ready, inProgress, success, failure, deferredToApplication, userConfirmationRequired }
public enum INInteractionDirection: Int, Sendable { case unspecified, outgoing, incoming }
public enum INPersonHandleType: Int, Sendable { case unknown, emailAddress, phoneNumber }
public enum INPersonSuggestionType: Int, Sendable { case none, socialProfile, instantMessageAddress }
public enum INSiriAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
public enum INCallCapability: Int, Sendable { case unknown, audioCall, videoCall }
public enum INCallDestinationType: Int, Sendable { case unknown, normal, emergency, voicemail, redial, callBack }
public enum INCallAudioRoute: Int, Sendable { case unknown, speakerphoneAudioRoute, bluetoothAudioRoute }
public enum INOutgoingMessageType: Int, Sendable { case unknown, outgoingMessageText, outgoingMessageAudio }

open class INPreferences: NSObject {
  open class func siriAuthorizationStatus() -> INSiriAuthorizationStatus { .denied }
  open class func requestSiriAuthorization(_ handler: @escaping @Sendable (INSiriAuthorizationStatus) -> Void) { DispatchQueue.global().async { handler(.denied) } }
  open class func siriLanguageCode() -> String { Locale.current.identifier(.bcp47) }
}
public protocol INSpeakable: NSObjectProtocol { var spokenPhrase: String { get }; var pronunciationHint: String? { get }; var vocabularyIdentifier: String? { get } }
open class INSpeakableString: NSObject, INSpeakable, @unchecked Sendable {
  public let spokenPhrase: String, pronunciationHint: String?, vocabularyIdentifier: String?
  public init(vocabularyIdentifier: String, spokenPhrase: String, pronunciationHint: String?) { self.vocabularyIdentifier = vocabularyIdentifier; self.spokenPhrase = spokenPhrase; self.pronunciationHint = pronunciationHint }
  public init(spokenPhrase: String) { self.spokenPhrase = spokenPhrase; pronunciationHint = nil; vocabularyIdentifier = nil }
  open override func isEqual(_ object: Any?) -> Bool { (object as? INSpeakableString).map { $0.spokenPhrase == spokenPhrase && $0.vocabularyIdentifier == vocabularyIdentifier } ?? false }
  open override var hash: Int { spokenPhrase.hashValue }
}
open class INImage: NSObject, @unchecked Sendable {
  let name: String?, data: Data?, url: URL?
  public init(named name: String) { self.name = name; data = nil; url = nil }
  public init(imageData: Data) { name = nil; data = imageData; url = nil }
  public init?(url URL: URL) { name = nil; data = nil; url = URL }
  public convenience init?(url URL: URL, width: Double, height: Double) { self.init(url: URL) }
  public class func systemImageNamed(_ systemImageName: String) -> Self { unsafeDowncast(INImage(named: systemImageName), to: self) }
}
public struct INPersonHandleLabel: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let home = Self("_$!<Home>!$_"), work = Self("_$!<Work>!$_"), iPhone = Self("iPhone"), mobile = Self("_$!<Mobile>!$_"), main = Self("_$!<Main>!$_"), other = Self("_$!<Other>!$_")
}
open class INPersonHandle: NSObject, @unchecked Sendable {
  public let value: String?, type: INPersonHandleType, label: INPersonHandleLabel?
  public init(value: String?, type: INPersonHandleType, label: INPersonHandleLabel?) { self.value = value; self.type = type; self.label = label }
  public convenience init(value: String?, type: INPersonHandleType) { self.init(value: value, type: type, label: nil) }
  open override func isEqual(_ object: Any?) -> Bool { (object as? INPersonHandle).map { $0.value == value && $0.type == type && $0.label == label } ?? false }
  open override var hash: Int { value.hashValue }
}
open class INPerson: NSObject, @unchecked Sendable {
  public let personHandle: INPersonHandle?, nameComponents: PersonNameComponents?, displayName: String, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool, suggestionType: INPersonSuggestionType
  open var aliases: [INPersonHandle]?
  public init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool = false, suggestionType: INPersonSuggestionType = .none) {
    self.personHandle = personHandle; self.nameComponents = nameComponents; self.image = image; self.contactIdentifier = contactIdentifier; self.customIdentifier = customIdentifier; self.isMe = isMe; self.suggestionType = suggestionType
    self.displayName = displayName ?? nameComponents.map { $0.formatted() } ?? personHandle.value ?? ""
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? INPerson).map { $0.personHandle == personHandle && $0.displayName == displayName && $0.customIdentifier == customIdentifier } ?? false }
  open override var hash: Int { displayName.hashValue }
}

open class INIntent: NSObject, @unchecked Sendable {
  /// Required, so that a widget can make the intent that its provider names.
  public required override init() {}
  open var identifier: String? { nil }
  open var intentDescription: String? { nil }
  open var suggestedInvocationPhrase: String?
  private var images: [String: INImage] = [:]
  private static func name(_ path: AnyKeyPath) -> String { "\(path.hashValue)" }
  open func setImage<Value>(_ image: INImage?, forParameterNamed parameterName: KeyPath<INIntent, Value>) { images[Self.name(parameterName)] = image }
  open func image<Value>(forParameterNamed parameterName: KeyPath<INIntent, Value>) -> INImage? { images[Self.name(parameterName)] }
  open func keyImage() -> INImage? { images.values.first }
  func keep(_ image: INImage?, _ path: AnyKeyPath) { images[Self.name(path)] = image }
  func kept(_ path: AnyKeyPath) -> INImage? { images[Self.name(path)] }
}
public protocol INIntentSetImageKeyPath {}
extension INIntent: INIntentSetImageKeyPath {}
extension INIntentSetImageKeyPath where Self: INIntent {
  public func setImage<Value>(_ image: INImage?, forParameterNamed parameterName: KeyPath<Self, Value>) { keep(image, parameterName) }
  public func image<Value>(forParameterNamed parameterName: KeyPath<Self, Value>) -> INImage? { kept(parameterName) }
}
open class INIntentResponse: NSObject, @unchecked Sendable { open var userActivity: NSUserActivity? }
open class INIntentDonationMetadata: NSObject, @unchecked Sendable {}
open class INSendMessageIntentDonationMetadata: INIntentDonationMetadata, @unchecked Sendable {
  open var mentionsCurrentUser = false, isReplyToCurrentUser = false, notifyRecipientAnyway = false, recipientCount = 0
}
open class INSendMessageAttachment: NSObject, @unchecked Sendable { open var audioMessageFile: INFile? }
open class INFile: NSObject, @unchecked Sendable {
  public let data: Data, filename: String, fileURL: URL?, typeIdentifier: String?
  public init(data: Data, filename: String, typeIdentifier: String?) { self.data = data; self.filename = filename; fileURL = nil; self.typeIdentifier = typeIdentifier }
  public init(fileURL: URL, filename: String?, typeIdentifier: String?) { data = (try? Data(contentsOf: fileURL)) ?? Data(); self.filename = filename ?? fileURL.lastPathComponent; self.fileURL = fileURL; self.typeIdentifier = typeIdentifier }
}
open class INSendMessageIntent: INIntent, @unchecked Sendable {
  public required init() { fatalError("INSendMessageIntent needs its parameters") }
  public let recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?, attachments: [INSendMessageAttachment]?
  open var donationMetadata: INIntentDonationMetadata?
  public init(recipients: [INPerson]?, outgoingMessageType: INOutgoingMessageType, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?, attachments: [INSendMessageAttachment]?) {
    self.recipients = recipients; self.outgoingMessageType = outgoingMessageType; self.content = content; self.speakableGroupName = speakableGroupName; self.conversationIdentifier = conversationIdentifier
    self.serviceName = serviceName; self.sender = sender; self.attachments = attachments
  }
  public convenience init(recipients: [INPerson]?, content: String?, speakableGroupName: INSpeakableString?, conversationIdentifier: String?, serviceName: String?, sender: INPerson?) {
    self.init(recipients: recipients, outgoingMessageType: .outgoingMessageText, content: content, speakableGroupName: speakableGroupName, conversationIdentifier: conversationIdentifier, serviceName: serviceName, sender: sender, attachments: nil)
  }
}
public enum INSendMessageIntentResponseCode: Int, Sendable { case unspecified, ready, inProgress, success, failure, failureRequiringAppLaunch, failureMessageServiceNotAvailable, failureRequiringInAppAuthentication }
open class INSendMessageIntentResponse: INIntentResponse, @unchecked Sendable {
  public let code: INSendMessageIntentResponseCode
  public init(code: INSendMessageIntentResponseCode, userActivity: NSUserActivity?) { self.code = code; super.init(); self.userActivity = userActivity }
}
open class INCallRecord: NSObject, @unchecked Sendable {}
open class INStartCallIntent: INIntent, @unchecked Sendable {
  public required init() { fatalError("INStartCallIntent needs its parameters") }
  public let audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, recordTypeForRedialing: Int, callCapability: INCallCapability
  public init(audioRoute: INCallAudioRoute, destinationType: INCallDestinationType, contacts: [INPerson]?, recordTypeForRedialing: Int = 0, callCapability: INCallCapability) {
    self.audioRoute = audioRoute; self.destinationType = destinationType; self.contacts = contacts; self.recordTypeForRedialing = recordTypeForRedialing; self.callCapability = callCapability
  }
}
open class INStartAudioCallIntent: INIntent, @unchecked Sendable {
  public required init() { fatalError("INStartAudioCallIntent needs its parameters") }
  public let destinationType: INCallDestinationType, contacts: [INPerson]?
  public init(destinationType: INCallDestinationType = .unknown, contacts: [INPerson]?) { self.destinationType = destinationType; self.contacts = contacts }
}
open class INStartVideoCallIntent: INIntent, @unchecked Sendable {
  public required init() { fatalError("INStartVideoCallIntent needs its parameters") }
  public let contacts: [INPerson]?; public init(contacts: [INPerson]?) { self.contacts = contacts } }

/// Only an extension's base class: extensions don't run here.
open class INExtension: NSObject, @unchecked Sendable { public override init() {}; open func handler(for intent: INIntent) -> Any { self } }

open class INInteraction: NSObject, @unchecked Sendable {
  public let intent: INIntent, intentResponse: INIntentResponse?
  open var intentHandlingStatus: INIntentHandlingStatus { .unspecified }
  open var direction = INInteractionDirection.unspecified, dateInterval: DateInterval?, identifier = UUID().uuidString, groupIdentifier: String?
  private static let lock = NSLock()
  private nonisolated(unsafe) static var donated: [INInteraction] = []
  public init(intent: INIntent, response: INIntentResponse?) { self.intent = intent; intentResponse = response }
  open func donate(completion: (@Sendable ((any Error)?) -> Void)? = nil) {
    Self.lock.withLock { Self.donated.removeAll { $0.identifier == identifier }; Self.donated.append(self) }
    DispatchQueue.global().async { completion?(nil) }
  }
  open func donate() async throws { await withCheckedContinuation { done in donate { _ in done.resume() } } }
  private class func drop(_ completion: (@Sendable ((any Error)?) -> Void)?, _ which: (INInteraction) -> Bool) { lock.withLock { donated.removeAll(where: which) }; DispatchQueue.global().async { completion?(nil) } }
  open class func deleteAll(completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { _ in true } }
  open class func delete(with identifiers: [String], completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { identifiers.contains($0.identifier) } }
  open class func delete(with groupIdentifier: String, completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { $0.groupIdentifier == groupIdentifier } }
  open class func deleteAll() async throws { await withCheckedContinuation { done in deleteAll { _ in done.resume() } } }
}

public enum INShortcut: @unchecked Sendable {
  case intent(INIntent), userActivity(NSUserActivity)
  public init?(intent: INIntent) { self = .intent(intent) }
  public init(userActivity: NSUserActivity) { self = .userActivity(userActivity) }
  public var intent: INIntent? { if case .intent(let intent) = self { intent } else { nil } }
  public var userActivity: NSUserActivity? { if case .userActivity(let activity) = self { activity } else { nil } }
}
open class INVoiceShortcut: NSObject, @unchecked Sendable {
  public let identifier = UUID(), invocationPhrase: String, shortcut: INShortcut
  @_spi(IntentsUI) public init(_ phrase: String, _ shortcut: INShortcut) { invocationPhrase = phrase; self.shortcut = shortcut }
}
open class INVoiceShortcutCenter: NSObject, @unchecked Sendable {
  public static let shared = INVoiceShortcutCenter()
  private let lock = NSLock()
  private var all: [INVoiceShortcut] = []
  @_spi(IntentsUI) public func change(adding new: INVoiceShortcut?, removing old: INVoiceShortcut?) { lock.withLock { all.removeAll { $0 === old }; if let new { all.append(new) } } }
  open func getAllVoiceShortcuts(completion completionHandler: @escaping @Sendable ([INVoiceShortcut]?, (any Error)?) -> Void) { let all = lock.withLock { self.all }; DispatchQueue.global().async { completionHandler(all, nil) } }
  open func allVoiceShortcuts() async throws -> [INVoiceShortcut] { lock.withLock { all } }
  open func getVoiceShortcut(with identifier: UUID, completion completionHandler: @escaping @Sendable (INVoiceShortcut?, (any Error)?) -> Void) { let one = lock.withLock { all.first { $0.identifier == identifier } }; DispatchQueue.global().async { completionHandler(one, nil) } }
  open func setShortcutSuggestions(_ suggestions: [INShortcut]) {}
}
extension NSUserActivity {
  private final class Phrases: @unchecked Sendable { let lock = NSLock(); let table = NSMapTable<NSUserActivity, NSString>.weakToStrongObjects() }
  private static let phrases = Phrases()
  public var suggestedInvocationPhrase: String? {
    get { Self.phrases.lock.withLock { Self.phrases.table.object(forKey: self) as String? } }
    set { Self.phrases.lock.withLock { if let newValue { Self.phrases.table.setObject(newValue as NSString, forKey: self) } else { Self.phrases.table.removeObject(forKey: self) } } }
  }
}
