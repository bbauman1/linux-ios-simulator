import Foundation
import Observation
import Synchronization

// Instructions, tools and settings that are worked out anew before each request to the model.

/// What a profile comes to. Whatever is closest to the instructions wins, and actions add up.
public struct _Resolved: @unchecked Sendable {
  typealias Action = @isolated(any) () async -> Void
  enum Moment { case prompt, response, toolCall, toolOutput, reasoning, dataEntry }
  var path = "", store = _StateStore(), segments: [[Transcript.Segment]] = [], tools: [any Tool] = []
  var model: (any LanguageModel)?, options = GenerationOptions(), reasoningLevel: ContextOptions.ReasoningLevel?, policy: TranscriptErrorHandlingPolicy?
  var transforms: [([Transcript.Entry]) -> [Transcript.Entry]] = [], hooks: [(Moment, nonisolated(nonsending) () async throws -> Void)] = []
  var active: [(id: String, starts: Action?, ends: Action?)] = []

  mutating func step(_ name: String, _ body: (inout _Resolved) -> Void) { let old = path; path += "/" + name; body(&self); path = old }
  /// Finds the state that belongs to this place, so that a value that is made anew each time keeps it.
  func attach(_ value: Any) { for (label, child) in Mirror(reflecting: value).children { (child as? any _SessionStored)?._attach(store, path + "." + (label ?? "")) } }
  mutating func activate(_ starts: Action?, _ ends: Action?) { active.append((path + "#\(active.count { $0.id.hasPrefix(path + "#") })", starts, ends)) }
  var instructions: Transcript.Instructions? { segments.isEmpty && tools.isEmpty ? nil : .init(id: "instructions", segments: joined(segments), toolDefinitions: tools.filter(\.includesSchemaInInstructions).map { Transcript.ToolDefinition(tool: $0) }) }
}
final class _StateStore: @unchecked Sendable {
  private let lock = NSLock(); private var all: [String: AnyObject] = [:]
  func box(_ path: String, _ new: () -> AnyObject) -> AnyObject { lock.withLock { if let old = all[path] { return old }; let it = new(); all[path] = it; return it } }
}
protocol _SessionStored { func _attach(_ store: _StateStore, _ path: String) }

// MARK: Instructions

public protocol DynamicInstructions {
  associatedtype Body: DynamicInstructions
  @DynamicInstructionsBuilder var body: Body { get }
  func _gather(_ all: inout _Resolved)
}
extension DynamicInstructions {
  public typealias ForEach = DynamicInstructionsForEach
  public typealias Group = DynamicInstructionsGroup
  public typealias SessionProperty = LanguageModelSession.SessionProperty
  public typealias SessionState = LanguageModelSession.SessionState
  public typealias SessionBinding = LanguageModelSession.SessionBinding
  public func _gather(_ all: inout _Resolved) { all.step("\(Self.self)") { all in all.attach(self); body._gather(&all) } }
  public func onActivate(perform action: sending @escaping @isolated(any) () async -> Void) -> some DynamicInstructions { _ActingInstructions(content: self, starts: action, ends: nil) }
  public func onDeactivate(perform action: sending @escaping @isolated(any) () async -> Void) -> some DynamicInstructions { _ActingInstructions(content: self, starts: nil, ends: action) }
}
extension Never: DynamicInstructions { public var body: Never { fatalError("Never has no body") }; public func _gather(_ all: inout _Resolved) {} }
/// The ones that have no body of their own
public protocol _BasicInstructions: DynamicInstructions where Body == Never {}
extension _BasicInstructions { public var body: Never { fatalError("\(Self.self) has no body") } }

struct _ActingInstructions<Content: DynamicInstructions>: _BasicInstructions {
  let content: Content, starts: _Resolved.Action?, ends: _Resolved.Action?
  func _gather(_ all: inout _Resolved) { all.activate(starts, ends); content._gather(&all) }
}
extension Instructions: _BasicInstructions { public func _gather(_ all: inout _Resolved) { all.segments.append(segments) } }
struct _ToolInstructions: _BasicInstructions {
  let tools: [any Tool]
  func _gather(_ all: inout _Resolved) { for tool in tools { all.step(tool.name) { $0.attach(tool) }; all.tools.append(tool) } }
}
extension Optional: DynamicInstructions where Wrapped: DynamicInstructions {
  public var body: Never { fatalError("Optional has no body") }
  public func _gather(_ all: inout _Resolved) { self?._gather(&all) }
}
public struct EmptyDynamicInstructions: _BasicInstructions, Sendable { public init() {}; public func _gather(_ all: inout _Resolved) {} }
public struct AnyDynamicInstructions: _BasicInstructions {
  let content: any DynamicInstructions
  public init(_ content: any DynamicInstructions) { self.content = content }
  public init(erasing content: some DynamicInstructions) { self.content = content }
  public func _gather(_ all: inout _Resolved) { content._gather(&all) }
}
public struct ConditionalDynamicInstructions<TrueContent: DynamicInstructions, FalseContent: DynamicInstructions>: _BasicInstructions {
  public enum Branch { case trueContent(TrueContent), falseContent(FalseContent) }
  let branch: Branch
  public init(_ branch: Branch) { self.branch = branch }
  public func _gather(_ all: inout _Resolved) {
    switch branch { case .trueContent(let it): all.step("if") { it._gather(&$0) }; case .falseContent(let it): all.step("else") { it._gather(&$0) } }
  }
}
public struct DynamicInstructionsGroup<Content: DynamicInstructions>: _BasicInstructions {
  let content: Content
  public init(@DynamicInstructionsBuilder content: () -> Content) { self.content = content() }
  public func _gather(_ all: inout _Resolved) { content._gather(&all) }
}
public struct DynamicInstructionsForEach<Data: RandomAccessCollection, ID: Hashable, Content: DynamicInstructions>: _BasicInstructions {
  let data: Data, id: (Data.Element) -> ID, content: (Data.Element) -> Content
  public init(_ data: Data, id: KeyPath<Data.Element, ID>, @DynamicInstructionsBuilder content: @escaping (Data.Element) -> Content) { self.data = data; self.id = { $0[keyPath: id] }; self.content = content }
  public init(_ data: Data, @DynamicInstructionsBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.data = data; id = { $0.id }; self.content = content }
  public func _gather(_ all: inout _Resolved) { for one in data { all.step("\(id(one))") { content(one)._gather(&$0) } } }
}
public struct TupleDynamicInstructions<each Content: DynamicInstructions>: _BasicInstructions {
  let contents: (repeat each Content)
  public init(_ contents: repeat each Content) { self.contents = (repeat each contents) }
  public func _gather(_ all: inout _Resolved) { var i = 0; for one in repeat each contents { all.step("\(i)") { one._gather(&$0) }; i += 1 } }
}
@resultBuilder public struct DynamicInstructionsBuilder {
  public static func buildExpression<Content: DynamicInstructions>(_ content: Content) -> Content { content }
  public static func buildExpression(_ tool: some Tool) -> some DynamicInstructions { _ToolInstructions(tools: [tool]) }
  public static func buildExpression(_ tools: [any Tool]) -> some DynamicInstructions { _ToolInstructions(tools: tools) }
  @_disfavoredOverload public static func buildExpression(_ content: some InstructionsRepresentable) -> Instructions { Instructions(content) }
  public static func buildBlock() -> EmptyDynamicInstructions { .init() }
  public static func buildBlock<Content: DynamicInstructions>(_ content: Content) -> Content { content }
  @_disfavoredOverload public static func buildBlock<each Content: DynamicInstructions>(_ contents: repeat each Content) -> TupleDynamicInstructions<repeat each Content> { .init(repeat each contents) }
  public static func buildOptional<Content: DynamicInstructions>(_ content: Content?) -> Content? { content }
  public static func buildEither<T: DynamicInstructions, F: DynamicInstructions>(first: T) -> ConditionalDynamicInstructions<T, F> { .init(.trueContent(first)) }
  public static func buildEither<T: DynamicInstructions, F: DynamicInstructions>(second: F) -> ConditionalDynamicInstructions<T, F> { .init(.falseContent(second)) }
  public static func buildLimitedAvailability(_ content: some DynamicInstructions) -> AnyDynamicInstructions { .init(erasing: content) }
}

// MARK: Profiles

extension LanguageModelSession {
  public protocol DynamicProfile {
    associatedtype Body: LanguageModelSession.DynamicProfile
    @LanguageModelSession.DynamicProfileBuilder var body: Body { get }
    func _resolve(_ all: inout _Resolved)
  }
  public protocol _BasicProfile: DynamicProfile where Body == Never {}

  @resultBuilder public struct DynamicProfileBuilder {
    public static func buildBlock<T: DynamicProfile>(_ content: T) -> T { content }
    public static func buildEither<T: DynamicProfile, F: DynamicProfile>(first: T) -> ConditionalDynamicProfile<T, F> { .init(branch: .first(first)) }
    public static func buildEither<T: DynamicProfile, F: DynamicProfile>(second: F) -> ConditionalDynamicProfile<T, F> { .init(branch: .second(second)) }
    public static func buildLimitedAvailability(_ content: some DynamicProfile) -> AnyDynamicProfile { .init(erasing: content) }
  }
  /// Instructions and tools, with how the model is asked
  public struct Profile: _BasicProfile {
    let content: any DynamicInstructions
    public init(@DynamicInstructionsBuilder _ content: () -> some DynamicInstructions) { self.content = content() }
    public func _resolve(_ all: inout _Resolved) { content._gather(&all) }
  }
  public struct AnyDynamicProfile: _BasicProfile {
    let content: any DynamicProfile
    public init(_ content: any DynamicProfile) { self.content = content }
    public init(erasing content: some DynamicProfile) { self.content = content }
    public func _resolve(_ all: inout _Resolved) { content._resolve(&all) }
  }
  public struct ConditionalDynamicProfile<TrueContent: DynamicProfile, FalseContent: DynamicProfile>: _BasicProfile {
    enum Branch { case first(TrueContent), second(FalseContent) }
    let branch: Branch
    public func _resolve(_ all: inout _Resolved) {
      switch branch { case .first(let it): all.step("if") { it._resolve(&$0) }; case .second(let it): all.step("else") { it._resolve(&$0) } }
    }
  }
  struct SetProfile<Content: DynamicProfile>: _BasicProfile {
    let content: Content, early: (inout _Resolved) -> Void, late: (inout _Resolved) -> Void
    init(_ content: Content, early: @escaping (inout _Resolved) -> Void = { _ in }, late: @escaping (inout _Resolved) -> Void = { _ in }) { self.content = content; self.early = early; self.late = late }
    func _resolve(_ all: inout _Resolved) { early(&all); content._resolve(&all); late(&all) }
  }

  public protocol DynamicProfileModifier {
    associatedtype Body: LanguageModelSession.DynamicProfile
    typealias Content = LanguageModelSession.DynamicProfileModifierContent<Self>
    @LanguageModelSession.DynamicProfileBuilder func body(content: Content) -> Body
  }
  public struct DynamicProfileModifierContent<Modifier: DynamicProfileModifier>: _BasicProfile {
    let content: any DynamicProfile
    public func _resolve(_ all: inout _Resolved) { content._resolve(&all) }
  }
  public struct ModifiedDynamicProfile<Content: DynamicProfile, Modifier: DynamicProfileModifier>: _BasicProfile {
    let content: Content, modifier: Modifier
    public func _resolve(_ all: inout _Resolved) { all.step("\(Modifier.self)") { all in all.attach(modifier); modifier.body(content: .init(content: content))._resolve(&all) } }
  }
}
extension Never: LanguageModelSession.DynamicProfile { public func _resolve(_ all: inout _Resolved) {} }
extension LanguageModelSession._BasicProfile { public var body: Never { fatalError("\(Self.self) has no body") } }
extension LanguageModelSession.DynamicProfileModifier {
  public typealias SessionProperty = LanguageModelSession.SessionProperty
  public typealias SessionState = LanguageModelSession.SessionState
  public typealias SessionBinding = LanguageModelSession.SessionBinding
  public typealias DynamicProfile = LanguageModelSession.DynamicProfile
}
extension LanguageModelSession.DynamicProfile {
  public typealias DynamicProfile = LanguageModelSession.DynamicProfile
  public typealias Profile = LanguageModelSession.Profile
  public typealias SessionProperty = LanguageModelSession.SessionProperty
  public typealias SessionState = LanguageModelSession.SessionState
  public typealias SessionBinding = LanguageModelSession.SessionBinding
  public func _resolve(_ all: inout _Resolved) { all.step("\(Self.self)") { all in all.attach(self); body._resolve(&all) } }

  public func modifier<Modifier: LanguageModelSession.DynamicProfileModifier>(_ modifier: Modifier) -> some DynamicProfile { LanguageModelSession.ModifiedDynamicProfile(content: self, modifier: modifier) }
  public func model(_ model: any LanguageModel) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { if $0.model == nil { $0.model = model } } }
  public func temperature(_ temperature: Double?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.options.temperature = $0.options.temperature ?? temperature } }
  public func samplingMode(_ mode: GenerationOptions.SamplingMode?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.options.samplingMode = $0.options.samplingMode ?? mode } }
  public func maximumResponseTokens(_ count: Int?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.options.maximumResponseTokens = $0.options.maximumResponseTokens ?? count } }
  public func toolCallingMode(_ mode: GenerationOptions.ToolCallingMode?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.options.toolCallingMode = $0.options.toolCallingMode ?? mode } }
  public func reasoningLevel(_ level: ContextOptions.ReasoningLevel?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.reasoningLevel = $0.reasoningLevel ?? level } }
  public func transcriptErrorHandlingPolicy(_ policy: TranscriptErrorHandlingPolicy?) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.policy = $0.policy ?? policy } }
  /// Only the model sees the change. The session's transcript stays as it is.
  public func historyTransform(_ transform: @escaping ([Transcript.Entry]) -> [Transcript.Entry]) -> some DynamicProfile { LanguageModelSession.SetProfile(self) { $0.transforms.append(transform) } }

  public func onActivate(perform action: sending @escaping @isolated(any) () async -> Void) -> some DynamicProfile { LanguageModelSession.SetProfile(self, early: { $0.activate(action, nil) }) }
  public func onDeactivate(perform action: sending @escaping @isolated(any) () async -> Void) -> some DynamicProfile { LanguageModelSession.SetProfile(self, early: { $0.activate(nil, action) }) }
  private func on(_ moment: _Resolved.Moment, _ action: nonisolated(nonsending) @escaping () async throws -> Void) -> LanguageModelSession.SetProfile<Self> { .init(self) { $0.hooks.append((moment, action)) } }
  public func onPrompt(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.prompt, action) }
  public func onResponse(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.response, action) }
  public func onToolCall(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.toolCall, action) }
  public func onToolOutput(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.toolOutput, action) }
  public func onReasoning(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.reasoning, action) }
  public func onDataEntry(perform action: nonisolated(nonsending) sending @escaping () async throws -> Void) -> some DynamicProfile { on(.dataEntry, action) }
}

