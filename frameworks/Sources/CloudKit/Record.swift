@_exported import CoreLocation
@_exported import Foundation
@_exported import UniformTypeIdentifiers  // CKAsset.contentType
import FoundationAdditions

public let CKCurrentUserDefaultName = "__defaultOwner__"
public let CKRecordNameZoneWideShare = "cloudkit.zoneshare"

/// What a field can hold.
public protocol CKRecordValueProtocol {}
public typealias CKRecordValue = CKRecordValueProtocol
/// What a field holds: always one of Foundation's or CloudKit's classes. So a number can be read as any type that it fits, whichever it was set with.
public protocol __CKRecordObjCValue: NSObjectProtocol, CKRecordValueProtocol {}
extension String: CKRecordValueProtocol {}
extension Bool: CKRecordValueProtocol {}
extension Int: CKRecordValueProtocol {}
extension Int8: CKRecordValueProtocol {}
extension Int16: CKRecordValueProtocol {}
extension Int32: CKRecordValueProtocol {}
extension Int64: CKRecordValueProtocol {}
extension UInt: CKRecordValueProtocol {}
extension UInt8: CKRecordValueProtocol {}
extension UInt16: CKRecordValueProtocol {}
extension UInt32: CKRecordValueProtocol {}
extension UInt64: CKRecordValueProtocol {}
extension Double: CKRecordValueProtocol {}
extension Float: CKRecordValueProtocol {}
extension Date: CKRecordValueProtocol {}
extension Data: CKRecordValueProtocol {}
extension Array: CKRecordValueProtocol where Element: CKRecordValueProtocol {}
extension NSString: __CKRecordObjCValue {}
extension NSNumber: __CKRecordObjCValue {}
extension NSArray: __CKRecordObjCValue {}
extension NSDate: __CKRecordObjCValue {}
extension NSData: __CKRecordObjCValue {}
extension CLLocation: __CKRecordObjCValue {}
extension CKRecord.Reference: __CKRecordObjCValue {}
extension CKAsset: __CKRecordObjCValue {}

public class CKAsset: NSObject, @unchecked Sendable {
    public let fileURL: URL?
    public init(fileURL: URL) { self.fileURL = fileURL }
}

public class CKRecordZone: NSObject, NSCopying, @unchecked Sendable {
    public typealias ID = CKRecordZoneID
    public struct Capabilities: OptionSet, Sendable {
        public let rawValue: UInt
        public init(rawValue: UInt) { self.rawValue = rawValue }
        public static let fetchChanges = Capabilities(rawValue: 1), atomic = Capabilities(rawValue: 2), sharing = Capabilities(rawValue: 4), zoneWideSharing = Capabilities(rawValue: 8)
    }
    public let zoneID: ID
    /// The share of the whole zone, in a zone that comes from the database.
    public internal(set) var share: CKRecord.Reference?
    public var encryptionScope = EncryptionScope.perRecord
    public var capabilities: Capabilities { zoneID.zoneName == ID.defaultZoneName ? [] : [.fetchChanges, .atomic, .sharing, .zoneWideSharing] }
    public init(zoneName: String) { zoneID = ID(zoneName: zoneName) }
    public init(zoneID: ID) { self.zoneID = zoneID }
    public class func `default`() -> CKRecordZone { CKRecordZone(zoneID: .default) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CKRecordZone)?.zoneID == zoneID }
    public override var hash: Int { zoneID.hash }
}

