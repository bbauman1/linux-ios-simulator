@_exported import AVFoundation
@_exported import Foundation

// Calls between the app and the system, without the system's call screen: an incoming call is accepted and listed, but nothing rings, and the app answers it from its own screen.

public let CXErrorDomain = "com.apple.CallKit.error", CXErrorDomainIncomingCall = "com.apple.CallKit.error.incomingcall", CXErrorDomainRequestTransaction = "com.apple.CallKit.error.requesttransaction"
public struct CXErrorCodeIncomingCallError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknown, unentitled, callUUIDAlreadyExists, filteredByDoNotDisturb, filteredByBlockList, filteredDuringRestrictedSharingMode, callIsProtected }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { CXErrorDomainIncomingCall }
  public var errorCode: Int { code.rawValue }
  public static var unknown: Code { .unknown }
  public static var unentitled: Code { .unentitled }
  public static var callUUIDAlreadyExists: Code { .callUUIDAlreadyExists }
  public static var filteredByDoNotDisturb: Code { .filteredByDoNotDisturb }
  public static var filteredByBlockList: Code { .filteredByBlockList }
}
public func ~= (code: CXErrorCodeIncomingCallError.Code, error: any Error) -> Bool { (error as? CXErrorCodeIncomingCallError)?.code == code }
public struct CXErrorCodeRequestTransactionError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknown, unentitled, unknownCallProvider, emptyTransaction, unknownCallUUID, callUUIDAlreadyExists, invalidAction, maximumCallGroupsReached, callIsProtected }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { CXErrorDomainRequestTransaction }
  public var errorCode: Int { code.rawValue }
}
open class CXHandle: NSObject, NSCopying, @unchecked Sendable {
  public enum HandleType: Int, Sendable { case generic = 1, phoneNumber, emailAddress }
  public let type: HandleType, value: String
  public init(type: HandleType, value: String) { self.type = type; self.value = value }
  open override func isEqual(_ object: Any?) -> Bool { (object as? CXHandle).map { $0.type == type && $0.value == value } ?? false }
  open override var hash: Int { value.hashValue }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open func isEqual(to handle: CXHandle) -> Bool { type == handle.type && value == handle.value }
}
open class CXCallUpdate: NSObject, @unchecked Sendable {
  open var remoteHandle: CXHandle?, localizedCallerName: String?, supportsHolding = true, supportsGrouping = true, supportsUngrouping = true, supportsDTMF = true, hasVideo = false
}
public enum CXCallEndedReason: Int, Sendable { case failed = 1, remoteEnded, unanswered, answeredElsewhere, declinedElsewhere }
open class CXProviderConfiguration: NSObject, @unchecked Sendable {
  open var localizedName: String?, ringtoneSound: String?, iconTemplateImageData: Data?, maximumCallGroups = 2, maximumCallsPerCallGroup = 5, includesCallsInRecents = true, supportsVideo = false, supportedHandleTypes: Set<CXHandle.HandleType> = []
  public override init() {}
  public init(localizedName: String) { self.localizedName = localizedName }
}

