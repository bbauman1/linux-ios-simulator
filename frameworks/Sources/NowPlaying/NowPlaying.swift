// The names of Apple's NowPlaying, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import CoreGraphics
import AppIntents

func _missing<T>(_ what: String = #function) -> T { fatalError("NowPlaying: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public protocol MediaSessionRepresentable {
  var commands: [MediaCommand] { get }
  var content: (any MediaContentRepresentable)? { get }
  var id: String { get }
  var playbackSnapshot: MediaPlaybackSnapshot? { get }
}
extension MediaSessionRepresentable {
  public var commands: [MediaCommand] { [] }
  public var content: (any MediaContentRepresentable)? { nil }
  public var id: String { "" }
  public var playbackSnapshot: MediaPlaybackSnapshot? { nil }
}
open class MediaSession: NSObject, @unchecked Sendable {
  open var canBecomeApplicationPrimary: Bool = false
  open var id: String = ""
  open var isApplicationPrimary: Bool = false
  open var isSystemPrimary: Bool = false
  open func requestToBecomeApplicationPrimary() async throws { throw _unavailable() }
  open func requestToBecomeSystemPrimary() async throws { throw _unavailable() }
}
public enum MediaSessionError: Swift.Error, Sendable {
  case internalFailure
  case invalidState
  case sessionInvalidated
}
public protocol RemoteMediaSessionRepresentable {
  associatedtype Attributes
  var commands: [MediaCommand] { get }
  var content: (any MediaContentRepresentable)? { get }
  var devices: [MediaDevice] { get }
  var id: String { get }
  var playbackSnapshot: MediaPlaybackSnapshot? { get }
  var pushToken: Data? { get }
  var pushTokenUpdates: AsyncStream<Data> { get }
  func update(_ a: Self.Attributes)
}
extension RemoteMediaSessionRepresentable {
  public var commands: [MediaCommand] { [] }
  public var content: (any MediaContentRepresentable)? { nil }
  public var devices: [MediaDevice] { [] }
  public var id: String { "" }
  public var playbackSnapshot: MediaPlaybackSnapshot? { nil }
  public var pushToken: Data? { nil }
  public func update(_ a: Self.Attributes) {  }
}
open class RemoteMediaSession: NSObject, @unchecked Sendable {
  open var id: String = ""
  open var isSystemPrimary: Bool = false
  public static var pushToStartToken: Data? { nil }
  public static var pushToStartTokenUpdates: AsyncStream<Data> { _missing() }
  open func end() async throws { throw _unavailable() }
  open func requestToBecomeSystemPrimary() async throws { throw _unavailable() }
}
public protocol RemoteMediaSessionExtension {
  associatedtype Attributes
  associatedtype Session
  func session(_ a: Self.Attributes) async throws -> Self.Session
}
extension RemoteMediaSessionExtension {
  public func session(_ a: Self.Attributes) async throws -> Self.Session { throw _unavailable() }
}
open class RemoteMediaSessionExtensionConfiguration: NSObject, @unchecked Sendable {
}
public protocol RemoteMediaSessionAttributes {
  var id: String { get }
}
extension RemoteMediaSessionAttributes {
  public var id: String { "" }
}
public enum RemoteMediaSessionError: Swift.Error, Sendable {
  case internalFailure
  case invalidAttributes
}
public struct MediaDevice: @unchecked Sendable {
  public var capabilities: [MediaDevice.Capability] = []
  public var id: String = ""
  public var name: String = ""
  public var type: MediaDevice.DeviceType = .car
  public init(id: String, name: String, type: MediaDevice.DeviceType, capabilities: [MediaDevice.Capability]) { self.id = id; self.name = name; self.type = type; self.capabilities = capabilities }
  init() {}
}
extension MediaDevice { public struct Capability: @unchecked Sendable {
  init() {}
  @discardableResult public static func absoluteVolume(_ a: Float, onChange: @escaping (Float) async throws -> Void) -> MediaDevice.Capability { MediaDevice.Capability() }
  @discardableResult public static func relativeVolume(onIncrement: @escaping () async throws -> Void, onDecrement: @escaping () async throws -> Void) -> MediaDevice.Capability { MediaDevice.Capability() }
} }
extension MediaDevice { public enum DeviceType: Sendable {
  case car
  case desktop
  case gamingConsole
  case laptop
  case mediaStick
  case phone
  case setTopBox
  case speaker
  case speakerGroup
  case tablet
  case tv
  case tvAndSpeaker
  case wearable
  case web
} }
public struct MediaPlaybackSnapshot: @unchecked Sendable {
  public init(state: MediaPlaybackSnapshot.PlaybackState, defaultPlaybackRate: Float, elapsedTime: TimeInterval? = nil, timestamp: Date? = nil) {  }
  init() {}
}
extension MediaPlaybackSnapshot { public enum PlaybackState: Sendable {
  case buffering
  case interrupted
  case paused
  case playing(rate: Float)
  case stopped
} }
public protocol MediaContentRepresentable {
  var animatedArtwork: AnimatedArtwork? { get }
  var artwork: Artwork? { get }
  var duration: MediaDuration? { get }
  var genre: String? { get }
  var id: String { get }
  var isExcludedFromSuggestions: Bool? { get }
  var isExplicit: Bool? { get }
  var type: MediaType { get }
}
extension MediaContentRepresentable {
  public var animatedArtwork: AnimatedArtwork? { nil }
  public var artwork: Artwork? { nil }
  public var duration: MediaDuration? { nil }
  public var genre: String? { nil }
  public var id: String { "" }
  public var isExcludedFromSuggestions: Bool? { nil }
  public var isExplicit: Bool? { nil }
  public var type: MediaType { .audio }
}
public struct MusicContent: @unchecked Sendable {
  public var albumName: String = ""
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artistName: String = ""
  public var artwork: Artwork? = nil
  public var composer: String? = nil
  public var duration: MediaDuration? = nil
  public var isrc: String? = nil
  public var songTitle: String = ""
  public var type: MediaType = .audio
  public init(id: String, songTitle: String, artistName: String, albumName: String, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.songTitle = songTitle; self.artistName = artistName; self.albumName = albumName; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, songTitle: String, artistName: String, albumName: String, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.songTitle = songTitle; self.artistName = artistName; self.albumName = albumName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct PodcastContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var duration: MediaDuration? = nil
  public var episodeTitle: String = ""
  public var releaseDate: Date? = nil
  public var showName: String = ""
  public var type: MediaType = .audio
  public init(id: String, episodeTitle: String, showName: String, releaseDate: Date? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.episodeTitle = episodeTitle; self.showName = showName; self.releaseDate = releaseDate; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, episodeTitle: String, showName: String, releaseDate: Date? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.episodeTitle = episodeTitle; self.showName = showName; self.releaseDate = releaseDate; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct MovieContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var duration: MediaDuration? = nil
  public var title: String = ""
  public var type: MediaType = .audio
  public init(id: String, title: String, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.title = title; self.duration = duration; self.artwork = artwork }
  public init(id: String, title: String, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.title = title; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct TVShowContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var duration: MediaDuration? = nil
  public var episodeTitle: String = ""
  public var showName: String = ""
  public var type: MediaType = .audio
  public init(id: String, episodeTitle: String, showName: String, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.episodeTitle = episodeTitle; self.showName = showName; self.duration = duration; self.artwork = artwork }
  public init(id: String, episodeTitle: String, showName: String, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.episodeTitle = episodeTitle; self.showName = showName; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct BookContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var authorName: String = ""
  public var chapter: (current: Int, total: Int)? = nil
  public var duration: MediaDuration? = nil
  public var narratorName: String? = nil
  public var title: String = ""
  public var type: MediaType = .audio
  public init(id: String, title: String, authorName: String, narratorName: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.title = title; self.authorName = authorName; self.narratorName = narratorName; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, title: String, authorName: String, narratorName: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.title = title; self.authorName = authorName; self.narratorName = narratorName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct RadioContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var duration: MediaDuration? = nil
  public var programName: String? = nil
  public var stationName: String = ""
  public var type: MediaType = .audio
  public init(id: String, stationName: String, programName: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.stationName = stationName; self.programName = programName; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, stationName: String, programName: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.stationName = stationName; self.programName = programName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct HomeMediaContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var contentDescription: String? = nil
  public var duration: MediaDuration? = nil
  public var sourceName: String = ""
  public var type: MediaType = .audio
  public init(id: String, sourceName: String, contentDescription: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.sourceName = sourceName; self.contentDescription = contentDescription; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, sourceName: String, contentDescription: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.sourceName = sourceName; self.contentDescription = contentDescription; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public struct GenericContent: @unchecked Sendable {
  public var animatedArtwork: AnimatedArtwork? = nil
  public var artwork: Artwork? = nil
  public var duration: MediaDuration? = nil
  public var subtitle: String? = nil
  public var title: String = ""
  public var type: MediaType = .audio
  public init(id: String, title: String, subtitle: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) { self.title = title; self.subtitle = subtitle; self.type = type; self.duration = duration; self.artwork = artwork }
  public init(id: String, title: String, subtitle: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork? = nil) { self.title = title; self.subtitle = subtitle; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork }
  init() {}
}
public enum MediaType: Sendable {
  case audio
  case video
}
public enum MediaDuration: Sendable {
  case continuous
  case finite(TimeInterval)
  case live
}
public struct Artwork: @unchecked Sendable {
  public var id: String = ""
  public init(id: String, artworkProvider: @escaping (CGSize) async throws -> ArtworkRepresentation) { self.id = id }
  init() {}
}
public struct ArtworkRepresentation: @unchecked Sendable {
  public init(cgImage: CGImage) throws {  }
  public init(data: Data) throws {  }
  init() {}
}
extension ArtworkRepresentation { public enum ArtworkRepresentationError: Swift.Error, Sendable {
  case noRepresentationAvailable
} }
public struct AnimatedArtwork: @unchecked Sendable {
  public var id: String = ""
  public var supportedAspectRatios: [AnimatedArtwork.AspectRatio] = []
  public static var compatibleAspectRatios: [AnimatedArtwork.AspectRatio] { [] }
  public init(id: String, supportedAspectRatios: [AnimatedArtwork.AspectRatio], preview: @escaping (CGSize, AnimatedArtwork.AspectRatio) async throws -> ArtworkRepresentation, video: @escaping (CGSize, AnimatedArtwork.AspectRatio) async throws -> URL) { self.id = id; self.supportedAspectRatios = supportedAspectRatios }
  init() {}
}
extension AnimatedArtwork { public enum AspectRatio: Sendable {
  case square
  case tall
} }
public struct MediaCommand: @unchecked Sendable {
  init() {}
  public func enabled(_ a: Bool) -> MediaCommand { MediaCommand() }
  @discardableResult public static func seekBackward(beginAction: @escaping () async throws -> Void, endAction: @escaping () async throws -> Void) -> MediaCommand { MediaCommand() }
  @discardableResult public static func seekForward(beginAction: @escaping () async throws -> Void, endAction: @escaping () async throws -> Void) -> MediaCommand { MediaCommand() }
}
extension MediaCommand { public enum FeedbackStatus: Sendable {
  case negative
  case neutral
  case positive
} }
extension MediaCommand { public enum RepeatMode: Sendable {
  case all
  case off
  case one
} }
extension MediaCommand { public enum ShuffleMode: Sendable {
  case collections
  case items
  case off
} }
