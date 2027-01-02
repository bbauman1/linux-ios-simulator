import Foundation
@_exported import UIKit
// Writing mail and messages. There is no account here, as on a new simulator, so `canSendMail()` and `canSendText()` say no.
// An app that shows the page anyway gets an empty one that can be cancelled.

public let MFMailComposeErrorDomain = "MFMailComposeErrorDomain"
public struct MFMailComposeError: CustomNSError, Hashable, Sendable {
  public enum Code: Int, Sendable { case saveFailed, sendFailed }
  public let code: Code
  public init(_ code: Code) { self.code = code }
  public static var errorDomain: String { MFMailComposeErrorDomain }
  public var errorCode: Int { code.rawValue }
}
public enum MFMailComposeResult: Int, Sendable { case cancelled, saved, sent, failed }
public enum MessageComposeResult: Int, Sendable { case cancelled, sent, failed }

@MainActor @preconcurrency public protocol MFMailComposeViewControllerDelegate: NSObjectProtocol {
  func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: (any Error)?)
}
extension MFMailComposeViewControllerDelegate {
  public func mailComposeController(_ controller: MFMailComposeViewController, didFinishWith result: MFMailComposeResult, error: (any Error)?) {}
}
@MainActor @preconcurrency public protocol MFMessageComposeViewControllerDelegate: NSObjectProtocol {
  func messageComposeViewController(_ controller: MFMessageComposeViewController, didFinishWith result: MessageComposeResult)
}

/// The page both of them show: a line for each part of the message.
private final class Draft: UITableViewController {
  var lines: () -> [(String, String)] = { [] }, cancel: () -> Void = {}
  override func viewDidLoad() {
    super.viewDidLoad()
    navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(close))
  }
  @objc func close() { cancel() }
  override func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { lines().count }
  override func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil), (name, text) = lines()[indexPath.row]
    var c = cell.defaultContentConfiguration()
    c.text = name.isEmpty ? text : "\(name): \(text)"
    cell.contentConfiguration = c; cell.selectionStyle = .none
    return cell
  }
}

@preconcurrency @MainActor open class MFMailComposeViewController: UINavigationController, @unchecked Sendable {
  open weak var mailComposeDelegate: (any MFMailComposeViewControllerDelegate)?
  private var subject = "", to: [String] = [], cc: [String] = [], bcc: [String] = [], body = "", attachments: [String] = []
  open class func canSendMail() -> Bool { false }
  public init() {
    let page = Draft(style: .plain)
    super.init(nibName: nil, bundle: nil)
    page.title = "New Message"
    page.lines = { [unowned self] in
      [("To", to.joined(separator: ", ")), ("Cc/Bcc", (cc + bcc).joined(separator: ", ")), ("Subject", subject), ("", body)] + attachments.map { ("Attachment", $0) }
    }
    page.cancel = { [unowned self] in mailComposeDelegate?.mailComposeController(self, didFinishWith: .cancelled, error: nil) }
    viewControllers = [page]
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  open func setSubject(_ s: String) { subject = s }
  open func setToRecipients(_ a: [String]?) { to = a ?? [] }
  open func setCcRecipients(_ a: [String]?) { cc = a ?? [] }
  open func setBccRecipients(_ a: [String]?) { bcc = a ?? [] }
  open func setMessageBody(_ b: String, isHTML: Bool) { body = b }
  open func addAttachmentData(_ attachment: Data, mimeType: String, fileName: String) { attachments.append(fileName) }
  open func setPreferredSendingEmailAddress(_ address: String) {}
}

@preconcurrency @MainActor open class MFMessageComposeViewController: UINavigationController, @unchecked Sendable {
  open weak var messageComposeDelegate: (any MFMessageComposeViewControllerDelegate)?
  open var recipients: [String]?, subject: String?, body: String?
  open private(set) var attachments: [[AnyHashable: Any]]?
  open class func canSendText() -> Bool { false }
  open class func canSendSubject() -> Bool { false }
  open class func canSendAttachments() -> Bool { false }
  open class func isSupportedAttachmentUTI(_ uti: String) -> Bool { false }
  public init() {
    let page = Draft(style: .plain)
    super.init(nibName: nil, bundle: nil)
    page.title = "New Message"
    page.lines = { [unowned self] in [("To", (recipients ?? []).joined(separator: ", ")), ("", body ?? "")] }
    page.cancel = { [unowned self] in messageComposeDelegate?.messageComposeViewController(self, didFinishWith: .cancelled) }
    viewControllers = [page]
  }
  public required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }
  open func disableUserAttachments() {}
  open func addAttachmentURL(_ url: URL, withAlternateFilename name: String?) -> Bool { false }
  open func addAttachmentData(_ data: Data, typeIdentifier uti: String, filename: String) -> Bool { false }
}
