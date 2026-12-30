import Foundation
import FoundationNetworking

// Finds places and addresses for MKLocalSearch and CLGeocoder, in the tiles that the map shows anyway and in the built-in cities. What a
// person types stays on this machine, unless SIM_MAP_SEARCH names a server of their own. SIM_MAP_ANSWERS names a JSON file with answers for tests.

public struct Place: Sendable, Hashable {
  public var name = "", category = "", latitude = 0.0, longitude = 0.0
  public var number = "", street = "", neighborhood = "", city = "", region = "", postcode = "", country = "", phone = "", web = "", timeZone = "", ocean = ""
  public enum Sort: Sendable { case point, address, area }
  public var sort = Sort.point
  public init() {}
  public var at: SIMD2<Double> { get { World.place(latitude: latitude, longitude: longitude) } set { (latitude, longitude) = World.coordinate(newValue) } }
  public var countryName: String { country.isEmpty ? "" : Locale.current.localizedString(forRegionCode: country) ?? World.countries[country] ?? country }

  init(_ c: City) {
    name = c.name; latitude = c.latitude; longitude = c.longitude; sort = .area; fill(c)
  }
  /// What lies around it, where that is still open.
  mutating func fill(_ c: City) {
    if city.isEmpty { city = c.name }
    if country.isEmpty { country = c.countryCode }
    // "CA", but "Bavaria"
    let isShort = ["US", "CA"].contains(c.countryCode) && !c.shortRegion.isEmpty
    if region.isEmpty || isShort != (region.count <= 3) { region = isShort ? c.shortRegion : c.region }
    timeZone = c.timeZone
  }
  init(_ f: Feature, in tile: Tile) {
    let c = f.contact.split(separator: "\t", omittingEmptySubsequences: false).map(String.init)
    name = f.name; category = f.extra; at = tile.world(f.parts[0][0])
    guard c.count >= 5 else { return }
    if f.kind == .houseNumber { number = f.name; street = c[0] == c[0].uppercased() ? c[0].capitalized : c[0]; name = address; sort = .address } else { (number, street) = Self.split(c[0]) }
    city = c[1]; region = String(c[2].split(separator: "-").last ?? ""); postcode = c[3]; country = c[4]
    if c.count >= 7 { phone = c[5]; web = c[6] }
  }
  /// Number and street, in the order of the country.
  public var address: String {
    if number.isEmpty || street.isEmpty { return street }
    return ["US", "CA", "GB", "IE", "AU", "NZ", "FR", "IN", "ZA", "SG", "HK", ""].contains(country) ? number + " " + street : street + " " + number
  }
  static func split(_ line: String) -> (String, String) {
    let words = line.split(separator: ",", maxSplits: 1).first.map { $0.split(separator: " ") } ?? []
    guard words.count > 1 else { return ("", words.joined(separator: " ")) }
    if words[0].first?.isNumber == true { return (String(words[0]), words.dropFirst().joined(separator: " ")) }
    if words.last!.first?.isNumber == true { return (String(words.last!), words.dropLast().joined(separator: " ")) }
    return ("", words.joined(separator: " "))
  }
}

/// Runs one question at a time beside the main thread, and answers on it.
public final class Lookup: @unchecked Sendable {
  private let lock = NSLock()
  private var last = 0, open: [Int: () -> Void] = [:]
  public init() {}
  public var isRunning: Bool { lock.withLock { !open.isEmpty } }
  /// The answer is nil after `cancel`.
  public func run<T>(after delay: Double = 0, _ work: @escaping () throws -> T, _ done: @escaping (Result<T, any Error>?) -> Void) {
    nonisolated(unsafe) let work = work, done = done
    let id = lock.withLock { last += 1; open[last] = { done(nil) }; return last }
    DispatchQueue.global(qos: .userInitiated).asyncAfter(deadline: .now() + delay) { [self] in
      guard lock.withLock({ open[id] != nil }) else { return }
      nonisolated(unsafe) let result = Result { try work() }
      DispatchQueue.main.async { if self.lock.withLock({ self.open.removeValue(forKey: id) }) != nil { done(result) } }
    }
  }
  public func cancel() {
    nonisolated(unsafe) let all = lock.withLock { let all = open.values; open = [:]; return Array(all) }
    if !all.isEmpty { DispatchQueue.main.async { for tell in all { tell() } } }
  }
}

