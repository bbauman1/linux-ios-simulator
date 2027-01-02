// Apple's FamilyControls. The user can allow an app to use Screen Time, and take that back. There are no other apps
// whose use could be limited: the picker (Picker.swift) offers the names of some that come with a phone, and there is no
// family with a child's device.
@_exported import Foundation
import FoundationAdditions
@_exported import SwiftUI
@_exported import ManagedSettings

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
public enum AuthorizationStatus: Int, Codable, CustomStringConvertible, Sendable {
  case notDetermined, denied, approved, approvedWithDataAccess
  public var description: String {
    switch self {
    case .notDetermined: "Not Determined"
    case .denied: "Denied"
    case .approved: "Approved"
    case .approvedWithDataAccess: "Approved with Data Access"
    }
  }
}
public enum FamilyControlsMember: String, Sendable, Codable {
  case child
  case individual
}
open class FamilyActivityData: NSObject, @unchecked Sendable {
  public static let shared: FamilyActivityData = FamilyActivityData()
  open var installedApplications: [Application] = []
  open var visitedWebDomains: [WebDomain] = []
}
public enum FamilyControlsError: Int, LocalizedError, CustomNSError, Hashable, Sendable {
  case restricted = 0, unavailable, invalidAccountType, invalidArgument, authorizationConflict, authorizationCanceled
  case networkError, authenticationMethodUnavailable, unauthorized
  public static var errorDomain: String { "FamilyControls.FamilyControlsError" }
  public var errorCode: Int { rawValue }
  public var errorDescription: String? {
    switch self {
    case .restricted: "A restriction prevents the use of Screen Time."
    case .unavailable: "Screen Time isn't available."
    case .invalidAccountType: "The device isn't signed in to the kind of account this needs."
    case .invalidArgument: "An argument isn't valid."
    case .authorizationConflict: "Another app already has this authorization."
    case .authorizationCanceled: "The request for authorization was canceled."
    case .networkError: "The device has no network connection."
    case .authenticationMethodUnavailable: "The device has no passcode or other way to authenticate."
    case .unauthorized: "The app isn't authorized."
    }
  }
}
