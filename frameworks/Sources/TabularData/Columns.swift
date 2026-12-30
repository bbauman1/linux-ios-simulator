@_exported import Foundation

// Columns: one with a type (Column), one without (AnyColumn), and views of some of their rows (slices), whose indices stay the column's.

public enum Order: Hashable, Sendable { case ascending, descending; public func areOrdered<T: Comparable>(_ a: T, _ b: T) -> Bool { self == .ascending ? a < b : a > b } }
public struct ColumnID<T>: Hashable, CustomStringConvertible, Sendable { public var name: String; public init(_ name: String, _ type: T.Type) { self.name = name }; public var type: Any.Type { T.self }; public var description: String { "\(name) <\(T.self)>" } }

public protocol ColumnProtocol<Element>: BidirectionalCollection where Index == Int { var name: String { get set } }
public protocol OptionalColumnProtocol<WrappedElement>: ColumnProtocol where Element == WrappedElement? { associatedtype WrappedElement }
public protocol AnyColumnProtocol { var name: String { get set }; var count: Int { get }; var wrappedElementType: Any.Type { get } }
public protocol AnyColumnPrototype { var name: String { get set }; func makeColumn(capacity: Int) -> AnyColumn }
struct Prototype<T>: AnyColumnPrototype { var name: String; func makeColumn(capacity: Int) -> AnyColumn { Column<T>(name: name, capacity: capacity).eraseToAnyColumn() } }

extension OptionalColumnProtocol {
  public var missingCount: Int { reduce(0) { $0 + ($1 == nil ? 1 : 0) } }
  public func filled(with value: WrappedElement) -> FilledColumn<Self> { FilledColumn(base: self, value: value) }
  public func description(options: FormattingOptions) -> String { var frame = DataFrame(); frame.append(column: Column(name: name, contents: map { $0 as WrappedElement? })); return frame.description(options: options) }
  var present: [(Int, WrappedElement)] { indices.compactMap { i in self[i].map { (i, $0) } } }
}
extension OptionalColumnProtocol where WrappedElement: Hashable { public func summary() -> CategoricalSummary<WrappedElement> { CategoricalSummary(map { $0 }) } }
extension OptionalColumnProtocol where WrappedElement: Comparable {
  public func min() -> WrappedElement? { present.map(\.1).min() }
  public func max() -> WrappedElement? { present.map(\.1).max() }
  public func argmin() -> Int? { present.min { $0.1 < $1.1 }?.0 }
  public func argmax() -> Int? { present.max { $0.1 < $1.1 }?.0 }
}
extension OptionalColumnProtocol where WrappedElement: AdditiveArithmetic { public func sum() -> WrappedElement { reduce(.zero) { $0 + ($1 ?? .zero) } } }
extension OptionalColumnProtocol where WrappedElement: FloatingPoint {
  public func mean() -> WrappedElement? { let all = present; return all.isEmpty ? nil : sum() / WrappedElement(all.count) }
  public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> WrappedElement? { deviation(present.map(\.1), deltaDegreesOfFreedom) }

}
extension OptionalColumnProtocol where WrappedElement: BinaryFloatingPoint { public func numericSummary() -> NumericSummary<WrappedElement> { NumericSummary(map { $0 }) } }
extension OptionalColumnProtocol where WrappedElement: BinaryInteger {
  public func mean() -> Double? { let all = present; return all.isEmpty ? nil : all.reduce(0) { $0 + Double($1.1) } / Double(all.count) }
  public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Double? { deviation(present.map { Double($0.1) }, deltaDegreesOfFreedom) }
  public func numericSummary() -> NumericSummary<Double> { NumericSummary(map { $0.map(Double.init) }) }
}
func deviation<T: FloatingPoint>(_ all: [T], _ less: Int) -> T? { guard all.count > less else { return nil }; let mean = all.reduce(0, +) / T(all.count); return (all.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / T(all.count - less)).squareRoot() }
/// Between two values it takes the part between them
func quantile<T: BinaryFloatingPoint>(_ sorted: [T], _ part: T) -> T { guard sorted.count > 1 else { return sorted.first ?? .nan }; let at = part * T(sorted.count - 1), low = Int(at); return low + 1 < sorted.count ? sorted[low] + (sorted[low + 1] - sorted[low]) * (at - T(low)) : sorted[low] }

// MARK: With a type

