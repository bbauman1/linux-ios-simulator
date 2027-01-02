import Foundation

// Two views that share a container by its shape: `ArrangementView`, new in iOS 27.1. Where a folding iPhone is half open,
// the two stand on both sides of the fold. The rules are from Apple's documentation and from pictures of a catalog app by others; nothing is measured yet.

public struct ArrangementView<Primary: View, Secondary: View>: View {
    let primary: Primary, secondary: Secondary
    nonisolated public init(@ViewBuilder primary: () -> Primary, @ViewBuilder secondary: () -> Secondary) { (self.primary, self.secondary) = (primary(), secondary()) }
    @Environment(\.arrangementViewStyle) private var style
    public var body: some View {
        let configuration = ArrangementViewStyleConfiguration(primary: .init(view: AnyView(primary)), secondary: .init(view: AnyView(secondary)))
        if let style { style.make(configuration) } else { SplitArrangement(configuration: configuration, axes: [.horizontal, .vertical]) }
    }
}
extension ArrangementView where Primary == ArrangementViewStyleConfiguration.Primary, Secondary == ArrangementViewStyleConfiguration.Secondary {
    nonisolated public init(_ configuration: ArrangementViewStyleConfiguration) { (primary, secondary) = (configuration.primary, configuration.secondary) }
}
public struct ArrangementViewStyleConfiguration {
    public struct Primary: View { let view: AnyView; public var body: some View { view } }
    public struct Secondary: View { let view: AnyView; public var body: some View { view } }
    public let primary: Primary, secondary: Secondary
}
@MainActor @preconcurrency public protocol ArrangementViewStyle {
    associatedtype Body: View
    typealias Configuration = ArrangementViewStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// The same as `split`.
public struct AutomaticArrangementViewStyle: ArrangementViewStyle {
    nonisolated public init() {}
    public func makeBody(configuration: Configuration) -> some View { SplitArrangement(configuration: configuration, axes: [.horizontal, .vertical]) }
}
/// Beside each other where there is more width than height, and one above the other elsewhere.
public struct SplitArrangementViewStyle: ArrangementViewStyle {
    var axes: Axis.Set = [.horizontal, .vertical]
    nonisolated public init() {}
    /// Along the other axis only the primary view shows.
    nonisolated public func axes(_ axes: Axis.Set) -> Self { var copy = self; copy.axes = axes; return copy }
    public func makeBody(configuration: Configuration) -> some View { SplitArrangement(configuration: configuration, axes: axes) }
}
/// The primary view on top of the secondary one.
public struct OverlayArrangementViewStyle: ArrangementViewStyle {
    var axes: Axis.Set = [.horizontal, .vertical]
    nonisolated public init() {}
    nonisolated public func axes(_ axes: Axis.Set) -> Self { var copy = self; copy.axes = axes; return copy }
    public func makeBody(configuration: Configuration) -> some View { OverlayArrangement(configuration: configuration, axes: axes) }
}
extension ArrangementViewStyle where Self == AutomaticArrangementViewStyle { nonisolated public static var automatic: Self { .init() } }
extension ArrangementViewStyle where Self == SplitArrangementViewStyle { nonisolated public static var split: Self { .init() } }
extension ArrangementViewStyle where Self == OverlayArrangementViewStyle { nonisolated public static var overlay: Self { .init() } }

extension GeometryProxy {
    /// Where the fold of a half open iPhone divides this view, if it runs across the axis.
    fileprivate func fold(across axis: Axis) -> ClosedRange<CGFloat>? {
        guard let frame = reservedRegions(kind: .division).first?.frame, (frame.height > frame.width) == (axis == .horizontal) else { return nil }
        let (start, end, length) = axis == .horizontal ? (frame.minX, frame.maxX, size.width) : (frame.minY, frame.maxY, size.height)
        return start > 0 && end < length ? start...end : nil
    }
}
private struct SplitArrangement: View {
    let configuration: ArrangementViewStyleConfiguration, axes: Axis.Set
    @Environment(\.deviceFold) private var fold
    var body: some View {
        GeometryReader { proxy in
            let axis = proxy.size.width > proxy.size.height ? Axis.horizontal : .vertical
            // A closed iPhone Duo on its side only has room for one.
            let isLow = fold.map { !$0.isOpen && $0.screen.width > $0.screen.height } ?? false
            SplitLayout(axis: axis, fold: proxy.fold(across: axis)) {
                configuration.primary
                if axes.contains(axis == .horizontal ? .horizontal : .vertical), !isLow { configuration.secondary }
            }
            .environment(\.splitArrangementAxis, axis)
        }
    }
}
private struct OverlayArrangement: View {
    let configuration: ArrangementViewStyleConfiguration, axes: Axis.Set
    var body: some View {
        GeometryReader { proxy in
            let isWide = proxy.size.width > proxy.size.height, axis = isWide ? Axis.horizontal : .vertical, fold = proxy.fold(across: axis)
            OverlayLayout(axis: axis, fold: fold) {
                if axes.contains(isWide ? .horizontal : .vertical) { configuration.secondary.environment(\.overlayArrangementZIndex, 0) }
                configuration.primary.environment(\.overlayArrangementZIndex, fold == nil ? 1 : 0)
            }
        }
    }
}
/// How much room a view wants in a split, by axis. The ratio is of the whole container.
private struct SplitWish {
    struct Range { var low: CGFloat?, ideal: CGFloat?, high: CGFloat? }
    var ratio: [Axis: Range] = [:], size: [Axis: Range] = [:], isFixed: Set<Axis> = []
    func keepsSize(along axis: Axis) -> Bool { isFixed.contains(axis) || ratio[axis]?.high != nil || size[axis]?.high != nil }
}
private struct SplitWishKey: LayoutValueKey { nonisolated(unsafe) static let defaultValue = SplitWish() }
private struct OverlayEdgeKey: LayoutValueKey { static let defaultValue: HorizontalEdge? = nil }
private struct SplitLayout: Layout {
    let axis: Axis
    var fold: ClosedRange<CGFloat>?
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    /// The length that a view asks for, if it does.
    private func wish(_ view: LayoutSubview, _ length: CGFloat, _ size: CGSize) -> CGFloat? {
        let wish = view[SplitWishKey.self]
        var result: CGFloat?
        if wish.isFixed.contains(axis) {
            let ideal = view.sizeThatFits(axis == .horizontal ? ProposedViewSize(width: nil, height: size.height) : ProposedViewSize(width: size.width, height: nil))
            result = axis == .horizontal ? ideal.width : ideal.height
        }
        for (range, unit) in [(wish.ratio[axis], length), (wish.size[axis], 1)] {
            guard let range else { continue }
            let start = range.ideal.map { $0 * unit } ?? result ?? length / 2
            result = min(max(start, (range.low ?? 0) * unit), range.high.map { $0 * unit } ?? .infinity)
        }
        return result.map { min(max($0, 0), length) }
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let length = axis == .horizontal ? bounds.width : bounds.height
        guard let first = subviews.first else { return }
        var share = length
        // The first view's wish counts, and then that of the second one. Without any, both get half.
        if subviews.count > 1 { share = wish(first, length, bounds.size) ?? wish(subviews[1], length, bounds.size).map { length - $0 } ?? length / 2 }
        // Both views go beside the fold, unless one has a fixed size or a largest one.
        var parts = [(0, share), (share, length - share)]
        if let fold, subviews.count > 1, !subviews.contains(where: { $0[SplitWishKey.self].keepsSize(along: axis) }) {
            parts = [(0, fold.lowerBound), (fold.upperBound, length - fold.upperBound)]
        }
        for (view, (start, part)) in zip(subviews, parts) {
            let frame = axis == .horizontal ? CGRect(x: bounds.minX + start, y: bounds.minY, width: part, height: bounds.height) : CGRect(x: bounds.minX, y: bounds.minY + start, width: bounds.width, height: part)
            view.place(at: CGPoint(x: frame.midX, y: frame.midY), anchor: .center, proposal: ProposedViewSize(frame.size))
        }
    }
}
private struct OverlayLayout: Layout {
    let axis: Axis, fold: ClosedRange<CGFloat>?
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { proposal.replacingUnspecifiedDimensions() }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let front = subviews.last else { return }
        let edge = front[OverlayEdgeKey.self] ?? (subviews.count > 1 ? subviews[0][OverlayEdgeKey.self].map { $0 == .leading ? .trailing : .leading } : nil)
        for (i, view) in subviews.enumerated() {
            var area = bounds
            // On both sides of a fold the front view is at the end: at the trailing side or below, unless it asks for the other side.
            if let fold, subviews.count > 1 {
                let isFirst = (i == subviews.count - 1) == (axis == .horizontal && edge == .leading)
                let (start, end) = isFirst ? (0, fold.lowerBound) : (fold.upperBound, axis == .horizontal ? bounds.width : bounds.height)
                area = axis == .horizontal ? CGRect(x: bounds.minX + start, y: bounds.minY, width: end - start, height: bounds.height) : CGRect(x: bounds.minX, y: bounds.minY + start, width: bounds.width, height: end - start)
            }
            view.place(at: area.origin, anchor: .topLeading, proposal: ProposedViewSize(area.size))
        }
    }
}
private struct SplitWishes<Content: View>: View {
    let content: Content, change: (inout SplitWish) -> Void
    var body: some View { let wish = { var wish = SplitWish(); change(&wish); return wish }(); content.layoutValue(key: SplitWishKey.self, value: wish) }
}
extension View {
    nonisolated public func arrangementViewStyle(_ style: some ArrangementViewStyle) -> some View {
        changeEnvironment(\.arrangementViewStyle, by: style) { $0 = AnyArrangementStyle { AnyView(ArrangementStyleBody(box: StyleBox(style: style), configuration: $0)) } }
    }
    /// How much of the container this view of a split gets, from 0 to 1.
    nonisolated public func splitArrangementLayoutRatio(_ ratio: CGFloat?) -> some View {
        SplitWishes(content: self) { if let ratio { $0.ratio = [.horizontal: .init(ideal: ratio), .vertical: .init(ideal: ratio)] } }
    }
    nonisolated public func splitArrangementLayoutRatio(minHorizontal: CGFloat? = nil, idealHorizontal: CGFloat? = nil, maxHorizontal: CGFloat? = nil, minVertical: CGFloat? = nil, idealVertical: CGFloat? = nil, maxVertical: CGFloat? = nil) -> some View {
        SplitWishes(content: self) { $0.ratio = [.horizontal: .init(low: minHorizontal, ideal: idealHorizontal, high: maxHorizontal), .vertical: .init(low: minVertical, ideal: idealVertical, high: maxVertical)] }
    }
    nonisolated public func splitArrangementLayoutSize(minWidth: CGFloat? = nil, idealWidth: CGFloat? = nil, maxWidth: CGFloat? = nil, minHeight: CGFloat? = nil, idealHeight: CGFloat? = nil, maxHeight: CGFloat? = nil) -> some View {
        SplitWishes(content: self) { $0.size = [.horizontal: .init(low: minWidth, ideal: idealWidth, high: maxWidth), .vertical: .init(low: minHeight, ideal: idealHeight, high: maxHeight)] }
    }
    /// The view of a split gets its ideal size.
    nonisolated public func splitArrangementFixedLayoutSize(horizontal: Bool = true, vertical: Bool = true) -> some View {
        SplitWishes(content: self) { if horizontal { $0.isFixed.insert(.horizontal) }; if vertical { $0.isFixed.insert(.vertical) } }
    }
    /// The side that a view of an overlay goes to where there is more width than height.
    nonisolated public func overlayArrangementEdge(_ edge: HorizontalEdge?) -> some View { layoutValue(key: OverlayEdgeKey.self, value: edge) }
}
struct AnyArrangementStyle { let make: @MainActor (ArrangementViewStyleConfiguration) -> AnyView }
private struct ArrangementStyleBody<S: ArrangementViewStyle>: View {
    var box: StyleBox<S>
    let configuration: ArrangementViewStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration).environment(\.arrangementViewStyle, nil) }
}
private struct ArrangementStyleKey: EnvironmentKey { static var defaultValue: AnyArrangementStyle? { nil } }
private struct SplitAxisKey: EnvironmentKey { static var defaultValue: Axis? { nil } }
private struct OverlayIndexKey: EnvironmentKey { static var defaultValue: Int { 0 } }
extension EnvironmentValues {
    var arrangementViewStyle: AnyArrangementStyle? { get { self[ArrangementStyleKey.self] } set { self[ArrangementStyleKey.self] = newValue } }
    /// How the views of a split lie. Nil outside of one.
    public var splitArrangementAxis: Axis? { get { self[SplitAxisKey.self] } set { self[SplitAxisKey.self] = newValue } }
    /// In an overlay, views with a higher number are in front.
    public var overlayArrangementZIndex: Int { get { self[OverlayIndexKey.self] } set { self[OverlayIndexKey.self] = newValue } }
}
