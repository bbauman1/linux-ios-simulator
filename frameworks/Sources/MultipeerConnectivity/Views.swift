@_exported import UIKit
@_exported import _MultipeerConnectivityCore

@MainActor @preconcurrency public protocol MCAdvertiserAssistantDelegate: NSObjectProtocol {
    func advertiserAssistantWillPresentInvitation(_ advertiserAssistant: MCAdvertiserAssistant)
    func advertiserAssistantDidDismissInvitation(_ advertiserAssistant: MCAdvertiserAssistant)
}
extension MCAdvertiserAssistantDelegate {
    public func advertiserAssistantWillPresentInvitation(_ advertiserAssistant: MCAdvertiserAssistant) {}
    public func advertiserAssistantDidDismissInvitation(_ advertiserAssistant: MCAdvertiserAssistant) {}
}

/// Advertises, and asks the person about each invitation.
@MainActor @preconcurrency open class MCAdvertiserAssistant: NSObject, @unchecked Sendable {
    open weak var delegate: (any MCAdvertiserAssistantDelegate)?
    public let session: MCSession, discoveryInfo: [String: String]?, serviceType: String
    private let advertiser: MCNearbyServiceAdvertiser, answers = Answers()

    public init(serviceType: String, discoveryInfo info: [String: String]?, session: MCSession) {
        self.serviceType = serviceType; discoveryInfo = info; self.session = session
        advertiser = MCNearbyServiceAdvertiser(peer: session.myPeerID, discoveryInfo: info, serviceType: serviceType)
        super.init()
        answers.assistant = self; advertiser.delegate = answers
    }
    open func start() { advertiser.startAdvertisingPeer() }
    open func stop() { advertiser.stopAdvertisingPeer() }

    fileprivate func ask(_ peer: MCPeerID, _ answer: @escaping (Bool, MCSession?) -> Void) {
        let window = UIApplication.shared.connectedScenes.compactMap { ($0 as? UIWindowScene)?.windows.first { $0.isKeyWindow } }.first
        guard var top = window?.rootViewController else { return answer(false, nil) }
        while let next = top.presentedViewController { top = next }
        let name = Bundle.main.object(forInfoDictionaryKey: "CFBundleDisplayName") as? String ?? Bundle.main.object(forInfoDictionaryKey: "CFBundleName") as? String ?? "the app"
        let alert = UIAlertController(title: nil, message: "\(peer.displayName) wants to connect to \(name). Do you want to accept?", preferredStyle: .alert)
        for (title, accepts) in [("Decline", false), ("Accept", true)] {
            alert.addAction(UIAlertAction(title: title, style: accepts ? .default : .cancel) { [weak self] _ in
                answer(accepts, self?.session)
                if let self { delegate?.advertiserAssistantDidDismissInvitation(self) }
            })
        }
        delegate?.advertiserAssistantWillPresentInvitation(self)
        top.present(alert, animated: true)
    }
}
private final class Answers: NSObject, MCNearbyServiceAdvertiserDelegate, @unchecked Sendable {
    weak var assistant: MCAdvertiserAssistant?
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        nonisolated(unsafe) let answer = invitationHandler
        DispatchQueue.main.async { MainActor.assumeIsolated { if let assistant = self.assistant { assistant.ask(peerID, answer) } else { answer(false, nil) } } }
    }
}

@MainActor @preconcurrency public protocol MCBrowserViewControllerDelegate: NSObjectProtocol {
    func browserViewControllerDidFinish(_ browserViewController: MCBrowserViewController)
    func browserViewControllerWasCancelled(_ browserViewController: MCBrowserViewController)
    func browserViewController(_ browserViewController: MCBrowserViewController, shouldPresentNearbyPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) -> Bool
}
extension MCBrowserViewControllerDelegate {
    public func browserViewController(_ browserViewController: MCBrowserViewController, shouldPresentNearbyPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) -> Bool { true }
}

/// The list of devices nearby. A tap invites one.
@MainActor @preconcurrency open class MCBrowserViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, @unchecked Sendable {
    open weak var delegate: (any MCBrowserViewControllerDelegate)?
    public let session: MCSession
    public private(set) var browser: MCNearbyServiceBrowser?
    open var minimumNumberOfPeers = kMCSessionMinimumNumberOfPeers { didSet { update() } }
    open var maximumNumberOfPeers = kMCSessionMaximumNumberOfPeers { didSet { update() } }

