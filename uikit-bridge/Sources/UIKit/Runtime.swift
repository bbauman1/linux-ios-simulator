@_exported import Foundation
@_exported import CoreGraphics
@_exported import CoreImage
@_exported import UniformTypeIdentifiers
@_exported import UserNotifications  // UIKit has scene actions for its responses, so it brings it along on iOS
@_exported import Accessibility  // its announcements come along with UIKit on iOS
@_exported import CoreText  // UIKit brings its functions along on iOS
@_exported import FoundationAdditions  // part of Foundation on iOS
import SimObjC
// How a Swift object and its Objective-C half belong together. README.md explains the design.

public typealias _P = UnsafeMutableRawPointer

/// Root of every class that comes from our Objective-C UIKit.
/// What the source rewriter makes the parent of a direct subclass of UIResponder that has no initializer, such as most app delegates. The compiler
/// would give such a class an `init()` on the main actor, and refuse it in Swift 6 because the one in `_SIMObject` is on none. Here it inherits this one.
@preconcurrency @MainActor open class _SIMResponder: UIResponder, @unchecked Sendable {
    public init(_sim: Void) { super.init() }
    public override convenience init() { self.init(_sim: ()) }
}
open class _SIMObject: NSObject, @unchecked Sendable {
    public final var _p: _P?
    /// The framework class whose methods `super` means; nil for a plain framework object, which uses its own class.
    final var _super: _P?
    final var _isShared = false  // see so_share
    @usableFromInline final var _o: _P { _p.unsafelyUnwrapped }

    /// On the main actor, because a class that an app puts there may only override an `init()` that is there too, or one from Objective-C, as Apple's is.
    @preconcurrency @MainActor public override init() {
        super.init()
        if _thread.c.depth == 0 { _construct(self, _sel_init) { o, f in unsafeBitCast(f, to: (@convention(c) (_P, _P) -> _P?).self)(o, _S[_sel_init]!) } }
    }
    deinit {
        guard let p = _p else { return }
        if _super != nil { so_set_swift(p, nil) } else if _isShared { so_unshare(p) } else { _wrappers.remove(p) }
        so_release(p)
    }
    /// The class's name, as in `CAShapeLayer.description()`.
    open class func description() -> String { NSStringFromClass(self) }
    /// See Observing.swift.
    open func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}
    open override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? _SIMObject else { return false }
        return self === other || (_p != nil && other._p != nil && so_equal(_o, other._o))
    }
    /// Swift's Foundation returns the object itself from `copy()` unless its class is NSCopying in Swift too.
    open override func copy() -> Any { (self as? any NSCopying)?.copy(with: nil) ?? _frameworkCopy() }
    public final func _frameworkCopy(mutable: Bool = false) -> Any {
        let sel = so_sel(mutable ? "mutableCopyWithZone:" : "copyWithZone:")
        guard let p = _p, so_responds(p, sel) else { return self }
        let new = unsafeBitCast(so_lookup(p, _super, sel), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(p, sel, nil)
        defer { if let new { so_release(new) } }
        return _wrap(new) ?? self
    }
    open override var hash: Int { _p == nil ? 0 : Int(bitPattern: UInt(so_hash(_o))) }
    open override var description: String { _ownDescription(self) ?? _frameworkDescription }
    var _frameworkDescription: String { _p.flatMap { so_description($0) }.map(_string) ?? "" }
}

/// Root of the classes that work on any thread.
open class _SIMPlain: _SIMObject, @unchecked Sendable { public nonisolated override init() { super.init() } }

// MARK: Calls

let _S = so_selectors()
/// The method for a call from Swift. On an object of an app's class this is the framework's own method, because Swift has
/// already chosen between the app's override and `super`.
@inline(__always) func _imp(_ o: _SIMObject, _ s: Int) -> _P { so_lookup(o._o, o._super, _S[s]!) }
@inline(__always) func _imp(any p: _P, _ s: Int) -> _P { so_lookup(p, nil, _S[s]!) }
func _classImp(_ c: _P, _ s: Int) -> _P { _metaFramework(c, _S[s]!) }

// MARK: Wrappers of framework objects

