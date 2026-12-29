import UIKit

/// A button that opens into three more. All four share a glass container, so their shapes flow out of each other.
final class MergeViewController: UIViewController {
    private var isOpen = false
    private var extras: [UIVisualEffectView] = []
    private let toggle = UIButton(type: .system)

    override func viewDidLoad() {
        super.viewDidLoad()
        view.addSubview(StripesView(count: 15, width: 440))

        let containerEffect = UIGlassContainerEffect()
        containerEffect.spacing = 24
        let container = UIVisualEffectView(effect: containerEffect)
        container.frame = CGRect(x: 40, y: 300, width: 80, height: 360)
        view.addSubview(container)

        for (index, symbol) in ["pencil", "photo", "folder"].enumerated() {
            let glass = makeGlass(symbol: symbol)
            glass.contentView.subviews.first?.accessibilityIdentifier = "extra-\(index)"
            glass.isHidden = true
            extras.append(glass)
            container.contentView.addSubview(glass)
        }
        let main = makeGlass(symbol: nil)
        toggle.frame = main.bounds
        toggle.setImage(UIImage(systemName: "plus"), for: .normal)
        toggle.tintColor = .label
        toggle.accessibilityIdentifier = "toggle"
        toggle.accessibilityLabel = "Toggle"
        toggle.addAction(UIAction { [weak self] _ in self?.flip() }, for: .touchUpInside)
        main.contentView.addSubview(toggle)
        container.contentView.addSubview(main)
    }

    private func makeGlass(symbol: String?) -> UIVisualEffectView {
        let effect = UIGlassEffect(style: .regular)
        effect.isInteractive = true
        let glass = UIVisualEffectView(effect: effect)
        glass.frame = CGRect(x: 8, y: 288, width: 60, height: 60)
        glass.cornerConfiguration = .capsule()
        if let symbol {
            let image = UIImageView(image: UIImage(systemName: symbol))
            image.contentMode = .center
            image.tintColor = .label
            image.frame = glass.bounds
            image.isAccessibilityElement = true
            glass.contentView.addSubview(image)
        }
        return glass
    }

    private func flip() {
        isOpen.toggle()
        if isOpen { extras.forEach { $0.isHidden = false } }
        UIView.animate(springDuration: 0.6, bounce: 0.2) {
            for (index, glass) in self.extras.enumerated() {
                glass.frame.origin.y = self.isOpen ? 288 - CGFloat(index + 1) * 76 : 288
            }
            self.toggle.transform = self.isOpen ? CGAffineTransform(rotationAngle: .pi / 4) : .identity
        } completion: { _ in
            if !self.isOpen { self.extras.forEach { $0.isHidden = true } }
        }
    }
}
