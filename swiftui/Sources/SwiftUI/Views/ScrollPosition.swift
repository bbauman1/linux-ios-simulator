import Foundation

/// Where a scroll view is, or should go.
public struct ScrollPosition: Equatable, Sendable {
    enum Target: Equatable, @unchecked Sendable { case edge(Edge), id(AnyHashable, UnitPoint?), x(CGFloat), y(CGFloat), point(CGPoint) }
    /// A scroll that was asked for. The number tells a second request for the same place from the first.
    struct Request: Equatable, Sendable {
        let target: Target, number: Int, transaction: Transaction
        static func == (a: Self, b: Self) -> Bool { a.number == b.number && a.target == b.target }
    }
    var request: Request?
    var visible: Visible?
    struct Visible: Equatable, @unchecked Sendable { let id: AnyHashable }
    public internal(set) var isPositionedByUser = false
    public init() {}
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self) {}
    public init<ID: Hashable & Sendable>(id: ID, anchor: UnitPoint? = nil) { go(.id(AnyHashable(id), anchor)) }
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self, edge: Edge) { go(.edge(edge)) }
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self, point: CGPoint) { go(.point(point)) }
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self, x: CGFloat, y: CGFloat) { go(.point(CGPoint(x: x, y: y))) }
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self, x: CGFloat) { go(.x(x)) }
    public init<ID: Hashable & Sendable>(idType: ID.Type = ID.self, y: CGFloat) { go(.y(y)) }
    public init(edge: Edge) { go(.edge(edge)) }
    public init(point: CGPoint) { go(.point(point)) }
    public init(x: CGFloat, y: CGFloat) { go(.point(CGPoint(x: x, y: y))) }
    public init(x: CGFloat) { go(.x(x)) }
    public init(y: CGFloat) { go(.y(y)) }
    private mutating func go(_ target: Target) {
        request = Request(target: target, number: (request?.number ?? 0) + 1, transaction: .current)
        isPositionedByUser = false
    }
    public mutating func scrollTo(edge: Edge) { go(.edge(edge)) }
    public mutating func scrollTo<ID: Hashable & Sendable>(id: ID, anchor: UnitPoint? = nil) { go(.id(AnyHashable(id), anchor)) }
    public mutating func scrollTo(point: CGPoint) { go(.point(point)) }
    public mutating func scrollTo(x: CGFloat, y: CGFloat) { go(.point(CGPoint(x: x, y: y))) }
    public mutating func scrollTo(x: CGFloat) { go(.x(x)) }
    public mutating func scrollTo(y: CGFloat) { go(.y(y)) }
    /// What was asked for last. Nil once the user has scrolled.
    private var target: Target? { isPositionedByUser ? nil : request?.target }
    public var edge: Edge? { if case .edge(let edge) = target { edge } else { nil } }
    public var point: CGPoint? { if case .point(let point) = target { point } else { nil } }
    public var x: CGFloat? { if case .x(let x) = target { x } else { point?.x } }
    public var y: CGFloat? { if case .y(let y) = target { y } else { point?.y } }
    public var viewID: (any Hashable & Sendable)? { (visible?.id.base ?? { if case .id(let id, _) = target { id.base } else { nil } }()).flatMap { hashable($0) } }
    public func viewID<T: Hashable & Sendable>(type: T.Type) -> T? { viewID as? T }
}
/// Sendable cannot be tested at run time. Every id came in as a Sendable value.
private func hashable(_ value: Any) -> (any Hashable & Sendable)? {
    guard let value = value as? any Hashable else { return nil }
    return unsafeBitCast(value, to: (any Hashable & Sendable).self)
}

