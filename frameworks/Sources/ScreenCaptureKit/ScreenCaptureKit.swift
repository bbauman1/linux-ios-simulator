// The names of Apple's ScreenCaptureKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
@_exported import CoreGraphics
import CoreMedia
import AVFoundation
import UniformTypeIdentifiers
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("ScreenCaptureKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class SCShareableContent: NSObject, @unchecked Sendable {
  open var windows: [SCWindow] = []
  open var displays: [SCDisplay] = []
  open var applications: [SCRunningApplication] = []
  public static func getWithCompletionHandler(_ a: @escaping (SCShareableContent?, (any Error)?) -> Void) { a(nil, _unavailable()) }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnly: Bool, completionHandler: @escaping (SCShareableContent?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnlyAbove: SCWindow, completionHandler: @escaping (SCShareableContent?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnlyBelow: SCWindow, completionHandler: @escaping (SCShareableContent?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func info(for a: SCContentFilter) -> SCShareableContentInfo { SCShareableContentInfo() }
  public static func getCurrentProcessShareableContent(completionHandler: @escaping (SCShareableContent?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public static func getWithCompletionHandler() async throws -> SCShareableContent { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCShareableContent, any Error>) in getWithCompletionHandler({ x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnly: Bool) async throws -> SCShareableContent { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCShareableContent, any Error>) in getExcludingDesktopWindows(a, onScreenWindowsOnly: onScreenWindowsOnly, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnlyAbove: SCWindow) async throws -> SCShareableContent { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCShareableContent, any Error>) in getExcludingDesktopWindows(a, onScreenWindowsOnlyAbove: onScreenWindowsOnlyAbove, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getExcludingDesktopWindows(_ a: Bool, onScreenWindowsOnlyBelow: SCWindow) async throws -> SCShareableContent { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCShareableContent, any Error>) in getExcludingDesktopWindows(a, onScreenWindowsOnlyBelow: onScreenWindowsOnlyBelow, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func getCurrentProcessShareableContent() async throws -> SCShareableContent { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCShareableContent, any Error>) in getCurrentProcessShareableContent(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class SCShareableContentInfo: NSObject, @unchecked Sendable {
  open var contentRect: CGRect = .zero
  open var pointPixelScale: Float = 0
  open var style: SCShareableContentStyle = .none
}
public enum SCShareableContentStyle: Int, Sendable {
  case application
  case display
  case none
  case window
}
open class SCDisplay: NSObject, @unchecked Sendable {
  open var frame: CGRect = .zero
  open var width: Int = 0
  open var height: Int = 0
}
open class SCRunningApplication: NSObject, @unchecked Sendable {
  private var _processID: pid_t?; open var processID: pid_t { get { _processID ?? _missing() } set { _processID = newValue } }
  open var bundleIdentifier: String = ""
  open var applicationName: String = ""
}
open class SCWindow: NSObject, @unchecked Sendable {
  open var title: String? = nil
  open var owningApplication: SCRunningApplication? = nil
  open var windowLayer: Int = 0
  open var frame: CGRect = .zero
  open var isOnScreen: Bool = false
  open var isActive: Bool = false
}
open class SCStream: NSObject, @unchecked Sendable {
  open var isCapturing: Bool = false
  public convenience init(filter: SCContentFilter, configuration: SCStreamConfiguration, delegate: (any SCStreamDelegate)? = nil) { self.init() }
  open func updateConfiguration(_ a: SCStreamConfiguration, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func updateContentFilter(_ a: SCContentFilter, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func addStreamOutput(_ a: any SCStreamOutput, type: SCStreamOutputType, sampleHandlerQueue: DispatchQueue? = nil) throws { throw _unavailable() }
  open func removeStreamOutput(_ a: any SCStreamOutput, type: SCStreamOutputType) throws { throw _unavailable() }
  open func addRecordingOutput(_ a: SCRecordingOutput) throws { throw _unavailable() }
  open func removeRecordingOutput(_ a: SCRecordingOutput) throws { throw _unavailable() }
  open func startCapture(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func stopCapture(completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func addClipBufferingOutput(_ a: SCClipBufferingOutput) throws { throw _unavailable() }
  open func addVideoEffectOutput(_ a: SCVideoEffectOutput) throws { throw _unavailable() }
  open func removeClipBufferingOutput(_ a: SCClipBufferingOutput) throws { throw _unavailable() }
  open func removeVideoEffectOutput(_ a: SCVideoEffectOutput) throws { throw _unavailable() }
  open func updateConfiguration(_ a: SCStreamConfiguration) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateConfiguration(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func updateContentFilter(_ a: SCContentFilter) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in updateContentFilter(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func startCapture() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in startCapture(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func stopCapture() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in stopCapture(completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class SCRecordingOutput: NSObject, @unchecked Sendable {
  open var recordedDuration: CMTime = .invalid
  open var recordedFileSize: Int = 0
  public convenience init(configuration: SCRecordingOutputConfiguration, delegate: any SCRecordingOutputDelegate) { self.init() }
}
open class SCRecordingOutputConfiguration: NSObject, @unchecked Sendable {
  open var availableOutputFileTypes: [AVFileType] = []
  open var availableVideoCodecTypes: [AVVideoCodecType] = []
  open var mixesAudioWithMicrophone: Bool = false
  private var _outputFileType: AVFileType?; open var outputFileType: AVFileType { get { _outputFileType ?? _missing() } set { _outputFileType = newValue } }
  open var outputURL: URL = URL(fileURLWithPath: "/")
  private var _videoCodecType: AVVideoCodecType?; open var videoCodecType: AVVideoCodecType { get { _videoCodecType ?? _missing() } set { _videoCodecType = newValue } }
}
public protocol SCRecordingOutputDelegate: NSObjectProtocol {
  func recordingOutput(_ a: SCRecordingOutput, didFailWithError: any Error)
  func recordingOutputDidFinishRecording(_ a: SCRecordingOutput)
  func recordingOutputDidStartRecording(_ a: SCRecordingOutput)
}
extension SCRecordingOutputDelegate {
  public func recordingOutput(_ a: SCRecordingOutput, didFailWithError: any Error) {  }
  public func recordingOutputDidFinishRecording(_ a: SCRecordingOutput) {  }
  public func recordingOutputDidStartRecording(_ a: SCRecordingOutput) {  }
}
open class SCStreamConfiguration: NSObject, @unchecked Sendable {
  open var width: Int = 0
  open var height: Int = 0
  open var scalesToFit: Bool = false
  open var sourceRect: CGRect = .zero
  open var destinationRect: CGRect = .zero
  open var preservesAspectRatio: Bool = false
  private var _pixelFormat: OSType?; open var pixelFormat: OSType { get { _pixelFormat ?? _missing() } set { _pixelFormat = newValue } }
  private var _colorMatrix: CFString?; open var colorMatrix: CFString { get { if let it = _colorMatrix { return it }; let it: CFString = "colorMatrix" as NSString; _colorMatrix = it; return it } set { _colorMatrix = newValue } }
  private var _colorSpaceName: CFString?; open var colorSpaceName: CFString { get { if let it = _colorSpaceName { return it }; let it: CFString = "colorSpaceName" as NSString; _colorSpaceName = it; return it } set { _colorSpaceName = newValue } }
  private var _backgroundColor: CGColor?; open var backgroundColor: CGColor { get { if let it = _backgroundColor { return it }; let it: CGColor = CGColor(red: 0, green: 0, blue: 0, alpha: 1); _backgroundColor = it; return it } set { _backgroundColor = newValue } }
  open var showsCursor: Bool = false
  open var shouldBeOpaque: Bool = false
  open var capturesShadowsOnly: Bool = false
  open var ignoreShadowsDisplay: Bool = false
  open var ignoreShadowsSingleWindow: Bool = false
  open var ignoreGlobalClipDisplay: Bool = false
  open var ignoreGlobalClipSingleWindow: Bool = false
  open var queueDepth: Int = 0
  open var minimumFrameInterval: CMTime = .invalid
  open var captureResolution: SCCaptureResolutionType = .automatic
  open var capturesAudio: Bool = false
  open var sampleRate: Int = 0
  open var channelCount: Int = 0
  open var excludesCurrentProcessAudio: Bool = false
  open var streamName: String? = nil
  open var presenterOverlayPrivacyAlertSetting: SCPresenterOverlayAlertSetting = .always
  open var captureDynamicRange: SCCaptureDynamicRange = .SDR
  open var captureMicrophone: Bool = false
  open var includeChildWindows: Bool = false
  open var microphoneCaptureDeviceID: String? = nil
  open var showMouseClicks: Bool = false
  public convenience init(preset: SCStreamConfiguration.Preset) { self.init() }
}
public enum SCCaptureResolutionType: Int, Sendable {
  case automatic
  case best
  case nominal
}
public enum SCPresenterOverlayAlertSetting: Int, Sendable {
  case always
  case never
  case system
}
public enum SCCaptureDynamicRange: Int, Sendable {
  case SDR
  case hdrCanonicalDisplay
  case hdrLocalDisplay
}
extension SCStreamConfiguration { public enum Preset: Int, Sendable {
  case captureHDRRecordingPreservedSDRHDR10
  case captureHDRScreenshotCanonicalDisplay
  case captureHDRScreenshotLocalDisplay
  case captureHDRStreamCanonicalDisplay
  case captureHDRStreamLocalDisplay
} }
open class SCContentFilter: NSObject, @unchecked Sendable {
  open var contentRect: CGRect = .zero
  open var pointPixelScale: Float = 0
  open var streamType: SCStreamType = .display
  open var style: SCShareableContentStyle = .none
  open var includeMenuBar: Bool = false
  open var includedApplications: [SCRunningApplication] = []
  open var includedDisplays: [SCDisplay] = []
  open var includedWindows: [SCWindow] = []
  open var isCameraEnabled: Bool = false
  open var isMicrophoneEnabled: Bool = false
  public convenience init(desktopIndependentWindow: SCWindow) { self.init() }
  public convenience init(display: SCDisplay, including: [SCWindow]) { self.init() }
  public convenience init(display: SCDisplay, excludingWindows: [SCWindow]) { self.init() }
  public convenience init(display: SCDisplay, including: [SCRunningApplication], exceptingWindows: [SCWindow]) { self.init() }
  public convenience init(display: SCDisplay, excludingApplications: [SCRunningApplication], exceptingWindows: [SCWindow]) { self.init() }
  public convenience init(display: SCDisplay, includingApplications: [SCRunningApplication], exceptingWindows: [SCWindow]) { self.init() }
  public convenience init(display: SCDisplay, includingWindows: [SCWindow]) { self.init() }
}
public enum SCStreamType: Int, Sendable {
  case display
  case window
}
public protocol SCStreamDelegate: NSObjectProtocol {
  func outputVideoEffectDidStart(for a: SCStream)
  func outputVideoEffectDidStop(for a: SCStream)
  func stream(_ a: SCStream, didStopWithError: any Error)
  func outputVideoEffectDidFail(for a: SCStream, withError: any Error)
  func streamDidBecomeActive(_ a: SCStream)
  func streamDidBecomeInactive(_ a: SCStream)
}
extension SCStreamDelegate {
  public func outputVideoEffectDidStart(for a: SCStream) {  }
  public func outputVideoEffectDidStop(for a: SCStream) {  }
  public func stream(_ a: SCStream, didStopWithError: any Error) {  }
  public func outputVideoEffectDidFail(for a: SCStream, withError: any Error) {  }
  public func streamDidBecomeActive(_ a: SCStream) {  }
  public func streamDidBecomeInactive(_ a: SCStream) {  }
}
open class SCScreenshotManager: NSObject, @unchecked Sendable {
  public static func captureImage(contentFilter: SCContentFilter, configuration: SCStreamConfiguration, completionHandler: ((CGImage?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func captureSampleBuffer(contentFilter: SCContentFilter, configuration: SCStreamConfiguration, completionHandler: ((CMSampleBuffer?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func captureImage(in a: CGRect, completionHandler: ((CGImage?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func captureScreenshot(contentFilter: SCContentFilter, configuration: SCScreenshotConfiguration, completionHandler: ((SCScreenshotOutput?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func captureScreenshot(rect: CGRect, configuration: SCScreenshotConfiguration, completionHandler: ((SCScreenshotOutput?, (any Error)?) -> Void)? = nil) { completionHandler?(nil, _unavailable()) }
  public static func captureImage(contentFilter: SCContentFilter, configuration: SCStreamConfiguration) async throws -> CGImage { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CGImage, any Error>) in captureImage(contentFilter: contentFilter, configuration: configuration, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func captureSampleBuffer(contentFilter: SCContentFilter, configuration: SCStreamConfiguration) async throws -> CMSampleBuffer { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMSampleBuffer, any Error>) in captureSampleBuffer(contentFilter: contentFilter, configuration: configuration, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func captureImage(in a: CGRect) async throws -> CGImage { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CGImage, any Error>) in captureImage(in: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func captureScreenshot(contentFilter: SCContentFilter, configuration: SCScreenshotConfiguration) async throws -> SCScreenshotOutput { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCScreenshotOutput, any Error>) in captureScreenshot(contentFilter: contentFilter, configuration: configuration, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
  public static func captureScreenshot(rect: CGRect, configuration: SCScreenshotConfiguration) async throws -> SCScreenshotOutput { try await withCheckedThrowingContinuation { (done: CheckedContinuation<SCScreenshotOutput, any Error>) in captureScreenshot(rect: rect, configuration: configuration, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { done.resume(returning: x!) } }) } }
}
open class SCScreenshotConfiguration: NSObject, @unchecked Sendable {
  open var destinationRect: CGRect = .zero
  open var displayIntent: SCScreenshotConfiguration.DisplayIntent = .canonical
  open var dynamicRange: SCScreenshotConfiguration.DynamicRange = .bothSDRAndHDR
  open var fileURL: URL? = nil
  open var height: Int = 0
  open var ignoreClipping: Bool = false
  open var ignoreShadows: Bool = false
  open var includeChildWindows: Bool = false
  open var showsCursor: Bool = false
  open var sourceRect: CGRect = .zero
  open var width: Int = 0
  public static var supportedContentTypes: [UTType] { [] }
}
extension SCScreenshotConfiguration { public enum DisplayIntent: Int, Sendable {
  case canonical
  case local
} }
extension SCScreenshotConfiguration { public enum DynamicRange: Int, Sendable {
  case bothSDRAndHDR
  case hdr
  case sdr
} }
open class SCScreenshotOutput: NSObject, @unchecked Sendable {
  open var fileURL: NSURL? = nil
  open var hdrImage: CGImage? = nil
  open var sdrImage: CGImage? = nil
}
open class SCVideoEffectOutput: NSObject, @unchecked Sendable {
  private var _cameraDevice: AVCaptureDevice?; open var cameraDevice: AVCaptureDevice { get { _cameraDevice ?? _missing() } set { _cameraDevice = newValue } }
  public convenience init(cameraDevice: AVCaptureDevice) { self.init(); self.cameraDevice = cameraDevice }
}
public protocol SCStreamOutput {
  func stream(_ a: SCStream, didOutputSampleBuffer: CMSampleBuffer, of: SCStreamOutputType)
}
extension SCStreamOutput {
  public func stream(_ a: SCStream, didOutputSampleBuffer: CMSampleBuffer, of: SCStreamOutputType) {  }
}
public enum SCStreamOutputType: Int, Sendable {
  case screen
  case audio
  case microphone
}
public struct SCStreamFrameInfo: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let status = SCStreamFrameInfo(rawValue: "status")
  public static let displayTime = SCStreamFrameInfo(rawValue: "displayTime")
  public static let scaleFactor = SCStreamFrameInfo(rawValue: "scaleFactor")
  public static let contentScale = SCStreamFrameInfo(rawValue: "contentScale")
  public static let contentRect = SCStreamFrameInfo(rawValue: "contentRect")
  public static let boundingRect = SCStreamFrameInfo(rawValue: "boundingRect")
  public static let screenRect = SCStreamFrameInfo(rawValue: "screenRect")
  public static let dirtyRects = SCStreamFrameInfo(rawValue: "dirtyRects")
  public static let presenterOverlayContentRect = SCStreamFrameInfo(rawValue: "presenterOverlayContentRect")
  public static let videoOrientation = SCStreamFrameInfo(rawValue: "videoOrientation")
}
public enum SCFrameStatus: Int, Sendable {
  case complete
  case idle
  case blank
  case started
  case suspended
  case stopped
}
open class SCClipBufferingOutput: NSObject, @unchecked Sendable {
  public convenience init(delegate: (any SCClipBufferingOutputDelegate)? = nil) { self.init() }
  open func exportClip(to: URL, duration: TimeInterval, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  open func exportClip(to: URL, duration: TimeInterval) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in exportClip(to: to, duration: duration, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
open class SCContentSharingPicker: NSObject, @unchecked Sendable {
  public static let shared: SCContentSharingPicker = SCContentSharingPicker()
  open var isActive: Bool = false
  open var configuration: SCContentSharingPickerConfiguration? = nil
  private var _defaultConfiguration: SCContentSharingPickerConfiguration?; open var defaultConfiguration: SCContentSharingPickerConfiguration { get { if let it = _defaultConfiguration { return it }; let it: SCContentSharingPickerConfiguration = SCContentSharingPickerConfiguration(); _defaultConfiguration = it; return it } set { _defaultConfiguration = newValue } }
  open var maximumStreamCount: Int? = nil
  open var isAvailable: Bool = false
  open func setConfiguration(_ a: SCContentSharingPickerConfiguration?, for b: SCStream) {  }
  open func add(_ a: any SCContentSharingPickerObserver) {  }
  open func remove(_ a: any SCContentSharingPickerObserver) {  }
  open func present() {  }
  open func present(for a: SCStream) {  }
  open func present(using: SCShareableContentStyle) {  }
  open func present(for a: SCStream, using: SCShareableContentStyle) {  }
  open func presentForCurrentApplication() {  }
}
public struct SCContentSharingPickerConfiguration: @unchecked Sendable {
  public var allowedPickerModes: SCContentSharingPickerMode = []
  public var allowsChangingSelectedContent: Bool = false
  public var excludedBundleIDs: Array<String> = []
  public var excludedWindowIDs: Array<Int> = []
  public var showsCameraControl: Bool = false
  public var showsMicrophoneControl: Bool = false
  public init() {  }
}
public struct SCContentSharingPickerMode: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let multipleApplications = SCContentSharingPickerMode(rawValue: 1 << 0)
  public static let multipleWindows = SCContentSharingPickerMode(rawValue: 1 << 1)
  public static let singleApplication = SCContentSharingPickerMode(rawValue: 1 << 2)
  public static let singleDisplay = SCContentSharingPickerMode(rawValue: 1 << 3)
  public static let singleWindow = SCContentSharingPickerMode(rawValue: 1 << 4)
}
public protocol SCContentSharingPickerObserver {
  func contentSharingPicker(_ a: SCContentSharingPicker, didCancelFor: SCStream?)
  func contentSharingPicker(_ a: SCContentSharingPicker, didUpdateWith: SCContentFilter, for c: SCStream?)
  func contentSharingPickerStartDidFailWithError(_ a: any Error)
}
extension SCContentSharingPickerObserver {
  public func contentSharingPicker(_ a: SCContentSharingPicker, didCancelFor: SCStream?) {  }
  public func contentSharingPicker(_ a: SCContentSharingPicker, didUpdateWith: SCContentFilter, for c: SCStream?) {  }
  public func contentSharingPickerStartDidFailWithError(_ a: any Error) {  }
}
public struct SCStreamError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "SCStreamErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var userStopped: SCStreamError.Code { .userStopped }
  public static var userDeclined: SCStreamError.Code { .userDeclined }
  public static var missingEntitlements: SCStreamError.Code { .missingEntitlements }
  public static var attemptToStartStreamState: SCStreamError.Code { .attemptToStartStreamState }
  public static var attemptToStopStreamState: SCStreamError.Code { .attemptToStopStreamState }
  public static var attemptToUpdateFilterState: SCStreamError.Code { .attemptToUpdateFilterState }
  public static var attemptToConfigState: SCStreamError.Code { .attemptToConfigState }
  public static var failedToStart: SCStreamError.Code { .failedToStart }
  public static var failedToStartAudioCapture: SCStreamError.Code { .failedToStartAudioCapture }
  public static var failedToStopAudioCapture: SCStreamError.Code { .failedToStopAudioCapture }
  public static var failedToStartMicrophoneCapture: SCStreamError.Code { .failedToStartMicrophoneCapture }
  public static var systemStoppedStream: SCStreamError.Code { .systemStoppedStream }
  public static var internalError: SCStreamError.Code { .internalError }
  public static var removingStream: SCStreamError.Code { .removingStream }
  public static var noCaptureSource: SCStreamError.Code { .noCaptureSource }
  public static var noDisplayList: SCStreamError.Code { .noDisplayList }
  public static var noWindowList: SCStreamError.Code { .noWindowList }
  public static var failedApplicationConnectionInvalid: SCStreamError.Code { .failedApplicationConnectionInvalid }
  public static var failedApplicationConnectionInterrupted: SCStreamError.Code { .failedApplicationConnectionInterrupted }
  public static var failedNoMatchingApplicationContext: SCStreamError.Code { .failedNoMatchingApplicationContext }
  public static var invalidParameter: SCStreamError.Code { .invalidParameter }
  public static var insufficientStorage: SCStreamError.Code { .insufficientStorage }
  public static var missingBackgroundMode: SCStreamError.Code { .missingBackgroundMode }
  public static var notSupported: SCStreamError.Code { .notSupported }
}
extension SCStreamError { public enum Code: Int, Sendable {
  /// `catch SCStreamError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? SCStreamError)?.code == code }
  case userStopped
  case userDeclined
  case missingEntitlements
  case attemptToStartStreamState
  case attemptToStopStreamState
  case attemptToUpdateFilterState
  case attemptToConfigState
  case failedToStart
  case removingStream
  case failedToStartAudioCapture
  case failedToStopAudioCapture
  case failedToStartMicrophoneCapture
  case systemStoppedStream
  case internalError
  case noCaptureSource
  case noDisplayList
  case noWindowList
  case failedApplicationConnectionInvalid
  case failedApplicationConnectionInterrupted
  case failedNoMatchingApplicationContext
  case invalidParameter
  case insufficientStorage
  case missingBackgroundMode
  case notSupported
} }
open class SCRecordingEditor: NSObject, @unchecked Sendable {
  open weak var delegate: (any SCRecordingEditorDelegate)? = nil
  public convenience init(URL: URL) { self.init() }
  public convenience init(url: URL) { self.init() }
  open func present(from: UIWindowScene, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func present(from: UIWindowScene, mode: SCRecordingEditor.Mode, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  open func present(from: UIWindowScene) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in present(from: from, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  open func present(from: UIWindowScene, mode: SCRecordingEditor.Mode) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in present(from: from, mode: mode, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension SCRecordingEditor { public enum Mode: Int, Sendable {
  case preview
  case share
} }
public protocol SCClipBufferingOutputDelegate: NSObjectProtocol {
  func clipBufferingOutput(_ a: SCClipBufferingOutput, didFailWithError: any Error)
  func clipBufferingOutputDidStartBuffering(_ a: SCClipBufferingOutput)
  func clipBufferingOutputDidStopBuffering(_ a: SCClipBufferingOutput)
}
extension SCClipBufferingOutputDelegate {
  public func clipBufferingOutput(_ a: SCClipBufferingOutput, didFailWithError: any Error) {  }
  public func clipBufferingOutputDidStartBuffering(_ a: SCClipBufferingOutput) {  }
  public func clipBufferingOutputDidStopBuffering(_ a: SCClipBufferingOutput) {  }
}
public protocol SCRecordingEditorDelegate: NSObjectProtocol {
  func recordingEditor(_ a: SCRecordingEditor, didFailWithError: any Error)
  func recordingEditorDidDismiss(_ a: SCRecordingEditor)
}
extension SCRecordingEditorDelegate {
  public func recordingEditor(_ a: SCRecordingEditor, didFailWithError: any Error) {  }
  public func recordingEditorDidDismiss(_ a: SCRecordingEditor) {  }
}
public let SCStreamErrorDomain: String = "SCStreamErrorDomain"
