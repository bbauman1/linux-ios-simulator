import CoreML
import Foundation
import TabularData

// Create ML's own tables, older than TabularData's. Values are kept in order and worked on right away.

public struct MLDataTable: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  var list: [(name: String, column: MLUntypedColumn)] = []
  public private(set) var error: (any Error)?
  public var isValid: Bool { error == nil }
  public init() {}
  private init(_ list: [(name: String, column: MLUntypedColumn)]) { self.list = list }
  static func broken(_ reason: String) -> MLDataTable { var table = MLDataTable(); table.error = MLCreateError.generic(reason: reason); return table }
  public init(namedColumns: [String: MLUntypedColumn]) throws {
    guard Set(namedColumns.values.map(\.count)).count < 2 else { throw MLCreateError.generic(reason: "The columns have different numbers of rows") }; list = namedColumns.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
  }
  /// Each value is a list: one column
  public init(dictionary: [String: any MLDataValueConvertible]) throws {
    try self.init(namedColumns: dictionary.mapValues { value in
      if case .sequence(let all) = value.dataValue { return MLUntypedColumn(values: all.values) }; return MLUntypedColumn(values: [value.dataValue])
    })
  }
  /// A file of comma-separated values or JSON
  public init(contentsOf url: URL, options: ParsingOptions = ParsingOptions()) throws {
    guard FileManager.default.fileExists(atPath: url.path) else { throw MLCreateError.io(reason: "There is no file at \(url.path)") }
    if url.pathExtension.lowercased() == "json" { self.init(try DataFrame(contentsOfJSONFile: url)) } else {
      var reading = CSVReadingOptions(); reading.hasHeaderRow = options.containsHeader; if let delimiter = options.delimiter.first { reading.delimiter = delimiter }
      if !options.missingValues.isEmpty { reading.nilEncodings = Set(options.missingValues) }
      let all = try DataFrame(contentsOfCSVFile: url, columns: options.selectColumns, options: reading); self.init(options.skipRows > 0 || options.maxRows != nil ? DataFrame(all[min(options.skipRows, all.rows.count)..<min(all.rows.count, options.maxRows.map { $0 + options.skipRows } ?? .max)]) : all)
    }
  }
  init(_ frame: DataFrame) { list = frame.columns.map { column in (column.name, MLUntypedColumn(values: column.map { $0.map(MLDataValue.init(any:)) ?? .invalid })) } }
  var frame: DataFrame { DataFrame(columns: list.map { name, column in column.erased(name) }) }

  public var size: (rows: Int, columns: Int) { (list.first?.column.count ?? 0, list.count) }
  public var columnNames: ColumnNames { ColumnNames(names: list.map(\.name)) }
  public var columnTypes: [String: MLDataValue.ValueType] { Dictionary(uniqueKeysWithValues: list.map { ($0.name, $0.column.type) }) }
  public var rows: Rows { Rows(table: self) }
  public struct ColumnNames: RandomAccessCollection, CustomStringConvertible, Sendable { var names: [String]; public var startIndex: Int { 0 }; public var endIndex: Int { names.count }; public subscript(i: Int) -> String { names[i] }; public var description: String { "\(names)" } }
  public struct Rows: RandomAccessCollection, @unchecked Sendable { let table: MLDataTable; public var startIndex: Int { 0 }; public var endIndex: Int { table.size.rows }; public subscript(i: Int) -> Row { Row(table: table, index: i) } }
  public struct Row: Collection, @unchecked Sendable {
    let table: MLDataTable, index: Int
    public struct Values: RandomAccessCollection, @unchecked Sendable { let row: Row; public var startIndex: Int { 0 }; public var endIndex: Int { row.table.list.count }; public subscript(i: Int) -> MLDataValue { row.table.list[i].column.values[row.index] } }
    public var keys: ColumnNames { table.columnNames }
    public var values: Values { Values(row: self) }
    public var startIndex: Int { 0 }
    public var endIndex: Int { table.list.count }
    public func index(after i: Int) -> Int { i + 1 }
    public subscript(i: Int) -> (key: String, value: MLDataValue) { (table.list[i].name, table.list[i].column.values[index]) }
    public subscript(name: String) -> MLDataValue? { table.at(name).map { table.list[$0].column.values[index] } }
  }
  func at(_ name: String) -> Int? { list.firstIndex { $0.name == name } }
  public subscript(columnName: String) -> MLUntypedColumn {
    get { at(columnName).map { list[$0].column } ?? .broken("The table has no column '\(columnName)'") }
    set { if let i = at(columnName) { if newValue.count == size.rows || list.count == 1 { list[i].column = newValue } else { misfit(columnName) } } else { addColumn(newValue, named: columnName) } }
  }
  public subscript<T: MLDataValueConvertible>(columnName: String) -> MLDataColumn<T> { get { self[columnName].map(to: T.self) } set { self[columnName] = MLUntypedColumn(newValue) } }
  public subscript<T: MLDataValueConvertible>(columnName: String, columnType: T.Type) -> MLDataColumn<T>? { at(columnName).flatMap { list[$0].column.column(type: T.self) } }
  public subscript<S: Sequence>(columnNames: S) -> MLDataTable where S.Element == String { MLDataTable(columnNames.compactMap { name in at(name).map { list[$0] } }) }
  public subscript(slice: Range<Int>) -> MLDataTable { pick(slice) }
  /// The rows where the column isn't zero
  public subscript(mask: MLDataColumn<Int>) -> MLDataTable { pick(mask.values.indices.filter { mask.values[$0].map { $0 != 0 } ?? false }) }
  public subscript(mask: MLUntypedColumn) -> MLDataTable { self[mask.map(to: Int.self)] }
  private mutating func misfit(_ name: String) { error = MLCreateError.generic(reason: "The column '\(name)' doesn't have \(size.rows) rows") }
  func pick<S: Sequence>(_ rows: S) -> MLDataTable where S.Element == Int { let rows = Array(rows); return MLDataTable(list.map { ($0.name, MLUntypedColumn(values: rows.map { [values = $0.column.values] in values[$0] })) }) }

  public mutating func addColumn(_ column: MLUntypedColumn, named name: String) { if list.isEmpty || column.count == size.rows { list.append((name, column)) } else { misfit(name) } }
  public mutating func addColumn<T: MLDataValueConvertible>(_ column: MLDataColumn<T>, named name: String) { addColumn(MLUntypedColumn(column), named: name) }
  public mutating func removeColumn(named name: String) { list.removeAll { $0.name == name } }
  public mutating func renameColumn(named name: String, to new: String) { if let i = at(name) { list[i].name = new } }
  public mutating func append(contentsOf other: MLDataTable) {
    guard !list.isEmpty else { list = other.list; return }; guard Set(other.list.map(\.name)) == Set(list.map(\.name)) else { error = MLCreateError.generic(reason: "The tables have different columns"); return }
    for i in list.indices { list[i].column.append(contentsOf: other[list[i].name]) }
  }
  public func prefix(_ count: Int = 10) -> MLDataTable { pick(0..<min(count, size.rows)) }
  public func suffix(_ count: Int = 10) -> MLDataTable { pick(max(0, size.rows - count)..<size.rows) }
  public func sort(columnNamed name: String, byIncreasingOrder up: Bool = true) -> MLDataTable {
    let values = self[name].values; return pick(values.indices.sorted { a, b in MLDataValue.less(values[a], values[b]) ? up : MLDataValue.less(values[b], values[a]) ? !up : a < b })
  }
  public func randomSplit(by proportion: Double, seed: Int = 1) -> (MLDataTable, MLDataTable) { var luck = Luck(seed); let mixed = (0..<size.rows).shuffled(using: &luck), count = Int((Double(size.rows) * proportion).rounded()); return (pick(mixed.prefix(count).sorted()), pick(mixed.dropFirst(count).sorted())) }
  public func randomSample(by proportion: Double, seed: Int = 1) -> MLDataTable { randomSplit(by: proportion, seed: seed).0 }
  /// All rows of one sequence stay together
  public func randomSplitBySequence(proportion: Double, by sequence: String, on target: String = "", seed: Int = 1) -> (MLDataTable, remaining: MLDataTable) {
    let values = self[sequence].values; var luck = Luck(seed); let all = NSOrderedSet(array: values.map(AnyHashable.init)).array.map { ($0 as! AnyHashable) }.shuffled(using: &luck), chosen = Set(all.prefix(Int((Double(all.count) * proportion).rounded())))
    return (pick(values.indices.filter { chosen.contains(values[$0]) }), pick(values.indices.filter { !chosen.contains(values[$0]) }))
  }
  /// Adds a column `partition` that says which part each row belongs to
  public func stratifiedSplit<RNG: RandomNumberGenerator>(proportions: [Double], on name: String, generator: inout RNG) throws -> MLDataTable {
    guard at(name) != nil else { throw MLCreateError.generic(reason: "The table has no column '\(name)'") }
    var parts = [MLDataValue](repeating: .int(0), count: size.rows); let total = proportions.reduce(0, +)
    for (_, rows) in Dictionary(grouping: self[name].values.enumerated(), by: \.element).sorted(by: { $0.value[0].offset < $1.value[0].offset }) {
      let mixed = rows.map(\.offset).shuffled(using: &generator); var from = 0, sum = 0.0
      for (part, share) in proportions.enumerated() { sum += share / total; let to = part == proportions.count - 1 ? mixed.count : Int((sum * Double(mixed.count)).rounded()); for row in mixed[from..<max(from, to)] { parts[row] = .int(part) }; from = max(from, to) }
    }
    var out = self; out["partition"] = MLUntypedColumn(values: parts); return out
  }
  public func stratifiedSplit(proportions: [Double], on name: String, seed: Int = timestampSeed()) throws -> MLDataTable { var luck = Luck(seed); return try stratifiedSplit(proportions: proportions, on: name, generator: &luck) }
  public func stratifiedSplitBySequence<RNG: RandomNumberGenerator>(proportions: [Double], by sequence: String, on name: String, generator: inout RNG) throws -> MLDataTable {
    let ids = self[sequence].values; var seen: Set<MLDataValue> = []; let first = ids.indices.filter { seen.insert(ids[$0]).inserted }, small = try pick(first).stratifiedSplit(proportions: proportions, on: name, generator: &generator)
    let parts = Dictionary(uniqueKeysWithValues: zip(first.map { ids[$0] }, small["partition"].values)); var out = self; out["partition"] = MLUntypedColumn(values: ids.map { parts[$0]! }); return out
  }
  public func stratifiedSplitBySequence(proportions: [Double], by sequence: String, on name: String, seed: Int = timestampSeed()) throws -> MLDataTable { var luck = Luck(seed); return try stratifiedSplitBySequence(proportions: proportions, by: sequence, on: name, generator: &luck) }
  public func fillMissing(columnNamed name: String, with value: MLDataValue) -> MLDataTable { var out = self; if let i = at(name) { out.list[i].column = list[i].column.fillMissing(with: value) }; return out }
  public func dropMissing() -> MLDataTable { pick((0..<size.rows).filter { row in list.allSatisfy { $0.column.values[row] != .invalid } }) }
  public func dropDuplicates() -> MLDataTable { var seen: Set<[MLDataValue]> = []; return pick((0..<size.rows).filter { row in seen.insert(list.map { $0.column.values[row] }).inserted }) }
  public func intersect<T: MLDataValueConvertible>(_ values: T..., of name: String) -> MLDataTable { let all = Set(values.map(\.dataValue)), column = self[name].values; return pick(column.indices.filter { all.contains(column[$0]) }) }
  public func exclude<T: MLDataValueConvertible>(_ values: T..., of name: String) -> MLDataTable { let all = Set(values.map(\.dataValue)), column = self[name].values; return pick(column.indices.filter { !all.contains(column[$0]) }) }

  public enum JoinType: Sendable { case inner, left, right, outer }
  public func join(with other: MLDataTable, on names: String..., type: JoinType = .inner) -> MLDataTable {
    let keys = names.isEmpty ? list.map(\.name).filter { other.at($0) != nil } : names; guard !keys.isEmpty, keys.allSatisfy({ at($0) != nil && other.at($0) != nil }) else { return .broken("Both tables need the columns to join on") }
    func key(_ table: MLDataTable, _ row: Int) -> [MLDataValue] { keys.map { table[$0].values[row] } }
    let there = Dictionary(grouping: 0..<other.size.rows) { key(other, $0) }; var pairs: [(Int?, Int?)] = [], used: Set<Int> = []
    for row in 0..<size.rows { let found = there[key(self, row)] ?? []; for one in found { pairs.append((row, one)); used.insert(one) }; if found.isEmpty, type == .left || type == .outer { pairs.append((row, nil)) } }
    if type == .right || type == .outer { for row in 0..<other.size.rows where !used.contains(row) { pairs.append((nil, row)) } }
    var out = MLDataTable(list.map { name, column in let theirs = keys.contains(name) ? other[name].values : nil; return (name, MLUntypedColumn(values: pairs.map { a, b in a.map { column.values[$0] } ?? theirs.flatMap { all in b.map { all[$0] } } ?? .invalid })) })
    for (name, column) in other.list where !keys.contains(name) { out.list.append((at(name) == nil ? name : name + ".1", MLUntypedColumn(values: pairs.map { _, b in b.map { column.values[$0] } ?? .invalid }))) }
    return out
  }
  public struct Aggregator: Sendable {
    public enum Operations: Sendable { case min, max, sum, mean, stdev, variance, count, distinctCount, randomlySelectOne, sequenceMerge, dictionaryMerge(valueColumn: String), argmin(outputColumn: String), argmax(outputColumn: String) }
    public var columnName: String, operations: [Operations]
    public init(operations: Operations..., of columnName: String) { self.operations = operations; self.columnName = columnName }
  }
  /// One row for each different set of values in the columns. The columns that are worked out are named like `Mean of price`.
  public func group<S: Sequence>(columnsNamed names: String..., aggregators: S) -> MLDataTable where S.Element == Aggregator {
    var groups: [[MLDataValue]: [Int]] = [:], order: [[MLDataValue]] = []; for row in 0..<size.rows { let key = names.map { self[$0].values[row] }; if groups[key] == nil { order.append(key) }; groups[key, default: []].append(row) }
    var out = MLDataTable(names.enumerated().map { i, name in (name, MLUntypedColumn(values: order.map { $0[i] })) })
    for one in aggregators {
      let values = self[one.columnName].values
      for operation in one.operations {
        func add(_ title: String, _ work: ([Int]) -> MLDataValue) { out[title] = MLUntypedColumn(values: order.map { work(groups[$0]!) }) }
        func numbers(_ rows: [Int]) -> [Double] { rows.compactMap { values[$0].number } }; func back(_ value: Double?) -> MLDataValue { value.map { self[one.columnName].type == .int ? .int(Int($0)) : .double($0) } ?? .invalid }
        func variance(_ all: [Double]) -> Double { let mean = all.reduce(0, +) / Double(all.count); return all.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(all.count) }
        func known(_ rows: [Int]) -> [Int] { rows.filter { values[$0] != .invalid } }; let less = { (a: Int, b: Int) in MLDataValue.less(values[a], values[b]) }, name = one.columnName
        switch operation {
        case .min: add("Min of \(name)") { back(numbers($0).min()) }
        case .max: add("Max of \(name)") { back(numbers($0).max()) }
        case .sum: add("Sum of \(name)") { back(numbers($0).reduce(0, +)) }
        case .mean: add("Mean of \(name)") { let all = numbers($0); return all.isEmpty ? .invalid : .double(all.reduce(0, +) / Double(all.count)) }
        case .stdev: add("Stdv of \(name)") { .double(variance(numbers($0)).squareRoot()) }
        case .variance: add("Var of \(name)") { .double(variance(numbers($0))) }
        case .count: add("Count") { .int($0.count) }
        case .distinctCount: add("Count Distinct of \(name)") { .int(Set($0.map { values[$0] }).count) }
        case .randomlySelectOne: add("Select One of \(name)") { $0.randomElement().map { values[$0] } ?? .invalid }
        case .sequenceMerge: add("List of \(name)") { .sequence(.init(known($0).map { values[$0] })) }
        case .dictionaryMerge(let other): let theirs = self[other].values; add("Dict of \(name)_\(other)") { rows in .dictionary(.init(Dictionary(known(rows).map { (values[$0], theirs[$0]) }) { $1 })) }
        case .argmin(let output): let theirs = self[output].values; add("argmin of \(name)") { known($0).min(by: less).map { theirs[$0] } ?? .invalid }
        case .argmax(let output): let theirs = self[output].values; add("argmax of \(name)") { known($0).max(by: less).map { theirs[$0] } ?? .invalid }
        }
      }
    }
    return out
  }
  /// One row for each group of equal values in the other columns, and a list of this column's values
  public func condense(columnNamed name: String, to new: String) -> MLDataTable {
    var out = MLDataTable(list.filter { $0.name != name }), groups: [[MLDataValue]: [Int]] = [:], order: [[MLDataValue]] = [], others = out.list; for row in 0..<size.rows { let key = others.map { $0.column.values[row] }; if groups[key] == nil { order.append(key) }; groups[key, default: []].append(row) }
    let values = self[name].values; others = others.enumerated().map { i, one in (one.name, MLUntypedColumn(values: order.map { $0[i] })) }; out = MLDataTable(others); out[new] = MLUntypedColumn(values: order.map { .sequence(.init(groups[$0]!.map { values[$0] })) }); return out
  }
  /// One row for each value in the lists of a column
  public func expand(columnNamed name: String, to new: String) -> MLDataTable {
    var rows: [Int] = [], values: [MLDataValue] = []; for (row, value) in self[name].values.enumerated() { if case .sequence(let all) = value { for one in all { rows.append(row); values.append(one) } } else { rows.append(row); values.append(value) } }
    var out = pick(rows); out.removeColumn(named: name); out[new] = MLUntypedColumn(values: values); return out
  }
  public enum PackType: Sendable { case sequence, dictionary }
  public func pack(columnsNamed names: String..., to new: String, type: PackType = .sequence, filling: MLDataValue = .invalid) -> MLDataTable {
    let columns = names.map { self[$0].values }; var out = self; for name in names { out.removeColumn(named: name) }
    let all = (0..<size.rows).map { row -> MLDataValue in let values = columns.map { $0[row] == .invalid ? filling : $0[row] }; return type == .sequence ? .sequence(.init(values)) : .dictionary(.init(Dictionary(zip(names.map(MLDataValue.string), values)) { $1 })) }
    out[new] = MLUntypedColumn(values: all); return out
  }
  public func unpack(columnNamed name: String, valueTypes: [MLDataValue.ValueType]? = nil, indexSubset: [Int]? = nil, keySubset: [String]? = nil) -> MLDataTable {
    let values = self[name].values; var out = self; out.removeColumn(named: name)
    if values.contains(where: { $0.type == .dictionary }) {
      let keys = keySubset.map { $0.map(MLDataValue.string) } ?? Set(values.flatMap { $0.dictionaryValue?.values.keys.map { $0 } ?? [] }).sorted(by: MLDataValue.less); for key in keys { out["\(name).\(key)"] = MLUntypedColumn(values: values.map { $0.dictionaryValue?[key] ?? .invalid }) }
    } else {
      let longest = values.map { $0.sequenceValue?.count ?? 0 }.max() ?? 0; for i in indexSubset ?? Array(0..<longest) { out["\(name).\(i)"] = MLUntypedColumn(values: values.map { value in value.sequenceValue.flatMap { i < $0.count ? $0[i] : nil } ?? .invalid }) }
    }
    return out
  }
  public func write(to url: URL) throws { try checked(); try frame.writeJSON(to: url) }
  public func write(toDirectory path: String) throws { try write(to: URL(fileURLWithPath: path)) }
  public func writeCSV(to url: URL) throws { try checked(); try frame.writeCSV(to: url) }
  public func writeCSV(toFile path: String) throws { try writeCSV(to: URL(fileURLWithPath: path)) }
  private func checked() throws { if let error { throw error } }
  public var description: String { error.map { "\($0)" } ?? frame.description }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }

  public struct ParsingOptions: Sendable {
    public var containsHeader: Bool, delimiter: String, comment: String, escape: String, doubleQuote: Bool, quote: String, skipInitialSpaces: Bool, missingValues: [String], lineTerminator: String, selectColumns: [String]?, maxRows: Int?, skipRows: Int
    public init(containsHeader: Bool = true, delimiter: String = ",", comment: String = "", escape: String = "\\", doubleQuote: Bool = true, quote: String = "\"", skipInitialSpaces: Bool = true, missingValues: [String] = ["NA"], lineTerminator: String = "\n", selectColumns: [String]? = nil, maxRows: Int? = nil, skipRows: Int = 0) {
      self.containsHeader = containsHeader; self.delimiter = delimiter; self.comment = comment; self.escape = escape; self.doubleQuote = doubleQuote; self.quote = quote; self.skipInitialSpaces = skipInitialSpaces; self.missingValues = missingValues; self.lineTerminator = lineTerminator; self.selectColumns = selectColumns; self.maxRows = maxRows; self.skipRows = skipRows
    }
  }
}

