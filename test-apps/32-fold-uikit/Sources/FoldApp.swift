import UIKit

@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let window = UIWindow(windowScene: windowScene)
        window.rootViewController = makePage(UserDefaults.standard.string(forKey: "page") ?? "areas")
        window.makeKeyAndVisible()
        self.window = window
    }
}

/// One page for each `-page`.
@MainActor private func makePage(_ name: String) -> UIViewController {
    switch name {
    case "areas-title": UINavigationController(rootViewController: FactsController(title: "Title"))
    case "areas-large": LargeTitleController()
    case "hinge": HingeController()
    case "bar-1": ButtonsController(count: 1)
    case "bar-3": ButtonsController(count: 3)
    case "bar-6": ButtonsController(count: 6)
    case "bar-12": ButtonsController(count: 12)
    case "bar-kinds": ButtonKindsController()
    case "bar-bottom": BottomController()
    case "tabs-3": TabsController(count: 3)
    case "tabs-6": TabsController(count: 6)
    case "tabs-buttons": TabsController(count: 3, buttons: 3)
    case "sheet", "sheet-medium", "cover", "alert", "dialog", "popover", "menu": UINavigationController(rootViewController: OverController(kind: name))
    case "split": SplitController(style: .doubleColumn)
    case "split-3": SplitController(style: .tripleColumn)
    default: FactsController(title: "view")
    }
}

/// The sizes a view gets, as text. The blue area is inside the safe area, the red lines are the reserved regions.
final class FactsView: UIView {
    var name = ""
    private let inside = UIView(), label = UILabel()
    private var outlines: [UIView] = []

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .systemBackground
        inside.backgroundColor = .systemBlue.withAlphaComponent(0.1)
        label.numberOfLines = 0
        label.font = .monospacedSystemFont(ofSize: 11, weight: .regular)
        label.accessibilityIdentifier = "facts"
        addSubview(inside)
        addSubview(label)
    }

    required init?(coder: NSCoder) { fatalError() }

    override func safeAreaInsetsDidChange() {
        super.safeAreaInsetsDidChange()
        setNeedsLayout()
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        inside.frame = bounds.inset(by: safeAreaInsets)
        outlines.forEach { $0.removeFromSuperview() }
        outlines = []
        let edge = traitCollection.verticalBarEdge
        var lines = [
            "\(name) \(text(convert(bounds, to: nil)))",
            "safe \(text(safeAreaInsets))",
            "margins \(text(layoutMargins))",
            "classes \(text(traitCollection.horizontalSizeClass)) x \(text(traitCollection.verticalSizeClass))",
            "side bar \(edge == .leading ? "leading" : edge == .trailing ? "trailing" : "none")",
        ]
        for (kind, title) in [(ReservedRegion.Kind.division, "division"), (.occlusion, "occlusion")] {
            for region in reservedRegions(kind: kind, options: [.includeInactive]) {
                lines.append("\(title) \(text(region.frame)) \(region.isActive ? "active" : "inactive") margins \(text(region.margins))")
                let outline = UIView(frame: region.frame)
                outline.layer.borderColor = UIColor.red.cgColor
                outline.layer.borderWidth = 1
                insertSubview(outline, belowSubview: label)
                outlines.append(outline)
            }
        }
        label.text = lines.joined(separator: "\n")
        let size = label.sizeThatFits(CGSize(width: inside.bounds.width - 16, height: .greatestFiniteMagnitude))
        label.frame = CGRect(origin: CGPoint(x: inside.frame.minX + 8, y: inside.frame.minY + 8), size: size)
    }

    private func text(_ rect: CGRect) -> String { text([rect.minX, rect.minY, rect.width, rect.height]) }
    private func text(_ edges: UIEdgeInsets) -> String { text([edges.top, edges.left, edges.bottom, edges.right]) }
    private func text(_ numbers: [CGFloat]) -> String { numbers.map { String(format: "%g", ($0 * 100).rounded() / 100) }.joined(separator: " ") }
    private func text(_ size: UIUserInterfaceSizeClass) -> String { size == .regular ? "regular" : size == .compact ? "compact" : "none" }
}

class FactsController: UIViewController {
    init(title: String) {
        super.init(nibName: nil, bundle: nil)
        self.title = title
        navigationItem.largeTitleDisplayMode = .never
    }

    required init?(coder: NSCoder) { fatalError() }

    override func loadView() {
        let facts = FactsView()
        facts.name = title ?? ""
        view = facts
    }
}

/// Every change of the hinge as a line, newest first, with the size of the window at that moment.
final class HingeController: UIViewController {
    private let label = UILabel()
    private var lines: [String] = []

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        label.numberOfLines = 0
        label.font = .monospacedSystemFont(ofSize: 13, weight: .regular)
        label.accessibilityIdentifier = "lines"
        view.addSubview(label)
        view.addInteraction(UIHingeInteraction { [weak self] _, update in
            guard let hinge = update.hinge else { self?.add("no hinge"); return }
            let status = hinge.status == .closed ? "closed" : hinge.status == .partiallyOpen ? "partly" : hinge.status == .fullyOpen ? "open" : "unknown"
            self?.add("\(String(format: "%.1f", hinge.angle * 180 / .pi)) \(status)")
        })
    }

    override func viewWillTransition(to size: CGSize, with coordinator: any UIViewControllerTransitionCoordinator) {
        super.viewWillTransition(to: size, with: coordinator)
        add("size \(Int(size.width)) x \(Int(size.height))")
    }

    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        place()
    }

    private func add(_ line: String) {
        lines = Array(([line] + lines).prefix(20))
        label.text = lines.joined(separator: "\n")
        place()
    }

    private func place() {
        let area = view.bounds.inset(by: view.safeAreaInsets).insetBy(dx: 16, dy: 16)
        label.frame = CGRect(origin: area.origin, size: label.sizeThatFits(area.size))
    }
}
