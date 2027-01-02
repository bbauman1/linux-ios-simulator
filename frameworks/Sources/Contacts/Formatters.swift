import Foundation

public enum CNContactFormatterStyle: Int, Sendable { case fullName, phoneticFullName }
public enum CNContactDisplayNameOrder: Int, Sendable { case userDefault, givenNameFirst, familyNameFirst }

open class CNContactFormatter: Formatter, @unchecked Sendable {
    open var style: CNContactFormatterStyle = .fullName
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open class func descriptorForRequiredKeys(for style: CNContactFormatterStyle) -> any CNKeyDescriptor { KeyList(keys: nameKeys) }
    open class func descriptorForRequiredKeysForNameOrder() -> any CNKeyDescriptor { KeyList(keys: nameKeys) }
    open class func descriptorForRequiredKeysForDelimiter() -> any CNKeyDescriptor { KeyList(keys: nameKeys) }

    open class func string(from contact: CNContact, style: CNContactFormatterStyle) -> String? {
        let text = parts(contact, style).map(\.text).joined(separator: delimiter(for: contact))
        return text.isEmpty ? nil : text
    }
    open class func attributedString(from contact: CNContact, style: CNContactFormatterStyle, defaultAttributes: [NSAttributedString.Key: Any]? = nil) -> NSAttributedString? {
        let list = parts(contact, style)
        guard !list.isEmpty else { return nil }
        let result = NSMutableAttributedString(string: ""), plain = defaultAttributes ?? [:]
        for (index, part) in list.enumerated() {
            if index > 0 { result.append(NSAttributedString(string: delimiter(for: contact), attributes: plain)) }
            result.append(NSAttributedString(string: part.text, attributes: plain.merging([NSAttributedString.Key(CNContactPropertyAttribute): part.key]) { $1 }))
        }
        return result
    }
    open class func nameOrder(for contact: CNContact) -> CNContactDisplayNameOrder { eastAsian(contact) ? .familyNameFirst : .givenNameFirst }
    open class func delimiter(for contact: CNContact) -> String { eastAsian(contact) ? "" : " " }

    open func string(from contact: CNContact) -> String? { Self.string(from: contact, style: style) }
    open func attributedString(from contact: CNContact, defaultAttributes: [NSAttributedString.Key: Any]? = nil) -> NSAttributedString? {
        Self.attributedString(from: contact, style: style, defaultAttributes: defaultAttributes)
    }
    open override func string(for obj: Any?) -> String? { (obj as? CNContact).flatMap { string(from: $0) } }

    /// Chinese, Japanese and Korean names start with the family name and have no spaces.
    private class func eastAsian(_ contact: CNContact) -> Bool {
        let name = ((contact.values[CNContactFamilyNameKey] as? String) ?? "") + ((contact.values[CNContactGivenNameKey] as? String) ?? "")
        return !name.isEmpty && name.unicodeScalars.allSatisfy { (0x3040...0x30FF).contains($0.value) || (0x3400...0x9FFF).contains($0.value) || (0xAC00...0xD7A3).contains($0.value) }
    }
    private class func parts(_ contact: CNContact, _ style: CNContactFormatterStyle) -> [(key: String, text: String)] {
        var keys = style == .phoneticFullName ? [CNContactPhoneticGivenNameKey, CNContactPhoneticMiddleNameKey, CNContactPhoneticFamilyNameKey]
            : [CNContactNamePrefixKey, CNContactGivenNameKey, CNContactMiddleNameKey, CNContactFamilyNameKey, CNContactNameSuffixKey]
        if style == .fullName, eastAsian(contact) { keys = [CNContactNamePrefixKey, CNContactFamilyNameKey, CNContactMiddleNameKey, CNContactGivenNameKey, CNContactNameSuffixKey] }
        func filled(_ keys: [String]) -> [(key: String, text: String)] { keys.map { ($0, contact.field($0, "")) }.filter { !$0.text.isEmpty } }
        let list = filled(keys)
        return list.isEmpty && style == .fullName ? Array((filled([CNContactNicknameKey]) + filled([CNContactOrganizationNameKey])).prefix(1)) : list
    }
}

public enum CNPostalAddressFormatterStyle: Int, Sendable { case mailingAddress }

open class CNPostalAddressFormatter: Formatter, @unchecked Sendable {
    open var style: CNPostalAddressFormatterStyle = .mailingAddress
    public override init() { super.init() }
    public required init?(coder: NSCoder) { super.init(coder: coder) }