public struct Column<WrappedElement>: OptionalColumnProtocol, RandomAccessCollection, MutableCollection, @unchecked Sendable {
  public typealias Element = WrappedElement?; public typealias SubSequence = ColumnSlice<WrappedElement>; public typealias Index = Int; public typealias Indices = Range<Int>
  public var name: String
  var values: [WrappedElement?]
  init() { name = ""; values = [] }
  public init(name: String, capacity: Int) { self.name = name; values = []; values.reserveCapacity(capacity) }
  public init(_ id: ColumnID<WrappedElement>, capacity: Int) { self.init(name: id.name, capacity: capacity) }
  public init<S: Sequence>(name: String, contents: S) where S.Element == WrappedElement? { self.name = name; values = Array(contents) }
  public init<S: Sequence>(name: String, contents: S) where S.Element == WrappedElement { self.name = name; values = contents.map { $0 } }
  public init<S: Sequence>(_ id: ColumnID<WrappedElement>, contents: S) where S.Element == WrappedElement? { self.init(name: id.name, contents: contents) }
  public init<S: Sequence>(_ id: ColumnID<WrappedElement>, contents: S) where S.Element == WrappedElement { self.init(name: id.name, contents: contents) }
  public init(_ slice: ColumnSlice<WrappedElement>) { name = slice.name; values = Array(slice) }
  public init(_ slice: DiscontiguousColumnSlice<WrappedElement>) { name = slice.name; values = Array(slice) }
  public var startIndex: Int { 0 }
  public var endIndex: Int { values.count }
  public subscript(position: Int) -> WrappedElement? { get { values[position] } set { values[position] = newValue } }
  public subscript(bounds: Range<Int>) -> ColumnSlice<WrappedElement> { get { ColumnSlice(base: self, bounds) } set { values.replaceSubrange(bounds, with: newValue.map { $0 }) } }
  public subscript<R: RangeExpression>(range: R) -> ColumnSlice<WrappedElement> where R.Bound == Int { self[range.relative(to: values.indices)] }
  public subscript<S: Collection>(mask: S) -> DiscontiguousColumnSlice<WrappedElement> where S.Element == Bool { DiscontiguousColumnSlice(base: self, rows: zip(values.indices, mask).filter(\.1).map(\.0)) }
  public mutating func replaceSubrange<C: Collection>(_ range: Range<Int>, with new: C) where C.Element == WrappedElement? { values.replaceSubrange(range, with: new) }
  public mutating func append<S: Sequence>(contentsOf new: S) where S.Element == WrappedElement? { values.append(contentsOf: new) }
  public mutating func append<S: Sequence>(contentsOf new: S) where S.Element == WrappedElement { for one in new { values.append(one) } }
  public mutating func append(_ value: WrappedElement) { values.append(value) }
  public mutating func append(_ value: WrappedElement?) { values.append(value) }
  @discardableResult public mutating func remove(at index: Int) -> WrappedElement? { values.remove(at: index) }
  public var prototype: any AnyColumnPrototype { Prototype<WrappedElement>(name: name) }
  public var wrappedElementType: Any.Type { WrappedElement.self }
  public func eraseToAnyColumn() -> AnyColumn { AnyColumn(self) }
  public func filter(_ isIncluded: (WrappedElement?) throws -> Bool) rethrows -> DiscontiguousColumnSlice<WrappedElement> { DiscontiguousColumnSlice(base: self, rows: try values.indices.filter { try isIncluded(values[$0]) }) }
  public func mapNonNil<T>(_ transform: (WrappedElement) throws -> T?) rethrows -> Column<T> { Column<T>(name: name, contents: try values.map { try $0.flatMap(transform) }) }
  public mutating func transform(_ transform: (WrappedElement?) throws -> WrappedElement?) rethrows { for i in values.indices { values[i] = try transform(values[i]) } }
}
extension Column: Equatable where WrappedElement: Equatable {}
extension Column: Hashable where WrappedElement: Hashable {}
extension Column where WrappedElement: Hashable { public func distinct() -> DiscontiguousColumnSlice<WrappedElement> { var seen: Set<WrappedElement?> = []; return filter { seen.insert($0).inserted } } }
extension Column: CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable { public var description: String { description(options: FormattingOptions()) }; public var debugDescription: String { description }; public var customMirror: Mirror { Mirror(self, unlabeledChildren: values) } }

