import SwiftUI
import TipKit
import UIKit
import _SwiftUI_UIKit

struct ShareTip: Tip {
  @Parameter static var isSignedIn: Bool = false
  @Parameter(.transient) static var visits: Int = 0
  @Parameter public static var plan: String? = nil
  static let opened = Event(id: "opened")
  static let bought = Event<Purchase>(id: "bought")
  struct Purchase: Codable, Sendable { var price: Double }
  var title: Text { Text("Share it") }
  var message: Text? { Text("Friends can see what you make.") }
  var image: Image? { Image(systemName: "square.and.arrow.up") }
  var rules: [Rule] {
    #Rule(Self.$isSignedIn) { $0 }
    #Rule(Self.$visits, Self.$plan) { $0 >= 2 && $1 != "none" }
    #Rule(Self.opened) { $0.donations.donatedWithin(.week).count >= 3 }
    #Rule(Self.bought) { event in event.donations.filter { $0.price > 5 }.isEmpty }
  }
  var actions: [Action] { Action(id: "more", title: "Learn More"); Action(title: "No") }
}
struct OnceTip: Tip {
  let id: String
  var title: Text { Text("Once") }
  var options: [any TipOption] { Tips.MaxDisplayCount(1); Tip.IgnoresDisplayFrequency(true) }
}
extension Tip where Self == OnceTip { static var once: OnceTip { OnceTip(id: "once") } }
struct PlainTip: Tip { var id: String; var title: Text { Text("Plain \(id)") } }
struct ArrayTip: Tip {
  @Parameter static var ready: Bool? = nil
  var title: Text { Text("Array") }
  var rules: [Rule] { [#Rule(Self.$ready) { $0 == true }] }
  var actions: [Tips.Action] { [Tips.Action(id: "ok", title: "Got it")] }
}

@MainActor func soon(_ what: String, line: Int = #line, _ test: () -> Bool) {
  for _ in 0..<200 { if test() { return check(true, what) }; RunLoop.main.run(until: Date().addingTimeInterval(0.025)) }
  check(false, what, line: line)
}
@MainActor func all(_ view: UIView) -> [UIView] { [view] + view.subviews.flatMap(all) }
final class Heard: @unchecked Sendable { var statuses: [Tips.Status] = []; var actions: [String] = [], open: Set<String> = [] }
struct Logged: TipViewStyle {
  let heard: Heard
  func makeBody(configuration: Configuration) -> some View { let id = configuration.tip.id; return Text(id).onAppear { heard.open.insert(id) }.onDisappear { heard.open.remove(id) } }
}

@main struct TipKitTests {
  @MainActor static func main() async throws {
    let folder = URL(fileURLWithPath: "/tmp/tips-\(ProcessInfo.processInfo.processIdentifier)"), tip = ShareTip()
    let second = CommandLine.arguments.count > 1 ? URL(fileURLWithPath: CommandLine.arguments[1]) : nil
    if let second {
      try Tips.configure([.datastoreLocation(.url(second)), .displayFrequency(.daily)])
      same(ShareTip.isSignedIn, true, "value kept"); same(ShareTip.visits, 0, "transient value gone"); same(ShareTip.opened.donations.count, 3, "events kept")
      same(tip.status, .invalidated(.tipClosed), "closed for good")
      same(PlainTip(id: "a").status, .available, "the same tip"); same(PlainTip(id: "c").status, .pending, "another tip today"); same(OnceTip(id: "new").status, .available, "doesn't wait")
      Tips.showAllTipsForTesting(); same(tip.status, .available, "for testing"); tip.invalidate(reason: .actionPerformed); same(tip.status, .invalidated(.tipClosed), "and closed")
      finish("TipKit, second start"); exit(0)
    }
    same(tip.id, "ShareTip", "name"); same(tip.status, .pending, "not configured"); try Tips.resetDatastore()
    try Tips.configure([.datastoreLocation(.url(folder)), .displayFrequency(.immediate)])
    do { try Tips.configure(); check(false, "twice") } catch { same(error as? TipKitError, .tipsDatastoreAlreadyConfigured, "once only") }
    let heard = Heard()
    let listening = Task { for await status in tip.statusUpdates { heard.statuses.append(status) } }
    ShareTip.isSignedIn = true; ShareTip.visits = 2; await ShareTip.opened.donate(); await ShareTip.opened.donate(); same(tip.status, .pending, "one missing")
    ShareTip.opened.sendDonation(); same(tip.status, .available, "ready"); check(tip.shouldDisplay, "shown")
    ShareTip.plan = "none"; same(tip.status, .pending, "two at once"); ShareTip.plan = nil
    await ShareTip.bought.donate(.init(price: 3)); same(tip.status, .available, "cheap"); same(ShareTip.bought.donations.first?.price, 3, "its price")
    tip.invalidate(reason: .tipClosed); tip.invalidate(reason: .actionPerformed); same(tip.status, .invalidated(.tipClosed), "closed")
    for _ in 0..<50 where heard.statuses.count < 5 { try await Task.sleep(for: .milliseconds(20)) }
    same(heard.statuses, [.pending, .available, .pending, .available, .invalidated(.tipClosed)], "each change"); listening.cancel()
    same(ArrayTip().status, .pending, "nil"); ArrayTip.ready = true; same(ArrayTip().status, .available, "optional")
    Tips.hideAllTipsForTesting(); same(ArrayTip().status, .pending, "hidden"); Tips.showTipsForTesting([ArrayTip.self]); same(ArrayTip().status, .available, "but this one"); Tips.showAllTipsForTesting(); Tips.hideTipsForTesting([ArrayTip.self])
    same(ArrayTip().status, .pending, "this one hidden"); same(PlainTip(id: "a").status, .available, "the others")
    let group = TipGroup(.ordered) { tip; PlainTip(id: "a"); PlainTip(id: "b") }
    same((group.currentTip as? ShareTip)?.id, nil, "closed one skipped"); same(group.currentTip?.id, "a", "next")

    // On screen
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844)), root = UIViewController(); window.rootViewController = root; window.makeKeyAndVisible()
    let view = TipUIView(PlainTip(id: "a"), arrowEdge: .top) { _ in }; let height = view.sizeThatFits(CGSize(width: 358, height: 1000)).height
    check(height > 40 && height < 120, "height \(height)"); view.frame = CGRect(x: 16, y: 100, width: 358, height: height); root.view.addSubview(view)
    let button = UIButton(frame: CGRect(x: 150, y: 400, width: 90, height: 40)); root.view.addSubview(button)
    let once = OnceTip(id: "once"), popover = TipUIPopoverViewController(once, sourceItem: button) { heard.actions.append($0.id) }
    popover.imageSize = CGSize(width: 24, height: 24); popover.popoverPresentationController?.permittedArrowDirections = .down
    same(popover.modalPresentationStyle, .popover, "popover"); check(popover.preferredContentSize.width > 40 && popover.preferredContentSize.width <= 320 && popover.preferredContentSize.height > 40, "size \(popover.preferredContentSize)")
    Tips.showTipsForTesting([])
    root.present(popover, animated: false, completion: nil); soon("presented") { root.presentedViewController === popover && popover.view.window != nil }
    window.layoutIfNeeded(); RunLoop.main.run(until: Date().addingTimeInterval(0.3))
    let place = popover.view.convert(popover.view.bounds, to: window); check(place.maxY <= 400 && place.minY > 0, "above the button \(place)")
    root.dismiss(animated: false, completion: nil); soon("away") { root.presentedViewController == nil }; soon("shown once, which is all") { once.status == .invalidated(.displayCountExceeded) }
    group.currentTip?.invalidate(reason: .tipClosed); for _ in 0..<100 where group.currentTip?.id != "b" { try await Task.sleep(for: .milliseconds(20)) }
    same(group.currentTip?.id, "b", "the group moves on"); view.removeFromSuperview()
    await PlainTip(id: "a").resetEligibility(); same(PlainTip(id: "a").status, .available, "as new")
    // Three tips on one page open one after the other
    let many = UIHostingController(rootView: VStack(spacing: 60) { ForEach(["p", "q", "r"], id: \.self) { Text($0).popoverTip(PlainTip(id: $0)) } }.tipViewStyle(Logged(heard: heard))); window.rootViewController = many
    var left: Set = ["p", "q", "r"]
    func open() -> Set<String> { heard.open.intersection(["p", "q", "r"]) }
    while let tip = left.first {
      for _ in 0..<200 where !(open().count == 1 && open().isSubset(of: left)) { try await Task.sleep(for: .milliseconds(20)) }
      try await Task.sleep(for: .milliseconds(200)); same(open().count, 1, "one of \(left.count)"); check(open().isSubset(of: left), "one that is left")
      let next = open().first ?? tip; left.remove(next); PlainTip(id: next).invalidate(reason: .tipClosed)
    }
    for _ in 0..<200 where !open().isEmpty { try await Task.sleep(for: .milliseconds(20)) }
    same(open(), [], "none")
    showPlain()
    let again = Process(); again.executableURL = URL(fileURLWithPath: "/proc/self/exe").resolvingSymlinksInPath(); again.arguments = [folder.path]; try again.run(); again.waitUntilExit(); same(again.terminationStatus, 0, "second start")
    try? FileManager.default.removeItem(at: folder); finish("TipKit")
  }
  /// Shows tip a, so that others wait on the second start.
  @MainActor static func showPlain() {
    let window = UIWindow(frame: CGRect(x: 0, y: 0, width: 390, height: 844)), root = UIHostingController(rootView: TipView(PlainTip(id: "a"))); window.rootViewController = root; window.makeKeyAndVisible()
    window.layoutIfNeeded(); RunLoop.main.run(until: Date().addingTimeInterval(0.3))
  }
}
