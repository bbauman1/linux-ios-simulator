// The names of Apple's ManagedAppDistribution, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
@_exported import CoreGraphics
import AppIntents

func _missing<T>(_ what: String = #function) -> T { fatalError("ManagedAppDistribution: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ManagedApp: @unchecked Sendable {
  public var name: String = ""
  public var subtitle: String? = nil
  public var description: String? = nil
  public var fileSize: Measurement<UnitInformationStorage>? = nil
  private var _platform: Platform?; public var platform: Platform { get { _platform ?? ManagedApp.Platform() } set { _platform = newValue } }
  public var requirements: String? = nil
  public var languages: [Locale.Language] = []
  public var metadataLanguage: Locale.Language? = nil
  public var seller: String? = nil
  public var developerWebsite: URL? = nil
  public var genres: [String] = []
  public var contentRating: String? = nil
  public var privacyPolicy: URL? = nil
  public var copyright: String? = nil
  public var licenseAgreement: URL? = nil
  public var version: String? = nil
  public var releaseNotes: String? = nil
  public var releaseDate: Date? = nil
  public var licenseAgreementText: AttributedString? = nil
  init() {}
  public func iconURL(fitting: CGSize) -> URL? { nil }
  public func screenshotURLs(fitting: CGSize) -> [URL] { [] }
}
extension ManagedApp { public struct Platform: @unchecked Sendable {
  private var _which = ""
  public static var iOS: ManagedApp.Platform { var it = Platform(); it._which = "iOS"; return it }
  public static var macOS: ManagedApp.Platform { var it = Platform(); it._which = "macOS"; return it }
  public static var visionOS: ManagedApp.Platform { var it = Platform(); it._which = "visionOS"; return it }
  init() {}
} }
open class ManagedAppLibrary: NSObject, @unchecked Sendable {
  private var _availableApps: ManagedAppLibrary.ManagedApps?; open var availableApps: ManagedAppLibrary.ManagedApps { get { if let it = _availableApps { return it }; let it: ManagedAppLibrary.ManagedApps = ManagedAppLibrary.ManagedApps(); _availableApps = it; return it } set { _availableApps = newValue } }
  public static let currentDistributor: ManagedAppLibrary = ManagedAppLibrary()
}
extension ManagedAppLibrary { public struct ManagedApps: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
public struct Platform: @unchecked Sendable {
  private var _which = ""
  public static var iOS: Platform { var it = Platform(); it._which = "iOS"; return it }
  public static var macOS: Platform { var it = Platform(); it._which = "macOS"; return it }
  public static var visionOS: Platform { var it = Platform(); it._which = "visionOS"; return it }
  init() {}
}
public struct ManagedAppView: @unchecked Sendable {
  public init(app: ManagedApp) {  }
  init() {}
}
public struct ManagedContentView: @unchecked Sendable {
  init() {}
}
public struct ManagedContentOfferState: @unchecked Sendable {
  private var _which = ""
  public static var installed: ManagedContentOfferState { var it = ManagedContentOfferState(); it._which = "installed"; return it }
  public static var notInstalled: ManagedContentOfferState { var it = ManagedContentOfferState(); it._which = "notInstalled"; return it }
  public static var neverInstalled: ManagedContentOfferState { var it = ManagedContentOfferState(); it._which = "neverInstalled"; return it }
  public static var noninteractive: ManagedContentOfferState { var it = ManagedContentOfferState(); it._which = "noninteractive"; return it }
  init() {}
  public static func custom(title: String) -> ManagedContentOfferState { ManagedContentOfferState() }
  public static func installing(progress: Double? = nil) -> ManagedContentOfferState { ManagedContentOfferState() }
}
public struct ManagedContentStyle: @unchecked Sendable {
  private var _which = ""
  public static var automatic: ManagedContentStyle { var it = ManagedContentStyle(); it._which = "automatic"; return it }
  public static var compact: ManagedContentStyle { var it = ManagedContentStyle(); it._which = "compact"; return it }
  public static var header: ManagedContentStyle { var it = ManagedContentStyle(); it._which = "header"; return it }
  public static var vertical: ManagedContentStyle { var it = ManagedContentStyle(); it._which = "vertical"; return it }
  init() {}
}
public enum ManagedAppDistributionError: Swift.Error, Sendable, Codable, LocalizedError {
  case deviceNotManaged
  case networkError
  case unrecoverableError
  case unsupportedPlatform
  case appNotManaged
  case licenseNotFound
  public var errorDescription: String? { nil }
  public var failureReason: String? { nil }
  public var recoveryOptions: [String] { [] }
  public var recoverySuggestion: String? { nil }
  public var localizedStringResource: LocalizedStringResource { _missing() }
  public var helpAnchor: String? { nil }
  public func attemptRecovery(optionIndex: Int) -> Bool { false }
  public func attemptRecovery(optionIndex: Int, resultHandler: @escaping (Bool) -> Void) { resultHandler(false) }
}
open class ManagedPackageLibrary: NSObject, @unchecked Sendable {
  private var _availablePackages: ManagedPackageLibrary.ManagedPackages?; open var availablePackages: ManagedPackageLibrary.ManagedPackages { get { if let it = _availablePackages { return it }; let it: ManagedPackageLibrary.ManagedPackages = ManagedPackageLibrary.ManagedPackages(); _availablePackages = it; return it } set { _availablePackages = newValue } }
  public static let currentDistributor: ManagedPackageLibrary = ManagedPackageLibrary()
}
extension ManagedPackageLibrary { public struct ManagedPackages: AsyncSequence, @unchecked Sendable {
  public typealias Element = Never
  public struct AsyncIterator: AsyncIteratorProtocol { public mutating func next() async -> Never? { nil } }
  public func makeAsyncIterator() -> AsyncIterator { AsyncIterator() }
  init() {}
} }
public struct ManagedPackage: @unchecked Sendable {
  public var name: String = ""
  public var subtitle: String? = nil
  init() {}
}
public struct ManagedPackageView: @unchecked Sendable {
  public init(package: ManagedPackage) {  }
  init() {}
}
extension View { @MainActor @preconcurrency public func managedContentStyle(_ style: ManagedContentStyle) -> some View { self } }
