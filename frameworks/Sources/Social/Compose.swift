// The sheet that a share extension shows, with its text, preview and rows, and a request as it goes to a server.
import Foundation
import FoundationNetworking
import UIKit

@preconcurrency @MainActor open class SLComposeServiceViewController: UIViewController, UITextViewDelegate, @unchecked Sendable {
  open var textView: UITextView! { _ = view; return text }
  open var contentText: String! { text.text }
  open var placeholder: String! { didSet { hint.text = placeholder } }
  open var charactersRemaining: NSNumber! { didSet { left.text = charactersRemaining.map { "\($0)" }; left.textColor = (charactersRemaining?.intValue ?? 0) < 0 ? .systemRed : .secondaryLabel } }
  open var autoCompletionViewController: UIViewController!
  private let text = UITextView(), hint = UILabel(), left = UILabel(), rows = UIStackView(), card = UIView(), bar = UINavigationBar()
  private var preview: UIView?, items: [SLComposeSheetConfigurationItem] = [], pushed: UIViewController?
  private lazy var post = UIBarButtonItem(title: "Post", style: .done, target: self, action: #selector(postTapped))

  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = UIColor.black.withAlphaComponent(0.25)
    card.backgroundColor = .systemBackground; card.layer.cornerRadius = 12; card.clipsToBounds = true; view.addSubview(card)
    let item = UINavigationItem(title: title ?? ""); item.leftBarButtonItem = UIBarButtonItem(title: "Cancel", style: .plain, target: self, action: #selector(cancelTapped)); item.rightBarButtonItem = post
    bar.setItems([item], animated: false); card.addSubview(bar)
    text.font = .systemFont(ofSize: 17); text.delegate = self; card.addSubview(text)
    hint.font = text.font; hint.textColor = .placeholderText; card.addSubview(hint)
    left.font = .systemFont(ofSize: 13); left.textAlignment = .right; card.addSubview(left)
    rows.axis = .vertical; card.addSubview(rows)
  }
  open override func viewWillAppear(_ animated: Bool) {
    super.viewWillAppear(animated); preview?.removeFromSuperview(); preview = loadPreviewView(); if let preview { card.addSubview(preview) }
    reloadConfigurationItems(); validateContent()
  }
  open override func viewDidAppear(_ animated: Bool) { super.viewDidAppear(animated); presentationAnimationDidFinish() }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews()
    let width = min(view.bounds.width - 40, 400), rowHeight = 44.0, below = Double(items.count) * rowHeight, body = 150.0
    card.frame = CGRect(x: (view.bounds.width - width) / 2, y: view.safeAreaInsets.top + 20, width: width, height: 44 + body + below)
    bar.frame = CGRect(x: 0, y: 0, width: width, height: 44)
    let side = preview == nil ? 0 : 80.0
    text.frame = CGRect(x: 10, y: 48, width: width - 20 - side, height: body - 28); hint.frame = CGRect(x: 15, y: 56, width: text.frame.width - 10, height: 22)
    preview?.frame = CGRect(x: width - 80, y: 56, width: 70, height: 70); left.frame = CGRect(x: 10, y: 44 + body - 22, width: width - 20, height: 18)
    rows.frame = CGRect(x: 0, y: 44 + body, width: width, height: below)
  }

  // What an app overrides
  open func isContentValid() -> Bool { true }
  open func didSelectPost() { extensionContext?.completeRequest(returningItems: [], completionHandler: nil) }
  open func didSelectCancel() { cancel() }
  open func configurationItems() -> [Any]! { [] }
  open func loadPreviewView() -> UIView! { nil }
  open func presentationAnimationDidFinish() {}

  open func validateContent() { post.isEnabled = isContentValid(); hint.isHidden = !text.text.isEmpty }
  open func cancel() { extensionContext?.cancelRequest(withError: CocoaError(.userCancelled)) }
  open func textViewDidChange(_ textView: UITextView) { validateContent() }
  @objc private func postTapped() { didSelectPost() }
  @objc private func cancelTapped() { didSelectCancel() }

