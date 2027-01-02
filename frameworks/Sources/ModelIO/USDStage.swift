import Foundation
import simd

// Layers put together: what references, payloads, variants, inherited classes and sublayers say about one thing. The first one to say something wins.

/// Made once, and only read after that
public final class _USDProperty: @unchecked Sendable {
  fileprivate struct Opinion { let spec: USDSpec, map: (String) -> String, clock: (Double) -> Double }
  fileprivate var opinions: [Opinion] = []
  public let name: String
  fileprivate init(_ name: String) { self.name = name }
  /// A fact about the property, such as `interpolation`
  public func fact(_ field: String) -> _USDValue? { for o in opinions { if let v = o.spec[field] { if case .blocked = v { return nil }; return v } }; return nil }
  /// The value, or the first one of those that change. Something that a stronger layer says hides what a weaker one says about other times.
  public var value: _USDValue? {
    for o in opinions { if case .samples(_, let all)? = o.spec["timeSamples"] { return o.spec["default"] ?? all.first?() }; if let v = o.spec["default"] { if case .blocked = v { return nil }; return v } }; return nil
  }
  /// Times in the stage's time codes
  public var samples: [(time: Double, value: () -> _USDValue?)]? {
    for o in opinions { if case .samples(let times, let all)? = o.spec["timeSamples"] { return all.isEmpty ? nil : zip(times, all).map { (o.clock($0), $1) } }; if o.spec.fields["default"] != nil { return nil } }; return nil
  }
  /// The values that change, read once for many questions
  public var track: _USDTrack? { samples.map { _USDTrack(samples: $0, isTurn: fact("typeName")?.word?.hasPrefix("quat") == true, isWhole: ["int", "uint", "bool", "uchar"].contains { fact("typeName")?.word?.hasPrefix($0) == true }) } }
  public func value(at time: Double) -> _USDValue? { track.map { $0.value(at: time) } ?? value }
  /// What a relationship or a connection leads to
  public var targets: [String] { for o in opinions { if let v = o.spec["targetPaths"] ?? o.spec["connectionPaths"] { return v.words.map(o.map) } }; return [] }
  public var isConnected: Bool { opinions.contains { $0.spec.fields["connectionPaths"] != nil } }
}

public struct _USDTrack {
  let samples: [(time: Double, value: () -> _USDValue?)], isTurn: Bool
  /// Whole numbers stay until the next time. Others go there evenly.
  let isWhole: Bool
  public func value(at time: Double) -> _USDValue? {
    guard let last = samples.last else { return nil }; var low = 0, high = samples.count  // the first one that isn't before the time
    while low < high { let m = (low + high) / 2; if samples[m].time < time { low = m + 1 } else { high = m } }
    if low == samples.count { return last.value() }; if low == 0 || samples[low].time == time { return samples[low].value() }
    let a = samples[low - 1], b = samples[low], t = Float((time - a.time) / (b.time - a.time)); guard let x = a.value(), let y = b.value() else { return nil }; if isWhole { return x }
    switch (x, y) {
    case (.number(let p), .number(let q)): return .number(p + (q - p) * Double(t))
    case (.floats(let p, let n), .floats(let q, _)) where p.count == q.count:
      if n == 4, isTurn { return .floats(stride(from: 0, to: p.count, by: 4).flatMap { i in let r = simd_slerp(simd_quatf(ix: p[i], iy: p[i + 1], iz: p[i + 2], r: p[i + 3]), simd_quatf(ix: q[i], iy: q[i + 1], iz: q[i + 2], r: q[i + 3]), t).vector; return [r.x, r.y, r.z, r.w] }, 4) }
      return .floats(zip(p, q).map { $0 + ($1 - $0) * t }, n)
    default: return x
    }
  }
}

public final class _USDPrim: @unchecked Sendable {
  public let name: String, path: String
  public private(set) weak var parent: _USDPrim?
  public fileprivate(set) var type = "", children: [_USDPrim] = [], properties: [String: _USDProperty] = [:], facts: [String: _USDValue] = [:], isDefined = false, isClass = false
  /// The name in which `asset` stands in the layer that says something about this thing
  fileprivate var files: [String: String] = [:]
  fileprivate init(_ name: String, _ parent: _USDPrim?) { self.name = name; self.parent = parent; path = (parent.map { $0.path == "/" ? "" : $0.path } ?? "") + "/" + name }
  public subscript(_ p: String) -> _USDValue? { properties[p]?.value }
  public func number(_ p: String, _ usual: Double) -> Double { self[p]?.number ?? usual }
  public func child(_ name: String) -> _USDPrim? { children.first { $0.name == name } }
  /// What this thing or the nearest one around it says
  public func inherited(_ p: String) -> _USDProperty? { var up: _USDPrim? = self; while let one = up { if let it = one.properties[p], !it.targets.isEmpty { return it }; up = one.parent }; return nil }
  public var isInvisible: Bool { self["visibility"]?.word == "invisible" }
  public func walk(_ f: (_USDPrim) -> Void) { f(self); for c in children { c.walk(f) } }
}

