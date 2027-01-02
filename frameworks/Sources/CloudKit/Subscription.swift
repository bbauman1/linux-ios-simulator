import Foundation
import FoundationAdditions

/// Subscriptions are saved and listed. Nothing pushes from here, so no notification comes for one.
public class CKSubscription: NSObject, NSCopying, @unchecked Sendable {
    public typealias ID = String
    public enum SubscriptionType: Int, Sendable { case query = 1, recordZone, database }

    public class NotificationInfo: NSObject, NSCopying, @unchecked Sendable {
        public var alertBody: String?, alertLocalizationKey: String?, alertLocalizationArgs: [CKRecord.FieldKey]?, alertActionLocalizationKey: String?, alertLaunchImage: String?
        public var title: String?, titleLocalizationKey: String?, titleLocalizationArgs: [CKRecord.FieldKey]?
        public var subtitle: String?, subtitleLocalizationKey: String?, subtitleLocalizationArgs: [CKRecord.FieldKey]?
        public var soundName: String?, desiredKeys: [CKRecord.FieldKey]?, category: String?, collapseIDKey: String?
        public var shouldBadge = false, shouldSendContentAvailable = false, shouldSendMutableContent = false
        public override init() { super.init() }
        public convenience init(alertBody: String? = nil, title: String? = nil, subtitle: String? = nil, soundName: String? = nil, desiredKeys: [CKRecord.FieldKey]? = nil,
                                shouldBadge: Bool = false, shouldSendContentAvailable: Bool = false, shouldSendMutableContent: Bool = false, category: String? = nil) {
            self.init()
            self.alertBody = alertBody; self.title = title; self.subtitle = subtitle; self.soundName = soundName; self.desiredKeys = desiredKeys; self.category = category
            self.shouldBadge = shouldBadge; self.shouldSendContentAvailable = shouldSendContentAvailable; self.shouldSendMutableContent = shouldSendMutableContent
        }
        public func copy(with zone: NSZone? = nil) -> Any { self }
    }

    public let subscriptionID: ID, subscriptionType: SubscriptionType
    public var notificationInfo: NotificationInfo?
    init(_ id: ID, _ type: SubscriptionType) { subscriptionID = id; subscriptionType = type }
    public func copy(with zone: NSZone? = nil) -> Any { self }

    var stored: Store.Subscription {
        let query = self as? CKQuerySubscription
        let zone = (self as? CKRecordZoneSubscription)?.zoneID ?? query?.zoneID
        return .init(id: subscriptionID, kind: "\(subscriptionType)", type: query?.recordType ?? (self as? CKRecordZoneSubscription)?.recordType ?? (self as? CKDatabaseSubscription)?.recordType,
                     zone: zone?.zoneName, predicate: query?.predicate._format, options: query?.querySubscriptionOptions.rawValue,
                     silent: notificationInfo?.shouldSendContentAvailable ?? false, alert: notificationInfo?.alertBody)
    }
    static func make(_ stored: Store.Subscription) -> CKSubscription {
        let new: CKSubscription, zone = stored.zone.map { CKRecordZone.ID(zoneName: $0) }
        switch stored.kind {
        case "query":
            let query = CKQuerySubscription(recordType: stored.type ?? "", predicate: NSPredicate(format: (stored.predicate ?? "TRUEPREDICATE").replacingOccurrences(of: "%", with: "%%")),
                                            subscriptionID: stored.id, options: .init(rawValue: stored.options ?? 0))
            query.zoneID = zone; new = query
        case "recordZone": let one = CKRecordZoneSubscription(zoneID: zone ?? .default, subscriptionID: stored.id); one.recordType = stored.type; new = one
        default: let all = CKDatabaseSubscription(subscriptionID: stored.id); all.recordType = stored.type; new = all
        }
        new.notificationInfo = NotificationInfo(alertBody: stored.alert, shouldSendContentAvailable: stored.silent)
        return new
    }
}
public class CKQuerySubscription: CKSubscription, @unchecked Sendable {
    public struct Options: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let firesOnRecordCreation = Options(rawValue: 1), firesOnRecordUpdate = Options(rawValue: 2)
        public static let firesOnRecordDeletion = Options(rawValue: 4), firesOnce = Options(rawValue: 8)
    }
    public let recordType: CKRecord.RecordType, predicate: NSPredicate, querySubscriptionOptions: Options
    public var zoneID: CKRecordZone.ID?
    public init(recordType: CKRecord.RecordType, predicate: NSPredicate, subscriptionID: CKSubscription.ID = UUID().uuidString, options: Options = []) {
        self.recordType = recordType; self.predicate = predicate; querySubscriptionOptions = options
        super.init(subscriptionID, .query)
    }
}
public class CKRecordZoneSubscription: CKSubscription, @unchecked Sendable {
    public let zoneID: CKRecordZone.ID
    public var recordType: CKRecord.RecordType?
    public init(zoneID: CKRecordZone.ID, subscriptionID: CKSubscription.ID = UUID().uuidString) { self.zoneID = zoneID; super.init(subscriptionID, .recordZone) }
}
public class CKDatabaseSubscription: CKSubscription, @unchecked Sendable {
    public var recordType: CKRecord.RecordType?
    public init(subscriptionID: CKSubscription.ID) { super.init(subscriptionID, .database) }
}

