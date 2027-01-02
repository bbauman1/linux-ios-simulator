import Foundation
#if canImport(FoundationAdditions)
import FoundationAdditions
#else
private func simulatorLanguages(from available: [String], for wanted: [String]?) -> [String] { Bundle.preferredLocalizations(from: available, forPreferences: wanted) }
#endif
@_implementationOnly import SimRender
@_implementationOnly import SimSymbols
@_spi(Host) import SwiftUI

/// Plays one scenario of a test app's flow.json and saves its screenshots and accessibility
/// trees. Settings come from the environment, because the arguments belong to the app:
///   SIM_FLOW, SIM_SCENARIO (index), SIM_OUT, SIM_SCHEME (light or dark), SIM_ASSETS (an .xcassets
///   folder, for apps whose bundle has no compiled Assets.simassets),
///   SIM_DEVICE (iphone17, iphone16 or ipadpro11, with -landscape for held sideways), SIM_IOS (18 or 27: the look of bars and alerts), SIM_LABEL (app name)
/// With SIM_FRAME_TIMES set to a number, it times that many frames of scrolling instead.
/// With SIM_RECORD=60 and SIM_ANIMATION_TIMES=1, it prints how long the frames of each animation take instead of saving them.
/// Under the viewer, which sets SIMLINK_SOCKET, the app runs live instead. See LiveHost.swift.
@_cdecl("swiftui_sim_host_install")
public func installHost() {
    sr_fonts_prepare()
    MainActor.assumeIsolated { AppHost.run = { ProcessInfo.processInfo.environment["SIMLINK_SOCKET"] == nil ? FlowRunner(makeRootView: $0).run() : LiveHost(makeRootView: $0).run() } }
}

private struct Flow: Decodable {
    struct Scenario: Decodable { var args: [String]?, keyboard: Bool?; var steps: [Step] }
    struct Step: Decodable {
        var shot: String?, tap: String?, tapLabel: String?, tapAt: [Double]?, tapAt27: [Double]?, longPress: String?, swipe: [Double]?, drag: [Double]?, hold: [Double]?, pinch: [Double]?, lift: Bool?, swipeLeft: String?, type: String?, keys: String?, wait: Double?, relaunch: Bool?, copyFile: String?
    }
    var scenarios: [Scenario]
}

/// What iOS does before an app's own code runs.
@MainActor func prepareProcess() {
    // Apps expect these folders to exist, as they do in an iOS app container.
    if let home = ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"] {
        for folder in ["Documents", "Library/Caches", "tmp"] { try? FileManager.default.createDirectory(atPath: home + "/" + folder, withIntermediateDirectories: true) }
    }
    // `-key value` arguments act as user defaults.
    let arguments = CommandLine.arguments
    for (key, value) in zip(arguments, arguments.dropFirst()) where key.hasPrefix("-") {
        UserDefaults.standard.register(defaults: [String(key.dropFirst()): value])
    }
}
/// An app can ask for one look in its Info.plist, whatever the system uses.
func appLook(isDark: Bool) -> Bool {
    switch Bundle.main.object(forInfoDictionaryKey: "UIUserInterfaceStyle") as? String {
    case "Dark": true
    case "Light": false
    default: isDark
    }
}
@MainActor func launchValues(isDark: Bool) -> EnvironmentValues {
    var values = EnvironmentValues()
    values.colorScheme = isDark ? .dark : .light
    if let version = ProcessInfo.processInfo.environment["SIM_IOS"].flatMap({ Int($0) }) { values.systemVersion = version }
    // Before the first icon is looked up: their heights and fills depend on it.
    sim_symbols_set_ios_version(Int32(values.systemVersion))
    if let category = UserDefaults.standard.string(forKey: "UIPreferredContentSizeCategoryName") {
        let names = ["XS", "S", "M", "L", "XL", "XXL", "XXXL", "AccessibilityM", "AccessibilityL", "AccessibilityXL", "AccessibilityXXL", "AccessibilityXXXL"]
        if let index = names.firstIndex(of: String(category.dropFirst("UICTContentSizeCategory".count))) { values.dynamicTypeSize = DynamicTypeSize.allCases[index] }
    }
    if isRightToLeft() { values.layoutDirection = .rightToLeft }
    return values
}
/// Whether the app runs mirrored: in a right-to-left language that it is translated to, or because a scheme asks for it.
private func isRightToLeft() -> Bool {
    let defaults = UserDefaults.standard
    if defaults.bool(forKey: "AppleTextDirection"), defaults.bool(forKey: "NSForceRightToLeftWritingDirection") { return true }
    guard let wanted = defaults.stringArray(forKey: "AppleLanguages") ?? defaults.string(forKey: "AppleLanguages").map({ [$0.trimmingCharacters(in: CharacterSet(charactersIn: "() \""))] }),
          let language = simulatorLanguages(from: Bundle.main.localizations, for: wanted).first else { return false }
    return ["ar", "he", "fa", "ur", "ug", "yi", "ps", "sd", "ckb", "dv"].contains(language.split(separator: "-").first.map(String.init) ?? language)
}

