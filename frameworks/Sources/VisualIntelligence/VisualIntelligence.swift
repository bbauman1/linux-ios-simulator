// The names of Apple's VisualIntelligence, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
import CoreVideo

func _missing<T>(_ what: String = #function) -> T { fatalError("VisualIntelligence: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

public struct SemanticContentDescriptor: @unchecked Sendable, Codable {
  public var labels: [String] = []
  /// What the camera sees.
  public var pixelBuffer: CVReadOnlyPixelBuffer? { nil }
  init() {}
}
