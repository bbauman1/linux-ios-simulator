import Foundation

extension Text {
    /// Whether lines follow the layout or the direction in which the text itself is written.
    public struct AlignmentStrategy: Hashable, Sendable {
        private let followsText: Bool?
        /// `layoutBased` for texts. Our text fields follow the layout too.
        public static let `default` = Self(followsText: nil), layoutBased = Self(followsText: false), writingDirectionBased = Self(followsText: true)
        /// Of a text with paragraphs in different directions, the first one decides for all.
        func alignment(_ env: EnvironmentValues, _ runs: [ResolvedText.Run]) -> TextAlignment {
            let chosen = env.multilineTextAlignment
            guard followsText == true, chosen != .center else { return chosen }
            for run in runs {
                for scalar in run.string.unicodeScalars where scalar.properties.isAlphabetic {
                    let runsLeft = (0x0590...0x08FF).contains(scalar.value) || (0xFB1D...0xFEFC).contains(scalar.value) || (0x10800...0x10FFF).contains(scalar.value) || (0x1E800...0x1EFFF).contains(scalar.value)
                    return runsLeft == (env.layoutDirection == .rightToLeft) ? chosen : chosen == .leading ? .trailing : .leading
                }
            }
            return chosen
        }
    }
}
private struct StrategyKey: EnvironmentKey { static var defaultValue: Text.AlignmentStrategy { .default } }
extension EnvironmentValues { var alignmentStrategy: Text.AlignmentStrategy { get { self[StrategyKey.self] } set { self[StrategyKey.self] = newValue } } }
extension View { nonisolated public func multilineTextAlignment(strategy: Text.AlignmentStrategy) -> some View { environment(\.alignmentStrategy, strategy) } }
