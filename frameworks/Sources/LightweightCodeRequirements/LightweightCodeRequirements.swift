// The names of Apple's LightweightCodeRequirements, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import Security

func _missing<T>(_ what: String = #function) -> T { fatalError("LightweightCodeRequirements: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct ProcessCodeRequirement: Codable, @unchecked Sendable {
  public init(_ a: OnDiskCodeRequirement) throws {  }
  public init(_ a: LaunchCodeRequirement) throws {  }
  init() {}
  @discardableResult public static func allOf(requirement: @escaping () -> [any ProcessConstraint]) throws -> ProcessCodeRequirement { throw _unavailable() }
  @discardableResult public static func anyOf(requirement: @escaping () -> [any ProcessConstraint]) throws -> ProcessCodeRequirement { throw _unavailable() }
}
public protocol ProcessConstraint {
}
public struct ProcessCodeSigningFlags: @unchecked Sendable {
  init() {}
}
extension ProcessCodeSigningFlags { public struct ValueSet: @unchecked Sendable {
  private var _which = ""
  public static var isAdhocSigned: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isAdhocSigned"; return it }
  public static var isCertificateExpirationEnforced: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isCertificateExpirationEnforced"; return it }
  public static var isCodeSignatureRequiredForAllExecutableCode: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isCodeSignatureRequiredForAllExecutableCode"; return it }
  public static var isDebuggable: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isDebuggable"; return it }
  public static var isDebugged: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isDebugged"; return it }
  public static var isDynamicLinkerPolicyHardened: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isDynamicLinkerPolicyHardened"; return it }
  public static var isDynamicallyValid: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isDynamicallyValid"; return it }
  public static var isHardenedRuntimeEnforced: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isHardenedRuntimeEnforced"; return it }
  public static var isLibraryValidationRequired: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isLibraryValidationRequired"; return it }
  public static var isPlatformSigned: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isPlatformSigned"; return it }
  public static var isSigned: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isSigned"; return it }
  public static var isSignedByLinker: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isSignedByLinker"; return it }
  public static var signalsBusErrorOnCodeSigningFailure: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "signalsBusErrorOnCodeSigningFailure"; return it }
  public static var terminatesOnCodeSigningFailure: ProcessCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "terminatesOnCodeSigningFailure"; return it }
  init() {}
} }
public struct ProcessConstraintBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: [any ProcessConstraint]...) -> [any ProcessConstraint] { [] }
  public static func buildEither(first: [any ProcessConstraint]) -> [any ProcessConstraint] { [] }
  public static func buildEither(second: [any ProcessConstraint]) -> [any ProcessConstraint] { [] }
  public static func buildExpression(_ a: [any ProcessConstraint]) -> [any ProcessConstraint] { [] }
  public static func buildExpression(_ a: any ProcessConstraint) -> [any ProcessConstraint] { [] }
  public static func buildOptional(_ a: [any ProcessConstraint]?) -> [any ProcessConstraint] { [] }
}
public struct TeamIdentifierMatchesCurrentProcess: Codable, @unchecked Sendable {
  public init() {  }
  public init(_ a: Bool) {  }
}
public struct LaunchCodeRequirement: Codable, @unchecked Sendable {
  public init(_ a: ProcessCodeRequirement) throws {  }
  public init(_ a: OnDiskCodeRequirement) throws {  }
  init() {}
  @discardableResult public static func allOf(requirement: @escaping () -> [any LaunchConstraint]) throws -> LaunchCodeRequirement { throw _unavailable() }
  @discardableResult public static func anyOf(requirement: @escaping () -> [any LaunchConstraint]) throws -> LaunchCodeRequirement { throw _unavailable() }
}
public protocol LaunchConstraint {
}
public struct LaunchConstraintBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: [any LaunchConstraint]...) -> [any LaunchConstraint] { [] }
  public static func buildEither(first: [any LaunchConstraint]) -> [any LaunchConstraint] { [] }
  public static func buildEither(second: [any LaunchConstraint]) -> [any LaunchConstraint] { [] }
  public static func buildExpression(_ a: any LaunchConstraint) -> [any LaunchConstraint] { [] }
  public static func buildExpression(_ a: [any LaunchConstraint]) -> [any LaunchConstraint] { [] }
  public static func buildOptional(_ a: [any LaunchConstraint]?) -> [any LaunchConstraint] { [] }
}
public struct ValidationResult: @unchecked Sendable {
  public var failureReason: OSStatus = 0
  public var requirementMatched: Bool = false
  public var signatureIsValid: Bool = false
  init() {}
}
public struct OnDiskCodeRequirement: Codable, @unchecked Sendable {
  public init(_ a: LaunchCodeRequirement) throws {  }
  public init(_ a: ProcessCodeRequirement) throws {  }
  init() {}
  @discardableResult public static func allOf(requirement: @escaping () -> [any OnDiskConstraint]) throws -> OnDiskCodeRequirement { throw _unavailable() }
  @discardableResult public static func anyOf(requirement: @escaping () -> [any OnDiskConstraint]) throws -> OnDiskCodeRequirement { throw _unavailable() }
}
public protocol OnDiskConstraint {
}
public struct OnDiskCodeSigningFlags: @unchecked Sendable {
  init() {}
}
extension OnDiskCodeSigningFlags { public struct ValueSet: @unchecked Sendable {
  private var _which = ""
  public static var isAdhocSigned: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isAdhocSigned"; return it }
  public static var isCertificateExpirationEnforced: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isCertificateExpirationEnforced"; return it }
  public static var isCodeSignatureRequiredForAllExecutableCode: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isCodeSignatureRequiredForAllExecutableCode"; return it }
  public static var isDynamicLinkerPolicyHardened: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isDynamicLinkerPolicyHardened"; return it }
  public static var isHardenedRuntimeEnforced: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isHardenedRuntimeEnforced"; return it }
  public static var isLibraryValidationRequired: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isLibraryValidationRequired"; return it }
  public static var isSignedByLinker: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "isSignedByLinker"; return it }
  public static var signalsBusErrorOnCodeSigningFailure: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "signalsBusErrorOnCodeSigningFailure"; return it }
  public static var terminatesOnCodeSigningFailure: OnDiskCodeSigningFlags.ValueSet { var it = ValueSet(); it._which = "terminatesOnCodeSigningFailure"; return it }
  init() {}
} }
public struct OnDiskConstraintBuilder: @unchecked Sendable {
  init() {}
  public static func buildBlock(_ a: [any OnDiskConstraint]...) -> [any OnDiskConstraint] { [] }
  public static func buildEither(first: [any OnDiskConstraint]) -> [any OnDiskConstraint] { [] }
  public static func buildEither(second: [any OnDiskConstraint]) -> [any OnDiskConstraint] { [] }
  public static func buildExpression(_ a: any OnDiskConstraint) -> [any OnDiskConstraint] { [] }
  public static func buildExpression(_ a: [any OnDiskConstraint]) -> [any OnDiskConstraint] { [] }
  public static func buildOptional(_ a: [any OnDiskConstraint]?) -> [any OnDiskConstraint] { [] }
}
public struct CodeDirectoryHash: Codable, @unchecked Sendable {
  public init(_ a: Data) {  }
  init() {}
}
open class EntitlementsQuery: NSObject, @unchecked Sendable {
  open func elementAtIndex(_ a: Int64) -> EntitlementsQuery { EntitlementsQuery() }
  open func key(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func keyPrefix(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func match(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func match(_ a: Bool) -> EntitlementsQuery { EntitlementsQuery() }
  open func match(_ a: Int64) -> EntitlementsQuery { EntitlementsQuery() }
  open func matchPrefix(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func matchPrefixSingle(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func matchSingle(_ a: Int64) -> EntitlementsQuery { EntitlementsQuery() }
  open func matchSingle(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  open func matchType(_ a: EntitlementsQuery.DataType) -> EntitlementsQuery { EntitlementsQuery() }
  public static func key(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
  public static func keyPrefix(_ a: String) -> EntitlementsQuery { EntitlementsQuery() }
}
extension EntitlementsQuery { public enum DataType: Sendable {
  case array
  case boolean
  case dictionary
  case integer
  case string
} }
public struct InfoPlistHash: Codable, @unchecked Sendable {
  public init(_ a: Data) {  }
  init() {}
}
public struct IsInitProcess: Codable, @unchecked Sendable {
  public init() {  }
  public init(_ a: Bool) {  }
}
public struct IsMainBinary: Codable, @unchecked Sendable {
  public init() {  }
  public init(_ a: Bool) {  }
}
public struct IsSIPProtected: Codable, @unchecked Sendable {
  public init() {  }
  public init(_ a: Bool) {  }
}
public struct PlatformType: Codable, @unchecked Sendable {
  public init(_ a: PlatformType.Value) {  }
  init() {}
}
extension PlatformType { public struct Value: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int64
  public init(rawValue: Int64) { self.rawValue = rawValue }
  public static let driverKit = Value(rawValue: 0)
  public static let iOS = Value(rawValue: 1)
  public static let iOSSimulator = Value(rawValue: 2)
  public static let macCatalyst = Value(rawValue: 3)
  public static let macOS = Value(rawValue: 4)
  public static let tvOS = Value(rawValue: 5)
  public static let tvOSSimulator = Value(rawValue: 6)
  public static let visionOS = Value(rawValue: 7)
  public static let visionOSSimulator = Value(rawValue: 8)
  public static let watchOS = Value(rawValue: 9)
  public static let watchOSSimulator = Value(rawValue: 10)
} }
public struct SigningIdentifier: Codable, @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public struct TeamIdentifier: Codable, @unchecked Sendable {
  public init(_ a: String) {  }
  init() {}
}
public struct ValidationCategory: Codable, @unchecked Sendable {
  public init(_ a: ValidationCategory.Value) {  }
  init() {}
}
extension ValidationCategory { public struct Value: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int64
  public init(rawValue: Int64) { self.rawValue = rawValue }
  public static let appStore = Value(rawValue: 0)
  public static let developerID = Value(rawValue: 1)
  public static let development = Value(rawValue: 2)
  public static let enterprise = Value(rawValue: 3)
  public static let none = Value(rawValue: 4)
  public static let platform = Value(rawValue: 5)
  public static let testflight = Value(rawValue: 6)
} }
public enum ConstraintError: Swift.Error, Sendable {
  case duplicateKey
  case malformedConstraint
  case taskIsNoLongerValid
  case unsupportedConstraintForRequirementType
}
@discardableResult public func allOf(requirement: @escaping () -> [any ProcessConstraint]) -> any ProcessConstraint { _missing("allOf") }
@discardableResult public func anyOf(requirement: @escaping () -> [any ProcessConstraint]) -> any ProcessConstraint { _missing("anyOf") }
@discardableResult public func allOf(requirement: @escaping () -> [any LaunchConstraint]) -> any LaunchConstraint { _missing("allOf") }
@discardableResult public func anyOf(requirement: @escaping () -> [any LaunchConstraint]) -> any LaunchConstraint { _missing("anyOf") }
@discardableResult public func allOf(requirement: @escaping () -> [any OnDiskConstraint]) -> any OnDiskConstraint { _missing("allOf") }
@discardableResult public func anyOf(requirement: @escaping () -> [any OnDiskConstraint]) -> any OnDiskConstraint { _missing("anyOf") }
