@_exported import Foundation
@_exported import FoundationAdditions
import UniformTypeIdentifiers

// There is no Siri and no Shortcuts app here. An app or a test runs an intent with perform(), and a program outside the app by its name
// or phrase (Runner.swift).

// MARK: Intents
public protocol AppIntent: Sendable {
  associatedtype PerformResult: IntentResult
  associatedtype SummaryContent: ParameterSummary = EmptyParameterSummary
  static var title: LocalizedStringResource { get }
  static var description: IntentDescription? { get }
  static var openAppWhenRun: Bool { get }
  static var supportedModes: IntentModes { get }
  static var isDiscoverable: Bool { get }
  static var authenticationPolicy: IntentAuthenticationPolicy { get }
  static var parameterSummary: SummaryContent { get }
  static var persistentIdentifier: String { get }
  init()
  func perform() async throws -> PerformResult
}
extension AppIntent {
  public static var description: IntentDescription? { nil }
  public static var openAppWhenRun: Bool { false }
  public static var supportedModes: IntentModes { openAppWhenRun ? .foreground : .background }
  public static var isDiscoverable: Bool { true }
  public static var authenticationPolicy: IntentAuthenticationPolicy { .alwaysAllowed }
  public static var persistentIdentifier: String { String(describing: Self.self) }
  public typealias Parameter = IntentParameter
  public typealias Dependency = AppDependency
  public typealias Summary = IntentParameterSummary<Self>
  public typealias When = ParameterSummaryWhenCondition<Self>
  public typealias Switch = ParameterSummarySwitchCondition<Self>
  public typealias Case<Value> = ParameterSummaryCaseCondition<Self, Value>
  public typealias DefaultCase = ParameterSummaryDefaultCaseCondition<Self>
  public func callAsFunction(donate: Bool = false) async throws -> PerformResult { try await perform() }
  @discardableResult public func donate() async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }
  @discardableResult public func donate(result: PerformResult) async throws -> IntentDonationIdentifier { IntentDonationIdentifier() }
  /// The person agrees, always.
  public func requestConfirmation() async throws {}
  public func requestConfirmation(dialog: IntentDialog) async throws {}
}
extension AppIntent where SummaryContent == EmptyParameterSummary { public static var parameterSummary: EmptyParameterSummary { EmptyParameterSummary() } }
public struct IntentDonationIdentifier: Hashable, Codable, Sendable { let id = UUID(); init() {}; enum CodingKeys: CodingKey {} }
public enum IntentAuthenticationPolicy: Sendable { case alwaysAllowed, requiresAuthentication, requiresLocalDeviceAuthentication }

