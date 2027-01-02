import Foundation
import FoundationAdditions

public enum CNEntityType: Int, Sendable { case contacts }
public enum CNAuthorizationStatus: Int, Sendable { case notDetermined, restricted, denied, authorized, limited }

public let CNErrorDomain = "CNErrorDomain"
public let CNErrorUserInfoAffectedRecordsKey = "CNInvalidRecords"
public let CNErrorUserInfoAffectedRecordIdentifiersKey = "CNInvalidRecordIdentifiers"

public struct CNError: Error, CustomNSError, LocalizedError, Hashable, Sendable {
    public enum Code: Int, Sendable {
        case communicationError = 1, dataAccessError = 2, authorizationDenied = 100, noAccessableWritableContainers = 101, unauthorizedKeys = 102, featureDisabledByUser = 103
        case featureNotAvailable = 104, recordDoesNotExist = 200, insertedRecordAlreadyExists = 201, containmentCycle = 202, containmentScope = 203, parentRecordDoesNotExist = 204
        case recordIdentifierInvalid = 205, recordNotWritable = 206, parentContainerNotWritable = 207, validationMultipleErrors = 300, validationTypeMismatch = 301
        case validationConfigurationError = 302, predicateInvalid = 400, policyViolation = 500, clientIdentifierInvalid = 600, clientIdentifierDoesNotExist = 601
        case clientIdentifierCollision = 602, changeHistoryExpired = 603, changeHistoryInvalidAnchor = 604, changeHistoryInvalidFetchRequest = 605, vCardMalformed = 700
        case vCardSummarizationError = 701
        public static func ~= (code: Code, error: any Error) -> Bool { (error as? CNError)?.code == code }
    }
    public let code: Code
    public init(_ code: Code) { self.code = code }
    public static var errorDomain: String { CNErrorDomain }
    public var errorCode: Int { code.rawValue }
    public var errorUserInfo: [String: Any] { errorDescription.map { [NSLocalizedDescriptionKey: $0] } ?? [:] }
    public var errorDescription: String? { code == .authorizationDenied ? "Access Denied" : "The operation couldn’t be completed. (CNErrorDomain error \(code.rawValue).)" }

    public static var communicationError: Code { .communicationError }
    public static var dataAccessError: Code { .dataAccessError }
    public static var authorizationDenied: Code { .authorizationDenied }
    public static var recordDoesNotExist: Code { .recordDoesNotExist }
    public static var insertedRecordAlreadyExists: Code { .insertedRecordAlreadyExists }
    public static var predicateInvalid: Code { .predicateInvalid }
    public static var vCardMalformed: Code { .vCardMalformed }
}

extension NSNotification.Name { public static let CNContactStoreDidChange = NSNotification.Name("CNContactStoreDidChangeNotification") }

public enum CNContainerType: Int, Sendable { case unassigned = 0, local = 1, exchange = 2, cardDAV = 3 }
public final class CNContainer: NSObject, @unchecked Sendable {
    public let identifier = "local", name = "Contacts"
    public let type = CNContainerType.local
    static let local = CNContainer()
}

/*@objc(CNContactsUserDefaults)*/ /*@objcMembers*/ public final class CNContactsUserDefaults: NSObject, @unchecked Sendable {
    private static let instance = CNContactsUserDefaults()
    /*@objc(sharedDefaults)*/ public class func shared() -> CNContactsUserDefaults { instance }
    public var sortOrder: CNContactSortOrder { .familyName }
    public var countryCode: String { (Locale.current.region?.identifier).flatMap { $0.count == 2 ? $0.lowercased() : nil } ?? "us" }
}

open class CNFetchRequest: NSObject {}
public final class CNContactFetchRequest: CNFetchRequest {
    public var predicate: NSPredicate?
    public var keysToFetch: [any CNKeyDescriptor]
    public var mutableObjects = false
    public var unifyResults = true
    public var sortOrder = CNContactSortOrder.none
    public init(keysToFetch: [any CNKeyDescriptor]) { self.keysToFetch = keysToFetch }
}

