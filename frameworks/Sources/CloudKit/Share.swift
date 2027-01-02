import Foundation

/// A record that shares another one, or a whole zone. The stand-in for iCloud has one person, so nobody else can accept it, and its link leads nowhere.
open class CKShare: CKRecord, @unchecked Sendable {
  public enum SystemFieldKey {
    public static let title = "cloudkit.title", thumbnailImageData = "cloudkit.thumbnailImageData", shareType = "cloudkit.type"
  }
  private static let access = "___publicPermission", people = "___participants", requests = "___allowsAccessRequests", mine = "___ownPermission"
  private lazy var list: [Participant] = load()
  private var isLoaded = false

  init(_ id: CKRecord.ID) { super.init(recordType: SystemType.share, recordID: id) }
  public convenience init(rootRecord: CKRecord) { self.init(rootRecord: rootRecord, shareID: .init(recordName: "Share-" + UUID().uuidString, zoneID: rootRecord.recordID.zoneID)) }
  public convenience init(rootRecord: CKRecord, shareID: CKRecord.ID) { self.init(shareID); rootRecord.share = Reference(record: self, action: .none) }
  public convenience init(rootRecord: CKRecord, share: CKRecord.ID) { self.init(rootRecord: rootRecord, shareID: share) }
  /// Shares all of a zone.
  public convenience init(recordZoneID: CKRecordZone.ID) { self.init(.init(recordName: CKRecordNameZoneWideShare, zoneID: recordZoneID)) }
  public required convenience init?(coder: NSCoder) {
    guard let data = coder.decodeObject(of: NSData.self, forKey: "record"), let stored = try? PropertyListDecoder().decode(Stored.Record.self, from: data as Data), stored.type == SystemType.share else { return nil }
    let record = stored.record
    self.init(record.recordID); take(record)
  }

  /// The link to send. A share has one once it is saved.
  open var url: URL? { (fields["___url"] as? String).flatMap(URL.init(string:)) }
  open var publicPermission: ParticipantPermission {
    get { (fields[Self.access] as? Int).flatMap(ParticipantPermission.init) ?? .none }
    set { fields[Self.access] = newValue.rawValue; changed.insert(Self.access) }
  }
  open var allowsAccessRequests: Bool {
    get { fields[Self.requests] as? Bool ?? false }
    set { fields[Self.requests] = newValue; changed.insert(Self.requests) }
  }
  open var owner: Participant { list[0] }
  open var currentUserParticipant: Participant? { list.first }
  open var participants: [Participant] { list }
  open var blockedIdentities: [BlockedIdentity] { [] }
  open var requesters: [AccessRequester] { [] }
  /// Whoever is there already gets the new one's permission.
  open func addParticipant(_ participant: Participant) {
    if let old = list.first(where: { $0 == participant }) { if old.role != .owner { old.permission = participant.permission } } else { list.append(participant) }
  }
  open func removeParticipant(_ participant: Participant) { list.removeAll { $0 == participant && $0.role != .owner } }
  open func blockRequesters(_ requesters: [AccessRequester]) { _idle() }
  open func denyRequesters(_ requesters: [AccessRequester]) { _idle() }
  open func unblockIdentities(_ identities: [BlockedIdentity]) { _idle() }

  // MARK: Kept in fields
  struct Person: Codable { var email: String?, phone: String?, record: String?, permission: Int, role: Int, status: Int, added: Date? }
  private func load() -> [Participant] {
    isLoaded = true
    let me = Participant(); me.role = .owner; me.permission = (fields[Self.mine] as? Int).flatMap(ParticipantPermission.init) ?? .readWrite; me.acceptanceStatus = .accepted; me.dateAddedToShare = creationDate
    me.userIdentity.hasiCloudAccount = true; me.userIdentity.userRecordID = Store.user
    let others = (fields[Self.people] as? Data).flatMap { try? PropertyListDecoder().decode([Person].self, from: $0) } ?? []
    return [me] + others.map(Participant.init)
  }
  override func settle() {
    guard isLoaded else { return }
    // An app can set what the user may do, which its tests do to stand in for somebody else's share.
    let own = list[0].permission.rawValue
    if own != fields[Self.mine] as? Int ?? ParticipantPermission.readWrite.rawValue { fields[Self.mine] = own; changed.insert(Self.mine) }
    let encoder = PropertyListEncoder(); encoder.outputFormat = .binary
    guard let now = try? encoder.encode(list.dropFirst().map(\.person)), now != fields[Self.people] as? Data, list.count > 1 || fields[Self.people] != nil else { return }
    fields[Self.people] = now; changed.insert(Self.people)
  }