@MainActor private final class FlowRunner {
    let makeRootView: () -> AnyView
    let environment = ProcessInfo.processInfo.environment
    let isDark: Bool, size: CGSize, insets: EdgeInsets, scale: CGFloat
    let text: RenderTextEngine, assets: AssetCatalog, drawing: Drawing
    var host: ViewHost!, statusBar: StatusBar!
    var failures = 0, held: CGPoint?
    var animator = Animator(), frames = 0, lastStep = ""
    static var recordingClock = 0.0
    var clock: Double { get { Self.recordingClock } set { Self.recordingClock = newValue } }

    init(makeRootView: @escaping () -> AnyView) {
        self.makeRootView = makeRootView
        isDark = appLook(isDark: environment["SIM_SCHEME"] == "dark")
        let device = environment["SIM_DEVICE"] ?? ""
        scale = device.hasPrefix("ipad") ? 2 : 3
        if device.hasPrefix("ipadpro11") {
            (size, insets) = (device.hasSuffix("-landscape") ? CGSize(width: 1210, height: 834) : CGSize(width: 834, height: 1210), environment["SIM_IOS"].flatMap { Int($0) } ?? 27 >= 26 ? EdgeInsets(top: 32, leading: 0, bottom: 20, trailing: 0) : EdgeInsets(top: 24, leading: 0, bottom: 25, trailing: 0))
        } else if device == "iphone16-landscape" {
            (size, insets) = (CGSize(width: 852, height: 393), EdgeInsets(top: 0, leading: 59, bottom: 21, trailing: 59))
        } else if device == "iphone17-landscape" {
            (size, insets) = (CGSize(width: 874, height: 402), EdgeInsets(top: 0, leading: 62, bottom: 20, trailing: 62))
        } else if device == "iphone16" {
            (size, insets) = (CGSize(width: 393, height: 852), EdgeInsets(top: 59, leading: 0, bottom: 34, trailing: 0))
        } else {
            (size, insets) = (CGSize(width: 402, height: 874), EdgeInsets(top: 62, leading: 0, bottom: 34, trailing: 0))
        }
        text = RenderTextEngine(scale: scale)
        AssetCatalog.isOnPad = device.hasPrefix("ipad")
        assets = AssetCatalog(folder: environment["SIM_ASSETS"].map { URL(fileURLWithPath: $0) }, scale: scale, isDark: isDark)
        SwiftUI.Color.lookUp = { [assets] name, isDark in MainActor.assumeIsolated { assets.color(name, isDark: isDark) } }
        drawing = Drawing(text: text, assets: assets)
    }

