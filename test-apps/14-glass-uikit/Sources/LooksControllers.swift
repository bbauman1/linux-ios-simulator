import SwiftUI
import UIKit

private func makeGlass(_ title: String, _ frame: CGRect, style: UIGlassEffect.Style = .regular, tint: UIColor? = nil, radius: CGFloat? = nil) -> UIVisualEffectView {
    let effect = UIGlassEffect(style: style)
    effect.tintColor = tint
    let glass = UIVisualEffectView(effect: effect)
    glass.frame = frame
    glass.cornerConfiguration = radius.map { .corners(radius: .fixed($0)) } ?? .capsule()
    let label = UILabel(frame: glass.bounds)
    label.text = title
    label.textColor = .label
    label.textAlignment = .center
    glass.contentView.addSubview(label)
    return glass
}

/// Small and large glass over one flat gray. A tap on the page goes to the next gray, dark and then bright again, to show where
/// the glass turns from light to dark and back.
final class FlipController: UIViewController {
    private let grays: [CGFloat] = [1, 0.8, 0.6, 0.5, 0.4, 0.3, 0.2, 0, 0.2, 0.3, 0.4, 0.5, 0.6, 0.8, 1]
    private var step = 0

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Flip"
        view.backgroundColor = UIColor(white: 1, alpha: 1)
        view.addSubview(makeGlass("Small", CGRect(x: 40, y: 200, width: 120, height: 44)))
        view.addSubview(makeGlass("Clear", CGRect(x: 40, y: 280, width: 120, height: 44), style: .clear))
        view.addSubview(makeGlass("Large", CGRect(x: 40, y: 360, width: 320, height: 200), radius: 34))
        let round = makeGlass("", CGRect(x: 240, y: 190, width: 62, height: 62))
        let heart = UIImageView(image: UIImage(systemName: "heart"))
        heart.tintColor = .label
        heart.contentMode = .center
        heart.frame = round.bounds
        round.contentView.addSubview(heart)
        view.addSubview(round)
        view.addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(next(_:))))
        navigationItem.rightBarButtonItem = UIBarButtonItem(image: UIImage(systemName: "square.and.arrow.up"), primaryAction: UIAction { _ in })
        navigationItem.rightBarButtonItem?.image = UIImage(systemName: "square.and.arrow.up")
        navigationItem.rightBarButtonItem?.accessibilityLabel = "Share"
        toolbarItems = [UIBarButtonItem(title: "Select", primaryAction: UIAction(title: "Select") { _ in })]
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        navigationController?.setToolbarHidden(false, animated: false)
    }

    @objc private func next(_ sender: UITapGestureRecognizer) {
        step += 1
        view.backgroundColor = UIColor(white: grays[step % grays.count], alpha: 1)
    }
}

/// Glass that is turned, tilted or scaled as a whole.
final class TurnedController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(StripesView(count: 15, width: 440))
        func add(_ title: String, _ x: CGFloat, _ y: CGFloat, _ change: (UIView) -> Void) {
            let glass = makeGlass(title, CGRect(x: x, y: y, width: 140, height: 60))
            change(glass)
            view.addSubview(glass)
        }
        add("15", 40, 110) { $0.transform = CGAffineTransform(rotationAngle: .pi / 12) }
        add("45", 220, 110) { $0.transform = CGAffineTransform(rotationAngle: .pi / 4) }
        add("90", 40, 310) { $0.transform = CGAffineTransform(rotationAngle: .pi / 2) }
        add("Scaled", 220, 310) { $0.transform = CGAffineTransform(scaleX: 1.4, y: 1.4) }
        add("Tilted", 40, 510) {
            var tilt = CATransform3DIdentity
            tilt.m34 = -1 / 500
            $0.transform3D = CATransform3DRotate(tilt, 40 * .pi / 180, 0, 1, 0)
        }
        add("Faded", 220, 510) { $0.alpha = 0.5 }
    }
}

