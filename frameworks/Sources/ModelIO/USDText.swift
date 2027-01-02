import Foundation

/// The text form of USD
final class USDText {
  private let b: [UInt8]; private var at = 0
  init(_ d: Data) { b = [UInt8](d) }

  // MARK: Words

  private func bad(_ what: String) -> USDError { USDError("The USD file has an unexpected \(what) in line \(b[..<min(at, b.count)].reduce(1) { $0 + ($1 == 10 ? 1 : 0) }).") }
  private func space() {
    while at < b.count {
      if b[at] <= 32 || b[at] == 59 { at += 1 }
      else if b[at] == 35 { while at < b.count, b[at] != 10 { at += 1 } }
      else if b[at] == 47, at + 1 < b.count, b[at + 1] == 42 { at += 2; while at < b.count, !(b[at] == 47 && b[at - 1] == 42) { at += 1 }; at += 1 }
      else { return }
    }
  }
  private var next: UInt8 { space(); return at < b.count ? b[at] : 0 }
  private func take(_ c: Character) -> Bool { if next == c.asciiValue! { at += 1; return true }; return false }
  private func need(_ c: Character) throws { guard take(c) else { throw bad("sign, not “\(c)”,") } }
  private func word() -> String {
    space(); let s = at; while at < b.count, b[at] >= 128 || b[at] == 95 || b[at] == 58 || (b[at] | 32 >= 97 && b[at] | 32 <= 122) || (b[at] >= 48 && b[at] <= 57) { at += 1 }; return String(decoding: b[s..<at], as: UTF8.self)
  }
  private func string() throws -> String {
    space(); guard at < b.count, b[at] == 34 || b[at] == 39 else { throw bad("sign, not a text,") }; let q = b[at], long = at + 2 < b.count && b[at + 1] == q && b[at + 2] == q; at += long ? 3 : 1
    var out: [UInt8] = []
    while at < b.count {
      if b[at] == q, !long || at + 2 < b.count && b[at + 1] == q && b[at + 2] == q { at += long ? 3 : 1; return String(decoding: out, as: UTF8.self) }
      if b[at] == 92, at + 1 < b.count { at += 1; out.append([110: 10, 116: 9, 114: 13][b[at]] ?? b[at]) } else { out.append(b[at]) }; at += 1
    }
    throw bad("end")
  }
  private func path() throws -> String { try need("<"); let s = at; while at < b.count, b[at] != 62 { at += 1 }; defer { at += 1 }; return String(decoding: b[s..<min(at, b.count)], as: UTF8.self) }
  private func asset() throws -> String {
    try need("@"); let long = at + 1 < b.count && b[at] == 64 && b[at + 1] == 64; if long { at += 2 }; let s = at
    while at < b.count, b[at] != 64 || long && !(at + 2 < b.count && b[at + 1] == 64 && b[at + 2] == 64) { at += 1 }; defer { at += long ? 3 : 1 }; return String(decoding: b[s..<min(at, b.count)], as: UTF8.self)
  }

  // MARK: Values

