import Foundation
@_exported import UIKit

// The music library is empty and access to it is denied. SIM_MUSIC=authorized grants the access; the library stays empty.

let isAllowed = ProcessInfo.processInfo.environment["SIM_MUSIC"] == "authorized"

public typealias MPMediaEntityPersistentID = UInt64
public struct MPMediaType: OptionSet, Sendable { public let rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let music = Self(rawValue: 1), podcast = Self(rawValue: 2), audioBook = Self(rawValue: 4), audioITunesU = Self(rawValue: 8), anyAudio = Self(rawValue: 0xff), movie = Self(rawValue: 0x100), tvShow = Self(rawValue: 0x200), musicVideo = Self(rawValue: 0x800), anyVideo = Self(rawValue: 0xff00), any = Self(rawValue: ~0) }

public let MPMediaItemPropertyPersistentID = "persistentID", MPMediaItemPropertyMediaType = "mediaType", MPMediaItemPropertyTitle = "title", MPMediaItemPropertyAlbumTitle = "albumTitle", MPMediaItemPropertyAlbumPersistentID = "albumPID"
public let MPMediaItemPropertyArtist = "artist", MPMediaItemPropertyArtistPersistentID = "artistPID", MPMediaItemPropertyAlbumArtist = "albumArtist", MPMediaItemPropertyGenre = "genre", MPMediaItemPropertyComposer = "composer"
public let MPMediaItemPropertyPlaybackDuration = "playbackDuration", MPMediaItemPropertyAlbumTrackNumber = "albumTrackNumber", MPMediaItemPropertyAlbumTrackCount = "albumTrackCount", MPMediaItemPropertyDiscNumber = "discNumber", MPMediaItemPropertyDiscCount = "discCount"
public let MPMediaItemPropertyArtwork = "artwork", MPMediaItemPropertyIsExplicit = "isExplicit", MPMediaItemPropertyLyrics = "lyrics", MPMediaItemPropertyIsCompilation = "isCompilation", MPMediaItemPropertyReleaseDate = "releaseDate", MPMediaItemPropertyAssetURL = "assetURL", MPMediaItemPropertyIsCloudItem = "isCloudItem"
public let MPMediaItemPropertyPlayCount = "playCount", MPMediaItemPropertySkipCount = "skipCount", MPMediaItemPropertyRating = "rating", MPMediaItemPropertyLastPlayedDate = "lastPlayedDate", MPMediaItemPropertyDateAdded = "dateAdded", MPMediaItemPropertyBookmarkTime = "bookmarkTime", MPMediaItemPropertyPlaybackStoreID = "playbackStoreID"
public let MPMediaPlaylistPropertyName = "name", MPMediaPlaylistPropertyPersistentID = "playlistPersistentID"

