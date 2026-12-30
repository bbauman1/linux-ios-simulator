import Foundation

/// How the content of a text changes when that happens in an animation.
public struct ContentTransition: Hashable, Sendable {
    enum Kind: Hashable { case identity, opacity, interpolate, numeric(countsDown: Bool), numericValue(Double), symbol(SymbolSwap) }
    let kind: Kind
    var swap: SymbolSwap? { if case .symbol(let swap) = kind { swap } else { nil } }
    public static let identity = Self(kind: .identity), opacity = Self(kind: .opacity), interpolate = Self(kind: .interpolate)
    public static func numericText(countsDown: Bool = false) -> Self { .init(kind: .numeric(countsDown: countsDown)) }
    public static func numericText(value: Double) -> Self { .init(kind: .numericValue(value)) }
}
private struct ContentTransitionKey: EnvironmentKey { static var defaultValue: ContentTransition { .identity } }
extension EnvironmentValues { public var contentTransition: ContentTransition { get { self[ContentTransitionKey.self] } set { self[ContentTransitionKey.self] = newValue } } }
extension View {
    nonisolated public func contentTransition(_ transition: ContentTransition) -> some View { environment(\.contentTransition, transition) }
}

private struct SymbolPlaysKey: EnvironmentKey { static var defaultValue: [SymbolPlay] { [] } }
private struct EffectsRemovedKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    /// The effects on the symbols inside, which change only when one starts or stops.
    var symbolPlays: [SymbolPlay] { get { self[SymbolPlaysKey.self] } set { self[SymbolPlaysKey.self] = newValue } }
    var symbolEffectsRemoved: Bool { get { self[EffectsRemovedKey.self] } set { self[EffectsRemovedKey.self] = newValue } }
}

/// Keeps what the previous text was, to know which way numbers roll.
@MainActor final class ContentTransitionState {
    private var value: Double?, countsDown = false
    func update(_ kind: ContentTransition.Kind) {
        switch kind {
        case .numeric(let down): countsDown = down
        case .numericValue(let new):
            if let value, value != new { countsDown = new < value }
            value = new
        default: break
        }
    }
    /// Splits a text into parts that come and go one by one: characters of a number, or all of it.
    func split(_ item: TextItem, _ kind: ContentTransition.Kind, in rect: CGRect, _ host: ViewHost) -> RenderNode? {
        let text = item.text, string = text.string
        var parts: [(text: ResolvedText, key: AnyHashable, x: CGFloat, width: CGFloat)] = []
        var rolls = false
        var insertion = [TransitionPart.opacity], removal = [TransitionPart.opacity]
        switch kind {
        case .opacity: parts = [(text, string, 0, rect.width)]
        case .numeric, .numericValue:
            // Only one line of one style can be cut up. Others change without a transition.
            guard text.runs.count == 1, !text.isRightToLeft, let run = text.runs.first else { return nil }
            func part(_ string: String) -> ResolvedText { var part = text; part.runs[0].string = string; return part }
            func width(_ string: String) -> CGFloat { string.isEmpty ? 0 : item.engine.measure(part(string), in: .unspecified).size.width }
            let full = item.engine.measure(text, in: .unspecified).size
            guard abs(full.width - rect.width) < 1, abs(full.height - rect.height) < 1 else { return nil }
            var before = "", x: CGFloat = 0, afterSpace = false
            for (index, character) in string.enumerated() {
                before.append(character)
                // A space at the end has no width of its own, so the next character finds its place from its own width.
                if character.isWhitespace { afterSpace = true; continue }
                let end = width(before)
                if afterSpace { x = end - width(String(character)); afterSpace = false }
                // Places count from the end, so that 9 to 10 changes the ones and adds the tens.
                parts.append((part(String(character)), [AnyHashable(string.count - index), AnyHashable(character)], x, end - x))
                x = end
            }
            // Measured from a recording of iOS 18.0.
            let size = run.font.size, shift = countsDown ? -size / 2 : size / 2
            rolls = true
            let away: [TransitionPart] = [.opacity, .blur(size / 9), .scale(x: 0.5, y: 0.5, anchor: .center)]
            insertion = away + [.offset(CGSize(width: 0, height: shift))]
            removal = away + [.offset(CGSize(width: 0, height: -shift))]
        default: return nil
        }
        var node = RenderNode(id: item.id, frame: rect)
        node.accessibility = AccessibilityProperties(element: .ignoreChildren, role: "staticText", label: string)
        node.childRemoval = removal
        node.children = parts.map {
            var child = RenderNode(id: host.itemID(item.id, $0.key.hashValue), frame: CGRect(x: $0.x, y: 0, width: $0.width, height: rect.height), content: .text($0.text))
            child.transition = NodeTransition(insertion: insertion, removal: removal, animation: rolls ? Animation.spring(response: 0.4, dampingFraction: 0.7) : nil)
            return child
        }
        return node
    }
}
