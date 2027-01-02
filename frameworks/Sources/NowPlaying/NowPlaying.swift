// Apple's NowPlaying of iOS 27, after its public documentation: an app describes what it plays in an observable model, and the
// lock screen follows. Here it goes where MediaPlayer's MPNowPlayingInfoCenter and MPRemoteCommandCenter go too, so `tapsim now_playing`
// shows it and presses its buttons. Sessions for what plays on other devices need Apple's servers, and report that they can't start.
@_exported import Foundation
@_exported import CoreGraphics
import AppIntents
import ExtensionFoundation
import MediaPlayer
import Observation
import UIKit

func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@MainActor public protocol MediaSessionRepresentable: Identifiable {
  var id: String { get }
  var content: (any MediaContentRepresentable)? { get }
  var playbackSnapshot: MediaPlaybackSnapshot? { get }
  var commands: [MediaCommand] { get }
}
@MainActor @Observable public class MediaSession<Representable: MediaSessionRepresentable>: Identifiable {
  public let id: String
  @ObservationIgnored private let model: Representable
  @ObservationIgnored private let token: Published
  public init(_ representable: Representable) {
    model = representable; id = representable.id
    token = Published(read: { (representable.content, representable.playbackSnapshot, representable.commands) })
    token.follow()
  }
  // The session goes from the lock screen when the app lets go of it.
  deinit { let token = token; Task { @MainActor in token.end() } }
  public var canBecomeApplicationPrimary: Bool { true }
  public var isApplicationPrimary: Bool { Screen.shared.appPrimary === token }
  public var isSystemPrimary: Bool { Screen.shared.systemPrimary === token }
  public func requestToBecomeApplicationPrimary() async throws { Screen.shared.appPrimary = token; Screen.shared.show() }
  public func requestToBecomeSystemPrimary() async throws { Screen.shared.appPrimary = token; Screen.shared.systemPrimary = token; Screen.shared.show() }
}
public enum MediaSessionError: Swift.Error, Sendable {
  case internalFailure
  case invalidState
  case sessionInvalidated
}

/// One session as the lock screen knows it
@MainActor final class Published {
  typealias State = (content: (any MediaContentRepresentable)?, snapshot: MediaPlaybackSnapshot?, commands: [MediaCommand])
  private let read: @MainActor () -> State
  private(set) var state: State = (nil, nil, [])
  private(set) var picture: (key: String, image: UIImage?)?
  private var hasEnded = false
  init(read: @escaping @MainActor () -> State) { self.read = read }
  /// Reads the model now, and again after each change.
  func follow() {
    guard !hasEnded else { return }
    state = withObservationTracking { read() } onChange: { [weak self] in Task { @MainActor in self?.follow() } }
    // Apple asks for the picture of a content once.
    if let content = state.content, let artwork = content.artwork {
      let key = content.id + "\n" + artwork.id
      if picture?.key != key {
        picture = (key, nil)
        Task { [weak self] in
          guard let made = try? await artwork.provider(CGSize(width: 600, height: 600)), let self, self.picture?.key == key else { return }
          self.picture = (key, made.image); Screen.shared.show()
        }
      }
    } else { picture = nil }
    Screen.shared.changed(self)
  }
  func end() { hasEnded = true; Screen.shared.remove(self) }
}

