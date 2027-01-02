@_spi(Host) import SwiftUI
import UIKit

/// Pushes the pages that the links of a hosting controller's views open, and hides the bar for them. HostedBarItems has their title and buttons.
@MainActor final class PageInBar {
    private weak var page: UIViewController?, navigation: OuterNavigation?
    private var wantsHidden = false, pages: [Int: WeakPage] = [:], count = 0
    /// Whether these views had the bar hidden. Only then it comes back, as the app may hide it too.
    private var hides = false
    /// For a page that a link opened: what to do when it has gone
    var onPop: (@MainActor () -> Void)?
    private struct WeakPage { weak var page: UIViewController? }

    func attach(to page: UIViewController, _ navigation: OuterNavigation) {
        (self.page, self.navigation) = (page, navigation)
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
        guard wantsHidden != hides, let page, let around = page.parent as? UINavigationController, around.topViewController === page else { return }
        hides = wantsHidden
        around.setNavigationBarHidden(hides, animated: animated)
    }
    func show(hidesBar: Bool) {
        wantsHidden = hidesBar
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
