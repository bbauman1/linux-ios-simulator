import Foundation

/// Reads speech markup (SSML) into the text to speak.
struct SpokenMarkup {
  var text = "", rate: Float = 1, pitch: Float = 1

  init?(_ source: String) {
    var open: [String] = [], silent = 0, seen = false, rest = Substring(source)[...], prosody: (rate: Float, pitch: Float, start: Int)?
    func pause(_ mark: String) { let t = text.trimmingCharacters(in: .whitespacesAndNewlines); if let last = t.last { text = last.isPunctuation ? t + " " : t + mark + " " } }
    while let start = rest.firstIndex(of: "<") {
      guard say(rest[..<start], when: silent == 0, inside: !open.isEmpty) else { return nil }
      rest = rest[start...]
      if rest.hasPrefix("<!--") { guard let end = rest.range(of: "-->") else { return nil }; rest = rest[end.upperBound...]; continue }
      if rest.hasPrefix("<![CDATA[") {
        guard !open.isEmpty, let end = rest.range(of: "]]>") else { return nil }
        if silent == 0 { text += rest[..<end.lowerBound].dropFirst(9) }; rest = rest[end.upperBound...]; continue
      }
      guard let end = Self.end(of: rest) else { return nil }
      var tag = rest[rest.index(after: start)..<end]; rest = rest[rest.index(after: end)...]
      if tag.first == "?" || tag.first == "!" { continue }
      if tag.first == "/" {
        let name = tag.dropFirst().trimmingCharacters(in: .whitespacesAndNewlines); guard open.popLast() == name else { return nil }
        if name == "sub", silent > 0 { silent -= 1 }
        if name == "s" || name == "p" { pause(".") }
        continue
      }
      let alone = tag.last == "/"; if alone { tag = tag.dropLast() }
      let name = String(tag.prefix { !$0.isWhitespace }); guard !name.isEmpty, let values = Self.attributes(tag.dropFirst(name.count)) else { return nil }
      if open.isEmpty { guard name == "speak", !seen else { return nil }; seen = true }
      switch name {
      case "break": if values["strength"] != "none" { pause(",") }
      case "sub" where !alone: if silent == 0 { text += values["alias"] ?? "" }; silent += 1
      case "prosody" where !alone && prosody == nil && text.allSatisfy(\.isWhitespace):
        prosody = (Self.amount(values["rate"], ["x-slow": 0.5, "slow": 0.8, "medium": 1, "fast": 1.25, "x-fast": 1.6]), Self.amount(values["pitch"], ["x-low": 0.6, "low": 0.8, "medium": 1, "high": 1.2, "x-high": 1.5]), 0)
      default: break
      }
      if !alone { open.append(name) }
    }
    guard say(rest, when: true, inside: false), open.isEmpty, seen else { return nil }
    text = text.split(whereSeparator: \.isWhitespace).joined(separator: " ")
    if let prosody { rate = prosody.rate; pitch = min(2, max(0.5, prosody.pitch)) }
  }

  private mutating func say(_ part: Substring, when loud: Bool, inside: Bool) -> Bool {
    guard inside else { return part.allSatisfy(\.isWhitespace) }
    guard let plain = Self.plain(part) else { return false }
    if loud { text += plain }
    return true
  }
  /// The ">" that closes a tag, which may also stand inside quotes.
  private static func end(of s: Substring) -> Substring.Index? {
    var quote: Character?
    for i in s.indices { let c = s[i]; if let q = quote { if c == q { quote = nil } } else if c == "\"" || c == "'" { quote = c } else if c == ">" { return i } }
    return nil
  }
  private static func attributes(_ s: Substring) -> [String: String]? {
    var rest = s.drop(while: \.isWhitespace), all: [String: String] = [:]
    while !rest.isEmpty {
      guard let equals = rest.firstIndex(of: "=") else { return nil }
      let name = rest[..<equals].trimmingCharacters(in: .whitespacesAndNewlines), value = rest[rest.index(after: equals)...].drop(while: \.isWhitespace)
      guard let quote = value.first, quote == "\"" || quote == "'", let end = value.dropFirst().firstIndex(of: quote), let plain = plain(value.dropFirst()[..<end]) else { return nil }
      all[name] = plain; rest = value[value.index(after: end)...].drop(while: \.isWhitespace)
    }
    return all
  }
  /// Text with its entities replaced, or nil if there is an unknown one.
  private static func plain(_ s: Substring) -> String? {
    var out = "", rest = s
    while let start = rest.firstIndex(of: "&") {
      out += rest[..<start]; guard let end = rest[start...].firstIndex(of: ";") else { return nil }
      let name = rest[rest.index(after: start)..<end]
      if let known = ["amp": "&", "lt": "<", "gt": ">", "quot": "\"", "apos": "'"][String(name)] { out += known }
      else if name.first == "#", let code = name.hasPrefix("#x") ? UInt32(name.dropFirst(2), radix: 16) : UInt32(name.dropFirst()), let scalar = Unicode.Scalar(code) { out.unicodeScalars.append(scalar) }
      else { return nil }
      rest = rest[rest.index(after: end)...]
    }
    return out + rest
  }
  /// "80%", "+10%", "-10%", "1.2" or a name.
  private static func amount(_ s: String?, _ names: [String: Float]) -> Float {
    guard let s = s?.trimmingCharacters(in: .whitespaces) else { return 1 }
    if let known = names[s] { return known }
    let relative = s.first == "+" || s.first == "-"
    if s.last == "%", let n = Float(s.dropLast()) { return max(0.1, relative ? 1 + n / 100 : n / 100) }
    return relative ? 1 : Float(s).map { max(0.1, $0) } ?? 1
  }
}
