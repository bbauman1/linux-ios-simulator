import Contacts
import Foundation
import GameplayKit
import PassKit
import WidgetKit

@main struct PeopleTests {
    static func main() async throws {
        let store = CNContactStore()
        same(CNContactStore.authorizationStatus(for: .contacts), .notDetermined, "nobody asked yet")
        same(try await store.requestAccess(for: .contacts), true, "access")
        same(CNContactStore.authorizationStatus(for: .contacts), .authorized, "authorized")

        let ada = CNMutableContact()
        ada.givenName = "Ada"; ada.familyName = "Byron; King, Ltd\\"; ada.organizationName = "Engines"; ada.jobTitle = "Analyst"
        ada.phoneNumbers = [CNLabeledValue(label: CNLabelPhoneNumberMobile, value: CNPhoneNumber(stringValue: "+1 (555) 010-9999")),
                            CNLabeledValue(label: "Garden", value: CNPhoneNumber(stringValue: "555 0101"))]
        ada.emailAddresses = [CNLabeledValue(label: CNLabelWork, value: "ada@example.com" as NSString)]
        let home = CNMutablePostalAddress()
        home.street = "1 Main St\nApt 2"; home.city = "Springfield"; home.state = "IL"; home.postalCode = "62701"; home.country = "United States"; home.isoCountryCode = "us"
        ada.postalAddresses = [CNLabeledValue(label: CNLabelHome, value: home)]
        ada.birthday = DateComponents(month: 12, day: 10)
        ada.imageData = Data([1, 2, 3])
        let zoe = CNMutableContact(); zoe.givenName = "Zoe"; zoe.familyName = "Adams"
        let request = CNSaveRequest()
        request.add(ada, toContainerWithIdentifier: nil); request.add(zoe, toContainerWithIdentifier: nil)
        let changes = Counter()
        let token = NotificationCenter.default.addObserver(forName: .CNContactStoreDidChange, object: nil, queue: nil) { _ in changes.add() }
        try store.execute(request)
        same(changes.value, 1, "change notification")
        NotificationCenter.default.removeObserver(token)

        // The rest reads the file again, so it also tests the vCards.
        let keys: [any CNKeyDescriptor] = [CNContactFormatter.descriptorForRequiredKeys(for: .fullName), CNContactPhoneNumbersKey as CNKeyDescriptor,
                                           CNContactPostalAddressesKey as CNKeyDescriptor, CNContactBirthdayKey as CNKeyDescriptor, CNContactThumbnailImageDataKey as CNKeyDescriptor]
        let read = try CNContactStore().unifiedContact(withIdentifier: ada.identifier, keysToFetch: keys)
        same(read.familyName, "Byron; King, Ltd\\", "escaped name")
        same(read.phoneNumbers.map(\.label), [CNLabelPhoneNumberMobile, "Garden"], "labels")
        same(read.phoneNumbers.first?.value.stringValue, "+1 (555) 010-9999", "number")
        same(read.postalAddresses.first?.value.street, "1 Main St\nApt 2", "street")
        same(read.postalAddresses.first?.value.isoCountryCode, "us", "country code")
        same(read.birthday?.month, 12, "birthday"); same(read.birthday?.year, nil, "birthday without a year")
        same(read.thumbnailImageData, Data([1, 2, 3]), "image")
        same(read.isKeyAvailable(CNContactJobTitleKey), false, "not fetched")
        same(CNPostalAddressFormatter.string(from: read.postalAddresses[0].value, style: .mailingAddress), "1 Main St\nApt 2\nSpringfield IL 62701\nUnited States", "address text")
        same(CNLabeledValue<NSString>.localizedString(forLabel: CNLabelPhoneNumberMobile), "mobile", "label text")

        func found(_ predicate: NSPredicate) throws -> [String] { try store.unifiedContacts(matching: predicate, keysToFetch: [CNContactGivenNameKey as CNKeyDescriptor]).map(\.givenName) }
        same(try found(CNContact.predicateForContacts(matchingName: "zo ad")), ["Zoe"], "by name")
        same(try found(CNContact.predicateForContacts(matching: CNPhoneNumber(stringValue: "5550109999"))), ["Ada"], "by number")
        same(try found(CNContact.predicateForContacts(matchingEmailAddress: "ADA@example.com")), ["Ada"], "by email")

        // An update only touches what was fetched.
        let part = try store.unifiedContact(withIdentifier: ada.identifier, keysToFetch: [CNContactGivenNameKey as CNKeyDescriptor]).mutableCopy() as! CNMutableContact
        part.givenName = "Augusta"
        let update = CNSaveRequest(); update.update(part); try store.execute(update)
        let fetch = CNContactFetchRequest(keysToFetch: [CNContactGivenNameKey as CNKeyDescriptor, CNContactJobTitleKey as CNKeyDescriptor])
        fetch.sortOrder = .familyName
        var names: [String] = []
        try store.enumerateContacts(with: fetch) { contact, _ in names.append(contact.givenName + "/" + contact.jobTitle) }
        same(names, ["Zoe/", "Augusta/Analyst"], "update and order")
        let delete = CNSaveRequest(); delete.delete(part); try store.execute(delete)
        do { _ = try store.unifiedContact(withIdentifier: ada.identifier, keysToFetch: keys); same(true, false, "deleted") }
        catch CNError.recordDoesNotExist { same(true, true, "deleted") }

        let card = "BEGIN:VCARD\r\nVERSION:3.0\r\nN:山田;太郎;;;\r\nFN:山田太郎\r\nitem1.TEL;type=pref:555\r\n 1234\r\nitem1.X-ABLabel:_$!<Assistant>!$_\r\nEND:VCARD\r\n"
        let taro = try CNContactVCardSerialization.contacts(with: Data(card.utf8))
        same(taro.first.flatMap { CNContactFormatter.string(from: $0, style: .fullName) }, "山田太郎", "Japanese name")
        same(taro.first?.phoneNumbers.first?.value.stringValue, "5551234", "folded line")
        do { _ = try CNContactVCardSerialization.contacts(with: Data("hello".utf8)); same(true, false, "not a vCard") } catch { same((error as? CNError)?.code, .vCardMalformed, "not a vCard") }

        // The first numbers of the reference implementation for the seed 5489, seen through nextInt(upperBound:) with a power of two.
        let twister = GKMersenneTwisterRandomSource(seed: 5489)
        same(twister.nextInt(upperBound: 1 << 32), Int(14_514_284_786_278_117_030 % (1 << 32) as UInt64), "MT19937-64")
        same(twister.nextInt(upperBound: 1 << 32), Int(4_620_546_740_167_642_908 % (1 << 32) as UInt64), "MT19937-64, second")
        let a = GKMersenneTwisterRandomSource(seed: 7).arrayByShufflingObjects(in: Array(0..<50)) as? [Int]
        same(a, GKMersenneTwisterRandomSource(seed: 7).arrayByShufflingObjects(in: Array(0..<50)) as? [Int], "same seed, same order")
        same(a?.sorted(), Array(0..<50), "nothing lost")
        let bag = GKShuffledDistribution(lowestValue: 1, highestValue: 6)
        same((0..<6).map { _ in bag.nextInt() }.sorted(), [1, 2, 3, 4, 5, 6], "shuffled distribution")
        same((0..<500).allSatisfy { _ in (1...20).contains(GKRandomDistribution.d20().nextInt()) }, true, "d20")
        final class Idle: GKState { override func isValidNextState(_ s: AnyClass) -> Bool { s == Run.self } }
        final class Run: GKState { var from: GKState?; override func didEnter(from p: GKState?) { from = p } }
        let machine = GKStateMachine(states: [Idle(), Run()])
        same([machine.enter(Idle.self), machine.enter(Idle.self), machine.enter(Run.self)], [true, false, true], "states")
        same(machine.state(forClass: Run.self)?.from is Idle, true, "previous state")

        same(PKPaymentNetwork.masterCard.rawValue, "MasterCard", "network")
        same(PKPaymentAuthorizationController.canMakePayments(), false, "no payments")
        same(PKPaymentSummaryItem(label: "A", amount: 1), PKPaymentSummaryItem(label: "A", amount: 1), "summary items")
        WidgetCenter.shared.reloadAllTimelines()
        same(try await WidgetCenter.shared.currentConfigurations().count, 0, "no widgets")
        finish("Contacts, GameplayKit, PassKit, WidgetKit")
    }
}
final class Counter: @unchecked Sendable { var value = 0; func add() { value += 1 } }
