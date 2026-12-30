import MetalKit
import UIKit

final class GameViewController: UIViewController {
    private let field = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice()), score = UILabel()
    private var renderer: GameRenderer?

    override var preferredStatusBarStyle: UIStatusBarStyle { .lightContent }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = UIColor(red: 0.04, green: 0.05, blue: 0.12, alpha: 1)
        field.clearColor = MTLClearColor(red: 0.04, green: 0.05, blue: 0.12, alpha: 1)
        field.accessibilityIdentifier = "field"
        score.font = .monospacedDigitSystemFont(ofSize: 28, weight: .bold)
        score.textColor = .white
        score.text = "0"
        for v in [field, score] {
            v.translatesAutoresizingMaskIntoConstraints = false
            view.addSubview(v)
        }
        NSLayoutConstraint.activate([
            field.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            field.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            field.centerYAnchor.constraint(equalTo: view.safeAreaLayoutGuide.centerYAnchor),
            field.heightAnchor.constraint(equalTo: field.widthAnchor, multiplier: 600 / 390),
            score.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            score.topAnchor.constraint(equalTo: field.topAnchor, constant: 8),
        ])
        do {
            let stop = UserDefaults.standard.object(forKey: "time") == nil ? nil : UserDefaults.standard.double(forKey: "time")
            let renderer = try GameRenderer(view: field, stopAt: stop)
            renderer.scored = { [weak self] in self?.score.text = "\($0)" }
            field.delegate = renderer
            self.renderer = renderer
        } catch {
            score.text = error.localizedDescription
        }
    }

    private func follow(_ touches: Set<UITouch>) {
        guard let touch = touches.first else { return }
        renderer?.game.finger = Float(touch.location(in: field).x / field.bounds.width) * Game.size.x
    }
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { follow(touches) }
    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) { follow(touches) }
}
