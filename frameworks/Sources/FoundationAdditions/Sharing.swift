import Foundation
import UniformTypeIdentifiers

public let NSUserActivityTypeBrowsingWeb = "NSUserActivityTypeBrowsingWeb"
public typealias NSUserActivityPersistentIdentifier = String

#if SIM_OBJC_RUNTIME  // The class is Objective-C's, in compiler/overlay/Foundation/UserActivity.h.
extension NSUserActivity: @unchecked Sendable {}
#else
/// What the user is doing, for handing to another part of the system. Nothing here receives it: it is a place to keep the values.
open class NSUserActivity: NSObject, @unchecked Sendable {
  public let activityType: String
  open var title: String?
  open var userInfo: [AnyHashable: Any]?
  open var requiredUserInfoKeys: Set<String>?
  open var needsSave = false
  open var webpageURL: URL? {
    didSet { precondition(webpageURL == nil || ["http", "https"].contains(webpageURL?.scheme?.lowercased()), "webpageURL has to be an http or https address") }
  }
  open var referrerURL: URL?
  open var expirationDate: Date?
  open var keywords: Set<String> = []
  open var supportsContinuationStreams = false
  open weak var delegate: (any NSUserActivityDelegate)?
  open var targetContentIdentifier: String?
  open var isEligibleForHandoff = true
  open var isEligibleForSearch = false
  open var isEligibleForPublicIndexing = false
  open var isEligibleForPrediction = false
  open var persistentIdentifier: NSUserActivityPersistentIdentifier?
  /// For AppIntents: which of the app's entities this is about.
  public var _entity: Any?
  private static let state = State()
  private final class State: @unchecked Sendable { let lock = NSLock(); weak var current: NSUserActivity? }

  public init(activityType: String) { self.activityType = activityType; super.init() }
  public override convenience init() { self.init(activityType: (Bundle.main.object(forInfoDictionaryKey: "NSUserActivityTypes") as? [String])?.first ?? "") }
  open func addUserInfoEntries(from other: [AnyHashable: Any]) { userInfo = (userInfo ?? [:]).merging(other) { $1 } }
  open func becomeCurrent() {
    if needsSave { delegate?.userActivityWillSave(self); needsSave = false }
    Self.state.lock.withLock { Self.state.current = self }
  }
  open func resignCurrent() { Self.state.lock.withLock { if Self.state.current === self { Self.state.current = nil } } }
  open func invalidate() { resignCurrent() }
  open class func deleteAllSavedUserActivities(completionHandler: @escaping @Sendable () -> Void) { completionHandler() }
  open class func deleteSavedUserActivities(withPersistentIdentifiers: [NSUserActivityPersistentIdentifier], completionHandler: @escaping @Sendable () -> Void) { completionHandler() }
}
public protocol NSUserActivityDelegate: NSObjectProtocol {
  func userActivityWillSave(_ userActivity: NSUserActivity)
  func userActivityWasContinued(_ userActivity: NSUserActivity)
}
#endif
extension NSUserActivity {
  /// Keeps the value's own keys in `userInfo`, so it has to be a structure or a class.
  public func setTypedPayload<Payload: Encodable>(_ payload: Payload) throws {
    guard let values = try JSONSerialization.jsonObject(with: JSONEncoder().encode(payload)) as? [String: Any] else {
      throw EncodingError.invalidValue(payload, .init(codingPath: [], debugDescription: "A user activity's payload needs keys."))
    }
    addUserInfoEntries(from: values)
  }
  public func typedPayload<Payload: Decodable>(_ type: Payload.Type) throws -> Payload {
    let values = (userInfo ?? [:]).reduce(into: [String: Any]()) { all, one in if let key = one.key as? String { all[key] = one.value } }
    guard JSONSerialization.isValidJSONObject(values) else { throw DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "The user activity has values that are not a payload.")) }
    return try JSONDecoder().decode(type, from: JSONSerialization.data(withJSONObject: values))
  }
}
extension NSUserActivityDelegate {
  public func userActivityWillSave(_ userActivity: NSUserActivity) {}
  public func userActivityWasContinued(_ userActivity: NSUserActivity) {}
}

