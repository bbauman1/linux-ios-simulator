import Combine
import SwiftUI
import UIKit

// Key-value observing of views and layers, and small names.
final class Watcher: UIViewController {
    var seen: [CGFloat] = []
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        if keyPath == "contentSize", let size = change?[.newKey] as? CGSize { seen.append(size.height) }
    }
}
// Derives from NSObject itself, and knows only that it watches one.
private class Plain: NSObject {
    let object: NSObject; var seen: [CGFloat] = []
    init(_ o: NSObject) { object = o; super.init(); object.addObserver(self, forKeyPath: "contentSize", options: [.new], context: nil) }
    deinit { object.removeObserver(self, forKeyPath: "contentSize") }
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        guard object as? NSObject == self.object else { return super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context) }
        seen.append((change![.newKey] as! CGSize).height)
    }
}
private final class Below: Plain {
    var calls = 0
    override func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {
        calls += 1; super.observeValue(forKeyPath: keyPath, of: object, change: change, context: context)
    }
}
final class Shy: UIWindow { override var canBecomeKey: Bool { false } }

@main struct Test {
    @MainActor static func main() {
        let scroll = UIScrollView(frame: CGRect(x: 0, y: 0, width: 100, height: 100))
        scroll.contentSize = CGSize(width: 100, height: 1000)
        var offsets: [CGFloat] = [], old: [CGFloat] = []
        let token = scroll.observe(\.contentOffset, options: [.new, .old]) { _, c in offsets.append(c.newValue!.y); old.append(c.oldValue!.y) }
        scroll.contentOffset = CGPoint(x: 0, y: 40); scroll.contentOffset = CGPoint(x: 0, y: 40); scroll.contentOffset.y = 60
        precondition(offsets == [40, 60] && old == [0, 40], "\(offsets) \(old)")
        token.invalidate(); scroll.contentOffset.y = 80; precondition(offsets.count == 2)

        let w = Watcher()
        scroll.addObserver(w, forKeyPath: "contentSize", options: [.new, .initial], context: nil)
        scroll.contentSize.height = 500; scroll.removeObserver(w, forKeyPath: "contentSize"); scroll.contentSize.height = 700
        precondition(w.seen == [1000, 500], "\(w.seen)")

        let plain = Plain(scroll), below = Below(scroll); scroll.contentSize.height = 800
        precondition(plain.seen == [800] && below.seen == [800] && below.calls == 1, "\(plain.seen) \(below.seen)")
        NSObject().addObserver(plain, forKeyPath: "nothing", options: [], context: nil)

        let button = UIButton(type: .system); var states: [Bool] = []
        let kept = button.publisher(for: \.isHighlighted).sink { states.append($0) }
        button.isHighlighted = true; button.isHighlighted = false
        precondition(states == [false, true, false], "\(states)"); kept.cancel()

        // The view behind the layer can be let go of and found again.
        var places: [CGPoint] = []
        let parent = UIView(); autoreleasepool { parent.addSubview(UIView()) }
        let moved = parent.subviews[0].layer.observe(\.position) { l, _ in places.append(l.position) }
        parent.subviews[0].center = CGPoint(x: 5, y: 6)
        precondition(places == [CGPoint(x: 5, y: 6)], "\(places)"); moved.invalidate()

        let back = CALayer(), front = CALayer(), top = CALayer(); back.frame = CGRect(x: 10, y: 10, width: 100, height: 100)
        front.frame = CGRect(x: 50, y: 50, width: 100, height: 100); top.frame = CGRect(x: 40, y: 40, width: 30, height: 30); top.isHidden = true
        back.addSublayer(front); back.addSublayer(top)
        precondition(back.hitTest(CGPoint(x: 65, y: 65)) == front && back.hitTest(CGPoint(x: 20, y: 20)) == back && back.hitTest(CGPoint(x: 5, y: 5)) == nil)
        precondition(back.hitTest(CGPoint(x: 150, y: 150)) == front); back.masksToBounds = true; precondition(back.hitTest(CGPoint(x: 150, y: 150)) == nil)

        precondition((UIWindow.Level.alert + 1).rawValue == UIWindow.Level.alert.rawValue + 1 && NSTextAttachment.character == 0xFFFC)
        let shy = Shy(frame: CGRect(x: 0, y: 0, width: 10, height: 10)); shy.makeKeyAndVisible(); precondition(!shy.isKeyWindow && !shy.isHidden)
        let hosting = _UIHostingView(rootView: Color.red.frame(width: 30, height: 20))
        precondition(hosting.sizeThatFits(CGSize(width: 100, height: 100)) == CGSize(width: 30, height: 20))
        print("watching: all passed")
    }
}
