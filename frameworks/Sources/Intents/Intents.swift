@_exported import Foundation
import CoreGraphics
import CoreLocation
import FoundationAdditions
import UserNotifications

extension INSendMessageIntent: UNNotificationContentProviding {}
extension INStartCallIntent: UNNotificationContentProviding {}

// Siri and the Shortcuts app are not here. Intents keep what the app puts in them. Shortcuts that the user adds and what the app donates
// stay on disk, so that the app finds them the next time it runs. SIM_SIRI and SIM_FOCUS answer for the user.

private func setting(_ name: String) -> String? { ProcessInfo.processInfo.environment[name]?.lowercased() }

// MARK: - Permission

open class INPreferences: NSObject {
  private static let key = "tapsim.siri"
  open class func siriAuthorizationStatus() -> INSiriAuthorizationStatus {
    switch setting("SIM_SIRI") {
    case "authorized", "yes", "1": .authorized
    case "denied", "no", "0": .denied
    case "restricted": .restricted
    default: INSiriAuthorizationStatus(rawValue: UserDefaults.standard.integer(forKey: key)) ?? .notDetermined
    }
  }
  @preconcurrency open class func requestSiriAuthorization(_ handler: @escaping @Sendable (INSiriAuthorizationStatus) -> Void) {
    let now = siriAuthorizationStatus()
    guard now == .notDetermined else { DispatchQueue.global().async { handler(now) }; return }
    simulatorAsk(forAccessTo: "siri", purposes: ["NSSiriUsageDescription"], title: "Would You Like to Use “\(simulatorAppName)” with Siri?") { allowed in
      let answer = allowed ? INSiriAuthorizationStatus.authorized : .denied
      UserDefaults.standard.set(answer.rawValue, forKey: key); handler(answer)
    }
  }
  open class func siriLanguageCode() -> String { Locale.current.identifier(.bcp47) }
}
open class INFocusStatusCenter: NSObject, @unchecked Sendable {
  open class var `default`: INFocusStatusCenter { one }
  private static let one = INFocusStatusCenter(), key = "tapsim.focus"
  /// SIM_FOCUS=on|off says whether a Focus is on, and allows the app to know.
  open var authorizationStatus: INFocusStatusAuthorizationStatus { setting("SIM_FOCUS") != nil ? .authorized : INFocusStatusAuthorizationStatus(rawValue: UserDefaults.standard.integer(forKey: Self.key)) ?? .notDetermined }
  open var focusStatus: INFocusStatus { INFocusStatus(isFocused: authorizationStatus == .authorized ? ["on", "yes", "1"].contains(setting("SIM_FOCUS")) : nil) }
  @preconcurrency open func requestAuthorization(completionHandler: (@Sendable (INFocusStatusAuthorizationStatus) -> Void)? = nil) {
    let now = authorizationStatus
    guard now == .notDetermined else { DispatchQueue.global().async { completionHandler?(now) }; return }
    simulatorAsk(forAccessTo: "focus", purposes: ["NSFocusStatusUsageDescription"], title: "Allow “\(simulatorAppName)” to share that you have notifications silenced when using Focus?") { allowed in
      let answer = allowed ? INFocusStatusAuthorizationStatus.authorized : .denied
      UserDefaults.standard.set(answer.rawValue, forKey: Self.key); completionHandler?(answer)
    }
  }
  open func requestAuthorization() async -> INFocusStatusAuthorizationStatus { await withCheckedContinuation { done in requestAuthorization { done.resume(returning: $0) } } }
}

// MARK: - People, words and pictures

