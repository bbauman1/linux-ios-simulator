import Foundation

// Control sizes follow the published UIKit metrics for iOS 18. Fidelity is checked against the
// reference captures as they arrive.

/// Title on the leading edge, control on the trailing edge.
struct LabeledRow<Title: View, Control: View>: View {
    let title: Title
    var hidesTitle = false
    let control: Control
    /// On iOS 27, and in the accessibility text sizes, whether the row makes room for the control.
    var isRoomy = false
    /// On iOS 27, whether the value goes below its title in the accessibility text sizes. A wide window has room for both.
    var stacksLargeText = false
    @Environment(\.isWideWindow) private var isWideWindow
    @Environment(\.labelsAreHidden) private var labelsAreHidden
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isInList) private var isInList
    var body: some View {
        if labelsAreHidden || hidesTitle { control.compactInList(isRoomy: isRoomy, isValue: stacksLargeText) }
        else if stacksLargeText && usesGlass && !isWideWindow && typeSize.isAccessibilitySize {
            VStack(alignment: .leading, spacing: 4) { LabelLines(label: title); control }.frame(maxWidth: .infinity, alignment: .leading)
        } else if stacksLargeText && usesGlass && !isWideWindow && isInList {
            // On iOS 27, a value that doesn't fit beside its label goes below it.
            ViewThatFits(in: .horizontal) {
                HStack { LabelLines(label: title); Spacer(); control.compactInList(isRoomy: isRoomy, isValue: stacksLargeText) }
                VStack(alignment: .leading, spacing: 4) { LabelLines(label: title); control }.frame(maxWidth: .infinity, alignment: .leading)
            }
        } else { HStack { LabelLines(label: title); Spacer(); control.compactInList(isRoomy: isRoomy, isValue: stacksLargeText) } }
    }
}
/// The label of a control. Further views in it, usually texts that explain the first, go below it.
struct LabelLines<Label: View>: View {
    let label: Label
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.dynamicTypeSize) private var typeSize
    var body: some View {
        ChildrenReader(label) { views in
            if views.count > 1 {
                VStack(alignment: .leading, spacing: usesGlass ? 4 : typeSize.isAccessibilitySize ? 1 / 3 : 2 + 1 / 3) {
                    views[0]
                    ChildrenReader(label.font(.subheadline).foregroundStyle(.secondary)) { ForEach($0.dropFirst()) { $0 } }
                }
            } else { ForEach(views) { $0 } }
        }
    }
}
/// Lets a control reach into the margins of its list row, so that the text sets the row's height.
private struct CompactInList: ViewModifier {
    let isRoomy: Bool, isValue: Bool
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.isInList) private var isInList
    @Environment(\.stacksControls) private var isStacked
    func body(content: Content) -> some View {
        let reach: CGFloat = isInList && (usesGlass || !isStacked) && !(isRoomy && (usesGlass || typeSize.isAccessibilitySize)) ? 7 : 0
        ChildrenReader(content) { views in ForEach(views) { view in ReachIntoMargins(reach: reach, isValue: isValue) { view } } }
    }
}
/// An app's own value that is taller than a control, such as a text of several lines, doesn't fit in the margins and keeps its height.
private struct ReachIntoMargins: Layout {
    let reach: CGFloat, isValue: Bool
    private func reach(_ size: CGSize) -> CGFloat { isValue && size.height > 40 ? 0 : reach }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let size = subviews.first?.sizeThatFits(proposal) else { return .zero }
        return CGSize(width: size.width, height: max(size.height - 2 * reach(size), 0))
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center, proposal: proposal)
    }
}
extension View { func compactInList(isRoomy: Bool = false, isValue: Bool = false) -> some View { modifier(CompactInList(isRoomy: isRoomy, isValue: isValue)) } }
private struct StacksControlsKey: EnvironmentKey { static var defaultValue: Bool { false } }
/// Whether a vertical stack in a list row holds the view. On iOS 18 controls keep their whole height there, on iOS 27 they don't.
extension EnvironmentValues { var stacksControls: Bool { get { self[StacksControlsKey.self] } set { self[StacksControlsKey.self] = newValue } } }
private struct LabelsHiddenKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension EnvironmentValues {
    var labelsAreHidden: Bool { get { self[LabelsHiddenKey.self] } set { self[LabelsHiddenKey.self] = newValue } }
    /// What `labelsVisibility(_:)` asked for around this view
    public var labelsVisibility: Visibility { labelsAreHidden ? .hidden : .automatic }
}
extension View { nonisolated public func labelsHidden() -> some View { environment(\.labelsAreHidden, true) } }

/// What a label that isn't drawn says, if that can be told without drawing it.
@MainActor func spokenText(of label: any View) -> Text? { label as? Text ?? (label as? any TitledLabel)?.titleText }
@MainActor protocol TitledLabel { var titleText: Text? { get } }
extension Label: TitledLabel { var titleText: Text? { title as? Text } }

public struct Toggle<Label: View>: View {
    @Binding var isOn: Bool
    let label: Label
    /// It stands for several values that differ.
    var isMixed = false
    @Environment(\.isInMenu) private var isInMenu
    @Environment(\.toggleStyle) private var style
    @Environment(\.isInBar) private var isInBar
    @Environment(\.labelsAreHidden) private var labelsAreHidden
    public init(isOn: Binding<Bool>, @ViewBuilder label: () -> Label) { (_isOn, self.label) = (isOn, label()) }
    public var body: some View {
        let isOn = isOn && !isMixed, binding = $isOn
        if isInMenu { Button { binding.wrappedValue.toggle() } label: { label }.trait { $0.menu.isChecked = isOn } } else {
            let configuration = ToggleStyleConfiguration(label: StyleContent(view: AnyView(label)), isOn: binding, isMixed: isMixed)
            if let style { style.make(configuration) } else if isInBar { BarToggle(configuration: configuration) } else { SwitchToggle(configuration: configuration).accessibilityTitle(labelsAreHidden ? spokenText(of: label) : nil) }
        }
    }
}
extension Toggle where Label == ToggleStyleConfiguration.Label { public init(_ configuration: ToggleStyleConfiguration) { self.init(isOn: configuration.$isOn) { configuration.label }; isMixed = configuration.isMixed } }
/// In a bar a switch is a button, filled with the tint while it is on. The sizes are measured on iOS 18.0 and 27.2.
private struct BarToggle: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.barButtonSize) private var size
    @Environment(\.tintColor) private var tint
    @Environment(\.prominentTint) private var prominent
    var body: some View {
        let isOn = configuration.isOn
        Button { configuration.isOn.toggle() } label: {
            ChildrenReader(Group { if isOn { configuration.label.foregroundStyle(.white).environment(\.barIconStyle, nil) } else { configuration.label } }) { children in
                let isText = children.first?.traits.textLeading != nil, room = room(isText)
                ForEach(children) { $0 }
                    .background {
                        if isOn { RoundedRectangle(cornerRadius: usesGlass ? 100 : isText ? 6 : 5).fill(Color(prominent ?? tint)).padding(.horizontal, -room.side).frame(height: room.height) }
                    }
            }
        }
        .accessible { $0.value = isOn ? "1" : "0"; $0.role = "switch" }
    }
    private func room(_ isText: Bool) -> (side: CGFloat, height: CGFloat) {
        let isBelow = size > 44
        if usesGlass { return isText ? (isBelow ? 11 : 12, 36) : isBelow ? (8, 38) : (7, 36) }
        return isText ? (8, 28.3) : (4.9, isBelow ? 36.7 : 44)
    }
}
struct SwitchToggle: View {
    let configuration: ToggleStyleConfiguration
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isInList) private var isInList
    @State private var isPressed = false
    var body: some View {
        let isOn = configuration.isOn, binding = configuration.$isOn
        LabeledRow(title: configuration.label, control: Switch(isOn: isOn, isPressed: isPressed).interactive { $0.onTap = { binding.wrappedValue.toggle() }; $0.onPress = { isPressed = $0 } })
            .accessible {
                $0.element = .combineChildren
                $0.role = "switch"
                $0.value = isOn ? "1" : "0"
            }
            // Its text doesn't set the distance to other views, except below it in the lists of iOS 27, where the text sets its height too.
            .trait { [usesGlass, isInList] in $0.top = nil; if !(usesGlass && isInList) { $0.bottom = nil } }
    }
}
extension View {
    /// The look of disabled controls that UIKit draws.
    fileprivate func dimmedAsOne(_ isDimmed: Bool) -> some View { compositingGroup().opacity(isDimmed ? 0.5 : 1) }
}
private struct Switch: View {
    let isOn: Bool, isPressed: Bool
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isInList) private var isInList
    @Environment(\.stacksControls) private var isStacked
    @Environment(\.tint) private var tint
    @Environment(\.isEnabled) private var isEnabled
    /// accentColor(_:) doesn't reach switches, tint(_:) does: measured on iOS 18.0 and 27.2.
    private var fill: AnyShapeStyle { tint.flatMap { $0.isAccent ? nil : $0 } ?? AnyShapeStyle(Color.green.steady) }
    @ViewBuilder var body: some View { if usesGlass { glass } else { plain } }
    private var glass: some View {
        Capsule().fill(isOn ? fill : AnyShapeStyle(Color.tertiary)).frame(width: 63, height: 28)
            .overlay(alignment: isOn ? .trailing : .leading) { GlassKnob(isLifted: isPressed, reach: CGSize(width: 10.5, height: 7)).frame(width: 37, height: 24).padding(2) }
            .animation(.control, value: isOn)
            .dimmedAsOne(!isEnabled)
            .padding(.trailing, isInList && !isStacked ? -2 : 0)
    }
    private var plain: some View {
        Capsule().fill(isOn ? fill : AnyShapeStyle(Color.secondaryFill))
            .frame(width: 51, height: 31)
            .overlay(alignment: isOn ? .trailing : .leading) { Circle().fill(.white).padding(2).shadow(radius: 2, y: 1) }
            .animation(.control, value: isOn)
            .dimmedAsOne(!isEnabled)
            .padding(.trailing, isInList && !isStacked ? -2 : 0)
    }
}
extension Toggle where Label == Text {
    public init(_ title: LocalizedStringKey, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isOn: Binding<Bool>) { self.init(isOn: isOn) { Text(title) } }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(title, systemImage: systemImage) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, isOn: Binding<Bool>) { self.init(isOn: isOn) { SwiftUI.Label(title, systemImage: systemImage) } }
}

