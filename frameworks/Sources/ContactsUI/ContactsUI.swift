@_spi(ContactsUI) @_exported import Contacts
@_exported import UIKit

private func property(_ contact: CNContact, _ key: String, _ value: Any?, _ identifier: String?, _ label: String?) -> CNContactProperty {
  let it = CNContactProperty()
  it.contact = contact; it.key = key; it.value = value; it.identifier = identifier; it.label = label
  return it
}
private struct Line { var property: CNContactProperty, label: String, text: String }
private func lines(_ contact: CNContact, _ keys: [String]?) -> [Line] {
  var all: [Line] = []
  func add<T>(_ key: String, _ name: String, _ values: [CNLabeledValue<T>], _ text: (T) -> String) {
    guard contact.isKeyAvailable(key), keys?.contains(key) ?? true else { return }
    for one in values { all.append(Line(property: property(contact, key, one.value, one.identifier, one.label), label: one.label.map { CNLabeledValue<NSString>.localizedString(forLabel: $0) } ?? name, text: text(one.value))) }
  }
  if contact.isKeyAvailable(CNContactPhoneNumbersKey) { add(CNContactPhoneNumbersKey, "phone", contact.phoneNumbers) { $0.stringValue } }
  if contact.isKeyAvailable(CNContactEmailAddressesKey) { add(CNContactEmailAddressesKey, "email", contact.emailAddresses) { $0 as String } }
  if contact.isKeyAvailable(CNContactUrlAddressesKey) { add(CNContactUrlAddressesKey, "url", contact.urlAddresses) { $0 as String } }
  if contact.isKeyAvailable(CNContactPostalAddressesKey) { add(CNContactPostalAddressesKey, "address", contact.postalAddresses) { CNPostalAddressFormatter.string(from: $0, style: .mailingAddress) } }
  if contact.isKeyAvailable(CNContactNoteKey), !contact.note.isEmpty, keys?.contains(CNContactNoteKey) ?? true { all.append(Line(property: property(contact, CNContactNoteKey, contact.note, nil, nil), label: "Notes", text: contact.note)) }
  return all
}
private func fullName(_ contact: CNContact) -> String { CNContactFormatter.string(from: contact, style: .fullName) ?? "No Name" }

