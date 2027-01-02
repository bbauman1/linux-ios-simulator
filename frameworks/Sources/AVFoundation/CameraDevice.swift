import CoreMedia
import Dispatch
import Foundation
import UIKit

// What newer camera apps set and ask: exposure, focus, white balance, photo sizes, rotation, the controls beside the camera button.
// The stand-in camera keeps what an app sets and gives it back, but its picture doesn't change with exposure, focus or white balance.

/// How the phone is held
enum Held {
  private static let lock = NSLock()
  nonisolated(unsafe) private static var angle = 90, watches = false, asked: [() -> Void] = []
  /// The angle that shows the back camera's picture upright: 90 in portrait
  static var back: Int { lock.withLock { angle } }
  static func upright(_ d: AVCaptureDevice?) -> Int { let a = back; return d?.position == .front && a % 180 == 0 ? 180 - a : a }
  /// Calls `body` on the main thread after each turn.
  static func watch(_ body: (() -> Void)? = nil) {
    let first = lock.withLock { if let body { asked.append(body) }; defer { watches = true }; return !watches }
    guard first else { return }
    let start: @Sendable @MainActor () -> Void = {
      UIDevice.current.beginGeneratingDeviceOrientationNotifications()
      look()
      NotificationCenter.default.addObserver(forName: UIDevice.orientationDidChangeNotification, object: nil, queue: nil) { _ in MainActor.assumeIsolated { look() } }
    }
    if Thread.isMainThread { MainActor.assumeIsolated(start) } else { DispatchQueue.main.async(execute: start) }
  }
  @MainActor private static func look() {
    let new: Int? = switch UIDevice.current.orientation { case .portrait: 90; case .landscapeLeft: 0; case .landscapeRight: 180; case .portraitUpsideDown: 270; default: nil }
    let tell = lock.withLock { () -> [() -> Void] in
      guard let new, new != angle else { return [] }
      angle = new; return asked
    }
    tell.forEach { $0() }
  }
}

public enum AVCaptureColorSpace: Int, Sendable { case sRGB, P3_D65, HLG_BT2020, appleLog, appleLog2 }

final class CameraSettings: @unchecked Sendable {
  var bias: Float = 0, duration = CMTime(value: 1, timescale: 60), iso: Float = 100, longest = CMTime.invalid
  var lens: Float = 0.5, near = AVCaptureDevice.AutoFocusRangeRestriction.none, smooth = false, facesFocus = true, setsFacesFocus = true, facesExposure = true, setsFacesExposure = true
  var gains = AVCaptureDevice.WhiteBalanceGains(redGain: 2, greenGain: 1, blueGain: 1.8)
  var torch: Float = 0, hdr = false, setsHDR = true, toneMapping = false, lowLight = false, colors = AVCaptureColorSpace.sRGB, distortion = true
}

private func now() -> CMTime { CMClockGetTime(CMClockGetHostTimeClock()) }
/// Apple says when the first picture with the new setting was taken.
private func later(_ h: (@Sendable (CMTime) -> Void)?) { if let h { let t = now(); DispatchQueue.global().async { h(t) } } }

extension AVCaptureDevice {
  public static let subjectAreaDidChangeNotification = Notification.Name("AVCaptureDeviceSubjectAreaDidChangeNotification")

  // MARK: What it is
  public var modelID: String { sees ? "tapsim camera" : "tapsim microphone" }
  public var manufacturer: String { "tapsim" }
  public var isConnected: Bool { true }
  public var isSuspended: Bool { false }
  public var isContinuityCamera: Bool { false }
  public var activePrimaryConstituent: AVCaptureDevice? { nil }
  public var displayVideoZoomFactorMultiplier: CGFloat { 1 }
  public var isRampingVideoZoom: Bool { false }
  public var nominalFocalLengthIn35mmFilm: Float { sees ? 26 : 0 }
  public func supportsSessionPreset(_ p: AVCaptureSession.Preset) -> Bool { sees }
  public var isGeometricDistortionCorrectionSupported: Bool { false }
  public var isGeometricDistortionCorrectionEnabled: Bool { get { more.distortion } set { more.distortion = newValue } }
  public enum PrimaryConstituentDeviceSwitchingBehavior: Int, Sendable { case unsupported, auto, restricted, locked }
  public struct PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions: OptionSet, Sendable {
    public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let videoZoomChanged = Self(rawValue: 1), focusModeChanged = Self(rawValue: 2), exposureModeChanged = Self(rawValue: 4)
  }
  public var primaryConstituentDeviceSwitchingBehavior: PrimaryConstituentDeviceSwitchingBehavior { .unsupported }
  public var activePrimaryConstituentDeviceSwitchingBehavior: PrimaryConstituentDeviceSwitchingBehavior { .unsupported }
  public func setPrimaryConstituentDeviceSwitchingBehavior(_ b: PrimaryConstituentDeviceSwitchingBehavior, restrictedSwitchingBehaviorConditions c: PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions) {}

