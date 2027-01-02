internal import SimSound

// The user's music for MediaPlayer and MusicKit. An app asks the user for access, and finds an empty library then. SIM_MUSIC answers: "allow", "deny",
// the name of a folder with sound files, which are then the library, or "authorized", for a subscription too, whose songs count as played without a sound.

@_spi(Simulator) public struct SimulatorSong: Sendable {
  public let id: UInt64, albumID: UInt64, artistID: UInt64, url: URL
  public let title: String, artist: String?, albumArtist: String?, album: String?, genre: String?, composer: String?, lyrics: String?, year: Int?, duration: Double, added: Date
  public let track: Int, tracks: Int, disc: Int, discs: Int, isCompilation: Bool, hasCover: Bool
}

@_spi(Simulator) public enum SimulatorMusic {
  private static let setting = ProcessInfo.processInfo.environment["SIM_MUSIC"] ?? ""
  public static let folder: URL? = { var isFolder = ObjCBool(false); return setting.hasPrefix("/") && FileManager.default.fileExists(atPath: setting, isDirectory: &isFolder) && isFolder.boolValue ? URL(fileURLWithPath: setting, isDirectory: true) : nil }()
  public static let hasSubscription = setting == "authorized"

  public enum Access: Int, Sendable { case notAsked, refused, allowed }
  private static let lock = NSLock(), key = "simulator.MusicAccess"
  nonisolated(unsafe) private static var answer: Access? = hasSubscription || folder != nil || setting == "allow" ? .allowed : nil
  public static var access: Access { lock.withLock { answer ?? (setting.isEmpty ? Access(rawValue: UserDefaults.standard.integer(forKey: key)) : nil) ?? .notAsked } }
  public static var isAllowed: Bool { access == .allowed }
  /// Asks with `question` if nobody has answered yet. `then` comes on any thread.
  @preconcurrency public static func ask(_ question: (@escaping @Sendable (Bool) -> Void) -> Void, then: @escaping @Sendable (Access) -> Void) {
    guard access == .notAsked else { return then(access) }
    let finish: @Sendable (Bool) -> Void = { yes in
      let new = yes ? Access.allowed : .refused; lock.withLock { answer = new }; if setting.isEmpty { UserDefaults.standard.set(new.rawValue, forKey: key) }; then(new)
    }
    if setting.isEmpty { question(finish) } else { finish(false) }
  }
  /// Sorted by title. The first use reads the tags of all files.
  public static let songs: [SimulatorSong] = {
    guard let folder, let all = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil, options: [.skipsHiddenFiles]) else { return [] }
    let kinds: Set = ["mp3", "m4a", "aac", "wav", "aif", "aiff", "caf", "flac", "ogg", "opus"], files = all.compactMap { $0 as? URL }.filter { kinds.contains($0.pathExtension.lowercased()) }
    nonisolated(unsafe) let found = UnsafeMutablePointer<SimulatorSong?>.allocate(capacity: max(files.count, 1)); found.initialize(repeating: nil, count: max(files.count, 1)); defer { found.deinitialize(count: max(files.count, 1)); found.deallocate() }
    DispatchQueue.concurrentPerform(iterations: files.count) { found[$0] = read(files[$0], folder) }
    return (0..<files.count).compactMap { found[$0] }.sorted { ($0.title.lowercased(), $0.url.path) < ($1.title.lowercased(), $1.url.path) }
  }()
  private static func run(_ tool: String, _ arguments: [String]) -> Data? {
    let process = Process(), out = Pipe(); process.executableURL = URL(fileURLWithPath: "/usr/bin/env"); process.arguments = [tool] + arguments
    process.standardInput = FileHandle.nullDevice; process.standardError = FileHandle.nullDevice; process.standardOutput = out; guard (try? process.run()) != nil else { return nil }
    let data = out.fileHandleForReading.readDataToEndOfFile(); process.finish(); return process.terminationStatus == 0 ? data : nil
  }
  /// The same number for the same text every time (FNV-1a). Apps keep these.
  private static func number(_ text: String) -> UInt64 { text.utf8.reduce(0xcbf2_9ce4_8422_2325) { ($0 ^ UInt64($1)) &* 0x100_0000_01b3 } & UInt64(Int64.max) }
  private static func read(_ file: URL, _ folder: URL) -> SimulatorSong? {
    guard let data = run("ffprobe", ["-v", "error", "-of", "json", "-show_format", "-show_streams", "file:" + file.path]), let all = try? JSONSerialization.jsonObject(with: data) as? [String: Any], let format = all["format"] as? [String: Any],
          let streams = all["streams"] as? [[String: Any]], let sound = streams.first(where: { $0["codec_type"] as? String == "audio" }) else { return nil }
    var tags: [String: String] = [:]; for part in [sound, format] { for (key, value) in part["tags"] as? [String: String] ?? [:] where !value.isEmpty { tags[key.lowercased()] = value } }
    func pair(_ key: String) -> (Int, Int) { let parts = (tags[key] ?? "").split(separator: "/").map { Int($0) ?? 0 }; return (parts.first ?? 0, parts.count > 1 ? parts[1] : 0) }
    let artist = tags["artist"], album = tags["album"], by = tags["album_artist"] ?? artist, (track, tracks) = pair("track"), (disc, discs) = pair("disc")
    return SimulatorSong(id: number(file.path.replacingOccurrences(of: folder.path, with: "")), albumID: number("album/\(by ?? "")/\(album ?? "")"), artistID: number("artist/\(artist ?? "")"), url: file,
      title: tags["title"] ?? file.deletingPathExtension().lastPathComponent, artist: artist, albumArtist: by, album: album, genre: tags["genre"], composer: tags["composer"], lyrics: tags["lyrics"], year: (tags["date"] ?? tags["year"]).flatMap { Int($0.prefix(4)) },
      duration: (format["duration"] as? String).flatMap(Double.init) ?? 0, added: (try? FileManager.default.attributesOfItem(atPath: file.path))?[.modificationDate] as? Date ?? .distantPast,
      track: track, tracks: tracks, disc: disc, discs: discs, isCompilation: tags["compilation"] == "1", hasCover: streams.contains { $0["codec_type"] as? String == "video" })
  }
  /// The picture inside a file, as a file of its own that the app may read.
  public static func cover(_ song: SimulatorSong) -> URL? {
    guard song.hasCover else { return nil }
    let picture = FileManager.default.temporaryDirectory.appendingPathComponent("cover-\(song.id).png"); if FileManager.default.fileExists(atPath: picture.path) { return picture }
    let new = picture.deletingPathExtension().appendingPathExtension(UUID().uuidString + ".png")
    guard run("ffmpeg", ["-v", "error", "-nostdin", "-i", "file:" + song.url.path, "-map", "0:v:0", "-frames:v", "1", "-y", "file:" + new.path]) != nil, rename(new.path, picture.path) == 0 else { return nil }
    return picture
  }
}