  open func reloadConfigurationItems() {
    items = (configurationItems() ?? []).compactMap { $0 as? SLComposeSheetConfigurationItem }
    rows.arrangedSubviews.forEach { $0.removeFromSuperview() }
    for item in items {
      let row = SheetRow(item); let height = row.heightAnchor.constraint(equalToConstant: 44); height.priority = UILayoutPriority(999); height.isActive = true; rows.addArrangedSubview(row)
      item.changed = { [weak row] in row?.show() }
    }
    view.setNeedsLayout()
  }
  open func pushConfigurationViewController(_ controller: UIViewController!) {
    guard let controller else { return }
    if pushed != nil { popConfigurationViewController() }
    addChild(controller); controller.view.frame = CGRect(x: 0, y: 44, width: card.bounds.width, height: card.bounds.height - 44); controller.view.backgroundColor = controller.view.backgroundColor ?? .systemBackground
    card.addSubview(controller.view); controller.didMove(toParent: self); pushed = controller; text.resignFirstResponder()
    let item = UINavigationItem(title: controller.title ?? ""); item.leftBarButtonItem = UIBarButtonItem(title: "Back", style: .plain, target: self, action: #selector(back)); bar.setItems((bar.items ?? []) + [item], animated: false)
  }
  open func popConfigurationViewController() {
    guard let controller = pushed else { return }
    controller.willMove(toParent: nil); controller.view.removeFromSuperview(); controller.removeFromParent(); pushed = nil; bar.setItems((bar.items ?? []).dropLast(), animated: false)
  }
  @objc private func back() { popConfigurationViewController() }
}

private final class SheetRow: UIView {
  let item: SLComposeSheetConfigurationItem, name = UILabel(), value = UILabel(), wait = UIActivityIndicatorView(style: .medium), line = UIView()
  init(_ item: SLComposeSheetConfigurationItem) {
    self.item = item; super.init(frame: .zero)
    value.textColor = .secondaryLabel; value.textAlignment = .right; line.backgroundColor = .separator; for part in [name, value, wait, line] { addSubview(part) }
    addGestureRecognizer(UITapGestureRecognizer(target: self, action: #selector(tapped))); show()
  }
  required init?(coder: NSCoder) { nil }
  @objc func tapped() { item.tapHandler?() }
  func show() { name.text = item.title; value.text = item.value; value.isHidden = item.valuePending; if item.valuePending { wait.startAnimating() } else { wait.stopAnimating() } }
  override func layoutSubviews() {
    super.layoutSubviews(); let half = bounds.width / 2
    name.frame = CGRect(x: 15, y: 0, width: half - 15, height: bounds.height); value.frame = CGRect(x: half, y: 0, width: half - 15, height: bounds.height)
    wait.center = CGPoint(x: bounds.width - 25, y: bounds.height / 2); line.frame = CGRect(x: 15, y: 0, width: bounds.width - 15, height: 0.5)
  }
}

/// Text and files for a server, encoded as the method asks for. It is sent as it is: nothing signs it for an account.
open class SLRequest: NSObject, @unchecked Sendable {
  public private(set) var requestMethod = SLRequestMethod.GET, url: URL!, parameters: [AnyHashable: Any]!
  private var files: [(data: Data, name: String, type: String, file: String?)] = []
  public init!(forServiceType serviceType: String!, requestMethod: SLRequestMethod, url: URL!, parameters: [AnyHashable: Any]!) { self.requestMethod = requestMethod; self.url = url; self.parameters = parameters }
  public convenience init!(forServiceType serviceType: String!, requestMethod: SLRequestMethod, URL url: URL!, parameters: [AnyHashable: Any]!) { self.init(forServiceType: serviceType, requestMethod: requestMethod, url: url, parameters: parameters) }
  open func addMultipartData(_ data: Data!, withName name: String!, type: String!, filename: String!) { files.append((data, name, type, filename)) }
  open func addMultipartData(_ data: Data!, withName name: String!, type: String!) { files.append((data, name, type, nil)) }
  open func preparedURLRequest() -> URLRequest! {
    guard let url else { return nil }
    let fields = (parameters ?? [:]).map { ("\($0.key)", "\($0.value)") }.sorted { $0.0 < $1.0 }
    var form = URLComponents(); form.queryItems = fields.map { URLQueryItem(name: $0.0, value: $0.1) }
    let encoded = (form.percentEncodedQuery ?? "").replacingOccurrences(of: "+", with: "%2B")
    var request = URLRequest(url: url)
    switch requestMethod { case .GET: request.httpMethod = "GET"; case .POST: request.httpMethod = "POST"; case .DELETE: request.httpMethod = "DELETE"; case .PUT: request.httpMethod = "PUT" }
    if requestMethod == .GET || requestMethod == .DELETE {
      if !fields.isEmpty, var all = URLComponents(url: url, resolvingAgainstBaseURL: true) { all.percentEncodedQuery = [all.percentEncodedQuery, encoded].compactMap { $0 }.joined(separator: "&"); request.url = all.url }
    } else if files.isEmpty {
      request.setValue("application/x-www-form-urlencoded", forHTTPHeaderField: "Content-Type"); request.httpBody = Data(encoded.utf8)
    } else {
      let mark = "Boundary-" + UUID().uuidString; var body = Data()
      for (name, value) in fields { body += Data("--\(mark)\r\nContent-Disposition: form-data; name=\"\(name)\"\r\n\r\n\(value)\r\n".utf8) }
      for part in files { body += Data("--\(mark)\r\nContent-Disposition: form-data; name=\"\(part.name)\"\(part.file.map { "; filename=\"\($0)\"" } ?? "")\r\nContent-Type: \(part.type)\r\n\r\n".utf8) + part.data + Data("\r\n".utf8) }
      body += Data("--\(mark)--\r\n".utf8); request.setValue("multipart/form-data; boundary=\(mark)", forHTTPHeaderField: "Content-Type"); request.httpBody = body
    }
    return request
  }
  open func perform(handler: SLRequestHandler!) {
    guard let request = preparedURLRequest() else { return }
    nonisolated(unsafe) let handler = handler
    URLSession.shared.dataTask(with: request) { data, response, error in handler?(data, response as? HTTPURLResponse, error) }.resume()
  }
}
