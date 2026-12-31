// Methods of a delegate that share their Swift name and differ in the types of their arguments. An app that has one of them
// must be asked only for that one.
import UIKit

class Chooser: NSObject, UIGestureRecognizerDelegate {
    var touches = 0
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { touches += 1; return true }
}
class Child: Chooser {}
class Late: Child { func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive press: UIKit.UIPress) -> Bool { false } }
class Events: NSObject, UIGestureRecognizerDelegate {
    var events = 0
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive event: UIEvent) -> Bool { events += 1; return false }
}
// Apple's scroll view doesn't say that it's a delegate of its gestures, so its subclasses do, without `override`.
class Pages: UIScrollView, UIGestureRecognizerDelegate {
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { false }
}
class Nested: UICollectionView, UIGestureRecognizerDelegate {
    override func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { false }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}
class Links: NSObject, UITextViewDelegate {
    func textView(_ textView: UITextView, shouldInteractWith URL: URL, in characterRange: NSRange, interaction: UITextItemInteraction) -> Bool { false }
}

@main class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.run() }
        return true
    }
    func run() {
        var bad: [String] = []
        func check(_ what: String, _ ok: Bool) { if !ok { bad.append(what) } }
        let touch = NSSelectorFromString("gestureRecognizer:shouldReceiveTouch:"), press = NSSelectorFromString("gestureRecognizer:shouldReceivePress:"), event = NSSelectorFromString("gestureRecognizer:shouldReceiveEvent:")
        func answers(_ o: any UIGestureRecognizerDelegate) -> [Bool] { [touch, press, event].map { o.responds(to: $0) } }
        check("touches only", answers(Chooser()) == [true, false, false])
        check("inherited", answers(Child()) == [true, false, false])
        check("one of its own", answers(Late()) == [true, true, false])
        check("events only", answers(Events()) == [false, false, true])
        let pages = Pages(frame: .zero)
        check("a scroll view's touches", answers(pages) == [true, false, false])
        let nested = Nested(frame: .zero, collectionViewLayout: UICollectionViewFlowLayout()) as any UIGestureRecognizerDelegate
        check("a collection's own delegate", nested.responds(to: NSSelectorFromString("gestureRecognizer:shouldRecognizeSimultaneouslyWithGestureRecognizer:")))
        let links = Links() as any UITextViewDelegate
        check("addresses", links.responds(to: NSSelectorFromString("textView:shouldInteractWithURL:inRange:interaction:")) && !links.responds(to: NSSelectorFromString("textView:shouldInteractWithTextAttachment:inRange:interaction:")))
        print(bad.isEmpty ? "shared-names: all passed" : "FAILED shared names: \(bad)")
        exit(bad.isEmpty ? 0 : 1)
    }
}