public protocol INSpeakable: NSObjectProtocol { var spokenPhrase: String { get }; var pronunciationHint: String? { get }; var vocabularyIdentifier: String? { get }; var alternativeSpeakableMatches: [any INSpeakable]? { get } }
extension INSpeakable { public var alternativeSpeakableMatches: [any INSpeakable]? { nil } }
open class INSpeakableString: _INRecord, INSpeakable, @unchecked Sendable {
  open var spokenPhrase: String { value("spokenPhrase") ?? "" }
  open var pronunciationHint: String? { value("pronunciationHint") }
  open var vocabularyIdentifier: String? { value("vocabularyIdentifier") }
  public convenience init(vocabularyIdentifier: String, spokenPhrase: String, pronunciationHint: String?) { self.init(); with(["vocabularyIdentifier": vocabularyIdentifier, "spokenPhrase": spokenPhrase, "pronunciationHint": pronunciationHint]) }
  public convenience init(identifier: String, spokenPhrase: String, pronunciationHint: String?) { self.init(vocabularyIdentifier: identifier, spokenPhrase: spokenPhrase, pronunciationHint: pronunciationHint) }
  public convenience init(spokenPhrase: String) { self.init(); set(spokenPhrase, "spokenPhrase") }
}
open class INImage: _INRecord, @unchecked Sendable {
  public convenience init(named name: String) { self.init(); set(name, "name") }
  public convenience init(imageData: Data) { self.init(); set(imageData, "data") }
  public convenience init?(url URL: URL) { self.init(); set(URL, "url") }
  public convenience init?(url URL: URL, width: Double, height: Double) { self.init(); with(["url": URL, "width": width, "height": height]) }
  open class func systemImageNamed(_ systemImageName: String) -> Self { Self.init().with(["symbol": systemImageName]) }
  @_spi(IntentsUI) public final var _name: String? { value("name") }
  @_spi(IntentsUI) public final var _symbol: String? { value("symbol") }
  @_spi(IntentsUI) public final var _data: Data? { value("data") ?? (value("url") as URL?).flatMap { $0.isFileURL ? try? Data(contentsOf: $0) : nil } }
  @_spi(IntentsUI) public final var _url: URL? { value("url") }
}
open class INFile: _INRecord, @unchecked Sendable {
  open var data: Data { value("data") ?? fileURL.flatMap { try? Data(contentsOf: $0) } ?? Data() }
  open var filename: String { get { value("filename") ?? fileURL?.lastPathComponent ?? "" } set { set(newValue, "filename") } }
  open var fileURL: URL? { value("fileURL") }
  open var typeIdentifier: String? { value("typeIdentifier") }
  open var removedOnCompletion: Bool { get { value("removedOnCompletion") ?? false } set { set(newValue, "removedOnCompletion") } }
  public convenience init(data: Data, filename: String, typeIdentifier: String?) { self.init(); with(["data": data, "filename": filename, "typeIdentifier": typeIdentifier]) }
  public convenience init(fileURL: URL, filename: String?, typeIdentifier: String?) { self.init(); with(["fileURL": fileURL, "filename": filename, "typeIdentifier": typeIdentifier]) }
}
public struct INPersonHandleLabel: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let home = Self("_$!<Home>!$_"), work = Self("_$!<Work>!$_"), iPhone = Self("iPhone"), mobile = Self("_$!<Mobile>!$_"), main = Self("_$!<Main>!$_"), homeFax = Self("_$!<HomeFAX>!$_"),
    workFax = Self("_$!<WorkFAX>!$_"), pager = Self("_$!<Pager>!$_"), other = Self("_$!<Other>!$_"), school = Self("_$!<School>!$_")
}
public struct INPersonRelationship: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  private init(contacts name: String) { rawValue = "_$!<\(name)>!$_" }
  public static let father = Self(contacts: "Father"), mother = Self(contacts: "Mother"), parent = Self(contacts: "Parent"), brother = Self(contacts: "Brother"), sister = Self(contacts: "Sister"), child = Self(contacts: "Child"),
    son = Self(contacts: "Son"), daughter = Self(contacts: "Daughter"), friend = Self(contacts: "Friend"), spouse = Self(contacts: "Spouse"), partner = Self(contacts: "Partner"), assistant = Self(contacts: "Assistant"), manager = Self(contacts: "Manager")
}
open class INPersonHandle: _INRecord, @unchecked Sendable {
  open var value: String? { self.value("value") }
  open var type: INPersonHandleType { self.value("type") ?? .unknown }
  open var label: INPersonHandleLabel? { self.value("label") }
  public convenience init(value: String?, type: INPersonHandleType, label: INPersonHandleLabel?) { self.init(); with(["value": value, "type": type, "label": label]) }
  public convenience init(value: String?, type: INPersonHandleType) { self.init(value: value, type: type, label: nil) }
}
open class INPerson: _INRecord, INSpeakable, @unchecked Sendable {
  open var personHandle: INPersonHandle? { value("personHandle") }
  open var nameComponents: PersonNameComponents? { value("nameComponents") }
  /// Without a name of its own: the parts of the name, or the handle.
  open var displayName: String { value("displayName") ?? nameComponents.map { $0.formatted() } ?? personHandle?.value ?? "" }
  open var image: INImage? { value("image") }
  open var contactIdentifier: String? { value("contactIdentifier") }
  open var customIdentifier: String? { value("customIdentifier") }
  open var relationship: INPersonRelationship? { value("relationship") }
  open var isMe: Bool { value("isMe") ?? false }
  open var isContactSuggestion: Bool { value("isContactSuggestion") ?? false }
  open var suggestionType: INPersonSuggestionType { value("suggestionType") ?? .none }
  open var aliases: [INPersonHandle]? { get { value("aliases") } set { set(newValue, "aliases") } }
  open var siriMatches: [INPerson]? { nil }
  open var handle: String? { personHandle?.value }
  open var spokenPhrase: String { displayName }
  open var pronunciationHint: String? { nil }
  open var vocabularyIdentifier: String? { customIdentifier }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?) {
    self.init(); with(["personHandle": personHandle, "nameComponents": nameComponents, "displayName": displayName, "image": image, "contactIdentifier": contactIdentifier, "customIdentifier": customIdentifier])
  }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool) {
    self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier); set(isMe, "isMe")
  }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isMe: Bool, suggestionType: INPersonSuggestionType) {
    self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier, isMe: isMe); set(suggestionType, "suggestionType")
  }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, relationship: INPersonRelationship?) {
    self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier); set(relationship, "relationship")
  }
  public convenience init(personHandle: INPersonHandle, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?, customIdentifier: String?, isContactSuggestion: Bool, suggestionType: INPersonSuggestionType) {
    self.init(personHandle: personHandle, nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: customIdentifier); with(["isContactSuggestion": isContactSuggestion, "suggestionType": suggestionType])
  }
  public convenience init(handle: String, displayName: String?, contactIdentifier: String?) { self.init(handle: handle, nameComponents: nil, displayName: displayName, image: nil, contactIdentifier: contactIdentifier) }
  public convenience init(handle: String, nameComponents: PersonNameComponents, contactIdentifier: String?) { self.init(handle: handle, nameComponents: nameComponents, displayName: nil, image: nil, contactIdentifier: contactIdentifier) }
  public convenience init(handle: String, nameComponents: PersonNameComponents?, displayName: String?, image: INImage?, contactIdentifier: String?) {
    self.init(personHandle: INPersonHandle(value: handle, type: .unknown), nameComponents: nameComponents, displayName: displayName, image: image, contactIdentifier: contactIdentifier, customIdentifier: nil)
  }
}