// These have the names that they have in Objective-C, because an archive can't find a class that is inside another one.
public class CKRecordZoneID: NSObject, NSCopying, NSSecureCoding, @unchecked Sendable {
    public let zoneName: String, ownerName: String
    public static let defaultZoneName = "_defaultZone"
    public static let `default` = CKRecordZoneID(zoneName: defaultZoneName)
    public init(zoneName: String = defaultZoneName, ownerName: String = CKCurrentUserDefaultName) { self.zoneName = zoneName; self.ownerName = ownerName }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(zoneName as NSString, forKey: "zoneName"); coder.encode(ownerName as NSString, forKey: "ownerName") }
    public required init?(coder: NSCoder) {
        guard let name = coder.decodeObject(of: NSString.self, forKey: "zoneName"), let owner = coder.decodeObject(of: NSString.self, forKey: "ownerName") else { return nil }
        zoneName = name as String; ownerName = owner as String
    }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CKRecordZoneID).map { $0.zoneName == zoneName && $0.ownerName == ownerName } ?? false }
    public override var hash: Int { zoneName.hashValue }
    public override var description: String { "<CKRecordZoneID: zoneName=\(zoneName), ownerName=\(ownerName)>" }
}
public class CKRecordID: NSObject, NSCopying, NSSecureCoding, _PredicateComparable, @unchecked Sendable {
    public let recordName: String, zoneID: CKRecordZone.ID
    public init(recordName: String = UUID().uuidString, zoneID: CKRecordZone.ID = .default) { self.recordName = recordName; self.zoneID = zoneID }
    public convenience init(recordName: String) { self.init(recordName: recordName, zoneID: .default) }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(recordName as NSString, forKey: "recordName"); coder.encode(zoneID, forKey: "zoneID") }
    public required init?(coder: NSCoder) {
        guard let name = coder.decodeObject(of: NSString.self, forKey: "recordName"), let zone = coder.decodeObject(of: CKRecordZone.ID.self, forKey: "zoneID") else { return nil }
        recordName = name as String; zoneID = zone
    }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CKRecordID).map { $0.recordName == recordName && $0.zoneID == zoneID } ?? false }
    public override var hash: Int { recordName.hashValue }
    public override var description: String { "<CKRecordID: recordName=\(recordName), zoneID=\(zoneID.zoneName):\(zoneID.ownerName)>" }
    public var _predicateValue: AnyHashable { [recordName, zoneID.zoneName] }
    #if SIM_OBJC_RUNTIME
    @objc func simPredicateValue() -> Any { self }
    #endif
}
public class CKReference: NSObject, NSCopying, NSSecureCoding, _PredicateComparable, @unchecked Sendable {
    public let recordID: CKRecordID, action: CKRecord.ReferenceAction
    public init(recordID: CKRecordID, action: CKRecord.ReferenceAction) { self.recordID = recordID; self.action = action }
    public convenience init(record: CKRecord, action: CKRecord.ReferenceAction) { self.init(recordID: record.recordID, action: action) }
    public static var supportsSecureCoding: Bool { true }
    public func encode(with coder: NSCoder) { coder.encode(recordID, forKey: "recordID"); coder.encode(Int(action.rawValue), forKey: "action") }
    public required init?(coder: NSCoder) {
        guard let id = coder.decodeObject(of: CKRecordID.self, forKey: "recordID") else { return nil }
        recordID = id; action = CKRecord.ReferenceAction(rawValue: UInt(coder.decodeInteger(forKey: "action"))) ?? .none
    }
    public func copy(with zone: NSZone? = nil) -> Any { self }
    public override func isEqual(_ object: Any?) -> Bool { (object as? CKReference)?.recordID == recordID }
    public override var hash: Int { recordID.hash }
    public var _predicateValue: AnyHashable { recordID._predicateValue }
    #if SIM_OBJC_RUNTIME
    @objc func simPredicateValue() -> Any { recordID }
    #endif
}

public protocol CKRecordKeyValueSetting: AnyObject {
    func object(forKey key: CKRecord.FieldKey) -> (any __CKRecordObjCValue)?
    func setObject(_ object: CKRecordValue?, forKey key: CKRecord.FieldKey)
    func allKeys() -> [CKRecord.FieldKey]
    func changedKeys() -> [CKRecord.FieldKey]
}

extension CKRecordKeyValueSetting {
    public subscript(key: CKRecord.FieldKey) -> (any __CKRecordObjCValue)? {
        get { object(forKey: key) }
        set { setObject(newValue, forKey: key) }
    }
    @_disfavoredOverload public subscript(key: CKRecord.FieldKey) -> (any CKRecordValueProtocol)? {
        get { object(forKey: key) }
        set { setObject(newValue, forKey: key) }
    }
    /// With a type to go by, a number comes in the type that is asked for.
    @_disfavoredOverload public subscript<T: CKRecordValueProtocol>(key: CKRecord.FieldKey) -> T? {
        get { Stored.value(object(forKey: key).map(Stored.plain)) }
        set { setObject(newValue, forKey: key) }
    }
}

