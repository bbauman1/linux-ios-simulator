@_exported import CoreMedia
import Foundation
import Glibc
import FoundationAdditions
@_exported import FoundationNetworking
@_exported import UIKit

public struct AVMediaType: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let video = Self("vide"), audio = Self("soun"), text = Self("text"), subtitle = Self("sbtl"), closedCaption = Self("clcp"), metadata = Self("meta"), muxed = Self("muxx"), timecode = Self("tmcd"), depthData = Self("dpth"), metadataObject = Self("mobj"), haptic = Self("hapt")
}
public struct AVFileType: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public init(_ rawValue: String) { self.rawValue = rawValue }
  public static let mp4 = Self("public.mpeg-4"), mov = Self("com.apple.quicktime-movie"), m4v = Self("com.apple.m4v-video"), m4a = Self("com.apple.m4a-audio"), mobile3GPP = Self("public.3gpp")
  public static let caf = Self("com.apple.coreaudio-format"), wav = Self("com.microsoft.waveform-audio"), aiff = Self("public.aiff-audio"), aifc = Self("public.aifc-audio"), mp3 = Self("public.mp3"), au = Self("public.au-audio")
  public static let jpg = Self("public.jpeg"), heic = Self("public.heic"), heif = Self("public.heif"), tif = Self("public.tiff"), dng = Self("com.adobe.raw-image")
}
public struct AVLayerVideoGravity: RawRepresentable, Hashable, Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let resizeAspect = Self(rawValue: "AVLayerVideoGravityResizeAspect"), resizeAspectFill = Self(rawValue: "AVLayerVideoGravityResizeAspectFill"), resize = Self(rawValue: "AVLayerVideoGravityResize")
}
public let AVFoundationErrorDomain = "AVFoundationErrorDomain"
public struct AVError: Error, CustomNSError, LocalizedError, Hashable, @unchecked Sendable {
  public enum Code: Int, Sendable {
    case unknown = -11800, maximumDurationReached = -11810, maximumFileSizeReached = -11811, outOfMemory = -11801, sessionNotRunning = -11803, deviceAlreadyUsedByAnotherSession = -11804, noDataCaptured = -11805, sessionConfigurationChanged = -11806, diskFull = -11807, failedToLoadMediaData = -11849, deviceWasDisconnected = -11808
    case mediaServicesWereReset = -11819, exportFailed = -11820, decodeFailed = -11821, invalidSourceMedia = -11822, fileAlreadyExists = -11823, contentIsProtected = -11831, noImageAtTime = -11832, decoderNotFound = -11833, encoderNotFound = -11834
    case contentIsNotAuthorized = -11835, applicationIsNotAuthorized = -11836, operationNotSupportedForAsset = -11838, serverIncorrectlyConfigured = -11850, torchLevelUnavailable = -11846, applicationIsNotAuthorizedToUseDevice = -11852, fileFormatNotRecognized = -11828, operationCancelled = -11878, invalidVideoComposition = -11841, compositionTrackSegmentsNotContiguous = -11824
    case mediaChanged = -11809, mediaDiscontinuity = -11812, maximumNumberOfSamplesForFileFormatReached = -11813, deviceNotConnected = -11814, deviceInUseByAnotherApplication = -11815, deviceLockedForConfigurationByAnotherProcess = -11817
    case sessionWasInterrupted = -11818, invalidCompositionTrackSegmentDuration = -11825, invalidCompositionTrackSegmentSourceStartTime = -11826, invalidCompositionTrackSegmentSourceDuration = -11827, fileFailedToParse = -11829, maximumStillImageCaptureRequestsExceeded = -11830
    case deviceIsNotAvailableInBackground = -11837, decoderTemporarilyUnavailable = -11839, encoderTemporarilyUnavailable = -11840, referenceForbiddenByReferencePolicy = -11842, invalidOutputURLPathExtension = -11843, screenCaptureFailed = -11844
    case displayWasDisabled = -11845, operationInterrupted = -11847, incompatibleAsset = -11848, failedToParse = -11853, fileTypeDoesNotSupportSampleReferences = -11854, undecodableMediaData = -11855
    case airPlayControllerRequiresInternet = -11856, airPlayReceiverRequiresInternet = -11857, videoCompositorFailed = -11858, recordingAlreadyInProgress = -11859, createContentKeyRequestFailed = -11860, unsupportedOutputSettings = -11861
    case operationNotAllowed = -11862, contentIsUnavailable = -11863, formatUnsupported = -11864, malformedDepth = -11865, contentNotUpdated = -11866, noLongerPlayable = -11867
    case noCompatibleAlternatesForExternalDisplay = -11868, noSourceTrack = -11869, externalPlaybackNotSupportedForAsset = -11870, operationNotSupportedForPreset = -11871, sessionHardwareCostOverage = -11872, unsupportedDeviceActiveFormat = -11873
    case incorrectlyConfigured = -11875, segmentStartedWithNonSyncSample = -11876, contentKeyRequestCancelled = -11879, invalidSampleCursor = -11880, failedToLoadSampleData = -11881, airPlayReceiverTemporarilyUnavailable = -11882
    case encodeFailed = -11883
  }
  public let code: Code
  private let info: [String: Any]
  public init(_ code: Code) { self.init(code, userInfo: [:]) }
  public init(_ code: Code, userInfo: [String: Any]) { self.code = code; info = userInfo }
  /// What Swift makes of an error from Objective-C
  public init(_nsError error: NSError) { self.init(Code(rawValue: error.code) ?? .unknown, userInfo: error.userInfo) }
  public var errorUserInfo: [String: Any] { info }
  public static func == (a: Self, b: Self) -> Bool { a.code == b.code }
  public func hash(into h: inout Hasher) { h.combine(code) }
  public var device: AVCaptureDevice? { info[AVErrorDeviceKey] as? AVCaptureDevice }
  public var mediaType: AVMediaType? { info[AVErrorMediaTypeKey] as? AVMediaType ?? (info[AVErrorMediaTypeKey] as? String).map(AVMediaType.init(rawValue:)) }
  public var time: CMTime? { info[AVErrorTimeKey] as? CMTime }
  public var fileSize: Int64? { info[AVErrorFileSizeKey] as? Int64 }
  public var processID: Int? { info[AVErrorPIDKey] as? Int }
  public static var errorDomain: String { AVFoundationErrorDomain }
  public var errorCode: Int { code.rawValue }
  public var errorDescription: String? {
    switch code {
    case .fileFormatNotRecognized: "Cannot Open"
    case .operationCancelled: "Operation Stopped"
    default: "The operation could not be completed"
    }
  }
  public static let unknown = Code.unknown, exportFailed = Code.exportFailed, fileAlreadyExists = Code.fileAlreadyExists, noImageAtTime = Code.noImageAtTime, fileFormatNotRecognized = Code.fileFormatNotRecognized, operationCancelled = Code.operationCancelled, applicationIsNotAuthorizedToUseDevice = Code.applicationIsNotAuthorizedToUseDevice
  public static let maximumDurationReached = Code.maximumDurationReached, maximumFileSizeReached = Code.maximumFileSizeReached
  public static let torchLevelUnavailable = Code.torchLevelUnavailable, invalidVideoComposition = Code.invalidVideoComposition, compositionTrackSegmentsNotContiguous = Code.compositionTrackSegmentsNotContiguous, mediaChanged = Code.mediaChanged, mediaDiscontinuity = Code.mediaDiscontinuity
  public static let maximumNumberOfSamplesForFileFormatReached = Code.maximumNumberOfSamplesForFileFormatReached, deviceNotConnected = Code.deviceNotConnected, deviceInUseByAnotherApplication = Code.deviceInUseByAnotherApplication, deviceLockedForConfigurationByAnotherProcess = Code.deviceLockedForConfigurationByAnotherProcess, sessionWasInterrupted = Code.sessionWasInterrupted
  public static let invalidCompositionTrackSegmentDuration = Code.invalidCompositionTrackSegmentDuration, invalidCompositionTrackSegmentSourceStartTime = Code.invalidCompositionTrackSegmentSourceStartTime, invalidCompositionTrackSegmentSourceDuration = Code.invalidCompositionTrackSegmentSourceDuration, fileFailedToParse = Code.fileFailedToParse, maximumStillImageCaptureRequestsExceeded = Code.maximumStillImageCaptureRequestsExceeded
  public static let deviceIsNotAvailableInBackground = Code.deviceIsNotAvailableInBackground, decoderTemporarilyUnavailable = Code.decoderTemporarilyUnavailable, encoderTemporarilyUnavailable = Code.encoderTemporarilyUnavailable, referenceForbiddenByReferencePolicy = Code.referenceForbiddenByReferencePolicy, invalidOutputURLPathExtension = Code.invalidOutputURLPathExtension
  public static let screenCaptureFailed = Code.screenCaptureFailed, displayWasDisabled = Code.displayWasDisabled, operationInterrupted = Code.operationInterrupted, incompatibleAsset = Code.incompatibleAsset, failedToParse = Code.failedToParse
  public static let fileTypeDoesNotSupportSampleReferences = Code.fileTypeDoesNotSupportSampleReferences, undecodableMediaData = Code.undecodableMediaData, airPlayControllerRequiresInternet = Code.airPlayControllerRequiresInternet, airPlayReceiverRequiresInternet = Code.airPlayReceiverRequiresInternet, videoCompositorFailed = Code.videoCompositorFailed
  public static let recordingAlreadyInProgress = Code.recordingAlreadyInProgress, createContentKeyRequestFailed = Code.createContentKeyRequestFailed, unsupportedOutputSettings = Code.unsupportedOutputSettings, operationNotAllowed = Code.operationNotAllowed, contentIsUnavailable = Code.contentIsUnavailable
  public static let formatUnsupported = Code.formatUnsupported, malformedDepth = Code.malformedDepth, contentNotUpdated = Code.contentNotUpdated, noLongerPlayable = Code.noLongerPlayable, noCompatibleAlternatesForExternalDisplay = Code.noCompatibleAlternatesForExternalDisplay
  public static let noSourceTrack = Code.noSourceTrack, externalPlaybackNotSupportedForAsset = Code.externalPlaybackNotSupportedForAsset, operationNotSupportedForPreset = Code.operationNotSupportedForPreset, sessionHardwareCostOverage = Code.sessionHardwareCostOverage, unsupportedDeviceActiveFormat = Code.unsupportedDeviceActiveFormat
  public static let incorrectlyConfigured = Code.incorrectlyConfigured, segmentStartedWithNonSyncSample = Code.segmentStartedWithNonSyncSample, contentKeyRequestCancelled = Code.contentKeyRequestCancelled, invalidSampleCursor = Code.invalidSampleCursor, failedToLoadSampleData = Code.failedToLoadSampleData
  public static let airPlayReceiverTemporarilyUnavailable = Code.airPlayReceiverTemporarilyUnavailable, encodeFailed = Code.encodeFailed
}

