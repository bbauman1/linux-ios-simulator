import SimObjC
// Registering for trait changes. Traits are types, so the Objective-C side gets the names of their properties.

public protocol UITraitDefinition {
    associatedtype Value
    static var defaultValue: Value { get }
    static var name: String { get }
    static var identifier: String { get }
    static var affectsColorAppearance: Bool { get }
}
extension UITraitDefinition {
    public static var name: String { "\(Self.self)" }
    public static var identifier: String { "\(Self.self)" }
    public static var affectsColorAppearance: Bool { false }
}
public typealias UITrait = any UITraitDefinition.Type
protocol _SystemTrait { static var _key: String { get } }
public enum UITraitUserInterfaceStyle: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceStyle { .unspecified }; static var _key: String { "userInterfaceStyle" } }
public enum UITraitUserInterfaceLevel: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceLevel { .unspecified }; static var _key: String { "userInterfaceLevel" } }
public enum UITraitPreferredContentSizeCategory: UITraitDefinition, _SystemTrait { public static var defaultValue: UIContentSizeCategory { .unspecified }; static var _key: String { "preferredContentSizeCategory" } }
public enum UITraitHorizontalSizeClass: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceSizeClass { .unspecified }; static var _key: String { "horizontalSizeClass" } }
public enum UITraitVerticalSizeClass: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceSizeClass { .unspecified }; static var _key: String { "verticalSizeClass" } }
public enum UITraitLayoutDirection: UITraitDefinition, _SystemTrait { public static var defaultValue: UITraitEnvironmentLayoutDirection { .unspecified }; static var _key: String { "layoutDirection" } }
public enum UITraitDisplayScale: UITraitDefinition, _SystemTrait { public static var defaultValue: CGFloat { 0 }; static var _key: String { "displayScale" } }
public enum UITraitLegibilityWeight: UITraitDefinition, _SystemTrait { public static var defaultValue: UILegibilityWeight { .unspecified }; static var _key: String { "legibilityWeight" } }
public enum UITraitAccessibilityContrast: UITraitDefinition, _SystemTrait { public static var defaultValue: UIAccessibilityContrast { .unspecified }; static var _key: String { "accessibilityContrast" } }

/// An app's own traits never change: only the system's can be registered for with an effect.
private func _keys(_ traits: [UITrait]) -> [String] { traits.compactMap { ($0 as? any _SystemTrait.Type)?._key } }
@MainActor public protocol UITraitChangeObservable {}
extension UIView: UITraitChangeObservable {}
extension UIViewController: UITraitChangeObservable {}
extension UIView {
    /// For handlers that name their type, such as `(self: Self, previous: UITraitCollection) in`.
    @discardableResult public func registerForTraitChanges<Environment>(_ traits: [UITrait], handler: @escaping @MainActor (_ traitEnvironment: Environment, _ previousTraitCollection: UITraitCollection) -> Void) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits)) { me, old in handler(me as! Environment, old) }
    }
    @discardableResult public func registerForTraitChanges(_ traits: [UITrait], target: Any, action: Selector) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits), target: target, action: action)
    }
    @discardableResult public func registerForTraitChanges(_ traits: [UITrait], action: Selector) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits), target: nil, action: action)
    }
    public func unregisterForTraitChanges(_ registration: any UITraitChangeRegistration) { simUnregisterTraits(registration) }
}
extension UIViewController {
    /// For handlers that name their type, such as `(self: Self, previous: UITraitCollection) in`.
    @discardableResult public func registerForTraitChanges<Environment>(_ traits: [UITrait], handler: @escaping @MainActor (_ traitEnvironment: Environment, _ previousTraitCollection: UITraitCollection) -> Void) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits)) { me, old in handler(me as! Environment, old) }
    }
    @discardableResult public func registerForTraitChanges(_ traits: [UITrait], target: Any, action: Selector) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits), target: target, action: action)
    }
    @discardableResult public func registerForTraitChanges(_ traits: [UITrait], action: Selector) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits), target: nil, action: action)
    }
    public func unregisterForTraitChanges(_ registration: any UITraitChangeRegistration) { simUnregisterTraits(registration) }
}
extension UITraitChangeObservable where Self: UIView {
    @_disfavoredOverload @discardableResult public func registerForTraitChanges(_ traits: [UITrait], handler: @escaping @MainActor (_ traitEnvironment: Self, _ previousTraitCollection: UITraitCollection) -> Void) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits)) { me, old in handler(me as! Self, old) }
    }
}
extension UITraitChangeObservable where Self: UIViewController {
    @_disfavoredOverload @discardableResult public func registerForTraitChanges(_ traits: [UITrait], handler: @escaping @MainActor (_ traitEnvironment: Self, _ previousTraitCollection: UITraitCollection) -> Void) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits)) { me, old in handler(me as! Self, old) }
    }
}
