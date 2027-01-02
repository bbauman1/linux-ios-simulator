import SimObjC
// The parts of UIKit that Swift sees differently from its headers.

struct _Generated { var name: String; var type: AnyClass; var make: () -> AnyObject; var maker: String?; var entries: [_Entry] }
struct _GeneratedProtocol { var name: String; var type: Any.Type; var matches: (AnyClass) -> Bool; var entries: [_Entry] }
nonisolated(unsafe) let _generatedProtocols = _generatedProtocolList()
func _free(_ f: @escaping @MainActor () -> AnyObject) -> () -> AnyObject { unsafeBitCast(f, to: (() -> AnyObject).self) }
func _enum<E: RawRepresentable>(_: E.Type, _ v: E.RawValue) -> E where E.RawValue: BinaryInteger { E(rawValue: v) ?? E(rawValue: 0)! }
/// What Objective-C gets from an object that is already gone.
func _none<T>() -> T {
    withUnsafeTemporaryAllocation(byteCount: max(MemoryLayout<T>.size, 1), alignment: MemoryLayout<T>.alignment) { b in
        b.initializeMemory(as: UInt8.self, repeating: 0)
        return b.baseAddress!.load(as: T.self)
    }
}
func _metaFramework(_ cls: _P, _ s: _P) -> _P {
    var c = cls
    while so_is_peer_class(c), let up = so_superclass(c) { c = up }
    return so_class_lookup(c, s)
}
func _argument<T>(_ i: Int) -> T {
    let v = _thread.c.arguments[i]
    if let t = v as? T { return t }
    return Optional<Any>.none as! T
}
func _number(_ p: _P) -> NSNumber { NSNumber(value: so_number_double_value(p)) }

/// The decoder that the storyboard loader passes to `init(coder:)`.
/// Views and controllers read what it knows themselves, so an app's own keys aren't in it: they give nil, as on iOS.
final class _Coder: NSCoder {
    let p: _P
    init(p: _P) { self.p = p; super.init() }
    override var allowsKeyedCoding: Bool { true }
    override func containsValue(forKey key: String) -> Bool { false }
    override func decodeObject() -> Any? { nil }
    override func decodeObject(forKey key: String) -> Any? { nil }
    override func decodeObject(of classes: [AnyClass]?, forKey key: String) -> Any? { nil }
    override func decodePropertyList(forKey key: String) -> Any? { nil }
    override func decodeBool(forKey key: String) -> Bool { false }
    override func decodeInteger(forKey key: String) -> Int { 0 }
    override func decodeInt32(forKey key: String) -> Int32 { 0 }
    override func decodeInt64(forKey key: String) -> Int64 { 0 }
    override func decodeFloat(forKey key: String) -> Float { 0 }
    override func decodeDouble(forKey key: String) -> Double { 0 }
}
func _ns(_ c: NSCoder) -> _P? { (c as? _Coder)?.p }
func _coder(_ p: _P) -> NSCoder { _Coder(p: p) }

// MARK: Geometry

