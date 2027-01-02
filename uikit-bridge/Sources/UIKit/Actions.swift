import SimObjC
// Methods that Objective-C finds by selector: what @objc, @IBAction and @IBOutlet give on Apple's systems. The build tool
// (simrewrite) collects them in copies of the app's sources and registers them here.

let _actionImp: _P = unsafeBitCast({ (o, s, a, b, c) -> _P? in
    guard let live = _wrap(o) else { return nil }
    let name = String(cString: so_sel_name(s)), count = name.utf8.count { $0 == UInt8(ascii: ":") }
    let r = _run(live, name, [a, b, c].prefix(count).map(_fromAny))
    return _returned_any(r)
} as @convention(c) (_P, _P, _P?, _P?, _P?) -> _P?, to: _P.self)

/// nil when the object's class has no such method.
func _action(_ o: AnyObject, _ name: String) -> ((AnyObject, [Any?]) -> Any?)? { _action(type(of: o) as AnyClass, name) }
func _action(_ type: AnyClass, _ name: String) -> ((AnyObject, [Any?]) -> Any?)? {
    _classes.loadMembers()
    var t: AnyClass? = type
    while let k = t {
        if let f = _classes.own(k)?.actions[name] { return f }
        t = _getSuperclass(k)
    }
    return nil
}
/// For the empty version of an optional delegate method, see `late` in scripts/generate.py.
func _added(_ o: Any, _ selector: Int, _ name: String) -> ((Any, [Any?]) -> Any?)? {
    guard type(of: o) is AnyClass, let f = _action(o as AnyObject, String(cString: so_sel_name(_S[selector]!))) ?? _action(o as AnyObject, "?" + name) else { return nil }
    return { f($0 as AnyObject, $1) }
}
func _run(_ o: AnyObject, _ name: String, _ arguments: [Any?]) -> Any? { _action(o, name)?(o, arguments) }

/// `o.perform(selector, with: arguments…)` for any object, the app's or the framework's.
@discardableResult
func _perform(_ o: AnyObject, _ s: Selector, _ arguments: [Any?]) -> Any? {
    if let f = _action(o, s.description) { return f(o, arguments) }
    let p = _object(o)
    var s = s
    // Swift's isHidden is set by setHidden:, which #selector(setter: view.isHidden) can't know when the source is rewritten.
    if !so_responds(p, s.p), s.description.hasPrefix("setIs") { s = Selector("set" + s.description.dropFirst(5)) }
    if arguments.count == 1, so_takes_bool(p, s.p) {
        unsafeBitCast(so_lookup(p, nil, s.p), to: (@convention(c) (_P, _P, Bool) -> Void).self)(p, s.p, (arguments[0] as? Bool) ?? (arguments[0] as? NSNumber)?.boolValue ?? (arguments[0] != nil))
        return nil
    }
    guard so_responds(p, s.p) else { fatalError("\(type(of: o)) has no method \(s) that can be called by name. Is it marked @objc?") }
    let a = arguments.map(_any) + [nil, nil]
    if so_returns_object(p, s.p) { return _fromAny(unsafeBitCast(so_lookup(p, nil, s.p), to: (@convention(c) (_P, _P, _P?, _P?) -> _P?).self)(p, s.p, a[0], a[1])) }
    let r = unsafeBitCast(so_lookup(p, nil, s.p), to: (@convention(c) (_P, _P, _P?, _P?) -> Void).self)
    r(p, s.p, a[0], a[1])
    return nil
}

