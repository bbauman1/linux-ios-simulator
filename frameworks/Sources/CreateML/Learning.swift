import CoreML
import Foundation
import TabularData

// How models learn from tables. All of it is ordinary mathematics that textbooks describe: least squares, logistic regression,
// and trees that each improve on the sum of those before them. Results differ from Apple's in the details.

/// Numbers that look random, the same ones for the same seed
struct Luck: RandomNumberGenerator {
  var state: UInt64
  init(_ seed: Int) { state = UInt64(bitPattern: Int64(seed)) &+ 0x9E37_79B9_7F4A_7C15 }
  mutating func next() -> UInt64 { state &+= 0x9E37_79B9_7F4A_7C15; var z = state; z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9; z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB; return z ^ (z >> 31) }
}

// MARK: From a table to numbers
struct Features {
  enum Kind { case whole, number, text([String]), numbers(Int) }
  var columns: [(name: String, kind: Kind)]
  var width: Int { columns.reduce(0) { $0 + Self.width($1.kind) } }
  static func width(_ kind: Kind) -> Int { switch kind { case .whole, .number: 1; case .text(let all): all.count; case .numbers(let count): count } }

  init(_ table: DataFrame, _ names: [String]) throws {
    guard !names.isEmpty else { throw MLCreateError.generic(reason: "There are no columns to learn from") }
    columns = try names.map { name in
      guard table.containsColumn(name) else { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
      let column = table[name]; guard let first = column.lazy.compactMap({ $0 }).first else { throw MLCreateError.type(reason: "The column '\(name)' is empty") }
      if first is String { return (name, .text(Set(column.compactMap { $0 as? String }).sorted())) }
      if let list = Self.list(first) { return (name, .numbers(list.count)) }
      guard Self.number(first) != nil else { throw MLCreateError.type(reason: "The column '\(name)' holds \(column.wrappedElementType), which a model can't learn from") }
      return (name, Self.isWhole(first) ? .whole : .number)
    }
  }
  static func isWhole(_ value: Any) -> Bool { value is any BinaryInteger || value is Bool }
  static func number(_ value: Any) -> Double? {
    switch value {
    case let v as Double: v
    case let v as Int: Double(v)
    case let v as Bool: v ? 1 : 0
    case let v as Float: Double(v)
    case let v as any BinaryInteger: Double(v)
    case let v as any BinaryFloatingPoint: Double(v)
    case let v as NSNumber: v.doubleValue
    default: nil
    }
  }
  static func list(_ value: Any) -> [Double]? {
    switch value {
    case let v as [Double]: v
    case let v as [Float]: v.map(Double.init)
    case let v as [Int]: v.map(Double.init)
    case let v as MLMultiArray: (0..<v.count).map { v[$0].doubleValue }
    case let v as MLShapedArray<Double>: v.scalars
    case let v as MLShapedArray<Float>: v.scalars.map(Double.init)
    default: nil
    }
  }
  /// A list for each feature, with a number for each row
  func numbers(_ table: DataFrame) throws -> [[Double]] {
    try columns.flatMap { name, kind -> [[Double]] in
      guard table.containsColumn(name) else { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
      let column = table[name]; func missing(_ row: Int) -> MLCreateError { .generic(reason: "The column '\(name)' has no value in row \(row)") }
      switch kind {
      case .whole, .number: return [try column.enumerated().map { row, value in guard let it = value.flatMap(Self.number) else { throw missing(row) }; return it }]
      case .text(let words):
        let places = Dictionary(uniqueKeysWithValues: zip(words, 0...)); var all = [[Double]](repeating: [Double](repeating: 0, count: column.count), count: words.count)
        for (row, value) in column.enumerated() { guard let word = value as? String else { throw missing(row) }; if let at = places[word] { all[at][row] = 1 } }
        return all
      case .numbers(let count):
        var all = [[Double]](repeating: [], count: count)
        for (row, value) in column.enumerated() {
          guard let list = value.flatMap(Self.list) else { throw missing(row) }; guard list.count == count else { throw MLCreateError.type(reason: "The column '\(name)' has \(list.count) numbers in row \(row), not \(count)") }
          for i in 0..<count { all[i].append(list[i]) }
        }
        return all
      }
    }
  }
  var inputs: [Port] { columns.map { name, kind in Port(name: name, kind: { switch kind { case .whole: .whole; case .number: .number; case .text: .text; case .numbers(let count): .numbers(count) } }()) } }
  /// The steps before the model itself: words become places in a row, and everything is put into one row
  func steps() -> [[UInt8]] {
    var all: [[UInt8]] = [], parts: [Port] = []
    for (port, column) in zip(inputs, columns) {
      guard case .text(let words) = column.kind else { parts.append(port); continue }
      let to = Port(name: "__\(column.name)__places", kind: .numbers(words.count)); parts.append(to)
      all.append(modelFile(inputs: [port], outputs: [to], field: 600) { m in m.message(1) { list in for word in words { list.text(1, word) } }; m.int(11, 1) })
    }
    all.append(modelFile(inputs: parts, outputs: [Port(name: Self.row, kind: .numbers(width))], field: 602) { m in
      for (part, column) in zip(parts, columns) { m.message(1) { $0.text(1, part.name); $0.int(2, Self.width(column.kind)) } }
    })
    return all
  }
  static let row = "__row__"
  /// The whole model: a pipeline
  func file(_ learned: Learned, target: String, metadata: MLModelMetadata?) -> [UInt8] {
    var outputs = [Port(name: target, kind: .number)], scores = ""
    if let labels = learned.labels {
      scores = target + "Probability"
      if case .texts = labels { outputs = [Port(name: target, kind: .text), Port(name: scores, kind: .textScores)] } else { outputs = [Port(name: target, kind: .whole), Port(name: scores, kind: .wholeScores)] }
    }
    let last = modelFile(inputs: [Port(name: Self.row, kind: .numbers(width))], outputs: outputs, predicted: target, scores: scores, field: learned.field, learned.write)
    return modelFile(inputs: inputs, outputs: outputs, predicted: target, scores: scores, metadata: metadata, field: learned.labels == nil ? 201 : 200) { m in m.message(1) { pipeline in for step in steps() + [last] { pipeline.data(1, step) } } }
  }
}

/// What came out of training
enum Learned {
  case line(weights: [Double], offset: Double)
  /// Weights for each label after the first, which counts as zero
  case logistic(weights: [[Double]], offsets: [Double], Labels)
  case trees([Tree], base: [Double], Labels?)
  var labels: Labels? { switch self { case .line: nil; case .logistic(_, _, let labels): labels; case .trees(_, _, let labels): labels } }
  var field: Int { switch self { case .line: 300; case .logistic: 400; case .trees(_, _, let labels): labels == nil ? 302 : 402 } }
  func write(_ m: inout Writer) {
    switch self {
    case .line(let weights, let offset): m.message(1) { $0.doubles(1, weights) }; m.doubles(2, [offset])
    case .logistic(let weights, let offsets, let labels): for row in weights { m.message(1) { $0.doubles(1, row) } }; m.doubles(2, offsets); labels.write(&m)
    case .trees(let trees, let base, let labels):
      m.message(1) { all in
        for (t, tree) in trees.enumerated() {
          for (n, node) in tree.nodes.enumerated() {
            all.message(1) { out in
              out.int(1, t); out.int(2, n); out.double(30, node.gain)
              if let split = node.split { out.int(10, split.feature); out.double(11, split.limit); out.int(12, split.low); out.int(13, split.high) } else { out.int(3, 6); out.message(20) { $0.int(1, tree.output); $0.double(2, node.value) } }
            }
          }
        }
        all.int(2, base.count); all.doubles(3, base)
      }
      if let labels { m.int(2, base.count == 1 ? 2 : 1); labels.write(&m) }
    }
  }
}

// MARK: Lines
/// Rows that are mostly zero
struct Sparse {
  var starts = [0], places: [Int32] = [], values: [Double] = [], width: Int
  var count: Int { starts.count - 1 }
  init(width: Int) { self.width = width }
  mutating func append(_ row: [(Int, Double)]) { for (place, value) in row where value != 0 { places.append(Int32(place)); values.append(value) }; starts.append(places.count) }
  func times(_ w: [Double], _ offset: Double) -> [Double] {
    (0..<count).map { row in var sum = offset; for i in starts[row]..<starts[row + 1] { sum += values[i] * w[Int(places[i])] }; return sum }
  }
  func across(_ x: [Double]) -> [Double] {
    var out = [Double](repeating: 0, count: width); for row in 0..<count where x[row] != 0 { for i in starts[row]..<starts[row + 1] { out[Int(places[i])] += values[i] * x[row] } }; return out
  }
}
/// Shifts and scales features so that all weigh alike
struct Scaling {
  var means: [Double], scales: [Double]
  init(_ x: [[Double]], on: Bool) {
    means = x.map { $0.reduce(0, +) / Double(max($0.count, 1)) }
    scales = zip(x, means).map { column, mean in let d = (column.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(max(column.count, 1))).squareRoot(); return d < 1e-12 ? 0 : on ? 1 / d : 1 }
  }
  func apply(_ x: [[Double]]) -> [[Double]] { x.indices.map { i in x[i].map { ($0 - means[i]) * scales[i] } } }
  func undo(_ w: [Double], _ offset: Double) -> ([Double], Double) { let real = zip(w, scales).map { $0 * $1 }; return (real, offset - zip(real, means).reduce(0) { $0 + $1.0 * $1.1 }) }
}

/// Least squares, one weight after the other until none changes. `l1` makes small weights zero.
func learnLine(_ x: [[Double]], _ y: [Double], l1: Double, l2: Double, rescaling: Bool, _ coach: Coach) throws -> Learned {
  let scaling = Scaling(x, on: rescaling), z = scaling.apply(x), mean = y.reduce(0, +) / Double(max(y.count, 1)), width = z.count
  func dot(_ a: [Double], _ b: [Double]) -> Double { a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in var sum = 0.0; for i in 0..<a.count { sum += a[i] * b[i] }; return sum } } }
  let rest = y.map { $0 - mean }, target = z.map { dot($0, rest) }; var gram = [[Double]](repeating: [Double](repeating: 0, count: width), count: width)
  for i in 0..<width { try coach.check(); for j in i..<width { gram[i][j] = dot(z[i], z[j]); gram[j][i] = gram[i][j] } }
  var w = [Double](repeating: 0, count: width), sums = target
  for _ in 0..<5000 {
    try coach.check(); var largest = 0.0
    for i in 0..<width where gram[i][i] > 0 {
      let pull = sums[i] + gram[i][i] * w[i], new = (pull > l1 / 2 ? pull - l1 / 2 : pull < -l1 / 2 ? pull + l1 / 2 : 0) / (gram[i][i] + l2), change = new - w[i]
      if change != 0 { w[i] = new; for j in 0..<width { sums[j] -= gram[i][j] * change }; largest = max(largest, abs(change) * gram[i][i].squareRoot()) }
    }
    if largest < 1e-9 * (1 + dot(rest, rest).squareRoot()) { break }
  }
  let (weights, offset) = scaling.undo(w, mean); return .line(weights: weights, offset: offset)
}

