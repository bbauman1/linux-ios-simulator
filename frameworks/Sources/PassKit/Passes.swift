import Compression
import Foundation
import UIKit

// Passes: tickets, coupons and cards in .pkpass files. The app's own passes are kept in its Library folder. Whether Apple signed a pass
// isn't checked, so one that a phone refuses can open here.

open class PKObject: NSObject {}

/// The files of a zip archive.
func unzip(_ data: Data) -> [String: Data]? {
  let all = [UInt8](data)
  func number(_ at: Int, _ size: Int) -> Int { at + size <= all.count ? (0..<size).reduce(0) { $0 | Int(all[at + $1]) << (8 * $1) } : 0 }
  guard all.count >= 22, var end = Optional(all.count - 22) else { return nil }
  while number(end, 4) != 0x0605_4B50 { if end == 0 || all.count - end > 66_000 { return nil }; end -= 1 }
  var files: [String: Data] = [:], at = number(end + 16, 4)
  for _ in 0..<number(end + 10, 2) {
    guard number(at, 4) == 0x0201_4B50 else { return nil }
    let way = number(at + 10, 2), packed = number(at + 20, 4), size = number(at + 24, 4), name = number(at + 28, 2), header = number(at + 42, 4)
    guard at + 46 + name <= all.count, number(header, 4) == 0x0403_4B50, size < 100_000_000 else { return nil }
    let start = header + 30 + number(header + 26, 2) + number(header + 28, 2)
    guard start + packed <= all.count, let path = String(bytes: all[(at + 46)..<(at + 46 + name)], encoding: .utf8) else { return nil }
    if way == 0 { files[path] = Data(all[start..<(start + packed)]) } else if way == 8, size > 0 {
      var out = [UInt8](repeating: 0, count: size)
      let made = all.withUnsafeBufferPointer { compression_decode_buffer(&out, size, $0.baseAddress! + start, packed, nil, COMPRESSION_ZLIB) }
      guard made == size else { return nil }; files[path] = Data(out)
    }
    at += 46 + name + number(at + 30, 2) + number(at + 32, 2)
  }
  return files
}

func passDate(_ text: Any?) -> Date? {
  guard let text = text as? String else { return nil }
  let reader = ISO8601DateFormatter(); if let date = reader.date(from: text) { return date }
  reader.formatOptions = [.withInternetDateTime, .withFractionalSeconds]; if let date = reader.date(from: text) { return date }
  let short = DateFormatter(); short.locale = Locale(identifier: "en_US_POSIX")
  for format in ["yyyy-MM-dd'T'HH:mmXXXXX", "yyyy-MM-dd'T'HH:mm", "yyyy-MM-dd"] { short.dateFormat = format; if let date = short.date(from: text) { return date } }
  return nil
}

open class PKPassRelevantDate: NSObject {
  public let interval: DateInterval?, date: Date?
  init(_ entry: [String: Any]) {
    date = passDate(entry["date"]) ?? passDate(entry["relevantDate"])
    if let start = passDate(entry["startDate"]), let end = passDate(entry["endDate"]), end >= start { interval = DateInterval(start: start, end: end) } else { interval = nil }
  }
}

open class PKPass: PKObject {
  /// One line of a pass
  struct Field { let key: String, label: String, value: Any, text: String, alignment: String? }
  let _data: Data, _json: [String: Any], _files: [String: Data], _words: [String: String]
  static let kinds = ["boardingPass": "Boarding Pass", "coupon": "Coupon", "eventTicket": "Event Ticket", "storeCard": "Store Card", "generic": "Pass"]
  var _kind: String { Self.kinds.keys.first { _json[$0] != nil } ?? "generic" }

  public override init() { _data = Data(); _json = [:]; _files = [:]; _words = [:]; super.init() }
  public init(data: Data) throws {
    guard let files = unzip(data), let json = files["pass.json"].flatMap({ try? JSONSerialization.jsonObject(with: $0) }) as? [String: Any],
          json["passTypeIdentifier"] is String, json["serialNumber"] is String else { throw PKPassKitError(code: .invalidDataError) }
    if let version = json["formatVersion"] as? Int, version != 1 { throw PKPassKitError(code: .unsupportedVersionError) }
    _data = data; _json = json; _files = files; _words = Self.words(files); super.init()
  }
  private static func words(_ files: [String: Data]) -> [String: String] {
    for language in Locale.preferredLanguages + ["en"] {
      for name in [language, String(language.prefix(2))] {
        if let strings = files["\(name).lproj/pass.strings"], let read = try? PropertyListSerialization.propertyList(from: strings, format: nil) as? [String: String] { return read }
      }
    }
    return [:]
  }
  private func text(_ key: String) -> String { (_json[key] as? String).map { _words[$0] ?? $0 } ?? "" }

