@_spi(Simulator) import AudioToolbox
import Foundation

/// The user's library: the songs of the folder that SIM_MUSIC names, as the items that Apple Music's API would send.
final class Shelf: Sendable {
  static let shared = Shelf()
  private let songs: [_MusicJSON], albums: [_MusicJSON], artists: [_MusicJSON], genres: [_MusicJSON], files: [String: URL], all: [String: _MusicJSON]

  private init() {
    typealias J = _MusicJSON
    func list(_ items: [J]) -> J { .object(["data": .array(items)]) }
    func item(_ id: String, _ type: String, _ attributes: [String: J?], _ relationships: [String: J] = [:]) -> J { .object(["id": .string(id), "type": .string(type), "attributes": .object(attributes.compactMapValues { $0 }), "relationships": .object(relationships)]) }
    func play(_ id: String, _ kind: String) -> J { .object(["id": .string(id), "kind": .string(kind), "isLibrary": .bool(true)]) }
    func day(_ date: Date) -> J { .string(date.formatted(.iso8601)) }
    let found = SimulatorMusic.songs, byAlbum = Dictionary(grouping: found.filter { $0.album != nil }, by: \.albumID), byArtist = Dictionary(grouping: found.filter { $0.artist != nil }, by: \.artistID)
    // One picture for an album, because reading each takes a moment.
    var covers: [UInt64: J] = [:]
    for (id, members) in byAlbum { if let song = members.first(where: \.hasCover), let file = SimulatorMusic.cover(song) { covers[id] = .object(["url": .string(file.absoluteString), "width": .number(600), "height": .number(600)]) } }
    func artist(_ song: SimulatorSong, _ more: [String: J] = [:]) -> J { item("r.\(song.artistID)", "library-artists", ["name": .string(song.artist ?? "")], more) }
    func album(_ members: [SimulatorSong], _ more: [String: J] = [:]) -> J {
      let first = members[0], id = "l.\(first.albumID)"
      return item(id, "library-albums", ["name": .string(first.album ?? ""), "artistName": .string(first.albumArtist ?? ""), "trackCount": .number(Double(members.count)), "genreNames": .array(first.genre.map { [.string($0)] } ?? []), "releaseDate": first.year.map { .string(String($0)) },
        "isCompilation": .bool(first.isCompilation), "dateAdded": members.map(\.added).max().map(day), "artwork": covers[first.albumID], "playParams": play(id, "album")], more)
    }
    func song(_ s: SimulatorSong) -> J {
      let id = "i.\(s.id)", number: (Int) -> J? = { $0 > 0 ? .number(Double($0)) : nil }
      return item(id, "library-songs", ["name": .string(s.title), "artistName": .string(s.artist ?? ""), "albumName": s.album.map { .string($0) }, "durationInMillis": .number((s.duration * 1000).rounded()), "genreNames": .array(s.genre.map { [.string($0)] } ?? []), "composerName": s.composer.map { .string($0) },
        "trackNumber": number(s.track), "discNumber": number(s.disc), "releaseDate": s.year.map { .string(String($0)) }, "dateAdded": day(s.added), "hasLyrics": .bool(s.lyrics != nil), "artwork": covers[s.albumID], "playParams": play(id, "song")],
        [s.album != nil ? ("albums", list([album(byAlbum[s.albumID]!)])) : nil, s.artist != nil ? ("artists", list([artist(s)])) : nil].compactMap { $0 }.reduce(into: [:]) { $0[$1.0] = $1.1 })
    }
    func name(_ json: J) -> String { json["attributes"]?["name"]?.string?.lowercased() ?? "" }
    songs = found.map(song)
    albums = byAlbum.values.map { members in album(members, ["tracks": list(members.sorted { ($0.disc, $0.track, $0.title) < ($1.disc, $1.track, $1.title) }.map(song))].merging(members[0].artist != nil ? ["artists": list([artist(members[0])])] : [:]) { a, _ in a }) }.sorted { name($0) < name($1) }
    artists = byArtist.values.map { members in artist(members[0], ["albums": list(Dictionary(grouping: members.filter { $0.album != nil }, by: \.albumID).values.map { album(byAlbum[$0[0].albumID]!) }.sorted { name($0) < name($1) })]) }.sorted { name($0) < name($1) }
    genres = Set(found.compactMap(\.genre)).sorted().map { item("g.\($0)", "genres", ["name": .string($0)]) }
    files = Dictionary(found.map { ("i.\($0.id)", $0.url) }) { a, _ in a }
    all = Dictionary((songs + albums + artists).map { ($0["id"]!.string!, $0) }) { a, _ in a }
  }
  func file(_ id: MusicItemID) -> URL? { files[id.rawValue] }
  /// An item of the library with all that it leads to.
  func whole(_ json: _MusicJSON) -> _MusicJSON? { json["id"]?.string.flatMap { all[$0] } }
  /// Nothing without access.
  func items<Item>(_ type: Item.Type) -> [Item] {
    guard MusicAuthorization.currentStatus == .authorized else { return [] }
    return switch type {
    case is Song.Type: songs.map { Song(_json: $0) as! Item }
    case is Track.Type: songs.map { Track.song(Song(_json: $0)) as! Item }
    case is Album.Type: albums.map { Album(_json: $0) as! Item }
    case is Artist.Type: artists.map { Artist(_json: $0) as! Item }
    case is Genre.Type: genres.map { Genre(_json: $0) as! Item }
    default: []
    }
  }
  static func belongs(_ item: Any, to section: Any) -> Bool {
    let (albums, artists, genres): (MusicItemCollection<Album>?, MusicItemCollection<Artist>?, [String]) = switch item {
    case let song as Song: (song.albums, song.artists, song.genreNames)
    case let track as Track: (track.albums, track.artists, track.genreNames)
    case let album as Album: ([album], album.artists, album.genreNames)
    default: (nil, nil, [])
    }
    return switch section {
    case let album as Album: albums?.contains(album) ?? false
    case let artist as Artist: artists?.contains(artist) ?? false
    case let genre as Genre: genres.contains(genre.name)
    default: false
    }
  }
  static func matches(_ item: Any, _ text: String) -> Bool {
    let names: [String?] = switch item {
    case let song as Song: [song.title, song.artistName, song.albumTitle]
    case let track as Track: [track.title, track.artistName, track.albumTitle]
    case let album as Album: [album.title, album.artistName]
    case let artist as Artist: [artist.name]
    case let genre as Genre: [genre.name]
    default: []
    }
    // Every word has to be there somewhere.
    return text.split(separator: " ").allSatisfy { word in names.contains { $0?.localizedCaseInsensitiveContains(word) ?? false } }
  }
}