public struct ColumnSlice<WrappedElement>: OptionalColumnProtocol, RandomAccessCollection, MutableCollection, CustomStringConvertible, @unchecked Sendable {
  var base: Column<WrappedElement>, bounds: Range<Int>
  init(base: Column<WrappedElement>, _ bounds: Range<Int>) { self.base = base; self.bounds = bounds }
  public init(_ column: Column<WrappedElement>) { base = column; bounds = column.values.indices }
  public var name: String { get { base.name } set { base.name = newValue } }
  public var startIndex: Int { bounds.lowerBound }
  public var endIndex: Int { bounds.upperBound }
  public subscript(position: Int) -> WrappedElement? { get { base.values[position] } set { base.values[position] = newValue } }
  public subscript(range: Range<Int>) -> ColumnSlice { get { ColumnSlice(base: base, range) } set { for i in range { base.values[i] = newValue[i] } } }
  public func isNil(at index: Int) -> Bool { base.values[index] == nil }
  public var prototype: any AnyColumnPrototype { base.prototype }
  public var wrappedElementType: Any.Type { WrappedElement.self }
  public func eraseToAnyColumn() -> AnyColumnSlice { AnyColumnSlice(base: base.eraseToAnyColumn(), rows: Array(bounds)) }
  public var description: String { description(options: FormattingOptions()) }
}
extension ColumnSlice: Equatable where WrappedElement: Equatable { public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.elementsEqual(b) } }
extension ColumnSlice: Hashable where WrappedElement: Hashable { public func hash(into hasher: inout Hasher) { hasher.combine(name); for value in self { hasher.combine(value) } } }
extension ColumnSlice where WrappedElement: Hashable { public func distinct() -> DiscontiguousColumnSlice<WrappedElement> { var seen: Set<WrappedElement?> = []; return DiscontiguousColumnSlice(base: base, rows: bounds.filter { seen.insert(base[$0]).inserted }) } }

/// Some rows of a column. Going from one index to the next jumps over the rows that are left out.
public struct DiscontiguousColumnSlice<WrappedElement>: OptionalColumnProtocol, CustomStringConvertible, @unchecked Sendable {
  var base: Column<WrappedElement>, rows: [Int]
  init(base: Column<WrappedElement>, rows: [Int]) { self.base = base; self.rows = rows }
  public init(_ column: Column<WrappedElement>) { base = column; rows = Array(column.values.indices) }
  public init(_ slice: ColumnSlice<WrappedElement>) { base = slice.base; rows = Array(slice.bounds) }
  public var name: String { get { base.name } set { base.name = newValue } }
  public var count: Int { rows.count }
  public var startIndex: Int { rows.first ?? base.count }
  public var endIndex: Int { rows.last.map { $0 + 1 } ?? base.count }
  public func index(after i: Int) -> Int { let at = place(rows, i) + 1; return at < rows.count ? rows[at] : endIndex }
  public func index(before i: Int) -> Int { rows[(i >= endIndex ? rows.count : place(rows, i)) - 1] }
  public subscript(position: Int) -> WrappedElement? { get { base.values[position] } set { base.values[position] = newValue } }
  public func isNil(at index: Int) -> Bool { base.values[index] == nil }
  public var prototype: any AnyColumnPrototype { base.prototype }
  public var wrappedElementType: Any.Type { WrappedElement.self }
  public func eraseToAnyColumn() -> AnyColumnSlice { AnyColumnSlice(base: base.eraseToAnyColumn(), rows: rows) }
  public var description: String { description(options: FormattingOptions()) }
}
extension DiscontiguousColumnSlice: Equatable where WrappedElement: Equatable { public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.elementsEqual(b) } }
extension DiscontiguousColumnSlice: Hashable where WrappedElement: Hashable { public func hash(into hasher: inout Hasher) { hasher.combine(name); for value in self { hasher.combine(value) } } }
extension DiscontiguousColumnSlice where WrappedElement: Hashable { public func distinct() -> DiscontiguousColumnSlice { var seen: Set<WrappedElement?> = []; return DiscontiguousColumnSlice(base: base, rows: rows.filter { seen.insert(base[$0]).inserted }) } }
/// Where a row is in a sorted list. Sorted frames have rows in another order, so it looks at all of them if needed.
func place(_ rows: [Int], _ row: Int) -> Int { var low = 0, high = rows.count; while low < high { let middle = (low + high) / 2; if rows[middle] < row { low = middle + 1 } else { high = middle } }; return low < rows.count && rows[low] == row ? low : rows.firstIndex(of: row) ?? low }

