import CoreML
import Foundation
import TabularData

/// What the eight models that learn from tables have in common
struct Trained {
  var model: MLModel, data: Data, target: String, features: [String]
  /// From a checkpoint or a file
  init(_ data: Data) throws {
    self.data = data; model = try MLModel(_specification: data); let about = model.modelDescription; target = about.predictedFeatureName ?? ""; features = about.inputDescriptionsByName.keys.sorted()
  }
  init(_ point: MLCheckpoint) throws { guard let data = try? Data(contentsOf: point.url) else { throw MLCreateError.io(reason: "There is no checkpoint at \(point.url.path)") }; try self.init(data) }

  func said(_ table: DataFrame) throws -> [MLFeatureValue] {
    let inputs = model.modelDescription.inputDescriptionsByName.keys.map { $0 }; for name in inputs where !table.containsColumn(name) { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
    let columns = inputs.map { table[$0] }, out = model.modelDescription.predictedFeatureName ?? model.modelDescription.outputDescriptionsByName.keys.first ?? ""
    return try table.rows.indices.map { row in
      var given: [String: Any] = [:]
      for (name, column) in zip(inputs, columns) {
        guard let value = column[row] else { throw MLCreateError.generic(reason: "The column '\(name)' has no value in row \(row)") }
        if let text = value as? String { given[name] = text } else if let list = value as? MLMultiArray { given[name] = list } else if let list = Features.list(value) { given[name] = try MLMultiArray(list) } else if let number = Features.number(value) { given[name] = Features.isWhole(value) ? MLFeatureValue(int64: Int64(number)) : MLFeatureValue(double: number) }
      }
      return try model.prediction(from: MLDictionaryFeatureProvider(dictionary: given)).featureValue(for: out)!
    }
  }
  func column(_ table: DataFrame) throws -> AnyColumn {
    let all = try said(table)
    return switch all.first?.type {
    case .string: Column(name: target, contents: all.map(\.stringValue)).eraseToAnyColumn()
    case .int64: Column(name: target, contents: all.map { Int($0.int64Value) }).eraseToAnyColumn()
    default: Column(name: target, contents: all.map(\.doubleValue)).eraseToAnyColumn()
    }
  }
  static func text(_ value: Any) -> String { (value as? Bool).map { $0 ? "1" : "0" } ?? "\(value)" }
  func classes(_ table: DataFrame) -> MLClassifierMetrics {
    do { guard table.containsColumn(target) else { throw MLCreateError.generic(reason: "The table has no column '\(target)'") }; return MLClassifierMetrics(table[target].map { $0.map(Self.text) ?? "" }, try said(table).map { $0.type == .string ? $0.stringValue : "\($0.int64Value)" }) } catch { return MLClassifierMetrics(error: error) }
  }
  func numbers(_ table: DataFrame) -> MLRegressorMetrics {
    do { guard table.containsColumn(target) else { throw MLCreateError.generic(reason: "The table has no column '\(target)'") }; return MLRegressorMetrics(table[target].map { $0.flatMap(Features.number) ?? .nan }, try said(table).map(\.doubleValue)) } catch { return MLRegressorMetrics(error: error) }
  }
  func write(_ url: URL, _ metadata: MLModelMetadata?) throws {
    var all = data; if let metadata { all = Trained.described(all, metadata, keeping: model.modelDescription.metadata[.creatorDefinedKey] as? [String: String] ?? [:]) }
    do { try all.write(to: url.pathExtension.isEmpty ? url.appendingPathComponent(target.isEmpty ? "Model" : target).appendingPathExtension("mlmodel") : url) } catch { throw MLCreateError.io(reason: "Can't write \(url.path): \(error.localizedDescription)") }
  }
  /// The file with other words about it: they go to the end of its description, where they count instead of the earlier ones.
  static func described(_ data: Data, _ metadata: MLModelMetadata, keeping old: [String: String] = [:]) -> Data {
    var more = Writer(); more.message(100) { m in
      m.text(1, metadata.shortDescription); m.text(2, metadata.version); m.text(3, metadata.author); if let license = metadata.license { m.text(4, license) }; for (key, value) in old.merging(metadata.additional ?? [:], uniquingKeysWith: { $1 }).sorted(by: { $0.key < $1.key }) { m.message(100) { $0.text(1, key); $0.text(2, value) } }
    }
    let all = [UInt8](data); var at = 0, out = Writer()
    func varint() -> Int { var value = 0, shift = 0; while at < all.count { let byte = all[at]; at += 1; value |= Int(byte & 127) << shift; shift += 7; if byte < 128 { break } }; return value }
    while at < all.count { let start = at, tag = varint(); if tag & 7 == 2 { let count = varint(), body = Array(all[at..<at + count]); at += count; out.data(tag >> 3, tag >> 3 == 2 ? body + more.bytes : body) } else { _ = varint(); out.raw(all[start..<at]) } }
    return Data(out.bytes)
  }
}

enum Recipe { case line(l1: Double, l2: Double, rescaling: Bool), logistic(l1: Double, l2: Double, rounds: Int, rescaling: Bool), trees(TreeRules) }
enum Checking {
  case split(MLSplitStrategy), frame(DataFrame), none
  /// What to learn from, and what to check with
  func parts(_ table: DataFrame) -> (DataFrame, DataFrame?) {
    switch self {
    case .none: return (table, nil)
    case .frame(let other): return (table, other.isEmpty ? nil : other)
    case .split(let how):
      let (ratio, seed) = how.resolve(count: table.rows.count), count = Int((Double(table.rows.count) * ratio).rounded()); guard count > 0, count < table.rows.count else { return (table, nil) }
      let (check, rest) = table.randomSplit(by: Double(count) / Double(table.rows.count), seed: seed); return (DataFrame(rest), DataFrame(check))
    }
  }
}

func learn(_ table: DataFrame, _ target: String, _ names: [String]?, _ checking: Checking, _ recipe: Recipe, isClassifier: Bool, _ coach: Coach) throws -> (Trained, DataFrame, DataFrame?) {
  coach.enter(.extractingFeatures)
  guard table.containsColumn(target) else { throw MLCreateError.generic(reason: "The table has no column '\(target)'") }; guard !table.isEmpty else { throw MLCreateError.generic(reason: "The table has no rows") }
  let names = names ?? table.columns.map(\.name).filter { $0 != target }, (learning, check) = checking.parts(table)
  let features = try Features(table, names), x = try features.numbers(learning), known = try check.map { try features.numbers($0) }
  func targets(_ table: DataFrame) throws -> [Any] { try table[target].enumerated().map { row, value in guard let value else { throw MLCreateError.generic(reason: "The column '\(target)' has no value in row \(row)") }; return value } }
  let learned: Learned
  if isClassifier {
    let real = try targets(learning), all = try targets(table), labels: Labels
    if all.first is String { labels = .texts(Set(all.compactMap { $0 as? String }).sorted()) } else if Features.isWhole(all[0]) { labels = .wholes(Set(all.compactMap { Features.number($0).map { Int($0) } }).sorted()) } else { throw MLCreateError.type(reason: "The labels in '\(target)' have to be texts or whole numbers") }
    guard labels.count > 1 else { throw MLCreateError.generic(reason: "All rows have the same label in '\(target)'") }
    let places = Dictionary(uniqueKeysWithValues: (0..<labels.count).map { (labels[$0], $0) }); func place(_ value: Any) -> Int { places[(value as? String).map { AnyHashable($0) } ?? AnyHashable(Int(Features.number(value) ?? 0))] ?? 0 }
    coach.file = { Array(features.file($0, target: target, metadata: nil)) }
    switch recipe {
    case .logistic(let l1, let l2, let rounds, let rescaling): coach.enter(.training, of: rounds); learned = try learnLogistic(x, real.map(place), labels, l1: l1, l2: l2, rounds: rounds, rescaling: rescaling, coach)
    case .trees(let rules): coach.enter(.training, of: rules.rounds); learned = try learnTrees(x, real.map { Double(place($0)) }, labels, rules, check: try check.map { (known!, try targets($0).map { Double(place($0)) }) }, coach)
    case .line: fatalError("A line doesn't tell labels apart")
    }
  } else {
    func numbers(_ table: DataFrame) throws -> [Double] { try targets(table).map { guard let it = Features.number($0) else { throw MLCreateError.type(reason: "The column '\(target)' has to hold numbers") }; return it } }
    let y = try numbers(learning); coach.file = { Array(features.file($0, target: target, metadata: nil)) }
    switch recipe {
    case .line(let l1, let l2, let rescaling): coach.enter(.training, of: 1); learned = try learnLine(x, y, l1: l1, l2: l2, rescaling: rescaling, coach); coach.report(1, 1, [:])
    case .trees(let rules): coach.enter(.training, of: rules.rounds); learned = try learnTrees(x, y, nil, rules, check: try check.map { (known!, try numbers($0)) }, coach)
    case .logistic: fatalError("Logistic regression finds labels")
    }
  }
  coach.enter(.evaluating); let file = features.file(learned, target: target, metadata: nil)
  if let folder = coach.parameters?.sessionDirectory { coach.save(max(1, { if case .trees(let rules) = recipe { rules.rounds } else { 1 } }()), file, [:], folder) }
  var trained = try Trained(Data(file)); trained.target = target; trained.features = names; return (trained, learning, check)
}
