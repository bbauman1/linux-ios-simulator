import Foundation
import SimLink
import SimRender
@_spi(Host) import SwiftUI

/// Runs an app live in the viewer: input comes from its socket, and frames, the accessibility
/// tree and "now idle" replies go back. The protocol is in viewer/PROTOCOL.md.
@MainActor final class LiveHost {
    private let makeRootView: () -> AnyView
    private let link: OpaquePointer
    private var host: ViewHost!, drawing: Drawing!, assets: AssetCatalog!
    private var size = CGSize.zero, scale: CGFloat = 3, isDark = false
    private let animator = Animator()
    private var pixels: [UInt8] = []
    private var needsRender = false, waitingForIdle: [Int64] = [], quietPasses = 0

    private struct Finger {
        let id: Int64, start: CGPoint, startTime: Double
        var last: CGPoint, lastTime: Double, velocity = CGSize.zero
        var isDragging = false, isDone = false
    }
    private var finger: Finger?
    private var momentum: (point: CGPoint, velocity: CGSize)?
    private var lastFrame = 0.0

    init(makeRootView: @escaping () -> AnyView) {
        self.makeRootView = makeRootView
        guard let link = simlink_connect(nil) else { print("Cannot connect to the viewer"); exit(1) }
        self.link = link
    }

