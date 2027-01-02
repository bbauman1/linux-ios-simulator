import SimObjC
// Overrides that an app writes in an extension of one of UIKit's own classes, as Objective-C categories allow:
//     extension UINavigationController { open override func viewDidLoad() { super.viewDidLoad(); … } }
// They replace the method for every object of the class. `super` in them is the framework's own version, also where the class
// itself has one. (On iOS that would skip it.) Methods work with up to two arguments that are objects or whole numbers, and two points, sizes
// or numbers with a point. None with a rectangle. In a framework's class that is written in Swift, as PKCanvasView, they answer UIKit, which asks for
// touches and sizes, but not Swift code that calls the method of such an object directly.

public struct _SIMRaw {
    enum Value { case whole(Int), number(Double), pair(Double, Double) }
    let values: [Value]
    public func callAsFunction<V>(_ i: Int) -> V {
        let v: Int
        switch values[i] {
        case .whole(let n): v = n
        case .number(let n):
            if let n = n as? V ?? CGFloat(n) as? V { return n }
            fatalError("The method expects \(V.self) and got a number")
        case .pair(let x, let y):
            if let p = CGPoint(x: x, y: y) as? V ?? CGSize(width: x, height: y) as? V ?? UIOffset(horizontal: x, vertical: y) as? V { return p }
            fatalError("The method expects \(V.self) and got a point")
        }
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
    let run: (AnyObject, _SIMRaw) -> Any?, shape: [UInt8]
    init(_ shape: [UInt8], _ run: @escaping (AnyObject, _SIMRaw) -> Any?) { self.run = run; self.shape = shape }
    func call(_ o: AnyObject, _ whole: [Int], _ f: UnsafeMutablePointer<Double>) -> Int {
        var i = 0, d = 0
        let result = run(o, _SIMRaw(values: shape.dropFirst().map { kind in
            switch kind {
            case UInt8(ascii: "d"): d += 1; return .number(f[d - 1])
            case UInt8(ascii: "p"): d += 2; return .pair(f[d - 2], f[d - 1])
            default: i += 1; return .whole(whole[i - 1])
            }
        }))
        guard shape[0] == UInt8(ascii: "d") || shape[0] == UInt8(ascii: "p") else { return _raw(result) }
        switch result {
        case let p as CGPoint: (f[0], f[1]) = (p.x, p.y)
        case let s as CGSize: (f[0], f[1]) = (s.width, s.height)
        case let n as CGFloat: f[0] = n
        case let n as Double: f[0] = n
        default: break
        }
        return 0
    }
}
nonisolated(unsafe) private var descriptions: [ObjectIdentifier: (AnyObject) -> Any?] = [:]
nonisolated(unsafe) private var describing: Set<ObjectIdentifier> = []

public func _simExtend<T: _SIMObject>(_ type: T.Type, _ name: String, _ f: @escaping @MainActor (T, _SIMRaw) -> Any?) {
    let f = unsafeBitCast(f, to: ((T, _SIMRaw) -> Any?).self), run: (AnyObject, _SIMRaw) -> Any? = { f($0 as! T, $1) }
    if name == "description" { descriptions[ObjectIdentifier(type)] = { run($0, _SIMRaw(values: [])) }; return }
    guard let s = _classes.selector(name, of: type) else { return print("tapsim: the override of \(name) in an extension of \(type) is not used, because that method doesn't exist here") }
    let c = _classes.objc(for: type)
    guard let shape = so_shape(c, s) else { return print("tapsim: the override of \(name) in an extension of \(type) is not used, because a method with such arguments can't be replaced from an extension here") }
    defer { free(shape) }
    so_extend(c, s, { context, o, a, b, f in
        guard let o = _fromAny(o) as AnyObject? else { return 0 }
        return Unmanaged<_Extension>.fromOpaque(context).takeUnretainedValue().call(o, [a, b], f)
    }, Unmanaged.passRetained(_Extension([UInt8](UnsafeBufferPointer(start: UnsafeRawPointer(shape).assumingMemoryBound(to: UInt8.self), count: strlen(shape))), run)).toOpaque())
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
    let action = CATransaction.disableActions() ? nil : layer.action(forKey: key)
    layer.setValue(value, forKey: key)
    action?.run(forKey: key, object: layer, arguments: nil)
    if type(of: layer).needsDisplay(forKey: key) { layer.setNeedsDisplay() }
}