extension AVError.Code { public static func ~= (c: Self, e: any Error) -> Bool { (e as? AVError)?.code == c } }

public enum AVKeyValueStatus: Int, Sendable { case unknown, loading, loaded, failed, cancelled }
public class AVPartialAsyncProperty<Root>: @unchecked Sendable { init() {} }
public final class AVAsyncProperty<Root, Value>: AVPartialAsyncProperty<Root>, @unchecked Sendable {
  let get: (Root) -> Value
  init(_ get: @escaping (Root) -> Value) { self.get = get; super.init() }
  public enum Status { case notYetLoaded, loading, loaded(Value), failed(NSError) }
}
public protocol AVAsynchronousKeyValueLoading: AnyObject, Sendable { func _ready() async throws }
extension AVAsynchronousKeyValueLoading {
  public func load<A>(_ a: AVAsyncProperty<Self, A>, isolation: isolated (any Actor)? = #isolation) async throws -> A { try await _ready(); return a.get(self) }
  public func load<A, B>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B) { try await _ready(); return (a.get(self), b.get(self)) }
  public func load<A, B, C>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C) { try await _ready(); return (a.get(self), b.get(self), c.get(self)) }
  public func load<A, B, C, D>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, _ d: AVAsyncProperty<Self, D>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C, D) { try await _ready(); return (a.get(self), b.get(self), c.get(self), d.get(self)) }
  public func load<A, B, C, D, E>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, _ d: AVAsyncProperty<Self, D>, _ e: AVAsyncProperty<Self, E>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C, D, E) { try await _ready(); return (a.get(self), b.get(self), c.get(self), d.get(self), e.get(self)) }
  public func load<A, B, C, D, E, F>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, _ d: AVAsyncProperty<Self, D>, _ e: AVAsyncProperty<Self, E>, _ f: AVAsyncProperty<Self, F>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C, D, E, F) { try await _ready(); return (a.get(self), b.get(self), c.get(self), d.get(self), e.get(self), f.get(self)) }
  public func load<A, B, C, D, E, F, G>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, _ d: AVAsyncProperty<Self, D>, _ e: AVAsyncProperty<Self, E>, _ f: AVAsyncProperty<Self, F>, _ g: AVAsyncProperty<Self, G>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C, D, E, F, G) { try await _ready(); return (a.get(self), b.get(self), c.get(self), d.get(self), e.get(self), f.get(self), g.get(self)) }
  public func load<A, B, C, D, E, F, G, H>(_ a: AVAsyncProperty<Self, A>, _ b: AVAsyncProperty<Self, B>, _ c: AVAsyncProperty<Self, C>, _ d: AVAsyncProperty<Self, D>, _ e: AVAsyncProperty<Self, E>, _ f: AVAsyncProperty<Self, F>, _ g: AVAsyncProperty<Self, G>, _ h: AVAsyncProperty<Self, H>, isolation: isolated (any Actor)? = #isolation) async throws -> (A, B, C, D, E, F, G, H) { try await _ready(); return (a.get(self), b.get(self), c.get(self), d.get(self), e.get(self), f.get(self), g.get(self), h.get(self)) }
}
extension AVPartialAsyncProperty where Root: AVAsset {
  public static var duration: AVAsyncProperty<Root, CMTime> { .init { $0.duration } }
  public static var tracks: AVAsyncProperty<Root, [AVAssetTrack]> { .init { $0.tracks } }
  public static var isPlayable: AVAsyncProperty<Root, Bool> { .init { $0.isPlayable } }
  public static var isExportable: AVAsyncProperty<Root, Bool> { .init { $0.isExportable } }
  public static var isReadable: AVAsyncProperty<Root, Bool> { .init { $0.isReadable } }
  public static var hasProtectedContent: AVAsyncProperty<Root, Bool> { .init { $0.hasProtectedContent } }
  public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init { $0.preferredTransform } }
  public static var metadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init { $0.metadata } }
  public static var commonMetadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init { $0.commonMetadata } }
  public static var creationDate: AVAsyncProperty<Root, AVMetadataItem?> { .init { $0.creationDate } }
  public static var isComposable: AVAsyncProperty<Root, Bool> { .init { $0.isComposable } }
  public static var isCompatibleWithAirPlayVideo: AVAsyncProperty<Root, Bool> { .init { $0.isCompatibleWithAirPlayVideo } }
  public static var providesPreciseDurationAndTiming: AVAsyncProperty<Root, Bool> { .init { $0.providesPreciseDurationAndTiming } }
  public static var preferredRate: AVAsyncProperty<Root, Float> { .init { $0.preferredRate } }
  public static var preferredVolume: AVAsyncProperty<Root, Float> { .init { $0.preferredVolume } }
  public static var lyrics: AVAsyncProperty<Root, String?> { .init { $0.lyrics } }
  public static var trackGroups: AVAsyncProperty<Root, [AVAssetTrackGroup]> { .init { $0.trackGroups } }
  public static var availableMetadataFormats: AVAsyncProperty<Root, [AVMetadataFormat]> { .init { $0.availableMetadataFormats } }
  public static var availableChapterLocales: AVAsyncProperty<Root, [Locale]> { .init { $0.availableChapterLocales } }
  public static var allMediaSelections: AVAsyncProperty<Root, [AVMediaSelection]> { .init { $0.allMediaSelections } }
  public static var preferredMediaSelection: AVAsyncProperty<Root, AVMediaSelection> { .init { $0.preferredMediaSelection } }
  public static var availableMediaCharacteristicsWithMediaSelectionOptions: AVAsyncProperty<Root, [AVMediaCharacteristic]> { .init { $0.availableMediaCharacteristicsWithMediaSelectionOptions } }
  public static var canContainFragments: AVAsyncProperty<Root, Bool> { .init { $0.canContainFragments } }
  public static var containsFragments: AVAsyncProperty<Root, Bool> { .init { $0.containsFragments } }
  public static var overallDurationHint: AVAsyncProperty<Root, CMTime> { .init { $0.overallDurationHint } }
  public static var minimumTimeOffsetFromLive: AVAsyncProperty<Root, CMTime> { .init { $0.minimumTimeOffsetFromLive } }
}
extension AVPartialAsyncProperty where Root: AVAssetTrack {
  public static var naturalSize: AVAsyncProperty<Root, CGSize> { .init { $0.naturalSize } }
  public static var isEnabled: AVAsyncProperty<Root, Bool> { .init { $0.isEnabled } }
  public static var isDecodable: AVAsyncProperty<Root, Bool> { .init { $0.isDecodable } }
  public static var isSelfContained: AVAsyncProperty<Root, Bool> { .init { $0.isSelfContained } }
  public static var naturalTimeScale: AVAsyncProperty<Root, CMTimeScale> { .init { $0.naturalTimeScale } }
  public static var totalSampleDataLength: AVAsyncProperty<Root, Int64> { .init { $0.totalSampleDataLength } }
  public static var mediaCharacteristics: AVAsyncProperty<Root, [AVMediaCharacteristic]> { .init { $0.mediaCharacteristics } }
  public static var minFrameDuration: AVAsyncProperty<Root, CMTime> { .init { $0.minFrameDuration } }
  public static var preferredTransform: AVAsyncProperty<Root, CGAffineTransform> { .init { $0.preferredTransform } }
  public static var nominalFrameRate: AVAsyncProperty<Root, Float> { .init { $0.nominalFrameRate } }
  public static var estimatedDataRate: AVAsyncProperty<Root, Float> { .init { $0.estimatedDataRate } }
  public static var timeRange: AVAsyncProperty<Root, CMTimeRange> { .init { $0.timeRange } }
  public static var formatDescriptions: AVAsyncProperty<Root, [CMFormatDescription]> { .init { $0.formatDescriptions as! [CMFormatDescription] } }
  public static var isPlayable: AVAsyncProperty<Root, Bool> { .init { $0.isPlayable } }
  public static var languageCode: AVAsyncProperty<Root, String?> { .init { $0.languageCode } }
  public static var extendedLanguageTag: AVAsyncProperty<Root, String?> { .init { $0.extendedLanguageTag } }
  public static var isEnabled: AVAsyncProperty<Root, Bool> { .init { $0.isEnabled } }
  public static var isDecodable: AVAsyncProperty<Root, Bool> { .init { $0.isDecodable } }
  public static var isSelfContained: AVAsyncProperty<Root, Bool> { .init { $0.isSelfContained } }
  public static var totalSampleDataLength: AVAsyncProperty<Root, Int64> { .init { $0.totalSampleDataLength } }
  public static var preferredVolume: AVAsyncProperty<Root, Float> { .init { $0.preferredVolume } }
  public static var naturalTimeScale: AVAsyncProperty<Root, CMTimeScale> { .init { $0.naturalTimeScale } }
  public static var minFrameDuration: AVAsyncProperty<Root, CMTime> { .init { $0.minFrameDuration } }
  public static var requiresFrameReordering: AVAsyncProperty<Root, Bool> { .init { $0.requiresFrameReordering } }
  public static var hasAudioSampleDependencies: AVAsyncProperty<Root, Bool> { .init { $0.hasAudioSampleDependencies } }
  public static var canProvideSampleCursors: AVAsyncProperty<Root, Bool> { .init { $0.canProvideSampleCursors } }
  public static var segments: AVAsyncProperty<Root, [AVAssetTrackSegment]> { .init { $0.segments } }
  public static var metadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init { $0.commonMetadata } }
  public static var commonMetadata: AVAsyncProperty<Root, [AVMetadataItem]> { .init { $0.commonMetadata } }
  public static var availableMetadataFormats: AVAsyncProperty<Root, [AVMetadataFormat]> { .init { $0.availableMetadataFormats } }
  public static var mediaCharacteristics: AVAsyncProperty<Root, [AVMediaCharacteristic]> {
    .init { track in [.visual, .audible, .legible].filter { track.hasMediaCharacteristic($0) } }
  }
}
extension AVPartialAsyncProperty where Root: AVMetadataItem {
  public static var extraAttributes: AVAsyncProperty<Root, [AVMetadataExtraAttributeKey: Any]?> { .init { $0.extraAttributes } }
}
extension AVPartialAsyncProperty where Root: AVMetadataItem {
  public static var value: AVAsyncProperty<Root, (any NSCopying & NSObjectProtocol)?> { .init { $0.value } }
  public static var stringValue: AVAsyncProperty<Root, String?> { .init { $0.stringValue } }
  public static var dataValue: AVAsyncProperty<Root, Data?> { .init { $0.dataValue } }
  public static var dateValue: AVAsyncProperty<Root, Date?> { .init { $0.dateValue } }
  public static var numberValue: AVAsyncProperty<Root, NSNumber?> { .init { $0.numberValue } }
}

