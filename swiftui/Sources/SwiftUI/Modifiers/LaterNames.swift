import Foundation
import Combine

// Small types and forms that few apps use.

/// A view that hears from a publisher. `onReceive` is the usual way to write it.
public struct SubscriptionView<PublisherType: Publisher, Content: View>: View where PublisherType.Failure == Never {
    public var content: Content
    public var publisher: PublisherType
    public var action: (PublisherType.Output) -> Void
    nonisolated public init(content: Content, publisher: PublisherType, action: @escaping (PublisherType.Output) -> Void) { (self.content, self.publisher, self.action) = (content, publisher, action) }
    public var body: some View { content.onReceive(publisher, perform: action) }
}
extension RectangleCornerRadii {
    public subscript(corner: Edge.Corner) -> CGFloat {
        switch corner {
        case .topLeading: topLeading
        case .topTrailing: topTrailing
        case .bottomLeading: bottomLeading
        case .bottomTrailing: bottomTrailing
        }
    }
}
extension GroupBox where Label == GroupBoxStyleConfiguration.Label, Content == GroupBoxStyleConfiguration.Content {
    /// The box that a style changes.
    nonisolated public init(_ configuration: GroupBoxStyleConfiguration) { self.init(label: configuration.label, content: { configuration.content }) }
}
extension List {
    public init<Data: RandomAccessCollection, ID: Hashable, Row: View>(_ data: Data, id: KeyPath<Data.Element, ID>, children: KeyPath<Data.Element, Data?>, @ViewBuilder rowContent: @escaping (Data.Element) -> Row)
        where SelectionValue == Never, Content == OutlineGroup<Data, ID, Row, Row, DisclosureGroup<Row, OutlineSubgroupChildren>> { self.init { OutlineGroup(data, id: id, children: children, content: rowContent) } }
}
extension LayoutSubview { public var containerValues: ContainerValues { MainActor.assumeIsolated { var values = item.traits.container; values.tag = item.traits.tag; return values } } }
extension ControlGroup {
    public init<C: View>(_ title: LocalizedStringKey, systemImage: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, SwiftUI.Label<Text, Image>> { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
    @_disfavoredOverload public init<C: View, S: StringProtocol>(_ title: S, systemImage: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, SwiftUI.Label<Text, Image>> { self.init(content: content) { SwiftUI.Label(title, systemImage: systemImage) } }
    public init<C: View>(_ title: LocalizedStringKey, image: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, SwiftUI.Label<Text, Image>> { self.init(content: content) { SwiftUI.Label(title, image: image) } }
    @_disfavoredOverload public init<C: View, S: StringProtocol>(_ title: S, image: String, @ViewBuilder content: () -> C) where Content == LabeledControlGroupContent<C, SwiftUI.Label<Text, Image>> { self.init(content: content) { SwiftUI.Label(title, image: image) } }
}
/// How the file browser presents files.
public struct FileDialogBrowserOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let enumeratePackages = Self(rawValue: 1), includeHiddenFiles = Self(rawValue: 2), displayFileExtensions = Self(rawValue: 4)
}
public struct HandGestureShortcut: Hashable, Sendable { let name: String; public static let primaryAction = Self(name: "primaryAction") }
public struct WindowManagerRole: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic") }
public struct WindowToolbarFullScreenVisibility: Hashable, Sendable { let name: String; public static let automatic = Self(name: "automatic") }
public struct ContentToolbarPlacement: Hashable, Sendable { let name: String; public static var tabViewSidebar: Self { Self(name: "tabViewSidebar") } }
extension View {
    /// Shown nowhere: the sidebar of a tab view has no toolbar here.
    nonisolated public func contentToolbar<Content: View>(for placement: ContentToolbarPlacement, @ViewBuilder content: () -> Content) -> some View { self }
    /// Only a watch hears hand gestures.
    nonisolated public func handGestureShortcut(_ shortcut: HandGestureShortcut, isEnabled: Bool = true) -> some View { self }
    /// Only Macs have the label and the test for single files.
    nonisolated public func fileDialogURLEnabled(_ predicate: Predicate<URL>) -> some View { self }
    nonisolated public func fileExporterFilenameLabel(_ label: Text?) -> some View { self }
    nonisolated public func fileExporterFilenameLabel(_ label: LocalizedStringKey) -> some View { self }
    @_disfavoredOverload nonisolated public func fileExporterFilenameLabel<S: StringProtocol>(_ label: S) -> some View { self }
    /// Our file browser always shows the endings of names, and no hidden files.
    nonisolated public func fileDialogBrowserOptions(_ options: FileDialogBrowserOptions) -> some View {
        if options.contains(.includeHiddenFiles) { NotYet.note("The file browser doesn't show hidden files.") }
        return self
    }
    /// Only scenes for Assistive Access show it.
    nonisolated public func assistiveAccessNavigationIcon(_ icon: Image) -> some View { self }
    nonisolated public func assistiveAccessNavigationIcon(systemImage: String) -> some View { self }
    nonisolated public func windowToolbarFullScreenVisibility(_ visibility: WindowToolbarFullScreenVisibility) -> some View { self }
}
extension Scene { public func windowManagerRole(_ role: WindowManagerRole) -> some Scene { self } }

// MARK: - Hover effects

/// How a view changes under a pointer. A finger is none, so an effect shows its look without one, which is the view as it is for those of the system.
public protocol CustomHoverEffect {
    associatedtype Body: CustomHoverEffect
    typealias Content = EmptyHoverEffect
    func body(content: Content) -> Body
}
extension Never: CustomHoverEffect { public func body(content: EmptyHoverEffect) -> Never { fatalError() } }
extension CustomHoverEffect where Body == Never { public func body(content: EmptyHoverEffect) -> Never { fatalError("\(Self.self) has no body") } }
public struct EmptyHoverEffect: CustomHoverEffect { public typealias Body = Never; public init() {} }
public struct AutomaticHoverEffect: CustomHoverEffect { public typealias Body = Never; public init() {} }
public struct HighlightHoverEffect: CustomHoverEffect { public typealias Body = Never; public init() {} }
public struct LiftHoverEffect: CustomHoverEffect { public typealias Body = Never; public init() {} }
extension CustomHoverEffect where Self == AutomaticHoverEffect { public static var automatic: Self { .init() } }
extension CustomHoverEffect where Self == HighlightHoverEffect { public static var highlight: Self { .init() } }
extension CustomHoverEffect where Self == LiftHoverEffect { public static var lift: Self { .init() } }
extension CustomHoverEffect { public func hoverEffectDisabled(_ disabled: Bool = true) -> some CustomHoverEffect { self } }
extension HoverEffect { public init(_ effect: some CustomHoverEffect) { self = effect is HighlightHoverEffect ? .highlight : effect is LiftHoverEffect ? .lift : .automatic } }
extension View {
    nonisolated public func hoverEffect(_ effect: some CustomHoverEffect, isEnabled: Bool = true) -> some View { self }
    nonisolated public func defaultHoverEffect(_ effect: some CustomHoverEffect) -> some View { self }
}

// iOS 27 names one builder for all kinds of content. Here it makes views, which is what nearly all of its uses are.
public typealias ContentBuilder = ViewBuilder
public typealias EmptyContent = EmptyView

extension EnvironmentValues {
    /// The animation of the change that views are being updated for.
    @_spi(Host) @MainActor public var _changeTransaction: Transaction { Transaction(animation: editing?.host.currentAnimation) }
}
