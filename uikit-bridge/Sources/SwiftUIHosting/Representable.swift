@_spi(Host) import SwiftUI
import UIKit
// UIKit views and view controllers inside SwiftUI. The tree has an empty view with a marker in their place, and HostView
// puts the UIKit view wherever the marker is drawn.

@preconcurrency @MainActor public struct UIViewRepresentableContext<Representable: UIViewRepresentable> {
    public let coordinator: Representable.Coordinator
    public nonisolated(unsafe) internal(set) var transaction: Transaction
    public internal(set) var environment: EnvironmentValues
}
extension UIViewRepresentableContext {
    /// Changes UIKit's views with the animation of the change in SwiftUI, or at once if it has none.
    public func animate(changes: () -> Void, completion: (() -> Void)? = nil) { transaction._animate(changes, completion) }
}
@preconcurrency @MainActor public protocol UIViewRepresentable: View where Body == _RepresentedView {
    associatedtype UIViewType: UIView
    associatedtype Coordinator = Void
    typealias Context = UIViewRepresentableContext<Self>
    typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions
    func makeUIView(context: Context) -> UIViewType
    func updateUIView(_ uiView: UIViewType, context: Context)
    static func dismantleUIView(_ uiView: UIViewType, coordinator: Coordinator)
    func makeCoordinator() -> Coordinator
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize?
}
/// Nobody outside of SwiftUI can make other options than none.
public struct _PlatformViewRepresentableLayoutOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
}
extension UIViewRepresentable {
    public static func dismantleUIView(_ uiView: UIViewType, coordinator: Coordinator) {}
    public func sizeThatFits(_ proposal: ProposedViewSize, uiView: UIViewType, context: Context) -> CGSize? { nil }
    public var body: _RepresentedView {
        _RepresentedView(maker: Maker { env in
            let coordinator = makeCoordinator()
            @MainActor func context(_ e: EnvironmentValues) -> Context { Context(coordinator: coordinator, transaction: e._changeTransaction, environment: e) }
            let view = makeUIView(context: context(env))
            return Made(view: view, controller: nil, coordinator: coordinator, dismantle: { Self.dismantleUIView(view, coordinator: coordinator) })
        } update: { made, env in
            let view = made.view as! UIViewType, context = Context(coordinator: made.coordinator as! Coordinator, transaction: env._changeTransaction, environment: env)
            updateUIView(view, context: context)
            made.size = { sizeThatFits($0, uiView: view, context: context) }
        })
    }
}
extension UIViewRepresentable where Coordinator == Void { public func makeCoordinator() -> Void {} }

@preconcurrency @MainActor public struct UIViewControllerRepresentableContext<Representable: UIViewControllerRepresentable> {
    public let coordinator: Representable.Coordinator
    public nonisolated(unsafe) internal(set) var transaction: Transaction
    public internal(set) var environment: EnvironmentValues
}
extension UIViewControllerRepresentableContext {
    /// Changes UIKit's views with the animation of the change in SwiftUI, or at once if it has none.
    public func animate(changes: () -> Void, completion: (() -> Void)? = nil) { transaction._animate(changes, completion) }
}
@preconcurrency @MainActor public protocol UIViewControllerRepresentable: View where Body == _RepresentedView {
    associatedtype UIViewControllerType: UIViewController
    associatedtype Coordinator = Void
    typealias Context = UIViewControllerRepresentableContext<Self>
    typealias LayoutOptions = _PlatformViewRepresentableLayoutOptions
    func makeUIViewController(context: Context) -> UIViewControllerType
    func updateUIViewController(_ uiViewController: UIViewControllerType, context: Context)
    static func dismantleUIViewController(_ uiViewController: UIViewControllerType, coordinator: Coordinator)
    func makeCoordinator() -> Coordinator
    func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: UIViewControllerType, context: Context) -> CGSize?
}
extension UIViewControllerRepresentable {
    public static func dismantleUIViewController(_ uiViewController: UIViewControllerType, coordinator: Coordinator) {}
    public func sizeThatFits(_ proposal: ProposedViewSize, uiViewController: UIViewControllerType, context: Context) -> CGSize? { nil }
    public var body: _RepresentedView {
        _RepresentedView(maker: Maker { env in
            let coordinator = makeCoordinator()
            let controller = makeUIViewController(context: Context(coordinator: coordinator, transaction: env._changeTransaction, environment: env))
            return Made(view: controller.view, controller: controller, coordinator: coordinator, dismantle: { Self.dismantleUIViewController(controller, coordinator: coordinator) })
        } update: { made, env in
            let controller = made.controller as! UIViewControllerType
            let context = Context(coordinator: made.coordinator as! Coordinator, transaction: env._changeTransaction, environment: env)
            updateUIViewController(controller, context: context)
            made.size = { sizeThatFits($0, uiViewController: controller, context: context) }
        })
    }
}
extension UIViewControllerRepresentable where Coordinator == Void { public func makeCoordinator() -> Void {} }

