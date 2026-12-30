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
@preconcurrency @MainActor open class INUIAddVoiceShortcutViewController: _PhraseSheet {
  open weak var delegate: (any INUIAddVoiceShortcutViewControllerDelegate)?
  private let shortcut: INShortcut
  public init(shortcut: INShortcut) { self.shortcut = shortcut; super.init("Add to Siri", phrase(of: shortcut), button: "Add to Siri", removes: false) }
  public required init?(coder: NSCoder) { fatalError("made with a shortcut") }
  override func cancelled() { delegate?.addVoiceShortcutViewControllerDidCancel(self) }
  override func finished() { let new = INVoiceShortcut(field.text ?? "", shortcut); INVoiceShortcutCenter.shared.change(adding: new, removing: nil); delegate?.addVoiceShortcutViewController(self, didFinishWith: new, error: nil) }
}
@preconcurrency @MainActor open class INUIEditVoiceShortcutViewController: _PhraseSheet {
  open weak var delegate: (any INUIEditVoiceShortcutViewControllerDelegate)?
  private let old: INVoiceShortcut
  public init(voiceShortcut: INVoiceShortcut) { old = voiceShortcut; super.init("Edit Shortcut", voiceShortcut.invocationPhrase, button: "Done", removes: true) }
  public required init?(coder: NSCoder) { fatalError("made with a shortcut") }
  override func cancelled() { delegate?.editVoiceShortcutViewControllerDidCancel(self) }
  override func finished() { let new = INVoiceShortcut(field.text ?? "", old.shortcut); INVoiceShortcutCenter.shared.change(adding: new, removing: old); delegate?.editVoiceShortcutViewController(self, didUpdate: new, error: nil) }
  override func removed() { INVoiceShortcutCenter.shared.change(adding: nil, removing: old); delegate?.editVoiceShortcutViewController(self, didDeleteVoiceShortcutWithIdentifier: old.identifier) }
}

public enum INUIAddVoiceShortcutButtonStyle: UInt, Sendable { case white, whiteOutline, black, blackOutline, automatic, automaticOutline }
@preconcurrency @MainActor public protocol INUIAddVoiceShortcutButtonDelegate: NSObjectProtocol {
  func present(_ addVoiceShortcutViewController: INUIAddVoiceShortcutViewController, for addVoiceShortcutButton: INUIAddVoiceShortcutButton)
  func present(_ editVoiceShortcutViewController: INUIEditVoiceShortcutViewController, for addVoiceShortcutButton: INUIAddVoiceShortcutButton)
}
/// Opens the sheet that adds the shortcut, or the one that changes it once it was added. Without Apple's Siri picture.
@preconcurrency @MainActor open class INUIAddVoiceShortcutButton: UIButton {
  open private(set) var style = INUIAddVoiceShortcutButtonStyle.white
  open weak var delegate: (any INUIAddVoiceShortcutButtonDelegate)?
  open var shortcut: INShortcut?
  open var cornerRadius: CGFloat = 9 { didSet { layer.cornerRadius = cornerRadius } }
  public convenience init(style: INUIAddVoiceShortcutButtonStyle) { self.init(frame: .zero); setStyle(style); setTitle("Add to Siri", for: .normal); addTarget(self, action: #selector(open), for: .touchUpInside) }
  open func setStyle(_ style: INUIAddVoiceShortcutButtonStyle) {
    self.style = style
    let dark = style == .black || style == .blackOutline, outlined = style == .whiteOutline || style == .blackOutline || style == .automaticOutline
    let adapts = style == .automatic || style == .automaticOutline
    backgroundColor = adapts ? .label : dark ? .black : .white
    setTitleColor(adapts ? .systemBackground : dark ? .white : .black, for: .normal)
    titleLabel?.font = .systemFont(ofSize: 17, weight: .medium)
    layer.cornerRadius = cornerRadius; layer.borderWidth = outlined ? 1 : 0; layer.borderColor = UIColor.gray.cgColor
  }
  open override var intrinsicContentSize: CGSize { CGSize(width: 150, height: 50) }
  @objc func open() {
    guard let shortcut, let delegate else { return }
    INVoiceShortcutCenter.shared.getAllVoiceShortcuts { [weak self] all, _ in
      DispatchQueue.main.async {
        guard let self else { return }
        if let old = all?.first(where: { $0.shortcut.intent === shortcut.intent && $0.shortcut.userActivity === shortcut.userActivity }) { delegate.present(INUIEditVoiceShortcutViewController(voiceShortcut: old), for: self) }
        else { delegate.present(INUIAddVoiceShortcutViewController(shortcut: shortcut), for: self) }
      }
    }
  }
}