public protocol SystemIntent: AppIntent {}
public protocol WidgetConfigurationIntent: SystemIntent {}
extension WidgetConfigurationIntent { public func perform() async throws -> some IntentResult { .result() } }
public protocol ControlConfigurationIntent: SystemIntent {}
extension ControlConfigurationIntent { public func perform() async throws -> some IntentResult { .result() } }
public protocol LiveActivityIntent: SystemIntent {}
public protocol AudioPlaybackIntent: SystemIntent {}
public protocol AudioRecordingIntent: SystemIntent {}
public protocol CameraCaptureIntent: SystemIntent {}
/// The app is always in front here, so going on there needs no question.
public protocol ForegroundContinuableIntent: SystemIntent {}
extension ForegroundContinuableIntent {
  @discardableResult public func requestToContinueInForeground<ResultValue: Sendable>(_ dialog: IntentDialog? = nil, continuation: @MainActor @escaping () async throws -> ResultValue) async throws -> ResultValue { try await continuation() }
  public func requestToContinueInForeground(_ dialog: IntentDialog? = nil) async throws {}
  public func needsToContinueInForegroundError(_ dialog: IntentDialog? = nil, continuation: (@MainActor @Sendable () async throws -> Void)? = nil) -> AppIntentError { AppIntentError(name: "needsToContinueInForeground", dialog: dialog, next: continuation) }
}
extension AppIntent {
  /// Where the intent runs: here always in an app that is in front.
  public var systemContext: IntentSystemContext { var context = IntentSystemContext(); context.currentMode = .foreground; context.currentMode.canContinueInForeground = true; return context }
  public func continueInForeground(_ dialog: IntentDialog? = nil, alwaysConfirm: Bool = true) async throws {}
  public func needsToContinueInForegroundError(_ dialog: IntentDialog? = nil, alwaysConfirm: Bool = true) -> AppIntentError { AppIntentError(name: "needsToContinueInForeground", dialog: dialog) }
}
public protocol ProgressReportingIntent: AppIntent {}
extension ProgressReportingIntent { public var progress: Progress { _IntentProgress.of(Self.self) } }
/// The progress of the intent that runs in this task, or the last one of that type for an app that calls perform() by itself
public enum _IntentProgress {
  @TaskLocal public static var running: Progress?
  private static let lock = NSLock(); nonisolated(unsafe) private static var kept: [ObjectIdentifier: Progress] = [:]
  static func of(_ type: Any.Type) -> Progress {
    if let running { return running }
    return lock.withLock { if let one = kept[ObjectIdentifier(type)], !one.isFinished { return one }; let new = Progress(totalUnitCount: 0); kept[ObjectIdentifier(type)] = new; return new }
  }
}
/// Nothing here stops an intent for taking long, so the reason is always that someone cancelled its task.
public struct IntentCancellationReason: Hashable, Sendable { let name: String; public static var timeout: Self { .init(name: "timeout") }; public static var userCancelled: Self { .init(name: "userCancelled") } }
public protocol CancellableIntent: AppIntent {}
extension CancellableIntent {
  public func withIntentCancellationHandler<T>(operation: () async throws -> T, onCancel handler: @Sendable (IntentCancellationReason) -> Void, isolation: isolated (any Actor)? = #isolation) async rethrows -> T {
    try await withTaskCancellationHandler(operation: operation, onCancel: { handler(.userCancelled) }, isolation: isolation)
  }
}
public struct LongRunningTaskOptions: OptionSet, Sendable { public let rawValue: Int; public init(rawValue: Int) { self.rawValue = rawValue }; public static let requiresGPU = Self(rawValue: 1) }
/// An app here is never put to sleep in the background, so a long task runs as any other.
public protocol LongRunningIntent: ProgressReportingIntent {}
extension LongRunningIntent {
  @discardableResult public func performBackgroundTask<T>(options: LongRunningTaskOptions = [], operation: @escaping () async throws -> T) async throws -> T { try await operation() }
  @discardableResult public func performBackgroundTask<T>(options: LongRunningTaskOptions = [], operation: @escaping () async throws -> T, onCancel: @escaping @Sendable (IntentCancellationReason) -> Void) async throws -> T where Self: CancellableIntent {
    try await withTaskCancellationHandler(operation: operation, onCancel: { onCancel(.userCancelled) })
  }
}
public protocol DeleteIntent: SystemIntent { associatedtype Entity: AppEntity; var entities: [Entity] { get set } }
public protocol OpenIntent: SystemIntent { associatedtype Value; var target: Value { get set } }
extension OpenIntent { public static var openAppWhenRun: Bool { true }; public func perform() async throws -> some IntentResult { .result() } }
public protocol SetValueIntent: SystemIntent { associatedtype ValueType; var value: ValueType { get set } }
public protocol ShowInAppSearchResultsIntent: SystemIntent { static var searchScopes: [StringSearchScope] { get }; var criteria: StringSearchCriteria { get set } }
public struct StringSearchScope: Hashable, Sendable { let name: String; public static let general = Self(name: "general"), movies = Self(name: "movies"), tv = Self(name: "tv"), music = Self(name: "music") }
public struct StringSearchCriteria: Hashable, Sendable { public var term: String; public init(term: String) { self.term = term } }
public protocol AppIntentsPackage { static var includedPackages: [any AppIntentsPackage.Type] { get } }
extension AppIntentsPackage { public static var includedPackages: [any AppIntentsPackage.Type] { [] } }

