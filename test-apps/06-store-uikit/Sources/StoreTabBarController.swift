import Combine
import UIKit

/// Two tabs that share one cart. The cart badge follows the cart through Combine.
final class StoreTabBarController: UITabBarController {
    private let cart = Cart()
    private var subscription: AnyCancellable?

    override func viewDidLoad() {
        super.viewDidLoad()
        let shop = UINavigationController(rootViewController: ShopViewController(cart: cart))
        shop.tabBarItem = UITabBarItem(title: "Shop", image: UIImage(systemName: "bag"), tag: 0)
        let cartTab = UINavigationController(rootViewController: CartViewController(cart: cart))
        cartTab.tabBarItem = UITabBarItem(title: "Cart", image: UIImage(systemName: "cart"), tag: 1)
        for controller in [shop, cartTab] { controller.navigationBar.prefersLargeTitles = true }
        viewControllers = [shop, cartTab]
        subscription = cart.$lines.sink { lines in
            let count = lines.reduce(0) { $0 + $1.quantity }
            cartTab.tabBarItem.badgeValue = count == 0 ? nil : "\(count)"
        }
    }
}
