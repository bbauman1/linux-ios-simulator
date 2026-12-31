import BackgroundTasks
@_spi(ContactsUI) import Contacts
import Foundation

@main struct ContactAccessTests {
  static func main() async throws {
    let book = NSTemporaryDirectory() + "/book-\(getpid()).vcf"; try "BEGIN:VCARD\r\nVERSION:3.0\r\nN:Example;Bob;;;\r\nFN:Bob Example\r\nEND:VCARD\r\nBEGIN:VCARD\r\nVERSION:3.0\r\nN:Example;Cid;;;\r\nFN:Cid Example\r\nEND:VCARD\r\n".write(toFile: book, atomically: true, encoding: .utf8); setenv("SIMULATOR_CONTACTS", book, 1)
    let one = CNMutableContact(); one.givenName = "Ada"; one.contactType = .organization; one.birthday = DateComponents(month: 12, day: 10); one.imageData = Data([1, 2])
    one.phoneNumbers = [.init(label: CNLabelHome, value: CNPhoneNumber(stringValue: "555 0101"))]; one.emailAddresses = [.init(label: nil, value: "ada@example.com" as NSString)]; one.dates = [.init(label: "Met", value: NSDateComponents())]
    let place = CNMutablePostalAddress(); place.city = "London"; one.postalAddresses = [.init(label: CNLabelWork, value: place)]; one.contactRelations = [.init(label: "Friend", value: CNContactRelation(name: "Mary"))]
    one.socialProfiles = [.init(label: nil, value: CNSocialProfile(urlString: "u", username: "ada", userIdentifier: nil, service: "s"))]; one.instantMessageAddresses = [.init(label: nil, value: CNInstantMessageAddress(username: "a", service: "b"))]
    let data = try NSKeyedArchiver.archivedData(withRootObject: one.copy() as! CNContact, requiringSecureCoding: true), back = try NSKeyedUnarchiver.unarchivedObject(ofClass: CNContact.self, from: data)
    same(back?.givenName, "Ada", "name"); same(back?.identifier, one.identifier, "identifier"); same(back?.contactType, .organization, "type"); same(back?.birthday?.day, 10, "birthday"); same(back?.imageData, Data([1, 2]), "picture"); same(back?.phoneNumbers, one.phoneNumbers, "phone"); same(back?.phoneNumbers.first?.identifier, one.phoneNumbers[0].identifier, "its identifier")
    same(back?.emailAddresses, one.emailAddresses, "mail"); same(back?.postalAddresses.first?.value.city, "London", "address"); same(back?.contactRelations.first?.value.name, "Mary", "relation"); same(back?.socialProfiles.first?.value.username, "ada", "profile"); same(back?.instantMessageAddresses.first?.value.service, "b", "message"); same(back?.dates.count, 1, "date")
    let number = try NSKeyedUnarchiver.unarchivedObject(ofClass: CNPhoneNumber.self, from: NSKeyedArchiver.archivedData(withRootObject: CNPhoneNumber(stringValue: "7"), requiringSecureCoding: true)); same(number?.stringValue, "7", "a number alone")
    let address = try NSKeyedUnarchiver.unarchivedObject(ofClass: CNPostalAddress.self, from: NSKeyedArchiver.archivedData(withRootObject: place.copy() as! CNPostalAddress, requiringSecureCoding: true)); same(address?.city, "London", "an address alone")

    // The book has two people. With limited access, the app sees whom it was given and whom it adds.
    setenv("SIM_CONTACTS", "limited", 1); let store = CNContactStore(); _ = try await store.requestAccess(for: .contacts); same(CNContactStore.authorizationStatus(for: .contacts), .limited, "limited")
    let all = CNContactStore.everyone(); same(all.count, 2, "in the book"); func seen() throws -> [String] { var names: [String] = []; try store.enumerateContacts(with: CNContactFetchRequest(keysToFetch: [CNContactGivenNameKey as NSString])) { c, _ in names.append(c.givenName) }; return names.sorted() }
    same(try seen(), [], "nobody yet"); CNContactStore.granted = [all.first { $0.givenName == "Bob" }!.identifier]; same(try seen(), ["Bob"], "who was chosen")
    let add = CNSaveRequest(); add.add(one, toContainerWithIdentifier: nil); try store.execute(add); same(try seen(), ["Ada", "Bob"], "and who was added"); same(CNContactStore.everyone().count, 3, "the others stay in the book")
    let hidden = CNContactStore.everyone().first { $0.givenName == "Cid" }!.mutableCopy() as! CNMutableContact, take = CNSaveRequest(); take.delete(hidden); var code: CNError.Code?; do { try store.execute(take) } catch { code = (error as? CNError)?.code }; same(code, .recordDoesNotExist, "someone hidden can't be deleted")

    // Groups
    let family = CNMutableGroup(), cousins = CNMutableGroup(), bob = CNContactStore.everyone().first { $0.givenName == "Bob" }!, start = CNSaveRequest(); family.name = "Family"; cousins.name = "Cousins"
    start.add(family, toContainerWithIdentifier: nil); start.add(cousins, toContainerWithIdentifier: nil); start.addMember(bob, to: family); start.addMember(one, to: family); start.addSubgroup(cousins, to: family); try store.execute(start)
    same(try store.groups(matching: nil).map(\.name), ["Family", "Cousins"], "two groups"); same(try store.groups(matching: CNGroup.predicateForSubgroupsInGroup(withIdentifier: family.identifier)).map(\.name), ["Cousins"], "a group in a group")
    let inFamily = CNContact.predicateForContactsInGroup(withIdentifier: family.identifier), name = [CNContactGivenNameKey as NSString]
    same(try store.unifiedContacts(matching: inFamily, keysToFetch: name).map(\.givenName).sorted(), ["Ada", "Bob"], "members")
    let round = CNSaveRequest(); round.addSubgroup(family, to: cousins); do { try store.execute(round); check(false, "a group inside itself") } catch { check(true, "a group inside itself") }
    let edit = CNSaveRequest(), again = try store.groups(matching: CNGroup.predicateForGroups(withIdentifiers: [cousins.identifier]))[0].mutableCopy() as! CNMutableGroup; again.name = "Friends"; edit.update(again); edit.removeMember(bob, from: family)
    edit.delete(one); try store.execute(edit); same(try store.groups(matching: nil).map(\.name), ["Family", "Friends"], "a new name"); same(try store.unifiedContacts(matching: inFamily, keysToFetch: name).count, 0, "one left, one deleted")
    let end = CNSaveRequest(); end.delete(again); try store.execute(end); same(try store.groups(matching: nil).map(\.name), ["Family"], "a group deleted")

    var refused = false; do { try await BGTaskScheduler.shared.submitTaskRequest(BGAppRefreshTaskRequest(identifier: "x")) } catch { refused = true }; check(refused, "a task that Info.plist doesn't name")
    finish("Contact access")
  }
}
