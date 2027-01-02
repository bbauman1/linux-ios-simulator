// Apple's FamilyControls. The user can allow an app to use Screen Time, and take that back. There are no other apps
// whose use could be limited, so choosing them comes to nothing, and there is no family with a child's device.
@_exported import Foundation
import FoundationAdditions
@_exported import SwiftUI
import ManagedSettings

func _missing<T>(_ what: String = #function) -> T { fatalError("FamilyControls: \(what) is not available on Linux") }

open class AuthorizationCenter: NSObject, @unchecked Sendable {
  public static let shared: AuthorizationCenter = AuthorizationCenter()
  private static let key = "simulator.ScreenTime"  // whether the user allowed it, once they were asked
  @Published open var authorizationStatus: AuthorizationStatus = {
    guard let allowed = UserDefaults.standard.object(forKey: key) as? Bool else { return .notDetermined }
    return allowed ? .approved : .denied
  }()
  /// The user is asked once. Somebody who refused can be asked again, as on iOS.
  open func requestAuthorization(for member: FamilyControlsMember) async throws {
    guard member == .individual else { throw FamilyControlsError.invalidAccountType }
    if authorizationStatus == .approved { return }
    let app = simulatorAppName
    let allowed = await withCheckedContinuation { done in
      simulatorAsk(identifier: "screen-time", title: "“\(app)” Would Like to Access Screen Time",
                   message: "Providing “\(app)” access to Screen Time may allow it to see your activity data, restrict content, and limit the usage of apps and websites.",
                   allow: "Continue") { done.resume(returning: $0) }
    }
    await set(allowed)
    if !allowed { throw FamilyControlsError.authorizationCanceled }
  }
  @MainActor private func set(_ allowed: Bool?) {
    if let allowed { UserDefaults.standard.set(allowed, forKey: Self.key) } else { UserDefaults.standard.removeObject(forKey: Self.key) }
    authorizationStatus = allowed.map { $0 ? .approved : .denied } ?? .notDetermined
  }
  open func revokeAuthorization(completionHandler: @escaping (Result<Void, any Error>) -> Void) {
    nonisolated(unsafe) let done = completionHandler
    Task { @MainActor in set(nil); done(.success(())) }
  }
  /// For a child's device, which this isn't.
  open func requestAuthorization(completionHandler: @escaping (Result<Void, any Error>) -> Void) { completionHandler(.failure(FamilyControlsError.invalidAccountType)) }
}
extension AuthorizationCenter: ObservableObject {}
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
