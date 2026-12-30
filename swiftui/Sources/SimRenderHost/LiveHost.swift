import Foundation
@_implementationOnly import SimLink
@_implementationOnly import SimRender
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
    private var needsSettling = false
    private var statusBar: StatusBar!

    /// The finger that is down, and what to add to its times to get ours.
    private var finger: (id: Int64, clockOffset: Double)?
    private var place = CGPoint.zero
    /// The second finger of a pinch, and where both were when it came down.
    private var second: (id: Int64, place: CGPoint, start: CGSize, middle: CGPoint)?
    private var turn = 0.0  // of the second finger around the first, in radians
    private var lastFrame = 0.0

    init(makeRootView: @escaping () -> AnyView) {
        self.makeRootView = makeRootView
        guard let link = simlink_connect(nil) else { print("Cannot connect to the viewer"); exit(1) }
        self.link = link
    }

    func run() {
        let bundle = Bundle.main
        let name = bundle.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? bundle.object(forInfoDictionaryKey: "CFBundleName") as? String ?? ProcessInfo.processInfo.processName
        simlink_hello(link, name, bundle.bundleIdentifier ?? name, Int32((isLandscapeOnly("iphone") ? SIMLINK_LANDSCAPE_PHONE : 0) | (isLandscapeOnly("ipad") ? SIMLINK_LANDSCAPE_PAD : 0)))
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
    /// Whether Info.plist lists orientations for such a device, and only sideways ones.
    private func isLandscapeOnly(_ device: String) -> Bool {
        let info = Bundle.main.infoDictionary ?? [:], key = "UISupportedInterfaceOrientations"
        guard let all = (info["\(key)~\(device)"] ?? info[key]) as? [String], !all.isEmpty else { return false }
        return all.allSatisfy { $0.contains("Landscape") }
    }
    private func now() -> Double { ProcessInfo.processInfo.systemUptime }
    /// Whether another frame is due without any new input. Endless animations count too.
    private var isBusy: Bool { needsRender || needsSettling || host?.needsUpdate == true || host?.isAdvancing == true || animator.isAnimating }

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
        guard time - lastFrame >= 1 / 60 || !waitingForIdle.isEmpty && !isBusy else { return }
        host.advance(to: time)
        if needsRender || host.needsUpdate || animator.isAnimating {
            if needsRender || host.needsUpdate {
                needsRender = false
                let tree = host.render(at: time)
                statusBar.update(host.statusBar)
                animator.update(tree, animation: host.animation, at: time)
            }
            let moved = sr_moved_picture_count()
            present(animator.frame(at: time))
            needsSettling = sr_moved_picture_count() != moved
        } else if needsSettling {
            // Pictures that moved were drawn near their places. Now that they rest, they get the exact ones.
            needsSettling = false
            present(animator.frame(at: time))
        }
        // Frames start 1/60 s apart, not that long after a late one. After a pause the count starts again.
        let due = lastFrame + 1 / 60
        lastFrame = due <= time && time < due + 1 / 60 ? due : time
        // Work that was queued on the main actor needs a turn of the run loop to show its effect.
        if !needsRender, !needsSettling, !host.needsUpdate, !host.isAdvancing, time >= animator.end { quietPasses += 1 } else { quietPasses = 0 }
        if quietPasses > 2 {
            for id in waitingForIdle { simlink_reply_ok(link, id) }
            waitingForIdle = []
        }
    }
    private func present(_ tree: RenderNode) {
        let gray = isDark ? 0.0 : 1.0
        let image = drawing.image(of: tree, size: size, scale: scale, background: SrColor(r: gray, g: gray, b: gray, a: 1), over: statusBar.draw)
        defer { sr_release(UnsafeMutableRawPointer(image)) }
        let width = Int(sr_image_pixel_width(image)), height = Int(sr_image_pixel_height(image))
        if pixels.count != width * height * 4 { pixels = [UInt8](repeating: 0, count: width * height * 4) }
        pixels.withUnsafeMutableBytes { buffer in
            _ = sr_image_read_rgba(image, buffer.baseAddress, Int64(width * 4), true)
            if statusBar.changes(with: buffer.baseAddress!, bytesPerRow: width * 4, scale: scale) {
                let image = drawing.image(of: tree, size: size, scale: scale, background: SrColor(r: gray, g: gray, b: gray, a: 1), over: statusBar.draw)
                _ = sr_image_read_rgba(image, buffer.baseAddress, Int64(width * 4), true)
                sr_release(UnsafeMutableRawPointer(image))
            }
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
            case "left", "right":
                if host.moveCaret(by: String(cString: event.text) == "left" ? -1 : 1) { simlink_reply_ok(link, id) } else { simlink_reply_error(link, id, "no text field has focus") }
            default: simlink_reply_error(link, id, "this key is not supported by SwiftUI yet")
            }
        case SIMLINK_TREE:
            let tree = host.accessibilityTree(label: ProcessInfo.processInfo.processName)
            if let data = try? JSONSerialization.data(withJSONObject: json(tree)) {
                simlink_reply_tree(link, id, String(decoding: data, as: UTF8.self))
            } else { simlink_reply_error(link, id, "cannot write the accessibility tree") }
        case SIMLINK_IDLE: waitingForIdle.append(id)
        case SIMLINK_TURN:
            let isLandscape = event.width > event.height
            guard event.by_app != 0 || allows(landscape: isLandscape, pad: min(event.width, event.height) >= 700) else {
                simlink_reply_error(link, id, "this app only runs \(isLandscape ? "upright" : "sideways"), by UISupportedInterfaceOrientations in Info.plist")
                return
            }
            size = CGSize(width: event.width, height: event.height)
            host.size = size
            host.safeAreaInsets = insets(event)
            host.updateEnvironment { [size] in Self.setSizeClasses(&$0, size) }
            statusBar = StatusBar(size: size, safeTop: event.safe_top, version: host.environment.systemVersion, isDark: isDark)
            needsRender = true
            simlink_reply_ok(link, id)
        case SIMLINK_APPEARANCE:
            setAppearance(isDark: appLook(isDark: event.dark != 0))
            simlink_reply_ok(link, id)
        default:
            var event = event
            if simlink_serve(link, &event) == 0 { simlink_reply_error(link, id, "not supported by SwiftUI yet") }
        }
    }
    private func launch(_ event: simlink_event) {
        guard host == nil else { return }
        prepareProcess()
        size = CGSize(width: event.width, height: event.height)
        scale = CGFloat(event.scale)
        isDark = appLook(isDark: event.dark != 0)
        let text = RenderTextEngine(scale: scale)
        loadAssets(text)
        SwiftUI.Color.lookUp = { [weak self] name, isDark in MainActor.assumeIsolated { self?.assets.color(name, isDark: isDark) } }
        var values = launchValues(isDark: isDark)
        Self.setSizeClasses(&values, size)
        statusBar = StatusBar(size: size, safeTop: event.safe_top, version: values.systemVersion, isDark: isDark)
        host = ViewHost(size: size, safeAreaInsets: insets(event), textEngine: text, environment: values, imageSize: { [weak self] in self?.assets.size($0) },
                        symbolMetrics: { [scale] in Symbols.metrics($0, scale: scale) }, hasSymbol: Symbols.exists, rootView: makeRootView())
        host.playsAnimatedValues = true
        host.showsKeyboard = ProcessInfo.processInfo.environment["SIM_KEYBOARD"] == "1"
        needsRender = true
    }
    private func insets(_ event: simlink_event) -> EdgeInsets {
        EdgeInsets(top: event.safe_top, leading: event.safe_left, bottom: event.safe_bottom, trailing: event.safe_right)
    }
    private static func setSizeClasses(_ values: inout EnvironmentValues, _ size: CGSize) {
        let isPad = min(size.width, size.height) >= 700, isWide = size.width > size.height
        values.horizontalSizeClass = isPad || isWide && size.width > 900 ? .regular : .compact  // the largest iPhones are regular too
        values.verticalSizeClass = isWide && !isPad ? .compact : .regular
    }
    /// Whether Info.plist lists that orientation. Without a list, an app runs upright.
    private func allows(landscape: Bool, pad: Bool) -> Bool {
        let info = Bundle.main.infoDictionary ?? [:], key = "UISupportedInterfaceOrientations"
        let all = (info["\(key)~\(pad ? "ipad" : "iphone")"] ?? info[key]) as? [String] ?? []
        return all.isEmpty ? !landscape : all.contains { $0.contains("Landscape") == landscape }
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

    /// Touch times come from the viewer's clock. They are what velocity is worked out from, so the
    /// distance between them must stay as it is: one offset serves the whole touch.
    private func touch(_ event: simlink_event) {
        let point = CGPoint(x: event.x, y: event.y), sent = event.time_ms / 1000
        if event.phase == SIMLINK_BEGAN {
            if finger != nil, second == nil {
                turn = 0
                let middle = CGPoint(x: (point.x + place.x) / 2, y: (point.y + place.y) / 2)
                second = (event.touch_id, point, CGSize(width: point.x - place.x, height: point.y - place.y), middle)
                host.pinchBegan(at: middle, time: now())
                return
            }
            guard finger == nil else { return }
            place = point
            finger = (event.touch_id, now() - sent)
            host.touchBegan(at: point, time: now())
            return
        }
        guard let finger else { return }
        let time = sent + finger.clockOffset
        if let pinch = second {
            guard event.touch_id == finger.id || event.touch_id == pinch.id else { return }
            if event.touch_id == finger.id { place = point } else { second!.place = point }
            if event.phase == SIMLINK_MOVED {
                let start = pinch.start, line = CGSize(width: second!.place.x - place.x, height: second!.place.y - place.y)
                // atan2 starts again after half a turn, so the angle goes on from the last one.
                let angle = atan2(start.width * line.height - start.height * line.width, start.width * line.width + start.height * line.height)
                turn += (angle - turn).remainder(dividingBy: 2 * .pi)
                host.pinchChanged(scale: hypot(line.width, line.height) / max(hypot(start.width, start.height), 1), rotation: .radians(turn),
                                  moved: CGSize(width: (second!.place.x + place.x) / 2 - pinch.middle.x, height: (second!.place.y + place.y) / 2 - pinch.middle.y), time: time)
            } else {  // the other finger does nothing more, until it comes down again
                host.pinchEnded(time: time)
                self.finger = nil
                second = nil
            }
            return
        }
        guard finger.id == event.touch_id else { return }
        place = point
        switch event.phase {
        case SIMLINK_MOVED: host.touchMoved(at: point, time: time)
        case SIMLINK_ENDED: host.touchEnded(at: point, time: time)
        default: host.touchCancelled()
        }
        if event.phase != SIMLINK_MOVED { self.finger = nil }
    }
}
