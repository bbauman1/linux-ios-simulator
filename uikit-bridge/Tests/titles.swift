import Foundation
import UIKit

// Menus on page titles, renaming, and previews registered the older way.
final class Panel: UIPresentationController {
    override func size(forChildContentContainer container: UIContentContainer, withParentContainerSize parentSize: CGSize) -> CGSize { CGSize(width: 7, height: 7) }
}
final class Page: UIViewController, UINavigationItemRenameDelegate, UIViewControllerPreviewingDelegate {
    var log: [String] = []
    func navigationItem(_ item: UINavigationItem, didEndRenamingWith title: String) { log.append(title) }
    func navigationItem(_ item: UINavigationItem, shouldEndRenamingWith title: String) -> Bool { !title.isEmpty }
    func navigationItemShouldBeginRenaming(_ item: UINavigationItem) -> Bool { true }
    func previewingContext(_ context: UIViewControllerPreviewing, viewControllerForLocation location: CGPoint) -> UIViewController? { Peek() }
    func previewingContext(_ context: UIViewControllerPreviewing, commit page: UIViewController) { log.append("commit") }
    override func duplicate(_ sender: Any?) { log.append("duplicate") }
}
final class Peek: UIViewController {
    override var previewActionItems: [UIPreviewActionItem] {
        [UIPreviewAction(title: "Keep", style: .default) { _, _ in }, UIPreviewActionGroup(title: "More", style: .destructive, actions: [])]
    }
}

@main struct Main {
    static func main() {
        let page = Page()
        page.title = "Notes"
        page.navigationItem.renameDelegate = page
        page.navigationItem.titleMenuProvider = { suggested in UIMenu(children: suggested + [UIAction(title: "Archive") { _ in }]) }
        let file = UIDocumentProperties(url: URL(fileURLWithPath: "/tmp/Notes.txt"))
        file.activityViewControllerProvider = { UIActivityViewController(activityItems: ["a"], applicationActivities: nil) }
        page.navigationItem.documentProperties = file
        let menu = page.navigationItem.titleMenuProvider?([UIAction(title: "Rename") { _ in }])
        page.navigationItem.renameDelegate?.navigationItem(page.navigationItem, didEndRenamingWith: "Trip")
        page.duplicate(nil)
        let context = page.registerForPreviewing(with: page, sourceView: page.view)
        context.sourceRect = CGRect(x: 1, y: 2, width: 3, height: 4)
        let request = UISceneSessionActivationRequest(role: .windowApplication)
        request.options = UIWindowScene.ActivationRequestOptions()
        let close = UIWindowSceneDestructionRequestOptions()
        close.windowDismissalAnimation = .commit
        let checks: [(String, Bool)] = [
            ("menu", menu?.children.map(\.title) == ["Rename", "Archive"]),
            ("rename", page.log == ["Trip", "duplicate"]),
            ("preview", Peek().previewActionItems.map(\.title) == ["Keep", "More"]),
            ("context", context.sourceView === page.view && context.sourceRect.origin.y == 2),
            ("request", request.session == nil && request.role == .windowApplication),
            ("print", UIMarkupTextPrintFormatter(markupText: "<b>a</b>").markupText == "<b>a</b>"),
        ]
        let handler: UIActionHandler = { _ in }, flow = UICollectionViewFlowLayout()
        flow.estimatedItemSize = UICollectionViewFlowLayout.automaticSize
        let panel = Panel(presentedViewController: page, presenting: nil)
        let more = [UIAction(title: "a", handler: handler).title == "a", flow.estimatedItemSize.width > 1000, panel.size(forChildContentContainer: page, withParentContainerSize: .zero).width == 7]
        if more.contains(false) { print("titles: \(more)"); exit(1) }
        page.unregisterForPreviewing(withContext: context)
        for (name, ok) in checks where !ok { print("titles: \(name) failed") }
        guard checks.allSatisfy(\.1) else { exit(1) }
        print("titles: all passed")
    }
}
