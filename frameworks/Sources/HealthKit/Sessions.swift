import Foundation
import FoundationAdditions

// MARK: Parts of a workout
open class HKWorkoutActivity: NSObject, @unchecked Sendable {
  public internal(set) var uuid = UUID()
  public let workoutConfiguration: HKWorkoutConfiguration, startDate: Date, metadata: [String: Any]?
  open internal(set) var endDate: Date?, workoutEvents: [HKWorkoutEvent] = [], allStatistics: [HKQuantityType: HKStatistics] = [:], extra: [String: Any] = [:]
  public init(workoutConfiguration: HKWorkoutConfiguration, start: Date, end: Date? = nil, metadata: [String: Any]? = nil) { self.workoutConfiguration = workoutConfiguration; startDate = start; endDate = end; self.metadata = metadata }
  open var duration: TimeInterval { working(from: startDate, to: endDate ?? Date(), workoutEvents) }
  open func statistics(for type: HKQuantityType) -> HKStatistics? { allStatistics[type] }
  open var zoneGroupsByType: [HKQuantityType: HKWorkoutZoneGroup]? { nil }
  open func zoneGroup(for type: HKQuantityType) -> HKWorkoutZoneGroup? { nil }
  func contains(_ date: Date) -> Bool { date >= startDate && date <= endDate ?? .distantFuture }
}
/// The time between two dates without the pauses.
func working(from start: Date, to end: Date, _ events: [HKWorkoutEvent]) -> TimeInterval {
  var total = 0.0, since: Date? = start
  for event in events.sorted(by: { $0.dateInterval.start < $1.dateInterval.start }) where event.dateInterval.start <= end {
    let at = max(event.dateInterval.start, start)
    if event.type == .pause, let from = since { total += at.timeIntervalSince(from); since = nil }
    if event.type == .resume, since == nil { since = at }
  }
  return max(0, total + (since.map { end.timeIntervalSince($0) } ?? 0))
}
func statistics(of samples: [HKSample]) -> [HKQuantityType: HKStatistics] {
  var out: [HKQuantityType: HKStatistics] = [:]
  for (type, own) in Dictionary(grouping: samples.compactMap { $0 as? HKQuantitySample }, by: \.quantityType) {
    out[type] = HKStatistics(type, own.map(\.startDate).min()!, own.map(\.endDate).max()!, own, type.aggregationStyle == .cumulative ? [.cumulativeSum, .mostRecent] : [.discreteAverage, .discreteMin, .discreteMax, .mostRecent])
  }
  return out
}
extension HKWorkoutEvent { public var date: Date { dateInterval.start } }
extension HKWorkout {
  /// The samples that were saved with this workout.
  private var own: [HKSample] { let id = uuid.uuidString; return Database.shared.lock.withLock { Database.shared.samples.filter { $0.sample.metadata?["_HKWorkout"] as? String == id }.map(\.sample) } }
  public var allStatistics: [HKQuantityType: HKStatistics] {
    var all = HealthKit.statistics(of: own)
    for type in [HKQuantityType(.activeEnergyBurned), HKQuantityType(.distanceWalkingRunning)] where all[type] == nil && !(type.short.hasPrefix("Distance") && all.keys.contains { $0.short.hasPrefix("Distance") }) { all[type] = statistics(for: type) }
    return all
  }
  /// A workout has at least one part.
  public var workoutActivities: [HKWorkoutActivity] {
    if !parts.isEmpty { return parts }
    let configuration = HKWorkoutConfiguration(); configuration.activityType = workoutActivityType
    let one = HKWorkoutActivity(workoutConfiguration: configuration, start: startDate, end: endDate); one.uuid = uuid; one.workoutEvents = workoutEvents ?? []; one.allStatistics = allStatistics
    return [one]
  }
  private func sum(_ id: HKQuantityTypeIdentifier) -> HKQuantity? { allStatistics[HKQuantityType(id)]?.sumQuantity() }
  public var totalFlightsClimbed: HKQuantity? { flights ?? sum(.flightsClimbed) }
  public var totalSwimmingStrokeCount: HKQuantity? { strokes ?? sum(.swimmingStrokeCount) }
  public var zoneGroupsByType: [HKQuantityType: HKWorkoutZoneGroup]? { nil }
}
extension HKWorkoutBuilder {
  public func elapsedTime(at date: Date) -> TimeInterval { startDate.map { working(from: $0, to: endDate.map { min($0, date) } ?? date, workoutEvents) } ?? 0 }
  public var allStatistics: [HKQuantityType: HKStatistics] { HealthKit.statistics(of: samples) }
  public func zoneGroup(for type: HKQuantityType) -> HKWorkoutZoneGroup? { nil }
  public func addWorkoutActivity(_ activity: HKWorkoutActivity) async throws { try active(); workoutActivities.append(activity) }
  public func updateActivity(uuid: UUID, adding metadata: [String: Any]) async throws { try part(uuid).extra.merge(metadata) { $1 } }
  public func updateActivity(uuid: UUID, end: Date) async throws { let one = try part(uuid); guard end >= one.startDate else { throw HKError(.errorInvalidArgument) }; one.endDate = end }
  private func part(_ id: UUID) throws -> HKWorkoutActivity { try active(); guard let one = workoutActivities.first(where: { $0.uuid == id }) else { throw HKError(.errorInvalidArgument) }; return one }
  @preconcurrency public func addMetadata(_ new: [String: Any], completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { let box = Box(new); run(completion) { try await self.addMetadata(box.value) } }
  @preconcurrency public func addWorkoutEvents(_ events: [HKWorkoutEvent], completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.addWorkoutEvents(events) } }
  @preconcurrency public func addWorkoutActivity(_ activity: HKWorkoutActivity, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.addWorkoutActivity(activity) } }
  @preconcurrency public func updateActivity(uuid: UUID, adding metadata: [String: Any], completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { let box = Box(metadata); run(completion) { try await self.updateActivity(uuid: uuid, adding: box.value) } }
  @preconcurrency public func updateActivity(uuid: UUID, end: Date, completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { run(completion) { try await self.updateActivity(uuid: uuid, end: end) } }
  public func setCustomZoneConfiguration(_ configuration: HKWorkoutZoneConfiguration?, for type: HKQuantityType) async throws { throw _unavailable() }
  public func zoneConfiguration(for type: HKQuantityType) async throws -> HKWorkoutZoneConfiguration? { nil }
}
private struct Box<T>: @unchecked Sendable { let value: T; init(_ value: T) { self.value = value } }

// MARK: Live workouts
/// The states and events of a workout on this device. There is no watch, so nothing is mirrored.
open class HKWorkoutSession: NSObject, @unchecked Sendable {
  private static let lock = NSRecursiveLock(); nonisolated(unsafe) private static weak var current: HKWorkoutSession?
  open weak var delegate: (any HKWorkoutSessionDelegate)?
  public let workoutConfiguration: HKWorkoutConfiguration, type = HKWorkoutSessionType.primary
  open private(set) var state = HKWorkoutSessionState.notStarted, startDate: Date?, endDate: Date?, currentActivity: HKWorkoutActivity
  open var activityType: HKWorkoutActivityType { workoutConfiguration.activityType }
  open var locationType: HKWorkoutSessionLocationType { workoutConfiguration.locationType }
  private let store: HKHealthStore, queue = DispatchQueue(label: "HKWorkoutSession"); private var builder: HKLiveWorkoutBuilder?
  public init(healthStore: HKHealthStore, configuration: HKWorkoutConfiguration) throws {
    store = healthStore; workoutConfiguration = configuration; currentActivity = HKWorkoutActivity(workoutConfiguration: configuration, start: Date())
  }
  public convenience init(configuration: HKWorkoutConfiguration) throws { try self.init(healthStore: HKHealthStore(), configuration: configuration) }
  public convenience init(activityType: HKWorkoutActivityType, locationType: HKWorkoutSessionLocationType) {
    let c = HKWorkoutConfiguration(); c.activityType = activityType; c.locationType = locationType; try! self.init(healthStore: HKHealthStore(), configuration: c)
  }
  open func associatedWorkoutBuilder() -> HKLiveWorkoutBuilder {
    Self.lock.withLock {
      if let builder { return builder }
      let new = HKLiveWorkoutBuilder(healthStore: store, configuration: workoutConfiguration, device: .local()); new.workoutSession = self; builder = new; return new
    }
  }
  private func tell(_ body: @escaping (HKWorkoutSessionDelegate) -> Void) { queue.async { [weak self] in if let to = self?.delegate { body(to) } } }
  private func go(_ new: HKWorkoutSessionState, from allowed: Set<HKWorkoutSessionState>, _ date: Date) -> Bool {
    Self.lock.withLock {
      guard allowed.contains(state) else { tell { delegate in delegate.workoutSession(self, didFailWithError: HKError(.errorInvalidArgument)) }; return false }
      let old = state; state = new; tell { delegate in delegate.workoutSession(self, didChangeTo: new, from: old, date: date) }; return true
    }
  }
  private func event(_ type: HKWorkoutEventType) {
    let one = HKWorkoutEvent(type: type, dateInterval: DateInterval(start: Date(), duration: 0), metadata: nil)
    tell { delegate in delegate.workoutSession(self, didGenerate: one) }; currentActivity.workoutEvents.append(one); builder?.collect(one)
  }
  open func prepare() { _ = go(.prepared, from: [.notStarted], Date()) }
  /// A second workout ends the first one, as on a watch.
  open func startActivity(with date: Date? = nil) {
    let date = date ?? Date(), other = Self.lock.withLock { () -> HKWorkoutSession? in let was = Self.current; Self.current = self; return was === self ? nil : was }
    guard go(.running, from: [.notStarted, .prepared], date) else { return }
    if let other, other.state != .ended { other.tell { delegate in delegate.workoutSession(other, didFailWithError: HKError(.errorAnotherWorkoutSessionStarted)) }; other.end() }
    startDate = date; currentActivity = HKWorkoutActivity(workoutConfiguration: workoutConfiguration, start: date); builder?.watch()
  }
  open func pause() { if go(.paused, from: [.running], Date()) { event(.pause) } }
  open func resume() { if go(.running, from: [.paused], Date()) { event(.resume); builder?.watch() } }
  open func stopActivity(with date: Date? = nil) { let date = date ?? Date(); if go(.stopped, from: [.running, .paused], date) { endDate = date; currentActivity.endDate = date } }
  open func end() {
    if state == .ended { return }
    if endDate == nil { endDate = Date(); currentActivity.endDate = endDate }
    _ = go(.ended, from: [.notStarted, .prepared, .running, .paused, .stopped], endDate!)
  }
  open func beginNewActivity(configuration: HKWorkoutConfiguration, date: Date, metadata: [String: Any]? = nil) {
    guard state == .running else { return }
    if currentActivity.endDate == nil { endCurrentActivity(on: date) }
    let new = HKWorkoutActivity(workoutConfiguration: configuration, start: date, metadata: metadata); currentActivity = new
    tell { delegate in delegate.workoutSession(self, didBeginActivityWith: configuration, date: date) }; builder?.began(new)
  }
  open func endCurrentActivity(on date: Date) {
    guard state == .running || state == .paused, currentActivity.endDate == nil else { return }
    let old = currentActivity; old.endDate = date; tell { delegate in delegate.workoutSession(self, didEndActivityWith: old.workoutConfiguration, date: date) }; builder?.ended(old)
  }
  open func startMirroringToCompanionDevice() async throws { throw HKError(.errorHealthDataUnavailable) }
  open func stopMirroringToCompanionDevice() async throws { throw HKError(.errorHealthDataUnavailable) }
  open func sendToRemoteWorkoutSession(data: Data) async throws { throw HKError(.errorHealthDataUnavailable) }
  open func startMirroringToCompanionDevice(completion: @escaping (Bool, (any Error)?) -> Void) { completion(false, HKError(.errorHealthDataUnavailable)) }
  open func stopMirroringToCompanionDevice(completion: @escaping (Bool, (any Error)?) -> Void) { completion(false, HKError(.errorHealthDataUnavailable)) }
  open func sendToRemoteWorkoutSession(data: Data, completion: @escaping (Bool, (any Error)?) -> Void) { completion(false, HKError(.errorHealthDataUnavailable)) }
}
open class HKLiveWorkoutDataSource: NSObject, @unchecked Sendable {
  open private(set) var typesToCollect: Set<HKQuantityType> = []
  public init(healthStore: HKHealthStore, workoutConfiguration: HKWorkoutConfiguration? = nil) {
    guard let c = workoutConfiguration else { return }
    typesToCollect = [HKQuantityType(.heartRate), HKQuantityType(.activeEnergyBurned), HKQuantityType(.basalEnergyBurned)]
    switch c.activityType {
    case .running, .walking, .hiking: if c.locationType != .indoor || c.activityType != .hiking { typesToCollect.insert(HKQuantityType(.distanceWalkingRunning)) }
    case .cycling: if c.locationType != .indoor { typesToCollect.insert(HKQuantityType(.distanceCycling)) }
    case .swimming: typesToCollect.formUnion([HKQuantityType(.distanceSwimming), HKQuantityType(.swimmingStrokeCount)])
    default: break
    }
  }
  open func enableCollection(for type: HKQuantityType, predicate: NSPredicate? = nil) { typesToCollect.insert(type) }
  open func disableCollection(for type: HKQuantityType) { typesToCollect.remove(type) }
}
/// While its session runs, it adds made-up but plausible samples every second, because there is no sensor. Apple's simulator does so too.
open class HKLiveWorkoutBuilder: HKWorkoutBuilder, @unchecked Sendable {
  open var dataSource: HKLiveWorkoutDataSource?, shouldCollectWorkoutEvents = true
  open internal(set) weak var workoutSession: HKWorkoutSession?
  open weak var delegate: (any HKLiveWorkoutBuilderDelegate)?
  open var currentWorkoutActivity: HKWorkoutActivity? { workoutSession?.currentActivity }
  open var elapsedTime: TimeInterval { elapsedTime(at: Date()) }
  private let queue = DispatchQueue(label: "HKLiveWorkoutBuilder"); private var timer: DispatchSourceTimer?, last = Date()
  private func tell(_ body: @escaping (HKLiveWorkoutBuilderDelegate) -> Void) { queue.async { [weak self] in if let to = self?.delegate { body(to) } } }
  open override func beginCollection(at start: Date) async throws { try await super.beginCollection(at: start); watch() }
  open override func endCollection(at end: Date) async throws { timer?.cancel(); timer = nil; try await super.endCollection(at: end) }
  func collect(_ event: HKWorkoutEvent) { if shouldCollectWorkoutEvents, startDate != nil, endDate == nil { workoutEvents.append(event); tell { delegate in delegate.workoutBuilderDidCollectEvent(self) } } }
  func began(_ activity: HKWorkoutActivity) { workoutActivities.append(activity); tell { delegate in delegate.workoutBuilder(self, didBegin: activity) } }
  func ended(_ activity: HKWorkoutActivity) { if !workoutActivities.contains(activity) { workoutActivities.append(activity) }; tell { delegate in delegate.workoutBuilder(self, didEnd: activity) } }
  func watch() {
    last = Date(); guard timer == nil, startDate != nil, endDate == nil else { return }
    let new = DispatchSource.makeTimerSource(queue: queue); new.schedule(deadline: .now() + 1, repeating: 1)
    new.setEventHandler { [weak self] in self?.tick() }; timer = new; new.resume()
  }
  private func tick() {
    guard let session = workoutSession, session.state == .running, let types = dataSource?.typesToCollect, !types.isEmpty else { last = Date(); return }
    let now = Date(), seconds = now.timeIntervalSince(last), from = last; last = now
    let effort = min(1, elapsedTime / 300), new = types.compactMap { type -> HKQuantitySample? in
      let quantity: HKQuantity
      switch type.short {
      case "HeartRate": quantity = HKQuantity(unit: HKUnit(from: "count/min"), doubleValue: (95 + 45 * effort + 4 * sin(now.timeIntervalSince1970 / 7)).rounded())
      case "ActiveEnergyBurned": quantity = HKQuantity(unit: .kilocalorie(), doubleValue: 0.16 * seconds)
      case "BasalEnergyBurned": quantity = HKQuantity(unit: .kilocalorie(), doubleValue: 0.02 * seconds)
      case "DistanceWalkingRunning": quantity = HKQuantity(unit: .meter(), doubleValue: (session.activityType == .running ? 2.8 : 1.4) * seconds)
      case "DistanceCycling": quantity = HKQuantity(unit: .meter(), doubleValue: 6 * seconds)
      case "DistanceSwimming": quantity = HKQuantity(unit: .meter(), doubleValue: 0.9 * seconds)
      case "SwimmingStrokeCount": quantity = HKQuantity(unit: .count(), doubleValue: 0.5 * seconds)
      case "StepCount": quantity = HKQuantity(unit: .count(), doubleValue: 2 * seconds)
      default: return nil
      }
      return HKQuantitySample(type: type, quantity: quantity, start: type.aggregationStyle == .cumulative ? from : now, end: now, device: .local(), metadata: nil)
    }
    // What the person didn't allow isn't collected.
    let allowed = new.filter { (try? Database.shared.check($0.sampleType)) != nil }; if allowed.isEmpty { return }
    samples += allowed; let kinds = Set(allowed.map(\.sampleType)); delegate?.workoutBuilder(self, didCollectDataOf: kinds)
  }
}

// MARK: Samples with several values
open class HKCumulativeQuantitySample: HKQuantitySample, @unchecked Sendable { open var sumQuantity: HKQuantity { quantity } }
open class HKCumulativeQuantitySeriesSample: HKCumulativeQuantitySample, @unchecked Sendable { open var sum: HKQuantity { quantity } }
open class HKDiscreteQuantitySample: HKQuantitySample, @unchecked Sendable {
  open var averageQuantity: HKQuantity { quantity }
  open var minimumQuantity: HKQuantity { quantity }
  open var maximumQuantity: HKQuantity { quantity }
  open var mostRecentQuantity: HKQuantity { quantity }
  open var mostRecentQuantityDateInterval: DateInterval { DateInterval(start: startDate, end: endDate) }
}
/// Each value becomes a sample of its own when the series is finished.
open class HKQuantitySeriesSampleBuilder: NSObject, @unchecked Sendable {
  public let quantityType: HKQuantityType, startDate: Date, device: HKDevice?
  private var values: [(HKQuantity, DateInterval)] = [], done = false
  public init(healthStore: HKHealthStore, quantityType: HKQuantityType, startDate: Date, device: HKDevice?) { self.quantityType = quantityType; self.startDate = startDate; self.device = device }
  open func insert(_ quantity: HKQuantity, at date: Date) throws { try insert(quantity, for: DateInterval(start: date, duration: 0)) }
  open func insert(_ quantity: HKQuantity, for interval: DateInterval) throws {
    guard !done, interval.start >= startDate, quantityType.is(compatibleWith: quantity.unit) else { throw HKError(.errorInvalidArgument) }
    values.append((quantity, interval))
  }
  open func discard() { done = true; values = [] }
  private func make(_ metadata: [String: Any]?) throws -> [HKQuantitySample] {
    guard !done, !values.isEmpty else { throw HKError(.errorInvalidArgument) }
    let made = values.sorted { $0.1.start < $1.1.start }.map { HKQuantitySample(type: quantityType, quantity: $0.0, start: $0.1.start, end: $0.1.end, device: device, metadata: metadata) }
    try Database.shared.save(made); done = true; return made
  }
  open func finishSeries(metadata: [String: Any]? = nil, endDate: Date? = nil) async throws -> [HKQuantitySample] { try make(metadata) }
  open func finishSeries(metadata: [String: Any]? = nil, endDate: Date? = nil, completion: @escaping ([HKQuantitySample]?, (any Error)?) -> Void) {
    do { completion(try make(metadata), nil) } catch { completion(nil, error) }
  }
}

// MARK: Queries
open class HKCorrelationQuery: HKQuery, @unchecked Sendable {
  public let correlationType: HKCorrelationType, samplePredicates: [HKSampleType: NSPredicate]?
  let handler: (HKCorrelationQuery, [HKCorrelation]?, (any Error)?) -> Void
  public init(type: HKCorrelationType, predicate: NSPredicate? = nil, samplePredicates: [HKSampleType: NSPredicate]? = nil, completion: @escaping (HKCorrelationQuery, [HKCorrelation]?, (any Error)?) -> Void) {
    correlationType = type; self.samplePredicates = samplePredicates; handler = completion; super.init([type], predicate)
  }
  override func first() {
    do {
      handler(self, try found().compactMap { $0 as? HKCorrelation }.filter { one in (samplePredicates ?? [:]).allSatisfy { type, test in one.objects.contains { $0.sampleType == type && test.evaluate(with: $0) } } }, nil)
    } catch { handler(self, nil, error) }
  }
}
/// One value for each sample, because samples here hold one.
open class HKQuantitySeriesSampleQuery: HKQuery, @unchecked Sendable {
  open var includeSample = false, orderByQuantitySampleStartDate = false
  let handler: (HKQuantitySeriesSampleQuery, HKQuantity?, DateInterval?, HKQuantitySample?, Bool, (any Error)?) -> Void, only: HKQuantitySample?
  public init(quantityType: HKQuantityType, predicate: NSPredicate? = nil, quantityHandler: @escaping (HKQuantitySeriesSampleQuery, HKQuantity?, DateInterval?, HKQuantitySample?, Bool, (any Error)?) -> Void) { handler = quantityHandler; only = nil; super.init([quantityType], predicate) }
  public init(sample: HKQuantitySample, quantityHandler: @escaping (HKQuantitySeriesSampleQuery, HKQuantity?, Date?, Bool, (any Error)?) -> Void) { handler = { quantityHandler($0, $1, $2?.start, $4, $5) }; only = sample; super.init([sample.quantityType], nil) }
  override func first() {
    do {
      let all = try only.map { [$0] } ?? found().compactMap { $0 as? HKQuantitySample }.sorted { $0.startDate < $1.startDate }
      if all.isEmpty { handler(self, nil, nil, nil, true, nil) }
      for (i, one) in all.enumerated() { handler(self, one.quantity, DateInterval(start: one.startDate, end: one.endDate), includeSample ? one : nil, i == all.count - 1, nil) }
    } catch { handler(self, nil, nil, nil, true, error) }
  }
}
open class HKElectrocardiogramQuery: HKQuery, @unchecked Sendable {
  let handler: (HKElectrocardiogramQuery) -> Void
  public init(_ electrocardiogram: HKElectrocardiogram, dataHandler: @escaping (HKElectrocardiogramQuery, HKElectrocardiogramQuery.Result) -> Void) { handler = { dataHandler($0, .done) }; super.init([HKObjectType.electrocardiogramType()], nil) }
  public init(electrocardiogram: HKElectrocardiogram, dataHandler: @escaping (HKElectrocardiogramQuery, HKElectrocardiogram.VoltageMeasurement?, Bool, (any Error)?) -> Void) { handler = { dataHandler($0, nil, true, nil) }; super.init([HKObjectType.electrocardiogramType()], nil) }
  override func first() { handler(self) }
}
public struct HKElectrocardiogramQueryDescriptor: Sendable {
  public let electrocardiogram: HKElectrocardiogram
  public init(_ electrocardiogram: HKElectrocardiogram) { self.electrocardiogram = electrocardiogram }
  public func results(for store: HKHealthStore) -> Results { Results() }
}
open class HKUserAnnotatedMedicationQuery: HKQuery, @unchecked Sendable {
  let handler: (HKUserAnnotatedMedicationQuery, HKUserAnnotatedMedication?, Bool, (any Error)?) -> Void
  public init(predicate: NSPredicate? = nil, limit: Int, resultsHandler: @escaping (HKUserAnnotatedMedicationQuery, HKUserAnnotatedMedication?, Bool, (any Error)?) -> Void) { handler = resultsHandler; super.init([], predicate) }
  override func first() { handler(self, nil, true, nil) }
}
open class HKVerifiableClinicalRecord: HKSample, @unchecked Sendable {
  open var subject: HKVerifiableClinicalRecordSubject { HKVerifiableClinicalRecordSubject() }
  open var issuerIdentifier: String { "" }
  open var issuedDate: Date { startDate }
  open var relevantDate: Date { startDate }
  open var expirationDate: Date? { nil }
  open var recordTypes: [String] { [] }
  open var sourceType: HKVerifiableClinicalRecordSourceType? { nil }
  open var itemNames: [String] { [] }
  open var dataRepresentation: Data { Data() }
  open var jwsRepresentation: Data { Data() }
}
/// The person has no records to choose from.
open class HKVerifiableClinicalRecordQuery: HKQuery, @unchecked Sendable {
  public let recordTypes: [String], sourceTypes: [HKVerifiableClinicalRecordSourceType]
  let handler: (HKVerifiableClinicalRecordQuery, [HKVerifiableClinicalRecord]?, (any Error)?) -> Void
  public init(recordTypes: [String], sourceTypes: [HKVerifiableClinicalRecordSourceType], predicate: NSPredicate? = nil, resultsHandler: @escaping (HKVerifiableClinicalRecordQuery, [HKVerifiableClinicalRecord]?, (any Error)?) -> Void) {
    self.recordTypes = recordTypes; self.sourceTypes = sourceTypes; handler = resultsHandler; super.init([], predicate)
  }
  public convenience init(recordTypes: [String], predicate: NSPredicate? = nil, resultsHandler: @escaping (HKVerifiableClinicalRecordQuery, [HKVerifiableClinicalRecord]?, (any Error)?) -> Void) { self.init(recordTypes: recordTypes, sourceTypes: [.smartHealthCard], predicate: predicate, resultsHandler: resultsHandler) }
  override func first() { handler(self, [], nil) }
}
open class HKWorkoutEffortRelationship: NSObject, @unchecked Sendable {
  public let workout: HKWorkout, activity: HKWorkoutActivity?, samples: [HKSample]?
  init(_ workout: HKWorkout, _ samples: [HKSample]) { self.workout = workout; activity = nil; self.samples = samples }
}
let effortKey = "_HKEffortOf"
/// Workouts with the effort scores that were related to them.
open class HKWorkoutEffortRelationshipQuery: HKQuery, @unchecked Sendable {
  let handler: (HKWorkoutEffortRelationshipQuery, [HKWorkoutEffortRelationship]?, HKQueryAnchor?, (any Error)?) -> Void
  public init(predicate: NSPredicate? = nil, anchor: HKQueryAnchor? = nil, options: HKWorkoutEffortRelationshipQueryOptions, resultsHandler: @escaping (HKWorkoutEffortRelationshipQuery, [HKWorkoutEffortRelationship]?, HKQueryAnchor?, (any Error)?) -> Void) { handler = resultsHandler; super.init([HKObjectType.workoutType()], predicate) }
  override func first() {
    do {
      let all = Database.shared.lock.withLock { Database.shared.samples.map(\.sample) }
      handler(self, try found().compactMap { $0 as? HKWorkout }.map { w in HKWorkoutEffortRelationship(w, all.filter { $0.metadata?[effortKey] as? String == w.uuid.uuidString }) }, HKQueryAnchor(Database.shared.last), nil)
    } catch { handler(self, nil, nil, error) }
  }
}

// MARK: Predicates
private func test<T>(_ type: T.Type, _ body: @escaping (T) -> Bool) -> NSPredicate { NSPredicate { object, _ in (object as? T).map(body) ?? false } }
extension HKQuery {
  public static func predicateForStatesOfMind(with label: HKStateOfMind.Label) -> NSPredicate { test(HKStateOfMind.self) { $0.labels.contains(label) } }
  public static func predicateForStatesOfMind(with kind: HKStateOfMind.Kind) -> NSPredicate { test(HKStateOfMind.self) { $0.kind == kind } }
  public static func predicateForStatesOfMind(with association: HKStateOfMind.Association) -> NSPredicate { test(HKStateOfMind.self) { $0.associations.contains(association) } }
  public static func predicateForElectrocardiograms(classification: HKElectrocardiogram.Classification) -> NSPredicate { test(HKElectrocardiogram.self) { $0.classification == classification } }
  public static func predicateForElectrocardiograms(symptomsStatus: HKElectrocardiogram.SymptomsStatus) -> NSPredicate { test(HKElectrocardiogram.self) { $0.symptomsStatus == symptomsStatus } }
  public static func predicateForWorkouts(activityPredicate: NSPredicate) -> NSPredicate { test(HKWorkout.self) { $0.workoutActivities.contains { activityPredicate.evaluate(with: $0) } } }
  public static func predicateForWorkoutActivities(workoutActivityType: HKWorkoutActivityType) -> NSPredicate { test(HKWorkoutActivity.self) { $0.workoutConfiguration.activityType == workoutActivityType } }
  public static func predicateForWorkoutActivities(start: Date? = nil, end: Date? = nil, options: HKQueryOptions = []) -> NSPredicate {
    test(HKWorkoutActivity.self) { one in
      let last = one.endDate ?? .distantFuture
      if let start, options.contains(.strictStartDate) ? one.startDate < start : last < start { return false }
      if let end, options.contains(.strictEndDate) ? last > end : one.startDate >= end { return false }
      return true
    }
  }
  public static func predicateForObjectsWithNoCorrelation() -> NSPredicate {
    NSPredicate { object, _ in
      guard let one = object as? HKSample else { return false }
      return !Database.shared.lock.withLock { Database.shared.samples.contains { ($0.sample as? HKCorrelation)?.objects.contains(one) ?? false } }
    }
  }
  public static func predicateForObjects(withDeviceProperty key: String, allowedValues: Set<String>) -> NSPredicate {
    test(HKObject.self) { one in
      guard let d = one.device else { return false }
      let all = [HKDevicePropertyKeyName: d.name, HKDevicePropertyKeyManufacturer: d.manufacturer, HKDevicePropertyKeyModel: d.model, HKDevicePropertyKeyHardwareVersion: d.hardwareVersion, HKDevicePropertyKeyFirmwareVersion: d.firmwareVersion,
        HKDevicePropertyKeySoftwareVersion: d.softwareVersion, HKDevicePropertyKeyLocalIdentifier: d.localIdentifier, HKDevicePropertyKeyUDIDeviceIdentifier: d.udiDeviceIdentifier]
      return (all[key] ?? nil).map(allowedValues.contains) ?? false
    }
  }
}
extension HKSamplePredicate {
  public var nsPredicate: NSPredicate? { predicate }
  public var sampleType: HKSampleType { type }
  public static func stateOfMind(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKStateOfMind> { .init(type: HKObjectType.stateOfMindType(), predicate: predicate) }
  public static func electrocardiogram(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKElectrocardiogram> { .init(type: HKObjectType.electrocardiogramType(), predicate: predicate) }
  public static func audiogram(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKAudiogramSample> { .init(type: HKObjectType.audiogramSampleType(), predicate: predicate) }
  public static func visionPrescription(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKVisionPrescription> { .init(type: HKObjectType.visionPrescriptionType(), predicate: predicate) }
  public static func heartbeatSeries(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKHeartbeatSeriesSample> { .init(type: HKSeriesType.heartbeat(), predicate: predicate) }
  public static func clinicalRecord(type: HKClinicalType, predicate: NSPredicate? = nil) -> HKSamplePredicate<HKClinicalRecord> { .init(type: type, predicate: predicate) }
  public static func medicationDoseEvent(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKMedicationDoseEvent> { .init(type: HKObjectType.medicationDoseEventType(), predicate: predicate) }
  public static func gad7Assessment(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKGAD7Assessment> { .init(type: HKScoredAssessmentType(.GAD7), predicate: predicate) }
  public static func phq9Assessment(_ predicate: NSPredicate? = nil) -> HKSamplePredicate<HKPHQ9Assessment> { .init(type: HKScoredAssessmentType(.PHQ9), predicate: predicate) }
}
