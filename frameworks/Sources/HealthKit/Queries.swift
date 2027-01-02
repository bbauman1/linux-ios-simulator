import Foundation
import FoundationAdditions

public let HKObjectQueryNoLimit = 0
public struct HKQueryOptions: OptionSet, Sendable {
  public var rawValue: UInt; public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let strictStartDate = Self(rawValue: 1), strictEndDate = Self(rawValue: 2)
}
open class HKQueryAnchor: NSObject, NSSecureCoding, NSCopying, @unchecked Sendable {
  let number: Int
  init(_ number: Int) { self.number = number }
  public convenience init(fromValue value: Int) { self.init(value) }
  public static var supportsSecureCoding: Bool { true }
  public required init?(coder: NSCoder) { number = coder.decodeInteger(forKey: "number") }
  open func encode(with coder: NSCoder) { coder.encode(number, forKey: "number") }
  open func copy(with zone: NSZone? = nil) -> Any { self }
  open override func isEqual(_ object: Any?) -> Bool { (object as? HKQueryAnchor)?.number == number }
  open override var hash: Int { number }
}
open class HKQueryDescriptor: NSObject, @unchecked Sendable {
  public let sampleType: HKSampleType, predicate: NSPredicate?
  public init(sampleType: HKSampleType, predicate: NSPredicate?) { self.sampleType = sampleType; self.predicate = predicate }
}

open class HKQuery: NSObject, @unchecked Sendable {
  open var objectType: HKObjectType? { types.first }
  open var sampleType: HKSampleType? { types.first }
  public let predicate: NSPredicate?
  let types: [HKSampleType]
  /// A query of several kinds has a predicate for each.
  private let descriptors: [HKQueryDescriptor]
  init(_ types: [HKSampleType], _ predicate: NSPredicate?) { self.types = types; self.predicate = predicate; descriptors = types.map { HKQueryDescriptor(sampleType: $0, predicate: predicate) } }
  init(_ all: [HKQueryDescriptor]) { types = all.map(\.sampleType); predicate = all.count == 1 ? all[0].predicate : nil; descriptors = all }
  var wanted: [(HKSampleType, NSPredicate?)] { descriptors.map { ($0.sampleType, $0.predicate) } }
  /// The types that have changed since the last update
  var news: Set<HKSampleType> = []
  func first() {}
  /// Runs after each change of the query's types, for a query that stays.
  var update: (() -> Void)? { nil }
  func start() {
    let database = Database.shared
    database.queue.async { [self] in
      // Watching starts first, so that no change falls between the two. Updates wait in this queue for the first answer.
      if let update { database.lock.withLock { database.watchers[ObjectIdentifier(self)] = (self, Set(types), update) } }
      first()
    }
  }
  func found() throws -> [HKSample] { 
    var seen: Set<UUID> = []; return try wanted.flatMap { try Database.shared.find($0.0, $0.1) }.filter { seen.insert($0.uuid).inserted }
  }

