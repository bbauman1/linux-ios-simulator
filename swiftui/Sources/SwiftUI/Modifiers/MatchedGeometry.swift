import Foundation

/// Names a view that may stand in for another one elsewhere.
@_spi(Host) public struct MatchKey: Hashable { let id: AnyHashable, namespace: Namespace.ID }

extension View {
    /// When a view with this name goes and another one appears, the new one starts where the old one was. A view that is no
    /// source also takes the place and size of the source, for as long as both are there.
    nonisolated public func matchedGeometryEffect<ID: Hashable>(id: ID, in namespace: Namespace.ID, properties: MatchedGeometryProperties = .frame, anchor: UnitPoint = .center, isSource: Bool = true) -> some View {
        modifyItems { MatchedItem($0, id: $1, env: $2, key: MatchKey(id: id, namespace: namespace), properties: properties, anchor: anchor, isSource: isSource) }
    }
}
private final class MatchedItem: UnaryItem {
    let key: MatchKey, properties: MatchedGeometryProperties, anchor: UnitPoint, isSource: Bool
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, key: MatchKey, properties: MatchedGeometryProperties, anchor: UnitPoint, isSource: Bool) {
        (self.key, self.properties, self.anchor, self.isSource) = (key, properties, anchor, isSource)
        super.init(base, id: id, env: env)
    }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        var frame = rect, proposal = p
        if isSource { context.host.matched(key, isAt: rect.offsetBy(dx: context.origin.x, dy: context.origin.y)) } else if let source = context.host.matchedFrame(key) {
            if properties.contains(.size) {
                proposal = ProposedViewSize(source.size)
                frame.size = base.size(proposal)
            }
            let own = properties.contains(.position) ? source.offsetBy(dx: -context.origin.x, dy: -context.origin.y) : rect
            frame.origin = CGPoint(x: own.minX + own.width * anchor.x - frame.width * anchor.x, y: own.minY + own.height * anchor.y - frame.height * anchor.y)
        }
        var node = RenderNode(id: id, frame: frame)
        node.match = key
        node.children = base.render(in: node.bounds, proposal, context.moved(by: frame.origin))
        return [node]
    }
}
/// Where the sources are, from the last layout.
struct MatchedFrames { var known: [MatchKey: CGRect] = [:], isWatched: Set<MatchKey> = [] }
extension ViewHost {
    fileprivate func matched(_ key: MatchKey, isAt frame: CGRect) {
        guard matchedFrames.known[key] != frame else { return }
        matchedFrames.known[key] = frame
        // Views that follow it may have been placed before it.
        if matchedFrames.isWatched.contains(key) { scheduleAfterLayout { [weak self] in self?.layoutAgain() } }
    }
    fileprivate func matchedFrame(_ key: MatchKey) -> CGRect? {
        matchedFrames.isWatched.insert(key)
        return matchedFrames.known[key]
    }
}