public struct AVMetadataKeySpace: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let common = Self(rawValue: "comn"), id3 = Self(rawValue: "org.id3"), iTunes = Self(rawValue: "itsk"), quickTimeMetadata = Self(rawValue: "mdta") }
public struct AVMetadataKey: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let commonKeyTitle = Self(rawValue: "title"), commonKeyArtist = Self(rawValue: "artist"), commonKeyAlbumName = Self(rawValue: "albumName"), commonKeyArtwork = Self(rawValue: "artwork"), commonKeyCreationDate = Self(rawValue: "creationDate"), commonKeyDescription = Self(rawValue: "description"), commonKeyAuthor = Self(rawValue: "author"), commonKeyLocation = Self(rawValue: "location"), commonKeyType = Self(rawValue: "type") }
public struct AVMetadataIdentifier: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }; public init(_ v: String) { rawValue = v }
  public static let commonIdentifierTitle = Self("common/title"), commonIdentifierArtist = Self("common/artist"), commonIdentifierAlbumName = Self("common/albumName"), commonIdentifierArtwork = Self("common/artwork"), commonIdentifierDescription = Self("common/description"), commonIdentifierCreationDate = Self("common/creationDate"), iTunesMetadataTrackSubTitle = Self("itsk/%A9st3"), quickTimeMetadataGenre = Self("mdta/com.apple.quicktime.genre"), quickTimeMetadataLocationISO6709 = Self("mdta/com.apple.quicktime.location.ISO6709") }