/// Glass at opacities of 1, 0.7, 0.4 and 0.1 on a flat dark green, to show how it fades: plain glass, and buttons that are on and off.
final class FadedController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.1, green: 0.25, blue: 0.15, alpha: 1)
        for (index, alpha) in [1, 0.7, 0.4, 0.1].enumerated() {
            let y = 110 + CGFloat(index) * 170
            func add(_ item: UIView) {
                item.alpha = alpha
                view.addSubview(item)
            }
            func button(_ title: String, _ configuration: UIButton.Configuration, _ x: CGFloat, _ y: CGFloat) -> UIButton {
                let button = UIButton(configuration: configuration)
                button.configuration?.title = title
                button.frame = CGRect(x: x, y: y, width: 160, height: 50)
                return button
            }
            add(makeGlass("Glass", CGRect(x: 25, y: y, width: 160, height: 50)))
            let off = button("Off", .prominentGlass(), 215, y)
            off.isEnabled = false
            add(off)
            add(button("Prominent", .prominentGlass(), 25, y + 75))
            add(button("Button", .glass(), 215, y + 75))
        }
    }
}

/// Tinted glass and controls with another accent than blue: `-accent orange|green|pink|yellow`.
final class AccentController: UITabBarController {
    private let accents: [String: UIColor] = ["orange": .systemOrange, "green": .systemGreen, "pink": .systemPink, "yellow": .systemYellow]

    override func viewDidLoad() {
        super.viewDidLoad()
        let accent = accents[UserDefaults.standard.string(forKey: "accent") ?? ""] ?? .systemOrange
        view.tintColor = accent
        tabs = [
            UITab(title: "Home", image: UIImage(systemName: "house"), identifier: "home") { _ in AccentPageController(accent: accent) },
            UITab(title: "Library", image: UIImage(systemName: "books.vertical"), identifier: "library") { _ in
                UINavigationController(rootViewController: StripesViewController(title: "Library"))
            },
        ]
    }
}

final class AccentPageController: UIViewController {
    private let accent: UIColor

    init(accent: UIColor) {
        self.accent = accent
        super.init(nibName: nil, bundle: nil)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(StripesView(count: 15, width: 440))
        func button(_ title: String, _ configuration: UIButton.Configuration, _ x: CGFloat) {
            var configuration = configuration
            configuration.title = title
            let button = UIButton(configuration: configuration)
            button.frame.origin = CGPoint(x: x, y: 110)
            button.sizeToFit()
            button.frame.origin = CGPoint(x: x, y: 110)
            view.addSubview(button)
        }
        button("Prominent", .prominentGlass(), 40)
        button("Glass", .glass(), 220)
        view.addSubview(makeGlass("Tinted", CGRect(x: 40, y: 190, width: 140, height: 60), tint: accent))
        view.addSubview(makeGlass("Half", CGRect(x: 220, y: 190, width: 140, height: 60), tint: accent.withAlphaComponent(0.5)))
        view.addSubview(makeGlass("Clear", CGRect(x: 40, y: 290, width: 140, height: 60), style: .clear, tint: accent))
        let toggle = UISwitch()
        toggle.frame.origin = CGPoint(x: 220, y: 300)
        toggle.isOn = true
        toggle.onTintColor = accent
        view.addSubview(toggle)
        let slider = UISlider(frame: CGRect(x: 40, y: 390, width: 320, height: 34))
        slider.value = 0.5
        view.addSubview(slider)
    }
}