    private enum Status { case none, connecting, declined }
    private var nearby: [MCPeerID] = [], statuses: [MCPeerID: Status] = [:]
    private let table = UITableView(frame: .zero, style: .insetGrouped), bar = UINavigationBar(), finds = Finds()
    private lazy var done = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finish))
    private var timer: Timer?

    public convenience init(serviceType: String, session: MCSession) { self.init(browser: MCNearbyServiceBrowser(peer: session.myPeerID, serviceType: serviceType), session: session) }
    public init(browser: MCNearbyServiceBrowser, session: MCSession) {
        self.browser = browser; self.session = session
        super.init(nibName: nil, bundle: nil)
        finds.controller = self; browser.delegate = finds
    }
    public required init?(coder: NSCoder) { nil }

    open override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemGroupedBackground
        let item = UINavigationItem(title: "")
        item.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancel)); item.rightBarButtonItem = done
        bar.items = [item]
        table.dataSource = self; table.delegate = self
        for part in [bar, table] as [UIView] { part.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(part) }
        NSLayoutConstraint.activate([
            bar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.topAnchor.constraint(equalTo: bar.bottomAnchor), table.leadingAnchor.constraint(equalTo: view.leadingAnchor), table.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            table.bottomAnchor.constraint(equalTo: view.bottomAnchor),
        ])
        update()
    }
    open override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        browser?.startBrowsingForPeers()
        // The session's delegate is the app's, so its state is read.
        timer = Timer.scheduledTimer(withTimeInterval: 0.25, repeats: true) { [weak self] _ in MainActor.assumeIsolated { self?.check() } }
    }
    open override func viewDidDisappear(_ animated: Bool) { super.viewDidDisappear(animated); browser?.stopBrowsingForPeers(); timer?.invalidate(); timer = nil }

    private var connected: [MCPeerID] { session.connectedPeers }
    private var others: [MCPeerID] { nearby.filter { !connected.contains($0) } }
    private var shown: [MCPeerID] = []
    private func check() { if shown != connected { shown = connected; for peer in shown { statuses[peer] = nil }; update() } }
    private func update() {
        guard isViewLoaded else { return }
        done.isEnabled = connected.count + 1 >= minimumNumberOfPeers
        table.reloadData()
    }
    fileprivate func found(_ peer: MCPeerID, _ info: [String: String]?) {
        guard !nearby.contains(peer), delegate?.browserViewController(self, shouldPresentNearbyPeer: peer, withDiscoveryInfo: info) ?? true else { return }
        nearby.append(peer); update()
    }
    fileprivate func lost(_ peer: MCPeerID) { nearby.removeAll { $0 == peer }; statuses[peer] = nil; update() }
    @objc private func finish() { delegate?.browserViewControllerDidFinish(self) }
    @objc private func cancel() { delegate?.browserViewControllerWasCancelled(self) }

    // MARK: The list
    open func numberOfSections(in tableView: UITableView) -> Int { connected.isEmpty ? 1 : 2 }
    private func peers(_ section: Int) -> [MCPeerID] { section == 0 && !connected.isEmpty ? connected : others }
    open func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { section == 0 && !connected.isEmpty ? "Invitees" : "Choose an invitee" }
    open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { peers(section).count }
    open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
        let cell = UITableViewCell(style: .value1, reuseIdentifier: nil), peer = peers(indexPath.section)[indexPath.row]
        cell.textLabel?.text = peer.displayName
        cell.detailTextLabel?.text = if connected.contains(peer) { "Connected" } else { switch statuses[peer] { case .connecting: "Connecting…"; case .declined: "Declined"; default: nil } }
        return cell
    }
    open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
        tableView.deselectRow(at: indexPath, animated: true)
        let peer = peers(indexPath.section)[indexPath.row]
        guard !connected.contains(peer), statuses[peer] != .connecting, connected.count + 1 < maximumNumberOfPeers else { return }
        statuses[peer] = .connecting; update()
        browser?.invitePeer(peer, to: session, withContext: nil, timeout: 30)
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) { [weak self] in
            guard let self, statuses[peer] == .connecting else { return }
            statuses[peer] = .declined; update()
        }
    }
}
private final class Finds: NSObject, MCNearbyServiceBrowserDelegate, @unchecked Sendable {
    weak var controller: MCBrowserViewController?
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String: String]?) { DispatchQueue.main.async { MainActor.assumeIsolated { self.controller?.found(peerID, info) } } }
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) { DispatchQueue.main.async { MainActor.assumeIsolated { self.controller?.lost(peerID) } } }
}