// MARK: - An app's own objects

open class INObject: _INRecord, INSpeakable, @unchecked Sendable {
  open var identifier: String? { value("identifier") }
  open var displayString: String { value("displayString") ?? "" }
  open var pronunciationHint: String? { value("pronunciationHint") }
  open var subtitleString: String? { get { value("subtitleString") } set { set(newValue, "subtitleString") } }
  open var displayImage: INImage? { get { value("displayImage") } set { set(newValue, "displayImage") } }
  open var alternativeSpeakableMatches: [INSpeakableString]? { get { value("alternativeSpeakableMatches") } set { set(newValue, "alternativeSpeakableMatches") } }
  open var spokenPhrase: String { displayString }
  open var vocabularyIdentifier: String? { identifier }
  public convenience init(identifier: String?, display displayString: String, pronunciationHint: String?, subtitle: String?, image: INImage?) {
    self.init(); with(["identifier": identifier, "displayString": displayString, "pronunciationHint": pronunciationHint, "subtitleString": subtitle, "displayImage": image])
  }
  public convenience init(identifier: String?, display displayString: String) { self.init(identifier: identifier, display: displayString, pronunciationHint: nil, subtitle: nil, image: nil) }
  public convenience init(identifier: String?, display displayString: String, pronunciationHint: String?) { self.init(identifier: identifier, display: displayString, pronunciationHint: pronunciationHint, subtitle: nil, image: nil) }
  public convenience init(identifier: String?, display displayString: String, subtitle: String?, image: INImage?) { self.init(identifier: identifier, display: displayString, pronunciationHint: nil, subtitle: subtitle, image: image) }
}
open class INObjectSection<ObjectType: NSObject>: NSObject, @unchecked Sendable {
  public let title: String?, items: [ObjectType]
  public init(title: String?, items: [ObjectType]) { self.title = title; self.items = items }
}
open class INObjectCollection<ObjectType: NSObject>: NSObject, @unchecked Sendable {
  public let sections: [INObjectSection<ObjectType>]
  open var allItems: [ObjectType] { sections.flatMap(\.items) }
  open var usesIndexedCollation = false
  public init(sections: [INObjectSection<ObjectType>]) { self.sections = sections }
  public convenience init(items: [ObjectType]) { self.init(sections: [INObjectSection(title: nil, items: items)]) }
}
open class INEnumResolutionResult: INIntentResolutionResult, @unchecked Sendable {
  open class func success(with value: Int) -> Self { make(.success, value) }
  open class func confirmationRequired(with value: Int) -> Self { make(.confirmationRequired, value) }
}

// MARK: - Intents

