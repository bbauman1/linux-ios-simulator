import Foundation

// Reads Mapbox Vector Tiles, the format of nearly every map server, in three schemas: OpenMapTiles (OpenFreeMap, MapTiler and many
// that people run themselves), Protomaps, and Overture Maps.

final class VectorLayer {
  enum Value { case text(String), number(Double) }
  private(set) var name = "", extent: Float = 4096
  private var keys: [String: UInt64] = [:], values: [UnsafeRawBufferPointer] = [], read: [Int: Value] = [:], features: [UnsafeRawBufferPointer] = []

  init(_ data: UnsafeRawBufferPointer) throws {
    try Self.fields(data) { field, number, bytes in
      switch field {
      case 1: name = String(decoding: bytes, as: UTF8.self)
      case 2: features.append(bytes)
      case 3: keys[String(decoding: bytes, as: UTF8.self)] = UInt64(keys.count)
      case 4: values.append(bytes)
      case 5: extent = Float(max(number, 1))
      default: break
      }
    }
  }
  static func fields(_ data: UnsafeRawBufferPointer, _ body: (_ field: UInt64, _ number: UInt64, _ bytes: UnsafeRawBufferPointer) throws -> Void) throws {
    var r = Reader(data)
    let none = UnsafeRawBufferPointer(start: nil, count: 0)
    while !r.isAtEnd {
      let key = try r.varint()
      switch key & 7 {
      case 0: try body(key >> 3, r.varint(), none)
      case 1: try body(key >> 3, 0, r.bytes(8))
      case 2: let n = try r.count(); try body(key >> 3, 0, r.bytes(n))
      case 5: try body(key >> 3, 0, r.bytes(4))
      default: throw Corrupt()
      }
    }
  }
  private func value(_ index: Int) -> Value? {
    if let value = read[index] { return value }
    guard index < values.count else { return nil }
    var result: Value?
    try? Self.fields(values[index]) { field, number, bytes in
      switch field {
      case 1: result = .text(String(decoding: bytes, as: UTF8.self))
      case 2 where bytes.count == 4: result = .number(Double(Float(bitPattern: bytes.loadUnaligned(as: UInt32.self))))
      case 3 where bytes.count == 8: result = .number(Double(bitPattern: bytes.loadUnaligned(as: UInt64.self)))
      case 4, 5, 7: result = .number(Double(Int64(bitPattern: number)))
      case 6: result = .number(Double(Int64(bitPattern: (number >> 1) ^ (0 &- (number & 1)))))
      default: break
      }
    }
    read[index] = result
    return result
  }

  struct Item {
    let layer: VectorLayer, type: UInt64
    fileprivate let tags: [UInt64], geometry: UnsafeRawBufferPointer
    private func value(_ key: String) -> Value? {
      guard let k = layer.keys[key] else { return nil }
      for i in stride(from: 0, to: tags.count - 1, by: 2) where tags[i] == k { return tags[i + 1] < UInt64(Int.max) ? layer.value(Int(tags[i + 1])) : nil }
      return nil
    }
    subscript(_ key: String) -> String? { if case .text(let text)? = value(key) { text } else { nil } }
    func number(_ key: String) -> Double? {
      switch value(key) {
      case .number(let number)?: number
      case .text(let text)?: Double(text)
      case nil: nil
      }
    }
    var isPoint: Bool { type == 1 }
    var isLine: Bool { type == 2 }
    var isArea: Bool { type == 3 }
    /// Rings come without their last point, which is the first one again.
    func parts() -> [[SIMD2<Float>]] {
      var r = Reader(geometry), x = 0, y = 0, parts: [[SIMD2<Float>]] = [], part: [SIMD2<Float>] = []
      let extent = layer.extent
      while !r.isAtEnd, let command = try? r.varint() {
        let count = Int(command >> 3)
        guard count <= geometry.count else { break }
        switch command & 7 {
        case 1, 2:
          for _ in 0..<count {
            guard let dx = try? r.signed(), let dy = try? r.signed() else { return parts }
            if command & 7 == 1, !part.isEmpty { parts.append(part); part = [] }
            x &+= dx; y &+= dy
            part.append(SIMD2(Float(x), Float(y)) / extent)
          }
        default: if !part.isEmpty { parts.append(part); part = [] }
        }
      }
      if !part.isEmpty { parts.append(part) }
      return parts
    }
  }
  func forEach(_ body: (Item) -> Void) throws {
    for data in features {
      var type: UInt64 = 0, tags: [UInt64] = [], geometry = UnsafeRawBufferPointer(start: nil, count: 0)
      try Self.fields(data) { field, number, bytes in
        switch field {
        case 2: var r = Reader(bytes); while !r.isAtEnd { tags.append(try r.varint()) }
        case 3: type = number
        case 4: geometry = bytes
        default: break
        }
      }
      body(Item(layer: self, type: type, tags: tags, geometry: geometry))
    }
  }
}

