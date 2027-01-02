// The names of Apple's StateReporting, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("StateReporting: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class StateReporter: NSObject, @unchecked Sendable {
  open var domain: String = ""
}
public protocol ReportableMetadata {
  var metadataDictionary: [String : ReportableMetadataValue] { get }
}
extension ReportableMetadata {
  public var metadataDictionary: [String : ReportableMetadataValue] { [:] }
}
public enum ReportableMetadataValue: Sendable, Codable {
  case date(Date)
  case floatingPoint(Double)
  case integer(Int128)
  case string(String)
}
