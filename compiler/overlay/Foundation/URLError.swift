// URLError, and the errors that an NSError turns into when Swift code asks for one by type.
import FoundationEssentials

/// An error type that can be made from an NSError, which is what `catch let error as URLError` needs.
public protocol _ObjectiveCBridgeableError: Error {
  init?(_bridgedNSError error: __shared NSError)
}
// The runtime finds this by name.
public func _bridgeNSErrorToError<T: _ObjectiveCBridgeableError>(_ error: NSError, out: UnsafeMutablePointer<T>) -> Bool {
  guard let value = T(_bridgedNSError: error) else { return false }
  out.initialize(to: value)
  return true
}

extension CocoaError: _ObjectiveCBridgeableError {
  public init?(_bridgedNSError error: __shared NSError) {
    guard error.domain == NSCocoaErrorDomain else { return nil }
    self.init(Code(rawValue: Int(error.code)), userInfo: error.userInfo)
  }
}
extension POSIXError: _ObjectiveCBridgeableError {
  /// As with stock Swift, the error keeps only its code.
  public init(_ code: Code, userInfo: [String: Any]) { self.init(code) }
  public init?(_bridgedNSError error: __shared NSError) {
    guard error.domain == NSPOSIXErrorDomain, let code = Code(rawValue: Int32(error.code)) else { return nil }
    self.init(code)
  }
}

/// An error from loading a URL.
public struct URLError: Error, CustomNSError, Hashable, _ObjectiveCBridgeableError, @unchecked Sendable {
  public struct Code: RawRepresentable, Hashable, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? URLError)?.code == code }
  }
  public let code: Code
  public let userInfo: [String: Any]
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code; self.userInfo = userInfo }
  public init?(_bridgedNSError error: __shared NSError) {
    guard error.domain == NSURLErrorDomain else { return nil }
    self.init(Code(rawValue: Int(error.code)), userInfo: error.userInfo)
  }
  public static var errorDomain: String { NSURLErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorUserInfo: [String: Any] { userInfo }
  public var failingURL: URL? { userInfo[NSURLErrorFailingURLErrorKey] as? URL }
  public var failureURLString: String? { userInfo[NSURLErrorFailingURLStringErrorKey] as? String }
  public var downloadTaskResumeData: Data? { userInfo[NSURLSessionDownloadTaskResumeData] as? Data }
  public static func == (a: Self, b: Self) -> Bool { a.code == b.code && (a.userInfo as NSDictionary).isEqual(b.userInfo as NSDictionary) }
  public func hash(into hasher: inout Hasher) { hasher.combine(code) }
}