extension Tile {
  /// Reads a tile, packed or not. Throws if it is not one.
  init(id: TileID, vectorTile data: Data, overture: Bool = false) throws {
    let packed = data.count > 2 && ((data[data.startIndex] == 0x1F && data[data.startIndex + 1] == 0x8B) || data[data.startIndex] == 0x78)
    let raw = packed ? try data.withUnsafeBytes(inflated) : [UInt8](data)
    var features: [Feature] = []
    try raw.withUnsafeBytes { bytes in
      var layers: [VectorLayer] = []
      try VectorLayer.fields(bytes) { field, _, bytes in if field == 3 { layers.append(try VectorLayer(bytes)) } }
      let schema: any Schema.Type = overture ? Overture.self : layers.contains { ["earth", "pois", "roads"].contains($0.name) } ? Protomaps.self as any Schema.Type : OpenMapTiles.self
      for layer in layers {
        try layer.forEach { item in
          guard var feature = schema.feature(layer.name, item, zoom: id.z) else { return }
          feature.parts = item.parts()
          if !feature.parts.isEmpty { features.append(feature) }
        }
      }
    }
    self.init(id: id, features: features)
  }
}

private protocol Schema { static func feature(_ layer: String, _ f: VectorLayer.Item, zoom: Int) -> Feature? }
private func make(_ kind: Kind?, rank: Double? = nil, name: String? = nil, extra: String? = nil, flags: Flags = [], height: Double? = nil) -> Feature? {
  guard let kind else { return nil }
  var f = Feature(kind: kind)
  f.rank = UInt8(min(max(rank ?? 0, 0), 255)); f.name = name ?? ""; f.extra = extra ?? ""; f.flags = flags; f.height = UInt16(min(max(height ?? 0, 0), 2000).rounded())
  return f
}
/// The kinds that OpenStreetMap's words for roads stand for.
private func road(_ word: String) -> Kind? {
  switch word {
  case "motorway", "motorway_construction": .motorway
  case "trunk": .trunk
  case "primary": .primary
  case "secondary": .secondary
  case "tertiary": .tertiary
  case "minor", "residential", "living_street", "unclassified", "minor_road", "road", "unknown", "pedestrian", "street", "street_limited": .minor
  case "service", "track", "busway", "raceway", "driveway", "alley", "parking_aisle": .service
  case "path", "footway", "steps", "cycleway", "bridleway", "corridor": .path
  default: nil
  }
}
private func area(_ word: String) -> Kind? {
  switch word {
  case "park", "national_park", "nature_reserve", "garden", "golf_course", "playground", "zoo", "protected_area", "dog_park", "recreation_ground", "theme_park", "village_green", "state_park", "golf": .park
  case "wood", "forest", "tree": .wood
  case "grass", "grassland", "meadow", "scrub", "shrub", "heath", "wetland", "orchard", "vineyard", "allotments": .grass
  case "farmland", "farm", "crop": .farmland
  case "sand", "beach", "barren", "desert": .sand
  case "ice", "glacier", "snow": .ice
  case "school", "university", "college", "kindergarten", "education": .school
  case "hospital", "medical", "clinic": .hospital
  case "airport", "aerodrome", "airfield", "aerodrome_apron": .airport
  case "cemetery", "grave_yard": .cemetery
  case "pitch", "track", "stadium", "sports_centre": .pitch
  case "commercial", "retail": .commercial
  case "industrial", "railway", "quarry", "military", "port": .industrial
  case "residential", "suburb", "neighbourhood", "urban_area", "urban": .urban
  case "pedestrian", "plaza": .plaza
  default: nil
  }
}