  // MARK: Exposure
  public static let autoExposureDuration = CMTime.invalid, autoISO: Float = 0, currentExposureTargetBias = Float.greatestFiniteMagnitude, currentLensAperture: Float = 0
  public static var currentExposureDuration: CMTime { .invalid }
  public static var currentISO: Float { .greatestFiniteMagnitude }
  public var exposureDuration: CMTime { more.duration }
  public var iso: Float { more.iso }
  public var lensAperture: Float { sees ? 1.6 : 0 }
  public var isAdjustingExposure: Bool { false }
  public var activeMaxExposureDuration: CMTime { get { more.longest.isValid ? more.longest : activeFormat.maxExposureDuration } set { more.longest = newValue } }
  @preconcurrency public func setExposureTargetBias(_ b: Float, completionHandler h: (@Sendable (CMTime) -> Void)? = nil) {
    if b != Self.currentExposureTargetBias { more.bias = min(maxExposureTargetBias, max(minExposureTargetBias, b)); changed() }
    later(h)
  }
  @preconcurrency public func setExposureModeCustom(duration d: CMTime, iso: Float, completionHandler h: (@Sendable (CMTime) -> Void)? = nil) {
    if d.isNumeric { more.duration = d }
    if iso != Self.currentISO, iso > 0 { more.iso = iso }
    exposureMode = .custom; changed(); later(h)
  }
  public var isFaceDrivenAutoExposureEnabled: Bool { get { more.facesExposure } set { more.facesExposure = newValue } }
  public var automaticallyAdjustsFaceDrivenAutoExposureEnabled: Bool { get { more.setsFacesExposure } set { more.setsFacesExposure = newValue } }

  // MARK: Focus
  public enum AutoFocusRangeRestriction: Int, Sendable { case none, near, far }
  public static let currentLensPosition = Float.greatestFiniteMagnitude
  public var lensPosition: Float { more.lens }
  public var isAdjustingFocus: Bool { false }
  public var isLockingFocusWithCustomLensPositionSupported: Bool { sees }
  @preconcurrency public func setFocusModeLocked(lensPosition p: Float, completionHandler h: (@Sendable (CMTime) -> Void)? = nil) {
    if p != Self.currentLensPosition { more.lens = min(1, max(0, p)) }
    focusMode = .locked; changed(); later(h)
  }
  public var isSmoothAutoFocusSupported: Bool { sees }
  public var isSmoothAutoFocusEnabled: Bool { get { more.smooth } set { more.smooth = newValue } }
  public var isFaceDrivenAutoFocusEnabled: Bool { get { more.facesFocus } set { more.facesFocus = newValue } }
  public var automaticallyAdjustsFaceDrivenAutoFocusEnabled: Bool { get { more.setsFacesFocus } set { more.setsFacesFocus = newValue } }
  public var isAutoFocusRangeRestrictionSupported: Bool { sees }
  public var autoFocusRangeRestriction: AutoFocusRangeRestriction { get { more.near } set { more.near = newValue } }

  // MARK: White balance
  public struct WhiteBalanceGains: Sendable {
    public var redGain: Float, greenGain: Float, blueGain: Float
    public init() { self.init(redGain: 0, greenGain: 0, blueGain: 0) }
    public init(redGain: Float, greenGain: Float, blueGain: Float) { self.redGain = redGain; self.greenGain = greenGain; self.blueGain = blueGain }
  }
  public struct WhiteBalanceChromaticityValues: Sendable {
    public var x: Float, y: Float
    public init() { self.init(x: 0, y: 0) }
    public init(x: Float, y: Float) { self.x = x; self.y = y }
  }
  public struct WhiteBalanceTemperatureAndTintValues: Sendable {
    public var temperature: Float, tint: Float
    public init() { self.init(temperature: 0, tint: 0) }
    public init(temperature: Float, tint: Float) { self.temperature = temperature; self.tint = tint }
  }
  public static let currentWhiteBalanceGains = WhiteBalanceGains(redGain: .greatestFiniteMagnitude, greenGain: .greatestFiniteMagnitude, blueGain: .greatestFiniteMagnitude)
  public var maxWhiteBalanceGain: Float { sees ? 4 : 0 }
  public var isAdjustingWhiteBalance: Bool { false }
  public func isWhiteBalanceModeSupported(_ m: WhiteBalanceMode) -> Bool { sees }
  public var isLockingWhiteBalanceWithCustomDeviceGainsSupported: Bool { sees }
  public var deviceWhiteBalanceGains: WhiteBalanceGains { more.gains }
  public var grayWorldDeviceWhiteBalanceGains: WhiteBalanceGains { WhiteBalanceGains(redGain: 2, greenGain: 1, blueGain: 1.8) }
  @preconcurrency public func setWhiteBalanceModeLocked(with g: WhiteBalanceGains, completionHandler h: (@Sendable (CMTime) -> Void)? = nil) {
    if g.redGain != .greatestFiniteMagnitude { more.gains = g }
    whiteBalanceMode = .locked; changed(); later(h)
  }
  public func chromaticityValues(for g: WhiteBalanceGains) -> WhiteBalanceChromaticityValues { let (x, y) = White.xy(g); return .init(x: Float(x), y: Float(y)) }
  public func temperatureAndTintValues(for g: WhiteBalanceGains) -> WhiteBalanceTemperatureAndTintValues { let (x, y) = White.xy(g), (t, n) = White.temperature(x, y); return .init(temperature: Float(t), tint: Float(n)) }
  public func deviceWhiteBalanceGains(for c: WhiteBalanceChromaticityValues) -> WhiteBalanceGains { White.gains(Double(c.x), Double(c.y)) }
  public func deviceWhiteBalanceGains(for t: WhiteBalanceTemperatureAndTintValues) -> WhiteBalanceGains { let (x, y) = White.xy(Double(t.temperature), Double(t.tint)); return White.gains(x, y) }

