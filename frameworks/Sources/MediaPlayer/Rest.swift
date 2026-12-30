// Names of MediaPlayer that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaPlayer: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("MediaPlayer: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension MPMusicPlayerController {
}
extension MPMediaPlayback {
}
extension MPSystemMusicPlayerController {
  public func openToPlay(_ a: MPMusicPlayerQueueDescriptor) {  }
}
extension MPMediaLibrary {
  public func getPlaylist(with: UUID, creationMetadata: MPMediaPlaylistCreationMetadata? = nil, completionHandler: @escaping (MPMediaPlaylist?, (any Error)?) -> Void) { _idle(); return completionHandler(nil, _unavailable()) }
  public func getPlaylist(with: UUID, creationMetadata: MPMediaPlaylistCreationMetadata? = nil) async throws -> MPMediaPlaylist { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MPMediaPlaylist, any Error>) in getPlaylist(with: with, creationMetadata: creationMetadata, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x!) } }) } }
}
extension MPMediaQuery {
}
open class MPMediaQuerySection: NSObject, @unchecked Sendable {
  open var title: String = ""
  open var range: NSRange = NSRange()
}
extension MPMediaPropertyPredicate {
}
open class MPMusicPlayerControllerQueue: NSObject, @unchecked Sendable {
  open var items: [MPMediaItem] = []
}
open class MPMusicPlayerControllerMutableQueue: NSObject, @unchecked Sendable {
  open func insert(_ a: MPMusicPlayerQueueDescriptor, after: MPMediaItem? = nil) { _idle() }
  open func remove(_ a: MPMediaItem) { _idle() }
}
extension MPMusicPlayerApplicationController {
  public func perform(queueTransaction: @escaping (MPMusicPlayerControllerMutableQueue) -> Void, completionHandler: @escaping (MPMusicPlayerControllerQueue, (any Error)?) -> Void) { _idle() }
  public func perform(queueTransaction: @escaping (MPMusicPlayerControllerMutableQueue) -> Void) async throws -> MPMusicPlayerControllerQueue { try await withCheckedThrowingContinuation { (done: CheckedContinuation<MPMusicPlayerControllerQueue, any Error>) in perform(queueTransaction: queueTransaction, completionHandler: { x, error in if let error { done.resume(throwing: error) } else { _idle(); return done.resume(returning: x) } }) } }
}
extension MPMusicPlayerMediaItemQueueDescriptor {
  public func setStartTime(_ a: TimeInterval, for b: MPMediaItem) { _idle() }
  public func setEndTime(_ a: TimeInterval, for b: MPMediaItem) { _idle() }
}
extension MPMusicPlayerStoreQueueDescriptor {
}
extension MPMusicPlayerPlayParametersQueueDescriptor {
  public func setStartTime(_ a: TimeInterval, forItemWith: MPMusicPlayerPlayParameters) { _idle() }
  public func setEndTime(_ a: TimeInterval, forItemWith: MPMusicPlayerPlayParameters) { _idle() }
}
extension MPMusicPlayerPlayParameters {
}
extension MPMediaItem {
  public static func persistentIDProperty(forGroupingType: MPMediaGrouping) -> String { _idle(); return "" }
  public static func titleProperty(forGroupingType: MPMediaGrouping) -> String { _idle(); return "" }
}
extension MPMediaType {
}
extension MPMediaItemArtwork {
}
open class MPMediaItemAnimatedArtwork: NSObject, @unchecked Sendable {
  public convenience init(artworkID: String, previewImageRequestHandler: @escaping (CGSize) async -> UIImage?, videoAssetFileURLRequestHandler: @escaping (CGSize) async -> URL?) { self.init() }
  public convenience init(artworkID: String, previewImageRequestHandler: @escaping (CGSize, (UIImage?) -> Void) -> Void, videoAssetFileURLRequestHandler: @escaping (CGSize, (URL?) -> Void) -> Void) { self.init() }
}
extension MPMediaItemCollection {
}
extension MPMediaPlaylist {
}
public struct MPMediaPlaylistAttribute: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let onTheGo = MPMediaPlaylistAttribute(rawValue: 1 << 0)
  public static let smart = MPMediaPlaylistAttribute(rawValue: 1 << 1)
  public static let genius = MPMediaPlaylistAttribute(rawValue: 1 << 2)
}
open class MPMediaPlaylistCreationMetadata: NSObject, @unchecked Sendable {
  open var authorDisplayName: String! = nil
  open var descriptionText: String = ""
  open var name: String = ""
  public convenience init(name: String) { self.init(); self.name = name }
}
extension MPMediaEntity {
  public func enumerateValues(forProperties: Set<String>, using: @escaping (String, Any, UnsafeMutablePointer<ObjCBool>) -> Void) { _idle() }
}
extension MPMediaPickerController {
}
extension MPMediaPickerControllerDelegate {
}
extension MPVolumeView {
  public func maximumVolumeSliderImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  public func minimumVolumeSliderImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  public func setMaximumVolumeSliderImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  public func setMinimumVolumeSliderImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  public func setVolumeThumbImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
  public func volumeSliderRect(forBounds: CGRect) -> CGRect { _idle(); return .zero }
  public func volumeThumbImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  public func volumeThumbRect(forBounds: CGRect, volumeSliderRect: CGRect, value: Float) -> CGRect { _idle(); return .zero }
  public func routeButtonImage(for a: UIControl.State) -> UIImage? { _idle(); return nil }
  public func routeButtonRect(forBounds: CGRect) -> CGRect { _idle(); return .zero }
  public func setRouteButtonImage(_ a: UIImage?, for b: UIControl.State) { _idle() }
}
open class MPNowPlayingSession: NSObject, @unchecked Sendable {
  open weak var delegate: (any MPNowPlayingSessionDelegate)? = nil
  open var isActive: Bool = false
  open var canBecomeActive: Bool = false
  open var automaticallyPublishesNowPlayingInfo: Bool = false
  private var _nowPlayingInfoCenter: MPNowPlayingInfoCenter?; open var nowPlayingInfoCenter: MPNowPlayingInfoCenter { get { if let it = _nowPlayingInfoCenter { return it }; let it: MPNowPlayingInfoCenter = MPNowPlayingInfoCenter(); _nowPlayingInfoCenter = it; return it } set { _nowPlayingInfoCenter = newValue } }
  private var _remoteCommandCenter: MPRemoteCommandCenter?; open var remoteCommandCenter: MPRemoteCommandCenter { get { if let it = _remoteCommandCenter { return it }; let it: MPRemoteCommandCenter = MPRemoteCommandCenter(); _remoteCommandCenter = it; return it } set { _remoteCommandCenter = newValue } }
}
public protocol MPNowPlayingSessionDelegate: NSObjectProtocol {
  func nowPlayingSessionDidChangeActive(_ a: MPNowPlayingSession)
  func nowPlayingSessionDidChangeCanBecomeActive(_ a: MPNowPlayingSession)
}
extension MPNowPlayingSessionDelegate {
  public func nowPlayingSessionDidChangeActive(_ a: MPNowPlayingSession) {  }
  public func nowPlayingSessionDidChangeCanBecomeActive(_ a: MPNowPlayingSession) {  }
}
extension MPNowPlayingInfoCenter {
  public static var supportedAnimatedArtworkKeys: [String] { [] }
}
open class MPAdTimeRange: NSObject, @unchecked Sendable {
}
open class MPNowPlayingInfoLanguageOption: NSObject, @unchecked Sendable {
  open var displayName: String? = nil
  open var identifier: String? = nil
  open var languageOptionCharacteristics: [String]? = nil
  open var languageTag: String? = nil
  open var languageOptionType: MPNowPlayingInfoLanguageOptionType = .audible
  public convenience init(type: MPNowPlayingInfoLanguageOptionType, languageTag: String, characteristics: [String]? = nil, displayName: String, identifier: String) { self.init(); self.languageTag = languageTag; self.displayName = displayName; self.identifier = identifier }
  open func isAutomaticAudibleLanguageOption() -> Bool { _idle(); return false }
  open func isAutomaticLegibleLanguageOption() -> Bool { _idle(); return false }
}
public enum MPNowPlayingInfoLanguageOptionType: UInt, Sendable {
  case audible
  case legible
}
open class MPNowPlayingInfoLanguageOptionGroup: NSObject, @unchecked Sendable {
  open var allowEmptySelection: Bool = false
  open var defaultLanguageOption: MPNowPlayingInfoLanguageOption? = nil
  open var languageOptions: [MPNowPlayingInfoLanguageOption] = []
  public convenience init(languageOptions: [MPNowPlayingInfoLanguageOption], defaultLanguageOption: MPNowPlayingInfoLanguageOption? = nil, allowEmptySelection: Bool) { self.init(); self.languageOptions = languageOptions; self.defaultLanguageOption = defaultLanguageOption; self.allowEmptySelection = allowEmptySelection }
}
extension MPRemoteCommandCenter {
}
extension MPRemoteCommand {
  public func removeTarget(_ a: Any?) { _idle() }
}
open class MPChangeLanguageOptionCommandEvent: NSObject, @unchecked Sendable {
  private var _languageOption: MPNowPlayingInfoLanguageOption?; open var languageOption: MPNowPlayingInfoLanguageOption { get { if let it = _languageOption { return it }; let it: MPNowPlayingInfoLanguageOption = MPNowPlayingInfoLanguageOption(); _languageOption = it; return it } set { _languageOption = newValue } }
  open var setting: MPChangeLanguageOptionSetting = .none
}
public enum MPChangeLanguageOptionSetting: Int, Sendable {
  case none
  case nowPlayingItemOnly
  case permanent
}
open class MPContentItem: NSObject, @unchecked Sendable {
  open var artwork: MPMediaItemArtwork? = nil
  open var isContainer: Bool = false
  open var isExplicitContent: Bool = false
  open var identifier: String = ""
  open var isPlayable: Bool = false
  open var isStreamingContent: Bool = false
  open var playbackProgress: Float = 0
  open var subtitle: String? = nil
  open var title: String? = nil
  public convenience init(identifier: String) { self.init(); self.identifier = identifier }
}
extension MPError {
  public static var cloudServiceCapabilityMissing: MPError.Code { .cloudServiceCapabilityMissing }
  public static var networkConnectionFailed: MPError.Code { .networkConnectionFailed }
  public static var requestTimedOut: MPError.Code { .requestTimedOut }
}
open class MPMovieAccessLog: NSObject, @unchecked Sendable {
  open var extendedLogData: Data! = nil
  open var extendedLogDataStringEncoding: UInt = 0
  open var events: [Any]! = nil
}
open class MPMovieAccessLogEvent: NSObject, @unchecked Sendable {
  open var numberOfSegmentsDownloaded: Int = 0
  open var playbackStartDate: Date! = nil
  open var uri: String! = nil
  open var serverAddress: String! = nil
  open var numberOfServerAddressChanges: Int = 0
  open var playbackSessionID: String! = nil
  open var playbackStartOffset: TimeInterval = 0
  open var segmentsDownloadedDuration: TimeInterval = 0
  open var durationWatched: TimeInterval = 0
  open var numberOfStalls: Int = 0
  open var numberOfBytesTransferred: Int64 = 0
  open var observedBitrate: Double = 0
  open var indicatedBitrate: Double = 0
  open var numberOfDroppedVideoFrames: Int = 0
}
open class MPMovieErrorLog: NSObject, @unchecked Sendable {
  open var extendedLogData: Data! = nil
  open var extendedLogDataStringEncoding: UInt = 0
  open var events: [Any]! = nil
}
open class MPMovieErrorLogEvent: NSObject, @unchecked Sendable {
  open var date: Date! = nil
  open var uri: String! = nil
  open var serverAddress: String! = nil
  open var playbackSessionID: String! = nil
  open var errorStatusCode: Int = 0
  open var errorComment: String! = nil
}
public struct MPMovieLoadState: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let playable = MPMovieLoadState(rawValue: 1 << 0)
  public static let playthroughOK = MPMovieLoadState(rawValue: 1 << 1)
  public static let stalled = MPMovieLoadState(rawValue: 1 << 2)
}
public struct MPMovieMediaTypeMask: OptionSet, @unchecked Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let video = MPMovieMediaTypeMask(rawValue: 1 << 0)
  public static let audio = MPMovieMediaTypeMask(rawValue: 1 << 1)
}
open class MPMoviePlayerController: NSObject, @unchecked Sendable {
  open var contentURL: URL! = nil
  open var movieSourceType: MPMovieSourceType = .unknown
  open var movieMediaTypes: MPMovieMediaTypeMask = []
  open var allowsAirPlay: Bool = false
  open var isAirPlayVideoActive: Bool = false
  open var naturalSize: CGSize = .zero
  open var isFullscreen: Bool = false
  open var scalingMode: MPMovieScalingMode = .none
  open var controlStyle: MPMovieControlStyle = .none
  open var useApplicationAudioSession: Bool = false
  open var duration: TimeInterval = 0
  open var playableDuration: TimeInterval = 0
  open var view: UIView! = nil
  open var backgroundView: UIView! = nil
  open var loadState: MPMovieLoadState = []
  open var playbackState: MPMoviePlaybackState = .stopped
  open var initialPlaybackTime: TimeInterval = 0
  open var endPlaybackTime: TimeInterval = 0
  open var shouldAutoplay: Bool = false
  open var readyForDisplay: Bool = false
  open var repeatMode: MPMovieRepeatMode = .none
  open var timedMetadata: [Any]! = nil
  open var accessLog: MPMovieAccessLog! = nil
  open var errorLog: MPMovieErrorLog! = nil
  public convenience init!(contentURL: URL!) { self.init(); self.contentURL = contentURL }
  open func setFullscreen(_ a: Bool, animated: Bool) { _idle() }
  open func thumbnailImage(atTime: TimeInterval, timeOption: MPMovieTimeOption) -> UIImage! { _idle(); return nil }
  open func requestThumbnailImages(atTimes: [Any]!, timeOption: MPMovieTimeOption) { _idle() }
  open func cancelAllThumbnailImageRequests() { _idle() }
}
public enum MPMovieControlStyle: Int, Sendable {
  case none
  case embedded
  case fullscreen
  public static var `default`: MPMovieControlStyle { .none }
}
public enum MPMovieFinishReason: Int, Sendable {
  case playbackEnded
  case playbackError
  case userExited
}
public enum MPMoviePlaybackState: Int, Sendable {
  case stopped
  case playing
  case paused
  case interrupted
  case seekingForward
  case seekingBackward
}
public enum MPMovieRepeatMode: Int, Sendable {
  case none
  case one
}
public enum MPMovieScalingMode: Int, Sendable {
  case none
  case aspectFit
  case aspectFill
  case fill
}
public enum MPMovieTimeOption: Int, Sendable {
  case nearestKeyFrame
  case exact
}
public enum MPMovieSourceType: Int, Sendable {
  case unknown
  case file
  case streaming
}
open class MPMoviePlayerViewController: UIViewController {
  open var moviePlayer: MPMoviePlayerController! = nil
  public convenience init!(contentURL: URL!) { self.init() }
}
open class MPTimedMetadata: NSObject, @unchecked Sendable {
  open var allMetadata: [AnyHashable : Any]! = nil
  open var key: String! = nil
  open var keyspace: String! = nil
  open var timestamp: TimeInterval = 0
  open var value: Any! = nil
}
open class MPPlayableContentManager: NSObject, @unchecked Sendable {
  open weak var delegate: (any MPPlayableContentDelegate)? = nil
  private var _context: MPPlayableContentManagerContext?; open var context: MPPlayableContentManagerContext { get { if let it = _context { return it }; let it: MPPlayableContentManagerContext = MPPlayableContentManagerContext(); _context = it; return it } set { _context = newValue } }
  open var nowPlayingIdentifiers: [String] = []
  public static func shared() -> Self { _missing("shared") }
  open func beginUpdates() { _idle() }
  open func endUpdates() { _idle() }
  open func reloadData() { _idle() }
}
public protocol MPPlayableContentDataSource {
  func contentItem(at: IndexPath) -> MPContentItem?
  func contentItem(forIdentifier: String, completionHandler: @escaping (MPContentItem?, (any Error)?) -> Void)
  func beginLoadingChildItems(at: IndexPath, completionHandler: @escaping ((any Error)?) -> Void)
  func childItemsDisplayPlaybackProgress(at: IndexPath) -> Bool
  func numberOfChildItems(at: IndexPath) -> Int
}
extension MPPlayableContentDataSource {
  public func contentItem(at: IndexPath) -> MPContentItem? { nil }
  public func contentItem(forIdentifier: String, completionHandler: @escaping (MPContentItem?, (any Error)?) -> Void) { completionHandler(nil, _unavailable()) }
  public func beginLoadingChildItems(at: IndexPath, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func childItemsDisplayPlaybackProgress(at: IndexPath) -> Bool { false }
  public func numberOfChildItems(at: IndexPath) -> Int { 0 }
}
public protocol MPPlayableContentDelegate: NSObjectProtocol {
  func playableContentManager(_ a: MPPlayableContentManager, initiatePlaybackOfContentItemAt: IndexPath, completionHandler: @escaping ((any Error)?) -> Void)
  func playableContentManager(_ a: MPPlayableContentManager, initializePlaybackQueueWithContentItems: [Any]?, completionHandler: @escaping ((any Error)?) -> Void)
  func playableContentManager(_ a: MPPlayableContentManager, initializePlaybackQueueWithCompletionHandler: @escaping ((any Error)?) -> Void)
  func playableContentManager(_ a: MPPlayableContentManager, didUpdate: MPPlayableContentManagerContext)
}
extension MPPlayableContentDelegate {
  public func playableContentManager(_ a: MPPlayableContentManager, initiatePlaybackOfContentItemAt: IndexPath, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func playableContentManager(_ a: MPPlayableContentManager, initializePlaybackQueueWithContentItems: [Any]?, completionHandler: @escaping ((any Error)?) -> Void) { completionHandler(_unavailable()) }
  public func playableContentManager(_ a: MPPlayableContentManager, initializePlaybackQueueWithCompletionHandler: @escaping ((any Error)?) -> Void) { initializePlaybackQueueWithCompletionHandler(_unavailable()) }
  public func playableContentManager(_ a: MPPlayableContentManager, didUpdate: MPPlayableContentManagerContext) {  }
}
open class MPPlayableContentManagerContext: NSObject, @unchecked Sendable {
  open var contentLimitsEnforced: Bool = false
  open var endpointAvailable: Bool = false
  open var enforcedContentItemsCount: Int = 0
  open var enforcedContentTreeDepth: Int = 0
  open var contentLimitsEnabled: Bool = false
}
open class MPAppEntityIdentifier: NSObject, @unchecked Sendable {
}
public let MPMediaItemPropertyBeatsPerMinute: String = "MPMediaItemPropertyBeatsPerMinute"
public let MPMediaItemPropertyComments: String = "MPMediaItemPropertyComments"
public let MPMediaItemPropertyIsPreorder: String = "MPMediaItemPropertyIsPreorder"
public let MPMediaItemPropertyAlbumArtistPersistentID: String = "MPMediaItemPropertyAlbumArtistPersistentID"
public let MPMediaItemPropertyComposerPersistentID: String = "MPMediaItemPropertyComposerPersistentID"
public let MPMediaItemPropertyGenrePersistentID: String = "MPMediaItemPropertyGenrePersistentID"
public let MPMediaItemPropertyHasProtectedAsset: String = "MPMediaItemPropertyHasProtectedAsset"
public let MPMediaItemPropertyPodcastPersistentID: String = "MPMediaItemPropertyPodcastPersistentID"
public let MPMediaItemPropertyPodcastTitle: String = "MPMediaItemPropertyPodcastTitle"
public let MPMediaItemPropertyUserGrouping: String = "MPMediaItemPropertyUserGrouping"
public let MPMediaPlaylistPropertyAuthorDisplayName: String = "MPMediaPlaylistPropertyAuthorDisplayName"
public let MPMediaPlaylistPropertyDescriptionText: String = "MPMediaPlaylistPropertyDescriptionText"
public let MPMediaPlaylistPropertyPlaylistAttributes: String = "MPMediaPlaylistPropertyPlaylistAttributes"
public let MPMediaPlaylistPropertyCloudGlobalID: String = "MPMediaPlaylistPropertyCloudGlobalID"
public let MPMediaPlaylistPropertySeedItems: String = "MPMediaPlaylistPropertySeedItems"
public let MPMediaEntityPropertyPersistentID: String = "MPMediaEntityPropertyPersistentID"
public let MPNowPlayingInfoCollectionIdentifier: String = "MPNowPlayingInfoCollectionIdentifier"
public let MPNowPlayingInfoPropertyAdTimeRanges: String = "MPNowPlayingInfoPropertyAdTimeRanges"
public let MPNowPlayingInfoPropertyAvailableLanguageOptions: String = "MPNowPlayingInfoPropertyAvailableLanguageOptions"
public let MPNowPlayingInfoPropertyCreditsStartTime: String = "MPNowPlayingInfoPropertyCreditsStartTime"
public let MPNowPlayingInfoPropertyCurrentLanguageOptions: String = "MPNowPlayingInfoPropertyCurrentLanguageOptions"
public let MPNowPlayingInfoPropertyCurrentPlaybackDate: String = "MPNowPlayingInfoPropertyCurrentPlaybackDate"
public let MPNowPlayingInfoPropertyExcludeFromSuggestions: String = "MPNowPlayingInfoPropertyExcludeFromSuggestions"
public let MPNowPlayingInfoPropertyExternalUserProfileIdentifier: String = "MPNowPlayingInfoPropertyExternalUserProfileIdentifier"
public let MPNowPlayingInfoPropertyInternationalStandardRecordingCode: String = "MPNowPlayingInfoPropertyInternationalStandardRecordingCode"
public let MPNowPlayingInfoProperty1x1AnimatedArtwork: String = "MPNowPlayingInfoProperty1x1AnimatedArtwork"
public let MPNowPlayingInfoProperty3x4AnimatedArtwork: String = "MPNowPlayingInfoProperty3x4AnimatedArtwork"
public let MPLanguageOptionCharacteristicContainsOnlyForcedSubtitles: String = "MPLanguageOptionCharacteristicContainsOnlyForcedSubtitles"
public let MPLanguageOptionCharacteristicDescribesMusicAndSound: String = "MPLanguageOptionCharacteristicDescribesMusicAndSound"
public let MPLanguageOptionCharacteristicDescribesVideo: String = "MPLanguageOptionCharacteristicDescribesVideo"
public let MPLanguageOptionCharacteristicDubbedTranslation: String = "MPLanguageOptionCharacteristicDubbedTranslation"
public let MPLanguageOptionCharacteristicEasyToRead: String = "MPLanguageOptionCharacteristicEasyToRead"
public let MPLanguageOptionCharacteristicIsAuxiliaryContent: String = "MPLanguageOptionCharacteristicIsAuxiliaryContent"
public let MPLanguageOptionCharacteristicIsMainProgramContent: String = "MPLanguageOptionCharacteristicIsMainProgramContent"
public let MPLanguageOptionCharacteristicLanguageTranslation: String = "MPLanguageOptionCharacteristicLanguageTranslation"
public let MPLanguageOptionCharacteristicTranscribesSpokenDialog: String = "MPLanguageOptionCharacteristicTranscribesSpokenDialog"
public let MPLanguageOptionCharacteristicVoiceOverTranslation: String = "MPLanguageOptionCharacteristicVoiceOverTranslation"
public let MPMoviePlayerThumbnailImageKey: String = "MPMoviePlayerThumbnailImageKey"
public let MPMoviePlayerThumbnailTimeKey: String = "MPMoviePlayerThumbnailTimeKey"
public let MPMoviePlayerThumbnailErrorKey: String = "MPMoviePlayerThumbnailErrorKey"
public let MPMoviePlayerFullscreenAnimationDurationUserInfoKey: String = "MPMoviePlayerFullscreenAnimationDurationUserInfoKey"
public let MPMoviePlayerFullscreenAnimationCurveUserInfoKey: String = "MPMoviePlayerFullscreenAnimationCurveUserInfoKey"
public let MPMoviePlayerPlaybackDidFinishReasonUserInfoKey: String = "MPMoviePlayerPlaybackDidFinishReasonUserInfoKey"
public let MPMoviePlayerTimedMetadataKeyName: String = "MPMoviePlayerTimedMetadataKeyName"
public let MPMoviePlayerTimedMetadataKeyInfo: String = "MPMoviePlayerTimedMetadataKeyInfo"
public let MPMoviePlayerTimedMetadataKeyMIMEType: String = "MPMoviePlayerTimedMetadataKeyMIMEType"
public let MPMoviePlayerTimedMetadataKeyDataType: String = "MPMoviePlayerTimedMetadataKeyDataType"
public let MPMoviePlayerTimedMetadataKeyLanguageCode: String = "MPMoviePlayerTimedMetadataKeyLanguageCode"
public let MPMoviePlayerTimedMetadataUserInfoKey: String = "MPMoviePlayerTimedMetadataUserInfoKey"
public func MPVolumeSettingsAlertShow() { _idle() }
public func MPVolumeSettingsAlertHide() { _idle() }
public func MPVolumeSettingsAlertIsVisible() -> Bool { _idle(); return false }
public let MPNowPlayingInfoPropertyAppEntityIdentifiers: String = "MPNowPlayingInfoPropertyAppEntityIdentifiers"
