import Foundation
// Objective-C makes a contact's page with class methods.
extension CNContactViewController {
  @objc(viewControllerForContact:) public class func _page(_ contact: CNContact) -> CNContactViewController { CNContactViewController(for: contact) }
  @objc(viewControllerForUnknownContact:) public class func _unknown(_ contact: CNContact) -> CNContactViewController { CNContactViewController(forUnknownContact: contact) }
  @objc(viewControllerForNewContact:) public class func _new(_ contact: CNContact?) -> CNContactViewController { CNContactViewController(forNewContact: contact) }
}