/// Plays one song at a time.
@_spi(Simulator) public final class SimulatorDeck: @unchecked Sendable {
  /// The mixer keeps this instead of the deck, which may go at any time.
  private final class End: @unchecked Sendable { weak var deck: SimulatorDeck?; var run = 0 }
  private let end = End()
  private var player: OpaquePointer?, url: URL?
  /// Called on the main thread when a song has played to its end.
  public var isOver: () -> Void = {}
  public init() { end.deck = self }
  deinit { simsound_player_close(player) }
  public func play(_ new: URL, at seconds: Double, rate: Double) {
    end.run += 1
    if url != new {
      simsound_player_close(player); url = new; player = simsound_player_open(new.path)
      simsound_player_on_end(player, { context in
        let end = Unmanaged<End>.fromOpaque(context!).takeUnretainedValue(), run = end.run
        DispatchQueue.main.async { if let deck = end.deck, end.run == run { deck.isOver() } }
      }, Unmanaged.passUnretained(end).toOpaque())
    }
    simsound_player_play(player, seconds, rate, 0)
  }
  public func pause() { end.run += 1; simsound_player_pause(player) }
}

extension Process {
  // Waits for the end without running this thread's run loop. Foundation's waitUntilExit() runs it,
  // so on the main thread a page could be laid out again in the middle of its own layout.
  func finish() {
    var pause: UInt32 = 100
    while isRunning { usleep(pause); pause = min(pause * 2, 4000) }
  }
}
