import Foundation

public struct RedactionReasons: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let placeholder = Self(rawValue: 1), privacy = Self(rawValue: 2), invalidated = Self(rawValue: 4)
}
private struct RedactionKey: EnvironmentKey { static var defaultValue: RedactionReasons { [] } }
private struct PrivacyKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    public var redactionReasons: RedactionReasons { get { self[RedactionKey.self] } set { self[RedactionKey.self] = newValue } }
    var isPrivate: Bool { get { self[PrivacyKey.self] } set { self[PrivacyKey.self] = newValue } }
    /// The paint of the blocks that stand in for text and images, or nil where they show.
    @MainActor var placeholder: Paint? { hidesContent ? ForegroundStyle().paint(in: self) : nil }
    var hidesContent: Bool {
        redactionReasons.contains(.placeholder) || isPrivate && redactionReasons.contains(.privacy)
    }
}
extension View {
    nonisolated public func redacted(reason: RedactionReasons) -> some View { changeEnvironment(\.redactionReasons, by: reason) { $0.formUnion(reason) } }
    nonisolated public func unredacted() -> some View { environment(\.redactionReasons, []) }
    nonisolated public func privacySensitive(_ sensitive: Bool = true) -> some View { environment(\.isPrivate, sensitive) }
}
/// How strong the blocks are, as measured on iOS 18.0 and 27.2.
let placeholderOpacity = 0.16
