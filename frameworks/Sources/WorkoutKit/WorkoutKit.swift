// Workouts that an app plans: their steps, goals and alerts, saving them, and a schedule. There is no watch to carry them out,
// so opening one says that no watch is paired. Which goals and alerts an activity takes follows Apple's descriptions.
@_exported import Foundation
import HealthKit

// MARK: Goals and alerts
public enum WorkoutGoal: Hashable, Sendable {
  case open
  case distance(Double, UnitLength)
  case time(Double, UnitDuration)
  case energy(Double, UnitEnergy)
  case poolSwimDistanceWithTime(Measurement<UnitLength>, Measurement<UnitDuration>)
  var allowed: Bool {
    switch self {
    case .open: true
    case .distance(let value, _), .time(let value, _), .energy(let value, _): value > 0
    case .poolSwimDistanceWithTime(let distance, let time): distance.value > 0 && time.value > 0
    }
  }
}
public enum WorkoutAlertMetric: Hashable, Codable, Sendable {
  case average, current
  public static var countPerMinute: UnitFrequency { perMinute }
}
nonisolated(unsafe) private let perMinute = UnitFrequency(symbol: "count/min", converter: UnitConverterLinear(coefficient: 1.0 / 60))
public protocol WorkoutAlert: Hashable, Sendable {
  var metric: WorkoutAlertMetric { get }
  func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool
}
private func quantity(_ value: Measurement<UnitFrequency>) -> HKQuantity { HKQuantity(unit: .count().unitDivided(by: .minute()), doubleValue: value.converted(to: .hertz).value * 60) }
private func quantity(_ value: Measurement<UnitPower>) -> HKQuantity { HKQuantity(unit: .watt(), doubleValue: value.converted(to: .watts).value) }
private func quantity(_ value: Measurement<UnitSpeed>) -> HKQuantity { HKQuantity(unit: .meter().unitDivided(by: .second()), doubleValue: value.converted(to: .metersPerSecond).value) }
public struct CadenceRangeAlert: WorkoutAlert, Codable {
  public let target: ClosedRange<Measurement<UnitFrequency>>, metric: WorkoutAlertMetric
  public init(target: ClosedRange<Measurement<UnitFrequency>>) { self.target = target; metric = .current }
  public var targetQuantityLowerBound: HKQuantity { quantity(target.lowerBound) }
  public var targetQuantityUpperBound: HKQuantity { quantity(target.upperBound) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity == .cycling || activity == .running }
}
extension WorkoutAlert where Self == CadenceRangeAlert {
  public static func cadence(_ range: ClosedRange<Double>, unit: UnitFrequency) -> Self { .init(target: Measurement(value: range.lowerBound, unit: unit)...Measurement(value: range.upperBound, unit: unit)) }
}
public struct CadenceThresholdAlert: WorkoutAlert, Codable {
  public let target: Measurement<UnitFrequency>, metric: WorkoutAlertMetric
  public init(target: Measurement<UnitFrequency>) { self.target = target; metric = .current }
  public var targetQuantity: HKQuantity { quantity(target) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity == .cycling || activity == .running }
}
extension WorkoutAlert where Self == CadenceThresholdAlert {
  public static func cadence(_ target: Double, unit: UnitFrequency) -> Self { .init(target: Measurement(value: target, unit: unit)) }
}
public struct HeartRateRangeAlert: WorkoutAlert, Codable {
  public let target: ClosedRange<Measurement<UnitFrequency>>, metric: WorkoutAlertMetric
  public init(target: ClosedRange<Measurement<UnitFrequency>>) { self.target = target; metric = .current }
  public var targetQuantityLowerBound: HKQuantity { quantity(target.lowerBound) }
  public var targetQuantityUpperBound: HKQuantity { quantity(target.upperBound) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity != .swimming }
}
extension WorkoutAlert where Self == HeartRateRangeAlert {
  public static func heartRate(_ range: ClosedRange<Double>, unit: UnitFrequency) -> Self { .init(target: Measurement(value: range.lowerBound, unit: unit)...Measurement(value: range.upperBound, unit: unit)) }
}
public struct HeartRateZoneAlert: WorkoutAlert, Codable {
  public let zone: Int
  public var metric: WorkoutAlertMetric { .current }
  public init(zone: Int) { self.zone = zone }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity != .swimming }
}
extension WorkoutAlert where Self == HeartRateZoneAlert { public static func heartRate(zone: Int) -> Self { .init(zone: zone) } }
public struct PowerRangeAlert: WorkoutAlert, Codable {
  public let target: ClosedRange<Measurement<UnitPower>>, metric: WorkoutAlertMetric
  public init(target: ClosedRange<Measurement<UnitPower>>) { self.target = target; metric = .current }
  public init(target: ClosedRange<Measurement<UnitPower>>, metric: WorkoutAlertMetric) { self.target = target; self.metric = metric }
  public var targetQuantityLowerBound: HKQuantity { quantity(target.lowerBound) }
  public var targetQuantityUpperBound: HKQuantity { quantity(target.upperBound) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity == .cycling || activity == .running && location == .outdoor }
}
extension WorkoutAlert where Self == PowerRangeAlert {
  public static func power(_ range: ClosedRange<Double>, unit: UnitPower) -> Self { .init(target: Measurement(value: range.lowerBound, unit: unit)...Measurement(value: range.upperBound, unit: unit)) }
  public static func power(_ range: ClosedRange<Double>, unit: UnitPower, metric: WorkoutAlertMetric) -> Self { .init(target: Measurement(value: range.lowerBound, unit: unit)...Measurement(value: range.upperBound, unit: unit), metric: metric) }
}
public struct PowerThresholdAlert: WorkoutAlert, Codable {
  public let target: Measurement<UnitPower>, metric: WorkoutAlertMetric
  public init(target: Measurement<UnitPower>) { self.target = target; metric = .current }
  public init(target: Measurement<UnitPower>, metric: WorkoutAlertMetric) { self.target = target; self.metric = metric }
  public var targetQuantity: HKQuantity { quantity(target) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity == .cycling || activity == .running && location == .outdoor }
}
extension WorkoutAlert where Self == PowerThresholdAlert {
  public static func power(_ target: Double, unit: UnitPower) -> Self { .init(target: Measurement(value: target, unit: unit)) }
  public static func power(_ target: Double, unit: UnitPower, metric: WorkoutAlertMetric) -> Self { .init(target: Measurement(value: target, unit: unit), metric: metric) }
}
public struct PowerZoneAlert: WorkoutAlert, Codable {
  public let zone: Int
  public var metric: WorkoutAlertMetric { .current }
  public init(zone: Int) { self.zone = zone }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { activity == .cycling }
}
extension WorkoutAlert where Self == PowerZoneAlert { public static func power(zone: Int) -> Self { .init(zone: zone) } }
public struct SpeedRangeAlert: WorkoutAlert, Codable {
  public let target: ClosedRange<Measurement<UnitSpeed>>, metric: WorkoutAlertMetric
  public init(target: ClosedRange<Measurement<UnitSpeed>>, metric: WorkoutAlertMetric) { self.target = target; self.metric = metric }
  public var targetQuantityLowerBound: HKQuantity { quantity(target.lowerBound) }
  public var targetQuantityUpperBound: HKQuantity { quantity(target.upperBound) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { [.cycling, .running, .walking, .hiking, .wheelchairRunPace, .wheelchairWalkPace].contains(activity) && (location == .outdoor || activity == .cycling) }
}
extension WorkoutAlert where Self == SpeedRangeAlert {
  public static func speed(_ range: ClosedRange<Double>, unit: UnitSpeed, metric: WorkoutAlertMetric = .current) -> Self { .init(target: Measurement(value: range.lowerBound, unit: unit)...Measurement(value: range.upperBound, unit: unit), metric: metric) }
}
public struct SpeedThresholdAlert: WorkoutAlert, Codable {
  public let target: Measurement<UnitSpeed>, metric: WorkoutAlertMetric
  public init(target: Measurement<UnitSpeed>, metric: WorkoutAlertMetric) { self.target = target; self.metric = metric }
  public var targetQuantity: HKQuantity { quantity(target) }
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { [.cycling, .running, .walking, .hiking, .wheelchairRunPace, .wheelchairWalkPace].contains(activity) && (location == .outdoor || activity == .cycling) }
}
extension WorkoutAlert where Self == SpeedThresholdAlert {
  public static func speed(_ target: Double, unit: UnitSpeed, metric: WorkoutAlertMetric = .current) -> Self { .init(target: Measurement(value: target, unit: unit), metric: metric) }
}

// MARK: Workouts
private let distances: Set<HKWorkoutActivityType> = [.running, .walking, .cycling, .hiking, .swimming, .wheelchairRunPace, .wheelchairWalkPace, .rowing, .crossCountrySkiing, .downhillSkiing, .snowboarding]
private func supports(_ goal: WorkoutGoal, _ activity: HKWorkoutActivityType) -> Bool {
  switch goal { case .distance: goal.allowed && distances.contains(activity); case .poolSwimDistanceWithTime: goal.allowed && activity == .swimming; default: goal.allowed }
}
private let several: Set<HKWorkoutActivityType> = [.swimBikeRun, .transition]

public struct SingleGoalWorkout: Hashable, Sendable {
  public let activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, swimmingLocation: HKWorkoutSwimmingLocationType, goal: WorkoutGoal
  public init(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType = .unknown, swimmingLocation: HKWorkoutSwimmingLocationType = .unknown, goal: WorkoutGoal) { self.activity = activity; self.location = location; self.swimmingLocation = swimmingLocation; self.goal = goal }
  public static func supportsActivity(_ activity: HKWorkoutActivityType) -> Bool { !several.contains(activity) }
  public static func supportsGoal(_ goal: WorkoutGoal, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { supportsActivity(activity) && supports(goal, activity) }
}
public struct PacerWorkout: Hashable, Sendable {
  public let activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, distance: Measurement<UnitLength>, time: Measurement<UnitDuration>
  public init(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, distance: Measurement<UnitLength>, time: Measurement<UnitDuration>) { self.activity = activity; self.location = location; self.distance = distance; self.time = time }
  public static func supportsActivity(_ activity: HKWorkoutActivityType) -> Bool { [.running, .walking, .cycling, .hiking, .wheelchairRunPace, .wheelchairWalkPace].contains(activity) }
}
public struct SwimBikeRunWorkout: Hashable, Sendable {
  public enum Activity: Hashable, Sendable { case swimming(HKWorkoutSwimmingLocationType), cycling(HKWorkoutSessionLocationType), running(HKWorkoutSessionLocationType) }
  public let activities: [Activity], displayName: String?
  public init(activities: [Activity], displayName: String? = nil) { self.activities = activities; self.displayName = displayName }
  /// More than one, and never the same one twice in a row.
  public static func supportsActivityOrdering(_ activities: [Activity]) -> Bool {
    func kind(_ it: Activity) -> Int { switch it { case .swimming: 0; case .cycling: 1; case .running: 2 } }
    return activities.count > 1 && !zip(activities, activities.dropFirst()).contains { kind($0) == kind($1) }
  }
}
private func boxed(_ alert: some WorkoutAlert) -> AnyHashable { AnyHashable(alert) }
public struct WorkoutStep: Hashable, Sendable {
  public var goal: WorkoutGoal, alert: (any WorkoutAlert)?, displayName: String?
  public init(goal: WorkoutGoal = .open, alert: (any WorkoutAlert)? = nil) { self.goal = goal; self.alert = alert }
  public init(goal: WorkoutGoal = .open, alert: (any WorkoutAlert)? = nil, displayName: String?) { self.goal = goal; self.alert = alert; self.displayName = displayName }
  public static func == (a: WorkoutStep, b: WorkoutStep) -> Bool { a.goal == b.goal && a.displayName == b.displayName && a.alert.map { boxed($0) } == b.alert.map { boxed($0) } }
  public func hash(into hasher: inout Hasher) { hasher.combine(goal); hasher.combine(displayName); hasher.combine(alert.map { boxed($0) }) }
}
public struct IntervalStep: Hashable, Sendable {
  public enum Purpose: Hashable, Codable, Sendable { case work, recovery }
  public var purpose: Purpose, step: WorkoutStep
  public init(_ purpose: Purpose, step: WorkoutStep) { self.purpose = purpose; self.step = step }
  public init(_ purpose: Purpose, goal: WorkoutGoal = .open, alert: (any WorkoutAlert)? = nil) { self.init(purpose, step: WorkoutStep(goal: goal, alert: alert)) }
}
public struct IntervalBlock: Hashable, Sendable {
  public var steps: [IntervalStep], iterations: Int
  public init(steps: [IntervalStep] = [], iterations: Int = 1) { self.steps = steps; self.iterations = iterations }
}
public struct CustomWorkout: Hashable, Sendable {
  public let activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, displayName: String?, warmup: WorkoutStep?, blocks: [IntervalBlock], cooldown: WorkoutStep?
  public init(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType = .unknown, displayName: String? = nil, warmup: WorkoutStep? = nil, blocks: [IntervalBlock] = [], cooldown: WorkoutStep? = nil) { self.activity = activity; self.location = location; self.displayName = displayName; self.warmup = warmup; self.blocks = blocks; self.cooldown = cooldown }
  public static func supportsActivity(_ activity: HKWorkoutActivityType) -> Bool { !several.contains(activity) }
  public static func supportsGoal(_ goal: WorkoutGoal, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { supportsActivity(activity) && supports(goal, activity) }
  public static func supportsAlert(_ alert: any WorkoutAlert, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { supportsActivity(activity) && alert.supports(activity: activity, location: location) }
}

// MARK: Plans, and saving them
public struct WorkoutPlan: Hashable, Identifiable, Sendable {
  public enum Workout: Hashable, Sendable {
    case goal(SingleGoalWorkout), custom(CustomWorkout), pacer(PacerWorkout), swimBikeRun(SwimBikeRunWorkout)
    public var activity: HKWorkoutActivityType { switch self { case .goal(let it): it.activity; case .custom(let it): it.activity; case .pacer(let it): it.activity; case .swimBikeRun: .swimBikeRun } }
  }
  public let workout: Workout, id: UUID
  public init(_ workout: Workout, id: UUID = UUID()) { self.workout = workout; self.id = id }
  /// Our own format: a file from an iPhone can't be read, nor ours there.
  public var dataRepresentation: Data { get throws { try JSONEncoder().encode(Saved(self)) } }
  public init(from data: Data) throws { self = try JSONDecoder().decode(Saved.self, from: data).plan }
  public func openInWorkoutApp() async throws { throw StateError.watchNotPaired }
}
public enum StateError: Swift.Error, Hashable, Sendable { case watchNotPaired, workoutApplicationNotInstalled }

struct Saved: Codable {
  struct Goal: Codable {
    var distance: Measurement<UnitLength>?, time: Measurement<UnitDuration>?, energy: Measurement<UnitEnergy>?
    init(_ goal: WorkoutGoal) {
      switch goal { case .open: break; case .distance(let value, let unit): distance = .init(value: value, unit: unit); case .time(let value, let unit): time = .init(value: value, unit: unit)
      case .energy(let value, let unit): energy = .init(value: value, unit: unit); case .poolSwimDistanceWithTime(let a, let b): distance = a; time = b }
    }
    var goal: WorkoutGoal {
      if let distance, let time { return .poolSwimDistanceWithTime(distance, time) }
      if let distance { return .distance(distance.value, distance.unit) }; if let time { return .time(time.value, time.unit) }
      return energy.map { .energy($0.value, $0.unit) } ?? .open
    }
  }
  struct Alert: Codable {
    var kind: String, data: Data
    static let kinds: [String: any (WorkoutAlert & Codable).Type] = Dictionary(uniqueKeysWithValues: ([CadenceRangeAlert.self, CadenceThresholdAlert.self, HeartRateRangeAlert.self, HeartRateZoneAlert.self, PowerRangeAlert.self, PowerThresholdAlert.self, PowerZoneAlert.self, SpeedRangeAlert.self, SpeedThresholdAlert.self] as [any (WorkoutAlert & Codable).Type]).map { ("\($0)", $0) })
    init?(_ alert: any WorkoutAlert) { guard let alert = alert as? any WorkoutAlert & Codable, let data = try? JSONEncoder().encode(alert) else { return nil }; kind = "\(type(of: alert))"; self.data = data }
    var alert: (any WorkoutAlert)? { Self.kinds[kind].flatMap { try? JSONDecoder().decode($0, from: data) } }
  }
  struct Step: Codable {
    var goal: Goal, alert: Alert?, name: String?, purpose: IntervalStep.Purpose?
    init(_ step: WorkoutStep, _ purpose: IntervalStep.Purpose? = nil) { goal = Goal(step.goal); alert = step.alert.flatMap(Alert.init); name = step.displayName; self.purpose = purpose }
    var step: WorkoutStep { WorkoutStep(goal: goal.goal, alert: alert?.alert, displayName: name) }
  }
  struct Block: Codable { var steps: [Step], iterations: Int }
  struct Leg: Codable { var kind: String, place: Int }
  var id: UUID, kind: String, activity: UInt?, location: Int?, water: Int?, name: String?, goal: Goal?, warmup: Step?, blocks: [Block]?, cooldown: Step?, legs: [Leg]?
  init(_ plan: WorkoutPlan) {
    id = plan.id
    switch plan.workout {
    case .goal(let it): kind = "goal"; activity = it.activity.rawValue; location = it.location.rawValue; water = it.swimmingLocation.rawValue; goal = Goal(it.goal)
    case .pacer(let it): kind = "pacer"; activity = it.activity.rawValue; location = it.location.rawValue; goal = Goal(.poolSwimDistanceWithTime(it.distance, it.time))
    case .custom(let it): kind = "custom"; activity = it.activity.rawValue; location = it.location.rawValue; name = it.displayName; warmup = it.warmup.map { Step($0) }; cooldown = it.cooldown.map { Step($0) }
      blocks = it.blocks.map { Block(steps: $0.steps.map { Step($0.step, $0.purpose) }, iterations: $0.iterations) }
    case .swimBikeRun(let it): kind = "swimBikeRun"; name = it.displayName
      legs = it.activities.map { switch $0 { case .swimming(let place): Leg(kind: "swim", place: place.rawValue); case .cycling(let place): Leg(kind: "bike", place: place.rawValue); case .running(let place): Leg(kind: "run", place: place.rawValue) } }
    }
  }
  var plan: WorkoutPlan {
    get throws {
      let bad = DecodingError.dataCorrupted(.init(codingPath: [], debugDescription: "Not a workout plan")), place = location.flatMap(HKWorkoutSessionLocationType.init(rawValue:)) ?? .unknown
      if kind == "swimBikeRun" {
        return WorkoutPlan(.swimBikeRun(SwimBikeRunWorkout(activities: (legs ?? []).map { leg in
          let place = HKWorkoutSessionLocationType(rawValue: leg.place) ?? .unknown
          return leg.kind == "swim" ? .swimming(HKWorkoutSwimmingLocationType(rawValue: leg.place) ?? .unknown) : leg.kind == "bike" ? .cycling(place) : .running(place) }, displayName: name)), id: id)
      }
      guard let activity = activity.flatMap(HKWorkoutActivityType.init(rawValue:)) else { throw bad }
      switch kind {
      case "goal": return WorkoutPlan(.goal(SingleGoalWorkout(activity: activity, location: place, swimmingLocation: water.flatMap(HKWorkoutSwimmingLocationType.init(rawValue:)) ?? .unknown, goal: goal?.goal ?? .open)), id: id)
      case "pacer": guard case .poolSwimDistanceWithTime(let distance, let time)? = goal?.goal else { throw bad }; return WorkoutPlan(.pacer(PacerWorkout(activity: activity, location: place, distance: distance, time: time)), id: id)
      case "custom":
        let blocks = (self.blocks ?? []).map { IntervalBlock(steps: $0.steps.map { IntervalStep($0.purpose ?? .work, step: $0.step) }, iterations: $0.iterations) }
        return WorkoutPlan(.custom(CustomWorkout(activity: activity, location: place, displayName: name, warmup: warmup?.step, blocks: blocks, cooldown: cooldown?.step)), id: id)
      default: throw bad
      }
    }
  }
}

// MARK: The schedule
public struct ScheduledWorkoutPlan: Hashable, Sendable {
  public var plan: WorkoutPlan, date: DateComponents, complete: Bool
  public init(_ plan: WorkoutPlan, date: DateComponents) { self.plan = plan; self.date = date; complete = false }
}
/// Plans for a day, kept in the app's Library. Permission is given when an app asks; `SIM_WORKOUTS=denied` refuses it.
public final class WorkoutScheduler: @unchecked Sendable {
  public enum AuthorizationState: Int, Hashable, Sendable { case notDetermined, restricted, denied, authorized }
  public static let shared = WorkoutScheduler(), isSupported = true, maxAllowedScheduledWorkoutCount = 50
  private struct Entry: Codable { var plan: Data, date: DateComponents, complete: Bool }
  private struct Store: Codable { var asked = false, entries: [Entry] = [] }
  private let lock = NSLock(), file = FileManager.default.urls(for: .libraryDirectory, in: .userDomainMask)[0].appendingPathComponent("Workouts.json")
  private lazy var store: Store = (try? JSONDecoder().decode(Store.self, from: Data(contentsOf: file))) ?? Store()
  private func change<T>(_ work: (inout Store) -> T) -> T {
    lock.withLock { let result = work(&store); try? FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true); try? JSONEncoder().encode(store).write(to: file); return result }
  }
  private var answer: AuthorizationState { ProcessInfo.processInfo.environment["SIM_WORKOUTS"] == "denied" ? .denied : .authorized }
  public var authorizationState: AuthorizationState { get async { lock.withLock { store.asked } ? answer : .notDetermined } }
  @discardableResult public func requestAuthorization() async -> AuthorizationState { change { $0.asked = true }; return answer }
  public var scheduledWorkouts: [ScheduledWorkoutPlan] {
    get async { lock.withLock { store.entries }.compactMap { entry in (try? WorkoutPlan(from: entry.plan)).map { var it = ScheduledWorkoutPlan($0, date: entry.date); it.complete = entry.complete; return it } } }
  }
  private func place(_ store: Store, _ plan: WorkoutPlan, _ date: DateComponents) -> Int? { store.entries.firstIndex { $0.date == date && (try? WorkoutPlan(from: $0.plan))?.id == plan.id } }
  public func schedule(_ plan: WorkoutPlan, at date: DateComponents) async {
    guard await authorizationState == .authorized, let data = try? plan.dataRepresentation else { return }
    change { if place($0, plan, date) == nil, $0.entries.count < Self.maxAllowedScheduledWorkoutCount { $0.entries.append(Entry(plan: data, date: date, complete: false)) } }
  }
  public func markComplete(_ plan: WorkoutPlan, at date: DateComponents) async { change { if let index = place($0, plan, date) { $0.entries[index].complete = true } } }
  public func remove(_ plan: WorkoutPlan, at date: DateComponents) async { change { if let index = place($0, plan, date) { $0.entries.remove(at: index) } } }
  public func removeAllWorkouts() async { change { $0.entries = [] } }
}
