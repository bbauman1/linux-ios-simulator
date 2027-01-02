@_spi(Simulator) import AudioToolbox
import Foundation
import UIKit

public enum MPMusicPlaybackState: Int, Sendable { case stopped, playing, paused, interrupted, seekingForward, seekingBackward }
public enum MPMusicRepeatMode: Int, Sendable { case `default`, none, one, all }
public enum MPMusicShuffleMode: Int, Sendable { case `default`, off, songs, albums }
extension NSNotification.Name {
  public static let MPMusicPlayerControllerPlaybackStateDidChange = Self("MPMusicPlayerControllerPlaybackStateDidChangeNotification")
  public static let MPMusicPlayerControllerNowPlayingItemDidChange = Self("MPMusicPlayerControllerNowPlayingItemDidChangeNotification")
  public static let MPMusicPlayerControllerVolumeDidChange = Self("MPMusicPlayerControllerVolumeDidChangeNotification")
  public static let MPMusicPlayerControllerQueueDidChange = Self("MPMusicPlayerControllerQueueDidChangeNotification")
}
public protocol MPMediaPlayback: AnyObject {
  func prepareToPlay()
  var isPreparedToPlay: Bool { get }
  func play()
  func pause()
  func stop()
  var currentPlaybackTime: TimeInterval { get set }
  var currentPlaybackRate: Float { get set }
  func beginSeekingForward()
  func beginSeekingBackward()
  func endSeeking()
}
open class MPMusicPlayerQueueDescriptor: NSObject, @unchecked Sendable {}
open class MPMusicPlayerStoreQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable {
  open var storeIDs: [String]?, startItemID: String?
  var starts: [String: TimeInterval] = [:]
  public init(storeIDs: [String]) { self.storeIDs = storeIDs }
  open func setStartTime(_ startTime: TimeInterval, forItemWithStoreID storeID: String) { starts[storeID] = startTime }
  open func setEndTime(_ endTime: TimeInterval, forItemWithStoreID storeID: String) {}
}
open class MPMusicPlayerMediaItemQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable {
  public let query: MPMediaQuery, itemCollection: MPMediaItemCollection
  open var startItem: MPMediaItem?
  public init(query: MPMediaQuery) { self.query = query; itemCollection = MPMediaItemCollection(items: query.items ?? []) }
  public init(itemCollection: MPMediaItemCollection) { query = MPMediaQuery(); self.itemCollection = itemCollection }
}
open class MPMusicPlayerPlayParameters: NSObject, @unchecked Sendable {
  public let dictionary: [String: Any]
  public init?(dictionary: [String: Any]) { guard dictionary["id"] is String else { return nil }; self.dictionary = dictionary }
}
open class MPMusicPlayerPlayParametersQueueDescriptor: MPMusicPlayerQueueDescriptor, @unchecked Sendable {
  open var playParametersQueue: [MPMusicPlayerPlayParameters], startItemPlayParameters: MPMusicPlayerPlayParameters?
  public init(playParametersQueue: [MPMusicPlayerPlayParameters]) { self.playParametersQueue = playParametersQueue }
}

/// Plays songs from the library. Those from the store only count as played, and only with SIM_MUSIC=authorized. Without access nothing can be prepared, and it stays stopped.
open class MPMusicPlayerController: NSObject, MPMediaPlayback, @unchecked Sendable {
  private static let system = MPMusicPlayerController(), queuePlayer = MPMusicPlayerApplicationController()
  open class var systemMusicPlayer: MPMusicPlayerController & MPSystemMusicPlayerController { system }
  open class var applicationMusicPlayer: MPMusicPlayerController { queuePlayer }
  open class var applicationQueuePlayer: MPMusicPlayerApplicationController { queuePlayer }
  private var items: [MPMediaItem] = [], starts: [String: TimeInterval] = [:], index = 0, played: TimeInterval = 0, since: Date?, announces = 0, speed: Float = 1
  /// While shuffled: the place of each item before that. The same song can be in the queue twice.
  private var places: [Int]?
  private let deck = SimulatorDeck()
  override init() { super.init(); deck.isOver = { [weak self] in self?.ended() } }
  private func ended() {
    if repeatMode == .one { go(index) } else if index + 1 < items.count { go(index + 1) } else if repeatMode == .all { go(0) } else { stop(); go(0) }
  }
  /// Makes what is heard fit the state.
  private func sound() { if since != nil, let file = nowPlayingItem?.assetURL { deck.play(file, at: played, rate: Double(speed)) } else { deck.pause() } }

