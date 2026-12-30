import Foundation

// Barcodes other than QR codes, written from their standards. The way through Aztec codes and PDF417 follows ZXing (Apache 2.0).

/// Stripes of a code with narrow and wide bars: "n" and "w", which start with a bar
private func bars(_ marks: some Sequence<Character>, dark: Bool = true) -> [Bool] {
  var out: [Bool] = [], dark = dark
  for mark in marks { out += [Bool](repeating: dark, count: mark == "w" ? 3 : 1); dark.toggle() }
  return out
}
/// Code 39 has no small letters: they become big ones.
func code39(_ text: [UInt8]) -> [Bool]? {
  let letters = Array("1234567890ABCDEFGHIJKLMNOPQRSTUVWXYZ-. *".utf8), signs = Array("$/+%".utf8)
  func one(_ c: UInt8) -> [Bool]? {
    if let k = signs.firstIndex(of: c) { return bars((0..<9).map { i in i % 2 == 1 && i != 7 - 2 * k ? "w" : "n" }) }
    guard let k = letters.firstIndex(of: c) else { return nil }
    // Two of five bars are wide, and one of the four gaps
    let wide = [[0, 4], [1, 4], [0, 1], [2, 4], [0, 2], [1, 2], [3, 4], [0, 3], [1, 3], [2, 3]][k % 10], gap = [1, 2, 3, 0][k / 10]
    return bars((0..<9).map { i in i % 2 == 0 ? (wide.contains(i / 2) ? "w" : "n") : (i / 2 == gap ? "w" : "n") })
  }
  var out: [Bool] = []
  for c in [42] + text.map({ $0 >= 97 && $0 <= 122 ? $0 - 32 : $0 }) + [42] { guard let next = one(c) else { return nil }; out += next + [false] }
  out.removeLast(); return text.isEmpty || text.contains(42) ? nil : out
}
/// Codabar starts and ends with one of A to D. Without them it gets A at both ends.
func codabar(_ text: [UInt8]) -> [Bool]? {
  let all: [Character: String] = ["0": "nnnnnww", "1": "nnnnwwn", "2": "nnnwnnw", "3": "wwnnnnn", "4": "nnwnnwn", "5": "wnnnnwn", "6": "nwnnnnw", "7": "nwnnwnn", "8": "nwwnnnn", "9": "wnnwnnn", "-": "nnnwwnn", "$": "nnwwnnn", ":": "wnnnwnw", "/": "wnwnnnw", ".": "wnwnwnn", "+": "nnwnwnw", "A": "nnwwnwn", "B": "nwnwnnw", "C": "nnnwnww", "D": "nnnwwwn"]
  var letters = text.map { Character(UnicodeScalar($0)).uppercased().first! }; guard !letters.isEmpty else { return nil }
  let ends: Set<Character> = ["A", "B", "C", "D"]
  if !ends.contains(letters[0]) { letters = ["A"] + letters + ["A"] }
  guard letters.count > 2, ends.contains(letters.last!), !letters.dropFirst().dropLast().contains(where: ends.contains) else { return nil }
  var out: [Bool] = []
  for c in letters { guard let marks = all[c] else { return nil }; out += bars(marks) + [false] }
  out.removeLast(); return out
}
/// Pairs of digits: one in the bars, the other in the gaps. An odd one gets a 0 in front.
func twoOfFive(_ text: [UInt8]) -> [Bool]? {
  guard !text.isEmpty, text.allSatisfy({ (48...57).contains($0) }) else { return nil }
  let wide = [[2, 3], [0, 4], [1, 4], [0, 1], [2, 4], [0, 2], [1, 2], [3, 4], [0, 3], [1, 3]], digits = (text.count % 2 == 1 ? [0] : []) + text.map { Int($0) - 48 }
  var out = bars("nnnn")
  for i in stride(from: 0, to: digits.count, by: 2) { out += bars((0..<10).map { k in wide[digits[i + k % 2]].contains(k / 2) ? "w" : "n" }) }
  return out + bars("wnn")
}
/// 12 digits, and a 13th that checks them, which may be there already
func ean13(_ text: [UInt8]) -> [Bool]? {
  guard text.count == 12 || text.count == 13, text.allSatisfy({ (48...57).contains($0) }) else { return nil }
  var digits = text.prefix(12).map { Int($0) - 48 }
  let check = (10 - digits.enumerated().reduce(0) { $0 + $1.element * ($1.offset % 2 == 1 ? 3 : 1) } % 10) % 10
  if text.count == 13, Int(text[12]) - 48 != check { return nil }
  digits.append(check)
  let left = [0x0D, 0x19, 0x13, 0x3D, 0x23, 0x31, 0x2F, 0x3B, 0x37, 0x0B], first = [0, 11, 13, 14, 19, 25, 28, 21, 22, 26][digits[0]]
  func seven(_ v: Int) -> [Bool] { (0..<7).map { v >> (6 - $0) & 1 == 1 } }
  func turned(_ v: Int) -> Int { (0..<7).reduce(0) { $0 | (v >> $1 & 1) << (6 - $1) } }
  var out = bars("nnn")
  for i in 1...6 { let v = left[digits[i]]; out += seven(first >> (6 - i) & 1 == 1 ? turned(v ^ 127) : v) }
  out += bars("nnnnn", dark: false)
  for i in 7...12 { out += seven(left[digits[i]] ^ 127) }
  return out + bars("nnn")
}

