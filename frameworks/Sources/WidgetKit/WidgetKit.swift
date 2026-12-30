// What apps use to talk to their widgets, and what a widget says about its timeline. The views and configurations, which need SwiftUI,
// are in _WidgetKit_SwiftUI, and nothing shows a widget yet.
import Foundation

public enum WidgetFamily: Int, CaseIterable, Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    case systemSmall, systemMedium, systemLarge, systemExtraLarge
    case accessoryCircular = 5, accessoryRectangular, accessoryInline
    public var description: String {
        switch self {
        case .systemSmall: "systemSmall"
        case .systemMedium: "systemMedium"
        case .systemLarge: "systemLarge"
        case .systemExtraLarge: "systemExtraLarge"
        case .accessoryCircular: "accessoryCircular"
        case .accessoryRectangular: "accessoryRectangular"
        case .accessoryInline: "accessoryInline"
        }
    }
    public var debugDescription: String { description }
}

public struct WidgetInfo: Identifiable, Hashable, Sendable {
    public let kind: String
    public let family: WidgetFamily
    public var id: Self { self }
}

public struct TimelineEntryRelevance: Codable, Hashable, Sendable {
    public var score: Float
    public var duration: TimeInterval
    public init(score: Float, duration: TimeInterval = 0) { self.score = score; self.duration = duration }
}

public protocol TimelineEntry {
    var date: Date { get }
    var relevance: TimelineEntryRelevance? { get }
}
extension TimelineEntry { public var relevance: TimelineEntryRelevance? { nil } }

public struct TimelineReloadPolicy: Equatable, Sendable {
    private enum Kind: Equatable { case end, never, date(Date) }
    private let kind: Kind
    public static let atEnd = TimelineReloadPolicy(kind: .end)
    public static let never = TimelineReloadPolicy(kind: .never)
    public static func after(_ date: Date) -> TimelineReloadPolicy { TimelineReloadPolicy(kind: .date(date)) }
}

public struct Timeline<EntryType: TimelineEntry> {
    public let entries: [EntryType]
    public let policy: TimelineReloadPolicy
    public init(entries: [EntryType], policy: TimelineReloadPolicy) { self.entries = entries; self.policy = policy }
}
extension Timeline: Sendable where EntryType: Sendable {}

/// No widget is on the Home Screen, so there is nothing to reload.
public final class WidgetCenter: @unchecked Sendable {
    public static let shared = WidgetCenter()
    public func getCurrentConfigurations(_ completion: @escaping @Sendable (Result<[WidgetInfo], any Error>) -> Void) { DispatchQueue.main.async { completion(.success([])) } }
    public func currentConfigurations() async throws -> [WidgetInfo] { [] }
    public func reloadTimelines(ofKind kind: String) {}
    public func reloadAllTimelines() {}
    public func invalidateConfigurationRecommendations() {}
}

public struct WidgetRenderingMode: Hashable, Sendable, CustomStringConvertible {
    public let description: String
    public static let fullColor = Self(description: "fullColor"), accented = Self(description: "accented"), vibrant = Self(description: "vibrant")
}
public enum ActivityFamily: Int, CaseIterable, Hashable, Sendable { case small, medium }

/// What a timeline is made for.
public struct TimelineProviderContext: Sendable {
    public let family: WidgetFamily, isPreview: Bool, displaySize: CGSize
}
public protocol TimelineProvider {
    associatedtype Entry: TimelineEntry
    typealias Context = TimelineProviderContext
    func placeholder(in context: Context) -> Entry
    func getSnapshot(in context: Context, completion: @escaping @Sendable (Entry) -> Void)
    func getTimeline(in context: Context, completion: @escaping @Sendable (Timeline<Entry>) -> Void)
}

/// Controls of the app in Control Center. Nothing shows them.
public final class ControlCenter: @unchecked Sendable {
    public static let shared = ControlCenter()
    public func reloadControls(ofKind kind: String) {}
    public func reloadAllControls() {}
    public func currentControls() async throws -> [ControlInfo] { [] }
}
public struct ControlInfo: Identifiable, Hashable, Sendable {
    public let kind: String
    public var id: Self { self }
}