public struct INShortcutAvailabilityOptions: OptionSet, Hashable, Sendable {
  public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let sleepMindfulness = Self(rawValue: 1), sleepJournaling = Self(rawValue: 2), sleepMusic = Self(rawValue: 4), sleepPodcasts = Self(rawValue: 8), sleepReading = Self(rawValue: 16),
    sleepWrapUpYourDay = Self(rawValue: 32), sleepYogaAndStretching = Self(rawValue: 64)
}
/// Its initializer stays required, so that a widget can make the intent that its provider names.
open class INIntent: _INRecord, @unchecked Sendable {
  open var identifier: String? { value("$identifier") }
  /// A widget's settings before anybody changed them. Classes from .intentdefinition files fill in what their file says.
  open class func _simDefaults() -> Self { self.init() }
  open var intentDescription: String? { nil }
  open var suggestedInvocationPhrase: String? { get { value("$phrase") } set { set(newValue, "$phrase") } }
  open var shortcutAvailability: INShortcutAvailabilityOptions { get { value("$availability") ?? [] } set { set(newValue, "$availability") } }
  open var donationMetadata: INIntentDonationMetadata? { get { value("$donation") } set { set(newValue, "$donation") } }
  private var images: [String: INImage] { get { value("$images") ?? [:] } set { set(newValue, "$images") } }
  private static func name<Root, Value>(_ path: KeyPath<Root, Value>) -> String { name(of: path) ?? "\(path)" }
  open func setImage<Value>(_ image: INImage?, forParameterNamed parameterName: KeyPath<INIntent, Value>) { images[Self.name(parameterName)] = image }
  open func image<Value>(forParameterNamed parameterName: KeyPath<INIntent, Value>) -> INImage? { images[Self.name(parameterName)] }
  open func setImage(_ image: INImage?, forParameterNamed parameterName: String) { images[parameterName] = image }
  open func image(forParameterNamed parameterName: String) -> INImage? { images[parameterName] }
  open func keyImage() -> INImage? { images.sorted { $0.key < $1.key }.first?.value }
  final func keep<Root, Value>(_ image: INImage?, _ path: KeyPath<Root, Value>) { images[Self.name(path)] = image }
  final func kept<Root, Value>(_ path: KeyPath<Root, Value>) -> INImage? { images[Self.name(path)] }
}
public protocol INIntentSetImageKeyPath {}
extension INIntent: INIntentSetImageKeyPath {}
extension INIntentSetImageKeyPath where Self: INIntent {
  public func setImage<Value>(_ image: INImage?, forParameterNamed parameterName: KeyPath<Self, Value>) { keep(image, parameterName) }
  public func image<Value>(forParameterNamed parameterName: KeyPath<Self, Value>) -> INImage? { kept(parameterName) }
}
public protocol INIntentHandlerProviding: NSObjectProtocol { func handler(for intent: INIntent) -> Any? }
/// Only an extension's base class: extensions don't run here.
open class INExtension: NSObject, INIntentHandlerProviding, @unchecked Sendable { public override init() {}; open func handler(for intent: INIntent) -> Any? { self } }
open class INParameter: NSObject, @unchecked Sendable {
  public let parameterClass: AnyClass, parameterKeyPath: String
  private let lock = NSLock(); private var places: [String: Int] = [:]
  public init(for aClass: AnyClass, keyPath: String) { parameterClass = aClass; parameterKeyPath = keyPath }
  public convenience init?<Root, Value>(keyPath: KeyPath<Root, Value>) {
    guard let root = Root.self as? AnyClass, let name = _INRecord.name(of: keyPath) else { return nil }
    self.init(for: root, keyPath: name)
  }
  open func index(forSubKeyPath subKeyPath: String) -> Int { lock.withLock { places[subKeyPath] ?? NSNotFound } }
  open func setIndex(_ index: Int, forSubKeyPath subKeyPath: String) { lock.withLock { places[subKeyPath] = index } }
  open func isEqual(to parameter: INParameter) -> Bool { parameterClass == parameter.parameterClass && parameterKeyPath == parameter.parameterKeyPath && lock.withLock { places } == parameter.lock.withLock { parameter.places } }
  open override func isEqual(_ object: Any?) -> Bool { (object as? INParameter).map(isEqual(to:)) ?? false }
  open override var hash: Int { parameterKeyPath.hashValue }
}

// MARK: - What the app donates

