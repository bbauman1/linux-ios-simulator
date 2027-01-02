import CoreLocation
import Foundation
import _MapData

// Directions. Sources/_MapData/Routes.swift finds the way.

public struct MKDirectionsTransportType: OptionSet, Sendable {
  public let rawValue: UInt
  public init(rawValue: UInt) { self.rawValue = rawValue }
  public static let automobile = Self(rawValue: 1), walking = Self(rawValue: 2), transit = Self(rawValue: 4), cycling = Self(rawValue: 8), any = Self(rawValue: 0x0FFF_FFFF)
  /// Nil for buses and trains, whose timetables are not in the map.
  var travel: Travel? { contains(.automobile) ? .driving : contains(.walking) ? .walking : contains(.cycling) ? .cycling : nil }
}
extension MKPolyline {
  convenience init(_ points: [SIMD2<Double>]) {
    let points = points.map { MKMapPoint(x: $0.x * MKMapSize.world.width, y: $0.y * MKMapSize.world.height) }
    self.init(points: points, count: points.count)
  }
}
/*@objc(MKRoute)*/ /*@objcMembers*/ public final class MKRoute: NSObject, @unchecked Sendable {
  /*@objc(MKRouteStep)*/ /*@objcMembers*/ public final class Step: NSObject, @unchecked Sendable {
    public let instructions: String, notice: String?, polyline: MKPolyline, distance: CLLocationDistance, transportType: MKDirectionsTransportType
    init(_ step: Route.Step, _ type: MKDirectionsTransportType) {
      instructions = step.instructions; notice = step.notice.isEmpty ? nil : step.notice; polyline = MKPolyline(step.points); distance = step.distance; transportType = type
    }
  }
  public let name: String, advisoryNotices: [String], distance: CLLocationDistance, expectedTravelTime: TimeInterval
  public let transportType: MKDirectionsTransportType, polyline: MKPolyline, steps: [Step], hasTolls = false, hasHighways: Bool
  /// An empty one, which apps keep until they have asked for a route.
  public override init() {
    name = ""; advisoryNotices = []; distance = 0; expectedTravelTime = 0
    transportType = []; polyline = MKPolyline(coordinates: []); steps = []; hasHighways = false
  }
  init(_ route: Route, _ type: MKDirectionsTransportType) {
    name = route.name; advisoryNotices = route.notices; distance = route.distance; expectedTravelTime = route.time
    transportType = type; polyline = MKPolyline(route.points); steps = route.steps.map { Step($0, type) }; hasHighways = route.hasHighways
  }
}
/*@objc(MKDirections)*/ /*@objcMembers*/ public final class MKDirections: NSObject, @unchecked Sendable {
  /*@objc(MKDirectionsRoutePreference)*/ public enum RoutePreference: Int, Sendable { case any, avoid }
  /*@objc(MKDirectionsRequest)*/ /*@objcMembers*/ public final class Request: NSObject, NSCopying, @unchecked Sendable {
    public var source: MKMapItem?, destination: MKMapItem?, transportType = MKDirectionsTransportType.any
    public var requestsAlternateRoutes = false, departureDate: Date?, arrivalDate: Date?, tollPreference = RoutePreference.any, highwayPreference = RoutePreference.any
    public override init() {}
    public func copy(with zone: NSZone? = nil) -> Any {
      let copy = Request()
      copy.source = source; copy.destination = destination; copy.transportType = transportType; copy.requestsAlternateRoutes = requestsAlternateRoutes
      copy.departureDate = departureDate; copy.arrivalDate = arrivalDate; copy.tollPreference = tollPreference; copy.highwayPreference = highwayPreference
      return copy
    }
  }
  /*@objc(MKDirectionsResponse)*/ /*@objcMembers*/ public final class Response: NSObject, @unchecked Sendable {
    public let source: MKMapItem, destination: MKMapItem, routes: [MKRoute]
    init(source: MKMapItem, destination: MKMapItem, routes: [MKRoute]) { self.source = source; self.destination = destination; self.routes = routes }
  }
  /*@objc(MKETAResponse)*/ /*@objcMembers*/ public final class ETAResponse: NSObject, @unchecked Sendable {
    public let source: MKMapItem, destination: MKMapItem, expectedTravelTime: TimeInterval, distance: CLLocationDistance
    public let expectedArrivalDate: Date, expectedDepartureDate: Date, transportType: MKDirectionsTransportType
    init(_ response: Response, _ request: Request) {
      let route = response.routes[0]
      source = response.source; destination = response.destination; expectedTravelTime = route.expectedTravelTime; distance = route.distance; transportType = route.transportType
      expectedDepartureDate = request.departureDate ?? request.arrivalDate?.addingTimeInterval(-route.expectedTravelTime) ?? Date()
      expectedArrivalDate = expectedDepartureDate.addingTimeInterval(route.expectedTravelTime)
    }
  }
  public typealias DirectionsHandler = (Response?, (any Error)?) -> Void
  public typealias ETAHandler = (ETAResponse?, (any Error)?) -> Void
  private let lookup = Lookup(), request: Request
  public var isCalculating: Bool { lookup.isRunning }
  public init(request: Request) { self.request = request.copy() as! Request }
  /*@objc(calculateDirectionsWithCompletionHandler:)*/ public func calculate(completionHandler: @escaping DirectionsHandler) {
    let request = request
    let source = request.source, destination = request.destination
    lookup.run { () -> (Travel, [Route]) in
      guard let travel = request.transportType.travel, let a = source?.placemark.coordinate, let b = destination?.placemark.coordinate, CLLocationCoordinate2DIsValid(a), CLLocationCoordinate2DIsValid(b) else { throw MapFailure.notFound }
      return (travel, try Routes.find(from: World.place(latitude: a.latitude, longitude: a.longitude), to: World.place(latitude: b.latitude, longitude: b.longitude), by: travel, alternatives: request.requestsAlternateRoutes, avoidsHighways: request.highwayPreference == .avoid))
    } _: { result in
      switch result {
      case .success(let (travel, routes))?:
        let type: MKDirectionsTransportType = travel == .driving ? .automobile : travel == .walking ? .walking : .cycling
        completionHandler(Response(source: source!, destination: destination!, routes: routes.map { MKRoute($0, type) }), nil)
      case .failure(let error)?: completionHandler(nil, MKError(error, missing: .directionsNotFound))
      case nil: completionHandler(nil, MKError(.unknown))
      }
    }
  }
  /*@objc(calculateETAWithCompletionHandler:)*/ public func calculateETA(completionHandler: @escaping ETAHandler) {
    let request = request
    calculate { response, error in completionHandler(response.map { ETAResponse($0, request) }, error) }
  }
  /*@nonobjc*/ public func calculate() async throws -> Response {
    try await withTaskCancellationHandler {
      try await withCheckedThrowingContinuation { next in calculate { next.resume(with: $0.map { .success($0) } ?? .failure($1 ?? MKError(.unknown))) } }
    } onCancel: { cancel() }
  }
  /*@nonobjc*/ public func calculateETA() async throws -> ETAResponse { try await ETAResponse(calculate(), request) }
  public func cancel() { lookup.cancel() }
}
