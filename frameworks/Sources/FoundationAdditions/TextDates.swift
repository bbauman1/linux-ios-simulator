import Foundation

/// Finds days and times in texts, for NSDataDetector: "tomorrow at 9", "Friday, March 5th 3-5 pm", "2027-01-05T10:00Z".
/// English, and the days, months and a few words of other languages. A day without a time is at noon, as at Apple.
@_spi(Simulator) public struct TextDates {
  public struct Match { public var range: NSRange, date: Date, zone: TimeZone?, duration: TimeInterval }
  private enum Day { case day(year: Int?, month: Int, day: Int), weekday(Int, which: Which), after(Int, Calendar.Component), exact(Date, TimeZone?, hasTime: Bool) }
  private enum Which { case coming, this, next, last }
  private struct Time { var hour: Int, minute = 0, second = 0
    var half: Int?
    var zone: TimeZone?
    var end: (hour: Int, minute: Int, half: Int?)? }
  private struct Piece { var range: NSRange, day: Day?, time: Time?, isWeak = false }  // a weak one counts only next to another

  private static func pattern(_ p: String) -> NSRegularExpression { try! NSRegularExpression(pattern: p, options: .caseInsensitive) }
  private static let edge = #"(?<![\p{L}\p{N}])"#, over = #"(?![\p{L}\p{N}])"#
  private struct Words {
    var months: [String: Int] = [:], days: [String: Int] = [:], short: Set<String> = [], near: [String: Int] = ["today": 0, "tomorrow": 1, "tmrw": 1, "yesterday": -1, "day after tomorrow": 2, "the day after tomorrow": 2, "day before yesterday": -2, "the day before yesterday": -2]
    init(_ locale: Locale) {
      let f = DateFormatter(); f.calendar = Calendar(identifier: .gregorian)
      for l in [Locale(identifier: "en_US"), locale] {
        f.locale = l
        for list in [f.monthSymbols, f.standaloneMonthSymbols, f.shortMonthSymbols, f.shortStandaloneMonthSymbols] { for (i, m) in (list ?? []).enumerated() where Int(m) == nil { months[clean(m)] = i + 1 } }
        for list in [f.shortWeekdaySymbols, f.shortStandaloneWeekdaySymbols, f.weekdaySymbols, f.standaloneWeekdaySymbols] { for (i, d) in (list ?? []).enumerated() { days[clean(d)] = i + 1 } }
        for d in f.weekdaySymbols + f.standaloneWeekdaySymbols { short.remove(clean(d)) }; for d in (f.shortWeekdaySymbols ?? []) where !(f.weekdaySymbols ?? []).contains(d) { short.insert(clean(d)) }
      }
      months["sept"] = 9; for (d, i) in [("tues", 3), ("weds", 4), ("thur", 5), ("thurs", 5)] { days[d] = i; short.insert(d) }
      let more: [String: [String: Int]] = ["de": ["heute": 0, "morgen": 1, "übermorgen": 2, "gestern": -1], "fr": ["aujourd'hui": 0, "demain": 1, "après-demain": 2, "hier": -1], "es": ["hoy": 0, "mañana": 1, "pasado mañana": 2, "ayer": -1], "it": ["oggi": 0, "domani": 1, "dopodomani": 2, "ieri": -1],
        "pt": ["hoje": 0, "amanhã": 1, "ontem": -1], "nl": ["vandaag": 0, "morgen": 1, "overmorgen": 2, "gisteren": -1], "sv": ["idag": 0, "imorgon": 1, "igår": -1], "da": ["i dag": 0, "i morgen": 1, "i går": -1], "nb": ["i dag": 0, "i morgen": 1, "i går": -1]]
      near.merge(more[locale.language.languageCode?.identifier ?? ""] ?? [:]) { $1 }
    }
    private func clean(_ s: String) -> String { s.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: ".")) }
    static func any(_ k: some Collection<String>) -> String { k.sorted { $0.count > $1.count }.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|") }
  }
  private static let numbers = ["a": 1, "an": 1, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10, "a couple of": 2]
  private static let units: [String: Calendar.Component] = ["second": .second, "sec": .second, "minute": .minute, "min": .minute, "hour": .hour, "hr": .hour, "day": .day, "week": .weekOfYear, "month": .month, "year": .year]
  private static let zones = ["utc": 0, "gmt": 0, "z": 0, "est": -5, "edt": -4, "cst": -6, "cdt": -5, "mst": -7, "mdt": -6, "pst": -8, "pdt": -7, "cet": 1, "cest": 2, "bst": 1]
  private static let cities = ["et": "America/New_York", "ct": "America/Chicago", "mt": "America/Denver", "pt": "America/Los_Angeles"]

  private let now: Date, calendar: Calendar, locale: Locale
  private let words: Words, rules: [(NSRegularExpression, (TextDates, [String?]) -> (Day?, Time?, Bool)?)]
  public init(now: Date = Date(), calendar base: Calendar = .current, locale: Locale = .current) {
    var c = Calendar(identifier: .gregorian); c.timeZone = base.timeZone; c.locale = locale; self.now = now; calendar = c; self.locale = locale; let w = Words(locale); words = w
    let month = Words.any(w.months.keys), day = Words.any(w.days.keys), near = Words.any(w.near.keys), lead = "(?:(?:\(day))\\.?,?\\s+(?:the\\s+)?)?", half = #"(?:\s*([ap])\.?m\b\.?)"#, zone = #"(?:\s*\(?\b(utc|gmt(?:[+-]\d{1,2}(?::?\d{2})?)?|[ecmp][sd]?t|cest|cet|bst)\b\)?)?"#, clock = #"(\d{1,2})(?:[:.](\d{2})(?::(\d{2}))?)?"#
    func rule(_ p: String, _ make: @escaping (TextDates, [String?]) -> (Day?, Time?, Bool)?) -> (NSRegularExpression, (TextDates, [String?]) -> (Day?, Time?, Bool)?) { (Self.pattern(Self.edge + "(?:" + p + ")" + Self.over), make) }
    func int(_ s: String?) -> Int? { s.flatMap { Int($0) } }
    rules = [
      rule(#"(\d{4})-(\d{2})-(\d{2})(?:[T ](\d{2}):(\d{2})(?::(\d{2})(?:\.\d+)?)?\s?(Z|[+-]\d{2}:?\d{2})?)?"#) { s, g in
        guard let y = int(g[1]), let m = int(g[2]), let d = int(g[3]), s.exists(y, m, d) else { return nil }; guard let h = int(g[4]), h < 24, let n = int(g[5]), n < 60 else { return (.day(year: y, month: m, day: d), nil, false) }
        let z = g[7].flatMap(Self.zone); var c = s.calendar; if let z { c.timeZone = z }; return c.date(from: DateComponents(year: y, month: m, day: d, hour: h, minute: n, second: int(g[6]) ?? 0)).map { (.exact($0, z, hasTime: true), nil, false) } },
      rule(lead + "(\(month))\\.?\\s+(\\d{1,2})(?:st|nd|rd|th)?(?!:|\\s*[ap]\\.?m\\b)(?:,?\\s+(\\d{4})(?!:))?") { s, g in s.named(w.months[g[1]!.lowercased()], int(g[2]), int(g[3])) },
      rule(lead + "(\\d{1,2})(?:st|nd|rd|th|\\.)?\\s+(?:of\\s+|de\\s+)?(\(month))\\.?(?:,?\\s+(?:de\\s+)?(\\d{4})(?!:))?") { s, g in s.named(w.months[g[2]!.lowercased()], int(g[1]), int(g[3])) },
      rule(lead + #"(\d{1,2})([/.-])(\d{1,2})\2(\d{4}|\d{2})"#) { s, g in s.numeric(int(g[1]), int(g[3]), int(g[4]), dots: g[2] == ".") },
      rule(lead + #"(\d{1,2})/(\d{1,2})"#) { s, g in s.numeric(int(g[1]), int(g[2]), nil, dots: false).map { ($0.0, $0.1, true) } },
      rule("(?:(this|next|last|coming)\\s+)?(\(day))\\.?") { _, g in let d = g[2]!.lowercased(), which: Which = switch g[1]?.lowercased() { case "next": .next; case "last": .last; case "this", "coming": .this; default: .coming }; return (.weekday(w.days[d]!, which: which), nil, g[1] == nil && w.short.contains(d)) },
      rule("(\(near))") { _, g in (.after(w.near[g[1]!.lowercased()]!, .day), nil, false) },
      rule("(tonight)") { _, _ in (.after(0, .day), Time(hour: 20, half: nil), false) },
      rule("next\\s+(week|month|year)") { _, g in (.after(1, Self.units[g[1]!.lowercased()]!), nil, false) },
      rule("(?:in|within)\\s+(\\d{1,3}|\(Words.any(Self.numbers.keys)))\\s+(\(Words.any(Self.units.keys)))s?") { _, g in let n = int(g[1]) ?? Self.numbers[g[1]!.lowercased()] ?? 1; return (.after(n, Self.units[g[2]!.lowercased()]!), nil, false) },
      // Times: with a second one, until then
      rule(clock + half + "?\\s*(?:-|–|to|until|till)\\s*(\\d{1,2})(?::(\\d{2}))?" + half + "?" + zone) { _, g in
        guard let h = int(g[1]), let e = int(g[5]) else { return nil }; let m = int(g[2]), n = int(g[6]), a = Self.half(g[4]), b = Self.half(g[7]); guard a != nil || b != nil || (m != nil && n != nil) else { return nil }
        return Self.time(h, m ?? 0, 0, a ?? (b == 1 && h > e && h != 12 ? 0 : b), g[8], end: (e, n ?? 0, b ?? a)).map { (nil, $0, false) } },
      rule(clock + half + zone) { _, g in Self.time(int(g[1])!, int(g[2]) ?? 0, int(g[3]) ?? 0, Self.half(g[4]), g[5]).map { (nil, $0, false) } },
      rule(#"(\d{1,2}):(\d{2})(?::(\d{2}))?(?:\s*uhr)?"# + zone) { _, g in Self.time(int(g[1])!, int(g[2])!, int(g[3]) ?? 0, nil, g[4]).map { (nil, $0, false) } },
      rule(#"(\d{1,2})\s*(?:o['’]clock|uhr|h(?=\s|$))"#) { _, g in Self.time(int(g[1])!, 0, 0, nil, nil).map { (nil, $0, false) } },
      rule("(noon|midday|midnight)") { _, g in (nil, Time(hour: g[1]!.lowercased() == "midnight" ? 0 : 12, half: 2), false) },
      rule("(?:in the |this )?(morning|afternoon|evening|night)") { _, g in (nil, Time(hour: ["morning": 9, "afternoon": 15, "evening": 18, "night": 20][g[1]!.lowercased()]!, half: 2), true) },
      rule(#"(?<=\bat |\bum |\bà |\balle |\blas |\bàs |\bom |\bkl |\bkl\. |@ ?)(\d{1,2})"#) { _, g in Self.time(int(g[1])!, 0, 0, nil, nil).map { (nil, $0, true) } },
    ]
  }
  private static func half(_ s: String?) -> Int? { s.map { $0.lowercased() == "p" ? 1 : 0 } }
  private static func time(_ h: Int, _ m: Int, _ s: Int, _ half: Int?, _ zone: String?, end: (Int, Int, Int?)? = nil) -> Time? {
    guard m < 60, s < 60, half == nil ? h < 24 : (1...12).contains(h), (end?.0 ?? 0) < 25 else { return nil }; return Time(hour: h, minute: m, second: s, half: half, zone: zone.flatMap(Self.zone), end: end)
  }
  private static func zone(_ name: String) -> TimeZone? {
    let n = name.lowercased(); if let h = zones[n] { return TimeZone(secondsFromGMT: h * 3600) }; if let c = cities[n] { return TimeZone(identifier: c) }
    let digits = n.drop { $0.isLetter }; guard let sign = digits.first, sign == "+" || sign == "-" else { return nil }; let d = digits.dropFirst().filter(\.isNumber), h = Int(d.count > 2 ? String(d.dropLast(2)) : d) ?? 0, m = d.count > 2 ? Int(d.suffix(2)) ?? 0 : 0; return TimeZone(secondsFromGMT: (sign == "-" ? -1 : 1) * (h * 3600 + m * 60))
  }
  private func exists(_ y: Int?, _ m: Int, _ d: Int) -> Bool { (1...12).contains(m) && d > 0 && d <= (m == 2 ? y.map { $0 % 4 == 0 && ($0 % 100 != 0 || $0 % 400 == 0) ? 29 : 28 } ?? 29 : [4, 6, 9, 11].contains(m) ? 30 : 31) }
  private func named(_ m: Int?, _ d: Int?, _ y: Int?) -> (Day?, Time?, Bool)? { guard let m, let d, exists(y, m, d) else { return nil }; return (.day(year: y, month: m, day: d), nil, false) }
  /// The month comes first in the United States and a few more places. A number over 12 is the day anywhere.
  private func numeric(_ a: Int?, _ b: Int?, _ y: Int?, dots: Bool) -> (Day?, Time?, Bool)? {
    guard let a, let b else { return nil }; let monthFirst = !dots && ["US", "PH", "CA", "FM", "MH", "PW", nil].contains(locale.region?.identifier), year = y.map { $0 < 100 ? $0 + ($0 < 70 ? 2000 : 1900) : $0 }
    for (m, d) in monthFirst ? [(a, b), (b, a)] : [(b, a), (a, b)] where exists(year, m, d) { return (.day(year: year, month: m, day: d), nil, false) }; return nil
  }

  // MARK: Putting pieces together
  public func matches(_ text: String, _ range: NSRange) -> [Match] {
    let source = text as NSString; var all: [Piece] = []
    for (r, make) in rules { for m in r.matches(in: text, range: range) where !all.contains(where: { NSIntersectionRange($0.range, m.range).length > 0 }) {
      if let (day, time, weak) = make(self, (0..<m.numberOfRanges).map { let g = m.range(at: $0); return g.location == NSNotFound ? nil : source.substring(with: g) }) { all.append(Piece(range: m.range, day: day, time: time, isWeak: weak)) }
    } }
    all.sort { $0.range.location < $1.range.location }; var out: [Match] = [], i = 0
    while i < all.count {
      var one = all[i], next = i + 1
      while next < all.count, let sum = join(one, all[next], source) { one = sum; next += 1 }
      if !one.isWeak, let m = resolve(one) { out.append(m) }; i = next
    }
    return out
  }
  private static let between = pattern(#"^(?:[\s,;(–@-]|\b(?:at|on|from|by|the|um|am|à|a|las|alle|às|om|kl|de)\b\.?)*$"#)
  private func join(_ a: Piece, _ b: Piece, _ s: NSString) -> Piece? {
    let gap = NSRange(location: NSMaxRange(a.range), length: b.range.location - NSMaxRange(a.range)), words = s.substring(with: gap); guard gap.length < 16, !words.contains("\n"), Self.between.firstMatch(in: words, options: [], range: NSRange(location: 0, length: gap.length)) != nil else { return nil }
    var out = a; out.range = NSUnionRange(a.range, b.range); out.isWeak = false
    switch (a.day, a.time, b.day, b.time) {
    case (_?, nil, nil, let t?): if case .exact = a.day { return nil }; out.time = t
    case (_?, let old?, nil, let t?): guard old.half == nil, old.hour == 20 else { if t.half == 2, t.hour != 12, t.hour != 0 { out.time = evening(old, t); return out }; if old.half == 2, old.hour != 12, old.hour != 0 { out.time = evening(t, old); return out }; return nil }; out.time = evening(t, Time(hour: 20, half: 2)) // "tonight at 9"
    case (nil, _?, let d?, nil): out.day = d
    case (nil, let t?, let d?, let other?): if other.half == nil, other.hour == 20 { out.day = d; out.time = evening(t, Time(hour: 20, half: 2)) } else { return nil }
    case (.weekday?, nil, .day?, nil): out.day = b.day; out.time = b.time
    default: return nil
    }
    return out
  }
  /// "9 in the evening" is after noon.
  private func evening(_ t: Time, _ part: Time) -> Time { var t = t; if t.half == nil { t.half = part.hour >= 12 && t.hour <= 12 ? 1 : t.hour <= 12 && part.hour < 12 ? 0 : nil }; return t }
  /// An hour without am or pm is in the waking part of the day: 1 to 6 are after noon.
  private func hour(_ h: Int, _ half: Int?) -> Int { switch half { case 0: h % 12; case 1: h % 12 + 12; case 2: h; default: (1...6).contains(h) ? h + 12 : h } }

  private func resolve(_ p: Piece) -> Match? {
    var c = calendar; if let z = p.time?.zone { c.timeZone = z }; var day = c.startOfDay(for: now), zone = p.time?.zone
    switch p.day {
    case .exact(let d, let z, _)?: return Match(range: p.range, date: d, zone: z, duration: 0)
    case .after(let n, let unit)?:
      guard let d = c.date(byAdding: unit, value: n, to: now) else { return nil }; if [.second, .minute, .hour].contains(unit) { return p.time == nil ? Match(range: p.range, date: d, zone: nil, duration: 0) : nil }; day = c.startOfDay(for: d)
    case .weekday(let w, let which)?:
      let today = c.component(.weekday, from: day); var n = (w - today + 7) % 7; switch which { case .coming, .this: break; case .next: n += n == 0 || (today - c.firstWeekday + 7) % 7 + n < 7 ? 7 : 0; case .last: n -= 7 }
      day = c.date(byAdding: .day, value: n, to: day) ?? day
    case .day(let y, let m, let d)?:
      let year = c.component(.year, from: now); func at(_ y: Int) -> Date? { exists(y, m, d) ? c.date(from: DateComponents(year: y, month: m, day: d)) : nil }
      if let y { guard let x = at(y) else { return nil }; day = x } else { guard let x = (year - 1...year + 8).lazy.compactMap(at).first(where: { $0.timeIntervalSince(now) > -60 * 86400 }) else { return nil }; day = x }  // without a year, the coming one or one just past
    case nil: break
    }
    guard let t = p.time else { return c.date(bySettingHour: 12, minute: 0, second: 0, of: day).map { Match(range: p.range, date: $0, zone: nil, duration: 0) } }
    guard let from = c.date(bySettingHour: hour(t.hour, t.half), minute: t.minute, second: t.second, of: day) else { return nil }; var length = 0.0
    if let e = t.end { var h = e.half == nil && t.half == nil && e.hour < 24 ? hour(e.hour, t.hour > 12 ? 2 : nil) : hour(e.hour, e.half), d = day; if h == 24 { h = 0 }; if h * 60 + e.minute <= hour(t.hour, t.half) * 60 + t.minute { d = c.date(byAdding: .day, value: 1, to: day) ?? day }; length = c.date(bySettingHour: h, minute: e.minute, second: 0, of: d)?.timeIntervalSince(from) ?? 0 }
    zone = t.zone; return Match(range: p.range, date: from, zone: zone, duration: length)
  }
}

/// Addresses as they are written in the United States, and flights of large airlines
enum TextPlaces {
  private static let states = "A[KLRZ]|C[AOT]|D[CE]|FL|GA|HI|I[ADLN]|K[SY]|LA|M[ADEINOST]|N[CDEHJMVY]|O[HKR]|P[AR]|RI|S[CD]|T[NX]|UT|V[AT]|W[AIVY]|Alabama|Alaska|Arizona|Arkansas|California|Colorado|Connecticut|Delaware|Florida|Georgia|Hawaii|Idaho|Illinois|Indiana|Iowa|Kansas|Kentucky|Louisiana|Maine|Maryland|Massachusetts|Michigan|Minnesota|Mississippi|Missouri|Montana|Nebraska|Nevada|New Hampshire|New Jersey|New Mexico|New York|North Carolina|North Dakota|Ohio|Oklahoma|Oregon|Pennsylvania|Rhode Island|South Carolina|South Dakota|Tennessee|Texas|Utah|Vermont|Virginia|Washington|West Virginia|Wisconsin|Wyoming"
  private static let address = try! NSRegularExpression(pattern: #"(?<![\p{L}\p{N}])(\d{1,6}(?:-\d+)?[A-Z]?\s+(?:[NSEW]\.?\s+|North\s+|South\s+|East\s+|West\s+)?(?:(?:[A-Z][\p{L}'’.]*|\d{1,3}(?:st|nd|rd|th))\s+){0,4}(?:Street|St|Avenue|Ave|Road|Rd|Boulevard|Blvd|Drive|Dr|Lane|Ln|Way|Court|Ct|Place|Pl|Square|Sq|Terrace|Ter|Parkway|Pkwy|Highway|Hwy|Circle|Cir|Loop|Broadway|Infinite Loop)\b\.?(?:\s+(?:NW|NE|SW|SE|N|S|E|W)\b)?(?:,?\s+(?:Apt|Suite|Ste|Unit|Floor|#)\.?\s*[\p{L}\p{N}-]+)?)(?:(?:,\s*|\s*\n\s*|\s+)([A-Z][\p{L}.'’]*(?:\s[A-Z][\p{L}.'’]*){0,3}),?\s+("# + states + #")\b(?:,?\s+(\d{5}(?:-\d{4})?))?(?:,?\s*(USA|United States|U\.S\.A\.))?)?"#)
  static func addresses(_ text: String, _ range: NSRange) -> [(NSRange, [NSTextCheckingKey: String])] {
    address.matches(in: text, range: range).map { m in
      var all: [NSTextCheckingKey: String] = [:]; for (i, key) in [(1, NSTextCheckingKey.street), (2, .city), (3, .state), (4, .zip), (5, .country)] where m.range(at: i).location != NSNotFound { all[key] = (text as NSString).substring(with: m.range(at: i)) }; return (m.range, all)
    }
  }
  private static let airlines = ["AA": "American Airlines", "DL": "Delta Air Lines", "UA": "United Airlines", "WN": "Southwest Airlines", "B6": "JetBlue Airways", "AS": "Alaska Airlines", "NK": "Spirit Airlines", "F9": "Frontier Airlines", "AC": "Air Canada", "BA": "British Airways", "LH": "Lufthansa", "AF": "Air France", "KL": "KLM", "LX": "Swiss", "OS": "Austrian Airlines", "IB": "Iberia", "EK": "Emirates", "QR": "Qatar Airways", "TK": "Turkish Airlines", "SQ": "Singapore Airlines", "QF": "Qantas", "NH": "All Nippon Airways", "JL": "Japan Airlines", "CX": "Cathay Pacific", "VS": "Virgin Atlantic", "FR": "Ryanair", "U2": "easyJet"]
  private static let flight = try! NSRegularExpression(pattern: "(?<![\\p{L}\\p{N}])(?:(?:[Ff]light\\s+)?(" + airlines.keys.sorted().joined(separator: "|") + ")\\s?(\\d{2,4})|(" + airlines.values.sorted { $0.count > $1.count }.map { $0.replacingOccurrences(of: #" (Airlines|Air Lines|Airways)$"#, with: "(?: $1)?", options: .regularExpression) }.joined(separator: "|") + ")\\s+(?:[Ff]light\\s+)?#?(\\d{1,4}))(?![\\p{L}\\p{N}:/])")
  static func flights(_ text: String, _ range: NSRange) -> [(NSRange, [NSTextCheckingKey: String])] {
    let s = text as NSString; return flight.matches(in: text, range: range).map { m in
      if m.range(at: 1).location != NSNotFound { return (m.range, [.airline: airlines[s.substring(with: m.range(at: 1))]!, .flight: s.substring(with: m.range(at: 2))]) }
      let name = s.substring(with: m.range(at: 3)); return (m.range, [.airline: airlines.values.first { $0.hasPrefix(name) } ?? name, .flight: s.substring(with: m.range(at: 4))])
    }
  }
}