  // MARK: Light and colors
  public static let maxAvailableTorchLevel: Float = 1
  public var isTorchActive: Bool { torchMode == .on }
  public var torchLevel: Float { torchMode == .on ? (more.torch > 0 ? more.torch : 1) : 0 }
  public func setTorchModeOn(level: Float) throws {
    guard hasTorch else { throw AVError(.torchLevelUnavailable) }
    more.torch = min(1, level); torchMode = .on; changed()
  }
  public func isFlashModeSupported(_ m: FlashMode) -> Bool { hasFlash || m == .off && sees }
  public var isLowLightBoostSupported: Bool { false }
  public var isLowLightBoostEnabled: Bool { false }
  public var automaticallyEnablesLowLightBoostWhenAvailable: Bool { get { more.lowLight } set { more.lowLight = newValue } }
  public var automaticallyAdjustsVideoHDREnabled: Bool { get { more.setsHDR } set { more.setsHDR = newValue } }
  public var isVideoHDREnabled: Bool { get { more.hdr } set { more.hdr = newValue } }
  public var isGlobalToneMappingEnabled: Bool { get { more.toneMapping } set { more.toneMapping = newValue } }
  public var activeColorSpace: AVCaptureColorSpace { get { more.colors } set { more.colors = newValue } }

  // MARK: The system's effects, which the person turns on in Control Center: none here
  public enum CenterStageControlMode: Int, Sendable { case user, app, cooperative }
  public enum MicrophoneMode: Int, Sendable { case standard, wideSpectrum, voiceIsolation }
  public enum SystemUserInterface: Int, Sendable { case videoEffects = 1, microphoneModes }
  nonisolated(unsafe) public static var isCenterStageEnabled = false, centerStageControlMode = CenterStageControlMode.user
  public var isCenterStageActive: Bool { false }
  public static var isStudioLightEnabled: Bool { false }
  public var isStudioLightActive: Bool { false }
  public static var isPortraitEffectEnabled: Bool { false }
  public var isPortraitEffectActive: Bool { false }
  public static var isBackgroundReplacementEnabled: Bool { false }
  public var isBackgroundReplacementActive: Bool { false }
  public static var preferredMicrophoneMode: MicrophoneMode { .standard }
  public static var activeMicrophoneMode: MicrophoneMode { .standard }
  public static func showSystemUserInterface(_ i: SystemUserInterface) {}
  public static var reactionEffectsEnabled: Bool { false }
  public static var reactionEffectGesturesEnabled: Bool { false }
  public var canPerformReactionEffects: Bool { false }
  public var availableReactionTypes: Set<AVCaptureReactionType> { [] }
  public func performEffect(for t: AVCaptureReactionType) {}

  public final class SystemPressureState: NSObject, @unchecked Sendable {
    public struct Level: RawRepresentable, Hashable, Sendable {
      public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
      public static let nominal = Self(rawValue: "AVCaptureSystemPressureLevelNominal"), fair = Self(rawValue: "AVCaptureSystemPressureLevelFair"), serious = Self(rawValue: "AVCaptureSystemPressureLevelSerious"), critical = Self(rawValue: "AVCaptureSystemPressureLevelCritical"), shutdown = Self(rawValue: "AVCaptureSystemPressureLevelShutdown")
    }
    public struct Factors: OptionSet, Sendable {
      public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
      public static let systemTemperature = Self(rawValue: 1), peakPower = Self(rawValue: 2), depthModuleTemperature = Self(rawValue: 4)
    }
    public var level: Level { .nominal }
    public var factors: Factors { [] }
  }
  public var systemPressureState: SystemPressureState { SystemPressureState() }

  /// Says how to turn the picture so that the horizon is level, as the phone is held now. For watching with observe(_:).
  public final class RotationCoordinator: _AVObject, @unchecked Sendable {
    public private(set) weak var device: AVCaptureDevice?
    public private(set) weak var previewLayer: CALayer?
    public init(device: AVCaptureDevice, previewLayer: CALayer?) {
      self.device = device; self.previewLayer = previewLayer; super.init()
      Held.watch { [weak self] in self?.changed() }
    }
    public var videoRotationAngleForHorizonLevelCapture: CGFloat { CGFloat(Held.upright(device)) }
    /// 0 without a preview layer, as nothing is to be turned then
    public var videoRotationAngleForHorizonLevelPreview: CGFloat { previewLayer == nil ? 0 : CGFloat(Held.upright(device)) }
  }
}

