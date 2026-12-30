// Delegates written the way apps do, and objects that are saved
import Foundation
nonisolated(unsafe) var failed = 0
func check(_ ok: Bool, _ what: String) { print(ok ? "ok  " : "FAIL", what); if !ok { failed += 1 } }

final class Reader: NSObject, XMLParserDelegate {
  var log: [String] = []
  func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String: String] = [:]) { log.append("<\(elementName) \(attributeDict["k"] ?? "-")") }
  func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) { log.append("\(elementName)>") }
  func parser(_ parser: XMLParser, foundCharacters string: String) { log.append(string) }
}
let reader = Reader(), xml = XMLParser(data: Data("<a><b k=\"1\">t</b><c/></a>".utf8)); xml.delegate = reader
check(xml.parse() && reader.log == ["<a -", "<b 1", "t", "b>", "<c -", "c>", "a>"], "elements start and end: \(reader.log)")

final class Total: NSObject {
  @objc dynamic var price = 2, count = 3
  @objc dynamic var sum: Int { price * count }
  override class func keyPathsForValuesAffectingValue(forKey key: String) -> Set<String> { key == "sum" ? ["price", "count"] : super.keyPathsForValuesAffectingValue(forKey: key) }
}
let total = Total(); var sums: [Int] = []
let watching = total.observe(\.sum, options: [.new]) { _, change in sums.append(change.newValue ?? -1) }
total.count = 4; total.price = 5
check(sums == [8, 20], "a value that depends on others: \(sums)"); watching.invalidate()

var name = PersonNameComponents(); name.givenName = "Ada"; name.nickname = "A"; name.nameSuffix = "I"
let saved = try? NSKeyedArchiver.archivedData(withRootObject: name as NSPersonNameComponents, requiringSecureCoding: true)
let again = saved.flatMap { try? NSKeyedUnarchiver.unarchivedObject(ofClass: NSPersonNameComponents.self, from: $0) }
check(again?.nickname == "A" && again == name as NSPersonNameComponents, "a saved name")

let long = NSAttributedString(string: "ab", attributes: [.init("x"): 1]), pieces = NSMutableAttributedString(string: "a", attributes: [.init("x"): 1])
pieces.append(NSAttributedString(string: "b", attributes: [.init("x"): 1]))
check(Set([long, pieces]).count == 1, "equal texts are one member of a set")
check(!NSCalendar(identifier: .gregorian)!.isEqual("a"), "a calendar isn't a text")

let functions: [(String, String)] = [("uppercase:('a')", "A"), ("CAST(5, 'NSString')", "5"), ("FUNCTION('b', 'stringByAppendingString:', 'c')", "bc")]
for (format, result) in functions { check(NSExpression(format: format).expressionValue(with: nil, context: nil) as? String == result, format) }
print(failed == 0 ? "all good" : "\(failed) failed"); exit(failed == 0 ? 0 : 1)
