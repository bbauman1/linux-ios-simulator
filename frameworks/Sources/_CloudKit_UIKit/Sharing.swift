@_exported import CloudKit
@_exported import UIKit

@MainActor @preconcurrency public protocol UICloudSharingControllerDelegate: NSObjectProtocol {
  func itemTitle(for csc: UICloudSharingController) -> String?
  func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: any Error)
  func itemThumbnailData(for csc: UICloudSharingController) -> Data?
  func itemType(for csc: UICloudSharingController) -> String?
  func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController)
  func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController)
}
extension UICloudSharingControllerDelegate {
  public func itemThumbnailData(for csc: UICloudSharingController) -> Data? { nil }
  public func itemType(for csc: UICloudSharingController) -> String? { nil }
  public func cloudSharingControllerDidSaveShare(_ csc: UICloudSharingController) {}
  public func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {}
}

/// The system's screen for a share: who is on it, what others may do, its link, and a way to end it.
@preconcurrency @MainActor open class UICloudSharingController: UIViewController, UITableViewDataSource, UITableViewDelegate, @unchecked Sendable {
  public struct PermissionOptions: OptionSet, Sendable {
    public let rawValue: UInt
    public init(rawValue: UInt) { self.rawValue = rawValue }
    public static let allowPublic = PermissionOptions(rawValue: 1), allowPrivate = PermissionOptions(rawValue: 2), allowReadOnly = PermissionOptions(rawValue: 4), allowReadWrite = PermissionOptions(rawValue: 8)
  }
  public typealias Prepare = (UICloudSharingController, @escaping (CKShare?, CKContainer?, (any Error)?) -> Void) -> Void
  open weak var delegate: (any UICloudSharingControllerDelegate)?
  open private(set) var share: CKShare?
  open var availablePermissions: PermissionOptions = []
  private var container: CKContainer?, prepare: Prepare?
  private let table = UITableView(frame: .zero, style: .insetGrouped), bar = UINavigationBar()

  public init(share: CKShare, container: CKContainer) { self.share = share; self.container = container; super.init(nibName: nil, bundle: nil) }
  /// For what isn't shared yet: the share is made once the person asks for the link.
  public init(preparationHandler: @escaping Prepare) { prepare = preparationHandler; super.init(nibName: nil, bundle: nil) }
  public required init?(coder: NSCoder) { fatalError("made with a share") }

