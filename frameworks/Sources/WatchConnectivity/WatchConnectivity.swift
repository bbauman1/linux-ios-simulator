@_exported import Foundation

// An iPhone without a watch: the session activates, and says that nothing is paired.

public let WCErrorDomain = "WCErrorDomain"
public struct WCError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case genericError = 7001, sessionNotSupported, sessionMissingDelegate, sessionNotActivated, deviceNotPaired, watchAppNotInstalled, notReachable, invalidParameter, payloadTooLarge
    case payloadUnsupportedTypes, messageReplyFailed, messageReplyTimedOut, fileAccessDenied, deliveryFailed, insufficientSpace, sessionInactive, transferTimedOut, companionAppNotInstalled, watchOnlyApp
  }
  public let code: Code
  public init(_ code: Code, userInfo: [String: Any] = [:]) { self.code = code }
  public static var errorDomain: String { WCErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let genericError = Code.genericError, sessionNotSupported = Code.sessionNotSupported, sessionMissingDelegate = Code.sessionMissingDelegate, watchAppNotInstalled = Code.watchAppNotInstalled, invalidParameter = Code.invalidParameter, payloadTooLarge = Code.payloadTooLarge, payloadUnsupportedTypes = Code.payloadUnsupportedTypes, messageReplyFailed = Code.messageReplyFailed, messageReplyTimedOut = Code.messageReplyTimedOut, fileAccessDenied = Code.fileAccessDenied, deliveryFailed = Code.deliveryFailed, insufficientSpace = Code.insufficientSpace, sessionInactive = Code.sessionInactive, transferTimedOut = Code.transferTimedOut, companionAppNotInstalled = Code.companionAppNotInstalled, watchOnlyApp = Code.watchOnlyApp
  public static var deviceNotPaired: Code { .deviceNotPaired }
  public static var notReachable: Code { .notReachable }
  public static var sessionNotActivated: Code { .sessionNotActivated }
}
/*@objc(WCSessionActivationState)*/ public enum WCSessionActivationState: Int, Sendable { case notActivated, inactive, activated }
#if SIM_OBJC_RUNTIME
@objc(WCSessionDelegate) public protocol WCSessionDelegate: NSObjectProtocol {
  @objc(session:activationDidCompleteWithState:error:) func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?)
  func sessionDidBecomeInactive(_ session: WCSession)
  func sessionDidDeactivate(_ session: WCSession)
  @objc optional func sessionWatchStateDidChange(_ session: WCSession)
  @objc optional func sessionReachabilityDidChange(_ session: WCSession)
  @objc optional func session(_ session: WCSession, didReceiveMessage message: [String: Any])
  @objc optional func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void)
  @objc optional func session(_ session: WCSession, didReceiveMessageData messageData: Data)
  @objc optional func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void)
  @objc optional func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any])
  @objc optional func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any])
  @objc(session:didFinishUserInfoTransfer:error:) optional func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?)
  @objc(session:didFinishFileTransfer:error:) optional func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: (any Error)?)
  @objc(session:didReceiveFile:) optional func session(_ session: WCSession, didReceive file: WCSessionFile)
}
private func tell(_ d: (any WCSessionDelegate)?, _ s: WCSession, _ t: WCSessionUserInfoTransfer, _ e: WCError) { d?.session?(s, didFinish: t, error: e) }
private func tell(_ d: (any WCSessionDelegate)?, _ s: WCSession, _ t: WCSessionFileTransfer, _ e: WCError) { d?.session?(s, didFinish: t, error: e) }
#else
public protocol WCSessionDelegate: NSObjectProtocol {
  func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: (any Error)?)
  func sessionDidBecomeInactive(_ session: WCSession)
  func sessionDidDeactivate(_ session: WCSession)
  // Optional in Objective-C.
  func sessionWatchStateDidChange(_ session: WCSession)
  func sessionReachabilityDidChange(_ session: WCSession)
  func session(_ session: WCSession, didReceiveMessage message: [String: Any])
  func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void)
  func session(_ session: WCSession, didReceiveMessageData messageData: Data)
  func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void)
  func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any])
  func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any])
  func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?)
  func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: (any Error)?)
  func session(_ session: WCSession, didReceive file: WCSessionFile)
}
extension WCSessionDelegate {
  public func sessionWatchStateDidChange(_ session: WCSession) {}
  public func sessionReachabilityDidChange(_ session: WCSession) {}
  public func session(_ session: WCSession, didReceiveMessage message: [String: Any]) {}
  public func session(_ session: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {}
  public func session(_ session: WCSession, didReceiveMessageData messageData: Data) {}
  public func session(_ session: WCSession, didReceiveMessageData messageData: Data, replyHandler: @escaping (Data) -> Void) {}
  public func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {}
  public func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any]) {}
  public func session(_ session: WCSession, didFinish userInfoTransfer: WCSessionUserInfoTransfer, error: (any Error)?) {}
  public func session(_ session: WCSession, didFinish fileTransfer: WCSessionFileTransfer, error: (any Error)?) {}
  public func session(_ session: WCSession, didReceive file: WCSessionFile) {}
}
private func tell(_ d: (any WCSessionDelegate)?, _ s: WCSession, _ t: WCSessionUserInfoTransfer, _ e: WCError) { d?.session(s, didFinish: t, error: e) }
private func tell(_ d: (any WCSessionDelegate)?, _ s: WCSession, _ t: WCSessionFileTransfer, _ e: WCError) { d?.session(s, didFinish: t, error: e) }
#endif
/*@objc(WCSessionUserInfoTransfer)*/ /*@objcMembers*/ open class WCSessionUserInfoTransfer: NSObject, @unchecked Sendable {
  public let userInfo: [String: Any], isCurrentComplicationInfo = false
  open var isTransferring: Bool { false }
  init(_ info: [String: Any]) { userInfo = info }
  open func cancel() {}
}
/*@objc(WCSessionFile)*/ /*@objcMembers*/ open class WCSessionFile: NSObject, @unchecked Sendable {
  public let fileURL: URL, metadata: [String: Any]?
  init(_ url: URL, _ metadata: [String: Any]?) { fileURL = url; self.metadata = metadata }
}
/*@objc(WCSessionFileTransfer)*/ /*@objcMembers*/ open class WCSessionFileTransfer: NSObject, @unchecked Sendable {
  public let file: WCSessionFile, progress = Progress(totalUnitCount: 1)
  open var isTransferring: Bool { false }
  init(_ file: WCSessionFile) { self.file = file }
  open func cancel() {}
}
/*@objc(WCSession)*/ /*@objcMembers*/ open class WCSession: NSObject, @unchecked Sendable {
  private static let one = WCSession()
  open class func isSupported() -> Bool { true }
  /*@objc(defaultSession)*/ open class var `default`: WCSession { one }
  open weak var delegate: (any WCSessionDelegate)?
  open private(set) var activationState = WCSessionActivationState.notActivated
  /*@objc(paired)*/ open var isPaired: Bool { false }
  /*@objc(watchAppInstalled)*/ open var isWatchAppInstalled: Bool { false }
  /*@objc(complicationEnabled)*/ open var isComplicationEnabled: Bool { false }
  /*@objc(reachable)*/ open var isReachable: Bool { false }
  open var hasContentPending: Bool { false }
  open var watchDirectoryURL: URL? { nil }
  open var remainingComplicationUserInfoTransfers: Int { 0 }
  open private(set) var applicationContext: [String: Any] = [:]
  open var receivedApplicationContext: [String: Any] { [:] }
  open var outstandingUserInfoTransfers: [WCSessionUserInfoTransfer] { [] }
  open var outstandingFileTransfers: [WCSessionFileTransfer] { [] }

  /*@objc(activateSession)*/ open func activate() {
    DispatchQueue.global().async { [self] in activationState = .activated; delegate?.session(self, activationDidCompleteWith: .activated, error: nil) }
  }
  private var problem: WCError { WCError(activationState == .activated ? .deviceNotPaired : .sessionNotActivated) }
  open func sendMessage(_ message: [String: Any], replyHandler: (([String: Any]) -> Void)?, errorHandler: (((any Error)) -> Void)? = nil) { fail(errorHandler) }
  open func sendMessageData(_ data: Data, replyHandler: ((Data) -> Void)?, errorHandler: (((any Error)) -> Void)? = nil) { fail(errorHandler) }
  private func fail(_ handler: (((any Error)) -> Void)?) { let problem = problem; nonisolated(unsafe) let handler = handler; DispatchQueue.global().async { handler?(problem) } }
  /*@objc(updateApplicationContext:error:)*/ open func updateApplicationContext(_ applicationContext: [String: Any]) throws { throw problem }
  @discardableResult open func transferUserInfo(_ userInfo: [String: Any] = [:]) -> WCSessionUserInfoTransfer {
    let transfer = WCSessionUserInfoTransfer(userInfo), problem = problem
    DispatchQueue.global().async { [self] in tell(delegate, self, transfer, problem) }
    return transfer
  }
  @discardableResult open func transferCurrentComplicationUserInfo(_ userInfo: [String: Any] = [:]) -> WCSessionUserInfoTransfer { transferUserInfo(userInfo) }
  @discardableResult open func transferFile(_ file: URL, metadata: [String: Any]?) -> WCSessionFileTransfer {
    let transfer = WCSessionFileTransfer(WCSessionFile(file, metadata)), problem = problem
    DispatchQueue.global().async { [self] in tell(delegate, self, transfer, problem) }
    return transfer
  }
}
