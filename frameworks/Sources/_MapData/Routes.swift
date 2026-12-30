import Foundation

// Finds ways for MKDirections, along the roads in the tiles. Short ways use the most detailed tiles, long ones coarser tiles with detail at both
// ends. SIM_MAP_ROUTES names a server of one's own instead, which speaks OSRM's language, and SIM_MAP_ANSWERS a file with answers for tests.

public enum Travel: String, Sendable { case driving, walking, cycling }

public struct Route: Sendable {
  public struct Step: Sendable { public var instructions = "", notice = "", distance = 0.0, time = 0.0, points: [SIMD2<Double>] = [] }
  public var name = "", distance = 0.0, time = 0.0, notices: [String] = [], points: [SIMD2<Double>] = [], steps: [Step] = [], hasHighways = false
}

public enum Routes {
  /// Blocks. The fastest first. Throws `notFound` where no road leads from one place to the other.
  public static func find(from a: SIMD2<Double>, to b: SIMD2<Double>, by travel: Travel, alternatives: Bool = false, avoidsHighways: Bool = false) throws -> [Route] {
    if let given = try Places.givenRoutes() {
      let fitting = given.filter { ($0["transport"] as? String).map { $0 == travel.rawValue } ?? true && near($0["from"], a) && near($0["to"], b) }
      if !fitting.isEmpty { return (alternatives ? fitting : [fitting[0]]).map { route($0, from: a, to: b) } }
    }
    if Places.isCutOff { throw MapFailure.offline }
    if let server = ProcessInfo.processInfo.environment["SIM_MAP_ROUTES"] { return try ask(server, a, b, travel, alternatives) }
    let far = World.distance(a, b)
    guard far < 5_000_000 else { throw MapFailure.notFound }
    var graph = try Graph(from: a, to: b, by: travel, wide: false, avoidsHighways: avoidsHighways)
    var ways = graph.ways(alternatives: alternatives)
    // A bay or a mountain can be in the way.
    if ways.isEmpty { graph = try Graph(from: a, to: b, by: travel, wide: true, avoidsHighways: avoidsHighways); ways = graph.ways(alternatives: alternatives) }
    guard !ways.isEmpty else { throw MapFailure.notFound }
    return ways.map(graph.route)
  }

  // MARK: Answers of others

  private static func points(_ json: Any?) -> [SIMD2<Double>] {
    (json as? [[Any]] ?? []).compactMap { p in
      guard p.count >= 2, let latitude = Places.number(p[0]), let longitude = Places.number(p[1]) else { return nil }
      return World.place(latitude: latitude, longitude: longitude)
    }
  }
  /// An end that isn't given fits everywhere.
  private static func near(_ json: Any?, _ p: SIMD2<Double>) -> Bool { points([json as? [Any] ?? []]).first.map { World.distance($0, p) < 500 } ?? true }
  private static func route(_ json: [String: Any], from a: SIMD2<Double>, to b: SIMD2<Double>) -> Route {
    var route = Route()
    route.points = points(json["points"]); if route.points.count < 2 { route.points = [a, b] }
    route.name = json["name"] as? String ?? ""; route.notices = json["notices"] as? [String] ?? []
    route.distance = Places.number(json["distance"]) ?? length(route.points); route.time = Places.number(json["time"]) ?? route.distance / 12
    route.steps = (json["steps"] as? [[String: Any]] ?? []).map { step in
      let line = points(step["points"])
      return .init(instructions: step["instructions"] as? String ?? "", notice: step["notice"] as? String ?? "", distance: Places.number(step["distance"]) ?? length(line), time: Places.number(step["time"]) ?? 0, points: line)
    }
    if route.steps.isEmpty { route.steps = [.init(instructions: "Arrive at the destination", distance: route.distance, time: route.time, points: route.points)] }
    return route
  }
  static func length(_ line: [SIMD2<Double>]) -> Double { zip(line, line.dropFirst()).reduce(0) { $0 + World.distance($1.0, $1.1) } }

