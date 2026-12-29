// First end-to-end test: Swift classes that Objective-C can use.
import ObjectiveC

class Button: NSObject {
  @objc dynamic var taps = 0
  var target: NSObject?
  var action: Selector?
  @objc func tap(_ sender: NSObject?) {
    taps += 1
    if let target, let action { _ = target.perform(action, with: self) }
  }
  deinit { print("deinit") }
}
class BigButton: Button {
  var extra = 41
  override func tap(_ sender: NSObject?) { extra += 1; super.tap(sender) }
}
class Controller: NSObject {
  var seen = 0
  @objc func tapped(_ b: Button) { seen = b.taps }
}
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what) }

do {
  let c = Controller(), b = BigButton()
  b.target = c
  b.action = #selector(Controller.tapped(_:))
  _ = b.perform(#selector(Button.tap(_:)), with: nil)
  check(b.taps == 1, "message send reaches Swift")
  check(b.extra == 42, "override and Swift fields")
  check(c.seen == 1, "target-action through #selector")
  check(b.responds(to: #selector(Button.tap(_:))).boolValue, "responds(to:)")
  check(b is Button, "is")
  check((b as NSObject) is BigButton, "downcast from NSObject")
}
