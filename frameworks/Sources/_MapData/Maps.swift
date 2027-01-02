import Foundation
import FoundationNetworking

// Where the detail of the map comes from. SIM_MAPS says it:
//   (not set)              OpenFreeMap, or Overture Maps where that can't be reached
//   none                   only the built-in map, and no requests
//   openfreemap, overture  one of the two
//   https://…              a server: a TileJSON, or an address with {z}, {x} and {y} of vector tiles, or a .pmtiles file
//   /path/city.pmtiles     a file, or file:///path/{z}/{x}/{y}.pbf for a folder
// Servers learn which tiles a map shows, and nothing else. Tiles are kept in ~/.cache/tapsim/maps for 30 days.

/// A part of the data, for sources that keep them apart.
public enum Theme: String, Sendable, CaseIterable { case all, base, transportation, buildings, divisions, places, addresses }
public struct TileKey: Hashable, Sendable {
  public var theme: Theme, id: TileID
  public init(_ theme: Theme, _ id: TileID) { self.theme = theme; self.id = id }
}

public enum MapFailure: Error { case offline, notFound }

/// Runs a request to its end. Call it from a thread that may wait.
func fetch(_ url: URL, bytes: Range<Int>? = nil, timeout: Double = 20) throws -> Data {
  if url.isFileURL { do { return try Data(contentsOf: url) } catch { throw MapFailure.notFound } }
  var request = URLRequest(url: url, timeoutInterval: timeout)
  // Generic on purpose: a server learns nothing about who runs this, or which app.
  request.setValue("map-client/1.0", forHTTPHeaderField: "User-Agent")
  if let bytes { request.setValue("bytes=\(bytes.lowerBound)-\(bytes.upperBound - 1)", forHTTPHeaderField: "Range") }
  final class Box: @unchecked Sendable { var result: Result<Data, any Error> = .failure(MapFailure.offline) }
  let box = Box(), done = DispatchSemaphore(value: 0)
  Maps.session.dataTask(with: request) { data, response, error in
    let status = (response as? HTTPURLResponse)?.statusCode ?? 0
    if let data, status == (bytes == nil ? 200 : 206) { box.result = .success(data) }
    else if status == 404 || status == 204 || status == 410 { box.result = .failure(MapFailure.notFound) }
    done.signal()
  }.resume()
  done.wait()
  return try box.result.get()
}

/// Something that has tiles.
protocol TileSource: AnyObject, Sendable {
  /// Names the folder of the kept tiles.
  var key: String { get }
  /// Who made the map, as their licenses ask to show.
  var credit: String { get }
  /// The level of the map that is best for a zoom, and nil where the built-in map does.
  func level(of theme: Theme, for zoom: Double) -> Int?
  var themes: [Theme] { get }
  func tile(_ key: TileKey) throws -> Tile?
}

/// A server or a file with one kind of tiles.
final class VectorSource: TileSource, @unchecked Sendable {
  let key: String, credit: String, themes = [Theme.all]
  private let load: (TileID) throws -> Data?, levels: ClosedRange<Int>
  init(key: String, credit: String, levels: ClosedRange<Int>, load: @escaping (TileID) throws -> Data?) { self.key = key; self.credit = credit; self.levels = levels; self.load = load }
  func level(of theme: Theme, for zoom: Double) -> Int? {
    let level = min(Int(zoom.rounded(.down)), levels.upperBound)
    return zoom < 5.5 || level < levels.lowerBound ? nil : level
  }
  func tile(_ key: TileKey) throws -> Tile? { try load(key.id).map { try Tile(id: key.id, vectorTile: $0) } }

  /// From an address with {z}, {x} and {y}.
  static func address(_ template: String, _ id: TileID) -> URL? {
    URL(string: template.replacingOccurrences(of: "{z}", with: "\(id.z)").replacingOccurrences(of: "{x}", with: "\(id.x)").replacingOccurrences(of: "{y}", with: "\(id.y)")
      .replacingOccurrences(of: "{-y}", with: "\((1 << id.z) - 1 - id.y)").replacingOccurrences(of: "{s}", with: ["a", "b", "c"][(id.x + id.y) % 3])
      .replacingOccurrences(of: "{r}", with: "@2x").replacingOccurrences(of: "{ratio}", with: "2"))
  }
  convenience init(key: String, template: String, credit: String, levels: ClosedRange<Int>) {
    self.init(key: key, credit: credit, levels: levels) { id in
      guard let url = Self.address(template, id) else { throw MapFailure.notFound }
      do { return try fetch(url) } catch MapFailure.notFound { return nil }
    }
  }
  convenience init(key: String, tileJSON url: URL, timeout: Double = 20) throws {
    guard let json = try? JSONSerialization.jsonObject(with: fetch(url, timeout: timeout)) as? [String: Any], let template = (json["tiles"] as? [String])?.first else { throw MapFailure.offline }
    let low = max(0, (json["minzoom"] as? NSNumber)?.intValue ?? 0), high = min(22, (json["maxzoom"] as? NSNumber)?.intValue ?? 14)
    let credit = (json["attribution"] as? String)?.replacingOccurrences(of: "<[^>]*>", with: "", options: .regularExpression).replacingOccurrences(of: "&copy;", with: "©")
    self.init(key: key, template: template, credit: credit ?? "© OpenStreetMap contributors", levels: low...max(low, high))
  }
  convenience init(key: String, file: PMTiles) throws {
    guard file.holdsVectors else { throw Corrupt() }
    self.init(key: key, credit: "© OpenStreetMap contributors", levels: file.minZoom...max(file.minZoom, file.maxZoom)) { try file.tile($0) }
  }
}

