import Combine
import Foundation

// Key-value observing for the framework classes that apps watch, such as AVPlayer and WKWebView. Linux Foundation has none, so these
// objects tell their watchers themselves.

public final class _SIMWatchers: @unchecked Sendable {
    private let lock = NSRecursiveLock()
    private var looks: [Int: () -> Void] = [:], next = 0
    var named: [(observer: Weak, path: String, token: NSKeyValueObservation)] = []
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

func _same<T>(_ a: T, _ b: T) -> Bool {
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
    return watchers.add { [weak o] in
        guard let o else { return }
        let now = o[keyPath: keyPath], old = last
        guard !_same(now, old) else { return }
        last = now
        changeHandler(o, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
    }
}
extension NSObjectProtocol where Self: _SIMObject {
    /// For views, controllers and layers. Nothing tells us about their changes one by one, so they are looked at once a frame, after layout:
    /// the handler runs in the same frame as on iOS, but later than the change itself, and once for several changes.
    @_disfavoredOverload
    public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        watch(self, keyPath, options, frameWatchers, changeHandler)
    }
}
extension _SIMWatched {
    public func _watchedValue(_ keyPath: String) -> Any? { value(forKeyPath: keyPath) }
    public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping @Sendable (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        var last = self[keyPath: keyPath]
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
        return _watchers.add { [weak self] in
            guard let self else { return }
            let now = self[keyPath: keyPath], old = last
            guard !_same(now, old) else { return }
            last = now
            changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? now : nil, oldValue: options.contains(.old) ? old : nil))
        }
    }
    public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
        nonisolated(unsafe) let path = keyPath
        return Deferred { [self] in
            let subject = PassthroughSubject<Value, Never>()
            nonisolated(unsafe) let send = subject
            let watch = observe(path, options: [.new]) { o, _ in send.send(o[keyPath: path]) }
            let changes = subject.handleEvents(receiveCancel: { watch.invalidate() })
            return options.contains(.initial) ? changes.prepend(self[keyPath: path]).eraseToAnyPublisher() : changes.eraseToAnyPublisher()
        }.eraseToAnyPublisher()
    }
    /// The observer is one of the app's classes, see _SIMKeyPathObserver.
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        nonisolated(unsafe) let context = context
        var last = _watchedValue(path)
        let tell = { [weak self, weak observer] (now: Any?, old: Any?) in
            guard let self, let observer else { return }
            var change: [NSKeyValueChangeKey: Any] = [.kindKey: 1]
            if options.contains(.new) { change[.newKey] = now ?? NSNull() }
            if options.contains(.old) { change[.oldKey] = old ?? NSNull() }
            _tellObserver(observer, path, self, change, context)
        }
        if options.contains(.initial) { tell(last, nil) }
        let token = _watchers.add { [weak self] in
            guard let self else { return }
            let now = _watchedValue(path), old = last
            if now == nil && old == nil { return }
            if let a = now, let b = old, _same(a, b) { return }
            last = now
            tell(now, old)
        }
        _watchers.named.append((.init(object: observer), path, token))
    }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        guard let i = _watchers.named.lastIndex(where: { $0.observer.object === observer && $0.path == path }) else { return }
        _watchers.named.remove(at: i).token.invalidate()
    }
}

// MARK: Any object, by the name of a property

/// An app's class that derives from NSObject itself. Linux Foundation has nothing there to override, so simrewrite adds this protocol
/// where the app overrides `observeValue`. Classes that derive from UIKit's have a method to override.
public protocol _SIMKeyPathObserver: NSObject {
    func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?)
}
func _tellObserver(_ observer: NSObject, _ path: String, _ object: Any, _ change: [NSKeyValueChangeKey: Any], _ context: UnsafeMutableRawPointer?) {
    if let o = observer as? _SIMObject { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
    else if let o = observer as? any _SIMKeyPathObserver { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
}
nonisolated(unsafe) private var toldAbout: Set<String> = []
private let tellingLock = NSLock()
extension NSObject {
    /// What simrewrite puts in place of `super.observeValue`. Apple's throws an exception, because nobody handled the change.
    public func _simUnobserved(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}
    /// For code that only knows that it has an NSObject. UIKit's objects can be watched, and so can the players, web views and others that tell
    /// their watchers. Swift on Linux can't see changes of any other object, such as one of the app's own classes.
    @_disfavoredOverload
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        if let o = self as? any _SIMWatched { return o.addObserver(observer, forKeyPath: path, options: options, context: context) }
        if let o = self as? any _SIMDrawn { return o.addObserver(observer, forKeyPath: path, options: options, context: context) }
        let name = "\(type(of: self)).\(path)"
        tellingLock.lock(); let isNew = toldAbout.insert(name).inserted; tellingLock.unlock()
        if isNew { FileHandle.standardError.write(Data("tapsim: changes of \(name) can't be watched with addObserver, because Swift on Linux has no key-value observing. The observer won't be called.\n".utf8)) }
    }
    @_disfavoredOverload
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        if let o = self as? any _SIMWatched { return o.removeObserver(observer, forKeyPath: path, context: context) }
        if let o = self as? any _SIMDrawn { return o.removeObserver(observer, forKeyPath: path, context: context) }
    }
}
