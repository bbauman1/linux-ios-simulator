// The names of Apple's ManagedApp, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Security

func _missing<T>(_ what: String = #function) -> T { fatalError("ManagedApp: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ManagedAppConfigurationProvider: NSObject, @unchecked Sendable {
  open func configurations<Configuration>(_ a: Configuration.Type) async -> some AsyncSequence<Optional<Configuration>, Never> { AsyncStream<Optional<Configuration>> { $0.finish() } }
}
open class ManagedAppCertificatesProvider: NSObject, @unchecked Sendable {
  public var identifiers: some AsyncSequence<Array<String>, Never> { AsyncStream<Array<String>> { $0.finish() } }
  open func certificate(withIdentifier: String) async throws(ManagedAppError) -> SecCertificate { _missing("certificate") }
}
open class ManagedAppIdentitiesProvider: NSObject, @unchecked Sendable {
  public var identifiers: some AsyncSequence<Array<String>, Never> { AsyncStream<Array<String>> { $0.finish() } }
  open func identity(withIdentifier: String) async throws(ManagedAppError) -> SecIdentity { _missing("identity") }
}
open class ManagedAppPasswordsProvider: NSObject, @unchecked Sendable {
  public var identifiers: some AsyncSequence<Array<String>, Never> { AsyncStream<Array<String>> { $0.finish() } }
  open func password(withIdentifier: String) async throws(ManagedAppError) -> String { "" }
}
public enum ManagedAppError: Swift.Error, Sendable, LocalizedError {
  case invalidIdentifier
  case internalError
  case serverError
}
public protocol ManagedAppConfigurationDecodingError {
  var code: ManagedAppConfigurationDecodingErrorCode { get }
  var message: String { get }
}
extension ManagedAppConfigurationDecodingError {
  public var code: ManagedAppConfigurationDecodingErrorCode { [] }
  public var message: String { "" }
}
public struct ManagedAppConfigurationDecodingErrorCode: OptionSet, @unchecked Sendable, Codable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static var dataCorrupted: Int { 0 }
  public static var firstReserved: Int { 0 }
  public static var generic: Int { 0 }
  public static var keyNotFound: Int { 0 }
  public static var timeout: Int { 0 }
  public static var typeMismatch: Int { 0 }
  public static var valueNotFound: Int { 0 }
}