public struct UIEdgeInsets: Hashable, Sendable {
    public var top, left, bottom, right: CGFloat
    public init() { self.init(top: 0, left: 0, bottom: 0, right: 0) }
    public init(top: CGFloat, left: CGFloat, bottom: CGFloat, right: CGFloat) { self.top = top; self.left = left; self.bottom = bottom; self.right = right }
    public static let zero = UIEdgeInsets()
}
public struct NSDirectionalEdgeInsets: Hashable, Sendable {
    public var top, leading, bottom, trailing: CGFloat
    public init() { self.init(top: 0, leading: 0, bottom: 0, trailing: 0) }
    public init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) { self.top = top; self.leading = leading; self.bottom = bottom; self.trailing = trailing }
    public static let zero = NSDirectionalEdgeInsets()
}
public struct UIOffset: Hashable, Sendable {
    public var horizontal, vertical: CGFloat
    public init() { self.init(horizontal: 0, vertical: 0) }
    public init(horizontal: CGFloat, vertical: CGFloat) { self.horizontal = horizontal; self.vertical = vertical }
    public static let zero = UIOffset()
}
public struct UIFloatRange: Hashable, Sendable {
    public var minimum, maximum: CGFloat
    public init() { self.init(minimum: 0, maximum: 0) }
    public init(minimum: CGFloat, maximum: CGFloat) { self.minimum = minimum; self.maximum = maximum }
    public static let zero = UIFloatRange(), infinite = UIFloatRange(minimum: -.infinity, maximum: .infinity)
    public var isInfinite: Bool { self == .infinite }
}
/// Where an accessory sits around the pointer: how far out, and at which angle, clockwise from the top.
public struct UIPointerAccessoryPosition: Hashable, Sendable {
    public var offset, angle: CGFloat
    public init() { self.init(offset: 0, angle: 0) }
    public init(offset: CGFloat, angle: CGFloat) { self.offset = offset; self.angle = angle }
    private init(turns: CGFloat) { self.init(offset: 21, angle: turns * .pi / 4) }
    public static let top = Self(turns: 0), topRight = Self(turns: 1), right = Self(turns: 2), bottomRight = Self(turns: 3)
    public static let bottom = Self(turns: 4), bottomLeft = Self(turns: 5), left = Self(turns: 6), topLeft = Self(turns: 7)
}
extension UIPointerAccessory { public typealias Position = UIPointerAccessoryPosition }
extension CGRect {
    public func inset(by i: UIEdgeInsets) -> CGRect {
        CGRect(x: origin.x + i.left, y: origin.y + i.top, width: size.width - i.left - i.right, height: size.height - i.top - i.bottom)
    }
}
public struct CATransform3D: Sendable {
    public var m11, m12, m13, m14, m21, m22, m23, m24, m31, m32, m33, m34, m41, m42, m43, m44: CGFloat
    public init() { m11 = 0; m12 = 0; m13 = 0; m14 = 0; m21 = 0; m22 = 0; m23 = 0; m24 = 0; m31 = 0; m32 = 0; m33 = 0; m34 = 0; m41 = 0; m42 = 0; m43 = 0; m44 = 0 }
    public init(m11: CGFloat, m12: CGFloat, m13: CGFloat, m14: CGFloat, m21: CGFloat, m22: CGFloat, m23: CGFloat, m24: CGFloat,
                m31: CGFloat, m32: CGFloat, m33: CGFloat, m34: CGFloat, m41: CGFloat, m42: CGFloat, m43: CGFloat, m44: CGFloat) {
        self.m11 = m11; self.m12 = m12; self.m13 = m13; self.m14 = m14; self.m21 = m21; self.m22 = m22; self.m23 = m23; self.m24 = m24
        self.m31 = m31; self.m32 = m32; self.m33 = m33; self.m34 = m34; self.m41 = m41; self.m42 = m42; self.m43 = m43; self.m44 = m44
    }
}
extension IndexPath {
    public init(row: Int, section: Int) { self.init(indexes: [section, row]) }
    public init(item: Int, section: Int) { self.init(indexes: [section, item]) }
    public var section: Int { get { self[0] } set { self[0] = newValue } }
    public var row: Int { get { self[1] } set { self[1] = newValue } }
    public var item: Int { get { self[1] } set { self[1] = newValue } }
}

// MARK: Starting an app

@preconcurrency @MainActor
@discardableResult
public func UIApplicationMain(_ argc: Int32, _ argv: UnsafeMutablePointer<UnsafeMutablePointer<CChar>?>, _ principal: String?, _ delegate: String?) -> Int32 {
    _start(principal: principal.flatMap { NSClassFromString($0) }, delegate: delegate.flatMap { NSClassFromString($0) })
}
@MainActor
func _start(principal: AnyClass?, delegate: AnyClass?) -> Int32 {
    // Core Image reads and writes the properties of an app's own filters by their names.
    CoreImage._ownProperty = { o, key, new in
        guard let new else { return _ownValue(o, key, isFilter: true).flatMap { $0 is NSNull ? nil : $0 } }
        guard _action(o, "set" + key.prefix(1).uppercased() + key.dropFirst() + ":") != nil else { return nil }
        _setOwn(o, key, new); return o
    }
    // UIKit posts to GNUstep's notification center, and apps listen to the one of Swift's Foundation
    so_forward_notifications { name, object, info in
        NotificationCenter.default.post(name: NSNotification.Name(_string(name)), object: _fromAny(object), userInfo: info.flatMap { _fromAny($0) as? [AnyHashable: Any] })
    }
    _postMessages()
    so_each_frame({ MainActor.assumeIsolated { _SIMFrames.run() }; _classes.purge(); _ = RunLoop.main.limitDate(forMode: .default) }, { MainActor.assumeIsolated { _SIMFrames.isBusy } })
    _classes.makeAll()
    _useSwiftUndo()
    _usePasteProviders()
    _ = _takesWebLinks
    return so_application_main(CommandLine.argc, CommandLine.unsafeArgv, principal.map { _string(so_string(so_class_name(_class($0)), strlen(so_class_name(_class($0))))) }, delegate.map { String(cString: so_class_name(_classes.anyClass($0))) })
}
extension UIApplicationDelegate {
    @MainActor public static func main() { exit(_start(principal: nil, delegate: Self.self as? AnyClass)) }
}

