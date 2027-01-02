// The names of Apple's DeclaredAgeRange, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("DeclaredAgeRange: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AgeRangeService: @unchecked Sendable {
  private var _which = ""
  public static var shared: AgeRangeService { var it = AgeRangeService(); it._which = "shared"; return it }
  public var isEligibleForAgeFeatures: Bool = false
  public var requiredRegulatoryFeatures: Set<AgeRangeService.RegulatoryFeature> = []
  init() {}
  public func requestAgeRange(ageGates: Int, _ b: Int? = nil, _ c: Int? = nil, in d: UIViewController) async throws -> AgeRangeService.Response { throw _unavailable() }
  public func showSignificantUpdateAcknowledgment(in a: UIWindowScene, updateDescription: String) async throws { throw _unavailable() }
}
extension AgeRangeService { public enum AgeRangeDeclaration: Sendable {
  case selfDeclared
  case guardianDeclared
  case confirmed
  case paymentChecked
  case governmentIDChecked
  case checkedByOtherMethod
  case guardianPaymentChecked
  case guardianGovernmentIDChecked
  case guardianCheckedByOtherMethod
} }
extension AgeRangeService { public struct AgeRange: @unchecked Sendable {
  public var lowerBound: Int? = nil
  public var upperBound: Int? = nil
  public var ageRangeDeclaration: AgeRangeService.AgeRangeDeclaration? = nil
  public var activeParentalControls: AgeRangeService.ParentalControls = []
  init() {}
} }
extension AgeRangeService { public enum Response: Sendable {
  case declinedSharing
  case sharing(range: AgeRangeService.AgeRange)
} }
extension AgeRangeService { public struct ParentalControls: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let communicationLimits = ParentalControls(rawValue: 1 << 0)
  public static let significantAppChangeApprovalRequired = ParentalControls(rawValue: 1 << 1)
} }
extension AgeRangeService { public enum RegulatoryFeature: Sendable {
  case declaredAgeRangeRequired
  case significantAppChangeRequiresAdultNotification
  case significantAppChangeRequiresParentalConsent
} }
extension AgeRangeService { public enum Error: Swift.Error, Sendable, LocalizedError {
  case notAvailable
  case invalidRequest
  case declinedOnboarding
  case invalidAccount
  case network
} }
public struct DeclaredAgeRangeAction: @unchecked Sendable {
  init() {}
  public func callAsFunction(ageGates: Int, _ b: Int?, _ c: Int?) async throws -> AgeRangeService.Response { throw _unavailable() }
}
public struct SignificantUpdateAction: @unchecked Sendable {
  init() {}
  public func callAsFunction(updateDescription: String) async throws { throw _unavailable() }
}
