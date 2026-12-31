// The names of Apple's ImageCaptureCore, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreImage

func _missing<T>(_ what: String = #function) -> T { fatalError("ImageCaptureCore: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ICDeviceBrowser: NSObject, @unchecked Sendable {
  open weak var delegate: (any ICDeviceBrowserDelegate)? = nil
  open var isBrowsing: Bool = false
  open var devices: [ICDevice]? = nil
  open var browsedDeviceTypeMask: ICDeviceTypeMask = .camera
  open var preferredDevice: ICDevice? = nil
  private var _contentsAuthorizationStatus: ICAuthorizationStatus?; open var contentsAuthorizationStatus: ICAuthorizationStatus { get { _contentsAuthorizationStatus ?? _missing() } set { _contentsAuthorizationStatus = newValue } }
  private var _controlAuthorizationStatus: ICAuthorizationStatus?; open var controlAuthorizationStatus: ICAuthorizationStatus { get { _controlAuthorizationStatus ?? _missing() } set { _controlAuthorizationStatus = newValue } }
  open var isSuspended: Bool = false
  open func start() {  }
  open func stop() {  }
  open func requestContentsAuthorization(completion: @escaping (ICAuthorizationStatus) -> Void) {  }
  open func requestControlAuthorization(completion: @escaping (ICAuthorizationStatus) -> Void) {  }
  open func resetContentsAuthorization(completion: @escaping (ICAuthorizationStatus) -> Void) {  }
  open func resetControlAuthorization(completion: @escaping (ICAuthorizationStatus) -> Void) {  }
  open func requestContentsAuthorization() async -> ICAuthorizationStatus { await withCheckedContinuation { (done: CheckedContinuation<ICAuthorizationStatus, Never>) in requestContentsAuthorization(completion: { x in done.resume(returning: x) }) } }
  open func requestControlAuthorization() async -> ICAuthorizationStatus { await withCheckedContinuation { (done: CheckedContinuation<ICAuthorizationStatus, Never>) in requestControlAuthorization(completion: { x in done.resume(returning: x) }) } }
  open func resetContentsAuthorization() async -> ICAuthorizationStatus { await withCheckedContinuation { (done: CheckedContinuation<ICAuthorizationStatus, Never>) in resetContentsAuthorization(completion: { x in done.resume(returning: x) }) } }
  open func resetControlAuthorization() async -> ICAuthorizationStatus { await withCheckedContinuation { (done: CheckedContinuation<ICAuthorizationStatus, Never>) in resetControlAuthorization(completion: { x in done.resume(returning: x) }) } }
}
public protocol ICDeviceBrowserDelegate: NSObjectProtocol {
  func deviceBrowser(_ a: ICDeviceBrowser, didAdd: ICDevice, moreComing: Bool)
  func deviceBrowser(_ a: ICDeviceBrowser, didRemove: ICDevice, moreGoing: Bool)
  func deviceBrowserDidEnumerateLocalDevices(_ a: ICDeviceBrowser)
  func deviceBrowser(_ a: ICDeviceBrowser, requestsSelect: ICDevice)
  func deviceBrowser(_ a: ICDeviceBrowser, deviceDidChangeName: ICDevice)
  func deviceBrowser(_ a: ICDeviceBrowser, deviceDidChangeSharingState: ICDevice)
  func deviceBrowserDidCancelSuspendOperations(_ a: ICDeviceBrowser)
  func deviceBrowserDidResumeOperations(_ a: ICDeviceBrowser)
  func deviceBrowserDidSuspendOperations(_ a: ICDeviceBrowser)
  func deviceBrowserWillSuspendOperations(_ a: ICDeviceBrowser)
}
extension ICDeviceBrowserDelegate {
  public func deviceBrowser(_ a: ICDeviceBrowser, didAdd: ICDevice, moreComing: Bool) {  }
  public func deviceBrowser(_ a: ICDeviceBrowser, didRemove: ICDevice, moreGoing: Bool) {  }
  public func deviceBrowserDidEnumerateLocalDevices(_ a: ICDeviceBrowser) {  }
  public func deviceBrowser(_ a: ICDeviceBrowser, requestsSelect: ICDevice) {  }
  public func deviceBrowser(_ a: ICDeviceBrowser, deviceDidChangeName: ICDevice) {  }
  public func deviceBrowser(_ a: ICDeviceBrowser, deviceDidChangeSharingState: ICDevice) {  }
  public func deviceBrowserDidCancelSuspendOperations(_ a: ICDeviceBrowser) {  }
  public func deviceBrowserDidResumeOperations(_ a: ICDeviceBrowser) {  }
  public func deviceBrowserDidSuspendOperations(_ a: ICDeviceBrowser) {  }
  public func deviceBrowserWillSuspendOperations(_ a: ICDeviceBrowser) {  }
}
open class ICDevice: NSObject, @unchecked Sendable {
  open var name: String? = nil
  open var productKind: String? = nil
  open var icon: CGImage? = nil
  open var uuidString: String? = nil
  open var persistentIDString: String? = nil
  open var serialNumberString: String? = nil
  open var type: ICDeviceType = .camera
  open var locationDescription: String? = nil
  open var modulePath: String = ""
  open var moduleVersion: String? = nil
  open var usbLocationID: Int32 = 0
  open var usbProductID: Int32 = 0
  open var usbVendorID: Int32 = 0
  open var transportType: String? = nil
  open var capabilities: [String] = []
  open weak var delegate: (any ICDeviceDelegate)? = nil
  open var hasOpenSession: Bool = false
  open var userData: NSMutableDictionary? = nil
  open var autolaunchApplicationPath: String? = nil
  open var isRemote: Bool = false
  open var moduleExecutableArchitecture: Int32 = 0
  open var systemSymbolName: String? = nil
  open func requestOpenSession() {  }
  open func requestOpenSession(options: [ICSessionOptions : Any]? = nil, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func requestCloseSession() {  }
  open func requestCloseSession(options: [ICSessionOptions : Any]? = nil, completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func requestEject() {  }
  open func requestEject(completion: @escaping ((any Error)?) -> Void) { completion(_unavailable()) }
  open func requestEjectOrDisconnect() {  }
  open func requestYield() {  }
  open func requestOpenSession(options: [ICSessionOptions : Any]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestOpenSession(options: options, completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestCloseSession(options: [ICSessionOptions : Any]? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestCloseSession(options: options, completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func requestEject() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in requestEject(completion: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum ICDeviceType: UInt, Sendable {
  case camera = 1
  case scanner = 2
}
public enum ICDeviceTypeMask: UInt, Sendable {
  case camera = 1
  case scanner = 2
}
public enum ICDeviceLocationType: UInt, Sendable {
  case bluetooth = 2048
  case bonjour = 1024
  case local = 256
  case shared = 512
}
public enum ICDeviceLocationTypeMask: UInt, Sendable {
  case bluetooth = 2048
  case bonjour = 1024
  case local = 256
  case remote = 65024
  case shared = 512
}
public struct ICDeviceLocationOptions: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let descriptionBluetooth = ICDeviceLocationOptions(rawValue: "ICDeviceLocationDescriptionBluetooth")
  public static let descriptionFireWire = ICDeviceLocationOptions(rawValue: "ICDeviceLocationDescriptionFireWire")
  public static let descriptionMassStorage = ICDeviceLocationOptions(rawValue: "ICDeviceLocationDescriptionMassStorage")
  public static let descriptionUSB = ICDeviceLocationOptions(rawValue: "ICDeviceLocationDescriptionUSB")
}
public struct ICDeviceTransport: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let transportTypeBluetooth = ICDeviceTransport(rawValue: "transportTypeBluetooth")
  public static let transportTypeExFAT = ICDeviceTransport(rawValue: "ICTransportTypeExFAT")
  public static let transportTypeFireWire = ICDeviceTransport(rawValue: "transportTypeFireWire")
  public static let transportTypeMassStorage = ICDeviceTransport(rawValue: "ICTransportTypeMassStorage")
  public static let transportTypeProximity = ICDeviceTransport(rawValue: "ICTransportTypeProximity")
  public static let transportTypeTCPIP = ICDeviceTransport(rawValue: "ICTransportTypeTCPIP")
  public static let transportTypeUSB = ICDeviceTransport(rawValue: "ICTransportTypeUSB")
}
public struct ICDeviceCapability: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let cameraDeviceCanTakePicture = ICDeviceCapability(rawValue: "ICCameraDeviceCanTakePicture")
  public static let cameraDeviceCanTakePictureUsingShutterReleaseOnCamera = ICDeviceCapability(rawValue: "ICCameraDeviceCanTakePictureUsingShutterReleaseOnCamera")
  public static let cameraDeviceCanDeleteOneFile = ICDeviceCapability(rawValue: "ICCameraDeviceCanDeleteOneFile")
  public static let cameraDeviceCanDeleteAllFiles = ICDeviceCapability(rawValue: "ICCameraDeviceCanDeleteAllFiles")
  public static let cameraDeviceCanReceiveFile = ICDeviceCapability(rawValue: "ICCameraDeviceCanReceiveFile")
  public static let cameraDeviceCanSyncClock = ICDeviceCapability(rawValue: "ICCameraDeviceCanSyncClock")
  public static let cameraDeviceCanAcceptPTPCommands = ICDeviceCapability(rawValue: "ICCameraDeviceCanAcceptPTPCommands")
  public static let canEjectOrDisconnect = ICDeviceCapability(rawValue: "ICDeviceCanEjectOrDisconnect")
  public static let cameraDeviceSupportsHEIF = ICDeviceCapability(rawValue: "ICCameraDeviceSupportsHEIF")
}
public struct ICSessionOptions: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let enumerationChronologicalOrder = ICSessionOptions(rawValue: "ICEnumerationChronologicalOrder")
}
public struct ICDeviceStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let localizedStatusNotificationKey = ICDeviceStatus(rawValue: "localizedStatusNotificationKey")
  public static let statusCodeKey = ICDeviceStatus(rawValue: "statusCodeKey")
  public static let statusNotificationKey = ICDeviceStatus(rawValue: "ICStatusNotificationKey")
}
public protocol ICDeviceDelegate: NSObjectProtocol {
  func device(_ a: ICDevice, didOpenSessionWithError: (any Error)?)
  func device(_ a: ICDevice, didCloseSessionWithError: (any Error)?)
  func didRemove(_ a: ICDevice)
  func deviceDidBecomeReady(_ a: ICDevice)
  func device(_ a: ICDevice, didReceiveStatusInformation: [ICDeviceStatus : Any])
  func device(_ a: ICDevice, didEncounterError: (any Error)?)
  func device(_ a: ICDevice, didEjectWithError: (any Error)?)
  func deviceDidChangeName(_ a: ICDevice)
  func deviceDidChangeSharingState(_ a: ICDevice)
}
extension ICDeviceDelegate {
  public func device(_ a: ICDevice, didOpenSessionWithError: (any Error)?) {  }
  public func device(_ a: ICDevice, didCloseSessionWithError: (any Error)?) {  }
  public func didRemove(_ a: ICDevice) {  }
  public func deviceDidBecomeReady(_ a: ICDevice) {  }
  public func device(_ a: ICDevice, didReceiveStatusInformation: [ICDeviceStatus : Any]) {  }
  public func device(_ a: ICDevice, didEncounterError: (any Error)?) {  }
  public func device(_ a: ICDevice, didEjectWithError: (any Error)?) {  }
  public func deviceDidChangeName(_ a: ICDevice) {  }
  public func deviceDidChangeSharingState(_ a: ICDevice) {  }
}
open class ICCameraDevice: ICDevice, @unchecked Sendable {
  open var contents: [ICCameraItem]? = nil
  open var mediaFiles: [ICCameraItem]? = nil
  open var contentCatalogPercentCompleted: Int = 0
  open var isLocked: Bool = false
  open var tetheredCaptureEnabled: Bool = false
  private var _ptpEventHandler: ((Data) -> Void)?; open var ptpEventHandler: (Data) -> Void { get { _ptpEventHandler ?? _missing() } set { _ptpEventHandler = newValue } }
  open var batteryLevelAvailable: Bool = false
  open var batteryLevel: Int = 0
  open var timeOffset: TimeInterval = 0
  open var isAccessRestrictedAppleDevice: Bool = false
  open var iCloudPhotosEnabled: Bool = false
  open var mountPoint: String? = nil
  open var isEjectable: Bool = false
  open var mediaPresentation: ICMediaPresentation = .convertedAssets
  open func files(ofType: String) -> [String]? { nil }
  open func cancelDownload() {  }
  open func requestDeleteFiles(_ a: [ICCameraItem]) {  }
  @discardableResult open func requestDeleteFiles(_ a: [ICCameraItem], deleteFailed: @escaping ([ICDeleteError : ICCameraItem]) -> Void, completion: @escaping ([ICDeleteResult : [ICCameraItem]], (any Error)?) -> Void) -> Progress? { completion([:], _unavailable()); return nil }
  open func cancelDelete() {  }
  open func requestEnableTethering() {  }
  open func requestTakePicture() {  }
  open func requestSendPTPCommand(_ a: Data, outData: Data? = nil, completion: @escaping (Data, Data, (any Error)?) -> Void) { completion(Data(), Data(), _unavailable()) }
  open func requestDisableTethering() {  }
  open func requestSyncClock() {  }
  open func requestSendPTPCommand(_ a: Data, outData: Data? = nil) async throws -> (Data, Data) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(Data, Data), any Error>) in requestSendPTPCommand(a, outData: outData, completion: { x, y, error in if let error { done.resume(throwing: error) } else { done.resume(returning: (x, y)) } }) } }
}
public struct ICUploadOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
}
public struct ICDownloadOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let downloadsDirectoryURL = ICDownloadOption(rawValue: "ICDownloadsDirectoryURL")
  public static let saveAsFilename = ICDownloadOption(rawValue: "ICSaveAsFilename")
  public static let savedFilename = ICDownloadOption(rawValue: "ICSavedFilename")
  public static let savedAncillaryFiles = ICDownloadOption(rawValue: "ICSavedAncillaryFiles")
  public static let overwrite = ICDownloadOption(rawValue: "ICOverwrite")
  public static let deleteAfterSuccessfulDownload = ICDownloadOption(rawValue: "ICDeleteAfterSuccessfulDownload")
  public static let sidecarFiles = ICDownloadOption(rawValue: "ICDownloadSidecarFiles")
  public static let truncateAfterSuccessfulDownload = ICDownloadOption(rawValue: "ICTruncateAfterSuccessfulDownload")
}
public protocol ICCameraDeviceDownloadDelegate: NSObjectProtocol {
  func didDownloadFile(_ a: ICCameraFile, error: (any Error)?, options: [String : Any], contextInfo: UnsafeMutableRawPointer?)
  func didReceiveDownloadProgress(for a: ICCameraFile, downloadedBytes: off_t, maxBytes: off_t)
}
extension ICCameraDeviceDownloadDelegate {
  public func didDownloadFile(_ a: ICCameraFile, error: (any Error)?, options: [String : Any], contextInfo: UnsafeMutableRawPointer?) {  }
  public func didReceiveDownloadProgress(for a: ICCameraFile, downloadedBytes: off_t, maxBytes: off_t) {  }
}
public struct ICDeleteResult: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let canceled = ICDeleteResult(rawValue: "ICDeleteCanceled")
  public static let failed = ICDeleteResult(rawValue: "ICDeleteFailed")
  public static let successful = ICDeleteResult(rawValue: "ICDeleteSuccessful")
}
public struct ICDeleteError: RawRepresentable, Hashable, Swift.Error, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let canceled = ICDeleteError(rawValue: "ICDeleteErrorCanceled")
  public static let deviceMissing = ICDeleteError(rawValue: "ICDeleteErrorDeviceMissing")
  public static let fileMissing = ICDeleteError(rawValue: "ICDeleteErrorFileMissing")
  public static let readOnly = ICDeleteError(rawValue: "ICDeleteErrorReadOnly")
}
public protocol ICCameraDeviceDelegate: NSObjectProtocol {
  func deviceDidBecomeReady(withCompleteContentCatalog: ICCameraDevice)
  func cameraDevice(_ a: ICCameraDevice, didAdd: [ICCameraItem])
  func cameraDevice(_ a: ICCameraDevice, didAdd: ICCameraItem)
  func cameraDevice(_ a: ICCameraDevice, didRemove: [ICCameraItem])
  func cameraDevice(_ a: ICCameraDevice, didCompleteDeleteFilesWithError: (any Error)?)
  func cameraDevice(_ a: ICCameraDevice, didRemove: ICCameraItem)
  func cameraDevice(_ a: ICCameraDevice, didRenameItems: [ICCameraItem])
  func cameraDevice(_ a: ICCameraDevice, didReceiveMetadata: [AnyHashable : Any]?, for c: ICCameraItem, error: (any Error)?)
  func cameraDevice(_ a: ICCameraDevice, shouldGetMetadataOf: ICCameraItem) -> Bool
  func cameraDevice(_ a: ICCameraDevice, didReceiveMetadataFor: ICCameraItem)
  func cameraDevice(_ a: ICCameraDevice, didReceiveThumbnail: CGImage?, for c: ICCameraItem, error: (any Error)?)
  func cameraDevice(_ a: ICCameraDevice, didReceiveThumbnailFor: ICCameraItem)
  func cameraDevice(_ a: ICCameraDevice, shouldGetThumbnailOf: ICCameraItem) -> Bool
  func cameraDeviceDidChangeCapability(_ a: ICCameraDevice)
  func cameraDeviceDidEnableAccessRestriction(_ a: ICDevice)
  func cameraDeviceDidRemoveAccessRestriction(_ a: ICDevice)
  func cameraDevice(_ a: ICCameraDevice, didReceivePTPEvent: Data)
}
extension ICCameraDeviceDelegate {
  public func deviceDidBecomeReady(withCompleteContentCatalog: ICCameraDevice) {  }
  public func cameraDevice(_ a: ICCameraDevice, didAdd: [ICCameraItem]) {  }
  public func cameraDevice(_ a: ICCameraDevice, didAdd: ICCameraItem) {  }
  public func cameraDevice(_ a: ICCameraDevice, didRemove: [ICCameraItem]) {  }
  public func cameraDevice(_ a: ICCameraDevice, didCompleteDeleteFilesWithError: (any Error)?) {  }
  public func cameraDevice(_ a: ICCameraDevice, didRemove: ICCameraItem) {  }
  public func cameraDevice(_ a: ICCameraDevice, didRenameItems: [ICCameraItem]) {  }
  public func cameraDevice(_ a: ICCameraDevice, didReceiveMetadata: [AnyHashable : Any]?, for c: ICCameraItem, error: (any Error)?) {  }
  public func cameraDevice(_ a: ICCameraDevice, shouldGetMetadataOf: ICCameraItem) -> Bool { false }
  public func cameraDevice(_ a: ICCameraDevice, didReceiveMetadataFor: ICCameraItem) {  }
  public func cameraDevice(_ a: ICCameraDevice, didReceiveThumbnail: CGImage?, for c: ICCameraItem, error: (any Error)?) {  }
  public func cameraDevice(_ a: ICCameraDevice, didReceiveThumbnailFor: ICCameraItem) {  }
  public func cameraDevice(_ a: ICCameraDevice, shouldGetThumbnailOf: ICCameraItem) -> Bool { false }
  public func cameraDeviceDidChangeCapability(_ a: ICCameraDevice) {  }
  public func cameraDeviceDidEnableAccessRestriction(_ a: ICDevice) {  }
  public func cameraDeviceDidRemoveAccessRestriction(_ a: ICDevice) {  }
  public func cameraDevice(_ a: ICCameraDevice, didReceivePTPEvent: Data) {  }
}
open class ICCameraItem: NSObject, @unchecked Sendable {
  open var uti: String? = nil
  open var name: String? = nil
  open var ptpObjectHandle: UInt32 = 0
  open var isRaw: Bool = false
  open var creationDate: Date? = nil
  open var modificationDate: Date? = nil
  open var wasAddedAfterContentCatalogCompleted: Bool = false
  open var device: ICCameraDevice? = nil
  open var fileSystemPath: String? = nil
  open var parentFolder: ICCameraFolder? = nil
  open var isInTemporaryStore: Bool = false
  open var metadata: [AnyHashable : Any]? = nil
  open var metadataIfAvailable: [String : Any]? = nil
  open var thumbnail: CGImage? = nil
  open var thumbnailIfAvailable: CGImage? = nil
  open var largeThumbnailIfAvailable: CGImage? = nil
  open var isLocked: Bool = false
  open var userData: NSMutableDictionary? = nil
  open func requestMetadata() {  }
  open func flushMetadataCache() {  }
  open func requestThumbnail() {  }
  open func flushThumbnailCache() {  }
}
public struct ICCameraItemMetadataOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
}
public struct ICCameraItemThumbnailOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let imageSourceShouldCache = ICCameraItemThumbnailOption(rawValue: "kCGImageSourceShouldCache")
  public static let imageSourceThumbnailMaxPixelSize = ICCameraItemThumbnailOption(rawValue: "kCGImageSourceThumbnailMaxPixelSize")
}
open class ICCameraFile: ICCameraItem, @unchecked Sendable {
  open var originalFilename: String? = nil
  open var createdFilename: String? = nil
  open var groupUUID: String? = nil
  open var relatedUUID: String? = nil
  open var originatingAssetID: String? = nil
  open var fileCreationDate: Date? = nil
  open var fileModificationDate: Date? = nil
  private var _fileSize: off_t?; open var fileSize: off_t { get { _fileSize ?? _missing() } set { _fileSize = newValue } }
  open var width: Int = 0
  open var height: Int = 0
  open var orientation: ICEXIFOrientationType = .orientation1
  open var exifCreationDate: Date? = nil
  open var exifModificationDate: Date? = nil
  open var gpsString: String? = nil
  open var firstPicked: Bool = false
  open var burstUUID: String? = nil
  open var burstFavorite: Bool = false
  open var burstPicked: Bool = false
  open var duration: Double = 0
  open var highFramerate: Bool = false
  open var timeLapse: Bool = false
  open var sidecarFiles: [ICCameraItem]? = nil
  open var pairedRawImage: ICCameraFile? = nil
  open var fingerprint: String? = nil
  open func requestMetadataDictionary(options: [ICCameraItemMetadataOption : Any]? = nil, completion: @escaping ([AnyHashable : Any]?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func requestThumbnailData(options: [ICCameraItemThumbnailOption : Any]? = nil, completion: @escaping (Data?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  @discardableResult open func requestDownload(options: [ICDownloadOption : Any]? = nil, completion: @escaping (String?, (any Error)?) -> Void) -> Progress? { completion(nil, _unavailable()); return nil }
  open func requestReadData(atOffset: off_t, length: off_t, completion: @escaping (Data?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func requestFingerprint(completion: @escaping (String?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  open func requestSecurityScopedURL(completion: @escaping (URL?, (any Error)?) -> Void) { completion(nil, _unavailable()) }
  public static func fingerprintForFile(at: URL) -> String? { nil }
  open func requestMetadataDictionary(options: [ICCameraItemMetadataOption : Any]? = nil) async throws -> [AnyHashable : Any] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AnyHashable : Any], any Error>) in requestMetadataDictionary(options: options, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func requestThumbnailData(options: [ICCameraItemThumbnailOption : Any]? = nil) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in requestThumbnailData(options: options, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func requestReadData(atOffset: off_t, length: off_t) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in requestReadData(atOffset: atOffset, length: length, completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func requestFingerprint() async throws -> String { try await withCheckedThrowingContinuation { (done: CheckedContinuation<String, any Error>) in requestFingerprint(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func requestSecurityScopedURL() async throws -> URL { try await withCheckedThrowingContinuation { (done: CheckedContinuation<URL, any Error>) in requestSecurityScopedURL(completion: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public enum ICEXIFOrientationType: UInt, Sendable {
  case orientation1 = 1
  case orientation2 = 2
  case orientation3 = 3
  case orientation4 = 4
  case orientation5 = 5
  case orientation6 = 6
  case orientation7 = 7
  case orientation8 = 8
}
open class ICCameraFolder: ICCameraItem, @unchecked Sendable {
  open var contents: [ICCameraItem]? = nil
}
open class ICScannerDevice: ICDevice, @unchecked Sendable {
  open var availableFunctionalUnitTypes: [NSNumber] = []
  private var _selectedFunctionalUnit: ICScannerFunctionalUnit?; open var selectedFunctionalUnit: ICScannerFunctionalUnit { get { if let it = _selectedFunctionalUnit { return it }; let it: ICScannerFunctionalUnit = ICScannerFunctionalUnit(); _selectedFunctionalUnit = it; return it } set { _selectedFunctionalUnit = newValue } }
  open var documentName: String = ""
  open var documentUTI: String = ""
  open var downloadsDirectory: URL = URL(fileURLWithPath: "/")
  open var transferMode: ICScannerTransferMode = .fileBased
  open var maxMemoryBandSize: UInt32 = 0
  open var defaultUsername: String = ""
  open func requestSelect(_ a: ICScannerFunctionalUnitType) {  }
  open func requestOpenSession(withCredentials: String, password: String) {  }
  open func requestOverviewScan() {  }
  open func requestScan() {  }
  open func cancelScan() {  }
}
public enum ICScannerFunctionalUnitType: UInt, Sendable {
  case documentFeeder
  case flatbed
  case negativeTransparency
  case positiveTransparency
}
public enum ICScannerFunctionalUnitState: UInt, Sendable {
  case ready
  case overviewScanInProgress
  case scanInProgress
}
public protocol ICScannerDeviceDelegate: NSObjectProtocol {
  func scannerDeviceDidBecomeAvailable(_ a: ICScannerDevice)
  func scannerDevice(_ a: ICScannerDevice, didSelect: ICScannerFunctionalUnit, error: (any Error)?)
  func scannerDevice(_ a: ICScannerDevice, didCompleteOverviewScanWithError: (any Error)?)
  func scannerDevice(_ a: ICScannerDevice, didCompleteScanWithError: (any Error)?)
  func scannerDevice(_ a: ICScannerDevice, didScanTo: ICScannerBandData)
  func scannerDevice(_ a: ICScannerDevice, didScanTo: URL)
}
extension ICScannerDeviceDelegate {
  public func scannerDeviceDidBecomeAvailable(_ a: ICScannerDevice) {  }
  public func scannerDevice(_ a: ICScannerDevice, didSelect: ICScannerFunctionalUnit, error: (any Error)?) {  }
  public func scannerDevice(_ a: ICScannerDevice, didCompleteOverviewScanWithError: (any Error)?) {  }
  public func scannerDevice(_ a: ICScannerDevice, didCompleteScanWithError: (any Error)?) {  }
  public func scannerDevice(_ a: ICScannerDevice, didScanTo: ICScannerBandData) {  }
  public func scannerDevice(_ a: ICScannerDevice, didScanTo: URL) {  }
}
open class ICScannerBandData: NSObject, @unchecked Sendable {
  open var bitsPerComponent: Int = 0
  open var bitsPerPixel: Int = 0
  open var bytesPerRow: Int = 0
  open var colorSyncProfilePath: String? = nil
  open var dataBuffer: Data? = nil
  open var dataNumRows: Int = 0
  open var dataSize: Int = 0
  open var dataStartRow: Int = 0
  open var fullImageHeight: Int = 0
  open var fullImageWidth: Int = 0
  open var isBigEndian: Bool = false
  open var numComponents: Int = 0
  open var pixelDataType: ICScannerPixelDataType = .BW
}
public enum ICScannerBitDepth: UInt, Sendable {
  case depth16Bits
  case depth1Bit
  case depth8Bits
}
public enum ICScannerColorDataFormatType: UInt, Sendable {
  case chunky
  case planar
}
public enum ICScannerDocumentType: UInt, Sendable {
  case type10
  case type10R
  case type110
  case type11R
  case type12R
  case type135
  case type2A0
  case type3R
  case type4A0
  case type4R
  case type5R
  case type6R
  case type8R
  case typeA0
  case typeA1
  case typeA2
  case typeA3
  case typeA4
  case typeA5
  case typeA6
  case typeA7
  case typeA8
  case typeA9
  case typeAPSC
  case typeAPSH
  case typeAPSP
  case typeB5
  case typeBusinessCard
  case typeC0
  case typeC1
  case typeC10
  case typeC2
  case typeC3
  case typeC4
  case typeC5
  case typeC6
  case typeC7
  case typeC8
  case typeC9
  case typeDefault
  case typeE
  case typeISOB0
  case typeISOB1
  case typeISOB10
  case typeISOB2
  case typeISOB3
  case typeISOB4
  case typeISOB5
  case typeISOB6
  case typeISOB7
  case typeISOB8
  case typeISOB9
  case typeJISB0
  case typeJISB1
  case typeJISB10
  case typeJISB2
  case typeJISB3
  case typeJISB4
  case typeJISB6
  case typeJISB7
  case typeJISB8
  case typeJISB9
  case typeLF
  case typeMF
  case typeS10R
  case typeS12R
  case typeS8R
  case typeUSExecutive
  case typeUSLedger
  case typeUSLegal
  case typeUSLetter
  case typeUSStatement
}
public enum ICScannerMeasurementUnit: UInt, Sendable {
  case centimeters
  case inches
  case picas
  case pixels
  case points
  case twips
}
open class ICScannerFeature: NSObject, @unchecked Sendable {
  open var humanReadableName: String? = nil
  open var internalName: String? = nil
  open var tooltip: String? = nil
  open var type: ICScannerFeatureType = .boolean
}
open class ICScannerFeatureBoolean: NSObject, @unchecked Sendable {
  open var value: Bool = false
}
open class ICScannerFeatureEnumeration: NSObject, @unchecked Sendable {
  private var _currentValue: AnyObject?; open var currentValue: AnyObject { get { _currentValue ?? _missing() } set { _currentValue = newValue } }
  open var defaultValue: Any = ()
  open var menuItemLabels: [String] = []
  open var menuItemLabelsTooltips: [String] = []
  open var values: [NSNumber] = []
}
open class ICScannerFeatureRange: NSObject, @unchecked Sendable {
  open var currentValue: CGFloat = 0
  open var defaultValue: CGFloat = 0
  open var maxValue: CGFloat = 0
  open var minValue: CGFloat = 0
  open var stepSize: CGFloat = 0
}
open class ICScannerFeatureTemplate: NSObject, @unchecked Sendable {
  open var targets: [NSMutableArray] = []
}
public enum ICScannerFeatureType: UInt, Sendable {
  case boolean
  case enumeration
  case range
  case template
}
open class ICScannerFunctionalUnit: NSObject, @unchecked Sendable {
  open var acceptsThresholdForBlackAndWhiteScanning: Bool = false
  open var bitDepth: ICScannerBitDepth = .depth16Bits
  open var canPerformOverviewScan: Bool = false
  open var defaultThresholdForBlackAndWhiteScanning: UInt8 = 0
  open var measurementUnit: ICScannerMeasurementUnit = .centimeters
  open var nativeXResolution: Int = 0
  open var nativeYResolution: Int = 0
  open var overviewImage: CGImage? = nil
  open var overviewResolution: Int = 0
  open var overviewScanInProgress: Bool = false
  private var _physicalSize: NSSize?; open var physicalSize: NSSize { get { _physicalSize ?? _missing() } set { _physicalSize = newValue } }
  open var pixelDataType: ICScannerPixelDataType = .BW
  open var preferredResolutions: IndexSet = IndexSet()
  open var preferredScaleFactors: IndexSet = IndexSet()
  open var resolution: Int = 0
  open var scaleFactor: Int = 0
  private var _scanArea: NSRect?; open var scanArea: NSRect { get { _scanArea ?? _missing() } set { _scanArea = newValue } }
  open var scanAreaOrientation: ICEXIFOrientationType = .orientation1
  open var scanInProgress: Bool = false
  open var scanProgressPercentDone: CGFloat = 0
  open var state: ICScannerFunctionalUnitState = .ready
  open var supportedBitDepths: IndexSet = IndexSet()
  open var supportedMeasurementUnits: IndexSet = IndexSet()
  open var supportedResolutions: IndexSet = IndexSet()
  open var supportedScaleFactors: IndexSet = IndexSet()
  open var templates: [ICScannerFeatureTemplate] = []
  open var thresholdForBlackAndWhiteScanning: UInt8 = 0
  open var type: ICScannerFunctionalUnitType = .documentFeeder
  open var usesThresholdForBlackAndWhiteScanning: Bool = false
  open var vendorFeatures: [ICScannerFeature]? = nil
}
open class ICScannerFunctionalUnitDocumentFeeder: NSObject, @unchecked Sendable {
  open var documentLoaded: Bool = false
  private var _documentSize: NSSize?; open var documentSize: NSSize { get { _documentSize ?? _missing() } set { _documentSize = newValue } }
  open var documentType: ICScannerDocumentType = .type10
  open var duplexScanningEnabled: Bool = false
  open var evenPageOrientation: ICEXIFOrientationType = .orientation1
  open var oddPageOrientation: ICEXIFOrientationType = .orientation1
  open var reverseFeederPageOrder: Bool = false
  open var supportedDocumentTypes: IndexSet = IndexSet()
  open var supportsDuplexScanning: Bool = false
}
open class ICScannerFunctionalUnitFlatbed: NSObject, @unchecked Sendable {
  private var _documentSize: NSSize?; open var documentSize: NSSize { get { _documentSize ?? _missing() } set { _documentSize = newValue } }
  open var documentType: ICScannerDocumentType = .type10
  open var supportedDocumentTypes: IndexSet = IndexSet()
}
open class ICScannerFunctionalUnitNegativeTransparency: NSObject, @unchecked Sendable {
  private var _documentSize: NSSize?; open var documentSize: NSSize { get { _documentSize ?? _missing() } set { _documentSize = newValue } }
  open var documentType: ICScannerDocumentType = .type10
  open var supportedDocumentTypes: IndexSet = IndexSet()
}
open class ICScannerFunctionalUnitPositiveTransparency: NSObject, @unchecked Sendable {
  private var _documentSize: NSSize?; open var documentSize: NSSize { get { _documentSize ?? _missing() } set { _documentSize = newValue } }
  open var documentType: ICScannerDocumentType = .type10
  open var supportedDocumentTypes: IndexSet = IndexSet()
}
public enum ICScannerTransferMode: UInt, Sendable {
  case fileBased
  case memoryBased
}
public enum ICScannerPixelDataType: UInt, Sendable {
  case BW
  case CIEXYZ
  case CMY
  case CMYK
  case gray
  case palette
  case RGB
  case YUV
  case YUVK
}
public struct ICReturn: @unchecked Sendable {
  init() {}
}
public struct ICLegacyReturn: @unchecked Sendable {
  init() {}
}
public struct ICReturnConnectionError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnConnectionErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var closedSessionSuddenly: ICReturnConnectionError.Code { .closedSessionSuddenly }
  public static var driverExited: ICReturnConnectionError.Code { .driverExited }
  public static var ejectFailed: ICReturnConnectionError.Code { .ejectFailed }
  public static var ejectedSuddenly: ICReturnConnectionError.Code { .ejectedSuddenly }
  public static var failedToOpen: ICReturnConnectionError.Code { .failedToOpen }
  public static var failedToOpenDevice: ICReturnConnectionError.Code { .failedToOpenDevice }
  public static var sessionAlreadyOpen: ICReturnConnectionError.Code { .sessionAlreadyOpen }
  public static var notAuthorizedToOpenDevice: ICReturnConnectionError.Code { .notAuthorizedToOpenDevice }
}
extension ICReturnConnectionError { public enum Code: Int, Sendable {
  /// `catch ICReturnConnectionError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnConnectionError)?.code == code }
  case closedSessionSuddenly
  case driverExited
  case ejectedSuddenly
  case ejectFailed
  case failedToOpen
  case failedToOpenDevice
  case sessionAlreadyOpen
  case notAuthorizedToOpenDevice
} }
public struct ICReturnDownloadError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnDownloadErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var fileWritable: ICReturnDownloadError.Code { .fileWritable }
  public static var pathInvalid: ICReturnDownloadError.Code { .pathInvalid }
}
extension ICReturnDownloadError { public enum Code: Int, Sendable {
  /// `catch ICReturnDownloadError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnDownloadError)?.code == code }
  case fileWritable
  case pathInvalid
} }
public struct ICReturnMetadataError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnMetadataErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var alreadyFetching: ICReturnMetadataError.Code { .alreadyFetching }
  public static var canceled: ICReturnMetadataError.Code { .canceled }
  public static var invalid: ICReturnMetadataError.Code { .invalid }
  public static var notAvailable: ICReturnMetadataError.Code { .notAvailable }
}
extension ICReturnMetadataError { public enum Code: Int, Sendable {
  /// `catch ICReturnMetadataError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnMetadataError)?.code == code }
  case alreadyFetching
  case canceled
  case invalid
  case notAvailable
} }
public struct ICReturnObjectError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnObjectErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var codeObjectDoesNotExist: ICReturnObjectError.Code { .codeObjectDoesNotExist }
  public static var codeObjectDataOffsetInvalid: ICReturnObjectError.Code { .codeObjectDataOffsetInvalid }
  public static var codeObjectCouldNotBeRead: ICReturnObjectError.Code { .codeObjectCouldNotBeRead }
  public static var codeObjectDataEmpty: ICReturnObjectError.Code { .codeObjectDataEmpty }
  public static var codeObjectDataRequestTooLarge: ICReturnObjectError.Code { .codeObjectDataRequestTooLarge }
}
extension ICReturnObjectError { public enum Code: Int, Sendable {
  /// `catch ICReturnObjectError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnObjectError)?.code == code }
  case codeObjectCouldNotBeRead
  case codeObjectDataEmpty
  case codeObjectDataOffsetInvalid
  case codeObjectDataRequestTooLarge
  case codeObjectDoesNotExist
} }
public struct ICReturnPTPDeviceError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnPTPDeviceErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var failedToSendCommand: ICReturnPTPDeviceError.Code { .failedToSendCommand }
  public static var notAuthorizedToSendCommand: ICReturnPTPDeviceError.Code { .notAuthorizedToSendCommand }
}
extension ICReturnPTPDeviceError { public enum Code: Int, Sendable {
  /// `catch ICReturnPTPDeviceError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnPTPDeviceError)?.code == code }
  case failedToSendCommand
  case notAuthorizedToSendCommand
} }
public struct ICReturnThumbnailError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "ICReturnThumbnailErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var alreadyFetching: ICReturnThumbnailError.Code { .alreadyFetching }
  public static var canceled: ICReturnThumbnailError.Code { .canceled }
  public static var invalid: ICReturnThumbnailError.Code { .invalid }
  public static var notAvailable: ICReturnThumbnailError.Code { .notAvailable }
}
extension ICReturnThumbnailError { public enum Code: Int, Sendable {
  /// `catch ICReturnThumbnailError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? ICReturnThumbnailError)?.code == code }
  case alreadyFetching
  case canceled
  case invalid
  case notAvailable
} }
public struct ICAuthorizationStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let authorized = ICAuthorizationStatus(rawValue: "ICAuthorizationStatusAuthorized")
  public static let denied = ICAuthorizationStatus(rawValue: "ICAuthorizationStatusDenied")
  public static let notDetermined = ICAuthorizationStatus(rawValue: "ICAuthorizationStatusNotDetermined")
  public static let restricted = ICAuthorizationStatus(rawValue: "ICAuthorizationStatusRestricted")
}
public enum ICMediaPresentation: UInt, Sendable {
  case convertedAssets = 1
  case originalAssets = 2
}
public let ICScannerStatusRequestsOverviewScan: String = "ICScannerStatusRequestsOverviewScan"
public let ICScannerStatusWarmingUp: String = "ICScannerStatusWarmingUp"
public let ICScannerStatusWarmUpDone: String = "ICScannerStatusWarmUpDone"
public let ICButtonTypeCopy: String = "ICButtonTypeCopy"
public let ICButtonTypeMail: String = "ICButtonTypeMail"
public let ICButtonTypePrint: String = "ICButtonTypePrint"
public let ICButtonTypeScan: String = "ICButtonTypeScan"
public let ICButtonTypeTransfer: String = "ICButtonTypeTransfer"
public let ICButtonTypeWeb: String = "ICButtonTypeWeb"
public let ICErrorDomain: String = "com.apple.ImageCaptureCore"
public let ICRunLoopMode: String = "ICRunLoopMode"
