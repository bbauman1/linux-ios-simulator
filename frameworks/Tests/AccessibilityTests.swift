import Accessibility
import CoreGraphics
import Foundation

@main struct Tests {
  static func main() {
    let formula: [AXMathExpression] = [AXMathExpressionIdentifier(content: "x"), AXMathExpressionOperator(content: "="), AXMathExpressionFraction(numeratorExpression: AXMathExpressionNumber(content: "1"), denimonatorExpression: AXMathExpressionRoot(radicandExpressions: [AXMathExpressionNumber(content: "2")], rootIndexExpression: AXMathExpression()))]
    typealias Level = AttributeScopes.AccessibilityAttributes.HeadingLevelAttribute.HeadingLevel
    var title = AttributedString("Title"); title.accessibilityHeadingLevel = Level(rawValue: 2) ?? .unspecified; title.accessibilityTextualContext = .sourceCode
    same(title.runs.first?.accessibilityHeadingLevel, .h2, "a heading's level"); same(title.accessibilityTextualContext, .sourceCode, "a context")
    same(AttributeContainer().accessibilityHeadingLevel(.h3).accessibilityHeadingLevel, .h3, "in a container"); check(Level(rawValue: 7) == nil, "no such level")
    let row = AXMathExpressionRow(expressions: formula); same(row.expressions.count, 3, "a formula"); same((row.expressions[0] as? AXMathExpressionIdentifier)?.content, "x", "its first part")
    let power = AXMathExpressionSubSuperscript(baseExpression: [formula[0]], subscriptExpressions: [], superscriptExpressions: [AXMathExpressionNumber(content: "2")]); check(power.baseExpression === formula[0], "a base")
    let content = AXCustomContent(label: "Size", value: "Large"); content.importance = .high
    let back = try! NSKeyedUnarchiver.unarchivedObject(ofClass: AXCustomContent.self, from: NSKeyedArchiver.archivedData(withRootObject: content, requiringSecureCoding: true))
    same(back?.value, "Large", "extra content after saving"); same(back?.importance, .high, "its importance")
    AccessibilityNotification.Announcement("Saved").post(); same(AccessibilityNotification._lastPosted as? String, "Saved", "an announcement")
    func name(_ r: Double, _ g: Double, _ b: Double) -> String { AXNameFromColor(CGColor(srgbRed: r, green: g, blue: b, alpha: 1)) }
    same([name(1, 0, 0), name(0, 0, 0.4), name(0.8, 0.8, 0.8), name(1, 1, 1), name(0, 0, 0), name(0.45, 0.27, 0.1), name(1, 0.75, 0.8), name(0, 0.5, 0)], ["red", "dark blue", "light gray", "white", "black", "brown", "pink", "dark green"], "names of colors")
    let translator = AXBrailleTranslator(brailleTable: AXBrailleTable.defaultTable(for: Locale(identifier: "en_US"))!)
    let hello = translator.translatePrintText("Hello, 42!"); same(hello.resultString, "⠠⠓⠑⠇⠇⠕⠂⠀⠼⠙⠃⠖", "braille")
    let text = "Hello, 42!"; same(hello.inputIndex(forResultIndex: hello.resultString.index(hello.resultString.startIndex, offsetBy: 2)), text.index(after: text.startIndex), "where a sign comes from")
    for text in ["Hello, 42!", "NASA in 1969 (USA)", "3a and 3.5", "McDonald's e@f.org", "what? \"yes\""] { same(translator.backTranslateBraille(translator.translatePrintText(text).resultString).resultString, text, "there and back: \(text)") }
    check(AXBrailleTable.defaultTable(for: Locale(identifier: "ja_JP")) == nil, "no table for Japanese"); check(AXBrailleTable(identifier: "none") == nil, "no such table")
    let map = AXBrailleMap(_dimensions: CGSize(width: 4, height: 2)); map.setHeight(0.5, at: CGPoint(x: 1, y: 1)); same(map.height(at: CGPoint(x: 1, y: 1)), 0.5, "a pin"); same(map.height(at: CGPoint(x: 9, y: 1)), 0, "outside")
    do { _ = try AXFeatureOverrideSessionManager.sharedInstance.beginOverrideSession(enabling: .zoom); check(false, "no permission") } catch { same((error as? AXFeatureOverrideSessionError)?.code, .appNotEntitled, "no permission") }
    finish("Accessibility")
  }
}