  open private(set) var playbackState = MPMusicPlaybackState.stopped { didSet { if playbackState != oldValue { post(.MPMusicPlayerControllerPlaybackStateDidChange) } } }
  open var repeatMode = MPMusicRepeatMode.default
  open var shuffleMode = MPMusicShuffleMode.default { didSet { if shuffleMode != oldValue { shuffle() } } }
  /// What plays stays, and the others come in any order after it.
  private func shuffle() {
    if shuffleMode == .songs || shuffleMode == .albums {
      guard items.count > 1 else { return }
      let old = places ?? Array(items.indices), order = [index] + items.indices.filter { $0 != index }.shuffled()
      items = order.map { items[$0] }; places = order.map { old[$0] }; index = 0
    } else if let old = places { places = nil; items = old.indices.sorted { old[$0] < old[$1] }.map { items[$0] }; index = old.indices.contains(index) ? old[index] : 0 }
    post(.MPMusicPlayerControllerQueueDidChange)
  }
  open var nowPlayingItem: MPMediaItem? {
    get { items.indices.contains(index) ? items[index] : nil }
    set { if let newValue, let at = items.firstIndex(where: { $0 === newValue }) { go(at) } }
  }
  open var indexOfNowPlayingItem: Int { items.indices.contains(index) ? index : NSNotFound }
  open func beginGeneratingPlaybackNotifications() { announces += 1 }
  open func endGeneratingPlaybackNotifications() { announces = max(announces - 1, 0) }
  private func post(_ name: NSNotification.Name) { if announces > 0 { DispatchQueue.main.async { NotificationCenter.default.post(name: name, object: self) } } }
  private func go(_ to: Int) { index = to; played = nowPlayingItem.flatMap { starts[$0.playbackStoreID] } ?? 0; if since != nil { since = Date() }; if since != nil, !canPlay { stop() } else { sound() }; post(.MPMusicPlayerControllerNowPlayingItemDidChange) }

  open func setQueue(with storeIDs: [String]) { setQueue(with: MPMusicPlayerStoreQueueDescriptor(storeIDs: storeIDs)) }
  open func setQueue(with query: MPMediaQuery) { setQueue(with: MPMusicPlayerMediaItemQueueDescriptor(query: query)) }
  open func setQueue(with itemCollection: MPMediaItemCollection) { setQueue(with: MPMusicPlayerMediaItemQueueDescriptor(itemCollection: itemCollection)) }
  open func setQueue(with descriptor: MPMusicPlayerQueueDescriptor) {
    stop(); places = nil; items = Self.items(descriptor); starts = (descriptor as? MPMusicPlayerStoreQueueDescriptor)?.starts ?? [:]
    let first = (descriptor as? MPMusicPlayerStoreQueueDescriptor)?.startItemID ?? (descriptor as? MPMusicPlayerPlayParametersQueueDescriptor)?.startItemPlayParameters?.dictionary["id"] as? String
    let item = (descriptor as? MPMusicPlayerMediaItemQueueDescriptor)?.startItem
    post(.MPMusicPlayerControllerQueueDidChange); go(items.firstIndex { $0 === item || $0.playbackStoreID == first } ?? 0)
  }
  private static func items(_ descriptor: MPMusicPlayerQueueDescriptor) -> [MPMediaItem] {
    let ids = (descriptor as? MPMusicPlayerStoreQueueDescriptor)?.storeIDs ?? (descriptor as? MPMusicPlayerPlayParametersQueueDescriptor)?.playParametersQueue.compactMap { $0.dictionary["id"] as? String }
    return ids?.map { id in MPMediaItem.library.first { String($0.persistentID) == id } ?? MPMediaItem(values: [MPMediaItemPropertyPlaybackStoreID: id]) } ?? (descriptor as? MPMusicPlayerMediaItemQueueDescriptor)?.itemCollection.items ?? []
  }
  open func append(_ descriptor: MPMusicPlayerQueueDescriptor) { let new = Self.items(descriptor); places? += items.count..<items.count + new.count; items += new; post(.MPMusicPlayerControllerQueueDidChange) }
  open func prepend(_ descriptor: MPMusicPlayerQueueDescriptor) {
    let new = Self.items(descriptor), at = min(index + 1, items.count); items.insert(contentsOf: new, at: at)
    if let old = places { let place = old[index] + 1; places = old.map { $0 < place ? $0 : $0 + new.count }; places!.insert(contentsOf: place..<place + new.count, at: at) }
    post(.MPMusicPlayerControllerQueueDidChange)
  }

