import SwiftUI
import UIKit

// A recognizer that passes its delegate's calls on to other objects, as panels in packages do, and SwiftUI's animations for UIKit's views
class Pan: UIPanGestureRecognizer {
    lazy var router = Router(self)
    let first = First(), second = Second()
    override weak var delegate: UIGestureRecognizerDelegate? {
        get { super.delegate }
        set { guard newValue is Router else { fatalError("only the router") }; super.delegate = newValue }
    }
    final class Router: NSObject, UIGestureRecognizerDelegate {
        fileprivate unowned let pan: Pan
        init(_ pan: Pan) { self.pan = pan; super.init() }
        override func responds(to aSelector: Selector!) -> Bool {
            let one: (any UIGestureRecognizerDelegate)? = pan.first
            return one?.responds(to: aSelector) == true || pan.second.responds(to: aSelector)
        }
        override func forwardingTarget(for aSelector: Selector!) -> Any? {
            pan.first.responds(to: aSelector) ? pan.first : pan.second.responds(to: aSelector) ? pan.second : nil
        }
    }
}
/// The same from an extension: a scroll view that is its own delegate and passes on what it doesn't know.
class Editor: UIScrollView { weak var reader: (any UIScrollViewDelegate)?; var scrolled = 0 }
extension Editor: UIScrollViewDelegate {
    func scrollViewDidScroll(_ scrollView: UIScrollView) { scrolled += 1 }
    override func responds(to selector: Selector) -> Bool { super.responds(to: selector) || MainActor.assumeIsolated { reader?.responds(to: selector) ?? false } }
    override func forwardingTarget(for selector: Selector) -> Any? { MainActor.assumeIsolated { reader } }
}
final class Reader: NSObject, UIScrollViewDelegate { var asked = 0; func scrollViewShouldScrollToTop(_ scrollView: UIScrollView) -> Bool { asked += 1; return false } }
final class First: NSObject, UIGestureRecognizerDelegate {
    var asked = 0
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { asked += 1; return true }
}
final class Second: NSObject, UIGestureRecognizerDelegate {
    var asked = 0
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { asked += 1; return false }
}
/// Hides a method from UIKit. On the main actor, as many delegates are.
@MainActor
final class Shy: NSObject, UIGestureRecognizerDelegate {
    override func responds(to s: Selector!) -> Bool { s == #selector(UIGestureRecognizerDelegate.gestureRecognizerShouldBegin(_:)) ? false : super.responds(to: s) }
    func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { false }
}

@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        let pan = Pan(), shy = Shy()
        pan.delegate = pan.router
        let begin = #selector(UIGestureRecognizerDelegate.gestureRecognizerShouldBegin(_:)), touch = #selector(UIGestureRecognizerDelegate.gestureRecognizer(_:shouldReceive:) as (UIGestureRecognizerDelegate) -> ((UIGestureRecognizer, UITouch) -> Bool)?)
        let known: any UIGestureRecognizerDelegate = pan.router
        var bad: [String] = []
        func check(_ what: String, _ ok: Bool) { if !ok { bad.append(what) } }
        check("router", pan.delegate === pan.router && known.responds(to: begin) && !known.responds(to: touch))
        check("shy", !shy.responds(to: begin) && !(shy as any UIGestureRecognizerDelegate).responds(to: begin) && shy.responds(to: NSSelectorFromString("description")))
        let view = UIView(frame: CGRect(x: 0, y: 0, width: 10, height: 10))
        let page = window!.rootViewController!.view!
        page.addSubview(view)
        // UIKit itself asks the router, which passes the question on to the second object
        page.addGestureRecognizer(pan)
        let finger = unsafeBitCast(dlsym(nil, "SIMHostTouch"), to: (@convention(c) (Int, Int, Double, Double) -> Void).self)
        let advance = unsafeBitCast(dlsym(nil, "SIMHostAdvance"), to: (@convention(c) (Double) -> Void).self)
        advance(0.1)
        finger(0, 1, 50, 200)
        for y in stride(from: 210.0, through: 290, by: 10) { finger(1, 1, 50, y); advance(0.02) }
        finger(3, 1, 50, 290)
        check("passed on: \(pan.second.asked)", pan.second.asked == 1)
        let editor = Editor(frame: page.bounds), reader = Reader(), top = #selector(UIScrollViewDelegate.scrollViewShouldScrollToTop(_:)), zoom = #selector(UIScrollViewDelegate.scrollViewDidZoom(_:))
        editor.delegate = editor; editor.contentOffset.y = 5
        check("not passed on yet", editor.scrolled == 1 && !editor.responds(to: top))
        editor.reader = reader
        check("passed on from an extension", editor.responds(to: top) && !editor.responds(to: zoom) && (editor as any UIScrollViewDelegate).responds(to: top) && editor.forwardingTarget(for: top) as? Reader === reader)
        var done = 0
        UIView.animate(.spring(duration: 0.2)) { view.alpha = 0.5 } completion: { done += 1 }
        UIView.animate(.easeInOut(duration: 0.1).delay(0.05).speed(2)) { view.center.x = 50 } completion: { done += 1 }
        UIView.animate(.linear(duration: 0.05).repeatCount(2, autoreverses: true)) { view.bounds.size.width = 20 } completion: { done += 1 }
        check("changed at once", view.alpha == 0.5 && view.center.x == 50 && view.bounds.width == 20)
        check("animated", view.layer.animationKeys()?.isEmpty == false)
        // Completions wait for frames, and for their turn on the main queue
        for i in 1...12 { DispatchQueue.main.asyncAfter(deadline: .now() + 0.1 * Double(i)) { advance(0.1) } }
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
        check("completions \(done)", done == 3)
        print(bad.isEmpty ? "answers: all passed" : "FAILED answers: \(bad)")
        exit(bad.isEmpty ? 0 : 1)
        }
    }
}