public struct IntentDescription: ExpressibleByStringInterpolation, Sendable {
  public let descriptionText: LocalizedStringResource, categoryName: LocalizedStringResource?, searchKeywords: [LocalizedStringResource], resultValueName: LocalizedStringResource?
  public init(_ descriptionText: LocalizedStringResource, categoryName: LocalizedStringResource? = nil, searchKeywords: [LocalizedStringResource] = [], resultValueName: LocalizedStringResource? = nil) { self.descriptionText = descriptionText; self.categoryName = categoryName; self.searchKeywords = searchKeywords; self.resultValueName = resultValueName }
  public init(stringLiteral value: String) { self.init(LocalizedStringResource(stringLiteral: value)) }
}
public struct IntentDialog: ExpressibleByStringInterpolation, Sendable {
  public let full: LocalizedStringResource, supporting: LocalizedStringResource?, systemImageName: String?
  public init(_ dialog: LocalizedStringResource) { full = dialog; supporting = nil; systemImageName = nil }
  public init(full: LocalizedStringResource, supporting: LocalizedStringResource, systemImageName: String? = nil) { self.full = full; self.supporting = supporting; self.systemImageName = systemImageName }
  public init(full: LocalizedStringResource, systemImageName: String?) { self.full = full; supporting = nil; self.systemImageName = systemImageName }
  public init(stringLiteral value: String) { self.init(LocalizedStringResource(stringLiteral: value)) }
  public init(stringInterpolation: LocalizedStringResource.StringInterpolation) { self.init(LocalizedStringResource(stringInterpolation: stringInterpolation)) }
}

