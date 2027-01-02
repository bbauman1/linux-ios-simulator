import Foundation

extension AttributedString {
    /// How far the lines of a text are apart, new in iOS 26. The named ones are guesses until somebody measures them.
    public struct LineHeight: Hashable, Sendable {
        enum Rule: Hashable { case normal, factor(CGFloat), points(CGFloat), leading(CGFloat) }
        let rule: Rule
        public static let normal = Self(rule: .normal), tight = Self(rule: .factor(1.1)), loose = Self(rule: .factor(1.5)), variable = Self(rule: .normal)
        /// From one baseline to the next, as a multiple of the font's size
        public static func multiple(factor: CGFloat) -> Self { Self(rule: .factor(factor)) }
        public static func exact(points: CGFloat) -> Self { Self(rule: .points(points)) }
        public static func leading(increase: CGFloat) -> Self { Self(rule: .leading(increase)) }

        /// Lines here can be moved apart, not closer together.
        func spacing(for size: CGFloat) -> CGFloat? {
            let usual = size * 1.2
            switch rule {
            case .normal: return nil
            case .factor(let factor): return max(0, size * factor - usual)
            case .points(let points): return max(0, points - usual)
            case .leading(let more): return max(0, more)
            }
        }
    }
}
/// Written as Apple does, because some packages read a line height back this way.
extension AttributedString.LineHeight: Codable {
    private enum Outer: CodingKey { case baselineInterval }
    private enum Kind: CodingKey { case variable, multiple, exact, leading }
    private struct None: Codable {}
    public func encode(to encoder: any Encoder) throws {
        var outer = encoder.container(keyedBy: Outer.self), kinds = outer.nestedContainer(keyedBy: Kind.self, forKey: .baselineInterval)
        switch rule {
        case .normal: try kinds.encode(None(), forKey: .variable)
        case .factor(let factor): try kinds.encode(["factor": factor], forKey: .multiple)
        case .points(let points): try kinds.encode(["points": points], forKey: .exact)
        case .leading(let increase): try kinds.encode(["increase": increase], forKey: .leading)
        }
    }
    public init(from decoder: any Decoder) throws {
        let kinds = try decoder.container(keyedBy: Outer.self).nestedContainer(keyedBy: Kind.self, forKey: .baselineInterval)
        func number(_ kind: Kind, _ name: String) throws -> CGFloat? { try kinds.decodeIfPresent([String: CGFloat].self, forKey: kind)?[name] }
        if let factor = try number(.multiple, "factor") { self = .multiple(factor: factor) }
        else if let points = try number(.exact, "points") { self = .exact(points: points) }
        else if let increase = try number(.leading, "increase") { self = .leading(increase: increase) }
        else { self = .normal }
    }
}
private struct LineHeightKey: EnvironmentKey { static var defaultValue: AttributedString.LineHeight? { nil } }
extension EnvironmentValues { public var lineHeight: AttributedString.LineHeight? { get { self[LineHeightKey.self] } set { self[LineHeightKey.self] = newValue } } }
private struct TighteningKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    /// Whether a text may move its letters closer together to fit. Kept for whoever asks; texts here don't do it.
    public var allowsTightening: Bool { get { self[TighteningKey.self] } set { self[TighteningKey.self] = newValue } }
}
extension View {
    nonisolated public func lineHeight(_ lineHeight: AttributedString.LineHeight?) -> some View { environment(\.lineHeight, lineHeight) }
}
private struct LineHeightMultipleKey: EnvironmentKey { static var defaultValue: CGFloat { 0 } }
extension EnvironmentValues {
    /// A multiple of the usual height of lines, 0 for none. Apple's has the underscore too, and apps use it. Below 1 nothing changes here.
    public var _lineHeightMultiple: CGFloat { get { self[LineHeightMultipleKey.self] } set { self[LineHeightMultipleKey.self] = newValue } }
}