/// From light to gains and back, for a camera that sees like sRGB
private enum White {
  static func xy(_ g: AVCaptureDevice.WhiteBalanceGains) -> (Double, Double) {
    let r = 1 / Double(max(g.redGain, 1e-3)), n = 1 / Double(max(g.greenGain, 1e-3)), b = 1 / Double(max(g.blueGain, 1e-3))
    let X = 0.4124564 * r + 0.3575761 * n + 0.1804375 * b, Y = 0.2126729 * r + 0.7151522 * n + 0.0721750 * b, Z = 0.0193339 * r + 0.1191920 * n + 0.9503041 * b
    return (X / (X + Y + Z), Y / (X + Y + Z))
  }
  static func gains(_ x: Double, _ y: Double) -> AVCaptureDevice.WhiteBalanceGains {
    let X = x / max(y, 1e-6), Z = (1 - x - y) / max(y, 1e-6)
    let r = max(3.2404542 * X - 1.5371385 - 0.4985314 * Z, 0.01), n = max(-0.9692660 * X + 1.8760108 + 0.0415560 * Z, 0.01), b = max(0.0556434 * X - 0.2040259 + 1.0572252 * Z, 0.01), top = max(r, n, b)
    return .init(redGain: Float(top / r), greenGain: Float(top / n), blueGain: Float(top / b))
  }
  /// The color of a glowing body, as u and v of CIE 1960 (Krystek's approximation)
  private static func glow(_ t: Double) -> (Double, Double) {
    ((0.860117757 + 1.54118254e-4 * t + 1.28641212e-7 * t * t) / (1 + 8.42420235e-4 * t + 7.08145163e-7 * t * t),
     (0.317398726 + 4.22806245e-5 * t + 4.20481691e-8 * t * t) / (1 - 2.89741816e-5 * t + 1.61456053e-7 * t * t))
  }
  /// Across the line of glowing bodies
  private static func across(_ t: Double) -> (Double, Double) {
    let a = glow(t * 0.999), b = glow(t * 1.001), d = (b.0 - a.0, b.1 - a.1), l = (d.0 * d.0 + d.1 * d.1).squareRoot()
    return (-d.1 / l, d.0 / l)
  }
  private static let scale = 3000.0
  static func xy(_ t: Double, _ tint: Double) -> (Double, Double) {
    let t = min(25000, max(1500, t)), g = glow(t), n = across(t), u = g.0 + n.0 * tint / scale, v = g.1 + n.1 * tint / scale, d = 2 * u - 8 * v + 4
    return (3 * u / d, 2 * v / d)
  }
  static func temperature(_ x: Double, _ y: Double) -> (Double, Double) {
    let d = -2 * x + 12 * y + 3, u = 4 * x / d, v = 6 * y / d
    // the nearest point of the line, looking along the reciprocal temperature
    func far(_ m: Double) -> Double { let g = glow(1e6 / m); return (g.0 - u) * (g.0 - u) + (g.1 - v) * (g.1 - v) }
    var best = 40.0
    for m in stride(from: 40.0, through: 666, by: 5) where far(m) < far(best) { best = m }
    var a = max(40, best - 5), b = min(666, best + 5)
    for _ in 0..<40 { let p = a + (b - a) / 3, q = b - (b - a) / 3; if far(p) < far(q) { b = q } else { a = p } }
    let t = 2e6 / (a + b), g = glow(t), n = across(t)
    return (t, ((u - g.0) * n.0 + (v - g.1) * n.1) * scale)
  }
}

extension AVCaptureDevice.Format {
  public enum AutoFocusSystem: Int, Sendable { case none, contrastDetection, phaseDetection }
  public var mediaType: AVMediaType { .video }
  /// The picture's own size and the whole sensor's
  public var supportedMaxPhotoDimensions: [CMVideoDimensions] {
    guard isReal else { return [] }
    let own = CMVideoDimensions(width: size.0, height: size.1), all = CMVideoDimensions(width: 4032, height: 4032 * size.1 / size.0)
    return own.width == all.width ? [own] : [own, all]
  }
  public var isHighPhotoQualitySupported: Bool { isReal }
  public var isHighestPhotoQualitySupported: Bool { isReal }
  public var minExposureDuration: CMTime { isReal ? CMTime(value: 1, timescale: 24000) : .invalid }
  public var maxExposureDuration: CMTime { isReal ? CMTime(value: 1, timescale: 1) : .invalid }
  public var supportedColorSpaces: [AVCaptureColorSpace] { isReal ? [.sRGB, .P3_D65] : [] }
  public var isVideoHDRSupported: Bool { false }
  public var isVideoBinned: Bool { false }
  public var isMultiCamSupported: Bool { false }
  public var isGlobalToneMappingSupported: Bool { false }
  public var isCenterStageSupported: Bool { false }
  public var isPortraitEffectSupported: Bool { false }
  public var isStudioLightSupported: Bool { false }
  public var isBackgroundReplacementSupported: Bool { false }
  public var isSpatialVideoCaptureSupported: Bool { false }
  public var isAutoVideoFrameRateSupported: Bool { false }
  public var reactionEffectsSupported: Bool { false }
  public var autoFocusSystem: AutoFocusSystem { isReal ? .phaseDetection : .none }
  public var videoZoomFactorUpscaleThreshold: CGFloat { isReal ? 2 : 1 }
  public var secondaryNativeResolutionZoomFactors: [CGFloat] { [] }
  public var systemRecommendedVideoZoomRange: ClosedRange<CGFloat>? { isReal ? 1...10 : nil }
  public var systemRecommendedExposureBiasRange: ClosedRange<Float>? { isReal ? -2...2 : nil }
  public var geometricDistortionCorrectedVideoFieldOfView: Float { videoFieldOfView }
  public var supportedDepthDataFormats: [AVCaptureDevice.Format] { [] }
  public func isVideoStabilizationModeSupported(_ m: AVCaptureVideoStabilizationMode) -> Bool { m == .off }
}