// MARK: Results
public protocol IntentResult: Sendable { associatedtype Value; var value: Value? { get } }
public protocol ReturnsValue<Value>: IntentResult {}
public protocol ProvidesDialog: IntentResult { var dialog: IntentDialog? { get } }
public protocol ShowsSnippetView: IntentResult {}
public protocol ShowsSnippetIntent: IntentResult {}
/// Opens a link when it is what another intent's result opens.
public struct OpenURLIntent: AppIntent {
  public static var title: LocalizedStringResource { "Open URL" }
  public static var isDiscoverable: Bool { false }
  public static var openAppWhenRun: Bool { true }
  public var url: URL
  public init() { url = URL(string: "about:blank")! }
  public init(_ url: URL) { self.url = url }
  public init(urlRepresentable: some URLRepresentableEnum) throws { self.init() }
  public init(urlRepresentable: some URLRepresentableEntity) async throws { self.init() }
  public func perform() async throws -> some IntentResult { await Self._open?(url); return .result() }
  /// Set by what knows how to open links.
  nonisolated(unsafe) public static var _open: (@MainActor @Sendable (URL) -> Void)?
}
public protocol _ResultThatOpens { var opensIntent: (any AppIntent)? { get } }
extension IntentResultContainer: _ResultThatOpens {}
public protocol OpensIntent: IntentResult {}
/// Its other types say what the result opens, shows and says: `Never` for nothing.
public struct IntentResultContainer<Value, Opened, Snippet, Dialog>: ReturnsValue, ProvidesDialog, ShowsSnippetIntent, OpensIntent, @unchecked Sendable {
  public var value: Value?, dialog: IntentDialog?, opensIntent: (any AppIntent)?, snippetIntent: (any AppIntent)?, actionButtonIntent: (any AppIntent)?, activityIdentifier: String?
  /// A SwiftUI view, or nil.
  public let _view: Any?
  public init(_value value: Value?, dialog: IntentDialog? = nil, opensIntent: (any AppIntent)? = nil, view: Any? = nil, snippet: (any AppIntent)? = nil, action: (any AppIntent)? = nil, activity: String? = nil) {
    self.value = value; self.dialog = dialog; self.opensIntent = opensIntent; _view = view; snippetIntent = snippet; actionButtonIntent = action; activityIdentifier = activity
  }
}
/// Stands for any view, so that a function can return one view or another.
public struct _SnippetView: Sendable {}
extension IntentResultContainer: ShowsSnippetView where Snippet == _SnippetView {}
/// A function that shows a view in the end can return early without one.
extension IntentResult {
  @_disfavoredOverload public static func result() -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, Never> { Self(_value: nil) }
  @_disfavoredOverload public static func result(dialog: IntentDialog) -> Self where Self == IntentResultContainer<Never, Never, _SnippetView, IntentDialog> { Self(_value: nil, dialog: dialog) }
  @_disfavoredOverload public static func result<V>(value: V) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, Never> { Self(_value: value) }
  @_disfavoredOverload public static func result<V>(value: V, dialog: IntentDialog) -> Self where Self == IntentResultContainer<V, Never, _SnippetView, IntentDialog> { Self(_value: value, dialog: dialog) }
}
extension IntentResult {
  public static func result() -> Self where Self == IntentResultContainer<Never, Never, Never, Never> { Self(_value: nil) }
  public static func result(dialog: IntentDialog) -> Self where Self == IntentResultContainer<Never, Never, Never, IntentDialog> { Self(_value: nil, dialog: dialog) }
  public static func result<O: AppIntent>(opensIntent: O) -> Self where Self == IntentResultContainer<Never, O, Never, Never> { Self(_value: nil, opensIntent: opensIntent) }
  public static func result<O: AppIntent>(opensIntent: O, dialog: IntentDialog) -> Self where Self == IntentResultContainer<Never, O, Never, IntentDialog> { Self(_value: nil, dialog: dialog, opensIntent: opensIntent) }
  public static func result<O: AppIntent, S: AppIntent>(opensIntent: O, dialog: IntentDialog? = nil, snippetIntent: S) -> Self where Self == IntentResultContainer<Never, O, S, IntentDialog> { Self(_value: nil, dialog: dialog, opensIntent: opensIntent, snippet: snippetIntent) }
  public static func result<S: AppIntent>(dialog: IntentDialog? = nil, snippetIntent: S) -> Self where Self == IntentResultContainer<Never, Never, S, IntentDialog> { Self(_value: nil, dialog: dialog, snippet: snippetIntent) }
  public static func result<B: AppIntent>(actionButtonIntent: B, activityIdentifier: String? = nil, dialog: IntentDialog? = nil) -> Self where Self == IntentResultContainer<Never, B, Never, IntentDialog> { Self(_value: nil, dialog: dialog, action: actionButtonIntent, activity: activityIdentifier) }
  public static func result<V>(value: V) -> Self where Self == IntentResultContainer<V, Never, Never, Never> { Self(_value: value) }
  public static func result<V>(value: V, dialog: IntentDialog) -> Self where Self == IntentResultContainer<V, Never, Never, IntentDialog> { Self(_value: value, dialog: dialog) }
  public static func result<V, O: AppIntent>(value: V, opensIntent: O) -> Self where Self == IntentResultContainer<V, O, Never, Never> { Self(_value: value, opensIntent: opensIntent) }
  /// Of the same type as without an intent: OneBusAway returns either from one function.
  public static func result<V>(value: V, opensIntent: some AppIntent, dialog: IntentDialog) -> Self where Self == IntentResultContainer<V, Never, Never, IntentDialog> { Self(_value: value, dialog: dialog, opensIntent: opensIntent) }
  public static func result<V, O: AppIntent, S: AppIntent>(value: V, opensIntent: O, dialog: IntentDialog? = nil, snippetIntent: S) -> Self where Self == IntentResultContainer<V, O, S, IntentDialog> { Self(_value: value, dialog: dialog, opensIntent: opensIntent, snippet: snippetIntent) }
  public static func result<V, S: AppIntent>(value: V, dialog: IntentDialog? = nil, snippetIntent: S) -> Self where Self == IntentResultContainer<V, Never, S, IntentDialog> { Self(_value: value, dialog: dialog, snippet: snippetIntent) }
  public static func result<V, B: AppIntent>(value: V, actionButtonIntent: B, activityIdentifier: String? = nil, dialog: IntentDialog? = nil) -> Self where Self == IntentResultContainer<V, B, Never, IntentDialog> { Self(_value: value, dialog: dialog, action: actionButtonIntent, activity: activityIdentifier) }
}

