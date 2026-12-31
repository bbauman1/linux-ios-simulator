import Foundation

// addObserver and observeValue for any object, by the name of a property

/// An app's class that derives from NSObject itself. Linux Foundation has nothing there to override, so simrewrite adds this protocol
/// where the app overrides `observeValue`. Classes that derive from UIKit's have a method to override.
public protocol _SIMKeyPathObserver: NSObject {
    func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?)
}
func _tellObserver(_ observer: NSObject, _ path: String, _ object: Any, _ change: [NSKeyValueChangeKey: Any], _ context: UnsafeMutableRawPointer?) {
    // Swift apps ask for `as? CGSize`, and Linux can't convert an NSValue to one by itself. A player has no rectangles: four numbers are a time there.
    let hasTimes = object is any _SIMWatched && !(object is _SIMObject)
    let change = change.mapValues { v -> Any in
        guard let v = v as? NSValue, let n = v._numbers else { return v }
        return switch n.count {
        case 2: v.cgPointValue
        case 3: v.cgSizeValue
        case 4: hasTimes ? v : v.cgRectValue
        case 6: v.cgAffineTransformValue
        default: v.caTransform3DValue
        }
    }
    if let o = observer as? _SIMObject { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
    else if let o = observer as? any _SIMKeyPathObserver { o.observeValue(forKeyPath: path, of: object, change: change, context: context) }
}
nonisolated(unsafe) private var toldAbout: Set<String> = []
private let tellingLock = NSLock()
extension NSObject {
    /// In place of `super.awakeFromNib` where the class above is NSObject.
    public func _simAwoke() {}
    /// What simrewrite puts in place of `super.observeValue`. Apple's throws an exception, because nobody handled the change.
    public func _simUnobserved(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}
    /// For code that only knows that it has an NSObject. UIKit's objects can be watched, and so can the players, web views and others that tell
    /// their watchers. Swift on Linux can't see changes of any other object, such as one of the app's own classes.
    @_disfavoredOverload
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        if let o = self as? any _SIMWatched { return o.addObserver(observer, forKeyPath: path, options: options, context: context) }
        if let o = self as? _SIMObject { return _watchFrames(o, path, options, observer, context) }
        if let o = self as? UserDefaults { return watchDefaults(o, path, options, observer, context) }
        let name = "\(type(of: self)).\(path)"
        tellingLock.lock(); let isNew = toldAbout.insert(name).inserted; tellingLock.unlock()
        if isNew { FileHandle.standardError.write(Data("tapsim: changes of \(name) can't be watched with addObserver, because Swift on Linux has no key-value observing. The observer won't be called.\n".utf8)) }
    }
    @_disfavoredOverload
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        if let o = self as? any _SIMWatched { return o.removeObserver(observer, forKeyPath: path, context: context) }
        if let o = self as? _SIMObject { return _forgetFrames(o, path, observer) }
        if let o = self as? UserDefaults { forgetDefaults(o, path, observer, context) }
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
