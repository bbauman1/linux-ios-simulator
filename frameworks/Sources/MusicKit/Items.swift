import Foundation

// The items of Apple Music. A property is nil when the JSON leaves it out.

extension _MusicResource {
  func list<Value: _MusicValue>(_ attribute: String) -> [Value]? {
    guard case .array(let values)? = self[attribute] else { return nil }
    return values.map(Value.init(_json:))
  }
}

public struct Song: _MusicResource, MusicPropertyContainer, PlayableMusicItem {
  public static let _types = ["songs", "library-songs"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var title: String { self["name"]?.string ?? "" }
  public var artistName: String { self["artistName"]?.string ?? "" }
  public var albumTitle: String? { self["albumName"]?.string }
  public var artistURL: URL? { self["artistUrl"]?.url }
  public var artwork: Artwork? { value("artwork") }
  public var attribution: String? { self["attribution"]?.string }
  public var audioVariants: [AudioVariant]? { self["audioVariants"]?.strings?.compactMap(AudioVariant.init) }
  public var composerName: String? { self["composerName"]?.string }
  public var contentRating: ContentRating? { self["contentRating"]?.string.flatMap(ContentRating.init) }
  public var discNumber: Int? { self["discNumber"]?.int }
  public var duration: TimeInterval? { self["durationInMillis"]?.double.map { $0 / 1000 } }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var genreNames: [String] { self["genreNames"]?.strings ?? [] }
  public var isAppleDigitalMaster: Bool? { self["isAppleDigitalMaster"]?.bool }
  public var isrc: String? { self["isrc"]?.string }
  public var lastPlayedDate: Date? { self["lastPlayedDate"]?.date }
  public var libraryAddedDate: Date? { self["dateAdded"]?.date }
  public var movementCount: Int? { self["movementCount"]?.int }
  public var movementName: String? { self["movementName"]?.string }
  public var movementNumber: Int? { self["movementNumber"]?.int }
  public var playCount: Int? { self["playCount"]?.int }
  public var playParameters: PlayParameters? { value("playParams") }
  public var previewAssets: [PreviewAsset]? { list("previews") }
  public var releaseDate: Date? { self["releaseDate"]?.date }
  public var trackNumber: Int? { self["trackNumber"]?.int }
  public var url: URL? { self["url"]?.url }
  public var workName: String? { self["workName"]?.string }
  public var hasLyrics: Bool { self["hasLyrics"]?.bool ?? false }
  public var albums: MusicItemCollection<Album>? { related("albums") }
  public var artists: MusicItemCollection<Artist>? { related("artists") }
  public var composers: MusicItemCollection<Artist>? { related("composers") }
  public var genres: MusicItemCollection<Genre>? { related("genres") }
  public var musicVideos: MusicItemCollection<MusicVideo>? { related("music-videos") }
  public var station: Station? { (related("station") as MusicItemCollection<Station>?)?.first }
}
extension PartialMusicAsyncProperty where Root == Song {
  public static var station: MusicRelationshipProperty<Song, Station> { .init("station", .relationship) }
  public static var albums: MusicRelationshipProperty<Song, Album> { .init("albums", .relationship) }
  public static var artists: MusicRelationshipProperty<Song, Artist> { .init("artists", .relationship) }
  public static var composers: MusicRelationshipProperty<Song, Artist> { .init("composers", .relationship) }
  public static var genres: MusicRelationshipProperty<Song, Genre> { .init("genres", .relationship) }
  public static var musicVideos: MusicRelationshipProperty<Song, MusicVideo> { .init("music-videos", .relationship) }
  public static var audioVariants: MusicExtendedAttributeProperty<Song, [AudioVariant]> { .init("audioVariants", .extension) }
  public static var artistURL: MusicExtendedAttributeProperty<Song, URL> { .init("artistUrl", .extension) }
}

public struct Album: _MusicResource, MusicPropertyContainer, PlayableMusicItem {
  public static let _types = ["albums", "library-albums"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var title: String { self["name"]?.string ?? "" }
  public var artistName: String { self["artistName"]?.string ?? "" }
  public var artistURL: URL? { self["artistUrl"]?.url }
  public var artwork: Artwork? { value("artwork") }
  public var audioVariants: [AudioVariant]? { self["audioVariants"]?.strings?.compactMap(AudioVariant.init) }
  public var contentRating: ContentRating? { self["contentRating"]?.string.flatMap(ContentRating.init) }
  public var copyright: String? { self["copyright"]?.string }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var genreNames: [String] { self["genreNames"]?.strings ?? [] }
  public var isAppleDigitalMaster: Bool? { self["isAppleDigitalMaster"]?.bool }
  public var isCompilation: Bool? { self["isCompilation"]?.bool }
  public var isComplete: Bool? { self["isComplete"]?.bool }
  public var isSingle: Bool? { self["isSingle"]?.bool }
  public var lastPlayedDate: Date? { self["lastPlayedDate"]?.date }
  public var libraryAddedDate: Date? { self["dateAdded"]?.date }
  public var playParameters: PlayParameters? { value("playParams") }
  public var recordLabelName: String? { self["recordLabel"]?.string }
  public var releaseDate: Date? { self["releaseDate"]?.date }
  public var upc: String? { self["upc"]?.string }
  public var url: URL? { self["url"]?.url }
  public var trackCount: Int { self["trackCount"]?.int ?? 0 }
  public var artists: MusicItemCollection<Artist>? { related("artists") }
  public var genres: MusicItemCollection<Genre>? { related("genres") }
  public var tracks: MusicItemCollection<Track>? { related("tracks") }
  public var recordLabels: MusicItemCollection<RecordLabel>? { related("record-labels") }
  public var appearsOn: MusicItemCollection<Playlist>? { related("appears-on", view: true) }
  public var otherVersions: MusicItemCollection<Album>? { related("other-versions", view: true) }
  public var relatedAlbums: MusicItemCollection<Album>? { related("related-albums", view: true) }
  public var relatedVideos: MusicItemCollection<MusicVideo>? { related("related-videos", view: true) }
}
extension PartialMusicAsyncProperty where Root == Album {
  public static var artists: MusicRelationshipProperty<Album, Artist> { .init("artists", .relationship) }
  public static var genres: MusicRelationshipProperty<Album, Genre> { .init("genres", .relationship) }
  public static var tracks: MusicRelationshipProperty<Album, Track> { .init("tracks", .relationship) }
  public static var recordLabels: MusicRelationshipProperty<Album, RecordLabel> { .init("record-labels", .relationship) }
  public static var appearsOn: MusicRelationshipProperty<Album, Playlist> { .init("appears-on", .view) }
  public static var otherVersions: MusicRelationshipProperty<Album, Album> { .init("other-versions", .view) }
  public static var relatedAlbums: MusicRelationshipProperty<Album, Album> { .init("related-albums", .view) }
  public static var relatedVideos: MusicRelationshipProperty<Album, MusicVideo> { .init("related-videos", .view) }
  public static var audioVariants: MusicExtendedAttributeProperty<Album, [AudioVariant]> { .init("audioVariants", .extension) }
  public static var artistURL: MusicExtendedAttributeProperty<Album, URL> { .init("artistUrl", .extension) }
}

public struct Artist: _MusicResource, MusicPropertyContainer {
  public static let _types = ["artists", "library-artists"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var artwork: Artwork? { value("artwork") }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var genreNames: [String]? { self["genreNames"]?.strings }
  public var libraryAddedDate: Date? { self["dateAdded"]?.date }
  public var url: URL? { self["url"]?.url }
  public var latestRelease: Album? { (related("latest-release", view: true) as MusicItemCollection<Album>?)?.first }
  public var albums: MusicItemCollection<Album>? { related("albums") }
  public var genres: MusicItemCollection<Genre>? { related("genres") }
  public var musicVideos: MusicItemCollection<MusicVideo>? { related("music-videos") }
  public var playlists: MusicItemCollection<Playlist>? { related("playlists") }
  public var appearsOnAlbums: MusicItemCollection<Album>? { related("appears-on-albums", view: true) }
  public var compilationAlbums: MusicItemCollection<Album>? { related("compilation-albums", view: true) }
  public var featuredAlbums: MusicItemCollection<Album>? { related("featured-albums", view: true) }
  public var featuredPlaylists: MusicItemCollection<Playlist>? { related("featured-playlists", view: true) }
  public var fullAlbums: MusicItemCollection<Album>? { related("full-albums", view: true) }
  public var liveAlbums: MusicItemCollection<Album>? { related("live-albums", view: true) }
  public var similarArtists: MusicItemCollection<Artist>? { related("similar-artists", view: true) }
  public var singles: MusicItemCollection<Album>? { related("singles", view: true) }
  public var topMusicVideos: MusicItemCollection<MusicVideo>? { related("top-music-videos", view: true) }
  public var topSongs: MusicItemCollection<Song>? { related("top-songs", view: true) }
  public var station: Station? { (related("station") as MusicItemCollection<Station>?)?.first }
}
extension PartialMusicAsyncProperty where Root == Artist {
  public static var station: MusicRelationshipProperty<Artist, Station> { .init("station", .relationship) }
  public static var albums: MusicRelationshipProperty<Artist, Album> { .init("albums", .relationship) }
  public static var genres: MusicRelationshipProperty<Artist, Genre> { .init("genres", .relationship) }
  public static var musicVideos: MusicRelationshipProperty<Artist, MusicVideo> { .init("music-videos", .relationship) }
  public static var playlists: MusicRelationshipProperty<Artist, Playlist> { .init("playlists", .relationship) }
  public static var appearsOnAlbums: MusicRelationshipProperty<Artist, Album> { .init("appears-on-albums", .view) }
  public static var compilationAlbums: MusicRelationshipProperty<Artist, Album> { .init("compilation-albums", .view) }
  public static var featuredAlbums: MusicRelationshipProperty<Artist, Album> { .init("featured-albums", .view) }
  public static var featuredPlaylists: MusicRelationshipProperty<Artist, Playlist> { .init("featured-playlists", .view) }
  public static var fullAlbums: MusicRelationshipProperty<Artist, Album> { .init("full-albums", .view) }
  public static var liveAlbums: MusicRelationshipProperty<Artist, Album> { .init("live-albums", .view) }
  public static var similarArtists: MusicRelationshipProperty<Artist, Artist> { .init("similar-artists", .view) }
  public static var singles: MusicRelationshipProperty<Artist, Album> { .init("singles", .view) }
  public static var topMusicVideos: MusicRelationshipProperty<Artist, MusicVideo> { .init("top-music-videos", .view) }
  public static var topSongs: MusicRelationshipProperty<Artist, Song> { .init("top-songs", .view) }
  public static var latestRelease: MusicRelationshipProperty<Artist, Album> { .init("latest-release", .view) }
}

public struct Playlist: _MusicResource, MusicPropertyContainer, PlayableMusicItem {
  public static let _types = ["playlists", "library-playlists"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var artwork: Artwork? { value("artwork") }
  public var curatorName: String? { self["curatorName"]?.string }
  public var hasCollaboration: Bool? { self["hasCollaboration"]?.bool }
  public var isChart: Bool? { self["isChart"]?.bool }
  public var lastModifiedDate: Date? { self["lastModifiedDate"]?.date }
  public var lastPlayedDate: Date? { self["lastPlayedDate"]?.date }
  public var libraryAddedDate: Date? { self["dateAdded"]?.date }
  public var playParameters: PlayParameters? { value("playParams") }
  public var url: URL? { self["url"]?.url }
  public enum Kind: String, Codable, Hashable, Sendable { case editorial, external, personalMix = "personal-mix", replay, userShared = "user-shared" }
  public var kind: Kind? { self["playlistType"]?.string.flatMap(Kind.init) }
  public var standardDescription: String? { self["description"]?["standard"]?.string }
  public var shortDescription: String? { self["description"]?["short"]?.string }
  /// The tracks with a place in the playlist, so one song can be in it twice.
  public var entries: MusicItemCollection<Entry>? { tracks.map { MusicItemCollection($0.enumerated().map { Entry(id: MusicItemID("\(id).\($0.offset)"), item: $0.element) }) } }
  public struct Entry: MusicItem, Identifiable, Hashable, Sendable, Codable {
    public let id: MusicItemID, item: Track
    public var title: String { item.title }
    public var artistName: String { item.artistName }
    public var albumTitle: String? { item.albumTitle }
    public var artwork: Artwork? { item.artwork }
    public var duration: TimeInterval? { item.duration }
  }
  public var tracks: MusicItemCollection<Track>? { related("tracks") }
  public var featuredArtists: MusicItemCollection<Artist>? { related("featured-artists") }
  public var moreByCurator: MusicItemCollection<Playlist>? { related("more-by-curator", view: true) }
}
extension PartialMusicAsyncProperty where Root == Playlist {
  public static var tracks: MusicRelationshipProperty<Playlist, Track> { .init("tracks", .relationship) }
  public static var featuredArtists: MusicRelationshipProperty<Playlist, Artist> { .init("featured-artists", .relationship) }
  public static var moreByCurator: MusicRelationshipProperty<Playlist, Playlist> { .init("more-by-curator", .view) }
  public static var entries: MusicRelationshipProperty<Playlist, Track> { .init("tracks", .relationship) }
}

public struct MusicVideo: _MusicResource, MusicPropertyContainer, PlayableMusicItem {
  public static let _types = ["music-videos", "library-music-videos"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var title: String { self["name"]?.string ?? "" }
  public var artistName: String { self["artistName"]?.string ?? "" }
  public var albumTitle: String? { self["albumName"]?.string }
  public var artistURL: URL? { self["artistUrl"]?.url }
  public var artwork: Artwork? { value("artwork") }
  public var contentRating: ContentRating? { self["contentRating"]?.string.flatMap(ContentRating.init) }
  public var duration: TimeInterval? { self["durationInMillis"]?.double.map { $0 / 1000 } }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var genreNames: [String] { self["genreNames"]?.strings ?? [] }
  public var has4K: Bool? { self["has4K"]?.bool }
  public var hasHDR: Bool? { self["hasHDR"]?.bool }
  public var isrc: String? { self["isrc"]?.string }
  public var playParameters: PlayParameters? { value("playParams") }
  public var previewAssets: [PreviewAsset]? { list("previews") }
  public var releaseDate: Date? { self["releaseDate"]?.date }
  public var trackNumber: Int? { self["trackNumber"]?.int }
  public var url: URL? { self["url"]?.url }
  public var albums: MusicItemCollection<Album>? { related("albums") }
  public var artists: MusicItemCollection<Artist>? { related("artists") }
  public var genres: MusicItemCollection<Genre>? { related("genres") }
  public var songs: MusicItemCollection<Song>? { related("songs") }
}
extension PartialMusicAsyncProperty where Root == MusicVideo {
  public static var albums: MusicRelationshipProperty<MusicVideo, Album> { .init("albums", .relationship) }
  public static var artists: MusicRelationshipProperty<MusicVideo, Artist> { .init("artists", .relationship) }
  public static var genres: MusicRelationshipProperty<MusicVideo, Genre> { .init("genres", .relationship) }
  public static var songs: MusicRelationshipProperty<MusicVideo, Song> { .init("songs", .relationship) }
}

public struct Genre: _MusicResource {
  public static let _types = ["genres"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var parent: Genre? { self["parentId"]?.string.map { Genre(_json: .object(["id": .string($0), "type": .string("genres"), "attributes": .object(["name": self["parentName"] ?? .null])])) } }
}

public struct Station: _MusicResource, PlayableMusicItem {
  public static let _types = ["stations"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var artwork: Artwork? { value("artwork") }
  public var contentRating: ContentRating? { self["contentRating"]?.string.flatMap(ContentRating.init) }
  public var duration: TimeInterval? { self["durationInMillis"]?.double.map { $0 / 1000 } }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var episodeNumber: String? { self["episodeNumber"]?.string }
  public var playParameters: PlayParameters? { value("playParams") }
  public var url: URL? { self["url"]?.url }
  public var isLive: Bool { self["isLive"]?.bool ?? false }
}

public struct RecordLabel: _MusicResource, MusicPropertyContainer {
  public static let _types = ["record-labels"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var artwork: Artwork? { value("artwork") }
  public var url: URL? { self["url"]?.url }
  public var latestReleases: MusicItemCollection<Album>? { related("latest-releases", view: true) }
  public var topReleases: MusicItemCollection<Album>? { related("top-releases", view: true) }
}
extension PartialMusicAsyncProperty where Root == RecordLabel {
  public static var latestReleases: MusicRelationshipProperty<RecordLabel, Album> { .init("latest-releases", .view) }
  public static var topReleases: MusicRelationshipProperty<RecordLabel, Album> { .init("top-releases", .view) }
}

public struct Curator: _MusicResource, MusicPropertyContainer {
  public static let _types = ["curators", "apple-curators"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }

