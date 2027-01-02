import Foundation
import FoundationAdditions

#if SIM_OBJC_RUNTIME  // Key paths find what Objective-C sees, as on iOS.
@objcMembers final class Pet: NSObject { let name: String, age: Int, owner: String?; init(_ name: String, _ age: Int, _ owner: String? = nil) { self.name = name; self.age = age; self.owner = owner } }
#else
final class Pet: NSObject { let name: String, age: Int, owner: String?; init(_ name: String, _ age: Int, _ owner: String? = nil) { self.name = name; self.age = age; self.owner = owner } }
#endif
struct Plain { let title: String, pets: [Pet] }

@main struct Main {
  static func main() {
    let row: [String: Any] = ["name": "Zoë", "age": 7, "tags": ["a", "b"], "born": Date(timeIntervalSinceReferenceDate: 100), "on": true, "price": 2.5, "empty": NSNull(), "home": ["city": "Oslo"], "pets": [Pet("Rex", 3), Pet("Tom", 9, "Ann")]]
    func yes(_ format: String, _ arguments: Any?..., line: Int = #line) { check(NSPredicate(format: format, argumentArray: arguments.map { $0 ?? NSNull() }).evaluate(with: row), format, line: line) }
    func no(_ format: String, _ arguments: Any?..., line: Int = #line) { check(!NSPredicate(format: format, argumentArray: arguments.map { $0 ?? NSNull() }).evaluate(with: row), "not " + format, line: line) }
    yes("age == 7"); yes("age = 7.0"); no("age != 7"); yes("age > 6 AND age < 8"); yes("age >= 8 || name == 'Zoë'"); no("!(age == 7)"); yes("NOT (age IN {1, 2})"); yes("age IN %@", [7, 8]); yes("age BETWEEN {5, 7}"); no("age BETWEEN %@", [8, 9])
    yes("(age + 1) * 2 == 16"); yes("(age > 1) && ((price * 2) == 5)"); yes("age == %d", 7); yes("age == %lld", Int64(7)); yes("%K == %@", "age", 7); yes("%K.city == %@", "home", "Oslo"); yes("home.city BEGINSWITH 'O'"); yes("age > -1"); yes("price == 2.5"); yes("price > 1e0")
    yes("name ==[cd] 'ZOE'"); no("name == 'zoë'"); yes("name CONTAINS[c] 'zO'"); yes("name ENDSWITH %@", "ë"); yes("name LIKE 'Z?ë'"); yes("name like[c] 'z*'"); yes("name MATCHES 'Z.+'"); no("name MATCHES 'Z'"); yes("name.length == 3")
    yes("tags CONTAINS 'a'"); yes("'b' IN tags"); no("tags CONTAINS %@", "c"); yes("tags.@count == 2"); yes("ANY tags == 'b'"); no("ALL tags == 'b'"); yes("NONE tags == 'c'"); yes("ANY pets.age > 8"); no("ALL pets.age > 8"); yes("pets.@sum.age == 12"); yes("pets.@avg.age == 6"); yes("pets.@max.age == 9")
    yes("SUBQUERY(pets, $p, $p.age > 2 AND $p.owner != nil).@count == 1"); yes("SUBQUERY(pets, $p, $p.age > %d).@count == 1", 5)
    yes("on == YES"); yes("on == true"); yes("on == %@", NSNumber(value: true)); no("on == NO"); yes("empty == nil"); yes("missing == NULL"); no("missing > 3"); yes("missing != 3"); yes("born < %@", Date()); yes("born == %@", Date(timeIntervalSinceReferenceDate: 100) as CVarArg); yes("born > %@ && born < %@", Date.distantPast, Date.distantFuture)
    func listed(_ format: String, _ arguments: CVarArg...) -> Bool { NSPredicate(format: format, arguments: getVaList(arguments)).evaluate(with: 7) }
    check(listed("SELF == %d", 7) && listed("SELF > %d AND SELF < %@", 2, NSNumber(value: 8)) && !listed("SELF == %d", 6), "a list of arguments")
    check(NSString(format: "%d %.2f %@", arguments: getVaList([4, 2.5, NSString("x")])) as String == "4 2.50 x", "a list for a text")
    yes("(age & %d) != 0", 4); no("(age & 8) != 0"); yes("age & 2 != 0 && age | 8 == 15"); yes("((age & 1) == 1) OR (age == 0)"); yes("age ^ 1 == 6"); yes("1 << 3 == 8 AND age >> 1 == 3"); yes("1 + 1 << 1 == 4"); yes("~age == -8"); no("NOT (age & 4 == 4)")
    same(NSPredicate(format: "(mediaSubtypes & %d) != 0", 8)._format, "mediaSubtypes & 8 != 0", "bits as text")
    yes("TRUEPREDICATE"); no("FALSEPREDICATE"); yes("name != '%@'"); check(NSPredicate(format: "SELF MATCHES %@", "[a-z]+@[a-z]+").evaluate(with: "me@here"), "SELF"); check(NSPredicate(format: "age == $AGE").evaluate(with: row, substitutionVariables: ["AGE": 7]), "variable")
    same(NSPredicate(format: "a == %@ AND (b > 2 OR NOT c CONTAINS[cd] 'x') AND d.e IN %@", "q", [1, 2])._format, "a == \"q\" AND (b > 2 OR NOT c CONTAINS[cd] \"x\") AND d.e IN {1, 2}", "text")
    let pets = [Pet("b", 2), Pet("a", 2, "z"), Pet("c", 1)]
    same(pets.filter { NSPredicate(format: "owner == nil AND age == 2").evaluate(with: $0) }.map(\.name), ["b"], "objects"); same((pets as NSArray).filtered(using: NSPredicate(format: "age == 2")).count, 2, "arrays")
    #if !SIM_OBJC_RUNTIME  // Neither can iOS look into structs.
    check(NSPredicate(format: "pets.@count == 3 AND title == 't'").evaluate(with: Plain(title: "t", pets: pets)), "structs")
    #endif
    let order = [NSSortDescriptor(key: "age", ascending: true), NSSortDescriptor(key: "name", ascending: false)]
    same(pets.sorted { a, b in for item in order { switch item._order(a, b) { case .orderedAscending: return true; case .orderedDescending: return false; default: continue } }; return false }.map(\.name), ["c", "b", "a"], "sorted"); same(order[0].key, "age", "key"); same(order[0].ascending, true, "ascending")
    same(NSCompoundPredicate().evaluate(with: nil), true, "no conditions")
    same(NSCompoundPredicate(andPredicateWithSubpredicates: [NSPredicate(format: "a == 1"), NSPredicate(format: "b == 2")])._format, "a == 1 AND b == 2", "compound")
    same(FoundationAdditions.NSExpression(format: "2 * (3 + %d)", 4).expressionValue(with: nil, context: nil) as? Int, 14, "arithmetic"); same(FoundationAdditions.NSExpression(forFunction: "sum:", arguments: [FoundationAdditions.NSExpression(forKeyPath: "age")]).expressionValue(with: ["age": [1, 2]], context: nil) as? Double, 3, "function")
    finish("Predicates")
  }
}