  open private(set) var isPreparedToPlay = false
  private var canPlay: Bool { nowPlayingItem?.assetURL != nil || nowPlayingItem != nil && SimulatorMusic.hasSubscription }
  open func prepareToPlay() { isPreparedToPlay = isAllowed && canPlay }
  @preconcurrency open func prepareToPlay(completionHandler: @escaping @Sendable ((any Error)?) -> Void) { prepareToPlay(); let error = isPreparedToPlay ? nil : MPError(isAllowed ? .notFound : .permissionDenied); DispatchQueue.main.async { completionHandler(error) } }
  open func prepareToPlay() async throws { prepareToPlay(completionHandler: { _ in }); if !isPreparedToPlay { throw MPError(isAllowed ? .notFound : .permissionDenied) } }
  open func play() { prepareToPlay(); guard isPreparedToPlay else { return }; if since == nil { since = Date(); sound() }; playbackState = .playing }
  open func pause() { guard since != nil else { return }; played = currentPlaybackTime; since = nil; sound(); playbackState = .paused }
  open func stop() { played = 0; since = nil; sound(); playbackState = .stopped }
  open var currentPlaybackTime: TimeInterval { get { played + (since.map { Date().timeIntervalSince($0) * Double(speed) } ?? 0) } set { played = max(0, newValue); if since != nil { since = Date(); sound() } } }
  open var currentPlaybackRate: Float { get { since == nil ? 0 : speed } set { if newValue <= 0 { return pause() }; if since != nil { played = currentPlaybackTime; since = Date() }; speed = newValue; if since == nil { play() } else { sound() } } }
  open func beginSeekingForward() { if since != nil { playbackState = .seekingForward } }
  open func beginSeekingBackward() { if since != nil { playbackState = .seekingBackward } }
  open func endSeeking() { if since != nil { playbackState = .playing } }
  open func skipToNextItem() { if index + 1 < items.count { go(index + 1) } else { stop() } }
  open func skipToBeginning() { currentPlaybackTime = 0 }
  open func skipToPreviousItem() { if index > 0 { go(index - 1) } else { skipToBeginning() } }
}
public protocol MPSystemMusicPlayerController: MPMediaPlayback { func openToPlay(_ queueDescriptor: MPMusicPlayerQueueDescriptor) }
/// iOS switches to the Music app.
extension MPMusicPlayerController: MPSystemMusicPlayerController { public func openToPlay(_ queueDescriptor: MPMusicPlayerQueueDescriptor) { setQueue(with: queueDescriptor); play() } }
open class MPMusicPlayerApplicationController: MPMusicPlayerController, @unchecked Sendable {}

// MARK: The lock screen