/// A folder in the app's Library, with one property list for each kind of thing.
enum Kept {
  static let lock = NSLock()
  static let folder = URL.libraryDirectory.appending(path: "Intents")
  static func read(_ name: String) -> [[String: Any]] { (try? Data(contentsOf: folder.appending(path: name))).flatMap { try? PropertyListSerialization.propertyList(from: $0, format: nil) } as? [[String: Any]] ?? [] }
  static func write(_ list: [[String: Any]], _ name: String) {
    try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    try? PropertyListSerialization.data(fromPropertyList: list, format: .binary, options: 0).write(to: folder.appending(path: name), options: .atomic)
  }
}
open class INInteraction: NSObject, NSCopying, @unchecked Sendable {
  public let intent: INIntent, intentResponse: INIntentResponse?
  open var intentHandlingStatus: INIntentHandlingStatus {
    guard let code = intentResponse?._table["code"] else { return .unspecified }
    let name = "\(code)"
    return switch name { case "ready": .ready; case "inProgress": .inProgress; case "success": .success; case "continueInApp", "handleInApp": .deferredToApplication; case _ where name.hasPrefix("failure"): .failure; default: .unspecified }
  }
  open var direction = INInteractionDirection.unspecified, dateInterval: DateInterval?, identifier = UUID().uuidString, groupIdentifier: String?
  public init(intent: INIntent, response: INIntentResponse?) { self.intent = intent; intentResponse = response }
  open func copy(with zone: NSZone? = nil) -> Any {
    let new = INInteraction(intent: intent.copy() as! INIntent, response: intentResponse?.copy() as? INIntentResponse)
    new.direction = direction; new.dateInterval = dateInterval; new.identifier = identifier; new.groupIdentifier = groupIdentifier; return new
  }
  open func parameterValue(for parameter: INParameter) -> Any? {
    var at: Any? = intent
    for name in parameter.parameterKeyPath.split(separator: ".") {
      at = (at as? _INRecord)?._table[String(name)]
      if let list = at as? [Any], case let place = parameter.index(forSubKeyPath: String(name)), place != NSNotFound { at = list.indices.contains(place) ? list[place] : nil }
    }
    return at
  }
  @preconcurrency open func donate(completion: (@Sendable ((any Error)?) -> Void)? = nil) {
    var entry: [String: Any] = ["identifier": identifier, "direction": direction.rawValue, "date": Date(), "intent": pack(intent) ?? [:]]
    if let groupIdentifier { entry["group"] = groupIdentifier }
    if let intentResponse { entry["response"] = pack(intentResponse) }
    // iOS keeps many, but nothing here reads old ones.
    Kept.lock.withLock { Kept.write(Array((Kept.read("donations.plist").filter { $0["identifier"] as? String != identifier } + [entry]).suffix(200)), "donations.plist") }
    DispatchQueue.global().async { completion?(nil) }
  }
  open func donate() async throws { await withCheckedContinuation { done in donate { _ in done.resume() } } }
  private class func drop(_ completion: (@Sendable ((any Error)?) -> Void)?, _ which: ([String: Any]) -> Bool) {
    Kept.lock.withLock { Kept.write(Kept.read("donations.plist").filter { !which($0) }, "donations.plist") }
    DispatchQueue.global().async { completion?(nil) }
  }
  @preconcurrency open class func deleteAll(completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { _ in true } }
  @preconcurrency open class func delete(with identifiers: [String], completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { ($0["identifier"] as? String).map(identifiers.contains) ?? false } }
  @preconcurrency open class func delete(with groupIdentifier: String, completion: (@Sendable ((any Error)?) -> Void)? = nil) { drop(completion) { $0["group"] as? String == groupIdentifier } }
  open class func deleteAll() async throws { await withCheckedContinuation { done in deleteAll { _ in done.resume() } } }
  open class func delete(with identifiers: [String]) async throws { await withCheckedContinuation { done in delete(with: identifiers) { _ in done.resume() } } }
  open class func delete(with groupIdentifier: String) async throws { await withCheckedContinuation { done in delete(with: groupIdentifier) { _ in done.resume() } } }
}

// MARK: - Shortcuts

public enum INShortcut: @unchecked Sendable {
  case intent(INIntent), userActivity(NSUserActivity)
  public init?(intent: INIntent) { self = .intent(intent) }
  public init(userActivity: NSUserActivity) { self = .userActivity(userActivity) }
  public var intent: INIntent? { if case .intent(let intent) = self { intent } else { nil } }
  public var userActivity: NSUserActivity? { if case .userActivity(let activity) = self { activity } else { nil } }