extension MLDataValue {
  init(any value: Any) {
    switch value {
    case let v as MLDataValue: self = v
    case let v as any MLDataValueConvertible: self = v.dataValue
    case let v as Bool: self = .int(v ? 1 : 0)
    case let v as MLMultiArray: self = .multiArray(.init(v))
    case let v as [Any]: self = .sequence(.init(v.map(MLDataValue.init(any:))))
    case let v as [String: Any]: self = .dictionary(.init(Dictionary(uniqueKeysWithValues: v.map { (.string($0.key), MLDataValue(any: $0.value)) })))
    default: if let whole = value as? any BinaryInteger { self = .int(Int(whole)) } else if let number = Features.number(value) { self = .double(number) } else { self = .string("\(value)") }
    }
  }
  var number: Double? { switch self { case .int(let v): Double(v); case .double(let v): v; default: nil } }
  static func less(_ a: MLDataValue, _ b: MLDataValue) -> Bool { if let x = a.number, let y = b.number { return x < y }; if a == .invalid || b == .invalid { return a == .invalid && b != .invalid }; return a.description < b.description }
}

/// A column whose kind of values is found out when it is made
public struct MLUntypedColumn: Equatable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable, @unchecked Sendable {
  var values: [MLDataValue]
  public private(set) var error: (any Error)?
  public var isValid: Bool { error == nil }
  public static func == (a: Self, b: Self) -> Bool { a.values == b.values }
  static func broken(_ reason: String) -> MLUntypedColumn { var column = MLUntypedColumn(); column.error = MLCreateError.generic(reason: reason); return column }
  init(values: [MLDataValue]) { let mixed = values.contains { $0.type == .double } && values.contains { $0.type == .int }; self.values = mixed ? values.map { if case .int(let v) = $0 { .double(Double(v)) } else { $0 } } : values }
  public init() { values = [] }
  public init<S: Sequence>(_ source: S) where S.Element: MLDataValueConvertible { self.init(values: source.map(\.dataValue)) }
  public init<S: Sequence>(_ source: S) where S.Element == MLDataValue { self.init(values: Array(source)) }
  public init<T: MLDataValueConvertible>(_ column: MLDataColumn<T>) { self.init(values: column.values.map { $0?.dataValue ?? .invalid }) }
  public init<T: MLDataValueConvertible>(repeating value: T, count: Int) { values = Array(repeating: value.dataValue, count: count) }
  public init(repeating value: MLDataValue, count: Int) { values = Array(repeating: value, count: count) }
  public var count: Int { values.count }
  public var isEmpty: Bool { values.isEmpty }
  public var type: MLDataValue.ValueType { values.first { $0 != .invalid }?.type ?? .invalid }
  public func map<T: MLDataValueConvertible>(to type: T.Type) -> MLDataColumn<T> { MLDataColumn(values.map { value in T(from: value) ?? Self.convert(value, to: T.self) }) }
  private static func convert<T: MLDataValueConvertible>(_ value: MLDataValue, to type: T.Type) -> T? {
    guard value != .invalid else { return nil }
    switch T.dataValueType {
    case .string: return T(from: .string(value.description))
    case .int: return (value.number.flatMap { Int(exactly: $0.rounded(.towardZero)) } ?? value.stringValue.flatMap { Int($0) }).flatMap { T(from: .int($0)) }
    case .double: return (value.number ?? value.stringValue.flatMap { Double($0) }).flatMap { T(from: .double($0)) }
    default: return nil
    }
  }
  public func column<T: MLDataValueConvertible>(type: T.Type) -> MLDataColumn<T>? { self.type == T.dataValueType ? map(to: type) : nil }
  public var ints: MLDataColumn<Int>? { column(type: Int.self) }
  public var doubles: MLDataColumn<Double>? { column(type: Double.self) }
  public var strings: MLDataColumn<String>? { column(type: String.self) }
  public var sequences: MLDataColumn<MLDataValue.SequenceType>? { column(type: MLDataValue.SequenceType.self) }
  public var dictionaries: MLDataColumn<MLDataValue.DictionaryType>? { column(type: MLDataValue.DictionaryType.self) }
  public var multiArrays: MLDataColumn<MLDataValue.MultiArrayType>? { column(type: MLDataValue.MultiArrayType.self) }
  public subscript(index: Int) -> MLDataValue { values[index] }
  public subscript(range: Range<Int>) -> MLUntypedColumn { MLUntypedColumn(values: Array(values[range])) }
  public subscript(mask: MLUntypedColumn) -> MLUntypedColumn { MLUntypedColumn(values: zip(values, mask.values).filter { $0.1.number.map { $0 != 0 } ?? false }.map(\.0)) }
  public mutating func append(contentsOf other: MLUntypedColumn) { self = MLUntypedColumn(values: values + other.values) }
  public func copy() -> MLUntypedColumn { self }
  public func materialize() throws -> MLUntypedColumn { if let error { throw error }; return self }
  public func sort(byIncreasingOrder up: Bool = true) -> MLUntypedColumn { MLUntypedColumn(values: values.sorted { up ? MLDataValue.less($0, $1) : MLDataValue.less($1, $0) }) }
  @discardableResult public func map<T: MLDataValueConvertible>(_ transform: @escaping (MLDataValue) -> T) -> MLDataColumn<T> { MLDataColumn(values.map { $0 == .invalid ? nil : transform($0) }) }
  @_disfavoredOverload @discardableResult public func map<T: MLDataValueConvertible>(_ transform: @escaping (MLDataValue) -> T?) -> MLDataColumn<T> { MLDataColumn(values.map { $0 == .invalid ? nil : transform($0) }) }
  @discardableResult public func mapMissing<T: MLDataValueConvertible>(_ transform: @escaping (MLDataValue) -> T?) -> MLDataColumn<T> { MLDataColumn(values.map(transform)) }
  public func dropMissing() -> MLUntypedColumn { MLUntypedColumn(values: values.filter { $0 != .invalid }) }
  public func dropDuplicates() -> MLUntypedColumn { var seen: Set<MLDataValue> = []; return MLUntypedColumn(values: values.filter { seen.insert($0).inserted }) }
  public func prefix(_ count: Int = 10) -> MLUntypedColumn { MLUntypedColumn(values: Array(values.prefix(count))) }
  public func suffix(_ count: Int = 10) -> MLUntypedColumn { MLUntypedColumn(values: Array(values.suffix(count))) }
  public func fillMissing(with value: MLDataValue) -> MLUntypedColumn { MLUntypedColumn(values: values.map { $0 == .invalid ? value : $0 }) }
  public var description: String { error.map { "\($0)" } ?? "\(values.prefix(10).map(\.description))" + (count > 10 ? " … \(count) values" : "") }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
  public var customMirror: Mirror { Mirror(self, unlabeledChildren: values) }
  /// As a column of TabularData
  func erased(_ name: String) -> AnyColumn {
    switch type {
    case .int: Column(name: name, contents: values.map(\.intValue)).eraseToAnyColumn()
    case .double: Column(name: name, contents: values.map(\.number)).eraseToAnyColumn()
    case .string, .invalid: Column(name: name, contents: values.map(\.stringValue)).eraseToAnyColumn()
    case .multiArray: Column(name: name, contents: values.map { $0.multiArrayValue?.mlMultiArray }).eraseToAnyColumn()
    case .sequence where values.allSatisfy({ $0.sequenceValue?.allSatisfy { $0.number != nil } ?? true }): Column(name: name, contents: values.map { $0.sequenceValue?.compactMap(\.number) }).eraseToAnyColumn()
    case .sequence: Column(name: name, contents: values.map { $0.sequenceValue?.map(\.description) }).eraseToAnyColumn()
    case .dictionary: Column(name: name, contents: values.map { value in value.dictionaryValue.map { Dictionary(uniqueKeysWithValues: $0.values.map { ($0.key.description, $0.value.number ?? 0) }) } }).eraseToAnyColumn()
    }
  }
}

