@_exported import Foundation

/// Names a property to fetch. Property names are strings, as in Apple's framework.
#if !SIM_OBJC_RUNTIME
public protocol CNKeyDescriptor {}
extension String: CNKeyDescriptor {}
extension NSString: CNKeyDescriptor {}
#endif
final class KeyList: NSObject, CNKeyDescriptor, NSCopying, NSSecureCoding, @unchecked Sendable {
    let keys: [String]
    init(keys: [String]) { self.keys = keys }
    static var supportsSecureCoding: Bool { true }
    func encode(with coder: NSCoder) { coder.encode(keys.map { $0 as NSString } as NSArray, forKey: "keys") }
    init?(coder: NSCoder) { keys = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "keys") as? [String] ?? [] }
    func copy(with zone: NSZone? = nil) -> Any { self }
}

func names(_ keys: [any CNKeyDescriptor]) -> Set<String> {
    keys.reduce(into: [CNContactIdentifierKey, CNContactTypeKey]) { set, key in
        switch key {
        case let list as KeyList: set.formUnion(list.keys)
        case let text as String: set.insert(text)
        case let text as NSString: set.insert(text._bridgeToSwift())
        default: break
        }
    }
}
extension NSString { func _bridgeToSwift() -> String { String(describing: self) } }

public let CNContactIdentifierKey = "identifier"
public let CNContactTypeKey = "contactType"
public let CNContactPropertyAttribute = "contactProperty"
public let CNContactNamePrefixKey = "namePrefix"
public let CNContactGivenNameKey = "givenName"
public let CNContactMiddleNameKey = "middleName"
public let CNContactFamilyNameKey = "familyName"
public let CNContactPreviousFamilyNameKey = "previousFamilyName"
public let CNContactNameSuffixKey = "nameSuffix"
public let CNContactNicknameKey = "nickname"
public let CNContactPhoneticGivenNameKey = "phoneticGivenName"
public let CNContactPhoneticMiddleNameKey = "phoneticMiddleName"
public let CNContactPhoneticFamilyNameKey = "phoneticFamilyName"
public let CNContactPhoneticOrganizationNameKey = "phoneticOrganizationName"
public let CNContactOrganizationNameKey = "organizationName"
public let CNContactDepartmentNameKey = "departmentName"
public let CNContactJobTitleKey = "jobTitle"
public let CNContactNoteKey = "note"
public let CNContactBirthdayKey = "birthday"
public let CNContactNonGregorianBirthdayKey = "nonGregorianBirthday"
public let CNContactDatesKey = "dates"
public let CNContactImageDataKey = "imageData"
public let CNContactThumbnailImageDataKey = "thumbnailImageData"
public let CNContactImageDataAvailableKey = "imageDataAvailable"
public let CNContactPhoneNumbersKey = "phoneNumbers"
public let CNContactEmailAddressesKey = "emailAddresses"
public let CNContactPostalAddressesKey = "postalAddresses"
public let CNContactUrlAddressesKey = "urlAddresses"
public let CNContactRelationsKey = "contactRelations"
public let CNContactSocialProfilesKey = "socialProfiles"
public let CNContactInstantMessageAddressesKey = "instantMessageAddresses"

public let CNLabelHome = "_$!<Home>!$_"
public let CNLabelWork = "_$!<Work>!$_"
public let CNLabelSchool = "_$!<School>!$_"
public let CNLabelOther = "_$!<Other>!$_"
public let CNLabelEmailiCloud = "iCloud"
public let CNLabelURLAddressHomePage = "_$!<HomePage>!$_"
public let CNLabelDateAnniversary = "_$!<Anniversary>!$_"
public let CNLabelPhoneNumberiPhone = "iPhone"
public let CNLabelPhoneNumberAppleWatch = "Apple Watch"
public let CNLabelPhoneNumberMobile = "_$!<Mobile>!$_"
public let CNLabelPhoneNumberMain = "_$!<Main>!$_"
public let CNLabelPhoneNumberHomeFax = "_$!<HomeFAX>!$_"
public let CNLabelPhoneNumberWorkFax = "_$!<WorkFAX>!$_"
public let CNLabelPhoneNumberOtherFax = "_$!<OtherFAX>!$_"
public let CNLabelPhoneNumberPager = "_$!<Pager>!$_"