public struct AVCaptureReactionType: RawRepresentable, Hashable, Sendable {
  public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let thumbsUp = Self(rawValue: "ReactionThumbsUp"), thumbsDown = Self(rawValue: "ReactionThumbsDown"), balloons = Self(rawValue: "ReactionBalloons"), heart = Self(rawValue: "ReactionHeart"), fireworks = Self(rawValue: "ReactionFireworks"), rain = Self(rawValue: "ReactionRain"), confetti = Self(rawValue: "ReactionConfetti"), lasers = Self(rawValue: "ReactionLasers")
  public var systemImageName: String {
    switch self { case .thumbsUp: "hand.thumbsup.fill"; case .thumbsDown: "hand.thumbsdown.fill"; case .balloons: "balloon.2.fill"; case .heart: "heart.fill"; case .fireworks: "fireworks"; case .rain: "cloud.rain.fill"; case .confetti: "party.popper.fill"; default: "laser.burst" }
  }
}

// MARK: Photos

final class PhotoSettings: @unchecked Sendable {
  var size = CMVideoDimensions(), quality = AVCapturePhotoOutput.QualityPrioritization.balanced, redEye = false, preview: [String: Any]?, thumbnail: [String: Any]?, metadata: [String: Any] = [:]
  var movie: URL?, movieCodec = AVVideoCodecType.h264, quiet = false, depth = false, embedsDepth = true, matte = false, embedsMatte = true, fusion = true, distortion = false, stable = true, file: AVFileType?
}
extension AVCapturePhotoSettings {
  public convenience init(from s: AVCapturePhotoSettings) {
    self.init(format: s.format); flashMode = s.flashMode; isHighResolutionPhotoEnabled = s.isHighResolutionPhotoEnabled
    let a = more, b = s.more
    a.size = b.size; a.quality = b.quality; a.redEye = b.redEye; a.preview = b.preview; a.thumbnail = b.thumbnail; a.metadata = b.metadata
    a.quiet = b.quiet; a.depth = b.depth; a.embedsDepth = b.embedsDepth; a.matte = b.matte; a.embedsMatte = b.embedsMatte; a.fusion = b.fusion; a.distortion = b.distortion; a.stable = b.stable; a.file = b.file
  }
  /// There are no raw pictures: availableRawPhotoPixelFormatTypes is empty.
  public convenience init(rawPixelFormatType: OSType, processedFormat: [String: Any]? = nil) { self.init(format: processedFormat) }
  public convenience init(rawPixelFormatType: OSType, rawFileType: AVFileType?, processedFormat: [String: Any]?, processedFileType: AVFileType?) { self.init(format: processedFormat); more.file = processedFileType }
  public var processedFileType: AVFileType? { more.file }
  public var rawFileType: AVFileType? { nil }
  public var rawPhotoPixelFormatType: OSType { 0 }
  public var maxPhotoDimensions: CMVideoDimensions { get { more.size } set { more.size = newValue } }
  public var photoQualityPrioritization: AVCapturePhotoOutput.QualityPrioritization { get { more.quality } set { more.quality = newValue } }
  public var isAutoRedEyeReductionEnabled: Bool { get { more.redEye } set { more.redEye = newValue } }
  public var isAutoStillImageStabilizationEnabled: Bool { get { more.stable } set { more.stable = newValue } }
  public var isAutoVirtualDeviceFusionEnabled: Bool { get { more.fusion } set { more.fusion = newValue } }
  public var isAutoDualCameraFusionEnabled: Bool { get { more.fusion } set { more.fusion = newValue } }
  public var isAutoContentAwareDistortionCorrectionEnabled: Bool { get { more.distortion } set { more.distortion = newValue } }
  public var isShutterSoundSuppressionEnabled: Bool { get { more.quiet } set { more.quiet = newValue } }
  public var availablePreviewPhotoPixelFormatTypes: [OSType] { [kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_32BGRA] }
  /// The same as numbers, as Objective-C has it.
  public var __availablePreviewPhotoPixelFormatTypes: [NSNumber] { availablePreviewPhotoPixelFormatTypes.map { NSNumber(value: $0) } }
  public var previewPhotoFormat: [String: Any]? { get { more.preview } set { more.preview = newValue } }
  public var availableEmbeddedThumbnailPhotoCodecTypes: [AVVideoCodecType] { [.jpeg] }
  public var embeddedThumbnailPhotoFormat: [String: Any]? { get { more.thumbnail } set { more.thumbnail = newValue } }
  public var metadata: [String: Any] { get { more.metadata } set { more.metadata = newValue } }
  public var livePhotoMovieFileURL: URL? { get { more.movie } set { more.movie = newValue } }
  public var livePhotoVideoCodecType: AVVideoCodecType { get { more.movieCodec } set { more.movieCodec = newValue } }
  public var isDepthDataDeliveryEnabled: Bool { get { more.depth } set { more.depth = newValue } }
  public var embedsDepthDataInPhoto: Bool { get { more.embedsDepth } set { more.embedsDepth = newValue } }
  public var isPortraitEffectsMatteDeliveryEnabled: Bool { get { more.matte } set { more.matte = newValue } }
  public var embedsPortraitEffectsMatteInPhoto: Bool { get { more.embedsMatte } set { more.embedsMatte = newValue } }
}