public struct AppIntentError: Error, Sendable, CustomLocalizedStringResourceConvertible {
  let name: String
  var dialog: IntentDialog?, next: (@MainActor @Sendable () async throws -> Void)?
  init(name: String, dialog: IntentDialog? = nil, next: (@MainActor @Sendable () async throws -> Void)? = nil) { self.name = name; self.dialog = dialog; self.next = next }
  public init(description: LocalizedStringResource) { self.init(name: "custom", dialog: IntentDialog(description)) }
  public init(wrapping error: any Error) { self.init(name: "wrapped", dialog: IntentDialog(stringLiteral: error.localizedDescription)) }
  public init(predefinedError: Unrecoverable, description: LocalizedStringResource? = nil) { self.init(name: "\(predefinedError)", dialog: description.map { IntentDialog($0) }) }
  public var localizedStringResource: LocalizedStringResource { dialog?.full ?? LocalizedStringResource(stringLiteral: name) }
  public enum Unrecoverable: Error, Sendable { case entityNotFound, unsupportedOnDevice, featureCurrentlyRestricted, notAllowed, unknown }
  public enum UserActionRequired: Error, Sendable { case accountSetup, confirmation, signin, subscriptionToAppIsRequired }
  public enum PermissionRequired: Error, Sendable { case bluetooth, camera, location, microphone, photos, unknown }
  public static let needsValue = Self(name: "needsValue"), restartPerform = Self(name: "restartPerform")
}

// MARK: Parameters
/// The storage is shared by copies of an intent, which is why setters work on constants.
@propertyWrapper public final class IntentParameter<Value>: @unchecked Sendable {
  public typealias Options = String.IntentInputOptions
  private let lock = NSLock()
  private var stored: Value?
  public let title: LocalizedStringResource?, description: LocalizedStringResource?, supportedContentTypes: [UTType]
  private let options: (@Sendable () async throws -> Any)?
  public var wrappedValue: Value {
    get {
      if let value = lock.withLock({ stored }) { return value }
      if let optional = Value.self as? any ExpressibleByNilLiteral.Type { return (optional.init(nilLiteral: ()) as Any) as! Value }
      fatalError("The parameter \(title.map { String(localized: $0) } ?? "") has no value yet.")
    }
    set { lock.withLock { stored = newValue } }
  }
  public var projectedValue: IntentParameter<Value> { self }
  var _hasValue: Bool { lock.withLock { stored != nil } }
  init(_ title: LocalizedStringResource?, _ description: LocalizedStringResource?, _ value: Value?, types: [UTType] = [], options: (@Sendable () async throws -> Any)? = nil) { self.title = title; self.description = description; stored = value; supportedContentTypes = types; self.options = options }
  /// What the options provider offers, for tests and hosts.
  public func _offered() async throws -> Any? { try await options?() }

