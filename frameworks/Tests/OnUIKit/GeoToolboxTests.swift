import CoreLocation
import GeoToolbox
import MapKit

@main struct Tests {
  @MainActor static func main() throws {
    let tower = CLLocationCoordinate2D(latitude: 48.8584, longitude: 2.2945)
    let place = PlaceDescriptor(representations: [.address("5 Avenue Anatole France, Paris"), .coordinate(tower)], commonName: "Eiffel Tower", supportingRepresentations: [.serviceIdentifiers(["com.example.maps": "42"])])
    same(place.address, "5 Avenue Anatole France, Paris", "the address"); same(place.coordinate?.latitude, 48.8584, "the coordinate"); same(place.serviceIdentifier(for: "com.example.maps"), "42", "a service's id"); same(place.serviceIdentifier(for: "x"), nil, "no id")
    same(try JSONDecoder().decode(PlaceDescriptor.self, from: JSONEncoder().encode(place)), place, "after saving")
    let item = MKMapItem(placemark: MKPlacemark(coordinate: tower)); item.name = "Tower"; let made = PlaceDescriptor(item: item)
    same(made?.commonName, "Tower", "an item's name"); same(made?.coordinate?.longitude, 2.2945, "an item's place")
    check(PlaceDescriptor(item: MKMapItem(placemark: MKPlacemark(coordinate: kCLLocationCoordinate2DInvalid))) == nil, "no place")
    finish("GeoToolbox")
  }
}
