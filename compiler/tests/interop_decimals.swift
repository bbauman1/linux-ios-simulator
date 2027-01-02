// Rounding and sums with pointers to Decimal, and writing directions.
import Foundation
func round(_ s: String, _ scale: Int, _ m: NSDecimalNumber.RoundingMode) -> String { var n = Decimal(string: s)!, r = Decimal(); NSDecimalRound(&r, &n, scale, m); return "\(r)" }
var bad = 0
func check(_ a: String, _ b: String, line: Int = #line) { if a != b { bad += 1; print("FAIL line \(line): \(a), expected \(b)") } }
check(round("2.5", 0, .plain), "3"); check(round("-2.5", 0, .plain), "-3"); check(round("2.5", 0, .bankers), "2"); check(round("3.5", 0, .bankers), "4"); check(round("2.51", 0, .bankers), "3")
check(round("2.1", 0, .up), "3"); check(round("-2.9", 0, .up), "-2"); check(round("2.9", 0, .down), "2"); check(round("-2.1", 0, .down), "-3")
check(round("1234.5678", 2, .plain), "1234.57"); check(round("1234.5", -2, .plain), "1200"); check(round("1250", -2, .plain), "1300"); check(round("0.04", 1, .plain), "0"); check(round("0.05", 1, .plain), "0.1"); check(round("0.004", 1, .up), "0.1")
check(round("37.5", 3, .plain), "37.5"); check(round("99.99", 1, .plain), "100"); check(round("0", 0, .up), "0"); check(round("85.46", 0, .plain), "85")
var a = Decimal(7), b = Decimal(2), z = Decimal(0), r = Decimal()
_ = NSDecimalDivide(&r, &a, &b, .plain); check("\(r)", "3.5"); if NSDecimalDivide(&r, &a, &z, .plain) != .divideByZero { bad += 1; print("FAIL zero") }
_ = NSDecimalPower(&r, &a, 3, .plain); check("\(r)", "343"); _ = NSDecimalMultiplyByPowerOf10(&r, &a, -2, .plain); check("\(r)", "0.07"); check(NSDecimalString(&r, nil), "0.07")
if NSDecimalCompare(&a, &b) != .orderedDescending { bad += 1; print("FAIL compare") }
if Locale.characterDirection(forLanguage: "ar") != .rightToLeft || Locale.characterDirection(forLanguage: "en") != .leftToRight { bad += 1; print("FAIL direction") }
// Without a behavior the default one counts, which keeps every digit.
let exact = NSDecimalNumber(string: "1.25")
if exact.rounding(accordingToBehavior: nil) != exact || exact.adding(exact, withBehavior: nil) != NSDecimalNumber(string: "2.5") { bad += 1; print("FAIL no behavior \(exact.rounding(accordingToBehavior: nil))") }
if NSDecimalNumber(string: "1.5").raising(toThePower: 2, withBehavior: nil) != NSDecimalNumber(string: "2.25") || exact.multiplying(byPowerOf10: -1, withBehavior: nil) != NSDecimalNumber(string: "0.125") { bad += 1; print("FAIL powers without a behavior") }
let price = NSRegularExpression.escapedTemplate(for: #"$1 \o/"#)
if try! NSRegularExpression(pattern: "x").stringByReplacingMatches(in: "axb", range: NSRange(location: 0, length: 3), withTemplate: price) != #"a$1 \o/b"# { bad += 1; print("FAIL template \(price)") }
print(bad == 0 ? "ok decimals" : "\(bad) wrong")
exit(bad == 0 ? 0 : 1)