  var packed: [String: Any]? {
    switch self {
    case .intent(let intent): return pack(intent).map { ["intent": $0] }
    case .userActivity(let activity):
      var entry: [String: Any] = ["type": activity.activityType, "title": activity.title ?? "", "phrase": activity.suggestedInvocationPhrase ?? "", "page": activity.webpageURL?.absoluteString ?? ""]
      if let info = activity.userInfo as? [String: Any], let packed = pack(info) { entry["info"] = packed }
      return entry
    }
  }
  init?(packed: [String: Any]) {
    if let intent = packed["intent"].flatMap(unpack) as? INIntent { self = .intent(intent); return }
    guard let type = packed["type"] as? String else { return nil }
    let activity = NSUserActivity(activityType: type)
    func text(_ key: String) -> String? { (packed[key] as? String).flatMap { $0.isEmpty ? nil : $0 } }
    activity.title = text("title"); activity.suggestedInvocationPhrase = text("phrase"); activity.webpageURL = text("page").flatMap(URL.init(string:)); activity.userInfo = packed["info"].flatMap(unpack) as? [String: Any]
    self = .userActivity(activity)
  }
}
public typealias INShortcutReference = INShortcut
open class INVoiceShortcut: NSObject, @unchecked Sendable {
  public let identifier: UUID, invocationPhrase: String, shortcut: INShortcut
  @_spi(IntentsUI) public init(_ phrase: String, _ shortcut: INShortcut, identifier: UUID = UUID()) { invocationPhrase = phrase; self.shortcut = shortcut; self.identifier = identifier }
  open override func isEqual(_ object: Any?) -> Bool { (object as? INVoiceShortcut).map { $0.identifier == identifier && $0.invocationPhrase == invocationPhrase } ?? false }
  open override var hash: Int { identifier.hashValue }
}
open class INVoiceShortcutCenter: NSObject, @unchecked Sendable {
  open class var shared: INVoiceShortcutCenter { one }
  private static let one = INVoiceShortcutCenter()
  private let lock = NSLock()
  private var suggestions: [INShortcut] = []
  private lazy var all: [INVoiceShortcut] = Kept.lock.withLock { Kept.read("shortcuts.plist") }.compactMap { entry in
    guard let id = (entry["identifier"] as? String).flatMap(UUID.init), let phrase = entry["phrase"] as? String, let shortcut = (entry["shortcut"] as? [String: Any]).flatMap(INShortcut.init(packed:)) else { return nil }
    return INVoiceShortcut(phrase, shortcut, identifier: id)
  }
  @_spi(IntentsUI) public func change(adding new: INVoiceShortcut?, removing old: INVoiceShortcut?) {
    lock.withLock {
      let place = old.flatMap { old in all.firstIndex { $0.identifier == old.identifier } }
      if let place { all.remove(at: place) }
      if let new { all.insert(new, at: place ?? all.count) }
      let list = all.compactMap { one in one.shortcut.packed.map { ["identifier": one.identifier.uuidString, "phrase": one.invocationPhrase, "shortcut": $0] as [String: Any] } }
      Kept.lock.withLock { Kept.write(list, "shortcuts.plist") }
    }
  }
  @preconcurrency open func getAllVoiceShortcuts(completion completionHandler: @escaping @Sendable ([INVoiceShortcut]?, (any Error)?) -> Void) { let all = lock.withLock { self.all }; DispatchQueue.global().async { completionHandler(all, nil) } }
  open func allVoiceShortcuts() async throws -> [INVoiceShortcut] { lock.withLock { all } }
  @preconcurrency open func getVoiceShortcut(with identifier: UUID, completion completionHandler: @escaping @Sendable (INVoiceShortcut?, (any Error)?) -> Void) {
    let one = lock.withLock { all.first { $0.identifier == identifier } }
    DispatchQueue.global().async { completionHandler(one, one == nil ? INIntentError(.voiceShortcutGetFailed) : nil) }
  }
  open func voiceShortcut(with identifier: UUID) async throws -> INVoiceShortcut { guard let one = lock.withLock({ all.first { $0.identifier == identifier } }) else { throw INIntentError(.voiceShortcutGetFailed) }; return one }
  open func setShortcutSuggestions(_ suggestions: [INShortcut]) { lock.withLock { self.suggestions = suggestions } }
}
extension NSUserActivity {
  private final class Phrases: @unchecked Sendable { let lock = NSLock(); let table = NSMapTable<NSUserActivity, NSString>.weakToStrongObjects(), availability = NSMapTable<NSUserActivity, NSNumber>.weakToStrongObjects() }
  private static let phrases = Phrases()
  public var suggestedInvocationPhrase: String? {
    get { Self.phrases.lock.withLock { Self.phrases.table.object(forKey: self) as String? } }
    set { Self.phrases.lock.withLock { if let newValue { Self.phrases.table.setObject(newValue as NSString, forKey: self) } else { Self.phrases.table.removeObject(forKey: self) } } }
  }
  public var shortcutAvailability: INShortcutAvailabilityOptions {
    get { INShortcutAvailabilityOptions(rawValue: Self.phrases.lock.withLock { Self.phrases.availability.object(forKey: self)?.uintValue ?? 0 }) }
    set { Self.phrases.lock.withLock { Self.phrases.availability.setObject(NSNumber(value: newValue.rawValue), forKey: self) } }
  }
  /// Only set when the system starts an app for an intent, which it doesn't do here.
  public var interaction: INInteraction? { nil }
}
open class INRelevanceProvider: _INRecord, @unchecked Sendable {}
open class INRelevantShortcut: NSObject, @unchecked Sendable {
  public let shortcut: INShortcut
  open var relevanceProviders: [INRelevanceProvider] = [], watchTemplate: INDefaultCardTemplate?, widgetKind: String?, shortcutRole = INRelevantShortcutRole.action
  public init(shortcut: INShortcut) { self.shortcut = shortcut }
}
/// Takes what the app hands over. No watch face, and no stack of widgets, shows it.
open class INRelevantShortcutStore: NSObject, @unchecked Sendable {
  open class var `default`: INRelevantShortcutStore { one }
  private static let one = INRelevantShortcutStore()
  @preconcurrency open func setRelevantShortcuts(_ shortcuts: [INRelevantShortcut], completionHandler: (@Sendable ((any Error)?) -> Void)? = nil) { DispatchQueue.global().async { completionHandler?(nil) } }
  open func setRelevantShortcuts(_ shortcuts: [INRelevantShortcut]) async throws {}
}
open class INUpcomingMediaManager: NSObject, @unchecked Sendable {
  open class var shared: INUpcomingMediaManager { one }
  private static let one = INUpcomingMediaManager()
  open func setSuggestedMediaIntents(_ intents: NSOrderedSet) {}
  open func setPredictionMode(_ mode: INUpcomingMediaPredictionMode, for type: INMediaItemType) {}
}
open class INVocabulary: NSObject, @unchecked Sendable {
  open class func shared() -> INVocabulary { one }
  private static let one = INVocabulary()
  open func setVocabularyStrings(_ vocabulary: NSOrderedSet, of type: INVocabularyStringType) {}
  open func setVocabulary(_ vocabulary: NSOrderedSet, of type: INVocabularyStringType) {}
  open func removeAllVocabularyStrings() {}
}
open class INUserContext: _INRecord, @unchecked Sendable { open func becomeCurrent() {} }
open class INMediaUserContext: INUserContext, @unchecked Sendable {
  public enum SubscriptionStatus: Int, Hashable, Sendable { case unknown, notSubscribed, subscribed }
  open var numberOfLibraryItems: Int? { get { value("numberOfLibraryItems") } set { set(newValue, "numberOfLibraryItems") } }
  open var subscriptionStatus: SubscriptionStatus { get { value("subscriptionStatus") ?? .unknown } set { set(newValue, "subscriptionStatus") } }
}

