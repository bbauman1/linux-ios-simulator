// The names of Apple's JournalingSuggestions, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import SwiftUI
import CoreLocation
import HealthKit
import MapKit

func _missing<T>(_ what: String = #function) -> T { fatalError("JournalingSuggestions: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct JournalingSuggestionsPicker: @unchecked Sendable {
  public init(_ a: LocalizedStringKey, onCompletion: @escaping (JournalingSuggestion) async -> Void) {  }
  public init<S>(_ a: S, onCompletion: @escaping (JournalingSuggestion) async -> Void) {  }
  init() {}
}
public struct JournalingSuggestion: @unchecked Sendable {
  public var date: DateInterval? = nil
  public var title: String = ""
  public var items: [JournalingSuggestion.ItemContent] = []
  init() {}
  public func content<Content>(forType: Content.Type) async -> [Content] { [] }
}
extension JournalingSuggestion { public struct ItemContent: @unchecked Sendable {
  public var representations: [any JournalingSuggestionAsset.Type] = []
  init() {}
  public func content<Content>(forType: Content.Type) async throws -> Content? { throw _unavailable() }
  public func hasContent<Content>(ofType: Content.Type) -> Bool { false }
} }
extension JournalingSuggestion { public struct Contact: @unchecked Sendable {
  public var name: String = ""
  public var photo: URL? = nil
  init() {}
} }
extension JournalingSuggestion { public struct EventPoster: @unchecked Sendable {
  public var title: AttributedString = AttributedString()
  public var placeName: String? = nil
  public var image: URL? = nil
  public var eventEnd: Date? = nil
  public var eventStart: Date? = nil
  public var isHost: Bool? = nil
  init() {}
} }
extension JournalingSuggestion { public struct GenericMedia: @unchecked Sendable {
  public var album: String? = nil
  public var appIcon: URL? = nil
  public var artist: String? = nil
  public var date: Date? = nil
  public var title: String? = nil
  init() {}
} }
extension JournalingSuggestion { public struct LivePhoto: @unchecked Sendable {
  public var image: URL = URL(fileURLWithPath: "/")
  public var video: URL = URL(fileURLWithPath: "/")
  public var date: Date? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Location: @unchecked Sendable {
  public var city: String? = nil
  public var place: String? = nil
  public var location: CLLocation? = nil
  public var date: Date? = nil
  public var isWorkLocation: Bool? = nil
  init() {}
} }
extension JournalingSuggestion { public struct LocationGroup: @unchecked Sendable {
  public var locations: [JournalingSuggestion.Location] = []
  init() {}
} }
extension JournalingSuggestion { public struct MotionActivity: @unchecked Sendable {
  public var icon: URL? = nil
  public var date: DateInterval? = nil
  public var steps: Int = 0
  public var movementType: JournalingSuggestion.MotionActivity.MovementType? = nil
  init() {}
} }
extension JournalingSuggestion.MotionActivity { public struct MovementType: @unchecked Sendable, Codable {
  private var _which = ""
  public static var running: JournalingSuggestion.MotionActivity.MovementType { var it = MovementType(); it._which = "running"; return it }
  public static var runningWalking: JournalingSuggestion.MotionActivity.MovementType { var it = MovementType(); it._which = "runningWalking"; return it }
  public static var walking: JournalingSuggestion.MotionActivity.MovementType { var it = MovementType(); it._which = "walking"; return it }
  init() {}
} }
extension JournalingSuggestion { public struct Photo: @unchecked Sendable {
  public var photo: URL = URL(fileURLWithPath: "/")
  public var date: Date? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Podcast: @unchecked Sendable {
  public var show: String? = nil
  public var episode: String? = nil
  public var artwork: URL? = nil
  public var date: Date? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Reflection: @unchecked Sendable {
  public var color: Color? = nil
  public var prompt: String = ""
  init() {}
} }
extension JournalingSuggestion { public struct StateOfMind: @unchecked Sendable {
  public var darkBackground: Gradient? = nil
  public var lightBackground: Gradient? = nil
  public var icon: URL? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Song: @unchecked Sendable {
  public var song: String? = nil
  public var artist: String? = nil
  public var album: String? = nil
  public var artwork: URL? = nil
  public var date: Date? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Video: @unchecked Sendable {
  public var url: URL = URL(fileURLWithPath: "/")
  public var date: Date? = nil
  init() {}
} }
extension JournalingSuggestion { public struct Workout: @unchecked Sendable {
  public var icon: URL? = nil
  public var route: [CLLocation]? = nil
  public var details: JournalingSuggestion.Workout.Details? = nil
  init() {}
} }
extension JournalingSuggestion.Workout { public struct Details: @unchecked Sendable {
  public var activeEnergyBurned: HKQuantity? = nil
  private var _activityType: HKWorkoutActivityType?; public var activityType: HKWorkoutActivityType { get { _activityType ?? .other } set { _activityType = newValue } }
  public var averageHeartRate: HKQuantity? = nil
  public var date: DateInterval? = nil
  public var distance: HKQuantity? = nil
  public var localizedName: String? = nil
  init() {}
} }
extension JournalingSuggestion { public struct WorkoutGroup: @unchecked Sendable {
  public var icon: URL? = nil
  public var duration: TimeInterval? = nil
  public var activeEnergyBurned: HKQuantity? = nil
  public var averageHeartRate: HKQuantity? = nil
  public var workouts: [JournalingSuggestion.Workout] = []
  init() {}
} }
public protocol JournalingSuggestionAsset {
  associatedtype JournalingSuggestionContent
}
public struct JournalingSuggestionPresentationToken: @unchecked Sendable {
  public init(suggestionIdentifier: UUID? = nil) {  }
  init() {}
}
open class JournalingSuggestionsConfiguration: NSObject, @unchecked Sendable {
  open var notificationSchedule: JournalingSuggestionsConfiguration.NotificationSchedule? = nil
}
extension JournalingSuggestionsConfiguration { public enum NotificationSchedule: Sendable {
  case smart
  case custom
  case off
} }
extension View {
  /// Nothing suggests moments here, so the picker closes at once.
  public func journalingSuggestionsPicker(isPresented: Binding<Bool>, onCompletion: @escaping (JournalingSuggestion) async -> Void) -> some View { _closesAtOnce(isPresented, "suggestions for a journal") }
  public func journalingSuggestionsPicker(isPresented: Binding<Bool>, journalingSuggestionToken: JournalingSuggestionPresentationToken?, onCompletion: @escaping (JournalingSuggestion) async -> Void) -> some View { _closesAtOnce(isPresented, "suggestions for a journal") }
}
