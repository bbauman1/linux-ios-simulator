import Foundation

public struct GaugeStyleConfiguration {
    public typealias Label = StyleContent
    public typealias CurrentValueLabel = StyleContent
    public typealias MinimumValueLabel = StyleContent
    public typealias MaximumValueLabel = StyleContent
    public typealias MarkedValueLabel = StyleContent
    /// From 0 to 1.
    public var value: Double
    public var label: Label, currentValueLabel: CurrentValueLabel?, minimumValueLabel: MinimumValueLabel?, maximumValueLabel: MaximumValueLabel?
}
@MainActor @preconcurrency public protocol GaugeStyle {
    associatedtype Body: View
    typealias Configuration = GaugeStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
/// A bar that fills up, with the labels around it.
public struct DefaultGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { LinearCapacityGaugeStyle().makeBody(configuration: configuration) }
}
public struct LinearCapacityGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 6) {
            configuration.label
            HStack(spacing: 8) {
                configuration.minimumValueLabel
                GaugeBar(value: configuration.value, isDot: false)
                configuration.maximumValueLabel
            }
            configuration.currentValueLabel
        }
    }
}
public struct AccessoryLinearCapacityGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            configuration.label.font(.headline)
            GaugeBar(value: configuration.value, isDot: false)
            configuration.currentValueLabel.font(.caption)
        }
    }
}
public struct AccessoryLinearGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 6) {
            configuration.minimumValueLabel
            GaugeBar(value: configuration.value, isDot: true)
            configuration.maximumValueLabel
        }
        .font(.headline)
    }
}
public struct AccessoryCircularGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { GaugeRing(configuration: configuration, isClosed: false) }
}
public struct AccessoryCircularCapacityGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { GaugeRing(configuration: configuration, isClosed: true) }
}
extension GaugeStyle where Self == DefaultGaugeStyle { public static var automatic: Self { .init() } }
extension GaugeStyle where Self == LinearCapacityGaugeStyle { public static var linearCapacity: Self { .init() } }
extension GaugeStyle where Self == AccessoryLinearCapacityGaugeStyle { public static var accessoryLinearCapacity: Self { .init() } }
extension GaugeStyle where Self == AccessoryLinearGaugeStyle { public static var accessoryLinear: Self { .init() } }
extension GaugeStyle where Self == AccessoryCircularGaugeStyle { public static var accessoryCircular: Self { .init() } }
extension GaugeStyle where Self == AccessoryCircularCapacityGaugeStyle { public static var accessoryCircularCapacity: Self { .init() } }

private struct GaugeBar: View {
    let value: Double, isDot: Bool
    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                Capsule().fill(.tint.opacity(isDot ? 1 : 0.2))
                if isDot { Circle().fill(Color.systemBackground).padding(-2).overlay { Circle().fill(.tint) }.frame(width: 6, height: 6).offset(x: value * (space.size.width - 6)) }
                else { Capsule().fill(.tint).frame(width: space.size.width * value) }
            }
        }
        .frame(height: 6)
    }
}
/// The round gauges of widgets, 58 points wide. Open ones have a gap below for the ends or the label.
private struct GaugeRing: View {
    let configuration: GaugeStyleConfiguration, isClosed: Bool
    var body: some View {
        let line = StrokeStyle(lineWidth: isClosed ? 6 : 5, lineCap: .round), start = isClosed ? 0.0 : 0.125, length = isClosed ? 1.0 : 0.75
        ZStack {
            Circle().trim(from: start, to: start + length).stroke(.tint.opacity(isClosed ? 0.3 : 1), style: line).rotationEffect(.degrees(isClosed ? -90 : 90))
            if isClosed { Circle().trim(from: 0, to: configuration.value).stroke(.tint, style: line).rotationEffect(.degrees(-90)) }
            else {
                Circle().fill(Color.systemBackground).frame(width: 9, height: 9).overlay { Circle().fill(.tint).frame(width: 5, height: 5) }
                    .offset(y: 26.5).rotationEffect(.degrees(45 + 270 * configuration.value))
            }
            (configuration.currentValueLabel ?? configuration.label).font(.system(size: 20)).minimumScaleFactor(0.5).lineLimit(1).padding(8)
            if !isClosed {
                HStack(spacing: 4) {
                    if configuration.minimumValueLabel == nil, configuration.maximumValueLabel == nil { if configuration.currentValueLabel != nil { configuration.label } }
                    else { configuration.minimumValueLabel; configuration.maximumValueLabel }
                }
                .font(.system(size: 11, weight: .medium)).lineLimit(1).offset(y: 24)
            }
        }
        .frame(width: 53, height: 53).padding(2.5)
    }
}

