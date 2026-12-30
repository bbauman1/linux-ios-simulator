// Swift 5: classes that aren't bound to the main actor may read what a representable's context has, as with Apple's.
import SwiftUI
import UIKit

struct Badge: UIViewRepresentable {
    final class Coordinator {
        let label = UILabel()
        func update(from context: Context) { label.isEnabled = context.environment.isEnabled; _ = context.transaction }
    }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UILabel { context.coordinator.label }
    func updateUIView(_ view: UILabel, context: Context) { context.coordinator.update(from: context) }
}
struct Page: UIViewControllerRepresentable {
    final class Coordinator { func update(from context: Context) -> ColorScheme { context.environment.colorScheme } }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIViewController(context: Context) -> UIViewController { UIViewController() }
    func updateUIViewController(_ c: UIViewController, context: Context) { _ = context.coordinator.update(from: context) }
}
@main enum Test {
    static func main() {
        let host = UIHostingController(rootView: VStack { Badge().disabled(true); Page() })
        guard host.view != nil else { print("FAILED host"); return }
        print("coordinators: all passed")
    }
}