/// Glass that reacts to a finger, on a flat gray: small and large pieces, buttons, two pieces that share a container, and one
/// piece that isn't interactive.
final class PressController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(white: 0.5, alpha: 1)
        func piece(_ title: String, _ frame: CGRect, style: UIGlassEffect.Style = .regular, radius: CGFloat? = nil, isInteractive: Bool = true) -> UIVisualEffectView {
            let glass = makeGlass(title, frame, style: style, radius: radius)
            let effect = UIGlassEffect(style: style)
            effect.isInteractive = isInteractive
            glass.effect = effect
            return glass
        }
        func button(_ title: String, _ configuration: UIButton.Configuration, _ x: CGFloat) {
            let button = UIButton(configuration: configuration)
            button.configuration?.title = title
            button.frame = CGRect(x: x, y: 450, width: 160, height: 50)
            view.addSubview(button)
        }
        let round = piece("", CGRect(x: 40, y: 110, width: 60, height: 60))
        let heart = UIImageView(image: UIImage(systemName: "heart"))
        heart.tintColor = .label
        heart.contentMode = .center
        heart.frame = round.bounds
        round.contentView.addSubview(heart)
        view.addSubview(round)
        view.addSubview(piece("Small", CGRect(x: 200, y: 115, width: 160, height: 50)))
        view.addSubview(piece("Large", CGRect(x: 41, y: 230, width: 320, height: 160), radius: 34))
        button("Button", .glass(), 25)
        button("Prominent", .prominentGlass(), 215)
        let containerEffect = UIGlassContainerEffect()
        containerEffect.spacing = 24
        let container = UIVisualEffectView(effect: containerEffect)
        container.frame = CGRect(x: 96, y: 560, width: 210, height: 60)
        container.contentView.addSubview(piece("Left", CGRect(x: 0, y: 0, width: 100, height: 60)))
        container.contentView.addSubview(piece("Right", CGRect(x: 110, y: 0, width: 100, height: 60)))
        view.addSubview(container)
        view.addSubview(piece("Plain", CGRect(x: 25, y: 700, width: 160, height: 50), isInteractive: false))
        view.addSubview(piece("Clear", CGRect(x: 215, y: 700, width: 160, height: 50), style: .clear))
    }
}

/// Search bars that an app puts into its own page, outside of a navigation bar.
final class SearchBarsController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        let band = UIView(frame: CGRect(x: 0, y: 420, width: 402, height: 400))
        band.backgroundColor = .systemTeal
        view.addSubview(band)
        func bar(_ y: CGFloat, _ name: String, minimal: Bool = false, change: (UISearchBar) -> Void = { _ in }) {
            let bar = UISearchBar()
            bar.placeholder = name
            bar.searchBarStyle = minimal ? .minimal : .default
            change(bar)
            bar.accessibilityIdentifier = name
            let size = bar.sizeThatFits(CGSize(width: 402, height: 0))
            bar.frame = CGRect(x: 0, y: y, width: 402, height: size.height)
            view.addSubview(bar)
        }
        bar(80, "Default")
        bar(150, "Minimal", minimal: true)
        bar(220, "Cancel") { $0.showsCancelButton = true; $0.text = "typed" }
        bar(290, "Scopes") { $0.scopeButtonTitles = ["All", "Some"]; $0.showsScopeBar = true }
        bar(440, "Default on teal")
        bar(510, "Minimal on teal", minimal: true)
        bar(580, "Cancel on teal", minimal: true) { $0.showsCancelButton = true; $0.text = "typed" }
    }
}

/// Glass whose content fills it with a material or a color, to show whether the light on its edge lies above the content.
final class FilledController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(white: 0.3, alpha: 1)
        let fills: [(String, UIView?)] = [
            ("Glass", nil), ("Thin material", UIVisualEffectView(effect: UIBlurEffect(style: .systemUltraThinMaterial))),
            ("Material", UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))), ("Red", colored(.systemRed)),
            ("Light red", colored(.systemRed.withAlphaComponent(0.3))),
        ]
        for (index, (title, fill)) in fills.enumerated() {
            let glass = makeGlass(title, CGRect(x: 16, y: 80 + CGFloat(index) * 110, width: 370, height: 91), radius: 28)
            if let fill {
                fill.frame = glass.bounds
                fill.layer.cornerRadius = 28
                fill.clipsToBounds = true
                glass.contentView.insertSubview(fill, at: 0)
            }
            view.addSubview(glass)
        }
    }

    private func colored(_ color: UIColor) -> UIView {
        let view = UIView()
        view.backgroundColor = color
        return view
    }
}

