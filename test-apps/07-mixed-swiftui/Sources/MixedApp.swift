import SwiftUI
import UIKit

@main
struct MixedApp: App {
    var body: some Scene {
        WindowGroup { MixedView() }
    }
}

/// SwiftUI screen with a UIKit view, using a coordinator to send changes back.
struct MixedView: View {
    @State private var value = 0

    var body: some View {
        VStack(spacing: 20) {
            Text("SwiftUI count: \(value)").font(.headline).accessibilityIdentifier("swiftuiCount")
            Button("Add from SwiftUI") { value += 1 }.buttonStyle(.bordered).accessibilityIdentifier("swiftuiAdd")
            CounterCard(value: $value)
            Spacer()
        }
        .padding(.horizontal, 24)
        .padding(.top, 80)
    }
}

struct CounterCard: UIViewRepresentable {
    @Binding var value: Int

    func makeCoordinator() -> Coordinator { Coordinator(value: $value) }

    func makeUIView(context: Context) -> CounterCardView {
        let view = CounterCardView()
        view.button.addTarget(context.coordinator, action: #selector(Coordinator.add), for: .touchUpInside)
        return view
    }

    func updateUIView(_ view: CounterCardView, context: Context) {
        context.coordinator.value = $value
        view.label.text = "UIKit count: \(value)"
    }

    /// Fills the offered width and takes the height that its Auto Layout constraints need.
    func sizeThatFits(_ proposal: ProposedViewSize, uiView: CounterCardView, context: Context) -> CGSize? {
        guard let width = proposal.width, width.isFinite else { return nil }
        let target = CGSize(width: width, height: UIView.layoutFittingCompressedSize.height)
        let height = uiView.systemLayoutSizeFitting(target, withHorizontalFittingPriority: .required, verticalFittingPriority: .fittingSizeLevel).height
        return CGSize(width: width, height: height)
    }

    @MainActor
    final class Coordinator: NSObject {
        var value: Binding<Int>
        init(value: Binding<Int>) { self.value = value }
        @objc func add() { value.wrappedValue += 1 }
    }
}

final class CounterCardView: UIView {
    let label = UILabel()
    let button = UIButton(configuration: .borderedProminent())

    init() {
        super.init(frame: .zero)
        backgroundColor = .systemBlue.withAlphaComponent(0.12)
        layer.cornerRadius = 16
        label.font = .preferredFont(forTextStyle: .headline)
        label.accessibilityIdentifier = "uikitCount"
        button.setTitle("Add from UIKit", for: .normal)
        button.accessibilityIdentifier = "uikitAdd"
        let stack = UIStackView(arrangedSubviews: [label, button])
        stack.axis = .vertical
        stack.alignment = .center
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        addSubview(stack)
        NSLayoutConstraint.activate([
            stack.topAnchor.constraint(equalTo: topAnchor, constant: 20),
            stack.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -20),
            stack.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 20),
            stack.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -20),
        ])
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) is not used") }
}
