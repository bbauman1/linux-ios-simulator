import Foundation

/// The visible part of a scroll view, as it was last laid out, in window coordinates.
@MainActor final class ScrollViewport {
    let visible: CGRect, /* How much higher it gets once a large title is gone. */ titleRoom: CGFloat, position: CGPoint, limit: CGPoint, axes: Axis.Set, isRightToLeft: Bool, move: (CGPoint) -> Void
    init(visible: CGRect, titleRoom: CGFloat = 0, position: CGPoint, limit: CGPoint, axes: Axis.Set, isRightToLeft: Bool = false, move: @escaping (CGPoint) -> Void) {
        self.titleRoom = titleRoom
        (self.visible, self.position, self.limit, self.axes, self.isRightToLeft, self.move) = (visible, position, limit, axes, isRightToLeft, move)
    }
    /// Scrolls until a place is where the anchor asks for, or without one, only as far as it takes to see it.
    func show(_ rect: CGRect, at anchor: UnitPoint?) {
        func offset(_ low: CGFloat, _ length: CGFloat, _ start: CGFloat, _ room: CGFloat, _ now: CGFloat, _ limit: CGFloat, _ anchor: CGFloat?, more: CGFloat = 0) -> CGFloat {
            var change: CGFloat = 0
            // Scrolling takes a large title away, so the place is found in the area above it too.
            if let anchor { change = low + length * anchor - (start - more) - (room + more) * anchor }
            else if low < start || length > room { change = low - start + more }
            else if low + length > start + room { change = low + length - start - room }
            return min(max(now + change, 0), limit)
        }
        var new = position
        if axes.contains(.vertical) { new.y = offset(rect.minY, rect.height, visible.minY, visible.height, position.y, limit.y, anchor?.y, more: titleRoom) }
        if axes.contains(.horizontal) {
            // The position counts from the right edge there.
            new.x = isRightToLeft ? offset(-rect.maxX, rect.width, -visible.maxX, visible.width, position.x, limit.x, anchor.map { 1 - $0.x })
                : offset(rect.minX, rect.width, visible.minX, visible.width, position.x, limit.x, anchor?.x)
        }
        move(new)
    }
}
/// Where the views with an id were last drawn.
@MainActor final class ScrollPlaces {
    typealias Place = (rect: CGRect, viewport: ScrollViewport?)
    var places: [AnyHashable: (rect: CGRect, viewport: ScrollViewport?)] = [:]
    /// In which layout each place was noted.
    private var layouts: [AnyHashable: Int] = [:]
    private var depths: [AnyHashable: Int] = [:]
    /// How many views with an id are around the one being drawn.
    static var depth = 0
    /// Lazy containers know where the rows are that were not drawn.
    private var containers: [ObjectIdentifier: (AnyHashable, _ building: Bool) -> Place?] = [:]
    weak var host: ViewHost?, outer: ScrollPlaces?
    nonisolated init() {}
    /// The headers of sections made in a ForEach, by the section's id. A row with the same id comes first.
    private var headers: [AnyHashable: Place] = [:]
    func record(_ key: AnyHashable, _ rect: CGRect, _ context: RenderContext, isHeader: Bool = false) {
        host = context.host
        if isHeader {
            headers[key] = (rect, context.viewport)
            outer?.record(key, rect, context, isHeader: true)
            return
        }
        // Of several views with the same id the outermost counts: a page, not a mark in a page's chart. Then the first.
        if layouts[key] != context.host.layoutCount || Self.depth < depths[key] ?? 0 {
            places[key] = (rect, context.viewport)
            (layouts[key], depths[key]) = (context.host.layoutCount, Self.depth)
        }
        outer?.record(key, rect, context)
    }
    func find(in item: LazyLinesItem, _ memory: LazyMemory, _ context: RenderContext, _ rect: CGRect) {
        host = context.host
        containers[ObjectIdentifier(memory)] = { [weak item, weak memory, origin = context.origin, viewport = context.viewport] key, building in
            guard let item, memory != nil, let place = item.place(of: key, in: rect, building: building) else { return nil }
            return (place.offsetBy(dx: origin.x, dy: origin.y), viewport)
        }
        outer?.find(in: item, memory, context, rect)
    }
    private func place(of id: AnyHashable) -> Place? {
        if let place = places[id], layouts[id] == host?.layoutCount {
            // A list's row around a view counts, not the view inside its margins.
            for find in containers.values { if let row = find(id, false), row.rect.insetBy(dx: -0.5, dy: -0.5).contains(place.rect) { return row } }
            return place
        }
        for find in containers.values { if let place = find(id, false) { return place } }
        if let place = places[id] ?? headers[id] { return place }
        for find in containers.values { if let place = find(id, true) { return place } }
        return nil
    }
    func scroll(to id: AnyHashable, _ anchor: UnitPoint?) {
        let transaction = Transaction.current
        // Rows that were added just before the call have to be laid out first.
        func show(_ tries: Int) {
            host?.scheduleAfterLayout { [weak self] in
                guard let place = self?.place(of: id) else { return }
                withTransaction(transaction) { place.viewport?.show(place.rect, at: anchor) }
                // Rows on the way there may turn out to be higher or lower than assumed.
                if tries > 0, self?.containers.isEmpty == false { show(tries - 1) }
            }
        }
        show(3)
    }
}
final class ScrollPlaceItem: UnaryItem {
    let places: ScrollPlaces, key: AnyHashable
    init(_ base: LayoutItem, id: Int, env: EnvironmentValues, places: ScrollPlaces, key: AnyHashable) { (self.places, self.key) = (places, key); super.init(base, id: id, env: env) }
    override func render(in rect: CGRect, _ p: ProposedViewSize, _ context: RenderContext) -> [RenderNode] {
        places.record(key, rect.offsetBy(dx: context.origin.x, dy: context.origin.y), context, isHeader: section?.role == .header)
        ScrollPlaces.depth += 1
        defer { ScrollPlaces.depth -= 1 }
        return super.render(in: rect, p, context)
    }
}
private struct ScrollPlacesKey: EnvironmentKey { static var defaultValue: ScrollPlaces? { nil } }
extension EnvironmentValues { var scrollPlaces: ScrollPlaces? { get { self[ScrollPlacesKey.self] } set { self[ScrollPlacesKey.self] = newValue } } }

