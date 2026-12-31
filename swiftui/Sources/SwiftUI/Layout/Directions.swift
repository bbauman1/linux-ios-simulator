import Foundation

/// Along the reading direction or against it.
public enum HorizontalDirection: Int8, CaseIterable, Codable, Hashable, Sendable {
    case leading, trailing
    public struct Set: OptionSet, Hashable, Sendable {
        public let rawValue: Int8
        public init(rawValue: Int8) { self.rawValue = rawValue }
        public init(_ direction: HorizontalDirection) { rawValue = 1 << direction.rawValue }
        public static let leading = Self(.leading), trailing = Self(.trailing), all: Self = [.leading, .trailing]
    }
}
public enum VerticalDirection: Int8, CaseIterable, Codable, Hashable, Sendable {
    case up, down
    public struct Set: OptionSet, Hashable, Sendable {
        public let rawValue: Int8
        public init(rawValue: Int8) { self.rawValue = rawValue }
        public init(_ direction: VerticalDirection) { rawValue = 1 << direction.rawValue }
        public static let up = Self(.up), down = Self(.down), all: Self = [.up, .down]
    }
}
extension HorizontalEdge {
    public struct Set: OptionSet, Hashable, Sendable {
        public let rawValue: Int8
        public init(rawValue: Int8) { self.rawValue = rawValue }
        public init(_ edge: HorizontalEdge) { rawValue = 1 << edge.rawValue }
        public static let leading = Self(.leading), trailing = Self(.trailing), all: Self = [.leading, .trailing]
    }
}
extension Edge.Corner.Set {
    public static let none: Self = [], top: Self = [.topLeading, .topTrailing], bottom: Self = [.bottomLeading, .bottomTrailing]
    public static let leading: Self = [.topLeading, .bottomLeading], trailing: Self = [.topTrailing, .bottomTrailing]
}
extension KeyEquivalent {
    public static let home = Self("\u{F729}"), end = Self("\u{F72B}"), clear = Self("\u{F739}")
}
extension SensoryFeedback {
    // Apple plays these on Vision Pro only.
    public struct PressFeedback: Hashable, Sendable { let name: String; public static let button = Self(name: "button"), buttonIconOnly = Self(name: "buttonIconOnly"), slider = Self(name: "slider"), tab = Self(name: "tab"), toggle = Self(name: "toggle") }
    public struct ReleaseFeedback: Hashable, Sendable { let name: String; public static let slider = Self(name: "slider") }
    public struct SelectionFeedback: Hashable, Sendable { let name: String; public static let `default` = Self(name: "default"), minimum = Self(name: "minimum"), maximum = Self(name: "maximum"), on = Self(name: "on"), off = Self(name: "off") }
    public static func press(_ feedback: PressFeedback) -> Self { Self(name: "press \(feedback.name)") }
    public static func release(_ feedback: ReleaseFeedback) -> Self { Self(name: "release \(feedback.name)") }
    public static func selection(_ feedback: SelectionFeedback) -> Self { feedback == .default ? .selection : Self(name: "selection \(feedback.name)") }
}
extension View {
    /// Without a size it changes nothing.
    @available(*, deprecated, message: "Please pass one or more parameters.")
    nonisolated public func frame() -> some View { self }
}
