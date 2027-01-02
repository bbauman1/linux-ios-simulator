// The names of Apple's ScreenTime, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("ScreenTime: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class STWebpageController: UIViewController {
  open var suppressUsageRecording: Bool = false
  open var url: URL? = nil
  open var urlIsBlocked: Bool = false
  open var urlIsPictureInPicture: Bool = false
  open var urlIsPlayingVideo: Bool = false
  open var profileIdentifier: STWebHistory.ProfileIdentifier? = nil
  open func setBundleIdentifier(_ a: String) throws { throw _unavailable() }
}
open class STScreenTimeConfigurationObserver: NSObject, @unchecked Sendable {
  open var configuration: STScreenTimeConfiguration? = nil
  public convenience init(updateQueue: DispatchQueue) { self.init() }
  open func startObserving() {  }
  open func stopObserving() {  }
}
open class STScreenTimeConfiguration: NSObject, @unchecked Sendable {
  open var enforcesChildRestrictions: Bool = false
}
open class STWebHistory: NSObject, @unchecked Sendable {
  public convenience init(bundleIdentifier: String) throws { self.init() }
  public convenience init(bundleIdentifier: String, profileIdentifier: STWebHistory.ProfileIdentifier? = nil) throws { self.init() }
  public convenience init(profileIdentifier: STWebHistory.ProfileIdentifier? = nil) { self.init() }
  open func deleteAllHistory() {  }
  open func deleteHistory(during: DateInterval) {  }
  open func deleteHistory(for a: URL) {  }
  open func fetchAllHistory(completionHandler: @escaping (Set<URL>?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func fetchHistory(during: DateInterval, completionHandler: @escaping (Set<URL>?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  open func fetchAllHistory() async throws -> Set<URL> { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Set<URL>, any Error>) in fetchAllHistory(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func fetchHistory(during: DateInterval) async throws -> Set<URL> { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Set<URL>, any Error>) in fetchHistory(during: during, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
extension STWebHistory { public struct ProfileIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
