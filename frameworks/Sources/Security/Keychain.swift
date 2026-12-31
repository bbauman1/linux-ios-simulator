// The keychain: a property list in the app's own home folder, readable only by its owner. It is not encrypted, so it
// is for test data. Access groups and accessibility are stored and matched, but nothing is refused because of them.
@_implementationOnly import CSecurity
import Foundation
import Glibc

public let kSecRandomDefault: SecRandomRef? = nil
public final class SecRandomRef: Sendable {}

@discardableResult public func SecRandomCopyBytes(_ rnd: SecRandomRef?, _ count: Int, _ bytes: UnsafeMutableRawPointer) -> Int32 {
    sim_random(bytes, count) ? errSecSuccess : errSecIO
}

private typealias Item = [String: NSObject]

private struct Store {
    static let lock = NSLock()

    static var folder: URL {
        let home = ProcessInfo.processInfo.environment["CFFIXED_USER_HOME"].map { URL(fileURLWithPath: $0) }
            ?? FileManager.default.homeDirectoryForCurrentUser
        return home.appendingPathComponent("Library/Keychains")
    }

    /// Runs `body` on all items while no other thread or process uses them, and saves them if it returns true.
    static func withItems(_ body: (inout [Item]) -> (OSStatus, save: Bool)) -> OSStatus {
        lock.withLock {
            let folder = folder, file = folder.appendingPathComponent("simulator-keychain.plist")
            try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let guardFile = open(folder.appendingPathComponent("simulator-keychain.lock").path, O_CREAT | O_RDWR | O_CLOEXEC, 0o600)
            guard guardFile >= 0 else { return errSecNotAvailable }
            defer { close(guardFile) }
            flock(guardFile, LOCK_EX)
            var items: [Item] = []
            if let data = try? Data(contentsOf: file) {
                guard let saved = try? PropertyListSerialization.propertyList(from: data, format: nil) as? [[String: Any]] else {
                    return errSecInvalidKeychain  // saving now would erase what is there
                }
                items = saved.map { $0.compactMapValues(stored) }
            } else if FileManager.default.fileExists(atPath: file.path) {
                return errSecIO
            }
            let (status, save) = body(&items)
            guard save else { return status }
            do {
                let data = try PropertyListSerialization.data(fromPropertyList: items, format: .binary, options: 0)
                let temporary = folder.appendingPathComponent("simulator-keychain.new")
                unlink(temporary.path)
                let fd = open(temporary.path, O_CREAT | O_EXCL | O_WRONLY | O_CLOEXEC, 0o600)
                guard fd >= 0 else { return errSecIO }
                let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
                try handle.write(contentsOf: data)
                try handle.synchronize()
                return rename(temporary.path, file.path) == 0 ? status : errSecIO
            } catch {
                return errSecIO
            }
        }
    }
}

private func stored(_ value: Any) -> NSObject? {
    switch value {
    case let value as String: value as NSString
    case let value as Data: value as NSData
    case let value as Date: value as NSDate
    case let value as Bool: NSNumber(value: value)
    case let value as NSNumber: value
    case let value as Int: NSNumber(value: value)
    default: nil
    }
}

// Which attributes make an item unique, for each class.
private let primaryKeys: [String: [String]] = [
    "genp": ["acct", "svce", "agrp", "sync"],
    "inet": ["acct", "sdmn", "srvr", "ptcl", "atyp", "port", "path", "agrp", "sync"],
    "cert": ["issr", "slnr", "agrp", "sync"],
    "keys": ["kcls", "atag", "klbl", "type", "bsiz", "agrp", "sync"],
]

/// A query or a set of attributes, taken apart.
private struct Request {
    var kind: String?
    var attributes: Item = [:]
    var data: Data?
    var ref: AnyObject?
    var persistentRef: Data?
    var anySync = false
    var all = false
    var limit = 1
    var returns: Set<String> = []

    init?(_ dictionary: CFDictionary) {
        guard let entries = dictionary as? [String: Any] else { return nil }
        for (key, value) in entries {
            switch key {
            case "class": kind = value as? String
            case "v_Data":
                guard let bytes = value as? Data else { return nil }
                data = bytes
            case "v_Ref": ref = value as AnyObject
            case "v_PersistentRef": persistentRef = value as? Data
            case "m_Limit":
                if value as? String == "m_LimitAll" { all = true } else if let n = value as? Int { limit = n; all = n > 1 }
            case "r_Data", "r_Attributes", "r_Ref", "r_PersistentRef":
                if value as? Bool == true { returns.insert(key) }
            case "sync":
                if value as? String == "syna" { anySync = true } else { attributes["sync"] = NSNumber(value: value as? Bool ?? false) }
            case "accc":
                if let control = value as? SecAccessControl { attributes["pdmn"] = control.protection as NSString }
            case _ where key.hasPrefix("m_") || key.hasPrefix("u_") || key == "nleg": break
            default:
                guard let value = stored(value) else { return nil }
                attributes[key] = value
            }
        }
        if let ref {
            guard let (kind, extra, bytes) = describe(ref) else { return nil }
            self.kind = self.kind ?? kind
            attributes.merge(extra) { mine, _ in mine }
            data = bytes
        }
    }