extension URLError.Code {
  public static var unknown: Self { Self(rawValue: -1) }
  public static var cancelled: Self { Self(rawValue: -999) }
  public static var backgroundSessionRequiresSharedContainer: Self { Self(rawValue: -995) }
  public static var backgroundSessionInUseByAnotherProcess: Self { Self(rawValue: -996) }
  public static var backgroundSessionWasDisconnected: Self { Self(rawValue: -997) }
  public static var appTransportSecurityRequiresSecureConnection: Self { Self(rawValue: -1022) }
  public static var badURL: Self { Self(rawValue: -1000) }
  public static var timedOut: Self { Self(rawValue: -1001) }
  public static var unsupportedURL: Self { Self(rawValue: -1002) }
  public static var cannotFindHost: Self { Self(rawValue: -1003) }
  public static var cannotConnectToHost: Self { Self(rawValue: -1004) }
  public static var networkConnectionLost: Self { Self(rawValue: -1005) }
  public static var dnsLookupFailed: Self { Self(rawValue: -1006) }
  public static var httpTooManyRedirects: Self { Self(rawValue: -1007) }
  public static var resourceUnavailable: Self { Self(rawValue: -1008) }
  public static var notConnectedToInternet: Self { Self(rawValue: -1009) }
  public static var redirectToNonExistentLocation: Self { Self(rawValue: -1010) }
  public static var badServerResponse: Self { Self(rawValue: -1011) }
  public static var userCancelledAuthentication: Self { Self(rawValue: -1012) }
  public static var userAuthenticationRequired: Self { Self(rawValue: -1013) }
  public static var zeroByteResource: Self { Self(rawValue: -1014) }
  public static var cannotDecodeRawData: Self { Self(rawValue: -1015) }
  public static var cannotDecodeContentData: Self { Self(rawValue: -1016) }
  public static var cannotParseResponse: Self { Self(rawValue: -1017) }
  public static var internationalRoamingOff: Self { Self(rawValue: -1018) }
  public static var callIsActive: Self { Self(rawValue: -1019) }
  public static var dataNotAllowed: Self { Self(rawValue: -1020) }
  public static var requestBodyStreamExhausted: Self { Self(rawValue: -1021) }
  public static var fileDoesNotExist: Self { Self(rawValue: -1100) }
  public static var fileIsDirectory: Self { Self(rawValue: -1101) }
  public static var noPermissionsToReadFile: Self { Self(rawValue: -1102) }
  public static var dataLengthExceedsMaximum: Self { Self(rawValue: -1103) }
  public static var secureConnectionFailed: Self { Self(rawValue: -1200) }
  public static var serverCertificateHasBadDate: Self { Self(rawValue: -1201) }
  public static var serverCertificateUntrusted: Self { Self(rawValue: -1202) }
  public static var serverCertificateHasUnknownRoot: Self { Self(rawValue: -1203) }
  public static var serverCertificateNotYetValid: Self { Self(rawValue: -1204) }
  public static var clientCertificateRejected: Self { Self(rawValue: -1205) }
  public static var clientCertificateRequired: Self { Self(rawValue: -1206) }
  public static var cannotLoadFromNetwork: Self { Self(rawValue: -2000) }
  public static var cannotCreateFile: Self { Self(rawValue: -3000) }
  public static var cannotOpenFile: Self { Self(rawValue: -3001) }
  public static var cannotCloseFile: Self { Self(rawValue: -3002) }
  public static var cannotWriteToFile: Self { Self(rawValue: -3003) }
  public static var cannotRemoveFile: Self { Self(rawValue: -3004) }
  public static var cannotMoveFile: Self { Self(rawValue: -3005) }
  public static var downloadDecodingFailedMidStream: Self { Self(rawValue: -3006) }
  public static var downloadDecodingFailedToComplete: Self { Self(rawValue: -3007) }
}
extension URLError {
  public static var unknown: Code { .unknown }
  public static var cancelled: Code { .cancelled }
  public static var backgroundSessionRequiresSharedContainer: Code { .backgroundSessionRequiresSharedContainer }
  public static var backgroundSessionInUseByAnotherProcess: Code { .backgroundSessionInUseByAnotherProcess }
  public static var backgroundSessionWasDisconnected: Code { .backgroundSessionWasDisconnected }
  public static var appTransportSecurityRequiresSecureConnection: Code { .appTransportSecurityRequiresSecureConnection }
  public static var badURL: Code { .badURL }
  public static var timedOut: Code { .timedOut }
  public static var unsupportedURL: Code { .unsupportedURL }
  public static var cannotFindHost: Code { .cannotFindHost }
  public static var cannotConnectToHost: Code { .cannotConnectToHost }
  public static var networkConnectionLost: Code { .networkConnectionLost }
  public static var dnsLookupFailed: Code { .dnsLookupFailed }
  public static var httpTooManyRedirects: Code { .httpTooManyRedirects }
  public static var resourceUnavailable: Code { .resourceUnavailable }
  public static var notConnectedToInternet: Code { .notConnectedToInternet }
  public static var redirectToNonExistentLocation: Code { .redirectToNonExistentLocation }
  public static var badServerResponse: Code { .badServerResponse }
  public static var userCancelledAuthentication: Code { .userCancelledAuthentication }
  public static var userAuthenticationRequired: Code { .userAuthenticationRequired }
  public static var zeroByteResource: Code { .zeroByteResource }
  public static var cannotDecodeRawData: Code { .cannotDecodeRawData }
  public static var cannotDecodeContentData: Code { .cannotDecodeContentData }
  public static var cannotParseResponse: Code { .cannotParseResponse }
  public static var internationalRoamingOff: Code { .internationalRoamingOff }
  public static var callIsActive: Code { .callIsActive }
  public static var dataNotAllowed: Code { .dataNotAllowed }
  public static var requestBodyStreamExhausted: Code { .requestBodyStreamExhausted }
  public static var fileDoesNotExist: Code { .fileDoesNotExist }
  public static var fileIsDirectory: Code { .fileIsDirectory }
  public static var noPermissionsToReadFile: Code { .noPermissionsToReadFile }
  public static var dataLengthExceedsMaximum: Code { .dataLengthExceedsMaximum }
  public static var secureConnectionFailed: Code { .secureConnectionFailed }
  public static var serverCertificateHasBadDate: Code { .serverCertificateHasBadDate }
  public static var serverCertificateUntrusted: Code { .serverCertificateUntrusted }
  public static var serverCertificateHasUnknownRoot: Code { .serverCertificateHasUnknownRoot }
  public static var serverCertificateNotYetValid: Code { .serverCertificateNotYetValid }
  public static var clientCertificateRejected: Code { .clientCertificateRejected }
  public static var clientCertificateRequired: Code { .clientCertificateRequired }
  public static var cannotLoadFromNetwork: Code { .cannotLoadFromNetwork }
  public static var cannotCreateFile: Code { .cannotCreateFile }
  public static var cannotOpenFile: Code { .cannotOpenFile }
  public static var cannotCloseFile: Code { .cannotCloseFile }
  public static var cannotWriteToFile: Code { .cannotWriteToFile }
  public static var cannotRemoveFile: Code { .cannotRemoveFile }
  public static var cannotMoveFile: Code { .cannotMoveFile }
  public static var downloadDecodingFailedMidStream: Code { .downloadDecodingFailedMidStream }
  public static var downloadDecodingFailedToComplete: Code { .downloadDecodingFailedToComplete }
}