public enum MPNowPlayingPlaybackState: UInt, Sendable { case unknown, playing, paused, stopped, interrupted }
public enum MPNowPlayingInfoMediaType: UInt, Sendable { case none, audio, video }
public let MPNowPlayingInfoPropertyElapsedPlaybackTime = "MPNowPlayingInfoPropertyElapsedPlaybackTime", MPNowPlayingInfoPropertyPlaybackRate = "MPNowPlayingInfoPropertyPlaybackRate", MPNowPlayingInfoPropertyDefaultPlaybackRate = "MPNowPlayingInfoPropertyDefaultPlaybackRate"
public let MPNowPlayingInfoPropertyPlaybackQueueIndex = "MPNowPlayingInfoPropertyPlaybackQueueIndex", MPNowPlayingInfoPropertyPlaybackQueueCount = "MPNowPlayingInfoPropertyPlaybackQueueCount", MPNowPlayingInfoPropertyChapterNumber = "MPNowPlayingInfoPropertyChapterNumber", MPNowPlayingInfoPropertyChapterCount = "MPNowPlayingInfoPropertyChapterCount"
public let MPNowPlayingInfoPropertyIsLiveStream = "MPNowPlayingInfoPropertyIsLiveStream", MPNowPlayingInfoPropertyMediaType = "MPNowPlayingInfoPropertyMediaType", MPNowPlayingInfoPropertyAssetURL = "MPNowPlayingInfoPropertyAssetURL", MPNowPlayingInfoPropertyExternalContentIdentifier = "MPNowPlayingInfoPropertyExternalContentIdentifier"
public let MPNowPlayingInfoPropertyPlaybackProgress = "MPNowPlayingInfoPropertyPlaybackProgress", MPNowPlayingInfoPropertyServiceIdentifier = "MPNowPlayingInfoPropertyServiceIdentifier"
/// Remembers what it is told. No lock screen shows it, but `tapsim now_playing` does.
open class MPNowPlayingInfoCenter: NSObject, @unchecked Sendable {
  private static let shared = MPNowPlayingInfoCenter()
  open class func `default`() -> MPNowPlayingInfoCenter { shared }
  open var nowPlayingInfo: [String: Any]? { didSet { told = Date() } }
  open var playbackState = MPNowPlayingPlaybackState.unknown
  var told = Date()
}

