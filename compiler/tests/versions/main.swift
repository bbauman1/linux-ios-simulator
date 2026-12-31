import Older
import Newer
@preconcurrency import Foundation
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { exit(1) } }
let named: Bindable = Bindable()
check(named.from == "the system" && own() == "the package", "a name that is gone from iOS 17 on isn't ambiguous")
let half = 8.half()
check(half as Any is Int, "what is unavailable on iOS isn't chosen")
if #available(iOS 99, *) { check(Later().from == "a later system", "what a later iOS brings") }
// The command line imports ObjectiveC too, without @preconcurrency. The import that is written here counts.
func remover() -> @Sendable () -> Void {
  let observer = NotificationCenter.default.addObserver(forName: .init("a"), object: nil, queue: nil) { _ in }
  return { NotificationCenter.default.removeObserver(observer) }
}
remover()(); check(true, "capture of a type from a @preconcurrency import")
