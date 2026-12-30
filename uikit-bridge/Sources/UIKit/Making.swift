// Making an object from a class that is only known when the program runs, as in `Cell()` where `Cell: UITableViewCell` is a generic
// parameter, or `Self()`. Swift allows that only for initializers that every subclass is sure to have, which on iOS is true of
// the ones that come from Objective-C. A protocol's initializers are sure too, so these make the object the way Objective-C would.

import SimObjC

public protocol _SIMMade {}
extension _SIMObject: _SIMMade {}

private func _made<T>(_ type: T.Type, _ selector: String, _ call: (_P, _P, _P) -> _P?) -> T {
    let p = so_alloc(_classes.objc(for: type as! AnyClass)), s = so_sel(selector)
    guard let r = call(so_lookup(p, nil, s), p, s) else { fatalError("\(type) can't be made with \(selector)") }
    defer { so_release(r) }
    return _wrap(r) as! T
}
extension _SIMMade where Self: _SIMObject {
    public init() { self = _made(Self.self, "init") { f, o, s in unsafeBitCast(f, to: (@convention(c) (_P, _P) -> _P?).self)(o, s) } }
}
extension _SIMMade where Self: UIView {
    @preconcurrency @MainActor public init() { self = _made(Self.self, "init") { f, o, s in unsafeBitCast(f, to: (@convention(c) (_P, _P) -> _P?).self)(o, s) } }
    @preconcurrency @MainActor public init(frame: CGRect) { self = _made(Self.self, "initWithFrame:") { f, o, s in unsafeBitCast(f, to: (@convention(c) (_P, _P, SO4) -> _P?).self)(o, s, _c4(frame)) } }
}
extension _SIMMade where Self: UIViewController {
    @preconcurrency @MainActor public init() { self = _made(Self.self, "init") { f, o, s in unsafeBitCast(f, to: (@convention(c) (_P, _P) -> _P?).self)(o, s) } }
    @preconcurrency @MainActor public init(nibName: String?, bundle: Bundle?) {
        self = _made(Self.self, "initWithNibName:bundle:") { f, o, s in unsafeBitCast(f, to: (@convention(c) (_P, _P, _P?, _P?) -> _P?).self)(o, s, _any(nibName), _any(bundle)) }
    }
}
