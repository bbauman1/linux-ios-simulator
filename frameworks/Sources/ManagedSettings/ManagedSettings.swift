// Apple's ManagedSettings. What an app sets is kept under the store's name, also after the app is closed, and every store
// of that name sees it. There are no other apps on the simulated phone, so nothing is shielded.
@_exported import Foundation
@_exported import Combine

open class ManagedSettingsStore: ObservableObject, @unchecked Sendable {
  /// What one store holds.
  struct Settings: Codable {
    var account = AccountSettings(), cellular = CellularSettings(), dateAndTime = DateAndTimeSettings()
    var passcode = PasscodeSettings(), shield = ShieldSettings(), siri = SiriSettings(), appStore = AppStoreSettings()
    var application = ApplicationSettings(), gameCenter = GameCenterSettings(), media = MediaSettings()
    var safari = SafariSettings(), webContent = WebContentSettings()
  }
  /// The stores of the app by name, in its defaults.
  enum Kept {
    static let key = "simulator.ManagedSettings", lock = NSRecursiveLock()
    nonisolated(unsafe) static var stores: [String: Settings] = UserDefaults.standard.data(forKey: key)
      .flatMap { try? JSONDecoder().decode([String: Settings].self, from: $0) } ?? [:]
    static func change(_ edit: (inout [String: Settings]) -> Void) {
      lock.withLock {
        edit(&stores)
        if stores.isEmpty { UserDefaults.standard.removeObject(forKey: key) }
        else if let data = try? JSONEncoder().encode(stores) { UserDefaults.standard.set(data, forKey: key) }
      }
    }
    static func all() -> [String: Settings] { lock.withLock { stores } }
  }
  private let name: Name
  public required init() { name = .default; update() }
  public init(named name: Name) { self.name = name; update() }

  private func read<T>(_ path: KeyPath<Settings, T>) -> T { (Kept.all()[name.rawValue] ?? Settings())[keyPath: path] }
  private func write<T>(_ path: WritableKeyPath<Settings, T>, _ value: T) {
    objectWillChange.send()
    Kept.change { $0[name.rawValue, default: Settings()][keyPath: path] = value }
    update()
  }
  public var account: AccountSettings { get { read(\.account) } set { write(\.account, newValue) } }
  public var cellular: CellularSettings { get { read(\.cellular) } set { write(\.cellular, newValue) } }
  public var dateAndTime: DateAndTimeSettings { get { read(\.dateAndTime) } set { write(\.dateAndTime, newValue) } }
  public var passcode: PasscodeSettings { get { read(\.passcode) } set { write(\.passcode, newValue) } }
  public var shield: ShieldSettings { get { read(\.shield) } set { write(\.shield, newValue) } }
  public var siri: SiriSettings { get { read(\.siri) } set { write(\.siri, newValue) } }
  public var appStore: AppStoreSettings { get { read(\.appStore) } set { write(\.appStore, newValue) } }
  public var application: ApplicationSettings { get { read(\.application) } set { write(\.application, newValue) } }
  public var gameCenter: GameCenterSettings { get { read(\.gameCenter) } set { write(\.gameCenter, newValue) } }
  public var media: MediaSettings { get { read(\.media) } set { write(\.media, newValue) } }
  public var safari: SafariSettings { get { read(\.safari) } set { write(\.safari, newValue) } }
  public var webContent: WebContentSettings { get { read(\.webContent) } set { write(\.webContent, newValue) } }

  // The strictest of what all of the app's stores ask for.
  @Published public private(set) var effectiveMaximumMovieRating = 1000
  @Published public private(set) var effectiveMaximumTVShowRating = 1000
  @Published public private(set) var effectiveDenyExplicitContent = false
  private func update() {
    let all = Kept.all().values.map(\.media)
    effectiveMaximumMovieRating = all.compactMap(\.maximumMovieRating).min() ?? 1000
    effectiveMaximumTVShowRating = all.compactMap(\.maximumTVShowRating).min() ?? 1000
    effectiveDenyExplicitContent = all.contains { $0.denyExplicitContent == true }
  }

