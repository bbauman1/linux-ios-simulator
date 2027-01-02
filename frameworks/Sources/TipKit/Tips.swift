@_exported import Foundation
@_exported import SwiftUI
import UIKit

/// A short hint about something in the app. TipKit keeps count of how often it was shown and why it was closed.
public protocol Tip: Identifiable, Sendable where ID == String {
  typealias Action = Tips.Action
  typealias Event = Tips.Event
  typealias Rule = Tips.Rule
  typealias Option = TipOption
  typealias Status = Tips.Status
  typealias MaxDisplayCount = Tips.MaxDisplayCount
  typealias MaxDisplayDuration = Tips.MaxDisplayDuration
  typealias IgnoresDisplayFrequency = Tips.IgnoresDisplayFrequency
  var id: String { get }
  var title: Text { get }
  var message: Text? { get }
  var image: Image? { get }
  @Tips.ActionBuilder var actions: [Tips.Action] { get }
  @Tips.RuleBuilder var rules: [Tips.Rule] { get }
  @Tips.OptionsBuilder var options: [any TipOption] { get }
}
extension Tip {
  public typealias InvalidationReason = Tips.InvalidationReason
  public var id: String { String(describing: Self.self) }
  public var message: Text? { nil }
  public var image: Image? { nil }
  public var actions: [Tips.Action] { [] }
  public var rules: [Tips.Rule] { [] }
  public var options: [any TipOption] { [] }

  public var status: Tips.Status { Store.shared.status(of: self) }
  public var shouldDisplay: Bool { status == .available }
  /// The status now, and then each other one.
  public var statusUpdates: AsyncStream<Tips.Status> { Store.shared.updates { status } }
  public var shouldDisplayUpdates: AsyncStream<Bool> { Store.shared.updates { shouldDisplay } }
  public func invalidate(reason: Tips.InvalidationReason) { Store.shared.invalidate(id, reason) }
  /// As if the tip had never been shown.
  public func resetEligibility() async { Store.shared.forget(id) }
}

public protocol TipOption: Sendable {}

/// A tip of any type.
public struct AnyTip: Tip {
  let base: any Tip
  public init(_ tip: any Tip) { base = (tip as? AnyTip)?.base ?? tip }
  public var id: String { base.id }
  public var title: Text { base.title }
  public var message: Text? { base.message }
  public var image: Image? { base.image }
  public var actions: [Tips.Action] { base.actions }
  public var rules: [Tips.Rule] { base.rules }
  public var options: [any TipOption] { base.options }
}

public struct TipKitError: Error, Equatable, Sendable, LocalizedError {
  let name: String
  public static let missingGroupContainerEntitlements = Self(name: "missingGroupContainerEntitlements"), tipsDatastoreAlreadyConfigured = Self(name: "tipsDatastoreAlreadyConfigured")
}

public enum Tips {
  public enum Status: Equatable, Hashable, Sendable { case pending, available, invalidated(InvalidationReason) }
  public enum InvalidationReason: String, Codable, Hashable, Sendable { case actionPerformed, displayCountExceeded, displayDurationExceeded, tipClosed }

  public struct Action: Identifiable, Sendable {
    public let id: String
    public internal(set) var index: Int?
    public let disabled: Bool
    public let handler: @Sendable () -> Void
    let text: @Sendable () -> Text
    public var label: () -> Text { text }
    public init(id: String? = nil, title: some StringProtocol, perform handler: @escaping @Sendable () -> Void = {}) { self.init(id: id, title: title, disabled: false, perform: handler) }
    public init(id: String? = nil, title: some StringProtocol, disabled: Bool, perform handler: @escaping @Sendable () -> Void = {}) {
      let title = String(title)
      self.id = id ?? ""; self.disabled = disabled; self.handler = handler; text = { Text(verbatim: title) }
    }
    public init(id: String? = nil, disabled: Bool = false, perform handler: @escaping @Sendable () -> Void = {}, _ label: @escaping @Sendable () -> Text) {
      self.id = id ?? ""; self.disabled = disabled; self.handler = handler; text = label
    }
  }

  // MARK: Options
  /// The tip is over once it was shown this often.
  public struct MaxDisplayCount: TipOption { let count: Int; public init(_ maxDisplayCount: Int) { count = maxDisplayCount } }
  /// The tip is over once it was on screen this long.
  public struct MaxDisplayDuration: TipOption { let seconds: TimeInterval; public init(_ maxDisplayDuration: TimeInterval) { seconds = maxDisplayDuration } }
  public struct IgnoresDisplayFrequency: TipOption { let ignores: Bool; public init(_ ignoresDisplayFrequency: Bool) { ignores = ignoresDisplayFrequency } }