  /// Everything in a value, without its brackets
  private struct Flat { var numbers: [Double] = [], words: [String] = [], assets: [String] = [], paths: [String] = [], list = false, none = false }
  private func collect(_ f: inout Flat, _ depth: Int = 0) throws {
    guard depth < 32 else { throw bad("depth of brackets") }
    switch next {
    case 91, 40:  // [ (
      let round = b[at] == 40; if !round { f.list = true }; at += 1; while next != (round ? 41 : 93) { guard at < b.count else { throw bad("end") }; try collect(&f, depth + 1); _ = take(",") }; at += 1
    case 34, 39: f.words.append(try string())
    case 64: f.assets.append(try asset())
    case 60: f.paths.append(try path())
    case 43, 45, 46, 48...57:
      let s = at; at += 1; while at < b.count, (b[at] >= 48 && b[at] <= 57) || [43, 45, 46, 69, 101].contains(b[at]) { at += 1 }
      if b[s] == 45, at < b.count, b[at] == 105 { _ = word(); f.numbers.append(-.infinity); return }
      guard let n = Double(String(decoding: b[s..<at], as: UTF8.self)) else { throw bad("number") }; f.numbers.append(n)
    default:
      switch word() { case "true": f.numbers.append(1); case "false": f.numbers.append(0); case "inf": f.numbers.append(.infinity); case "nan": f.numbers.append(.nan); case "None": f.none = true; case "": throw bad("sign"); case let w: f.words.append(w) }
    }
  }
  private static let sizes: [String: Int] = ["matrix2d": 4, "matrix3d": 9, "matrix4d": 16, "frame4d": 16]
  private func value(_ type: String) throws -> _USDValue {
    if type == "dictionary" { return .dictionary(try dictionary()) }
    var f = Flat(); try collect(&f); if f.none { return .blocked }
    let array = type.hasSuffix("[]"), one = array ? String(type.dropLast(2)) : type
    switch one {
    case "asset": return array ? .assets(f.assets) : .asset(f.assets.first ?? "")
    case "token", "string": return array ? .words(f.words) : .word(f.words.first ?? "")
    case "rel": return .paths(f.paths)
    default: break
    }
    if one.hasPrefix("quat") {  // the text has the real part first
      let n = f.numbers.map(Float.init); var out: [Float] = []; for i in stride(from: 0, to: n.count - 3, by: 4) { out += [n[i + 1], n[i + 2], n[i + 3], n[i]] }; return .floats(out, 4)
    }
    let digit = one.reversed().first { $0.isNumber }.flatMap { $0.wholeNumberValue }, parts = Self.sizes[one] ?? (one.hasPrefix("int64") || one.hasPrefix("uint64") ? 1 : digit ?? (one.hasPrefix("color") || one.hasPrefix("normal") || one.hasPrefix("point") || one.hasPrefix("vector") ? 3 : 1))
    if parts == 1 {
      if !array { return f.numbers.first.map { .number($0) } ?? f.words.first.map { .word($0) } ?? f.paths.first.map { .paths([$0]) } ?? .blocked }
      if one.contains("int") || one == "bool" || one == "uchar" { return .ints(f.numbers.map { Int32(max(-2147483648, min(2147483647, $0))) }) }
    }
    return .floats(f.numbers.map(Float.init), parts)
  }
  /// A value in the information about a thing, where no type says what it is
  private func loose() throws -> _USDValue {
    if next == 123 { return .dictionary(try dictionary()) }
    var f = Flat(); try collect(&f); if f.none { return .blocked }
    if !f.assets.isEmpty { return f.list ? .assets(f.assets) : .asset(f.assets[0]) }; if !f.paths.isEmpty { return .paths(f.paths) }
    if !f.words.isEmpty || f.list && f.numbers.isEmpty { return f.list ? .words(f.words) : .word(f.words[0]) }
    return f.numbers.count == 1 && !f.list ? .number(f.numbers[0]) : .floats(f.numbers.map(Float.init), 1)
  }
  private func type() -> String { var t = word(); if t.isEmpty { return t }; let s = at; if take("["), take("]") { t += "[]" } else { at = s }; return t }
  private func dictionary() throws -> [String: _USDValue] {
    try need("{"); var all: [String: _USDValue] = [:]
    while !take("}") {
      guard at < b.count else { throw bad("end") }
      let t = type(), name = next == 34 || next == 39 ? try string() : word(); guard !name.isEmpty || next == 61 else { throw bad("sign") }; try need("="); all[name] = try value(t); _ = take(",")
    }
    return all
  }

  // MARK: Things

  func read() throws -> USDSpec { let root = USDSpec(""); try facts(root); while next != 0 { try statement(root) }; return root }

