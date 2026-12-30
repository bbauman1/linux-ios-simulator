// Names of AVFoundation that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import FoundationNetworking
import CoreGraphics
import CoreVideo
import CoreMedia
import CoreAudioTypes
import UniformTypeIdentifiers
import simd
import CoreImage
import CoreFoundation
import ImageIO

func _missing<T>(_ what: String = #function) -> T { fatalError("AVFoundation: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("AVFoundation: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension AVAsset {
  public convenience init(URL: URL) { self.init() }
  public func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVAssetTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVAssetTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func findUnusedTrackID(completionHandler: @escaping (CMPersistentTrackID, (any Error)?) -> Void) { _idle() }
  public func loadMetadata(for a: AVMetadataFormat, completionHandler: @escaping ([AVMetadataItem]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func loadMediaSelectionGroup(for a: AVMediaCharacteristic, completionHandler: @escaping (AVMediaSelectionGroup?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func loadChapterMetadataGroups(withTitleLocale: Locale, containingItemsWithCommonKeys: [AVMetadataKey]) async throws -> [AVTimedMetadataGroup] { throw _unavailable() }
  public func loadChapterMetadataGroups(bestMatchingPreferredLanguages: [String], completionHandler: @escaping ([AVTimedMetadataGroup]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVAssetTrack] { _idle(); return [] }
  public func unusedTrackID() -> CMPersistentTrackID { _missing("unusedTrackID") }
  public func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  public func mediaSelectionGroup(forMediaCharacteristic: AVMediaCharacteristic) -> AVMediaSelectionGroup? { _idle(); return nil }
  public func chapterMetadataGroups(withTitleLocale: Locale, containingItemsWithCommonKeys: [AVMetadataKey]? = nil) -> [AVTimedMetadataGroup] { _idle(); return [] }
  public func chapterMetadataGroups(bestMatchingPreferredLanguages: [String]) -> [AVTimedMetadataGroup] { _idle(); return [] }
  public func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVAssetTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVAssetTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVAssetTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVAssetTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func findUnusedTrackID() async throws -> CMPersistentTrackID { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMPersistentTrackID, any Error>) in findUnusedTrackID(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func loadMetadata(for a: AVMetadataFormat) async throws -> [AVMetadataItem] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMetadataItem], any Error>) in loadMetadata(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func loadMediaSelectionGroup(for a: AVMediaCharacteristic) async throws -> AVMediaSelectionGroup { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMediaSelectionGroup, any Error>) in loadMediaSelectionGroup(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func loadChapterMetadataGroups(bestMatchingPreferredLanguages: [String]) async throws -> [AVTimedMetadataGroup] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVTimedMetadataGroup], any Error>) in loadChapterMetadataGroups(bestMatchingPreferredLanguages: bestMatchingPreferredLanguages, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVDisplayCriteria: NSObject, @unchecked Sendable {
  public convenience init(refreshRate: Float, formatDescription: CMFormatDescription) { self.init() }
}
public struct AVAssetReferenceRestrictions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let forbidAll = AVAssetReferenceRestrictions(rawValue: 1 << 0)
  public static let forbidRemoteReferenceToLocal = AVAssetReferenceRestrictions(rawValue: 1 << 1)
  public static let forbidLocalReferenceToRemote = AVAssetReferenceRestrictions(rawValue: 1 << 2)
  public static let forbidCrossSiteReference = AVAssetReferenceRestrictions(rawValue: 1 << 3)
  public static let forbidLocalReferenceToLocal = AVAssetReferenceRestrictions(rawValue: 1 << 4)
  public static let defaultPolicy = AVAssetReferenceRestrictions(rawValue: 1 << 5)
}
extension AVURLAsset {
  public static var audiovisualContentTypes: [UTType] { [] }
  public func findCompatibleTrack(for a: AVCompositionTrack, completionHandler: @escaping (AVAssetTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func audiovisualMIMETypes() -> [String] { _idle(); return [] }
  public func compatibleTrack(for a: AVCompositionTrack) -> AVAssetTrack? { _idle(); return nil }
  public func findCompatibleTrack(for a: AVCompositionTrack) async throws -> AVAssetTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVAssetTrack, any Error>) in findCompatibleTrack(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVMediaExtensionProperties: NSObject, @unchecked Sendable {
  open var extensionName: String = ""
  open var containingBundleName: String = ""
  open var extensionIdentifier: String = ""
  open var extensionURL: URL = URL(fileURLWithPath: "/")
  open var containingBundleURL: URL = URL(fileURLWithPath: "/")
}
extension AVAssetTrack {
  public func loadMetadata(for a: AVMetadataFormat, completionHandler: @escaping ([AVMetadataItem]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func loadSegment(forTrackTime: CMTime, completionHandler: @escaping (AVAssetTrackSegment?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func loadSamplePresentationTime(forTrackTime: CMTime, completionHandler: @escaping (CMTime, (any Error)?) -> Void) { _idle(); return completionHandler(.invalid, _unavailable()) }
  public func makeSampleCursor(presentationTimeStamp: CMTime) -> AVSampleCursor? { _idle(); return nil }
  public func makeSampleCursorAtFirstSampleInDecodeOrder() -> AVSampleCursor? { _idle(); return nil }
  public func makeSampleCursorAtLastSampleInDecodeOrder() -> AVSampleCursor? { _idle(); return nil }
  public func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  public func segment(forTrackTime: CMTime) -> AVAssetTrackSegment? { _idle(); return nil }
  public func samplePresentationTime(forTrackTime: CMTime) -> CMTime { _idle(); return .invalid }
  public func loadMetadata(for a: AVMetadataFormat) async throws -> [AVMetadataItem] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMetadataItem], any Error>) in loadMetadata(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func loadSegment(forTrackTime: CMTime) async throws -> AVAssetTrackSegment { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVAssetTrackSegment, any Error>) in loadSegment(forTrackTime: forTrackTime, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public func loadSamplePresentationTime(forTrackTime: CMTime) async throws -> CMTime { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMTime, any Error>) in loadSamplePresentationTime(forTrackTime: forTrackTime, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
open class AVAssetTrackSegment: NSObject, @unchecked Sendable {
  private var _timeMapping: CMTimeMapping?; open var timeMapping: CMTimeMapping { get { _timeMapping ?? _missing() } set { _timeMapping = newValue } }
  open var isEmpty: Bool = false
}
open class AVAssetTrackGroup: NSObject, @unchecked Sendable {
  open var trackIDs: [NSNumber] = []
}
extension AVMetadataItem {
  public convenience init(propertiesOfMetadataItem: AVMetadataItem, valueLoadingHandler: @escaping (AVMetadataItemValueRequest) -> Void) { self.init() }
  public convenience init(propertiesOf: AVMetadataItem, valueLoadingHandler: @escaping (AVMetadataItemValueRequest) -> Void) { self.init() }
  public static func metadataItems(from: [AVMetadataItem], with: Locale) -> [AVMetadataItem] { _idle(); return [] }
  public static func metadataItems(from: [AVMetadataItem], filteredAndSortedAccordingToPreferredLanguages: [String]) -> [AVMetadataItem] { _idle(); return [] }
  public static func metadataItems(from: [AVMetadataItem], filteredBy: AVMetadataItemFilter) -> [AVMetadataItem] { _idle(); return [] }
  public static func identifier(forKey: Any, keySpace: AVMetadataKeySpace) -> AVMetadataIdentifier? { _idle(); return nil }
  public static func key(forIdentifier: AVMetadataIdentifier) -> Any? { _idle(); return nil }
  public static func keySpace(forIdentifier: AVMetadataIdentifier) -> AVMetadataKeySpace? { _idle(); return nil }
}
open class AVMetadataItemValueRequest: NSObject, @unchecked Sendable {
  open var metadataItem: AVMetadataItem? = nil
  open func respond(value: any NSCopying & NSObjectProtocol) { _idle() }
  open func respond(error: any Error) { _idle() }
}
extension AVMetadataIdentifier {
}
extension AVMetadataKey {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension AVMetadataKeySpace {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct AVMetadataExtraAttributeKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let valueURI = AVMetadataExtraAttributeKey(rawValue: "URL")
  public static let baseURI = AVMetadataExtraAttributeKey(rawValue: "baseURL")
  public static let info = AVMetadataExtraAttributeKey(rawValue: "info")
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
public struct AVMetadataFormat: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let hlsMetadata = AVMetadataFormat(rawValue: "com.apple.quicktime.HLS")
  public static let iTunesMetadata = AVMetadataFormat(rawValue: "com.apple.itunes")
  public static let id3Metadata = AVMetadataFormat(rawValue: "org.id3")
  public static let isoUserData = AVMetadataFormat(rawValue: "org.mp4ra")
  public static let quickTimeMetadata = AVMetadataFormat(rawValue: "com.apple.quicktime.mdta")
  public static let quickTimeUserData = AVMetadataFormat(rawValue: "com.apple.quicktime.udta")
  public static let unknown = AVMetadataFormat(rawValue: "public.unknown")
}
open class AVMetadataItemFilter: NSObject, @unchecked Sendable {
  public static func forSharing() -> AVMetadataItemFilter { _idle(); return AVMetadataItemFilter() }
}
extension AVAsynchronousKeyValueLoading {
  public func loadValuesAsynchronously(forKeys: [String], completionHandler: (() -> Void)?) { completionHandler?() }
  public func statusOfValue(forKey: String, error: UnsafeMutablePointer<NSError?>?) -> AVKeyValueStatus { .unknown }
}
open class AVAnyAsyncProperty: NSObject, @unchecked Sendable {
}
open class AVFragmentedAsset: NSObject, @unchecked Sendable {
  open var tracks: [AVFragmentedAssetTrack] = []
  public convenience init(URL: URL, options: [String : Any]? = nil) { self.init() }
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVFragmentedAssetTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVFragmentedAssetTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVFragmentedAssetTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func track(withTrackID: CMPersistentTrackID) -> AVFragmentedAssetTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVFragmentedAssetTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVFragmentedAssetTrack] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVFragmentedAssetTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVFragmentedAssetTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVFragmentedAssetTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVFragmentedAssetTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVFragmentedAssetTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVFragmentedAssetTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVFragmentedAssetTrack: NSObject, @unchecked Sendable {
}
open class AVFragmentedAssetMinder: NSObject, @unchecked Sendable {
  open var mindingInterval: TimeInterval = 0
  open var assets: [any AVAsset & AVFragmentMinding] = []
  public convenience init(asset: any AVAsset & AVFragmentMinding, mindingInterval: TimeInterval) { self.init(); self.mindingInterval = mindingInterval }
  open func addFragmentedAsset(_ a: any AVAsset & AVFragmentMinding) { _idle() }
  open func removeFragmentedAsset(_ a: any AVAsset & AVFragmentMinding) { _idle() }
}
public protocol AVFragmentMinding {
  var isAssociatedWithFragmentMinder: Bool { get }
}
extension AVFragmentMinding {
  public var isAssociatedWithFragmentMinder: Bool { false }
}
extension AVAssetExportSession {
  public func states(updateInterval: TimeInterval) -> some Sendable & AsyncSequence<AVAssetExportSession.State, Never> { AsyncStream<AVAssetExportSession.State> { _idle(); return $0.finish() } }
  public func estimateOutputFileLength(completionHandler: @escaping (Int64, (any Error)?) -> Void) { _idle(); return completionHandler(0, _unavailable()) }
  public func estimateMaximumDuration(completionHandler: @escaping (CMTime, (any Error)?) -> Void) { _idle(); return completionHandler(.invalid, _unavailable()) }
  public func configureForResumableExport() async -> AVAssetExportSession.ResumptionState { _missing("configureForResumableExport") }
  public func estimateOutputFileLength() async throws -> Int64 { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Int64, any Error>) in estimateOutputFileLength(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func estimateMaximumDuration() async throws -> CMTime { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMTime, any Error>) in estimateMaximumDuration(completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
  public func exportAsynchronously() async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in exportAsynchronously(completionHandler: { _idle(); return done.resume(returning: ()) }) } }
}
public struct AVAssetTrackGroupOutputHandling: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let preserveAlternateTracks = AVAssetTrackGroupOutputHandling(rawValue: 1 << 0)
}
extension AVAssetExportSession { public enum State: Sendable {
  case pending
  case exporting(progress: Progress)
  case waiting
} }
extension AVAssetExportSession { public enum ResumptionState: Sendable {
  case resumable(isResumingFromPreviousState: Bool)
  case notResumable(failureReason: AVAssetExportSession.ResumptionFailureReason)
} }
extension AVAssetExportSession { public struct ResumptionFailureReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let incompatibleSessionSettings = ResumptionFailureReason(rawValue: "Incompatible session settings")
  public static let incompatibleTemporaryDirectoryContents = ResumptionFailureReason(rawValue: "Incompatible/corrupt directoryForTemporaryFiles contents")
  public static let temporaryDirectoryDoesNotExist = ResumptionFailureReason(rawValue: "Temporary directory does not exist")
  public static let unsupportedForPresetOnPlatform = ResumptionFailureReason(rawValue: "Unsupported for this preset on this platform")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
open class AVAssetWritingPlanner: NSObject, @unchecked Sendable {
  private var _progress: AVAssetWritingPlannerProgress?; open var progress: AVAssetWritingPlannerProgress { get { if let it = _progress { return it }; let it: AVAssetWritingPlannerProgress = AVAssetWritingPlannerProgress(); _progress = it; return it } set { _progress = newValue } }
  public convenience init(directoryForTemporaryFiles: URL) throws { self.init() }
  open func plan(_ a: AVAssetTrackPlan, segmentHandler: @escaping (AVPlannedSegmentWritingRequest) async throws -> AVAssetWritingPlanner.SegmentResult) { _idle() }
  open func executePlan() async throws -> AVComposition { throw _unavailable() }
  public static func segmentBoundaryGuidelinesForVideo(codecType: AVVideoCodecType, encoderSpecification: [String : any Sendable]) -> AVAssetWritingPlanner.SegmentBoundaryGuidelines { _idle(); return AVAssetWritingPlanner.SegmentBoundaryGuidelines() }
  public static func segmentBoundaryRecommendations(forVideoTrack: AVAssetTrack, minimumSegmentDuration: CMTime, minimumSegmentFrameCount: Int) -> [AVPlannedVideoSegmentConfiguration] { _idle(); return [] }
}
extension AVAssetWritingPlanner { public enum SegmentResult: Sendable {
  case success
  case successWithState(Data)
  case cancelled
} }
extension AVAssetWritingPlanner { public struct SegmentBoundaryGuidelines: @unchecked Sendable {
  public var minimumDuration: CMTime = .invalid
  public var minimumFrameCount: Int = 0
  public init() {  }
  public init(minimumFrameCount: Int, minimumDuration: CMTime) { self.minimumFrameCount = minimumFrameCount; self.minimumDuration = minimumDuration }
} }
open class AVAssetWritingPlannerProgress: NSObject, @unchecked Sendable {
  open var overallProgress: Float = 0
  open func progress(forTrack: CMPersistentTrackID) -> Float { _idle(); return 0 }
}
open class AVAssetTrackPlan: NSObject, @unchecked Sendable {
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var segmentConfigurations: [AVPlannedSegmentConfiguration] = []
  private var _assemblyTrackID: CMPersistentTrackID?; open var assemblyTrackID: CMPersistentTrackID { get { _assemblyTrackID ?? _missing() } set { _assemblyTrackID = newValue } }
  public convenience init(mediaType: AVMediaType, segmentConfigurations: [AVPlannedSegmentConfiguration], assemblyTrackID: CMPersistentTrackID) { self.init(); self.mediaType = mediaType; self.segmentConfigurations = segmentConfigurations; self.assemblyTrackID = assemblyTrackID }
}
open class AVAssetVideoTrackPlan: NSObject, @unchecked Sendable {
  private var _videoCodecType: AVVideoCodecType?; open var videoCodecType: AVVideoCodecType { get { _videoCodecType ?? _missing() } set { _videoCodecType = newValue } }
  public convenience init(videoCodecType: AVVideoCodecType, encoderSpecification: [String : any Sendable]? = nil, mediaType: AVMediaType, segmentConfigurations: [AVPlannedVideoSegmentConfiguration], assemblyTrackID: CMPersistentTrackID) { self.init(); self.videoCodecType = videoCodecType }
}
open class AVPlannedSegmentConfiguration: NSObject, @unchecked Sendable {
  open var duration: CMTime = .invalid
  public convenience init(duration: CMTime) { self.init(); self.duration = duration }
}
open class AVPlannedVideoSegmentConfiguration: NSObject, @unchecked Sendable {
  open var frameCount: Int = 0
  public convenience init(numberOfFrames: Int, duration: CMTime) { self.init() }
}
open class AVPlannedSegmentWritingRequest: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var segmentFileOutputURL: URL = URL(fileURLWithPath: "/")
  open var progress: Float = 0
  private var _assemblyTrackID: CMPersistentTrackID?; open var assemblyTrackID: CMPersistentTrackID { get { _assemblyTrackID ?? _missing() } set { _assemblyTrackID = newValue } }
  open var clientStateToRestore: Data? = nil
}
open class AVPlannedVideoSegmentWritingRequest: NSObject, @unchecked Sendable {
  open var frameCount: Int = 0
  open func makeResumableWriterInput(for a: AVMediaType, outputSettings: [String : any Sendable]? = nil, sourceFormatHint: CMFormatDescription? = nil) throws -> AVAssetWriterInput { throw _unavailable() }
}
extension AVAssetImageGenerator {
}
extension AVAssetImageGenerator { public struct DynamicRangePolicy: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let forceSDR = DynamicRangePolicy(rawValue: "ForceSDR")
  public static let matchSource = DynamicRangePolicy(rawValue: "MatchSource")
} }
extension AVAssetImageGenerator.ApertureMode {
}
extension AVAssetImageGenerator.Images {
}
extension AVAssetReader {
  public func start() throws { throw _unavailable() }
}
extension AVAssetReaderOutput {
  public func reset(forReadingTimeRanges: [NSValue]) { _idle() }
  public func markConfigurationAsFinal() { _idle() }
}
extension AVAssetReaderOutput { open class Provider: NSObject, @unchecked Sendable {
  open func captionsNotPresentInPreviousGroups(in a: AVCaptionGroup) -> [AVCaption] { _idle(); return [] }
} }
extension AVAssetReaderOutput { open class RandomAccessController: NSObject, @unchecked Sendable {
  open func markConfigurationAsFinal() { _idle() }
  open func resetForReading(timeRanges: [CMTimeRange]) { _idle() }
} }
extension AVAssetReaderOutput { public protocol SupportedPayload {
} }
extension AVAssetReaderTrackOutput {
}
extension AVVideoCodecType {
}
open class AVAssetReaderAudioMixOutput: NSObject, @unchecked Sendable {
  open var audioMix: AVAudioMix? = nil
  private var _audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm?; open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm { get { _audioTimePitchAlgorithm ?? _missing() } set { _audioTimePitchAlgorithm = newValue } }
  open var audioTracks: [AVAssetTrack] = []
  open var audioSettings: [String : Any]? = nil
  public convenience init(audioTracks: [AVAssetTrack], audioSettings: [String : Any]? = nil) { self.init(); self.audioTracks = audioTracks; self.audioSettings = audioSettings }
}
open class AVAssetReaderVideoCompositionOutput: NSObject, @unchecked Sendable {
  open var videoComposition: AVVideoComposition? = nil
  open var customVideoCompositor: (any AVVideoCompositing)? = nil
  open var videoTracks: [AVAssetTrack] = []
  open var videoSettings: [String : Any]? = nil
  public convenience init(videoTracks: [AVAssetTrack], videoSettings: [String : Any]? = nil) { self.init(); self.videoTracks = videoTracks; self.videoSettings = videoSettings }
}
open class AVAssetReaderSampleReferenceOutput: NSObject, @unchecked Sendable {
}
open class AVAssetReaderOutputMetadataAdaptor: NSObject, @unchecked Sendable {
  open func nextTimedMetadataGroup() -> AVTimedMetadataGroup? { _idle(); return nil }
}
open class AVOutputSettingsAssistant: NSObject, @unchecked Sendable {
  private var _outputFileType: AVFileType?; open var outputFileType: AVFileType { get { _outputFileType ?? _missing() } set { _outputFileType = newValue } }
  open var audioSettings: [String : Any]? = nil
  open var sourceAudioFormat: CMAudioFormatDescription? = nil
  open var videoSettings: [String : Any]? = nil
  open var sourceVideoFormat: CMVideoFormatDescription? = nil
  open var sourceVideoMinFrameDuration: CMTime = .invalid
  open var sourceVideoAverageFrameDuration: CMTime = .invalid
  public convenience init?(preset: AVOutputSettingsPreset) { self.init() }
  public static func availableOutputSettingsPresets() -> [AVOutputSettingsPreset] { _idle(); return [] }
}
public struct AVOutputSettingsPreset: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let preset640x480 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPreset640x480")
  public static let preset960x540 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPreset960x540")
  public static let preset1280x720 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPreset1280x720")
  public static let preset1920x1080 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPreset1920x1080")
  public static let preset3840x2160 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPreset3840x2160")
  public static let hevc1920x1080WithAlpha = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC1920x1080WithAlpha")
  public static let hevc1920x1080 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC1920x1080")
  public static let hevc3840x2160WithAlpha = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC3840x2160WithAlpha")
  public static let hevc3840x2160 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC3840x2160")
  public static let hevc4320x2160 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC4320x2160")
  public static let hevc7680x4320 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetHEVC7680x4320")
  public static let mvhevc1440x1440 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetMVHEVC1440x1440")
  public static let mvhevc4320x4320 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetMVHEVC4320x4320")
  public static let mvhevc7680x7680 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetMVHEVC7680x7680")
  public static let mvhevc960x960 = AVOutputSettingsPreset(rawValue: "AVOutputSettingsPresetMVHEVC960x960")
}
extension AVAssetWriter {
  public func inputReceiver(for a: AVAssetWriterInput) -> AVAssetWriterInput.SampleBufferReceiver { _idle(); return AVAssetWriterInput.SampleBufferReceiver() }
  public func inputCaptionReceiver(for a: AVAssetWriterInput) -> AVAssetWriterInput.CaptionReceiver { _idle(); return AVAssetWriterInput.CaptionReceiver() }
  public func inputCaptionReceiverRequestingMultiPass(for a: AVAssetWriterInput) -> (AVAssetWriterInput.CaptionReceiver, AVAssetWriterInput.MultiPassController) { _missing("inputCaptionReceiverRequestingMultiPass") }
  public func inputMetadataReceiver(for a: AVAssetWriterInput) -> AVAssetWriterInput.MetadataReceiver { _idle(); return AVAssetWriterInput.MetadataReceiver() }
  public func inputMetadataReceiverRequestingMultiPass(for a: AVAssetWriterInput) -> (AVAssetWriterInput.MetadataReceiver, AVAssetWriterInput.MultiPassController) { _missing("inputMetadataReceiverRequestingMultiPass") }
  public func inputPixelBufferReceiver(for a: AVAssetWriterInput, pixelBufferAttributes: CVPixelBufferCreationAttributes? = nil) -> AVAssetWriterInput.PixelBufferReceiver { _idle(); return AVAssetWriterInput.PixelBufferReceiver() }
  public func inputPixelBufferReceiverRequestingMultiPass(for a: AVAssetWriterInput, pixelBufferAttributes: CVPixelBufferCreationAttributes? = nil) -> (AVAssetWriterInput.PixelBufferReceiver, AVAssetWriterInput.MultiPassController) { _missing("inputPixelBufferReceiverRequestingMultiPass") }
  public func inputReceiverRequestingMultiPass(for a: AVAssetWriterInput) -> (AVAssetWriterInput.SampleBufferReceiver, AVAssetWriterInput.MultiPassController) { _missing("inputReceiverRequestingMultiPass") }
  public func inputTaggedPixelBufferGroupReceiver(for a: AVAssetWriterInput, pixelBufferAttributes: CVPixelBufferCreationAttributes? = nil) -> AVAssetWriterInput.TaggedPixelBufferGroupReceiver { _idle(); return AVAssetWriterInput.TaggedPixelBufferGroupReceiver() }
  public func inputTaggedPixelBufferGroupReceiverRequestingMultiPass(for a: AVAssetWriterInput, pixelBufferAttributes: CVPixelBufferCreationAttributes? = nil) -> (AVAssetWriterInput.TaggedPixelBufferGroupReceiver, AVAssetWriterInput.MultiPassController) { _missing("inputTaggedPixelBufferGroupReceiverRequestingMultiPass") }
  public func flushSegment() { _idle() }
}
public protocol AVAssetWriterDelegate: NSObjectProtocol {
  func assetWriter(_ a: AVAssetWriter, didOutputSegmentData: Data, segmentType: AVAssetSegmentType)
  func assetWriter(_ a: AVAssetWriter, didOutputSegmentData: Data, segmentType: AVAssetSegmentType, segmentReport: AVAssetSegmentReport?)
}
extension AVAssetWriterDelegate {
  public func assetWriter(_ a: AVAssetWriter, didOutputSegmentData: Data, segmentType: AVAssetSegmentType) {  }
  public func assetWriter(_ a: AVAssetWriter, didOutputSegmentData: Data, segmentType: AVAssetSegmentType, segmentReport: AVAssetSegmentReport?) {  }
}
open class AVAssetSegmentReport: NSObject, @unchecked Sendable {
  open var segmentType: AVAssetSegmentType = .initialization
  open var trackReports: [AVAssetSegmentTrackReport] = []
}
public enum AVAssetSegmentType: Int, Sendable {
  case initialization = 1
  case separable = 2
}
open class AVAssetSegmentTrackReport: NSObject, @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; open var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var duration: CMTime = .invalid
  open var earliestPresentationTimeStamp: CMTime = .invalid
  open var firstVideoSampleInformation: AVAssetSegmentReportSampleInformation? = nil
}
open class AVAssetSegmentReportSampleInformation: NSObject, @unchecked Sendable {
  open var presentationTimeStamp: CMTime = .invalid
  open var offset: Int = 0
  open var length: Int = 0
  open var isSyncSample: Bool = false
}
extension AVAssetWriterInput {
  public func canAddTrackAssociation(withTrackOf: AVAssetWriterInput, type: String) -> Bool { _idle(); return false }
  public func addTrackAssociation(withTrackOf: AVAssetWriterInput, type: String) { _idle() }
  public func markCurrentPassAsFinished() { _idle() }
  public func respondToEachPassDescription(on: DispatchQueue, using: @escaping () -> Void) { _idle() }
}
extension AVAssetWriterInput { public struct MediaDataLocation: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let interleavedWithMainMediaData = MediaDataLocation(rawValue: "AVAssetWriterInputMediaDataLocationInterleavedWithMainMediaData")
  public static let beforeMainMediaDataNotInterleaved = MediaDataLocation(rawValue: "AVAssetWriterInputMediaDataLocationBeforeMainMediaDataNotInterleaved")
  public static let sparselyInterleavedWithMainMediaData = MediaDataLocation(rawValue: "AVAssetWriterInputMediaDataLocationSparselyInterleavedWithMainMediaData")
} }
extension AVAssetWriterInput { open class SampleBufferReceiver: NSObject, @unchecked Sendable {
  open func finish() { _idle() }
} }
extension AVAssetWriterInput { open class PixelBufferReceiver: NSObject, @unchecked Sendable {
  open var pixelBufferPool: CVMutablePixelBuffer.Pool? = nil
  open var sourcePixelBufferAttributes: CVPixelBufferCreationAttributes? = nil
  open func append(_ a: CVReadOnlyPixelBuffer, with: CMTime) async throws { throw _unavailable() }
  open func appendImmediately(_ a: CVReadOnlyPixelBuffer, with: CMTime) throws -> Bool { throw _unavailable() }
  open func finish() { _idle() }
} }
extension AVAssetWriterInput { open class TaggedPixelBufferGroupReceiver: NSObject, @unchecked Sendable {
  open var pixelBufferPool: CVMutablePixelBuffer.Pool? = nil
  open var sourcePixelBufferAttributes: CVPixelBufferCreationAttributes? = nil
  open func append(_ a: [CMTaggedDynamicBuffer], with: CMTime) async throws { throw _unavailable() }
  open func appendImmediately(_ a: [CMTaggedDynamicBuffer], with: CMTime) throws -> Bool { throw _unavailable() }
  open func finish() { _idle() }
} }
extension AVAssetWriterInput { open class MetadataReceiver: NSObject, @unchecked Sendable {
  open func append(_ a: AVTimedMetadataGroup) async throws { throw _unavailable() }
  open func appendImmediately(_ a: AVTimedMetadataGroup) throws -> Bool { throw _unavailable() }
  open func finish() { _idle() }
} }
extension AVAssetWriterInput { open class CaptionReceiver: NSObject, @unchecked Sendable {
  open func append(_ a: AVCaptionGroup) async throws { throw _unavailable() }
  open func append(_ a: AVCaption) async throws { throw _unavailable() }
  open func appendImmediately(_ a: AVCaptionGroup) throws -> Bool { throw _unavailable() }
  open func appendImmediately(_ a: AVCaption) throws -> Bool { throw _unavailable() }
  open func finish() { _idle() }
} }
open class AVAssetWriterInputPassDescription: NSObject, @unchecked Sendable {
  open var sourceTimeRanges: [NSValue] = []
}
extension AVAssetWriterInput { open class MultiPassController: NSObject, @unchecked Sendable {
} }
extension AVAssetWriterInputPixelBufferAdaptor {
}
open class AVAssetWriterInputTaggedPixelBufferGroupAdaptor: NSObject, @unchecked Sendable {
  open var sourcePixelBufferAttributes: [String : any Sendable]? = nil
  open var pixelBufferPool: CVPixelBufferPool? = nil
  open func appendTaggedBuffers(_ a: [CMTaggedBuffer], withPresentationTime: CMTime) -> Bool { _idle(); return false }
}
open class AVAssetWriterInputMetadataAdaptor: NSObject, @unchecked Sendable {
  open func append(_ a: AVTimedMetadataGroup) -> Bool { _idle(); return false }
}
open class AVAssetWriterInputGroup: NSObject, @unchecked Sendable {
  open var inputs: [AVAssetWriterInput] = []
  open var defaultInput: AVAssetWriterInput? = nil
  public convenience init(inputs: [AVAssetWriterInput], defaultInput: AVAssetWriterInput? = nil) { self.init(); self.inputs = inputs; self.defaultInput = defaultInput }
}
open class AVCaption: NSObject, @unchecked Sendable {
  open var text: String = ""
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var region: AVCaptionRegion? = nil
  open var textAlignment: AVCaption.TextAlignment = .start
  open var animation: AVCaption.Animation = .none
  public convenience init(_ a: String, timeRange: CMTimeRange) { self.init(); self.timeRange = timeRange }
  public convenience init(text: String, timeRange: CMTimeRange) { self.init(); self.text = text; self.timeRange = timeRange }
  open func fontStyle(at: String.Index) -> (AVCaption.FontStyle, Range<String.Index>) { _missing("fontStyle") }
  open func fontWeight(at: String.Index) -> (AVCaption.FontWeight, Range<String.Index>) { _missing("fontWeight") }
  open func decoration(at: String.Index) -> (AVCaption.Decoration, Range<String.Index>) { _missing("decoration") }
  open func textColor(at: String.Index) -> (CGColor?, Range<String.Index>) { _missing("textColor") }
  open func backgroundColor(at: String.Index) -> (CGColor?, Range<String.Index>) { _missing("backgroundColor") }
  open func ruby(at: String.Index) -> (AVCaption.Ruby?, Range<String.Index>) { _missing("ruby") }
  open func textCombine(at: String.Index) -> (AVCaption.TextCombine, Range<String.Index>) { _missing("textCombine") }
}
extension AVCaption { public enum FontStyle: Int, Sendable {
  case unknown = 0
  case normal = 1
  case italic = 2
} }
extension AVCaption { public enum FontWeight: Int, Sendable {
  case unknown = 0
  case normal = 1
  case bold = 2
} }
extension AVCaption { public struct Decoration: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let underline = Decoration(rawValue: 1 << 0)
  public static let lineThrough = Decoration(rawValue: 1 << 1)
  public static let overline = Decoration(rawValue: 1 << 2)
} }
extension AVCaption { public enum TextAlignment: Int, Sendable {
  case start = 0
  case end = 1
  case center = 2
  case left = 3
  case right = 4
} }
extension AVCaption { public enum Animation: Int, Sendable {
  case none = 0
  case characterReveal = 1
} }
extension AVCaption { open class Ruby: NSObject, @unchecked Sendable {
  open var text: String = ""
  open var position: AVCaption.Ruby.Position = .before
  open var alignment: AVCaption.Ruby.Alignment = .start
  public convenience init(text: String) { self.init(); self.text = text }
  public convenience init(text: String, position: AVCaption.Ruby.Position, alignment: AVCaption.Ruby.Alignment) { self.init(); self.text = text; self.position = position; self.alignment = alignment }
} }
extension AVCaption.Ruby { public enum Position: Int, Sendable {
  case before = 0
  case after = 1
} }
extension AVCaption.Ruby { public enum Alignment: Int, Sendable {
  case start = 0
  case center = 1
  case distributeSpaceBetween = 2
  case distributeSpaceAround = 3
} }
extension AVCaption { public enum TextCombine: Int, Sendable {
  case all = -1
  case none = 0
  case oneDigit = 1
  case twoDigits = 2
  case threeDigits = 3
  case fourDigits = 4
} }
open class AVMutableCaption: NSObject, @unchecked Sendable {
  open var text: String = ""
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  private var _region: AVCaptionRegion?; open var region: AVCaptionRegion { get { if let it = _region { return it }; let it: AVCaptionRegion = AVCaptionRegion(); _region = it; return it } set { _region = newValue } }
  open var textAlignment: AVCaption.TextAlignment = .start
  open var animation: AVCaption.Animation = .none
  open func setFontStyle(_ a: AVCaption.FontStyle, in b: NSRange) { _idle() }
  open func removeFontStyle(in a: NSRange) { _idle() }
  open func setFontWeight(_ a: AVCaption.FontWeight, in b: NSRange) { _idle() }
  open func removeFontWeight(in a: NSRange) { _idle() }
  open func setDecoration(_ a: AVCaption.Decoration, in b: NSRange) { _idle() }
  open func removeDecoration(in a: NSRange) { _idle() }
  open func setTextColor(_ a: CGColor, in b: NSRange) { _idle() }
  open func removeTextColor(in a: NSRange) { _idle() }
  open func setBackgroundColor(_ a: CGColor, in b: NSRange) { _idle() }
  open func removeBackgroundColor(in a: NSRange) { _idle() }
  open func setRuby(_ a: AVCaption.Ruby, in b: NSRange) { _idle() }
  open func removeRuby(in a: NSRange) { _idle() }
  open func setTextCombine(_ a: AVCaption.TextCombine, in b: NSRange) { _idle() }
  open func removeTextCombine(in a: NSRange) { _idle() }
}
open class AVCaptionRegion: NSObject, @unchecked Sendable {
  public static let appleITTTop: AVCaptionRegion = AVCaptionRegion()
  public static let appleITTBottom: AVCaptionRegion = AVCaptionRegion()
  public static let appleITTLeft: AVCaptionRegion = AVCaptionRegion()
  public static let appleITTRight: AVCaptionRegion = AVCaptionRegion()
  public static let subRipTextBottom: AVCaptionRegion = AVCaptionRegion()
  open var identifier: String? = nil
  private var _origin: AVCaptionPoint?; open var origin: AVCaptionPoint { get { if let it = _origin { return it }; let it: AVCaptionPoint = AVCaptionPoint(); _origin = it; return it } set { _origin = newValue } }
  private var _size: AVCaptionSize?; open var size: AVCaptionSize { get { if let it = _size { return it }; let it: AVCaptionSize = AVCaptionSize(); _size = it; return it } set { _size = newValue } }
  open var displayAlignment: AVCaptionRegion.DisplayAlignment = .before
  open var scroll: AVCaptionRegion.Scroll = .none
  open var writingMode: AVCaptionRegion.WritingMode = .leftToRightAndTopToBottom
  open func mutableCopy(with: NSZone? = nil) -> Any { _idle(); return () }
}
public struct AVCaptionDimension: @unchecked Sendable {
  public var value: CGFloat = 0
  public var units: AVCaptionUnitsType = .cells
  public init() {  }
  public init(value: CGFloat, units: AVCaptionUnitsType) { self.value = value; self.units = units }
}
public enum AVCaptionUnitsType: Int, Sendable {
  case cells = 1
  case percent = 2
  case unspecified = 0
}
public struct AVCaptionPoint: @unchecked Sendable {
  private var _x: AVCaptionDimension?; public var x: AVCaptionDimension { get { _x ?? AVCaptionDimension() } set { _x = newValue } }
  private var _y: AVCaptionDimension?; public var y: AVCaptionDimension { get { _y ?? AVCaptionDimension() } set { _y = newValue } }
  public init() {  }
  public init(x: AVCaptionDimension, y: AVCaptionDimension) { self.x = x; self.y = y }
}
public struct AVCaptionSize: @unchecked Sendable {
  private var _height: AVCaptionDimension?; public var height: AVCaptionDimension { get { _height ?? AVCaptionDimension() } set { _height = newValue } }
  private var _width: AVCaptionDimension?; public var width: AVCaptionDimension { get { _width ?? AVCaptionDimension() } set { _width = newValue } }
  public init() {  }
  public init(width: AVCaptionDimension, height: AVCaptionDimension) { self.width = width; self.height = height }
}
extension AVCaptionRegion { public enum DisplayAlignment: Int, Sendable {
  case before = 0
  case center = 1
  case after = 2
} }
extension AVCaptionRegion { public enum Scroll: Int, Sendable {
  case none = 0
  case rollUp = 1
} }
extension AVCaptionRegion { public enum WritingMode: Int, Sendable {
  case leftToRightAndTopToBottom = 0
  case topToBottomAndRightToLeft = 2
} }
open class AVMutableCaptionRegion: NSObject, @unchecked Sendable {
  private var _origin: AVCaptionPoint?; open var origin: AVCaptionPoint { get { if let it = _origin { return it }; let it: AVCaptionPoint = AVCaptionPoint(); _origin = it; return it } set { _origin = newValue } }
  private var _size: AVCaptionSize?; open var size: AVCaptionSize { get { if let it = _size { return it }; let it: AVCaptionSize = AVCaptionSize(); _size = it; return it } set { _size = newValue } }
  open var displayAlignment: AVCaptionRegion.DisplayAlignment = .before
  open var scroll: AVCaptionRegion.Scroll = .none
  open var writingMode: AVCaptionRegion.WritingMode = .leftToRightAndTopToBottom
  public convenience init(identifier: String) { self.init() }
}
open class AVCaptionGroup: NSObject, @unchecked Sendable {
  open var captions: [AVCaption] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  public convenience init(timeRange: CMTimeRange) { self.init(); self.timeRange = timeRange }
  public convenience init(captions: [AVCaption], timeRange: CMTimeRange) { self.init(); self.captions = captions; self.timeRange = timeRange }
}
open class AVCaptionGrouper: NSObject, @unchecked Sendable {
  open func add(_ a: AVCaption) { _idle() }
  open func flushAddedCaptions(upTo: CMTime) -> [AVCaptionGroup] { _idle(); return [] }
}
open class AVCaptionRenderer: NSObject, @unchecked Sendable {
  open var captions: [AVCaption] = []
  open var bounds: CGRect = .zero
  open func captionSceneChanges(in a: CMTimeRange) -> [AVCaptionRenderer.Scene] { _idle(); return [] }
  open func render(in a: CGContext, for b: CMTime) { _idle() }
  public static func captionPreview(forProfileID: String, extendedLanguageTag: String? = nil, renderSize: CGSize) -> NSAttributedString { _idle(); return NSAttributedString(string: "") }
}
extension AVCaptionRenderer { open class Scene: NSObject, @unchecked Sendable {
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var hasActiveCaptions: Bool = false
  open var needsPeriodicRefresh: Bool = false
} }
open class AVAssetReaderOutputCaptionAdaptor: NSObject, @unchecked Sendable {
  open var validationDelegate: (any AVAssetReaderCaptionValidationHandling)? = nil
  open func nextCaptionGroup() -> AVCaptionGroup? { _idle(); return nil }
  open func captionsNotPresentInPreviousGroups(in a: AVCaptionGroup) -> [AVCaption] { _idle(); return [] }
}
public protocol AVAssetReaderCaptionValidationHandling {
  func captionAdaptor(_ a: AVAssetReaderOutputCaptionAdaptor, didVendCaption: AVCaption, skippingUnsupportedSourceSyntaxElements: [String])
}
extension AVAssetReaderCaptionValidationHandling {
  public func captionAdaptor(_ a: AVAssetReaderOutputCaptionAdaptor, didVendCaption: AVCaption, skippingUnsupportedSourceSyntaxElements: [String]) {  }
}
open class AVAssetWriterInputCaptionAdaptor: NSObject, @unchecked Sendable {
  open func append(_ a: AVCaption) -> Bool { _idle(); return false }
  open func append(_ a: AVCaptionGroup) -> Bool { _idle(); return false }
}
public struct AVCaptionSettingsKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let mediaType = AVCaptionSettingsKey(rawValue: "AVCaptionMediaTypeKey")
  public static let mediaSubType = AVCaptionSettingsKey(rawValue: "AVCaptionMediaSubTypeKey")
  public static let timeCodeFrameDuration = AVCaptionSettingsKey(rawValue: "AVCaptionTimeCodeFrameDurationKey")
  public static let useDropFrameTimeCode = AVCaptionSettingsKey(rawValue: "AVCaptionUseDropFrameTimeCodeKey")
}
open class AVCaptionFormatConformer: NSObject, @unchecked Sendable {
  open var conformsCaptionsToTimeRange: Bool = false
  public convenience init(conversionSettings: [AVCaptionSettingsKey : Any]) { self.init() }
  open func conformedCaption(for a: AVCaption) throws -> AVCaption { throw _unavailable() }
}
open class AVCaptionConversionValidator: NSObject, @unchecked Sendable {
  open var captions: [AVCaption] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var warnings: [AVCaptionConversionWarning] = []
  open var status: AVCaptionConversionValidator.Status = .unknown
  public convenience init(captions: [AVCaption], timeRange: CMTimeRange, conversionSettings: [AVCaptionSettingsKey : Any]) { self.init(); self.captions = captions; self.timeRange = timeRange }
  open func validateCaptionConversion(warningHandler: @escaping (AVCaptionConversionWarning?) -> Void) { _idle(); return warningHandler(nil) }
  open func stopValidating() { _idle() }
}
open class AVCaptionConversionWarning: NSObject, @unchecked Sendable {
  private var _warningType: AVCaptionConversionWarning.WarningType?; open var warningType: AVCaptionConversionWarning.WarningType { get { _warningType ?? _missing() } set { _warningType = newValue } }
  open var rangeOfCaptions: NSRange = NSRange()
  open var adjustment: AVCaptionConversionAdjustment? = nil
}
open class AVCaptionConversionAdjustment: NSObject, @unchecked Sendable {
  private var _adjustmentType: AVCaptionConversionAdjustment.AdjustmentType?; open var adjustmentType: AVCaptionConversionAdjustment.AdjustmentType { get { _adjustmentType ?? _missing() } set { _adjustmentType = newValue } }
}
extension AVCaptionConversionAdjustment { public struct AdjustmentType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let timeRange = AdjustmentType(rawValue: "AVCaptionConversionAdjustmentTypeTimeRange")
} }
open class AVCaptionConversionTimeRangeAdjustment: NSObject, @unchecked Sendable {
  open var startTimeOffset: CMTime = .invalid
  open var durationOffset: CMTime = .invalid
}
extension AVCaptionConversionWarning { public struct WarningType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let excessMediaData = WarningType(rawValue: "AVCaptionConversionWarningTypeExcessMediaData")
} }
extension AVCaptionConversionValidator { public enum Status: Int, Sendable {
  case unknown = 0
  case validating = 1
  case completed = 2
  case stopped = 3
} }
extension AVMediaType {
}
extension AVMediaCharacteristic {
  public init(_ rawValue: String) { self.rawValue = rawValue }
}
extension AVFileType {
}
public struct AVFileTypeProfile: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let mpeg4AppleHLS = AVFileTypeProfile(rawValue: "MPEG4AppleHLS")
  public static let mpeg4CMAFCompliant = AVFileTypeProfile(rawValue: "MPEG4CMAFCompliant")
}
extension AVPlayer {
  public static var rateDidChangeOriginatingParticipantKey: String { "" }
  public static var rateDidChangeReasonKey: String { "" }
  public static var availableHDRModes: AVPlayer.HDRMode { [] }
  public static var isObservationEnabled: Bool { false }
  public convenience init(URL: URL) { self.init() }
  public func mediaSelectionCriteria(forMediaCharacteristic: AVMediaCharacteristic) -> AVPlayerMediaSelectionCriteria? { _idle(); return nil }
  public func setMediaSelectionCriteria(_ a: AVPlayerMediaSelectionCriteria?, forMediaCharacteristic: AVMediaCharacteristic) { _idle() }
}
extension AVPlayer { public struct RateDidChangeReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let appBackgrounded = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonAppBackgrounded")
  public static let audioSessionInterrupted = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonAudioSessionInterrupted")
  public static let setRateCalled = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonSetRateCalled")
  public static let setRateFailed = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonSetRateFailed")
  public static let playheadReachedLiveEdge = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonPlayheadReachedLiveEdge")
  public static let reversePlaybackReachedStartOfSeekableRange = RateDidChangeReason(rawValue: "AVPlayerRateDidChangeReasonReversePlaybackReachedStartOfSeekableRange")
} }
extension AVPlayer.WaitingReason {
}
extension AVPlayer { public struct HDRMode: OptionSet, @unchecked Sendable {
  public let rawValue: Int
  public init(rawValue: Int) { self.rawValue = rawValue }
  public static let hlg = HDRMode(rawValue: 1 << 0)
  public static let hdr10 = HDRMode(rawValue: 1 << 1)
  public static let dolbyVision = HDRMode(rawValue: 1 << 2)
} }
extension AVPlayer { public enum NetworkResourcePriority: Int, Sendable {
  case `default` = 0
  case high = 2
  case low = 1
} }
extension AVPlayerItem {
  public static var timeJumpedOriginatingParticipantKey: String { "" }
  public static var recommendedTimeOffsetFromLiveDidChangeNotification: NSNotification.Name { Notification.Name("AVPlayerItemRecommendedTimeOffsetFromLiveDidChangeNotification") }
  public func select(_ a: AVMediaPresentationSetting, for b: AVMediaSelectionGroup) { _idle() }
  public func effectiveMediaPresentationSettings(for a: AVMediaSelectionGroup) -> [AVMediaPresentationSelector : Any] { _idle(); return [:] }
  public func selectMediaPresentationLanguage(_ a: String, for b: AVMediaSelectionGroup) { _idle() }
  public func selectedMediaPresentationLanguage(for a: AVMediaSelectionGroup) -> String? { _idle(); return nil }
  public func selectedMediaPresentationSettings(for a: AVMediaSelectionGroup) -> [AVMediaPresentationSelector : Any] { _idle(); return [:] }
  public func select(_ a: AVMediaSelectionOption?, in b: AVMediaSelectionGroup) { _idle() }
  public func selectMediaOptionAutomatically(in a: AVMediaSelectionGroup) { _idle() }
  public func accessLog() -> AVPlayerItemAccessLog? { _idle(); return nil }
  public func errorLog() -> AVPlayerItemErrorLog? { _idle(); return nil }
  public func add(_ a: AVPlayerItemOutput) { _idle() }
  public func remove(_ a: AVPlayerItemOutput) { _idle() }
  public func add(_ a: AVPlayerItemMediaDataCollector) { _idle() }
  public func remove(_ a: AVPlayerItemMediaDataCollector) { _idle() }
  public func requestPlaybackRestrictionsAuthorization(_ a: @escaping (Bool, (any Error)?) -> Void) { _idle(); return a(false, _unavailable()) }
  public func cancelPlaybackRestrictionsAuthorizationRequest() { _idle() }
  public func requestContentAuthorizationAsynchronously(withTimeoutInterval: TimeInterval, completionHandler: @escaping () -> Void) { _idle(); return completionHandler() }
  public func cancelContentAuthorizationRequest() { _idle() }
  public func selectedMediaOption(in a: AVMediaSelectionGroup) -> AVMediaSelectionOption? { _idle(); return nil }
  public func fetchAccessLog(completionHandler: @escaping (AVPlayerItemAccessLog?) -> Void) { _idle(); return completionHandler(nil) }
  public func fetchErrorLog(completionHandler: @escaping (AVPlayerItemErrorLog?) -> Void) { _idle(); return completionHandler(nil) }
  public func selectableMediaSelectionOptions(in a: AVMediaSelectionGroup) -> [AVMediaSelectionOption] { _idle(); return [] }
  public func requestContentAuthorizationAsynchronously(withTimeoutInterval: TimeInterval) async { await withCheckedContinuation { (done: CheckedContinuation<Void, Never>) in requestContentAuthorizationAsynchronously(withTimeoutInterval: withTimeoutInterval, completionHandler: { _idle(); return done.resume(returning: ()) }) } }
}
public struct AVVariantPreferences: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let scalabilityToLosslessAudio = AVVariantPreferences(rawValue: 1 << 0)
}
open class AVTextStyleRule: NSObject, @unchecked Sendable {
  open var textMarkupAttributes: [String : Any] = [:]
  open var textSelector: String? = nil
  public convenience init?(textMarkupAttributes: [String : Any]) { self.init(); self.textMarkupAttributes = textMarkupAttributes }
  public convenience init?(textMarkupAttributes: [String : Any], textSelector: String? = nil) { self.init(); self.textMarkupAttributes = textMarkupAttributes; self.textSelector = textSelector }
  public static func textStyleRules(fromPropertyList: Any) -> [AVTextStyleRule]? { _idle(); return nil }
  public static func propertyList(for a: [AVTextStyleRule]) -> Any { _idle(); return () }
}
open class AVPlayerItemAccessLog: NSObject, @unchecked Sendable {
  open var events: [AVPlayerItemAccessLogEvent] = []
  open var extendedLogDataStringEncoding: UInt = 0
  open func extendedLogData() -> Data? { _idle(); return nil }
}
open class AVPlayerItemAccessLogEvent: NSObject, @unchecked Sendable {
  open var uri: String? = nil
  open var serverAddress: String? = nil
  open var numberOfServerAddressChanges: Int = 0
  open var mediaRequestsWWAN: Int = 0
  open var transferDuration: TimeInterval = 0
  open var numberOfBytesTransferred: Int64 = 0
  open var numberOfMediaRequests: Int = 0
  open var playbackStartDate: Date? = nil
  open var playbackSessionID: String? = nil
  open var playbackStartOffset: TimeInterval = 0
  open var playbackType: String? = nil
  open var startupTime: TimeInterval = 0
  open var durationWatched: TimeInterval = 0
  open var numberOfDroppedVideoFrames: Int = 0
  open var numberOfStalls: Int = 0
  open var numberOfSegmentsDownloaded: Int = 0
  open var segmentsDownloadedDuration: TimeInterval = 0
  open var downloadOverdue: Int = 0
  open var observedBitrateStandardDeviation: Double = 0
  open var observedMaxBitrate: Double = 0
  open var observedMinBitrate: Double = 0
  open var switchBitrate: Double = 0
  open var indicatedBitrate: Double = 0
  open var observedBitrate: Double = 0
  open var averageAudioBitrate: Double = 0
  open var averageVideoBitrate: Double = 0
  open var indicatedAverageBitrate: Double = 0
}
open class AVPlayerItemErrorLog: NSObject, @unchecked Sendable {
  open var events: [AVPlayerItemErrorLogEvent] = []
  open var extendedLogDataStringEncoding: UInt = 0
  open func extendedLogData() -> Data? { _idle(); return nil }
}
open class AVPlayerItemErrorLogEvent: NSObject, @unchecked Sendable {
  open var date: Date? = nil
  open var uri: String? = nil
  open var serverAddress: String? = nil
  open var playbackSessionID: String? = nil
  open var errorStatusCode: Int = 0
  open var errorComment: String? = nil
  open var allHTTPResponseHeaderFields: [String : String]? = nil
}
public struct AVVideoApertureMode: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let cleanAperture = AVVideoApertureMode(rawValue: "CleanAperture")
  public static let encodedPixels = AVVideoApertureMode(rawValue: "EncodedPixels")
  public static let productionAperture = AVVideoApertureMode(rawValue: "ProductionAperture")
}
public struct AVAudioSpatializationFormats: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let monoAndStereo = AVAudioSpatializationFormats(rawValue: 1 << 0)
  public static let multichannel = AVAudioSpatializationFormats(rawValue: 1 << 1)
  public static let monoStereoAndMultichannel = AVAudioSpatializationFormats(rawValue: 1 << 2)
}
public enum AVContentAuthorizationStatus: Int, Sendable {
  case unknown
  case completed
  case cancelled
  case timedOut
  case busy
  case notAvailable
  case notPossible
}
extension AVQueuePlayer {
}
extension AVPlayerLooper {
}
extension AVPlayerLooper { public enum ItemOrdering: Int, Sendable {
  case loopingItemsPrecedeExistingItems = 0
  case loopingItemsFollowExistingItems = 1
} }
open class AVPlaybackCoordinator: NSObject, @unchecked Sendable {
  open var suspensionReasonsThatTriggerWaiting: [AVCoordinatedPlaybackSuspension.Reason] = []
  open var pauseSnapsToMediaTimeOfOriginator: Bool = false
  open var suspensionReasons: [AVCoordinatedPlaybackSuspension.Reason] = []
  public static var suspensionReasonsDidChangeNotification: NSNotification.Name { Notification.Name("AVPlaybackCoordinatorSuspensionReasonsDidChangeNotification") }
  open var otherParticipants: [AVCoordinatedPlaybackParticipant] = []
  public static var otherParticipantsDidChangeNotification: NSNotification.Name { Notification.Name("AVPlaybackCoordinatorOtherParticipantsDidChangeNotification") }
  open func participantLimitForWaitingOutSuspensions(withReason: AVCoordinatedPlaybackSuspension.Reason) -> Int { _idle(); return 0 }
  open func setParticipantLimit(_ a: Int, forWaitingOutSuspensionsWithReason: AVCoordinatedPlaybackSuspension.Reason) { _idle() }
  open func beginSuspension(for a: AVCoordinatedPlaybackSuspension.Reason) -> AVCoordinatedPlaybackSuspension { _idle(); return AVCoordinatedPlaybackSuspension() }
  open func expectedItemTime(atHostTime: CMTime) -> CMTime { _idle(); return .invalid }
}
open class AVCoordinatedPlaybackSuspension: NSObject, @unchecked Sendable {
  open var beginDate: Date = Date(timeIntervalSince1970: 0)
  private var _reason: AVCoordinatedPlaybackSuspension.Reason?; open var reason: AVCoordinatedPlaybackSuspension.Reason { get { _reason ?? _missing() } set { _reason = newValue } }
  open func end() { _idle() }
  open func end(proposingNewTime: CMTime) { _idle() }
}
extension AVCoordinatedPlaybackSuspension { public struct Reason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let audioSessionInterrupted = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonAudioSessionInterrupted")
  public static let coordinatedPlaybackNotPossible = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonCoordinatedPlaybackNotPossible")
  public static let playingInterstitial = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonPlayingInterstitial")
  public static let stallRecovery = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonStallRecovery")
  public static let userActionRequired = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonUserActionRequired")
  public static let userIsChangingCurrentTime = Reason(rawValue: "AVCoordinatedPlaybackSuspensionReasonUserIsChangingCurrentTime")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
open class AVCoordinatedPlaybackParticipant: NSObject, @unchecked Sendable {
  open var identifier: UUID = UUID()
  open var isReadyToPlay: Bool = false
  open var suspensionReasons: [AVCoordinatedPlaybackSuspension.Reason] = []
}
open class AVPlayerPlaybackCoordinator: NSObject, @unchecked Sendable {
  open var player: AVPlayer? = nil
  open weak var delegate: (any AVPlayerPlaybackCoordinatorDelegate)? = nil
  open var playbackCoordinationMedium: AVPlaybackCoordinationMedium? = nil
  open func coordinate(using: AVPlaybackCoordinationMedium? = nil) throws { throw _unavailable() }
}
public protocol AVPlayerPlaybackCoordinatorDelegate: NSObjectProtocol {
  func playbackCoordinator(_ a: AVPlayerPlaybackCoordinator, identifierFor: AVPlayerItem) -> String
  func playbackCoordinator(_ a: AVPlayerPlaybackCoordinator, interstitialTimeRangesFor: AVPlayerItem) -> [NSValue]
}
extension AVPlayerPlaybackCoordinatorDelegate {
  public func playbackCoordinator(_ a: AVPlayerPlaybackCoordinator, identifierFor: AVPlayerItem) -> String { "" }
  public func playbackCoordinator(_ a: AVPlayerPlaybackCoordinator, interstitialTimeRangesFor: AVPlayerItem) -> [NSValue] { [] }
}
open class AVDelegatingPlaybackCoordinator: NSObject, @unchecked Sendable {
  open var currentItemIdentifier: String? = nil
  open var playbackControlDelegate: (any AVPlaybackCoordinatorPlaybackControlDelegate)? = nil
  public convenience init(playbackControlDelegate: any AVPlaybackCoordinatorPlaybackControlDelegate) { self.init() }
  open func coordinateRateChange(to: Float, options: AVDelegatingPlaybackCoordinatorRateChangeOptions = []) { _idle() }
  open func coordinateSeek(to: CMTime, options: AVDelegatingPlaybackCoordinatorSeekOptions = []) { _idle() }
  open func transitionToItem(withIdentifier: String? = nil, proposingInitialTimingBasedOn: CMTimebase? = nil) { _idle() }
  open func reapplyCurrentItemStateToPlaybackControlDelegate() { _idle() }
}
public protocol AVPlaybackCoordinatorPlaybackControlDelegate: NSObjectProtocol {
  func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorPlayCommand, completionHandler: @escaping () -> Void)
  func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorPauseCommand, completionHandler: @escaping () -> Void)
  func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorSeekCommand, completionHandler: @escaping () -> Void)
  func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorBufferingCommand, completionHandler: @escaping () -> Void)
}
extension AVPlaybackCoordinatorPlaybackControlDelegate {
  public func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorPlayCommand, completionHandler: @escaping () -> Void) { completionHandler() }
  public func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorPauseCommand, completionHandler: @escaping () -> Void) { completionHandler() }
  public func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorSeekCommand, completionHandler: @escaping () -> Void) { completionHandler() }
  public func playbackCoordinator(_ a: AVDelegatingPlaybackCoordinator, didIssue: AVDelegatingPlaybackCoordinatorBufferingCommand, completionHandler: @escaping () -> Void) { completionHandler() }
}
public struct AVDelegatingPlaybackCoordinatorSeekOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let resumeImmediately = AVDelegatingPlaybackCoordinatorSeekOptions(rawValue: 1 << 0)
}
public struct AVDelegatingPlaybackCoordinatorRateChangeOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let playImmediately = AVDelegatingPlaybackCoordinatorRateChangeOptions(rawValue: 1 << 0)
}
open class AVDelegatingPlaybackCoordinatorPlaybackControlCommand: NSObject, @unchecked Sendable {
  open var expectedCurrentItemIdentifier: String = ""
  open var originator: AVCoordinatedPlaybackParticipant? = nil
}
open class AVDelegatingPlaybackCoordinatorPlayCommand: NSObject, @unchecked Sendable {
  open var rate: Float = 0
  open var itemTime: CMTime = .invalid
  open var hostClockTime: CMTime = .invalid
}
open class AVDelegatingPlaybackCoordinatorPauseCommand: NSObject, @unchecked Sendable {
  open var shouldBufferInAnticipationOfPlayback: Bool = false
  open var anticipatedPlaybackRate: Float = 0
}
open class AVDelegatingPlaybackCoordinatorSeekCommand: NSObject, @unchecked Sendable {
  open var shouldBufferInAnticipationOfPlayback: Bool = false
  open var anticipatedPlaybackRate: Float = 0
  open var itemTime: CMTime = .invalid
  open var completionDueDate: Date? = nil
}
open class AVDelegatingPlaybackCoordinatorBufferingCommand: NSObject, @unchecked Sendable {
  open var anticipatedPlaybackRate: Float = 0
  open var completionDueDate: Date? = nil
}
open class AVPlaybackCoordinationMedium: NSObject, @unchecked Sendable {
  open var connectedPlaybackCoordinators: [AVPlayerPlaybackCoordinator] = []
}
extension AVPlayerLayer {
  public func displayedPixelBuffer() -> CVPixelBuffer? { _idle(); return nil }
  public func displayedReadOnlyPixelBuffer() -> CVReadOnlyPixelBuffer? { _idle(); return nil }
  public func setCaptionPreviewProfileID(_ a: String, position: CGPoint, text: String? = nil) { _idle() }
  public func stopShowingCaptionPreview() { _idle() }
}
extension AVLayerVideoGravity {
}
open class AVSynchronizedLayer: NSObject, @unchecked Sendable {
  open var playerItem: AVPlayerItem? = nil
  public convenience init(playerItem: AVPlayerItem) { self.init(); self.playerItem = playerItem }
}
open class AVMediaSelection: NSObject, @unchecked Sendable {
  open var asset: AVAsset? = nil
  open func selectedMediaOption(in a: AVMediaSelectionGroup) -> AVMediaSelectionOption? { _idle(); return nil }
  open func mediaSelectionCriteriaCanBeAppliedAutomatically(to: AVMediaSelectionGroup) -> Bool { _idle(); return false }
}
open class AVMediaSelectionGroup: NSObject, @unchecked Sendable {
  open var options: [AVMediaSelectionOption] = []
  open var defaultOption: AVMediaSelectionOption? = nil
  open var allowsEmptySelection: Bool = false
  open var customMediaSelectionScheme: AVCustomMediaSelectionScheme? = nil
  open func mediaSelectionOption(withPropertyList: Any) -> AVMediaSelectionOption? { _idle(); return nil }
  public static func playableMediaSelectionOptions(from: [AVMediaSelectionOption]) -> [AVMediaSelectionOption] { _idle(); return [] }
  public static func mediaSelectionOptions(from: [AVMediaSelectionOption], with: Locale) -> [AVMediaSelectionOption] { _idle(); return [] }
  public static func mediaSelectionOptions(from: [AVMediaSelectionOption], withMediaCharacteristics: [AVMediaCharacteristic]) -> [AVMediaSelectionOption] { _idle(); return [] }
  public static func mediaSelectionOptions(from: [AVMediaSelectionOption], withoutMediaCharacteristics: [AVMediaCharacteristic]) -> [AVMediaSelectionOption] { _idle(); return [] }
  public static func mediaSelectionOptions(from: [AVMediaSelectionOption], filteredAndSortedAccordingToPreferredLanguages: [String]) -> [AVMediaSelectionOption] { _idle(); return [] }
}
open class AVMediaSelectionOption: NSObject, @unchecked Sendable {
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var mediaSubTypes: [NSNumber] = []
  open var commonMetadata: [AVMetadataItem] = []
  open var availableMetadataFormats: [String] = []
  open var isPlayable: Bool = false
  open var displayName: String = ""
  open var locale: Locale? = nil
  open var extendedLanguageTag: String? = nil
  open func hasMediaCharacteristic(_ a: AVMediaCharacteristic) -> Bool { _idle(); return false }
  open func metadata(forFormat: String) -> [AVMetadataItem] { _idle(); return [] }
  open func displayName(with: Locale) -> String { _idle(); return "" }
  open func associatedMediaSelectionOption(in a: AVMediaSelectionGroup) -> AVMediaSelectionOption? { _idle(); return nil }
  open func propertyList() -> Any { _idle(); return () }
}
open class AVMutableMediaSelection: NSObject, @unchecked Sendable {
  open func select(_ a: AVMediaSelectionOption?, in b: AVMediaSelectionGroup) { _idle() }
}
open class AVPlayerMediaSelectionCriteria: NSObject, @unchecked Sendable {
  open var preferredLanguages: [String]? = nil
  open var preferredMediaCharacteristics: [AVMediaCharacteristic]? = nil
  open var principalMediaCharacteristics: [AVMediaCharacteristic]? = nil
  public convenience init(preferredLanguages: [String]? = nil, preferredMediaCharacteristics: [AVMediaCharacteristic]? = nil) { self.init(); self.preferredLanguages = preferredLanguages; self.preferredMediaCharacteristics = preferredMediaCharacteristics }
  public convenience init(principalMediaCharacteristics: [AVMediaCharacteristic]? = nil, preferredLanguages: [String]? = nil, preferredMediaCharacteristics: [AVMediaCharacteristic]? = nil) { self.init(); self.principalMediaCharacteristics = principalMediaCharacteristics; self.preferredLanguages = preferredLanguages; self.preferredMediaCharacteristics = preferredMediaCharacteristics }
}
open class AVCustomMediaSelectionScheme: NSObject, @unchecked Sendable {
  open var availableLanguages: [String] = []
  open var selectors: [AVMediaPresentationSelector] = []
  open var shouldOfferLanguageSelection: Bool = false
  open func mediaPresentationSettings(for a: AVMediaPresentationSelector, complementaryToLanguage: String? = nil, settings: [AVMediaPresentationSetting]) -> [AVMediaPresentationSetting] { _idle(); return [] }
}
open class AVMediaPresentationSelector: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var settings: [AVMediaPresentationSetting] = []
  open func displayName(forLocaleIdentifier: String) -> String { _idle(); return "" }
}
open class AVMediaPresentationSetting: NSObject, @unchecked Sendable {
  private var _mediaCharacteristic: AVMediaCharacteristic?; open var mediaCharacteristic: AVMediaCharacteristic { get { _mediaCharacteristic ?? _missing() } set { _mediaCharacteristic = newValue } }
  open func displayName(forLocaleIdentifier: String) -> String { _idle(); return "" }
}
open class AVPlayerInterstitialEvent: NSObject, @unchecked Sendable {
  open var identifier: String = ""
  open var primaryItem: AVPlayerItem? = nil
  open var templateItems: [AVPlayerItem] = []
  private var _cue: AVPlayerInterstitialEvent.Cue?; open var cue: AVPlayerInterstitialEvent.Cue { get { _cue ?? _missing() } set { _cue = newValue } }
  open var time: CMTime = .invalid
  open var date: Date? = nil
  open var willPlayOnce: Bool = false
  open var resumptionOffset: CMTime = .invalid
  open var playoutLimit: CMTime = .invalid
  open var alignsStartWithPrimarySegmentBoundary: Bool = false
  open var alignsResumptionWithPrimarySegmentBoundary: Bool = false
  open var restrictions: AVPlayerInterstitialEvent.Restrictions = []
  open var assetListResponse: [AnyHashable : any Sendable]? = nil
  open var userDefinedAttributes: [AnyHashable : any Sendable] = [:]
  open var timelineOccupancy: AVPlayerInterstitialEvent.TimelineOccupancy = .singlePoint
  open var supplementsPrimaryContent: Bool = false
  open var contentMayVary: Bool = false
  open var plannedDuration: CMTime = .invalid
  open var skipControlLocalizedLabelBundleKey: String? = nil
  private var _skipControlTimeRange: CMTimeRange?; open var skipControlTimeRange: CMTimeRange { get { if let it = _skipControlTimeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _skipControlTimeRange = it; return it } set { _skipControlTimeRange = newValue } }
  open var scheduleIdentifier: String? = nil
  public convenience init(primaryItem: AVPlayerItem, time: CMTime) { self.init(); self.primaryItem = primaryItem; self.time = time }
  public convenience init(primaryItem: AVPlayerItem, date: Date) { self.init(); self.primaryItem = primaryItem; self.date = date }
  public convenience init(primaryItem: AVPlayerItem, identifier: String? = nil, time: CMTime, templateItems: [AVPlayerItem], restrictions: AVPlayerInterstitialEvent.Restrictions, resumptionOffset: CMTime, playoutLimit: CMTime, userDefinedAttributes: [String : Any]) { self.init(); self.primaryItem = primaryItem; self.time = time; self.templateItems = templateItems; self.restrictions = restrictions; self.resumptionOffset = resumptionOffset; self.playoutLimit = playoutLimit }
  public convenience init(primaryItem: AVPlayerItem, identifier: String? = nil, date: Date, templateItems: [AVPlayerItem], restrictions: AVPlayerInterstitialEvent.Restrictions, resumptionOffset: CMTime, playoutLimit: CMTime, userDefinedAttributes: [String : Any]) { self.init(); self.primaryItem = primaryItem; self.date = date; self.templateItems = templateItems; self.restrictions = restrictions; self.resumptionOffset = resumptionOffset; self.playoutLimit = playoutLimit }
}
extension AVPlayerInterstitialEvent { public struct Cue: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let noCue = Cue(rawValue: "EventNoCue")
  public static let joinCue = Cue(rawValue: "EventJoinCue")
  public static let leaveCue = Cue(rawValue: "EventLeaveCue")
} }
extension AVPlayerInterstitialEvent { public struct Restrictions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let constrainsSeekingForwardInPrimaryContent = Restrictions(rawValue: 1 << 0)
  public static let requiresPlaybackAtPreferredRateForAdvancement = Restrictions(rawValue: 1 << 1)
} }
extension AVPlayerInterstitialEvent { public enum TimelineOccupancy: Int, Sendable {
  case singlePoint = 0
  case fill = 1
} }
extension AVPlayerInterstitialEvent { public enum SkippableEventState: Int, Sendable {
  case eligible = 2
  case noLongerEligible = 3
  case notSkippable = 0
  case notYetEligible = 1
} }
open class AVPlayerInterstitialEventController: NSObject, @unchecked Sendable {
  open var events: [AVPlayerInterstitialEvent]! = nil
  open var localizedStringsBundle: Bundle? = nil
  open var localizedStringsTableName: String? = nil
  public convenience init(primaryPlayer: AVPlayer) { self.init() }
  open func cancelCurrentEvent(withResumptionOffset: CMTime) { _idle() }
  open func skipCurrentEvent() { _idle() }
}
open class AVPlayerInterstitialEventMonitor: NSObject, @unchecked Sendable {
  open var currentEvent: AVPlayerInterstitialEvent? = nil
  public static var currentEventDidChangeNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorCurrentEventDidChangeNotification") }
  open var events: [AVPlayerInterstitialEvent] = []
  public static var eventsDidChangeNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorEventsDidChangeNotification") }
  public static var interstitialEventWasUnscheduledNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorInterstitialEventWasUnscheduledNotification") }
  public static var interstitialEventWasUnscheduledEventKey: String { "" }
  public static var interstitialEventWasUnscheduledErrorKey: String { "" }
  public static var interstitialEventDidFinishNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorInterstitialEventDidFinishNotification") }
  public static var interstitialEventDidFinishEventKey: String { "" }
  public static var interstitialEventDidFinishPlayoutTimeKey: String { "" }
  public static var interstitialEventDidFinishDidPlayEntireEventKey: String { "" }
  public static var assetListResponseStatusDidChangeNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorAssetListResponseStatusDidChangeNotification") }
  public static var assetListResponseStatusDidChangeEventKey: String { "" }
  public static var assetListResponseStatusDidChangeStatusKey: String { "" }
  public static var assetListResponseStatusDidChangeErrorKey: String { "" }
  public static var currentEventSkippableStateDidChangeNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorCurrentEventSkippableStateDidChangeNotification") }
  public static var currentEventSkippableStateDidChangeEventKey: String { "" }
  public static var currentEventSkippableStateDidChangeStateKey: String { "" }
  public static var currentEventSkippableStateDidChangeSkipControlLabelKey: String { "" }
  public static var currentEventSkippedNotification: NSNotification.Name { Notification.Name("AVPlayerInterstitialEventMonitorCurrentEventSkippedNotification") }
  public static var currentEventSkippedEventKey: String { "" }
  open var currentEventSkipControlLabel: String? = nil
  open var currentEventSkippableState: AVPlayerInterstitialEvent.SkippableEventState = .eligible
  open var primaryPlayer: AVPlayer? = nil
  private var _interstitialPlayer: AVQueuePlayer?; open var interstitialPlayer: AVQueuePlayer { get { if let it = _interstitialPlayer { return it }; let it: AVQueuePlayer = AVQueuePlayer(); _interstitialPlayer = it; return it } set { _interstitialPlayer = newValue } }
  public convenience init(primaryPlayer: AVPlayer) { self.init(); self.primaryPlayer = primaryPlayer }
}
public enum AVPlayerInterstitialEventAssetListResponseStatus: Int, Sendable {
  case available = 0
  case cleared = 1
  case unavailable = 2
}
extension AVPlayerInterstitialEventMonitor { public struct ScheduleRequestCompleted: @unchecked Sendable {
  public var scheduleIdentifier: String = ""
  private var _result: Result<Data, any Error>?; public var result: Result<Data, any Error> { get { _result ?? _missing() } set { _result = newValue } }
  init() {}
} }
open class AVPlayerItemIntegratedTimeline: NSObject, @unchecked Sendable {
  private var _currentSnapshot: AVPlayerItemIntegratedTimelineSnapshot?; open var currentSnapshot: AVPlayerItemIntegratedTimelineSnapshot { get { if let it = _currentSnapshot { return it }; let it: AVPlayerItemIntegratedTimelineSnapshot = AVPlayerItemIntegratedTimelineSnapshot(); _currentSnapshot = it; return it } set { _currentSnapshot = newValue } }
  public static var snapshotsOutOfSyncNotification: NSNotification.Name { Notification.Name("AVPlayerItemIntegratedTimelineSnapshotsOutOfSyncNotification") }
  public static var snapshotsOutOfSyncReasonKey: String { "" }
  open var currentTime: CMTime = .invalid
  open var currentDate: Date? = nil
  open func periodicTimes(forInterval: CMTime) -> AVPlayerItemIntegratedTimeline.PeriodicTimes { _idle(); return AVPlayerItemIntegratedTimeline.PeriodicTimes() }
  open func boundaryTimes(for a: AVPlayerItemSegment, offsetsIntoSegment: [CMTime]) -> AVPlayerItemIntegratedTimeline.BoundaryTimes { _idle(); return AVPlayerItemIntegratedTimeline.BoundaryTimes() }
}
open class AVPlayerItemIntegratedTimelineSnapshot: NSObject, @unchecked Sendable {
  open var duration: CMTime = .invalid
  open var currentSegment: AVPlayerItemSegment? = nil
  open var segments: [AVPlayerItemSegment] = []
  open var currentTime: CMTime = .invalid
  open var currentDate: Date? = nil
  open func segmentAndOffsetIntoSegment(forTimelineTime: CMTime) -> (AVPlayerItemSegment, CMTime) { _missing("segmentAndOffsetIntoSegment") }
}
open class AVPlayerItemSegment: NSObject, @unchecked Sendable {
  open var segmentType: AVPlayerItemSegment.SegmentType = .primary
  private var _timeMapping: CMTimeMapping?; open var timeMapping: CMTimeMapping { get { _timeMapping ?? _missing() } set { _timeMapping = newValue } }
  open var loadedTimeRanges: [CMTimeRange] = []
  open var startDate: Date? = nil
  open var interstitialEvent: AVPlayerInterstitialEvent? = nil
}
extension AVPlayerItemSegment { public enum SegmentType: Int, Sendable {
  case primary = 0
  case interstitial = 1
} }
public struct AVPlayerIntegratedTimelineSnapshotsOutOfSyncReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let segmentsChanged = AVPlayerIntegratedTimelineSnapshotsOutOfSyncReason(rawValue: "AVPlayerIntegratedTimelineSnapshotsOutOfSyncReasonSegmentsChanged")
  public static let currentSegmentChanged = AVPlayerIntegratedTimelineSnapshotsOutOfSyncReason(rawValue: "AVPlayerIntegratedTimelineSnapshotsOutOfSyncReasonCurrentSegmentChanged")
  public static let loadedTimeRangesChanged = AVPlayerIntegratedTimelineSnapshotsOutOfSyncReason(rawValue: "AVPlayerIntegratedTimelineSnapshotsOutOfSyncReasonLoadedTimeRangesChanged")
}
extension AVPlayerItemIntegratedTimeline { public struct BoundaryTimes: @unchecked Sendable {
  init() {}
} }
extension AVPlayerItemIntegratedTimeline.BoundaryTimes { public struct Iterator: @unchecked Sendable {
  init() {}
} }
extension AVPlayerItemIntegratedTimeline { public struct PeriodicTimes: @unchecked Sendable {
  init() {}
} }
extension AVPlayerItemIntegratedTimeline.PeriodicTimes { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public protocol AVPlayerItemIntegratedTimelineObserver {
}
public struct AVMetrics: @unchecked Sendable {
  init() {}
}
public struct AVMergedMetrics: @unchecked Sendable {
  init() {}
}
open class AVVideoPerformanceMetrics: NSObject, @unchecked Sendable {
  open var numberOfCorruptedFrames: Int = 0
  open var numberOfDroppedFrames: Int = 0
  open var numberOfFramesDisplayedUsingOptimizedCompositing: Int = 0
  open var totalAccumulatedFrameDelay: TimeInterval = 0
  open var totalNumberOfFrames: Int = 0
}
public protocol AVMetricEventStreamPublisher {
}
open class AVMetricEvent: NSObject, @unchecked Sendable {
  open var date: Date = Date(timeIntervalSince1970: 0)
  open var mediaTime: CMTime = .invalid
  open var sessionID: String? = nil
}
open class AVMetricErrorEvent: NSObject, @unchecked Sendable {
  private var _error: (any Error)?; open var error: any Error { get { _error ?? _missing() } set { _error = newValue } }
  open var didRecover: Bool = false
}
open class AVMetricMediaResourceRequestEvent: NSObject, @unchecked Sendable {
  open var byteRange: NSRange = NSRange()
  open var errorEvent: AVMetricErrorEvent? = nil
  open var networkTransactionMetrics: URLSessionTaskMetrics? = nil
  open var requestEndTime: Date = Date(timeIntervalSince1970: 0)
  open var requestStartTime: Date = Date(timeIntervalSince1970: 0)
  open var responseEndTime: Date = Date(timeIntervalSince1970: 0)
  open var responseStartTime: Date = Date(timeIntervalSince1970: 0)
  open var serverAddress: String? = nil
  open var url: URL? = nil
  open var wasReadFromCache: Bool = false
}
open class AVMetricContentKeyRequestEvent: NSObject, @unchecked Sendable {
  private var _contentKeySpecifier: AVContentKeySpecifier?; open var contentKeySpecifier: AVContentKeySpecifier { get { if let it = _contentKeySpecifier { return it }; let it: AVContentKeySpecifier = AVContentKeySpecifier(); _contentKeySpecifier = it; return it } set { _contentKeySpecifier = newValue } }
  open var isClientInitiated: Bool = false
  open var mediaResourceRequestEvent: AVMetricMediaResourceRequestEvent? = nil
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
}
open class AVMetricHLSMediaSegmentRequestEvent: NSObject, @unchecked Sendable {
  open var byteRange: NSRange = NSRange()
  open var indexFileURL: URL = URL(fileURLWithPath: "/")
  open var isMapSegment: Bool = false
  open var mediaResourceRequestEvent: AVMetricMediaResourceRequestEvent? = nil
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var segmentDuration: TimeInterval = 0
  open var url: URL? = nil
}
open class AVMetricHLSPlaylistRequestEvent: NSObject, @unchecked Sendable {
  open var isMultivariantPlaylist: Bool = false
  open var mediaResourceRequestEvent: AVMetricMediaResourceRequestEvent? = nil
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var url: URL? = nil
}
open class AVMetricPlayerItemVariantSwitchStartEvent: NSObject, @unchecked Sendable {
  open var fromVariant: AVAssetVariant? = nil
  open var loadedTimeRanges: [CMTimeRange] = []
  private var _toVariant: AVAssetVariant?; open var toVariant: AVAssetVariant { get { if let it = _toVariant { return it }; let it: AVAssetVariant = AVAssetVariant(); _toVariant = it; return it } set { _toVariant = newValue } }
  private var _audioRendition: AVMetricMediaRendition?; open var audioRendition: AVMetricMediaRendition { get { if let it = _audioRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _audioRendition = it; return it } set { _audioRendition = newValue } }
  private var _videoRendition: AVMetricMediaRendition?; open var videoRendition: AVMetricMediaRendition { get { if let it = _videoRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _videoRendition = it; return it } set { _videoRendition = newValue } }
  private var _subtitleRendition: AVMetricMediaRendition?; open var subtitleRendition: AVMetricMediaRendition { get { if let it = _subtitleRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _subtitleRendition = it; return it } set { _subtitleRendition = newValue } }
}
open class AVMetricPlayerItemVariantSwitchEvent: NSObject, @unchecked Sendable {
  open var didSucceed: Bool = false
  open var fromVariant: AVAssetVariant? = nil
  open var loadedTimeRanges: [CMTimeRange] = []
  private var _toVariant: AVAssetVariant?; open var toVariant: AVAssetVariant { get { if let it = _toVariant { return it }; let it: AVAssetVariant = AVAssetVariant(); _toVariant = it; return it } set { _toVariant = newValue } }
  private var _audioRendition: AVMetricMediaRendition?; open var audioRendition: AVMetricMediaRendition { get { if let it = _audioRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _audioRendition = it; return it } set { _audioRendition = newValue } }
  private var _videoRendition: AVMetricMediaRendition?; open var videoRendition: AVMetricMediaRendition { get { if let it = _videoRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _videoRendition = it; return it } set { _videoRendition = newValue } }
  private var _subtitleRendition: AVMetricMediaRendition?; open var subtitleRendition: AVMetricMediaRendition { get { if let it = _subtitleRendition { return it }; let it: AVMetricMediaRendition = AVMetricMediaRendition(); _subtitleRendition = it; return it } set { _subtitleRendition = newValue } }
}
open class AVMetricMediaRendition: NSObject, @unchecked Sendable {
  open var stableID: String? = nil
  open var url: URL? = nil
}
open class AVMetricPlayerItemStallEvent: NSObject, @unchecked Sendable {
}
open class AVMetricPlayerItemLikelyToKeepUpEvent: NSObject, @unchecked Sendable {
  open var loadedTimeRanges: [CMTimeRange] = []
  open var timeTaken: TimeInterval = 0
  open var variant: AVAssetVariant? = nil
}
open class AVMetricPlayerItemInitialLikelyToKeepUpEvent: NSObject, @unchecked Sendable {
  open var contentKeyRequestEvents: [AVMetricContentKeyRequestEvent] = []
  open var mediaSegmentRequestEvents: [AVMetricHLSMediaSegmentRequestEvent] = []
  open var playlistRequestEvents: [AVMetricHLSPlaylistRequestEvent] = []
}
open class AVMetricPlayerItemPlaybackSummaryEvent: NSObject, @unchecked Sendable {
  open var errorEvent: AVMetricErrorEvent? = nil
  open var mediaResourceRequestCount: Int = 0
  open var playbackDuration: Int = 0
  open var recoverableErrorCount: Int = 0
  open var stallCount: Int = 0
  open var timeSpentInInitialStartup: TimeInterval = 0
  open var timeSpentRecoveringFromStall: TimeInterval = 0
  open var timeWeightedAverageBitrate: Int = 0
  open var timeWeightedPeakBitrate: Int = 0
  open var variantSwitchCount: Int = 0
}
open class AVMetricPlayerItemRateChangeEvent: NSObject, @unchecked Sendable {
  open var previousRate: Double = 0
  open var rate: Double = 0
  open var variant: AVAssetVariant? = nil
}
open class AVMetricPlayerItemSeekDidCompleteEvent: NSObject, @unchecked Sendable {
  open var didSeekInBuffer: Bool = false
}
open class AVMetricPlayerItemSeekEvent: NSObject, @unchecked Sendable {
}
public enum AVMetricPlaybackMode: Int, Sendable {
  case local = 0
  case airPlayVideo = 1
}
open class AVMetricPlaybackModeSwitchEvent: NSObject, @unchecked Sendable {
  open var mode: AVMetricPlaybackMode = .local
}
open class AVMetricDownloadSummaryEvent: NSObject, @unchecked Sendable {
  open var downloadDuration: TimeInterval = 0
  open var bytesDownloadedCount: Int = 0
  open var mediaResourceRequestCount: Int = 0
  open var recoverableErrorCount: Int = 0
  open var variants: [AVAssetVariant] = []
  open var errorEvent: AVMetricErrorEvent? = nil
}
open class AVMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem] = []
  open var uniqueID: String? = nil
  open var classifyingLabel: String? = nil
}
open class AVTimedMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  public convenience init(items: [AVMetadataItem], timeRange: CMTimeRange) { self.init(); self.items = items; self.timeRange = timeRange }
  public convenience init?(sampleBuffer: CMSampleBuffer) { self.init() }
  open func copyFormatDescription() -> CMMetadataFormatDescription? { _idle(); return nil }
}
open class AVMutableTimedMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
}
open class AVDateRangeMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem] = []
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date? = nil
  public convenience init(items: [AVMetadataItem], start: Date, end: Date? = nil) { self.init(); self.items = items }
  public convenience init(items: [AVMetadataItem], startDate: Date, endDate: Date? = nil) { self.init(); self.items = items; self.startDate = startDate; self.endDate = endDate }
}
open class AVMutableDateRangeMetadataGroup: NSObject, @unchecked Sendable {
  open var items: [AVMetadataItem] = []
  open var startDate: Date = Date(timeIntervalSince1970: 0)
  open var endDate: Date? = nil
}
open class AVPlayerItemMediaDataCollector: NSObject, @unchecked Sendable {
}
open class AVPlayerItemMetadataCollector: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVPlayerItemMetadataCollectorPushDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  public convenience init(identifiers: [String]? = nil, classifyingLabels: [String]? = nil) { self.init() }
  open func setDelegate(_ a: (any AVPlayerItemMetadataCollectorPushDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
public protocol AVPlayerItemMetadataCollectorPushDelegate: NSObjectProtocol {
  func metadataCollector(_ a: AVPlayerItemMetadataCollector, didCollect: [AVDateRangeMetadataGroup], indexesOfNewGroups: IndexSet, indexesOfModifiedGroups: IndexSet)
}
extension AVPlayerItemMetadataCollectorPushDelegate {
  public func metadataCollector(_ a: AVPlayerItemMetadataCollector, didCollect: [AVDateRangeMetadataGroup], indexesOfNewGroups: IndexSet, indexesOfModifiedGroups: IndexSet) {  }
}
open class AVPlayerVideoOutput: NSObject, @unchecked Sendable {
  public convenience init(specification: AVVideoOutputSpecification) { self.init() }
  open func sample(forHostTime: CMTime) -> AVPlayerVideoOutput.Sample? { _idle(); return nil }
  open func taggedBuffers(forHostTime: CMTime) -> (taggedBufferGroup: [CMTaggedBuffer], presentationTime: CMTime, activeConfiguration: AVPlayerVideoOutput.Configuration)? { _idle(); return nil }
}
extension AVPlayerVideoOutput { public struct Sample: @unchecked Sendable {
  private var _activeConfiguration: AVPlayerVideoOutput.Configuration?; public var activeConfiguration: AVPlayerVideoOutput.Configuration { get { _activeConfiguration ?? AVPlayerVideoOutput.Configuration() } set { _activeConfiguration = newValue } }
  public var presentationTime: CMTime = .invalid
  public var taggedBuffers: [CMTaggedDynamicBuffer] = []
  init() {}
} }
extension AVPlayerVideoOutput { open class Configuration: NSObject, @unchecked Sendable {
  open var sourcePlayerItem: AVPlayerItem? = nil
  open var dataChannelDescription: [[CMTag]] = []
  open var activationTime: CMTime = .invalid
  open var preferredTransform: CGAffineTransform = .identity
} }
open class AVVideoOutputSpecification: NSObject, @unchecked Sendable {
  open var defaultOutputSettings: [String : any Sendable]? = nil
  open var defaultPixelBufferAttributes: [String : Any]? = nil
  open var preferredTagCollections: [[CMTag]] = []
  public convenience init(tagCollections: [[CMTag]]) { self.init() }
  open func setOutputSettings(_ a: [String : any Sendable]?, for b: [CMTag]) { _idle() }
  open func setOutputPixelBufferAttributes(_ a: [String : Any]?, for b: [CMTag]) { _idle() }
}
open class AVPlayerItemOutput: NSObject, @unchecked Sendable {
  open var suppressesPlayerRendering: Bool = false
  open func itemTime(forHostTime: CFTimeInterval) -> CMTime { _idle(); return .invalid }
  open func itemTime(forMachAbsoluteTime: Int64) -> CMTime { _idle(); return .invalid }
  open func itemTime(for a: CVTimeStamp) -> CMTime { _idle(); return .invalid }
}
open class AVPlayerItemVideoOutput: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVPlayerItemOutputPullDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  public convenience init(pixelBufferAttributes: [String : any Sendable]? = nil) { self.init() }
  public convenience init(pixelBufferAttributes: CVPixelBufferAttributes) { self.init() }
  public convenience init(outputSettings: [String : any Sendable]? = nil) { self.init() }
  open func setDelegate(_ a: (any AVPlayerItemOutputPullDelegate)?, queue: DispatchQueue? = nil) { _idle() }
  open func requestNotificationOfMediaDataChange(withAdvanceInterval: TimeInterval) { _idle() }
  open func hasNewPixelBuffer(forItemTime: CMTime) -> Bool { _idle(); return false }
  open func copyPixelBuffer(forItemTime: CMTime, itemTimeForDisplay: UnsafeMutablePointer<CMTime>? = nil) -> CVPixelBuffer? { _idle(); return nil }
  open func pixelBufferAndDisplayTime(forItemTime: CMTime) -> (pixelBuffer: CVReadOnlyPixelBuffer?, itemTimeForDisplay: CMTime) { _missing("pixelBufferAndDisplayTime") }
}
public protocol AVPlayerItemOutputPullDelegate: NSObjectProtocol {
  func outputMediaDataWillChange(_ a: AVPlayerItemOutput)
  func outputSequenceWasFlushed(_ a: AVPlayerItemOutput)
}
extension AVPlayerItemOutputPullDelegate {
  public func outputMediaDataWillChange(_ a: AVPlayerItemOutput) {  }
  public func outputSequenceWasFlushed(_ a: AVPlayerItemOutput) {  }
}
open class AVPlayerItemLegibleOutput: NSObject, @unchecked Sendable {
  private var _textStylingResolution: AVPlayerItemLegibleOutput.TextStylingResolution?; open var textStylingResolution: AVPlayerItemLegibleOutput.TextStylingResolution { get { _textStylingResolution ?? _missing() } set { _textStylingResolution = newValue } }
  open weak var delegate: (any AVPlayerItemLegibleOutputPushDelegate)? = nil
  open var advanceIntervalForDelegateInvocation: TimeInterval = 0
  open var delegateQueue: DispatchQueue? = nil
  public convenience init(mediaSubtypesForNativeRepresentation: [NSNumber]) { self.init() }
  open func setDelegate(_ a: (any AVPlayerItemLegibleOutputPushDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
extension AVPlayerItemLegibleOutput { public struct TextStylingResolution: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = TextStylingResolution(rawValue: "default")
  public static let sourceAndRulesOnly = TextStylingResolution(rawValue: "AVPlayerItemLegibleOutputTextStylingResolutionSourceAndRulesOnly")
} }
public protocol AVPlayerItemLegibleOutputPushDelegate: NSObjectProtocol {
  func legibleOutput(_ a: AVPlayerItemLegibleOutput, didOutputAttributedStrings: [NSAttributedString], nativeSampleBuffers: [Any], forItemTime: CMTime)
}
extension AVPlayerItemLegibleOutputPushDelegate {
  public func legibleOutput(_ a: AVPlayerItemLegibleOutput, didOutputAttributedStrings: [NSAttributedString], nativeSampleBuffers: [Any], forItemTime: CMTime) {  }
}
open class AVPlayerItemRenderedLegibleOutput: NSObject, @unchecked Sendable {
  open var advanceIntervalForDelegateInvocation: TimeInterval = 0
  open var videoDisplaySize: CGSize = .zero
  open weak var delegate: (any AVPlayerItemRenderedLegibleOutputPushDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  public convenience init(videoDisplay: CGSize) { self.init() }
  public convenience init(videoDisplaySize: CGSize) { self.init(); self.videoDisplaySize = videoDisplaySize }
  open func setDelegate(_ a: (any AVPlayerItemRenderedLegibleOutputPushDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
public protocol AVPlayerItemRenderedLegibleOutputPushDelegate: NSObjectProtocol {
  func renderedLegibleOutput(_ a: AVPlayerItemRenderedLegibleOutput, didOutputRenderedCaptionImages: [AVRenderedCaptionImage], forItemTime: CMTime)
}
extension AVPlayerItemRenderedLegibleOutputPushDelegate {
  public func renderedLegibleOutput(_ a: AVPlayerItemRenderedLegibleOutput, didOutputRenderedCaptionImages: [AVRenderedCaptionImage], forItemTime: CMTime) {  }
}
open class AVRenderedCaptionImage: NSObject, @unchecked Sendable {
  private var _pixelBuffer: CVPixelBuffer?; open var pixelBuffer: CVPixelBuffer { get { _pixelBuffer ?? _missing() } set { _pixelBuffer = newValue } }
  private var _readOnlyPixelBuffer: CVReadOnlyPixelBuffer?; open var readOnlyPixelBuffer: CVReadOnlyPixelBuffer { get { _readOnlyPixelBuffer ?? _missing() } set { _readOnlyPixelBuffer = newValue } }
  open var position: CGPoint = .zero
}
open class AVPlayerItemMetadataOutput: NSObject, @unchecked Sendable {
  open var advanceIntervalForDelegateInvocation: TimeInterval = 0
  open weak var delegate: (any AVPlayerItemMetadataOutputPushDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  public convenience init(identifiers: [String]? = nil) { self.init() }
  open func setDelegate(_ a: (any AVPlayerItemMetadataOutputPushDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
public protocol AVPlayerItemMetadataOutputPushDelegate: NSObjectProtocol {
  func metadataOutput(_ a: AVPlayerItemMetadataOutput, didOutputTimedMetadataGroups: [AVTimedMetadataGroup], from: AVPlayerItemTrack?)
}
extension AVPlayerItemMetadataOutputPushDelegate {
  public func metadataOutput(_ a: AVPlayerItemMetadataOutput, didOutputTimedMetadataGroups: [AVTimedMetadataGroup], from: AVPlayerItemTrack?) {  }
}
public protocol AVPlayerItemOutputPushDelegate: NSObjectProtocol {
  func outputSequenceWasFlushed(_ a: AVPlayerItemOutput)
}
extension AVPlayerItemOutputPushDelegate {
  public func outputSequenceWasFlushed(_ a: AVPlayerItemOutput) {  }
}
open class AVPlayerItemSampleBufferOutput: NSObject, @unchecked Sendable {
  public convenience init(configuration: AVPlayerItemSampleBufferOutputConfiguration? = nil) { self.init() }
  open func nextAvailableSampleBuffer() -> AVPlayerItemSampleBufferOutput.SampleBufferInSequence? { _idle(); return nil }
  open func nextSampleBuffer() async -> AVPlayerItemSampleBufferOutput.SampleBufferInSequence? { _idle(); return nil }
}
extension AVPlayerItemSampleBufferOutput { public struct SampleBufferInSequence: @unchecked Sendable {
  public var sequenceWasRestarted: Bool = false
  init() {}
} }
open class AVPlayerItemSampleBufferOutputConfiguration: NSObject, @unchecked Sendable {
}
open class AVPlayerItemSampleBufferOutputAudioConfiguration: NSObject, @unchecked Sendable {
  open var requestedAudioFormat: CMFormatDescription? = nil
}
open class AVAssetPlaybackAssistant: NSObject, @unchecked Sendable {
  public convenience init(asset: AVAsset) { self.init() }
  open func loadPlaybackConfigurationOptions(completionHandler: @escaping ([AVAssetPlaybackConfigurationOption]) -> Void) { _idle(); return completionHandler([]) }
}
public struct AVAssetPlaybackConfigurationOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let stereoVideo = AVAssetPlaybackConfigurationOption(rawValue: "AVAssetPlaybackConfigurationOptionStereoVideo")
  public static let stereoMultiviewVideo = AVAssetPlaybackConfigurationOption(rawValue: "AVAssetPlaybackConfigurationOptionStereoMultiviewVideo")
  public static let spatialVideo = AVAssetPlaybackConfigurationOption(rawValue: "AVAssetPlaybackConfigurationOptionSpatialVideo")
  public static let appleImmersiveVideo = AVAssetPlaybackConfigurationOption(rawValue: "appleImmersiveVideo")
  public static let nonRectilinearProjection = AVAssetPlaybackConfigurationOption(rawValue: "AVAssetPlaybackConfigurationOptionNonRectilinearProjection")
}
open class AVAssetDownloadURLSession: NSObject, @unchecked Sendable {
  public convenience init(configuration: URLSessionConfiguration, assetDownloadDelegate: (any AVAssetDownloadDelegate)? = nil, delegateQueue: OperationQueue? = nil) { self.init() }
  open func makeAssetDownloadTask(downloadConfiguration: AVAssetDownloadConfiguration) -> AVAssetDownloadTask { _idle(); return AVAssetDownloadTask() }
  open func makeAssetDownloadTask(asset: AVURLAsset, assetTitle: String, assetArtworkData: Data? = nil, options: [String : Any]? = nil) -> AVAssetDownloadTask? { _idle(); return nil }
  open func aggregateAssetDownloadTask(with: AVURLAsset, mediaSelections: [AVMediaSelection], assetTitle: String, assetArtworkData: Data? = nil, options: [String : Any]? = nil) -> AVAggregateAssetDownloadTask? { _idle(); return nil }
  open func makeAssetDownloadTask(asset: AVURLAsset, destinationURL: URL, options: [String : Any]? = nil) -> AVAssetDownloadTask? { _idle(); return nil }
}
public protocol AVAssetDownloadDelegate: NSObjectProtocol {
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didResolve: AVMediaSelection)
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didLoad: CMTimeRange, totalTimeRangesLoaded: [NSValue], timeRangeExpectedToLoad: CMTimeRange)
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didFinishDownloadingTo: URL)
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, willDownloadVariants: [AVAssetVariant])
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, willDownloadTo: URL)
  func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didReceive: AVMetricEvent)
  func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, willDownloadTo: URL)
  func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, didLoad: CMTimeRange, totalTimeRangesLoaded: [NSValue], timeRangeExpectedToLoad: CMTimeRange, for f: AVMediaSelection)
  func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, didCompleteFor: AVMediaSelection)
}
extension AVAssetDownloadDelegate {
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didResolve: AVMediaSelection) {  }
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didLoad: CMTimeRange, totalTimeRangesLoaded: [NSValue], timeRangeExpectedToLoad: CMTimeRange) {  }
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didFinishDownloadingTo: URL) {  }
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, willDownloadVariants: [AVAssetVariant]) {  }
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, willDownloadTo: URL) {  }
  public func urlSession(_ a: URLSession, assetDownloadTask: AVAssetDownloadTask, didReceive: AVMetricEvent) {  }
  public func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, willDownloadTo: URL) {  }
  public func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, didLoad: CMTimeRange, totalTimeRangesLoaded: [NSValue], timeRangeExpectedToLoad: CMTimeRange, for f: AVMediaSelection) {  }
  public func urlSession(_ a: URLSession, aggregateAssetDownloadTask: AVAggregateAssetDownloadTask, didCompleteFor: AVMediaSelection) {  }
}
open class AVAssetDownloadConfiguration: NSObject, @unchecked Sendable {
  open var artworkData: Data? = nil
  private var _primaryContentConfiguration: AVAssetDownloadContentConfiguration?; open var primaryContentConfiguration: AVAssetDownloadContentConfiguration { get { if let it = _primaryContentConfiguration { return it }; let it: AVAssetDownloadContentConfiguration = AVAssetDownloadContentConfiguration(); _primaryContentConfiguration = it; return it } set { _primaryContentConfiguration = newValue } }
  open var auxiliaryContentConfigurations: [AVAssetDownloadContentConfiguration] = []
  open var optimizesAuxiliaryContentConfigurations: Bool = false
  open var downloadsInterstitialAssets: Bool = false
  public convenience init(asset: AVURLAsset, title: String) { self.init() }
  open func setInterstitialMediaSelectionCriteria(_ a: [AVPlayerMediaSelectionCriteria], forMediaCharacteristic: AVMediaCharacteristic) { _idle() }
}
open class AVAssetDownloadContentConfiguration: NSObject, @unchecked Sendable {
  open var variantQualifiers: [AVAssetVariantQualifier] = []
  open var mediaSelections: [AVMediaSelection] = []
}
open class AVAssetVariantQualifier: NSObject, @unchecked Sendable {
  public convenience init(variant: AVAssetVariant) { self.init() }
  public convenience init(predicate: NSPredicate) { self.init() }
  public static func predicate(forBinauralAudio: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forBinauralAudio: Bool, mediaSelectionOption: AVMediaSelectionOption? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forDownmixAudio: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forDownmixAudio: Bool, mediaSelectionOption: AVMediaSelectionOption? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forImmersiveAudio: Bool) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicate(forImmersiveAudio: Bool, mediaSelectionOption: AVMediaSelectionOption? = nil) -> NSPredicate { _idle(); return NSPredicate(value: true) }
}
open class AVAssetVariant: NSObject, @unchecked Sendable {
  open var audioAttributes: AVAssetVariant.AudioAttributes? = nil
  open var videoAttributes: AVAssetVariant.VideoAttributes? = nil
  open var averageBitRate: Double? = nil
  open var peakBitRate: Double? = nil
  open var url: URL = URL(fileURLWithPath: "/")
}
extension AVAssetVariant { open class AudioAttributes: NSObject, @unchecked Sendable {
  open var formatIDs: [AudioFormatID] = []
  open func renditionSpecificAttributes(for a: AVMediaSelectionOption) -> AVAssetVariant.AudioAttributes.RenditionSpecificAttributes? { _idle(); return nil }
} }
extension AVAssetVariant.AudioAttributes { open class RenditionSpecificAttributes: NSObject, @unchecked Sendable {
  open var channelCount: Int? = nil
  open var isBinaural: Bool = false
  open var isImmersive: Bool = false
  open var isDownmix: Bool = false
} }
extension AVAssetVariant { open class VideoAttributes: NSObject, @unchecked Sendable {
  open var codecTypes: [CMVideoCodecType] = []
  open var nominalFrameRate: Double? = nil
  open var presentationSize: CGSize = .zero
  private var _videoRange: AVVideoRange?; open var videoRange: AVVideoRange { get { _videoRange ?? _missing() } set { _videoRange = newValue } }
  open var videoLayoutAttributes: [AVAssetVariant.VideoAttributes.LayoutAttributes] = []
} }
public struct AVVideoRange: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let pq = AVVideoRange(rawValue: "AVVideoRangePQ")
  public static let hlg = AVVideoRange(rawValue: "AVVideoRangeHLG")
  public static let sdr = AVVideoRange(rawValue: "AVVideoRangeSDR")
}
extension AVAssetVariant.VideoAttributes { open class LayoutAttributes: NSObject, @unchecked Sendable {
  private var _stereoViewComponents: CMStereoViewComponents?; open var stereoViewComponents: CMStereoViewComponents { get { _stereoViewComponents ?? _missing() } set { _stereoViewComponents = newValue } }
  private var _projectionType: CMProjectionType?; open var projectionType: CMProjectionType { get { _projectionType ?? _missing() } set { _projectionType = newValue } }
} }
open class AVAssetDownloadTask: NSObject, @unchecked Sendable {
  open var loadedTimeRanges: [NSValue] = []
  open var options: [String : Any]? = nil
  open var destinationURL: URL = URL(fileURLWithPath: "/")
}
open class AVAggregateAssetDownloadTask: NSObject, @unchecked Sendable {
}
open class AVAssetDownloadStorageManager: NSObject, @unchecked Sendable {
  private static let _shared = AVAssetDownloadStorageManager()
  public static func shared() -> AVAssetDownloadStorageManager { _idle(); return _shared }
  open func storageManagementPolicy(for a: URL) -> AVAssetDownloadStorageManagementPolicy? { _idle(); return nil }
  open func setStorageManagementPolicy(_ a: AVAssetDownloadStorageManagementPolicy, for b: URL) { _idle() }
}
open class AVAssetDownloadStorageManagementPolicy: NSObject, @unchecked Sendable {
  open var expirationDate: Date = Date(timeIntervalSince1970: 0)
  private var _priority: AVAssetDownloadedAssetEvictionPriority?; open var priority: AVAssetDownloadedAssetEvictionPriority { get { _priority ?? _missing() } set { _priority = newValue } }
}
open class AVMutableAssetDownloadStorageManagementPolicy: NSObject, @unchecked Sendable {
  open var expirationDate: Date = Date(timeIntervalSince1970: 0)
  private var _priority: AVAssetDownloadedAssetEvictionPriority?; open var priority: AVAssetDownloadedAssetEvictionPriority { get { _priority ?? _missing() } set { _priority = newValue } }
}
public struct AVAssetDownloadedAssetEvictionPriority: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let `default` = AVAssetDownloadedAssetEvictionPriority(rawValue: "default")
  public static let important = AVAssetDownloadedAssetEvictionPriority(rawValue: "important")
}
extension AVAssetCache {
  public func mediaSelectionOptions(in a: AVMediaSelectionGroup) -> [AVMediaSelectionOption] { _idle(); return [] }
  public func mediaPresentationLanguages(for a: AVMediaSelectionGroup) -> [String] { _idle(); return [] }
  public func mediaPresentationSettings(for a: AVMediaSelectionGroup) -> [AVMediaPresentationSelector : [AVMediaPresentationSetting]] { _idle(); return [:] }
}
open class AVRouteDetector: NSObject, @unchecked Sendable {
  open var isRouteDetectionEnabled: Bool = false
  open var multipleRoutesDetected: Bool = false
  open var detectsCustomRoutes: Bool = false
}
extension AVAssetResourceLoader {
}
extension AVAssetResourceLoaderDelegate {
  public func resourceLoader(_ a: AVAssetResourceLoader, shouldWaitForRenewalOfRequestedResource: AVAssetResourceRenewalRequest) -> Bool { false }
  public func resourceLoader(_ a: AVAssetResourceLoader, shouldWaitForResponseTo: URLAuthenticationChallenge) -> Bool { false }
}
extension AVAssetResourceLoadingRequest {
  public func streamingContentKeyRequestData(forApp: Data, contentIdentifier: Data, options: [String : Any]? = nil) throws -> Data { throw _unavailable() }
  public func persistentContentKey(fromKeyVendorResponse: Data, options: [String : Any]? = nil) throws -> Data { throw _unavailable() }
  public func finishLoading(with: URLResponse? = nil, data: Data? = nil, redirect: URLRequest? = nil) { _idle() }
}
open class AVAssetResourceRenewalRequest: NSObject, @unchecked Sendable {
}
open class AVAssetResourceLoadingRequestor: NSObject, @unchecked Sendable {
  open var providesExpiredSessionReports: Bool = false
}
extension AVAssetResourceLoadingDataRequest {
}
open class AVContentKeySession: NSObject, @unchecked Sendable {
  private var _keySystem: AVContentKeySystem?; open var keySystem: AVContentKeySystem { get { _keySystem ?? _missing() } set { _keySystem = newValue } }
  open var storageURL: URL? = nil
  open weak var delegate: (any AVContentKeySessionDelegate)? = nil
  open var delegateQueue: DispatchQueue? = nil
  open var contentKeyRecipients: [any AVContentKeyRecipient] = []
  open var contentProtectionSessionIdentifier: Data? = nil
  open var supportsAdvisoryKeys: Bool = false
  public convenience init(keySystem: AVContentKeySystem) { self.init(); self.keySystem = keySystem }
  public convenience init(keySystem: AVContentKeySystem, storageDirectoryAt: URL) { self.init(); self.keySystem = keySystem }
  public convenience init(keySystem: AVContentKeySystem, storageDirectoryAtURL: URL) { self.init(); self.keySystem = keySystem }
  open func setDelegate(_ a: (any AVContentKeySessionDelegate)?, queue: DispatchQueue? = nil) { _idle() }
  open func addContentKeyRecipient(_ a: any AVContentKeyRecipient) { _idle() }
  open func removeContentKeyRecipient(_ a: any AVContentKeyRecipient) { _idle() }
  open func processContentKeyRequest(withIdentifier: (any Sendable)? = nil, initializationData: Data? = nil, options: [String : any Sendable]? = nil) { _idle() }
  open func expire() { _idle() }
  open func makeSecureTokenForExpirationDate(ofPersistableContentKey: Data, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func renewExpiringResponseData(for a: AVContentKeyRequest) { _idle() }
  open func invalidatePersistableContentKey(_ a: Data, options: [AVContentKeySessionServerPlaybackContextOption : Any]? = nil, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func invalidateAllPersistableContentKeys(forApp: Data, options: [AVContentKeySessionServerPlaybackContextOption : Any]? = nil, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func pendingExpiredSessionReports(withAppIdentifier: Data, storageDirectoryAt: URL) -> [Data] { _idle(); return [] }
  public static func removePendingExpiredSessionReports(_ a: [Data], withAppIdentifier: Data, storageDirectoryAt: URL) { _idle() }
  open func makeSecureTokenForExpirationDate(ofPersistableContentKey: Data) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in makeSecureTokenForExpirationDate(ofPersistableContentKey: ofPersistableContentKey, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func invalidatePersistableContentKey(_ a: Data, options: [AVContentKeySessionServerPlaybackContextOption : Any]? = nil) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in invalidatePersistableContentKey(a, options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func invalidateAllPersistableContentKeys(forApp: Data, options: [AVContentKeySessionServerPlaybackContextOption : Any]? = nil) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in invalidateAllPersistableContentKeys(forApp: forApp, options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public struct AVContentKeySystem: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let fairPlayStreaming = AVContentKeySystem(rawValue: "FairPlayStreaming")
  public static let clearKey = AVContentKeySystem(rawValue: "ClearKeySystem")
  public static let authorizationToken = AVContentKeySystem(rawValue: "AuthorizationTokenSystem")
}
public protocol AVContentKeyRecipient {
  var mayRequireContentKeysForMediaDataProcessing: Bool { get }
  func contentKeySession(_ a: AVContentKeySession, didProvide: AVContentKey)
}
extension AVContentKeyRecipient {
  public var mayRequireContentKeysForMediaDataProcessing: Bool { false }
  public func contentKeySession(_ a: AVContentKeySession, didProvide: AVContentKey) {  }
}
public struct AVContentKeySessionServerPlaybackContextOption: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let protocolVersions = AVContentKeySessionServerPlaybackContextOption(rawValue: "ProtocolVersionsKey")
  public static let serverChallenge = AVContentKeySessionServerPlaybackContextOption(rawValue: "ServerChallenge")
}
public protocol AVContentKeySessionDelegate: NSObjectProtocol {
  func contentKeySession(_ a: AVContentKeySession, didProvide: AVContentKeyRequest)
  func contentKeySession(_ a: AVContentKeySession, didProvideRenewingContentKeyRequest: AVContentKeyRequest)
  func contentKeySession(_ a: AVContentKeySession, didProvide: AVPersistableContentKeyRequest)
  func contentKeySession(_ a: AVContentKeySession, didProvide: [AVContentKeyRequest], forInitializationData: Data?)
  func contentKeySession(_ a: AVContentKeySession, externalProtectionStatusDidChangeFor: AVContentKey)
  func contentKeySession(_ a: AVContentKeySession, didUpdatePersistableContentKey: Data, forContentKeyIdentifier: Any)
  func contentKeySession(_ a: AVContentKeySession, shouldRetry: AVContentKeyRequest, reason: AVContentKeyRequest.RetryReason) -> Bool
  func contentKeySessionContentProtectionSessionIdentifierDidChange(_ a: AVContentKeySession)
  func contentKeySession(_ a: AVContentKeySession, contentKeyRequest: AVContentKeyRequest, didFailWithError: any Error)
  func contentKeySession(_ a: AVContentKeySession, contentKeyRequestDidSucceed: AVContentKeyRequest)
  func contentKeySessionDidGenerateExpiredSessionReport(_ a: AVContentKeySession)
}
extension AVContentKeySessionDelegate {
  public func contentKeySession(_ a: AVContentKeySession, didProvide: AVContentKeyRequest) {  }
  public func contentKeySession(_ a: AVContentKeySession, didProvideRenewingContentKeyRequest: AVContentKeyRequest) {  }
  public func contentKeySession(_ a: AVContentKeySession, didProvide: AVPersistableContentKeyRequest) {  }
  public func contentKeySession(_ a: AVContentKeySession, didProvide: [AVContentKeyRequest], forInitializationData: Data?) {  }
  public func contentKeySession(_ a: AVContentKeySession, externalProtectionStatusDidChangeFor: AVContentKey) {  }
  public func contentKeySession(_ a: AVContentKeySession, didUpdatePersistableContentKey: Data, forContentKeyIdentifier: Any) {  }
  public func contentKeySession(_ a: AVContentKeySession, shouldRetry: AVContentKeyRequest, reason: AVContentKeyRequest.RetryReason) -> Bool { false }
  public func contentKeySessionContentProtectionSessionIdentifierDidChange(_ a: AVContentKeySession) {  }
  public func contentKeySession(_ a: AVContentKeySession, contentKeyRequest: AVContentKeyRequest, didFailWithError: any Error) {  }
  public func contentKeySession(_ a: AVContentKeySession, contentKeyRequestDidSucceed: AVContentKeyRequest) {  }
  public func contentKeySessionDidGenerateExpiredSessionReport(_ a: AVContentKeySession) {  }
}
extension AVContentKeyRequest { public struct RetryReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let receivedObsoleteContentKey = RetryReason(rawValue: "ReceivedObsoleteKeyResponse")
  public static let receivedResponseWithExpiredLease = RetryReason(rawValue: "ReceivedKeyResponseWithExpiredLease")
  public static let timedOut = RetryReason(rawValue: "ReceivedKeyResponseAfterSPCTimedOut")
} }
open class AVContentKey: NSObject, @unchecked Sendable {
  private var _contentKeySpecifier: AVContentKeySpecifier?; open var contentKeySpecifier: AVContentKeySpecifier { get { if let it = _contentKeySpecifier { return it }; let it: AVContentKeySpecifier = AVContentKeySpecifier(); _contentKeySpecifier = it; return it } set { _contentKeySpecifier = newValue } }
  open var externalContentProtectionStatus: AVExternalContentProtectionStatus = .pending
  open func revoke() { _idle() }
}
open class AVContentKeySpecifier: NSObject, @unchecked Sendable {
  private var _identifier: (any Sendable)?; open var identifier: any Sendable { get { _identifier ?? _missing() } set { _identifier = newValue } }
  private var _keySystem: AVContentKeySystem?; open var keySystem: AVContentKeySystem { get { _keySystem ?? _missing() } set { _keySystem = newValue } }
  open var options: [String : any Sendable] = [:]
  public convenience init(forKeySystem: AVContentKeySystem, identifier: Any, options: [String : Any] = [:]) { self.init() }
}
open class AVContentKeyRequest: NSObject, @unchecked Sendable {
  open var identifier: (any Sendable)? = nil
  open var originatingRecipient: (any AVContentKeyRecipient)? = nil
  open var canProvidePersistableContentKey: Bool = false
  open var error: (any Error)? = nil
  open var initializationData: Data? = nil
  open var renewsExpiringResponseData: Bool = false
  open var status: AVContentKeyRequest.Status = .cancelled
  open var contentKey: AVContentKey? = nil
  private var _contentKeySpecifier: AVContentKeySpecifier?; open var contentKeySpecifier: AVContentKeySpecifier { get { if let it = _contentKeySpecifier { return it }; let it: AVContentKeySpecifier = AVContentKeySpecifier(); _contentKeySpecifier = it; return it } set { _contentKeySpecifier = newValue } }
  open var options: [String : any Sendable] = [:]
  open var canBeFulfilledWithAdvisoryKey: Bool = false
  open func makeStreamingContentKeyRequestData(forApp: Data, contentIdentifier: Data? = nil, options: [String : Any]? = nil, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func processContentKeyResponse(_ a: AVContentKeyResponse) { _idle() }
  open func processContentKeyResponseError(_ a: any Error) { _idle() }
  open func respondByRequestingPersistableContentKeyRequest() { _idle() }
  open func makeOptionalStreamingContentKeyRequestData(forApp: Data, contentIdentifier: Data? = nil, options: [String : Any]? = nil, completionHandler: @escaping (Data?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func respondByRequestingPersistableContentKeyRequestAndReturnError() throws { throw _unavailable() }
  open func makeStreamingContentKeyRequestData(forApp: Data, contentIdentifier: Data? = nil, options: [String : Any]? = nil) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in makeStreamingContentKeyRequestData(forApp: forApp, contentIdentifier: contentIdentifier, options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func makeOptionalStreamingContentKeyRequestData(forApp: Data, contentIdentifier: Data? = nil, options: [String : Any]? = nil) async throws -> Data { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Data, any Error>) in makeOptionalStreamingContentKeyRequestData(forApp: forApp, contentIdentifier: contentIdentifier, options: options, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension AVContentKeyRequest { public enum Status: Int, Sendable {
  case cancelled = 4
  case failed = 5
  case receivedResponse = 1
  case renewed = 2
  case requestingResponse = 0
  case retried = 3
} }
open class AVPersistableContentKeyRequest: NSObject, @unchecked Sendable {
  open func persistableContentKey(fromKeyVendorResponse: Data, options: [String : Any]? = nil) throws -> Data { throw _unavailable() }
}
open class AVContentKeyResponse: NSObject, @unchecked Sendable {
  public convenience init(clearKeyData: Data, initializationVector: Data? = nil) { self.init() }
  public convenience init(fairPlayStreamingKeyResponseData: Data) { self.init() }
  public convenience init(authorizationTokenData: Data) { self.init() }
}
public enum AVExternalContentProtectionStatus: Int, Sendable {
  case pending = 0
  case sufficient = 1
  case insufficient = 2
}
open class AVSampleBufferRequest: NSObject, @unchecked Sendable {
  open var direction: AVSampleBufferRequest.Direction = .none
  open var limitCursor: AVSampleCursor? = nil
  open var maxSampleCount: Int = 0
  open var mode: AVSampleBufferRequest.Mode = .immediate
  open var overrideTime: CMTime = .invalid
  open var preferredMinSampleCount: Int = 0
  private var _startCursor: AVSampleCursor?; open var startCursor: AVSampleCursor { get { if let it = _startCursor { return it }; let it: AVSampleCursor = AVSampleCursor(); _startCursor = it; return it } set { _startCursor = newValue } }
  public convenience init(start: AVSampleCursor) { self.init() }
  public convenience init(startCursor: AVSampleCursor) { self.init(); self.startCursor = startCursor }
}
extension AVSampleBufferRequest { public enum Direction: Int, Sendable {
  case forward = 1
  case none = 0
  case reverse = -1
} }
extension AVSampleBufferRequest { public enum Mode: Int, Sendable {
  case immediate = 0
  case scheduled = 1
  case opportunistic = 2
} }
open class AVSampleBufferGenerator: NSObject, @unchecked Sendable {
  public convenience init(asset: AVAsset, timebase: CMTimebase? = nil) { self.init() }
  open func makeSampleBuffer(for a: AVSampleBufferRequest) throws -> CMSampleBuffer { throw _unavailable() }
  open func makeBatch() -> AVSampleBufferGeneratorBatch { _idle(); return AVSampleBufferGeneratorBatch() }
  open func makeSampleBuffer(for a: AVSampleBufferRequest, addTo: AVSampleBufferGeneratorBatch) throws -> CMSampleBuffer { throw _unavailable() }
  open func createSampleBuffer(for a: AVSampleBufferRequest) -> CMSampleBuffer? { _idle(); return nil }
  public static func notifyOfDataReady(for a: CMSampleBuffer, completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  @discardableResult public static func notifyOfDataReady(for a: CMSampleBuffer) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in notifyOfDataReady(for: a, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
open class AVSampleBufferGeneratorBatch: NSObject, @unchecked Sendable {
  open func makeDataReady(completionHandler: @escaping ((any Error)?) -> Void) { _idle(); return completionHandler(_unavailable()) }
  open func cancel() { _idle() }
  open func makeDataReady() async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in makeDataReady(completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
extension AVQueuedSampleBufferRendering {
}
open class AVSampleBufferRenderSynchronizer: NSObject, @unchecked Sendable {
  open var renderers: [any AVQueuedSampleBufferRendering] = []
  private var _timebase: CMTimebase?; open var timebase: CMTimebase { get { _timebase ?? _missing() } set { _timebase = newValue } }
  open var rate: Float = 0
  public static var rateDidChangeNotification: NSNotification.Name { Notification.Name("AVSampleBufferRenderSynchronizerRateDidChangeNotification") }
  open var delaysRateChangeUntilHasSufficientMediaData: Bool = false
  open func addRenderer(_ a: any AVQueuedSampleBufferRendering) { _idle() }
  open func currentTime() -> CMTime { _idle(); return .invalid }
  open func setRate(_ a: Float, time: CMTime) { _idle() }
  open func setRate(_ a: Float, time: CMTime, atHostTime: CMTime) { _idle() }
  @discardableResult open func addPeriodicTimeObserver(forInterval: CMTime, queue: DispatchQueue? = nil, using: @escaping (CMTime) -> Void) -> Any { _idle(); return () }
  @discardableResult open func addBoundaryTimeObserver(forTimes: [NSValue], queue: DispatchQueue? = nil, using: @escaping () -> Void) -> Any { _idle(); return () }
  open func removeTimeObserver(_ a: Any) { _idle() }
  open func removeReceiver(_ a: AVSampleBufferAudioRenderer.Receiver, at: CMTime) async -> Bool { _idle(); return false }
  open func removeReceiver(_ a: AVSampleBufferVideoRenderer.Receiver, at: CMTime) async -> Bool { _idle(); return false }
  open func sampleBufferReceiver(adding: AVSampleBufferAudioRenderer) -> AVSampleBufferAudioRenderer.Receiver { _idle(); return AVSampleBufferAudioRenderer.Receiver() }
  open func sampleBufferReceiver(adding: AVSampleBufferVideoRenderer) -> AVSampleBufferVideoRenderer.Receiver { _idle(); return AVSampleBufferVideoRenderer.Receiver() }
}
extension AVSampleBufferDisplayLayer {
}
extension AVSampleBufferVideoRenderer {
  public static var requiresFlushToResumeDecodingDidChangeNotification: NSNotification.Name { Notification.Name("AVSampleBufferVideoRendererRequiresFlushToResumeDecodingDidChangeNotification") }
  public static var didFailToDecodeNotification: NSNotification.Name { Notification.Name("AVSampleBufferVideoRendererDidFailToDecodeNotification") }
  public static var didFailToDecodeNotificationErrorKey: String { "" }
  public func displayedPixelBuffer() -> CVPixelBuffer? { _idle(); return nil }
  public func loadVideoPerformanceMetrics(completionHandler: @escaping (AVVideoPerformanceMetrics?) -> Void) { _idle(); return completionHandler(nil) }
}
extension AVSampleBufferVideoRenderer { public enum PresentationTimeExpectation: Sendable {
  case minimumUpcoming(CMTime)
  case monotonicallyIncreasing
  case none
} }
extension AVSampleBufferVideoRenderer { open class Receiver: NSObject, @unchecked Sendable {
  public var renderingEventsAfterFinishedEnqueuing: some Sendable & AsyncSequence<AVSampleBufferVideoRenderer.Receiver.RenderingEvent, Never> { AsyncStream<AVSampleBufferVideoRenderer.Receiver.RenderingEvent> { $0.finish() } }
  open func flush() { _idle() }
  open func flush(removingDisplayedImage: Bool) async { _idle() }
} }
extension AVSampleBufferVideoRenderer.Receiver { public enum EnqueueResult: Sendable {
  case enqueued
  case enqueuedWithDecodeFailures([any Error])
  case cancelledDueToFlush
  case cancelledDueToFlushRequiredToResume(any Error)
  case cancelledDueToError(any Error)
} }
extension AVSampleBufferVideoRenderer.Receiver { public enum RenderingEvent: Sendable {
  case didFailToDecode([any Error])
  case requiresFlushToResumeDecoding(any Error)
  case failed(any Error)
} }
open class AVSampleBufferAudioRenderer: NSObject, @unchecked Sendable {
  open var status: AVQueuedSampleBufferRenderingStatus = .unknown
  private var _audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm?; open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm { get { _audioTimePitchAlgorithm ?? _missing() } set { _audioTimePitchAlgorithm = newValue } }
  open var allowedAudioSpatializationFormats: AVAudioSpatializationFormats = []
  open var volume: Float = 0
  open var isMuted: Bool = false
  open var audioOutputDeviceUniqueID: String? = nil
  open var error: (any Error)? = nil
  open var hasSufficientMediaDataForReliablePlaybackStart: Bool = false
  open var isReadyForMoreMediaData: Bool = false
  open func flush(fromSourceTime: CMTime, completionHandler: @escaping (Bool) -> Void) { _idle(); return completionHandler(false) }
  open func enqueue(_ a: CMSampleBuffer) { _idle() }
  open func flush() { _idle() }
  open func requestMediaDataWhenReady(on: DispatchQueue, using: @escaping () -> Void) { _idle() }
  open func stopRequestingMediaData() { _idle() }
}
extension AVAudioTimePitchAlgorithm {
}
extension AVSampleBufferAudioRenderer { open class Receiver: NSObject, @unchecked Sendable {
  public var renderingEventsAfterFinishedEnqueuing: some Sendable & AsyncSequence<AVSampleBufferAudioRenderer.Receiver.RenderingEvent, Never> { AsyncStream<AVSampleBufferAudioRenderer.Receiver.RenderingEvent> { $0.finish() } }
  open func flush() { _idle() }
  open func flush(fromSourceTime: CMTime) async -> Bool { _idle(); return false }
} }
extension AVSampleBufferAudioRenderer.Receiver { public enum EnqueueResult: Sendable {
  case enqueued
  case enqueuedWithSuggestedFlush([AVSampleBufferAudioRenderer.Receiver.SuggestedFlushReason])
  case cancelledDueToFlush
  case cancelledDueToError(any Error)
} }
extension AVSampleBufferAudioRenderer.Receiver { public enum SuggestedFlushReason: Sendable {
  case outputConfigurationChanged
  case wasFlushedAutomatically(at: CMTime)
} }
extension AVSampleBufferAudioRenderer.Receiver { public enum RenderingEvent: Sendable {
  case outputConfigurationChanged
  case wasFlushedAutomatically(at: CMTime)
  case failed(any Error)
} }
extension AVCaptureSession {
  public func addConnection(_ a: AVCaptureConnection) { _idle() }
  public func canAddConnection(_ a: AVCaptureConnection) -> Bool { _idle(); return false }
  public func addInputWithNoConnections(_ a: AVCaptureInput) { _idle() }
  public func addOutputWithNoConnections(_ a: AVCaptureOutput) { _idle() }
  public func removeConnection(_ a: AVCaptureConnection) { _idle() }
  public func runDeferredStartWhenNeeded() { _idle() }
  public func setDeferredStartDelegate(_ a: (any AVCaptureSessionDeferredStartDelegate)?, deferredStartDelegateCallbackQueue: DispatchQueue? = nil) { _idle() }
  public func canAddControl(_ a: AVCaptureControl) -> Bool { _idle(); return false }
  public func addControl(_ a: AVCaptureControl) { _idle() }
  public func removeControl(_ a: AVCaptureControl) { _idle() }
  public func setControlsDelegate(_ a: (any AVCaptureSessionControlsDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
extension AVCaptureSession.Preset {
}
open class AVCaptureAudioChannel: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  open var volume: Float = 0
  open var averagePowerLevel: Float = 0
  open var peakHoldLevel: Float = 0
}
public protocol AVCaptureSessionDeferredStartDelegate: NSObjectProtocol {
  func sessionDidRunDeferredStart(_ a: AVCaptureSession)
  func sessionWillRunDeferredStart(_ a: AVCaptureSession)
}
extension AVCaptureSessionDeferredStartDelegate {
  public func sessionDidRunDeferredStart(_ a: AVCaptureSession) {  }
  public func sessionWillRunDeferredStart(_ a: AVCaptureSession) {  }
}
public protocol AVCaptureSessionControlsDelegate: NSObjectProtocol {
  func sessionControlsDidBecomeActive(_ a: AVCaptureSession)
  func sessionControlsWillEnterFullscreenAppearance(_ a: AVCaptureSession)
  func sessionControlsWillExitFullscreenAppearance(_ a: AVCaptureSession)
  func sessionControlsDidBecomeInactive(_ a: AVCaptureSession)
}
extension AVCaptureSessionControlsDelegate {
  public func sessionControlsDidBecomeActive(_ a: AVCaptureSession) {  }
  public func sessionControlsWillEnterFullscreenAppearance(_ a: AVCaptureSession) {  }
  public func sessionControlsWillExitFullscreenAppearance(_ a: AVCaptureSession) {  }
  public func sessionControlsDidBecomeInactive(_ a: AVCaptureSession) {  }
}
extension AVCaptureSession { public enum InterruptionReason: Int, Sendable {
  case videoDeviceNotAvailableInBackground = 1
  case audioDeviceInUseByAnotherClient = 2
  case videoDeviceInUseByAnotherClient = 3
  case videoDeviceNotAvailableWithMultipleForegroundApps = 4
  case videoDeviceNotAvailableDueToSystemPressure = 5
  case sensitiveContentMitigationActivated = 6
} }
extension AVCaptureMultiCamSession {
}
extension AVCaptureInput { open class Port: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  private var _mediaType: AVMediaType?; open var mediaType: AVMediaType { get { _mediaType ?? _missing() } set { _mediaType = newValue } }
  open var formatDescription: CMFormatDescription? = nil
  open var sourceDeviceType: AVCaptureDevice.DeviceType? = nil
  open var sourceDevicePosition: AVCaptureDevice.Position = .front
  open var clock: CMClock? = nil
  public static var formatDescriptionDidChangeNotification: NSNotification.Name { Notification.Name("AVCaptureInputFormatDescriptionDidChangeNotification") }
  private var _input: AVCaptureInput?; open var input: AVCaptureInput { get { if let it = _input { return it }; let it: AVCaptureInput = AVCaptureInput(); _input = it; return it } set { _input = newValue } }
} }
extension AVCaptureOutput {
  public func transformedMetadataObject(for a: AVMetadataObject, connection: AVCaptureConnection) -> AVMetadataObject? { _idle(); return nil }
  public func metadataOutputRectConverted(fromOutputRect: CGRect) -> CGRect { _idle(); return .zero }
  public func outputRectConverted(fromMetadataOutputRect: CGRect) -> CGRect { _idle(); return .zero }
}
extension AVCaptureConnection {
}
public enum AVVideoFieldMode: Int, Sendable {
  case both
  case topOnly
  case bottomOnly
  case deinterlace
}
extension AVCaptureDevice {
  public static var wasConnectedNotification: NSNotification.Name { Notification.Name("AVCaptureDeviceWasConnectedNotification") }
  public static var wasDisconnectedNotification: NSNotification.Name { Notification.Name("AVCaptureDeviceWasDisconnectedNotification") }
  public static var subjectAreaDidChangeNotification: NSNotification.Name { Notification.Name("AVCaptureDeviceSubjectAreaDidChangeNotification") }
  public static var currentLensPosition: Float { 0 }
  public static var currentExposureTargetBias: Float { 0 }
  public static var currentExposureDuration: CMTime { .invalid }
  public static var currentISO: Float { 0 }
  public static var autoExposureDuration: CMTime { .invalid }
  public static var autoISO: Float { 0 }
  public static var autoLensAperture: Float { 0 }
  public static var currentLensAperture: Float { 0 }
  public static var currentWhiteBalanceGains: AVCaptureDevice.WhiteBalanceGains { AVCaptureDevice.WhiteBalanceGains() }
  public static var maxAvailableTorchLevel: Float { 0 }
  public static var reactionEffectsEnabled: Bool { false }
  public static var reactionEffectGesturesEnabled: Bool { false }
  public static var isCenterStageEnabled: Bool { false }
  public static var centerStageControlMode: AVCaptureDevice.CenterStageControlMode { .user }
  public static var isStudioLightEnabled: Bool { false }
  public static var isPortraitEffectEnabled: Bool { false }
  public static var activeMicrophoneMode: AVCaptureDevice.MicrophoneMode { .standard }
  public static var preferredMicrophoneMode: AVCaptureDevice.MicrophoneMode { .standard }
  public static var isBackgroundReplacementEnabled: Bool { false }
  public static var isEdgeLightActive: Bool { false }
  public static var isEdgeLightEnabled: Bool { false }
  public static func devices() -> [AVCaptureDevice] { _idle(); return [] }
  public func supportsSessionPreset(_ a: AVCaptureSession.Preset) -> Bool { _idle(); return false }
  public func defaultRectForFocusPoint(ofInterest: CGPoint) -> CGRect { _idle(); return .zero }
  public func defaultRectForExposurePoint(ofInterest: CGPoint) -> CGRect { _idle(); return .zero }
  public func isWhiteBalanceModeSupported(_ a: AVCaptureDevice.WhiteBalanceMode) -> Bool { _idle(); return false }
  public func chromaticityValues(for a: AVCaptureDevice.WhiteBalanceGains) -> AVCaptureDevice.WhiteBalanceChromaticityValues { _idle(); return AVCaptureDevice.WhiteBalanceChromaticityValues() }
  public func temperatureAndTintValues(for a: AVCaptureDevice.WhiteBalanceGains) -> AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { _idle(); return AVCaptureDevice.WhiteBalanceTemperatureAndTintValues() }
  public func deviceWhiteBalanceGains(for a: AVCaptureDevice.WhiteBalanceChromaticityValues) -> AVCaptureDevice.WhiteBalanceGains { _idle(); return AVCaptureDevice.WhiteBalanceGains() }
  public func deviceWhiteBalanceGains(for a: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues) -> AVCaptureDevice.WhiteBalanceGains { _idle(); return AVCaptureDevice.WhiteBalanceGains() }
  public func isFlashModeSupported(_ a: AVCaptureDevice.FlashMode) -> Bool { _idle(); return false }
  public func setTorchModeOn(level: Float) throws { throw _unavailable() }
  public func ramp(toVideoZoomFactor: CGFloat, withRate: Float) { _idle() }
  public func cancelVideoZoomRamp() { _idle() }
  public func setCinematicVideoFixedFocus(at: CGPoint, focusMode: AVCaptureDevice.CinematicVideoFocusMode) { _idle() }
  public func setCinematicVideoTrackingFocus(at: CGPoint, focusMode: AVCaptureDevice.CinematicVideoFocusMode) { _idle() }
  public func setCinematicVideoTrackingFocus(detectedObjectID: Int, focusMode: AVCaptureDevice.CinematicVideoFocusMode) { _idle() }
  public func performEffect(for a: AVCaptureReactionType) { _idle() }
  public static func showSystemUserInterface(_ a: AVCaptureDevice.SystemUserInterface) { _idle() }
  public func setPrimaryConstituentDeviceSwitchingBehavior(_ a: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior, restrictedSwitchingBehaviorConditions: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions) { _idle() }
  public static func extrinsicMatrix(from: AVCaptureDevice, to: AVCaptureDevice) -> Data? { _idle(); return nil }
  public func setCameraLensSmudgeDetectionEnabled(_ a: Bool, detectionInterval: CMTime) { _idle() }
  public func setPrimaryConstituentDeviceSwitchingBehaviorLockedWith(_ a: AVCaptureDevice) { _idle() }
}
extension AVCaptureDevice.DiscoverySession {
}
extension AVCaptureDevice.DeviceType {
}
extension AVCaptureDevice { open class RotationCoordinator: NSObject, @unchecked Sendable {
  open var videoRotationAngleForHorizonLevelCapture: CGFloat = 0
  open var videoRotationAngleForHorizonLevelPreview: CGFloat = 0
  open var device: AVCaptureDevice? = nil
  open func videoRotationAngleRelative(toDeviceOrientation: AVCaptureVideoOrientation) -> CGFloat { _idle(); return 0 }
} }
extension AVCaptureDevice.Format {
  public func isVideoStabilizationModeSupported(_ a: AVCaptureVideoStabilizationMode) -> Bool { _idle(); return false }
  public func videoFieldOfView(for a: AVCaptureDevice.AspectRatio, geometricDistortionCorrected: Bool) -> Float { _idle(); return 0 }
  public func supportsExposureModeCustom(lensAperture: Float, duration: CMTime, iso: Float) -> Bool { _idle(); return false }
}
public enum AVCaptureVideoStabilizationMode: Int, Sendable {
  case off = 0
  case standard = 1
  case cinematic = 2
  case cinematicExtended = 3
  case previewOptimized = 4
  case cinematicExtendedEnhanced = 5
  case auto = -1
  case lowLatency = 6
}
extension AVCaptureDevice.Format { public enum AutoFocusSystem: Int, Sendable {
  case none = 0
  case contrastDetection = 1
  case phaseDetection = 2
} }
extension AVCaptureDevice { public enum AutoFocusRangeRestriction: Int, Sendable {
  case none = 0
  case near = 1
  case far = 2
} }
public struct AVCaptureDeviceExposureSignal: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let document = AVCaptureDeviceExposureSignal(rawValue: "AVCaptureDeviceExposureSignalDocument")
  public static let flicker = AVCaptureDeviceExposureSignal(rawValue: "AVCaptureDeviceExposureSignalFlicker")
  public static let groupPhoto = AVCaptureDeviceExposureSignal(rawValue: "AVCaptureDeviceExposureSignalGroupPhoto")
  public static let starburst = AVCaptureDeviceExposureSignal(rawValue: "AVCaptureDeviceExposureSignalStarburst")
  public static let subjectMotion = AVCaptureDeviceExposureSignal(rawValue: "AVCaptureDeviceExposureSignalSubjectMotion")
}
extension AVCaptureDevice { public struct WhiteBalanceGains: @unchecked Sendable {
  public var blueGain: Float = 0
  public var greenGain: Float = 0
  public var redGain: Float = 0
  public init() {  }
  public init(redGain: Float, greenGain: Float, blueGain: Float) { self.redGain = redGain; self.greenGain = greenGain; self.blueGain = blueGain }
} }
extension AVCaptureDevice { public struct WhiteBalanceChromaticityValues: @unchecked Sendable {
  public var x: Float = 0
  public var y: Float = 0
  public init() {  }
  public init(x: Float, y: Float) { self.x = x; self.y = y }
} }
extension AVCaptureDevice { public struct WhiteBalanceTemperatureAndTintValues: @unchecked Sendable {
  private var _which = ""
  public static var cloudy: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { var it = WhiteBalanceTemperatureAndTintValues(); it._which = "cloudy"; return it }
  public static var daylight: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { var it = WhiteBalanceTemperatureAndTintValues(); it._which = "daylight"; return it }
  public static var fluorescent: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { var it = WhiteBalanceTemperatureAndTintValues(); it._which = "fluorescent"; return it }
  public static var shadow: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { var it = WhiteBalanceTemperatureAndTintValues(); it._which = "shadow"; return it }
  public static var tungsten: AVCaptureDevice.WhiteBalanceTemperatureAndTintValues { var it = WhiteBalanceTemperatureAndTintValues(); it._which = "tungsten"; return it }
  public var temperature: Float = 0
  public var tint: Float = 0
  public init() {  }
  public init(temperature: Float, tint: Float) { self.temperature = temperature; self.tint = tint }
} }
public enum AVCaptureColorSpace: Int, Sendable {
  case sRGB = 0
  case P3_D65 = 1
  case HLG_BT2020 = 2
  case appleLog = 3
  case appleLog2 = 4
}
extension AVCaptureDevice { public enum CinematicVideoFocusMode: Int, Sendable {
  case none = 0
  case strong = 1
  case weak = 2
} }
public struct AVCaptureSceneMonitoringStatus: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let notEnoughLight = AVCaptureSceneMonitoringStatus(rawValue: "AVCaptureSceneMonitoringStatusNotEnoughLight")
}
open class AVCaptureSmartFramingMonitor: NSObject, @unchecked Sendable {
  open var supportedFramings: [AVCaptureFraming] = []
  open var enabledFramings: [AVCaptureFraming] = []
  open var recommendedFraming: AVCaptureFraming? = nil
  open var isMonitoring: Bool = false
  open func startMonitoring() throws { throw _unavailable() }
  open func stopMonitoring() { _idle() }
}
open class AVCaptureFraming: NSObject, @unchecked Sendable {
  private var _aspectRatio: AVCaptureDevice.AspectRatio?; open var aspectRatio: AVCaptureDevice.AspectRatio { get { _aspectRatio ?? _missing() } set { _aspectRatio = newValue } }
  open var zoomFactor: Float = 0
}
extension AVCaptureDevice { public struct AspectRatio: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let ratio16x9 = AspectRatio(rawValue: "AVCaptureAspectRatio16x9")
  public static let ratio1x1 = AspectRatio(rawValue: "AVCaptureAspectRatio1x1")
  public static let ratio3x4 = AspectRatio(rawValue: "AVCaptureAspectRatio3x4")
  public static let ratio4x3 = AspectRatio(rawValue: "AVCaptureAspectRatio4x3")
  public static let ratio9x16 = AspectRatio(rawValue: "AVCaptureAspectRatio9x16")
} }
public struct AVSpatialCaptureDiscomfortReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let notEnoughLight = AVSpatialCaptureDiscomfortReason(rawValue: "AVSpatialCaptureDiscomfortReasonNotEnoughLight")
  public static let subjectTooClose = AVSpatialCaptureDiscomfortReason(rawValue: "AVSpatialCaptureDiscomfortReasonSubjectTooClose")
}
open class AVCaptureReactionEffectState: NSObject, @unchecked Sendable {
  private var _reactionType: AVCaptureReactionType?; open var reactionType: AVCaptureReactionType { get { _reactionType ?? _missing() } set { _reactionType = newValue } }
  open var startTime: CMTime = .invalid
  open var endTime: CMTime = .invalid
}
public struct AVCaptureReactionType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let balloons = AVCaptureReactionType(rawValue: "ReactionBalloons")
  public static let confetti = AVCaptureReactionType(rawValue: "ReactionConfetti")
  public static let fireworks = AVCaptureReactionType(rawValue: "ReactionFireworks")
  public static let heart = AVCaptureReactionType(rawValue: "ReactionHeart")
  public static let lasers = AVCaptureReactionType(rawValue: "ReactionLasers")
  public static let rain = AVCaptureReactionType(rawValue: "ReactionRain")
  public static let thumbsUp = AVCaptureReactionType(rawValue: "ReactionThumbsUp")
  public static let thumbsDown = AVCaptureReactionType(rawValue: "ReactionThumbsDown")
  public var systemImageName: String { "" }
}
extension AVCaptureDevice { public enum CenterStageControlMode: Int, Sendable {
  case user = 0
  case app = 1
  case cooperative = 2
} }
extension AVCaptureDevice { public enum MicrophoneMode: Int, Sendable {
  case standard = 0
  case wideSpectrum = 1
  case voiceIsolation = 2
} }
extension AVCaptureDevice { public enum SystemUserInterface: Int, Sendable {
  case videoEffects = 1
  case microphoneModes = 2
} }
extension AVCaptureDevice { open class SystemPressureState: NSObject, @unchecked Sendable {
  private var _level: AVCaptureDevice.SystemPressureState.Level?; open var level: AVCaptureDevice.SystemPressureState.Level { get { _level ?? _missing() } set { _level = newValue } }
  open var factors: AVCaptureDevice.SystemPressureState.Factors = []
} }
extension AVCaptureDevice.SystemPressureState { public struct Level: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let nominal = Level(rawValue: "AVCaptureSystemPressureLevelNominal")
  public static let fair = Level(rawValue: "AVCaptureSystemPressureLevelFair")
  public static let serious = Level(rawValue: "AVCaptureSystemPressureLevelSerious")
  public static let critical = Level(rawValue: "AVCaptureSystemPressureLevelCritical")
  public static let shutdown = Level(rawValue: "AVCaptureSystemPressureLevelShutdown")
} }
extension AVCaptureDevice.SystemPressureState { public struct Factors: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let systemTemperature = Factors(rawValue: 1 << 0)
  public static let peakPower = Factors(rawValue: 1 << 1)
  public static let depthModuleTemperature = Factors(rawValue: 1 << 2)
  public static let cameraTemperature = Factors(rawValue: 1 << 3)
  public static let batteryStress = Factors(rawValue: 1 << 4)
} }
extension AVCaptureDevice { public enum PrimaryConstituentDeviceSwitchingBehavior: Int, Sendable {
  case unsupported = 0
  case auto = 1
  case restricted = 2
  case locked = 3
} }
extension AVCaptureDevice { public struct PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let exposureModeChanged = PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions(rawValue: 1 << 0)
  public static let focusModeChanged = PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions(rawValue: 1 << 1)
  public static let videoZoomChanged = PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions(rawValue: 1 << 2)
} }
extension AVCaptureDevice { public enum TransportControlsPlaybackMode: Int, Sendable {
  case notPlaying
  case playing
} }
extension AVCaptureDevice { open class InputSource: NSObject, @unchecked Sendable {
  open var inputSourceID: String = ""
  open var localizedName: String = ""
} }
extension AVCaptureDevice { public enum LensStabilizationStatus: Int, Sendable {
  case unsupported = 0
  case off = 1
  case active = 2
  case outOfRange = 3
  case unavailable = 4
} }
public enum AVCaptureCameraLensSmudgeDetectionStatus: Int, Sendable {
  case disabled = 0
  case smudgeNotDetected = 1
  case smudged = 2
  case unknown = 3
}
extension AVCaptureDeviceInput {
  public func isMultichannelAudioModeSupported(_ a: AVCaptureMultichannelAudioMode) -> Bool { _idle(); return false }
  public func follow(_ a: AVExternalSyncDevice, videoFrameDuration: CMTime, delegate: (any AVExternalSyncDeviceDelegate)? = nil) { _idle() }
  public func unfollowExternalSyncDevice() { _idle() }
  public func ports(for a: AVMediaType? = nil, sourceDeviceType: AVCaptureDevice.DeviceType? = nil, sourceDevicePosition: AVCaptureDevice.Position) -> [AVCaptureInput.Port] { _idle(); return [] }
}
public enum AVCaptureMultichannelAudioMode: Int, Sendable {
  case none = 0
  case stereo = 1
  case firstOrderAmbisonics = 2
}
open class AVContinuityDevice: NSObject, @unchecked Sendable {
  open var isConnected: Bool = false
  open var videoDevices: [AVCaptureDevice] = []
  open var connectionID: UUID = UUID()
}
open class AVExternalStorageDevice: NSObject, @unchecked Sendable {
  public static var authorizationStatus: AVAuthorizationStatus { .notDetermined }
  open var isConnected: Bool = false
  open var displayName: String? = nil
  open var uuid: UUID? = nil
  open var freeSize: Int = 0
  open var totalSize: Int = 0
  open var isNotRecommendedForCaptureUse: Bool = false
  open var reasonsNotRecommendedForCaptureUse: Set<AVExternalStorageDevice.ReasonNotRecommendedForCaptureUse> = []
  public static func requestAccess(completionHandler: @escaping (Bool) -> Void) { _idle(); return completionHandler(false) }
  open func nextAvailableURLs(withPathExtensions: [String]) throws -> [URL] { throw _unavailable() }
}
extension AVExternalStorageDevice { public struct ReasonNotRecommendedForCaptureUse: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let encrypted = ReasonNotRecommendedForCaptureUse(rawValue: "AVExternalStorageDeviceReasonNotRecommendedForCaptureUseEncrypted")
  public static let slowWritingSpeed = ReasonNotRecommendedForCaptureUse(rawValue: "AVExternalStorageDeviceReasonNotRecommendedForCaptureUseSlowWritingSpeed")
  public static let unknownWritingSpeed = ReasonNotRecommendedForCaptureUse(rawValue: "AVExternalStorageDeviceReasonNotRecommendedForCaptureUseUnknownWritingSpeed")
  public static let unsupportedFileSystem = ReasonNotRecommendedForCaptureUse(rawValue: "AVExternalStorageDeviceReasonNotRecommendedForCaptureUseUnsupportedFileSystem")
} }
open class AVExternalStorageDeviceDiscoverySession: NSObject, @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var shared: AVExternalStorageDeviceDiscoverySession? { nil }
  open var externalStorageDevices: [AVExternalStorageDevice] = []
}
extension AVCaptureVideoPreviewLayer {
  public convenience init(sessionWithNoConnection: AVCaptureSession) { self.init() }
  public func setSessionWithNoConnection(_ a: AVCaptureSession) { _idle() }
  public func layerRectConverted(fromMetadataOutputRect: CGRect) -> CGRect { _idle(); return .zero }
}
open class AVCaptureAudioPreviewOutput: NSObject, @unchecked Sendable {
  open var volume: Float = 0
  open var outputDeviceUniqueID: String? = nil
}
open class AVCaptureDeskViewApplication: NSObject, @unchecked Sendable {
}
extension AVCaptureDeskViewApplication { open class LaunchConfiguration: NSObject, @unchecked Sendable {
  open var mainWindowFrame: CGRect = .zero
  open var requiresSetUpModeCompletion: Bool = false
} }
open class AVCaptureControl: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
}
open class AVCaptureSystemZoomSlider: NSObject, @unchecked Sendable {
  public convenience init(device: AVCaptureDevice) { self.init() }
  public convenience init(device: AVCaptureDevice, action: @escaping (CGFloat) -> Void) { self.init() }
}
open class AVCaptureSystemExposureBiasSlider: NSObject, @unchecked Sendable {
  public convenience init(device: AVCaptureDevice) { self.init() }
  public convenience init(device: AVCaptureDevice, action: @escaping (Float) -> Void) { self.init() }
}
open class AVCaptureSlider: NSObject, @unchecked Sendable {
  open var value: Float = 0
  open var prominentValues: [Float] = []
  open var localizedValueFormat: String? = nil
  open var accessibilityIdentifier: String? = nil
  open var symbolName: String = ""
  open var localizedTitle: String = ""
  public convenience init(_ a: String, symbolName: String, in c: ClosedRange<Float>) { self.init(); self.symbolName = symbolName }
  public convenience init(_ a: String, symbolName: String, in c: ClosedRange<Float>, step: Float) { self.init(); self.symbolName = symbolName }
  public convenience init(_ a: String, symbolName: String, values: [Float]) { self.init(); self.symbolName = symbolName }
  open func setActionQueue(_ a: DispatchQueue, action: @escaping (Float) -> ()) { _idle() }
}
open class AVCaptureIndexPicker: NSObject, @unchecked Sendable {
  open var selectedIndex: Int = 0
  open var numberOfIndexes: Int = 0
  open var accessibilityIdentifier: String? = nil
  open var symbolName: String = ""
  open var localizedTitle: String = ""
  open var localizedIndexTitles: [String] = []
  public convenience init(_ a: String, symbolName: String, numberOfIndexes: Int) { self.init(); self.symbolName = symbolName; self.numberOfIndexes = numberOfIndexes }
  public convenience init(_ a: String, symbolName: String, numberOfIndexes: Int, localizedTitleTransform: @escaping (Int) -> String) { self.init(); self.symbolName = symbolName; self.numberOfIndexes = numberOfIndexes }
  public convenience init(_ a: String, symbolName: String, localizedIndexTitles: [String]) { self.init(); self.symbolName = symbolName; self.localizedIndexTitles = localizedIndexTitles }
  public convenience init(localizedTitle: String, symbolName: String, localizedIndexTitles: [String]) { self.init(); self.localizedTitle = localizedTitle; self.symbolName = symbolName; self.localizedIndexTitles = localizedIndexTitles }
  public convenience init(localizedTitle: String, symbolName: String, numberOfIndexes: Int) { self.init(); self.localizedTitle = localizedTitle; self.symbolName = symbolName; self.numberOfIndexes = numberOfIndexes }
  public convenience init(localizedTitle: String, symbolName: String, numberOfIndexes: Int, localizedTitleTransform: @escaping (Int) -> String) { self.init(); self.localizedTitle = localizedTitle; self.symbolName = symbolName; self.numberOfIndexes = numberOfIndexes }
  open func setActionQueue(_ a: DispatchQueue, action: @escaping (Int) -> ()) { _idle() }
}
open class AVCaptureExternalDisplayConfiguration: NSObject, @unchecked Sendable {
  open var bypassColorSpaceConversion: Bool = false
  private var _preferredResolution: CMVideoDimensions?; open var preferredResolution: CMVideoDimensions { get { _preferredResolution ?? _missing() } set { _preferredResolution = newValue } }
  open var shouldMatchFrameRate: Bool = false
}
open class AVCaptureExternalDisplayConfigurator: NSObject, @unchecked Sendable {
  public static var isMatchingFrameRateSupported: Bool { false }
  public static var isPreferredResolutionSupported: Bool { false }
  public static var isBypassingColorSpaceConversionSupported: Bool { false }
  open var activeExternalDisplayFrameRate: Double = 0
  open var device: AVCaptureDevice? = nil
  open var isActive: Bool = false
  open func stop() { _idle() }
}
open class AVCaptureTimecodeGenerator: NSObject, @unchecked Sendable {
  private var _currentSource: AVCaptureTimecode.Source?; open var currentSource: AVCaptureTimecode.Source { get { if let it = _currentSource { return it }; let it: AVCaptureTimecode.Source = AVCaptureTimecode.Source(); _currentSource = it; return it } set { _currentSource = newValue } }
  open var availableSources: [AVCaptureTimecode.Source] = []
  public static var frameCountSource: AVCaptureTimecode.Source { AVCaptureTimecode.Source() }
  public static var realTimeClockSource: AVCaptureTimecode.Source { AVCaptureTimecode.Source() }
  open var synchronizationTimeout: TimeInterval = 0
  open var timecodeAlignmentOffset: TimeInterval = 0
  open var timecodeFrameDuration: CMTime = .invalid
  open weak var delegate: (any AVCaptureTimecodeGeneratorDelegate)? = nil
  open var delegateCallbackQueue: DispatchQueue? = nil
  open func generateInitialTimecode() -> AVCaptureTimecode { _idle(); return AVCaptureTimecode() }
  open func startSynchronization(source: AVCaptureTimecode.Source) { _idle() }
  open func setDelegate(_ a: (any AVCaptureTimecodeGeneratorDelegate)?, queue: DispatchQueue? = nil) { _idle() }
}
public protocol AVCaptureTimecodeGeneratorDelegate: NSObjectProtocol {
  func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, didReceiveUpdate: AVCaptureTimecode, from: AVCaptureTimecode.Source)
  func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, didUpdateAvailableSources: [AVCaptureTimecode.Source])
  func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, transitionedTo: AVCaptureTimecodeGenerator.SynchronizationStatus, for c: AVCaptureTimecode.Source)
}
extension AVCaptureTimecodeGeneratorDelegate {
  public func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, didReceiveUpdate: AVCaptureTimecode, from: AVCaptureTimecode.Source) {  }
  public func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, didUpdateAvailableSources: [AVCaptureTimecode.Source]) {  }
  public func timecodeGenerator(_ a: AVCaptureTimecodeGenerator, transitionedTo: AVCaptureTimecodeGenerator.SynchronizationStatus, for c: AVCaptureTimecode.Source) {  }
}
extension AVCaptureTimecodeGenerator { public enum SynchronizationStatus: Int, Sendable {
  case notRequired = 7
  case sourceSelected = 1
  case sourceUnavailable = 5
  case sourceUnsupported = 6
  case synchronized = 3
  case synchronizing = 2
  case timedOut = 4
  case unknown = 0
} }
extension AVCaptureTimecode { open class Source: NSObject, @unchecked Sendable {
  open var displayName: String = ""
  open var type: AVCaptureTimecode.SourceType = .external
  open var uuid: UUID = UUID()
} }
extension AVCaptureTimecode { public enum SourceType: Int, Sendable {
  case external = 2
  case frameCount = 0
  case realTimeClock = 1
} }
public struct AVCaptureTimecode: @unchecked Sendable {
  public var frameDuration: CMTime = .invalid
  public var frames: UInt8 = 0
  public var hours: UInt8 = 0
  public var minutes: UInt8 = 0
  public var seconds: UInt8 = 0
  public var userBits: UInt32 = 0
  public var sourceType: AVCaptureTimecode.SourceType = .external
  public init() {  }
  public init(hours: UInt8, minutes: UInt8, seconds: UInt8, frames: UInt8, userBits: UInt32, frameDuration: CMTime, sourceType: AVCaptureTimecode.SourceType) { self.hours = hours; self.minutes = minutes; self.seconds = seconds; self.frames = frames; self.userBits = userBits; self.frameDuration = frameDuration; self.sourceType = sourceType }
  public static func advanced(_ a: AVCaptureTimecode, by: Int64) -> AVCaptureTimecode { _idle(); return AVCaptureTimecode() }
  public static func createMetadataSampleBuffer(from: AVCaptureTimecode, associatedWithPresentationTimeStamp: CMTime) -> Unmanaged<CMSampleBuffer>? { _idle(); return nil }
  public static func createMetadataSampleBuffer(from: AVCaptureTimecode, forDuration: CMTime) -> Unmanaged<CMSampleBuffer>? { _idle(); return nil }
}
open class AVExternalSyncDevice: NSObject, @unchecked Sendable {
  open var clock: CMClock? = nil
  open var productID: UInt32 = 0
  open var signalCompensationDelay: CMTime = .invalid
  open var status: AVExternalSyncDeviceStatus = .unavailable
  open var uuid: UUID = UUID()
  open var vendorID: UInt32 = 0
  open var isSignalCompensationDelaySupported: Bool = false
}
extension AVExternalSyncDevice { open class DiscoverySession: NSObject, @unchecked Sendable {
  public static var shared: AVExternalSyncDevice.DiscoverySession? { nil }
  public static var isSupported: Bool { false }
  open var devices: [AVExternalSyncDevice] = []
} }
public protocol AVExternalSyncDeviceDelegate: NSObjectProtocol {
  func externalSyncDevice(_ a: AVExternalSyncDevice, failedWithError: (any Error)?)
  func externalSyncDeviceStatusDidChange(_ a: AVExternalSyncDevice)
}
extension AVExternalSyncDeviceDelegate {
  public func externalSyncDevice(_ a: AVExternalSyncDevice, failedWithError: (any Error)?) {  }
  public func externalSyncDeviceStatusDidChange(_ a: AVExternalSyncDevice) {  }
}
public enum AVExternalSyncDeviceStatus: Int, Sendable {
  case activeSync = 3
  case calibrating = 2
  case freeRunSync = 4
  case ready = 1
  case unavailable = 0
}
open class AVProVideoStorage: NSObject, @unchecked Sendable {
  public static var shared: AVProVideoStorage? { nil }
  public static var isSupported: Bool { false }
  open var initialCapacity: Int = 0
  open var remainingCapacity: Int = 0
  open var busyReasons: Set<AVProVideoStorage.BusyReason> = []
  open func openSettings() { _idle() }
}
extension AVProVideoStorage { public struct BusyReason: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let adjustingCapacity = BusyReason(rawValue: "AVProVideoStorageBusyReasonAdjustingCapacity")
  public static let capturing = BusyReason(rawValue: "AVProVideoStorageBusyReasonCapturing")
  public static let replenishing = BusyReason(rawValue: "AVProVideoStorageBusyReasonReplenishing")
} }
extension AVCapturePhoto {
  public func fileDataRepresentation(with: any AVCapturePhotoFileDataRepresentationCustomizer) -> Data? { _idle(); return nil }
  public func previewCGImageRepresentation() -> CGImage? { _idle(); return nil }
  public func fileDataRepresentation(withReplacementMetadata: [String : Any]? = nil, replacementEmbeddedThumbnailPhotoFormat: [String : Any]? = nil, replacementEmbeddedThumbnailPixelBuffer: CVPixelBuffer? = nil, replacementDepthData: AVDepthData? = nil) -> Data? { _idle(); return nil }
  public func semanticSegmentationMatte(for a: AVSemanticSegmentationMatte.MatteType) -> AVSemanticSegmentationMatte? { _idle(); return nil }
}
public protocol AVCapturePhotoFileDataRepresentationCustomizer {
  func replacementMetadata(for a: AVCapturePhoto) -> [String : Any]?
  func replacementEmbeddedThumbnailPixelBuffer(withPhotoFormat: UnsafeMutablePointer<NSDictionary?>, for b: AVCapturePhoto) -> Unmanaged<CVPixelBuffer>?
  func replacementDepthData(for a: AVCapturePhoto) -> AVDepthData?
  func replacementPortraitEffectsMatte(for a: AVCapturePhoto) -> AVPortraitEffectsMatte?
  func replacementSemanticSegmentationMatte(ofType: AVSemanticSegmentationMatte.MatteType, for b: AVCapturePhoto) -> AVSemanticSegmentationMatte?
  func replacementAppleProRAWCompressionSettings(for a: AVCapturePhoto, defaultSettings: [String : Any], maximumBitDepth: Int) -> [String : Any]
}
extension AVCapturePhotoFileDataRepresentationCustomizer {
  public func replacementMetadata(for a: AVCapturePhoto) -> [String : Any]? { nil }
  public func replacementEmbeddedThumbnailPixelBuffer(withPhotoFormat: UnsafeMutablePointer<NSDictionary?>, for b: AVCapturePhoto) -> Unmanaged<CVPixelBuffer>? { nil }
  public func replacementDepthData(for a: AVCapturePhoto) -> AVDepthData? { nil }
  public func replacementPortraitEffectsMatte(for a: AVCapturePhoto) -> AVPortraitEffectsMatte? { nil }
  public func replacementSemanticSegmentationMatte(ofType: AVSemanticSegmentationMatte.MatteType, for b: AVCapturePhoto) -> AVSemanticSegmentationMatte? { nil }
  public func replacementAppleProRAWCompressionSettings(for a: AVCapturePhoto, defaultSettings: [String : Any], maximumBitDepth: Int) -> [String : Any] { [:] }
}
open class AVCaptureDeferredPhotoProxy: NSObject, @unchecked Sendable {
}
extension AVCapturePhotoOutput {
  public func supportedPhotoPixelFormatTypes(for a: AVFileType) -> [OSType] { _idle(); return [] }
  public func supportedRawPhotoPixelFormatTypes(for a: AVFileType) -> [OSType] { _idle(); return [] }
  public static func isAppleProRAWPixelFormat(_ a: OSType) -> Bool { _idle(); return false }
  public static func isBayerRAWPixelFormat(_ a: OSType) -> Bool { _idle(); return false }
  public func supportedPhotoCodecTypes(for a: AVFileType) -> [AVVideoCodecType] { _idle(); return [] }
  public static func jpegPhotoDataRepresentation(forJPEGSampleBuffer: CMSampleBuffer, previewPhotoSampleBuffer: CMSampleBuffer? = nil) -> Data? { _idle(); return nil }
  public static func dngPhotoDataRepresentation(forRawSampleBuffer: CMSampleBuffer, previewPhotoSampleBuffer: CMSampleBuffer? = nil) -> Data? { _idle(); return nil }
  public func supportedRawPhotoCodecTypes(forRawPhotoPixelFormatType: OSType, fileType: AVFileType) -> [AVVideoCodecType] { _idle(); return [] }
}
extension AVCapturePhotoOutput { public enum CaptureReadiness: Int, Sendable {
  case sessionNotRunning = 0
  case notReadyMomentarily = 2
  case notReadyWaitingForCapture = 3
  case notReadyWaitingForProcessing = 4
  case ready = 1
} }
extension AVCapturePhotoOutput { public enum QualityPrioritization: Int, Sendable {
  case speed = 1
  case quality = 3
  case balanced = 2
} }
extension AVCapturePhotoCaptureDelegate {
  public func photoOutput(_ a: AVCapturePhotoOutput, didFinishRecordingLivePhotoMovieForEventualFileAt: URL, resolvedSettings: AVCaptureResolvedPhotoSettings) {  }
  public func photoOutput(_ a: AVCapturePhotoOutput, didFinishProcessingLivePhotoToMovieFileAt: URL, duration: CMTime, photoDisplayTime: CMTime, resolvedSettings: AVCaptureResolvedPhotoSettings, error: (any Error)?) {  }
  public func photoOutput(_ a: AVCapturePhotoOutput, didFinishCapturingDeferredPhotoProxy: AVCaptureDeferredPhotoProxy?, error: (any Error)?) {  }
  public func photoOutput(_ a: AVCapturePhotoOutput, didFinishProcessingPhoto: CMSampleBuffer?, previewPhoto: CMSampleBuffer?, resolvedSettings: AVCaptureResolvedPhotoSettings, bracketSettings: AVCaptureBracketedStillImageSettings?, error: (any Error)?) {  }
  public func photoOutput(_ a: AVCapturePhotoOutput, didFinishProcessingRawPhoto: CMSampleBuffer?, previewPhoto: CMSampleBuffer?, resolvedSettings: AVCaptureResolvedPhotoSettings, bracketSettings: AVCaptureBracketedStillImageSettings?, error: (any Error)?) {  }
}
open class AVCapturePhotoOutputReadinessCoordinator: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVCapturePhotoOutputReadinessCoordinatorDelegate)? = nil
  open var captureReadiness: AVCapturePhotoOutput.CaptureReadiness = .sessionNotRunning
  public convenience init(photoOutput: AVCapturePhotoOutput) { self.init() }
  open func startTrackingCaptureRequest(using: AVCapturePhotoSettings) { _idle() }
  open func stopTrackingCaptureRequest(using: Int64) { _idle() }
}
public protocol AVCapturePhotoOutputReadinessCoordinatorDelegate: NSObjectProtocol {
  func readinessCoordinator(_ a: AVCapturePhotoOutputReadinessCoordinator, captureReadinessDidChange: AVCapturePhotoOutput.CaptureReadiness)
}
extension AVCapturePhotoOutputReadinessCoordinatorDelegate {
  public func readinessCoordinator(_ a: AVCapturePhotoOutputReadinessCoordinator, captureReadinessDidChange: AVCapturePhotoOutput.CaptureReadiness) {  }
}
open class AVCaptureStillImageOutput: NSObject, @unchecked Sendable {
  open var isCapturingStillImage: Bool = false
  open var isStillImageStabilizationActive: Bool = false
  open var automaticallyEnablesStillImageStabilizationWhenAvailable: Bool = false
  open var isStillImageStabilizationSupported: Bool = false
  open var isCameraSensorOrientationCompensationSupported: Bool = false
  open var isCameraSensorOrientationCompensationEnabled: Bool = false
  open var isHighResolutionStillImageOutputEnabled: Bool = false
  open var availableImageDataCVPixelFormatTypes: [NSNumber] = []
  open var availableImageDataCodecTypes: [AVVideoCodecType] = []
  open var outputSettings: [String : Any] = [:]
  open var maxBracketedCaptureStillImageCount: Int = 0
  open var isLensStabilizationDuringBracketedCaptureSupported: Bool = false
  open var isLensStabilizationDuringBracketedCaptureEnabled: Bool = false
  open func captureStillImageAsynchronously(from: AVCaptureConnection, completionHandler: @escaping (CMSampleBuffer?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func jpegStillImageNSDataRepresentation(_ a: CMSampleBuffer) -> Data? { _idle(); return nil }
  open func captureStillImageBracketAsynchronously(from: AVCaptureConnection, withSettingsArray: [AVCaptureBracketedStillImageSettings], completionHandler: @escaping (CMSampleBuffer?, AVCaptureBracketedStillImageSettings?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, nil, _unavailable()) }
  open func prepareToCaptureStillImageBracket(from: AVCaptureConnection, withSettingsArray: [AVCaptureBracketedStillImageSettings], completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  open func captureStillImageAsynchronously(from: AVCaptureConnection) async throws -> CMSampleBuffer { try await withCheckedThrowingContinuation { (done: CheckedContinuation<CMSampleBuffer, any Error>) in captureStillImageAsynchronously(from: from, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func captureStillImageBracketAsynchronously(from: AVCaptureConnection, withSettingsArray: [AVCaptureBracketedStillImageSettings]) async throws -> (CMSampleBuffer, AVCaptureBracketedStillImageSettings) { try await withCheckedThrowingContinuation { (done: CheckedContinuation<(CMSampleBuffer, AVCaptureBracketedStillImageSettings), any Error>) in captureStillImageBracketAsynchronously(from: from, withSettingsArray: withSettingsArray, completionHandler: { x, y, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: (x!, y!)) } }) } }
  @discardableResult open func prepareToCaptureStillImageBracket(from: AVCaptureConnection, withSettingsArray: [AVCaptureBracketedStillImageSettings]) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in prepareToCaptureStillImageBracket(from: from, withSettingsArray: withSettingsArray, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension AVCapturePhotoSettings {
  public convenience init(rawPixelFormatType: OSType) { self.init() }
  public convenience init(rawPixelFormatType: OSType, processedFormat: [String : Any]? = nil) { self.init() }
  public convenience init(from: AVCapturePhotoSettings) { self.init() }
  public convenience init(fromPhotoSettings: AVCapturePhotoSettings) { self.init() }
}
open class AVCapturePhotoBracketSettings: NSObject, @unchecked Sendable {
  open var bracketedSettings: [AVCaptureBracketedStillImageSettings] = []
  open var isLensStabilizationEnabled: Bool = false
  public convenience init(rawPixelFormatType: OSType, rawFileType: AVFileType? = nil, processedFormat: [String : Any]? = nil, processedFileType: AVFileType? = nil, bracketedSettings: [AVCaptureBracketedStillImageSettings]) { self.init(); self.bracketedSettings = bracketedSettings }
  public convenience init(rawPixelFormatType: OSType, processedFormat: [String : Any]? = nil, bracketedSettings: [AVCaptureBracketedStillImageSettings]) { self.init(); self.bracketedSettings = bracketedSettings }
}
extension AVCaptureAutoExposureBracketedStillImageSettings {
}
extension AVCaptureManualExposureBracketedStillImageSettings {
}
extension AVCaptureResolvedPhotoSettings {
  public func dimensionsForSemanticSegmentationMatte(ofType: AVSemanticSegmentationMatte.MatteType) -> CMVideoDimensions { _missing("dimensionsForSemanticSegmentationMatte") }
}
open class AVPortraitEffectsMatte: NSObject, @unchecked Sendable {
  private var _mattingImage: CVPixelBuffer?; open var mattingImage: CVPixelBuffer { get { _mattingImage ?? _missing() } set { _mattingImage = newValue } }
  private var _pixelFormatType: OSType?; open var pixelFormatType: OSType { get { _pixelFormatType ?? _missing() } set { _pixelFormatType = newValue } }
  public convenience init(fromDictionaryRepresentation: [AnyHashable : Any]) throws { self.init() }
  open func applyingExifOrientation(_ a: CGImagePropertyOrientation) -> Self { _missing("applyingExifOrientation") }
  open func replacingPortraitEffectsMatte(with: CVPixelBuffer) throws -> Self { throw _unavailable() }
  open func dictionaryRepresentation(forAuxiliaryDataType: UnsafeMutablePointer<NSString?>? = nil) -> [AnyHashable : Any]? { _idle(); return nil }
}
open class AVSemanticSegmentationMatte: NSObject, @unchecked Sendable {
  private var _matteType: AVSemanticSegmentationMatte.MatteType?; open var matteType: AVSemanticSegmentationMatte.MatteType { get { _matteType ?? _missing() } set { _matteType = newValue } }
  private var _mattingImage: CVPixelBuffer?; open var mattingImage: CVPixelBuffer { get { _mattingImage ?? _missing() } set { _mattingImage = newValue } }
  private var _pixelFormatType: OSType?; open var pixelFormatType: OSType { get { _pixelFormatType ?? _missing() } set { _pixelFormatType = newValue } }
  public convenience init(fromImageSourceAuxiliaryDataType: CFString, dictionaryRepresentation: [AnyHashable : Any]) throws { self.init() }
  open func replacingSemanticSegmentationMatte(with: CVPixelBuffer) throws -> Self { throw _unavailable() }
  open func applyingExifOrientation(_ a: CGImagePropertyOrientation) -> Self { _missing("applyingExifOrientation") }
  open func dictionaryRepresentation(forAuxiliaryDataType: UnsafeMutablePointer<NSString?>? = nil) -> [AnyHashable : Any]? { _idle(); return nil }
}
extension AVSemanticSegmentationMatte { public struct MatteType: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let hair = MatteType(rawValue: "AVSemanticSegmentationMatteTypeHair")
  public static let skin = MatteType(rawValue: "AVSemanticSegmentationMatteTypeSkin")
  public static let teeth = MatteType(rawValue: "AVSemanticSegmentationMatteTypeTeeth")
  public static let glasses = MatteType(rawValue: "AVSemanticSegmentationMatteTypeGlasses")
} }
extension AVCaptureMovieFileOutput {
  public func supportedOutputSettingsKeys(for a: AVCaptureConnection) -> [String] { _idle(); return [] }
  public func recordsVideoOrientationAndMirroringChangesAsMetadataTrack(for a: AVCaptureConnection) -> Bool { _idle(); return false }
  public func setRecordsVideoOrientationAndMirroringChangesAsMetadataTrack(_ a: Bool, for b: AVCaptureConnection) { _idle() }
  public func setPrimaryConstituentDeviceSwitchingBehaviorForRecording(_ a: AVCaptureDevice.PrimaryConstituentDeviceSwitchingBehavior, restrictedSwitchingBehaviorConditions: AVCaptureDevice.PrimaryConstituentDeviceRestrictedSwitchingBehaviorConditions) { _idle() }
}
open class AVCaptureAudioFileOutput: NSObject, @unchecked Sendable {
  open var audioSettings: [String : Any]? = nil
  open var metadata: [AVMetadataItem] = []
  public static func availableOutputFileTypes() -> [AVFileType] { _idle(); return [] }
  open func startRecording(to: URL, outputFileType: AVFileType, recordingDelegate: any AVCaptureFileOutputRecordingDelegate) { _idle() }
}
extension AVCaptureFileOutput {
}
public protocol AVCaptureFileOutputDelegate: NSObjectProtocol {
  func fileOutputShouldProvideSampleAccurateRecordingStart(_ a: AVCaptureFileOutput) -> Bool
  func fileOutput(_ a: AVCaptureFileOutput, didOutputSampleBuffer: CMSampleBuffer, from: AVCaptureConnection)
}
extension AVCaptureFileOutputDelegate {
  public func fileOutputShouldProvideSampleAccurateRecordingStart(_ a: AVCaptureFileOutput) -> Bool { false }
  public func fileOutput(_ a: AVCaptureFileOutput, didOutputSampleBuffer: CMSampleBuffer, from: AVCaptureConnection) {  }
}
extension AVCaptureFileOutputRecordingDelegate {
  public func fileOutput(_ a: AVCaptureFileOutput, didStartRecordingTo: URL, startPTS: CMTime, from: [AVCaptureConnection]) {  }
  public func fileOutput(_ a: AVCaptureFileOutput, willFinishRecordingTo: URL, from: [AVCaptureConnection], error: (any Error)?) {  }
}
extension AVCaptureVideoDataOutput {
  public func recommendedMovieMetadata(forVideoCodecType: AVVideoCodecType, assetWriterOutputFileType: AVFileType) -> [AVMetadataItem]? { _idle(); return nil }
  public func recommendedVideoSettings(forVideoCodecType: AVVideoCodecType, assetWriterOutputFileType: AVFileType) -> [String : Any]? { _idle(); return nil }
  public func recommendedVideoSettings(forVideoCodecType: AVVideoCodecType, assetWriterOutputFileType: AVFileType, outputFileURL: URL? = nil) -> [String : Any]? { _idle(); return nil }
  public func recommendedVideoSettingsForAssetWriter(writingTo: AVFileType) -> [String : Any]? { _idle(); return nil }
  public func availableVideoCodecTypesForAssetWriter(writingTo: AVFileType) -> [AVVideoCodecType] { _idle(); return [] }
}
extension AVCaptureVideoDataOutputSampleBufferDelegate {
}
extension AVCaptureAudioDataOutput {
}
extension AVCaptureAudioDataOutputSampleBufferDelegate {
}
open class AVCaptureSpatialAudioMetadataSampleGenerator: NSObject, @unchecked Sendable {
  private var _timedMetadataSampleBufferFormatDescription: CMFormatDescription?; open var timedMetadataSampleBufferFormatDescription: CMFormatDescription { get { _timedMetadataSampleBufferFormatDescription ?? _missing() } set { _timedMetadataSampleBufferFormatDescription = newValue } }
  open func analyzeAudioSample(_ a: CMSampleBuffer) -> OSStatus { _idle(); return -4 }
  open func newTimedMetadataSampleBufferAndResetAnalyzer() -> Unmanaged<CMSampleBuffer>? { _idle(); return nil }
  open func resetAnalyzer() { _idle() }
}
open class AVCaptureScreenInput: NSObject, @unchecked Sendable {
  open var minFrameDuration: CMTime = .invalid
  open var cropRect: CGRect = .zero
  open var scaleFactor: CGFloat = 0
  open var capturesCursor: Bool = false
  open var capturesMouseClicks: Bool = false
  open var removesDuplicateFrames: Bool = false
}
open class AVCaptureBroadcastVideoOutput: NSObject, @unchecked Sendable {
  open weak var delegate: (any AVCaptureBroadcastVideoOutputDelegate)? = nil
  open var delegateCallbackQueue: DispatchQueue? = nil
  open var videoSettings: [String : Any]? = nil
  open var maxBufferedFrameCount: Int = 0
  public static var maxSupportedBufferedFrameCount: Int { 0 }
  open var droppedFrameReplacementPolicy: AVCaptureBroadcastVideoOutput.DroppedFrameReplacementPolicy = .blackFrame
  private var _ancillaryDataEncoder: AVCaptureAncillaryDataEncoder?; open var ancillaryDataEncoder: AVCaptureAncillaryDataEncoder { get { if let it = _ancillaryDataEncoder { return it }; let it: AVCaptureAncillaryDataEncoder = AVCaptureAncillaryDataEncoder(); _ancillaryDataEncoder = it; return it } set { _ancillaryDataEncoder = newValue } }
  open func setDelegate(_ a: (any AVCaptureBroadcastVideoOutputDelegate)?, queue: DispatchQueue? = nil) { _idle() }
  open func resetFrameBuffer() { _idle() }
  public static func new() -> Self { _missing("new") }
}
extension AVCaptureBroadcastVideoOutput { public enum DroppedFrameReplacementPolicy: Int, Sendable {
  case blackFrame = 1
  case repeatPreviousFrame = 0
} }
public protocol AVCaptureBroadcastVideoOutputDelegate: NSObjectProtocol {
  func broadcastVideoOutput(_ a: AVCaptureBroadcastVideoOutput, didDropVideoFrameWithPresentationTimeStamp: CMTime, from: AVCaptureConnection)
}
extension AVCaptureBroadcastVideoOutputDelegate {
  public func broadcastVideoOutput(_ a: AVCaptureBroadcastVideoOutput, didDropVideoFrameWithPresentationTimeStamp: CMTime, from: AVCaptureConnection) {  }
}
open class AVCaptureAncillaryDataEncoder: NSObject, @unchecked Sendable {
  open var currentUserDefinedAncillaryData: [AVCaptureAncillaryDataUserKey : Any] = [:]
  open var isEnabled: Bool = false
  open var userDefinedAncillaryDataSizeRemaining: Int16 = 0
  open func removeRDD18AncillaryData(forTag: UInt16) { _idle() }
  open func setRDD18AncillaryData(_ a: Data, forTag: UInt16) throws { throw _unavailable() }
  open func setRDD18AncillaryDataString(_ a: String, forTag: UInt16) throws { throw _unavailable() }
  open func setUserInstanceUID(_ a: UUID, forUserUDAMVersion: NSNumber) { _idle() }
}
public struct AVCaptureAncillaryDataUserKey: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let rdd18InstanceUID = AVCaptureAncillaryDataUserKey(rawValue: "AVCaptureAncillaryDataUserKeyRDD18InstanceUID")
  public static let rdd18UDAMSetVersion = AVCaptureAncillaryDataUserKey(rawValue: "AVCaptureAncillaryDataUserKeyRDD18UDAMSetVersion")
  public static let rdd18UserItems = AVCaptureAncillaryDataUserKey(rawValue: "AVCaptureAncillaryDataUserKeyRDD18UserItems")
}
extension AVCaptureDepthDataOutput {
}
extension AVCaptureDepthDataOutputDelegate {
}
extension AVDepthData {
}
open class AVCaptureMetadataInput: NSObject, @unchecked Sendable {
  public convenience init(formatDescription: CMMetadataFormatDescription, clock: CMClock) { self.init() }
  open func append(_ a: AVTimedMetadataGroup) throws { throw _unavailable() }
}
extension AVCaptureMetadataOutput {
}
extension AVCaptureMetadataOutputObjectsDelegate {
}
extension AVMetadataObject.ObjectType {
}
open class AVMetadataFaceObject: NSObject, @unchecked Sendable {
  open var faceID: Int = 0
  open var hasRollAngle: Bool = false
  open var rollAngle: CGFloat = 0
  open var hasYawAngle: Bool = false
  open var yawAngle: CGFloat = 0
}
open class AVMetadataCatHeadObject: NSObject, @unchecked Sendable {
}
open class AVMetadataDogHeadObject: NSObject, @unchecked Sendable {
}
open class AVMetadataBodyObject: NSObject, @unchecked Sendable {
  open var bodyID: Int = 0
}
open class AVMetadataCatBodyObject: NSObject, @unchecked Sendable {
}
open class AVMetadataDogBodyObject: NSObject, @unchecked Sendable {
}
open class AVMetadataHumanBodyObject: NSObject, @unchecked Sendable {
}
open class AVMetadataHumanFullBodyObject: NSObject, @unchecked Sendable {
}
open class AVMetadataSalientObject: NSObject, @unchecked Sendable {
  open var objectID: Int = 0
}
extension AVCaptureDataOutputSynchronizer {
}
extension AVCaptureDataOutputSynchronizerDelegate {
  public func dataOutputSynchronizer(_ a: AVCaptureDataOutputSynchronizer, didOutput: AVCaptureSynchronizedDataCollection) {  }
}
extension AVCaptureSynchronizedDataCollection {
}
open class AVComposition: NSObject, @unchecked Sendable {
  open var tracks: [AVCompositionTrack] = []
  open var trackGroups: [AVAssetTrackGroup] = []
  open var duration: CMTime = .invalid
  open var providesPreciseDurationAndTiming: Bool = false
  open var minimumTimeOffsetFromLive: CMTime = .invalid
  open var metadata: [AVMetadataItem] = []
  open var commonMetadata: [AVMetadataItem] = []
  open var availableMetadataFormats: [AVMetadataFormat] = []
  open var creationDate: AVMetadataItem? = nil
  open var lyrics: String? = nil
  open var isPlayable: Bool = false
  open var isReadable: Bool = false
  open var isExportable: Bool = false
  open var isComposable: Bool = false
  open var isCompatibleWithAirPlayVideo: Bool = false
  open var isCompatibleWithSavedPhotosAlbum: Bool = false
  open var preferredRate: Float = 0
  open var preferredVolume: Float = 0
  open var preferredTransform: CGAffineTransform = .identity
  private var _preferredMediaSelection: AVMediaSelection?; open var preferredMediaSelection: AVMediaSelection { get { if let it = _preferredMediaSelection { return it }; let it: AVMediaSelection = AVMediaSelection(); _preferredMediaSelection = it; return it } set { _preferredMediaSelection = newValue } }
  private var _preferredDisplayCriteria: AVDisplayCriteria?; open var preferredDisplayCriteria: AVDisplayCriteria { get { if let it = _preferredDisplayCriteria { return it }; let it: AVDisplayCriteria = AVDisplayCriteria(); _preferredDisplayCriteria = it; return it } set { _preferredDisplayCriteria = newValue } }
  open var allMediaSelections: [AVMediaSelection] = []
  open var availableMediaCharacteristicsWithMediaSelectionOptions: [AVMediaCharacteristic] = []
  open var availableChapterLocales: [Locale] = []
  open var naturalSize: CGSize = .zero
  open var urlAssetInitializationOptions: [String : Any] = [:]
  open var hasProtectedContent: Bool = false
  open var canContainFragments: Bool = false
  open var containsFragments: Bool = false
  open var overallDurationHint: CMTime = .invalid
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVCompositionTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVCompositionTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVCompositionTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func track(withTrackID: CMPersistentTrackID) -> AVCompositionTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVCompositionTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVCompositionTrack] { _idle(); return [] }
  open func unusedTrackID() -> CMPersistentTrackID { _missing("unusedTrackID") }
  open func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  open func mediaSelectionGroup(forMediaCharacteristic: AVMediaCharacteristic) -> AVMediaSelectionGroup? { _idle(); return nil }
  open func chapterMetadataGroups(bestMatchingPreferredLanguages: [String]) -> [AVTimedMetadataGroup] { _idle(); return [] }
  open func chapterMetadataGroups(withTitleLocale: Locale, containingItemsWithCommonKeys: [AVMetadataKey]? = nil) -> [AVTimedMetadataGroup] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVCompositionTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVCompositionTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVCompositionTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVCompositionTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVCompositionTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVCompositionTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVCompositionTrack: NSObject, @unchecked Sendable {
  open var isPlayable: Bool = false
  open var isDecodable: Bool = false
  open var isEnabled: Bool = false
  open var isSelfContained: Bool = false
  open var totalSampleDataLength: Int64 = 0
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  private var _naturalTimeScale: CMTimeScale?; open var naturalTimeScale: CMTimeScale { get { _naturalTimeScale ?? _missing() } set { _naturalTimeScale = newValue } }
  open var estimatedDataRate: Float = 0
  open var languageCode: String? = nil
  open var extendedLanguageTag: String? = nil
  open var formatDescriptions: [Any] = []
  open var formatDescriptionReplacements: [AVCompositionTrackFormatDescriptionReplacement] = []
  open var naturalSize: CGSize = .zero
  open var preferredTransform: CGAffineTransform = .identity
  open var preferredVolume: Float = 0
  open var hasAudioSampleDependencies: Bool = false
  open var nominalFrameRate: Float = 0
  open var minFrameDuration: CMTime = .invalid
  open var requiresFrameReordering: Bool = false
  open var metadata: [AVMetadataItem] = []
  open var commonMetadata: [AVMetadataItem] = []
  open var availableMetadataFormats: [AVMetadataFormat] = []
  open var segments: [AVCompositionTrackSegment] = []
  open var canProvideSampleCursors: Bool = false
  open func hasMediaCharacteristic(_ a: AVMediaCharacteristic) -> Bool { _idle(); return false }
  open func samplePresentationTime(forTrackTime: CMTime) -> CMTime { _idle(); return .invalid }
  open func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  open func segment(forTrackTime: CMTime) -> AVCompositionTrackSegment? { _idle(); return nil }
}
open class AVCompositionTrackFormatDescriptionReplacement: NSObject, @unchecked Sendable {
  private var _originalFormatDescription: CMFormatDescription?; open var originalFormatDescription: CMFormatDescription { get { _originalFormatDescription ?? _missing() } set { _originalFormatDescription = newValue } }
  private var _replacementFormatDescription: CMFormatDescription?; open var replacementFormatDescription: CMFormatDescription { get { _replacementFormatDescription ?? _missing() } set { _replacementFormatDescription = newValue } }
}
open class AVCompositionTrackSegment: NSObject, @unchecked Sendable {
  open var sourceURL: URL? = nil
  private var _sourceTrackID: CMPersistentTrackID?; open var sourceTrackID: CMPersistentTrackID { get { _sourceTrackID ?? _missing() } set { _sourceTrackID = newValue } }
  open var isEmpty: Bool = false
  public convenience init(timeRange: CMTimeRange) { self.init() }
  public convenience init(url: URL, trackID: CMPersistentTrackID, sourceTimeRange: CMTimeRange, targetTimeRange: CMTimeRange) { self.init() }
  public convenience init(URL: URL, trackID: CMPersistentTrackID, sourceTimeRange: CMTimeRange, targetTimeRange: CMTimeRange) { self.init() }
}
open class AVMutableComposition: NSObject, @unchecked Sendable {
  open var tracks: [AVMutableCompositionTrack] = []
  open var naturalSize: CGSize = .zero
  public convenience init(urlAssetInitializationOptions: [String : Any]? = nil) { self.init() }
  public convenience init(URLAssetInitializationOptions: [String : Any]? = nil) { self.init() }
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVMutableCompositionTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVMutableCompositionTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVMutableCompositionTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func track(withTrackID: CMPersistentTrackID) -> AVMutableCompositionTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVMutableCompositionTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVMutableCompositionTrack] { _idle(); return [] }
  open func mutableTrack(compatibleWith: AVAssetTrack) -> AVMutableCompositionTrack? { _idle(); return nil }
  open func addMutableTrack(withMediaType: AVMediaType, preferredTrackID: CMPersistentTrackID) -> AVMutableCompositionTrack? { _idle(); return nil }
  open func removeTrack(_ a: AVCompositionTrack) { _idle() }
  open func removeTimeRange(_ a: CMTimeRange) { _idle() }
  open func scaleTimeRange(_ a: CMTimeRange, toDuration: CMTime) { _idle() }
  open func insertEmptyTimeRange(_ a: CMTimeRange) { _idle() }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAsset, at: CMTime, completionHandler: @escaping ((any Error)?) -> Void) { _idle(); return completionHandler(_unavailable()) }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAsset, at: CMTime) throws { throw _unavailable() }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAsset, at: CMTime, isolation: isolated (any Actor)? = nil) async throws { throw _unavailable() }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVMutableCompositionTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMutableCompositionTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVMutableCompositionTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMutableCompositionTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVMutableCompositionTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMutableCompositionTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAsset, at: CMTime) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in insertTimeRange(a, of: of, at: at, completionHandler: { error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: ()) } }) } }
}
open class AVMutableCompositionTrack: NSObject, @unchecked Sendable {
  open var isEnabled: Bool = false
  private var _naturalTimeScale: CMTimeScale?; open var naturalTimeScale: CMTimeScale { get { _naturalTimeScale ?? _missing() } set { _naturalTimeScale = newValue } }
  open var languageCode: String? = nil
  open var extendedLanguageTag: String? = nil
  open var preferredTransform: CGAffineTransform = .identity
  open var preferredVolume: Float = 0
  open var segments: [AVCompositionTrackSegment]! = nil
  open func insertEmptyTimeRange(_ a: CMTimeRange) { _idle() }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAssetTrack, at: CMTime) throws { throw _unavailable() }
  open func insertTimeRanges(_ a: [NSValue], of: [AVAssetTrack], at: CMTime) throws { throw _unavailable() }
  open func removeTimeRange(_ a: CMTimeRange) { _idle() }
  open func scaleTimeRange(_ a: CMTimeRange, toDuration: CMTime) { _idle() }
  open func replaceFormatDescription(_ a: CMFormatDescription, with: CMFormatDescription? = nil) { _idle() }
  open func validateSegments(_ a: [AVCompositionTrackSegment]) throws { throw _unavailable() }
}
open class AVMovie: NSObject, @unchecked Sendable {
  open var canContainMovieFragments: Bool = false
  open var containsMovieFragments: Bool = false
  open var url: URL? = nil
  open var data: Data? = nil
  open var tracks: [AVMovieTrack] = []
  open var defaultMediaDataStorage: AVMediaDataStorage? = nil
  public convenience init(url: URL) { self.init(); self.url = url }
  public convenience init(url: URL, options: [String : Any]? = nil) { self.init(); self.url = url }
  public convenience init(data: Data, options: [String : Any]? = nil) { self.init(); self.data = data }
  public convenience init(URL: URL, options: [String : Any]? = nil) { self.init() }
  public static func movieTypes() -> [AVFileType] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVMovieTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func `is`(compatibleWithFileType: AVFileType) -> Bool { _idle(); return false }
  open func makeMovieHeader(fileType: AVFileType) throws -> Data { throw _unavailable() }
  open func writeHeader(to: URL, fileType: AVFileType, options: AVMovieWritingOptions = []) throws { throw _unavailable() }
  open func track(withTrackID: CMPersistentTrackID) -> AVMovieTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVMovieTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVMovieTrack] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVMovieTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMovieTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMovieTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMovieTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