public func _simRegister(_ load: @escaping @convention(c) () -> Void) { so_register(load) }
/// A generic class, or one inside a generic type. Every version of it has its own table, made when it is first needed.
public protocol _SIMGeneric { static func _simTables() }
public func _simMembers<T>(_ type: T.Type, _ names: [String], _ actions: [String: @MainActor @Sendable (T, _SIMArguments) -> Any?]) {
    guard let c = type as? AnyClass else { return }
    var m = _classes.members[ObjectIdentifier(c)] ?? _SIMMembers(names: [], actions: [:])
    m.names.formUnion(names)
    for (name, f) in actions {
        let f = unsafeBitCast(f, to: ((T, _SIMArguments) -> Any?).self)
        m.actions[name] = { o, a in f(o as! T, _SIMArguments(a: a)) }
    }
    if _classes.members.updateValue(m, forKey: ObjectIdentifier(c)) == nil { _classes.registered.append(c) }
    let sent = actions.keys.filter { !$0.hasPrefix("?") }  // The others are methods of protocols, for `_action` alone
    if !sent.isEmpty { _classes.extend(c, sent) }
}
/// The class's `@objc init()`, which isn't an override in Swift when the parent has other initializers. Objective-C's `init` reaches it all the same.
/// Runs the body of an override that Apple's classes allow in a class of the main actor. As there, nothing checks the thread.
public func _simMain<T>(_ body: @MainActor () throws -> T) rethrows -> T {
    try withoutActuallyEscaping(body) { try unsafeBitCast($0, to: (() throws -> T).self)() }
}
public func _simInit(_ type: AnyClass, _ make: @escaping @MainActor @Sendable () -> AnyObject) { _classes.inits[ObjectIdentifier(type)] = unsafeBitCast(make, to: (() -> AnyObject).self) }
public struct _SIMArguments {
    var a: [Any?]
    public func callAsFunction<T>(_ i: Int) -> T {
        let v = i < a.count ? a[i] : nil
        if let t = v as? T { return t }
        if let n = v as? Double, let t = CGFloat(n) as? T ?? Int(exactly: n) as? T { return t }  // Storyboards write every number as a Double
        if let n = v as? NSNumber, let t = CGFloat(truncating: n) as? T ?? n.doubleValue as? T ?? n.floatValue as? T { return t }  // A whole number for a fraction
        if let v = v as? NSValue, v._numbers != nil, let t = _geometry(v) as? T { return t }  // what a storyboard holds for a size or a point
        if let v, let twin = _twin(v, T.self) { return twin }
        // A control's action with a Bool as its parameter gets the control. iOS reads the lowest bit of its address, which is never set.
        if v == nil || type(of: v!) is AnyClass, let no = false as? T, T.self == Bool.self { return no }
        // iOS hands over an outlet of another class unchecked, and stops only where it is used. Where nil is possible, that is nearest.
        if let v, let none = Optional<Any>.none as? T { NSLog("An outlet or argument expects %@ and got %@, so it stays nil: %@", "\(T.self)", "\(type(of: v))", "\(v)"); return none }
        if let v { fatalError("The method expects \(T.self) and got \(type(of: v)): \(v)") }
        // `contextInfo: UnsafeRawPointer` is how most apps write it, and they pass nil. iOS hands the null pointer over unchecked.
        if T.self is any _Pointer.Type || T.self == OpaquePointer.self { return Swift.unsafeBitCast(0, to: T.self) }
        guard let none = Optional<Any>.none as? T else { fatalError("The method expects \(T.self) and got nil") }
        return none
    }
}

private protocol _Wrapping { static var wrapped: Any.Type { get } }
extension Optional: _Wrapping { static var wrapped: Any.Type { Wrapped.self } }
/// An app and its framework may both hold the same source file, and so the same class twice. The storyboard names one and the outlet expects the other.
/// iOS passes the object on unchecked, which works because both look alike in memory. Here that is done only for classes of the same name, parent and size.
private func _twin<T>(_ v: Any, _ type: T.Type) -> T? {
    guard Mirror(reflecting: v).displayStyle == .class, MemoryLayout<T>.size == MemoryLayout<AnyObject>.size,
          let wanted = ((T.self as? _Wrapping.Type)?.wrapped ?? T.self) as? AnyClass else { return nil }
    let object = v as AnyObject, have: AnyClass = Swift.type(of: object)
    // Without Objective-C's runtime a class holds its kind, its parent, flags and then the size of its objects
    func size(_ c: AnyClass) -> UInt32 { Swift.unsafeBitCast(c, to: UnsafeRawPointer.self).load(fromByteOffset: 24, as: UInt32.self) }
    guard have != wanted, "\(have)" == "\(wanted)", _getSuperclass(have) == _getSuperclass(wanted), size(have) == size(wanted) else { return nil }
    return Swift.unsafeBitCast(object, to: T.self)
}

// MARK: Method pointers

