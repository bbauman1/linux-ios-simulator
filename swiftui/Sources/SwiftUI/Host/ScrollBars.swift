import Foundation

/// The bars at the edge of a scroll view that a finger moves. Sizes, color and times are those of our UIScrollView.
struct ScrollBars {
    private var node: Int?, until = 0.0, opacity = 0.0
    private static let stay = 0.4, fade = 0.25
    var isShown: Bool { node != nil }
    func opacity(of id: Int) -> Double { id == node ? opacity : 0 }
    /// Something scrolls now. Tells whether the bars look different from before.
    mutating func scrolled(_ id: Int, at time: Double) -> Bool {
        defer { (node, until, opacity) = (id, time + Self.stay, 1) }
        return node != id || opacity != 1
    }
    /// Tells whether the bars look different from before.
    mutating func advance(to time: Double) -> Bool {
        guard node != nil, time > until else { return false }
        opacity = max(0, 1 - (time - until) / Self.fade)
        if opacity == 0 { node = nil }
        return true
    }
    /// Where a bar begins on its track, and its length. It shrinks when the content is pulled past its end.
    static func place(_ position: CGFloat, _ limit: CGFloat, _ stretch: CGFloat, track: CGFloat, part: CGFloat) -> (CGFloat, CGFloat) {
        guard track > 0 else { return (0, 0) }
        let length = min(track, max(7, max(36, track * part) - abs(stretch)))
        return (min(max(position / limit, 0), 1) * (track - length), length)
    }
    @MainActor static func bar(_ rect: CGRect, _ opacity: Double, id: Int, number: Int, _ env: EnvironmentValues) -> RenderNode {
        var node = RenderNode(id: -id - ((20 + number) << 41), frame: rect)
        let shade: Float = env.colorScheme == .dark ? 1 : 0
        node.content = .shape(Path(roundedRect: node.bounds, cornerRadius: 1.5), .color(Color.Resolved(red: shade, green: shade, blue: shade, opacity: 0.35)), ShapeDrawing())
        node.opacity = opacity
        node.allowsHitTesting = false
        return node
    }
}
extension ScrollIndicatorVisibility { var showsBars: Bool { self != .hidden && self != .never } }
extension ViewHost {
    func showScrollBars(_ id: Int, at time: Double) { if scrollBars.scrolled(id, at: time) { layoutAgain() } }
}