public struct FilledColumn<Base: OptionalColumnProtocol>: ColumnProtocol, CustomStringConvertible {
  public typealias Element = Base.WrappedElement
  var base: Base, value: Base.WrappedElement
  public var name: String { get { base.name } set { base.name = newValue } }
  public var startIndex: Int { base.startIndex }
  public var endIndex: Int { base.endIndex }
  public func index(after i: Int) -> Int { base.index(after: i) }
  public func index(before i: Int) -> Int { base.index(before: i) }
  public subscript(position: Int) -> Base.WrappedElement { base[position] ?? value }
  public func description(options: FormattingOptions) -> String { Column<Element>(name: name, contents: Array(self)).description(options: options) }
  public var description: String { description(options: FormattingOptions()) }
}
extension FilledColumn where Element: AdditiveArithmetic { public func sum() -> Element { reduce(.zero, +) } }
extension FilledColumn where Element: FloatingPoint { public func mean() -> Element? { isEmpty ? nil : sum() / Element(count) }; public func standardDeviation(deltaDegreesOfFreedom: Int = 1) -> Element? { deviation(Array(self), deltaDegreesOfFreedom) } }
extension FilledColumn where Element: BinaryInteger { public func mean() -> Double? { isEmpty ? nil : reduce(0) { $0 + Double($1) } / Double(count) } }

/// Two columns, or a column and a value, row by row. Nothing comes of a missing value.
extension OptionalColumnProtocol {
  func each<C: OptionalColumnProtocol, R>(_ other: C, _ work: (WrappedElement, C.WrappedElement) -> R) -> Column<R> { Column<R>(name: name, contents: zip(self, other).map { a, b in if let a, let b { work(a, b) } else { nil } }) }
  func each<R>(_ work: (WrappedElement) -> R) -> Column<R> { Column<R>(name: name, contents: map { $0.map(work) }) }
}
public func + <A: OptionalColumnProtocol, B: OptionalColumnProtocol>(a: A, b: B) -> Column<A.WrappedElement> where A.WrappedElement: AdditiveArithmetic, B.WrappedElement == A.WrappedElement { a.each(b, +) }
public func - <A: OptionalColumnProtocol, B: OptionalColumnProtocol>(a: A, b: B) -> Column<A.WrappedElement> where A.WrappedElement: AdditiveArithmetic, B.WrappedElement == A.WrappedElement { a.each(b, -) }
public func * <A: OptionalColumnProtocol, B: OptionalColumnProtocol>(a: A, b: B) -> Column<A.WrappedElement> where A.WrappedElement: Numeric, B.WrappedElement == A.WrappedElement { a.each(b, *) }
public func / <A: OptionalColumnProtocol, B: OptionalColumnProtocol>(a: A, b: B) -> Column<A.WrappedElement> where A.WrappedElement: FloatingPoint, B.WrappedElement == A.WrappedElement { a.each(b, /) }
public func / <A: OptionalColumnProtocol, B: OptionalColumnProtocol>(a: A, b: B) -> Column<A.WrappedElement> where A.WrappedElement: BinaryInteger, B.WrappedElement == A.WrappedElement { a.each(b, /) }
public func + <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> Column<A.WrappedElement> where A.WrappedElement: AdditiveArithmetic { a.each { $0 + b } }
public func - <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> Column<A.WrappedElement> where A.WrappedElement: AdditiveArithmetic { a.each { $0 - b } }
public func * <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> Column<A.WrappedElement> where A.WrappedElement: Numeric { a.each { $0 * b } }
public func / <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> Column<A.WrappedElement> where A.WrappedElement: FloatingPoint { a.each { $0 / b } }
public func == <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Equatable { a.map { $0 == b } }
public func != <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Equatable { a.map { $0 != b } }
public func < <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Comparable { a.map { $0.map { $0 < b } ?? false } }
public func > <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Comparable { a.map { $0.map { $0 > b } ?? false } }
public func <= <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Comparable { a.map { $0.map { $0 <= b } ?? false } }
public func >= <A: OptionalColumnProtocol>(a: A, b: A.WrappedElement) -> [Bool] where A.WrappedElement: Comparable { a.map { $0.map { $0 >= b } ?? false } }

// MARK: Without a type