// MARK: PDF417

struct PDF417Wishes { var columns: Int?, rows: Int?, level: Int?, ratio = 3.0, compact = false, mode = 0, always = false, width = 0...Int.max, height = 0...Int.max }
/// The codewords of a text. Modes: 0 chooses, 1 is digits, 2 is text, 3 is bytes.
func pdf417Words(_ bytes: [UInt8], mode: Int, always: Bool) -> [Int]? {
  let mixed = Array("0123456789&\r\t,:#-.$/+%*=^".utf8), marks = Array(";<>@[\\]_`~!\r\t,:\n-.$/\"|*()?{}'".utf8)
  func isText(_ c: UInt8) -> Bool { c == 32 || (65...90).contains(c) || (97...122).contains(c) || mixed.contains(c) || marks.contains(c) }
  func isDigit(_ c: UInt8) -> Bool { (48...57).contains(c) }
  var words: [Int] = [], inText = true, set = 0  // 0 big letters, 1 small ones, 2 digits and signs, 3 punctuation
  func text(_ part: ArraySlice<UInt8>) {
    if !inText || always && words.isEmpty { words.append(900); set = 0 }; inText = true
    var values: [Int] = []; let part = Array(part)
    for (i, c) in part.enumerated() {
      let big = (65...90).contains(c), small = (97...122).contains(c), next = i + 1 < part.count ? part[i + 1] : 0
      var done = false
      while !done {
        done = true
        switch set {
        case 0:
          if big || c == 32 { values.append(c == 32 ? 26 : Int(c) - 65) } else if small { values.append(27); set = 1; done = false } else if mixed.contains(c) { values.append(28); set = 2; done = false } else { values += [29, marks.firstIndex(of: c)!] }
        case 1:
          if small || c == 32 { values.append(c == 32 ? 26 : Int(c) - 97) } else if big { values += [27, Int(c) - 65] } else if mixed.contains(c) { values.append(28); set = 2; done = false } else { values += [29, marks.firstIndex(of: c)!] }
        case 2:
          if c == 32 { values.append(26) } else if let k = mixed.firstIndex(of: c) { values.append(k) } else if big { values.append(28); set = 0; done = false } else if small { values.append(27); set = 1; done = false }
          else if marks.contains(next), !mixed.contains(next) { values.append(25); set = 3; done = false } else { values += [29, marks.firstIndex(of: c)!] }
        default:
          if let k = marks.firstIndex(of: c) { values.append(k) } else { values.append(29); set = 0; done = false }
        }
      }
    }
    if values.count % 2 == 1 { values.append(29); if set == 3 { set = 0 } }  // From punctuation, 29 goes back to big letters
    for i in stride(from: 0, to: values.count, by: 2) { words.append(values[i] * 30 + values[i + 1]) }
  }
  func digits(_ part: ArraySlice<UInt8>) {
    words.append(902); inText = false
    for start in stride(from: part.startIndex, to: part.endIndex, by: 44) {
      // A 1 in front, then the number in base 900
      var number = [1] + part[start..<min(start + 44, part.endIndex)].map { Int($0) - 48 }, out: [Int] = []
      while !number.isEmpty {
        var rest = 0, next: [Int] = []
        for d in number { rest = rest * 10 + d; if !next.isEmpty || rest >= 900 { next.append(rest / 900) }; rest %= 900 }
        out.append(rest); number = next
      }
      words += out.reversed()
    }
  }
  func plain(_ part: ArraySlice<UInt8>) {
    if part.count == 1, inText, mode != 3 { words += [913, Int(part.first!)]; return }
    words.append(part.count % 6 == 0 ? 924 : 901); inText = false
    var i = part.startIndex
    while i + 6 <= part.endIndex { var v = part[i..<(i + 6)].reduce(0) { $0 << 8 | Int($1) }; var five: [Int] = []; for _ in 0..<5 { five.append(v % 900); v /= 900 }; words += five.reversed(); i += 6 }
    words += part[i...].map(Int.init)
  }
  switch mode {
  case 1: guard bytes.allSatisfy(isDigit) else { return nil }; digits(bytes[...])
  case 2: guard bytes.allSatisfy(isText) else { return nil }; text(bytes[...])
  case 3: plain(bytes[...])
  default:
    var i = 0
    func run(_ from: Int, _ fits: (UInt8) -> Bool) -> Int { var n = 0; while from + n < bytes.count, fits(bytes[from + n]) { n += 1 }; return n }
    while i < bytes.count {
      let n = run(i, isDigit)
      if n >= 13 { digits(bytes[i..<(i + n)]); i += n; continue }
      var end = i; while end < bytes.count, isText(bytes[end]), run(end, isDigit) < 13 { end += 1 }
      if end - i >= 5 || end == bytes.count && end > i { text(bytes[i..<end]); i = end; continue }
      // Bytes, until text or digits are worth a change
      var stop = i; while stop < bytes.count, run(stop, isDigit) < 13, run(stop, isText) < 5 { stop += 1 }
      if stop == i { stop = i + 1 }
      plain(bytes[i..<stop]); i = stop
    }
  }
  return words
}
/// Rows of modules, each three pixels tall in the picture. nil if the text doesn't fit.
func pdf417(_ data: [Int], _ wish: PDF417Wishes) -> [[Bool]]? {
  let advised = data.count <= 40 ? 2 : data.count <= 160 ? 3 : data.count <= 320 ? 4 : data.count <= 863 ? 5 : 6
  let level = min(max(wish.level ?? advised, 0), 8), checks = 1 << (level + 1), least = data.count + 1 + checks
  guard least <= 928 else { return nil }
  func wide(_ c: Int) -> Int { 17 * (wish.compact ? c + 2 : c + 4) + 1 }
  var best: (columns: Int, rows: Int, off: Double)?
  for c in wish.columns.map({ $0...$0 }) ?? 1...30 {
    guard c > 0, c <= 30 else { return nil }
    let r = max((least + c - 1) / c, wish.rows ?? 3, 3)
    guard r <= 90, c * r <= 928, wish.width.contains(wide(c) + 4), wish.height.contains(r * 3 + 4), wish.rows == nil || r == wish.rows else { continue }
    let off = abs(Double(wide(c)) / Double(r * 3) - wish.ratio); if off < best?.off ?? .infinity { best = (c, r, off) }
  }
  guard let (columns, rows, _) = best else { return nil }
  var words = [columns * rows - checks] + data; words += [Int](repeating: 900, count: columns * rows - checks - words.count)
  // Reed and Solomon over the numbers up to 928; the roots are powers of 3
  var product = [1], root = 1
  for _ in 0..<checks { root = root * 3 % 929; var next = [Int](repeating: 0, count: product.count + 1); for (i, v) in product.enumerated() { next[i] = (next[i] + v) % 929; next[i + 1] = (next[i + 1] + v * (929 - root)) % 929 }; product = next }
  var rest = [Int](repeating: 0, count: checks)
  for word in words { let factor = (word + rest[0]) % 929; rest.removeFirst(); rest.append(0); for i in 0..<checks { rest[i] = (rest[i] + factor * (929 - product[i + 1])) % 929 } }
  words += rest.map { (929 - $0) % 929 }
  func seventeen(_ v: Int, _ count: Int = 17) -> [Bool] { (0..<count).map { v >> (count - 1 - $0) & 1 == 1 } }
  return (0..<rows).map { y in
    let kind = y % 3, base = 30 * (y / 3), a = (rows - 1) / 3, b = level * 3 + (rows - 1) % 3, c = columns - 1, table = 929 * kind
    var row = seventeen(0x1FEA8) + seventeen(pdf417Bars[table + base + [a, b, c][kind]])
    for x in 0..<columns { row += seventeen(pdf417Bars[table + words[y * columns + x]]) }
    return wish.compact ? row + [true] : row + seventeen(pdf417Bars[table + base + [c, a, b][kind]]) + seventeen(0x3FA29, 18)
  }
}

