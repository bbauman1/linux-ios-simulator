import Combine
import Foundation

// addObserver and observeValue for any object, by the name of a property

/// An app's class that derives from NSObject itself. Linux Foundation has nothing there to override, so simrewrite adds this protocol
/// where the app overrides `observeValue`. Classes that derive from UIKit's have a method to override.
public protocol _SIMKeyPathObserver: NSObject {
    func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?)
}
/// The structure in an NSValue, because Linux can't convert one by itself. Anything else stays as it is.
func _geometry(_ v: Any) -> Any {
    guard let v = v as? NSValue, let n = v._numbers else { return v }
    return switch n.count {
    case 2: v.cgPointValue
    case 3: v.cgSizeValue
    case 4: v.cgRectValue
    case 6: v.cgAffineTransformValue
    default: v.caTransform3DValue
    }
}
func _tellObserver(_ observer: NSObject, _ path: String, _ object: Any, _ change: [NSKeyValueChangeKey: Any], _ context: UnsafeMutableRawPointer?) {
    // Swift apps ask for `as? CGSize`. A player has no rectangles: four numbers are a time there.
    let hasTimes = object is any _SIMWatched && !(object is _SIMObject)
    let change = change.mapValues { hasTimes && ($0 as? NSValue)?._numbers?.count == 4 ? $0 : _geometry($0) }
    if let o = observer as? _SIMObject { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
    else if let o = observer as? any _SIMKeyPathObserver { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
}
nonisolated(unsafe) private var toldAbout: Set<String> = []
/// Who watches the app's own objects, for removeObserver
nonisolated(unsafe) private var ownWatches: [(observer: Observer, object: ObjectIdentifier, path: String, context: UnsafeMutableRawPointer?, token: NSKeyValueObservation)] = []
private final class Observer { weak var object: NSObject?; init(_ o: NSObject) { object = o } }
private let tellingLock = NSLock()
/// An object of one of the app's own classes. See FoundationAdditions/PropertyWatching.swift.
private func watchOwn(_ object: NSObject, _ path: String, _ options: NSKeyValueObservingOptions, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) {
    nonisolated(unsafe) let context = context
    func plain(_ v: Any?) -> Any {
        guard let v else { return NSNull() }
        let m = Mirror(reflecting: v)
        return m.displayStyle == .optional ? plain(m.children.first?.value) : v
    }
    let read = { (o: NSObject) in _ownValue(o, path) ?? NSNull() }
    let tell = { [weak object, weak observer] (old: Any?) in
        guard let object, let observer else { return }
        var change: [NSKeyValueChangeKey: Any] = [.kindKey: NSKeyValueChange.setting.rawValue]
        if options.contains(.new) { change[.newKey] = read(object) }
        if options.contains(.old), let old { change[.oldKey] = plain(old) }
        _tellObserver(observer, path, object, change, context)
    }
    if options.contains(.initial) { tell(nil) }
    var before: Any?
    let token = _simWatch(object, path) { [weak object] change in
        guard case .did(let old) = change else { before = object.map(read); return }
        let was = old ?? before
        before = nil
        tell(was)
    }
    tellingLock.lock(); defer { tellingLock.unlock() }
    ownWatches.removeAll { $0.observer.object == nil }
    ownWatches.append((Observer(observer), ObjectIdentifier(object), path, context, token))
}
/// Nothing tells when a Progress or an OperationQueue changes, so their `observe(_:)` looks again and again.
private func watchFoundation(_ object: NSObject, _ path: String, _ options: NSKeyValueObservingOptions, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) -> Bool {
    nonisolated(unsafe) let context = context; let held = Observer(observer)
    func told<O: NSObject, V>(_ object: O, _ change: NSKeyValueObservedChange<V>) {
        guard let observer = held.object else { return }
        var all: [NSKeyValueChangeKey: Any] = [.kindKey: NSKeyValueChange.setting.rawValue]
        if options.contains(.new), let new = change.newValue { all[.newKey] = new }
        if options.contains(.old), let old = change.oldValue { all[.oldKey] = old }
        _tellObserver(observer, path, object, all, context)
    }
    let token: NSKeyValueObservation
    if let o = object as? Progress {
        switch path {
        case "fractionCompleted": token = o.observe(\.fractionCompleted, options: options) { told($0, $1) }
        case "completedUnitCount": token = o.observe(\.completedUnitCount, options: options) { told($0, $1) }
        case "totalUnitCount": token = o.observe(\.totalUnitCount, options: options) { told($0, $1) }
        case "finished", "isFinished": token = o.observe(\.isFinished, options: options) { told($0, $1) }
        case "cancelled", "isCancelled": token = o.observe(\.isCancelled, options: options) { told($0, $1) }
        case "paused", "isPaused": token = o.observe(\.isPaused, options: options) { told($0, $1) }
        default: return false
        }
    } else if let o = object as? OperationQueue {
        switch path {
        case "operationCount": token = o.observe(\.operationCount, options: options) { told($0, $1) }
        case "operations": token = o.observe(\.operations, options: options) { told($0, $1) }
        default: return false
        }
    } else { return false }
    tellingLock.lock(); defer { tellingLock.unlock() }
    ownWatches.removeAll { $0.observer.object == nil }
    ownWatches.append((held, ObjectIdentifier(object), path, context, token))
    return true
}
/// Works in a deinit too, where nothing refers to the object weakly any more.
private func forgetOwn(_ object: NSObject, _ path: String, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) {
    tellingLock.lock(); defer { tellingLock.unlock() }
    let id = ObjectIdentifier(object)
    if let i = ownWatches.lastIndex(where: { $0.object == id && $0.path == path && ($0.observer.object === observer || $0.observer.object == nil) && (context == nil || $0.context == context) }) {
        ownWatches.remove(at: i).token.invalidate()
    }
}
extension NSObjectProtocol where Self: NSObject {
    /// For the app's own classes.
    @_disfavoredOverload
    public func publisher<Value>(for keyPath: KeyPath<Self, Value>, options: NSKeyValueObservingOptions = [.initial, .new]) -> AnyPublisher<Value, Never> {
        _changes(of: self, keyPath, options) { path, handler in self.observe(path, options: [.new]) { o, _ in handler(o) } }
    }
}
extension NSObject {
    /// In place of `super.awakeFromNib` where the class above is NSObject.
    public func _simAwoke() {}
    /// What simrewrite puts in place of `super.observeValue`. Apple's throws an exception, because nobody handled the change.
    public func _simUnobserved(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}
    /// For code that only knows that it has an NSObject.
    @_disfavoredOverload
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        if let o = self as? any _SIMWatched { return o.addObserver(observer, forKeyPath: path, options: options, context: context) }
        if let o = self as? _SIMObject { return _watchFrames(o, path, options, observer, context) }
        if let o = self as? UserDefaults { return watchDefaults(o, path, options, observer, context) }
        if watchFoundation(self, path, options, observer, context) { return }
        watchOwn(self, path, options, observer, context)
        // Objects of Linux Foundation don't tell anyone about their changes.
        guard String(reflecting: type(of: self)).hasPrefix("Foundation.") else { return }
        let name = "\(type(of: self)).\(path)"
        tellingLock.lock(); let isNew = toldAbout.insert(name).inserted; tellingLock.unlock()
        if isNew { FileHandle.standardError.write(Data("tapsim: changes of \(name) can't be watched with addObserver on Linux. The observer won't be called.\n".utf8)) }
    }
    @_disfavoredOverload
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        if let o = self as? any _SIMWatched { return o.removeObserver(observer, forKeyPath: path, context: context) }
        if let o = self as? _SIMObject { return _forgetFrames(o, path, observer) }
        if let o = self as? UserDefaults { return forgetDefaults(o, path, observer, context) }
        forgetOwn(self, path, observer, context)
    }
}

