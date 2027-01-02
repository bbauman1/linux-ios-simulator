import Foundation
import FoundationAdditions
import CoreLocation

// MARK: Who the person is
/// The person's characteristics come from SIM_HEALTH_PROFILE, such as "born=1990-05-04,sex=female,blood=O+,skin=2,wheelchair=no". What isn't given isn't set.
enum Profile {
  static func value(_ key: String) -> String? {
    ProcessInfo.processInfo.environment["SIM_HEALTH_PROFILE"]?.split(separator: ",").lazy.map { $0.split(separator: "=", maxSplits: 1).map { $0.trimmingCharacters(in: .whitespaces) } }.first { $0.count == 2 && $0[0] == key }?[1]
  }
  static func allowed(_ type: HKCharacteristicTypeIdentifier) throws {
    let database = Database.shared; guard database.lock.withLock({ database.read.contains(type.rawValue) }) else { throw HKError(.errorAuthorizationNotDetermined) }
  }
  static var born: DateComponents? {
    let parts = value("born")?.split(separator: "-").compactMap { Int($0) } ?? []; guard parts.count == 3 else { return nil }
    return DateComponents(calendar: Calendar(identifier: .gregorian), year: parts[0], month: parts[1], day: parts[2])
  }
}
open class HKBiologicalSexObject: NSObject, @unchecked Sendable { open var biologicalSex: HKBiologicalSex { switch Profile.value("sex") { case "female": .female; case "male": .male; case "other": .other; default: .notSet } } }
open class HKBloodTypeObject: NSObject, @unchecked Sendable {
  open var bloodType: HKBloodType { (["A+", "A-", "B+", "B-", "AB+", "AB-", "O+", "O-"].firstIndex(of: Profile.value("blood")?.uppercased() ?? "")).flatMap { HKBloodType(rawValue: $0 + 1) } ?? .notSet }
}
open class HKFitzpatrickSkinTypeObject: NSObject, @unchecked Sendable { open var skinType: HKFitzpatrickSkinType { Profile.value("skin").flatMap { Int($0) }.flatMap { HKFitzpatrickSkinType(rawValue: $0) } ?? .notSet } }
open class HKWheelchairUseObject: NSObject, @unchecked Sendable { open var wheelchairUse: HKWheelchairUse { switch Profile.value("wheelchair") { case "yes": .yes; case "no": .no; default: .notSet } } }
public enum HKActivityMoveMode: Int, Sendable { case activeEnergy = 1, appleMoveTime }
open class HKActivityMoveModeObject: NSObject, @unchecked Sendable { open var activityMoveMode: HKActivityMoveMode { .activeEnergy } }
extension HKHealthStore {
  public func biologicalSex() throws -> HKBiologicalSexObject { try Profile.allowed(.biologicalSex); return HKBiologicalSexObject() }
  public func bloodType() throws -> HKBloodTypeObject { try Profile.allowed(.bloodType); return HKBloodTypeObject() }
  public func fitzpatrickSkinType() throws -> HKFitzpatrickSkinTypeObject { try Profile.allowed(.fitzpatrickSkinType); return HKFitzpatrickSkinTypeObject() }
  public func wheelchairUse() throws -> HKWheelchairUseObject { try Profile.allowed(.wheelchairUse); return HKWheelchairUseObject() }
  public func activityMoveMode() throws -> HKActivityMoveModeObject { try Profile.allowed(.activityMoveMode); return HKActivityMoveModeObject() }
  public func dateOfBirthComponents() throws -> DateComponents { try Profile.allowed(.dateOfBirth); guard let born = Profile.born else { throw HKError(.errorNoData) }; return born }
  @available(*, deprecated) public func dateOfBirth() throws -> Date { try dateOfBirthComponents().date! }