/// Solid colors on glass, which iOS changes in some cases. The page is dark on the left and light on the right.
final class SolidController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(white: 0.2, alpha: 1)
        let light = UIView(frame: CGRect(x: 201, y: 0, width: 201, height: 874))
        light.backgroundColor = UIColor(white: 0.9, alpha: 1)
        view.addSubview(light)
        let own = UIColor(red: 0.9, green: 0.2, blue: 0.25, alpha: 1)
        let fills: [(String, UIColor)] = [
            ("System red", .systemRed), ("Own red", own), ("Nearly opaque", .systemRed.withAlphaComponent(0.95)),
            ("Blue", .systemBlue), ("Gray", .systemGray), ("White", .white),
        ]
        for (index, (title, color)) in fills.enumerated() {
            let glass = makeGlass(title, frame(index), radius: 20)
            glass.contentView.insertSubview(block(color, glass.bounds), at: 0)
            view.addSubview(glass)
        }
        // Not the first view in the glass, but inside another one.
        let nested = makeGlass("Nested", frame(6), radius: 20), holder = UIView(frame: nested.bounds)
        holder.addSubview(block(.systemRed, nested.bounds))
        nested.contentView.insertSubview(holder, at: 0)
        view.addSubview(nested)
        let small = makeGlass("", frame(7), radius: 20)
        small.contentView.addSubview(block(.systemRed, CGRect(x: 40, y: 10, width: 60, height: 40), radius: 0))
        small.contentView.addSubview(block(own, CGRect(x: 130, y: 10, width: 60, height: 40), radius: 0))
        let label = UILabel(frame: CGRect(x: 220, y: 5, width: 120, height: 50))
        (label.text, label.font, label.textColor) = ("Red", .systemFont(ofSize: 40, weight: .black), .systemRed)
        small.contentView.addSubview(label)
        view.addSubview(small)
        view.addSubview(block(.systemRed, frame(8)))
    }

    private func frame(_ index: Int) -> CGRect { CGRect(x: 16, y: 70 + CGFloat(index) * 75, width: 370, height: 60) }
    private func block(_ color: UIColor, _ frame: CGRect, radius: CGFloat = 20) -> UIView {
        let view = UIView(frame: frame)
        view.backgroundColor = color
        view.layer.cornerRadius = radius
        return view
    }
}

/// See-through tints. The page is green on the left and gray on the right.
final class TintedController: UIViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.25, green: 0.6, blue: 0.4, alpha: 1)
        let gray = UIView(frame: CGRect(x: 201, y: 0, width: 201, height: 874))
        gray.backgroundColor = UIColor(white: 0.75, alpha: 1)
        view.addSubview(gray)
        let purple = UIColor(red: 0.5, green: 0.2, blue: 0.8, alpha: 1)
        let tints: [(String, UIColor?)] = [
            ("No tint", nil), ("White 10%", UIColor(white: 1, alpha: 0.1)), ("White 30%", UIColor(white: 1, alpha: 0.3)),
            ("Black 20%", UIColor(white: 0, alpha: 0.2)), ("Red 20%", UIColor(red: 0.9, green: 0.2, blue: 0.25, alpha: 0.2)),
            ("Purple 50%", purple.withAlphaComponent(0.5)), ("Purple", purple),
        ]
        for (index, (title, tint)) in tints.enumerated() {
            view.addSubview(makeGlass(title, CGRect(x: 16, y: 62 + CGFloat(index) * 60, width: 370, height: 48), tint: tint, radius: 24))
        }
        for index in 0..<2 {
            view.addSubview(makeGlass(tints[index].0, CGRect(x: 16, y: 486 + CGFloat(index) * 180, width: 370, height: 165), tint: tints[index].1, radius: 34))
        }
    }
}