/// A column of one kind of values; nil where one is missing
public struct MLDataColumn<Element: MLDataValueConvertible>: CustomStringConvertible, CustomDebugStringConvertible, @unchecked Sendable {
  var values: [Element?]
  public var error: (any Error)? { nil }
  public var isValid: Bool { true }
  init(_ values: [Element?]) { self.values = values }
  public init() { values = [] }
  public init<S: Sequence>(_ source: S) where S.Element == Element { values = source.map { $0 } }
  public init(repeating value: Element, count: Int) { values = Array(repeating: value, count: count) }
  public init<T: MLDataValueConvertible>(column: MLDataColumn<T>) { self = column.map(to: Element.self) }
  public var count: Int { values.count }
  public var isEmpty: Bool { values.isEmpty }
  public func element(at index: Int) -> Element? { values[index] }
  public subscript(index: Int) -> Element { guard let it = values[index] else { fatalError("The column has no value at \(index)") }; return it }
  public subscript(range: Range<Int>) -> MLDataColumn { MLDataColumn(Array(values[range])) }
  public subscript(mask: MLDataColumn<Int>) -> MLDataColumn { MLDataColumn(zip(values, mask.values).filter { $0.1.map { $0 != 0 } ?? false }.map(\.0)) }
  public func map<T: MLDataValueConvertible>(to type: T.Type) -> MLDataColumn<T> { MLUntypedColumn(self).map(to: type) }
  public func map<T: MLDataValueConvertible>(_ transform: @escaping (Element) -> T) -> MLDataColumn<T> { MLDataColumn<T>(values.map { $0.map(transform) }) }
  @_disfavoredOverload public func map<T: MLDataValueConvertible>(_ transform: @escaping (Element) -> T?) -> MLDataColumn<T> { MLDataColumn<T>(values.map { $0.flatMap(transform) }) }
  @discardableResult public func mapMissing<T: MLDataValueConvertible>(_ transform: @escaping (Element?) -> T?) -> MLDataColumn<T> { MLDataColumn<T>(values.map(transform)) }
  public mutating func append(contentsOf other: MLDataColumn) { values += other.values }
  public func copy() -> MLDataColumn { self }
  public func materialize() throws -> MLDataColumn { self }
  public func sort(byIncreasingOrder up: Bool = true) -> MLDataColumn { MLUntypedColumn(self).sort(byIncreasingOrder: up).map(to: Element.self) }
  public func dropMissing() -> MLDataColumn { MLDataColumn(values.filter { $0 != nil }) }
  public func dropDuplicates() -> MLDataColumn { var seen: Set<MLDataValue> = []; return MLDataColumn(values.filter { seen.insert($0?.dataValue ?? .invalid).inserted }) }
  public func prefix(_ count: Int = 10) -> MLDataColumn { MLDataColumn(Array(values.prefix(count))) }
  public func suffix(_ count: Int = 10) -> MLDataColumn { MLDataColumn(Array(values.suffix(count))) }
  public func fillMissing(with value: Element) -> MLDataColumn { MLDataColumn(values.map { $0 ?? value }) }
  public var description: String { MLUntypedColumn(self).description }
  public var debugDescription: String { description }
  public var playgroundDescription: Any { description }
  var numbers: [Double] { values.compactMap { $0?.dataValue.number } }
}
extension MLDataColumn: Equatable { public static func == (a: Self, b: Self) -> Bool { a.values.map { $0?.dataValue } == b.values.map { $0?.dataValue } } }
extension MLDataColumn where Element == Int {
  public func min() -> Int? { values.compactMap { $0 }.min() }
  public func max() -> Int? { values.compactMap { $0 }.max() }
  public func sum() -> Int? { isEmpty ? nil : values.reduce(0) { $0 + ($1 ?? 0) } }
  public func mean() -> Double? { numbers.isEmpty ? nil : numbers.reduce(0, +) / Double(numbers.count) }
  public func std() -> Double? { stdev() }
  public func stdev() -> Double? { spread(numbers) }
}
extension MLDataColumn where Element == Double {
  public func min() -> Double? { numbers.min() }
  public func max() -> Double? { numbers.max() }
  public func sum() -> Double? { isEmpty ? nil : numbers.reduce(0, +) }
  public func mean() -> Double? { numbers.isEmpty ? nil : numbers.reduce(0, +) / Double(numbers.count) }
  public func std() -> Double? { stdev() }
  public func stdev() -> Double? { spread(numbers) }
}
private func spread(_ all: [Double]) -> Double? { guard !all.isEmpty else { return nil }; let mean = all.reduce(0, +) / Double(all.count); return (all.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / Double(all.count)).squareRoot() }

