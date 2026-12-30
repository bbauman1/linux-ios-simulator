import Foundation
import MultipeerConnectivity

final class Closer: NSObject, MCBrowserViewControllerDelegate {
  var ends: [String] = []
  func browserViewControllerDidFinish(_ browserViewController: MCBrowserViewController) { ends.append("done") }
  func browserViewControllerWasCancelled(_ browserViewController: MCBrowserViewController) { ends.append("cancelled") }
  func browserViewController(_ browserViewController: MCBrowserViewController, shouldPresentNearbyPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) -> Bool { info?["hidden"] == nil }
}
final class Host: NSObject, MCNearbyServiceAdvertiserDelegate, @unchecked Sendable {
  let session: MCSession, advertiser: MCNearbyServiceAdvertiser
  init(_ name: String, info: [String: String]?) {
    let peer = MCPeerID(displayName: name); session = MCSession(peer: peer)
    advertiser = MCNearbyServiceAdvertiser(peer: peer, discoveryInfo: info, serviceType: "list-test"); super.init(); advertiser.delegate = self; advertiser.startAdvertisingPeer()
  }
  func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) { invitationHandler(true, session) }
}
@MainActor func soon(_ what: String, line: Int = #line, _ test: () -> Bool) {
  for _ in 0..<200 { if test() { return check(true, what) }; RunLoop.main.run(until: Date().addingTimeInterval(0.025)) }
  check(false, what, line: line)
}

@main struct NearbyListTests {
  @MainActor static func main() {
    let folder = "/tmp/near-\(ProcessInfo.processInfo.processIdentifier)"; setenv("SIM_NEARBY", folder, 1)
    let host = Host("Ada's iPhone", info: nil), hidden = Host("Hidden", info: ["hidden": "1"])
    let session = MCSession(peer: MCPeerID(displayName: "Me")), controller = MCBrowserViewController(serviceType: "list-test", session: session), closer = Closer()
    controller.delegate = closer; controller.minimumNumberOfPeers = 2
    controller.view.frame = CGRect(x: 0, y: 0, width: 390, height: 800); controller.viewWillAppear(false)
    let table = controller.view.subviews.compactMap { $0 as? UITableView }.first!, bar = controller.view.subviews.compactMap { $0 as? UINavigationBar }.first!
    let done = bar.items![0].rightBarButtonItem!, first = IndexPath(row: 0, section: 0)
    func text(_ path: IndexPath) -> String { let cell = controller.tableView(table, cellForRowAt: path); return "\(cell.textLabel?.text ?? "") \(cell.detailTextLabel?.text ?? "")" }
    soon("one is listed") { controller.tableView(table, numberOfRowsInSection: 0) == 1 }
    same(text(first), "Ada's iPhone ", "its name"); check(!done.isEnabled, "alone")
    controller.tableView(table, didSelectRowAt: first); same(text(first), "Ada's iPhone Connecting…", "invited")
    soon("connected") { controller.numberOfSections(in: table) == 2 && text(first) == "Ada's iPhone Connected" && done.isEnabled }
    same(controller.tableView(table, numberOfRowsInSection: 1), 0, "nobody else"); same(host.session.connectedPeers.map(\.displayName), ["Me"], "the other side")
    _ = (done.target as? NSObject)?.perform(done.action!, with: done); let cancel = bar.items![0].leftBarButtonItem!; _ = (cancel.target as? NSObject)?.perform(cancel.action!, with: cancel)
    same(closer.ends, ["done", "cancelled"], "buttons")
    controller.viewDidDisappear(false); hidden.advertiser.stopAdvertisingPeer(); host.advertiser.stopAdvertisingPeer()
    try? FileManager.default.removeItem(atPath: folder)
    finish("MultipeerConnectivity's list")
  }
}
