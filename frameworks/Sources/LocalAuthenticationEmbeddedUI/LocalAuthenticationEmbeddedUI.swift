// The names of Apple's LocalAuthenticationEmbeddedUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import LocalAuthentication

func _missing<T>(_ what: String = #function) -> T { fatalError("LocalAuthenticationEmbeddedUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

@preconcurrency @MainActor open class LAAuthenticationView: UIView, @unchecked Sendable {
  private var _context: LAContext?; open var context: LAContext { get { _context ?? _missing() } set { _context = newValue } }
  public convenience init(context: LAContext) { self.init(); self.context = context }
}
// typealias LAPresentationContext
