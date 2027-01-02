@MainActor @preconcurrency
public protocol View {
    associatedtype Body: View
    @ViewBuilder @MainActor @preconcurrency var body: Body { get }
}

extension Never: View {
    public var body: Never { fatalError() }
}

/// A view that the runtime handles directly instead of calling `body`.
@MainActor
protocol PrimitiveView {
    func makeNode(_ context: NodeContext) -> Node
}
extension View where Body == Never {
    public var body: Never { fatalError("\(Self.self) has no body") }
}

public struct EmptyView: View, PrimitiveView {
    public typealias Body = Never
    nonisolated public init() {}
    func makeNode(_ context: NodeContext) -> Node { EmptyNode(context) }
}

public struct TupleView<T>: View, PrimitiveView {
    public typealias Body = Never
    nonisolated(unsafe) public var value: T
    nonisolated(unsafe) let views: [any View]
    nonisolated public init(_ value: T) {
        self.value = value
        views = Mirror(reflecting: value).children.compactMap { $0.value as? any View }
    }
    nonisolated init(value: T, views: [any View]) {
        self.value = value
        self.views = views
    }
    func makeNode(_ context: NodeContext) -> Node { TupleNode<T>(context) }
}

final class TupleNode<T>: Node {
    override var isList: Bool { true }
    private var nodes: [Node] = []
    override var children: [Node] { nodes }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        for (index, child) in look(view, as: TupleView<T>.self, { $0.pointee.views }).enumerated() {
            let node = reconcile(index < nodes.count ? nodes[index] : nil, child, env)
            if index < nodes.count { nodes[index] = node } else { nodes.append(node) }
        }
    }
}

extension Optional: View where Wrapped: View {
    public typealias Body = Never
}
extension Optional: PrimitiveView where Wrapped: View {
    func makeNode(_ context: NodeContext) -> Node { OptionalNode<Wrapped>(context) }
}
final class OptionalNode<Wrapped: View>: Node {
    override var isExchangeable: Bool { true }
    private var child: Node?
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        if let wrapped = apart({ look(view, as: Wrapped?.self) { $0.pointee.map { $0 as any View } } }) {
            child = reconcile(child, wrapped, env)
        } else {
            child?.unmount()
            child = nil
        }
    }
}

public struct _ConditionalContent<TrueContent: View, FalseContent: View>: View, PrimitiveView {
    public typealias Body = Never
    enum Storage { case first(TrueContent), second(FalseContent) }
    let storage: Storage
    func makeNode(_ context: NodeContext) -> Node { ConditionalNode<TrueContent, FalseContent>(context) }
}
final class ConditionalNode<A: View, B: View>: Node {
    override var isExchangeable: Bool { true }
    private var child: Node?
    private var isFirst = true
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        // The two branches never share identity, even when they hold the same type.
        func show(_ content: any View, first: Bool) {
            if first != isFirst {
                child?.unmount()
                child = nil
                isFirst = first
            }
            child = reconcile(child, content, env)
        }
        let (content, first): (any View, Bool) = apart {
            look(view, as: _ConditionalContent<A, B>.self) {
                switch $0.pointee.storage {
                case .first(let content): (content, true)
                case .second(let content): (content, false)
                }
            }
        }
        show(content, first: first)
    }
}

public struct AnyView: View, PrimitiveView {
    public typealias Body = Never
    let view: any View
    nonisolated public init<V: View>(_ view: V) { self.view = (view as? AnyView)?.view ?? view }
    nonisolated public init(erasing view: some View) { self.init(view) }
    /// Nil if the value isn't a view.
    public init?(_fromValue value: Any) {
        guard let view = value as? any View else { return nil }
        self.init(view)
    }
    func makeNode(_ context: NodeContext) -> Node { ProxyNode(context) { ($0 as! AnyView).view } }
}

public struct Group<Content> { let content: Content }
extension Group {
    /// For builders of other things than views, such as the pins of a map.
    @_spi(Builders) public init(_content: Content) { content = _content }
    @_spi(Builders) public var _content: Content { content }
}
extension Group: View where Content: View {
    public typealias Body = Never
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
}
extension Group: PrimitiveView where Content: View {
    func makeNode(_ context: NodeContext) -> Node { ProxyNode(context) { ($0 as! Group<Content>).content } }
}

/// A node that stands for exactly one other view.
final class ProxyNode: Node {
    private let content: (any View) -> any View
    private var child: Node?
    init(_ context: NodeContext, content: @escaping (any View) -> any View) {
        self.content = content
        super.init(context)
    }
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        child = reconcile(child, apart { content(view) }, env)
    }
}

@resultBuilder
public struct ViewBuilder {
    public static func buildExpression<Content: View>(_ content: Content) -> Content { content }
    public static func buildBlock() -> EmptyView { EmptyView() }
    public static func buildBlock<Content: View>(_ content: Content) -> Content { content }
    @_disfavoredOverload
    public static func buildBlock<each Content: View>(_ content: repeat each Content) -> TupleView<(repeat each Content)> {
        var views: [any View] = []
        repeat views.append(each content)
        return TupleView(value: (repeat each content), views: views)
    }
    public static func buildIf<Content: View>(_ content: Content?) -> Content? { content }
    public static func buildEither<T: View, F: View>(first: T) -> _ConditionalContent<T, F> { .init(storage: .first(first)) }
    public static func buildEither<T: View, F: View>(second: F) -> _ConditionalContent<T, F> { .init(storage: .second(second)) }
    public static func buildLimitedAvailability<Content: View>(_ content: Content) -> AnyView { AnyView(content) }
}