/// Swift for Linux doesn't have this one; apps get it from the ObjectiveC module.
public func autoreleasepool<Result>(invoking body: () throws -> Result) rethrows -> Result {
    let pool = so_pool_push()
    defer { so_pool_pop(pool) }
    return try body()
}

// MARK: Geometry in NSValue

/// Any object has NSValue's members at Apple, so simrewrite puts this around an AnyObject that they are called on.
public func _simValue(_ object: Any?) -> NSValue? {
    switch object {
    case let value as NSValue: value
    case let rect as CGRect: NSValue(cgRect: rect)
    case let point as CGPoint: NSValue(cgPoint: point)
    case let size as CGSize: NSValue(cgSize: size)
    default: nil
    }
}

extension NSValue {
    public convenience init(cgRect: CGRect) { self.init(rect: cgRect) }
    public convenience init(cgPoint: CGPoint) { self.init(point: cgPoint) }
    public convenience init(cgSize: CGSize) { self.init(size: cgSize) }
    public var cgRectValue: CGRect { rectValue }
    public var cgPointValue: CGPoint { pointValue }
    public var cgSizeValue: CGSize { sizeValue }

    // Linux Foundation has no values of any structure, only of plain arrays, so these are arrays of numbers.
    private convenience init<T>(numbers: T) {
        var numbers = numbers
        self.init(bytes: &numbers, objCType: "[\(MemoryLayout<T>.size / 8)d]")
    }
    private func numbers<T>(_ zero: T) -> T {
        var zero = zero
        if String(cString: objCType) == "[\(MemoryLayout<T>.size / 8)d]" { getValue(&zero) }
        return zero
    }
    public convenience init(caTransform3D: CATransform3D) { self.init(numbers: caTransform3D) }
    public convenience init(cgAffineTransform: CGAffineTransform) { self.init(numbers: cgAffineTransform) }
    public convenience init(uiEdgeInsets: UIEdgeInsets) { self.init(numbers: uiEdgeInsets) }
    public convenience init(directionalEdgeInsets: NSDirectionalEdgeInsets) { self.init(numbers: directionalEdgeInsets) }
    public convenience init(uiOffset: UIOffset) { self.init(numbers: uiOffset) }
    public convenience init(cgVector: CGVector) { self.init(numbers: cgVector) }
    public var caTransform3DValue: CATransform3D { numbers(CATransform3D()) }
    public var cgAffineTransformValue: CGAffineTransform { numbers(CGAffineTransform(a: 0, b: 0, c: 0, d: 0, tx: 0, ty: 0)) }
    public var uiEdgeInsetsValue: UIEdgeInsets { numbers(.zero) }
    public var directionalEdgeInsetsValue: NSDirectionalEdgeInsets { numbers(.zero) }
    public var uiOffsetValue: UIOffset { numbers(.zero) }
    public var cgVectorValue: CGVector { numbers(CGVector(dx: 0, dy: 0)) }
    /// The numbers inside, for UIKit's own kind of value
    var _numbers: [Double]? {
        switch String(cString: objCType) {
        case let t where t.hasPrefix("{CGPoint"): return [pointValue.x, pointValue.y].map(Double.init)
        case let t where t.hasPrefix("{CGSize"): return [sizeValue.width, sizeValue.height, 0].map(Double.init)
        case let t where t.hasPrefix("{CGRect"): return [rectValue.minX, rectValue.minY, rectValue.width, rectValue.height].map(Double.init)
        case "[16d]": let t = caTransform3DValue; return withUnsafeBytes(of: t) { Array($0.bindMemory(to: Double.self)) }
        case "[6d]": let t = cgAffineTransformValue; return withUnsafeBytes(of: t) { Array($0.bindMemory(to: Double.self)) }
        default: return nil
        }
    }
}
extension UIWindow.Level: Comparable {
    public static func < (a: Self, b: Self) -> Bool { a.rawValue < b.rawValue }
    public static func + (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue + b) }
    public static func - (a: Self, b: CGFloat) -> Self { Self(rawValue: a.rawValue - b) }
    public static func += (a: inout Self, b: CGFloat) { a = a + b }
    public static func -= (a: inout Self, b: CGFloat) { a = a - b }
}