/// Logistic regression for two or more labels, by steps downhill that gather speed. The first label's weights stay zero if there are two;
/// else each has its own. Gives weights and offsets.
func climb(_ x: Sparse, _ y: [Int], labels: Int, l1: Double, l2: Double, rounds: Int, _ coach: Coach, _ told: (Int, Double) -> Void = { _, _ in }) throws -> (weights: [[Double]], offsets: [Double]) {
  let own = labels == 2 ? [1] : Array(0..<labels), n = Double(max(x.count, 1)); typealias State = (w: [[Double]], b: [Double])
  // How steep it can get: the largest eigenvalue, found by multiplying again and again
  var v = (0..<x.width).map { 1 + 0.1 * sin(Double($0)) }, steep = 1.0; var offset = 1.0
  for _ in 0..<12 { let to = x.times(v, offset); var back = x.across(to); var o = to.reduce(0, +); let size = (back.reduce(o * o) { $0 + $1 * $1 }).squareRoot(); steep = max(size, 1e-9); for i in back.indices { back[i] /= steep }; o /= steep; v = back; offset = o }
  let step = 1 / (1.1 * (labels == 2 ? 0.25 : 0.5) * steep + l2)
  func slope(_ s: State) -> (State, Double) {
    let scores = zip(s.w, s.b).map { x.times($0, $1) }; var errors = [[Double]](repeating: [Double](repeating: 0, count: x.count), count: own.count), loss = 0.0, row = [Double](repeating: 0, count: own.count)
    for i in 0..<x.count {
      var top = labels == 2 ? 0 : -Double.infinity; for k in own.indices { row[k] = scores[k][i]; top = max(top, row[k]) }
      var sum = labels == 2 ? exp(-top) : 0; for k in own.indices { sum += exp(row[k] - top) }
      var right = labels == 2 ? exp(-top) / sum : 0
      for k in own.indices { let p = exp(row[k] - top) / sum; if y[i] == own[k] { right = p; errors[k][i] = p - 1 } else { errors[k][i] = p } }
      loss -= log(max(right, 1e-300))
    }
    return ((w: zip(errors, s.w).map { e, w in var g = x.across(e); if l2 != 0 { for i in g.indices { g[i] += l2 * w[i] } }; return g }, b: errors.map { $0.reduce(0, +) }), loss)
  }
  var now: State = (own.map { _ in [Double](repeating: 0, count: x.width) }, own.map { _ in 0 }), ahead = now, speed = 1.0, last = Double.infinity
  for round in 0..<rounds {
    try coach.check(); let (g, loss) = slope(ahead); var new = ahead
    for k in own.indices {
      new.b[k] -= step * g.b[k]
      for i in 0..<x.width { let to = ahead.w[k][i] - step * g.w[k][i]; new.w[k][i] = l1 == 0 ? to : to > step * l1 ? to - step * l1 : to < -step * l1 ? to + step * l1 : 0 }
    }
    var faster = (1 + (1 + 4 * speed * speed).squareRoot()) / 2
    if loss > last { speed = 1; faster = 1.618 }  // too far: start slowly again
    let push = (speed - 1) / faster; ahead = new
    for k in own.indices { ahead.b[k] += push * (new.b[k] - now.b[k]); for i in 0..<x.width { ahead.w[k][i] += push * (new.w[k][i] - now.w[k][i]) } }
    speed = faster; now = new; told(round + 1, loss / n); if abs(last - loss) < 1e-9 * (1 + loss) { break }; last = loss
  }
  return (now.w, now.b)
}
func learnLogistic(_ x: [[Double]], _ y: [Int], _ labels: Labels, l1: Double, l2: Double, rounds: Int, rescaling: Bool, _ coach: Coach) throws -> Learned {
  let scaling = Scaling(x, on: rescaling), z = scaling.apply(x); var rows = Sparse(width: x.count); for row in y.indices { rows.append(z.indices.map { ($0, z[$0][row]) }) }
  let found = try climb(rows, y, labels: labels.count, l1: l1, l2: l2, rounds: max(rounds, 1) * 50, coach) { round, loss in if round % 50 == 0 { coach.report(round / 50, rounds, [.loss: loss]) } }
  var real = zip(found.weights, found.offsets).map { scaling.undo($0, $1) }
  if labels.count > 2 { let first = real.removeFirst(); real = real.map { (zip($0.0, first.0).map { $0 - $1 }, $0.1 - first.1) } }
  return .logistic(weights: real.map(\.0), offsets: real.map(\.1), labels)
}