final class _Wrappers: @unchecked Sendable {
    private struct Entry { weak var object: _SIMObject? }
    private var table: [_P: Entry] = [:]
    private let lock = NSRecursiveLock()
    func add(_ p: _P, _ o: _SIMObject) { lock.lock(); table[p] = Entry(object: o); lock.unlock() }
    func find(_ p: _P) -> _SIMObject? { lock.lock(); defer { lock.unlock() }; return table[p]?.object }
    func forget(_ p: _P) { lock.lock(); table[p] = nil; lock.unlock() }
    func remove(_ p: _P) { lock.lock(); if table[p]?.object == nil { table[p] = nil }; lock.unlock() }
}
let _wrappers = _Wrappers()

/// The Swift object for an Objective-C one.
func _wrap(_ p: _P?) -> AnyObject? {
    guard let p else { return nil }
    if so_is_peer(p) {
        if let s = so_swift(p) { return Unmanaged<AnyObject>.fromOpaque(s).takeUnretainedValue() }
        return nil  // still inside an initializer
    }
    if so_is_shared(p), let s = so_shared_swift(p) { return Unmanaged<AnyObject>.fromOpaque(s).takeUnretainedValue() }
    if let w = _wrappers.find(p) { return w }
    var cls: _P? = so_object_class(p)
    while let c = cls {
        if let known = _classes.byClass[c] {
            so_retain(p)
            return _adopting(_Pending(type: known.type, object: p, isInitialized: true)) { known.make() }
        }
        cls = so_superclass(c)
    }
    return _Opaque(p)
}
func _w<T>(_ type: T.Type, _ p: _P?) -> T? {
    guard let o = _wrap(p) else { return nil }
    guard let t = o as? T else { fatalError("\(o) is not a \(type)") }
    return t
}
/// An object of a protocol type. `proxy` makes a stand-in for private framework objects that have no Swift class of their own.
func _w<T>(protocol type: T.Type, _ p: _P?, _ proxy: (_P) -> T) -> T? {
    guard let p else { return nil }
    if p == so_null(), let nothing = NSNull() as? T { return nothing }
    if let o = _wrap(p) as? T { return o }
    return so_is_peer(p) ? nil : proxy(p)
}
/// What the rewriter puts in place of `type(of:)` where an app asks for its name. UIKit's inner views have no Swift class of their own.
public func _simType(of value: Any) -> Any {
    let type = Swift.type(of: value)
    guard type is AnyClass, let p = (value as? _SIMObject)?._p, !so_is_peer(p) else { return type }
    var name = String(cString: so_class_name(so_object_class(p)))
    if name.hasPrefix("SIMShared_") { name.removeFirst(10) }
    if name == "_UILensHandle" { name = "_UILiquidLensView" }  // Apple's name for what moves in switches, sliders and segmented controls
    return name == String(describing: type) ? type : _InnerClass(description: name)
}
struct _InnerClass: CustomStringConvertible { let description: String }
public func NSStringFromClass(_ type: Any) -> String { (type as? _InnerClass)?.description ?? (type as? AnyClass).map { Foundation.NSStringFromClass($0) } ?? String(reflecting: type) }

/// An Objective-C object whose class Swift doesn't know.
class _Opaque: _SIMObject {
    init(_ p: _P) { _begin(); super.init(); _ = _end(); so_retain(p); _p = p }
}

// MARK: Making objects

struct _Pending { var type: AnyClass; var object: _P; var isInitialized: Bool }
struct _Construction { var pending: _Pending?; var depth = 0; var building: _P?; var next: Int = 0; var arguments: [Any?] = [] }
private let _threadKey = "SIMConstruction"
final class _ThreadState { var c = _Construction() }
var _thread: _ThreadState {
    if Thread.isMainThread { return _mainState }
    if let s = Thread.current.threadDictionary[_threadKey] as? _ThreadState { return s }
    let s = _ThreadState()
    Thread.current.threadDictionary[_threadKey] = s
    return s
}
nonisolated(unsafe) private let _mainState = _ThreadState()

func _adopting<T>(_ p: _Pending, _ make: () -> T) -> T {
    let t = _thread, old = t.c
    t.c = _Construction(pending: p)
    defer { t.c = old }
    return make()
}
func _begin() { _thread.c.depth += 1 }
func _end() -> Bool { let t = _thread; t.c.depth -= 1; return t.c.depth == 0 }

