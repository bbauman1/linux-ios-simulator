// Names of MusicKit that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation
import FoundationNetworking
import CoreGraphics

func _missing<T>(_ what: String = #function) -> T { fatalError("MusicKit: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("MusicKit: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension Curator { public enum Kind: Sendable {
  case editorial
  case external
} }
extension Playlist.Entry { public enum Item: Sendable {
  case musicVideo(MusicVideo)
  case song(Song)
  public var albumTitle: String? { nil }
  public var artistName: String { "" }
  public var artistURL: URL? { nil }
  public var artwork: Artwork? { nil }
  public var contentRating: ContentRating? { nil }
  public var duration: TimeInterval? { nil }
  public var editorialNotes: EditorialNotes? { nil }
  public var genreNames: [String] { [] }
  public var id: MusicItemID { _missing() }
  public var isrc: String? { nil }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var playParameters: PlayParameters? { nil }
  public var previewAssets: [PreviewAsset]? { nil }
  public var releaseDate: Date? { nil }
  public var title: String { "" }
  public var url: URL? { nil }
} }
extension MusicCatalogSearchRequest {
}
extension MusicCatalogResourceRequest {
}
public protocol AlbumFilter {
  var id: MusicItemID { get }
  var upc: String? { get }
}
extension AlbumFilter {
  public var upc: String? { nil }
}
public protocol ArtistFilter {
  var id: MusicItemID { get }
}
public protocol CuratorFilter {
  var id: MusicItemID { get }
}
public protocol GenreFilter {
  var id: MusicItemID { get }
}
public protocol MusicVideoFilter {
  var id: MusicItemID { get }
  var isrc: String? { get }
}
extension MusicVideoFilter {
  public var isrc: String? { nil }
}
public protocol PlaylistFilter {
  var id: MusicItemID { get }
}
public protocol RadioShowFilter {
  var id: MusicItemID { get }
}
public protocol RecordLabelFilter {
  var id: MusicItemID { get }
}
public protocol SongFilter {
  var id: MusicItemID { get }
  var isrc: String? { get }
}
extension SongFilter {
  public var isrc: String? { nil }
}
public protocol StationFilter {
  var id: MusicItemID { get }
}
public protocol FilterableMusicItem {
  associatedtype FilterType
}
extension MusicDataRequest {
}
extension MusicDataRequest.Error { public enum Source: Sendable {
  case parameter(String)
} }
extension ApplicationMusicPlayer.Queue {
  public convenience init(album: Album, startingAt: Track) { self.init() }
  public convenience init(arrayLiteral: any PlayableMusicItem...) { self.init() }
  public convenience init(playlist: Playlist, startingAt: Playlist.Entry) { self.init() }
}
extension ApplicationMusicPlayer.Queue.Entries {
}
extension MusicPlayer {
}
extension MusicPlayer.Queue {
}
extension MusicPlayer.Queue.Entry {
}
extension MusicPlayer { public enum Transition: Sendable {
  case crossfade(options: MusicPlayer.Transition.CrossfadeOptions)
  case none
  public static var crossfade: MusicPlayer.Transition { .none }
  public static func crossfade(duration: TimeInterval? = nil) -> MusicPlayer.Transition { _idle(); return .none }
} }
extension MusicPlayer.Transition { public struct CrossfadeOptions: @unchecked Sendable {
  public init(duration: TimeInterval? = nil) {  }
  init() {}
} }
extension PlayableMusicItem {
  public var playParameters: PlayParameters? { nil }
}
extension Artwork {
}
public struct ArtworkImage: @unchecked Sendable {
  public init(_ a: Artwork, height: CGFloat) {  }
  public init(_ a: Artwork, width: CGFloat) {  }
  public init(_ a: Artwork, width: CGFloat, height: CGFloat) {  }
  init() {}
}
extension MusicAuthorization {
}
extension MusicSubscription {
}
extension MusicSubscription.Updates { public struct Iterator: @unchecked Sendable {
  init() {}
} }
public struct MusicSubscriptionOffer: @unchecked Sendable {
  init() {}
}
extension MusicSubscriptionOffer { public struct Action: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let subscribe = Action(rawValue: "sdkSubscribe")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension MusicSubscriptionOffer { public struct MessageIdentifier: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: String
  public init(rawValue: String) { self.rawValue = rawValue }
  public static let addMusic = MessageIdentifier(rawValue: "addMusic")
  public static let join = MessageIdentifier(rawValue: "join")
  public static let playMusic = MessageIdentifier(rawValue: "playMusic")
  public init(_ rawValue: String) { self.rawValue = rawValue }
} }
extension MusicSubscriptionOffer { public struct Options: @unchecked Sendable {
  private var _which = ""
  private var _action: MusicSubscriptionOffer.Action?; public var action: MusicSubscriptionOffer.Action { get { _action ?? _missing() } set { _action = newValue } }
  public var affiliateToken: String? = nil
  public var campaignToken: String? = nil
  public var itemID: MusicItemID? = nil
  private var _messageIdentifier: MusicSubscriptionOffer.MessageIdentifier?; public var messageIdentifier: MusicSubscriptionOffer.MessageIdentifier { get { _messageIdentifier ?? _missing() } set { _messageIdentifier = newValue } }
  public static var `default`: MusicSubscriptionOffer.Options { var it = Options(); it._which = "default"; return it }
  public init(action: MusicSubscriptionOffer.Action, messageIdentifier: MusicSubscriptionOffer.MessageIdentifier, itemID: MusicItemID? = nil, affiliateToken: String? = nil, campaignToken: String? = nil) { self.action = action; self.messageIdentifier = messageIdentifier; self.itemID = itemID; self.affiliateToken = affiliateToken; self.campaignToken = campaignToken }
  init() {}
} }
public typealias MusicTokenProvider = DefaultMusicTokenProvider
public protocol MusicDeveloperTokenProvider {
  func developerToken(options: MusicTokenRequestOptions) async throws -> String
}
extension MusicDeveloperTokenProvider {
  public func developerToken(options: MusicTokenRequestOptions) async throws -> String { throw _unavailable() }
}
extension MusicUserTokenProvider {
}
extension MusicTokenRequestOptions {
}
extension MusicItem {
}
extension MusicItemID {
}
extension MusicItemCollection {
}
extension MusicPropertyContainer {
}
open class MusicAttributeProperty: NSObject, @unchecked Sendable {
}
open class AnyMusicProperty: NSObject, @unchecked Sendable {
}
extension MusicLibrary {
  public func edit(_ a: Playlist, name: String? = nil, description: String? = nil, authorDisplayName: String? = nil) async throws -> Playlist { throw _unavailable() }
}
public protocol LibraryAlbumFilter {
  var artistName: String { get }
  var id: MusicItemID { get }
  var isCompilation: Bool? { get }
  var title: String { get }
}
extension LibraryAlbumFilter {
  public var artistName: String { "" }
  public var isCompilation: Bool? { nil }
  public var title: String { "" }
}
public protocol LibraryAlbumSortProperties {
  var artistName: String { get }
  var lastPlayedDate: Date? { get }
  var libraryAddedDate: Date? { get }
  var releaseDate: Date? { get }
  var title: String { get }
  var trackCount: Int { get }
}
extension LibraryAlbumSortProperties {
  public var artistName: String { "" }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var releaseDate: Date? { nil }
  public var title: String { "" }
  public var trackCount: Int { 0 }
}
public protocol LibraryArtistFilter {
  var id: MusicItemID { get }
  var name: String { get }
}
extension LibraryArtistFilter {
  public var name: String { "" }
}
public protocol LibraryArtistSortProperties {
  var albumCount: Int? { get }
  var libraryAddedDate: Date? { get }
  var name: String { get }
}
extension LibraryArtistSortProperties {
  public var albumCount: Int? { nil }
  public var libraryAddedDate: Date? { nil }
  public var name: String { "" }
}
public protocol LibraryGenreFilter {
  var id: MusicItemID { get }
  var name: String { get }
}
extension LibraryGenreFilter {
  public var name: String { "" }
}
public protocol LibraryGenreSortProperties {
  var libraryAddedDate: Date? { get }
  var name: String { get }
}
extension LibraryGenreSortProperties {
  public var libraryAddedDate: Date? { nil }
  public var name: String { "" }
}
public protocol LibraryMusicVideoFilter {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var id: MusicItemID { get }
  var title: String { get }
}
extension LibraryMusicVideoFilter {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var title: String { "" }
}
public protocol LibraryMusicVideoSortProperties {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var duration: TimeInterval? { get }
  var lastPlayedDate: Date? { get }
  var libraryAddedDate: Date? { get }
  var playCount: Int? { get }
  var title: String { get }
  var trackNumber: Int? { get }
}
extension LibraryMusicVideoSortProperties {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var duration: TimeInterval? { nil }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var title: String { "" }
  public var trackNumber: Int? { nil }
}
public protocol LibraryPlaylistEntryFilter {
  var id: MusicItemID { get }
}
public protocol LibraryPlaylistEntrySortProperties {
}
public protocol LibraryPlaylistFilter {
  var id: MusicItemID { get }
  var name: String { get }
}
extension LibraryPlaylistFilter {
  public var name: String { "" }
}
public protocol LibraryPlaylistSortProperties {
  var lastPlayedDate: Date? { get }
  var libraryAddedDate: Date? { get }
  var name: String { get }
}
extension LibraryPlaylistSortProperties {
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var name: String { "" }
}
public protocol LibrarySongFilter {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var composerName: String? { get }
  var id: MusicItemID { get }
  var title: String { get }
}
extension LibrarySongFilter {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var composerName: String? { nil }
  public var title: String { "" }
}
public protocol LibrarySongSortProperties {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var composerName: String? { get }
  var discNumber: Int? { get }
  var duration: TimeInterval? { get }
  var lastPlayedDate: Date? { get }
  var libraryAddedDate: Date? { get }
  var playCount: Int? { get }
  var title: String { get }
  var trackNumber: Int? { get }
}
extension LibrarySongSortProperties {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var composerName: String? { nil }
  public var discNumber: Int? { nil }
  public var duration: TimeInterval? { nil }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var title: String { "" }
  public var trackNumber: Int? { nil }
}
public protocol LibraryTrackFilter {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var id: MusicItemID { get }
  var title: String { get }
}
extension LibraryTrackFilter {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var title: String { "" }
}
public protocol LibraryTrackSortProperties {
  var albumTitle: String? { get }
  var artistName: String? { get }
  var discNumber: Int? { get }
  var duration: TimeInterval? { get }
  var lastPlayedDate: Date? { get }
  var libraryAddedDate: Date? { get }
  var playCount: Int? { get }
  var title: String { get }
  var trackNumber: Int? { get }
}
extension LibraryTrackSortProperties {
  public var albumTitle: String? { nil }
  public var artistName: String? { nil }
  public var discNumber: Int? { nil }
  public var duration: TimeInterval? { nil }
  public var lastPlayedDate: Date? { nil }
  public var libraryAddedDate: Date? { nil }
  public var playCount: Int? { nil }
  public var title: String { "" }
  public var trackNumber: Int? { nil }
}
public protocol MusicCatalogTopLevelResourceRequesting {
}
public protocol MusicLibraryRequestFilterValueEquatable {
}
public protocol MusicLibraryRequestFilterValueMembershipComparable {
}
public protocol MusicPersonalRecommendationItem {
}
public protocol PickableMusicItem {
}
extension MusicCatalogResourceRequestOption {
}
extension MusicCatalogSearchSuggestionsRequest {
}
extension MusicLibraryRequest {
}
extension MusicLibrarySearchRequest {
}
extension MusicLibrarySearchResponse { public enum TopResult: Sendable {
  case album(Album)
  case artist(Artist)
  case musicVideo(MusicVideo)
  case playlist(Playlist)
  case song(Song)
  public var artwork: Artwork? { nil }
  public var id: MusicItemID { _missing() }
  public var title: String { "" }
} }
extension MusicLibrarySectionedRequest {
  public func filterSections(text: String) { _idle() }
}
extension MusicPersonalRecommendationsRequest {
  public init<S>(refreshing: S) {  }
}
extension MusicRecentlyPlayedRequest {
}
public struct TitledSection: @unchecked Sendable {
  private var _id: MusicItemID?; public var id: MusicItemID { get { _id ?? MusicItemID("") } set { _id = newValue } }
  public var title: String = ""
  init() {}
}
