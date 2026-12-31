import SwiftUI
import UIKit
// Keys that bring UIKit's traits into SwiftUI's environment, and take what SwiftUI sets there to the UIKit views inside.
struct Theme: UITraitDefinition { static let defaultValue = 0 }
struct ThemeKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = -1
    static func read(from traitCollection: UITraitCollection) -> Int { traitCollection[Theme.self] }
    static func write(to mutableTraits: inout any UIMutableTraits, value: Int) { mutableTraits[Theme.self] = value }
}
extension EnvironmentValues { var theme: Int { get { self[ThemeKey.self] } set { self[ThemeKey.self] = newValue } } }
struct IdiomKey: UITraitBridgedEnvironmentKey {
    static let defaultValue = UIUserInterfaceIdiom.tv
    static func read(from traitCollection: UITraitCollection) -> UIUserInterfaceIdiom { traitCollection.userInterfaceIdiom }
    static func write(to mutableTraits: inout any UIMutableTraits, value: UIUserInterfaceIdiom) {}
}
@MainActor var outer = 0, idiom = UIUserInterfaceIdiom.unspecified, bodies = 0
@MainActor let inside = UIView()
struct Inside: UIViewRepresentable { func makeUIView(context: Context) -> UIView { inside }; func updateUIView(_ v: UIView, context: Context) {} }
@Observable @MainActor final class Settings { static let shared = Settings(); var sets = true }
struct Page: View {
    @Environment(\.theme) private var theme
    @Environment(\.self) private var all
    private var settings = Settings.shared
    var body: some View {
        let _ = (outer, idiom, bodies) = (theme, all[IdiomKey.self], bodies + 1), sets = settings.sets, inner = theme + 10
        Inside().transformEnvironment(\.self) { if sets { $0.theme = inner } }
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        let host = UIHostingController(rootView: Page())
        host.traitOverrides[Theme.self] = 1
        window!.rootViewController = host
        window!.makeKeyAndVisible()
        Task { @MainActor in
            var failures = 0
            @MainActor func check(_ name: String, _ ok: Bool) { if !ok { failures += 1; print("FAILED \(name): \(outer) \(idiom.rawValue) \(inside.traitCollection[Theme.self]) \(bodies)") } }
            func turn() async { try? await Task.sleep(nanoseconds: 300_000_000) }
            await turn(); check("reads the traits", outer == 1 && idiom == .phone); check("writes them inside", inside.traitCollection[Theme.self] == 11)
            host.traitOverrides[Theme.self] = 2
            await turn(); check("follows them", outer == 2 && inside.traitCollection[Theme.self] == 12)
            let before = bodies
            await turn(); check("and settles", bodies == before && bodies < 12)
            Settings.shared.sets = false
            await turn(); check("takes them back", inside.traitCollection[Theme.self] == 2)
            print(failures == 0 ? "bridgedtraits: all passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
        }
        return true
    }
}