struct AnyGaugeStyle { let make: @MainActor (GaugeStyleConfiguration) -> AnyView }
private struct GaugeStyleBody<S: GaugeStyle>: View {
    var box: StyleBox<S>
    let configuration: GaugeStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
private struct GaugeStyleKey: EnvironmentKey { static var defaultValue: AnyGaugeStyle? { nil } }
extension EnvironmentValues { var gaugeStyle: AnyGaugeStyle? { get { self[GaugeStyleKey.self] } set { self[GaugeStyleKey.self] = newValue } } }
extension View {
    nonisolated public func gaugeStyle<S: GaugeStyle>(_ style: S) -> some View { environment(\.gaugeStyle, AnyGaugeStyle { AnyView(GaugeStyleBody(box: StyleBox(style: style), configuration: $0)) }) }
}

public struct Gauge<Label: View, CurrentValueLabel: View, BoundsLabel: View, MarkedValueLabels: View>: View {
    let value: Double, label: Label, current: CurrentValueLabel, low: BoundsLabel, high: BoundsLabel
    @Environment(\.gaugeStyle) private var style
    init<V: BinaryFloatingPoint>(_ value: V, _ bounds: ClosedRange<V>, _ label: Label, _ current: CurrentValueLabel, _ low: BoundsLabel, _ high: BoundsLabel) {
        let span = Double(bounds.upperBound - bounds.lowerBound)
        self.value = span > 0 ? min(max(Double(value - bounds.lowerBound) / span, 0), 1) : 0
        (self.label, self.current, self.low, self.high) = (label, current, low, high)
    }
    public var body: some View {
        func part<V: View>(_ view: V) -> StyleContent? { V.self == EmptyView.self ? nil : StyleContent(view: AnyView(view)) }
        let configuration = GaugeStyleConfiguration(value: value, label: StyleContent(view: AnyView(label)), currentValueLabel: part(current), minimumValueLabel: part(low), maximumValueLabel: part(high))
        return (style?.make(configuration) ?? AnyView(DefaultGaugeStyle().makeBody(configuration: configuration)))
            .accessible { $0.element = .combineChildren; $0.value = "\(Int((value * 100).rounded()))%" }
    }
}
extension Gauge where MarkedValueLabels == EmptyView {
    public init<V: BinaryFloatingPoint>(value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel,
                                        @ViewBuilder minimumValueLabel: () -> BoundsLabel, @ViewBuilder maximumValueLabel: () -> BoundsLabel) {
        self.init(value, bounds, label(), currentValueLabel(), minimumValueLabel(), maximumValueLabel())
    }
}
extension Gauge where BoundsLabel == EmptyView, MarkedValueLabels == EmptyView {
    public init<V: BinaryFloatingPoint>(value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) {
        self.init(value, bounds, label(), currentValueLabel(), EmptyView(), EmptyView())
    }
}
extension Gauge where CurrentValueLabel == EmptyView, BoundsLabel == EmptyView, MarkedValueLabels == EmptyView {
    public init<V: BinaryFloatingPoint>(value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label) { self.init(value, bounds, label(), EmptyView(), EmptyView(), EmptyView()) }
}
