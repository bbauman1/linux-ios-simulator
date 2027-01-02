import SimObjC
// Overrides that an app writes in an extension of one of UIKit's own classes, as Objective-C categories allow:
//     extension UINavigationController { open override func viewDidLoad() { super.viewDidLoad(); … } }
// They replace the method for every object of the class. `super` in them is the framework's own version, also where the class
// itself has one. (On iOS that would skip it.) Methods with up to two arguments work, and none with floating-point numbers or structs.

public struct _SIMRaw {
    let values: [Int]
    public func callAsFunction<V>(_ i: Int) -> V {
        let v = values[i]
        if V.self == Bool.self { return (v & 0xff != 0) as! V }
        if let n = (v as? V) ?? (UInt(bitPattern: v) as? V) { return n }
        if let t = V.self as? any RawRepresentable.Type, let e = _case(t, v) as? V { return e }
        let o = _fromAny(_P(bitPattern: v))
        if let o = o as? V { return o }
        fatalError("The method expects \(V.self) and got \(o.map { "\(type(of: $0))" } ?? "nil")")
    }
}
private func _case<T: RawRepresentable>(_ t: T.Type, _ v: Int) -> Any? { ((v as? T.RawValue) ?? (UInt(bitPattern: v) as? T.RawValue)).flatMap(T.init(rawValue:)) }
private func _raw(_ v: Any?) -> Int {
    switch v {
    case nil: return 0
    case let v as Bool: return v ? 1 : 0
    case let v as Int: return v
    case let v as UInt: return Int(bitPattern: v)
    case let v as any RawRepresentable where v.rawValue is Int || v.rawValue is UInt: return _raw(v.rawValue)
    default: return Int(bitPattern: _returned_any(v))
    }
}
private final class _Extension {
    let run: (AnyObject, _SIMRaw) -> Any?
    init(_ run: @escaping (AnyObject, _SIMRaw) -> Any?) { self.run = run }
}
nonisolated(unsafe) private var descriptions: [ObjectIdentifier: (AnyObject) -> Any?] = [:]
nonisolated(unsafe) private var describing: Set<ObjectIdentifier> = []

public func _simExtend<T: _SIMObject>(_ type: T.Type, _ name: String, _ f: @escaping @MainActor (T, _SIMRaw) -> Any?) {
    let f = unsafeBitCast(f, to: ((T, _SIMRaw) -> Any?).self), run: (AnyObject, _SIMRaw) -> Any? = { f($0 as! T, $1) }
    if name == "description" { descriptions[ObjectIdentifier(type)] = { run($0, _SIMRaw(values: [])) }; return }
    guard let s = _classes.selector(name, of: type) else { return print("tapsim: the override of \(name) in an extension of \(type) is not used, because that method doesn't exist here") }
    so_extend(_classes.objc(for: type), s, { context, o, a, b in
        guard let o = _fromAny(o) as AnyObject? else { return 0 }
        return _raw(Unmanaged<_Extension>.fromOpaque(context).takeUnretainedValue().run(o, _SIMRaw(values: [a, b])))
    }, Unmanaged.passRetained(_Extension(run)).toOpaque())
}
/// What an extension of the class, or of one above it, gives as the description.
func _ownDescription(_ o: _SIMObject) -> String? {
    guard !descriptions.isEmpty, describing.insert(ObjectIdentifier(o)).inserted else { return nil }
    defer { describing.remove(ObjectIdentifier(o)) }
    var c: AnyClass? = type(of: o)
    while let k = c { if let f = descriptions[ObjectIdentifier(k)] { return f(o) as? String }; c = _getSuperclass(k) }
    return nil
}

/// An app's own animatable property of a layer, which it declares with @NSManaged. The layer keeps the value under the property's name.
public func _simLayerValue<T>(_ layer: CALayer, _ key: String) -> T {
    let value = layer.value(forKey: key)
    if let value = value as? T { return value }
    let number = (value as? NSNumber)?.doubleValue ?? 0
    switch T.self {
    case is CGFloat.Type: return CGFloat(number) as! T
    case is Double.Type: return number as! T
    case is Float.Type: return Float(number) as! T
    case is Int.Type: return Int(number) as! T
    case is Bool.Type: return (number != 0) as! T
    case is CGPoint.Type: return CGPoint.zero as! T
    case is CGSize.Type: return CGSize.zero as! T
    case is CGRect.Type: return CGRect.zero as! T
    case let optional as any ExpressibleByNilLiteral.Type: return optional.init(nilLiteral: ()) as! T
    default: fatalError("\(type(of: layer)).\(key) has no value yet")
    }
}
public func _simSetLayerValue<T>(_ layer: CALayer, _ value: T, _ key: String) {
    // A copy of what shows right now has no actions. Lottie asks for that copy in `action(forKey:)`.
    if layer.model() != layer { layer.setValue(value, forKey: key); return }
    let action = CATransaction.disableActions() ? nil : layer.action(forKey: key)
    layer.setValue(value, forKey: key)
    action?.run(forKey: key, object: layer, arguments: nil)
    if type(of: layer).needsDisplay(forKey: key) { layer.setNeedsDisplay() }
}