  private class func check<T: AnyObject>(_ type: T.Type = HKSample.self, _ body: @escaping (T) -> Bool) -> NSPredicate { NSPredicate { object, _ in (object as? T).map(body) ?? false } }
  open class func predicateForSamples(withStart start: Date?, end: Date?, options: HKQueryOptions = []) -> NSPredicate {
    check { sample in
      if let start, options.contains(.strictStartDate) ? sample.startDate < start : sample.endDate < start || (sample.endDate == start && sample.startDate < start) { return false }
      if let end, options.contains(.strictEndDate) ? sample.endDate > end : sample.startDate >= end { return false }
      return true
    }
  }
  open class func predicateForQuantitySamples(with type: FoundationAdditions.NSComparisonPredicate.Operator, quantity: HKQuantity) -> NSPredicate {
    check(HKQuantitySample.self) { compare($0.quantity.compare(quantity), type) }
  }
  open class func predicateForCategorySamples(with type: FoundationAdditions.NSComparisonPredicate.Operator, value: Int) -> NSPredicate {
    check(HKCategorySample.self) { compare($0.value < value ? .orderedAscending : $0.value > value ? .orderedDescending : .orderedSame, type) }
  }
  private class func compare(_ order: ComparisonResult, _ type: FoundationAdditions.NSComparisonPredicate.Operator) -> Bool {
    switch type {
    case .lessThan: order == .orderedAscending; case .lessThanOrEqualTo: order != .orderedDescending; case .greaterThan: order == .orderedDescending
    case .greaterThanOrEqualTo: order != .orderedAscending; case .notEqualTo: order != .orderedSame; default: order == .orderedSame
    }
  }
  open class func predicateForObjects(from source: HKSource) -> NSPredicate { check { $0.source == source } }
  open class func predicateForObjects(from sources: Set<HKSource>) -> NSPredicate { check { sources.contains($0.source) } }
  open class func predicateForObject(with uuid: UUID) -> NSPredicate { check { $0.uuid == uuid } }
  open class func predicateForObjects(with uuids: Set<UUID>) -> NSPredicate { check { uuids.contains($0.uuid) } }
  open class func predicateForObjects(withMetadataKey key: String) -> NSPredicate { check { $0.metadata?[key] != nil } }
  open class func predicateForObjects(withMetadataKey key: String, allowedValues: [Any]) -> NSPredicate { check { sample in allowedValues.contains { AnyHashable($0 as! AnyHashable) == sample.metadata?[key] as? AnyHashable } } }
  open class func predicateForWorkouts(with type: HKWorkoutActivityType) -> NSPredicate { check(HKWorkout.self) { $0.workoutActivityType == type } }
  open class func predicateForWorkouts(with type: FoundationAdditions.NSComparisonPredicate.Operator, duration: TimeInterval) -> NSPredicate { check(HKWorkout.self) { compare($0.duration < duration ? .orderedAscending : $0.duration > duration ? .orderedDescending : .orderedSame, type) } }
  /// Samples that a workout builder collected for the workout.
  open class func predicateForObjects(from workout: HKWorkout) -> NSPredicate { check { $0.metadata?["_HKWorkout"] as? String == workout.uuid.uuidString } }
}
func ordered(_ samples: [HKSample], _ sort: [NSSortDescriptor]?, _ limit: Int) -> [HKSample] {
  func order(_ a: HKSample, _ b: HKSample) -> Bool {
    for one in sort ?? [] {
      if one.key == nil { let order = one._order(a, b); if order == .orderedSame { continue }; return order == .orderedAscending }
      let end = one.key == HKSampleSortIdentifierEndDate, x = end ? a.endDate : a.startDate, y = end ? b.endDate : b.startDate
      if x != y { return one.ascending ? x < y : x > y }
    }
    return false
  }
  let all = sort?.isEmpty == false ? samples.sorted(by: order) : samples
  return limit > 0 ? Array(all.prefix(limit)) : all
}

