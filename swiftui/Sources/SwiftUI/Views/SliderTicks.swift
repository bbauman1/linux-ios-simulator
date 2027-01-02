import Foundation

public protocol SliderTickContent<Value> {
    associatedtype Value: BinaryFloatingPoint
    associatedtype Body: RandomAccessCollection = [SliderTick<Value>] where Body.Element == SliderTick<Value>
    var body: Body { get }
}
/// A mark below a slider. Its label is for assistive apps and is not drawn.
public struct SliderTick<V: BinaryFloatingPoint>: SliderTickContent, Identifiable, Comparable {
    public typealias Value = V
    public struct ID: Hashable { let value: V }
    let value: V
    public var id: ID { ID(value: value) }
    public var body: [SliderTick<V>] { [self] }
    public init(_ value: V) { self.value = value }
    public init(_ value: V, @ViewBuilder label: () -> some View) { self.value = value }
    public init(_ titleKey: LocalizedStringKey, _ value: V) { self.value = value }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, _ value: V) { self.value = value }
    public static func == (a: Self, b: Self) -> Bool { a.value == b.value }
    public static func < (a: Self, b: Self) -> Bool { a.value < b.value }
}
public struct SliderTickContentForEach<Data: RandomAccessCollection, ID: Hashable, Content: SliderTickContent>: SliderTickContent {
    public typealias Value = Content.Value
    public let body: [SliderTick<Value>]
    // A closure with a single tick needs no builder, whose value type the compiler could not find out.
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, content: (Data.Element) -> Content) { body = data.flatMap { Array(content($0).body) } }
    public init(_ data: Data, content: (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { body = data.flatMap { Array(content($0).body) } }
    @_disfavoredOverload public init<V>(_ data: Data, id: KeyPath<Data.Element, ID>, @SliderTickBuilder<V> content: (Data.Element) -> Content) where Content.Value == V { body = data.flatMap { Array(content($0).body) } }
    @_disfavoredOverload public init<V>(_ data: Data, @SliderTickBuilder<V> content: (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID, Content.Value == V { body = data.flatMap { Array(content($0).body) } }
}
public struct _SliderTicks<V: BinaryFloatingPoint>: SliderTickContent { public typealias Value = V; public let body: [SliderTick<V>] }
@resultBuilder public struct SliderTickBuilder<V: BinaryFloatingPoint> {
    public static func buildExpression<C: SliderTickContent>(_ content: C) -> C where C.Value == V { content }
    public static func buildBlock() -> _SliderTicks<V> { .init(body: []) }
    public static func buildBlock<C: SliderTickContent>(_ content: C) -> C where C.Value == V { content }
    @_disfavoredOverload public static func buildBlock(_ content: any SliderTickContent<V>...) -> _SliderTicks<V> { .init(body: content.flatMap { ticks(of: $0) }) }
    public static func buildIf(_ content: (any SliderTickContent<V>)?) -> _SliderTicks<V> { .init(body: content.map { ticks(of: $0) } ?? []) }
    public static func buildEither(first content: any SliderTickContent<V>) -> _SliderTicks<V> { .init(body: ticks(of: content)) }
    public static func buildEither(second content: any SliderTickContent<V>) -> _SliderTicks<V> { .init(body: ticks(of: content)) }
    private static func ticks(of content: any SliderTickContent<V>) -> [SliderTick<V>] {
        func open<C: SliderTickContent<V>>(_ c: C) -> [SliderTick<V>] { Array(c.body) }
        return open(content)
    }
}
extension Slider {
    fileprivate init<V: BinaryFloatingPoint>(_ value: Binding<V>, _ bounds: ClosedRange<V>, _ step: V.Stride?, _ neutral: V?, _ enabled: ClosedRange<V>?, _ ticks: [SliderTick<V>], _ label: () -> Label,
                                                           _ low: () -> ValueLabel, _ high: () -> ValueLabel, _ editing: @escaping (Bool) -> Void) where V.Stride: BinaryFloatingPoint {
        let limited = Binding<V>(get: { value.wrappedValue }, set: { new in value.wrappedValue = enabled.map { min(max(new, $0.lowerBound), $0.upperBound) } ?? new })
        func fraction(_ v: V) -> Double { min(max(Double(v - bounds.lowerBound) / max(Double(bounds.upperBound - bounds.lowerBound), .leastNonzeroMagnitude), 0), 1) }
        self.init(limited, bounds, step: step.map { Double($0) }, label: label(), ends: ValueLabel.self == EmptyView.self ? nil : (low(), high()), editing)
        self.ticks = ticks.map { fraction($0.value) }
        self.neutral = neutral.map(fraction) ?? 0
        if let enabled { self.enabled = fraction(enabled.lowerBound)...max(fraction(enabled.lowerBound), fraction(enabled.upperBound)) }
        snapsToTicks = step == nil && !ticks.isEmpty
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, neutralValue, enabledBounds, [], label, minimumValueLabel, maximumValueLabel, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View = { EmptyView() }, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel,
        @SliderTickBuilder<V> ticks: () -> some SliderTickContent<V>, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, neutralValue, enabledBounds, Array(ticks().body), label, minimumValueLabel, maximumValueLabel, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View = { EmptyView() }, @ViewBuilder minimumValueLabel: () -> ValueLabel, @ViewBuilder maximumValueLabel: () -> ValueLabel,
        tick: (V) -> SliderTick<V>?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        let ticks = step > 0 ? Swift.stride(from: bounds.lowerBound, through: bounds.upperBound, by: step).compactMap(tick) : []
        self.init(value, bounds, step, neutralValue, enabledBounds, ticks, label, minimumValueLabel, maximumValueLabel, onEditingChanged)
    }
}
extension Slider where ValueLabel == EmptyView {
    // `currentValueLabel` can be left out too. With nothing else either, the older initializer is meant.
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V?, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, neutralValue, enabledBounds, [], label, { EmptyView() }, { EmptyView() }, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, enabledBounds: ClosedRange<V>, @ViewBuilder label: () -> Label,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, nil, enabledBounds, [], label, { EmptyView() }, { EmptyView() }, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View,
        onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, neutralValue, enabledBounds, [], label, { EmptyView() }, { EmptyView() }, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View = { EmptyView() },
        @SliderTickBuilder<V> ticks: () -> some SliderTickContent<V>, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, nil, neutralValue, enabledBounds, Array(ticks().body), label, { EmptyView() }, { EmptyView() }, onEditingChanged)
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V>, step: V.Stride, neutralValue: V? = nil, enabledBounds: ClosedRange<V>? = nil, @ViewBuilder label: () -> Label,
        @ViewBuilder currentValueLabel: () -> some View = { EmptyView() },
        tick: (V) -> SliderTick<V>?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        let ticks = step > 0 ? Swift.stride(from: bounds.lowerBound, through: bounds.upperBound, by: step).compactMap(tick) : []
        self.init(value, bounds, step, neutralValue, enabledBounds, ticks, label, { EmptyView() }, { EmptyView() }, onEditingChanged)
    }
}