public final class CNSaveRequest: NSObject {
    enum Change { case add(CNContact), update(CNContact), delete(CNContact), group(Groups.Change) }
    var changes: [Change] = []
    public var transactionAuthor: String?
    public var shouldRefetchContacts = true
    public func add(_ contact: CNMutableContact, toContainerWithIdentifier identifier: String?) { changes.append(.add(contact)) }
    public func update(_ contact: CNMutableContact) { changes.append(.update(contact)) }
    public func delete(_ contact: CNMutableContact) { changes.append(.delete(contact)) }
}

/// The address book: a vCard file in the app's home folder. It starts with the contacts of SIMULATOR_CONTACTS, a .vcf file, or empty.
enum Book {
    static let lock = NSRecursiveLock()
    static var folder: URL { URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Contacts") }
    static var file: URL { folder.appendingPathComponent("contacts.vcf") }
    static var allowed: URL { folder.appendingPathComponent("access") }

    static func read() -> [CNContact] {
        if let text = try? String(contentsOf: file, encoding: .utf8) { return CNContactVCardSerialization.parse(text) }
        guard let seed = ProcessInfo.processInfo.environment["SIMULATOR_CONTACTS"], let text = try? String(contentsOfFile: seed, encoding: .utf8) else { return [] }
        let contacts = CNContactVCardSerialization.parse(text)
        try? write(contacts)   // so that contacts without an identifier keep the one they got
        return contacts
    }
    static func write(_ contacts: [CNContact]) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(contacts.map { CNContactVCardSerialization.text($0, identifiers: true) }.joined().utf8).write(to: file, options: .atomic)
    }
    /// Who an app with limited access may see
    static var granted: URL { folder.appendingPathComponent("granted") }
    static var visible: Set<String> { Set(((try? String(contentsOf: granted, encoding: .utf8)) ?? "").split(separator: "\n").map(String.init)) }
    static func show(_ ids: some Sequence<String>) { try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true); try? Data(ids.sorted().joined(separator: "\n").utf8).write(to: granted, options: .atomic) }
    static var status: CNAuthorizationStatus {
        guard let answer = try? String(contentsOf: allowed, encoding: .utf8) else { return .notDetermined }
        return answer == "denied" ? .denied : answer == "limited" ? .limited : .authorized
    }
}

open class CNContactStore: NSObject, @unchecked Sendable {
    public override init() {}
    open class func authorizationStatus(for type: CNEntityType) -> CNAuthorizationStatus { Book.lock.withLock { Book.status } }

    /// The user is asked once, and the answer is kept. With SIM_CONTACTS "allow", "deny" or "limited" that is the answer, without a question.
    @preconcurrency open func requestAccess(for type: CNEntityType, completionHandler: @escaping @Sendable (Bool, (any Error)?) -> Void) {
        let finish: @Sendable (String?) -> Void = { answer in
            let status: CNAuthorizationStatus = Book.lock.withLock {
                if let answer {
                    try? FileManager.default.createDirectory(at: Book.folder, withIntermediateDirectories: true)
                    try? Data(answer.utf8).write(to: Book.allowed)
                }
                return Book.status
            }
            DispatchQueue.global().async { status == .denied ? completionHandler(false, CNError(.authorizationDenied)) : completionHandler(true, nil) }
        }
        guard Book.lock.withLock({ Book.status }) == .notDetermined else { return finish(nil) }
        if let setting = ProcessInfo.processInfo.environment["SIM_CONTACTS"] { return finish(setting == "deny" ? "denied" : setting == "limited" ? "limited" : "authorized") }
        simulatorAsk(forAccessTo: "contacts", purposes: ["NSContactsUsageDescription"], title: "“\(simulatorAppName)” Would Like to Access Your Contacts", allow: "Continue") { finish($0 ? "authorized" : "denied") }
    }
    @discardableResult
    open func requestAccess(for type: CNEntityType) async throws -> Bool {
        try await withCheckedThrowingContinuation { done in
            requestAccess(for: type) { granted, error in if let error { done.resume(throwing: error) } else { done.resume(returning: granted) } }
        }
    }

