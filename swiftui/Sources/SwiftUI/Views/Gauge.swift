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
// Sizes and colors are measured on iOS 18.0 with test app 16.

/// A bar that fills up, with the labels around it.
public struct DefaultGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { LinearCapacityGaugeStyle().makeBody(configuration: configuration) }
}
public struct LinearCapacityGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(spacing: 0) {
            configuration.label.padding(.bottom, 10.57)
            HStack(spacing: 8) {
                configuration.minimumValueLabel
                GaugeBar(value: configuration.value, height: 16, track: .tertiaryFill)
                configuration.maximumValueLabel
            }
            if let current = configuration.currentValueLabel { current.padding(.top, 6.51) }
        }
    }
}
public struct AccessoryLinearCapacityGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            configuration.label
            GaugeBar(value: configuration.value, height: 4, track: .fill)
            configuration.currentValueLabel.font(.caption).foregroundStyle(Color.secondary)
        }
    }
}
public struct AccessoryLinearGaugeStyle: GaugeStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.minimumValueLabel
            GaugeLine(value: configuration.value)
            configuration.maximumValueLabel
        }
        // Only the line counts for the layout around it.
        .font(.headline).frame(height: 8)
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

extension AnyShapeStyle {
    /// A tint that is a plain gradient runs along the gauge, over all of it. Measured with test app 18.
    fileprivate func along(_ start: UnitPoint, _ end: UnitPoint) -> AnyShapeStyle { gradient.map { AnyShapeStyle(LinearGradient(gradient: $0, startPoint: start, endPoint: end)) } ?? self }
    fileprivate func around(_ end: Angle) -> AnyShapeStyle { gradient.map { AnyShapeStyle(AngularGradient(gradient: $0, center: .center, startAngle: .zero, endAngle: end)) } ?? self }
    private var gradient: Gradient? { style as? Gradient ?? (style as? AnyGradient)?.gradient }
}
private struct GaugeBar: View {
    let value: Double, height: CGFloat, track: Color
    @Environment(\.tint) private var tint
    var body: some View {
        GeometryReader { space in
            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: height / 2, style: .continuous).fill(track)
                let part = RoundedRectangle(cornerRadius: height / 2, style: .continuous)
                Rectangle().fill((tint ?? AnyShapeStyle(.tint)).along(.leading, .trailing)).mask(alignment: .leading) { part.frame(width: space.size.width * value) }
            }
        }
        .frame(height: height)
    }
}
/// A line with a dot at the value. Without a tint these gauges have the color of text.
private struct GaugeLine: View {
    let value: Double
    @Environment(\.tint) private var tint
    var body: some View {
        let style = (tint ?? AnyShapeStyle(Color.primary)).along(.leading, .trailing)
        GeometryReader { space in
            let x = 4 + value * (space.size.width - 8)
            Capsule().fill(style).mask { Rectangle().overlay { Circle().frame(width: 16, height: 16).position(x: x, y: 4).blendMode(.destinationOut) }.compositingGroup() }
            Rectangle().fill(style).mask { Circle().frame(width: 8, height: 8).position(x: x, y: 4) }
        }
        .frame(height: 8)
    }
}
/// The round gauges of widgets, 58 points wide. Open ones have a gap below for the ends or the label.
private struct GaugeRing: View {
    let configuration: GaugeStyleConfiguration, isClosed: Bool
    @Environment(\.tint) private var tint
    var body: some View {
        let style = tint ?? AnyShapeStyle(Color.primary), line = StrokeStyle(lineWidth: 5.5, lineCap: .round)
        let hasEnds = configuration.minimumValueLabel != nil || configuration.maximumValueLabel != nil
        // Labels for the ends need a wider gap.
        let gap = isClosed ? 0.0 : hasEnds ? 120.0 : 90.0, turn = Angle.degrees(gap / 2 + (360 - gap) * configuration.value)
        ZStack {
            if isClosed {
                let style = style.around(.degrees(360))
                Circle().stroke(style, style: line).opacity(0.35)
                Circle().trim(from: 0, to: configuration.value).stroke(style, style: line).rotationEffect(.degrees(-90))
            } else {
                Circle().trim(from: 0, to: 1 - gap / 360).stroke(style.around(.degrees(360 - gap)), style: line).rotationEffect(.degrees(90 + gap / 2))
                    .overlay { Circle().frame(width: 11, height: 11).offset(y: 26.25).rotationEffect(turn).blendMode(.destinationOut) }.compositingGroup()
                Circle().fill(style).frame(width: 5.5, height: 5.5).offset(y: 26.25).rotationEffect(turn)
            }
            (configuration.currentValueLabel ?? configuration.label).font(.system(size: 24, weight: .medium)).minimumScaleFactor(0.5).lineLimit(1).padding(6)
            if !isClosed {
                HStack(spacing: 6.5) {
                    if hasEnds { configuration.minimumValueLabel; configuration.maximumValueLabel } else if configuration.currentValueLabel != nil { configuration.label }
                }
                .font(.system(size: 11, weight: .medium)).lineLimit(1).offset(y: 19)
            }
        }
        .frame(width: 52.5, height: 52.5).padding(2.75)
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
    nonisolated public func gaugeStyle<S: GaugeStyle>(_ style: S) -> some View { changeEnvironment(\.gaugeStyle, by: style) { $0 = AnyGaugeStyle { AnyView(GaugeStyleBody(box: StyleBox(style: style), configuration: $0)) } } }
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
extension Gauge {
    /// The labels for single values are for the watch. Apple's documentation says that they are ignored.
    public init<V: BinaryFloatingPoint>(value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel,
                                        @ViewBuilder minimumValueLabel: () -> BoundsLabel, @ViewBuilder maximumValueLabel: () -> BoundsLabel, @ViewBuilder markedValueLabels: () -> MarkedValueLabels) {
        self.init(value, bounds, label(), currentValueLabel(), minimumValueLabel(), maximumValueLabel())
    }
}
extension Gauge where BoundsLabel == EmptyView {
    public init<V: BinaryFloatingPoint>(value: V, in bounds: ClosedRange<V> = 0...1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel, @ViewBuilder markedValueLabels: () -> MarkedValueLabels) {
        self.init(value, bounds, label(), currentValueLabel(), EmptyView(), EmptyView())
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