public enum CNContactType: Int, Sendable { case person, organization }

public enum CNContactSortOrder: Int, Sendable { case none, userDefault, givenName, familyName }

public final class CNPhoneNumber: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let stringValue: String
    public init(stringValue: String) { self.stringValue = stringValue }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode([stringValue].map { $0 as NSString } as NSArray, forKey: "parts") }
    public convenience init?(coder: NSCoder) { guard let parts = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "parts") as? [String], parts.count == 1 else { return nil }; self.init(stringValue: parts[0]) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CNPhoneNumber)?.stringValue == stringValue }
    public override var hash: Int { stringValue.hashValue }
    public override var description: String { "<CNPhoneNumber: stringValue=\(stringValue)>" }
    var digits: String { stringValue.filter(\.isNumber) }
}

public class CNPostalAddress: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    fileprivate(set) var fields: [String: String] = [:]
    public override init() {}
    fileprivate init(fields: [String: String]) { self.fields = fields }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(fields.flatMap { [$0.key, $0.value] }.map { $0 as NSString } as NSArray, forKey: "parts") }
    public required init?(coder: NSCoder) {
        guard let parts = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "parts") as? [String], parts.count % 2 == 0 else { return nil }
        for i in stride(from: 0, to: parts.count, by: 2) { fields[parts[i]] = parts[i + 1] }
    }

    public var street: String { fields[CNPostalAddressStreetKey] ?? "" }
    public var subLocality: String { fields[CNPostalAddressSubLocalityKey] ?? "" }
    public var city: String { fields[CNPostalAddressCityKey] ?? "" }
    public var subAdministrativeArea: String { fields[CNPostalAddressSubAdministrativeAreaKey] ?? "" }
    public var state: String { fields[CNPostalAddressStateKey] ?? "" }
    public var postalCode: String { fields[CNPostalAddressPostalCodeKey] ?? "" }
    public var country: String { fields[CNPostalAddressCountryKey] ?? "" }
    public var isoCountryCode: String { fields[CNPostalAddressISOCountryCodeKey] ?? "" }

    public class func localizedString(forKey key: String) -> String {
        [CNPostalAddressStreetKey: "Street", CNPostalAddressCityKey: "City", CNPostalAddressStateKey: "State", CNPostalAddressPostalCodeKey: "ZIP",
         CNPostalAddressCountryKey: "Country", CNPostalAddressISOCountryCodeKey: "Country Code"][key] ?? key
    }
    public func copy(with zone: NSZone? = nil) -> Any { CNPostalAddress(fields: fields) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { CNMutablePostalAddress(fields: fields) }
    public override func isEqual(_ object: Any?) -> Bool {
        (object as? CNPostalAddress).map { $0.fields.filter { !$0.value.isEmpty } == fields.filter { !$0.value.isEmpty } } ?? false
    }
    public override var hash: Int { street.hashValue ^ postalCode.hashValue }
}

public final class CNMutablePostalAddress: CNPostalAddress, @unchecked Sendable {
    public override var street: String { get { super.street } set { fields[CNPostalAddressStreetKey] = newValue } }
    public override var subLocality: String { get { super.subLocality } set { fields[CNPostalAddressSubLocalityKey] = newValue } }
    public override var city: String { get { super.city } set { fields[CNPostalAddressCityKey] = newValue } }
    public override var subAdministrativeArea: String { get { super.subAdministrativeArea } set { fields[CNPostalAddressSubAdministrativeAreaKey] = newValue } }
    public override var state: String { get { super.state } set { fields[CNPostalAddressStateKey] = newValue } }
    public override var postalCode: String { get { super.postalCode } set { fields[CNPostalAddressPostalCodeKey] = newValue } }
    public override var country: String { get { super.country } set { fields[CNPostalAddressCountryKey] = newValue } }
    public override var isoCountryCode: String { get { super.isoCountryCode } set { fields[CNPostalAddressISOCountryCodeKey] = newValue } }
}

public let CNPostalAddressStreetKey = "street"
public let CNPostalAddressSubLocalityKey = "subLocality"
public let CNPostalAddressCityKey = "city"
public let CNPostalAddressSubAdministrativeAreaKey = "subAdministrativeArea"
public let CNPostalAddressStateKey = "state"
public let CNPostalAddressPostalCodeKey = "postalCode"
public let CNPostalAddressCountryKey = "country"
public let CNPostalAddressISOCountryCodeKey = "ISOCountryCode"