  /// What stands in round brackets after a thing
  private func facts(_ s: USDSpec) throws {
    guard take("(") else { return }
    while !take(")") {
      guard at < b.count else { throw bad("end") }
      if next == 34 || next == 39 { let text = try string(); s.fields["documentation"] = { .word(text) }; continue }
      var key = word(), way = ""; if ["prepend", "append", "add", "delete", "reorder"].contains(key) { way = key; key = word() }
      guard !key.isEmpty else { throw bad("sign") }; try need("=")
      switch key {
      case "references", "payload":
        let all = try references(); if way == "delete" || way == "reorder" { break }; let name = key, old = s[name]
        if way != "", case .references(let before)? = old { s.fields[name] = { .references(before + all) } } else { s.fields[name] = { .references(all) } }
      case "variants": let d = try dictionary(); s.fields["variantSelection"] = { .dictionary(d) }
      case "subLayers":
        try need("["); var all: [String] = []; while !take("]") { all.append(try asset()); if next == 40 { var f = Flat(); while !take(")") { guard at < b.count else { throw bad("end") }; _ = word(); _ = take("="); try collect(&f) } }; _ = take(",") }; s.fields["subLayers"] = { .words(all) }
      default:
        let v = try loose(); if way == "delete" || way == "reorder" { break }
        let name = ["inherits": "inheritPaths", "variantSets": "variantSetNames"][key] ?? key, old = way.isEmpty ? nil : s[name], list = (old?.words ?? []) + v.words
        if old != nil { if case .paths = v { s.fields[name] = { .paths(list) } } else { s.fields[name] = { .words(list) } } } else { s.fields[name] = { v } }
      }
      _ = take(",")
    }
  }
  private func references() throws -> [USDReferenceBox] {
    var all: [USDReferenceBox] = []
    func one() throws {
      var r = USDReference(); if next == 64 { r.asset = try asset() }; if next == 60 { r.path = try path() }
      if take("(") { while !take(")") { guard at < b.count else { throw bad("end") }; let k = word(); try need("="); let v = k == "customData" ? .dictionary(try dictionary()) : try loose(); if k == "offset" { r.offset = v.number ?? 0 } else if k == "scale" { r.scale = v.number ?? 1 } } }
      all.append(USDReferenceBox(to: r))
    }
    if take("[") { while !take("]") { guard next == 64 || next == 60 else { throw bad("sign") }; try one(); _ = take(",") } } else if next == 64 || next == 60 { try one() } else { _ = word() }
    return all
  }
  private func body(_ s: USDSpec) throws { try need("{"); while !take("}") { guard at < b.count else { throw bad("end") }; try statement(s) } }

  private func statement(_ s: USDSpec) throws {
    var key = word()
    switch key {
    case "def", "over", "class":
      let type = next == 34 || next == 39 ? "" : word(), child = USDSpec(try string()); let kind = key == "def" ? 0.0 : key == "over" ? 1 : 2
      child.fields["specifier"] = { .number(kind) }; if !type.isEmpty { child.fields["typeName"] = { .word(type) } }
      try facts(child); try body(child); s.children.append(child); return
    case "variantSet":
      let set = try string(); try need("="); try need("{")
      while !take("}") { guard at < b.count else { throw bad("end") }; let name = try string(), spec = USDSpec("{\(set)=\(name)}"); try facts(spec); try body(spec); s.variants[set, default: [:]][name] = spec }
      return
    case "reorder": _ = word(); try need("="); var f = Flat(); try collect(&f); return
    case "": throw bad("sign")
    default: break
    }
    var way = ""; while ["custom", "uniform", "varying", "config", "prepend", "append", "add", "delete"].contains(key) { if ["prepend", "append", "add", "delete"].contains(key) { way = key }; key = word() }
    var type = key; let keep = at; if take("["), take("]") { type += "[]" } else { at = keep }
    let name = word(); guard !name.isEmpty else { throw bad("sign") }
    let p: USDSpec; if let old = s.properties.first(where: { $0.name == name }) { p = old.spec } else { p = USDSpec(name); s.properties.append((name, p)) }
    if type == "rel" { if take("=") { var f = Flat(); try collect(&f); if way != "delete" { let all = (way.isEmpty ? [] : p["targetPaths"]?.words ?? []) + f.paths; p.fields["targetPaths"] = { .paths(all) } } }; try facts(p); return }
    p.fields["typeName"] = { .word(type) }
    if take(".") {
      let part = word(); try need("=")
      if part == "timeSamples" {
        try need("{"); var all: [(Double, _USDValue)] = []
        while !take("}") { var f = Flat(); guard at < b.count else { throw bad("end") }; try collect(&f); try need(":"); all.append((f.numbers.first ?? 0, try value(type))); _ = take(",") }
        all.sort { $0.0 < $1.0 }; let times = all.map(\.0), values = all.map(\.1); p.fields["timeSamples"] = { .samples(times, values.map { v in { v } }) }
      } else if part == "connect" { var f = Flat(); try collect(&f); if way != "delete" { let all = f.paths; p.fields["connectionPaths"] = { .paths(all) } } }
      else { var f = Flat(); if next == 123 { _ = try dictionary() } else { try collect(&f) } }
    } else if take("=") { let v = try value(type); p.fields["default"] = { v } }
    try facts(p)
  }
}
