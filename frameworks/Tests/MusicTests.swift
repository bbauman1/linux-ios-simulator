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
    finish("MusicKit")
  }
}
final class Mine: MusicUserTokenProvider, MusicTokenProvider, @unchecked Sendable { func developerToken(options: MusicTokenRequestOptions) async throws -> String { "x" } }