open class AVMetadataItem: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable {
  fileprivate(set) var item: (id: AVMetadataIdentifier?, value: (any NSCopying & NSObjectProtocol)?, language: String?) = (nil, nil, nil)
  public override init() { super.init() }
  open var identifier: AVMetadataIdentifier? { item.id }
  open var commonKey: AVMetadataKey? { (identifier?.rawValue).flatMap { $0.hasPrefix("common/") ? AVMetadataKey(rawValue: String($0.dropFirst(7))) : nil } }
  fileprivate var named: (space: AVMetadataKeySpace?, key: (any NSCopying & NSObjectProtocol)?) = (nil, nil)
  open var keySpace: AVMetadataKeySpace? { named.space ?? (commonKey == nil ? nil : .common) }
  open var key: (any NSCopying & NSObjectProtocol)? { named.key ?? commonKey.map { $0.rawValue as NSString } }
  open var value: (any NSCopying & NSObjectProtocol)? { item.value }
  open var extendedLanguageTag: String? { item.language }
  open var extraAttributes: [AVMetadataExtraAttributeKey: Any]? { extra }
  fileprivate var extra: [AVMetadataExtraAttributeKey: Any]?
  open var stringValue: String? { (value as? NSString).map { $0 as String } }
  open var numberValue: NSNumber? { value as? NSNumber }
  open var dataValue: Data? { (value as? NSData).map { $0 as Data } }
  open var dateValue: Date? { stringValue.flatMap { ISO8601DateFormatter().date(from: $0) } }
  public func _ready() async throws {}
  open class func metadataItems(from items: [AVMetadataItem], withKey key: Any?, keySpace: AVMetadataKeySpace?) -> [AVMetadataItem] { items.filter { i in key == nil || i.commonKey?.rawValue == (key as? AVMetadataKey)?.rawValue ?? (key as? String) } }
  /// Without what tells about the person or the place.
  open class func metadataItems(from items: [AVMetadataItem], filteredBy filter: AVMetadataItemFilter) -> [AVMetadataItem] {
    items.filter { i in let name = (i.identifier?.rawValue ?? "").lowercased(); return !["location", "gps", "xyz", "content.identifier", "accuracy", "direction"].contains { name.contains($0) } }
  }
  open class func metadataItems(from items: [AVMetadataItem], filteredByIdentifier id: AVMetadataIdentifier) -> [AVMetadataItem] { items.filter { $0.identifier == id } }
}
open class AVMutableMetadataItem: AVMetadataItem, @unchecked Sendable {
  open override var keySpace: AVMetadataKeySpace? { get { super.keySpace } set { named.space = newValue; identify() } }
  open override var key: (any NSCopying & NSObjectProtocol)? { get { super.key } set { named.key = newValue; identify() } }
  /// Space and key together are what `identifier` says in one name.
  private func identify() {
    guard let space = named.space, let key = named.key as? NSString else { return }
    item.id = AVMetadataIdentifier(rawValue: (space == .common ? "common" : space.rawValue) + "/" + (key as String))
  }
  open override var identifier: AVMetadataIdentifier? { get { item.id } set { item.id = newValue } }
  open override var value: (any NSCopying & NSObjectProtocol)? { get { item.value } set { item.value = newValue } }
  open override var extendedLanguageTag: String? { get { item.language } set { item.language = newValue } }
  open override var extraAttributes: [AVMetadataExtraAttributeKey: Any]? { get { extra } set { extra = newValue } }
}

public struct AVMediaCharacteristic: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
  public static let visual = Self(rawValue: "AVMediaCharacteristicVisual"), audible = Self(rawValue: "AVMediaCharacteristicAudible"), legible = Self(rawValue: "AVMediaCharacteristicLegible"), containsHDRVideo = Self(rawValue: "public.contains-hdr-video") }

open class AVAssetTrack: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable {
  let track: Probe.Track
  open private(set) weak var asset: AVAsset?
  init(_ track: Probe.Track, _ asset: AVAsset) { self.track = track; self.asset = asset }
  public func _ready() async throws {}
  open var trackID: CMPersistentTrackID { track.id }
  /// The number of the stream for ffmpeg
  var stream: Int { Int(track.id) - 1 }
  open var mediaType: AVMediaType { track.kind }
  open var naturalSize: CGSize { track.size }
  open var preferredVolume: Float { 1 }
  open var naturalTimeScale: CMTimeScale { timeRange.duration.timescale }
  open var nominalFrameRate: Float { Float(track.rate) }
  open var minFrameDuration: CMTime { track.rate > 0 ? CMTime(seconds: 1 / track.rate, preferredTimescale: 60000) : .invalid }
  open var estimatedDataRate: Float { Float(track.bits) }
  open var isPlayable: Bool { true }
  open var isEnabled: Bool { true }
  open var isDecodable: Bool { isPlayable }
  open var isSelfContained: Bool { true }
  open var naturalTimeScale: CMTimeScale { mediaType == .audio && track.sampleRate > 0 ? CMTimeScale(track.sampleRate) : 600 }
  /// From the data rate, so close rather than exact
  open var totalSampleDataLength: Int64 { Int64(track.bits * track.duration / 8) }
  open var mediaCharacteristics: [AVMediaCharacteristic] { [.visual, .audible, .legible].filter(hasMediaCharacteristic) }
  /// Which tracks belong together isn't read from the file.
  open var availableTrackAssociationTypes: [AssociationType] { [] }
  open func loadAssociatedTracks(ofType type: AssociationType) async throws -> [AVAssetTrack] { [] }
  open func associatedTracks(ofType type: AssociationType) -> [AVAssetTrack] { [] }
  public struct AssociationType: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let audioFallback = Self(rawValue: "fall"), chapterList = Self(rawValue: "chap"), forcedSubtitlesOnly = Self(rawValue: "forc"), selectionFollower = Self(rawValue: "folw"), timecode = Self(rawValue: "tmcd"), metadataReferent = Self(rawValue: "cdsc") }
  open var languageCode: String? { track.language }
  open var timeRange: CMTimeRange { CMTimeRange(start: .zero, duration: CMTime(seconds: track.duration, preferredTimescale: 600)) }
  /// Turns the stored picture upright, and moves it back to the origin.
  open var preferredTransform: CGAffineTransform {
    switch track.turned {
    case 90: CGAffineTransform(a: 0, b: 1, c: -1, d: 0, tx: track.size.height, ty: 0)
    case 180: CGAffineTransform(a: -1, b: 0, c: 0, d: -1, tx: track.size.width, ty: track.size.height)
    case 270: CGAffineTransform(a: 0, b: -1, c: 1, d: 0, tx: 0, ty: track.size.width)
    default: .identity
    }
  }
  open var formatDescriptions: [Any] {
    let types: [String: CMFormatDescription.MediaSubType] = ["h264": .h264, "hevc": .hevc, "mjpeg": .jpeg, "aac": .mpeg4AAC]
    return [CMFormatDescription(_mediaType: track.kind == .video ? .video : .audio, subType: types[track.codec] ?? .init(rawValue: 0), dimensions: CMVideoDimensions(width: Int32(track.size.width), height: Int32(track.size.height)), facts: track.noted.facts)]
  }
  open func hasMediaCharacteristic(_ c: AVMediaCharacteristic) -> Bool { c == .visual && mediaType == .video || c == .audible && mediaType == .audio || c == .legible && mediaType == .text }
}