public final class CNContactRelation: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let name: String
    public init(name: String) { self.name = name }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode([name].map { $0 as NSString } as NSArray, forKey: "parts") }
    public convenience init?(coder: NSCoder) { guard let parts = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "parts") as? [String], parts.count == 1 else { return nil }; self.init(name: parts[0]) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CNContactRelation)?.name == name }
    public override var hash: Int { name.hashValue }
}

public final class CNSocialProfile: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let urlString, username, userIdentifier, service: String
    public init(urlString: String?, username: String?, userIdentifier: String?, service: String?) {
        self.urlString = urlString ?? ""; self.username = username ?? ""; self.userIdentifier = userIdentifier ?? ""; self.service = service ?? ""
    }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode([urlString, username, userIdentifier, service].map { $0 as NSString } as NSArray, forKey: "parts") }
    public convenience init?(coder: NSCoder) { guard let parts = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "parts") as? [String], parts.count == 4 else { return nil }; self.init(urlString: parts[0], username: parts[1], userIdentifier: parts[2], service: parts[3]) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool {
        (object as? CNSocialProfile).map { ($0.urlString, $0.username, $0.userIdentifier, $0.service) == (urlString, username, userIdentifier, service) } ?? false
    }
    public override var hash: Int { username.hashValue }
}

public final class CNInstantMessageAddress: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let username, service: String
    public init(username: String, service: String) { self.username = username; self.service = service }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode([username, service].map { $0 as NSString } as NSArray, forKey: "parts") }
    public convenience init?(coder: NSCoder) { guard let parts = coder.decodeObject(of: [NSArray.self, NSString.self], forKey: "parts") as? [String], parts.count == 2 else { return nil }; self.init(username: parts[0], service: parts[1]) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CNInstantMessageAddress).map { ($0.username, $0.service) == (username, service) } ?? false }
    public override var hash: Int { username.hashValue }
}

#if !SIM_OBJC_RUNTIME   // There it is a class of Objective-C: compiler/overlay/objc/Contacts.h
public final class CNLabeledValue<ValueType: NSCopying>: NSObject, NSCopying, @unchecked Sendable {
    public let identifier: String
    public let label: String?
    public let value: ValueType
    public init(label: String?, value: ValueType) { identifier = UUID().uuidString; self.label = label; self.value = value }
    fileprivate init(identifier: String, label: String?, value: ValueType) { self.identifier = identifier; self.label = label; self.value = value }

    public func settingLabel(_ label: String?) -> Self { Self(identifier: identifier, label: label, value: value) }
    public func settingValue(_ value: ValueType) -> Self { Self(identifier: identifier, label: label, value: value) }
    public func settingLabel(_ label: String?, value: ValueType) -> Self { Self(identifier: identifier, label: label, value: value) }

    public class func localizedString(forLabel label: String) -> String {
        guard label.hasPrefix("_$!<"), label.hasSuffix(">!$_") else { return label }
        let name = String(label.dropFirst(4).dropLast(4))
        return ["HomeFAX": "home fax", "WorkFAX": "work fax", "OtherFAX": "other fax", "HomePage": "homepage"][name] ?? name.lowercased()
    }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? CNLabeledValue<ValueType> else { return false }
        return label == other.label && (value as? NSObject)?.isEqual(other.value) == true
    }
    public override var hash: Int { (value as? NSObject)?.hash ?? 0 }
}
func listed<T: NSObject>(_ value: Any, _: T.Type) -> [CNLabeledValue<T>]? { value as? [CNLabeledValue<T>] }
#endif

public class CNContact: NSObject, NSCopying, NSMutableCopying, NSSecureCoding, @unchecked Sendable {
    /// What is set, by property name. Properties that were never set have their empty value.
    fileprivate(set) var values: [String: Any]
    /// The properties that were fetched, or nil for all of them.
    let fetched: Set<String>?