@MainActor public struct ScrollViewProxy {
    let places: ScrollPlaces
    nonisolated public func scrollTo<ID: Hashable>(_ id: ID, anchor: UnitPoint? = nil) {
        nonisolated(unsafe) let id = AnyHashable(id)
        MainActor.assumeIsolated { places.scroll(to: id, anchor) }
    }
}
public struct ScrollViewReader<Content: View>: View {
    public var content: (ScrollViewProxy) -> Content
    @State private var places = ScrollPlaces()
    public init(@ViewBuilder content: @escaping (ScrollViewProxy) -> Content) { self.content = content }
    public var body: some View { content(ScrollViewProxy(places: places)).environment(\.scrollPlaces, places) }
}

/// What happens to the keyboard when the user scrolls. `interactively` waits until the finger reaches it. So does `automatic`, outside of lists.
public struct ScrollDismissesKeyboardMode: Hashable, Sendable {
    let name: String
    public static let automatic = Self(name: "automatic"), immediately = Self(name: "immediately"), interactively = Self(name: "interactively"), never = Self(name: "never")
}
private struct DismissKey: EnvironmentKey { static var defaultValue: ScrollDismissesKeyboardMode { .automatic } }
private struct MinimumLinesKey: EnvironmentKey { static var defaultValue: Int { 1 } }
private struct ClipKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    public var scrollDismissesKeyboardMode: ScrollDismissesKeyboardMode { get { self[DismissKey.self] } set { self[DismissKey.self] = newValue } }
    var scrollDismissesKeyboard: ScrollDismissesKeyboardMode { scrollDismissesKeyboardMode }
    /// How many lines texts keep room for.
    var minimumLines: Int { get { self[MinimumLinesKey.self] } set { self[MinimumLinesKey.self] = newValue } }
    var scrollClipDisabled: Bool { get { self[ClipKey.self] } set { self[ClipKey.self] = newValue } }
}
extension View {
    nonisolated public func scrollDismissesKeyboard(_ mode: ScrollDismissesKeyboardMode) -> some View { environment(\.scrollDismissesKeyboardMode, mode) }
    nonisolated public func scrollClipDisabled(_ disabled: Bool = true) -> some View { environment(\.scrollClipDisabled, disabled) }
}
