// The names of Apple's ManagedSettings, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ManagedSettings: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ManagedSettingsStore: NSObject, @unchecked Sendable {
  private var _account: AccountSettings?; open var account: AccountSettings { get { if let it = _account { return it }; let it: AccountSettings = AccountSettings(); _account = it; return it } set { _account = newValue } }
  private var _cellular: CellularSettings?; open var cellular: CellularSettings { get { if let it = _cellular { return it }; let it: CellularSettings = CellularSettings(); _cellular = it; return it } set { _cellular = newValue } }
  private var _dateAndTime: DateAndTimeSettings?; open var dateAndTime: DateAndTimeSettings { get { if let it = _dateAndTime { return it }; let it: DateAndTimeSettings = DateAndTimeSettings(); _dateAndTime = it; return it } set { _dateAndTime = newValue } }
  private var _passcode: PasscodeSettings?; open var passcode: PasscodeSettings { get { if let it = _passcode { return it }; let it: PasscodeSettings = PasscodeSettings(); _passcode = it; return it } set { _passcode = newValue } }
  private var _shield: ShieldSettings?; open var shield: ShieldSettings { get { if let it = _shield { return it }; let it: ShieldSettings = ShieldSettings(); _shield = it; return it } set { _shield = newValue } }
  private var _siri: SiriSettings?; open var siri: SiriSettings { get { if let it = _siri { return it }; let it: SiriSettings = SiriSettings(); _siri = it; return it } set { _siri = newValue } }
  private var _appStore: AppStoreSettings?; open var appStore: AppStoreSettings { get { if let it = _appStore { return it }; let it: AppStoreSettings = AppStoreSettings(); _appStore = it; return it } set { _appStore = newValue } }
  private var _application: ApplicationSettings?; open var application: ApplicationSettings { get { if let it = _application { return it }; let it: ApplicationSettings = ApplicationSettings(); _application = it; return it } set { _application = newValue } }
  open var effectiveMaximumMovieRating: Int = 0
  open var effectiveMaximumTVShowRating: Int = 0
  private var _gameCenter: GameCenterSettings?; open var gameCenter: GameCenterSettings { get { if let it = _gameCenter { return it }; let it: GameCenterSettings = GameCenterSettings(); _gameCenter = it; return it } set { _gameCenter = newValue } }
  private var _media: MediaSettings?; open var media: MediaSettings { get { if let it = _media { return it }; let it: MediaSettings = MediaSettings(); _media = it; return it } set { _media = newValue } }
  private var _safari: SafariSettings?; open var safari: SafariSettings { get { if let it = _safari { return it }; let it: SafariSettings = SafariSettings(); _safari = it; return it } set { _safari = newValue } }
  private var _webContent: WebContentSettings?; open var webContent: WebContentSettings { get { if let it = _webContent { return it }; let it: WebContentSettings = WebContentSettings(); _webContent = it; return it } set { _webContent = newValue } }
  open var effectiveDenyExplicitContent: Bool = false
  open var isActive: Bool = false
  public static var stores: Set<ManagedSettingsStore.Name> { [] }
  public convenience init(named: ManagedSettingsStore.Name) { self.init() }
  open func clearAllSettings() {  }
  open func deleteStore() {  }
  public static func deleteStores(_ a: Set<ManagedSettingsStore.Name>) {  }
  public static func refresh(_ a: inout [ActivityCategoryToken]) throws { throw _unavailable() }
  public static func refresh(_ a: inout [ApplicationToken]) throws { throw _unavailable() }
  public static func refresh(_ a: inout [WebDomainToken]) throws { throw _unavailable() }
}
public protocol ManagedSettingsGroup {
}
public struct AccountSettings: @unchecked Sendable {
  public var lockAccounts: Bool? = nil
  public static var lockAccounts: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct CellularSettings: @unchecked Sendable {
  public var lockAppCellularData: Bool? = nil
  public static var lockAppCellularData: SettingMetadata<Bool> { _missing() }
  public var lockCellularPlan: Bool? = nil
  public static var lockCellularPlan: SettingMetadata<Bool> { _missing() }
  public var lockESIM: Bool? = nil
  public static var lockESIM: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct DateAndTimeSettings: @unchecked Sendable {
  public var requireAutomaticDateAndTime: Bool? = nil
  public static var requireAutomaticDateAndTime: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct PasscodeSettings: @unchecked Sendable {
  public var lockPasscode: Bool? = nil
  public static var lockPasscode: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct ShieldSettings: @unchecked Sendable {
  public var applications: Set<ApplicationToken>? = nil
  public static var applications: SettingMetadata<Set<ApplicationToken>> { _missing() }
  public var webDomains: Set<WebDomainToken>? = nil
  public static var webDomains: SettingMetadata<Set<WebDomainToken>> { _missing() }
  public var applicationCategories: ShieldSettings.ActivityCategoryPolicy<Application>? = nil
  public static var applicationCategories: SettingMetadata<ShieldSettings.ActivityCategoryPolicy<Application>> { _missing() }
  public var webDomainCategories: ShieldSettings.ActivityCategoryPolicy<WebDomain>? = nil
  public static var webDomainCategories: SettingMetadata<ShieldSettings.ActivityCategoryPolicy<WebDomain>> { _missing() }
  init() {}
}
extension ShieldSettings { public enum ActivityCategoryPolicy<Activity>: Sendable, Equatable {
  case none
  case all(except: Set<Token<Activity>> = [])
  case specific(Set<ActivityCategoryToken>, except: Set<Token<Activity>> = [])
} }
public struct SiriSettings: @unchecked Sendable {
  public var denySiri: Bool? = nil
  public static var denySiri: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct AppStoreSettings: @unchecked Sendable {
  public var denyInAppPurchases: Bool? = nil
  public static var denyInAppPurchases: SettingMetadata<Bool> { _missing() }
  public var maximumRating: Int? = nil
  public static var maximumRating: BoundedSettingMetadata<Int> { _missing() }
  public var requirePasswordForPurchases: Bool? = nil
  public static var requirePasswordForPurchases: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct ApplicationSettings: @unchecked Sendable {
  public var blockedApplications: Set<Application>? = nil
  public static var blockedApplications: SettingMetadata<Set<Application>> { _missing() }
  public var denyAppInstallation: Bool? = nil
  public static var denyAppInstallation: SettingMetadata<Bool> { _missing() }
  public var denyAppRemoval: Bool? = nil
  public static var denyAppRemoval: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct GameCenterSettings: @unchecked Sendable {
  public var denyMultiplayerGaming: Bool? = nil
  public static var denyMultiplayerGaming: SettingMetadata<Bool> { _missing() }
  public var denyAddingFriends: Bool? = nil
  public static var denyAddingFriends: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct MediaSettings: @unchecked Sendable {
  public var maximumMovieRating: Int? = nil
  public var maximumTVShowRating: Int? = nil
  public static var maximumMovieRating: BoundedSettingMetadata<Int> { _missing() }
  public static var maximumTVShowRating: BoundedSettingMetadata<Int> { _missing() }
  public var denyExplicitContent: Bool? = nil
  public static var denyExplicitContent: SettingMetadata<Bool> { _missing() }
  public var denyMusicService: Bool? = nil
  public static var denyMusicService: SettingMetadata<Bool> { _missing() }
  public var denyBookstoreErotica: Bool? = nil
  public static var denyBookstoreErotica: SettingMetadata<Bool> { _missing() }
  init() {}
}
public struct SafariSettings: @unchecked Sendable {
  public var cookiePolicy: SafariSettings.CookiePolicy? = nil
  public static var cookiePolicy: SettingMetadata<SafariSettings.CookiePolicy> { _missing() }
  public var denyAutoFill: Bool? = nil
  public static var denyAutoFill: SettingMetadata<Bool> { _missing() }
  init() {}
}
extension SafariSettings { public enum CookiePolicy: Sendable {
  case always
  case currentWebsite
  case never
  case visitedWebsites
} }
public struct WebContentSettings: @unchecked Sendable {
  public var blockedByFilter: WebContentSettings.FilterPolicy? = nil
  public static var blockedByFilter: SettingMetadata<WebContentSettings.FilterPolicy> { _missing() }
  init() {}
}
extension WebContentSettings { public enum FilterPolicy: Sendable, Equatable {
  case all(except: Set<WebDomain> = [])
  case auto(Set<WebDomain>, except: Set<WebDomain> = [])
  case none
  case specific(Set<WebDomain>)
} }
public struct BoundedSettingMetadata<Value: Comparable>: @unchecked Sendable {
  private var _bounds: ClosedRange<Value>?; public var bounds: ClosedRange<Value> { get { _bounds ?? _missing() } set { _bounds = newValue } }
  private var _defaultValue: Value?; public var defaultValue: Value { get { _defaultValue ?? _missing() } set { _defaultValue = newValue } }
  init() {}
}
public struct SettingMetadata<Value>: @unchecked Sendable {
  private var _defaultValue: Value?; public var defaultValue: Value { get { _defaultValue ?? _missing() } set { _defaultValue = newValue } }
  init() {}
}
extension ManagedSettingsStore { public struct Name: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = Name(rawValue: "default")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension ManagedSettingsStore { public struct TokenExpiryMessage: @unchecked Sendable {
  init() {}
} }
public enum ShieldAction: Sendable {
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
public enum ShieldActionResponse: Sendable {
  case close
  case `defer`
  case none
  case openParentalControlsApp
}
public struct Token<T>: @unchecked Sendable, Hashable, Codable {
  init() {}
}
public struct Application: Hashable, Codable, @unchecked Sendable {
  public var bundleIdentifier: String? = nil
  public var token: ApplicationToken? = nil
  public var localizedDisplayName: String? = nil
  public init(bundleIdentifier: String) { self.bundleIdentifier = bundleIdentifier }
  public init(token: ApplicationToken) { self.token = token }
  init() {}
}
public typealias ApplicationToken = Token<Application>
public struct ActivityCategory: Hashable, Codable, @unchecked Sendable {
  public var localizedDisplayName: String? = nil
  public var token: ActivityCategoryToken? = nil
  public init(token: ActivityCategoryToken) { self.token = token }
  init() {}
}
public typealias ActivityCategoryToken = Token<ActivityCategory>
public struct WebDomain: Hashable, Codable, @unchecked Sendable {
  public var domain: String? = nil
  public var token: WebDomainToken? = nil
  public init(domain: String) { self.domain = domain }
  public init(token: WebDomainToken) { self.token = token }
  init() {}
}
public typealias WebDomainToken = Token<WebDomain>