protocol Box { var name: String { get set }; var count: Int { get }; var type: Any.Type { get }; var prototype: any AnyColumnPrototype { get }; func get(_ i: Int) -> Any?; mutating func set(_ i: Int, _ value: Any?); mutating func add(_ value: Any?); mutating func take(_ i: Int); func pick(_ rows: [Int?]) -> any Box }
extension Column: Box {
  var type: Any.Type { WrappedElement.self }
  func get(_ i: Int) -> Any? { values[i].map { $0 as Any } }
  private static func cast(_ value: Any?) -> WrappedElement? { guard let value else { return nil }; if let same = value as? WrappedElement { return same }; if case Optional<Any>.none = value as Any? { return nil }; let mirror = Mirror(reflecting: value); if mirror.displayStyle == .optional, mirror.children.isEmpty { return nil }; preconditionFailure("A value of type \(Swift.type(of: value)) doesn't fit in a column of \(WrappedElement.self)") }
  mutating func set(_ i: Int, _ value: Any?) { values[i] = Self.cast(value) }
  mutating func add(_ value: Any?) { values.append(Self.cast(value)) }
  mutating func take(_ i: Int) { values.remove(at: i) }
  func pick(_ rows: [Int?]) -> any Box { Column(name: name, contents: rows.map { $0.flatMap { values[$0] } }) }
}
/// The same value, for anything that can be compared
func alike(_ a: Any?, _ b: Any?) -> Bool { switch (a, b) { case (nil, nil): return true; case (let a?, let b?): if let a = a as? any Hashable, let b = b as? any Hashable { return AnyHashable(a) == AnyHashable(b) }; return "\(a)" == "\(b)"; default: return false } }
func key(_ value: Any?) -> AnyHashable { value.map { ($0 as? any Hashable).map { AnyHashable($0) } ?? AnyHashable("\($0)") } ?? AnyHashable(Optional<Int>.none) }

