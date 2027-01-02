// The names of Apple's LockedCameraCapture, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("LockedCameraCapture: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct LockedCameraCaptureUIScene: @unchecked Sendable {
  private var _session: LockedCameraCaptureSession?; public var session: LockedCameraCaptureSession { get { _session ?? LockedCameraCaptureSession() } set { _session = newValue } }
  init() {}
}
open class LockedCameraCaptureSession: NSObject, @unchecked Sendable {
  open var sessionContentURL: URL = URL(fileURLWithPath: "/")
  open func invalidateSessionContent() async throws { throw _unavailable() }
}
extension LockedCameraCaptureSession { public enum ApplicationLaunchError: Swift.Error, Sendable, LocalizedError {
  case applicationNotFound
  case authenticationFailed
  case unknown
  public var errorCode: Int { 0 }
  public var failureReason: String? { nil }
} }
open class LockedCameraCaptureManager: NSObject, @unchecked Sendable {
  open var sessionContentURLs: [URL] = []
  public var sessionContentUpdates: some AsyncSequence<LockedCameraCaptureManager.SessionContentUpdate, Never> { AsyncStream<LockedCameraCaptureManager.SessionContentUpdate> { $0.finish() } }
  public static let shared: LockedCameraCaptureManager = LockedCameraCaptureManager()
  open func beginDelayingAppearance() {  }
  open func endDelayingAppearance() {  }
  open func invalidateSessionContent(at: URL) async throws { throw _unavailable() }
}
extension LockedCameraCaptureManager { public enum SessionContentUpdate: Sendable {
  case added(url: URL)
  case initial(urls: [URL])
  case removed(url: URL)
} }
public protocol LockedCameraCaptureExtension {
  associatedtype Body
  var body: Self.Body { get }
}
public protocol LockedCameraCaptureExtensionScene {
}
public let NSUserActivityTypeLockedCameraCapture: String = "NSUserActivityTypeLockedCameraCapture"