public enum Places {
  /// The device has no network, so Apple's servers could not answer either.
  static var isCutOff: Bool { ProcessInfo.processInfo.environment["SIM_NETWORK"] == "none" }

  // MARK: Answers for tests

  private static func answers() -> [String: Any]? {
    guard let path = ProcessInfo.processInfo.environment["SIM_MAP_ANSWERS"], let data = FileManager.default.contents(atPath: path) else { return nil }
    return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
  }
  private static func place(_ json: [String: Any]) -> Place {
    var p = Place()
    func text(_ key: String) -> String { json[key] as? String ?? "" }
    p.name = text("name"); p.category = text("category"); p.latitude = number(json["latitude"]) ?? 0; p.longitude = number(json["longitude"]) ?? 0
    (p.number, p.street) = Place.split(text("street")); p.neighborhood = text("neighborhood"); p.city = text("city"); p.region = text("region"); p.postcode = text("postcode"); p.country = text("country")
    p.phone = text("phone"); p.web = text("url"); p.timeZone = text("timeZone"); p.sort = p.category.isEmpty && !p.street.isEmpty ? .address : .point
    if p.name.isEmpty { p.name = p.address.isEmpty ? p.city : p.address }
    return p
  }
  static func number(_ value: Any?) -> Double? { (value as? NSNumber)?.doubleValue }
  private static func given(search text: String) throws -> [Place]? {
    guard let all = answers() else { return nil }
    if all["error"] != nil { throw MapFailure.offline }
    guard let table = all["search"] as? [String: Any], let list = (table.first { fold($0.key) == fold(text) }?.value ?? table["*"]) as? [[String: Any]] else { return nil }
    return list.map(place)
  }
  static func givenRoutes() throws -> [[String: Any]]? {
    guard let all = answers() else { return nil }
    if all["error"] != nil { throw MapFailure.offline }
    return all["routes"] as? [[String: Any]]
  }

  // MARK: Words

