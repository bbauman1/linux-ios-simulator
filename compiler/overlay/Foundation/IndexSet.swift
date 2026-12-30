/// A set of whole numbers, kept as sorted ranges with gaps between them. Bridges to NSIndexSet by copying.
public struct IndexSet: Equatable, Hashable, BidirectionalCollection, SetAlgebra, Sendable {
  public typealias Element = Int
  var ranges: [Range<Int>] = []

  /// A place in the set: a range and a number in it. The end is one past the last range.
  public struct Index: Comparable, Hashable, Sendable, CustomStringConvertible {
    var range: Int, value: Int
    public static func < (a: Index, b: Index) -> Bool { (a.range, a.value) < (b.range, b.value) }
    public var description: String { "index \(value) in a range" }
  }
  public struct RangeView: Equatable, BidirectionalCollection, Sendable {
    let ranges: ArraySlice<Range<Int>>
    public var startIndex: Int { ranges.startIndex }
    public var endIndex: Int { ranges.endIndex }
    public func index(after i: Int) -> Int { i + 1 }
    public func index(before i: Int) -> Int { i - 1 }
    public subscript(i: Int) -> Range<Int> { ranges[i] }
    public subscript(bounds: Range<Int>) -> Slice<RangeView> { Slice(base: self, bounds: bounds) }
  }

  public init() {}
  public init(integer: Int) { ranges = [integer..<integer + 1] }
  public init(integersIn range: Range<Int>) { if !range.isEmpty { ranges = [range] } }
  public init(integersIn range: ClosedRange<Int>) { ranges = [range.lowerBound..<range.upperBound + 1] }
  public init(integersIn range: some RangeExpression<Int>) { self.init(integersIn: Self.bounded(range)) }
  private static func bounded(_ r: some RangeExpression<Int>) -> Range<Int> { r.relative(to: 0..<Int.max) }

  /// The first range that ends after n.
  private func place(_ n: Int) -> Int {
    var low = 0, high = ranges.count
    while low < high { let mid = (low + high) / 2; if ranges[mid].upperBound > n { high = mid } else { low = mid + 1 } }
    return low
  }

  public var startIndex: Index { Index(range: 0, value: ranges.first?.lowerBound ?? 0) }
  public var endIndex: Index { Index(range: ranges.count, value: 0) }
  public func index(after i: Index) -> Index {
    if i.value + 1 < ranges[i.range].upperBound { return Index(range: i.range, value: i.value + 1) }
    return i.range + 1 < ranges.count ? Index(range: i.range + 1, value: ranges[i.range + 1].lowerBound) : endIndex
  }
  public func index(before i: Index) -> Index {
    if i.range < ranges.count, i.value > ranges[i.range].lowerBound { return Index(range: i.range, value: i.value - 1) }
    return Index(range: i.range - 1, value: ranges[i.range - 1].upperBound - 1)
  }
  public subscript(i: Index) -> Int { i.value }
  public var count: Int { ranges.reduce(0) { $0 + $1.count } }
  public var isEmpty: Bool { ranges.isEmpty }
  public var first: Int? { ranges.first?.lowerBound }
  public var last: Int? { ranges.last.map { $0.upperBound - 1 } }
  public var rangeView: RangeView { RangeView(ranges: ranges[...]) }
  public func rangeView(of range: Range<Int>) -> RangeView { RangeView(ranges: intersection(IndexSet(integersIn: range)).ranges[...]) }
  public func rangeView(of range: some RangeExpression<Int>) -> RangeView { rangeView(of: Self.bounded(range)) }