public struct AnyColumn: AnyColumnProtocol, RandomAccessCollection, MutableCollection, Hashable, CustomStringConvertible, CustomDebugStringConvertible, CustomReflectable, @unchecked Sendable {
  var box: any Box
  init(_ box: any Box) { self.box = box }
  public var name: String { get { box.name } set { box.name = newValue } }
  public var count: Int { box.count }
  public var startIndex: Int { 0 }
  public var endIndex: Int { box.count }
  public subscript(position: Int) -> Any? { get { box.get(position) } set { box.set(position, newValue) } }
  public subscript(range: Range<Int>) -> AnyColumnSlice { get { AnyColumnSlice(base: self, rows: Array(range)) } set { for (i, value) in zip(range, newValue) { box.set(i, value) } } }
  public subscript<S: Collection>(mask: S) -> AnyColumnSlice where S.Element == Bool { AnyColumnSlice(base: self, rows: zip(indices, mask).filter(\.1).map(\.0)) }
  public var missingCount: Int { indices.count { box.get($0) == nil } }
  public var wrappedElementType: Any.Type { box.type }
  public var prototype: any AnyColumnPrototype { box.prototype }
  public func isNil(at index: Int) -> Bool { box.get(index) == nil }
  public func assumingType<T>(_ type: T.Type) -> Column<T> { guard let column = box as? Column<T> else { preconditionFailure("Column \(name) holds \(box.type), not \(T.self)") }; return column }
  public mutating func append(_ value: Any?) { box.add(value) }
  public mutating func append(contentsOf other: AnyColumn) { for value in other { box.add(value) } }
  public mutating func append(contentsOf other: AnyColumnSlice) { for value in other { box.add(value) } }
  public mutating func remove(at index: Int) { box.take(index) }
  public func distinct() -> AnyColumnSlice { AnyColumnSlice(base: self, rows: Array(indices)).distinct() }
  public func summary() -> AnyCategoricalSummary { AnyColumnSlice(base: self, rows: Array(indices)).summary() }
  public mutating func transform<From, To>(_ transform: (From?) throws -> To?) rethrows { let old = assumingType(From.self); box = Column<To>(name: name, contents: try old.map { try transform($0) }) }
  public mutating func transform<From, To>(_ transform: (From) throws -> To?) rethrows { let old = assumingType(From.self); box = Column<To>(name: name, contents: try old.map { try $0.flatMap(transform) }) }
  public mutating func decode<T: Decodable, D: TopLevelDecoding>(_ type: T.Type, using decoder: D) throws { box = Column<T>(name: name, contents: try enumerated().map { row, value in guard let value else { return nil }; guard let input = value as? D.Input ?? ((value as? String).map { Data($0.utf8) } as? D.Input) else { preconditionFailure("Column \(name) doesn't hold what the decoder reads") }; do { return try decoder.decode(T.self, from: input) } catch let error as DecodingError { throw ColumnDecodingError(columnName: name, rowIndex: row, decodingError: error) } }) }
  public func decoded<T: Decodable, D: TopLevelDecoding>(_ type: T.Type, using decoder: D) throws -> AnyColumn { var new = self; try new.decode(type, using: decoder); return new }
  public mutating func encode<T: Encodable, E: TopLevelEncoding>(_ type: T.Type, using encoder: E) throws { let old = assumingType(T.self); box = Column<E.Output>(name: name, contents: try old.enumerated().map { row, value in do { return try value.map(encoder.encode) } catch let error as EncodingError { throw ColumnEncodingError(columnName: name, rowIndex: row, encodingError: error) } }) }
  public func encoded<T: Encodable, E: TopLevelEncoding>(_ type: T.Type, using encoder: E) throws -> AnyColumn { var new = self; try new.encode(type, using: encoder); return new }
  public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.box.type == b.box.type && a.elementsEqual(b, by: alike) }
  public func hash(into hasher: inout Hasher) { hasher.combine(name); for value in self { hasher.combine(key(value)) } }
  public var description: String { var frame = DataFrame(); frame.append(column: self); return frame.description }
  public var debugDescription: String { description }
  public var customMirror: Mirror { Mirror(self, unlabeledChildren: map { $0 as Any }) }
}
public struct AnyColumnSlice: AnyColumnProtocol, BidirectionalCollection, Hashable, CustomStringConvertible, @unchecked Sendable {
  var base: AnyColumn, rows: [Int]
  public var name: String { get { base.name } set { base.name = newValue } }
  public var count: Int { rows.count }
  public var startIndex: Int { rows.first ?? base.count }
  public var endIndex: Int { rows.last.map { $0 + 1 } ?? base.count }
  public func index(after i: Int) -> Int { let at = place(rows, i) + 1; return at < rows.count ? rows[at] : endIndex }
  public func index(before i: Int) -> Int { rows[(i >= endIndex ? rows.count : place(rows, i)) - 1] }
  public subscript(position: Int) -> Any? { get { base[position] } set { base[position] = newValue } }
  public var missingCount: Int { rows.count { base.isNil(at: $0) } }
  public var wrappedElementType: Any.Type { base.wrappedElementType }
  public var prototype: any AnyColumnPrototype { base.prototype }
  public func isNil(at index: Int) -> Bool { base.isNil(at: index) }
  public func assumingType<T>(_ type: T.Type) -> DiscontiguousColumnSlice<T> { DiscontiguousColumnSlice(base: base.assumingType(type), rows: rows) }
  public func distinct() -> AnyColumnSlice { var seen: Set<AnyHashable> = []; return AnyColumnSlice(base: base, rows: rows.filter { seen.insert(key(base[$0])).inserted }) }
  public func summary() -> AnyCategoricalSummary { AnyCategoricalSummary(rows.map { base[$0] }, base.wrappedElementType) }
  public static func == (a: Self, b: Self) -> Bool { a.name == b.name && a.wrappedElementType == b.wrappedElementType && a.elementsEqual(b, by: alike) }
  public func hash(into hasher: inout Hasher) { hasher.combine(name); for i in rows { hasher.combine(key(base[i])) } }
  public var description: String { AnyColumn(base.box.pick(rows)).description }
}
/// Combine's TopLevelDecoder and TopLevelEncoder belong here. Foundation's own coders are enough without it.
public protocol TopLevelDecoding { associatedtype Input; func decode<T: Decodable>(_ type: T.Type, from input: Input) throws -> T }
public protocol TopLevelEncoding { associatedtype Output; func encode<T: Encodable>(_ value: T) throws -> Output }
extension JSONDecoder: TopLevelDecoding {}
extension PropertyListDecoder: TopLevelDecoding {}
extension JSONEncoder: TopLevelEncoding {}
extension PropertyListEncoder: TopLevelEncoding {}
public struct ColumnDecodingError: LocalizedError, CustomStringConvertible, @unchecked Sendable { public var columnName: String, rowIndex: Int, decodingError: DecodingError; public init(columnName: String, rowIndex: Int, decodingError: DecodingError) { self.columnName = columnName; self.rowIndex = rowIndex; self.decodingError = decodingError }; public var description: String { "Failed to decode row \(rowIndex) of column '\(columnName)': \(decodingError)" }; public var errorDescription: String? { description } }
public struct ColumnEncodingError: LocalizedError, CustomStringConvertible, @unchecked Sendable { public var columnName: String, rowIndex: Int, encodingError: EncodingError; public init(columnName: String, rowIndex: Int, encodingError: EncodingError) { self.columnName = columnName; self.rowIndex = rowIndex; self.encodingError = encodingError }; public var description: String { "Failed to encode row \(rowIndex) of column '\(columnName)': \(encodingError)" }; public var errorDescription: String? { description } }