    public override convenience init() { self.init(values: [CNContactIdentifierKey: UUID().uuidString], fetched: nil) }
    required init(values: [String: Any], fetched: Set<String>?) { self.values = values; self.fetched = fetched }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { if let data = try? packed(self) { coder.encode(data as NSData, forKey: "contact") } }
    public required init?(coder: NSCoder) {
        guard let data = coder.decodeObject(of: NSData.self, forKey: "contact"), let (values, fetched) = unpacked(data as Data) else { return nil }
        self.values = values; self.fetched = fetched
    }

    func field<T>(_ key: String, _ empty: T) -> T {
        // Apple raises CNPropertyNotFetchedException, which Swift code can't catch either.
        precondition(isKeyAvailable(key), "A property was not requested when contact was fetched: \(key)")
        return values[key] as? T ?? empty
    }
    public func isKeyAvailable(_ key: String) -> Bool { fetched?.contains(key) ?? true }
    public func areKeysAvailable(_ keys: [any CNKeyDescriptor]) -> Bool { names(keys).allSatisfy(isKeyAvailable) }
    public func isUnifiedWithContact(withIdentifier identifier: String) -> Bool { identifier == self.identifier }

    public var identifier: String { field(CNContactIdentifierKey, "") }
    public var id: String { identifier }
    public var contactType: CNContactType { field(CNContactTypeKey, .person) }
    public var namePrefix: String { field(CNContactNamePrefixKey, "") }
    public var givenName: String { field(CNContactGivenNameKey, "") }
    public var middleName: String { field(CNContactMiddleNameKey, "") }
    public var familyName: String { field(CNContactFamilyNameKey, "") }
    public var previousFamilyName: String { field(CNContactPreviousFamilyNameKey, "") }
    public var nameSuffix: String { field(CNContactNameSuffixKey, "") }
    public var nickname: String { field(CNContactNicknameKey, "") }
    public var organizationName: String { field(CNContactOrganizationNameKey, "") }
    public var departmentName: String { field(CNContactDepartmentNameKey, "") }
    public var jobTitle: String { field(CNContactJobTitleKey, "") }
    public var phoneticGivenName: String { field(CNContactPhoneticGivenNameKey, "") }
    public var phoneticMiddleName: String { field(CNContactPhoneticMiddleNameKey, "") }
    public var phoneticFamilyName: String { field(CNContactPhoneticFamilyNameKey, "") }
    public var phoneticOrganizationName: String { field(CNContactPhoneticOrganizationNameKey, "") }
    public var note: String { field(CNContactNoteKey, "") }
    public var imageData: Data? { field(CNContactImageDataKey, nil) }
    public var thumbnailImageData: Data? {
        precondition(isKeyAvailable(CNContactThumbnailImageDataKey), "A property was not requested when contact was fetched: \(CNContactThumbnailImageDataKey)")
        return values[CNContactImageDataKey] as? Data
    }
    public var imageDataAvailable: Bool { values[CNContactImageDataKey] != nil }
    public var phoneNumbers: [CNLabeledValue<CNPhoneNumber>] { field(CNContactPhoneNumbersKey, []) }
    public var emailAddresses: [CNLabeledValue<NSString>] { field(CNContactEmailAddressesKey, []) }
    public var postalAddresses: [CNLabeledValue<CNPostalAddress>] { field(CNContactPostalAddressesKey, []) }
    public var urlAddresses: [CNLabeledValue<NSString>] { field(CNContactUrlAddressesKey, []) }
    public var contactRelations: [CNLabeledValue<CNContactRelation>] { field(CNContactRelationsKey, []) }
    public var socialProfiles: [CNLabeledValue<CNSocialProfile>] { field(CNContactSocialProfilesKey, []) }
    public var instantMessageAddresses: [CNLabeledValue<CNInstantMessageAddress>] { field(CNContactInstantMessageAddressesKey, []) }
    public var birthday: DateComponents? { field(CNContactBirthdayKey, nil) }
    public var nonGregorianBirthday: DateComponents? { field(CNContactNonGregorianBirthdayKey, nil) }
    public var dates: [CNLabeledValue<NSDateComponents>] { field(CNContactDatesKey, []) }