/// https://openmaptiles.org/schema
private enum OpenMapTiles: Schema {
  /// Their parks are everything that is protected, with the words of whoever protects it. Historic districts and the like are protected, but full of streets.
  private static func isGreen(_ type: String) -> Bool {
    let type = type.lowercased()
    return !type.contains("marine") && !type.contains("historic") && ["park", "nature", "natural", "reserve", "forest", "wild", "conservation", "watershed", "recreation", "game", "preserve", "garden", "monument", "open_space"].contains { type.contains($0) }
  }
  static func feature(_ layer: String, _ f: VectorLayer.Item, zoom: Int) -> Feature? {
    let type = f["class"] ?? "", name = f["name:en"] ?? f["name:latin"] ?? f["name"]
    switch layer {
    case "water": return f.isArea && f["brunnel"] != "tunnel" ? make(.water) : nil
    case "waterway": return f.isLine && f["brunnel"] != "tunnel" ? make(.river, rank: type == "river" ? 0 : type == "canal" ? 1 : 2, name: name) : nil
    case "landcover", "landuse": return f.isArea ? make(area(f["subclass"] ?? "") ?? area(type)) : nil
    case "park": return f.isArea && isGreen(type) ? make(.park) : nil
    case "building": return f.isArea ? make(.building, height: f.number("render_height")) : nil
    case "aeroway": return f.isArea ? make(["aerodrome", "apron", "heliport"].contains(type) ? .airport : nil) : make(type == "runway" ? .runway : type == "taxiway" ? .taxiway : nil)
    case "boundary":
      guard f.number("maritime") != 1, let level = f.number("admin_level"), level <= 4, f.isLine else { return nil }
      return make(level <= 2 ? .countryLine : .stateLine, extra: f.number("disputed") == 1 ? "disputed" : "")
    case "transportation":
      guard f.isLine else { return f.isArea && type == "path" ? make(.plaza) : nil }
      var flags: Flags = f["brunnel"] == "bridge" ? .bridge : f["brunnel"] == "tunnel" ? .tunnel : []
      if f.number("ramp") == 1 { flags.insert(.ramp) }
      if let one = f.number("oneway"), one != 0 { flags.insert(one > 0 ? .oneWay : .against) }
      return make(["rail", "transit"].contains(type) ? .rail : type == "ferry" ? .ferry : f["subclass"] == "pedestrian" ? .minor : road(type), flags: flags)
    case "transportation_name":
      // Drawn as text only: a road without a width.
      return f.isLine ? make(road(type), rank: 255, name: name, extra: f["ref"]) : nil
    case "water_name": return f.isPoint ? make(["ocean", "sea", "bay"].contains(type) ? .ocean : .lake, rank: f.number("rank") ?? 5, name: name) : nil
    case "mountain_peak": return make(.peak, rank: f.number("rank"), name: name)
    case "aerodrome_label": return make(.place, rank: 1, name: name, extra: "Airport")
    case "housenumber": return make(.houseNumber, name: f["housenumber"])
    case "place":
      let rank = f.number("rank")
      switch type {
      case "country": return make(.country, rank: rank, name: name, extra: f["iso_a2"])
      case "state", "province": return make(.state, rank: rank, name: name)
      case "city": return make(.city, rank: rank, name: name, extra: f.number("capital") == 2 ? "c" : "")
      case "town": return make(.town, rank: rank, name: name)
      case "village": return make(.village, rank: rank, name: name)
      case "hamlet", "suburb", "quarter", "neighbourhood", "island": return make(.suburb, rank: rank, name: name)
      default: return nil
      }
    case "poi":
      let kind = f["subclass"] ?? ""
      // Statues and murals look like galleries, and stops of buses are everywhere. The drawing keeps those for the closest look.
      return kind == "artwork" ? nil : make(.place, rank: kind == "bus_stop" ? 240 : f.number("rank"), name: name, extra: Category.name(f["subclass"] ?? "") ?? Category.name(type) ?? "")
    default: return nil
    }
  }
}

