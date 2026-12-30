import Foundation

/// Pictures of the earth from above, as squares of 256 pixels. They come from open servers, and only when an app shows such a map.
public final class Imagery: @unchecked Sendable {
  public static let shared: Imagery = {
    let environment = ProcessInfo.processInfo.environment
    return Imagery(setting: environment["SIM_MAP_IMAGERY"] ?? "", maps: environment["SIM_MAPS"] ?? "")
  }()

  private struct Source: Sendable {
    var key: String, template: String, credit: String, levels: ClosedRange<Int>
    /// How many levels further its last pictures are stretched.
    var stretch: Int
    var holds: @Sendable (TileID) -> Bool = { _ in true }
  }
  public enum Answer {
    /// The square itself, or a larger one around it. The last says whether nothing better is on its way.
    case ready(TileID, Data, isLast: Bool), loading, nothing
  }
  private enum Slot { case loading, ready(Data), nothing, failed(Date) }
  private struct Key: Hashable { var source: Int, id: TileID }

  private let sources: [Source], folder: URL?, lock = NSLock(), workers = OperationQueue()
  private var slots: [Key: Slot] = [:], used: [Key: Int] = [:], round = 0
  /// Called on any thread when a picture came.
  private let tell: @Sendable () -> Void
  public var isOn: Bool { !sources.isEmpty }