/// Gives a new Swift object its Objective-C half. False when the Objective-C initializer returned nil.
@discardableResult
func _construct(_ o: _SIMObject, _ sel: Int, _ body: (_P, _P) -> _P?) -> Bool {
    let t = _thread, type = Swift.type(of: o) as AnyClass
    var p: _P
    if let pending = t.c.pending, pending.type == type {
        t.c.pending = nil
        p = pending.object
        _attach(o, p)
        if pending.isInitialized {
            if o._super != nil { so_move_counts(p, Unmanaged.passUnretained(o).toOpaque()) }
            _share(o)
            return true
        }
    } else {
        p = so_alloc(_classes.objc(for: type))
        _attach(o, p)
    }
    let depth = t.c.depth
    t.c.depth = 0
    let result = body(p, so_lookup(p, o._super, _S[sel]!))
    t.c.depth = depth
    guard let result else {
        // The Objective-C initializer has released the object already.
        if o._super == nil { _wrappers.remove(p) }
        o._p = nil
        return false
    }
    if result != p {  // for example a class cluster
        if o._super == nil { _wrappers.remove(p) }
        o._p = nil
        _attach(o, result)
    }
    _share(o)
    return true
}
private func _share(_ o: _SIMObject) {
    guard o._super == nil, let p = o._p, so_share(p, Unmanaged.passUnretained(o).toOpaque()) else { return }
    o._isShared = true
    _wrappers.forget(p)
}
private func _attach(_ o: _SIMObject, _ p: _P) {
    o._p = p
    if so_is_peer(p) {
        o._super = so_framework_class(p)
        so_set_swift(p, Unmanaged.passUnretained(o).toOpaque())
    } else {
        _wrappers.add(p, o)
    }
}
/// For convenience initializers: runs an Objective-C initializer or factory method on the class of the Swift object that is being
/// made, and leaves the result for the designated initializer that follows.
func _prepare(_ type: AnyClass, alloc: Bool, _ sel: Int, _ body: (_P, _P) -> _P?) -> Bool {
    let cls = _classes.objc(for: type), t = _thread, old = t.c
    t.c = _Construction(building: cls)
    var p: _P?
    if alloc {
        let new = so_alloc(cls)
        p = body(new, so_lookup(new, so_framework_class(new), _S[sel]!))
    } else {
        p = body(cls, so_class_lookup(cls, _S[sel]!))
        if let p { so_retain(p) }
    }
    t.c = old
    guard let p else { return false }
    t.c.pending = _Pending(type: type, object: p, isInitialized: true)
    return true
}

/// Objective-C code is initializing an object of an app's class. Returns nil when the framework's initializer should simply run.
func _create(_ p: _P, _ base: AnyClass, _ which: Int, _ arguments: [Any?]) -> _P?? {
    if so_swift(p) != nil { return .none }
    let cls = so_object_class(p), t = _thread
    if t.c.building == cls { return .none }
    guard let type = _classes.swift(for: cls) else { return .none }
    let old = t.c
    t.c = _Construction(pending: _Pending(type: type, object: p, isInitialized: false), next: which, arguments: arguments)
    defer { t.c = old }
    if arguments.isEmpty, let make = _classes.inits[ObjectIdentifier(type)] { return .some(Unmanaged.passRetained(make() as! _SIMObject).takeUnretainedValue()._p) }
    guard let maker = _classes.maker(for: base) ?? (arguments.isEmpty && which == _sel_init ? _symbol(_anyInit) : nil) else { return .none }
    let new = so_make(maker, unsafeBitCast(type, to: _P.self))  // +1, which goes to the caller
    return .some(Unmanaged<_SIMObject>.fromOpaque(new).takeUnretainedValue()._p)
}