open class AVAsset: NSObject, AVAsynchronousKeyValueLoading, @unchecked Sendable {
  private let loading = NSLock()
  private var result: Probe??
  /// Where the media is, for ffmpeg. A resource loader's data is in a file of its own.
  func location() -> URL? { nil }
  /// Reads the file's description on first use and waits for it, as Apple's synchronous properties do.
  var probe: Probe? {
    loading.lock(); defer { loading.unlock() }
    if let result { return result }
    let p = location().flatMap(Media.probe)
    result = .some(p)
    return p
  }
  var isLoaded: Bool { guard loading.try() else { return false }; defer { loading.unlock() }; return result != nil }
  public func _ready() async throws {
    if await withCheckedContinuation({ c in DispatchQueue.global().async { c.resume(returning: self.info != nil) } }) { return }
    throw AVError(.fileFormatNotRecognized)
  }
  public convenience init(url: URL) { self.init(_as: AVURLAsset(url: url)) }
  // AVAsset(url:) gives an AVURLAsset at Apple. Here it is an asset that asks one.
  private let inner: AVAsset?
  override init() { inner = nil; super.init() }
  private init(_as a: AVAsset) { inner = a; super.init() }

  open var duration: CMTime { info.map { $0.isLive ? .indefinite : CMTime(seconds: $0.duration, preferredTimescale: 600) } ?? .zero }
  var info: Probe? { (inner ?? self).probe }
  var source: AVAsset { inner ?? self }
  var _tracks: [AVAssetTrack] { info?.tracks.map { AVAssetTrack($0, self) } ?? [] }
  open var isPlayable: Bool { info != nil }
  open var isReadable: Bool { info != nil }
  open var isExportable: Bool { info != nil }
  open var isComposable: Bool { info != nil }
  open var hasProtectedContent: Bool { false }
  open var providesPreciseDurationAndTiming: Bool { true }
  open var preferredRate: Float { 1 }
  open var preferredVolume: Float { 1 }
  open var naturalSize: CGSize { tracks(withMediaType: .video).first?.naturalSize ?? .zero }
  /// A number that no track has yet
  open func unusedTrackID() -> CMPersistentTrackID { (tracks.map(\.trackID).max() ?? 0) + 1 }
  open var preferredTransform: CGAffineTransform { tracks.first { $0.mediaType == .video }?.preferredTransform ?? .identity }
  open var commonMetadata: [AVMetadataItem] {
    let names = ["title": "title", "artist": "artist", "album": "albumName", "comment": "description", "creation_time": "creationDate"]
    return (info?.tags ?? [:]).sorted { $0.key < $1.key }.compactMap { k, v in
      guard let name = names[k.lowercased()] else { return nil }
      let m = AVMetadataItem(); m.item = (AVMetadataIdentifier("common/" + name), v as NSString, nil); return m
    }
  }
  open var metadata: [AVMetadataItem] { commonMetadata }
  open var creationDate: AVMetadataItem? { commonMetadata.first { $0.commonKey == .commonKeyCreationDate } }
  @preconcurrency open func loadValuesAsynchronously(forKeys keys: [String], completionHandler: (@Sendable () -> Void)? = nil) { DispatchQueue.global().async { _ = self.info; completionHandler?() } }
  open func statusOfValue(forKey key: String, error: UnsafeMutablePointer<NSError?>?) -> AVKeyValueStatus {
    guard source.isLoaded else { return .unknown }
    guard info != nil else { error?.pointee = AVError(.fileFormatNotRecognized) as NSError; return .failed }
    return .loaded
  }
  open func cancelLoading() {}
}
// In extensions of a protocol, because a composition gives its own kind of tracks under the same names.
public protocol _HasTracks: AnyObject {}
extension AVAsset: _HasTracks {}
extension _HasTracks where Self: AVAsset {
  public var tracks: [AVAssetTrack] { _tracks }
  public func tracks(withMediaType t: AVMediaType) -> [AVAssetTrack] { _tracks.filter { $0.mediaType == t } }
  public func track(withTrackID id: CMPersistentTrackID) -> AVAssetTrack? { _tracks.first { $0.trackID == id } }
  public func tracks(withMediaCharacteristic c: AVMediaCharacteristic) -> [AVAssetTrack] { _tracks.filter { $0.hasMediaCharacteristic(c) } }
  public func loadTracks(withMediaCharacteristic c: AVMediaCharacteristic) async throws -> [AVAssetTrack] { try await _ready(); return tracks(withMediaCharacteristic: c) }
  public func loadTrack(withTrackID id: CMPersistentTrackID) async throws -> AVAssetTrack? { try await _ready(); return track(withTrackID: id) }
  public func loadTracks(withMediaType t: AVMediaType) async throws -> [AVAssetTrack] { try await _ready(); return tracks(withMediaType: t) }
  @preconcurrency public func loadTracks(withMediaType t: AVMediaType, completionHandler: @escaping @Sendable ([AVAssetTrack]?, (any Error)?) -> Void) {
    DispatchQueue.global().async { self.info == nil ? completionHandler(nil, AVError(.fileFormatNotRecognized)) : completionHandler(self._tracks.filter { $0.mediaType == t }, nil) }
  }
}
public let AVURLAssetPreferPreciseDurationAndTimingKey = "AVURLAssetPreferPreciseDurationAndTimingKey", AVURLAssetHTTPCookiesKey = "AVURLAssetHTTPCookiesKey", AVURLAssetAllowsCellularAccessKey = "AVURLAssetAllowsCellularAccessKey"
open class AVURLAsset: AVAsset, @unchecked Sendable {
  public let url: URL
  public let resourceLoader = AVAssetResourceLoader()
  private var copy: URL?
  public init(url: URL, options: [String: Any]? = nil) { self.url = url; super.init() }
  deinit { if let copy { try? FileManager.default.removeItem(at: copy) } }
  override func location() -> URL? {
    if url.isFileURL || ["http", "https"].contains(url.scheme?.lowercased()) { return url }
    if copy == nil { copy = resourceLoader.fetch(url) }
    return copy
  }
  open var assetCache: AVAssetCache? { nil }
  open class func audiovisualTypes() -> [AVFileType] { [.mp4, .mov, .m4v, .m4a, .mp3, .wav, .aiff, .caf, .mobile3GPP] }
  open class func isPlayableExtendedMIMEType(_ type: String) -> Bool { type.hasPrefix("video/") || type.hasPrefix("audio/") }
}
open class AVAssetCache: NSObject, @unchecked Sendable { open var isPlayableOffline: Bool { false } }