  // MARK: Rules
  /// Something that a rule looks at.
  public protocol RuleInput<Value>: Sendable { associatedtype Value; var _value: Value { get } }
  public struct Rule: Sendable {
    let holds: @Sendable () -> Bool
    public init<A: RuleInput>(_ a: A, body: @escaping (A.Value) -> Bool) { nonisolated(unsafe) let body = body; holds = { body(a._value) } }
    public init<A: RuleInput, B: RuleInput>(_ a: A, _ b: B, body: @escaping (A.Value, B.Value) -> Bool) { nonisolated(unsafe) let body = body; holds = { body(a._value, b._value) } }
    public init<A: RuleInput, B: RuleInput, C: RuleInput>(_ a: A, _ b: B, _ c: C, body: @escaping (A.Value, B.Value, C.Value) -> Bool) {
      nonisolated(unsafe) let body = body; holds = { body(a._value, b._value, c._value) }
    }
  }
  public enum ParameterOption: Sendable {
    /// Starts anew each time the app does.
    case transient
  }
  public final class Parameter<Value: Codable & Sendable>: RuleInput, @unchecked Sendable {
    private let key: String, first: Value, transient: Bool
    public init<T>(_ type: T.Type, _ name: String, _ value: Value, options: [ParameterOption] = []) { key = "\(T.self).\(name)"; first = value; transient = options.contains(.transient) }
    public var wrappedValue: Value {
      get { Store.shared.value(key, transient) ?? first }
      set { Store.shared.set(key, newValue, transient) }
    }
    public var _value: Value { wrappedValue }
  }
  public struct EmptyDonation: Codable, Hashable, Sendable { public init() {} }
  @dynamicMemberLookup public struct Donation<Info: Codable & Sendable>: Codable, Sendable {
    public let date: Date, info: Info
    public subscript<T>(dynamicMember path: KeyPath<Info, T>) -> T { info[keyPath: path] }
  }
  /// Something that happens in the app, and is counted.
  public struct Event<DonationInfo: Codable & Sendable>: Identifiable, RuleInput {
    public let id: String
    public init(id: String) where DonationInfo == EmptyDonation { self.id = id }
    public init(id: String, _ type: DonationInfo.Type = DonationInfo.self) { self.id = id }
    /// The last 1,000.
    public var donations: [Donation<DonationInfo>] { Store.shared.donations(id) }
    public var _value: Self { self }
    public func donate(_ info: DonationInfo) async { Store.shared.donate(id, info) }
    public func donate() async where DonationInfo == EmptyDonation { Store.shared.donate(id, EmptyDonation()) }
    public func sendDonation(_ info: DonationInfo, _ completion: (@Sendable () -> Void)? = nil) { Store.shared.donate(id, info); completion?() }
    public func sendDonation(_ completion: (@Sendable () -> Void)? = nil) where DonationInfo == EmptyDonation { Store.shared.donate(id, EmptyDonation()); completion?() }
  }
  public struct DonationTimeRange: Sendable {
    let seconds: TimeInterval
    public static let minute = minutes(1), hour = hours(1), day = days(1), week = weeks(1)
    public static func minutes(_ n: Int) -> Self { Self(seconds: Double(n) * 60) }
    public static func hours(_ n: Int) -> Self { Self(seconds: Double(n) * 3600) }
    public static func days(_ n: Int) -> Self { Self(seconds: Double(n) * 86400) }
    public static func weeks(_ n: Int) -> Self { Self(seconds: Double(n) * 604800) }
  }