/// Reads the payload that CloudKit's pushes carry, for apps that are handed one.
public class CKNotification: NSObject, @unchecked Sendable {
    public enum NotificationType: Int, Sendable { case query = 1, recordZone, readNotification, database }
    public let notificationType: NotificationType, containerIdentifier: String?, subscriptionID: CKSubscription.ID?, alertBody: String?
    public let title: String?, subtitle: String?, soundName: String?, category: String?, alertLaunchImage: String?, badge: NSNumber?
    public let titleLocalizationKey: String?, subtitleLocalizationKey: String?, alertLocalizationKey: String?, alertActionLocalizationKey: String?
    public let titleLocalizationArgs: [String]?, subtitleLocalizationArgs: [String]?, alertLocalizationArgs: [String]?
    /// Whether the push had no room for everything.
    public let isPruned: Bool
    fileprivate let details: [AnyHashable: Any]

    public init?(fromRemoteNotificationDictionary payload: [AnyHashable: Any]) {
        guard let cloud = payload["ck"] as? [AnyHashable: Any] else { return nil }
        let kinds: [(String, NotificationType)] = [("qry", .query), ("fet", .recordZone), ("met", .database)]
        guard let (key, type) = kinds.first(where: { cloud[$0.0] != nil }), let details = cloud[key] as? [AnyHashable: Any] else { return nil }
        notificationType = type; self.details = details
        containerIdentifier = cloud["cid"] as? String; subscriptionID = details["sid"] as? String
        let aps = payload["aps"] as? [AnyHashable: Any] ?? [:], alert = aps["alert"] as? [AnyHashable: Any] ?? [:]
        alertBody = aps["alert"] as? String ?? alert["body"] as? String
        title = alert["title"] as? String; subtitle = alert["subtitle"] as? String; alertLaunchImage = alert["launch-image"] as? String
        titleLocalizationKey = alert["title-loc-key"] as? String; titleLocalizationArgs = alert["title-loc-args"] as? [String]
        subtitleLocalizationKey = alert["subtitle-loc-key"] as? String; subtitleLocalizationArgs = alert["subtitle-loc-args"] as? [String]
        alertLocalizationKey = alert["loc-key"] as? String; alertLocalizationArgs = alert["loc-args"] as? [String]
        alertActionLocalizationKey = alert["action-loc-key"] as? String
        soundName = aps["sound"] as? String; category = aps["category"] as? String; badge = (aps["badge"] as? Int).map { NSNumber(value: $0) }
        isPruned = (cloud["p"] as? Int).map { $0 != 0 } ?? false
    }
    fileprivate var zone: CKRecordZone.ID? { (details["zid"] as? String).map { .init(zoneName: $0, ownerName: details["zoid"] as? String ?? CKCurrentUserDefaultName) } }
}
public class CKQueryNotification: CKNotification, @unchecked Sendable {
    public enum Reason: Int, Sendable { case recordCreated = 1, recordUpdated, recordDeleted }
    public var queryNotificationReason: Reason { (details["fo"] as? Int).flatMap(Reason.init) ?? .recordCreated }
    public var recordID: CKRecord.ID? { (details["rid"] as? String).map { .init(recordName: $0, zoneID: zone ?? .default) } }
    /// The fields that the subscription's `desiredKeys` asked for
    public var recordFields: [String: any CKRecordValue]? { (details["af"] as? [String: Any])?.compactMapValues { ($0 as? any CKRecordValue).map { Stored.object(Stored.plain($0)) } } }
    public override init?(fromRemoteNotificationDictionary payload: [AnyHashable: Any]) { super.init(fromRemoteNotificationDictionary: payload); if notificationType != .query { return nil } }
}
public class CKRecordZoneNotification: CKNotification, @unchecked Sendable {
    public var recordZoneID: CKRecordZone.ID? { zone }
    public var databaseScope: CKDatabase.Scope { (details["dbs"] as? Int).flatMap(CKDatabase.Scope.init) ?? .private }
    public override init?(fromRemoteNotificationDictionary payload: [AnyHashable: Any]) { super.init(fromRemoteNotificationDictionary: payload); if notificationType != .recordZone { return nil } }
}
public class CKDatabaseNotification: CKNotification, @unchecked Sendable {
    public var databaseScope: CKDatabase.Scope { (details["dbs"] as? Int).flatMap(CKDatabase.Scope.init) ?? .private }
    public override init?(fromRemoteNotificationDictionary payload: [AnyHashable: Any]) { super.init(fromRemoteNotificationDictionary: payload); if notificationType != .database { return nil } }
}
