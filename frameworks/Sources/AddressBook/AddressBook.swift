// The names of Apple's AddressBook, as its public documentation lists them. Nothing here does anything by itself:
// what the framework needs (a sensor, a service, another device) does not exist on Linux, so it reports that it is not available.
@_exported import Foundation
@_exported import UIKit
import CoreFoundation

func _missing<T>(_ what: String = #function) -> T { fatalError("AddressBook: \(what) is not available on Linux") }
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

open class ABAddressBook: NSObject, @unchecked Sendable {
  private static let _shared = ABAddressBook()
  public static func shared() -> ABAddressBook! { _shared }
  open func groups() -> [Any]! { nil }
  open func people() -> [Any]! { nil }
  open func me() -> ABPerson! { nil }
  open func setMe(_ a: ABPerson!) {  }
  open func record(forUniqueId: String!) -> ABRecord! { nil }
  open func recordClass(fromUniqueId: String!) -> String! { nil }
  open func formattedAddress(from: [AnyHashable : Any]!) -> NSAttributedString! { nil }
  open func defaultCountryCode() -> String! { nil }
  open func defaultNameOrdering() -> Int { 0 }
  open func add(_ a: ABRecord!, error: ()) throws { throw _unavailable() }
  open func add(_ a: ABRecord!) -> Bool { false }
  open func remove(_ a: ABRecord!, error: ()) throws { throw _unavailable() }
  open func remove(_ a: ABRecord!) -> Bool { false }
  open func records(matching: ABSearchElement!) -> [Any]! { nil }
  open func hasUnsavedChanges() -> Bool { false }
  open func save() -> Bool { false }
  open func saveAndReturnError() throws { throw _unavailable() }
}
open class ABPerson: NSObject, @unchecked Sendable {
  public convenience init!(VCardRepresentation: Data!) { self.init() }
  public convenience init!(vCardRepresentation: Data!) { self.init() }
  public static func addPropertiesAndTypes(_ a: [AnyHashable : Any]!) -> Int { 0 }
  public static func removeProperties(_ a: [Any]!) -> Int { 0 }
  public static func properties() -> [Any]! { nil }
  open func linkedPeople() -> [Any]! { nil }
  open func parentGroups() -> [Any]! { nil }
  public static func cancelLoadingImageData(forTag: Int) {  }
  open func beginLoadingImageData(for a: (any ABImageClient)!) -> Int { 0 }
  open func imageData() -> Data! { nil }
  open func setImageData(_ a: Data!) -> Bool { false }
  open func vCardRepresentation() -> Data! { nil }
}
open class ABGroup: NSObject, @unchecked Sendable {
  public static func addPropertiesAndTypes(_ a: [AnyHashable : Any]!) -> Int { 0 }
  public static func removeProperties(_ a: [Any]!) -> Int { 0 }
  public static func properties() -> [Any]! { nil }
  open func addMember(_ a: ABPerson!) -> Bool { false }
  open func removeMember(_ a: ABPerson!) -> Bool { false }
  open func members() -> [Any]! { nil }
  open func addSubgroup(_ a: ABGroup!) -> Bool { false }
  open func removeSubgroup(_ a: ABGroup!) -> Bool { false }
  open func parentGroups() -> [Any]! { nil }
  open func subgroups() -> [Any]! { nil }
  open func distributionIdentifier(forProperty: String!, person: ABPerson!) -> String! { nil }
  open func setDistributionIdentifier(_ a: String!, forProperty: String!, person: ABPerson!) -> Bool { false }
}
open class ABMultiValue: NSObject, @unchecked Sendable {
  open func primaryIdentifier() -> String! { nil }
  open func identifier(at: Int) -> String! { nil }
  open func index(forIdentifier: String!) -> Int { 0 }
  open func label(at: Int) -> String! { nil }
  open func value(at: Int) -> Any! { nil }
  open func value(forIdentifier: String!) -> Any! { nil }
  open func label(forIdentifier: String!) -> Any! { nil }
  open func count() -> Int { 0 }
}
open class ABMutableMultiValue: NSObject, @unchecked Sendable {
  open func add(_ a: Any!, withLabel: String!) -> String! { nil }
  open func insert(_ a: Any!, withLabel: String!, at: Int) -> String! { nil }
  open func replaceLabel(at: Int, withLabel: String!) -> Bool { false }
  open func replace(at: Int, withValue: Any!) -> Bool { false }
  open func removeAndLabel(at: Int) -> Bool { false }
  open func setPrimaryIdentifier(_ a: String!) -> Bool { false }
}
public protocol ABImageClient {
  func consumeImageData(_ a: Data!, forTag: Int)
}
extension ABImageClient {
  public func consumeImageData(_ a: Data!, forTag: Int) {  }
}
open class ABRecord: NSObject, @unchecked Sendable {
  open var displayName: String! = nil
  open var uniqueId: String! = nil
  public convenience init!(addressBook: ABAddressBook!) { self.init() }
  open func removeValue(forProperty: String!) -> Bool { false }
  open func setValue(_ a: Any!, forProperty: String!) -> Bool { false }
  open func setValue(_ a: Any!, forProperty: String!, error: ()) throws { throw _unavailable() }
  open func value(forProperty: String!) -> Any! { nil }
  open func isReadOnly() -> Bool { false }
}
@preconcurrency @MainActor open class ABPeoplePickerView: UIView, @unchecked Sendable {
  open var displayedProperty: String! = nil
  private var _valueSelectionBehavior: ABPeoplePickerSelectionBehavior?; open var valueSelectionBehavior: ABPeoplePickerSelectionBehavior { get { _valueSelectionBehavior ?? _missing() } set { _valueSelectionBehavior = newValue } }
  open var allowsGroupSelection: Bool = false
  open var allowsMultipleSelection: Bool = false
  open var selectedGroups: [Any]! = nil
  open var selectedRecords: [Any]! = nil
  open var groupDoubleAction: Selector! = nil
  open var nameDoubleAction: Selector! = nil
  open var target: AnyObject! = nil
  open var autosaveName: String! = nil
  open func addProperty(_ a: String!) {  }
  open func columnTitle(forProperty: String!) -> String! { nil }
  open func properties() -> [Any]! { nil }
  open func removeProperty(_ a: String!) {  }
  open func setColumnTitle(_ a: String!, forProperty: String!) {  }
  open func deselectAll(_ a: Any!) {  }
  open func deselect(_ a: ABGroup!) {  }
  open func deselectIdentifier(_ a: String!, for b: ABPerson!) {  }
  open func deselect(_ a: ABRecord!) {  }
  open func selectedIdentifiers(for a: ABPerson!) -> [Any]! { nil }
  open func selectedValues() -> [Any]! { nil }
  open func select(_ a: ABGroup!, byExtendingSelection: Bool) {  }
  open func selectIdentifier(_ a: String!, for b: ABPerson!, byExtendingSelection: Bool) {  }
  open func select(_ a: ABRecord!, byExtendingSelection: Bool) {  }
  open func clearSearchField(_ a: Any!) {  }
  open func editInAddressBook(_ a: Any!) {  }
  open func selectInAddressBook(_ a: Any!) {  }
}
public struct ABPeoplePickerSelectionBehavior: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
@preconcurrency @MainActor open class ABPersonView: UIView, @unchecked Sendable {
  open var editing: Bool = false
  open var person: ABPerson! = nil
  open var shouldShowLinkedPeople: Bool = false
}
open class ABSearchElement: NSObject, @unchecked Sendable {
  open func matchesRecord(_ a: ABRecord!) -> Bool { false }
}
// typealias ABSearchConjunction
// typealias ABSearchComparison
open class ABSearchElementRef: NSObject, @unchecked Sendable {
}
open class ABPersonRef: NSObject, @unchecked Sendable {
}
open class ABGroupRef: NSObject, @unchecked Sendable {
}
public struct ABPersonImageFormat: RawRepresentable, Hashable, @unchecked Sendable {
  public let rawValue: UInt32
  public init(rawValue: UInt32) { self.rawValue = rawValue }
  public init(_ rawValue: UInt32) { self.rawValue = rawValue }
}
public enum ABAuthorizationStatus: CFIndex, Sendable {
  case notDetermined
  case restricted
  case denied
  case authorized
}
// typealias ABImageClientCallback
// typealias ABPropertyType
// typealias ABAddressBookRequestAccessCompletionHandler
// typealias ABExternalChangeCallback
// typealias ABMultiValueIdentifier
// typealias ABPersonCompositeNameFormat
// typealias ABPersonSortOrdering
// typealias ABPropertyID
// typealias ABRecordID
// typealias ABRecordType
// typealias ABSourceType
public let kABInsertedRecords: String = "kABInsertedRecords"
public let kABUpdatedRecords: String = "kABUpdatedRecords"
public let kABDeletedRecords: String = "kABDeletedRecords"
public let ABAddRecordsError: Int = 0
public let ABRemoveRecordsError: Int = 0
public let ABPropertyValueValidationError: Int = 0
public let ABPropertyUnsupportedBySourceError: Int = 0
public let ABPropertyReadOnlyError: Int = 0
public let kABShowAsMask: Int32 = 0
public let kABShowAsPerson: Int32 = 0
public let kABShowAsCompany: Int32 = 0
public let kABShowAsResource: Int32 = 0
public let kABShowAsRoom: Int32 = 0
public let kABNameOrderingMask: Int32 = 0
public let kABDefaultNameOrdering: Int32 = 0
public let kABFirstNameFirst: Int32 = 0
public let kABLastNameFirst: Int32 = 0
// let ABNoValueSelection: ABPeoplePickerSelectionBehavior
// let ABSingleValueSelection: ABPeoplePickerSelectionBehavior
// let ABMultipleValueSelection: ABPeoplePickerSelectionBehavior
// let kABSearchAnd: _ABSearchConjunction
// let kABSearchOr: _ABSearchConjunction
// let kABEqual: _ABSearchComparison
// let kABNotEqual: _ABSearchComparison
// let kABNotEqualCaseInsensitive: _ABSearchComparison
// let kABLessThan: _ABSearchComparison
// let kABLessThanOrEqual: _ABSearchComparison
// let kABGreaterThan: _ABSearchComparison
// let kABGreaterThanOrEqual: _ABSearchComparison
// let kABEqualCaseInsensitive: _ABSearchComparison
// let kABContainsSubString: _ABSearchComparison
// let kABContainsSubStringCaseInsensitive: _ABSearchComparison
// let kABPrefixMatch: _ABSearchComparison
// let kABPrefixMatchCaseInsensitive: _ABSearchComparison
// let kABSuffixMatch: _ABSearchComparison
// let kABSuffixMatchCaseInsensitive: _ABSearchComparison
// let kABBitsInBitFieldMatch: _ABSearchComparison
// let kABDoesNotContainSubString: _ABSearchComparison
// let kABDoesNotContainSubStringCaseInsensitive: _ABSearchComparison
// let kABWithinIntervalAroundToday: _ABSearchComparison
// let kABWithinIntervalAroundTodayYearless: _ABSearchComparison
// let kABNotWithinIntervalAroundToday: _ABSearchComparison
// let kABNotWithinIntervalAroundTodayYearless: _ABSearchComparison
// let kABWithinIntervalFromToday: _ABSearchComparison
// let kABWithinIntervalFromTodayYearless: _ABSearchComparison
// let kABNotWithinIntervalFromToday: _ABSearchComparison
// let kABNotWithinIntervalFromTodayYearless: _ABSearchComparison
// let kABPersonImageFormatOriginalSize: ABPersonImageFormat
// let kABPersonImageFormatThumbnail: ABPersonImageFormat
public func ABPersonCopyImageData(_ a: ABRecord!) -> Unmanaged<CFData>! { nil }
public func ABPersonCopyParentGroups(_ a: ABPersonRef!) -> Unmanaged<CFArray>! { nil }
public func ABPersonCopyVCardRepresentation(_ a: ABPersonRef!) -> Unmanaged<CFData>! { nil }
public func ABPersonCreate() -> Unmanaged<ABRecord>! { nil }
public func ABPersonCreateWithVCardRepresentation(_ a: CFData!) -> Unmanaged<ABPersonRef>! { nil }
public func ABPersonSetImageData(_ a: ABRecord!, _ b: CFData!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABGroupAddGroup(_ a: ABGroupRef!, _ b: ABGroupRef!) -> Bool { false }
public func ABGroupAddMember(_ a: ABRecord!, _ b: ABRecord!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABGroupCopyArrayOfAllMembers(_ a: ABRecord!) -> Unmanaged<CFArray>! { nil }
public func ABGroupCopyArrayOfAllSubgroups(_ a: ABGroupRef!) -> Unmanaged<CFArray>! { nil }
public func ABGroupCopyDistributionIdentifier(_ a: ABGroupRef!, _ b: ABPersonRef!, _ c: CFString!) -> Unmanaged<CFString>! { nil }
public func ABGroupCopyParentGroups(_ a: ABGroupRef!) -> Unmanaged<CFArray>! { nil }
public func ABGroupCreate() -> Unmanaged<ABRecord>! { nil }
public func ABGroupRemoveGroup(_ a: ABGroupRef!, _ b: ABGroupRef!) -> Bool { false }
public func ABGroupRemoveMember(_ a: ABRecord!, _ b: ABRecord!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABGroupSetDistributionIdentifier(_ a: ABGroupRef!, _ b: ABPersonRef!, _ c: CFString!, _ d: CFString!) -> Bool { false }
public func ABMultiValueCopyLabelAtIndex(_ a: ABMultiValue!, _ b: CFIndex) -> Unmanaged<CFString>! { nil }
public func ABMultiValueCopyValueAtIndex(_ a: ABMultiValue!, _ b: CFIndex) -> Unmanaged<CFTypeRef>! { nil }
public func ABMultiValueCreateMutableCopy(_ a: ABMultiValue!) -> Unmanaged<ABMutableMultiValue>! { nil }
public func ABCancelLoadingImageDataForTag(_ a: CFIndex) {  }
public func ABCopyLocalizedPropertyOrLabel(_ a: CFString!) -> Unmanaged<CFString>! { nil }
public func ABLocalizedPropertyOrLabel(_ a: String!) -> String! { nil }
public func ABAddressBookAddRecord(_ a: ABAddressBook!, _ b: ABRecord!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABAddressBookCopyArrayOfAllGroups(_ a: ABAddressBook!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCopyArrayOfAllGroupsInSource(_ a: ABAddressBook!, _ b: ABRecord!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCopyArrayOfAllPeople(_ a: ABAddressBook!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCopyArrayOfAllPeopleInSource(_ a: ABAddressBook!, _ b: ABRecord!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCopyArrayOfAllSources(_ a: ABAddressBook!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCopyDefaultSource(_ a: ABAddressBook!) -> Unmanaged<ABRecord>! { nil }
public func ABAddressBookCopyLocalizedLabel(_ a: CFString!) -> Unmanaged<CFString>! { nil }
public func ABAddressBookCopyPeopleWithName(_ a: ABAddressBook!, _ b: CFString!) -> Unmanaged<CFArray>! { nil }
public func ABAddressBookCreate() -> Unmanaged<ABAddressBook>! { nil }
public func ABAddressBookCreateWithOptions(_ a: CFDictionary!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Unmanaged<ABAddressBook>! { nil }
public func ABAddressBookGetAuthorizationStatus() -> ABAuthorizationStatus { .notDetermined }
public func ABAddressBookGetGroupCount(_ a: ABAddressBook!) -> CFIndex { _missing("ABAddressBookGetGroupCount") }
public func ABAddressBookGetPersonCount(_ a: ABAddressBook!) -> CFIndex { _missing("ABAddressBookGetPersonCount") }
public func ABAddressBookHasUnsavedChanges(_ a: ABAddressBook!) -> Bool { false }
public func ABAddressBookRemoveRecord(_ a: ABAddressBook!, _ b: ABRecord!, _ c: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABAddressBookRevert(_ a: ABAddressBook!) {  }
public func ABAddressBookSave(_ a: ABAddressBook!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABGroupCopySource(_ a: ABRecord!) -> Unmanaged<ABRecord>! { nil }
public func ABGroupCreateInSource(_ a: ABRecord!) -> Unmanaged<ABRecord>! { nil }
public func ABMultiValueCopyArrayOfAllValues(_ a: ABMultiValue!) -> Unmanaged<CFArray>! { nil }
public func ABMultiValueGetCount(_ a: ABMultiValue!) -> CFIndex { _missing("ABMultiValueGetCount") }
public func ABMultiValueGetFirstIndexOfValue(_ a: ABMultiValue!, _ b: CFTypeRef!) -> CFIndex { _missing("ABMultiValueGetFirstIndexOfValue") }
public func ABMultiValueRemoveValueAndLabelAtIndex(_ a: ABMutableMultiValue!, _ b: CFIndex) -> Bool { false }
public func ABMultiValueReplaceLabelAtIndex(_ a: ABMutableMultiValue!, _ b: CFString!, _ c: CFIndex) -> Bool { false }
public func ABMultiValueReplaceValueAtIndex(_ a: ABMutableMultiValue!, _ b: CFTypeRef!, _ c: CFIndex) -> Bool { false }
public func ABPersonCopyArrayOfAllLinkedPeople(_ a: ABRecord!) -> Unmanaged<CFArray>! { nil }
public func ABPersonCopyCompositeNameDelimiterForRecord(_ a: ABRecord!) -> Unmanaged<CFString>! { nil }
public func ABPersonCopyImageDataWithFormat(_ a: ABRecord!, _ b: ABPersonImageFormat) -> Unmanaged<CFData>! { nil }
public func ABPersonCopySource(_ a: ABRecord!) -> Unmanaged<ABRecord>! { nil }
public func ABPersonCreateInSource(_ a: ABRecord!) -> Unmanaged<ABRecord>! { nil }
public func ABPersonCreatePeopleInSourceWithVCardRepresentation(_ a: ABRecord!, _ b: CFData!) -> Unmanaged<CFArray>! { nil }
public func ABPersonCreateVCardRepresentationWithPeople(_ a: CFArray!) -> Unmanaged<CFData>! { nil }
public func ABPersonHasImageData(_ a: ABRecord!) -> Bool { false }
public func ABPersonRemoveImageData(_ a: ABRecord!, _ b: UnsafeMutablePointer<Unmanaged<CFError>?>!) -> Bool { false }
public func ABRecordCopyCompositeName(_ a: ABRecord!) -> Unmanaged<CFString>! { nil }
public let kABAddressStreetKey: String = "kABAddressStreetKey"
public let kABAddressCityKey: String = "kABAddressCityKey"
public let kABAddressStateKey: String = "kABAddressStateKey"
public let kABAddressZIPKey: String = "kABAddressZIPKey"
public let kABAddressCountryKey: String = "kABAddressCountryKey"
public let kABAddressCountryCodeKey: String = "kABAddressCountryCodeKey"
public let kABFirstNameProperty: String = "kABFirstNameProperty"
public let kABLastNameProperty: String = "kABLastNameProperty"
public let kABFirstNamePhoneticProperty: String = "kABFirstNamePhoneticProperty"
public let kABLastNamePhoneticProperty: String = "kABLastNamePhoneticProperty"
public let kABNicknameProperty: String = "kABNicknameProperty"
public let kABMaidenNameProperty: String = "kABMaidenNameProperty"
public let kABBirthdayProperty: String = "kABBirthdayProperty"
public let kABBirthdayComponentsProperty: String = "kABBirthdayComponentsProperty"
public let kABOrganizationProperty: String = "kABOrganizationProperty"
public let kABJobTitleProperty: String = "kABJobTitleProperty"
public let kABHomePageProperty: String = "kABHomePageProperty"
public let kABURLsProperty: String = "kABURLsProperty"
public let kABCalendarURIsProperty: String = "kABCalendarURIsProperty"
public let kABEmailProperty: String = "kABEmailProperty"
public let kABAddressProperty: String = "kABAddressProperty"
public let kABOtherDatesProperty: String = "kABOtherDatesProperty"
public let kABOtherDateComponentsProperty: String = "kABOtherDateComponentsProperty"
public let kABRelatedNamesProperty: String = "kABRelatedNamesProperty"
public let kABDepartmentProperty: String = "kABDepartmentProperty"
public let kABPersonFlags: String = "kABPersonFlags"
public let kABPhoneProperty: String = "kABPhoneProperty"
public let kABInstantMessageProperty: String = "kABInstantMessageProperty"
public let kABNoteProperty: String = "kABNoteProperty"
public let kABSocialProfileProperty: String = "kABSocialProfileProperty"
public let kABMiddleNameProperty: String = "kABMiddleNameProperty"
public let kABMiddleNamePhoneticProperty: String = "kABMiddleNamePhoneticProperty"
public let kABTitleProperty: String = "kABTitleProperty"
public let kABSuffixProperty: String = "kABSuffixProperty"
public let kABGroupNameProperty: Int32 = 0
public let kABHomePageLabel: String = "kABHomePageLabel"
public let kABEmailWorkLabel: String = "kABEmailWorkLabel"
public let kABEmailHomeLabel: String = "kABEmailHomeLabel"
public let kABEmailMobileMeLabel: String = "kABEmailMobileMeLabel"
public let kABAddressHomeLabel: String = "kABAddressHomeLabel"
public let kABAddressWorkLabel: String = "kABAddressWorkLabel"
public let kABAnniversaryLabel: String = "kABAnniversaryLabel"
public let kABFatherLabel: String = "kABFatherLabel"
public let kABMotherLabel: String = "kABMotherLabel"
public let kABParentLabel: String = "kABParentLabel"
public let kABBrotherLabel: String = "kABBrotherLabel"
public let kABSisterLabel: String = "kABSisterLabel"
public let kABChildLabel: String = "kABChildLabel"
public let kABFriendLabel: String = "kABFriendLabel"
public let kABSpouseLabel: String = "kABSpouseLabel"
public let kABPartnerLabel: String = "kABPartnerLabel"
public let kABAssistantLabel: String = "kABAssistantLabel"
public let kABManagerLabel: String = "kABManagerLabel"
public let kABPhoneWorkLabel: String = "kABPhoneWorkLabel"
public let kABPhoneHomeLabel: String = "kABPhoneHomeLabel"
public let kABPhoneiPhoneLabel: String = "kABPhoneiPhoneLabel"
public let kABPhoneMobileLabel: String = "kABPhoneMobileLabel"
public let kABPhoneMainLabel: String = "kABPhoneMainLabel"
public let kABPhoneHomeFAXLabel: String = "kABPhoneHomeFAXLabel"
public let kABPhoneWorkFAXLabel: String = "kABPhoneWorkFAXLabel"
public let kABPhonePagerLabel: String = "kABPhonePagerLabel"
public let kABWorkLabel: CFString! = nil
public let kABHomeLabel: CFString! = nil
public let kABOtherLabel: CFString! = nil
public let kABMobileMeLabel: String = "kABMobileMeLabel"
public let kABMultiValueMask: Int32 = 256
public let kABUIDProperty: String = "kABUIDProperty"
public let kABCreationDateProperty: String = "kABCreationDateProperty"
public let kABModificationDateProperty: String = "kABModificationDateProperty"
// let kABErrorInProperty: _ABPropertyType
// let kABStringProperty: _ABPropertyType
// let kABIntegerProperty: _ABPropertyType
// let kABRealProperty: _ABPropertyType
// let kABDateProperty: _ABPropertyType
// let kABArrayProperty: _ABPropertyType
// let kABDictionaryProperty: _ABPropertyType
// let kABDataProperty: _ABPropertyType
// let kABDateComponentsProperty: _ABPropertyType
// let kABMultiStringProperty: _ABPropertyType
// let kABMultiIntegerProperty: _ABPropertyType
// let kABMultiRealProperty: _ABPropertyType
// let kABMultiDateProperty: _ABPropertyType
// let kABMultiArrayProperty: _ABPropertyType
// let kABMultiDictionaryProperty: _ABPropertyType
// let kABMultiDataProperty: _ABPropertyType
// let kABMultiDateComponentsProperty: _ABPropertyType
public let kABInstantMessageUsernameKey: String = "kABInstantMessageUsernameKey"
public let kABInstantMessageServiceKey: String = "kABInstantMessageServiceKey"
public let kABInstantMessageServiceAIM: String = "kABInstantMessageServiceAIM"
public let kABInstantMessageServiceFacebook: String = "kABInstantMessageServiceFacebook"
public let kABInstantMessageServiceGaduGadu: String = "kABInstantMessageServiceGaduGadu"
public let kABInstantMessageServiceGoogleTalk: String = "kABInstantMessageServiceGoogleTalk"
public let kABInstantMessageServiceICQ: String = "kABInstantMessageServiceICQ"
public let kABInstantMessageServiceJabber: String = "kABInstantMessageServiceJabber"
public let kABInstantMessageServiceMSN: String = "kABInstantMessageServiceMSN"
public let kABInstantMessageServiceQQ: String = "kABInstantMessageServiceQQ"
public let kABInstantMessageServiceSkype: String = "kABInstantMessageServiceSkype"
public let kABInstantMessageServiceYahoo: String = "kABInstantMessageServiceYahoo"
public let kABSocialProfileServiceTwitter: String = "kABSocialProfileServiceTwitter"
public let kABSocialProfileServiceFacebook: String = "kABSocialProfileServiceFacebook"
public let kABSocialProfileServiceMySpace: String = "kABSocialProfileServiceMySpace"
public let kABSocialProfileServiceLinkedIn: String = "kABSocialProfileServiceLinkedIn"
public let kABSocialProfileServiceFlickr: String = "kABSocialProfileServiceFlickr"
public let kABSocialProfileServiceSinaWeibo: String = "kABSocialProfileServiceSinaWeibo"
public let kABSocialProfileURLKey: String = "kABSocialProfileURLKey"
public let kABSocialProfileServiceKey: String = "kABSocialProfileServiceKey"
public let kABSocialProfileUsernameKey: String = "kABSocialProfileUsernameKey"
public let kABSocialProfileUserIdentifierKey: String = "kABSocialProfileUserIdentifierKey"
public let ABAddressBookErrorDomain: CFString! = nil
public let ABMultiValueIdentifiersErrorKey: String = "ABMultiValueIdentifiersErrorKey"
public let kABAlternateBirthdayComponentsProperty: String = "kABAlternateBirthdayComponentsProperty"
public let kABMultiValueInvalidIdentifier: Int32 = -1
public let kABOrganizationPhoneticProperty: String = "kABOrganizationPhoneticProperty"
public let kABPropertyInvalidID: Int32 = -1
public let kABRecordInvalidID: Int32 = -1
public let kABSocialProfileServiceTencentWeibo: String = "kABSocialProfileServiceTencentWeibo"
public let kABSocialProfileServiceYelp: String = "kABSocialProfileServiceYelp"
public let kABSourceTypeSearchableMask: Int32 = 16777216
public let kABPersonAddressCityKey: CFString! = nil
public let kABPersonAddressCountryCodeKey: CFString! = nil
public let kABPersonAddressCountryKey: CFString! = nil
// let kABPersonAddressProperty: ABPropertyID
public let kABPersonAddressStateKey: CFString! = nil
public let kABPersonAddressStreetKey: CFString! = nil
public let kABPersonAddressZIPKey: CFString! = nil
public let kABPersonAlternateBirthdayCalendarIdentifierKey: CFString! = nil
public let kABPersonAlternateBirthdayDayKey: CFString! = nil
public let kABPersonAlternateBirthdayEraKey: CFString! = nil
public let kABPersonAlternateBirthdayIsLeapMonthKey: CFString! = nil
public let kABPersonAlternateBirthdayMonthKey: CFString! = nil
// let kABPersonAlternateBirthdayProperty: ABPropertyID
public let kABPersonAlternateBirthdayYearKey: CFString! = nil
public let kABPersonAnniversaryLabel: CFString! = nil
public let kABPersonAssistantLabel: CFString! = nil
// let kABPersonBirthdayProperty: ABPropertyID
public let kABPersonBrotherLabel: CFString! = nil
public let kABPersonChildLabel: CFString! = nil
// let kABPersonCreationDateProperty: ABPropertyID
// let kABPersonDateProperty: ABPropertyID
// let kABPersonDepartmentProperty: ABPropertyID
// let kABPersonEmailProperty: ABPropertyID
public let kABPersonFatherLabel: CFString! = nil
// let kABPersonFirstNamePhoneticProperty: ABPropertyID
// let kABPersonFirstNameProperty: ABPropertyID
public let kABPersonFriendLabel: CFString! = nil
public let kABPersonHomePageLabel: CFString! = nil
// let kABPersonInstantMessageProperty: ABPropertyID
public let kABPersonInstantMessageServiceAIM: CFString! = nil
public let kABPersonInstantMessageServiceFacebook: CFString! = nil
public let kABPersonInstantMessageServiceGaduGadu: CFString! = nil
public let kABPersonInstantMessageServiceGoogleTalk: CFString! = nil
public let kABPersonInstantMessageServiceICQ: CFString! = nil
public let kABPersonInstantMessageServiceJabber: CFString! = nil
public let kABPersonInstantMessageServiceKey: CFString! = nil
public let kABPersonInstantMessageServiceMSN: CFString! = nil
public let kABPersonInstantMessageServiceQQ: CFString! = nil
public let kABPersonInstantMessageServiceSkype: CFString! = nil
public let kABPersonInstantMessageServiceYahoo: CFString! = nil
public let kABPersonInstantMessageUsernameKey: CFString! = nil
// let kABPersonJobTitleProperty: ABPropertyID
public let kABPersonKindOrganization: CFNumber! = nil
public let kABPersonKindPerson: CFNumber! = nil
// let kABPersonKindProperty: ABPropertyID
// let kABPersonLastNamePhoneticProperty: ABPropertyID
// let kABPersonLastNameProperty: ABPropertyID
public let kABPersonManagerLabel: CFString! = nil
// let kABPersonMiddleNamePhoneticProperty: ABPropertyID
// let kABPersonMiddleNameProperty: ABPropertyID
// let kABPersonModificationDateProperty: ABPropertyID
public let kABPersonMotherLabel: CFString! = nil
// let kABPersonNicknameProperty: ABPropertyID
// let kABPersonNoteProperty: ABPropertyID
// let kABPersonOrganizationProperty: ABPropertyID
public let kABPersonParentLabel: CFString! = nil
public let kABPersonPartnerLabel: CFString! = nil
public let kABPersonPhoneHomeFAXLabel: CFString! = nil
public let kABPersonPhoneIPhoneLabel: CFString! = nil
public let kABPersonPhoneMainLabel: CFString! = nil
public let kABPersonPhoneMobileLabel: CFString! = nil
public let kABPersonPhoneOtherFAXLabel: CFString! = nil
public let kABPersonPhonePagerLabel: CFString! = nil
// let kABPersonPhoneProperty: ABPropertyID
public let kABPersonPhoneWorkFAXLabel: CFString! = nil
// let kABPersonPrefixProperty: ABPropertyID
// let kABPersonRelatedNamesProperty: ABPropertyID
public let kABPersonSisterLabel: CFString! = nil
// let kABPersonSocialProfileProperty: ABPropertyID
public let kABPersonSocialProfileServiceFacebook: CFString! = nil
public let kABPersonSocialProfileServiceFlickr: CFString! = nil
public let kABPersonSocialProfileServiceGameCenter: CFString! = nil
public let kABPersonSocialProfileServiceKey: CFString! = nil
public let kABPersonSocialProfileServiceLinkedIn: CFString! = nil
public let kABPersonSocialProfileServiceMyspace: CFString! = nil
public let kABPersonSocialProfileServiceSinaWeibo: CFString! = nil
public let kABPersonSocialProfileServiceTwitter: CFString! = nil
public let kABPersonSocialProfileURLKey: CFString! = nil
public let kABPersonSocialProfileUserIdentifierKey: CFString! = nil
public let kABPersonSocialProfileUsernameKey: CFString! = nil
public let kABPersonSpouseLabel: CFString! = nil
// let kABPersonSuffixProperty: ABPropertyID
// let kABPersonURLProperty: ABPropertyID
// let kABSourceNameProperty: ABPropertyID
// let kABSourceTypeProperty: ABPropertyID
public let kABOperationNotPermittedByStoreError: Int = 0
public let kABOperationNotPermittedByUserError: Int = 1
public let kABPersonCompositeNameFormatFirstNameFirst: Int = 0
public let kABPersonCompositeNameFormatLastNameFirst: Int = 1
public let kABInvalidPropertyType: Int = 0
public let kABStringPropertyType: Int = 1
public let kABIntegerPropertyType: Int = 2
public let kABRealPropertyType: Int = 3
public let kABDateTimePropertyType: Int = 4
public let kABDictionaryPropertyType: Int = 5
public let kABMultiStringPropertyType: Int = 257
public let kABMultiIntegerPropertyType: Int = 258
public let kABMultiRealPropertyType: Int = 259
public let kABMultiDateTimePropertyType: Int = 260
public let kABMultiDictionaryPropertyType: Int = 261
public let kABPersonType: Int = 0
public let kABGroupType: Int = 1
public let kABSourceType: Int = 2
public let kABPersonSortByFirstName: Int = 0
public let kABPersonSortByLastName: Int = 1
public let kABSourceTypeLocal: Int = 0
public let kABSourceTypeExchange: Int = 1
public let kABSourceTypeExchangeGAL: Int = 16777217
public let kABSourceTypeMobileMe: Int = 2
public let kABSourceTypeLDAP: Int = 16777219
public let kABSourceTypeCardDAV: Int = 4
public let kABSourceTypeCardDAVSearch: Int = 16777220