open class MPMediaEntity: NSObject, @unchecked Sendable {
  let values: [String: Any]
  init(values: [String: Any] = [:]) { self.values = values }
  open func value(forProperty property: String) -> Any? { values[property] }
  open var persistentID: MPMediaEntityPersistentID { values[MPMediaItemPropertyPersistentID] as? UInt64 ?? 0 }
  open class func canFilter(byProperty property: String) -> Bool { true }
}
open class MPMediaItem: MPMediaEntity, @unchecked Sendable {
  open var mediaType: MPMediaType { .music }
  open var title: String? { values[MPMediaItemPropertyTitle] as? String }
  open var albumTitle: String? { values[MPMediaItemPropertyAlbumTitle] as? String }
  open var artist: String? { values[MPMediaItemPropertyArtist] as? String }
  open var albumArtist: String? { values[MPMediaItemPropertyAlbumArtist] as? String }
  open var genre: String? { values[MPMediaItemPropertyGenre] as? String }
  open var composer: String? { values[MPMediaItemPropertyComposer] as? String }
  open var playbackDuration: TimeInterval { values[MPMediaItemPropertyPlaybackDuration] as? Double ?? 0 }
  open var albumTrackNumber: Int { values[MPMediaItemPropertyAlbumTrackNumber] as? Int ?? 0 }
  open var discNumber: Int { values[MPMediaItemPropertyDiscNumber] as? Int ?? 0 }
  open var artwork: MPMediaItemArtwork? { values[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork }
  open var isExplicitItem: Bool { values[MPMediaItemPropertyIsExplicit] as? Bool ?? false }
  open var isCloudItem: Bool { true }
  open var lyrics: String? { nil }
  open var releaseDate: Date? { nil }
  open var assetURL: URL? { nil }
  open var playCount: Int { 0 }
  open var skipCount: Int { 0 }
  open var rating: Int { 0 }
  open var lastPlayedDate: Date? { nil }
  open var dateAdded: Date { .distantPast }
  open var albumPersistentID: MPMediaEntityPersistentID { 0 }
  open var artistPersistentID: MPMediaEntityPersistentID { 0 }
  open var playbackStoreID: String { values[MPMediaItemPropertyPlaybackStoreID] as? String ?? "" }
}
open class MPMediaItemArtwork: NSObject, @unchecked Sendable {
  public let bounds: CGRect
  private let make: (CGSize) -> UIImage
  public convenience init(image: UIImage) { self.init(boundsSize: image.size) { _ in image } }
  public init(boundsSize: CGSize, requestHandler: @escaping (CGSize) -> UIImage) { bounds = CGRect(origin: .zero, size: boundsSize); make = requestHandler }
  open func image(at size: CGSize) -> UIImage? { make(size) }
}
open class MPMediaItemCollection: MPMediaEntity, @unchecked Sendable {
  public let items: [MPMediaItem]
  public init(items: [MPMediaItem]) { self.items = items; super.init() }
  open var count: Int { items.count }
  open var representativeItem: MPMediaItem? { items.first }
  open var mediaTypes: MPMediaType { .music }
}
open class MPMediaPlaylist: MPMediaItemCollection, @unchecked Sendable { open var name: String? { nil } }

public enum MPMediaGrouping: Int, Sendable { case title, album, artist, albumArtist, composer, genre, playlist, podcastTitle }
public enum MPMediaPredicateComparison: Int, Sendable { case equalTo, contains }
open class MPMediaPredicate: NSObject, @unchecked Sendable {}
open class MPMediaPropertyPredicate: MPMediaPredicate, @unchecked Sendable {
  public let property: String, value: Any?, comparisonType: MPMediaPredicateComparison
  public init(value: Any?, forProperty property: String, comparisonType: MPMediaPredicateComparison = .equalTo) { self.value = value; self.property = property; self.comparisonType = comparisonType }
}
/// Finds nothing: nil without access, and an empty list with it.
open class MPMediaQuery: NSObject, @unchecked Sendable {
  open var filterPredicates: Set<MPMediaPredicate>?, groupingType: MPMediaGrouping
  public init(filterPredicates: Set<MPMediaPredicate>? = nil) { self.filterPredicates = filterPredicates; groupingType = .title }
  private convenience init(_ grouping: MPMediaGrouping) { self.init(filterPredicates: []); groupingType = grouping }
  open func addFilterPredicate(_ predicate: MPMediaPredicate) { filterPredicates = (filterPredicates ?? []).union([predicate]) }
  open func removeFilterPredicate(_ predicate: MPMediaPredicate) { filterPredicates?.remove(predicate) }
  open var items: [MPMediaItem]? { MPMediaLibrary.authorizationStatus() == .authorized ? [] : nil }
  open var collections: [MPMediaItemCollection]? { MPMediaLibrary.authorizationStatus() == .authorized ? [] : nil }
  open class func albums() -> MPMediaQuery { .init(.album) }
  open class func artists() -> MPMediaQuery { .init(.artist) }
  open class func songs() -> MPMediaQuery { .init(.title) }
  open class func playlists() -> MPMediaQuery { .init(.playlist) }
  open class func podcasts() -> MPMediaQuery { .init(.podcastTitle) }
  open class func audiobooks() -> MPMediaQuery { .init(.title) }
  open class func compilations() -> MPMediaQuery { .init(.album) }
  open class func composers() -> MPMediaQuery { .init(.composer) }
  open class func genres() -> MPMediaQuery { .init(.genre) }
}
public enum MPMediaLibraryAuthorizationStatus: Int, Sendable { case notDetermined, denied, restricted, authorized }
public let MPErrorDomain = "MPErrorDomain"
public struct MPError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case unknown, permissionDenied, cloudServiceCapabilityMissing, networkConnectionFailed, notFound, notSupported, cancelled, requestTimedOut }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { MPErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let unknown = Code.unknown, permissionDenied = Code.permissionDenied, notFound = Code.notFound, notSupported = Code.notSupported, cancelled = Code.cancelled
}
extension NSNotification.Name { public static let MPMediaLibraryDidChange = Self("MPMediaLibraryDidChangeNotification") }
open class MPMediaLibrary: NSObject, @unchecked Sendable {
  private static let shared = MPMediaLibrary(), lock = NSLock()
  nonisolated(unsafe) private static var status = isAllowed ? MPMediaLibraryAuthorizationStatus.authorized : .notDetermined
  open class func `default`() -> MPMediaLibrary { shared }
  open var lastModifiedDate: Date { .distantPast }
  open func beginGeneratingLibraryChangeNotifications() {}
  open func endGeneratingLibraryChangeNotifications() {}
  open class func authorizationStatus() -> MPMediaLibraryAuthorizationStatus { lock.withLock { status } }
  open class func requestAuthorization(_ handler: @escaping @Sendable (MPMediaLibraryAuthorizationStatus) -> Void) { let answer = ask(); DispatchQueue.global().async { handler(answer) } }
  open class func requestAuthorization() async -> MPMediaLibraryAuthorizationStatus { ask() }
  private class func ask() -> MPMediaLibraryAuthorizationStatus { lock.withLock { if status == .notDetermined { status = .denied }; return status } }
  open func addItem(withProductID productID: String) async throws -> [MPMediaEntity] { throw MPError(.cloudServiceCapabilityMissing) }
  open func addItem(withProductID productID: String, completionHandler: (@Sendable ([MPMediaEntity], (any Error)?) -> Void)? = nil) { completionHandler?([], MPError(.cloudServiceCapabilityMissing)) }
}