#if SIM_OBJC_RUNTIME
@objc(CNContactViewControllerDelegate) @preconcurrency @MainActor public protocol CNContactViewControllerDelegate: NSObjectProtocol {
  @objc(contactViewController:shouldPerformDefaultActionForContactProperty:) optional func contactViewController(_ viewController: CNContactViewController, shouldPerformDefaultActionFor property: CNContactProperty) -> Bool
  @objc(contactViewController:didCompleteWithContact:) optional func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?)
}
@MainActor private func asks(_ page: CNContactViewController, _ property: CNContactProperty) { _ = page.delegate?.contactViewController?(page, shouldPerformDefaultActionFor: property) }
@MainActor private func ended(_ page: CNContactViewController, _ contact: CNContact?) { page.delegate?.contactViewController?(page, didCompleteWith: contact) }
@objc(CNContactPickerDelegate) @preconcurrency @MainActor public protocol CNContactPickerDelegate: NSObjectProtocol {
  @objc optional func contactPickerDidCancel(_ picker: CNContactPickerViewController)
  @objc(contactPicker:didSelectContact:) optional func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact)
  @objc(contactPicker:didSelectContactProperty:) optional func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty)
  @objc(contactPicker:didSelectContacts:) optional func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact])
  @objc(contactPicker:didSelectContactProperties:) optional func contactPicker(_ picker: CNContactPickerViewController, didSelectContactProperties contactProperties: [CNContactProperty])
}
@MainActor private func cancel(_ picker: CNContactPickerViewController) { picker.delegate?.contactPickerDidCancel?(picker) }
/// Whether the delegate has a method for it
@MainActor private func took(_ picker: CNContactPickerViewController, _ one: CNContact) -> Bool {
  guard let d = picker.delegate else { return true }
  return d.contactPicker?(picker, didSelect: one) != nil || d.contactPicker?(picker, didSelect: [one]) != nil
}
@MainActor private func took(_ picker: CNContactPickerViewController, _ one: CNContactProperty) {
  if let d = picker.delegate, d.contactPicker?(picker, didSelect: one) == nil { d.contactPicker?(picker, didSelectContactProperties: [one]) }
}
#else
public protocol CNContactViewControllerDelegate: NSObjectProtocol {
  func contactViewController(_ viewController: CNContactViewController, shouldPerformDefaultActionFor property: CNContactProperty) -> Bool
  func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?)
}
extension CNContactViewControllerDelegate {
  public func contactViewController(_ viewController: CNContactViewController, shouldPerformDefaultActionFor property: CNContactProperty) -> Bool { true }
  public func contactViewController(_ viewController: CNContactViewController, didCompleteWith contact: CNContact?) {}
}
@MainActor private func asks(_ page: CNContactViewController, _ property: CNContactProperty) { _ = page.delegate?.contactViewController(page, shouldPerformDefaultActionFor: property) }
@MainActor private func ended(_ page: CNContactViewController, _ contact: CNContact?) { page.delegate?.contactViewController(page, didCompleteWith: contact) }
public protocol CNContactPickerDelegate: NSObjectProtocol {
  func contactPickerDidCancel(_ picker: CNContactPickerViewController)
  func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact)
  func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty)
  func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact])
  func contactPicker(_ picker: CNContactPickerViewController, didSelectContactProperties contactProperties: [CNContactProperty])
}
// A delegate that leaves one out gets these, which is how the picker learns of it.
@MainActor private var left = false
private func leftOut() { MainActor.assumeIsolated { left = true } }
extension CNContactPickerDelegate {
  public func contactPickerDidCancel(_ picker: CNContactPickerViewController) {}
  public func contactPicker(_ picker: CNContactPickerViewController, didSelect contact: CNContact) { leftOut() }
  public func contactPicker(_ picker: CNContactPickerViewController, didSelect contactProperty: CNContactProperty) { leftOut() }
  public func contactPicker(_ picker: CNContactPickerViewController, didSelect contacts: [CNContact]) { leftOut() }
  public func contactPicker(_ picker: CNContactPickerViewController, didSelectContactProperties contactProperties: [CNContactProperty]) {}
}
@MainActor private func cancel(_ picker: CNContactPickerViewController) { picker.delegate?.contactPickerDidCancel(picker) }
@MainActor private func took(_ picker: CNContactPickerViewController, _ one: CNContact) -> Bool {
  guard let d = picker.delegate else { return true }
  left = false; d.contactPicker(picker, didSelect: one)
  if left { left = false; d.contactPicker(picker, didSelect: [one]) }
  return !left
}
@MainActor private func took(_ picker: CNContactPickerViewController, _ one: CNContactProperty) {
  left = false; picker.delegate?.contactPicker(picker, didSelect: one)
  if left { picker.delegate?.contactPicker(picker, didSelectContactProperties: [one]) }
}
#endif
/// A contact's card, or a form for a new one.
/*@objc(CNContactViewController)*/ /*@objcMembers*/ @preconcurrency @MainActor open class CNContactViewController: UIViewController, UITableViewDataSource, UITableViewDelegate {
  open class func descriptorForRequiredKeys() -> any CNKeyDescriptor { Keys() }
  private final class Keys: NSObject, CNKeyDescriptor {}
  public let contact: CNContact
  open weak var delegate: (any CNContactViewControllerDelegate)?
  open var displayedPropertyKeys: [Any]?, allowsEditing = true, allowsActions = true, shouldShowLinkedContacts = false, contactStore: CNContactStore?, parentContainer: CNContainer?, alternateName: String?, message: String?
  private let isNew: Bool, table = UITableView(frame: .zero, style: .insetGrouped)
  private var rows: [Line] = []
  fileprivate var choose: ((CNContactProperty) -> Void)?  // in the picker, one of these is what the app wants
  private static let fields = ["First name", "Last name", "Company", "Phone", "Email"]
  private var texts = [String](repeating: "", count: 5)

  public init(for contact: CNContact) { self.contact = contact; isNew = false; super.init(nibName: nil, bundle: nil) }
  public init(forUnknownContact contact: CNContact) { self.contact = contact; isNew = false; super.init(nibName: nil, bundle: nil) }
  public init(forNewContact contact: CNContact?) { self.contact = contact ?? CNContact(); isNew = true; super.init(nibName: nil, bundle: nil) }
  public required init?(coder: NSCoder) { fatalError("made with a contact") }
  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemGroupedBackground
    rows = lines(contact, displayedPropertyKeys?.compactMap { $0 as? String })
    if isNew {
      title = "New Contact"
      navigationItem.leftBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelled)); navigationItem.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .done, target: self, action: #selector(finished))
      if contact.isKeyAvailable(CNContactGivenNameKey) { texts[0] = contact.givenName }
      if contact.isKeyAvailable(CNContactFamilyNameKey) { texts[1] = contact.familyName }
      if contact.isKeyAvailable(CNContactOrganizationNameKey) { texts[2] = contact.organizationName }
      if contact.isKeyAvailable(CNContactPhoneNumbersKey) { texts[3] = contact.phoneNumbers.first?.value.stringValue ?? "" }
      if contact.isKeyAvailable(CNContactEmailAddressesKey) { texts[4] = contact.emailAddresses.first.map { $0.value as String } ?? "" }
    } else {
      let head = UILabel(frame: CGRect(x: 0, y: 0, width: 320, height: message == nil ? 80 : 110)); head.numberOfLines = 0; head.textAlignment = .center; head.font = .preferredFont(forTextStyle: .title1)
      head.text = [alternateName ?? CNContactFormatter.string(from: contact, style: .fullName) ?? "No Name", message].compactMap { $0 }.joined(separator: "\n"); table.tableHeaderView = head
    }
    table.dataSource = self; table.delegate = self; view.addSubview(table)
  }
  open override func viewDidLayoutSubviews() { super.viewDidLayoutSubviews(); table.frame = view.bounds }
  open func highlightProperty(withKey key: String, identifier: String?) {}

  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { isNew ? Self.fields.count : rows.count }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    if isNew {
      let cell = UITableViewCell(style: .default, reuseIdentifier: nil), field = UITextField(frame: cell.contentView.bounds.insetBy(dx: 16, dy: 0)); field.autoresizingMask = [.flexibleWidth, .flexibleHeight]
      field.placeholder = Self.fields[indexPath.row]; field.text = texts[indexPath.row]; field.tag = indexPath.row; field.addTarget(self, action: #selector(edited(_:)), for: .editingChanged); cell.contentView.addSubview(field); cell.selectionStyle = .none
      return cell
    }
    let cell = UITableViewCell(style: .subtitle, reuseIdentifier: nil), row = rows[indexPath.row]
    cell.textLabel?.text = row.label; cell.textLabel?.font = .preferredFont(forTextStyle: .subheadline); cell.detailTextLabel?.text = row.text; cell.detailTextLabel?.font = .preferredFont(forTextStyle: .body); cell.detailTextLabel?.numberOfLines = 0
    cell.detailTextLabel?.textColor = allowsActions && row.property.key != CNContactNoteKey ? .systemBlue : .label
    return cell
  }
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    tableView.deselectRow(at: indexPath, animated: true)
    guard !isNew, allowsActions else { return }
    let property = rows[indexPath.row].property
    // Phone and Mail are not here, so there is nothing else to do.
    if let choose { choose(property) } else { asks(self, property) }
  }
  @objc private func edited(_ field: UITextField) { texts[field.tag] = field.text ?? "" }
  @objc private func cancelled() { ended(self, nil) }
  @objc private func finished() {
    let new = contact.mutableCopy() as? CNMutableContact ?? CNMutableContact()
    new.givenName = texts[0]; new.familyName = texts[1]; new.organizationName = texts[2]
    func put<T>(_ values: [CNLabeledValue<T>], _ value: T?, _ label: String) -> [CNLabeledValue<T>] {
      let rest = Array(values.dropFirst()); guard let value else { return rest }
      return [values.first?.settingValue(value) ?? CNLabeledValue(label: label, value: value)] + rest
    }
    new.phoneNumbers = put(new.phoneNumbers, texts[3].isEmpty ? nil : CNPhoneNumber(stringValue: texts[3]), CNLabelPhoneNumberMobile)
    new.emailAddresses = put(new.emailAddresses, texts[4].isEmpty ? nil : texts[4] as NSString, CNLabelHome)
    let request = CNSaveRequest(); request.add(new, toContainerWithIdentifier: parentContainer?.identifier); try? (contactStore ?? CNContactStore()).execute(request)
    ended(self, new)
  }
}

