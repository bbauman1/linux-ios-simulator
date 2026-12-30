// Names of Contacts that the other files here lack, from Apple's public documentation. They let apps build. Functions do nothing yet,
// and say so once.
@_exported import Foundation

func _missing<T>(_ what: String = #function) -> T { fatalError("Contacts: \(what) does not work on Linux yet") }
private nonisolated(unsafe) var _idleNames: Set<String> = []
private let _idleLock = NSLock()
func _idle(_ what: String = #function) {
  _idleLock.lock(); defer { _idleLock.unlock() }
  if _idleNames.insert(what).inserted { FileHandle.standardError.write(Data("Contacts: \(what) does nothing on Linux yet\n".utf8)) }
}
func _unavailable() -> any Error { CocoaError(.featureUnsupported) }

extension CNContactStore {
}
extension CNContact {
}
extension CNPostalAddress {
}
extension CNInstantMessageAddress {
  public static func localizedString(forKey: String) -> String { _idle(); return "" }
  public static func localizedString(forService: String) -> String { _idle(); return "" }
}
extension CNPhoneNumber {
  public static func new() -> Self! { _idle(); return nil }
}
extension CNGroup {
  public static func predicateForGroups(withIdentifiers: [String]) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForGroupsInContainer(withIdentifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForSubgroupsInGroup(withIdentifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
}
open class CNMutableGroup: NSObject, @unchecked Sendable {
  open var name: String = ""
}
extension CNContainer {
  public static func predicateForContainerOfContact(withIdentifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForContainers(withIdentifiers: [String]) -> NSPredicate { _idle(); return NSPredicate(value: true) }
  public static func predicateForContainerOfGroup(withIdentifier: String) -> NSPredicate { _idle(); return NSPredicate(value: true) }
}
extension CNSocialProfile {
  public static func localizedString(forKey: String) -> String { _idle(); return "" }
  public static func localizedString(forService: String) -> String { _idle(); return "" }
}
extension CNContactRelation {
}
extension CNLabeledValue {
}
open class CNContactProperty: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
  open var key: String = ""
  open var value: Any? = nil
  open var label: String? = nil
  open var identifier: String? = nil
}
extension CNContactFetchRequest {
}
open class CNFetchResult: NSObject, @unchecked Sendable {
  open var currentHistoryToken: Data = Data()
}
extension CNSaveRequest {
  public func add(_ a: CNMutableGroup, toContainerWithIdentifier: String? = nil) { _idle() }
  public func update(_ a: CNMutableGroup) { _idle() }
  public func delete(_ a: CNMutableGroup) { _idle() }
  public func addMember(_ a: CNContact, to: CNGroup) { _idle() }
  public func removeMember(_ a: CNContact, from: CNGroup) { _idle() }
  public func addSubgroup(_ a: CNGroup, to: CNGroup) { _idle() }
  public func removeSubgroup(_ a: CNGroup, from: CNGroup) { _idle() }
}
open class CNChangeHistoryAddContactEvent: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
  open var containerIdentifier: String? = nil
}
open class CNChangeHistoryAddGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  open var containerIdentifier: String = ""
}
open class CNChangeHistoryAddMemberToGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _member: CNContact?; open var member: CNContact { get { if let it = _member { return it }; let it: CNContact = CNContact(); _member = it; return it } set { _member = newValue } }
}
open class CNChangeHistoryAddSubgroupToGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _subgroup: CNGroup?; open var subgroup: CNGroup { get { if let it = _subgroup { return it }; let it: CNGroup = CNGroup(); _subgroup = it; return it } set { _subgroup = newValue } }
}
open class CNChangeHistoryDeleteContactEvent: NSObject, @unchecked Sendable {
  open var contactIdentifier: String = ""
}
open class CNChangeHistoryDeleteGroupEvent: NSObject, @unchecked Sendable {
  open var groupIdentifier: String = ""
}
open class CNChangeHistoryDropEverythingEvent: NSObject, @unchecked Sendable {
}
open class CNChangeHistoryEvent: NSObject, @unchecked Sendable {
  open func accept(_ a: any CNChangeHistoryEventVisitor) { _idle() }
}
open class CNChangeHistoryFetchRequest: NSObject, @unchecked Sendable {
  open var additionalContactKeyDescriptors: [any CNKeyDescriptor]? = nil
  open var excludedTransactionAuthors: [String]? = nil
  open var includeGroupChanges: Bool = false
  open var mutableObjects: Bool = false
  open var shouldUnifyResults: Bool = false
  open var startingToken: Data? = nil
}
open class CNChangeHistoryRemoveMemberFromGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _member: CNContact?; open var member: CNContact { get { if let it = _member { return it }; let it: CNContact = CNContact(); _member = it; return it } set { _member = newValue } }
}
open class CNChangeHistoryRemoveSubgroupFromGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _subgroup: CNGroup?; open var subgroup: CNGroup { get { if let it = _subgroup { return it }; let it: CNGroup = CNGroup(); _subgroup = it; return it } set { _subgroup = newValue } }
}
open class CNChangeHistoryUpdateContactEvent: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
}
open class CNChangeHistoryUpdateGroupEvent: NSObject, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
}
public protocol CNChangeHistoryEventVisitor {
  func visit(_ a: CNChangeHistoryAddContactEvent)
  func visit(_ a: CNChangeHistoryUpdateContactEvent)
  func visit(_ a: CNChangeHistoryDeleteContactEvent)
  func visit(_ a: CNChangeHistoryAddGroupEvent)
  func visit(_ a: CNChangeHistoryUpdateGroupEvent)
  func visit(_ a: CNChangeHistoryDeleteGroupEvent)
  func visitAddSubgroup(_ a: CNChangeHistoryAddSubgroupToGroupEvent)
  func visitRemoveSubgroup(_ a: CNChangeHistoryRemoveSubgroupFromGroupEvent)
  func visitAddMember(_ a: CNChangeHistoryAddMemberToGroupEvent)
  func visitRemoveMember(_ a: CNChangeHistoryRemoveMemberFromGroupEvent)
  func visit(_ a: CNChangeHistoryDropEverythingEvent)
}
extension CNChangeHistoryEventVisitor {
  public func visit(_ a: CNChangeHistoryAddContactEvent) {  }
  public func visit(_ a: CNChangeHistoryUpdateContactEvent) {  }
  public func visit(_ a: CNChangeHistoryDeleteContactEvent) {  }
  public func visit(_ a: CNChangeHistoryAddGroupEvent) {  }
  public func visit(_ a: CNChangeHistoryUpdateGroupEvent) {  }
  public func visit(_ a: CNChangeHistoryDeleteGroupEvent) {  }
  public func visitAddSubgroup(_ a: CNChangeHistoryAddSubgroupToGroupEvent) {  }
  public func visitRemoveSubgroup(_ a: CNChangeHistoryRemoveSubgroupFromGroupEvent) {  }
  public func visitAddMember(_ a: CNChangeHistoryAddMemberToGroupEvent) {  }
  public func visitRemoveMember(_ a: CNChangeHistoryRemoveMemberFromGroupEvent) {  }
  public func visit(_ a: CNChangeHistoryDropEverythingEvent) {  }
}
extension CNContactFormatter {
  public func attributedString(from: CNContact, defaultAttributes: [AnyHashable : Any]? = nil) -> NSAttributedString? { _idle(); return nil }
  public static func attributedString(from: CNContact, style: CNContactFormatterStyle, defaultAttributes: [AnyHashable : Any]? = nil) -> NSAttributedString? { _idle(); return nil }
}
extension CNPostalAddressFormatter {
  public func attributedString(from: CNPostalAddress, withDefaultAttributes: [AnyHashable : Any]) -> NSAttributedString { _idle(); return NSAttributedString(string: "") }
  public static func attributedString(from: CNPostalAddress, style: CNPostalAddressFormatterStyle, withDefaultAttributes: [AnyHashable : Any]) -> NSAttributedString { _idle(); return NSAttributedString(string: "") }
}
extension CNContactVCardSerialization {
}
extension CNContactsUserDefaults {
}
extension CNError {
  public static var changeHistoryExpired: CNError.Code { .changeHistoryExpired }
  public static var changeHistoryInvalidAnchor: CNError.Code { .changeHistoryInvalidAnchor }
  public static var changeHistoryInvalidFetchRequest: CNError.Code { .changeHistoryInvalidFetchRequest }
  public static var clientIdentifierCollision: CNError.Code { .clientIdentifierCollision }
  public static var clientIdentifierDoesNotExist: CNError.Code { .clientIdentifierDoesNotExist }
  public static var clientIdentifierInvalid: CNError.Code { .clientIdentifierInvalid }
  public static var containmentCycle: CNError.Code { .containmentCycle }
  public static var containmentScope: CNError.Code { .containmentScope }
  public static var featureDisabledByUser: CNError.Code { .featureDisabledByUser }
  public static var featureNotAvailable: CNError.Code { .featureNotAvailable }
  public static var noAccessableWritableContainers: CNError.Code { .noAccessableWritableContainers }
  public static var parentContainerNotWritable: CNError.Code { .parentContainerNotWritable }
  public static var parentRecordDoesNotExist: CNError.Code { .parentRecordDoesNotExist }
  public static var policyViolation: CNError.Code { .policyViolation }
  public static var recordIdentifierInvalid: CNError.Code { .recordIdentifierInvalid }
  public static var recordNotWritable: CNError.Code { .recordNotWritable }
  public static var unauthorizedKeys: CNError.Code { .unauthorizedKeys }
  public static var vCardSummarizationError: CNError.Code { .vCardSummarizationError }
  public static var validationConfigurationError: CNError.Code { .validationConfigurationError }
  public static var validationMultipleErrors: CNError.Code { .validationMultipleErrors }
  public static var validationTypeMismatch: CNError.Code { .validationTypeMismatch }
}
public let CNInstantMessageAddressUsernameKey: String = "CNInstantMessageAddressUsernameKey"
public let CNInstantMessageAddressServiceKey: String = "CNInstantMessageAddressServiceKey"
public let CNInstantMessageServiceAIM: String = "CNInstantMessageServiceAIM"
public let CNInstantMessageServiceFacebook: String = "CNInstantMessageServiceFacebook"
public let CNInstantMessageServiceGaduGadu: String = "CNInstantMessageServiceGaduGadu"
public let CNInstantMessageServiceGoogleTalk: String = "CNInstantMessageServiceGoogleTalk"
public let CNInstantMessageServiceICQ: String = "CNInstantMessageServiceICQ"
public let CNInstantMessageServiceJabber: String = "CNInstantMessageServiceJabber"
public let CNInstantMessageServiceMSN: String = "CNInstantMessageServiceMSN"
public let CNInstantMessageServiceQQ: String = "CNInstantMessageServiceQQ"
public let CNInstantMessageServiceSkype: String = "CNInstantMessageServiceSkype"
public let CNInstantMessageServiceYahoo: String = "CNInstantMessageServiceYahoo"
public let CNGroupIdentifierKey: String = "CNGroupIdentifierKey"
public let CNGroupNameKey: String = "CNGroupNameKey"
public let CNContainerIdentifierKey: String = "CNContainerIdentifierKey"
public let CNContainerNameKey: String = "CNContainerNameKey"
public let CNContainerTypeKey: String = "CNContainerTypeKey"
public let CNSocialProfileUsernameKey: String = "CNSocialProfileUsernameKey"
public let CNSocialProfileServiceKey: String = "CNSocialProfileServiceKey"
public let CNSocialProfileURLStringKey: String = "CNSocialProfileURLStringKey"
public let CNSocialProfileUserIdentifierKey: String = "CNSocialProfileUserIdentifierKey"
public let CNSocialProfileServiceFacebook: String = "CNSocialProfileServiceFacebook"
public let CNSocialProfileServiceFlickr: String = "CNSocialProfileServiceFlickr"
public let CNSocialProfileServiceGameCenter: String = "CNSocialProfileServiceGameCenter"
public let CNSocialProfileServiceLinkedIn: String = "CNSocialProfileServiceLinkedIn"
public let CNSocialProfileServiceMySpace: String = "CNSocialProfileServiceMySpace"
public let CNSocialProfileServiceSinaWeibo: String = "CNSocialProfileServiceSinaWeibo"
public let CNSocialProfileServiceTencentWeibo: String = "CNSocialProfileServiceTencentWeibo"
public let CNSocialProfileServiceTwitter: String = "CNSocialProfileServiceTwitter"
public let CNSocialProfileServiceYelp: String = "CNSocialProfileServiceYelp"
public let CNLabelContactRelationSpouse: String = "CNLabelContactRelationSpouse"
public let CNLabelContactRelationPartner: String = "CNLabelContactRelationPartner"
public let CNLabelContactRelationDaughter: String = "CNLabelContactRelationDaughter"
public let CNLabelContactRelationSon: String = "CNLabelContactRelationSon"
public let CNLabelContactRelationChild: String = "CNLabelContactRelationChild"
public let CNLabelContactRelationFather: String = "CNLabelContactRelationFather"
public let CNLabelContactRelationMother: String = "CNLabelContactRelationMother"
public let CNLabelContactRelationParent: String = "CNLabelContactRelationParent"
public let CNLabelContactRelationBrother: String = "CNLabelContactRelationBrother"
public let CNLabelContactRelationSister: String = "CNLabelContactRelationSister"
public let CNLabelContactRelationFriend: String = "CNLabelContactRelationFriend"
public let CNLabelContactRelationAssistant: String = "CNLabelContactRelationAssistant"
public let CNLabelContactRelationManager: String = "CNLabelContactRelationManager"
public let CNLabelContactRelationElderBrother: String = "CNLabelContactRelationElderBrother"
public let CNLabelContactRelationElderSibling: String = "CNLabelContactRelationElderSibling"
public let CNLabelContactRelationElderSister: String = "CNLabelContactRelationElderSister"
public let CNLabelContactRelationEldestBrother: String = "CNLabelContactRelationEldestBrother"
public let CNLabelContactRelationEldestSister: String = "CNLabelContactRelationEldestSister"
public let CNLabelContactRelationFemalePartner: String = "CNLabelContactRelationFemalePartner"
public let CNLabelContactRelationHusband: String = "CNLabelContactRelationHusband"
public let CNLabelContactRelationMalePartner: String = "CNLabelContactRelationMalePartner"
public let CNLabelContactRelationSibling: String = "CNLabelContactRelationSibling"
public let CNLabelContactRelationStepbrother: String = "CNLabelContactRelationStepbrother"
public let CNLabelContactRelationStepchild: String = "CNLabelContactRelationStepchild"
public let CNLabelContactRelationStepdaughter: String = "CNLabelContactRelationStepdaughter"
public let CNLabelContactRelationStepfather: String = "CNLabelContactRelationStepfather"
public let CNLabelContactRelationStepmother: String = "CNLabelContactRelationStepmother"
public let CNLabelContactRelationStepparent: String = "CNLabelContactRelationStepparent"
public let CNLabelContactRelationStepsister: String = "CNLabelContactRelationStepsister"
public let CNLabelContactRelationStepson: String = "CNLabelContactRelationStepson"
public let CNLabelContactRelationWife: String = "CNLabelContactRelationWife"
public let CNLabelContactRelationYoungerBrother: String = "CNLabelContactRelationYoungerBrother"
public let CNLabelContactRelationYoungerSibling: String = "CNLabelContactRelationYoungerSibling"
public let CNLabelContactRelationYoungerSister: String = "CNLabelContactRelationYoungerSister"
public let CNLabelContactRelationYoungestBrother: String = "CNLabelContactRelationYoungestBrother"
public let CNLabelContactRelationYoungestSister: String = "CNLabelContactRelationYoungestSister"
public let CNLabelContactRelationBoyfriend: String = "CNLabelContactRelationBoyfriend"
public let CNLabelContactRelationColleague: String = "CNLabelContactRelationColleague"
public let CNLabelContactRelationFemaleFriend: String = "CNLabelContactRelationFemaleFriend"
public let CNLabelContactRelationGirlfriend: String = "CNLabelContactRelationGirlfriend"
public let CNLabelContactRelationGirlfriendOrBoyfriend: String = "CNLabelContactRelationGirlfriendOrBoyfriend"
public let CNLabelContactRelationMaleFriend: String = "CNLabelContactRelationMaleFriend"
public let CNLabelContactRelationTeacher: String = "CNLabelContactRelationTeacher"
public let CNLabelContactRelationBrotherInLaw: String = "CNLabelContactRelationBrotherInLaw"
public let CNLabelContactRelationBrotherInLawElderSistersHusband: String = "CNLabelContactRelationBrotherInLawElderSistersHusband"
public let CNLabelContactRelationBrotherInLawHusbandsBrother: String = "CNLabelContactRelationBrotherInLawHusbandsBrother"
public let CNLabelContactRelationBrotherInLawHusbandsSistersHusband: String = "CNLabelContactRelationBrotherInLawHusbandsSistersHusband"
public let CNLabelContactRelationBrotherInLawSistersHusband: String = "CNLabelContactRelationBrotherInLawSistersHusband"
public let CNLabelContactRelationBrotherInLawSpousesBrother: String = "CNLabelContactRelationBrotherInLawSpousesBrother"
public let CNLabelContactRelationBrotherInLawWifesBrother: String = "CNLabelContactRelationBrotherInLawWifesBrother"
public let CNLabelContactRelationBrotherInLawWifesSistersHusband: String = "CNLabelContactRelationBrotherInLawWifesSistersHusband"
public let CNLabelContactRelationBrotherInLawYoungerSistersHusband: String = "CNLabelContactRelationBrotherInLawYoungerSistersHusband"
public let CNLabelContactRelationChildInLaw: String = "CNLabelContactRelationChildInLaw"
public let CNLabelContactRelationCoBrotherInLaw: String = "CNLabelContactRelationCoBrotherInLaw"
public let CNLabelContactRelationCoFatherInLaw: String = "CNLabelContactRelationCoFatherInLaw"
public let CNLabelContactRelationCoMotherInLaw: String = "CNLabelContactRelationCoMotherInLaw"
public let CNLabelContactRelationCoParentInLaw: String = "CNLabelContactRelationCoParentInLaw"
public let CNLabelContactRelationCoSiblingInLaw: String = "CNLabelContactRelationCoSiblingInLaw"
public let CNLabelContactRelationCoSisterInLaw: String = "CNLabelContactRelationCoSisterInLaw"
public let CNLabelContactRelationElderBrotherInLaw: String = "CNLabelContactRelationElderBrotherInLaw"
public let CNLabelContactRelationElderSiblingInLaw: String = "CNLabelContactRelationElderSiblingInLaw"
public let CNLabelContactRelationElderSisterInLaw: String = "CNLabelContactRelationElderSisterInLaw"
public let CNLabelContactRelationFatherInLaw: String = "CNLabelContactRelationFatherInLaw"
public let CNLabelContactRelationFatherInLawHusbandsFather: String = "CNLabelContactRelationFatherInLawHusbandsFather"
public let CNLabelContactRelationFatherInLawOrStepfather: String = "CNLabelContactRelationFatherInLawOrStepfather"
public let CNLabelContactRelationFatherInLawWifesFather: String = "CNLabelContactRelationFatherInLawWifesFather"
public let CNLabelContactRelationMotherInLaw: String = "CNLabelContactRelationMotherInLaw"
public let CNLabelContactRelationMotherInLawHusbandsMother: String = "CNLabelContactRelationMotherInLawHusbandsMother"
public let CNLabelContactRelationMotherInLawOrStepmother: String = "CNLabelContactRelationMotherInLawOrStepmother"
public let CNLabelContactRelationMotherInLawWifesMother: String = "CNLabelContactRelationMotherInLawWifesMother"
public let CNLabelContactRelationParentInLaw: String = "CNLabelContactRelationParentInLaw"
public let CNLabelContactRelationSiblingInLaw: String = "CNLabelContactRelationSiblingInLaw"
public let CNLabelContactRelationSisterInLaw: String = "CNLabelContactRelationSisterInLaw"
public let CNLabelContactRelationSisterInLawBrothersWife: String = "CNLabelContactRelationSisterInLawBrothersWife"
public let CNLabelContactRelationSisterInLawElderBrothersWife: String = "CNLabelContactRelationSisterInLawElderBrothersWife"
public let CNLabelContactRelationSisterInLawHusbandsBrothersWife: String = "CNLabelContactRelationSisterInLawHusbandsBrothersWife"
public let CNLabelContactRelationSisterInLawHusbandsSister: String = "CNLabelContactRelationSisterInLawHusbandsSister"
public let CNLabelContactRelationSisterInLawSpousesSister: String = "CNLabelContactRelationSisterInLawSpousesSister"
public let CNLabelContactRelationSisterInLawWifesBrothersWife: String = "CNLabelContactRelationSisterInLawWifesBrothersWife"
public let CNLabelContactRelationSisterInLawWifesSister: String = "CNLabelContactRelationSisterInLawWifesSister"
public let CNLabelContactRelationSisterInLawYoungerBrothersWife: String = "CNLabelContactRelationSisterInLawYoungerBrothersWife"
public let CNLabelContactRelationYoungerBrotherInLaw: String = "CNLabelContactRelationYoungerBrotherInLaw"
public let CNLabelContactRelationYoungerSiblingInLaw: String = "CNLabelContactRelationYoungerSiblingInLaw"
public let CNLabelContactRelationYoungerSisterInLaw: String = "CNLabelContactRelationYoungerSisterInLaw"
public let CNLabelContactRelationAunt: String = "CNLabelContactRelationAunt"
public let CNLabelContactRelationAuntFathersBrothersWife: String = "CNLabelContactRelationAuntFathersBrothersWife"
public let CNLabelContactRelationAuntFathersElderBrothersWife: String = "CNLabelContactRelationAuntFathersElderBrothersWife"
public let CNLabelContactRelationAuntFathersElderSister: String = "CNLabelContactRelationAuntFathersElderSister"
public let CNLabelContactRelationAuntFathersSister: String = "CNLabelContactRelationAuntFathersSister"
public let CNLabelContactRelationAuntFathersYoungerBrothersWife: String = "CNLabelContactRelationAuntFathersYoungerBrothersWife"
public let CNLabelContactRelationAuntFathersYoungerSister: String = "CNLabelContactRelationAuntFathersYoungerSister"
public let CNLabelContactRelationAuntMothersBrothersWife: String = "CNLabelContactRelationAuntMothersBrothersWife"
public let CNLabelContactRelationAuntMothersElderSister: String = "CNLabelContactRelationAuntMothersElderSister"
public let CNLabelContactRelationAuntMothersSister: String = "CNLabelContactRelationAuntMothersSister"
public let CNLabelContactRelationAuntMothersYoungerSister: String = "CNLabelContactRelationAuntMothersYoungerSister"
public let CNLabelContactRelationAuntParentsElderSister: String = "CNLabelContactRelationAuntParentsElderSister"
public let CNLabelContactRelationAuntParentsSister: String = "CNLabelContactRelationAuntParentsSister"
public let CNLabelContactRelationAuntParentsYoungerSister: String = "CNLabelContactRelationAuntParentsYoungerSister"
public let CNLabelContactRelationCousin: String = "CNLabelContactRelationCousin"
public let CNLabelContactRelationCousinFathersBrothersDaughter: String = "CNLabelContactRelationCousinFathersBrothersDaughter"
public let CNLabelContactRelationCousinFathersBrothersSon: String = "CNLabelContactRelationCousinFathersBrothersSon"
public let CNLabelContactRelationCousinFathersSistersDaughter: String = "CNLabelContactRelationCousinFathersSistersDaughter"
public let CNLabelContactRelationCousinFathersSistersSon: String = "CNLabelContactRelationCousinFathersSistersSon"
public let CNLabelContactRelationCousinGrandparentsSiblingsChild: String = "CNLabelContactRelationCousinGrandparentsSiblingsChild"
public let CNLabelContactRelationCousinGrandparentsSiblingsDaughter: String = "CNLabelContactRelationCousinGrandparentsSiblingsDaughter"
public let CNLabelContactRelationCousinGrandparentsSiblingsSon: String = "CNLabelContactRelationCousinGrandparentsSiblingsSon"
public let CNLabelContactRelationCousinMothersBrothersDaughter: String = "CNLabelContactRelationCousinMothersBrothersDaughter"
public let CNLabelContactRelationCousinMothersBrothersSon: String = "CNLabelContactRelationCousinMothersBrothersSon"
public let CNLabelContactRelationCousinMothersSistersDaughter: String = "CNLabelContactRelationCousinMothersSistersDaughter"
public let CNLabelContactRelationCousinMothersSistersSon: String = "CNLabelContactRelationCousinMothersSistersSon"
public let CNLabelContactRelationCousinOrSiblingsChild: String = "CNLabelContactRelationCousinOrSiblingsChild"
public let CNLabelContactRelationCousinParentsSiblingsChild: String = "CNLabelContactRelationCousinParentsSiblingsChild"
public let CNLabelContactRelationCousinParentsSiblingsDaughter: String = "CNLabelContactRelationCousinParentsSiblingsDaughter"
public let CNLabelContactRelationCousinParentsSiblingsSon: String = "CNLabelContactRelationCousinParentsSiblingsSon"
public let CNLabelContactRelationDaughterInLaw: String = "CNLabelContactRelationDaughterInLaw"
public let CNLabelContactRelationDaughterInLawOrSisterInLaw: String = "CNLabelContactRelationDaughterInLawOrSisterInLaw"
public let CNLabelContactRelationDaughterInLawOrStepdaughter: String = "CNLabelContactRelationDaughterInLawOrStepdaughter"
public let CNLabelContactRelationElderCousin: String = "CNLabelContactRelationElderCousin"
public let CNLabelContactRelationElderCousinFathersBrothersDaughter: String = "CNLabelContactRelationElderCousinFathersBrothersDaughter"
public let CNLabelContactRelationElderCousinFathersBrothersSon: String = "CNLabelContactRelationElderCousinFathersBrothersSon"
public let CNLabelContactRelationElderCousinFathersSistersDaughter: String = "CNLabelContactRelationElderCousinFathersSistersDaughter"
public let CNLabelContactRelationElderCousinFathersSistersSon: String = "CNLabelContactRelationElderCousinFathersSistersSon"
public let CNLabelContactRelationElderCousinMothersBrothersDaughter: String = "CNLabelContactRelationElderCousinMothersBrothersDaughter"
public let CNLabelContactRelationElderCousinMothersBrothersSon: String = "CNLabelContactRelationElderCousinMothersBrothersSon"
public let CNLabelContactRelationElderCousinMothersSiblingsDaughterOrFathersSistersDaughter: String = "CNLabelContactRelationElderCousinMothersSiblingsDaughterOrFathersSistersDaughter"
public let CNLabelContactRelationElderCousinMothersSiblingsSonOrFathersSistersSon: String = "CNLabelContactRelationElderCousinMothersSiblingsSonOrFathersSistersSon"
public let CNLabelContactRelationElderCousinMothersSistersDaughter: String = "CNLabelContactRelationElderCousinMothersSistersDaughter"
public let CNLabelContactRelationElderCousinMothersSistersSon: String = "CNLabelContactRelationElderCousinMothersSistersSon"
public let CNLabelContactRelationElderCousinParentsSiblingsDaughter: String = "CNLabelContactRelationElderCousinParentsSiblingsDaughter"
public let CNLabelContactRelationElderCousinParentsSiblingsSon: String = "CNLabelContactRelationElderCousinParentsSiblingsSon"
public let CNLabelContactRelationFemaleCousin: String = "CNLabelContactRelationFemaleCousin"
public let CNLabelContactRelationGrandaunt: String = "CNLabelContactRelationGrandaunt"
public let CNLabelContactRelationGrandchild: String = "CNLabelContactRelationGrandchild"
public let CNLabelContactRelationGrandchildOrSiblingsChild: String = "CNLabelContactRelationGrandchildOrSiblingsChild"
public let CNLabelContactRelationGranddaughter: String = "CNLabelContactRelationGranddaughter"
public let CNLabelContactRelationGranddaughterDaughtersDaughter: String = "CNLabelContactRelationGranddaughterDaughtersDaughter"
public let CNLabelContactRelationGranddaughterSonsDaughter: String = "CNLabelContactRelationGranddaughterSonsDaughter"
public let CNLabelContactRelationGranddaughterOrNiece: String = "CNLabelContactRelationGranddaughterOrNiece"
public let CNLabelContactRelationGrandfather: String = "CNLabelContactRelationGrandfather"
public let CNLabelContactRelationGrandfatherFathersFather: String = "CNLabelContactRelationGrandfatherFathersFather"
public let CNLabelContactRelationGrandfatherMothersFather: String = "CNLabelContactRelationGrandfatherMothersFather"
public let CNLabelContactRelationGrandmother: String = "CNLabelContactRelationGrandmother"
public let CNLabelContactRelationGrandmotherFathersMother: String = "CNLabelContactRelationGrandmotherFathersMother"
public let CNLabelContactRelationGrandmotherMothersMother: String = "CNLabelContactRelationGrandmotherMothersMother"
public let CNLabelContactRelationGrandnephew: String = "CNLabelContactRelationGrandnephew"
public let CNLabelContactRelationGrandnephewBrothersGrandson: String = "CNLabelContactRelationGrandnephewBrothersGrandson"
public let CNLabelContactRelationGrandnephewSistersGrandson: String = "CNLabelContactRelationGrandnephewSistersGrandson"
public let CNLabelContactRelationGrandniece: String = "CNLabelContactRelationGrandniece"
public let CNLabelContactRelationGrandnieceBrothersGranddaughter: String = "CNLabelContactRelationGrandnieceBrothersGranddaughter"
public let CNLabelContactRelationGrandnieceSistersGranddaughter: String = "CNLabelContactRelationGrandnieceSistersGranddaughter"
public let CNLabelContactRelationGrandparent: String = "CNLabelContactRelationGrandparent"
public let CNLabelContactRelationGrandson: String = "CNLabelContactRelationGrandson"
public let CNLabelContactRelationGrandsonDaughtersSon: String = "CNLabelContactRelationGrandsonDaughtersSon"
public let CNLabelContactRelationGrandsonSonsSon: String = "CNLabelContactRelationGrandsonSonsSon"
public let CNLabelContactRelationGrandsonOrNephew: String = "CNLabelContactRelationGrandsonOrNephew"
public let CNLabelContactRelationGranduncle: String = "CNLabelContactRelationGranduncle"
public let CNLabelContactRelationGreatGrandchild: String = "CNLabelContactRelationGreatGrandchild"
public let CNLabelContactRelationGreatGrandchildOrSiblingsGrandchild: String = "CNLabelContactRelationGreatGrandchildOrSiblingsGrandchild"
public let CNLabelContactRelationGreatGranddaughter: String = "CNLabelContactRelationGreatGranddaughter"
public let CNLabelContactRelationGreatGrandfather: String = "CNLabelContactRelationGreatGrandfather"
public let CNLabelContactRelationGreatGrandmother: String = "CNLabelContactRelationGreatGrandmother"
public let CNLabelContactRelationGreatGrandparent: String = "CNLabelContactRelationGreatGrandparent"
public let CNLabelContactRelationGreatGrandson: String = "CNLabelContactRelationGreatGrandson"
public let CNLabelContactRelationMaleCousin: String = "CNLabelContactRelationMaleCousin"
public let CNLabelContactRelationNephew: String = "CNLabelContactRelationNephew"
public let CNLabelContactRelationNephewBrothersSon: String = "CNLabelContactRelationNephewBrothersSon"
public let CNLabelContactRelationNephewBrothersSonOrHusbandsSiblingsSon: String = "CNLabelContactRelationNephewBrothersSonOrHusbandsSiblingsSon"
public let CNLabelContactRelationNephewOrCousin: String = "CNLabelContactRelationNephewOrCousin"
public let CNLabelContactRelationNephewSistersSon: String = "CNLabelContactRelationNephewSistersSon"
public let CNLabelContactRelationNephewSistersSonOrWifesSiblingsSon: String = "CNLabelContactRelationNephewSistersSonOrWifesSiblingsSon"
public let CNLabelContactRelationNiece: String = "CNLabelContactRelationNiece"
public let CNLabelContactRelationNieceBrothersDaughter: String = "CNLabelContactRelationNieceBrothersDaughter"
public let CNLabelContactRelationNieceBrothersDaughterOrHusbandsSiblingsDaughter: String = "CNLabelContactRelationNieceBrothersDaughterOrHusbandsSiblingsDaughter"
public let CNLabelContactRelationNieceOrCousin: String = "CNLabelContactRelationNieceOrCousin"
public let CNLabelContactRelationNieceSistersDaughter: String = "CNLabelContactRelationNieceSistersDaughter"
public let CNLabelContactRelationNieceSistersDaughterOrWifesSiblingsDaughter: String = "CNLabelContactRelationNieceSistersDaughterOrWifesSiblingsDaughter"
public let CNLabelContactRelationParentsElderSibling: String = "CNLabelContactRelationParentsElderSibling"
public let CNLabelContactRelationParentsSibling: String = "CNLabelContactRelationParentsSibling"
public let CNLabelContactRelationParentsSiblingFathersElderSibling: String = "CNLabelContactRelationParentsSiblingFathersElderSibling"
public let CNLabelContactRelationParentsSiblingFathersSibling: String = "CNLabelContactRelationParentsSiblingFathersSibling"
public let CNLabelContactRelationParentsSiblingFathersYoungerSibling: String = "CNLabelContactRelationParentsSiblingFathersYoungerSibling"
public let CNLabelContactRelationParentsSiblingMothersElderSibling: String = "CNLabelContactRelationParentsSiblingMothersElderSibling"
public let CNLabelContactRelationParentsSiblingMothersSibling: String = "CNLabelContactRelationParentsSiblingMothersSibling"
public let CNLabelContactRelationParentsSiblingMothersYoungerSibling: String = "CNLabelContactRelationParentsSiblingMothersYoungerSibling"
public let CNLabelContactRelationParentsYoungerSibling: String = "CNLabelContactRelationParentsYoungerSibling"
public let CNLabelContactRelationSiblingsChild: String = "CNLabelContactRelationSiblingsChild"
public let CNLabelContactRelationSonInLaw: String = "CNLabelContactRelationSonInLaw"
public let CNLabelContactRelationSonInLawOrBrotherInLaw: String = "CNLabelContactRelationSonInLawOrBrotherInLaw"
public let CNLabelContactRelationSonInLawOrStepson: String = "CNLabelContactRelationSonInLawOrStepson"
public let CNLabelContactRelationUncle: String = "CNLabelContactRelationUncle"
public let CNLabelContactRelationUncleFathersBrother: String = "CNLabelContactRelationUncleFathersBrother"
public let CNLabelContactRelationUncleFathersElderBrother: String = "CNLabelContactRelationUncleFathersElderBrother"
public let CNLabelContactRelationUncleFathersElderSistersHusband: String = "CNLabelContactRelationUncleFathersElderSistersHusband"
public let CNLabelContactRelationUncleFathersSistersHusband: String = "CNLabelContactRelationUncleFathersSistersHusband"
public let CNLabelContactRelationUncleFathersYoungerBrother: String = "CNLabelContactRelationUncleFathersYoungerBrother"
public let CNLabelContactRelationUncleFathersYoungerSistersHusband: String = "CNLabelContactRelationUncleFathersYoungerSistersHusband"
public let CNLabelContactRelationUncleMothersBrother: String = "CNLabelContactRelationUncleMothersBrother"
public let CNLabelContactRelationUncleMothersElderBrother: String = "CNLabelContactRelationUncleMothersElderBrother"
public let CNLabelContactRelationUncleMothersSistersHusband: String = "CNLabelContactRelationUncleMothersSistersHusband"
public let CNLabelContactRelationUncleMothersYoungerBrother: String = "CNLabelContactRelationUncleMothersYoungerBrother"
public let CNLabelContactRelationUncleParentsBrother: String = "CNLabelContactRelationUncleParentsBrother"
public let CNLabelContactRelationUncleParentsElderBrother: String = "CNLabelContactRelationUncleParentsElderBrother"
public let CNLabelContactRelationUncleParentsYoungerBrother: String = "CNLabelContactRelationUncleParentsYoungerBrother"
public let CNLabelContactRelationYoungerCousin: String = "CNLabelContactRelationYoungerCousin"
public let CNLabelContactRelationYoungerCousinFathersBrothersDaughter: String = "CNLabelContactRelationYoungerCousinFathersBrothersDaughter"
public let CNLabelContactRelationYoungerCousinFathersBrothersSon: String = "CNLabelContactRelationYoungerCousinFathersBrothersSon"
public let CNLabelContactRelationYoungerCousinFathersSistersDaughter: String = "CNLabelContactRelationYoungerCousinFathersSistersDaughter"
public let CNLabelContactRelationYoungerCousinFathersSistersSon: String = "CNLabelContactRelationYoungerCousinFathersSistersSon"
public let CNLabelContactRelationYoungerCousinMothersBrothersDaughter: String = "CNLabelContactRelationYoungerCousinMothersBrothersDaughter"
public let CNLabelContactRelationYoungerCousinMothersBrothersSon: String = "CNLabelContactRelationYoungerCousinMothersBrothersSon"
public let CNLabelContactRelationYoungerCousinMothersSiblingsDaughterOrFathersSistersDaughter: String = "CNLabelContactRelationYoungerCousinMothersSiblingsDaughterOrFathersSistersDaughter"
public let CNLabelContactRelationYoungerCousinMothersSiblingsSonOrFathersSistersSon: String = "CNLabelContactRelationYoungerCousinMothersSiblingsSonOrFathersSistersSon"
public let CNLabelContactRelationYoungerCousinMothersSistersDaughter: String = "CNLabelContactRelationYoungerCousinMothersSistersDaughter"
public let CNLabelContactRelationYoungerCousinMothersSistersSon: String = "CNLabelContactRelationYoungerCousinMothersSistersSon"
public let CNLabelContactRelationYoungerCousinParentsSiblingsDaughter: String = "CNLabelContactRelationYoungerCousinParentsSiblingsDaughter"
public let CNLabelContactRelationYoungerCousinParentsSiblingsSon: String = "CNLabelContactRelationYoungerCousinParentsSiblingsSon"
public let CNContactPropertyNotFetchedExceptionName: String = "CNContactPropertyNotFetchedExceptionName"
public let CNPostalAddressPropertyAttribute: String = "CNPostalAddressPropertyAttribute"
public let CNPostalAddressLocalizedPropertyNameAttribute: String = "CNPostalAddressLocalizedPropertyNameAttribute"
public let CNErrorUserInfoValidationErrorsKey: String = "CNErrorUserInfoValidationErrorsKey"
public let CNErrorUserInfoKeyPathsKey: String = "CNErrorUserInfoKeyPathsKey"
