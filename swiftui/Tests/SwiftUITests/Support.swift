@testable @_spi(Host) import SwiftUI
import Testing

@MainActor func host(_ width: CGFloat = 300, _ height: CGFloat = 200, _ view: some View) -> ViewHost {
    ViewHost(size: CGSize(width: width, height: height), textEngine: BlockText(), rootView: view)
}
@MainActor func phone(_ view: some View, ios: Int = 18) -> ViewHost {
    var environment = EnvironmentValues()
    environment.systemVersion = ios
    return ViewHost(size: CGSize(width: 402, height: 874), safeAreaInsets: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0), environment: environment, rootView: view)
}
/// Every character is 10 wide and every line 20 high with its baseline at 15, so expected
/// frames can be worked out by hand.
struct BlockText: TextEngine {
    func measure(_ text: ResolvedText, in proposal: ProposedViewSize) -> TextMetrics {
        let limit = max(1, Int(min((proposal.width ?? 100_000), 100_000) / 10))
        var lines = 1, used = 0, widest = 0
        for word in text.string.split(separator: " ") {
            if used > 0, used + 1 + word.count > limit { lines += 1; used = 0 }
            used += word.count + (used > 0 ? 1 : 0)
            widest = max(widest, used)
        }
        if let max = text.lineLimit { lines = min(lines, max) }
        let width = min(CGFloat(widest * 10), max(proposal.width ?? .infinity, 0))
        return TextMetrics(size: CGSize(width: width, height: CGFloat(lines * 20)), firstBaseline: 15, lastBaseline: CGFloat(lines * 20 - 5))
    }
}
/// A view of a known size, or a flexible one, that shows up by name.
struct Box: View {
    let name: String, width: CGFloat?, height: CGFloat?
    init(_ name: String, _ width: CGFloat? = nil, _ height: CGFloat? = nil) { (self.name, self.width, self.height) = (name, width, height) }
    var body: some View {
        Color.red.frame(width: width, height: height).accessibilityElement().accessibilityIdentifier(name)
    }
}
extension ViewHost {
    func frame(_ identifier: String) -> [Double]? { element(identifier: identifier)?.frame }
    var labels: [String] {
        func collect(_ e: AccessibilityElement) -> [String] { [e.label].compactMap { $0 } + e.children.flatMap(collect) }
        return accessibilityElements().flatMap(collect)
    }
}