// MARK: Actions
open class CXAction: NSObject, @unchecked Sendable {
  public let uuid = UUID()
  open fileprivate(set) var timeoutDate = Date().addingTimeInterval(60)
  open private(set) var isComplete = false
  fileprivate var ended: ((Bool) -> Void)?, failed = false
  public override init() {}
  open func fulfill() { finish(true) }
  open func fail() { finish(false) }
  fileprivate func finish(_ done: Bool) { guard !isComplete else { return }; isComplete = true; failed = !done; let ended = ended; self.ended = nil; ended?(done) }
}
open class CXCallAction: CXAction, @unchecked Sendable { public let callUUID: UUID; public init(call callUUID: UUID) { self.callUUID = callUUID } }
open class CXStartCallAction: CXCallAction, @unchecked Sendable {
  open var handle: CXHandle, contactIdentifier: String?, isVideo = false
  public init(call callUUID: UUID, handle: CXHandle) { self.handle = handle; super.init(call: callUUID) }
  open func fulfill(withDateStarted dateStarted: Date) { fulfill() }
}
open class CXAnswerCallAction: CXCallAction, @unchecked Sendable { open func fulfill(withDateConnected dateConnected: Date) { fulfill() } }
open class CXEndCallAction: CXCallAction, @unchecked Sendable { open func fulfill(withDateEnded dateEnded: Date) { fulfill() } }
open class CXSetHeldCallAction: CXCallAction, @unchecked Sendable { open var isOnHold: Bool; public init(call callUUID: UUID, onHold: Bool) { isOnHold = onHold; super.init(call: callUUID) } }
open class CXSetMutedCallAction: CXCallAction, @unchecked Sendable { open var isMuted: Bool; public init(call callUUID: UUID, muted: Bool) { isMuted = muted; super.init(call: callUUID) } }
open class CXSetGroupCallAction: CXCallAction, @unchecked Sendable { open var callUUIDToGroupWith: UUID?; public init(call callUUID: UUID, callUUIDToGroupWith: UUID?) { self.callUUIDToGroupWith = callUUIDToGroupWith; super.init(call: callUUID) } }
open class CXPlayDTMFCallAction: CXCallAction, @unchecked Sendable {
  public enum ActionType: Int, Sendable { case singleTone = 1, softPause, hardPause }
  open var digits: String, type: ActionType
  public init(call callUUID: UUID, digits: String, type: ActionType) { self.digits = digits; self.type = type; super.init(call: callUUID) }
}
open class CXTransaction: NSObject, @unchecked Sendable {
  public let uuid = UUID()
  open private(set) var actions: [CXAction]
  open var isComplete: Bool { actions.allSatisfy(\.isComplete) }
  public override init() { actions = [] }
  public init(actions: [CXAction]) { self.actions = actions }
  public convenience init(action: CXAction) { self.init(actions: [action]) }
  open func addAction(_ action: CXAction) { actions.append(action) }
}

// MARK: Calls
open class CXCall: NSObject, @unchecked Sendable {
  public let uuid: UUID, isOutgoing: Bool
  open fileprivate(set) var isOnHold = false, hasConnected = false, hasEnded = false
  init(_ uuid: UUID, _ outgoing: Bool) { self.uuid = uuid; isOutgoing = outgoing }
  fileprivate func now() -> CXCall { let new = CXCall(uuid, isOutgoing); new.isOnHold = isOnHold; new.hasConnected = hasConnected; new.hasEnded = hasEnded; return new }
  open func isEqual(to call: CXCall) -> Bool { call.uuid == uuid }
}
public protocol CXCallObserverDelegate: AnyObject { func callObserver(_ callObserver: CXCallObserver, callChanged call: CXCall) }
/// The calls of this app, and who looks at them.
private final class Calls: @unchecked Sendable {
  struct Watch { weak var observer: CXCallObserver? }
  static let shared = Calls()
  let lock = NSLock()
  var calls: [CXCall] = [], watches: [Watch] = []
  weak var provider: CXProvider?
  func find(_ id: UUID) -> CXCall? { lock.withLock { calls.first { $0.uuid == id } } }
  func add(_ call: CXCall) { lock.withLock { calls.append(call) }; tell(call) }
  func change(_ id: UUID, _ change: (CXCall) -> Void) {
    guard let call = find(id) else { return }
    change(call); if call.hasEnded { lock.withLock { calls.removeAll { $0 === call } } }
    tell(call)
  }
  /// Everyone gets the call as it is now.
  func tell(_ call: CXCall) { let call = call.now(); for watch in lock.withLock({ watches }) { watch.observer?.tell(call) } }
}
open class CXCallObserver: NSObject, @unchecked Sendable {
  private weak var delegate: (any CXCallObserverDelegate)?
  private var queue: DispatchQueue?
  open var calls: [CXCall] { Calls.shared.lock.withLock { Calls.shared.calls } }
  public override init() { super.init(); let calls = Calls.shared; calls.lock.withLock { calls.watches.removeAll { $0.observer == nil }; calls.watches.append(.init(observer: self)) } }
  open func setDelegate(_ delegate: (any CXCallObserverDelegate)?, queue: DispatchQueue?) { self.delegate = delegate; self.queue = queue }
  fileprivate func tell(_ call: CXCall) { guard delegate != nil else { return }; (queue ?? .main).async { [self] in delegate?.callObserver(self, callChanged: call) } }
}
open class CXCallController: NSObject, @unchecked Sendable {
  public let callObserver = CXCallObserver()
  private let queue: DispatchQueue
  public override init() { queue = .main }
  public init(queue: DispatchQueue) { self.queue = queue }
  @preconcurrency open func request(_ transaction: CXTransaction, completion: @escaping @Sendable ((any Error)?) -> Void) {
    let problem = check(transaction)
    if problem == nil { Calls.shared.provider?.run(transaction) }
    queue.async { completion(problem.map { CXErrorCodeRequestTransactionError($0) }) }
  }
  open func request(_ transaction: CXTransaction) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in request(transaction) { $0.map { done.resume(throwing: $0) } ?? done.resume() } } }
  @preconcurrency open func requestTransaction(with actions: [CXAction], completion: @escaping @Sendable ((any Error)?) -> Void) { request(CXTransaction(actions: actions), completion: completion) }
  @preconcurrency open func requestTransaction(with action: CXAction, completion: @escaping @Sendable ((any Error)?) -> Void) { request(CXTransaction(action: action), completion: completion) }
  private func check(_ transaction: CXTransaction) -> CXErrorCodeRequestTransactionError.Code? {
    guard Calls.shared.provider != nil else { return .unknownCallProvider }
    if transaction.actions.isEmpty { return .emptyTransaction }
    for case let action as CXCallAction in transaction.actions {
      let known = Calls.shared.find(action.callUUID) != nil
      if action is CXStartCallAction { if known { return .callUUIDAlreadyExists } } else if !known { return .unknownCallUUID }
    }
    return nil
  }
}