// MARK: Trees
struct Tree {
  struct Node { var split: (feature: Int, limit: Double, low: Int, high: Int)?, value = 0.0, gain = 0.0 }
  var nodes: [Node], output = 0
  func callAsFunction(_ x: [[Double]], _ row: Int) -> Double { var at = 0; while let split = nodes[at].split { at = x[split.feature][row] <= split.limit ? split.low : split.high }; return nodes[at].value }
}
struct TreeRules { var depth = 6, rounds = 1, minGain = 0.0, minWeight = 0.1, seed = 42, step = 1.0, patience: Int?, rows = 1.0, columns = 1.0, isForest = false }

/// Every feature sorted into at most 256 drawers, so that the best place to split is found by counting
struct Drawers {
  var limits: [[Double]], places: [[UInt8]]
  init(_ x: [[Double]]) {
    limits = x.map { column in
      var all = column.sorted(); let sorted = all; all = all.enumerated().filter { $0.offset == 0 || sorted[$0.offset - 1] != $0.element }.map(\.element)
      if all.count > 256 { all = (0..<256).map { sorted[$0 * (sorted.count - 1) / 255] }; var seen: [Double] = []; for one in all where seen.last != one { seen.append(one) }; all = seen }
      return zip(all, all.dropFirst()).map { a, b in let middle = a + (b - a) / 2; return middle < b ? middle : a }
    }
    places = zip(x, limits).map { column, limits in column.map { value in var low = 0, high = limits.count; while low < high { let middle = (low + high) / 2; if value <= limits[middle] { high = middle } else { low = middle + 1 } }; return UInt8(low) } }
  }
  /// A tree that fits the slopes `g`, whose own slopes are `h`
  func grow(_ rows: [Int32], _ g: [Double], _ h: [Double], _ features: [Int], _ rules: TreeRules, shrink: Double) -> Tree {
    var tree = Tree(nodes: []); let least = rules.minWeight
    func add(_ rows: [Int32], _ depth: Int) -> Int {
      var sumG = 0.0, sumH = 0.0; for row in rows { sumG += g[Int(row)]; sumH += h[Int(row)] }
      let own = tree.nodes.count; tree.nodes.append(.init(value: sumH + shrink > 0 ? -sumG / (sumH + shrink) : 0)); guard depth < rules.depth, rows.count > 1 else { return own }
      func worth(_ g: Double, _ h: Double) -> Double { h + shrink > 0 ? g * g / (h + shrink) : 0 }
      var best = (gain: max(rules.minGain, 1e-9 * (1 + abs(worth(sumG, sumH)))), feature: -1, drawer: 0); var gs = [Double](repeating: 0, count: 256), hs = gs, counts = [Int32](repeating: 0, count: 256)
      for feature in features where !limits[feature].isEmpty {
        let drawers = limits[feature].count + 1; for i in 0..<drawers { gs[i] = 0; hs[i] = 0; counts[i] = 0 }
        places[feature].withUnsafeBufferPointer { place in g.withUnsafeBufferPointer { g in h.withUnsafeBufferPointer { h in for row in rows { let r = Int(row), at = Int(place[r]); gs[at] += g[r]; hs[at] += h[r]; counts[at] += 1 } } } }
        var lowG = 0.0, lowH = 0.0, low = 0
        for i in 0..<drawers - 1 where counts[i] > 0 {
          lowG += gs[i]; lowH += hs[i]; low += Int(counts[i]); guard low < rows.count, lowH >= least, sumH - lowH >= least else { continue }
          let gain = (worth(lowG, lowH) + worth(sumG - lowG, sumH - lowH) - worth(sumG, sumH)) / 2; if gain > best.gain { best = (gain, feature, i) }
        }
      }
      guard best.feature >= 0 else { return own }
      let place = places[best.feature], low = rows.filter { place[Int($0)] <= best.drawer }, high = rows.filter { place[Int($0)] > best.drawer }
      // Between the values that are really here
      var limit = limits[best.feature][best.drawer]; if let next = high.map({ Int(place[Int($0)]) }).min(), next - 1 > best.drawer { limit = (limits[best.feature][best.drawer] + limits[best.feature][next - 1]) / 2 }
      tree.nodes[own].gain = best.gain; let a = add(low, depth + 1), b = add(high, depth + 1); tree.nodes[own].split = (best.feature, limit, a, b); return own
    }
    _ = add(rows, 0); return tree
  }
}
func learnTrees(_ x: [[Double]], _ y: [Double], _ labels: Labels?, _ rules: TreeRules, check: (x: [[Double]], y: [Double])?, _ coach: Coach) throws -> Learned {
  let drawers = Drawers(x), count = y.count, outputs = labels.map { $0.count == 2 ? 1 : $0.count } ?? 1, shrink = labels == nil ? 0.0 : 1.0
  var base = [Double](repeating: 0, count: outputs); if labels == nil { base = [y.reduce(0, +) / Double(max(count, 1))] }
  var sums = base.map { [Double](repeating: $0, count: count) }, trees: [Tree] = [], luck = Luck(rules.seed), bestError = Double.infinity, bestRound = 0
  var checked = base.map { [Double](repeating: $0, count: check?.y.count ?? 0) }
  func odds(_ sums: [[Double]], _ row: Int) -> [Double] { if outputs == 1 { return [1 / (1 + exp(-sums[0][row]))] }; let top = sums.map { $0[row] }.max()!, all = sums.map { exp($0[row] - top) }, sum = all.reduce(0, +); return all.map { $0 / sum } }
  func quality(_ sums: [[Double]], _ y: [Double], _ isCheck: Bool) -> [MLProgress.Metric: Any] {
    guard !y.isEmpty else { return [:] }
    guard labels != nil else { var most = 0.0, all = 0.0; for i in y.indices { let d = abs(sums[0][i] - y[i]); most = max(most, d); all += d * d }; let root = (all / Double(y.count)).squareRoot(); return isCheck ? [.validationMaximumError: most, .validationRootMeanSquaredError: root] : [.maximumError: most, .rootMeanSquaredError: root] }
    var right = 0, loss = 0.0; for i in y.indices { let p = odds(sums, i), all = outputs == 1 ? [1 - p[0], p[0]] : p; if all.indices.max(by: { all[$0] < all[$1] })! == Int(y[i]) { right += 1 }; loss -= log(max(all[Int(y[i])], 1e-15)) }
    let part = Double(right) / Double(y.count); loss /= Double(y.count); return isCheck ? [.validationAccuracy: part, .validationLoss: loss] : [.accuracy: part, .loss: loss]
  }
  for round in 0..<max(rules.rounds, 1) {
    try coach.check()
    var rows = (0..<Int32(count)).map { $0 }, features = Array(x.indices)
    if rules.rows < 1 { rows = rows.filter { _ in Double.random(in: 0..<1, using: &luck) < rules.rows }; if rows.isEmpty { rows = (0..<Int32(count)).map { $0 } } }
    if rules.columns < 1 { features = Array(features.shuffled(using: &luck).prefix(max(1, Int((Double(features.count) * rules.columns).rounded())))).sorted() }
    let from = rules.isForest ? base.map { [Double](repeating: $0, count: count) } : sums
    var g = [[Double]](repeating: [Double](repeating: 0, count: count), count: outputs), h = [[Double]](repeating: [Double](repeating: 1, count: count), count: outputs)
    for row in 0..<count { if labels == nil { g[0][row] = from[0][row] - y[row] } else { let p = odds(from, row); for k in 0..<outputs { let hit = outputs == 1 ? y[row] : Int(y[row]) == k ? 1 : 0; g[k][row] = p[k] - hit; h[k][row] = max(p[k] * (1 - p[k]), 1e-9) } } }
    let share = rules.isForest ? 1 / Double(max(rules.rounds, 1)) : rules.step
    for k in 0..<outputs {
      var tree = drawers.grow(rows, g[k], h[k], features, rules, shrink: shrink); tree.output = k; for i in tree.nodes.indices { tree.nodes[i].value *= share }
      for row in 0..<count { sums[k][row] += tree(x, row) }; if let check { for row in check.y.indices { checked[k][row] += tree(check.x, row) } }
      trees.append(tree)
    }
    let found = quality(sums, y, false).merging(check.map { quality(checked, $0.y, true) } ?? [:]) { $1 }; coach.report(round + 1, rules.rounds, found)
    let learned = Learned.trees(trees, base: base, labels); coach.keep(round + 1, learned, found)
    if let patience = rules.patience, check != nil {
      let error = labels == nil ? found[.validationRootMeanSquaredError] as! Double : 1 - (found[.validationAccuracy] as! Double)
      if error < bestError { bestError = error; bestRound = round } else if round - bestRound >= patience { break }
    }
  }
  return .trees(trees, base: base, labels)
}