public final class _USDStage: @unchecked Sendable {
  public let root = _USDPrim("", nil), url: URL?
  public private(set) var upAxis = "Y", metersPerUnit = 0.01, codesPerSecond = 24.0, start: Double?, end: Double?, defaultPrim: _USDPrim?
  private var layers: [String: USDSpec] = [:], place: USDPlace, active: [String] = []

  public static func reads(_ kind: String) -> Bool { ["usdz", "usdc", "usda", "usd"].contains(kind.lowercased()) }
  public convenience init(url: URL) throws { try self.init(try Data(contentsOf: url, options: .mappedIfSafe), url) }
  public init(_ data: Data, _ url: URL?) throws {
    self.url = url; var layer: USDSpec, name = url?.lastPathComponent ?? ""
    if data.starts(with: [0x50, 0x4b]) {
      place = try USDPlace(archive: data, url: url ?? URL(fileURLWithPath: "/model.usdz"))
      guard let first = ([place.first].compactMap { $0 } + place.entries.keys.sorted()).first(where: { Self.reads(($0 as NSString).pathExtension) }) else { throw USDError("The archive holds no USD model.") }; name = first; layer = try usdLayer(try place.data(first))
    } else { place = USDPlace(folder: (url ?? URL(fileURLWithPath: "/")).deletingLastPathComponent()); layer = try usdLayer(data) }
    layers[name] = layer
    if let a = layer["upAxis"]?.word { upAxis = a }; if let m = layer["metersPerUnit"]?.number, m > 0 { metersPerUnit = m }
    codesPerSecond = Self.speed(layer); start = layer["startTimeCode"]?.number; end = layer["endTimeCode"]?.number
    stack(root, layer, name) { s, at, depth in merge(root, s, At(layer: s, file: at, map: { $0 }, clock: { $0 }), depth) }
    tidy(root); defaultPrim = layer["defaultPrim"]?.word.flatMap { w in prim(w.hasPrefix("/") ? w : "/" + w) }
  }
  private static func speed(_ l: USDSpec) -> Double { for k in ["timeCodesPerSecond", "framesPerSecond"] { if let n = l[k]?.number, n > 0 { return n } }; return 24 }

  public func prim(_ path: String) -> _USDPrim? { var now: _USDPrim? = root; for part in path.split(separator: "/") { now = now?.child(String(part)) }; return now }
  /// A property by its whole path, `/Look/Shader.outputs:rgb`
  public func property(_ path: String) -> (_USDPrim, String)? { guard let dot = path.lastIndex(of: "."), let p = prim(String(path[..<dot])) else { return nil }; return (p, String(path[path.index(after: dot)...])) }
  /// A file that an attribute of this thing names
  public func file(_ prim: _USDPrim, _ property: String) -> URL? {
    guard let asset = prim[property]?.word, !asset.isEmpty else { return nil }; return place.find(asset, from: prim.files[property] ?? "").map(place.address)
  }

  // MARK: Putting together

