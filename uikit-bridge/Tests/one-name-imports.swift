import Combine
import class CoreData.NSManagedObjectID
import struct CoreLocation.CLLocationCoordinate2D
import class MapKit.MKPolyline
import SwiftUI
// One name of a module that SwiftUI adds to
func line(_ id: NSManagedObjectID?) -> Int { var at = CLLocationCoordinate2D(latitude: 1, longitude: 2); return MKPolyline(coordinates: &at, count: 1).pointCount }
@main struct Main {
  static func main() { print(line(nil) == 1 ? "imports of one name: passed" : "imports of one name: failed"); exit(line(nil) == 1 ? 0 : 1) }
}