  /// The link that lets in this one person, once.
  @available(iOS 18.0, *) open func oneTimeURL(for participantID: Participant.ID) -> URL? {
    list.contains { $0.participantID == participantID } ? url.map { $0.appending(queryItems: [URLQueryItem(name: "participant", value: participantID)]) } : nil
  }

  open class Participant: NSObject, NSCopying, Identifiable, @unchecked Sendable {
    public typealias ID = String
    /// Stays the same as long as the person is among the share's participants.
    open var participantID: String { let p = person; return p.record ?? p.email ?? p.phone ?? "__owner__" }
    public var id: ID { participantID }
    open internal(set) var acceptanceStatus = ParticipantAcceptanceStatus.pending
    open internal(set) var userIdentity = CKUserIdentity()
    open var permission = ParticipantPermission.readOnly, role = ParticipantRole.privateUser
    open internal(set) var dateAddedToShare: Date?, isApprovedRequester = false
    override init() { super.init() }
    convenience init(_ info: CKUserIdentity.LookupInfo) { self.init(); userIdentity.lookupInfo = info; userIdentity.userRecordID = info.userRecordID; userIdentity.hasiCloudAccount = true }
    convenience init(_ person: Person) {
      let info = CKUserIdentity.LookupInfo(); info.emailAddress = person.email; info.phoneNumber = person.phone; info.userRecordID = person.record.map { CKRecord.ID(recordName: $0) }
      self.init(info); permission = .init(rawValue: person.permission) ?? .readOnly; role = .init(rawValue: person.role) ?? .privateUser; acceptanceStatus = .init(rawValue: person.status) ?? .pending; dateAddedToShare = person.added
    }
    public typealias ID = String
    /// The same each time the share is fetched: the person's own account, mail address or number.
    public final var participantID: ID { let p = person; return p.record ?? p.email ?? p.phone ?? "_" }
    var person: Person {
      let info = userIdentity.lookupInfo
      return Person(email: info?.emailAddress, phone: info?.phoneNumber, record: userIdentity.userRecordID?.recordName, permission: permission.rawValue, role: role.rawValue, status: acceptanceStatus.rawValue, added: dateAddedToShare)
    }
    /// Someone whom a link that works once lets in.
    public class func oneTimeURLParticipant() -> Participant { Participant(CKUserIdentity.LookupInfo(userRecordID: .init(recordName: "_" + UUID().uuidString))) }
    open func copy(with zone: NSZone? = nil) -> Any { let new = Participant(person); new.userIdentity = userIdentity; return new }
    open override func isEqual(_ object: Any?) -> Bool {
      guard let other = object as? Participant else { return false }
      let a = person, b = other.person; return a.email == b.email && a.phone == b.phone && a.record == b.record
    }
    open override var hash: Int { var h = Hasher(); let p = person; h.combine(p.email); h.combine(p.phone); h.combine(p.record); return h.finalize() }
  }

  /// The link that lets in one person whom oneTimeURLParticipant() made, once the share is saved.
  public func oneTimeURL(for participantID: Participant.ID) -> URL? {
    guard let url, let one = participants.first(where: { $0.participantID == participantID })?.person, participantID != owner.participantID, one.email == nil, one.phone == nil else { return nil }
    return URL(string: url.absoluteString + "#" + participantID)
  }

  /// What a link leads to.
  open class Metadata: NSObject, @unchecked Sendable {
    public let share: CKShare, rootRecord: CKRecord?, hierarchicalRootRecordID: CKRecord.ID?, containerIdentifier: String
    init(_ share: CKShare, root: CKRecord?, container: String) { self.share = share; rootRecord = root; hierarchicalRootRecordID = root?.recordID; containerIdentifier = container }
    open var rootRecordID: CKRecord.ID { hierarchicalRootRecordID ?? share.recordID }
    open var ownerIdentity: CKUserIdentity { share.owner.userIdentity }
    open var participantRole: ParticipantRole { .owner }
    open var participantPermission: ParticipantPermission { .readWrite }
    open var participantStatus: ParticipantAcceptanceStatus { .accepted }
  }
}

extension CKContainer {
  func metadata(at url: URL) throws -> CKShare.Metadata {
    guard let found = try privateCloudDatabase.store.share(at: url) else { throw CKError(.unknownItem, "There is no share at \(url)") }
    return CKShare.Metadata(found.share, root: found.root, container: containerIdentifier ?? "")
  }
  /// Everybody has an account, but only the simulator's own user ever answers.
  func participant(_ info: CKUserIdentity.LookupInfo) throws -> CKShare.Participant {
    if Store.setting == nil { throw CKError(.notAuthenticated, "This request requires an authenticated account") }
    return CKShare.Participant(info)
  }
  /// The owner is on the share already.
  func join(_ metadata: CKShare.Metadata) throws -> CKShare { metadata.share }

