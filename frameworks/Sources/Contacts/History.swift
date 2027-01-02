import Foundation

// What changed in the contacts since an app last looked. The book on Linux keeps no history, so an app that comes with an old mark is told to
// drop everything and gets all contacts again, as Apple's does when its history no longer reaches back that far.

/*@objc(CNFetchResult)*/ /*@objcMembers*/ open class CNFetchResult: NSObject, @unchecked Sendable {
    /// An NSEnumerator of contacts or events
    open var value: Any
    open var currentHistoryToken: Data
    init(_ value: Any, _ token: Data) { self.value = value; currentHistoryToken = token }
}
/*@objc(CNChangeHistoryEvent)*/ open class CNChangeHistoryEvent: NSObject, @unchecked Sendable {
    /*@objc(acceptEventVisitor:)*/ open func accept(_ visitor: any CNChangeHistoryEventVisitor) {}
}
/*@objc(CNChangeHistoryDropEverythingEvent)*/ open class CNChangeHistoryDropEverythingEvent: CNChangeHistoryEvent, @unchecked Sendable {
    open override func accept(_ visitor: any CNChangeHistoryEventVisitor) { visitor.visit(self) }
}
/*@objc(CNChangeHistoryAddContactEvent)*/ open class CNChangeHistoryAddContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
    /*@objc*/ public let contact: CNContact
    /*@objc*/ public let containerIdentifier: String?
    init(_ contact: CNContact) { self.contact = contact; containerIdentifier = nil }
    open override func accept(_ visitor: any CNChangeHistoryEventVisitor) { visitor.visit(self) }
}
/*@objc(CNChangeHistoryUpdateContactEvent)*/ open class CNChangeHistoryUpdateContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
    /*@objc*/ public let contact: CNContact
    init(_ contact: CNContact) { self.contact = contact }
    open override func accept(_ visitor: any CNChangeHistoryEventVisitor) { visitor.visit(self) }
}
/*@objc(CNChangeHistoryDeleteContactEvent)*/ open class CNChangeHistoryDeleteContactEvent: CNChangeHistoryEvent, @unchecked Sendable {
    /*@objc*/ public let contactIdentifier: String
    init(_ identifier: String) { contactIdentifier = identifier }
    open override func accept(_ visitor: any CNChangeHistoryEventVisitor) { visitor.visit(self) }
}
/*@objc(CNChangeHistoryFetchRequest)*/ /*@objcMembers*/ open class CNChangeHistoryFetchRequest: CNFetchRequest, @unchecked Sendable {
    /*@nonobjc*/ open var additionalContactKeyDescriptors: [any CNKeyDescriptor]?
    #if SIM_OBJC_RUNTIME
    @objc(additionalContactKeyDescriptors) public var _keysForObjC: [Any]? { get { additionalContactKeyDescriptors } set { additionalContactKeyDescriptors = newValue?.compactMap { $0 as? any CNKeyDescriptor } } }
    #endif
    open var excludedTransactionAuthors: [String]?
    open var includeGroupChanges = false
    open var mutableObjects = false
    open var shouldUnifyResults = true
    open var startingToken: Data?
}
/*@objc(CNChangeHistoryEventVisitor)*/ public protocol CNChangeHistoryEventVisitor: NSObjectProtocol {
    /*@objc(visitAddContactEvent:)*/ func visit(_ event: CNChangeHistoryAddContactEvent)
    /*@objc(visitUpdateContactEvent:)*/ func visit(_ event: CNChangeHistoryUpdateContactEvent)
    /*@objc(visitDeleteContactEvent:)*/ func visit(_ event: CNChangeHistoryDeleteContactEvent)
    /*@objc(visitDropEverythingEvent:)*/ func visit(_ event: CNChangeHistoryDropEverythingEvent)
    /*@objc(visitAddGroupEvent:)*/ /*optional*/ func visit(_ event: CNChangeHistoryAddGroupEvent)
    /*@objc(visitUpdateGroupEvent:)*/ /*optional*/ func visit(_ event: CNChangeHistoryUpdateGroupEvent)
    /*@objc(visitDeleteGroupEvent:)*/ /*optional*/ func visit(_ event: CNChangeHistoryDeleteGroupEvent)
    /*@objc(visitAddSubgroupToGroupEvent:)*/ /*optional*/ func visitAddSubgroup(_ event: CNChangeHistoryAddSubgroupToGroupEvent)
    /*@objc(visitRemoveSubgroupFromGroupEvent:)*/ /*optional*/ func visitRemoveSubgroup(_ event: CNChangeHistoryRemoveSubgroupFromGroupEvent)
    /*@objc(visitAddMemberToGroupEvent:)*/ /*optional*/ func visitAddMember(_ event: CNChangeHistoryAddMemberToGroupEvent)
    /*@objc(visitRemoveMemberFromGroupEvent:)*/ /*optional*/ func visitRemoveMember(_ event: CNChangeHistoryRemoveMemberFromGroupEvent)
}
#if !SIM_OBJC_RUNTIME
extension CNChangeHistoryEventVisitor {
    public func visit(_ event: CNChangeHistoryAddGroupEvent) {}
    public func visit(_ event: CNChangeHistoryUpdateGroupEvent) {}
    public func visit(_ event: CNChangeHistoryDeleteGroupEvent) {}
    public func visitAddSubgroup(_ event: CNChangeHistoryAddSubgroupToGroupEvent) {}
    public func visitRemoveSubgroup(_ event: CNChangeHistoryRemoveSubgroupFromGroupEvent) {}
    public func visitAddMember(_ event: CNChangeHistoryAddMemberToGroupEvent) {}
    public func visitRemoveMember(_ event: CNChangeHistoryRemoveMemberFromGroupEvent) {}
}
#endif

/// Changes whenever the book does
private func mark() -> Data {
    var sum: UInt64 = 0xCBF2_9CE4_8422_2325
    for byte in (try? Data(contentsOf: Book.file)) ?? Data() { sum = (sum ^ UInt64(byte)) &* 0x100_0000_01B3 }
    return withUnsafeBytes(of: sum.littleEndian) { Data($0) }
}
extension CNContactStore {
    public var currentHistoryToken: Data? { Book.lock.withLock { mark() } }
    func changes(_ request: CNChangeHistoryFetchRequest) throws -> ([CNChangeHistoryEvent], Data) {
        let fetch = CNContactFetchRequest(keysToFetch: [CNContactIdentifierKey] + (request.additionalContactKeyDescriptors ?? [])); fetch.mutableObjects = request.mutableObjects
        var events: [CNChangeHistoryEvent] = [CNChangeHistoryDropEverythingEvent()]
        try enumerateContacts(with: fetch) { contact, _ in events.append(CNChangeHistoryAddContactEvent(contact)) }
        let now = mark(); return (request.startingToken == now ? [] : events, now)
    }
    #if SIM_OBJC_RUNTIME
    // Only Objective-C has these two.
    @objc(enumeratorForChangeHistoryFetchRequest:error:) public func _changes(_ request: CNChangeHistoryFetchRequest) throws -> CNFetchResult {
        let (events, now) = try changes(request); return CNFetchResult((events as NSArray).objectEnumerator(), now)
    }
    @objc(enumeratorForContactFetchRequest:error:) public func _contacts(_ request: CNContactFetchRequest) throws -> CNFetchResult {
        var all: [CNContact] = []; try enumerateContacts(with: request) { contact, _ in all.append(contact) }
        return CNFetchResult((all as NSArray).objectEnumerator(), mark())
    }
    #endif
}
