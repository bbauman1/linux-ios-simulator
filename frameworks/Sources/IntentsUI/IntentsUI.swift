@_spi(IntentsUI) @_exported import Intents
@_exported import UIKit

public protocol INUIAddVoiceShortcutViewControllerDelegate: NSObjectProtocol {
  func addVoiceShortcutViewController(_ controller: INUIAddVoiceShortcutViewController, didFinishWith voiceShortcut: INVoiceShortcut?, error: (any Error)?)
  func addVoiceShortcutViewControllerDidCancel(_ controller: INUIAddVoiceShortcutViewController)
}
public protocol INUIEditVoiceShortcutViewControllerDelegate: NSObjectProtocol {
  func editVoiceShortcutViewController(_ controller: INUIEditVoiceShortcutViewController, didUpdate voiceShortcut: INVoiceShortcut?, error: (any Error)?)
  func editVoiceShortcutViewController(_ controller: INUIEditVoiceShortcutViewController, didDeleteVoiceShortcutWithIdentifier deletedVoiceShortcutIdentifier: UUID)
  func editVoiceShortcutViewControllerDidCancel(_ controller: INUIEditVoiceShortcutViewController)
}
private func phrase(of shortcut: INShortcut) -> String { shortcut.intent?.suggestedInvocationPhrase ?? shortcut.userActivity?.suggestedInvocationPhrase ?? shortcut.userActivity?.title ?? "" }

/// A sheet with a title, the phrase to say, and buttons at its foot.
@preconcurrency @MainActor open class _PhraseSheet: UIViewController {
  let field = UITextField(), close = UIButton(type: .system), done = UIButton(type: .system), remove = UIButton(type: .system), heading = UILabel(), note = UILabel()
  init(_ title: String, _ phrase: String, button: String, removes: Bool) {
    super.init(nibName: nil, bundle: nil)
    heading.text = title; field.text = phrase; done.setTitle(button, for: .normal); remove.isHidden = !removes
  }
  public required init?(coder: NSCoder) { fatalError("made with a shortcut") }
  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemBackground
    heading.font = .preferredFont(forTextStyle: .title2); heading.textAlignment = .center; note.text = "When I run:"; note.textColor = .secondaryLabel; note.font = .preferredFont(forTextStyle: .subheadline)
    field.borderStyle = .roundedRect; close.setTitle("Cancel", for: .normal); remove.setTitle("Delete Shortcut", for: .normal); remove.setTitleColor(.systemRed, for: .normal)
    done.backgroundColor = .systemBlue; done.setTitleColor(.white, for: .normal); done.layer.cornerRadius = 12
    for one in [heading, note, field, close, done, remove] { view.addSubview(one) }
    close.addTarget(self, action: #selector(cancelled), for: .touchUpInside); done.addTarget(self, action: #selector(finished), for: .touchUpInside); remove.addTarget(self, action: #selector(removed), for: .touchUpInside)
  }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews(); let area = view.bounds.inset(by: view.safeAreaInsets).insetBy(dx: 20, dy: 12)
    close.frame = CGRect(x: area.minX, y: area.minY, width: 70, height: 32); heading.frame = CGRect(x: area.minX, y: area.minY + 60, width: area.width, height: 32)
    note.frame = CGRect(x: area.minX, y: area.minY + 120, width: area.width, height: 20); field.frame = CGRect(x: area.minX, y: area.minY + 146, width: area.width, height: 44)
    done.frame = CGRect(x: area.minX, y: area.maxY - 50, width: area.width, height: 50); remove.frame = CGRect(x: area.minX, y: area.maxY - 100, width: area.width, height: 40)
  }
  @objc func cancelled() {}
  @objc func finished() {}
  @objc func removed() {}
}
@preconcurrency @MainActor open class INUIAddVoiceShortcutViewController: _PhraseSheet, @unchecked Sendable {
  open weak var delegate: (any INUIAddVoiceShortcutViewControllerDelegate)?
  private let shortcut: INShortcut
  public init(shortcut: INShortcut) { self.shortcut = shortcut; super.init("Add to Siri", phrase(of: shortcut), button: "Add to Siri", removes: false) }
  public required init?(coder: NSCoder) { fatalError("made with a shortcut") }
  override func cancelled() { delegate?.addVoiceShortcutViewControllerDidCancel(self) }
  override func finished() { let new = INVoiceShortcut(field.text ?? "", shortcut); INVoiceShortcutCenter.shared.change(adding: new, removing: nil); delegate?.addVoiceShortcutViewController(self, didFinishWith: new, error: nil) }
}
@preconcurrency @MainActor open class INUIEditVoiceShortcutViewController: _PhraseSheet, @unchecked Sendable {
  open weak var delegate: (any INUIEditVoiceShortcutViewControllerDelegate)?
  private let old: INVoiceShortcut
  public init(voiceShortcut: INVoiceShortcut) { old = voiceShortcut; super.init("Edit Shortcut", voiceShortcut.invocationPhrase, button: "Done", removes: true) }
  public required init?(coder: NSCoder) { fatalError("made with a shortcut") }
  override func cancelled() { delegate?.editVoiceShortcutViewControllerDidCancel(self) }
  override func finished() { let new = INVoiceShortcut(field.text ?? "", old.shortcut, identifier: old.identifier); INVoiceShortcutCenter.shared.change(adding: new, removing: old); delegate?.editVoiceShortcutViewController(self, didUpdate: new, error: nil) }
  override func removed() { INVoiceShortcutCenter.shared.change(adding: nil, removing: old); delegate?.editVoiceShortcutViewController(self, didDeleteVoiceShortcutWithIdentifier: old.identifier) }
}