    public func copy(with zone: NSZone? = nil) -> Any { CNContact(values: values, fetched: fetched) }
    public func mutableCopy(with zone: NSZone? = nil) -> Any { CNMutableContact(values: values, fetched: fetched) }
    public override func isEqual(_ object: Any?) -> Bool {
        guard let other = object as? CNContact, Set(values.keys) == Set(other.values.keys), fetched == other.fetched else { return false }
        return values.allSatisfy { key, value in same(value, other.values[key]!) }
    }
    public override var hash: Int { (values[CNContactIdentifierKey] as? String).hashValue }

    public class func localizedString(forKey key: String) -> String {
        [CNContactGivenNameKey: "First name", CNContactFamilyNameKey: "Last name", CNContactOrganizationNameKey: "Company", CNContactPhoneNumbersKey: "phone",
         CNContactEmailAddressesKey: "email", CNContactPostalAddressesKey: "address"][key] ?? key
    }
    public class func comparator(forNameSortOrder order: CNContactSortOrder) -> Comparator {
        { a, b in
            guard let a = a as? CNContact, let b = b as? CNContact else { return .orderedSame }
            return a.sortName(order).localizedCaseInsensitiveCompare(b.sortName(order))
        }
    }
    public class func descriptorForAllComparatorKeys() -> any CNKeyDescriptor { KeyList(keys: nameKeys) }

    func sortName(_ order: CNContactSortOrder) -> String {
        func text(_ key: String) -> String { values[key] as? String ?? "" }
        let parts = order == .givenName ? [text(CNContactGivenNameKey), text(CNContactFamilyNameKey)] : [text(CNContactFamilyNameKey), text(CNContactGivenNameKey)]
        let name = parts.filter { !$0.isEmpty }.joined(separator: " ")
        return name.isEmpty ? text(CNContactOrganizationNameKey) : name
    }

    // Predicates see the whole contact, whatever was asked for.
    public class func predicateForContacts(matchingName name: String) -> NSPredicate {
        let words = name.lowercased().split(separator: " ").map(String.init)
        return matching { contact in
            let own = nameKeys.compactMap { (contact.values[$0] as? String)?.lowercased() }.flatMap { $0.split(separator: " ") }
            return !words.isEmpty && words.allSatisfy { word in own.contains { $0.hasPrefix(word) } }
        }
    }
    public class func predicateForContacts(withIdentifiers identifiers: [String]) -> NSPredicate { matching { identifiers.contains($0.identifier) } }
    public class func predicateForContacts(matchingEmailAddress address: String) -> NSPredicate {
        matching { $0.emailAddresses.contains { String(describing: $0.value).caseInsensitiveCompare(address) == .orderedSame } }
    }
    /// Numbers are the same when one ends with the other, so that a country code may be left out.
    public class func predicateForContacts(matching number: CNPhoneNumber) -> NSPredicate {
        let wanted = number.digits
        return matching {
            $0.phoneNumbers.contains { entry in
                let own = entry.value.digits
                return own == wanted || min(own.count, wanted.count) >= 7 && (own.hasSuffix(wanted) || wanted.hasSuffix(own))
            }
        }
    }
    public class func predicateForContactsInContainer(withIdentifier identifier: String) -> NSPredicate { matching { _ in identifier == CNContainer.local.identifier } }
    public class func predicateForContactsInGroup(withIdentifier identifier: String) -> NSPredicate { matching { person in Groups.read().first { $0.id == identifier }?.members.contains(person.identifier) == true } }
    private class func matching(_ test: @escaping (CNContact) -> Bool) -> NSPredicate {
        NSPredicate { object, _ in (object as? CNContact).map(test) ?? false }
    }
}
extension CNContact: Identifiable {}

let nameKeys = [CNContactNamePrefixKey, CNContactGivenNameKey, CNContactMiddleNameKey, CNContactFamilyNameKey, CNContactNameSuffixKey, CNContactNicknameKey,
                CNContactPhoneticGivenNameKey, CNContactPhoneticMiddleNameKey, CNContactPhoneticFamilyNameKey, CNContactOrganizationNameKey]

private func same(_ a: Any, _ b: Any) -> Bool {
    if let a = a as? [NSObject], let b = b as? [NSObject] { return a.count == b.count && zip(a, b).allSatisfy { $0.isEqual($1) } }
    if let a = a as? NSObject, let b = b as? NSObject { return a.isEqual(b) }
    if let a = a as? AnyHashable, let b = b as? AnyHashable { return a == b }
    return false
}

