import ARKit
import CarPlay
import CloudKit
import Contacts
import CoreLocation
import CoreML
import CoreMotion
import HealthKit
import MapKit
import NearbyInteraction
import PDFKit
import UserNotifications
import Vision

enum Shelf { struct Row { final class Book: NSObject, NSCoding { var title = ""; override init() {}; func encode(with coder: NSCoder) { coder.encode(title, forKey: "t") }; init?(coder: NSCoder) { title = coder.decodeObject(forKey: "t") as? String ?? "" } } } }

// Objects that Apple's frameworks let an app save and copy
@main struct ArchivedTests {
  static func back<T: NSObject & NSCoding>(_ it: T, _ name: String) -> T? {
    guard let data = try? NSKeyedArchiver.archivedData(withRootObject: it, requiringSecureCoding: true) else { check(false, "\(name) saved"); return nil }
    let out = try? NSKeyedUnarchiver.unarchivedObject(ofClass: T.self, from: data); check(out != nil && out !== it, "\(name) read"); return out
  }
  @MainActor static func main() {
    // Classes inside other types, and the plain ones as before
    let name = NSStringFromClass(Shelf.Row.Book.self); check(name.hasSuffix(".Shelf.Row.Book"), name); check(NSClassFromString(name) == Shelf.Row.Book.self, "found by its name"); check(NSClassFromString(name + "s") == nil, "none")
    same(NSStringFromClass(NSArray.self), "NSArray", "a class of Foundation"); check(NSClassFromString("NSArray") == NSArray.self, "found"); same(NSStringFromClass(CKRecord.self), "CloudKit.CKRecord", "of a module"); check(NSClassFromString("CloudKit.CKRecord") == CKRecord.self, "found too")
    let book = Shelf.Row.Book(); book.title = "A"; same((try? NSKeyedUnarchiver.unarchiveTopLevelObjectWithData(NSKeyedArchiver.archivedData(withRootObject: book, requiringSecureCoding: false)) as? Shelf.Row.Book)?.title, "A", "a book")
    let region = CLCircularRegion(center: CLLocationCoordinate2D(latitude: 52.5, longitude: 13.4), radius: 120, identifier: "home"); region.notifyOnExit = false
    let again = back(region, "region"); same(again?.center.latitude, 52.5, "middle"); same(again?.radius, 120, "radius"); same(again?.identifier, "home", "identifier"); same(again?.notifyOnExit, false, "told on leaving")
    let steps = HKQuantityType(.stepCount), sample = HKQuantitySample(type: steps, quantity: HKQuantity(unit: .count(), doubleValue: 1234), start: Date(timeIntervalSince1970: 100), end: Date(timeIntervalSince1970: 200), metadata: ["a": "b"])
    let read = back(sample, "health sample"); same(read?.quantity.doubleValue(for: .count()), 1234, "steps"); same(read?.startDate, sample.startDate, "start"); same(read?.uuid, sample.uuid, "identity"); same(read?.metadata?["a"] as? String, "b", "metadata"); same(read?.quantityType.identifier, steps.identifier, "kind")
    let query = back(CKQuery(recordType: "Note", predicate: NSPredicate(value: true)), "query"); same(query?.recordType, "Note", "record type")
    let zone = back(CKRecordZone(zoneName: "Z"), "zone"); same(zone?.zoneID.zoneName, "Z", "zone's name")
    let info = CKSubscription.NotificationInfo(); info.alertBody = "hi"; info.shouldBadge = true
    let all = CKDatabaseSubscription(subscriptionID: "s"); all.notificationInfo = info; let kept = back(all, "subscription"); same(kept?.subscriptionID, "s", "its identifier"); same(kept?.notificationInfo?.alertBody, "hi", "its words")
    let copy = all.copy() as! CKDatabaseSubscription; check(copy !== all && copy.subscriptionID == "s", "a copy")
    let group = CNMutableGroup(); group.name = "Friends"; same(back(group, "group")?.name, "Friends", "group's name")
    let point = UNCalendarNotificationTrigger(dateMatching: DateComponents(hour: 9), repeats: true), trigger = back(point, "trigger"); same(trigger?.dateComponents.hour, 9, "hour"); same(trigger?.repeats, true, "again and again")
    let content = UNMutableNotificationContent(); content.title = "T"; content.userInfo = ["n": 5]; let request = back(UNNotificationRequest(identifier: "r", content: content, trigger: point), "request")
    same(request?.content.title, "T", "title"); same(request?.content.userInfo["n"] as? Int, 5, "its data"); same((request?.trigger as? UNCalendarNotificationTrigger)?.dateComponents.hour, 9, "its time")
    let item = MKMapItem(placemark: MKPlacemark(coordinate: CLLocationCoordinate2D(latitude: 1, longitude: 2))); item.name = "Here"; let place = back(item, "map item"); same(place?.name, "Here", "its name"); same(place?.placemark.coordinate.longitude, 2, "its place")
    let camera = back(MKMapCamera(lookingAtCenter: CLLocationCoordinate2D(latitude: 3, longitude: 4), fromDistance: 500, pitch: 30, heading: 90), "camera"); same(camera?.heading, 90, "heading"); same(camera?.centerCoordinate.latitude, 3, "center")
    let numbers = try! MLMultiArray([1.5, 2.5, 3.5] as [Double]), list = back(numbers, "numbers"); same(list?.shape, [3], "shape"); same(list?[1].doubleValue, 2.5, "a number")
    let box = back(VNRectangleObservation(requestRevision: 1, topLeft: CGPoint(x: 0, y: 1), bottomLeft: .zero, bottomRight: CGPoint(x: 1, y: 0), topRight: CGPoint(x: 1, y: 1)), "rectangle"); same(box?.topRight, CGPoint(x: 1, y: 1), "a corner")
    let anchor = ARAnchor(name: "spot", transform: simd_float4x4(diagonal: [1, 2, 3, 1])), spot = back(anchor, "anchor"); same(spot?.name, "spot", "its name"); same(spot?.transform.columns.1.y, 2, "its transform"); same(spot?.identifier, anchor.identifier, "its identity")
    let button = CPBarButton(title: "Go") { _ in }; same(back(button, "a button of CarPlay")?.title, "Go", "its title")
    check(NINearbyPeerConfiguration(peerToken: NIDiscoveryToken()) as Any is NIConfiguration, "a configuration")

    let paper = PDFDocument(), page = PDFPage(); paper.insert(page, at: 0); let note = PDFAnnotation(bounds: CGRect(x: 10, y: 10, width: 50, height: 50), forType: .square, withProperties: nil); note.contents = "n"; page.addAnnotation(note)
    let twin = page.copy() as! PDFPage; check(twin !== page && twin.document == nil, "a page of its own"); twin.rotation = 90; same(page.rotation, 0, "the first isn't turned"); same(twin.annotations.first?.contents, "n", "with its notes"); check(twin.annotations.first !== note, "which are copies")
    paper.insert(twin, at: 1); same(paper.pageCount, 2, "two pages"); same((paper.copy() as? PDFDocument)?.pageCount, 2, "a copy of the document")
    finish("saved and copied objects")
  }
}