// An app can hand over the bytes itself, for addresses that only it understands.
public protocol AVAssetResourceLoaderDelegate: NSObjectProtocol {
  func resourceLoader(_ resourceLoader: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest) -> Bool
  func resourceLoader(_ resourceLoader: AVAssetResourceLoader, didCancel loadingRequest: AVAssetResourceLoadingRequest)
}
extension AVAssetResourceLoaderDelegate {
  public func resourceLoader(_ resourceLoader: AVAssetResourceLoader, shouldWaitForLoadingOfRequestedResource loadingRequest: AVAssetResourceLoadingRequest) -> Bool { false }
  public func resourceLoader(_ resourceLoader: AVAssetResourceLoader, didCancel loadingRequest: AVAssetResourceLoadingRequest) {}
}
open class AVAssetResourceLoader: NSObject, @unchecked Sendable {
  open private(set) weak var delegate: (any AVAssetResourceLoaderDelegate)?
  open private(set) var delegateQueue: DispatchQueue?
  open var preloadsEligibleContentKeys = false
  open func setDelegate(_ d: (any AVAssetResourceLoaderDelegate)?, queue: DispatchQueue?) { delegate = d; delegateQueue = queue }
  /// Asks for everything at once and keeps it in a file, where ffmpeg can jump around in it.
  func fetch(_ url: URL) -> URL? {
    guard let delegate else { return nil }
    let request = AVAssetResourceLoadingRequest(URLRequest(url: url)), file = FileManager.default.temporaryDirectory.appendingPathComponent("media-" + UUID().uuidString)
    var wait = false
    // The queue may be the one that asks, such as the main queue
    if let q = delegateQueue, q !== DispatchQueue.main || !Thread.isMainThread { q.sync { wait = delegate.resourceLoader(self, shouldWaitForLoadingOfRequestedResource: request) } }
    else { wait = delegate.resourceLoader(self, shouldWaitForLoadingOfRequestedResource: request) }
    guard wait, request.done.wait(timeout: .now() + 60) == .success, request.failure == nil, let data = request.dataRequest?.data, !data.isEmpty, (try? data.write(to: file)) != nil else { return nil }
    return file
  }
}
open class AVAssetResourceLoadingRequest: NSObject, @unchecked Sendable {
  public let request: URLRequest
  public let contentInformationRequest: AVAssetResourceLoadingContentInformationRequest? = .init()
  public let dataRequest: AVAssetResourceLoadingDataRequest? = .init()
  open private(set) var isFinished = false
  open var isCancelled: Bool { false }
  open var response: URLResponse?, redirect: URLRequest?
  let done = DispatchSemaphore(value: 0)
  private(set) var failure: (any Error)?
  init(_ r: URLRequest) { request = r }
  open func finishLoading() { guard !isFinished else { return }; isFinished = true; done.signal() }
  open func finishLoading(with error: (any Error)?) { failure = error ?? AVError(.unknown); finishLoading() }
}
open class AVAssetResourceLoadingContentInformationRequest: NSObject, @unchecked Sendable {
  open var contentType: String?, contentLength: Int64 = 0, isByteRangeAccessSupported = false, isEntireLengthAvailableOnDemand = false, renewalDate: Date?
  open var allowedContentTypes: [String]? { nil }
}
open class AVAssetResourceLoadingDataRequest: NSObject, @unchecked Sendable {
  fileprivate(set) var data = Data()
  open var requestedOffset: Int64 { 0 }
  open var requestedLength: Int { Int.max }
  open var requestsAllDataToEndOfResource: Bool { true }
  open var currentOffset: Int64 { Int64(data.count) }
  open func respond(with d: Data) { data.append(d) }
}

/// Pictures from a video
public typealias AVAssetImageGeneratorCompletionHandler = AVAssetImageGenerator.CompletionHandler

