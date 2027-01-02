// The names of Apple's AppMigrationKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AppMigrationKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol AppMigrationExtension {
  var appContainer: MigrationDataContainer { get }
}
public struct MigrationDataContainer: @unchecked Sendable {
  public var bundleIdentifier: String = ""
  public var containerRootDirectory: URL = URL(fileURLWithPath: "/")
  public var applicationSupportDirectory: URL = URL(fileURLWithPath: "/")
  public var documentsDirectory: URL = URL(fileURLWithPath: "/")
  init() {}
}
public protocol ResourcesExportingWithOptions {
  func exportResources(to: ResourcesArchiver, request: MigrationRequestWithOptions<Self.OptionsType>) async throws
  var resourcesSizeEstimate: Int { get }
  var resourcesVersion: String { get }
  var resourcesCompressible: Bool { get }
  associatedtype OptionsType
}
extension ResourcesExportingWithOptions {
  public func exportResources(to: ResourcesArchiver, request: MigrationRequestWithOptions<Self.OptionsType>) async throws { throw _unavailable() }
  public var resourcesSizeEstimate: Int { 0 }
  public var resourcesVersion: String { "" }
  public var resourcesCompressible: Bool { false }
}
open class ResourcesArchiver: NSObject, @unchecked Sendable {
  open func appendItem(at: URL, pathInArchive: String? = nil) async throws { throw _unavailable() }
}
public struct MigrationRequestWithOptions<OptionsType>: @unchecked Sendable {
  private var _destinationPlatform: MigrationPlatform?; public var destinationPlatform: MigrationPlatform { get { _destinationPlatform ?? MigrationPlatform() } set { _destinationPlatform = newValue } }
  init() {}
}
public struct MigrationPlatform: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var android: MigrationPlatform { var it = MigrationPlatform(); it._which = "android"; return it }
  public init(_ a: String) {  }
  init() {}
}
public enum MigrationDefaultSupportedOptions: Sendable, CaseIterable {
}
// typealias MigrationRequest
public protocol ResourcesExporting {
}
public protocol ResourcesImporting {
  func importResources(at: URL, request: ResourcesImportRequest) async throws
  var resourcesImportProgress: Progress { get }
}
extension ResourcesImporting {
  public func importResources(at: URL, request: ResourcesImportRequest) async throws { throw _unavailable() }
}
public struct ResourcesImportRequest: @unchecked Sendable {
  private var _sourceAppIdentifier: MigrationAppIdentifier?; public var sourceAppIdentifier: MigrationAppIdentifier { get { _sourceAppIdentifier ?? MigrationAppIdentifier() } set { _sourceAppIdentifier = newValue } }
  public var sourceVersion: String = ""
  public init(sourceAppIdentifier: MigrationAppIdentifier, sourceVersion: String) { self.sourceAppIdentifier = sourceAppIdentifier; self.sourceVersion = sourceVersion }
  init() {}
}
public struct MigrationAppIdentifier: @unchecked Sendable, Codable {
  private var _storeIdentifier: MigrationAppIdentifier.StoreIdentifier?; public var storeIdentifier: MigrationAppIdentifier.StoreIdentifier { get { _storeIdentifier ?? MigrationAppIdentifier.StoreIdentifier() } set { _storeIdentifier = newValue } }
  public var bundleIdentifier: String = ""
  private var _platform: MigrationPlatform?; public var platform: MigrationPlatform { get { _platform ?? MigrationPlatform() } set { _platform = newValue } }
  public init(storeIdentifier: MigrationAppIdentifier.StoreIdentifier, bundleIdentifier: String, platform: MigrationPlatform) { self.storeIdentifier = storeIdentifier; self.bundleIdentifier = bundleIdentifier; self.platform = platform }
  init() {}
}
extension MigrationAppIdentifier { public struct StoreIdentifier: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public var rawValue: String { _which }
  public init(rawValue: String) { _which = rawValue }
  private var _which = ""
  public static var googlePlay: MigrationAppIdentifier.StoreIdentifier { var it = StoreIdentifier(); it._which = "googlePlay"; return it }
  public init(_ a: String) {  }
  init() {}
} }
public enum MigrationStatus: Sendable {
  case success
  case failure(any Error)
  public static var importStatus: MigrationStatus? { nil }
  public static func clearImportStatus() {  }
}
open class AppMigrationTester: NSObject, @unchecked Sendable {
  private var _exportController: AppMigrationTester.AppExportController?; open var exportController: AppMigrationTester.AppExportController { get { if let it = _exportController { return it }; let it: AppMigrationTester.AppExportController = AppMigrationTester.AppExportController(); _exportController = it; return it } set { _exportController = newValue } }
  private var _importController: AppMigrationTester.AppImportController?; open var importController: AppMigrationTester.AppImportController { get { if let it = _importController { return it }; let it: AppMigrationTester.AppImportController = AppMigrationTester.AppImportController(); _importController = it; return it } set { _importController = newValue } }
  public convenience init(platform: MigrationPlatform) async throws { self.init() }
}
extension AppMigrationTester { open class AppExportController: NSObject, @unchecked Sendable {
  open func exportResources<SupportedOptions>(request: MigrationRequestWithOptions<SupportedOptions>? = nil, progress: Progress? = nil) async throws -> AppMigrationTester.ResourcesExportResult { throw _unavailable() }
} }
extension AppMigrationTester { public struct ResourcesExportResult: @unchecked Sendable {
  public var extractedResourcesURL: URL = URL(fileURLWithPath: "/")
  private var _exportProperties: AppMigrationTester.DeviceToDeviceExportProperties?; public var exportProperties: AppMigrationTester.DeviceToDeviceExportProperties { get { _exportProperties ?? AppMigrationTester.DeviceToDeviceExportProperties() } set { _exportProperties = newValue } }
  init() {}
} }
extension AppMigrationTester { public struct DeviceToDeviceExportProperties: @unchecked Sendable {
  public var uncompressedBytes: Int = 0
  public var compressedBytes: Int? = nil
  public var sizeEstimate: Int = 0
  public var version: String = ""
  init() {}
} }
extension AppMigrationTester { open class AppImportController: NSObject, @unchecked Sendable {
  open func importResources(from: URL, importRequest: ResourcesImportRequest? = nil, progress: Progress? = nil) async throws { throw _unavailable() }
  open func registerImportCompletion(with: MigrationStatus) async throws { throw _unavailable() }
} }
