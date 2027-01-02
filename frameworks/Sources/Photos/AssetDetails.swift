import CoreLocation
import Foundation
import ImageIO
import _PhotosCore

/// What a picture says about itself besides its size and date. Films say nothing here but their name.
open class PHAssetExtendedMetadata: NSObject, @unchecked Sendable {
  public let caption: String?, keywords: [String], originalFilename: String?, timeZone: TimeZone?
  init(_ asset: _PhotoAsset) {
    let all = asset.properties, press = all["{IPTC}"] as? [String: Any], tiff = all["{TIFF}"] as? [String: Any], exif = all["{Exif}"] as? [String: Any]
    caption = press?["Caption/Abstract"] as? String ?? tiff?["ImageDescription"] as? String
    keywords = press?["Keywords"] as? [String] ?? []; originalFilename = asset.url.lastPathComponent
    // "+02:00"
    let offset = (exif?["OffsetTimeOriginal"] ?? exif?["OffsetTime"]) as? String, parts = offset?.dropFirst().split(separator: ":").compactMap { Int($0) } ?? []
    timeZone = parts.count == 2 ? TimeZone(secondsFromGMT: (parts[0] * 3600 + parts[1] * 60) * (offset!.hasPrefix("-") ? -1 : 1)) : nil
  }
}
extension _PhotoAsset {
  var properties: [String: Any] {
    guard !isVideo, let source = CGImageSourceCreateWithURL(url as CFURL, nil), let all = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) else { return [:] }
    return all as? [String: Any] ?? [:]
  }
  /// Where the camera was
  var place: CLLocation? {
    guard let gps = properties["{GPS}"] as? [String: Any], let north = (gps["Latitude"] as? NSNumber)?.doubleValue, let east = (gps["Longitude"] as? NSNumber)?.doubleValue else { return nil }
    let at = CLLocationCoordinate2D(latitude: gps["LatitudeRef"] as? String == "S" ? -north : north, longitude: gps["LongitudeRef"] as? String == "W" ? -east : east)
    let high = (gps["Altitude"] as? NSNumber)?.doubleValue
    return CLLocation(coordinate: at, altitude: (gps["AltitudeRef"] as? NSNumber)?.intValue == 1 ? -(high ?? 0) : high ?? 0, horizontalAccuracy: 0, verticalAccuracy: high == nil ? -1 : 0, timestamp: date)
  }
}
