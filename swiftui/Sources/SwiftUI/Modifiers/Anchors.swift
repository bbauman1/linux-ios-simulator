import Foundation

/// A place in a view, that a `GeometryProxy` turns into its own coordinates.
public struct Anchor<Value> {
    /// In window coordinates, without the effects around the view. See `RenderContext.tilt`.
    let value: Value, tilt: ProjectionTransform?
    let moved: (Value, CGPoint) -> Value, tilted: (Value, ProjectionTransform) -> Value
    /// For an anchor from before the first layout: where the view turned out to be. `onAppear` of what such an anchor made runs with that anchor.
    var settled: (() -> (Value, ProjectionTransform?)?)?
    public struct Source {
        let make: (CGRect) -> Value, moved: (Value, CGPoint) -> Value, tilted: (Value, ProjectionTransform) -> Value
    }
}
extension Anchor: Equatable where Value: Equatable { public static func == (a: Self, b: Self) -> Bool { a.value == b.value && a.tilt == b.tilt } }
extension Anchor: Hashable where Value: Hashable { public func hash(into hasher: inout Hasher) { hasher.combine(value) } }
extension Anchor: @unchecked Sendable where Value: Sendable {}
extension Anchor.Source: @unchecked Sendable where Value: Sendable {}
extension Anchor.Source where Value == CGRect {
    public static func rect(_ rect: CGRect) -> Self { Self(make: { rect.offsetBy(dx: $0.minX, dy: $0.minY) }, moved: { $0.offsetBy(dx: $1.x, dy: $1.y) }, tilted: { $0.around($1) }) }
    public static var bounds: Self { Self(make: { $0 }, moved: { $0.offsetBy(dx: $1.x, dy: $1.y) }, tilted: { $0.around($1) }) }
}
extension Anchor.Source where Value == CGPoint {
    public static func point(_ point: CGPoint) -> Self { Self(make: { $0.origin + point }, moved: { $0 + $1 }, tilted: { $0.applying($1.values) }) }
    public static func unitPoint(_ point: UnitPoint) -> Self { Self(make: { CGPoint(x: $0.minX + $0.width * point.x, y: $0.minY + $0.height * point.y) }, moved: { $0 + $1 }, tilted: { $0.applying($1.values) }) }
    public static var topLeading: Self { unitPoint(.topLeading) }
    public static var top: Self { unitPoint(.top) }
    public static var topTrailing: Self { unitPoint(.topTrailing) }
    public static var leading: Self { unitPoint(.leading) }
    public static var center: Self { unitPoint(.center) }
    public static var trailing: Self { unitPoint(.trailing) }
    public static var bottomLeading: Self { unitPoint(.bottomLeading) }
    public static var bottom: Self { unitPoint(.bottom) }
    public static var bottomTrailing: Self { unitPoint(.bottomTrailing) }
}
extension GeometryProxy {
    public subscript<T>(anchor: Anchor<T>) -> T {
        let (place, placeTilt) = anchor.settled?() ?? (anchor.value, anchor.tilt)
        let value = ProjectionTransform.change(from: placeTilt, to: tilt).map { anchor.tilted(place, $0) } ?? place
        return anchor.moved(value, CGPoint(x: -origin.x, y: -origin.y))
    }
}
/// Reports where a view is drawn, once the layout is done.
final class AnchorItem: UnaryItem {
    struct Place: Equatable { var frame = CGRect.zero, tilt: ProjectionTransform? }
    let report: @MainActor (AnchorItem, Place, ViewHost) -> Void
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, report: @escaping @MainActor (AnchorItem, Place, ViewHost) -> Void) { self.report = report; super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        report(self, Place(frame: rect.offsetBy(dx: context.origin.x, dy: context.origin.y), tilt: context.tilt), context.host)
        return super.render(in: rect, p, context)
    }
}
/// What is modified can be several views, such as the rows of a comment and its answers. Each has an anchor of its own.
private struct AnchorView<Content: View, A, K: PreferenceKey>: View {
    let content: Content, source: Anchor<A>.Source, isOwn: Bool, change: (inout K.Value, Anchor<A>) -> Void
    /// The frames are known only after a first layout, which happens before anything is shown.
    @State private var places: [Int: AnchorItem.Place] = [:]
    @State private var shown = Shown()
    private final class Shown { var items: [Int: Weak] = [:], first: AnchorItem.Place?, firstID: Int? }
    private struct Weak { weak var item: AnchorItem? }
    var body: some View {
        let known = places
        let order = known.sorted { a, b in (a.value.frame.minY, a.value.frame.minX, a.key) < (b.value.frame.minY, b.value.frame.minX, b.key) }.map(\.value)
        var anchors = (order.isEmpty ? [.init()] : order).map { Anchor(value: source.make($0.frame), tilt: $0.tilt, moved: source.moved, tilted: source.tilted) }
        let _ = order.isEmpty ? anchors[0].settled = { [shown, source] in shown.first.map { (source.make($0.frame), $0.tilt) } } : ()
        content.modifyItems { [shown] base, id, env in
            AnchorItem(base, id: id, env: env) { item, new, host in
                shown.items[id] = Weak(item: item)
                if shown.first == nil || known.isEmpty && id == shown.firstID { (shown.first, shown.firstID) = (new, id) }
                guard known[id] != new else { return }
                host.scheduleAfterLayout {
                    var next = places.filter { shown.items[$0.key]?.item != nil }
                    next[id] = new
                    places = next
                }
            }
        }
        .transformPreference(K.self) { value in
            change(&value, anchors[0])
            for anchor in anchors.dropFirst() {
                guard isOwn else { change(&value, anchor); continue }
                K.reduce(value: &value) { var own = K.defaultValue; change(&own, anchor); return own }
            }
        }
    }
}
extension View {
    nonisolated public func anchorPreference<A, K: PreferenceKey>(key: K.Type = K.self, value: Anchor<A>.Source, transform: @escaping (Anchor<A>) -> K.Value) -> some View {
        AnchorView<Self, A, K>(content: self, source: value, isOwn: true) { $0 = transform($1) }
    }
    nonisolated public func transformAnchorPreference<A, K: PreferenceKey>(key: K.Type = K.self, value: Anchor<A>.Source, transform: @escaping (inout K.Value, Anchor<A>) -> Void) -> some View {
        AnchorView<Self, A, K>(content: self, source: value, isOwn: false, change: transform)
    }
    nonisolated public func overlayPreferenceValue<K: PreferenceKey, V: View>(_ key: K.Type = K.self, alignment: Alignment = .center, @ViewBuilder _ transform: @escaping (K.Value) -> V) -> some View {
        PreferenceDecoration<Self, K, V>(content: self, alignment: alignment, isBehind: false, make: transform)
    }
    nonisolated public func backgroundPreferenceValue<K: PreferenceKey, V: View>(_ key: K.Type = K.self, alignment: Alignment = .center, @ViewBuilder _ transform: @escaping (K.Value) -> V) -> some View {
        PreferenceDecoration<Self, K, V>(content: self, alignment: alignment, isBehind: true, make: transform)
    }
}
private struct PreferenceDecoration<Content: View, K: PreferenceKey, V: View>: View {
    let content: Content, alignment: Alignment, isBehind: Bool, make: (K.Value) -> V
    // Only the decoration follows the value. Drawing the content again could change the preference again, and never end.
    @State private var value = PreferenceValue(K.defaultValue)
    @State private var layouts = TextLayouts()
    @State private var revision = 0
    @ViewBuilder var body: some View {
        if K.self == Text.LayoutKey.self {
            let _ = revision
            let _ = layouts.onChange = { revision += 1 }
            DecorationView(content: content.transformEnvironment(\.textLayouts) { [layouts] in $0.append(layouts) }, decoration: make(layouts.value as! K.Value), alignment: alignment, isBehind: isBehind, layouts: layouts)
        } else { DecorationView(content: content.observePreference(K.self) { [value] in value.now = $0 }, decoration: PreferenceReader(value: value, make: make), alignment: alignment, isBehind: isBehind,
            // Apps count on what the content says from the start, such as with `anchor!`.
            prepare: { [value] in if let first = $0.preference(K.self) { value.now = first } }) }
    }
}
/// A preference of a view that stands in the view itself, such as in an overlay. Only what reads it with `_force` follows it.
public struct _PreferenceValue<Key: PreferenceKey> {
    fileprivate let value: PreferenceValue<Key.Value>
    public func _force<T: View>(@ViewBuilder _ transform: @escaping (Key.Value) -> T) -> _PreferenceReadingView<Key, T> { .init(value: self, transform: transform) }
}
public struct _PreferenceReadingView<Key: PreferenceKey, Content: View>: View {
    let value: _PreferenceValue<Key>, transform: (Key.Value) -> Content
    public init(value: _PreferenceValue<Key>, @ViewBuilder transform: @escaping (Key.Value) -> Content) { (self.value, self.transform) = (value, transform) }
    public var body: some View { PreferenceReader(value: value.value, make: transform) }
}
extension PreferenceKey {
    /// Hands over a preference unread to the view that sets it.
    nonisolated public static func _delay<T: View>(@ViewBuilder _ transform: @escaping (_PreferenceValue<Self>) -> T) -> some View { DelayedPreference<Self, T>(make: transform) }
}
private struct DelayedPreference<K: PreferenceKey, V: View>: View {
    let make: (_PreferenceValue<K>) -> V
    @State private var value = PreferenceValue(K.defaultValue)
    @State private var layouts = TextLayouts()
    @ViewBuilder var body: some View {
        let content = make(_PreferenceValue(value: value))
        if K.self == Text.LayoutKey.self {
            let _ = layouts.onChange = { [value, unowned layouts] in value.now = layouts.value as! K.Value }
            DecorationView(content: content.transformEnvironment(\.textLayouts) { [layouts] in $0.append(layouts) }, decoration: EmptyView(), alignment: .center, isBehind: false, layouts: layouts)
        } else { content.observePreference(K.self) { [value] in value.now = $0 } }
    }
}
private final class PreferenceValue<Value>: ObservableObject { @Published var now: Value; init(_ value: Value) { now = value } }
private struct PreferenceReader<Value, V: View>: View {
    @ObservedObject var value: PreferenceValue<Value>
    let make: (Value) -> V
    var body: some View { make(value.now) }
}
extension Anchor.Source {
    /// Several places in one value.
    public init<T>(_ all: [Anchor<T>.Source]) where Value == [T] { self.init(make: { rect in all.map { $0.make(rect) } }, moved: { values, by in zip(all, values).map { $0.moved($1, by) } }, tilted: { values, by in zip(all, values).map { $0.tilted($1, by) } }) }
    public init<T>(_ anchor: Anchor<T>.Source?) where Value == T? { self.init(make: { anchor?.make($0) }, moved: { value, by in value.flatMap { anchor?.moved($0, by) } }, tilted: { value, by in value.flatMap { anchor?.tilted($0, by) } }) }
}