  /// Whether anything is set in this store.
  public var isActive: Bool { Kept.all()[name.rawValue] != nil }
  public static var stores: Set<Name> { Set(Kept.all().keys.map { Name(rawValue: $0) }) }
  public func clearAllSettings() {
    objectWillChange.send()
    Kept.change { $0[name.rawValue] = nil }
    update()
  }
  public func deleteStore() { clearAllSettings() }
  public static func deleteStores(_ names: Set<Name>) { Kept.change { stores in for name in names { stores[name.rawValue] = nil } } }
  // Tokens never run out here.
  public static func refresh(_ tokens: inout [ActivityCategoryToken]) throws {}
  public static func refresh(_ tokens: inout [ApplicationToken]) throws {}
  public static func refresh(_ tokens: inout [WebDomainToken]) throws {}
}
public protocol ManagedSettingsGroup {
}
public struct AccountSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var lockAccounts: Bool? = nil
  public static var lockAccounts: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct CellularSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var lockAppCellularData: Bool? = nil
  public static var lockAppCellularData: SettingMetadata<Bool> { .init(false) }
  public var lockCellularPlan: Bool? = nil
  public static var lockCellularPlan: SettingMetadata<Bool> { .init(false) }
  public var lockESIM: Bool? = nil
  public static var lockESIM: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct DateAndTimeSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var requireAutomaticDateAndTime: Bool? = nil
  public static var requireAutomaticDateAndTime: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct PasscodeSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var lockPasscode: Bool? = nil
  public static var lockPasscode: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct ShieldSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var applications: Set<ApplicationToken>? = nil
  public static var applications: SettingMetadata<Set<ApplicationToken>> { .init([]) }
  public var webDomains: Set<WebDomainToken>? = nil
  public static var webDomains: SettingMetadata<Set<WebDomainToken>> { .init([]) }
  public var applicationCategories: ShieldSettings.ActivityCategoryPolicy<Application>? = nil
  public static var applicationCategories: SettingMetadata<ShieldSettings.ActivityCategoryPolicy<Application>> { .init(.none) }
  public var webDomainCategories: ShieldSettings.ActivityCategoryPolicy<WebDomain>? = nil
  public static var webDomainCategories: SettingMetadata<ShieldSettings.ActivityCategoryPolicy<WebDomain>> { .init(.none) }
  init() {}
}
extension ShieldSettings { public enum ActivityCategoryPolicy<Activity>: Codable, Sendable, Equatable {
  case none
  case all(except: Set<Token<Activity>> = [])
  case specific(Set<ActivityCategoryToken>, except: Set<Token<Activity>> = [])
} }
public struct SiriSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var denySiri: Bool? = nil
  public static var denySiri: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct AppStoreSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var denyInAppPurchases: Bool? = nil
  public static var denyInAppPurchases: SettingMetadata<Bool> { .init(false) }
  public var maximumRating: Int? = nil
  public static var maximumRating: BoundedSettingMetadata<Int> { .init(0...1000) }
  public var requirePasswordForPurchases: Bool? = nil
  public static var requirePasswordForPurchases: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct ApplicationSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var blockedApplications: Set<Application>? = nil
  public static var blockedApplications: SettingMetadata<Set<Application>> { .init([]) }
  public var denyAppInstallation: Bool? = nil
  public static var denyAppInstallation: SettingMetadata<Bool> { .init(false) }
  public var denyAppRemoval: Bool? = nil
  public static var denyAppRemoval: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct GameCenterSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var denyMultiplayerGaming: Bool? = nil
  public static var denyMultiplayerGaming: SettingMetadata<Bool> { .init(false) }
  public var denyAddingFriends: Bool? = nil
  public static var denyAddingFriends: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct MediaSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var maximumMovieRating: Int? = nil
  public var maximumTVShowRating: Int? = nil
  public static var maximumMovieRating: BoundedSettingMetadata<Int> { .init(0...1000) }
  public static var maximumTVShowRating: BoundedSettingMetadata<Int> { .init(0...1000) }
  public var denyExplicitContent: Bool? = nil
  public static var denyExplicitContent: SettingMetadata<Bool> { .init(false) }
  public var denyMusicService: Bool? = nil
  public static var denyMusicService: SettingMetadata<Bool> { .init(false) }
  public var denyBookstoreErotica: Bool? = nil
  public static var denyBookstoreErotica: SettingMetadata<Bool> { .init(false) }
  init() {}
}
public struct SafariSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var cookiePolicy: SafariSettings.CookiePolicy? = nil
  public static var cookiePolicy: SettingMetadata<SafariSettings.CookiePolicy> { .init(.always) }
  public var denyAutoFill: Bool? = nil
  public static var denyAutoFill: SettingMetadata<Bool> { .init(false) }
  init() {}
}
extension SafariSettings { public enum CookiePolicy: Int, Codable, Sendable {
  case always
  case currentWebsite
  case never
  case visitedWebsites
} }
public struct WebContentSettings: ManagedSettingsGroup, Codable, @unchecked Sendable {
  public var blockedByFilter: WebContentSettings.FilterPolicy? = nil
  public static var blockedByFilter: SettingMetadata<WebContentSettings.FilterPolicy> { .init(.none) }
  init() {}
}
extension WebContentSettings { public enum FilterPolicy: Codable, Sendable, Equatable {
  case all(except: Set<WebDomain> = [])
  case auto(Set<WebDomain>, except: Set<WebDomain> = [])
  case none
  case specific(Set<WebDomain>)
} }
public struct BoundedSettingMetadata<Value: Comparable>: @unchecked Sendable {
  public let bounds: ClosedRange<Value>, defaultValue: Value
  init(_ bounds: ClosedRange<Value>) { self.bounds = bounds; defaultValue = bounds.upperBound }
}
public struct SettingMetadata<Value>: @unchecked Sendable {
  public let defaultValue: Value
  init(_ value: Value) { defaultValue = value }
}
extension ManagedSettingsStore { public struct Name: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = Name(rawValue: "default")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension ManagedSettingsStore { public struct TokenExpiryMessage: NotificationCenter.AsyncMessage, Sendable {
  public typealias Subject = ManagedSettingsStore
  public static var name: Notification.Name { Notification.Name("ManagedSettingsStoreTokenExpiry") }
  init() {}
} }
public enum ShieldAction: Int, Sendable {
  case primaryButtonPressed
  case secondaryButtonPressed
  case firstSecondarySubmenuItemPressed
  case secondSecondarySubmenuItemPressed
  case thirdSecondarySubmenuItemPressed
}
open class ShieldActionDelegate: NSObject, @unchecked Sendable {
  open func handle(action: ShieldAction, for b: ApplicationToken, completionHandler: @escaping (ShieldActionResponse) -> Void) { completionHandler(.none) }
  open func handle(action: ShieldAction, for b: ActivityCategoryToken, completionHandler: @escaping (ShieldActionResponse) -> Void) { completionHandler(.none) }
  open func handle(action: ShieldAction, for b: WebDomainToken, completionHandler: @escaping (ShieldActionResponse) -> Void) { completionHandler(.none) }
  open func handle(action: ShieldAction, for b: ApplicationToken) async -> ShieldActionResponse { await withCheckedContinuation { (done: CheckedContinuation<ShieldActionResponse, Never>) in handle(action: action, for: b, completionHandler: { x in done.resume(returning: x) }) } }
  open func handle(action: ShieldAction, for b: ActivityCategoryToken) async -> ShieldActionResponse { await withCheckedContinuation { (done: CheckedContinuation<ShieldActionResponse, Never>) in handle(action: action, for: b, completionHandler: { x in done.resume(returning: x) }) } }
  open func handle(action: ShieldAction, for b: WebDomainToken) async -> ShieldActionResponse { await withCheckedContinuation { (done: CheckedContinuation<ShieldActionResponse, Never>) in handle(action: action, for: b, completionHandler: { x in done.resume(returning: x) }) } }
}
public enum ShieldActionResponse: Int, Sendable {
  case close
  case `defer`
  case none
  case openParentalControlsApp
}

/// Stands for an app, a category or a website without saying which.
public struct Token<T>: @unchecked Sendable, Hashable, Codable {
  private let data: Data
  /// For FamilyControls: the token of an app's identifier, a category's name or a website.
  public init(_sim identifier: String) { data = Data(identifier.utf8) }
  public var _sim: String { String(decoding: data, as: UTF8.self) }
}
public struct Application: Hashable, Codable, @unchecked Sendable {
  public let bundleIdentifier: String?, token: ApplicationToken?, localizedDisplayName: String?
  public init(bundleIdentifier: String) { self.bundleIdentifier = bundleIdentifier; token = nil; localizedDisplayName = nil }
  public init(token: ApplicationToken) { bundleIdentifier = nil; self.token = token; localizedDisplayName = nil }
}
public typealias ApplicationToken = Token<Application>
public struct ActivityCategory: Hashable, Codable, @unchecked Sendable {
  public let localizedDisplayName: String?, token: ActivityCategoryToken?
  public init(token: ActivityCategoryToken) { localizedDisplayName = nil; self.token = token }
}
public typealias ActivityCategoryToken = Token<ActivityCategory>
public struct WebDomain: Hashable, Codable, @unchecked Sendable {
  public let domain: String?, token: WebDomainToken?
  public init(domain: String) { self.domain = domain; token = nil }
  public init(token: WebDomainToken) { domain = nil; self.token = token }
}
public typealias WebDomainToken = Token<WebDomain>
