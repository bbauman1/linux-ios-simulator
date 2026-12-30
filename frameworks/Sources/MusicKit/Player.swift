@_spi(Simulator) import AudioToolbox
import Combine
import Foundation

public protocol PlayableMusicItem: MusicItem { var playParameters: PlayParameters? { get } }

/// Plays songs from the library. Without access play() throws. Songs from the catalog need a subscription: with SIM_MUSIC=authorized the queue, the state and the time go on as if they played.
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
      public enum Item: Hashable, Identifiable, Sendable {
        case song(Song), musicVideo(MusicVideo)
        public var id: MusicItemID { switch self { case .song(let song): song.id; case .musicVideo(let video): video.id } }
      }
      public let id: String
      public let item: Item?
      public let title: String, subtitle: String?, artwork: Artwork?
      public var isTransient: Bool { item == nil }
      /// What an entry stands for until its songs are known.
      public private(set) var transientItem: (any PlayableMusicItem)?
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
        transientItem = item == nil ? playableMusicItem : nil
      }
      public static func == (a: Self, b: Self) -> Bool { a.id == b.id && a.item == b.item && a.startTime == b.startTime && a.endTime == b.endTime }
      public func hash(into hasher: inout Hasher) { hasher.combine(id) }
      public var description: String { "MusicPlayer.Queue.Entry(id: \"\(id)\", title: \"\(title)\")" }
    }
    public enum EntryInsertionPosition: Hashable, Sendable { case afterCurrentEntry, tail }
    public let objectWillChange = ObservableObjectPublisher()
    /// Nothing keeps a history here.
    public var affectsListeningHistory = true
    var all: [Entry] { willSet { objectWillChange.send() } }
    public var currentEntry: Entry? { willSet { objectWillChange.send() } didSet { if currentEntry?.id != oldValue?.id { moved?() } } }
    /// Tells the player that has this queue.
    var moved: (() -> Void)?

    public required init(arrayLiteral elements: any PlayableMusicItem...) { all = elements.flatMap { Self.entries($0) }; currentEntry = all.first }
    /// An album from the library is its songs.
    private static func entries(_ item: any PlayableMusicItem) -> [Entry] { if let album = item as? Album, let tracks = Shelf.shared.whole(album._json).flatMap({ Album(_json: $0).tracks }) { tracks.map { Entry($0) } } else { [Entry(item)] } }
    public required init<Items: Sequence>(for items: Items, startingAt start: Items.Element? = nil) where Items.Element: PlayableMusicItem {
      let items = Array(items)
      let parts = items.map { Self.entries($0) }; all = parts.flatMap { $0 }
      currentEntry = start.flatMap { start in items.firstIndex { $0.id == start.id } }.flatMap { parts[$0].first } ?? all.first
    }
    public required init<Entries: Sequence>(_ entries: Entries, startingAt start: Entry? = nil) where Entries.Element == Entry { all = Array(entries); currentEntry = start ?? all.first }
    /// The tracks have to be loaded already, or the queue holds the album itself.
    public convenience init(album: Album, startingAt track: Track) { if let tracks = album.tracks { self.init(for: tracks, startingAt: track) } else { self.init(for: [track]) } }
    public convenience init(playlist: Playlist, startingAt entry: Playlist.Entry) { if let tracks = playlist.tracks { self.init(for: tracks, startingAt: entry.item) } else { self.init(for: [entry.item]) } }
    public func insert(_ item: some PlayableMusicItem, position: EntryInsertionPosition) async throws { try await insert([item], position: position) }
    public func insert<Items: Sequence>(_ items: Items, position: EntryInsertionPosition) async throws where Items.Element: PlayableMusicItem {
      let at = position == .tail ? nil : all.firstIndex { $0.id == currentEntry?.id }
      all.insert(contentsOf: items.flatMap { Self.entries($0) }, at: at.map { $0 + 1 } ?? all.endIndex)
      if currentEntry == nil { currentEntry = all.first }
    }
  }

  public let state = State()
  /// What had played until `since`, and when it went on.
  private var played: TimeInterval = 0, since: Date?
  private let deck = SimulatorDeck()
  /// The file of what plays now, if it is in the library.
  private var file: URL? {
    guard let entry = current.currentEntry else { return nil }
    switch entry.item { case .song(let song): return Shelf.shared.file(song.id); case .musicVideo, nil: return nil }
  }
  /// Makes what is heard fit the state.
  private func sound() { if since != nil, let file { deck.play(file, at: played, rate: Double(state.playbackRate)) } else { deck.pause() } }
  private func ended() {
    guard let at = current.all.firstIndex(where: { $0.id == current.currentEntry?.id }) else { return stop() }
    let next = state.repeatMode == .one ? at : at + 1
    if current.all.indices.contains(next) { go(current.all[next]) } else { if state.repeatMode != .all { stop() }; go(current.all.first) }
  }
  private func go(_ entry: Queue.Entry?) { let stays = entry?.id == current.currentEntry?.id; current.currentEntry = entry; if stays { moved() } }
  /// Another entry begins, or the same one again. One that can't be heard stops the player.
  private func moved() { played = 0; if since != nil { since = Date(); if !canPlay { return stop() } }; sound() }
  private var canPlay: Bool { file != nil || current.currentEntry != nil && SimulatorMusic.hasSubscription }
  private func watch() { current.moved = { [weak self] in self?.moved() } }
  var current: Queue = [] { didSet { oldValue.moved = nil; watch() } }
  public var playbackTime: TimeInterval {
    get { min(played + (since.map { Date().timeIntervalSince($0) * Double(state.playbackRate) } ?? 0), current.currentEntry.flatMap { $0.endTime ?? $0.duration } ?? .infinity) }
    set { played = max(0, newValue); if since != nil { since = Date(); sound() } }
  }
  public private(set) var isPreparedToPlay = false
  fileprivate init() { watch(); deck.isOver = { [weak self] in self?.ended() } }
  func replace(_ queue: Queue) { stop(); current = queue; isPreparedToPlay = false }

  public func prepareToPlay() async throws {
    guard MusicAuthorization.currentStatus == .authorized else { throw MusicSubscription.Error.permissionDenied }
    // What iOS says when there is nothing to play, or no subscription for it
    guard canPlay else { throw NSError(domain: "MPMusicPlayerControllerErrorDomain", code: 6, userInfo: [NSLocalizedDescriptionKey: "Failed to prepare to play", NSDebugDescriptionErrorKey: "Failed to prepare to play"]) }
    isPreparedToPlay = true
  }
  public func play() async throws {
    try await prepareToPlay()
    let starts = since == nil; if starts { since = Date() }
    state.playbackStatus = .playing; state.playbackRate = 1; if starts { sound() }
  }
  public func pause() { guard since != nil else { return }; played = playbackTime; since = nil; sound(); state.playbackStatus = .paused; state.playbackRate = 0 }
  public func stop() { played = 0; since = nil; sound(); if state.playbackStatus != .stopped { state.playbackStatus = .stopped; state.playbackRate = 0 } }
  public func beginSeekingForward() { if since != nil { state.playbackStatus = .seekingForward } }
  public func beginSeekingBackward() { if since != nil { state.playbackStatus = .seekingBackward } }
  public func endSeeking() { if since != nil { state.playbackStatus = .playing } }
  public func restartCurrentEntry() { playbackTime = 0 }
  public func skipToNextEntry() async throws { skip(1) }
  public func skipToPreviousEntry() async throws { skip(-1) }
  private func skip(_ by: Int) {
    guard let at = current.all.firstIndex(where: { $0.id == current.currentEntry?.id }) else { return }
    if current.all.indices.contains(at + by) { go(current.all[at + by]) } else if by > 0 { stop(); go(nil) } else { restartCurrentEntry() }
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
