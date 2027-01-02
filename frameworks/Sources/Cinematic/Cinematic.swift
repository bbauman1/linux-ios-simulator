// The names of Apple's Cinematic, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import CoreVideo
import CoreMedia
import AVFoundation
import Metal
import Contacts

func _missing<T>(_ what: String = #function) -> T { fatalError("Cinematic: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class CNScript: NSObject, @unchecked Sendable {
  open var addedDetectionTracks: [CNDetectionTrack] = []
  open var fNumber: Float = 0
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  public convenience init(asset: AVAsset, changes: CNScript.Changes? = nil, progress: Progress? = nil) async throws { self.init() }
  open func addDetectionTrack(_ a: CNDetectionTrack) -> CNDetectionID { _missing("addDetectionTrack") }
  open func addUserDecision(_ a: CNDecision) -> Bool { false }
  open func baseDecisions(in a: CMTimeRange) -> [CNDecision] { [] }
  open func changes() -> CNScript.Changes { CNScript.Changes() }
  open func changes(trimmedBy: CMTimeRange) -> CNScript.Changes { CNScript.Changes() }
  open func decision(after: CMTime) -> CNDecision? { nil }
  open func decision(at: CMTime, tolerance: CMTime) -> CNDecision? { nil }
  open func decision(before: CMTime) -> CNDecision? { nil }
  open func decisions(in a: CMTimeRange) -> [CNDecision] { [] }
  open func detectionTrack(for a: CNDecision) -> CNDetectionTrack? { nil }
  open func detectionTrack(for a: CNDetectionID) -> CNDetectionTrack? { nil }
  open func frame(at: CMTime, tolerance: CMTime) -> CNScript.Frame? { nil }
  open func frames(in a: CMTimeRange) -> [CNScript.Frame] { [] }
  open func primaryDecision(at: CMTime) -> CNDecision? { nil }
  open func reload(changes: CNScript.Changes? = nil) {  }
  open func removeAllUserDecisions() {  }
  open func removeDetectionTrack(_ a: CNDetectionTrack) -> Bool { false }
  open func removeUserDecision(_ a: CNDecision) -> Bool { false }
  open func secondaryDecision(at: CMTime) -> CNDecision? { nil }
  open func timeRangeOfTransition(after: CNDecision) -> CMTimeRange { CMTimeRange(start: .zero, duration: .zero) }
  open func timeRangeOfTransition(before: CNDecision) -> CMTimeRange { CMTimeRange(start: .zero, duration: .zero) }
  open func userDecisions(in a: CMTimeRange) -> [CNDecision] { [] }
}
extension CNScript { public struct Changes: @unchecked Sendable {
  public var addedDetectionTracks: [CNDetectionTrack] = []
  public var dataRepresentation: Data = Data()
  public var fNumber: Float = 0
  public var userDecisions: [CNDecision] = []
  public init?(dataRepresentation: Data) { self.dataRepresentation = dataRepresentation }
  init() {}
} }
extension CNScript { public struct Frame: @unchecked Sendable {
  public var allDetections: [CNDetection] = []
  private var _focusDetection: CNDetection?; public var focusDetection: CNDetection { get { _focusDetection ?? CNDetection() } set { _focusDetection = newValue } }
  public var focusDisparity: Float = 0
  public var time: CMTime = .invalid
  init() {}
  public func bestDetection(for a: CNDetectionGroupID) -> CNDetection? { nil }
  public func detection(for a: CNDetectionID) -> CNDetection? { nil }
} }
open class CNAssetInfo: NSObject, @unchecked Sendable {
  open var allCinematicTracks: [AVAssetTrack] = []
  private var _asset: AVAsset?; open var asset: AVAsset { get { _asset ?? _missing() } set { _asset = newValue } }
  open var cinematicCapability: CNCinematicCapability = .none
  private var _cinematicDisparityTrack: AVAssetTrack?; open var cinematicDisparityTrack: AVAssetTrack { get { _cinematicDisparityTrack ?? _missing() } set { _cinematicDisparityTrack = newValue } }
  private var _cinematicMetadataTrack: AVAssetTrack?; open var cinematicMetadataTrack: AVAssetTrack { get { _cinematicMetadataTrack ?? _missing() } set { _cinematicMetadataTrack = newValue } }
  private var _cinematicVideoTrack: AVAssetTrack?; open var cinematicVideoTrack: AVAssetTrack { get { _cinematicVideoTrack ?? _missing() } set { _cinematicVideoTrack = newValue } }
  private var _frameTimingTrack: AVAssetTrack?; open var frameTimingTrack: AVAssetTrack { get { _frameTimingTrack ?? _missing() } set { _frameTimingTrack = newValue } }
  open var isPreprocessed: Bool = false
  open var naturalSize: CGSize = .zero
  open var preferredSize: CGSize = .zero
  open var preferredTransform: CGAffineTransform = .identity
  open var resourceStatus: CNResourceStatus = .needsDownloading
  open var sampleDataTrackIDs: [CMPersistentTrackID] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var videoCompositionTrackIDs: [CMPersistentTrackID] = []
  open var videoCompositionTracks: [AVAssetTrack] = []
  public static var defaultResourceDownloadTimeout: TimeInterval { 0 }
  public convenience init(asset: AVAsset) async throws { self.init(); self.asset = asset }
  public static func cinematicCapability(for a: AVAsset) async -> CNCinematicCapability { .none }
  public static func isCinematic(asset: AVAsset) async -> Bool { false }
  public static func resourceStatus(for a: Set<CNCinematicResourceVersion>) -> CNResourceStatus { .needsDownloading }
}
open class CNCompositionInfo: CNAssetInfo, @unchecked Sendable {
  open func insertTimeRange(_ a: CMTimeRange, of: CNAssetInfo, at: CMTime) throws { throw _unavailable() }
}
open class CNRenderingSession: NSObject, @unchecked Sendable {
  private var _commandQueue: (any MTLCommandQueue)?; open var commandQueue: any MTLCommandQueue { get { _commandQueue ?? _missing() } set { _commandQueue = newValue } }
  open var preferredTransform: CGAffineTransform = .identity
  open var quality: CNRenderingQuality = .export
  private var _sessionAttributes: CNRenderingSession.Attributes?; open var sessionAttributes: CNRenderingSession.Attributes { get { if let it = _sessionAttributes { return it }; let it: CNRenderingSession.Attributes = CNRenderingSession.Attributes(); _sessionAttributes = it; return it } set { _sessionAttributes = newValue } }
  public static var destinationPixelFormatTypes: [OSType] { [] }
  public static var sourcePixelFormatTypes: [OSType] { [] }
  public convenience init(commandQueue: any MTLCommandQueue, sessionAttributes: CNRenderingSession.Attributes, preferredTransform: CGAffineTransform, quality: CNRenderingQuality) { self.init(); self.commandQueue = commandQueue; self.sessionAttributes = sessionAttributes; self.preferredTransform = preferredTransform; self.quality = quality }
  open func encodeRender(to: any MTLCommandBuffer, frameAttributes: CNRenderingSession.FrameAttributes, sourceImage: CVPixelBuffer, sourceDisparity: CVPixelBuffer, destinationImage: CVPixelBuffer) -> Bool { false }
  open func encodeRender(to: any MTLCommandBuffer, frameAttributes: CNRenderingSession.FrameAttributes, sourceImage: CVPixelBuffer, sourceDisparity: CVPixelBuffer, destinationLuma: any MTLTexture, destinationChroma: any MTLTexture) -> Bool { false }
  open func encodeRender(to: any MTLCommandBuffer, frameAttributes: CNRenderingSession.FrameAttributes, sourceImage: CVPixelBuffer, sourceDisparity: CVPixelBuffer, destinationRGBA: any MTLTexture) -> Bool { false }
}
extension CNRenderingSession { public struct Attributes: @unchecked Sendable {
  public var renderingVersion: Int = 0
  public init(asset: AVAsset) async throws {  }
  init() {}
} }
extension CNRenderingSession { public struct FrameAttributes: @unchecked Sendable {
  public var fNumber: Float = 0
  public var focusDisparity: Float = 0
  public init?(sampleBuffer: CMSampleBuffer, sessionAttributes: CNRenderingSession.Attributes) {  }
  init() {}
} }
public struct CNDetection: @unchecked Sendable {
  public var detectionGroupID: CNDetectionGroupID? = nil
  public var detectionID: CNDetectionID? = nil
  public var detectionType: CNDetectionType = .unknown
  public var focusDisparity: Float = 0
  public var normalizedRect: CGRect = .zero
  public var time: CMTime = .invalid
  public init(time: CMTime, detectionType: CNDetectionType, normalizedRect: CGRect, focusDisparity: Float) { self.time = time; self.detectionType = detectionType; self.normalizedRect = normalizedRect; self.focusDisparity = focusDisparity }
  init() {}
  public static func accessibilityLabel(for a: CNDetectionType) -> String { "" }
  public static func disparity(in a: CGRect, sourceDisparity: CVPixelBuffer, detectionType: CNDetectionType, priorDisparity: Float? = nil) -> Float { 0 }
}
public struct CNDecision: @unchecked Sendable {
  private var _focusDetectionID: CNDecision.FocusDetectionID?; public var focusDetectionID: CNDecision.FocusDetectionID { get { _focusDetectionID ?? _missing() } set { _focusDetectionID = newValue } }
  public var isStrongDecision: Bool = false
  public var isUserDecision: Bool = false
  public var time: CMTime = .invalid
  public init(time: CMTime, detectionGroupID: CNDetectionGroupID, strong: Bool) { self.time = time }
  public init(time: CMTime, detectionID: CNDetectionID, strong: Bool) { self.time = time }
  init() {}
}
extension CNDecision { public enum FocusDetectionID: Sendable {
  case group(CNDetectionGroupID)
  case single(CNDetectionID)
} }
open class CNDetectionTrack: NSObject, @unchecked Sendable {
  private var _detectionGroupID: CNDetectionGroupID?; open var detectionGroupID: CNDetectionGroupID { get { _detectionGroupID ?? _missing() } set { _detectionGroupID = newValue } }
  private var _detectionID: CNDetectionID?; open var detectionID: CNDetectionID { get { _detectionID ?? _missing() } set { _detectionID = newValue } }
  open var detectionType: CNDetectionType = .unknown
  open var isDiscrete: Bool = false
  open var isUserCreated: Bool = false
  open func detection(atOrBefore: CMTime) -> CNDetection? { nil }
  open func detection(nearest: CMTime) -> CNDetection? { nil }
  open func detections(in a: CMTimeRange) -> [CNDetection] { [] }
}
open class CNFixedDetectionTrack: CNDetectionTrack, @unchecked Sendable {
  open var focusDisparity: Float = 0
  open var originalDetection: CNDetection? = nil
  public convenience init(focusDisparity: Float) { self.init(); self.focusDisparity = focusDisparity }
  public convenience init(originalDetection: CNDetection) { self.init(); self.originalDetection = originalDetection }
}
open class CNCustomDetectionTrack: CNDetectionTrack, @unchecked Sendable {
  open var allDetections: [CNDetection] = []
  public convenience init(detections: [CNDetection], smooth: Bool) { self.init() }
}
public enum CNDetectionType: Int, Sendable {
  case autoFocus
  case catBody
  case catHead
  case custom
  case dogBody
  case dogHead
  case fixedFocus
  case humanFace
  case humanHead
  case humanTorso
  case sportsBall
  case unknown
}
public struct CNBoundsPrediction: @unchecked Sendable {
  public var confidence: Float = 0
  public var normalizedBounds: CGRect = .zero
  init() {}
}
open class CNObjectTracker: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public convenience init(commandQueue: any MTLCommandQueue) { self.init() }
  open func continueTracking(at: CMTime, sourceImage: CVPixelBuffer, sourceDisparity: CVPixelBuffer) -> CNBoundsPrediction? { nil }
  open func findObject(at: CGPoint, sourceImage: CVPixelBuffer) -> CNBoundsPrediction? { nil }
  open func finishDetectionTrack() -> CNDetectionTrack { CNDetectionTrack() }
  open func resetDetectionTrack() {  }
  open func startTracking(at: CMTime, within: CGRect, sourceImage: CVPixelBuffer, sourceDisparity: CVPixelBuffer) -> Bool { false }
}
public struct CNCinematicError: CustomNSError, Hashable, Sendable {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "CNCinematicErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var cancelled: CNCinematicError.Code { .cancelled }
  public static var downloadFailed: CNCinematicError.Code { .downloadFailed }
  public static var incompatible: CNCinematicError.Code { .incompatible }
  public static var incomplete: CNCinematicError.Code { .incomplete }
  public static var malformed: CNCinematicError.Code { .malformed }
  public static var unknown: CNCinematicError.Code { .unknown }
  public static var unreadable: CNCinematicError.Code { .unreadable }
  public static var unsupported: CNCinematicError.Code { .unsupported }
}
public enum CNRenderingQuality: Int, Sendable {
  case export
  case exportHigh
  case preview
  case thumbnail
}
extension CNCinematicError { public enum Code: Int, Sendable {
  /// `catch CNCinematicError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? CNCinematicError)?.code == code }
  case cancelled
  case downloadFailed
  case incompatible
  case incomplete
  case malformed
  case unknown
  case unreadable
  case unsupported
} }
public struct CNDetectionGroupID: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int64
  public init(rawValue: Int64) { self.rawValue = rawValue }
  public init(_ rawValue: Int64) { self.rawValue = rawValue }
}
public struct CNDetectionID: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: Int64
  public init(rawValue: Int64) { self.rawValue = rawValue }
  public init(_ rawValue: Int64) { self.rawValue = rawValue }
}
open class CNAssetPreprocessConfiguration: NSObject, @unchecked Sendable {
  open var destinationAssetURL: URL = URL(fileURLWithPath: "/")
  open var referenceSourceAssetTracks: Bool = false
  public convenience init(destinationAssetURL: URL) { self.init(); self.destinationAssetURL = destinationAssetURL }
}
open class CNAssetSpatialAudioInfo: NSObject, @unchecked Sendable {
  private var _defaultEffectIntensity: Float32?; open var defaultEffectIntensity: Float32 { get { _defaultEffectIntensity ?? _missing() } set { _defaultEffectIntensity = newValue } }
  open var defaultRenderingStyle: CNSpatialAudioRenderingStyle = .cinematic
  private var _defaultSpatialAudioTrack: AVAssetTrack?; open var defaultSpatialAudioTrack: AVAssetTrack { get { _defaultSpatialAudioTrack ?? _missing() } set { _defaultSpatialAudioTrack = newValue } }
  open var spatialAudioMixMetadata: Data = Data()
  public static var isSupported: Bool { false }
  public convenience init(asset: AVAsset) async throws { self.init() }
  open func assetReaderOutputSettings(for a: CNSpatialAudioContentType) -> Dictionary<String, Any> { _missing("assetReaderOutputSettings") }
  open func assetWriterInputSettings(for a: CNSpatialAudioContentType) -> Dictionary<String, Any> { _missing("assetWriterInputSettings") }
  open func audioMix(effectIntensity: Float32, renderingStyle: CNSpatialAudioRenderingStyle) -> AVAudioMix { _missing("audioMix") }
  public static func assetContainsSpatialAudio(asset: AVAsset) async -> Bool { false }
  public static func checkIfContainsSpatialAudio(asset: AVAsset, completionHandler: @escaping (Bool) -> Void) { completionHandler(false) }
  @discardableResult public static func checkIfContainsSpatialAudio(asset: AVAsset) async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in checkIfContainsSpatialAudio(asset: asset, completionHandler: { x in done.resume(returning: x) }) } }
}
open class CNImageRenderingSession: NSObject, @unchecked Sendable {
  private var _configuration: CNImageRenderingSessionConfiguration?; open var configuration: CNImageRenderingSessionConfiguration { get { if let it = _configuration { return it }; let it: CNImageRenderingSessionConfiguration = CNImageRenderingSessionConfiguration(); _configuration = it; return it } set { _configuration = newValue } }
  public convenience init(configuration: CNImageRenderingSessionConfiguration) { self.init(); self.configuration = configuration }
  open func encodeRender(to: any MTLCommandBuffer, sourceRGBA: any MTLTexture, sourceDisparity: any MTLTexture, destinationRGBA: any MTLTexture, fNumber: Float, focusDisparity: Float) -> Bool { false }
  open func encodeTileRender(to: any MTLCommandBuffer, sourceTileRGBA: any MTLTexture, sourceDisparity: any MTLTexture, destinationTileRGBA: any MTLTexture, fNumber: Float, focusDisparity: Float, sourceRGBASize: CGSize, tileOffset: CGPoint, tileExtendOffset: CGPoint) -> Bool { false }
  public static func minimumTileExtendRect(forTileRect: CGRect, sourceRGBASize: CGSize) -> CGRect { .zero }
}
open class CNImageRenderingSessionConfiguration: NSObject, @unchecked Sendable {
  open var quality: CNRenderingQuality = .export
  open var renderingVersion: Int = 0
  public static var latestRenderingVersion: Int { 0 }
  public convenience init(quality: CNRenderingQuality) { self.init(); self.quality = quality }
  public convenience init?(quality: CNRenderingQuality, renderingVersion: Int) { self.init(); self.quality = quality; self.renderingVersion = renderingVersion }
  public static func isRenderingVersionSupported(_ a: Int) -> Bool { false }
}
public enum CNCinematicCapability: Int, Sendable {
  case needsPreprocessing
  case none
  case renderable
}
public enum CNCinematicResourceVersion: Int, Sendable {
  case version1
}
public enum CNResourceStatus: Int, Sendable {
  case needsDownloading
  case ready
  case unsupportedAsset
  case unsupportedDevice
}
public enum CNSpatialAudioContentType: Int, Sendable {
  case spatial
  case stereo
}
public enum CNSpatialAudioRenderingStyle: Int, Sendable {
  case cinematic
  case cinematicBackgroundStem
  case cinematicForegroundStem
  case inFrame
  case inFrameBackgroundStem
  case inFrameForegroundStem
  case standard
  case studio
  case studioBackgroundStem
  case studioForegroundStem
}
public let CNCinematicErrorDomain: String = "CNCinematicErrorDomain"