  /// http://project-osrm.org/docs/v5.24.0/api/#route-service
  private static func ask(_ server: String, _ a: SIMD2<Double>, _ b: SIMD2<Double>, _ travel: Travel, _ alternatives: Bool) throws -> [Route] {
    func text(_ p: SIMD2<Double>) -> String { let c = World.coordinate(p); return String(format: "%.6f,%.6f", c.longitude, c.latitude) }
    let base = server.hasSuffix("/") ? String(server.dropLast()) : server
    guard let url = URL(string: "\(base)/route/v1/\(travel.rawValue)/\(text(a));\(text(b))?overview=full&geometries=geojson&steps=true&alternatives=\(alternatives)") else { throw MapFailure.notFound }
    let json = try JSONSerialization.jsonObject(with: fetch(url)) as? [String: Any]
    func line(_ json: [String: Any]) -> [SIMD2<Double>] {
      ((json["geometry"] as? [String: Any])?["coordinates"] as? [[Any]] ?? []).compactMap { p in
        guard p.count >= 2, let longitude = Places.number(p[0]), let latitude = Places.number(p[1]) else { return nil }
        return World.place(latitude: latitude, longitude: longitude)
      }
    }
    let routes = (json?["routes"] as? [[String: Any]] ?? []).map { found in
      var route = Route(), roads: [String: Double] = [:]
      route.points = line(found); route.distance = Places.number(found["distance"]) ?? 0; route.time = Places.number(found["duration"]) ?? 0
      for step in (found["legs"] as? [[String: Any]] ?? []).flatMap({ $0["steps"] as? [[String: Any]] ?? [] }) {
        let maneuver = step["maneuver"] as? [String: Any] ?? [:], name = (step["name"] as? String).flatMap { $0.isEmpty ? nil : $0 } ?? step["ref"] as? String ?? "", distance = Places.number(step["distance"]) ?? 0
        let turn: Turn = switch maneuver["modifier"] as? String ?? "" {
        case "left": .left case "right": .right case "sharp left": .sharpLeft case "sharp right": .sharpRight case "slight left": .slightLeft case "slight right": .slightRight case "uturn": .back default: .straight
        }
        let type = maneuver["type"] as? String ?? ""
        roads[name, default: 0] += distance
        route.steps.append(.init(instructions: type == "depart" ? depart(name) : type == "arrive" ? "Arrive at the destination" : say(turn, onto: name, isRamp: type == "on ramp" || type == "off ramp", merges: type == "merge", exit: Places.number(maneuver["exit"]).map { Int($0) }),
                                 distance: distance, time: Places.number(step["duration"]) ?? 0, points: line(step)))
      }
      route.name = roads.filter { !$0.key.isEmpty }.max { $0.value < $1.value }?.key ?? ""
      return route
    }
    guard !routes.isEmpty else { throw MapFailure.notFound }
    return routes
  }

  // MARK: Words

  enum Turn { case straight, slightLeft, slightRight, left, right, sharpLeft, sharpRight, back }
  static func depart(_ name: String) -> String { name.isEmpty ? "Proceed to the route" : "Proceed to \(name)" }
  static func say(_ turn: Turn, onto name: String, isRamp: Bool = false, merges: Bool = false, exit: Int? = nil) -> String {
    let onto = name.isEmpty ? "" : " onto \(name)"
    if let exit { return "At the roundabout, take exit \(exit)\(onto)" }
    if isRamp { return "Take the ramp" + (turn == .left || turn == .slightLeft ? " on the left" : turn == .right || turn == .slightRight ? " on the right" : "") + onto }
    if merges { return "Merge\(onto)" }
    return switch turn {
    case .straight: "Continue\(onto)"
    case .slightLeft: "Slight left\(onto)"
    case .slightRight: "Slight right\(onto)"
    case .left: "Turn left\(onto)"
    case .right: "Turn right\(onto)"
    case .sharpLeft: "Sharp left\(onto)"
    case .sharpRight: "Sharp right\(onto)"
    case .back: "Make a U-turn\(onto)"
    }
  }
  static func turn(_ a: SIMD2<Double>, _ b: SIMD2<Double>, _ c: SIMD2<Double>, _ d: SIMD2<Double>) -> Turn {
    let u = b - a, v = d - c, angle = atan2(u.x * v.y - u.y * v.x, u.x * v.x + u.y * v.y) * 180 / .pi  // y points down, so right is positive
    return switch angle {
    case ..<(-165): .back case ..<(-120): .sharpLeft case ..<(-45): .left case ..<(-18): .slightLeft
    case ...18: .straight case ...45: .slightRight case ...120: .right case ...165: .sharpRight default: .back
    }
  }
}

