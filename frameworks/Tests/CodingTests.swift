import Foundation
import FoundationAdditions

struct Note: Codable, Equatable { var title: String, tags: [Int] }

@main struct CodingTests {
  static func main() throws {
    let writer = NSKeyedArchiver(requiringSecureCoding: true), note = Note(title: "a", tags: [1, 2])
    try writer.encodeEncodable(note, forKey: "note"); try writer.encodeEncodable(7, forKey: "number"); writer.encode(CGRect(x: 1, y: 2, width: 3, height: 4), forKey: "rect")
    writer.encode(["x", "y"] as NSArray, forKey: "list"); writer.encode(["a": 1] as NSDictionary, forKey: "map"); writer.finishEncoding()
    let reader = try NSKeyedUnarchiver(forReadingFrom: writer.encodedData); reader.decodingFailurePolicy = .setErrorAndReturn
    same(reader.decodeDecodable(Note.self, forKey: "note"), note, "Codable"); same(try reader.decodeTopLevelDecodable(Int.self, forKey: "number"), 7, "number"); check(reader.decodeDecodable(Int.self, forKey: "none") == nil && reader.error == nil, "nothing there")
    same(reader.decodeCGRect(forKey: "rect"), CGRect(x: 1, y: 2, width: 3, height: 4), "rectangle")
    same(reader.decodeArrayOfObjects(ofClass: NSString.self, forKey: "list"), ["x", "y"], "array"); same(reader.decodeArrayOfObjects(ofClasses: [NSString.self], forKey: "list")?.count, 2, "array of classes")
    same(reader.decodeDictionary(withKeyClass: NSString.self, objectClass: NSNumber.self, forKey: "map"), ["a": 1], "dictionary")
    check(reader.decodeDecodable(String.self, forKey: "note") == nil, "another type")
    let list = try NSKeyedArchiver.archivedData(withRootObject: [1, 2, 3] as NSArray, requiringSecureCoding: true), map = try NSKeyedArchiver.archivedData(withRootObject: ["k": "v"] as NSDictionary, requiringSecureCoding: true)
    same(try NSKeyedUnarchiver.unarchivedArrayOfObjects(ofClass: NSNumber.self, from: list), [1, 2, 3], "whole array"); same(try NSKeyedUnarchiver.unarchivedArrayOfObjects(ofClasses: [NSNumber.self], from: list)?.count, 3, "whole array of classes")
    same(try NSKeyedUnarchiver.unarchivedDictionary(ofKeyClass: NSString.self, objectClass: NSString.self, from: map), ["k": "v"], "whole dictionary")
    same(try NSKeyedUnarchiver.unarchivedDictionary(keysOfClasses: [NSString.self], objectsOfClasses: [NSString.self], from: map)?.count, 1, "whole dictionary of classes")
    let place = NSLocale(localeIdentifier: "en_US"); same(place.regionCode, "US", "region"); same(NSLocale(localeIdentifier: "zh-Hant_HK").languageIdentifier, "zh-Hant", "language with script"); same(place.localizedString(forCountryCode: "NO"), "Norway", "country"); same(place.localizedString(forLanguageCode: "de"), "German", "language")
    finish("Coding")
  }
}
