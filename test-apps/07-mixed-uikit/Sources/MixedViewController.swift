import SwiftUI
import UIKit

@MainActor
@Observable
final class SharedCounter {
    var value = 0
}

struct CounterCard: View {
    let counter: SharedCounter

    var body: some View {
        VStack(spacing: 12) {
            Text("SwiftUI count: \(counter.value)").font(.headline).accessibilityIdentifier("swiftuiCount")
            Button("Add from SwiftUI") { counter.value += 1 }.buttonStyle(.borderedProminent).accessibilityIdentifier("swiftuiAdd")
        }
        .frame(maxWidth: .infinity)
        .padding(20)
        .background(.blue.opacity(0.12), in: RoundedRectangle(cornerRadius: 16))
    }
}

/// UIKit screen with a SwiftUI card in a child UIHostingController. Both sides change the same model.
final class MixedViewController: UIViewController {
    private let counter = SharedCounter()
    private let label = UILabel()

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground
        label.font = .preferredFont(forTextStyle: .headline)
        label.textAlignment = .center
        label.accessibilityIdentifier = "uikitCount"
        let button = UIButton(configuration: .bordered())
        button.setTitle("Add from UIKit", for: .normal)
        button.accessibilityIdentifier = "uikitAdd"
        button.addTarget(self, action: #selector(add), for: .touchUpInside)

        let host = UIHostingController(rootView: CounterCard(counter: counter))
        host.sizingOptions = .intrinsicContentSize
        addChild(host)
        let stack = UIStackView(arrangedSubviews: [label, button, host.view])
        stack.axis = .vertical
        stack.spacing = 20
        stack.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(stack)
        host.didMove(toParent: self)
        NSLayoutConstraint.activate([
            stack.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 80),
        ])
        observe()
    }

    /// Updates the label now and again after each change to the model.
    private func observe() {
        withObservationTracking {
            label.text = "UIKit count: \(counter.value)"
        } onChange: { [weak self] in
            Task { @MainActor in self?.observe() }
        }
    }

    @objc private func add() { counter.value += 1 }
}
