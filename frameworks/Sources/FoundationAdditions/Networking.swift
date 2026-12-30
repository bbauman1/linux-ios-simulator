import Foundation
import FoundationNetworking

extension URLSessionConfiguration {
  /// Linux Foundation has only the getter. It never waits, so a request without a network fails at once.
  @_disfavoredOverload public var waitsForConnectivity: Bool { get { false } set {} }
}