  public func contains(_ n: Int) -> Bool { let p = place(n); return p < ranges.count && ranges[p].contains(n) }
  public func contains(integersIn r: Range<Int>) -> Bool {
    if r.isEmpty { return true }
    let p = place(r.lowerBound)
    return p < ranges.count && ranges[p].lowerBound <= r.lowerBound && ranges[p].upperBound >= r.upperBound
  }
  public func contains(integersIn r: some RangeExpression<Int>) -> Bool { contains(integersIn: Self.bounded(r)) }
  public func contains(integersIn s: IndexSet) -> Bool { s.ranges.allSatisfy { contains(integersIn: $0) } }
  public func intersects(integersIn r: Range<Int>) -> Bool { let p = place(r.lowerBound); return !r.isEmpty && p < ranges.count && ranges[p].lowerBound < r.upperBound }
  public func intersects(integersIn r: some RangeExpression<Int>) -> Bool { intersects(integersIn: Self.bounded(r)) }
  public func count(in r: Range<Int>) -> Int { ranges.reduce(0) { $0 + $1.clamped(to: r).count } }
  public func count(in r: some RangeExpression<Int>) -> Int { count(in: Self.bounded(r)) }

  public func integerGreaterThan(_ n: Int) -> Int? { n == .max ? nil : integerGreaterThanOrEqualTo(n + 1) }
  public func integerGreaterThanOrEqualTo(_ n: Int) -> Int? { let p = place(n); return p < ranges.count ? Swift.max(n, ranges[p].lowerBound) : nil }
  public func integerLessThan(_ n: Int) -> Int? { n == .min ? nil : integerLessThanOrEqualTo(n - 1) }
  public func integerLessThanOrEqualTo(_ n: Int) -> Int? {
    let p = place(n)
    if p < ranges.count, ranges[p].contains(n) { return n }
    return p > 0 ? ranges[p - 1].upperBound - 1 : nil
  }
  public func indexRange(in r: Range<Int>) -> Range<Index> {
    func find(_ n: Int) -> Index { let p = place(n); return p < ranges.count ? Index(range: p, value: Swift.max(n, ranges[p].lowerBound)) : endIndex }
    return r.isEmpty ? startIndex..<startIndex : find(r.lowerBound)..<find(r.upperBound)
  }
  public func indexRange(in r: some RangeExpression<Int>) -> Range<Index> { indexRange(in: Self.bounded(r)) }

  public mutating func insert(integersIn r: Range<Int>) {
    if r.isEmpty { return }
    // Ranges that touch become one.
    var from = place(r.lowerBound)
    if from > 0, ranges[from - 1].upperBound == r.lowerBound { from -= 1 }
    var to = from, low = r.lowerBound, high = r.upperBound
    while to < ranges.count, ranges[to].lowerBound <= r.upperBound { low = Swift.min(low, ranges[to].lowerBound); high = Swift.max(high, ranges[to].upperBound); to += 1 }
    ranges.replaceSubrange(from..<to, with: [low..<high])
  }
  public mutating func insert(integersIn r: some RangeExpression<Int>) { insert(integersIn: Self.bounded(r)) }
  @discardableResult public mutating func insert(_ n: Int) -> (inserted: Bool, memberAfterInsert: Int) {
    if contains(n) { return (false, n) }
    insert(integersIn: n..<n + 1)
    return (true, n)
  }
  @discardableResult public mutating func update(with n: Int) -> Int? { insert(n).inserted ? nil : n }
  public mutating func remove(integersIn r: Range<Int>) {
    if r.isEmpty { return }
    let from = place(r.lowerBound)
    var to = from, rest: [Range<Int>] = []
    while to < ranges.count, ranges[to].lowerBound < r.upperBound {
      let old = ranges[to]
      if old.lowerBound < r.lowerBound { rest.append(old.lowerBound..<r.lowerBound) }
      if old.upperBound > r.upperBound { rest.append(r.upperBound..<old.upperBound) }
      to += 1
    }
    ranges.replaceSubrange(from..<to, with: rest)
  }
  public mutating func remove(integersIn r: some RangeExpression<Int>) { remove(integersIn: Self.bounded(r)) }
  @discardableResult public mutating func remove(_ n: Int) -> Int? { let had = contains(n); remove(integersIn: n..<n + 1); return had ? n : nil }
  public mutating func removeAll() { ranges = [] }
  /// Moves the numbers from n up by delta. Moving down removes the ones they land on.
  public mutating func shift(startingAt n: Int, by delta: Int) {
    var moved = self
    moved.remove(integersIn: Int.min..<n)
    remove(integersIn: Swift.min(n, n + delta)..<Int.max)
    for r in moved.ranges { insert(integersIn: r.lowerBound + delta..<r.upperBound + delta) }
  }

