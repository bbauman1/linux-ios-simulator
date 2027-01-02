import Foundation

public enum JoinKind: Hashable, Sendable { case inner, left, right, full }

/// What a whole table and some rows of one have in common
public protocol DataFrameProtocol: CustomStringConvertible {
  associatedtype ColumnType: AnyColumnProtocol
  var shape: (rows: Int, columns: Int) { get }
  var columns: [ColumnType] { get }
  var rows: DataFrame.Rows { get }
  var base: DataFrame { get }
}
extension DataFrameProtocol {
  var picked: [Int] { rows.rows }
  public var shape: (rows: Int, columns: Int) { (rows.count, base.list.count) }
  public var isEmpty: Bool { shape.rows == 0 || shape.columns == 0 }
  /// A table of its own with these rows
  var whole: DataFrame { DataFrame(columns: base.list.map { AnyColumn($0.box.pick(picked)) }) }

  public func sorted(on name: String, order: Order = .ascending) -> DataFrame { let column = base[name]; return pick(ordered { compare(column[$0], column[$1], order) }) }
  public func sorted<T: Comparable>(on name: String, _ type: T.Type, order: Order = .ascending) -> DataFrame { sorted(on: name, type) { order.areOrdered($0, $1) } }
  public func sorted<T: Comparable>(on id: ColumnID<T>, order: Order = .ascending) -> DataFrame { sorted(on: id.name, T.self, order: order) }
  public func sorted<T>(on id: ColumnID<T>, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows -> DataFrame { try sorted(on: id.name, T.self, by: areInIncreasingOrder) }
  @discardableResult public func sorted<T>(on name: String, _ type: T.Type, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows -> DataFrame { let column = base[name, type]; return pick(try ordered { a, b in guard let x = column[a] else { return false }; guard let y = column[b] else { return true }; return try areInIncreasingOrder(x, y) }) }
  public func sorted(on ids: String..., order: Order = .ascending) -> DataFrame { let list = ids.map { base[$0] }; return pick(ordered { a, b in for column in list { if compare(column[a], column[b], order) { return true }; if compare(column[b], column[a], order) { return false } }; return false }) }
  /// Rows that are equal in the first column are in the order of the next one.
  public func sorted<T0: Comparable, T1: Comparable>(on a: ColumnID<T0>, _ b: ColumnID<T1>, order: Order = .ascending) -> DataFrame { sorted(on: a.name, b.name, order: order) }
  public func sorted<T0: Comparable, T1: Comparable, T2: Comparable>(on a: ColumnID<T0>, _ b: ColumnID<T1>, _ c: ColumnID<T2>, order: Order = .ascending) -> DataFrame { sorted(on: a.name, b.name, c.name, order: order) }
  /// Equal rows keep their order, and missing values go last
  private func ordered(_ before: (Int, Int) throws -> Bool) rethrows -> [Int] { try picked.sorted(by: before) }
  func pick(_ rows: [Int]) -> DataFrame { DataFrame(columns: base.list.map { AnyColumn($0.box.pick(rows)) }) }

  public func randomSplit(by part: Double, seed: Int? = nil) -> (DataFrame.Slice, DataFrame.Slice) { var luck = Luck(seed); let count = Int((Double(picked.count) * part).rounded()), chosen = Set(picked.shuffled(using: &luck).prefix(count)); return (DataFrame.Slice(base: base, picked.filter(chosen.contains)), DataFrame.Slice(base: base, picked.filter { !chosen.contains($0) })) }
  public func stratifiedSplit(on names: String..., by part: Double, randomSeed: Int? = nil) -> (DataFrame, DataFrame) {
    var luck = Luck(randomSeed), groups: [[AnyHashable]: [Int]] = [:], order: [[AnyHashable]] = []; for row in picked { let one = names.map { key(base[$0][row]) }; if groups[one] == nil { order.append(one) }; groups[one, default: []].append(row) }
    var chosen: Set<Int> = []; for one in order { let rows = groups[one]!; chosen.formUnion(rows.shuffled(using: &luck).prefix(Int((Double(rows.count) * part).rounded()))) }; return (pick(picked.filter(chosen.contains)), pick(picked.filter { !chosen.contains($0) }))
  }

  // MARK: Joining

  public func joined<R: DataFrameProtocol>(_ other: R, on name: String, kind: JoinKind = .inner) -> DataFrame { joined(other, on: (name, name), kind: kind) }
  public func joined<R: DataFrameProtocol, T: Hashable>(_ other: R, on id: ColumnID<T>, kind: JoinKind = .inner) -> DataFrame { joined(other, on: (id.name, id.name), kind: kind) }
  /// Columns other than the shared one get "left." and "right." in front of their names, as Apple does
  public func joined<R: DataFrameProtocol>(_ other: R, on names: (left: String, right: String), kind: JoinKind = .inner) -> DataFrame {
    let ours = base[names.left], theirs = other.base[names.right]; var places: [AnyHashable: [Int]] = [:]; for row in other.picked where !theirs.isNil(at: row) { places[key(theirs[row]), default: []].append(row) }
    var pairs: [(Int?, Int?)] = [], used: Set<Int> = []
    for row in picked { let found = ours.isNil(at: row) ? [] : places[key(ours[row])] ?? []; if found.isEmpty { if kind == .left || kind == .full { pairs.append((row, nil)) } } else { for one in found { pairs.append((row, one)); used.insert(one) } } }
    if kind == .right || kind == .full { for row in other.picked where !used.contains(row) { pairs.append((nil, row)) } }
    var shared = AnyColumn(ours.box.pick(pairs.map(\.0))); for (i, pair) in pairs.enumerated() where pair.0 == nil { if let right = pair.1 { shared[i] = theirs[right] } }
    var new = DataFrame(); new.append(column: shared)
    for column in base.list where column.name != names.left { var one = AnyColumn(column.box.pick(pairs.map(\.0))); one.name = "left." + column.name; new.append(column: one) }
    for column in other.base.list where column.name != names.right { var one = AnyColumn(column.box.pick(pairs.map(\.1))); one.name = "right." + column.name; new.append(column: one) }
    return new
  }

  // MARK: Groups

  public func grouped<T: Hashable>(by id: ColumnID<T>) -> RowGrouping<T> { grouped(by: id.name, transform: { (value: T?) in value }) }
  public func grouped(by name: String) -> RowGrouping<AnyHashable> { RowGrouping(base, picked, [name]) { row in base[name][row].map { key($0) } } }
  public func grouped<In, Key: Hashable>(by name: String, transform: (In?) throws -> Key?) rethrows -> RowGrouping<Key> { let column = base[name, In.self], keys = try picked.map { try transform(column[$0]) }, at = Dictionary(uniqueKeysWithValues: zip(picked, keys)); return RowGrouping(base, picked, [name]) { at[$0]! } }
  public func grouped<Key: Hashable>(by id: ColumnID<Date>, timeUnit: Calendar.Component) -> RowGrouping<Key> where Key == Int { grouped(by: id.name, timeUnit: timeUnit) }
  public func grouped(by name: String, timeUnit: Calendar.Component) -> RowGrouping<Int> { grouped(by: name) { (date: Date?) in date.map { Calendar.current.component(timeUnit, from: $0) } } }
  /// Several columns: the key is a text of all of them
  public func grouped(by first: String, _ second: String, _ more: String...) -> RowGrouping<String> { let names = [first, second] + more; return RowGrouping(base, picked, names, same: { row in names.map { base[$0][row].map { key($0) } } }) { row in names.map { base[$0][row].map { "\($0)" } ?? "nil" }.joined(separator: ", ") } }

  public func description(options: FormattingOptions) -> String { table(options) }
  public var description: String { table(FormattingOptions()) }
}
func compare(_ a: Any?, _ b: Any?, _ order: Order) -> Bool { guard let a else { return false }; guard let b else { return true }; func work<T: Comparable>(_ x: T) -> Bool { (b as? T).map { order.areOrdered(x, $0) } ?? false }; guard let a = a as? any Comparable else { preconditionFailure("Values of type \(type(of: a)) have no order") }; return work(a) }
struct Luck: RandomNumberGenerator { var state: UInt64; init(_ seed: Int?) { state = seed.map { UInt64(bitPattern: Int64($0)) } ?? .random(in: 0 ... .max) }; mutating func next() -> UInt64 { state &+= 0x9E3779B97F4A7C15; var z = state; z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9; z = (z ^ (z >> 27)) &* 0x94D049BB133111EB; return z ^ (z >> 31) } }

@dynamicMemberLookup public struct DataFrame: DataFrameProtocol, Hashable, ExpressibleByDictionaryLiteral, CustomDebugStringConvertible, CustomReflectable, @unchecked Sendable {
  var list: [AnyColumn] = [], aliases: [String: String] = [:]
  public init() {}
  public init<S: Sequence>(columns: S) where S.Element == AnyColumn { for column in columns { append(column: column) } }
  public init(_ slice: Slice) { self = slice.whole }
  /// Columns of the type that the first value has
  public init(dictionaryLiteral elements: (String, [Any?])...) {
    for (name, values) in elements { func make<T>(_ first: T) -> AnyColumn { var column = Column<T>(name: name, capacity: values.count); for value in values { column.add(value) }; return AnyColumn(column) }; append(column: values.lazy.compactMap { $0 }.first.map { _openExistential($0, do: make) } ?? AnyColumn(Column<Any>(name: name, contents: values))) }
  }
  public var base: DataFrame { self }
  public var columns: [AnyColumn] { list }
  public var rows: Rows { get { Rows(base: self, Array(0..<(list.first?.count ?? 0))) } set { self = newValue.base } }

  private func find(_ name: String) -> Int { guard let at = indexOfColumn(name) else { preconditionFailure("Column '\(name)' not found") }; return at }
  public func indexOfColumn(_ name: String) -> Int? { list.firstIndex { $0.name == name } ?? aliases[name].flatMap { real in list.firstIndex { $0.name == real } } }
  public func containsColumn(_ name: String) -> Bool { indexOfColumn(name) != nil }
  public func containsColumn<T>(_ name: String, _ type: T.Type) -> Bool { indexOfColumn(name).map { list[$0].wrappedElementType == T.self } ?? false }
  public func containsColumn<T>(_ id: ColumnID<T>) -> Bool { containsColumn(id.name, T.self) }
  public subscript(columnName: String) -> AnyColumn { get { list[find(columnName)] } set { if let at = indexOfColumn(columnName) { list[at] = newValue } else { var new = newValue; new.name = columnName; append(column: new) } } }
  public subscript<T>(columnName: String, type: T.Type) -> Column<T> { get { self[columnName].assumingType(type) } set { self[columnName] = AnyColumn(newValue) } }
  public subscript<T>(id: ColumnID<T>) -> Column<T> { get { self[id.name, T.self] } set { self[id.name, T.self] = newValue } }
  public subscript(column index: Int) -> AnyColumn { get { list[index] } set { list[index] = newValue } }
  public subscript<T>(column index: Int, type: T.Type) -> Column<T> { get { list[index].assumingType(type) } set { list[index] = AnyColumn(newValue) } }
  public subscript(dynamicMember columnName: String) -> AnyColumn { get { self[columnName] } set { self[columnName] = newValue } }
  public subscript(row index: Int) -> Rows.Element { get { Row(base: self, index: index) } set { for i in list.indices { list[i][index] = newValue.base.list[i][newValue.index] } } }
  public subscript(rows: Range<Int>) -> Slice { Slice(base: self, Array(rows)) }
  public subscript<R: RangeExpression>(rows: R) -> Slice where R.Bound == Int { Slice(base: self, Array(rows.relative(to: 0..<shape.rows))) }
  public subscript<S: Collection>(mask: S) -> Slice where S.Element == Bool { Slice(base: self, zip(0..<shape.rows, mask).filter(\.1).map(\.0)) }
  public subscript<S: Sequence>(columnNames: S) -> DataFrame where S.Element == String { selecting(columnNames: columnNames) }

  // MARK: Columns

  public mutating func append(column: AnyColumn) { insert(column: column, at: list.count) }
  public mutating func append<T>(column: Column<T>) { append(column: AnyColumn(column)) }
  public mutating func insert(column: AnyColumn, at index: Int) { precondition(list.isEmpty || column.count == shape.rows, "Column '\(column.name)' has \(column.count) rows, not \(shape.rows)"); precondition(!list.contains { $0.name == column.name }, "There is already a column '\(column.name)'"); list.insert(column, at: index) }
  public mutating func insert<T>(column: Column<T>, at index: Int) { insert(column: AnyColumn(column), at: index) }
  @discardableResult public mutating func removeColumn(_ name: String) -> AnyColumn { list.remove(at: find(name)) }
  @discardableResult public mutating func removeColumn<T>(_ id: ColumnID<T>) -> Column<T> { removeColumn(id.name).assumingType(T.self) }
  public mutating func replaceColumn(_ name: String, with column: AnyColumn) { list[find(name)] = column }
  public mutating func replaceColumn<T>(_ name: String, with column: Column<T>) { replaceColumn(name, with: AnyColumn(column)) }
  public mutating func replaceColumn<A, B>(_ id: ColumnID<A>, with column: Column<B>) { replaceColumn(id.name, with: AnyColumn(column)) }
  public mutating func renameColumn(_ name: String, to new: String) { list[find(name)].name = new }
  public mutating func addAlias(_ alias: String, forColumn name: String) { aliases[alias] = list[find(name)].name }
  public mutating func removeAlias(_ alias: String) { aliases[alias] = nil }
  public func columnNames(forAlias alias: String) -> [String] { aliases[alias].map { [$0] } ?? [] }
  public func selecting(columnNames: String...) -> DataFrame { selecting(columnNames: columnNames) }
  public func selecting<S: Sequence>(columnNames: S) -> DataFrame where S.Element == String { DataFrame(columns: columnNames.map { self[$0] }) }
  public mutating func transformColumn<From, To>(_ name: String, _ transform: (From?) throws -> To?) rethrows { try list[find(name)].transform(transform) }
  public mutating func transformColumn<From, To>(_ name: String, _ transform: (From) throws -> To?) rethrows { try list[find(name)].transform(transform) }
  public mutating func transformColumn<From, To>(_ id: ColumnID<From>, _ transform: (From?) throws -> To?) rethrows { try transformColumn(id.name, transform) }
  public mutating func transformColumn<From, To>(_ id: ColumnID<From>, _ transform: (From) throws -> To?) rethrows { try transformColumn(id.name, transform) }
  public mutating func combineColumns<A, B, R>(_ a: String, _ b: String, into name: String, transform: (A?, B?) throws -> R?) rethrows { let x = self[a, A.self], y = self[b, B.self], new = Column<R>(name: name, contents: try zip(x, y).map { try transform($0, $1) }), at = find(a); removeColumn(a); if a != b { removeColumn(b) }; insert(column: new, at: min(at, list.count)) }
  public mutating func combineColumns<A, B, R>(_ a: ColumnID<A>, _ b: ColumnID<B>, into name: String, transform: (A?, B?) throws -> R?) rethrows { try combineColumns(a.name, b.name, into: name, transform: transform) }
  public mutating func combineColumns<A, B, C, R>(_ a: String, _ b: String, _ c: String, into name: String, transform: (A?, B?, C?) throws -> R?) rethrows { let x = self[a, A.self], y = self[b, B.self], z = self[c, C.self], new = Column<R>(name: name, contents: try x.indices.map { try transform(x[$0], y[$0], z[$0]) }), at = find(a); for one in [a, b, c] { removeColumn(one) }; insert(column: new, at: min(at, list.count)) }
  /// A row for each element of the lists in a column
  public mutating func explodeColumn<T: Collection>(_ name: String, _ type: T.Type) { self = explodingColumn(name, type) }
  public mutating func explodeColumn<T: Collection>(_ id: ColumnID<T>) { self = explodingColumn(id.name, T.self) }
  public func explodingColumn<T: Collection>(_ id: ColumnID<T>) -> DataFrame { explodingColumn(id.name, T.self) }
  public func explodingColumn<T: Collection>(_ name: String, _ type: T.Type) -> DataFrame {
    let column = self[name, type]; var rows: [Int] = [], values: [T.Element?] = []; for (i, all) in column.enumerated() { if let all, !all.isEmpty { for one in all { rows.append(i); values.append(one) } } else { rows.append(i); values.append(nil) } }
    var new = pick(rows); new.list[find(name)] = AnyColumn(Column<T.Element>(name: name, contents: values)); return new
  }
  public mutating func decode<T: Decodable, D: TopLevelDecoding>(_ type: T.Type, inColumn name: String, using decoder: D) throws { try list[find(name)].decode(type, using: decoder) }
  public mutating func encodeColumn<T: Encodable, E: TopLevelEncoding>(_ name: String, _ type: T.Type, using encoder: E) throws { try list[find(name)].encode(type, using: encoder) }

  // MARK: Rows

  public mutating func append(row: Any?...) { precondition(row.count <= list.count, "More values than columns"); for i in list.indices { list[i].append(i < row.count ? row[i] : nil) } }
  public mutating func appendEmptyRow() { for i in list.indices { list[i].append(nil) } }
  public mutating func append(valuesByColumn: [String: Any?]) { for i in list.indices { list[i].append(valuesByColumn[list[i].name] ?? nil) } }
  public mutating func append(_ other: DataFrame) { if list.isEmpty { self = other } else { append(rowsOf: other) } }
  /// Rows by the names of the columns; a column that the other lacks stays empty there
  public mutating func append(rowsOf other: DataFrame) { for i in list.indices { if let from = other.indexOfColumn(list[i].name) { list[i].append(contentsOf: other.list[from]) } else { for _ in 0..<other.shape.rows { list[i].append(nil) } } } }
  public mutating func removeRow(at index: Int) { for i in list.indices { list[i].remove(at: index) } }
  public func filter<T>(on name: String, _ type: T.Type, _ isIncluded: (T?) throws -> Bool) rethrows -> Slice { let column = self[name, type]; return Slice(base: self, try column.indices.filter { try isIncluded(column[$0]) }) }
  public func filter<T>(on id: ColumnID<T>, _ isIncluded: (T?) throws -> Bool) rethrows -> Slice { try filter(on: id.name, T.self, isIncluded) }
  public func filter(_ isIncluded: (Row) throws -> Bool) rethrows -> Slice { Slice(base: self, try (0..<shape.rows).filter { try isIncluded(Row(base: self, index: $0)) }) }
  public func prefix(_ count: Int) -> Slice { self[0..<min(count, shape.rows)] }
  public func suffix(_ count: Int) -> Slice { self[max(0, shape.rows - count)..<shape.rows] }
  public mutating func sort(on name: String, order: Order = .ascending) { self = sorted(on: name, order: order) }
  public mutating func sort<T: Comparable>(on name: String, _ type: T.Type, order: Order = .ascending) { self = sorted(on: name, type, order: order) }
  public mutating func sort<T: Comparable>(on id: ColumnID<T>, order: Order = .ascending) { self = sorted(on: id, order: order) }
  public mutating func sort<T0: Comparable, T1: Comparable>(on a: ColumnID<T0>, _ b: ColumnID<T1>, order: Order = .ascending) { self = sorted(on: a, b, order: order) }
  public mutating func sort<T0: Comparable, T1: Comparable, T2: Comparable>(on a: ColumnID<T0>, _ b: ColumnID<T1>, _ c: ColumnID<T2>, order: Order = .ascending) { self = sorted(on: a, b, c, order: order) }
  public mutating func sort<T>(on name: String, _ type: T.Type, by areInIncreasingOrder: (T, T) throws -> Bool) rethrows { self = try sorted(on: name, type, by: areInIncreasingOrder) }

  // MARK: Summary

  public func summary() -> DataFrame { summary(of: list.map(\.name)) }
  public func summary(of names: String...) -> DataFrame { summary(of: names) }
  public func summary(ofColumns indices: Int...) -> DataFrame { summary(of: indices.map { list[$0].name }) }
  func summary(of names: [String]) -> DataFrame {
    let parts = names.map { (name: String) -> (String, AnyCategoricalSummary, NumericSummary<Double>?) in let one = self[name]; let numbers = one.map { number($0) }; return (name, one.summary(), one.contains { number($0) != nil } ? NumericSummary(numbers) : nil) }
    var new = DataFrame(); new.append(column: Column(SummaryColumnIDs.columnName, contents: parts.map(\.0))); new.append(column: Column(SummaryColumnIDs.someCount, contents: parts.map(\.1.someCount))); new.append(column: Column(SummaryColumnIDs.noneCount, contents: parts.map(\.1.noneCount))); new.append(column: Column(SummaryColumnIDs.uniqueCount, contents: parts.map(\.1.uniqueCount))); new.append(column: Column(SummaryColumnIDs.mode, contents: parts.map(\.1.mode)))
    for (id, path) in [(SummaryColumnIDs.mean, \NumericSummary<Double>.mean), (SummaryColumnIDs.standardDeviation, \.standardDeviation), (SummaryColumnIDs.minimum, \.min), (SummaryColumnIDs.maximum, \.max), (SummaryColumnIDs.median, \.median), (SummaryColumnIDs.firstQuartile, \.firstQuartile), (SummaryColumnIDs.thirdQuartile, \.thirdQuartile)] { new.append(column: Column(id, contents: parts.map { $0.2?[keyPath: path] })) }; return new
  }

  public static func == (a: Self, b: Self) -> Bool { a.list == b.list }
  public func hash(into hasher: inout Hasher) { hasher.combine(list) }
  public var debugDescription: String { description }
  public var customMirror: Mirror { Mirror(self, children: list.map { ($0.name, $0 as Any) }) }

  // MARK: Some rows

  public struct Row: RandomAccessCollection, Hashable, CustomStringConvertible, @unchecked Sendable {
    var base: DataFrame; public let index: Int
    public var startIndex: Int { 0 }
    public var endIndex: Int { base.list.count }
    public subscript(position: Int) -> Any? { get { base.list[position][index] } set { base.list[position][index] = newValue } }
    public subscript<T>(position: Int, type: T.Type) -> T? { get { base.list[position].assumingType(type)[index] } set { base.list[position][index] = newValue } }
    public subscript(columnName: String) -> Any? { get { base[columnName][index] } set { base[columnName][index] = newValue } }
    public subscript<T>(columnName: String, type: T.Type) -> T? { get { base[columnName, type][index] } set { base[columnName][index] = newValue } }
    public subscript<T>(id: ColumnID<T>) -> T? { get { self[id.name, T.self] } set { self[id.name] = newValue } }
    public static func == (a: Self, b: Self) -> Bool { a.elementsEqual(b, by: alike) }
    public func hash(into hasher: inout Hasher) { for value in self { hasher.combine(key(value)) } }
    public var description: String { base[index..<index + 1].description }
  }
  public struct Rows: BidirectionalCollection, MutableCollection, CustomStringConvertible, @unchecked Sendable {
    var base: DataFrame, rows: [Int]
    init(base: DataFrame, _ rows: [Int]) { self.base = base; self.rows = rows }
    public typealias Element = Row
    public var count: Int { rows.count }
    public var startIndex: Int { rows.first ?? 0 }
    public var endIndex: Int { rows.last.map { $0 + 1 } ?? 0 }
    public func index(after i: Int) -> Int { let at = place(rows, i) + 1; return at < rows.count ? rows[at] : endIndex }
    public func index(before i: Int) -> Int { rows[(i >= endIndex ? rows.count : place(rows, i)) - 1] }
    public subscript(position: Int) -> Row { get { Row(base: base, index: position) } set { base[row: position] = newValue } }
    public subscript(range: Range<Int>) -> Rows { get { Rows(base: base, rows.filter(range.contains)) } set { for i in newValue.rows { base[row: i] = newValue[i] } } }
    public var description: String { Slice(base: base, rows).description }
  }
  @dynamicMemberLookup public struct Slice: DataFrameProtocol, Hashable, @unchecked Sendable {
    public private(set) var base: DataFrame; var kept: [Int]
    init(base: DataFrame, _ rows: [Int]) { self.base = base; kept = rows }
    public init(_ frame: DataFrame) { self.init(base: frame, Array(0..<frame.shape.rows)) }
    public var columns: [AnyColumnSlice] { base.list.map { AnyColumnSlice(base: $0, rows: kept) } }
    public var rows: Rows { Rows(base: base, kept) }
    public subscript(columnName: String) -> AnyColumnSlice { AnyColumnSlice(base: base[columnName], rows: kept) }
    public subscript<T>(columnName: String, type: T.Type) -> DiscontiguousColumnSlice<T> { self[columnName].assumingType(type) }
    public subscript<T>(id: ColumnID<T>) -> DiscontiguousColumnSlice<T> { self[id.name, T.self] }
    public subscript(column index: Int) -> AnyColumnSlice { AnyColumnSlice(base: base.list[index], rows: kept) }
    public subscript(dynamicMember columnName: String) -> AnyColumnSlice { self[columnName] }
    public subscript(row index: Int) -> Row { Row(base: base, index: index) }
    public subscript(range: Range<Int>) -> Slice { Slice(base: base, kept.filter(range.contains)) }
    public func filter<T>(on name: String, _ type: T.Type, _ isIncluded: (T?) throws -> Bool) rethrows -> Slice { let column = base[name, type]; return Slice(base: base, try kept.filter { try isIncluded(column[$0]) }) }
    public func filter<T>(on id: ColumnID<T>, _ isIncluded: (T?) throws -> Bool) rethrows -> Slice { try filter(on: id.name, T.self, isIncluded) }
    public func filter(_ isIncluded: (Row) throws -> Bool) rethrows -> Slice { Slice(base: base, try kept.filter { try isIncluded(Row(base: base, index: $0)) }) }
    public func prefix(_ count: Int) -> Slice { Slice(base: base, Array(kept.prefix(count))) }
    public func suffix(_ count: Int) -> Slice { Slice(base: base, Array(kept.suffix(count))) }
    public func selecting(columnNames: String...) -> Slice { Slice(base: base.selecting(columnNames: columnNames), kept) }
    public func selecting<S: Sequence>(columnNames: S) -> Slice where S.Element == String { Slice(base: base.selecting(columnNames: columnNames), kept) }
    public func containsColumn(_ name: String) -> Bool { base.containsColumn(name) }
    public func summary() -> DataFrame { whole.summary() }
    public static func == (a: Self, b: Self) -> Bool { a.whole == b.whole }
    public func hash(into hasher: inout Hasher) { hasher.combine(whole) }
  }
}
func number(_ value: Any?) -> Double? { switch value { case let v as Double: v; case let v as Int: Double(v); case let v as Float: Double(v); case let v as any BinaryInteger: Double(v); case let v as any BinaryFloatingPoint: Double(v); default: nil } }

// MARK: Groups

public protocol RowGroupingProtocol: CustomStringConvertible {
  var count: Int { get }
  func counts(order: Order?) -> DataFrame
  func ungrouped() -> DataFrame
  func summary() -> any GroupSummaries
  func summary(of names: [String]) -> any GroupSummaries
  func randomSplit(by part: Double, seed: Int?) -> (Self, Self)
  func aggregated<S: Sequence, T, R>(on names: S, naming: (String) -> String, transform: (DiscontiguousColumnSlice<T>) throws -> R?) rethrows -> DataFrame where S.Element == String
  func sorted(_ frame: DataFrame, _ name: String, _ order: Order?) -> DataFrame
}
extension RowGroupingProtocol {
  public func counts() -> DataFrame { counts(order: nil) }
  public func summary(of names: String...) -> any GroupSummaries { summary(of: names) }
  public func randomSplit(by part: Double) -> (Self, Self) { randomSplit(by: part, seed: nil) }
  public func aggregated<T, R>(on names: String..., naming: (String) -> String = { $0 }, transform: (DiscontiguousColumnSlice<T>) throws -> R?) rethrows -> DataFrame { try aggregated(on: names, naming: naming, transform: transform) }
  public func sorted(_ frame: DataFrame, _ name: String, _ order: Order?) -> DataFrame { order.map { frame.sorted(on: name, order: $0) } ?? frame }
  private func one<T, R>(_ name: String, _ prefix: String, _ order: Order?, _ work: (DiscontiguousColumnSlice<T>) -> R?) -> DataFrame { sorted(aggregated(on: [name], naming: { "\(prefix)(\($0))" }, transform: work), "\(prefix)(\(name))", order) }
  public func sums<N: AdditiveArithmetic & Comparable>(_ name: String, _ type: N.Type, order: Order? = nil) -> DataFrame { one(name, "sum", order) { (all: DiscontiguousColumnSlice<N>) in all.sum() } }
  public func sums<N: AdditiveArithmetic & Comparable>(_ id: ColumnID<N>, order: Order? = nil) -> DataFrame { sums(id.name, N.self, order: order) }
  public func means<N: FloatingPoint>(_ name: String, _ type: N.Type, order: Order? = nil) -> DataFrame { one(name, "mean", order) { (all: DiscontiguousColumnSlice<N>) in all.mean() } }
  public func means<N: BinaryInteger>(_ name: String, _ type: N.Type, order: Order? = nil) -> DataFrame { one(name, "mean", order) { (all: DiscontiguousColumnSlice<N>) in all.mean() } }
  public func means<N: FloatingPoint>(_ id: ColumnID<N>, order: Order? = nil) -> DataFrame { means(id.name, N.self, order: order) }
  public func means<N: BinaryInteger>(_ id: ColumnID<N>, order: Order? = nil) -> DataFrame { means(id.name, N.self, order: order) }
  public func minimums<N: Comparable>(_ name: String, _ type: N.Type, order: Order? = nil) -> DataFrame { one(name, "min", order) { (all: DiscontiguousColumnSlice<N>) in all.min() } }
  public func minimums<N: Comparable>(_ id: ColumnID<N>, order: Order? = nil) -> DataFrame { minimums(id.name, N.self, order: order) }
  public func maximums<N: Comparable>(_ name: String, _ type: N.Type, order: Order? = nil) -> DataFrame { one(name, "max", order) { (all: DiscontiguousColumnSlice<N>) in all.max() } }
  public func maximums<N: Comparable>(_ id: ColumnID<N>, order: Order? = nil) -> DataFrame { maximums(id.name, N.self, order: order) }
  public func quantiles<N: BinaryFloatingPoint>(_ name: String, _ type: N.Type, quantile part: N, order: Order? = nil) -> DataFrame { one(name, "quantile", order) { (all: DiscontiguousColumnSlice<N>) in let some = all.compactMap { $0 }.sorted(); return some.isEmpty ? nil : quantile(some, part) } }
  public func quantiles<N: BinaryFloatingPoint>(_ id: ColumnID<N>, quantile part: N, order: Order? = nil) -> DataFrame { quantiles(id.name, N.self, quantile: part, order: order) }
}
public struct RowGrouping<GroupingKey: Hashable>: RowGroupingProtocol, RandomAccessCollection, @unchecked Sendable {
  public typealias Element = (key: GroupingKey?, group: DataFrame.Slice)
  let base: DataFrame, names: [String]; var groups: [Element]
  /// A row of each group in `base`: a group may have become another frame since.
  private var firsts: [Int]
  /// In the order in which the groups first come
  init(_ base: DataFrame, _ rows: [Int], _ names: [String], _ value: (Int) -> GroupingKey?) { self.init(base, rows, names, same: value, value) }
  /// Rows belong together when `same` is equal, and `value` is what the group is called.
  init<Same: Hashable>(_ base: DataFrame, _ rows: [Int], _ names: [String], same: (Int) -> Same, _ value: (Int) -> GroupingKey?) {
    self.base = base; self.names = names; var found: [Same: Int] = [:], lists: [[Int]] = []
    for row in rows { let one = same(row); if let at = found[one] { lists[at].append(row) } else { found[one] = lists.count; lists.append([row]) } }
    groups = lists.map { (value($0[0]), DataFrame.Slice(base: base, $0)) }; firsts = lists.map { $0[0] }
  }
  public init(frame: DataFrame, columnName: String, timeUnit: Calendar.Component) where GroupingKey == Int { self = frame.grouped(by: columnName, timeUnit: timeUnit) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { groups.count }
  public var count: Int { groups.count }
  public subscript(position: Int) -> Element { groups[position] }
  public subscript(keyed key: GroupingKey?) -> DataFrame.Slice? { groups.first { $0.key == key }?.group }
  private var keys: AnyColumn { let name = names.joined(separator: ", "); if names.count == 1, GroupingKey.self == AnyHashable.self { var column = AnyColumn(base[names[0]].box.pick(firsts)); column.name = name; return column }; return AnyColumn(Column<GroupingKey>(name: name, contents: groups.map(\.key))) }
  public func counts(order: Order? = nil) -> DataFrame { sorted(DataFrame(columns: [keys, AnyColumn(Column(name: "count", contents: groups.map(\.group.kept.count)))]), "count", order) }
  public func ungrouped() -> DataFrame { var new = base.pick([]); for (i, group) in groups.enumerated() { if i == 0 { new = group.group.whole } else { new.append(rowsOf: group.group.whole) } }; return new }
  public func aggregated<S: Sequence, T, R>(on columns: S, naming: (String) -> String, transform: (DiscontiguousColumnSlice<T>) throws -> R?) rethrows -> DataFrame where S.Element == String { var new = DataFrame(columns: [keys]); for name in columns { new.append(column: Column<R>(name: naming(name), contents: try groups.map { try transform($0.group[name, T.self]) })) }; return new }
  public func summary() -> any GroupSummaries { summary(of: base.list.map(\.name).filter { !names.contains($0) }) }
  public func summary(of columns: [String]) -> any GroupSummaries { Summaries(list: groups.map { ($0.key.map { "\($0)" } ?? "nil", $0.group.whole.summary(of: columns)) }) }
  public func randomSplit(by part: Double, seed: Int?) -> (Self, Self) { var a = self, b = self; for i in groups.indices { let (x, y) = groups[i].group.randomSplit(by: part, seed: seed.map { $0 &+ i }); a.groups[i].group = x; b.groups[i].group = y }; return (a, b) }
  public func mapGroups(_ transform: (DataFrame.Slice) throws -> DataFrame) rethrows -> RowGrouping { var new = self; new.groups = try groups.map { ($0.key, DataFrame.Slice(try transform($0.group))) }; return new }
  public func filter(_ isIncluded: (DataFrame.Slice) throws -> Bool) rethrows -> RowGrouping { var new = self; let kept = try groups.indices.filter { try isIncluded(groups[$0].group) }; new.groups = kept.map { groups[$0] }; new.firsts = kept.map { firsts[$0] }; return new }
  public var description: String { groups.map { "\($0.key.map { "\($0)" } ?? "nil")\n\($0.group)" }.joined(separator: "\n") }
}
public protocol GroupSummaries: CustomStringConvertible { subscript(key: String) -> DataFrame? { get }; func description(options: FormattingOptions) -> String }
struct Summaries: GroupSummaries { let list: [(String, DataFrame)]; subscript(key: String) -> DataFrame? { list.first { $0.0 == key }?.1 }; func description(options: FormattingOptions) -> String { list.map { "\($0.0)\n" + $0.1.description(options: options) }.joined(separator: "\n") }; var description: String { description(options: FormattingOptions()) } }

// MARK: Printing

public struct FormattingOptions: @unchecked Sendable {
  public var maximumLineWidth = 80, maximumCellWidth = 15, maximumRowCount = 20, includesColumnTypes = true, includesRowIndices = true, includesRowAndColumnCounts = true
  public var locale = Locale.current, dateFormatStyle = Date.FormatStyle(date: .numeric, time: .shortened), floatingPointFormatStyle = FloatingPointFormatStyle<Double>(), integerFormatStyle = IntegerFormatStyle<Int>()
  public init() {}
  public init(locale: Locale) { self.locale = locale }
  public init(maximumLineWidth: Int = 80, maximumCellWidth: Int = 15, maximumRowCount: Int = 20, includesColumnTypes: Bool = true) { self.maximumLineWidth = maximumLineWidth; self.maximumCellWidth = maximumCellWidth; self.maximumRowCount = maximumRowCount; self.includesColumnTypes = includesColumnTypes }
  func text(_ value: Any?) -> String { switch value { case nil: "nil"; case let v as Int: v.formatted(integerFormatStyle.locale(locale)); case let v as Double: v.formatted(floatingPointFormatStyle.locale(locale)); case let v as Float: Double(v).formatted(floatingPointFormatStyle.locale(locale)); case let v as Date: v.formatted(dateFormatStyle.locale(locale)); case let v?: "\(v)".replacingOccurrences(of: "\n", with: " ") } }
}
extension DataFrameProtocol {
  func table(_ how: FormattingOptions) -> String {
    let all = picked, shown = all.prefix(how.maximumRowCount), cut = { (text: String) in text.count > how.maximumCellWidth ? text.prefix(max(1, how.maximumCellWidth - 1)) + "…" : text }
    var cells: [(head: [String], body: [String], right: Bool)] = []; if how.includesRowIndices { cells.append((how.includesColumnTypes ? ["", ""] : [""], shown.map { String($0) }, false)) }
    var width = cells.first.map { ($0.body.map(\.count).max() ?? 0) + 3 } ?? 0, hidden = 0
    for column in base.list {
      let head = [cut(column.name)] + (how.includesColumnTypes ? [cut("<\(column.wrappedElementType)>")] : []), body = shown.map { cut(how.text(column[$0])) }, wide = (head + body).map(\.count).max()! + 3
      if hidden > 0 || width + wide > how.maximumLineWidth && cells.count > (how.includesRowIndices ? 1 : 0) { hidden += 1 } else { width += wide; cells.append((head, body, column.contains { number($0) != nil })) }
    }
    let wide = cells.map { ($0.head + $0.body).map(\.count).max() ?? 0 }, line = { (left: String, fill: String, middle: String, right: String) in left + wide.map { String(repeating: fill, count: $0 + 2) }.joined(separator: middle) + right }
    let row = { (bar: String, texts: [String], head: Bool) in bar + zip(cells.indices, texts).map { i, text in let space = String(repeating: " ", count: wide[i] - text.count); return " " + (!head && cells[i].right ? space + text : text + space) + " " }.joined(separator: bar) + bar }
    var out = [line("┏", "━", "┳", "┓")]; for i in 0..<(how.includesColumnTypes ? 2 : 1) { out.append(row("┃", cells.map { $0.head[i] }, true)) }; out.append(line("┡", "━", "╇", "┩")); for i in shown.indices { out.append(row("│", cells.map { $0.body[i] }, false)) }
    if shown.count < all.count { out.append(row("┆", cells.map { _ in "…" }, true)) }; out.append(line("└", "─", "┴", "┘")); if how.includesRowAndColumnCounts { out.append("\(all.count) row\(all.count == 1 ? "" : "s"), \(base.list.count) column\(base.list.count == 1 ? "" : "s")") }
    return out.joined(separator: "\n") + "\n"
  }
}