open class HKSampleQuery: HKQuery, @unchecked Sendable {
  public let limit: Int, sortDescriptors: [NSSortDescriptor]?
  let handler: @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void
  @preconcurrency public init(sampleType: HKSampleType, predicate: NSPredicate?, limit: Int, sortDescriptors: [NSSortDescriptor]?, resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) {
    self.limit = limit; self.sortDescriptors = sortDescriptors; handler = resultsHandler; super.init([sampleType], predicate)
  }
  @preconcurrency public init(queryDescriptors: [HKQueryDescriptor], limit: Int, sortDescriptors: [NSSortDescriptor], resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) {
    self.limit = limit; self.sortDescriptors = sortDescriptors; handler = resultsHandler; super.init(queryDescriptors)
  }
  @preconcurrency public convenience init(queryDescriptors: [HKQueryDescriptor], limit: Int, resultsHandler: @escaping @Sendable (HKSampleQuery, [HKSample]?, (any Error)?) -> Void) { self.init(queryDescriptors: queryDescriptors, limit: limit, sortDescriptors: [], resultsHandler: resultsHandler) }
  override func first() { do { handler(self, ordered(try found(), sortDescriptors, limit), nil) } catch { handler(self, nil, error) } }
}
public typealias HKObserverQueryCompletionHandler = () -> Void
open class HKObserverQuery: HKQuery, @unchecked Sendable {
  let handler: @Sendable (HKObserverQuery, Set<HKSampleType>?, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void
  @preconcurrency public init(sampleType: HKSampleType, predicate: NSPredicate?, updateHandler: @escaping @Sendable (HKObserverQuery, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void) { handler = { updateHandler($0, $2, $3) }; super.init([sampleType], predicate) }
  @preconcurrency public init(queryDescriptors: [HKQueryDescriptor], updateHandler: @escaping @Sendable (HKObserverQuery, Set<HKSampleType>?, @escaping HKObserverQueryCompletionHandler, (any Error)?) -> Void) { handler = updateHandler; super.init(queryDescriptors) }
  override func first() { let changed = news.isEmpty ? Set(types) : news; news = []; handler(self, changed, {}, nil) }
  override var update: (() -> Void)? { { [weak self] in self?.first() } }
}
open class HKSourceQuery: HKQuery, @unchecked Sendable {
  let handler: @Sendable (HKSourceQuery, Set<HKSource>?, (any Error)?) -> Void
  @preconcurrency public init(sampleType: HKSampleType, samplePredicate: NSPredicate?, completionHandler: @escaping @Sendable (HKSourceQuery, Set<HKSource>?, (any Error)?) -> Void) { handler = completionHandler; super.init([sampleType], samplePredicate) }
  override func first() { do { handler(self, Set(try found().map(\.source)), nil) } catch { handler(self, nil, error) } }
}
public typealias HKAnchoredObjectHandler = @Sendable (HKAnchoredObjectQuery, [HKSample]?, [HKDeletedObject]?, HKQueryAnchor?, (any Error)?) -> Void
func anchored(_ parts: [(type: HKSampleType, predicate: NSPredicate?)], _ anchor: Int, _ limit: Int) throws -> (added: [HKSample], deleted: [HKDeletedObject], anchor: HKQueryAnchor) {
  let database = Database.shared
  return try database.lock.withLock {
    var numbers: [UUID: Int] = [:]
    for one in database.samples where one.number > anchor { numbers[one.sample.uuid] = one.number }
    // Several questions share one order and one limit. A sample that answers two of them comes once.
    var seen = Set<UUID>()
    let all = try parts.flatMap { try database.find($0.type, $0.predicate, after: anchor) }.filter { seen.insert($0.uuid).inserted }.sorted { numbers[$0.uuid]! < numbers[$1.uuid]! }
    let added = limit > 0 ? Array(all.prefix(limit)) : all, end = added.count < all.count ? numbers[added.last!.uuid]! : database.last
    let types = Set(parts.map(\.type))
    return (added, database.deleted.filter { $0.number > anchor && $0.number <= end && types.contains($0.type) }.map { HKDeletedObject($0.id) }, HKQueryAnchor(end))
  }
}
open class HKAnchoredObjectQuery: HKQuery, @unchecked Sendable {
  let limit: Int, handler: HKAnchoredObjectHandler; var number: Int
  open var updateHandler: HKAnchoredObjectHandler?
  public init(type: HKSampleType, predicate: NSPredicate?, anchor: HKQueryAnchor?, limit: Int, resultsHandler: @escaping HKAnchoredObjectHandler) { self.limit = limit; number = anchor?.number ?? 0; handler = resultsHandler; super.init([type], predicate) }
  public init(queryDescriptors: [HKQueryDescriptor], anchor: HKQueryAnchor?, limit: Int, resultsHandler: @escaping HKAnchoredObjectHandler) { self.limit = limit; number = anchor?.number ?? 0; handler = resultsHandler; super.init(queryDescriptors) }
  private func send(_ handler: HKAnchoredObjectHandler) {
    do { let found = try anchored(wanted, number, limit); number = found.anchor.number; handler(self, found.added, found.deleted, found.anchor, nil) } catch { handler(self, nil, nil, nil, error) }
  }
  override func first() { send(handler) }
  override var update: (() -> Void)? { updateHandler.map { handler in { [weak self] in self?.send(handler) } } }
}
open class HKStatisticsQuery: HKQuery, @unchecked Sendable {
  let options: HKStatisticsOptions, handler: @Sendable (HKStatisticsQuery, HKStatistics?, (any Error)?) -> Void
  @preconcurrency public init(quantityType: HKQuantityType, quantitySamplePredicate: NSPredicate?, options: HKStatisticsOptions = [], completionHandler: @escaping @Sendable (HKStatisticsQuery, HKStatistics?, (any Error)?) -> Void) {
    check(options, quantityType); self.options = options; handler = completionHandler; super.init([quantityType], quantitySamplePredicate)
  }
  override func first() { do { handler(self, try statistics(types[0] as! HKQuantityType, predicate, options), nil) } catch { handler(self, nil, error) } }
}
private func check(_ options: HKStatisticsOptions, _ type: HKQuantityType) {
  let sum = type.aggregationStyle == .cumulative
  precondition(sum ? options.isDisjoint(with: [.discreteAverage, .discreteMin, .discreteMax]) : !options.contains(.cumulativeSum), "Statistics option is not compatible with \(sum ? "cumulative" : "discrete") data type \(type)")
}
func statistics(_ type: HKQuantityType, _ predicate: NSPredicate?, _ options: HKStatisticsOptions) throws -> HKStatistics {
  let samples = try Database.shared.find(type, predicate).compactMap { $0 as? HKQuantitySample }
  guard !samples.isEmpty else { throw HKError(.errorNoData) }
  return HKStatistics(type, samples.map(\.startDate).min()!, samples.map(\.endDate).max()!, samples, options)
}

open class HKStatisticsCollection: NSObject, @unchecked Sendable {
  let all: [HKStatistics]
  let type: HKQuantityType, options: HKStatisticsOptions, anchor: Date, step: DateComponents
  init(_ type: HKQuantityType, _ predicate: NSPredicate?, _ options: HKStatisticsOptions, _ anchor: Date, _ step: DateComponents) throws {
    self.type = type; self.options = options; self.anchor = anchor; self.step = step
    let samples = try Database.shared.find(type, predicate).compactMap { $0 as? HKQuantitySample }.sorted { $0.startDate < $1.startDate }
    guard let first = samples.first else { all = []; return }
    var buckets: [Int: [HKQuantitySample]] = [:]
    var number = Self.index(of: first.startDate, anchor, step)
    for sample in samples {
      while Self.date(number + 1, anchor, step) <= sample.startDate { number += 1 }
      var bucket = number
      let length = sample.endDate.timeIntervalSince(sample.startDate)
      // A sum that spans several intervals is shared out by time. A measurement counts where it starts.
      guard type.aggregationStyle == .cumulative, length > 0, sample.endDate > Self.date(number + 1, anchor, step) else { buckets[bucket, default: []].append(sample); continue }
      while true {
        let start = max(sample.startDate, Self.date(bucket, anchor, step)), end = min(sample.endDate, Self.date(bucket + 1, anchor, step))
        guard end > start else { break }
        let part = HKQuantitySample(type: type, quantity: HKQuantity(unit: sample.quantity.unit, doubleValue: sample.quantity.value * end.timeIntervalSince(start) / length), start: start, end: end)
        part.sourceRevision = sample.sourceRevision; buckets[bucket, default: []].append(part); bucket += 1
      }
    }
    all = buckets.keys.sorted().map { HKStatistics(type, Self.date($0, anchor, step), Self.date($0 + 1, anchor, step), buckets[$0]!, options) }
  }
  private static func date(_ index: Int, _ anchor: Date, _ step: DateComponents) -> Date {
    func times(_ value: Int?) -> Int? { value.map { $0 * index } }
    var c = DateComponents(); c.year = times(step.year); c.month = times(step.month); c.weekOfYear = times(step.weekOfYear); c.day = times(step.day); c.hour = times(step.hour); c.minute = times(step.minute); c.second = times(step.second)
    return Calendar.current.date(byAdding: c, to: anchor)!
  }
  private static func index(of date: Date, _ anchor: Date, _ step: DateComponents) -> Int {
    let length = Self.date(1, anchor, step).timeIntervalSince(anchor); precondition(length > 0, "intervalComponents must be positive")
    var index = Int((date.timeIntervalSince(anchor) / length).rounded(.down))
    while Self.date(index, anchor, step) > date { index -= 1 }
    while Self.date(index + 1, anchor, step) <= date { index += 1 }
    return index
  }
  open func statistics() -> [HKStatistics] { all }
  open func statistics(for date: Date) -> HKStatistics? { all.first { $0.startDate <= date && date < $0.endDate } }
  open func sources() -> Set<HKSource> { Set(all.flatMap { $0.samples.map(\.source) }) }
  /// Also visits the intervals without samples, with empty statistics.
  open func enumerateStatistics(from start: Date, to end: Date, with block: (HKStatistics, UnsafeMutablePointer<ObjCBool>) -> Void) {
    var stop = ObjCBool(false), index = Self.index(of: start, anchor, step)
    let known = Dictionary(uniqueKeysWithValues: all.map { ($0.startDate, $0) })
    while !stop.boolValue {
      let from = Self.date(index, anchor, step); if from > end { break }
      block(known[from] ?? HKStatistics(type, from, Self.date(index + 1, anchor, step), [], options), &stop); index += 1
    }
  }
}
open class HKStatisticsCollectionQuery: HKQuery, @unchecked Sendable {
  public let anchorDate: Date, options: HKStatisticsOptions, intervalComponents: DateComponents
  open var initialResultsHandler: (@Sendable (HKStatisticsCollectionQuery, HKStatisticsCollection?, (any Error)?) -> Void)?
  open var statisticsUpdateHandler: (@Sendable (HKStatisticsCollectionQuery, HKStatistics?, HKStatisticsCollection?, (any Error)?) -> Void)?
  public init(quantityType: HKQuantityType, quantitySamplePredicate: NSPredicate?, options: HKStatisticsOptions = [], anchorDate: Date, intervalComponents: DateComponents) {
    check(options, quantityType); self.options = options; self.anchorDate = anchorDate; self.intervalComponents = intervalComponents; super.init([quantityType], quantitySamplePredicate)
  }
  private func collect() throws -> HKStatisticsCollection { try HKStatisticsCollection(types[0] as! HKQuantityType, predicate, options, anchorDate, intervalComponents) }
  override func first() { do { initialResultsHandler?(self, try collect(), nil) } catch { initialResultsHandler?(self, nil, error) } }
  override var update: (() -> Void)? {
    statisticsUpdateHandler.map { handler in { [weak self] in guard let self else { return }; do { let all = try collect(); handler(self, all.all.last, all, nil) } catch { handler(self, nil, nil, error) } } }
  }
}

// The queries for async code.
public struct HKSamplePredicate<Sample: HKSample>: @unchecked Sendable {
  let type: HKSampleType, predicate: NSPredicate?
}
extension HKSamplePredicate {
  public static func sample(type: HKSampleType, predicate: NSPredicate? = nil) -> HKSamplePredicate<HKSample> { .init(type: type, predicate: predicate) }
  public static func quantitySample(type: HKQuantityType, predicate: NSPredicate? = nil) -> HKSamplePredicate<HKQuantitySample> { .init(type: type, predicate: predicate) }
  public static func categorySample(type: HKCategoryType, predicate: NSPredicate? = nil) -> HKSamplePredicate<HKCategorySample> { .init(type: type, predicate: predicate) }
  public static func correlation(type: HKCorrelationType, predicate: NSPredicate? = nil) -> HKSamplePredicate<HKCorrelation> { .init(type: type, predicate: predicate) }
  public static func workout(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKWorkout> { .init(type: HKObjectType.workoutType(), predicate: predicate) }
  public static func workoutRoute(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKWorkoutRoute> { .init(type: HKSeriesType.workoutRoute(), predicate: predicate) }
}
/// A sequence that asks again after every change of the types.
public struct HKUpdates<Element: Sendable>: AsyncSequence, Sendable {
  let types: [HKSampleType], make: @Sendable () throws -> Element?
  public func makeAsyncIterator() -> AsyncThrowingStream<Element, any Error>.Iterator {
    AsyncThrowingStream { stream in
      let send: @Sendable () -> Void = { do { if let next = try make() { stream.yield(next) } } catch { stream.finish(throwing: error) } }
      let watcher = Watcher(types, send); stream.onTermination = { _ in HKHealthStore().stop(watcher) }; watcher.start()
    }.makeAsyncIterator()
  }
  final class Watcher: HKQuery, @unchecked Sendable {
    let send: @Sendable () -> Void
    init(_ types: [HKSampleType], _ send: @escaping @Sendable () -> Void) { self.send = send; super.init(types, nil) }
    override func first() { send() }
    override var update: (() -> Void)? { send }
  }
}
public struct HKSampleQueryDescriptor<Sample: HKSample>: @unchecked Sendable {
  public var predicates: [HKSamplePredicate<Sample>], sortDescriptors: [SortDescriptor<Sample>], limit: Int?
  public init(predicates: [HKSamplePredicate<Sample>], sortDescriptors: [SortDescriptor<Sample>], limit: Int? = nil) { self.predicates = predicates; self.sortDescriptors = sortDescriptors; self.limit = limit }
  public func result(for store: HKHealthStore) async throws -> [Sample] {
    var seen = Set<UUID>()
    let all = try predicates.flatMap { try Database.shared.find($0.type, $0.predicate) }.compactMap { $0 as? Sample }.filter { seen.insert($0.uuid).inserted }.sorted(using: sortDescriptors)
    return limit.map { $0 > 0 ? Array(all.prefix($0)) : all } ?? all
  }
}
private final class Place: @unchecked Sendable { var number: Int, first = true; init(_ number: Int) { self.number = number } }
public struct HKAnchoredObjectQueryDescriptor<Sample: HKSample>: @unchecked Sendable {
  public struct Result: @unchecked Sendable { public let addedSamples: [Sample], deletedObjects: [HKDeletedObject], newAnchor: HKQueryAnchor }
  public var predicates: [HKSamplePredicate<Sample>], anchor: HKQueryAnchor?, limit: Int?
  public init(predicates: [HKSamplePredicate<Sample>], anchor: HKQueryAnchor?, limit: Int? = nil) { self.predicates = predicates; self.anchor = anchor; self.limit = limit }
  private func result(after number: Int) throws -> Result {
    let found = try anchored(predicates.map { ($0.type, $0.predicate) }, number, limit ?? 0)
    return Result(addedSamples: found.added.compactMap { $0 as? Sample }, deletedObjects: found.deleted, newAnchor: found.anchor)
  }
  public func result(for store: HKHealthStore) async throws -> Result { try result(after: anchor?.number ?? 0) }
  public func results(for store: HKHealthStore) -> HKUpdates<Result> {
    let place = Place(anchor?.number ?? 0)
    return HKUpdates(types: predicates.map(\.type)) {
      let next = try result(after: place.number); place.number = next.newAnchor.number
      defer { place.first = false }
      return place.first || !next.addedSamples.isEmpty || !next.deletedObjects.isEmpty ? next : nil
    }
  }
}
public struct HKStatisticsQueryDescriptor: @unchecked Sendable {
  public var predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions
  public init(predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions) { check(options, predicate.type as! HKQuantityType); self.predicate = predicate; self.options = options }
  public func result(for store: HKHealthStore) async throws -> HKStatistics? {
    do { return try statistics(predicate.type as! HKQuantityType, predicate.predicate, options) } catch HKError.errorNoData { return nil }
  }
}
public struct HKStatisticsCollectionQueryDescriptor: @unchecked Sendable {
  public struct Result: @unchecked Sendable { public let statisticsCollection: HKStatisticsCollection, updatedStatistics: HKStatistics? }
  public var predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, anchorDate: Date, intervalComponents: DateComponents
  public init(predicate: HKSamplePredicate<HKQuantitySample>, options: HKStatisticsOptions, anchorDate: Date, intervalComponents: DateComponents) {
    check(options, predicate.type as! HKQuantityType); self.predicate = predicate; self.options = options; self.anchorDate = anchorDate; self.intervalComponents = intervalComponents
  }
  private func collect() throws -> HKStatisticsCollection { try HKStatisticsCollection(predicate.type as! HKQuantityType, predicate.predicate, options, anchorDate, intervalComponents) }
  public func result(for store: HKHealthStore) async throws -> HKStatisticsCollection { try collect() }
  public func results(for store: HKHealthStore) -> HKUpdates<Result> { HKUpdates(types: [predicate.type]) { let all = try collect(); return Result(statisticsCollection: all, updatedStatistics: all.all.last) } }
}

public enum HKWorkoutSessionLocationType: Int, Sendable { case unknown = 1, indoor, outdoor }
open class HKWorkoutConfiguration: NSObject, @unchecked Sendable {
  open var activityType = HKWorkoutActivityType.other, locationType = HKWorkoutSessionLocationType.unknown, lapLength: HKQuantity?
}
open class HKWorkoutBuilder: NSObject, @unchecked Sendable {
  public let workoutConfiguration: HKWorkoutConfiguration, device: HKDevice?
  open internal(set) var startDate: Date?, endDate: Date?, metadata: [String: Any] = [:], workoutEvents: [HKWorkoutEvent] = [], workoutActivities: [HKWorkoutActivity] = []
  var samples: [HKSample] = []; private var done = false
  public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration, device: HKDevice?) { workoutConfiguration = configuration; self.device = device }
  func active() throws { if startDate == nil || done { throw HKError(.errorInvalidArgument) } }
  open func beginCollection(at start: Date) async throws { guard startDate == nil else { throw HKError(.errorInvalidArgument) }; startDate = start }
  open func addSamples(_ new: [HKSample]) async throws { try active(); for sample in new { try Database.shared.check(sample.sampleType) }; samples += new }
  open func addWorkoutEvents(_ events: [HKWorkoutEvent]) async throws { try active(); workoutEvents += events }
  open func addMetadata(_ new: [String: Any]) async throws { try active(); metadata.merge(new) { $1 } }
  open func endCollection(at end: Date) async throws { try active(); endDate = end }
  open func discardWorkout() { done = true; samples = [] }
  open func statistics(for type: HKQuantityType) -> HKStatistics? {
    let own = samples.filter { $0.sampleType == type }.compactMap { $0 as? HKQuantitySample }
    guard !own.isEmpty else { return nil }
    return HKStatistics(type, own.map(\.startDate).min()!, own.map(\.endDate).max()!, own, type.aggregationStyle == .cumulative ? [.cumulativeSum, .mostRecent] : [.discreteAverage, .discreteMin, .discreteMax, .mostRecent])
  }
  open func finishWorkout() async throws -> HKWorkout? {
    try active(); guard let startDate, let endDate else { throw HKError(.errorInvalidArgument) }
    let distance = samples.first { ($0.sampleType as? HKQuantityType)?.short.hasPrefix("Distance") == true }?.sampleType as? HKQuantityType
    let workout = HKWorkout(workoutConfiguration.activityType, startDate, endDate, duration: nil, energy: statistics(for: HKQuantityType(.activeEnergyBurned))?.sumQuantity(), distance: distance.flatMap { statistics(for: $0)?.sumQuantity() }, events: workoutEvents.isEmpty ? nil : workoutEvents, device: device, metadata: metadata.isEmpty ? nil : metadata)
    for one in workoutActivities { one.allStatistics = HealthKit.statistics(of: samples.filter { one.contains($0.endDate) }) }
    workout.parts = workoutActivities
    for sample in samples { sample.metadata = (sample.metadata ?? [:]).merging(["_HKWorkout": workout.uuid.uuidString]) { $1 } }
    try Database.shared.save([workout] + samples); done = true
    return workout
  }
  @preconcurrency open func beginCollection(withStart start: Date, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.beginCollection(at: start) } }
  @preconcurrency open func add(_ samples: [HKSample], completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.addSamples(samples) } }
  @preconcurrency open func endCollection(withEnd end: Date, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.endCollection(at: end) } }
  @preconcurrency open func finishWorkout(completion: @escaping @Sendable (HKWorkout?, (any Error)?) -> Void) { Task { do { completion(try await self.finishWorkout(), nil) } catch { completion(nil, error) } } }
  func run(_ completion: @escaping @Sendable (Bool, (any Error)?) -> Void, _ body: @escaping @Sendable () async throws -> Void) { Task { do { try await body(); completion(true, nil) } catch { completion(false, error) } } }
}