/// Everyone in the address book. It needs no permission, because the person chooses.
/*@objc(CNContactPickerViewController)*/ /*@objcMembers*/ @preconcurrency @MainActor open class CNContactPickerViewController: UIViewController, UITableViewDataSource, UITableViewDelegate, UINavigationBarDelegate {
  open weak var delegate: (any CNContactPickerDelegate)?
  open var displayedPropertyKeys: [String]?, predicateForEnablingContact: NSPredicate?, predicateForSelectionOfContact: NSPredicate?, predicateForSelectionOfProperty: NSPredicate?
  private let table = UITableView(frame: .zero, style: .plain), bar = UINavigationBar()
  private var people: [CNContact] = []
  open override func viewDidLoad() {
    super.viewDidLoad(); view.backgroundColor = .systemBackground
    people = CNContactStore.everyone().sorted { fullName($0).localizedCaseInsensitiveCompare(fullName($1)) == .orderedAscending }
    let item = UINavigationItem(title: "Contacts"); item.rightBarButtonItem = UIBarButtonItem(barButtonSystemItem: .cancel, target: self, action: #selector(cancelled)); bar.items = [item]; bar.delegate = self
    table.dataSource = self; table.delegate = self; view.addSubview(table); view.addSubview(bar)
  }
  open override func viewDidLayoutSubviews() {
    super.viewDidLayoutSubviews(); let top = view.safeAreaInsets.top
    bar.frame = CGRect(x: 0, y: top, width: view.bounds.width, height: 44); table.frame = CGRect(x: 0, y: top + 44, width: view.bounds.width, height: view.bounds.height - top - 44); page?.view.frame = table.frame
  }
  private func enabled(_ contact: CNContact) -> Bool { predicateForEnablingContact?.evaluate(with: contact) ?? true }
  open func tableView(_ tableView: UITableView, numberOfRowsInSection section: Int) -> Int { people.count }
  open func tableView(_ tableView: UITableView, cellForRowAt indexPath: IndexPath) -> UITableViewCell {
    let cell = UITableViewCell(style: .default, reuseIdentifier: nil), one = people[indexPath.row]
    cell.textLabel?.text = fullName(one); cell.textLabel?.textColor = enabled(one) ? .label : .tertiaryLabel; return cell
  }
  open func tableView(_ tableView: UITableView, didSelectRowAt indexPath: IndexPath) {
    let one = people[indexPath.row]; tableView.deselectRow(at: indexPath, animated: false)
    guard enabled(one) else { return }
    if predicateForSelectionOfContact?.evaluate(with: one) ?? true, took(self, one) { return leave() }
    // The app asked for a part, such as an email address: the contact's page shows those to choose from.
    let page = CNContactViewController(for: one); page.displayedPropertyKeys = displayedPropertyKeys; page.title = fullName(one)
    page.choose = { [weak self] part in
      guard let self, predicateForSelectionOfProperty?.evaluate(with: part) ?? true else { return }
      took(self, part); leave()
    }
    addChild(page); page.view.frame = table.frame; view.insertSubview(page.view, belowSubview: bar); page.didMove(toParent: self)
    let item = UINavigationItem(title: ""); item.rightBarButtonItem = bar.items?.first?.rightBarButtonItem; bar.pushItem(item, animated: true); self.page = page
  }
  private var page: CNContactViewController?
  public func navigationBar(_ navigationBar: UINavigationBar, didPop item: UINavigationItem) { page?.willMove(toParent: nil); page?.view.removeFromSuperview(); page?.removeFromParent(); page = nil }
  @objc private func cancelled() { cancel(self); leave() }
  private func leave() { presentingViewController?.dismiss(animated: true) }
}