// MARK: What belongs to a session

public protocol SessionPropertyKey { associatedtype Value; static var defaultValue: Value { get } }
@Observable public final class SessionPropertyValues: @unchecked Sendable {
  /// The session that is being asked, for profiles, instructions, tools and the actions in them
  @TaskLocal static var current: SessionPropertyValues?
  static let nobody = SessionPropertyValues()
  @ObservationIgnored weak var session: LanguageModelSession?
  @ObservationIgnored private let lock = NSRecursiveLock()
  @ObservationIgnored private var early = Transcript()
  private var values: [ObjectIdentifier: Any] = [:]
  init() {}
  public subscript<K: SessionPropertyKey>(key: K.Type) -> K.Value {
    get { lock.withLock { values[ObjectIdentifier(key)] as? K.Value } ?? K.defaultValue }
    set { lock.withLock { values[ObjectIdentifier(key)] = newValue } }
  }
  /// Everything but the instructions. An action may change it while the session answers.
  public var history: Transcript.HistoryView {
    get { session?.transcript.history ?? lock.withLock { early.history } }
    set { if let session { session.rewrite(newValue) } else { lock.withLock { early.history = newValue } } }
  }
}
@attached(accessor) @attached(peer, names: prefixed(__Key_)) public macro SessionPropertyEntry() = #externalMacro(module: "FoundationModelsMacros", type: "SessionPropertyEntryMacro")