/*@objc*/ public enum MPRemoteCommandHandlerStatus: Int, Sendable { case success = 0, noSuchContent = 100, noActionableNowPlayingItem = 110, deviceNotFound = 120, commandFailed = 200 }
/*@objc*/ public enum MPSeekCommandEventType: UInt, Sendable { case beginSeeking, endSeeking }
/*@objc*/ public enum MPRepeatType: Int, Sendable { case off, one, all }
/*@objc*/ public enum MPShuffleType: Int, Sendable { case off, items, collections }
open class MPRemoteCommandEvent: NSObject, @unchecked Sendable { public let command: MPRemoteCommand, timestamp = Date().timeIntervalSinceReferenceDate; init(_ command: MPRemoteCommand) { self.command = command } }
public final class MPSkipIntervalCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var interval: TimeInterval = 15 }
public final class MPSeekCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public var type: MPSeekCommandEventType { .beginSeeking } }
public final class MPRatingCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var rating: Float = 0 }
public final class MPFeedbackCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public var isNegative: Bool { false } }
public final class MPChangePlaybackRateCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var playbackRate: Float = 1 }
public final class MPChangePlaybackPositionCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var positionTime: TimeInterval = 0 }
public final class MPChangeRepeatModeCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var repeatType = MPRepeatType.off; public var preservesRepeatMode: Bool { false } }
public final class MPChangeShuffleModeCommandEvent: MPRemoteCommandEvent, @unchecked Sendable { public internal(set) var shuffleType = MPShuffleType.off; public var preservesShuffleMode: Bool { false } }
/// What headphones and the lock screen send. `tapsim now_playing command=…` and CarPlay's screen do here.
open class MPRemoteCommand: NSObject, @unchecked Sendable {
  private struct Target { let token: AnyObject; let action: Selector?; let handler: ((MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus)? }
  private var targets: [Target] = []
  open var isEnabled = true
  var isHeard: Bool { isEnabled && !targets.isEmpty }
  open func addTarget(_ target: Any, action: Selector) { targets.append(Target(token: target as AnyObject, action: action, handler: nil)) }
  @discardableResult open func addTarget(handler: @escaping (MPRemoteCommandEvent) -> MPRemoteCommandHandlerStatus) -> Any { let token = NSObject(); targets.append(Target(token: token, action: nil, handler: handler)); return token }
  /// What a press in the car or on the lock screen does. The value is the place, the speed, the seconds to skip, or the number of a choice.
  @discardableResult public func _simPress(_ value: Double? = nil) -> MPRemoteCommandHandlerStatus {
    guard isEnabled else { return .commandFailed }
    let event = event(value); var status = MPRemoteCommandHandlerStatus.noActionableNowPlayingItem
    for target in targets {
      if let handler = target.handler { status = handler(event) } else if let action = target.action, let object = target.token as? NSObject {
        // What a method answers doesn't come back from a call by name.
        if NSStringFromSelector(action).hasSuffix(":") { _ = object.perform(action, with: event) } else { _ = object.perform(action) }
        status = .success
      }
    }
    return status
  }
  private func event(_ value: Double?) -> MPRemoteCommandEvent {
    switch self {
    case let c as MPSkipIntervalCommand: let e = MPSkipIntervalCommandEvent(c); e.interval = value ?? c.preferredIntervals.first?.doubleValue ?? 15; return e
    case is MPChangePlaybackPositionCommand: let e = MPChangePlaybackPositionCommandEvent(self); e.positionTime = value ?? 0; return e
    case is MPChangePlaybackRateCommand: let e = MPChangePlaybackRateCommandEvent(self); e.playbackRate = Float(value ?? 1); return e
    case is MPRatingCommand: let e = MPRatingCommandEvent(self); e.rating = Float(value ?? 1); return e
    case is MPFeedbackCommand: return MPFeedbackCommandEvent(self)
    case is MPChangeRepeatModeCommand: let e = MPChangeRepeatModeCommandEvent(self); e.repeatType = value.flatMap { MPRepeatType(rawValue: Int($0)) } ?? .off; return e
    case is MPChangeShuffleModeCommand: let e = MPChangeShuffleModeCommandEvent(self); e.shuffleType = value.flatMap { MPShuffleType(rawValue: Int($0)) } ?? .off; return e
    default: return MPRemoteCommandEvent(self)
    }
  }
  open func removeTarget(_ target: Any?) { removeTarget(target, action: nil) }
  open func removeTarget(_ target: Any?, action: Selector?) { if let target { targets.removeAll { $0.token === target as AnyObject } } else { targets = [] } }
}
public final class MPSkipIntervalCommand: MPRemoteCommand, @unchecked Sendable { public var preferredIntervals: [NSNumber] = [] }
public final class MPFeedbackCommand: MPRemoteCommand, @unchecked Sendable { public var isActive = false, localizedTitle = "", localizedShortTitle = "" }
public final class MPRatingCommand: MPRemoteCommand, @unchecked Sendable { public var minimumRating: Float = 0, maximumRating: Float = 1 }
public final class MPChangePlaybackRateCommand: MPRemoteCommand, @unchecked Sendable { public var supportedPlaybackRates: [NSNumber] = [] }
public final class MPChangePlaybackPositionCommand: MPRemoteCommand, @unchecked Sendable {}
public final class MPChangeRepeatModeCommand: MPRemoteCommand, @unchecked Sendable { public var currentRepeatType = MPRepeatType.off }
public final class MPChangeShuffleModeCommand: MPRemoteCommand, @unchecked Sendable { public var currentShuffleType = MPShuffleType.off }
open class MPRemoteCommandCenter: NSObject, @unchecked Sendable {
  private static let one = MPRemoteCommandCenter()
  open class func shared() -> MPRemoteCommandCenter { one }
  public let playCommand = MPRemoteCommand(), pauseCommand = MPRemoteCommand(), stopCommand = MPRemoteCommand(), togglePlayPauseCommand = MPRemoteCommand(), nextTrackCommand = MPRemoteCommand(), previousTrackCommand = MPRemoteCommand()
  public let seekForwardCommand = MPRemoteCommand(), seekBackwardCommand = MPRemoteCommand(), enableLanguageOptionCommand = MPRemoteCommand(), disableLanguageOptionCommand = MPRemoteCommand()
  public let skipForwardCommand = MPSkipIntervalCommand(), skipBackwardCommand = MPSkipIntervalCommand(), ratingCommand = MPRatingCommand(), likeCommand = MPFeedbackCommand(), dislikeCommand = MPFeedbackCommand(), bookmarkCommand = MPFeedbackCommand()
  public let changePlaybackRateCommand = MPChangePlaybackRateCommand(), changePlaybackPositionCommand = MPChangePlaybackPositionCommand(), changeRepeatModeCommand = MPChangeRepeatModeCommand(), changeShuffleModeCommand = MPChangeShuffleModeCommand()
}