/// Names of the streets that run along a road: OpenMapTiles sends the names as lines of their own, and sidewalks have none.
struct StreetNames {
  private var cells: [SIMD2<Int32>: [(SIMD2<Float>, SIMD2<Float>, String)]] = [:]
  private static let count: Float = 48
  var isEmpty: Bool { cells.isEmpty }
  /// How far away the name may be, in 1/4096 of a tile.
  private let reach: Float
  init(_ tile: Tile, reach: Float = 5, ofStreets: Bool = false) {
    self.reach = reach
    for f in tile.features where (ofStreets ? f.kind != .path && f.kind != .motorway && !f.name.isEmpty : f.rank == 255) && f.kind.isRoad {
      let label = f.name.isEmpty ? f.extra : f.name
      if label.isEmpty { continue }
      for part in f.parts {
        for (a, b) in zip(part, part.dropFirst()) {
          let low = SIMD2<Int32>((pointwiseMin(a, b) * Self.count).rounded(.down)), high = SIMD2<Int32>((pointwiseMax(a, b) * Self.count).rounded(.down))
          for x in low.x...high.x { for y in low.y...high.y { cells[SIMD2(x, y), default: []].append((a, b, label)) } }
        }
      }
    }
  }
  func name(from a: SIMD2<Float>, to b: SIMD2<Float>) -> String? {
    let p = (a + b) / 2, d = b - a, cell = SIMD2<Int32>((p * Self.count).rounded(.down))
    var best: (String, Float)?
    for x: Int32 in -1...1 {
      for y: Int32 in -1...1 {
        for (u, v, label) in cells[SIMD2(cell.x + x, cell.y + y)] ?? [] {
          let e = v - u, l = e.x * e.x + e.y * e.y, cross = abs(d.x * e.y - d.y * e.x), t = l == 0 ? 0 : min(max(((p.x - u.x) * e.x + (p.y - u.y) * e.y) / l, 0), 1), o = u + e * t - p, far = o.x * o.x + o.y * o.y
          // Along the road, not across it
          if far < reach * reach / (4096 * 4096), cross <= 0.3 * (l * (d.x * d.x + d.y * d.y)).squareRoot(), far < best?.1 ?? .infinity { best = (label, far) }
        }
      }
    }
    return best?.0
  }
}

/// The roads between two places. A node is a corner of a road, with whole numbers for its place: the world is 2^26 wide, which is 60 cm or less.
struct Graph {
  private struct Edge { var to: Int32, seconds: Float, meters: Float, road: Int32 }
  private struct Road { var name: Int32, kind: Kind, isRamp: Bool, isUnknown: Bool }
  private static let bits = 26, unit = 1 / Double(1 << 26)
  private var places: [SIMD2<Int32>] = [], ids: [UInt64: Int32] = [:], links: [(from: Int32, edge: Edge)] = [], roads: [Road] = [], names: [String] = [""], nameIDs: [String: Int32] = ["": 0]
  private var starts: [Int32] = [], edges: [Edge] = [], a: SIMD2<Double>, b: SIMD2<Double>, source: Int32 = 0, target: Int32 = 0, travel: Travel, avoidsHighways: Bool, scale: Double

  // MARK: Reading the tiles

