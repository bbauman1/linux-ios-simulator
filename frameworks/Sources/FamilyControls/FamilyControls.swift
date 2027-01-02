// The names of Apple's FamilyControls, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
import ManagedSettings

func _missing<T>(_ what: String = #function) -> T { fatalError("FamilyControls: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AuthorizationCenter: NSObject, @unchecked Sendable {
  public static let shared: AuthorizationCenter = AuthorizationCenter()
  open var authorizationStatus: AuthorizationStatus = .notDetermined
  open func requestAuthorization(for a: FamilyControlsMember) async throws { throw _unavailable() }
  open func revokeAuthorization(completionHandler: @escaping (Result<Void, any Error>) -> Void) { completionHandler(.failure(_unavailable())) }
  open func requestAuthorization(completionHandler: @escaping (Result<Void, any Error>) -> Void) { completionHandler(.failure(_unavailable())) }
}
public enum AuthorizationStatus: Sendable {
  case notDetermined
  case denied
  case approved
  case approvedWithDataAccess
}
public enum FamilyControlsMember: Sendable {
  case child
  case individual
}
public struct FamilyActivityPicker: View, @unchecked Sendable {
  @MainActor public var body: some View { EmptyView() }
  public init(selection: Binding<FamilyActivitySelection>) {  }
  public init(headerText: String? = nil, footerText: String? = nil, selection: Binding<FamilyActivitySelection>) {  }
  init() {}
}
public struct FamilyActivitySelection: Codable, Equatable, @unchecked Sendable {
  public var categories: Set<ActivityCategory> = []
  public var categoryTokens: Set<ActivityCategoryToken> = []
  public var applications: Set<Application> = []
  public var applicationTokens: Set<ApplicationToken> = []
  public var webDomains: Set<WebDomain> = []
  public var webDomainTokens: Set<WebDomainToken> = []
  public var includeEntireCategory: Bool = false
  public init(includeEntireCategory: Bool) { self.includeEntireCategory = includeEntireCategory }
  public init() {  }
}
// The names and icons of apps come from Screen Time, which gives nobody a token here. So these are never on screen.
public struct FamilyActivityTitleView: View {
  public var body: some View { EmptyView() }
}
extension Label where Title == FamilyActivityTitleView, Icon == FamilyActivityIconView {
  public init(_ token: ApplicationToken) { self.init { FamilyActivityTitleView() } icon: { FamilyActivityIconView() } }
  public init(_ token: ActivityCategoryToken) { self.init { FamilyActivityTitleView() } icon: { FamilyActivityIconView() } }
  public init(_ token: WebDomainToken) { self.init { FamilyActivityTitleView() } icon: { FamilyActivityIconView() } }
}
public struct FamilyActivityIconView: View {
  public var body: some View { EmptyView() }
}
open class FamilyActivityData: NSObject, @unchecked Sendable {
  public static let shared: FamilyActivityData = FamilyActivityData()
  open var installedApplications: [Application] = []
  open var visitedWebDomains: [WebDomain] = []
}
public enum FamilyControlsError: Swift.Error, Sendable {
  case invalidAccountType
  case authorizationConflict
  case authorizationCanceled
  case invalidArgument
  case unavailable
  case restricted
  case networkError
  case authenticationMethodUnavailable
  case unauthorized
  public var errorDescription: String? { nil }
}
extension View {
  /// There are no other apps whose use could be limited, so the picker closes at once and the selection stays.
  public func familyActivityPicker(isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View { _closesAtOnce(isPresented, "choosing apps for Screen Time") }
  public func familyActivityPicker(headerText: String? = nil, footerText: String? = nil, isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View { _closesAtOnce(isPresented, "choosing apps for Screen Time") }
  public func familyActivityPicker(title: String?, headerText: String? = nil, footerText: String? = nil, isPresented: Binding<Bool>, selection: Binding<FamilyActivitySelection>) -> some View { _closesAtOnce(isPresented, "choosing apps for Screen Time") }
}
