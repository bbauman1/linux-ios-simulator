import Foundation

// Buttons for system panels that this simulator does not have yet. They show, and tapping them does nothing.

public struct SharePreview<PreviewImage, Icon> { let title: String }
extension SharePreview {
    public init(_ title: Text, image: PreviewImage, icon: Icon) { self.init(title: "") }
    public init(_ title: LocalizedStringKey, image: PreviewImage, icon: Icon) { self.init(title: "") }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: PreviewImage, icon: Icon) { self.init(title: String(title)) }
}
extension SharePreview where Icon == Never {
    public init(_ title: Text, image: PreviewImage) { self.init(title: "") }
    public init(_ title: LocalizedStringKey, image: PreviewImage) { self.init(title: "") }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, image: PreviewImage) { self.init(title: String(title)) }
}
extension SharePreview where PreviewImage == Never, Icon == Never {
    public init(_ title: Text) { self.init(title: "") }
    public init(_ title: LocalizedStringKey) { self.init(title: "") }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S) { self.init(title: String(title)) }
}
public struct DefaultShareLinkLabel: View {
    var title: Text?
    public var body: some View { Label { title ?? Text(verbatim: "Share…") } icon: { Image(systemName: "square.and.arrow.up") } }
}
public struct ShareLink<Data, PreviewImage, PreviewIcon, Label: View>: View {
    let label: Label
    private init(_ label: Label) { self.label = label }
    public var body: some View { Button {} label: { label } }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<I> { self.init(label()) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil, @ViewBuilder label: () -> Label) where Data: RandomAccessCollection { self.init(label()) }
}
extension ShareLink {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>, @ViewBuilder label: () -> Label) where Data == CollectionOfOne<I> { self.init(label()) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil, preview: @escaping (Data.Element) -> SharePreview<PreviewImage, PreviewIcon>, @ViewBuilder label: () -> Label) where Data: RandomAccessCollection { self.init(label()) }
}
extension ShareLink where Label == DefaultShareLinkLabel {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel()) }
    public init<I>(_ title: LocalizedStringKey, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title))) }
    public init<I>(_ title: Text, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: title)) }
    @_disfavoredOverload public init<S: StringProtocol, I>(_ title: S, item: I, subject: Text? = nil, message: Text? = nil, preview: SharePreview<PreviewImage, PreviewIcon>) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title))) }
}
extension ShareLink where PreviewImage == Never, PreviewIcon == Never, Label == DefaultShareLinkLabel {
    public init<I>(item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel()) }
    public init(items: Data, subject: Text? = nil, message: Text? = nil) where Data: RandomAccessCollection { self.init(DefaultShareLinkLabel()) }
    public init<I>(_ title: LocalizedStringKey, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title))) }
    public init<I>(_ title: Text, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: title)) }
    @_disfavoredOverload public init<S: StringProtocol, I>(_ title: S, item: I, subject: Text? = nil, message: Text? = nil) where Data == CollectionOfOne<I> { self.init(DefaultShareLinkLabel(title: Text(title))) }
}

public struct ColorPicker<Label: View>: View {
    let label: Label, selection: Binding<Color>
    @Environment(\.labelsAreHidden) private var isBare
    public init(selection: Binding<Color>, supportsOpacity: Bool = true, @ViewBuilder label: () -> Label) { (self.label, self.selection) = (label(), selection) }
    public var body: some View {
        HStack {
            if !isBare { label; Spacer() }
            ZStack {
                Circle().strokeBorder(AngularGradient(colors: [.red, .purple, .blue, .cyan, .green, .yellow, .orange, .red], center: .center), lineWidth: 3)
                Circle().fill(selection.wrappedValue).padding(5)
            }
            .frame(width: 28, height: 28)
        }
    }
}
extension ColorPicker where Label == Text {
    public init(_ title: LocalizedStringKey, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, selection: Binding<Color>, supportsOpacity: Bool = true) { self.init(selection: selection, supportsOpacity: supportsOpacity) { Text(title) } }
}
