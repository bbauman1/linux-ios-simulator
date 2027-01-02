@_exported import Foundation

#if !SIM_OBJC_RUNTIME  // else in compiler/overlay/objc/CoreLocation.h
public typealias CLLocationDegrees = Double
public typealias CLLocationDistance = Double
public typealias CLLocationAccuracy = Double
public typealias CLLocationSpeed = Double
public typealias CLLocationSpeedAccuracy = Double
public typealias CLLocationDirection = Double
public typealias CLLocationDirectionAccuracy = Double
public typealias CLHeadingComponentValue = Double
#endif

public let kCLDistanceFilterNone: CLLocationDistance = -1
public let kCLHeadingFilterNone: CLLocationDegrees = -1
public let kCLLocationAccuracyBestForNavigation: CLLocationAccuracy = -2
public let kCLLocationAccuracyBest: CLLocationAccuracy = -1
public let kCLLocationAccuracyNearestTenMeters: CLLocationAccuracy = 10
public let kCLLocationAccuracyHundredMeters: CLLocationAccuracy = 100
public let kCLLocationAccuracyKilometer: CLLocationAccuracy = 1000
public let kCLLocationAccuracyThreeKilometers: CLLocationAccuracy = 3000
public let kCLLocationAccuracyReduced: CLLocationAccuracy = 5000
public let CLLocationDistanceMax: CLLocationDistance = .greatestFiniteMagnitude
public let CLTimeIntervalMax: TimeInterval = .greatestFiniteMagnitude
public let kCLErrorDomain = "kCLErrorDomain"

#if !SIM_OBJC_RUNTIME  // compiler/overlay/objc has these.
public struct CLLocationCoordinate2D: Sendable {
  public var latitude: CLLocationDegrees, longitude: CLLocationDegrees
  public init() { latitude = 0; longitude = 0 }
  public init(latitude: CLLocationDegrees, longitude: CLLocationDegrees) { self.latitude = latitude; self.longitude = longitude }
}
#endif
public let kCLLocationCoordinate2DInvalid = CLLocationCoordinate2D(latitude: -180, longitude: -180)
public func CLLocationCoordinate2DMake(_ latitude: CLLocationDegrees, _ longitude: CLLocationDegrees) -> CLLocationCoordinate2D { .init(latitude: latitude, longitude: longitude) }
public func CLLocationCoordinate2DIsValid(_ coordinate: CLLocationCoordinate2D) -> Bool { abs(coordinate.latitude) <= 90 && abs(coordinate.longitude) <= 180 }

/*@objc(CLFloor)*/ /*@objcMembers*/ public final class CLFloor: NSObject, @unchecked Sendable { public let level: Int; init(level: Int) { self.level = level } }
/*@objc(CLLocationSourceInformation)*/ /*@objcMembers*/ public final class CLLocationSourceInformation: NSObject, @unchecked Sendable {
  public let isSimulatedBySoftware: Bool, isProducedByAccessory: Bool
  public init(softwareSimulationState: Bool, andExternalAccessoryState accessory: Bool) { isSimulatedBySoftware = softwareSimulationState; isProducedByAccessory = accessory }
}