extension NSObject {
    public func method(for selector: Selector!) -> IMP! { IMP(object: self, name: selector.description) }
}
extension UIApplication {
    /// Libraries that may be part of an app extension ask for the shared application by name.
    public static func value(forKey key: String) -> Any? { ["sharedApplication", "shared"].contains(key) ? shared : nil }
    public static func value(forKeyPath key: String) -> Any? { value(forKey: key) }
}
/// The source rewriter turns function pointer types that take an object and a selector into closures.
public func unsafeBitCast<T>(_ method: IMP?, to type: T.Type) -> T {
    let plain: (AnyObject, Selector) -> Void = { _ = _perform($0, $1, []) }
    let one: (AnyObject, Selector, Any?) -> Void = { _ = _perform($0, $1, [$2]) }
    let open: (AnyObject, Selector, NSURL, NSDictionary?, Any?) -> Void = { o, _, url, _, done in
        MainActor.assumeIsolated { (o as? UIApplication)?.open(url as URL, options: [:], completionHandler: done as? (Bool) -> Void) }
    }
    if let f = plain as? T ?? one as? T { return f }
    if method?.name == "openURL:options:completionHandler:", let f = open as? T { return f }
    fatalError("\(method.map { $0.name } ?? "This method") can't be called through a function pointer of type \(type)")
}

// MARK: Foundation methods that take a selector. Swift's Foundation for Linux leaves them out.