  private static let short = ["st": "street", "ave": "avenue", "av": "avenue", "blvd": "boulevard", "rd": "road", "dr": "drive", "ln": "lane", "hwy": "highway", "pkwy": "parkway", "sq": "square", "pl": "place", "ct": "court",
                              "n": "north", "s": "south", "e": "east", "w": "west", "str": "strasse", "mt": "mount"]
  public static func fold(_ text: String) -> String { text.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil).replacingOccurrences(of: "ß", with: "ss") }
  static func words(_ text: String) -> [String] {
    fold(text).replacingOccurrences(of: "'", with: "").replacingOccurrences(of: "’", with: "").split { !$0.isLetter && !$0.isNumber }.map { word in
      // "5th" and "5"
      if word.first!.isNumber, ["st", "nd", "rd", "th"].contains(word.suffix(2)), word.dropLast(2).allSatisfy(\.isNumber) { return String(word.dropLast(2)) }
      return short[String(word)] ?? String(word)
    }
  }
  private static let long = Set(short.values)
  /// A quick look, because folding tens of thousands of names takes long. False only if the word can't be there.
  private static func mayContain(_ word: String, _ name: String) -> Bool {
    if long.contains(word) { return true }
    var word = word, name = name
    return word.withUTF8 { word in
      name.withUTF8 { name in
        guard word.allSatisfy({ $0 < 128 }), name.allSatisfy({ $0 < 128 && $0 != 39 }) else { return true }
        guard word.count <= name.count else { return false }
        return (0...name.count - word.count).contains { start in word.indices.allSatisfy { i in let c = name[start + i]; return (65...90 ~= c ? c + 32 : c) == word[i] } }
      }
    }
  }
  /// 0 for the same name, more for a looser fit, nil for none. The last word may be unfinished.
  static func fit(_ wanted: [String], _ name: String) -> Int? {
    guard let first = wanted.first, mayContain(first, name) else { return nil }
    let have = words(name)
    if have == wanted { return 0 }
    guard wanted.allSatisfy({ w in have.contains { $0.hasPrefix(w) } }) else { return nil }
    return zip(have, wanted).allSatisfy { $0.hasPrefix($1) } && have.count >= wanted.count ? 1 : 2
  }

  // MARK: Famous places

  private static let landmarkWords: [[[String]]] = World.landmarks.map { $0.names.map { plain(words($0)) } }
  private static func plain(_ words: [String]) -> [String] { words.first == "the" && words.count > 1 ? Array(words.dropFirst()) : words }
  /// Famous places with this name, wherever they are: "Eiffel Tower", "SFO".
  static func landmarks(_ text: String, unfinished: Bool = false) -> [Place] {
    let wanted = plain(words(text))
    guard let last = wanted.last, !unfinished || text.count > 2 else { return [] }
    return World.landmarks.indices.compactMap { i in
      let fits = landmarkWords[i].contains { have in have == wanted || unfinished && have.count >= wanted.count && have[wanted.count - 1].hasPrefix(last) && have.prefix(wanted.count - 1).elementsEqual(wanted.dropLast()) }
      guard fits else { return nil }
      let l = World.landmarks[i]
      var place = Place(); place.name = l.names[0]; place.category = l.category; place.latitude = l.latitude; place.longitude = l.longitude
      return place
    }
  }
  /// With its address, if the map has the place. A map may have several of that name, such as offices, so only one that is really there counts. Airports are large.
  private static func onMap(_ landmark: Place) throws -> Place {
    guard let i = World.landmarks.firstIndex(where: { $0.names[0] == landmark.name && $0.latitude == landmark.latitude }) else { return landmark }
    let isAirport = landmark.category == "Airport"
    var near = isAirport ? 2500.0 : 250, found = landmark
    for tile in try Maps.shared.around(.places, landmark.at, radius: near / World.meters(at: landmark.at), count: isAirport ? 9 : 4) {
      for f in tile[.place] where f.extra != "Store" && f.extra != "Restaurant" && landmarkWords[i].contains(plain(words(f.name))) {
        let place = Place(f, in: tile), away = World.distance(place.at, landmark.at)
        if away < near { near = away; found = place; found.name = landmark.name; found.category = landmark.category; if !isAirport { found.at = landmark.at } }
      }
    }
    return found
  }

  // MARK: Cities

  private static let cityNames: [(name: String, other: String)] = World.cities.map { (fold($0.name), fold($0.otherName)) }
  /// The list has English names.
  private static let ownNames = ["munchen": "munich", "koln": "cologne", "wien": "vienna", "nurnberg": "nuremberg", "hannover": "hanover", "geneve": "geneva", "genf": "geneva", "roma": "rome", "milano": "milan", "venezia": "venice",
    "firenze": "florence", "napoli": "naples", "torino": "turin", "genova": "genoa", "praha": "prague", "warszawa": "warsaw", "lisboa": "lisbon", "sevilla": "seville", "bruxelles": "brussels", "brussel": "brussels",
    "antwerpen": "antwerp", "den haag": "the hague", "kobenhavn": "copenhagen", "københavn": "copenhagen", "goteborg": "gothenburg", "moskva": "moscow", "bucuresti": "bucharest", "beograd": "belgrade", "athina": "athens", "ciudad de mexico": "mexico city",
    "東京": "tokyo", "大阪": "osaka", "京都": "kyoto", "北京": "beijing", "上海": "shanghai", "서울": "seoul", "москва": "moscow", "αθηνα": "athens", "nyc": "new york", "sf": "san francisco", "la": "los angeles"]
  /// "Portland, OR", "Paris, France", "Köln". The largest first.
  public static func cities(_ text: String, unfinished: Bool = false, limit: Int = 10) -> [City] {
    let parts = text.split(separator: ",").map { fold($0.trimmingCharacters(in: .whitespaces)) }
    guard var name = parts.first, name.count > 1 else { return [] }
    if let english = ownNames[name], !unfinished || name.count > 3 { name = english }
    var found: [City] = []
    for (i, city) in cityNames.enumerated() where unfinished ? city.name.hasPrefix(name) || city.other.hasPrefix(name) : city.name == name || city.other == name {
      let c = World.cities[i], around = [c.region, c.shortRegion, c.countryCode, World.countries[c.countryCode] ?? "", Locale.current.localizedString(forRegionCode: c.countryCode) ?? ""].map(fold)
      guard parts.dropFirst().allSatisfy({ part in around.contains(part) || part == "usa" && c.countryCode == "US" || part == "uk" && c.countryCode == "GB" || around.contains { !$0.isEmpty && part.hasPrefix($0 + " ") } }) else { continue }
      found.append(c)
      if found.count == limit { break }
    }
    return found
  }

  // MARK: Search

  public struct Question: Sendable {
    public var text = "", center = SIMD2<Double>(0.5, 0.5), radius = 0.5  // of the world, which is 1 wide
    /// Of MKPointOfInterestCategory, without its first letters. Nil allows all.
    public var categories: Set<String>?, excluded: Set<String> = [], wantsAddresses = true, wantsPlaces = true, limit = 25
    public init() {}
    /// Around a place, or around San Francisco if none is known. What is a little further away is found too.
    public mutating func look(around place: (latitude: Double, longitude: Double)?, meters: Double) {
      let place = place ?? (37.7793, -122.4193)
      center = World.place(latitude: place.latitude, longitude: place.longitude); radius = max(meters * 1.5, 6000) / World.meters(at: center)
    }
    func allows(_ category: String) -> Bool { (categories?.contains(category) ?? true) && !excluded.contains(category) }
  }
  /// Blocks. Throws when nothing can be asked.
  public static func search(_ question: Question) throws -> [Place] {
    var q = question
    q.text = q.text.trimmingCharacters(in: .whitespacesAndNewlines)
    if let given = try given(search: q.text) { return given }
    if isCutOff { throw MapFailure.offline }
    if let server = ProcessInfo.processInfo.environment["SIM_MAP_SEARCH"] { return try ask(server, q) }
    // "coffee near Berlin", "1 Infinite Loop, Cupertino, CA"
    for word in [" near ", " in "] {
      if let range = q.text.range(of: word, options: [.caseInsensitive, .backwards]), let city = cities(String(q.text[range.upperBound...])).first { q.text = String(q.text[..<range.lowerBound]); q.center = city.place; q.radius = 0.0002 }
    }
    var found: [(place: Place, score: Double)] = []
    // "British Museum" is one museum, not all of them.
    let known = landmarks(String(q.text.prefix { $0 != "," })), kinds = q.text.isEmpty ? q.categories : known.isEmpty ? Category.search(q.text) : nil
    if kinds == nil, q.wantsAddresses { for (i, city) in cities(q.text).enumerated() { found.append((Place(city), i == 0 ? city.population > 300_000 ? 0 : 0.5 : 3 + Double(i))) } }
    let parts = q.text.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    let (number, street) = Place.split(parts.first ?? "")
    let wantsLandmarks = q.wantsPlaces
    if parts.count > 1, !found.isEmpty { q.wantsPlaces = false }
    if parts.count > 1 { for n in 1..<parts.count { if let city = cities(parts[n...].joined(separator: ", ")).first ?? cities(parts[n]).first { q.center = city.place; q.radius = 0.0002; break } } }
    let isAddress = !number.isEmpty && !street.isEmpty && known.isEmpty, name = words(isAddress ? street : parts.first ?? "")
    var failed = false
    func features(_ theme: Theme, _ count: Int) -> [Tile] {
      do { return try Maps.shared.around(theme, q.center, radius: q.radius, count: count) } catch { failed = true; return [] }
    }
    func meters(_ p: SIMD2<Double>) -> Double { World.distance(p, q.center) }
    var famous: [Place] = []
    if wantsLandmarks, !isAddress, kinds == nil {
      for landmark in known where q.allows(landmark.category) && (parts.count == 1 || World.distance(landmark.at, q.center) < 60_000) {
        famous.append((try? onMap(landmark)) ?? landmark)
      }
    }
    if q.wantsPlaces, !isAddress {
      for count in [9, 36] where found.filter({ $0.score < 9 }).count < 5 && !failed {
        found.removeAll { $0.place.sort == .point }
        for tile in features(.places, count) {
          for f in tile[.place] where !f.name.isEmpty && q.allows(f.extra) {
            let score: Double
            if let kinds {
              // The one with this name comes before others of its kind.
              guard kinds.contains(f.extra) else { continue }; score = (name.count > 1 && fit(name, f.name).map { $0 < 2 } == true ? -20 : 1) + Double(f.rank) / 100
            } else { guard let fit = fit(name, f.name) else { continue }; score = 1 + Double(fit) * 2 + Double(f.rank) / 100 }
            let place = Place(f, in: tile)
            found.append((place, score + meters(place.at) / 2000))
          }
        }
      }
    }
    if q.wantsAddresses, isAddress || kinds == nil && found.isEmpty && famous.isEmpty {
      if isAddress {
        for tile in features(.addresses, 36) {
          for f in tile[.houseNumber] {
            // OpenStreetMap's tiles have the number alone.
            let known = f.contact.isEmpty ? f.name.caseInsensitiveCompare(number) == .orderedSame ? Self.street(near: tile.world(f.parts[0][0]), in: [tile], reach: 80) ?? "" : "" : String(f.contact.prefix { $0 != "\t" })
            guard let fit = fit(name, known), fit < 2 else { continue }
            let off = f.name.caseInsensitiveCompare(number) == .orderedSame ? 0 : min(9, 1 + abs(Double(Int(f.name.prefix { $0.isNumber }) ?? 0) - Double(Int(number.prefix { $0.isNumber }) ?? 0)) / 20)
            var place = Place(f, in: tile)
            if f.contact.isEmpty { place.number = f.name; place.street = known; place.name = place.address; place.sort = .address }
            found.append((place, Double(fit) + off + meters(place.at) / 20_000))
          }
        }
        // The number that fits best is enough.
        if let best = found.filter({ $0.place.sort == .address }).min(by: { $0.score < $1.score }) { found = [best] }
      }
      if found.isEmpty {
        var streets: [String: (Place, Double)] = [:]
        for tile in features(.transportation, 25) {
          for f in tile.features where f.kind.isRoad && !f.name.isEmpty {
            guard let fit = fit(name, f.name), fit < 2, let part = f.parts.first else { continue }
            var place = Place(); place.at = tile.world(part[part.count / 2]); place.name = f.name; place.street = f.name; place.sort = .address
            let score = 2 + Double(fit) + meters(place.at) / 5000
            if score < streets[f.name]?.1 ?? .infinity { streets[f.name] = (place, score) }
          }
        }
        found += streets.values.map { ($0.0, $0.1) }
      }
    }
    // The same place again, as the map has it
    if !famous.isEmpty { found.removeAll { f in famous.contains { World.distance($0.at, f.place.at) < 300 && fit(words($0.name), f.place.name).map { $0 < 2 } == true } } }
    found += famous.map { ($0, 0.2) }
    if found.isEmpty, failed { throw MapFailure.offline }
    var seen: Set<String> = [], result: [Place] = []
    for (place, _) in found.sorted(by: { ($0.score, $0.place.name) < ($1.score, $1.place.name) }) where seen.insert("\(fold(place.name)) \(Int(place.latitude * 1000)) \(Int(place.longitude * 1000))").inserted {
      var place = place
      if place.sort != .area { complete(&place) }
      result.append(place)
      if result.count == q.limit { break }
    }
    return result
  }
  /// The nearest road with a name.
  private static func street(near p: SIMD2<Double>, in tiles: [Tile], reach: Double) -> String? {
    var near = reach, name: String?
    for tile in tiles {
      let local = SIMD2<Float>((p - tile.id.origin) / tile.id.side), side = Float(reach / World.meters(at: p) * Double(1 << tile.id.z))
      for f in tile.features where f.kind.isRoad && f.kind != .path && !f.name.isEmpty && f.low.x - side < local.x && f.low.y - side < local.y && f.high.x + side > local.x && f.high.y + side > local.y {
        for part in f.parts { for (a, b) in zip(part, part.dropFirst()) { let d = distance(p, tile.world(a), tile.world(b)); if d < near { near = d; name = f.name } } }
      }
    }
    return name
  }
  /// Adds the city and the country.
  private static func complete(_ place: inout Place) {
    let country = place.country.isEmpty ? World.country(at: place.at) ?? World.countryOfCoast(at: place.at) : place.country
    if let country { place.country = country }
    if let city = World.city(near: place.at, country: country) ?? World.city(near: place.at, country: nil) {
      // Far from any city, such as on a mountain, only the time is the same.
      if World.reaches(city, place.at) { place.fill(city) } else { place.timeZone = city.timeZone }
    }
    // The order of number and street is the country's.
    if place.sort == .address, !place.number.isEmpty { place.name = place.address }
  }
  /// While a person types. Blocks.
  public static func suggestions(_ question: Question, wantsQueries: Bool) throws -> [(title: String, subtitle: String, place: Place?)] {
    var q = question; q.limit = 12
    if isCutOff { throw MapFailure.offline }
    var list: [(title: String, subtitle: String, place: Place?)] = [], places: [Place] = []
    if wantsQueries, Category.search(q.text) != nil { list.append((q.text.prefix(1).uppercased() + q.text.dropFirst(), "Search Nearby", nil)) }
    if q.wantsAddresses, q.text.count > 1 {
      // Large ones and near ones first.
      func weight(_ c: City) -> Double { log10(Double(max(c.population, 1000))) - 1.2 * log10(World.distance(c.place, q.center) / 1000 + 50) }
      places = cities(q.text, unfinished: true, limit: 500).map { ($0, weight($0)) }.sorted { $0.1 > $1.1 }.prefix(4).map { Place($0.0) }
    }
    if q.wantsPlaces, q.text.count > 1 {
      let famous = landmarks(q.text, unfinished: true).filter { q.allows($0.category) }.sorted { World.distance($0.at, q.center) < World.distance($1.at, q.center) }.prefix(3)
      places += famous.map { var p = $0; complete(&p); return p }
    }
    do { places += try search(q).filter { p in !places.contains { $0.name == p.name && $0.city == p.city } } } catch { if places.isEmpty, list.isEmpty { throw error } }
    for p in places.prefix(15) {
      let line = p.sort == .area ? [p.region, p.countryName] : p.sort == .address ? [p.city, p.region, p.countryName] : [p.address, p.city, p.region]
      list.append((p.name, line.filter { !$0.isEmpty }.joined(separator: ", "), p))
    }
    return list
  }

  // MARK: What is at a place

  private static func ocean(_ latitude: Double, _ longitude: Double) -> String {
    if latitude > 66 { return "Arctic Ocean" }
    if latitude < -60 { return "Southern Ocean" }
    if longitude > 20, longitude < (latitude < -10 ? 145 : 100), latitude < 30 { return "Indian Ocean" }
    let side = latitude < 0 ? "South " : "North "
    return side + (longitude > (latitude > 17 ? -100 : latitude > 9 ? -84 : -70) && longitude < 60 ? "Atlantic Ocean" : "Pacific Ocean")
  }
  /// Blocks.
  public static func at(_ latitude: Double, _ longitude: Double) throws -> Place? {
    var place = Place(); place.latitude = latitude; place.longitude = longitude
    let p = place.at
    if let all = answers() {
      if all["error"] != nil { throw MapFailure.offline }
      if let list = all["reverse"] as? [[String: Any]] {
        let near = list.map { (Self.place($0), number($0["radius"]) ?? 200) }.filter { World.distance($0.0.at, p) <= $0.1 }.min { World.distance($0.0.at, p) < World.distance($1.0.at, p) }
        if let near { return near.0 }
      }
    }
    if isCutOff { throw MapFailure.offline }
    if let server = ProcessInfo.processInfo.environment["SIM_MAP_SEARCH"] { return try askReverse(server, place) }
    let country = World.country(at: p)
    // Coasts are drawn roughly, so a place on one can seem to be in the sea.
    guard let city = World.city(near: p, country: country), country != nil || World.distance(city.place, p) < 30_000 else {
      guard let country else { place.ocean = ocean(latitude, longitude); place.name = place.ocean; place.sort = .area; return place }
      place.country = country; place.name = place.countryName; place.sort = .area; return place
    }
    func tiles(_ theme: Theme, _ count: Int, _ reach: Double) -> [Tile] { (try? Maps.shared.around(theme, p, radius: reach / World.meters(at: p), count: count)) ?? [] }
    var best: (Place, Double)?
    for tile in tiles(.addresses, 4, 80) {
      for f in tile[.houseNumber] { let d = World.distance(tile.world(f.parts[0][0]), p); if d < best?.1 ?? 80 { best = (Place(f, in: tile), d) } }
    }
    if let best, !best.0.street.isEmpty { place = best.0; place.latitude = latitude; place.longitude = longitude; place.sort = .address } else {
      place.street = street(near: p, in: tiles(.transportation, 4, 200), reach: 200) ?? ""
      if let best, best.1 < 50, !place.street.isEmpty { place.number = best.0.name; place.country = country ?? "" }
      if !place.street.isEmpty { place.name = place.address; place.sort = .address }
    }
    var near = 1500.0
    for tile in tiles(.divisions, 4, 1500) { for f in tile[.suburb] { let d = World.distance(tile.world(f.parts[0][0]), p); if d < near { near = d; place.neighborhood = f.name } } }
    place.fill(city)
    if place.name.isEmpty { place.name = place.city; place.sort = .area }
    return place
  }
  /// In meters, to a line.
  static func distance(_ p: SIMD2<Double>, _ a: SIMD2<Double>, _ b: SIMD2<Double>) -> Double {
    let d = b - a, l = d.x * d.x + d.y * d.y, t = l == 0 ? 0 : min(max(((p.x - a.x) * d.x + (p.y - a.y) * d.y) / l, 0), 1), q = a + d * t - p
    return (q.x * q.x + q.y * q.y).squareRoot() * World.meters(at: p)
  }

  // MARK: A server of one's own, which speaks Photon's language. https://github.com/komoot/photon

  private static func photon(_ server: String, _ path: String, _ items: [String: String]) throws -> [Place] {
    guard var parts = URLComponents(string: (server.hasSuffix("/") ? String(server.dropLast()) : server) + path) else { throw MapFailure.notFound }
    parts.queryItems = (parts.queryItems ?? []) + items.sorted { $0.key < $1.key }.map { URLQueryItem(name: $0.key, value: $0.value) }
    guard let url = parts.url, let json = try JSONSerialization.jsonObject(with: fetch(url)) as? [String: Any] else { throw MapFailure.notFound }
    return (json["features"] as? [[String: Any]] ?? []).compactMap { feature in
      guard let at = ((feature["geometry"] as? [String: Any])?["coordinates"] as? [Any])?.compactMap(number), at.count >= 2, let p = feature["properties"] as? [String: Any] else { return nil }
      func text(_ key: String) -> String { p[key] as? String ?? "" }
      var place = Place(); place.longitude = at[0]; place.latitude = at[1]
      place.number = text("housenumber"); place.street = text("street"); place.neighborhood = text("district"); place.city = text("city"); place.region = text("state"); place.postcode = text("postcode"); place.country = text("countrycode").uppercased()
      place.category = Category.name(text("osm_value")) ?? ""
      place.sort = ["place", "boundary"].contains(text("osm_key")) && place.number.isEmpty ? .area : place.category.isEmpty && !place.number.isEmpty ? .address : .point
      if place.sort == .area, text("type") == "city" { place.city = text("name") } else if text("type") == "street" { place.street = text("name"); place.sort = .address }
      place.name = text("name").isEmpty ? place.address : text("name")
      place.timeZone = World.city(near: place.at, country: place.country.isEmpty ? nil : place.country)?.timeZone ?? ""
      return place
    }
  }
  private static func ask(_ server: String, _ q: Question) throws -> [Place] {
    var items = ["q": q.text, "limit": "\(q.limit)"]
    if q.radius < 0.2 { let c = World.coordinate(q.center); items["lat"] = "\(c.latitude)"; items["lon"] = "\(c.longitude)" }
    return try photon(server, "/api", items).filter { $0.sort == .point ? q.wantsPlaces && q.allows($0.category) : q.wantsAddresses }
  }
  private static func askReverse(_ server: String, _ place: Place) throws -> Place? { try photon(server, "/reverse", ["lat": "\(place.latitude)", "lon": "\(place.longitude)"]).first }
}