// MARK: Summaries

public struct NumericSummary<T: BinaryFloatingPoint>: Equatable, CustomStringConvertible, @unchecked Sendable {
  public var someCount = 0, noneCount = 0, mean = T.nan, standardDeviation = T.nan, min = T.nan, max = T.nan, median = T.nan, firstQuartile = T.nan, thirdQuartile = T.nan
  public var totalCount: Int { someCount + noneCount }
  public init() {}
  init(_ all: [T?]) { let some = all.compactMap { $0 }.sorted(); someCount = some.count; noneCount = all.count - some.count; guard !some.isEmpty else { return }; mean = some.reduce(0, +) / T(some.count); standardDeviation = deviation(some, 1) ?? .nan; min = some[0]; max = some[some.count - 1]; median = quantile(some, 1 / 2); firstQuartile = quantile(some, 1 / 4); thirdQuartile = quantile(some, 3 / 4) }
  public var description: String { "count: \(someCount), missing: \(noneCount), mean: \(mean), standard deviation: \(standardDeviation), min: \(min), max: \(max), median: \(median), quartiles: \(firstQuartile), \(thirdQuartile)" }
}
public struct CategoricalSummary<T: Hashable>: Equatable, CustomStringConvertible, @unchecked Sendable {
  public var someCount = 0, noneCount = 0, uniqueCount = 0, mode: [T] = []
  public var totalCount: Int { someCount + noneCount }
  public init() {}
  init(_ all: [T?]) { let some = all.compactMap { $0 }; someCount = some.count; noneCount = all.count - some.count; var counts: [T: Int] = [:]; for one in some { counts[one, default: 0] += 1 }; uniqueCount = counts.count; let most = counts.values.max(); var seen: Set<T> = []; mode = some.filter { counts[$0] == most && seen.insert($0).inserted } }
  public var description: String { "count: \(someCount), missing: \(noneCount), unique: \(uniqueCount), mode: \(mode)" }
}
public struct AnyCategoricalSummary: Equatable, CustomStringConvertible, @unchecked Sendable {
  public var someCount: Int, noneCount: Int, uniqueCount: Int, mode: [Any], modeType: Any.Type
  public var totalCount: Int { someCount + noneCount }
  init(_ all: [Any?], _ type: Any.Type) { let one = CategoricalSummary(all.map { $0.map { key($0) } }); someCount = one.someCount; noneCount = one.noneCount; uniqueCount = one.uniqueCount; mode = one.mode.map(\.base); modeType = type }
  public static func == (a: Self, b: Self) -> Bool { a.someCount == b.someCount && a.noneCount == b.noneCount && a.uniqueCount == b.uniqueCount && a.mode.elementsEqual(b.mode, by: alike) }
  public var description: String { "count: \(someCount), missing: \(noneCount), unique: \(uniqueCount), mode: \(mode)" }
}
public enum SummaryColumnIDs {
  public static let mean = ColumnID("mean", Double.self), standardDeviation = ColumnID("std", Double.self), minimum = ColumnID("min", Double.self), maximum = ColumnID("max", Double.self), median = ColumnID("median", Double.self), firstQuartile = ColumnID("q1", Double.self), thirdQuartile = ColumnID("q3", Double.self)
  public static let mode = ColumnID("mode", [Any].self), uniqueCount = ColumnID("unique", Int.self), someCount = ColumnID("some", Int.self), noneCount = ColumnID("none", Int.self), columnName = ColumnID("column", String.self)
}