public struct ScrollGeometry: Equatable, Sendable {
    /// Minus the top inset while the content is at its top.
    public var contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets
    /// Includes the parts under the bars.
    public var containerSize: CGSize
    public init(contentOffset: CGPoint, contentSize: CGSize, contentInsets: EdgeInsets, containerSize: CGSize) {
        (self.contentOffset, self.contentSize, self.contentInsets, self.containerSize) = (contentOffset, contentSize, contentInsets, containerSize)
    }
    public var visibleRect: CGRect { CGRect(origin: contentOffset, size: containerSize) }
    public var bounds: CGRect {
        CGRect(x: contentOffset.x + contentInsets.leading, y: contentOffset.y + contentInsets.top, width: max(0, containerSize.width - contentInsets.width), height: max(0, containerSize.height - contentInsets.height))
    }
}
public enum ScrollPhase: Hashable, Sendable {
    case idle, tracking, interacting, decelerating, animating
    public var isScrolling: Bool { self != .idle }
}
public struct ScrollPhaseChangeContext {
    public let geometry: ScrollGeometry
    #if canImport(CoreGraphics)
    /// Not measured.
    public var velocity: CGVector? { nil }
    #endif
}

/// What an app wants to know about the next scroll view inside a view. The same object stays while the closures change.
@MainActor final class ScrollObserver {
    var geometry: ((ScrollGeometry) -> Void)?, phase: ((ScrollPhase, ScrollPhase, ScrollGeometry) -> Void)?, outer: ScrollObserver?
    var targets: (([(id: AnyHashable, part: Double)]) -> Void)?
    var wantsTargets: Bool { targets != nil || outer?.wantsTargets == true }
    nonisolated init() {}
    func report(_ new: [(id: AnyHashable, part: Double)]) { targets?(new); outer?.report(new) }
    func report(_ new: ScrollGeometry) { geometry?(new); outer?.report(new) }
    func report(_ old: ScrollPhase, _ new: ScrollPhase, _ now: ScrollGeometry) { phase?(old, new, now); outer?.report(old, new, now) }
}
@MainActor final class ScrollPositionLink {
    var change: ((inout ScrollPosition) -> Void) -> Void = { _ in }
    nonisolated init() {}
}
struct ScrollPlacement: Equatable {
    var position: ScrollPosition, anchor: UnitPoint?, link: ScrollPositionLink
    static func == (a: Self, b: Self) -> Bool { a.position.request == b.position.request && a.anchor == b.anchor && a.link === b.link && a.position.isPositionedByUser == b.position.isPositionedByUser }
}
struct ScrollAnchors: Equatable { var initial: UnitPoint?, sizeChanges: UnitPoint?, alignment: UnitPoint? }
public struct ScrollAnchorRole: Hashable, Sendable { let name: String; public static let initialOffset = Self(name: "initialOffset"), sizeChanges = Self(name: "sizeChanges"), alignment = Self(name: "alignment") }
public struct ScrollBounceBehavior: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic"), always = Self(name: "always"), basedOnSize = Self(name: "basedOnSize") }

