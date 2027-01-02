// UIKit's gesture recognizers on SwiftUI views. Run with scripts/test.sh.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

@MainActor var log: [String] = [], moved = CGPoint.zero
struct Tap: UIGestureRecognizerRepresentable {
    let name: String
    @Binding var count: Int
    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer { UITapGestureRecognizer() }
    func handleUIGestureRecognizerAction(_ recognizer: UITapGestureRecognizer, context: Context) {
        let p = context.converter.localLocation, g = context.converter.location(in: .named("page"))
        count += 1
        log.append("\(name) \(Int(p.x)),\(Int(p.y)) page \(Int(g.x)),\(Int(g.y)) count \(count)")
    }
}
struct Pan: UIGestureRecognizerRepresentable {
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        func gestureRecognizerShouldBegin(_ g: UIGestureRecognizer) -> Bool { log.append("asked"); return true }
    }
    let minimum: Int
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator() }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer { let g = UIPanGestureRecognizer(); g.delegate = context.coordinator; return g }
    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) { recognizer.minimumNumberOfTouches = minimum }
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        moved = context.converter.localTranslation ?? .zero
        if recognizer.state == .began { log.append("began") } else if recognizer.state == .ended { log.append("ended") }
    }
}
/// Counts the touches that UIKit gives it.
final class Plain: UIView {
    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) { log.append("plain") }
}
struct Inner: UIViewRepresentable {
    func makeUIView(context: Context) -> UIView { let v = Plain(); v.backgroundColor = .orange; return v }
    func updateUIView(_ v: UIView, context: Context) {}
}
struct Page: View {
    @State private var count = 0
    @State private var taps = 0
    var body: some View {
        VStack(spacing: 0) {
            Color.red.frame(width: 200, height: 100).gesture(Tap(name: "red", count: $count))
            Color.blue.frame(width: 200, height: 100).gesture(Pan(minimum: 1))
            Button("Press") { log.append("button") }.frame(width: 200, height: 100)
            VStack(spacing: 0) { Color.green; Button("In") { log.append("inside") }.frame(width: 200, height: 50) }
                .frame(width: 200, height: 100).contentShape(Rectangle()).gesture(Tap(name: "around", count: $taps))
            Inner().frame(width: 200, height: 40).gesture(Tap(name: "on UIKit", count: $taps))
            VStack(spacing: 0) { Color.gray; Inner().frame(width: 200, height: 20) }.frame(width: 200, height: 40).gesture(Tap(name: "outside UIKit", count: $taps))
            ZStack { Color.pink.gesture(Tap(name: "behind", count: $taps)); Inner() }.frame(width: 200, height: 40)
        }
        .coordinateSpace(.named("page"))
    }
}
/// Has only one of three methods that differ in a type.
final class Choosy: NSObject, UIGestureRecognizerDelegate {
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool { log.append("receive"); return touch.location(in: nil).y < 60 }
    @objc func tapped() { log.append("tapped") }
}
final class Both: NSObject, UIGestureRecognizerDelegate {
    @objc func around() { log.append("around") }
    func gestureRecognizer(_ g: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith other: UIGestureRecognizer) -> Bool { true }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        let page = UIHostingController(rootView: Page())
        page.safeAreaRegions = []
        window!.rootViewController = page
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name): \(log), moved \(moved)") }; log = [] }
        func tap(_ x: Double, _ y: Double) { touch(0, 1, x, y); advance(0.05); touch(3, 1, x, y); advance(0.5) }
        advance(0.1)
        let x = window!.bounds.midX - 100, y = window!.bounds.midY - 260
        tap(x + 30, y + 40)
        check("a tap", log == ["red 30,40 page 30,40 count 1"])
        tap(x + 50, y + 60)
        check("a tap with the changed state", log == ["red 50,60 page 50,60 count 2"])
        tap(x + 100, y + 250)
        check("a button without a gesture recognizer", log == ["button"])
        tap(x + 100, y + 375)
        check("a button in a view with a tap", log == ["inside"])
        tap(x + 100, y + 320)
        check("beside that button", log == ["around 100,20 page 100,320 count 1"])
        tap(x + 100, y + 410)
        check("a tap on a UIKit view", log == ["plain", "on UIKit 100,10 page 100,410 count 2"])
        tap(x + 100, y + 470)
        check("a tap on a UIKit view in a SwiftUI view", log == ["plain", "outside UIKit 100,30 page 100,470 count 3"])
        tap(x + 100, y + 500)
        check("a tap on a UIKit view above another view", log == ["plain"])
        tap(x + 100, y + 150)
        check("a tap where only a pan is", log == [])
        touch(0, 1, x + 20, y + 150); advance(0.02)
        for d in stride(from: 10.0, through: 60, by: 10) { touch(1, 1, x + 20 + d, y + 150); advance(0.02) }
        touch(3, 1, x + 80, y + 150); advance(0.1)
        check("a pan, moved \(moved)", log == ["asked", "began", "ended"] && moved.x > 40 && moved.x <= 60 && moved.y == 0)
        // As with a tap that ends editing, on the scroll view or window around SwiftUI
        let both = Both(), around = UITapGestureRecognizer(target: both, action: #selector(Both.around))
        window!.addGestureRecognizer(around)
        tap(x + 100, y + 250)
        check("a button in a view of UIKit's with a tap", log == ["button"])
        tap(x + 100, y + 150)
        check("beside that button", log == ["around"])
        around.delegate = both; around.cancelsTouchesInView = false
        tap(x + 100, y + 250)
        check("a tap around that is fine with others", log.sorted() == ["around", "button"])
        window!.removeGestureRecognizer(around)
        let choosy = Choosy(), tapped = UITapGestureRecognizer(target: choosy, action: #selector(Choosy.tapped)), view = UIView(frame: CGRect(x: 0, y: 0, width: 200, height: 100))
        tapped.delegate = choosy
        view.addGestureRecognizer(tapped)
        window!.addSubview(view)
        advance(0.05)
        tap(100, 30)
        check("a delegate that lets a touch through", log == ["receive", "tapped"])
        tap(100, 90)
        check("and one that doesn't", log == ["receive"])
        print(failed == 0 ? "recognizers: all passed" : "recognizers: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
