import Combine
import Foundation

// Key-value observing of views and layers: observe(\.contentOffset), publisher(for:) and addObserver. UIKit tells when anything
// about the layer changes, and each watcher compares the value it asked for.

/// Lives as long as the layer. Swift's object for a view can be a new one each time.
private final class Watched: @unchecked Sendable {
    let watchers = _SIMWatchers(), object: _P
    var layer: _P?
    init(_ o: _P) { object = o }
    nonisolated(unsafe) static var all: [_P: Watched] = [:]
    static let lock = NSRecursiveLock()
    static func of(_ o: _SIMObject) -> Watched {
        lock.lock(); defer { lock.unlock() }
        if let w = all[o._o] { return w }
        let w = Watched(o._o); all[o._o] = w
        typealias Call = @convention(c) (UnsafeMutableRawPointer) -> Void
        let changed: Call = { Unmanaged<Watched>.fromOpaque($0).takeUnretainedValue().watchers.tell() }
        let gone: Call = { let w = Unmanaged<Watched>.fromOpaque($0); Watched.lock.lock(); Watched.all[w.takeUnretainedValue().object] = nil; Watched.lock.unlock(); w.release() }
        _ = unsafeBitCast(_symbol("SIMWatch")!, to: (@convention(c) (_P, Call, Call, UnsafeMutableRawPointer) -> _P?).self)(o._o, changed, gone, Unmanaged.passRetained(w).toOpaque())
        return w
    }
}
public protocol _SIMDrawn: _SIMObject {}
extension UIView: _SIMDrawn {}
extension CALayer: _SIMDrawn {}

extension _SIMDrawn {
    @_disfavoredOverload
    public func observe<Value>(_ keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [], changeHandler: @escaping (Self, NSKeyValueObservedChange<Value>) -> Void) -> NSKeyValueObservation {
        let watched = Watched.of(self), object = watched.object
        nonisolated(unsafe) let keyPath = keyPath, changeHandler = changeHandler
        nonisolated(unsafe) var last = self[keyPath: keyPath]
        if options.contains(.initial) { changeHandler(self, NSKeyValueObservedChange(_newValue: options.contains(.new) ? last : nil, oldValue: nil)) }
        return watched.watchers.add {
            guard let now = _wrap(object) as? Self else { return }
            let value = now[keyPath: keyPath], old = last
            guard !_same(value, old) else { return }
            last = value
            changeHandler(now, NSKeyValueObservedChange(_newValue: options.contains(.new) ? value : nil, oldValue: options.contains(.old) ? old : nil))
        }
    }
    @_disfavoredOverload
    public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
        nonisolated(unsafe) let path = keyPath
        return Deferred { [self] in
            let subject = PassthroughSubject<Value, Never>()
            let watch = observe(path, options: [.new]) { o, _ in subject.send(o[keyPath: path]) }
            let changes = subject.handleEvents(receiveCancel: { watch.invalidate() })
            return options.contains(.initial) ? changes.prepend(self[keyPath: path]).eraseToAnyPublisher() : changes.eraseToAnyPublisher()
        }.eraseToAnyPublisher()
    }
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        let watched = Watched.of(self), object = watched.object
        nonisolated(unsafe) let context = context
        nonisolated(unsafe) var last = _drawnValue(self, path)
        func tell(_ o: AnyObject, _ now: Any?, _ old: Any?, _ observer: NSObject?) {
            guard let observer else { return }
            var change: [NSKeyValueChangeKey: Any] = [.kindKey: 1]
            if options.contains(.new) { change[.newKey] = now ?? NSNull() }
            if options.contains(.old) { change[.oldKey] = old ?? NSNull() }
            _tellObserver(observer, path, o, change, context)
        }
        if options.contains(.initial) { tell(self, last, nil, observer) }
        let token = watched.watchers.add { [weak observer] in
            guard let o = _wrap(object) else { return }
            let now = _drawnValue(o, path), old = last
            if now == nil && old == nil { return }
            if let a = now, let b = old, _same(a, b) { return }
            last = now
            tell(o, now, old, observer)
        }
        watched.watchers.named.append((.init(object: observer), path, token))
    }
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        let w = Watched.of(self).watchers
        guard let i = w.named.lastIndex(where: { $0.observer.object === observer && $0.path == path }) else { return }
        w.named.remove(at: i).token.invalidate()
    }
}
/// The values that apps watch by name
private func _drawnValue(_ o: AnyObject, _ path: String) -> Any? {
    nonisolated(unsafe) let o = o
    return MainActor.assumeIsolated { () -> _SIMAnyValue in
        var v: Any?
        switch (o, path) {
        case (let s as UIScrollView, "contentOffset"): v = s.contentOffset
        case (let s as UIScrollView, "contentSize"): v = s.contentSize
        case (let s as UIScrollView, "contentInset"): v = s.contentInset
        case (let c as UIControl, "highlighted"), (let c as UIControl, "isHighlighted"): v = c.isHighlighted
        case (let c as UIControl, "selected"), (let c as UIControl, "isSelected"): v = c.isSelected
        case (let c as UIControl, "enabled"), (let c as UIControl, "isEnabled"): v = c.isEnabled
        case (let l as UILabel, "text"): v = l.text
        case (let u as UIView, "frame"), (let u as UIView, "layer.frame"): v = u.frame
        case (let u as UIView, "bounds"), (let u as UIView, "layer.bounds"): v = u.bounds
        case (let u as UIView, "center"), (let u as UIView, "layer.position"): v = u.center
        case (let u as UIView, "alpha"): v = u.alpha
        case (let u as UIView, "hidden"), (let u as UIView, "isHidden"): v = u.isHidden
        case (let l as CALayer, "frame"): v = l.frame
        case (let l as CALayer, "bounds"): v = l.bounds
        case (let l as CALayer, "position"): v = l.position
        case (let l as CALayer, "opacity"): v = l.opacity
        case (let l as CALayer, "hidden"): v = l.isHidden
        default: break
        }
        return _SIMAnyValue(v: v)
    }.v
}
private struct _SIMAnyValue: @unchecked Sendable { let v: Any? }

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
