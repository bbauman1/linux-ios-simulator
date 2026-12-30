@_spi(Host) import SwiftUI
import UIKit

/// A key of SwiftUI's environment that takes its value from UIKit's traits, unless a view around sets one.
/// Values set in SwiftUI don't reach the traits of the UIKit views inside: `write` isn't called.
public protocol UITraitBridgedEnvironmentKey: EnvironmentKey {
    static func read(from traitCollection: UITraitCollection) -> Value
    static func write(to mutableTraits: inout any UIMutableTraits, value: Value)
}
@MainActor enum BridgedValues {
    /// Most keys aren't bridged, and all of them come by here, so what was found is kept.
    private static var known: [ObjectIdentifier: (any UITraitBridgedEnvironmentKey.Type)?] = [:]
    private(set) static var areUsed = false
    static let install: Void = {
        EnvironmentValues.bridged = { key, environment in
            guard Thread.isMainThread else { return nil }
            nonisolated(unsafe) var value: Any?
            nonisolated(unsafe) let environment = environment
            MainActor.assumeIsolated { value = read(key, environment) }
            return value
        }
    }()
    private static func read(_ key: any EnvironmentKey.Type, _ environment: EnvironmentValues) -> Any? {
        let id = ObjectIdentifier(key), bridged: (any UITraitBridgedEnvironmentKey.Type)?
        if let found = known[id] { bridged = found } else { bridged = key as? any UITraitBridgedEnvironmentKey.Type; known[id] = .some(bridged) }
        guard let bridged else { return nil }
        areUsed = true
        return value(bridged, environment._uiHost.view?.traitCollection ?? .current)
    }
    private static func value<K: UITraitBridgedEnvironmentKey>(_ key: K.Type, _ traits: UITraitCollection) -> Any { key.read(from: traits) }
}

extension ProjectionTransform {
    /// A layer's transform for a flat view: the third row and column don't matter to it.
    public init(_ m: CATransform3D) { self.init(); (m11, m12, m13, m21, m22, m23, m31, m32, m33) = (m.m11, m.m12, m.m14, m.m21, m.m22, m.m24, m.m41, m.m42, m.m44) }
}
