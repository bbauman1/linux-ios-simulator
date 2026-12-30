import Foundation

// Charts, search suggestions, recommendations, what was played last, and the sections of the library.

public struct RadioShow: _MusicResource, MusicPropertyContainer {
  public static let _types = ["apple-curators", "curators"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
  public var name: String { self["name"]?.string ?? "" }
  public var hostName: String? { self["showHostName"]?.string }
  public var artwork: Artwork? { value("artwork") }
  public var editorialNotes: EditorialNotes? { value("editorialNotes") }
  public var url: URL? { self["url"]?.url }
  public var playlists: MusicItemCollection<Playlist>? { related("playlists") }
}
extension PartialMusicAsyncProperty where Root == RadioShow { public static var playlists: MusicRelationshipProperty<RadioShow, Playlist> { .init("playlists", .relationship) } }
extension RadioShow: MusicCatalogResourceRequestable { public typealias FilterableProperties = _MusicIDFilter }
extension RadioShow: MusicCatalogSearchable {}

extension Playlist {
  public var curator: Curator? { (related("curator") as MusicItemCollection<Curator>?)?.first }
  public var radioShow: RadioShow? { (related("curator") as MusicItemCollection<RadioShow>?)?.first { $0._json["type"]?.string == "apple-curators" } }
}
extension PartialMusicAsyncProperty where Root == Playlist {
  public static var curator: MusicRelationshipProperty<Playlist, Curator> { .init("curator", .relationship) }
  public static var radioShow: MusicRelationshipProperty<Playlist, RadioShow> { .init("curator", .relationship) }
}
extension MusicVideo {
  public var moreByArtist: MusicItemCollection<MusicVideo>? { related("more-by-artist", view: true) }
  public var moreInGenre: MusicItemCollection<MusicVideo>? { related("more-in-genre", view: true) }
}
extension PartialMusicAsyncProperty where Root == MusicVideo {
  public static var moreByArtist: MusicRelationshipProperty<MusicVideo, MusicVideo> { .init("more-by-artist", .view) }
  public static var moreInGenre: MusicRelationshipProperty<MusicVideo, MusicVideo> { .init("more-in-genre", .view) }
  public static var artistURL: MusicExtendedAttributeProperty<MusicVideo, URL> { .init("artistUrl", .extension) }
}
extension Track: MusicPropertyContainer {
  public func with(_ properties: [PartialMusicAsyncProperty<Track>]) async throws -> Track {
    switch self {
    case .song(let song): .song(try await song.with(properties.map { PartialMusicAsyncProperty<Song>($0.name, $0.place) }))
    case .musicVideo(let video): .musicVideo(try await video.with(properties.map { PartialMusicAsyncProperty<MusicVideo>($0.name, $0.place) }))
    }
  }
  /// Set only on tracks of a playlist that plays a part of them
  public var startTime: TimeInterval? { nil }
  public var endTime: TimeInterval? { nil }
}
extension PartialMusicAsyncProperty where Root == Track {
  public static var albums: MusicRelationshipProperty<Track, Album> { .init("albums", .relationship) }
  public static var artists: MusicRelationshipProperty<Track, Artist> { .init("artists", .relationship) }
  public static var genres: MusicRelationshipProperty<Track, Genre> { .init("genres", .relationship) }
  public static var artistURL: MusicExtendedAttributeProperty<Track, URL> { .init("artistUrl", .extension) }
}

/// An item of any kind, read by the type in its JSON
extension _MusicJSON {
  func item<Item: _MusicResource>(_ type: Item.Type) -> Item? { self["type"]?.string.map(Item._types.contains) == true && self["id"]?.string != nil ? Item(_json: self) : nil }
}
private struct AnyItem: Decodable { let json: _MusicJSON; init(from decoder: any Decoder) throws { json = try _MusicJSON(from: decoder) }
  func wrong(_ decoder: any Decoder) -> any Error { DecodingError.dataCorrupted(.init(codingPath: decoder.codingPath, debugDescription: "An item of the type \(json["type"]?.string ?? "nil") has no place here.")) } }

// MARK: Suggestions and top results

public struct MusicCatalogSearchSuggestionsRequest: Sendable {
  public let term: String, types: [any MusicCatalogSearchable.Type]
  public var limit: Int?
  public init(term: String, includingTopResultsOfTypes types: [any MusicCatalogSearchable.Type] = []) { self.term = term; self.types = types }
  public func response() async throws -> MusicCatalogSearchSuggestionsResponse {
    var asked = ["term": term, "kinds": types.isEmpty ? "terms" : "terms,topResults"]
    if !types.isEmpty { asked["types"] = types.map { $0._types[0] }.joined(separator: ",") }
    if let limit { asked["limit"] = "\(limit)" }
    return MusicCatalogSearchSuggestionsResponse(try await fetch("/v1/catalog/\(try await MusicDataRequest.currentCountryCode)/search/suggestions", asked))
  }
}
public struct MusicCatalogSearchSuggestionsResponse: Hashable, Sendable {
  public struct Suggestion: Identifiable, Hashable, Codable, Sendable { public let id: String, displayTerm: String, searchTerm: String }
  public typealias TopResult = MusicCatalogSearchResponse.TopResult
  public let suggestions: [Suggestion], topResults: MusicItemCollection<TopResult>
  init(_ json: _MusicJSON) {
    var all: [_MusicJSON] = []; if case .array(let found)? = json["results"]?["suggestions"] { all = found }
    suggestions = all.compactMap { one in one["searchTerm"]?.string.map { Suggestion(id: $0, displayTerm: one["displayTerm"]?.string ?? $0, searchTerm: $0) } }
    topResults = MusicItemCollection(all.compactMap { $0["content"].flatMap(TopResult.init) })
  }
}
extension MusicCatalogSearchResponse {
  public enum TopResult: MusicItem, Identifiable, Hashable, Codable, Sendable {
    case album(Album), artist(Artist), curator(Curator), musicVideo(MusicVideo), playlist(Playlist), radioShow(RadioShow), recordLabel(RecordLabel), song(Song), station(Station)
    init?(_ json: _MusicJSON) {
      if let item = json.item(Album.self) { self = .album(item) } else if let item = json.item(Artist.self) { self = .artist(item) } else if let item = json.item(MusicVideo.self) { self = .musicVideo(item) }
      else if let item = json.item(Playlist.self) { self = .playlist(item) } else if let item = json.item(Song.self) { self = .song(item) } else if let item = json.item(Station.self) { self = .station(item) }
      else if let item = json.item(RecordLabel.self) { self = .recordLabel(item) } else if json["type"]?.string == "apple-curators", let item = json.item(RadioShow.self) { self = .radioShow(item) }
      else if let item = json.item(Curator.self) { self = .curator(item) } else { return nil }
    }
    private var item: any _MusicResource { switch self { case .album(let i): i; case .artist(let i): i; case .curator(let i): i; case .musicVideo(let i): i; case .playlist(let i): i; case .radioShow(let i): i; case .recordLabel(let i): i; case .song(let i): i; case .station(let i): i } }
    public init(from decoder: any Decoder) throws { let any = try AnyItem(from: decoder); guard let made = Self(any.json) else { throw any.wrong(decoder) }; self = made }
    public func encode(to encoder: any Encoder) throws { try item._json.encode(to: encoder) }
    public var id: MusicItemID { item.id }
    public var title: String { (item["name"] ?? item["title"])?.string ?? "" }
    public var artwork: Artwork? { item.value("artwork") }
  }
  public var radioShows: MusicItemCollection<RadioShow> { results?["apple-curators"].flatMap { MusicItemCollection($0) } ?? [] }
  /// Only when the request asked for them
  public var topResults: MusicItemCollection<TopResult> { results?["topResults"].flatMap { MusicItemCollection($0) } ?? [] }
}

// MARK: Charts

public enum MusicCatalogChartKind: String, Codable, Hashable, Sendable, CaseIterable { case mostPlayed = "most-played", cityTop = "city-top", dailyGlobalTop = "daily-global-top" }
public protocol MusicCatalogChartRequestable: MusicItem { static var _types: [String] { get } }
extension Song: MusicCatalogChartRequestable {}
extension Album: MusicCatalogChartRequestable {}
extension Playlist: MusicCatalogChartRequestable {}
extension MusicVideo: MusicCatalogChartRequestable {}
public struct MusicCatalogChart<MusicItemType: MusicCatalogChartRequestable>: Identifiable, Sendable {
  public let id: String, kind: MusicCatalogChartKind, title: String, items: MusicItemCollection<MusicItemType>
}
extension MusicCatalogChart: Equatable where MusicItemType: Equatable {}
extension MusicCatalogChart: Hashable where MusicItemType: Hashable {}
public struct MusicCatalogChartsRequest: Sendable {
  public let genre: Genre?, kinds: [MusicCatalogChartKind], types: [any MusicCatalogChartRequestable.Type]
  public var limit: Int?, offset: Int?
  public init(genre: Genre? = nil, kinds: [MusicCatalogChartKind] = [.mostPlayed], types: [any MusicCatalogChartRequestable.Type]) { self.genre = genre; self.kinds = kinds; self.types = types }
  public func response() async throws -> MusicCatalogChartsResponse {
    var asked = ["types": types.map { $0._types[0] }.joined(separator: ",")]
    if let genre { asked["genre"] = genre.id.rawValue }
    if let limit { asked["limit"] = "\(limit)" }
    if let offset { asked["offset"] = "\(offset)" }
    // The two charts of playlists are asked for by names of their own.
    let more = kinds.compactMap { [.cityTop: "cityCharts", .dailyGlobalTop: "dailyGlobalTopCharts"][$0] }
    if !more.isEmpty { asked["with"] = more.joined(separator: ",") }
    return MusicCatalogChartsResponse(try await fetch("/v1/catalog/\(try await MusicDataRequest.currentCountryCode)/charts", asked)["results"], kinds)
  }
}
public struct MusicCatalogChartsResponse: Hashable, Sendable {
  public let songCharts: [MusicCatalogChart<Song>], albumCharts: [MusicCatalogChart<Album>], playlistCharts: [MusicCatalogChart<Playlist>], musicVideoCharts: [MusicCatalogChart<MusicVideo>]
  init(_ results: _MusicJSON?, _ kinds: [MusicCatalogChartKind]) {
    func charts<Item: _MusicResource>(_ keys: [String]) -> [MusicCatalogChart<Item>] {
      keys.flatMap { key -> [MusicCatalogChart<Item>] in
        guard case .array(let all)? = results?[key] else { return [] }
        return all.compactMap { one in
          guard let items = MusicItemCollection<Item>(one) else { return nil }
          let name = one["chart"]?.string ?? "", kind = MusicCatalogChartKind(rawValue: name) ?? (key == "cityCharts" ? .cityTop : key == "dailyGlobalTopCharts" ? .dailyGlobalTop : .mostPlayed)
          return kinds.contains(kind) ? MusicCatalogChart(id: "\(key).\(name)", kind: kind, title: one["name"]?.string ?? "", items: items) : nil
        }
      }
    }
    songCharts = charts(["songs"]); albumCharts = charts(["albums"]); playlistCharts = charts(["playlists", "cityCharts", "dailyGlobalTopCharts"]); musicVideoCharts = charts(["music-videos"])
  }
}

// MARK: What Apple Music knows about the user. The app's token provider has to give a user token.

public struct MusicPersonalRecommendation: _MusicResource {
  public static let _types = ["personal-recommendation"]
  public let _json: _MusicJSON
  public init(_json: _MusicJSON) { self._json = _json }
  public enum Item: MusicItem, PlayableMusicItem, Identifiable, Hashable, Codable, Sendable {
    case album(Album), playlist(Playlist), station(Station)
    init?(_ json: _MusicJSON) { if let item = json.item(Album.self) { self = .album(item) } else if let item = json.item(Playlist.self) { self = .playlist(item) } else if let item = json.item(Station.self) { self = .station(item) } else { return nil } }
    private var item: any _MusicResource & PlayableMusicItem { switch self { case .album(let i): i; case .playlist(let i): i; case .station(let i): i } }
    public init(from decoder: any Decoder) throws { let any = try AnyItem(from: decoder); guard let made = Self(any.json) else { throw any.wrong(decoder) }; self = made }
    public func encode(to encoder: any Encoder) throws { try item._json.encode(to: encoder) }
    public var id: MusicItemID { item.id }
    public var title: String { item["name"]?.string ?? "" }
    public var subtitle: String? { (item["artistName"] ?? item["curatorName"])?.string }
    public var artwork: Artwork? { item.value("artwork") }
    public var playParameters: PlayParameters? { item.playParameters }
  }
  public var title: String? { self["title"]?["stringForDisplay"]?.string }
  public var reason: String? { self["reason"]?["stringForDisplay"]?.string }
  public var nextRefreshDate: Date? { self["nextUpdateDate"]?.date }
  public var items: MusicItemCollection<Item> { related("contents") ?? [] }
  public var albums: MusicItemCollection<Album> { .init(items.compactMap { if case .album(let item) = $0 { item } else { nil } }) }
  public var playlists: MusicItemCollection<Playlist> { .init(items.compactMap { if case .playlist(let item) = $0 { item } else { nil } }) }
  public var stations: MusicItemCollection<Station> { .init(items.compactMap { if case .station(let item) = $0 { item } else { nil } }) }
}
/// Albums, playlists and stations
public typealias RecentlyPlayedMusicItem = MusicPersonalRecommendation.Item

private func mine<Item: MusicItem & Decodable>(_ path: String, _ limit: Int?, _ offset: Int?, _ more: [String: String] = [:]) async throws -> MusicItemCollection<Item> {
  var asked = more; if let limit { asked["limit"] = "\(limit)" }; if let offset { asked["offset"] = "\(offset)" }
  return MusicItemCollection(try await fetch("/v1/me/" + path, asked)) ?? []
}
public struct MusicPersonalRecommendationsRequest: Sendable {
  public var limit: Int?, offset: Int?
  public init() {}
  public func response() async throws -> MusicPersonalRecommendationsResponse { .init(recommendations: try await mine("recommendations", limit, offset)) }
}
public struct MusicPersonalRecommendationsResponse: Hashable, Sendable { public let recommendations: MusicItemCollection<MusicPersonalRecommendation> }
public struct MusicRecentlyPlayedContainerRequest: Sendable {
  public var limit: Int?, offset: Int?
  public init() {}
  public func response() async throws -> MusicRecentlyPlayedContainerResponse { .init(items: try await mine("recent/played", limit, offset)) }
}
public struct MusicRecentlyPlayedContainerResponse: Hashable, Sendable { public let items: MusicItemCollection<RecentlyPlayedMusicItem> }
public protocol MusicRecentlyPlayedRequestable: MusicItem, Decodable { static var _recent: (path: String, types: String?) { get } }
extension Song: MusicRecentlyPlayedRequestable { public static var _recent: (path: String, types: String?) { ("recent/played/tracks", "songs") } }
extension Track: MusicRecentlyPlayedRequestable { public static var _recent: (path: String, types: String?) { ("recent/played/tracks", "songs,music-videos") } }
extension Station: MusicRecentlyPlayedRequestable { public static var _recent: (path: String, types: String?) { ("recent/radio-stations", nil) } }
public struct MusicRecentlyPlayedRequest<MusicItemType: MusicRecentlyPlayedRequestable>: Sendable {
  public var limit: Int?, offset: Int?
  public init() {}
  public func response() async throws -> MusicRecentlyPlayedResponse<MusicItemType> { .init(items: try await mine(MusicItemType._recent.path, limit, offset, MusicItemType._recent.types.map { ["types": $0] } ?? [:])) }
}
public struct MusicRecentlyPlayedResponse<MusicItemType: MusicItem>: Sendable { public let items: MusicItemCollection<MusicItemType> }

// MARK: Sections and search in the library

public protocol MusicLibrarySectionRequestable: MusicLibraryRequestable {}
extension Album: MusicLibrarySectionRequestable {}
extension Artist: MusicLibrarySectionRequestable {}
extension Genre: MusicLibrarySectionRequestable {}
extension Playlist: MusicLibrarySectionRequestable {}
@dynamicMemberLookup public struct MusicLibrarySection<Section: MusicLibrarySectionRequestable, MusicItemType: MusicLibraryRequestable>: Identifiable, Sendable {
  let section: Section
  public let items: MusicItemCollection<MusicItemType>
  public var id: MusicItemID { section.id }
  public subscript<Value>(dynamicMember path: KeyPath<Section, Value>) -> Value { section[keyPath: path] }
}
extension MusicLibrarySection: Equatable where MusicItemType: Equatable, Section: Equatable {}
extension MusicLibrarySection: Hashable where MusicItemType: Hashable, Section: Hashable {}
public struct MusicLibrarySectionedRequest<Section: MusicLibrarySectionRequestable, MusicItemType: MusicLibraryRequestable>: Sendable {
  public var includeOnlyDownloadedContent = false
  private var items = Choice<MusicItemType>(), sections = Choice<Section>()
  public init() {}
  public mutating func filterItems<Value: Equatable>(matching keyPath: KeyPath<MusicItemType.LibraryFilter, Value>, equalTo value: Value) { items.keep(keyPath) { $0 == value } }
  public mutating func filterItems(text: String) { items.keep { Shelf.matches($0, text) } }
  public mutating func filterSections<Value: Equatable>(matching keyPath: KeyPath<Section.LibraryFilter, Value>, equalTo value: Value) { sections.keep(keyPath) { $0 == value } }
  public mutating func sortItems<Value>(by keyPath: KeyPath<MusicItemType.LibrarySortableProperties, Value>, ascending: Bool) { items.sort(keyPath, ascending) }
  public mutating func sortSections<Value>(by keyPath: KeyPath<Section.LibrarySortableProperties, Value>, ascending: Bool) { sections.sort(keyPath, ascending) }
  public func response() async throws -> MusicLibrarySectionedResponse<MusicLibrarySection<Section, MusicItemType>> {
    guard MusicAuthorization.currentStatus == .authorized else { throw MusicLibrary.Error.permissionDenied }
    let all = items.apply(Shelf.shared.items(MusicItemType.self))
    return .init(sections: sections.apply(Shelf.shared.items(Section.self)).compactMap { section in let own = all.filter { Shelf.belongs($0, to: section) }; return own.isEmpty ? nil : .init(section: section, items: MusicItemCollection(own)) })
  }
}
public struct MusicLibrarySectionedResponse<Section: Sendable>: Sendable { public let sections: [Section] }
extension MusicLibraryRequest { public mutating func filter<Item: MusicItem>(matching keyPath: KeyPath<MusicItemType.LibraryFilter, MusicItemCollection<Item>?>, contains item: Item) { choice.keep(keyPath) { $0?.contains { $0.id == item.id } ?? false } } }

public protocol MusicLibrarySearchable: MusicItem {}
extension Song: MusicLibrarySearchable {}
extension Album: MusicLibrarySearchable {}
extension Artist: MusicLibrarySearchable {}
extension Playlist: MusicLibrarySearchable {}
extension MusicVideo: MusicLibrarySearchable {}
public struct MusicLibrarySearchRequest: Sendable {
  public let term: String, types: [any MusicLibrarySearchable.Type]
  public var limit: Int?, includeTopResults = false
  public init(term: String, types: [any MusicLibrarySearchable.Type]) { self.term = term; self.types = types }
  public func response() async throws -> MusicLibrarySearchResponse {
    guard MusicAuthorization.currentStatus == .authorized else { throw MusicLibrary.Error.permissionDenied }
    func find<Item: MusicItem>(_ type: Item.Type) -> MusicItemCollection<Item> {
      guard types.contains(where: { $0 == type }) else { return [] }
      let found = Shelf.shared.items(type).filter { Shelf.matches($0, term) }; return MusicItemCollection(limit.map { Array(found.prefix($0)) } ?? found)
    }
    return MusicLibrarySearchResponse(songs: find(Song.self), albums: find(Album.self), artists: find(Artist.self))
  }
}
public struct MusicLibrarySearchResponse: Hashable, Sendable {
  public let songs: MusicItemCollection<Song>, albums: MusicItemCollection<Album>, artists: MusicItemCollection<Artist>, playlists: MusicItemCollection<Playlist> = [], musicVideos: MusicItemCollection<MusicVideo> = []
}

public protocol MusicPlaylistAddable: MusicItem {}
extension Song: MusicPlaylistAddable {}
extension Album: MusicPlaylistAddable {}
extension Playlist: MusicPlaylistAddable {}
extension MusicVideo: MusicPlaylistAddable {}
extension Track: MusicPlaylistAddable {}
extension Playlist.Entry: MusicPlaylistAddable {}