    private var isRecording: Bool { environment["SIM_RECORD"] != nil }
    func run() {
        prepareProcess()
        if isRecording { MediaClock.now = { MainActor.assumeIsolated { FlowRunner.recordingClock } } }
        launch()
        if let count = environment["SIM_FRAME_TIMES"].flatMap({ Int($0) }) { timeFrames(count) }
        let steps: [Flow.Step]
        var hasKeyboard = false
        if let path = environment["SIM_FLOW"], let data = FileManager.default.contents(atPath: path) {
            do {
                let scenarios = try JSONDecoder().decode(Flow.self, from: data).scenarios
                let scenario = scenarios[Int(environment["SIM_SCENARIO"] ?? "0") ?? 0]
                (steps, hasKeyboard) = (scenario.steps, scenario.keyboard ?? false)
            } catch { print("Cannot read \(path): \(error)"); exit(2) }
        } else {
            steps = [Flow.Step(shot: "initial")]
        }
        // A script that uses the keyboard on the screen has it from the start.
        host.showsTypingBar = true
        host.showsKeyboard = hasKeyboard || steps.contains { $0.keys != nil }
        for step in steps { perform(step) }
        exit(failures == 0 ? 0 : 1)
    }
    private func launch() {
        host?.close()
        animator = Animator()
        var values = launchValues(isDark: isDark)
        LiveHost.setSizeClasses(&values, size, onPad: min(size.width, size.height) >= 700)
        values.scenePhase = .inactive
        statusBar = StatusBar(size: size, insets: insets, version: values.systemVersion, isDark: isDark)
        host = ViewHost(size: size, safeAreaInsets: insets, textEngine: text, environment: values, imageSize: { [assets] in assets.size($0) }, 
                        symbolMetrics: { [scale] in Symbols.metrics($0, scale: scale) }, hasSymbol: Symbols.exists, rootView: makeRootView())
        host.playsAnimatedValues = isRecording
        _ = host.render()
        host.entersActiveNext()
        settle(0.2)
    }
    /// Scrolls the middle of the screen up and down and prints how long each part of a frame takes, as the live host does them.
    private func timeFrames(_ count: Int) -> Never {
        var times: [(String, [Double])] = [("views and layout", []), ("drawing", [])], total: [Double] = []
        var pixels = [UInt8](repeating: 0, count: Int(size.width * scale) * Int(size.height * scale) * 4)
        host.playsAnimatedValues = true
        for frame in 0..<count + 10 {
            var marks = [ProcessInfo.processInfo.systemUptime]
            func mark() { marks.append(ProcessInfo.processInfo.systemUptime) }
            let time = marks[0]
            check(host.scroll(at: CGPoint(x: size.width / 2, y: size.height * 0.6), by: CGSize(width: 0, height: frame / 40 % 2 == 0 ? -7 : 7)), "scroll")
            host.advance(to: time)
            animator.update(host.render(at: time), animation: host.animation, at: time)
            let tree = animator.frame(at: time)
            mark()
            // Into memory, as LiveHost does for a running app.
            pixels.withUnsafeMutableBytes { drawing.draw(tree, into: $0.baseAddress!, width: Int(size.width * scale), height: Int(size.height * scale), size: size, scale: scale, background: SrColor(r: 1, g: 1, b: 1, a: 1), over: statusBar.draw) }
            mark()
            if frame < 10 { continue }
            for part in 0..<2 { times[part].1.append((marks[part + 1] - marks[part]) * 1000) }
            total.append((marks[2] - marks[0]) * 1000)
        }
        for (name, values) in times + [("whole frame", total)] {
            let sorted = values.sorted()
            print(name.padding(toLength: 18, withPad: " ", startingAt: 0), String(format: "median %6.2f ms, 95%% within %6.2f ms", sorted[count / 2], sorted[count * 95 / 100]))
        }
        exit(failures == 0 ? 0 : 1)
    }
    private func check(_ done: Bool, _ what: String) {
        if !done { print("FAILED \(what)"); failures += 1 }
    }
    private var touchTime: Double { isRecording ? clock : ProcessInfo.processInfo.systemUptime }
    /// The step on the other side of the screen, for `SIM_MIRROR`: scripts are written for left-to-right layouts.
    private func mirrored(_ step: Flow.Step) -> Flow.Step {
        func turn(_ p: [Double]?) -> [Double]? { p.map { $0.enumerated().map { $0.offset % 2 == 0 ? size.width - $0.element : $0.element } } }
        var step = step
        (step.tapAt, step.swipe, step.drag, step.hold) = (turn(step.tapAt), turn(step.swipe), turn(step.drag), turn(step.hold))
        return step
    }
    private func perform(_ step: Flow.Step) {
        var step = step
        // With the look of iOS 27 the place may be another one, or none.
        if let place = step.tapAt27, environment["SIM_IOS"].flatMap({ Int($0) }) ?? 18 >= 27 { step.tapAt = place.count == 2 ? place : nil }
        if environment["SIM_MIRROR"] != nil { step = mirrored(step) }
        lastStep = step.tap ?? step.tapLabel ?? step.longPress ?? step.shot ?? "gesture"
        if let name = step.shot { save(name) }
        if let id = step.tap { check(host.tap(host.element(identifier: id)), "tap \(id)") }
        if let label = step.tapLabel { check(host.tap(host.control(label: label)), "tapLabel \(label)") }
        if let id = step.longPress { check(host.longPress(host.element(identifier: id)), "longPress \(id)") }
        if let p = step.tapAt { check(host.tap(at: CGPoint(x: p[0], y: p[1])), "tapAt \(p)") }
        if let s = step.swipe, !host.scroll(at: CGPoint(x: s[0], y: s[1]), by: CGSize(width: s[2] - s[0], height: s[3] - s[1]), isFlick: true) {
            step.drag = s  // for what follows a finger without scrolling
        }
        if let d = step.drag {
            // A slow drag that rests before it lets go, so nothing coasts.
            let now = ProcessInfo.processInfo.systemUptime, a = CGPoint(x: d[0], y: d[1]), b = CGPoint(x: d[2], y: d[3])
            host.touchBegan(at: a, time: now)
            for i in 1...20 { let f = Double(i) / 20; host.touchMoved(at: CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f), time: now + f / 2) }
            host.touchMoved(at: b, time: now + 0.8)
            host.touchEnded(at: b, time: now + 0.8)
            host.advance(to: now + 0.8)
        }
        // Two fingers around a point: x, y, how far they spread, and how many degrees they turn.
        if let p = step.pinch, p.count >= 3 {
            let now = touchTime
            host.pinchBegan(at: CGPoint(x: p[0], y: p[1]), time: now)
            for i in 1...10 { let f = Double(i) / 10; host.pinchChanged(scale: 1 + (p[2] - 1) * f, rotation: .degrees((p.count > 3 ? p[3] : 0) * f), time: now + f / 2) }
            host.pinchEnded(time: now + 0.5)
        }
        // A finger that comes down or moves to a point and stays there, until `lift`.
        if let p = step.hold {
            let point = CGPoint(x: p[0], y: p[1]), now = touchTime
            if held == nil { host.touchBegan(at: point, time: now) } else { host.touchMoved(at: point, time: now) }
            held = point
        }
        if step.lift == true, let point = held { host.touchEnded(at: point, time: touchTime); held = nil }
        if let id = step.swipeLeft {
            let frame = host.element(identifier: id)?.frame
            if environment["SIM_MIRROR"] != nil, let frame { return perform(Flow.Step(drag: [frame[0] + frame[2] - 30, frame[1] + frame[3] / 2, frame[0] + 10, frame[1] + frame[3] / 2], wait: step.wait)) }
            check(frame.map { host.swipeToDelete(at: CGPoint(x: $0[0] + $0[2] / 2, y: $0[1] + $0[3] / 2)) } ?? false, "swipeLeft \(id)")
        }
        if let string = step.type { host.showsKeyboard = false; check(host.type(string), "type \(string)") }
        // Taps on the keyboard on the screen.
        if let string = step.keys { host.showsKeyboard = true; check(host.type(string, capitalizes: false), "keys \(string)") }
        if step.relaunch == true { launch() }
        // Files that an app wrote about itself. Screenshot runs cut waits short, so they may have none.
        if let name = step.copyFile, let home = environment["CFFIXED_USER_HOME"], isRecording {
            let target = (environment["SIM_OUT"] ?? ".") + "/" + name
            try? FileManager.default.removeItem(atPath: target)
            check((try? FileManager.default.copyItem(atPath: home + "/Documents/" + name, toPath: target)) != nil, "copyFile \(name)")
        }
        // Lets tasks and timers run. Screenshots show the final state without playing animations,
        // so scripted waits can be shorter.
        settle(isRecording ? step.wait ?? 0 : min(step.wait ?? 0, 0.3))
        // The bars of scroll views have faded after 0.65 seconds.
        if !isRecording, step.wait ?? 0 > 0.65 { host.hideScrollBars() }
    }
    private func settle(_ seconds: TimeInterval) {
        if !isRecording { host.render() }
        record()
        RunLoop.main.run(until: Date(timeIntervalSinceNow: seconds))
        if !isRecording { host.render() }
        record()
    }
    /// With `SIM_RECORD` set to a number of frames per second, plays what just changed on a clock of
    /// its own and saves every frame, so that recordings do not depend on the machine's speed.
    private func record() {
        guard let rate = environment["SIM_RECORD"].flatMap(Double.init), rate > 0 else { return }
        func update() { animator.update(host.render(at: clock), animation: host.animation, at: clock) }
        update()
        // Endless animations are cut off after one second.
        let start = clock, timing = environment["SIM_ANIMATION_TIMES"] != nil
        var times: [Double] = [], layout: [Double] = []
        while animator.isAnimating || host.isAdvancing, clock < max(animator.end, start + (animator.isAnimating ? 1 : 0), host.isAdvancing ? start + 5 : 0) {
            let began = ProcessInfo.processInfo.systemUptime
            clock += 1 / rate
            host.advance(to: clock)
            if host.needsUpdate { update() }
            frames += 1
            if timing {
                layout.append((ProcessInfo.processInfo.systemUptime - began) * 1000)
                sr_release(UnsafeMutableRawPointer(drawing.image(of: animator.frame(at: clock), size: size, scale: scale, background: SrColor(r: 1, g: 1, b: 1, a: 1), over: statusBar.draw)))
                times.append((ProcessInfo.processInfo.systemUptime - began) * 1000)
                continue
            }
            write(animator.frame(at: clock), to: String(format: "frame-%@-%05d", environment["SIM_SCENARIO"] ?? "0", frames))
        }
        if times.count > 5 {
            let sorted = times.sorted(), views = layout.sorted()[layout.count / 2]
            print(lastStep.padding(toLength: 34, withPad: " ", startingAt: 0), String(format: "%3d frames, median %6.2f ms, 95%% within %6.2f ms, views and layout %6.2f ms", times.count, sorted[times.count / 2], sorted[times.count * 95 / 100], views))
        }
    }
    private func save(_ name: String) {
        let folder = URL(fileURLWithPath: environment["SIM_OUT"] ?? ".")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let base = folder.appendingPathComponent("\(name)-\(ProcessInfo.processInfo.environment["SIM_SCHEME"] == "dark" ? "dark" : "light")")
        write(host.render(), to: base.lastPathComponent)
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        do {
            try encoder.encode(host.accessibilityTree(label: environment["SIM_LABEL"])).write(to: base.appendingPathExtension("json"))
        } catch { check(false, "save \(name): \(error)") }
    }
    private func write(_ tree: RenderNode, to name: String) {
        let folder = URL(fileURLWithPath: environment["SIM_OUT"] ?? ".")
        try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let gray = isDark ? 0.0 : 1.0
        statusBar.update(host.statusBar)
        func draw() -> OpaquePointer { drawing.image(of: tree, size: size, scale: scale, background: SrColor(r: gray, g: gray, b: gray, a: 1), over: statusBar.draw) }
        var image = draw()
        let row = Int(sr_image_pixel_width(image)) * 4
        var pixels = [UInt8](repeating: 0, count: row * Int(sr_image_pixel_height(image)))
        if pixels.withUnsafeMutableBytes({ _ = sr_image_read_rgba(image, $0.baseAddress, Int64(row), true); return statusBar.changes(with: $0.baseAddress!, bytesPerRow: row, scale: scale) }) {
            sr_release(UnsafeMutableRawPointer(image))
            image = draw()
        }
        defer { sr_release(UnsafeMutableRawPointer(image)) }
        var png = Data()
        withUnsafeMutablePointer(to: &png) {
            _ = sr_image_encode(image, -1, { $0!.assumingMemoryBound(to: Data.self).pointee.append($1!.assumingMemoryBound(to: UInt8.self), count: $2) }, $0)
        }
        do { try png.write(to: folder.appendingPathComponent(name + ".png")) } catch { check(false, "save \(name): \(error)") }
    }
}