/// Settings for the next scroll view inside. Its content starts without them.
struct ScrollSettings {
    var observer: ScrollObserver?, placement: ScrollPlacement?, anchors = ScrollAnchors()
}
private struct ScrollSettingsKey: EnvironmentKey { static var defaultValue: ScrollSettings { ScrollSettings() } }
private struct ScrollDisabledKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct BounceXKey: EnvironmentKey { static var defaultValue: ScrollBounceBehavior { .automatic } }
private struct BounceYKey: EnvironmentKey { static var defaultValue: ScrollBounceBehavior { .automatic } }
extension EnvironmentValues {
    var scrollSettings: ScrollSettings { get { self[ScrollSettingsKey.self] } set { self[ScrollSettingsKey.self] = newValue } }
    var scrollObserver: ScrollObserver? { get { scrollSettings.observer } set { scrollSettings.observer = newValue } }
    var scrollPlacement: ScrollPlacement? { get { scrollSettings.placement } set { scrollSettings.placement = newValue } }
    var scrollAnchors: ScrollAnchors { get { scrollSettings.anchors } set { scrollSettings.anchors = newValue } }
    public var isScrollEnabled: Bool { get { !self[ScrollDisabledKey.self] } set { self[ScrollDisabledKey.self] = !newValue } }
    public var horizontalScrollBounceBehavior: ScrollBounceBehavior { get { self[BounceXKey.self] } set { self[BounceXKey.self] = newValue } }
    public var verticalScrollBounceBehavior: ScrollBounceBehavior { get { self[BounceYKey.self] } set { self[BounceYKey.self] = newValue } }
}
private struct GeometryChange<T: Equatable>: ViewModifier {
    let transform: (ScrollGeometry) -> T, action: (T, T) -> Void
    @State private var observer = ScrollObserver()
    @State private var last = Last()
    @Environment(\.scrollObserver) private var outer
    @MainActor final class Last { var value: T?; nonisolated init() {} }
    func body(content: Content) -> some View {
        let _ = observer.outer = outer
        let _ = observer.geometry = { [last] in
            let new = transform($0), old = last.value
            guard new != old else { return }
            last.value = new
            action(old ?? new, new)
        }
        content.environment(\.scrollObserver, observer)
    }
}
private struct PhaseChange: ViewModifier {
    let action: (ScrollPhase, ScrollPhase, ScrollPhaseChangeContext) -> Void
    @State private var observer = ScrollObserver()
    @Environment(\.scrollObserver) private var outer
    func body(content: Content) -> some View {
        let _ = observer.outer = outer
        let _ = observer.phase = { action($0, $1, ScrollPhaseChangeContext(geometry: $2)) }
        content.environment(\.scrollObserver, observer)
    }
}
private struct TargetVisibilityChange<ID: Hashable>: ViewModifier {
    let threshold: Double, action: ([ID]) -> Void
    @State private var observer = ScrollObserver()
    @State private var last = Last()
    @Environment(\.scrollObserver) private var outer
    @MainActor final class Last { var ids: [ID]?; nonisolated init() {} }
    func body(content: Content) -> some View {
        let _ = observer.outer = outer
        let _ = observer.targets = { [last] in
            let new = $0.compactMap { $0.part >= threshold ? $0.id.base as? ID : nil }
            guard new != last.ids else { return }
            last.ids = new
            action(new)
        }
        content.environment(\.scrollObserver, observer)
    }
}
private struct PositionModifier: ViewModifier {
    @Binding var position: ScrollPosition
    let anchor: UnitPoint?
    @State private var link = ScrollPositionLink()
    func body(content: Content) -> some View {
        let _ = link.change = { change in
            var new = position
            change(&new)
            if new != position { position = new }
        }
        content.environment(\.scrollPlacement, ScrollPlacement(position: position, anchor: anchor, link: link))
    }
}
/// The older form, whose binding holds the id of the view at the anchor.
private struct PositionIDModifier<ID: Hashable>: ViewModifier {
    @Binding var id: ID?
    let anchor: UnitPoint?
    @State private var link = ScrollPositionLink()
    @State private var asked = Asked()
    /// The last id that went either way, so that a report of the scroll view isn't taken for a request.
    @MainActor final class Asked { var id: ID?, position = ScrollPosition(); nonisolated init() {} }
    func body(content: Content) -> some View {
        let _ = {
            if let id, id != asked.id {
                asked.position.request = .init(target: .id(AnyHashable(id), anchor ?? .topLeading), number: (asked.position.request?.number ?? 0) + 1, transaction: .current)
            }
            asked.id = id
            link.change = { change in
                var new = asked.position
                new.visible = asked.id.map { .init(id: AnyHashable($0)) }
                change(&new)
                let seen = new.visible?.id.base as? ID
                if let seen, seen != asked.id { asked.id = seen; id = seen }
            }
        }()
        content.environment(\.scrollPlacement, ScrollPlacement(position: asked.position, anchor: anchor, link: link))
    }
}
extension View {
    nonisolated public func onScrollGeometryChange<T: Equatable>(for type: T.Type, of transform: @escaping (ScrollGeometry) -> T, action: @escaping (_ oldValue: T, _ newValue: T) -> Void) -> some View { modifier(GeometryChange(transform: transform, action: action)) }
    nonisolated public func onScrollPhaseChange(_ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase) -> Void) -> some View { modifier(PhaseChange { old, new, _ in action(old, new) }) }
    nonisolated public func onScrollPhaseChange(_ action: @escaping (_ oldPhase: ScrollPhase, _ newPhase: ScrollPhase, _ context: ScrollPhaseChangeContext) -> Void) -> some View { modifier(PhaseChange(action: action)) }
    /// Says which views with an id show at least this much of themselves, from the top to the end.
    nonisolated public func onScrollTargetVisibilityChange<ID: Hashable>(idType: ID.Type, threshold: Double = 0.5, _ action: @escaping ([ID]) -> Void) -> some View { modifier(TargetVisibilityChange(threshold: threshold, action: action)) }
    nonisolated public func scrollPosition(_ position: Binding<ScrollPosition>, anchor: UnitPoint? = nil) -> some View { modifier(PositionModifier(position: position, anchor: anchor)) }
    nonisolated public func scrollPosition<ID: Hashable>(id: Binding<ID?>, anchor: UnitPoint? = nil) -> some View { modifier(PositionIDModifier(id: id, anchor: anchor)) }
    nonisolated public func defaultScrollAnchor(_ anchor: UnitPoint?) -> some View { environment(\.scrollAnchors, ScrollAnchors(initial: anchor, sizeChanges: anchor, alignment: anchor)) }
    nonisolated public func defaultScrollAnchor(_ anchor: UnitPoint?, for role: ScrollAnchorRole) -> some View {
        transformEnvironment(\.scrollAnchors) {
            switch role {
            case .initialOffset: $0.initial = anchor
            case .sizeChanges: $0.sizeChanges = anchor
            default: $0.alignment = anchor
            }
        }
    }
    nonisolated public func scrollBounceBehavior(_ behavior: ScrollBounceBehavior, axes: Axis.Set = .vertical) -> some View {
        transformEnvironment(\.horizontalScrollBounceBehavior) { if axes.contains(.horizontal) { $0 = behavior } }
            .transformEnvironment(\.verticalScrollBounceBehavior) { if axes.contains(.vertical) { $0 = behavior } }
    }
    nonisolated public func scrollDisabled(_ disabled: Bool) -> some View { transformEnvironment(\.isScrollEnabled) { $0 = $0 && !disabled } }
}
/// What a scroll view remembers from its last layout, to tell what changed.
@MainActor final class ScrollMemory {
    var isBelowOther: Binding<Bool>?
    var request: ScrollPosition.Request?, limit: CGPoint?, geometry: ScrollGeometry?, seen: CGPoint?
    private var phase = ScrollPhase.idle
    var observer: ScrollObserver?, showsBars = true, flashes = 0
    func enter(_ new: ScrollPhase) {
        guard new != phase, let geometry else { return }
        let old = phase
        phase = new
        observer?.report(old, new, geometry)
    }
    /// The finger moves the content, unless it moves on by itself.
    func moved() { if phase == .idle || phase == .tracking { enter(.interacting) } }
    private var animation = 0
    /// The app scrolls, which counts as a phase of its own if it is animated.
    func animates(from old: CGPoint, to new: CGPoint) {
        let transaction = Transaction.current
        guard observer != nil, old != new, !transaction.disablesAnimations, let duration = transaction.animation?.duration, duration > 0 else { return }
        enter(.animating)
        animation += 1
        DispatchQueue.main.asyncAfter(deadline: .now() + duration) { [weak self, animation] in
            MainActor.assumeIsolated { if let self, self.animation == animation, self.phase == .animating { self.enter(.idle) } }
        }
    }
    let places = ScrollPlaces()
    nonisolated init() {}
}
