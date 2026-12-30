// The names of Apple's WorkoutKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import HealthKit

func _missing<T>(_ what: String = #function) -> T { fatalError("WorkoutKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct SingleGoalWorkout: @unchecked Sendable {
  private var _activity: HKWorkoutActivityType?; public var activity: HKWorkoutActivityType { get { _activity ?? .other } set { _activity = newValue } }
  private var _location: HKWorkoutSessionLocationType?; public var location: HKWorkoutSessionLocationType { get { _location ?? _missing() } set { _location = newValue } }
  public var goal: WorkoutGoal = .open
  init() {}
  public static func supportsActivity(_ a: HKWorkoutActivityType) -> Bool { false }
  public static func supportsGoal(_ a: WorkoutGoal, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { false }
}
public struct PacerWorkout: @unchecked Sendable {
  private var _activity: HKWorkoutActivityType?; public var activity: HKWorkoutActivityType { get { _activity ?? .other } set { _activity = newValue } }
  private var _location: HKWorkoutSessionLocationType?; public var location: HKWorkoutSessionLocationType { get { _location ?? _missing() } set { _location = newValue } }
  private var _distance: Measurement<UnitLength>?; public var distance: Measurement<UnitLength> { get { _distance ?? Measurement(value: 0, unit: .baseUnit()) } set { _distance = newValue } }
  private var _time: Measurement<UnitDuration>?; public var time: Measurement<UnitDuration> { get { _time ?? Measurement(value: 0, unit: .baseUnit()) } set { _time = newValue } }
  public init(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, distance: Measurement<UnitLength>, time: Measurement<UnitDuration>) { self.activity = activity; self.location = location; self.distance = distance; self.time = time }
  init() {}
  public static func supportsActivity(_ a: HKWorkoutActivityType) -> Bool { false }
}
public struct SwimBikeRunWorkout: @unchecked Sendable {
  public var activities: [SwimBikeRunWorkout.Activity] = []
  public var displayName: String? = nil
  public init(activities: [SwimBikeRunWorkout.Activity], displayName: String? = nil) { self.activities = activities; self.displayName = displayName }
  init() {}
  public static func supportsActivityOrdering(_ a: [SwimBikeRunWorkout.Activity]) -> Bool { false }
}
extension SwimBikeRunWorkout { public enum Activity: Sendable {
  case cycling(HKWorkoutSessionLocationType)
  case running(HKWorkoutSessionLocationType)
} }
public struct CustomWorkout: @unchecked Sendable {
  public var displayName: String? = nil
  private var _activity: HKWorkoutActivityType?; public var activity: HKWorkoutActivityType { get { _activity ?? .other } set { _activity = newValue } }
  private var _location: HKWorkoutSessionLocationType?; public var location: HKWorkoutSessionLocationType { get { _location ?? _missing() } set { _location = newValue } }
  public var warmup: WorkoutStep? = nil
  public var blocks: [IntervalBlock] = []
  public var cooldown: WorkoutStep? = nil
  public init(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType, displayName: String? = nil, warmup: WorkoutStep? = nil, blocks: [IntervalBlock], cooldown: WorkoutStep? = nil) { self.activity = activity; self.location = location; self.displayName = displayName; self.warmup = warmup; self.blocks = blocks; self.cooldown = cooldown }
  init() {}
  public static func supportsActivity(_ a: HKWorkoutActivityType) -> Bool { false }
  public static func supportsAlert(_ a: any WorkoutAlert, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { false }
  public static func supportsGoal(_ a: WorkoutGoal, activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { false }
}
public struct WorkoutStep: @unchecked Sendable {
  public var alert: (any WorkoutAlert)? = nil
  public var goal: WorkoutGoal = .open
  public var displayName: String? = nil
  public init(goal: WorkoutGoal, alert: (any WorkoutAlert)? = nil) { self.goal = goal; self.alert = alert }
  public init(goal: WorkoutGoal, alert: (any WorkoutAlert)? = nil, displayName: String? = nil) { self.goal = goal; self.alert = alert; self.displayName = displayName }
  init() {}
}
public struct IntervalBlock: @unchecked Sendable {
  public var steps: [IntervalStep] = []
  public var iterations: Int = 0
  public init(steps: [IntervalStep], iterations: Int) { self.steps = steps; self.iterations = iterations }
  init() {}
}
public struct IntervalStep: @unchecked Sendable {
  public var purpose: IntervalStep.Purpose = .recovery
  private var _step: WorkoutStep?; public var step: WorkoutStep { get { _step ?? WorkoutStep() } set { _step = newValue } }
  public init(_ a: IntervalStep.Purpose, goal: WorkoutGoal, alert: (any WorkoutAlert)? = nil) {  }
  public init(_ a: IntervalStep.Purpose, step: WorkoutStep) { self.step = step }
  init() {}
}
extension IntervalStep { public enum Purpose: Sendable {
  case recovery
  case work
} }
public enum WorkoutGoal: Sendable {
  case open
  case distance(Double, UnitLength)
  case energy(Double, UnitEnergy)
  case time(Double, UnitDuration)
  case poolSwimDistanceWithTime(Measurement<UnitLength>, Measurement<UnitDuration>)
}
public protocol WorkoutAlert {
  func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool
  var metric: WorkoutAlertMetric { get }
  static func cadence(_ a: ClosedRange<Double>, unit: UnitFrequency) -> Self
  static func cadence(_ a: Double, unit: UnitFrequency) -> Self
  static func heartRate(_ a: ClosedRange<Double>, unit: UnitFrequency) -> Self
  static func heartRate(zone: Int) -> Self
  static func power(_ a: ClosedRange<Double>, unit: UnitPower) -> Self
  static func power(_ a: Double, unit: UnitPower) -> Self
  static func power(zone: Int) -> Self
  static func speed(_ a: ClosedRange<Double>, unit: UnitSpeed, metric: WorkoutAlertMetric) -> Self
  static func speed(_ a: Double, unit: UnitSpeed, metric: WorkoutAlertMetric) -> Self
  static func power(_ a: Double, unit: UnitPower, metric: WorkoutAlertMetric) -> Self
  static func power(_ a: ClosedRange<Double>, unit: UnitPower, metric: WorkoutAlertMetric) -> Self
}
extension WorkoutAlert {
  public func supports(activity: HKWorkoutActivityType, location: HKWorkoutSessionLocationType) -> Bool { false }
  public var metric: WorkoutAlertMetric { .average }
}
public enum WorkoutAlertMetric: Sendable {
  case average
  case current
  public static var countPerMinute: UnitFrequency { _missing() }
}
public struct CadenceRangeAlert: @unchecked Sendable {
  private var _target: ClosedRange<Measurement<UnitFrequency>>?; public var target: ClosedRange<Measurement<UnitFrequency>> { get { _target ?? _missing() } set { _target = newValue } }
  private var _targetQuantityLowerBound: HKQuantity?; public var targetQuantityLowerBound: HKQuantity { get { _targetQuantityLowerBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityLowerBound = newValue } }
  private var _targetQuantityUpperBound: HKQuantity?; public var targetQuantityUpperBound: HKQuantity { get { _targetQuantityUpperBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityUpperBound = newValue } }
  public init(target: ClosedRange<Measurement<UnitFrequency>>) { self.target = target }
  init() {}
}
public struct CadenceThresholdAlert: @unchecked Sendable {
  private var _target: Measurement<UnitFrequency>?; public var target: Measurement<UnitFrequency> { get { _target ?? Measurement(value: 0, unit: .baseUnit()) } set { _target = newValue } }
  private var _targetQuantity: HKQuantity?; public var targetQuantity: HKQuantity { get { _targetQuantity ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantity = newValue } }
  public init(target: Measurement<UnitFrequency>) { self.target = target }
  init() {}
}
public struct HeartRateRangeAlert: @unchecked Sendable {
  private var _target: ClosedRange<Measurement<UnitFrequency>>?; public var target: ClosedRange<Measurement<UnitFrequency>> { get { _target ?? _missing() } set { _target = newValue } }
  private var _targetQuantityLowerBound: HKQuantity?; public var targetQuantityLowerBound: HKQuantity { get { _targetQuantityLowerBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityLowerBound = newValue } }
  private var _targetQuantityUpperBound: HKQuantity?; public var targetQuantityUpperBound: HKQuantity { get { _targetQuantityUpperBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityUpperBound = newValue } }
  public init(target: ClosedRange<Measurement<UnitFrequency>>) { self.target = target }
  init() {}
}
public struct HeartRateZoneAlert: @unchecked Sendable {
  public var zone: Int = 0
  public init(zone: Int) { self.zone = zone }
  init() {}
}
public struct PowerRangeAlert: @unchecked Sendable {
  private var _target: ClosedRange<Measurement<UnitPower>>?; public var target: ClosedRange<Measurement<UnitPower>> { get { _target ?? _missing() } set { _target = newValue } }
  private var _targetQuantityLowerBound: HKQuantity?; public var targetQuantityLowerBound: HKQuantity { get { _targetQuantityLowerBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityLowerBound = newValue } }
  private var _targetQuantityUpperBound: HKQuantity?; public var targetQuantityUpperBound: HKQuantity { get { _targetQuantityUpperBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityUpperBound = newValue } }
  public init(target: ClosedRange<Measurement<UnitPower>>) { self.target = target }
  public init(target: ClosedRange<Measurement<UnitPower>>, metric: WorkoutAlertMetric) { self.target = target }
  init() {}
}
public struct PowerThresholdAlert: @unchecked Sendable {
  private var _target: Measurement<UnitPower>?; public var target: Measurement<UnitPower> { get { _target ?? Measurement(value: 0, unit: .baseUnit()) } set { _target = newValue } }
  private var _targetQuantity: HKQuantity?; public var targetQuantity: HKQuantity { get { _targetQuantity ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantity = newValue } }
  public init(target: Measurement<UnitPower>) { self.target = target }
  public init(target: Measurement<UnitPower>, metric: WorkoutAlertMetric) { self.target = target }
  init() {}
}
public struct PowerZoneAlert: @unchecked Sendable {
  public var zone: Int = 0
  public init(zone: Int) { self.zone = zone }
  init() {}
}
public struct SpeedRangeAlert: @unchecked Sendable {
  private var _target: ClosedRange<Measurement<UnitSpeed>>?; public var target: ClosedRange<Measurement<UnitSpeed>> { get { _target ?? _missing() } set { _target = newValue } }
  private var _targetQuantityLowerBound: HKQuantity?; public var targetQuantityLowerBound: HKQuantity { get { _targetQuantityLowerBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityLowerBound = newValue } }
  private var _targetQuantityUpperBound: HKQuantity?; public var targetQuantityUpperBound: HKQuantity { get { _targetQuantityUpperBound ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantityUpperBound = newValue } }
  public init(target: ClosedRange<Measurement<UnitSpeed>>, metric: WorkoutAlertMetric) { self.target = target }
  init() {}
}
public struct SpeedThresholdAlert: @unchecked Sendable {
  private var _target: Measurement<UnitSpeed>?; public var target: Measurement<UnitSpeed> { get { _target ?? Measurement(value: 0, unit: .baseUnit()) } set { _target = newValue } }
  private var _targetQuantity: HKQuantity?; public var targetQuantity: HKQuantity { get { _targetQuantity ?? HKQuantity(unit: .count(), doubleValue: 0) } set { _targetQuantity = newValue } }
  public init(target: Measurement<UnitSpeed>, metric: WorkoutAlertMetric) { self.target = target }
  init() {}
}
public struct WorkoutPlan: @unchecked Sendable {
  private var _workout: WorkoutPlan.Workout?; public var workout: WorkoutPlan.Workout { get { _workout ?? _missing() } set { _workout = newValue } }
  public var dataRepresentation: Data = Data()
  public init(_ a: WorkoutPlan.Workout, id: UUID) {  }
  public init(from: Data) throws {  }
  init() {}
  public func openInWorkoutApp() async throws { throw _unavailable() }
}
extension WorkoutPlan { public enum Workout: Sendable {
  case custom(CustomWorkout)
  case goal(SingleGoalWorkout)
  case pacer(PacerWorkout)
  case swimBikeRun(SwimBikeRunWorkout)
  public var activity: HKWorkoutActivityType { _missing() }
} }
public struct ScheduledWorkoutPlan: @unchecked Sendable {
  private var _plan: WorkoutPlan?; public var plan: WorkoutPlan { get { _plan ?? WorkoutPlan() } set { _plan = newValue } }
  public var date: DateComponents = DateComponents()
  public var complete: Bool = false
  public init(_ a: WorkoutPlan, date: DateComponents) { self.date = date }
  init() {}
}
open class WorkoutScheduler: NSObject, @unchecked Sendable {
  public static let shared: WorkoutScheduler = WorkoutScheduler()
  public static var isSupported: Bool { false }
  open var authorizationState: WorkoutScheduler.AuthorizationState = .notDetermined
  open var scheduledWorkouts: [ScheduledWorkoutPlan] = []
  public static var maxAllowedScheduledWorkoutCount: Int { 0 }
  open func requestAuthorization() async -> WorkoutScheduler.AuthorizationState { .notDetermined }
  open func schedule(_ a: WorkoutPlan, at: DateComponents) async {  }
  open func markComplete(_ a: WorkoutPlan, at: DateComponents) async {  }
  open func remove(_ a: WorkoutPlan, at: DateComponents) async {  }
  open func removeAllWorkouts() async {  }
}
extension WorkoutScheduler { public enum AuthorizationState: Sendable {
  case authorized
  case denied
  case notDetermined
  case restricted
} }
public enum StateError: Swift.Error, Sendable {
  case watchNotPaired
  case workoutApplicationNotInstalled
}