  /// `maps` is the setting for the map itself: whoever chose a source of their own for that gets no requests to other servers.
  public init(setting: String, maps: String, folder: URL? = Maps.standardFolder, tell: (@Sendable () -> Void)? = nil) {
    self.folder = folder; self.tell = tell ?? { Maps.shared.tell() }
    workers.maxConcurrentOperationCount = 6
    let isOffline = ProcessInfo.processInfo.environment["SIM_NETWORK"] == "none"
    if setting.contains("{z}") {
      // Addresses, best first, with "; " between them. Who has to be named comes after a bar.
      sources = setting.components(separatedBy: "; ").compactMap { one in
        let parts = one.split(separator: "|", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) }
        guard let address = parts.first, address.contains("{z}") else { return nil }
        let isFile = address.hasPrefix("file:"), key = isFile ? "" : "imagery-own-" + String(address.utf8.reduce(5381 as UInt64) { $0 &* 33 ^ UInt64($1) }, radix: 36)
        return isOffline && !isFile ? nil : Source(key: key, template: address, credit: parts.count > 1 ? parts[1] : "", levels: 0...19, stretch: 3)
      }
    } else if setting.isEmpty, !isOffline, ["", "openfreemap", "overture"].contains(maps) {
      sources = [
        Source(key: "imagery-usgs", template: "https://basemap.nationalmap.gov/arcgis/rest/services/USGSImageryOnly/MapServer/tile/{z}/{y}/{x}", credit: "USGS National Geospatial Program", levels: 9...16, stretch: 4, holds: Self.isAmerican),
        Source(key: "imagery-nasa", template: "https://gibs.earthdata.nasa.gov/wmts/epsg3857/best/BlueMarble_ShadedRelief_Bathymetry/default/GoogleMapsCompatible_Level8/{z}/{y}/{x}.jpeg", credit: "NASA GIBS", levels: 0...8, stretch: 3),
      ]
    } else { sources = [] }
  }

  /// The states, Alaska, Hawaii and Puerto Rico, roughly.
  private static let america: [(low: SIMD2<Double>, high: SIMD2<Double>)] = [(49.4, -124.9, 24.4, -66.9), (71.5, -168.5, 54.5, -140.9), (60.5, -141, 54.5, -129.9), (22.4, -160.6, 18.8, -154.7), (18.6, -67.4, 17.6, -65.2)].map {
    (World.place(latitude: $0.0, longitude: $0.1), World.place(latitude: $0.2, longitude: $0.3))
  }
  public static func isAmerican(_ id: TileID) -> Bool {
    let a = id.origin, b = a + id.side
    guard america.contains(where: { a.x < $0.high.x && b.x > $0.low.x && a.y < $0.high.y && b.y > $0.low.y }) else { return false }
    // Near the borders, a square belongs to whom its middle or a corner belongs to. The map of the world is rough, so the sea counts too.
    return [(a + b) / 2, a, b, SIMD2(a.x, b.y), SIMD2(b.x, a.y)].contains { p in let country = World.country(at: p); return country == nil || country == "US" || country == "PR" }
  }

  /// The next picture is drawn. Requests for squares that no recent one wanted are dropped.
  public func begin() { lock.withLock { round += 1 } }
  /// What there is for a square, from the best source that has it. Starts to load it.
  public func picture(_ id: TileID) -> Answer {
    for (i, source) in sources.enumerated() where source.holds(id) && id.z >= source.levels.lowerBound && id.z <= source.levels.upperBound + source.stretch {
      var own = id.ancestor(at: source.levels.upperBound)
      // Where there are no closer pictures, those from a little further away are stretched.
      let last = max(own.z - 3, source.levels.lowerBound)
      while true {
        let slot = slot(Key(source: i, id: own))
        switch slot {
        case .ready(let data): return .ready(own, data, isLast: true)
        case .loading, .failed:
          var isLast = false
          if case .failed = slot { isLast = true }
          // Until then, a larger square that is there
          for level in stride(from: own.z - 1, through: max(own.z - 5, 0), by: -1) {
            let up = id.ancestor(at: level)
            for j in sources.indices { if case .ready(let data)? = lock.withLock({ slots[Key(source: j, id: up)] }) { return .ready(up, data, isLast: isLast) } }
          }
          if !isLast { return .loading }
        case .nothing where own.z > last: own = own.ancestor(at: own.z - 1); continue
        case .nothing: break
        }
        break
      }
    }
    return .nothing
  }
  /// What lies below a picture that is partly clear, as those of coasts are: from the last source, however far it has to be stretched.
  public func ground(_ id: TileID) -> Answer {
    guard sources.count > 1, let source = sources.last else { return .nothing }
    for level in stride(from: min(id.z, source.levels.upperBound), through: source.levels.lowerBound, by: -1) {
      let own = id.ancestor(at: level)
      switch slot(Key(source: sources.count - 1, id: own)) {
      case .ready(let data): return .ready(own, data, isLast: true)
      case .loading: return .loading
      case .failed: return .nothing
      case .nothing: continue
      }
    }
    return .nothing
  }
  /// Who made a picture that `picture` gave.
  public func credit(_ from: TileID) -> String { lock.withLock { sources.indices.first { if case .ready? = slots[Key(source: $0, id: from)] { true } else { false } }.map { sources[$0].credit } ?? "" } }

  private func slot(_ key: Key) -> Slot {
    lock.withLock {
      used[key] = round
      switch slots[key] {
      case .failed(let when)? where Date().timeIntervalSince(when) > 30: break
      case let slot?: return slot
      case nil: break
      }
      slots[key] = .loading
      workers.addOperation { [self] in
        let isWanted = lock.withLock { () -> Bool in
          if round - (used[key] ?? 0) <= 3 { return true }
          slots[key] = nil; used[key] = nil
          return false
        }
        guard isWanted else { return }
        let new: Slot
        do { new = try load(key).map { .ready($0) } ?? .nothing } catch { new = .failed(Date()) }
        lock.withLock {
          slots[key] = new
          if slots.count > 900 { for (old, _) in used.sorted(by: { $0.value < $1.value }).prefix(300) { if case .loading? = slots[old] { continue }; slots[old] = nil; used[old] = nil } }
        }
        tell()
      }
      return .loading
    }
  }
  private func load(_ key: Key) throws -> Data? {
    let source = sources[key.source], file = source.key.isEmpty ? nil : folder?.appendingPathComponent("\(source.key)/\(key.id.z)-\(key.id.x)-\(key.id.y)")
    if let file, let age = (try? FileManager.default.attributesOfItem(atPath: file.path))?[.modificationDate] as? Date, Date().timeIntervalSince(age) < Maps.lifetime, let data = try? Data(contentsOf: file) { return data.isEmpty ? nil : data }
    guard let url = VectorSource.address(source.template, key.id) else { return nil }
    var data: Data?
    do { data = try fetch(url) } catch MapFailure.notFound {}
    // Some servers answer with a page that says there is no picture.
    if data?.first == UInt8(ascii: "<") || data?.isEmpty == true { data = nil }
    if let file {
      try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
      try? (data ?? Data()).write(to: file, options: .atomic)
    }
    return data
  }
}
