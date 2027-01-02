// The names of Apple's AVSystemRouting, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import AVFoundation
import UniformTypeIdentifiers

func _missing<T>(_ what: String = #function) -> T { fatalError("AVSystemRouting: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class AVSystemRouteController: NSObject, @unchecked Sendable {
  public static let shared: AVSystemRouteController = AVSystemRouteController()
  public static var supportedExtensionAvailable: Bool { false }
  open func addObserver(_ a: any AVSystemRouteControllerObserver) -> Bool { false }
  open func removeObserver(_ a: any AVSystemRouteControllerObserver) {  }
}
public protocol AVSystemRouteControllerObserver {
  func systemRouteController(_ a: AVSystemRouteController, handle: AVSystemRouteEvent) async -> Bool
}
extension AVSystemRouteControllerObserver {
  public func systemRouteController(_ a: AVSystemRouteController, handle: AVSystemRouteEvent) async -> Bool { false }
}
open class AVSystemRouteEvent: NSObject, @unchecked Sendable {
  open var reason: AVSystemRouteEvent.Reason = .activate
  private var _route: AVSystemRoute?; open var route: AVSystemRoute { get { if let it = _route { return it }; let it: AVSystemRoute = AVSystemRoute(); _route = it; return it } set { _route = newValue } }
}
extension AVSystemRouteEvent { public enum Reason: Sendable {
  case activate
  case deactivate
} }
open class AVSystemRoute: NSObject, @unchecked Sendable {
  private var _protocolType: UTType?; open var protocolType: UTType { get { if let it = _protocolType { return it }; let it: UTType = .data; _protocolType = it; return it } set { _protocolType = newValue } }
  private var _routeDataChannel: AVSystemRoute.DataChannel?; open var routeDataChannel: AVSystemRoute.DataChannel { get { if let it = _routeDataChannel { return it }; let it: AVSystemRoute.DataChannel = AVSystemRoute.DataChannel(); _routeDataChannel = it; return it } set { _routeDataChannel = newValue } }
  open var routeDisplayName: String = ""
  open var routeSymbolName: String = ""
  open func addSession(_ a: AVSystemRouteSession) -> Bool { false }
  open func removeSession(_ a: AVSystemRouteSession) {  }
}
extension AVSystemRoute { open class DataChannel: NSObject, @unchecked Sendable {
  open var dataDelegate: (any AVSystemRouteDataDelegate)? = nil
  open func send(_ a: Data) async throws { throw _unavailable() }
} }
extension AVSystemRoute { public enum LaunchMode: Sendable {
  case application
  case player
} }
open class AVSystemRouteSession: NSObject, @unchecked Sendable {
  public convenience init(url: URL, mode: AVSystemRoute.LaunchMode) { self.init() }
  open func start() async throws -> AVSystemRouteMediaSession { throw _unavailable() }
  open func stop() {  }
}
open class AVSystemRouteMediaSession: NSObject, @unchecked Sendable {
  open var dataChannel: AVSystemRoute.DataChannel? = nil
}
public protocol AVSystemRouteDataDelegate: NSObjectProtocol {
  func receive(_ a: Data) async throws
}
extension AVSystemRouteDataDelegate {
  public func receive(_ a: Data) async throws { throw _unavailable() }
}
public struct AVSystemRoutingError: CustomNSError, Hashable, Sendable, LocalizedError {
  public let code: Code; public var userInfo: [String: String] = [:]
  public init(_ code: Code, userInfo: [String: String] = [:]) { self.code = code; self.userInfo = userInfo }
  public static var errorDomain: String { "AVSystemRoutingErrorDomain" }
  public var errorCode: Int { Int(code.rawValue) }
  public var errorUserInfo: [String: Any] { userInfo }
  public static var connectionFailed: AVSystemRoutingError.Code { .connectionFailed }
}
extension AVSystemRoutingError { public enum Code: Int, Sendable {
  /// `catch AVSystemRoutingError.name`
  public static func ~= (code: Code, error: any Error) -> Bool { (error as? AVSystemRoutingError)?.code == code }
  case connectionFailed
} }
