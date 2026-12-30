import MetalKit
import UIKit

protocol Renderer: MTKViewDelegate {
    init(view: MTKView) throws
}

/// An MTKView between ordinary views, with a round corner and a label on top
final class MetalViewController: UIViewController {
    private let make: any Renderer.Type
    private var renderer: (any Renderer)?
    private let metalView = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())

    init(title: String, renderer: any Renderer.Type) {
        make = renderer
        super.init(nibName: nil, bundle: nil)
        self.title = title
    }
    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        metalView.layer.cornerRadius = 24
        metalView.layer.masksToBounds = true
        metalView.accessibilityIdentifier = "metal"
        metalView.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(metalView)
        let label = UILabel()
        label.font = .preferredFont(forTextStyle: .headline)
        label.textColor = .white
        label.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(label)
        NSLayoutConstraint.activate([
            metalView.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 16),
            metalView.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 16),
            metalView.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -16),
            metalView.heightAnchor.constraint(equalTo: metalView.widthAnchor),
            label.leadingAnchor.constraint(equalTo: metalView.leadingAnchor, constant: 16),
            label.bottomAnchor.constraint(equalTo: metalView.bottomAnchor, constant: -16),
        ])
        do {
            renderer = try make.init(view: metalView)
            metalView.delegate = renderer
            label.text = metalView.device == nil ? "No device" : "Drawn with Metal"
        } catch {
            label.text = "\(error)"
        }
    }
}
