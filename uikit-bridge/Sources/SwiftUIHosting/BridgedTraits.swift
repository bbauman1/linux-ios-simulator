@_spi(Host) import SwiftUI
import UIKit

/// A value of SwiftUI's environment that comes from UIKit's traits, and goes on to the UIKit views inside.
public protocol UITraitBridgedEnvironmentKey: EnvironmentKey {
    static func read(from traitCollection: UITraitCollection) -> Value
    static func write(to mutableTraits: inout any UIMutableTraits, value: Value)
}
extension EnvironmentValues {
    /// Chosen over SwiftUI's own subscript for such keys. What a view sets with `environment` counts before the traits.
    public subscript<K: UITraitBridgedEnvironmentKey>(key: K.Type) -> K.Value {
        get {
            if let set = self[SetTrait<K>.self] { return set.value }
            return MainActor.assumeIsolated { K.read(from: _uiHost.view?.traitCollection ?? UITraitCollection.current) }
        }
        set {
            self[SetTrait<K>.self] = SetTrait<K>.Box(value: newValue)
            self[SetTraits.self][ObjectIdentifier(key)] = { K.write(to: &$0, value: newValue) }
        }
    }
    /// Hands what was set to the traits of a UIKit view, and takes back what was set `before` and isn't any more. Returns the traits that it set.
    @MainActor func _writeTraits(to view: UIView, before: [UITrait]) -> [UITrait] {
        let writes = self[SetTraits.self].values
        guard !writes.isEmpty || !before.isEmpty else { return [] }
        let set = _simTraits { for write in writes { write(&$0) } }
        for trait in before where !set.contains(where: { $0 == trait }) { view.traitOverrides.remove(trait) }
        var traits: any UIMutableTraits = view.traitOverrides
        for write in writes { write(&traits) }
        return set
    }
}
private struct SetTrait<K: UITraitBridgedEnvironmentKey>: EnvironmentKey {
    struct Box { let value: K.Value }
    static var defaultValue: Box? { nil }
}
private struct SetTraits: EnvironmentKey {
    static var defaultValue: [ObjectIdentifier: (inout any UIMutableTraits) -> Void] { [:] }
}
private struct TraitChanges: EnvironmentKey { static var defaultValue: Int { 0 } }
extension EnvironmentValues {
    /// Goes up when the traits around a hosting view change, so that views read them again.
    var _traitChanges: Int { get { self[TraitChanges.self] } set { self[TraitChanges.self] = newValue } }
}