extension Maps {
  /// The most detailed tiles around a place, the nearest first. Blocks.
  func around(_ theme: Theme, _ p: SIMD2<Double>, radius: Double, count: Int) throws -> [Tile] {
    guard let source = try waitForSource() else { throw MapFailure.offline }
    let own = source.themes == [.all] ? .all : theme
    guard let z = source.level(of: own, for: 16) else { return [] }
    let side = 1 / Double(1 << z), reach = min(max(Int((radius / side).rounded(.up)), 1), 6), middle = TileID(z: z, at: p), last = (1 << z) - 1
    var ids: [(TileID, Double)] = []
    for x in middle.x - reach...middle.x + reach {
      for y in max(middle.y - reach, 0)...min(middle.y + reach, last) {
        let id = TileID(z: z, x: (x + last + 1) % (last + 1), y: y), low = SIMD2(Double(x), Double(y)) * side, near = pointwiseMin(pointwiseMax(p, low), low + side) - p, d = (near.x * near.x + near.y * near.y).squareRoot()
        if d <= radius { ids.append((id, d)) }
      }
    }
    return try load(own, ids.sorted { $0.1 < $1.1 }.prefix(count).map(\.0))
  }
  /// Several tiles at once. Blocks. A tile that fails is left out, but if all fail, that is an error.
  func load(_ theme: Theme, _ ids: [TileID]) throws -> [Tile] {
    let queue = OperationQueue(), lock = NSLock()
    queue.maxConcurrentOperationCount = 8
    nonisolated(unsafe) var tiles = [Tile?](repeating: nil, count: ids.count), failures = 0
    for (i, id) in ids.enumerated() { queue.addOperation { do { let tile = try self.tile(theme, id); lock.withLock { tiles[i] = tile } } catch { lock.withLock { failures += 1 } } } }
    queue.waitUntilAllOperationsAreFinished()
    if failures == ids.count, !ids.isEmpty { throw MapFailure.offline }
    return tiles.compactMap { $0 }
  }
}
