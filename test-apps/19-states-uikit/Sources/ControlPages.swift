import UIKit

/// A page with views below each other, each centered.
class ColumnViewController: UIViewController {
    let column = UIStackView()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        column.axis = .vertical
        column.alignment = .center
        column.spacing = 20
        column.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(column)
        NSLayoutConstraint.activate([
            column.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 20),
            column.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            column.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
        ])
    }

    func add(_ view: UIView, _ identifier: String, width: CGFloat? = nil) {
        view.accessibilityIdentifier = identifier
        if let width { view.widthAnchor.constraint(equalToConstant: width).isActive = true }
        column.addArrangedSubview(view)
    }
}

final class DotsViewController: ColumnViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Dots"
        view.backgroundColor = .secondarySystemBackground
        for (pages, current) in [(3, 0), (5, 2), (12, 5), (20, 0), (20, 10), (20, 19)] {
            add(dots(pages, current), "dots-\(pages)-\(current)")
        }
        let prominent = dots(5, 1)
        prominent.backgroundStyle = .prominent
        add(prominent, "prominent")
        let colored = dots(5, 1)
        colored.pageIndicatorTintColor = .systemYellow
        colored.currentPageIndicatorTintColor = .systemRed
        add(colored, "colored")
        let pictures = dots(5, 1)
        pictures.preferredIndicatorImage = UIImage(systemName: "star.fill")
        pictures.setIndicatorImage(UIImage(systemName: "heart.fill"), forPage: 0)
        add(pictures, "pictures")
    }

    private func dots(_ pages: Int, _ current: Int) -> UIPageControl {
        let control = UIPageControl()
        control.numberOfPages = pages
        control.currentPage = current
        control.pageIndicatorTintColor = .tertiaryLabel
        control.currentPageIndicatorTintColor = .label
        return control
    }
}

/// Progress bars, spinners standing still, and controls that are disabled.
final class ControlsViewController: ColumnViewController {
    override func viewDidLoad() {
        super.viewDidLoad()
        title = "Controls"
        for (style, name) in [(UIProgressView.Style.default, "progress-default"), (.bar, "progress-bar")] {
            let progress = UIProgressView(progressViewStyle: style)
            progress.progress = 0.4
            add(progress, name, width: 200)
        }
        let thick = UIProgressView(progressViewStyle: .default)
        thick.progress = 0.4
        thick.heightAnchor.constraint(equalToConstant: 12).isActive = true
        add(thick, "progress-thick", width: 200)
        for (style, name) in [(UIActivityIndicatorView.Style.medium, "spinner-medium"), (.large, "spinner-large")] {
            let spinner = UIActivityIndicatorView(style: style)
            spinner.hidesWhenStopped = false
            add(spinner, name)
        }
        let switches = UIStackView(arrangedSubviews: [true, false].map { on in
            let control = UISwitch()
            control.isOn = on
            control.isEnabled = false
            control.accessibilityIdentifier = on ? "switch-on" : "switch-off"
            return control
        })
        switches.spacing = 20
        add(switches, "switches")
        let slider = UISlider()
        slider.value = 0.6
        slider.isEnabled = false
        add(slider, "slider", width: 200)
        let stepper = UIStepper()
        stepper.isEnabled = false
        add(stepper, "stepper")
        let limit = UIStepper()
        limit.value = limit.minimumValue
        add(limit, "stepper-at-minimum")
        let segments = UISegmentedControl(items: ["One", "Two", "Three"])
        segments.selectedSegmentIndex = 1
        segments.isEnabled = false
        add(segments, "segments")
        let segment = UISegmentedControl(items: ["One", "Two", "Three"])
        segment.selectedSegmentIndex = 1
        segment.setEnabled(false, forSegmentAt: 2)
        add(segment, "segment")
        let field = UITextField()
        field.borderStyle = .roundedRect
        field.text = "Disabled field"
        field.isEnabled = false
        add(field, "field", width: 200)
        for (configuration, name) in [
            (UIButton.Configuration.filled(), "Filled"), (.tinted(), "Tinted"), (.gray(), "Gray"), (.plain(), "Plain"),
        ] {
            var configuration = configuration
            configuration.title = name
            let button = UIButton(configuration: configuration)
            button.isEnabled = false
            add(button, name)
        }
        column.spacing = 12
    }
}

/// The standard pages for "nothing here".
final class UnavailableViewController: UIViewController {
    enum Kind { case empty, buttons, loading, search }
    private let kind: Kind

    init(_ kind: Kind) {
        self.kind = kind
        super.init(nibName: nil, bundle: nil)
        title = "Library"
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        contentUnavailableConfiguration = configuration()
    }

    private func configuration() -> UIContentUnavailableConfiguration {
        switch kind {
        case .loading: return .loading()
        case .search:
            var search = UIContentUnavailableConfiguration.search()
            search.text = "No Results for “Quince”"
            return search
        case .empty, .buttons:
            var empty = UIContentUnavailableConfiguration.empty()
            empty.image = UIImage(systemName: "tray.fill")
            empty.text = "No Books"
            empty.secondaryText = "Books that you add to your library appear here, on all your devices."
            if kind == .buttons {
                empty.button = .borderedProminent()
                empty.button.title = "Add a Book"
                empty.secondaryButton = .plain()
                empty.secondaryButton.title = "Learn More"
            }
            return empty
        }
    }
}
