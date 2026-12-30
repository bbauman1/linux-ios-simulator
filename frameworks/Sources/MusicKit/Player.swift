import Combine
import Foundation

public protocol PlayableMusicItem: MusicItem { var playParameters: PlayParameters? { get } }

/// Makes no sound. Without access play() throws; with SIM_MUSIC=authorized it keeps the queue, the state and the time as if it played.
public class MusicPlayer: @unchecked Sendable {
  public enum PlaybackStatus: Hashable, Sendable { case stopped, playing, paused, interrupted, seekingForward, seekingBackward }
  public enum RepeatMode: Hashable, Sendable { case none, one, all }
  public enum ShuffleMode: Hashable, Sendable { case off, songs }

  public final class State: ObservableObject, @unchecked Sendable {
    public internal(set) var playbackStatus = PlaybackStatus.stopped { willSet { objectWillChange.send() } }
    public internal(set) var playbackRate: Float = 0 { willSet { objectWillChange.send() } }
    public var repeatMode: RepeatMode? { willSet { objectWillChange.send() } }
    public var shuffleMode: ShuffleMode? { willSet { objectWillChange.send() } }
    public var audioVariant: AudioVariant? { nil }
    public let objectWillChange = ObservableObjectPublisher()
  }

  public class Queue: ObservableObject, ExpressibleByArrayLiteral, @unchecked Sendable {
    public struct Entry: Identifiable, Hashable, Sendable, CustomStringConvertible {
      public enum Item: Hashable, Sendable { case song(Song), musicVideo(MusicVideo) }
      public let id: String
      public let item: Item?
      public let title: String, subtitle: String?, artwork: Artwork?
      public var isTransient: Bool { item == nil }
      let duration: TimeInterval?
      public var startTime: TimeInterval?, endTime: TimeInterval?
      public init(_ playableMusicItem: some PlayableMusicItem, startTime: TimeInterval? = nil, endTime: TimeInterval? = nil) {
        self.startTime = startTime; self.endTime = endTime
        id = UUID().uuidString
        switch playableMusicItem {
        case let song as Song: (item, title, subtitle, artwork, duration) = (.song(song), song.title, song.artistName, song.artwork, song.duration)
        case let video as MusicVideo: (item, title, subtitle, artwork, duration) = (.musicVideo(video), video.title, video.artistName, video.artwork, video.duration)
        case .song(let song) as Track: (item, title, subtitle, artwork, duration) = (.song(song), song.title, song.artistName, song.artwork, song.duration)
        case .musicVideo(let video) as Track: (item, title, subtitle, artwork, duration) = (.musicVideo(video), video.title, video.artistName, video.artwork, video.duration)
        case let album as Album: (item, title, subtitle, artwork, duration) = (nil, album.title, album.artistName, album.artwork, nil)
        case let playlist as Playlist: (item, title, subtitle, artwork, duration) = (nil, playlist.name, playlist.curatorName, playlist.artwork, nil)
        case let station as Station: (item, title, subtitle, artwork, duration) = (nil, station.name, nil, station.artwork, nil)
        default: (item, title, subtitle, artwork, duration) = (nil, "", nil, nil, nil)
        }
      }
      public var description: String { "MusicPlayer.Queue.Entry(id: \"\(id)\", title: \"\(title)\")" }
    }
    public enum EntryInsertionPosition: Hashable, Sendable { case afterCurrentEntry, tail }
    public let objectWillChange = ObservableObjectPublisher()
    /// Nothing keeps a history here.
    public var affectsListeningHistory = true
    var all: [Entry] { willSet { objectWillChange.send() } }
    public var currentEntry: Entry? { willSet { objectWillChange.send() } }

