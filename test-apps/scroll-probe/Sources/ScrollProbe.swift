// Records how a plain UIScrollView moves: every touch, the values at release, and contentOffset on every display frame.
// Launch arguments: -start <contentOffset.y> (default 0), -fast 1 for decelerationRate .fast, -warm 1 to leave out the
// first touch, which should be a tap. It shows whether the first touch after a launch behaves differently.
// When scrolling has stopped it writes Documents/scroll.json. Times are seconds since the first recorded touch.
import UIKit

struct Log: Encodable {
    /// `time` is the touch's own timestamp; `received` is when the app got it.
    struct Touch: Encodable { var time: Double, received: Double, phase: String, y: Double, coalesced: Bool }
    struct Pan: Encodable { var time: Double, state: String, translation: Double, velocity: Double }
    struct Release: Encodable {
        /// `predictedVelocity` is the delegate's velocity argument, in points per millisecond. The pan's is in points per second.
        var time: Double, offset: Double, panVelocity: Double, predictedVelocity: Double, targetOffset: Double
    }
    struct Frame: Encodable { var time: Double, targetTime: Double, offset: Double }
    struct Event: Encodable { var time: Double, name: String, offset: Double }

    var system = UIDevice.current.systemVersion
    var viewHeight = 0.0, contentHeight = 0.0, startOffset = 0.0, decelerationRate = 0.0
    var touches: [Touch] = [], pan: [Pan] = [], release: Release?, events: [Event] = [], frames: [Frame] = []
}

/// Sees every touch before the scroll view does.
final class ProbeWindow: UIWindow {
    var onTouch: ((UITouch, UIEvent) -> Void)?

    override func sendEvent(_ event: UIEvent) {
        if event.type == .touches { event.allTouches?.forEach { onTouch?($0, event) } }
        super.sendEvent(event)
    }
}

final class ProbeController: UIViewController, UIScrollViewDelegate {
    private let scroll = UIScrollView()
    private var log = Log()
    private var origin: Double?
    private var link: CADisplayLink?
    private var skipsTouch = UserDefaults.standard.bool(forKey: "warm")

    override var prefersStatusBarHidden: Bool { true }
    private var now: Double { CACurrentMediaTime() - (origin ?? 0) }

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .white
        scroll.frame = UIScreen.main.bounds
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.contentSize = CGSize(width: scroll.bounds.width, height: 10_000)
        for y in stride(from: 0, to: 10_000, by: 100) {
            let label = UILabel(frame: CGRect(x: 20, y: y, width: 200, height: 30))
            label.text = "\(y)"
            scroll.addSubview(label)
        }
        if UserDefaults.standard.bool(forKey: "fast") { scroll.decelerationRate = .fast }
        scroll.contentOffset.y = UserDefaults.standard.double(forKey: "start")
        scroll.delegate = self
        scroll.panGestureRecognizer.addTarget(self, action: #selector(panChanged))
        view.addSubview(scroll)
        log.viewHeight = scroll.bounds.height
        log.contentHeight = scroll.contentSize.height
        log.startOffset = scroll.contentOffset.y
        log.decelerationRate = scroll.decelerationRate.rawValue
    }

    func record(_ touch: UITouch, _ event: UIEvent) {
        if skipsTouch {
            if touch.phase == .ended { skipsTouch = false }
            return
        }
        if origin == nil {
            origin = touch.timestamp
            link = CADisplayLink(target: self, selector: #selector(frame))
            link?.add(to: .main, forMode: .common)
        }
        let phases: [UITouch.Phase: String] = [.began: "began", .moved: "moved", .stationary: "stationary", .ended: "ended", .cancelled: "cancelled"]
        let samples = event.coalescedTouches(for: touch) ?? [touch]
        for sample in samples {
            log.touches.append(.init(time: sample.timestamp - origin!, received: now, phase: phases[sample.phase] ?? "other",
                                     y: sample.preciseLocation(in: nil).y, coalesced: samples.count > 1))
        }
    }

    @objc private func frame(_ link: CADisplayLink) {
        log.frames.append(.init(time: link.timestamp - origin!, targetTime: link.targetTimestamp - origin!, offset: scroll.contentOffset.y))
    }

    @objc private func panChanged(_ pan: UIPanGestureRecognizer) {
        let states: [UIGestureRecognizer.State: String] = [.began: "began", .changed: "changed", .ended: "ended", .cancelled: "cancelled"]
        log.pan.append(.init(time: now, state: states[pan.state] ?? "other", translation: pan.translation(in: view).y, velocity: pan.velocity(in: view).y))
    }

    func scrollViewWillBeginDragging(_ scrollView: UIScrollView) { note("willBeginDragging") }
    func scrollViewWillBeginDecelerating(_ scrollView: UIScrollView) { note("willBeginDecelerating") }

    func scrollViewWillEndDragging(_ scrollView: UIScrollView, withVelocity velocity: CGPoint, targetContentOffset: UnsafeMutablePointer<CGPoint>) {
        log.release = .init(time: now, offset: scroll.contentOffset.y, panVelocity: scroll.panGestureRecognizer.velocity(in: view).y,
                            predictedVelocity: velocity.y, targetOffset: targetContentOffset.pointee.y)
    }

    func scrollViewDidEndDragging(_ scrollView: UIScrollView, willDecelerate decelerate: Bool) {
        note(decelerate ? "didEndDragging, will decelerate" : "didEndDragging, will not decelerate")
        if !decelerate { finish() }
    }

    func scrollViewDidEndDecelerating(_ scrollView: UIScrollView) {
        note("didEndDecelerating")
        finish()
    }

    private func note(_ name: String) { log.events.append(.init(time: now, name: name, offset: scroll.contentOffset.y)) }

    /// Keeps recording for a moment, to show that the view has come to rest.
    private func finish() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) { [self] in
            link?.invalidate()
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
            let folder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            try? encoder.encode(log).write(to: folder.appendingPathComponent("scroll.json"), options: .atomic)
        }
    }
}

final class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options: UIScene.ConnectionOptions) {
        let window = ProbeWindow(windowScene: scene as! UIWindowScene), controller = ProbeController()
        window.onTouch = { controller.record($0, $1) }
        window.rootViewController = controller
        window.makeKeyAndVisible()
        self.window = window
    }
}

/// Uses a scene, because iOS 27 doesn't start apps without one.
@main
final class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting session: UISceneSession, options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: session.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}