public protocol CXProviderDelegate: NSObjectProtocol {
  func providerDidReset(_ provider: CXProvider)
  // Optional in Objective-C.
  func providerDidBegin(_ provider: CXProvider)
  func provider(_ provider: CXProvider, execute transaction: CXTransaction) -> Bool
  func provider(_ provider: CXProvider, perform action: CXStartCallAction)
  func provider(_ provider: CXProvider, perform action: CXAnswerCallAction)
  func provider(_ provider: CXProvider, perform action: CXEndCallAction)
  func provider(_ provider: CXProvider, perform action: CXSetHeldCallAction)
  func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction)
  func provider(_ provider: CXProvider, perform action: CXSetGroupCallAction)
  func provider(_ provider: CXProvider, perform action: CXPlayDTMFCallAction)
  func provider(_ provider: CXProvider, timedOutPerforming action: CXAction)
  func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession)
  func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession)
}
extension CXProviderDelegate {
  public func providerDidBegin(_ provider: CXProvider) {}
  public func provider(_ provider: CXProvider, execute transaction: CXTransaction) -> Bool { false }
  public func provider(_ provider: CXProvider, perform action: CXStartCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXAnswerCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXEndCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXSetHeldCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXSetMutedCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXSetGroupCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, perform action: CXPlayDTMFCallAction) { action.fail() }
  public func provider(_ provider: CXProvider, timedOutPerforming action: CXAction) {}
  public func provider(_ provider: CXProvider, didActivate audioSession: AVAudioSession) {}
  public func provider(_ provider: CXProvider, didDeactivate audioSession: AVAudioSession) {}
}
open class CXProvider: NSObject, @unchecked Sendable {
  open var configuration: CXProviderConfiguration
  private weak var delegate: (any CXProviderDelegate)?
  private var queue = DispatchQueue.main, waiting: [CXTransaction] = [], active = false
  public init(configuration: CXProviderConfiguration) { self.configuration = configuration; super.init(); Calls.shared.provider = self }
  open var pendingTransactions: [CXTransaction] { waiting.filter { !$0.isComplete } }
  open func pendingCallActions(of callActionClass: AnyClass, withCall callUUID: UUID) -> [CXCallAction] { pendingTransactions.flatMap(\.actions).compactMap { $0 as? CXCallAction }.filter { !$0.isComplete && $0.callUUID == callUUID && $0.isKind(of: callActionClass) } }
  open func setDelegate(_ delegate: (any CXProviderDelegate)?, queue: DispatchQueue?) {
    self.delegate = delegate; self.queue = queue ?? .main
    self.queue.async { [self] in self.delegate?.providerDidBegin(self) }
  }
  @preconcurrency open func reportNewIncomingCall(with UUID: UUID, update: CXCallUpdate, completion: @escaping @Sendable ((any Error)?) -> Void) {
    let known = Calls.shared.find(UUID) != nil
    if !known { Calls.shared.add(CXCall(UUID, false)) }
    queue.async { completion(known ? CXErrorCodeIncomingCallError(.callUUIDAlreadyExists) : nil) }
  }
  open func reportNewIncomingCall(with UUID: UUID, update: CXCallUpdate) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in reportNewIncomingCall(with: UUID, update: update) { $0.map { done.resume(throwing: $0) } ?? done.resume() } } }
  open func reportCall(with UUID: UUID, updated update: CXCallUpdate) {}
  open func reportCall(with UUID: UUID, endedAt dateEnded: Date?, reason endedReason: CXCallEndedReason) { Calls.shared.change(UUID) { $0.hasEnded = true }; settle() }
  open func reportOutgoingCall(with UUID: UUID, startedConnectingAt dateStartedConnecting: Date?) {}
  open func reportOutgoingCall(with UUID: UUID, connectedAt dateConnected: Date?) { Calls.shared.change(UUID) { $0.hasConnected = true } }
  /// Only a notification extension calls this, and those don't run here.
  @preconcurrency open class func reportNewIncomingVoIPPushPayload(_ dictionaryPayload: [AnyHashable: Any], completion: (@Sendable ((any Error)?) -> Void)? = nil) { DispatchQueue.global().async { completion?(CXErrorCodeIncomingCallError(.unentitled)) } }
  open func invalidate() { for call in Calls.shared.lock.withLock({ Calls.shared.calls }) { Calls.shared.change(call.uuid) { $0.hasEnded = true } }; queue.async { [self] in delegate?.providerDidReset(self) }; if Calls.shared.provider === self { Calls.shared.provider = nil } }

  /// The audio session is the app's while there is a call that was answered or placed.
  private func settle() {
    let now = Calls.shared.lock.withLock { Calls.shared.calls.contains { $0.hasConnected || $0.isOutgoing } }
    queue.async { [self] in
      guard now != active else { return }; active = now
      if now { delegate?.provider(self, didActivate: .sharedInstance()) } else { delegate?.provider(self, didDeactivate: .sharedInstance()) }
    }
  }
  fileprivate func run(_ transaction: CXTransaction) {
    queue.async { [self] in
      waiting.removeAll(where: \.isComplete); waiting.append(transaction)
      for action in transaction.actions {
        action.timeoutDate = Date().addingTimeInterval(60)
        if let start = action as? CXStartCallAction { Calls.shared.add(CXCall(start.callUUID, true)) }
        action.ended = { [weak self] done in
          guard let action = action as? CXCallAction else { return }
          Calls.shared.change(action.callUUID) { call in
            switch action {
            case is CXStartCallAction: if !done { call.hasEnded = true }
            case is CXAnswerCallAction: if done { call.hasConnected = true }
            case is CXEndCallAction: if done { call.hasEnded = true }
            case let hold as CXSetHeldCallAction: if done { call.isOnHold = hold.isOnHold }
            default: break
            }
          }
          self?.settle()
        }
      }
      guard let delegate else { return transaction.actions.forEach { $0.fail() } }
      if delegate.provider(self, execute: transaction) == true { return }   // no answer where an Objective-C class lacks the method
      for action in transaction.actions where !action.isComplete {
        let asked: Void?
        switch action {
        case let action as CXStartCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXAnswerCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXEndCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXSetHeldCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXSetMutedCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXSetGroupCallAction: asked = delegate.provider(self, perform: action)
        case let action as CXPlayDTMFCallAction: asked = delegate.provider(self, perform: action)
        default: asked = nil
        }
        if asked == nil { action.fail() }
        queue.asyncAfter(deadline: .now() + 60) { [weak self] in if let self, !action.isComplete { self.delegate?.provider(self, timedOutPerforming: action); action.fail() } }
      }
    }
  }
}
