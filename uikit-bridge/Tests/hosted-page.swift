// A page that lists several views without a stack shows them below each other, also when UIKit hosts it.
import SwiftUI
import UIKit

struct Page: View {
    @State private var isOn = false
    var body: some View {
        Color.red.frame(width: 50, height: 40).background(Place(id: 0))
        if isOn { Text("Hidden") }
        Color.blue.frame(width: 50, height: 60).background(Place(id: 1))
    }
}
@MainActor var places: [Int: UIView] = [:]
struct Place: UIViewRepresentable {
    let id: Int
    func makeUIView(context: Context) -> UIView { let view = UIView(); places[id] = view; return view }
    func updateUIView(_ view: UIView, context: Context) {}
}
@main final class Delegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIHostingController(rootView: Page())
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) {
            guard let first = places[0], let second = places[1] else { print("FAILED views"); exit(1) }
            let top = first.convert(first.bounds, to: nil), bottom = second.convert(second.bounds, to: nil)
            guard bottom.minY >= top.maxY else { print("FAILED \(top) \(bottom)"); exit(1) }
            exit(0)
        }
        return true
    }
}