  // MARK: Builders
  @resultBuilder public enum ActionBuilder {
    public static func buildExpression(_ one: Action) -> [Action] { [one] }
    public static func buildExpression(_ some: [Action]) -> [Action] { some }
    public static func buildBlock(_ parts: [Action]...) -> [Action] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [Action]?) -> [Action] { part ?? [] }
    public static func buildEither(first: [Action]) -> [Action] { first }
    public static func buildEither(second: [Action]) -> [Action] { second }
    public static func buildArray(_ parts: [[Action]]) -> [Action] { parts.flatMap { $0 } }
    public static func buildLimitedAvailability(_ part: [Action]) -> [Action] { part }
  }
  @resultBuilder public enum RuleBuilder {
    public static func buildExpression(_ one: Rule) -> [Rule] { [one] }
    public static func buildExpression(_ some: [Rule]) -> [Rule] { some }
    public static func buildBlock(_ parts: [Rule]...) -> [Rule] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [Rule]?) -> [Rule] { part ?? [] }
    public static func buildEither(first: [Rule]) -> [Rule] { first }
    public static func buildEither(second: [Rule]) -> [Rule] { second }
    public static func buildLimitedAvailability(_ part: [Rule]) -> [Rule] { part }
  }
  @resultBuilder public enum OptionsBuilder {
    public static func buildExpression(_ one: any TipOption) -> [any TipOption] { [one] }
    public static func buildExpression(_ some: [any TipOption]) -> [any TipOption] { some }
    public static func buildBlock(_ parts: [any TipOption]...) -> [any TipOption] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [any TipOption]?) -> [any TipOption] { part ?? [] }
    public static func buildEither(first: [any TipOption]) -> [any TipOption] { first }
    public static func buildEither(second: [any TipOption]) -> [any TipOption] { second }
    public static func buildLimitedAvailability(_ part: [any TipOption]) -> [any TipOption] { part }
  }

  // MARK: Settings
  public struct ConfigurationOption: Sendable {
    /// How long a tip has to wait after another one.
    public struct DisplayFrequency: Sendable {
      let seconds: TimeInterval
      public static let immediate = Self(seconds: 0), hourly = Self(seconds: 3600), daily = Self(seconds: 86400), weekly = Self(seconds: 604800), monthly = Self(seconds: 2_592_000), system = immediate
    }
    public struct DatastoreLocation: Sendable {
      let folder: URL?, group: String?
      public static let applicationDefault = Self(folder: nil, group: nil)
      public static func url(_ url: URL) -> Self { Self(folder: url, group: nil) }
      public static func groupContainer(identifier: String) throws -> Self { Self(folder: nil, group: identifier) }
    }
    public struct CloudKitContainer: Sendable { public static let automatic = Self(); public static func named(_ name: String) -> Self { Self() } }
    var frequency: TimeInterval?, location: DatastoreLocation?
    public static func displayFrequency(_ frequency: DisplayFrequency) -> Self { Self(frequency: frequency.seconds) }
    public static func displayFrequency(_ seconds: TimeInterval) -> Self { Self(frequency: seconds) }
    public static func datastoreLocation(_ location: DatastoreLocation) -> Self { Self(location: location) }
    /// The tips stay on this device.
    public static func cloudKitContainer(_ container: CloudKitContainer) -> Self { Self() }
  }
  public static func configure(_ options: [ConfigurationOption] = []) throws { try Store.shared.open(options) }
  /// Only before `configure`.
  public static func resetDatastore() throws { try Store.shared.reset() }
  public static func showAllTipsForTesting() { Store.shared.testing { $0.showsAll = true; $0.hidesAll = false } }
  public static func hideAllTipsForTesting() { Store.shared.testing { $0.hidesAll = true; $0.showsAll = false } }
  public static func showTipsForTesting(_ tips: [any Tip.Type]) { let names = tips.map { ObjectIdentifier($0) }; Store.shared.testing { $0.shown.formUnion(names); $0.hidden.subtract(names) } }
  public static func hideTipsForTesting(_ tips: [any Tip.Type]) { let names = tips.map { ObjectIdentifier($0) }; Store.shared.testing { $0.hidden.formUnion(names); $0.shown.subtract(names) } }
}
extension Array {
  public func donatedWithin<Info>(_ range: Tips.DonationTimeRange) -> [Element] where Element == Tips.Donation<Info> { let first = Date().addingTimeInterval(-range.seconds); return filter { $0.date >= first } }
  /// The newest ones.
  public func largestSubset<Info>(_ count: Int) -> [Element] where Element == Tips.Donation<Info> { suffix(count) }
}

@attached(accessor) @attached(peer, names: prefixed(`$`)) public macro Parameter(_ options: Tips.ParameterOption...) = #externalMacro(module: "TipKitMacros", type: "ParameterMacro")
@freestanding(expression) public macro Rule<A: Tips.RuleInput>(_ a: A, _ body: (A.Value) -> Bool) -> Tips.Rule = #externalMacro(module: "TipKitMacros", type: "RuleMacro")
@freestanding(expression) public macro Rule<A: Tips.RuleInput, B: Tips.RuleInput>(_ a: A, _ b: B, _ body: (A.Value, B.Value) -> Bool) -> Tips.Rule = #externalMacro(module: "TipKitMacros", type: "RuleMacro")
@freestanding(expression) public macro Rule<A: Tips.RuleInput, B: Tips.RuleInput, C: Tips.RuleInput>(_ a: A, _ b: B, _ c: C, _ body: (A.Value, B.Value, C.Value) -> Bool) -> Tips.Rule = #externalMacro(module: "TipKitMacros", type: "RuleMacro")

/// Shows one of several tips at a time.
@Observable public final class TipGroup: @unchecked Sendable {
  public enum Priority: Sendable { case firstAvailable, ordered }
  @resultBuilder public enum Builder {
    public static func buildExpression(_ one: any Tip) -> [any Tip] { [one] }
    public static func buildExpression(_ some: [any Tip]) -> [any Tip] { some }
    public static func buildBlock(_ parts: [any Tip]...) -> [any Tip] { parts.flatMap { $0 } }
    public static func buildOptional(_ part: [any Tip]?) -> [any Tip] { part ?? [] }
    public static func buildEither(first: [any Tip]) -> [any Tip] { first }
    public static func buildEither(second: [any Tip]) -> [any Tip] { second }
  }
  public private(set) var currentTip: (any Tip)?
  @ObservationIgnored private var watch: Task<Void, Never>?
  public init(_ priority: Priority = .firstAvailable, @Builder _ tips: () -> [any Tip]) {
    let tips = tips()
    let pick: @Sendable () -> Int? = {
      for (index, tip) in tips.enumerated() {
        switch tip.status {
        case .available: return index
        case .invalidated: continue
        case .pending: if priority == .ordered { return nil }
        }
      }
      return nil
    }
    currentTip = pick().map { tips[$0] }
    let updates = Store.shared.updates(pick)
    watch = Task { @MainActor [weak self] in for await index in updates { self?.currentTip = index.map { tips[$0] } } }
  }
  deinit { watch?.cancel() }
}
