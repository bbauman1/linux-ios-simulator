// Two fingers on SwiftUI views inside UIKit, and SwiftUI's ImageRenderer giving a UIImage. Run with scripts/test.sh.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

@MainActor final class Log { var scale = 0.0, degrees = 0.0, taps = 0, ends = 0; static let shared = Log() }
struct Photo: View {
    var turns = false
    var body: some View {
        if turns { Color.blue.frame(width: 300, height: 300).onTapGesture { Log.shared.taps += 1 }.gesture(RotateGesture().onChanged { Log.shared.degrees = $0.rotation.degrees }) } else { grows }
    }
    var grows: some View {
        Color.red.frame(width: 300, height: 300)
            .onTapGesture { Log.shared.taps += 1 }
            .gesture(MagnifyGesture().onChanged { Log.shared.scale = $0.magnification }.onEnded { _ in Log.shared.ends += 1 })
    }
}
struct Counter: View {
    @MainActor static var log: [String] = []
    @State private var count = 0
    var body: some View { Text("\(count)").onAppear { Self.log.append("appear \(count)"); count += 1 }.onDisappear { Self.log.append("disappear") } }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIHostingController(rootView: Photo())
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name): scale \(Log.shared.scale), turn \(Log.shared.degrees), taps \(Log.shared.taps), ends \(Log.shared.ends)") } }
        advance(0.1)
        let x = window!.bounds.midX, y = window!.bounds.midY, log = Log.shared
        touch(0, 1, x, y); advance(0.05); touch(3, 1, x, y); advance(0.1)
        check("a tap", log.taps == 1)
        touch(0, 1, x - 50, y); touch(0, 2, x + 50, y); advance(0.02)
        for d in stride(from: 55.0, through: 100, by: 5) { touch(1, 1, x - d, y); touch(1, 2, x + d, y); advance(0.02) }
        check("twice as large", abs(log.scale - 2) < 0.01)
        touch(3, 1, x - 100, y); advance(0.02); touch(3, 2, x + 100, y); advance(0.1)
        check("a pinch ends once and doesn't tap", log.ends == 1 && log.taps == 1)
        (window!.rootViewController as! UIHostingController<Photo>).rootView = Photo(turns: true); advance(0.1)
        touch(0, 1, x - 50, y); touch(0, 2, x + 50, y); advance(0.02)
        for a in stride(from: 0.0, through: 90, by: 5) { let r = a * .pi / 180; touch(1, 1, x - 50 * cos(r), y - 50 * sin(r)); touch(1, 2, x + 50 * cos(r), y + 50 * sin(r)); advance(0.02) }
        check("a quarter turn", abs(log.degrees - 90) < 0.5)
        touch(3, 1, x, y - 50); touch(3, 2, x, y + 50); advance(0.1)
        touch(0, 1, x, y); advance(0.05); touch(3, 1, x, y); advance(0.1)
        check("a tap afterwards", log.taps == 2)
        // Leaving the window and coming back
        let page = UIHostingController(rootView: Counter()), other = UIViewController()
        window!.rootViewController = page; advance(0.2)
        check("appears, \(Counter.log)", Counter.log == ["appear 0"])
        window!.rootViewController = other; advance(0.2)
        check("disappears, \(Counter.log)", Counter.log == ["appear 0", "disappear"])
        window!.rootViewController = page; advance(0.2)
        check("appears again with its state, \(Counter.log)", Counter.log == ["appear 0", "disappear", "appear 1"])
        let renderer = ImageRenderer(content: Color.red.frame(width: 20, height: 10)); renderer.scale = 2
        let image = renderer.uiImage
        check("an image of a view, \(image?.size ?? .zero) at \(image?.scale ?? 0)", image?.size == CGSize(width: 20, height: 10) && image?.scale == 2)
        print(failed == 0 ? "fingers: all passed" : "fingers: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