    /// For the system's own picker, which needs no permission.
    @_spi(ContactsUI) public static func everyone() -> [CNContact] { Book.lock.withLock { Book.read() } }
    /// The contacts that an app with limited access may see
    @_spi(ContactsUI) public static var granted: Set<String> {
        get { Book.lock.withLock { Book.visible } }
        set { Book.lock.withLock { Book.show(newValue) }; NotificationCenter.default.post(name: .CNContactStoreDidChange, object: nil) }
    }
    /// A call before anybody asked for access asks for it, as Apple's does.
    private func contacts() throws -> [CNContact] {
        if Book.status == .notDetermined { requestAccess(for: .contacts) { _, _ in } }
        guard Book.status != .denied else { throw CNError(.authorizationDenied) }
        guard Book.status == .limited else { return Book.read() }
        let seen = Book.visible; return Book.read().filter { seen.contains($0.identifier) }
    }
    open func unifiedContacts(matching predicate: NSPredicate, keysToFetch keys: [any CNKeyDescriptor]) throws -> [CNContact] {
        try Book.lock.withLock { try contacts() }.filter { predicate.evaluate(with: $0) }.map { $0.limited(to: names(keys)) }
    }
    open func unifiedContact(withIdentifier identifier: String, keysToFetch keys: [any CNKeyDescriptor]) throws -> CNContact {
        guard let found = try Book.lock.withLock({ try contacts() }).first(where: { $0.identifier == identifier }) else { throw CNError(.recordDoesNotExist) }
        return found.limited(to: names(keys))
    }
    open func unifiedMeContactWithKeys(toFetch keys: [any CNKeyDescriptor]) throws -> CNContact { throw CNError(.recordDoesNotExist) }

    open func enumerateContacts(with request: CNContactFetchRequest, usingBlock block: (CNContact, UnsafeMutablePointer<ObjCBool>) -> Void) throws {
        var found = try Book.lock.withLock { try contacts() }
        if let predicate = request.predicate { found = found.filter { predicate.evaluate(with: $0) } }
        if request.sortOrder != .none {
            let order = request.sortOrder == .userDefault ? CNContactsUserDefaults.shared().sortOrder : request.sortOrder
            found.sort { $0.sortName(order).localizedCaseInsensitiveCompare($1.sortName(order)) == .orderedAscending }
        }
        let keys = names(request.keysToFetch)
        var stop = ObjCBool(false)
        for contact in found where !stop.boolValue {
            let limited = contact.limited(to: keys)
            block(request.mutableObjects ? limited.mutableCopy() as! CNMutableContact : limited, &stop)
        }
    }

    open func execute(_ request: CNSaveRequest) throws {
        try Book.lock.withLock {
            let seen = Set(try contacts().map(\.identifier)); var all = Book.read(), new: [String] = [], groups = Groups.read(), regrouped = false
            for change in request.changes {
                switch change {
                case .add(let contact):
                    guard !all.contains(where: { $0.identifier == contact.identifier }) else { throw CNError(.insertedRecordAlreadyExists) }
                    all.append(contact.copy() as! CNContact); new.append(contact.identifier)
                case .update(let contact):
                    guard seen.contains(contact.identifier) || new.contains(contact.identifier), let index = all.firstIndex(where: { $0.identifier == contact.identifier }) else { throw CNError(.recordDoesNotExist) }
                    all[index] = all[index].updated(by: contact)
                case .delete(let contact):
                    guard seen.contains(contact.identifier) || new.contains(contact.identifier), let index = all.firstIndex(where: { $0.identifier == contact.identifier }) else { throw CNError(.recordDoesNotExist) }
                    all.remove(at: index)
                    for i in groups.indices where groups[i].members.contains(contact.identifier) { groups[i].members.removeAll { $0 == contact.identifier }; regrouped = true }
                case .group(let change): try Groups.apply(change, to: &groups, people: all); regrouped = true
                }
            }
            try Book.write(all); if regrouped { try Groups.write(groups) }; if Book.status == .limited, !new.isEmpty { Book.show(Book.visible.union(new)) }
        }
        NotificationCenter.default.post(name: .CNContactStoreDidChange, object: nil)
    }

    open func containers(matching predicate: NSPredicate?) throws -> [CNContainer] { predicate?.evaluate(with: CNContainer.local) ?? true ? [.local] : [] }
    open func groups(matching predicate: NSPredicate?) throws -> [CNGroup] {
        guard CNContactStore.authorizationStatus(for: .contacts) != .denied else { throw CNError(.authorizationDenied) }
        return Groups.read().map { CNGroup($0.id, $0.name) }.filter { predicate?.evaluate(with: $0) ?? true }
    }
    open func defaultContainerIdentifier() -> String { CNContainer.local.identifier }
}
