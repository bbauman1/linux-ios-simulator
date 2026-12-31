@_spi(Simulator) import AudioToolbox
import Foundation
import FoundationAdditions
@_exported import AVFoundation
@_exported import UIKit

var isAllowed: Bool { SimulatorMusic.isAllowed }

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
  static let library = SimulatorMusic.songs.map { song in
    var values: [String: Any] = [MPMediaItemPropertyPersistentID: song.id, MPMediaItemPropertyMediaType: NSNumber(value: MPMediaType.music.rawValue), MPMediaItemPropertyTitle: song.title, MPMediaItemPropertyPlaybackDuration: song.duration, MPMediaItemPropertyAssetURL: song.url, MPMediaItemPropertyIsCloudItem: false,
      MPMediaItemPropertyAlbumPersistentID: song.albumID, MPMediaItemPropertyArtistPersistentID: song.artistID, MPMediaItemPropertyAlbumTrackNumber: song.track, MPMediaItemPropertyAlbumTrackCount: song.tracks, MPMediaItemPropertyDiscNumber: song.disc, MPMediaItemPropertyDiscCount: song.discs, MPMediaItemPropertyIsCompilation: song.isCompilation, MPMediaItemPropertyDateAdded: song.added]
    for (key, value) in [(MPMediaItemPropertyArtist, song.artist), (MPMediaItemPropertyAlbumTitle, song.album), (MPMediaItemPropertyAlbumArtist, song.albumArtist), (MPMediaItemPropertyGenre, song.genre), (MPMediaItemPropertyComposer, song.composer), (MPMediaItemPropertyLyrics, song.lyrics)] { if let value { values[key] = value } }
    if let year = song.year { values[MPMediaItemPropertyReleaseDate] = Calendar(identifier: .gregorian).date(from: DateComponents(year: year)) }
    let item = MPMediaItem(values: values); item.song = song; return item
  }
  fileprivate(set) var song: SimulatorSong?
  private var cover: MPMediaItemArtwork?
  open override func value(forProperty property: String) -> Any? { property == MPMediaItemPropertyArtwork ? artwork : super.value(forProperty: property) }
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
  open var artwork: MPMediaItemArtwork? {
    if cover == nil, let song, let file = SimulatorMusic.cover(song), let image = UIImage(contentsOfFile: file.path) { cover = MPMediaItemArtwork(image: image) }
    return cover ?? values[MPMediaItemPropertyArtwork] as? MPMediaItemArtwork
  }
  open var isExplicitItem: Bool { values[MPMediaItemPropertyIsExplicit] as? Bool ?? false }
  open var isCloudItem: Bool { values[MPMediaItemPropertyIsCloudItem] as? Bool ?? true }
  open var lyrics: String? { values[MPMediaItemPropertyLyrics] as? String }
  open var releaseDate: Date? { values[MPMediaItemPropertyReleaseDate] as? Date }
  open var assetURL: URL? { values[MPMediaItemPropertyAssetURL] as? URL }
  open var albumTrackCount: Int { values[MPMediaItemPropertyAlbumTrackCount] as? Int ?? 0 }
  open var discCount: Int { values[MPMediaItemPropertyDiscCount] as? Int ?? 0 }
  open var isCompilation: Bool { values[MPMediaItemPropertyIsCompilation] as? Bool ?? false }
  open var hasProtectedAsset: Bool { false }
  open var playCount: Int { 0 }
  open var skipCount: Int { 0 }
  open var rating: Int { 0 }
  open var lastPlayedDate: Date? { nil }
  open var dateAdded: Date { values[MPMediaItemPropertyDateAdded] as? Date ?? .distantPast }
  open var albumPersistentID: MPMediaEntityPersistentID { values[MPMediaItemPropertyAlbumPersistentID] as? UInt64 ?? 0 }
  open var artistPersistentID: MPMediaEntityPersistentID { values[MPMediaItemPropertyArtistPersistentID] as? UInt64 ?? 0 }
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
  init(_ items: [MPMediaItem], id: UInt64) { self.items = items; super.init(values: [MPMediaItemPropertyPersistentID: id]) }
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
  func fits(_ item: MPMediaItem) -> Bool {
    let have = item.value(forProperty: property)
    if property == MPMediaItemPropertyMediaType { let mask = (value as? MPMediaType)?.rawValue ?? (value as? NSNumber)?.uintValue ?? (value as? UInt) ?? (value as? Int).map(UInt.init(bitPattern:)) ?? 0; return item.mediaType.rawValue & mask != 0 }
    if let have = have as? String, let value = value as? String { return comparisonType == .contains ? have.localizedCaseInsensitiveContains(value) : have.caseInsensitiveCompare(value) == .orderedSame }
    func number(_ any: Any?) -> NSNumber? {
      switch any { case let n as NSNumber: n; case let n as UInt64: NSNumber(value: n); case let n as Int: NSNumber(value: n); case let n as Bool: NSNumber(value: n); case let n as Double: NSNumber(value: n); default: nil }
    }
    if let have = number(have) { return number(value).map { $0 == have } ?? false }
    return (have as? NSObject).map { $0.isEqual(value) } ?? (value == nil)
  }
}
/// Finds nil without access.
open class MPMediaQuery: NSObject, @unchecked Sendable {
  open var filterPredicates: Set<MPMediaPredicate>?, groupingType: MPMediaGrouping
  public init(filterPredicates: Set<MPMediaPredicate>? = nil) { self.filterPredicates = filterPredicates; groupingType = .title }
  private convenience init(_ grouping: MPMediaGrouping) { self.init(filterPredicates: []); groupingType = grouping }
  open func addFilterPredicate(_ predicate: MPMediaPredicate) { filterPredicates = (filterPredicates ?? []).union([predicate]) }
  open func removeFilterPredicate(_ predicate: MPMediaPredicate) { filterPredicates?.remove(predicate) }
  open var items: [MPMediaItem]? {
    guard MPMediaLibrary.authorizationStatus() == .authorized else { return nil }
    let wanted = (filterPredicates ?? []).compactMap { $0 as? MPMediaPropertyPredicate }; return MPMediaItem.library.filter { (item: MPMediaItem) -> Bool in wanted.allSatisfy { (one: MPMediaPropertyPredicate) -> Bool in one.fits(item) } }
  }
  /// Albums and others by their names, with the songs of an album in its order.
  open var collections: [MPMediaItemCollection]? {
    guard let items else { return nil }
    func before(_ a: MPMediaItem, _ b: MPMediaItem) -> Bool { (a.albumTitle ?? "", a.discNumber, a.albumTrackNumber) < (b.albumTitle ?? "", b.discNumber, b.albumTrackNumber) }
    func group(_ key: (MPMediaItem) -> (id: UInt64, name: String)?) -> [MPMediaItemCollection] {
      var names: [UInt64: String] = [:], members: [UInt64: [MPMediaItem]] = [:]
      for item in items { if let found = key(item) { names[found.id] = names[found.id] ?? found.name; members[found.id, default: []].append(item) } }
      let order: [UInt64] = names.keys.sorted { a, b in (names[a]!.lowercased(), a) < (names[b]!.lowercased(), b) }
      return order.map { id in MPMediaItemCollection(members[id]!.sorted(by: before), id: id) }
    }
    func name(_ text: String?) -> (id: UInt64, name: String)? { text.map { (UInt64(bitPattern: Int64($0.utf8.reduce(5381) { ($0 &* 33) ^ Int($1) })) & UInt64(Int64.max), $0) } }
    switch groupingType {
    case .title: return items.map { MPMediaItemCollection([$0], id: $0.persistentID) }
    case .album: return group { item in item.albumTitle.map { (item.albumPersistentID, $0) } }
    case .artist: return group { item in item.artist.map { (item.artistPersistentID, $0) } }
    case .albumArtist: return group { name($0.albumArtist) }
    case .composer: return group { name($0.composer) }
    case .genre: return group { name($0.genre) }
    case .playlist, .podcastTitle: return []
    }
  }
  open class func albums() -> MPMediaQuery { .init(.album) }
  open class func artists() -> MPMediaQuery { .init(.artist) }
  open class func songs() -> MPMediaQuery { .init(.title) }
  open class func playlists() -> MPMediaQuery { .init(.playlist) }
  private class func only(_ grouping: MPMediaGrouping, _ value: Any, _ property: String) -> MPMediaQuery { let query = MPMediaQuery(grouping); query.addFilterPredicate(MPMediaPropertyPredicate(value: value, forProperty: property)); return query }
  open class func podcasts() -> MPMediaQuery { only(.podcastTitle, MPMediaType.podcast.rawValue, MPMediaItemPropertyMediaType) }
  open class func audiobooks() -> MPMediaQuery { only(.title, MPMediaType.audioBook.rawValue, MPMediaItemPropertyMediaType) }
  open class func compilations() -> MPMediaQuery { only(.album, true, MPMediaItemPropertyIsCompilation) }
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
  private static let shared = MPMediaLibrary()
  open class func `default`() -> MPMediaLibrary { shared }
  open var lastModifiedDate: Date { .distantPast }
  open func beginGeneratingLibraryChangeNotifications() {}
  open func endGeneratingLibraryChangeNotifications() {}
  open class func authorizationStatus() -> MPMediaLibraryAuthorizationStatus { switch SimulatorMusic.access { case .notAsked: .notDetermined; case .refused: .denied; case .allowed: .authorized } }
  @preconcurrency open class func requestAuthorization(_ handler: @escaping @Sendable (MPMediaLibraryAuthorizationStatus) -> Void) {
    SimulatorMusic.ask({ simulatorAsk(forAccessTo: "music", purposes: ["NSAppleMusicUsageDescription"], title: "“\(simulatorAppName)” Would Like to Access Apple Music, Your Music and Video Activity, and Your Media Library", answer: $0) }) { _ in DispatchQueue.global().async { handler(authorizationStatus()) } }
  }
  open class func requestAuthorization() async -> MPMediaLibraryAuthorizationStatus { await withCheckedContinuation { done in requestAuthorization { done.resume(returning: $0) } } }
  open func addItem(withProductID productID: String) async throws -> [MPMediaEntity] { throw MPError(.cloudServiceCapabilityMissing) }
  @preconcurrency open func addItem(withProductID productID: String, completionHandler: (@Sendable ([MPMediaEntity], (any Error)?) -> Void)? = nil) { completionHandler?([], MPError(.cloudServiceCapabilityMissing)) }
}