    open class func string(from address: CNPostalAddress, style: CNPostalAddressFormatterStyle) -> String {
        let code = (address.isoCountryCode.isEmpty ? "US" : address.isoCountryCode).uppercased()
        func join(_ parts: [String], _ separator: String = " ") -> String { parts.filter { !$0.isEmpty }.joined(separator: separator) }
        let town = switch code {
        case "US", "CA", "AU": join([address.city, address.state, address.postalCode])
        case "GB", "IE": join([address.city, address.state, address.postalCode], "\n")
        default: join([join([address.postalCode, address.city]), address.state])
        }
        return join([address.street, address.subLocality, town, address.country], "\n")
    }
    open func string(from address: CNPostalAddress) -> String { Self.string(from: address, style: style) }
    open override func string(for obj: Any?) -> String? { (obj as? CNPostalAddress).map { string(from: $0) } }
}

/// Reads and writes vCard 3.0.
open class CNContactVCardSerialization: NSObject {
    static let keys = nameKeys + [CNContactPreviousFamilyNameKey, CNContactDepartmentNameKey, CNContactJobTitleKey, CNContactNoteKey, CNContactBirthdayKey, CNContactImageDataKey,
                                  CNContactPhoneNumbersKey, CNContactEmailAddressesKey, CNContactPostalAddressesKey, CNContactUrlAddressesKey, CNContactDatesKey, CNContactRelationsKey]
    open class func descriptorForRequiredKeys() -> any CNKeyDescriptor { KeyList(keys: keys) }

    open class func data(with contacts: [CNContact]) throws -> Data {
        guard contacts.allSatisfy({ $0.areKeysAvailable([descriptorForRequiredKeys()]) }) else { throw CNError(.validationTypeMismatch) }
        return Data(contacts.map { text($0, identifiers: false) }.joined().utf8)
    }
    open class func contacts(with data: Data) throws -> [CNContact] {
        guard let text = String(data: data, encoding: .utf8), text.uppercased().contains("BEGIN:VCARD") else { throw CNError(.vCardMalformed) }
        return parse(text)
    }

    static func text(_ contact: CNContact, identifiers: Bool) -> String {
        var lines = ["BEGIN:VCARD", "VERSION:3.0", "PRODID:-//tapsim//EN"], item = 0
        func escape(_ s: String) -> String {
            s.replacingOccurrences(of: "\\", with: "\\\\").replacingOccurrences(of: ",", with: "\\,").replacingOccurrences(of: ";", with: "\\;").replacingOccurrences(of: "\n", with: "\\n")
        }
        func add(_ name: String, _ value: String) { if !value.isEmpty { lines.append("\(name):\(escape(value))") } }
        func labeled(_ name: String, _ label: String?, _ types: [String: String], _ value: String, _ more: [String] = []) {
            if let label, types[label] == nil {
                item += 1
                lines += ["item\(item).\(name):\(value)", "item\(item).X-ABLabel:\(escape(label))"] + more.map { "item\(item).\($0)" }
            } else {
                lines.append(name + (label.flatMap { types[$0] }.map { ";type=\($0)" } ?? "") + ":" + value)
                // An address without a custom label has nothing to tie its country code to, so it gets an item of its own.
                if !more.isEmpty { item += 1; lines[lines.count - 1] = "item\(item)." + lines[lines.count - 1]; lines += more.map { "item\(item).\($0)" } }
            }
        }
        if identifiers { add("UID", contact.identifier) }
        lines.append("N:" + [contact.familyName, contact.givenName, contact.middleName, contact.namePrefix, contact.nameSuffix].map(escape).joined(separator: ";"))
        lines.append("FN:" + escape(CNContactFormatter.string(from: contact, style: .fullName) ?? ""))
        add("NICKNAME", contact.nickname); add("X-MAIDENNAME", contact.previousFamilyName)
        add("X-PHONETIC-FIRST-NAME", contact.phoneticGivenName); add("X-PHONETIC-MIDDLE-NAME", contact.phoneticMiddleName); add("X-PHONETIC-LAST-NAME", contact.phoneticFamilyName)
        if !contact.organizationName.isEmpty || !contact.departmentName.isEmpty { lines.append("ORG:\(escape(contact.organizationName));\(escape(contact.departmentName))") }
        add("TITLE", contact.jobTitle); add("NOTE", contact.note)
        for entry in contact.phoneNumbers { labeled("TEL", entry.label, phoneTypes, escape(entry.value.stringValue)) }
        for entry in contact.emailAddresses { labeled("EMAIL", entry.label, placeTypes, escape(String(describing: entry.value))) }
        for entry in contact.urlAddresses { labeled("URL", entry.label, placeTypes, escape(String(describing: entry.value))) }
        for entry in contact.postalAddresses {
            let a = entry.value
            labeled("ADR", entry.label, placeTypes, ";;" + [a.street, a.city, a.state, a.postalCode, a.country].map(escape).joined(separator: ";"),
                    a.isoCountryCode.isEmpty ? [] : ["X-ABADR:\(escape(a.isoCountryCode))"])
        }
        for entry in contact.isKeyAvailable(CNContactRelationsKey) ? contact.contactRelations : [] { labeled("X-ABRELATEDNAMES", entry.label ?? "", [:], escape(entry.value.name)) }
        for entry in contact.isKeyAvailable(CNContactDatesKey) ? contact.dates : [] { let d = entry.value as DateComponents; if let month = d.month, let day = d.day { labeled("X-ABDATE", entry.label ?? "", [:], String(format: "%04d-%02d-%02d", d.year ?? 1604, month, day)) } }
        if let day = contact.birthday, let month = day.month, let date = day.day {
            lines.append(String(format: "BDAY:%04d-%02d-%02d", day.year ?? 1604, month, date))
        }
        if contact.contactType == .organization { lines.append("X-ABShowAs:COMPANY") }
        if let image = contact.imageData { lines.append("PHOTO;ENCODING=b:" + image.base64EncodedString()) }
        return lines.joined(separator: "\r\n") + "\r\nEND:VCARD\r\n"
    }