extension INImage {
  public convenience init(uiImage image: UIImage) { self.init(imageData: image.pngData() ?? Data()) }
  public convenience init(cgImage: CGImage) { self.init(uiImage: UIImage(cgImage: cgImage)) }
  /// Nil for a picture that has to come from the network.
  @preconcurrency public func fetchUIImage(completion: @escaping @Sendable (UIImage?) -> Void) {
    let image = _name.flatMap { UIImage(named: $0) } ?? _symbol.flatMap { UIImage(systemName: $0) } ?? _data.flatMap { UIImage(data: $0) }
    DispatchQueue.main.async { completion(image) }
  }
}
/// The button that opens the sheet, once the app presents what it hands to its delegate.
@preconcurrency @MainActor public protocol INUIAddVoiceShortcutButtonDelegate: AnyObject {
  func present(_ addVoiceShortcutViewController: INUIAddVoiceShortcutViewController, for addVoiceShortcutButton: INUIAddVoiceShortcutButton)
  func present(_ editVoiceShortcutViewController: INUIEditVoiceShortcutViewController, for addVoiceShortcutButton: INUIAddVoiceShortcutButton)
}
public enum INUIAddVoiceShortcutButtonStyle: UInt, Sendable { case white, whiteOutline, black, blackOutline, automatic, automaticOutline }
@preconcurrency @MainActor open class INUIAddVoiceShortcutButton: UIButton, @unchecked Sendable {
  public private(set) var style: INUIAddVoiceShortcutButtonStyle
  open weak var delegate: (any INUIAddVoiceShortcutButtonDelegate)?
  open var cornerRadius: CGFloat = 9 { didSet { layer.cornerRadius = cornerRadius } }
  open var shortcut: INShortcut? { didSet { lookUp() } }
  private var added: INVoiceShortcut?
  public init(style: INUIAddVoiceShortcutButtonStyle) {
    self.style = style; super.init(frame: CGRect(x: 0, y: 0, width: 160, height: 50))
    layer.cornerRadius = cornerRadius; titleLabel?.font = .systemFont(ofSize: 17, weight: .medium); setStyle(style); lookUp()
    addTarget(self, action: #selector(tapped), for: .touchUpInside)
  }
  public required init?(coder: NSCoder) { fatalError("made with a style") }
  open func setStyle(_ style: INUIAddVoiceShortcutButtonStyle) {
    self.style = style
    let isDark = style == .black || style == .blackOutline, follows = style == .automatic || style == .automaticOutline
    backgroundColor = follows ? .label : isDark ? .black : .white; setTitleColor(follows ? .systemBackground : isDark ? .white : .black, for: .normal)
    layer.borderWidth = [.whiteOutline, .blackOutline, .automaticOutline].contains(style) ? 1 : 0; layer.borderColor = (isDark ? UIColor.white : .black).cgColor
  }
  open override var intrinsicContentSize: CGSize { CGSize(width: 160, height: 50) }
  /// It says so when the user has already added this shortcut.
  private func lookUp() {
    setTitle("Add to Siri", for: .normal)
    INVoiceShortcutCenter.shared.getAllVoiceShortcuts { all, _ in DispatchQueue.main.async { MainActor.assumeIsolated {
      self.added = all?.first { one in one.shortcut.intent.map { $0 == self.shortcut?.intent } ?? (one.shortcut.userActivity.map { $0.activityType == self.shortcut?.userActivity?.activityType } ?? false) }
      if self.added != nil { self.setTitle("Added to Siri", for: .normal) }
    } } }
  }
  @objc func tapped() {
    if let added { delegate?.present(INUIEditVoiceShortcutViewController(voiceShortcut: added), for: self) } else if let shortcut { delegate?.present(INUIAddVoiceShortcutViewController(shortcut: shortcut), for: self) }
  }
}
