// The names of Apple's AddressBookUI, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit

func _missing<T>(_ what: String = #function) -> T { fatalError("AddressBookUI: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ABPeoplePickerNavigationController: NSObject, @unchecked Sendable {
  open var peoplePickerDelegate: (any ABPeoplePickerNavigationControllerDelegate)? = nil
  open var displayedProperties: [NSNumber]? = nil
  open var predicateForEnablingPerson: NSPredicate? = nil
  open var predicateForSelectionOfPerson: NSPredicate? = nil
  open var predicateForSelectionOfProperty: NSPredicate? = nil
}
public protocol ABPeoplePickerNavigationControllerDelegate: NSObjectProtocol {
  func peoplePickerNavigationControllerDidCancel(_ a: ABPeoplePickerNavigationController)
}
extension ABPeoplePickerNavigationControllerDelegate {
  public func peoplePickerNavigationControllerDidCancel(_ a: ABPeoplePickerNavigationController) {  }
}
open class ABNewPersonViewController: UIViewController {
  open var newPersonViewDelegate: (any ABNewPersonViewControllerDelegate)? = nil
}
public protocol ABNewPersonViewControllerDelegate: NSObjectProtocol {
}
extension ABNewPersonViewControllerDelegate {
}
open class ABPersonViewController: UIViewController {
  open var personViewDelegate: (any ABPersonViewControllerDelegate)? = nil
  open var displayedProperties: [NSNumber]? = nil
  open var shouldShowLinkedPeople: Bool = false
  open var allowsActions: Bool = false
  open var allowsEditing: Bool = false
}
public protocol ABPersonViewControllerDelegate: NSObjectProtocol {
}
extension ABPersonViewControllerDelegate {
}
open class ABUnknownPersonViewController: UIViewController {
  open var unknownPersonViewDelegate: (any ABUnknownPersonViewControllerDelegate)? = nil
  open var alternateName: String? = nil
  open var message: String? = nil
  open var allowsActions: Bool = false
  open var allowsAddingToAddressBook: Bool = false
}
public protocol ABUnknownPersonViewControllerDelegate: NSObjectProtocol {
}
extension ABUnknownPersonViewControllerDelegate {
}
public let ABPersonNamePrefixProperty: String = "ABPersonNamePrefixProperty"
public let ABPersonGivenNameProperty: String = "ABPersonGivenNameProperty"
public let ABPersonMiddleNameProperty: String = "ABPersonMiddleNameProperty"
public let ABPersonFamilyNameProperty: String = "ABPersonFamilyNameProperty"
public let ABPersonNameSuffixProperty: String = "ABPersonNameSuffixProperty"
public let ABPersonPreviousFamilyNameProperty: String = "ABPersonPreviousFamilyNameProperty"
public let ABPersonNicknameProperty: String = "ABPersonNicknameProperty"
public let ABPersonPhoneticGivenNameProperty: String = "ABPersonPhoneticGivenNameProperty"
public let ABPersonPhoneticMiddleNameProperty: String = "ABPersonPhoneticMiddleNameProperty"
public let ABPersonPhoneticFamilyNameProperty: String = "ABPersonPhoneticFamilyNameProperty"
public let ABPersonOrganizationNameProperty: String = "ABPersonOrganizationNameProperty"
public let ABPersonDepartmentNameProperty: String = "ABPersonDepartmentNameProperty"
public let ABPersonJobTitleProperty: String = "ABPersonJobTitleProperty"
public let ABPersonBirthdayProperty: String = "ABPersonBirthdayProperty"
public let ABPersonNoteProperty: String = "ABPersonNoteProperty"
public let ABPersonPhoneNumbersProperty: String = "ABPersonPhoneNumbersProperty"
public let ABPersonEmailAddressesProperty: String = "ABPersonEmailAddressesProperty"
public let ABPersonUrlAddressesProperty: String = "ABPersonUrlAddressesProperty"
public let ABPersonDatesProperty: String = "ABPersonDatesProperty"
public let ABPersonInstantMessageAddressesProperty: String = "ABPersonInstantMessageAddressesProperty"
public let ABPersonRelatedNamesProperty: String = "ABPersonRelatedNamesProperty"
public let ABPersonSocialProfilesProperty: String = "ABPersonSocialProfilesProperty"
public let ABPersonPostalAddressesProperty: String = "ABPersonPostalAddressesProperty"
public func ABCreateStringWithAddressDictionary(_ a: [AnyHashable : Any], _ b: Bool) -> String { "" }