  @preconcurrency public func fetchShareMetadata(with url: URL, completionHandler: @escaping @Sendable (CKShare.Metadata?, (any Error)?) -> Void) { answer { let it = Result { try self.metadata(at: url) }; completionHandler(it.value, it.error) } }
  public func shareMetadata(for url: URL) async throws -> CKShare.Metadata { try metadata(at: url) }
  public func shareMetadatas(for urls: [URL]) async throws -> [URL: Result<CKShare.Metadata, any Error>] { each(urls, metadata(at:)) }
  @preconcurrency public func fetchShareMetadatas(for urls: [URL], completionHandler: @escaping @Sendable (Result<[URL: Result<CKShare.Metadata, any Error>], any Error>) -> Void) { answer { completionHandler(.success(self.each(urls, self.metadata(at:)))) } }
  @preconcurrency public func accept(_ metadata: CKShare.Metadata, completionHandler: @escaping @Sendable (CKShare?, (any Error)?) -> Void) { answer { let it = Result { try self.join(metadata) }; completionHandler(it.value, it.error) } }
  public func accept(_ metadata: CKShare.Metadata) async throws -> CKShare { try join(metadata) }
  public func accept(_ metadatas: [CKShare.Metadata]) async throws -> [CKShare.Metadata: Result<CKShare, any Error>] { each(metadatas, join) }
  @preconcurrency public func accept(_ metadatas: [CKShare.Metadata], completionHandler: @escaping @Sendable (Result<[CKShare.Metadata: Result<CKShare, any Error>], any Error>) -> Void) { answer { completionHandler(.success(self.each(metadatas, self.join))) } }

