import Foundation

/// One way in which a view that is not there yet, or not any more, differs from one that is.
@_spi(Host) public indirect enum TransitionPart: Hashable, Sendable {
    case opacity
    case blur(CGFloat)
    case scale(x: CGFloat, y: CGFloat, anchor: UnitPoint)
    case offset(CGSize)
    /// Moves by the view's own size.
    case move(Edge)
    /// Moves by a part of the window's size.
    case window(Edge, CGFloat)
    /// Shows only this much of the top, in rounded corners. The first child is the shadow, which shrinks along.
    case unroll(height: CGFloat, cornerRadius: CGFloat)
    /// Leaves out this part of the bottom at first, and less and less of it. The shadow shrinks along, as with `unroll`.
    /// With `isAbove` what is left stays at the bottom, for a menu above its button. That comes after the `scale`, and moves its anchor along.
    case cut(CGFloat, cornerRadius: CGFloat, isAbove: Bool)
    /// Glass that comes out of another piece this far away. Its content fades, and the glass does not.
    case glass(offset: CGSize, scale: CGFloat)
    /// Glass that turns into another view's, and that view's middle, seen from its own. What lies on it goes there in the first
    /// half of the change, smaller and blurred, without its glass.
    case turnInto(offset: CGSize)
    /// The other side of it: glass grows out of this rectangle, in the view's own coordinates. What lies on it follows in the second half.
    case turnFrom(CGRect)
    /// Glass that stays, while other pieces come out of it or go back: for a moment it is larger, and what lies on it is blurred.
    /// The number counts the changes in its container.
    case swell(Int)
    /// Panels of glass grow out of this rectangle, in the view's own coordinates. Their contents keep their size, and stay
    /// in the middle or at the top left corner.
    case grow(from: CGRect, isCentred: Bool)
    /// A menu comes out of its button, whose rectangle this is, as a round drop of glass that falls a little too far, or
    /// goes back into it. Its content keeps its size, in the middle.
    case drop(from: CGRect, height: CGFloat, isUp: Bool, isLeaving: Bool)
    /// The whole window, `full`, grows out of a rectangle. Both are in the view's own coordinates.
    case zoom(from: CGRect, full: CGRect, cornerRadius: CGFloat)
    /// The view's own shadow comes and goes.
    case shadow
    /// Darkens the view with this much black.
    case dim(Double)
    /// The app's own, until it is laid out, and after that.
    case custom(CustomTransition)
    case blend(TransitionBlend)
    /// A part with an animation of its own.
    case timed(TransitionPart, Animation)
}
@_spi(Host) public struct NodeTransition: Hashable, Sendable {
    public var insertion: [TransitionPart], removal: [TransitionPart]
    /// Replaces the animation of the change.
    public var animation: Animation?
    /// Each view inside comes and goes by itself, because there are several pieces of glass.
    var goesInside = false
    /// Chosen by the container of the glass, not by the app.
    var isFromGlass = false
    /// The one for going, if it isn't the same as the one for coming.
    var removalAnimation: Animation?? = nil
    /// How the view goes in a change with this animation. A transition's own modifiers can say something else.
    func animation(leaving: Bool, in change: Animation?) -> Animation? {
        (leaving ? removalAnimation ?? animation : animation) ?? (leaving ? removal : insertion).reduce(change) { if case .blend(let b) = $1, let change = b.change { change($0) } else { $0 } }
            // Outside of an animation, the parts that bring one still move.
            ?? (leaving ? removal : insertion).lazy.compactMap { if case .timed(_, let own) = $0 { own } else { nil } }.first
    }
    static let standard = NodeTransition(insertion: [.opacity], removal: [.opacity])
}
extension NodeTransition { fileprivate var leaving: Animation? { removalAnimation ?? animation } }
public struct AnyTransition: Sendable {
    let value: NodeTransition
    private init(_ value: NodeTransition) { self.value = value }
    private init(_ parts: [TransitionPart]) { value = NodeTransition(insertion: parts, removal: parts) }

