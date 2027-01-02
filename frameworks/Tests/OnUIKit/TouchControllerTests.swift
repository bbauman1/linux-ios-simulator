import GameController
import Metal
import TouchController
import UIKit

// Controls over a game: what fingers tell the controller, and the pictures that Metal draws
@main struct TouchControllerTests {
  @MainActor static func main() {
    let device = MTLCreateSystemDefaultDevice()!, about = TCTouchControllerDescriptor(); about.device = device; about.size = CGSize(width: 800, height: 400); about.drawableSize = CGSize(width: 800, height: 400)
    check(TCTouchController.isSupported, "supported"); let touch = TCTouchController(descriptor: about), pad = touch.controller
    var told: [String] = []
    let center = NotificationCenter.default; let a = center.addObserver(forName: .GCControllerDidConnect, object: nil, queue: nil) { _ in told.append("on") }, b = center.addObserver(forName: .GCControllerDidDisconnect, object: nil, queue: nil) { _ in told.append("off") }; defer { center.removeObserver(a); center.removeObserver(b) }
    touch.connect(); touch.connect(); check(touch.isConnected && GCController.controllers().contains(pad), "connected"); same(pad.productCategory, TCGameControllerProductCategoryTouchController, "its kind")

    // A button
    let d = TCButtonDescriptor(); d.label = .buttonA; d.anchor = .bottomRight; d.anchorCoordinateSystem = .absolute; d.offset = CGPoint(x: -60, y: -60); d.size = CGSize(width: 60, height: 60); d.highlightDuration = 0
    d.contents = .buttonContents(forSystemImageNamed: "a.circle", size: d.size, shape: .circle, controller: touch)
    let button = touch.addButton(descriptor: d); same(button.position, CGPoint(x: 740, y: 340), "its place"); check(touch.control(at: CGPoint(x: 745, y: 345)) === button, "under the finger"); check(touch.control(at: CGPoint(x: 712, y: 312)) == nil, "beside the circle")
    var heard: [Float] = []; pad.extendedGamepad!.buttonA.valueChangedHandler = { _, value, _ in heard.append(value) }
    same(touch.handleTouchBegan(at: CGPoint(x: 740, y: 340), index: 7), true, "down"); check(button.isPressed && pad.extendedGamepad!.buttonA.isPressed, "pressed"); same(touch.handleTouchMoved(at: CGPoint(x: 0, y: 0), index: 7), true, "moved away"); check(button.isPressed, "still held")
    same(touch.handleTouchEnded(at: .zero, index: 7), true, "up"); same(touch.handleTouchEnded(at: .zero, index: 7), false, "nothing left"); same(heard, [1, 0], "told"); same(touch.handleTouchBegan(at: CGPoint(x: 400, y: 100), index: 1), false, "the game's own touch")
    button.isEnabled = false; same(touch.handleTouchBegan(at: CGPoint(x: 740, y: 340), index: 1), false, "switched off"); button.isEnabled = true

    // A stick, and one for half of the screen
    let s = TCThumbstickDescriptor(); s.anchor = .bottomLeft; s.anchorCoordinateSystem = .absolute; s.offset = CGPoint(x: 100, y: -100); s.size = CGSize(width: 100, height: 100); s.colliderShape = .circle
    let stick = touch.addThumbstick(descriptor: s), left = pad.extendedGamepad!.leftThumbstick; touch.handleTouchBegan(at: CGPoint(x: 100, y: 300), index: 1); same([left.xAxis.value, left.yAxis.value], [0, 0], "in the middle")
    touch.handleTouchMoved(at: CGPoint(x: 125, y: 300), index: 1); same([left.xAxis.value, left.yAxis.value], [0.5, 0], "half right"); touch.handleTouchMoved(at: CGPoint(x: 100, y: 0), index: 1); same([left.xAxis.value, left.yAxis.value], [0, 1], "all the way up"); touch.handleTouchEnded(at: .zero, index: 1); same(left.yAxis.value, 0, "let go")
    touch.removeControl(stick); s.colliderShape = .leftSide; touch.addThumbstick(descriptor: s); touch.handleTouchBegan(at: CGPoint(x: 300, y: 50), index: 2); same(left.xAxis.value, 0, "the middle is where it came down"); touch.handleTouchMoved(at: CGPoint(x: 250, y: 50), index: 2); same(left.xAxis.value, -1, "left"); touch.disconnect(); same(left.xAxis.value, 0, "disconnected"); same(told, ["on", "off"], "both notes"); touch.connect()

    // A cross as one pad, and as four buttons of other names
    touch.removeAllControls(); same(touch.controls.count, 0, "none left"); let c = TCDirectionPadDescriptor(); c.compositeLabel = .directionPad; c.anchor = .center; c.size = CGSize(width: 150, height: 150); let cross = touch.addDirectionPad(descriptor: c), dpad = pad.extendedGamepad!.dpad
    touch.handleTouchBegan(at: CGPoint(x: 437.5, y: 200), index: 1); same(dpad.right.value, 0.5, "how far"); cross.isDigital = true; touch.handleTouchMoved(at: CGPoint(x: 420, y: 180), index: 1); check(dpad.right.value == 1 && dpad.up.value == 1, "between two"); cross.inputIsMutuallyExclusive = true; touch.handleTouchMoved(at: CGPoint(x: 420, y: 185), index: 1); check(dpad.right.value == 1 && dpad.up.value == 0, "only one"); touch.handleTouchEnded(at: .zero, index: 1); same(dpad.right.value, 0, "let go")
    touch.removeAllControls(); c.compositeLabel = nil; c.upLabel = TCControlLabel(name: "Jump", role: .button); c.isDigital = true; touch.addDirectionPad(descriptor: c); touch.handleTouchBegan(at: CGPoint(x: 400, y: 140), index: 1); same(pad.physicalInputProfile.buttons["Jump"]?.value, 1, "a button with a name of its own"); touch.handleTouchEnded(at: .zero, index: 1)

    // A switch, a throttle and a touchpad
    touch.removeAllControls(); let w = TCSwitchDescriptor(); w.label = .buttonX; let light = touch.addSwitch(descriptor: w); for on in [true, false] { touch.handleTouchBegan(at: light.position, index: 1); touch.handleTouchEnded(at: light.position, index: 1); same(light.isSwitchedOn, on, "switch"); same(pad.extendedGamepad!.buttonX.isPressed, on, "its button") }
    touch.removeAllControls(); let t = TCThrottleDescriptor(); t.label = .buttonRightTrigger; t.baseValue = 0.25; t.snapsToBaseValue = true; t.orientation = .vertical; t.size = CGSize(width: 50, height: 250); t.throttleSize = t.size; t.indicatorSize = CGSize(width: 50, height: 50)
    touch.addThrottle(descriptor: t); let trigger = pad.extendedGamepad!.rightTrigger; same(trigger.value, 0.25, "where it starts"); touch.handleTouchBegan(at: CGPoint(x: 400, y: 200), index: 1); same(trigger.value, 0.5, "the middle"); touch.handleTouchMoved(at: CGPoint(x: 400, y: 50), index: 1); same(trigger.value, 1, "the end"); touch.handleTouchEnded(at: .zero, index: 1); same(trigger.value, 0.25, "back")
    touch.removeAllControls(); let p = TCTouchpadDescriptor(); p.reportsRelativeValues = true; p.size = CGSize(width: 200, height: 200); touch.addTouchpad(descriptor: p); let right = pad.extendedGamepad!.rightThumbstick; touch.handleTouchBegan(at: CGPoint(x: 350, y: 200), index: 1); same(right.xAxis.value, 0, "only changes"); touch.handleTouchMoved(at: CGPoint(x: 375, y: 200), index: 1); same(right.xAxis.value, 0.25, "a change"); touch.handleTouchEnded(at: .zero, index: 1)

    // Drawn over a blue game
    touch.removeAllControls(); let red = UIGraphicsImageRenderer(size: CGSize(width: 10, height: 10)).image { UIColor.red.setFill(); $0.fill(CGRect(x: 0, y: 0, width: 10, height: 5)) }
    d.contents = TCControlContents(images: [TCControlImage(cgImage: red.cgImage!, size: CGSize(width: 40, height: 40), device: device)!]); d.anchor = .topLeft; d.offset = CGPoint(x: 100, y: 100); touch.addButton(descriptor: d)
    let target = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: 800, height: 400, mipmapped: false); target.usage = [.renderTarget, .shaderRead]; let screen = device.makeTexture(descriptor: target)!, queue = device.makeCommandQueue()!
    func draw() {
      let pass = MTLRenderPassDescriptor(); pass.colorAttachments[0].texture = screen; pass.colorAttachments[0].loadAction = .clear; pass.colorAttachments[0].clearColor = MTLClearColorMake(0, 0, 1, 1)
      let buffer = queue.makeCommandBuffer()!, encoder = buffer.makeRenderCommandEncoder(descriptor: pass)!; touch.render(using: encoder); encoder.endEncoding(); buffer.commit(); buffer.waitUntilCompleted(); same(buffer.status, .completed, "drawn")
    }
    func pixel(_ x: Int, _ y: Int) -> [UInt8] { var b = [UInt8](repeating: 0, count: 4); screen.getBytes(&b, bytesPerRow: 4, from: MTLRegionMake2D(x, y, 1, 1), mipmapLevel: 0); return [b[2], b[1], b[0]] }
    draw(); same(pixel(100, 90), [255, 0, 0], "the upper half is red"); same(pixel(100, 110), [0, 0, 255], "the lower half is clear"); same(pixel(130, 100), [0, 0, 255], "beside it")
    touch.handleTouchBegan(at: CGPoint(x: 100, y: 100), index: 1); draw(); check(pixel(100, 90)[1] > 100, "brighter while it is held: \(pixel(100, 90))"); touch.handleTouchEnded(at: .zero, index: 1); draw(); same(pixel(100, 90), [255, 0, 0], "and back")

