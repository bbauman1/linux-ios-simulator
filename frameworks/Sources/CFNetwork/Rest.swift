// Names of CFNetwork that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("CFNetwork: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("CFNetwork: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public enum CFNetworkErrors: Int32, Sendable {
  case cfHostErrorHostNotFound = 1
  case cfHostErrorUnknown = 2
  case cfsocksErrorUnknownClientVersion = 100
  case cfsocksErrorUnsupportedServerVersion = 101
  case cfsocks4ErrorRequestFailed = 110
  case cfsocks4ErrorIdentdFailed = 111
  case cfsocks4ErrorIdConflict = 112
  case cfsocks4ErrorUnknownStatusCode = 113
  case cfsocks5ErrorBadState = 120
  case cfsocks5ErrorBadResponseAddr = 121
  case cfsocks5ErrorBadCredentials = 122
  case cfsocks5ErrorUnsupportedNegotiationMethod = 123
  case cfsocks5ErrorNoAcceptableMethod = 124
  case cfftpErrorUnexpectedStatusCode = 200
  case cfErrorHTTPAuthenticationTypeUnsupported = 300
  case cfErrorHTTPBadCredentials = 301
  case cfErrorHTTPConnectionLost = 302
  case cfErrorHTTPParseFailure = 303
  case cfErrorHTTPRedirectionLoopDetected = 304
  case cfErrorHTTPBadURL = 305
  case cfErrorHTTPProxyConnectionFailure = 306
  case cfErrorHTTPBadProxyCredentials = 307
  case cfErrorPACFileError = 308
  case cfErrorPACFileAuth = 309
  case cfErrorHTTPSProxyConnectionFailure = 310
  case cfStreamErrorHTTPSProxyFailureUnexpectedResponseToCONNECTMethod = 311
  case cfurlErrorUnknown = -998
  case cfurlErrorCancelled = -999
  case cfurlErrorBadURL = -1000
  case cfurlErrorTimedOut = -1001
  case cfurlErrorUnsupportedURL = -1002
  case cfurlErrorCannotFindHost = -1003
  case cfurlErrorCannotConnectToHost = -1004
  case cfurlErrorNetworkConnectionLost = -1005
  case cfurlErrorDNSLookupFailed = -1006
  case cfurlErrorHTTPTooManyRedirects = -1007
  case cfurlErrorResourceUnavailable = -1008
  case cfurlErrorNotConnectedToInternet = -1009
  case cfurlErrorRedirectToNonExistentLocation = -1010
  case cfurlErrorBadServerResponse = -1011
  case cfurlErrorUserCancelledAuthentication = -1012
  case cfurlErrorUserAuthenticationRequired = -1013
  case cfurlErrorZeroByteResource = -1014
  case cfurlErrorCannotDecodeRawData = -1015
  case cfurlErrorCannotDecodeContentData = -1016
  case cfurlErrorCannotParseResponse = -1017
  case cfurlErrorInternationalRoamingOff = -1018
  case cfurlErrorCallIsActive = -1019
  case cfurlErrorDataNotAllowed = -1020
  case cfurlErrorRequestBodyStreamExhausted = -1021
  case cfurlErrorFileDoesNotExist = -1100
  case cfurlErrorFileIsDirectory = -1101
  case cfurlErrorNoPermissionsToReadFile = -1102
  case cfurlErrorDataLengthExceedsMaximum = -1103
  case cfurlErrorSecureConnectionFailed = -1200
  case cfurlErrorServerCertificateHasBadDate = -1201
  case cfurlErrorServerCertificateUntrusted = -1202
  case cfurlErrorServerCertificateHasUnknownRoot = -1203
  case cfurlErrorServerCertificateNotYetValid = -1204
  case cfurlErrorClientCertificateRejected = -1205
  case cfurlErrorClientCertificateRequired = -1206
  case cfurlErrorCannotLoadFromNetwork = -2000
  case cfurlErrorCannotCreateFile = -3000
  case cfurlErrorCannotOpenFile = -3001
  case cfurlErrorCannotCloseFile = -3002
  case cfurlErrorCannotWriteToFile = -3003
  case cfurlErrorCannotRemoveFile = -3004
  case cfurlErrorCannotMoveFile = -3005
  case cfurlErrorDownloadDecodingFailedMidStream = -3006
  case cfurlErrorDownloadDecodingFailedToComplete = -3007
  case cfhttpCookieCannotParseCookieFile = -4000
  case cfNetServiceErrorUnknown = -72000
  case cfNetServiceErrorCollision = -72001
  case cfNetServiceErrorNotFound = -72002
  case cfNetServiceErrorInProgress = -72003
  case cfNetServiceErrorBadArgument = -72004
  case cfNetServiceErrorCancel = -72005
  case cfNetServiceErrorInvalid = -72006
  case cfNetServiceErrorTimeout = -72007
  case cfNetServiceErrorDNSServiceFailure = -73000
  case cfurlErrorAppTransportSecurityRequiresSecureConnection = -1022
  case cfurlErrorBackgroundSessionInUseByAnotherProcess = -996
  case cfurlErrorBackgroundSessionWasDisconnected = -997
  case cfurlErrorFileOutsideSafeArea = -1104
}
open class CFHost: NSObject, @unchecked Sendable {
}
public enum CFHostInfoType: Int32, Sendable {
  case addresses = 0
  case names = 1
  case reachability = 2
}
public struct CFHostClientContext: @unchecked Sendable {
  public var info: UnsafeMutableRawPointer? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? 0 } set { _version = newValue } }
  public init() {  }
}
open class CFHTTPAuthentication: NSObject, @unchecked Sendable {
}
open class CFNetDiagnostic: NSObject, @unchecked Sendable {
}
public enum CFNetDiagnosticStatusValues: Int32, Sendable {
  case noErr = 0
  case err = -66560
  case connectionUp = -66559
  case connectionIndeterminate = -66558
  case connectionDown = -66557
}
open class CFNetService: NSObject, @unchecked Sendable {
}
open class CFNetServiceBrowser: NSObject, @unchecked Sendable {
}
public struct CFNetServiceBrowserFlags: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFOptionFlags
  public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
  public static let isDefault = CFNetServiceBrowserFlags(rawValue: 4)
  public static let isDomain = CFNetServiceBrowserFlags(rawValue: 1)
  public static let isRegistrationDomain = CFNetServiceBrowserFlags(rawValue: 2)
  public static let moreComing = CFNetServiceBrowserFlags(rawValue: 3)
  public static let remove = CFNetServiceBrowserFlags(rawValue: 4)
}
open class CFNetServiceMonitor: NSObject, @unchecked Sendable {
}
public enum CFNetServiceMonitorType: Int32, Sendable {
  case TXT = 1
}
public struct CFNetServiceClientContext: @unchecked Sendable {
  public var info: UnsafeMutableRawPointer? = nil
  private var _version: CFIndex?; public var version: CFIndex { get { _version ?? 0 } set { _version = newValue } }
  public init() {  }
}
public struct CFNetServiceRegisterFlags: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: CFOptionFlags
  public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
  public static let noAutoRename = CFNetServiceRegisterFlags(rawValue: 1)
}
public enum CFNetServicesError: Int32, Swift.Error, Sendable {
  case unknown = -72000
  case collision = -72001
  case notFound = -72002
  case inProgress = -72003
  case badArgument = -72004
  case cancel = -72005
  case invalid = -72006
  case timeout = -72007
  case missingRequiredConfiguration = -72008
}
public enum CFStreamErrorHTTP: Int32, Sendable {
  case parseFailure = -1
  case redirectionLoop = -2
  case badURL = -3
}
public enum CFStreamErrorHTTPAuthentication: Int32, Sendable {
  case typeUnsupported = -1000
  case badUserName = -1001
  case badPassword = -1002
}
nonisolated(unsafe) public let kCFURLErrorFailingURLErrorKey: CFString = "kCFURLErrorFailingURLErrorKey"
nonisolated(unsafe) public let kCFURLErrorFailingURLStringErrorKey: CFString = "kCFURLErrorFailingURLStringErrorKey"
nonisolated(unsafe) public let kCFGetAddrInfoFailureKey: CFString = "kCFGetAddrInfoFailureKey"
nonisolated(unsafe) public let kCFSOCKSStatusCodeKey: CFString = "kCFSOCKSStatusCodeKey"
nonisolated(unsafe) public let kCFSOCKSVersionKey: CFString = "kCFSOCKSVersionKey"
nonisolated(unsafe) public let kCFSOCKSNegotiationMethodKey: CFString = "kCFSOCKSNegotiationMethodKey"
nonisolated(unsafe) public let kCFDNSServiceFailureKey: CFString = "kCFDNSServiceFailureKey"
nonisolated(unsafe) public let kCFFTPStatusCodeKey: CFString = "kCFFTPStatusCodeKey"
nonisolated(unsafe) public let kCFErrorDomainCFNetwork: CFString = "kCFErrorDomainCFNetwork"
nonisolated(unsafe) public let kCFErrorDomainWinSock: CFString = "kCFErrorDomainWinSock"
public func CFHostCreateCopy(_ a: CFAllocator?, _ b: CFHost) -> Unmanaged<CFHost> { _missing("CFHostCreateCopy") }
public func CFHostGetReachability(_ a: CFHost, _ b: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFData>? { _idle(); return nil }
public func CFHostGetTypeID() -> CFTypeID { _missing("CFHostGetTypeID") }
public func CFHostScheduleWithRunLoop(_ a: CFHost, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFHostUnscheduleFromRunLoop(_ a: CFHost, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetworkCopyProxiesForAutoConfigurationScript(_ a: CFString, _ b: CFURL, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>?) -> Unmanaged<CFArray>? { _idle(); return nil }
nonisolated(unsafe) public let kCFProxyAutoConfigurationHTTPResponseKey: CFString = "kCFProxyAutoConfigurationHTTPResponseKey"
nonisolated(unsafe) public let kCFNetworkProxiesExceptionsList: CFString = "kCFNetworkProxiesExceptionsList"
nonisolated(unsafe) public let kCFNetworkProxiesExcludeSimpleHostnames: CFString = "kCFNetworkProxiesExcludeSimpleHostnames"
nonisolated(unsafe) public let kCFNetworkProxiesFTPEnable: CFString = "kCFNetworkProxiesFTPEnable"
nonisolated(unsafe) public let kCFNetworkProxiesFTPPassive: CFString = "kCFNetworkProxiesFTPPassive"
nonisolated(unsafe) public let kCFNetworkProxiesFTPPort: CFString = "kCFNetworkProxiesFTPPort"
nonisolated(unsafe) public let kCFNetworkProxiesFTPProxy: CFString = "kCFNetworkProxiesFTPProxy"
nonisolated(unsafe) public let kCFNetworkProxiesGopherEnable: CFString = "kCFNetworkProxiesGopherEnable"
nonisolated(unsafe) public let kCFNetworkProxiesGopherPort: CFString = "kCFNetworkProxiesGopherPort"
nonisolated(unsafe) public let kCFNetworkProxiesGopherProxy: CFString = "kCFNetworkProxiesGopherProxy"
nonisolated(unsafe) public let kCFNetworkProxiesHTTPSEnable: CFString = "kCFNetworkProxiesHTTPSEnable"
nonisolated(unsafe) public let kCFNetworkProxiesHTTPSPort: CFString = "kCFNetworkProxiesHTTPSPort"
nonisolated(unsafe) public let kCFNetworkProxiesHTTPSProxy: CFString = "kCFNetworkProxiesHTTPSProxy"
nonisolated(unsafe) public let kCFNetworkProxiesRTSPEnable: CFString = "kCFNetworkProxiesRTSPEnable"
nonisolated(unsafe) public let kCFNetworkProxiesRTSPPort: CFString = "kCFNetworkProxiesRTSPPort"
nonisolated(unsafe) public let kCFNetworkProxiesRTSPProxy: CFString = "kCFNetworkProxiesRTSPProxy"
nonisolated(unsafe) public let kCFNetworkProxiesSOCKSEnable: CFString = "kCFNetworkProxiesSOCKSEnable"
nonisolated(unsafe) public let kCFNetworkProxiesSOCKSPort: CFString = "kCFNetworkProxiesSOCKSPort"
nonisolated(unsafe) public let kCFNetworkProxiesSOCKSProxy: CFString = "kCFNetworkProxiesSOCKSProxy"
nonisolated(unsafe) public let kCFNetworkProxiesProxyAutoConfigEnable: CFString = "kCFNetworkProxiesProxyAutoConfigEnable"
nonisolated(unsafe) public let kCFNetworkProxiesProxyAutoConfigJavaScript: CFString = "kCFNetworkProxiesProxyAutoConfigJavaScript"
nonisolated(unsafe) public let kCFNetworkProxiesProxyAutoConfigURLString: CFString = "kCFNetworkProxiesProxyAutoConfigURLString"
nonisolated(unsafe) public let kCFNetworkProxiesProxyAutoDiscoveryEnable: CFString = "kCFNetworkProxiesProxyAutoDiscoveryEnable"
public func CFHTTPAuthenticationAppliesToRequest(_ a: CFHTTPAuthentication, _ b: CFHTTPMessage) -> Bool { _idle(); return false }
public func CFHTTPAuthenticationCopyDomains(_ a: CFHTTPAuthentication) -> Unmanaged<CFArray> { _idle(); return .passRetained(NSArray()) }
public func CFHTTPAuthenticationCopyMethod(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { _missing("CFHTTPAuthenticationCopyMethod") }
public func CFHTTPAuthenticationCopyRealm(_ a: CFHTTPAuthentication) -> Unmanaged<CFString> { _missing("CFHTTPAuthenticationCopyRealm") }
public func CFHTTPAuthenticationCreateFromResponse(_ a: CFAllocator?, _ b: CFHTTPMessage) -> Unmanaged<CFHTTPAuthentication> { _missing("CFHTTPAuthenticationCreateFromResponse") }
public func CFHTTPAuthenticationGetTypeID() -> CFTypeID { _missing("CFHTTPAuthenticationGetTypeID") }
public func CFHTTPAuthenticationIsValid(_ a: CFHTTPAuthentication, _ b: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFHTTPAuthenticationRequiresAccountDomain(_ a: CFHTTPAuthentication) -> Bool { _idle(); return false }
public func CFHTTPAuthenticationRequiresOrderedRequests(_ a: CFHTTPAuthentication) -> Bool { _idle(); return false }
public func CFHTTPAuthenticationRequiresUserNameAndPassword(_ a: CFHTTPAuthentication) -> Bool { _idle(); return false }
nonisolated(unsafe) public let kCFHTTPAuthenticationAccountDomain: CFString = "kCFHTTPAuthenticationAccountDomain"
nonisolated(unsafe) public let kCFHTTPAuthenticationPassword: CFString = "kCFHTTPAuthenticationPassword"
nonisolated(unsafe) public let kCFHTTPAuthenticationSchemeKerberos: CFString = "kCFHTTPAuthenticationSchemeKerberos"
nonisolated(unsafe) public let kCFHTTPAuthenticationSchemeNTLM: CFString = "kCFHTTPAuthenticationSchemeNTLM"
nonisolated(unsafe) public let kCFHTTPAuthenticationSchemeNegotiate: CFString = "kCFHTTPAuthenticationSchemeNegotiate"
nonisolated(unsafe) public let kCFHTTPAuthenticationSchemeNegotiate2: CFString = "kCFHTTPAuthenticationSchemeNegotiate2"
nonisolated(unsafe) public let kCFHTTPAuthenticationSchemeXMobileMeAuthToken: CFString = "kCFHTTPAuthenticationSchemeXMobileMeAuthToken"
nonisolated(unsafe) public let kCFHTTPAuthenticationUsername: CFString = "kCFHTTPAuthenticationUsername"
public func CFHTTPMessageApplyCredentialDictionary(_ a: CFHTTPMessage, _ b: CFHTTPAuthentication, _ c: CFDictionary, _ d: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFHTTPMessageApplyCredentials(_ a: CFHTTPMessage, _ b: CFHTTPAuthentication, _ c: CFString?, _ d: CFString?, _ e: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFFTPCreateParsedResourceListing(_ a: CFAllocator?, _ b: UnsafePointer<UInt8>, _ c: CFIndex, _ d: UnsafeMutablePointer<Unmanaged<CFDictionary>?>?) -> CFIndex { _missing("CFFTPCreateParsedResourceListing") }
nonisolated(unsafe) public let kCFFTPResourceGroup: CFString = "kCFFTPResourceGroup"
nonisolated(unsafe) public let kCFFTPResourceLink: CFString = "kCFFTPResourceLink"
nonisolated(unsafe) public let kCFFTPResourceModDate: CFString = "kCFFTPResourceModDate"
nonisolated(unsafe) public let kCFFTPResourceMode: CFString = "kCFFTPResourceMode"
nonisolated(unsafe) public let kCFFTPResourceName: CFString = "kCFFTPResourceName"
nonisolated(unsafe) public let kCFFTPResourceOwner: CFString = "kCFFTPResourceOwner"
nonisolated(unsafe) public let kCFFTPResourceSize: CFString = "kCFFTPResourceSize"
nonisolated(unsafe) public let kCFFTPResourceType: CFString = "kCFFTPResourceType"
public func CFNetDiagnosticCreateWithStreams(_ a: CFAllocator?, _ b: CFReadStream?, _ c: CFWriteStream?) -> Unmanaged<CFNetDiagnostic> { _missing("CFNetDiagnosticCreateWithStreams") }
public func CFNetDiagnosticCreateWithURL(_ a: CFAllocator, _ b: CFURL) -> Unmanaged<CFNetDiagnostic> { _missing("CFNetDiagnosticCreateWithURL") }
public func CFNetDiagnosticSetName(_ a: CFNetDiagnostic, _ b: CFString) { _idle() }
public func CFNetServiceBrowserInvalidate(_ a: CFNetServiceBrowser) { _idle() }
public func CFNetServiceBrowserScheduleWithRunLoop(_ a: CFNetServiceBrowser, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetServiceBrowserGetTypeID() -> CFTypeID { _missing("CFNetServiceBrowserGetTypeID") }
public func CFNetServiceBrowserSearchForDomains(_ a: CFNetServiceBrowser, _ b: Bool, _ c: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetServiceBrowserSearchForServices(_ a: CFNetServiceBrowser, _ b: CFString, _ c: CFString, _ d: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetServiceBrowserStopSearch(_ a: CFNetServiceBrowser, _ b: UnsafeMutablePointer<CFStreamError>?) { _idle() }
public func CFNetServiceBrowserUnscheduleFromRunLoop(_ a: CFNetServiceBrowser, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetServiceCancel(_ a: CFNetService) { _idle() }
public func CFNetServiceCreate(_ a: CFAllocator?, _ b: CFString, _ c: CFString, _ d: CFString, _ e: Int32) -> Unmanaged<CFNetService> { _missing("CFNetServiceCreate") }
public func CFNetServiceCreateCopy(_ a: CFAllocator?, _ b: CFNetService) -> Unmanaged<CFNetService> { _missing("CFNetServiceCreateCopy") }
public func CFNetServiceCreateDictionaryWithTXTData(_ a: CFAllocator?, _ b: CFData) -> Unmanaged<CFDictionary>? { _idle(); return nil }
public func CFNetServiceCreateTXTDataWithDictionary(_ a: CFAllocator?, _ b: CFDictionary) -> Unmanaged<CFData>? { _idle(); return nil }
public func CFNetServiceGetAddressing(_ a: CFNetService) -> Unmanaged<CFArray>? { _idle(); return nil }
public func CFNetServiceGetDomain(_ a: CFNetService) -> Unmanaged<CFString> { _missing("CFNetServiceGetDomain") }
public func CFNetServiceGetName(_ a: CFNetService) -> Unmanaged<CFString> { _missing("CFNetServiceGetName") }
public func CFNetServiceGetPortNumber(_ a: CFNetService) -> Int32 { _idle(); return 0 }
public func CFNetServiceGetTXTData(_ a: CFNetService) -> Unmanaged<CFData>? { _idle(); return nil }
public func CFNetServiceGetTargetHost(_ a: CFNetService) -> Unmanaged<CFString>? { _idle(); return nil }
public func CFNetServiceGetType(_ a: CFNetService) -> Unmanaged<CFString> { _missing("CFNetServiceGetType") }
public func CFNetServiceGetTypeID() -> CFTypeID { _missing("CFNetServiceGetTypeID") }
public func CFNetServiceMonitorGetTypeID() -> CFTypeID { _missing("CFNetServiceMonitorGetTypeID") }
public func CFNetServiceMonitorInvalidate(_ a: CFNetServiceMonitor) { _idle() }
public func CFNetServiceMonitorScheduleWithRunLoop(_ a: CFNetServiceMonitor, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetServiceMonitorStart(_ a: CFNetServiceMonitor, _ b: CFNetServiceMonitorType, _ c: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetServiceMonitorStop(_ a: CFNetServiceMonitor, _ b: UnsafeMutablePointer<CFStreamError>?) { _idle() }
public func CFNetServiceMonitorUnscheduleFromRunLoop(_ a: CFNetServiceMonitor, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetServiceRegisterWithOptions(_ a: CFNetService, _ b: CFOptionFlags, _ c: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetServiceResolveWithTimeout(_ a: CFNetService, _ b: CFTimeInterval, _ c: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetServiceSetTXTData(_ a: CFNetService, _ b: CFData) -> Bool { _idle(); return false }
public func CFNetServiceUnscheduleFromRunLoop(_ a: CFNetService, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFNetServiceScheduleWithRunLoop(_ a: CFNetService, _ b: CFRunLoop, _ c: CFString) { _idle() }
public func CFReadStreamCreateForHTTPRequest(_ a: CFAllocator?, _ b: CFHTTPMessage) -> Unmanaged<CFReadStream> { _missing("CFReadStreamCreateForHTTPRequest") }
public func CFReadStreamCreateForStreamedHTTPRequest(_ a: CFAllocator?, _ b: CFHTTPMessage, _ c: CFReadStream) -> Unmanaged<CFReadStream> { _missing("CFReadStreamCreateForStreamedHTTPRequest") }
nonisolated(unsafe) public let kCFStreamPropertyHTTPAttemptPersistentConnection: CFString = "kCFStreamPropertyHTTPAttemptPersistentConnection"
nonisolated(unsafe) public let kCFStreamPropertyHTTPFinalRequest: CFString = "kCFStreamPropertyHTTPFinalRequest"
nonisolated(unsafe) public let kCFStreamPropertyHTTPFinalURL: CFString = "kCFStreamPropertyHTTPFinalURL"
nonisolated(unsafe) public let kCFStreamPropertyHTTPProxy: CFString = "kCFStreamPropertyHTTPProxy"
nonisolated(unsafe) public let kCFStreamPropertyHTTPProxyHost: CFString = "kCFStreamPropertyHTTPProxyHost"
nonisolated(unsafe) public let kCFStreamPropertyHTTPProxyPort: CFString = "kCFStreamPropertyHTTPProxyPort"
nonisolated(unsafe) public let kCFStreamPropertyHTTPRequestBytesWrittenCount: CFString = "kCFStreamPropertyHTTPRequestBytesWrittenCount"
nonisolated(unsafe) public let kCFStreamPropertyHTTPResponseHeader: CFString = "kCFStreamPropertyHTTPResponseHeader"
nonisolated(unsafe) public let kCFStreamPropertyHTTPSProxyHost: CFString = "kCFStreamPropertyHTTPSProxyHost"
nonisolated(unsafe) public let kCFStreamPropertyHTTPSProxyPort: CFString = "kCFStreamPropertyHTTPSProxyPort"
nonisolated(unsafe) public let kCFStreamPropertyHTTPShouldAutoredirect: CFString = "kCFStreamPropertyHTTPShouldAutoredirect"
public func CFWriteStreamCreateWithFTPURL(_ a: CFAllocator?, _ b: CFURL) -> Unmanaged<CFWriteStream> { _missing("CFWriteStreamCreateWithFTPURL") }
public func CFReadStreamCreateWithFTPURL(_ a: CFAllocator?, _ b: CFURL) -> Unmanaged<CFReadStream> { _missing("CFReadStreamCreateWithFTPURL") }
nonisolated(unsafe) public let kCFStreamPropertyFTPAttemptPersistentConnection: CFString = "kCFStreamPropertyFTPAttemptPersistentConnection"
nonisolated(unsafe) public let kCFStreamPropertyFTPFetchResourceInfo: CFString = "kCFStreamPropertyFTPFetchResourceInfo"
nonisolated(unsafe) public let kCFStreamPropertyFTPFileTransferOffset: CFString = "kCFStreamPropertyFTPFileTransferOffset"
nonisolated(unsafe) public let kCFStreamPropertyFTPPassword: CFString = "kCFStreamPropertyFTPPassword"
nonisolated(unsafe) public let kCFStreamPropertyFTPProxy: CFString = "kCFStreamPropertyFTPProxy"
nonisolated(unsafe) public let kCFStreamPropertyFTPProxyHost: CFString = "kCFStreamPropertyFTPProxyHost"
nonisolated(unsafe) public let kCFStreamPropertyFTPProxyPassword: CFString = "kCFStreamPropertyFTPProxyPassword"
nonisolated(unsafe) public let kCFStreamPropertyFTPProxyPort: CFString = "kCFStreamPropertyFTPProxyPort"
nonisolated(unsafe) public let kCFStreamPropertyFTPProxyUser: CFString = "kCFStreamPropertyFTPProxyUser"
nonisolated(unsafe) public let kCFStreamPropertyFTPResourceSize: CFString = "kCFStreamPropertyFTPResourceSize"
nonisolated(unsafe) public let kCFStreamPropertyFTPUsePassiveMode: CFString = "kCFStreamPropertyFTPUsePassiveMode"
nonisolated(unsafe) public let kCFStreamPropertyFTPUserName: CFString = "kCFStreamPropertyFTPUserName"
public func CFSocketStreamSOCKSGetError(_ a: UnsafePointer<CFStreamError>) -> Int32 { _idle(); return 0 }
public func CFSocketStreamSOCKSGetErrorSubdomain(_ a: UnsafePointer<CFStreamError>) -> Int32 { _idle(); return 0 }
public func CFStreamCreatePairWithSocketToCFHost(_ a: CFAllocator?, _ b: CFHost, _ c: Int32, _ d: UnsafeMutablePointer<Unmanaged<CFReadStream>?>?, _ e: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>?) { _idle() }
public func CFStreamCreatePairWithSocketToNetService(_ a: CFAllocator?, _ b: CFNetService, _ c: UnsafeMutablePointer<Unmanaged<CFReadStream>?>?, _ d: UnsafeMutablePointer<Unmanaged<CFWriteStream>?>?) { _idle() }
nonisolated(unsafe) public let kCFStreamNetworkServiceType: CFString = "kCFStreamNetworkServiceType"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeBackground: CFString = "kCFStreamNetworkServiceTypeBackground"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeCallSignaling: CFString = "kCFStreamNetworkServiceTypeCallSignaling"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVideo: CFString = "kCFStreamNetworkServiceTypeVideo"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVoIP: CFString = "kCFStreamNetworkServiceTypeVoIP"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeVoice: CFString = "kCFStreamNetworkServiceTypeVoice"
public let kCFStreamErrorDomainFTP: Int32 = 6
public let kCFStreamErrorDomainHTTP: Int32 = 4
public let kCFStreamErrorDomainMach: Int32 = 11
public let kCFStreamErrorDomainNetDB: Int32 = 12
public let kCFStreamErrorDomainNetServices: Int32 = 10
public let kCFStreamErrorDomainSystemConfiguration: Int32 = 13
// let kCFStreamErrorDomainWinSock: CFIndex
nonisolated(unsafe) public let kCFStreamPropertyConnectionIsCellular: CFString = "kCFStreamPropertyConnectionIsCellular"
nonisolated(unsafe) public let kCFStreamPropertyNoCellular: CFString = "kCFStreamPropertyNoCellular"
nonisolated(unsafe) public let kCFStreamPropertyProxyLocalBypass: CFString = "kCFStreamPropertyProxyLocalBypass"
nonisolated(unsafe) public let kCFStreamPropertySSLContext: CFString = "kCFStreamPropertySSLContext"
nonisolated(unsafe) public let kCFStreamPropertySSLPeerCertificates: CFString = "kCFStreamPropertySSLPeerCertificates"
nonisolated(unsafe) public let kCFStreamPropertySSLPeerTrust: CFString = "kCFStreamPropertySSLPeerTrust"
nonisolated(unsafe) public let kCFStreamPropertySSLSettings: CFString = "kCFStreamPropertySSLSettings"
nonisolated(unsafe) public let kCFStreamPropertySocketExtendedBackgroundIdleMode: CFString = "kCFStreamPropertySocketExtendedBackgroundIdleMode"
nonisolated(unsafe) public let kCFStreamPropertySocketRemoteHost: CFString = "kCFStreamPropertySocketRemoteHost"
nonisolated(unsafe) public let kCFStreamPropertySocketRemoteNetService: CFString = "kCFStreamPropertySocketRemoteNetService"
nonisolated(unsafe) public let kCFStreamSSLAllowsAnyRoot: CFString = "kCFStreamSSLAllowsAnyRoot"
nonisolated(unsafe) public let kCFStreamSSLAllowsExpiredCertificates: CFString = "kCFStreamSSLAllowsExpiredCertificates"
nonisolated(unsafe) public let kCFStreamSSLAllowsExpiredRoots: CFString = "kCFStreamSSLAllowsExpiredRoots"
nonisolated(unsafe) public let kCFStreamSSLCertificates: CFString = "kCFStreamSSLCertificates"
nonisolated(unsafe) public let kCFStreamSSLIsServer: CFString = "kCFStreamSSLIsServer"
nonisolated(unsafe) public let kCFStreamSSLLevel: CFString = "kCFStreamSSLLevel"
nonisolated(unsafe) public let kCFStreamSSLPeerName: CFString = "kCFStreamSSLPeerName"
nonisolated(unsafe) public let kCFStreamSSLValidatesCertificateChain: CFString = "kCFStreamSSLValidatesCertificateChain"
public let kCFStreamErrorSOCKS4IdConflict: Int = 93
public let kCFStreamErrorSOCKS4IdentdFailed: Int = 92
public let kCFStreamErrorSOCKS4RequestFailed: Int = 91
public let kCFStreamErrorSOCKS4SubDomainResponse: Int = 2
public let kCFStreamErrorSOCKS5SubDomainMethod: Int = 4
public let kCFStreamErrorSOCKS5SubDomainResponse: Int = 5
public let kCFStreamErrorSOCKS5SubDomainUserPass: Int = 3
public let kCFStreamErrorSOCKSSubDomainNone: Int = 0
public let kCFStreamErrorSOCKSSubDomainVersionCode: Int = 1
public let kSOCKS5NoAcceptableMethod: Int = 255
public let kCFStreamErrorSOCKS5BadResponseAddr: Int = 1
public let kCFStreamErrorSOCKS5BadState: Int = 2
public let kCFStreamErrorSOCKSUnknownClientVersion: Int = 3
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeAVStreaming: CFString = "kCFStreamNetworkServiceTypeAVStreaming"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeResponsiveAV: CFString = "kCFStreamNetworkServiceTypeResponsiveAV"
nonisolated(unsafe) public let kCFStreamNetworkServiceTypeResponsiveData: CFString = "kCFStreamNetworkServiceTypeResponsiveData"
nonisolated(unsafe) public let kCFStreamPropertyAllowConstrainedNetworkAccess: CFString = "kCFStreamPropertyAllowConstrainedNetworkAccess"
nonisolated(unsafe) public let kCFStreamPropertyAllowExpensiveNetworkAccess: CFString = "kCFStreamPropertyAllowExpensiveNetworkAccess"
nonisolated(unsafe) public let kCFStreamPropertyConnectionIsExpensive: CFString = "kCFStreamPropertyConnectionIsExpensive"

#if !SIM_OBJC_RUNTIME  // The Foundation of the compiler for Objective-C has these: CFProxies.swift and CFHosts.swift in compiler/overlay/Foundation.
public func CFHostCancelInfoResolution(_ a: CFHost, _ b: CFHostInfoType) { _idle() }
public func CFHostCreateWithAddress(_ a: CFAllocator?, _ b: CFData) -> Unmanaged<CFHost> { _missing("CFHostCreateWithAddress") }
public func CFHostCreateWithName(_ a: CFAllocator?, _ b: CFString) -> Unmanaged<CFHost> { _missing("CFHostCreateWithName") }
public func CFHostGetAddressing(_ a: CFHost, _ b: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? { _idle(); return nil }
public func CFHostGetNames(_ a: CFHost, _ b: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? { _idle(); return nil }
public func CFHostStartInfoResolution(_ a: CFHost, _ b: CFHostInfoType, _ c: UnsafeMutablePointer<CFStreamError>?) -> Bool { _idle(); return false }
public func CFNetworkCopyProxiesForURL(_ a: CFURL, _ b: CFDictionary) -> Unmanaged<CFArray> { _idle(); return .passRetained(NSArray()) }
nonisolated(unsafe) public let kCFProxyAutoConfigurationJavaScriptKey: CFString = "kCFProxyAutoConfigurationJavaScriptKey"
nonisolated(unsafe) public let kCFProxyAutoConfigurationURLKey: CFString = "kCFProxyAutoConfigurationURLKey"
nonisolated(unsafe) public let kCFProxyHostNameKey: CFString = "kCFProxyHostNameKey"
nonisolated(unsafe) public let kCFProxyPasswordKey: CFString = "kCFProxyPasswordKey"
nonisolated(unsafe) public let kCFProxyPortNumberKey: CFString = "kCFProxyPortNumberKey"
nonisolated(unsafe) public let kCFProxyTypeKey: CFString = "kCFProxyTypeKey"
nonisolated(unsafe) public let kCFProxyUsernameKey: CFString = "kCFProxyUsernameKey"
nonisolated(unsafe) public let kCFProxyTypeNone: CFString = "kCFProxyTypeNone"
nonisolated(unsafe) public let kCFProxyTypeAutoConfigurationURL: CFString = "kCFProxyTypeAutoConfigurationURL"
nonisolated(unsafe) public let kCFProxyTypeAutoConfigurationJavaScript: CFString = "kCFProxyTypeAutoConfigurationJavaScript"
nonisolated(unsafe) public let kCFProxyTypeFTP: CFString = "kCFProxyTypeFTP"
nonisolated(unsafe) public let kCFProxyTypeHTTP: CFString = "kCFProxyTypeHTTP"
nonisolated(unsafe) public let kCFProxyTypeHTTPS: CFString = "kCFProxyTypeHTTPS"
nonisolated(unsafe) public let kCFProxyTypeSOCKS: CFString = "kCFProxyTypeSOCKS"
#endif
