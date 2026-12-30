@_exported import AudioToolbox
import CoreMedia
import Foundation
import FoundationAdditions

// As in Apple's simulator, there is no camera: apps find no device, and their sessions run empty. Asking to use the camera asks the user, or SIM_CAMERA
// ("allow" or "deny") answers. SIM_MICROPHONE does the same for the microphone, or names a sound file to hear there instead of silence.

public enum AVAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
open class AVFrameRateRange: NSObject, @unchecked Sendable {
  public let minFrameRate: Float64, maxFrameRate: Float64
  init(_ a: Float64, _ b: Float64) { minFrameRate = a; maxFrameRate = b }
}
open class AVCaptureDevice: _AVObject, @unchecked Sendable {
  public struct DeviceType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let continuityCamera = Self(rawValue: "AVCaptureDeviceTypeContinuityCamera")
    public static let builtInWideAngleCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInWideAngleCamera"), builtInUltraWideCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInUltraWideCamera"), builtInTelephotoCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTelephotoCamera"), builtInDualCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInDualCamera"), builtInDualWideCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInDualWideCamera"), builtInTripleCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTripleCamera"), builtInTrueDepthCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTrueDepthCamera"), builtInLiDARDepthCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInLiDARDepthCamera"), microphone = Self(rawValue: "AVCaptureDeviceTypeMicrophone"), builtInMicrophone = Self(rawValue: "AVCaptureDeviceTypeBuiltInMicrophone"), external = Self(rawValue: "AVCaptureDeviceTypeExternal") }
  /// The camera that the person chose in the app, which iOS remembers.
  nonisolated(unsafe) public static var userPreferredCamera: AVCaptureDevice?
  public class var systemPreferredCamera: AVCaptureDevice? { userPreferredCamera ?? `default`(for: .video) }
  public enum Position: Int, Sendable { case unspecified, back, front }
  public enum FlashMode: Int, Sendable { case off, on, auto }
  public enum TorchMode: Int, Sendable { case off, on, auto }
  public enum FocusMode: Int, Sendable { case locked, autoFocus, continuousAutoFocus }
  public enum ExposureMode: Int, Sendable { case locked, autoExpose, continuousAutoExposure, custom }
  public enum WhiteBalanceMode: Int, Sendable { case locked, autoWhiteBalance, continuousAutoWhiteBalance }
  public final class DiscoverySession: NSObject, @unchecked Sendable {
    public let devices: [AVCaptureDevice] = []
    public init(deviceTypes: [DeviceType], mediaType: AVMediaType?, position: Position) {}
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var answers: [AVMediaType: AVAuthorizationStatus] = [:]
  override init() { super.init() }
  open class func authorizationStatus(for t: AVMediaType) -> AVAuthorizationStatus { lock.lock(); defer { lock.unlock() }; return answers[t] ?? kept(t) ?? .notDetermined }
  /// What answers for a device, and where the user's answer is kept
  private class func names(_ t: AVMediaType) -> (setting: String, key: String, thing: String, purpose: String)? {
    switch t {
    case .video: ("SIM_CAMERA", "simulator.AVCameraAccess", "camera", "NSCameraUsageDescription")
    case .audio: ("SIM_MICROPHONE", "simulator.AVMicrophoneAccess", "microphone", "NSMicrophoneUsageDescription")
    default: nil
    }
  }
  private class func fixed(_ setting: String) -> String? { ProcessInfo.processInfo.environment[setting].flatMap { $0.isEmpty ? nil : $0 } }
  private class func kept(_ t: AVMediaType) -> AVAuthorizationStatus? {
    guard let names = names(t), fixed(names.setting) == nil else { return nil }
    return (UserDefaults.standard.object(forKey: names.key) as? Int).flatMap(AVAuthorizationStatus.init)
  }
  /// Whoever starts to listen asks too, if the app hasn't. Until the answer there is silence.
  class func listens() { if authorizationStatus(for: .audio) == .notDetermined { requestAccess(for: .audio) { _ in } } }
  open class func requestAccess(for t: AVMediaType, completionHandler h: @escaping @Sendable (Bool) -> Void) {
    if let names = names(t), authorizationStatus(for: t) == .notDetermined {
      let finish: @Sendable (Bool, Bool) -> Void = { yes, keep in
        let new: AVAuthorizationStatus = yes ? .authorized : .denied; if keep { UserDefaults.standard.set(new.rawValue, forKey: names.key) }
        lock.lock(); answers[t] = new; lock.unlock(); DispatchQueue.global().async { h(yes) }
      }
      if let fixed = fixed(names.setting) { return finish(fixed != "deny", false) }
      return simulatorAsk(forAccessTo: names.thing, purposes: [names.purpose], title: "“\(simulatorAppName)” Would Like to Access the \(names.thing.capitalized)") { finish($0, true) }
    }
    let ok = authorizationStatus(for: t) == .authorized; DispatchQueue.global().async { h(ok) }
  }
  open class func requestAccess(for t: AVMediaType) async -> Bool { await withCheckedContinuation { c in requestAccess(for: t) { c.resume(returning: $0) } } }
  open class func `default`(for t: AVMediaType) -> AVCaptureDevice? { nil }
  open class func `default`(_ d: DeviceType, for t: AVMediaType?, position: Position) -> AVCaptureDevice? { nil }
  open class func devices(for t: AVMediaType) -> [AVCaptureDevice] { [] }
  open var uniqueID: String { "" }
  open var localizedName: String { "" }
  open var position: Position { .unspecified }
  open var deviceType: DeviceType { .builtInWideAngleCamera }
  open var hasTorch: Bool { false }
  open var hasFlash: Bool { false }
  open var isTorchAvailable: Bool { false }
  open var torchMode = TorchMode.off, focusMode = FocusMode.locked, exposureMode = ExposureMode.locked, whiteBalanceMode = WhiteBalanceMode.locked, focusPointOfInterest = CGPoint.zero, exposurePointOfInterest = CGPoint.zero, videoZoomFactor: CGFloat = 1, isSubjectAreaChangeMonitoringEnabled = false
  open var isFocusPointOfInterestSupported: Bool { false }
  open var isExposurePointOfInterestSupported: Bool { false }
  open var minExposureTargetBias: Float { 0 }
  open var maxExposureTargetBias: Float { 0 }
  open var exposureTargetBias: Float { 0 }
  open var exposureTargetOffset: Float { 0 }
  open var minAvailableVideoZoomFactor: CGFloat { 1 }
  /// In millimeters; -1 when unknown
  open var minimumFocusDistance: Int { -1 }
  open class Format: NSObject, @unchecked Sendable {
    open var formatDescription: CMFormatDescription { CMFormatDescription(_mediaType: .video, subType: .h264, dimensions: CMVideoDimensions(width: 1920, height: 1080)) }
    open var videoFieldOfView: Float { 0 }
    open var videoMaxZoomFactor: CGFloat { 1 }
    open var videoSupportedFrameRateRanges: [AVFrameRateRange] { [] }
    open var minISO: Float { 0 }
    open var maxISO: Float { 0 }
  }
  open var formats: [Format] { [] }
  open var activeFormat = Format(), activeVideoMinFrameDuration = CMTime.invalid, activeVideoMaxFrameDuration = CMTime.invalid
  open var maxAvailableVideoZoomFactor: CGFloat { 1 }
  open func isTorchModeSupported(_ m: TorchMode) -> Bool { false }
  open func isFocusModeSupported(_ m: FocusMode) -> Bool { false }
  open func isExposureModeSupported(_ m: ExposureMode) -> Bool { false }
  open func hasMediaType(_ t: AVMediaType) -> Bool { false }
  open func lockForConfiguration() throws { throw AVError(.applicationIsNotAuthorizedToUseDevice) }
  open func unlockForConfiguration() {}
}
open class AVCaptureInput: NSObject, @unchecked Sendable {}
open class AVCaptureDeviceInput: AVCaptureInput, @unchecked Sendable { public let device: AVCaptureDevice; public init(device: AVCaptureDevice) throws { self.device = device } }
open class AVCaptureOutput: NSObject, @unchecked Sendable { open func connection(with t: AVMediaType) -> AVCaptureConnection? { nil }; open var connections: [AVCaptureConnection] { [] } }
public enum AVCaptureVideoOrientation: Int, Sendable { case portrait = 1, portraitUpsideDown, landscapeRight, landscapeLeft }
open class AVCaptureConnection: NSObject, @unchecked Sendable {
  open var isEnabled = true, videoOrientation = AVCaptureVideoOrientation.portrait, isVideoMirrored = false, automaticallyAdjustsVideoMirroring = true, videoRotationAngle: CGFloat = 0
  open var isVideoOrientationSupported: Bool { false }
  open var isVideoMirroringSupported: Bool { false }
  open func isVideoRotationAngleSupported(_ a: CGFloat) -> Bool { false }
}
open class AVCaptureSession: _AVObject, @unchecked Sendable {
  public struct Preset: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let photo = Self(rawValue: "AVCaptureSessionPresetPhoto"), high = Self(rawValue: "AVCaptureSessionPresetHigh"), medium = Self(rawValue: "AVCaptureSessionPresetMedium"), low = Self(rawValue: "AVCaptureSessionPresetLow"), vga640x480 = Self(rawValue: "AVCaptureSessionPreset640x480"), hd1280x720 = Self(rawValue: "AVCaptureSessionPreset1280x720"), hd1920x1080 = Self(rawValue: "AVCaptureSessionPreset1920x1080"), hd4K3840x2160 = Self(rawValue: "AVCaptureSessionPreset3840x2160"), inputPriority = Self(rawValue: "AVCaptureSessionPresetInputPriority") }
  public static let runtimeErrorNotification = Notification.Name("AVCaptureSessionRuntimeErrorNotification"), didStartRunningNotification = Notification.Name("AVCaptureSessionDidStartRunningNotification"), didStopRunningNotification = Notification.Name("AVCaptureSessionDidStopRunningNotification"), wasInterruptedNotification = Notification.Name("AVCaptureSessionWasInterruptedNotification"), interruptionEndedNotification = Notification.Name("AVCaptureSessionInterruptionEndedNotification")
  open var sessionPreset = Preset.high, automaticallyConfiguresApplicationAudioSession = true
  open private(set) var inputs: [AVCaptureInput] = [], outputs: [AVCaptureOutput] = []
  open private(set) var isRunning = false { didSet { changed() } }
  public override init() { super.init() }
  open func canSetSessionPreset(_ p: Preset) -> Bool { true }
  open func canAddInput(_ i: AVCaptureInput) -> Bool { !inputs.contains { $0 === i } }
  open func canAddOutput(_ o: AVCaptureOutput) -> Bool { !outputs.contains { $0 === o } }
  open func addInput(_ i: AVCaptureInput) { inputs.append(i) }
  open func addOutput(_ o: AVCaptureOutput) { outputs.append(o) }
  open func removeInput(_ i: AVCaptureInput) { inputs.removeAll { $0 === i } }
  open func removeOutput(_ o: AVCaptureOutput) { outputs.removeAll { $0 === o } }
  open func beginConfiguration() {}
  open func commitConfiguration() {}
  open func startRunning() { isRunning = true; NotificationCenter.default.post(name: Self.didStartRunningNotification, object: self) }
  open func stopRunning() { isRunning = false; NotificationCenter.default.post(name: Self.didStopRunningNotification, object: self) }
}
open class AVCaptureVideoPreviewLayer: CALayer, @unchecked Sendable {
  open var session: AVCaptureSession?
  open var videoGravity = AVLayerVideoGravity.resizeAspect
  open var connection: AVCaptureConnection? { nil }
  public convenience init(session: AVCaptureSession) { self.init(); self.session = session }
  open func captureDevicePointConverted(fromLayerPoint p: CGPoint) -> CGPoint { bounds.isEmpty ? .zero : CGPoint(x: p.x / bounds.width, y: p.y / bounds.height) }
  open func layerPointConverted(fromCaptureDevicePoint p: CGPoint) -> CGPoint { CGPoint(x: p.x * bounds.width, y: p.y * bounds.height) }
  open func metadataOutputRectConverted(fromLayerRect r: CGRect) -> CGRect { bounds.isEmpty ? .zero : CGRect(x: r.minX / bounds.width, y: r.minY / bounds.height, width: r.width / bounds.width, height: r.height / bounds.height) }
  open func transformedMetadataObject(for o: AVMetadataObject) -> AVMetadataObject? { o }
}
open class AVMetadataObject: NSObject, @unchecked Sendable {
  public struct ObjectType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let qr = Self(rawValue: "org.iso.QRCode"), ean13 = Self(rawValue: "org.gs1.EAN-13"), ean8 = Self(rawValue: "org.gs1.EAN-8"), upce = Self(rawValue: "org.gs1.UPC-E"), code39 = Self(rawValue: "org.iso.Code39"), code39Mod43 = Self(rawValue: "org.iso.Code39Mod43"), code93 = Self(rawValue: "com.intermec.Code93"), code128 = Self(rawValue: "org.iso.Code128"), pdf417 = Self(rawValue: "org.iso.PDF417"), aztec = Self(rawValue: "org.iso.Aztec"), dataMatrix = Self(rawValue: "org.iso.DataMatrix"), itf14 = Self(rawValue: "org.gs1.ITF14"), interleaved2of5 = Self(rawValue: "org.ansi.Interleaved2of5"), face = Self(rawValue: "face") }
  public let type: ObjectType, bounds: CGRect, time = CMTime.invalid, duration = CMTime.invalid
  init(type: ObjectType, bounds: CGRect) { self.type = type; self.bounds = bounds }
}
open class AVMetadataMachineReadableCodeObject: AVMetadataObject, @unchecked Sendable { open var stringValue: String? { nil }; open var corners: [CGPoint] { [] } }
public protocol AVCaptureMetadataOutputObjectsDelegate: NSObjectProtocol { func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) }
extension AVCaptureMetadataOutputObjectsDelegate { public func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {} }
open class AVCaptureMetadataOutput: AVCaptureOutput, @unchecked Sendable {
  open private(set) weak var metadataObjectsDelegate: (any AVCaptureMetadataOutputObjectsDelegate)?
  open private(set) var metadataObjectsCallbackQueue: DispatchQueue?
  open var metadataObjectTypes: [AVMetadataObject.ObjectType]! = [], rectOfInterest = CGRect(x: 0, y: 0, width: 1, height: 1)
  open var availableMetadataObjectTypes: [AVMetadataObject.ObjectType] { [] }
  open func setMetadataObjectsDelegate(_ d: (any AVCaptureMetadataOutputObjectsDelegate)?, queue: DispatchQueue?) { metadataObjectsDelegate = d; metadataObjectsCallbackQueue = queue }
}
public protocol AVCaptureVideoDataOutputSampleBufferDelegate: NSObjectProtocol {
  func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection)
  func captureOutput(_ output: AVCaptureOutput, didDrop sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection)
}
extension AVCaptureVideoDataOutputSampleBufferDelegate {
  public func captureOutput(_ output: AVCaptureOutput, didOutput sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {}
  public func captureOutput(_ output: AVCaptureOutput, didDrop sampleBuffer: CMSampleBuffer, from connection: AVCaptureConnection) {}
}
open class AVCaptureVideoDataOutput: AVCaptureOutput, @unchecked Sendable {
  open private(set) weak var sampleBufferDelegate: (any AVCaptureVideoDataOutputSampleBufferDelegate)?
  open var availableVideoPixelFormatTypes: [OSType] { [kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_32BGRA] }
  open var videoSettings: [String: Any]! = [:], alwaysDiscardsLateVideoFrames = true
  open func setSampleBufferDelegate(_ d: (any AVCaptureVideoDataOutputSampleBufferDelegate)?, queue: DispatchQueue?) { sampleBufferDelegate = d }
}
open class AVCapturePhotoSettings: NSObject, @unchecked Sendable {
  open var flashMode = AVCaptureDevice.FlashMode.off, isHighResolutionPhotoEnabled = false
  private static let last = NSLock()
  nonisolated(unsafe) private static var number: Int64 = 0
  public let uniqueID: Int64 = last.withLock { number += 1; return number }
  public override init() { super.init() }
  public convenience init(format: [String: Any]?) { self.init() }
}
open class AVCapturePhoto: NSObject, @unchecked Sendable { override init() { super.init() }; open func fileDataRepresentation() -> Data? { nil }; open func cgImageRepresentation() -> CGImage? { nil } }
/// The settings that a picture was taken with. No picture is ever taken, so apps only name this type.
open class AVCaptureResolvedPhotoSettings: NSObject, @unchecked Sendable {
  public let uniqueID: Int64
  open var photoDimensions: CMVideoDimensions { CMVideoDimensions() }
  open var isFlashEnabled: Bool { false }
  open var expectedPhotoCount: Int { 1 }
  init(uniqueID: Int64) { self.uniqueID = uniqueID }
}
public protocol AVCapturePhotoCaptureDelegate: NSObjectProtocol {
  func photoOutput(_ output: AVCapturePhotoOutput, willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?)
}
extension AVCapturePhotoCaptureDelegate {
  public func photoOutput(_ output: AVCapturePhotoOutput, willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?) {}
}
open class AVCapturePhotoOutput: AVCaptureOutput, @unchecked Sendable {
  open var isHighResolutionCaptureEnabled = false
  open var supportedFlashModes: [AVCaptureDevice.FlashMode] { [] }
  open var availablePhotoCodecTypes: [AVVideoCodecType] { [] }
  open func capturePhoto(with s: AVCapturePhotoSettings, delegate d: any AVCapturePhotoCaptureDelegate) { 
    let settings = AVCaptureResolvedPhotoSettings(uniqueID: s.uniqueID), error = AVError(.sessionNotRunning)
    DispatchQueue.main.async {
      d.photoOutput(self, didFinishProcessingPhoto: AVCapturePhoto(), error: error)
      d.photoOutput(self, didFinishCaptureFor: settings, error: error)
    }
  }
}
public struct AVVideoCodecType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let h264 = Self(rawValue: "avc1"), hevc = Self(rawValue: "hvc1"), jpeg = Self(rawValue: "jpeg"), hevcWithAlpha = Self(rawValue: "muxa"), proRes422 = Self(rawValue: "apcn"), proRes422HQ = Self(rawValue: "apch"), proRes422LT = Self(rawValue: "apcs"), proRes422Proxy = Self(rawValue: "apco"), proRes4444 = Self(rawValue: "ap4h") }
