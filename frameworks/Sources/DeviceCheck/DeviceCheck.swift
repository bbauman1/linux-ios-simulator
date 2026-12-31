@_exported import Foundation

public struct DCError: Error, CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknownSystemFailure, featureUnsupported, invalidInput, invalidKey, serverUnavailable }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { "com.apple.devicecheck.error" }
  public var errorCode: Int { code.rawValue }
  public static let unknownSystemFailure = Code.unknownSystemFailure, featureUnsupported = Code.featureUnsupported, invalidInput = Code.invalidInput, invalidKey = Code.invalidKey, serverUnavailable = Code.serverUnavailable
}

/// Neither service works in Apple's simulator, and they do not work here either.
open class DCDevice: NSObject, @unchecked Sendable {
  public static let current = DCDevice()
  open var isSupported: Bool { false }
  @preconcurrency open func generateToken(completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateToken() async throws -> Data { throw DCError(.featureUnsupported) }
}
open class DCAppAttestService: NSObject, @unchecked Sendable {
  public static let shared = DCAppAttestService()
  open var isSupported: Bool { false }
  @preconcurrency open func generateKey(completionHandler: @escaping @Sendable (String?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateKey() async throws -> String { throw DCError(.featureUnsupported) }
  @preconcurrency open func attestKey(_ keyId: String, clientDataHash: Data, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func attestKey(_ keyId: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
  @preconcurrency open func generateAssertion(_ keyId: String, clientDataHash: Data, completionHandler: @escaping @Sendable (Data?, (any Error)?) -> Void) { completionHandler(nil, DCError(.featureUnsupported)) }
  open func generateAssertion(_ keyId: String, clientDataHash: Data) async throws -> Data { throw DCError(.featureUnsupported) }
}
