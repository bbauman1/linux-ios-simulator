// What uikit-bridge/Sources/SwiftUIHosting, which joins SwiftUI and UIKit, needs from UIKit. With stock Swift, it gets the same
// from uikit-bridge/Sources/UIKit/Hosting.swift.
import ObjectiveC
import UIKit
import Glibc

// These are C functions of uikit/ that only take pointers, so calling them as Swift ones is the same.
@_silgen_name("SIMAddFrameClient") private func addFrameClient(_ client: AnyObject)
@_silgen_name("SIMHostLaunchWith") private func launchWith(_ delegate: AnyObject, _ launched: @convention(block) () -> Void)
@_silgen_name("SOPlayFlow") private func playFlow(_ delegate: NSString) -> Int32
@_silgen_name("SIMContext") private func renderer(of c: CGContext) -> UnsafeMutableRawPointer

/// Something that wants a call before each frame.
@MainActor protocol _SIMFrameClient: AnyObject { func _frame(at time: Double) }
@MainActor enum _SIMFrames {
  private struct Entry { weak var client: (any _SIMFrameClient)? }
  private static var clients: [Entry] = []
  private static var source: Source?
  private final class Source: NSObject {
    @objc func simFrameAtTime(_ now: Double) -> Bool { MainActor.assumeIsolated { _SIMFrames.run() }; return true }
    /// It runs for good, and is not a reason to wait.
    @objc func simNeverSettles() -> Bool { true }
  }
  static func add(_ c: any _SIMFrameClient) {
    if source == nil { source = Source(); addFrameClient(source!) }
    if !clients.contains(where: { $0.client === c }) { clients.append(Entry(client: c)) }
  }
  private static func run() {
    clients.removeAll { $0.client == nil }
    for c in clients { c.client?._frame(at: UIKit.CACurrentMediaTime()) }
  }
}

private func add(_ name: String, _ types: String, to view: UIView, _ block: Any) {
  _ = class_addMethod(type(of: view), Selector(name), imp_implementationWithBlock(block), types)
}
/// A view that tells the keyboard which text is before its cursor, so that shift goes on and off by itself.
protocol _SIMTypedText: UIView { var _textBeforeCaret: String { get }; var _wantsKeyboard: Bool { get }; func _pressKey(_ name: String) -> Bool }
@MainActor func _simUseTypedText(_ v: any _SIMTypedText) {
  let text: @convention(block) (AnyObject) -> NSString? = { o in MainActor.assumeIsolated { ((o as? any _SIMTypedText)?._textBeforeCaret).map { $0 as NSString } } }
  add("simBeforeCaret", "@@:", to: v, text)
  let wants: @convention(block) (AnyObject) -> Bool = { o in MainActor.assumeIsolated { (o as? any _SIMTypedText)?._wantsKeyboard ?? true } }
  add("simWantsKeyboard", "C@:", to: v, wants)
  let press: @convention(block) (AnyObject, NSString) -> Bool = { o, name in let name = name as String; return MainActor.assumeIsolated { (o as? any _SIMTypedText)?._pressKey(name) ?? false } }
  add("simPressKeyNamed:", "C@:@", to: v, press)
}
/// A view whose height depends on its width, as that of a label does. Auto Layout tells it the width that it found.
protocol _SIMFitsWidth: UIView {
  /// Whether that changes the height
  func _setLayoutWidth(_ width: Double) -> Bool
  var _layoutSize: CGSize { get }
}
@MainActor func _simUseWidth(_ v: any _SIMFitsWidth) {
  let set: @convention(block) (AnyObject, Double) -> Bool = { o, w in MainActor.assumeIsolated { (o as? any _SIMFitsWidth)?._setLayoutWidth(w) ?? false } }
  add("simSetLayoutWidth:", "C@:d", to: v, set)
  let size: @convention(block) (AnyObject) -> CGSize = { o in MainActor.assumeIsolated { (o as? any _SIMFitsWidth)?._layoutSize ?? CGSize(width: -1, height: -1) } }
  add("simLayoutIntrinsicSize", "{CGSize=dd}@:", to: v, size)
}
/// A view that is told when one of its gesture recognizers acts, through the selector `simActed`.
protocol _SIMActing: UIView { func _acted() }
@MainActor func _simUseAction(_ v: any _SIMActing) {
  let acted: @convention(block) (AnyObject) -> Void = { o in MainActor.assumeIsolated { (o as? any _SIMActing)?._acted() } }
  add("simActed", "v@:", to: v, acted)
}
/// For views that take typed text, but show a keyboard of their own if any.
@MainActor func _simKeepKeyboardAway(_ v: UIView) {
  let no: @convention(block) (AnyObject) -> Bool = { _ in false }
  add("simWantsKeyboard", "C@:", to: v, no)
}
/// Whether content of `page` that isn't a UIScrollView goes on under the bars at its top and bottom, which are solid then.
@MainActor func _simShowContentUnder(_ page: UIViewController, top: Bool, bottom: Bool) {
  _ = page.perform(Selector("simShowContentUnder:"), with: NSNumber(value: (top ? 1 : 0) | (bottom ? 4 : 0)))
}
/// Moves a view that something other than UIKit lays out. A new place can mean another safe area, as at the end of a sheet's slide.
@MainActor func _simPlace(_ v: UIView, _ frame: CGRect) {
  let before = v.safeAreaInsets
  v.frame = frame
  if v.safeAreaInsets != before { _ = v.perform(Selector("simSafeAreaChanged")) }
}
/// A scroll view inside `v` shows a veil where it scrolls under SwiftUI's bars. `own` is the height of the one at the top by itself.
@MainActor func _simVeilBars(_ v: UIView, top: CGFloat, bottom: CGFloat, own: CGFloat) { _ = v.perform(Selector("simVeilBars:"), with: NSValue(uiEdgeInsets: UIEdgeInsets(top: top, left: own, bottom: bottom, right: 0))) }
/// For a view that has another safe area now.
@MainActor func _simSafeAreaChanged(_ v: UIView) { _ = v.perform(Selector("simSafeAreaChanged")) }
/// Asked when `c`, or a view controller inside it, is to be dismissed and UIKit has not presented anything from it.
@MainActor func _simTouchesAbove(_ v: UIView, _ above: UIView?) {
  objc_setAssociatedObject(v, unsafeBitCast(Selector("simTouchesAbove"), to: UnsafeRawPointer.self), above, .OBJC_ASSOCIATION_RETAIN_NONATOMIC)
}
@MainActor func _simDismissOutside(_ c: UIViewController, _ run: @escaping () -> Bool) {
  let block: @convention(block) () -> Bool = run
  objc_setAssociatedObject(c, unsafeBitCast(Selector("simDismissOutside"), to: UnsafeRawPointer.self), block, .OBJC_ASSOCIATION_COPY_NONATOMIC)
}
/// Starts UIKit with a delegate that exists already. `launched` runs once the app and its scene are ready, before they become active.
@MainActor func _simStart(delegate: AnyObject, launched: @escaping () -> Void) -> Int32 {
  launchWith(delegate, launched)
  let name = NSStringFromClass(type(of: delegate))
  return getenv("SIM_FLOW") != nil ? playFlow(name as NSString) : UIApplicationMain(CommandLine.argc, CommandLine.unsafeArgv, nil, name)
}
func _new<T: NSObject>(_ type: T.Type) -> AnyObject { type.init() }
extension CGContext { var _simLive: UnsafeMutableRawPointer { renderer(of: self) } }