public final class CNMutableContact: CNContact, @unchecked Sendable {
    public override var contactType: CNContactType { get { super.contactType } set { values[CNContactTypeKey] = newValue } }
    public override var namePrefix: String { get { super.namePrefix } set { values[CNContactNamePrefixKey] = newValue } }
    public override var givenName: String { get { super.givenName } set { values[CNContactGivenNameKey] = newValue } }
    public override var middleName: String { get { super.middleName } set { values[CNContactMiddleNameKey] = newValue } }
    public override var familyName: String { get { super.familyName } set { values[CNContactFamilyNameKey] = newValue } }
    public override var previousFamilyName: String { get { super.previousFamilyName } set { values[CNContactPreviousFamilyNameKey] = newValue } }
    public override var nameSuffix: String { get { super.nameSuffix } set { values[CNContactNameSuffixKey] = newValue } }
    public override var nickname: String { get { super.nickname } set { values[CNContactNicknameKey] = newValue } }
    public override var organizationName: String { get { super.organizationName } set { values[CNContactOrganizationNameKey] = newValue } }
    public override var departmentName: String { get { super.departmentName } set { values[CNContactDepartmentNameKey] = newValue } }
    public override var jobTitle: String { get { super.jobTitle } set { values[CNContactJobTitleKey] = newValue } }
    public override var phoneticGivenName: String { get { super.phoneticGivenName } set { values[CNContactPhoneticGivenNameKey] = newValue } }
    public override var phoneticMiddleName: String { get { super.phoneticMiddleName } set { values[CNContactPhoneticMiddleNameKey] = newValue } }
    public override var phoneticFamilyName: String { get { super.phoneticFamilyName } set { values[CNContactPhoneticFamilyNameKey] = newValue } }
    public override var phoneticOrganizationName: String { get { super.phoneticOrganizationName } set { values[CNContactPhoneticOrganizationNameKey] = newValue } }
    public override var note: String { get { super.note } set { values[CNContactNoteKey] = newValue } }
    public override var imageData: Data? { get { super.imageData } set { values[CNContactImageDataKey] = newValue } }
    public override var phoneNumbers: [CNLabeledValue<CNPhoneNumber>] { get { super.phoneNumbers } set { values[CNContactPhoneNumbersKey] = newValue } }
    public override var emailAddresses: [CNLabeledValue<NSString>] { get { super.emailAddresses } set { values[CNContactEmailAddressesKey] = newValue } }
    public override var postalAddresses: [CNLabeledValue<CNPostalAddress>] { get { super.postalAddresses } set { values[CNContactPostalAddressesKey] = newValue } }
    public override var urlAddresses: [CNLabeledValue<NSString>] { get { super.urlAddresses } set { values[CNContactUrlAddressesKey] = newValue } }
    public override var contactRelations: [CNLabeledValue<CNContactRelation>] { get { super.contactRelations } set { values[CNContactRelationsKey] = newValue } }
    public override var socialProfiles: [CNLabeledValue<CNSocialProfile>] { get { super.socialProfiles } set { values[CNContactSocialProfilesKey] = newValue } }
    public override var instantMessageAddresses: [CNLabeledValue<CNInstantMessageAddress>] { get { super.instantMessageAddresses } set { values[CNContactInstantMessageAddressesKey] = newValue } }
    public override var birthday: DateComponents? { get { super.birthday } set { values[CNContactBirthdayKey] = newValue } }
    public override var nonGregorianBirthday: DateComponents? { get { super.nonGregorianBirthday } set { values[CNContactNonGregorianBirthdayKey] = newValue } }
    public override var dates: [CNLabeledValue<NSDateComponents>] { get { super.dates } set { values[CNContactDatesKey] = newValue } }
}
extension CNMutableContact {
    func adopt(identifier: String) { values[CNContactIdentifierKey] = identifier }
}
extension CNContact {
    /// Keeps only the properties that were asked for.
    func limited(to keys: Set<String>) -> CNContact {
        var kept = values.filter { keys.contains($0.key) }
        if keys.contains(CNContactThumbnailImageDataKey) || keys.contains(CNContactImageDataAvailableKey) { kept[CNContactImageDataKey] = values[CNContactImageDataKey] }
        return CNContact(values: kept, fetched: keys)
    }
    /// The contact with another's changes to the properties that the other has.
    func updated(by other: CNContact) -> CNContact {
        var result = values
        for key in other.fetched ?? Set(values.keys).union(other.values.keys) { result[key] = other.values[key] }
        return CNContact(values: result, fetched: nil)
    }
}

