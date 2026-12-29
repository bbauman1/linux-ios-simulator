import UIKit

/// Views that fade, scale, slide and turn in and out, a card that grows in place, and a cross-fading number.
final class TransitionsViewController: UIViewController {
    private struct Tile {
        let name: String
        let color: UIColor
        let hidden: (UIView) -> Void
        let view = UIView()
    }

    private let tiles: [Tile] = [
        Tile(name: "fade", color: .systemBlue) { $0.alpha = 0 },
        Tile(name: "scale", color: .systemGreen) { $0.transform = CGAffineTransform(scaleX: 0.01, y: 0.01) },
        Tile(name: "slide", color: .systemOrange) { $0.transform = CGAffineTransform(translationX: 0, y: 80); $0.alpha = 0 },
        Tile(name: "turn", color: .systemPurple) { $0.transform = CGAffineTransform(rotationAngle: .pi / 2); $0.alpha = 0 },
    ]
    private let card = UIView(frame: CGRect(x: 16, y: 330, width: 100, height: 100))
    private let number = UILabel(frame: CGRect(x: 16, y: 660, width: 120, height: 60))
    private var isShown = true
    private var isExpanded = false
    private var count = 1

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        for (index, tile) in tiles.enumerated() {
            let x = 16 + CGFloat(index) * 88
            tile.view.frame = CGRect(x: x, y: 80, width: 72, height: 72)
            tile.view.backgroundColor = tile.color
            tile.view.layer.cornerRadius = 12
            let label = UILabel(frame: CGRect(x: x, y: 170, width: 72, height: 20))
            label.text = tile.name
            label.font = .systemFont(ofSize: 15)
            label.textAlignment = .center
            label.accessibilityIdentifier = "tile-\(tile.name)"
            [tile.view, label].forEach(view.addSubview)
        }
        addButton("Toggle", id: "toggle", y: 210) { [weak self] in self?.toggle() }

        card.backgroundColor = .systemIndigo
        card.layer.cornerRadius = 16
        view.addSubview(card)
        addButton("Expand", id: "expand", y: 270) { [weak self] in self?.expand() }

        number.text = "1"
        number.font = .monospacedDigitSystemFont(ofSize: 48, weight: .bold)
        number.accessibilityIdentifier = "number"
        view.addSubview(number)
        addButton("Count", id: "count", y: 730) { [weak self] in self?.increment() }
    }

    private func addButton(_ title: String, id: String, y: CGFloat, action: @escaping () -> Void) {
        let button = UIButton(configuration: .gray(), primaryAction: UIAction(title: title) { _ in action() })
        button.frame = CGRect(x: 16, y: y, width: 110, height: 44)
        button.accessibilityIdentifier = id
        view.addSubview(button)
    }

    private func toggle() {
        isShown.toggle()
        UIView.animate(withDuration: 0.6, delay: 0, options: .curveEaseInOut) {
            for tile in self.tiles {
                if self.isShown {
                    tile.view.alpha = 1
                    tile.view.transform = .identity
                } else {
                    tile.hidden(tile.view)
                }
            }
        }
    }

    private func expand() {
        isExpanded.toggle()
        UIView.animate(springDuration: 0.6, bounce: 0.2) {
            self.card.frame.size = self.isExpanded ? CGSize(width: 336, height: 300) : CGSize(width: 100, height: 100)
            self.card.layer.cornerRadius = self.isExpanded ? 40 : 16
        }
    }

    private func increment() {
        count += 1
        UIView.transition(with: number, duration: 0.4, options: .transitionCrossDissolve) {
            self.number.text = "\(self.count)"
        }
    }
}
