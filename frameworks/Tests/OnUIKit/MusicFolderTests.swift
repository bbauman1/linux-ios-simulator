import AVFoundation
import MediaPlayer
import MusicKit

/// A folder of songs as the user's library, for MediaPlayer and MusicKit.
@main struct MusicFolderTests {
  static func wait(_ seconds: Double) async { try? await Task.sleep(for: .seconds(seconds)) }
  static func near(_ a: Double, _ b: Double, _ by: Double, _ what: String, line: Int = #line) { check(abs(a - b) <= by, "\(what): \(a), not \(b)", line: line) }
  static func failure(_ body: () async throws -> Void) async -> String { do { try await body(); return "none" } catch { let error = error as NSError; return "\(error.domain) \(error.code)" } }
  static func make(_ folder: URL, _ file: String, _ hertz: Int, _ tags: [String: String], cover: Bool = false) throws {
    let tool = Process(); tool.executableURL = URL(fileURLWithPath: "/usr/bin/env")
    tool.arguments = ["ffmpeg", "-v", "error", "-nostdin", "-f", "lavfi", "-i", "aevalsrc=0.5*sin(2*PI*\(hertz)*t):s=44100:d=0.8"] + (cover ? ["-f", "lavfi", "-i", "color=red:s=64x64:d=1:r=1", "-map", "0", "-map", "1", "-frames:v", "1", "-c:v", "mjpeg", "-disposition:v", "attached_pic"] : [])
      + tags.sorted { $0.key < $1.key }.flatMap { ["-metadata", "\($0.key)=\($0.value)"] } + ["-y", folder.appendingPathComponent(file).path]
    try tool.run(); tool.waitUntilExit(); same(tool.terminationStatus, 0, "made \(file)")
  }

  @MainActor static func main() async throws {
    let ear = Ear(), folder = URL(fileURLWithPath: NSTemporaryDirectory() + "/music-\(getpid())"); defer { try? FileManager.default.removeItem(at: folder) }
    try FileManager.default.createDirectory(at: folder.appendingPathComponent("More"), withIntermediateDirectories: true); setenv("SIM_MUSIC", folder.path, 1)
    try make(folder, "2.m4a", 700, ["title": "Alpha", "artist": "Ann", "album": "First", "track": "2/2", "genre": "Rock", "date": "2001"], cover: true)
    try make(folder, "1.m4a", 500, ["title": "Beta", "artist": "Ann", "album": "First", "track": "1/2", "genre": "Rock", "date": "2001"], cover: true)
    try make(folder, "More/x.flac", 900, ["title": "Gamma", "artist": "Bob", "album": "Second", "genre": "Jazz"])
    try Data("no music".utf8).write(to: folder.appendingPathComponent("notes.txt")); try Data("broken".utf8).write(to: folder.appendingPathComponent("broken.mp3"))

    // MediaPlayer's library
    same(await MPMediaLibrary.requestAuthorization(), .authorized, "access")
    let songs = MPMediaQuery.songs().items ?? []; same(songs.map(\.title), ["Alpha", "Beta", "Gamma"], "songs"); guard songs.count == 3 else { finish("Music folder") }
    let first = songs[0]; same(first.artist, "Ann", "artist"); same(first.albumTitle, "First", "album"); same(first.albumTrackNumber, 2, "track"); same(first.genre, "Rock", "genre"); near(first.playbackDuration, 0.8, 0.08, "length")
    same(first.artwork?.image(at: CGSize(width: 64, height: 64))?.size.width, 64, "cover"); check(songs[2].artwork == nil, "no cover"); same(first.assetURL?.lastPathComponent, "2.m4a", "file")
    same(MPMediaQuery.albums().collections?.map { $0.items.map(\.title) }, [["Beta", "Alpha"], ["Gamma"]], "albums, in their order"); same(MPMediaQuery.artists().collections?.count, 2, "artists")
    let query = MPMediaQuery.songs(); query.addFilterPredicate(MPMediaPropertyPredicate(value: "Bob", forProperty: MPMediaItemPropertyArtist)); same(query.items?.map(\.title), ["Gamma"], "by an artist")
    let one = MPMediaQuery.songs(); one.addFilterPredicate(MPMediaPropertyPredicate(value: first.persistentID, forProperty: MPMediaItemPropertyPersistentID)); same(one.items?.map(\.title), ["Alpha"], "by number")
    same(MPMediaQuery.podcasts().items?.count, 0, "no podcasts")

    // MediaPlayer's player: one song after the other
    let player = MPMusicPlayerController.applicationMusicPlayer; player.setQueue(with: MPMediaItemCollection(items: [songs[1], songs[0]]))
    var begin = Ear.now; player.play(); same(player.playbackState, .playing, "plays"); same(player.nowPlayingItem?.title, "Beta", "the first"); await wait(1.2)
    same(player.nowPlayingItem?.title, "Alpha", "the next"); await wait(0.9); same(player.playbackState, .stopped, "stops at the end"); await wait(0.1)
    var heard = ear.heard(begin, Ear.now); near(heard.tone(500, from: 0.2, to: 0.6), 0.5, 0.06, "the first is heard"); near(heard.tone(700, from: 1.1, to: 1.4), 0.5, 0.06, "then the next"); near(heard.seconds, 1.6, 0.2, "both whole")
    player.repeatMode = .one; player.play(); await wait(1.1); same(player.nowPlayingItem?.title, "Beta", "again"); same(player.playbackState, .playing, "goes on"); check(player.currentPlaybackTime < 0.6, "from the start")
    player.pause(); same(player.playbackState, .paused, "pauses"); await wait(0.1); begin = Ear.now; await wait(0.2); same(ear.heard(begin, Ear.now).seconds, 0, "silent"); player.repeatMode = .none
    player.skipToNextItem(); player.currentPlaybackTime = 0.3; begin = Ear.now; player.play(); await wait(0.25); near(player.currentPlaybackTime, 0.55, 0.08, "from the middle"); near(ear.heard(begin, Ear.now).tone(700, from: 0.08, to: 0.18), 0.5, 0.08, "heard"); player.stop()
    player.setQueue(with: MPMediaQuery.songs()); player.shuffleMode = .songs; let now = player.nowPlayingItem; same(player.indexOfNowPlayingItem, 0, "shuffled"); player.shuffleMode = .off; check(player.nowPlayingItem === now, "stays")
    player.setQueue(with: MPMediaItemCollection(items: [songs[1], songs[0]])); player.shuffleMode = .songs; player.append(MPMusicPlayerMediaItemQueueDescriptor(itemCollection: MPMediaItemCollection(items: [songs[2]]))); player.shuffleMode = .off
    player.skipToNextItem(); player.skipToNextItem(); same(player.nowPlayingItem?.title, "Gamma", "a song added while shuffled stays")
    func titles() -> [String] { var all: [String] = []; for _ in 0..<8 where all.count == player.indexOfNowPlayingItem { all.append(player.nowPlayingItem?.title ?? ""); player.skipToNextItem() }; return all }
    player.setQueue(with: MPMediaItemCollection(items: [songs[0], songs[0], songs[1]])); player.skipToNextItem(); player.shuffleMode = .songs; same(player.indexOfNowPlayingItem, 0, "the current one is first"); same(titles().sorted(), ["Alpha", "Alpha", "Beta"], "a song that is there twice stays twice")
    player.setQueue(with: MPMediaItemCollection(items: [songs[0], songs[0], songs[1]])); player.skipToNextItem(); player.shuffleMode = .off; player.shuffleMode = .songs; player.prepend(MPMusicPlayerMediaItemQueueDescriptor(itemCollection: MPMediaItemCollection(items: [songs[2]]))); player.shuffleMode = .off
    same(player.indexOfNowPlayingItem, 1, "back in its own place"); player.skipToPreviousItem(); same(titles(), ["Alpha", "Alpha", "Gamma", "Beta"], "with the added song after it")
    player.setQueue(with: MPMediaItemCollection(items: [songs[0]])); player.append(MPMusicPlayerStoreQueueDescriptor(storeIDs: ["1440833098"])); player.play(); player.beginGeneratingPlaybackNotifications(); await wait(0.1)
    var changes = 0; let watch = NotificationCenter.default.addObserver(forName: .MPMusicPlayerControllerNowPlayingItemDidChange, object: player, queue: nil) { _ in MainActor.assumeIsolated { changes += 1 } }
    player.skipToNextItem(); await wait(0.1); same(changes, 1, "tells of a song that can't play"); same(player.nowPlayingItem?.playbackStoreID, "1440833098", "which is the current one"); same(player.playbackState, .stopped, "and stops"); NotificationCenter.default.removeObserver(watch); player.endGeneratingPlaybackNotifications()
    player.setQueue(with: ["1440833098"]); same(await failure { try await player.prepareToPlay() } == "none", false, "a song from the store needs a subscription"); player.play(); same(player.playbackState, .stopped, "stays stopped")

    // MusicKit's library
    same(await MusicAuthorization.request(), .authorized, "access"); let subscription = try await MusicSubscription.current; check(!subscription.canPlayCatalogContent && !subscription.hasCloudLibraryEnabled, "no subscription")
    var request = MusicLibraryRequest<Song>(); same(try await request.response().items.map(\.title), ["Alpha", "Beta", "Gamma"], "songs")
    request.sort(by: \.title, ascending: false); request.limit = 2; same(try await request.response().items.map(\.title), ["Gamma", "Beta"], "sorted"); request.offset = 1; same(try await request.response().items.map(\.title), ["Beta", "Alpha"], "from the second")
    var some = MusicLibraryRequest<Song>(); some.filter(matching: \.artistName, equalTo: "Ann"); some.filter(text: "bet"); let beta = try await some.response().items; same(beta.map(\.title), ["Beta"], "filtered")
    var own = MusicLibraryRequest<Song>(); own.filter(matching: \.id, memberOf: [beta[0].id]); same(try await own.response().items.map(\.title), ["Beta"], "by its id")
    near(beta[0].duration ?? 0, 0.8, 0.08, "length"); same(beta[0].albumTitle, "First", "album"); same(beta[0].trackNumber, 1, "track"); check(beta[0].artwork?.url(width: 64, height: 64)?.isFileURL ?? false, "cover")
    let albums = try await MusicLibraryRequest<Album>().response().items; same(albums.map(\.title), ["First", "Second"], "albums"); same(try await albums[0].with([.tracks]).tracks?.map(\.title), ["Beta", "Alpha"], "its songs")
    same(try await MusicLibraryRequest<Artist>().response().items.map(\.name), ["Ann", "Bob"], "artists"); same(try await MusicLibraryRequest<Playlist>().response().items.count, 0, "no playlists")
    let sections = try await MusicLibrarySectionedRequest<Album, Song>().response().sections; same(sections.map(\.title), ["First", "Second"], "sections"); same(sections.map(\.items.count), [2, 1], "their songs")
    let found = try await MusicLibrarySearchRequest(term: "ann", types: [Song.self, Artist.self]).response(); same(found.songs.count, 2, "search"); same(found.artists.map(\.name), ["Ann"], "an artist"); same(found.albums.count, 0, "not asked for")

    // MusicKit's player
    let music = ApplicationMusicPlayer.shared; music.queue = [albums[0]]; same(music.queue.entries.map(\.title), ["Beta", "Alpha"], "an album is its songs")
    begin = Ear.now; try await music.play(); same(music.state.playbackStatus, .playing, "plays"); await wait(1.2); same(music.queue.currentEntry?.title, "Alpha", "the next")
    heard = ear.heard(begin, Ear.now); near(heard.tone(500, from: 0.2, to: 0.6), 0.5, 0.06, "the first is heard"); music.pause(); let at = music.playbackTime; await wait(0.1); same(music.playbackTime, at, "rests"); check(at > 0.2 && at < 0.6, "at \(at)")
    try await music.skipToPreviousEntry(); same(music.queue.currentEntry?.title, "Beta", "back"); music.playbackTime = 0.5; same(music.playbackTime, 0.5, "moved"); music.stop()
    let store = try JSONDecoder().decode(Song.self, from: Data(#"{"id": "1440833098", "type": "songs", "attributes": {"name": "Store", "artistName": "Ann"}}"#.utf8))
    music.queue = [store]; same(await failure { try await music.play() }, "MPMusicPlayerControllerErrorDomain 6", "a song from the store"); check(music.state.playbackStatus != .playing, "doesn't play")
    let own2 = try await MusicLibraryRequest<Song>().response().items; music.queue = [own2[0], own2[2]]; try await music.play(); await wait(0.2); begin = Ear.now; music.queue.currentEntry = music.queue.entries[1]; try await music.play(); await wait(0.3)
    near(ear.heard(begin, Ear.now).tone(900, from: 0.1, to: 0.2), 0.5, 0.08, "another entry is heard at once"); check(music.playbackTime < 0.5, "from its start"); music.stop()
    music.queue = [own2[0], store]; try await music.play(); await wait(1.1); same(music.queue.currentEntry?.title, "Store", "on to the one from the store"); same(music.state.playbackStatus, .stopped, "which stops it")
    finish("Music folder")
  }
}