    func matches(_ item: Item) -> Bool {
        if let kind, item["class"] as? NSString != kind as NSString { return false }
        if let persistentRef, item["persistentRef"] as? NSData != persistentRef as NSData { return false }
        if persistentRef == nil, !anySync, attributes["sync"] == nil, item["sync"] == NSNumber(value: true) { return false }
        return attributes.allSatisfy { key, value in
            guard let mine = item[key] else { return key == "sync" && value == NSNumber(value: false) }
            return mine.isEqual(value)
        }
    }
}

/// What the keychain stores for a certificate or key.
private func describe(_ ref: AnyObject) -> (String, Item, Data)? {
    switch ref {
    case let certificate as SecCertificate:
        let info = certificate.info
        return ("cert", ["labl": (info.summary ?? "") as NSString, "issr": info.issuer as NSData, "subj": info.subject as NSData,
                         "slnr": info.serial as NSData, "pkhh": digest(1, info.publicKey) as NSData], certificate.data)
    case let key as SecKey:
        return ("keys", ["type": (key.isRSA ? "42" : "73") as NSString, "kcls": (key.isPrivate ? "1" : "0") as NSString,
                         "bsiz": NSNumber(value: key.bits), "klbl": digest(1, key.publicData) as NSData], key.data)
    default: return nil
    }
}

private func makeRef(_ item: Item) -> AnyObject? {
    guard let data = (item["v_Data"] as? NSData).map({ $0 as Data }) else { return nil }
    switch (item["class"] as? NSString).map({ $0 as String }) {
    case "cert": return SecCertificate(data: data)
    case "keys": return SecKey(data: data, isRSA: item["type"] as? NSString == "42", isPrivate: item["kcls"] as? NSString == "1")
    default: return nil
    }
}

private func result(_ item: Item, _ returns: Set<String>) -> AnyObject? {
    let persistentRef = item["persistentRef"] as? NSData, data = item["v_Data"] as? NSData
    if returns.count == 1 {
        switch returns.first {
        case "r_Data": return data ?? NSData()
        case "r_Ref": return makeRef(item)
        case "r_PersistentRef": return persistentRef
        default: break
        }
    }
    var out: [String: Any] = returns.contains("r_Attributes") ? item.filter { $0.key != "persistentRef" && $0.key != "v_Data" } : [:]
    if returns.contains("r_Data") { out["v_Data"] = (data ?? NSData()) as Data }
    if returns.contains("r_PersistentRef") { out["v_PersistentRef"] = persistentRef.map { $0 as Data } }
    if returns.contains("r_Ref"), let ref = makeRef(item) { out["v_Ref"] = ref }
    out = out.mapValues { value in
        switch value {  // plain Swift values cast more predictably than NS objects
        case let value as NSString: value as String
        case let value as NSData: value as Data
        case let value as NSDate: value as Date
        default: value
        }
    }
    return out as NSDictionary
}

@discardableResult public func SecItemAdd(_ attributes: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    guard let request = Request(attributes), let kind = request.kind else { return errSecParam }
    guard let keys = primaryKeys[kind] else { return kind == "idnt" ? errSecUnimplemented : errSecNoSuchClass }
    var item = request.attributes
    item["class"] = kind as NSString
    item["v_Data"] = request.data.map { $0 as NSData }
    item["persistentRef"] = withUnsafeBytes(of: UUID().uuid) { Data($0) } as NSData
    item["cdat"] = NSDate(); item["mdat"] = item["cdat"]
    item["sync"] = item["sync"] ?? NSNumber(value: false)
    item["pdmn"] = item["pdmn"] ?? "ak" as NSString
    if kind == "genp" || kind == "inet" {
        item["acct"] = item["acct"] ?? "" as NSString
        if kind == "genp" { item["svce"] = item["svce"] ?? "" as NSString }
    }
    return Store.withItems { items in
        let exists = items.contains { old in
            old["class"] == item["class"] && keys.allSatisfy { old[$0].map { $0 as NSObject? } == item[$0].map { $0 as NSObject? } }
        }
        if exists { return (errSecDuplicateItem, false) }
        items.append(item)
        if !request.returns.isEmpty { result?.pointee = Security.result(item, request.returns) }
        return (errSecSuccess, true)
    }
}