// MARK: Item providers
public enum NSItemProviderRepresentationVisibility: Int, Sendable { case all, team, group, ownProcess }
public struct NSItemProviderFileOptions: OptionSet, Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let openInPlace = Self(rawValue: 1)
}
public protocol NSItemProviderWriting {
  static var writableTypeIdentifiersForItemProvider: [String] { get }
  func loadData(withTypeIdentifier typeIdentifier: String, forItemProviderCompletionHandler completionHandler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress?
}
extension NSItemProviderWriting {
  /// Of this one object, where it differs from its class
  public var writableTypeIdentifiersForItemProvider: [String]? { nil }
}
extension ObjectIdentifier {
  /// Only objects are items on Apple's systems. Strings and addresses are here too.
  @_disfavoredOverload public init(_ item: any NSItemProviderWriting) { self.init(item as AnyObject) }
}
#if !SIM_OBJC_RUNTIME
extension NSUserActivity: NSItemProviderReading, NSItemProviderWriting {
  public static var readableTypeIdentifiersForItemProvider: [String] { writableTypeIdentifiersForItemProvider }
  public static var writableTypeIdentifiersForItemProvider: [String] { ["com.apple.foundation.useractivity"] }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self {
    guard let all = try PropertyListSerialization.propertyList(from: data, format: nil) as? [String: Any], let type = all["type"] as? String,
      case let new = NSUserActivity(activityType: type), let result = new as? Self else { throw NSItemProvider.problem(.unexpectedValueClassError) }
    new.title = all["title"] as? String; new.userInfo = all["info"] as? [String: Any]; new.webpageURL = (all["page"] as? String).flatMap { URL(string: $0) }
    new.targetContentIdentifier = all["target"] as? String
    return result
  }
  public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? {
    var all: [String: Any] = ["type": activityType]
    all["title"] = title; all["page"] = webpageURL?.absoluteString; all["target"] = targetContentIdentifier
    if let info = userInfo as? [String: Any], !info.isEmpty { all["info"] = info }
    do { handler(try PropertyListSerialization.data(fromPropertyList: all, format: .binary, options: 0), nil) } catch { handler(nil, error) }
    return nil
  }
}
#endif
public protocol NSItemProviderReading {
  static var readableTypeIdentifiersForItemProvider: [String] { get }
  static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> Self
}
extension String: NSItemProviderReading, NSItemProviderWriting {
  public static var readableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text", "public.plain-text", "public.text"] }
  public static var writableTypeIdentifiersForItemProvider: [String] { ["public.utf8-plain-text"] }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> String {
    guard let text = String(data: data, encoding: .utf8) ?? String(data: data, encoding: .utf16) else { throw NSItemProvider.problem(.unexpectedValueClassError) }
    return text
  }
  public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? { handler(Data(utf8), nil); return nil }
}
extension URL: NSItemProviderReading, NSItemProviderWriting {
  public static var readableTypeIdentifiersForItemProvider: [String] { ["public.url", "public.file-url"] }
  public static var writableTypeIdentifiersForItemProvider: [String] { ["public.url"] }
  public static func object(withItemProviderData data: Data, typeIdentifier: String) throws -> URL {
    guard let url = URL(dataRepresentation: data, relativeTo: nil) else { throw NSItemProvider.problem(.unexpectedValueClassError) }
    return url
  }
  public func loadData(withTypeIdentifier type: String, forItemProviderCompletionHandler handler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress? { handler(dataRepresentation, nil); return nil }
}

/// Carries one item in several forms, each made when somebody asks for it.
open class NSItemProvider: NSObject, NSCopying, @unchecked Sendable {
  public static let errorDomain = "NSItemProviderErrorDomain"
  public enum ErrorCode: Int, Sendable { case unknownError = -1, itemUnavailableError = -1000, unexpectedValueClassError = -1100, unavailableCoercionError = -1200 }
  static func problem(_ code: ErrorCode) -> NSError { NSError(domain: errorDomain, code: code.rawValue) }
  public typealias CompletionHandler = @Sendable (_ item: Any?, _ error: Error?) -> Void
  public typealias LoadHandler = @Sendable (_ completion: CompletionHandler?, _ expectedClass: AnyClass?, _ options: [AnyHashable: Any]?) -> Void

  private struct Form {
    let type: String
    /// Gives either Data or a value such as a URL.
    let load: @Sendable (@escaping @Sendable (Any?, Error?) -> Void) -> Progress?
  }
  private var forms: [Form] = []
  private let lock = NSLock()
  open var suggestedName: String?
  /// Something small that only the app that started the drag can read before the drop
  open var teamData: Data?