final class PhotoOutputSettings: @unchecked Sendable {
  var size = CMVideoDimensions(), quality = AVCapturePhotoOutput.QualityPrioritization.balanced, taking = 0, watchers: [_Weak<AVCapturePhotoOutputReadinessCoordinator>] = [], monitored: AVCapturePhotoSettings?
  var zero = false, responsive = false, fast = false, depth = false, suspended = false
  let lock = NSLock()
}
struct _Weak<T: AnyObject>: @unchecked Sendable { weak var value: T?; init(_ v: T) { value = v } }

extension AVCapturePhotoOutput {
  public enum QualityPrioritization: Int, Sendable { case speed = 1, balanced, quality }
  public enum CaptureReadiness: Int, Sendable { case sessionNotRunning, ready, notReadyMomentarily, notReadyWaitingForCapture, notReadyWaitingForProcessing }
  /// How large a photo gets: as large as the settings allow
  func photoSize(_ s: AVCapturePhotoSettings, _ session: AVCaptureSession) -> (Int, Int) {
    let whole = (4032, 3024), limit = s.more.size.width > 0 ? s.more.size : more.size
    if session.sessionPreset == .photo, limit.width == 0 || limit.width >= 4032 { return whole }
    if limit.width > 0, limit.height > 0 { return (Int(min(4032, limit.width)) / 2 * 2, Int(min(4032, limit.width) * limit.height / limit.width) / 2 * 2) }
    return session.sensor
  }
  public var maxPhotoDimensions: CMVideoDimensions { get { more.size } set { more.size = newValue } }
  public var maxPhotoQualityPrioritization: QualityPrioritization { get { more.quality } set { more.quality = newValue } }
  public var availablePhotoPixelFormatTypes: [OSType] { made == nil ? [] : [kCVPixelFormatType_420YpCbCr8BiPlanarFullRange, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, kCVPixelFormatType_32BGRA] }
  public var availableRawPhotoPixelFormatTypes: [OSType] { [] }
  public var availablePhotoFileTypes: [AVFileType] { made == nil ? [] : [.heic, .jpg] }
  public var availableRawPhotoFileTypes: [AVFileType] { [] }
  public func supportedPhotoCodecTypes(for t: AVFileType) -> [AVVideoCodecType] { t == .heic ? [.hevc] : t == .jpg ? [.jpeg] : [] }
  public func supportedPhotoPixelFormatTypes(for t: AVFileType) -> [OSType] { t == .heic || t == .jpg ? availablePhotoPixelFormatTypes : [] }
  public static func isAppleProRAWPixelFormat(_ t: OSType) -> Bool { false }
  public static func isBayerRAWPixelFormat(_ t: OSType) -> Bool { false }
  public var isAppleProRAWSupported: Bool { false }
  public var isAppleProRAWEnabled: Bool { get { false } set {} }
  public var isZeroShutterLagSupported: Bool { made != nil }
  public var isZeroShutterLagEnabled: Bool { get { more.zero } set { more.zero = newValue } }
  public var isResponsiveCaptureSupported: Bool { made != nil }
  public var isResponsiveCaptureEnabled: Bool { get { more.responsive } set { more.responsive = newValue } }
  public var isFastCapturePrioritizationSupported: Bool { made != nil }
  public var isFastCapturePrioritizationEnabled: Bool { get { more.fast } set { more.fast = newValue } }
  public var isAutoDeferredPhotoDeliverySupported: Bool { false }
  public var isAutoDeferredPhotoDeliveryEnabled: Bool { get { false } set {} }
  public var isLivePhotoCaptureSuspended: Bool { get { more.suspended } set { more.suspended = newValue } }
  public var availableLivePhotoVideoCodecTypes: [AVVideoCodecType] { [] }
  public var isDepthDataDeliverySupported: Bool { false }
  public var isDepthDataDeliveryEnabled: Bool { get { more.depth } set { more.depth = newValue && isDepthDataDeliverySupported } }
  public var isPortraitEffectsMatteDeliverySupported: Bool { false }
  public var isPortraitEffectsMatteDeliveryEnabled: Bool { get { false } set {} }
  public var isVirtualDeviceFusionSupported: Bool { false }
  public var isVirtualDeviceConstituentPhotoDeliverySupported: Bool { false }
  public var isVirtualDeviceConstituentPhotoDeliveryEnabled: Bool { get { false } set {} }
  public var isCameraCalibrationDataDeliverySupported: Bool { false }
  public var isContentAwareDistortionCorrectionSupported: Bool { false }
  public var isContentAwareDistortionCorrectionEnabled: Bool { get { false } set {} }
  public var isStillImageStabilizationSupported: Bool { false }
  public var isAutoRedEyeReductionSupported: Bool { false }
  public var isShutterSoundSuppressionSupported: Bool { false }
  public var isConstantColorSupported: Bool { false }
  public var isFlashScene: Bool { false }
  public var maxBracketedCapturePhotoCount: Int { made == nil ? 0 : 3 }
  public var photoSettingsForSceneMonitoring: AVCapturePhotoSettings? { get { more.monitored } set { more.monitored = newValue } }
  public var captureReadiness: CaptureReadiness { session?.isRunning != true ? .sessionNotRunning : more.lock.withLock { more.taking } > 0 ? .notReadyWaitingForCapture : .ready }
  /// Counts the photos on their way and tells those who wait for the next one.
  func taking(_ by: Int) {
    let all = more.lock.withLock { () -> [AVCapturePhotoOutputReadinessCoordinator] in more.taking += by; more.watchers.removeAll { $0.value == nil }; return more.watchers.compactMap(\.value) }
    all.forEach { $0.tell() }
  }
}
extension AVCaptureResolvedPhotoSettings {
  public var isRedEyeReductionEnabled: Bool { false }
  public var isStillImageStabilizationEnabled: Bool { false }
  public var isVirtualDeviceFusionEnabled: Bool { false }
  public var isFastCapturePrioritizationEnabled: Bool { false }
  public var rawPhotoDimensions: CMVideoDimensions { CMVideoDimensions() }
  public var previewDimensions: CMVideoDimensions { CMVideoDimensions() }
  public var embeddedThumbnailDimensions: CMVideoDimensions { CMVideoDimensions() }
  public var livePhotoMovieDimensions: CMVideoDimensions { _simKept(self, "film") ?? CMVideoDimensions() }
  public var deferredPhotoProxyDimensions: CMVideoDimensions { CMVideoDimensions() }
  public var photoProcessingTimeRange: CMTimeRange { CMTimeRange(start: .zero, duration: CMTime(value: 1, timescale: 2)) }
}