  open var passType: PKPassType { .barcode }
  open var secureElementPass: PKSecureElementPass? { self as? PKSecureElementPass }
  open var paymentPass: PKPaymentPass? { self as? PKPaymentPass }
  open var serialNumber: String { _json["serialNumber"] as? String ?? "" }
  open var passTypeIdentifier: String { _json["passTypeIdentifier"] as? String ?? "" }
  open var organizationName: String { text("organizationName") }
  open var localizedName: String { Self.kinds[_kind] ?? "" }
  open var localizedDescription: String { text("description") }
  open var deviceName: String { UIDevice.current.name }
  open var isRemotePass: Bool { false }
  open var webServiceURL: URL? { (_json["webServiceURL"] as? String).flatMap(URL.init(string:)) }
  open var authenticationToken: String? { _json["authenticationToken"] as? String }
  open var userInfo: [AnyHashable: Any]? { _json["userInfo"] as? [String: Any] }
  open var relevantDate: Date? { passDate(_json["relevantDate"]) }
  open var relevantDates: [PKPassRelevantDate] { (_json["relevantDates"] as? [[String: Any]] ?? []).map(PKPassRelevantDate.init) }
  /// Opens nothing here, because there is no Wallet app.
  open var passURL: URL? { _json.isEmpty ? nil : URL(string: "shoebox://card/" + Data("\(passTypeIdentifier)/\(serialNumber)".utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_")) }
  open var icon: UIImage { _picture("icon") ?? UIImage() }
  open func localizedValue(forFieldKey key: String) -> Any? { _allFields.first { $0.key == key }?.value }

  func _picture(_ name: String) -> UIImage? {
    for (ending, scale) in [("@3x", 3), ("@2x", 2), ("", 1)] as [(String, CGFloat)] {
      for folder in Locale.preferredLanguages.map({ String($0.prefix(2)) + ".lproj/" }) + [""] { if let data = _files["\(folder)\(name)\(ending).png"], let image = UIImage(data: data, scale: scale) { return image } }
    }
    return nil
  }
  var _allFields: [Field] { ["headerFields", "primaryFields", "secondaryFields", "auxiliaryFields", "backFields"].flatMap(_fields) }
  func _fields(_ part: String) -> [Field] {
    ((_json[_kind] as? [String: Any])?[part] as? [[String: Any]] ?? []).map { one in
      let raw = one["value"] ?? "", value: Any = (raw as? String).map { _words[$0] ?? $0 } ?? raw, label = one["label"] as? String ?? ""
      return Field(key: one["key"] as? String ?? "", label: _words[label] ?? label, value: value, text: Self.shown(value, one), alignment: one["textAlignment"] as? String)
    }
  }
  private static func shown(_ value: Any, _ field: [String: Any]) -> String {
    func style(_ key: String) -> DateFormatter.Style { ["PKDateStyleShort": .short, "PKDateStyleMedium": .medium, "PKDateStyleLong": .long, "PKDateStyleFull": .full][field[key] as? String ?? ""] ?? .none }
    if field["dateStyle"] != nil || field["timeStyle"] != nil, let date = passDate(value) {
      let writer = DateFormatter(); writer.dateStyle = style("dateStyle"); writer.timeStyle = style("timeStyle"); return writer.string(from: date)
    }
    if let number = value as? NSNumber, !(value is String) {
      let writer = NumberFormatter(); writer.numberStyle = .decimal
      if let code = field["currencyCode"] as? String { writer.numberStyle = .currency; writer.currencyCode = code } else if let kind = field["numberStyle"] as? String { writer.numberStyle = ["PKNumberStylePercent": .percent, "PKNumberStyleScientific": .scientific, "PKNumberStyleSpellOut": .spellOut][kind] ?? .decimal }
      return writer.string(from: number) ?? "\(number)"
    }
    return "\(value)"
  }
  func _color(_ key: String) -> UIColor? {
    guard let text = _json[key] as? String else { return nil }
    let parts = text.split { !$0.isNumber && $0 != "." }.compactMap { Double($0) }
    return parts.count >= 3 ? UIColor(red: parts[0] / 255, green: parts[1] / 255, blue: parts[2] / 255, alpha: 1) : nil
  }
  open override func isEqual(_ object: Any?) -> Bool { (object as? PKPass).map { $0 === self || !_json.isEmpty && $0.passTypeIdentifier == passTypeIdentifier && $0.serialNumber == serialNumber } ?? false }
  open override var hash: Int { _json.isEmpty ? ObjectIdentifier(self).hashValue : serialNumber.hashValue }
}

/// A card in the phone's secure chip. There is none here, so apps only meet the type.
open class PKSecureElementPass: PKPass {
  open override var passType: PKPassType { .secureElement }
  open var passActivationState: PassActivationState { .requiresActivation }
  open var deviceAccountIdentifier: String { "" }
  open var deviceAccountNumberSuffix: String { "" }
  open var devicePassIdentifier: String? { nil }
  open var pairedTerminalIdentifier: String? { nil }
  open var primaryAccountIdentifier: String { "" }
  open var primaryAccountNumberSuffix: String { "" }
  open var isProvisioningAvailable: Bool { false }
}
open class PKPaymentPass: PKSecureElementPass { open var activationState: PKPaymentPassActivationState { PKPaymentPassActivationState(rawValue: UInt(passActivationState.rawValue)) ?? .requiresActivation } }

public typealias PKSuppressionRequestToken = UInt

open class PKPassLibrary: NSObject {
  private static let lock = NSLock()
  private static var folder: URL { URL(fileURLWithPath: NSHomeDirectory()).appendingPathComponent("Library/Passes") }
  private static func file(_ type: String, _ serial: String) -> URL { folder.appendingPathComponent(Data("\(type)/\(serial)".utf8).base64EncodedString().replacingOccurrences(of: "/", with: "_") + ".pkpass") }
  open class func isPassLibraryAvailable() -> Bool { true }
  open func passes() -> [PKPass] {
    Self.lock.lock(); defer { Self.lock.unlock() }
    let files = (try? FileManager.default.contentsOfDirectory(at: Self.folder, includingPropertiesForKeys: nil)) ?? []
    return files.sorted { $0.path < $1.path }.compactMap { (try? Data(contentsOf: $0)).flatMap { try? PKPass(data: $0) } }
  }
  open func passes(of type: PKPassType) -> [PKPass] { type == .secureElement ? [] : passes() }
  open func pass(withPassTypeIdentifier identifier: String, serialNumber: String) -> PKPass? { (try? Data(contentsOf: Self.file(identifier, serialNumber))).flatMap { try? PKPass(data: $0) } }
  open func containsPass(_ pass: PKPass) -> Bool { FileManager.default.fileExists(atPath: Self.file(pass.passTypeIdentifier, pass.serialNumber).path) }
  open func removePass(_ pass: PKPass) {
    guard (try? FileManager.default.removeItem(at: Self.file(pass.passTypeIdentifier, pass.serialNumber))) != nil else { return }
    tell([.removedPassInfosUserInfoKey: [[PKPassLibraryNotificationKey.passTypeIdentifierUserInfoKey.rawValue: pass.passTypeIdentifier, PKPassLibraryNotificationKey.serialNumberUserInfoKey.rawValue: pass.serialNumber]]])
  }
  /// Puts a newer version in place of a pass that is there.
  open func replacePass(with pass: PKPass) -> Bool {
    guard containsPass(pass), store(pass) else { return false }
    tell([.replacementPassesUserInfoKey: [pass]]); return true
  }
  private func store(_ pass: PKPass) -> Bool {
    Self.lock.lock(); defer { Self.lock.unlock() }
    guard !pass._data.isEmpty, (try? FileManager.default.createDirectory(at: Self.folder, withIntermediateDirectories: true)) != nil else { return false }
    return (try? pass._data.write(to: Self.file(pass.passTypeIdentifier, pass.serialNumber), options: .atomic)) != nil
  }
  func _add(_ passes: [PKPass]) { let added = passes.filter(store); if !added.isEmpty { tell([.addedPassesUserInfoKey: added]) } }
  private func tell(_ info: [PKPassLibraryNotificationKey: Any]) {
    let name = Notification.Name(PKPassLibraryNotificationName.PKPassLibraryDidChange.rawValue), values = Dictionary(uniqueKeysWithValues: info.map { ($0.key.rawValue, $0.value) })
    DispatchQueue.main.async { NotificationCenter.default.post(name: name, object: self, userInfo: values) }
  }

  /// Asks whether the passes may be added, lets the user look at them, or does nothing.
  open func addPasses(_ passes: [PKPass], withCompletionHandler done: ((PKPassLibraryAddPassesStatus) -> Void)? = nil) {
    DispatchQueue.main.async { MainActor.assumeIsolated {
      guard let top = _topController() else { done?(.didCancelAddPasses); return }
      let many = passes.count != 1
      let ask = UIAlertController(title: many ? "Add \(passes.count) Passes to Wallet?" : "Add “\(passes[0].localizedDescription)” to Wallet?", message: nil, preferredStyle: .alert)
      ask.addAction(UIAlertAction(title: many ? "Add All" : "Add", style: .default) { _ in self._add(passes); done?(.didAddPasses) })
      ask.addAction(UIAlertAction(title: "Review", style: .default) { _ in done?(.shouldReviewPasses) })
      ask.addAction(UIAlertAction(title: "Cancel", style: .cancel) { _ in done?(.didCancelAddPasses) })
      top.present(ask, animated: true)
    } }
  }
  open func addPasses(_ passes: [PKPass]) async -> PKPassLibraryAddPassesStatus { await withCheckedContinuation { done in addPasses(passes) { done.resume(returning: $0) } } }
  open func addPasses(data: [Data], completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) {
    let passes = data.compactMap { try? PKPass(data: $0) }; if passes.isEmpty { completion(.didCancelAddPasses) } else { addPasses(passes, withCompletionHandler: completion) }
  }
  open func addPasses(fromArchiveData data: Data, completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) { addPasses(data: PKPassLibrary._archive(data), completion: completion) }
  open func addPasses(fromArchiveAt url: URL, completion: @escaping (PKPassLibraryAddPassesStatus) -> Void) { addPasses(fromArchiveData: (try? Data(contentsOf: url)) ?? Data(), completion: completion) }
  /// A .pkpasses file is a zip archive of passes.
  static func _archive(_ data: Data) -> [Data] { (unzip(data) ?? [:]).filter { $0.key.hasSuffix(".pkpass") }.sorted { $0.key < $1.key }.map(\.value) }

  private static let allowed = "SIMPassesInBackground"
  open func authorizationStatus(for capability: Capability) -> AuthorizationStatus { (UserDefaults.standard.object(forKey: Self.allowed) as? Bool).map { $0 ? .authorized : .denied } ?? .notDetermined }
  open func requestAuthorization(for capability: Capability, completion: @escaping (AuthorizationStatus) -> Void) {
    let now = authorizationStatus(for: capability); if now != .notDetermined { completion(now); return }
    DispatchQueue.main.async { MainActor.assumeIsolated {
      guard let top = _topController() else { completion(.notDetermined); return }
      let name = Bundle.main.infoDictionary?["CFBundleDisplayName"] as? String ?? Bundle.main.infoDictionary?["CFBundleName"] as? String ?? "This app"
      let ask = UIAlertController(title: "Allow “\(name)” to add passes to Wallet?", message: nil, preferredStyle: .alert)
      func answer(_ yes: Bool) { UserDefaults.standard.set(yes, forKey: Self.allowed); completion(yes ? .authorized : .denied) }
      ask.addAction(UIAlertAction(title: "Don’t Allow", style: .cancel) { _ in answer(false) }); ask.addAction(UIAlertAction(title: "Allow", style: .default) { _ in answer(true) })
      top.present(ask, animated: true)
    } }
  }
  open func requestAuthorization(for capability: Capability) async -> AuthorizationStatus { await withCheckedContinuation { done in requestAuthorization(for: capability) { done.resume(returning: $0) } } }

  open var remoteSecureElementPasses: [PKSecureElementPass] { [] }
  open var isSecureElementPassActivationAvailable: Bool { false }
  open func activate(_ pass: PKSecureElementPass, activationData: Data, completion: ((Bool, (any Error)?) -> Void)? = nil) { completion?(false, PKPassKitError(code: .notEntitledError)) }
  open class func requestAutomaticPassPresentationSuppression(responseHandler: @escaping (PKAutomaticPassPresentationSuppressionResult) -> Void) -> PKSuppressionRequestToken { DispatchQueue.main.async { responseHandler(.notSupported) }; return 0 }
  open class func endAutomaticPassPresentationSuppression(withRequestToken token: PKSuppressionRequestToken) {}
}

@MainActor func _topController(_ window: UIWindow? = nil) -> UIViewController? {
  let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap(\.windows)
  var top = (window ?? windows.first { $0.isKeyWindow } ?? windows.first { !$0.isHidden })?.rootViewController
  while let next = top?.presentedViewController { top = next }
  return top
}