  init(from a: SIMD2<Double>, to b: SIMD2<Double>, by travel: Travel, wide: Bool, avoidsHighways: Bool) throws {
    self.a = a; self.b = b; self.travel = travel; self.avoidsHighways = avoidsHighways
    // The smaller of the two, so that the search never thinks a way longer than it is.
    scale = min(World.meters(at: a), World.meters(at: b)) * Self.unit * 0.95
    let maps = Maps.shared
    guard let tiles = try maps.waitForSource() else { throw MapFailure.offline }
    let theme: Theme = tiles.themes == [.all] ? .all : .transportation
    guard let finest = tiles.level(of: theme, for: 16) else { throw MapFailure.notFound }
    let margin = max(abs(a.x - b.x), abs(a.y - b.y)) * (wide ? 0.6 : 0.2)
    func cover(_ low: SIMD2<Double>, _ high: SIMD2<Double>, _ z: Int) -> [TileID] {
      let p = TileID(z: z, at: low), q = TileID(z: z, at: high)
      return (p.x...q.x).flatMap { x in (p.y...q.y).map { TileID(z: z, x: x, y: $0) } }
    }
    var z = finest, ids: [TileID] = []
    while true {
      let side = 1 / Double(1 << z), low = pointwiseMin(a, b) - max(margin, side * 0.4), high = pointwiseMax(a, b) + max(margin, side * 0.4)
      ids = cover(low, high, z)
      if ids.count <= (wide ? 90 : 48) || z <= 5 { break }
      z -= 1
    }
    var boxes: [(low: SIMD2<Double>, high: SIMD2<Double>)] = [], fine: [TileID] = []
    if z < finest {
      for p in [a, b] {
        let side = 1 / Double(1 << finest), id = TileID(z: finest, at: p), reach = 2
        let low = SIMD2(Double(id.x - reach), Double(id.y - reach)) * side, high = SIMD2(Double(id.x + reach + 1), Double(id.y + reach + 1)) * side
        boxes.append((low, high))
        for x in id.x - reach...id.x + reach { for y in id.y - reach...id.y + reach where !fine.contains(.init(z: finest, x: x, y: y)) { fine.append(.init(z: finest, x: x, y: y)) } }
      }
    }
    for tile in try maps.load(theme, ids) { add(tile, without: boxes, isOverture: theme != .all) }
    // Coarse lines are rounded, so roads that meet there may end a little off.
    let count = Int32(places.count), step = Int32(1 << max(Self.bits - 12 - z, 0))
    joinEnds(reach: z == finest ? step * 3 : step * 5)
    if !fine.isEmpty {
      for tile in try maps.load(theme, fine) { add(tile, without: [], isOverture: theme != .all) }
      join(upTo: count, reach: Int32(6 << (finest - z)), only: { p in boxes.contains { box in Self.isOnEdge(p, box.low, box.high) } })
    }
    guard !links.isEmpty else { throw MapFailure.notFound }
    finish()
  }
  private static func isOnEdge(_ p: SIMD2<Int32>, _ low: SIMD2<Double>, _ high: SIMD2<Double>) -> Bool {
    let l = SIMD2<Int32>((low / unit).rounded(.toNearestOrEven)), h = SIMD2<Int32>((high / unit).rounded(.toNearestOrEven))
    guard p.x >= l.x - 1, p.y >= l.y - 1, p.x <= h.x + 1, p.y <= h.y + 1 else { return false }
    return abs(p.x - l.x) < 2 || abs(p.x - h.x) < 2 || abs(p.y - l.y) < 2 || abs(p.y - h.y) < 2
  }
  private mutating func node(_ p: SIMD2<Double>) -> Int32 {
    let q = SIMD2<Int32>((p / Self.unit).rounded(.toNearestOrEven)), key = UInt64(UInt32(bitPattern: q.x)) << 32 | UInt64(UInt32(bitPattern: q.y))
    if let id = ids[key] { return id }
    let id = Int32(places.count)
    ids[key] = id; places.append(q)
    return id
  }
  /// In meters a second. Nil where one may not go.
  private static func speed(_ travel: Travel, _ kind: Kind, isRamp: Bool) -> Double? {
    if kind == .ferry { return 5 }
    guard kind.isRoad else { return nil }
    switch travel {
    case .driving:
      let kilometers: Double = switch kind {
      case .motorway: isRamp ? 55 : 100
      case .trunk: isRamp ? 45 : 70
      case .primary: 42 case .secondary: 38 case .tertiary: 33 case .minor: 24 case .service: 9 default: 0
      }
      return kilometers == 0 ? nil : kilometers / 3.6
    case .walking: return kind == .motorway ? nil : kind == .trunk ? 1.0 : 1.35
    case .cycling: return kind == .motorway || kind == .trunk ? nil : kind == .primary ? 3.8 : kind == .path ? 4 : 4.6
    }
  }
  private mutating func add(_ tile: Tile, without boxes: [(low: SIMD2<Double>, high: SIMD2<Double>)], isOverture: Bool) {
    let side = 1 / Double(1 << tile.id.z), low = SIMD2(Double(tile.id.x), Double(tile.id.y)) * side, high = low + side
    let labels = isOverture ? nil : StreetNames(tile), beside = travel == .driving || tile.id.z < 14 ? nil : StreetNames(tile, reach: Float(18 / World.meters(at: low) * Double(1 << tile.id.z) * 4096), ofStreets: true)
    for f in tile.features where f.rank != 255 && (f.kind.isRoad || f.kind == .ferry) {
      let isRamp = travel == .driving && f.flags.contains(.ramp)
      if avoidsHighways, f.kind == .motorway { continue }
      guard var speed = Self.speed(travel, f.kind, isRamp: isRamp) else { continue }
      // Overture's coarse tiles say nothing about most lines. Those are the larger roads.
      let isUnknown = isOverture && tile.id.z < 14 && f.kind == .secondary && f.name.isEmpty && f.extra.isEmpty
      if isUnknown, travel == .driving { speed = 85 / 3.6 }
      func add(_ label: String) -> Int32 {
        if nameIDs[label] == nil { nameIDs[label] = Int32(names.count); names.append(label) }
        roads.append(Road(name: nameIDs[label]!, kind: f.kind, isRamp: isRamp, isUnknown: isUnknown))
        return Int32(roads.count - 1)
      }
      var label = f.name.isEmpty ? f.extra : f.name, road = add(label)
      let asks = label.isEmpty && !isRamp && (labels?.isEmpty == false || beside?.isEmpty == false)
      let isForward = travel == .walking || !f.flags.contains(.against), isBackward = travel == .walking || !f.flags.contains(.oneWay)
      for part in f.parts {
        for (p, q) in zip(part, part.dropFirst()) {
          if asks, let name = Optional(labels?.name(from: p, to: q) ?? (f.kind == .path ? beside?.name(from: p, to: q) : nil) ?? ""), name != label { label = name; road = add(name) }
          let p = tile.world(p), q = tile.world(q)
          // Tiles reach a little over their borders. Each keeps what is its own, so that the lines of two meet at the border.
          guard let own = Self.cut(p, q, low, high) else { continue }
          var spans = [own]
          for box in boxes {
            guard let hidden = Self.cut(p, q, box.low, box.high) else { continue }
            spans = spans.flatMap { [($0.0, min($0.1, hidden.0)), (max($0.0, hidden.1), $0.1)].filter { $0.0 < $0.1 } }
          }
          for span in spans {
            let m = node(p + (q - p) * span.0), n = node(p + (q - p) * span.1)
            if m != n { link(m, n, speed: speed, road: road, isForward: isForward, isBackward: isBackward) }
          }
        }
      }
    }
  }
  /// The share of a line in a box.
  private static func cut(_ p: SIMD2<Double>, _ q: SIMD2<Double>, _ low: SIMD2<Double>, _ high: SIMD2<Double>) -> (Double, Double)? {
    var from = 0.0, to = 1.0
    let d = q - p
    for i in 0..<2 {
      if d[i] == 0 { if p[i] < low[i] || p[i] >= high[i] { return nil }; continue }
      let s = (low[i] - p[i]) / d[i], t = (high[i] - p[i]) / d[i]
      from = max(from, min(s, t)); to = min(to, max(s, t))
    }
    return from < to ? (from, to) : nil
  }
  private func meters(_ m: Int32, _ n: Int32) -> Double { let d = SIMD2<Double>(places[Int(m)] &- places[Int(n)]); return (d.x * d.x + d.y * d.y).squareRoot() * World.meters(at: SIMD2<Double>(places[Int(m)]) * Self.unit) * Self.unit }
  private mutating func link(_ m: Int32, _ n: Int32, speed: Double, road: Int32, isForward: Bool = true, isBackward: Bool = true) {
    let l = meters(m, n), seconds = Float(l / speed)
    if isForward { links.append((m, Edge(to: n, seconds: seconds, meters: Float(l), road: road))) }
    if isBackward { links.append((n, Edge(to: m, seconds: seconds, meters: Float(l), road: road))) }
  }
  /// Links coarse corners to detailed ones near them, on the border between the two.
  private mutating func join(upTo count: Int32, reach: Int32, only isWanted: (SIMD2<Int32>) -> Bool) {
    var cells: [SIMD2<Int32>: [Int32]] = [:]
    for i in count..<Int32(places.count) where isWanted(places[Int(i)]) { cells[places[Int(i)] / reach, default: []].append(i) }
    for i in 0..<count where isWanted(places[Int(i)]) {
      let cell = places[Int(i)] / reach
      for x: Int32 in -1...1 { for y: Int32 in -1...1 { for j in cells[SIMD2(cell.x + x, cell.y + y)] ?? [] where meters(i, j) <= Double(reach) * scale { link(i, j, speed: 10, road: -1) } } }
    }
  }
  /// Links the loose end of a road to a road that it almost touches.
  private mutating func joinEnds(reach: Int32) {
    var degree = [UInt8](repeating: 0, count: places.count), other = [Int32](repeating: -1, count: places.count)
    func count(_ m: Int32, _ n: Int32) { if other[Int(m)] != n { other[Int(m)] = n; degree[Int(m)] = min(degree[Int(m)] + 1, 3) } }
    for l in links { count(l.from, l.edge.to); count(l.edge.to, l.from) }
    let size = reach * 8
    var ends: [SIMD2<Int32>: [Int32]] = [:]
    for i in places.indices where degree[i] == 1 { ends[places[i] / size, default: []].append(Int32(i)) }
    guard !ends.isEmpty else { return }
    let limit = Double(reach)
    for l in links where l.edge.road >= 0 {
      let p = places[Int(l.from)], q = places[Int(l.edge.to)], low = pointwiseMin(p, q) &- reach, high = pointwiseMax(p, q) &+ reach
      for x in low.x / size...high.x / size {
        for y in low.y / size...high.y / size {
          for i in ends[SIMD2(x, y)] ?? [] where i != l.from && i != l.edge.to && other[Int(i)] != l.from && other[Int(i)] != l.edge.to {
            let c = places[Int(i)]
            guard c.x >= low.x, c.y >= low.y, c.x <= high.x, c.y <= high.y, let hit = Self.nearest(c, p, q, limit) else { continue }
            // The way along the road stays the same as without the end.
            let e = l.edge, t = Float(hit.share), gap = Float(hit.distance * scale)
            links.append((l.from, Edge(to: i, seconds: e.seconds * t + gap / 8, meters: e.meters * t + gap, road: e.road)))
            links.append((i, Edge(to: e.to, seconds: e.seconds * (1 - t) + gap / 8, meters: e.meters * (1 - t) + gap, road: e.road)))
          }
        }
      }
    }
  }
  private static func nearest(_ c: SIMD2<Int32>, _ p: SIMD2<Int32>, _ q: SIMD2<Int32>, _ limit: Double) -> (share: Double, distance: Double)? {
    let d = SIMD2<Double>(q &- p), e = SIMD2<Double>(c &- p), l = d.x * d.x + d.y * d.y, t = l == 0 ? 0 : min(max((e.x * d.x + e.y * d.y) / l, 0), 1), o = e - d * t, far = (o.x * o.x + o.y * o.y).squareRoot()
    return far <= limit ? (t, far) : nil
  }
  /// Links both places to the roads around them, and sorts the edges by where they start.
  private mutating func finish() {
    var entries: [Int: (Int32, Double)] = [:]
    for isStart in [true, false] {
      let p = isStart ? a : b, i = Int32(places.count), c = SIMD2<Int32>((p / Self.unit).rounded(.toNearestOrEven))
      places.append(c)
      var near: [(distance: Double, share: Double, link: Int)] = [], limit = 3000 / scale
      for (n, l) in links.enumerated() where l.edge.road >= 0 && roads[Int(l.edge.road)].kind != .ferry && !(travel == .driving && roads[Int(l.edge.road)].kind == .motorway) {
        guard let hit = Self.nearest(c, places[Int(l.from)], places[Int(l.edge.to)], limit) else { continue }
        near.append((hit.distance, hit.share, n))
        // The nearest can belong to a yard that no other road leads to, so several are kept.
        if near.count > 64 { near.sort { $0.distance < $1.distance }; near.removeLast(32); limit = near.last!.distance }
      }
      near.sort { $0.distance < $1.distance }
      for hit in near.prefix(24) {
        let l = links[hit.link], e = l.edge, m = Int32(places.count), away = hit.distance * scale, share = Float(isStart ? 1 - hit.share : hit.share)
        places.append(SIMD2<Int32>((SIMD2<Double>(places[Int(l.from)]) + SIMD2<Double>(places[Int(e.to)] &- places[Int(l.from)]) * hit.share).rounded(.toNearestOrEven)))
        // On foot to the road. Slower than it is, so that the nearest road wins unless it leads nowhere.
        let walk = Edge(to: isStart ? m : i, seconds: Float(away / 0.3), meters: Float(away), road: -1)
        if isStart { entries[hit.link] = (m, hit.share) }
        // Both on one piece of road.
        else if let (n, begin) = entries[hit.link], hit.share > begin { links.append((n, Edge(to: m, seconds: e.seconds * Float(hit.share - begin), meters: e.meters * Float(hit.share - begin), road: e.road))) }
        if isStart { links.append((i, walk)); links.append((m, Edge(to: e.to, seconds: e.seconds * share, meters: e.meters * share, road: e.road))) }
        else { links.append((m, walk)); links.append((l.from, Edge(to: m, seconds: e.seconds * share, meters: e.meters * share, road: e.road))) }
      }
      if isStart { source = i } else { target = i }
    }
    if World.distance(a, b) < 60 { links.append((source, Edge(to: target, seconds: Float(meters(source, target) / 1.2), meters: Float(meters(source, target)), road: -1))) }
    starts = [Int32](repeating: 0, count: places.count + 1)
    for l in links { starts[Int(l.from) + 1] += 1 }
    for i in places.indices { starts[i + 1] += starts[i] }
    var next = starts
    edges = [Edge](repeating: Edge(to: 0, seconds: 0, meters: 0, road: 0), count: links.count)
    for l in links { edges[Int(next[Int(l.from)])] = l.edge; next[Int(l.from)] += 1 }
    links = []; ids = [:]
  }

