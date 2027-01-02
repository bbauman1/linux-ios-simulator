// The names of Apple's BackgroundAssets, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
import System

func _missing<T>(_ what: String = #function) -> T { fatalError("BackgroundAssets: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AssetPack: Hashable, @unchecked Sendable {
  public var id: String = ""
  public var version: Int = 0
  public var userInfo: Data? = nil
  public var language: Locale.Language? = nil
  public var downloadSize: Int = 0
  init() {}
  public func download(for a: BAContentRequest? = nil) -> BADownload { BADownload() }
}
extension AssetPack { public struct Status: @unchecked Sendable {
  private var _which = ""
  public static var downloadAvailable: AssetPack.Status { var it = Status(); it._which = "downloadAvailable"; return it }
  public static var downloading: AssetPack.Status { var it = Status(); it._which = "downloading"; return it }
  public static var downloaded: AssetPack.Status { var it = Status(); it._which = "downloaded"; return it }
  public static var upToDate: AssetPack.Status { var it = Status(); it._which = "upToDate"; return it }
  public static var outOfDate: AssetPack.Status { var it = Status(); it._which = "outOfDate"; return it }
  public static var obsolete: AssetPack.Status { var it = Status(); it._which = "obsolete"; return it }
  public static var updateAvailable: AssetPack.Status { var it = Status(); it._which = "updateAvailable"; return it }
  init() {}
} }
open class AssetPackManager: NSObject, @unchecked Sendable {
  public static let shared: AssetPackManager = AssetPackManager()
  public var statusUpdates: some Sendable & AsyncSequence<AssetPackManager.DownloadStatusUpdate, Never> { AsyncStream<AssetPackManager.DownloadStatusUpdate> { $0.finish() } }
  private var _manifest: AssetPackManifest?; open var manifest: AssetPackManifest { get { if let it = _manifest { return it }; let it: AssetPackManifest = AssetPackManifest(); _manifest = it; return it } set { _manifest = newValue } }
  open var allAssetPacks: Set<AssetPack> = []
  open var locallyAvailableLanguages: [Locale.Language] = []
  open var resolvedLanguage: Locale.Language? = nil
  open func statusUpdates(forAssetPackWithID: String) -> some Sendable & AsyncSequence<AssetPackManager.DownloadStatusUpdate, Never> { AsyncStream<AssetPackManager.DownloadStatusUpdate> { $0.finish() } }
  open func assetPack(withID: String) async throws -> AssetPack { throw _unavailable() }
  open func contents(at: FilePath, searchingInAssetPackWithID: String? = nil, options: Data.ReadingOptions) throws -> Data { throw _unavailable() }
  open func contents(at: FilePath, asLocalizedFor: Locale.Language, options: Data.ReadingOptions) throws -> Data { throw _unavailable() }
  open func descriptor(for a: FilePath, searchingInAssetPackWithID: String? = nil) throws -> FileDescriptor { throw _unavailable() }
  open func descriptor(for a: FilePath, asLocalizedFor: Locale.Language) throws -> FileDescriptor { throw _unavailable() }
  open func url(for a: FilePath) throws -> URL { throw _unavailable() }
  open func url(for a: FilePath, asLocalizedFor: Locale.Language) throws -> URL { throw _unavailable() }
  open func checkForUpdates() async throws -> (updatingIDs: Set<String>, removedIDs: Set<String>) { throw _unavailable() }
  open func ensureLocalAvailability(of: AssetPack, requireLatestVersion: Bool) async throws { throw _unavailable() }
  open func ensureLocalAvailability(of: Set<AssetPack>, requireLatestVersions: Bool) async throws { throw _unavailable() }
  open func assetPackIsAvailableLocally(withID: String) -> Bool { false }
  open func status(relativeTo: AssetPack) async throws -> AssetPack.Status { throw _unavailable() }
  open func localStatus(ofAssetPackWithID: String) async -> AssetPack.Status { AssetPack.Status() }
  open func remove(assetPackWithID: String) async throws { throw _unavailable() }
  open func status(ofAssetPackWithID: String) async throws -> AssetPack.Status { throw _unavailable() }
  open func ensureLocalAvailability(of: AssetPack) async throws { throw _unavailable() }
  open func reconcilePreferredLanguages() async throws { throw _unavailable() }
  open func localSize(ofAssetPackWithID: String, calculationMethod: SizeCalculationMethod) async throws -> Int64 { throw _unavailable() }
  open func localVersion(ofAssetPackWithID: String) throws -> Int { throw _unavailable() }
}
extension AssetPackManager { public enum DownloadStatusUpdate: Sendable {
  case began(AssetPack)
  case downloading(AssetPack, Progress)
  case paused(AssetPack)
  case finished(AssetPack)
  case failed(AssetPack, any Error)
} }
public struct AssetPackManifest: @unchecked Sendable {
  public var assetPacks: Set<AssetPack> = []
  public var localizedAssetPacks: Set<AssetPack> = []
  public var primaryLanguage: Locale.Language? = nil
  public var availableLanguages: [Locale.Language] = []
  public var resolvedLanguage: Locale.Language? = nil
  public init(contentsOf: URL, appGroupID: String) throws {  }
  public init(from: Data, appGroupID: String) throws {  }
  init() {}
  public func allDownloads(for a: BAContentRequest? = nil) -> Set<BADownload> { [] }
  public func assetPack(withID: String) -> AssetPack? { nil }
  public func localizedAssetPacks(for a: Locale.Language) -> Set<AssetPack> { [] }
}
extension AssetPackManifest { public struct DecodingConfiguration: @unchecked Sendable {
  init() {}
} }
extension AssetPackManager { public struct LocalAvailabilityError: Swift.Error, @unchecked Sendable {
  public var successes: Set<AssetPack> = []
  public var failures: [AssetPack : any Error] = [:]
  init() {}
} }
public protocol ManagedDownloaderExtension {
  func shouldDownload(_ a: AssetPack) -> Bool
}
extension ManagedDownloaderExtension {
  public func shouldDownload(_ a: AssetPack) -> Bool { false }
}
open class BADownloadManager: NSObject, @unchecked Sendable {
  public static let shared: BADownloadManager = BADownloadManager()
  open weak var delegate: (any BADownloadManagerDelegate)? = nil
  open func scheduleDownload(_ a: BADownload) throws { throw _unavailable() }
  open func startForegroundDownload(_ a: BADownload) throws { throw _unavailable() }
  open func cancel(_ a: BADownload) throws { throw _unavailable() }
  open func fetchCurrentDownloads() throws -> [BADownload] { throw _unavailable() }
  open func fetchCurrentDownloads(completionHandler: @escaping ([BADownload], (any Error)?) -> Void) { completionHandler([], _unavailable()) }
  open func withExclusiveControl(_ a: @escaping (Bool, (any Error)?) -> Void) { a(false, _unavailable()) }
  open func withExclusiveControl(beforeDate: Date, perform: @escaping (Bool, (any Error)?) -> Void) {  }
  @discardableResult open func withExclusiveControl<ReturnType>(_ a: @escaping () throws -> ReturnType) async throws -> ReturnType { throw _unavailable() }
  @discardableResult open func withExclusiveControl<ReturnType>(before: Date, _ b: @escaping () throws -> ReturnType) async throws -> ReturnType { throw _unavailable() }
  open func fetchCurrentDownloads() async throws -> [BADownload] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[BADownload], any Error>) in fetchCurrentDownloads(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
public protocol BADownloadManagerDelegate: NSObjectProtocol {
  func downloadDidBegin(_ a: BADownload)
  func download(_ a: BADownload, didReceive: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void)
  func download(_ a: BADownload, didWriteBytes: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64)
  func downloadDidPause(_ a: BADownload)
  func download(_ a: BADownload, finishedWithFileURL: URL)
  func download(_ a: BADownload, failedWithError: any Error)
}
extension BADownloadManagerDelegate {
  public func downloadDidBegin(_ a: BADownload) {  }
  public func download(_ a: BADownload, didReceive: URLAuthenticationChallenge, completionHandler: @escaping (URLSession.AuthChallengeDisposition, URLCredential?) -> Void) {  }
  public func download(_ a: BADownload, didWriteBytes: Int64, totalBytesWritten: Int64, totalBytesExpectedToWrite: Int64) {  }
  public func downloadDidPause(_ a: BADownload) {  }
  public func download(_ a: BADownload, finishedWithFileURL: URL) {  }
  public func download(_ a: BADownload, failedWithError: any Error) {  }
}
public protocol BADownloaderExtension {
  func backgroundDownload(_ a: BADownload, didReceive: URLAuthenticationChallenge) async -> (URLSession.AuthChallengeDisposition, URLCredential?)
  func backgroundDownload(_ a: BADownload, finishedWithFileURL: URL)
  func backgroundDownload(_ a: BADownload, failedWithError: any Error)
  func downloads(for a: BAContentRequest, manifestURL: URL, extensionInfo: BAAppExtensionInfo) -> Set<BADownload>
  func extensionWillTerminate()
}
extension BADownloaderExtension {
  public func backgroundDownload(_ a: BADownload, finishedWithFileURL: URL) {  }
  public func backgroundDownload(_ a: BADownload, failedWithError: any Error) {  }
  public func downloads(for a: BAContentRequest, manifestURL: URL, extensionInfo: BAAppExtensionInfo) -> Set<BADownload> { [] }
  public func extensionWillTerminate() {  }
}
public enum BAContentRequest: Int, Sendable {
  case install = 1
  case periodic = 3
  case update = 2
  case languageChange = 4
}
open class BAAppExtensionInfo: NSObject, @unchecked Sendable {
  open var restrictedEssentialDownloadSizeRemaining: Int? = nil
  open var restrictedDownloadSizeRemaining: Int? = nil
}
public protocol BADownloaderExtensionConfiguration {
}
open class BAURLDownload: BADownload, @unchecked Sendable {
  public convenience init(identifier: String, request: URLRequest, essential: Bool, fileSize: Int, applicationGroupIdentifier: String, priority: BADownload.Priority) { self.init() }
  public convenience init(identifier: String, request: URLRequest, fileSize: Int, applicationGroupIdentifier: String) { self.init() }
  public convenience init(identifier: String, request: URLRequest, applicationGroupIdentifier: String) { self.init() }
  public convenience init(identifier: String, request: URLRequest, applicationGroupIdentifier: String, priority: BADownload.Priority) { self.init() }
}
open class BADownload: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var uniqueIdentifier: String = ""
  open var isEssential: Bool = false
  open var priority: BADownload.Priority = []
  open var state: BADownload.State = .created
  open func removingEssential() -> Self { _missing("removingEssential") }
}
extension BADownload { public struct Priority: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let `default` = Priority(rawValue: 1 << 0)
  public static let min = Priority(rawValue: 1 << 1)
  public static let max = Priority(rawValue: 1 << 2)
  public init(_ rawValue: Int) { self.rawValue = rawValue }
} }
extension BADownload { public enum State: Int, Sendable {
  case created
  case waiting
  case downloading
  case finished
  case failed
} }
public enum ManagedBackgroundAssetsError: Swift.Error, Sendable {
  case assetPackNotFound(withID: String)
  case fileNotFound(at: FilePath)
}
public enum BAErrorCode: Int, Sendable {
  case callFromExtensionNotAllowed = 50
  case callFromInactiveProcessNotAllowed = 51
  case callerConnectionInvalid = 56
  case callerConnectionNotAccepted = 55
  case downloadAlreadyFailed = 103
  case downloadAlreadyScheduled = 100
  case downloadBackgroundActivityProhibited = 111
  case downloadEssentialDownloadNotPermitted = 109
  case downloadFailedToStart = 102
  case downloadInvalid = 0
  case downloadNotScheduled = 101
  case downloadWouldExceedAllowance = 112
  case sessionDownloadAllowanceExceeded = 204
  case sessionDownloadDisallowedByAllowance = 203
  case sessionDownloadDisallowedByDomain = 202
  case sessionDownloadNotPermittedBeforeAppLaunch = 206
  case downloadDoesNotExist = 113
}
public enum SizeCalculationMethod: Int, Sendable {
  case allocated = 1
  case logical = 0
}
public let BAErrorDomain: String = "BAErrorDomain"