/// The C constant of AppleNames.h, which Swift doesn't find by itself
public let NSURLErrorBackgroundTaskCancelledReasonKey = "NSURLErrorBackgroundTaskCancelledReasonKey"

/// `catch POSIXError.ENOENT`
public func ~= (code: POSIXErrorCode, error: any Error) -> Bool { (error as? POSIXError)?.code == code }
extension URLError {
  public enum NetworkUnavailableReason: Int, Sendable { case cellular, expensive, constrained }
  /// The simulator's network has no limits, so no request fails for this reason.
  public var networkUnavailableReason: NetworkUnavailableReason? { nil }
  public enum BackgroundTaskCancelledReason: Int, Sendable { case userForceQuitApplication, backgroundUpdatesDisabled, insufficientSystemResources }
  /// Why the system ended a download of a background session. It doesn't do that here.
  public var backgroundTaskCancelledReason: BackgroundTaskCancelledReason? { (errorUserInfo[NSURLErrorBackgroundTaskCancelledReasonKey] as? Int).flatMap(BackgroundTaskCancelledReason.init) }
  public var downloadTaskResumeData: Data? { errorUserInfo[NSURLSessionDownloadTaskResumeData] as? Data }
}

// The numbers that GNUstep's header lacks
public var NSURLErrorAppTransportSecurityRequiresSecureConnection: Int { -1022 }
public var NSURLErrorBackgroundSessionRequiresSharedContainer: Int { -995 }
public var NSURLErrorBackgroundSessionInUseByAnotherProcess: Int { -996 }
public var NSURLErrorBackgroundSessionWasDisconnected: Int { -997 }
public var NSURLErrorFileOutsideSafeArea: Int { -1104 }