/// The lock screen shows one session: the one that asked to be the app's first, or else the newest.
@MainActor @Observable final class Screen {
  static let shared = Screen()
  weak var appPrimary: Published?
  weak var systemPrimary: Published?
  @ObservationIgnored private var all: [Published] = []
  @ObservationIgnored private var isShowing = false
  @ObservationIgnored private var targets: [(MPRemoteCommand, Any)] = []
  func changed(_ one: Published) { if !all.contains(where: { $0 === one }) { all.append(one) }; show() }
  func remove(_ one: Published) {
    all.removeAll { $0 === one }
    if appPrimary === one { appPrimary = nil }
    if systemPrimary === one { systemPrimary = nil }
    show()
  }
  func show() {
    let center = MPNowPlayingInfoCenter.default()
    for (command, token) in targets { command.removeTarget(token) }
    targets = []
    guard let one = appPrimary ?? all.last else {
      if isShowing { center.nowPlayingInfo = nil; center.playbackState = .stopped; isShowing = false }
      return
    }
    isShowing = true
    var info: [String: Any] = [:]
    if let content = one.state.content {
      let lines = (content as? any _Lines)?.lines ?? [content.id]
      for (key, line) in zip([MPMediaItemPropertyTitle, MPMediaItemPropertyArtist, MPMediaItemPropertyAlbumTitle], lines) { info[key] = line }
      switch content.duration {
      case .finite(let seconds)?: info[MPMediaItemPropertyPlaybackDuration] = seconds
      case .live?: info[MPNowPlayingInfoPropertyIsLiveStream] = true
      default: break
      }
      info[MPMediaItemPropertyGenre] = content.genre
      info[MPNowPlayingInfoPropertyMediaType] = (content.type == .video ? MPNowPlayingInfoMediaType.video : .audio).rawValue
      if let image = one.picture?.image { info[MPMediaItemPropertyArtwork] = MPMediaItemArtwork(image: image) }
    }
    var state = MPNowPlayingPlaybackState.stopped
    if let now = one.state.snapshot {
      var rate: Float = 0
      switch now.state {
      case .playing(let speed): rate = speed; state = .playing
      case .paused, .buffering: state = .paused
      case .interrupted: state = .interrupted
      case .stopped: state = .stopped
      }
      info[MPNowPlayingInfoPropertyPlaybackRate] = Double(rate)
      info[MPNowPlayingInfoPropertyDefaultPlaybackRate] = Double(now.defaultPlaybackRate)
      if let elapsed = now.elapsedTime { info[MPNowPlayingInfoPropertyElapsedPlaybackTime] = elapsed + (now.timestamp.map { max(0, Date().timeIntervalSince($0)) } ?? 0) * Double(rate) }
    }
    center.nowPlayingInfo = info
    center.playbackState = state
    for command in one.state.commands {
      for (button, run) in command.buttons(MPRemoteCommandCenter.shared()) {
        button.isEnabled = command.isEnabled
        targets.append((button, button.addTarget { event in
          // The app's work may take longer than the button waits.
          MainActor.assumeIsolated { let run = run(event); Task { @MainActor in try? await run() } }
          return .success
        }))
      }
    }
  }
}

public protocol RemoteMediaSessionAttributes: Codable {
  var id: String { get }
}
@MainActor public protocol RemoteMediaSessionRepresentable: Identifiable {
  associatedtype Attributes: RemoteMediaSessionAttributes
  var id: String { get }
  var content: (any MediaContentRepresentable)? { get }
  var playbackSnapshot: MediaPlaybackSnapshot? { get }
  var commands: [MediaCommand] { get }
  var devices: [MediaDevice] { get }
  var pushToken: Data? { get }
  var pushTokenUpdates: AsyncStream<Data> { get }
  func update(_ attributes: Attributes)
}
extension RemoteMediaSessionRepresentable {
  public var pushToken: Data? { nil }
  public var pushTokenUpdates: AsyncStream<Data> { AsyncStream { $0.finish() } }
}
@MainActor @Observable public class RemoteMediaSession<Attributes: RemoteMediaSessionAttributes>: Identifiable {
  public final let id: String
  init(id: String) { self.id = id }
  public var isSystemPrimary: Bool { false }
  public static var pushToStartToken: Data? { nil }
  public static var pushToStartTokenUpdates: AsyncStream<Data> { AsyncStream { $0.finish() } }
  public static func sessions() async throws -> [RemoteMediaSession<Attributes>] { [] }
  public static func start(attributes: Attributes) async throws -> RemoteMediaSession<Attributes> { throw _unavailable() }
  public func update(_ attributes: Attributes) async throws { throw _unavailable() }
  public func end() async throws { throw _unavailable() }
  public func requestToBecomeSystemPrimary() async throws { throw _unavailable() }
}
@MainActor public protocol RemoteMediaSessionExtension<Attributes>: AppExtension {
  associatedtype Attributes where Attributes == Session.Attributes
  associatedtype Session: RemoteMediaSessionRepresentable
  func session(_ attributes: Attributes) async throws -> Session
}
@MainActor public final class RemoteMediaSessionExtensionConfiguration<Extension: RemoteMediaSessionExtension> {
  public init(extension: Extension) {}
}
public enum RemoteMediaSessionError: Swift.Error, Sendable {
  case internalFailure
  case invalidAttributes
}
public struct MediaDevice: Identifiable, Equatable, Sendable {
  public let id: String, name: String, type: DeviceType, capabilities: [Capability]
  public init(id: String, name: String, type: DeviceType, capabilities: [Capability]) { self.id = id; self.name = name; self.type = type; self.capabilities = capabilities }
  public static func == (a: MediaDevice, b: MediaDevice) -> Bool { a.id == b.id && a.name == b.name && a.type == b.type && a.capabilities.count == b.capabilities.count }
  public struct Capability: Sendable {
    public static func absoluteVolume(_ volume: Float, onChange: @escaping (Float) async throws -> Void) -> Capability { Capability() }
    public static func relativeVolume(onIncrement: @escaping () async throws -> Void, onDecrement: @escaping () async throws -> Void) -> Capability { Capability() }
  }
  public enum DeviceType: Sendable, Codable { case car, desktop, gamingConsole, laptop, mediaStick, phone, setTopBox, speaker, speakerGroup, tablet, tv, tvAndSpeaker, wearable, web }
}
public struct MediaPlaybackSnapshot: Equatable, Sendable {
  let state: PlaybackState, defaultPlaybackRate: Float, elapsedTime: TimeInterval?, timestamp: Date?
  public init(state: PlaybackState, defaultPlaybackRate: Float = 1, elapsedTime: TimeInterval? = nil, timestamp: Date? = nil) {
    self.state = state; self.defaultPlaybackRate = defaultPlaybackRate; self.elapsedTime = elapsedTime; self.timestamp = timestamp
  }
  public enum PlaybackState: Equatable, Sendable { case buffering, interrupted, paused, playing(rate: Float = 1), stopped }
}

