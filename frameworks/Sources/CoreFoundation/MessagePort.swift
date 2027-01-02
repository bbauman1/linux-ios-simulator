import Foundation

// Ports that answer messages by name. An app finds its own ports here. Those of other apps don't exist, as on a device without an app group.

public typealias CFMessagePortCallBack = (CFMessagePort?, Int32, CFData?, UnsafeMutableRawPointer?) -> Unmanaged<CFData>?
public typealias CFMessagePortInvalidationCallBack = (CFMessagePort?, UnsafeMutableRawPointer?) -> Void
public typealias CFMessagePortContext = CFRunLoopTimerContext
public let kCFMessagePortSuccess: Int32 = 0, kCFMessagePortSendTimeout: Int32 = -1, kCFMessagePortReceiveTimeout: Int32 = -2
public let kCFMessagePortIsInvalid: Int32 = -3, kCFMessagePortTransportError: Int32 = -4, kCFMessagePortBecameInvalidError: Int32 = -5

public final class CFMessagePort: @unchecked Sendable {
  private final class Message: @unchecked Sendable { let id: Int32, data: CFData?, answered = DispatchSemaphore(value: 0); var answer: CFData?; init(_ id: Int32, _ data: CFData?) { (self.id, self.data) = (id, data) } }
  fileprivate static let lock = NSLock()
  nonisolated(unsafe) fileprivate static var ports: [String: CFMessagePort] = [:]
  fileprivate let name: String?, callBack: CFMessagePortCallBack?, context: CFMessagePortContext?
  /// The port that gets what is sent to this one
  fileprivate weak var receiver: CFMessagePort?
  fileprivate var isValid = true, ended: CFMessagePortInvalidationCallBack?
  fileprivate var source: CFRunLoopSource?, loop: CFRunLoop?
  private var waiting: [Message] = []
  fileprivate init(name: String?, callBack: CFMessagePortCallBack?, context: CFMessagePortContext?, receiver: CFMessagePort? = nil) { (self.name, self.callBack, self.context, self.receiver) = (name, callBack, context, receiver) }

  fileprivate func makeSource(_ order: CFIndex) -> CFRunLoopSource? {
    if let source { return source }
    var context = CFRunLoopSourceContext()
    context.schedule = { [weak self] _, loop, _ in self?.loop = loop; self?.wake() }
    context.perform = { [weak self] _ in self?.answerAll() }
    source = withUnsafeMutablePointer(to: &context) { CFRunLoopSourceCreate(nil, order, $0) }
    return source
  }
  private func wake() {
    CFMessagePort.lock.lock(); let (source, loop, hasMail) = (source, loop, !waiting.isEmpty); CFMessagePort.lock.unlock()
    if hasMail, let source, let loop { CFRunLoopSourceSignal(source); CFRunLoopWakeUp(loop) }
  }
  private func answerAll() {
    while true {
      CFMessagePort.lock.lock(); let next = waiting.isEmpty ? nil : waiting.removeFirst(); CFMessagePort.lock.unlock()
      guard let next else { return }
      next.answer = callBack?(self, next.id, next.data, context?.info)?.takeRetainedValue()
      next.answered.signal()
    }
  }
  /// Waits for the answer if there is a mode. As on iOS the thread's own run loop goes on in that mode, so a port on the same thread answers too.
  fileprivate func take(_ id: Int32, _ data: CFData?, waitsIn mode: CFString?, _ seconds: Double) -> (Int32, CFData?) {
    let message = Message(id, data)
    CFMessagePort.lock.lock(); waiting.append(message); CFMessagePort.lock.unlock()
    wake()
    guard let mode else { return (kCFMessagePortSuccess, nil) }
    let end = Date() + max(seconds, 0)
    while true {
      if message.answered.wait(timeout: .now() + 0.002) == .success { return (kCFMessagePortSuccess, message.answer) }
      if Date() > end { return (kCFMessagePortReceiveTimeout, nil) }
      _ = CFRunLoopRunInMode(CFRunLoopMode(mode), 0, true)
    }
  }
}
public func CFMessagePortCreateLocal(_ allocator: CFAllocator!, _ name: CFString!, _ callout: CFMessagePortCallBack!, _ context: UnsafeMutablePointer<CFMessagePortContext>!, _ shouldFreeInfo: UnsafeMutablePointer<DarwinBoolean>!) -> CFMessagePort! {
  let name = name.map { "\($0)" }
  CFMessagePort.lock.lock(); defer { CFMessagePort.lock.unlock() }
  shouldFreeInfo?.pointee = false
  if let name, let known = CFMessagePort.ports[name] { shouldFreeInfo?.pointee = true; return known }
  let port = CFMessagePort(name: name, callBack: callout, context: context?.pointee)
  if let name { CFMessagePort.ports[name] = port }
  return port
}
public func CFMessagePortCreateRemote(_ allocator: CFAllocator!, _ name: CFString!) -> CFMessagePort! {
  CFMessagePort.lock.lock(); defer { CFMessagePort.lock.unlock() }
  return CFMessagePort.ports["\(name!)"].map { CFMessagePort(name: $0.name, callBack: nil, context: nil, receiver: $0) }
}
@discardableResult
public func CFMessagePortSendRequest(_ remote: CFMessagePort!, _ msgid: Int32, _ data: CFData!, _ sendTimeout: CFTimeInterval, _ rcvTimeout: CFTimeInterval, _ replyMode: CFString!, _ returnData: UnsafeMutablePointer<Unmanaged<CFData>?>!) -> Int32 {
  guard remote.isValid, let receiver = remote.receiver, receiver.isValid else { return kCFMessagePortIsInvalid }
  let (status, answer) = receiver.take(msgid, data, waitsIn: replyMode, rcvTimeout)
  if let answer { returnData?.pointee = Unmanaged.passRetained(answer) }
  return status
}
public func CFMessagePortCreateRunLoopSource(_ allocator: CFAllocator!, _ local: CFMessagePort!, _ order: CFIndex) -> CFRunLoopSource! { local.makeSource(order) }
public func CFMessagePortInvalidate(_ port: CFMessagePort!) {
  CFMessagePort.lock.lock(); let was = port.isValid; port.isValid = false
  if let name = port.name, CFMessagePort.ports[name] === port { CFMessagePort.ports[name] = nil }
  CFMessagePort.lock.unlock()
  guard was else { return }
  if let source = port.source { CFRunLoopSourceInvalidate(source) }
  port.ended?(port, port.context?.info)
}
public func CFMessagePortIsValid(_ port: CFMessagePort!) -> Bool { port.isValid }
public func CFMessagePortIsRemote(_ port: CFMessagePort!) -> Bool { port.callBack == nil }
public func CFMessagePortGetName(_ port: CFMessagePort!) -> CFString! { port.name.map { $0 as NSString as CFString } }
public func CFMessagePortGetInvalidationCallBack(_ port: CFMessagePort!) -> CFMessagePortInvalidationCallBack! { port.ended }
public func CFMessagePortSetInvalidationCallBack(_ port: CFMessagePort!, _ callout: CFMessagePortInvalidationCallBack!) { port.ended = callout }