extension NSObject {
    public var superclass: AnyClass? { _getSuperclass(type(of: self)) }
    /// `init()` of the class it is called with, found by name in the library and called with any NSObject class.
    public convenience init(y: ()) { self.init() }
}
private let _anyInit = "$s10Foundation8NSObjectC5UIKitE1yACyt_tcfC"
/// `init` of an app's class below a UIKit class whose headers have no `init`, such as a transition that a storyboard makes.
private let _plainInit: @convention(c) (_P, _P) -> _P? = { p, s in
    if let r = _create(p, _SIMObject.self, _sel_init, []) { return r }
    return unsafeBitCast(_framework(p, s), to: (@convention(c) (_P, _P) -> _P?).self)(p, s)
}
/// Makes an object of any NSObject class, as `[cls new]` would.
public func _new(_ type: AnyClass) -> AnyObject {
    if type is _SIMObject.Type {
        let p = so_alloc(_classes.objc(for: type))
        let r = unsafeBitCast(so_lookup(p, nil, so_sel("init")), to: (@convention(c) (_P, _P) -> _P?).self)(p, so_sel("init"))!
        let o = _wrap(r)!
        so_release(r)
        return o
    }
    _classes.loadMembers()
    if let make = _classes.inits[ObjectIdentifier(type)] { return make() }
    return Unmanaged<AnyObject>.fromOpaque(so_make(_symbol(_anyInit)!, unsafeBitCast(type, to: _P.self))).takeRetainedValue()
}
/// The same for a view, as `[[cls alloc] initWithFrame:frame]`.
@preconcurrency @MainActor public func _new(_ type: UIView.Type, frame: CGRect) -> UIView { let v = _new(type) as! UIView; v.frame = frame; return v }
/// `[[cls alloc] initWithFrame:frame collectionViewLayout:layout]`, and the same for tables, whose class is only known when the app runs.
@preconcurrency @MainActor public func _new(_ type: UICollectionView.Type, frame: CGRect, collectionViewLayout layout: UICollectionViewLayout) -> UICollectionView {
    let p = so_alloc(_classes.objc(for: type)), s = so_sel("initWithFrame:collectionViewLayout:")
    return _made(unsafeBitCast(so_lookup(p, nil, s), to: (@convention(c) (_P, _P, SO4, _P?) -> _P?).self)(p, s, _c4(frame), layout._o))
}
@preconcurrency @MainActor public func _new(_ type: UITableView.Type, frame: CGRect, style: UITableView.Style) -> UITableView {
    let p = so_alloc(_classes.objc(for: type)), s = so_sel("initWithFrame:style:")
    return _made(unsafeBitCast(so_lookup(p, nil, s), to: (@convention(c) (_P, _P, SO4, Int) -> _P?).self)(p, s, _c4(frame), style.rawValue))
}
@preconcurrency @MainActor public func _new(_ type: UIStoryboardSegue.Type, identifier: String?, source: UIViewController, destination: UIViewController) -> UIStoryboardSegue {
    let p = so_alloc(_classes.objc(for: type)), s = so_sel("initWithIdentifier:source:destination:")
    return _made(unsafeBitCast(so_lookup(p, nil, s), to: (@convention(c) (_P, _P, _P?, _P?, _P?) -> _P?).self)(p, s, _any(identifier), source._o, destination._o))
}
@preconcurrency @MainActor public func _new(_ type: UITableViewHeaderFooterView.Type, reuseIdentifier: String?) -> UITableViewHeaderFooterView {
    let p = so_alloc(_classes.objc(for: type)), s = so_sel("initWithReuseIdentifier:")
    return _made(unsafeBitCast(so_lookup(p, nil, s), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(p, s, _any(reuseIdentifier)))
}
@preconcurrency @MainActor public func _new(_ type: UITableViewCell.Type, style: UITableViewCell.CellStyle, reuseIdentifier: String?) -> UITableViewCell {
    let p = so_alloc(_classes.objc(for: type)), s = so_sel("initWithStyle:reuseIdentifier:")
    return _made(unsafeBitCast(so_lookup(p, nil, s), to: (@convention(c) (_P, _P, Int, _P?) -> _P?).self)(p, s, style.rawValue, _any(reuseIdentifier)))
}
private func _made<T>(_ new: _P?) -> T { let o = _wrap(new!) as! T; so_release(new!); return o }
func _symbol(_ name: String) -> _P? { dlsym(nil, name) }

// MARK: Classes

struct _Known { var type: AnyClass; var make: () -> AnyObject }
/// A method that Objective-C calls and an app's class may implement.
struct _Entry {
    var name: String      // the Swift name of the method, property or initializer. With `|` and a type for one of several delegate methods of that name
    var selector: Int
    var types: String
    var imp: _P
    var isClass = false
    var isOptional = false
}
/// What the build tool found out about a class of the app.
public struct _SIMMembers {
    var names: Set<String>
    var actions: [String: (AnyObject, [Any?]) -> Any?]
}

final class _Classes: @unchecked Sendable {
    let lock = NSRecursiveLock()
    var byClass: [_P: _Known] = [:]
    private var bySwift: [ObjectIdentifier: _P] = [:]
    private var types: [_P: AnyClass] = [:]
    private var makers: [ObjectIdentifier: _P] = [:]
    private var entries: [ObjectIdentifier: [_Entry]] = [:]
    var members: [ObjectIdentifier: _SIMMembers] = [:], registered: [AnyClass] = []
    var inits: [ObjectIdentifier: () -> AnyObject] = [:]  // see _simInit
    private var boxes: [ObjectIdentifier: _P] = [:]  // classes of Swift objects that aren't UIKit's
    private var loaded = 0
    private var conforming: [ObjectIdentifier: [Int]] = [:]
    private var answering = _Conformances([(any _SIMAnswering).self]), generic = _Conformances([(any _SIMGeneric).self])
    private lazy var conformances = _Conformances(_generatedProtocols.map(\.type))

    init() {
        for k in _generatedClasses() {
            guard let c = so_class(k.name) else { continue }
            byClass[c] = _Known(type: k.type, make: k.make)
            bySwift[ObjectIdentifier(k.type)] = c
            entries[ObjectIdentifier(k.type)] = k.entries
            types[c] = k.type
            if let m = k.maker, let f = _symbol(m) { makers[ObjectIdentifier(k.type)] = f }
        }
    }
    func maker(for t: AnyClass) -> _P? { makers[ObjectIdentifier(t)] }
    func swift(for c: _P) -> AnyClass? { lock.lock(); defer { lock.unlock() }; return types[c] }

    func own(_ t: AnyClass) -> _SIMMembers? {
        if let m = members[ObjectIdentifier(t)] { return m }
        if t == _SIMResponder.self { return _SIMMembers(names: [], actions: [:]) }
        guard !generic.protocols(of: t, ask: { _ in true }).isEmpty, let g = t as? any _SIMGeneric.Type else { return nil }
        g._simTables()  // a subclass without its own table gets its parent's, for the parent
        return members[ObjectIdentifier(t)]
    }
    /// Classes that the app's own code registered while it was loaded.
    func loadMembers() {
        while loaded < so_registration_count() { let f = so_registration(loaded); loaded += 1; f() }
    }
    func objc(for t: AnyClass) -> _P {
        lock.lock(); defer { lock.unlock() }
        if let c = bySwift[ObjectIdentifier(t)] { return c }
        guard let parent = _getSuperclass(t) else { return so_class("NSObject")! }
        let above = objc(for: parent)
        loadMembers()
        let c = so_peer_class(_typeName(t), above)
        bySwift[ObjectIdentifier(t)] = c
        types[c] = t
        add(to: c, t)
        so_add_method(c, so_sel("init"), unsafeBitCast(_plainInit, to: _P.self), "@@:", nil)  // does nothing where the headers name an `init`
        so_peer_ready(c)
        return c
    }
    /// The selector of a method or property of a framework class, by its Swift name.
    func selector(_ name: String, of t: AnyClass) -> _P? {
        var c: AnyClass? = t
        while let k = c { if let e = entries[ObjectIdentifier(k)]?.first(where: { $0.name == name && !$0.isClass }) { return _S[e.selector] }; c = _getSuperclass(k) }
        return nil
    }
    /// Storyboards and nib files name the app's classes, and Objective-C can only find those that exist already.
    func makeAll() {
        loadMembers()
        for c in registered { _ = anyClass(c) }
    }
    /// The Objective-C class for any Swift class, also one that isn't UIKit's.
    func anyClass(_ t: AnyClass) -> _P {
        lock.lock(); defer { lock.unlock() }
        return t is _SIMObject.Type ? objc(for: t) : boxClass(t)
    }
    /// The places in `_generatedProtocols` of those that a class conforms to.
    private func protocols(of t: AnyClass) -> [Int] {
        if let known = conforming[ObjectIdentifier(t)] { return known }
        let found = conformances.protocols(of: t) { _generatedProtocols[$0].matches(t) }
        conforming[ObjectIdentifier(t)] = found
        return found
    }
    private func add(to c: _P, _ t: AnyClass) {
        let own = own(t), lists = t is _UICollectionViewDiffableDataSource.Type
        var seen: Set<String> = []
        func take(_ list: [_Entry], from proto: String?) {
            for e in list where seen.insert((e.isClass ? "+" : "-") + String(e.selector)).inserted {
                if let own { guard own.names.contains(e.name) || e.name.hasPrefix("init(") else { continue } } else if e.isOptional && !(lists && _ownMoves.contains(e.name)) { continue }
                if e.isClass { so_add_class_method(c, _S[e.selector]!, e.imp, e.types) } else { so_add_method(c, _S[e.selector]!, e.imp, e.types, proto) }
            }
        }
        var s: AnyClass? = _getSuperclass(t)
        while let k = s { if let list = entries[ObjectIdentifier(k)] { take(list, from: nil) }; s = _getSuperclass(k) }
        for i in protocols(of: t) {
            let p = _generatedProtocols[i]
            take(reached(i, from: t), from: p.name)
            so_add_protocol(c, p.name)
        }
        if !answering.protocols(of: t, ask: { _ in t is any _SIMAnswering.Type }).isEmpty {
            so_add_method(c, so_sel("respondsToSelector:"), _answersImp, "B@::", nil)
            so_add_method(c, so_sel("forwardingTargetForSelector:"), _targetImp, "@@::", nil)
        }
        addActions(own?.actions.keys.filter { !$0.hasPrefix("?") } ?? [], to: c)
    }
    /// When a parent class conforms, Swift calls what that class or one above it has, and overrides of those. An optional method that only
    /// a subclass has is in the subclass's table. Where a generic class is involved it is out of reach, as on iOS, unless it is marked
    /// @objc with its Objective-C name.
    private func reached(_ i: Int, from t: AnyClass) -> [_Entry] {
        let p = _generatedProtocols[i]
        func matches(_ c: AnyClass) -> Bool { protocols(of: c).contains(i) }
        guard let mine = own(t), let parent = _getSuperclass(t), matches(parent) else { return p.entries }
        var names: Set<String> = [], s: AnyClass? = parent
        while let k = s, k != NSObject.self, bySwift[ObjectIdentifier(k)].map({ byClass[$0] == nil }) ?? true {
            guard let m = own(k) else { return p.entries }
            s = _getSuperclass(k)
            if !(s.map(matches) ?? false) { names.formUnion(m.names) }
        }
        if let s, matches(s) { return p.entries }  // one of UIKit's own classes conforms, whose methods Objective-C calls
        return p.entries.filter { !$0.isOptional || !mine.names.contains($0.name) || names.contains($0.name) || mine.actions["?" + $0.name] != nil || mine.actions[String(cString: so_sel_name(_S[$0.selector]!))] != nil }
    }
    private func addActions(_ names: [String], to c: _P) {
        for name in names { so_add_method(c, so_sel(name), _actionImp, "@@:" + String(repeating: "@", count: name.filter { $0 == ":" }.count), nil) }  // storyboards count an outlet's arguments
    }
    /// What an app adds to one of UIKit's own classes in an extension: Objective-C has to find it as well, as it would find a category.
    func extend(_ t: AnyClass, _ names: [String]) {
        lock.lock(); defer { lock.unlock() }
        if let c = bySwift[ObjectIdentifier(t)], byClass[c] != nil { addActions(names, to: c) }
    }

    // MARK: Swift objects that aren't UIKit's, such as a data source

    private var live: [ObjectIdentifier: _P] = [:]
    func box(_ o: AnyObject) -> _P {
        lock.lock(); defer { lock.unlock() }
        let id = ObjectIdentifier(o), t = Swift.type(of: o) as AnyClass
        if let p = live[id] { return p }
        let cls = boxClass(t)
        let p = so_alloc(cls), s = Unmanaged.passUnretained(o).toOpaque()
        so_swift_unowned_retain(s)  // keeps the memory, not the object, so that `alive` can be asked
        so_set_swift(p, s)
        live[id] = p
        return p
    }
    private func boxClass(_ t: AnyClass) -> _P {
        if let c = boxes[ObjectIdentifier(t)] { return c }
        var parent = so_class("NSObject")!
        if let s = _getSuperclass(t), s != NSObject.self { parent = boxClass(s) }
        loadMembers()
        let c = so_peer_class(_typeName(t), parent)
        boxes[ObjectIdentifier(t)] = c
        types[c] = t
        add(to: c, t)
        so_add_method(c, so_sel("init"), unsafeBitCast(_boxInit, to: _P.self), "@@:", nil)
        if parent == so_class("NSObject")!, t is NSObject.Type {
            so_add_method(c, so_sel("isEqual:"), unsafeBitCast(_boxEqual, to: _P.self), "B@:@", nil)
            so_add_method(c, so_sel("hash"), unsafeBitCast(_boxHash, to: _P.self), "Q@:", nil)
        }
        if t is any NSCopying.Type { so_add_method(c, so_sel("copyWithZone:"), unsafeBitCast(_copyThunk, to: _P.self), "@24@0:8^{_NSZone=}16", nil) }
        so_peer_ready(c)
        return c
    }
    /// Takes `p`, made by Objective-C, as the other half of a new Swift object.
    func adopt(_ p: _P, _ o: AnyObject) {
        lock.lock(); defer { lock.unlock() }
        let s = Unmanaged.passUnretained(o).toOpaque()
        so_swift_unowned_retain(s)
        so_set_swift(p, s)
        live[ObjectIdentifier(o)] = p
    }
    /// Frees the Objective-C halves of Swift objects that are gone. Runs once a frame.
    func purge() {
        _contexts.forget()
        _forgetResults()
        lock.lock(); defer { lock.unlock() }
        for (id, p) in live {
            guard let s = so_swift(p), so_swift_is_dead(s) else { continue }
            live[id] = nil
            so_set_swift(p, nil)
            so_release(p)
            so_swift_unowned_release(s)
        }
    }
}
/// Optional methods that the data source in Lists.swift overrides. Only app classes tell which methods they have.
private let _ownMoves: Set = ["collectionView(_:canMoveItemAt:)", "collectionView(_:moveItemAt:to:)"]
let _classes = _Classes()

/// `init` of an app's NSObject class that Objective-C makes, such as the app delegate.
private let _boxInit: @convention(c) (_P, _P) -> _P? = { p, _ in
    guard so_swift(p) == nil, let type = _classes.swift(for: so_object_class(p)) else { return p }
    let o = _new(type)
    _classes.adopt(p, o)
    return Unmanaged.passRetained(o).toOpaque() == so_swift(p) ? p : nil
}

/// An app's NSObject class says itself which of its objects are equal.
private let _boxEqual: @convention(c) (_P, _P, _P?) -> Bool = { p, _, other in
    if p == other { return true }
    guard let other, let o = _live(p) as? NSObject else { return false }
    return o.isEqual(_fromAny(other))
}
private let _boxHash: @convention(c) (_P, _P) -> UInt = { p, _ in (_live(p) as? NSObject).map { UInt(bitPattern: $0.hash) } ?? UInt(bitPattern: p) }

/// The Objective-C object for any Swift object.
func _object(_ o: AnyObject) -> _P { (o as? _SIMObject)?._p ?? (o is NSNull ? so_null() : _classes.box(o)) }
func _objectOrNil(_ o: AnyObject?) -> _P? { guard let o else { return nil }; return (o as? _SIMObject)?._p ?? _classes.box(o) }
/// The same for a value that a Swift method returns to Objective-C.
func _returned(_ o: _SIMObject?) -> _P? { o?._p.map { so_autorelease(so_retain($0)) } }
func _returned_object(_ o: AnyObject) -> _P? { so_autorelease(so_retain(_object(o))) }
func _returned_objectOrNil(_ o: AnyObject?) -> _P? { _objectOrNil(o).map { so_autorelease(so_retain($0)) } }
func _returned_any(_ o: Any?) -> _P? { _any(o).map { so_autorelease(so_retain($0)) } }
/// The live Swift object behind an Objective-C one, for calls from Objective-C.
@inline(__always) func _live(_ p: _P) -> AnyObject? {
    so_swift(p).map { Unmanaged<AnyObject>.fromOpaque($0).takeUnretainedValue() }
}
/// `copyWithZone:` of an app's class, so that copies made by the framework keep what the app added.
let _copyThunk: @convention(c) (_P, _P, _P?) -> _P? = { o, s, zone in
    guard let v = _live(o) as? any NSCopying else { return unsafeBitCast(_framework(o, s), to: (@convention(c) (_P, _P, _P?) -> _P?).self)(o, s, zone) }
    // The copy must live until it is retained: nothing else holds it yet.
    let copy = v.copy(with: nil)
    return withExtendedLifetime(copy) { _any(copy).map { so_retain($0) } }
}
func _framework(_ p: _P, _ s: _P) -> _P { so_lookup(p, so_framework_class(p), s) }

extension UNNotificationResponse {
  /// The window that the tap belongs to. An app has one here.
  @MainActor @preconcurrency public var targetScene: UIScene? { UIApplication.shared.connectedScenes.first }
}
