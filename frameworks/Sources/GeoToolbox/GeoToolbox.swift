// The names of Apple's GeoToolbox, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreLocation
import MapKit

func _missing<T>(_ what: String = #function) -> T { fatalError("GeoToolbox: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct PlaceDescriptor: @unchecked Sendable {
  public var commonName: String? = nil
  public var address: String? = nil
  public var coordinate: CLLocationCoordinate2D? = nil
  public var representations: [PlaceDescriptor.PlaceRepresentation] = []
  public var supportingRepresentations: [PlaceDescriptor.SupportingPlaceRepresentation] = []
  public init(representations: [PlaceDescriptor.PlaceRepresentation], commonName: String? = nil, supportingRepresentations: [PlaceDescriptor.SupportingPlaceRepresentation]) { self.representations = representations; self.commonName = commonName; self.supportingRepresentations = supportingRepresentations }
  public init?(item: MKMapItem) {  }
  init() {}
  public func serviceIdentifier(for a: String) -> String? { nil }
}
extension PlaceDescriptor { public enum PlaceRepresentation: Sendable {
  case address(String)
  case coordinate(CLLocationCoordinate2D)
  case deviceLocation(CLLocation)
} }
extension PlaceDescriptor { public enum SupportingPlaceRepresentation: Sendable {
  case serviceIdentifiers([String : String])
} }