    static let placeTypes = [CNLabelHome: "HOME", CNLabelWork: "WORK"]
    static let phoneTypes = [CNLabelHome: "HOME", CNLabelWork: "WORK", CNLabelPhoneNumberMobile: "CELL", CNLabelPhoneNumberiPhone: "IPHONE", CNLabelPhoneNumberMain: "MAIN",
                             CNLabelPhoneNumberPager: "PAGER", CNLabelPhoneNumberHomeFax: "HOME;type=FAX", CNLabelPhoneNumberWorkFax: "WORK;type=FAX"]

    static func parse(_ text: String) -> [CNContact] {
        // A line that starts with a space continues the one before.
        let unfolded = text.replacingOccurrences(of: "\r\n", with: "\n").replacingOccurrences(of: "\n ", with: "").replacingOccurrences(of: "\n\t", with: "")
        var contacts: [CNContact] = [], card: [(group: String, name: String, types: Set<String>, value: String)]?
        for line in unfolded.split(separator: "\n") {
            guard let colon = line.firstIndex(of: ":") else { continue }
            var head = line[..<colon].split(separator: ";").map(String.init), value = String(line[line.index(after: colon)...]), group = ""
            guard !head.isEmpty else { continue }
            if let dot = head[0].firstIndex(of: ".") { group = String(head[0][..<dot]); head[0] = String(head[0][head[0].index(after: dot)...]) }
            let name = head[0].uppercased(), options = head.dropFirst().map { $0.uppercased() }
            if options.contains("ENCODING=QUOTED-PRINTABLE") { value = value.replacingOccurrences(of: "=", with: "%").removingPercentEncoding ?? value }
            let types = Set(options.flatMap { ($0.hasPrefix("TYPE=") ? String($0.dropFirst(5)) : $0).split(separator: ",").map { $0.replacingOccurrences(of: "\"", with: "") } })
            switch (name, value.uppercased()) {
            case ("BEGIN", "VCARD"): card = []
            case ("END", "VCARD"): if let lines = card { contacts.append(build(lines)) }; card = nil
            default: card?.append((group, name, types, value))
            }
        }
        return contacts
    }

    private static func fields(_ value: String) -> [String] {
        var parts = [""], escaped = false
        for c in value {
            if escaped { parts[parts.count - 1].append(c == "n" || c == "N" ? "\n" : c); escaped = false }
            else if c == "\\" { escaped = true } else if c == ";" { parts.append("") } else { parts[parts.count - 1].append(c) }
        }
        return parts
    }

