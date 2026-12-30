// Names of the types in the other files here that those lack, from Apple's public documentation. Settings are kept, but do nothing.
import FoundationNetworking
import CoreGraphics
import Combine
import Foundation
import FoundationAdditions

extension Album {
  public var id: MusicItemID { _missing() }
}
extension Artist {
  public var id: MusicItemID { _missing() }
}
extension Curator {
  public var id: MusicItemID { _missing() }
  public var kind: Curator.Kind { .editorial }
}
extension Genre {
  public var id: MusicItemID { _missing() }
  public var libraryAddedDate: Date? { nil }
}
extension MusicVideo {
  public var endTime: TimeInterval? { nil }
  public var id: MusicItemID { _missing() }
  public var isPreview: Bool { false }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var startTime: TimeInterval? { nil }
  public var workName: String? { nil }
}
extension Playlist.Entry {
  public var position: Int { 0 }
}
extension RadioShow {
  public var id: MusicItemID { _missing() }
}
extension RecordLabel {
  public var id: MusicItemID { _missing() }
  public var shortDescription: String? { nil }
  public var standardDescription: String? { nil }
}
extension Song {
  public var endTime: TimeInterval? { nil }
  public var id: MusicItemID { _missing() }
  public var startTime: TimeInterval? { nil }
}
extension Station {
  public var id: MusicItemID { _missing() }
  public var stationProviderName: String? { nil }
}
extension Track {
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var workName: String? { nil }
}
extension MusicDataRequest.Error {
  public var source: MusicDataRequest.Error.Source? { nil }
}
extension ApplicationMusicPlayer {
  public var transition: MusicPlayer.Transition { get { _simKept(self, "transition") ?? .none } set { _simKeep(self, "transition", newValue) } }
}
extension MusicPlayer.Queue.Entry {
  public var transientItem: (any PlayableMusicItem)? { nil }
}
extension MusicPlayer.Queue.Entry.Item {
  public var id: MusicItemID { _missing() }
  public var playParameters: PlayParameters? { nil }
}
extension MusicCatalogSearchSuggestionsRequest {
  public var typesForTopResults: [any MusicCatalogSearchable.Type] { [] }
}
extension MusicLibrarySectionedRequest {
  public var limit: Int { 0 }
  public var offset: Int { 0 }
}
extension MusicPersonalRecommendation {
  public var types: [any MusicPersonalRecommendationItem.Type] { [] }
}