    func run() {
        let bundle = Bundle.main
        let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ProcessInfo.processInfo.processName
        simlink_hello(link, name, bundle.bundleIdentifier ?? name)
        // Input wakes the run loop, which also serves timers and main actor tasks.
        let input = DispatchSource.makeReadSource(fileDescriptor: simlink_fd(link), queue: .main)
        input.setEventHandler {}
        input.resume()
        while true {
            pass()
            let wait = isBusy ? max(0, lastFrame + 1 / 60 - now()) : waitingForIdle.isEmpty ? 1 : 0
            _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: wait))
        }
    }
    private func now() -> Double { ProcessInfo.processInfo.systemUptime }
    /// Whether another frame is due without any new input. Endless animations count too.
    private var isBusy: Bool { needsRender || animator.isAnimating || momentum != nil || finger != nil }

    private func pass() {
        var event = simlink_event()
        while true {
            let result = simlink_next(link, &event)
            if result < 0 { exit(0) }
            if result == 0 { break }
            quietPasses = 0
            handle(event)
        }
        guard host != nil else { return }
        let time = now()
        guard time - lastFrame >= 1 / 60 || !waitingForIdle.isEmpty else { return }
        if let finger, !finger.isDone, !finger.isDragging, time - finger.startTime > 0.5 {
            // Held still: a long press. What follows is not a tap.
            self.finger!.isDone = host.longPress(at: finger.start)
        }
        glide(time)
        let wasAnimating = animator.isAnimating
        if needsRender || wasAnimating {
            quietPasses = 0
            if needsRender {
                needsRender = false
                let tree = host.render()
                animator.update(tree, animation: host.animation, at: time)
            }
            present(animator.frame(at: time))
        }
        lastFrame = time
        // Work that was queued on the main actor needs a turn of the run loop to show its effect.
        if !needsRender, momentum == nil, time >= animator.end { quietPasses += 1 } else { quietPasses = 0 }
        if quietPasses > 2 {
            for id in waitingForIdle { simlink_reply_ok(link, id) }
            waitingForIdle = []
        }
    }
    private func present(_ tree: RenderNode) {
        let gray = isDark ? 0.0 : 1.0
        let image = drawing.image(of: tree, size: size, scale: scale, background: SrColor(r: gray, g: gray, b: gray, a: 1))
        defer { sr_release(UnsafeMutableRawPointer(image)) }
        let width = Int(sr_image_pixel_width(image)), height = Int(sr_image_pixel_height(image))
        if pixels.count != width * height * 4 { pixels = [UInt8](repeating: 0, count: width * height * 4) }
        pixels.withUnsafeMutableBytes { buffer in
            _ = sr_image_read_rgba(image, buffer.baseAddress, Int64(width * 4), true)
            _ = simlink_send_frame(link, buffer.baseAddress, Int32(width), Int32(height), width * 4, SIMLINK_RGBA8)
        }
    }

    // MARK: Events

    private func handle(_ event: simlink_event) {
        let id = event.request_id
        guard host != nil || event.type == SIMLINK_CONFIGURE else {
            simlink_reply_error(link, id, "the app has not started")
            return
        }
        switch event.type {
        case SIMLINK_CONFIGURE: launch(event)
        case SIMLINK_TOUCH: touch(event)
        case SIMLINK_TEXT: type(String(cString: event.text), id)
        case SIMLINK_KEY:
            switch String(cString: event.text) {
            case "return": type("\n", id)
            case "delete": type("\u{8}", id)
            default: simlink_reply_error(link, id, "this key is not supported by SwiftUI yet")
            }
        case SIMLINK_TREE:
            let tree = host.accessibilityTree(label: ProcessInfo.processInfo.processName)
            if let data = try? JSONSerialization.data(withJSONObject: json(tree)) {
                simlink_reply_tree(link, id, String(decoding: data, as: UTF8.self))
            } else { simlink_reply_error(link, id, "cannot write the accessibility tree") }
        case SIMLINK_IDLE: waitingForIdle.append(id)
        case SIMLINK_APPEARANCE:
            setAppearance(isDark: event.dark != 0)
            simlink_reply_ok(link, id)
        default: simlink_reply_error(link, id, "not supported by SwiftUI yet")
        }
    }
    private func launch(_ event: simlink_event) {
        guard host == nil else { return }
        prepareProcess()
        size = CGSize(width: event.width, height: event.height)
        scale = CGFloat(event.scale)
        isDark = event.dark != 0
        let text = RenderTextEngine(scale: scale)
        loadAssets(text)
        SwiftUI.Color.lookUp = { [weak self] name, isDark in MainActor.assumeIsolated { self?.assets.color(name, isDark: isDark) } }
        let insets = EdgeInsets(top: event.safe_top, leading: 0, bottom: event.safe_bottom, trailing: 0)
        host = ViewHost(size: size, safeAreaInsets: insets, textEngine: text, environment: launchValues(isDark: isDark), imageSize: { [weak self] in self?.assets.size($0) },
                        symbolMetrics: { [scale] in Symbols.metrics($0, scale: scale) }, hasSymbol: Symbols.exists, rootView: makeRootView())
        host.onNeedsUpdate = { [weak self] in self?.needsRender = true }
        needsRender = true
    }
    private func loadAssets(_ text: RenderTextEngine) {
        assets = AssetCatalog(folder: ProcessInfo.processInfo.environment["SIM_ASSETS"].map { URL(fileURLWithPath: $0) }, scale: scale, isDark: isDark)
        drawing = Drawing(text: text, assets: assets)
    }
    private func setAppearance(isDark: Bool) {
        self.isDark = isDark
        loadAssets(drawing.text)
        host.updateEnvironment { $0.colorScheme = isDark ? .dark : .light }
        needsRender = true
    }
    private func type(_ text: String, _ id: Int64) {
        if host.type(text) { simlink_reply_ok(link, id) } else { simlink_reply_error(link, id, "no text field has focus") }
    }
    private func json(_ element: AccessibilityElement) -> [String: Any] {
        var result: [String: Any] = ["role": element.role, "frame": element.frame, "children": element.children.map(json)]
        result["label"] = element.label
        result["identifier"] = element.identifier
        result["value"] = element.value
        result["enabled"] = element.enabled
        result["activationPoint"] = element.activationPoint.map { [Double($0.x), Double($0.y)] }
        return result
    }

    // MARK: Gestures

    // A small stand-in until ViewHost recognizes gestures from raw touches itself.
    private func touch(_ event: simlink_event) {
        let point = CGPoint(x: event.x, y: event.y), time = event.time_ms / 1000
        if event.phase == SIMLINK_BEGAN {
            guard finger == nil else { return }
            finger = Finger(id: event.touch_id, start: point, startTime: now(), last: point, lastTime: time)
            // Touching a moving list stops it, and is not a tap.
            finger!.isDone = momentum != nil
            momentum = nil
            return
        }
        guard var current = finger, current.id == event.touch_id else { return }
        if event.phase == SIMLINK_MOVED {
            if hypot(point.x - current.start.x, point.y - current.start.y) > 10 { current.isDragging = true }
            let step = CGSize(width: point.x - current.last.x, height: point.y - current.last.y), elapsed = time - current.lastTime
            if current.isDragging { host.scroll(at: current.start, by: step) }
            if elapsed > 0 { current.velocity = CGSize(width: step.width / elapsed, height: step.height / elapsed) }
            (current.last, current.lastTime) = (point, time)
            finger = current
            return
        }
        finger = nil
        guard event.phase == SIMLINK_ENDED else { return }
        if !current.isDragging {
            if !current.isDone { host.tap(at: current.start) }
        } else if current.start.x - point.x > size.width / 2, abs(point.y - current.start.y) < 40, host.swipeToDelete(at: current.start) {
        } else if time - current.lastTime < 0.06, hypot(current.velocity.width, current.velocity.height) > 50 {
            momentum = (current.start, current.velocity)
        }
    }
    /// Scrolls on after a flick, slowing down at UIScrollView's documented normal rate of 0.998 per ms.
    private func glide(_ time: Double) {
        guard var current = momentum else { return }
        let elapsed = min(max(time - lastFrame, 0), 0.05), rate = pow(0.998, elapsed * 1000)
        host.scroll(at: current.point, by: CGSize(width: current.velocity.width * elapsed, height: current.velocity.height * elapsed))
        current.velocity = CGSize(width: current.velocity.width * rate, height: current.velocity.height * rate)
        momentum = hypot(current.velocity.width, current.velocity.height) < 10 ? nil : current
    }
}
