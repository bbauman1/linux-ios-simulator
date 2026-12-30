import Foundation
import FoundationNetworking
import MusicKit

@main struct MusicTests {
  static func main() async throws {
    let json = Data(#"""
    {"data": [{"id": "900032829", "type": "songs", "href": "/v1/catalog/us/songs/900032829", "attributes": {
      "name": "Something For Nothing", "artistName": "Rush", "albumName": "2112", "genreNames": ["Rock", "Music"], "trackNumber": 6, "discNumber": 1,
      "durationInMillis": 238500, "releaseDate": "1976-04-01", "isrc": "USMR17600008", "hasLyrics": true, "contentRating": "explicit", "url": "https://example.com/a",
      "artwork": {"width": 3000, "height": 1500, "url": "https://example.com/{w}x{h}bb.jpg", "bgColor": "ff0080", "textColor1": "00ff00"},
      "previews": [{"url": "https://example.com/p.m4a"}], "playParams": {"id": "900032829", "kind": "song"}},
      "relationships": {"artists": {"href": "/x", "data": [{"id": "1", "type": "artists", "href": "/y", "attributes": {"name": "Rush"}}]}}},
      {"id": "2", "type": "songs", "attributes": {"name": "Other", "artistName": "B"}}], "next": "/v1/more?offset=2"}
    """#.utf8)
    let songs = try JSONDecoder().decode(MusicItemCollection<Song>.self, from: json), song = songs[0]
    same(songs.count, 2, "count"); same(songs.hasNextBatch, true, "more to come"); same(song.id, "900032829", "id")
    same([song.title, song.artistName, song.albumTitle ?? "", song.isrc ?? ""], ["Something For Nothing", "Rush", "2112", "USMR17600008"], "texts")
    same(song.duration, 238.5, "duration"); same(song.trackNumber, 6, "track"); same(song.contentRating, .explicit, "rating"); same(song.hasLyrics, true, "lyrics")
    same(song.releaseDate, Date(timeIntervalSince1970: 197_164_800), "release date"); same(song.genreNames, ["Rock", "Music"], "genres")
    same(song.previewAssets?.first?.url?.absoluteString, "https://example.com/p.m4a", "preview"); same(song.artists?.first?.name, "Rush", "relationship")
    same(song.albums == nil, true, "not loaded"); same(songs[1].artwork == nil, true, "no artwork"); same(song.playParameters != nil, true, "playable")
    let artwork = song.artwork!
    same(artwork.url(width: 300, height: 150)?.absoluteString, "https://example.com/300x150bb.jpg", "artwork address"); same([artwork.maximumWidth, artwork.maximumHeight], [3000, 1500], "artwork size")
    same(artwork.backgroundColor?.components?.map { Double($0) }.prefix(3).map { ($0 * 255).rounded() }, [255, 0, 128], "artwork color")
    same("\(song)", #"Song(id: "900032829", title: "Something For Nothing")"#.replacingOccurrences(of: "title", with: "name"), "description")
    let again = try JSONDecoder().decode(MusicItemCollection<Song>.self, from: JSONEncoder().encode(songs))
    same(again[0].duration, 238.5, "there and back"); same(again.hasNextBatch, true, "more to come, there and back"); same(try JSONDecoder().decode(Artwork.self, from: JSONEncoder().encode(artwork)), artwork, "artwork, there and back")
    same((try? JSONDecoder().decode(MusicItemCollection<Album>.self, from: json)) == nil, true, "a song is no album")
    same((songs + [songs[0]]).count, 3, "+"); same(try JSONDecoder().decode([Song].self, from: JSONEncoder().encode(Array(songs))).count, 2, "plain array")
    let track = try JSONDecoder().decode(Track.self, from: Data(#"{"id": "5", "type": "music-videos", "attributes": {"name": "V", "artistName": "C"}}"#.utf8))
    if case .musicVideo(let video) = track { same(video.title, "V", "video") } else { check(false, "video") }
    same(track.title, "V", "title of a track")

    same(MusicAuthorization.currentStatus, .notDetermined, "not asked"); same(await MusicAuthorization.request(), .denied, "asked"); same(MusicAuthorization.currentStatus, .denied, "remembered")
    same(try await MusicSubscription.current.canPlayCatalogContent, false, "no subscription")
    for await subscription in MusicSubscription.subscriptionUpdates { same(subscription.canPlayCatalogContent, false, "subscription updates"); break }
    same(try await MusicDataRequest.currentCountryCode, "us", "country")
    func failure(_ body: () async throws -> Void) async -> String { do { try await body(); return "none" } catch { return "\(error)" } }
    same(await failure { _ = try await MusicCatalogSearchRequest(term: "a", types: [Song.self, Artist.self]).response() }, "developerTokenRequestFailed", "no token")
    same(await failure { _ = try await song.with([.albums, .artists]) }, "developerTokenRequestFailed", "with")
    MusicDataRequest.tokenProvider = Mine()
    same(await failure { _ = try await MusicDataRequest(urlRequest: URLRequest(url: URL(string: "https://example.com/")!)).response() }.contains("-1002"), true, "tokens stay with Apple")
    same(await failure { _ = try await MusicDataRequest(urlRequest: URLRequest(url: URL(string: "https://api.music.apple.com/v1/me/x")!)).response() }, "userNotSignedIn", "no account")
    var library = MusicLibraryRequest<Song>(); library.limit = 5; library.filter(matching: \.title, contains: "a"); library.sort(by: \.title, ascending: true)
    same(try await library.response().items.isEmpty, true, "empty library")

    let player = SystemMusicPlayer.shared
    player.queue = [song]; same(player.queue.currentEntry?.title, song.title, "queue")
    same(await failure { try await player.play() }, "permissionDenied", "no access"); same(player.state.playbackStatus, .stopped, "still stopped"); player.pause()
    ApplicationMusicPlayer.shared.queue = .init(for: songs, startingAt: songs[1])
    same(ApplicationMusicPlayer.shared.queue.currentEntry?.title, "Other", "start in the middle"); same(ApplicationMusicPlayer.shared.queue.entries.count, 2, "entries")
    try await ApplicationMusicPlayer.shared.queue.insert(song, position: .afterCurrentEntry); same(ApplicationMusicPlayer.shared.queue.entries.count, 3, "insert")
    // What Apple Music would answer, from a server of our own
    URLProtocol.registerClass(Server.self)
    let suggestions = try await { var r = MusicCatalogSearchSuggestionsRequest(term: "ru", includingTopResultsOfTypes: [Song.self, Artist.self]); r.limit = 5; return try await r.response() }()
    same(Server.asked, "/v1/catalog/us/search/suggestions?kinds=terms,topResults&limit=5&term=ru&types=songs,artists", "suggestions, asked")
    same(suggestions.suggestions.map(\.displayTerm), ["Rush"], "suggestions"); same(suggestions.topResults.map(\.title), ["Rush", "Tom Sawyer"], "top results of two kinds")
    if case .artist(let artist)? = suggestions.topResults.first { same(artist.id, "1", "the artist") } else { check(false, "the artist comes first") }
    let charts = try await MusicCatalogChartsRequest(kinds: [.mostPlayed, .cityTop], types: [Song.self, Playlist.self]).response()
    same(Server.asked, "/v1/catalog/us/charts?types=songs,playlists&with=cityCharts", "charts, asked")
    same(charts.songCharts.first?.title, "Top Songs", "chart"); same(charts.songCharts.first?.items.count, 1, "songs of a chart"); same(charts.playlistCharts.map(\.kind), [.cityTop], "city charts"); same(charts.albumCharts.isEmpty, true, "no albums")
    same(await failure { _ = try await MusicPersonalRecommendationsRequest().response() }, "userNotSignedIn", "recommendations need an account")
    MusicDataRequest.tokenProvider = Signed()
    let picks = try await MusicPersonalRecommendationsRequest().response().recommendations
    same(picks.first?.title, "Made for You", "recommendation"); same(picks.first?.playlists.map(\.name), ["Chill"], "its playlists"); same(picks.first?.stations.count, 1, "its stations")
    same(try await MusicRecentlyPlayedRequest<Song>().response().items.map(\.title), ["Limelight"], "played last"); same(Server.asked, "/v1/me/recent/played/tracks?types=songs", "played last, asked")
    same(try await MusicLibrarySectionedRequest<Album, Song>().response().sections.isEmpty, true, "no sections")
    finish("MusicKit")
  }
}
final class Mine: MusicUserTokenProvider, MusicTokenProvider, @unchecked Sendable { func developerToken(options: MusicTokenRequestOptions) async throws -> String { "x" } }
final class Signed: MusicTokenProvider { func developerToken(options: MusicTokenRequestOptions) async throws -> String { "x" }; func userToken(for developerToken: String, options: MusicTokenRequestOptions) async throws -> String { "u" } }
final class Server: URLProtocol, @unchecked Sendable {
  nonisolated(unsafe) static var asked = ""
  static let answers = ["suggestions": #"{"results": {"suggestions": [{"kind": "terms", "searchTerm": "rush", "displayTerm": "Rush"}, {"kind": "topResults", "content": {"id": "1", "type": "artists", "attributes": {"name": "Rush"}}}, {"kind": "topResults", "content": {"id": "2", "type": "songs", "attributes": {"name": "Tom Sawyer"}}}]}}"#,
    "charts": #"{"results": {"songs": [{"chart": "most-played", "name": "Top Songs", "data": [{"id": "2", "type": "songs", "attributes": {"name": "Tom Sawyer"}}]}], "cityCharts": [{"chart": "city-top", "name": "City Charts", "data": [{"id": "pl.1", "type": "playlists", "attributes": {"name": "Top 25: Paris"}}]}]}}"#,
    "recommendations": #"{"data": [{"id": "6", "type": "personal-recommendation", "attributes": {"title": {"stringForDisplay": "Made for You"}}, "relationships": {"contents": {"data": [{"id": "pl.2", "type": "playlists", "attributes": {"name": "Chill"}}, {"id": "ra.1", "type": "stations", "attributes": {"name": "Radio"}}]}}}]}"#,
    "tracks": #"{"data": [{"id": "7", "type": "songs", "attributes": {"name": "Limelight"}}]}"#]
  override class func canInit(with request: URLRequest) -> Bool { request.url?.host == "api.music.apple.com" }
  override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }
  override func startLoading() {
    let url = request.url!; Self.asked = url.path + "?" + (url.query?.removingPercentEncoding ?? "")
    client?.urlProtocol(self, didReceive: HTTPURLResponse(url: url, statusCode: 200, httpVersion: nil, headerFields: nil)!, cacheStoragePolicy: .notAllowed)
    client?.urlProtocol(self, didLoad: Data(Self.answers[url.lastPathComponent, default: "{}"].utf8)); client?.urlProtocolDidFinishLoading(self)
  }
  override func stopLoading() {}
}