/// https://docs.protomaps.com/basemaps/layers
private enum Protomaps: Schema {
  static func feature(_ layer: String, _ f: VectorLayer.Item, zoom: Int) -> Feature? {
    let type = f["kind"] ?? "", detail = f["kind_detail"] ?? "", name = f["name:en"] ?? f["name"], rank = f.number("min_zoom")
    switch layer {
    case "water":
      if f.isPoint { return make(["ocean", "sea", "bay"].contains(type) ? .ocean : .lake, rank: rank, name: name) }
      return f.isArea ? make(.water) : make(.river, rank: type == "river" ? 0 : 2, name: name)
    case "landuse", "landcover": return f.isArea ? make(area(type)) : make(type == "runway" ? .runway : type == "taxiway" ? .taxiway : nil)
    case "buildings": return f.isArea && type == "building" ? make(.building, height: f.number("height")) : nil
    case "boundaries": return make(type == "country" ? .countryLine : type == "region" ? .stateLine : nil, extra: f.number("disputed") == 1 ? "disputed" : "")
    case "roads":
      guard f.isLine else { return nil }
      var flags: Flags = f.number("is_bridge") == 1 ? .bridge : f.number("is_tunnel") == 1 ? .tunnel : []
      if f.number("is_link") == 1 { flags.insert(.ramp) }
      switch f["oneway"] { case "yes", "1", "true": flags.insert(.oneWay); case "-1", "reverse": flags.insert(.against); default: break }
      if type == "aeroway" { return make(detail == "runway" ? .runway : .taxiway) }
      return make(type == "rail" ? .rail : type == "ferry" ? .ferry : road(detail) ?? ["highway": .motorway, "major_road": .primary, "minor_road": .minor, "path": .path][type], name: name, extra: f["ref"] ?? f["shield_text"], flags: flags)
    case "places":
      switch type {
      case "country": return make(.country, rank: rank, name: name)
      case "region": return make(.state, rank: rank, name: name)
      case "locality": return make(["village": .village, "town": .town, "hamlet": .suburb][detail] ?? .city, rank: 15 - (f.number("population_rank") ?? 5), name: name, extra: f["capital"] == "yes" ? "c" : "")
      default: return make(.suburb, rank: rank, name: name)
      }
    case "pois": return type == "peak" ? make(.peak, name: name) : make(.place, rank: rank, name: name, extra: Category.name(type) ?? "")
    default: return nil
    }
  }
}

