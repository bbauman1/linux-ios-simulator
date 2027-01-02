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
    public static var identifier: String { String(reflecting: Self.self) }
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
public enum UITraitUserInterfaceIdiom: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceIdiom { .unspecified }; static var _key: String { "userInterfaceIdiom" } }
public enum UITraitDisplayGamut: UITraitDefinition, _SystemTrait { public static var defaultValue: UIDisplayGamut { .unspecified }; static var _key: String { "displayGamut" } }
public enum UITraitLegibilityWeight: UITraitDefinition, _SystemTrait { public static var defaultValue: UILegibilityWeight { .unspecified }; static var _key: String { "legibilityWeight" } }
public enum UITraitAccessibilityContrast: UITraitDefinition, _SystemTrait { public static var defaultValue: UIAccessibilityContrast { .unspecified }; static var _key: String { "accessibilityContrast" } }
public enum UITraitForceTouchCapability: UITraitDefinition, _SystemTrait { public static var defaultValue: UIForceTouchCapability { .unknown }; static var _key: String { "forceTouchCapability" } }
public enum UITraitActiveAppearance: UITraitDefinition, _SystemTrait { public static var defaultValue: UIUserInterfaceActiveAppearance { .unspecified }; static var _key: String { "activeAppearance" } }
public enum UITraitSceneCaptureState: UITraitDefinition, _SystemTrait { public static var defaultValue: UISceneCaptureState { .unspecified }; static var _key: String { "sceneCaptureState" } }

public enum UITraitVerticalBarEdge: UITraitDefinition, _SystemTrait { public static var defaultValue: UIVerticalBarEdge { .unspecified }; static var _key: String { "verticalBarEdge" } }
public enum UITraitTabAccessoryEnvironment: UITraitDefinition, _SystemTrait { public static var defaultValue: UITabAccessory.Environment { .unspecified }; static var _key: String { "tabAccessoryEnvironment" } }

private func _key(_ t: any UITraitDefinition.Type) -> String { (t as? any _SystemTrait.Type)?._key ?? t.identifier }
private func _keys(_ traits: [UITrait]) -> [String] { traits.map(_key) }

/// Objective-C keeps a number in place of the value of an app's own trait. Equal values get the same number, so that it can tell what changed.
enum _TraitValues {
    nonisolated(unsafe) static var values: [Any] = [], numbers: [AnyHashable: Int] = [:]
    static let lock = NSLock()
    /// The app's own traits that have ever had a value.
    nonisolated(unsafe) static var own: [String: UITrait] = [:]
    static func saw(_ t: UITrait) { lock.lock(); own[t.identifier] = t; lock.unlock() }
    static func number(_ v: Any) -> Int {
        lock.lock(); defer { lock.unlock() }
        let hashable = v as? AnyHashable
        if let hashable, let n = numbers[hashable] { return n }
        values.append(v)
        if let hashable { numbers[hashable] = values.count - 1 }
        return values.count - 1
    }
    static func value<T>(_ n: Any?) -> T? {
        guard let n = (n as? NSNumber)?.intValue ?? (n as? Int) else { return nil }
        lock.lock(); defer { lock.unlock() }
        return values[n] as? T
    }
}
public protocol UIMutableTraits {
    var userInterfaceStyle: UIUserInterfaceStyle { get set }
    var userInterfaceLevel: UIUserInterfaceLevel { get set }
    var userInterfaceIdiom: UIUserInterfaceIdiom { get set }
    var horizontalSizeClass: UIUserInterfaceSizeClass { get set }
    var verticalSizeClass: UIUserInterfaceSizeClass { get set }
    var displayScale: CGFloat { get set }
    var layoutDirection: UITraitEnvironmentLayoutDirection { get set }
    var accessibilityContrast: UIAccessibilityContrast { get set }
    var legibilityWeight: UILegibilityWeight { get set }
    var preferredContentSizeCategory: UIContentSizeCategory { get set }
    subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value { get set }
}
extension UITraitOverrides: UIMutableTraits {
    private static let paths: [String: AnyKeyPath] = [
        "userInterfaceStyle": \UITraitOverrides.userInterfaceStyle, "userInterfaceLevel": \UITraitOverrides.userInterfaceLevel, "horizontalSizeClass": \UITraitOverrides.horizontalSizeClass,
        "verticalSizeClass": \UITraitOverrides.verticalSizeClass, "displayScale": \UITraitOverrides.displayScale, "layoutDirection": \UITraitOverrides.layoutDirection,
        "accessibilityContrast": \UITraitOverrides.accessibilityContrast, "legibilityWeight": \UITraitOverrides.legibilityWeight, "preferredContentSizeCategory": \UITraitOverrides.preferredContentSizeCategory]
    public subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value {
        get {
            if let s = trait as? any _SystemTrait.Type { return Self.paths[s._key].flatMap { self[keyPath: $0] as? T.Value } ?? trait.defaultValue }
            return _TraitValues.value(simValue(forTrait: trait.identifier)) ?? trait.defaultValue
        }
        set {
            if let s = trait as? any _SystemTrait.Type, let p = Self.paths[s._key] as? ReferenceWritableKeyPath<UITraitOverrides, T.Value> { self[keyPath: p] = newValue; return }
            if let s = trait as? any _SystemTrait.Type { if let n = (newValue as? any RawRepresentable)?.rawValue as? Int { simSetValue(NSNumber(value: n), forTrait: s._key) }; return }
            _TraitValues.saw(trait)
            simSetValue(_TraitValues.number(newValue), forTrait: trait.identifier)
        }
    }
    public func contains(_ trait: UITrait) -> Bool { simValue(forTrait: _key(trait)) != nil }
    public func remove(_ trait: UITrait) { simSetValue(nil, forTrait: _key(trait)) }
}
extension UITraitCollection {
    public convenience init(mutations: (inout any UIMutableTraits) -> Void) {
        let o = UITraitOverrides()
        var m: any UIMutableTraits = o
        mutations(&m)
        self.init(simTraits: o)
    }
    public func modifyingTraits(_ mutations: (inout any UIMutableTraits) -> Void) -> UITraitCollection {
        let o = UITraitOverrides()
        var m: any UIMutableTraits = o
        mutations(&m)
        return simApplying(o)
    }
    private static let paths: [String: AnyKeyPath] = [
        "userInterfaceStyle": \UITraitCollection.userInterfaceStyle, "userInterfaceLevel": \UITraitCollection.userInterfaceLevel, "horizontalSizeClass": \UITraitCollection.horizontalSizeClass,
        "verticalSizeClass": \UITraitCollection.verticalSizeClass, "displayScale": \UITraitCollection.displayScale, "layoutDirection": \UITraitCollection.layoutDirection,
        "accessibilityContrast": \UITraitCollection.accessibilityContrast, "legibilityWeight": \UITraitCollection.legibilityWeight, "preferredContentSizeCategory": \UITraitCollection.preferredContentSizeCategory,
        "userInterfaceIdiom": \UITraitCollection.userInterfaceIdiom, "displayGamut": \UITraitCollection.displayGamut, "forceTouchCapability": \UITraitCollection.forceTouchCapability,
        "activeAppearance": \UITraitCollection.activeAppearance, "sceneCaptureState": \UITraitCollection.sceneCaptureState,
        "verticalBarEdge": \UITraitCollection.verticalBarEdge, "tabAccessoryEnvironment": \UITraitCollection.tabAccessoryEnvironment]
    public subscript<T: UITraitDefinition>(trait: T.Type) -> T.Value {
        if let s = trait as? any _SystemTrait.Type { return self[keyPath: Self.paths[s._key]!] as! T.Value }
        return _TraitValues.value(simValue(trait.identifier)) ?? trait.defaultValue
    }
}
private let _systemTraits: [UITrait] = [
    UITraitUserInterfaceStyle.self, UITraitUserInterfaceLevel.self, UITraitPreferredContentSizeCategory.self, UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self, UITraitLayoutDirection.self,
    UITraitDisplayScale.self, UITraitUserInterfaceIdiom.self, UITraitDisplayGamut.self, UITraitLegibilityWeight.self, UITraitAccessibilityContrast.self, UITraitForceTouchCapability.self,
    UITraitActiveAppearance.self, UITraitSceneCaptureState.self, UITraitVerticalBarEdge.self, UITraitTabAccessoryEnvironment.self]
