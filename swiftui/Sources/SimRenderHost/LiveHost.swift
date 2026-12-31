import Foundation
@_implementationOnly import SimLink
@_implementationOnly import SimRender
@_spi(Host) import SwiftUI

/// Runs on the engine's thread when a frame is drawn.
private func present(_ link: UnsafeMutableRawPointer?) {
    lastDrawn = ProcessInfo.processInfo.systemUptime
    _ = simlink_end_frame(OpaquePointer(link))
}
/// When the engine was done with the last frame. The main thread looks at it after waiting for that frame.
nonisolated(unsafe) private var lastDrawn = 0.0

/// With SIM_FRAME_TIMES set to a number, prints the same line as UIKit's host (SIMViewer.m) after every so many frames.
@MainActor private struct FrameTimes {
    private let every = min(max(ProcessInfo.processInfo.environment["SIM_FRAME_TIMES"].flatMap { Int($0) } ?? 0, 0), 1000)
    private var frames: [[Double]] = []
    var isOn: Bool { every > 0 }
    /// `send` is how long the app still waited for the frame before, and `draw` how long the engine took for that.
    mutating func add(layout: Double, draw: Double, send: Double) {
        frames.append([layout, draw, send, layout + send].map { $0 * 1000 })
        guard frames.count >= every else { return }
        let sorted = (0..<4).map { part in frames.map { $0[part] }.sorted() }, n = frames.count
        let values = sorted.map { $0[n / 2] } + [sorted[3][n * 95 / 100], sorted[3][n - 1]]
        fputs(String(format: "%d frames, ms: layout %.1f, draw %.1f, send %.1f, whole %.1f, 95%% %.1f, slowest %.1f\n", n, values[0], values[1], values[2], values[3], values[4], values[5]), stderr)
        frames = []
    }
}

/// "stop" ends an app with a signal. The app first goes to the background, as when someone leaves it, because many save their work then.
/// The signal comes through a pipe, which wakes the run loop. A second one ends an app that hangs.
private nonisolated(unsafe) var stopPipe: [Int32] = [-1, -1]

/// Runs an app live in the viewer: input comes from its socket, and frames, the accessibility
/// tree and "now idle" replies go back. The protocol is in viewer/PROTOCOL.md.
@MainActor final class LiveHost {
    private let makeRootView: () -> AnyView
    private let link: OpaquePointer
    private var host: ViewHost!, drawing: Drawing!, assets: AssetCatalog!
    private var size = CGSize.zero, scale: CGFloat = 3, isDark = false
    private let animator = Animator()
    private var hasStarted = false, needsRender = false, waitingForIdle: [Int64] = [], quietPasses = 0
    private var needsSettling = false
    /// The last frame, which the engine may still be drawing. The status bar looks at it before the next one.
    private var started: (pixels: UnsafeMutableRawPointer, bytesPerRow: Int, movedPictures: UInt64?)?
    /// How often in a row a frame was only drawn again for the status bar.
    private var redraws = 0
    /// When the animations of the last change end that isn't one of a loop, and whether a loop has changed something since.
    private var end = 0.0, loops = false
    private var statusBar: StatusBar!