/// Overture Maps publishes each theme as a file of its own. https://docs.overturemaps.org
final class OvertureSource: TileSource, @unchecked Sendable {
  let key = "overture", credit = "© OpenStreetMap contributors, Overture Maps Foundation"
  let themes = [Theme.base, .divisions, .transportation, .buildings, .places]
  private static let server = "https://overturemaps-extras-us-west-2.s3.us-west-2.amazonaws.com/"
  private let release: String, lock = NSLock()
  private var files: [Theme: PMTiles] = [:]
  init(timeout: Double = 20) throws {
    let list = String(decoding: try fetch(URL(string: Self.server + "?list-type=2&prefix=tiles/&delimiter=/")!, timeout: timeout), as: UTF8.self)
    let releases = list.components(separatedBy: "<Prefix>tiles/").compactMap { $0.components(separatedBy: "/</Prefix>").first }.filter { $0.first?.isNumber == true && $0.count < 20 }
    guard let last = releases.max() else { throw MapFailure.offline }
    release = last
  }
  func level(of theme: Theme, for zoom: Double) -> Int? {
    // Below this, tiles hold far more than a small map can show.
    guard zoom >= 10 else { return nil }
    let level = Int(zoom.rounded(.down))
    return switch theme {
    case .base: min(level, 13)
    case .divisions: min(level, 12)
    case .buildings: zoom >= 14 ? 14 : nil
    case .places: zoom >= 15.5 ? 14 : nil
    // Only the last level says what kind of road each one is.
    case .transportation: zoom >= 12 ? 14 : level
    default: min(level, 14)
    }
  }
  func tile(_ key: TileKey) throws -> Tile? {
    let file = try lock.withLock { () -> PMTiles in
      if let file = files[key.theme] { return file }
      let url = URL(string: Self.server + "tiles/\(release)/\(key.theme.rawValue).pmtiles")!, file = try PMTiles { try fetch(url, bytes: $0, timeout: 60) }
      files[key.theme] = file
      return file
    }
    return try file.tile(key.id).map { try Tile(id: key.id, vectorTile: $0, overture: true) }
  }
}

public final class Maps: @unchecked Sendable {
  public static let shared = Maps(setting: ProcessInfo.processInfo.environment["SIM_MAPS"] ?? "")
  static let session: URLSession = {
    let configuration = URLSessionConfiguration.ephemeral
    configuration.httpMaximumConnectionsPerHost = 6
    return URLSession(configuration: configuration)
  }()

  private enum State { case unknown, looking, found(any TileSource), failed(Date) }
  private enum Slot { case loading, ready(Tile?), failed(Date) }
  private let setting: String, lock = NSLock(), workers = OperationQueue(), folder: URL?
  private var state = State.unknown, slots: [TileKey: Slot] = [:], used: [TileKey: Int] = [:], clock = 0
  private var listeners: [Int: @Sendable () -> Void] = [:], next = 0
  private static let patience = 30.0  // seconds until a failed request is tried again

  public init(setting: String, folder: URL? = Maps.standardFolder) {
    self.setting = setting; self.folder = folder
    workers.maxConcurrentOperationCount = 8
    if setting == "none" || setting == "offline" || ProcessInfo.processInfo.environment["SIM_NETWORK"] == "none" && !Self.isLocal(setting) { state = .failed(.distantFuture) }
    else if let folder { DispatchQueue.global(qos: .utility).asyncAfter(deadline: .now() + 5) { Self.tidy(folder) } }
  }
  /// Files on this machine don't need a network.
  static func isLocal(_ setting: String) -> Bool { setting.hasPrefix("/") || setting.hasPrefix("file:") }
  /// Of the person's own home, since HOME is the app's folder.
  public static let standardFolder: URL? = getpwuid(getuid()).flatMap { $0.pointee.pw_dir }.map { URL(fileURLWithPath: String(cString: $0)).appendingPathComponent(".cache/tapsim/maps") }

