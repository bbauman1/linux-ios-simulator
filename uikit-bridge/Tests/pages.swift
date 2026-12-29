// Split views, animated images and the system's pages, as far as they can be checked without touches.
import UIKit

final class Chooser: NSObject, UISplitViewControllerDelegate {
    var proposed: UISplitViewController.Column?
    func splitViewController(_ svc: UISplitViewController, topColumnForCollapsingToProposedTopColumn column: UISplitViewController.Column) -> UISplitViewController.Column { proposed = column; return .primary }
}
final class Star: UIActivity {
    override var activityType: UIActivity.ActivityType? { UIActivity.ActivityType("star") }
    override var activityTitle: String? { "Star" }
    override func canPerform(withActivityItems items: [Any]) -> Bool { true }
}
@main struct Test {
    @MainActor static func main() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }

        let list = UIViewController(), detail = UIViewController(), chooser = Chooser()
        let split = UISplitViewController(style: .doubleColumn)
        split.delegate = chooser
        split.setViewController(list, for: .primary)
        split.setViewController(UINavigationController(rootViewController: detail), for: .secondary)
        split.view.layoutIfNeeded()
        check("delegate is asked", chooser.proposed == .secondary)
        check("primary on top", list.navigationController?.topViewController === list && split.isCollapsed)
        split.show(.secondary)
        check("secondary on top", list.navigationController?.topViewController === detail && detail.splitViewController === split)
        split.hide(.secondary)
        check("back to primary", list.navigationController?.topViewController === list)
        let classic = UISplitViewController(), first = UINavigationController(rootViewController: UIViewController())
        classic.viewControllers = [first, detail]
        classic.view.layoutIfNeeded()
        check("classic split view shows the detail", first.topViewController === detail)

        let frame = UIGraphicsImageRenderer(size: CGSize(width: 4, height: 4)).image { $0.fill(CGRect(x: 0, y: 0, width: 4, height: 4)) }
        let moving = UIImage.animatedImage(with: [frame, frame, frame], duration: 0)
        check("animated image", moving?.images?.count == 3 && moving?.duration == 0.1 && frame.images == nil)
        check("animates by itself", UIImageView(image: moving).isAnimating && !UIImageView(image: frame).isAnimating)
        check("instancesRespond", UIImageView.instancesRespond(to: #selector(UIView.layoutSubviews)) && !UIImageView.instancesRespond(to: Selector(("nothingLikeIt"))))
        check("no camera", !UIImagePickerController.isSourceTypeAvailable(.camera) && UIImagePickerController.isSourceTypeAvailable(.photoLibrary))
        let share = UIActivityViewController(activityItems: ["text"], applicationActivities: [Star()])
        share.excludedActivityTypes = [.copyToPasteboard]
        share.view.layoutIfNeeded()
        let table = share.view.subviews.compactMap { $0 as? UITableView }.first
        check("activities", table?.numberOfRows(inSection: 0) == 1 && table?.cellForRow(at: IndexPath(row: 0, section: 0))?.textLabel?.text == "Star")
        let text = UITextView(); let error = NSError()
        check("no paste delegate", text.pasteDelegate == nil && error.code == 0)
        print(failed == 0 ? "pages: all passed" : "\(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