// Lists of numbers, as Apple writes them
extension UIEdgeInsets: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(top: try list.decode(CGFloat.self), left: try list.decode(CGFloat.self), bottom: try list.decode(CGFloat.self), right: try list.decode(CGFloat.self))
    }
    public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(top); try list.encode(left); try list.encode(bottom); try list.encode(right) }
}
extension NSDirectionalEdgeInsets: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(top: try list.decode(CGFloat.self), leading: try list.decode(CGFloat.self), bottom: try list.decode(CGFloat.self), trailing: try list.decode(CGFloat.self))
    }
    public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(top); try list.encode(leading); try list.encode(bottom); try list.encode(trailing) }
}
extension UIOffset: Codable {
    public init(from decoder: any Decoder) throws {
        var list = try decoder.unkeyedContainer()
        self.init(horizontal: try list.decode(CGFloat.self), vertical: try list.decode(CGFloat.self))
    }
    public func encode(to encoder: any Encoder) throws { var list = encoder.unkeyedContainer(); try list.encode(horizontal); try list.encode(vertical) }
}
extension RunLoop.Mode { public static var tracking: RunLoop.Mode { UITrackingRunLoopMode } }
public let MAXFLOAT: Float = .greatestFiniteMagnitude
extension UIPointerStyle { public convenience init(effect: UIPointerEffect) { self.init(effect: effect, shape: nil) } }
extension UIPointerStyle { public convenience init(shape: UIPointerShape) { self.init(shape: shape, constrainedAxes: []) } }
// An enum at Apple. Made the same way, but `switch` can't take it apart.
extension UIPointerShape {
    public static let defaultCornerRadius: CGFloat = 8
    public static func path(_ path: UIBezierPath) -> UIPointerShape { UIPointerShape(path: path) }
    public static func roundedRect(_ rect: CGRect, radius: CGFloat = UIPointerShape.defaultCornerRadius) -> UIPointerShape { UIPointerShape(roundedRect: rect, cornerRadius: radius) }
    public static func verticalBeam(length: CGFloat) -> UIPointerShape { .beam(withPreferredLength: length, axis: .vertical) }
    public static func horizontalBeam(length: CGFloat) -> UIPointerShape { .beam(withPreferredLength: length, axis: .horizontal) }
}
extension UIPointerEffect {
    public typealias TintMode = UIPointerEffectTintMode
    public static func automatic(_ preview: UITargetedPreview) -> UIPointerEffect { UIPointerEffect(preview: preview) }
    public static func highlight(_ preview: UITargetedPreview) -> UIPointerEffect { UIPointerHighlightEffect(preview: preview) }
    public static func lift(_ preview: UITargetedPreview) -> UIPointerEffect { UIPointerLiftEffect(preview: preview) }
    public static func hover(_ preview: UITargetedPreview, preferredTintMode: UIPointerEffect.TintMode = .overlay, prefersShadow: Bool = false, prefersScaledContent: Bool = true) -> UIPointerEffect {
        let effect = UIPointerHoverEffect(preview: preview)
        (effect.preferredTintMode, effect.prefersShadow, effect.prefersScaledContent) = (preferredTintMode, prefersShadow, prefersScaledContent)
        return effect
    }
}
