@_spi(Host) import SwiftUI
import UIKit
// `navigationTitle`, `toolbar` and their relatives inside a page that a UINavigationController shows.

/// Only changes what the views ask for, so that the page's own settings stay.
@MainActor struct HostedBarItems {
    private var views: [HostView] = [], kinds: [String] = []
    private var title: String?, isHidden = false, hidesBack = false, isLarge: Bool?

    mutating func show(_ bar: HostedBar, on page: UIViewController, environment: HostView) {
        // On iOS the title also names the page, as for a tab.
        if bar.title != title { title = bar.title; page.navigationItem.title = bar.title }
        if bar.isLarge != isLarge { isLarge = bar.isLarge; page.navigationItem.largeTitleDisplayMode = bar.isLarge.map { $0 ? .always : .never } ?? .automatic }
        if bar.hidesBack != hidesBack { hidesBack = bar.hidesBack; page.navigationItem.hidesBackButton = bar.hidesBack }
        if bar.isHidden != isHidden { isHidden = bar.isHidden; page.navigationController?.setNavigationBarHidden(bar.isHidden, animated: false) }

        // The same buttons with other contents keep their views, and with them their state.
        let new = bar.items.map { "\($0.side)\($0.isFlexibleSpace)" }
        if new == kinds { for (view, item) in zip(views, bar.items) { view.setRoot(item.content) }; return }
        // A side that the views never used keeps the app's own buttons.
        func changes(_ side: HostedBar.Item.Side) -> Bool { (kinds + new).contains { $0.hasPrefix("\(side)") } }
        let changed = (leading: changes(.leading), trailing: changes(.trailing), center: changes(.center), bottom: changes(.bottom))
        kinds = new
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
        func items(_ side: HostedBar.Item.Side) -> [UIBarButtonItem] {
            zip(bar.items, views).filter { $0.0.side == side }.map { $0.0.isFlexibleSpace ? .flexibleSpace() : UIBarButtonItem(customView: $0.1) }
        }
        if changed.leading { page.navigationItem.leftBarButtonItems = items(.leading); page.navigationItem.leftItemsSupplementBackButton = true }
        if changed.trailing { page.navigationItem.rightBarButtonItems = items(.trailing).reversed() }  // UIKit counts from the edge
        if changed.center { page.navigationItem.titleView = items(.center).first?.customView }
        if changed.bottom { let bottom = items(.bottom); page.toolbarItems = bottom; page.navigationController?.setToolbarHidden(bottom.isEmpty, animated: false) }
    }
}
