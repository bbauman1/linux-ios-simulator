import Foundation

// addObserver and observeValue for any object, by the name of a property

/// An app's class that derives from NSObject itself. Linux Foundation has nothing there to override, so simrewrite adds this protocol
/// where the app overrides `observeValue`. Classes that derive from UIKit's have a method to override.
public protocol _SIMKeyPathObserver: NSObject {
    func observeValue(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?)
}
func _tellObserver(_ observer: NSObject, _ path: String, _ object: Any, _ change: [NSKeyValueChangeKey: Any], _ context: UnsafeMutableRawPointer?) {
    // Swift apps ask for `as? CGSize`, and Linux can't convert an NSValue to one by itself.
    let change = change.mapValues { v -> Any in
        guard let v = v as? NSValue, let n = v._numbers else { return v }
        return switch n.count {
        case 2: v.cgPointValue
        case 3: v.cgSizeValue
        case 4: v.cgRectValue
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
    /// What simrewrite puts in place of `super.observeValue`. Apple's throws an exception, because nobody handled the change.
    public func _simUnobserved(forKeyPath keyPath: String?, of object: Any?, change: [NSKeyValueChangeKey: Any]?, context: UnsafeMutableRawPointer?) {}
    /// For code that only knows that it has an NSObject. UIKit's objects can be watched, and so can the players, web views and others that tell
    /// their watchers. Swift on Linux can't see changes of any other object, such as one of the app's own classes.
    @_disfavoredOverload
    public func addObserver(_ observer: NSObject, forKeyPath path: String, options: NSKeyValueObservingOptions = [], context: UnsafeMutableRawPointer?) {
        if let o = self as? any _SIMWatched { return o.addObserver(observer, forKeyPath: path, options: options, context: context) }
        if let o = self as? _SIMObject { return _watchFrames(o, path, options, observer, context) }
        let name = "\(type(of: self)).\(path)"
        tellingLock.lock(); let isNew = toldAbout.insert(name).inserted; tellingLock.unlock()
        if isNew { FileHandle.standardError.write(Data("tapsim: changes of \(name) can't be watched with addObserver, because Swift on Linux has no key-value observing. The observer won't be called.\n".utf8)) }
    }
    @_disfavoredOverload
    public func removeObserver(_ observer: NSObject, forKeyPath path: String, context: UnsafeMutableRawPointer? = nil) {
        if let o = self as? any _SIMWatched { return o.removeObserver(observer, forKeyPath: path, context: context) }
        if let o = self as? _SIMObject { return _forgetFrames(o, path, observer) }
    }
}
