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
@preconcurrency @MainActor open class ABNewPersonViewController: UIViewController, @unchecked Sendable {
  open var newPersonViewDelegate: (any ABNewPersonViewControllerDelegate)? = nil
}
public protocol ABNewPersonViewControllerDelegate: NSObjectProtocol {
}
extension ABNewPersonViewControllerDelegate {
}
@preconcurrency @MainActor open class ABPersonViewController: UIViewController, @unchecked Sendable {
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
@preconcurrency @MainActor open class ABUnknownPersonViewController: UIViewController, @unchecked Sendable {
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
public let ABPersonNamePrefixProperty: String = "namePrefix"
public let ABPersonGivenNameProperty: String = "givenName"
public let ABPersonMiddleNameProperty: String = "middleName"
public let ABPersonFamilyNameProperty: String = "familyName"
public let ABPersonNameSuffixProperty: String = "nameSuffix"
public let ABPersonPreviousFamilyNameProperty: String = "previousFamilyName"
public let ABPersonNicknameProperty: String = "nickname"
public let ABPersonPhoneticGivenNameProperty: String = "phoneticGivenName"
public let ABPersonPhoneticMiddleNameProperty: String = "phoneticMiddleName"
public let ABPersonPhoneticFamilyNameProperty: String = "phoneticFamilyName"
public let ABPersonOrganizationNameProperty: String = "organizationName"
public let ABPersonDepartmentNameProperty: String = "departmentName"
public let ABPersonJobTitleProperty: String = "jobTitle"
public let ABPersonBirthdayProperty: String = "birthday"
public let ABPersonNoteProperty: String = "note"
public let ABPersonPhoneNumbersProperty: String = "phoneNumbers"
public let ABPersonEmailAddressesProperty: String = "emailAddresses"
public let ABPersonUrlAddressesProperty: String = "urlAddresses"
public let ABPersonDatesProperty: String = "dates"
public let ABPersonInstantMessageAddressesProperty: String = "instantMessageAddresses"
public let ABPersonRelatedNamesProperty: String = "relatedNames"
public let ABPersonSocialProfilesProperty: String = "socialProfiles"
public let ABPersonPostalAddressesProperty: String = "postalAddresses"
public func ABCreateStringWithAddressDictionary(_ a: [AnyHashable : Any], _ b: Bool) -> String { "" }
