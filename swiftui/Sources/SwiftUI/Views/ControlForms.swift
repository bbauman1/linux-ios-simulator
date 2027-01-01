import Foundation

// Controls for several values at once, with a picture from the asset catalog, or with a text of their own for the choice.

/// One value for several: theirs if they agree, and setting it sets them all.
private func together<C: RandomAccessCollection, Value: Hashable>(_ sources: C, _ path: KeyPath<C.Element, Binding<Value>>) -> (value: Binding<Value>, isMixed: Bool)? {
    guard let first = sources.first?[keyPath: path] else { return nil }
    let all = sources.map { $0[keyPath: path] }
    return (Binding(get: { first.wrappedValue }, set: { new in for one in all { one.wrappedValue = new } }), all.contains { $0.wrappedValue != first.wrappedValue })
}
extension Toggle {
    /// Off while the values differ, so that a tap switches all of them on.
    public init<C: RandomAccessCollection>(sources: C, isOn: KeyPath<C.Element, Binding<Bool>>, @ViewBuilder label: () -> Label) {
        let all = together(sources, isOn), isMixed = all?.isMixed == true
        self.init(isOn: Binding(get: { !isMixed && all?.value.wrappedValue == true }, set: { all?.value.wrappedValue = $0 }), label: label)
        self.isMixed = isMixed
    }
}
extension Picker {
    public init(selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View) {
        self.init(selection: selection, content: content, label: label)
        currentLabel = AnyView(currentValueLabel())
    }
    public init<C: RandomAccessCollection>(sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label) {
        // Apple's needs a value too.
        guard let all = together(sources, selection) else { fatalError("Picker(sources:selection:) needs at least one source") }
        self.init(selection: all.value, content: content, label: label)
        isMixed = all.isMixed
    }
    public init<C: RandomAccessCollection>(sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder label: () -> Label, @ViewBuilder currentValueLabel: () -> some View) {
        self.init(sources: sources, selection: selection, content: content, label: label)
        currentLabel = AnyView(currentValueLabel())
    }
}

extension Toggle where Label == Text {
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { Text(title) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { Text(title) }) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, image: ImageResource, isOn: Binding<Bool>) { self.init(isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: ImageResource, isOn: Binding<Bool>) { self.init(isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
}
extension Picker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    public init(_ title: LocalizedStringKey, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    public init<C: RandomAccessCollection>(_ title: LocalizedStringKey, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<C: RandomAccessCollection, S: StringProtocol>(_ title: S, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
}
extension Menu where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { Text(title) }, primaryAction: primaryAction) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { Text(title) }, primaryAction: primaryAction) }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, primaryAction: primaryAction) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, primaryAction: primaryAction) }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    public init(_ title: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    public init(_ title: LocalizedStringKey, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, primaryAction: primaryAction) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, primaryAction: primaryAction) }
}
#if canImport(FoundationAdditions)
import FoundationAdditions
extension Toggle where Label == Text {
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { Text(title) }) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, systemImage: String, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
}
extension Toggle where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image: ImageResource, isOn: Binding<Bool>) { self.init(isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, image: ImageResource, sources: C, isOn: KeyPath<C.Element, Binding<Bool>>) { self.init(sources: sources, isOn: isOn, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
}
extension Picker where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { Text(title) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, systemImage: String, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, currentValueLabel: currentValueLabel) }
}
extension Picker where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image: ImageResource, selection: Binding<SelectionValue>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init<C: RandomAccessCollection>(_ title: LocalizedStringResource, image: ImageResource, sources: C, selection: KeyPath<C.Element, Binding<SelectionValue>>, @ViewBuilder content: () -> Content, @ViewBuilder currentValueLabel: () -> some View) { self.init(sources: sources, selection: selection, content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, currentValueLabel: currentValueLabel) }
}
extension Menu where Label == Text {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { Text(title) }, primaryAction: primaryAction) }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, systemImage: String, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label(title, systemImage: systemImage) }, primaryAction: primaryAction) }
}
extension Menu where Label == SwiftUI.Label<Text, Image> {
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image: ImageResource, @ViewBuilder content: () -> Content) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }) }
    @_disfavoredOverload public init(_ title: LocalizedStringResource, image: ImageResource, @ViewBuilder content: () -> Content, primaryAction: @escaping () -> Void) { self.init(content: content, label: { SwiftUI.Label { Text(title) } icon: { Image(image) } }, primaryAction: primaryAction) }
}
#endif