  /// An address of pictures instead of vector tiles.
  public var credit: String { source?.credit ?? "" }
  var source: (any TileSource)? { lock.withLock { if case .found(let source) = state { source } else { nil } } }

  /// Calls back, on any thread, whenever there is something new to draw.
  public func listen(_ listener: @escaping @Sendable () -> Void) -> Int { lock.withLock { next += 1; listeners[next] = listener; return next } }
  public func stopListening(_ token: Int) { lock.withLock { listeners[token] = nil } }
  func tell() { for listener in lock.withLock({ Array(listeners.values) }) { listener() } }

  public struct Answer: Sendable {
    /// In the order in which they are drawn: large ones first.
    public var tiles: [Tile] = []
    /// Tiles whose ground is covered: the built-in map doesn't show through there.
    public var ground: Set<TileID> = []
    /// Nothing is on its way any more.
    public var isComplete = true
    public var failed = false
    /// Small places, which can come later than the rest, are on their way.
    public var awaitsPlaces = false
    public init() {}
  }
  /// What is there now for a part of the world, whose sides are 1 long. Starts to load the rest.
  public func tiles(from low: SIMD2<Double>, to high: SIMD2<Double>, zoom: Double) -> Answer {
    var answer = Answer()
    guard zoom >= 5.5 else { return answer }
    guard let source = found(start: true) else {
      lock.withLock { if case .looking = state { answer.isComplete = false } else if case .failed(let when) = state { answer.failed = when != .distantFuture } }
      return answer
    }
    for theme in source.themes {
      guard let level = source.level(of: theme, for: zoom) else { continue }
      let a = TileID(z: level, at: low), b = TileID(z: level, at: high)
      guard (b.x - a.x + 1) * (b.y - a.y + 1) <= 110 else { continue }
      var empty: [TileID] = [], hasSome = false
      for x in a.x...b.x {
        for y in a.y...b.y {
          let key = TileKey(theme, .init(z: level, x: x, y: y))
          switch slot(key, source) {
          case .ready(let tile):
            if let tile { hasSome = true; answer.tiles.append(tile) }
            if theme == .all || theme == .base { if tile != nil { answer.ground.insert(key.id) } else if level > 9 { empty.append(key.id) } }
          case .loading: if theme != .places { answer.isComplete = false } else { answer.awaitsPlaces = true }
          case .failed: answer.failed = true
          }
        }
      }
      // Where a server has nothing from far away or all around, as outside of a map of one region, the built-in map is better than empty land.
      if hasSome { answer.ground.formUnion(empty) }
    }
    return answer
  }
  /// One tile, waiting for it. For searches and routes, which ask from a thread of their own.
  public func tile(_ theme: Theme, _ id: TileID) throws -> Tile? {
    guard let source = try waitForSource() else { throw MapFailure.offline }
    let key = TileKey(source.themes == [.all] ? .all : theme, id)
    if case .ready(let tile)? = lock.withLock({ slots[key] }) { return tile }
    let tile = try load(key, source)
    keep(key, .ready(tile))
    return tile
  }
  func waitForSource() throws -> (any TileSource)? {
    for _ in 0..<400 {
      if let source = found(start: true) { return source }
      if case .failed = lock.withLock({ state }) { return nil }
      Thread.sleep(forTimeInterval: 0.05)
    }
    return nil
  }

  // MARK: The source

  private func found(start: Bool) -> (any TileSource)? {
    lock.withLock {
      switch state {
      case .found(let source): return source
      case .looking: return nil
      case .failed(let when) where Date().timeIntervalSince(when) < Self.patience: return nil
      default: break
      }
      if start {
        state = .looking
        Thread.detachNewThread { [self] in
          let source = try? look()
          lock.withLock { state = source.map { .found($0) } ?? .failed(Date()) }
          tell()
        }
      }
      return nil
    }
  }
  private func look() throws -> any TileSource {
    func openFreeMap() throws -> any TileSource { try VectorSource(key: "openfreemap", tileJSON: URL(string: "https://tiles.openfreemap.org/planet")!, timeout: setting.isEmpty ? 6 : 20) }
    switch setting {
    case "": do { return try openFreeMap() } catch { return try OvertureSource() }
    case "openfreemap": return try openFreeMap()
    case "overture": return try OvertureSource()
    default:
      // The folder's name must differ between sources, and stay the same from one start to the next.
      let key = setting.hasPrefix("file:") ? "" : "own-" + String(setting.utf8.reduce(5381 as UInt64) { $0 &* 33 ^ UInt64($1) }, radix: 36)
      if setting.contains("{z}") { return VectorSource(key: key, template: setting, credit: "© OpenStreetMap contributors", levels: 0...14) }
      if setting.hasPrefix("http://") || setting.hasPrefix("https://") {
        guard let url = URL(string: setting) else { throw MapFailure.notFound }
        return url.path.hasSuffix(".pmtiles") ? try VectorSource(key: key, file: PMTiles { try fetch(url, bytes: $0, timeout: 60) }) : try VectorSource(key: key, tileJSON: url)
      }
      let file = try FileHandle(forReadingFrom: URL(fileURLWithPath: setting)), lock = NSLock()
      return try VectorSource(key: "", file: PMTiles { range in try lock.withLock { try file.seek(toOffset: UInt64(range.lowerBound)); return try file.read(upToCount: range.count) ?? Data() } })
    }
  }

