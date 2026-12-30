@_spi(Host) import SwiftUI
import UIKit
// UIKit's gesture recognizers on SwiftUI views. They are attached to the HostView, which asks the tree whose turn it is.

@MainActor @preconcurrency public protocol UIGestureRecognizerRepresentable {
    associatedtype UIGestureRecognizerType: UIGestureRecognizer
    associatedtype Coordinator = Void
    typealias Context = UIGestureRecognizerRepresentableContext<Self>
    typealias CoordinateSpaceConverter = UIGestureRecognizerRepresentableCoordinateSpaceConverter
    func makeUIGestureRecognizer(context: Context) -> UIGestureRecognizerType
    func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context)
    func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context)
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator
}
extension UIGestureRecognizerRepresentable {
    public func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context) {}
    public func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context) {}
}
extension UIGestureRecognizerRepresentable where Coordinator == Void { public func makeCoordinator(converter: CoordinateSpaceConverter) -> Void {} }

@MainActor @preconcurrency public struct UIGestureRecognizerRepresentableContext<Representable: UIGestureRecognizerRepresentable> {
    public let coordinator: Representable.Coordinator
    public let converter: Representable.CoordinateSpaceConverter
}
/// Tells where the recognizer's fingers are, seen from the SwiftUI view that it is on.
@MainActor @preconcurrency public struct UIGestureRecognizerRepresentableCoordinateSpaceConverter {
    let target: Target
    public var localLocation: CGPoint { location(in: .local) }
    public var localTranslation: CGPoint? { translation(in: .local) }
    public var localVelocity: CGPoint? { velocity(in: .local) }
    public func location(in space: some CoordinateSpaceProtocol) -> CGPoint {
        guard let recognizer = target.recognizer, let view = recognizer.view else { return .zero }
        return convert(globalPoint: recognizer.location(in: view), to: space)
    }
    /// Spaces only differ in where they start, so distances are the same in all of them.
    public func translation(in space: some CoordinateSpaceProtocol) -> CGPoint? { (target.recognizer as? UIPanGestureRecognizer).map { $0.translation(in: $0.view) } }
    public func velocity(in space: some CoordinateSpaceProtocol) -> CGPoint? { (target.recognizer as? UIPanGestureRecognizer).map { $0.velocity(in: $0.view) } }
    public func convert(globalPoint: CGPoint, to space: some CoordinateSpaceProtocol) -> CGPoint {
        guard let proxy = target.proxy else { return globalPoint }
        // A frame starts at the same place in both, so the difference is that between the two spaces.
        let global = proxy.frame(in: .global).origin, own = proxy.frame(in: space).origin
        return CGPoint(x: globalPoint.x - global.x + own.x, y: globalPoint.y - global.y + own.y)
    }
}

/// Lives as long as the view with the gesture is in the tree.
@MainActor final class Target {
    var recognizer: UIGestureRecognizer?, coordinator: Any?, act: () -> Void = {}
    var proxy: GeometryProxy?
    fileprivate weak var host: HostView?
    private static let register: Void = _simMembers(Target.self, ["fire"], ["fire": { target, _ in target.act() }])
    func update<R: UIGestureRecognizerRepresentable>(_ representable: R, _ environment: EnvironmentValues) -> UIGestureRecognizer {
            let converter = UIGestureRecognizerRepresentableCoordinateSpaceConverter(target: self)
        let own = coordinator as? R.Coordinator ?? representable.makeCoordinator(converter: converter)
        coordinator = own
        let context = R.Context(coordinator: own, converter: converter)
        let recognizer = self.recognizer as? R.UIGestureRecognizerType ?? representable.makeUIGestureRecognizer(context: context)
        if self.recognizer == nil {
            _ = Self.register
            self.recognizer = recognizer
            recognizer.addTarget(self, action: Selector("fire"))
            host = environment._uiHost.view
            host?.represent(recognizer)
        }
        act = { [unowned recognizer] in representable.handleUIGestureRecognizerAction(recognizer, context: context) }
        representable.updateUIGestureRecognizer(recognizer, context: context)
        return recognizer
    }
}
extension Target {
    /// The coordinator may keep the converter, which keeps this.
    fileprivate func end() {
        if let recognizer { host?.forget(recognizer) }
        act = {}; coordinator = nil; proxy = nil; recognizer = nil
    }
}
/// Ends the target, which its own coordinator may keep.
@MainActor private final class Owner {
    let target = Target()
    isolated deinit { target.end() }
}
private struct Recognized<Content: View, R: UIGestureRecognizerRepresentable>: View {
    let content: Content
    var representable: DynamicBox<R>
    @State private var owner = Owner()
    @Environment(\.self) private var environment
    init(content: Content, representable: R) { self.content = content; self.representable = DynamicBox(representable) }
    var body: some View {
        let target = owner.target, recognizer = target.update(representable.value, environment)
        content.background { GeometryReader { proxy in keep(proxy, target) } }.recognized(by: recognizer)
    }
    private func keep(_ proxy: GeometryProxy, _ target: Target) -> some View { target.proxy = proxy; return SwiftUI.Color.clear.allowsHitTesting(false) }
}
extension View {
    nonisolated public func gesture(_ representable: some UIGestureRecognizerRepresentable) -> some View { MainActor.assumeIsolated { Recognized(content: self, representable: representable) } }
}
