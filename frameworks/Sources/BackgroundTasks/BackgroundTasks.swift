import Dispatch
@_exported import Foundation

open class BGTaskRequest: NSObject, NSCopying, @unchecked Sendable {
  public let identifier: String
  open var earliestBeginDate: Date?
  init(_ identifier: String) { self.identifier = identifier }
  open func copy(with zone: NSZone? = nil) -> Any { self }
}
open class BGAppRefreshTaskRequest: BGTaskRequest, @unchecked Sendable { public init(identifier: String) { super.init(identifier) } }
open class BGProcessingTaskRequest: BGTaskRequest, @unchecked Sendable {
  open var requiresNetworkConnectivity = false, requiresExternalPower = false
  public init(identifier: String) { super.init(identifier) }
}
/// Work the user started that goes on after the app leaves the screen. It runs only when somebody asks, like the others.
open class BGContinuedProcessingTaskRequest: BGTaskRequest, @unchecked Sendable {
  public enum SubmissionStrategy: Int, Sendable { case fail, queue }
  public struct Resources: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let gpu = Resources(rawValue: 1)
  }
  open var title: String, subtitle: String
  open var strategy = SubmissionStrategy.queue, requiredResources: Resources = []
  public init(identifier: String, title: String, subtitle: String) { self.title = title; self.subtitle = subtitle; super.init(identifier) }
}
open class BGTask: NSObject, @unchecked Sendable {
  public let identifier: String
  open var expirationHandler: (() -> Void)?
  private let lock = NSLock(); private var done = false
  init(_ identifier: String) { self.identifier = identifier }
  open func setTaskCompleted(success: Bool) {
    guard lock.withLock({ let first = !done; done = true; return first }) else { return }
    NotificationCenter.default.post(name: .init("SimulatorBackgroundTaskCompleted"), object: nil, userInfo: ["identifier": identifier, "success": success])
  }
}
open class BGAppRefreshTask: BGTask, @unchecked Sendable {}
open class BGProcessingTask: BGTask, @unchecked Sendable {}
open class BGContinuedProcessingTask: BGTask, ProgressReporting, @unchecked Sendable {
  open private(set) var title: String, subtitle: String
  public let progress = Progress(totalUnitCount: 0)
  init(_ request: BGContinuedProcessingTaskRequest) { title = request.title; subtitle = request.subtitle; super.init(request.identifier) }
  open func updateTitle(_ title: String, subtitle: String) { self.title = title; self.subtitle = subtitle }
}

/// Tasks only run when somebody asks: `simview background_task <identifier>`, or post `SimulatorBackgroundTaskLaunch` to the default notification center with "identifier".
/// `SimulatorBackgroundTaskExpire` calls the expiration handler of a running one.
open class BGTaskScheduler: NSObject, @unchecked Sendable {
  public static let shared = BGTaskScheduler()
  /// What a task may ask for beyond the processor. There is no graphics chip here to work on in the background.
  public class var supportedResources: BGContinuedProcessingTaskRequest.Resources { [] }
  public static let errorDomain = "BGTaskSchedulerErrorDomain"
  public struct Error: CustomNSError, Swift.Error, Sendable {
    public enum Code: Int, Sendable { case unavailable = 1, tooManyPendingTaskRequests, notPermitted, immediateRunIneligible }
    public let code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { BGTaskScheduler.errorDomain }
    public var errorCode: Int { code.rawValue }
    public static var unavailable: Code { .unavailable }
    public static var tooManyPendingTaskRequests: Code { .tooManyPendingTaskRequests }
    public static var notPermitted: Code { .notPermitted }
    public static var immediateRunIneligible: Code { .immediateRunIneligible }
  }
  private let lock = NSLock()
  private var handlers: [String: (DispatchQueue?, (BGTask) -> Void)] = [:], requests: [BGTaskRequest] = [], running: [String: BGTask] = [:]
  private override init() {
    super.init()
    NotificationCenter.default.addObserver(forName: .init("SimulatorBackgroundTaskLaunch"), object: nil, queue: nil) { [weak self] in ($0.userInfo?["identifier"] as? String).map { self?.launch($0) } }
    NotificationCenter.default.addObserver(forName: .init("SimulatorBackgroundTaskExpire"), object: nil, queue: nil) { [weak self] note in
      guard let self, let id = note.userInfo?["identifier"] as? String else { return }
      self.lock.withLock { self.running.removeValue(forKey: id) }?.expirationHandler?()
    }
  }
  private var permitted: [String] { Bundle.main.object(forInfoDictionaryKey: "BGTaskSchedulerPermittedIdentifiers") as? [String] ?? [] }
  private func isPermitted(_ id: String) -> Bool { permitted.contains { $0 == id || ($0.hasSuffix("*") && id.hasPrefix($0.dropLast())) } }

