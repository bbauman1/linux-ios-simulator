// The names of Apple's PushToTalk, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import AVFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("PushToTalk: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class PTChannelManager: NSObject, @unchecked Sendable {
  open var activeChannelUUID: UUID? = nil
  public static func channelManager(delegate: any PTChannelManagerDelegate, restorationDelegate: any PTChannelRestorationDelegate, completionHandler: @escaping (PTChannelManager?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func requestJoinChannel(channelUUID: UUID, descriptor: PTChannelDescriptor) {  }
  open func leaveChannel(channelUUID: UUID) {  }
  open func setTransmissionMode(_ a: PTTransmissionMode, channelUUID: UUID, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func requestBeginTransmitting(channelUUID: UUID) {  }
  open func stopTransmitting(channelUUID: UUID) {  }
  open func setAccessoryButtonEventsEnabled(_ a: Bool, channelUUID: UUID, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func setActiveRemoteParticipant(_ a: PTParticipant?, channelUUID: UUID, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func setChannelDescriptor(_ a: PTChannelDescriptor, channelUUID: UUID, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func setServiceStatus(_ a: PTServiceStatus, channelUUID: UUID, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public static func channelManager(delegate: any PTChannelManagerDelegate, restorationDelegate: any PTChannelRestorationDelegate) async throws -> PTChannelManager { try await withCheckedThrowingContinuation { (done: CheckedContinuation<PTChannelManager, any Error>) in channelManager(delegate: delegate, restorationDelegate: restorationDelegate, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func setTransmissionMode(_ a: PTTransmissionMode, channelUUID: UUID) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setTransmissionMode(a, channelUUID: channelUUID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func setAccessoryButtonEventsEnabled(_ a: Bool, channelUUID: UUID) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setAccessoryButtonEventsEnabled(a, channelUUID: channelUUID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func setActiveRemoteParticipant(_ a: PTParticipant?, channelUUID: UUID) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setActiveRemoteParticipant(a, channelUUID: channelUUID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func setChannelDescriptor(_ a: PTChannelDescriptor, channelUUID: UUID) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setChannelDescriptor(a, channelUUID: channelUUID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func setServiceStatus(_ a: PTServiceStatus, channelUUID: UUID) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in setServiceStatus(a, channelUUID: channelUUID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public protocol PTChannelManagerDelegate: NSObjectProtocol {
  func channelManager(_ a: PTChannelManager, channelUUID: UUID, didBeginTransmittingFrom: PTChannelTransmitRequestSource)
  func channelManager(_ a: PTChannelManager, channelUUID: UUID, didEndTransmittingFrom: PTChannelTransmitRequestSource)
  func channelManager(_ a: PTChannelManager, failedToBeginTransmittingInChannel: UUID, error: any Error)
  func channelManager(_ a: PTChannelManager, failedToStopTransmittingInChannel: UUID, error: any Error)
  func incomingServiceUpdatePush(channelManager: PTChannelManager, channelUUID: UUID, pushPayload: [String : Any], isHighPriority: Bool, remainingHighPriorityBudget: Int, completion: @escaping () -> Void)
  func channelManager(_ a: PTChannelManager, didActivate: AVAudioSession)
  func channelManager(_ a: PTChannelManager, didDeactivate: AVAudioSession)
  func channelManager(_ a: PTChannelManager, didJoinChannel: UUID, reason: PTChannelJoinReason)
  func channelManager(_ a: PTChannelManager, didLeaveChannel: UUID, reason: PTChannelLeaveReason)
  func channelManager(_ a: PTChannelManager, failedToJoinChannel: UUID, error: any Error)
  func channelManager(_ a: PTChannelManager, failedToLeaveChannel: UUID, error: any Error)
  func channelManager(_ a: PTChannelManager, receivedEphemeralPushToken: Data)
  func incomingPushResult(channelManager: PTChannelManager, channelUUID: UUID, pushPayload: [String : Any]) -> PTPushResult
}
extension PTChannelManagerDelegate {
  public func channelManager(_ a: PTChannelManager, channelUUID: UUID, didBeginTransmittingFrom: PTChannelTransmitRequestSource) {  }
  public func channelManager(_ a: PTChannelManager, channelUUID: UUID, didEndTransmittingFrom: PTChannelTransmitRequestSource) {  }
  public func channelManager(_ a: PTChannelManager, failedToBeginTransmittingInChannel: UUID, error: any Error) {  }
  public func channelManager(_ a: PTChannelManager, failedToStopTransmittingInChannel: UUID, error: any Error) {  }
  public func incomingServiceUpdatePush(channelManager: PTChannelManager, channelUUID: UUID, pushPayload: [String : Any], isHighPriority: Bool, remainingHighPriorityBudget: Int, completion: @escaping () -> Void) { completion() }
  public func channelManager(_ a: PTChannelManager, didActivate: AVAudioSession) {  }
  public func channelManager(_ a: PTChannelManager, didDeactivate: AVAudioSession) {  }
  public func channelManager(_ a: PTChannelManager, didJoinChannel: UUID, reason: PTChannelJoinReason) {  }
  public func channelManager(_ a: PTChannelManager, didLeaveChannel: UUID, reason: PTChannelLeaveReason) {  }
  public func channelManager(_ a: PTChannelManager, failedToJoinChannel: UUID, error: any Error) {  }
  public func channelManager(_ a: PTChannelManager, failedToLeaveChannel: UUID, error: any Error) {  }
  public func channelManager(_ a: PTChannelManager, receivedEphemeralPushToken: Data) {  }
  public func incomingPushResult(channelManager: PTChannelManager, channelUUID: UUID, pushPayload: [String : Any]) -> PTPushResult { PTPushResult() }
}
public enum PTTransmissionMode: Int, Sendable {
  case fullDuplex
  case halfDuplex
  case listenOnly
}
public enum PTServiceStatus: Int, Sendable {
  case ready
  case connecting
  case unavailable
}
public enum PTChannelJoinReason: Int, Sendable {
  case developerRequest
  case channelRestoration
}
public enum PTChannelLeaveReason: Int, Sendable {
  case userRequest = 1
  case developerRequest = 2
  case systemPolicy = 3
  case unknown = 0
}
public enum PTChannelTransmitRequestSource: Int, Sendable {
  case userRequest = 1
  case developerRequest = 2
  case handsfreeButton = 3
  case unknown = 0
}
open class PTChannelDescriptor: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var image: UIImage? = nil
  public convenience init(name: String, image: UIImage? = nil) { self.init(); self.name = name; self.image = image }
}
public protocol PTChannelRestorationDelegate: NSObjectProtocol {
  func channelDescriptor(restoredChannelUUID: UUID) -> PTChannelDescriptor
}
extension PTChannelRestorationDelegate {
  public func channelDescriptor(restoredChannelUUID: UUID) -> PTChannelDescriptor { PTChannelDescriptor() }
}
open class PTParticipant: NSObject, @unchecked Sendable {
  open var name: String = ""
  open var image: UIImage? = nil
  public convenience init(name: String, image: UIImage? = nil) { self.init(); self.name = name; self.image = image }
}
open class PTPushResult: NSObject, @unchecked Sendable {
  public static let leaveChannel: PTPushResult = PTPushResult()
  public static func activeRemoteParticipant(_ a: PTParticipant) -> PTPushResult { PTPushResult() }
}
public struct PTChannelError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.pushtotalk.channel" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var unknown: PTChannelError.Code { .unknown }
  public static var appNotForeground: PTChannelError.Code { .appNotForeground }
  public static var channelNotFound: PTChannelError.Code { .channelNotFound }
  public static var channelLimitReached: PTChannelError.Code { .channelLimitReached }
  public static var callActive: PTChannelError.Code { .callActive }
  public static var transmissionInProgress: PTChannelError.Code { .transmissionInProgress }
  public static var transmissionNotFound: PTChannelError.Code { .transmissionNotFound }
  public static var deviceManagementRestriction: PTChannelError.Code { .deviceManagementRestriction }
  public static var screenTimeRestriction: PTChannelError.Code { .screenTimeRestriction }
  public static var transmissionNotAllowed: PTChannelError.Code { .transmissionNotAllowed }
}
extension PTChannelError { public enum Code: Int, Sendable {
  /// `catch PTChannelError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PTChannelError)?.code == code }
  case unknown
  case appNotForeground
  case channelNotFound
  case channelLimitReached
  case callActive
  case transmissionInProgress
  case transmissionNotFound
  case deviceManagementRestriction
  case screenTimeRestriction
  case transmissionNotAllowed
} }
public struct PTInstantiationError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "com.apple.pushtotalk.instantiation" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var unknown: PTInstantiationError.Code { .unknown }
  public static var invalidPlatform: PTInstantiationError.Code { .invalidPlatform }
  public static var missingBackgroundMode: PTInstantiationError.Code { .missingBackgroundMode }
  public static var missingPushServerEnvironment: PTInstantiationError.Code { .missingPushServerEnvironment }
  public static var missingEntitlement: PTInstantiationError.Code { .missingEntitlement }
  public static var instantiationAlreadyInProgress: PTInstantiationError.Code { .instantiationAlreadyInProgress }
}
extension PTInstantiationError { public enum Code: Int, Sendable {
  /// `catch PTInstantiationError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? PTInstantiationError)?.code == code }
  case unknown
  case invalidPlatform
  case missingBackgroundMode
  case missingPushServerEnvironment
  case missingEntitlement
  case instantiationAlreadyInProgress
} }
public let PTChannelErrorDomain: String = "com.apple.pushtotalk.channel"
public let PTInstantiationErrorDomain: String = "com.apple.pushtotalk.instantiation"
