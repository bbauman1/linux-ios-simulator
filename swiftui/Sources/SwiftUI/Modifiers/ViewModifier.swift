import Foundation

@MainActor @preconcurrency
public protocol ViewModifier {
    associatedtype Body: View
    typealias Content = _ViewModifier_Content<Self>
    @ViewBuilder @MainActor @preconcurrency func body(content: Content) -> Body
}
/// Stands for the modified view inside a modifier's `body`.
public struct _ViewModifier_Content<Modifier: ViewModifier>: View, PrimitiveView {
    public typealias Body = Never
    let view: any View
    func makeNode(_ context: NodeContext) -> Node { ProxyNode(context) { ($0 as! Self).view } }
}
public struct ModifiedContent<Content, Modifier> {
    public var content: Content
    public var modifier: Modifier
    public init(content: Content, modifier: Modifier) { (self.content, self.modifier) = (content, modifier) }
}
extension ModifiedContent: View where Content: View, Modifier: ViewModifier {
    public typealias Body = Never
}
extension ModifiedContent: PrimitiveView where Content: View, Modifier: ViewModifier {
    func makeNode(_ context: NodeContext) -> Node { ProxyNode(context) {
        let view = $0 as! Self
        return ModifierBody(box: ModifierBox(modifier: view.modifier), content: _ViewModifier_Content(view: view.content))
    } }
}
struct ModifierBox<Modifier: ViewModifier>: DynamicPropertyBox { var modifier: Modifier }
struct ModifierBody<Modifier: ViewModifier>: View {
    var box: ModifierBox<Modifier>
    let content: _ViewModifier_Content<Modifier>
    var body: some View { box.modifier.body(content: content) }
}
public struct EmptyModifier: ViewModifier {
    public static let identity = Self()
    public init() {}
    public func body(content: Content) -> some View { content }
}
extension ModifierBody: AnimatableContainer { var animatable: Any { get { box.modifier } set { box.modifier = newValue as! Modifier } } }
extension View {
    nonisolated public func modifier<T: ViewModifier>(_ modifier: T) -> ModifiedContent<Self, T> { ModifiedContent(content: self, modifier: modifier) }
}
