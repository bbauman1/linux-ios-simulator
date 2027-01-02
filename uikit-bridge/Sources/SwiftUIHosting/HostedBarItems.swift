@_spi(Host) import SwiftUI
import UIKit
// `navigationTitle`, `toolbar` and their relatives inside a page that a UINavigationController shows. PageInBar has its links, and hides the bar.

/// Only changes what the views ask for, so that the page's own settings stay.
@MainActor struct HostedBarItems {
    private var views: [HostView] = [], kinds: [String] = []
    private var buttons: [UIBarButtonItem] = [], filled: [Bool] = []
    private var title: String?, hidesBack = false, isLarge: Bool?

    mutating func show(_ bar: HostedBar, on page: UIViewController, environment: HostView) {
        // On iOS the title also names the page, as for a tab.
        if bar.title != title { title = bar.title; page.navigationItem.title = bar.title }
        if bar.isLarge != isLarge { isLarge = bar.isLarge; page.navigationItem.largeTitleDisplayMode = bar.isLarge.map { $0 ? .always : .never } ?? .automatic }
        if bar.hidesBack != hidesBack { hidesBack = bar.hidesBack; page.navigationItem.hidesBackButton = bar.hidesBack }

        // The same buttons with other contents keep their views, and with them their state.
        let new = bar.items.map { "\($0.side)\($0.isFlexibleSpace)" }
        // A group whose `if` is false has nothing to show, and gets no button.
        func full() -> [Bool] { zip(bar.items, views).map { $0.0.isFlexibleSpace || $0.1.intrinsicContentSize.width > 0 } }
        if new == kinds {
            for (view, item) in zip(views, bar.items) { view.setRoot(item.content) }
            let now = full()
            if now == filled { return }
            filled = now
        } else { make(bar, on: page, environment: environment); filled = full() }
        // A side that the views never used keeps the app's own buttons.
        func changes(_ side: HostedBar.Item.Side) -> Bool { (kinds + new).contains { $0.hasPrefix("\(side)") } }
        let changed = (leading: changes(.leading), trailing: changes(.trailing), center: changes(.center), bottom: changes(.bottom))
        kinds = new
        func items(_ side: HostedBar.Item.Side) -> [UIBarButtonItem] { zip(zip(bar.items, buttons), filled).filter { $0.0.0.side == side && $0.1 }.map { $0.0.1 } }
        if changed.leading { page.navigationItem.leftBarButtonItems = items(.leading); page.navigationItem.leftItemsSupplementBackButton = true }
        if changed.trailing { page.navigationItem.rightBarButtonItems = items(.trailing).reversed() }  // UIKit counts from the edge
        if changed.center { page.navigationItem.titleView = items(.center).first?.customView }
        if changed.bottom { let bottom = items(.bottom); page.toolbarItems = bottom; page.navigationController?.setToolbarHidden(bottom.isEmpty, animated: false) }
    }
    private mutating func make(_ bar: HostedBar, on page: UIViewController, environment: HostView) {
        HostView.current = environment.host.environment
        defer { HostView.current = nil }
        views = bar.items.map { item in
            let view = HostView(root: item.content)
            view.sizesContent = true
            // A bar measures an app's own view once. These grow and shrink with their contents.
            view.onIdealSize = { [weak view, weak page] size in
                guard let view, view.bounds.width > 0, view.bounds.size != size else { return }
                view.bounds.size = size
                page?.navigationController?.navigationBar.setNeedsLayout()
            }
            return view
        }
        buttons = zip(bar.items, views).map { $0.0.isFlexibleSpace ? .flexibleSpace() : UIBarButtonItem(customView: $0.1) }
    }
}
