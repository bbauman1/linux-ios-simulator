// The names of Apple's LinkSecurity, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("LinkSecurity: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class LSLinkSecurityManager: NSObject, @unchecked Sendable {
  public static let shared: LSLinkSecurityManager = LSLinkSecurityManager()
  open var hasFlaggedURLs: Bool = false
  open func addFlaggedURL(_ a: URL) {  }
  open func addFlaggedURLs(_ a: [URL]) {  }
  open func checkIsFlaggedURL(_ a: URL, completion: @escaping (Bool) -> Void) { completion(false) }
  @discardableResult open func checkIsFlaggedURL(_ a: URL) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in checkIsFlaggedURL(a, completion: { x in done.resume(returning: x) }) } }
}