public protocol MediaContentRepresentable: Identifiable {
  var id: String { get }
  var type: MediaType { get }
  var duration: MediaDuration? { get }
  var artwork: Artwork? { get }
  var animatedArtwork: AnimatedArtwork? { get }
  var genre: String? { get set }
  var isExplicit: Bool? { get set }
  var isExcludedFromSuggestions: Bool? { get set }
  var appEntityIdentifiers: [EntityIdentifier] { get set }
}
/// What the lock screen writes: the title, the line below it, and the album
protocol _Lines { var lines: [String?] { get } }
public struct MusicContent: MediaContentRepresentable, _Lines {
  public let id: String, songTitle: String, artistName: String, albumName: String, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  public var isrc: String?
  var lines: [String?] { [songTitle, artistName, albumName] }
  public init(id: String, songTitle: String, artistName: String, albumName: String, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.songTitle = songTitle; self.artistName = artistName; self.albumName = albumName; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, songTitle: String, artistName: String, albumName: String, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.songTitle = songTitle; self.artistName = artistName; self.albumName = albumName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct PodcastContent: MediaContentRepresentable, _Lines {
  public let id: String, episodeTitle: String, showName: String, releaseDate: Date?, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [episodeTitle, showName, nil] }
  public init(id: String, episodeTitle: String, showName: String, releaseDate: Date? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.episodeTitle = episodeTitle; self.showName = showName; self.releaseDate = releaseDate; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, episodeTitle: String, showName: String, releaseDate: Date? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.episodeTitle = episodeTitle; self.showName = showName; self.releaseDate = releaseDate; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct MovieContent: MediaContentRepresentable, _Lines {
  public let id: String, title: String, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public var type: MediaType { .video }
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [title, nil, nil] }
  public init(id: String, title: String, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.title = title; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, title: String, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.title = title; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct TVShowContent: MediaContentRepresentable, _Lines {
  public let id: String, episodeTitle: String, showName: String, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public var type: MediaType { .video }
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [episodeTitle, showName, nil] }
  public init(id: String, episodeTitle: String, showName: String, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.episodeTitle = episodeTitle; self.showName = showName; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, episodeTitle: String, showName: String, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.episodeTitle = episodeTitle; self.showName = showName; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct BookContent: MediaContentRepresentable, _Lines {
  public let id: String, title: String, authorName: String, narratorName: String?, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  public var chapter: (current: Int, total: Int)?
  var lines: [String?] { [title, authorName, nil] }
  public init(id: String, title: String, authorName: String, narratorName: String? = nil, type: MediaType = .audio, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.title = title; self.authorName = authorName; self.narratorName = narratorName; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, title: String, authorName: String, narratorName: String? = nil, type: MediaType = .audio, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.title = title; self.authorName = authorName; self.narratorName = narratorName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct RadioContent: MediaContentRepresentable, _Lines {
  public let id: String, stationName: String, programName: String?, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [stationName, programName, nil] }
  public init(id: String, stationName: String, programName: String? = nil, type: MediaType = .audio, duration: MediaDuration? = .live, artwork: Artwork? = nil) {
    self.id = id; self.stationName = stationName; self.programName = programName; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, stationName: String, programName: String? = nil, type: MediaType = .audio, duration: MediaDuration? = .live, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.stationName = stationName; self.programName = programName; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct HomeMediaContent: MediaContentRepresentable, _Lines {
  public let id: String, sourceName: String, contentDescription: String?, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [sourceName, contentDescription, nil] }
  public init(id: String, sourceName: String, contentDescription: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.sourceName = sourceName; self.contentDescription = contentDescription; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, sourceName: String, contentDescription: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.sourceName = sourceName; self.contentDescription = contentDescription; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public struct GenericContent: MediaContentRepresentable, _Lines {
  public let id: String, title: String, subtitle: String?, duration: MediaDuration?, artwork: Artwork?, animatedArtwork: AnimatedArtwork?
  public let type: MediaType
  public var genre: String?, isExplicit: Bool?, isExcludedFromSuggestions: Bool?, appEntityIdentifiers: [EntityIdentifier] = []
  var lines: [String?] { [title, subtitle, nil] }
  public init(id: String, title: String, subtitle: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork? = nil) {
    self.id = id; self.title = title; self.subtitle = subtitle; self.type = type; self.duration = duration; self.artwork = artwork; animatedArtwork = nil
  }
  public init(id: String, title: String, subtitle: String? = nil, type: MediaType, duration: MediaDuration? = nil, artwork: Artwork, animatedArtwork: AnimatedArtwork?) {
    self.id = id; self.title = title; self.subtitle = subtitle; self.type = type; self.duration = duration; self.artwork = artwork; self.animatedArtwork = animatedArtwork
  }
}
public enum MediaType: Sendable { case audio, video }
public enum MediaDuration: Sendable { case continuous, finite(TimeInterval), live }

public struct Artwork: Identifiable {
  public let id: String
  let provider: @Sendable (CGSize) async throws -> ArtworkRepresentation
  public init(id: String, artworkProvider: @escaping @Sendable (CGSize) async throws -> ArtworkRepresentation) { self.id = id; provider = artworkProvider }
}
public struct ArtworkRepresentation {
  let image: UIImage
  public init(cgImage: CGImage) throws { image = UIImage(cgImage: cgImage) }
  public init(data: Data) throws {
    guard let image = UIImage(data: data) else { throw ArtworkRepresentationError.noRepresentationAvailable }
    self.image = image
  }
  public enum ArtworkRepresentationError: Swift.Error, Sendable { case noRepresentationAvailable }
}
/// The lock screen shows the still picture.
public struct AnimatedArtwork: Identifiable {
  public let id: String, supportedAspectRatios: [AspectRatio]
  public static let compatibleAspectRatios: [AspectRatio] = [.square, .tall]
  public init(id: String, supportedAspectRatios: [AspectRatio] = [.square], preview previewProvider: @escaping @Sendable (CGSize, AspectRatio) async throws -> ArtworkRepresentation,
              video videoProvider: @escaping @Sendable (CGSize, AspectRatio) async throws -> URL) { self.id = id; self.supportedAspectRatios = supportedAspectRatios }
  public enum AspectRatio: Sendable { case square, tall }
}

public struct MediaCommand {
  typealias Button = (MPRemoteCommand, (MPRemoteCommandEvent) -> () async throws -> Void)
  var isEnabled = true
  /// The buttons it stands for, and what a press of each does
  let buttons: @MainActor (MPRemoteCommandCenter) -> [Button]
  public func enabled(_ isEnabled: Bool) -> MediaCommand { var copy = self; copy.isEnabled = isEnabled; return copy }
  private static func simple(_ button: KeyPath<MPRemoteCommandCenter, MPRemoteCommand>, _ action: @escaping () async throws -> Void) -> MediaCommand {
    MediaCommand { center in [(center[keyPath: button], { _ in action })] }
  }
  public static func play(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.playCommand, action) }
  public static func pause(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.pauseCommand, action) }
  public static func stop(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.stopCommand, action) }
  public static func togglePlayPause(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.togglePlayPauseCommand, action) }
  public static func next(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.nextTrackCommand, action) }
  public static func previous(_ action: @escaping () async throws -> Void) -> MediaCommand { simple(\.previousTrackCommand, action) }
  /// A press is a short hold.
  public static func seekForward(beginAction: @escaping () async throws -> Void, endAction: @escaping () async throws -> Void) -> MediaCommand { simple(\.seekForwardCommand) { try await beginAction(); try await endAction() } }
  public static func seekBackward(beginAction: @escaping () async throws -> Void, endAction: @escaping () async throws -> Void) -> MediaCommand { simple(\.seekBackwardCommand) { try await beginAction(); try await endAction() } }
  public static func seekToPosition(_ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand {
    MediaCommand { [($0.changePlaybackPositionCommand, { event in { try await action((event as? MPChangePlaybackPositionCommandEvent)?.positionTime ?? 0) } })] }
  }
  private static func skip(_ button: KeyPath<MPRemoteCommandCenter, MPSkipIntervalCommand>, _ intervals: [TimeInterval], _ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand {
    MediaCommand { center in
      center[keyPath: button].preferredIntervals = intervals.map { NSNumber(value: $0) }
      return [(center[keyPath: button], { event in { try await action((event as? MPSkipIntervalCommandEvent)?.interval ?? intervals.first ?? 10) } })]
    }
  }
  public static func skipForward(preferredIntervals: [TimeInterval] = [10], _ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand { skip(\.skipForwardCommand, preferredIntervals, action) }
  public static func skipBackward(preferredIntervals: [TimeInterval] = [10], _ action: @escaping (TimeInterval) async throws -> Void) -> MediaCommand { skip(\.skipBackwardCommand, preferredIntervals, action) }
  public static func changePlaybackRate(supported: [Float], _ action: @escaping (Float) async throws -> Void) -> MediaCommand {
    MediaCommand { center in
      center.changePlaybackRateCommand.supportedPlaybackRates = supported.map { NSNumber(value: $0) }
      return [(center.changePlaybackRateCommand, { event in { try await action((event as? MPChangePlaybackRateCommandEvent)?.playbackRate ?? 1) } })]
    }
  }
  public static func changeRepeatMode(current: RepeatMode, supported: [RepeatMode]? = nil, _ action: @escaping (RepeatMode) async throws -> Void) -> MediaCommand {
    MediaCommand { center in
      center.changeRepeatModeCommand.currentRepeatType = current == .all ? .all : current == .one ? .one : .off
      return [(center.changeRepeatModeCommand, { event in
        let type = (event as? MPChangeRepeatModeCommandEvent)?.repeatType ?? .off
        return { try await action(type == .all ? .all : type == .one ? .one : .off) }
      })]
    }
  }
  public static func changeShuffleMode(current: ShuffleMode, supported: [ShuffleMode]? = nil, _ action: @escaping (ShuffleMode) async throws -> Void) -> MediaCommand {
    MediaCommand { center in
      center.changeShuffleModeCommand.currentShuffleType = current == .items ? .items : current == .collections ? .collections : .off
      return [(center.changeShuffleModeCommand, { event in
        let type = (event as? MPChangeShuffleModeCommandEvent)?.shuffleType ?? .off
        return { try await action(type == .items ? .items : type == .collections ? .collections : .off) }
      })]
    }
  }
  /// A heart or a star on the lock screen: pressing what is chosen takes it back.
  public static func feedback(title: String? = nil, shortTitle: String? = nil, status: FeedbackStatus = .neutral, _ action: @escaping (FeedbackStatus) async throws -> Void) -> MediaCommand {
    MediaCommand { center in
      for (button, kind) in [(center.likeCommand, FeedbackStatus.positive), (center.dislikeCommand, .negative)] {
        button.isActive = status == kind; button.localizedTitle = title ?? ""; button.localizedShortTitle = shortTitle ?? ""
      }
      return [(center.likeCommand, { _ in { try await action(status == .positive ? .neutral : .positive) } }), (center.dislikeCommand, { _ in { try await action(status == .negative ? .neutral : .negative) } })]
    }
  }
  public enum FeedbackStatus: Sendable { case negative, neutral, positive }
  public enum RepeatMode: Sendable { case all, off, one }
  public enum ShuffleMode: Sendable { case collections, items, off }
}
