// TextKit 2 from stock Swift, with Apple's names.
import UIKit

final class Fragment: NSTextLayoutFragment {
    static var drawn = 0
    override func draw(at point: CGPoint, in context: CGContext) { Fragment.drawn += 1; super.draw(at: point, in: context) }
}
final class Layout: NSObject, NSTextLayoutManagerDelegate, NSTextContentStorageDelegate, NSTextViewportLayoutControllerDelegate {
    var shown = 0
    func textLayoutManager(_ manager: NSTextLayoutManager, textLayoutFragmentFor location: NSTextLocation, in textElement: NSTextElement) -> NSTextLayoutFragment {
        Fragment(textElement: textElement, range: textElement.elementRange)
    }
    func textContentStorage(_ storage: NSTextContentStorage, textParagraphWith range: NSRange) -> NSTextParagraph? { nil }
    func viewportBounds(for controller: NSTextViewportLayoutController) -> CGRect { CGRect(x: 0, y: 0, width: 200, height: 400) }
    func textViewportLayoutController(_ controller: NSTextViewportLayoutController, configureRenderingSurfaceFor fragment: NSTextLayoutFragment) { shown += 1 }
}
final class Provider: NSTextAttachmentViewProvider {
    override func loadView() { view = UIView(frame: CGRect(x: 0, y: 0, width: 30, height: 20)) }
}

@main struct Main {
    @MainActor static func main() {
        let content = NSTextContentStorage(), layout = NSTextLayoutManager(), delegate = Layout()
        layout.textContainer = NSTextContainer(size: CGSize(width: 200, height: 0))
        content.addTextLayoutManager(layout)
        layout.delegate = delegate
        content.delegate = delegate
        layout.textViewportLayoutController.delegate = delegate
        content.performEditingTransaction {
            content.textStorage?.setAttributedString(NSAttributedString(string: "One two\nThree", attributes: [.font: UIFont.systemFont(ofSize: 17)]))
        }
        var frames: [CGRect] = []
        layout.enumerateTextLayoutFragments(from: layout.documentRange.location, options: [.ensuresLayout]) { fragment in
            frames.append(fragment.layoutFragmentFrame)
            precondition(fragment is Fragment && fragment.textLineFragments.count == 1)
            return true
        }
        precondition(frames.count == 2 && frames[1].minY >= frames[0].maxY - 0.01)

        let start = content.documentRange.location
        let end = content.location(start, offsetBy: 3)!
        precondition(content.offset(from: start, to: end) == 3 && start.compare(end) == .orderedAscending)
        let range = NSTextRange(location: start, end: end)!
        var segments = 0
        layout.enumerateTextSegments(in: range, type: .standard, options: []) { _, frame, _, _ in segments += 1; return frame.width > 5 }
        precondition(segments == 1)
        layout.addRenderingAttribute(.foregroundColor, value: UIColor.red, for: range)
        layout.textSelections = [NSTextSelection(range: range, affinity: .downstream, granularity: .word)]
        let next = layout.textSelectionNavigation.destinationSelection(for: layout.textSelections[0], direction: .forward, destination: .word, extending: false, confined: false)
        precondition(content.offset(from: start, to: next!.textRanges[0].location) == 7)

        layout.textViewportLayoutController.layoutViewport()
        precondition(delegate.shown == 2)
        _ = UIGraphicsImageRenderer(size: CGSize(width: 200, height: 60)).image { context in
            layout.enumerateTextLayoutFragments(from: nil) { $0.draw(at: $0.layoutFragmentFrame.origin, in: context.cgContext); return true }
        }
        precondition(Fragment.drawn == 2)

        NSTextAttachment.registerViewProviderClass(Provider.self, forFileType: "test.view")
        let attachment = NSTextAttachment(data: nil, ofType: "test.view")
        content.textStorage?.append(NSAttributedString(attachment: attachment))
        let provider = layout.textLayoutFragment(for: content.documentRange.location)
        precondition(provider != nil && attachment.usesTextAttachmentView)
        precondition(UITextView(usingTextLayoutManager: true).textLayoutManager == nil)
        print("textkit2: all passed")
    }
}