  // MARK: Finding the way

  struct Way { var edges: [Int], seconds: Double }
  func ways(alternatives: Bool) -> [Way] {
    var factors = [Float](repeating: 1, count: edges.count)
    guard let first = way(factors) else { return [] }
    var ways = [first]
    for _ in 0..<(alternatives ? 4 : 0) where ways.count < 3 {
      for e in ways.last!.edges { factors[e] = min(factors[e] * 1.4, 3) }
      guard let next = way(factors), next.seconds < first.seconds * 1.5 else { break }
      func meters(_ list: some Sequence<Int>) -> Float { list.reduce(0) { $0 + edges[$1].meters } }
      let isNew = ways.allSatisfy { old in let known = Set(old.edges); return meters(next.edges.filter(known.contains)) < meters(next.edges) * 0.7 }
      if isNew { ways.append(next) } else { for e in next.edges { factors[e] = min(factors[e] * 1.4, 3) } }
    }
    return ways.sorted { $0.seconds < $1.seconds }
  }
  /// A* search: the places nearest to the target by the clock come first.
  private func way(_ factors: [Float]) -> Way? {
    let top = Float(Self.speed(travel, travel == .driving ? .motorway : .minor, isRamp: false)!), goal = SIMD2<Float>(SIMD2<Double>(places[Int(target)])), scale = Float(scale)
    func left(_ i: Int32) -> Float { let d = SIMD2<Float>(places[Int(i)]) - goal; return (d.x * d.x + d.y * d.y).squareRoot() * scale / top * 0.999 }
    var best = [Float](repeating: .infinity, count: places.count), via = [Int32](repeating: -1, count: places.count), from = via
    var heap: [(Float, Int32)] = [(left(source), source)]
    best[Int(source)] = 0
    while let (guess, i) = Self.pop(&heap) {
      if i == target {
        var list: [Int] = [], at = target, seconds = 0.0
        while at != source { let e = Int(via[Int(at)]); list.append(e); seconds += Double(edges[e].seconds); at = from[Int(at)] }
        return Way(edges: list.reversed(), seconds: seconds)
      }
      let now = best[Int(i)]
      if guess > now + left(i) + 0.01 { continue }
      for e in Int(starts[Int(i)])..<Int(starts[Int(i) + 1]) {
        let edge = edges[e], time = now + edge.seconds * factors[e]
        if time < best[Int(edge.to)] { best[Int(edge.to)] = time; via[Int(edge.to)] = Int32(e); from[Int(edge.to)] = i; Self.push(&heap, (time + left(edge.to), edge.to)) }
      }
    }
    return nil
  }
  private static func push(_ heap: inout [(Float, Int32)], _ item: (Float, Int32)) {
    heap.append(item)
    var i = heap.count - 1
    while i > 0, heap[(i - 1) / 2].0 > item.0 { heap[i] = heap[(i - 1) / 2]; i = (i - 1) / 2 }
    heap[i] = item
  }
  private static func pop(_ heap: inout [(Float, Int32)]) -> (Float, Int32)? {
    guard let first = heap.first else { return nil }
    let item = heap.removeLast()
    guard !heap.isEmpty else { return first }
    var i = 0
    while 2 * i + 1 < heap.count {
      var child = 2 * i + 1
      if child + 1 < heap.count, heap[child + 1].0 < heap[child].0 { child += 1 }
      if heap[child].0 >= item.0 { break }
      heap[i] = heap[child]; i = child
    }
    heap[i] = item
    return first
  }