    /// The finger that is down, and what to add to its times to get ours.
    private var finger: (id: Int64, clockOffset: Double)?
    private var place = CGPoint.zero
    /// The second finger of a pinch, and where both were when it came down.
    private var second: (id: Int64, place: CGPoint, start: CGSize, middle: CGPoint)?
    private var turn = 0.0  // of the second finger around the first, in radians
    private var lastFrame = 0.0
    private var frameTimes = FrameTimes(), startedAt = 0.0, lastDraw = 0.0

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
        var before = sigaction(), stop: DispatchSourceRead?
        if sigaction(SIGTERM, nil, &before) == 0, before.__sigaction_handler.sa_handler == nil, pipe(&stopPipe) == 0 {
            var action = sigaction()
            action.__sigaction_handler.sa_handler = { _ in var byte: UInt8 = 1; _ = write(stopPipe[1], &byte, 1) }
            action.sa_flags = Int32(bitPattern: UInt32(SA_RESETHAND)) | SA_RESTART
            sigaction(SIGTERM, &action, nil)
            stop = DispatchSource.makeReadSource(fileDescriptor: stopPipe[0], queue: .main)
            stop?.setEventHandler { MainActor.assumeIsolated { self.leave() } }
            stop?.resume()
        }
        defer { stop?.cancel() }
        var isInside = false
        while true {
            pass()
            if host != nil, let guest = AppHost.guest {
                AppHost.guest = nil
                AppHost.pump = { [unowned self] in
                    if isInside { return }
                    isInside = true
                    pass()
                    isInside = false
                }
                guest()
            }
            let wait = isBusy ? max(0, lastFrame + 1 / 60 - now()) : waitingForIdle.isEmpty ? 1 : quietPasses > 2 ? 0.02 : 0
            _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: wait))
        }
    }
    private func leave() {
        sr_drawing_wait()
        if host != nil {
            goToBackground()
            // Tasks that began just now may still save something.
            let end = now() + 0.2
            while now() < end { _ = RunLoop.main.run(mode: .default, before: Date(timeIntervalSinceNow: 0.02)); usleep(1000) }
            UserDefaults.standard.synchronize()
            // Suites of settings and the like, which the additions to Foundation write a little later than the app sets them.
            if let save = dlsym(nil, "sim_save_defaults") { unsafeBitCast(save, to: (@convention(c) () -> Void).self)() }
        }
        fflush(nil)
        _exit(0)
    }
    private func goToBackground() { host.enter(.inactive); host.enter(.background) }
    /// Whether Info.plist lists orientations for such a device, and only sideways ones.
    private func isLandscapeOnly(_ device: String) -> Bool {
        let info = Bundle.main.infoDictionary ?? [:], key = "UISupportedInterfaceOrientations"
        guard let all = (info["\(key)~\(device)"] ?? info[key]) as? [String], !all.isEmpty else { return false }
        return all.allSatisfy { $0.contains("Landscape") }
    }
    private func now() -> Double { ProcessInfo.processInfo.systemUptime }
    /// Whether another frame is due without any new input. Endless animations count too.
    private var isBusy: Bool { needsRender || needsSettling || started != nil || host?.needsUpdate == true || host?.isAdvancing == true || animator.isAnimating }

    private func pass() {
        var event = simlink_event()
        while true {
            let result = simlink_next(link, &event)
            if result < 0 { sr_drawing_wait(); exit(0) }
            if result == 0 { break }
            quietPasses = 0
            if event.request_id != 0 { sr_drawing_wait() }  // an answer comes after the frames before it
            handle(event)
        }
        guard host != nil else { return }
        let time = now()
        guard time - lastFrame >= 1 / 60 || !waitingForIdle.isEmpty && !isBusy else { return }
        host.advance(to: time)
        var tree: RenderNode?
        if needsRender || host.needsUpdate || animator.isAnimating {
            if needsRender || host.needsUpdate {
                needsRender = false
                let tree = host.render(at: time)
                // The app is in front once its first screen is there.
                if !hasStarted { hasStarted = true; host.enter(.active) }
                statusBar.update(host.statusBar)
                animator.update(tree, animation: host.animation, at: time)
                if host.isOnlyLooping { loops = true } else { (loops, end) = (false, animator.end) }
            }
            tree = animator.frame(at: time)
        }
        // The layout above went on while the last frame was drawn.
        let laidOut = now(), barChanged = finishFrame(), waited = now()
        if let tree {
            start(tree, isMoving: true)
            if frameTimes.isOn { frameTimes.add(layout: laidOut - time + now() - waited, draw: lastDraw, send: waited - laidOut) }
        } else if barChanged || needsSettling {
            // Pictures that moved were drawn near their places. Now that they rest, they get the exact ones.
            start(animator.frame(at: time), isMoving: false)
        }
        // Frames start 1/60 s apart, not that long after a late one. After a pause the count starts again.
        let due = lastFrame + 1 / 60
        lastFrame = due <= time && time < due + 1 / 60 ? due : time
        // Work that was queued on the main actor needs a turn of the run loop to show its effect.
        // Animations without an end draw in every pass.
        let hasDrawn = started == nil || animator.isAnimating && time >= end
        if hasDrawn, !needsRender, !needsSettling || animator.isAnimating, !host.needsUpdate || loops, !host.isAdvancing, time >= end { quietPasses += 1 } else { quietPasses = 0 }
        // Asked only while someone waits, since a map can take a while.
        if quietPasses > 2, waitingForIdle.isEmpty || simlink_app_waits_for() == nil {
            for id in waitingForIdle { simlink_reply_ok(link, id) }
            waitingForIdle = []
        }
    }
    /// Waits for the last frame and looks at it. True if the status bar has to change on what it shows.
    private func finishFrame() -> Bool {
        guard let last = started else { return false }
        sr_drawing_wait()
        started = nil
        lastDraw = max(lastDrawn - startedAt, 0)
        needsSettling = last.movedPictures.map { sr_moved_picture_count() != $0 } ?? false
        // If the bar itself ever made it change back and forth, that ends here.
        if redraws < 3, statusBar.changes(with: last.pixels, bytesPerRow: last.bytesPerRow, scale: scale) { redraws += 1; return true }
        redraws = 0
        return false
    }
    /// Starts drawing straight into the memory that the viewer reads.
    private func start(_ tree: RenderNode, isMoving: Bool) {
        needsSettling = false
        let gray = isDark ? 0.0 : 1.0, width = Int((size.width * scale).rounded()), height = Int((size.height * scale).rounded())
        guard let pixels = simlink_begin_frame(link, Int32(width), Int32(height)) else { return }
        started = (pixels, width * 4, isMoving ? sr_moved_picture_count() : nil)
        startedAt = now()
        drawing.start(tree, into: pixels, width: width, height: height, size: size, scale: scale, background: SrColor(r: gray, g: gray, b: gray, a: 1), over: statusBar.draw, done: present, user: UnsafeMutableRawPointer(link))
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
            let key = String(cString: event.text)
            if key == "keyboard" { host.showsKeyboard.toggle(); simlink_reply_ok(link, id); break }
            if key == "background" { goToBackground(); simlink_reply_ok(link, id); break }
            if key == "foreground" { host.enter(.inactive); host.enter(.active); simlink_reply_ok(link, id); break }
            if host.isEditingText { host.showsKeyboard = false }
            if host.pressKey(key) { simlink_reply_ok(link, id) } else { simlink_reply_error(link, id, "nothing on this screen uses this key") }
        case SIMLINK_TREE:
            let tree = host.accessibilityTree(label: ProcessInfo.processInfo.processName)
            if let data = try? JSONSerialization.data(withJSONObject: json(tree)) {
                simlink_reply_tree(link, id, String(decoding: data, as: UTF8.self))
            } else { simlink_reply_error(link, id, "cannot write the accessibility tree") }
        case SIMLINK_IDLE: waitingForIdle.append(id)
        case SIMLINK_TURN:
            let isLandscape = event.screen_width > event.screen_height
            guard event.by_app != 0 || allows(landscape: isLandscape, pad: Self.isPad(event)) else {
                simlink_reply_error(link, id, "this app only runs \(isLandscape ? "upright" : "sideways"), by UISupportedInterfaceOrientations in Info.plist")
                return
            }
            sr_drawing_wait()
            started = nil  // that one had the old size
            size = CGSize(width: event.width, height: event.height)
            host.size = size
            host.safeAreaInsets = insets(event)
            host.updateEnvironment { [size] in Self.setSizeClasses(&$0, size, onPad: Self.isPad(event), screen: event.screen_width) }
            statusBar = StatusBar(size: size, insets: insets(event), version: host.environment.systemVersion, isDark: isDark, hasWindowButtons: host.environment.hasWindowButtons)
            needsRender = true
            simlink_reply_ok(link, id)
        case SIMLINK_APPEARANCE:
            setAppearance(isDark: appLook(isDark: event.dark != 0))
            simlink_reply_ok(link, id)
        case SIMLINK_OPEN_URL:
            if let problem = ViewHost.takeLink(event.text.map { String(cString: $0) } ?? "") { simlink_reply_error(link, id, problem) } else { simlink_reply_ok(link, id) }
            needsRender = true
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
        Self.setSizeClasses(&values, size, onPad: Self.isPad(event), screen: event.screen_width)
        values.scenePhase = .inactive
        statusBar = StatusBar(size: size, insets: insets(event), version: values.systemVersion, isDark: isDark, hasWindowButtons: values.hasWindowButtons)
        host = ViewHost(size: size, safeAreaInsets: insets(event), textEngine: text, environment: values, imageSize: { [weak self] in self?.assets.size($0) },
                        symbolMetrics: { [scale] in Symbols.metrics($0, scale: scale) }, hasSymbol: Symbols.exists, rootView: makeRootView())
        host.playsAnimatedValues = true
        host.showsTypingBar = true
        // As in Apple's simulator and in our UIKit: until someone types on a hardware keyboard.
        host.showsKeyboard = ProcessInfo.processInfo.environment["SIM_HARDWARE_KEYBOARD"] != "1"
        needsRender = true
    }
    private func insets(_ event: simlink_event) -> EdgeInsets {
        EdgeInsets(top: event.safe_top, leading: event.safe_left, bottom: event.safe_bottom, trailing: event.safe_right)
    }
    private static func isPad(_ event: simlink_event) -> Bool { min(event.screen_width, event.screen_height) >= 700 }
    /// A window that is only a part of an iPad's screen is compact up to 639 points and regular from 678 on, by the table of
    /// sizes in Apple's Human Interface Guidelines.
    static func setSizeClasses(_ values: inout EnvironmentValues, _ size: CGSize, onPad isPad: Bool, screen: CGFloat = 0) {
        values.hasWindowButtons = isPad && values.systemVersion >= 26 && size.width < screen - 0.5
        let isWide = size.width > size.height
        values.horizontalSizeClass = isPad ? size.width >= 660 ? .regular : .compact : isWide && size.width > 900 ? .regular : .compact  // the largest iPhones are regular too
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
        statusBar?.isDark = isDark
        loadAssets(drawing.text)
        host.updateEnvironment { $0.colorScheme = isDark ? .dark : .light }
        needsRender = true
    }
    private func type(_ text: String, _ id: Int64) {
        if host.isEditingText { host.showsKeyboard = false }
        if host.type(text) { simlink_reply_ok(link, id) } else { simlink_reply_error(link, id, "no text field has focus") }
    }
    private func json(_ element: AccessibilityElement) -> [String: Any] {
        var result: [String: Any] = ["role": element.role, "frame": element.frame, "children": element.children.map(json)]
        result["label"] = element.label
        result["identifier"] = element.identifier
        result["value"] = element.value
        result["enabled"] = element.enabled
        result["activationPoint"] = element.activationPoint.map { [Double($0.x), Double($0.y)] }
        if let details = element.details {
            result["type"] = details.type
            result["placeholder"] = details.placeholder
            result["selected"] = details.selected
            result["focused"] = details.focused
            result["hittable"] = details.hittable
        }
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