open class CKRecord: NSObject, NSCopying, NSSecureCoding, CKRecordKeyValueSetting, @unchecked Sendable {
    public typealias RecordType = String
    public typealias FieldKey = String

    public enum SystemType {
        public static let userRecord = "Users", share = "cloudkit.share"
    }
    public enum SystemFieldKey {
        public static let recordID = "___recordID", parent = "___parent", share = "___share", creatorUserRecordID = "___createdBy"
        public static let creationDate = "___createTime", lastModifiedUserRecordID = "___modifiedBy", modificationDate = "___modTime"
    }

    public typealias ID = CKRecordID

    public enum ReferenceAction: UInt, Codable, Sendable { case none, deleteSelf }
    public typealias Reference = CKReference

    public let recordType: RecordType, recordID: ID
    public internal(set) var recordChangeTag: String?
    public internal(set) var creationDate: Date?, modificationDate: Date?
    public internal(set) var creatorUserRecordID: ID?, lastModifiedUserRecordID: ID?
    public var parent: Reference? { didSet { changed.insert("___parent") } }
    /// The share that this record is the root of.
    public internal(set) var share: Reference? { didSet { changed.insert("___share") } }
    var fields: [String: CKRecordValue] = [:], changed: Set<String> = [], encrypted: Set<String> = []

    public init(recordType: RecordType, recordID: ID = ID()) { self.recordType = recordType; self.recordID = recordID; super.init() }
    public convenience init(recordType: RecordType, zoneID: CKRecordZone.ID) { self.init(recordType: recordType, recordID: ID(zoneID: zoneID)) }

    public func object(forKey key: FieldKey) -> (any __CKRecordObjCValue)? { fields[key].map(Stored.object) }
    public func setObject(_ object: CKRecordValue?, forKey key: FieldKey) {
        if !(key.first.map { $0.isLetter || $0 == "_" } ?? false) { fatalError("\"\(key)\" can't be the name of a field") }
        fields[key] = object.map(Stored.plain); changed.insert(key); encrypted.remove(key)
    }
    /*override*/ public func value(forKey key: String) -> Any? { object(forKey: key) }
    /*override*/ public func setValue(_ value: Any?, forKey key: String) { setObject(value as? CKRecordValue, forKey: key) }
    public func allKeys() -> [FieldKey] { fields.keys.filter { !$0.hasPrefix("___") }.sorted() }
    public func changedKeys() -> [FieldKey] { changed.filter { !$0.hasPrefix("___") }.sorted() }
    /// Not encrypted here, because nothing leaves the machine. It has the keys that were set through it.
    public var encryptedValues: CKRecordKeyValueSetting { Encrypted(record: self) }
    private final class Encrypted: CKRecordKeyValueSetting {
        let record: CKRecord
        init(record: CKRecord) { self.record = record }
        func object(forKey key: FieldKey) -> (any __CKRecordObjCValue)? { record.object(forKey: key) }
        func setObject(_ object: CKRecordValue?, forKey key: FieldKey) { record.setObject(object, forKey: key); record.encrypted.insert(key) }
        func allKeys() -> [FieldKey] { record.allKeys().filter(record.encrypted.contains) }
        func changedKeys() -> [FieldKey] { record.changedKeys().filter(record.encrypted.contains) }
    }
    public func setParent(_ parent: CKRecord?) { self.parent = parent.map { Reference(record: $0, action: .none) } }
    public func setParent(_ parentID: ID?) { parent = parentID.map { Reference(recordID: $0, action: .none) } }

    public func copy(with zone: NSZone? = nil) -> Any { copy(keys: nil) }
    func copy(keys: [String]?) -> CKRecord {
        settle()
        let new = CKRecord.make(recordType, recordID)
        new.takeSystemFields(of: self)
        new.fields = keys.map { keys in fields.filter { keys.contains($0.key) || $0.key.hasPrefix("___") } } ?? fields
        new.parent = parent; new.share = share; new.changed = changed; new.encrypted = encrypted
        return new
    }
    /// An object of the class for this type of record.
    static func make(_ type: RecordType, _ id: ID) -> CKRecord { type == SystemType.share ? CKShare(id) : CKRecord(recordType: type, recordID: id) }
    /// Puts what a subclass keeps in properties into the fields. Fields that start with "___" are never shown to the app.
    func settle() {}
    func takeSystemFields(of other: CKRecord) {
        if let link = other.fields["___url"] { fields["___url"] = link }
        recordChangeTag = other.recordChangeTag; creationDate = other.creationDate; modificationDate = other.modificationDate
        creatorUserRecordID = other.creatorUserRecordID; lastModifiedUserRecordID = other.lastModifiedUserRecordID
    }