  @preconcurrency public func fetchShareParticipant(withEmailAddress address: String, completionHandler: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { find(.init(emailAddress: address), completionHandler) }
  @preconcurrency public func fetchShareParticipant(withPhoneNumber number: String, completionHandler: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { find(.init(phoneNumber: number), completionHandler) }
  @preconcurrency public func fetchShareParticipant(withUserRecordID id: CKRecord.ID, completionHandler: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { find(.init(userRecordID: id), completionHandler) }
  public func shareParticipant(forEmailAddress address: String) async throws -> CKShare.Participant { try participant(.init(emailAddress: address)) }
  public func shareParticipant(forPhoneNumber number: String) async throws -> CKShare.Participant { try participant(.init(phoneNumber: number)) }
  public func shareParticipant(forUserRecordID id: CKRecord.ID) async throws -> CKShare.Participant { try participant(.init(userRecordID: id)) }
  public func shareParticipants(for infos: [CKUserIdentity.LookupInfo]) async throws -> [CKUserIdentity.LookupInfo: Result<CKShare.Participant, any Error>] { each(infos, participant) }
  public func shareParticipants(forEmailAddresses all: [String]) async throws -> [String: Result<CKShare.Participant, any Error>] { each(all) { try self.participant(.init(emailAddress: $0)) } }
  public func shareParticipants(forPhoneNumbers all: [String]) async throws -> [String: Result<CKShare.Participant, any Error>] { each(all) { try self.participant(.init(phoneNumber: $0)) } }
  public func shareParticipants(forUserRecordIDs all: [CKRecord.ID]) async throws -> [CKRecord.ID: Result<CKShare.Participant, any Error>] { each(all) { try self.participant(.init(userRecordID: $0)) } }
  @preconcurrency public func fetchShareParticipants(forEmailAddresses all: [String], completionHandler: @escaping @Sendable (Result<[String: Result<CKShare.Participant, any Error>], any Error>) -> Void) { answer { completionHandler(.success(self.each(all) { try self.participant(.init(emailAddress: $0)) })) } }
  @preconcurrency public func fetchShareParticipants(forPhoneNumbers all: [String], completionHandler: @escaping @Sendable (Result<[String: Result<CKShare.Participant, any Error>], any Error>) -> Void) { answer { completionHandler(.success(self.each(all) { try self.participant(.init(phoneNumber: $0)) })) } }
  @preconcurrency public func fetchShareParticipants(forUserRecordIDs all: [CKRecord.ID], completionHandler: @escaping @Sendable (Result<[CKRecord.ID: Result<CKShare.Participant, any Error>], any Error>) -> Void) { answer { completionHandler(.success(self.each(all) { try self.participant(.init(userRecordID: $0)) })) } }

  private func find(_ info: CKUserIdentity.LookupInfo, _ done: @escaping @Sendable (CKShare.Participant?, (any Error)?) -> Void) { answer { let it = Result { try self.participant(info) }; done(it.value, it.error) } }
  private func each<K: Hashable, V>(_ keys: [K], _ work: (K) throws -> V) -> [K: Result<V, any Error>] { Dictionary(keys.map { key in (key, Result { try work(key) }) }) { $1 } }
}
extension CKUserIdentity.LookupInfo {
  public static func lookupInfos(withEmails emails: [String]) -> [CKUserIdentity.LookupInfo] { emails.map { .init(emailAddress: $0) } }
  public static func lookupInfos(withPhoneNumbers numbers: [String]) -> [CKUserIdentity.LookupInfo] { numbers.map { .init(phoneNumber: $0) } }
  public static func lookupInfos(with ids: [CKRecord.ID]) -> [CKUserIdentity.LookupInfo] { ids.map { .init(userRecordID: $0) } }
}

// MARK: Operations
open class CKFetchShareMetadataOperation: CKOperation, @unchecked Sendable {
  open var shareURLs: [URL]?, shouldFetchRootRecord = false, rootRecordDesiredKeys: [CKRecord.FieldKey]?
  open var perShareMetadataBlock: ((URL, CKShare.Metadata?, (any Error)?) -> Void)?, fetchShareMetadataCompletionBlock: (((any Error)?) -> Void)?
  open var perShareMetadataResultBlock: ((URL, Result<CKShare.Metadata, any Error>) -> Void)?, fetchShareMetadataResultBlock: ((Result<Void, any Error>) -> Void)?
  public override init() { super.init() }
  public convenience init(shareURLs: [URL]) { self.init(); self.shareURLs = shareURLs }
  override func finish(with error: CKError?) {
    var errors: [URL: any Error] = [:]
    if error == nil { for url in shareURLs ?? [] { let it = Result { try (configuration.container ?? .default()).metadata(at: url) }; errors[url] = it.error; perShareMetadataResultBlock?(url, it); perShareMetadataBlock?(url, it.value, it.error) } }
    let error = error ?? partial(errors); fetchShareMetadataResultBlock?(error.map { .failure($0) } ?? .success(())); fetchShareMetadataCompletionBlock?(error)
  }
}
open class CKAcceptSharesOperation: CKOperation, @unchecked Sendable {
  open var shareMetadatas: [CKShare.Metadata]?
  open var perShareCompletionBlock: ((CKShare.Metadata, CKShare?, (any Error)?) -> Void)?, acceptSharesCompletionBlock: (((any Error)?) -> Void)?
  open var perShareResultBlock: ((CKShare.Metadata, Result<CKShare, any Error>) -> Void)?, acceptSharesResultBlock: ((Result<Void, any Error>) -> Void)?
  public override init() { super.init() }
  public convenience init(shareMetadatas: [CKShare.Metadata]) { self.init(); self.shareMetadatas = shareMetadatas }
  override func finish(with error: CKError?) {
    var errors: [CKShare.Metadata: any Error] = [:]
    if error == nil { for one in shareMetadatas ?? [] { let it = Result { try (configuration.container ?? .default()).join(one) }; errors[one] = it.error; perShareResultBlock?(one, it); perShareCompletionBlock?(one, it.value, it.error) } }
    let error = error ?? partial(errors); acceptSharesResultBlock?(error.map { .failure($0) } ?? .success(())); acceptSharesCompletionBlock?(error)
  }
}
open class CKFetchShareParticipantsOperation: CKOperation, @unchecked Sendable {
  open var userIdentityLookupInfos: [CKUserIdentity.LookupInfo]?
  open var shareParticipantFetchedBlock: ((CKShare.Participant) -> Void)?, fetchShareParticipantsCompletionBlock: (((any Error)?) -> Void)?
  open var perShareParticipantResultBlock: ((CKUserIdentity.LookupInfo, Result<CKShare.Participant, any Error>) -> Void)?, fetchShareParticipantsResultBlock: ((Result<Void, any Error>) -> Void)?
  public override init() { super.init() }
  public convenience init(userIdentityLookupInfos: [CKUserIdentity.LookupInfo]) { self.init(); self.userIdentityLookupInfos = userIdentityLookupInfos }
  override func finish(with error: CKError?) {
    var errors: [CKUserIdentity.LookupInfo: any Error] = [:]
    if error == nil { for one in userIdentityLookupInfos ?? [] { let it = Result { try (configuration.container ?? .default()).participant(one) }; errors[one] = it.error; perShareParticipantResultBlock?(one, it); it.value.map { shareParticipantFetchedBlock?($0) } } }
    let error = error ?? partial(errors); fetchShareParticipantsResultBlock?(error.map { .failure($0) } ?? .success(())); fetchShareParticipantsCompletionBlock?(error)
  }
}