public struct AVMovieWritingOptions: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let addMovieHeaderToDestination = AVMovieWritingOptions(rawValue: 1 << 0)
  public static let truncateDestinationToMovieHeaderOnly = AVMovieWritingOptions(rawValue: 1 << 1)
}
open class AVMovieTrack: NSObject, @unchecked Sendable {
  open var alternateGroupID: Int = 0
  open var mediaDataStorage: AVMediaDataStorage? = nil
  private var _mediaDecodeTimeRange: CMTimeRange?; open var mediaDecodeTimeRange: CMTimeRange { get { if let it = _mediaDecodeTimeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _mediaDecodeTimeRange = it; return it } set { _mediaDecodeTimeRange = newValue } }
  private var _mediaPresentationTimeRange: CMTimeRange?; open var mediaPresentationTimeRange: CMTimeRange { get { if let it = _mediaPresentationTimeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _mediaPresentationTimeRange = it; return it } set { _mediaPresentationTimeRange = newValue } }
}
open class AVMutableMovie: NSObject, @unchecked Sendable {
  open var isModified: Bool = false
  private var _timescale: CMTimeScale?; open var timescale: CMTimeScale { get { _timescale ?? _missing() } set { _timescale = newValue } }
  open var interleavingPeriod: CMTime = .invalid
  open var defaultMediaDataStorage: AVMediaDataStorage? = nil
  open var tracks: [AVMutableMovieTrack] = []
  open var trackGroups: [AVAssetTrackGroup] = []
  open var duration: CMTime = .invalid
  open var providesPreciseDurationAndTiming: Bool = false
  open var minimumTimeOffsetFromLive: CMTime = .invalid
  open var metadata: [AVMetadataItem] = []
  open var commonMetadata: [AVMetadataItem] = []
  open var availableMetadataFormats: [AVMetadataFormat] = []
  open var creationDate: AVMetadataItem? = nil
  open var lyrics: String? = nil
  open var isPlayable: Bool = false
  open var isReadable: Bool = false
  open var isExportable: Bool = false
  open var isComposable: Bool = false
  open var isCompatibleWithAirPlayVideo: Bool = false
  open var isCompatibleWithSavedPhotosAlbum: Bool = false
  open var preferredRate: Float = 0
  open var preferredVolume: Float = 0
  open var preferredTransform: CGAffineTransform = .identity
  private var _preferredMediaSelection: AVMediaSelection?; open var preferredMediaSelection: AVMediaSelection { get { if let it = _preferredMediaSelection { return it }; let it: AVMediaSelection = AVMediaSelection(); _preferredMediaSelection = it; return it } set { _preferredMediaSelection = newValue } }
  open var allMediaSelections: [AVMediaSelection] = []
  open var availableMediaCharacteristicsWithMediaSelectionOptions: [AVMediaCharacteristic] = []
  open var availableChapterLocales: [Locale] = []
  open var hasProtectedContent: Bool = false
  open var canContainFragments: Bool = false
  open var containsFragments: Bool = false
  open var overallDurationHint: CMTime = .invalid
  public convenience init(url: URL, options: [String : Any]? = nil, error: ()) throws { self.init() }
  public convenience init(data: Data, options: [String : Any]? = nil, error: ()) throws { self.init() }
  public convenience init(settingsFrom: AVMovie? = nil, options: [String : Any]? = nil) throws { self.init() }
  public convenience init(URL: URL, options: [String : Any]? = nil, error: ()) throws { self.init() }
  public convenience init(data: Data, options: [String : Any]? = nil) { self.init() }
  public convenience init(settingsFromMovie: AVMovie? = nil, options: [String : Any]? = nil) throws { self.init() }
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVMutableMovieTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVMutableMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVMutableMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func track(withTrackID: CMPersistentTrackID) -> AVMutableMovieTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVMutableMovieTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVMutableMovieTrack] { _idle(); return [] }
  open func unusedTrackID() -> CMPersistentTrackID { _missing("unusedTrackID") }
  open func mutableTrack(compatibleWith: AVAssetTrack) -> AVMutableMovieTrack? { _idle(); return nil }
  open func addMutableTrack(withMediaType: AVMediaType, copySettingsFrom: AVAssetTrack? = nil, options: [String : Any]? = nil) -> AVMutableMovieTrack? { _idle(); return nil }
  open func addMutableTracksCopyingSettings(from: [AVAssetTrack], options: [String : Any]? = nil) -> [AVMutableMovieTrack] { _idle(); return [] }
  open func removeTrack(_ a: AVMovieTrack) { _idle() }
  open func insertEmptyTimeRange(_ a: CMTimeRange) { _idle() }
  open func insertTimeRange(_ a: CMTimeRange, of: AVAsset, at: CMTime, copySampleData: Bool) throws { throw _unavailable() }
  open func scale(_ a: CMTimeRange, toDuration: CMTime) { _idle() }
  open func removeTimeRange(_ a: CMTimeRange) { _idle() }
  open func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  open func mediaSelectionGroup(forMediaCharacteristic: AVMediaCharacteristic) -> AVMediaSelectionGroup? { _idle(); return nil }
  open func chapterMetadataGroups(bestMatchingPreferredLanguages: [String]) -> [AVTimedMetadataGroup] { _idle(); return [] }
  open func chapterMetadataGroups(withTitleLocale: Locale, containingItemsWithCommonKeys: [AVMetadataKey]? = nil) -> [AVTimedMetadataGroup] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVMutableMovieTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMutableMovieTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVMutableMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMutableMovieTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVMutableMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVMutableMovieTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVMutableMovieTrack: NSObject, @unchecked Sendable {
  open var preferredMediaChunkAlignment: Int = 0
  open var preferredMediaChunkDuration: CMTime = .invalid
  open var preferredMediaChunkSize: Int = 0
  open var formatDescriptions: [Any] = []
  open var isModified: Bool = false
  open var alternateGroupID: Int = 0
  open var mediaDataStorage: AVMediaDataStorage? = nil
  open var sampleReferenceBaseURL: URL? = nil
  open var isPlayable: Bool = false
  open var isDecodable: Bool = false
  open var isEnabled: Bool = false
  open var isSelfContained: Bool = false
  open var hasProtectedContent: Bool = false
  open var totalSampleDataLength: Int64 = 0
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  private var _timescale: CMTimeScale?; open var timescale: CMTimeScale { get { _timescale ?? _missing() } set { _timescale = newValue } }
  private var _naturalTimeScale: CMTimeScale?; open var naturalTimeScale: CMTimeScale { get { _naturalTimeScale ?? _missing() } set { _naturalTimeScale = newValue } }
  open var estimatedDataRate: Float = 0
  open var languageCode: String? = nil
  open var extendedLanguageTag: String? = nil
  open var naturalSize: CGSize = .zero
  open var preferredTransform: CGAffineTransform = .identity
  open var layer: Int = 0
  open var cleanApertureDimensions: CGSize = .zero
  open var productionApertureDimensions: CGSize = .zero
  open var encodedPixelsDimensions: CGSize = .zero
  open var preferredVolume: Float = 0
  open var hasAudioSampleDependencies: Bool = false
  open var nominalFrameRate: Float = 0
  open var minFrameDuration: CMTime = .invalid
  open var requiresFrameReordering: Bool = false
  open var metadata: [AVMetadataItem] = []
  open var commonMetadata: [AVMetadataItem] = []
  open var availableMetadataFormats: [AVMetadataFormat] = []
  open var segments: [AVAssetTrackSegment] = []
  open var canProvideSampleCursors: Bool = false
  open func insertTimeRange(_ a: CMTimeRange, of: AVAssetTrack, at: CMTime, copySampleData: Bool) throws { throw _unavailable() }
  open func insertEmptyTimeRange(_ a: CMTimeRange) { _idle() }
  open func removeTimeRange(_ a: CMTimeRange) { _idle() }
  open func scaleTimeRange(_ a: CMTimeRange, toDuration: CMTime) { _idle() }
  open func append(_ a: CMSampleBuffer, decodeTime: UnsafeMutablePointer<CMTime>? = nil, presentationTime: UnsafeMutablePointer<CMTime>? = nil) throws { throw _unavailable() }
  open func insertMediaTimeRange(_ a: CMTimeRange, into: CMTimeRange) -> Bool { _idle(); return false }
  open func replaceFormatDescription(_ a: CMFormatDescription, with: CMFormatDescription) { _idle() }
  open func hasMediaCharacteristic(_ a: AVMediaCharacteristic) -> Bool { _idle(); return false }
  open func samplePresentationTime(forTrackTime: CMTime) -> CMTime { _idle(); return .invalid }
  open func metadata(forFormat: AVMetadataFormat) -> [AVMetadataItem] { _idle(); return [] }
  open func segment(forTrackTime: CMTime) -> AVAssetTrackSegment? { _idle(); return nil }
}
open class AVFragmentedMovie: NSObject, @unchecked Sendable {
  open var tracks: [AVFragmentedMovieTrack] = []
  open func loadTrack(withTrackID: CMPersistentTrackID, completionHandler: @escaping (AVFragmentedMovieTrack?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaType: AVMediaType, completionHandler: @escaping ([AVFragmentedMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic, completionHandler: @escaping ([AVFragmentedMovieTrack]?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func track(withTrackID: CMPersistentTrackID) -> AVFragmentedMovieTrack? { _idle(); return nil }
  open func tracks(withMediaType: AVMediaType) -> [AVFragmentedMovieTrack] { _idle(); return [] }
  open func tracks(withMediaCharacteristic: AVMediaCharacteristic) -> [AVFragmentedMovieTrack] { _idle(); return [] }
  open func loadTrack(withTrackID: CMPersistentTrackID) async throws -> AVFragmentedMovieTrack { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVFragmentedMovieTrack, any Error>) in loadTrack(withTrackID: withTrackID, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaType: AVMediaType) async throws -> [AVFragmentedMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVFragmentedMovieTrack], any Error>) in loadTracks(withMediaType: withMediaType, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  open func loadTracks(withMediaCharacteristic: AVMediaCharacteristic) async throws -> [AVFragmentedMovieTrack] { try await withCheckedThrowingContinuation { (done: CheckedContinuation<[AVFragmentedMovieTrack], any Error>) in loadTracks(withMediaCharacteristic: withMediaCharacteristic, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVFragmentedMovieTrack: NSObject, @unchecked Sendable {
}
open class AVFragmentedMovieMinder: NSObject, @unchecked Sendable {
  open var movies: [AVFragmentedMovie] = []
  open var mindingInterval: TimeInterval = 0
  public convenience init(movie: AVFragmentedMovie, mindingInterval: TimeInterval) { self.init(); self.mindingInterval = mindingInterval }
  open func add(_ a: AVFragmentedMovie) { _idle() }
  open func remove(_ a: AVFragmentedMovie) { _idle() }
}
open class AVSampleCursor: NSObject, @unchecked Sendable {
  open var decodeTimeStamp: CMTime = .invalid
  open var presentationTimeStamp: CMTime = .invalid
  private var _currentChunkInfo: AVSampleCursorChunkInfo?; open var currentChunkInfo: AVSampleCursorChunkInfo { get { if let it = _currentChunkInfo { return it }; let it: AVSampleCursorChunkInfo = AVSampleCursorChunkInfo(); _currentChunkInfo = it; return it } set { _currentChunkInfo = newValue } }
  private var _currentChunkStorageRange: AVSampleCursorStorageRange?; open var currentChunkStorageRange: AVSampleCursorStorageRange { get { if let it = _currentChunkStorageRange { return it }; let it: AVSampleCursorStorageRange = AVSampleCursorStorageRange(); _currentChunkStorageRange = it; return it } set { _currentChunkStorageRange = newValue } }
  open var currentChunkStorageURL: URL? = nil
  private var _currentSampleDependencyInfo: AVSampleCursorDependencyInfo?; open var currentSampleDependencyInfo: AVSampleCursorDependencyInfo { get { if let it = _currentSampleDependencyInfo { return it }; let it: AVSampleCursorDependencyInfo = AVSampleCursorDependencyInfo(); _currentSampleDependencyInfo = it; return it } set { _currentSampleDependencyInfo = newValue } }
  open var currentSampleDuration: CMTime = .invalid
  open var currentSampleIndexInChunk: Int64 = 0
  private var _currentSampleStorageRange: AVSampleCursorStorageRange?; open var currentSampleStorageRange: AVSampleCursorStorageRange { get { if let it = _currentSampleStorageRange { return it }; let it: AVSampleCursorStorageRange = AVSampleCursorStorageRange(); _currentSampleStorageRange = it; return it } set { _currentSampleStorageRange = newValue } }
  private var _currentSampleSyncInfo: AVSampleCursorSyncInfo?; open var currentSampleSyncInfo: AVSampleCursorSyncInfo { get { if let it = _currentSampleSyncInfo { return it }; let it: AVSampleCursorSyncInfo = AVSampleCursorSyncInfo(); _currentSampleSyncInfo = it; return it } set { _currentSampleSyncInfo = newValue } }
  private var _currentSampleAudioDependencyInfo: AVSampleCursorAudioDependencyInfo?; open var currentSampleAudioDependencyInfo: AVSampleCursorAudioDependencyInfo { get { if let it = _currentSampleAudioDependencyInfo { return it }; let it: AVSampleCursorAudioDependencyInfo = AVSampleCursorAudioDependencyInfo(); _currentSampleAudioDependencyInfo = it; return it } set { _currentSampleAudioDependencyInfo = newValue } }
  open var currentSampleDependencyAttachments: [AnyHashable : Any]? = nil
  open var samplesRequiredForDecoderRefresh: Int = 0
  open func step(byDecodeTime: CMTime, wasPinned: UnsafeMutablePointer<ObjCBool>? = nil) -> CMTime { _idle(); return .invalid }
  open func step(byPresentationTime: CMTime, wasPinned: UnsafeMutablePointer<ObjCBool>? = nil) -> CMTime { _idle(); return .invalid }
  open func stepInDecodeOrder(byCount: Int64) -> Int64 { _idle(); return 0 }
  open func stepInPresentationOrder(byCount: Int64) -> Int64 { _idle(); return 0 }
  open func copyCurrentSampleFormatDescription() -> CMFormatDescription { _missing("copyCurrentSampleFormatDescription") }
  open func maySamplesWithEarlierDecodeTimeStampsHavePresentationTimeStamps(laterThan: AVSampleCursor) -> Bool { _idle(); return false }
  open func maySamplesWithLaterDecodeTimeStampsHavePresentationTimeStamps(earlierThan: AVSampleCursor) -> Bool { _idle(); return false }
  open func comparePositionInDecodeOrder(withPositionOf: AVSampleCursor) -> ComparisonResult { _missing("comparePositionInDecodeOrder") }
}
public struct AVSampleCursorChunkInfo: @unchecked Sendable {
  public var chunkSampleCount: Int64 = 0
  private var _chunkHasUniformSampleSizes: ObjCBool?; public var chunkHasUniformSampleSizes: ObjCBool { get { _chunkHasUniformSampleSizes ?? _missing() } set { _chunkHasUniformSampleSizes = newValue } }
  private var _chunkHasUniformSampleDurations: ObjCBool?; public var chunkHasUniformSampleDurations: ObjCBool { get { _chunkHasUniformSampleDurations ?? _missing() } set { _chunkHasUniformSampleDurations = newValue } }
  private var _chunkHasUniformFormatDescriptions: ObjCBool?; public var chunkHasUniformFormatDescriptions: ObjCBool { get { _chunkHasUniformFormatDescriptions ?? _missing() } set { _chunkHasUniformFormatDescriptions = newValue } }
  public init() {  }
  public init(chunkSampleCount: Int64, chunkHasUniformSampleSizes: ObjCBool, chunkHasUniformSampleDurations: ObjCBool, chunkHasUniformFormatDescriptions: ObjCBool) { self.chunkSampleCount = chunkSampleCount; self.chunkHasUniformSampleSizes = chunkHasUniformSampleSizes; self.chunkHasUniformSampleDurations = chunkHasUniformSampleDurations; self.chunkHasUniformFormatDescriptions = chunkHasUniformFormatDescriptions }
}
public struct AVSampleCursorStorageRange: @unchecked Sendable {
  public var offset: Int64 = 0
  public var length: Int64 = 0
  public init() {  }
  public init(offset: Int64, length: Int64) { self.offset = offset; self.length = length }
}
public struct AVSampleCursorDependencyInfo: @unchecked Sendable {
  private var _sampleIndicatesWhetherItHasDependentSamples: ObjCBool?; public var sampleIndicatesWhetherItHasDependentSamples: ObjCBool { get { _sampleIndicatesWhetherItHasDependentSamples ?? _missing() } set { _sampleIndicatesWhetherItHasDependentSamples = newValue } }
  private var _sampleHasDependentSamples: ObjCBool?; public var sampleHasDependentSamples: ObjCBool { get { _sampleHasDependentSamples ?? _missing() } set { _sampleHasDependentSamples = newValue } }
  private var _sampleIndicatesWhetherItDependsOnOthers: ObjCBool?; public var sampleIndicatesWhetherItDependsOnOthers: ObjCBool { get { _sampleIndicatesWhetherItDependsOnOthers ?? _missing() } set { _sampleIndicatesWhetherItDependsOnOthers = newValue } }
  private var _sampleDependsOnOthers: ObjCBool?; public var sampleDependsOnOthers: ObjCBool { get { _sampleDependsOnOthers ?? _missing() } set { _sampleDependsOnOthers = newValue } }
  private var _sampleIndicatesWhetherItHasRedundantCoding: ObjCBool?; public var sampleIndicatesWhetherItHasRedundantCoding: ObjCBool { get { _sampleIndicatesWhetherItHasRedundantCoding ?? _missing() } set { _sampleIndicatesWhetherItHasRedundantCoding = newValue } }
  private var _sampleHasRedundantCoding: ObjCBool?; public var sampleHasRedundantCoding: ObjCBool { get { _sampleHasRedundantCoding ?? _missing() } set { _sampleHasRedundantCoding = newValue } }
  public init() {  }
  public init(sampleIndicatesWhetherItHasDependentSamples: ObjCBool, sampleHasDependentSamples: ObjCBool, sampleIndicatesWhetherItDependsOnOthers: ObjCBool, sampleDependsOnOthers: ObjCBool, sampleIndicatesWhetherItHasRedundantCoding: ObjCBool, sampleHasRedundantCoding: ObjCBool) { self.sampleIndicatesWhetherItHasDependentSamples = sampleIndicatesWhetherItHasDependentSamples; self.sampleHasDependentSamples = sampleHasDependentSamples; self.sampleIndicatesWhetherItDependsOnOthers = sampleIndicatesWhetherItDependsOnOthers; self.sampleDependsOnOthers = sampleDependsOnOthers; self.sampleIndicatesWhetherItHasRedundantCoding = sampleIndicatesWhetherItHasRedundantCoding; self.sampleHasRedundantCoding = sampleHasRedundantCoding }
}
public struct AVSampleCursorSyncInfo: @unchecked Sendable {
  private var _sampleIsFullSync: ObjCBool?; public var sampleIsFullSync: ObjCBool { get { _sampleIsFullSync ?? _missing() } set { _sampleIsFullSync = newValue } }
  private var _sampleIsPartialSync: ObjCBool?; public var sampleIsPartialSync: ObjCBool { get { _sampleIsPartialSync ?? _missing() } set { _sampleIsPartialSync = newValue } }
  private var _sampleIsDroppable: ObjCBool?; public var sampleIsDroppable: ObjCBool { get { _sampleIsDroppable ?? _missing() } set { _sampleIsDroppable = newValue } }
  public init() {  }
  public init(sampleIsFullSync: ObjCBool, sampleIsPartialSync: ObjCBool, sampleIsDroppable: ObjCBool) { self.sampleIsFullSync = sampleIsFullSync; self.sampleIsPartialSync = sampleIsPartialSync; self.sampleIsDroppable = sampleIsDroppable }
}
public struct AVSampleCursorAudioDependencyInfo: @unchecked Sendable {
  private var _audioSampleIsIndependentlyDecodable: ObjCBool?; public var audioSampleIsIndependentlyDecodable: ObjCBool { get { _audioSampleIsIndependentlyDecodable ?? _missing() } set { _audioSampleIsIndependentlyDecodable = newValue } }
  public var audioSamplePacketRefreshCount: Int = 0
  public init() {  }
  public init(audioSampleIsIndependentlyDecodable: ObjCBool, audioSamplePacketRefreshCount: Int) { self.audioSampleIsIndependentlyDecodable = audioSampleIsIndependentlyDecodable; self.audioSamplePacketRefreshCount = audioSamplePacketRefreshCount }
}
open class AVMediaDataStorage: NSObject, @unchecked Sendable {
  public convenience init(url: URL, options: [String : Any]? = nil) { self.init() }
  public convenience init(URL: URL, options: [String : Any]? = nil) { self.init() }
  open func url() -> URL? { _idle(); return nil }
}
open class AVVideoCompositionCoreAnimationTool: NSObject, @unchecked Sendable {
  public convenience init(configuration: AVVideoCompositionCoreAnimationTool.Configuration) { self.init() }
}
extension AVVideoCompositionCoreAnimationTool { public struct Configuration: @unchecked Sendable {
  init() {}
} }
open class AVVideoComposition: NSObject, @unchecked Sendable {
  open var renderSize: CGSize = .zero
  open var renderScale: Float = 0
  open var frameDuration: CMTime = .invalid
  open var animationTool: AVVideoCompositionCoreAnimationTool? = nil
  open var colorPrimaries: String? = nil
  open var colorTransferFunction: String? = nil
  open var colorYCbCrMatrix: String? = nil
  open var customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil
  open var outputBufferDescription: [[CMTag]]? = nil
  open var spatialVideoConfigurations: [AVSpatialVideoConfiguration] = []
  open var instructions: [any AVVideoCompositionInstructionProtocol] = []
  private var _sourceTrackIDForFrameTiming: CMPersistentTrackID?; open var sourceTrackIDForFrameTiming: CMPersistentTrackID { get { _sourceTrackIDForFrameTiming ?? _missing() } set { _sourceTrackIDForFrameTiming = newValue } }
  open var sourceSampleDataTrackIDs: [CMPersistentTrackID] = []
  private var _perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy?; open var perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy { get { _perFrameHDRDisplayMetadataPolicy ?? _missing() } set { _perFrameHDRDisplayMetadataPolicy = newValue } }
  public convenience init(configuration: AVVideoComposition.Configuration) { self.init() }
  public convenience init(applyingFiltersTo: AVAsset, applier: @escaping (AVCIImageFilteringParameters) async throws -> AVCIImageFilteringResult) async throws { self.init() }
  public convenience init(propertiesOf: AVAsset) { self.init() }
  public convenience init(asset: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void) { self.init() }
  public convenience init(propertiesOfAsset: AVAsset) { self.init() }
  public static func videoComposition(with: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void, completionHandler: @escaping (AVVideoComposition?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func videoComposition(withPropertiesOf: AVAsset, completionHandler: @escaping (AVVideoComposition?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  open func isValid(for a: [AVAssetTrack], assetDuration: CMTime, timeRange: CMTimeRange, validationDelegate: (any AVVideoCompositionValidationHandling)? = nil) -> Bool { _idle(); return false }
  open func determineValidity(for a: AVAsset? = nil, timeRange: CMTimeRange, validationDelegate: (any AVVideoCompositionValidationHandling)? = nil, completionHandler: @escaping (Bool, (any Error)?) -> Void) { _idle(); return completionHandler(false, _unavailable()) }
  open func isValid(for a: AVAsset? = nil, timeRange: CMTimeRange, validationDelegate: (any AVVideoCompositionValidationHandling)? = nil) -> Bool { _idle(); return false }
  public static func videoComposition(with: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void) async throws -> AVVideoComposition { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVVideoComposition, any Error>) in videoComposition(with: with, applyingCIFiltersWithHandler: applyingCIFiltersWithHandler, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public static func videoComposition(withPropertiesOf: AVAsset) async throws -> AVVideoComposition { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVVideoComposition, any Error>) in videoComposition(withPropertiesOf: withPropertiesOf, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  @discardableResult open func determineValidity(for a: AVAsset? = nil, timeRange: CMTimeRange, validationDelegate: (any AVVideoCompositionValidationHandling)? = nil) async throws -> Bool { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Bool, any Error>) in determineValidity(for: a, timeRange: timeRange, validationDelegate: validationDelegate, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension AVVideoComposition { public struct Configuration: @unchecked Sendable {
  public var renderSize: CGSize = .zero
  public var renderScale: Float = 0
  public var frameDuration: CMTime = .invalid
  public var animationTool: AVVideoCompositionCoreAnimationTool? = nil
  public var colorPrimaries: String? = nil
  public var colorTransferFunction: String? = nil
  public var colorYCbCrMatrix: String? = nil
  public var customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil
  public var outputBufferDescription: [[CMTag]]? = nil
  public var instructions: [any AVVideoCompositionInstructionProtocol] = []
  public var spatialVideoConfigurations: [AVSpatialVideoConfiguration] = []
  private var _perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy?; public var perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy { get { _perFrameHDRDisplayMetadataPolicy ?? _missing() } set { _perFrameHDRDisplayMetadataPolicy = newValue } }
  public var sourceSampleDataTrackIDs: [CMPersistentTrackID] = []
  private var _sourceTrackIDForFrameTiming: CMPersistentTrackID?; public var sourceTrackIDForFrameTiming: CMPersistentTrackID { get { _sourceTrackIDForFrameTiming ?? _missing() } set { _sourceTrackIDForFrameTiming = newValue } }
  public init(for a: AVAsset, prototypeInstruction: AVVideoCompositionInstruction? = nil) async throws {  }
  public init(animationTool: AVVideoCompositionCoreAnimationTool? = nil, colorPrimaries: String? = nil, colorTransferFunction: String? = nil, colorYCbCrMatrix: String? = nil, customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil, frameDuration: CMTime, instructions: [any AVVideoCompositionInstructionProtocol], outputBufferDescription: [[CMTag]]? = nil, perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy, renderScale: Float, renderSize: CGSize, sourceSampleDataTrackIDs: [CMPersistentTrackID], sourceTrackIDForFrameTiming: Int32, spatialVideoConfigurations: [AVSpatialVideoConfiguration]) { self.animationTool = animationTool; self.colorPrimaries = colorPrimaries; self.colorTransferFunction = colorTransferFunction; self.colorYCbCrMatrix = colorYCbCrMatrix; self.customVideoCompositorClass = customVideoCompositorClass; self.frameDuration = frameDuration; self.instructions = instructions; self.outputBufferDescription = outputBufferDescription; self.perFrameHDRDisplayMetadataPolicy = perFrameHDRDisplayMetadataPolicy; self.renderScale = renderScale; self.renderSize = renderSize; self.sourceSampleDataTrackIDs = sourceSampleDataTrackIDs; self.spatialVideoConfigurations = spatialVideoConfigurations }
  public init(animationTool: AVVideoCompositionCoreAnimationTool? = nil, colorPrimaries: String? = nil, colorTransferFunction: String? = nil, colorYCbCrMatrix: String? = nil, customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil, frameDuration: CMTime, instructions: [any AVVideoCompositionInstructionProtocol], outputBufferDescription: [[CMTag]]? = nil, renderScale: Float, renderSize: CGSize, sourceSampleDataTrackIDs: [CMPersistentTrackID], sourceTrackIDForFrameTiming: Int32, spatialVideoConfigurations: [AVSpatialVideoConfiguration]) { self.animationTool = animationTool; self.colorPrimaries = colorPrimaries; self.colorTransferFunction = colorTransferFunction; self.colorYCbCrMatrix = colorYCbCrMatrix; self.customVideoCompositorClass = customVideoCompositorClass; self.frameDuration = frameDuration; self.instructions = instructions; self.outputBufferDescription = outputBufferDescription; self.renderScale = renderScale; self.renderSize = renderSize; self.sourceSampleDataTrackIDs = sourceSampleDataTrackIDs; self.spatialVideoConfigurations = spatialVideoConfigurations }
  init() {}
} }
open class AVAsynchronousCIImageFilteringRequest: NSObject, @unchecked Sendable {
  private var _sourceImage: CIImage?; open var sourceImage: CIImage { get { _sourceImage ?? _missing() } set { _sourceImage = newValue } }
  open var compositionTime: CMTime = .invalid
  open var renderSize: CGSize = .zero
  open func finish(with: CIImage, context: CIContext? = nil) { _idle() }
  open func finish(with: any Error) { _idle() }
}
public struct AVCIImageFilteringParameters: @unchecked Sendable {
  public var compositionTime: CMTime = .invalid
  public var renderSize: CGSize = .zero
  private var _sourceImage: CIImage?; public var sourceImage: CIImage { get { _sourceImage ?? _missing() } set { _sourceImage = newValue } }
  init() {}
}
public struct AVCIImageFilteringResult: @unchecked Sendable {
  public var ciContext: CIContext? = nil
  private var _resultImage: CIImage?; public var resultImage: CIImage { get { _resultImage ?? _missing() } set { _resultImage = newValue } }
  public init(resultImage: CIImage, ciContext: CIContext? = nil) { self.resultImage = resultImage; self.ciContext = ciContext }
  init() {}
}
public struct AVSpatialVideoConfiguration: @unchecked Sendable {
  private var _which = ""
  public static var nonSpatial: AVSpatialVideoConfiguration { var it = AVSpatialVideoConfiguration(); it._which = "nonSpatial"; return it }
  public var cameraCalibrationDataLensCollection: CMFormatDescription.Extensions.Value.CameraCalibrationDataLensCollection? = nil
  public var cameraSystemBaseline: UInt32? = nil
  public var disparityAdjustment: Int32? = nil
  public var horizontalFieldOfView: UInt32? = nil
  public init() {  }
  public init(formatDescription: CMFormatDescription) {  }
}
public protocol AVVideoCompositionValidationHandling {
  func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidValueForKey: String) -> Bool
  func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingEmptyTimeRange: CMTimeRange) -> Bool
  func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTimeRangeIn: any AVVideoCompositionInstructionProtocol) -> Bool
  func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTrackIDIn: any AVVideoCompositionInstructionProtocol, layerInstruction: AVVideoCompositionLayerInstruction, asset: AVAsset) -> Bool
}
extension AVVideoCompositionValidationHandling {
  public func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidValueForKey: String) -> Bool { false }
  public func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingEmptyTimeRange: CMTimeRange) -> Bool { false }
  public func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTimeRangeIn: any AVVideoCompositionInstructionProtocol) -> Bool { false }
  public func videoComposition(_ a: AVVideoComposition, shouldContinueValidatingAfterFindingInvalidTrackIDIn: any AVVideoCompositionInstructionProtocol, layerInstruction: AVVideoCompositionLayerInstruction, asset: AVAsset) -> Bool { false }
}
public protocol AVVideoCompositionInstructionProtocol {
  var passthroughTrackID: CMPersistentTrackID { get }
  var requiredSourceTrackIDs: [NSValue]? { get }
  var requiredSourceSampleDataTrackIDs: [NSNumber] { get }
  var containsTweening: Bool { get }
  var enablePostProcessing: Bool { get }
  var timeRange: CMTimeRange { get }
}
extension AVVideoCompositionInstructionProtocol {
  public var requiredSourceTrackIDs: [NSValue]? { nil }
  public var requiredSourceSampleDataTrackIDs: [NSNumber] { [] }
  public var containsTweening: Bool { false }
  public var enablePostProcessing: Bool { false }
}
extension AVVideoComposition { public struct PerFrameHDRDisplayMetadataPolicy: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let propagate = PerFrameHDRDisplayMetadataPolicy(rawValue: "PerFrameHDRDisplayMetadataPolicy_Propagate")
  public static let generate = PerFrameHDRDisplayMetadataPolicy(rawValue: "PerFrameHDRDisplayMetadataPolicy_Generate")
} }
open class AVVideoCompositionInstruction: NSObject, @unchecked Sendable {
  open var backgroundColor: CGColor? = nil
  open var layerInstructions: [AVVideoCompositionLayerInstruction] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var enablePostProcessing: Bool = false
  open var requiredSourceTrackIDs: [NSValue] = []
  open var requiredSourceSampleDataTrackIDs: [NSNumber] = []
  private var _passthroughTrackID: CMPersistentTrackID?; open var passthroughTrackID: CMPersistentTrackID { get { _passthroughTrackID ?? _missing() } set { _passthroughTrackID = newValue } }
  public convenience init(configuration: AVVideoCompositionInstruction.Configuration) { self.init() }
}
extension AVVideoCompositionInstruction { public struct Configuration: @unchecked Sendable {
  public var backgroundColor: CGColor? = nil
  public var enablePostProcessing: Bool = false
  public var layerInstructions: [AVVideoCompositionLayerInstruction] = []
  public var requiredSourceSampleDataTrackIDs: [CMPersistentTrackID] = []
  private var _timeRange: CMTimeRange?; public var timeRange: CMTimeRange { get { _timeRange ?? CMTimeRange(start: .zero, duration: .zero) } set { _timeRange = newValue } }
  public init(backgroundColor: CGColor? = nil, enablePostProcessing: Bool, layerInstructions: [AVVideoCompositionLayerInstruction], requiredSourceSampleDataTrackIDs: [CMPersistentTrackID], timeRange: CMTimeRange) { self.backgroundColor = backgroundColor; self.enablePostProcessing = enablePostProcessing; self.layerInstructions = layerInstructions; self.requiredSourceSampleDataTrackIDs = requiredSourceSampleDataTrackIDs; self.timeRange = timeRange }
  init() {}
} }
open class AVVideoCompositionLayerInstruction: NSObject, @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; open var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  public convenience init(configuration: AVVideoCompositionLayerInstruction.Configuration) { self.init() }
  open func cropRectangleRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.CropRectangleRamp? { _idle(); return nil }
  open func getCropRectangleRamp(for a: CMTime, startCropRectangle: UnsafeMutablePointer<CGRect>? = nil, endCropRectangle: UnsafeMutablePointer<CGRect>? = nil, timeRange: UnsafeMutablePointer<CMTimeRange>? = nil) -> Bool { _idle(); return false }
  open func opacityRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.OpacityRamp? { _idle(); return nil }
  open func getOpacityRamp(for a: CMTime, startOpacity: UnsafeMutablePointer<Float>? = nil, endOpacity: UnsafeMutablePointer<Float>? = nil, timeRange: UnsafeMutablePointer<CMTimeRange>? = nil) -> Bool { _idle(); return false }
  open func transformRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.TransformRamp? { _idle(); return nil }
  open func getTransformRamp(for a: CMTime, start: UnsafeMutablePointer<CGAffineTransform>? = nil, end: UnsafeMutablePointer<CGAffineTransform>? = nil, timeRange: UnsafeMutablePointer<CMTimeRange>? = nil) -> Bool { _idle(); return false }
}
extension AVVideoCompositionLayerInstruction { public struct Configuration: @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; public var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  public init(assetTrack: AVAssetTrack) {  }
  public init(trackID: CMPersistentTrackID) { self.trackID = trackID }
  init() {}
  public func setCropRectangle(_ a: CGRect, at: CMTime) { _idle() }
  public func addCropRectangleRamp(_ a: AVVideoCompositionLayerInstruction.CropRectangleRamp) { _idle() }
  public func cropRectangleRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.CropRectangleRamp? { _idle(); return nil }
  public func setOpacity(_ a: Float, at: CMTime) { _idle() }
  public func addOpacityRamp(_ a: AVVideoCompositionLayerInstruction.OpacityRamp) { _idle() }
  public func opacityRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.OpacityRamp? { _idle(); return nil }
  public func setTransform(_ a: CGAffineTransform, at: CMTime) { _idle() }
  public func addTransformRamp(_ a: AVVideoCompositionLayerInstruction.TransformRamp) { _idle() }
  public func transformRamp(at: CMTime) -> AVVideoCompositionLayerInstruction.TransformRamp? { _idle(); return nil }
} }
extension AVVideoCompositionLayerInstruction { public struct CropRectangleRamp: @unchecked Sendable {
  public var end: CGRect = .zero
  public var start: CGRect = .zero
  private var _timeRange: CMTimeRange?; public var timeRange: CMTimeRange { get { _timeRange ?? CMTimeRange(start: .zero, duration: .zero) } set { _timeRange = newValue } }
  public init(timeRange: CMTimeRange, start: CGRect, end: CGRect) { self.timeRange = timeRange; self.start = start; self.end = end }
  init() {}
} }
extension AVVideoCompositionLayerInstruction { public struct OpacityRamp: @unchecked Sendable {
  public var end: Float = 0
  public var start: Float = 0
  private var _timeRange: CMTimeRange?; public var timeRange: CMTimeRange { get { _timeRange ?? CMTimeRange(start: .zero, duration: .zero) } set { _timeRange = newValue } }
  public init(timeRange: CMTimeRange, start: Float, end: Float) { self.timeRange = timeRange; self.start = start; self.end = end }
  init() {}
} }
extension AVVideoCompositionLayerInstruction { public struct TransformRamp: @unchecked Sendable {
  public var end: CGAffineTransform = .identity
  public var start: CGAffineTransform = .identity
  private var _timeRange: CMTimeRange?; public var timeRange: CMTimeRange { get { _timeRange ?? CMTimeRange(start: .zero, duration: .zero) } set { _timeRange = newValue } }
  public init(timeRange: CMTimeRange, start: CGAffineTransform, end: CGAffineTransform) { self.timeRange = timeRange; self.start = start; self.end = end }
  init() {}
} }
open class AVMutableVideoComposition: NSObject, @unchecked Sendable {
  open var frameDuration: CMTime = .invalid
  open var renderSize: CGSize = .zero
  open var renderScale: Float = 0
  open var animationTool: AVVideoCompositionCoreAnimationTool? = nil
  open var instructions: [any AVVideoCompositionInstructionProtocol] = []
  private var _perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy?; open var perFrameHDRDisplayMetadataPolicy: AVVideoComposition.PerFrameHDRDisplayMetadataPolicy { get { _perFrameHDRDisplayMetadataPolicy ?? _missing() } set { _perFrameHDRDisplayMetadataPolicy = newValue } }
  open var colorPrimaries: String? = nil
  open var colorTransferFunction: String? = nil
  open var colorYCbCrMatrix: String? = nil
  private var _sourceTrackIDForFrameTiming: CMPersistentTrackID?; open var sourceTrackIDForFrameTiming: CMPersistentTrackID { get { _sourceTrackIDForFrameTiming ?? _missing() } set { _sourceTrackIDForFrameTiming = newValue } }
  open var sourceSampleDataTrackIDs: [CMPersistentTrackID] = []
  open var customVideoCompositorClass: (any AVVideoCompositing.Type)? = nil
  public convenience init(propertiesOf: AVAsset) { self.init() }
  public convenience init(propertiesOf: AVAsset, prototypeInstruction: AVVideoCompositionInstruction) { self.init() }
  public convenience init(asset: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void) { self.init() }
  public convenience init(propertiesOfAsset: AVAsset, prototypeInstruction: AVVideoCompositionInstruction) { self.init() }
  public static func videoComposition(withPropertiesOf: AVAsset, completionHandler: @escaping (AVMutableVideoComposition?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func videoComposition(withPropertiesOf: AVAsset, prototypeInstruction: AVVideoCompositionInstruction, completionHandler: @escaping (AVMutableVideoComposition?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func videoComposition(with: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void, completionHandler: @escaping (AVMutableVideoComposition?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public static func videoComposition(withPropertiesOf: AVAsset) async throws -> AVMutableVideoComposition { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMutableVideoComposition, any Error>) in videoComposition(withPropertiesOf: withPropertiesOf, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public static func videoComposition(withPropertiesOf: AVAsset, prototypeInstruction: AVVideoCompositionInstruction) async throws -> AVMutableVideoComposition { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMutableVideoComposition, any Error>) in videoComposition(withPropertiesOf: withPropertiesOf, prototypeInstruction: prototypeInstruction, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
  public static func videoComposition(with: AVAsset, applyingCIFiltersWithHandler: @escaping (AVAsynchronousCIImageFilteringRequest) -> Void) async throws -> AVMutableVideoComposition { try await withCheckedThrowingContinuation { (done: CheckedContinuation<AVMutableVideoComposition, any Error>) in videoComposition(with: with, applyingCIFiltersWithHandler: applyingCIFiltersWithHandler, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
open class AVMutableVideoCompositionInstruction: NSObject, @unchecked Sendable {
  open var backgroundColor: CGColor? = nil
  open var layerInstructions: [AVVideoCompositionLayerInstruction] = []
  private var _timeRange: CMTimeRange?; open var timeRange: CMTimeRange { get { if let it = _timeRange { return it }; let it: CMTimeRange = CMTimeRange(start: .zero, duration: .zero); _timeRange = it; return it } set { _timeRange = newValue } }
  open var enablePostProcessing: Bool = false
  open var requiredSourceSampleDataTrackIDs: [NSNumber] = []
}
open class AVMutableVideoCompositionLayerInstruction: NSObject, @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; open var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  public convenience init(assetTrack: AVAssetTrack) { self.init() }
  open func setOpacity(_ a: Float, at: CMTime) { _idle() }
  open func setOpacityRamp(fromStartOpacity: Float, toEndOpacity: Float, timeRange: CMTimeRange) { _idle() }
  open func setTransform(_ a: CGAffineTransform, at: CMTime) { _idle() }
  open func setTransformRamp(fromStart: CGAffineTransform, toEnd: CGAffineTransform, timeRange: CMTimeRange) { _idle() }
  open func setCropRectangle(_ a: CGRect, at: CMTime) { _idle() }
  open func setCropRectangleRamp(fromStartCropRectangle: CGRect, toEndCropRectangle: CGRect, timeRange: CMTimeRange) { _idle() }
}
public protocol AVVideoCompositing {
  var sourcePixelBufferAttributes: [String : any Sendable]? { get }
  var requiredPixelBufferAttributesForRenderContext: [String : any Sendable] { get }
  var supportsHDRSourceFrames: Bool { get }
  var supportsWideColorSourceFrames: Bool { get }
  var canConformColorOfSourceFrames: Bool { get }
  var supportsSourceTaggedBuffers: Bool { get }
  func renderContextChanged(_ a: AVVideoCompositionRenderContext)
  func anticipateRendering(using: AVVideoCompositionRenderHint)
  func prerollForRendering(using: AVVideoCompositionRenderHint)
  func startRequest(_ a: AVAsynchronousVideoCompositionRequest)
  func cancelAllPendingVideoCompositionRequests()
}
extension AVVideoCompositing {
  public var sourcePixelBufferAttributes: [String : any Sendable]? { nil }
  public var requiredPixelBufferAttributesForRenderContext: [String : any Sendable] { [:] }
  public var supportsHDRSourceFrames: Bool { false }
  public var supportsWideColorSourceFrames: Bool { false }
  public var canConformColorOfSourceFrames: Bool { false }
  public var supportsSourceTaggedBuffers: Bool { false }
  public func renderContextChanged(_ a: AVVideoCompositionRenderContext) {  }
  public func anticipateRendering(using: AVVideoCompositionRenderHint) {  }
  public func prerollForRendering(using: AVVideoCompositionRenderHint) {  }
  public func startRequest(_ a: AVAsynchronousVideoCompositionRequest) {  }
  public func cancelAllPendingVideoCompositionRequests() {  }
}
open class AVVideoCompositionRenderContext: NSObject, @unchecked Sendable {
  private var _videoComposition: AVVideoComposition?; open var videoComposition: AVVideoComposition { get { if let it = _videoComposition { return it }; let it: AVVideoComposition = AVVideoComposition(); _videoComposition = it; return it } set { _videoComposition = newValue } }
  open var highQualityRendering: Bool = false
  open var renderScale: Float = 0
  open var renderTransform: CGAffineTransform = .identity
  open var size: CGSize = .zero
  private var _edgeWidths: AVEdgeWidths?; open var edgeWidths: AVEdgeWidths { get { if let it = _edgeWidths { return it }; let it: AVEdgeWidths = AVEdgeWidths(); _edgeWidths = it; return it } set { _edgeWidths = newValue } }
  private var _pixelAspectRatio: AVPixelAspectRatio?; open var pixelAspectRatio: AVPixelAspectRatio { get { if let it = _pixelAspectRatio { return it }; let it: AVPixelAspectRatio = AVPixelAspectRatio(); _pixelAspectRatio = it; return it } set { _pixelAspectRatio = newValue } }
  open func newPixelBuffer() -> CVPixelBuffer? { _idle(); return nil }
  open func makeMutablePixelBuffer() throws -> CVMutablePixelBuffer { throw _unavailable() }
}
public struct AVEdgeWidths: @unchecked Sendable {
  public var left: CGFloat = 0
  public var top: CGFloat = 0
  public var right: CGFloat = 0
  public var bottom: CGFloat = 0
  public init() {  }
  public init(left: CGFloat, top: CGFloat, right: CGFloat, bottom: CGFloat) { self.left = left; self.top = top; self.right = right; self.bottom = bottom }
}
public struct AVPixelAspectRatio: @unchecked Sendable {
  public var horizontalSpacing: Int = 0
  public var verticalSpacing: Int = 0
  public init() {  }
  public init(horizontalSpacing: Int, verticalSpacing: Int) { self.horizontalSpacing = horizontalSpacing; self.verticalSpacing = verticalSpacing }
}
open class AVVideoCompositionRenderHint: NSObject, @unchecked Sendable {
  open var startCompositionTime: CMTime = .invalid
  open var endCompositionTime: CMTime = .invalid
}
open class AVAsynchronousVideoCompositionRequest: NSObject, @unchecked Sendable {
  open var compositionTime: CMTime = .invalid
  private var _renderContext: AVVideoCompositionRenderContext?; open var renderContext: AVVideoCompositionRenderContext { get { if let it = _renderContext { return it }; let it: AVVideoCompositionRenderContext = AVVideoCompositionRenderContext(); _renderContext = it; return it } set { _renderContext = newValue } }
  private var _videoCompositionInstruction: (any AVVideoCompositionInstructionProtocol)?; open var videoCompositionInstruction: any AVVideoCompositionInstructionProtocol { get { _videoCompositionInstruction ?? _missing() } set { _videoCompositionInstruction = newValue } }
  open var sourceSampleDataTrackIDs: [CMPersistentTrackID] = []
  open var sourceTrackIDs: [NSNumber] = []
  open func attach(_ a: AVSpatialVideoConfiguration, to: inout CVMutablePixelBuffer) throws { throw _unavailable() }
  open func sourceFrame(byTrackID: CMPersistentTrackID) -> CVPixelBuffer? { _idle(); return nil }
  open func sourceReadOnlyPixelBuffer(byTrackID: CMPersistentTrackID) -> CVReadOnlyPixelBuffer? { _idle(); return nil }
  open func sourceSampleBuffer(byTrackID: CMPersistentTrackID) -> CMSampleBuffer? { _idle(); return nil }
  open func sourceTaggedDynamicBuffers(byTrackID: CMPersistentTrackID) -> [CMTaggedDynamicBuffer]? { _idle(); return nil }
  open func sourceTimedMetadata(byTrackID: CMPersistentTrackID) -> AVTimedMetadataGroup? { _idle(); return nil }
  open func finish(withComposedVideoFrame: CVPixelBuffer) { _idle() }
  open func finish(withComposedPixelBuffer: CVReadOnlyPixelBuffer) { _idle() }
  open func finish(withComposedTaggedBuffers: [CMTaggedDynamicBuffer]) { _idle() }
  open func finish(with: any Error) { _idle() }
  open func finishCancelledRequest() { _idle() }
}
open class AVAudioMixInputParameters: NSObject, @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; open var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? = nil
  open func getVolumeRamp(for a: CMTime, startVolume: UnsafeMutablePointer<Float>? = nil, endVolume: UnsafeMutablePointer<Float>? = nil, timeRange: UnsafeMutablePointer<CMTimeRange>? = nil) -> Bool { _idle(); return false }
}
public enum AVAudioMixInputParametersTrackID: CMPersistentTrackID, Sendable {
  case mixID
}
open class AVMutableAudioMix: NSObject, @unchecked Sendable {
  open var inputParameters: [AVAudioMixInputParameters] = []
}
open class AVMutableAudioMixInputParameters: NSObject, @unchecked Sendable {
  private var _trackID: CMPersistentTrackID?; open var trackID: CMPersistentTrackID { get { _trackID ?? _missing() } set { _trackID = newValue } }
  open var audioTimePitchAlgorithm: AVAudioTimePitchAlgorithm? = nil
  public convenience init(track: AVAssetTrack? = nil) { self.init() }
  open func setVolume(_ a: Float, at: CMTime) { _idle() }
  open func setVolumeRamp(fromStartVolume: Float, toEndVolume: Float, timeRange: CMTimeRange) { _idle() }
}
extension AVError {
  public static var applicationIsNotAuthorized: AVError.Code { .applicationIsNotAuthorized }
  public static var contentIsNotAuthorized: AVError.Code { .contentIsNotAuthorized }
  public static var contentIsProtected: AVError.Code { .contentIsProtected }
  public static var decodeFailed: AVError.Code { .decodeFailed }
  public static var decoderNotFound: AVError.Code { .decoderNotFound }
  public static var deviceAlreadyUsedByAnotherSession: AVError.Code { .deviceAlreadyUsedByAnotherSession }
  public static var deviceWasDisconnected: AVError.Code { .deviceWasDisconnected }
  public static var diskFull: AVError.Code { .diskFull }
  public static var encoderNotFound: AVError.Code { .encoderNotFound }
  public static var failedToLoadMediaData: AVError.Code { .failedToLoadMediaData }
  public static var invalidSourceMedia: AVError.Code { .invalidSourceMedia }
  public static var mediaServicesWereReset: AVError.Code { .mediaServicesWereReset }
  public static var noDataCaptured: AVError.Code { .noDataCaptured }
  public static var operationNotSupportedForAsset: AVError.Code { .operationNotSupportedForAsset }
  public static var outOfMemory: AVError.Code { .outOfMemory }
  public static var serverIncorrectlyConfigured: AVError.Code { .serverIncorrectlyConfigured }
  public static var sessionConfigurationChanged: AVError.Code { .sessionConfigurationChanged }
  public static var sessionNotRunning: AVError.Code { .sessionNotRunning }
}
open class AVMetadataCinematicVideoMetadataObject: NSObject, @unchecked Sendable {
  open var timedMetadataGroup: AVTimedMetadataGroup? = nil
  public static var cinematicVideoMetadataFormatDescription: CMFormatDescription? { nil }
}
open class AVMetadataFocusTrackedObject: NSObject, @unchecked Sendable {
}
public let AVURLAssetAllowsConstrainedNetworkAccessKey: String = "AVURLAssetAllowsConstrainedNetworkAccessKey"
public let AVURLAssetAllowsExpensiveNetworkAccessKey: String = "AVURLAssetAllowsExpensiveNetworkAccessKey"
public let AVURLAssetHTTPUserAgentKey: String = "AVURLAssetHTTPUserAgentKey"
public let AVURLAssetOverrideMIMETypeKey: String = "AVURLAssetOutOfBandMIMETypeKey"
public let AVURLAssetPrimarySessionIdentifierKey: String = "AVURLAssetPrimarySessionIdentifierKey"
public let AVURLAssetReferenceRestrictionsKey: String = "AVURLAssetReferenceRestrictionsKey"
public let AVURLAssetShouldSupportAliasDataReferencesKey: String = "AVURLAssetShouldSupportAliasDataReferencesKey"
public let AVURLAssetURLRequestAttributionKey: String = "AVURLAssetURLRequestAttributionKey"
public let AVURLAssetShouldParseExternalSphericalTagsKey: String = "AVURLAssetShouldParseExternalSphericalTagsKey"
public let AVAssetExportPresetHEVCHighestQualityWithAlpha: String = "AVAssetExportPresetHEVCHighestQualityWithAlpha"
public let AVAssetExportPresetHEVC3840x2160: String = "AVAssetExportPresetHEVC3840x2160"
public let AVAssetExportPresetHEVC1920x1080WithAlpha: String = "AVAssetExportPresetHEVC1920x1080WithAlpha"
public let AVAssetExportPresetHEVC3840x2160WithAlpha: String = "AVAssetExportPresetHEVC3840x2160WithAlpha"
public let AVAssetExportPresetHEVC4320x2160: String = "AVAssetExportPresetHEVC4320x2160"
public let AVAssetExportPresetHEVC7680x4320: String = "AVAssetExportPresetHEVC7680x4320"
public let AVAssetExportPresetMVHEVC960x960: String = "AVAssetExportPresetMVHEVC960x960"
public let AVAssetExportPresetMVHEVC1440x1440: String = "AVAssetExportPresetMVHEVC1440x1440"
public let AVAssetExportPresetMVHEVC4320x4320: String = "AVAssetExportPresetMVHEVC4320x4320"
public let AVAssetExportPresetMVHEVC7680x7680: String = "AVAssetExportPresetMVHEVC7680x7680"
public let AVAssetExportPresetAppleM4V480pSD: String = "AVAssetExportPresetAppleM4V480pSD"
public let AVAssetExportPresetAppleM4V720pHD: String = "AVAssetExportPresetAppleM4V720pHD"
public let AVAssetExportPresetAppleM4V1080pHD: String = "AVAssetExportPresetAppleM4V1080pHD"
public let AVAssetExportPresetAppleM4ViPod: String = "AVAssetExportPresetAppleM4ViPod"
public let AVAssetExportPresetAppleM4VAppleTV: String = "AVAssetExportPresetAppleM4VAppleTV"
public let AVAssetExportPresetAppleM4VCellular: String = "AVAssetExportPresetAppleM4VCellular"
public let AVAssetExportPresetAppleM4VWiFi: String = "AVAssetExportPresetAppleM4VWiFi"
public let AVAssetExportPresetAppleProRes422LPCM: String = "AVAssetExportPresetAppleProRes422LPCM"
public let AVAssetExportPresetAppleProRes4444LPCM: String = "AVAssetExportPresetAppleProRes4444LPCM"
public let AVVideoCodecAppleProRes422: String = "AVVideoCodecAppleProRes422"
public let AVVideoCodecAppleProRes4444: String = "AVVideoCodecAppleProRes4444"
public let AVVideoColorPrimaries_EBU_3213: String = "AVVideoColorPrimaries_EBU_3213"
public let AVVideoColorPrimaries_SMPTE_C: String = "SMPTE_C"
public let AVVideoLogTransferFunctionKey: String = "LogTransferFunction"
public let AVVideoLogTransferFunction_AppleLog: String = "com.apple.rec2020.apple-log"
public let AVVideoLogTransferFunction_AppleLog2: String = "com.apple.apple-wide-gamut.apple-log"
public let AVVideoTransferFunction_IEC_sRGB: String = "IEC_sRGB"
public let AVVideoTransferFunction_ITU_R_2100_HLG: String = "ITU_R_2100_HLG"
public let AVVideoTransferFunction_Linear: String = "Linear"
public let AVVideoTransferFunction_SMPTE_240M_1995: String = "AVVideoTransferFunction_SMPTE_240M_1995"
public let AVVideoTransferFunction_SMPTE_ST_2084_PQ: String = "SMPTE_ST_2084_PQ"
public let AVVideoYCbCrMatrix_SMPTE_240M_1995: String = "AVVideoYCbCrMatrix_SMPTE_240M_1995"
public let AVVideoDecompressionPropertiesKey: String = "AVVideoDecompressionPropertiesKey"
public let AVVideoAppleProRAWBitDepthKey: String = "AppleProRAWBitDepthKey"
public let AVStreamingKeyDeliveryContentKeyType: String = "com.apple.streamingkeydelivery.contentkey"
public let AVStreamingKeyDeliveryPersistentContentKeyType: String = "com.apple.streamingkeydelivery.persistentcontentkey"
public let AVVideoEncoderSpecificationKey: String = "AVVideoEncoderSpecificationKey"
public let AVPlayerItemTrackVideoFieldModeDeinterlaceFields: String = "AVPlayerItemTrackVideoFieldModeDeinterlaceFields"
public let AVCoreAnimationBeginTimeAtZero: CFTimeInterval = 1e-100
public let AVPlayerInterstitialEventMonitorScheduleRequestErrorKey: String = "InterstitialScheduleRequestCompletedErrorKey"
public let AVPlayerInterstitialEventMonitorScheduleRequestIdentifierKey: String = "InterstitialScheduleRequestCompletedIdentifierKey"
public let AVPlayerInterstitialEventMonitorScheduleRequestResponseKey: String = "InterstitialScheduleRequestCompletedResponseKey"
public let AVAssetDownloadTaskMinimumRequiredMediaBitrateKey: String = "AVAssetDownloadTaskMinimumRequiredMediaBitrateKey"
public let AVAssetDownloadTaskMinimumRequiredPresentationSizeKey: String = "AVAssetDownloadTaskMinimumRequiredPresentationSizeKey"
public let AVAssetDownloadTaskMediaSelectionKey: String = "AVAssetDownloadTaskMediaSelectionKey"
public let AVAssetDownloadTaskMediaSelectionPrefersMultichannelKey: String = "AVAssetDownloadTaskMediaSelectionPrefersMultichannelKey"
public let AVAssetDownloadTaskPrefersHDRKey: String = "AVAssetDownloadTaskPrefersHDRKey"
public let AVAssetDownloadTaskPrefersLosslessAudioKey: String = "AVAssetDownloadTaskPrefersLosslessAudioKey"
public let AVAssetResourceLoadingRequestStreamingContentKeyRequestRequiresPersistentKey: String = "StreamingContentKeyRequestRequiresPersistentKey"
public let AVContentKeyRequestProtocolVersionsKey: String = "ProtocolVersionsKey"
public let AVContentKeyRequestRequiresValidationDataInSecureTokenKey: String = "RequiresValidationDataInSecureTokenKey"
public let AVContentKeyRequestRandomDeviceIdentifierSeedKey: String = "RandomDeviceIdentifierSeedKey"
public let AVContentKeyRequestShouldRandomizeDeviceIdentifierKey: String = "ShouldRandomizeDeviceIdentifierKey"
public func AVSampleBufferAttachContentKey(_ a: CMSampleBuffer, _ b: AVContentKey, _ c: UnsafeMutablePointer<NSError?>?) -> Bool { _idle(); return false }
public let AVSampleBufferDisplayLayerFailedToDecodeNotificationErrorKey: String = "AVSampleBufferDisplayLayerFailedToDecodeNotificationErrorKey"
public let AVSampleBufferVideoRendererRequiresFlushToResumeDecodingDidChangeNotificationRequiresFlushKey: String = "AVSampleBufferVideoRendererRequiresFlushToResumeDecodingDidChangeNotificationRequiresFlushKey"
public let AVSampleBufferAudioRendererFlushTimeKey: String = "AVSampleBufferAudioRendererFlushTimeKey"
public let AVCaptureSessionInterruptionSystemPressureStateKey: String = "AVCaptureSessionInterruptionSystemPressureStateKey"
public let AVCaptureSessionInterruptionReasonKey: String = "AVCaptureSessionInterruptionReasonKey"
public let AVCaptureSessionErrorKey: String = "AVCaptureSessionErrorKey"
public let AVMovieReferenceRestrictionsKey: String = "AVMovieReferenceRestrictionsKey"
public let AVMovieShouldSupportAliasDataReferencesKey: String = "AVMovieShouldSupportAliasDataReferencesKey"
public let AVErrorDeviceKey: String = "AVErrorDeviceKey"
public let AVErrorDiscontinuityFlagsKey: String = "AVErrorDiscontinuityFlagsKey"
public let AVErrorFileSizeKey: String = "AVErrorFileSizeKey"
public let AVErrorFileTypeKey: String = "AVErrorFileTypeKey"
public let AVErrorMediaTypeKey: String = "AVErrorMediaTypeKey"
public let AVErrorMediaSubTypeKey: String = "AVErrorMediaSubTypeKey"
public let AVErrorPersistentTrackIDKey: String = "AVErrorPersistentTrackIDKey"
public let AVErrorPIDKey: String = "AVErrorPIDKey"
public let AVErrorPresentationTimeStampKey: String = "AVErrorPresentationTimeStampKey"
public let AVErrorRecordingSuccessfullyFinishedKey: String = "AVErrorRecordingSuccessfullyFinishedKey"
public let AVErrorTimeKey: String = "AVErrorTimeKey"
public let AVF_DEPLOYING_TO_2022_RELEASES_AND_LATER: Int32 = 0