/*@objc(CLLocation)*/ /*@objcMembers*/ open class CLLocation: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
  public let coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy: CLLocationAccuracy, verticalAccuracy: CLLocationAccuracy
  public let course: CLLocationDirection, courseAccuracy: CLLocationDirectionAccuracy, speed: CLLocationSpeed, speedAccuracy: CLLocationSpeedAccuracy, timestamp: Date
  public let sourceInformation: CLLocationSourceInformation?
  public var floor: CLFloor? { nil }
  public var ellipsoidalAltitude: CLLocationDistance { altitude }

  public init(coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy: CLLocationAccuracy, verticalAccuracy: CLLocationAccuracy, course: CLLocationDirection, courseAccuracy: CLLocationDirectionAccuracy,
              speed: CLLocationSpeed, speedAccuracy: CLLocationSpeedAccuracy, timestamp: Date, sourceInfo: CLLocationSourceInformation? = nil) {
    self.coordinate = coordinate; self.altitude = altitude; self.horizontalAccuracy = horizontalAccuracy; self.verticalAccuracy = verticalAccuracy
    self.course = course; self.courseAccuracy = courseAccuracy; self.speed = speed; self.speedAccuracy = speedAccuracy; self.timestamp = timestamp; sourceInformation = sourceInfo
  }
  public convenience init(latitude: CLLocationDegrees, longitude: CLLocationDegrees) {
    self.init(coordinate: .init(latitude: latitude, longitude: longitude), altitude: 0, horizontalAccuracy: 0, verticalAccuracy: -1, timestamp: Date())
  }
  public convenience init(coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy: CLLocationAccuracy, verticalAccuracy: CLLocationAccuracy, timestamp: Date) {
    self.init(coordinate: coordinate, altitude: altitude, horizontalAccuracy: horizontalAccuracy, verticalAccuracy: verticalAccuracy, course: -1, speed: -1, timestamp: timestamp)
  }
  public convenience init(coordinate: CLLocationCoordinate2D, altitude: CLLocationDistance, horizontalAccuracy: CLLocationAccuracy, verticalAccuracy: CLLocationAccuracy, course: CLLocationDirection, speed: CLLocationSpeed, timestamp: Date) {
    self.init(coordinate: coordinate, altitude: altitude, horizontalAccuracy: horizontalAccuracy, verticalAccuracy: verticalAccuracy, course: course, courseAccuracy: -1, speed: speed, speedAccuracy: -1, timestamp: timestamp)
  }

  public static var supportsSecureCoding: Bool { true }
  private static let keys = ["latitude", "longitude", "altitude", "horizontalAccuracy", "verticalAccuracy", "course", "courseAccuracy", "speed", "speedAccuracy", "timestamp"]
  public func encode(with coder: NSCoder) {
    for (key, value) in zip(Self.keys, [coordinate.latitude, coordinate.longitude, altitude, horizontalAccuracy, verticalAccuracy, course, courseAccuracy, speed, speedAccuracy, timestamp.timeIntervalSinceReferenceDate]) { coder.encode(value, forKey: key) }
  }
  public required convenience init?(coder: NSCoder) {
    let v = Self.keys.map { coder.decodeDouble(forKey: $0) }
    self.init(coordinate: .init(latitude: v[0], longitude: v[1]), altitude: v[2], horizontalAccuracy: v[3], verticalAccuracy: v[4], course: v[5], courseAccuracy: v[6], speed: v[7], speedAccuracy: v[8], timestamp: Date(timeIntervalSinceReferenceDate: v[9]))
  }
  open override func copy() -> Any { self }
  public func copy(with zone: NSZone? = nil) -> Any { self }

  /// Along the surface of the WGS 84 ellipsoid (Vincenty's formula).
  /*@objc(distanceFromLocation:)*/ open func distance(from location: CLLocation) -> CLLocationDistance { CoreLocation.distance(coordinate, location.coordinate) }
  open override var description: String {
    String(format: "<%+.8f,%+.8f> +/- %.2fm (speed %.2f mps / course %.2f) @ \(timestamp)", coordinate.latitude, coordinate.longitude, horizontalAccuracy, speed, course)
  }
}