  private struct At { let layer: USDSpec, file: String, map: (String) -> String, clock: (Double) -> Double }
  /// A layer and the ones below it
  private func stack(_ p: _USDPrim, _ layer: USDSpec, _ name: String, _ depth: Int = 0, _ f: (USDSpec, String, Int) -> Void) {
    f(layer, name, depth); guard depth < 20 else { return }
    for sub in layer["subLayers"]?.words ?? [] { if let (l, n) = load(sub, name) { stack(p, l, n, depth + 1, f) } }
  }
  private func load(_ asset: String, _ from: String) -> (USDSpec, String)? {
    guard let name = place.find(asset, from: from) else { NSLog("Model I/O: %@ isn't there.", asset); return nil }; if let l = layers[name] { return (l, name) }
    guard var d = try? place.data(name) else { return nil }
    if d.starts(with: [0x50, 0x4b]), let inner = try? USDPlace(archive: d, url: place.address(name)), let first = inner.first, let one = try? inner.data(first) { d = one }
    guard let l = try? usdLayer(d) else { NSLog("Model I/O: %@ can't be read.", asset); return nil }; layers[name] = l; return (l, name)
  }
  private func merge(_ p: _USDPrim, _ s: USDSpec, _ at: At, _ depth: Int) {
    guard depth < 200 else { return }
    if p.type.isEmpty, let t = s["typeName"]?.word { p.type = t }
    if let kind = s["specifier"]?.number { if kind == 0 { p.isDefined = true }; if kind == 2, !p.isDefined { p.isClass = true } }
    for key in ["active", "instanceable", "kind", "customData", "assetInfo", "displayName"] where p.facts[key] == nil { if s.fields[key] != nil { p.facts[key] = s[key] } }
    if let more = s["apiSchemas"]?.words { p.facts["apiSchemas"] = .words((p.facts["apiSchemas"]?.words ?? []) + more) }
    var picked: [String: _USDValue] = [:]; if case .dictionary(let d)? = s["variantSelection"] { picked = d }
    if case .dictionary(let old)? = p.facts["picked"] { picked.merge(old) { $1 } }; if !picked.isEmpty { p.facts["picked"] = .dictionary(picked) }
    for (name, spec) in s.properties {
      let own = p.properties[name] ?? _USDProperty(name); p.properties[name] = own
      if p.files[name] == nil, spec.fields["default"] != nil { p.files[name] = at.file }
      let path = p.path, map = at.map; own.opinions.append(.init(spec: spec, map: { t in t.hasPrefix("/") ? map(t) : Self.near(t, path) }, clock: at.clock))
    }
    for c in s.children { let child = p.child(c.name) ?? { let new = _USDPrim(c.name, p); p.children.append(new); return new }(); merge(child, c, at, depth + 1) }
    for path in s["inheritPaths"]?.words ?? [] { inside(p, path, at, depth) }
    for (set, all) in s.variants.sorted(by: { $0.key < $1.key }) {
      var pick: String?; if case .dictionary(let d)? = p.facts["picked"] { pick = d[set]?.word }; if let one = pick.flatMap({ all[$0] }) { merge(p, one, at, depth + 1) }
    }
    for field in ["references", "payload"] {
      guard case .references(let list)? = s[field] else { continue }
      for r in list.map(\.to) {
        if r.asset.isEmpty { inside(p, r.path, at, depth); continue }
        guard let (top, name) = load(r.asset, at.file) else { continue }
        let path = r.path.isEmpty ? top["defaultPrim"]?.word.map { $0.hasPrefix("/") ? $0 : "/" + $0 } ?? top.children.first.map { "/" + $0.name } ?? "" : r.path
        let mark = name + path; guard !active.contains(mark), active.count < 50 else { continue }; active.append(mark); defer { active.removeLast() }
        let to = p.path, rate = Self.speed(top), scale = r.scale * codesPerSecond / rate, outer = at.clock
        stack(p, top, name) { l, n, d in
          guard let one = l.at(path) else { return }
          merge(p, one, At(layer: l, file: n, map: { $0 == path || $0.hasPrefix(path + "/") || $0.hasPrefix(path + ".") ? to + $0.dropFirst(path.count) : $0 }, clock: { outer($0 * scale + r.offset) }), depth + 1)
        }
      }
    }
    for path in s["specializes"]?.words ?? [] { inside(p, path, at, depth) }
  }
  /// Something else of the same layer
  private func inside(_ p: _USDPrim, _ path: String, _ at: At, _ depth: Int) {
    let mark = at.file + path; guard let one = at.layer.at(path), path.count > 1, !active.contains(mark) else { return }; active.append(mark); defer { active.removeLast() }
    let to = p.path, map = at.map, kept = (p.isDefined, p.isClass)
    merge(p, one, At(layer: at.layer, file: at.file, map: { $0 == path || $0.hasPrefix(path + "/") || $0.hasPrefix(path + ".") ? to + $0.dropFirst(path.count) : map($0) }, clock: at.clock), depth + 1); (p.isDefined, p.isClass) = kept
  }
  private static func near(_ t: String, _ path: String) -> String {
    if t.hasPrefix(".") && !t.hasPrefix("..") { return path + t }; var parts = path.split(separator: "/")
    for part in t.split(separator: "/") { if part == ".." { _ = parts.popLast() } else { parts.append(part) } }; return "/" + parts.joined(separator: "/")
  }
  /// Leaves out what is switched off, and classes, which only lend what they say
  private func tidy(_ p: _USDPrim) { p.children.removeAll { $0.facts["active"]?.number == 0 || $0.isClass || !$0.isDefined }; p.children.forEach(tidy) }
}
