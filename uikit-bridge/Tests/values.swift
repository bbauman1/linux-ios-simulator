import UIKit

// Transforms in NSValue, animations that take them, a bar that follows a Progress, and arithmetic with levels and priorities
@main struct Test {
    @MainActor static func main() { UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self)) }
}
class App: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
        Task { await run() }
        return true
    }
    var failures = 0
    func check(_ name: String, _ ok: Bool, _ more: Any = "") { if !ok { failures += 1; print("FAILED", name, more) } }
    func run() async {
        let turn = CATransform3DMakeRotation(1, 0, 0, 1), value = NSValue(caTransform3D: turn)
        check("transform", CATransform3DEqualToTransform(value.caTransform3DValue, turn), value.caTransform3DValue)
        check("affine", NSValue(cgAffineTransform: .init(scaleX: 2, y: 3)).cgAffineTransformValue == .init(scaleX: 2, y: 3))
        check("insets", NSValue(uiEdgeInsets: .init(top: 1, left: 2, bottom: 3, right: 4)).uiEdgeInsetsValue == .init(top: 1, left: 2, bottom: 3, right: 4))
        let spin = CABasicAnimation(keyPath: "transform")
        spin.fromValue = NSValue(caTransform3D: CATransform3DIdentity); spin.toValue = value
        spin.isCumulative = true; spin.repeatCount = .greatestFiniteMagnitude; spin.duration = 0.5
        check("animation keeps it", (spin.toValue as? NSValue).map { CATransform3DEqualToTransform($0.caTransform3DValue, turn) } == true, spin.toValue as Any)
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)); window!.addSubview(view); view.layer.add(spin, forKey: "spin")
        let move = CABasicAnimation(keyPath: "position"); move.fromValue = NSValue(cgPoint: .zero); move.toValue = NSValue(cgPoint: CGPoint(x: 100, y: 100)); move.duration = 2
        let other = UIView(frame: CGRect(x: 0, y: 0, width: 50, height: 50)); window!.addSubview(other); other.layer.add(move, forKey: "move")
        let progress = Progress(totalUnitCount: 4), bar = UIProgressView(progressViewStyle: .default)
        window!.addSubview(bar); bar.observedProgress = progress; progress.completedUnitCount = 1
        try? await Task.sleep(nanoseconds: 300_000_000)
        check("turning", (view.layer.presentation()?.transform.m12).map { abs($0) > 0.01 } == true, view.layer.presentation()?.transform as Any)
        check("moving", (other.layer.presentation()?.position.x).map { $0 > 1 && $0 < 99 } == true, other.layer.presentation()?.position as Any)
        check("followed", bar.progress == 0.25 && bar.observedProgress === progress, bar.progress)
        bar.observedProgress = nil; progress.completedUnitCount = 4
        try? await Task.sleep(nanoseconds: 100_000_000)
        check("no longer followed", bar.progress == 0.25 && bar.observedProgress == nil, bar.progress)
        check("levels", (UIWindow.Level.alert + 1).rawValue == 2001 && (UILayoutPriority.required - 1).rawValue == 999)
        check("size category", !UIContentSizeCategory.newValueUserInfoKey.isEmpty)
        func change<T>(_ value: Int, _ block: (inout Int) -> T) -> (T, Int) { var value = value; return (block(&value), value) }
        let before = change(1) { defer { $0 = 5 }; return $0 }, nested = change(2) { defer { $0 += [1, 2].map { $0 * 2 }.reduce(0, +) }; return $0 * 10 }
        check("defer in a block", before == (1, 5) && nested == (20, 8))
        func place(_ x: CGFloat) -> (page: Int, part: Double)? { guard x > 0 else { return nil }; let part = min(x / 2, 1); return (1, part) }
        check("a pair of numbers that may be missing", place(1)?.part == 0.5 && place(0) == nil)
        var latest: (page: Int, part: Double, whole: CGFloat)?; let wide: CGFloat = 0.25
        latest = (1, wide, wide * 2)
        check("numbers kept in a pair that may be missing", latest?.part == 0.25 && latest?.whole == 0.5)
        print(failures == 0 ? "passed" : "\(failures) failed"); exit(failures == 0 ? 0 : 1)
    }
}
