import SimObjC
// What the module that joins SwiftUI and UIKit needs from this one. See Sources/SwiftUIHosting.

/// Something that wants a call before each frame.
@MainActor public protocol _SIMFrameClient: AnyObject {
    func _frame(at time: Double)
    /// Whether something in it moves that comes to an end
    var _isBusy: Bool { get }
}
extension _SIMFrameClient { public var _isBusy: Bool { false } }
@MainActor public enum _SIMFrames {
    private struct Entry { weak var client: (any _SIMFrameClient)? }
    private static var clients: [Entry] = []
    public static func add(_ c: any _SIMFrameClient) { if !clients.contains(where: { $0.client === c }) { clients.append(Entry(client: c)) } }
    static var isBusy: Bool { clients.contains { $0.client?._isBusy == true } }
    static func run() {
        guard !clients.isEmpty else { return }
        clients.removeAll { $0.client == nil }
        for c in clients { c.client?._frame(at: CACurrentMediaTime()) }
    }
}
/// A view that stands for an element of the accessibility tree and that nobody sees.
public protocol _SIMAccessibilityRole: UIView { var _role: String { get }; /** Where a tap works, in the view's coordinates, if that isn't its middle */ var _activation: CGPoint? { get }; /** More fields for UI tests, as JSON */ var _testDetails: String? { get } }
nonisolated(unsafe) private var _withRole: Set<_P> = []
/// Moves a view that something other than UIKit lays out. A new place can mean another safe area, as at the end of a sheet's slide.
@MainActor public func _simPlace(_ v: UIView, _ frame: CGRect) {
    let before = v.safeAreaInsets
    v.frame = frame
    if v.safeAreaInsets != before { so_safe_area_changed(v._o) }
}
/// Whether content of `page` that isn't a UIScrollView goes on under the bars at its top and bottom, which are solid then.
@MainActor public func _simShowContentUnder(_ page: UIViewController, top: Bool, bottom: Bool) { so_content_under(page._o, top, bottom) }
/// For a view that has another safe area now.
/// A scroll view inside `v` shows a veil where it scrolls under SwiftUI's bars. `own` is the height of the one at the top by itself.
@MainActor public func _simVeilBars(_ v: UIView, top: CGFloat, bottom: CGFloat, own: CGFloat) { so_veil_bars(v._o, top, bottom, own) }
@MainActor public func _simSafeAreaChanged(_ v: UIView) { so_safe_area_changed(v._o) }
private final class _Dismisser { let run: () -> Bool; init(_ run: @escaping () -> Bool) { self.run = run } }
/// Asked when `c`, or a view controller inside it, is to be dismissed and UIKit has not presented anything from it.
@MainActor public func _simDismissOutside(_ c: UIViewController, _ run: @escaping () -> Bool) {
    so_dismiss_outside(c._o, { Unmanaged<_Dismisser>.fromOpaque($0).takeUnretainedValue().run() }, Unmanaged.passRetained(_Dismisser(run)).toOpaque(), { Unmanaged<_Dismisser>.fromOpaque($0).release() })
}
/// Touches in `v` go on to the gesture recognizers of `above` and its superviews, instead of those of its own superview.
@MainActor public func _simTouchesAbove(_ v: UIView, _ above: UIView?) { so_touches_above(v._o, above?._o) }
/// For views that take typed text, but show a keyboard of their own if any.
@MainActor public func _simKeepKeyboardAway(_ v: UIView) { so_keep_keyboard_away(v._o) }
/// A view that tells the keyboard which text is before its cursor, so that shift goes on and off by itself.
/// It also says which keyboard it wants. (The names are not UITextInputTraits', whose optional members only rewritten classes can add.)
public protocol _SIMTypedText: UIView {
    var _textBeforeCaret: String { get }
    /// No for a view that only follows the keys of a keyboard that is plugged in.
    var _wantsKeyboard: Bool { get }
    /// A key of a hardware keyboard, such as "command+r". Yes if something used it.
    func _pressKey(_ name: String) -> Bool
    var _keyboardWanted: (type: UIKeyboardType, returnKey: UIReturnKeyType, isSecure: Bool, capitalization: UITextAutocapitalizationType, suggests: Bool, isDark: Bool, needsText: Bool) { get }
}
@MainActor public func _simUseTypedText(_ v: any _SIMTypedText) {
    let text: @convention(c) (_P, _P) -> _P? = { o, _ in (_live(o) as? any _SIMTypedText).map { v in _ns(MainActor.assumeIsolated { v._textBeforeCaret }) } }
    so_add_method(_classes.objc(for: type(of: v)), so_sel("simBeforeCaret"), unsafeBitCast(text, to: _P.self), "@@:", nil)
    func add(_ name: String, _ f: @convention(c) (_P, _P) -> Int) { so_add_method(_classes.objc(for: type(of: v)), so_sel(name), unsafeBitCast(f, to: _P.self), "q@:", nil) }
    add("keyboardType") { o, _ in wanted(o)?.type.rawValue ?? 0 }
    add("returnKeyType") { o, _ in wanted(o)?.returnKey.rawValue ?? 0 }
    add("autocapitalizationType") { o, _ in wanted(o)?.capitalization.rawValue ?? UITextAutocapitalizationType.sentences.rawValue }
    add("keyboardAppearance") { o, _ in (wanted(o)?.isDark == true ? UIKeyboardAppearance.dark : .default).rawValue }
    add("autocorrectionType") { o, _ in (wanted(o)?.suggests == false ? UITextAutocorrectionType.no : .default).rawValue }
    let wants: @convention(c) (_P, _P) -> UInt8 = { o, _ in (_live(o) as? any _SIMTypedText).map { v in MainActor.assumeIsolated { v._wantsKeyboard } } == false ? 0 : 1 }
    so_add_method(_classes.objc(for: type(of: v)), so_sel("simWantsKeyboard"), unsafeBitCast(wants, to: _P.self), "C@:", nil)
    let press: @convention(c) (_P, _P, _P) -> UInt8 = { o, _, name in
        guard let v = _live(o) as? any _SIMTypedText else { return 0 }
        let name = _string(name)
        return MainActor.assumeIsolated { v._pressKey(name) } ? 1 : 0
    }
    so_add_method(_classes.objc(for: type(of: v)), so_sel("simPressKeyNamed:"), unsafeBitCast(press, to: _P.self), "C@:@", nil)
    let secure: @convention(c) (_P, _P) -> UInt8 = { o, _ in wanted(o)?.isSecure == true ? 1 : 0 }
    so_add_method(_classes.objc(for: type(of: v)), so_sel("isSecureTextEntry"), unsafeBitCast(secure, to: _P.self), "C@:", nil)
    let needsText: @convention(c) (_P, _P) -> UInt8 = { o, _ in wanted(o)?.needsText == true ? 1 : 0 }
    so_add_method(_classes.objc(for: type(of: v)), so_sel("enablesReturnKeyAutomatically"), unsafeBitCast(needsText, to: _P.self), "C@:", nil)
}
private func wanted(_ o: _P) -> (type: UIKeyboardType, returnKey: UIReturnKeyType, isSecure: Bool, capitalization: UITextAutocapitalizationType, suggests: Bool, isDark: Bool, needsText: Bool)? {
    guard let v = _live(o) as? any _SIMTypedText else { return nil }
    return MainActor.assumeIsolated { v._keyboardWanted }
}
/// A view whose height depends on its width, as that of a label does. Auto Layout tells it the width that it found.
public protocol _SIMFitsWidth: UIView {
    /// Whether that changes the height
    func _setLayoutWidth(_ width: Double) -> Bool
    var _layoutSize: CGSize { get }
}
nonisolated(unsafe) private var _fitting: Set<_P> = []
@MainActor public func _simUseWidth(_ v: any _SIMFitsWidth) {
    let c = _classes.objc(for: type(of: v))
    guard _fitting.insert(c).inserted else { return }
    so_fits_width(c, { o, w in MainActor.assumeIsolated { (_live(o) as? any _SIMFitsWidth)?._setLayoutWidth(w) ?? false } },
                  { o, out in MainActor.assumeIsolated { if let s = (_live(o) as? any _SIMFitsWidth)?._layoutSize { out[0] = s.width; out[1] = s.height } } })
}
@MainActor public func _simUseRole(_ v: any _SIMAccessibilityRole) {
    let c = _classes.objc(for: type(of: v))
    guard _withRole.insert(c).inserted else { return }
    let role: @convention(c) (_P, _P) -> _P? = { o, _ in (_live(o) as? any _SIMAccessibilityRole).map { v in _ns(MainActor.assumeIsolated { v._role }) } }
    so_add_method(c, so_sel("simAccessibilityRole"), unsafeBitCast(role, to: _P.self), "@@:", nil)
    let point: @convention(c) (_P, _P) -> _P? = { o, _ in (_live(o) as? any _SIMAccessibilityRole).flatMap { v in MainActor.assumeIsolated { v._activation.map { _ns("{\($0.x), \($0.y)}") } } } }
    so_add_method(c, so_sel("simActivation"), unsafeBitCast(point, to: _P.self), "@@:", nil)
    let details: @convention(c) (_P, _P) -> _P? = { o, _ in (_live(o) as? any _SIMAccessibilityRole).flatMap { v in MainActor.assumeIsolated { v._testDetails.map { _ns($0) } } } }
    so_add_method(c, so_sel("simTestDetails"), unsafeBitCast(details, to: _P.self), "@@:", nil)
}
/// A view that is told when one of its gesture recognizers acts, through the selector `simActed`.
public protocol _SIMActing: UIView { func _acted() }
nonisolated(unsafe) private var _acting: Set<_P> = []
@MainActor public func _simUseAction(_ v: any _SIMActing) {
    let c = _classes.objc(for: type(of: v))
    guard _acting.insert(c).inserted else { return }
    let acted: @convention(c) (_P, _P) -> Void = { o, _ in if let v = _live(o) as? any _SIMActing { MainActor.assumeIsolated { v._acted() } } }
    so_add_method(c, so_sel("simActed"), unsafeBitCast(acted, to: _P.self), "v@:", nil)
}
@MainActor private var _launched: (() -> Void)?
/// Starts UIKit with a delegate that exists already. `launched` runs once the app and its scene are ready, before they become active.
@MainActor public func _simStart(delegate: AnyObject, launched: @escaping () -> Void) -> Int32 {
    _launched = launched
    so_launch_with(_any(delegate)!) { MainActor.assumeIsolated { _launched?(); _launched = nil } }
    return _start(principal: nil, delegate: type(of: delegate))
}
extension UIFont {
    /// A font with the renderer's font, which it keeps.
    static func _sim(_ font: UnsafeMutableRawPointer) -> UIFont {
        let c = _class(UIFont.self), s = so_sel("simFontWithRenderer:")
        return _w(UIFont.self, unsafeBitCast(so_class_lookup(c, s), to: (@convention(c) (_P, _P, UnsafeMutableRawPointer) -> _P?).self)(c, s, font))!
    }
    /// The renderer's font.
    public var _simRef: UnsafeMutableRawPointer { let s = so_sel("srFont"); return unsafeBitCast(so_lookup(_o, nil, s), to: (@convention(c) (_P, _P) -> _P?).self)(_o, s)! }
}
