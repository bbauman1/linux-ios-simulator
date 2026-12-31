import SwiftUI
import UIKit
// What needs a running app. A hosting controller inside a representable takes over the environment around it, whenever it was made.
final class Count: ObservableObject { @Published var n = 1 }
@MainActor var seen: [String: Int] = [:]
struct Page: View {
    @EnvironmentObject var count: Count
    let name: String
    var body: some View { seen[name] = count.n; return Text("\(count.n)") }
}
/// Follows a trait, and a view can still set it.
struct IsPhoneKey: EnvironmentKey { static var defaultValue: Bool { false } }
extension IsPhoneKey: UITraitBridgedEnvironmentKey {
    static func read(from traits: UITraitCollection) -> Bool { traits.userInterfaceIdiom == .phone }
    static func write(to traits: inout UIMutableTraits, value: Bool) {}
}
extension EnvironmentValues { var isPhone: Bool { get { self[IsPhoneKey.self] } set { self[IsPhoneKey.self] = newValue } } }
@MainActor var phones: [String: Bool] = [:]
struct Phone: View {
    @Environment(\.isPhone) var isPhone
    let name: String
    var body: some View { phones[name] = isPhone; return Text("phone") }
}
struct Early: UIViewControllerRepresentable {
    let controller: UIHostingController<Page>
    func makeUIViewController(context: Context) -> UINavigationController { UINavigationController(rootViewController: controller) }
    func updateUIViewController(_ c: UINavigationController, context: Context) {}
}
struct Coordinated: UIViewRepresentable {
    final class Coordinator { let host = UIHostingController(rootView: Page(name: "coordinator")) }
    func makeCoordinator() -> Coordinator { Coordinator() }
    func makeUIView(context: Context) -> UIView { context.coordinator.host.view }
    func updateUIView(_ v: UIView, context: Context) {}
}
/// `self` here is a function, not the view. iOS sends such actions up the responder chain.
final class Bar: UIView {
    let button: UIButton = { let b = UIButton(); b.addTarget(self, action: #selector(Presser.pressed), for: .touchUpInside); return b }()
    override init(frame: CGRect) { super.init(frame: frame); addSubview(button) }
    required init?(coder: NSCoder) { fatalError() }
}
final class Presser: UIView { var count = 0; @objc func pressed() { count += 1 } }
/// SwiftUI reads this key from UIKit's traits, and again when they change.
struct DarkKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = "none"
    static func read(from traits: UITraitCollection) -> String { traits.userInterfaceStyle == .dark ? "dark" : "light" }
    static func write(to traits: inout any UIMutableTraits, value: String) {}
}
extension EnvironmentValues { var look: String { get { self[DarkKey.self] } set { self[DarkKey.self] = newValue } } }
@MainActor var looks: [String] = []
struct Look: View { @Environment(\.look) var look; var body: some View { looks.append(look); return Text(look) } }
/// The scheme around it goes for a UIKit view too.
final class Plain: UIView {}
struct Shade: UIViewRepresentable {
    @MainActor static var views: [UIView] = []
    func makeUIView(context: Context) -> Plain { let v = Plain(); Self.views.append(v); return v }
    func updateUIView(_ v: Plain, context: Context) {}
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let count = Count(), early = UIHostingController(rootView: Page(name: "early"))
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIHostingController(rootView: VStack { Early(controller: early); Coordinated(); Look(); Look().environment(\.look, "own"); Shade(); Shade().environment(\.colorScheme, .dark); Phone(name: "trait"); Phone(name: "set").environment(\.isPhone, false) }.environmentObject(count))
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [self] in
            let first = seen, shades = Shade.views.map { $0.traitCollection.userInterfaceStyle }
            count.n = 2
            let layer = CALayer(), names = ["b10", "a", "b9"].sorted(using: SortDescriptor(\String.self, comparator: .localizedStandard))
            layer.setValue(3.5, forKey: "mine"); layer.setValue(0.25, forKey: "opacity")
            let named = layer.value(forKey: "mine") as? Double == 3.5 && layer.opacity == 0.25 && names == ["a", "b9", "b10"]
            window!.overrideUserInterfaceStyle = .dark
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                let bar = Bar(), taps = Presser()
                taps.addSubview(bar)
                bar.button.sendActions(for: .touchUpInside)
                let read = Set(looks) == ["light", "dark", "own"] && looks.last != "light"
                let ok = named && read && shades == [.light, .dark] && taps.count == 1 && first == ["early": 1, "coordinator": 1] && seen == ["early": 2, "coordinator": 2] && phones == ["trait": true, "set": false]
                print(ok ? "environment: all passed" : "environment: FAILED \(first) \(seen) \(taps.count) \(named) \(looks) \(phones)")
                exit(ok ? 0 : 1)
            }
        }
        return true
    }
}
