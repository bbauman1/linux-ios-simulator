@_exported import AudioToolbox
import CoreMedia
import Foundation
import FoundationAdditions

// As in Apple's simulator, there is no camera: apps find no device, and their sessions run empty. But SIM_CAMERA can name a picture or a video
// that a camera then shows: see Camera.swift. Asking to use the camera asks the user, or SIM_CAMERA ("allow", "deny" or a file) answers. SIM_MICROPHONE does the same for the microphone, or names a sound file to hear there instead of silence.

public enum AVAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized }
open class AVFrameRateRange: NSObject, @unchecked Sendable {
  public let minFrameRate: Float64, maxFrameRate: Float64
  init(_ a: Float64, _ b: Float64) { minFrameRate = a; maxFrameRate = b }
}
open class AVCaptureDevice: _AVObject, @unchecked Sendable {
  public struct DeviceType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let continuityCamera = Self(rawValue: "AVCaptureDeviceTypeContinuityCamera")
    public static let builtInWideAngleCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInWideAngleCamera"), builtInUltraWideCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInUltraWideCamera"), builtInTelephotoCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTelephotoCamera"), builtInDualCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInDualCamera"), builtInDualWideCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInDualWideCamera"), builtInTripleCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTripleCamera"), builtInTrueDepthCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInTrueDepthCamera"), builtInLiDARDepthCamera = Self(rawValue: "AVCaptureDeviceTypeBuiltInLiDARDepthCamera"), microphone = Self(rawValue: "AVCaptureDeviceTypeMicrophone"), builtInMicrophone = Self(rawValue: "AVCaptureDeviceTypeMicrophone"), external = Self(rawValue: "AVCaptureDeviceTypeExternal") }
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
    public let devices: [AVCaptureDevice]
    public init(deviceTypes: [AVCaptureDevice.DeviceType], mediaType: AVMediaType?, position: AVCaptureDevice.Position) {
      devices = AVCaptureDevice.all.filter { d in deviceTypes.contains(d.deviceType) && (mediaType.map(d.hasMediaType) ?? true) && (position == .unspecified || d.position == position) }
    }
    public var supportedMultiCamDeviceSets: [Set<AVCaptureDevice>] { [] }
  }
  private static let lock = NSLock()
  nonisolated(unsafe) private static var answers: [AVMediaType: AVAuthorizationStatus] = [:]
  override convenience init() { self.init(nil) }
  enum Lens: Sendable { case back, front, microphone }
  private let lens: Lens?
  /// What an app may set and read back: see CameraDevice.swift.
  let more = CameraSettings()
  /// The same camera again
  public convenience init?(uniqueID: String) {
    guard let same = Self.all.first(where: { $0.uniqueID == uniqueID }) else { return nil }
    self.init(same.lens)
  }
  open override func isEqual(_ other: Any?) -> Bool { (other as? AVCaptureDevice).map { $0 === self || $0.lens != nil && $0.lens == lens } ?? false }
  open override var hash: Int { lens.hashValue }
  private init(_ l: Lens?) { lens = l; super.init(); if l == .back || l == .front { activeFormat = Format(1920, 1080); activeVideoMinFrameDuration = CMTime(value: 1, timescale: 30); activeVideoMaxFrameDuration = CMTime(value: 1, timescale: 30); focusMode = .continuousAutoFocus; exposureMode = .continuousAutoExposure; whiteBalanceMode = .continuousAutoWhiteBalance } }
  var sees: Bool { lens == .back || lens == .front }
  private static let cameras: [AVCaptureDevice] = Film.shared == nil ? [] : [AVCaptureDevice(.back), AVCaptureDevice(.front)]
  private static let ears: [AVCaptureDevice] = Film.shared != nil || fixed("SIM_MICROPHONE").map { $0 != "allow" && $0 != "deny" } == true ? [AVCaptureDevice(.microphone)] : []
  static var all: [AVCaptureDevice] { cameras + ears }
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
  @preconcurrency open class func requestAccess(for t: AVMediaType, completionHandler h: @escaping @Sendable (Bool) -> Void) {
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
  open class func `default`(for t: AVMediaType) -> AVCaptureDevice? { all.first { $0.hasMediaType(t) } }
  open class func `default`(_ d: DeviceType, for t: AVMediaType?, position: Position) -> AVCaptureDevice? { DiscoverySession(deviceTypes: [d], mediaType: t, position: position).devices.first }
  open class func devices(for t: AVMediaType) -> [AVCaptureDevice] { all.filter { $0.hasMediaType(t) } }
  open var uniqueID: String { switch lens { case .back: "simulator.camera.back"; case .front: "simulator.camera.front"; case .microphone: "simulator.microphone"; case nil: "" } }
  open var localizedName: String { switch lens { case .back: "Back Camera"; case .front: "Front Camera"; case .microphone: "Microphone"; case nil: "" } }
  open var position: Position { switch lens { case .back: .back; case .front: .front; default: .unspecified } }
  open var deviceType: DeviceType { lens == .microphone ? .microphone : .builtInWideAngleCamera }
  open var hasTorch: Bool { lens == .back }
  open var hasFlash: Bool { lens == .back }
  open var isTorchAvailable: Bool { lens == .back }
  open var isFlashAvailable: Bool { hasFlash }
  open var torchMode = TorchMode.off, focusMode = FocusMode.locked, exposureMode = ExposureMode.locked, whiteBalanceMode = WhiteBalanceMode.locked, focusPointOfInterest = CGPoint.zero, exposurePointOfInterest = CGPoint.zero, videoZoomFactor: CGFloat = 1, isSubjectAreaChangeMonitoringEnabled = false
  open var isFocusPointOfInterestSupported: Bool { sees }
  open var isExposurePointOfInterestSupported: Bool { sees }
  open var minExposureTargetBias: Float { sees ? -8 : 0 }
  open var maxExposureTargetBias: Float { sees ? 8 : 0 }
  open var exposureTargetBias: Float { more.bias }
  open var exposureTargetOffset: Float { 0 }
  open var minAvailableVideoZoomFactor: CGFloat { 1 }
  /// Goes there at once.
  open func ramp(toVideoZoomFactor f: CGFloat, withRate r: Float) { videoZoomFactor = max(minAvailableVideoZoomFactor, min(maxAvailableVideoZoomFactor, f)) }
  open func cancelVideoZoomRamp() {}
  /// In millimeters; -1 when unknown
  open var minimumFocusDistance: Int { -1 }
  public typealias Format = AVCaptureDeviceFormat
  private static let sizes = [Format(640, 480), Format(1280, 720), Format(1920, 1080), Format(1920, 1440), Format(3840, 2160)]
  open var formats: [Format] { sees ? Self.sizes : [] }
  open var activeFormat = Format(), activeVideoMinFrameDuration = CMTime.invalid, activeVideoMaxFrameDuration = CMTime.invalid
  open var maxAvailableVideoZoomFactor: CGFloat { sees ? 16 : 1 }
  open func isTorchModeSupported(_ m: TorchMode) -> Bool { hasTorch || m == .off && sees }
  open func isFocusModeSupported(_ m: FocusMode) -> Bool { sees }
  open func isExposureModeSupported(_ m: ExposureMode) -> Bool { sees }
  open func hasMediaType(_ t: AVMediaType) -> Bool { t == .video && sees || t == .audio && lens == .microphone }
  open func lockForConfiguration() throws { if lens != nil { return }; throw AVError(.applicationIsNotAuthorizedToUseDevice) }
  open func unlockForConfiguration() { changed() }
}
/// Under Objective-C's name, so that a format from an Objective-C library is this class too
open class AVCaptureDeviceFormat: NSObject, @unchecked Sendable {
  open var formatDescription: CMFormatDescription { CMFormatDescription(_mediaType: .video, subType: .h264, dimensions: CMVideoDimensions(width: size.0, height: size.1)) }
  let size: (Int32, Int32), isReal: Bool
  public override init() { size = (1920, 1080); isReal = false }
  init(_ w: Int32, _ h: Int32) { size = (w, h); isReal = true }
  open var videoFieldOfView: Float { isReal ? 70 : 0 }
  open var videoMaxZoomFactor: CGFloat { isReal ? 16 : 1 }
  open var videoSupportedFrameRateRanges: [AVFrameRateRange] { isReal ? [AVFrameRateRange(1, 30)] : [] }
  open var minISO: Float { isReal ? 50 : 0 }
  open var maxISO: Float { isReal ? 3200 : 0 }
}
open class AVCaptureInput: NSObject, @unchecked Sendable {
  open class Port: NSObject, @unchecked Sendable {
    public unowned let input: AVCaptureInput
    public let mediaType: AVMediaType
    open var isEnabled = true
    init(_ i: AVCaptureInput, _ t: AVMediaType) { input = i; mediaType = t }
    /// What the device sends, once its format is known
    open var formatDescription: CMFormatDescription? { mediaType == .video ? (input as? AVCaptureDeviceInput)?.device.activeFormat.formatDescription : nil }
    open var sourceDeviceType: AVCaptureDevice.DeviceType? { (input as? AVCaptureDeviceInput)?.device.deviceType }
    open var sourceDevicePosition: AVCaptureDevice.Position { (input as? AVCaptureDeviceInput)?.device.position ?? .unspecified }
  }
  open var ports: [Port] { [] }
}
open class AVCaptureDeviceInput: AVCaptureInput, @unchecked Sendable {
  public let device: AVCaptureDevice
  public init(device: AVCaptureDevice) throws {
    self.device = device; super.init()
    for t in [AVMediaType.video, .audio] where device.hasMediaType(t) {
      if AVCaptureDevice.authorizationStatus(for: t) == .notDetermined { AVCaptureDevice.requestAccess(for: t) { _ in } }
      if AVCaptureDevice.authorizationStatus(for: t) == .denied { throw AVError(.applicationIsNotAuthorizedToUseDevice) }
    }
  }
  private lazy var own = [AVMediaType.video, .audio].filter(device.hasMediaType).map { Port(self, $0) }
  open override var ports: [Port] { own }
  open func ports(for mediaType: AVMediaType?, sourceDeviceType: AVCaptureDevice.DeviceType?, sourceDevicePosition: AVCaptureDevice.Position) -> [Port] {
    own.filter { (mediaType == nil || $0.mediaType == mediaType) && (sourceDeviceType == nil || $0.sourceDeviceType == sourceDeviceType) && (sourceDevicePosition == .unspecified || $0.sourceDevicePosition == sourceDevicePosition) }
  }
}
open class AVCaptureOutput: NSObject, @unchecked Sendable {
  /// The connection to the running session's camera or microphone, if there is one
  fileprivate(set) var made: AVCaptureConnection?
  open func connection(with t: AVMediaType) -> AVCaptureConnection? { made.flatMap { $0.type == t || t == .metadataObject && self is AVCaptureMetadataOutput ? $0 : nil } }
  open var connections: [AVCaptureConnection] { made.map { [$0] } ?? [] }
  weak var session: AVCaptureSession?
  /// How a new connection turns the picture: outputs give it as the sensor sees it.
  var firstAngle: Int { self is AVCaptureVideoDataOutput || self is AVCaptureMetadataOutput ? 0 : 90 }
  var wants: AVMediaType { self is AVCaptureAudioDataOutput ? .audio : .video }
  fileprivate func join(_ s: AVCaptureSession?) {
    session = s
    guard let s, wants == .audio ? s.listens : s.camera != nil else { made = nil; return }
    if made == nil { made = AVCaptureConnection(self, nil, firstAngle, wants) }
    made!.inputPorts = s.inputs.flatMap(\.ports).filter { $0.mediaType == wants }
  }
}
public enum AVCaptureVideoStabilizationMode: Int, Sendable { case off, standard, cinematic, cinematicExtended, previewOptimized, cinematicExtendedEnhanced, auto = -1 }
public enum AVCaptureVideoOrientation: Int, Sendable { case portrait = 1, portraitUpsideDown, landscapeRight, landscapeLeft }
open class AVCaptureConnection: NSObject, @unchecked Sendable {
  open private(set) weak var output: AVCaptureOutput?
  open private(set) weak var videoPreviewLayer: AVCaptureVideoPreviewLayer?
  open fileprivate(set) var inputPorts: [AVCaptureInput.Port] = []
  let type: AVMediaType
  /// Clockwise, from the sensor that lies on its side
  private(set) var angle: Int
  init(_ o: AVCaptureOutput?, _ l: AVCaptureVideoPreviewLayer?, _ a: Int, _ t: AVMediaType = .video) { output = o; videoPreviewLayer = l; angle = a; type = t }
  public convenience init(inputPorts ports: [AVCaptureInput.Port], output: AVCaptureOutput) { self.init(output, nil, 0, ports.first?.mediaType ?? .video); inputPorts = ports }
  public convenience init(inputPort port: AVCaptureInput.Port, videoPreviewLayer layer: AVCaptureVideoPreviewLayer) { self.init(nil, layer, 0, port.mediaType); inputPorts = [port] }
  private var isVideo: Bool { type == .video }
  /// The front camera's sensor lies on its other side.
  private var isFront: Bool { (output?.session ?? videoPreviewLayer?.session)?.camera?.position == .front }
  open var isEnabled = true, automaticallyAdjustsVideoMirroring = true, isVideoMirrored = false
  open var isActive: Bool { isEnabled && (output?.session ?? videoPreviewLayer?.session)?.isRunning == true }
  open var preferredVideoStabilizationMode = AVCaptureVideoStabilizationMode.off
  open var activeVideoStabilizationMode: AVCaptureVideoStabilizationMode { .off }
  open var isVideoStabilizationSupported: Bool { false }
  open var videoOrientation: AVCaptureVideoOrientation {
    get { switch angle { case 0: isFront ? .landscapeLeft : .landscapeRight; case 180: isFront ? .landscapeRight : .landscapeLeft; case 270: .portraitUpsideDown; default: .portrait } }
    set { angle = switch newValue { case .portrait: 90; case .portraitUpsideDown: 270; case .landscapeRight: isFront ? 180 : 0; case .landscapeLeft: isFront ? 0 : 180 } }
  }
  open var videoRotationAngle: CGFloat { get { CGFloat(angle) } set { if isVideoRotationAngleSupported(newValue) { angle = Int(newValue) } } }
  open var isVideoOrientationSupported: Bool { isVideo }
  open var isVideoMirroringSupported: Bool { isVideo }
  open func isVideoRotationAngleSupported(_ a: CGFloat) -> Bool { isVideo && [0, 90, 180, 270].contains(a) }
}
open class AVCaptureSession: _AVObject, @unchecked Sendable {
  public struct Preset: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let photo = Self(rawValue: "AVCaptureSessionPresetPhoto"), cif352x288 = Self(rawValue: "AVCaptureSessionPreset352x288"), high = Self(rawValue: "AVCaptureSessionPresetHigh"), medium = Self(rawValue: "AVCaptureSessionPresetMedium"), low = Self(rawValue: "AVCaptureSessionPresetLow"), vga640x480 = Self(rawValue: "AVCaptureSessionPreset640x480"), hd1280x720 = Self(rawValue: "AVCaptureSessionPreset1280x720"), iFrame960x540 = Self(rawValue: "AVCaptureSessionPresetiFrame960x540"), iFrame1280x720 = Self(rawValue: "AVCaptureSessionPresetiFrame1280x720"), hd1920x1080 = Self(rawValue: "AVCaptureSessionPreset1920x1080"), hd4K3840x2160 = Self(rawValue: "AVCaptureSessionPreset3840x2160"), inputPriority = Self(rawValue: "AVCaptureSessionPresetInputPriority") }
  public static let runtimeErrorNotification = Notification.Name("AVCaptureSessionRuntimeErrorNotification"), didStartRunningNotification = Notification.Name("AVCaptureSessionDidStartRunningNotification"), didStopRunningNotification = Notification.Name("AVCaptureSessionDidStopRunningNotification"), wasInterruptedNotification = Notification.Name("AVCaptureSessionWasInterruptedNotification"), interruptionEndedNotification = Notification.Name("AVCaptureSessionInterruptionEndedNotification")
  let more = SessionSettings()
  open var hardwareCost: Float { 0 }
  open var sessionPreset = Preset.high, automaticallyConfiguresApplicationAudioSession = true
  open private(set) var inputs: [AVCaptureInput] = [], outputs: [AVCaptureOutput] = []
  open private(set) var isRunning = false { didSet { changed(); outputs.forEach { ($0 as? AVCapturePhotoOutput)?.taking(0) } } }
  public override init() { super.init() }
  open func canSetSessionPreset(_ p: Preset) -> Bool { true }
  open func canAddInput(_ i: AVCaptureInput) -> Bool {
    !inputs.contains { $0 === i } && !(camera != nil && (i as? AVCaptureDeviceInput)?.device.hasMediaType(.video) == true)
  }
  open func canAddOutput(_ o: AVCaptureOutput) -> Bool { !outputs.contains { $0 === o } }
  open func addInput(_ i: AVCaptureInput) { inputs.append(i); connect() }
  open func addOutput(_ o: AVCaptureOutput) { outputs.append(o); connect() }
  open func removeInput(_ i: AVCaptureInput) { inputs.removeAll { $0 === i }; connect() }
  open func removeOutput(_ o: AVCaptureOutput) { outputs.removeAll { $0 === o }; o.join(nil); connect() }
  open func beginConfiguration() {}
  open func commitConfiguration() {}
  private let sinkLock = NSLock()
  private var clock: CameraClock?, feeds: [any CameraSink] = [], previews: [CameraPreview] = []
  /// What the camera and the microphone feed now
  var sinks: [any CameraSink] { sinkLock.withLock { feeds } }
  private func connect() {
    outputs.forEach { $0.join(self) }
    let (gone, last, over) = sinkLock.withLock { () -> ([any CameraSink], CameraClock?, Bool) in
      let before = feeds, running = clock
      previews.removeAll { $0.layer == nil }
      feeds = outputs.filter { $0.made != nil }.compactMap { $0 as? any CameraSink } + (camera == nil ? [] : previews)
      if isRunning, !feeds.isEmpty {
        if clock == nil { clock = CameraClock(self) }
        return (before.filter { old in !feeds.contains { $0 === old } }, running, false)
      }
      clock = nil
      return (before, running, true)
    }
    // What isn't fed any more ends its decoder, on the queue that fed it.
    if over { last?.stop() }
    last?.rest(gone)
  }
  func add(_ p: CameraPreview) { sinkLock.withLock { previews.append(p) }; connect() }
  func remove(_ p: CameraPreview) { sinkLock.withLock { previews.removeAll { $0 === p } }; connect() }
  open var connections: [AVCaptureConnection] { outputs.flatMap(\.connections) + (camera == nil ? [] : sinkLock.withLock { previews.map(\.connection) }) }
  open func startRunning() { Held.watch(); isRunning = true; connect(); NotificationCenter.default.post(name: Self.didStartRunningNotification, object: self) }
  deinit { clock?.stop(); clock?.rest(feeds) }
  open func stopRunning() { isRunning = false; connect(); NotificationCenter.default.post(name: Self.didStopRunningNotification, object: self) }
}
open class AVCaptureVideoPreviewLayer: CALayer, @unchecked Sendable {
  private var held: AVCaptureSession?, preview: CameraPreview?
  open var session: AVCaptureSession? {
    get { held }
    set {
      guard newValue !== held else { return }
      if let preview { held?.remove(preview) }
      held = newValue; contents = nil
      if let held { let p = preview ?? CameraPreview(self); preview = p; held.add(p) }
    }
  }
  deinit { if let preview { held?.remove(preview) } }
  open func setSessionWithNoConnection(_ s: AVCaptureSession) { held = s }
  open var isPreviewing: Bool { contents != nil && held?.isRunning == true }
  open var videoGravity = AVLayerVideoGravity.resizeAspect { didSet { fit() } }
  open var connection: AVCaptureConnection? { held?.camera == nil ? nil : preview?.connection }
  public convenience init(session: AVCaptureSession) { self.init(); self.session = session }
  public convenience init(sessionWithNoConnection s: AVCaptureSession) { self.init(); setSessionWithNoConnection(s) }
  private func fit() { contentsGravity = videoGravity == .resize ? .resize : videoGravity == .resizeAspectFill ? .resizeAspectFill : .resizeAspect; masksToBounds = true }
  func see(_ image: CGImage?, _ part: CGRect?) {
    guard held?.isRunning == true else { return }
    if let image { if contents == nil { fit() }; contents = image }
    if let part, part != contentsRect { contentsRect = part }
  }
  /// Where the whole picture lies in the layer, also what is outside of it. Without a camera it is the layer itself.
  private var place: CGRect {
    guard let s = held, s.camera != nil, videoGravity != .resize, !bounds.isEmpty, let c = preview?.connection else { return bounds }
    let (w, h) = s.view(c).size, size = CGSize(width: w, height: h)
    if videoGravity != .resizeAspectFill { return AVMakeRect(aspectRatio: size, insideRect: bounds) }
    let k = max(bounds.width / size.width, bounds.height / size.height)
    return CGRect(x: bounds.midX - size.width * k / 2, y: bounds.midY - size.height * k / 2, width: size.width * k, height: size.height * k)
  }
  private var isMirrored: Bool { preview.map { $0.connection.automaticallyAdjustsVideoMirroring ? held?.camera?.position == .front : $0.connection.isVideoMirrored } ?? false }
  private var turn: Int { held?.camera == nil ? 0 : preview?.connection.angle ?? 0 }
  /// Points on the camera's side go from 0 to 1 on the sensor, which lies on its side.
  open func captureDevicePointConverted(fromLayerPoint p: CGPoint) -> CGPoint {
    let r = place; if r.isEmpty { return .zero }
    var u = (p.x - r.minX) / r.width; let v = (p.y - r.minY) / r.height
    if isMirrored { u = 1 - u }
    return switch turn { case 90: CGPoint(x: v, y: 1 - u); case 180: CGPoint(x: 1 - u, y: 1 - v); case 270: CGPoint(x: 1 - v, y: u); default: CGPoint(x: u, y: v) }
  }
  open func layerPointConverted(fromCaptureDevicePoint p: CGPoint) -> CGPoint {
    let r = place
    var (u, v) = switch turn { case 90: (1 - p.y, p.x); case 180: (1 - p.x, 1 - p.y); case 270: (p.y, 1 - p.x); default: (p.x, p.y) }
    if isMirrored { u = 1 - u }
    u = r.minX + u * r.width; v = r.minY + v * r.height
    return CGPoint(x: u, y: v)
  }
  private static func around(_ a: CGPoint, _ b: CGPoint) -> CGRect { CGRect(x: min(a.x, b.x), y: min(a.y, b.y), width: abs(a.x - b.x), height: abs(a.y - b.y)) }
  open func metadataOutputRectConverted(fromLayerRect r: CGRect) -> CGRect {
    Self.around(captureDevicePointConverted(fromLayerPoint: r.origin), captureDevicePointConverted(fromLayerPoint: CGPoint(x: r.maxX, y: r.maxY)))
  }
  open func layerRectConverted(fromMetadataOutputRect r: CGRect) -> CGRect {
    Self.around(layerPointConverted(fromCaptureDevicePoint: r.origin), layerPointConverted(fromCaptureDevicePoint: CGPoint(x: r.maxX, y: r.maxY)))
  }
  open func transformedMetadataObject(for o: AVMetadataObject) -> AVMetadataObject? {
    guard let code = o as? AVMetadataMachineReadableCodeObject, let text = code.stringValue else { return o }
    let new = AVMetadataMachineReadableCodeObject(code.type, text, code.corners.map(layerPointConverted(fromCaptureDevicePoint:))); new.at = code.at
    return new
  }
}
open class AVMetadataObject: NSObject, @unchecked Sendable {
  public struct ObjectType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let qr = Self(rawValue: "org.iso.QRCode"), ean13 = Self(rawValue: "org.gs1.EAN-13"), ean8 = Self(rawValue: "org.gs1.EAN-8"), upce = Self(rawValue: "org.gs1.UPC-E"), code39 = Self(rawValue: "org.iso.Code39"), code39Mod43 = Self(rawValue: "org.iso.Code39Mod43"), code93 = Self(rawValue: "com.intermec.Code93"), code128 = Self(rawValue: "org.iso.Code128"), pdf417 = Self(rawValue: "org.iso.PDF417"), aztec = Self(rawValue: "org.iso.Aztec"), dataMatrix = Self(rawValue: "org.iso.DataMatrix"), itf14 = Self(rawValue: "org.gs1.ITF14"), interleaved2of5 = Self(rawValue: "org.ansi.Interleaved2of5"), face = Self(rawValue: "face") }
  public let type: ObjectType, bounds: CGRect, duration = CMTime.invalid
  var at = CMTime.invalid
  open var time: CMTime { at }
  init(type: ObjectType, bounds: CGRect) { self.type = type; self.bounds = bounds }
}
open class AVMetadataMachineReadableCodeObject: AVMetadataObject, @unchecked Sendable {
  open private(set) var stringValue: String?, corners: [CGPoint] = []
  override init(type: ObjectType, bounds: CGRect) { super.init(type: type, bounds: bounds) }
  init(_ type: ObjectType, _ text: String, _ corners: [CGPoint]) {
    let xs = corners.map(\.x), ys = corners.map(\.y)
    super.init(type: type, bounds: CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!))
    stringValue = text; self.corners = corners
  }
}
public protocol AVCaptureMetadataOutputObjectsDelegate: NSObjectProtocol { func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) }
extension AVCaptureMetadataOutputObjectsDelegate { public func metadataOutput(_ output: AVCaptureMetadataOutput, didOutput metadataObjects: [AVMetadataObject], from connection: AVCaptureConnection) {} }
open class AVCaptureMetadataOutput: AVCaptureOutput, @unchecked Sendable {
  open private(set) weak var metadataObjectsDelegate: (any AVCaptureMetadataOutputObjectsDelegate)?
  open private(set) var metadataObjectsCallbackQueue: DispatchQueue?
  open var metadataObjectTypes: [AVMetadataObject.ObjectType]! = [], rectOfInterest = CGRect(x: 0, y: 0, width: 1, height: 1)
  open var availableMetadataObjectTypes: [AVMetadataObject.ObjectType] { made == nil ? [] : Array(Self.kinds.keys) }
  /// What the reader of barcodes calls them
  static let kinds: [AVMetadataObject.ObjectType: String] = [.qr: "QR", .ean13: "EAN13", .ean8: "EAN8", .upce: "UPCE", .code128: "Code128", .code39: "Code39", .itf14: "ITF14", .interleaved2of5: "I2of5"]
  let reels = ReelHolder(), handing = Handing()
  var count = 0, seen: [AVMetadataMachineReadableCodeObject] = [], told = false, asked: Set<String> = [], isLooking = false
  let looks = NSLock()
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
  /// Its Objective-C name, which apps in Swift can only ask for like this.
  open /*override*/ func value(forKey key: String) -> Any? {
    #if SIM_OBJC_RUNTIME
    if key != "availableVideoCVPixelFormatTypes" { return super.value(forKey: key) }
    #endif
    precondition(key == "availableVideoCVPixelFormatTypes", "AVCaptureVideoDataOutput can't read the property \"\(key)\" by its name here")
    return availableVideoPixelFormatTypes.map { NSNumber(value: $0) }
  }
  open var videoSettings: [String: Any]! = [:], alwaysDiscardsLateVideoFrames = true
  open func setSampleBufferDelegate(_ d: (any AVCaptureVideoDataOutputSampleBufferDelegate)?, queue: DispatchQueue?) { sampleBufferDelegate = d; sampleBufferCallbackQueue = queue }
  open private(set) var sampleBufferCallbackQueue: DispatchQueue?
  let reels = ReelHolder(), handing = Handing()
}
open class AVCapturePhotoSettings: NSObject, @unchecked Sendable {
  open var flashMode = AVCaptureDevice.FlashMode.off, isHighResolutionPhotoEnabled = false
  let more = PhotoSettings()
  private static let last = NSLock()
  nonisolated(unsafe) private static var number: Int64 = 0
  public let uniqueID: Int64 = last.withLock { number += 1; return number }
  public override init() { super.init() }
  open private(set) var format: [String: Any]?
  public convenience init(format: [String: Any]?) { self.init(); self.format = format }
}
open class AVCapturePhoto: NSObject, @unchecked Sendable {
  private let image: CGImage?, turned: UInt32
  open private(set) var resolvedSettings: AVCaptureResolvedPhotoSettings, timestamp: CMTime
  /// Which photo of its request this is, from 1 on
  open internal(set) var photoCount = 1
  open var isRawPhoto: Bool { false }
  override convenience init() { self.init(nil, 1, AVCaptureResolvedPhotoSettings(uniqueID: 0), .invalid) }
  init(_ i: CGImage?, _ t: UInt32, _ s: AVCaptureResolvedPhotoSettings, _ at: CMTime) { image = i; turned = t; resolvedSettings = s; timestamp = at }
  open var metadata: [String: Any] { image.map { ["Orientation": Int(turned), "PixelWidth": $0.width, "PixelHeight": $0.height] } ?? [:] }
  /// A JPEG file, whatever the settings say
  open func fileDataRepresentation() -> Data? {
    guard let image else { return nil }
    let data = NSMutableData()
    guard let to = CGImageDestinationCreateWithData(data, "public.jpeg" as CFString, 1, nil) else { return nil }
    CGImageDestinationAddImage(to, image, [kCGImagePropertyOrientation as String: Int(turned), kCGImageDestinationLossyCompressionQuality as String: 0.9] as CFDictionary)
    return CGImageDestinationFinalize(to) ? Self.tagged(data as Data, turned) : nil
  }
  /// The orientation as an Exif block right after the start of a JPEG file, unless ImageIO wrote one.
  static func tagged(_ jpeg: Data, _ turned: UInt32) -> Data {
    guard jpeg.starts(with: [0xff, 0xd8]), jpeg.prefix(4096).range(of: Data("Exif\0\0".utf8)) == nil else { return jpeg }
    let exif = Data("Exif\0\0MM\0".utf8) + [42, 0, 0, 0, 8, 0, 1, 0x01, 0x12, 0, 3, 0, 0, 0, 1, 0, UInt8(turned), 0, 0, 0, 0, 0, 0]
    return jpeg.prefix(2) + [0xff, 0xe1, 0, UInt8(exif.count + 2)] + exif + jpeg.dropFirst(2)
  }
  open func cgImageRepresentation() -> CGImage? { image }
  open func previewCGImageRepresentation() -> CGImage? { nil }
  /// Only if the settings asked for a kind of pixels
  open internal(set) var pixelBuffer: CVPixelBuffer?
}
/// The settings that a picture was taken with
open class AVCaptureResolvedPhotoSettings: NSObject, @unchecked Sendable {
  public let uniqueID: Int64
  open private(set) var photoDimensions = CMVideoDimensions()
  open var isFlashEnabled: Bool { false }
  open private(set) var expectedPhotoCount: Int
  init(uniqueID: Int64, _ size: CMVideoDimensions = CMVideoDimensions(), count: Int = 1) { self.uniqueID = uniqueID; photoDimensions = size; expectedPhotoCount = count }
}
public protocol AVCapturePhotoCaptureDelegate: NSObjectProtocol {
  func photoOutput(_ output: AVCapturePhotoOutput, willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?)
  /// The older one, for apps that don't have the one above
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photoSampleBuffer: CMSampleBuffer?, previewPhoto previewPhotoSampleBuffer: CMSampleBuffer?, resolvedSettings: AVCaptureResolvedPhotoSettings, bracketSettings: AVCaptureBracketedStillImageSettings?, error: (any Error)?)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishRecordingLivePhotoMovieForEventualFileAt outputFileURL: URL, resolvedSettings: AVCaptureResolvedPhotoSettings)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingLivePhotoToMovieFileAt outputFileURL: URL, duration: CMTime, photoDisplayTime: CMTime, resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?)
  func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?)
}
extension AVCapturePhotoCaptureDelegate {
  public func photoOutput(_ output: AVCapturePhotoOutput, willBeginCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, willCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didCapturePhotoFor resolvedSettings: AVCaptureResolvedPhotoSettings) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photo: AVCapturePhoto, error: (any Error)?) {
    photoOutput(output, didFinishProcessingPhoto: error == nil ? photo.sample : nil, previewPhoto: nil, resolvedSettings: photo.resolvedSettings, bracketSettings: nil, error: error)
  }
  public func photoOutput(_ output: AVCapturePhotoOutput, didFinishProcessingPhoto photoSampleBuffer: CMSampleBuffer?, previewPhoto previewPhotoSampleBuffer: CMSampleBuffer?, resolvedSettings: AVCaptureResolvedPhotoSettings, bracketSettings: AVCaptureBracketedStillImageSettings?, error: (any Error)?) {}
  public func photoOutput(_ output: AVCapturePhotoOutput, didFinishCaptureFor resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?) {}
}
open class AVCapturePhotoOutput: AVCaptureOutput, @unchecked Sendable {
  let more = PhotoOutputSettings()
  @available(iOS, introduced: 10, deprecated: 11, message: "Use AVCapturePhoto.fileDataRepresentation() instead.")
  open class func jpegPhotoDataRepresentation(forJPEGSampleBuffer sample: CMSampleBuffer, previewPhotoSampleBuffer: CMSampleBuffer?) -> Data? { AVCapturePhoto.file(of: sample) }
  open var isHighResolutionCaptureEnabled = false
  open var supportedFlashModes: [AVCaptureDevice.FlashMode] { session?.camera?.hasFlash == true ? [.off, .on, .auto] : [.off].filter { _ in made != nil } }
  /// The same as numbers, as Objective-C has it.
  open var __supportedFlashModes: [NSNumber] { supportedFlashModes.map { NSNumber(value: $0.rawValue) } }
  /// The settings to be ready for. Nothing needs time here.
  open private(set) var preparedPhotoSettingsArray: [AVCapturePhotoSettings] = []
  @preconcurrency open func setPreparedPhotoSettingsArray(_ settings: [AVCapturePhotoSettings], completionHandler: (@Sendable (Bool, (any Error)?) -> Void)? = nil) {
    preparedPhotoSettingsArray = settings
    if let completionHandler { DispatchQueue.global().async { completionHandler(true, nil) } }
  }
  open var availablePhotoCodecTypes: [AVVideoCodecType] { made == nil ? [] : [.hevc, .jpeg] }
  open func capturePhoto(with s: AVCapturePhotoSettings, delegate d: any AVCapturePhotoCaptureDelegate) {
    if let session, session.isRunning, let made {
      let (w, h) = photoSize(s, session), t = Film.seconds, sent = _Sent(d), type = number(s.format?[kCVPixelBufferPixelFormatTypeKey as String]).map { OSType($0) }
      let settings = AVCaptureResolvedPhotoSettings(uniqueID: s.uniqueID, CMVideoDimensions(width: Int32(w), height: Int32(h)), count: max(1, (s as? AVCapturePhotoBracketSettings)?.bracketedSettings.count ?? 1))
      taking(1)
      let live = isLivePhotoCaptureEnabled && !isLivePhotoCaptureSuspended ? s.livePhotoMovieFileURL : nil, view = session.view(made), listens = session.listens, asked = _Sent(s)
      if live != nil { let (w, h) = view.size; _simKeep(settings, "film", CMVideoDimensions(width: Int32(w), height: Int32(h))) }
      DispatchQueue.main.async {
        let delegate = sent.value
        delegate.photoOutput(self, willBeginCaptureFor: settings)
        delegate.photoOutput(self, willCapturePhotoFor: settings)
        delegate.photoOutput(self, didCapturePhotoFor: settings)
      }
      return DispatchQueue.global(qos: .userInitiated).async {
        let photos = (0..<settings.expectedPhotoCount).map { i in AVCapturePhoto.take(session, made, settings, type, at: t + Double(i) / 30) }
        self.taking(-1)
        DispatchQueue.main.async {
          let delegate = sent.value, error = photos.contains { $0 == nil } ? AVError(.unknown) : nil
          for (i, photo) in photos.enumerated() {
            photo?.photoCount = i + 1
            self.hand(photo ?? AVCapturePhoto(), photo == nil ? error : nil, to: delegate)
          }
          if let live, error == nil { self.film(askedelegate, settings, view, listens, at: t, to: live, delegate) { delegate.photoOutput(self, didFinishCaptureFor: settings, error: nil) } }
          else { delegate.photoOutput(self, didFinishCaptureFor: settings, error: error) }
        }
      }
    }
    let settings = AVCaptureResolvedPhotoSettings(uniqueID: s.uniqueID), error = AVError(.sessionNotRunning), sent = _Sent(d)
    DispatchQueue.main.async {
      let delegate = sent.value
      self.hand(AVCapturePhoto(), error, to: delegate)
      delegate.photoOutput(self, didFinishCaptureFor: settings, error: error)
    }
  }
  private func hand(_ photo: AVCapturePhoto, _ error: (any Error)?, to delegate: any AVCapturePhotoCaptureDelegate) {
    delegate.photoOutput(self, didFinishProcessingPhoto: photo, error: error)
  }
}
public struct AVVideoCodecType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let h264 = Self(rawValue: "avc1"), hevc = Self(rawValue: "hvc1"), jpeg = Self(rawValue: "jpeg"), hevcWithAlpha = Self(rawValue: "muxa"), proRes422 = Self(rawValue: "apcn"), proRes422HQ = Self(rawValue: "apch"), proRes422LT = Self(rawValue: "apcs"), proRes422Proxy = Self(rawValue: "apco"), proRes4444 = Self(rawValue: "ap4h") }