/// https://docs.overturemaps.org/schema. Lists and structures arrive as JSON.
private enum Overture: Schema {
  static func feature(_ layer: String, _ f: VectorLayer.Item, zoom: Int) -> Feature? {
    let type = f["class"] ?? "", group = f["subtype"] ?? ""
    let name = f["@name"] ?? f["names"].flatMap { json($0) as? [String: Any] }.flatMap { $0["primary"] as? String }
    switch layer {
    case "water":
      if f.isPoint { return name == nil || zoom < 12 && group == "pond" ? nil : make(group == "ocean" ? .ocean : .lake, rank: 5, name: name) }
      return f.isArea ? make(.water, name: name) : f.isLine && !["fish_pass", "drain", "ditch"].contains(type) ? make(.river, rank: group == "river" ? 0 : group == "canal" ? 1 : 2, name: name) : nil
    case "land":
      if f.isPoint { return ["peak", "volcano"].contains(type) && name != nil ? make(.peak, name: name) : nil }
      return f.isArea && group != "land" ? make(area(type) ?? area(group)) : nil
    case "land_cover": return zoom < 13 && f.isArea ? make(["forest": .wood, "crop": .farmland, "grass": .grass, "shrub": .grass, "wetland": .grass, "snow": .ice, "barren": .sand][group]) : nil
    case "land_use":
      guard f.isArea else { return nil }
      // Reserves can be whole mountain ranges and are drawn as parks, as elsewhere. Aboriginal land and marine reserves are not.
      if group == "protected", ["aboriginal_land", "marine_protected_area"].contains(type) { return nil }
      return make(group == "park" ? .park : area(type) ?? area(group) ?? ["protected": .park, "agriculture": .farmland, "horticulture": .grass, "recreation": .park][group], name: name)
    case "infrastructure":
      guard group == "airport" else { return nil }
      return f.isPoint ? nil : f.isArea ? make(["apron", "airport", "international_airport", "regional_airport", "municipal_airport", "private_airport"].contains(type) || type.hasSuffix("_airport") ? .airport : nil, name: name)
        : make(type == "runway" ? .runway : type == "taxiway" ? .taxiway : nil)
    case "building": return f.isArea && f.number("is_underground") != 1 && f["is_underground"] != "true" ? make(.building, name: name, height: f.number("height") ?? f.number("num_floors").map { $0 * 3 }) : nil
    case "segment":
      if group == "water" { return make(.ferry) }
      var flags: Flags = group == "rail" && type == "subway" ? .tunnel : [], number: String?
      if f["subclass"] == "link" { flags.insert(.ramp) }
      for flag in (f["road_flags"] ?? f["rail_flags"]).map(list) ?? [] {
        // Between two shares of the length. Marked if it is most of it.
        let range = flag["between"] as? [Double] ?? [0, 1], values = flag["values"] as? [String] ?? []
        guard range.count == 2, range[1] - range[0] > 0.5 else { continue }
        if values.contains("is_bridge") { flags.insert(.bridge); flags.remove(.tunnel) }
        if values.contains("is_tunnel") { flags.insert(.tunnel) }
        if values.contains("is_link") { flags.insert(.ramp) }
      }
      if group == "rail" { return make(.rail, flags: flags) }
      for rule in f["access_restrictions"].map(list) ?? [] where rule["access_type"] as? String == "denied" {
        guard let when = rule["when"] as? [String: Any], let heading = when["heading"] as? String, when["during"] == nil else { continue }
        // Rules for buses or bicycles alone say nothing about cars.
        if let modes = when["mode"] as? [String], !modes.contains(where: { ["vehicle", "motor_vehicle", "car"].contains($0) }) { continue }
        flags.insert(heading == "backward" ? .oneWay : .against)
      }
      number = f["routes"].map(list)?.compactMap { $0["ref"] as? String }.first { !$0.isEmpty }
      return make(road(type) ?? (type.isEmpty && group.isEmpty && f.isLine ? .secondary : nil), name: name, extra: number, flags: flags)
    case "division":
      let people = f.number("population") ?? 0
      let rank = people > 1e6 ? 5 : people > 2e5 ? 7 : people > 5e4 ? 9 : people > 1e4 ? 11 : 13.0
      switch group {
      case "locality", "localadmin": return make(["city": .city, "town": .town][type] ?? .village, rank: rank, name: name)
      case "borough", "macrohood", "neighborhood", "microhood": return make(.suburb, rank: group == "borough" ? 8 : group == "macrohood" ? 9 : group == "neighborhood" ? 11 : 13, name: name)
      default: return nil
      }
    case "place":
      let sure = f.number("confidence") ?? 0
      guard sure >= 0.5, f["operating_status"] != "permanently_closed" else { return nil }
      let kinds = f["taxonomy"].flatMap { json($0) as? [String: Any] }
      let words = [kinds?["primary"] as? String, f["basic_category"]] + ((kinds?["hierarchy"] as? [String])?.reversed().map { $0 } ?? [])
      var feature = make(.place, rank: (1 - sure) * 200, name: name, extra: words.lazy.compactMap { $0.flatMap(Category.name) }.first)
      let address = f["addresses"].map(list)?.first
      feature?.contact = ([address?["freeform"], address?["locality"], address?["region"], address?["postcode"], address?["country"]].map { $0 as? String }
        + ["phones", "websites"].map { f[$0].flatMap { json($0) as? [String] }?.first }).map { ($0 ?? "").replacingOccurrences(of: "\t", with: " ") }.joined(separator: "\t")
      return feature
    case "address":
      var feature = make(.houseNumber, name: f["number"])
      let levels = f["address_levels"].map(list)?.compactMap { $0["value"] as? String } ?? []
      feature?.contact = [f["street"] ?? "", f["postal_city"] ?? (levels.count > 1 ? levels.last! : ""), levels.first ?? "", f["postcode"] ?? "", f["country"] ?? ""].joined(separator: "\t")
      return feature
    default: return nil
    }
  }
  private static func json(_ text: String) -> Any? { try? JSONSerialization.jsonObject(with: Data(text.utf8)) }
  private static func list(_ text: String) -> [[String: Any]] { json(text) as? [[String: Any]] ?? [] }
}
