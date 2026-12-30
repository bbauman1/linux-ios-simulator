@_spi(Host) import SwiftUI
import UIKit
// UIKit's gesture recognizers on SwiftUI views. Each one sits on a view that UIKit finds only when a finger comes down on the
// SwiftUI view: HostView puts these views into each other the way the SwiftUI views are, and touches go on from them to HostView.

@preconcurrency @MainActor public protocol UIGestureRecognizerRepresentable {
    associatedtype UIGestureRecognizerType: UIGestureRecognizer
    associatedtype Coordinator = Void
    typealias Context = UIGestureRecognizerRepresentableContext<Self>
    typealias CoordinateSpaceConverter = UIGestureRecognizerRepresentableCoordinateSpaceConverter
    func makeUIGestureRecognizer(context: Context) -> UIGestureRecognizerType
    func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context)
    func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context)
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator
}
extension UIGestureRecognizerRepresentable {
    public func updateUIGestureRecognizer(_ recognizer: UIGestureRecognizerType, context: Context) {}
    public func handleUIGestureRecognizerAction(_ recognizer: UIGestureRecognizerType, context: Context) {}
}
extension UIGestureRecognizerRepresentable where Coordinator == Void { public func makeCoordinator(converter: CoordinateSpaceConverter) -> Void {} }

@MainActor public struct UIGestureRecognizerRepresentableContext<Representable: UIGestureRecognizerRepresentable> {
    public let coordinator: Representable.Coordinator, converter: UIGestureRecognizerRepresentableCoordinateSpaceConverter
}
@MainActor public struct UIGestureRecognizerRepresentableCoordinateSpaceConverter {
    weak var place: RecognizerPlace?
    private var recognizer: UIGestureRecognizer? { place?.recognizer }
    public var localLocation: CGPoint { location(in: .local) }
    public var localTranslation: CGPoint? { translation(in: .local) }
    public var localVelocity: CGPoint? { velocity(in: .local) }
    public func location(in space: some CoordinateSpaceProtocol) -> CGPoint {
        guard let host = place?.host, let recognizer else { return .zero }
        return convert(point: recognizer.location(in: host), to: space)
    }
    // The spaces of SwiftUI views differ only in where they start here, so distances stay the same.
    public func translation(in space: some CoordinateSpaceProtocol) -> CGPoint? { (recognizer as? UIPanGestureRecognizer)?.translation(in: place?.host) }
    public func velocity(in space: some CoordinateSpaceProtocol) -> CGPoint? { (recognizer as? UIPanGestureRecognizer)?.velocity(in: place?.host) }
    public func convert(globalPoint: CGPoint, to space: some CoordinateSpaceProtocol) -> CGPoint { convert(point: globalPoint, to: space) }
    private func convert(point: CGPoint, to space: some CoordinateSpaceProtocol) -> CGPoint {
        guard let place, let host = place.host else { return point }
        return host.host.convert(point, to: space.coordinateSpace, ofRecognizer: place)
    }
}
extension View {
    /// Adds a gesture recognizer of UIKit to the view.
    nonisolated public func gesture<R: UIGestureRecognizerRepresentable>(_ representable: R) -> some View { RecognizerView(content: self, holder: GestureHolder(representable)) }
}

/// Has a gesture recognizer and the size and place of its SwiftUI view.
@MainActor final class RecognizerPlace: UIView, _SIMActing {
    weak var host: HostView?
    var recognizer: UIGestureRecognizer?, act: () -> Void = {}
    override init(frame: CGRect) { super.init(frame: frame); isOpaque = false; _simUseAction(self) }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    /// Only HostView finds it.
    override func point(inside point: CGPoint, with event: UIEvent?) -> Bool { false }
    func _acted() { act() }
}
/// Takes the place away when its view goes. Not part of the generic class, because our own compiler crashes on its isolated deinit.
@MainActor private final class PlaceRemover {
    var place: RecognizerPlace?
    isolated deinit {
        guard let place = place else { return }
        place.act = {}
        place.host?.recognizerCount -= 1
        // The views inside belong to other gesture recognizers, which put them in their places at the next touch.
        for v in place.subviews { v.removeFromSuperview() }
        place.removeFromSuperview()
    }
}
/// Lives as long as the view is in the tree.
@MainActor private final class RecognizerKeeper<R: UIGestureRecognizerRepresentable> {
    private let remover = PlaceRemover()
    private var made: (place: RecognizerPlace, recognizer: R.UIGestureRecognizerType, context: R.Context)?
    func update(_ representable: R, _ host: HostView?) -> RecognizerPlace {
        let now = made ?? make(representable, host)
        made = now
        now.place.act = { [recognizer = now.recognizer, context = now.context] in representable.handleUIGestureRecognizerAction(recognizer, context: context) }
        representable.updateUIGestureRecognizer(now.recognizer, context: now.context)
        return now.place
    }
    private func make(_ representable: R, _ host: HostView?) -> (RecognizerPlace, R.UIGestureRecognizerType, R.Context) {
        let place = RecognizerPlace(frame: .zero), converter = R.CoordinateSpaceConverter(place: place)
        place.host = host
        remover.place = place
        let context = R.Context(coordinator: representable.makeCoordinator(converter: converter), converter: converter)
        let recognizer = representable.makeUIGestureRecognizer(context: context)
        recognizer.addTarget(place, action: Selector("simActed"))
        place.recognizer = recognizer
        place.addGestureRecognizer(recognizer)
        host?.recognizerCount += 1
        return (place, recognizer, context)
    }
}
private struct RecognizerView<Content: View, R: UIGestureRecognizerRepresentable>: View {
    let content: Content
    var holder: GestureHolder<R>
    @State private var keeper = RecognizerKeeper<R>()
    @Environment(\._uiHost) private var host
    var body: some View { content._recognizer(keeper.update(holder.gesture, host.view), isEnabled: true) }
}
extension HostView {
    /// The innermost of the views with gesture recognizers under a finger, after putting them into each other and in their places.
    func recognizerPlace(at point: CGPoint) -> UIView? {
        guard recognizerCount > 0 else { return nil }
        var outer: (view: UIView, origin: CGPoint) = (self, .zero)
        for (token, frame, hasTapInside) in host.recognizers(at: point).reversed() {
            guard let place = token as? RecognizerPlace else { continue }
            // A button is pressed without the taps of the views around it
            if hasTapInside, place.recognizer is UITapGestureRecognizer { continue }
            if place.superview !== outer.view { outer.view.addSubview(place) }
            let new = CGRect(x: frame.minX - outer.origin.x, y: frame.minY - outer.origin.y, width: frame.width, height: frame.height)
            if place.frame != new { place.frame = new }
            outer = (place, frame.origin)
        }
        return outer.view === self ? nil : outer.view
    }
}
