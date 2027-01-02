// What apps use to talk to their widgets, and what a widget says about its timeline. The views and configurations, which need SwiftUI,
// are not here, and nothing shows a widget yet.
import Foundation

public enum WidgetFamily: Int, CaseIterable, Hashable, Sendable, CustomStringConvertible, CustomDebugStringConvertible {
    case systemSmall = 0, systemMedium = 1, systemLarge = 2, systemExtraLarge = 3
    case accessoryCircular = 6, accessoryRectangular = 7, accessoryInline = 8
    /// The Apple Watch has it. Packages for both name it in their lists.
    @available(*, unavailable) case accessoryCorner = 9
    public static var allCases: [WidgetFamily] { [.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge, .accessoryCircular, .accessoryRectangular, .accessoryInline] }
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
    public var _date: Date? { if case .date(let it) = kind { it } else { nil } }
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
    public func reloadTimelines(ofKind kind: String) { reload() }
    public func reloadAllTimelines() { reload() }
    public func invalidateConfigurationRecommendations() {}
}
