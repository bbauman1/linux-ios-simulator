@_exported import CoreFoundation
import Dispatch
import Foundation
import Glibc
import Network

public struct SCNetworkReachabilityFlags: OptionSet, Sendable {
    public let rawValue: UInt32
    public init(rawValue: UInt32) { self.rawValue = rawValue }
    public static let transientConnection = Self(rawValue: 1 << 0)
    public static let reachable = Self(rawValue: 1 << 1)
    public static let connectionRequired = Self(rawValue: 1 << 2)
    public static let connectionOnTraffic = Self(rawValue: 1 << 3)
    public static let connectionAutomatic = connectionOnTraffic
    public static let interventionRequired = Self(rawValue: 1 << 4)
    public static let connectionOnDemand = Self(rawValue: 1 << 5)
    public static let isLocalAddress = Self(rawValue: 1 << 16)
    public static let isDirect = Self(rawValue: 1 << 17)
    public static let isWWAN = Self(rawValue: 1 << 18)
}

// These are C function pointers on Apple's systems. A Swift class cannot appear in one here, so they are plain
// functions; closures and function names are passed the same way.
public typealias SCNetworkReachabilityCallBack = (SCNetworkReachability, SCNetworkReachabilityFlags, UnsafeMutableRawPointer?) -> Void

public struct SCNetworkReachabilityContext {
    public var version: CFIndex
    public var info: UnsafeMutableRawPointer?
    public var retain: ((UnsafeRawPointer) -> UnsafeRawPointer)?
    public var release: ((UnsafeRawPointer) -> Void)?
    public var copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)?
    public init(
        version: CFIndex, info: UnsafeMutableRawPointer?, retain: ((UnsafeRawPointer) -> UnsafeRawPointer)?,
        release: ((UnsafeRawPointer) -> Void)?,
        copyDescription: ((UnsafeRawPointer) -> Unmanaged<CFString>)?
    ) {
        (self.version, self.info, self.retain, self.release, self.copyDescription) = (version, info, retain, release, copyDescription)
    }
}

public final class SCNetworkReachability: @unchecked Sendable {
    let isLoopback: Bool
    fileprivate let lock = NSLock()
    fileprivate var callback: SCNetworkReachabilityCallBack?
    fileprivate var context: SCNetworkReachabilityContext?
    fileprivate var monitor: NWPathMonitor?
    fileprivate var last: SCNetworkReachabilityFlags?

    init(isLoopback: Bool) { self.isLoopback = isLoopback }
    deinit {
        monitor?.cancel()
        releaseContext()
    }
    fileprivate func releaseContext() {
        if let context, let info = context.info { context.release?(info) }
        context = nil
    }

    /// Like Apple's, this says whether a packet could leave the device, not whether the host answers.
    fileprivate func flags(for path: NWPath) -> SCNetworkReachabilityFlags {
        if isLoopback { return [.reachable, .isLocalAddress, .isDirect] }
        guard path.status == .satisfied else { return [] }
        return path.availableInterfaces.first?.type == .cellular ? [.reachable, .isWWAN] : [.reachable]
    }
    fileprivate func changed(to path: NWPath) {
        let new = flags(for: path)
        let (callback, info): (SCNetworkReachabilityCallBack?, UnsafeMutableRawPointer?) = lock.withLock {
            defer { last = new }
            return last == nil || last == new ? (nil, nil) : (self.callback, context?.info)
        }
        callback?(self, new, info)
    }
}

/// None of the functions here leaves an error behind.
public let kSCStatusOK = 0
public func SCError() -> Int32 { 0 }
public func SCErrorString(_ status: Int32) -> UnsafePointer<CChar> { status == 0 ? successText : failureText }
private nonisolated(unsafe) let successText = UnsafePointer(strdup("Success!")!), failureText = UnsafePointer(strdup("Failed!")!)

public func SCNetworkReachabilityCreateWithName(_ allocator: CFAllocator?, _ nodename: UnsafePointer<CChar>) -> SCNetworkReachability? {
    let name = String(cString: nodename)
    if name.isEmpty { fail(1002); return nil }
    return SCNetworkReachability(isLoopback: name == "localhost" || name.hasPrefix("127.") || name == "::1")
}
public func SCNetworkReachabilityCreateWithAddress(_ allocator: CFAllocator?, _ address: UnsafePointer<sockaddr>) -> SCNetworkReachability? {
    let raw = UnsafeRawPointer(address)
    switch Int32(address.pointee.sa_family) {
    case AF_INET: return SCNetworkReachability(isLoopback: raw.load(fromByteOffset: 4, as: UInt8.self) == 127)
    case AF_INET6:
        let bytes = UnsafeRawBufferPointer(start: raw + 8, count: 16)
        return SCNetworkReachability(isLoopback: bytes.dropLast().allSatisfy { $0 == 0 } && bytes[15] == 1)
    default: fail(1002); return nil
    }
}

public func SCNetworkReachabilityGetFlags(_ target: SCNetworkReachability, _ flags: UnsafeMutablePointer<SCNetworkReachabilityFlags>) -> Bool {
    flags.pointee = target.flags(for: NWPathMonitor().currentPath)
    return true
}

@discardableResult
public func SCNetworkReachabilitySetCallback(
    _ target: SCNetworkReachability, _ callout: SCNetworkReachabilityCallBack?, _ context: UnsafeMutablePointer<SCNetworkReachabilityContext>?
) -> Bool {
    target.lock.withLock {
        target.releaseContext()
        target.callback = callout
        guard callout != nil, var copy = context?.pointee else { return }
        if let info = copy.info, let retain = copy.retain { copy.info = UnsafeMutableRawPointer(mutating: retain(info)) }
        target.context = copy
    }
    return true
}

@discardableResult
public func SCNetworkReachabilitySetDispatchQueue(_ target: SCNetworkReachability, _ queue: DispatchQueue?) -> Bool {
    target.lock.withLock {
        target.monitor?.cancel()
        target.monitor = nil
        target.last = nil
        guard let queue else { return }
        let monitor = NWPathMonitor()
        target.last = target.flags(for: monitor.currentPath)
        monitor.pathUpdateHandler = { [weak target] in target?.changed(to: $0) }
        monitor.start(queue: queue)
        target.monitor = monitor
    }
    return true
}

/// Callbacks come on the main queue whatever the run loop is; apps nearly always pass the main one.
@discardableResult
public func SCNetworkReachabilityScheduleWithRunLoop(_ target: SCNetworkReachability, _ runLoop: RunLoop, _ mode: CFString) -> Bool {
    SCNetworkReachabilitySetDispatchQueue(target, .main)
}
@discardableResult
public func SCNetworkReachabilityUnscheduleFromRunLoop(_ target: SCNetworkReachability, _ runLoop: RunLoop, _ mode: CFString) -> Bool {
    SCNetworkReachabilitySetDispatchQueue(target, nil)
}
/// With a CFRunLoop. Only the main one is meant.
@_disfavoredOverload @discardableResult public func SCNetworkReachabilityScheduleWithRunLoop(_ target: SCNetworkReachability, _ runLoop: AnyObject?, _ mode: CFString) -> Bool { SCNetworkReachabilityScheduleWithRunLoop(target, RunLoop.main, mode) }