/// The traits that `mutations` gives a value.
public func _simTraits(setBy mutations: (inout any UIMutableTraits) -> Void) -> [UITrait] {
    let o = UITraitOverrides()
    var m: any UIMutableTraits = o
    mutations(&m)
    _TraitValues.lock.lock(); let own = Array(_TraitValues.own.values); _TraitValues.lock.unlock()
    return (_systemTraits + own).filter(o.contains)
}
extension UITraitCollection {
    public convenience init<T: UITraitDefinition>(_ trait: T.Type, value: T.Value) { self.init(mutations: { $0[trait] = value }) }
    public func replacing<T: UITraitDefinition>(_ trait: T.Type, value: T.Value) -> UITraitCollection { modifyingTraits { $0[trait] = value } }
    public func changedTraits(from traitCollection: UITraitCollection?) -> [UITrait] {
        _TraitValues.lock.lock(); let own = _TraitValues.own.values.sorted { $0.identifier < $1.identifier }; _TraitValues.lock.unlock()
        return (_systemTraits + own).filter { t in
            let a = simValue(_key(t)) as? NSObject, b = traitCollection?.simValue(_key(t)) as? NSObject
            return a != b
        }
    }
}
@MainActor public protocol UITraitChangeObservable {}
extension UIView: UITraitChangeObservable {}
extension UIViewController: UITraitChangeObservable {}
extension UIWindowScene: UITraitChangeObservable {}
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
extension UIWindowScene {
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
extension UITraitChangeObservable where Self: UIWindowScene {
    @_disfavoredOverload @discardableResult public func registerForTraitChanges(_ traits: [UITrait], handler: @escaping @MainActor (_ traitEnvironment: Self, _ previousTraitCollection: UITraitCollection) -> Void) -> any UITraitChangeRegistration {
        simRegister(forTraitKeys: _keys(traits)) { me, old in handler(me as! Self, old) }
    }
}
extension UITraitCollection {
    /// What an app registers for to hear that its colors, its pictures or the place of the vertical bar may have changed.
    public class var systemTraitsAffectingColorAppearance: [UITrait] { [UITraitUserInterfaceIdiom.self, UITraitUserInterfaceStyle.self, UITraitUserInterfaceLevel.self, UITraitDisplayGamut.self, UITraitAccessibilityContrast.self] }
    public class var systemTraitsAffectingImageLookup: [UITrait] {
        systemTraitsAffectingColorAppearance + [UITraitHorizontalSizeClass.self, UITraitVerticalSizeClass.self, UITraitDisplayScale.self, UITraitLayoutDirection.self, UITraitPreferredContentSizeCategory.self, UITraitLegibilityWeight.self]
    }
    public class var systemTraitsAffectingVerticalBarEdge: [UITrait] { [UITraitVerticalBarEdge.self] }
}
