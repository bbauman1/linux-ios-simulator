@_spi(Host) import SwiftUI
import UIKit
// UIHostingController and its relatives.

public struct UIHostingControllerSizingOptions: OptionSet, Sendable {
    public let rawValue: Int
    public init(rawValue: Int) { self.rawValue = rawValue }
    public static let preferredContentSize = Self(rawValue: 1), intrinsicContentSize = Self(rawValue: 2)
}

@preconcurrency @MainActor
open class UIHostingController<Content: View>: UIViewController {
    let content: HostView
    private let page = PageInBar()
    public var rootView: Content { didSet { content.setRoot(AnyView(rootView)) } }
    public init(rootView: Content) {
        self.rootView = rootView
        content = HostView(root: AnyView(rootView))
        super.init(nibName: nil, bundle: nil)
    }
    public init?(coder: NSCoder, rootView: Content) {
        self.rootView = rootView
        content = HostView(root: AnyView(rootView))
        super.init(coder: coder)
    }
    public required init?(coder: NSCoder) { fatalError("init(coder:) must be implemented in a subclass and call super.init(coder:rootView:)") }
    open override func loadView() {
        content.backgroundColor = .systemBackground
        content.onStatusBar = { [weak self] in
            self?.setNeedsStatusBarAppearanceUpdate()
            self?.setNeedsUpdateOfHomeIndicatorAutoHidden()
        }
        page.attach(to: self, content.navigation)
        content.onBar = { [weak self] in self?.show($0) }
        content.onContentUnder = { [weak self] top, bottom in if let self { _simShowContentUnder(self, top: top, bottom: bottom) } }
        view = content
    }
    private var barItems = HostedBarItems()
    private func show(_ bar: HostedBar) { barItems.show(bar, on: self, environment: content); page.show(hidesBar: bar.isHidden) }
    public var sizingOptions: UIHostingControllerSizingOptions = [] {
        didSet { content.sizesContent = sizingOptions.contains(.intrinsicContentSize); content.invalidateIntrinsicContentSize() }
    }
    open func sizeThatFits(in size: CGSize) -> CGSize { content.sizeThatFits(size) }

    func whenGone(_ action: (@MainActor () -> Void)?) { page.onPop = action }
    open override func viewWillAppear(_ animated: Bool) { super.viewWillAppear(animated); page.appears(animated) }
    open override func didMove(toParent parent: UIViewController?) { super.didMove(toParent: parent); if parent == nil { page.left() } }

    // `statusBarHidden`, `toolbarColorScheme` and `persistentSystemOverlays` of the views inside
    open override var prefersStatusBarHidden: Bool { content.statusBar.isHidden }
    open override var preferredStatusBarStyle: UIStatusBarStyle { switch content.statusBar.scheme { case .dark: .lightContent; case .light: .darkContent; default: .default } }
    open override var prefersHomeIndicatorAutoHidden: Bool { content.statusBar.hidesHomeIndicator }
    /// Which parts of the screen's covered edges the content keeps clear of. Empty: none.
    public var safeAreaRegions: SafeAreaRegions = .all { didSet { content.safeAreaRegions = safeAreaRegions } }
    public var _disableSafeArea: Bool { get { safeAreaRegions.isEmpty } set { safeAreaRegions = newValue ? [] : .all } }
    /// Shows a new `rootView` at once rather than with the next frame, which Lottie's hosting views count on.
    public func _render(seconds: Double) { loadViewIfNeeded(); content._renderNow() }
}

/// The view inside a hosting controller, which some libraries make on their own.
@preconcurrency @MainActor
open class _UIHostingView<Content: View>: UIView, _SIMFitsWidth {
    let content: HostView
    public var rootView: Content { didSet { content.setRoot(AnyView(rootView)) } }
    public required init(rootView: Content) {
        self.rootView = rootView
        content = HostView(root: AnyView(rootView))
        content.sizesContent = true
        super.init(frame: .zero)
        addSubview(content)
        _simUseWidth(self)
    }
    public func _render(seconds: Double) { layoutIfNeeded(); content._renderNow() }
    public func _setLayoutWidth(_ width: Double) -> Bool { content._setLayoutWidth(width) }
    public var _layoutSize: CGSize { content._layoutSize }
    public required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
    open override func layoutSubviews() { super.layoutSubviews(); content.frame = bounds }
    open override func sizeThatFits(_ size: CGSize) -> CGSize { content.sizeThatFits(size) }
    open override var intrinsicContentSize: CGSize { content.intrinsicContentSize }
}

/// SwiftUI content for cells and other views that take a content configuration.
public struct UIHostingConfiguration<Content: View, Background: View>: UIContentConfiguration {
    var content: Content, background: Background
    var insets = NSDirectionalEdgeInsets(top: 11, leading: 16, bottom: 11, trailing: 16), minimum = CGSize(width: 0, height: 44)
    public init(@ViewBuilder content: () -> Content) where Background == EmptyView { self.content = content(); background = EmptyView() }
    init(content: Content, background: Background) { self.content = content; self.background = background }

