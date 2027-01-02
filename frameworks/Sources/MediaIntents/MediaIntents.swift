// The names of Apple's MediaIntents, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("MediaIntents: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct AudioSearch: @unchecked Sendable {
  public var criteria: AudioSearch.Criteria = .unspecified
  public init(criteria: AudioSearch.Criteria) { self.criteria = criteria }
  public init(criteria: AudioSearch.Criteria, spotlightSearchResults: [Never]) { self.criteria = criteria }
  init() {}
}
extension AudioSearch { public enum Criteria: Sendable {
  case searchQuery(String)
  case unspecified
  case url([URL])
} }
public struct VideoSearch: @unchecked Sendable, Codable {
  public var criteria: VideoSearch.Criteria = .unspecified
  public init(criteria: VideoSearch.Criteria) { self.criteria = criteria }
  init() {}
}
extension VideoSearch { public enum Criteria: Sendable, Codable {
  case searchQuery(String)
  case unspecified
  case urls([URL])
} }
