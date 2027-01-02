// The names of Apple's BrowserKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("BrowserKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class BEAvailability: NSObject, @unchecked Sendable {
  public static func isEligible(for a: BEAvailability.Context, completionHandler: @escaping (Bool, (any Error)?) -> Void) { completionHandler(false, _unavailable()) }
  @discardableResult public static func isEligible(for a: BEAvailability.Context) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in isEligible(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
}
extension BEAvailability { public enum Context: Int, Sendable {
  case webBrowser
} }
open class BEBrowserDataExportManager: NSObject, @unchecked Sendable {
  public static var exportTokenUserInfoKey: String { "" }
  public static var userActivityType: String { "" }
  public convenience init(scene: UIWindowScene) { self.init() }
  open func exportBrowserData(_ a: AsyncStream<BEBrowserData>) async throws { throw _unavailable() }
  open func requestExport(for a: BEExportMetadata, token: UUID? = nil, completionHandler: @escaping (BEExportOptions?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func requestExport(for a: BEExportMetadata, token: UUID? = nil) async throws -> BEExportOptions { try await withCheckedThrowingContinuation { (done: CheckedContinuation<BEExportOptions, any Error>) in requestExport(for: a, token: token, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class BEExportOptions: NSObject, @unchecked Sendable {
  open var dataTypes: BEExportOptions.DataTypes = []
  open var exportToFiles: Bool = false
  public convenience init(exportToFiles: Bool, dataTypes: BEExportOptions.DataTypes) { self.init(); self.exportToFiles = exportToFiles; self.dataTypes = dataTypes }
}
extension BEExportOptions { public struct DataTypes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let bookmarks = DataTypes(rawValue: 1 << 0)
  public static let extensions = DataTypes(rawValue: 1 << 1)
  public static let history = DataTypes(rawValue: 1 << 2)
  public static let readingList = DataTypes(rawValue: 1 << 3)
  public static let none = DataTypes(rawValue: 1 << 4)
} }
open class BEExportMetadata: NSObject, @unchecked Sendable {
  open var bookmarksCount: Int = 0
  open var extensionsCount: Int = 0
  open var historyCount: Int = 0
  open var readingListCount: Int = 0
  open var supportExportToFiles: Bool = false
  public convenience init(supportForExportToFiles: Bool, bookmarksCount: Int, readingListCount: Int, historyCount: Int, extensionsCount: Int) { self.init(); self.bookmarksCount = bookmarksCount; self.readingListCount = readingListCount; self.historyCount = historyCount; self.extensionsCount = extensionsCount }
}
open class BEBrowserDataImportManager: NSObject, @unchecked Sendable {
  public static var importTokenUserInfoKey: String { "" }
  public static var userActivityType: String { "" }
  public convenience init(scene: UIWindowScene? = nil) { self.init() }
  open func importBrowserData(token: UUID) -> AsyncThrowingStream<BEBrowserData, any Error> { _missing("importBrowserData") }
  open func requestImport(for a: BEImportMetadata, completionHandler: @escaping (BEImportOptions?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func requestImport(for a: BEImportMetadata) async throws -> BEImportOptions { try await withCheckedThrowingContinuation { (done: CheckedContinuation<BEImportOptions, any Error>) in requestImport(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class BEImportMetadata: NSObject, @unchecked Sendable {
  open var supportImportFromFiles: Bool = false
  public convenience init(supportForImportFromFiles: Bool) { self.init() }
}
open class BEImportOptions: NSObject, @unchecked Sendable {
  open var importFromFiles: Bool = false
  public convenience init(importFromFiles: Bool) { self.init(); self.importFromFiles = importFromFiles }
}
open class BEBrowserDataHistoryVisit: BEBrowserData, @unchecked Sendable {
  open var dateOfLastVisit: Date = Date(timeIntervalSince1970: 0)
  open var httpGet: Bool = false
  open var loadedSuccessfully: Bool = false
  open var title: String? = nil
  open var url: URL = URL(fileURLWithPath: "/")
  open var visitCount: Int = 0
  open var redirectDestinationDateOfVisit: Date? = nil
  open var redirectDestinationURL: URL? = nil
  open var redirectSourceDateOfVisit: Date? = nil
  open var redirectSourceURL: URL? = nil
  public convenience init(url: URL, dateOfLastVisit: Date, title: String? = nil, loadedSuccessfully: Bool, httpGet: Bool, redirectSourceURL: URL? = nil, redirectSourceDateOfVisit: Date? = nil, redirectDestinationURL: URL? = nil, redirectDestinationDateOfVisit: Date? = nil, visitCount: Int) { self.init(); self.url = url; self.dateOfLastVisit = dateOfLastVisit; self.title = title; self.loadedSuccessfully = loadedSuccessfully; self.httpGet = httpGet; self.redirectSourceURL = redirectSourceURL; self.redirectSourceDateOfVisit = redirectSourceDateOfVisit; self.redirectDestinationURL = redirectDestinationURL; self.redirectDestinationDateOfVisit = redirectDestinationDateOfVisit; self.visitCount = visitCount }
  public convenience init(URL: URL, dateOfLastVisit: Date, title: String? = nil, loadedSuccessfully: Bool, httpGet: Bool, redirectSourceURL: URL? = nil, redirectSourceDateOfVisit: Date? = nil, redirectDestinationURL: URL? = nil, redirectDestinationDateOfVisit: Date? = nil, visitCount: Int) { self.init(); self.dateOfLastVisit = dateOfLastVisit; self.title = title; self.loadedSuccessfully = loadedSuccessfully; self.httpGet = httpGet; self.redirectSourceURL = redirectSourceURL; self.redirectSourceDateOfVisit = redirectSourceDateOfVisit; self.redirectDestinationURL = redirectDestinationURL; self.redirectDestinationDateOfVisit = redirectDestinationDateOfVisit; self.visitCount = visitCount }
}
open class BEBrowserDataBookmark: BEBrowserData, @unchecked Sendable {
  open var identifier: String = ""
  open var isFolder: Bool = false
  open var title: String = ""
  open var url: URL? = nil
  open var parentIdentifier: String? = nil
  public convenience init(isFolder: Bool, title: String, identifier: String, url: URL? = nil, parentIdentifier: String? = nil) { self.init(); self.isFolder = isFolder; self.title = title; self.identifier = identifier; self.url = url; self.parentIdentifier = parentIdentifier }
  public convenience init(asFolder: Bool, title: String, identifier: String, url: URL? = nil, parentIdentifier: String? = nil) { self.init(); self.title = title; self.identifier = identifier; self.url = url; self.parentIdentifier = parentIdentifier }
}
open class BEBrowserDataReadingListItem: BEBrowserData, @unchecked Sendable {
  open var dateOfLastVisit: Date? = nil
  open var title: String = ""
  open var url: URL = URL(fileURLWithPath: "/")
  public convenience init(title: String, url: URL, dateOfLastVisit: Date? = nil) { self.init(); self.title = title; self.url = url; self.dateOfLastVisit = dateOfLastVisit }
}
open class BEBrowserDataExtension: BEBrowserData, @unchecked Sendable {
  open var developerName: String = ""
  open var displayName: String = ""
  open var identifier: String = ""
  open var storeIdentifier: String = ""
  public convenience init(displayName: String, developerName: String, identifier: String, storeIdentifier: String) { self.init(); self.displayName = displayName; self.developerName = developerName; self.identifier = identifier; self.storeIdentifier = storeIdentifier }
}
open class BEBrowserData: NSObject, @unchecked Sendable {
  open var sourceApplicationBundleIdentifier: String? = nil
  open var sourceApplicationLocalizedName: String? = nil
  public convenience init(sourceApplicationBundleIdentifier: String? = nil, sourceApplicationLocalizedName: String? = nil) { self.init(); self.sourceApplicationBundleIdentifier = sourceApplicationBundleIdentifier; self.sourceApplicationLocalizedName = sourceApplicationLocalizedName }
}
public struct BEBrowserDataExchangeError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.BrowserKit.BrowserDataExchangeError" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var export: BEBrowserDataExchangeError.Code { .export }
  public static var `import`: BEBrowserDataExchangeError.Code { .`import` }
  public static var unknown: BEBrowserDataExchangeError.Code { .unknown }
}
extension BEBrowserDataExchangeError { public enum Code: Int, Sendable {
  /// `catch BEBrowserDataExchangeError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? BEBrowserDataExchangeError)?.code == code }
  case export
  case `import`
  case unknown
} }
open class BEBrowserContentFilter: NSObject, @unchecked Sendable {
  open func evaluateURL(_ a: URL, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  @discardableResult open func evaluateURL(_ a: URL) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in evaluateURL(a, completionHandler: { x in done.resume(returning: x) }) } }
}
public let BEBrowserDataExchangeErrorDomain: String = "com.apple.BrowserKit.BrowserDataExchangeError"