  public convenience init(description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, controlStyle: ControlStyle? = nil, inclusiveRange: (Value, Value)? = nil,
    supportedContentTypes: [UTType] = [], inputOptions: String.IntentInputOptions? = nil, kind: DateKind? = nil, size: IntentCollectionSize? = nil,
    requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) { self.init(nil, description, defaultValue, types: supportedContentTypes) }
  public convenience init<P: DynamicOptionsProvider>(description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, supportedContentTypes: [UTType] = [], inputOptions: String.IntentInputOptions? = nil, requestValueDialog: IntentDialog? = nil,
    requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default, optionsProvider: P) { self.init(nil, description, defaultValue, types: supportedContentTypes, options: { try await optionsProvider.results() }) }
  public convenience init<Q: EntityQuery>(description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil,
    inputConnectionBehavior: InputConnectionBehavior = .default, query: Q) { self.init(nil, description, defaultValue, options: { try await query.suggestedEntities() }) }
  public convenience init(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, controlStyle: ControlStyle? = nil, inclusiveRange: (Value, Value)? = nil,
    supportedContentTypes: [UTType] = [], supportedTypeIdentifiers: [String] = [], inputOptions: String.IntentInputOptions? = nil, kind: DateKind? = nil, size: IntentCollectionSize? = nil,
    requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default) {
    self.init(title, description, defaultValue, types: supportedContentTypes + supportedTypeIdentifiers.compactMap { UTType($0) })
  }
  public convenience init<P: DynamicOptionsProvider>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, inputOptions: String.IntentInputOptions? = nil, requestValueDialog: IntentDialog? = nil,
    requestDisambiguationDialog: IntentDialog? = nil, inputConnectionBehavior: InputConnectionBehavior = .default, optionsProvider: P) { self.init(title, description, defaultValue, options: { try await optionsProvider.results() }) }
  public convenience init<Q: EntityQuery>(title: LocalizedStringResource, description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, requestValueDialog: IntentDialog? = nil, requestDisambiguationDialog: IntentDialog? = nil,
    inputConnectionBehavior: InputConnectionBehavior = .default, query: Q) { self.init(title, description, defaultValue, options: { try await query.suggestedEntities() }) }
  // Without a title, as intents that follow one of Apple's schemas have them
  public convenience init<P: DynamicOptionsProvider>(description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, requestValueDialog: IntentDialog? = nil, optionsProvider: P) {
    self.init(nil, description, defaultValue, options: { try await optionsProvider.results() })
  }
  public convenience init<Q: EntityQuery>(description: LocalizedStringResource? = nil, default defaultValue: Value? = nil, requestValueDialog: IntentDialog? = nil, query: Q) {
    self.init(nil, description, defaultValue, options: { try await query.suggestedEntities() })
  }

  public enum ControlStyle: Sendable { case field, slider, stepper }
  public enum DateKind: Sendable { case date, time, dateTime }
  public func needsValueError(_ dialog: IntentDialog? = nil) -> AppIntentError { .needsValue }
  /// There is nobody to ask.
  public func requestValue(_ dialog: IntentDialog? = nil) async throws -> Value { throw AppIntentError.needsValue }
  public func requestDisambiguation(among items: [Value], dialog: IntentDialog? = nil) async throws -> Value { guard let first = items.first else { throw AppIntentError.needsValue }; return first }
  // An optional parameter asks for a value that is there.
  public func requestValue<T>(_ dialog: IntentDialog? = nil) async throws -> T where Value == T? { throw AppIntentError.needsValue }
  public func requestDisambiguation<T>(among items: [T], dialog: IntentDialog? = nil) async throws -> T where Value == T? { guard let first = items.first else { throw AppIntentError.needsValue }; return first }
  public func requestConfirmation(for value: Value, dialog: IntentDialog? = nil) async throws -> Bool { true }
}
extension String {
  public struct IntentInputOptions: Sendable {
    public enum CapitalizationType: Sendable { case none, words, sentences, allCharacters }
    /// UIKeyboardType's names. UIKit isn't imported here, and no keyboard is shown, because nobody is asked for a value.
    public enum _KeyboardType: Sendable {
      case `default`, asciiCapable, numbersAndPunctuation, URL, numberPad, phonePad, namePhonePad, emailAddress, decimalPad, twitter, webSearch, asciiCapableNumberPad
    }
    public init<K: RawRepresentable>(keyboardType: K, capitalizationType: CapitalizationType = .sentences, multiline: Bool = false, autocorrect: Bool = true, smartQuotes: Bool = true, smartDashes: Bool = true) where K.RawValue == Int {}
    public init(keyboardType: _KeyboardType = .default, capitalizationType: CapitalizationType = .sentences, multiline: Bool = false, autocorrect: Bool = true, smartQuotes: Bool = true, smartDashes: Bool = true) {}
  }
}
public enum InputConnectionBehavior: Sendable { case `default`, never, connectToPreviousIntentResult }
public struct IntentCollectionSize: ExpressibleByIntegerLiteral, Sendable { let count: Int; public init(integerLiteral value: Int) { count = value } }