extension LanguageModelSession {
  @propertyWrapper public struct SessionProperty<Value>: @unchecked Sendable {
    private let path: ReferenceWritableKeyPath<SessionPropertyValues, Value>
    public init(_ path: ReferenceWritableKeyPath<SessionPropertyValues, Value>) { self.path = path }
    public var wrappedValue: Value {
      get { (SessionPropertyValues.current ?? .nobody)[keyPath: path] }
      nonmutating set { (SessionPropertyValues.current ?? .nobody)[keyPath: path] = newValue }
    }
  }
  /// Belongs to the place in the profile where it stands, as long as the session lives.
  @propertyWrapper public struct SessionState<Value>: @unchecked Sendable, _SessionStored {
    private final class Box { let lock = NSRecursiveLock(); var value: Value; init(_ value: Value) { self.value = value } }
    private final class Slot { let lock = NSLock(); var box: Box?; let first: () -> Value; init(_ first: @escaping () -> Value) { self.first = first } }
    private let slot: Slot
    public init(wrappedValue: @autoclosure @escaping () -> Value) { slot = Slot(wrappedValue) }
    private var box: Box { slot.lock.withLock { if let box = slot.box { return box }; let new = Box(slot.first()); slot.box = new; return new } }
    func _attach(_ store: _StateStore, _ path: String) {
      slot.lock.withLock { let old = slot.box; slot.box = store.box(path) { old ?? Box(slot.first()) } as? Box ?? old }
    }
    public var wrappedValue: Value { get { let box = box; return box.lock.withLock { box.value } } nonmutating set { let box = box; box.lock.withLock { box.value = newValue } } }
    public var projectedValue: SessionBinding<Value> { .init(get: { wrappedValue }, set: { wrappedValue = $0 }) }
  }
  @propertyWrapper public struct SessionBinding<Value>: @unchecked Sendable {
    let get: () -> Value, set: (Value) -> Void
    public var wrappedValue: Value { get { get() } nonmutating set { set(newValue) } }
    public var projectedValue: SessionBinding<Value> { self }
  }
}
extension Tool {
  public typealias SessionProperty = LanguageModelSession.SessionProperty
  public typealias SessionState = LanguageModelSession.SessionState
  public typealias SessionBinding = LanguageModelSession.SessionBinding
}
