// The names of Apple's PermissionKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import SwiftUI
@_exported import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("PermissionKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AskCenter: NSObject, @unchecked Sendable {
  public static let shared: AskCenter = AskCenter()
}
open class PermissionQuestion: NSObject, @unchecked Sendable, Codable, Identifiable {
  open var choices: [PermissionChoice] = []
  private var _defaultChoice: PermissionChoice?; open var defaultChoice: PermissionChoice { get { if let it = _defaultChoice { return it }; let it: PermissionChoice = PermissionChoice(); _defaultChoice = it; return it } set { _defaultChoice = newValue } }
  open var id: UUID = UUID()
  open var expirationDate: Date? = nil
  public convenience init(handle: CommunicationHandle) { self.init() }
  public convenience init(handles: [CommunicationHandle]) { self.init() }
}
public struct SignificantAppUpdateTopic: @unchecked Sendable, Codable {
  public var description: String = ""
  public static var id: String { "" }
  public init(description: String) { self.description = description }
  init() {}
}
public struct CommunicationTopic: @unchecked Sendable, Codable {
  public var actions: Set<CommunicationTopic.Action> = []
  public var personInformation: [CommunicationTopic.PersonInformation] = []
  public static var id: String { "" }
  public init(personInformation: [CommunicationTopic.PersonInformation]) { self.personInformation = personInformation }
  public init(personInformation: [CommunicationTopic.PersonInformation], actions: Set<CommunicationTopic.Action>) { self.personInformation = personInformation; self.actions = actions }
  init() {}
}
extension CommunicationTopic { public enum Action: Sendable, Codable {
  case audioCall
  case call
  case follow
  case friend
  case message
  case beFollowed
  case chat
  case communicate
  case connect
  case videoCall
} }
extension CommunicationTopic { public struct PersonInformation: Codable, @unchecked Sendable {
  public init(from d: any Decoder) throws { throw _unavailable() }; public func encode(to e: any Encoder) throws { throw _unavailable() }
  public var avatarImage: CGImage? = nil
  private var _handle: CommunicationHandle?; public var handle: CommunicationHandle { get { _handle ?? CommunicationHandle() } set { _handle = newValue } }
  public var nameComponents: PersonNameComponents? = nil
  public init(handle: CommunicationHandle, nameComponents: PersonNameComponents? = nil, avatarImage: CGImage? = nil) { self.handle = handle; self.nameComponents = nameComponents; self.avatarImage = avatarImage }
  init() {}
} }
public struct PermissionButton: View, @unchecked Sendable {
  @MainActor public var body: some View { EmptyView() }
  init() {}
}
public struct PermissionResponse: @unchecked Sendable {
  private var _choice: PermissionChoice?; public var choice: PermissionChoice { get { _choice ?? PermissionChoice() } set { _choice = newValue } }
  init() {}
}
public struct CommunicationHandle: Hashable, @unchecked Sendable, Codable {
  public var value: String = ""
  public var kind: CommunicationHandle.Kind = .phoneNumber
  public init(value: String, kind: CommunicationHandle.Kind) { self.value = value; self.kind = kind }
  init() {}
}
extension CommunicationHandle { public enum Kind: Sendable, Codable {
  case phoneNumber
  case emailAddress
  case custom
} }
public struct PermissionChoice: Hashable, Identifiable, @unchecked Sendable, Codable {
  private var _which = ""
  public var answer: PermissionChoice.Answer = .approval
  public static var approve: PermissionChoice { var it = PermissionChoice(); it._which = "approve"; return it }
  public static var decline: PermissionChoice { var it = PermissionChoice(); it._which = "decline"; return it }
  public var id: String = ""
  public var title: String = ""
  init() {}
}
extension PermissionChoice { public enum Answer: Sendable, Codable {
  case approval
  case denial
} }
open class CommunicationLimits: NSObject, @unchecked Sendable {
  public static let current: CommunicationLimits = CommunicationLimits()
  open func isKnownHandle(_ a: CommunicationHandle) async -> Bool { false }
  open func knownHandles(in a: Set<CommunicationHandle>) async -> Set<CommunicationHandle> { [] }
}
public protocol QuestionTopic {
  static var id: String { get }
}
extension QuestionTopic {
  public static var id: String { "" }
}
public enum AskError: Swift.Error, Sendable, LocalizedError {
  case unknown
  case communicationLimitsNotEnabled
  case contactSyncNotSetup
  case invalidQuestion
  case systemError(underlyingError: any Error)
  case notAvailable
  public var errorDescription: String? { nil }
}
public struct CommunicationLimitsButton: View, @unchecked Sendable {
  @MainActor public var body: some View { EmptyView() }
  init() {}
}
public struct AskPermissionAction: @unchecked Sendable {
  init() {}
  /// There is no parent or guardian to ask.
  public func callAsFunction(_ question: PermissionQuestion) async throws { throw _unavailable() }
}
extension EnvironmentValues { public var askPermission: AskPermissionAction { .init() } }
public enum PermissionFlow: Sendable {
  case acknowledgmentAlert
  case approveInPerson
  case askToApprove
}
public enum PermissionResult: Sendable {
  case approveInPerson(approved: Bool)
  case askToApprove(didSend: Bool)
  case cancel
}