/// Always nil, because no intent is being filled in while a query runs.
@propertyWrapper public struct IntentParameterDependency<Intent: AppIntent>: Sendable {
  public init<each V>(_ keyPaths: repeat KeyPath<Intent, IntentParameter<each V>>) {}
  public var wrappedValue: IntentProjection<Intent>? { nil }
}
@dynamicMemberLookup public struct IntentProjection<Intent: AppIntent>: Sendable {
  let intent: Intent
  public subscript<V>(dynamicMember path: KeyPath<Intent, V?>) -> V { intent[keyPath: path]! }
  @_disfavoredOverload public subscript<V>(dynamicMember path: KeyPath<Intent, V>) -> V { intent[keyPath: path] }
}

public struct IntentFile: Hashable, Sendable, Codable {
  private var contents: Data?
  public var fileURL: URL?, filename: String, type: UTType?, removedOnCompletion = false
  public init(data: Data, filename: String, type: UTType? = nil) { contents = data; self.filename = filename; self.type = type }
  public init(fileURL: URL, filename: String? = nil, type: UTType? = nil) { self.fileURL = fileURL; self.filename = filename ?? fileURL.lastPathComponent; self.type = type ?? UTType(filenameExtension: fileURL.pathExtension) }
  public var data: Data { contents ?? fileURL.flatMap { try? Data(contentsOf: $0) } ?? Data() }
}

// MARK: Dependencies
public final class AppDependencyManager: @unchecked Sendable {
  public static let shared = AppDependencyManager()
  private let lock = NSLock()
  private var makers: [String: () -> Any] = [:], values: [String: Any] = [:]
  static func name(_ key: AnyHashable?, _ type: Any.Type) -> String { "\(key.map { "\($0)" } ?? "")|\(String(reflecting: type))" }
  public func add<T: Sendable>(key: AnyHashable? = nil, dependency: @autoclosure @escaping @Sendable () -> T) { lock.withLock { makers[Self.name(key, T.self)] = dependency; values[Self.name(key, T.self)] = nil } }
  public func add<T: Sendable>(key: AnyHashable? = nil, dependencyProvider: @escaping @Sendable () -> T) { lock.withLock { makers[Self.name(key, T.self)] = dependencyProvider; values[Self.name(key, T.self)] = nil } }
  func get<T>(_ key: AnyHashable?) -> T? {
    let name = Self.name(key, T.self)
    let (value, maker) = lock.withLock { (values[name], makers[name]) }
    if let value { return value as? T }
    guard let made = maker?() as? T else { return nil }
    lock.withLock { values[name] = made }; return made
  }
}
@propertyWrapper public struct AppDependency<Value>: @unchecked Sendable {
  let key: AnyHashable?, fallback: (() -> Value)?
  private var given: Value?
  public init(key: AnyHashable? = nil) { self.key = key; fallback = nil }
  public init(key: AnyHashable? = nil, default value: @autoclosure @escaping () -> Value) { self.key = key; fallback = value }
  public var wrappedValue: Value {
    get {
      if let value: Value = given ?? AppDependencyManager.shared.get(key) ?? fallback?() { return value }
      fatalError("No dependency of type \(Value.self) was added to AppDependencyManager.")
    }
    set { given = newValue }
  }
}
