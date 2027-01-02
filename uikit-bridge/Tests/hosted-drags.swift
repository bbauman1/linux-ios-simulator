// A drag that begins on a UIKit view inside a SwiftUI list scrolls the list, also when that view handles touches itself.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
private let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
private let finger = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

final class Touchy: UIView {
    var began = 0, ended = 0, cancelled = 0
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { began += 1 }
    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { ended += 1 }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { cancelled += 1 }
}
struct Wrapped: UIViewRepresentable {
    let view: UIView
    func makeUIView(context: Context) -> UIView { view }
    func updateUIView(_ view: UIView, context: Context) {}
}
@main final class App: NSObject, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        DispatchQueue.main.async { MainActor.assumeIsolated { self.check() } }
        return true
    }
    @MainActor func check() {
        var failures = 0
        func expect(_ ok: Bool, _ what: String) { if !ok { failures += 1; print("FAILED: \(what)") } }
        func wait(_ n: Int = 10) { for _ in 0..<n { advance(0.02) } }
        func drag(_ v: UIView, x: CGFloat = 0, y: CGFloat = 0) {
            let p = v.convert(CGPoint(x: v.bounds.midX, y: v.bounds.midY), to: nil)
            finger(0, 1, p.x, p.y); wait(1)
            for i in 1...10 { finger(1, 1, p.x + x * CGFloat(i) / 10, p.y + y * CGFloat(i) / 10); wait(1) }
            wait(10)
            finger(3, 1, p.x + x, p.y + y); wait(40)
        }
        func top(_ v: UIView) -> CGFloat { v.convert(CGPoint.zero, to: nil).y }
        let touchy = Touchy(), plain = UIView(), button = UIButton(type: .system)
        button.setTitle("Button", for: .normal)
        let page = UIHostingController(rootView: List {
            ForEach(0..<5) { Text("Row \($0)") }
            Wrapped(view: touchy).frame(height: 60)
            Wrapped(view: plain).frame(height: 60)
            Wrapped(view: button).frame(height: 60)
            ForEach(5..<60) { Text("Row \($0)") }
        })
        window!.rootViewController = page; window!.makeKeyAndVisible(); wait()
        for (name, v) in [("a view with touches of its own", touchy as UIView), ("a plain view", plain), ("a button", button)] {
            let before = top(v)
            drag(v, y: -80)
            let moved = before - top(v)
            expect(moved > 60 && moved < 100, "the list follows a drag on \(name): \(moved)")
            drag(v, y: 80)
            expect(abs(top(v) - before) < 15, "and goes back: \(top(v) - before)")
        }
        expect(touchy.cancelled == 2 && touchy.ended == 0, "the scrolling takes the touch: \(touchy.cancelled) \(touchy.ended)")
        let before = top(touchy)
        drag(touchy, x: 60)
        expect(top(touchy) == before && touchy.ended == 1, "a sideways drag stays with the view: \(top(touchy) - before) \(touchy.ended)")
        print(failures == 0 ? "hosted-drags: all passed" : "hosted-drags: \(failures) failed")
        exit(failures == 0 ? 0 : 1)
    }
}
