// The names of Apple's FileProvider, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import FoundationNetworking
@_exported import CoreGraphics
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("FileProvider: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol NSFileProviderReplicatedExtension: NSObjectProtocol, NSFileProviderEnumerating {
  func invalidate()
  @discardableResult func item(for a: NSFileProviderItemIdentifier, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) -> Progress
  @discardableResult func fetchContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion?, request: NSFileProviderRequest, completionHandler: @escaping (URL?, NSFileProviderItem?, (any Error)?) -> Void) -> Progress
  @discardableResult func createItem(basedOn: NSFileProviderItem, fields: NSFileProviderItemFields, contents: URL?, options: NSFileProviderCreateItemOptions, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, NSFileProviderItemFields, Bool, (any Error)?) -> Void) -> Progress
  @discardableResult func modifyItem(_ a: NSFileProviderItem, baseVersion: NSFileProviderItemVersion, changedFields: NSFileProviderItemFields, contents: URL?, options: NSFileProviderModifyItemOptions, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, NSFileProviderItemFields, Bool, (any Error)?) -> Void) -> Progress
  @discardableResult func deleteItem(identifier: NSFileProviderItemIdentifier, baseVersion: NSFileProviderItemVersion, options: NSFileProviderDeleteItemOptions, request: NSFileProviderRequest, completionHandler: @escaping ((any Error)?) -> Void) -> Progress
  func materializedItemsDidChange(completionHandler: @escaping () -> Void)
  func pendingItemsDidChange(completionHandler: @escaping () -> Void)
  func importDidFinish(completionHandler: @escaping () -> Void)
}
extension NSFileProviderReplicatedExtension {
  public func invalidate() {  }
  @discardableResult public func item(for a: NSFileProviderItemIdentifier, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) -> Progress { completionHandler(nil, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public func fetchContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion?, request: NSFileProviderRequest, completionHandler: @escaping (URL?, NSFileProviderItem?, (any Error)?) -> Void) -> Progress { completionHandler(nil, nil, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public func createItem(basedOn: NSFileProviderItem, fields: NSFileProviderItemFields, contents: URL?, options: NSFileProviderCreateItemOptions, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, NSFileProviderItemFields, Bool, (any Error)?) -> Void) -> Progress { completionHandler(nil, [], false, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public func modifyItem(_ a: NSFileProviderItem, baseVersion: NSFileProviderItemVersion, changedFields: NSFileProviderItemFields, contents: URL?, options: NSFileProviderModifyItemOptions, request: NSFileProviderRequest, completionHandler: @escaping (NSFileProviderItem?, NSFileProviderItemFields, Bool, (any Error)?) -> Void) -> Progress { completionHandler(nil, [], false, _unavailable()); return Progress(totalUnitCount: 0) }
  @discardableResult public func deleteItem(identifier: NSFileProviderItemIdentifier, baseVersion: NSFileProviderItemVersion, options: NSFileProviderDeleteItemOptions, request: NSFileProviderRequest, completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
  public func materializedItemsDidChange(completionHandler: @escaping () -> Void) { completionHandler() }
  public func pendingItemsDidChange(completionHandler: @escaping () -> Void) { completionHandler() }
  public func importDidFinish(completionHandler: @escaping () -> Void) { completionHandler() }
}
public struct NSFileProviderCreateItemOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let mayAlreadyExist = NSFileProviderCreateItemOptions(rawValue: 1 << 0)
  public static let deletionConflicted = NSFileProviderCreateItemOptions(rawValue: 1 << 1)
}
public struct NSFileProviderModifyItemOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let mayAlreadyExist = NSFileProviderModifyItemOptions(rawValue: 1 << 0)
  public static let failOnConflict = NSFileProviderModifyItemOptions(rawValue: 1 << 1)
  public static let isImmediateUploadRequestByPresentingApplication = NSFileProviderModifyItemOptions(rawValue: 1 << 2)
}
public struct NSFileProviderDeleteItemOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let recursive = NSFileProviderDeleteItemOptions(rawValue: 1 << 0)
}
public protocol NSFileProviderEnumerating: NSObjectProtocol {
  func enumerator(for a: NSFileProviderItemIdentifier, request: NSFileProviderRequest) throws -> any NSFileProviderEnumerator
}
extension NSFileProviderEnumerating {
  public func enumerator(for a: NSFileProviderItemIdentifier, request: NSFileProviderRequest) throws -> any NSFileProviderEnumerator { throw _unavailable() }
}
public protocol NSFileProviderIncrementalContentFetching: NSObjectProtocol {
  @discardableResult func fetchContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion?, usingExistingContentsAt: URL, existingVersion: NSFileProviderItemVersion, request: NSFileProviderRequest, completionHandler: @escaping (URL?, NSFileProviderItem?, (any Error)?) -> Void) -> Progress
}
extension NSFileProviderIncrementalContentFetching {
  @discardableResult public func fetchContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion?, usingExistingContentsAt: URL, existingVersion: NSFileProviderItemVersion, request: NSFileProviderRequest, completionHandler: @escaping (URL?, NSFileProviderItem?, (any Error)?) -> Void) -> Progress { completionHandler(nil, nil, _unavailable()); return Progress(totalUnitCount: 0) }
}
public protocol NSFileProviderPartialContentFetching: NSObjectProtocol {
  @discardableResult func fetchPartialContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion, request: NSFileProviderRequest, minimalRange: NSRange, aligningTo: Int, options: NSFileProviderFetchContentsOptions, completionHandler: @escaping (URL?, NSFileProviderItem?, NSRange, NSFileProviderMaterializationFlags, (any Error)?) -> Void) -> Progress
}
extension NSFileProviderPartialContentFetching {
  @discardableResult public func fetchPartialContents(for a: NSFileProviderItemIdentifier, version: NSFileProviderItemVersion, request: NSFileProviderRequest, minimalRange: NSRange, aligningTo: Int, options: NSFileProviderFetchContentsOptions, completionHandler: @escaping (URL?, NSFileProviderItem?, NSRange, NSFileProviderMaterializationFlags, (any Error)?) -> Void) -> Progress { completionHandler(nil, nil, NSRange(), [], _unavailable()); return Progress(totalUnitCount: 0) }
}
public struct NSFileProviderFetchContentsOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let strictVersioning = NSFileProviderFetchContentsOptions(rawValue: 1 << 0)
}
public struct NSFileProviderMaterializationFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let knownSparseRanges = NSFileProviderMaterializationFlags(rawValue: 1 << 0)
}
public protocol NSFileProviderServicing: NSObjectProtocol {
  @discardableResult func supportedServiceSources(for a: NSFileProviderItemIdentifier, completionHandler: @escaping ([any NSFileProviderServiceSource]?, (any Error)?) -> Void) -> Progress
}
extension NSFileProviderServicing {
  @discardableResult public func supportedServiceSources(for a: NSFileProviderItemIdentifier, completionHandler: @escaping ([any NSFileProviderServiceSource]?, (any Error)?) -> Void) -> Progress { completionHandler(nil, _unavailable()); return Progress(totalUnitCount: 0) }
}
public protocol NSFileProviderCustomAction: NSObjectProtocol {
  @discardableResult func performAction(identifier: NSFileProviderExtensionActionIdentifier, onItemsWithIdentifiers: [NSFileProviderItemIdentifier], completionHandler: @escaping ((any Error)?) -> Void) -> Progress
}
extension NSFileProviderCustomAction {
  @discardableResult public func performAction(identifier: NSFileProviderExtensionActionIdentifier, onItemsWithIdentifiers: [NSFileProviderItemIdentifier], completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
}
public struct NSFileProviderExtensionActionIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public protocol NSFileProviderThumbnailing: NSObjectProtocol {
  @discardableResult func fetchThumbnails(for a: [NSFileProviderItemIdentifier], requestedSize: CGSize, perThumbnailCompletionHandler: @escaping (NSFileProviderItemIdentifier, Data?, (any Error)?) -> Void, completionHandler: @escaping ((any Error)?) -> Void) -> Progress
}
extension NSFileProviderThumbnailing {
  @discardableResult public func fetchThumbnails(for a: [NSFileProviderItemIdentifier], requestedSize: CGSize, perThumbnailCompletionHandler: @escaping (NSFileProviderItemIdentifier, Data?, (any Error)?) -> Void, completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
}
public protocol NSFileProviderPendingSetEnumerator: NSFileProviderEnumerator {
  var domainVersion: NSFileProviderDomainVersion? { get }
  var refreshInterval: TimeInterval { get }
  var isMaximumSizeReached: Bool { get }
}
extension NSFileProviderPendingSetEnumerator {
  public var domainVersion: NSFileProviderDomainVersion? { nil }
  public var refreshInterval: TimeInterval { 0 }
  public var isMaximumSizeReached: Bool { false }
}
public struct NSFileProviderItemFields: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let filename = NSFileProviderItemFields(rawValue: 2)
  public static let contents = NSFileProviderItemFields(rawValue: 1)
  public static let parentItemIdentifier = NSFileProviderItemFields(rawValue: 1 << 2)
  public static let contentModificationDate = NSFileProviderItemFields(rawValue: 128)
  public static let creationDate = NSFileProviderItemFields(rawValue: 64)
  public static let lastUsedDate = NSFileProviderItemFields(rawValue: 8)
  public static let extendedAttributes = NSFileProviderItemFields(rawValue: 512)
  public static let fileSystemFlags = NSFileProviderItemFields(rawValue: 256)
  public static let tagData = NSFileProviderItemFields(rawValue: 16)
  public static let favoriteRank = NSFileProviderItemFields(rawValue: 32)
  public static let typeAndCreator = NSFileProviderItemFields(rawValue: 1 << 10)
}
open class NSFileProviderItemVersion: NSObject, @unchecked Sendable {
  public static var beforeFirstSyncComponent: Data { Data() }
  open var contentVersion: Data = Data()
  open var metadataVersion: Data = Data()
  public convenience init(contentVersion: Data, metadataVersion: Data) { self.init(); self.contentVersion = contentVersion; self.metadataVersion = metadataVersion }
}
open class NSFileProviderRequest: NSObject, @unchecked Sendable {
  open var domainVersion: NSFileProviderDomainVersion? = nil
  open var requestingExecutable: URL? = nil
  open var isFileViewerRequest: Bool = false
  open var isSystemRequest: Bool = false
}
public protocol NSFileProviderItemDecorating: NSObjectProtocol {
  var decorations: [NSFileProviderItemDecorationIdentifier]? { get }
}
extension NSFileProviderItemDecorating {
  public var decorations: [NSFileProviderItemDecorationIdentifier]? { nil }
}
public struct NSFileProviderItemDecorationIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
open class NSFileProviderDomainVersion: NSObject, @unchecked Sendable {
  open func next() -> NSFileProviderDomainVersion { NSFileProviderDomainVersion() }
}
public protocol NSFileProviderDomainState: NSObjectProtocol {
  var domainVersion: NSFileProviderDomainVersion { get }
  var userInfo: [AnyHashable : Any] { get }
}
extension NSFileProviderDomainState {
  public var userInfo: [AnyHashable : Any] { [:] }
}
public protocol NSFileProviderTestingChildrenEnumeration: NSFileProviderTestingOperation {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var side: NSFileProviderTestingOperationSide { get }
}
extension NSFileProviderTestingChildrenEnumeration {
  public var side: NSFileProviderTestingOperationSide { .disk }
}
public protocol NSFileProviderTestingCollisionResolution: NSFileProviderTestingOperation {
  var renamedItem: NSFileProviderItem { get }
  var side: NSFileProviderTestingOperationSide { get }
}
extension NSFileProviderTestingCollisionResolution {
  public var side: NSFileProviderTestingOperationSide { .disk }
}
public protocol NSFileProviderTestingContentFetch: NSFileProviderTestingOperation {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var side: NSFileProviderTestingOperationSide { get }
}
extension NSFileProviderTestingContentFetch {
  public var side: NSFileProviderTestingOperationSide { .disk }
}
public protocol NSFileProviderTestingCreation: NSFileProviderTestingOperation {
  var sourceItem: NSFileProviderItem { get }
  var targetSide: NSFileProviderTestingOperationSide { get }
  var domainVersion: NSFileProviderDomainVersion? { get }
}
extension NSFileProviderTestingCreation {
  public var targetSide: NSFileProviderTestingOperationSide { .disk }
  public var domainVersion: NSFileProviderDomainVersion? { nil }
}
public protocol NSFileProviderTestingDeletion: NSFileProviderTestingOperation {
  var sourceItemIdentifier: NSFileProviderItemIdentifier { get }
  var targetSide: NSFileProviderTestingOperationSide { get }
  var targetItemIdentifier: NSFileProviderItemIdentifier { get }
  var targetItemBaseVersion: NSFileProviderItemVersion { get }
  var domainVersion: NSFileProviderDomainVersion? { get }
}
extension NSFileProviderTestingDeletion {
  public var targetSide: NSFileProviderTestingOperationSide { .disk }
  public var domainVersion: NSFileProviderDomainVersion? { nil }
}
public protocol NSFileProviderTestingIngestion: NSFileProviderTestingOperation {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var item: NSFileProviderItem? { get }
  var side: NSFileProviderTestingOperationSide { get }
}
extension NSFileProviderTestingIngestion {
  public var item: NSFileProviderItem? { nil }
  public var side: NSFileProviderTestingOperationSide { .disk }
}
public protocol NSFileProviderTestingLookup: NSFileProviderTestingOperation {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var side: NSFileProviderTestingOperationSide { get }
}
extension NSFileProviderTestingLookup {
  public var side: NSFileProviderTestingOperationSide { .disk }
}
public protocol NSFileProviderTestingModification: NSFileProviderTestingOperation {
  var sourceItem: NSFileProviderItem { get }
  var changedFields: NSFileProviderItemFields { get }
  var targetSide: NSFileProviderTestingOperationSide { get }
  var targetItemIdentifier: NSFileProviderItemIdentifier { get }
  var targetItemBaseVersion: NSFileProviderItemVersion { get }
  var domainVersion: NSFileProviderDomainVersion? { get }
}
extension NSFileProviderTestingModification {
  public var changedFields: NSFileProviderItemFields { [] }
  public var targetSide: NSFileProviderTestingOperationSide { .disk }
  public var domainVersion: NSFileProviderDomainVersion? { nil }
}
public protocol NSFileProviderTestingOperation: NSObjectProtocol {
  var type: NSFileProviderTestingOperationType { get }
}
extension NSFileProviderTestingOperation {
  public var type: NSFileProviderTestingOperationType { .childrenEnumeration }
}
public protocol NSFileProviderUserInteractionSuppressing {
  func isInteractionSuppressed(forIdentifier: String) -> Bool
  func setInteractionSuppressed(_ a: Bool, forIdentifier: String)
}
extension NSFileProviderUserInteractionSuppressing {
  public func isInteractionSuppressed(forIdentifier: String) -> Bool { false }
  public func setInteractionSuppressed(_ a: Bool, forIdentifier: String) {  }
}
public enum NSFileProviderTestingOperationSide: UInt, Sendable {
  case disk
  case fileProvider
}
public enum NSFileProviderTestingOperationType: Int, Sendable {
  case childrenEnumeration = 6
  case collisionResolution = 7
  case contentFetch = 5
  case creation = 2
  case deletion = 4
  case ingestion = 0
  case lookup = 1
  case modification = 3
}
open class NSFileProviderExtension: NSObject, @unchecked Sendable {
  open var domain: NSFileProviderDomain? = nil
  open var documentStorageURL: URL = URL(fileURLWithPath: "/")
  open var providerIdentifier: String = ""
  open func persistentIdentifierForItem(at: URL) -> NSFileProviderItemIdentifier? { nil }
  open func urlForItem(withPersistentIdentifier: NSFileProviderItemIdentifier) -> URL? { nil }
  open func item(for a: NSFileProviderItemIdentifier) throws -> NSFileProviderItem { throw _unavailable() }
  open func enumerator(for a: NSFileProviderItemIdentifier) throws -> any NSFileProviderEnumerator { throw _unavailable() }
  open func itemChanged(at: URL) {  }
  open func providePlaceholder(at: URL, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func startProvidingItem(at: URL, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stopProvidingItem(at: URL) {  }
  open func createDirectory(withName: String, inParentItemIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func deleteItem(withIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func importDocument(at: URL, toParentItemIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func renameItem(withIdentifier: NSFileProviderItemIdentifier, toName: String, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func reparentItem(withIdentifier: NSFileProviderItemIdentifier, toParentItemWithIdentifier: NSFileProviderItemIdentifier, newName: String? = nil, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func setFavoriteRank(_ a: NSNumber?, forItemIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func setLastUsedDate(_ a: Date?, forItemIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func setTagData(_ a: Data?, forItemIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func trashItem(withIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func untrashItem(withIdentifier: NSFileProviderItemIdentifier, toParentItemIdentifier: NSFileProviderItemIdentifier? = nil, completionHandler: @escaping (NSFileProviderItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  @discardableResult open func fetchThumbnails(for a: [NSFileProviderItemIdentifier], requestedSize: CGSize, perThumbnailCompletionHandler: @escaping (NSFileProviderItemIdentifier, Data?, (any Error)?) -> Void, completionHandler: @escaping ((any Error)?) -> Void) -> Progress { completionHandler(_unavailable()); return Progress(totalUnitCount: 0) }
  open func supportedServiceSources(for a: NSFileProviderItemIdentifier) throws -> [any NSFileProviderServiceSource] { throw _unavailable() }
  public static func placeholderURL(for a: URL) -> URL { URL(fileURLWithPath: "/") }
  public static func writePlaceholder(at: URL, withMetadata: [URLResourceKey : Any]) throws { throw _unavailable() }
  open func providePlaceholder(at: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in providePlaceholder(at: at, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func startProvidingItem(at: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startProvidingItem(at: at, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func createDirectory(withName: String, inParentItemIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in createDirectory(withName: withName, inParentItemIdentifier: inParentItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func deleteItem(withIdentifier: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in deleteItem(withIdentifier: withIdentifier, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func importDocument(at: URL, toParentItemIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in importDocument(at: at, toParentItemIdentifier: toParentItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func renameItem(withIdentifier: NSFileProviderItemIdentifier, toName: String) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in renameItem(withIdentifier: withIdentifier, toName: toName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func reparentItem(withIdentifier: NSFileProviderItemIdentifier, toParentItemWithIdentifier: NSFileProviderItemIdentifier, newName: String? = nil) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in reparentItem(withIdentifier: withIdentifier, toParentItemWithIdentifier: toParentItemWithIdentifier, newName: newName, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func setFavoriteRank(_ a: NSNumber?, forItemIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in setFavoriteRank(a, forItemIdentifier: forItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func setLastUsedDate(_ a: Date?, forItemIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in setLastUsedDate(a, forItemIdentifier: forItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func setTagData(_ a: Data?, forItemIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in setTagData(a, forItemIdentifier: forItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func trashItem(withIdentifier: NSFileProviderItemIdentifier) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in trashItem(withIdentifier: withIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func untrashItem(withIdentifier: NSFileProviderItemIdentifier, toParentItemIdentifier: NSFileProviderItemIdentifier? = nil) async throws -> NSFileProviderItem { try await withCheckedThrowingContinuation { (done: CheckedContinuation<NSFileProviderItem, any Error>) in untrashItem(withIdentifier: withIdentifier, toParentItemIdentifier: toParentItemIdentifier, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public struct NSFileProviderItemIdentifier: RawRepresentable, Hashable, @unchecked Sendable, Codable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let rootContainer = NSFileProviderItemIdentifier(rawValue: "NSFileProviderRootContainerItemIdentifier")
  public static let workingSet = NSFileProviderItemIdentifier(rawValue: "NSFileProviderWorkingSetContainerItemIdentifier")
  public static let trashContainer = NSFileProviderItemIdentifier(rawValue: "NSFileProviderTrashContainerItemIdentifier")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public protocol NSFileProviderServiceSource: NSObjectProtocol {
  var isRestricted: Bool { get }
}
extension NSFileProviderServiceSource {
  public var isRestricted: Bool { false }
}
public protocol NSFileProviderEnumerator: NSObjectProtocol {
  func enumerateItems(for a: any NSFileProviderEnumerationObserver, startingAt: NSFileProviderPage)
  func enumerateChanges(for a: any NSFileProviderChangeObserver, from: NSFileProviderSyncAnchor)
  func currentSyncAnchor(completionHandler: @escaping (NSFileProviderSyncAnchor?) -> Void)
  func invalidate()
}
extension NSFileProviderEnumerator {
  public func enumerateItems(for a: any NSFileProviderEnumerationObserver, startingAt: NSFileProviderPage) {  }
  public func enumerateChanges(for a: any NSFileProviderChangeObserver, from: NSFileProviderSyncAnchor) {  }
  public func currentSyncAnchor(completionHandler: @escaping (NSFileProviderSyncAnchor?) -> Void) { completionHandler(nil) }
  public func invalidate() {  }
}
public protocol NSFileProviderEnumerationObserver: NSObjectProtocol {
  func didEnumerate(_ a: [any NSFileProviderItemProtocol])
  func finishEnumerating(upTo: NSFileProviderPage?)
  func finishEnumeratingWithError(_ a: any Error)
  var suggestedPageSize: Int { get }
}
extension NSFileProviderEnumerationObserver {
  public func didEnumerate(_ a: [any NSFileProviderItemProtocol]) {  }
  public func finishEnumerating(upTo: NSFileProviderPage?) {  }
  public func finishEnumeratingWithError(_ a: any Error) {  }
  public var suggestedPageSize: Int { 0 }
}
public struct NSFileProviderPage: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Data
  public init(rawValue: Data) { self.rawValue = rawValue }
  public static var initialPageSortedByName: NSData { _missing() }
  public static var initialPageSortedByDate: NSData { _missing() }
  public init(_ rawValue: Data) { self.rawValue = rawValue }
}
public protocol NSFileProviderChangeObserver: NSObjectProtocol {
  func didDeleteItems(withIdentifiers: [NSFileProviderItemIdentifier])
  func didUpdate(_ a: [any NSFileProviderItemProtocol])
  func finishEnumeratingChanges(upTo: NSFileProviderSyncAnchor, moreComing: Bool)
  func finishEnumeratingWithError(_ a: any Error)
  var suggestedBatchSize: Int { get }
}
extension NSFileProviderChangeObserver {
  public func didDeleteItems(withIdentifiers: [NSFileProviderItemIdentifier]) {  }
  public func didUpdate(_ a: [any NSFileProviderItemProtocol]) {  }
  public func finishEnumeratingChanges(upTo: NSFileProviderSyncAnchor, moreComing: Bool) {  }
  public func finishEnumeratingWithError(_ a: any Error) {  }
  public var suggestedBatchSize: Int { 0 }
}
public struct NSFileProviderSyncAnchor: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Data
  public init(rawValue: Data) { self.rawValue = rawValue }
  public init(_ rawValue: Data) { self.rawValue = rawValue }
}
open class NSFileProviderManager: NSObject, @unchecked Sendable {
  public static let `default`: NSFileProviderManager = NSFileProviderManager()
  open var documentStorageURL: URL = URL(fileURLWithPath: "/")
  open var providerIdentifier: String = ""
  public convenience init?(for a: NSFileProviderDomain) { self.init() }
  public convenience init?(forDomain: NSFileProviderDomain) { self.init() }
  open func getUserVisibleURL(for a: NSFileProviderItemIdentifier, completionHandler: @escaping (URL?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func getIdentifierForUserVisibleFile(at: URL, completionHandler: @escaping (NSFileProviderItemIdentifier?, NSFileProviderDomainIdentifier?, (any Error)?) -> Void) { completionHandler(nil, nil, _unavailable()) }
  open func reimportItems(below: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func evictItem(identifier: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func requestDownloadForItem(withIdentifier: NSFileProviderItemIdentifier, requestedRange: NSRange? = nil) async throws { throw _unavailable() }
  open func requestDownloadForItem(withIdentifier: NSFileProviderItemIdentifier, requestedRange: NSRange? = nil, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func requestModification(of: NSFileProviderItemFields, forItemWithIdentifier: NSFileProviderItemIdentifier, options: NSFileProviderModifyItemOptions = [], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func enumeratorForMaterializedItems() -> any NSFileProviderEnumerator { _missing("enumeratorForMaterializedItems") }
  open func enumeratorForPendingItems() -> any NSFileProviderPendingSetEnumerator { _missing("enumeratorForPendingItems") }
  public static func placeholderURL(for a: URL) -> URL { URL(fileURLWithPath: "/") }
  public static func writePlaceholder(at: URL, withMetadata: NSFileProviderItem) throws { throw _unavailable() }
  open func register(_ a: URLSessionTask, forItemWithIdentifier: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func signalEnumerator(for a: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func waitForChanges(below: NSFileProviderItemIdentifier, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func globalProgress(for a: Progress.FileOperationKind) -> Progress { Progress(totalUnitCount: 0) }
  public static func `import`(_ a: NSFileProviderDomain, fromDirectoryAt: URL, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func add(_ a: NSFileProviderDomain, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func getDomainsWithCompletionHandler(_ a: @escaping ([NSFileProviderDomain], (any Error)?) -> Void) { a([], _unavailable()) }
  public static func remove(_ a: NSFileProviderDomain, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public static func remove(_ a: NSFileProviderDomain, mode: NSFileProviderManager.DomainRemovalMode, completionHandler: @escaping (URL?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func removeAllDomains(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func disconnect(reason: String, options: NSFileProviderManager.DisconnectionOptions = [], completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func reconnect(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func waitForStabilization(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func temporaryDirectoryURL() throws -> URL { throw _unavailable() }
  open func claimKnownFolders(_ a: NSFileProviderKnownFolderLocations, localizedReason: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func releaseKnownFolders(_ a: NSFileProviderKnownFolders, localizedReason: String, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func stateDirectoryURL() throws -> URL { throw _unavailable() }
  public static func checkDomainsCanBeStoredOnVolume(at: URL) throws -> NSFileProviderManager.EligibilityResult { throw _unavailable() }
  open func listAvailableTestingOperations() throws -> [any NSFileProviderTestingOperation] { throw _unavailable() }
  open func run(_ a: [any NSFileProviderTestingOperation]) throws -> [AnyHashable : any Error] { throw _unavailable() }
  open func signalErrorResolved(_ a: any Error, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func requestDiagnosticCollection(for a: NSFileProviderItemIdentifier, errorReason: any Error, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func getUserVisibleURL(for a: NSFileProviderItemIdentifier) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in getUserVisibleURL(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getIdentifierForUserVisibleFile(at: URL) async throws -> (NSFileProviderItemIdentifier, NSFileProviderDomainIdentifier) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(NSFileProviderItemIdentifier, NSFileProviderDomainIdentifier), any Error>) in getIdentifierForUserVisibleFile(at: at, completionHandler: { x, y, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (x!, y!)) } }) } }
  open func reimportItems(below: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in reimportItems(below: below, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func evictItem(identifier: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in evictItem(identifier: identifier, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestModification(of: NSFileProviderItemFields, forItemWithIdentifier: NSFileProviderItemIdentifier, options: NSFileProviderModifyItemOptions = []) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestModification(of: of, forItemWithIdentifier: forItemWithIdentifier, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func register(_ a: URLSessionTask, forItemWithIdentifier: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in register(a, forItemWithIdentifier: forItemWithIdentifier, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func signalEnumerator(for a: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in signalEnumerator(for: a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func waitForChanges(below: NSFileProviderItemIdentifier) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in waitForChanges(below: below, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func `import`(_ a: NSFileProviderDomain, fromDirectoryAt: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in `import`(a, fromDirectoryAt: fromDirectoryAt, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func add(_ a: NSFileProviderDomain) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in add(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func getDomainsWithCompletionHandler() async throws -> [NSFileProviderDomain] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[NSFileProviderDomain], any Error>) in getDomainsWithCompletionHandler({ x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x) } }) } }
  public static func remove(_ a: NSFileProviderDomain) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in remove(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public static func remove(_ a: NSFileProviderDomain, mode: NSFileProviderManager.DomainRemovalMode) async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in remove(a, mode: mode, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func removeAllDomains() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in removeAllDomains(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func disconnect(reason: String, options: NSFileProviderManager.DisconnectionOptions = []) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in disconnect(reason: reason, options: options, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func reconnect() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in reconnect(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func waitForStabilization() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in waitForStabilization(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func claimKnownFolders(_ a: NSFileProviderKnownFolderLocations, localizedReason: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in claimKnownFolders(a, localizedReason: localizedReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func releaseKnownFolders(_ a: NSFileProviderKnownFolders, localizedReason: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in releaseKnownFolders(a, localizedReason: localizedReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func signalErrorResolved(_ a: any Error) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in signalErrorResolved(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestDiagnosticCollection(for a: NSFileProviderItemIdentifier, errorReason: any Error) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestDiagnosticCollection(for: a, errorReason: errorReason, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension NSFileProviderManager { public enum DomainRemovalMode: Int, Sendable {
  case removeAll
  case preserveDirtyUserData
  case preserveDownloadedUserData
} }
extension NSFileProviderManager { public struct DisconnectionOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let temporary = DisconnectionOptions(rawValue: 1 << 0)
} }
public struct NSFileProviderKnownFolders: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let desktop = NSFileProviderKnownFolders(rawValue: 1 << 0)
  public static let documents = NSFileProviderKnownFolders(rawValue: 1 << 1)
}
open class NSFileProviderKnownFolderLocations: NSObject, @unchecked Sendable {
  open var desktopLocation: NSFileProviderKnownFolderLocations.Location? = nil
  open var documentsLocation: NSFileProviderKnownFolderLocations.Location? = nil
  open var shouldCreateBinaryCompatibilitySymlink: Bool = false
}
extension NSFileProviderKnownFolderLocations { open class Location: NSObject, @unchecked Sendable {
  public convenience init(existingItemIdentifier: NSFileProviderItemIdentifier) { self.init() }
  public convenience init(parentItemIdentifier: NSFileProviderItemIdentifier, filename: String) { self.init() }
} }
public protocol NSFileProviderKnownFolderSupporting {
  func getKnownFolderLocations(_ a: NSFileProviderKnownFolders, completionHandler: @escaping (NSFileProviderKnownFolderLocations?, (any Error)?) -> Void)
}
extension NSFileProviderKnownFolderSupporting {
  public func getKnownFolderLocations(_ a: NSFileProviderKnownFolders, completionHandler: @escaping (NSFileProviderKnownFolderLocations?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
}
extension NSFileProviderManager { public enum EligibilityResult: Sendable {
  case eligible
  case ineligible(NSFileProviderVolumeUnsupportedReason)
} }
public struct NSFileProviderVolumeUnsupportedReason: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let unknown = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 0)
  public static let nonEncrypted = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 1)
  public static let readOnly = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 2)
  public static let network = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 3)
  public static let quarantined = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 4)
  public static let nonAPFS = NSFileProviderVolumeUnsupportedReason(rawValue: 1 << 5)
}
public protocol NSFileProviderExternalVolumeHandling {
  func shouldConnectExternalDomain(completionHandler: @escaping ((any Error)?) -> Void)
}
extension NSFileProviderExternalVolumeHandling {
  public func shouldConnectExternalDomain(completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
}
public typealias NSFileProviderItem = any NSFileProviderItemProtocol
public protocol NSFileProviderItemProtocol: NSObjectProtocol {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var filename: String { get }
  var typeIdentifier: String { get }
  var contentType: UTType { get }
  var capabilities: NSFileProviderItemCapabilities { get }
  var childItemCount: NSNumber? { get }
  var documentSize: NSNumber? { get }
  var contentPolicy: NSFileProviderContentPolicy { get }
  var parentItemIdentifier: NSFileProviderItemIdentifier { get }
  var isTrashed: Bool { get }
  var symlinkTargetPath: String? { get }
  var contentModificationDate: Date? { get }
  var creationDate: Date? { get }
  var lastUsedDate: Date? { get }
  var itemVersion: NSFileProviderItemVersion { get }
  var versionIdentifier: Data? { get }
  var isMostRecentVersionDownloaded: Bool { get }
  var isUploading: Bool { get }
  var isUploaded: Bool { get }
  var uploadingError: (any Error)? { get }
  var isDownloading: Bool { get }
  var isDownloaded: Bool { get }
  var downloadingError: (any Error)? { get }
  var isShared: Bool { get }
  var isSharedByCurrentUser: Bool { get }
  var mostRecentEditorNameComponents: PersonNameComponents? { get }
  var ownerNameComponents: PersonNameComponents? { get }
  var extendedAttributes: [String : Data] { get }
  var fileSystemFlags: NSFileProviderFileSystemFlags { get }
  var tagData: Data? { get }
  var userInfo: [AnyHashable : Any]? { get }
  var favoriteRank: NSNumber? { get }
  var typeAndCreator: NSFileProviderTypeAndCreator { get }
  var namespacePolicy: NSFileProviderNamespacePolicy { get }
}
extension NSFileProviderItemProtocol {
  public var filename: String { "" }
  public var typeIdentifier: String { "" }
  public var capabilities: NSFileProviderItemCapabilities { [] }
  public var childItemCount: NSNumber? { nil }
  public var documentSize: NSNumber? { nil }
  public var contentPolicy: NSFileProviderContentPolicy { .downloadEagerlyAndKeepDownloaded }
  public var isTrashed: Bool { false }
  public var symlinkTargetPath: String? { nil }
  public var contentModificationDate: Date? { nil }
  public var creationDate: Date? { nil }
  public var lastUsedDate: Date? { nil }
  public var versionIdentifier: Data? { nil }
  public var isMostRecentVersionDownloaded: Bool { false }
  public var isUploading: Bool { false }
  public var isUploaded: Bool { false }
  public var uploadingError: (any Error)? { nil }
  public var isDownloading: Bool { false }
  public var isDownloaded: Bool { false }
  public var downloadingError: (any Error)? { nil }
  public var isShared: Bool { false }
  public var isSharedByCurrentUser: Bool { false }
  public var mostRecentEditorNameComponents: PersonNameComponents? { nil }
  public var ownerNameComponents: PersonNameComponents? { nil }
  public var extendedAttributes: [String : Data] { [:] }
  public var fileSystemFlags: NSFileProviderFileSystemFlags { [] }
  public var tagData: Data? { nil }
  public var userInfo: [AnyHashable : Any]? { nil }
  public var favoriteRank: NSNumber? { nil }
  public var namespacePolicy: NSFileProviderNamespacePolicy { .inherited }
}
public enum NSFileProviderContentPolicy: Int, Sendable {
  case downloadEagerlyAndKeepDownloaded = 3
  case downloadLazily = 4
  case downloadLazilyAndEvictOnRemoteUpdate = 2
  case inherited = 0
}
public struct NSFileProviderFileSystemFlags: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let userReadable = NSFileProviderFileSystemFlags(rawValue: 2)
  public static let userWritable = NSFileProviderFileSystemFlags(rawValue: 4)
  public static let userExecutable = NSFileProviderFileSystemFlags(rawValue: 1)
  public static let hidden = NSFileProviderFileSystemFlags(rawValue: 1 << 3)
  public static let pathExtensionHidden = NSFileProviderFileSystemFlags(rawValue: 1 << 4)
}
public struct NSFileProviderItemCapabilities: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let allowsAddingSubItems = NSFileProviderItemCapabilities(rawValue: 2)
  public static let allowsContentEnumerating = NSFileProviderItemCapabilities(rawValue: 1)
  public static let allowsDeleting = NSFileProviderItemCapabilities(rawValue: 32)
  public static let allowsEvicting = NSFileProviderItemCapabilities(rawValue: 64)
  public static let allowsReading = NSFileProviderItemCapabilities(rawValue: 1)
  public static let allowsRenaming = NSFileProviderItemCapabilities(rawValue: 8)
  public static let allowsReparenting = NSFileProviderItemCapabilities(rawValue: 4)
  public static let allowsTrashing = NSFileProviderItemCapabilities(rawValue: 16)
  public static let allowsWriting = NSFileProviderItemCapabilities(rawValue: 2)
  public static let allowsExcludingFromSync = NSFileProviderItemCapabilities(rawValue: 1 << 9)
  public static let allowsAll = NSFileProviderItemCapabilities(rawValue: 63)
}
public struct NSFileProviderTypeAndCreator: @unchecked Sendable {
  public init() {  }
}
public protocol NSFileProviderSearching {
  func searchEnumerator(for a: NSFileProviderStringSearchRequest) -> any NSFileProviderSearchEnumerator
}
open class NSFileProviderStringSearchRequest: NSObject, @unchecked Sendable {
  open var query: String = ""
  open var desiredNumberOfResults: Int = 0
}
public protocol NSFileProviderSearchEnumerator {
  func enumerateSearchResults(for a: any NSFileProviderSearchEnumerationObserver, startingAt: NSFileProviderPage?)
  func invalidate()
}
extension NSFileProviderSearchEnumerator {
  public func enumerateSearchResults(for a: any NSFileProviderSearchEnumerationObserver, startingAt: NSFileProviderPage?) {  }
  public func invalidate() {  }
}
public protocol NSFileProviderSearchEnumerationObserver {
  func didEnumerate(_ a: [any NSFileProviderSearchResult])
  func finishEnumerating(upTo: NSFileProviderPage?)
  func finishEnumeratingWithError(_ a: any Error)
  var maximumNumberOfResultsPerPage: Int { get }
}
extension NSFileProviderSearchEnumerationObserver {
  public func didEnumerate(_ a: [any NSFileProviderSearchResult]) {  }
  public func finishEnumerating(upTo: NSFileProviderPage?) {  }
  public func finishEnumeratingWithError(_ a: any Error) {  }
  public var maximumNumberOfResultsPerPage: Int { 0 }
}
public protocol NSFileProviderSearchResult {
  var itemIdentifier: NSFileProviderItemIdentifier { get }
  var filename: String { get }
  var creationDate: Date? { get }
  var contentModificationDate: Date? { get }
  var lastUsedDate: Date? { get }
  var contentType: UTType { get }
  var documentSize: NSNumber? { get }
}
extension NSFileProviderSearchResult {
  public var filename: String { "" }
  public var creationDate: Date? { nil }
  public var contentModificationDate: Date? { nil }
  public var lastUsedDate: Date? { nil }
  public var documentSize: NSNumber? { nil }
}
open class NSFileProviderDomain: NSObject, @unchecked Sendable {
  open var displayName: String = ""
  private var _identifier: NSFileProviderDomainIdentifier?; open var identifier: NSFileProviderDomainIdentifier { get { _identifier ?? _missing() } set { _identifier = newValue } }
  open var isReplicated: Bool = false
  open var backingStoreIdentity: Data? = nil
  open var pathRelativeToDocumentStorage: String = ""
  open var isHidden: Bool = false
  open var userEnabled: Bool = false
  open var isDisconnected: Bool = false
  open var supportsSyncingTrash: Bool = false
  open var userInfo: [AnyHashable : Any]? = nil
  open var volumeUUID: UUID? = nil
  open var replicatedKnownFolders: NSFileProviderKnownFolders = []
  open var supportedKnownFolders: NSFileProviderKnownFolders = []
  open var supportsStringSearchRequest: Bool = false
  open var testingModes: NSFileProviderDomain.TestingModes = []
  public convenience init(identifier: NSFileProviderDomainIdentifier, displayName: String, pathRelativeToDocumentStorage: String) { self.init(); self.identifier = identifier; self.displayName = displayName; self.pathRelativeToDocumentStorage = pathRelativeToDocumentStorage }
  public convenience init(identifier: NSFileProviderDomainIdentifier, displayName: String) { self.init(); self.identifier = identifier; self.displayName = displayName }
  public convenience init(displayName: String, userInfo: [AnyHashable : Any], volumeURL: URL? = nil) { self.init(); self.displayName = displayName; self.userInfo = userInfo }
}
public struct NSFileProviderDomainIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension NSFileProviderDomain { public struct TestingModes: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let alwaysEnabled = TestingModes(rawValue: 1 << 0)
  public static let interactive = TestingModes(rawValue: 1 << 1)
} }
public struct NSFileProviderError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "NSFileProviderErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var filenameCollision: NSFileProviderError.Code { .filenameCollision }
  public static var insufficientQuota: NSFileProviderError.Code { .insufficientQuota }
  public static var noSuchItem: NSFileProviderError.Code { .noSuchItem }
  public static var notAuthenticated: NSFileProviderError.Code { .notAuthenticated }
  public static var pageExpired: NSFileProviderError.Code { .pageExpired }
  public static var serverUnreachable: NSFileProviderError.Code { .serverUnreachable }
  public static var syncAnchorExpired: NSFileProviderError.Code { .syncAnchorExpired }
  public static var directoryNotEmpty: NSFileProviderError.Code { .directoryNotEmpty }
  public static var providerNotFound: NSFileProviderError.Code { .providerNotFound }
  public static var providerTranslocated: NSFileProviderError.Code { .providerTranslocated }
  public static var olderExtensionVersionRunning: NSFileProviderError.Code { .olderExtensionVersionRunning }
  public static var newerExtensionVersionFound: NSFileProviderError.Code { .newerExtensionVersionFound }
  public static var nonEvictable: NSFileProviderError.Code { .nonEvictable }
  public static var nonEvictableChildren: NSFileProviderError.Code { .nonEvictableChildren }
  public static var unsyncedEdits: NSFileProviderError.Code { .unsyncedEdits }
  public static var cannotSynchronize: NSFileProviderError.Code { .cannotSynchronize }
  public static var deletionRejected: NSFileProviderError.Code { .deletionRejected }
  public static var versionNoLongerAvailable: NSFileProviderError.Code { .versionNoLongerAvailable }
  public static var domainDisabled: NSFileProviderError.Code { .domainDisabled }
  public static var excludedFromSync: NSFileProviderError.Code { .excludedFromSync }
  public static var applicationExtensionNotFound: NSFileProviderError.Code { .applicationExtensionNotFound }
  public static var providerDomainNotFound: NSFileProviderError.Code { .providerDomainNotFound }
  public static var providerDomainTemporarilyUnavailable: NSFileProviderError.Code { .providerDomainTemporarilyUnavailable }
  public static var localVersionConflictingWithServer: NSFileProviderError.Code { .localVersionConflictingWithServer }
}
extension NSFileProviderError { public enum Code: Int, Sendable {
  case filenameCollision
  case insufficientQuota
  case noSuchItem
  case notAuthenticated
  case serverUnreachable
  case syncAnchorExpired
  case directoryNotEmpty
  case providerNotFound
  case providerTranslocated
  case olderExtensionVersionRunning
  case newerExtensionVersionFound
  case nonEvictable
  case nonEvictableChildren
  case unsyncedEdits
  case cannotSynchronize
  case deletionRejected
  case versionNoLongerAvailable
  case domainDisabled
  case excludedFromSync
  case applicationExtensionNotFound
  case providerDomainNotFound
  case providerDomainTemporarilyUnavailable
  case localVersionConflictingWithServer
  public static var pageExpired: NSFileProviderError.Code { .filenameCollision }
} }
public struct NSFileProviderUserInfoKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let experimentID = NSFileProviderUserInfoKey(rawValue: "NSFileProviderUserInfoExperimentID")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public enum NSFileProviderNamespacePolicy: Int, Sendable {
  case inherited = 0
  case materializeEagerly = 2
  case materializeLazily = 1
}
public let NSFileProviderFavoriteRankUnranked: UInt64 = 1
public let NSFileProviderErrorDomain: String = "NSFileProviderErrorDomain"
public let NSFileProviderErrorItemKey: String = "NSFileProviderErrorItem"
public let NSFileProviderErrorNonExistentItemIdentifierKey: String = "NSFileProviderErrorNonExistentItemIdentifier"
public let NSFileProviderErrorCollidingItemKey: String = "NSFileProviderErrorItem"