    public static var supportsSecureCoding: Bool { true }
    public func encodeSystemFields(with coder: NSCoder) { encode(copy(keys: []), coder) }
    public func encode(with coder: NSCoder) { encode(self, coder) }
    private func encode(_ record: CKRecord, _ coder: NSCoder) { coder.encode(try! PropertyListEncoder().encode(Stored.Record(record)) as NSData, forKey: "record") }
    public required convenience init?(coder: NSCoder) {
        guard let data = coder.decodeObject(of: NSData.self, forKey: "record"), let stored = try? PropertyListDecoder().decode(Stored.Record.self, from: data as Data) else { return nil }
        let record = stored.record
        self.init(recordType: record.recordType, recordID: record.recordID)
        take(record)
    }
    func take(_ record: CKRecord) { takeSystemFields(of: record); fields = record.fields; parent = record.parent; share = record.share; changed = record.changed; encrypted = record.encrypted }
    public override var description: String {
        "<CKRecord: \(recordType) \(recordID.recordName)" + fields.filter { !$0.key.hasPrefix("___") }.sorted { $0.key < $1.key }.map { " \($0.key)=\($0.value)" }.joined() + ">"
    }
}

/// Records as they are written to a file.
enum Stored: Codable {
    case text(String), integer(Int64), number(Double), flag(Bool), date(Date), data(Data), asset(String), list([Stored])
    case reference(name: String, zone: String, owner: String, action: CKRecord.ReferenceAction)
    case place(latitude: Double, longitude: Double, altitude: Double, accuracy: Double, verticalAccuracy: Double, course: Double, speed: Double, time: Date)

    struct Record: Codable {
        var type: String, name: String, zone: String, owner: String, tag: String?, created: Date?, modified: Date?, creator: String?, modifier: String?
        var fields: [String: Stored], parent: Stored?, share: Stored?, changed: [String]?, encrypted: [String]?

        init(_ record: CKRecord) {
            record.settle(); type = record.recordType; name = record.recordID.recordName; zone = record.recordID.zoneID.zoneName; owner = record.recordID.zoneID.ownerName
            tag = record.recordChangeTag; created = record.creationDate; modified = record.modificationDate
            creator = record.creatorUserRecordID?.recordName; modifier = record.lastModifiedUserRecordID?.recordName
            fields = record.fields.mapValues(Stored.init); parent = record.parent.map(Stored.init); share = record.share.map(Stored.init); changed = record.changed.isEmpty ? nil : record.changed.sorted()
            encrypted = record.encrypted.isEmpty ? nil : record.encrypted.sorted()
        }
        var record: CKRecord {
            let record = CKRecord.make(type, .init(recordName: name, zoneID: .init(zoneName: zone, ownerName: owner)))
            record.recordChangeTag = tag; record.creationDate = created; record.modificationDate = modified
            record.creatorUserRecordID = creator.map { .init(recordName: $0) }; record.lastModifiedUserRecordID = modifier.map { .init(recordName: $0) }
            record.fields = fields.mapValues(\.value); record.parent = parent?.value as? CKRecord.Reference; record.share = share?.value as? CKRecord.Reference; record.changed = Set(changed ?? []); record.encrypted = Set(encrypted ?? [])
            return record
        }
    }