  public var name: String { self["name"]?.string ?? "" }
  public var artwork: Artwork? { value("artwork") }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var url: URL? { self["url"]?.url }
  public var playlists: MusicItemCollection<Playlist>? { related("playlists") }
}
extension PartialMusicAsyncProperty where Root == Curator {
  public static var playlists: MusicRelationshipProperty<Curator, Playlist> { .init("playlists", .relationship) }
}

/// What an album or a playlist holds.
public enum Track: MusicItem, PlayableMusicItem, Codable, Hashable, Identifiable, Sendable {
  case song(Song), musicVideo(MusicVideo)
  public init(from decoder: any Decoder) throws {
    if let song = try? Song(from: decoder) { self = .song(song) } else { self = .musicVideo(try MusicVideo(from: decoder)) }
  }
  public func encode(to encoder: any Encoder) throws { switch self { case .song(let item): try item.encode(to: encoder); case .musicVideo(let item): try item.encode(to: encoder) } }
  public var id: MusicItemID { switch self { case .song(let item): item.id; case .musicVideo(let item): item.id } }
  public var title: String { switch self { case .song(let item): item.title; case .musicVideo(let item): item.title } }
  public var artistName: String { switch self { case .song(let item): item.artistName; case .musicVideo(let item): item.artistName } }
  public var albumTitle: String? { switch self { case .song(let item): item.albumTitle; case .musicVideo(let item): item.albumTitle } }
  public var artistURL: URL? { switch self { case .song(let item): item.artistURL; case .musicVideo(let item): item.artistURL } }
  public var artwork: Artwork? { switch self { case .song(let item): item.artwork; case .musicVideo(let item): item.artwork } }
  public var contentRating: ContentRating? { switch self { case .song(let item): item.contentRating; case .musicVideo(let item): item.contentRating } }
  public var duration: TimeInterval? { switch self { case .song(let item): item.duration; case .musicVideo(let item): item.duration } }
  public var editorialNotes: EditorialNotes? { switch self { case .song(let item): item.editorialNotes; case .musicVideo(let item): item.editorialNotes } }
  public var genreNames: [String] { switch self { case .song(let item): item.genreNames; case .musicVideo(let item): item.genreNames } }
  public var isrc: String? { switch self { case .song(let item): item.isrc; case .musicVideo(let item): item.isrc } }
  public var playParameters: PlayParameters? { switch self { case .song(let item): item.playParameters; case .musicVideo(let item): item.playParameters } }
  public var previewAssets: [PreviewAsset]? { switch self { case .song(let item): item.previewAssets; case .musicVideo(let item): item.previewAssets } }
  public var releaseDate: Date? { switch self { case .song(let item): item.releaseDate; case .musicVideo(let item): item.releaseDate } }
  public var trackNumber: Int? { switch self { case .song(let item): item.trackNumber; case .musicVideo(let item): item.trackNumber } }
  public var url: URL? { switch self { case .song(let item): item.url; case .musicVideo(let item): item.url } }
  public var albums: MusicItemCollection<Album>? { switch self { case .song(let item): item.albums; case .musicVideo(let item): item.albums } }
  public var artists: MusicItemCollection<Artist>? { switch self { case .song(let item): item.artists; case .musicVideo(let item): item.artists } }
  public var genres: MusicItemCollection<Genre>? { switch self { case .song(let item): item.genres; case .musicVideo(let item): item.genres } }
  public var discNumber: Int? { if case .song(let item) = self { item.discNumber } else { nil } }
}