// Comparing gives a column of ones and zeros, which picks rows of a table
private func compare<E: MLDataValueConvertible>(_ a: MLDataColumn<E>, _ test: (E) -> Bool) -> MLDataColumn<Int> { MLDataColumn<Int>(a.values.map { $0.map { test($0) ? 1 : 0 } }) }
private func compare(_ a: MLUntypedColumn, _ test: (MLDataValue) -> Bool) -> MLUntypedColumn { MLUntypedColumn(values: a.values.map { $0 == .invalid ? .invalid : .int(test($0) ? 1 : 0) }) }
extension MLDataColumn where Element: Comparable {
  public static func == (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 == b } }
  public static func != (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 != b } }
  public static func < (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 < b } }
  public static func <= (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 <= b } }
  public static func > (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 > b } }
  public static func >= (a: Self, b: Element) -> MLDataColumn<Int> { compare(a) { $0 >= b } }
}
extension MLUntypedColumn {
  public static func == (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { $0 == b || $0.number != nil && $0.number == b.number } }
  public static func != (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { $0.number != nil && b.number != nil ? $0.number != b.number : $0 != b } }
  public static func < (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { MLDataValue.less($0, b) } }
  public static func <= (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { !MLDataValue.less(b, $0) } }
  public static func > (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { MLDataValue.less(b, $0) } }
  public static func >= (a: Self, b: any MLDataValueConvertible) -> MLUntypedColumn { let b = b.dataValue; return compare(a) { !MLDataValue.less($0, b) } }
}