    init(_ value: CKRecordValue) {
        switch value {
        case let value as String: self = .text(value)
        case let value as Bool: self = .flag(value)
        case let value as Double: self = .number(value)
        case let value as Float: self = .number(Double(value))
        case let value as any BinaryInteger: self = .integer(Int64(truncatingIfNeeded: value))
        case let value as Date: self = .date(value)
        case let value as Data: self = .data(value)
        case let value as CKAsset: self = .asset(value.fileURL?.path ?? "")
        case let value as CKRecord.Reference:
            self = .reference(name: value.recordID.recordName, zone: value.recordID.zoneID.zoneName, owner: value.recordID.zoneID.ownerName, action: value.action)
        case let value as CLLocation:
            self = .place(latitude: value.coordinate.latitude, longitude: value.coordinate.longitude, altitude: value.altitude, accuracy: value.horizontalAccuracy,
                          verticalAccuracy: value.verticalAccuracy, course: value.course, speed: value.speed, time: value.timestamp)
        case let value as [any CKRecordValueProtocol]: self = .list(value.map(Stored.init))
        default: fatalError("A field can't hold a \(type(of: value))")
        }
    }
    var value: CKRecordValue {
        switch self {
        case .text(let value): return value
        case .integer(let value): return Int(value)
        case .number(let value): return value
        case .flag(let value): return value
        case .date(let value): return value
        case .data(let value): return value
        case .asset(let path): return CKAsset(fileURL: URL(fileURLWithPath: path))
        case .reference(let name, let zone, let owner, let action): return CKRecord.Reference(recordID: .init(recordName: name, zoneID: .init(zoneName: zone, ownerName: owner)), action: action)
        case .place(let latitude, let longitude, let altitude, let accuracy, let verticalAccuracy, let course, let speed, let time):
            return CLLocation(coordinate: .init(latitude: latitude, longitude: longitude), altitude: altitude, horizontalAccuracy: accuracy, verticalAccuracy: verticalAccuracy, course: course,
                              courseAccuracy: -1, speed: speed, speedAccuracy: -1, timestamp: time)
        case .list(let items):
            // A list has one type, as it had when it was set.
            let values = items.map(\.value)
            func all<T: CKRecordValueProtocol>(_: T.Type) -> CKRecordValue? { values.first is T ? values as? [T] : nil }
            return all(Int.self) ?? all(Double.self) ?? all(Bool.self) ?? all(Date.self) ?? all(Data.self) ?? all(CKRecord.Reference.self) ?? all(CKAsset.self) ?? all(CLLocation.self)
                ?? values as? [String] ?? [String]()
        }
    }

    /// The Swift value in Foundation's classes, and integers of every size as Int.
    static func plain(_ value: CKRecordValue) -> CKRecordValue {
        switch value {
        case let value as NSNumber:
            switch String(cString: value.objCType) {
            case "c", "B": return value.boolValue
            case "f", "d": return value.doubleValue
            default: return value.intValue
            }
        case let value as NSString: return value as String
        case let value as NSDate: return value as Date
        case let value as NSData: return value as Data
        case let value as NSArray: return Stored.list(value.compactMap { ($0 as? CKRecordValue).map { Stored(plain($0)) } }).value
        case let value as Float: return Double(value)
        case is Int, is Bool, is Double: return value
        case let value as any BinaryInteger: return Int(truncatingIfNeeded: value)
        default: return value
        }
    }
    /// A plain value as an object.
    static func object(_ value: CKRecordValue) -> any __CKRecordObjCValue {
        switch value {
        case let value as any __CKRecordObjCValue: return value
        case let value as Bool: return NSNumber(value: value)
        case let value as Int: return NSNumber(value: value)
        case let value as Double: return NSNumber(value: value)
        case let value as String: return NSString(string: value)
        case let value as Date: return NSDate(timeIntervalSinceReferenceDate: value.timeIntervalSinceReferenceDate)
        case let value as Data: return NSData(data: value)
        case let value as [any CKRecordValueProtocol]: return NSArray(array: value.map(object))
        default: fatalError("A field can't hold a \(type(of: value))")
        }
    }
    static func value<T: CKRecordValueProtocol>(_ value: CKRecordValue?) -> T? {
        guard let value else { return nil }
        if let value = value as? T { return value }
        let number: NSNumber
        switch value {
        case let value as Bool: number = NSNumber(value: value)
        case let value as Int: number = NSNumber(value: value)
        case let value as Double: number = NSNumber(value: value)
        case let value as String: return NSString(string: value) as? T
        default: return nil
        }
        switch T.self {
        case is Bool.Type: return number.boolValue as? T
        case is Double.Type: return number.doubleValue as? T
        case is Float.Type: return number.floatValue as? T
        case let type as any FixedWidthInteger.Type: return type.init(truncatingIfNeeded: number.int64Value) as? T
        default: return number as? T
        }
    }
}