  // MARK: Telling it

  func route(_ way: Way) -> Route {
    struct Piece { var name: String, isRamp: Bool, kind: Kind?, isUnknown = false, meters = 0.0, seconds = 0.0, points: [SIMD2<Double>] }
    func place(_ i: Int32) -> SIMD2<Double> { SIMD2<Double>(places[Int(i)]) * Self.unit }
    var pieces: [Piece] = [], at = source
    for e in way.edges {
      let edge = edges[e], road = edge.road < 0 ? nil : roads[Int(edge.road)], name = road.map { names[Int($0.name)] } ?? pieces.last?.name ?? ""
      let isSame = pieces.last.map { road == nil || $0.kind != nil && $0.isRamp == road!.isRamp && ($0.name == name && ($0.kind == .ferry) == (road!.kind == .ferry)) } ?? false
      if !isSame { pieces.append(Piece(name: name, isRamp: road?.isRamp ?? false, kind: road?.kind, isUnknown: road?.isUnknown ?? false, points: [place(at)])) }
      pieces[pieces.count - 1].meters += Double(edge.meters); pieces[pieces.count - 1].seconds += Double(road == nil ? edge.meters / 1.2 : edge.seconds); pieces[pieces.count - 1].points.append(place(edge.to))
      at = edge.to
    }
    func isBig(_ p: Piece) -> Bool { (p.kind == .motorway || p.kind == .trunk) && !p.isRamp }
    func isVague(_ name: String) -> Bool { !name.contains { $0.isLetter } }
    // Coarse tiles leave out some of the names of long roads.
    var joined: [Piece] = []
    for p in pieces {
      if let old = joined.last, !old.isRamp, old.kind != nil, old.kind != .ferry, p.isUnknown && (isBig(old) || p.meters < 2000) || !p.isRamp && old.name == p.name || isBig(old) && isBig(p) && (isVague(old.name) || isVague(p.name)) {
        joined[joined.count - 1].name = isVague(old.name) && !p.name.isEmpty ? p.name : old.name
        joined[joined.count - 1].meters += p.meters; joined[joined.count - 1].seconds += p.seconds; joined[joined.count - 1].points += p.points.dropFirst()
      } else { joined.append(p) }
    }
    pieces = joined
    // Junctions are often short pieces without a name, or with that of the other road.
    var i = 1
    while i < pieces.count {
      let p = pieces[i], isShort = p.name.isEmpty && !p.isRamp && p.kind != .ferry && p.meters < 60 || p.meters < 25 && i + 1 < pieces.count && pieces[i + 1].name == pieces[i - 1].name
      if isShort || p.name == pieces[i - 1].name && p.isRamp == pieces[i - 1].isRamp && p.kind != .ferry || pieces[i - 1].kind == nil {
        let old = pieces[i - 1], start = old.kind == nil
        pieces[i - 1] = Piece(name: start ? p.name : old.name, isRamp: start ? p.isRamp : old.isRamp, kind: old.kind ?? p.kind, meters: old.meters + p.meters, seconds: old.seconds + p.seconds, points: old.points + p.points.dropFirst())
        pieces.remove(at: i)
        if i > 1 { i -= 1 }
      } else { i += 1 }
    }
    var route = Route(), roads: [String: Double] = [:]
    /// The place some meters along a line, because the first corner after a junction can point anywhere.
    func along(_ points: some Collection<SIMD2<Double>>) -> SIMD2<Double> {
      var last = points.first!, length = 0.0
      for p in points.dropFirst() { length += World.distance(last, p); last = p; if length > 20 { break } }
      return last
    }
    for (i, p) in pieces.enumerated() {
      var text = Routes.depart(p.name)
      if i > 0 {
        let old = pieces[i - 1], corner = p.points[0], turn = Routes.turn(along(old.points.reversed()), corner, corner, along(p.points)), next = pieces.dropFirst(i).first { !$0.isRamp }?.name ?? ""
        text = p.kind == .ferry ? "Take the ferry" : Routes.say(turn, onto: p.isRamp && p.name.isEmpty ? next : p.name, isRamp: p.isRamp && !old.isRamp, merges: old.isRamp && p.kind == .motorway)
      }
      route.steps.append(.init(instructions: text, distance: p.meters, time: p.seconds, points: p.points))
      roads[p.name, default: 0] += p.meters
      route.distance += p.meters; route.time += p.seconds
      route.points += route.points.isEmpty ? p.points[...] : p.points.dropFirst()
    }
    if let end = route.points.last { route.steps.append(.init(instructions: "Arrive at the destination", points: [end])) }
    route.name = roads.filter { !$0.key.isEmpty }.max { $0.value < $1.value }?.key ?? ""
    // Traffic lights, turns and other cars.
    if travel == .driving { let stops = Double(pieces.count) * 8; route.time += stops }
    route.hasHighways = pieces.contains { $0.kind == .motorway }
    if pieces.contains(where: { $0.kind == .ferry }) { route.notices.append("This route includes a ferry.") }
    return route
  }
}
