import Foundation
final class Pet: NSObject { @objc var name = "Zoé"; @objc var age = 7 }
let p = Pet()
let wide: Int = 7, short: Int32 = 7, odd: UInt = 7
func t(_ s: String, _ r: Bool) { print(r ? "ok  " : "FAIL", s) }
t("(age + 1) * 2 == 16", NSPredicate(format: "(age + 1) * 2 == 16").evaluate(with: p))
t("(a) and (b)", NSPredicate(format: "(age == 7) AND (name != 'x')").evaluate(with: p))
t("((a) or b)", NSPredicate(format: "((age == 8) OR age == 7) && NOT (age == 1)").evaluate(with: p))
t("%lld", NSPredicate(format: "age == %lld", wide).evaluate(with: p))
t("%ld", NSPredicate(format: "age == %ld AND age == %d", wide, short).evaluate(with: p))
t("%lu", NSPredicate(format: "age == %lu", odd).evaluate(with: p))
t("==[cd]", NSPredicate(format: "name ==[cd] 'ZOE'").evaluate(with: p))
t("!=[cd]", !NSPredicate(format: "name !=[cd] 'ZOE'").evaluate(with: p))
t("== without", !NSPredicate(format: "name == 'ZOE'").evaluate(with: p))
t("CONTAINS[cd]", NSPredicate(format: "name CONTAINS[cd] 'OE'").evaluate(with: p))
t("BEGINSWITH[c]", NSPredicate(format: "name BEGINSWITH[c] 'zo'").evaluate(with: p))
t("ENDSWITH[cd]", NSPredicate(format: "name ENDSWITH[cd] 'E'").evaluate(with: p))
t("LIKE[cd]", NSPredicate(format: "name LIKE[cd] 'z?e*'").evaluate(with: p))
t("IN", NSPredicate(format: "age IN %@", [1, 7]).evaluate(with: p))
t("BETWEEN", NSPredicate(format: "age BETWEEN {5, 8}").evaluate(with: p))
t("&", NSPredicate(format: "(age & %d) != 0", 4).evaluate(with: p) && !NSPredicate(format: "(age & 8) != 0").evaluate(with: p))
t("| ^ << >> && ||", NSPredicate(format: "age | 8 == 15 && age ^ 2 == 5 && age << 1 == 14 && (age >> 1 == 3 || age == 0)").evaluate(with: p))
final class Owner: NSObject { @objc var pets: NSSet = [p]; @objc var friend = p }
t("ANY of objects CONTAINS one", NSPredicate(format: "ANY pets CONTAINS %@", p).evaluate(with: Owner()) && !NSPredicate(format: "ANY pets CONTAINS %@", Pet()).evaluate(with: Owner()))