  public func union(_ o: IndexSet) -> IndexSet { var s = self; s.formUnion(o); return s }
  public func subtracting(_ o: IndexSet) -> IndexSet { var s = self; for r in o.ranges { s.remove(integersIn: r) }; return s }
  public func intersection(_ o: IndexSet) -> IndexSet { subtracting(subtracting(o)) }
  public func symmetricDifference(_ o: IndexSet) -> IndexSet { union(o).subtracting(intersection(o)) }
  public mutating func formUnion(_ o: IndexSet) { for r in o.ranges { insert(integersIn: r) } }
  public mutating func formIntersection(_ o: IndexSet) { self = intersection(o) }
  public mutating func formSymmetricDifference(_ o: IndexSet) { self = symmetricDifference(o) }
  public func filteredIndexSet(in r: Range<Int>, includeInteger: (Int) throws -> Bool) rethrows -> IndexSet {
    var s = IndexSet()
    for n in intersection(IndexSet(integersIn: r)) where try includeInteger(n) { s.insert(n) }
    return s
  }
  public func filteredIndexSet(includeInteger: (Int) throws -> Bool) rethrows -> IndexSet { try filteredIndexSet(in: Int.min..<Int.max, includeInteger: includeInteger) }
}
extension IndexSet: CustomStringConvertible, CustomDebugStringConvertible {
  public var description: String { "\(count) indexes" }
  public var debugDescription: String { "\(count) indexes" }
}
extension IndexSet: _FoundationValue {
  public typealias _ObjectiveCType = NSIndexSet
  public func _bridgeToObjectiveC() -> NSIndexSet {
    let s = NSMutableIndexSet()
    for r in ranges { s.add(in: NSRange(location: r.lowerBound, length: r.count)) }
    return s.copy() as! NSIndexSet
  }
  public init?(_bridging source: NSIndexSet) {
    var found: [Range<Int>] = []
    source.enumerateRanges { r, _ in found.append(Int(r.location)..<Int(r.location + r.length)) }
    ranges = found
  }
  public static func _fromNil() -> IndexSet { IndexSet() }
}
extension IndexSet: Codable {
  private enum Keys: Int, CodingKey { case indexes }
  private enum RangeKeys: Int, CodingKey { case location, length }
  public init(from decoder: any Decoder) throws {
    var list = try decoder.container(keyedBy: Keys.self).nestedUnkeyedContainer(forKey: .indexes)
    while !list.isAtEnd {
      let r = try list.nestedContainer(keyedBy: RangeKeys.self), at = try r.decode(Int.self, forKey: .location)
      insert(integersIn: at..<at + (try r.decode(Int.self, forKey: .length)))
    }
  }
  public func encode(to encoder: any Encoder) throws {
    var c = encoder.container(keyedBy: Keys.self), list = c.nestedUnkeyedContainer(forKey: .indexes)
    for r in ranges {
      var item = list.nestedContainer(keyedBy: RangeKeys.self)
      try item.encode(r.lowerBound, forKey: .location)
      try item.encode(r.count, forKey: .length)
    }
  }
}
extension Array {
  public mutating func remove(atOffsets offsets: IndexSet) { for r in offsets.ranges.reversed() { removeSubrange(r) } }
  public mutating func move(fromOffsets source: IndexSet, toOffset destination: Int) {
    let moved = source.map { self[$0] }, before = source.count(in: 0..<destination)
    remove(atOffsets: source)
    insert(contentsOf: moved, at: destination - before)
  }
}