    public static let identity = AnyTransition([]), opacity = AnyTransition([.opacity])
    public static var scale: AnyTransition { scale(scale: 0) }
    public static func scale(_ scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { self.scale(scale: scale, anchor: anchor) }
    public static func scale(scale: CGFloat, anchor: UnitPoint = .center) -> AnyTransition { .init([.scale(x: scale, y: scale, anchor: anchor)]) }
    public static func offset(_ offset: CGSize) -> AnyTransition { .init([.offset(offset)]) }
    public static func offset(x: CGFloat = 0, y: CGFloat = 0) -> AnyTransition { offset(CGSize(width: x, height: y)) }
    public static func move(edge: Edge) -> AnyTransition { .init([.move(edge)]) }
    public static var slide: AnyTransition { asymmetric(insertion: move(edge: .leading), removal: move(edge: .trailing)) }
    public static func push(from edge: Edge) -> AnyTransition {
        let opposite: Edge = switch edge { case .top: .bottom; case .bottom: .top; case .leading: .trailing; case .trailing: .leading }
        return asymmetric(insertion: move(edge: edge).combined(with: .opacity), removal: move(edge: opposite).combined(with: .opacity))
    }
    public static var blurReplace: AnyTransition { .init([.opacity, .blur(8), .scale(x: 0.95, y: 0.95, anchor: .center)]) }
    public static func asymmetric(insertion: AnyTransition, removal: AnyTransition) -> AnyTransition {
        .init(NodeTransition(insertion: insertion.value.insertion, removal: removal.value.removal, animation: insertion.value.animation, removalAnimation: .some(removal.value.leaving)))
    }
    public func combined(with other: AnyTransition) -> AnyTransition {
        let comes = Self.join((value.insertion, value.animation), (other.value.insertion, other.value.animation)), goes = Self.join((value.removal, value.leaving), (other.value.removal, other.value.leaving))
        return .init(NodeTransition(insertion: comes.parts, removal: goes.parts, animation: comes.animation, removalAnimation: .some(goes.animation)))
    }
    /// Each side keeps its own animation, and one without any follows the change.
    private static func join(_ a: (parts: [TransitionPart], animation: Animation?), _ b: (parts: [TransitionPart], animation: Animation?)) -> (parts: [TransitionPart], animation: Animation?) {
        func timed(_ side: (parts: [TransitionPart], animation: Animation?)) -> [TransitionPart]? {
            guard let animation = side.animation else { return side.parts }
            let own = side.parts.compactMap { part -> TransitionPart? in
                switch part {
                case .opacity, .blur, .scale, .offset, .move: .timed(part, animation)
                case .timed: part
                default: nil
                }
            }
            return own.count == side.parts.count ? own : nil
        }
        guard a.animation != b.animation, let first = timed(a), let second = timed(b) else { return (a.parts + b.parts, a.animation ?? b.animation) }
        return (first + second, nil)
    }
    public func animation(_ animation: Animation?) -> AnyTransition { var copy = value; (copy.animation, copy.removalAnimation) = (animation, nil); return .init(copy) }
    static func parts(insertion: [TransitionPart], removal: [TransitionPart]) -> AnyTransition { .init(NodeTransition(insertion: insertion, removal: removal)) }
}
extension View {
    /// How the view comes and goes when that happens in an animation. The default is a fade.
    @ViewBuilder nonisolated public func transition(_ transition: AnyTransition) -> some View {
        if transition.value.hasCustom, Self.self is any MaybeSeveralViews.Type {
            ChildrenReader(self) { children in ForEach(children) { CustomTransitionView(content: $0, transition: transition.value) } }
        } else if transition.value.hasCustom { CustomTransitionView(content: self, transition: transition.value) } else { builtInTransition(transition) }
    }
    private func builtInTransition(_ transition: AnyTransition) -> some View {
        modifyItems { base, id, env in
            let isRTL = env.layoutDirection == .rightToLeft
            var value = transition.value
            (value.insertion, value.removal) = (value.insertion.mirrored(isRTL), value.removal.mirrored(isRTL))
            return EffectItem(base, id: id, env: env) { [value] in $0.transition = value }
        }
    }
}
extension [TransitionPart] {
    /// The drawing side only knows left and right.
    func mirrored(_ isRTL: Bool) -> Self {
        guard isRTL else { return self }
        func flip(_ edge: Edge) -> Edge { edge == .leading ? .trailing : edge == .trailing ? .leading : edge }
        return map {
            switch $0 {
            case .move(let edge): .move(flip(edge))
            case .window(let edge, let part): .window(flip(edge), part)
            case .timed(.move(let edge), let animation): .timed(.move(flip(edge)), animation)
            default: $0
            }
        }
    }
}
extension Animation {
    /// Sheets, covers and the keyboard, coming and going. Measured frame by frame on iOS 18.0 and 27.2: a spring with an angular frequency of 18 and no bounce.
    static let present = Animation.spring(response: 2 * .pi / 18, dampingFraction: 1)
    /// Alerts and choices, measured on iOS 18.0
    static let question = Animation.spring(response: 2 * .pi / 22.5, dampingFraction: 1)
    /// A page that comes or goes in a navigation stack: like a sheet on iOS 18.0, and quicker on 27.2.
    static func push(onGlass: Bool) -> Animation { onGlass ? .spring(response: 2 * .pi / 22, dampingFraction: 1) : .present }
    /// Rows of a list, whatever animation the app asks for. Measured on iOS 18.0 and 27.2.
    static func rows(onGlass: Bool) -> Animation { onGlass ? .spring(response: 0.3, dampingFraction: 1) : .easeInOut(duration: 0.3) }
    /// A search field at the top that opens or closes. Measured on iOS 18.0 and 27.2 with test app 03.
    static func search(onGlass: Bool) -> Animation { onGlass ? .spring(response: 0.349, dampingFraction: 0.8) : .easeInOut(duration: 0.3) }
    /// An estimate by eye.
    static let snap = Animation.spring(response: 0.39, dampingFraction: 1)
    static let sheetTurnsSolid = Animation.easeInOut(duration: 0.3)
    static let control = Animation.spring(response: 0.3, dampingFraction: 0.9)
    /// On glass, menus go a little too far and settle.
    static let glassMenuOpen = Animation.interpolatingSpring(mass: 1, stiffness: 278, damping: 25.3, initialVelocity: 0), glassMenuClose = Animation.spring(response: 0.416, dampingFraction: 1)
    /// Fitted to a recording of a pull-down menu on iOS 18.0.
    static let menuOpen = Animation.spring(response: 2 * .pi / 20, dampingFraction: 0.8), menuClose = Animation.spring(response: 2 * .pi / 19, dampingFraction: 1)
    /// A submenu that opens over its menu, or closes. Fitted to a recording on iOS 18.0. What is below it fades 0.13 seconds later.
    static let submenu = Animation.spring(response: 2 * .pi / 15.5, dampingFraction: 0.85), submenuDim = Animation.spring(response: 2 * .pi / 15.5, dampingFraction: 1).delay(0.13)
    /// A view with a context menu grows while a finger rests on it. Measured on both.
    static let rest = Animation.spring(response: 2 * .pi / 8, dampingFraction: 1)
}
/// What a search does to the rest of its bar. Measured on iOS 18.0 and 27.2 with test app 03.
extension AnyTransition {
    /// The bar's buttons and small title are gone long before the field takes their place, and come back in the middle of its way.
    static func besideSearch(onGlass: Bool) -> AnyTransition {
        .asymmetric(insertion: .opacity.animation(onGlass ? .easeInOut(duration: 0.15).delay(0.11) : .easeOut(duration: 0.11).delay(0.1)),
                    removal: .opacity.animation(onGlass ? .easeOut(duration: 0.1).delay(0.02) : .linear(duration: 0.06)))
    }
    /// The large title moves with the field. On iOS 27 it comes back fully visible from under the status bar.
    static func aboveSearch(onGlass: Bool) -> AnyTransition {
        let beside = besideSearch(onGlass: onGlass)
        return .asymmetric(insertion: onGlass ? .offset(y: -104) : .offset(y: -89).combined(with: beside), removal: .offset(y: onGlass ? -104 : -89).combined(with: beside))
    }
}