extension NSObjectProtocol {
    /// For objects that are known only by a protocol.
    @_disfavoredOverload public func responds(to s: Selector!) -> Bool { (self as? any _SIMAnswering)?._simResponds(s) ?? _simOwn(s) }
    @_disfavoredOverload @discardableResult public func perform(_ s: Selector!) -> Unmanaged<AnyObject>! { (self as? NSObject)?.perform(s) }
    @_disfavoredOverload @discardableResult public func perform(_ s: Selector!, with a: Any!) -> Unmanaged<AnyObject>! { (self as? NSObject)?.perform(s, with: a) }
    @_disfavoredOverload @discardableResult public func perform(_ s: Selector!, with a: Any!, with b: Any!) -> Unmanaged<AnyObject>! { (self as? NSObject)?.perform(s, with: a, with: b) }
    @_disfavoredOverload public func isKind(of type: AnyClass) -> Bool { (self as? NSObject)?.isKind(of: type) ?? false }
    @_disfavoredOverload public func isMember(of type: AnyClass) -> Bool { (self as? NSObject)?.isMember(of: type) ?? false }
    /// `view.conforms(to: UITextInput.self)`, where Apple's takes a Protocol
    public func conforms<P>(to type: P.Type) -> Bool { self is P }
}
/// `x.perform(a)?.takeUnretainedValue().perform(b)`: simrewrite takes these there, as AnyObject has no methods without Objective-C.
extension Unmanaged {
    public func _simTakeUnretainedValue() -> NSObject { takeUnretainedValue() as! NSObject }
    public func _simTakeRetainedValue() -> NSObject { takeRetainedValue() as! NSObject }
}
extension NSSortDescriptor {
    /// `compare:`, by which every descriptor sorts here
    public var selector: Selector? { "compare:" }
}
extension NSObjectProtocol where Self: NSObject {
    /// Of the classes made in Swift, only the methods with @objc are known by name.
    @_disfavoredOverload public static func instancesRespond(to s: Selector!) -> Bool { (self as? _SIMObject.Type)?.instancesRespond(to: s) ?? (_action(self, s.description) != nil) }
    @discardableResult public func perform(_ s: Selector!) -> Unmanaged<AnyObject>! { _result(_perform(self, s, [])) }
    @discardableResult public func perform(_ s: Selector!, with a: Any!) -> Unmanaged<AnyObject>! { _result(_perform(self, s, [a])) }
    @discardableResult public func perform(_ s: Selector!, with a: Any!, with b: Any!) -> Unmanaged<AnyObject>! { _result(_perform(self, s, [a, b])) }
    public func perform(_ s: Selector, with a: Any?, afterDelay delay: TimeInterval) {
        let request = _Delayed(self, s)
        request.timer = Timer.scheduledTimer(withTimeInterval: delay, repeats: false) { _ in
            _Delayed.all.removeAll { $0 === request }
            _perform(self, s, [a])
        }
        _Delayed.all.append(request)
    }
    public func performSelector(inBackground s: Selector, with a: Any?) {
        nonisolated(unsafe) let me = self, a = a
        Thread.detachNewThread { _ = _perform(me, s, [a]) }
    }
    /// Threads of the app have no run loops that take work, so all but the main one start the method themselves.
    public func perform(_ s: Selector, on thread: Thread, with a: Any?, waitUntilDone wait: Bool) {
        if thread.isMainThread { performSelector(onMainThread: s, with: a, waitUntilDone: wait) } else if thread == Thread.current { _ = _perform(self, s, [a]) } else if !wait { performSelector(inBackground: s, with: a) } else {
            nonisolated(unsafe) let me = self, a = a; let done = DispatchSemaphore(value: 0)
            Thread.detachNewThread { _ = _perform(me, s, [a]); done.signal() }; done.wait()
        }
    }
    public func performSelector(onMainThread s: Selector, with a: Any?, waitUntilDone wait: Bool) {
        nonisolated(unsafe) let me = self, a = a
        if wait, Thread.isMainThread { _ = _perform(me, s, [a]) } else if wait { DispatchQueue.main.sync { _ = _perform(me, s, [a]) } } else { DispatchQueue.main.async { _ = _perform(me, s, [a]) } }
    }
    public func responds(to s: Selector!) -> Bool { _simOwn(s) }
    public func forwardingTarget(for s: Selector!) -> Any? { nil }
}
/// A class of the app that overrides `responds(to:)` or `forwardingTarget(for:)`, such as a delegate that passes calls on.
public protocol _SIMAnswering: AnyObject {
    func _simResponds(_ s: Selector) -> Bool
    func _simTarget(_ s: Selector) -> Any?
}
extension NSObjectProtocol {
    public func _simOwn(_ s: Selector) -> Bool {
        _action(self, s.description) != nil || so_responds(_object(self), s.p) || s.description.hasPrefix("setIs") && so_responds(_object(self), Selector("set" + s.description.dropFirst(5)).p)
    }
}
let _answersImp: _P = unsafeBitCast({ p, _, s in
    guard let o = _live(p) as? any _SIMAnswering else { return so_responds(p, s) }
    return o._simResponds(Selector(p: s))
} as @convention(c) (_P, _P, _P) -> Bool, to: _P.self)
let _targetImp: _P = unsafeBitCast({ p, _, s in
    (_live(p) as? any _SIMAnswering)?._simTarget(Selector(p: s)).flatMap { _any($0) }
} as @convention(c) (_P, _P, _P) -> _P?, to: _P.self)
extension _SIMObject {
    /// The class's own methods without arguments that return an object, such as `sharedApplication`.
    @discardableResult public class func perform(_ s: Selector!) -> Unmanaged<AnyObject>! {
        guard responds(to: s) else { fatalError("\(self) has no class method \(s.description) that can be called by name") }
        return _result(_fromAny(unsafeBitCast(_metaFramework(_class(self), s.p), to: (@convention(c) (_P, _P) -> _P?).self)(_class(self), s.p)))
    }
    public class func responds(to s: Selector!) -> Bool { so_responds(_class(self), s.p) }
    public class func instancesRespond(to s: Selector!) -> Bool { so_instances_respond(_class(self), s.p) }
}
/// The properties of Linux Foundation's own objects that apps read and watch by name. Swift can't look them up there.
func _foundationValue(_ object: NSObject, _ name: String) -> Any? {
    if let o = object as? Progress {
        switch name {
        case "fractionCompleted": return o.fractionCompleted
        case "completedUnitCount": return o.completedUnitCount
        case "totalUnitCount": return o.totalUnitCount
        case "finished", "isFinished": return o.isFinished
        case "cancelled", "isCancelled": return o.isCancelled
        case "paused", "isPaused": return o.isPaused
        case "indeterminate", "isIndeterminate": return o.isIndeterminate
        case "localizedDescription": return o.localizedDescription ?? ""
        case "localizedAdditionalDescription": return o.localizedAdditionalDescription ?? ""
        default: return nil
        }
    }
    if let o = object as? OperationQueue {
        switch name {
        case "operationCount": return o.operationCount
        case "operations": return o.operations
        case "suspended", "isSuspended": return o.isSuspended
        default: return nil
        }
    }
    return nil
}
/// The value behind a name or a path in an object of the app; NSNull where it is nil, and nil if there is no such property.
func _ownValue(_ object: NSObject, _ path: String, isFilter: Bool = false) -> Any? {
    var value: Any = object
    for part in path.split(separator: ".").map(String.init) {
        guard let o = value as? NSObject else { return NSNull() }  // like Objective-C, which asks nil and gets nil
        if o is _SIMObject { value = o.value(forKey: part) ?? NSNull(); continue }
        if o is NSNull { return o }
        // A filter keeps its values itself, and asks here for the properties of an app's own one.
        if !isFilter, let filter = o as? CIFilter { value = filter.value(forKey: part) ?? NSNull(); continue }
        if let known = _foundationValue(o, part) { value = known; continue }
        guard let next = _action(o, part) != nil ? _perform(o, Selector(part), []) ?? NSNull() : _simStored(o, part) else { return nil }
        let m = Mirror(reflecting: next)
        value = m.displayStyle == .optional ? m.children.first?.value ?? NSNull() : next
    }
    return value
}
func _setOwn(_ object: NSObject, _ path: String, _ value: Any?) {
    var o = object, parts = path.split(separator: ".").map(String.init)
    let last = parts.removeLast()
    if !parts.isEmpty {
        guard let next = _ownValue(object, parts.joined(separator: ".")) as? NSObject else { fatalError("\(type(of: object)) can't set the property \"\(path)\" by its name here") }
        if next is NSNull { return }
        o = next
        if o is _SIMObject { return o.setValue(value, forKey: last) }
    }
    let name = "set" + last.prefix(1).uppercased() + last.dropFirst() + ":"
    guard _action(o, name) != nil else { fatalError("\(type(of: o)) can't set the property \"\(last)\" by its name here") }
    _ = _perform(o, Selector(name), [value])
}
extension NSObjectProtocol where Self: NSObject {
    /// UIKit's objects, such as layers, keep any value under any name. In the app's own classes this finds stored `@objc` properties.
    public func setValue(_ value: Any?, forKey key: String) {
        guard self is _SIMObject else { return _setOwn(self, key, value) }
        _perform(self, Selector("setValue:forKey:"), [value, key])
    }
    /// Layers know paths into their values, such as `transform.scale`.
    public func setValue(_ value: Any?, forKeyPath path: String) {
        guard self is _SIMObject else { return _setOwn(self, path, value) }
        _perform(self, Selector("setValue:forKeyPath:"), [value, path])
    }
    public func value(forKeyPath path: String) -> Any? {
        guard self is _SIMObject else {
            guard let v = _ownValue(self, path) else { fatalError("\(type(of: self)) can't read the property \"\(path)\" by its name here") }
            return v is NSNull ? nil : v
        }
        let s = Selector("valueForKeyPath:"), p = _object(self)
        return _fromAny(unsafeBitCast(so_lookup(p, nil, s.p), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(p, s.p, _any(path)))
    }
    public func value(forKey key: String) -> Any? {
        guard self is _SIMObject else {
            guard let v = _ownValue(self, key) else { fatalError("\(type(of: self)) can't read the property \"\(key)\" by its name here") }
            return v is NSNull ? nil : v
        }
        let s = Selector("valueForKey:"), p = _object(self)
        return _fromAny(unsafeBitCast(so_lookup(p, nil, s.p), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(p, s.p, _any(key)))
    }
}
extension NSObject {
    /// The app's own classes have no table of their class methods, so only UIKit's can be called like this.
    @discardableResult public class func perform(_ s: Selector!, with a: Any!) -> Unmanaged<AnyObject>! {
        guard let type = self as? _SIMObject.Type, type.responds(to: s) else { fatalError("\(self) has no class method \(s.description) that can be called by name") }
        return _result(_fromAny(unsafeBitCast(_metaFramework(_class(type), s.p), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(_class(type), s.p, _any(a))))
    }
    public class func cancelPreviousPerformRequests(withTarget target: Any) { _Delayed.cancel { $0.target === target as AnyObject } }
    public class func cancelPreviousPerformRequests(withTarget target: Any, selector: Selector, object: Any?) { _Delayed.cancel { $0.target === target as AnyObject && $0.selector == selector } }
}
/// What `perform` returned lives until the end of the frame, as an autoreleased object does.
nonisolated(unsafe) private var results: [AnyObject] = []
private let resultsLock = NSLock()
func _forgetResults() { _ = resultsLock.withLock { let old = results; results = []; return old } }  // freed after unlocking
private func _result(_ v: Any?) -> Unmanaged<AnyObject>? {
    v.map { let o = $0 as AnyObject; resultsLock.withLock { results.append(o) }; return Unmanaged.passUnretained(o) }
}
private final class _Delayed {
    nonisolated(unsafe) static var all: [_Delayed] = []
    let target: AnyObject, selector: Selector
    var timer: Timer?
    init(_ t: AnyObject, _ s: Selector) { target = t; selector = s }
    static func cancel(_ which: (_Delayed) -> Bool) { all.filter(which).forEach { $0.timer?.invalidate() }; all.removeAll(where: which) }
}
extension Timer {
    public convenience init(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) {
        // Linux's `init(timeInterval:repeats:block:)` is due at once.
        self.init(fireAt: Date(timeIntervalSinceNow: timeInterval), interval: timeInterval, target: target, selector: selector, userInfo: userInfo, repeats: repeats)
    }
    public convenience init(fireAt date: Date, interval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) {
        let target = target as AnyObject
        self.init(fire: date, interval: interval, repeats: repeats) { t in _perform(target, selector, [t]) }
        _keep(userInfo: userInfo)
    }
    @discardableResult
    public class func scheduledTimer(timeInterval: TimeInterval, target: Any, selector: Selector, userInfo: Any?, repeats: Bool) -> Timer {
        let t = Timer(timeInterval: timeInterval, target: target, selector: selector, userInfo: userInfo, repeats: repeats)
        RunLoop.current.add(t, forMode: .default)
        return t
    }
}
private struct _Observer { weak var target: AnyObject?; let id: ObjectIdentifier; let name: Notification.Name?; let token: Any }
nonisolated(unsafe) private var _observers: [_Observer] = []
extension NotificationCenter {
    public func addObserver(_ observer: Any, selector: Selector, name: Notification.Name?, object: Any?) {
        let target = observer as AnyObject
        _observers.removeAll { o in if o.target == nil { removeObserver(o.token) }; return o.target == nil }
        // Foundation compares the Swift objects. The one for an object of UIKit may be gone by the next note, and another one come in its place,
        // as for `object: textView.textStorage`, so UIKit's own are compared here.
        let own = (object as? _SIMObject)?._p
        let token = addObserver(forName: name, object: own == nil ? object : nil, queue: nil) { [weak target] n in
            if let target, own == nil || (n.object as? _SIMObject)?._p == own { _perform(target, selector, [n]) }
        }
        _observers.append(_Observer(target: target, id: ObjectIdentifier(target), name: name, token: token))
    }
    /// For an observer that was added with a selector.
    public func removeObserver(_ observer: AnyObject) {
        _observers.removeAll { o in if o.target === observer { removeObserver(o.token) }; return o.target === observer }
    }
    public func removeObserver(_ observer: AnyObject, name: Notification.Name?, object: Any?) {
        _observers.removeAll { o in
            guard o.target === observer, name == nil || o.name == name else { return false }
            removeObserver(o.token); return true
        }
    }
}

/// Libraries that swap methods look them up first, often with a `!`, private ones of UIKit too. They find a method that nothing can be done with:
/// swapping it changes nothing.
public func class_getInstanceMethod(_ type: AnyClass?, _ name: Selector) -> Method? {
    guard let type, name.description.hasPrefix("_") || _action(type, name.description) != nil || (type as? _SIMObject.Type)?.instancesRespond(to: name) == true else { return nil }
    return OpaquePointer(name.p)
}

// MARK: Protocols as values

/// Objective-C's `Protocol`. Here `UITextViewDelegate.self` is a Swift type, so that is what it stands for.
public typealias Protocol = Any.Type
public struct objc_method_description { public var name: Selector?, types: UnsafeMutablePointer<CChar>? }
/// Knows UIKit's protocols. A protocol of the app has no list of its methods, so for it nothing is found.
public func protocol_getMethodDescription(_ p: Protocol, _ s: Selector, _ isRequired: Bool, _ isInstance: Bool) -> objc_method_description {
    let found: UnsafePointer<CChar>? = so_protocol_method(String(describing: p), s.p, isRequired, isInstance)
    guard let types = found else { return .init(name: nil, types: nil) }
    return .init(name: s, types: UnsafeMutablePointer(mutating: types))
}
