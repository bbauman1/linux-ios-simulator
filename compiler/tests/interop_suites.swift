// Settings of an app with a bundle identifier, which differs from the name of its program: suites, and domains by name.
import Foundation
nonisolated(unsafe) var bad = 0
func check(_ ok: Bool, _ what: String) { if !ok { bad += 1; print("FAIL", what) } }
let me = CommandLine.arguments[0], folder = FileManager.default.temporaryDirectory.appendingPathComponent("suites-\(getpid())").path, app = folder + "/Other.app"
if Bundle.main.bundleIdentifier == nil {
  // Runs again as an app, twice, to see what was saved
  try! FileManager.default.createDirectory(atPath: app, withIntermediateDirectories: true); try! FileManager.default.copyItem(atPath: URL(fileURLWithPath: me).path, toPath: app + "/Program")
  try! (["CFBundleIdentifier": "org.example.other", "CFBundleExecutable": "Program"] as NSDictionary).write(to: URL(fileURLWithPath: app + "/Info.plist"))
  // Its widgets are a program of their own, with the same home folder
  let widgets = folder + "/Widgets.appex"; try! FileManager.default.copyItem(atPath: app, toPath: widgets)
  try! (["CFBundleIdentifier": "org.example.other.widgets", "CFBundleExecutable": "Program"] as NSDictionary).write(to: URL(fileURLWithPath: widgets + "/Info.plist"))
  for round in ["first", "second", "count 1", "widgets", "count 2"] {
    let p = Process(); p.executableURL = URL(fileURLWithPath: (round == "widgets" ? widgets : app) + "/Program"); p.arguments = [round]
    p.environment = ProcessInfo.processInfo.environment.merging(["HOME": folder, "CFFIXED_USER_HOME": folder]) { $1 }; try! p.run(); p.waitUntilExit(); check(p.terminationStatus == 0, "\(round) run")
  }
  try? FileManager.default.removeItem(atPath: folder); print(bad == 0 ? "ok suites" : "\(bad) wrong"); exit(bad == 0 ? 0 : 1)
}
if CommandLine.arguments[1] == "count 1" {
  UserDefaults(suiteName: "group.org.example")!.set(1, forKey: "n"); _saveDefaults(); exit(0)
} else if CommandLine.arguments[1] == "widgets" {
  let group = UserDefaults(suiteName: "group.org.example")!; check(group.integer(forKey: "n") == 1, "widgets read what the app saved")
  let p = Process(); p.executableURL = URL(fileURLWithPath: NSHomeDirectory() + "/Other.app/Program"); p.arguments = ["count 3"]; try! p.run(); p.waitUntilExit()
  _saveDefaults(); check(group.integer(forKey: "n") == 3, "and what it saves while they run")
  group.set(4, forKey: "m"); _saveDefaults(); exit(Int32(bad))
} else if CommandLine.arguments[1] == "count 3" {
  UserDefaults(suiteName: "group.org.example")!.set(3, forKey: "n"); _saveDefaults(); exit(0)
} else if CommandLine.arguments[1] == "count 2" {
  let group = UserDefaults(suiteName: "group.org.example")!; check(group.integer(forKey: "m") == 4 && group.integer(forKey: "n") == 3, "the app reads what its widgets saved"); exit(Int32(bad))
}
let id = Bundle.main.bundleIdentifier!, suite = UserDefaults(suiteName: "org.example.suite")!, own = UserDefaults.standard
if CommandLine.arguments[1] == "first" {
  suite.register(defaults: ["size": 3]); check(suite.integer(forKey: "size") == 3, "registered")
  suite.set("me", forKey: "user"); own.set("mine", forKey: "own")
  check(suite.string(forKey: "user") == "me" && suite.string(forKey: "own") == nil && own.string(forKey: "user") == nil, "a suite reads what it saved")
  check(UserDefaults(suiteName: "org.example.suite")!.string(forKey: "user") == "me", "the same suite again")
  check(own.persistentDomain(forName: "org.example.suite")?["user"] as? String == "me" && own.persistentDomain(forName: id)?["own"] as? String == "mine", "domains by name")
  suite.synchronize(); own.synchronize()
} else {
  check(suite.string(forKey: "user") == "me" && own.string(forKey: "own") == "mine", "after starting again")
  own.removePersistentDomain(forName: id); check(own.string(forKey: "own") == nil && suite.string(forKey: "user") == "me", "an app forgets its settings")
  own.setPersistentDomain(["a": 1], forName: "org.example.suite"); check(suite.integer(forKey: "a") == 1 && suite.string(forKey: "user") == nil, "a whole domain")
  suite.removePersistentDomain(forName: "org.example.suite"); check(suite.object(forKey: "a") == nil, "a suite forgets")
}
exit(Int32(bad))
