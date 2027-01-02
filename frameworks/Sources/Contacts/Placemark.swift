import CoreLocation
import Foundation

extension CLPlacemark {
  public var postalAddress: CNPostalAddress? {
    guard locality != nil || thoroughfare != nil || country != nil else { return nil }
    let address = CNMutablePostalAddress()
    address.street = [subThoroughfare, thoroughfare].compactMap { $0 }.joined(separator: " ")
    address.subLocality = subLocality ?? ""; address.city = locality ?? ""; address.state = administrativeArea ?? ""
    address.postalCode = postalCode ?? ""; address.country = country ?? ""; address.isoCountryCode = isoCountryCode ?? ""
    return address
  }
}
extension CLGeocoder {
  private func line(_ address: CNPostalAddress) -> String { [address.street, address.city, address.state, address.postalCode, address.country].filter { !$0.isEmpty }.joined(separator: ", ") }
  public func geocodePostalAddress(_ postalAddress: CNPostalAddress, completionHandler: @escaping CLGeocoder.CompletionHandler) { geocodeAddressString(line(postalAddress), completionHandler: completionHandler) }
  public func geocodePostalAddress(_ postalAddress: CNPostalAddress, preferredLocale locale: Locale?, completionHandler: @escaping CLGeocoder.CompletionHandler) { geocodeAddressString(line(postalAddress), in: nil, preferredLocale: locale, completionHandler: completionHandler) }
  /*@nonobjc*/ public func geocodePostalAddress(_ postalAddress: CNPostalAddress, preferredLocale locale: Locale? = nil) async throws -> [CLPlacemark] { try await geocodeAddressString(line(postalAddress), in: nil, preferredLocale: locale) }
}