open class AVAssetImageGenerator: NSObject, @unchecked Sendable {
  public struct ApertureMode: RawRepresentable, Hashable, Sendable { public let rawValue: String; public init(rawValue: String) { self.rawValue = rawValue }
    public static let cleanAperture = Self(rawValue: "CleanAperture"), productionAperture = Self(rawValue: "ProductionAperture"), encodedPixels = Self(rawValue: "EncodedPixels") }
  public enum Result: Int, Sendable { case succeeded, failed, cancelled }
  public typealias CompletionHandler = @Sendable (CMTime, CGImage?, CMTime, Result, (any Error)?) -> Void
  public let asset: AVAsset
  open var appliesPreferredTrackTransform = false, maximumSize = CGSize.zero, apertureMode: ApertureMode?
  open var requestedTimeToleranceBefore = CMTime.positiveInfinity, requestedTimeToleranceAfter = CMTime.positiveInfinity
  open var videoComposition: AVVideoComposition? { didSet { composer = videoComposition.flatMap { Composer($0, asset) } } }
  private var composer: Composer?
  open var customVideoCompositor: (any AVVideoCompositing)? { composer?.custom }
  private var run = 0
  public init(asset: AVAsset) { self.asset = asset }
  open func copyCGImage(at t: CMTime, actualTime: UnsafeMutablePointer<CMTime>?) throws -> CGImage {
    guard let info = asset.info, let video = info.video, let url = asset.source.location() else { throw AVError(asset.info == nil ? .fileFormatNotRecognized : .noImageAtTime) }
    // The last frame begins before the end. ffmpeg turns the picture itself, unless the app wants it as stored.
    let last = max(0, info.duration - 1 / max(video.rate, 1) - 0.01), at = min(max(0, t.isNumeric ? t.seconds : 0), info.duration > 0 ? last : .infinity)
    if videoComposition != nil {
      guard let c = composer else { throw AVError(.invalidVideoComposition) }
      let at = (at * c.rate + 1e-6).rounded(.down) / c.rate
      guard let data = c.data(url, at: at), let image = try c.frame(data, at: at)?._picture(maximumSize, video.colors) else { throw AVError(.noImageAtTime) }
      actualTime?.pointee = CMTime(seconds: at, preferredTimescale: 600)
      return image
    }
    let (w, h) = Media.fit(info.shown, maximumSize)
    guard let image = Media.frame(url, at: at, w, h, video.colors) else { throw AVError(.noImageAtTime) }
    actualTime?.pointee = CMTime(seconds: at, preferredTimescale: 600)
    return image
  }
  open func image(at t: CMTime) async throws -> (image: CGImage, actualTime: CMTime) {
    try await withCheckedThrowingContinuation { c in
      DispatchQueue.global().async {
        var actual = CMTime.zero
        do { let i = try self.copyCGImage(at: t, actualTime: &actual); c.resume(returning: (i, actual)) } catch { c.resume(throwing: error) }
      }
    }
  }
  @preconcurrency open func generateCGImageAsynchronously(for t: CMTime, completionHandler h: @escaping @Sendable (CGImage?, CMTime, (any Error)?) -> Void) {
    generateCGImagesAsynchronously(forTimes: [NSValue(time: t)]) { _, i, at, _, e in h(i, at, e) }
  }
  open func generateCGImagesAsynchronously(forTimes times: [NSValue], completionHandler h: @escaping CompletionHandler) {
    let mine = run, all = times.map(\.timeValue)
    DispatchQueue.global().async {
      for t in all {
        guard self.run == mine else { h(t, nil, .zero, .cancelled, nil); continue }
        var actual = CMTime.zero
        do { let i = try self.copyCGImage(at: t, actualTime: &actual); h(t, i, actual, .succeeded, nil) } catch { h(t, nil, .zero, .failed, error) }
      }
    }
  }
  public func images(for times: [CMTime]) -> Images { Images(g: self, times: times) }
  open func cancelAllCGImageGeneration() { run += 1 }
  public struct Images: AsyncSequence, AsyncIteratorProtocol, Sendable {
    public enum Element: Sendable {
      case success(requestedTime: CMTime, image: CGImage, actualTime: CMTime), failure(requestedTime: CMTime, error: any Error)
      public var image: CGImage { get throws { switch self { case .success(_, let i, _): return i; case .failure(_, let e): throw e } } }
      public var requestedTime: CMTime { switch self { case .success(let t, _, _), .failure(let t, _): t } }
    }
    let g: AVAssetImageGenerator, times: [CMTime]
    var at = 0
    public func makeAsyncIterator() -> Images { self }
    public mutating func next() async -> Element? {
      guard at < times.count else { return nil }
      let t = times[at]; at += 1
      do { let r = try await g.image(at: t); return .success(requestedTime: t, image: r.image, actualTime: r.actualTime) } catch { return .failure(requestedTime: t, error: error) }
    }
  }
}
public let AVAssetExportPresetLowQuality = "AVAssetExportPresetLowQuality", AVAssetExportPresetMediumQuality = "AVAssetExportPresetMediumQuality", AVAssetExportPresetHighestQuality = "AVAssetExportPresetHighestQuality", AVAssetExportPresetPassthrough = "AVAssetExportPresetPassthrough", AVAssetExportPresetAppleM4A = "AVAssetExportPresetAppleM4A"
public let AVAssetExportPresetHEVCHighestQuality = "AVAssetExportPresetHEVCHighestQuality", AVAssetExportPresetHEVC1920x1080 = "AVAssetExportPresetHEVC1920x1080"
public let AVAssetExportPreset640x480 = "AVAssetExportPreset640x480", AVAssetExportPreset960x540 = "AVAssetExportPreset960x540", AVAssetExportPreset1280x720 = "AVAssetExportPreset1280x720", AVAssetExportPreset1920x1080 = "AVAssetExportPreset1920x1080", AVAssetExportPreset3840x2160 = "AVAssetExportPreset3840x2160"
/// Writes a smaller or shorter copy of a video. HEVC presets give H.264 here.
/// The name from before Swift had nested ones.
public typealias AVAssetExportSessionStatus = AVAssetExportSession.Status
open class AVAssetExportSession: _AVObject, @unchecked Sendable {
  public enum Status: Int, Sendable { case unknown, waiting, exporting, completed, failed, cancelled }
  public let asset: AVAsset, presetName: String
  open var outputURL: URL?, outputFileType: AVFileType?, shouldOptimizeForNetworkUse = false, timeRange = CMTimeRange(start: .zero, duration: .positiveInfinity), metadata: [AVMetadataItem]?, fileLengthLimit: Int64 = 0
  open private(set) var status = Status.unknown { didSet { changed() } }
  open private(set) var progress: Float = 0
  open private(set) var error: (any Error)?
  open var videoComposition: AVVideoComposition?, audioMix: AVAudioMix?, audioTimePitchAlgorithm = AVAudioTimePitchAlgorithm.spectral
  open private(set) var customVideoCompositor: (any AVVideoCompositing)?
  private var process: Process?
  open var supportedFileTypes: [AVFileType] { presetName == AVAssetExportPresetAppleM4A ? [.m4a] : [.mp4, .mov, .m4v] }
  private static let sizes: [(String, CGFloat, CGFloat)] = [(AVAssetExportPreset640x480, 640, 480), (AVAssetExportPreset960x540, 960, 540), (AVAssetExportPreset1280x720, 1280, 720), (AVAssetExportPreset1920x1080, 1920, 1080), (AVAssetExportPresetHEVC1920x1080, 1920, 1080), (AVAssetExportPreset3840x2160, 3840, 2160), (AVAssetExportPresetLowQuality, 224, 126), (AVAssetExportPresetMediumQuality, 568, 320), (AVAssetExportPresetHighestQuality, 1920, 1080), (AVAssetExportPresetHEVCHighestQuality, 1920, 1080)]
  public init?(asset: AVAsset, presetName: String) {
    guard Self.allExportPresets().contains(presetName) else { return nil }
    self.asset = asset; self.presetName = presetName
  }
  open class func allExportPresets() -> [String] { sizes.map(\.0) + [AVAssetExportPresetPassthrough, AVAssetExportPresetAppleM4A] }
  open class func exportPresets(compatibleWith asset: AVAsset) -> [String] { asset.isExportable ? allExportPresets() : [] }
  /// What the file may be for this preset. Apple's answer needs the asset to be read; ours goes by the preset alone.
  open func determineCompatibleFileTypes(completionHandler handler: @escaping @Sendable ([AVFileType]) -> Void) { let types = supportedFileTypes; DispatchQueue.global().async { handler(types) } }
  open var compatibleFileTypes: [AVFileType] { get async { supportedFileTypes } }
  open class func determineCompatibility(ofExportPreset presetName: String, with asset: AVAsset, outputFileType: AVFileType?, completionHandler handler: @escaping @Sendable (Bool) -> Void) {
    let fits = asset.isExportable && AVAssetExportSession(asset: asset, presetName: presetName).map { session in outputFileType.map { session.supportedFileTypes.contains($0) } ?? true } ?? false; DispatchQueue.global().async { handler(fits) }
  }
  open class func compatibility(ofExportPreset presetName: String, with asset: AVAsset, outputFileType: AVFileType?) async -> Bool {
    await withCheckedContinuation { c in determineCompatibility(ofExportPreset: presetName, with: asset, outputFileType: outputFileType) { c.resume(returning: $0) } }
  }
  open func cancelExport() { status = .cancelled; process?.terminate() }
  private func run() throws {
    guard status == .unknown else { throw AVError(.unknown) }
    status = .exporting
    do {
      guard let to = outputURL, let type = outputFileType, supportedFileTypes.contains(type) else { throw AVError(.exportFailed) }
      guard !FileManager.default.fileExists(atPath: to.path) else { throw AVError(.fileAlreadyExists) }
      guard let info = asset.info, let from = asset.source.location() else { throw AVError(.fileFormatNotRecognized) }
      var a = ["-v", "error", "-n"]
      let start = timeRange.start.isNumeric ? timeRange.start.seconds : 0
      if start > 0 { a += ["-ss", String(start)] }
      if timeRange.duration.isNumeric { a += ["-t", String(timeRange.duration.seconds)] }
      a += Media.source(from)
      if presetName == AVAssetExportPresetPassthrough, !(asset.source is AVComposition) { a += ["-c", "copy"] }
      else if presetName == AVAssetExportPresetAppleM4A { a += ["-vn"] + AVAudioMix.filters(audioMix, asset, info, from: start) + ["-c:a", "aac", "-aac_coder", "fast"] }
      else {
        if let c = videoComposition, info.video != nil {
          guard let made = Composer(c, asset, tool: true) else { throw AVError(.invalidVideoComposition) }
          customVideoCompositor = made.custom
          return try compose(made, url: from, to: to, type: type, start: start, info)
        }
        if info.video != nil, let s = Self.sizes.first(where: { $0.0 == presetName }) {
          let tall = info.shown.height > info.shown.width, (w, h) = Media.fit(info.shown, CGSize(width: tall ? s.2 : s.1, height: tall ? s.1 : s.2))
          a += ["-vf", "scale=\(w):\(h)" + info.video!.colors.scale(to: .hd), "-c:v", "libx264", "-preset", "veryfast", "-pix_fmt", "yuv420p"] + VideoColors.hd.arguments
        }
        let mix = presetName == AVAssetExportPresetAppleM4A ? [] : AVAudioMix.filters(audioMix, asset, info, from: start)
        a += mix + (mix.contains("-map") && info.video != nil ? ["-map", "0:v:0"] : [])
        a += ["-c:a", "aac", "-aac_coder", "fast"]
      }
      if shouldOptimizeForNetworkUse { a += ["-movflags", "+faststart"] }
      a += ["-f", type == .mov ? "mov" : "mp4", "file:" + to.path]
      guard let (p, out) = Media.start("ffmpeg", a) else { throw AVError(.encoderNotFound) }
      process = p; _ = out.readDataToEndOfFile(); p.finish()
      if status == .cancelled { try? FileManager.default.removeItem(at: to); throw AVError(.operationCancelled) }
      guard p.terminationStatus == 0 else { try? FileManager.default.removeItem(at: to); throw AVError(.exportFailed) }
      progress = 1; status = .completed
    } catch { self.error = error; if status != .cancelled { status = .failed }; throw error }
  }
  /// Makes every frame with the composition and gives them to the encoder, which takes the sound from the source.
  private func compose(_ c: Composer, url: URL, to: URL, type: AVFileType, start: Double, _ info: Probe) throws {
    let length = min(timeRange.duration.isNumeric ? timeRange.duration.seconds : .infinity, max(0, info.duration - start))
    guard let (reader, frames) = Media.start("ffmpeg", c.arguments(url, from: start, length: length)) else { throw AVError(.decoderNotFound) }
    process = reader
    var encoder: (Process, FileHandle)?, pipe: Int32 = -1, n = 0, ok = true
    // Reading, making frames and handing them to the encoder go on side by side, each a few frames ahead.
    let read = Belt<Data>(3), made = Belt<(CVPixelBuffer, PixelKind, Int32)>(3), sending = DispatchGroup(), sent = _Sent(frames), count = c.bytes
    Thread.detachNewThread { while let data = Media.read(sent.value, count), read.put(data) {}; read.end() }
    sending.enter()
    Thread.detachNewThread {
      defer { sending.leave() }
      while let (b, k, pipe) = made.take() {
        let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b), count = k.bytes(w, h)
        func all(_ p: UnsafeRawPointer) -> Bool {
          var at = 0
          while at < count { let sent = send(pipe, p + at, count - at, Int32(MSG_NOSIGNAL)); if sent > 0 { at += sent } else if sent == 0 || errno != EINTR { return false } }
          return true
        }
        let ok: Bool
        if !CVPixelBufferIsPlanar(b), CVPixelBufferGetBytesPerRow(b) * h == count {
          CVPixelBufferLockBaseAddress(b, .readOnly); ok = CVPixelBufferGetBaseAddress(b).map { all($0) } ?? false; CVPixelBufferUnlockBaseAddress(b, .readOnly)
        } else { let packed = UnsafeMutableRawPointer.allocate(byteCount: count, alignment: 64); k.copy(b, packed, into: false); ok = all(packed); packed.deallocate() }
        if !ok { made.stop() }
      }
    }
    defer { reader.terminate(); c.stop(); read.stop(); made.stop(); if pipe >= 0 { shutdown(pipe, Int32(SHUT_RDWR)); sending.wait(); close(pipe) } }
    do {
      while status != .cancelled, let data = read.take() {
        guard let b = try c.frame(data, at: start + Double(n) / c.rate) else { throw AVError(.exportFailed) }
        guard let k = PixelKind.of(CVPixelBufferGetPixelFormatType(b)) else { throw AVError(.exportFailed) }
        let w = CVPixelBufferGetWidth(b), h = CVPixelBufferGetHeight(b)
        if encoder == nil {
          var ends: [Int32] = [0, 0]
          guard socketpair(AF_UNIX, Int32(SOCK_STREAM.rawValue | SOCK_CLOEXEC.rawValue), 0, &ends) == 0 else { throw AVError(.exportFailed) }
          pipe = ends[0]
          var size = CGSize(width: w, height: h)
          if let s = Self.sizes.first(where: { $0.0 == presetName }) { let tall = h > w; size = CGSize(width: tall ? s.2 : s.1, height: tall ? s.1 : s.2) }
          let (W, H) = Media.fit(CGSize(width: w, height: h), size)
          let sound = info.tracks.contains { $0.kind == .audio }
          var a = ["-v", "error", "-n", "-f", "rawvideo", "-pix_fmt", k.name, "-s", "\(w)x\(h)", "-r", String(c.rate), "-i", "pipe:0"]
          if sound { a += ["-ss", String(start)] + (length.isFinite ? ["-t", String(length)] : []) + Media.source(url) }
          a += ["-map", "0:v"]
          if sound {
            let mix = AVAudioMix.filters(audioMix, asset, info, from: start, input: 1)
            a += (mix.isEmpty ? ["-map", "1:a:0"] : mix) + ["-c:a", "aac", "-aac_coder", "fast"]
          }
          // The file is BT.709 whatever went in.
          let from = info.video!.colors, old = from.primaries == "SMPTE_C"
          let tail = old ? from.scale() + ",format=yuv444p,colorspace=all=bt709:ispace=\(from.name):iprimaries=smpte170m:itrc=bt709:irange=tv" : from.scale(to: .hd)
          a += ["-vf", "scale=\(W):\(H):in_range=\(k.full ? "full" : "limited"):out_range=limited" + tail, "-c:v", "libx264", "-preset", "veryfast", "-pix_fmt", "yuv420p"] + VideoColors.hd.arguments
          if shouldOptimizeForNetworkUse { a += ["-movflags", "+faststart"] }
          a += ["-f", type == .mov ? "mov" : "mp4", "file:" + to.path]
          let other = FileHandle(fileDescriptor: ends[1], closeOnDealloc: true)
          encoder = Media.start("ffmpeg", a, input: other); try? other.close()
          guard encoder != nil else { throw AVError(.encoderNotFound) }
        }
        ok = made.put((b, k, pipe))
        guard ok else { break }
        n += 1
        if length.isFinite, length > 0 { progress = Float(min(0.99, Double(n) / c.rate / length)) }
      }
      if status == .cancelled { made.stop() } else { made.end() }
      if pipe >= 0 { if status == .cancelled { shutdown(pipe, Int32(SHUT_RDWR)) }; sending.wait(); shutdown(pipe, Int32(SHUT_WR)) }
      ok = ok && !made.stopped
      if let (p, out) = encoder { _ = out.readDataToEndOfFile(); p.finish(); ok = ok && p.terminationStatus == 0 } else { ok = false }
      if status == .cancelled { throw AVError(.operationCancelled) }
      guard ok else { throw AVError(.exportFailed) }
      progress = 1; status = .completed
    } catch {
      made.stop(); if pipe >= 0 { shutdown(pipe, Int32(SHUT_RDWR)); sending.wait(); close(pipe); pipe = -1 }
      encoder?.0.terminate(); encoder?.0.finish()
      if encoder != nil { try? FileManager.default.removeItem(at: to) }  // begun here: it didn't exist before
      throw error
    }
  }
  @preconcurrency open func exportAsynchronously(completionHandler h: @escaping @Sendable () -> Void) { DispatchQueue.global().async { try? self.run(); h() } }
  /// Ends without an error either way: the app looks at status.
  open func export() async { await withCheckedContinuation { c in exportAsynchronously { c.resume() } } }
  open func export(to url: URL, as type: AVFileType, isolation: isolated (any Actor)? = #isolation) async throws {
    outputURL = url; outputFileType = type
    try await withCheckedThrowingContinuation { (c: CheckedContinuation<Void, any Error>) in DispatchQueue.global().async { do { try self.run(); c.resume() } catch { c.resume(throwing: error) } } }
  }
}
/// The largest rectangle of some proportions inside another, centered
public func AVMakeRect(aspectRatio a: CGSize, insideRect r: CGRect) -> CGRect {
  guard a.width > 0, a.height > 0 else { return r }
  let k = min(r.width / a.width, r.height / a.height), s = CGSize(width: a.width * k, height: a.height * k)
  return CGRect(x: r.midX - s.width / 2, y: r.midY - s.height / 2, width: s.width, height: s.height)
}

open class AVMetadataItemFilter: NSObject, @unchecked Sendable {
  /// Leaves out what could tell who made a recording, or where.
  open class func forSharing() -> AVMetadataItemFilter { AVMetadataItemFilter() }
}