func distance(_ from: CLLocationCoordinate2D, _ to: CLLocationCoordinate2D) -> CLLocationDistance {
  let a = 6378137.0, f = 1 / 298.257223563, b = a * (1 - f), rad = Double.pi / 180
  if from.latitude == to.latitude, from.longitude == to.longitude { return 0 }
  let L = (to.longitude - from.longitude) * rad, u1 = atan((1 - f) * tan(from.latitude * rad)), u2 = atan((1 - f) * tan(to.latitude * rad))
  let (s1, c1, s2, c2) = (sin(u1), cos(u1), sin(u2), cos(u2))
  var lambda = L
  for _ in 0..<200 {
    let x = c2 * sin(lambda), y = c1 * s2 - s1 * c2 * cos(lambda), sinS = (x * x + y * y).squareRoot()
    if sinS == 0 { return 0 }
    let cosS = s1 * s2 + c1 * c2 * cos(lambda), sigma = atan2(sinS, cosS), sinA = c1 * c2 * sin(lambda) / sinS, cos2A = 1 - sinA * sinA
    let mid = cos2A == 0 ? 0 : cosS - 2 * s1 * s2 / cos2A, C = f / 16 * cos2A * (4 + f * (4 - 3 * cos2A)), before = lambda
    lambda = L + (1 - C) * f * sinA * (sigma + C * sinS * (mid + C * cosS * (2 * mid * mid - 1)))
    if abs(lambda - before) < 1e-12 {
      let u = cos2A * (a * a - b * b) / (b * b), A = 1 + u / 16384 * (4096 + u * (-768 + u * (320 - 175 * u))), B = u / 1024 * (256 + u * (-128 + u * (74 - 47 * u)))
      let inner: Double = cosS * (2 * mid * mid - 1) - B / 6 * mid * (4 * sinS * sinS - 3) * (4 * mid * mid - 3)
      return b * A * (sigma - B * sinS * (mid + B / 4 * inner))
    }
  }
  // Points on opposite sides of the Earth: a sphere is close enough
  let h = pow(sin((to.latitude - from.latitude) * rad / 2), 2) + cos(from.latitude * rad) * cos(to.latitude * rad) * pow(sin(L / 2), 2)
  return 2 * 6371008.8 * asin(min(1, h.squareRoot()))
}

/*@objc(CLHeading)*/ /*@objcMembers*/ public final class CLHeading: NSObject, @unchecked Sendable {
  public let magneticHeading: CLLocationDirection, trueHeading: CLLocationDirection, headingAccuracy: CLLocationDirection, timestamp: Date
  public let x = 0.0, y = 0.0, z = 0.0
  /// The two norths are the same here.
  init(_ heading: Double, knowsNorth: Bool) { magneticHeading = heading; trueHeading = knowsNorth ? heading : -1; headingAccuracy = 5; timestamp = Date() }
}
/*@objc(CLVisit)*/ /*@objcMembers*/ public final class CLVisit: NSObject, @unchecked Sendable {
  public let arrivalDate = Date.distantPast, departureDate = Date.distantFuture, coordinate = kCLLocationCoordinate2DInvalid, horizontalAccuracy: CLLocationAccuracy = -1
}