public protocol AVCapturePhotoOutputReadinessCoordinatorDelegate: NSObjectProtocol {
  func readinessCoordinator(_ coordinator: AVCapturePhotoOutputReadinessCoordinator, captureReadinessDidChange captureReadiness: AVCapturePhotoOutput.CaptureReadiness)
}
extension AVCapturePhotoOutputReadinessCoordinatorDelegate {
  public func readinessCoordinator(_ coordinator: AVCapturePhotoOutputReadinessCoordinator, captureReadinessDidChange captureReadiness: AVCapturePhotoOutput.CaptureReadiness) {}
}
/// Tells on the main thread whether the button for the next photo may be used.
public final class AVCapturePhotoOutputReadinessCoordinator: _AVObject, @unchecked Sendable {
  private weak var output: AVCapturePhotoOutput?
  public weak var delegate: (any AVCapturePhotoOutputReadinessCoordinatorDelegate)?
  private var last: AVCapturePhotoOutput.CaptureReadiness?
  public init(photoOutput: AVCapturePhotoOutput) {
    output = photoOutput; super.init()
    photoOutput.more.lock.withLock { photoOutput.more.watchers.append(_Weak(self)) }
    tell()
  }
  public var captureReadiness: AVCapturePhotoOutput.CaptureReadiness { output?.captureReadiness ?? .sessionNotRunning }
  public func startTrackingCaptureRequest(using settings: AVCapturePhotoSettings) {}
  public func stopTrackingCaptureRequest(using settingsUniqueID: Int64) {}
  func tell() {
    DispatchQueue.main.async { [weak self] in
      guard let self, last != captureReadiness else { return }
      last = captureReadiness; changed(); delegate?.readinessCoordinator(self, captureReadinessDidChange: captureReadiness)
    }
  }
}

/// Several photos with other exposures, one after the other
open class AVCapturePhotoBracketSettings: AVCapturePhotoSettings, @unchecked Sendable {
  open private(set) var bracketedSettings: [AVCaptureBracketedStillImageSettings] = []
  open var isLensStabilizationEnabled = false
  public convenience init(rawPixelFormatType: OSType, processedFormat: [String: Any]?, bracketedSettings: [AVCaptureBracketedStillImageSettings]) { self.init(format: processedFormat); self.bracketedSettings = bracketedSettings }
  public convenience init(rawPixelFormatType: OSType, rawFileType: AVFileType?, processedFormat: [String: Any]?, processedFileType: AVFileType?, bracketedSettings: [AVCaptureBracketedStillImageSettings]) {
    self.init(format: processedFormat); self.bracketedSettings = bracketedSettings; more.file = processedFileType
  }
}

// MARK: The controls beside the camera button, which these iPhones don't have