    private static func build(_ lines: [(group: String, name: String, types: Set<String>, value: String)]) -> CNContact {
        let contact = CNMutableContact()
        func label(_ line: (group: String, name: String, types: Set<String>, value: String)) -> String? {
            if !line.group.isEmpty, let own = lines.first(where: { $0.group == line.group && $0.name == "X-ABLABEL" }) { return fields(own.value).joined(separator: ";") }
            let fax = line.types.contains("FAX")
            if line.name == "TEL" {
                if line.types.contains("IPHONE") { return CNLabelPhoneNumberiPhone }
                if line.types.contains("CELL") { return CNLabelPhoneNumberMobile }
                if line.types.contains("MAIN") { return CNLabelPhoneNumberMain }
                if line.types.contains("PAGER") { return CNLabelPhoneNumberPager }
                if fax { return line.types.contains("HOME") ? CNLabelPhoneNumberHomeFax : line.types.contains("WORK") ? CNLabelPhoneNumberWorkFax : CNLabelPhoneNumberOtherFax }
            }
            return line.types.contains("HOME") ? CNLabelHome : line.types.contains("WORK") ? CNLabelWork : nil
        }
        func day(_ text: String) -> DateComponents? {
            let digits = text.prefix(10).filter(\.isNumber)
            guard digits.count == 8, let year = Int(digits.prefix(4)), let month = Int(digits.dropFirst(4).prefix(2)), let day = Int(digits.suffix(2)) else { return nil }
            var date = DateComponents(calendar: Calendar(identifier: .gregorian)); date.month = month; date.day = day
            if year != 1604 { date.year = year }   // the year that stands for "no year"
            return date
        }
        for line in lines {
            let parts = fields(line.value), all = parts.joined(separator: ";")
            func part(_ i: Int) -> String { i < parts.count ? parts[i] : "" }
            switch line.name {
            case "UID": contact.adopt(identifier: all)
            case "N": (contact.familyName, contact.givenName, contact.middleName, contact.namePrefix, contact.nameSuffix) = (part(0), part(1), part(2), part(3), part(4))
            case "FN": if !lines.contains(where: { $0.name == "N" || $0.name == "ORG" }) { contact.givenName = all }
            case "NICKNAME": contact.nickname = all
            case "X-MAIDENNAME": contact.previousFamilyName = all
            case "X-PHONETIC-FIRST-NAME": contact.phoneticGivenName = all
            case "X-PHONETIC-MIDDLE-NAME": contact.phoneticMiddleName = all
            case "X-PHONETIC-LAST-NAME": contact.phoneticFamilyName = all
            case "ORG": contact.organizationName = part(0); contact.departmentName = part(1)
            case "TITLE": contact.jobTitle = all
            case "NOTE": contact.note = all
            case "TEL": contact.phoneNumbers.append(CNLabeledValue(label: label(line), value: CNPhoneNumber(stringValue: all.hasPrefix("tel:") ? String(all.dropFirst(4)) : all)))
            case "EMAIL": contact.emailAddresses.append(CNLabeledValue(label: label(line), value: NSString(string: all)))
            case "URL": contact.urlAddresses.append(CNLabeledValue(label: label(line), value: NSString(string: all)))
            case "ADR":
                let address = CNMutablePostalAddress()
                (address.street, address.city, address.state, address.postalCode, address.country) = (part(2), part(3), part(4), part(5), part(6))
                if !line.group.isEmpty, let code = lines.first(where: { $0.group == line.group && $0.name == "X-ABADR" }) { address.isoCountryCode = code.value }
                contact.postalAddresses.append(CNLabeledValue(label: label(line), value: address.copy() as! CNPostalAddress))
            case "BDAY": if let date = day(all) { contact.birthday = date }
            case "X-ABDATE": if let date = day(all) { contact.dates.append(CNLabeledValue(label: label(line), value: date as NSDateComponents)) }
            case "X-ABRELATEDNAMES": contact.contactRelations.append(CNLabeledValue(label: label(line), value: CNContactRelation(name: all)))
            case "X-ABSHOWAS": if all == "COMPANY" { contact.contactType = .organization }
            case "PHOTO": contact.imageData = Data(base64Encoded: line.value, options: .ignoreUnknownCharacters)
            default: break
            }
        }
        return contact.copy() as! CNContact
    }
}
