@_spi(Host) import SwiftUI
import UIKit

/// Gives the title and the buttons of a hosting controller's views to its navigation item, and pushes the pages that their links open.
@MainActor final class PageInBar {
    private weak var page: UIViewController?, navigation: OuterNavigation?
    private var bar = OuterBar(), pages: [Int: WeakPage] = [:], count = 0
    private var hosts: [String: _UIHostingView<AnyView>] = [:]
    /// Whether these views had the bar hidden. Only then it comes back, as the app may hide it too.
    private var hides = false
    /// For a page that a link opened: what to do when it has gone
    var onPop: (@MainActor () -> Void)?
    private struct WeakPage { weak var page: UIViewController? }

    func attach(to page: UIViewController, _ navigation: OuterNavigation) {
        (self.page, self.navigation) = (page, navigation)
        navigation.onBar = { [weak self] in self?.show($0) }
        navigation.push = { [weak self, weak navigation] view, onPop in
            guard let self, let bar = self.page?.navigationController else { return 0 }
            let next = UIHostingController(rootView: view)
            next.opened(from: navigation, onPop)
            count += 1
            pages[count] = WeakPage(page: next)
            bar.pushViewController(next, animated: true)
            return count
        }
        navigation.remove = { [weak self] id in
            guard let next = self?.pages.removeValue(forKey: id)?.page, let bar = next.navigationController, let i = bar.viewControllers.firstIndex(of: next), i > 0 else { return }
            bar.popToViewController(bar.viewControllers[i - 1], animated: true)
        }
    }
    func left() { let done = onPop; onPop = nil; done?() }
    func appears(_ animated: Bool) { hideBar(animated); findLargeTitle() }
    private func findLargeTitle() {
        guard let page, let around = page.parent as? UINavigationController, let i = around.viewControllers.firstIndex(of: page) else { return }
        // A page without a wish of its own goes on as the one before.
        let wish = around.viewControllers[...i].last { $0.navigationItem.largeTitleDisplayMode != .automatic }?.navigationItem.largeTitleDisplayMode ?? .always
        navigation?.hasLargeTitle = around.navigationBar.prefersLargeTitles && wish == .always && page.navigationItem.title?.isEmpty == false
    }

    private func hideBar(_ animated: Bool) {
        guard bar.hidesBar != hides, let page, let around = page.parent as? UINavigationController, around.topViewController === page else { return }
        hides = bar.hidesBar
        around.setNavigationBarHidden(hides, animated: animated)
    }
    /// A view for a place in the bar. It stays the same one while the page has it, so that its buttons keep their state.
    private func host(_ place: String, _ view: AnyView?) -> _UIHostingView<AnyView>? {
        guard let view else { hosts[place] = nil; return nil }
        if let old = hosts[place] { old.rootView = view; old.sizeToFit(); return old }
        let new = _UIHostingView(rootView: view)
        new.backgroundColor = .clear
        new.sizeToFit()
        hosts[place] = new
        return new
    }
    private func show(_ new: OuterBar) {
        let old = bar
        bar = new
        guard let page else { return }
        let item = page.navigationItem
        // What the views don't ask for stays as the app set it in UIKit
        if let title = new.title, title != old.title || item.title != title { item.title = title }
        if let large = new.isLarge { item.largeTitleDisplayMode = large ? .always : .never }
        if new.hidesBack != old.hidesBack { item.hidesBackButton = new.hidesBack }
        func place(_ name: String, _ view: AnyView?, had: Bool, _ set: (UIView?) -> Void) {
            guard view != nil || had else { return }
            let known = hosts[name], made = host(name, view)
            if known !== made || made == nil { set(made) }
        }
        place("leading", new.leading, had: old.leading != nil) { item.leftBarButtonItem = $0.map { UIBarButtonItem(customView: $0) }; item.leftItemsSupplementBackButton = true }
        place("trailing", new.trailing, had: old.trailing != nil) { item.rightBarButtonItem = $0.map { UIBarButtonItem(customView: $0) } }
        place("center", new.center, had: old.center != nil) { item.titleView = $0 }
        place("bottom", new.bottom, had: old.bottom != nil) {
            page.toolbarItems = $0.map { [UIBarButtonItem(customView: $0)] }
            page.navigationController?.setToolbarHidden($0 == nil, animated: false)
        }
        hideBar(false)
        findLargeTitle()
    }
}
extension UIHostingController {
    /// Makes this the page that a link of another page opened.
    func opened(from previous: OuterNavigation?, _ onPop: (@MainActor () -> Void)?) {
        content.navigation.previous = previous
        whenGone(onPop)
    }
}
