import Foundation
import Kit
final class Mine: Gadget { var own = "own"; let list = [[String]](repeating: ["a"], count: 3); override func describe() -> String { "Mine " + super.describe() + own }; override var level: Int { super.level + 1 } }
final class IntBox: Box<Int> { var tag = 5; override func get() -> Int { super.get() + tag } }
final class P: Plain { var x = 9; override func name() -> String { "P" + super.name() + "\(x)" } }
final class D: NSObject, KitDelegate { var n = 0; func kitDidChange(_ kit: Gadget) { n += 1 } }
nonisolated(unsafe) var bad = 0
func check(_ ok: Bool, _ s: String) { print(ok ? "ok  " : "FAIL", s); if !ok { bad += 1 } }
let m = Mine(title: "t"), d = D(); m.delegate = d
var seen: [String] = []; let o = m.observe(\.title, options: [.new]) { _, c in seen.append(c.newValue ?? "") }
m.change(); m.change()
check(seen == ["t!", "t!!"] && d.n == 2, "observing and delegate \(seen) \(d.n)")
check(m.describe() == "Mine Kit t!!own" && m.level == 2 && m.list.count == 3, "subclass fields \(m.describe())")
check((m.perform(#selector(Gadget.describe))?.takeUnretainedValue() as? String) == "Mine Kit t!!own", "by selector")
check(IntBox(3).get() == 8 && Box("q").get() == "q", "generic classes")
check(P().name() == "Pplain9", "plain class")
check(Size().h == 2 && Size() == Size(), "struct"); check((try? JSONDecoder().decode(Size.self, from: JSONEncoder().encode(Size()))) == Size(), "codable")
check(("hi" as NSString).kitShout() == "HI!", "category"); check(Mode(rawValue: "a") == .a, "enum \(Mode.allCases.count)")
check(NSStringFromClass(Mine.self) == "main.Mine" && NSClassFromString("Kit.Gadget") === Gadget.self, "names")
check((m.value(forKey: "title") as? String) == "t!!", "by key"); check([m, m].map(\.title).count == 2, "key path")
exit(bad == 0 ? 0 : 1)
