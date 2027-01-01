@_exported import Foundation

public let DCErrorDomain = "com.apple.devicecheck.error"
public struct DCError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknownSystemFailure, featureUnsupported, invalidInput, invalidKey, serverUnavailable }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { DCErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let unknownSystemFailure = Code.unknownSystemFailure, featureUnsupported = Code.featureUnsupported, invalidInput = Code.invalidInput, invalidKey = Code.invalidKey, serverUnavailable = Code.serverUnavailable
}

/// Neither service works in Apple's simulator, and they do not work here either.
/*@objc(DCDevice)*/ open class DCDevice: NSObject, @unchecked Sendable {
  /*@objc(currentDevice)*/ public static let current = DCDevice()
  /*@objc(supported)*/ open var isSupported: Bool { /*@objc(isSupported)*/ get { false } }
  @preconcurrency /*@objc(generateTokenWithCompletionHandler:)*/ open func generateToken(completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateToken() async throws -> Data { throw DCError(.featureUnsupported) }
}
/*@objc(DCAppAttestService)*/ open class DCAppAttestService: NSObject, @unchecked Sendable {
  /*@objc(sharedService)*/ public static let shared = DCAppAttestService()
  /*@objc(supported)*/ open var isSupported: Bool { /*@objc(isSupported)*/ get { false } }
  @preconcurrency /*@objc(generateKeyWithCompletionHandler:)*/ open func generateKey(completionHandler: @escaping @Sendable (String?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateKey() async throws -> String { throw DCError(.featureUnsupported) }
  @preconcurrency /*@objc(attestKey:clientDataHash:completionHandler:)*/ open func attestKey(_ keyId: String, clientDataHash: Data, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
  @preconcurrency /*@objc(generateAssertion:clientDataHash:completionHandler:)*/ open func generateAssertion(_ keyId: String, clientDataHash: Data, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateAssertion(_ keyId: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
}