/// Which buttons in bars take a tint color. `-tint window|bar|item|none` says where it is set.
/// An app's own views as bar items: `-views round|wide|lone|bottom`.
final class OwnViewsController: UINavigationController {
    private func own(_ width: CGFloat, _ height: CGFloat, _ color: UIColor, radius: CGFloat = 0) -> UIBarButtonItem {
        let view = UIView(frame: CGRect(x: 0, y: 0, width: width, height: height))
        view.backgroundColor = color
        view.layer.cornerRadius = radius
        return UIBarButtonItem(customView: view)
    }

    private func label(_ text: String) -> UIBarButtonItem {
        let label = UILabel()
        label.text = text
        label.font = .systemFont(ofSize: 17, weight: .bold)
        return UIBarButtonItem(customView: label)
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        let page = UIViewController(), stripes = StripesView(count: 20, width: 402)
        page.view.addSubview(stripes)
        page.title = "Own"
        let text = UIBarButtonItem(title: "Edit", style: .plain, target: nil, action: nil)
        let plus = UIBarButtonItem(image: UIImage(systemName: "plus"), style: .plain, target: nil, action: nil)
        switch UserDefaults.standard.string(forKey: "views") {
        case "wide":  // a long text, and a view that is higher than the bar
            page.navigationItem.leftBarButtonItem = label("A long text at the leading side")
            page.navigationItem.rightBarButtonItem = own(60, 60, .systemOrange)
        case "lone":  // without the shared glass, and apart from the others
            let bare = own(30, 30, .systemOrange, radius: 15), apart = own(30, 30, .systemPink, radius: 15)
            bare.hidesSharedBackground = true
            apart.sharesBackground = false
            page.navigationItem.leftBarButtonItems = [bare, own(30, 30, .systemTeal, radius: 15)]
            page.navigationItem.rightBarButtonItems = [apart, plus]
        case "bottom":
            page.toolbarItems = [own(30, 30, .systemOrange, radius: 15), plus, .flexibleSpace(), label("Own"), .flexibleSpace(), own(30, 30, .systemPink), own(40, 30, .systemTeal)]
            setToolbarHidden(false, animated: false)
        case "symbols":  // wide symbols, each alone on its glass
            func symbol(_ name: String) -> UIBarButtonItem { UIBarButtonItem(image: UIImage(systemName: name), style: .plain, target: nil, action: nil) }
            page.navigationItem.leftBarButtonItem = symbol("eye.fill")
            page.navigationItem.rightBarButtonItem = symbol("person.3.fill")
            page.toolbarItems = [symbol("house"), .flexibleSpace(), symbol("rectangle.split.3x1"), .flexibleSpace(), symbol("bed.double.fill")]
            setToolbarHidden(false, animated: false)
        case "segments":  // as the title, and as a button
            page.navigationItem.titleView = UISegmentedControl(items: ["Income", "Spending"])
            let switcher = UISegmentedControl(items: ["A", "B"])
            switcher.selectedSegmentIndex = 1
            page.navigationItem.leftBarButtonItem = UIBarButtonItem(customView: switcher)
        default:
            page.navigationItem.leftBarButtonItems = [own(36, 36, .systemOrange, radius: 18), text]
            page.navigationItem.rightBarButtonItems = [own(30, 30, .systemPink, radius: 15), plus, own(40, 30, .systemTeal)]
        }
        setViewControllers([page], animated: false)
    }
}

final class BarTintController: UINavigationController {
    private let place = UserDefaults.standard.string(forKey: "tint") ?? "none"

