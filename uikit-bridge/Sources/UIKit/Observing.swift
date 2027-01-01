import Combine
import Foundation

// Key-value observing for the framework classes that apps watch, such as AVPlayer and WKWebView. Linux Foundation has none, so these
// objects tell their watchers themselves.

public final class _SIMWatchers: @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var looks: [Int: () -> Void] = [:], next = 0
    fileprivate var named: [(observer: Weak, path: String, token: NSKeyValueObservation, object: Weak, id: ObjectIdentifier)] = []
    struct Weak { weak var object: NSObject? }
    public init() {}
    /// Something may have changed: everyone compares what they watch.
    public func tell() {
        lock.lock(); let all = looks.sorted { $0.key < $1.key }.map(\.value); lock.unlock()
        for look in all { look() }
    }
    func add(_ look: @escaping () -> Void) -> NSKeyValueObservation {
        lock.lock(); let n = next; next += 1; looks[n] = look; lock.unlock()
        return NSKeyValueObservation { [weak self] in guard let self else { return }; lock.lock(); looks[n] = nil; lock.unlock() }
    }
}
public protocol _SIMWatched: NSObject {
    var _watchers: _SIMWatchers { get }
    func _watchedValue(_ keyPath: String) -> Any?
}

private func same<T>(_ a: T, _ b: T) -> Bool {
    func equal<E: Equatable>(_ x: E) -> Bool { (b as? E) == x }
    if let a = a as? any Equatable { return equal(a) }
    let x = Mirror(reflecting: a), y = Mirror(reflecting: b)
    if x.displayStyle == .optional { return x.children.isEmpty && y.children.isEmpty || !x.children.isEmpty && !y.children.isEmpty && x.children.first!.value as AnyObject === y.children.first!.value as AnyObject }
    if x.displayStyle == .class { return a as AnyObject === b as AnyObject }
    return false
}
@_silgen_name("SIMSetWatchers") private func setWatchers(_ f: @convention(c) () -> Void)
private let frameWatchers: _SIMWatchers = { setWatchers { frameWatchers.tell() }; return _SIMWatchers() }()
private func watch<O: _SIMObject, Value>(_ o: O, _ keyPath: KeyPath<O, Value>, _ options: NSKeyValueObservingOptions, _ watchers: _SIMWatchers, _ changeHandler: @escaping @Sendable (O, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
    var last = o[keyPath: keyPath]
    if options.contains(.initial) { changeHandler(o, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
    let look = { [weak o] in
        guard let o else { return }
        let now = o[keyPath: keyPath], old = last
        guard !same(now, old) else { return }
        last = now
        changeHandler(o, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
    }
    return atOnce(o, _name(of: keyPath), watchers.add(look), look)
}
#if _runtime(_ObjC)
private func _name(of path: AnyKeyPath) -> String? { nil }
private func atOnce(_ o: NSObject, _ path: String?, _ frames: NSKeyValueObservation, _ look: @escaping () -> Void) -> NSKeyValueObservation { frames }
#else
private func _name(of path: AnyKeyPath) -> String? { _simName(of: path) }
/// A property that the app itself adds to a view or a controller tells at once when it changes.
private func atOnce(_ o: NSObject, _ path: String?, _ frames: NSKeyValueObservation, _ look: @escaping () -> Void) -> NSKeyValueObservation {
    guard let path else { return frames }
    let own = _simWatch(o, path) { if case .did = $0 { look() } }
    return NSKeyValueObservation { frames.invalidate(); own.invalidate() }
}
#endif
extension NSObjectProtocol where Self: _SIMObject {
    /// For views, controllers and layers. Nothing tells us about their changes one by one, so they are looked at once a frame, after layout:
    /// the handler runs in the same frame as on iOS, but later than the change itself, and once for several changes.
    @_disfavoredOverload
    public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        watch(self, keyPath, options, frameWatchers, changeHandler)
    }
    @_disfavoredOverload
    public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
        _changes(of: self, keyPath, options) { path, handler in self.observe(path, options: [.new]) { o, _ in handler(o) } }
    }
}
func _changes<O: NSObjectProtocol, Value>(of object: O, _ keyPath: KeyPath<O, Value>, _ options: NSKeyValueObservingOptions, _ observe: @escaping (KeyPath<O, Value>, @escaping @Sendable (O) -> Void) -> NSKeyValueObservation) -> AnyPublisher<Value, Never> {
    nonisolated(unsafe) let path = keyPath
    return Deferred {
        let subject = PassthroughSubject<Value, Never>()
        nonisolated(unsafe) let send = subject
        let watch = observe(path) { o in send.send(o[keyPath: path]) }
        let changes = subject.handleEvents(receiveCancel: { watch.invalidate() })
        return options.contains(.initial) ? changes.prepend(object[keyPath: path]).eraseToAnyPublisher() : changes.eraseToAnyPublisher()
    }.eraseToAnyPublisher()
}
func _watchFrames(_ o: _SIMObject, _ path: String, _ options: NSKeyValueObservingOptions, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) {
    watch(o, path, options, observer, context, frameWatchers) { ($0 as? _SIMObject)?.value(forKeyPath: path) }
}
func _forgetFrames(_ o: _SIMObject, _ path: String, _ observer: NSObject) { forget(o, path, observer, frameWatchers) }
private func watch(_ object: NSObject, _ path: String, _ options: NSKeyValueObservingOptions, _ observer: NSObject, _ context: UnsafeMutableRawPointer?, _ watchers: _SIMWatchers, _ value: @escaping (NSObject) -> Any?) {
    nonisolated(unsafe) let context = context
    var last = value(object)
    let tell = { [weak object, weak observer] (now: Any?, old: Any?) in
        guard let object, let observer else { return }
        var change: [NSKeyValueChangeKey: Any] = [.kindKey: 1]
        if options.contains(.new) { change[.newKey] = now ?? NSNull() }
        if options.contains(.old) { change[.oldKey] = old ?? NSNull() }
        _tellObserver(observer, path, object, change, context)
    }
    if options.contains(.initial) { tell(last, nil) }
    let look = { [weak object] in
        guard let object else { return }
        let now = value(object), old = last
        if now == nil && old == nil { return }
        if let a = now, let b = old, same(a, b) { return }
        last = now
        tell(now, old)
    }
    let token = atOnce(object, path, watchers.add(look), look)
    // Objects that are gone can't change any more
    watchers.named.removeAll { if $0.object.object == nil { $0.token.invalidate(); return true }; return false }
    watchers.named.append((.init(object: observer), path, token, .init(object: object), ObjectIdentifier(object)))
}
/// Works in a deinit too, where nothing refers to the object weakly any more.
private func forget(_ object: NSObject, _ path: String, _ observer: NSObject, _ watchers: _SIMWatchers) {
    guard let i = watchers.named.lastIndex(where: { $0.path == path && $0.id == ObjectIdentifier(object) && ($0.observer.object === observer || $0.observer.object == nil) }) else { return }
    watchers.named.remove(at: i).token.invalidate()
}
extension _SIMWatched {
    public func _watchedValue(_ keyPath: String) -> Any? { value(forKeyPath: keyPath) }
    public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        var last = self[keyPath: keyPath]
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
        return _watchers.add { [weak self] in
            guard let self else { return }
            let now = self[keyPath: keyPath], old = last
            guard !same(now, old) else { return }
            last = now
            changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
        }
    }
    public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
        _changes(of: self, keyPath, options) { path, handler in self.observe(path, options: [.new]) { o, _ in handler(o) } }
    }
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        _addWatcher(observer, path, options, context)
    }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) { _removeWatcher(observer, path) }
    /// Where Foundation observes by itself, the class overrides addObserver and removeObserver to call these.
    public func _addWatcher(_ observer: NSObject, _ path: String, _ options: NSKeyValueObservingOptions, _ context: UnsafeMutableRawPointer?) {
        watch(self, path, options, observer, context, _watchers) { ($0 as? any _SIMWatched)?._watchedValue(path) }
    }
    public func _removeWatcher(_ observer: NSObject, _ path: String) { forget(self, path, observer, _watchers) }
}