  @discardableResult
  open func register(forTaskWithIdentifier identifier: String, using queue: DispatchQueue?, launchHandler: @escaping (BGTask) -> Void) -> Bool {
    guard isPermitted(identifier) else { return false }
    return lock.withLock { if handlers[identifier] != nil { return false }; handlers[identifier] = (queue, launchHandler); return true }
  }
  open func submit(_ request: BGTaskRequest) throws {
    guard isPermitted(request.identifier) else { throw Error(.notPermitted) }
    // Nothing starts right away here, which is what this strategy insists on
    if (request as? BGContinuedProcessingTaskRequest)?.strategy == .fail { throw Error(.unavailable) }
    try lock.withLock {
      requests.removeAll { $0.identifier == request.identifier }
      if requests.count(where: { type(of: $0) == type(of: request) }) >= (request is BGAppRefreshTaskRequest ? 1 : 10) { throw Error(.tooManyPendingTaskRequests) }
      requests.append(request)
    }
  }
  @preconcurrency open func submitTaskRequest(_ taskRequest: BGTaskRequest, completionHandler: @escaping @Sendable ((any Swift.Error)?) -> Void) { var problem: (any Swift.Error)?; do { try submit(taskRequest) } catch { problem = error }; DispatchQueue.global().async { [problem] in completionHandler(problem) } }
  open func submitTaskRequest(_ taskRequest: BGTaskRequest) async throws { try submit(taskRequest) }
  open func cancel(taskRequestWithIdentifier identifier: String) { lock.withLock { requests.removeAll { $0.identifier == identifier } } }
  open func cancelAllTaskRequests() { lock.withLock { requests = [] } }
  @preconcurrency open func getPendingTaskRequests(completionHandler: @escaping @Sendable ([BGTaskRequest]) -> Void) { let all = lock.withLock { requests }; DispatchQueue.global().async { completionHandler(all) } }
  open func pendingTaskRequests() async -> [BGTaskRequest] { lock.withLock { requests } }

  /// Returns whether the app has registered a handler for it.
  @discardableResult fileprivate func launch(_ identifier: String) -> Bool {
    let ready = lock.withLock { () -> (DispatchQueue?, (BGTask) -> Void, BGTask)? in
      guard let (queue, handler) = handlers[identifier] else { return nil }
      let request = requests.firstIndex { $0.identifier == identifier }.map { requests.remove(at: $0) }
      let task: BGTask
      if let request = request as? BGContinuedProcessingTaskRequest { task = BGContinuedProcessingTask(request) }
      else { task = request is BGProcessingTaskRequest ? BGProcessingTask(identifier) : BGAppRefreshTask(identifier) }
      running[identifier] = task
      return (queue, handler, task)
    }
    guard let (queue, handler, task) = ready else { return false }
    nonisolated(unsafe) let run = handler
    (queue ?? .global()).async { run(task) }
    return true
  }
  /// For a scene's `backgroundTask`, which takes the request without a handler.
  fileprivate func take(_ identifier: String) { lock.withLock { requests.removeAll { $0.identifier == identifier } } }
}
/// For `catch BGTaskScheduler.Error.notPermitted`
extension BGTaskScheduler.Error.Code { public static func ~= (code: Self, error: any Swift.Error) -> Bool { (error as? BGTaskScheduler.Error)?.code == code } }
/// The screen looks this up by name. `isTaken` says that a scene has already started the task.
@_cdecl("tapsim_background_task") public func _startBackgroundTask(_ identifier: UnsafePointer<CChar>, _ isTaken: Bool) -> Bool {
  let name = String(cString: identifier)
  if isTaken { BGTaskScheduler.shared.take(name); return true }
  return BGTaskScheduler.shared.launch(name)
}
