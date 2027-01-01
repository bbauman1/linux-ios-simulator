import Foundation

public struct DisclosureGroupStyleConfiguration {
    public typealias Label = StyleContent
    public typealias Content = StyleContent
    public let label: Label, content: Content
    @Binding public var isExpanded: Bool
}
@MainActor @preconcurrency public protocol DisclosureGroupStyle {
    associatedtype Body: View
    typealias Configuration = DisclosureGroupStyleConfiguration
    @ViewBuilder func makeBody(configuration: Configuration) -> Body
}
public struct AutomaticDisclosureGroupStyle: DisclosureGroupStyle {
    public init() {}
    public func makeBody(configuration: Configuration) -> some View { DisclosureRows(configuration: configuration) }
}
extension DisclosureGroupStyle where Self == AutomaticDisclosureGroupStyle { public static var automatic: Self { .init() } }
/// In a list the label and each part of the content are rows of their own. Elsewhere they are stacked.
private struct DisclosureRows: View {
    let configuration: DisclosureGroupStyleConfiguration
    @Environment(\.isInList) private var isInList
    @Environment(\.layoutDirection) private var direction
    @Environment(\.usesGlass) private var usesGlass
    var body: some View {
        if isInList {
            header.trait { $0.tag = nil }
            if configuration.isExpanded { configuration.content.trait { $0.list.indent += 20 } }
        } else {
            VStack(spacing: 8) {
                header
                if configuration.isExpanded { configuration.content }
            }
        }
    }
    private var header: some View {
        Button { withAnimation(isInList ? .rows(onGlass: usesGlass) : .default) { configuration.isExpanded.toggle() } } label: {
            HStack {
                configuration.label
                Spacer(minLength: 0)
                Image(systemName: "chevron.forward").font(.system(size: 14, weight: .semibold)).foregroundStyle(TintShapeStyle())
                    .rotationEffect(.degrees(configuration.isExpanded ? (direction == .rightToLeft ? -90 : 90) : 0)).padding(.trailing, isInList ? -1 : 0).accessibilityHidden(true)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
private struct DisclosureStyleBody<S: DisclosureGroupStyle>: View {
    var box: StyleBox<S>
    let configuration: DisclosureGroupStyleConfiguration
    var body: some View { box.style.makeBody(configuration: configuration) }
}
struct AnyDisclosureGroupStyle { let make: @MainActor (DisclosureGroupStyleConfiguration) -> AnyView }
private struct DisclosureStyleKey: EnvironmentKey { static var defaultValue: AnyDisclosureGroupStyle? { nil } }
extension EnvironmentValues { var disclosureStyle: AnyDisclosureGroupStyle? { get { self[DisclosureStyleKey.self] } set { self[DisclosureStyleKey.self] = newValue } } }
extension View {
    nonisolated public func disclosureGroupStyle<S: DisclosureGroupStyle>(_ style: S) -> some View { changeEnvironment(\.disclosureStyle, by: style) { $0 = AnyDisclosureGroupStyle { AnyView(DisclosureStyleBody(box: StyleBox(style: style), configuration: $0)) } } }
}

public struct DisclosureGroup<Label: View, Content: View>: View {
    let label: Label, content: () -> Content, given: Binding<Bool>?
    @State private var isOpen = false
    @Environment(\.disclosureStyle) private var style
    public init(@ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content, given) = (label(), content, nil) }
    public init(isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content, @ViewBuilder label: () -> Label) { (self.label, self.content, given) = (label(), content, isExpanded) }
    public var body: some View {
        let isExpanded = given ?? $isOpen
        // Content that is closed is not built.
        let configuration = DisclosureGroupStyleConfiguration(label: StyleContent(view: AnyView(label)), content: StyleContent(view: isExpanded.wrappedValue ? AnyView(content()) : AnyView(EmptyView())), isExpanded: isExpanded)
        style?.make(configuration) ?? AnyView(DisclosureRows(configuration: configuration))
    }
}
extension DisclosureGroup where Label == Text {
    public init(_ title: LocalizedStringKey, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(title) } }
    public init(_ title: LocalizedStringKey, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: @escaping () -> Content) { self.init(content: content) { Text(title) } }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, isExpanded: Binding<Bool>, @ViewBuilder content: @escaping () -> Content) { self.init(isExpanded: isExpanded, content: content) { Text(title) } }
}

/// Rows for a tree of data. Elements with children open and close.
public struct OutlineGroup<Data: RandomAccessCollection, ID: Hashable, Content: View>: View {
    let data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, content: (Data.Element) -> Content
    public init(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, @ViewBuilder content: @escaping (Data.Element) -> Content) { (self.data, self.id, self.children, self.content) = (data, id, children, content) }
    public init(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder content: @escaping (Data.Element) -> Content) where Data.Element: Identifiable, ID == Data.Element.ID { self.init(data, id: \.id, children: children, content: content) }
    public var body: some View {
        ForEach(data, id: id) { element in
            if let inner = element[keyPath: children] {
                DisclosureGroup { AnyView(OutlineGroup(inner, id: id, children: children, content: content)) } label: { content(element) }
            } else { content(element) }
        }
    }
}
extension List where SelectionValue == Never {
    public init<Data: RandomAccessCollection, Row: View>(_ data: Data, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> Row) where Data.Element: Identifiable, Content == OutlineGroup<Data, Data.Element.ID, Row> {
        self.init { OutlineGroup(data, children: children, content: rowContent) }
    }
}