    public required init(arrayLiteral elements: any PlayableMusicItem...) { all = elements.map { Entry($0) }; currentEntry = all.first }
    public required init<Items: Sequence>(for items: Items, startingAt start: Items.Element? = nil) where Items.Element: PlayableMusicItem {
      let items = Array(items)
      all = items.map { Entry($0) }
      currentEntry = start.flatMap { start in items.firstIndex { $0.id == start.id } }.map { all[$0] } ?? all.first
    }
    public required init<Entries: Sequence>(_ entries: Entries, startingAt start: Entry? = nil) where Entries.Element == Entry { all = Array(entries); currentEntry = start ?? all.first }
    /// The tracks have to be loaded already, or the queue holds the album itself.
    public convenience init(album: Album, startingAt track: Track) { if let tracks = album.tracks { self.init(for: tracks, startingAt: track) } else { self.init(for: [track]) } }
    public convenience init(playlist: Playlist, startingAt entry: Playlist.Entry) { if let tracks = playlist.tracks { self.init(for: tracks, startingAt: entry.item) } else { self.init(for: [entry.item]) } }
    public func insert(_ item: some PlayableMusicItem, position: EntryInsertionPosition) async throws { try await insert([item], position: position) }
    public func insert<Items: Sequence>(_ items: Items, position: EntryInsertionPosition) async throws where Items.Element: PlayableMusicItem {
      let at = position == .tail ? nil : all.firstIndex { $0.id == currentEntry?.id }
      all.insert(contentsOf: items.map { Entry($0) }, at: at.map { $0 + 1 } ?? all.endIndex)
      if currentEntry == nil { currentEntry = all.first }
    }
  }

  public let state = State()
  /// What had played until `since`, and when it went on.
  private var played: TimeInterval = 0, since: Date?
  var current: Queue = []
  public var playbackTime: TimeInterval {
    get { min(played + (since.map { Date().timeIntervalSince($0) } ?? 0), current.currentEntry.flatMap { $0.endTime ?? $0.duration } ?? .infinity) }
    set { played = newValue; if since != nil { since = Date() } }
  }
  public private(set) var isPreparedToPlay = false
  fileprivate init() {}
  func replace(_ queue: Queue) { stop(); current = queue; isPreparedToPlay = false }

  public func prepareToPlay() async throws {
    guard MusicAuthorization.currentStatus == .authorized else { throw MusicSubscription.Error.permissionDenied }
    isPreparedToPlay = true
  }
  public func play() async throws {
    try await prepareToPlay()
    if since == nil { since = Date() }
    state.playbackStatus = .playing; state.playbackRate = 1
  }
  public func pause() { guard since != nil else { return }; played = playbackTime; since = nil; state.playbackStatus = .paused; state.playbackRate = 0 }
  public func stop() { played = 0; since = nil; if state.playbackStatus != .stopped { state.playbackStatus = .stopped; state.playbackRate = 0 } }
  public func beginSeekingForward() { if since != nil { state.playbackStatus = .seekingForward } }
  public func beginSeekingBackward() { if since != nil { state.playbackStatus = .seekingBackward } }
  public func endSeeking() { if since != nil { state.playbackStatus = .playing } }
  public func restartCurrentEntry() { playbackTime = 0 }
  public func skipToNextEntry() async throws { skip(1) }
  public func skipToPreviousEntry() async throws { skip(-1) }
  private func skip(_ by: Int) {
    guard let at = current.all.firstIndex(where: { $0.id == current.currentEntry?.id }) else { return }
    playbackTime = 0
    if current.all.indices.contains(at + by) { current.currentEntry = current.all[at + by] } else if by > 0 { stop(); current.currentEntry = nil }
  }
}

/// The app's own player.
public final class ApplicationMusicPlayer: MusicPlayer, @unchecked Sendable {
  public static let shared = ApplicationMusicPlayer()
  public final class Queue: MusicPlayer.Queue, @unchecked Sendable {
    public struct Entries: RandomAccessCollection, RangeReplaceableCollection, ExpressibleByArrayLiteral, Hashable, Sendable {
      var items: [Entry] = []
      public init() {}
      public init(arrayLiteral elements: Entry...) { items = elements }
      public var startIndex: Int { 0 }
      public var endIndex: Int { items.count }
      public subscript(i: Int) -> Entry { items[i] }
      public mutating func replaceSubrange(_ range: Range<Int>, with new: some Collection<Entry>) { items.replaceSubrange(range, with: new) }
    }
    public var entries: Entries { get { Entries(all) } set { all = newValue.items } }
  }
  private override init() { super.init(); current = [] as Queue }
  public var queue: Queue { get { current as! Queue } set { replace(newValue) } }
}
/// Stands for the Music app.
public final class SystemMusicPlayer: MusicPlayer, @unchecked Sendable {
  public static let shared = SystemMusicPlayer()
  private override init() { super.init() }
  public var queue: MusicPlayer.Queue { get { current } set { replace(newValue) } }
}