  // MARK: Tiles

  private func slot(_ key: TileKey, _ source: any TileSource) -> Slot {
    lock.withLock {
      clock += 1; used[key] = clock
      switch slots[key] {
      case .failed(let when)? where Date().timeIntervalSince(when) > Self.patience: break
      case let slot?: return slot
      case nil: break
      }
      slots[key] = .loading
      workers.addOperation { [self] in
        do { keep(key, .ready(try load(key, source))) } catch { keep(key, .failed(Date())) }
        tell()
      }
      return .loading
    }
  }
  private func keep(_ key: TileKey, _ slot: Slot) {
    lock.withLock {
      slots[key] = slot; clock += 1; used[key] = clock
      guard slots.count > 400 else { return }
      for (old, _) in used.sorted(by: { $0.value < $1.value }).prefix(100) { if case .loading? = slots[old] { continue }; slots[old] = nil; used[old] = nil }
    }
  }
  private func load(_ key: TileKey, _ source: any TileSource) throws -> Tile? {
    let file = source.key.isEmpty ? nil : folder?.appendingPathComponent("\(source.key)/\(key.theme.rawValue)-\(key.id.z)-\(key.id.x)-\(key.id.y)")
    if let file, let age = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.modificationDate] as? Date, Date().timeIntervalSince(age) < Self.lifetime, let data = try? Data(contentsOf: file) {
      if data.isEmpty { return nil }
      if let tile = try? data.withUnsafeBytes({ try Tile(id: key.id, compressed: $0) }) { return tile }
    }
    let tile = try source.tile(key)
    if let file {
      try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try? (tile?.encoded() ?? Data()).write(to: file, options: .atomic)
    }
    return tile
  }
  static let lifetime = 30 * 86400.0
  /// Removes tiles that are too old, and the oldest ones above 500 MB.
  private static func tidy(_ folder: URL) {
    let keys: Set<URLResourceKey> = [.contentModificationDateKey, .fileSizeKey, .isRegularFileKey]
    guard let all = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: Array(keys)) else { return }
    var files: [(url: URL, date: Date, size: Int)] = [], total = 0
    for case let url as URL in all { if let v = try? url.resourceValues(forKeys: keys), v.isRegularFile == true { files.append((url, v.contentModificationDate ?? .distantPast, v.fileSize ?? 0)) } }
    for file in files.sorted(by: { $0.date > $1.date }) {
      total += file.size
      if total > 500 << 20 || Date().timeIntervalSince(file.date) > lifetime { try? FileManager.default.removeItem(at: file.url) }
    }
  }

  // MARK: Pictures, for the app's own tiles

  /// A file from a server, waiting for it.
  public static func download(_ url: URL) throws -> Data { try fetch(url) }
  public static func address(_ template: String, _ id: TileID) -> URL? { VectorSource.address(template, id) }

  /// The built-in tiles for a part of the world.
  public static func builtIn(from low: SIMD2<Double>, to high: SIMD2<Double>, zoom: Double) -> [Tile] {
    let level = World.level(for: Int(zoom.rounded(.down))), a = TileID(z: level, at: low), b = TileID(z: level, at: high)
    return (a.x...b.x).flatMap { x in (a.y...b.y).compactMap { y in builtIn(.init(z: level, x: x, y: y)) } }
  }
  private nonisolated(unsafe) static let memory = NSCache<NSString, Box>()
  private final class Box { let tile: Tile?; init(_ tile: Tile?) { self.tile = tile } }
  static func builtIn(_ id: TileID) -> Tile? {
    let name = "\(id.z)/\(id.x)/\(id.y)" as NSString
    if let box = memory.object(forKey: name) { return box.tile }
    var tile = World.tile(id), more: [Feature] = []
    let cities = id.z == World.fine ? World.cities(in: id) : World.cities.prefix(3000).filter { $0.rank <= 5 && TileID(z: id.z, at: $0.place) == id }
    for city in cities {
      var f = Feature(kind: .city)
      f.name = city.name; f.rank = city.rank; f.extra = city.capital; f.parts = [[SIMD2<Float>((city.place - id.origin) / id.side)]]
      more.append(f)
    }
    if !more.isEmpty { tile = Tile(id: id, features: (tile?.features ?? []) + more) }
    memory.setObject(Box(tile), forKey: name)
    return tile
  }
}
