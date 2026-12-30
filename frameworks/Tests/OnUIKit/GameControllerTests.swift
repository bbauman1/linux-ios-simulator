import GameController
import UIKit

final class Finger: UITouch { var at = CGPoint.zero; override func location(in view: UIView?) -> CGPoint { at } }
@MainActor func showing(_ name: String) -> UIView? {
  func look(_ view: UIView) -> UIView? { view.accessibilityIdentifier == name ? view : view.subviews.lazy.compactMap(look).first }
  return UIApplication.shared.windows.lazy.compactMap(look).first
}
final class App: UIResponder, UIApplicationDelegate {
  var window: UIWindow?
  func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
    window = UIWindow(frame: UIScreen.main.bounds); window!.rootViewController = UIViewController(); window!.makeKeyAndVisible()
    Task { @MainActor in try! await run(); finish("GameController"); exit(0) }; return true
  }
  func run() async throws {
    let owned = GCController.withExtendedGamepad(), pad = owned.extendedGamepad!; var pressed: [Bool] = [], moves: [Float] = []
    pad.buttonA.pressedChangedHandler = { _, _, down in pressed.append(down) }; pad.leftThumbstick.valueChangedHandler = { _, x, y in moves += [x, y] }
    pad.buttonA.setValue(1); pad.buttonA.setValue(0.5); pad.buttonA.setValue(0); pad.leftThumbstick.setValueForXAxis(-0.5, yAxis: 2); same(pressed, [true, false], "button"); same(moves, [-0.5, 1], "stick"); check(pad.leftThumbstick.left.isPressed, "left")
    check(GCKeyboard.coalesced == nil && GCController.controllers().isEmpty, "nothing connected")
    var said: [String] = []; pad.valueChangedHandler = { _, element in said.append(element.localizedName ?? "?") }; pad.buttonB.setValue(1); pad.dpad.setValueForXAxis(0, yAxis: 1); same(said, ["Button B", "Direction Pad"], "the whole pad hears")
    same(pad.buttons[GCInputButtonB]?.value, 1, "by name"); let kept = owned.capture(); pad.buttonB.setValue(0); same(kept.extendedGamepad?.buttonB.value, 1, "a copy stays as it was"); check(kept.isSnapshot, "a snapshot")

    var notes: [String] = []; for name in [Notification.Name.GCControllerDidConnect, .GCControllerDidBecomeCurrent, .GCControllerDidDisconnect] { NotificationCenter.default.addObserver(forName: name, object: nil, queue: nil) { note in notes.append(note.name.rawValue) } }
    let setup = GCVirtualController.Configuration(); setup.elements = [GCInputLeftThumbstick, GCInputDirectionPad, GCInputButtonA, GCInputButtonB, GCInputRightShoulder]
    let virtual = GCVirtualController(configuration: setup); try await virtual.connect(); let game = virtual.controller!.extendedGamepad!
    same(notes, ["GCControllerDidConnectNotification", "GCControllerDidBecomeCurrentNotification"], "connected"); check(GCController.controllers().first === virtual.controller && GCController.current === virtual.controller, "in the list")
    for name in setup.elements { check(showing(name) != nil, "shown: \(name)") }; check(showing(GCInputButtonX) == nil, "not asked for")
    showing(GCInputButtonA)!.superview!.layoutIfNeeded(); let stick = showing(GCInputLeftThumbstick)!, a = showing(GCInputButtonA)!, screen = UIScreen.main.bounds
    check(stick.frame.maxX < screen.midX && a.frame.minX > screen.midX && stick.frame.minY > screen.midY, "in the lower corners"); check(!stick.frame.intersects(showing(GCInputDirectionPad)!.frame), "stick and pad side by side")
    let glass = a.window!; check(glass.hitTest(a.center, with: nil) === a, "a button takes touches"); check(glass.hitTest(CGPoint(x: screen.midX, y: screen.midY - 100), with: nil) == nil, "the game gets the others")
    let finger = Finger(); var presses: [Bool] = []; game.buttonA.pressedChangedHandler = { _, _, down in presses.append(down) }; a.touchesBegan([finger], with: nil); a.touchesEnded([finger], with: nil); same(presses, [true, false], "a press")
    finger.at = CGPoint(x: stick.bounds.maxX, y: stick.bounds.midY); stick.touchesBegan([finger], with: nil); same(game.leftThumbstick.xAxis.value, 1, "to the right"); finger.at = CGPoint(x: stick.bounds.midX, y: 0); stick.touchesMoved([finger], with: nil); same(game.leftThumbstick.yAxis.value, 1, "up")
    stick.touchesEnded([finger], with: nil); same(game.leftThumbstick.yAxis.value, 0, "springs back")
    let cross = showing(GCInputDirectionPad)!; finger.at = CGPoint(x: 5, y: cross.bounds.maxY - 5); cross.touchesBegan([finger], with: nil); check(game.dpad.left.isPressed && game.dpad.down.isPressed && !game.dpad.up.isPressed, "two directions"); cross.touchesCancelled([finger], with: nil)
    virtual.updateConfiguration(forElement: GCInputButtonB) { $0.isHidden = true; return $0 }; check(showing(GCInputButtonB) == nil, "hidden")
    virtual.setValue(0.5, forButtonElement: GCInputLeftTrigger); same(game.leftTrigger.value, 0.5, "a value from the app")
    virtual.disconnect(); check(GCController.controllers().isEmpty && showing(GCInputButtonA) == nil && notes.last == "GCControllerDidDisconnectNotification", "gone")
  }
}
@main struct Main { static func main() { UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(App.self)) } }
