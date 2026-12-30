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
open class CNMutableGroup: CNGroup, @unchecked Sendable {
  open override var name: String { get { super.name } set { super.name = newValue } }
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
open class CNContactProperty: NSObject, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
  open var key: String = ""
  open var value: Any? = nil
  open var label: String? = nil
  open var identifier: String? = nil
}
open class CNFetchResult: NSObject, @unchecked Sendable {
  open var currentHistoryToken: Data = Data()
}
extension CNSaveRequest {
  public func addMember(_ a: CNContact, to: CNGroup) { _idle() }
  public func removeMember(_ a: CNContact, from: CNGroup) { _idle() }
  public func addSubgroup(_ a: CNGroup, to: CNGroup) { _idle() }
  public func removeSubgroup(_ a: CNGroup, from: CNGroup) { _idle() }
}
open class CNChangeHistoryAddContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
  open var containerIdentifier: String? = nil
}
open class CNChangeHistoryAddGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  open var containerIdentifier: String = ""
}
open class CNChangeHistoryAddMemberToGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _member: CNContact?; open var member: CNContact { get { if let it = _member { return it }; let it: CNContact = CNContact(); _member = it; return it } set { _member = newValue } }
}
open class CNChangeHistoryAddSubgroupToGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _subgroup: CNGroup?; open var subgroup: CNGroup { get { if let it = _subgroup { return it }; let it: CNGroup = CNGroup(); _subgroup = it; return it } set { _subgroup = newValue } }
}
open class CNChangeHistoryDeleteContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
  open var contactIdentifier: String = ""
}
open class CNChangeHistoryDeleteGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  open var groupIdentifier: String = ""
}
open class CNChangeHistoryDropEverythingEvent: CNChangeHistoryEvent, @unchecked Sendable {
}
open class CNChangeHistoryEvent: NSObject, @unchecked Sendable {
  open func accept(_ a: any CNChangeHistoryEventVisitor) { _idle() }
}
open class CNChangeHistoryFetchRequest: CNFetchRequest, @unchecked Sendable {
  open var additionalContactKeyDescriptors: [any CNKeyDescriptor]? = nil
  open var excludedTransactionAuthors: [String]? = nil
  open var includeGroupChanges: Bool = false
  open var mutableObjects: Bool = false
  open var shouldUnifyResults: Bool = false
  open var startingToken: Data? = nil
}
open class CNChangeHistoryRemoveMemberFromGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _member: CNContact?; open var member: CNContact { get { if let it = _member { return it }; let it: CNContact = CNContact(); _member = it; return it } set { _member = newValue } }
}
open class CNChangeHistoryRemoveSubgroupFromGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
  private var _subgroup: CNGroup?; open var subgroup: CNGroup { get { if let it = _subgroup { return it }; let it: CNGroup = CNGroup(); _subgroup = it; return it } set { _subgroup = newValue } }
}
open class CNChangeHistoryUpdateContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _contact: CNContact?; open var contact: CNContact { get { if let it = _contact { return it }; let it: CNContact = CNContact(); _contact = it; return it } set { _contact = newValue } }
}
open class CNChangeHistoryUpdateGroupEvent: CNChangeHistoryEvent, @unchecked Sendable {
  private var _group: CNGroup?; open var group: CNGroup { get { if let it = _group { return it }; let it: CNGroup = CNGroup(); _group = it; return it } set { _group = newValue } }
}
public protocol CNChangeHistoryEventVisitor: NSObjectProtocol {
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
extension CNPostalAddressFormatter {
  public func attributedString(from: CNPostalAddress, withDefaultAttributes: [AnyHashable : Any]) -> NSAttributedString { _idle(); return NSAttributedString(string: "") }
  public static func attributedString(from: CNPostalAddress, style: CNPostalAddressFormatterStyle, withDefaultAttributes: [AnyHashable : Any]) -> NSAttributedString { _idle(); return NSAttributedString(string: "") }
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
public let CNInstantMessageAddressUsernameKey: String = "username"
public let CNInstantMessageAddressServiceKey: String = "service"
public let CNInstantMessageServiceAIM: String = "AIM"
public let CNInstantMessageServiceFacebook: String = "Facebook"
public let CNInstantMessageServiceGaduGadu: String = "GaduGadu"
public let CNInstantMessageServiceGoogleTalk: String = "GoogleTalk"
public let CNInstantMessageServiceICQ: String = "ICQ"
public let CNInstantMessageServiceJabber: String = "Jabber"
public let CNInstantMessageServiceMSN: String = "MSN"
public let CNInstantMessageServiceQQ: String = "QQ"
public let CNInstantMessageServiceSkype: String = "Skype"
public let CNInstantMessageServiceYahoo: String = "Yahoo"
public let CNGroupIdentifierKey: String = "identifier"
public let CNGroupNameKey: String = "name"
public let CNContainerIdentifierKey: String = "identifier"
public let CNContainerNameKey: String = "name"
public let CNContainerTypeKey: String = "type"
public let CNSocialProfileUsernameKey: String = "username"
public let CNSocialProfileServiceKey: String = "service"
public let CNSocialProfileURLStringKey: String = "urlString"
public let CNSocialProfileUserIdentifierKey: String = "userIdentifier"
public let CNSocialProfileServiceFacebook: String = "Facebook"
public let CNSocialProfileServiceFlickr: String = "Flickr"
public let CNSocialProfileServiceGameCenter: String = "Game Center"
public let CNSocialProfileServiceLinkedIn: String = "LinkedIn"
public let CNSocialProfileServiceMySpace: String = "MySpace"
public let CNSocialProfileServiceSinaWeibo: String = "SinaWeibo"
public let CNSocialProfileServiceTencentWeibo: String = "TencentWeibo"
public let CNSocialProfileServiceTwitter: String = "Twitter"
public let CNSocialProfileServiceYelp: String = "Yelp"
public let CNLabelContactRelationSpouse: String = "_$!<Spouse>!$_"
public let CNLabelContactRelationPartner: String = "_$!<Partner>!$_"
public let CNLabelContactRelationDaughter: String = "_$!<Daughter>!$_"
public let CNLabelContactRelationSon: String = "_$!<Son>!$_"
public let CNLabelContactRelationChild: String = "_$!<Child>!$_"
public let CNLabelContactRelationFather: String = "_$!<Father>!$_"
public let CNLabelContactRelationMother: String = "_$!<Mother>!$_"
public let CNLabelContactRelationParent: String = "_$!<Parent>!$_"
public let CNLabelContactRelationBrother: String = "_$!<Brother>!$_"
public let CNLabelContactRelationSister: String = "_$!<Sister>!$_"
public let CNLabelContactRelationFriend: String = "_$!<Friend>!$_"
public let CNLabelContactRelationAssistant: String = "_$!<Assistant>!$_"
public let CNLabelContactRelationManager: String = "_$!<Manager>!$_"
public let CNLabelContactRelationElderBrother: String = "_$!<ElderBrother>!$_"
public let CNLabelContactRelationElderSibling: String = "_$!<ElderSibling>!$_"
public let CNLabelContactRelationElderSister: String = "_$!<ElderSister>!$_"
public let CNLabelContactRelationEldestBrother: String = "_$!<EldestBrother>!$_"
public let CNLabelContactRelationEldestSister: String = "_$!<EldestSister>!$_"
public let CNLabelContactRelationFemalePartner: String = "_$!<FemalePartner>!$_"
public let CNLabelContactRelationHusband: String = "_$!<Husband>!$_"
public let CNLabelContactRelationMalePartner: String = "_$!<MalePartner>!$_"
public let CNLabelContactRelationSibling: String = "_$!<Sibling>!$_"
public let CNLabelContactRelationStepbrother: String = "_$!<Stepbrother>!$_"
public let CNLabelContactRelationStepchild: String = "_$!<Stepchild>!$_"
public let CNLabelContactRelationStepdaughter: String = "_$!<Stepdaughter>!$_"
public let CNLabelContactRelationStepfather: String = "_$!<Stepfather>!$_"
public let CNLabelContactRelationStepmother: String = "_$!<Stepmother>!$_"
public let CNLabelContactRelationStepparent: String = "_$!<Stepparent>!$_"
public let CNLabelContactRelationStepsister: String = "_$!<Stepsister>!$_"
public let CNLabelContactRelationStepson: String = "_$!<Stepson>!$_"
public let CNLabelContactRelationWife: String = "_$!<Wife>!$_"
public let CNLabelContactRelationYoungerBrother: String = "_$!<YoungerBrother>!$_"
public let CNLabelContactRelationYoungerSibling: String = "_$!<YoungerSibling>!$_"
public let CNLabelContactRelationYoungerSister: String = "_$!<YoungerSister>!$_"
public let CNLabelContactRelationYoungestBrother: String = "_$!<YoungestBrother>!$_"
public let CNLabelContactRelationYoungestSister: String = "_$!<YoungestSister>!$_"
public let CNLabelContactRelationBoyfriend: String = "_$!<Boyfriend>!$_"
public let CNLabelContactRelationColleague: String = "_$!<Colleague>!$_"
public let CNLabelContactRelationFemaleFriend: String = "_$!<FemaleFriend>!$_"
public let CNLabelContactRelationGirlfriend: String = "_$!<Girlfriend>!$_"
public let CNLabelContactRelationGirlfriendOrBoyfriend: String = "_$!<GirlfriendOrBoyfriend>!$_"
public let CNLabelContactRelationMaleFriend: String = "_$!<MaleFriend>!$_"
public let CNLabelContactRelationTeacher: String = "_$!<Teacher>!$_"
public let CNLabelContactRelationBrotherInLaw: String = "_$!<BrotherInLaw>!$_"
public let CNLabelContactRelationBrotherInLawElderSistersHusband: String = "_$!<BrotherInLawElderSistersHusband>!$_"
public let CNLabelContactRelationBrotherInLawHusbandsBrother: String = "_$!<BrotherInLawHusbandsBrother>!$_"
public let CNLabelContactRelationBrotherInLawHusbandsSistersHusband: String = "_$!<BrotherInLawHusbandsSistersHusband>!$_"
public let CNLabelContactRelationBrotherInLawSistersHusband: String = "_$!<BrotherInLawSistersHusband>!$_"
public let CNLabelContactRelationBrotherInLawSpousesBrother: String = "_$!<BrotherInLawSpousesBrother>!$_"
public let CNLabelContactRelationBrotherInLawWifesBrother: String = "_$!<BrotherInLawWifesBrother>!$_"
public let CNLabelContactRelationBrotherInLawWifesSistersHusband: String = "_$!<BrotherInLawWifesSistersHusband>!$_"
public let CNLabelContactRelationBrotherInLawYoungerSistersHusband: String = "_$!<BrotherInLawYoungerSistersHusband>!$_"
public let CNLabelContactRelationChildInLaw: String = "_$!<ChildInLaw>!$_"
public let CNLabelContactRelationCoBrotherInLaw: String = "_$!<CoBrotherInLaw>!$_"
public let CNLabelContactRelationCoFatherInLaw: String = "_$!<CoFatherInLaw>!$_"
public let CNLabelContactRelationCoMotherInLaw: String = "_$!<CoMotherInLaw>!$_"
public let CNLabelContactRelationCoParentInLaw: String = "_$!<CoParentInLaw>!$_"
public let CNLabelContactRelationCoSiblingInLaw: String = "_$!<CoSiblingInLaw>!$_"
public let CNLabelContactRelationCoSisterInLaw: String = "_$!<CoSisterInLaw>!$_"
public let CNLabelContactRelationElderBrotherInLaw: String = "_$!<ElderBrotherInLaw>!$_"
public let CNLabelContactRelationElderSiblingInLaw: String = "_$!<ElderSiblingInLaw>!$_"
public let CNLabelContactRelationElderSisterInLaw: String = "_$!<ElderSisterInLaw>!$_"
public let CNLabelContactRelationFatherInLaw: String = "_$!<FatherInLaw>!$_"
public let CNLabelContactRelationFatherInLawHusbandsFather: String = "_$!<FatherInLawHusbandsFather>!$_"
public let CNLabelContactRelationFatherInLawOrStepfather: String = "_$!<FatherInLawOrStepfather>!$_"
public let CNLabelContactRelationFatherInLawWifesFather: String = "_$!<FatherInLawWifesFather>!$_"
public let CNLabelContactRelationMotherInLaw: String = "_$!<MotherInLaw>!$_"
public let CNLabelContactRelationMotherInLawHusbandsMother: String = "_$!<MotherInLawHusbandsMother>!$_"
public let CNLabelContactRelationMotherInLawOrStepmother: String = "_$!<MotherInLawOrStepmother>!$_"
public let CNLabelContactRelationMotherInLawWifesMother: String = "_$!<MotherInLawWifesMother>!$_"
public let CNLabelContactRelationParentInLaw: String = "_$!<ParentInLaw>!$_"
public let CNLabelContactRelationSiblingInLaw: String = "_$!<SiblingInLaw>!$_"
public let CNLabelContactRelationSisterInLaw: String = "_$!<SisterInLaw>!$_"
public let CNLabelContactRelationSisterInLawBrothersWife: String = "_$!<SisterInLawBrothersWife>!$_"
public let CNLabelContactRelationSisterInLawElderBrothersWife: String = "_$!<SisterInLawElderBrothersWife>!$_"
public let CNLabelContactRelationSisterInLawHusbandsBrothersWife: String = "_$!<SisterInLawHusbandsBrothersWife>!$_"
public let CNLabelContactRelationSisterInLawHusbandsSister: String = "_$!<SisterInLawHusbandsSister>!$_"
public let CNLabelContactRelationSisterInLawSpousesSister: String = "_$!<SisterInLawSpousesSister>!$_"
public let CNLabelContactRelationSisterInLawWifesBrothersWife: String = "_$!<SisterInLawWifesBrothersWife>!$_"
public let CNLabelContactRelationSisterInLawWifesSister: String = "_$!<SisterInLawWifesSister>!$_"
public let CNLabelContactRelationSisterInLawYoungerBrothersWife: String = "_$!<SisterInLawYoungerBrothersWife>!$_"
public let CNLabelContactRelationYoungerBrotherInLaw: String = "_$!<YoungerBrotherInLaw>!$_"
public let CNLabelContactRelationYoungerSiblingInLaw: String = "_$!<YoungerSiblingInLaw>!$_"
public let CNLabelContactRelationYoungerSisterInLaw: String = "_$!<YoungerSisterInLaw>!$_"
public let CNLabelContactRelationAunt: String = "_$!<Aunt>!$_"
public let CNLabelContactRelationAuntFathersBrothersWife: String = "_$!<AuntFathersBrothersWife>!$_"
public let CNLabelContactRelationAuntFathersElderBrothersWife: String = "_$!<AuntFathersElderBrothersWife>!$_"
public let CNLabelContactRelationAuntFathersElderSister: String = "_$!<AuntFathersElderSister>!$_"
public let CNLabelContactRelationAuntFathersSister: String = "_$!<AuntFathersSister>!$_"
public let CNLabelContactRelationAuntFathersYoungerBrothersWife: String = "_$!<AuntFathersYoungerBrothersWife>!$_"
public let CNLabelContactRelationAuntFathersYoungerSister: String = "_$!<AuntFathersYoungerSister>!$_"
public let CNLabelContactRelationAuntMothersBrothersWife: String = "_$!<AuntMothersBrothersWife>!$_"
public let CNLabelContactRelationAuntMothersElderSister: String = "_$!<AuntMothersElderSister>!$_"
public let CNLabelContactRelationAuntMothersSister: String = "_$!<AuntMothersSister>!$_"
public let CNLabelContactRelationAuntMothersYoungerSister: String = "_$!<AuntMothersYoungerSister>!$_"
public let CNLabelContactRelationAuntParentsElderSister: String = "_$!<AuntParentsElderSister>!$_"
public let CNLabelContactRelationAuntParentsSister: String = "_$!<AuntParentsSister>!$_"
public let CNLabelContactRelationAuntParentsYoungerSister: String = "_$!<AuntParentsYoungerSister>!$_"
public let CNLabelContactRelationCousin: String = "_$!<Cousin>!$_"
public let CNLabelContactRelationCousinFathersBrothersDaughter: String = "_$!<CousinFathersBrothersDaughter>!$_"
public let CNLabelContactRelationCousinFathersBrothersSon: String = "_$!<CousinFathersBrothersSon>!$_"
public let CNLabelContactRelationCousinFathersSistersDaughter: String = "_$!<CousinFathersSistersDaughter>!$_"
public let CNLabelContactRelationCousinFathersSistersSon: String = "_$!<CousinFathersSistersSon>!$_"
public let CNLabelContactRelationCousinGrandparentsSiblingsChild: String = "_$!<CousinGrandparentsSiblingsChild>!$_"
public let CNLabelContactRelationCousinGrandparentsSiblingsDaughter: String = "_$!<CousinGrandparentsSiblingsDaughter>!$_"
public let CNLabelContactRelationCousinGrandparentsSiblingsSon: String = "_$!<CousinGrandparentsSiblingsSon>!$_"
public let CNLabelContactRelationCousinMothersBrothersDaughter: String = "_$!<CousinMothersBrothersDaughter>!$_"
public let CNLabelContactRelationCousinMothersBrothersSon: String = "_$!<CousinMothersBrothersSon>!$_"
public let CNLabelContactRelationCousinMothersSistersDaughter: String = "_$!<CousinMothersSistersDaughter>!$_"
public let CNLabelContactRelationCousinMothersSistersSon: String = "_$!<CousinMothersSistersSon>!$_"
public let CNLabelContactRelationCousinOrSiblingsChild: String = "_$!<CousinOrSiblingsChild>!$_"
public let CNLabelContactRelationCousinParentsSiblingsChild: String = "_$!<CousinParentsSiblingsChild>!$_"
public let CNLabelContactRelationCousinParentsSiblingsDaughter: String = "_$!<CousinParentsSiblingsDaughter>!$_"
public let CNLabelContactRelationCousinParentsSiblingsSon: String = "_$!<CousinParentsSiblingsSon>!$_"
public let CNLabelContactRelationDaughterInLaw: String = "_$!<DaughterInLaw>!$_"
public let CNLabelContactRelationDaughterInLawOrSisterInLaw: String = "_$!<DaughterInLawOrSisterInLaw>!$_"
public let CNLabelContactRelationDaughterInLawOrStepdaughter: String = "_$!<DaughterInLawOrStepdaughter>!$_"
public let CNLabelContactRelationElderCousin: String = "_$!<ElderCousin>!$_"
public let CNLabelContactRelationElderCousinFathersBrothersDaughter: String = "_$!<ElderCousinFathersBrothersDaughter>!$_"
public let CNLabelContactRelationElderCousinFathersBrothersSon: String = "_$!<ElderCousinFathersBrothersSon>!$_"
public let CNLabelContactRelationElderCousinFathersSistersDaughter: String = "_$!<ElderCousinFathersSistersDaughter>!$_"
public let CNLabelContactRelationElderCousinFathersSistersSon: String = "_$!<ElderCousinFathersSistersSon>!$_"
public let CNLabelContactRelationElderCousinMothersBrothersDaughter: String = "_$!<ElderCousinMothersBrothersDaughter>!$_"
public let CNLabelContactRelationElderCousinMothersBrothersSon: String = "_$!<ElderCousinMothersBrothersSon>!$_"
public let CNLabelContactRelationElderCousinMothersSiblingsDaughterOrFathersSistersDaughter: String = "_$!<ElderCousinMothersSiblingsDaughterOrFathersSistersDaughter>!$_"
public let CNLabelContactRelationElderCousinMothersSiblingsSonOrFathersSistersSon: String = "_$!<ElderCousinMothersSiblingsSonOrFathersSistersSon>!$_"
public let CNLabelContactRelationElderCousinMothersSistersDaughter: String = "_$!<ElderCousinMothersSistersDaughter>!$_"
public let CNLabelContactRelationElderCousinMothersSistersSon: String = "_$!<ElderCousinMothersSistersSon>!$_"
public let CNLabelContactRelationElderCousinParentsSiblingsDaughter: String = "_$!<ElderCousinParentsSiblingsDaughter>!$_"
public let CNLabelContactRelationElderCousinParentsSiblingsSon: String = "_$!<ElderCousinParentsSiblingsSon>!$_"
public let CNLabelContactRelationFemaleCousin: String = "_$!<FemaleCousin>!$_"
public let CNLabelContactRelationGrandaunt: String = "_$!<Grandaunt>!$_"
public let CNLabelContactRelationGrandchild: String = "_$!<Grandchild>!$_"
public let CNLabelContactRelationGrandchildOrSiblingsChild: String = "_$!<GrandchildOrSiblingsChild>!$_"
public let CNLabelContactRelationGranddaughter: String = "_$!<Granddaughter>!$_"
public let CNLabelContactRelationGranddaughterDaughtersDaughter: String = "_$!<GranddaughterDaughtersDaughter>!$_"
public let CNLabelContactRelationGranddaughterSonsDaughter: String = "_$!<GranddaughterSonsDaughter>!$_"
public let CNLabelContactRelationGranddaughterOrNiece: String = "_$!<GranddaughterOrNiece>!$_"
public let CNLabelContactRelationGrandfather: String = "_$!<Grandfather>!$_"
public let CNLabelContactRelationGrandfatherFathersFather: String = "_$!<GrandfatherFathersFather>!$_"
public let CNLabelContactRelationGrandfatherMothersFather: String = "_$!<GrandfatherMothersFather>!$_"
public let CNLabelContactRelationGrandmother: String = "_$!<Grandmother>!$_"
public let CNLabelContactRelationGrandmotherFathersMother: String = "_$!<GrandmotherFathersMother>!$_"
public let CNLabelContactRelationGrandmotherMothersMother: String = "_$!<GrandmotherMothersMother>!$_"
public let CNLabelContactRelationGrandnephew: String = "_$!<Grandnephew>!$_"
public let CNLabelContactRelationGrandnephewBrothersGrandson: String = "_$!<GrandnephewBrothersGrandson>!$_"
public let CNLabelContactRelationGrandnephewSistersGrandson: String = "_$!<GrandnephewSistersGrandson>!$_"
public let CNLabelContactRelationGrandniece: String = "_$!<Grandniece>!$_"
public let CNLabelContactRelationGrandnieceBrothersGranddaughter: String = "_$!<GrandnieceBrothersGranddaughter>!$_"
public let CNLabelContactRelationGrandnieceSistersGranddaughter: String = "_$!<GrandnieceSistersGranddaughter>!$_"
public let CNLabelContactRelationGrandparent: String = "_$!<Grandparent>!$_"
public let CNLabelContactRelationGrandson: String = "_$!<Grandson>!$_"
public let CNLabelContactRelationGrandsonDaughtersSon: String = "_$!<GrandsonDaughtersSon>!$_"
public let CNLabelContactRelationGrandsonSonsSon: String = "_$!<GrandsonSonsSon>!$_"
public let CNLabelContactRelationGrandsonOrNephew: String = "_$!<GrandsonOrNephew>!$_"
public let CNLabelContactRelationGranduncle: String = "_$!<Granduncle>!$_"
public let CNLabelContactRelationGreatGrandchild: String = "_$!<GreatGrandchild>!$_"
public let CNLabelContactRelationGreatGrandchildOrSiblingsGrandchild: String = "_$!<GreatGrandchildOrSiblingsGrandchild>!$_"
public let CNLabelContactRelationGreatGranddaughter: String = "_$!<GreatGranddaughter>!$_"
public let CNLabelContactRelationGreatGrandfather: String = "_$!<GreatGrandfather>!$_"
public let CNLabelContactRelationGreatGrandmother: String = "_$!<GreatGrandmother>!$_"
public let CNLabelContactRelationGreatGrandparent: String = "_$!<GreatGrandparent>!$_"
public let CNLabelContactRelationGreatGrandson: String = "_$!<GreatGrandson>!$_"
public let CNLabelContactRelationMaleCousin: String = "_$!<MaleCousin>!$_"
public let CNLabelContactRelationNephew: String = "_$!<Nephew>!$_"
public let CNLabelContactRelationNephewBrothersSon: String = "_$!<NephewBrothersSon>!$_"
public let CNLabelContactRelationNephewBrothersSonOrHusbandsSiblingsSon: String = "_$!<NephewBrothersSonOrHusbandsSiblingsSon>!$_"
public let CNLabelContactRelationNephewOrCousin: String = "_$!<NephewOrCousin>!$_"
public let CNLabelContactRelationNephewSistersSon: String = "_$!<NephewSistersSon>!$_"
public let CNLabelContactRelationNephewSistersSonOrWifesSiblingsSon: String = "_$!<NephewSistersSonOrWifesSiblingsSon>!$_"
public let CNLabelContactRelationNiece: String = "_$!<Niece>!$_"
public let CNLabelContactRelationNieceBrothersDaughter: String = "_$!<NieceBrothersDaughter>!$_"
public let CNLabelContactRelationNieceBrothersDaughterOrHusbandsSiblingsDaughter: String = "_$!<NieceBrothersDaughterOrHusbandsSiblingsDaughter>!$_"
public let CNLabelContactRelationNieceOrCousin: String = "_$!<NieceOrCousin>!$_"
public let CNLabelContactRelationNieceSistersDaughter: String = "_$!<NieceSistersDaughter>!$_"
public let CNLabelContactRelationNieceSistersDaughterOrWifesSiblingsDaughter: String = "_$!<NieceSistersDaughterOrWifesSiblingsDaughter>!$_"
public let CNLabelContactRelationParentsElderSibling: String = "_$!<ParentsElderSibling>!$_"
public let CNLabelContactRelationParentsSibling: String = "_$!<ParentsSibling>!$_"
public let CNLabelContactRelationParentsSiblingFathersElderSibling: String = "_$!<ParentsSiblingFathersElderSibling>!$_"
public let CNLabelContactRelationParentsSiblingFathersSibling: String = "_$!<ParentsSiblingFathersSibling>!$_"
public let CNLabelContactRelationParentsSiblingFathersYoungerSibling: String = "_$!<ParentsSiblingFathersYoungerSibling>!$_"
public let CNLabelContactRelationParentsSiblingMothersElderSibling: String = "_$!<ParentsSiblingMothersElderSibling>!$_"
public let CNLabelContactRelationParentsSiblingMothersSibling: String = "_$!<ParentsSiblingMothersSibling>!$_"
public let CNLabelContactRelationParentsSiblingMothersYoungerSibling: String = "_$!<ParentsSiblingMothersYoungerSibling>!$_"
public let CNLabelContactRelationParentsYoungerSibling: String = "_$!<ParentsYoungerSibling>!$_"
public let CNLabelContactRelationSiblingsChild: String = "_$!<SiblingsChild>!$_"
public let CNLabelContactRelationSonInLaw: String = "_$!<SonInLaw>!$_"
public let CNLabelContactRelationSonInLawOrBrotherInLaw: String = "_$!<SonInLawOrBrotherInLaw>!$_"
public let CNLabelContactRelationSonInLawOrStepson: String = "_$!<SonInLawOrStepson>!$_"
public let CNLabelContactRelationUncle: String = "_$!<Uncle>!$_"
public let CNLabelContactRelationUncleFathersBrother: String = "_$!<UncleFathersBrother>!$_"
public let CNLabelContactRelationUncleFathersElderBrother: String = "_$!<UncleFathersElderBrother>!$_"
public let CNLabelContactRelationUncleFathersElderSistersHusband: String = "_$!<UncleFathersElderSistersHusband>!$_"
public let CNLabelContactRelationUncleFathersSistersHusband: String = "_$!<UncleFathersSistersHusband>!$_"
public let CNLabelContactRelationUncleFathersYoungerBrother: String = "_$!<UncleFathersYoungerBrother>!$_"
public let CNLabelContactRelationUncleFathersYoungerSistersHusband: String = "_$!<UncleFathersYoungerSistersHusband>!$_"
public let CNLabelContactRelationUncleMothersBrother: String = "_$!<UncleMothersBrother>!$_"
public let CNLabelContactRelationUncleMothersElderBrother: String = "_$!<UncleMothersElderBrother>!$_"
public let CNLabelContactRelationUncleMothersSistersHusband: String = "_$!<UncleMothersSistersHusband>!$_"
public let CNLabelContactRelationUncleMothersYoungerBrother: String = "_$!<UncleMothersYoungerBrother>!$_"
public let CNLabelContactRelationUncleParentsBrother: String = "_$!<UncleParentsBrother>!$_"
public let CNLabelContactRelationUncleParentsElderBrother: String = "_$!<UncleParentsElderBrother>!$_"
public let CNLabelContactRelationUncleParentsYoungerBrother: String = "_$!<UncleParentsYoungerBrother>!$_"
public let CNLabelContactRelationYoungerCousin: String = "_$!<YoungerCousin>!$_"
public let CNLabelContactRelationYoungerCousinFathersBrothersDaughter: String = "_$!<YoungerCousinFathersBrothersDaughter>!$_"
public let CNLabelContactRelationYoungerCousinFathersBrothersSon: String = "_$!<YoungerCousinFathersBrothersSon>!$_"
public let CNLabelContactRelationYoungerCousinFathersSistersDaughter: String = "_$!<YoungerCousinFathersSistersDaughter>!$_"
public let CNLabelContactRelationYoungerCousinFathersSistersSon: String = "_$!<YoungerCousinFathersSistersSon>!$_"
public let CNLabelContactRelationYoungerCousinMothersBrothersDaughter: String = "_$!<YoungerCousinMothersBrothersDaughter>!$_"
public let CNLabelContactRelationYoungerCousinMothersBrothersSon: String = "_$!<YoungerCousinMothersBrothersSon>!$_"
public let CNLabelContactRelationYoungerCousinMothersSiblingsDaughterOrFathersSistersDaughter: String = "_$!<YoungerCousinMothersSiblingsDaughterOrFathersSistersDaughter>!$_"
public let CNLabelContactRelationYoungerCousinMothersSiblingsSonOrFathersSistersSon: String = "_$!<YoungerCousinMothersSiblingsSonOrFathersSistersSon>!$_"
public let CNLabelContactRelationYoungerCousinMothersSistersDaughter: String = "_$!<YoungerCousinMothersSistersDaughter>!$_"
public let CNLabelContactRelationYoungerCousinMothersSistersSon: String = "_$!<YoungerCousinMothersSistersSon>!$_"
public let CNLabelContactRelationYoungerCousinParentsSiblingsDaughter: String = "_$!<YoungerCousinParentsSiblingsDaughter>!$_"
public let CNLabelContactRelationYoungerCousinParentsSiblingsSon: String = "_$!<YoungerCousinParentsSiblingsSon>!$_"
public let CNContactPropertyNotFetchedExceptionName: String = "CNPropertyNotFetchedException"
public let CNPostalAddressPropertyAttribute: String = "postalAddressProperty"
public let CNPostalAddressLocalizedPropertyNameAttribute: String = "postalAddressLocalizedPropertyName"
public let CNErrorUserInfoValidationErrorsKey: String = "CNValidationErrors"
public let CNErrorUserInfoKeyPathsKey: String = "CNKeyPaths"