  // MARK: What it lists
  private enum Row { case item, access, permission, person(CKShare.Participant), link, stop }
  private var allowed: PermissionOptions { availablePermissions.isEmpty ? [.allowPublic, .allowPrivate, .allowReadOnly, .allowReadWrite] : availablePermissions }
  private var sections: [(String?, [Row])] {
    var all: [(String?, [Row])] = [(nil, [.item])]
    var options: [Row] = allowed.isSuperset(of: [.allowPublic, .allowPrivate]) ? [.access] : []
    if allowed.isSuperset(of: [.allowReadOnly, .allowReadWrite]), share?.publicPermission != CKShare.ParticipantPermission.none || share == nil { options.append(.permission) }
    if !options.isEmpty { all.append(("Share Options", options)) }
    if let share { all.append(("People", share.participants.map(Row.person))) }
    all.append((nil, [.link])); if share != nil { all.append((nil, [.stop])) }
    return all
  }
  private var isOpen: Bool { share.map { $0.publicPermission != .none } ?? allowed.contains(.allowPublic) }

  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemGroupedBackground
    let item = UINavigationItem(title: share == nil ? "Share" : "Manage Share"); item.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finished)); bar.setItems([item], animated: false)
    table.dataSource = self; table.delegate = self; table.accessibilityIdentifier = "UICloudSharingController"
    for one in [bar, table] as [UIView] { one.translatesAutoresizingMaskIntoConstraints = false; view.addSubview(one) }
    NSLayoutConstraint.activate([
      bar.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor), bar.leadingAnchor.constraint(equalTo: view.leadingAnchor), bar.trailingAnchor.constraint(equalTo: view.trailingAnchor),
      table.topAnchor.constraint(equalTo: bar.bottomAnchor), table.leadingAnchor.constraint(equalTo: view.leadingAnchor), table.trailingAnchor.constraint(equalTo: view.trailingAnchor), table.bottomAnchor.constraint(equalTo: view.bottomAnchor),
    ])
  }
  @objc func finished() { dismiss(animated: true) }

  open func numberOfSections(in tableView: UITableView) -> Int { sections.count }
  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { sections[section].1.count }
  open func tableView(_ tableView: UITableView, titleForHeaderInSection section: Int) -> String? { sections[section].0 }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .value1, reuseIdentifier: nil); var content = UIListContentConfiguration.valueCell(); cell.selectionStyle = .none
    switch sections[indexPath.section].1[indexPath.row] {
    case .item:
      content = .subtitleCell(); content.text = delegate?.itemTitle(for: self) ?? share?[CKShare.SystemFieldKey.title] as? String ?? "Document"; content.secondaryText = share == nil ? "Not shared yet" : "Shared by you"
      content.image = (delegate?.itemThumbnailData(for: self) ?? share?[CKShare.SystemFieldKey.thumbnailImageData] as? Data).flatMap { UIImage(data: $0) } ?? UIImage(systemName: "doc"); content.imageProperties.maximumSize = CGSize(width: 44, height: 44); content.imageProperties.cornerRadius = 8
    case .access: content.text = "Who can access"; content.secondaryText = isOpen ? "Anyone with the link" : "Only people you invite"; cell.selectionStyle = .default
    case .permission: content.text = "Permission"; content.secondaryText = share?.publicPermission == .readOnly ? "View only" : "Can make changes"; cell.selectionStyle = .default
    case .person(let one):
      let info = one.userIdentity.lookupInfo, name = one.userIdentity.nameComponents.map { PersonNameComponentsFormatter().string(from: $0) }
      content.text = one.role == .owner ? name ?? "You" : name ?? info?.emailAddress ?? info?.phoneNumber ?? "Someone"; content.secondaryText = one.role == .owner ? "Owner" : one.acceptanceStatus == .pending ? "Invited" : one.permission == .readOnly ? "View only" : "Can make changes"
      content.image = UIImage(systemName: "person.crop.circle.fill"); content.imageProperties.tintColor = .systemGray
    case .link: content.text = share == nil ? "Share Link…" : "Send Link…"; content.textProperties.color = .tintColor; cell.selectionStyle = .default
    case .stop: content.text = "Stop Sharing"; content.textProperties.color = .systemRed; cell.selectionStyle = .default
    }
    cell.contentConfiguration = content; return cell
  }

  // MARK: What a tap does
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    switch sections[indexPath.section].1[indexPath.row] {
    case .access: change { $0.publicPermission = $0.publicPermission == .none ? self.allowed.contains(.allowReadWrite) ? .readWrite : .readOnly : .none }
    case .permission: change { $0.publicPermission = $0.publicPermission == .readOnly ? .readWrite : .readOnly }
    case .link: sendLink(from: tableView.cellForRow(at: indexPath))
    case .stop:
      let question = UIAlertController(title: "Stop Sharing?", message: "Other people will no longer have access to it.", preferredStyle: .alert)
      question.addAction(UIAlertAction(title: "Cancel", style: .cancel)); question.addAction(UIAlertAction(title: "Stop Sharing", style: .destructive) { [weak self] _ in self?.stop() }); present(question, animated: true)
    case .item, .person: break
    }
  }
  private var database: CKDatabase { (container ?? .default()).privateCloudDatabase }
  private func save(_ share: CKShare, then: (() -> Void)? = nil) {
    Task { @MainActor in
      do {
        guard let kept = try await database.modifyRecords(saving: [share], deleting: []).saveResults[share.recordID]?.get() as? CKShare else { throw CKError(.internalError) }
        self.share = kept; table.reloadData(); delegate?.cloudSharingControllerDidSaveShare(self); then?()
      } catch { table.reloadData(); delegate?.cloudSharingController(self, failedToSaveShareWithError: error) }
    }
  }
  private func change(_ work: (CKShare) -> Void) { guard let share else { return }; work(share); save(share) }
  private func sendLink(from cell: UIView?) {
    func send() {
      guard let url = share?.url else { return }
      let sheet = UIActivityViewController(activityItems: [url], applicationActivities: nil); sheet.popoverPresentationController?.sourceView = cell ?? view; present(sheet, animated: true)
    }
    if let share { return share.url == nil ? save(share, then: send) : send() }
    prepare?(self) { share, container, error in
      DispatchQueue.main.async { MainActor.assumeIsolated {
        self.container = container
        if let share { self.share = share; self.save(share, then: send) } else { self.delegate?.cloudSharingController(self, failedToSaveShareWithError: error ?? CKError(.internalError)) }
      } }
    }
  }
  private func stop() {
    guard let share else { return }
    Task { @MainActor in
      do { _ = try await database.modifyRecords(saving: [], deleting: [share.recordID]).deleteResults[share.recordID]?.get(); delegate?.cloudSharingControllerDidStopSharing(self); dismiss(animated: true) }
      catch { delegate?.cloudSharingController(self, failedToSaveShareWithError: error) }
    }
  }
}

extension UIScene.ConnectionOptions {
  /// The invitation that opened the app. Nobody can send one here.
  public var cloudKitShareMetadata: CKShare.Metadata? { nil }
}