@discardableResult public func SecItemCopyMatching(_ query: CFDictionary, _ result: UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus {
    guard let request = Request(query), request.kind != nil || request.persistentRef != nil else { return errSecParam }
    if request.kind == "idnt" { return errSecUnimplemented }
    return Store.withItems { items in
        var found = items.filter(request.matches)
        if request.limit > 1 { found = Array(found.prefix(request.limit)) }
        guard let first = found.first else { return (errSecItemNotFound, false) }
        if !request.returns.isEmpty {
            result?.pointee = request.all
                ? found.compactMap { Security.result($0, request.returns) } as NSArray
                : Security.result(first, request.returns)
        }
        return (errSecSuccess, false)
    }
}

@discardableResult public func SecItemUpdate(_ query: CFDictionary, _ attributesToUpdate: CFDictionary) -> OSStatus {
    guard let request = Request(query), let changes = Request(attributesToUpdate), request.kind != nil || request.persistentRef != nil,
          changes.kind == nil, changes.returns.isEmpty else { return errSecParam }
    return Store.withItems { items in
        let found = items.indices.filter { request.matches(items[$0]) }
        guard !found.isEmpty else { return (errSecItemNotFound, false) }
        var updated = items
        for i in found {
            updated[i].merge(changes.attributes) { $1 }
            if let data = changes.data { updated[i]["v_Data"] = data as NSData }
            updated[i]["mdat"] = NSDate()
            let keys = primaryKeys[(updated[i]["class"] as? NSString).map { $0 as String } ?? ""] ?? []
            let clash = updated.indices.contains { j in
                j != i && updated[j]["class"] == updated[i]["class"] && keys.allSatisfy { updated[j][$0] == updated[i][$0] }
            }
            if clash { return (errSecDuplicateItem, false) }
        }
        items = updated
        return (errSecSuccess, true)
    }
}

@discardableResult public func SecItemDelete(_ query: CFDictionary) -> OSStatus {
    guard let request = Request(query), request.kind != nil || request.persistentRef != nil else { return errSecParam }
    return Store.withItems { items in
        let before = items.count
        items.removeAll(where: request.matches)
        return items.count == before ? (errSecItemNotFound, false) : (errSecSuccess, true)
    }
}

#if SIM_OBJC_RUNTIME
// For Objective-C: objc-frameworks/src/CFNetwork.m calls these. What they find belongs to the caller.
private func handOver(_ result: UnsafeMutablePointer<Unmanaged<AnyObject>?>?, _ call: (UnsafeMutablePointer<CFTypeRef?>?) -> OSStatus) -> OSStatus {
    var found: CFTypeRef?
    let status = result == nil ? call(nil) : withUnsafeMutablePointer(to: &found) { call($0) }
    if let found { result?.pointee = Unmanaged.passRetained(found) }
    return status
}
@_cdecl("_simSecItemAdd") public func _simSecItemAdd(_ attributes: NSDictionary, _ result: UnsafeMutablePointer<Unmanaged<AnyObject>?>?) -> OSStatus {
    handOver(result) { SecItemAdd(attributes, $0) }
}
@_cdecl("_simSecItemCopyMatching") public func _simSecItemCopyMatching(_ query: NSDictionary, _ result: UnsafeMutablePointer<Unmanaged<AnyObject>?>?) -> OSStatus {
    handOver(result) { SecItemCopyMatching(query, $0) }
}
@_cdecl("_simSecItemUpdate") public func _simSecItemUpdate(_ query: NSDictionary, _ changes: NSDictionary) -> OSStatus { SecItemUpdate(query, changes) }
@_cdecl("_simSecItemDelete") public func _simSecItemDelete(_ query: NSDictionary) -> OSStatus { SecItemDelete(query) }
#endif

public struct SecAccessControlCreateFlags: OptionSet, Sendable {
    public let rawValue: CFOptionFlags
    public init(rawValue: CFOptionFlags) { self.rawValue = rawValue }
    public static let userPresence = Self(rawValue: 1 << 0)
    public static let biometryAny = Self(rawValue: 1 << 1)
    @available(*, deprecated, renamed: "biometryAny") public static var touchIDAny: Self { biometryAny }
    @available(*, deprecated, renamed: "biometryCurrentSet") public static var touchIDCurrentSet: Self { biometryCurrentSet }
    public static let biometryCurrentSet = Self(rawValue: 1 << 3)
    public static let devicePasscode = Self(rawValue: 1 << 4)
    public static let or = Self(rawValue: 1 << 14)
    public static let and = Self(rawValue: 1 << 15)
    public static let privateKeyUsage = Self(rawValue: 1 << 30)
    public static let applicationPassword = Self(rawValue: 1 << 31)
}

public final class SecAccessControl: Hashable, @unchecked Sendable {
    let protection: String
    let flags: SecAccessControlCreateFlags
    init(protection: String, flags: SecAccessControlCreateFlags) { self.protection = protection; self.flags = flags }
    public static func == (a: SecAccessControl, b: SecAccessControl) -> Bool { a.protection == b.protection && a.flags == b.flags }
    public func hash(into hasher: inout Hasher) { hasher.combine(protection); hasher.combine(flags.rawValue) }
}

public func SecAccessControlCreateWithFlags(
    _ allocator: CFAllocator?, _ protection: CFTypeRef, _ flags: SecAccessControlCreateFlags, _ error: UnsafeMutablePointer<Unmanaged<CFError>?>?
) -> SecAccessControl? {
    guard let protection = protection as? NSString else {
        error?.pointee = .passRetained(failure(errSecParam))
        return nil
    }
    return SecAccessControl(protection: protection as String, flags: flags)
}

func failure(_ status: OSStatus, _ message: String? = nil) -> CFError {
    let text = message ?? SecCopyErrorMessageString(status, nil).map { $0 as String } ?? ""
    return NSError(domain: NSOSStatusErrorDomain, code: Int(status), userInfo: [NSLocalizedDescriptionKey: text])
}
