// UIGestureRecognizerRepresentable: UIKit's gesture recognizers on SwiftUI views. Run with scripts/test.sh.
import SwiftUI
import UIKit

private func host<T>(_ name: String, _ type: T.Type) -> T { unsafeBitCast(dlsym(nil, name), to: type) }
let advance = host("SIMHostAdvance", (@convention(c) (Double) -> Void).self)
let touch = host("SIMHostTouch", (@convention(c) (Int, Int, Double, Double) -> Void).self)

@MainActor final class Log { var moves: [CGPoint] = [], places: [CGPoint] = [], states: [UIGestureRecognizer.State] = [], taps = 0, buttons = 0, made = 0, updates: [Int] = [], gone = 0; static let shared = Log() }
struct Pan: UIGestureRecognizerRepresentable {
    @Environment(\.layoutDirection) private var direction
    var step: Int
    final class Coordinator: NSObject, UIGestureRecognizerDelegate {
        let converter: CoordinateSpaceConverter
        init(converter: CoordinateSpaceConverter) { self.converter = converter }
        deinit { MainActor.assumeIsolated { Log.shared.gone += 1 } }
    }
    func makeCoordinator(converter: CoordinateSpaceConverter) -> Coordinator { Coordinator(converter: converter) }
    func makeUIGestureRecognizer(context: Context) -> UIPanGestureRecognizer {
        Log.shared.made += direction == .leftToRight ? 1 : 100
        let g = UIPanGestureRecognizer(); g.delegate = context.coordinator; return g
    }
    func updateUIGestureRecognizer(_ recognizer: UIPanGestureRecognizer, context: Context) { Log.shared.updates.append(step) }
    func handleUIGestureRecognizerAction(_ recognizer: UIPanGestureRecognizer, context: Context) {
        Log.shared.states.append(recognizer.state)
        Log.shared.moves.append(context.converter.localTranslation!)
        Log.shared.places = [context.converter.localLocation, context.converter.location(in: .named("page")), context.converter.location(in: .global)]
    }
}
struct Tap: UIGestureRecognizerRepresentable {
    func makeUIGestureRecognizer(context: Context) -> UITapGestureRecognizer { UITapGestureRecognizer() }
    func handleUIGestureRecognizerAction(_ recognizer: UITapGestureRecognizer, context: Context) { Log.shared.taps += 1 }
}
@MainActor @Observable final class Model { var step = 1; var isShown = true; static let shared = Model() }
struct Page: View {
    var body: some View {
        VStack(spacing: 0) {
            if Model.shared.isShown {
                ZStack {
                    Color.red.gesture(Pan(step: Model.shared.step))
                    Color.green.frame(width: 50, height: 50)
                }.frame(width: 200, height: 200)
            }
            VStack(spacing: 0) {
                Button("Add") { Log.shared.buttons += 1 }.frame(width: 200, height: 50)
                Color.blue.frame(width: 200, height: 50)
            }.gesture(Tap())
        }.frame(width: 200, height: 300, alignment: .bottom).coordinateSpace(.named("page"))
    }
}
@main final class AppDelegate: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ a: UIApplication, didFinishLaunchingWithOptions o: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        window = UIWindow(frame: UIScreen.main.bounds)
        window!.rootViewController = UIHostingController(rootView: Page().frame(maxWidth: .infinity, maxHeight: .infinity).ignoresSafeArea())
        window!.makeKeyAndVisible()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { self.run() }
        return true
    }
    func run() {
        var failed = 0
        func check(_ name: String, _ ok: Bool) { if !ok { failed += 1; print("FAILED \(name)") } }
        func drag(_ x: Double, _ y: Double, by far: Double = 40) { touch(0, 1, x, y); advance(0.02); for d in stride(from: 5.0, through: far, by: 5) { touch(1, 1, x + d, y); advance(0.02) }; touch(3, 1, x + far, y); advance(0.1) }
        func tap(_ x: Double, _ y: Double) { touch(0, 1, x, y); advance(0.05); touch(3, 1, x, y); advance(0.1) }
        advance(0.1)
        let log = Log.shared, left = window!.bounds.midX - 100, top = window!.bounds.midY - 150
        check("made once with its environment, \(log.made)", log.made == 1)
        drag(left + 10, top + 20)
        check("a pan, \(log.states.map(\.rawValue))", log.states.first == .began && log.states.last == .ended && log.states.contains(.changed))
        check("how far, \(log.moves)", (log.moves.last?.x ?? 0) > 20 && log.moves.last?.y == 0)
        check("where, \(log.places)", log.places == [CGPoint(x: 50, y: 20), CGPoint(x: 50, y: 20), CGPoint(x: left + 50, y: top + 20)])
        let count = log.states.count
        drag(left + 80, top + 100)
        check("not on the view above, \(log.states.count - count)", log.states.count == count)
        drag(left + 10, top + 280, by: 80)  // too far for a tap
        check("not below, \(log.states.count - count)", log.states.count == count)
        tap(left + 100, top + 280)
        check("a tap, \(log.taps)", log.taps == 1)
        tap(left + 100, top + 220)
        check("a button inside, \(log.buttons), \(log.taps)", log.buttons == 1 && log.taps == 1)
        tap(left + 100, top + 20)
        check("a tap elsewhere, \(log.taps)", log.taps == 1)
        Model.shared.step = 2; advance(0.1)
        check("updated, \(log.updates)", log.updates.last == 2 && log.made == 1)
        Model.shared.isShown = false; advance(0.5)
        check("gone, \(log.gone)", log.gone == 1)
        print(failed == 0 ? "recognizers: all passed" : "recognizers: \(failed) failed")
        exit(failed == 0 ? 0 : 1)
    }
}
