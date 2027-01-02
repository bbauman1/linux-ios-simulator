import Foundation

@MainActor @preconcurrency
public protocol Scene {
    associatedtype Body: Scene
    @SceneBuilder var body: Body { get }
}
extension Never: Scene {}
@resultBuilder
public struct SceneBuilder {
    public static func buildPartialBlock<Content: Scene>(first: Content) -> Content { first }
    public static func buildPartialBlock<First: Scene, Next: Scene>(accumulated: First, next: Next) -> _SceneList<First, Next> { _SceneList(first: accumulated, next: next) }
    public static func buildExpression<Content: Scene>(_ content: Content) -> Content { content }
    public static func buildOptional<Content: Scene>(_ content: Content?) -> _OptionalScene<Content> { _OptionalScene(scene: content) }
    public static func buildLimitedAvailability<Content: Scene>(_ content: Content) -> _OptionalScene<Content> { _OptionalScene(scene: content) }
}
/// A scene that is only there under a condition.
public struct _OptionalScene<Base: Scene>: Scene, WindowScene, DocumentScene {
    let scene: Base?
    public var body: Never { fatalError() }
    var rootView: AnyView { scene.map { windowView(of: $0) } ?? AnyView(EmptyView()) }
    var parts: [DocumentPart] { scene.map { documentParts(of: $0) } ?? [] }
}
/// The interface for Assistive Access, a setting that no device here has switched on. So it never opens.
public struct AssistiveAccess<Content: View>: Scene {
    nonisolated public init(@ViewBuilder content: () -> Content) {}
    public var body: Never { fatalError() }
}
/// An app opens the window of its first scene. The others are for apps with several windows.
public struct _SceneList<First: Scene, Next: Scene>: Scene, WindowScene {
    let first: First, next: Next
    public var body: Never { fatalError() }
    var rootView: AnyView {
        // The scenes of an app for documents share one start screen.
        if let documents = self as? any DocumentScene, documentParts(of: first).isEmpty == false { return documentStart(documents.parts) }
        return SwiftUI.isEmpty(first) ? windowView(of: next) : windowView(of: first)
    }
}
extension _SceneList: DocumentScene { var parts: [DocumentPart] { documentParts(of: first) + documentParts(of: next) } }
@MainActor protocol DocumentScene { var parts: [DocumentPart] { get } }
@MainActor func documentParts<S: Scene>(of scene: S) -> [DocumentPart] {
    if let scene = scene as? any DocumentScene { return scene.parts }
    return scene is any WindowScene ? [] : S.Body.self == Never.self ? [] : documentParts(of: scene.body)
}
protocol WindowScene { @MainActor var rootView: AnyView { get } }
public struct WindowGroup<Content: View>: Scene, WindowScene {
    let content: Content
    public init(@ViewBuilder content: () -> Content) { self.content = content() }
    public init(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) { self.content = content() }
    public init(id: String, @ViewBuilder content: () -> Content) { self.content = content() }
    // Titles are for systems that show them, such as in a window menu
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, @ViewBuilder content: () -> Content) { self.content = content() }
    public init(_ title: Text, @ViewBuilder content: () -> Content) { self.content = content() }
    public init(_ title: LocalizedStringKey, id: String, @ViewBuilder content: () -> Content) { self.content = content() }
    @_disfavoredOverload public init<S: StringProtocol>(_ title: S, id: String, @ViewBuilder content: () -> Content) { self.content = content() }
    public init(_ title: Text, id: String, @ViewBuilder content: () -> Content) { self.content = content() }
    /// Windows for values, which open on systems with several windows. Opened first, it has no value.
    public init<D: Codable & Hashable, Shown: View>(for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    public init<D: Codable & Hashable, Shown: View>(_ title: LocalizedStringKey, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    public init<D: Codable & Hashable, Shown: View>(_ title: LocalizedStringKey, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    @_disfavoredOverload public init<S: StringProtocol, D: Codable & Hashable, Shown: View>(_ title: S, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    @_disfavoredOverload public init<S: StringProtocol, D: Codable & Hashable, Shown: View>(_ title: S, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    public init<D: Codable & Hashable, Shown: View>(_ title: Text, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    public init<D: Codable & Hashable, Shown: View>(_ title: Text, id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    public init<D: Codable & Hashable, Shown: View>(id: String, for type: D.Type, @ViewBuilder content: @escaping (Binding<D?>) -> Shown) where Content == PresentedWindowContent<D, Shown> { self.content = PresentedWindowContent(make: content) }
    /// Windows for values that start with one of their own.
    public init<D: Codable & Hashable, Shown: View>(for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    public init<D: Codable & Hashable, Shown: View>(id: String, for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    public init<D: Codable & Hashable, Shown: View>(_ title: LocalizedStringKey, for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    public init<D: Codable & Hashable, Shown: View>(_ title: LocalizedStringKey, id: String, for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    public init<D: Codable & Hashable, Shown: View>(_ title: Text, for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    public init<D: Codable & Hashable, Shown: View>(_ title: Text, id: String, for type: D.Type = D.self, @ViewBuilder content: @escaping (Binding<D>) -> Shown, defaultValue: @escaping () -> D) where Content == PresentedWindowContent<D, Shown> { self.content = .init(content, defaultValue) }
    @_disfavoredOverload public init(@ViewBuilder makeContent: @escaping () -> Content) { content = makeContent() }
    @_disfavoredOverload public init(id: String, @ViewBuilder makeContent: @escaping () -> Content) { content = makeContent() }
    @_disfavoredOverload public init(_ title: Text, @ViewBuilder makeContent: @escaping () -> Content) { content = makeContent() }
    @_disfavoredOverload public init(_ title: Text, id: String, @ViewBuilder makeContent: @escaping () -> Content) { content = makeContent() }
    public var body: Never { fatalError() }
    var rootView: AnyView { AnyView(content) }
}
public struct PresentedWindowContent<Data: Codable & Hashable, Content: View>: View {
    let make: (Binding<Data?>) -> Content
    @State private var value: Data?
    init(make: @escaping (Binding<Data?>) -> Content) { self.make = make }
    init(_ content: @escaping (Binding<Data>) -> Content, _ initial: @escaping () -> Data) {
        lazy var first = initial()  // made once, when the window opens
        make = { value in content(Binding(get: { value.wrappedValue ?? first }, set: { value.wrappedValue = $0 })) }
    }
    public var body: some View { make($value) }
}
struct EnvironmentScene<Base: Scene>: Scene, WindowScene {
    let base: Base
    let wrap: (AnyView) -> AnyView
    var body: Never { fatalError() }
    var rootView: AnyView { wrap(windowView(of: base)) }
}
extension EnvironmentScene: DocumentScene {
    /// The document groups inside, whose documents get what this scene sets.
    var parts: [DocumentPart] { documentParts(of: base).map { $0.wrapped(wrap) } }
}
extension Scene {
    public func environment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, _ value: V) -> some Scene { EnvironmentScene(base: self) { AnyView($0.environment(keyPath, value)) } }
    /// Changes what is in the scene's windows. For other modules of ours, such as SwiftData's.
    public func _windowModifier(_ modifier: some ViewModifier) -> some Scene { EnvironmentScene(base: self) { AnyView($0.modifier(modifier)) } }
    public func environment<T: AnyObject & Observable>(_ object: T?) -> some Scene { EnvironmentScene(base: self) { AnyView($0.environment(object)) } }
    public func environmentObject<T: ObservableObject>(_ object: T) -> some Scene { EnvironmentScene(base: self) { AnyView($0.environmentObject(object)) } }
    public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping (V, V) -> Void) -> some Scene { EnvironmentScene(base: self) { AnyView($0.onChange(of: value, initial: initial, action)) } }
    public func onChange<V: Equatable>(of value: V, initial: Bool = false, _ action: @escaping () -> Void) -> some Scene { onChange(of: value, initial: initial) { _, _ in action() } }
    public func onChange<V: Equatable>(of value: V, perform action: @escaping (_ newValue: V) -> Void) -> some Scene { onChange(of: value) { _, new in action(new) } }
}
/// Whether a scene is only for something that isn't there, so that the next one opens.
@MainActor private func isEmpty<S: Scene>(_ scene: S) -> Bool { (scene as? any MaybeEmptyScene)?.isEmpty == true }
@MainActor private protocol MaybeEmptyScene { var isEmpty: Bool { get } }
extension _OptionalScene: MaybeEmptyScene { fileprivate var isEmpty: Bool { scene.map { SwiftUI.isEmpty($0) } ?? true } }
extension AssistiveAccess: MaybeEmptyScene { fileprivate var isEmpty: Bool { true } }
extension _SceneList: MaybeEmptyScene { fileprivate var isEmpty: Bool { SwiftUI.isEmpty(first) && SwiftUI.isEmpty(next) } }
extension EnvironmentScene: MaybeEmptyScene { fileprivate var isEmpty: Bool { SwiftUI.isEmpty(base) } }
extension Scene {
    public func defaultAppStorage(_ store: UserDefaults) -> some Scene { EnvironmentScene(base: self) { AnyView($0.defaultAppStorage(store)) } }
    public func persistentSystemOverlays(_ preferredVisibility: Visibility) -> some Scene { EnvironmentScene(base: self) { AnyView($0.persistentSystemOverlays(preferredVisibility)) } }
    public func transformEnvironment<V>(_ keyPath: WritableKeyPath<EnvironmentValues, V>, transform: @escaping (inout V) -> Void) -> some Scene { EnvironmentScene(base: self) { AnyView($0.transformEnvironment(keyPath, transform: transform)) } }
}
@MainActor func windowView<S: Scene>(of scene: S) -> AnyView {
    (scene as? any WindowScene)?.rootView ?? windowView(of: scene.body)
}

@MainActor @preconcurrency
public protocol App {
    associatedtype Body: Scene
    @SceneBuilder var body: Body { get }
    init()
}
extension App {
    /// Starts the app on the platform host that was installed in `AppHost.run`.
    public static func main() { AppHost.run { AnyView(rootView(of: Self())) } }
}

/// Lets `@State` and similar work in the app struct.
struct AppBox<A: App>: DynamicPropertyBox { var app: A }
struct AppView<A: App>: View {
    var box: AppBox<A>
    var body: some View { windowView(of: box.app.body) }
}
@_spi(Host) @MainActor public func rootView<A: App>(of app: A) -> some View { AppView(box: AppBox(app: app)) }

/// How `App.main()` shows the app. The default prints the accessibility tree, so an app can run
/// before there is a renderer.
@_spi(Host) @MainActor public enum AppHost {
    private static var triedLibrary = false
    /// Unit tests that need the app run inside it. The host calls this once, between two turns of its loop.
    public static var guest: (@convention(c) () -> Void)?
    /// Shows a frame while the guest waits. The host sets it once the app has started.
    public static var pump: (() -> Void)?
    public static var run: (_ makeRootView: @escaping () -> AnyView) -> Void = { makeRootView in
        // A host library installs itself here when it is loaded.
        if let library = ProcessInfo.processInfo.environment["SWIFTUI_HOST"], !triedLibrary {
            triedLibrary = true
            if dlopen(library, RTLD_NOW) == nil { print("Cannot load \(library): \(String(cString: dlerror()))") } else { return run(makeRootView) }
        }
        let host = ViewHost(size: CGSize(width: 402, height: 874), safeAreaInsets: EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0), rootView: makeRootView())
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        print(String(decoding: (try? encoder.encode(host.accessibilityTree())) ?? Data(), as: UTF8.self))
    }
}

/// For XCTestAdditions, which finds these by name. UIKit has the same two.
@_cdecl("SIMSwiftUIWhenStarted") public func _simWhenStarted(_ guest: @escaping @convention(c) () -> Void) { MainActor.assumeIsolated { AppHost.guest = guest } }
@_cdecl("SIMSwiftUIPump") public func _simPump() -> Bool { MainActor.assumeIsolated { AppHost.pump?(); return AppHost.pump != nil } }

/// What the first window of a scene shows, for UIKit apps that bring scenes of SwiftUI.
@_spi(Host) @MainActor public func _rootOfScene(_ scene: some Scene) -> AnyView { (scene as? any WindowScene)?.rootView ?? _rootOfBody(scene.body) }
@MainActor private func _rootOfBody(_ scene: some Scene) -> AnyView { _rootOfScene(scene) }