  public override init() { super.init() }
  public convenience init(item: Any?, typeIdentifier: String?) {
    self.init()
    nonisolated(unsafe) let item = item
    if let typeIdentifier { add(typeIdentifier) { $0(item, item == nil ? Self.problem(.itemUnavailableError) : nil); return nil } }
  }
  public convenience init(object: any NSItemProviderWriting) { self.init(); registerObject(object, visibility: .all) }
  public convenience init?(contentsOf url: URL!) {
    guard let url else { return nil }
    self.init()
    if url.isFileURL {
      let type = UTType(filenameExtension: url.pathExtension)?.identifier ?? "public.data"
      suggestedName = url.deletingPathExtension().lastPathComponent
      add(type) { $0(url, nil); return nil }
      add("public.file-url") { $0(url, nil); return nil }
    } else { add("public.url") { $0(url, nil); return nil } }
  }
  open func copy(with zone: NSZone? = nil) -> Any { let copy = NSItemProvider(); copy.forms = lock.withLock { forms }; copy.suggestedName = suggestedName; copy.teamData = teamData; return copy }

  private func add(_ type: String, _ load: @escaping @Sendable (@escaping @Sendable (Any?, Error?) -> Void) -> Progress?) {
    lock.withLock { forms.removeAll { $0.type == type }; forms.append(Form(type: type, load: load)) }
  }
  private static func conforms(_ type: String, _ wanted: String) -> Bool {
    if type == wanted { return true }
    guard let type = UTType(type), let wanted = UTType(wanted) else { return false }
    return type.conforms(to: wanted)
  }
  private func form(_ wanted: String) -> Form? { lock.withLock { forms.first { $0.type == wanted } ?? forms.first { Self.conforms($0.type, wanted) } } }

  // MARK: Registering
  open func registerDataRepresentation(forTypeIdentifier type: String, visibility: NSItemProviderRepresentationVisibility,
                                       loadHandler: @escaping @Sendable (@escaping @Sendable (Data?, Error?) -> Void) -> Progress?) {
    add(type) { done in loadHandler { done($0, $1) } }
  }
  open func registerFileRepresentation(forTypeIdentifier type: String, fileOptions: NSItemProviderFileOptions = [], visibility: NSItemProviderRepresentationVisibility,
                                       loadHandler: @escaping @Sendable (@escaping @Sendable (URL?, Bool, Error?) -> Void) -> Progress?) {
    add(type) { done in loadHandler { url, _, error in done(url, error) } }
  }
  open func registerObject(_ object: any NSItemProviderWriting, visibility: NSItemProviderRepresentationVisibility) {
    nonisolated(unsafe) let object = object
    for type in Swift.type(of: object).writableTypeIdentifiersForItemProvider {
      add(type) { done in object.loadData(withTypeIdentifier: type) { done($0, $1) } }
    }
  }
  open func registerObject<T: NSItemProviderWriting>(ofClass type: T.Type, visibility: NSItemProviderRepresentationVisibility,
                                                     loadHandler: @escaping @Sendable (@escaping @Sendable (T?, Error?) -> Void) -> Progress?) {
    for identifier in T.writableTypeIdentifiersForItemProvider {
      add(identifier) { done in loadHandler { object, error in
        guard let object else { return done(nil, error) }
        _ = object.loadData(withTypeIdentifier: identifier) { done($0, $1) }
      } }
    }
  }
  open func registerItem(forTypeIdentifier type: String, loadHandler: @escaping LoadHandler) {
    add(type) { done in loadHandler({ done($0, $1) }, nil, nil); return nil }
  }

  // MARK: Asking
  open var registeredTypeIdentifiers: [String] { lock.withLock { forms.map(\.type) } }
  open func registeredTypeIdentifiers(fileOptions: NSItemProviderFileOptions) -> [String] { registeredTypeIdentifiers }
  open func hasItemConformingToTypeIdentifier(_ type: String) -> Bool { form(type) != nil }
  open func hasRepresentationConforming(toTypeIdentifier type: String, fileOptions: NSItemProviderFileOptions = []) -> Bool { form(type) != nil }
  open func canLoadObject(ofClass type: any NSItemProviderReading.Type) -> Bool { type.readableTypeIdentifiersForItemProvider.contains { form($0) != nil } }

