// CFHost: the addresses of a name and the name of an address. With a client, the answer comes on its run loop, otherwise the call waits.
// The Objective-C compiler's Foundation has this file too.
import CoreFoundation
import Foundation
import Glibc

public typealias CFAllocatorRetainCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFAllocatorReleaseCallBack = @convention(c) (UnsafeRawPointer?) -> Void
public typealias CFAllocatorCopyDescriptionCallBack = @convention(c) (UnsafeRawPointer?) -> UnsafeRawPointer?
public typealias CFHostClientCallBack = (CFHost, CFHostInfoType, UnsafePointer<CFStreamError>?, UnsafeMutableRawPointer?) -> Void
public enum CFHostInfoType: Int32, Sendable { case addresses, names, reachability }
public struct CFHostClientContext: @unchecked Sendable {
  public var version: CFIndex = 0
  public var info: UnsafeMutableRawPointer?
  public var retain: CFAllocatorRetainCallBack?
  public var release: CFAllocatorReleaseCallBack?
  public var copyDescription: CFAllocatorCopyDescriptionCallBack?
  public init() {}
  public init(version: CFIndex, info: UnsafeMutableRawPointer?, retain: CFAllocatorRetainCallBack?, release: CFAllocatorReleaseCallBack?, copyDescription: CFAllocatorCopyDescriptionCallBack?) {
    self.version = version; self.info = info; self.retain = retain; self.release = release; self.copyDescription = copyDescription
  }
}
open class CFHost: NSObject, @unchecked Sendable {
  fileprivate struct Client { var call: CFHostClientCallBack, info: UnsafeMutableRawPointer?, release: CFAllocatorReleaseCallBack? }
  fileprivate let name: String?, given: Data?, lock = NSLock()
  fileprivate var addresses: NSArray?, names: NSArray?
  fileprivate var client: Client?, loops: [(loop: CFRunLoop, mode: CFString)] = [], asked = 0, isAsking = false
  fileprivate init(name: String?, address: Data?) { self.name = name; given = address }
  deinit { if let client { client.release?(client.info) } }

  /// Asks the system and waits. 0, or the error of getaddrinfo
  fileprivate func find(_ info: CFHostInfoType) -> Int32 {
    switch info {
    case .addresses:
      if let given { lock.withLock { addresses = [given] as NSArray }; return 0 }
      var hints = addrinfo(), list: UnsafeMutablePointer<addrinfo>?; hints.ai_socktype = Int32(SOCK_STREAM.rawValue)
      let result = getaddrinfo(name ?? "", nil, &hints, &list); guard result == 0 else { return result }; defer { freeaddrinfo(list) }
      let all = sequence(first: list, next: { $0?.pointee.ai_next }).compactMap { $0.map { Data(bytes: $0.pointee.ai_addr, count: Int($0.pointee.ai_addrlen)) } }
      lock.withLock { addresses = all as NSArray }; return 0
    case .names:
      if let name { lock.withLock { names = [name] as NSArray }; return 0 }
      guard let given else { return EAI_NONAME }; var text = [CChar](repeating: 0, count: 1025)
      let result = given.withUnsafeBytes { getnameinfo($0.baseAddress!.assumingMemoryBound(to: sockaddr.self), socklen_t(given.count), &text, 1025, nil, 0, Int32(NI_NAMEREQD)) }; guard result == 0 else { return result }
      let found = String(cString: text); lock.withLock { names = [found] as NSArray }; return 0
    case .reachability: return 0
    }
  }
}
private func failure(_ code: Int32) -> CFStreamError { CFStreamError(domain: code == 0 ? 0 : 12, error: code) }  // kCFStreamErrorDomainNetDB

public func CFHostCreateWithName(_ allocator: CFAllocator?, _ hostname: CFString) -> Unmanaged<CFHost> { .passRetained(CFHost(name: "\(hostname)", address: nil)) }
public func CFHostCreateWithAddress(_ allocator: CFAllocator?, _ addr: CFData) -> Unmanaged<CFHost> { .passRetained(CFHost(name: nil, address: addr as Data)) }
public func CFHostCreateCopy(_ alloc: CFAllocator?, _ host: CFHost) -> Unmanaged<CFHost> {
  let copy = CFHost(name: host.name, address: host.given); host.lock.withLock { copy.addresses = host.addresses; copy.names = host.names }; return .passRetained(copy)
}
@discardableResult public func CFHostSetClient(_ theHost: CFHost, _ clientCB: CFHostClientCallBack?, _ clientContext: UnsafeMutablePointer<CFHostClientContext>?) -> Bool {
  let context = clientContext?.pointee, next = clientCB.map { CFHost.Client(call: $0, info: context?.info, release: context?.release) }; if next != nil { _ = context?.retain?(context?.info) }
  let old = theHost.lock.withLock { let old = theHost.client; theHost.client = next; return old }; if let old { old.release?(old.info) }; return true
}
public func CFHostScheduleWithRunLoop(_ theHost: CFHost, _ runLoop: CFRunLoop, _ runLoopMode: CFString) { theHost.lock.withLock { theHost.loops.append((runLoop, runLoopMode)) } }
public func CFHostUnscheduleFromRunLoop(_ theHost: CFHost, _ runLoop: CFRunLoop, _ runLoopMode: CFString) { theHost.lock.withLock { theHost.loops.removeAll { $0.loop === runLoop && "\($0.mode)" == "\(runLoopMode)" } } }
/// Without a client it waits for the answer. With one it returns at once, and the client hears on its run loop.
@discardableResult public func CFHostStartInfoResolution(_ theHost: CFHost, _ info: CFHostInfoType, _ error: UnsafeMutablePointer<CFStreamError>?) -> Bool {
  let host = theHost, turn: Int? = host.lock.withLock { host.asked += 1; host.isAsking = true; return host.client == nil ? nil : host.asked }
  guard let turn else { let code = host.find(info); host.lock.withLock { host.isAsking = false }; error?.pointee = failure(code); return code == 0 }
  error?.pointee = failure(0)
  Thread.detachNewThread { @Sendable in
    let code = host.find(info)
    guard let place = host.lock.withLock({ host.asked == turn && host.isAsking ? host.loops.first : nil }) else { return }
    CFRunLoopPerformBlock(place.loop, place.mode) {
      guard let client = host.lock.withLock({ () -> CFHost.Client? in guard host.asked == turn, host.isAsking else { return nil }; host.isAsking = false; return host.client }) else { return }
      var why = failure(code); client.call(host, info, &why, client.info)
    }
    CFRunLoopWakeUp(place.loop)
  }
  return true
}
public func CFHostCancelInfoResolution(_ theHost: CFHost, _ info: CFHostInfoType) { theHost.lock.withLock { theHost.isAsking = false } }
public func CFHostGetAddressing(_ theHost: CFHost, _ hasBeenResolved: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? {
  let all = theHost.lock.withLock { theHost.addresses }; hasBeenResolved?.pointee = DarwinBoolean(all != nil); return all.map { .passUnretained($0 as CFArray) }
}
public func CFHostGetNames(_ theHost: CFHost, _ hasBeenResolved: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFArray>? {
  let all = theHost.lock.withLock { theHost.names }; hasBeenResolved?.pointee = DarwinBoolean(all != nil); return all.map { .passUnretained($0 as CFArray) }
}
/// Nothing measures how a host is reached: use SCNetworkReachability.
public func CFHostGetReachability(_ theHost: CFHost, _ hasBeenResolved: UnsafeMutablePointer<DarwinBoolean>?) -> Unmanaged<CFData>? { hasBeenResolved?.pointee = false; return nil }