    override func viewDidLoad() {
        super.viewDidLoad()
        let page = UIViewController()
        page.view.backgroundColor = .systemBackground
        page.title = "Tint"
        func symbol(_ name: String) -> UIBarButtonItem { UIBarButtonItem(image: UIImage(systemName: name), style: .plain, target: nil, action: nil) }
        let text = UIBarButtonItem(title: "Text", style: .plain, target: nil, action: nil), add = symbol("plus")
        let menu = UIBarButtonItem(image: UIImage(systemName: "circle.lefthalf.filled"), menu: UIMenu(children: [UIAction(title: "First") { _ in }, UIAction(title: "Second", image: UIImage(systemName: "star")) { _ in }]))
        let done = UIBarButtonItem(image: UIImage(systemName: "checkmark"), style: .prominent, target: nil, action: nil)
        let share = symbol("square.and.arrow.up"), select = UIBarButtonItem(title: "Select", style: .plain, target: nil, action: nil)
        page.navigationItem.leftBarButtonItem = text
        page.navigationItem.rightBarButtonItems = [done, .fixedSpace(0), menu, add]
        page.toolbarItems = [share, .flexibleSpace(), select]
        let plain = UIButton(configuration: .plain()), glass = UIButton(configuration: .glass())
        plain.setTitle("Plain", for: .normal)
        glass.setTitle("Glass", for: .normal)
        for (index, button) in [plain, glass].enumerated() {
            button.frame = CGRect(x: 141, y: 380 + index * 70, width: 120, height: 44)
            page.view.addSubview(button)
        }
        if place == "item" { for item in [text, add, menu, done, share, select] { item.tintColor = .systemOrange } }
        if place == "bar" { navigationBar.tintColor = .systemOrange; toolbar.tintColor = .systemOrange }
        setViewControllers([page], animated: false)
        setToolbarHidden(false, animated: false)
    }

    override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        if place == "window" { view.window?.tintColor = .systemOrange }
    }

    override func viewIsAppearing(_ animated: Bool) {
        super.viewIsAppearing(animated)
        if place == "window" { view.window?.tintColor = .systemOrange }
    }
}

/// A UIKit scroll view with SwiftUI's `safeAreaBar` above and below it, which hold UIKit glass.
final class HostedBarsController: UIViewController {
    private struct Scrolling: UIViewRepresentable {
        let scroll: UIScrollView
        func makeUIView(context: Context) -> UIScrollView { scroll }
        func updateUIView(_ view: UIScrollView, context: Context) {}
    }
    private struct Glass: UIViewRepresentable {
        let title: String
        func makeUIView(context: Context) -> UIVisualEffectView { makeGlass(title, CGRect(x: 0, y: 0, width: 300, height: 44), style: .clear) }
        func updateUIView(_ view: UIVisualEffectView, context: Context) {}
    }
    private struct Page: View {
        let scroll: UIScrollView
        var body: some View {
            Scrolling(scroll: scroll).ignoresSafeArea()
                .safeAreaBar(edge: .top) { Glass(title: "Above").frame(width: 300, height: 44).padding(8) }
                .safeAreaBar(edge: .bottom) { Glass(title: "Below").frame(width: 300, height: 44).padding(8) }
        }
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Bars"
        view.backgroundColor = .systemBackground
        let scroll = UIScrollView(), stack = UIStackView()
        stack.axis = .vertical
        for row in 0..<40 {
            let label = UILabel()
            label.text = "Row \(row) scrolls under both bars"
            label.heightAnchor.constraint(equalToConstant: 44).isActive = true
            stack.addArrangedSubview(label)
        }
        stack.frame = CGRect(x: 20, y: 0, width: 340, height: 40 * 44)
        scroll.addSubview(stack)
        scroll.contentSize = CGSize(width: 340, height: 40 * 44)
        scroll.alwaysBounceVertical = true
        let host = UIHostingController(rootView: Page(scroll: scroll))
        addChild(host)
        host.view.frame = view.bounds
        host.view.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        view.addSubview(host.view)
        host.didMove(toParent: self)
        setContentScrollView(scroll, for: .top)
    }
}
