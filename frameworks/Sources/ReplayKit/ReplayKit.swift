// The names of Apple's ReplayKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import CoreMedia

func _missing<T>(_ what: String = #function) -> T { fatalError("ReplayKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class RPScreenRecorder: NSObject, @unchecked Sendable {
  open var isAvailable: Bool = false
  open var isRecording: Bool = false
  open var isMicrophoneEnabled: Bool = false
  open var isCameraEnabled: Bool = false
  open var cameraPreviewView: UIView? = nil
  open var cameraPosition: RPCameraPosition = .back
  open weak var delegate: (any RPScreenRecorderDelegate)? = nil
  private static let _shared = RPScreenRecorder()
  public static func shared() -> RPScreenRecorder { _shared }
  open func startRecording(handler: (((any Error)?) -> Void)? = nil) { handler?(_unavailable()) }
  open func stopRecording(handler: ((RPPreviewViewController?, (any Error)?) -> Void)? = nil) { handler?(nil, _unavailable()) }
  open func stopRecording(withOutput: URL, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func startCapture(handler: ((CMSampleBuffer, RPSampleBufferType, (any Error)?) -> Void)? = nil, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func stopCapture(handler: (((any Error)?) -> Void)? = nil) { handler?(_unavailable()) }
  open func discardRecording(handler: @escaping () -> Void) { handler() }
  open func startRecording(withMicrophoneEnabled: Bool, handler: (((any Error)?) -> Void)? = nil) { handler?(_unavailable()) }
  open func startClipBuffering(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func stopClipBuffering(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func exportClip(to: URL, duration: TimeInterval, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func startRecording() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startRecording(handler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopRecording() async throws -> RPPreviewViewController { try await withCheckedThrowingContinuation { (done: CheckedContinuation<RPPreviewViewController, any Error>) in stopRecording(handler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  open func stopRecording(withOutput: URL) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in stopRecording(withOutput: withOutput, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func startCapture(handler: ((CMSampleBuffer, RPSampleBufferType, (any Error)?) -> Void)? = nil) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startCapture(handler: handler, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopCapture() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in stopCapture(handler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func discardRecording() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in discardRecording(handler: { done.resume(returning: ()) }) } }
  open func startRecording(withMicrophoneEnabled: Bool) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startRecording(withMicrophoneEnabled: withMicrophoneEnabled, handler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func startClipBuffering() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startClipBuffering(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopClipBuffering() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in stopClipBuffering(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func exportClip(to: URL, duration: TimeInterval) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in exportClip(to: to, duration: duration, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public enum RPCameraPosition: Int, Sendable {
  case back = 2
  case front = 1
}
public protocol RPScreenRecorderDelegate: NSObjectProtocol {
  func screenRecorder(_ a: RPScreenRecorder, didStopRecordingWith: RPPreviewViewController?, error: (any Error)?)
  func screenRecorderDidChangeAvailability(_ a: RPScreenRecorder)
  func screenRecorder(_ a: RPScreenRecorder, didStopRecordingWithError: any Error, previewViewController: RPPreviewViewController?)
}
extension RPScreenRecorderDelegate {
  public func screenRecorder(_ a: RPScreenRecorder, didStopRecordingWith: RPPreviewViewController?, error: (any Error)?) {  }
  public func screenRecorderDidChangeAvailability(_ a: RPScreenRecorder) {  }
  public func screenRecorder(_ a: RPScreenRecorder, didStopRecordingWithError: any Error, previewViewController: RPPreviewViewController?) {  }
}
public enum RPSampleBufferType: Int, Sendable {
  case audioApp = 2
  case audioMic = 3
  case video = 1
}
@preconcurrency @MainActor open class RPPreviewViewController: UIViewController, @unchecked Sendable {
  open var mode: RPPreviewViewControllerMode = .preview
  open var previewControllerDelegate: (any RPPreviewViewControllerDelegate)? = nil
}
public enum RPPreviewViewControllerMode: Int, Sendable {
  case preview
  case share
}
public protocol RPPreviewViewControllerDelegate: NSObjectProtocol {
  func previewControllerDidFinish(_ a: RPPreviewViewController)
  func previewController(_ a: RPPreviewViewController, didFinishWithActivityTypes: Set<String>)
}
extension RPPreviewViewControllerDelegate {
  public func previewControllerDidFinish(_ a: RPPreviewViewController) {  }
  public func previewController(_ a: RPPreviewViewController, didFinishWithActivityTypes: Set<String>) {  }
}
open class RPBroadcastController: NSObject, @unchecked Sendable {
  open var broadcastURL: URL = URL(fileURLWithPath: "/")
  open var serviceInfo: [String : any NSCoding & NSObjectProtocol]? = nil
  open var broadcastExtensionBundleID: String? = nil
  open var isBroadcasting: Bool = false
  open var isPaused: Bool = false
  open weak var delegate: (any RPBroadcastControllerDelegate)? = nil
  open func startBroadcast(handler: @escaping ((any Error)?) -> Void) { handler(_unavailable()) }
  open func pauseBroadcast() {  }
  open func resumeBroadcast() {  }
  open func finishBroadcast(handler: @escaping ((any Error)?) -> Void) { handler(_unavailable()) }
  open func startBroadcast() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startBroadcast(handler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func finishBroadcast() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in finishBroadcast(handler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
public protocol RPBroadcastControllerDelegate: NSObjectProtocol {
  func broadcastController(_ a: RPBroadcastController, didFinishWithError: (any Error)?)
  func broadcastController(_ a: RPBroadcastController, didUpdateServiceInfo: [String : any NSCoding & NSObjectProtocol])
  func broadcastController(_ a: RPBroadcastController, didUpdateBroadcast: URL)
}
extension RPBroadcastControllerDelegate {
  public func broadcastController(_ a: RPBroadcastController, didFinishWithError: (any Error)?) {  }
  public func broadcastController(_ a: RPBroadcastController, didUpdateServiceInfo: [String : any NSCoding & NSObjectProtocol]) {  }
  public func broadcastController(_ a: RPBroadcastController, didUpdateBroadcast: URL) {  }
}
open class RPBroadcastHandler: NSObject, @unchecked Sendable {
  open func updateServiceInfo(_ a: [String : any NSCoding & NSObjectProtocol]) {  }
  open func updateBroadcast(_ a: URL) {  }
}
open class RPBroadcastSampleHandler: RPBroadcastHandler, @unchecked Sendable {
  open func broadcastStarted(withSetupInfo: [String : NSObject]? = nil) {  }
  open func broadcastPaused() {  }
  open func broadcastResumed() {  }
  open func broadcastFinished() {  }
  open func broadcastAnnotated(withApplicationInfo: [AnyHashable : Any]) {  }
  open func processSampleBuffer(_ a: CMSampleBuffer, with: RPSampleBufferType) {  }
  open func finishBroadcastWithError(_ a: any Error) {  }
}
open class RPBroadcastMP4ClipHandler: RPBroadcastHandler, @unchecked Sendable {
  open func finishedProcessingMP4Clip(withUpdatedBroadcastConfiguration: RPBroadcastConfiguration? = nil, error: (any Error)? = nil) {  }
  open func processMP4Clip(with: URL? = nil, setupInfo: [String : NSObject]? = nil, finished: Bool) {  }
}
@preconcurrency @MainActor open class RPBroadcastActivityViewController: UIViewController, @unchecked Sendable {
  open weak var delegate: (any RPBroadcastActivityViewControllerDelegate)? = nil
  public static func load(handler: @escaping (RPBroadcastActivityViewController?, (any Error)?) -> Void) { handler(nil, _unavailable()) }
  public static func load(withPreferredExtension: String? = nil, handler: @escaping (RPBroadcastActivityViewController?, (any Error)?) -> Void) { handler(nil, _unavailable()) }
  public static func load() async throws -> RPBroadcastActivityViewController { try await withCheckedThrowingContinuation { (done: CheckedContinuation<RPBroadcastActivityViewController, any Error>) in load(handler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func load(withPreferredExtension: String? = nil) async throws -> RPBroadcastActivityViewController { try await withCheckedThrowingContinuation { (done: CheckedContinuation<RPBroadcastActivityViewController, any Error>) in load(withPreferredExtension: withPreferredExtension, handler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
public protocol RPBroadcastActivityViewControllerDelegate: NSObjectProtocol {
  func broadcastActivityViewController(_ a: RPBroadcastActivityViewController, didFinishWith: RPBroadcastController?, error: (any Error)?)
}
extension RPBroadcastActivityViewControllerDelegate {
  public func broadcastActivityViewController(_ a: RPBroadcastActivityViewController, didFinishWith: RPBroadcastController?, error: (any Error)?) {  }
}
@preconcurrency @MainActor open class RPSystemBroadcastPickerView: UIView, @unchecked Sendable {
  open var preferredExtension: String? = nil
  open var showsMicrophoneButton: Bool = false
}
open class RPBroadcastActivityController: NSObject, @unchecked Sendable {
  open weak var delegate: (any RPBroadcastActivityControllerDelegate)? = nil
}
public protocol RPBroadcastActivityControllerDelegate: NSObjectProtocol {
  func broadcastActivityController(_ a: RPBroadcastActivityController, didFinishWith: RPBroadcastController?, error: (any Error)?)
}
extension RPBroadcastActivityControllerDelegate {
  public func broadcastActivityController(_ a: RPBroadcastActivityController, didFinishWith: RPBroadcastController?, error: (any Error)?) {  }
}
open class RPBroadcastConfiguration: NSObject, @unchecked Sendable {
  open var clipDuration: TimeInterval = 0
  open var videoCompressionProperties: [String : any NSSecureCoding & NSObjectProtocol]? = nil
}
public enum RPRecordingErrorCode: Int, Sendable {
  case activePhoneCall = -5811
  case attemptToStartInRecordingState = -5830
  case attemptToStopNonRecording = -5829
  case broadcastInvalidSession = -5808
  case broadcastSetupFailed = -5819
  case carPlay = -5813
  case codeSuccessful = 0
  case contentResize = -5807
  case disabled = -5802
  case entitlements = -5810
  case failed = -5804
  case failedApplicationConnectionInterrupted = -5815
  case failedApplicationConnectionInvalid = -5814
  case failedAssetWriterExportCanceled = -5828
  case failedAssetWriterExportFailed = -5826
  case failedAssetWriterFailedToSave = -5823
  case failedAssetWriterInWrongState = -5825
  case failedIncorrectTimeStamps = -5821
  case failedMediaServicesFailure = -5817
  case failedNoAssetWriter = -5824
  case failedNoMatchingApplicationContext = -5816
  case failedToObtainURL = -5820
  case failedToProcessFirstSample = -5822
  case failedToRemoveFile = -5827
  case failedToStartCaptureStack = -5833
  case failedToStart = -5803
  case failedToSave = -5812
  case filePermissions = -5835
  case insufficientStorage = -5805
  case interrupted = -5806
  case invalidParameter = -5834
  case photoFailure = -5831
  case recordingInvalidSession = -5832
  case systemDormancy = -5809
  case unknown = -5800
  case userDeclined = -5801
  case videoMixingFailure = -5818
  case exportClipToURLInProgress = -5836
}
public let RPApplicationInfoBundleIdentifierKey: String = "RPApplicationInfoBundleIdentifier"
public let RPVideoSampleOrientationKey: String = "RPSampleBufferVideoOrientation"
public let RPRecordingErrorDomain: String = "com.apple.ReplayKit.RPRecordingErrorDomain"
public let SCStreamErrorDomain: String = "com.apple.ScreenCaptureKit.SCStreamErrorDomain"
