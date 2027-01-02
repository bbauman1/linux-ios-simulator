// Checks dragging text between UITextView and Swift's item providers. Run with scripts/test.sh.
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

final class Well: UIView, UIDropInteractionDelegate, UIDragInteractionDelegate {
    var texts: [String] = []
    func dropInteraction(_ interaction: UIDropInteraction, canHandle session: any UIDropSession) -> Bool { session.canLoadObjects(ofClass: String.self) }
    func dropInteraction(_ interaction: UIDropInteraction, sessionDidUpdate session: any UIDropSession) -> UIDropProposal { UIDropProposal(operation: .copy) }
    func dropInteraction(_ interaction: UIDropInteraction, performDrop session: any UIDropSession) { session.loadObjects(ofClass: String.self) { self.texts = $0 } }
    func dragInteraction(_ interaction: UIDragInteraction, itemsForBeginning session: any UIDragSession) -> [UIDragItem] { [UIDragItem(itemProvider: NSItemProvider(object: "Swift"))] }
}
final class Watcher: NSObject, UITextDropDelegate, UITextDragDelegate {
    var log: [String] = []
    func textDroppableView(_ textDroppableView: UIView & UITextDroppable, proposalForDrop drop: any UITextDropRequest) -> UITextDropProposal {
        let proposal = UITextDropProposal(operation: .copy)
        proposal.dropAction = .replaceAll
        return proposal
    }
    func textDroppableView(_ textDroppableView: UIView & UITextDroppable, willPerformDrop drop: any UITextDropRequest) { log.append("drop \(drop.isSameView)") }
    func textDraggableView(_ textDraggableView: UIView & UITextDraggable, itemsForDrag dragRequest: any UITextDragRequest) -> [UIDragItem] { log.append("drag"); return dragRequest.suggestedItems }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let text = UITextView(frame: CGRect(x: 20, y: 120, width: 340, height: 100)), well = Well(frame: CGRect(x: 100, y: 300, width: 200, height: 80)), watcher = Watcher()
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIViewController()
        window!.makeKeyAndVisible()
        well.addInteraction(UIDropInteraction(delegate: well)); well.addInteraction(UIDragInteraction(delegate: well))
        text.font = .systemFont(ofSize: 20); text.text = "wonderful days and nights"
        text.textDropDelegate = watcher; text.textDragDelegate = watcher
        window!.addSubview(text); window!.addSubview(well)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.first() }
        return true
    }
    func carry(from a: CGPoint, to b: CGPoint) {
        touch(0, 1, a.x, a.y); advance(0.8)
        for i in 1...10 { let k = Double(i) / 10; touch(1, 1, a.x + (b.x - a.x) * k, a.y + (b.y - a.y) * k); advance(0.05) }
        touch(3, 1, b.x, b.y); advance(1)
    }
    func first() {
        advance(0.1)
        text.becomeFirstResponder(); text.selectedRange = NSRange(location: 0, length: 14); advance(0.6)
        let caret = text.convert(text.caretRect(for: text.position(from: text.beginningOfDocument, offset: 7)!), to: nil)
        carry(from: CGPoint(x: caret.midX, y: caret.midY), to: CGPoint(x: 200, y: 340))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) { self.second() }
    }
    func second() {
        precondition(well.texts == ["wonderful days"], "\(well.texts)")
        carry(from: CGPoint(x: 200, y: 340), to: CGPoint(x: 100, y: 150))
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
            precondition(self.text.text == "Swift", self.text.text)
            precondition(self.watcher.log == ["drag", "drop false"], "\(self.watcher.log)")
            let shared = UIActivityItemsConfiguration(objects: ["Text"])
            shared.metadataProvider = { $0 == .title ? "Mine" : nil }
            precondition(UIActivityViewController(activityItemsConfiguration: shared).title == "Mine")
            let pictured = NSItemProvider(); shared.previewProvider = { index, intent, _ in index == 0 && intent == .thumbnail ? pictured : nil }
            precondition(shared.previewProvider?(0, .thumbnail, .zero) === pictured && shared.previewProvider?(1, .thumbnail, .zero) == nil)
            shared.metadataProvider = { $0 == .linkPresentationMetadata ? UIViewController(nibName: nil, bundle: nil).named("Linked") : nil }
            precondition(UIActivityViewController(activityItemsConfiguration: shared).title == "Linked")
            let button = UIButton(type: .system); button.isSpringLoaded = true
            precondition(button.isSpringLoaded && button.interactions.count == 1)
            precondition(UIEventAttribution(sourceIdentifier: 7, destinationURL: URL(string: "https://example.com")!, sourceDescription: "Ad", purchaser: "Shop").sourceIdentifier == 7)
            let big = NSItemProvider(object: NSAttributedString(string: "Big", attributes: [.font: UIFont.systemFont(ofSize: 31)]))
            precondition(big.canLoadObject(ofClass: NSAttributedString.self) && big.canLoadObject(ofClass: NSString.self) && !big.canLoadObject(ofClass: UIImage.self))
            nonisolated(unsafe) var size: CGFloat = 0, plain = ""
            _ = big.loadObject(ofClass: NSAttributedString.self) { text, _ in size = ((text as? NSAttributedString)?.attribute(.font, at: 0, effectiveRange: nil) as? UIFont)?.pointSize ?? 0 }
            _ = big.loadObject(ofClass: NSString.self) { text, _ in plain = (text as? NSString).map { String(describing: $0) } ?? "" }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                precondition(size == 31 && plain == "Big", "\(size) \(plain)")
                print("textdrag: all passed"); exit(0)
            }
        }
    }
}

extension UIViewController { func named(_ title: String) -> UIViewController { self.title = title; return self } }