    public func margins(_ edges: Edge.Set = .all, _ length: CGFloat) -> Self {
        margins(edges, EdgeInsets(top: length, leading: length, bottom: length, trailing: length))
    }
    public func margins(_ edges: Edge.Set = .all, _ i: EdgeInsets) -> Self {
        var c = self
        if edges.contains(.top) { c.insets.top = i.top }
        if edges.contains(.leading) { c.insets.leading = i.leading }
        if edges.contains(.bottom) { c.insets.bottom = i.bottom }
        if edges.contains(.trailing) { c.insets.trailing = i.trailing }
        return c
    }
    public func minSize(width: CGFloat? = nil, height: CGFloat? = nil) -> Self { var c = self; c.minimum = CGSize(width: width ?? 0, height: height ?? 0); return c }
    public func background<B: View>(@ViewBuilder content b: () -> B) -> UIHostingConfiguration<Content, B> {
        var c = UIHostingConfiguration<Content, B>(content: content, background: b()); c.insets = insets; c.minimum = minimum; return c
    }
    public func background<S: ShapeStyle>(_ style: S) -> UIHostingConfiguration<Content, some View> { background { Rectangle().fill(style) } }
    @MainActor func root() -> AnyView {
        AnyView(content.padding(EdgeInsets(top: insets.top, leading: insets.leading, bottom: insets.bottom, trailing: insets.trailing))
            .frame(minWidth: minimum.width, maxWidth: .infinity, minHeight: minimum.height, alignment: .leading).background { background })
    }
    @MainActor public func makeContentView() -> any UIView & UIContentView { HostingContentView(self) { ($0 as? Self)?.root() } }
    public func updated(for state: any UIConfigurationState) -> Self { self }
}
@MainActor private final class HostingContentView: UIView, UIContentView {
    private let host: HostView, make: (any UIContentConfiguration) -> AnyView?
    var configuration: any UIContentConfiguration { didSet { if let root = make(configuration) { host.setRoot(root) } } }
    init(_ c: any UIContentConfiguration, _ make: @escaping (any UIContentConfiguration) -> AnyView?) {
        configuration = c; self.make = make
        host = HostView(root: make(c)!)
        host.sizesContent = true
        super.init(frame: .zero)
        host.translatesAutoresizingMaskIntoConstraints = false
        addSubview(host)
        NSLayoutConstraint.activate([host.topAnchor.constraint(equalTo: topAnchor), host.leadingAnchor.constraint(equalTo: leadingAnchor),
                                     host.bottomAnchor.constraint(equalTo: bottomAnchor), host.trailingAnchor.constraint(equalTo: trailingAnchor)])
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}

// MARK: SwiftUI apps that have UIKit views run on UIKit as a whole

@MainActor enum Launch {
    static var delegate: AnyObject?  // the app's own, from UIApplicationDelegateAdaptor
    static var window: UIWindow?
    /// SwiftUI gives every view the app's own delegate, and that of the scene, if they can be observed.
    static func sharing(_ delegate: AnyObject?, in view: AnyView) -> AnyView {
        func observable<T: Observable & AnyObject>(_ o: T) -> AnyView { AnyView(view.environment(o)) }
        func object<T: ObservableObject>(_ o: T) -> AnyView { AnyView(view.environmentObject(o)) }
        if let o = delegate as? any (Observable & AnyObject) { return observable(o) }
        if let o = delegate as? any ObservableObject { return object(o) }
        return view
    }
    static func run(_ makeRootView: () -> AnyView) -> Never {
        let made = makeRootView()  // makes the app's struct, which may set the delegate
        let root = Launch.sharing(delegate, in: made)
        exit(_simStart(delegate: delegate ?? SwiftUIAppDelegate()) {
            // The window comes after the scene, as the app's delegate may prepare things when it is asked about the scene
            let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene
            let w = scene.map { UIWindow(windowScene: $0) } ?? UIWindow(frame: UIScreen.main.bounds)
            w.rootViewController = UIHostingController(rootView: sharing(scene?.delegate, in: root))
            w.makeKeyAndVisible()
            window = w
        })
    }
}
/// A scene delegate of a UIKit app whose window shows a scene of SwiftUI.
@MainActor @preconcurrency public protocol UIHostingSceneDelegate: UISceneDelegate {
    associatedtype RootScene: Scene
    @SceneBuilder static var rootScene: RootScene { get }
}
@MainActor private enum HostedScenes {
    static var windows: [UIWindow] = []
    static func connected(_ scene: UIWindowScene) {
        func root<D: UIHostingSceneDelegate>(_ delegate: D) -> AnyView { _rootOfScene(D.rootScene) }
        guard let delegate = scene.delegate as? any UIHostingSceneDelegate, scene.windows.isEmpty else { return }
        let window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: Launch.sharing(delegate, in: root(delegate)))
        window.makeKeyAndVisible()
        windows.append(window)
    }
}
final class SwiftUIAppDelegate: UIResponder, UIApplicationDelegate {}
@used @section(".init_array") private let install: @convention(c) () -> Void = {
    MainActor.assumeIsolated { AppHost.run = { Launch.run($0) } }
    _ = NotificationCenter.default.addObserver(forName: UIScene.willConnectNotification, object: nil, queue: nil) { note in
        MainActor.assumeIsolated { if let scene = note.object as? UIWindowScene { HostedScenes.connected(scene) } }
    }
}