    // All of them, where a game controller has them
    touch.removeAllControls(); about.sampleCount = 1
    for (label, name) in [(TCControlLabel.buttonA, "a.circle"), (.buttonB, "b.circle"), (.buttonX, "x.circle"), (.buttonY, "y.circle"), (.buttonMenu, "line.3.horizontal"), (.buttonLeftShoulder, "shield.fill"), (.buttonRightTrigger, "scope")] {
      let d = TCButtonDescriptor(); d.label = label; d.size = CGSize(width: 50, height: 50); d.contents = .buttonContents(forSystemImageNamed: name, size: d.size, shape: label == .buttonLeftShoulder ? .rect : .circle, controller: touch); touch.addButton(descriptor: d)
    }
    s.colliderShape = .leftSide; s.backgroundContents = .thumbstickStickBackgroundContents(size: CGSize(width: 110, height: 110), controller: touch); s.stickContents = .thumbstickStickContents(size: CGSize(width: 60, height: 60), controller: touch); touch.addThumbstick(descriptor: s)
    c.compositeLabel = .directionPad; c.size = CGSize(width: 120, height: 120); let arm = CGSize(width: 38, height: 38)
    c.upContents = .directionPadContents(label: .directionPad, size: arm, style: .pentagon, direction: .up, controller: touch); c.downContents = .directionPadContents(label: .directionPad, size: arm, style: .pentagon, direction: .down, controller: touch)
    c.leftContents = .directionPadContents(label: .directionPad, size: arm, style: .pentagon, direction: .left, controller: touch); c.rightContents = .directionPadContents(label: .directionPad, size: arm, style: .pentagon, direction: .right, controller: touch); touch.addDirectionPad(descriptor: c)
    touch.automaticallyLayoutControls(for: touch.controls.map(\.label)); let places = touch.buttons.map(\.position); same(Set(places.map { "\($0)" }).count, 7, "each has its own place"); check(places.allSatisfy { CGRect(x: 0, y: 0, width: 800, height: 400).insetBy(dx: 20, dy: 20).contains($0) }, "on the screen")
    draw(); check(pixel(Int(places[0].x) - 15, Int(places[0].y))[0] > 20, "a disc of our own")
    if let folder = ProcessInfo.processInfo.environment["PICTURES"] {
      var bytes = [UInt8](repeating: 0, count: 800 * 400 * 4); screen.getBytes(&bytes, bytesPerRow: 3200, from: MTLRegionMake2D(0, 0, 800, 400), mipmapLevel: 0); for i in stride(from: 0, to: bytes.count, by: 4) { bytes.swapAt(i, i + 2) }
      let c = CGContext(data: &bytes, width: 800, height: 400, bitsPerComponent: 8, bytesPerRow: 3200, space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!; try! UIImage(cgImage: c.makeImage()!).pngData()!.write(to: URL(fileURLWithPath: folder + "/touch.png"))
    }
    touch.disconnect(); check(!GCController.controllers().contains(pad), "gone")
    finish("TouchController")
  }
}