/// Something that the person changes with the camera button of newer iPhones. `supportsControls` says that there is none here.
open class AVCaptureControl: _AVObject, @unchecked Sendable { open var isEnabled = true; override init() { super.init() } }
public final class AVCaptureSlider: AVCaptureControl, @unchecked Sendable {
  public let localizedTitle: String, symbolName: String
  private let range: ClosedRange<Float>
  public var value: Float { didSet { precondition(range.contains(value), "The value is outside of the slider's range") } }
  public var prominentValues: [Float] = [], localizedValueFormat: String?
  #if !SIM_OBJC_RUNTIME  // there every object has it
  public var accessibilityIdentifier: String?
  #endif
  public init(_ title: String, symbolName: String, in range: ClosedRange<Float>) { localizedTitle = title; self.symbolName = symbolName; self.range = range; value = range.lowerBound; super.init() }
  public convenience init(_ title: String, symbolName: String, in range: ClosedRange<Float>, step: Float) { self.init(title, symbolName: symbolName, in: range) }
  public convenience init(_ title: String, symbolName: String, values: [Float]) { self.init(title, symbolName: symbolName, in: (values.min() ?? 0)...(values.max() ?? 0)); if let v = values.first { value = v } }
  public func setActionQueue(_ q: DispatchQueue, action: @escaping (Float) -> Void) {}
}
public final class AVCaptureIndexPicker: AVCaptureControl, @unchecked Sendable {
  public let localizedTitle: String, symbolName: String, numberOfIndexes: Int, localizedIndexTitles: [String]
  public var selectedIndex = 0
  #if !SIM_OBJC_RUNTIME  // there every object has it
  public var accessibilityIdentifier: String?
  #endif
  private init(_ t: String, _ s: String, _ n: Int, _ all: [String]) { localizedTitle = t; symbolName = s; numberOfIndexes = n; localizedIndexTitles = all; super.init() }
  public convenience init(_ title: String, symbolName: String, numberOfIndexes n: Int) { self.init(title, symbolName, n, []) }
  public convenience init(_ title: String, symbolName: String, numberOfIndexes n: Int, localizedTitleTransform: @escaping (Int) -> String) { self.init(title, symbolName, n, (0..<n).map(localizedTitleTransform)) }
  public convenience init(_ title: String, symbolName: String, localizedIndexTitles: [String]) { self.init(title, symbolName, localizedIndexTitles.count, localizedIndexTitles) }
  public func setActionQueue(_ q: DispatchQueue, action: @escaping (Int) -> Void) {}
}
public final class AVCaptureSystemZoomSlider: AVCaptureControl, @unchecked Sendable {
  public init(device: AVCaptureDevice) { super.init() }
  public init(device: AVCaptureDevice, action: @escaping @MainActor (CGFloat) -> Void) { super.init() }
}
public final class AVCaptureSystemExposureBiasSlider: AVCaptureControl, @unchecked Sendable {
  public init(device: AVCaptureDevice) { super.init() }
  public init(device: AVCaptureDevice, action: @escaping @MainActor (Float) -> Void) { super.init() }
}
public protocol AVCaptureSessionControlsDelegate: NSObjectProtocol {
  func sessionControlsDidBecomeActive(_ session: AVCaptureSession)
  func sessionControlsWillEnterFullscreenAppearance(_ session: AVCaptureSession)
  func sessionControlsWillExitFullscreenAppearance(_ session: AVCaptureSession)
  func sessionControlsDidBecomeInactive(_ session: AVCaptureSession)
}

final class SessionSettings: @unchecked Sendable { weak var delegate: (any AVCaptureSessionControlsDelegate)?; var queue: DispatchQueue?, multitasking = false, own = true, wide = true, mixes = false }
extension AVCaptureSession {
  public var supportsControls: Bool { false }
  public var maxControlsCount: Int { 0 }
  public var controls: [AVCaptureControl] { [] }
  public func canAddControl(_ c: AVCaptureControl) -> Bool { false }
  public func addControl(_ c: AVCaptureControl) {}
  public func removeControl(_ c: AVCaptureControl) {}
  public func setControlsDelegate(_ d: (any AVCaptureSessionControlsDelegate)?, queue: DispatchQueue?) { more.delegate = d; more.queue = queue }
  public var controlsDelegate: (any AVCaptureSessionControlsDelegate)? { more.delegate }
  public var controlsDelegateCallbackQueue: DispatchQueue? { more.queue }
  public var isInterrupted: Bool { false }
  public var synchronizationClock: CMClock? { CMClockGetHostTimeClock() }
  public var isMultitaskingCameraAccessSupported: Bool { false }
  public var isMultitaskingCameraAccessEnabled: Bool { get { more.multitasking } set { more.multitasking = newValue && isMultitaskingCameraAccessSupported } }
  public var usesApplicationAudioSession: Bool { get { more.own } set { more.own = newValue } }
  public var configuresApplicationAudioSessionToMixWithOthers: Bool { get { more.mixes } set { more.mixes = newValue } }
  public var automaticallyConfiguresCaptureDeviceForWideColor: Bool { get { more.wide } set { more.wide = newValue } }
}