// MARK: - Cars, rides, money and places

open class INCar: _INRecord, @unchecked Sendable {
  public struct ChargingConnectorType: RawRepresentable, Hashable, Sendable {
    public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let j1772 = Self(rawValue: "J1772"), ccs1 = Self(rawValue: "CCS1"), ccs2 = Self(rawValue: "CCS2"), chaDeMo = Self(rawValue: "CHAdeMO"), gbtAC = Self(rawValue: "GBT_AC"), gbtDC = Self(rawValue: "GBT_DC"), tesla = Self(rawValue: "TESLA"),
      mennekes = Self(rawValue: "MENNEKES"), nacsAC = Self(rawValue: "NACS_AC"), nacsDC = Self(rawValue: "NACS_DC")
  }
  open class HeadUnit: _INRecord, @unchecked Sendable {
    open var bluetoothIdentifier: String? { value("bluetoothIdentifier") }
    open var iAP2Identifier: String? { value("iAP2Identifier") }
    public convenience init(bluetoothIdentifier: String?, iAP2Identifier: String?) { self.init(); with(["bluetoothIdentifier": bluetoothIdentifier, "iAP2Identifier": iAP2Identifier]) }
  }
  open var carIdentifier: String { value("carIdentifier") ?? "" }
  open var displayName: String? { value("displayName") }
  open var year: String? { value("year") }
  open var make: String? { value("make") }
  open var model: String? { value("model") }
  /// Not saved with the rest.
  open private(set) var color: CGColor?
  open var headUnit: HeadUnit? { value("headUnit") }
  open var supportedChargingConnectors: [ChargingConnectorType] { value("supportedChargingConnectors") ?? [] }
  private var powers: [String: Double] { get { value("powers") ?? [:] } set { set(newValue, "powers") } }
  public convenience init(carIdentifier: String, displayName: String?, year: String?, make: String?, model: String?, color: CGColor?, headUnit: HeadUnit?, supportedChargingConnectors: [ChargingConnectorType]) {
    self.init(); self.color = color
    with(["carIdentifier": carIdentifier, "displayName": displayName, "year": year, "make": make, "model": model, "headUnit": headUnit, "supportedChargingConnectors": supportedChargingConnectors])
  }
  open func setMaximumPower(_ power: Measurement<UnitPower>, for chargingConnectorType: ChargingConnectorType) { powers[chargingConnectorType.rawValue] = power.converted(to: .watts).value }
  open func maximumPower(for chargingConnectorType: ChargingConnectorType) -> Measurement<UnitPower>? { powers[chargingConnectorType.rawValue].map { Measurement(value: $0, unit: .watts) } }
  open override func copy(with zone: NSZone? = nil) -> Any { let new = super.copy(with: zone) as! INCar; new.color = color; return new }
}
public protocol INGetCarPowerLevelStatusIntentResponseObserver: NSObjectProtocol { func didUpdate(getCarPowerLevelStatus response: INGetCarPowerLevelStatusIntentResponse) }
public protocol INGetRideStatusIntentResponseObserver: NSObjectProtocol { func didUpdate(getRideStatus response: INGetRideStatusIntentResponse) }
extension INGetRideStatusIntentHandling {
  public func startSendingUpdates(for intent: INGetRideStatusIntent, to observer: any INGetRideStatusIntentResponseObserver) {}
  public func stopSendingUpdates(for intent: INGetRideStatusIntent) {}
}
extension INGetCarPowerLevelStatusIntentHandling {
  public func startSendingUpdates(for intent: INGetCarPowerLevelStatusIntent, to observer: any INGetCarPowerLevelStatusIntentResponseObserver) {}
  public func stopSendingUpdates(for intent: INGetCarPowerLevelStatusIntent) {}
}
extension INRideCompletionStatus {
  public class func completed() -> Self { Self.init().with(["isCompleted": true]) }
  public class func completed(settled settledPaymentAmount: INCurrencyAmount) -> Self { Self.init().with(["isCompleted": true, "paymentAmount": settledPaymentAmount]) }
  public class func completed(outstanding outstandingPaymentAmount: INCurrencyAmount) -> Self { Self.init().with(["isCompleted": true, "isOutstanding": true, "paymentAmount": outstandingPaymentAmount]) }
  public class func completed(feedbackType: INRideFeedbackTypeOptions) -> Self { Self.init().with(["isCompleted": true, "feedbackType": feedbackType]) }
  public class func canceledByService() -> Self { Self.init().with(["isCanceled": true]) }
  public class func canceledByUser() -> Self { Self.init().with(["isCanceled": true]) }
  public class func canceledMissedPickup() -> Self { Self.init().with(["isCanceled": true, "isMissedPickup": true]) }
}
extension INPriceRange {
  public convenience init(price: NSDecimalNumber, currencyCode: String) { self.init(); with(["minimumPrice": price, "maximumPrice": price, "currencyCode": currencyCode]) }
  public convenience init(firstPrice: NSDecimalNumber, secondPrice: NSDecimalNumber, currencyCode: String) {
    let isUp = firstPrice.compare(secondPrice) != .orderedDescending
    self.init(); with(["minimumPrice": isUp ? firstPrice : secondPrice, "maximumPrice": isUp ? secondPrice : firstPrice, "currencyCode": currencyCode])
  }
  public convenience init(rangeBetweenPrice firstPrice: NSDecimalNumber, andPrice secondPrice: NSDecimalNumber, currencyCode: String) { self.init(firstPrice: firstPrice, secondPrice: secondPrice, currencyCode: currencyCode) }
}
extension INPaymentMethod { public class func applePay() -> Self { Self.init().with(["type": INPaymentMethodType.applePay, "name": "Apple Pay"]) } }
public enum INMediaDestination: Hashable, Sendable { case library, playlist(String) }
extension INMediaDestinationReference {
  public class func library() -> Self { Self.init().with(["mediaDestinationType": INMediaDestinationType.library]) }
  public class func playlistDestination(withName playlistName: String) -> Self { Self.init().with(["mediaDestinationType": INMediaDestinationType.playlist, "playlistName": playlistName]) }
}
public struct INWorkoutNameIdentifier: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let run = Self("run"), sit = Self("sit"), steps = Self("steps"), stand = Self("stand"), move = Self("move"), walk = Self("walk"), yoga = Self("yoga"), dance = Self("dance"), crosstraining = Self("crosstraining"), elliptical = Self("elliptical"),
    rower = Self("rower"), cycle = Self("cycle"), stairs = Self("stairs"), other = Self("other"), indoorrun = Self("indoorrun"), indoorcycle = Self("indoorcycle"), indoorwalk = Self("indoorwalk"), exercise = Self("exercise"), hike = Self("hike"),
    highIntensityIntervalTraining = Self("highIntensityIntervalTraining"), swim = Self("swim")
}
extension INSendMessageAttachment { public class func attachment(withAudioMessageFile audioMessageFile: INFile) -> Self { Self.init().with(["audioMessageFile": audioMessageFile]) } }