public struct Slider<Label: View, ValueLabel: View>: View {
    let fraction: Binding<Double>, label: Label
    private let ends: (low: ValueLabel, high: ValueLabel)?
    let editing: (Bool) -> Void
    /// Where the ticks are and where the filled part starts, as fractions.
    var ticks: [Double] = [], neutral = 0.0
    /// The part of the track that the handle can go to.
    var enabled = 0.0...1.0
    private var reachable: [Double] { ticks.filter { enabled.contains($0) } }
    /// Ticks without a step are the only places for the handle.
    var snapsToTicks = false
    @State private var edit = SliderEdit()
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.sliderThumbVisibility) private var thumb
    @State private var isPressed = false
    init<V: BinaryFloatingPoint>(_ value: Binding<V>, _ bounds: ClosedRange<V>, step: Double?, label: Label, ends: (low: ValueLabel, high: ValueLabel)?, _ onEditingChanged: @escaping (Bool) -> Void) {
        (self.label, self.ends) = (label, ends)
        let low = Double(bounds.lowerBound), span = max(Double(bounds.upperBound) - low, .leastNonzeroMagnitude)
        fraction = Binding(get: { (Double(value.wrappedValue) - low) / span }, set: { new in
            var raw = min(max(new, 0), 1) * span
            if let step { raw = (raw / Double(step)).rounded() * Double(step) }
            withTransaction(\.isContinuous, true) { value.wrappedValue = V(low + min(raw, span)) }
        })
        editing = onEditingChanged
    }
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, step: V.Stride? = nil, @ViewBuilder label: () -> Label, @ViewBuilder minimumValueLabel: () -> ValueLabel,
                                        @ViewBuilder maximumValueLabel: () -> ValueLabel, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, step: step.map { Double($0) }, label: label(), ends: (minimumValueLabel(), maximumValueLabel()), onEditingChanged)
    }
    @available(*, deprecated) public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, step: V.Stride? = nil, onEditingChanged: @escaping (Bool) -> Void = { _ in },
                                                                  minimumValueLabel: ValueLabel, maximumValueLabel: ValueLabel, @ViewBuilder label: () -> Label) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, step: step.map { Double($0) }, label: label(), ends: (minimumValueLabel, maximumValueLabel), onEditingChanged)
    }
    public var body: some View {
        // The label isn't drawn, but it names the slider.
        let track = track.accessibilityTitle(spokenText(of: label))
        if let ends { HStack(spacing: 8) { ends.low; track; ends.high } } else { track }
    }
    @ViewBuilder private var track: some View {
        let fraction = fraction, raw = min(max(fraction.wrappedValue, 0), 1), current = snapsToTicks ? reachable.min { abs($0 - raw) < abs($1 - raw) } ?? raw : raw, edit = edit, editing = editing
        GeometryReader { proxy in
            let knob: CGFloat = usesGlass ? 37 : 27, x = current * (proxy.size.width - knob)
            if thumb == .hidden {
                ZStack(alignment: .leading) {
                    Capsule().fill(usesGlass ? Color.primary.opacity(0.1) : Color.fill)
                    filled(to: current * proxy.size.width, of: proxy.size.width)
                    tickMarks(proxy.size.width, knob: 0)
                }
                .frame(height: usesGlass ? 7 : 4).frame(height: proxy.size.height)
            } else if usesGlass {
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.primary.opacity(0.1)).frame(height: 6)
                    filled(to: x + knob / 2, of: proxy.size.width).frame(height: 6)
                    tickMarks(proxy.size.width, knob: knob)
                    GlassKnob(hasShadow: true, isLifted: isPressed, reach: CGSize(width: 10.5, height: 7)).frame(width: knob, height: 24).offset(x: x)
                }
                .frame(height: proxy.size.height)
            } else { ZStack(alignment: .leading) {
                Capsule().fill(Color.fill).frame(height: 4).padding(.horizontal, 1)
                filled(to: x + 13.5, of: proxy.size.width).frame(height: 4).padding(.leading, neutral == 0 ? 1 : 0)
                tickMarks(proxy.size.width, knob: knob)
                Circle().fill(.white).frame(width: 27, height: 27).shadow(color: .black.opacity(0.12), radius: 2, y: 0.5).shadow(color: .black.opacity(0.12), radius: 6.5, y: 6).offset(x: x, y: -1)
            }
            .frame(height: proxy.size.height) }
        }
        .frame(height: 31)
        .dimmedAsOne(!isEnabled)
        .contentShape(Rectangle())
        .interactive {
            $0.onPress = { isPressed = $0; if edit.isOn != $0 { edit.isOn = $0; editing($0) } }
            $0.onSlide = { new in
                // A quick touch may move the handle without a press.
                let isAlone = !edit.isOn
                if isAlone { editing(true) }
                fraction.wrappedValue = snapsToTicks ? reachable.min { abs($0 - new) < abs($1 - new) } ?? new : new
                if isAlone { editing(false) }
            }
        }
        .accessible {
            $0.element = .ignoreChildren
            $0.role = "slider"
            $0.fieldMargins = EdgeInsets()  // the whole control, not only what is drawn
            $0.value = "\(Int((current * 100).rounded()))%"
        }
        .compactInList(isRoomy: true)
    }
}
extension Slider {
    @ViewBuilder fileprivate func filled(to end: CGFloat, of width: CGFloat) -> some View {
        let start = neutral * width, shape = Capsule().frame(width: abs(end - start)).offset(x: min(start, end))
        if usesGlass { shape.foregroundStyle(ControlTintShapeStyle()) } else { shape.foregroundStyle(.tint) }
    }
    /// Dots below the track, measured on iOS 27.2.
    @ViewBuilder fileprivate func tickMarks(_ width: CGFloat, knob: CGFloat) -> some View {
        ForEach(ticks, id: \.self) { Circle().fill(Color.adaptive(0x3C3C43, 0xEBEBF5, 0.29, 0.3)).frame(width: 3, height: 3).offset(x: knob / 2 + $0 * (width - knob) - 2, y: 8.5) }
    }
}
/// Whether a finger holds the slider.
private final class SliderEdit { var isOn = false }
extension Slider where ValueLabel == EmptyView {
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, step: V.Stride? = nil, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value, bounds, step: step.map { Double($0) }, label: label(), ends: nil, onEditingChanged)
    }
}
extension Slider where Label == EmptyView, ValueLabel == EmptyView {
    public init<V: BinaryFloatingPoint>(value: Binding<V>, in bounds: ClosedRange<V> = 0...1, step: V.Stride? = nil, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where V.Stride: BinaryFloatingPoint {
        self.init(value: value, in: bounds, step: step, label: { EmptyView() }, onEditingChanged: onEditingChanged)
    }
}

/// The stepper shows by itself what is disabled.
private struct StepperHalfStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label.opacity(configuration.isPressed ? 0.75 : 1) }
}
public struct Stepper<Label: View>: View {
    let label: Label, increment: (() -> Void)?, decrement: (() -> Void)?
    private var value: String?
    @Environment(\.labelsAreHidden) private var labelsAreHidden
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.isEnabled) private var isEnabled
    public init(@ViewBuilder label: () -> Label, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
        // Apple calls it when a press begins and ends. Here a press is one step.
        func edit(_ step: (() -> Void)?) -> (() -> Void)? { step.map { step in { onEditingChanged(true); step(); onEditingChanged(false) } } }
        (self.label, increment, decrement) = (label(), edit(onIncrement), edit(onDecrement))
    }
    public init<V: Strideable>(value: Binding<V>, in bounds: ClosedRange<V>? = nil, step: V.Stride = 1, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) {
        let up = value.wrappedValue.advanced(by: step), down = value.wrappedValue.advanced(by: -step)
        self.init(label: label, onIncrement: bounds.map { up <= $0.upperBound } ?? true ? { value.wrappedValue = up } : nil,
                  onDecrement: bounds.map { down >= $0.lowerBound } ?? true ? { value.wrappedValue = down } : nil, onEditingChanged: onEditingChanged)
        self.value = "\(value.wrappedValue)"
    }
    // The order of parameters that apps from before iOS 15 use.
    @_disfavoredOverload public init<V: Strideable>(value: Binding<V>, in bounds: ClosedRange<V>? = nil, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void, @ViewBuilder label: () -> Label) {
        self.init(value: value, in: bounds, step: step, label: label, onEditingChanged: onEditingChanged)
    }
    @_disfavoredOverload public init(onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }, @ViewBuilder label: () -> Label) {
        self.init(label: label, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged)
    }
    public init<F: ParseableFormatStyle>(value: Binding<F.FormatInput>, in bounds: ClosedRange<F.FormatInput>? = nil, step: F.FormatInput.Stride = 1, format: F, @ViewBuilder label: () -> Label, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String {
        self.init(value: value, in: bounds, step: step, label: label, onEditingChanged: onEditingChanged)
        self.value = format.format(value.wrappedValue)
    }
    public var body: some View {
        LabeledRow(title: label, control: HStack(spacing: 0) {
            half("minus", "Decrement", decrement)
            Rectangle().fill(usesGlass ? Color.adaptive(0x3C3C43, 0xEBEBF5, 0.29, 0.3) : Color.controlDivider).frame(width: 1, height: usesGlass ? 24 : 18)
            half("plus", "Increment", increment)
        }
        .frame(width: 94, height: 32)
        .background(usesGlass ? Color.adaptive(0x3C3C43, 0xEBEBF5, 0.08, 0.08) : Color.tertiaryFill, in: RoundedRectangle(cornerRadius: usesGlass ? 16 : 8))
            .dimmedAsOne(!isEnabled && !usesGlass))
        .accessible { [value] in $0.element = .containChildren; $0.role = "stepper"; $0.value = value }
        .accessibilityTitle(labelsAreHidden ? spokenText(of: label) : nil)
    }
    private func half(_ symbol: String, _ name: String, _ action: (() -> Void)?) -> some View {
        Button(action: action ?? {}) {
            Image(systemName: symbol).font(usesGlass ? .system(size: 15, weight: .bold) : .system(size: 17, weight: .medium)).foregroundStyle(action != nil ? Color.primary : usesGlass ? .tertiary : .primary.opacity(0.5)).frame(maxWidth: .infinity, maxHeight: .infinity).contentShape(Rectangle())
        }
        .buttonStyle(StepperHalfStyle())
        .disabled(action == nil)
        .accessibilityLabel(Text(verbatim: name))
    }
}
extension Stepper where Label == Text {
    public init(_ title: LocalizedStringKey, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: { Text(title) }, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    public init<V: Strideable>(_ title: LocalizedStringKey, value: Binding<V>, in bounds: ClosedRange<V>? = nil, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: bounds, step: step, label: { Text(title) }, onEditingChanged: onEditingChanged) }
    public init<F: ParseableFormatStyle>(_ title: LocalizedStringKey, value: Binding<F.FormatInput>, in bounds: ClosedRange<F.FormatInput>? = nil, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, in: bounds, step: step, format: format, label: { Text(title) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, onIncrement: (() -> Void)?, onDecrement: (() -> Void)?, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(label: { Text(title) }, onIncrement: onIncrement, onDecrement: onDecrement, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public init<S: StringProtocol, V: Strideable>(_ title: S, value: Binding<V>, in bounds: ClosedRange<V>? = nil, step: V.Stride = 1, onEditingChanged: @escaping (Bool) -> Void = { _ in }) { self.init(value: value, in: bounds, step: step, label: { Text(title) }, onEditingChanged: onEditingChanged) }
    @_disfavoredOverload public init<S: StringProtocol, F: ParseableFormatStyle>(_ title: S, value: Binding<F.FormatInput>, in bounds: ClosedRange<F.FormatInput>? = nil, step: F.FormatInput.Stride = 1, format: F, onEditingChanged: @escaping (Bool) -> Void = { _ in }) where F.FormatInput: BinaryFloatingPoint, F.FormatOutput == String { self.init(value: value, in: bounds, step: step, format: format, label: { Text(title) }, onEditingChanged: onEditingChanged) }
}

public struct ProgressView<Label: View, CurrentValueLabel: View>: View {
    let value: Double?, label: Label, currentValueLabel: CurrentValueLabel
    var progress: Progress?, timer: (range: ClosedRange<Date>, countsDown: Bool)?, given: ProgressViewStyleConfiguration?
    @Environment(\.progressViewStyle) private var style
    init(value: Double?, total: Double, label: Label, currentValueLabel: CurrentValueLabel) { (self.value, self.label, self.currentValueLabel) = (value.map { min(max($0 / total, 0), 1) }, label, currentValueLabel) }
    public init<V: BinaryFloatingPoint>(value: V?, total: V = 1, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) { self.init(value: value.map { Double($0) }, total: Double(total), label: label(), currentValueLabel: currentValueLabel()) }
    public var body: some View {
        if let timer { TimedProgress(range: timer.range, countsDown: timer.countsDown) { shown($0) } } else { shown(value) }
    }
    @ViewBuilder private func shown(_ value: Double?) -> some View {
        let configuration = given ?? ProgressViewStyleConfiguration(fractionCompleted: value, label: Label.self == EmptyView.self ? nil : StyleContent(view: AnyView(label)),
                                                           currentValueLabel: CurrentValueLabel.self == EmptyView.self ? nil : StyleContent(view: AnyView(currentValueLabel)))
        // One element with all its texts, in every style. Measured on iOS 18.0 and 27.2.
        Group {
            if let progress { FollowedProgress(progress: progress) } else if let style { style.make(configuration) } else { ProgressBody(configuration: configuration, isCircular: value == nil) }
        }
        .accessible { $0.element = .combineChildren; $0.role = "progressIndicator"; $0.value = value.map { "\(Int(($0 * 100).rounded()))%" } }
    }
}
/// What a style was asked to draw, for a style that adds to the standard look.
extension ProgressView where Label == ProgressViewStyleConfiguration.Label, CurrentValueLabel == ProgressViewStyleConfiguration.CurrentValueLabel {
    public init(_ configuration: ProgressViewStyleConfiguration) {
        let none = StyleContent(view: AnyView(EmptyView()))
        self.init(value: configuration.fractionCompleted, total: 1, label: configuration.label ?? none, currentValueLabel: configuration.currentValueLabel ?? none)
        given = configuration
    }
}
struct ProgressBody: View {
    let configuration: ProgressViewStyleConfiguration, isCircular: Bool
    @Environment(\.tint) private var tint
    var body: some View {
        let value = configuration.fractionCompleted, text = value.map { "\(Int(($0 * 100).rounded()))%" }
        if !isCircular {
            VStack(alignment: .leading, spacing: 4) {
                configuration.label
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.fill)
                        Capsule().fill(ControlTintShapeStyle()).frame(width: proxy.size.width * (value ?? 0))
                    }
                }
                .frame(height: 4)
                .accessible { $0.element = .ignoreChildren; $0.role = "progressIndicator"; $0.value = text }
                configuration.currentValueLabel.font(.caption).foregroundStyle(Color.secondary)
            }
        } else {
            VStack {
                Spinner()
                    .accessible { $0.element = .ignoreChildren; $0.role = "progressIndicator"; $0.value = text }
                configuration.label.foregroundStyle(Color.secondary)
            }
        }
    }
}
/// Eight spokes that light up one after the other, once around in a second. The numbers are those of UIKit's
/// `UIActivityIndicatorView`, measured on iOS 18.
struct Spinner: View {
    @Environment(\.tint) private var tint
    @Environment(\.controlSize) private var controlSize
    var body: some View {
        let isLarge = controlSize == .large || controlSize == .extraLarge, isSmall = controlSize == .small || controlSize == .mini, side: CGFloat = isLarge ? 37 : isSmall ? 14 : 20
        // The large one is a little smaller than its frame, and not in the middle.
        let radius: CGFloat = isLarge ? 17.5 : side / 2, shift: CGFloat = isLarge ? -1 : 0
        ZStack {
            Color.clear
            ForEach(0..<8, id: \.self) { spoke in
                Capsule().fill(tint ?? AnyShapeStyle(Color.adaptive(0x3C3C43, 0xEBEBF5, 0.6, 0.6))).frame(width: radius * 0.25, height: radius * 0.67)
                    .offset(y: radius * -0.665).turned(.degrees(Double(spoke) * 45)).offset(x: shift, y: shift)
                    .effect { $0.spoke = spoke; $0.opacity = Self.opacity(of: spoke) }
            }
        }
        .frame(width: side, height: side)
    }
    /// The newest spoke fades until the next one lights up, down to what the oldest ones show. Without a time, as in pictures
    /// for tests, it stands still.
    nonisolated static func opacity(of spoke: Int, at time: Double? = nil) -> Double {
        let turn = time.map { Int($0 * 32) & 31 } ?? 24
        // From 8 on they are those of a scroll view that refreshes, which fade further.
        if spoke >= 8 { return max(0.01, 0.66 - 0.0778 * (Double((turn / 4 - spoke + 16) % 8) + Double(turn % 4) / 4)) }
        return max(0.283, 0.876 - 0.1475 * (Double((turn / 4 - spoke + 8) % 8) + Double(turn % 4) / 4))
    }
}
/// The progress through a range of time.
struct TimedProgress<Content: View>: View {
    let range: ClosedRange<Date>, countsDown: Bool, content: (Double) -> Content
    var body: some View {
        TimelineView(.periodic(from: range.lowerBound, by: 0.25)) { context in
            let whole = range.upperBound.timeIntervalSince(range.lowerBound), done = whole > 0 ? min(max(context.date.timeIntervalSince(range.lowerBound) / whole, 0), 1) : 1
            content(countsDown ? 1 - done : done)
        }
    }
}
/// The time that is left, or that has passed, below a bar that follows the clock.
public struct DefaultDateProgressLabel: View {
    let range: ClosedRange<Date>, countsDown: Bool
    public var body: some View { Text(timerInterval: range, countsDown: countsDown) }
}
extension ProgressView where Label == EmptyView, CurrentValueLabel == DefaultDateProgressLabel {
    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true) {
        self.init(value: 0, total: 1, label: EmptyView(), currentValueLabel: DefaultDateProgressLabel(range: timerInterval, countsDown: countsDown))
        timer = (timerInterval, countsDown)
    }
}
extension ProgressView where CurrentValueLabel == DefaultDateProgressLabel {
    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label) {
        self.init(value: 0, total: 1, label: label(), currentValueLabel: DefaultDateProgressLabel(range: timerInterval, countsDown: countsDown))
        timer = (timerInterval, countsDown)
    }
}
extension ProgressView {
    public init(timerInterval: ClosedRange<Date>, countsDown: Bool = true, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> CurrentValueLabel) {
        self.init(value: 0, total: 1, label: label(), currentValueLabel: currentValueLabel())
        timer = (timerInterval, countsDown)
    }
}
extension ProgressView where CurrentValueLabel == EmptyView {
    public init(@ViewBuilder label: () -> Label) { self.init(value: nil, total: 1, label: label(), currentValueLabel: EmptyView()) }
    public init<V: BinaryFloatingPoint>(value: V?, total: V = 1, @ViewBuilder label: () -> Label) { self.init(value: value.map { Double($0) }, total: Double(total), label: label(), currentValueLabel: EmptyView()) }
}
extension ProgressView where Label == EmptyView, CurrentValueLabel == EmptyView {
    public init() { self.init { EmptyView() } }
    public init<V: BinaryFloatingPoint>(value: V?, total: V = 1) { self.init(value: value, total: total) { EmptyView() } }
}
extension ProgressView where Label == Text, CurrentValueLabel == EmptyView {
    public init(_ title: LocalizedStringKey) { self.init { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S) { self.init { Text(title) } }
    public init<V: BinaryFloatingPoint>(_ title: LocalizedStringKey, value: V?, total: V = 1) { self.init(value: value, total: total) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol, V: BinaryFloatingPoint>(_ title: S, value: V?, total: V = 1) { self.init(value: value, total: total) { Text(title) } }
}

// MARK: - Text fields

public struct SubmitTriggers: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let text = Self(rawValue: 1), search = Self(rawValue: 2)
}
struct SubmitAction { var triggers: SubmitTriggers; let run: () -> Void }
/// Without a color the placeholder blends with the glass below it.
private struct PlaceholderKey: EnvironmentKey { static var defaultValue: Color? { .placeholder } }
private struct IsPlaceholderKey: EnvironmentKey { static var defaultValue: Bool { false } }
private struct AutocorrectionKey: EnvironmentKey { static var defaultValue: Bool? { nil } }
private struct AutocapitalizationKey: EnvironmentKey { static var defaultValue: TextInputAutocapitalization { .sentences } }
extension EnvironmentValues {
    var placeholderStyle: Color? { get { self[PlaceholderKey.self] } set { self[PlaceholderKey.self] = newValue } }
    /// Whether text fields leave typed words as they are.
    public var autocorrectionDisabled: Bool { get { self[AutocorrectionKey.self] ?? false } set { self[AutocorrectionKey.self] = newValue } }
    /// The older name, nil where nobody said anything
    public var disableAutocorrection: Bool? { get { self[AutocorrectionKey.self] } set { self[AutocorrectionKey.self] = newValue } }
    /// Whether the text is what an empty field shows.
    var isPlaceholder: Bool { get { self[IsPlaceholderKey.self] } set { self[IsPlaceholderKey.self] = newValue } }
    var autocapitalization: TextInputAutocapitalization { get { self[AutocapitalizationKey.self] } set { self[AutocapitalizationKey.self] = newValue } }
}
private struct SubmitKey: EnvironmentKey { static var defaultValue: [SubmitAction]? { nil } }
private struct FocusKey: EnvironmentKey { static var defaultValue: Binding<Bool>? { nil } }
extension EnvironmentValues {
    var submit: [SubmitAction]? { get { self[SubmitKey.self] } set { self[SubmitKey.self] = newValue } }
    /// Whether the view that `focused` stands on, or the nearest one around this, takes the keyboard's keys
    public var isFocused: Bool { focusBinding?.wrappedValue ?? false }
    /// What `focused` says of the view inside
    @_spi(Host) public var focusBinding: Binding<Bool>? { get { self[FocusKey.self] } set { self[FocusKey.self] = newValue } }
}
extension View {
    /// Actions of `onSubmit` further out run too, after this one. `submitScope` keeps them away.
    nonisolated public func onSubmit(of triggers: SubmitTriggers = .text, _ action: @escaping () -> Void) -> some View {
        modifier(SteadyAction(keyPath: \.submit, action: action, make: { newest in [SubmitAction(triggers: triggers) { MainActor.assumeIsolated { newest() }() }] }, add: { $0 = $1 + ($0 ?? []) }))
    }
    nonisolated public func focused(_ condition: FocusState<Bool>.Binding) -> some View { environment(\.focusBinding, condition.binding) }
    nonisolated public func focused<V: Hashable>(_ binding: FocusState<V>.Binding, equals value: V) -> some View {
        environment(\.focusBinding, Binding(get: { binding.wrappedValue == value }, set: { isFocused in
            if isFocused { binding.wrappedValue = value } else if binding.wrappedValue == value { binding.wrappedValue = binding.reset }
        }))
    }
}
public enum _TextFieldStyleKind: Sendable { case automatic, plain, roundedBorder, bordered }

struct TextInputField: View, PrimitiveView {
    typealias Body = Never
    let prompt: Text, text: Binding<String>, isSecure: Bool, isMultiline: Bool
    /// How the text looks, for editors of attributed text.
    var styled: AttributedString?
    /// Told where the text is while somebody looks for words in it.
    var places: FindPlaces?
    /// An editor takes taps in all of its height.
    var minHeight: CGFloat?
    func makeNode(_ context: NodeContext) -> Node { TextInputNode(context) }
}
struct TextFieldBody: View {
    let prompt: Text, isSecure: Bool
    var isMultiline = false
    @Binding var text: String
    @Environment(\.textFieldStyle) private var style
    @Environment(\.isInAlert) private var isInAlert
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.prominentTint) private var alertTint
    @Environment(\.font) private var font
    @Environment(\.self) private var environment
    /// What the distance between lines has more than a line's height, for the sizes of the text styles.
    private static func leading(font size: CGFloat) -> CGFloat { size < 15 ? 7 / 3 : size < 28 ? 5 / 3 : 1 / 3 }
    var body: some View {
        // Reading the text here subscribes this view to it.
        let field = TextInputField(prompt: prompt, text: Binding(get: { [text] in _ = text; return _text.wrappedValue }, set: { _text.wrappedValue = $0 }), isSecure: isSecure, isMultiline: isMultiline)
        // A text field is a little taller than its line, but not around the dots of a password. On iOS 27.2 an empty one is at
        // least 22 points. One that grows has the distance between lines of its text style.
        let isEmpty = text.isEmpty, grows = usesGlass && !isMultiline && isEmpty
        let around = grows ? 1 / 6 : isSecure && !isEmpty ? 0 : isMultiline ? Self.leading(font: (font ?? .body).resolve(in: environment).size) / 2 : 5 / 6
        let padded = field.padding(.vertical, around).frame(minHeight: grows ? 22 : nil)
        if isInAlert, usesGlass {
            padded.padding(.horizontal, 15).frame(minHeight: 48).background(Color.primary.opacity(0.12), in: Capsule()).trait { $0.isTextInput = true }
                .tint(alertTint.map { Color($0) })
                .environment(\.fieldMargins, EdgeInsets(top: 13, leading: 15, bottom: 13, trailing: 15))
        } else if isInAlert {
            padded.padding(EdgeInsets(top: 6 + 1 / 6, leading: 7, bottom: 6 + 1 / 6, trailing: 7)).background(RoundedRectangle(cornerRadius: 6).strokeBorder(Color.separator, lineWidth: 1 / 3))
                .background(Color.adaptive(0xFFFFFF, 0x1C1C1E), in: RoundedRectangle(cornerRadius: 6)).trait { $0.isTextInput = true }
                .environment(\.fieldMargins, EdgeInsets(top: 7, leading: 7, bottom: 7, trailing: 7))
        } else if style.kind == .roundedBorder || style.kind == .bordered {
            let side: CGFloat = 7, radius: CGFloat = 5
            // Around several lines there is less room, as measured with the page `editors` of test-apps/29-used-swiftui.
            padded.padding(EdgeInsets(top: isMultiline ? 8 / 3 : 6, leading: side, bottom: isMultiline ? 11 / 3 : 6, trailing: side)).frame(minHeight: 34)
                .background(RoundedRectangle(cornerRadius: radius).strokeBorder(Color.adaptive(0xCCCCCC, 0x333333), lineWidth: 1 / 3))
                .background(isEnabled ? Color.adaptive(0xFFFFFF, 0x000000) : Color.adaptive(0xFAFAFA, 0x050505), in: RoundedRectangle(cornerRadius: radius))
                .environment(\.fieldMargins, EdgeInsets(top: 6 + 5 / 6, leading: side, bottom: 6 + 5 / 6, trailing: side))
        } else { padded }
    }
}
private struct FieldMarginsKey: EnvironmentKey { static var defaultValue: EdgeInsets { EdgeInsets(top: 5 / 6, leading: 0, bottom: 5 / 6, trailing: 0) } }
extension EnvironmentValues { var fieldMargins: EdgeInsets { get { self[FieldMarginsKey.self] } set { self[FieldMarginsKey.self] = newValue } } }
/// Takes focus, shows the text or the prompt, and fills the width it is offered.
final class TextInputNode: EvaluatingNode {
    private var child: Node?
    private var input: Interaction.TextInput!
    override var children: [Node] { child.map { [$0] } ?? [] }
    override func update(_ view: any View, _ env: EnvironmentValues) {
        super.update(view, env)
        if input == nil {
            input = .init(id: id, get: { [unowned self] in field.text.wrappedValue }, set: { [unowned self] in field.text.wrappedValue = $0 },
                          submit: { [unowned self] in self.env.fieldEvents.commit?(); self.env.submit?.forEach { if $0.triggers.contains(.text) { $0.run() } } },
                          focusChanged: { [unowned self] in self.env.focusBinding?.wrappedValue = $0; self.env.fieldEvents.editingChanged?($0) },
                          traits: { [unowned self] in KeyboardTraits(kind: self.env.keyboardKind, returnKey: self.env.submitLabel, capitalization: self.env.autocapitalization, isSecure: field.isSecure, isMultiline: field.isMultiline, needsText: self.env.submitNeedsText, usesGlass: self.env.usesGlass, isDark: self.env.colorScheme == .dark) }, geometry: TextGeometry())
            input.isInAlert = env.isInAlert
            input.keyHandlers = { [unowned self] in self.env.keyHandlers }
            // The first field of an alert is ready for typing.
            if env.isInAlert { host.scheduleAfterLayout { [weak self] in if let self, isMounted { host.focusFirst(input) } } }
        }
        reevaluate()
    }
    private var field: TextInputField { view as! TextInputField }
    /// The selection that the app and the field last agreed on.
    var toldSelection: TextSelection?
    private let linePlace = FieldLine.Place()
    private var lastString = "", isFocused = false, showsHandles = false, selection: Range<Int>?
    override func reevaluate() {
        let (string, wantsFocus) = evaluate {
            _ = env.fieldSelection?.wrappedValue
            isFocused = host.editing.focusedID.get() == id
            selection = isFocused ? host.editing.selection.get() ?? -1..<(-1) : nil
            showsHandles = isFocused && selection?.isEmpty == false
            return (field.text.wrappedValue, env.focusBinding?.wrappedValue)
        }
        // Reading them subscribes to changes. Only the focused field depends on the selection.
        if string != lastString, host.editing.focusedID.current == id, host.editing.selection.current != nil, host.editing.range.upperBound > string.count { host.editing.select(nil) }
        // For changes that don't come from the keyboard, such as the button that clears a search.
        if string.isEmpty != lastString.isEmpty, host.editing.focusedID.current == id { host.editing.textChanged() }
        lastString = string
        if let binding = env.fieldSelection, isFocused {
            host.scheduleAfterLayout { [weak self] in if let self, isMounted { syncSelection(binding, field.text.wrappedValue) } }
        }
        var shown = field.isSecure ? String(repeating: "•", count: string.count) : string
        // An empty last line has a height too.
        if field.isMultiline, shown.last == "\n" { shown += "\u{200B}" }
        let content = string.isEmpty ? AnyView(field.prompt.foregroundStyle(env.placeholderStyle ?? .primary).glassBlend(isLabel: true, isEnabled: env.placeholderStyle == nil).environment(\.isPlaceholder, true)) : AnyView((field.styled.map { Text(shown == string ? $0 : $0 + AttributedString("\u{200B}")) } ?? Text(verbatim: shown)).environment(\.avoidsOrphans, false))
        // A field with a limit shows that many lines, and moves them so that the cursor stays in view.
        let caret = isFocused ? min(max(host.editing.range.upperBound, 0), shown.count) : 0
        let lines = field.isMultiline && !string.isEmpty && env.lineLimit != nil ? AnyView(FieldWindow {
            content.lineLimit(nil)
            content.hidden()
            Text(verbatim: shown.prefix(caret) + "\u{200B}").lineLimit(nil).hidden()
        }.clipped()) : content
        // While someone types, a long line moves along so that the cursor stays in view. Otherwise it ends in dots.
        let line = isFocused && !string.isEmpty && !field.isMultiline ? AnyView(FieldLine(place: linePlace) {
            content.lineLimit(1).fixedSize()
            Text(verbatim: shown.prefix(caret) + "\u{200B}").lineLimit(1).fixedSize().hidden()
        }.clipped().transition(.identity)) : AnyView(content.lineLimit(1).transition(.identity))
        if !isFocused { linePlace.left = 0 }
        let side: Alignment = switch env.multilineTextAlignment { case .leading: .topLeading; case .center: .top; case .trailing: .topTrailing }
        child = reconcile(child, field.isMultiline ? AnyView(lines.frame(maxWidth: .infinity, minHeight: field.minHeight, alignment: side)) : AnyView(line.frame(maxWidth: .infinity, alignment: side)), env)
        if let wantsFocus {
            host.scheduleAfterLayout { [weak self] in
                guard let self, isMounted, env.focusBinding?.wrappedValue == wantsFocus else { return }
                host.setFocus(input, wantsFocus)
            }
        }
    }
    override func makeItems() -> [LayoutItem] {
        let interaction = Interaction()
        interaction.isEnabled = env.isEnabled
        interaction.text = input
        let isEmpty = field.text.wrappedValue.isEmpty, selection = selection, tint = env.tintColor, host = host, env = env
        // iOS 27 has a color of its own for the cursor, unless the app chose a tint.
        let isTinted = env.tintColor != Color.blue.resolve(in: env), caret = env.usesGlass && !isTinted ? Color.Resolved(red: 66 / 255, green: 107 / 255, blue: 242 / 255) : tint
        input.geometry.isPrompt = isEmpty
        if let places = field.places { (places.geometry, places.host) = (input.geometry, host) }
        interaction.onLongPress = { [input] in if let input { host.editing.longPress(input) } }
        let field = field, prompt = field.prompt.resolve(in: env).string, value = field.text.wrappedValue
        // iOS 27.2 draws the handles and the marked text darker than the tint. Measured for the system's blue; scaled for other tints.
        var colors: (marked: Color.Resolved, handles: Color.Resolved)?
        if env.usesGlass {
            let isDark = env.colorScheme == .dark
            if tint == Color.blue.resolve(in: env) {
                colors = (isDark ? .init(red: 0, green: 116 / 255, blue: 232 / 255, opacity: 0.25) : .init(red: 0, green: 85 / 255, blue: 165 / 255, opacity: 0.2), .init(red: 20 / 255, green: 111 / 255, blue: 225 / 255))
            } else {
                let k: Float = isDark ? 1 : 0.7
                colors = (.init(red: tint.red * k, green: tint.green * k, blue: tint.blue * k, opacity: tint.opacity * 0.2),
                          .init(red: tint.red * 0.79 + 0.08, green: tint.green * 0.75 + 0.07, blue: tint.blue * 0.79 + 0.08, opacity: tint.opacity))
            }
        }
        return super.makeItems().map { [colors] base in
            FieldPlaceItem(EffectItem(base, id: host.itemID(id, base.id), env: env) { [input = input!, isFocused] in
                $0.interaction = interaction
                $0.contentShape = Path($0.bounds)
                input.geometry.record($0)
                if selection != nil { $0.addSelection(host.editing.range, input.geometry, host.textEngine, tint, caret, colors) }
                let shown = value.isEmpty ? prompt : field.isSecure ? String(repeating: "•", count: value.count) : value
                $0.accessibility = AccessibilityProperties(element: .ignoreChildren, role: field.isSecure ? "secureTextField" : "textField", value: shown, fieldMargins: env.fieldMargins)
                $0.accessibility?.details = .init(placeholder: prompt, focused: isFocused)
            }, id: base.id, env: env, geometry: input.geometry)
        }
    }
    override func willUnmount() {
        super.willUnmount()
        if let input { host.setFocus(input, false) }
    }
}
public struct TextField<Label: View>: View {
    let prompt: Text, text: Binding<String>
    var isMultiline = false, value: FieldValue?, events = FieldEvents()
    var selection: Binding<TextSelection?>?
    @Environment(\.textFieldStyle) private var style
    public var body: some View {
        if let selection {
            TextField(prompt: prompt, text: text, isMultiline: isMultiline).environment(\.fieldSelection, selection)
        } else if let value {
            ValueFieldBody(prompt: prompt, value: value, isMultiline: isMultiline).environment(\.fieldEvents, events)
        } else if events.editingChanged != nil || events.commit != nil {
            TextField(prompt: prompt, text: text, isMultiline: isMultiline).environment(\.fieldEvents, events)
        } else if let make = style.make { make(TextField<StyleContent>(prompt: prompt, text: text, isMultiline: isMultiline)) } else { TextFieldBody(prompt: prompt, isSecure: false, isMultiline: isMultiline, text: text) }
    }
    init(prompt: Text, text: Binding<String>, isMultiline: Bool = false) { (self.prompt, self.text, self.isMultiline) = (prompt, text, isMultiline) }
}
extension TextField where Label == Text {
    public init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) { self.init(prompt: prompt ?? Text(title), text: text) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, prompt: Text? = nil) { self.init(prompt: prompt ?? Text(title), text: text) }
    public init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil, axis: Axis) { self.init(prompt: prompt ?? Text(title), text: text, isMultiline: axis == .vertical) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, prompt: Text? = nil, axis: Axis) { self.init(prompt: prompt ?? Text(title), text: text, isMultiline: axis == .vertical) }
}
extension TextField {
    public init(text: Binding<String>, prompt: Text? = nil, @ViewBuilder label: () -> Label) { self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), text: text) }
    public init(text: Binding<String>, prompt: Text? = nil, axis: Axis, @ViewBuilder label: () -> Label) { self.init(prompt: prompt ?? label() as? Text ?? Text(verbatim: ""), text: text, isMultiline: axis == .vertical) }
}
/// The whole text, the same text cut off at the limit, and the part before the cursor. Only the first is seen.
/// One line of text that may be longer than its field, and the hidden part of it before the cursor.
private struct FieldLine: Layout {
    /// How far the line has moved to the left. It moves only as far as the cursor needs.
    final class Place { var left: CGFloat = 0 }
    let place: Place
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let whole = subviews[0].sizeThatFits(.unspecified)
        return CGSize(width: min(whole.width, max(proposal.width ?? .infinity, 0)), height: whole.height)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let whole = subviews[0].sizeThatFits(.unspecified).width, before = subviews[1].sizeThatFits(.unspecified).width, cursor: CGFloat = 2
        if whole <= bounds.width + 0.5 { place.left = 0 } else {
            place.left = min(max(place.left, before + cursor - bounds.width), before, whole + cursor - bounds.width)
        }
        for view in subviews { view.place(at: CGPoint(x: bounds.minX - place.left, y: bounds.minY), proposal: .unspecified) }
    }
}
private struct FieldWindow: Layout {
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize { subviews[1].sizeThatFits(.init(width: proposal.width, height: nil)) }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        let room = ProposedViewSize(width: bounds.width, height: nil), whole = subviews[0].sizeThatFits(room).height
        let up = min(max(subviews[2].sizeThatFits(room).height - bounds.height, 0), max(whole - bounds.height, 0))
        for view in subviews { view.place(at: CGPoint(x: bounds.minX, y: bounds.minY - up), proposal: room) }
    }
}
/// A scrolling field for longer text.
public struct TextEditor: View {
    @Binding var text: String
    @Environment(\.hidesScrollBackground) private var isBare
    @Environment(\.textRules) private var rules
    var selection: Binding<TextSelection?>?, styled: AttributedString?, attributed: Binding<AttributedString>?
    @Environment(\.findNavigator) private var finder
    @Environment(\.isFindDisabled) private var isFindDisabled
    @Environment(\.isReplaceDisabled) private var isReplaceDisabled
    @State private var words = ""
    @State private var found = 0
    @State private var places = FindPlaces()
    public init(text: Binding<String>) { _text = text }
    public init(text: Binding<AttributedString>, selection: Binding<AttributedTextSelection>? = nil) {
        let memory = StyledEditing(text: text, selection: selection)
        (_text, self.selection, styled) = (memory.string, memory.range, text.wrappedValue)
        attributed = text
    }
    public init(text: Binding<String>, selection: Binding<TextSelection?>) { _text = text; self.selection = selection }
    public var body: some View {
        let isFinding = finder?.wrappedValue == true && !isFindDisabled, matches = isFinding ? FindPlaces.matches(words, in: text) : [], current = min(found, max(matches.count - 1, 0))
        let styled = matches.isEmpty ? styled : FindPlaces.marked(styled ?? AttributedString(text), matches, current: current)
        GeometryReader { proxy in ScrollView { TextInputField(prompt: Text(verbatim: ""), text: Binding(get: { [text] in _ = text; return _text.wrappedValue }, set: { _text.wrappedValue = $0; keepRules() }), isSecure: false, isMultiline: true, styled: styled, places: isFinding ? places : nil, minHeight: max(0, proxy.size.height - 16)).padding(EdgeInsets(top: 8, leading: 5, bottom: 8, trailing: 5)) } }
            .background(isBare ? Color.clear : Color.systemBackground)
            .environment(\.fieldSelection, selection)
            .safeAreaInset(edge: .bottom, spacing: 0) {
                if isFinding { FindBar(text: Binding(get: { _text.wrappedValue }, set: { _text.wrappedValue = $0; keepRules() }), words: $words, current: $found, count: matches.count, allowsReplacing: !isReplaceDisabled) { finder?.wrappedValue = false }.environment(\.findNavigator, nil).environment(\.fieldSelection, nil) }
            }
            .onChange(of: words) { found = 0 }
            .onChange(of: matches.indices.contains(current) ? matches[current] : nil) { if let match = $1 { places.show(match) } }
    }
    /// What was typed gets only the attributes that the rules around allow.
    private func keepRules() {
        guard let rules, let attributed else { return }
        let now = attributed.wrappedValue, allowed = rules.constrain(now)
        if allowed != now { attributed.wrappedValue = allowed }
    }
}
extension TextGeometry {
    /// Finds the text among what a field drew.
    func record(_ field: RenderNode) {
        func search(_ node: RenderNode, _ origin: CGPoint) -> Bool {
            if case .text(let found) = node.content { (text, size, self.origin) = (found, node.frame.size, origin); return true }
            return node.children.contains { search($0, origin + $0.frame.origin) }
        }
        _ = search(field, .zero)
    }
}
extension RenderNode {
    /// The cursor, or the marked text with a handle at each end. Sizes measured on iOS 18.
    @MainActor fileprivate mutating func addSelection(_ range: Range<Int>, _ geometry: TextGeometry, _ engine: any TextEngine, _ tint: Color.Resolved, _ caret: Color.Resolved, _ colors: (marked: Color.Resolved, handles: Color.Resolved)?) {
        func part(_ number: Int, _ path: Path, _ color: Color.Resolved) -> RenderNode {
            var node = RenderNode(id: -id - (number << 41), frame: bounds)
            node.content = .shape(path, .color(color), ShapeDrawing())
            node.allowsHitTesting = false
            return node
        }
        guard let first = geometry.caret(range.lowerBound, engine), let last = geometry.caret(range.upperBound, engine) else { return }
        func line(_ caret: CGRect) -> CGRect { CGRect(x: caret.minX, y: caret.minY, width: 2, height: caret.height) }
        if range.isEmpty { children.append(part(1, Path(roundedRect: line(first), cornerRadius: 1), caret)); return }
        var marked = Path(), faded = tint
        for rect in geometry.rects(range, engine) { marked.addRect(rect) }
        faded.opacity *= 0.2
        children.insert(part(2, marked, colors?.marked ?? faded), at: 0)
        let start = line(first), end = line(last).offsetBy(dx: -1, dy: 0), radius: CGFloat = 8.2
        var handles = Path(start)
        handles.addRect(end)
        handles.addEllipse(in: CGRect(x: start.midX - radius, y: start.minY - 6 - radius, width: radius * 2, height: radius * 2))
        handles.addEllipse(in: CGRect(x: end.midX - radius, y: end.maxY + 6 - radius, width: radius * 2, height: radius * 2))
        children.append(part(3, handles, colors?.handles ?? tint))
    }
}
public struct SecureField<Label: View>: View {
    let prompt: Text, text: Binding<String>
    var onReturn: (() -> Void)?
    public var body: some View {
        let field = TextFieldBody(prompt: prompt, isSecure: true, text: text)
        if let onReturn { field.environment(\.fieldEvents, FieldEvents(commit: onReturn)) } else { field }
    }
}
extension SecureField {
    public init(text: Binding<String>, prompt: Text? = nil, @ViewBuilder label: () -> Label) { (self.prompt, self.text) = (prompt ?? label() as? Text ?? Text(verbatim: ""), text) }
}
extension SecureField where Label == Text {
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, text: Binding<String>, prompt: Text? = nil) { (self.prompt, self.text) = (prompt ?? Text(title), text) }
    public init(_ title: LocalizedStringKey, text: Binding<String>, prompt: Text? = nil) { (self.prompt, self.text) = (prompt ?? Text(title), text) }
}