  public func splitTotalEnergy(_ total: HKQuantity, start: Date, end: Date) async throws -> (HKQuantity, HKQuantity) {
    var out: (HKQuantity, HKQuantity)?, problem: (any Error)?; splitTotalEnergy(total, start: start, end: end) { if let a = $0, let b = $1 { out = (a, b) }; problem = $2 }
    guard let out else { throw problem ?? HKError(.unknownError) }; return out
  }
  /// Resting energy is what a person of average size burns in that time (about 1,700 kcal a day); the rest was active.
  public func splitTotalEnergy(_ total: HKQuantity, start: Date, end: Date, resultsHandler: @escaping (HKQuantity?, HKQuantity?, (any Error)?) -> Void) {
    guard total.is(compatibleWith: .kilocalorie()), end >= start else { return resultsHandler(nil, nil, HKError(.errorInvalidArgument)) }
    let all = total.doubleValue(for: .kilocalorie()), resting = min(all, 1700 * end.timeIntervalSince(start) / 86400)
    resultsHandler(HKQuantity(unit: .kilocalorie(), doubleValue: resting), HKQuantity(unit: .kilocalorie(), doubleValue: all - resting), nil)
  }
}

// MARK: Activity rings
/// One day's rings, added up from the samples of the store.
open class HKActivitySummary: NSObject, @unchecked Sendable {
  open var activityMoveMode = HKActivityMoveMode.activeEnergy
  open var activeEnergyBurned = HKQuantity(unit: .kilocalorie(), doubleValue: 0), activeEnergyBurnedGoal = HKQuantity(unit: .kilocalorie(), doubleValue: 0)
  open var appleMoveTime = HKQuantity(unit: .minute(), doubleValue: 0), appleMoveTimeGoal = HKQuantity(unit: .minute(), doubleValue: 0)
  open var appleExerciseTime = HKQuantity(unit: .minute(), doubleValue: 0), exerciseTimeGoal: HKQuantity?
  open var appleStandHours = HKQuantity(unit: .count(), doubleValue: 0), standHoursGoal: HKQuantity?
  open var isPaused = false
  open var appleExerciseTimeGoal: HKQuantity { get { exerciseTimeGoal ?? HKQuantity(unit: .minute(), doubleValue: 0) } set { exerciseTimeGoal = newValue } }
  open var appleStandHoursGoal: HKQuantity { get { standHoursGoal ?? HKQuantity(unit: .count(), doubleValue: 0) } set { standHoursGoal = newValue } }
  var day: DateComponents?
  open func dateComponents(for calendar: Calendar) -> DateComponents {
    guard let day, let date = Calendar(identifier: .gregorian).date(from: day) else { return DateComponents() }
    var out = calendar.dateComponents([.era, .year, .month, .day], from: date); out.calendar = calendar; return out
  }
  fileprivate static func number(_ day: DateComponents) -> Int? {
    var day = day; if day.calendar != nil, let date = day.date { day = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day], from: date) }
    guard let y = day.year, let m = day.month, let d = day.day else { return nil }; return y * 10000 + m * 100 + d
  }
  /// The goals a new iPhone starts with: 30 minutes, 12 hours, and a move goal of 500 kcal.
  static func all(_ predicate: NSPredicate?) throws -> [HKActivitySummary] {
    let database = Database.shared, calendar = Calendar(identifier: .gregorian)
    let samples: [HKSample] = try database.lock.withLock {
      guard database.read.contains(HKObjectType.activitySummaryType().identifier) else { throw HKError(.errorAuthorizationNotDetermined) }
      return database.samples.map(\.sample)
    }
    var days: [Int: HKActivitySummary] = [:]
    for sample in samples {
      let parts = calendar.dateComponents([.year, .month, .day], from: sample.startDate), key = number(parts)!
      func day() -> HKActivitySummary {
        if let it = days[key] { return it }
        let it = HKActivitySummary(); it.day = parts; it.activeEnergyBurnedGoal = HKQuantity(unit: .kilocalorie(), doubleValue: 500)
        it.exerciseTimeGoal = HKQuantity(unit: .minute(), doubleValue: 30); it.standHoursGoal = HKQuantity(unit: .count(), doubleValue: 12); days[key] = it; return it
      }
      func more(_ old: HKQuantity, _ unit: HKUnit, _ value: Double) -> HKQuantity { HKQuantity(unit: unit, doubleValue: old.doubleValue(for: unit) + value) }
      if let it = sample as? HKQuantitySample {
        switch it.quantityType.identifier {
        case HKQuantityTypeIdentifier.activeEnergyBurned.rawValue: day().activeEnergyBurned = more(day().activeEnergyBurned, .kilocalorie(), it.quantity.doubleValue(for: .kilocalorie()))
        case HKQuantityTypeIdentifier.appleExerciseTime.rawValue: day().appleExerciseTime = more(day().appleExerciseTime, .minute(), it.quantity.doubleValue(for: .minute()))
        case HKQuantityTypeIdentifier.appleMoveTime.rawValue: day().appleMoveTime = more(day().appleMoveTime, .minute(), it.quantity.doubleValue(for: .minute()))
        default: break
        }
      } else if let it = sample as? HKCategorySample, it.sampleType == HKCategoryType(.appleStandHour), it.value == HKCategoryValueAppleStandHour.stood.rawValue { day().appleStandHours = more(day().appleStandHours, .count(), 1) }
    }
    return days.sorted { $0.key < $1.key }.map(\.value).filter { predicate?.evaluate(with: $0) ?? true }
  }
  static let sources: [HKSampleType] = [HKQuantityType(.activeEnergyBurned), HKQuantityType(.appleExerciseTime), HKQuantityType(.appleMoveTime), HKCategoryType(.appleStandHour)]
}
extension HKQuery {
  public class func predicateForActivitySummary(with day: DateComponents) -> NSPredicate { predicate(forActivitySummariesBetweenStart: day, end: day) }
  /// Both days count.
  public class func predicate(forActivitySummariesBetweenStart start: DateComponents, end: DateComponents) -> NSPredicate {
    let from = HKActivitySummary.number(start) ?? .max, to = HKActivitySummary.number(end) ?? .min
    return NSPredicate { it, _ in ((it as? HKActivitySummary)?.day).flatMap(HKActivitySummary.number).map { $0 >= from && $0 <= to } ?? false }
  }
}
open class HKActivitySummaryQuery: HKQuery, @unchecked Sendable {
  private let handler: (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void
  open var updateHandler: ((HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void)?
  public init(predicate: NSPredicate?, resultsHandler: @escaping (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void) { handler = resultsHandler; super.init(HKActivitySummary.sources, predicate) }
  open override var objectType: HKObjectType? { .activitySummaryType() }
  open override var sampleType: HKSampleType? { nil }
  private func send(_ to: (HKActivitySummaryQuery, [HKActivitySummary]?, (any Error)?) -> Void) { do { to(self, try HKActivitySummary.all(predicate), nil) } catch { to(self, nil, error) } }
  override func first() { send(handler) }
  override var update: (() -> Void)? { updateHandler == nil ? nil : { [weak self] in if let self, let to = updateHandler { send(to) } } }
}
public struct HKActivitySummaryQueryDescriptor: @unchecked Sendable {
  public typealias Results = HKUpdates<[HKActivitySummary]>
  public var predicate: NSPredicate?
  public init(predicate: NSPredicate? = nil) { self.predicate = predicate }
  public func result(for store: HKHealthStore) async throws -> [HKActivitySummary] { try HKActivitySummary.all(predicate) }
  public func results(for store: HKHealthStore) -> Results { nonisolated(unsafe) let predicate = predicate; return HKUpdates(types: HKActivitySummary.sources) { try HKActivitySummary.all(predicate) } }
}

// MARK: Series: a workout's route, and heartbeats
open class HKSeriesType: HKSampleType, @unchecked Sendable {
  open class func workoutRoute() -> HKSeriesType { HKSeriesType(HKWorkoutRouteTypeIdentifier) }
  open class func heartbeat() -> HKSeriesType { HKSeriesType(HKDataTypeIdentifierHeartbeatSeries) }
}
extension HKObjectType { public class func seriesType(forIdentifier identifier: String) -> HKSeriesType? { [HKWorkoutRouteTypeIdentifier, HKDataTypeIdentifierHeartbeatSeries].contains(identifier) ? HKSeriesType(identifier) : nil } }
open class HKSeriesSample: HKSample, @unchecked Sendable {
  /// A row of numbers for each point: a place, or a beat.
  let rows: [[Double]]
  open var count: Int { rows.count }
  init(_ type: HKSeriesType, _ start: Date, _ end: Date, _ rows: [[Double]], _ device: HKDevice?, _ metadata: [String: Any]?) { self.rows = rows; super.init(type, start, end, device, metadata) }
}
open class HKWorkoutRoute: HKSeriesSample, @unchecked Sendable {
  var places: [CLLocation] { rows.map { CLLocation(coordinate: .init(latitude: $0[0], longitude: $0[1]), altitude: $0[2], horizontalAccuracy: $0[3], verticalAccuracy: $0[4], course: $0[5], speed: $0[6], timestamp: Date(timeIntervalSinceReferenceDate: $0[7])) } }
}
open class HKHeartbeatSeriesSample: HKSeriesSample, @unchecked Sendable {}
open class HKSeriesBuilder: NSObject, @unchecked Sendable {
  let lock = NSLock(), device: HKDevice?; var rows: [[Double]] = [], metadata: [String: Any] = [:], done = false
  init(_ device: HKDevice?) { self.device = device }
  open func discard() { lock.withLock { done = true; rows = [] } }
  func add(_ new: [[Double]], _ more: [String: Any] = [:]) throws { try lock.withLock { if done { throw HKError(.errorInvalidArgument) }; rows += new; metadata.merge(more) { $1 } } }
  func finish() throws -> ([[Double]], [String: Any]) { try lock.withLock { if done || rows.isEmpty { throw HKError(.errorInvalidArgument) }; done = true; return (rows, metadata) } }
}
private func report(_ completion: (Bool, (any Error)?) -> Void, _ body: () throws -> Void) { do { try body() } catch { return completion(false, error) }; completion(true, nil) }
open class HKWorkoutRouteBuilder: HKSeriesBuilder, @unchecked Sendable {
  public init(healthStore: HKHealthStore, device: HKDevice?) { super.init(device) }
  open func insertRouteData(_ places: [CLLocation]) async throws {
    try add(places.map { [$0.coordinate.latitude, $0.coordinate.longitude, $0.altitude, $0.horizontalAccuracy, $0.verticalAccuracy, $0.course, $0.speed, $0.timestamp.timeIntervalSinceReferenceDate] })
  }
  @preconcurrency open func insertRouteData(_ places: [CLLocation], completion: @escaping @Sendable (Bool, (any Error)?) -> Void) { Task { do { try await insertRouteData(places); completion(true, nil) } catch { completion(false, error) } } }
  open func addMetadata(_ new: [String: Any]) async throws { try add([], new) }
  open func addMetadata(_ new: [String: Any], completion: @escaping (Bool, (any Error)?) -> Void) { report(completion) { try add([], new) } }
  private func make(_ workout: HKWorkout, _ more: [String: Any]?) throws -> HKWorkoutRoute {
    let database = Database.shared; try database.check(HKSeriesType.workoutRoute())
    // The workout has to be in the store already
    guard database.lock.withLock({ database.samples.contains { $0.sample.uuid == workout.uuid } }) else { throw HKError(.errorInvalidArgument) }
    var (rows, metadata) = try finish(); rows.sort { $0[7] < $1[7] }; metadata.merge(more ?? [:]) { $1 }; metadata["_HKWorkout"] = workout.uuid.uuidString
    let route = HKWorkoutRoute(.workoutRoute(), Date(timeIntervalSinceReferenceDate: rows.first![7]), Date(timeIntervalSinceReferenceDate: rows.last![7]), rows, device, metadata)
    try database.save([route]); return route
  }
  @discardableResult open func finishRoute(with workout: HKWorkout, metadata: [String: Any]? = nil) async throws -> HKWorkoutRoute { try make(workout, metadata) }
  open func finishRoute(with workout: HKWorkout, metadata: [String: Any]?, completion: @escaping (HKWorkoutRoute?, (any Error)?) -> Void) { do { completion(try make(workout, metadata), nil) } catch { completion(nil, error) } }
}
open class HKHeartbeatSeriesBuilder: HKSeriesBuilder, @unchecked Sendable {
  private let start: Date
  open class var maximumCount: Int { 7200 }
  public init(healthStore: HKHealthStore, device: HKDevice?, start: Date) { self.start = start; super.init(device) }
  private func beat(_ time: TimeInterval, _ gap: Bool) throws { guard time >= 0, lock.withLock({ (rows.last?[0] ?? -1) < time && rows.count < Self.maximumCount }) else { throw HKError(.errorInvalidArgument) }; try add([[time, gap ? 1 : 0]]) }
  open func addHeartbeatWithTimeInterval(sinceSeriesStartDate time: TimeInterval, precededByGap: Bool) async throws { try beat(time, precededByGap) }
  open func addHeartbeatWithTimeInterval(sinceSeriesStartDate time: TimeInterval, precededByGap: Bool, completion: @escaping (Bool, (any Error)?) -> Void) { report(completion) { try beat(time, precededByGap) } }
  open func addMetadata(_ new: [String: Any]) async throws { try add([], new) }
  open func addMetadata(_ new: [String: Any], completion: @escaping (Bool, (any Error)?) -> Void) { report(completion) { try add([], new) } }
  private func make() throws -> HKHeartbeatSeriesSample {
    try Database.shared.check(HKSeriesType.heartbeat()); let (rows, metadata) = try finish()
    let sample = HKHeartbeatSeriesSample(.heartbeat(), start, start + rows.last![0], rows, device, metadata.isEmpty ? nil : metadata); try Database.shared.save([sample]); return sample
  }
  @discardableResult open func finishSeries() async throws -> HKHeartbeatSeriesSample { try make() }
  open func finishSeries(completion: @escaping (HKHeartbeatSeriesSample?, (any Error)?) -> Void) { do { completion(try make(), nil) } catch { completion(nil, error) } }
}
/// Gives a route in pieces of up to 100 places.
open class HKWorkoutRouteQuery: HKQuery, @unchecked Sendable {
  private let route: HKWorkoutRoute, handler: @Sendable (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void
  @preconcurrency public init(route: HKWorkoutRoute, dataHandler: @escaping @Sendable (HKWorkoutRouteQuery, [CLLocation]?, Bool, (any Error)?) -> Void) { self.route = route; handler = dataHandler; super.init([route.sampleType], nil) }
  override func first() {
    let all = route.places; if all.isEmpty { return handler(self, [], true, nil) }
    for start in stride(from: 0, to: all.count, by: 100) { let end = min(start + 100, all.count); handler(self, Array(all[start..<end]), end == all.count, nil) }
  }
}
open class HKHeartbeatSeriesQuery: HKQuery, @unchecked Sendable {
  private let series: HKHeartbeatSeriesSample, handler: @Sendable (HKHeartbeatSeriesQuery, TimeInterval, Bool, Bool, (any Error)?) -> Void
  @preconcurrency public init(heartbeatSeries: HKHeartbeatSeriesSample, dataHandler: @escaping @Sendable (HKHeartbeatSeriesQuery, TimeInterval, Bool, Bool, (any Error)?) -> Void) { series = heartbeatSeries; handler = dataHandler; super.init([heartbeatSeries.sampleType], nil) }
  override func first() { for (i, row) in series.rows.enumerated() { handler(self, row[0], row[1] == 1, i == series.rows.count - 1, nil) } }
}
/// The points of one series, one after the other.
public struct HKSeriesResults<Element: Sendable>: AsyncSequence, Sendable {
  let all: [Element]
  public struct Iterator: AsyncIteratorProtocol { var rest: ArraySlice<Element>; public mutating func next() async throws -> Element? { rest.popFirst() } }
  public func makeAsyncIterator() -> Iterator { Iterator(rest: all[...]) }
}
public struct HKWorkoutRouteQueryDescriptor: Sendable {
  public typealias Results = HKSeriesResults<CLLocation>
  public var workoutRoute: HKWorkoutRoute
  public init(_ route: HKWorkoutRoute) { workoutRoute = route }
  public func results(for store: HKHealthStore) -> Results { .init(all: workoutRoute.places) }
}
public struct HKHeartbeatSeriesQueryDescriptor: Sendable {
  public struct Heartbeat: Sendable { public let timeIntervalSinceStart: TimeInterval, precededByGap: Bool }
  public typealias Results = HKSeriesResults<Heartbeat>
  public var sample: HKHeartbeatSeriesSample
  public init(_ sample: HKHeartbeatSeriesSample) { self.sample = sample }
  public func results(for store: HKHealthStore) -> Results { .init(all: sample.rows.map { Heartbeat(timeIntervalSinceStart: $0[0], precededByGap: $0[1] == 1) }) }
}