// MARK: - Errors and names

public let INIntentErrorDomain = "IntentsErrorDomain"
public let INSendMessageIntentIdentifier = "INSendMessageIntent", INSearchForMessagesIntentIdentifier = "INSearchForMessagesIntent", INSetMessageAttributeIntentIdentifier = "INSetMessageAttributeIntent",
  INStartCallIntentIdentifier = "INStartCallIntent", INStartAudioCallIntentIdentifier = "INStartAudioCallIntent", INStartVideoCallIntentIdentifier = "INStartVideoCallIntent", INSearchCallHistoryIntentIdentifier = "INSearchCallHistoryIntent",
  INAnswerCallIntentIdentifier = "INAnswerCallIntent", INHangUpCallIntentIdentifier = "INHangUpCallIntent", INSendPaymentIntentIdentifier = "INSendPaymentIntent", INRequestPaymentIntentIdentifier = "INRequestPaymentIntent",
  INSearchForPhotosIntentIdentifier = "INSearchForPhotosIntent", INStartPhotoPlaybackIntentIdentifier = "INStartPhotoPlaybackIntent", INStartWorkoutIntentIdentifier = "INStartWorkoutIntent", INPauseWorkoutIntentIdentifier = "INPauseWorkoutIntent",
  INResumeWorkoutIntentIdentifier = "INResumeWorkoutIntent", INCancelWorkoutIntentIdentifier = "INCancelWorkoutIntent", INEndWorkoutIntentIdentifier = "INEndWorkoutIntent", INListRideOptionsIntentIdentifier = "INListRideOptionsIntent",
  INRequestRideIntentIdentifier = "INRequestRideIntent", INGetRideStatusIntentIdentifier = "INGetRideStatusIntent", INSetAudioSourceInCarIntentIdentifier = "INSetAudioSourceInCarIntent", INSetClimateSettingsInCarIntentIdentifier = "INSetClimateSettingsInCarIntent",
  INSetDefrosterSettingsInCarIntentIdentifier = "INSetDefrosterSettingsInCarIntent", INSetSeatSettingsInCarIntentIdentifier = "INSetSeatSettingsInCarIntent", INSaveProfileInCarIntentIdentifier = "INSaveProfileInCarIntent",
  INSetProfileInCarIntentIdentifier = "INSetProfileInCarIntent", INSetRadioStationIntentIdentifier = "INSetRadioStationIntent"

public struct _INBox<Value>: @unchecked Sendable { public let value: Value; public init(_ value: Value) { self.value = value } }
