import UIKit

/// Glass button styles and the standard controls over stripes.
final class ControlsViewController: UIViewController {
    private let status = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(StripesView(count: 15, width: 440))

        status.text = "Ready"
        status.accessibilityIdentifier = "status"
        status.frame = CGRect(x: 200, y: 90, width: 180, height: 40)
        view.addSubview(status)

        addButton("Glass", id: "glass", .glass(), y: 150)
        addButton("Prominent", id: "prominent", .prominentGlass(), y: 210)
        addButton("Clear", id: "clear", .clearGlass(), y: 270)
        var symbol = UIButton.Configuration.glass()
        symbol.image = UIImage(systemName: "heart")
        let heart = addButton(nil, id: "heart", symbol, y: 330)
        heart.accessibilityLabel = "Heart"
        heart.frame.size.width = 44

        let slider = UISlider(frame: CGRect(x: 24, y: 410, width: 340, height: 40))
        slider.value = 0.4
        slider.accessibilityIdentifier = "slider"
        let toggle = UISwitch(frame: CGRect(x: 24, y: 480, width: 64, height: 31))
        toggle.isOn = true
        toggle.accessibilityIdentifier = "switch"
        let segments = UISegmentedControl(items: ["Day", "Week", "Month"])
        segments.frame = CGRect(x: 24, y: 545, width: 340, height: 36)
        segments.selectedSegmentIndex = 0
        segments.accessibilityIdentifier = "segments"
        let stepper = UIStepper(frame: CGRect(x: 24, y: 610, width: 94, height: 32))
        stepper.accessibilityIdentifier = "stepper"
        [slider, toggle, segments, stepper].forEach(view.addSubview)
    }

    @discardableResult
    private func addButton(_ title: String?, id: String, _ configuration: UIButton.Configuration, y: CGFloat) -> UIButton {
        var configuration = configuration
        configuration.title = title
        let button = UIButton(configuration: configuration, primaryAction: UIAction { [weak self] _ in self?.status.text = "Tapped \(id)" })
        button.frame = CGRect(x: 24, y: y, width: 140, height: 44)
        button.accessibilityIdentifier = id
        view.addSubview(button)
        return button
    }
}
