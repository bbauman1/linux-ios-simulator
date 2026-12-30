// Checks text items and list separators from Swift. Run with scripts/test.sh.
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

final class Page: UIViewController, UITextViewDelegate {
    var log: [String] = []
    let text = UITextView(frame: CGRect(x: 20, y: 100, width: 340, height: 60))
    var list: UICollectionView!, source: UICollectionViewDiffableDataSource<Int, String>!
    override func viewDidLoad() {
        super.viewDidLoad()
        let s = NSMutableAttributedString(string: "manual and team", attributes: [.font: UIFont.systemFont(ofSize: 20)])
        s.addAttribute(.link, value: URL(string: "https://example.com")!, range: NSRange(location: 0, length: 6))
        s.addAttribute(.textItemTag, value: "team", range: NSRange(location: 11, length: 4))
        text.isEditable = false; text.attributedText = s; text.delegate = self
        view.addSubview(text)
        var config = UICollectionLayoutListConfiguration(appearance: .plain)
        config.separatorConfiguration.color = .systemRed
        config.itemSeparatorHandler = { path, usual in
            var c = usual
            if path.item == 1 { c.bottomSeparatorVisibility = .hidden }
            if path.item == 0 { c.topSeparatorVisibility = .visible; c.bottomSeparatorInsets = NSDirectionalEdgeInsets(top: 0, leading: 50, bottom: 0, trailing: 0) }
            return c
        }
        list = UICollectionView(frame: CGRect(x: 0, y: 200, width: 393, height: 300), collectionViewLayout: UICollectionViewCompositionalLayout.list(using: config))
        view.addSubview(list)
        let cell = UICollectionView.CellRegistration<UICollectionViewListCell, String> { cell, _, item in
            var c = cell.defaultContentConfiguration(); c.text = item; cell.contentConfiguration = c
            if item == "c" { cell.separatorLayoutGuide.leadingAnchor.constraint(equalTo: cell.leadingAnchor, constant: 90).isActive = true }
        }
        source = UICollectionViewDiffableDataSource(collectionView: list) { $0.dequeueConfiguredReusableCell(using: cell, for: $1, item: $2) }
        var shot = NSDiffableDataSourceSnapshot<Int, String>(); shot.appendSections([0]); shot.appendItems(["a", "b", "c"])
        source.apply(shot, animatingDifferences: false)
    }
    func textView(_ textView: UITextView, primaryActionFor textItem: UITextItem, defaultAction: UIAction) -> UIAction? {
        switch textItem.content {
        case .link(let url): log.append("link \(url.absoluteString)")
        case .tag(let name): log.append("tag \(name)")
        case .textAttachment: log.append("picture")
        @unknown default: break
        }
        return nil
    }
    func textView(_ textView: UITextView, menuConfigurationFor textItem: UITextItem, defaultMenu: UIMenu) -> UITextItem.MenuConfiguration? {
        log.append("menu of \(defaultMenu.children.count)")
        return UITextItem.MenuConfiguration(preview: .default(), menu: defaultMenu)
    }
    func lines(_ i: Int) -> [CGRect] { list.cellForItem(at: IndexPath(item: i, section: 0))!.subviews.filter { !$0.isHidden && $0.frame.height > 0 && $0.frame.height <= 1 }.map(\.frame) }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    let page = Page()
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        advance(0.1)
        func press(_ x: Double, _ long: Double) { touch(0, 1, x, 120); advance(long); touch(3, 1, x, 120); advance(0.6) }
        press(50, 0.05); press(155, 0.05); press(50, 1)
        let texts = page.log == ["link https://example.com", "tag team", "menu of 3"]
        let lines = page.lines(0).count == 2 && page.lines(0).contains { $0.minX == 50 } && page.lines(1).isEmpty && page.lines(2).first?.minX == 90
        print(texts && lines ? "textitems: all passed" : "textitems: FAILED \(page.log) \((0..<3).map(page.lines))")
        exit(texts && lines ? 0 : 1)
    }
}
