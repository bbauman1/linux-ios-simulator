// Units of measurement on GNUstep's classes: comparing, copying, the ones that count the other way round, and what stock Swift adds for texts.
import Foundation
var failed = 0
func check(_ ok: Bool, _ what: String) { if ok { print("ok \(what)") } else { failed += 1; print("FAIL \(what)") } }
let warm = Measurement(value: 10, unit: UnitTemperature.celsius), cool = Measurement(value: 40, unit: UnitTemperature.fahrenheit)
check(warm > cool && UnitTemperature.celsius == .celsius && UnitTemperature.celsius != .fahrenheit && UnitLength.baseUnit() == UnitLength.meters, "units compare")
check(Set([UnitMass.grams, UnitMass.grams, UnitMass.kilograms]).count == 2, "units in a set")
let copy = UnitLength.miles.copy(); check(copy is UnitLength && (copy as? UnitLength) == .miles, "a copy keeps its class")
let used = Measurement(value: 47.043, unit: UnitFuelEfficiency.milesPerGallon).converted(to: .litersPer100Kilometers).value; check(abs(used - 5) < 0.001, "miles per gallon")
let archive = try! NSKeyedArchiver.archivedData(withRootObject: UnitSpeed.knots, requiringSecureCoding: false)
check((try! NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(archive) as? UnitSpeed) == .knots, "archived")
check(warm.formatted(.measurement(width: .wide, usage: .asProvided).locale(Locale(identifier: "en_US"))) == "10 degrees Celsius", "in words")
check(["b10", "b9", "a"].sorted(using: .localizedStandard) == ["a", "b9", "b10"], "sorted as in the Finder")
check(([1, 2, 3] as [UInt8]).withUnsafeBytes { NSData(bytes: $0.baseAddress!, length: 3) }.bytes.load(fromByteOffset: 1, as: UInt8.self) == 2, "bytes of NSData")
let error = NSError(domain: "d", code: 1, userInfo: ["NSLocalizedDescription": "x", "NSUnderlyingError": NSError(domain: "e", code: 2)]), info: [String: Any] = error.userInfo
check(error.localizedDescription == "x" && (info[NSUnderlyingErrorKey] as? NSError)?.code == 2, "the keys of an error have Apple's text"); check(NSNotification(name: .init("n"), object: nil).userInfo == nil, "a notification without values")
check(HTTPURLResponse().statusCode == 200 && HTTPURLResponse.localizedString(forStatusCode: 404) == "not found", "HTTP status")
exit(failed == 0 ? 0 : 1)
