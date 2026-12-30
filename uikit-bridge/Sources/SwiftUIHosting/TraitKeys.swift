import SwiftUI
import UIKit

/// An environment value that follows a UIKit trait. `read` gives the value wherever no SwiftUI view set one.
/// `write` isn't called yet: values set in SwiftUI don't reach the traits of UIKit views inside.
public protocol UITraitBridgedEnvironmentKey: EnvironmentKey {
    static func read(from traitCollection: UITraitCollection) -> Value
    static func write(to mutableTraits: inout UIMutableTraits, value: Value)
}
extension UITraitBridgedEnvironmentKey {
    public static func _unsetValue(in environment: EnvironmentValues) -> Value { environment[HostTraits.self].map { read(from: $0) } ?? defaultValue }
}

/// The traits of the UIKit view around the SwiftUI views
struct HostTraits: EnvironmentKey { static var defaultValue: UITraitCollection? { nil } }
