// Text, scroll and tiled layers, text lists, focus and saved state from Swift.
import CoreText
import UIKit

final class Tiles: UIView {
    var rects: [CGRect] = []
    override class var layerClass: AnyClass { CATiledLayer.self }
    override func draw(_ rect: CGRect) { rects.append(rect); UIColor.orange.setFill(); UIRectFill(rect) }
}
final class Page: UIViewController, UIInputViewAudioFeedback {
    let guide = UIFocusGuide()
    override var preferredFocusEnvironments: [any UIFocusEnvironment] { [view!] }
    override func shouldUpdateFocus(in context: UIFocusUpdateContext) -> Bool { super.shouldUpdateFocus(in: context) }
    override func didUpdateFocus(in context: UIFocusUpdateContext, with coordinator: UIFocusAnimationCoordinator) { coordinator.addCoordinatedAnimations({}, completion: nil) }
    override func encodeRestorableState(with coder: NSCoder) { super.encodeRestorableState(with: coder) }
    override func decodeRestorableState(with coder: NSCoder) { super.decodeRestorableState(with: coder) }
    override func applicationFinishedRestoringState() {}
    var enableInputClicksWhenVisible: Bool { true }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let page = Page(), text = CATextLayer(), tiles = Tiles(frame: CGRect(x: 0, y: 200, width: 2000, height: 300))
        text.string = "Hello"; text.font = UIFont.boldSystemFont(ofSize: 1); text.fontSize = 20; text.foregroundColor = UIColor.red.cgColor
        text.alignmentMode = .center; text.truncationMode = .end; text.isWrapped = true; text.contentsScale = UIScreen.main.scale
        text.frame = CGRect(x: 20, y: 100, width: 200, height: 30)
        page.view.layer.addSublayer(text)
        (tiles.layer as! CATiledLayer).tileSize = CGSize(width: 300, height: 300)
        page.view.addSubview(tiles)
        let byName = CATextLayer()
        byName.font = CTFontCreateUIFontForLanguage(.emphasizedSystem, 12, nil)!
        let scroll = CAScrollLayer()
        scroll.scrollMode = .vertically; scroll.frame = CGRect(x: 0, y: 0, width: 10, height: 10); scroll.scroll(to: CGPoint(x: 5, y: 7))
        let field = UITextField()
        field.passwordRules = UITextInputPasswordRules(descriptor: "minlength: 8;")
        field.focusEffect = UIFocusHaloEffect()
        UIDevice.current.playInputClick()
        let list = NSTextList(markerFormat: .decimal, options: 0), style = NSMutableParagraphStyle()
        style.textLists = [list]
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            let drawn = tiles.rects.count >= 12 && tiles.rects.count < 20 && tiles.rects.allSatisfy { abs($0.width - 100) < 0.01 }
            let rest = scroll.bounds.origin == CGPoint(x: 0, y: 7) && text.preferredFrameSize().width > 40 && list.marker(forItemNumber: 4) == "4" && style.textLists.count == 1
                && field.passwordRules?.passwordRulesDescriptor == "minlength: 8;" && page.preferredFocusEnvironments.count == 1 && UIFocusSystem(for: page) == nil && (byName.font as? UIFont)?.fontName.contains("Bold") == true
            print(drawn && rest ? "layers: all passed" : "layers: FAILED \(tiles.rects) \(rest)")
            exit(drawn && rest ? 0 : 1)
        }
        return true
    }
}