// UserDefaults says that something changed, but not what. So the last value of each watched key is kept.
private final class DefaultsWatch: @unchecked Sendable {
    weak var defaults: UserDefaults?
    weak var observer: NSObject?
    let key: String, context: UnsafeMutableRawPointer?
    var last: NSObject?, token: (any NSObjectProtocol)?
    init(_ defaults: UserDefaults, _ observer: NSObject, _ key: String, _ context: UnsafeMutableRawPointer?) {
        self.defaults = defaults; self.observer = observer; self.key = key; self.context = context
    }
    deinit { if let token { NotificationCenter.default.removeObserver(token) } }
}
nonisolated(unsafe) private var defaultsWatches: [DefaultsWatch] = []
private let defaultsLock = NSLock()

private func watchDefaults(_ defaults: UserDefaults, _ key: String, _ options: NSKeyValueObservingOptions, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) {
    let watch = DefaultsWatch(defaults, observer, key, context)
    func value() -> NSObject? { defaults.object(forKey: key).map { $0 as? NSObject ?? NSString(string: "\($0)") } }
    watch.last = value()
    // Any object: two UserDefaults of one app show the same values
    watch.token = NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: nil) { [weak watch] _ in
        guard let watch, let defaults = watch.defaults, let observer = watch.observer else { return }
        let new = defaults.object(forKey: watch.key), object = new.map { $0 as? NSObject ?? NSString(string: "\($0)") }
        defaultsLock.lock(); let old = watch.last, changed = old != object; watch.last = object; defaultsLock.unlock()
        guard changed else { return }
        var change: [NSKeyValueChangeKey: Any] = [.kindKey: NSKeyValueChange.setting.rawValue]
        if options.contains(.new) { change[.newKey] = new ?? NSNull() }
        if options.contains(.old) { change[.oldKey] = old ?? NSNull() }
        _tellObserver(observer, watch.key, defaults, change, watch.context)
    }
    defaultsLock.lock(); defaultsWatches.removeAll { $0.observer == nil || $0.defaults == nil }; defaultsWatches.append(watch); defaultsLock.unlock()
    if options.contains(.initial) {
        var change: [NSKeyValueChangeKey: Any] = [.kindKey: NSKeyValueChange.setting.rawValue]
        if options.contains(.new) { change[.newKey] = defaults.object(forKey: key) ?? NSNull() }
        _tellObserver(observer, key, defaults, change, context)
    }
}
private func forgetDefaults(_ defaults: UserDefaults, _ key: String, _ observer: NSObject, _ context: UnsafeMutableRawPointer?) {
    defaultsLock.lock(); defer { defaultsLock.unlock() }
    if let i = defaultsWatches.lastIndex(where: { $0.defaults === defaults && $0.observer === observer && $0.key == key && (context == nil || $0.context == context) }) {
        defaultsWatches.remove(at: i)
    }
}