// MARK: How it works

extension Transaction {
    @MainActor fileprivate func _animate(_ changes: () -> Void, _ completion: (() -> Void)?) {
        if let animation, !disablesAnimations { UIView.animate(animation, changes: changes, completion: completion) } else { changes(); completion?() }
    }
}

extension UIView {
    /// The first view in here that can take the keyboard, or the one that has it
    var _focusable: UIView? { canBecomeFirstResponder ? self : subviews.lazy.compactMap(\._focusable).first }
    var _firstResponder: UIView? { isFirstResponder ? self : subviews.lazy.compactMap(\._firstResponder).first }
}

@MainActor final class Made {
    let view: UIView, controller: UIViewController?, coordinator: Any, dismantle: () -> Void
    var size: (ProposedViewSize) -> CGSize? = { _ in nil }
    var environment = EnvironmentValues()  // the latest
    /// The content size that the last layout saw, and what to do when the view has another one
    var measured: CGSize?, onResize: (() -> Void)?
    func checkSize() {
        guard let measured, controller == nil, view.intrinsicContentSize != measured else { return }
        self.measured = view.intrinsicContentSize
        onResize?()
    }
    let id = "_SIMView-" + UUID().uuidString
    /// What `focused` around the view last asked for, and what tells it when the person moves the keyboard
    private var wantsFocus = false, listeners: [NSObjectProtocol] = []
    /// Returns what to change, if anything.
    func follow(_ focus: Binding<Bool>?) -> Bool? {
        guard let focus else { return nil }
        if listeners.isEmpty {
            for (name, begins) in [(UITextField.textDidBeginEditingNotification, true), (UITextView.textDidBeginEditingNotification, true), (UITextField.textDidEndEditingNotification, false), (UITextView.textDidEndEditingNotification, false)] {
                listeners.append(NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { [weak self] note in
                    MainActor.assumeIsolated {
                        guard let self, let editor = note.object as? UIView, editor.isDescendant(of: self.view), let focus = self.environment.focusBinding, focus.wrappedValue != begins else { return }
                        self.wantsFocus = begins
                        focus.wrappedValue = begins
                    }
                })
            }
        }
        let wants = focus.wrappedValue
        guard wants != wantsFocus else { return nil }
        wantsFocus = wants
        return wants
    }
    isolated deinit { listeners.forEach(NotificationCenter.default.removeObserver) }
    init(view: UIView, controller: UIViewController?, coordinator: Any, dismantle: @escaping () -> Void) {
        self.view = view; self.controller = controller; self.coordinator = coordinator; self.dismantle = dismantle
    }
}
struct Maker {
    let make: @MainActor (EnvironmentValues) -> Made, update: @MainActor (Made, EnvironmentValues) -> Void
    init(_ make: @escaping @MainActor (EnvironmentValues) -> Made, update: @escaping @MainActor (Made, EnvironmentValues) -> Void) { self.make = make; self.update = update }
}
/// Lives as long as the view is in the tree.
@MainActor private final class Holder {
    var made: Made?
    private var writtenTraits: [UITrait] = []
    weak var host: HostView?
    func update(_ maker: Maker, _ env: EnvironmentValues) -> Made {
        let before = HostView.current
        HostView.current = env
        let m = made ?? maker.make(env)
        m.environment = env
        writtenTraits = env._writeTraits(to: m.view, before: writtenTraits)
        maker.update(m, env)
        HostView.current = before
        host?.environments[m.id] = env
        let focus = m.follow(env.focusBinding)
        if let focus { host?.focusing[m.id] = focus }
        if made != nil { HostView.pass(env, to: m.view) }
        guard made == nil else { return m }
        made = m
        if let c = m.controller {
            _simDismissOutside(c) { [weak m] in
                guard let env = m?.environment, env.isPresented else { return false }
                env.dismiss()
                return true
            }
        }
        host = env._uiHost.view
        host?.embedded[m.id] = m.view
        host?.resizing[m.id] = { [weak m] in m?.checkSize() }
        host?.environments[m.id] = env
        if let focus { host?.focusing[m.id] = focus }
        if let c = m.controller {
            var next: UIResponder? = host
            while let r = next, !(r is UIViewController) { next = r.next }
            if let parent = next as? UIViewController { parent.addChild(c); c.didMove(toParent: parent) }
        }
        return m
    }
    isolated deinit {
        guard let m = made else { return }
        host?.embedded[m.id] = nil
        host?.resizing[m.id] = nil
        host?.environments[m.id] = nil
        host?.focusing[m.id] = nil
        if let c = m.controller { c.willMove(toParent: nil); m.view.removeFromSuperview(); c.removeFromParent() } else { m.view.removeFromSuperview() }
        m.dismantle()
    }
}
public struct _RepresentedView: View {
    let maker: Maker
    @State private var holder = Holder()
    @Environment(\.self) private var environment
    init(maker: Maker) { self.maker = maker }
    public var body: some View {
        let made = holder.update(maker, environment)
        return Sized(made: made).accessibilityElement(children: .ignore).accessibilityIdentifier(made.id)._tellingCoveredEdges()
    }
}
/// Lays the view out again when its content has another size, without an update of the view.
private struct Sized: View {
    let made: Made
    @State private var turn = 0
    var body: some View {
        let _ = made.onResize = { turn += 1 }
        ViewLayout(made: made, turn: turn) { SwiftUI.Color.clear }
    }
}
private struct ViewLayout: Layout {
    let made: Made, turn: Int
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { MainActor.assumeIsolated { size(proposal) } }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for s in subviews { s.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size)) }
    }
    @MainActor private func size(_ proposal: ProposedViewSize) -> CGSize {
        let v = made.view
        if made.controller == nil { made.measured = v.intrinsicContentSize }
        if let own = made.size(proposal) { return own }
        if made.controller != nil { return CGSize(width: proposal.width ?? 10, height: proposal.height ?? 10) }
        // Its content's size where it has one. It stretches to fill the space unless it insists on that size.
        func side(_ content: CGFloat, _ offered: CGFloat?, _ axis: NSLayoutConstraint.Axis) -> CGFloat {
            guard content >= 0 else { return offered ?? 10 }
            guard let offered else { return content }
            if offered > content { return v.contentHuggingPriority(for: axis).rawValue >= 750 ? content : offered }
            return v.contentCompressionResistancePriority(for: axis).rawValue >= 750 ? content : offered
        }
        let content = v.intrinsicContentSize
        let width = side(content.width, proposal.width, .horizontal)
        var height = content.height
        // Text that gets less than the width of its one line wraps, and needs more height.
        if width > 0, width < content.width, height >= 0, v is UILabel || v is UITextView {
            height = v.sizeThatFits(CGSize(width: width, height: .greatestFiniteMagnitude)).height
        }
        return CGSize(width: width, height: side(height, proposal.height, .vertical))
    }
}
