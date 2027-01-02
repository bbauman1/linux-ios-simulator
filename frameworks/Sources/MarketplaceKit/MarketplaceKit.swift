// The names of Apple's MarketplaceKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
@_exported import UIKit
@_exported import CoreGraphics
import LocalAuthentication

func _missing<T>(_ what: String = #function) -> T { fatalError("MarketplaceKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AppLibrary: NSObject, @unchecked Sendable {
  public static let current: AppLibrary = AppLibrary()
  open var installingApps: Set<AppLibrary.App> = []
  open var isLoading: Bool = false
  open var installedApps: Set<AppLibrary.App> = []
  open var maximumAllowedAgeRating: Int = 0
  open var searchTerritory: String? = nil
  open var catalogRegion: String? = nil
  open func didAuthenticate(account: String) async {  }
  open func requestAppInstallation(_ a: AppLibrary.InstallationRequest) async throws { throw _unavailable() }
  open func requestAppInstallationFromBrowser(for a: URL, referrer: URL) async throws { throw _unavailable() }
  open func requestInlineAppInstallation(_ a: AppLibrary.InstallationRequest, subjectToken: String? = nil) async throws { throw _unavailable() }
  open func app(forAppleItemID: AppleItemID) -> AppLibrary.App { AppLibrary.App() }
  open func currentAgeExceptionRequests() async throws -> [AppLibrary.ExceptionRequest] { throw _unavailable() }
  open func setSearchTerritory(_ a: String?) async {  }
  open func requestAppUpdate(_ a: AppLibrary.InstallationRequest) async throws { throw _unavailable() }
  open func requestLicenseRenewal(appleItemIDs: [UInt64]) async throws { throw _unavailable() }
  open func requestAppInstallation(for a: URL, account: String, installVerificationToken: String) async throws { throw _unavailable() }
  open func requestAppUpdate(for a: URL, account: String, installVerificationToken: String) async throws { throw _unavailable() }
}
extension AppLibrary { open class App: NSObject, @unchecked Sendable, Identifiable {
  open var installedMetadata: AppLibrary.App.Metadata? = nil
  open var installation: AppLibrary.App.Installation? = nil
  open var isInstalled: Bool = false
  open var isInstalling: Bool = false
  open var isUpdating: Bool = false
  open var installationError: MarketplaceKitError? = nil
  open func presentAgeExceptionApproveInPersonSheet() async throws { throw _unavailable() }
  open func requestDeletion(in a: UIWindowScene) async throws { throw _unavailable() }
} }
extension AppLibrary.App { public struct Metadata: @unchecked Sendable {
  public var account: String? = nil
  public var appleVersionID: AppleVersionID = 0
  public var shortVersion: String = ""
  public var version: String = ""
  init() {}
} }
extension AppLibrary.App { public struct Installation: @unchecked Sendable {
  private var _progress: Progress?; public var progress: Progress { get { _progress ?? Progress(totalUnitCount: 0) } set { _progress = newValue } }
  init() {}
} }
extension AppLibrary { public struct InstallationRequest: @unchecked Sendable {
  public var account: String = ""
  public var alternativeDistributionPackageURL: URL = URL(fileURLWithPath: "/")
  public var appShareURL: URL? = nil
  public var installVerificationToken: String = ""
  public init(alternativeDistributionPackageURL: URL, account: String, installVerificationToken: String) { self.alternativeDistributionPackageURL = alternativeDistributionPackageURL; self.account = account; self.installVerificationToken = installVerificationToken }
  init() {}
} }
extension AppLibrary { public struct ExceptionRequest: @unchecked Sendable, Codable {
  public var appleItemID: AppleItemID = 0
  public var status: AppLibrary.ExceptionRequest.Status = .approved
  init() {}
} }
extension AppLibrary.ExceptionRequest { public enum Status: String, Sendable, Codable {
  case approved
  case declined
  case pending
} }
public struct AppVersion: @unchecked Sendable {
  public var appleItemID: AppleItemID = 0
  public var appleVersionID: UInt64 = 0
  public init(appleItemID: AppleItemID, appleVersionID: UInt64) { self.appleItemID = appleItemID; self.appleVersionID = appleVersionID }
  init() {}
}
public struct AutomaticUpdate: @unchecked Sendable {
  public var account: String = ""
  public var alternativeDistributionPackage: URL = URL(fileURLWithPath: "/")
  public var appShareURL: URL? = nil
  public var appleItemID: AppleItemID = 0
  public var installVerificationToken: String = ""
  public init(appleItemID: AppleItemID, alternativeDistributionPackage: URL, account: String, installVerificationToken: String) { self.appleItemID = appleItemID; self.alternativeDistributionPackage = alternativeDistributionPackage; self.account = account; self.installVerificationToken = installVerificationToken }
  init() {}
}
public struct InstallRequirements: @unchecked Sendable, Codable {
  public var ageRatingRank: Int? = nil
  public var expectedInstallSize: UInt64? = nil
  public var minimumSystemVersion: String? = nil
  public var requiredDeviceCapabilities: Set<String>? = nil
  public init() {  }
  public func satisfiedByDevice() -> Bool { false }
}
public typealias AppleItemID = UInt64
public typealias AppleVersionID = UInt64
public struct RequestAppDeletionAction: @unchecked Sendable {
  init() {}
  public func callAsFunction(_ a: AppLibrary.App) async throws { throw _unavailable() }
}
public protocol MarketplaceAppExtension {
  func additionalHeaders(for a: URLRequest, account: String) async -> [String : String]
  func automaticUpdates(for a: [AppVersion]) async throws -> [AutomaticUpdate]
  func availableAppVersions(forAppleItemIDs: [AppleItemID]) async -> [AppVersion]
  func requestFailed(response: HTTPURLResponse) async -> Bool
}
extension MarketplaceAppExtension {
  public func additionalHeaders(for a: URLRequest, account: String) async -> [String : String] { [:] }
  public func automaticUpdates(for a: [AppVersion]) async throws -> [AutomaticUpdate] { throw _unavailable() }
  public func availableAppVersions(forAppleItemIDs: [AppleItemID]) async -> [AppVersion] { [] }
  public func requestFailed(response: HTTPURLResponse) async -> Bool { false }
}
@preconcurrency @MainActor open class ActionButton: UIView {
  private var _action: ActionButton.Action?; open var action: ActionButton.Action { get { _action ?? _missing() } set { _action = newValue } }
  open var borderColor: UIColor = .clear
  open var borderWidth: CGFloat = 0
  open var cornerRadius: CGFloat = 0
  open var fontSize: CGFloat = 0
  open var imageName: String? = nil
  open var imagePlacement: ActionButton.ButtonImagePlacement = .bottom
  open var isEnabled: Bool = false
  open var isHighlighted: Bool = false
  open var label: String = ""
  open var size: CGSize = .zero
  public convenience init(action: ActionButton.Action) { self.init(); self.action = action }
}
extension ActionButton { public enum Action: Sendable {
  case batchInstall(BatchInstallConfiguration)
  case delete(AppleItemID)
  case install(InstallConfiguration)
  case launch(AppleItemID)
} }
extension ActionButton { public enum ButtonImagePlacement: String, Sendable {
  case bottom
  case leading
  case top
  case trailing
} }
public struct InstallMetadata: @unchecked Sendable {
  public var appleItemID: AppleItemID = 0
  public var alternativeDistributionPackage: URL = URL(fileURLWithPath: "/")
  public var appShareURL: URL? = nil
  public var isUpdate: Bool = false
  public var account: String = ""
  public var requestAgeException: Bool = false
  public init(account: String, appleItemID: AppleItemID, alternativeDistributionPackage: URL, isUpdate: Bool) { self.account = account; self.appleItemID = appleItemID; self.alternativeDistributionPackage = alternativeDistributionPackage; self.isUpdate = isUpdate }
  public init(account: String, appleItemID: AppleItemID, alternativeDistributionPackage: URL, isUpdate: Bool, appShareURL: URL? = nil, requestAgeException: Bool) { self.account = account; self.appleItemID = appleItemID; self.alternativeDistributionPackage = alternativeDistributionPackage; self.isUpdate = isUpdate; self.appShareURL = appShareURL; self.requestAgeException = requestAgeException }
  init() {}
}
public struct InstallConfiguration: @unchecked Sendable {
  private var _confirmInstall: (() async -> InstallConfirmationResult)?; public var confirmInstall: () async -> InstallConfirmationResult { get { _confirmInstall ?? _missing() } set { _confirmInstall = newValue } }
  private var _install: InstallMetadata?; public var install: InstallMetadata { get { _install ?? InstallMetadata() } set { _install = newValue } }
  public init(install: InstallMetadata, confirmInstall: @escaping () async -> InstallConfirmationResult) { self.install = install; self.confirmInstall = confirmInstall }
  init() {}
}
public enum InstallConfirmationResult: Sendable {
  case cancel
  case confirmed(installVerificationToken: String, authenticationContext: LAContext?)
}
public struct BatchInstallConfiguration: @unchecked Sendable {
  private var _confirmInstall: (() async -> BatchInstallConfirmationResult)?; public var confirmInstall: () async -> BatchInstallConfirmationResult { get { _confirmInstall ?? _missing() } set { _confirmInstall = newValue } }
  public var installs: [InstallMetadata] = []
  public init(installs: [InstallMetadata], confirmInstall: @escaping () async -> BatchInstallConfirmationResult) { self.installs = installs; self.confirmInstall = confirmInstall }
  init() {}
}
public enum BatchInstallConfirmationResult: Sendable {
  case cancel
  case confirmed(installVerificationTokens: [AppleItemID : String], authenticationContext: LAContext?)
}
public enum MarketplaceDisplayOption: Sendable, Codable {
  case authentication(account: String)
  case productPage(appleItemID: AppleItemID, appleVersionID: AppleVersionID?)
  case searchResults(query: String)
}
public protocol MarketplaceSceneDelegate: NSObjectProtocol {
  func scene(_ a: UIWindowScene, askedToDisplay: MarketplaceDisplayOption)
}
extension MarketplaceSceneDelegate {
  public func scene(_ a: UIWindowScene, askedToDisplay: MarketplaceDisplayOption) {  }
}
public enum AppDistributor: Sendable {
  case appStore
  case marketplace(String)
  case other
  case testFlight
  case web
  public static var current: AppDistributor { .appStore }
  public static var eligibilityRegion: String? { nil }
}
public enum TransactionReporting: Sendable {
  public static func token(for a: TransactionReporting.TokenType) async throws -> String { throw _unavailable() }
}
extension TransactionReporting { public struct TokenType: RawRepresentable, Hashable, @unchecked Sendable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var coreTechnology: TransactionReporting.TokenType { var it = TokenType(); it._which = "coreTechnology"; return it }
  init() {}
} }
public enum MarketplaceKitError: Swift.Error, Sendable, Codable {
  case minimumPlatformVersionNotSatisfied(String)
  case missingCapabilities([String])
  case noSupportedVariant
  case unsupportedPlatform
  case insufficientStorageSpace(Measurement<UnitInformationStorage>)
  case appNotInstalled
  case installationOfMarketplaceDenied
  case installationRestricted
  case mismatchedInstallType
  case missingInstallVerificationToken
  case invalidAlternativeDistributionPackageSignature
  case invalidAlternativeDistributionPackageURL
  case invalidLicense
  case invalidManifest
  case invalidURL
  case ageRatingExceptionNotNeeded
  case missingAgeRatingExceptionRequest
  case ratingRestricted
  case cancelled
  case featureUnavailable
  case networkError
  case oauthTokenError
  case unknown
}
public protocol MarketplaceExtension {
  func additionalHeaders(for a: URLRequest, account: String) -> [String : String]?
  func automaticUpdates(for a: [AppVersion]) async throws -> [AutomaticUpdate]
  func availableAppVersions(forAppleItemIDs: [AppleItemID]) -> [AppVersion]?
  func requestFailed(with: HTTPURLResponse) -> Bool
}
extension MarketplaceExtension {
  public func additionalHeaders(for a: URLRequest, account: String) -> [String : String]? { nil }
  public func automaticUpdates(for a: [AppVersion]) async throws -> [AutomaticUpdate] { throw _unavailable() }
  public func availableAppVersions(forAppleItemIDs: [AppleItemID]) -> [AppVersion]? { nil }
  public func requestFailed(with: HTTPURLResponse) -> Bool { false }
}
public protocol MarketplaceExtensionConfiguration {
}
public let MarketplaceKitURIScheme: String = "marketplace-kit"