// MARK: In archives
/// The values of a contact as a property list. Labeled values are generic classes, whose names an archive on Linux can't look up.
private struct Packed: Codable {
    struct Item: Codable { var id: String, label: String?, kind: String, parts: [String], date: DateComponents? }
    var fetched: [String]?, texts: [String: String] = [:], data: [String: Data] = [:], dates: [String: DateComponents] = [:], type: Int?, lists: [String: [Item]] = [:]
}
private func packed(_ contact: CNContact) throws -> Data {
    var p = Packed(fetched: contact.fetched.map { $0.sorted() })
    func add<T>(_ key: String, _ all: [CNLabeledValue<T>], _ kind: String, _ parts: (T) -> [String], _ date: (T) -> DateComponents? = { _ in nil }) { p.lists[key] = all.map { .init(id: $0.identifier, label: $0.label, kind: kind, parts: parts($0.value), date: date($0.value)) } }
    for (key, value) in contact.values {
        switch value {
        case let v as String: p.texts[key] = v
        case let v as Data: p.data[key] = v
        case let v as DateComponents: p.dates[key] = v
        case let v as CNContactType: p.type = v.rawValue
        case let other:
            if let v = listed(other, NSString.self) { add(key, v, "text", { [$0 as String] }) }
            else if let v = listed(other, CNPhoneNumber.self) { add(key, v, "phone", { [$0.stringValue] }) }
            else if let v = listed(other, CNPostalAddress.self) { add(key, v, "address", { $0.fields.flatMap { [$0.key, $0.value] } }) }
            else if let v = listed(other, CNContactRelation.self) { add(key, v, "relation", { [$0.name] }) }
            else if let v = listed(other, CNSocialProfile.self) { add(key, v, "social", { [$0.urlString, $0.username, $0.userIdentifier, $0.service] }) }
            else if let v = listed(other, CNInstantMessageAddress.self) { add(key, v, "message", { [$0.username, $0.service] }) }
            else if let v = listed(other, NSDateComponents.self) { add(key, v, "date", { _ in [] }, { $0 as DateComponents }) }
        }
    }
    let encoder = PropertyListEncoder(); encoder.outputFormat = .binary; return try encoder.encode(p)
}
private func unpacked(_ data: Data) -> ([String: Any], Set<String>?)? {
    guard let p = try? PropertyListDecoder().decode(Packed.self, from: data) else { return nil }; var values: [String: Any] = [:]
    values.merge(p.texts) { $1 }; values.merge(p.data) { $1 }; values.merge(p.dates) { $1 }; if let type = p.type.flatMap(CNContactType.init) { values[CNContactTypeKey] = type }
    for (key, items) in p.lists {
        func list<T>(_ count: Int, _ make: (Packed.Item) -> T?) -> [CNLabeledValue<T>] { items.compactMap { item in item.parts.count < count ? nil : make(item).map { CNLabeledValue(identifier: item.id, label: item.label, value: $0) } } }
        switch items.first?.kind {
        case "text": values[key] = list(1) { $0.parts[0] as NSString }
        case "phone": values[key] = list(1) { CNPhoneNumber(stringValue: $0.parts[0]) }
        case "address": values[key] = list(0) { item in CNPostalAddress(fields: Dictionary(stride(from: 0, to: item.parts.count - 1, by: 2).map { (item.parts[$0], item.parts[$0 + 1]) }) { $1 }) }
        case "relation": values[key] = list(1) { CNContactRelation(name: $0.parts[0]) }
        case "social": values[key] = list(4) { CNSocialProfile(urlString: $0.parts[0], username: $0.parts[1], userIdentifier: $0.parts[2], service: $0.parts[3]) }
        case "message": values[key] = list(2) { CNInstantMessageAddress(username: $0.parts[0], service: $0.parts[1]) }
        case "date": values[key] = list(0) { $0.date.map { $0 as NSDateComponents } }
        default: break   // an empty list, which is what a missing one reads as
        }
    }
    return (values, p.fetched.map(Set.init))
}