/// What a request keeps, and in which order.
struct Choice<Item>: @unchecked Sendable {
  private var tests: [(Item) -> Bool] = [], orders: [(Item, Item) -> ComparisonResult] = []
  /// The filters name properties of the item itself.
  mutating func keep<Filter, Value>(_ path: KeyPath<Filter, Value>, _ test: @escaping (Value) -> Bool) { if let path = path as? KeyPath<Item, Value> { tests.append { test($0[keyPath: path]) } } }
  mutating func keep(_ test: @escaping (Item) -> Bool) { tests.append(test) }
  mutating func sort<Properties, Value>(_ path: KeyPath<Properties, Value>, _ ascending: Bool) {
    guard let path = path as? KeyPath<Item, Value> else { return }
    orders.append { a, b in let order = Self.compare(a[keyPath: path], b[keyPath: path]); return ascending ? order : ComparisonResult(rawValue: -order.rawValue)! }
  }
  /// Items without a value come first.
  private static func compare(_ a: Any, _ b: Any) -> ComparisonResult {
    func open(_ any: Any) -> Any? { let mirror = Mirror(reflecting: any); return mirror.displayStyle == .optional ? mirror.children.first.map { open($0.value) } ?? nil : any }
    func ordered<T: Comparable>(_ a: T, _ b: T) -> ComparisonResult { a < b ? .orderedAscending : a > b ? .orderedDescending : .orderedSame }
    switch (open(a), open(b)) {
    case (nil, nil): return .orderedSame
    case (nil, _): return .orderedAscending
    case (_, nil): return .orderedDescending
    case (let a as String, let b as String): return a.localizedCaseInsensitiveCompare(b)
    case (let a as any Comparable, let b): func same<T: Comparable>(_ a: T) -> ComparisonResult { (b as? T).map { ordered(a, $0) } ?? .orderedSame }; return same(a)
    default: return .orderedSame
    }
  }
  func apply(_ items: [Item]) -> [Item] {
    let kept = items.filter { item in tests.allSatisfy { $0(item) } }; guard !orders.isEmpty else { return kept }
    return kept.enumerated().sorted { a, b in for order in orders { switch order(a.element, b.element) { case .orderedAscending: return true; case .orderedDescending: return false; case .orderedSame: continue } }; return a.offset < b.offset }.map(\.element)
  }
}