  // MARK: Loading. Handlers are called on a background queue, as Apple documents.
  private static func data(_ value: Any?) -> Data? {
    switch value {
    case let data as Data: data
    case let url as URL: url.isFileURL ? try? Data(contentsOf: url) : url.dataRepresentation
    case let text as String: Data(text.utf8)
    case .some(let value): try? PropertyListSerialization.data(fromPropertyList: value, format: .binary, options: 0)
    case nil: nil
    }
  }
  private struct Result: @unchecked Sendable { let value: Any?, error: Error? }
  private func load(_ type: String, _ done: @escaping @Sendable (Result) -> Void) -> Progress {
    let whole = Progress(totalUnitCount: 1)
    let form = form(type)
    DispatchQueue.global().async {
      guard let form else { return done(Result(value: nil, error: Self.problem(.itemUnavailableError))) }
      _ = form.load { value, error in
        whole.completedUnitCount = 1
        done(Result(value: value, error: value == nil ? error ?? Self.problem(.unknownError) : nil))
      }
    }
    return whole
  }
  @discardableResult
  open func loadDataRepresentation(forTypeIdentifier type: String, completionHandler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress {
    load(type) { completionHandler(Self.data($0.value), $0.error) }
  }
  @discardableResult
  open func loadFileRepresentation(forTypeIdentifier type: String, completionHandler: @escaping @Sendable (URL?, Error?) -> Void) -> Progress {
    let name = suggestedName
    return load(type) { result in
      guard let data = Self.data(result.value) else { return completionHandler(nil, result.error ?? Self.problem(.itemUnavailableError)) }
      // The copy is only there while the handler runs.
      let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
      defer { try? FileManager.default.removeItem(at: folder) }
      do {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let original = (result.value as? URL).flatMap { $0.isFileURL ? $0.lastPathComponent : nil }
        let ending = UTType(type)?.preferredFilenameExtension.map { "." + $0 } ?? ""
        let file = folder.appendingPathComponent(original ?? (name ?? type) + ending)
        try data.write(to: file)
        completionHandler(file, nil)
      } catch { completionHandler(nil, error) }
    }
  }
  /// Files are always copied here, so the second value is false.
  @discardableResult
  open func loadInPlaceFileRepresentation(forTypeIdentifier type: String, completionHandler: @escaping @Sendable (URL?, Bool, Error?) -> Void) -> Progress {
    loadFileRepresentation(forTypeIdentifier: type) { completionHandler($0, false, $1) }
  }
  @discardableResult
  open func loadObject<T: NSItemProviderReading>(ofClass type: T.Type, completionHandler: @escaping @Sendable (T?, Error?) -> Void) -> Progress {
    guard let wanted = T.readableTypeIdentifiersForItemProvider.first(where: { form($0) != nil }) else {
      return load("") { completionHandler(nil, $0.error) }
    }
    return load(wanted) { result in
      if let object = result.value as? T { return completionHandler(object, nil) }
      guard let data = Self.data(result.value) else { return completionHandler(nil, result.error ?? Self.problem(.unexpectedValueClassError)) }
      do { completionHandler(try T.object(withItemProviderData: data, typeIdentifier: wanted), nil) } catch { completionHandler(nil, error) }
    }
  }
  open func loadItem(forTypeIdentifier type: String, options: [AnyHashable: Any]? = nil, completionHandler: CompletionHandler? = nil) {
    _ = load(type) { result in
      // A link that came as data is given as a URL.
      if let data = result.value as? Data, type == "public.url" || type == "public.file-url", let url = URL(dataRepresentation: data, relativeTo: nil) { completionHandler?(url, nil) }
      else { completionHandler?(result.value, result.error) }
    }
  }
  /// For apps that pass the item on with Apple's type.
  @_disfavoredOverload
  public func loadItem(forTypeIdentifier type: String, options: [AnyHashable: Any]? = nil, completionHandler: @escaping @Sendable ((any NSSecureCoding)?, Error?) -> Void) {
    loadItem(forTypeIdentifier: type, options: options) { item, error in
      let coded = Self.coded(item)
      completionHandler(coded, error ?? (item != nil && coded == nil ? Self.problem(.unexpectedValueClassError) : nil))
    }
  }
  open func loadItem(forTypeIdentifier type: String, options: [AnyHashable: Any]? = nil) async throws -> any NSSecureCoding {
    let result: Result = await withCheckedContinuation { continuation in loadItem(forTypeIdentifier: type, options: options) { (item: Any?, error) in continuation.resume(returning: Result(value: item, error: error)) } }
    if let error = result.error { throw error }
    guard let coded = Self.coded(result.value) else { throw Self.problem(.unexpectedValueClassError) }
    return coded
  }
  private static func coded(_ value: Any?) -> (any NSSecureCoding)? {
    let value: Any = switch value { case let text as String: NSString(string: text); case let url as URL: url as NSURL; case let data as Data: data as NSData; case let other: other as Any }
    return value as? any NSSecureCoding
  }
}
extension NSItemProvider {
  // On Apple's systems these come with UniformTypeIdentifiers.
  public var registeredContentTypes: [UTType] { registeredTypeIdentifiers.compactMap { UTType($0) } }
  public func registeredContentTypes(conformingTo type: UTType) -> [UTType] { registeredContentTypes.filter { $0.conforms(to: type) } }
  public convenience init(contentsOf url: URL, contentType: UTType?, openInPlace: Bool = false, coordinated: Bool = false, visibility: NSItemProviderRepresentationVisibility = .all) {
    self.init(item: url as NSURL as URL, typeIdentifier: (contentType ?? UTType(filenameExtension: url.pathExtension) ?? .data).identifier)
    suggestedName = url.deletingPathExtension().lastPathComponent
  }
  public func registerDataRepresentation(for type: UTType, visibility: NSItemProviderRepresentationVisibility = .all,
                                         loadHandler: @escaping @Sendable (@escaping @Sendable (Data?, Error?) -> Void) -> Progress?) {
    registerDataRepresentation(forTypeIdentifier: type.identifier, visibility: visibility, loadHandler: loadHandler)
  }
  @discardableResult
  public func loadDataRepresentation(for type: UTType, completionHandler: @escaping @Sendable (Data?, Error?) -> Void) -> Progress {
    loadDataRepresentation(forTypeIdentifier: type.identifier, completionHandler: completionHandler)
  }
  @discardableResult
  public func loadFileRepresentation(for type: UTType, openInPlace: Bool = false, completionHandler: @escaping @Sendable (URL?, Bool, Error?) -> Void) -> Progress {
    loadFileRepresentation(forTypeIdentifier: type.identifier) { completionHandler($0, false, $1) }
  }
}

// MARK: App extensions
open class NSExtensionItem: NSObject, @unchecked Sendable {
  open var attributedTitle: NSAttributedString?
  open var attributedContentText: NSAttributedString?
  open var attachments: [NSItemProvider]?
  open var userInfo: [AnyHashable: Any]?
}
/// What an extension is given. A host creates it with the items and hears back through the two closures.
open class NSExtensionContext: NSObject, @unchecked Sendable {
  open var inputItems: [Any]
  private let completed: @Sendable ([Any]?) -> Void, cancelled: @Sendable (Error) -> Void
  public override convenience init() { self.init(simulatorItems: []) }
  public init(simulatorItems items: [Any], completed: @escaping @Sendable ([Any]?) -> Void = { _ in }, cancelled: @escaping @Sendable (Error) -> Void = { _ in }) {
    inputItems = items; self.completed = completed; self.cancelled = cancelled
  }
  open func completeRequest(returningItems items: [Any]?, completionHandler: (@Sendable (Bool) -> Void)? = nil) { completed(items); completionHandler?(false) }
  open func cancelRequest(withError error: Error) { cancelled(error) }
  open func open(_ url: URL, completionHandler: (@Sendable (Bool) -> Void)? = nil) { completionHandler?(false) }
}

extension NSNotification.Name {
  /// About the app that shows the extension. Never sent here, where a view of the app hosts it.
  public static let NSExtensionHostDidBecomeActive = Self("NSExtensionHostDidBecomeActiveNotification"), NSExtensionHostWillResignActive = Self("NSExtensionHostWillResignActiveNotification")
  public static let NSExtensionHostDidEnterBackground = Self("NSExtensionHostDidEnterBackgroundNotification"), NSExtensionHostWillEnterForeground = Self("NSExtensionHostWillEnterForegroundNotification")
}
public protocol NSExtensionRequestHandling: NSObjectProtocol { func beginRequest(with context: NSExtensionContext) }
/// What the page's JavaScript found, and what it is given at the end.
public let NSExtensionJavaScriptPreprocessingResultsKey = "NSExtensionJavaScriptPreprocessingResultsKey"
public let NSExtensionJavaScriptFinalizeArgumentKey = "NSExtensionJavaScriptFinalizeArgumentKey"
public let NSExtensionItemsAndErrorsKey = "NSExtensionItemsAndErrorsKey"