// MARK: Aztec

/// The shortest way to write a text: letters, digits and signs in their own sets, other bytes as they are
func aztecBits(_ text: [UInt8]) -> [Bool] {
  // Sets: 0 big letters, 1 small letters, 2 control signs, 3 punctuation, 4 digits
  var codes = [[Int?]](repeating: .init(repeating: nil, count: 256), count: 5)
  for i in 0..<26 { codes[0][65 + i] = i + 2; codes[1][97 + i] = i + 2 }
  for s in [0, 1, 2, 4] { codes[s][32] = 1 }
  for i in 1...13 { codes[2][i] = i + 1 }; for i in 27...31 { codes[2][i] = i - 12 }
  for (i, c) in "@\\^_`|~\u{7F}".utf8.enumerated() { codes[2][Int(c)] = i + 20 }
  codes[3][13] = 1; for (i, c) in "!\"#$%&'()*+,-./:;<=>?[]{}".utf8.enumerated() { codes[3][Int(c)] = i + 6 }
  for i in 0..<10 { codes[4][48 + i] = i + 2 }; codes[4][44] = 12; codes[4][46] = 13
  let pairs: [[UInt8]: Int] = [[13, 10]: 2, [46, 32]: 3, [44, 32]: 4, [58, 32]: 5]
  typealias Out = [(Int, Int)]  // value, bits
  let turns: [[Out]] = [
    [[], [(28, 5)], [(29, 5)], [(29, 5), (30, 5)], [(30, 5)]],
    [[(30, 5), (14, 4)], [], [(29, 5)], [(29, 5), (30, 5)], [(30, 5)]],
    [[(29, 5)], [(28, 5)], [], [(30, 5)], [(28, 5), (30, 5)]],
    [[(31, 5)], [(31, 5), (28, 5)], [(31, 5), (29, 5)], [], [(31, 5), (30, 5)]],
    [[(14, 4)], [(14, 4), (28, 5)], [(14, 4), (29, 5)], [(14, 4), (29, 5), (30, 5)], []]]
  func size(_ out: Out) -> Int { out.reduce(0) { $0 + $1.1 } }
  struct Step { var cost = Int.max, place = 0, set = 0, out: Out = [] }
  var best = [[Step]](repeating: .init(repeating: Step(), count: 5), count: text.count + 1); best[0][0].cost = 0
  func offer(_ place: Int, _ set: Int, _ from: (Int, Int), _ cost: Int, _ out: @autoclosure () -> Out) { if cost < best[place][set].cost { best[place][set] = Step(cost: cost, place: from.0, set: from.1, out: out()) } }
  for i in 0..<text.count {
    let c = Int(text[i]), pair = i + 1 < text.count ? pairs[[text[i], text[i + 1]]] : nil
    for s in 0..<5 where best[i][s].cost < Int.max {
      let cost = best[i][s].cost
      for t in 0..<5 {
        let turn = turns[s][t], after = cost + size(turn)
        if let code = codes[t][c] { let n = t == 4 ? 4 : 5; offer(i + 1, t, (i, s), after + n, turn + [(code, n)]) }
        if t == 3, let pair { offer(i + 2, t, (i, s), after + 5, turn + [(pair, 5)]) }
      }
      // For one sign only
      let n = s == 4 ? 4 : 5
      if s != 3, let code = codes[3][c] { offer(i + 1, s, (i, s), cost + n + 5, [(0, n), (code, 5)]) }
      if s != 3, let pair { offer(i + 2, s, (i, s), cost + n + 5, [(0, n), (pair, 5)]) }
      if s == 1 || s == 4, let code = codes[0][c] { offer(i + 1, s, (i, s), cost + n + 5, [(s == 1 ? 28 : 15, n), (code, 5)]) }
      // Bytes
      let home = s < 3 ? s : 0, turn = turns[s][home], start = cost + size(turn)
      for length in 1...min(text.count - i, 2078) {
        let cost = start + (length < 32 ? 10 : 21) + 8 * length
        if cost < best[i + length][home].cost { offer(i + length, home, (i, s), cost, turn + (length < 32 ? [(31, 5), (length, 5)] : [(31, 5), (0, 5), (length - 31, 11)]) + text[i..<(i + length)].map { (Int($0), 8) }) }
      }
    }
  }
  var place = text.count, set = (0..<5).min { best[text.count][$0].cost < best[text.count][$1].cost }!, parts: [Out] = []
  while place > 0 { let step = best[place][set]; parts.append(step.out); place = step.place; set = step.set }
  return parts.reversed().joined().flatMap { value, count in (0..<count).map { value >> (count - 1 - $0) & 1 == 1 } }
}
private func aztecStuffed(_ bits: [Bool], _ word: Int) -> [Int] {
  var out: [Int] = [], i = 0; let mask = (1 << word) - 2
  while i < bits.count {
    var v = 0; for j in 0..<word { if i + j >= bits.count || bits[i + j] { v |= 1 << (word - 1 - j) } }
    if v & mask == mask { v &= mask; i -= 1 } else if v & mask == 0 { v |= 1; i -= 1 }
    out.append(v); i += word
  }
  return out
}
/// Words with their check words after them, in the field of that many bits
private func aztecChecked(_ words: [Int], _ total: Int, _ bits: Int) -> [Int] {
  let field = [4: 0x13, 6: 0x43, 8: 0x12D, 10: 0x409, 12: 0x1069][bits]!, size = 1 << bits
  var power = [Int](repeating: 0, count: 2 * size), log = [Int](repeating: 0, count: size), v = 1
  for i in 0..<(size - 1) { power[i] = v; power[i + size - 1] = v; log[v] = i; v <<= 1; if v >= size { v ^= field } }
  func times(_ a: Int, _ b: Int) -> Int { a == 0 || b == 0 ? 0 : power[log[a] + log[b]] }
  let checks = total - words.count
  var product = [1]
  for i in 1...max(checks, 1) where checks > 0 { var next = product + [0]; for (k, p) in product.enumerated() { next[k + 1] ^= times(p, power[i % (size - 1)]) }; product = next }
  var rest = [Int](repeating: 0, count: checks)
  for word in words where checks > 0 { let factor = word ^ rest.removeFirst(); rest.append(0); for k in 0..<checks { rest[k] ^= times(product[k + 1], factor) } }
  return words + rest
}
/// `percent` is how much of the code only checks the rest.
func aztec(_ text: [UInt8], percent: Int = 23, layers wanted: Int? = nil, compact style: Bool? = nil) -> [[Bool]]? {
  let bits = aztecBits(text)
  func capacity(_ compact: Bool, _ layers: Int) -> Int { ((compact ? 88 : 112) + 16 * layers) * layers }
  func word(_ layers: Int) -> Int { layers <= 2 ? 6 : layers <= 8 ? 8 : layers <= 22 ? 10 : 12 }
  let checks = bits.count * percent / 100 + 11
  for (compact, layers) in (1...4).map({ (true, $0) }) + (1...32).map({ (false, $0) }) {
    if let wanted, layers != wanted { continue }; if let style, style != compact { continue }
    let n = word(layers), room = capacity(compact, layers), words = aztecStuffed(bits, n)
    if compact && words.count > 64 || words.count * n + checks > room - room % n { continue }
    return aztecSquare(words, compact, layers)
  }
  return nil
}
func aztecSquare(_ words: [Int], _ compact: Bool, _ layers: Int) -> [[Bool]] {
  let n = layers <= 2 ? 6 : layers <= 8 ? 8 : layers <= 22 ? 10 : 12, room = ((compact ? 88 : 112) + 16 * layers) * layers
  let all = [Bool](repeating: false, count: room % n) + aztecChecked(words, room / n, n).flatMap { v in (0..<n).map { v >> (n - 1 - $0) & 1 == 1 } }
  // How many layers and words there are, around the middle
  let about = compact ? (layers - 1) << 6 | (words.count - 1) : (layers - 1) << 11 | (words.count - 1), parts = compact ? 2 : 4
  let mode = aztecChecked((0..<parts).map { about >> (4 * (parts - 1 - $0)) & 15 }, compact ? 7 : 10, 4).flatMap { v in (0..<4).map { v >> (3 - $0) & 1 == 1 } }
  let base = (compact ? 11 : 14) + layers * 4, size = compact ? base : base + 1 + 2 * ((base / 2 - 1) / 15), middle = size / 2
  var place = Array(0..<base)
  if !compact { let half = base / 2; for i in 0..<half { let far = i + i / 15; place[half - i - 1] = middle - far - 1; place[half + i] = middle + far + 1 } }
  var dark = [[Bool]](repeating: .init(repeating: false, count: size), count: size)
  var start = 0
  for i in 0..<layers {
    let long = (layers - i) * 4 + (compact ? 9 : 12), low = i * 2, high = base - 1 - i * 2
    for j in 0..<long { for k in 0..<2 {
      let at = start + j * 2 + k
      if all[at] { dark[place[low + j]][place[low + k]] = true }
      if all[at + long * 2] { dark[place[high - k]][place[low + j]] = true }
      if all[at + long * 4] { dark[place[high - j]][place[high - k]] = true }
      if all[at + long * 6] { dark[place[low + k]][place[high - j]] = true }
    } }
    start += long * 8
  }
  let far = compact ? 5 : 7, side = compact ? 7 : 10
  for i in 0..<side {
    let at = compact ? middle - 3 + i : middle - 5 + i + i / 5
    if mode[i] { dark[middle - far][at] = true }
    if mode[i + side] { dark[at][middle + far] = true }
    if mode[side * 3 - 1 - i] { dark[middle + far][at] = true }
    if mode[side * 4 - 1 - i] { dark[at][middle - far] = true }
  }
  if !compact { for i in stride(from: 0, to: base / 2 - 1, by: 15) { let j = i / 15 * 16; for k in stride(from: middle & 1, to: size, by: 2) { dark[k][middle - j] = true; dark[k][middle + j] = true; dark[middle - j][k] = true; dark[middle + j][k] = true } } }
  let eye = far
  for i in stride(from: 0, to: eye, by: 2) { for j in (middle - i)...(middle + i) { dark[middle - i][j] = true; dark[middle + i][j] = true; dark[j][middle - i] = true; dark[j][middle + i] = true } }
  for (x, y) in [(-eye, -eye), (1 - eye, -eye), (-eye, 1 - eye), (eye, -eye), (eye, 1 - eye), (eye, eye - 1)] { dark[middle + y][middle + x] = true }
  return dark
}
