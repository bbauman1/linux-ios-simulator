// The names of Apple's AdAttributionKit, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AdAttributionKit: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AppImpression: Hashable, Identifiable, @unchecked Sendable {
  public var adNetworkID: String = ""
  public var advertisedItemID: UInt64 = 0
  public var compactJWSRepresentation: String = ""
  public var eligibleForReengagement: Bool = false
  public var id: UUID = UUID()
  public var keyID: String = ""
  public var publisherItemID: UInt64 = 0
  public var sourceID: Int = 0
  public var timestamp: Date = Date(timeIntervalSince1970: 0)
  public static var isSupported: Bool { false }
  public init(compactJWS: String) async throws {  }
  init() {}
  public func beginView() async throws { throw _unavailable() }
  public func endView() async throws { throw _unavailable() }
  public func handleView() async throws { throw _unavailable() }
  public func handleTap() async throws { throw _unavailable() }
  public func handleTap(reengagementURL: URL) async throws { throw _unavailable() }
}
public struct Postback: @unchecked Sendable {
  public static var isSupported: Bool { false }
  public static var reengagementOpenURLParameter: String { "" }
  init() {}
  public static func updateConversionValue(_ a: PostbackUpdate) async throws { throw _unavailable() }
  public static func updateConversionValue(_ a: Int, coarseConversionValue: CoarseConversionValue, lockPostback: Bool) async throws { throw _unavailable() }
  public static func updateConversionValue(_ a: Int, lockPostback: Bool) async throws { throw _unavailable() }
}
public struct PostbackUpdate: @unchecked Sendable {
  public var coarseConversionValue: CoarseConversionValue? = nil
  public var conversionTag: String? = nil
  public var conversionTypes: [PostbackUpdate.ConversionType]? = nil
  public var fineConversionValue: Int = 0
  public var lockPostback: Bool = false
  public init(fineConversionValue: Int, lockPostback: Bool, coarseConversionValue: CoarseConversionValue? = nil, conversionTypes: [PostbackUpdate.ConversionType]? = nil) { self.fineConversionValue = fineConversionValue; self.lockPostback = lockPostback; self.coarseConversionValue = coarseConversionValue; self.conversionTypes = conversionTypes }
  public init(fineConversionValue: Int, lockPostback: Bool, conversionTag: String, coarseConversionValue: CoarseConversionValue? = nil, conversionTypes: [PostbackUpdate.ConversionType]? = nil) { self.fineConversionValue = fineConversionValue; self.lockPostback = lockPostback; self.conversionTag = conversionTag; self.coarseConversionValue = coarseConversionValue; self.conversionTypes = conversionTypes }
  init() {}
}
extension PostbackUpdate { public enum ConversionType: String, Sendable {
  case install
  case reengagement
} }
public enum CoarseConversionValue: String, Sendable, Codable {
  case high
  case low
  case medium
}
public enum AdAttributionKitError: Swift.Error, Sendable {
  case conversionTagNotSupported
  case impressionExpired
  case invalidConversionTag
  case invalidImpressionJWSComponents
  case invalidImpressionJWSHeader
  case invalidImpressionJWSPayload
  case invalidImpressionJWSSignature
  case missingAttributionView
  case unknown
}
