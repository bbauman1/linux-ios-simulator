// The names of Apple's RelevanceKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreLocation
import MapKit

func _missing<T>(_ what: String = #function) -> T { fatalError("RelevanceKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct RelevantContext: @unchecked Sendable {
  init() {}
  public static func fitness(_ a: RelevantContext.FitnessCondition) -> RelevantContext { RelevantContext() }
  public static func hardware(headphones: RelevantContext.HeadphonesCondition) -> RelevantContext { RelevantContext() }
  public static func location(category: MKPointOfInterestCategory) -> RelevantContext? { nil }
  public static func location(_ a: CLRegion) -> RelevantContext { RelevantContext() }
  public static func location(inferred: RelevantContext.InferredLocation) -> RelevantContext { RelevantContext() }
  public static func sleep(_ a: RelevantContext.SleepCondition) -> RelevantContext { RelevantContext() }
  public static func date(_ a: Date) -> RelevantContext { RelevantContext() }
  public static func date(_ a: Date, kind: RelevantContext.DateKind) -> RelevantContext { RelevantContext() }
  public static func date(interval: DateInterval, kind: RelevantContext.DateKind) -> RelevantContext { RelevantContext() }
  public static func date(range: ClosedRange<Date>, kind: RelevantContext.DateKind) -> RelevantContext { RelevantContext() }
  public static func date(from: Date, to: Date) -> RelevantContext { RelevantContext() }
}
extension RelevantContext { public struct FitnessCondition: @unchecked Sendable {
  private var _which = ""
  public static var activityRingsIncomplete: RelevantContext.FitnessCondition { var it = FitnessCondition(); it._which = "activityRingsIncomplete"; return it }
  public static var workoutActive: RelevantContext.FitnessCondition { var it = FitnessCondition(); it._which = "workoutActive"; return it }
  init() {}
} }
extension RelevantContext { public struct HeadphonesCondition: @unchecked Sendable {
  private var _which = ""
  public static var connected: RelevantContext.HeadphonesCondition { var it = HeadphonesCondition(); it._which = "connected"; return it }
  init() {}
} }
extension RelevantContext { public struct InferredLocation: @unchecked Sendable {
  private var _which = ""
  public static var commute: RelevantContext.InferredLocation { var it = InferredLocation(); it._which = "commute"; return it }
  public static var home: RelevantContext.InferredLocation { var it = InferredLocation(); it._which = "home"; return it }
  public static var school: RelevantContext.InferredLocation { var it = InferredLocation(); it._which = "school"; return it }
  public static var work: RelevantContext.InferredLocation { var it = InferredLocation(); it._which = "work"; return it }
  init() {}
} }
extension RelevantContext { public struct SleepCondition: @unchecked Sendable {
  private var _which = ""
  public static var bedtime: RelevantContext.SleepCondition { var it = SleepCondition(); it._which = "bedtime"; return it }
  public static var wakeup: RelevantContext.SleepCondition { var it = SleepCondition(); it._which = "wakeup"; return it }
  init() {}
} }
extension RelevantContext { public struct DateKind: @unchecked Sendable {
  private var _which = ""
  public static var `default`: RelevantContext.DateKind { var it = DateKind(); it._which = "default"; return it }
  public static var informational: RelevantContext.DateKind { var it = DateKind(); it._which = "informational"; return it }
  public static var scheduled: RelevantContext.DateKind { var it = DateKind(); it._which = "scheduled"; return it }
  init() {}
} }