/*@objc(CLRegion)*/ /*@objcMembers*/ open class CLRegion: NSObject, @unchecked Sendable {
  public let identifier: String
  open var notifyOnEntry = true, notifyOnExit = true
  init(identifier: String) { self.identifier = identifier }
  open override func isEqual(_ object: Any?) -> Bool { (object as? CLRegion)?.identifier == identifier }
  open override var hash: Int { identifier.hashValue }
}
/*@objc(CLCircularRegion)*/ /*@objcMembers*/ open class CLCircularRegion: CLRegion, @unchecked Sendable {
  public let center: CLLocationCoordinate2D, radius: CLLocationDistance
  public init(center: CLLocationCoordinate2D, radius: CLLocationDistance, identifier: String) { self.center = center; self.radius = radius; super.init(identifier: identifier) }
  /*@objc(containsCoordinate:)*/ open func contains(_ coordinate: CLLocationCoordinate2D) -> Bool { distance(center, coordinate) <= radius }
}
public typealias CLBeaconMajorValue = UInt16
public typealias CLBeaconMinorValue = UInt16
/*@objc(CLProximity)*/ public enum CLProximity: Int, Sendable { case unknown, immediate, near, far }
/*@objc(CLBeaconRegion)*/ /*@objcMembers*/ open class CLBeaconRegion: CLRegion, @unchecked Sendable {
  /*@objc(UUID)*/ public let uuid: UUID
  public let major: NSNumber?, minor: NSNumber?
  /*@objc(initWithUUID:identifier:)*/ public init(uuid: UUID, identifier: String) { self.uuid = uuid; major = nil; minor = nil; super.init(identifier: identifier) }
  /*@objc(initWithUUID:major:minor:identifier:)*/ public init(uuid: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue, identifier: String) { self.uuid = uuid; self.major = major as NSNumber; self.minor = minor as NSNumber; super.init(identifier: identifier) }
  public convenience init(proximityUUID: UUID, identifier: String) { self.init(uuid: proximityUUID, identifier: identifier) }
  public convenience init(proximityUUID: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue, identifier: String) { self.init(uuid: proximityUUID, major: major, minor: minor, identifier: identifier) }
  public convenience init(beaconIdentityConstraint c: CLBeaconIdentityConstraint, identifier: String) {
    if let major = c.major, let minor = c.minor { self.init(uuid: c.uuid, major: major, minor: minor, identifier: identifier) }
    else if let major = c.major { self.init(uuid: c.uuid, major: major, identifier: identifier) } else { self.init(uuid: c.uuid, identifier: identifier) }
  }
  /*@objc(initWithUUID:major:identifier:)*/ public init(uuid: UUID, major: CLBeaconMajorValue, identifier: String) { self.uuid = uuid; self.major = major as NSNumber; minor = nil; super.init(identifier: identifier) }
  public var proximityUUID: UUID { uuid }
  public var beaconIdentityConstraint: CLBeaconIdentityConstraint { .init(uuid, major?.uint16Value, minor?.uint16Value) }
  public var notifyEntryStateOnDisplay = false
}
/*@objc(CLBeaconIdentityConstraint)*/ /*@objcMembers*/ open class CLBeaconIdentityConstraint: NSObject, @unchecked Sendable {
  /*@objc(UUID)*/ public let uuid: UUID
  public let major: CLBeaconMajorValue?, minor: CLBeaconMinorValue?
  init(_ uuid: UUID, _ major: CLBeaconMajorValue?, _ minor: CLBeaconMinorValue?) { self.uuid = uuid; self.major = major; self.minor = minor }
  /*@objc(initWithUUID:)*/ public convenience init(uuid: UUID) { self.init(uuid, nil, nil) }
  /*@objc(initWithUUID:major:)*/ public convenience init(uuid: UUID, major: CLBeaconMajorValue) { self.init(uuid, major, nil) }
  /*@objc(initWithUUID:major:minor:)*/ public convenience init(uuid: UUID, major: CLBeaconMajorValue, minor: CLBeaconMinorValue) { self.init(uuid, major, minor) }
  open override func isEqual(_ o: Any?) -> Bool { (o as? CLBeaconIdentityConstraint).map { $0.uuid == uuid && $0.major == major && $0.minor == minor } ?? false }
  open override var hash: Int { uuid.hashValue ^ Int(major ?? 0) << 16 ^ Int(minor ?? 0) }
}
/*@objc(CLBeacon)*/ /*@objcMembers*/ public final class CLBeacon: NSObject, @unchecked Sendable {
  /*@objc(UUID)*/ public let uuid: UUID
  public let major: NSNumber, minor: NSNumber, proximity = CLProximity.unknown, accuracy: CLLocationAccuracy = -1, rssi = 0
  init(uuid: UUID, major: NSNumber, minor: NSNumber) { self.uuid = uuid; self.major = major; self.minor = minor }
}

public struct CLError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable {
    case locationUnknown, denied, network, headingFailure, regionMonitoringDenied, regionMonitoringFailure, regionMonitoringSetupDelayed, regionMonitoringResponseDelayed, geocodeFoundNoResult, geocodeFoundPartialResult, geocodeCanceled
    case deferredFailed, deferredNotUpdatingLocation, deferredAccuracyTooLow, deferredDistanceFiltered, deferredCanceled, rangingUnavailable, rangingFailure, promptDeclined, historicalLocationError
    public static func ~= (code: Code, error: any Error) -> Bool { (error as? CLError)?.code == code }
  }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { kCLErrorDomain }
  public var errorCode: Int { code.rawValue }
  public static let locationUnknown = Code.locationUnknown, denied = Code.denied, network = Code.network, headingFailure = Code.headingFailure, regionMonitoringDenied = Code.regionMonitoringDenied
  public static let regionMonitoringFailure = Code.regionMonitoringFailure, geocodeFoundNoResult = Code.geocodeFoundNoResult, geocodeCanceled = Code.geocodeCanceled, promptDeclined = Code.promptDeclined
}
