import SwiftUI
import UIKit

// Classes that are generic, or inside a generic type: their methods by name, and their optional delegate methods
@MainActor var log: [String] = []
struct Zoomable<Content: View>: UIViewRepresentable {
    let content: Content
    struct Inner<Item> {
        final class Coordinator: NSObject, UIScrollViewDelegate {
            let hosting: UIHostingController<Content>
            init(_ c: Content) { hosting = UIHostingController(rootView: c) }
            @objc func tapped(_ g: UIGestureRecognizer) { log.append("tapped \(Item.self)") }
            func viewForZooming(in scrollView: UIScrollView) -> UIView? { log.append("zooming"); return hosting.view }
        }
    }
    func makeUIView(context: Context) -> UIScrollView {
        let v = UIScrollView()
        v.delegate = context.coordinator; v.maximumZoomScale = 3
        v.addGestureRecognizer(UITapGestureRecognizer(target: context.coordinator, action: #selector(Inner<Int>.Coordinator.tapped)))
        return v
    }
    func updateUIView(_ v: UIScrollView, context: Context) {}
    func makeCoordinator() -> Inner<Int>.Coordinator { .init(content) }
}
class Page<Item>: UIViewController {
    let item: Item
    init(_ i: Item) { item = i; super.init(nibName: nil, bundle: nil) }
    required init?(coder: NSCoder) { nil }
    @objc func go() { log.append("page \(item)") }
    @objc func back() { log.append("back \(item)") }
}
final class Special<Item>: Page<[Item]> {
    override func go() { log.append("special"); super.go() }
    @objc func only() { log.append("only \(item)") }
}
final class Plain: Page<Int> { @objc func mine() { log.append("mine") } }
extension Page { @objc func more() { log.append("more \(item)") } }

@main final class Test: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        func check(_ a: [String], line: Int = #line) { if a != log { print("line \(line): \(log), not \(a)"); exit(1) }; log = [] }
        let one = Page(1), text = Page("a"), special = Special([true]), plain = Plain(5)
        for p in [one, text, special, plain] as [UIViewController] { p.perform(Selector("go")) }
        check(["page 1", "page a", "special", "page [true]", "page 5"])
        special.perform(Selector("only")); special.perform(Selector("back")); special.perform(Selector("more")); plain.perform(Selector("mine")); plain.perform(Selector("more"))
        check(["only [true]", "back [true]", "more [true]", "mine", "more 5"])
        let button = UIButton()
        button.addTarget(special, action: #selector(Special<Bool>.only), for: .touchUpInside); button.sendActions(for: .touchUpInside)
        check(["only [true]"])
        let c = Zoomable<Text>.Inner<Int>.Coordinator(Text("a")), v = UIScrollView()
        v.delegate = c; v.maximumZoomScale = 3; v.setZoomScale(2, animated: false)
        if v.zoomScale != 2 || !log.contains("zooming") { print("zoom \(v.zoomScale) \(log)"); exit(1) }
        log = []; c.perform(#selector(Zoomable<Text>.Inner<Int>.Coordinator.tapped), with: UITapGestureRecognizer())
        check(["tapped Int"])
        // Allowed in an async function on iOS, and a type that comes with UIKit
        check(UTType.jpeg.preferredMIMEType == "image/jpeg" ? [] : ["no type"])
        Task { @MainActor in await self.wait() }
        return true
    }
    func wait() async {
        await Task.yield()
        Timer.scheduledTimer(withTimeInterval: 0.05, repeats: false) { _ in print("generic: passed"); exit(0) }
    }
}
