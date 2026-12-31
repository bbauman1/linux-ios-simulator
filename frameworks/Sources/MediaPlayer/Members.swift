// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import UIKit
import Foundation
import FoundationAdditions

extension MPMusicPlayerController {
  public var volume: Float { get { _simKept(self, "volume") ?? 0 } set { _simKeep(self, "volume", newValue) } }
  public static let iPodMusicPlayer: MPMusicPlayerController = MPMusicPlayerController()
}
extension MPMediaQuery {
  public var itemSections: [MPMediaQuerySection]? { get { _simKept(self, "itemSections") ?? nil } set { _simKeep(self, "itemSections", newValue) } }
  public var collectionSections: [MPMediaQuerySection]? { get { _simKept(self, "collectionSections") ?? nil } set { _simKeep(self, "collectionSections", newValue) } }
}
extension MPMediaItem {
  public var beatsPerMinute: Int { get { _simKept(self, "beatsPerMinute") ?? 0 } set { _simKeep(self, "beatsPerMinute", newValue) } }
  public var bookmarkTime: TimeInterval { get { _simKept(self, "bookmarkTime") ?? 0 } set { _simKeep(self, "bookmarkTime", newValue) } }
  public var comments: String? { get { _simKept(self, "comments") ?? nil } set { _simKeep(self, "comments", newValue) } }
  public var isPreorder: Bool { get { _simKept(self, "isPreorder") ?? false } set { _simKeep(self, "isPreorder", newValue) } }
  public var podcastTitle: String? { get { _simKept(self, "podcastTitle") ?? nil } set { _simKeep(self, "podcastTitle", newValue) } }
  public var userGrouping: String? { get { _simKept(self, "userGrouping") ?? nil } set { _simKeep(self, "userGrouping", newValue) } }
}
extension MPMediaType {
  public static let videoPodcast = MPMediaType(rawValue: 7)
  public static let videoITunesU = MPMediaType(rawValue: 9)
  public static let homeVideo = MPMediaType(rawValue: 10)
}
extension MPMediaItemArtwork {
  public var imageCropRect: CGRect { get { _simKept(self, "imageCropRect") ?? .zero } set { _simKeep(self, "imageCropRect", newValue) } }
}
extension MPMediaPlaylist {
  public var authorDisplayName: String? { get { _simKept(self, "authorDisplayName") ?? nil } set { _simKeep(self, "authorDisplayName", newValue) } }
  public var descriptionText: String? { get { _simKept(self, "descriptionText") ?? nil } set { _simKeep(self, "descriptionText", newValue) } }
  public var cloudGlobalID: String? { get { _simKept(self, "cloudGlobalID") ?? nil } set { _simKeep(self, "cloudGlobalID", newValue) } }
  public var playlistAttributes: MPMediaPlaylistAttribute { get { _simKept(self, "playlistAttributes") ?? [] } set { _simKeep(self, "playlistAttributes", newValue) } }
  public var seedItems: [MPMediaItem]? { get { _simKept(self, "seedItems") ?? nil } set { _simKeep(self, "seedItems", newValue) } }
  public func addItem(withProductID: String, completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func add(_ a: [MPMediaItem], completionHandler: (((any Error)?) -> Void)? = nil) { completionHandler?(_unavailable()) }
  public func addItem(withProductID: String) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in addItem(withProductID: withProductID, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
  public func add(_ a: [MPMediaItem]) async throws { try await withCheckedThrowingContinuation { (done: CheckedContinuation<Void, any Error>) in add(a, completionHandler: { error in if let error { done.resume(throwing: error) } else { done.resume(returning: ()) } }) } }
}
extension MPVolumeView {
  public var volumeWarningSliderImage: UIImage? { get { _simKept(self, "volumeWarningSliderImage") ?? nil } set { _simKeep(self, "volumeWarningSliderImage", newValue) } }
  public var areWirelessRoutesAvailable: Bool { get { _simKept(self, "areWirelessRoutesAvailable") ?? false } set { _simKeep(self, "areWirelessRoutesAvailable", newValue) } }
  public var isWirelessRouteActive: Bool { get { _simKept(self, "isWirelessRouteActive") ?? false } set { _simKeep(self, "isWirelessRouteActive", newValue) } }
}
extension MPNowPlayingSession {
  public func becomeActiveIfPossible(completion: ((Bool) -> Void)? = nil) { completion?(false) }
  @discardableResult public func becomeActiveIfPossible() async -> Bool { await withCheckedContinuation { (done: CheckedContinuation<Bool, Never>) in becomeActiveIfPossible(completion: { x in done.resume(returning: x) }) } }
}
extension MPAdTimeRange {
}
extension MPError {
}