// MARK: - Picker

public enum _PickerStyleKind: Sendable { case automatic, menu, segmented, inline, wheel, navigationLink, palette }
private struct PickerStyleKey: EnvironmentKey { static var defaultValue: _PickerStyleKind { .automatic } }
extension EnvironmentValues { var pickerStyle: _PickerStyleKind { get { self[PickerStyleKey.self] } set { self[PickerStyleKey.self] = newValue } } }

public struct Picker<Label: View, SelectionValue: Hashable, Content: View>: View {
    @Binding var selection: SelectionValue
    let label: Label, content: Content
    /// Shown instead of the choice where the choices are in a menu or on a screen of their own.
    var currentLabel: AnyView?
    /// It stands for several values that differ, so nothing is chosen.
    var isMixed = false
    @Environment(\.labelsAreHidden) private var labelsAreHidden
    @Environment(\.pickerStyle) private var style
    @Environment(\.colorScheme) private var scheme
    private var isDark: Bool { scheme == .dark }
    @Environment(\.usesGlass) private var usesGlass
    @Environment(\.uikitLooks) private var looks
    @Environment(\.isInList) private var isInList
    @Environment(\.areControlsDimmed) private var areControlsDimmed
    @Environment(\.isInBar) private var isInBar
    @Environment(\.isInMenu) private var isInMenu
    @Environment(\.buttonStyle) private var buttonStyle
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var isOpen = false
    @State private var anchor = FloatingAnchor()
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) { (_selection, self.content, self.label) = (selection, content(), label()) }
    public init(selection: Binding<SelectionValue>, label: Label, @ViewBuilder content: () -> Content) { (_selection, self.content, self.label) = (selection, content(), label) }
    private func matches(_ child: ChildView) -> Bool { !isMixed && child.traits.isTagged(selection) }
    @ViewBuilder private func current(_ children: [ChildView]) -> some View { if let currentLabel { currentLabel } else { ForEach(children.filter(matches)) { $0 } } }
    @Environment(\.paletteEffect) private var paletteEffect
    @Environment(\.symbolVariants) private var symbolVariants
    @Environment(\.foregroundStyle) private var ownForeground
    private func choose(_ child: ChildView) {
        if let value = child.traits.choice(as: SelectionValue.self) { selection = value }
    }
    private var segmentFont: Font { isOnBarGlass ? .system(size: 15) : usesGlass ? .system(size: 13, weight: .medium) : .system(size: 13) }
    /// The choices as they look in the chosen segment.
    private func boldForms<V: View>(@ViewBuilder _ segments: @escaping ([ChildView]) -> V) -> some View {
        let font = isOnBarGlass ? segmentFont : Font.system(size: 13, weight: .semibold)
        return ChildrenReader(content.environment(\.font, font).environment(\.fontWeight, nil).environment(\.segmentFont, font).lineLimit(1)
            .foregroundStyle((usesGlass ? nil : looks.selectedSegmentTitle) ?? Color.primary)) { segments(Array($0)) }
    }
    public var body: some View {
        if isInMenu, style == .palette { MenuColumns(content: paletteOptions) } else if isInMenu, style == .menu { Menu { options } label: { label } } else if isInMenu { options } else { control }
    }
    /// The choices side by side in a menu. The symbol of the chosen one has the tint, or another form.
    private var paletteOptions: some View {
        let selection = selection, effect = paletteEffect.kind
        var variant = symbolVariants, isTinted = true
        switch effect { case .automatic: break; case .custom: isTinted = false; case .variant(let chosen): variant = chosen }
        // The children are ready when they arrive here, so the chosen one comes from a second set in its own style.
        return ChildrenReader(content) { plain in
            ChildrenReader(content.environment(\.symbolVariants, variant).environment(\.foregroundStyle, isTinted ? AnyShapeStyle(.tint) : ownForeground)) { marked in
                ForEach(plain.indices, id: \.self) { index in
                    let child = plain[index], isChosen = !isMixed && child.traits.isTagged(selection)
                    Button { choose(child) } label: { (isChosen && index < marked.count ? marked[index] : child).frame(height: usesGlass ? 77 : 64) }
                        .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
    }
    /// The choices as menu rows.
    fileprivate var options: some View {
        let selection = selection
        return ChildrenReader(content.foregroundStyle(Color.primary)) { children in
            ForEach(children) { child in Button { choose(child) } label: { child }.trait { [anchor] in $0.menu.isChecked = !isMixed && child.traits.isTagged(selection); $0.menu.picker = anchor } }
        }
    }
    /// Outside of lists and bars it has the margins of a bordered button also without a border.
    private var isOnBarGlass: Bool { isInBar && usesGlass }
    private var standsBare: Bool { !isInList && !isInBar && buttonStyle?.isBordered != true }
    /// Next to glass, a grey button with the choice has black text.
    @Environment(\.surface) private var surface
    private var isOnGlass: Bool { !isInList && usesGlass && surface == .glass && buttonStyle?.isBordered != true }
    private var menuColor: AnyShapeStyle { isInList ? AnyShapeStyle(usesGlass && areControlsDimmed ? Color.tertiary : Color.secondary) : usesGlass && (buttonStyle?.isBordered == true || surface == .glass) ? AnyShapeStyle(Color.primary) : AnyShapeStyle(TintShapeStyle()) }
    @ViewBuilder private var control: some View {
        let selection = selection
        // Segments keep one text size at every Dynamic Type setting.
        ChildrenReader(content.transformEnvironment(\.font) { if style == .segmented || style == .palette { $0 = segmentFont } }
            .transformEnvironment(\.fontWeight) { if style == .segmented || style == .palette { $0 = nil } }  // such as that of a bar
            .transformEnvironment(\.segmentFont) { if style == .segmented || style == .palette { $0 = segmentFont } }
            .transformEnvironment(\.lineLimit) { if style == .segmented || style == .palette { $0 = 1 } }
            .foregroundStyle(style == .automatic || style == .menu ? menuColor : AnyShapeStyle((style == .segmented && !usesGlass ? looks.segmentTitle : nil) ?? Color.primary))) { children in
            switch style {
            case .segmented where usesGlass, .palette where usesGlass:
                boldForms { selectedForms in
                    GlassSegments(children: Array(children), selectedForms: Array(selectedForms), current: children.firstIndex(where: matches), isGlass: isOnBarGlass) { choose(children[$0]) }
                }
                .accessible { $0.element = .containChildren; $0.role = "tabGroup" }
                .padding(.vertical, isInList ? -0.5 : 0)
            case .segmented, .palette:
                boldForms { selectedForms in
                let current = children.firstIndex(where: matches)
                SegmentRow(margins: 17.33 - 2 * SegmentRow.inset) {
                    ForEach(Array(children.enumerated()), id: \.element.id) { index, child in
                        let isSelected = index == current
                        Button { choose(child) } label: {
                            // Every segment has the room for its bold title, so choosing one moves nothing.
                            ZStack {
                                if index < selectedForms.count { selectedForms[index].opacity(isSelected ? 1 : 0).accessibilityHidden(!isSelected) }
                                if !isSelected || index >= selectedForms.count { child }
                            }
                            .padding(.horizontal, SegmentRow.inset).frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background { if isSelected { RoundedRectangle(cornerRadius: 7).fill(looks.segmentFill ?? (isDark ? Color(red: 0.85, green: 0.85, blue: 0.89, opacity: 1 / 3) : .white)).shadow(color: .black.opacity(0.12), radius: 4, y: 3).padding(2) } }
                                .contentShape(Rectangle())
                        }
                        .buttonStyle(.plainRow)
                        .accessible { $0.role = "radioButton"; $0.value = isSelected ? "1" : "0" }
                    }
                }
                .frame(height: 32)
                .background { GeometryReader { space in
                    let step = (space.size.width + 1) / CGFloat(max(children.count, 1))
                    ForEach(Array(children.indices.dropFirst()), id: \.self) { index in
                        if index != current, index - 1 != current { Capsule().fill(Color.controlDivider).frame(width: 1, height: 15).position(x: step * CGFloat(index) - 0.5, y: 16) }
                    }
                } }
                .background(looks.segmentsFill ?? .tertiaryFill, in: RoundedRectangle(cornerRadius: 9))
                // It is drawn a point higher than the room it takes, as on iOS 18.
                .padding(.bottom, -1)
                .accessible { $0.element = .containChildren; $0.role = "tabGroup" }
                .compactInList()
                }
            case .inline:
                ForEach(children) { child in
                    Button { choose(child) } label: {
                        HStack { child; Spacer(); if matches(child) { Image(systemName: "checkmark").foregroundStyle(.tint) } }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plainRow)
                }
            case .wheel:
                WheelColumn(range: 0..<children.count, selection: Binding(get: { children.firstIndex(where: matches) ?? 0 }, set: { if children.indices.contains($0) { choose(children[$0]) } })) { children[$0] }
                    .frame(maxWidth: .infinity, idealHeight: 216, maxHeight: 216).wheelBand().wheelPicker()
            case .navigationLink:
                NavigationLink { PickerScreen(selection: $selection, title: label, content: content) } label: {
                    LabeledRow(title: label, control: current(children).foregroundStyle(Color.secondary))
                }
            case .automatic, .menu:
                    // Outside lists the button stands alone.
                    LabeledRow(title: label, hidesTitle: !isInList, control: Button { isOpen = true } label: {
                        HStack(spacing: 4) {
                            current(children).modifyItems { [anchor] in FloatingTitleItem($0, id: $1, env: $2, anchor: anchor) }.foregroundStyle(menuColor)
                            Image(systemName: "chevron.up.chevron.down").fontWeight(usesGlass ? .medium : nil).imageScale(.small).foregroundStyle(isOnGlass ? AnyShapeStyle(TintShapeStyle()) : menuColor).glassBlend(isEnabled: isOnGlass).accessibilityHidden(true)
                        }
                        // With very large text the control sets the height of its row.
                        .padding(.vertical, isInList ? (typeSize.isAccessibilitySize ? usesGlass ? 7 : 14 : 0) : standsBare ? 7 : 0).padding(.horizontal, standsBare ? 12 : 0)
                        .opacity(isOpen && standsBare ? 0.5 : 1)
                    }
                    .environment(\.showsMenu, isOpen && !standsBare)
                    // Also in a list, where the title is shown beside it: "Language, English", on iOS 18.0 and 27.2.
                    .accessibilityTitle(label as? Text)
                    .menu(isPresented: $isOpen, anchor: anchor) { options }.menuOrder(.fixed))
            }
        }
    }
}
/// The choices of a picker with the navigation link style.
private struct PickerScreen<Label: View, Selection: Hashable, Content: View>: View {
    @Binding var selection: Selection
    let title: Label, content: Content
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        let selected = selection
        List {
            ChildrenReader(content) { children in
                ForEach(children) { child in
                    let isChosen = child.traits.isTagged(selected)
                    Button { if let value = child.traits.choice(as: Selection.self) { selection = value }; dismiss() } label: {
                        HStack { child; Spacer(); if isChosen { Image(systemName: "checkmark").fontWeight(.semibold).foregroundStyle(.tint).accessibilityHidden(true) } }.contentShape(Rectangle())
                    }
                    .buttonStyle(.plainRow)
                    .accessibilityAddTraits(isChosen ? .isSelected : [])
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar { ToolbarItem(placement: .principal) { title.font(.headline) } }
    }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
}
extension Picker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content) { Text(title) } }
}
/// Puts segments of one width next to each other, a point apart. As wide as it likes, all have the room that the widest one needs.
struct SegmentRow: Layout {
    var spacing: CGFloat = 1
    /// The least width of a segment.
    var least: CGFloat = 0
    /// The room beside the widest title. Bold titles take up part of it.
    var margins = 18 - 2 * inset
    /// How close a shortened title comes to the edges of its segment.
    static let inset: CGFloat = 6
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) -> CGSize {
        let sizes = subviews.map { $0.sizeThatFits(.unspecified) }, count = CGFloat(subviews.count)
        // Measured in test-apps/18-details-swiftui, page "segments".
        let own = max(((sizes.map(\.width).max() ?? 0) + margins).rounded(.up), least) * count + spacing * max(count - 1, 0)
        return CGSize(width: proposal.width ?? own, height: proposal.height ?? sizes.map(\.height).max() ?? 0)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout Void) {
        let count = CGFloat(max(subviews.count, 1)), width = max((bounds.width - spacing * (count - 1)) / count, 0)
        for (i, view) in subviews.enumerated() {
            view.place(at: CGPoint(x: bounds.minX + CGFloat(i) * (width + spacing), y: bounds.minY), proposal: ProposedViewSize(width: width, height: bounds.height))
        }
    }
}
private struct SegmentFontKey: EnvironmentKey { static let defaultValue: Font? = nil }
/// The font that a segmented picker gives its titles. Symbols keep the size of body text.
extension EnvironmentValues { var segmentFont: Font? { get { self[SegmentFontKey.self] } set { self[SegmentFontKey.self] = newValue } } }
