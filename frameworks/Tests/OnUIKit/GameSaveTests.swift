import GameSave
import UIKit

// Saved games that two devices share. Each device is this program with a home of its own, and both have the same SIM_ICLOUD.
@main struct GameSaveTests {
  nonisolated static func start(_ step: String, _ home: URL, _ cloud: URL?) -> [String] {
    let one = Process(), out = Pipe(); one.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); one.standardOutput = out
    try! FileManager.default.createDirectory(at: home, withIntermediateDirectories: true)
    one.environment = ProcessInfo.processInfo.environment.merging(["STEP": step, "HOME": home.path, "CFFIXED_USER_HOME": home.path, "SIM_ICLOUD": cloud?.path ?? "0"]) { $1 }
    try! one.run(); DispatchQueue.global().asyncAfter(deadline: .now() + 20) { if one.isRunning { one.terminate() } }; let data = out.fileHandleForReading.readDataToEndOfFile(); one.waitUntilExit()
    return String(decoding: data, as: UTF8.self).split(separator: "\n").map(String.init).filter { $0.hasPrefix("> ") }.map { String($0.dropFirst(2)) }
  }
  @MainActor static func play(_ step: String) async {
    func say(_ text: String) { print("> " + text) }
    func read(_ url: URL) -> String { (try? String(contentsOf: url.appendingPathComponent("game/level"), encoding: .utf8)) ?? "nothing" }
    func write(_ url: URL, _ text: String) { try! FileManager.default.createDirectory(at: url.appendingPathComponent("game"), withIntermediateDirectories: true); try! text.write(to: url.appendingPathComponent("game/level"), atomically: true, encoding: .utf8) }
    if step == "objc" {
      let folder = GSSyncedDirectory.open(forContainerIdentifier: "iCloud.com.example.game"); await folder.finishSyncing()
      say("\(folder.directoryState.state) \(folder.directoryState.url.map(read) ?? "")"); folder.close(); say("\(folder.directoryState.state)"); return
    }
    let folder = GameSaveSyncedDirectory.openDirectory(containerIdentifier: "iCloud.com.example.game")
    if step == "ask" {
      let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844)); window.rootViewController = UIViewController(); window.makeKeyAndVisible()
      let wait = Task { await folder.finishSyncing(statusDisplay: window) }
      var alert: UIAlertController?
      let clock = unsafeBitCast(dlsym(nil, "SIMHostAdvance")!, to: (@convention(c) (Double) -> Void).self)
      for _ in 0..<100 where alert == nil { try? await Task.sleep(for: .milliseconds(20)); alert = window.rootViewController?.presentedViewController as? UIAlertController }
      say("\(alert?.title ?? "no question") \(alert?.actions.count ?? 0)")
      if let alert {  // a finger on the second answer
        try? await Task.sleep(for: .milliseconds(600)); window.layoutIfNeeded()
        for _ in 0..<60 { clock(1.0 / 60) }
        func labels(_ view: UIView) -> [UILabel] { (view as? UILabel).map { [$0] } ?? view.subviews.flatMap(labels) }
        typealias Touch = @convention(c) (Int, Int, Double, Double) -> Void
        let touch = unsafeBitCast(dlsym(nil, "SIMHostTouch")!, to: Touch.self), label = labels(alert.view).last { $0.text == alert.actions.last!.title }!, at = label.convert(CGPoint(x: label.bounds.midX, y: label.bounds.midY), to: nil)
        touch(0, 1, Double(at.x), Double(at.y)); clock(0.1); touch(3, 1, Double(at.x), Double(at.y))
      }
      for _ in 0..<60 { clock(1.0 / 60); try? await Task.sleep(for: .milliseconds(5)) }
      await wait.value
    } else { await folder.finishSyncing() }
    switch folder.state {
    case .ready(let url): say("ready \(read(url))"); if step != "look", step != "ask" { write(url, step) }
      if step == "slow" { tell(start("fast", URL(fileURLWithPath: NSHomeDirectory()).deletingLastPathComponent().appendingPathComponent("b"), URL(fileURLWithPath: ProcessInfo.processInfo.environment["SIM_ICLOUD"]!))) }
      if step == "two" { let sent = await folder.triggerPendingUpload(), again = await folder.triggerPendingUpload(); say("\(sent) \(again)") }
    case .local(let url): say("local \(read(url))"); write(url, step)
    case .conflicted(let all):
      say("conflict \(all.map { "\($0.isLocal) \(read($0.url)) \($0.localizedNameOfSavingComputer.isEmpty)" })")
      if step == "merge" { write(all[0].url, "both"); folder.resolveConflicts(with: all[0]); await folder.finishSyncing(); if case .ready(let url) = folder.state { say("ready \(read(url))") } }
    case let other: say("\(other)")
    }
    if step != "leave" { folder.close(); if case .closed = folder.state {} else { say("not closed") } }
  }
  @MainActor static func main() {
    if ProcessInfo.processInfo.environment["STEP"] != nil { exit(UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, NSStringFromClass(Player.self))) }
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("saves-\(getpid())"), cloud = base.appendingPathComponent("cloud"), a = base.appendingPathComponent("a"), b = base.appendingPathComponent("b"), c = base.appendingPathComponent("c")
    same(start("alone", c, nil), ["local nothing"], "nobody is signed in"); same(start("look", c, nil), ["local alone"], "kept on the device")
    same(start("one", a, cloud), ["ready nothing"], "first device"); same(start("two", b, cloud), ["ready one", "true false"], "the other one has it, and uploads once"); same(start("look", a, cloud), ["ready two"], "back on the first")
    same(start("slow", a, cloud), ["ready two", "ready two"], "both play at once"); same(start("look", a, cloud), ["conflict [\"true slow false\", \"false fast false\"]"], "they disagree")
    same(start("merge", a, cloud), ["conflict [\"true slow false\", \"false fast false\"]", "ready both"], "the game puts them together"); same(start("look", b, cloud), ["ready both"], "which the other gets")
    same(start("slow", a, cloud), ["ready both", "ready both"], "once more"); same(start("ask", a, cloud), ["Choose a Saved Game 2", "ready fast"], "the player takes the other one")
    same(start("objc", b, cloud), ["ready fast", "closed"], "Objective-C's names")
    try? FileManager.default.removeItem(at: base)
    finish("GameSave")
  }
}
private func tell(_ lines: [String]) { for line in lines { print("> " + line) } }
/// One step of one device, as an app
final class Player: UIResponder, UIApplicationDelegate {
  func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool { Task { await GameSaveTests.play(ProcessInfo.processInfo.environment["STEP"]!); fflush(stdout); exit(0) }; return true }
}
