import Foundation
import FoundationAdditions
import Synchronization

// The last error of a call in this framework. Apple keeps one for each thread.
private let lastErrorKey = "SystemConfiguration.error"
func fail(_ status: Int) { Thread.current.threadDictionary[lastErrorKey] = status }
/// Apple's header gives these words next to the numbers.
private let words: [Int: String] = [0: "Success!", 1001: "Failed!", 1002: "Invalid argument", 1003: "Permission denied", 1004: "No such key", 1005: "Key already defined", 1006: "Lock already held", 1007: "Lock required for this operation", 2001: "Configuration daemon session not active",
  2002: "Configuration daemon not (or no longer) available", 2003: "Notifier is currently active", 3001: "Preference session not active", 3002: "Preferences update currently in progress", 3003: "Configuration file not found", 3004: "No such link", 3005: "Write attempted on stale version of object", 3006: "Maximum link count exceeded", 4001: "Network reachability cannot be determined", 5001: "Network service for connection not available"]
nonisolated(unsafe) private let texts = words.mapValues { UnsafePointer(strdup($0)!) }
nonisolated(unsafe) private let unknown = UnsafePointer(strdup("Unknown error")!)
public func SCError() -> Int32 { Int32(Thread.current.threadDictionary[lastErrorKey] as? Int ?? 0) }
public func SCErrorString(_ status: Int32) -> UnsafePointer<CChar> { texts[Int(status)] ?? (status > 0 && status < 200 ? UnsafePointer(strerror(status)!) : unknown) }
nonisolated(unsafe) public let kCFErrorDomainSystemConfiguration: CFString = "com.apple.SystemConfiguration"
public func SCCopyLastError() -> CFError { let status = SCError(); return NSError(domain: "com.apple.SystemConfiguration", code: Int(status), userInfo: [NSLocalizedDescriptionKey: String(cString: SCErrorString(status))]) }
